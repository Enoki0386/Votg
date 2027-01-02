--!strict
export type RarityId = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic"

export type EffectId = "power" | "charm" | "treasure" | "luck" | "wash"

-- Bonus par effet : 0,15 = +15 %.
export type Effects = { [EffectId]: number }

export type Effect = { name: string, text: string, scale: number }

export type PetDef = {
	id: string,
	name: string,
	rarity: RarityId,
	chance: number, -- part des œufs qui donnent ce pet : 0,01 = 1 %
	flies: boolean?,
	boosts: { [EffectId]: number }, -- 0,15 = +15 %
}

export type PassId = "tripleHatch" | "autoHatch"

export type Pass = { id: number, name: string, text: string }

export type BenchGrade = { rarity: RarityId, cost: number }

export type Rarity = {
	name: string,
	order: number,
	weight: number,
	color: Color3,
	sellTimeScale: number, -- les objets rares mettent plus longtemps à trouver preneur
}

export type ItemDef = {
	name: string,
	zone: string,
	rarity: RarityId,
	value: number, -- valeur de base, en pièces (objet tel que trouvé)
	effect: EffectId, -- ancien effet fixe : sert à reprendre les sauvegardes d'avant la version 5
}

export type Zone = {
	name: string,
	center: Vector3, -- centre du sol de la zone
	size: Vector2, -- largeur (X), profondeur (Z)
	maxCrates: number,
	respawnSeconds: number,
	potScale: number, -- puissance des effets des objets de cette île : plus loin, plus fort
}

export type CrateKind = {
	name: string,
	weight: number,
	max: number,
	health: number,
	height: number, -- en studs, pour placer la barre de vie
	shared: boolean?,
	lootCountWeights: { number }, -- poids pour 1, 2, 3... objets
	rarityWeights: { [RarityId]: number },
}

export type Lot = {
	name: string,
	price: number?, -- en pièces du jeu
	products: { number }?, -- ou en Robux : un produit développeur par quantité de Config.LotAmounts
	featured: string, -- objet vedette, toujours possible dans ce lot
	rarityWeights: { [RarityId]: number },
}

-- Une étape d'affinage. Son rang dans Config.Refinements est le niveau qu'elle donne à l'objet.
export type Refinement = {
	id: string,
	action: string, -- verbe du bouton
	result: string, -- état obtenu
	bonus: number, -- part de la valeur de base ajoutée au prix
	cost: number, -- part de la valeur de base à payer
	unlock: number, -- prix pour débloquer l'étape, une fois pour toutes
}

-- "shelf" : prix fixe, acheté par les PNJ ou par un joueur de passage. "auction" : enchère entre joueurs.
-- La première occupe une étagère, la seconde un pilier.
export type ListingKind = "shelf" | "auction"

export type Listing = {
	kind: ListingKind,
	slot: number,
	price: number, -- enchère : prix de départ, puis meilleure offre
	sellAt: number?, -- shelf : heure de vente (os.time) ; nil si trop cher pour partir
	endsAt: number?, -- auction : fin (Workspace:GetServerTimeNow)
	bidder: string?, -- auction : nom du meilleur enchérisseur
}

-- Un objet possédé. Un objet en vente reste ici, marqué par listing : il n'existe qu'à un seul endroit.
export type OwnedItem = {
	id: string,
	level: number, -- 0 = sale, puis une étape d'affinage par niveau
	listing: Listing?,
	effects: Effects?, -- tirés au hasard à l'obtention (0,1 = +10 %) ; nil : simple aperçu, pas encore tiré
	paid: boolean?, -- vient d'un achat en Robux : échange entre joueurs soumis à PolicyService
	equipped: number?, -- numéro de l'emplacement occupé, de 1 à Config.EquipSlots
}

export type Verdict = "steal" | "fair" | "pricey" | "absurd"

-- Client PNJ : il entre pour acheter, ou laisse seulement un avis.
export type Visit = {
	plot: string,
	uid: string,
	slot: number,
	itemId: string,
	level: number,
	price: number,
	text: string,
	verdict: Verdict,
	buys: boolean,
}

export type Inventory = { [string]: OwnedItem }

export type Settings = {
	pets: boolean,
	guide: boolean,
	shadows: boolean,
}

export type ContainerTier = {
	name: string,
	weight: number,
	startPrice: number,
	minItems: number,
	maxItems: number,
	rarityWeights: { [RarityId]: number },
}

export type PlayerSave = {
	version: number,
	coins: number,
	cratesOpened: number,
	itemsSold: number,
	itemsRefined: number,
	freeWashes: number, -- lavages offerts restants
	nextItemUid: number,
	inventory: Inventory,
	discovered: { [string]: boolean }, -- objets déjà obtenus au moins une fois
	unlockedSteps: number, -- étapes d'affinage débloquées
	benchGrade: number, -- grade de l'établi (Config.BenchGrades)
	likes: number, -- « likes » reçus par la boutique
	pets: { [string]: boolean }, -- pets possédés ; true : il suit le joueur
	receipts: { string }, -- derniers achats en Robux déjà livrés
	settings: Settings,
}

return nil
