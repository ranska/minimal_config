# fond : choisir l'image de fond de Ghostty avec fzf, en l'essayant en direct.
#
#   fond                      choisit parmi les images des dossiers mémorisés
#   fond DOSSIER              mémorise ce dossier, puis choisit
#   fond IMAGE                met directement cette image
#   fond fav                  choisit parmi les favoris
#   fond fav ajouter [IMAGE]  ajoute l'image donnée, ou le fond actuel (ou : add)
#   fond fav retirer [IMAGE]  retire l'image donnée, ou le fond actuel (ou : remove)
#   fond fav liste            liste les favoris
#   fond aucun                retire l'image de fond
#   fond opacite 0.4          règle l'opacité, de 0 (invisible) à 1
#   fond dossiers             liste les dossiers mémorisés
#   fond oublier DOSSIER      retire un dossier de la liste
#
# Dans la liste : flèches pour essayer, Ctrl+F pour ajouter l'image aux favoris
# ou l'en retirer, Entrée pour garder, Échap pour annuler.
#
# Pendant le pomodoro de tmux, une ou plusieurs images par phase :
#   fond travail              ouvre la liste ; Ctrl+F ajoute l'image au travail
#   fond pause                de même pour les pauses
#   fond grande_pause         de même ; sans image, celles des pauses servent
#   fond travail ajouter [IMAGE] | retirer [IMAGE] | liste     comme « fond fav »
#   fond pomodoro             montre les images de chaque phase
#
# Images PNG et JPEG, les seules que Ghostty accepte (1.2 ou plus récent).
# La configuration de Ghostty doit contenir : config-file = ?fond

typeset -g _fond_ici=${${(%):-%x}:A:h}

fond() {
  emulate -L zsh
  local memoire=${XDG_STATE_HOME:-$HOME/.local/state}/fond_ghostty/dossiers phase=
  local -a dossiers
  [[ -r $memoire ]] && dossiers=( ${(f)"$(<$memoire)"} )

  case ${1:-} in
    -h|--help|aide)
      sed -n '3,24s/^# \{0,1\}//p' $_fond_ici/fond_ghostty.plugin.zsh
      return ;;
    fav|favoris)
      _fond_favoris "${@[2,-1]}"; return ;;
    travail|pause|grande_pause)
      (( $# > 1 )) && { _fond_phase "$@"; return }
      phase=$1 ;;
    pomodoro)
      $_fond_ici/phases.sh bilan; return ;;
    aucun)
      $_fond_ici/appliquer.sh --aucun; _fond_bilan $?; return ;;
    opacite|opacité)
      if [[ ${2:-} != (0|1|0.<->|1.0) ]]; then
        print -u2 "fond : donnez une opacité entre 0 et 1, par exemple 0.4"; return 2
      fi
      $_fond_ici/appliquer.sh --opacite $2; _fond_bilan $?; return ;;
    dossiers)
      print -l -- $dossiers; return ;;
    oublier)
      local oublie=${${2:?dossier à oublier}:A}
      print -l -- ${dossiers:#$oublie} > $memoire; return ;;
    '') ;;
    *)
      if [[ -d $1 ]]; then
        dossiers+=( ${1:A} ); dossiers=( ${(u)dossiers} )
        mkdir -p ${memoire:h} && print -l -- $dossiers > $memoire
      elif _fond_image $1; then
        $_fond_ici/appliquer.sh ${1:A}; _fond_bilan $?; return
      else
        print -u2 "fond : ni un dossier, ni une image PNG ou JPEG : $1"; return 2
      fi ;;
  esac

  (( $#dossiers )) || dossiers=( ~/Images(N/) ~/Pictures(N/) /usr/share/backgrounds(N/) )
  (( $#dossiers )) || { print -u2 "fond : indiquez un dossier d'images : fond DOSSIER"; return 1 }

  # Un dossier rangé dans un autre donnerait ses images deux fois.
  local d
  for d in $dossiers; do dossiers=( ${dossiers:#${d%/}/*} ); done

  # La photothèque de macOS est laissée de côté.
  _fond_choisir "${phase:-fond}> " $phase < <(
    find -L $dossiers -name '*.photoslibrary' -prune -o -type f \
      \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) -print0 2>/dev/null)
}

# fond PHASE ajouter|retirer|liste
_fond_phase() {
  emulate -L zsh
  local phase=$1 image=${3:-}
  case $2 in
    liste|list)
      $_fond_ici/phases.sh liste $phase; return ;;
    ajouter|add|retirer|remove)
      [[ -n $image ]] || image=$(_fond_actuelle)
      [[ -n $image ]] || { print -u2 "fond : aucune image affichée ; donnez un chemin"; return 1 }
      if [[ $2 == (retirer|remove) ]]; then
        # Le fichier, écrit à la main, peut contenir le chemin d'un lien.
        $_fond_ici/phases.sh retirer $phase ${image:a}
        $_fond_ici/phases.sh retirer $phase ${image:A}
      elif _fond_image $image; then
        $_fond_ici/phases.sh ajouter $phase ${image:A}
      else
        print -u2 "fond : ce n'est pas une image PNG ou JPEG lisible : $image"; return 2
      fi || return
      $_fond_ici/phases.sh etat $phase ${image:A}
      $_fond_ici/phases.sh synchroniser >/dev/null ;;
    *)
      print -u2 "usage : fond $phase [ajouter [IMAGE] | retirer [IMAGE] | liste]"; return 2 ;;
  esac
}

_fond_favoris() {
  emulate -L zsh
  local -a favoris
  case ${1:-} in
    '')
      favoris=( ${(f)"$($_fond_ici/favoris.sh liste)"} )
      if (( ! $#favoris )); then
        print -u2 "fond : aucun favori pour le moment."
        print -u2 "  fond fav ajouter   ajoute l'image de fond actuelle"
        print -u2 "  fond               ouvre la liste : Ctrl+F y ajoute l'image en surbrillance"
        return 1
      fi
      _fond_choisir 'favoris> ' < <(print -rNn -- $favoris) ;;
    liste|list)
      $_fond_ici/favoris.sh liste ;;
    ajouter|add|retirer|remove)
      local action=${${1/add/ajouter}/remove/retirer}
      local image=${2:-$(_fond_actuelle)}
      [[ -n $image ]] || { print -u2 "fond : aucune image affichée ; donnez un chemin"; return 1 }
      # Une image effacée du disque doit pouvoir quitter la liste.
      if [[ $action == ajouter ]] && ! _fond_image $image; then
        print -u2 "fond : ce n'est pas une image PNG ou JPEG lisible : $image"; return 2
      fi
      $_fond_ici/favoris.sh $action ${image:A} && $_fond_ici/favoris.sh etat ${image:A} ;;
    *)
      print -u2 "usage : fond fav [ajouter [IMAGE] | retirer [IMAGE] | liste]"; return 2 ;;
  esac
}

