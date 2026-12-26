#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# terminal.sh : installe un terminal complet sur Debian, Ubuntu, Arch, CachyOS,
# Fedora, Rocky Linux et AlmaLinux pour le compte choisi : zsh, Oh My Zsh,
# tmux, vim, des outils modernes (eza, bat,
# fd, ripgrep, fzf, zoxide, btop, ncdu, duf, delta, jq, tree), Neovim avec
# mini.nvim (si la distribution a Neovim 0.9 ou plus) et un MOTD.
# En ligne, ou hors ligne depuis un paquet préparé.
#
# Usage : sudo ./terminal.sh [options]
#   -u, --utilisateur NOM        compte à configurer (défaut : celui qui a lancé sudo)
#       --maj                    met aussi le système à jour (apt-get upgrade,
#                                pacman -Syu, dnf upgrade)
#       --epel                   Rocky Linux, AlmaLinux : active le dépôt EPEL,
#                                d'où viennent la plupart des outils
#       --sans-outils            zsh, Oh My Zsh et tmux seulement
#       --sans-motd              ne pose pas le message d'accueil du système
#       --garder-shell           ne change pas le shell de connexion
#       --hors-ligne [DOSSIER]   installe sans réseau depuis un paquet préparé
#                                (défaut : le dossier du script)
#       --preparer-hors-ligne D  prépare ce paquet dans D (machine connectée,
#                                même distribution et même version que la cible)
#       --desinstaller           remet le compte dans son état d'avant
#   -V, --version                affiche la version
#   -h, --aide                   affiche cette aide
#
# Le script est idempotent : le relancer met les fichiers à jour et sauvegarde
# ceux qu'il remplace (suffixe .avant-terminal.<date>). --desinstaller restaure
# ces sauvegardes et le shell d'origine ; les paquets restent installés.
# -----------------------------------------------------------------------------
set -euo pipefail

readonly TERMINAL_VERSION="2.4.0"

# Dépendances git, épinglées à des commits vérifiés.
readonly OMZ_DEPOT="https://github.com/ohmyzsh/ohmyzsh.git"
readonly OMZ_COMMIT="00c141115932577ef6b619e18e9238bf3ffdb283"
readonly PLUGINS=(
    "zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions.git e52ee8ca55bcc56a17c828767a3f98f22a68d4eb"
    "zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git db085e4661f6aafd24e5acb5b2e17e4dd5dddf3e"
    "zsh-completions https://github.com/zsh-users/zsh-completions.git 28c5bdcaf81bb89e56d0df8267d822c3b8aed9e0"
)
# mini.nvim v0.17.0 : la dernière version qui accepte Neovim 0.9 (Ubuntu 24.04).
readonly MINI_DEPOT="https://github.com/nvim-mini/mini.nvim.git"
readonly MINI_COMMIT="a995fe9cd4193fb492b5df69175a351a74b3d36b"
readonly NEOVIM_MINIMUM="0.9"

# Paquets par famille. Dans chaque groupe d'outils, le premier paquet
# disponible est retenu (eza n'existe pas partout, exa le remplace).
readonly PAQUETS_BASE_DEBIAN=(zsh tmux git ca-certificates)
readonly PAQUETS_BASE_ARCH=(zsh tmux git ca-certificates diffutils)
readonly OUTILS_DEBIAN=(
    "eza exa" "bat" "fd-find" "ripgrep" "fzf" "zoxide" "btop htop"
    "ncdu" "duf" "git-delta" "jq" "tree" "vim"
)
readonly OUTILS_ARCH=(
    "eza" "bat" "fd" "ripgrep" "fzf" "zoxide" "btop"
    "ncdu" "duf" "git-delta" "jq" "tree" "vim"
)
# Famille Red Hat : les images minimales n'ont ni cmp (diffutils) ni runuser
# (util-linux). Hors de Fedora, la plupart des outils viennent d'EPEL.
readonly PAQUETS_BASE_REDHAT=(zsh tmux git ca-certificates diffutils findutils tar util-linux)
readonly OUTILS_REDHAT=(
    "eza" "bat" "fd-find" "ripgrep" "fzf" "zoxide" "btop htop"
    "ncdu" "duf" "git-delta" "jq" "tree" "vim-enhanced"
)
# MOTD : sous Debian et Ubuntu, pam_motd exécute update-motd.d ; ailleurs, il
# n'affiche que des fichiers statiques, donc profile.d le lance à la connexion.
readonly MOTD_DEBIAN="/etc/update-motd.d/05-avalon"
readonly MOTD_COMMANDE="/usr/local/bin/avalon-motd"
readonly MOTD_PROFIL="/etc/profile.d/avalon-motd.sh"

RACINE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly RACINE
DATE_SAUVEGARDE="$(date +%Y%m%d-%H%M%S)"
readonly DATE_SAUVEGARDE

utilisateur="${SUDO_USER:-root}"
mise_a_jour=0
avec_epel=0
avec_outils=1
avec_motd=1
changer_shell=1
action=installer
hors_ligne=""
preparation=""
# debian, arch ou redhat, fixé par verifier_systeme.
famille=""
# Options apt, pacman ou dnf du dépôt local d'un paquet hors ligne (vides en
# ligne).
APT_OPTS=()
PACMAN_OPTS=()
DNF_OPTS=()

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
            --epel) avec_epel=1; shift ;;
            --sans-outils) avec_outils=0; shift ;;
            --sans-motd) avec_motd=0; shift ;;
            --garder-shell) changer_shell=0; shift ;;
            --hors-ligne)
                if [[ $# -ge 2 && "$2" != -* ]]; then
                    hors_ligne="$2"
                    shift 2
                else
                    hors_ligne="$RACINE"
                    shift
                fi
                ;;
            --preparer-hors-ligne)
                [[ $# -ge 2 ]] || erreur "$1 attend un dossier"
                action=preparer
                preparation="$2"
                shift 2
                ;;
            --desinstaller) action=desinstaller; shift ;;
            -V | --version) echo "terminal $TERMINAL_VERSION"; exit 0 ;;
            -h | --aide) aide; exit 0 ;;
            *) erreur "option inconnue : $1 (voir --aide)" ;;
        esac
    done
    if [[ -n "$hors_ligne" && "$action" != installer ]]; then
        erreur "--hors-ligne ne se combine qu'avec une installation"
    fi
}

