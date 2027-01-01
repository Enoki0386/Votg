--!strict
export type RarityId = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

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
}

export type Zone = {
	name: string,
	center: Vector3, -- centre du sol de la zone
	size: Vector2, -- largeur (X), profondeur (Z)
	crateHealth: number,
	maxCrates: number,
	respawnSeconds: number,
	lootCountWeights: { number }, -- poids pour 1, 2, 3... objets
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

-- "shelf" : étagère, acheté par les PNJ. "pedestal" : pilier, prix fixe pour les joueurs.
-- "auction" : pilier, enchère entre joueurs.
export type ListingKind = "shelf" | "pedestal" | "auction"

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
	equipped: boolean?,
}

export type Verdict = "steal" | "fair" | "pricey" | "absurd"

-- Passage d'un client PNJ dans une boutique.
export type Visit = {
	plot: string,
	slot: number,
	itemId: string,
	level: number,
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
	nextItemUid: number,
	inventory: Inventory,
	discovered: { [string]: boolean }, -- objets déjà obtenus au moins une fois
	unlockedSteps: number, -- étapes d'affinage débloquées
	settings: Settings,
}

return nil
