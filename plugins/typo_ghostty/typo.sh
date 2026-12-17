#!/bin/sh
# typo : régler la taille du texte de Ghostty, et la garder.
#
#   typo info      taille et police actuelles
#   typo up        un point de plus
#   typo down      un point de moins
#   typo 14        cette taille, de 6 à 72 (13.5 est possible)
#   typo origine   revient à la taille de la configuration
#
# Ctrl+0 (Cmd+0 sur Mac) applique la taille à la fenêtre si elle n'a pas bougé :
# c'est le cas avant Ghostty 1.3, ou après un agrandissement au clavier.
#
# La configuration de Ghostty doit contenir : config-file = ?typo
set -u
LC_ALL=C
export LC_ALL

ici=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
ghostty=${XDG_CONFIG_HOME:-$HOME/.config}/ghostty
reglage=$ghostty/typo

# Dernière taille écrite dans ces fichiers, lus dans l'ordre de Ghostty.
taille() {
  cat "$@" 2>/dev/null | sed -n 's/^[[:space:]]*font-size[[:space:]]*=[[:space:]]*\([0-9.]\{1,\}\).*/\1/p' | tail -n 1
}

# Première police de la liste ; une valeur vide remet la liste à zéro.
police() {
  cat "$ghostty/config" "$ghostty/config.ghostty" "$ghostty/local" 2>/dev/null |
    sed -n 's/^[[:space:]]*font-family[[:space:]]*=[[:space:]]*//p' | tr -d '"' |
    awk '$0 == "" { p = ""; next } p == "" { p = $0 } END { print p }'
}

[ "$(uname)" = Darwin ] && touche=Cmd || touche=Ctrl

appliquer() {  # $1 : nouvelle taille
  echo "taille : $1"
  if "$ici/../fond_ghostty/appliquer.sh" --recharger; then
    echo "La fenêtre n'a pas bougé ? $touche+0"
  else
    echo "Réglage écrit. Rechargez Ghostty ($touche+Maj+,), puis $touche+0."
  fi
}

ecrire() {
  if awk "BEGIN { exit !($1 < 6 || $1 > 72) }"; then
    echo "typo : donnez une taille entre 6 et 72" >&2
    exit 2
  fi
  mkdir -p "$ghostty"
  printf '# Écrit par la commande « typo » : toute modification sera remplacée.\nfont-size = %s\n' "$1" > "$reglage.tmp" &&
    mv "$reglage.tmp" "$reglage" || exit 1
  appliquer "$1"
}

origine=$(taille "$ghostty/config" "$ghostty/config.ghostty" "$ghostty/local")
[ -n "$origine" ] || { [ $touche = Cmd ] && origine=13 || origine=12; }
actuelle=$(taille "$reglage")
actuelle=${actuelle:-$origine}

# Une virgule décimale est acceptée.
demande=$(printf '%s' "${1:-info}" | tr , .)

case $demande in
  info)
    if [ -e "$reglage" ]; then
      echo "taille : $actuelle, réglée par typo ($origine dans la configuration)"
    else
      echo "taille : $actuelle, celle de la configuration"
    fi
    nom=$(police)
    etat=
    if [ -n "$nom" ] && command -v fc-list >/dev/null 2>&1; then
      if fc-list : family | grep -F "$nom" >/dev/null; then etat=", installée"; else etat=", ABSENTE : lancez install_font.sh"; fi
    fi
    echo "police : ${nom:-celle fournie avec Ghostty}$etat"
    grep -q '^config-file = ?typo' "$ghostty/config" "$ghostty/config.ghostty" 2>/dev/null ||
      echo "à faire : ajoutez « config-file = ?typo » à la fin de la configuration de Ghostty" ;;
  up|+)    ecrire "$(awk "BEGIN { print $actuelle + 1 }")" ;;
  down|-)  ecrire "$(awk "BEGIN { print $actuelle - 1 }")" ;;
  origine) rm -f "$reglage"; appliquer "$origine" ;;
  -h|--help|aide) sed -n '2,13s/^# \{0,1\}//p' "$0" ;;
  *[!0-9.]*|*.*.*|.*|*.) echo "usage : typo [info | up | down | NOMBRE | origine | aide]" >&2; exit 2 ;;
  *)       ecrire "$demande" ;;
esac
