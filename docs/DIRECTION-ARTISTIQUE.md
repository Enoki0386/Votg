# Direction artistique de VOTG : « ville jouet »

À lire avant d'ajouter quoi que ce soit de visible. Tout nouvel écran, objet ou zone suit ces règles.

**L'idée.** Une petite ville de jouets en plastique, énergique comme les grands simulateurs Roblox (Pet Simulator 99 sert de référence d'énergie, rien n'en est copié). L'emblème est celui des prêteurs sur gages : **trois boules dorées**.

## Couleurs (`src/shared/Style.luau`, jamais en dur ailleurs)
- Contours et textes sombres : `ink`, un violet très foncé. Pas de noir pur, pas de gris neutre.
- Or : récompenses, emblème, éléments importants. Vert : avancer, prendre. Rouge : fermer, danger.
- Chaque couleur a une version foncée, pour les tranches et les soubassements.
- Huit boutiques, huit couleurs (`Style.Shops`). Une zone = une couleur dominante : orange pour le garage.
- Raretés : `Config.Rarities`. La couleur de rareté remplit toute la carte d'un objet.

## Formes et matières (`src/shared/Toy.luau`)
- Formes épaisses, peu nombreuses, aux coins arrondis. Un objet se reconnaît à sa silhouette.
- `SmoothPlastic` partout, `Neon` seulement pour ce qui éclaire. Aucune texture réaliste.
- Grands sols en damier discret, chemins clairs avec liseré.
- Chaque objet du catalogue a son modèle dans `Toy.Items` (un test le vérifie). Le même modèle sert d'icône.
- Décor sans collision par défaut ; les petits détails ne projettent pas d'ombre.

## Interface (`src/client/Ui.luau`)
- Police unique : Fredoka One, blanche, gros contour `ink`.
- Tout bouton est une plaque en relief (`Ui.plate` + `Ui.clickable`) : contour, tranche sombre, reflet, s'enfonce au clic.
- Panneau : dégradé vif, titre en étiquette dorée penchée qui déborde, croix rouge dans l'angle.
- Icônes : modèles 3D (`Ui.icon`). Jamais d'emoji, jamais de rectangle semi-transparent nu.
- Les éléments apparaissent en « pop ». Les rayons sont réservés à Rare et plus.
- Tailles en pixels pour un écran de 720 de haut, puis `Ui.autoScale`. À vérifier sur téléphone.

## Lumière (`default.project.json`)
Milieu de journée, ombres douces, ambiance légèrement violette. Ne pas monter la saturation ni le bloom : les couleurs viennent de la palette.
