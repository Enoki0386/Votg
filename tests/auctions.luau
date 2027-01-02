-- Échanges entre joueurs, avec de faux joueurs : aucun objet ni aucune pièce ne doit être créé ou perdu.
-- Lancer avec : lune run tests/auctions.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local loadShared = require("../scripts/load-shared")

local clock, serverTime = 0, 1000
local roll = 0 -- prochain tirage de Random
local handlers, loaded, releasing = {}, {}, {}
local saves, plots, players = {}, {}, {}
local loop

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local Net = {
	get = function(name)
		return {
			FireClient = function() end,
			OnServerEvent = {
				Connect = function(_, callback)
					handlers[name] = callback
				end,
			},
		}
	end,
}
local PlayerData = {
	get = function(player)
		return saves[player]
	end,
	saveNow = function() end,
	onLoaded = function(callback)
		table.insert(loaded, callback)
	end,
	onReleasing = function(callback)
		table.insert(releasing, callback)
	end,
}
local Plots = {
	of = function(player)
		return plots[player]
	end,
	isAt = function()
		return true
	end,
}
local services = {
	Players = {
		GetPlayers = function()
			return players
		end,
		GetPlayerByUserId = function(_, id)
			return players[id]
		end,
		PlayerRemoving = { Connect = function() end },
	},
	ReplicatedStorage = {
		Shared = setmetatable({}, {
			__index = function(_, name)
				return name
			end,
		}),
	},
	Workspace = {
		GetServerTimeNow = function()
			return serverTime
		end,
	},
}

local tradeAllowed = {}
local Policy = {
	canTradePaid = function(player)
		return tradeAllowed[player] == true
	end,
}
local passes = {}
local Passes = {
	has = function(player)
		return passes[player] == true
	end,
}
local modules = { Passes = Passes, Net = Net, PlayerData = PlayerData, Plots = Plots, Policy = Policy }
local function load(name)
	if modules[name] then
		return modules[name]
	end
	if fs.isFile(`src/shared/{name}.luau`) then
		return loadShared(name)
	end
	local parent = setmetatable({}, {
		__index = function(_, child)
			return child
		end,
	})
	modules[name] = luau.load(fs.readFile(`src/server/Systems/{name}.luau`), {
		debugName = name,
		environment = {
			script = { Parent = parent },
			require = load,
			game = {
				GetService = function(_, service)
					return services[service]
				end,
			},
			Instance = {
				new = function()
					return {}
				end,
			},
			Enum = roblox.Enum,
			Random = {
				new = function()
					return {
						NextNumber = function()
							return roll
						end,
					}
				end,
			},
			os = {
				clock = function()
					return clock
				end,
				time = function()
					return serverTime
				end,
			},
			task = {
				spawn = function(callback)
					loop = coroutine.create(callback)
					coroutine.resume(loop)
				end,
				wait = coroutine.yield,
				defer = function(callback)
					callback()
				end,
			},
		},
	})()
	return modules[name]
end

local Auctions = load("Auctions")
local Inventory = load("Inventory")
load("Wallet").init()
Auctions.init()
Auctions.start()

local function newPlayer(id, coins)
	local player = { UserId = id, DisplayName = `P{id}`, attributes = {} }
	function player:SetAttribute(name, value)
		self.attributes[name] = value
	end
	players[id] = player
	plots[player] = {}
	saves[player] = {
		coins = coins,
		itemsSold = 0,
		nextItemUid = 1,
		inventory = {},
		discovered = {},
		pets = {},
		cratesOpened = 0,
	}
	return player
end

local function count(player)
	local total = 0
	for _ in saves[player].inventory do
		total += 1
	end
	return total
end

local function call(name, player, ...)
	clock += 1
	handlers[name](player, ...)
end

local function advance(seconds)
	serverTime += seconds
	assert(coroutine.resume(loop))
end

local function list(seller, kind, price)
	local data = saves[seller]
	local uid = tostring(data.nextItemUid)
	Inventory.give(seller, data, { { id = "radio", level = 1 } })
	local listing = { kind = kind, slot = 1, price = price }
	if kind == "auction" then
		Auctions.open(seller, uid, listing, "radio", Auctions.minutes(5))
	end
	data.inventory[uid].listing = listing
	return uid, listing
end

local a, b, c = newPlayer(1, 0), newPlayer(2, 100), newPlayer(3, 200)
local function total()
	return saves[a].coins + saves[b].coins + saves[c].coins
end

