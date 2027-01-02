--!strict
-- Briques d'interface. Toute l'interface du jeu passe par ici : voir docs/DIRECTION-ARTISTIQUE.md.
-- Les tailles en pixels sont pensées pour un écran de 720 de haut ; autoScale() adapte le reste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local Glyph = require(script.Parent.Glyph)

local C = Style.Color
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LIP = 7 -- épaisseur du relief sous un bouton

export type Plate = { base: Frame, face: Frame }
-- Nom d'une icône de Glyph, ou pièces d'un modèle 3D.
export type Picture = string | { Toy.Piece }

local Ui = {}

Ui.Pop = POP
Ui.WellColor = C.well -- fond creusé d'un panneau

function Ui.corner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Ui.outline(parent: GuiObject, thickness: number, color: Color3?)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or C.ink
	stroke.Thickness = thickness
	stroke.Parent = parent
end

function Ui.gradient(parent: GuiObject, top: Color3, bottom: Color3)
	parent.BackgroundColor3 = C.white
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = 90
	gradient.Parent = parent
end

function Ui.frame(parent: Instance, name: string, size: UDim2, color: Color3?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.BorderSizePixel = 0
	if color then
		frame.BackgroundColor3 = color
	else
		frame.BackgroundTransparency = 1
	end
	frame.Parent = parent
	return frame
end

-- Adapte un élément en pixels à la taille de l'écran (téléphone, PC, ultra-large).
function Ui.autoScale(target: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	local function refresh()
		local camera = Workspace.CurrentCamera
		if camera then
			local view = camera.ViewportSize
			scale.Scale = math.clamp(math.min(view.Y / 720, view.X / 1100), 0.6, 1.7)
		end
	end
	local camera = Workspace.CurrentCamera
	if camera then
		local connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
		target.Destroying:Once(function()
			connection:Disconnect()
		end)
	end
	refresh()
	scale.Parent = target
	return scale
end

-- Texte blanc à gros contour foncé : la signature typographique du jeu.
function Ui.text(parent: Instance, text: string, size: number, color: Color3?, stroke: number?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Style.Font
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color or C.white
	label.TextWrapped = true
	label.Parent = parent
	local outline = Instance.new("UIStroke")
	outline.Color = C.ink
	outline.Thickness = stroke or 3
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Parent = label
	return label
end

-- Plaque en relief : contour foncé, tranche sombre en bas, fin liseré clair en haut.
function Ui.plate(
	parent: Instance,
	name: string,
	size: UDim2,
	light: Color3,
	dark: Color3,
	radius: number
): Plate
	local base = Ui.frame(parent, name, size, dark)
	Ui.corner(base, radius)
	Ui.outline(base, 4)
	local face = Ui.frame(base, "Face", UDim2.new(1, 0, 1, -LIP), light)
	Ui.corner(face, radius)
	local shine = Ui.frame(face, "Shine", UDim2.new(1, -2 * math.max(radius, 10), 0, 4), C.white)
	shine.AnchorPoint = Vector2.new(0.5, 0)
	shine.Position = UDim2.new(0.5, 0, 0, 4)
	shine.BackgroundTransparency = 0.5
	Ui.corner(shine, 2)
	return { base = base, face = face }
end

-- Rend une plaque cliquable : elle grossit au survol et s'enfonce quand on appuie.
-- steady : plaque qui porte une icône 3D. La grossir obligerait à redessiner l'icône à chaque image, et la
-- souris saccade : son contour s'illumine à la place.
function Ui.clickable(plate: Plate, onActivated: () -> (), steady: boolean?)
	local scale = Instance.new("UIScale")
	scale.Parent = plate.base
	local button = Instance.new("TextButton")
	button.Name = "Hit"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 20
	button.Parent = plate.base

	local function pressed(down: boolean)
		TweenService
			:Create(plate.face, PRESS, { Position = UDim2.fromOffset(0, if down then LIP - 2 else 0) })
			:Play()
	end
	local rim = plate.base:FindFirstChildOfClass("UIStroke")
	local function grow(value: number)
		if steady then
			if rim then
				rim.Color = if value > 1 then C.goldLight else C.ink
			end
			return
		end
		TweenService:Create(scale, POP, { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		grow(1.07)
	end)
	button.MouseLeave:Connect(function()
		grow(1)
		pressed(false)
	end)
	button.MouseButton1Down:Connect(function()
		pressed(true)
	end)
	button.MouseButton1Up:Connect(function()
		pressed(false)
	end)
	button.Activated:Connect(function()
		onActivated()
	end)
end

-- Gros bouton rond : icône qui déborde, nom écrit dessous. Renvoie l'étiquette, pour un compteur.
function Ui.round(
	parent: Instance,
	name: string,
	diameter: number,
	colors: { Color3 },
	icon: Picture,
	onActivated: () -> ()
): (Frame, TextLabel)
	local holder = Ui.frame(parent, name, UDim2.fromOffset(diameter, diameter))
	local plate =
		Ui.plate(holder, "Plate", UDim2.fromScale(1, 1), colors[1], colors[2], math.ceil(diameter / 2))
	local view = Ui.picture(plate.face, icon, diameter * if typeof(icon) == "string" then 0.66 else 0.96)
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromScale(0.5, 0.44)
	view.ZIndex = 2
	local label = Ui.text(holder, name, 19, C.white, 3.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 1, 0)
	label.Size = UDim2.new(1, 40, 0, 24)
	label.TextWrapped = false
	label.ZIndex = 3
	Ui.clickable(plate, onActivated)
	return holder, label
end

-- Pastille de couleur avec un mot : rareté, état...
function Ui.pill(parent: Instance, width: number): (Frame, (text: string, color: Color3) -> ())
	local pill = Ui.frame(parent, "Pill", UDim2.fromOffset(width, 28), C.stone)
	Ui.corner(pill, 14)
	local label = Ui.text(pill, "", 18, C.white, 2)
	return pill, function(text, color)
		label.Text = text
		pill.BackgroundColor3 = color
	end
end

export type Button = {
	base: Frame,
	set: (text: string, enabled: boolean) -> (),
	recolor: (colors: { Color3 }) -> (),
}

-- Bouton à texte. Désactivé, il devient gris et ne répond plus.
function Ui.button(
	parent: Instance,
	text: string,
	size: UDim2,
	colors: { Color3 },
	textSize: number,
	onActivated: () -> ()
): Button
	local plate = Ui.plate(parent, text, size, colors[1], colors[2], 16)
	local label = Ui.text(plate.face, text, textSize, C.white, 3)
	label.ZIndex = 2
	local active = true
	local current = colors
	local function paint()
		plate.face.BackgroundColor3 = if active then current[1] else C.stone
		plate.base.BackgroundColor3 = if active then current[2] else C.stoneDark
	end
	Ui.clickable(plate, function()
		if active then
			onActivated()
		end
	end)
	return {
		base = plate.base,
		set = function(newText, enabled)
			label.Text = newText
			active = enabled
			paint()
		end,
		recolor = function(newColors)
			current = newColors
			paint()
		end,
	}
end

-- Liste défilante en grille, dans un fond creusé.
function Ui.grid(parent: Instance, cell: Vector2): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(8, 8)
	scroll.Size = UDim2.new(1, -16, 1, -16)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 12
	scroll.ScrollBarImageColor3 = C.blueDark
	scroll.Selectable = false -- à la manette, on va droit aux cartes
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = parent
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	grid.CellPadding = UDim2.fromOffset(10, 14)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = scroll
	return scroll
end

-- Bandeau en bas d'une carte (« Equipped », « For sale »...). nil le retire.
function Ui.ribbon(card: Instance, text: string?)
	local old = card:FindFirstChild("Ribbon")
	if old then
		old:Destroy()
	end
	if not text then
		return
	end
	local ribbon = Ui.frame(card, "Ribbon", UDim2.new(1, 8, 0, 22), C.ink)
	ribbon.Position = UDim2.fromOffset(-4, 26)
	ribbon.ZIndex = 6
	Ui.corner(ribbon, 8)
	Ui.text(ribbon, text, 15, C.goldLight, 1)
end

function Ui.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Icône 3D d'un modèle jouet, cadrée automatiquement. Renvoie aussi de quoi tourner autour (en radians).
-- zoom grossit l'objet par la caméra : bien moins coûteux que de changer la taille de l'icône à chaque image.
function Ui.icon(
	parent: Instance,
	pieces: { Toy.Piece },
	size: UDim2
): (ViewportFrame, (angle: number, zoom: number?) -> ())
	local view = Instance.new("ViewportFrame")
	view.Name = "Icon"
	view.Size = size
	view.BackgroundTransparency = 1
	-- Couleurs presque à plat : pas d'ombre sur les icônes.
	view.Ambient = Color3.fromRGB(240, 240, 244)
	view.LightColor = Color3.fromRGB(24, 24, 20)
	view.LightDirection = Vector3.new(0.5, -1, 0.9)

	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, piece in pieces do
		-- Boîte englobante de la pièce tournée.
		local right, up, look = piece.cframe.RightVector, piece.cframe.UpVector, piece.cframe.LookVector
		local half = Vector3.new(
			math.abs(right.X) * piece.size.X + math.abs(up.X) * piece.size.Y + math.abs(look.X) * piece.size.Z,
			math.abs(right.Y) * piece.size.X + math.abs(up.Y) * piece.size.Y + math.abs(look.Y) * piece.size.Z,
			math.abs(right.Z) * piece.size.X + math.abs(up.Z) * piece.size.Y + math.abs(look.Z) * piece.size.Z
		) / 2
		low = low:Min(piece.cframe.Position - half)
		high = high:Max(piece.cframe.Position + half)
	end
	Toy.build(view, pieces, CFrame.new(), 1, false, true)

	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	local center = (low + high) / 2
	local radius = math.max(high.Y - low.Y, high.X - low.X) / 2 * 1.16
	local distance = radius / math.tan(math.rad(10)) + (high.Z - low.Z) / 2
	local function orbit(angle: number, zoom: number?)
		local offset = CFrame.Angles(0, angle, 0)
			* (Vector3.new(0.22, 0.14, -1).Unit * (distance / (zoom or 1)))
		camera.CFrame = CFrame.lookAt(center + offset, center)
	end
	orbit(0)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view, orbit
end

-- Icône plate (nom) ou modèle 3D (pièces), dans un carré de size pixels.
function Ui.picture(parent: Instance, icon: Picture, size: number): GuiObject
	if typeof(icon) == "string" then
		return Glyph.new(parent, icon, UDim2.fromOffset(size, size))
	end
	return (Ui.icon(parent, icon, UDim2.fromOffset(size, size)))
end

-- Rayons qui tournent derrière une récompense.
function Ui.rays(parent: Instance, color: Color3, size: number): Frame
	local holder = Ui.frame(parent, "Rays", UDim2.fromOffset(size, size))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.ZIndex = 0
	local fadeOut = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	for index = 0, 7 do
		local ray = Ui.frame(holder, "Ray", UDim2.new(0, size / 11, 1, 0), color)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Rotation = index * 22.5
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = fadeOut
		gradient.Rotation = 90
		gradient.Parent = ray
	end
	-- Pas de tween sur chaque rayon : seul le support tourne, et les enfants suivent.
	TweenService:Create(holder, TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), {
		Rotation = 360,
	}):Play()
	return holder
end

-- Apparition « pop » : à appeler sur un UIScale.
function Ui.pop(scale: UIScale, target: number)
	scale.Scale = target * 0.4
	TweenService:Create(scale, POP, { Scale = target }):Play()
end

function Ui.screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	-- Sans cela, un panneau peut recouvrir son propre contenu.
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

return Ui
