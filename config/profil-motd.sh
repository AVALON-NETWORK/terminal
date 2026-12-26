# shellcheck shell=sh
# /etc/profile.d/avalon-motd.sh posé par terminal.sh (Arch, CachyOS, famille
# Red Hat) : pam_motd n'y exécute pas de scripts, le MOTD s'affiche donc ici, une fois par
# connexion interactive, hors de tmux. Fedora et ses dérivés relisent ce
# dossier dans chaque shell interactif, parfois deux fois : la marque (propre à
# ce shell, non exportée) évite la répétition et prévient le .zshrc.
case $- in
    *i*)
        if [ -z "${TMUX:-}" ] && [ -z "${AVALON_MOTD_AFFICHE:-}" ] && [ -x /usr/local/bin/avalon-motd ]; then
            /usr/local/bin/avalon-motd
            AVALON_MOTD_AFFICHE=1
        fi
        ;;
esac
true
