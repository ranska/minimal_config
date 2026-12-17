# Disposition bépow

Variante personnelle du bépo, pour un clavier AZERTY ISO (celui qui a une touche `< >` à gauche du `W`).

| Fichier | Rôle |
|---|---|
| `mac/bepow_v5.keylayout` | disposition pour Mac, au format Ukelele |
| `mac/karabiner.json` | Karabiner : Verr. Maj devient Échap ; ⌘ et ⌥ de droite échangés |
| `linux/symbols/bepow` | la même disposition pour Linux (XKB) |
| `clavier.sh` | activation sous X11, sans droits d'administration |
| `local/` | fichiers propres à une machine, ignorés par git |

## Sous Linux (X11)

Aucun droit d'administration, aucun redémarrage. Avec le `zshrc` de ce dépôt, `mon_clavier` remplace `./clavier.sh`.

```sh
mon_clavier              # active bépow jusqu'à la fin de la session
mon_clavier essayer      # l'active ; sans Entrée, l'ancien clavier revient après 30 secondes
mon_clavier garder       # l'active, maintenant et à chaque ouverture de session
mon_clavier azerty       # revient à l'AZERTY, maintenant et pour la suite
mon_clavier claviers     # montre les claviers branchés et leur disposition
mon_clavier verifier     # compile les dispositions, sans rien changer
```

1. `garder` écrit un seul fichier, `~/.config/autostart/clavier-bepow.desktop` ; `azerty` le supprime. Après
   un déplacement du dépôt, relancer `garder`.
2. L'écran de connexion reste en AZERTY. Le verrouillage d'écran, lui, suit la session : il est en bépow.
3. `essayer echange` et `garder echange` mettent Ctrl sous le pouce gauche, comme ⌘ sur le Mac : pratique pour
   copier et coller dans les fenêtres. En contrepartie, les raccourcis du terminal (Ctrl + C, Ctrl + R)
   changent eux aussi de place.
4. `echo $XDG_SESSION_TYPE` indique le type de session. Sous Wayland, la disposition compile aussi, mais le
   script ne sait pas encore l'activer.

### Un clavier avec sa propre disposition

Placer un fichier XKB dans `local/symbols/NOM` : il est chargé sur le clavier dont le nom contient `NOM`, sans
tenir compte des majuscules. Les autres claviers restent en bépow. Après un branchement, relancer `mon_clavier`.

## Installer sur Mac

1. Copier `mac/bepow_v5.keylayout` dans `~/Library/Keyboard Layouts/`.
2. Fermer puis rouvrir la session.
3. Dans Réglages > Clavier > Méthodes de saisie, ajouter « bépow_v5 » (rubrique Autres).

## Nouveautés de la version 5

1. **Maj + `.`** donne `…` au lieu d'un second `K`.
2. **Maj + `†`** donne `✨` au lieu d'un second `M`.
3. **Option + Maj + `q`** donne `â` au lieu du texte « 0x0e2 ».
4. **Option + Maj + `^`** est un accent circonflexe mort : suivi de `o`, il donne `ô` ; suivi d'une espace, `^`.
5. **Option + `m`** donne `œ` ; avec Maj, `Œ`.

## Différences entre Linux et Mac

1. **Alt Gr** remplace Option, à droite seulement. Alt gauche reste un Alt ordinaire.
2. **Verr. Maj** devient Échap sans logiciel supplémentaire.
3. **Ctrl droit** devient Compose, pour les caractères absents du clavier.
4. **Alt Gr + espace** donne une espace ordinaire ; avec Maj, une espace insécable. Sur le Mac, rien.
