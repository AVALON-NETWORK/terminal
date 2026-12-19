#!/usr/bin/env bash
# epinglages.sh : propose de nouveaux épinglages pour terminal.sh.
# Oh My Zsh suit sa branche master ; les extensions, leur dernière étiquette.
# Sans option, affiche ce qui changerait ; avec --appliquer, réécrit terminal.sh.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

dernier_commit() { git ls-remote "$1" "refs/heads/$2" | cut -f1; }

# Dernière étiquette de version (tri naturel), résolue en commit.
derniere_etiquette() {
    local etiquette
    etiquette="$(git ls-remote --tags --refs "$1" | sed 's|.*refs/tags/||' \
        | grep -E '^v?[0-9]+(\.[0-9]+)*$' | sort -V | tail -n 1)"
    # Étiquette annotée : le commit est sur la ligne déréférencée (^{}).
    local lignes commit
    lignes="$(git ls-remote "$1" "refs/tags/$etiquette" "refs/tags/$etiquette^{}")"
    commit="$(grep -F '^{}' <<<"$lignes" || head -n 1 <<<"$lignes")"
    printf '%s %s\n' "$etiquette" "${commit%%[[:space:]]*}"
}

appliquer=0
[[ "${1:-}" == --appliquer ]] && appliquer=1

remplacer() {
    local ancien="$1" nouveau="$2" nom="$3"
    if [[ "$ancien" == "$nouveau" ]]; then
        printf '%-26s à jour\n' "$nom"
        return
    fi
    printf '%-26s %s -> %s\n' "$nom" "${ancien:0:12}" "${nouveau:0:12}"
    [[ $appliquer -eq 1 ]] && sed -i "s/$ancien/$nouveau/" terminal.sh
    return 0
}

actuel="$(sed -n 's/^readonly OMZ_COMMIT="\(.*\)"$/\1/p' terminal.sh)"
remplacer "$actuel" "$(dernier_commit https://github.com/ohmyzsh/ohmyzsh.git master)" ohmyzsh

while read -r nom depot commit; do
    read -r etiquette nouveau < <(derniere_etiquette "$depot")
    remplacer "$commit" "$nouveau" "$nom ($etiquette)"
done < <(sed -n 's/^    "\(zsh-[a-z-]*\) \(https[^ ]*\) \([0-9a-f]\{40\}\)"$/\1 \2 \3/p' terminal.sh)

# mini.nvim reste sur la dernière version qui accepte Neovim 0.9 (Ubuntu 24.04) :
# on signale les suivantes sans les appliquer.
mini="$(sed -n 's/^readonly MINI_COMMIT="\(.*\)"$/\1/p' terminal.sh)"
read -r etiquette nouveau < <(derniere_etiquette https://github.com/nvim-mini/mini.nvim.git)
if [[ "$mini" == "$nouveau" ]]; then
    printf '%-26s à jour\n' "mini.nvim ($etiquette)"
else
    printf '%-26s %s disponible, non appliquée : vérifier la version de Neovim exigée\n' "mini.nvim" "$etiquette"
fi
