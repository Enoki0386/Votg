# État du projet VOTG

- Contexte du jeu : docs/CONTEXTE.md (v1, validé).
- Direction artistique « ville jouet » posée (2027-01-01) : docs/DIRECTION-ARTISTIQUE.md, à suivre pour tout nouvel élément visible. Carte, caisses, objets et interface refaits.
- Étape 1 codée (2027-01-01) : structure Rojo en Luau strict, sauvegarde, 8 parcelles, caisses et inventaire dans le Garage abandonné.
- Vérifié : `scripts/check.sh` (format, lint, types, tirages, génération du .rbxl).
- Premier essai du propriétaire (2027-01-01), puis corrections : carte visible avant F5, jeu en anglais, claim des parcelles, vie/dégâts des caisses, vitesse 24, pas coupés, inventaire, téléportation en un clic avec écran de chargement.
- Essayé par Claude dans Roblox Studio (2027-01-01) : carte, caisses, butin, sac à dos, claim, téléportation.
- Étape 2 codée (2027-01-01) : pièces, affinage payant (laver, polir, restaurer), tablette de vente, clients PNJ avec avis, ventes hors ligne, piliers (prix fixe et enchères entre joueurs du serveur), boutique agrandie, guide de départ.
- Essayé dans Studio, seul : première vente, prix trop haut refusé, avis, lavage, mise aux enchères. Échanges entre joueurs vérifiés par `tests/auctions.luau` seulement : à essayer à deux.

## Essayer
Ouvrir `VOTG.rbxl` dans Roblox Studio puis F5. Se générer soi-même : `scripts/check.sh` (Linux), sortie `build/VOTG.rbxl`.
Pour tester la sauvegarde : publier le jeu, puis Game Settings > Security > Enable Studio Access to API Services. Les essais Studio utilisent des données séparées (`PlayerData_Studio`).
À la publication : régler le serveur sur 8 joueurs maximum (8 parcelles).

## Repères
- Réglages : `src/shared/Config.luau`. Objets : `src/shared/Items.luau` (ne pas renommer les clés, elles sont sauvegardées).
- Style : `src/shared/Style.luau` (couleurs), `src/shared/Toy.luau` (modèles 3D), `src/client/Ui.luau` (interface).
- Serveur : `src/server/Systems/`. Carte : `assets/Map.rbxm`, générée par `scripts/build-map.luau` (le relancer écrase les retouches manuelles de ce fichier).
- Sauvegarde : ProfileStore (copié dans `vendor/`, licence Apache 2.0).

## Règles de vente
- Un objet en vente reste dans l'inventaire, marqué `listing` : il n'existe qu'à un seul endroit, donc pas de duplication.
- L'heure d'achat par un PNJ est tirée à la mise en vente et sauvegardée. Délais : `Config.SaleTimes`, multipliés par la rareté.
- Prix moyen : vendu en 3 min au plus (Common) à 12 min (Legendary). Au-delà de 1,5 fois la valeur, personne n'achète.
- Ajouter une étape d'affinage : `Config.Refinements`, `Style.Levels`, `Toy.Stations` (et `SPOT_COLORS` dans WorkshopUI).

## Retours du propriétaire, à faire plus tard (pas maintenant)
Le rendu ne lui convient pas encore : lobby plus grand, bancs qui semblent voler (dossier détaché de l'assise), couleurs vives à garder mais à épurer (« trop bling-bling »). S'inspirer des jeux du moment, surtout Pet Simulator 99, et des jeux Brainrot.

## Prochaine tâche
Fin de l'étape 2 : meilleurs outils. Puis étape 3.

## Plan validé (environ 1 semaine par étape)
1. Base : structure du projet, sauvegarde, parcelles, ouverture de caisses dans 1 zone.
2. Boucle d'argent : nettoyage, vitrine, prix, PNJ acheteurs, outils.
3. Progression : boosts, niveaux, 2e zone, agrandissement, enchères de conteneurs du serveur.
4. Sortie : interface, équilibrage, tests à plusieurs, game passes, publication.
