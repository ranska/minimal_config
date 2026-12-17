#!/bin/sh
# Relie les fichiers du dépôt à votre dossier personnel, sans réseau.
# Un fichier déjà présent est renommé en .avant-<date>, jamais supprimé.
set -eu

ici=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
date=$(date +%Y%m%d-%H%M%S)

relier() {
  source=$ici/$1
  cible=$HOME/$2
  if [ "$(readlink "$cible" 2>/dev/null || true)" = "$source" ]; then
    echo "déjà en place : $cible"
    return
  fi
  if [ -e "$cible" ] || [ -L "$cible" ]; then
    mv "$cible" "$cible.avant-$date"
    echo "sauvegardé    : $cible.avant-$date"
  fi
  mkdir -p "$(dirname "$cible")"
  ln -s "$source" "$cible"
  echo "relié         : $cible"
}

relier tmux.conf .tmux.conf
relier pomodoro.sh .config/tmux/pomodoro.sh
relier zshrc .zshrc
relier vimrc .vimrc
relier ghostty.config .config/ghostty/config
