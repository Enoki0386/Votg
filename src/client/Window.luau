--!strict
-- Fenêtre du jeu : panneau dégradé, titre penché, croix, fond creusé. Une seule ouverte à la fois.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local ItemInfo = require(script.Parent.ItemInfo)
local Ui = require(script.Parent.Ui)

local C = Style.Color

export type Window = {
	panel: Frame,
	well: Frame,
	setTitle: (text: string) -> (),
	isOpen: () -> boolean,
	toggle: () -> (),
	open: () -> (),
	close: () -> (),
}

local opened: Window? = nil

local Window = {}

function Window.new(
	gui: ScreenGui,
	title: string,
	icon: { Toy.Piece },
	size: Vector2,
	onOpen: (() -> ())?,
	onClose: (() -> ())?
): Window
	local holder = Ui.frame(gui, title, UDim2.fromOffset(size.X, size.Y))
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Visible = false
	holder.ZIndex = 5
	Ui.autoScale(holder)
	-- L'animation d'ouverture a son propre support, pour ne pas gêner l'adaptation à l'écran.
	local content = Ui.frame(holder, "Content", UDim2.fromScale(1, 1))
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = content

	local panel = Ui.frame(content, "Panel", UDim2.fromScale(1, 1))
	panel.BackgroundTransparency = 0
	panel.Active = true
	Ui.gradient(panel, C.blueLight, C.blueDark)
	Ui.corner(panel, 28)
	Ui.outline(panel, 6)
	local well = Ui.frame(panel, "Well", UDim2.new(1, -36, 1, -84), Ui.WellColor)
	well.Position = UDim2.fromOffset(18, 62)
	Ui.corner(well, 20)
	Ui.outline(well, 4)

	local plate = Ui.plate(content, "Title", UDim2.fromOffset(250, 70), C.gold, C.goldDark, 20)
	plate.base.Position = UDim2.fromOffset(44, -24)
	plate.base.Rotation = -3
	plate.base.ZIndex = 3
	local titleText = Ui.text(plate.face, title, 38, C.white, 4)
	titleText.Position = UDim2.fromOffset(58, 0)
	titleText.Size = UDim2.new(1, -66, 1, 0)
	titleText.ZIndex = 2
	local view = Ui.icon(plate.base, icon, UDim2.fromOffset(100, 100))
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.new(0, 18, 0.5, -6)
	view.ZIndex = 4

	local window: Window
	window = {
		panel = panel,
		well = well,
		setTitle = function(text)
			titleText.Text = text
		end,
		isOpen = function()
			return holder.Visible
		end,
		open = function()
			if opened and opened ~= window then
				opened.close()
			end
			opened = window
			holder.Visible = true
			if onOpen then
				onOpen()
			end
			Ui.pop(scale, 1)
		end,
		toggle = function()
			if holder.Visible then
				window.close()
			else
				window.open()
			end
		end,
		close = function()
			if not holder.Visible then
				return
			end
			holder.Visible = false
			if opened == window then
				opened = nil
			end
			ItemInfo.hide()
			if onClose then
				onClose()
			end
		end,
	}

	local close = Ui.plate(content, "Close", UDim2.fromOffset(60, 62), C.red, C.redDark, 18)
	close.base.AnchorPoint = Vector2.new(0.5, 0.5)
	close.base.Position = UDim2.new(1, -14, 0, 14)
	close.base.ZIndex = 4
	Ui.text(close.face, "X", 38, C.white, 4).ZIndex = 2
	Ui.clickable(close, window.close)
	return window
end

-- Ferme la fenêtre ouverte, s'il y en a une.
function Window.closeCurrent()
	if opened then
		opened.close()
	end
end

return Window
