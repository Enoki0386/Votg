# VOTG : cahier des charges et évolution

2027-01-01. Proposition, en attente de validation du propriétaire.

## L’essentiel

La v5 contient environ 1 heure de jeu. Avec 5 zones, des niveaux et des outils, la simulation donne environ 10 heures : dernière zone ouverte vers 8 h 30, livre complet vers 9 h 45.

- **Zones :** garage, grenier, bagages perdus, épave, manoir. Chacune apporte 13 objets et une mécanique nouvelle.
- **Point faible à corriger d’abord :** le frottage prendrait les deux tiers du temps de jeu. Il faut des produits plus rapides, puis une machine à laver.
- **Images :** les outils gratuits de Roblox Studio suffisent pour le jeu. Higgsfield servirait surtout aux miniatures et à la bande-annonce, au moment de la sortie.
- **Si le temps manque :** on sort avec 3 zones bien finies, soit environ 6 heures, et les deux autres arrivent en mises à jour.

10 heures de contenu ne veut pas dire que le joueur moyen restera 10 heures. Sur Roblox, le temps de jeu médian est de [16,8 minutes par jour](https://www.gameanalytics.com/reports/2025-roblox-report) (GameAnalytics, 2025) : 10 heures représentent donc environ 5 semaines pour ce joueur. Il faut autant une raison de revenir demain que du contenu.

## Cahier des charges

VOTG est un simulateur Roblox où chaque joueur tient un pawn shop. Il casse des caisses, remet en état des objets sales, les vend et mise sur des conteneurs mystère.

### Cadre

- **Plateforme :** Roblox, jeu en anglais, 8 joueurs par serveur, PC et mobile.
- **Inspirations :** Container Wars pour les enchères, Pet Simulator 99 et les jeux Brainrot pour le style et le rythme.
- **Délai :** fin janvier 2027, avec l’abonnement Claude.
- **Objectif :** un jeu qui peut rapporter, sans garantie.

### Boucle de jeu

1. Casser des caisses dans une zone : 1 à 3 objets sales par caisse.
2. Laver, polir, puis restaurer chaque objet en 3D. Chaque étape coûte des pièces et augmente la valeur.
3. Vendre sur la tablette aux clients, vendre aux joueurs sur les piliers, ou équiper l’objet pour son bonus.
4. Acheter de meilleurs outils et produits, agrandir la boutique, ouvrir la zone suivante.
5. Toutes les 15 minutes, miser sur 3 conteneurs au contenu caché.

### Règles fixes

- Rareté et zone d’origine donnent la valeur de l’objet.
- Un objet vendu perd son bonus : « vendre ou garder » est le choix central.
- Le joueur fixe son prix. Trop cher, les clients refusent et le disent.
- Le serveur décide de tout : argent, tirages, ventes, enchères.
- Ni pièces ni chance vendues contre des Robux. Sinon, les caisses et conteneurs deviennent des [objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items), avec probabilités à afficher et joueurs à exclure selon leur pays.

### État de la v5

| Élément | État | Manque |
| --- | --- | --- |
| Zones | Garage, 13 objets | Autres zones, niveaux |
| Caisses | 1 sorte, 100 points de vie | Caisses rares, outils à acheter |
| Affinage | Laver +50 %, polir +75 %, restaurer +125 % | Produits plus rapides, machine |
| Vente | 8 places sur la tablette, ventes hors ligne | Vente en lot des objets communs |
| Joueurs entre eux | 4 piliers, prix fixe ou enchère | Essai à deux joueurs |
| Maison des enchères | 3 conteneurs, 3 niveaux, rivaux PNJ | Conteneurs liés aux zones |
| Boutique | 8 parcelles, taille fixe | Agrandissement |
| Retour du joueur | Ventes hors ligne seulement | Quêtes, cadeau du jour |
| Mobile | Jamais essayé | Essai et corrections |

### Critères pour sortir le jeu

- [ ] Un nouveau joueur vend son premier objet en moins de 2 minutes, sans aide.
- [ ] Tout se joue au pouce sur téléphone.
- [ ] Une session à 8 joueurs de 30 minutes se termine sans perte ni copie d’objet.
- [ ] La sauvegarde résiste à une déconnexion pendant une vente et une enchère.
- [ ] Aucun écran ne cache un autre texte ou bouton.

## Zones

Les zones suivent une idée simple : des endroits où l’on retrouve des choses oubliées, du plus banal au plus précieux. Chaque zone change la façon de jouer, pas seulement le décor.

| Zone | Couleur | Mécanique nouvelle | Légendaire |
| --- | --- | --- | --- |
| 1. Abandoned Garage | Orange | Casser, laver, vendre | Golden Engine |
| 2. Grandma’s Attic | Rose poudré | Coffres fermés : trouver la clé dans une caisse voisine | Royal Music Box |
| 3. Lost Luggage | Bleu ciel | Valises sur un tapis roulant : les attraper avant la sortie | Pilot’s Gold Watch |
| 4. Sunken Cargo | Turquoise | Gros coffre à casser à plusieurs, butin pour chacun | Captain’s Crown |
| 5. Haunted Manor | Violet | Toutes les 10 minutes, la nuit tombe et une caisse fantôme apparaît | Cursed Diamond Mirror |

### Objets des nouvelles zones

Même répartition que le garage : 5 communs, 3 peu communs, 2 rares, 2 épiques, 1 légendaire. La valeur est celle du garage multipliée par 5, 22, 90 puis 350.

- **Grandma’s Attic :** Yarn Ball, Teapot, Photo Frame, Old Slippers, Alarm Clock ; Teddy Bear, Sewing Machine, Typewriter ; Porcelain Doll, Gramophone ; Rocking Horse, Grandfather Clock ; Royal Music Box.
- **Lost Luggage :** Neck Pillow, Travel Mug, Snow Globe, Sunglasses, Umbrella ; Headphones, Game Console, Hiking Backpack ; Violin Case, Drone ; Designer Suitcase, Telescope ; Pilot’s Gold Watch.
- **Sunken Cargo :** Rusty Anchor, Message Bottle, Fishing Rod, Life Ring, Seashell Lamp ; Brass Compass, Diving Helmet, Ship Wheel ; Treasure Map, Pearl Necklace ; Ship in a Bottle, Golden Harpoon ; Captain’s Crown.
- **Haunted Manor :** Candelabra, Dusty Book, Creaky Chair, Raven Statue, Silver Spoon ; Crystal Ball, Knight Helmet, Stained Lamp ; Haunted Portrait, Pipe Organ ; Vampire Goblet, Suit of Armor ; Cursed Diamond Mirror.

### Organisation de la carte

- Les zones partent de la place, avec un portail fermé visible : le joueur voit ce qu’il n’a pas encore.
- Le portail affiche les trois conditions : niveau, prix, objets trouvés dans la zone précédente.
- La place s’agrandit et reste épurée. Les bancs doivent être posés au sol.
- Les anciennes zones restent utiles : objets manquants, quêtes et conteneurs tirés de toutes les zones ouvertes.

### Zones pour plus tard

Movie Studio, Toy Factory, Military Bunker, Pharaoh’s Tomb, Space Junkyard, Casino Basement (décor seulement, sans jeu d’argent), et une zone d’événement qui change chaque mois.

## Progression sur 10 heures

Aujourd’hui, un joueur débloque la restauration vers 15 minutes et finit le livre vers 1 h 10. Les réglages ci-dessous étalent la progression jusqu’à environ 10 heures.

| Étape | Niveau | Prix | Objets trouvés avant | Atteinte vers |
| --- | --- | --- | --- | --- |
| Grandma’s Attic | 6 | 5 000 | 8 sur 13 | 1 h 10 |
| Lost Luggage | 14 | 75 000 | 8 sur 13 | 3 h 25 |
| Sunken Cargo | 24 | 800 000 | 8 sur 13 | 5 h 50 |
| Haunted Manor | 35 | 7 millions | 8 sur 13 | 8 h 30 |
| Livre complet, 65 objets |  |  | 65 sur 65 | 9 h 45 |

Ces durées sont des médianes sur 60 parties simulées ; 8 joueurs sur 10 finissent le livre entre 8 h 40 et 12 h 20. J’ai supposé 6 secondes entre deux caisses et 15 secondes par frottage au départ, sans ventes hors ligne. À mesurer sur de vrais joueurs.

### Réglages simulés

- **Expérience :** 5 par caisse, 3 par vente, 2 par étape d’affinage, multipliés par 1, 2, 4, 7 et 12 selon la zone. Chaque découverte donne un gros bonus. Passer le niveau n coûte 60 × n.
- **Outils :** 9 niveaux, de 25 à 1 300 dégâts, de 1 500 à 30 millions de pièces.
- **Caisses :** 100, 350, 1 100, 3 200 et 9 000 points de vie selon la zone.
- **Le niveau protège l’équilibre :** sans lui, un Golden Engine restauré (17 500 pièces) ouvrirait tout de suite la zone 2.

### Le frottage, risque principal

Dans la simulation, le joueur frotte pendant 6 h 30 sur 9 h 45, même avec des produits plus rapides. Sans ces produits, tout finir prendrait 15 heures. Trois réponses, dans l’ordre :

1. **Produits :** Water, Soap, Foam Spray, Steam Gun, Ultrasonic Bath. Le frottage passe de 15 à 7 secondes.
2. **Machine à laver :** elle traite seule les objets communs, en lot, pendant que le joueur ouvre des caisses.
3. **Frottage parfait :** nettoyer 100 % de la saleté donne un petit bonus de valeur. Le joueur garde la main sur les beaux objets.

### Ce qui fait avancer, heure par heure

| Moment | Ce que le joueur découvre |
| --- | --- |
| 0 à 10 min | Première caisse, première vente, boutique réclamée, polissage |
| 10 à 30 min | Restauration, premier outil, premier conteneur, quêtes |
| 30 min à 1 h 10 | Savon, 2 étagères de plus, portail du grenier en vue |
| 1 h 10 à 3 h 25 | Grenier et clés, machine à laver, boutique niveau 2 |
| 3 h 25 à 5 h 50 | Tapis roulant, premier assistant, commandes de clients |
| 5 h 50 à 8 h 30 | Coffre à plusieurs, boutique niveau 3, conteneurs d’épave |
| 8 h 30 à 10 h et plus | Nuit au manoir, livre complet, première franchise |

### Raisons de revenir

- **Chaque jour :** 3 quêtes, un cadeau qui grandit sur 7 jours, un « objet recherché » payé 3 fois sa valeur.
- **Pendant l’absence :** les ventes continuent, avec un résumé au retour. Le mécanisme existe déjà.
- **Chaque semaine :** une rareté spéciale à trouver et un classement des meilleurs vendeurs.
- **Après 10 heures, la franchise :** le joueur revend sa boutique contre une étoile et un bonus permanent, puis recommence plus vite. Le livre et les objets équipés sont gardés.

### Objectifs à mesurer après la sortie

| Mesure | Médiane 2025 | Notre cible |
| --- | --- | --- |
| Durée moyenne d’une session | 6,6 min | 15 min |
| Retour le lendemain | 10,2 % | 10 % ou plus |
| Retour après 7 jours | 1,2 % | 1,5 % ou plus |

Source : [GameAnalytics](https://www.gameanalytics.com/reports/2025-roblox-report), sur de gros jeux. Les deux taux de retour concernent les jeux dont les sessions durent 13 à 18 minutes. Roblox recommande surtout les jeux selon le [taux de lancement, les départs immédiats, les jours joués et le temps de jeu par joueur](https://create.roblox.com/docs/production/promotion/discovery).

## Interface, textures et Higgsfield

### Interface

La base est bonne ; il faut surtout désencombrer. Ces remarques viennent des captures de la v5.

- **Textes superposés :** le message d’aide passe sur le nom du conteneur et sur le panneau de l’enchère. Lui réserver une place fixe et masquer les textes du décor quand une fenêtre est ouverte.
- **Trop de choses à gauche :** pièces, caisses, dégâts et téléportations partagent une seule colonne. Garder pièces, niveau et prochain objectif en haut ; mettre les téléportations dans un seul bouton.
- **Boutons « Bid » gris :** ils semblent cassés avant le début. Afficher un compte à rebours sur le bouton, puis le passer au vert.
- **Fenêtres toutes bleues :** une couleur par usage. Bleu pour l’inventaire, vert pour la vente, violet pour les enchères, doré pour le livre.
- **Livre des objets :** un onglet par zone, une barre de progression et une récompense à 5, 10 et 13 objets.
- **Textes trop petits :** les noms de rareté du livre seront illisibles sur téléphone. Moins de colonnes, cartes plus grandes.
- **Objectif suivant toujours visible :** « Attic : level 4/6 ». C’est l’ajout le plus utile pour retenir le joueur.
- **Sensations :** pièces qui volent vers le compteur, chiffre qui grossit, petit son par rareté, vibration sur mobile.

### Textures et décor

Pet Simulator 99 et les jeux Brainrot reposent surtout sur des formes rondes et des aplats de couleur. Il faut donc peu de textures, mais bien choisies.

- **5 matières dessinées pour tout le jeu :** bois, béton, herbe, métal, tissu. Contraste faible, aucun effet photo.
- **3 couleurs par zone :** une dominante, une neutre, un accent. Le fluo sert seulement aux récompenses.
- **Objets vedettes en vrais modèles 3D :** légendaires, caisses, portails et animaux d’abord. Le reste garde les formes actuelles.
- **Lobby :** plus grand, avec des espaces vides, une fontaine ou les trois boules dorées comme repère, et des portails visibles depuis l’arrivée.

### Quels outils

| Outil | À utiliser pour | Coût | Avis |
| --- | --- | --- | --- |
| [Assistant de Roblox Studio](https://create.roblox.com/docs/assistant/guide) | Modèles 3D depuis un texte ou une image, nombre de triangles réglable | Aucun tarif affiché | À essayer en premier |
| [Texture Generator](https://create.roblox.com/docs/studio/texture-generator) | Texture d’un objet 3D, en 30 secondes à quelques minutes | Aucun tarif affiché | À essayer en premier |
| Material Generator | Sols et murs qui se répètent | Dans Studio | Pour les 5 matières |
| [Higgsfield](https://higgsfield.ai/pricing.md) | Miniatures, icône du jeu, bande-annonce | 19 $ par mois pour 270 crédits | Un seul mois, à la sortie |

### Higgsfield : pas maintenant

Higgsfield produit des images et des vidéos. Ses pages de tarifs ne mentionnent aucun modèle 3D, alors que c’est ce qui manque au jeu.

- Une image coûte [2 crédits avec Nano Banana Pro](https://higgsfield.ai/blog/higgsfield-pricing-explained), soit environ 135 images par mois avec l’offre Starter.
- L’offre gratuite ne convient pas : la page de tarifs exclut l’usage commercial, et l’aide signale un [filigrane possible](https://higgsfield.ai/creator-hub/help-center/account/who-owns-my-generations-and-can-i-use-them-commercially).
- Une miniature doit montrer le vrai jeu. Partir d’une capture de Studio, puis l’embellir.
- Préparer 3 miniatures différentes et garder celle qui attire le plus de clics.

## Toutes les idées

« Janvier » veut dire utile aux 10 heures et faisable ce mois-ci. « Après » attend les premiers vrais joueurs.

### Objets et affinage

- **Janvier :** variantes Shiny et Golden d’un même objet, rares et plus chères. Elles multiplient le livre sans nouveau modèle.
- **Janvier :** vente en lot des objets communs à prix réduit, pour vider le sac.
- **Janvier :** verrou sur un objet, contre les ventes par erreur.
- **Après :** pièces cassées à réunir, par exemple 3 morceaux pour un vase.
- **Après :** ensembles à exposer (le salon de grand-mère au complet) qui donnent un bonus.
- **Après :** quatrième étape d’affinage, la peinture, avec couleur au choix.
- **Après :** faux objets à démasquer à la loupe avant d’acheter.
- **Après :** objet numéroté, « le 12e trouvé dans le monde ».

### Boutique

- **Janvier :** 3 tailles de boutique, avec plus d’étagères et de piliers.
- **Janvier :** commandes de clients, « I need a radio », payées plus cher.
- **Après :** négociation rapide avec un client : accepter, refuser ou contre-proposer.
- **Après :** clients qui apportent leurs propres objets à racheter, le vrai métier de pawn shop.
- **Après :** décoration libre, enseigne et musique au choix.
- **Après :** réputation de la boutique, qui attire des clients plus riches.
- **Après :** vendeur employé, puis voleur à la tire à rattraper.

### Exploration

- **Janvier :** caisses dorées rares, annoncées à tout le serveur.
- **Janvier :** les mécaniques de zone : clés, tapis roulant, coffre commun, nuit.
- **Après :** détecteur de métaux, avec trésors enterrés.
- **Après :** passages secrets et badges cachés.
- **Après :** camion de livraison qui tombe en panne en ville, avec ses caisses à prendre.
- **Après :** météo : la pluie lave un peu les objets, l’orage attire les objets maudits.

### Enchères

- **Janvier :** conteneurs qui reprennent le thème des zones ouvertes.
- **Janvier :** rivaux avec un caractère : l’un bluffe, l’autre abandonne vite.
- **Après :** jeter un œil : payer pour voir un deuxième indice.
- **Après :** miser à deux et partager le contenu.
- **Après :** conteneur géant du samedi.
- **Après :** enchères entre serveurs, quand la protection contre la copie d’objets sera éprouvée.

### Animaux et assistants

- **Janvier :** un premier assistant, le chien, qui ramasse le butin.
- **Après :** chat qui frotte, lapin qui attire les clients, corbeau qui repère les caisses rares.
- **Après :** niveaux et chapeaux pour les animaux. Pas d’œufs payants en Robux.

### Entre joueurs

- **Janvier :** noter une boutique visitée d’un cœur, petit bonus pour les deux.
- **Janvier :** petit bonus quand on joue avec un ami. Jouer à plusieurs volontairement fait partie des signaux suivis par Roblox.
- **Après :** échanges directs, avec double confirmation.
- **Après :** guildes de marchands et rue commerçante commune.
- **Après :** concours de la plus belle vitrine.

### Événements

- **Janvier :** heure double le week-end.
- **Après :** zone saisonnière mensuelle et livre d’événement.
- **Après :** codes de cadeaux donnés sur les réseaux.

### Revenus

- **Janvier :** deux game passes de confort : 4 étagères de plus, machine à laver plus rapide.
- **Janvier :** serveurs privés.
- **Après :** enseignes, tenues d’animaux et effets d’ouverture, purement décoratifs.
- **Après :** passe de saison aux récompenses fixes et affichées.
- **À éviter :** pièces, chance, clés ou conteneurs en Robux ; notifications insistantes ; énergie qui bloque le jeu.

## Feuille de route de janvier

Chaque semaine se termine par une version jouable. Une seule nouveauté de fond à la fois, en partant toujours de la dernière version.

1. **2 au 8 janvier, v6 : la progression.** Retours sur la v5, essai à deux et sur téléphone, niveaux, outils, savon et vente en lot. Grandma’s Attic avec ses 13 objets, et l’objectif suivant à l’écran.
2. **9 au 15 janvier, v7 : revenir demain.** Quêtes, cadeau du jour, commandes, machine à laver, boutique niveau 2. Lost Luggage. Interface désencombrée.
3. **16 au 22 janvier, v8 : le beau et le reste.** Lobby agrandi, 5 matières, modèles 3D vedettes. Sunken Cargo, puis Haunted Manor si la v7 est stable.
4. **23 au 31 janvier, v9 : la sortie.** Variantes, assistant, franchise, game passes, équilibrage sur de vrais joueurs, miniatures. Plus de nouvelle mécanique après le 27.

En cas de retard, on retire dans cet ordre : franchise, assistant, Haunted Manor, Sunken Cargo. On ne retire ni l’essai mobile ni l’essai à plusieurs.

### À décider par toi

- [ ] Les 4 nouvelles zones te plaisent-elles, ou faut-il en changer une ?
- [ ] Tes collaborateurs ont-ils modifié la v5 dans Studio ? Il faut récupérer leurs changements avant la v6.
- [ ] Qui peut tester : au moins 2 joueurs en même temps, dont un sur téléphone ?
