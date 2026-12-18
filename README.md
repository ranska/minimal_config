# Configuration minimale : zsh, tmux 3.5a, Vim et Ghostty

Mes fichiers de configuration pour un poste Linux, sans TPM, oh-my-zsh ni zplug.
Les greffons sont chargés s'ils sont présents, ignorés sinon.

## Installer

```sh
git clone https://github.com/ranska/minimal_config.git ~/minimal_config
~/minimal_config/install.sh          # relie les fichiers de configuration, sans réseau
~/minimal_config/install_plugin.sh   # clone depuis GitHub les greffons absents
~/minimal_config/install_font.sh     # installe la police, sans sudo ni réseau
```

`install.sh` crée des liens vers le dépôt. Un fichier déjà présent est renommé en `.avant-<date>`.

Ensuite, **`maj_config`** suffit : elle récupère les nouveautés, crée les liens qui manquent et recharge zsh.
Un simple `git pull` ne crée pas le lien d'un fichier nouveau.

| Fichier | Lien créé |
|---|---|
| `zshrc` | `~/.zshrc` |
| `tmux.conf` | `~/.tmux.conf` |
| `pomodoro.sh` | `~/.config/tmux/pomodoro.sh` |
| `vimrc` | `~/.vimrc` |
| `ghostty.config` | `~/.config/ghostty/config` |

## Greffons

`install_plugin.sh` clone les greffons absents et ne touche pas aux autres, y compris ceux qu'un paquet de
la distribution a placés dans `/usr/share`. Il les range ici :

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
| préfixe + `r` | recharger la configuration de tmux |
| préfixe + `Z` | recharger zsh dans le panneau actif |
| `y`, `o`, `Ctrl+O` en mode copie | copier, ouvrir, ouvrir dans l'éditeur |
| `†` et `✨` (Maj+`†`), dans Claude Code | reculer, avancer d'un mot (tmux les traduit en `Alt+B`, `Alt+F`) |

| zsh (mode vi) | Effet |
|---|---|
| ↑ ↓, ou `k` `j` en mode commande | chercher dans l'historique à partir du texte saisi |
| `Ctrl+F` | accepter un mot de la suggestion |
| `†` (bépow, à droite du `N`) | accepter la suggestion jusqu'à l'espace suivante, chemin compris |
| `Ctrl+R`, `Ctrl+T` | historique, fichiers (fzf) |
| `Ctrl+Espace` | liste des widgets fzf |
| `Ctrl+G` puis `Ctrl+B` ou `Ctrl+A` | changer de branche, ajouter des fichiers à git |

`tmux` sans argument rejoint la session `main`, ou la crée.

## Vim

Le `vimrc` n'a besoin d'aucun greffon, seulement de Vim 8.2 ou plus récent. Les réglages y sont numérotés et
expliqués. Les raccourcis sont à part, dans `vimrc.leader_map` : `<espace>vlm` l'ouvre à côté, `<espace>sv`
recharge le tout après une modification.

| Touche | Effet |
|---|---|
| `<espace>vlm` | voir et modifier tous les raccourcis |
| `♥` ou `F12` | enregistrer |
| `✔` | explorateur de fichiers |
| `<espace>a`, `<espace>s`, `<espace>é` | ouvrir un fichier ici, à côté, dans un onglet (fzf) |
| `<espace>i`, puis `è` | chercher le mot dans le projet, masquer les résultats |
| `gcc`, `gc` | commenter la ligne, la sélection |
| `<espace>l` | liste des défauts trouvés par le linter |
| `<espace>g` | mettre en forme (ruff ou black) |
| `<espace>e`, `<espace>ef` | tester le fichier, le test sous le curseur (pytest) |
| `<espace>r` | exécuter le fichier |
| `<espace>1` à `<espace>9` | changer d'onglet |

Le linter est le premier trouvé parmi `ruff`, `flake8` et `pylint`. Sans eux, Vim signale au moins les erreurs
de syntaxe. Dans un environnement virtuel, lancez Vim après l'avoir activé.

Les couleurs sont dans `vim/colors`, un fichier par thème : `braise`, retenu par défaut, `miel`, `framboise`,
`sobre` et `jellybeans_mini`. `:colorscheme miel` en essaie un ; la ligne `colorscheme` du `vimrc` fixe le choix.

## Sessions tmux nommées

`r_tmux` ouvre des sessions décrites dans des fichiers, dans l'esprit de tmuxinator, sans Ruby ni YAML.

| Commande | Effet |
|---|---|
| `r_tmux` | choisit une session dans la liste (fzf) |
| `r_tmux appli` | rejoint la session `appli`, ou la crée d'après son fichier |
| `r_tmux garder` | enregistre la session en cours ; `r_tmux garder appli` lui donne un autre nom |
| `r_tmux editer appli` | ouvre le fichier, ou en crée un à compléter |
| `r_tmux liste`, `r_tmux retirer appli` | liste les fichiers, en efface un |
| `r_tmux aide` | explique le fonctionnement et le format des fichiers |

