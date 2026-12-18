# zsh sans oh-my-zsh ni zplug.
# Réglages propres à la machine, ignorés par git (voir custom/README.md) :
#   custom/before_zshrc, chargé avant tout le reste ;
#   custom/after_zshrc, chargé après tout le reste.

# Programmes installés sans sudo (uv, pipx, pip --user…). -U : pas de doublon.
typeset -U path PATH
path=(~/.local/bin $path)

# Dossier custom/ du dépôt, retrouvé en suivant le lien ~/.zshrc.
_custom=${${(%):-%x}:A:h}/custom
[[ -r $_custom/before_zshrc ]] && source $_custom/before_zshrc

# --- Fonctions fournies avec zsh ---------------------------------------------
# zsh cherche compinit et ses autres fonctions dans fpath. Une variable FPATH
# héritée de l'environnement (modules, ksh…) remplace cette liste et provoque
# « compinit: function definition file not found » : on la complète alors.
_trouve=( $^fpath/compinit(N) )
if (( ! $#_trouve )); then
  for REPLY in /usr/share/zsh/{functions,$ZSH_VERSION/functions} \
               ${commands[zsh]:A:h:h}/share/zsh/{$ZSH_VERSION/functions,functions}; do
    _trouve=( $REPLY/**/compinit(N) )
    (( $#_trouve )) && { fpath+=( $REPLY $REPLY/**/*(N/) ); break }
  done
  # Complétions ajoutées par les paquets (Debian et dérivées).
  fpath+=( /usr/share/zsh/vendor-{functions,completions}(N/) /usr/local/share/zsh/site-functions(N/) )
fi
typeset +x FPATH        # ne pas la transmettre aux programmes lancés d'ici

# --- Historique et complétion -----------------------------------------------
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
# hist_ignore_space : une commande précédée d'une espace n'est pas mémorisée.
setopt share_history extended_history hist_ignore_dups hist_ignore_space
setopt auto_cd auto_pushd pushd_ignore_dups interactive_comments

if (( $#_trouve )); then
  autoload -Uz compinit && compinit
else
  print -u2 "zsh : fonctions introuvables, complétion désactivée (paquet zsh-common ?)"
fi
unset _trouve
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

export EDITOR=vim

# --- Clavier : mode vi ------------------------------------------------------
bindkey -v
KEYTIMEOUT=10
bindkey '^?' backward-delete-char
bindkey '^A' beginning-of-line
bindkey '^E' end-of-line
bindkey '^F' vi-forward-word        # accepte la suggestion mot par mot
bindkey '†' vi-forward-blank-word  # bépow : jusqu'à l'espace suivante, chemin compris

# --- Greffons ---------------------------------------------------------------
# _greffon NOM met dans REPLY le fichier à charger, pris dans le premier
# dossier qui le contient. Les absents sont notés : echo $greffons_absents
_dossiers_greffons=(
  ${_custom:h}/plugins              # greffons maison, fournis avec le dépôt
  ~/.local/share/zsh/plugins
  ~/.zsh/plugins
  ~/.zsh
  /usr/share/zsh/plugins
  /usr/share
  /usr/local/share
)
greffons_absents=()
_greffon() {
  local d
  for d in $_dossiers_greffons; do
    for REPLY in $d/$1/{$1.plugin.zsh,$1.zsh,init.zsh}; do
      [[ -r $REPLY ]] && return 0
    done
  done
  greffons_absents+=$1
  return 1
}

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=3'
_greffon zsh-autosuggestions && source $REPLY

if (( $+commands[fzf] )); then
  export FZF_DEFAULT_OPTS='--height 40% --layout reverse --border'

  # fzf-zsh ne trouve fzf que dans un dossier voisin. S'il n'a rien chargé,
  # on prend les raccourcis fournis par fzf (0.48 et plus), par son dépôt
  # cloné ou par le paquet de la distribution.
  _greffon fzf-zsh && source $REPLY 2>/dev/null
  (( $+widgets[fzf-history-widget] )) || source <(fzf --zsh 2>/dev/null)
  if (( ! $+widgets[fzf-history-widget] )); then
    for REPLY in {${commands[fzf]:A:h:h}/shell,/usr/share/{doc/fzf/examples,fzf,fzf/shell}}/key-bindings.zsh; do
      [[ -r $REPLY ]] && { source $REPLY; break }
    done
  fi

  if _greffon fzf-widgets; then
    source $REPLY
    bindkey '^@' fzf-select-widget            # Ctrl+Espace : tous les widgets
    bindkey '^G^B' fzf-git-checkout-branch
    bindkey '^G^A' fzf-git-add-files
  fi
fi

_greffon fond_ghostty && source $REPLY   # commande « fond »

# L'ordre compte : la coloration, puis la recherche dans l'historique.
_greffon zsh-syntax-highlighting && source $REPLY
if _greffon zsh-history-substring-search; then
  source $REPLY
  bindkey '^[[A' history-substring-search-up
  bindkey '^[OA' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
  bindkey '^[OB' history-substring-search-down
  bindkey -M vicmd 'k' history-substring-search-up
  bindkey -M vicmd 'j' history-substring-search-down
fi

# --- Invite : # moi @ machine in dossier on git:branche x [heure] C:code ----
setopt prompt_subst
_invite_git() {
  _git=
  local b etat='%F{green}o'
  b=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return 0
  [[ -n $(git status --porcelain 2>/dev/null | head -1) ]] && etat='%F{red}x'
  _git=" on %F{blue}git%f:%F{cyan}${b//\%/%%} $etat%f"
}
precmd_functions+=(_invite_git)
PROMPT='
%B%F{blue}#%f%b %F{cyan}%n%f @ %F{green}%m%f in %B%F{yellow}%~%f%b${_git} [%*]%(?.. C:%F{red}%?%f)
%B%F{red}$%f%b '

# --- Alias ------------------------------------------------------------------
(( $+commands[dircolors] )) && eval "$(dircolors -b)"
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias q='exit'
alias vi='vim'
(( $+commands[nvim] )) && alias i='nvim'

alias ga='git add'
alias gb='git branch'
alias gc='git commit'
alias gco='git checkout'
alias gcd='git checkout develop'
alias gcld='git checkout develop && git pull origin develop'
alias gd='git diff'
alias gl='git pull'
alias gp='git push'
alias gr='git remote'
alias gst='git status'

alias tk='tmux kill-session -t'

# Met à jour ce dépôt, crée les liens qui manquent, puis recharge zsh.
alias maj_config="git -C ${(q)_custom:h} pull --ff-only && ${(q)_custom:h}/install.sh && exec zsh"

# Disposition bépow (X11) : « mon_clavier » l'active, « mon_clavier azerty »
# revient en arrière, « mon_clavier aide » montre le reste.
alias mon_clavier="${(q)_custom:h}/keyboard_layout/clavier.sh"

# Pavé tactile : « mon_touchpad classique », « naturel », « gestes » ou « info ».
alias mon_touchpad="${(q)_custom:h}/plugins/touchpad/touchpad.sh"

# Taille du texte de Ghostty : « typo up », « typo down », « typo 14 », « typo info ».
alias typo="${(q)_custom:h}/plugins/typo_ghostty/typo.sh"

# Yazi, explorateur de fichiers : « y » l'ouvre et, en quittant, reste dans le
# dernier dossier visité. Actif de lui-même dès que yazi est installé.
if (( $+commands[yazi] )); then
  y() {
    local dossier tmp=$(mktemp -t yazi-cwd.XXXXXX)
    yazi "$@" --cwd-file=$tmp
    IFS= read -r -d '' dossier < $tmp
    [[ -n $dossier && $dossier != $PWD ]] && builtin cd -- $dossier
    rm -f -- $tmp
  }
fi

# tmux sans argument, hors de tmux : rejoint la session « main » ou la crée.
tmux() {
  if (( $# == 0 )) && [[ -z $TMUX ]]; then
    command tmux new-session -A -s main
  else
    command tmux "$@"
  fi
}

# Sessions tmux décrites dans des fichiers : « r_tmux », « r_tmux NOM », « r_tmux garder »,
# « r_tmux aide ». Tab complète les noms.
alias r_tmux="${(q)_custom:h}/plugins/r_tmux/r_tmux.sh"
_r_tmux() {
  (( CURRENT == 2 )) && compadd -- garder editer liste retirer aide
  compadd -- $(${_custom:h}/plugins/r_tmux/r_tmux.sh noms)
}
(( $+functions[compdef] )) && compdef _r_tmux r_tmux.sh

# --- Réglages locaux, hors du dépôt -----------------------------------------
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
[[ -r $_custom/after_zshrc ]] && source $_custom/after_zshrc
true
