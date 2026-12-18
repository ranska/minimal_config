#!/bin/sh
# Pavé tactile sous Linux : sens du défilement, gestes à plusieurs doigts.
#
#   mon_touchpad classique   comme une molette : les doigts descendent, on va vers le bas
#   mon_touchpad naturel     comme un téléphone : la page suit les doigts
#   mon_touchpad gestes      active les gestes du Mac, à trois ou quatre doigts (GNOME, X11) :
#                            haut : aperçu des fenêtres, bas : le fermer,
#                            gauche et droite : bureau voisin, dans le sens du défilement
#   mon_touchpad gestes non    les arrête
#   mon_touchpad gestes essai  affiche les gestes reconnus, sans agir
#   mon_touchpad info        réglages actuels et bureau détecté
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

# --- Gestes -------------------------------------------------------------------
lanceur_gestes=${XDG_CONFIG_HOME:-$HOME/.config}/autostart/gestes-touchpad.desktop

# Numéro du programme de gestes s'il tourne.
gestes_actifs() {
  pid=$(cat "${XDG_RUNTIME_DIR:-/tmp}/gestes-touchpad.pid" 2>/dev/null) && [ -n "$pid" ] || return 1
  cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ' | grep -q 'gestes\.py' && echo "$pid"
}

arreter_gestes() {
  pid=$(gestes_actifs) || return 0
  kill "$pid" && sleep 0.3
}

gestes() {  # $1 : rien, non ou essai
  case ${1:-} in
    non)
      arreter_gestes; rm -f "$lanceur_gestes"
      echo "Gestes arrêtés, maintenant et pour les prochaines sessions."
      return 0 ;;
    ''|essai) ;;
    *) echo "usage : mon_touchpad gestes [non | essai]" >&2; return 2 ;;
  esac
  if [ "$session" = wayland ]; then
    echo "Sous Wayland, GNOME gère déjà ces gestes, à trois doigts." >&2; return 1
  fi
  case $bureau in
    *GNOME*) ;;
    *) echo "Ces gestes demandent GNOME ; bureau détecté : $bureau." >&2; return 1 ;;
  esac
  command -v python3 >/dev/null 2>&1 || { echo "Il manque python3." >&2; return 1; }

  if [ "${1:-}" = essai ]; then
    relancer=$(gestes_actifs)
    arreter_gestes
    trap : INT
    python3 "$ici/gestes.py" essai
    trap - INT
    [ -n "$relancer" ] && lancer_gestes
    return 0
  fi

  arreter_gestes
  python3 "$ici/gestes.py" verifier || return 1
  lancer_gestes || { echo "Le programme de gestes n'a pas démarré." >&2; return 1; }
  mkdir -p "$(dirname "$lanceur_gestes")"
  cat > "$lanceur_gestes" <<FIN
[Desktop Entry]
Type=Application
Name=Gestes du pavé tactile
Exec=python3 "$ici/gestes.py"
FIN
  echo "Gestes actifs, maintenant et à chaque ouverture de session."
  echo "Essayez : trois ou quatre doigts vers le haut."
}

# Détaché du terminal : fermer la fenêtre ne l'arrête pas.
lancer_gestes() {
  setsid python3 "$ici/gestes.py" </dev/null >/dev/null 2>&1 &
  for essai in 1 2 3 4 5 6 7 8 9 10; do
    sleep 0.2
    gestes_actifs >/dev/null && return 0
  done
  return 1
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
  gestes_actifs >/dev/null && echo "gestes  : actifs" || echo "gestes  : arrêtés"
  return 0
}

case ${1:-aide} in
  classique|naturel) regler "$1" ;;
  gestes) gestes "${2:-}" ;;
  info) info ;;
  demarrage)
    # Le bureau règle parfois les périphériques après coup : on recommence.
    [ "${2:-}" = naturel ] && nombre=1 || nombre=0
    for attente in ${ATTENTES:-2 5 10}; do sleep "$attente"; regler_x11 $nombre >/dev/null; done ;;
  aide|-h|--help) sed -n '2,14s/^# \{0,1\}//p' "$0" ;;
  *) echo "usage : mon_touchpad classique | naturel | gestes | info | aide" >&2; exit 2 ;;
esac
