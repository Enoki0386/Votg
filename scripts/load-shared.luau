-- Charge les modules de src/shared sous Lune, en imitant script.Parent et require de Roblox.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local cache = {}
local function load(name)
	if cache[name] == nil then
		local parent = setmetatable({}, {
			__index = function(_, child)
				return child
			end,
		})
		local chunk = luau.load(fs.readFile(`src/shared/{name}.luau`), {
			debugName = name,
			environment = {
				script = { Parent = parent },
				require = load,
				Vector2 = roblox.Vector2,
				Vector3 = roblox.Vector3,
				Color3 = roblox.Color3,
				CFrame = roblox.CFrame,
				Instance = roblox.Instance,
				Enum = roblox.Enum,
			},
		})
		cache[name] = { chunk() }
	end
	return cache[name][1]
end

return load
