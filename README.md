# terminal

[![CI](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml/badge.svg)](https://github.com/AVALON-NETWORK/terminal/actions/workflows/ci.yml)

Un terminal prêt à l'emploi pour Debian et Ubuntu : zsh, Oh My Zsh, trois
extensions (suggestions, coloration, complétions) et tmux, installés pour le
compte de ton choix. · [English below](#english)

## Installation

```sh
git clone https://github.com/AVALON-NETWORK/terminal.git
cd terminal
sudo ./terminal.sh                  # pour le compte qui lance sudo
sudo ./terminal.sh -u alice         # pour un autre compte
```

| Option | Effet |
|---|---|
| `-u`, `--utilisateur NOM` | compte à configurer (défaut : celui qui lance `sudo`) |
| `--maj` | met aussi le système à jour (`apt-get upgrade`) |
| `--garder-shell` | ne change pas le shell de connexion |
| `-h`, `--aide` | affiche l'aide |

Le script peut être relancé sans risque : il ne refait que ce qui manque, et
sauvegarde tout fichier qu'il remplace (`~/.zshrc.avant-terminal.<date>`).
`TERMINAL_SANS_TMUX=1` désactive l'ouverture automatique de tmux.

## Ce qui est installé

- **Paquets** : `zsh`, `tmux`, `git`, `ca-certificates`.
- **Oh My Zsh** et les extensions `zsh-autosuggestions`,
  `zsh-syntax-highlighting` et `zsh-completions`, chacune à un commit épinglé
  dans le script : aucun script distant n'est exécuté.
- **Configuration** : [`config/zshrc`](config/zshrc) (thème `obraun`, session
  tmux par utilisateur) et [`config/tmux.conf`](config/tmux.conf) (souris,
  couleurs 24 bits, historique de 50 000 lignes).

Testé en CI à chaque changement sur Debian 12 et 13, Ubuntu 22.04 et 24.04.

---

## English

A ready-to-use terminal for Debian and Ubuntu: zsh, Oh My Zsh, three plugins
(autosuggestions, syntax highlighting, completions) and tmux, set up for the
account of your choice.

```sh
git clone https://github.com/AVALON-NETWORK/terminal.git
cd terminal
sudo ./terminal.sh                  # for the account running sudo
sudo ./terminal.sh -u alice         # for another account
```

Options: `-u`/`--utilisateur NAME` (account to set up), `--maj` (also upgrade
the system), `--garder-shell` (keep the login shell), `-h`/`--aide`. The script
is idempotent and backs up every file it replaces. Oh My Zsh and the plugins are
fetched at pinned commits; no remote script is run. Tested in CI on Debian 12
and 13, Ubuntu 22.04 and 24.04.

## Licence

MIT, voir [LICENSE](LICENSE).
