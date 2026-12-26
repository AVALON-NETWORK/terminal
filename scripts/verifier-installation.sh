#!/usr/bin/env bash
# verifier-installation.sh COMPTE : contrôle une installation de terminal.sh
# (utilisé par la CI, en ligne comme hors ligne). Sort en erreur au premier écart.
# Les commandes zsh sont passées telles quelles, entre apostrophes.
# shellcheck disable=SC2016
set -euo pipefail
compte="${1:?compte attendu}"
maison="$(getent passwd "$compte" | cut -d: -f6)"
ok() { printf 'ok   %s\n' "$*"; }
echec() { printf 'ÉCHEC %s\n' "$*" >&2; exit 1; }

[[ "$(getent passwd "$compte" | cut -d: -f7)" == "$(command -v zsh)" ]] || echec "shell de connexion"
ok "zsh est le shell de $compte"

for f in .zshrc .tmux.conf .vimrc .oh-my-zsh; do
    [[ "$(stat -c %U "$maison/$f")" == "$compte" ]] || echec "propriétaire de $f"
done
grep -q "installé par terminal.sh" "$maison/.zshrc" || echec ".zshrc non posé"
for p in zsh-autosuggestions zsh-syntax-highlighting zsh-completions; do
    [[ -d "$maison/.oh-my-zsh/custom/plugins/$p/.git" ]] || echec "extension $p"
done
ok "fichiers et extensions"

# Ce que les dépôts d'une distribution n'ont pas : eza manque à EPEL (Rocky
# Linux, AlmaLinux), zoxide à EPEL 10. Partout ailleurs, l'absence est un écart.
# shellcheck disable=SC1091
systeme="$(. /etc/os-release && v="${VERSION_ID:-}" && printf '%s %s' "${ID:-}" "${v%%.*}")"
case "$systeme" in
    "rocky 9" | "almalinux 9") tolere=" eza " ;;
    "rocky 10" | "almalinux 10") tolere=" eza zoxide " ;;
    *) tolere="" ;;
esac
un_de() { local c; for c in "$@"; do command -v "$c" >/dev/null && { echo "$c"; return; }; done; return 1; }
for groupe in "eza exa" "bat batcat" "fd fdfind" rg fzf zoxide "btop htop" ncdu duf jq tree vim; do
    # shellcheck disable=SC2086
    if trouve="$(un_de $groupe)"; then
        ok "outil $trouve"
    elif [[ "$tolere" == *" ${groupe%% *} "* ]]; then
        echo "info ${groupe%% *} absent des dépôts de cette distribution"
    else
        echec "outil absent : $groupe"
    fi
done
if command -v delta >/dev/null; then ok "outil delta"; else echo "info delta absent de cette distribution"; fi

# ZSH_ENV=VAR=valeur ajoute une variable d'environnement au shell lancé.
zsh_de() {
    # shellcheck disable=SC2086
    runuser -u "$compte" -- env TERMINAL_SANS_TMUX=1 HOME="$maison" TERM=xterm-256color ${ZSH_ENV:-} zsh -i -c "$1" 2>&1
}
sortie="$(zsh_de 'print -r -- "zsh $ZSH_VERSION, thème $ZSH_THEME"')" || echec "zsh interactif sort en erreur : $sortie"
printf '%s\n' "$sortie"
! grep -qiE "error|erreur|not found|introuvable|no such" <<<"$sortie" || echec "message d'erreur au démarrage de zsh"
zsh_de 'true' >/dev/null || echec "zsh -i -c true ne rend pas 0"
ok "zsh démarre sans erreur et rend 0"

verifier_zsh() {
    local attendu="$1" commande="$2" lu
    lu="$(zsh_de "$commande" | tail -n 1)"
    [[ "$lu" == "$attendu" ]] || echec "$commande : « $lu » au lieu de « $attendu »"
    ok "$commande"
}
verifier_zsh disabled "zstyle -s ':omz:update' mode m; print -r -- \$m"
verifier_zsh "1 1" 'print -r -- ${+functions[_zsh_highlight]} ${+functions[_zsh_autosuggest_start]}'
lu="$(zsh_de 'print -r -- ${aliases[ls]%% *}' | tail -n 1)"
if un_de eza exa >/dev/null; then
    [[ "$lu" == eza || "$lu" == exa ]] || echec "alias ls : « $lu »"
else
    [[ "$lu" == ls ]] || echec "alias ls sans eza : « $lu »"
fi
ok "ls passe par $lu"
lu="$(zsh_de 'print -r -- ${${aliases[cat]%% *}:t}' | tail -n 1)"
[[ "$lu" == bat* ]] || echec "alias cat : « $lu »"
ok "cat passe par $lu"
verifier_zsh 1 'print -r -- ${+widgets[fzf-history-widget]}'
if command -v zoxide >/dev/null; then
    verifier_zsh 1 'print -r -- $(( ${+functions[z]} || ${+aliases[z]} ))'
