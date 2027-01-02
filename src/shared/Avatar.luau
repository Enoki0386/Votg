--!strict
-- Le même corps carré pour tout le monde : joueurs et passants. Chacun garde ses cheveux, son chapeau,
-- son visage, ses couleurs, sa chemise et son pantalon classiques.
-- Les passants (full) gardent en plus leur tête, tous leurs accessoires et leurs vêtements à volume :
-- ils ne jouent pas, rien ne peut les gêner.
local Style = require(script.Parent.Style)

local C = Style.Color
local SHIRTS = { C.blue, C.pink, C.green, C.orange, C.purple, C.teal }

local Avatar = {}

function Avatar.simplify(description: HumanoidDescription, seed: number, full: boolean?)
	description.Torso = 0
	description.LeftArm = 0
	description.RightArm = 0
	description.LeftLeg = 0
	description.RightLeg = 0
	description.HeightScale = 1
	description.WidthScale = 1
	description.DepthScale = 1
	description.HeadScale = 1
	description.BodyTypeScale = 0
	description.ProportionScale = 0
	if not full then
		description.Head = 0
		-- Ailes, capes, ceintures et vêtements à volume : c'est eux qui rendent un avatar encombrant.
		description.BackAccessory = ""
		description.FrontAccessory = ""
		description.NeckAccessory = ""
		description.ShouldersAccessory = ""
		description.WaistAccessory = ""
		description:SetAccessories({}, false)
	end
	local layered = #description:GetAccessories(false) > 0
	description.ClimbAnimation = 0
	description.FallAnimation = 0
	description.IdleAnimation = 0
	description.JumpAnimation = 0
	description.RunAnimation = 0
	description.SwimAnimation = 0
	description.WalkAnimation = 0
	-- Sans vêtement classique, le corps prend des couleurs du jeu.
	if description.Shirt == 0 and not layered then
		description.TorsoColor = SHIRTS[seed % #SHIRTS + 1]
	end
	if description.Pants == 0 and not layered then
		description.LeftLegColor = C.dark
		description.RightLegColor = C.dark
	end
end

return Avatar
