--!strict
-- Неподвижная модель питомца или яйца для окон.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Rig = require(script.Parent.Rig)
local Ui = require(script.Parent.Ui)

local PetIcon = {}

function PetIcon.pet(parent: Instance, species: string, mutation: string, pos: UDim2, size: UDim2, shadow: boolean?): (ViewportFrame, any)
	local pet = PetData.pets[species]
	local rig = Rig.new(pet.model, 6, pet.colors, mutation, pet.id)
	rig:set("Head", 0.05, -0.12, 0)
	rig:set("LegFL", 0.12)
	rig:set("LegBR", -0.1)
	rig:place(CFrame.identity)
	Rig.flush()
	local view = Ui.model(parent, rig, pos, size)
	if shadow then
		for _, part in rig.model:GetChildren() do
			(part :: BasePart).Color = Color3.fromHex("2A2450")
		end
	end
	return view, rig
end

function PetIcon.egg(parent: Instance, id: string, pos: UDim2, size: UDim2): (ViewportFrame, any)
	local egg = Eggs.eggs[id]
	local rig = Rig.new("egg", 5, { Main = egg.shell, Accent = egg.spot })
	rig:place(CFrame.identity)
	Rig.flush()
	return Ui.model(parent, rig, pos, size), rig
end

return PetIcon