-- Prix fixe
local uid = list(a, "shelf", 60)
call("BuyItem", b, 1, uid, 59)
check(count(b) == 0 and saves[b].coins == 100, "achat à un autre prix que celui affiché")
call("BuyItem", a, 1, uid, 60)
check(count(a) == 1, "achat de son propre objet")
call("BuyItem", b, 1, uid, 60)
check(count(a) == 0 and count(b) == 1 and saves[a].coins == 60 and saves[b].coins == 40, "achat")
call("BuyItem", c, 1, uid, 60)
check(count(c) == 0 and saves[c].coins == 200, "objet vendu deux fois")
uid = list(a, "shelf", 60)
call("BuyItem", b, 1, uid, 60)
check(count(b) == 1 and count(a) == 1, "achat sans assez de pièces")
saves[a].inventory[uid] = nil

-- Objet venu d'un achat en Robux : échange seulement si Roblox l'autorise aux deux joueurs.
uid = list(a, "shelf", 10)
saves[a].inventory[uid].paid = true
saves[a].inventory[uid].effects = { wash = 0.123 }
call("BuyItem", b, 1, uid, 10)
tradeAllowed[b] = true
call("BuyItem", b, 1, uid, 10)
check(count(a) == 1 and saves[b].coins == 40, "objet payé en Robux échangé sans autorisation")
tradeAllowed[a] = true
call("BuyItem", b, 1, uid, 10)
check(count(a) == 0 and saves[b].coins == 30 and saves[a].coins == 70, "échange autorisé refusé")
local kept = false
for _, item in saves[b].inventory do
	kept = kept or (item.paid == true and item.effects.wash == 0.123)
end
check(kept, "origine ou effets de l'objet perdus pendant l'échange")
saves[a].coins, saves[b].coins = 60, 40
saves[b].inventory = { ["1"] = { id = "radio", level = 1 } }

-- Enchère : surenchère, pièces réservées puis rendues, prolongation, gagnant.
local listing
uid, listing = list(a, "auction", 30)
call("BidItem", b, 1, uid, 0 / 0)
call("BidItem", b, 1, uid, math.huge)
call("BidItem", b, 1, uid, 29)
check(listing.bidder == nil, "offre invalide acceptée")
call("BidItem", b, 1, uid, 30)
check(listing.bidder == "P2" and b.attributes.Coins == 10 and saves[b].coins == 40, "pièces réservées")
check(not Auctions.cancel(listing), "enchère retirée malgré une offre")
call("BidItem", b, 1, uid, 35)
check(listing.price == 30, "surenchère sur soi-même")
serverTime = listing.endsAt - 2
call("BidItem", c, 1, uid, 50)
check(b.attributes.Coins == 40 and c.attributes.Coins == 150, "réservation rendue au perdant")
check(listing.endsAt == serverTime + 15, "prolongation de fin d'enchère")
advance(14)
check(count(c) == 0, "enchère finie trop tôt")
advance(2)
check(count(a) == 0 and count(c) == 1 and saves[c].coins == 150 and saves[a].coins == 110, "gagnant servi")
check(c.attributes.Coins == 150, "réservation du gagnant rendue")
check(total() == 300, "pièces créées ou perdues")

-- Sans offre : retour dans le sac.
uid, listing = list(a, "auction", 30)
advance(299)
check(saves[a].inventory[uid].listing ~= nil, "enchère finie avant la durée choisie")
advance(2)
check(saves[a].inventory[uid].listing == nil and count(a) == 1, "objet invendu rendu")
saves[a].inventory[uid] = nil

-- Le meilleur enchérisseur part : l'offre précédente reprend.
uid, listing = list(a, "auction", 30)
call("BidItem", b, 1, uid, 30)
call("BidItem", c, 1, uid, 60)
for _, callback in releasing do
	callback(c)
end
check(
	listing.bidder == "P2" and listing.price == 30 and b.attributes.Coins == 10,
	"offre précédente reprise"
)

-- Le vendeur part avec une offre : l'enchère se conclut tout de suite.
for _, callback in releasing do
	callback(a)
end
check(
	count(a) == 0 and b.attributes.Coins == 10 and saves[b].coins == 10,
	"vente conclue au départ du vendeur"
)
check(total() == 300, "pièces créées ou perdues au départ du vendeur")

-- Sans offre : l'objet passe sur une étagère, au prix moyen, et se vendra même hors ligne.
uid, listing = list(a, "auction", 1)
for _, callback in releasing do
	callback(a)
end
local moved = saves[a].inventory[uid].listing
check(
	moved.kind == "shelf" and moved.price == loadShared("Pricing").value("radio", 1),
	"passage en étagère"
)
check(moved.sellAt >= serverTime and moved.endsAt == nil, "heure de vente hors ligne")
advance(4000)
check(count(a) == 1 and total() == 300, "enchère encore active après le départ")
check(Auctions.minutes(30) == 30 and Auctions.minutes(999) == 15 and Auctions.minutes("x") == 15, "durées")

