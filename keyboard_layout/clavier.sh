#!/bin/bash
# Essaie la disposition bépow sous X11, sans droits d'administration.
#
#   ./clavier.sh verifier   compile la disposition, sans rien changer
#   ./clavier.sh essayer    l'active ; sans réponse, revient en arrière après 30 s
#   ./clavier.sh azerty     repasse en AZERTY
#
# « essayer echange » échange en plus Ctrl et Alt à gauche : le pouce trouve
# alors Ctrl, là où il trouve ⌘ sur un Mac.
#
# Rien n'est installé : le réglage disparaît à la fin de la session.

ici=$(cd "$(dirname "$0")" && pwd)/linux
delai=${DELAI:-30}

manque() { echo "$1 est absent : installez le paquet x11-xkb-utils." >&2; exit 1; }
command -v xkbcomp >/dev/null || manque xkbcomp

echange=
case ${2:-} in
  '') ;;
  echange) echange='+ctrl(swap_lalt_lctl)' ;;
  *) echo "Option inconnue : $2" >&2; exit 2 ;;
esac

travail=$(mktemp -d) || exit 1
trap 'rm -rf "$travail"' EXIT

# Description complète du clavier, sans interroger l'écran.
cat > "$travail/bepow.xkb" <<FIN
xkb_keymap {
  xkb_keycodes { include "evdev+aliases(azerty)" };
  xkb_types    { include "complete" };
  xkb_compat   { include "complete" };
  xkb_symbols  { include "pc+bepow+inet(evdev)$echange" };
};
FIN

# xkbcomp signale aussi des touches multimédias inconnues, sans conséquence :
# ses messages ne sont montrés qu'en cas d'échec.
compiler() {
  if ! xkbcomp -w0 -I"$ici" "$@" 2> "$travail/erreurs"; then
    cat "$travail/erreurs" >&2
    echo "La disposition n'a pas été chargée." >&2
    exit 1
  fi
}

case ${1:-} in
  verifier)
    compiler -xkm "$travail/bepow.xkb" "$travail/bepow.xkm"
    echo "Disposition correcte." ;;
  essayer)
    if [ "${XDG_SESSION_TYPE:-}" = wayland ]; then
      echo "Cette session utilise Wayland : le script ne fonctionne que sous X11 (voir README.md)." >&2
      exit 1
    fi
    [ -n "${DISPLAY:-}" ] || { echo "Aucun écran X11 : lancez ce script depuis le bureau." >&2; exit 1; }
    compiler -xkm "$travail/bepow.xkb" "$travail/bepow.xkm"
    xkbcomp -w0 "$DISPLAY" "$travail/avant.xkb" 2>/dev/null ||
      { echo "Clavier actuel illisible : essai annulé." >&2; exit 1; }
    revenir() { xkbcomp -w0 "$travail/avant.xkb" "$DISPLAY" 2>/dev/null; echo; echo "Clavier précédent rétabli."; }
    trap 'revenir; rm -rf "$travail"; exit 130' INT TERM HUP
    compiler "$travail/bepow.xkb" "$DISPLAY"
    echo "bépow est actif. Essayez-le ici, puis tapez Entrée pour le garder."
    echo "Sans Entrée, le clavier précédent revient dans $delai secondes."
    if read -r -t "$delai"; then
      echo "Gardé jusqu'à la fin de la session. Retour : ./clavier.sh azerty"
    else
      revenir
    fi ;;
  azerty)
    setxkbmap fr && echo "AZERTY rétabli." ;;
  *)
    sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
