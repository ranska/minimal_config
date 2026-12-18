#!/usr/bin/env bash
# r_tmux : retrouver ses sessions tmux, dans l'esprit de tmuxinator.
#
# Une session enregistrée (fenêtres, panneaux, dossiers) se recrée à
# l'identique quand on la rappelle, par exemple après un redémarrage.
#
# Pour commencer :
#   1. Disposez fenêtres et panneaux comme vous les aimez, puis :
#        r_tmux garder appli     enregistre la session en cours sous le nom « appli »
#   2.   r_tmux editer appli     ajoute les commandes à lancer (vim, serveur…)
#   3.   r_tmux appli            rejoint la session, ou la recrée si elle est fermée
#
# Commandes :
#   r_tmux                   choisit une session dans la liste
#   r_tmux NOM               rejoint la session, ou la crée d'après son fichier
#   r_tmux garder [NOM]      enregistre la session en cours
#   r_tmux editer NOM        ouvre le fichier, ou en crée un à compléter
#   r_tmux liste             liste les sessions enregistrées (● : ouverte)
#   r_tmux retirer NOM       efface le fichier
#   r_tmux aide              affiche cette aide
#
# Les fichiers sont dans ~/.config/tmux/sessions, lisibles par vous seul :
#
#   dossier = ~/projets/appli
#
#   [code]
#   panneau = vim .
#
#   [serveur]
#   disposition = even-horizontal
#   panneau = uv run flask run
#   dossier = logs
#   panneau = tail -f app.log
#
# Une section [nom] par fenêtre. « panneau » ouvre un panneau et y tape la
# commande, s'il y en a une. « dossier » vaut pour les panneaux qui suivent ;
# un chemin relatif part du dossier donné en tête. « disposition » : tiled,
# even-horizontal, even-vertical, main-horizontal ou main-vertical.
#
# « r_tmux garder » n'enregistre jamais les commandes : elles peuvent contenir
# un mot de passe. Seules celles que vous écrivez vous-même sont lancées.

set -u
umask 077
DOSSIER=${XDG_CONFIG_HOME:-$HOME/.config}/tmux/sessions

arret() { echo "r_tmux : $*" >&2; exit 1; }

# Lettres, chiffres, « - » et « _ » : tmux transforme le point et les deux-points.
verifier_nom() {
  case $1 in
    ''|-*|*[![:alnum:]_-]*) arret "nom refusé : « $1 » (lettres, chiffres, - et _ seulement)" ;;
  esac
}

ouverte() { tmux has-session -t "=$1" 2>/dev/null; }

noms() {
  local f
  for f in "$DOSSIER"/*.ini; do
    [ -e "$f" ] && f=${f##*/} && echo "${f%.ini}"
  done
}

liste() {
  local n
  noms | while IFS= read -r n; do
    if ouverte "$n"; then echo "● $n"; else echo "  $n"; fi
  done
}

rogner() {  # retire les espaces du début et de la fin ; résultat dans REPLY
  REPLY=${1#"${1%%[![:space:]]*}"}
  REPLY=${REPLY%"${REPLY##*[![:space:]]}"}
}

# --- Lecture du fichier -------------------------------------------------------
# Tout est lu et vérifié avant de créer quoi que ce soit.
fenetres=(); dispositions=()                # une entrée par fenêtre
p_fenetre=(); p_dossier=(); p_commande=()   # une entrée par panneau

lire() {
  local fichier=$1 ligne cle valeur n=0 f=-1 base=$HOME dossier=$HOME vide=0
  while IFS= read -r ligne || [ -n "$ligne" ]; do
    n=$((n + 1))
    rogner "$ligne"; ligne=$REPLY
    case $ligne in
      ''|'#'*) continue ;;
      '['*']')
        [ $vide = 1 ] && ajouter_panneau $f "$dossier" ""
        rogner "${ligne:1:${#ligne}-2}"
        f=$((f + 1)); fenetres[f]=${REPLY:-fenêtre}; dispositions[f]=tiled
        dossier=$base; vide=1
        continue ;;
      *=*) ;;
      *) arret "${fichier##*/}, ligne $n, non comprise : $ligne" ;;
    esac
    rogner "${ligne%%=*}"; cle=$REPLY
    rogner "${ligne#*=}"; valeur=$REPLY
    case $cle in
      dossier)
        case $valeur in
          '~'|'~/'*) dossier=$HOME${valeur#'~'} ;;
          /*) dossier=$valeur ;;
          *) dossier=$base/$valeur ;;
        esac
        [ $f -lt 0 ] && base=$dossier ;;
      disposition|panneau)
        [ $f -ge 0 ] || arret "${fichier##*/}, ligne $n : « $cle » doit suivre une [fenêtre]"
        if [ "$cle" = panneau ]; then ajouter_panneau $f "$dossier" "$valeur"; vide=0
        else dispositions[f]=$valeur; fi ;;
      *) arret "${fichier##*/}, ligne $n, réglage inconnu : $cle" ;;
    esac
  done < "$fichier"
  [ $vide = 1 ] && ajouter_panneau $f "$dossier" ""
  [ $f -ge 0 ] || arret "${fichier##*/} ne décrit aucune [fenêtre]"
}

