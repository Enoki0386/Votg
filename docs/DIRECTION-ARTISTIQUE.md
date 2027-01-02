# Direction artistique de VOTG : low-poly pastel

À lire avant d'ajouter quoi que ce soit de visible. Tout nouvel écran, objet ou île suit ces règles. Remplace « ville jouet » (2027-01-02, choix du propriétaire).

**L'idée.** Des îles en papier plié : grandes facettes plates, couleurs pastel, lumière douce. Référence d'énergie et d'interface : Pet Simulator 99 (rien n'en est copié). Logo (choix du propriétaire, 2027-01-02) : un **croissant de lune pastel, une étoile en son centre**, sur de petits nuages (`Toy.emblem`). Chaque emplacement de boutique a sa **constellation** (`Toy.Constellations`). Vif mais épuré, pas bling-bling.

## Couleurs (`src/shared/Style.luau`, jamais en dur ailleurs)
- Contours et textes sombres : `ink`, bleu nuit. Pas de noir pur.
- Chaque couleur a une version foncée, pour les tranches et les soubassements.
- Huit boutiques, huit couleurs (`Style.Shops`). Raretés : `Config.Rarities`.
- Or : étoiles du logo et récompenses seulement. Vert : avancer. Rouge : fermer, danger.

## Formes (`src/shared/Toy.luau`)
- Tout est à facettes. `cyl()` et `ball()` sont taillés par `facet()` à la construction : 3 ou 4 blocs par cylindre, 9 par boule, 15 par boule aplatie. Un détail de moins de 1,25 stud reste simple.
- Penser téléphone : préférer `box`, `wedge`, `pyramid` ; surveiller le total affiché par `scripts/build-map.luau` (environ 13 000 pièces).
- Textures (demande du propriétaire, 2027-01-02) : matières intégrées à Roblox, choisies par la couleur (`Style.materialOf`, `Style.skin`). Aucun fichier importé. `Neon` seulement pour ce qui éclaire. Saleté métallique : `CorrodedMetal`.
- Ombres : seulement les grandes pièces. Le décor lointain va dans `Map.Culled`, masqué par `Culling.luau`.
- Rien ne flotte, rien ne traverse le sol. Décor sans collision par défaut.

## Thèmes
- Style général commun, plus un thème par île. L'auction house de chaque île suit le thème de l'île.
- Île 1, « garage abandonné » : hangar ou chantier. Tôle ondulée, poutres d'acier apparentes, bois de palette, bandes de danger, cônes, bidons, pneus. La forêt reprend le dessus : lierre, mousse, arbre qui crève le toit. Une touche de rêve : lanternes en étoile.
- Aucun panneau de texte dans le décor, sauf le nom des boutiques et de l'auction house. Un seul compte à rebours, au-dessus de l'auction house. Pas de nuages en blocs : le ciel est un skybox gratuit aux nuages plats (`Lighting.Sky` dans `default.project.json`).

## Interface (`Ui.luau`, `Window.luau`)
- Police unique : Fredoka One. Blanche à gros contour sur une couleur, `ink` sans contour sur fond crème.
- Fenêtre : panneau crème, bord bleu, gros titre penché qui déborde, icône 3D, croix ronde rouge.
- Écran de jeu : un bouton « Menu » en bas au centre, qui ouvre une seule ligne d'icônes, déplacements à gauche, compteurs à droite, effets en bas à gauche. Barre et guide se cachent quand une fenêtre est ouverte.
- Boutons en relief (`Ui.plate`, `Ui.round`) qui s'enfoncent. Icônes de menu et d'effet : images plates dessinées par `Glyph.luau` (patte pour les pets, etc.). Objets à vendre : modèles vus de face, sans ombre. Jamais d'emoji.
- Téléphone d'abord : gros boutons, rien qui exige le survol. Tailles pour un écran de 720 de haut, puis `Ui.autoScale`.
- Manette : flèche du bas pour ouvrir le menu, B pour fermer (pas encore essayé avec une vraie manette).

## Lumière (`default.project.json`)
Milieu de journée, ambiance claire. Les pastels blanchissent vite : ne pas monter `Brightness` au-dessus de 1,4.

## Personnages (`src/shared/Avatar.luau`)
Même corps carré R15 pour tous. Chacun garde cheveux, chapeau, visage, couleurs et vêtements classiques ; le reste est retiré. Les passants gardent aussi leur tête et tous leurs accessoires. Ils sont les amis du joueur, complétés par des inconnus (sans nom affiché) sous `Config.FewFriends` amis.
