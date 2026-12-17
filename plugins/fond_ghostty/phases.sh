#!/bin/sh
# Accorde l'image de fond de Ghostty à la phase du pomodoro de tmux.
#
#   phases.sh liste PHASE            images de la phase qui existent encore
#   phases.sh ajouter PHASE IMAGE    phases.sh retirer PHASE IMAGE
#   phases.sh basculer PHASE IMAGE   ajoute l'image, ou la retire si elle y est
#   phases.sh etat PHASE IMAGE       écrit ★ ou ☆, puis le chemin (aperçu de fzf)
#   phases.sh bilan                  montre les images de chaque phase
#   phases.sh synchroniser           met l'image de la phase en cours, ou remet
#                                    l'image par défaut si le pomodoro est arrêté
#   phases.sh debut_choix PID        suspend la synchronisation tant que fzf
#   phases.sh fin_choix PID          essaie des images, puis la rattrape
#
# PHASE : travail, pause ou grande_pause. Les images sont dans un fichier à
# sections, que l'on peut aussi modifier à la main.
set -u

ici=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
fichier=$config/fond_ghostty/pomodoro
fond=$config/ghostty/fond
pomodoro=$ici/../../pomodoro.sh

# applique : phase, numéro et image mis en dernier ; absent hors d'un pomodoro.
# defaut   : réglage de « fond » mis de côté ; absent s'il n'y en avait pas.
# ecrit    : ce que nous avons écrit en dernier, pour reconnaître un choix manuel.
etat=${XDG_STATE_HOME:-$HOME/.local/state}/fond_ghostty/pomodoro

