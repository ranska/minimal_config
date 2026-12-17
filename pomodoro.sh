#!/usr/bin/env bash
# Pomodoro maison pour tmux, dans l'esprit de Workrave.
#
# Usage : pomodoro.sh menu CLIENT | lancer | suspendre | reprendre | arreter | temps | phase | etat
#   menu  : menu tmux adapté à l'état courant (raccourci préfixe + T) ;
#   temps : minutes restantes (ligne 1 de la barre d'état) ;
#   phase : emoji, phase et cycle (ligne 2 de la barre d'état) ;
#   etat  : phase et son numéro depuis le lancement, « travail 3 » ; rien à l'arrêt.
#
# Une série compte CYCLES cycles : TRAVAIL min de travail suivies de PAUSE min de pause,
# la dernière pause étant remplacée par une grande pause de GRANDE_PAUSE min.
# Seul l'instant de lancement est mémorisé (plus l'instant de suspension, le cas échéant) :
# la phase en cours s'en déduit par le calcul.

TRAVAIL=25          # minutes
PAUSE=5             # minutes
GRANDE_PAUSE=15     # minutes
CYCLES=4            # cycles par série
AVERTISSEMENT=5     # minutes de travail restantes à partir desquelles la couleur passe à l'orange

SAUMON='#[fg=colour210]'
ORANGE='#[fg=colour208]'
VERT='#[fg=colour46]'
JAUNE='#[fg=colour226]'
GRIS='#[fg=colour244]'

SCRIPT="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
DOSSIER="${XDG_STATE_HOME:-$HOME/.local/state}/pomodoro_maison"
mkdir -p "$DOSSIER"
ETAT="$DOSSIER/etat"              # « début [suspendu_depuis] », en secondes Unix
DERNIERE="$DOSSIER/etat_phase"    # dernière phase affichée, pour ne notifier qu'une fois
maintenant=$(date +%s)

debut=; suspendu=
[ -s "$ETAT" ] && read -r debut suspendu < "$ETAT"

notifier() {  # $1 : titre ; $2 : message
  # notify-send vient du paquet libnotify ; sans lui, seul tmux affiche le message.
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a Pomodoro -h string:sound-name:complete "$1" "$2" >/dev/null 2>&1 &
  fi
  tmux display-message "$1 : $2"
}

