#!/bin/bash
# Active la disposition bépow sous X11, sans droits d'administration.
#
#   clavier.sh            active bépow jusqu'à la fin de la session
#   clavier.sh essayer    l'active ; sans Entrée, revient en arrière après 30 s
#   clavier.sh garder     l'active, maintenant et à chaque ouverture de session
#   clavier.sh azerty     revient à l'AZERTY, maintenant et pour la suite
#   clavier.sh claviers   montre les claviers branchés et leur disposition
#   clavier.sh verifier   compile les dispositions, sans rien changer
#
# « essayer echange » et « garder echange » échangent en plus Ctrl et Alt à
# gauche : le pouce trouve alors Ctrl, là où il trouve ⌘ sur un Mac.
#
# Un clavier particulier peut avoir sa propre disposition : le fichier
# local/symbols/NOM est chargé sur le clavier dont le nom contient NOM.

base=$(cd "$(dirname "$0")" && pwd -P)
lanceur=${XDG_CONFIG_HOME:-$HOME/.config}/autostart/clavier-bepow.desktop
delai=${DELAI:-30}

erreur() { echo "$1" >&2; exit 1; }
aide() { sed -n '2,16s/^# \{0,1\}//p' "$0"; }

commande=${1:-activer}
echange=
case ${2:-} in
  '') [ "$commande" = activer ] && grep -qs 'demarrage echange' "$lanceur" && echange=echange ;;
  echange) echange=echange ;;
  *) erreur "Option inconnue : $2" ;;
esac

travail=$(mktemp -d) || exit 1
trap 'rm -rf "$travail"' EXIT

# --- Préparation --------------------------------------------------------------

# Compile une disposition. xkbcomp annonce une réussite même quand il abandonne
# un fichier : on lit donc ses messages. Ceux qui concernent des touches
# multimédias inconnues sont sans conséquence et restent cachés.
preparer() {
  local nom=$1 plus=
  [ "$nom" = bepow ] && [ -n "$echange" ] && plus='+ctrl(swap_lalt_lctl)'
  cat > "$travail/$nom.xkb" <<FIN
xkb_keymap {
  xkb_keycodes { include "evdev+aliases(azerty)" };
  xkb_types    { include "complete" };
  xkb_compat   { include "complete" };
  xkb_symbols  { include "pc+$nom+inet(evdev)$plus" };
};
FIN
  xkbcomp -w0 -I"$base/linux" -I"$base/local" -xkm "$travail/$nom.xkb" "$travail/$nom.xkm" 2> "$travail/erreurs" &&
    ! grep -q Abandoning "$travail/erreurs" ||
    { grep -v '^Warning' "$travail/erreurs" >&2; erreur "La disposition $nom contient une erreur : rien n'a été changé."; }
}

# Dispositions propres à un clavier : les noms des fichiers de local/symbols.
particulieres() {
  local f
  for f in "$base"/local/symbols/*; do
    [ -f "$f" ] && basename "$f"
  done
}

tout_preparer() {
  local nom
  command -v xkbcomp >/dev/null || erreur "xkbcomp est absent : installez le paquet x11-xkb-utils."
  preparer bepow
  for nom in $(particulieres); do preparer "$nom"; done
}

exiger_x11() {
  [ "${XDG_SESSION_TYPE:-}" != wayland ] ||
    erreur "Cette session utilise Wayland : le script ne fonctionne que sous X11 (voir README.md)."
  [ -n "${DISPLAY:-}" ] || erreur "Aucun écran X11 : lancez ce script depuis le bureau."
}

# --- Claviers branchés --------------------------------------------------------

# Écrit « numéro nom » pour chaque clavier. Sans python3, n'écrit rien : bépow
# est alors chargé partout.
claviers() {
  python3 - 2>/dev/null <<'FIN'
import ctypes as c
class Info(c.Structure):
    _fields_ = [("id", c.c_int), ("nom", c.c_char_p), ("usage", c.c_int), ("maitre", c.c_int),
                ("actif", c.c_int), ("nb", c.c_int), ("classes", c.c_void_p)]
x, xi = c.CDLL("libX11.so.6"), c.CDLL("libXi.so.6")
x.XOpenDisplay.restype = c.c_void_p
xi.XIQueryDevice.restype = c.POINTER(Info)
ecran, n = c.c_void_p(x.XOpenDisplay(None)), c.c_int()
liste = xi.XIQueryDevice(ecran, 0, c.byref(n))
for i in range(n.value):
    if liste[i].usage == 4:  # clavier physique
        print(liste[i].id, liste[i].nom.decode("utf-8", "replace"))
FIN
}

# Disposition prévue pour un clavier, d'après son nom.
prevue() {
  local nom
  for nom in $(particulieres); do
    case ${1,,} in *"${nom,,}"*) echo "$nom"; return ;; esac
  done
  echo bepow
}

# Disposition chargée sur un clavier, d'après son numéro ; sans numéro, sur le
# clavier principal.
chargee() {
  xkbcomp -w0 ${1:+-i "$1"} "$DISPLAY" - 2>/dev/null | sed -n 's/^xkb_symbols "pc+\([^+"]*\).*/\1/p'
}

