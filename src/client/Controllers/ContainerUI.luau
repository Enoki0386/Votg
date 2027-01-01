--!strict
-- Conteneur de l'auction house : indice, offre en cours et boutons pour enchérir.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Pricing = require(ReplicatedStorage.Shared.Pricing)
local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Inventory = require(script.Parent.Parent.Inventory)
local ShopPrompts = require(script.Parent.Parent.ShopPrompts)
local Ui = require(script.Parent.Parent.Ui)
local Window = require(script.Parent.Parent.Window)

local C = Style.Color
local BIG_BID = 1.5

local ContainerUI = {}

function ContainerUI.start(gui: ScreenGui)
	local anchor: BasePart? = nil
	local shownHint: string? = nil
	local window = Window.new(gui, "Container", Toy.gavel(), Vector2.new(680, 390))

	local hintBox = Ui.frame(window.well, "Hint", UDim2.fromOffset(190, 190), C.blueDark)
	hintBox.Position = UDim2.fromOffset(18, 18)
	Ui.corner(hintBox, 20)
	Ui.outline(hintBox, 4)
	local hintText = Ui.text(window.well, "One of the items inside", 17, C.blueLight, 2.5)
	hintText.Position = UDim2.fromOffset(18, 214)
	hintText.Size = UDim2.fromOffset(190, 40)

	local function line(y: number, size: number, color: Color3): TextLabel
		local label = Ui.text(window.well, "", size, color, 3)
		label.Position = UDim2.fromOffset(230, y)
		label.Size = UDim2.new(1, -246, 0, size + 8)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end
	local name = line(14, 28, C.white)
	local content = line(50, 20, C.blueLight)
	local price = line(84, 26, C.goldLight)
	local bidder = line(118, 20, C.white)
	local clock = line(146, 24, C.white)

	local function attribute(key: string): any
		return anchor and anchor:GetAttribute(key)
	end
	local function minimum(): number
		return Pricing.nextBid(attribute("Price") or 0, attribute("Bidder") ~= nil, Config.ContainerMinRaise)
	end
	local function send(amount: number)
		local index = attribute("Index")
		if index then
			Net.get("BidContainer"):FireServer(index, amount)
		end
	end
	local bidButton = Ui.button(
		window.well,
		"",
		UDim2.fromOffset(196, 62),
		{ C.green, C.greenDark },
		22,
		function()
			send(minimum())
		end
	)
	bidButton.base.Position = UDim2.fromOffset(230, 196)
	local bigButton = Ui.button(
		window.well,
		"",
		UDim2.fromOffset(196, 62),
		{ C.orange, C.orangeDark },
		22,
		function()
			send(math.ceil(minimum() * BIG_BID))
		end
	)
	bigButton.base.Position = UDim2.fromOffset(436, 196)

	local function render()
		local tier = Config.ContainerTiers[attribute("Tier") or 1]
		local hint = attribute("Hint")
		if hint and hint ~= shownHint then
			shownHint = hint
			Ui.clear(hintBox)
			local icon = Ui.icon(hintBox, Toy.item(hint, 1), UDim2.fromScale(1, 1))
			icon.ImageColor3 = Color3.new(0, 0, 0)
		end
		name.Text = tier.name
		content.Text = `{attribute("Count") or 0} mystery items`
		local phase = attribute("Phase")
		local now = Workspace:GetServerTimeNow()
		local leader = attribute("Bidder")
		price.Text = `{if leader then "Best bid" else "Starts at"}: {Format.coins(attribute("Price") or 0)}`
		bidder.Text = if leader then `by {leader}` else "No bids yet"
		local target = if phase == "live" then attribute("EndsAt") else attribute("StartsAt")
		local left = math.max(0, math.ceil((target or 0) - now))
		local time = string.format("%d:%02d", left // 60, left % 60)
		local mine = attribute("BidderId") == Players.LocalPlayer.UserId
		if phase == "live" then
			clock.Text = `Ends in {time}`
		elseif phase == "opening" then
			clock.Text = if leader then "SOLD!" else "Closed"
		else
			clock.Text = `Bidding starts in {time}`
		end
		local low, high = minimum(), math.ceil(minimum() * BIG_BID)
		local open = phase == "live" and left > 0 and not mine
		bidButton.set(
			if mine then "You lead!" else `Bid {Format.number(low)}`,
			open and Inventory.coins() >= low
		)
		bigButton.set(`Bid {Format.number(high)}`, open and Inventory.coins() >= high)
	end

	local house = Workspace:WaitForChild("Map"):WaitForChild("AuctionHouse")
	for index = 1, Config.ContainerCount do
		local container = house:WaitForChild(`Container{index}`)
		local target = container:WaitForChild("Anchor") :: BasePart
		-- L'invite flotte devant les portes, à portée depuis le bas de la scène.
		local handle = Instance.new("Attachment")
		handle.Position = Vector3.new(0, 4, -8.5)
		handle.Parent = target
		local prompt = ShopPrompts.add(handle, "Look", function()
			anchor = target
			window.open()
			render()
		end)
		prompt.MaxActivationDistance = 13
		prompt.Enabled = true
	end
	ShopPrompts.closeWhenFar(window, function()
		return anchor
	end, 34)
	task.spawn(function()
		while true do
			task.wait(0.2)
			if window.isOpen() then
				-- Vendu : on laisse voir les portes s'ouvrir.
				if attribute("Phase") == "opening" then
					window.close()
				else
					render()
				end
			end
		end
	end)
end

return ContainerUI
