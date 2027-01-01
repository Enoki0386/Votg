--!strict
-- Affichage des ProximityPrompts au style du jeu : touche en relief et action. Cliquable et tactile.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Shared.Style)
local Ui = require(script.Parent.Parent.Ui)

local C = Style.Color

local Prompts = {}

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("Button", ""))
	end
	local text = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if text ~= "" then text else prompt.KeyboardKeyCode.Name
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType, parent: Instance)
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local keyWidth = if touch then 64 else 46
	local gui = Instance.new("BillboardGui")
	gui.Name = "Prompt"
	gui.Adornee = prompt.Parent :: any
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromOffset(320, 110)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local row = Ui.frame(gui, "Row", UDim2.fromOffset(keyWidth + 26 + #prompt.ActionText * 17, 52))
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	local target = Ui.autoScale(row)
	Ui.pop(target, target.Scale)

	local key = Ui.plate(row, "Key", UDim2.fromOffset(keyWidth, 50), C.white, C.stoneDark, 13)
	local letter = Ui.text(key.face, keyText(prompt, inputType), if touch then 22 else 28, C.ink, 0)
	letter.ZIndex = 2
	local action = Ui.text(row, prompt.ActionText, 30, C.white, 4)
	action.Position = UDim2.fromOffset(keyWidth + 10, 0)
	action.Size = UDim2.new(1, -keyWidth - 10, 1, -4)
	action.TextXAlignment = Enum.TextXAlignment.Left

	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 20
	button.Parent = row
	button.MouseButton1Down:Connect(function()
		key.face.Position = UDim2.fromOffset(0, 5)
		prompt:InputHoldBegin()
	end)
	button.MouseButton1Up:Connect(function()
		key.face.Position = UDim2.new()
		prompt:InputHoldEnd()
	end)

	local began = prompt.PromptButtonHoldBegan:Connect(function()
		key.face.Position = UDim2.fromOffset(0, 5)
	end)
	local triggered = prompt.Triggered:Connect(function()
		key.face.Position = UDim2.fromOffset(0, 5)
		task.delay(0.08, function()
			key.face.Position = UDim2.new()
		end)
	end)
	gui.Parent = parent
	prompt.PromptHidden:Once(function()
		began:Disconnect()
		triggered:Disconnect()
		gui:Destroy()
	end)
end

function Prompts.start()
	local holder = Ui.screen("VotgPrompts", 0)
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			show(prompt, inputType, holder)
		end
	end)
end

return Prompts
