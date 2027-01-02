# Direction artistique de VOTG : low-poly pastel

À lire avant d'ajouter quoi que ce soit de visible. Tout nouvel écran, objet ou île suit ces règles. Remplace « ville jouet » (2027-01-02, choix du propriétaire).

**L'idée.** Des îles en papier plié : grandes facettes plates, couleurs pastel, lumière douce. Référence d'énergie et d'interface : Pet Simulator 99 (rien n'en est copié). Emblème : les **trois boules dorées** des prêteurs sur gages. Vif mais épuré, pas bling-bling.

## Couleurs (`src/shared/Style.luau`, jamais en dur ailleurs)
- Contours et textes sombres : `ink`, bleu nuit. Pas de noir pur.
- Chaque couleur a une version foncée, pour les tranches et les soubassements.
- Huit boutiques, huit couleurs (`Style.Shops`). Raretés : `Config.Rarities`.
- Or : emblème et récompenses seulement. Vert : avancer. Rouge : fermer, danger.

## Formes (`src/shared/Toy.luau`)
- Tout est à facettes. `cyl()` et `ball()` sont taillés par `facet()` à la construction : 3 ou 4 blocs par cylindre, 9 par boule, 15 par boule aplatie. Un détail de moins de 1,25 stud reste simple.
- Penser téléphone : préférer `box`, `wedge`, `pyramid` ; surveiller le total affiché par `scripts/build-map.luau` (environ 11 000 pièces).
- `SmoothPlastic` partout, `Neon` seulement pour ce qui éclaire. Aucune texture, aucun asset importé.
- Rien ne flotte, rien ne traverse le sol. Décor sans collision par défaut.

## Thèmes
- Style général commun, plus un thème par île. L'auction house de chaque île suit le thème de l'île.
- Île 1, « garage abandonné » : hangar ou chantier. Tôle ondulée, poutres d'acier apparentes, bois de palette, bandes de danger, cônes, bidons, pneus.

## Interface (`Ui.luau`, `Window.luau`)
- Police unique : Fredoka One. Blanche à gros contour sur une couleur, `ink` sans contour sur fond crème.
- Fenêtre : panneau crème, bord bleu, gros titre penché qui déborde, icône 3D, croix ronde rouge.
- Écran de jeu : barre ronde en bas (sac au centre), déplacements à gauche, compteurs à droite, effets en bas à gauche. Barre et guide se cachent quand une fenêtre est ouverte.
- Boutons en relief (`Ui.plate`, `Ui.round`) qui s'enfoncent. Icônes : modèles 3D, jamais d'emoji.
- Téléphone d'abord : gros boutons, rien qui exige le survol. Tailles pour un écran de 720 de haut, puis `Ui.autoScale`.
- Manette : flèche du bas pour la barre, B pour fermer (pas encore essayé avec une vraie manette).

## Lumière (`default.project.json`)
Milieu de journée, ambiance claire. Les pastels blanchissent vite : ne pas monter `Brightness` au-dessus de 1,4.
