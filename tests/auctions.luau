-- Échanges entre joueurs, avec de faux joueurs : aucun objet ni aucune pièce ne doit être créé ou perdu.
-- Lancer avec : lune run tests/auctions.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local loadShared = require("../scripts/load-shared")

local clock, serverTime = 0, 1000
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

local modules = { Net = Net, PlayerData = PlayerData, Plots = Plots }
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
			os = {
				clock = function()
					return clock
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
	saves[player] = { coins = coins, itemsSold = 0, nextItemUid = 1, inventory = {}, discovered = {} }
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
		Auctions.open(seller, uid, listing, "radio")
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
advance(121)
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

-- Le vendeur part : objet gardé, pièces rendues, plus rien à acheter.
for _, callback in releasing do
	callback(a)
end
check(saves[a].inventory[uid].listing == nil and b.attributes.Coins == 40, "départ du vendeur")
advance(200)
check(count(a) == 1 and total() == 300, "enchère encore active après le départ")

-- Objets équipés : un par pilier, échange sur un pilier occupé, pas d'objet en vente.
load("Equipment").init()
local data = saves[c]
data.inventory = {
	x = { id = "radio", level = 0 },
	y = { id = "toaster", level = 0 },
	z = { id = "radio", level = 0, listing = { kind = "shelf", slot = 1, price = 5 } },
}
call("EquipItem", c, "x", true)
check(data.inventory.x.equipped == 1, "premier pilier libre")
call("EquipItem", c, "y", true)
check(data.inventory.y.equipped == 2, "pilier suivant")
call("EquipItem", c, "y", true, 1)
check(data.inventory.y.equipped == 1 and data.inventory.x.equipped == nil, "échange sur le pilier")
for _, bad in { 0, 5, 1.5, 0 / 0 } do
	call("EquipItem", c, "x", true, bad)
end
call("EquipItem", c, "z", true)
check(
	data.inventory.x.equipped == nil and data.inventory.z.equipped == nil,
	"pilier invalide ou objet en vente"
)
call("EquipItem", c, "y", false)
check(data.inventory.y.equipped == nil, "objet retiré")

print("Échanges OK")
