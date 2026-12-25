# terminal

[![CI](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml/badge.svg)](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml)

[Français](README.md) · **English**

A complete, ready-to-use terminal for Debian, Ubuntu, Arch Linux and CachyOS,
installed with one command, online or fully offline.

![The AVALON NETWORK banner and system status at login, then a directory listing with the git status of each file](docs/captures/accueil.png)

The banner and the script's messages are in French; option names are French
too (`--hors-ligne` means offline, `--desinstaller` means uninstall).

## Install

```sh
git clone https://github.com/AVALON-NETWORK/terminal.git
cd terminal
sudo ./terminal.sh                  # for the account running sudo
sudo ./terminal.sh -u alice         # for another account
```

The login shell changes at the next session: log out and back in (or try it
right away with `exec zsh -l`). Nothing is lost: every replaced file is backed
up, and `--desinstaller` restores the previous state.

## What you get

| Fuzzy search (Ctrl-T) with preview | Neovim: `Space` lists the key bindings |
|---|---|
| ![fzf filters the files of the directory and shows the highlighted content of the selected file](docs/captures/recherche.png) | ![Neovim on a Python file, with the list of bindings under the Space key](docs/captures/neovim.png) |

| Tree by eza, content by bat | git diff by delta |
|---|---|
| ![The lt command prints the directory tree, cat highlights a TOML file](docs/captures/fichiers.png) | ![git diff shows removed and added lines with syntax highlighting](docs/captures/git.png) |

| Area | Tools |
|---|---|
| Shell | zsh, Oh My Zsh (`obraun` theme), suggestions, syntax highlighting, completions |
| Files | `ls` by **eza** (colours, git status, `ll`, `la`, `lt` as a tree), `cat` and `man` by **bat** |
| Search | **fd** (files), **ripgrep** (`rg`, content), **fzf**: Ctrl-R history, Ctrl-T files with preview, Alt-C directories |
| Navigation | **zoxide**: `z project` jumps to a directory you have visited, `zi` picks one |
| System | **btop** (processes), **ncdu** (disk usage), **duf** (partitions), **jq**, **tree** |
| git | **delta**: readable diffs with syntax highlighting |
| Editing | **Neovim** with mini.nvim (Debian 13, Ubuntu 24.04, Arch, CachyOS): file explorer, fuzzy search, git in the margin, completion, key binding help; **vim** and its `.vimrc` everywhere |
| Sessions | **tmux** (mouse, 24-bit colours), one session per user opened automatically |
| Banner | AVALON NETWORK login banner: logo, system status, memory and disk gauges (79 columns at most), at login and in each new terminal session |

All packages come from the official distribution archives. When one is missing
(`eza` and `delta` on older Debian and Ubuntu releases), the script takes its
substitute (`exa`) or does without.

On Arch and CachyOS the script never does a partial upgrade: it uses the
package database already there, or upgrades the whole system (`pacman -Syu`)
when it is missing or with `--maj`. The banner is shown at login through
`/etc/profile.d`.

### Neovim

Space is the leader key; press it and wait to see the list.

| Keys | Action |
|---|---|
| `Space e` / `Space E` | file explorer (directory of the file / current directory) |
| `Space f` / `Space /` | find a file / search in files |
| `Space b`, `Space o`, `Space h` | open buffers, recent files, help |
| `Space g d` / `g c` / `g h` | git: overlay diff, commits, hunks |
| `Space w`, `Space q` | save, close |

Plugins are installed at a version pinned by the script, and the offline
bundle contains them: Neovim downloads nothing. No special font is needed on
your workstation.

## Options

| Option | Effect |
|---|---|
| `-u`, `--utilisateur NAME` | account to set up (default: the one running `sudo`) |
| `--maj` | also upgrade the system (`apt-get upgrade`, `pacman -Syu`) |
| `--sans-outils` | zsh, Oh My Zsh and tmux only |
| `--sans-motd` | do not install the system login banner |
| `--garder-shell` | keep the current login shell |
| `--hors-ligne [DIR]` | install from an offline bundle |
| `--preparer-hors-ligne DIR` | build that bundle |
| `--desinstaller` | put the account back in its previous state |
| `-V`, `--version` / `-h`, `--aide` | version / help |

| Variable | Effect |
|---|---|
| `TERMINAL_SANS_TMUX=1` | no automatic tmux session |
| `TERMINAL_SANS_ALIAS=1` | original `ls` and `cat` |
| `TERMINAL_SANS_MOTD=1` | no banner in terminals |
| `AVALON_MOTD_SANS_COULEUR=1` | black and white banner |

## Offline

Every [release](https://github.com/AVALON-NETWORK/terminal/releases) ships one
bundle per distribution (Debian 12 and 13, Ubuntu 22.04 and 24.04, Arch,
CachyOS): the packages and all their dependencies, Oh My Zsh and the plugins,
with their checksums. Arch and CachyOS are rolling: their bundle is current on
the release day; the older it gets, the closer in age the target must be.

```sh
sha256sum -c SHA256SUMS --ignore-missing      # or: gh attestation verify <file> --repo AVALON-NETWORK/terminal
tar -xzf terminal-2.3.1-debian-12.tar.gz
sudo ./terminal-2.3.1-debian-12/terminal.sh --hors-ligne
```

For another distribution release, build the bundle on an identical connected
host: `sudo ./terminal.sh --preparer-hors-ligne /path/bundle`. A bundle refuses
to install on another distribution and checks its checksums first; apt or
pacman takes from it only what is missing, without touching the system's
package sources.

## Update and uninstall

```sh
git pull && sudo ./terminal.sh      # moves to the next pinned versions
sudo ./terminal.sh --desinstaller   # restores the original shell and files
```

Run again, the script only does what is missing. Files that existed before the
first installation are backed up (`.avant-terminal.<date>`); those it installed
are recognised by their checksums (`/var/lib/terminal`) and replaced on update.
Oh My Zsh does not update itself: it would leave the verified commit.
Uninstalling restores the backups and the original shell, removes the banner,
and sets aside any file modified since (`.apres-terminal.<date>`), never
deleted. Packages stay installed.

## Quality

Every change is tested on the six distributions (Debian 12 and 13, Ubuntu
22.04 and 24.04, Arch, CachyOS): online and offline installation, each tool
and key binding checked, a second run, zsh start-up time and uninstallation.
No remote script is ever run: Oh My Zsh and the plugins are fetched at pinned
commits. `scripts/epinglages.sh` reports new versions of the pinned
dependencies, and `--appliquer` applies them.

## License

MIT, see [LICENSE](LICENSE).