ajouter_panneau() {
  local i=${#p_fenetre[@]}
  p_fenetre[i]=$1; p_dossier[i]=$2; p_commande[i]=$3
}

# --- Création et accès --------------------------------------------------------
# On se place dans le dossier avant d'appeler tmux, plutôt que de le donner par
# « -c » : tmux exécuterait un nom de dossier de la forme #(commande).
dans() {
  local dossier=$1; shift
  if ! builtin cd -- "$dossier" 2>/dev/null; then
    echo "r_tmux : dossier absent, remplacé par ~ : $dossier" >&2
    builtin cd -- "$HOME" || return 1
  fi
  tmux "$@"
}

creer() {
  local nom=$1 i f=-1 nom_fenetre commande panneau='' premier=''
  local taille=(-x "$(tput cols 2>/dev/null || echo 80)" -y "$(tput lines 2>/dev/null || echo 24)")
  for ((i = 0; i < ${#p_fenetre[@]}; i++)); do
    if [ "${p_fenetre[i]}" != $f ]; then
      [ $f -ge 0 ] && disposer "$panneau" "${dispositions[f]}"
      f=${p_fenetre[i]}
      nom_fenetre=${fenetres[f]//#/}       # même raison que ci-dessus
      if [ $f = 0 ]; then
        panneau=$(dans "${p_dossier[i]}" new-session -d -s "$nom" -n "$nom_fenetre" "${taille[@]}" -P -F '#{pane_id}') || return 1
        premier=$panneau
      else
        panneau=$(dans "${p_dossier[i]}" new-window -d -a -t "=$nom:{end}" -n "$nom_fenetre" -P -F '#{pane_id}') || return 1
      fi
    else
      panneau=$(dans "${p_dossier[i]}" split-window -d -t "$panneau" -P -F '#{pane_id}') || return 1
      tmux select-layout -t "$panneau" tiled     # garde de la place pour le suivant
    fi
    commande=${p_commande[i]}
    if [ -n "$commande" ]; then
      # Un « ; » final serait pris par tmux pour la fin de sa propre commande.
      case $commande in *';') commande=${commande%;}'\;' ;; esac
      tmux send-keys -t "$panneau" -l -- "$commande"
      tmux send-keys -t "$panneau" Enter
    fi
  done
  disposer "$panneau" "${dispositions[f]}"
  tmux select-window -t "$premier"
}

disposer() {
  tmux select-layout -t "$1" "$2" 2>/dev/null || echo "r_tmux : disposition ignorée : $2" >&2
}

rejoindre() {
  if [ -n "${TMUX:-}" ]; then tmux switch-client -t "=$1"; else exec tmux attach-session -t "=$1"; fi
}

ouvrir() {
  verifier_nom "$1"
  if ! ouverte "$1"; then
    [ -r "$DOSSIER/$1.ini" ] || arret "aucune session « $1 ». Pour la créer : r_tmux editer $1"
    lire "$DOSSIER/$1.ini"
    creer "$1" || arret "la session « $1 » n'a pas pu être créée entièrement"
  fi
  rejoindre "$1"
}

# --- Enregistrement -----------------------------------------------------------
abreger() { case $1 in "$HOME"|"$HOME"/*) REPLY="~${1#"$HOME"}" ;; *) REPLY=$1 ;; esac; }

decrire() {  # $1 : session
  local fenetre panneau dossier base='' courant nom programme
  for fenetre in $(tmux list-windows -t "=$1" -F '#{window_id}'); do
    nom=$(tmux -u display-message -p -t "$fenetre" '#{window_name}' | tr -d '#[]\000-\037')
    courant=
    for panneau in $(tmux list-panes -t "$fenetre" -F '#{pane_id}'); do
      dossier=$(tmux -u display-message -p -t "$panneau" '#{pane_current_path}')
      case $dossier in ''|*[[:cntrl:]]*) dossier=$HOME ;; esac
      abreger "$dossier"; dossier=$REPLY
      [ -n "$base" ] || { base=$dossier; echo "dossier = $base"; }
      if [ -z "$courant" ]; then
        printf '\n[%s]\ndisposition = %s\n' "${nom:-fenêtre}" "$(tmux display-message -p -t "$fenetre" '#{window_layout}')"
        courant=$base
      fi
      [ "$dossier" = "$courant" ] || echo "dossier = $dossier"
      courant=$dossier
      programme=$(tmux -u display-message -p -t "$panneau" '#{pane_current_command}' | tr -d '\000-\037')
      case $programme in
        ''|zsh|bash|sh|fish|dash|ksh) ;;
        *) echo "# $programme tournait ici : commande à compléter si elle doit être relancée" ;;
      esac
      echo "panneau ="
    done
  done
}

garder() {
  local session nom fichier reponse
  if [ -n "${TMUX:-}" ]; then session=$(tmux display-message -p '#{session_name}'); else session=${1:-}; fi
  [ -n "$session" ] || arret "hors de tmux, indiquez la session : r_tmux garder NOM"
  nom=${1:-$session}; verifier_nom "$nom"
  ouverte "$session" || arret "la session « $session » n'est pas ouverte"
  fichier=$DOSSIER/$nom.ini
  mkdir -p "$DOSSIER"
  if [ -e "$fichier" ]; then
    read -r -p "« $nom » existe, avec ses commandes. La remplacer ? [o/N] " reponse
    case $reponse in o|O|oui) cp -p "$fichier" "$DOSSIER/$nom.avant" ;; *) echo "Rien n'a changé."; return 0 ;; esac
  fi
  decrire "$session" > "$fichier.tmp" && mv "$fichier.tmp" "$fichier"
  echo "Session enregistrée : $fichier"
  echo "Pour y ajouter des commandes : r_tmux editer $nom"
}

editer() {
  verifier_nom "$1"
  local fichier=$DOSSIER/$1.ini
  mkdir -p "$DOSSIER"
  [ -e "$fichier" ] || printf '%s\n' "dossier = ~" "" "[code]" "panneau = vim ." "" "[terminal]" \
    "# disposition : tiled, even-horizontal, even-vertical, main-horizontal ou main-vertical" \
    "disposition = even-horizontal" "panneau =" "panneau =" > "$fichier"
  ${EDITOR:-vi} "$fichier"
}

choisir() {
  local choix
  [ -n "$(noms)" ] || arret "aucune session enregistrée. « r_tmux garder » enregistre celle en cours, « r_tmux editer NOM » en crée une."
  command -v fzf >/dev/null 2>&1 || { liste; return; }
  choix=$(liste | fzf --height 40% --layout reverse --border --prompt 'session> ') || return 0
  ouvrir "${choix:2}"
}

case ${1:-} in
  '') choisir ;;
  -h|--help|aide) sed -n '2,/^$/s/^# \{0,1\}//p' "$0" ;;
  liste) liste ;;
  noms) noms ;;
  garder) garder "${2:-}" ;;
  editer|éditer) editer "${2:-}" ;;
  retirer)
    verifier_nom "${2:-}"
    [ -e "$DOSSIER/$2.ini" ] || arret "aucun fichier pour « $2 »"
    rm -- "$DOSSIER/$2.ini" && echo "Fichier effacé. Une session déjà ouverte le reste." ;;
  *) ouvrir "$1" ;;
esac