```ini
dossier = ~/projets/appli

[code]
panneau = vim .

[serveur]
disposition = even-horizontal
panneau = uv run flask run
dossier = logs
panneau = tail -f app.log
```

Une section par fenêtre, une ligne `panneau` par panneau, avec la commande à y lancer s'il y en a une. `dossier`
vaut pour les panneaux qui suivent. Les fichiers sont dans `~/.config/tmux/sessions`, hors du dépôt.

`r_tmux garder` n'enregistre pas les commandes, qui peuvent contenir un mot de passe : il signale les programmes
ouverts par un commentaire. Seules les commandes que vous écrivez vous-même sont lancées.

## Barre d'état et pomodoro

```
0:zsh 1:vim🔵                                                           reste 18 min  14h
 (╯°□°）╯︵ ┻━┻ main 📅 mer. 16/12/2026 · mois 12 …        🍅 Travail · cycle 2/4  07m
```

Une série compte 4 cycles de 25 min de travail et 5 min de pause ; la dernière pause dure 15 min.
Les durées se règlent en tête de `pomodoro.sh`. Les changements de phase s'affichent dans tmux, et sur le
bureau si `notify-send` (paquet libnotify) est installé.

## Image de fond de Ghostty

`fond` ouvre la liste des images avec fzf, et le fond change pendant que vous la parcourez. Entrée garde
l'image, Échap remet la précédente. `Ctrl+F` ajoute l'image aux favoris (★) ou l'en retire (☆).

| Commande | Effet |
|---|---|
| `fond ~/un/long/chemin` | mémorise ce dossier, puis ouvre la liste ; à faire une fois par dossier |
| `fond` | ouvre la liste des dossiers mémorisés |
| `fond fav` | ouvre la liste des favoris |
| `fond fav ajouter`, `fond fav retirer` | ajoute ou retire l'image affichée, ou celle dont on donne le chemin |
| `fond opacite 0.4` | règle l'opacité, de 0 à 1 (0.27 au départ) |
| `fond aucun` | retire l'image |
| `fond dossiers`, `fond oublier DOSSIER` | liste les dossiers, en retire un |

### Une image par phase du pomodoro

Le fond peut suivre le pomodoro de tmux : au lancement, l'image habituelle est mise de côté ; à l'arrêt, elle
revient. Suspendre ne change rien.

| Commande | Effet |
|---|---|
| `fond travail` | ouvre la liste : `Ctrl+F` ajoute l'image au travail (★) ou l'en retire (☆) |
| `fond pause`, `fond grande_pause` | de même pour les pauses |
| `fond travail ajouter`, `retirer`, `liste` | comme `fond fav`, sans passer par la liste |
| `fond pomodoro` | montre les images de chaque phase |

Les images sont dans `~/.config/fond_ghostty/pomodoro`, hors du dépôt, modifiable à la main :

```
# un chemin par ligne, ~ accepté
[travail]
~/Images/foret.jpg
~/Images/montagne.jpg
[pause]
~/Images/plage.png
[grande_pause]
```

1. Plusieurs images dans une section se succèdent, une par phase.
2. `[grande_pause]` vide : celles de `[pause]` servent. Autre section vide : l'image habituelle.
3. Une image effacée du disque est sautée. Sans ce fichier, le pomodoro ne touche pas au fond.
4. Un fond choisi à la main pendant un pomodoro reste jusqu'à la phase suivante, et devient l'image habituelle.

Images PNG et JPEG seulement, avec Ghostty 1.2 ou plus récent. Sous macOS, il faut un Ghostty pilotable par
AppleScript (essayé avec la 1.4). Le greffon s'utilise aussi seul : chargez
`plugins/fond_ghostty/fond_ghostty.plugin.zsh` dans zsh et ajoutez `config-file = ?fond` à la configuration de
Ghostty. Le choix, les dossiers et les favoris restent sur la machine,
hors du dépôt.

## Police et taille du texte

