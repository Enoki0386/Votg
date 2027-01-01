--!strict
export type RarityId = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

export type Rarity = {
	name: string,
	order: number,
	weight: number,
	color: Color3,
}

export type ItemDef = {
	name: string,
	zone: string,
	rarity: RarityId,
}

export type Zone = {
	name: string,
	center: Vector3, -- centre du sol de la zone
	size: Vector2, -- largeur (X), profondeur (Z)
	crateHits: number,
	maxCrates: number,
	respawnSeconds: number,
	lootCountWeights: { number }, -- poids pour 1, 2, 3... objets
}

-- Un objet possédé. L'étape 2 (nettoyage) fera passer clean à true.
export type OwnedItem = {
	id: string,
	clean: boolean,
}

export type Inventory = { [string]: OwnedItem }

export type PlayerSave = {
	version: number,
	coins: number,
	cratesOpened: number,
	nextItemUid: number,
	inventory: Inventory,
}

export type Destination = "Plot" | "Spawn"

return nil