charger() {
  local numero nom voulue
  xkbcomp -w0 "$travail/bepow.xkm" "$DISPLAY" 2> "$travail/erreurs" ||
    { cat "$travail/erreurs" >&2; erreur "La disposition n'a pas été chargée."; }
  while read -r numero nom; do
    voulue=$(prevue "$nom")
    [ "$voulue" = bepow ] && continue
    xkbcomp -w0 -i "$numero" "$travail/$voulue.xkm" "$DISPLAY" 2>/dev/null &&
      echo "$voulue : chargée sur « $nom »."
  done < <(claviers)
}

# Vrai si chaque clavier a encore la disposition prévue.
en_place() {
  local numero nom liste
  liste=$(claviers)
  [ -n "$liste" ] || { [ "$(chargee)" = bepow ]; return; }
  while read -r numero nom; do
    [ "$(chargee "$numero")" = "$(prevue "$nom")" ] || return 1
  done <<< "$liste"
}

# --- Commandes ----------------------------------------------------------------

case $commande in
  activer)
    exiger_x11; tout_preparer; charger
    echo "bépow est actif jusqu'à la fin de la session." ;;

  essayer)
    exiger_x11; tout_preparer
    numeros=$(claviers | cut -d' ' -f1)
    xkbcomp -w0 -xkm "$DISPLAY" "$travail/avant.xkm" 2>/dev/null || erreur "Clavier actuel illisible : essai annulé."
    for n in $numeros; do xkbcomp -w0 -xkm -i "$n" "$DISPLAY" "$travail/avant-$n.xkm" 2>/dev/null; done
    revenir() {
      if ! xkbcomp -w0 "$travail/avant.xkm" "$DISPLAY" 2>/dev/null; then
        setxkbmap fr; echo; echo "Clavier précédent illisible : AZERTY rétabli."; return
      fi
      for n in $numeros; do xkbcomp -w0 -i "$n" "$travail/avant-$n.xkm" "$DISPLAY" 2>/dev/null; done
      echo; echo "Clavier précédent rétabli."
    }
    trap 'revenir; rm -rf "$travail"; exit 130' INT TERM HUP
    charger
    echo "bépow est actif. Essayez-le ici, puis tapez Entrée pour le garder."
    echo "Sans Entrée, le clavier précédent revient dans $delai secondes."
    if read -r -t "$delai"; then
      echo "Gardé jusqu'à la fin de la session. Pour toujours : clavier.sh garder"
    else
      revenir
    fi ;;

  garder)
    exiger_x11; tout_preparer; charger
    mkdir -p "${lanceur%/*}" && cat > "$lanceur" <<FIN || erreur "Le fichier $lanceur n'a pas pu être écrit."
[Desktop Entry]
Type=Application
Name=Clavier bépow
Comment=Active la disposition bépow à l'ouverture de session
Exec="$base/clavier.sh" demarrage${echange:+ $echange}
Terminal=false
FIN
    echo "bépow est actif, et le sera à chaque ouverture de session."
    echo "L'écran de connexion, lui, reste en AZERTY. Retour : clavier.sh azerty" ;;

  demarrage)
    # Lancé par le bureau à l'ouverture de session. Le bureau règle aussi le
    # clavier, parfois après coup : on vérifie donc plusieurs fois.
    exiger_x11; tout_preparer; sleep 1; charger
    for attente in ${ATTENTES:-3 6 10 20}; do
      sleep "$attente"
      en_place || charger
    done ;;

  azerty)
    exiger_x11; rm -f "$lanceur"
    setxkbmap fr || erreur "L'AZERTY n'a pas pu être rétabli."
    echo "AZERTY rétabli, maintenant et pour les prochaines sessions." ;;

  claviers)
    exiger_x11
    claviers | while read -r numero nom; do
      echo "$nom : $(chargee "$numero") (prévue : $(prevue "$nom"))"
    done
    if [ -f "$lanceur" ]; then echo "À chaque session : oui"; else echo "À chaque session : non"; fi ;;

  verifier)
    tout_preparer; echo "Dispositions correctes : bepow $(particulieres | tr '\n' ' ')" ;;

  aide) aide ;;
  *) aide >&2; exit 2 ;;
esac
