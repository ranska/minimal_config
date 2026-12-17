# Réglages propres à cette machine

Git ignore tout ce dossier, sauf ce fichier : correctifs rapides, variables d'environnement et jetons
peuvent y rester sans être publiés. `git pull` n'y touche pas.

| Fichier | Moment du chargement | À y mettre |
|---|---|---|
| `before_zshrc` | avant tout le reste de `zshrc` | `PATH`, `FPATH`, proxy : ce dont la suite a besoin |
| `after_zshrc` | après tout le reste | alias, raccourcis, `EDITOR`, tout ce qui doit avoir le dernier mot |
| `after_vimrc` | après tout le reste de `vimrc` | raccourcis, thème, serveur de tests : réglages de Vim |

Tous sont facultatifs. Pour les créer, lisibles par vous seul :

```sh
cd ~/minimal_config/custom
touch before_zshrc after_zshrc after_vimrc
chmod 600 before_zshrc after_zshrc after_vimrc
```

Exemple :

```sh
# after_zshrc
export MON_JETON="…"
alias logs='cd /var/log && ls -lt | head'
```

Après une modification : `exec zsh`.

Deux commandes à éviter : `git add -f`, qui publierait un fichier ignoré, et `git clean -x`, qui effacerait
ces fichiers. Ils n'existent que sur cette machine : gardez-en une copie si vous y tenez.
