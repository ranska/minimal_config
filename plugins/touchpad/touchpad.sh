#!/bin/sh
# Sens du défilement à deux doigts sur le pavé tactile, sous Linux.
#
#   mon_touchpad classique   comme une molette : les doigts descendent, on va vers le bas
#   mon_touchpad naturel     comme un téléphone : la page suit les doigts
#   mon_touchpad info        réglage actuel et bureau détecté
#
# L'effet est immédiat et gardé d'une session à l'autre. Ni sudo, ni réseau.
set -u

ici=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
lanceur=${XDG_CONFIG_HOME:-$HOME/.config}/autostart/defilement-touchpad.desktop
bureau=${XDG_CURRENT_DESKTOP:-inconnu}
session=${XDG_SESSION_TYPE:-inconnue}

# --- Bureaux qui gèrent eux-mêmes le pavé : GNOME, Cinnamon, MATE -------------
schemas() {
  command -v gsettings >/dev/null 2>&1 || return 0
  gsettings list-schemas 2>/dev/null | grep -xE \
    'org\.gnome\.desktop\.peripherals\.touchpad|org\.cinnamon\.(desktop|settings-daemon)\.peripherals\.touchpad|org\.mate\.peripherals-touchpad'
}

# Schéma du bureau utilisé, parmi ceux qui sont installés.
schema_du_bureau() {
  case $bureau in
    *GNOME*|*Unity*|*Budgie*|*Pantheon*) schemas | grep '^org\.gnome' ;;
    *Cinnamon*|*CINNAMON*) schemas | grep '^org\.cinnamon' ;;
    *MATE*) schemas | grep '^org\.mate' ;;
  esac
}

# --- Autres bureaux sous X11 : réglage direct, à refaire à chaque session -----
# Une ligne par pavé tactile : identifiant, pilote, valeur.
paves() {
  [ -n "${DISPLAY:-}" ] && [ "$session" != wayland ] && command -v xinput >/dev/null 2>&1 || return 0
  for id in $(xinput list --id-only 2>/dev/null | tr -dc '0-9\n'); do
    xinput list-props "$id" 2>/dev/null | awk -v id="$id" '
      /libinput Tapping Enabled \(/            { pave = 1 }
      /libinput Natural Scrolling Enabled \(/  { naturel = $NF }
      /Synaptics Scrolling Distance \(/        { sub(/.*:[ \t]*/, ""); gsub(/,/, ""); distances = $0 }
      END {
        if (pave && naturel != "") print id, "libinput", naturel
        else if (distances != "")  print id, "synaptics", distances
      }'
  done
}

regler_x11() {  # $1 : 1 pour naturel, 0 pour classique
  paves | while read -r id pilote a b; do
    if [ "$pilote" = libinput ]; then
      xinput set-prop "$id" 'libinput Natural Scrolling Enabled' "$1"
    else
      # Pour ce pilote, une distance négative inverse le sens.
      a=${a#-}; b=${b#-}
      [ "$1" = 1 ] && { a=-$a; b=-$b; }
      xinput set-prop "$id" 'Synaptics Scrolling Distance' "$a" "$b"
    fi && echo "$id"
  done
}

# --- Commandes ----------------------------------------------------------------
regler() {  # $1 : classique ou naturel
  [ "$1" = naturel ] && { logique=true; nombre=1; } || { logique=false; nombre=0; }

  schema=$(schema_du_bureau | head -n 1)
  if [ -n "$schema" ]; then
    gsettings set "$schema" natural-scroll $logique 2>/dev/null
    if [ "$(gsettings get "$schema" natural-scroll)" = $logique ]; then
      rm -f "$lanceur"
      echo "Défilement $1. Le bureau garde ce réglage."
      return 0
    fi
    echo "Le bureau refuse ce réglage, sans doute verrouillé par l'administrateur." >&2
  fi

  if [ -n "$(regler_x11 $nombre)" ]; then
    mkdir -p "$(dirname "$lanceur")"
    cat > "$lanceur" <<FIN
[Desktop Entry]
Type=Application
Name=Sens du défilement
Exec="$ici/touchpad.sh" demarrage $1
FIN
    echo "Défilement $1, remis à chaque ouverture de session."
    return 0
  fi

  echo "Aucun pavé tactile réglable n'a été trouvé." >&2
  echo "Bureau : $bureau, session : $session." >&2
  if [ "$session" != wayland ] && ! command -v xinput >/dev/null 2>&1; then
    echo "Il manque la commande xinput (paquet du même nom)." >&2
  fi
  return 1
}

info() {
  echo "bureau  : $bureau, session $session"
  schema=$(schema_du_bureau | head -n 1)
  if [ -n "$schema" ]; then
    [ "$(gsettings get "$schema" natural-scroll)" = true ] && sens=naturel || sens=classique
    echo "sens    : $sens, réglé par le bureau"
    [ "$(gsettings writable "$schema" natural-scroll)" = true ] || echo "          (verrouillé par l'administrateur)"
  fi
  paves | while read -r id pilote a _; do
    case $pilote$a in libinput1|synaptics-*) sens=naturel ;; *) sens=classique ;; esac
    echo "pavé $id : $sens (pilote $pilote)"
  done
  [ -e "$lanceur" ] && echo "remis à chaque session : $(sed -n 's/.*demarrage //p' "$lanceur")"
  return 0
}

case ${1:-aide} in
  classique|naturel) regler "$1" ;;
  info) info ;;
  demarrage)
    # Le bureau règle parfois les périphériques après coup : on recommence.
    [ "${2:-}" = naturel ] && nombre=1 || nombre=0
    for attente in ${ATTENTES:-2 5 10}; do sleep "$attente"; regler_x11 $nombre >/dev/null; done ;;
  aide|-h|--help) sed -n '2,8s/^# \{0,1\}//p' "$0" ;;
  *) echo "usage : mon_touchpad classique | naturel | info" >&2; exit 2 ;;
esac