# systeme : « ID VERSION_ID ID_LIKE », lus dans un shell isolé : os-release
# définit des variables (VERSION, NAME…) étrangères au script.
systeme() {
    # shellcheck disable=SC2016
    env -i bash -c '. /etc/os-release && printf "%s %s %s" "${ID:-}" "${VERSION_ID:-}" "${ID_LIKE:-}"'
}

# systeme_cible : ce que vise un paquet hors ligne. Arch et CachyOS évoluent en
# continu : leur identifiant suffit (VERSION_ID n'y existe pas, sauf dans
# certaines images de conteneur). Dans la famille Red Hat, la version majeure
# suffit (9.6 et 9.7 partagent leurs paquets).
systeme_cible() {
    case "$famille" in
        arch) systeme | cut -d' ' -f1 ;;
        redhat) systeme | awk '{ sub(/\..*/, "", $2); print $1, $2 }' ;;
        *) systeme | cut -d' ' -f1,2 ;;
    esac
}

# est_el : RHEL ou un dérivé (Rocky Linux, AlmaLinux…), donc pas Fedora.
est_el() { [[ "$famille" == redhat && "$(systeme | cut -d' ' -f1)" != fedora ]]; }

verifier_systeme() {
    [[ $EUID -eq 0 ]] || erreur "à lancer avec sudo ou en root"
    [[ -r /etc/os-release ]] || erreur "/etc/os-release introuvable"
    case " $(systeme) " in
        *" debian "* | *" ubuntu "*) famille=debian ;;
        *" arch "* | *" cachyos "*) famille=arch ;;
        *" fedora "* | *" rhel "*) famille=redhat ;;
        *) erreur "distribution non prise en charge ($(systeme)) : Debian, Ubuntu, Arch, CachyOS, Fedora, Rocky Linux ou AlmaLinux" ;;
    esac
    if est_el; then
        local majeure
        majeure="$(systeme_cible | cut -d' ' -f2)"
        [[ "$majeure" =~ ^[0-9]+$ && "$majeure" -ge 9 ]] \
            || erreur "version non prise en charge ($(systeme_cible)) : 9 ou plus"
    elif [[ $avec_epel -eq 1 ]]; then
        erreur "--epel ne concerne que RHEL et ses dérivés (Rocky Linux, AlmaLinux)"
    fi
    if [[ "$action" != preparer ]]; then
        getent passwd "$utilisateur" >/dev/null || erreur "compte inconnu : $utilisateur"
    fi
}

# charger_catalogue_dnf : CATALOGUE_DNF reçoit « nom version » pour chaque
# paquet que le script peut demander et que dnf sait installer. dnf est lent à
# interroger : une seule requête, à ne pas appeler dans un sous-shell.
CATALOGUE_DNF=""
charger_catalogue_dnf() {
    [[ -z "$CATALOGUE_DNF" ]] || return 0
    local noms
    read -r -a noms <<<"${OUTILS_REDHAT[*]} neovim"
    CATALOGUE_DNF="$(dnf -q "${DNF_OPTS[@]}" repoquery --latest-limit 1 --qf '%{name} %{version}\n' "${noms[@]}" 2>/dev/null \
        | awk 'NF == 2' | sort -u)"
    [[ -n "$CATALOGUE_DNF" ]] || CATALOGUE_DNF="aucun"
}

# disponible PAQUET : vrai si apt, pacman ou dnf connaît un candidat à
# installer.
disponible() {
    if [[ "$famille" == arch ]]; then
        pacman "${PACMAN_OPTS[@]}" -Si "$1" >/dev/null 2>&1
        return
    fi
    if [[ "$famille" == redhat ]]; then
        charger_catalogue_dnf
        awk -v p="$1" '$1 == p { trouve = 1 } END { exit !trouve }' <<<"$CATALOGUE_DNF"
        return
    fi
    local candidat
    candidat="$(apt-cache "${APT_OPTS[@]}" policy "$1" 2>/dev/null | sed -n 's/^  Candidate: //p')"
    [[ -n "$candidat" && "$candidat" != "(none)" ]]
}

# paquets_voulus : la liste à installer, outils compris s'ils sont demandés.
paquets_voulus() {
    local base outils
    case "$famille" in
        arch) base=("${PAQUETS_BASE_ARCH[@]}") outils=("${OUTILS_ARCH[@]}") ;;
        redhat) base=("${PAQUETS_BASE_REDHAT[@]}") outils=("${OUTILS_REDHAT[@]}") ;;
        *) base=("${PAQUETS_BASE_DEBIAN[@]}") outils=("${OUTILS_DEBIAN[@]}") ;;
    esac
    printf '%s\n' "${base[@]}"
    [[ $avec_outils -eq 1 ]] || return 0
    local groupe p
    for groupe in "${outils[@]}"; do
        for p in $groupe; do
            if disponible "$p"; then
                printf '%s\n' "$p"
                continue 2
            fi
        done
        journal "aucun paquet disponible pour : $groupe (ignoré)"
    done
    if neovim_suffisant; then
        printf '%s\n' neovim
    else
        journal "Neovim absent ou antérieur à $NEOVIM_MINIMUM ici : vim seul"
    fi
}

# neovim_suffisant : vrai si la distribution propose Neovim >= NEOVIM_MINIMUM.
neovim_suffisant() {
    local v
    v="$(version_paquet neovim)"
    [[ -n "$v" ]] && [[ "$(printf '%s\n%s\n' "$NEOVIM_MINIMUM" "$v" | sort -V | head -n 1)" == "$NEOVIM_MINIMUM" ]]
}

