#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# terminal.sh : installe un terminal zsh + Oh My Zsh + tmux prêt à l'emploi
# sur Debian et Ubuntu, pour l'utilisateur choisi.
#
# Usage : sudo ./terminal.sh [options]
#   -u, --utilisateur NOM  compte à configurer (défaut : celui qui a lancé sudo)
#       --maj              met aussi le système à jour (apt-get upgrade)
#       --garder-shell     ne change pas le shell de connexion
#   -h, --aide             affiche cette aide
#
# Le script est idempotent : le relancer met les fichiers à jour et sauvegarde
# ceux qu'il remplace (suffixe .avant-terminal.<date>).
# -----------------------------------------------------------------------------
set -euo pipefail

# Versions épinglées (commits vérifiés à la récupération).
readonly OMZ_DEPOT="https://github.com/ohmyzsh/ohmyzsh.git"
readonly OMZ_COMMIT="00c141115932577ef6b619e18e9238bf3ffdb283"
readonly PLUGINS=(
    "zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions.git e52ee8ca55bcc56a17c828767a3f98f22a68d4eb"
    "zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git db085e4661f6aafd24e5acb5b2e17e4dd5dddf3e"
    "zsh-completions https://github.com/zsh-users/zsh-completions.git 28c5bdcaf81bb89e56d0df8267d822c3b8aed9e0"
)

RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly RACINE
DATE_SAUVEGARDE="$(date +%Y%m%d-%H%M%S)"
readonly DATE_SAUVEGARDE

utilisateur="${SUDO_USER:-root}"
mise_a_jour=0
changer_shell=1

journal() { printf '%s [terminal] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }
erreur() { journal "erreur : $*"; exit 1; }

aide() { sed -n '3,/^# ---/{/^# ---/d;s/^# \{0,1\}//;p}' "$0"; }

lire_options() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -u | --utilisateur)
                [[ $# -ge 2 ]] || erreur "$1 attend un nom de compte"
                utilisateur="$2"
                shift 2
                ;;
            --maj) mise_a_jour=1; shift ;;
            --garder-shell) changer_shell=0; shift ;;
            -h | --aide) aide; exit 0 ;;
            *) erreur "option inconnue : $1 (voir --aide)" ;;
        esac
    done
}

verifier_systeme() {
    [[ $EUID -eq 0 ]] || erreur "à lancer avec sudo ou en root"
    [[ -r /etc/os-release ]] || erreur "/etc/os-release introuvable"
    # shellcheck source=/dev/null
    . /etc/os-release
    case " ${ID:-} ${ID_LIKE:-} " in
        *" debian "* | *" ubuntu "*) ;;
        *) erreur "distribution non prise en charge (${ID:-inconnue}) : Debian ou Ubuntu seulement" ;;
    esac
    getent passwd "$utilisateur" >/dev/null || erreur "compte inconnu : $utilisateur"
}

installer_paquets() {
    export DEBIAN_FRONTEND=noninteractive
    journal "mise à jour de la liste des paquets"
    apt-get update -qq
    if [[ $mise_a_jour -eq 1 ]]; then
        journal "mise à jour du système"
        apt-get upgrade -y -qq
    fi
    journal "installation de zsh, tmux et git"
    apt-get install -y -qq --no-install-recommends zsh tmux git ca-certificates >/dev/null
}

# en_tant_que COMMANDE... : lance une commande sous le compte configuré.
en_tant_que() {
    if [[ "$utilisateur" == root ]]; then
        "$@"
    else
        runuser -u "$utilisateur" -- "$@"
    fi
}

# recuperer DEPOT COMMIT DOSSIER : copie exacte d'un commit, ni plus ni moins.
recuperer() {
    local depot="$1" commit="$2" dossier="$3"
    if [[ -d "$dossier/.git" ]] \
        && [[ "$(en_tant_que git -C "$dossier" rev-parse HEAD 2>/dev/null)" == "$commit" ]]; then
        journal "$(basename "$dossier") déjà à jour"
        return
    fi
    journal "récupération de $(basename "$dossier") (${commit:0:12})"
    if [[ -e "$dossier" ]]; then
        mv "$dossier" "$dossier.avant-terminal.$DATE_SAUVEGARDE"
    fi
    en_tant_que git init -q "$dossier"
    en_tant_que git -C "$dossier" fetch -q --depth 1 "$depot" "$commit"
    en_tant_que git -C "$dossier" -c advice.detachedHead=false checkout -q FETCH_HEAD
    [[ "$(en_tant_que git -C "$dossier" rev-parse HEAD)" == "$commit" ]] \
        || erreur "commit inattendu pour $depot"
}

installer_oh_my_zsh() {
    local maison="$1"
    recuperer "$OMZ_DEPOT" "$OMZ_COMMIT" "$maison/.oh-my-zsh"
    local ligne nom depot commit
    for ligne in "${PLUGINS[@]}"; do
        read -r nom depot commit <<<"$ligne"
        recuperer "$depot" "$commit" "$maison/.oh-my-zsh/custom/plugins/$nom"
    done
}

# poser SOURCE CIBLE : installe un fichier de configuration, en sauvegardant
# l'ancien s'il diffère.
poser() {
    local source="$1" cible="$2"
    if [[ -f "$cible" ]] && cmp -s "$source" "$cible"; then
        journal "$(basename "$cible") déjà à jour"
        return
    fi
    if [[ -e "$cible" ]]; then
        journal "sauvegarde de $cible"
        mv "$cible" "$cible.avant-terminal.$DATE_SAUVEGARDE"
    fi
    install -m 0644 -o "$utilisateur" -g "$(id -gn "$utilisateur")" "$source" "$cible"
    journal "$(basename "$cible") installé"
}

changer_shell_de_connexion() {
    local zsh
    zsh="$(command -v zsh)"
    if [[ "$(getent passwd "$utilisateur" | cut -d: -f7)" == "$zsh" ]]; then
        journal "zsh est déjà le shell de $utilisateur"
        return
    fi
    chsh -s "$zsh" "$utilisateur"
    journal "shell de $utilisateur : $zsh"
}

main() {
    lire_options "$@"
    verifier_systeme
    local maison
    maison="$(getent passwd "$utilisateur" | cut -d: -f6)"
    [[ -d "$maison" ]] || erreur "dossier personnel absent : $maison"

    installer_paquets
    installer_oh_my_zsh "$maison"
    poser "$RACINE/config/zshrc" "$maison/.zshrc"
    poser "$RACINE/config/tmux.conf" "$maison/.tmux.conf"
    if [[ $changer_shell -eq 1 ]]; then
        changer_shell_de_connexion
    fi
    journal "terminé pour $utilisateur : ouvre une nouvelle session"
}

main "$@"
