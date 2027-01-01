--!strict
-- Petites briques d'interface partagées par les contrôleurs.
local Ui = {}

Ui.Colors = {
	panel = Color3.fromRGB(34, 32, 42),
	card = Color3.fromRGB(52, 49, 64),
	button = Color3.fromRGB(176, 60, 52),
	text = Color3.fromRGB(250, 246, 238),
	muted = Color3.fromRGB(186, 180, 196),
}

function Ui.corner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Ui.padding(parent: GuiObject, pixels: number)
	local padding = Instance.new("UIPadding")
	local value = UDim.new(0, pixels)
	padding.PaddingTop = value
	padding.PaddingBottom = value
	padding.PaddingLeft = value
	padding.PaddingRight = value
	padding.Parent = parent
end

function Ui.frame(parent: Instance, name: string, size: UDim2, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

function Ui.label(parent: Instance, text: string, textSize: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextWrapped = true
	label.Parent = parent
	return label
end

function Ui.button(parent: Instance, text: string, size: UDim2, onActivated: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Name = text
	button.Size = size
	button.BackgroundColor3 = Ui.Colors.button
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.Text = text
	button.TextSize = 16
	button.TextColor3 = Ui.Colors.text
	button.Parent = parent
	Ui.corner(button, 10)
	button.Activated:Connect(function()
		onActivated()
	end)
	return button
end

return Ui