# Prévient la commande « fond », si elle est dans le même dépôt, que la phase a changé.
# En arrière-plan et sans sortie : la barre n'attend pas et n'affiche rien de plus.
prevenir_fond() {
  local reel=$SCRIPT lien phases
  while lien=$(readlink "$reel"); do   # ce script est appelé par un lien
    case "$lien" in
      /*) reel=$lien ;;
      *)  reel=$(dirname "$reel")/$lien ;;
    esac
  done
  phases=$(dirname "$reel")/plugins/fond_ghostty/phases.sh
  if [ -x "$phases" ]; then "$phases" synchroniser </dev/null >/dev/null 2>&1 & fi
}

# ---------------------------------------------------------------- commandes
case "$1" in
  menu)
    ouvrir="tmux display-menu -c $2 -x R -y S -T #[align=centre]Pomodoro"
    if [ -z "$debut" ]; then
      $ouvrir "Lancer" l "run-shell '$SCRIPT lancer'"
    elif [ -n "$suspendu" ]; then
      $ouvrir "Reprendre" r "run-shell '$SCRIPT reprendre'" "Arrêter" a "run-shell '$SCRIPT arreter'"
    else
      $ouvrir "Suspendre" s "run-shell '$SCRIPT suspendre'" "Arrêter" a "run-shell '$SCRIPT arreter'"
    fi
    exit 0 ;;
  lancer)
    echo "$maintenant" > "$ETAT"
    rm -f "$DERNIERE"
    notifier "Pomodoro" "Au travail : cycle 1/$CYCLES, $TRAVAIL min" ;;
  suspendre)
    [ -n "$debut" ] && [ -z "$suspendu" ] && echo "$debut $maintenant" > "$ETAT"
    tmux display-message "Pomodoro suspendu" ;;
  reprendre)
    # Le début est décalé de la durée de la suspension : le décompte reprend où il en était.
    [ -n "$suspendu" ] && echo "$(( debut + maintenant - suspendu ))" > "$ETAT"
    tmux display-message "Pomodoro repris" ;;
  arreter)
    rm -f "$ETAT" "$DERNIERE"
    prevenir_fond
    tmux display-message "Pomodoro arrêté" ;;
esac
case "$1" in
  lancer|suspendre|reprendre|arreter) tmux refresh-client -S; exit 0 ;;
esac

# ---------------------------------------------------------------- affichage
if [ -z "$debut" ]; then
  case "$1" in
    phase) printf '%s⚪ Pomodoro arrêté' "$GRIS" ;;
    temps) printf '%spréfixe + T : menu' "$GRIS" ;;
  esac
  exit 0
fi

# Temps écoulé, figé pendant une suspension.
ecoule=$(( ${suspendu:-$maintenant} - debut ))
serie=$(( (CYCLES * (TRAVAIL + PAUSE) - PAUSE + GRANDE_PAUSE) * 60 ))
num_serie=$(( ecoule / serie ))
t=$(( ecoule % serie ))

# Parcours des phases de la série jusqu'à celle qui contient l'instant t.
cycle=1
while :; do
  if [ "$t" -lt $(( TRAVAIL * 60 )) ]; then
    phase=travail; reste=$(( TRAVAIL * 60 - t )); break
  fi
  t=$(( t - TRAVAIL * 60 ))
  if [ "$cycle" -lt "$CYCLES" ]; then
    phase=pause; duree=$(( PAUSE * 60 ))
  else
    phase=grande_pause; duree=$(( GRANDE_PAUSE * 60 ))
  fi
  if [ "$t" -lt "$duree" ]; then
    reste=$(( duree - t )); break
  fi
  t=$(( t - duree )); cycle=$(( cycle + 1 ))
done
minutes=$(( (reste + 59) / 60 ))   # arrondi à la minute supérieure

if [ "$1" = etat ]; then
  case "$phase" in
    travail)      echo "travail $(( num_serie * CYCLES + cycle - 1 ))" ;;
    pause)        echo "pause $(( num_serie * (CYCLES - 1) + cycle - 1 ))" ;;
    grande_pause) echo "grande_pause $num_serie" ;;
  esac
  exit 0
fi

# Notification au changement de phase (une seule fois, depuis l'affichage de la phase).
if [ "$1" = "phase" ] && [ -z "$suspendu" ]; then
  id="$debut:$num_serie:$cycle:$phase"
  precedent=$(cat "$DERNIERE" 2>/dev/null)
  if [ "$id" != "$precedent" ]; then
    echo "$id" > "$DERNIERE"
    prevenir_fond
    if [ -n "$precedent" ]; then
      case "$phase" in
        travail)      notifier "Pomodoro" "Au travail : cycle $cycle/$CYCLES, $TRAVAIL min" ;;
        pause)        notifier "Pause" "Levez-vous et étirez-vous : $PAUSE min" ;;
        grande_pause) notifier "Grande pause" "Éloignez-vous de l'écran : $GRANDE_PAUSE min" ;;
      esac
    fi
  fi
fi

case "$phase" in
  travail)
    nom='Travail'
    if [ "$reste" -le $(( AVERTISSEMENT * 60 )) ]; then
      couleur=$ORANGE; pastille='🟠'
    else
      couleur=$SAUMON; pastille='🍅'
    fi ;;
  pause)        nom='Pause';        couleur=$VERT; pastille='🟢' ;;
  grande_pause) nom='Grande pause'; couleur=$VERT; pastille='🟢' ;;
esac
if [ -n "$suspendu" ]; then
  couleur=$JAUNE; pastille='🟡'
  if [ "$phase" = travail ]; then nom="$nom suspendu"; else nom="$nom suspendue"; fi
fi

case "$1" in
  phase) printf '%s%s %s · cycle %d/%d' "$couleur" "$pastille" "$nom" "$cycle" "$CYCLES" ;;
  temps) printf '%sreste %d min' "$couleur" "$minutes" ;;
esac
