# Changements

## [2.4.0] - 2026-12-27

### Ajouté
- Fedora, Rocky Linux 9 et 10, AlmaLinux 9 et 10 : installation en ligne et
  sans réseau, paquet hors ligne joint à chaque version. Sous Rocky Linux et
  AlmaLinux, la plupart des outils viennent d'EPEL : `--epel` l'active, le
  script n'ajoute pas ce dépôt de lui-même. La préparation d'un paquet hors
  ligne vérifie la signature de chaque paquet téléchargé.
- Le message de fin rappelle les réglages `TERMINAL_SANS_TMUX=1` et
  `TERMINAL_SANS_ALIAS=1`.

### Corrigé
- Paquet hors ligne : il joint les paquets issus des mêmes sources que ceux
  qu'il installe (`vim-tiny` avec `vim`). Sur une cible moins à jour que le
  paquet, ils sont mis à jour ensemble ; avant, apt retirait `vim-tiny`.
- Installation hors ligne sous Arch et CachyOS : un paquet décompressé dans
  un dossier personnel fermé aux autres comptes s'installe ; pacman 7 ne
  parvenait pas à le lire.
- Installation hors ligne sous Debian et Ubuntu : apt n'avertit plus pour
  chaque index compressé absent du paquet.
- Le MOTD ne s'affiche qu'une fois là où `/etc/profile.d` est relu dans chaque
  shell.

### Modifié
- README : l'installation sans réseau et la désinstallation passent en tête,
  avec des démonstrations animées.

## [2.3.1] - 2026-12-25

### Corrigé
- Neovim : l'explorateur et la recherche de fichiers n'affichent plus
  d'icônes, rendues en carrés sur un poste sans police « Nerd Font ».
- La suggestion de commande s'affiche en gris, et non plus en magenta souligné
  sur fond cyan.

### Modifié
- README en français et en anglais, dans deux fichiers, avec des captures ; le
  paquet hors ligne contient les deux.

## [2.3.0] - 2026-12-20

### Modifié
- Nouveau MOTD : le logo AVALON NETWORK (triangle et vagues) à gauche,
  l'état du système à droite, en menthe. Mémoire et disque ont une jauge
  (jaune dès 70 %, rouge dès 90 %) ; la durée de fonctionnement est en
  français. Aucune ligne ne dépasse 79 colonnes : une valeur trop longue est
  coupée, les adresses qui ne tiennent pas sont omises.

### Corrigé
- Après une mise à jour, `--desinstaller` restaure l'état d'origine des
  fichiers posés par le script (MOTD, `.zshrc`, Oh My Zsh), et non leur
  version précédente.
- `--desinstaller` ne garde plus de `.oh-my-zsh.apres-terminal.*` sans ajout
  personnel.

## [2.2.1] - 2026-12-19

### Corrigé
- Le MOTD s'affiche aussi dans les terminaux du bureau : dans la première
  fenêtre de chaque session tmux (tmux le cachait), ou à chaque terminal sans
  tmux. `TERMINAL_SANS_MOTD=1` le coupe.
- Le message de fin dit qu'il faut rouvrir une session pour changer de shell.

## [2.2.0] - 2026-12-19

### Ajouté
- Arch Linux et CachyOS : mêmes outils, Neovim et MOTD (affiché à la
  connexion par `/etc/profile.d`), installation hors ligne comprise. Sans base
  de paquets ou avec `--maj`, le système est mis à jour en entier
  (`pacman -Syu`), jamais en partie.

### Corrigé
- Le MOTD n'exige plus la commande `hostname`.

## [2.1.0] - 2026-12-19

### Ajouté
- Neovim avec mini.nvim, là où la distribution a Neovim 0.9 ou plus (Debian 13,
  Ubuntu 24.04) : explorateur de fichiers, recherche floue de fichiers et de
  texte, état git dans la marge, complétion, aide des raccourcis après Espace.
  Il devient l'éditeur par défaut (`v`), vim reste installé.

## [2.0.0] - 2026-12-19

### Ajouté
- Outils modernes en ligne de commande (`eza`, `bat`, `fd`, `ripgrep`, `fzf`,
  `zoxide`, `btop`, `ncdu`, `duf`, `delta`, `jq`, `tree`). `--sans-outils` les
  écarte, `TERMINAL_SANS_ALIAS=1` garde `ls` et `cat`.
- vim et un `.vimrc` sans extension (numéros relatifs, annulation persistante,
  recherche intelligente, espaces visibles).
- MOTD : bannière et état du système à chaque connexion ; `motd` le réaffiche,
  `--sans-motd` ne le pose pas.
- Installation hors ligne : `--preparer-hors-ligne` construit un paquet,
  `--hors-ligne` l'installe sans réseau. Paquets fournis pour Debian 12 et 13 et
  Ubuntu 22.04 et 24.04.
- `--desinstaller` : rend le shell d'origine, restaure les fichiers sauvegardés
  et garde de côté ceux modifiés depuis l'installation.
- `--utilisateur`, `--maj`, `--garder-shell`, `--version` et `--aide`.

### Modifié
- Configure le compte choisi (celui qui lance `sudo` par défaut) au lieu de root.
- Oh My Zsh et les extensions sont récupérés à des commits épinglés et
  vérifiés ; plus aucun script distant exécuté. La mise à jour automatique
  d'Oh My Zsh est coupée.
- Les fichiers remplacés sont sauvegardés avec la date ; relancer le script ne
  refait que ce qui manque.
- `zsh-completions` passe par `fpath` (comme le demande sa documentation) et
  `zsh-syntax-highlighting` est chargée en dernier.
- tmux : couleurs 24 bits, historique de 50 000 lignes, fenêtres numérotées
  à partir de 1.

### Corrigé
- Échec sur un système neuf (`git` et `curl` exigés avant leur installation).
- `.zshrc` écrasé juste après l'ajout des extensions.
- Shell ouvert sur un code d'erreur quand `/etc/motd` n'existe pas.
- Chemin d'Oh My Zsh codé en dur et journal écrit dans le dossier courant.

## [1.0] - 2023-03-27

Première version.

[2.3.1]: https://github.com/AVALON-NETWORK/terminal/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/AVALON-NETWORK/terminal/compare/v2.2.1...v2.3.0
[2.2.1]: https://github.com/AVALON-NETWORK/terminal/compare/v2.2.0...v2.2.1
[2.2.0]: https://github.com/AVALON-NETWORK/terminal/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/AVALON-NETWORK/terminal/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/AVALON-NETWORK/terminal/compare/63bf2ff...v2.0.0