fi
if command -v nvim >/dev/null; then
    verifier_zsh nvim 'print -r -- $EDITOR'
    lu="$(runuser -u "$compte" -- env HOME="$maison" nvim --headless \
        "+lua for _, m in ipairs({'statusline','files','pick','extra','diff','git','completion','clue'}) do assert(package.loaded['mini.' .. m], m) end" \
        +qa 2>&1)" || echec "Neovim : $lu"
    [[ -z "$lu" ]] || echec "Neovim affiche au démarrage : $lu"
    ok "Neovim $(nvim --version | head -n 1 | cut -d' ' -f2) charge mini.nvim sans message"
    # Les icônes de mini.nvim sont des glyphes « Nerd Font » (zone privée
    # d'Unicode, U+E000 à U+F8FF) : sans cette police, des carrés. L'explorateur
    # et la recherche de fichiers doivent s'en passer.
    # L'attente laisse l'explorateur finir de s'afficher : le quitter avant
    # fait échouer un de ses rappels sous Neovim 0.9.
    lu="$(runuser -u "$compte" -- env HOME="$maison" nvim --headless \
        "+lua require('mini.files').open(vim.fn.expand('~')); vim.wait(300); local t = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n'); assert(#t > 0, 'explorateur vide'); assert(not t:find('\238[\128-\191][\128-\191]') and not t:find('\239[\128-\163][\128-\191]'), 'icône dans l explorateur'); assert(MiniPick.config.source.show == MiniPick.default_show, 'icônes dans la recherche')" \
        +qa! 2>&1)" || echec "Neovim : $lu"
    [[ -z "$lu" ]] || echec "Neovim, icônes : $lu"
    ok "Neovim sans icône de police spéciale"
else
    verifier_zsh vim 'print -r -- $EDITOR'
    echo "info Neovim absent ou trop ancien sur cette distribution : vim seul"
fi
lu="$(ZSH_ENV=TERMINAL_SANS_ALIAS=1 zsh_de 'print -r -- ${aliases[ls]%% *} ${+aliases[cat]}' | tail -n 1)"
[[ "$lu" == "ls 0" ]] || echec "TERMINAL_SANS_ALIAS=1 : « $lu »"
ok "TERMINAL_SANS_ALIAS=1 garde ls et cat d'origine"

if [[ -x /etc/update-motd.d/05-avalon ]]; then
    /etc/update-motd.d/05-avalon >/dev/null || echec "MOTD"
    ok "MOTD (update-motd.d)"
else
    [[ -x /usr/local/bin/avalon-motd && -r /etc/profile.d/avalon-motd.sh ]] || echec "MOTD absent"
    /usr/local/bin/avalon-motd >/dev/null || echec "MOTD"
    lu="$(runuser -u "$compte" -- env HOME="$maison" TERMINAL_SANS_TMUX=1 zsh -l -i -c true 2>&1)"
    [[ "$(grep -c "AVALON NETWORK" <<<"$lu")" == 1 ]] || echec "le MOTD ne s'affiche pas une fois à la connexion"
    ok "MOTD (profile.d, affiché une fois à la connexion)"
fi
for m in /etc/update-motd.d/05-avalon /usr/local/bin/avalon-motd; do
    [[ -x "$m" ]] || continue
    largeur="$(AVALON_MOTD_SANS_COULEUR=1 "$m" | LC_ALL=C.UTF-8 wc -L)"
    (( largeur <= 79 )) || echec "MOTD de $largeur colonnes (79 au plus)"
    ok "MOTD de $largeur colonnes"
done
runuser -u "$compte" -- vim -N -es -c 'qa!' </dev/null || echec "vim refuse le .vimrc"
ok "vim lit le .vimrc"
tmux -L verif -f "$maison/.tmux.conf" new-session -d \; kill-server || echec "tmux refuse sa configuration"
ok "tmux lit sa configuration"

# MOTD dans un terminal du bureau : sans tmux, à l'ouverture ; avec tmux, dans
# la première fenêtre de la session seulement.
lu="$(zsh_de 'true')"
[[ "$(grep -c "AVALON NETWORK" <<<"$lu")" == 1 ]] || echec "MOTD absent ou répété dans un terminal sans tmux"
ok "MOTD une fois à l'ouverture d'un terminal sans tmux"
tmux_de() { runuser -u "$compte" -- env HOME="$maison" TERM=xterm-256color tmux -L verif-motd "$@"; }
tmux_de new-session -d -s essai -x 120 -y 40
sleep 3
[[ "$(tmux_de capture-pane -p -t essai:1 | grep -c "AVALON NETWORK")" == 1 ]] \
    || { tmux_de kill-server; echec "MOTD absent ou répété dans la première fenêtre tmux"; }
tmux_de new-window -t essai
sleep 3
if tmux_de capture-pane -p -t essai:2 | grep -q "AVALON NETWORK"; then
    tmux_de kill-server
    echec "MOTD répété dans la seconde fenêtre tmux"
fi
tmux_de kill-server
ok "MOTD dans la première fenêtre tmux, pas dans les suivantes"
