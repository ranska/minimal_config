# Disposition bépow

Variante personnelle du bépo, pour un clavier AZERTY ISO (celui qui a une touche `< >` à gauche du `W`).

| Fichier | Rôle |
|---|---|
| `mac/bepow_v5.keylayout` | disposition pour Mac, au format Ukelele |
| `mac/karabiner.json` | Karabiner : Verr. Maj devient Échap ; ⌘ et ⌥ de droite échangés |
| `linux/symbols/bepow` | la même disposition pour Linux (XKB) |
| `clavier.sh` | essai sous X11, sans droits d'administration |
| `local/` | fichiers propres à une machine, ignorés par git |

## Essayer sous Linux

```sh
./clavier.sh verifier          # compile, sans rien changer
./clavier.sh essayer           # active ; sans Entrée, l'ancien clavier revient après 30 secondes
./clavier.sh essayer echange   # idem, avec Ctrl et Alt de gauche échangés
./clavier.sh azerty            # repasse en AZERTY
```

`echo $XDG_SESSION_TYPE` indique le type de session. Sous Wayland, la disposition compile aussi, mais le
script ne sait pas encore l'activer.

L'échange met Ctrl sous le pouce, comme ⌘ sur le Mac : pratique pour copier et coller dans les fenêtres. En
contrepartie, les raccourcis du terminal (Ctrl + C, Ctrl + R) changent eux aussi de place.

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
