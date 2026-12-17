#!/bin/sh
# Installe la police du dossier fonts/ pour votre compte : ni sudo, ni réseau.
# Peut être relancé sans risque.
set -eu

ici=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
if [ "$(uname)" = Darwin ]; then
  dossier=$HOME/Library/Fonts
else
  dossier=${XDG_DATA_HOME:-$HOME/.local/share}/fonts
fi

mkdir -p "$dossier"
for police in "$ici"/fonts/*.ttf; do
  nom=${police##*/}
  if cmp -s "$police" "$dossier/$nom"; then
    echo "déjà en place : $nom"
  else
    cp "$police" "$dossier/$nom"
    echo "installée     : $dossier/$nom"
  fi
done

# Linux tient un index des polices ; macOS s'en charge seul.
if [ "$(uname)" != Darwin ]; then
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$dossier"
  else
    echo "fc-cache est absent : la police sera vue à la prochaine ouverture de session."
  fi
fi
echo "Fermez toutes les fenêtres de Ghostty, puis rouvrez-le pour l'utiliser."