# Reçoit des chemins séparés par des octets nuls ; $1 est l'invite de fzf. Avec
# une phase du pomodoro en $2, Ctrl+F remplit cette phase au lieu des favoris, et
# le fond d'avant est toujours remis.
# À appeler avec « < <(…) » et non derrière un « | » : zsh donnerait le terminal à
# la première commande du tube, et fzf échouerait (« Failed to read /dev/tty »).
_fond_choisir() {
  emulate -L zsh
  (( $+commands[fzf] )) || { print -u2 "fond : fzf est absent"; return 1 }

  # Les essais ne doivent pas se mêler aux changements du pomodoro.
  $_fond_ici/phases.sh debut_choix $$ </dev/null
  { _fond_essayer "$@" } always { $_fond_ici/phases.sh fin_choix $$ >/dev/null }
}

_fond_essayer() {
  emulate -L zsh
  # L'événement « focus » suit chaque déplacement ; les anciens fzf ne le
  # connaissent pas, on se contente alors des flèches.
  local essai='execute-silent("$FOND_ICI/appliquer.sh" {})' touches
  local basculer='"$FOND_ICI/favoris.sh" basculer {}' etat='"$FOND_ICI/favoris.sh" etat {}'
  local aide='↑ ↓ essayer · Ctrl+F favori · Entrée garder · Échap annuler'
  if [[ -n ${2:-} ]]; then
    basculer="\"\$FOND_ICI/phases.sh\" basculer $2 {}" etat="\"\$FOND_ICI/phases.sh\" etat $2 {}"
    aide='↑ ↓ essayer · Ctrl+F ajouter ou retirer · Entrée ou Échap finir'
  fi
  fzf --bind focus:ignore --filter x </dev/null &>/dev/null
  if (( $? < 2 )); then touches="focus:$essai"; else touches="up:up+$essai,down:down+$essai"; fi
  touches+=",ctrl-f:execute-silent($basculer)+refresh-preview"

  local reglage=${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/fond avant existait=0 choix
  [[ -r $reglage ]] && { existait=1; avant=$(<$reglage) }

  # La liste n'affiche que le dossier et le nom ; l'aperçu, d'une ligne, donne
  # le chemin complet et l'étoile des favoris.
  choix=$(FOND_ICI=$_fond_ici fzf --read0 --no-multi --delimiter / --with-nth -2.. \
      --height 40% --layout reverse --border --prompt $1 --bind $touches \
      --preview $etat --preview-window up:1:noborder --header $aide)

  if [[ -n $choix && -z ${2:-} ]]; then
    $_fond_ici/appliquer.sh $choix; _fond_bilan $?
  else
    if (( existait )); then print -r -- $avant > $reglage; else rm -f -- $reglage; fi
    $_fond_ici/appliquer.sh --recharger
    [[ -n ${2:-} ]] && $_fond_ici/phases.sh bilan
    return 0
  fi
}

_fond_image() { [[ ${1:l} == *.(png|jpg|jpeg) && -f $1 && -r $1 ]] }

# Image de fond actuelle, ou rien. Ghostty donne celle qui s'applique vraiment,
# qu'elle vienne de « fond » ou d'un autre fichier de configuration.
_fond_actuelle() {
  emulate -L zsh
  local ghostty=${commands[ghostty]:-/Applications/Ghostty.app/Contents/MacOS/ghostty} image
  [[ -x $ghostty ]] && image=$($ghostty +show-config </dev/null 2>/dev/null | sed -n 's/^background-image = //p')
  [[ -n $image ]] ||
    image=$(sed -n 's/^background-image = "\(.*\)"$/\1/p' ${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/fond 2>/dev/null)
  print -r -- $image
}

_fond_bilan() {
  (( $1 == 3 )) && print "Réglage écrit. Rechargez Ghostty pour le voir : Ctrl+Maj+, (macOS : Cmd+Maj+,)."
  return $(( $1 == 3 ? 0 : $1 ))
}