-- Au retour : vendu pendant l'absence, une seule fois.
local before = saves[a].coins
load("Market").init()
loaded[#loaded](a, saves[a])
check(count(a) == 0 and saves[a].coins == before + moved.price, "vente hors ligne")
loaded[#loaded](a, saves[a])
check(saves[a].coins == before + moved.price, "vente hors ligne payée deux fois")

-- Une enchère occupe un pilier, une vente à prix fixe une étagère : les places ne se mélangent pas.
local freeSlot = load("Inventory").freeSlot
local mixed = {
	inventory = {
		a = { id = "radio", level = 0, listing = { kind = "shelf", slot = 1, price = 5 } },
		b = { id = "radio", level = 0, listing = { kind = "auction", slot = 1, price = 5 } },
		c = { id = "radio", level = 0, listing = { kind = "auction", slot = 2, price = 5 } },
	},
}
check(freeSlot(mixed, "shelf") == 2 and freeSlot(mixed, "auction") == 3, "places séparées")
mixed.inventory.d = { id = "radio", level = 0, listing = { kind = "auction", slot = 3, price = 5 } }
mixed.inventory.e = { id = "radio", level = 0, listing = { kind = "auction", slot = 4, price = 5 } }
check(freeSlot(mixed, "auction") == nil, "4 enchères au plus")

-- Objets équipés : 4 au plus, pas d'objet en vente.
load("Equipment").init()
local data = saves[c]
data.inventory = { z = { id = "radio", level = 0, listing = { kind = "shelf", slot = 1, price = 5 } } }
for index = 1, 5 do
	data.inventory[`i{index}`] = { id = "radio", level = 0 }
	call("EquipItem", c, `i{index}`, true)
end
check(data.inventory.i1.equipped == 1 and data.inventory.i4.equipped == 4, "4 objets équipés")
check(data.inventory.i5.equipped == nil, "pas de cinquième")
call("EquipItem", c, "i2", false)
call("EquipItem", c, "z", true)
check(
	data.inventory.i2.equipped == nil and data.inventory.z.equipped == nil,
	"retiré ; objet en vente refusé"
)
call("EquipItem", c, "i5", true)
check(data.inventory.i5.equipped == 2, "place libérée réutilisée")

-- Pets : œuf payé et tiré par le serveur, doublon remboursé en partie, 3 pets au plus derrière le joueur.
local near = 0
c.Character = {
	GetPivot = function()
		return { Position = roblox.Vector3.new(near, 0, 0) }
	end,
}
load("PetShop").init({
	WaitForChild = function()
		return { Position = roblox.Vector3.zero }
	end,
})
data.inventory, data.pets, data.coins = {}, {}, 1499
call("HatchEgg", c, 1)
check(next(data.pets) == nil and data.coins == 1499, "œuf ouvert sans assez de pièces")
data.coins, near = 10000, 500
call("HatchEgg", c, 1)
check(next(data.pets) == nil and data.coins == 10000, "œuf ouvert de loin")
near, roll = 5, 0
call("EquipPet", c, "cat", true)
check(next(data.pets) == nil, "pet non possédé équipé")
call("HatchEgg", c, 1)
check(data.pets.cat == true and data.coins == 8500, "premier pet")
call("HatchEgg", c, 1)
check(data.coins == 7300, "doublon remboursé en partie")
roll = 0.31
call("HatchEgg", c, 1)
check(c.attributes.Damage == 11 and c.attributes.Pets == "cat+,puppy+", "bonus de dégâts du pet")
roll = 0.61
call("HatchEgg", c, 1)
roll = 1 -- NextNumber() peut renvoyer 1 : le dernier pet, sans erreur
call("HatchEgg", c, 1)
check(data.pets.raccoon == true and data.pets.dragon == false, "pas de quatrième pet équipé")
call("EquipPet", c, "dragon", true)
check(data.pets.dragon == false, "quatrième pet refusé")
call("EquipPet", c, "puppy", false)
call("EquipPet", c, "dragon", true)
check(data.pets.dragon == true and c.attributes.Damage == 15, "pet échangé, dégâts recalculés")
call("EquipPet", c, "dragon", "oui")
check(data.pets.dragon == true, "valeur invalide acceptée")

-- Trois œufs : seulement avec le game pass, au triple du prix.
data.coins, roll = 4500, 0
call("HatchEgg", c, 3)
call("HatchEgg", c, 2)
call("HatchEgg", c, "3")
check(data.coins == 4500, "trois œufs sans le game pass")
passes[c] = true
call("HatchEgg", c, 3)
check(data.coins == 900, "trois doublons : 4 500 payés, 900 rendus")

print("Échanges OK")
