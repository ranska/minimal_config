# fond : choisir l'image de fond de Ghostty avec fzf, en l'essayant en direct.
#
#   fond                 choisit parmi les images des dossiers mémorisés
#   fond DOSSIER         mémorise ce dossier, puis choisit
#   fond IMAGE           met directement cette image
#   fond aucun           retire l'image de fond
#   fond opacite 0.4     règle l'opacité, de 0 (invisible) à 1
#   fond dossiers        liste les dossiers mémorisés
#   fond oublier DOSSIER retire un dossier de la liste
#
# Images PNG et JPEG, les seules que Ghostty accepte (1.2 ou plus récent).

typeset -g _fond_appliquer=${${(%):-%x}:A:h}/appliquer.sh

fond() {
  emulate -L zsh
  local memoire=${XDG_STATE_HOME:-$HOME/.local/state}/fond_ghostty/dossiers
  local reglage=${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/fond
  local -a dossiers
  [[ -r $memoire ]] && dossiers=( ${(f)"$(<$memoire)"} )

  case ${1:-} in
    -h|--help|aide)
      sed -n '3,12s/^# \{0,1\}//p' ${_fond_appliquer:h}/fond_ghostty.plugin.zsh
      return ;;
    aucun)
      $_fond_appliquer --aucun; _fond_bilan $?; return ;;
    opacite|opacité)
      if [[ ${2:-} != (0|1|0.<->|1.0) ]]; then
        print -u2 "fond : donnez une opacité entre 0 et 1, par exemple 0.4"; return 2
      fi
      $_fond_appliquer --opacite $2; _fond_bilan $?; return ;;
    dossiers)
      print -l -- $dossiers; return ;;
    oublier)
      local oublie=${${2:?dossier à oublier}:A}
      print -l -- ${dossiers:#$oublie} > $memoire; return ;;
    '') ;;
    *)
      if [[ -d $1 ]]; then
        dossiers=( ${(u)dossiers} ${1:A} ); dossiers=( ${(u)dossiers} )
        mkdir -p ${memoire:h} && print -l -- $dossiers > $memoire
      elif [[ ${1:l} == *.(png|jpg|jpeg) && -r $1 ]]; then
        $_fond_appliquer ${1:A}; _fond_bilan $?; return
      else
        print -u2 "fond : ni un dossier, ni une image PNG ou JPEG : $1"; return 2
      fi ;;
  esac

  (( $+commands[fzf] )) || { print -u2 "fond : fzf est absent"; return 1 }
  (( $#dossiers )) || dossiers=( ~/Images(N/) ~/Pictures(N/) /usr/share/backgrounds(N/) )
  (( $#dossiers )) || { print -u2 "fond : indiquez un dossier d'images : fond DOSSIER"; return 1 }

  # L'événement « focus » suit chaque déplacement ; les anciens fzf ne le
  # connaissent pas, on se contente alors des flèches.
  local essai='execute-silent("$FOND_APPLIQUER" {})' touches
  fzf --bind focus:ignore --filter x </dev/null &>/dev/null
  if (( $? < 2 )); then touches="focus:$essai"; else touches="up:up+$essai,down:down+$essai"; fi

  local avant existait=0 choix
  [[ -r $reglage ]] && { existait=1; avant=$(<$reglage) }

  # La liste n'affiche que le dossier et le nom du fichier, pas tout le chemin.
  choix=$(find -L $dossiers -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) -print0 2>/dev/null |
    FOND_APPLIQUER=$_fond_appliquer fzf --read0 --no-multi --delimiter / --with-nth -2.. \
      --prompt 'fond> ' --bind $touches \
      --header '↑ ↓ : essayer   Entrée : garder   Échap : annuler')

  if [[ -n $choix ]]; then
    $_fond_appliquer $choix; _fond_bilan $?
  else
    if (( existait )); then print -r -- $avant > $reglage; else rm -f -- $reglage; fi
    $_fond_appliquer --recharger
    return 0
  fi
}

_fond_bilan() {
  (( $1 == 3 )) && print "Réglage écrit. Rechargez Ghostty avec Ctrl+Maj+, pour le voir."
  return $(( $1 == 3 ? 0 : $1 ))
}
