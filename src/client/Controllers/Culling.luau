--!strict
-- Retire de l'écran le petit décor lointain (plantes, cailloux, aménagement des boutiques), rangé par blocs
-- dans Map.Culled. Le serveur garde tout ; chaque joueur ne dessine que ce qui est près de lui.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SHOW = 130
local HIDE = 155 -- plus loin que SHOW : un bloc ne clignote pas quand on reste à la limite
local PER_FRAME = 2 -- blocs déplacés par image, pour ne jamais saccader
local PERIOD = 0.25

type Cell = { model: Instance, center: Vector3, visible: boolean }

local Culling = {}

function Culling.start()
	local folder = Workspace:WaitForChild("Map"):WaitForChild("Culled")
	local cells: { Cell } = {}
	for _, model in folder:GetChildren() do
		local center = model:GetAttribute("Center")
		if typeof(center) == "Vector3" then
			table.insert(cells, { model = model, center = center, visible = true })
		end
	end

	local queue: { Cell } = {}
	local elapsed = PERIOD
	RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed >= PERIOD and #queue == 0 then
			elapsed = 0
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local eye = camera.CFrame.Position
			for _, cell in cells do
				local offset = cell.center - eye
				local distance = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
				if (cell.visible and distance > HIDE) or (not cell.visible and distance < SHOW) then
					table.insert(queue, cell)
				end
			end
		end
		for _ = 1, math.min(PER_FRAME, #queue) do
			local cell = table.remove(queue) :: Cell
			cell.visible = not cell.visible
			cell.model.Parent = if cell.visible then folder else nil
		end
	end)
end

return Culling
