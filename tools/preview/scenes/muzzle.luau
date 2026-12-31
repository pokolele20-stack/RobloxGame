-- Морды всех зверей в ягодном соке (AskWood): по десять на кадр, рот приоткрыт. muzzle:all, muzzle:all_phone, muzzle:only_sand_moloch: один зверь крупно с двух сторон
local Animator, Party, Wood = mod("Animator"), mod("Party"), mod("AskWood")
env.view = Vector2.new(1900, 1000)
char:Destroy() for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
mod("TrackView").small = string.find("--ARG", "phone") ~= nil
local cam = WS.CurrentCamera
local list = {}
for _, id in PetData.order do if RS.Models:FindFirstChild(id) then if require(Client.Muzzle)[id] then table.insert(list, id) else print("нет морды", id) end end end
local one = string.match("--ARG", "only_([%l_]+)")
if one then list = { one, one } end
for page = 0, if one then 0 else 3 do
	local rigs = {}
	for k = 1, 10 do
		local id = list[page * 10 + k]
		if id then
			local own = require(Client.Muzzle)[id][1]
			local rig = Party.petRig(id, "normal", 7)
			local big = own.wide * rig.scale rig:destroy()
			rig = Party.petRig(id, "normal", math.clamp(7 * 2.1 / big, 3, 30))
			local col, row = (k - 1) % 5, math.floor((k - 1) / 5)
			-- Голова каждого в своей клетке одного размера.
			local at = CFrame.Angles(0, if k % 2 == 0 then 2.45 else -2.45, 0)
			rig.anim.munch = 0.35
			for _ = 1, 30 do rig.anim.munch = 0.35 Animator.step(rig, 1 / 60, at, "idle", 0) end
			local m = require(Client.Muzzle)[id][1]
			local mouth = rig:node(m.bone) * CFrame.new(Vector3.new(m.at[1], m.at[2], m.at[3]) * rig.scale)
			at = CFrame.new(Vector3.new((col - 2) * 7, 7 - row * 8, k % 2 * 14) - mouth.Position) * at
			for _ = 1, 20 do rig.anim.munch = 0.35 Animator.step(rig, 1 / 60, at, "idle", 0) end
			Wood.paint(rig)
			table.insert(rigs, rig)
		end
	end
	Wood.blots(1 / 60, { zone = 2 }, true)
	Rig.flush()
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 7, 62), Vector3.new(0, 4.5, 0)) cam.FieldOfView = 17
	if one then cam.CFrame = CFrame.lookAt(Vector3.new(-10.5, 8, 62), Vector3.new(-10.5, 7, 0)) cam.FieldOfView = 11 end
	shot("muzzle_" .. (one or page), "3d")
	Wood.wash()
	for _, r in rigs do r:destroy() end
end
return done()
