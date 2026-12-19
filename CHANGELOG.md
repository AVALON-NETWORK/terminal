# Changements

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

[2.0.0]: https://github.com/AVALON-NETWORK/terminal/compare/63bf2ff...v2.0.0
