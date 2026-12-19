# shellcheck shell=sh
# /etc/profile.d/avalon-motd.sh posé par terminal.sh (Arch, CachyOS) :
# pam_motd n'y exécute pas de scripts, le MOTD s'affiche donc ici, une fois par
# connexion interactive, hors de tmux.
case $- in
    *i*) [ -z "${TMUX:-}" ] && [ -x /usr/local/bin/avalon-motd ] && /usr/local/bin/avalon-motd ;;
esac
true
