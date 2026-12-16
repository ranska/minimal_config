#!/bin/sh
# Clone depuis GitHub les greffons tmux et zsh absents de la machine.
# Un greffon déjà présent, cloné ou fourni par un paquet, n'est pas touché.
# Peut être relancé sans risque.
set -u

TMUX_DIR=$HOME/.tmux/plugins
ZSH_DIR=$HOME/.local/share/zsh/plugins
echecs=0

# Ne demande jamais d'identifiant : une adresse refusée est un échec.
export GIT_TERMINAL_PROMPT=0

command -v git >/dev/null 2>&1 || { echo "git est absent : installez-le d'abord." >&2; exit 1; }

# cloner DÉPÔT DOSSIER [chemins où le greffon peut déjà se trouver…]
cloner() {
  depot=$1
  cible=$2/${1#*/}
  shift 2
  for chemin in "$cible" "$@"; do
    # Un dossier vide ne compte pas comme un greffon installé.
    if [ -n "$(ls -A "$chemin" 2>/dev/null)" ]; then
      echo "déjà présent : $chemin"
      return
    fi
  done
  if git clone --quiet --depth 1 "https://github.com/$depot.git" "$cible"; then
    echo "installé     : $cible"
  else
    echo "ÉCHEC        : $depot" >&2
    echecs=$((echecs + 1))
  fi
}

mkdir -p "$TMUX_DIR" "$ZSH_DIR"

for nom in sensible yank open; do
  cloner "tmux-plugins/tmux-$nom" "$TMUX_DIR" \
    "$HOME/.local/share/tmux/plugins/tmux-$nom" \
    "/usr/share/tmux-plugins/tmux-$nom" "/usr/share/tmux-plugins/$nom" \
    "/usr/share/tmux/plugins/tmux-$nom" "/usr/share/tmux/plugins/$nom"
done

for depot in zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting \
             zsh-users/zsh-history-substring-search wyntau/fzf-zsh ytet5uy4/fzf-widgets; do
  nom=${depot#*/}
  cloner "$depot" "$ZSH_DIR" \
    "$HOME/.zsh/plugins/$nom" "$HOME/.zsh/$nom" \
    "/usr/share/zsh/plugins/$nom" "/usr/share/$nom" "/usr/local/share/$nom"
done

echo
command -v fzf >/dev/null 2>&1 ||
  echo "fzf est absent : fzf-zsh et fzf-widgets resteront inactifs tant qu'il n'est pas installé."

if [ "$echecs" -gt 0 ]; then
  echo "$echecs greffon(s) non installé(s) : voir les messages ci-dessus." >&2
  exit 1
fi
echo "Pour recharger : « tmux source-file ~/.tmux.conf » dans tmux, puis « exec zsh »."
