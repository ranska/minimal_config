# Configuration minimale : zsh, tmux 3.5a et Ghostty

Mes fichiers de configuration pour un poste Linux, sans TPM, oh-my-zsh ni zplug.
L'installation n'utilise pas le réseau : les greffons sont chargés s'ils sont présents, ignorés sinon.

## Installer

```sh
git clone https://github.com/ranska/dotfiles_minimal.git ~/dotfiles_minimal
~/dotfiles_minimal/install.sh
```

Le script crée des liens vers le dépôt. Un fichier déjà présent est renommé en `.avant-<date>`.

| Fichier | Lien créé |
|---|---|
| `zshrc` | `~/.zshrc` |
| `tmux.conf` | `~/.tmux.conf` |
| `pomodoro.sh` | `~/.config/tmux/pomodoro.sh` |
| `ghostty.config` | `~/.config/ghostty/config` |

## Greffons

Un greffon fourni par un paquet de la distribution est trouvé dans `/usr/share`. Sinon, placez-le ici :

1. **tmux**, dans `~/.tmux/plugins/` : [tmux-sensible](https://github.com/tmux-plugins/tmux-sensible),
   [tmux-yank](https://github.com/tmux-plugins/tmux-yank), [tmux-open](https://github.com/tmux-plugins/tmux-open).
2. **zsh**, dans `~/.local/share/zsh/plugins/` :
   [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions),
   [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting),
   [zsh-history-substring-search](https://github.com/zsh-users/zsh-history-substring-search),
   [fzf-zsh](https://github.com/wyntau/fzf-zsh), [fzf-widgets](https://github.com/ytet5uy4/fzf-widgets).

`echo $greffons_absents` donne les greffons que zsh n'a pas trouvés. Si un greffon est rangé ailleurs,
un lien symbolique dans le dossier ci-dessus suffit.

## Raccourcis

Le préfixe tmux est `` ` `` ; tapez-le deux fois pour écrire le caractère.

| tmux | Effet |
|---|---|
| préfixe + `h` `j` `k` `l` | changer de panneau |
| préfixe + `T` | menu du pomodoro : lancer, suspendre, reprendre, arrêter |
| préfixe + `p` | coller |
| préfixe + `r` | recharger la configuration |
| `y`, `o`, `Ctrl+O` en mode copie | copier, ouvrir, ouvrir dans l'éditeur |

| zsh (mode vi) | Effet |
|---|---|
| ↑ ↓, ou `k` `j` en mode commande | chercher dans l'historique à partir du texte saisi |
| `Ctrl+F` | accepter un mot de la suggestion |
| `Ctrl+R`, `Ctrl+T` | historique, fichiers (fzf) |
| `Ctrl+Espace` | liste des widgets fzf |
| `Ctrl+G` puis `Ctrl+B` ou `Ctrl+A` | changer de branche, ajouter des fichiers à git |

`tmux` sans argument rejoint la session `main`, ou la crée.

## Barre d'état et pomodoro

```
0:zsh 1:vim🔵                                                                reste 18 min
 (╯°□°）╯︵ ┻━┻ main 📅 mer. 16/12/2026 · mois 12 …             🍅 Travail · cycle 2/4
```

Une série compte 4 cycles de 25 min de travail et 5 min de pause ; la dernière pause dure 15 min.
Les durées se règlent en tête de `pomodoro.sh`. Les changements de phase s'affichent dans tmux, et sur le
bureau si `notify-send` (paquet libnotify) est installé.

## Réglages propres à une machine

Ces fichiers sont lus s'ils existent et restent hors du dépôt, qui est public : adresses internes,
alias de projet et variables d'environnement vont là.

1. `~/.zshrc.local`
2. `~/.tmux.conf.local`
3. `~/.config/ghostty/local`

## En cas de problème

1. **`missing or unsuitable terminal: xterm-ghostty`** : ajoutez `term = xterm-256color` dans `~/.config/ghostty/local`.
2. **Affichage brouillé dans tmux** : si `infocmp tmux-256color` échoue, ajoutez
   `set -g default-terminal "screen-256color"` dans `~/.tmux.conf.local`.
3. **`Ctrl+R` n'ouvre pas fzf** : fzf est absent, ou ses raccourcis ne sont pas dans un dossier connu.
