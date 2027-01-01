# État du projet VOTG

**Version actuelle : v5** (2027-01-01), acceptée par le propriétaire et fusionnée (PR 1 à 3). Il la publie lui-même sur Roblox pour travailler avec ses collaborateurs.

## Reprendre
1. Lire ce fichier, puis seulement les fichiers utiles à la demande. Contexte : docs/CONTEXTE.md. Style obligatoire : docs/DIRECTION-ARTISTIQUE.md.
2. Partir de la branche par défaut (`claude/project-thread-ji5ufi`).
3. Demander si le jeu a été modifié dans Studio : ces changements ne sont pas sur GitHub, et publier un nouveau .rbxl les effacerait.
4. Coder, lancer `scripts/check.sh` une fois à la fin, essayer, livrer `VOTG-vN.rbxl`.

## Ce qui marche
- Parcelles, sauvegarde, caisses, sac, livre des objets, objets équipés, réglages, guide de départ.
- Nettoyage 3D à l'établi : laver, polir, restaurer (les deux derniers se débloquent).
- Tablette de vente, clients animaux, ventes hors ligne, 4 piliers (prix fixe et enchères entre joueurs).
- Maison des enchères : 3 conteneurs toutes les 15 min, avec enchérisseurs PNJ.

Essayé en solo dans Studio. **Pas essayé** : mobile, plusieurs joueurs, sauvegarde en ligne, ventes hors ligne.

## Essayer
Ouvrir `VOTG.rbxl` dans Roblox Studio puis F5. Se générer soi-même : `scripts/check.sh` (Linux), sortie `build/VOTG.rbxl`.
Pour tester la sauvegarde : publier le jeu, puis Game Settings > Security > Enable Studio Access to API Services. Les essais Studio utilisent des données séparées (`PlayerData_Studio`).
À la publication : régler le serveur sur 8 joueurs maximum (8 parcelles).

## Règles de livraison (propriétaire, 2027-01-01)
- Toujours partir de la dernière version du code et corriger seulement ce qui ne va pas : ne rien refaire de zéro, utiliser le moins de tokens possible.
- Après l'essai d'une nouvelle version, supprimer la précédente (`.rbxl`) de son dossier Votg : un seul fichier, le dernier. Ne supprimer que les fichiers livrés par Claude, et signaler avant tout fichier modifié à la main.

## Repères
- Réglages : `src/shared/Config.luau`. Objets : `src/shared/Items.luau` (ne pas renommer les clés, elles sont sauvegardées).
- Style : `src/shared/Style.luau` (couleurs), `src/shared/Toy.luau` (modèles 3D), `src/client/Ui.luau` (interface).
- Serveur : `src/server/Systems/`. Carte : `assets/Map.rbxm`, générée par `scripts/build-map.luau` (le relancer écrase les retouches manuelles de ce fichier).
- Sauvegarde : ProfileStore (copié dans `vendor/`, licence Apache 2.0).

## Règles de vente
- Un objet en vente reste dans l'inventaire, marqué `listing` : il n'existe qu'à un seul endroit, donc pas de duplication.
- L'heure d'achat par un PNJ est tirée à la mise en vente et sauvegardée. Délais : `Config.SaleTimes`, multipliés par la rareté.
- Prix moyen : vendu en 3 min au plus (Common) à 12 min (Legendary). Au-delà de 1,5 fois la valeur, personne n'achète.
- Ajouter une étape d'affinage : `Config.Refinements` (bonus, coût, prix de déblocage), `Style.Levels`, `Toy.Tools` et `SPOT_COLORS` dans Restore.

## Maison des enchères et objets équipés
- Conteneurs : `Config.Container*`, `src/server/Systems/Containers.luau`. L'état affiché passe par les attributs de chaque `Anchor` ; le contenu caché reste sur le serveur, sauf l'indice.
- L'argent d'une offre est réservé, jamais débité avant la fin (`Wallet.reserve`).
- 4 objets équipés augmentent les dégâts sur les caisses ; un objet équipé ne peut pas être mis en vente.

## Retours du propriétaire, à faire plus tard (pas maintenant)
Meilleurs moyens de nettoyage à acheter petit à petit (eau, puis produits...), au-delà de wash, polish et restore.
Le rendu ne lui convient pas encore : lobby plus grand, bancs qui semblent voler (dossier détaché de l'assise), couleurs vives à garder mais à épurer (« trop bling-bling »). S'inspirer des jeux du moment, surtout Pet Simulator 99, et des jeux Brainrot.

## Prochaines idées, dans l'ordre
Proposition détaillée (5 zones, progression de 10 h, interface, feuille de route de janvier), à faire valider : docs/CAHIER-DES-CHARGES.md. Chiffres : `scripts/sim-progression.py`.
1. Retours du propriétaire et de ses collaborateurs sur la v5.
2. Essai à deux joueurs et sur mobile.
3. Meilleurs outils, niveaux, 2e zone, agrandissement de la boutique.
4. Graphismes (voir ci-dessus), puis équilibrage et game passes.

## Plan validé (environ 1 semaine par étape)
1. Base : structure du projet, sauvegarde, parcelles, ouverture de caisses dans 1 zone.
2. Boucle d'argent : nettoyage, vitrine, prix, PNJ acheteurs, outils.
3. Progression : boosts, niveaux, 2e zone, agrandissement, enchères de conteneurs du serveur.
4. Sortie : interface, équilibrage, tests à plusieurs, game passes, publication.
