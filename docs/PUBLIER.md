# Publier une nouvelle version soi-même

Le code vit sur GitHub, le jeu vit sur Roblox. Fusionner sur GitHub ne change pas le jeu : il faut ensuite construire le fichier et le publier dans Studio.

## 1. Fusionner sur GitHub
1. Ouvrir https://github.com/Enoki0386/Votg/pulls et cliquer sur la pull request.
2. Vérifier en haut qu'elle va vers `claude/project-thread-ji5ufi`, la branche principale. Sinon : Edit, à côté du titre, puis changer la branche de base.
3. Cliquer sur **Merge pull request**, puis **Confirm merge**.
4. S'il y en a plusieurs qui se suivent, commencer par la plus ancienne. Si GitHub affiche un conflit, s'arrêter et demander à Claude.

## 2. Récupérer le code et construire le fichier
Dans VS Code, ouvrir le dossier `Votg`, puis Terminal > Nouveau terminal :

```
git pull
rojo build default.project.json -o VOTG-v6.rbxl
```

La deuxième commande remplace `VOTG-v6.rbxl` par la nouvelle version. Le fichier ne doit pas être ouvert dans Studio à ce moment-là.
Si `rojo` n'est pas reconnu, demander le fichier à Claude.

## 3. Vérifier que personne n'a modifié le jeu en ligne
Publier remplace tout le jeu en ligne. Un changement fait directement dans Studio par un collaborateur serait effacé.
1. Demander aux collaborateurs s'ils ont modifié le jeu, et de le fermer dans Studio (sinon Roblox refuse la publication).
2. Dans le doute, garder une sauvegarde : ouvrir « Votg » en ligne, puis Fichier > Télécharger une copie.

## 4. Essayer, puis publier
1. Dans Studio, fermer le jeu en ligne, puis Fichier > Ouvrir depuis un fichier > `VOTG-v6.rbxl`.
2. F5 pour essayer, Maj+F5 pour arrêter. Regarder la fenêtre Sortie : pas de nouvelle ligne rouge.
3. Fichier > **Publier sous** > le « Votg » avec l'étoile (pas celui à la grille grise).
4. Cocher la ligne « Votg », pas « Ajouter comme nouveau lieu », puis **Écrire par dessus**.
5. Fermer le fichier sans enregistrer, puis rouvrir « Votg » en ligne pour voir le résultat.

Ne jamais cliquer sur « Connect » dans la fenêtre Rojo de Studio : des scripts pourraient être effacés.

## En cas d'erreur
Le jeu en ligne garde ses anciennes versions : sur https://create.roblox.com, ouvrir Votg, puis l'historique des versions du lieu, et restaurer la précédente.
