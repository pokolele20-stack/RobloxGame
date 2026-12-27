-- Крылья в разных положениях: подбор складки и объятия.
local Animator, Party, Puppet = mod("Animator"), mod("Party"), mod("Puppet")
env.view = Vector2.new(1800, 900)
char:Destroy() for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local floor = Instance.new("Part") floor.Size = Vector3.new(400, 2, 400) floor.CFrame = CFrame.new(0, -1, 0) floor.Anchored = true floor.Color = Color3.fromHex("DCE8F2") floor.Parent = WS
local id = "moss_shoebill"
local P = { -- L1, L2, L3 (наклон вперёд, поворот, крен) для левого; правое зеркально
	{ { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } },
	{ { 0, 1.1, 0.2 }, { 0, 0.4, 0 }, { 0, 0.2, 0 } },
	{ { 0, 0.8, 0.5 }, { 0, 0.9, 0.2 }, { 0, 0.5, 0.2 } },
	{ { 0, -0.2, -0.5 }, { 0, 0, -0.3 }, { 0, 0, -0.2 } },
	{ { 0, -0.9, -0.1 }, { 0, -0.5, 0 }, { 0, -0.6, 0 } },
	{ { 0, -0.7, 0.2 }, { 0, -0.9, 0.2 }, { 0, -0.9, 0.2 } },
	{ { 0, 1.1, 0.5 }, { 0, 0.3, 0.4 }, { 0, 0.2, 0.3 } },
	{ { 0.5, -0.3, -0.7 }, { 0, -0.2, -0.3 }, { 0, -0.2, -0.3 } },
}
for i, p in P do
	local rig = Party.petRig(id, "normal", Party.reach({ s = id, m = "normal", level = 10 } :: any, 6, 0.55))
	local at = CFrame.new(((i - 1) % 4 - 1.5) * 11, 0, if i > 4 then 12 else 0) * CFrame.Angles(0, 0.5, 0)
	local d = Puppet.new(rig, {}, {})
	Puppet.start(d, at * CFrame.new(0, 4.01 * rig.scale, 0.75 * rig.scale), 1 / 30)
	Puppet.put(d, "Chest", CFrame.identity)
	for k, r in p do
		Puppet.put(d, "WingL" .. k, CFrame.fromEulerAnglesYXZ(r[1], r[2], r[3]))
		Puppet.put(d, "WingR" .. k, CFrame.fromEulerAnglesYXZ(r[1], -r[2], -r[3]))
	end
	Puppet.finish(d, 1 / 30)
end
Rig.flush()
local cam = WS.CurrentCamera
cam.CFrame = CFrame.lookAt(Vector3.new(0, 16, -32), Vector3.new(0, 2, 4)) cam.FieldOfView = 50
shot("wingpose", "3d")
return done()
