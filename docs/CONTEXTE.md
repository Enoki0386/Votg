# VOTG : contexte du jeu (v1, validé le 2027-01-01)

Statut : validé par le propriétaire, propositions de Claude comprises.

## En une phrase
Un simulateur Roblox où chaque joueur tient un pawn shop : il ouvre des caisses, nettoie des objets sales, les revend ou les expose pour leurs boosts, et dispute des conteneurs mystère aux enchères.

## Cadre
- Plateforme : Roblox, code en Luau écrit par Claude Code.
- Langue du jeu : anglais (public international).
- Durée : 1 mois, avec l'abonnement Claude du propriétaire.
- Objectif : un jeu qui peut rapporter (sans garantie).
- Inspirations : les émissions d'enchères de conteneurs (Container Wars), Pet Simulator X, les simulateurs et tycoons Roblox.

## Boucle principale
1. Aller dans une zone et ouvrir des caisses (1 à 3 objets par caisse).
2. Nettoyer les objets, trouvés sales et abîmés.
3. Vendre (vitrine ou mise en ligne) ou exposer pour le boost.
4. Gagner de l'argent, améliorer outils et parcelle, débloquer des zones par niveau.
5. Toutes les 15 minutes : enchères sur 3 conteneurs.

## Règles
- **Parcelle** : une par joueur, choisie et réclamée comme dans un tycoon ; c'est son pawn shop. Agrandissable, aménageable, visitable.
- **Objets** : rareté + zone d'origine = valeur. Chaque objet donne un boost, plus fort si la rareté est haute.
- **Vente** : le joueur fixe son prix. Un PNJ achète si le prix est assez attractif.
- **Enchères entre joueurs** : un joueur met un objet de sa vitrine aux enchères pour les visiteurs.
- **Maison des enchères** : près du spawn, 3 conteneurs au contenu caché toutes les 15 minutes, le plus offrant gagne. Version serveur, et version inter-serveur avec de meilleures récompenses.
- **Niveaux** : ils séparent les zones faciles des zones avancées.

## Choix proposés par Claude (validés)
- Outils (pied-de-biche, puis meilleurs) plutôt que des pets en v1 : plus simple et colle au thème. Les assistants/pets viendront après.
- Un objet vendu perd son boost : le choix « vendre ou exposer » devient le cœur du jeu.
- Nettoyage en mini-jeu très court (frotter la saleté), accélérable par de meilleurs outils.
- Un indice visible sur chaque conteneur, pour que l'enchère soit un pari et pas un tirage à l'aveugle.
- PNJ acheteurs : la « mise en ligne » est un simple menu, la vitrine attire les PNJ.

## Précisions du propriétaire (2027-01-01)
- Nettoyage : objet en 3D qu'on tourne et qu'on frotte. Ordre imposé : laver, polir (à débloquer), restaurer (à débloquer ensuite). Chaque étape ajoute un pourcentage au prix.
- Les infos d'un objet montrent seulement sa valeur de base.
- PNJ : petits animaux peu nombreux, qui vont et viennent sans disparaître d'un coup.
- Livre des objets par zone, et animation à la première découverte (silhouette noire, puis probabilité, rareté, prix).
- Plus tard : meilleurs produits de nettoyage.

## Périmètre
**Dans le mois (v1)** : parcelle avec agrandissement et emplacements d'exposition fixes, 2 zones, environ 30 objets, outils, nettoyage, vente aux PNJ, boosts, niveaux, enchères de conteneurs du serveur, visite des parcelles, sauvegarde. Ajout demandé par le propriétaire le 2027-01-01 : vente et enchères entre joueurs d'un même serveur, sur les 4 piliers de la boutique.

**Après la v1** : enchères inter-serveur, décoration libre, pets, nouvelles zones. La première demande le plus de code et de protection contre la triche et la duplication.

## Monétisation
- Proposition v1 : game passes de confort (emplacements de vitrine, nettoyage plus rapide). Pas d'argent du jeu ni de chance vendus contre des Robux.
- Raison : une caisse ou un conteneur payable, même indirectement, avec des Robux devient un « objet aléatoire payant ». Roblox impose alors d'afficher les probabilités et de vérifier PolicyService.
  https://create.roblox.com/docs/production/monetization/paid-random-items

## Technique
- Serveur autoritaire : argent, objets, tirages et enchères sont décidés par le serveur.