# verifier_cible : le paquet hors ligne a été préparé pour ce système.
verifier_cible() {
    local attendu
    attendu="$(cat "$hors_ligne/SYSTEME")"
    [[ "$(systeme_cible)" == "$attendu" ]] \
        || erreur "paquet préparé pour « $attendu », système « $(systeme_cible) »"
}

# ouvrir_depot_local : lit le dépôt apt du paquet hors ligne à part, sans
# toucher aux sources ni aux listes du système.
ouvrir_depot_local() {
    local depot="$hors_ligne/debs" etat
    [[ -f "$depot/Packages" ]] || erreur "paquet hors ligne incomplet : $depot/Packages introuvable"
    verifier_cible
    etat="$(mktemp -d)"
    mkdir -p "$etat/lists/partial"
    printf 'deb [trusted=yes] file:%s ./\n' "$depot" >"$etat/sources.list"
    APT_OPTS=(
        -o "Dir::Etc::sourcelist=$etat/sources.list"
        -o "Dir::Etc::sourceparts=-"
        -o "Dir::State::Lists=$etat/lists"
        -o "APT::Get::List-Cleanup=0"
        -o "APT::Sandbox::User=root"
    )
}

# ouvrir_depot_local_arch : configuration pacman réduite au dépôt du paquet
# (mêmes options et architectures que le système).
ouvrir_depot_local_arch() {
    local depot="$hors_ligne/paquets" conf
    [[ -f "$depot/terminal.db" ]] || erreur "paquet hors ligne incomplet : $depot/terminal.db introuvable"
    verifier_cible
    conf="$(mktemp)"
    # Sans DownloadUser : rien ne vient du réseau, et l'utilisateur de
    # téléchargement de pacman ne lit pas un paquet posé dans un dossier
    # personnel fermé aux autres comptes.
    sed -n '/^\[options\]/,/^\[/{/^\[/d;/^[[:space:]]*DownloadUser/d;p}' /etc/pacman.conf \
        | { printf '[options]\n'; cat; } >"$conf"
    printf '\n[terminal]\nSigLevel = Optional TrustAll\nServer = file://%s\n' "$depot" >>"$conf"
    PACMAN_OPTS=(--config "$conf")
}

# Sous Arch, jamais de mise à jour partielle (pacman -Sy puis -S) : on installe
# avec la base de paquets présente, ou on met tout le système à jour.
installer_paquets_arch() {
    local paquets
    if [[ -n "$hors_ligne" ]]; then
        journal "dépôt local : $hors_ligne/paquets"
        ouvrir_depot_local_arch
        pacman "${PACMAN_OPTS[@]}" -Sy --noconfirm >/dev/null
        mapfile -t paquets < <(paquets_voulus)
        journal "installation : ${paquets[*]}"
        pacman "${PACMAN_OPTS[@]}" -S --needed --noconfirm "${paquets[@]}" >/dev/null
        rm -f /var/lib/pacman/sync/terminal.db /var/lib/pacman/sync/terminal.db.sig
        return
    fi
    if [[ $mise_a_jour -eq 1 ]] || ! compgen -G '/var/lib/pacman/sync/*.db' >/dev/null; then
        journal "mise à jour complète du système (pacman -Syu)"
        pacman -Syu --noconfirm >/dev/null
    fi
    mapfile -t paquets < <(paquets_voulus)
    journal "installation : ${paquets[*]}"
    pacman -S --needed --noconfirm "${paquets[@]}" >/dev/null \
        || erreur "pacman a échoué ; si la base de paquets est ancienne, relancer avec --maj"
}

# ouvrir_depot_local_redhat : dnf ne voit que le dépôt du paquet hors ligne,
# dont l'intégrité vient d'être vérifiée par ses empreintes.
ouvrir_depot_local_redhat() {
    local depot="$hors_ligne/rpms"
    [[ -d "$depot/repodata" ]] || erreur "paquet hors ligne incomplet : $depot/repodata introuvable"
    verifier_cible
    DNF_OPTS=(--repofrompath "terminal,file://$depot" --repo terminal --nogpgcheck --refresh)
}

epel_actif() { dnf -q repolist --enabled 2>/dev/null | awk '$1 == "epel" { actif = 1 } END { exit !actif }'; }

# activer_epel : hors de Fedora, la plupart des outils viennent d'EPEL. Le
# script n'ajoute ce dépôt que sur demande (--epel).
activer_epel() {
    est_el || return 0
    epel_actif && return 0
    if [[ $avec_epel -eq 0 ]]; then
        [[ $avec_outils -eq 0 ]] \
            || journal "EPEL n'est pas activé : la plupart des outils en viennent (--epel l'active)"
        return 0
    fi
    journal "activation d'EPEL (paquet epel-release)"
    dnf -q -y install epel-release >/dev/null \
        || erreur "epel-release introuvable : activer EPEL selon sa documentation, puis relancer"
}

installer_paquets_redhat() {
    local paquets
    if [[ -n "$hors_ligne" ]]; then
        journal "dépôt local : $hors_ligne/rpms"
        ouvrir_depot_local_redhat
    else
        activer_epel
        if [[ $mise_a_jour -eq 1 ]]; then
            journal "mise à jour du système"
            dnf -q -y upgrade >/dev/null
        fi
    fi
    mapfile -t paquets < <(paquets_voulus)
    journal "installation : ${paquets[*]}"
    dnf -q -y "${DNF_OPTS[@]}" --setopt=install_weak_deps=False install "${paquets[@]}" >/dev/null
    if [[ -n "$hors_ligne" ]]; then
        dnf -q "${DNF_OPTS[@]}" clean all >/dev/null 2>&1 || true
    fi
}

