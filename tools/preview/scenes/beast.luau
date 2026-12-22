-- Звери со скелетом: строка на зверя, столбцы это фазы бега и настроения. BEASTS подставляется из списка ниже.
local Animator, Party = mod("Animator"), mod("Party")
env.view = Vector2.new(1500, 900)
char:Destroy() for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local cam = WS.CurrentCamera
local list = {}
for _, id in PetData.order do if RS.Models:FindFirstChild(PetData.pets[id].model) and RS.Models[PetData.pets[id].model]:GetAttribute("Skin") then table.insert(list, id) end end
for _, id in list do
	local rigs = {}
	local function put(k, row, mood, steps, mut)
		local rig = Party.petRig(id, mut or "normal", 7)
		local at = CFrame.new((k - 3) * 14, 0, (row - 1.5) * 16) * CFrame.Angles(0, if row == 1 then 1.25 else 2.3, 0)
		Animator.step(rig, 1 / 30, at, mood, 70)
		rig.anim.phase, rig.anim.seed, rig.anim.mode = 0, 1, 1
		for _ = 1, steps do Animator.step(rig, 1 / 60, at, mood, 0) end
		table.insert(rigs, rig)
	end
	for k = 1, 5 do put(k, 1, "run", 60 + k * 15) end
	put(1, 2, "idle", 40) put(2, 2, "joy", 70, "gold") put(3, 2, "air", 40, "ice") put(4, 2, "panic", 50, "rainbow") put(5, 2, "trip", 50)
	Rig.flush()
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 26, 62), Vector3.new(0, 1, 2)) cam.FieldOfView = 45
	shot("beast_" .. id, "3d")
	for _, r in rigs do r:destroy() end
end
return done()