Le dossier `fonts` contient JetBrains Mono avec les icônes [Nerd Fonts](https://www.nerdfonts.com/) 3.2.1
(`JetBrainsMono Nerd Font Mono`, quatre styles), sous [licence SIL OFL 1.1](fonts/OFL.txt).
`install_font.sh` la copie dans `~/.local/share/fonts`, ou `~/Library/Fonts` sur Mac. Fermez ensuite Ghostty
et rouvrez-le. Sans elle, Ghostty prend sous Linux la police à chasse fixe du système, sans ligatures.

Pour savoir laquelle sert vraiment : `ghostty +show-face --cp=0x41` doit répondre `JetBrainsMono NFM`
(`JetBrainsMono Nerd Font Mono` sur Mac). Si la réponse est bonne mais que `=>` ne devient pas une flèche,
une fenêtre de Ghostty est restée ouverte depuis l'installation.

| Commande | Effet |
|---|---|
| `typo info` | taille, police, et si elle est installée |
| `typo up`, `typo down` | un point de plus, un point de moins |
| `typo 14` | cette taille, de 6 à 72 (`13.5` est possible) |
| `typo origine` | revient à la taille de `ghostty.config` |

Avant Ghostty 1.3, une fenêtre déjà ouverte ne change qu'avec `Ctrl+0`. Il en va de même, dans toutes les
versions, après un agrandissement au clavier. La taille choisie reste sur la machine, dans
`~/.config/ghostty/typo`.

## Clavier bépow

Le dossier [`keyboard_layout`](keyboard_layout/README.md) contient la disposition bépow, pour Mac et pour Linux.
Sous X11, `mon_clavier garder` l'active à chaque session et `mon_clavier azerty` revient en arrière.

## Pavé tactile

`mon_touchpad classique` remet le défilement à deux doigts dans le sens d'une molette, et
`mon_touchpad naturel` dans celui d'un téléphone. L'effet est immédiat et gardé d'une session à l'autre,
sans sudo. `mon_touchpad info` donne le réglage actuel.

Fonctionne avec GNOME, Cinnamon et MATE, et avec les autres bureaux sous X11 si `xinput` est installé.

`mon_touchpad gestes` active les gestes à trois ou quatre doigts sous GNOME avec X11, que GNOME réserve
sinon à Wayland :

| Geste | Effet |
|---|---|
| vers le haut | aperçu des fenêtres |
| vers le bas | fermer l'aperçu |
| vers la gauche, la droite | bureau voisin, dans le sens du défilement |

Les bureaux suivent le réglage du défilement. En `classique`, comme avec une molette, glisser vers la gauche
ramène au bureau précédent ; en `naturel`, comme sur un téléphone, il mène au bureau suivant. Le réglage est
relu à chaque geste : `mon_touchpad classique` ou `naturel` prend effet aussitôt.

`mon_touchpad gestes non` les arrête, et `mon_touchpad gestes essai` affiche ce que le pavé reconnaît. Il
suffit de Python et d'un serveur X 21.1 ou plus récent : ni démon système, ni droit d'administrateur.

## Images et Yazi (plus tard)

Les réglages sont déjà écrits, en commentaire et expliqués, dans `ghostty.config` et `tmux.conf`.
Un `#` collé au mot marque une ligne à activer. Quand la machine sera prête :

1. Installez [Yazi](https://yazi-rs.github.io/docs/installation) et `file`, seul outil indispensable.
   Selon les aperçus voulus, ajoutez `ffmpeg` (vidéos), `poppler` (PDF), `resvg` (SVG), `jq` (JSON)
   et 7-Zip (archives).
2. Hors de tmux, lancez `yazi` dans Ghostty : les images s'affichent sans réglage.
3. Pour tmux, recopiez dans `~/.tmux.conf.local`, sans le `#`, les trois premières lignes de la section
   « Images et Yazi » de `tmux.conf`. La quatrième, `input-buffer-size`, demande tmux 3.6.
4. Relancez tmux avec `tmux kill-server`, qui ferme toutes les sessions.

Avec tmux 3.5a, une image de plus de 1 Mo peut ne pas s'afficher. La commande `y` est active
dès que Yazi est installé.

## Réglages propres à une machine

Ces fichiers sont lus s'ils existent et ne sont jamais publiés : adresses internes, alias de projet et
variables d'environnement vont là.

1. **zsh** : `custom/before_zshrc` et `custom/after_zshrc`, dans le dépôt mais ignorés par git
   ([mode d'emploi](custom/README.md)). `~/.zshrc.local` est lu aussi.
2. **Vim** : `custom/after_vimrc`
3. **tmux** : `~/.tmux.conf.local`
4. **Ghostty** : `~/.config/ghostty/local`

## zsh par défaut

Ghostty et tmux lancent zsh d'eux-mêmes. Pour en faire aussi le shell du compte :

```sh
chsh -s "$(command -v zsh)"
```

Le changement prend effet à la prochaine ouverture de session. Sur un poste dont les comptes sont gérés de
façon centralisée (LDAP, Active Directory), `chsh` peut être refusé ; les réglages de Ghostty et de tmux suffisent.

## En cas de problème

1. **`missing or unsuitable terminal: xterm-ghostty`** : ajoutez `term = xterm-256color` dans `~/.config/ghostty/local`.
2. **Affichage brouillé dans tmux** : si `infocmp tmux-256color` échoue, ajoutez
   `set -g default-terminal "screen-256color"` dans `~/.tmux.conf.local`.
3. **`E319` au lancement de Vim** : la machine n'a que `vim-tiny` ; il faut le paquet `vim` complet.
4. **`Ctrl+R` n'ouvre pas fzf** : fzf est absent, ou ses raccourcis ne sont pas dans un dossier connu.
