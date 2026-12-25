# terminal

[![CI](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml/badge.svg)](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml)

**Français** · [English](README.en.md)

Un terminal complet et prêt à l'emploi pour Debian, Ubuntu, Arch Linux et
CachyOS, installé en une commande, en ligne ou sans réseau.

![L'accueil AVALON NETWORK et l'état du système à la connexion, puis la liste d'un dossier avec l'état git de chaque fichier](docs/captures/accueil.png)

## Installation

```sh
git clone https://github.com/AVALON-NETWORK/terminal.git
cd terminal
sudo ./terminal.sh                  # pour le compte qui lance sudo
sudo ./terminal.sh -u alice         # pour un autre compte
```

Le shell de connexion change à la session suivante : déconnecte-toi puis
reconnecte-toi (ou essaie tout de suite avec `exec zsh -l`). Rien n'est perdu :
chaque fichier remplacé est sauvegardé, et `--desinstaller` rend l'état d'avant.

## Ce que tu obtiens

| Recherche floue (Ctrl-T) avec aperçu | Neovim : `Espace` liste les raccourcis |
|---|---|
| ![fzf filtre les fichiers du dossier et affiche le contenu coloré du fichier choisi](docs/captures/recherche.png) | ![Neovim ouvert sur un fichier Python, avec la liste des raccourcis de la touche Espace](docs/captures/neovim.png) |

