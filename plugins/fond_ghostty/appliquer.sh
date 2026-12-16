#!/bin/sh
# Écrit l'image de fond choisie dans ~/.config/ghostty/fond, lu par la
# configuration de Ghostty, puis demande à Ghostty de se recharger.
#
#   appliquer.sh IMAGE          met cette image en fond
#   appliquer.sh --aucun        retire l'image
#   appliquer.sh --opacite 0.4  change l'opacité, de 0 à 1
#   appliquer.sh --recharger    recharge Ghostty sans rien écrire
#
# Code 3 : réglage écrit, mais Ghostty est à recharger à la main.
set -u

fond=${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/fond
proc=${FOND_PROC:-/proc}

lire() { sed -n "/^$1 =/p" "$fond" 2>/dev/null; }

ecrire() {  # $1 : ligne « background-image = … », ou rien ; $2 : ligne d'opacité
  mkdir -p "$(dirname "$fond")"
  {
    echo "# Écrit par la commande « fond » : toute modification sera remplacée."
    [ -n "$1" ] && printf '%s\n' "$1"
    echo "background-image-fit = cover"
    echo "background-image-position = center"
    echo "$2"
  } > "$fond.tmp" && mv "$fond.tmp" "$fond"
}

recharger() {
  if [ "$(uname)" = Darwin ]; then
    # Sans ce contrôle, AppleScript lancerait Ghostty s'il était fermé.
    pgrep -x ghostty >/dev/null || return 3
    [ "$(osascript -e 'tell application "Ghostty" to perform action "reload_config" on terminal 1' 2>/dev/null)" = true ] && return 0
    return 3
  fi
  service=app-com.mitchellh.ghostty.service
  if systemctl --user --quiet is-active "$service" 2>/dev/null; then
    systemctl --user reload "$service" 2>/dev/null && return 0
  fi
  # Ghostty 1.2 et plus se recharge sur SIGUSR2. Ce signal tuerait une version
  # plus ancienne : on ne l'envoie qu'à un processus qui déclare l'intercepter
  # (SigCgt, bit 12).
  envoye=3
  for pid in $(pgrep -u "$(id -u)" -x ghostty 2>/dev/null); do
    masque=$(sed -n 's/^SigCgt:[[:space:]]*//p' "$proc/$pid/status" 2>/dev/null)
    masque=${masque#????????}
    if [ -n "$masque" ] && [ $((0x$masque & 0x800)) -ne 0 ]; then
      kill -USR2 "$pid" && envoye=0
    fi
  done
  return $envoye
}

opacite=$(lire background-image-opacity)
opacite=${opacite:-background-image-opacity = 0.27}

case ${1:-} in
  --recharger) ;;
  # La valeur vide annule aussi une image fixée ailleurs dans la configuration.
  --aucun)     ecrire "background-image =" "$opacite" ;;
  --opacite)   ecrire "$(lire background-image)" "background-image-opacity = $2" ;;
  "")          echo "usage : appliquer.sh IMAGE | --aucun | --opacite N | --recharger" >&2; exit 2 ;;
  *)           ecrire "background-image = \"$1\"" "$opacite" ;;
esac
recharger