# ------------------------------------------------------- fichier à sections
# Les chemins passent par l'environnement : awk ne les interprète pas.
sections() {  # $1 : programme awk ; $2 : phase ; $3 : image
  LC_ALL=C SECTION="[$2]" IMAGE=${3:-} awk '
    function net(s) { gsub(/^[ \t]+|[ \t\r]+$/, "", s); return s }
    function chemin(s) { return substr(s, 1, 2) == "~/" ? ENVIRON["HOME"] substr(s, 2) : s }
    { t = net($0) }
    t ~ /^\[/ { dans = (t == ENVIRON["SECTION"]) }
    { utile = dans && t != "" && t !~ /^[#\[]/ }
    '"$1" "$fichier"
}

toutes() { [ ! -r "$fichier" ] || sections 'utile { print chemin(t) }' "$1"; }

present() { toutes "$1" | grep -Fxq -- "$2"; }

# PNG et JPEG seulement ; une image disparue du disque est sautée.
liste() {
  toutes "$1" | while IFS= read -r image; do
    case $image in
      *.[pP][nN][gG]|*.[jJ][pP][gG]|*.[jJ][pP][eE][gG])
        [ -f "$image" ] && [ -r "$image" ] && printf '%s\n' "$image" ;;
    esac
  done
  return 0
}

# « cat > » plutôt que « mv » : si le fichier est un lien, il le reste.
remplacer() { cat "$fichier.tmp" > "$fichier"; rm -f "$fichier.tmp"; }

ajouter() {
  present "$1" "$2" && return 0
  if [ ! -e "$fichier" ]; then
    mkdir -p "$(dirname "$fichier")" && cat > "$fichier" <<'FIN' || return 1
# Images de fond pendant le pomodoro : un chemin par ligne, ~ accepté.
# Plusieurs images dans une section : elles se succèdent d'une phase à l'autre.
# Section vide : l'image habituelle. [grande_pause] vide : celles de [pause].

[travail]

[pause]

[grande_pause]
FIN
  fi
  sections '{ ligne[NR] = $0 } dans && t != "" { fin = NR }
    END {
      for (i = 1; i <= NR; i++) { print ligne[i]; if (i == fin) print ENVIRON["IMAGE"] }
      if (!fin) print "\n" ENVIRON["SECTION"] "\n" ENVIRON["IMAGE"]
    }' "$1" "$2" > "$fichier.tmp" && remplacer
}

retirer() {
  present "$1" "$2" || return 0
  sections '!(utile && chemin(t) == ENVIRON["IMAGE"])' "$1" "$2" > "$fichier.tmp" && remplacer
}

# ---------------------------------------------------------- synchronisation
# « verrou » et « choix » sont des liens dont la cible est le numéro du processus
# qui les détient. Celui d'un processus disparu est levé.
occupe() {
  pid=$(readlink "$etat/$1") && [ -n "$pid" ] || return 1
  kill -0 "$pid" 2>/dev/null && return 0
  rm -f "$etat/$1"
  return 1
}

verrouiller() {
  # Disque plein ou dossier protégé : on renonce, sans quoi la boucle serait infinie.
  mkdir -p "$etat" 2>/dev/null && [ -w "$etat" ] || exit 1
  essais=0
  until ln -s "$$" "$etat/verrou" 2>/dev/null; do
    occupe verrou && sleep 0.2
    essais=$((essais + 1))
    [ "$essais" -ne 50 ] || rm -f "$etat/verrou"
    [ "$essais" -lt 60 ] || exit 1
  done
  trap 'rm -f "$etat/verrou"' EXIT
}

copier() { if [ -e "$1" ]; then cp "$1" "$2"; else rm -f "$2"; fi; }
identiques() { if [ -e "$1" ] && [ -e "$2" ]; then cmp -s "$1" "$2"; else [ ! -e "$1" ] && [ ! -e "$2" ]; fi; }
ligne_image() { sed -n '/^background-image =/p' "$1" 2>/dev/null; }

# Un fond changé à la main depuis notre dernier passage devient celui par défaut.
adopter() {
  identiques "$fond" "$etat/ecrit" && return
  if [ "$(ligne_image "$fond")" = "$(ligne_image "$etat/ecrit")" ]; then
    # Même image, donc seule l'opacité a changé : l'image par défaut reste.
    { sed '/^background-image =/d' "$fond"; ligne_image "$etat/defaut"; } > "$etat/defaut.tmp"
    mv "$etat/defaut.tmp" "$etat/defaut"
  else
    copier "$fond" "$etat/defaut"
  fi
}

remettre() {
  identiques "$etat/defaut" "$fond" && return
  copier "$etat/defaut" "$fond"
  "$ici/appliquer.sh" --recharger
}

image_de() {  # $1 : phase ; $2 : numéro de la phase depuis le lancement
  images=$(liste "$1")
  [ -n "$images" ] || [ "$1" != grande_pause ] || images=$(liste pause)
  [ -n "$images" ] || return 0
  printf '%s\n' "$images" | awk -v n="$2" '{ l[NR] = $0 } END { print l[n % NR + 1] }'
}

synchroniser() {
  [ -x "$pomodoro" ] || return 0
  occupe choix && return 0
  # La phase est lue sous le verrou : le dernier passé a toujours raison.
  set -- $("$pomodoro" etat)
  if [ $# -lt 2 ]; then
    [ -e "$etat/applique" ] || return 0
    adopter
    remettre
    rm -f "$etat/applique" "$etat/defaut" "$etat/ecrit"
    return 0
  fi

  image=$(image_de "$1" "$2")
  if [ -e "$etat/applique" ]; then
    [ "$(cat "$etat/applique")" = "$1 $2 $image" ] && return 0
    adopter
  else
    [ -n "$image" ] || return 0
    copier "$fond" "$etat/defaut"
  fi
  if [ -n "$image" ]; then "$ici/appliquer.sh" "$image"; else remettre; fi
  copier "$fond" "$etat/ecrit"
  printf '%s\n' "$1 $2 $image" > "$etat/applique"
}

bilan() {
  echo "Fichier : $fichier"
  for phase in travail pause grande_pause; do
    echo "[$phase]"
    toutes "$phase" | while IFS= read -r image; do
      if [ -r "$image" ]; then printf '  %s\n' "$image"; else printf '  introuvable : %s\n' "$image"; fi
    done
  done
  [ -x "$pomodoro" ] || { echo "Pomodoro absent."; return 0; }
  set -- $("$pomodoro" etat)
  echo "En cours : ${1:-aucun pomodoro}"
}

# --------------------------------------------------------------- commandes
case ${1:-} in
  liste|ajouter|retirer|basculer|etat)
    case ${2:-} in
      travail|pause|grande_pause) ;;
      *) echo "phases.sh : phase inconnue : ${2:-}" >&2; exit 2 ;;
    esac ;;
esac
case ${1:-} in
  liste)        liste "$2" ;;
  ajouter)      ajouter "$2" "$3" ;;
  retirer)      retirer "$2" "$3" ;;
  basculer)     if present "$2" "$3"; then retirer "$2" "$3"; else ajouter "$2" "$3"; fi ;;
  etat)         if present "$2" "$3"; then printf '★ %s\n' "$3"; else printf '☆ %s\n' "$3"; fi ;;
  bilan)        bilan ;;
  synchroniser) verrouiller; synchroniser ;;
  debut_choix)  verrouiller; ln -sfn "$2" "$etat/choix" ;;
  fin_choix)
    verrouiller
    [ "$(readlink "$etat/choix")" != "$2" ] || rm -f "$etat/choix"
    synchroniser ;;
  *) echo "usage : phases.sh liste | ajouter | retirer | basculer | etat | bilan | synchroniser" >&2; exit 2 ;;
esac
