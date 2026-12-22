--!strict
-- Неподвижная модель питомца или яйца для окон.
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local Ui = require(script.Parent.Ui)

local PetIcon = {}

function PetIcon.pet(parent: Instance, species: string, mutation: string, pos: UDim2, size: UDim2, shadow: boolean?): (ViewportFrame, any)
	local rig = Rig.new(species, Rig.heightFor(species, 6), nil, mutation, species)
	-- Живая стойка, а не поза лепки.
	for _ = 1, 12 do
		Animator.step(rig, 1 / 20, CFrame.identity, "idle", 0)
	end
	Rig.flush()
	local view = Ui.model(parent, rig, pos, size)
	if shadow then
		for _, part in rig.model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = Color3.fromHex("2A2450")
				part.Material = Enum.Material.SmoothPlastic
				if part:IsA("MeshPart") then
					part.TextureID = ""
				end
			end
		end
	end
	return view, rig
end

-- Яйцо, сани или другой предмет.
function PetIcon.thing(parent: Instance, id: string, pos: UDim2, size: UDim2): (ViewportFrame, any)
	local rig = Rig.new(id)
	rig:place(CFrame.identity)
	Rig.flush()
	return Ui.model(parent, rig, pos, size), rig
end

-- Предмет из сумки или монеты. px — сторона квадрата.
function PetIcon.item(parent: Instance, id: string, pos: UDim2, px: number)
	if id == "coins" then
		Ui.icon(parent, "coin", pos, UDim2.fromOffset(px * 0.86, px * 0.86))
	else
		PetIcon.thing(parent, id, pos, UDim2.fromOffset(px, px))
	end
end

return PetIcon
