# État du projet VOTG

**Version actuelle : île 1 low-poly pastel** (2027-01-02, PR 8), validée par le propriétaire et publiée sur son jeu Roblox « Votg » (copie en ligne identique à la build, vérifiée). Essayée en solo sur PC ; pas sur téléphone ni à deux. Garage = entrepôt ouvert, auction house en usine avec un seul compte à rebours, logo lune + étoile, constellation par boutique, menu en une ligne, même corps carré pour tous, passants = amis. Produits Robux de la Royal Box : plus tard.

**Depuis, pas encore publié** (2027-01-02, demande du second collaborateur) : quai et bac au bout de l'avenue (`buildHarbor`, `Toy.ferry`), traversée vers World 2 à 32 500 pièces, écran du billet (`FerryUI.luau`), grand voilier (`Config.Ferry`, environ 1 h 10 de jeu actif selon `scripts/sim-ferry.py`). L'île 2 n'existe pas : le bac annonce le prix et ne prend rien. Ciel : « Cartoon Skybox » gratuit de @SixEightJake (modèle 528506487, choisi par Claude), images déclarées dans `default.project.json`. Ni ciel, ni quai, ni bac essayés en jeu.

**Pets et œuf** (publiés le 2027-01-02, demande du second collaborateur) : 6 pets (`src/shared/Pets.luau`) tirés d'un œuf à 1 500 pièces, à gauche de la place (`buildEgg`, `Config.Egg`). Chances fixées par lui : 30, 30, 23, 12, 4 et 1 %, affichées dans l'écran de l'œuf (`EggUI.luau`). Doublon : 300 pièces rendues. 3 pets au plus suivent le joueur. Tirage et équipement : `PetShop.luau` (serveur) ; choix : `PetsUI.luau` (menu « Pets »). Modèles `Toy.Pets`, dessinés par chaque client (`PetFollow.luau`). Tous les bonus passent par `Pricing.boost` : argent des clients, dégâts, chance d'objets Rare et mieux (caisses seulement, jamais les lots ni la Royal Box), vitesse de frottage. **Avant de vendre la Royal Box en Robux** : ses objets se revendent en pièces, qui paient l'œuf ; vérifier si l'œuf devient un objet aléatoire payant indirect (PolicyService).

