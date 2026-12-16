#!/bin/sh
# Liste des images favorites de la commande « fond », un chemin par ligne.
#
#   favoris.sh liste            écrit les favoris qui existent encore
#   favoris.sh ajouter IMAGE    favoris.sh retirer IMAGE
#   favoris.sh basculer IMAGE   ajoute l'image, ou la retire si elle y est
#   favoris.sh etat IMAGE       écrit ★ ou ☆, puis le chemin (aperçu de fzf)
set -u

fichier=${XDG_STATE_HOME:-$HOME/.local/state}/fond_ghostty/favoris

present() { grep -Fxq -- "$1" "$fichier" 2>/dev/null; }

ajouter() {
  present "$1" && return 0
  mkdir -p "$(dirname "$fichier")" && printf '%s\n' "$1" >> "$fichier"
}

retirer() {
  present "$1" || return 0
  # grep renvoie 1 quand il ne reste aucune ligne : ce n'est pas une erreur.
  grep -Fxv -- "$1" "$fichier" > "$fichier.tmp"
  mv "$fichier.tmp" "$fichier"
}

case ${1:-} in
  liste)
    [ -r "$fichier" ] || exit 0
    while IFS= read -r image; do
      [ -r "$image" ] && printf '%s\n' "$image"
    done < "$fichier"
    exit 0 ;;
  ajouter)  ajouter "$2" ;;
  retirer)  retirer "$2" ;;
  basculer) if present "$2"; then retirer "$2"; else ajouter "$2"; fi ;;
  etat)     if present "$2"; then echo "★ $2"; else echo "☆ $2"; fi ;;
  *)        echo "usage : favoris.sh liste | ajouter | retirer | basculer | etat [IMAGE]" >&2; exit 2 ;;
esac