installer_paquets() {
    if [[ "$famille" == arch ]]; then
        installer_paquets_arch
        return
    fi
    if [[ "$famille" == redhat ]]; then
        installer_paquets_redhat
        return
    fi
    export DEBIAN_FRONTEND=noninteractive
    if [[ -n "$hors_ligne" ]]; then
        journal "dépôt local : $hors_ligne/debs"
        ouvrir_depot_local
    fi
    journal "mise à jour de la liste des paquets"
    apt-get "${APT_OPTS[@]}" update -qq
    if [[ $mise_a_jour -eq 1 && -z "$hors_ligne" ]]; then
        journal "mise à jour du système"
        apt-get upgrade -y -qq
    fi
    local paquets
    mapfile -t paquets < <(paquets_voulus)
    journal "installation : ${paquets[*]}"
    apt-get "${APT_OPTS[@]}" install -y -qq --no-install-recommends "${paquets[@]}" >/dev/null
}

# en_tant_que COMMANDE... : lance une commande sous le compte configuré.
en_tant_que() {
    if [[ "$utilisateur" == root ]]; then
        "$@"
    else
        runuser -u "$utilisateur" -- "$@"
    fi
}

# telecharger COMPTE DEPOT COMMIT DOSSIER : copie exacte d'un commit, par le
# réseau ; COMPTE vaut « utilisateur » (le compte configuré) ou « root ».
telecharger() {
    local compte="$1" depot="$2" commit="$3" dossier="$4"
    lancer() { if [[ "$compte" == utilisateur ]]; then en_tant_que "$@"; else "$@"; fi; }
    lancer git init -q "$dossier"
    lancer git -C "$dossier" fetch -q --depth 1 "$depot" "$commit"
    lancer git -C "$dossier" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

# recuperer NOM DEPOT COMMIT DOSSIER : pose un commit vérifié, depuis le réseau
# ou depuis l'archive du paquet hors ligne.
recuperer() {
    local nom="$1" depot="$2" commit="$3" dossier="$4"
    if [[ -d "$dossier/.git" ]] \
        && [[ "$(en_tant_que git -C "$dossier" rev-parse HEAD 2>/dev/null)" == "$commit" ]]; then
        journal "$nom déjà à jour"
        dossier_pose "$dossier" && noter_empreinte dossier "$dossier"
        return
    fi
    journal "récupération de $nom (${commit:0:12})"
    if [[ -e "$dossier" ]]; then
        if dossier_pose "$dossier"; then
            # Une version précédente posée par ce script : remplacée, sauf si
            # l'utilisateur y a ajouté des choses (gardées de côté).
            if ajouts_personnels "$dossier"; then
                mv "$dossier" "$dossier.apres-terminal.$DATE_SAUVEGARDE"
                journal "$nom contient des ajouts personnels : gardé en $(basename "$dossier").apres-terminal.$DATE_SAUVEGARDE"
            else
                rm -rf -- "$dossier"
            fi
        else
            mv "$dossier" "$dossier.avant-terminal.$DATE_SAUVEGARDE"
        fi
    fi
    if [[ -n "$hors_ligne" ]]; then
        local archive="$hors_ligne/sources/$nom.tar"
        [[ -f "$archive" ]] || erreur "archive absente du paquet : $archive"
        en_tant_que mkdir -p "$dossier"
        en_tant_que tar -xf "$archive" -C "$dossier"
    else
        telecharger utilisateur "$depot" "$commit" "$dossier"
    fi
    [[ "$(en_tant_que git -C "$dossier" rev-parse HEAD)" == "$commit" ]] \
        || erreur "commit inattendu pour $nom"
    noter_empreinte dossier "$dossier"
}

# dossier_pose DOSSIER : vrai si ce script l'a posé (noté dans les empreintes,
# ou, avant les empreintes, dossier git d'un compte déjà installé).
dossier_pose() {
    [[ "$(empreinte_notee "$1")" == dossier ]] && return 0
    [[ -z "$(empreinte_notee "$1")" && -d "$1/.git" \
        && -f "$(dossier_etat "$(getent passwd "$utilisateur" | cut -d: -f6)")/shell-avant" ]]
}

installer_oh_my_zsh() {
    local maison="$1"
    recuperer ohmyzsh "$OMZ_DEPOT" "$OMZ_COMMIT" "$maison/.oh-my-zsh"
    local ligne nom depot commit
    for ligne in "${PLUGINS[@]}"; do
        read -r nom depot commit <<<"$ligne"
        recuperer "$nom" "$depot" "$commit" "$maison/.oh-my-zsh/custom/plugins/$nom"
    done
}

# Empreintes des fichiers posés, pour reconnaître les siens à la mise à jour
# suivante : seul le fichier d'avant la première installation est sauvegardé,
# et --desinstaller le restaure, pas une ancienne version de ce script.
readonly EMPREINTES="/var/lib/terminal/empreintes"

empreinte() { sha256sum "$1" | cut -d' ' -f1; }
empreinte_notee() { [[ -f "$EMPREINTES" ]] && awk -v c="$1" '$2 == c { e = $1 } END { print e }' "$EMPREINTES"; }
noter_empreinte() {
    mkdir -p "$(dirname "$EMPREINTES")"
    oublier_empreinte "$2"
    printf '%s %s\n' "$1" "$2" >>"$EMPREINTES"
}
oublier_empreinte() {
    [[ -f "$EMPREINTES" ]] || return 0
    awk -v c="$1" '$2 != c' "$EMPREINTES" >"$EMPREINTES.tmp" && mv "$EMPREINTES.tmp" "$EMPREINTES"
}

# poser SOURCE CIBLE [MODE PROPRIETAIRE] : installe un fichier. Un fichier
# d'origine est sauvegardé (.avant-terminal) ; une version posée par ce script
# est remplacée, ou mise de côté (.apres-terminal) si elle a été modifiée.
poser() {
    local source="$1" cible="$2" mode="${3:-0644}" proprietaire="${4:-$utilisateur}" notee
    if [[ -f "$cible" ]] && cmp -s "$source" "$cible"; then
        noter_empreinte "$(empreinte "$cible")" "$cible"
        journal "$(basename "$cible") déjà à jour"
        return
    fi
    if [[ -e "$cible" ]]; then
        notee="$(empreinte_notee "$cible")"
        if [[ -n "$notee" && -f "$cible" && "$notee" == "$(empreinte "$cible")" ]]; then
            journal "$(basename "$cible") : version précédente remplacée"
        elif [[ -z "$notee" && -f "$cible" ]] && head -n 3 "$cible" | grep -q "par terminal.sh"; then
            # Posé par une version d'avant les empreintes (2.2.1 et avant).
            journal "$(basename "$cible") : version précédente remplacée"
        elif [[ -n "$notee" ]]; then
            mv "$cible" "$cible.apres-terminal.$DATE_SAUVEGARDE"
            journal "$(basename "$cible") modifié depuis l'installation : gardé en $(basename "$cible").apres-terminal.$DATE_SAUVEGARDE"
        else
            journal "sauvegarde de $cible"
            mv "$cible" "$cible.avant-terminal.$DATE_SAUVEGARDE"
        fi
    fi
    install -m "$mode" -o "$proprietaire" -g "$(id -gn "$proprietaire")" "$source" "$cible"
    noter_empreinte "$(empreinte "$cible")" "$cible"
    journal "$(basename "$cible") installé"
}

# Raccourcis zsh de fzf (Ctrl-R, Ctrl-T, Alt-C). fzf 0.48 et plus les donne
# par `fzf --zsh` ; avant, ils sont dans /usr/share/doc, que les images Ubuntu
# minimales excluent. Dans ce cas, on prend les fichiers de l'étiquette amont
# exacte de la version installée.
readonly FZF_DEPOT="https://github.com/junegunn/fzf.git"

# version_paquet PAQUET : version amont, installée ou candidate (préparation).
version_paquet() {
    local v
    if [[ "$famille" == arch ]]; then
        v="$(pacman -Q "$1" 2>/dev/null | cut -d' ' -f2)"
        [[ -n "$v" ]] || v="$(pacman "${PACMAN_OPTS[@]}" -Si "$1" 2>/dev/null | sed -n 's/^Version *: //p' | head -n 1)"
        sed -e 's/^[0-9]*://' -e 's/-[^-]*$//' <<<"$v"
        return
    fi
    if [[ "$famille" == redhat ]]; then
        charger_catalogue_dnf
        v="$(rpm -q --qf '%{VERSION}' "$1" 2>/dev/null)" \
            || v="$(awk -v p="$1" '$1 == p { print $2; exit }' <<<"$CATALOGUE_DNF")"
        printf '%s\n' "$v"
        return
    fi
    v="$(dpkg-query -W -f='${Version}' "$1" 2>/dev/null || true)"
    if [[ -z "$v" ]]; then
        v="$(apt-cache "${APT_OPTS[@]}" policy "$1" 2>/dev/null | sed -n 's/^  Candidate: //p')"
    fi
    [[ "$v" != "(none)" ]] || v=""
    # 1:0.44.1-1ubuntu0.2 -> 0.44.1 (époque, révision Debian et suffixes retirés)
    sed -e 's/^[0-9]*://' -e 's/-[^-]*$//' -e 's/[+~].*//' <<<"$v"
}

# telecharger_fzf_shell VERSION DOSSIER : key-bindings.zsh et completion.zsh.
telecharger_fzf_shell() {
    local version="$1" dossier="$2" etiquette tmp
    for etiquette in "v$version" "$version"; do
        git ls-remote --exit-code --tags "$FZF_DEPOT" "refs/tags/$etiquette" >/dev/null 2>&1 || continue
        tmp="$(mktemp -d)"
        git -C "$tmp" init -q
        git -C "$tmp" fetch -q --depth 1 "$FZF_DEPOT" "refs/tags/$etiquette"
        git -C "$tmp" -c advice.detachedHead=false checkout -q FETCH_HEAD
        mkdir -p "$dossier"
        cp "$tmp/shell/key-bindings.zsh" "$tmp/shell/completion.zsh" "$dossier/"
        rm -rf "$tmp"
        return 0
    done
    return 1
}

installer_fzf_shell() {
    local maison="$1" dossier
    [[ $avec_outils -eq 1 ]] && command -v fzf >/dev/null || return 0
    if fzf --zsh >/dev/null 2>&1 || [[ -r /usr/share/doc/fzf/examples/key-bindings.zsh ]]; then
        return 0
    fi
    dossier="$maison/.local/share/terminal/fzf"
    if [[ -f "$dossier/key-bindings.zsh" ]]; then
        journal "raccourcis fzf déjà en place"
        return 0
    fi
    en_tant_que mkdir -p "$dossier"
    if [[ -n "$hors_ligne" ]]; then
        en_tant_que tar -xf "$hors_ligne/sources/fzf-shell.tar" -C "$dossier"
    else
        local tmp
        tmp="$(mktemp -d)"
        telecharger_fzf_shell "$(version_paquet fzf)" "$tmp" || { journal "raccourcis fzf introuvables (ignoré)"; rm -rf "$tmp"; return 0; }
        install -m 0644 -o "$utilisateur" -g "$(id -gn "$utilisateur")" "$tmp"/*.zsh "$dossier/"
        rm -rf "$tmp"
    fi
    journal "raccourcis fzf installés ($(version_paquet fzf))"
}

# Neovim : init.lua et mini.nvim (paquet natif, sans gestionnaire d'extensions).
dossier_mini() { printf '%s/.local/share/nvim/site/pack/terminal/start/mini.nvim' "$1"; }

installer_neovim() {
    local maison="$1"
    [[ $avec_outils -eq 1 ]] && command -v nvim >/dev/null || return 0
    en_tant_que mkdir -p "$(dirname "$(dossier_mini "$maison")")" "$maison/.config/nvim"
    recuperer mini.nvim "$MINI_DEPOT" "$MINI_COMMIT" "$(dossier_mini "$maison")"
    poser "$RACINE/config/nvim/init.lua" "$maison/.config/nvim/init.lua"
}

# Le MOTD est commun au système ; le motd statique n'est pas touché.
installer_motd() {
    if [[ "$famille" != debian ]]; then
        poser "$RACINE/config/motd-avalon" "$MOTD_COMMANDE" 0755 root
        poser "$RACINE/config/profil-motd.sh" "$MOTD_PROFIL" 0644 root
    else
        mkdir -p "$(dirname "$MOTD_DEBIAN")"
        poser "$RACINE/config/motd-avalon" "$MOTD_DEBIAN" 0755 root
    fi
}

# Dossier d'état : le shell d'origine, pour pouvoir le rendre.
dossier_etat() { printf '%s/.local/state/terminal' "$1"; }

# fixer_shell SHELL : chsh n'est pas installé partout (Fedora, Rocky Linux 9).
fixer_shell() {
    if command -v chsh >/dev/null; then
        chsh -s "$1" "$utilisateur"
    else
        usermod -s "$1" "$utilisateur"
    fi
}

changer_shell_de_connexion() {
    local maison="$1" zsh actuel etat
    zsh="$(command -v zsh)"
    actuel="$(getent passwd "$utilisateur" | cut -d: -f7)"
    if [[ "$actuel" == "$zsh" ]]; then
        journal "zsh est déjà le shell de $utilisateur"
        return
    fi
    etat="$(dossier_etat "$maison")"
    en_tant_que mkdir -p "$etat"
    [[ -f "$etat/shell-avant" ]] || printf '%s\n' "$actuel" | en_tant_que tee "$etat/shell-avant" >/dev/null
    fixer_shell "$zsh"
    journal "shell de $utilisateur : $zsh"
}

# derniere_sauvegarde CHEMIN : la sauvegarde la plus récente, ou rien.
derniere_sauvegarde() {
    local s
    s="$(compgen -G "$1.avant-terminal.*" | sort | tail -n 1 || true)"
    printf '%s' "$s"
}

# restaurer CHEMIN [MODELE] : remet la dernière sauvegarde, ou retire ce que le
# script a posé. Un fichier modifié depuis (différent de MODELE) est gardé de
# côté plutôt qu'effacé.
restaurer() {
    local cible="$1" modele="${2:-}" sauvegarde
    sauvegarde="$(derniere_sauvegarde "$cible")"
    if [[ -n "$modele" && -f "$cible" ]] && ! cmp -s "$modele" "$cible"; then
        mv -- "$cible" "$cible.apres-terminal.$DATE_SAUVEGARDE"
        journal "$(basename "$cible") modifié depuis l'installation : gardé en $(basename "$cible").apres-terminal.$DATE_SAUVEGARDE"
    elif [[ -e "$cible" ]]; then
        rm -rf -- "$cible"
    fi
    oublier_empreinte "$cible"
    if [[ -n "$sauvegarde" ]]; then
        mv -- "$sauvegarde" "$cible"
        journal "$(basename "$cible") restauré depuis $(basename "$sauvegarde")"
    elif [[ -n "$modele" || -e "$cible" ]]; then
        journal "$(basename "$cible") retiré"
    fi
}

# ajouts_personnels DOSSIER : vrai si custom/ contient autre chose que les
# exemples d'Oh My Zsh et les extensions posées par ce script.
ajouts_personnels() {
    local custom="$1/custom" chemin
    [[ -d "$custom" ]] || return 1
    while IFS= read -r chemin; do
        case "$chemin" in
            example.zsh | plugins | themes | plugins/example | plugins/example/* | themes/example.zsh-theme) ;;
            plugins/zsh-autosuggestions* | plugins/zsh-syntax-highlighting* | plugins/zsh-completions*) ;;
            *) return 0 ;;
        esac
    done < <(cd "$custom" && find . -mindepth 1 -maxdepth 2 -printf '%P\n')
    return 1
}

desinstaller() {
    local maison="$1" etat shell_avant
    etat="$(dossier_etat "$maison")"
    if [[ -f "$etat/shell-avant" ]]; then
        shell_avant="$(<"$etat/shell-avant")"
        if [[ -x "$shell_avant" ]]; then
            fixer_shell "$shell_avant"
            journal "shell de $utilisateur : $shell_avant"
        fi
    fi
    restaurer "$maison/.zshrc" "$RACINE/config/zshrc"
    restaurer "$maison/.tmux.conf" "$RACINE/config/tmux.conf"
    if [[ -e "$maison/.vimrc" ]]; then
        restaurer "$maison/.vimrc" "$RACINE/config/vimrc"
    fi
    if [[ -e "$maison/.config/nvim/init.lua" ]]; then
        restaurer "$maison/.config/nvim/init.lua" "$RACINE/config/nvim/init.lua"
        rmdir "$maison/.config/nvim" 2>/dev/null || true
    fi
    rm -rf -- "$maison/.local/share/nvim/site/pack/terminal"
    local motd
    for motd in "$MOTD_DEBIAN" "$MOTD_COMMANDE"; do
        [[ ! -e "$motd" ]] || restaurer "$motd" "$RACINE/config/motd-avalon"
    done
    [[ ! -e "$MOTD_PROFIL" ]] || restaurer "$MOTD_PROFIL" "$RACINE/config/profil-motd.sh"
    if ajouts_personnels "$maison/.oh-my-zsh"; then
        mv -- "$maison/.oh-my-zsh" "$maison/.oh-my-zsh.apres-terminal.$DATE_SAUVEGARDE"
        journal ".oh-my-zsh contient des ajouts personnels : gardé en .oh-my-zsh.apres-terminal.$DATE_SAUVEGARDE"
        local sauvegarde
        sauvegarde="$(derniere_sauvegarde "$maison/.oh-my-zsh")"
        [[ -z "$sauvegarde" ]] || mv -- "$sauvegarde" "$maison/.oh-my-zsh"
    else
        restaurer "$maison/.oh-my-zsh"
    fi
    if [[ -f "$EMPREINTES" ]]; then
        # Tout ce qui était posé dans le dossier du compte (Oh My Zsh, ses
        # extensions, mini.nvim).
        awk -v d="$maison" 'index($2, d "/") != 1' "$EMPREINTES" >"$EMPREINTES.tmp" \
            && mv "$EMPREINTES.tmp" "$EMPREINTES"
    fi
    if [[ -f "$EMPREINTES" && ! -s "$EMPREINTES" ]]; then
        rm -f -- "$EMPREINTES"
        rmdir "$(dirname "$EMPREINTES")" 2>/dev/null || true
    fi
    rm -rf -- "$etat" "$maison/.local/share/terminal"
    journal "désinstallé pour $utilisateur (les paquets restent installés)"
}

# preparer_hors_ligne DOSSIER : paquet complet pour une machine sans réseau de
# la même distribution : script, configurations, dépôt apt local (paquets et
# toutes leurs dépendances) et sources git épinglées.
# preparer_paquets_arch DOSSIER : toutes les dépendances (base locale vide,
# donc rien n'est supposé installé) et l'index du dépôt pacman local.
preparer_paquets_arch() {
    local sortie="$1" base paquets
    pacman -Syu --noconfirm --needed git ca-certificates >/dev/null
    mapfile -t paquets < <(paquets_voulus)
    base="$(mktemp -d)"
    # pacman 7 télécharge sous le compte alpm : il doit pouvoir traverser la base.
    chmod 0755 "$base"
    mkdir -p "$base/local" "$sortie/paquets"
    pacman -Sy --dbpath "$base" --noconfirm >/dev/null
    journal "téléchargement de ${paquets[*]} et de toutes leurs dépendances"
    pacman -Sw --dbpath "$base" --cachedir "$sortie/paquets" --noconfirm "${paquets[@]}" >/dev/null
    rm -rf "$base" "$sortie/paquets"/download-* 2>/dev/null || true
    find "$sortie/paquets" -maxdepth 1 -name '*.pkg.tar.*' ! -name '*.sig' -print0 \
        | xargs -0 repo-add -q "$sortie/paquets/terminal.db.tar.gz" >/dev/null
    printf '%s\n' "${paquets[@]}" >"$sortie/paquets/LISTE"
}

# preparer_paquets_redhat DOSSIER : les paquets, toutes leurs dépendances
# (installées ici ou non) et l'index du dépôt dnf local.
preparer_paquets_redhat() {
    local sortie="$1" paquets
    activer_epel
    dnf -q -y install git ca-certificates createrepo_c >/dev/null
    # dnf 4 : la commande download est une extension.
    dnf download --help >/dev/null 2>&1 || dnf -q -y install dnf-plugins-core >/dev/null
    mapfile -t paquets < <(paquets_voulus)
    mkdir -p "$sortie/rpms"
    journal "téléchargement de ${paquets[*]} et de toutes leurs dépendances"
    dnf -q download --resolve --alldeps --destdir "$sortie/rpms" "${paquets[@]}" >/dev/null
    # Les paquets issus des mêmes sources que ceux demandés (vim-minimal pour
    # vim-enhanced) : une cible qui en a un plus ancien doit pouvoir le mettre
    # à jour en même temps, sinon dnf refuse l'installation.
    local freres archs
    archs=(--arch "$(uname -m)" --arch noarch)
    mapfile -t freres < <(dnf -q repoquery --latest-limit 1 "${archs[@]}" --qf '%{name} %{sourcerpm}\n' 2>/dev/null \
        | awk -v demandes="${paquets[*]}" '
            BEGIN { n = split(demandes, d, " "); for (i = 1; i <= n; i++) voulu[d[i]] = 1 }
            NF == 2 { source[$1] = $2; if ($1 in voulu) garde[$2] = 1 }
            END { for (p in source) if (source[p] in garde && !(p in voulu)) print p }' | sort)
    if [[ ${#freres[@]} -gt 0 ]]; then
        dnf -q download "${archs[@]}" --destdir "$sortie/rpms" "${freres[@]}" >/dev/null
    fi
    # dnf download ne vérifie pas les signatures (apt et pacman le font) : rpm
    # s'en charge ici, avec les clés de la distribution et, s'il sert, d'EPEL.
    local cle verdict
    if epel_actif; then
        for cle in /etc/pki/rpm-gpg/RPM-GPG-KEY-EPEL-*; do
            [[ -f "$cle" ]] && { rpmkeys --import "$cle" 2>/dev/null || true; }
        done
    fi
    if ! verdict="$(rpmkeys --define '_pkgverify_level signature' --checksig "$sortie"/rpms/*.rpm 2>&1)"; then
        printf '%s\n' "$verdict" | grep -v ' OK$' >&2 || true
        erreur "signature absente ou invalide parmi les paquets téléchargés"
    fi
    journal "signatures des paquets vérifiées"
    createrepo_c -q "$sortie/rpms" >/dev/null
    printf '%s\n' "${paquets[@]}" >"$sortie/rpms/LISTE"
}

preparer_hors_ligne() {
    local sortie="$1"
    [[ ! -e "$sortie" ]] || erreur "$sortie existe déjà"
    mkdir -p "$sortie/sources"
    cp -r "$RACINE/terminal.sh" "$RACINE/config" "$RACINE/LICENSE" "$RACINE/README.md" "$RACINE/README.en.md" "$sortie/"
    systeme_cible >"$sortie/SYSTEME"

    local paquets tous
    if [[ "$famille" == arch ]]; then
        preparer_paquets_arch "$sortie"
        mapfile -t paquets <"$sortie/paquets/LISTE"
    elif [[ "$famille" == redhat ]]; then
        preparer_paquets_redhat "$sortie"
        mapfile -t paquets <"$sortie/rpms/LISTE"
    else
        export DEBIAN_FRONTEND=noninteractive
        apt-get update -qq
        apt-get install -y -qq --no-install-recommends git ca-certificates apt-utils >/dev/null
        mkdir -p "$sortie/debs"
        mapfile -t paquets < <(paquets_voulus)
        # Toutes les dépendances, installées ici ou non : la cible peut être plus
        # dépouillée que cette machine. Les noms virtuels (<…>) sont écartés.
        mapfile -t tous < <(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances "${paquets[@]}" \
            | grep -v -e '^ ' -e '^<' | sed 's/:any$//' | sort -u)
        journal "téléchargement de ${#tous[@]} paquets (${paquets[*]} et leurs dépendances)"
        chown _apt "$sortie/debs" 2>/dev/null || true
        # Les paquets issus des mêmes sources que ceux demandés (vim-tiny pour
        # vim) : une cible qui en a un plus ancien le met à jour en même temps,
        # au lieu de le voir retiré.
        local freres
        mapfile -t freres < <(apt-cache dumpavail | awk -v demandes="${paquets[*]}" '
            BEGIN { n = split(demandes, d, " "); for (i = 1; i <= n; i++) voulu[d[i]] = 1 }
            /^Package:/ { p = $2; s = p }
            /^Source:/ { s = $2 }
            /^$/ { if (p != "") { source[p] = s; if (p in voulu) garde[s] = 1 }; p = "" }
            END { for (p in source) if (source[p] in garde) print p }')
        mapfile -t tous < <(printf '%s\n' "${tous[@]}" "${freres[@]}" | sort -u)
        (cd "$sortie/debs" && apt-get download -qq "${tous[@]}")
        (cd "$sortie/debs" && apt-ftparchive packages . >Packages 2>/dev/null)
        # Avec un fichier Release, apt ne cherche que l'index présent, sans
        # avertir pour chaque format compressé absent.
        apt-ftparchive release "$sortie/debs" >"$sortie/Release" && mv "$sortie/Release" "$sortie/debs/Release"
    fi

    local ligne nom depot commit
    telecharger root "$OMZ_DEPOT" "$OMZ_COMMIT" "$sortie/sources/ohmyzsh"
    for ligne in "${PLUGINS[@]}"; do
        read -r nom depot commit <<<"$ligne"
        telecharger root "$depot" "$commit" "$sortie/sources/$nom"
    done
    if [[ $avec_outils -eq 1 && "$famille" == debian ]]; then
        telecharger_fzf_shell "$(version_paquet fzf)" "$sortie/sources/fzf-shell" \
            || erreur "raccourcis zsh de fzf $(version_paquet fzf) introuvables"
    fi
    if printf '%s\n' "${paquets[@]}" | grep -qx neovim; then
        telecharger root "$MINI_DEPOT" "$MINI_COMMIT" "$sortie/sources/mini.nvim"
    fi
    for nom in ohmyzsh fzf-shell mini.nvim $(printf '%s\n' "${PLUGINS[@]}" | cut -d' ' -f1); do
        [[ -d "$sortie/sources/$nom" ]] || continue
        tar -cf "$sortie/sources/$nom.tar" -C "$sortie/sources/$nom" .
        rm -rf "${sortie:?}/sources/$nom"
    done
    chown -R root:root "$sortie"
    local empreintes
    empreintes="$(cd "$sortie" && find . -type f -printf '%P\n' | sort | xargs -d '\n' sha256sum)"
    printf '%s\n' "$empreintes" >"$sortie/SHA256SUMS"
    journal "paquet hors ligne prêt : $sortie ($(du -sh "$sortie" | cut -f1)) pour $(cat "$sortie/SYSTEME")"
    journal "sur la cible : sudo ./terminal.sh --hors-ligne (depuis ce dossier)"
}

main() {
    lire_options "$@"
    verifier_systeme
    if [[ "$action" == preparer ]]; then
        preparer_hors_ligne "$preparation"
        return
    fi

    local maison
    maison="$(getent passwd "$utilisateur" | cut -d: -f6)"
    [[ -d "$maison" ]] || erreur "dossier personnel absent : $maison"

    if [[ "$action" == desinstaller ]]; then
        desinstaller "$maison"
        return
    fi

    if [[ -n "$hors_ligne" ]]; then
        hors_ligne="$(cd "$hors_ligne" && pwd)"
        [[ -f "$hors_ligne/SHA256SUMS" ]] || erreur "SHA256SUMS absent : ce dossier n'est pas un paquet hors ligne"
        (cd "$hors_ligne" && sha256sum --quiet -c SHA256SUMS) || erreur "paquet hors ligne altéré"
        journal "empreintes du paquet hors ligne vérifiées"
    fi
    installer_paquets
    installer_oh_my_zsh "$maison"
    poser "$RACINE/config/zshrc" "$maison/.zshrc"
    poser "$RACINE/config/tmux.conf" "$maison/.tmux.conf"
    if [[ $avec_outils -eq 1 ]]; then
        poser "$RACINE/config/vimrc" "$maison/.vimrc"
    fi
    installer_fzf_shell "$maison"
    installer_neovim "$maison"
    if [[ $avec_motd -eq 1 ]]; then
        installer_motd
    fi
    if [[ $changer_shell -eq 1 ]]; then
        changer_shell_de_connexion "$maison"
    fi
    journal "terminé pour $utilisateur"
    if [[ $changer_shell -eq 1 ]]; then
        journal "le shell de connexion change à la prochaine session : déconnecte-toi puis"
        journal "reconnecte-toi (une nouvelle fenêtre de terminal ne suffit pas)."
        journal "Pour essayer tout de suite dans ce terminal : exec zsh -l"
    fi
    journal "tmux s'ouvre d'office, ls et cat passent par eza et bat : pour s'en passer,"
    journal "TERMINAL_SANS_TMUX=1 ou TERMINAL_SANS_ALIAS=1 dans ~/.zshenv (voir le README)."
}

main "$@"