**Lot « modifs » (2027-01-02, liste du propriétaire), ni publié ni essayé dans Studio** :
- Textures, icônes plates, prix gravés sur les étagères, étincelles de coup critique (10 %, ×3), écran LEVEL UP.
- Force : `Pricing.strength` suit le nombre de caisses ouvertes, PV et paliers dans `Config`.
- Présence : un joueur dans sa boutique vend 3 fois plus vite (`Config.PresenceSpeed`). Client chanceux : 6 %, paie double.
- Enchères sur pilier : 5, 15, 30 ou 60 min au choix (`Config.AuctionMinutes`). Si le vendeur part, l'enchère se conclut ou l'objet passe sur une étagère et se vend hors ligne.
- Auction house calée sur xh00, 15, 30, 45. Avis : 50 au plus. 10 premiers lavages gratuits.
- Établi en 3 étapes (objet, action, nettoyage 3D), cadenas sur ce qui est bloqué, amélioration proposée sur place.
- Œuf : « Hatch x3 » et « Auto » derrière deux game passes. **À faire par le propriétaire** : créer les 2 game passes, mettre leurs numéros dans `Config.Passes` (0 = verrouillé). Un pass lié à un tirage en pièces : revérifier PolicyService avant la vente.
- Effets au hasard : chaque objet obtenu tire un « pot » (`Config.EquipBoosts` selon la rareté, ±30 %, × `potScale` de l'île), partagé entre 1, 2 ou 3 effets (`Pricing.rollEffects`). Sauvegarde version 5 ; les anciens objets gardent leur effet d'avant.
- Passants : tête, accessoires et vêtements à volume complets (`Avatar.simplify(..., full)`). Les joueurs gardent le corps simplifié.
- À regarder en premier dans Studio : rendu des métaux (peut être sombre), fluidité (non mesurée), masquage du décor lointain.

**Ensuite** : île 2 (thème à valider), Royal Chest par île (légendaire et mythique seulement).

## Reprendre
1. Lire ce fichier, puis seulement les fichiers utiles à la demande. Contexte : docs/CONTEXTE.md. Style obligatoire : docs/DIRECTION-ARTISTIQUE.md.
2. Partir de la branche par défaut (`claude/project-thread-ji5ufi`).
3. Le jeu Roblox « Votg » est la référence. Avant de le remplacer, vérifier que personne ne l'a modifié dans Studio : Fichier > Télécharger une copie, puis comparer avec la dernière version livrée. Ces changements ne sont pas sur GitHub et seraient effacés.
4. Coder, lancer `scripts/check.sh` une fois à la fin, essayer, puis publier sur le même jeu : Fichier > Publier sous > Votg (pas la grille grise) > Votg > Écrire par dessus. Roblox refuse la publication si un collaborateur a le jeu ouvert (Création en équipe) : il doit le fermer.

## Ce qui marche
- Parcelles, sauvegarde, sac, livre des objets, réglages, tutoriel en 7 étapes.
- Caisses : carton, caisse, grande caisse, coffre-fort, coffre au trésor (`Config.CrateKinds`). Le coffre se casse à plusieurs : chacun reçoit son propre butin dès 10 % des dégâts.
- Objets équipés : 4 au plus, depuis le sac, non exposés (décision du propriétaire, 2027-01-02). 3 effets selon l'objet : Power, Charm, Treasure, affichés en bas à gauche (`Buffs.luau`).
- Nettoyage 3D : leçon la première fois, grade d'établi (Common au départ, puis une rareté de plus par grade).
- Tablette : vente, prix ±10 % symétrique, avis par objet. Un client n'entre que pour acheter.
- Les 4 piliers servent aux enchères entre joueurs. Les étagères du fond portent les ventes à prix fixe, pour les clients PNJ et les joueurs. Le visiteur enchérit devant un pilier (« Bid ») ou ouvre « Browse shop » au comptoir ; il peut liker la boutique. Menu « Visit Shops ».
- Auction house : ancienne usine, interface plein écran, 3 enchères toutes les 15 min avec rivaux PNJ, 2 lots mystère en pièces et la Royal Box en Robux (×1, ×10, chance de chaque objet affichée).
- Avatars : même corps carré pour tous, géants réduits (`Config.MaxCharacterHeight`), murs des boutiques rehaussés.

Essayé dans Studio en solo et à 2 joueurs (mode « Serveur & Clients » : visite, like, enchère sur pilier). **Pas essayé** : mobile, coffre partagé, vrai paiement en Robux, sauvegarde en ligne, passage d'une vraie sauvegarde v5 à la v6, ventes hors ligne, avatar géant.

## Essayer
Ouvrir `VOTG.rbxl` dans Roblox Studio puis F5. Se générer soi-même : `scripts/check.sh` (Linux), sortie `build/VOTG.rbxl`.
Pour tester la sauvegarde : publier le jeu, puis Game Settings > Security > Enable Studio Access to API Services. Les essais Studio utilisent des données séparées (`PlayerData_Studio`).
À la publication : régler le serveur sur 8 joueurs maximum (8 parcelles).

## Règles de livraison (propriétaire, 2027-01-01)
- Toujours partir de la dernière version du code et corriger seulement ce qui ne va pas : ne rien refaire de zéro, utiliser le moins de tokens possible.
- Après l'essai d'une nouvelle version, supprimer la précédente (`.rbxl`) de son dossier Votg : un seul fichier, le dernier. Ne supprimer que les fichiers livrés par Claude, et signaler avant tout fichier modifié à la main.
- Un seul jeu et un seul fichier (2027-01-02) : modifier le jeu de base, ne pas créer de version alternative ni de nouveau `.rbxl` à côté.

## Repères
- Réglages : `src/shared/Config.luau`. Objets : `src/shared/Items.luau` (ne pas renommer les clés, elles sont sauvegardées).
- Style : `src/shared/Style.luau` (couleurs), `src/shared/Toy.luau` (modèles 3D, `facet` taille les formes rondes en facettes), `src/client/Ui.luau` et `Window.luau` (interface), `Menu.luau` (menu du bas).
- Serveur : `src/server/Systems/`. Carte : `assets/Map.rbxm`, générée par `scripts/build-map.luau` (le relancer écrase les retouches manuelles de ce fichier).
- Sauvegarde : ProfileStore (copié dans `vendor/`, licence Apache 2.0).

## Règles de vente
- Un objet en vente reste dans l'inventaire, marqué `listing` : il n'existe qu'à un seul endroit, donc pas de duplication.
- L'heure d'achat par un PNJ est tirée à la mise en vente et sauvegardée. Délais : `Config.SaleTimes`, multipliés par la rareté.
- Prix moyen : vendu en 3 min au plus (Common) à 12 min (Legendary). Au-delà de 1,5 fois la valeur, personne n'achète.
- Ajouter une étape d'affinage : `Config.Refinements` (bonus, coût, prix de déblocage), `Style.Levels`, `Toy.Tools` et `SPOT_COLORS` dans Restore.

## Maison des enchères et objets équipés
- Conteneurs : `Config.Container*`, `src/server/Systems/Containers.luau`. L'état affiché passe par les attributs de `Container1` à `Container3` ; le contenu caché reste sur le serveur, sauf l'indice, jusqu'à la vente.
- Lots mystère : `Config.Lots`, `src/server/Systems/Lots.luau`. Les lots en pièces ne sont jamais rentables en moyenne à la revente (vérifié par les tests).
- Équilibrage (2027-01-02) : les rivaux PNJ montent entre 75 et 115 % de la vraie valeur (`Config.RivalLimit`) : on gagne surtout en nettoyant ce qu'on a acheté.
- L'argent d'une offre est réservé, jamais débité avant la fin (`Wallet.reserve`).
- `equipped` est un numéro d'emplacement de 1 à 4 (depuis la sauvegarde version 4) ; un objet équipé ne peut pas être mis en vente.

## Royal Box (Robux)
- Décision du propriétaire (2027-01-02), qui remplace « pas de chance vendue contre des Robux » pour cette boîte. Les pièces du jeu ne se vendent toujours pas.
- **À faire par le propriétaire** : créer 2 produits développeur (×1 et ×10) sur create.roblox.com, puis mettre leurs numéros dans `products` du lot « Royal Box » (`Config.Lots`). Tant qu'ils valent 0 : « Coming soon! » en ligne, essai gratuit dans Studio.
- Règles Roblox appliquées (`Policy.luau`) : chances affichées, vente bloquée si `ArePaidRandomItemsRestricted`, objets marqués `paid` échangés entre joueurs seulement si `IsPaidItemTradingAllowed` pour les deux. https://create.roblox.com/docs/production/monetization/paid-random-items
- Livraison : `PlayerData.grantOnce`, une seule fois par reçu, confirmée à Roblox après sauvegarde.

## Retours du propriétaire, à faire plus tard (pas maintenant)
Meilleurs moyens de nettoyage à acheter petit à petit (eau, puis produits...), au-delà de wash, polish et restore.
Modèles 3D : plus tard, avec un autre abonnement ou un outil gratuit.
Le rendu ne lui convient pas encore : lobby plus grand, couleurs vives à garder mais à épurer (« trop bling-bling »). S'inspirer des jeux du moment, surtout Pet Simulator 99, et des jeux Brainrot.

## Prochaines idées, dans l'ordre
1. Retours du propriétaire et de ses collaborateurs sur la v6.
2. Essai à deux joueurs et sur mobile.
3. Meilleurs outils, niveaux, 2e zone, agrandissement de la boutique.
4. Graphismes (voir ci-dessus), puis équilibrage et game passes.

## Plan validé (environ 1 semaine par étape)
1. Base : structure du projet, sauvegarde, parcelles, ouverture de caisses dans 1 zone.
2. Boucle d'argent : nettoyage, vitrine, prix, PNJ acheteurs, outils.
3. Progression : boosts, niveaux, 2e zone, agrandissement, enchères de conteneurs du serveur.
4. Sortie : interface, équilibrage, tests à plusieurs, game passes, publication.
