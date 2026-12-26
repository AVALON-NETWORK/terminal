# terminal

[![CI](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml/badge.svg)](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml)

[Français](README.md) · **English**

A complete terminal for Linux servers and workstations, installed with one
command, **even with no network**, and **uninstalled without a trace**. For
Debian, Ubuntu, Fedora, Rocky Linux, AlmaLinux, Arch Linux and CachyOS.

![A session: the banner at login, a directory listing with git status, fuzzy search with preview, a jump to a directory visited before and a coloured diff](docs/captures/demo.gif)

The banner and the script's messages are in French; option names are French
too (`--hors-ligne` means offline, `--desinstaller` means uninstall).

## Why this one

- **It installs with no network.** Every release ships one bundle per
  distribution: the packages, all their dependencies, Oh My Zsh and the
  plugins, with their checksums and a provenance attestation.
- **It runs nothing fetched from the Internet.** Packages come from the
  distribution's repositories; Oh My Zsh and the plugins are taken at pinned
  commits. No remote script is ever run.
- **It leaves cleanly.** Every replaced file is backed up, and
  `--desinstaller` restores the original shell and files. A file modified
  since is set aside, never deleted.
- **It is tried everywhere.** Every change is installed, checked, installed
  again and uninstalled on each distribution, online and offline.

## Install

```sh
git clone https://github.com/AVALON-NETWORK/terminal.git
cd terminal
sudo ./terminal.sh                  # for the account running sudo
sudo ./terminal.sh -u alice         # for another account
sudo ./terminal.sh --epel           # Rocky Linux, AlmaLinux: with the tools from EPEL
```

The login shell changes at the next session: log out and back in (or try it
right away with `exec zsh -l`).

### Distributions

| Distribution | Releases | Where the tools come from |
|---|---|---|
| Debian | 12, 13 | Debian repositories |
| Ubuntu | 22.04, 24.04 | Ubuntu repositories |
| Fedora | current release | Fedora repositories |
| Rocky Linux, AlmaLinux | 9, 10 | base repositories, and EPEL for most tools |
| Arch Linux, CachyOS | rolling | Arch and CachyOS repositories |

When a distribution lacks a package, the script takes its substitute or does
without: `exa` replaces `eza` and `delta` is missing on older Debian and
Ubuntu releases; EPEL has no `eza`, and no `zoxide` for release 10.

On Rocky Linux and AlmaLinux the script never adds a repository on its own.
Without EPEL it installs zsh, tmux, git, vim, jq and tree, and says so.
`--epel` enables EPEL (the `epel-release` package) for the rest; an EPEL that
is already enabled is used as is.

On Arch and CachyOS the script never does a partial upgrade: it uses the
package database already there, or upgrades the whole system (`pacman -Syu`)
when it is missing or with `--maj`.

## Offline

![On a host with no network, the bundle is unpacked and installed; its checksums are verified first](docs/captures/hors-ligne.gif)

Every [release](https://github.com/AVALON-NETWORK/terminal/releases) ships one
bundle per distribution: Debian 12 and 13, Ubuntu 22.04 and 24.04, Fedora,
Rocky Linux 9 and 10, AlmaLinux 9 and 10, Arch, CachyOS. Fedora, Arch and
CachyOS move fast: their bundle is current on the release day; the older it
gets, the closer in age the target must be.

```sh
sha256sum -c SHA256SUMS --ignore-missing      # or: gh attestation verify <file> --repo AVALON-NETWORK/terminal
tar -xzf terminal-2.4.0-debian-12.tar.gz
sudo ./terminal-2.4.0-debian-12/terminal.sh --hors-ligne
```

For another distribution release, build the bundle on an identical connected
host: `sudo ./terminal.sh --preparer-hors-ligne /path/bundle` (with `--epel`
on Rocky Linux and AlmaLinux). A bundle refuses to install on another
distribution and checks its checksums first; apt, dnf or pacman takes from it
only what is missing, without touching the system's package sources. The
target does not need EPEL.

## Update and uninstall

![Uninstalling removes what the script installed and restores the .vimrc file from before the installation](docs/captures/desinstallation.gif)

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
deleted. Packages stay installed, and so does EPEL if it was enabled.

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
| Editing | **Neovim** with mini.nvim where the distribution has Neovim 0.9 or later: file explorer, fuzzy search, git in the margin, completion, key binding help; **vim** and its `.vimrc` everywhere |
| Sessions | **tmux** (mouse, 24-bit colours), one session per user opened automatically |
| Banner | AVALON NETWORK login banner: logo, system status, memory and disk gauges (79 columns at most), at login and in each new terminal session |

![The AVALON NETWORK banner and system status at login, then a directory listing with the git status of each file](docs/captures/accueil.png)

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
your workstation. Neovim is installed on Debian 13, Ubuntu 24.04, Fedora, Rocky
Linux 10, AlmaLinux 10, Arch and CachyOS; elsewhere, vim only.

## Settings

The script makes three choices you can decline: a tmux session opens
automatically, `ls` and `cat` go through eza and bat, and the banner is shown
in each new terminal. One line in `~/.zshenv` is enough, for instance
`export TERMINAL_SANS_TMUX=1`.

| Variable | Effect |
|---|---|
| `TERMINAL_SANS_TMUX=1` | no automatic tmux session |
| `TERMINAL_SANS_ALIAS=1` | original `ls` and `cat` |
| `TERMINAL_SANS_MOTD=1` | no banner in terminals |
| `AVALON_MOTD_SANS_COULEUR=1` | black and white banner |

| Option | Effect |
|---|---|
| `-u`, `--utilisateur NAME` | account to set up (default: the one running `sudo`) |
| `--maj` | also upgrade the system (`apt-get upgrade`, `dnf upgrade`, `pacman -Syu`) |
| `--epel` | Rocky Linux, AlmaLinux: enable EPEL |
| `--sans-outils` | zsh, Oh My Zsh and tmux only |
| `--sans-motd` | do not install the system login banner |
| `--garder-shell` | keep the current login shell |
| `--hors-ligne [DIR]` | install from an offline bundle |
| `--preparer-hors-ligne DIR` | build that bundle |
| `--desinstaller` | put the account back in its previous state |
| `-V`, `--version` / `-h`, `--aide` | version / help |

## Quality

Every change is tested on the eleven distributions (Debian 12 and 13, Ubuntu
22.04 and 24.04, Fedora, Rocky Linux 9 and 10, AlmaLinux 9 and 10, Arch,
CachyOS): online and offline installation, each tool and key binding checked,
a second run, zsh start-up time and uninstallation. No remote script is ever
run: Oh My Zsh and the plugins are fetched at pinned commits.
`scripts/epinglages.sh` reports new versions of the pinned dependencies, and
`--appliquer` applies them.

## License

MIT, see [LICENSE](LICENSE).
