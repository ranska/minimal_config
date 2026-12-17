# Disposition bépow

Variante personnelle du bépo, pour un clavier AZERTY ISO (celui qui a une touche `< >` à gauche du `W`).

| Fichier | Rôle |
|---|---|
| `mac/bepow_v4.keylayout` | disposition d'origine, créée avec Ukelele |
| `mac/karabiner.json` | Karabiner : Verr. Maj devient Échap ; ⌘ et ⌥ de droite échangés |
| `linux/symbols/bepow` | la même disposition pour Linux (XKB) |
| `clavier.sh` | essai sous X11, sans droits d'administration |

## Essayer sous Linux

```sh
./clavier.sh verifier   # compile, sans rien changer
./clavier.sh essayer    # active ; sans Entrée, l'ancien clavier revient après 30 secondes
./clavier.sh azerty     # repasse en AZERTY
```

`echo $XDG_SESSION_TYPE` indique le type de session. Sous Wayland, la disposition compile aussi, mais le
script ne sait pas encore l'activer.

## Différences avec le Mac

1. **Alt Gr** remplace Option, à droite seulement. Alt gauche reste un Alt ordinaire.
2. **Verr. Maj** devient Échap, comme avec Karabiner.
3. **Ctrl droit** devient Compose : Compose, `o`, `e` donne `œ`.
4. **Maj + Alt Gr + `^`** donne un accent circonflexe mort : suivi de `o`, il donne `ô`.
5. **Maj + Alt Gr + `q`** donne `â`. Le fichier du Mac écrit « 0x0e2 », une erreur de saisie.
6. **Alt Gr + espace** donne une espace ordinaire ; avec Maj, une espace insécable.
