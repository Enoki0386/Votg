--!strict
-- Fenêtre du jeu : panneau crème bordé de bleu, gros titre qui déborde, croix ronde. Une seule ouverte à la fois.
-- Manette : la première case est sélectionnée à l'ouverture, B ferme.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Shared.Style)
local Toy = require(ReplicatedStorage.Shared.Toy)
local ItemInfo = require(script.Parent.ItemInfo)
local Ui = require(script.Parent.Ui)

local C = Style.Color
local CLOSE_ACTION = "VotgCloseWindow"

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
local listeners: { (open: boolean) -> () } = {}

local function notify()
	for _, listener in listeners do
		listener(opened ~= nil)
	end
end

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

	local rim = Ui.frame(content, "Rim", UDim2.new(1, 20, 1, 22), C.blue)
	rim.Position = UDim2.fromOffset(-10, -6)
	Ui.corner(rim, 32)
	Ui.outline(rim, 5)
	local panel = Ui.frame(content, "Panel", UDim2.fromScale(1, 1), C.panel)
	panel.Active = true
	Ui.corner(panel, 24)
	Ui.outline(panel, 4)
	local well = Ui.frame(panel, "Well", UDim2.new(1, -36, 1, -84), Ui.WellColor)
	well.Position = UDim2.fromOffset(18, 62)
	Ui.corner(well, 20)

	local titleText = Ui.text(content, title, 60, C.white, 5)
	titleText.Name = "Title"
	titleText.Position = UDim2.fromOffset(64, -28)
	titleText.Size = UDim2.fromOffset(248, 74)
	titleText.Rotation = -2
	titleText.ZIndex = 3
	titleText.TextXAlignment = Enum.TextXAlignment.Left
	titleText.TextWrapped = true
	titleText.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 60
	limit.Parent = titleText
	local view = Ui.icon(content, icon, UDim2.fromOffset(98, 98))
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.fromOffset(14, 8)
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
			notify()
			ContextActionService:BindAction(CLOSE_ACTION, function(_, state)
				if state == Enum.UserInputState.Begin then
					window.close()
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.KeyCode.ButtonB)
			if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
				GuiService:Select(well)
			end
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
				ContextActionService:UnbindAction(CLOSE_ACTION)
				GuiService.SelectedObject = nil
				notify()
			end
			ItemInfo.hide()
			if onClose then
				onClose()
			end
		end,
	}

	local close = Ui.plate(content, "Close", UDim2.fromOffset(66, 66), C.red, C.redDark, 33)
	close.base.AnchorPoint = Vector2.new(0.5, 0.5)
	close.base.Position = UDim2.new(1, -14, 0, 14)
	close.base.ZIndex = 4
	Ui.text(close.face, "X", 38, C.white, 4).ZIndex = 2
	Ui.clickable(close, window.close)
	return window
end

function Window.isAnyOpen(): boolean
	return opened ~= nil
end

-- Prévient quand une fenêtre s'ouvre ou se ferme : le reste de l'écran lui laisse la place.
function Window.onToggled(listener: (open: boolean) -> ())
	table.insert(listeners, listener)
end

-- Ferme la fenêtre ouverte, s'il y en a une.
function Window.closeCurrent()
	if opened then
		opened.close()
	end
end

return Window