| Arbre par eza, contenu par bat | Différences git par delta |
|---|---|
| ![La commande lt affiche l'arbre du dossier, cat colore un fichier TOML](docs/captures/fichiers.png) | ![git diff affiche les lignes retirées et ajoutées avec la coloration du langage](docs/captures/git.png) |

| Domaine | Outils |
|---|---|
| Shell | zsh, Oh My Zsh (thème `obraun`), suggestions, coloration syntaxique, complétions |
| Fichiers | `ls` par **eza** (couleurs, état git, `ll`, `la`, `lt` en arbre), `cat` et `man` par **bat** |
| Recherche | **fd** (fichiers), **ripgrep** (`rg`, contenu), **fzf** : Ctrl-R historique, Ctrl-T fichiers avec aperçu, Alt-C dossiers |
| Navigation | **zoxide** : `z projet` saute dans un dossier déjà visité, `zi` le choisit |
| Système | **btop** (processus), **ncdu** (place disque), **duf** (partitions), **jq**, **tree** |
| git | **delta** : diffs lisibles avec coloration syntaxique |
| Édition | **Neovim** et mini.nvim (Debian 13, Ubuntu 24.04, Arch, CachyOS) : explorateur, recherche floue, git dans la marge, complétion, aide des raccourcis ; **vim** et son `.vimrc` partout |
| Sessions | **tmux** (souris, couleurs 24 bits), une session par utilisateur ouverte d'office |
| Accueil | MOTD AVALON NETWORK : logo, état du système et jauges mémoire et disque (79 colonnes au plus), à la connexion et dans chaque nouvelle session de terminal |

Tous les paquets viennent des dépôts officiels de la distribution. Quand l'un
manque (`eza` et `delta` sur les versions anciennes de Debian et Ubuntu), le
script prend son remplaçant (`exa`) ou s'en passe.

Sous Arch et CachyOS, le script n'installe jamais par une mise à jour partielle :
il utilise la base de paquets présente, ou met tout le système à jour
(`pacman -Syu`) quand elle manque ou avec `--maj`. Le MOTD s'y affiche à la
connexion par `/etc/profile.d`.

### Neovim

Espace est la touche principale ; appuie dessus et attends pour voir la liste.

| Touches | Action |
|---|---|
| `Espace e` / `Espace E` | explorateur de fichiers (dossier du fichier / dossier courant) |
| `Espace f` / `Espace /` | chercher un fichier / chercher dans les fichiers |
| `Espace b`, `Espace o`, `Espace h` | tampons ouverts, fichiers récents, aide |
| `Espace g d` / `g c` / `g h` | git : différences en surimpression, commits, modifications |
| `Espace w`, `Espace q` | enregistrer, fermer |

Les extensions sont posées à une version épinglée par le script, et le paquet
hors ligne les contient : Neovim ne télécharge rien. Aucune police particulière
n'est requise sur le poste.

## Options

| Option | Effet |
|---|---|
| `-u`, `--utilisateur NOM` | compte à configurer (défaut : celui qui lance `sudo`) |
| `--maj` | met aussi le système à jour (`apt-get upgrade`, `pacman -Syu`) |
| `--sans-outils` | zsh, Oh My Zsh et tmux seulement |
| `--sans-motd` | ne pose pas le message d'accueil du système |
| `--garder-shell` | ne change pas le shell de connexion |
| `--hors-ligne [DOSSIER]` | installe depuis un paquet hors ligne |
| `--preparer-hors-ligne DOSSIER` | prépare ce paquet |
| `--desinstaller` | remet le compte dans son état d'avant |
| `-V`, `--version` / `-h`, `--aide` | version / aide |

| Variable | Effet |
|---|---|
| `TERMINAL_SANS_TMUX=1` | pas de session tmux automatique |
| `TERMINAL_SANS_ALIAS=1` | `ls` et `cat` d'origine |
| `TERMINAL_SANS_MOTD=1` | pas de MOTD dans les terminaux |
| `AVALON_MOTD_SANS_COULEUR=1` | MOTD en noir et blanc |

## Sans réseau

Chaque [version](https://github.com/AVALON-NETWORK/terminal/releases) joint un
paquet par distribution (Debian 12 et 13, Ubuntu 22.04 et 24.04, Arch,
CachyOS) : les paquets et toutes leurs dépendances, Oh My Zsh et les
extensions, avec leurs empreintes. Arch et CachyOS évoluent en continu : leur
paquet est à jour au jour de la version ; plus il vieillit, plus la cible doit
dater de la même période.

```sh
sha256sum -c SHA256SUMS --ignore-missing      # ou : gh attestation verify <fichier> --repo AVALON-NETWORK/terminal
tar -xzf terminal-2.3.1-debian-12.tar.gz
sudo ./terminal-2.3.1-debian-12/terminal.sh --hors-ligne
```

Pour une autre version de distribution, prépare le paquet sur une machine
connectée identique : `sudo ./terminal.sh --preparer-hors-ligne /chemin/paquet`.
Le paquet refuse de s'installer sur une autre distribution et vérifie ses
empreintes avant tout ; apt ou pacman n'y prend que ce qui manque, sans toucher
aux sources du système.

## Mise à jour et désinstallation

```sh
git pull && sudo ./terminal.sh      # passe aux versions épinglées suivantes
sudo ./terminal.sh --desinstaller   # rend le shell et les fichiers d'origine
```

Relancé, le script ne refait que ce qui manque. Les fichiers d'avant la
première installation sont sauvegardés (`.avant-terminal.<date>`) ; ceux qu'il
a posés sont reconnus par leurs empreintes (`/var/lib/terminal`) et remplacés
à la mise à jour. Oh My Zsh ne se met pas à jour seul : il quitterait le commit
vérifié. La désinstallation restaure les sauvegardes et le shell d'origine,
retire le MOTD, et garde de côté tout fichier modifié depuis
(`.apres-terminal.<date>`), jamais effacé. Les paquets restent installés.

## Qualité

Chaque changement est testé sur les six distributions (Debian 12 et 13,
Ubuntu 22.04 et 24.04, Arch, CachyOS) : installation en ligne et sans réseau,
chaque outil et chaque raccourci vérifié, second passage, temps de démarrage
de zsh et désinstallation. Aucun script distant n'est exécuté : Oh My Zsh et les
extensions sont récupérés à des commits épinglés. `scripts/epinglages.sh`
signale les nouvelles versions des dépendances épinglées, et `--appliquer` les
reporte.

## Licence

MIT, voir [LICENSE](LICENSE).
