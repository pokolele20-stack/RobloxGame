-- Чем общая постромка держится за сани: все сани сбоку, крупно.
local Party, Path = mod("Party"), mod("Path")
Lighting.ClockTime = 14
env.view = Vector2.new(640, 400)
local floor = Instance.new("Part") floor.Size = Vector3.new(400, 1, 900) floor.Anchored = true floor.CFrame = CFrame.new(0, -0.5, Path.START_Z - 300) floor.Color = Color3.fromHex("DDEDFA") floor.Parent = WS
for _, id in { "sled_start", "sled_husky", "sled_moss", "sled_crystal", "sled_sun", "sled_candy", "sled_lava", "sled_shroom", "sled_comet", "sled_yeti", "sled_aurora", "sled_drakkar" } do
	local p = Party.new(Party.parse("storm_wolf:normal:3,storm_wolf:normal:3"), id)
	for f = 1, 40 do p:update(1 / 30, 100 + f * 3, 0, 0, 90, 0, "run") end
	Rig.flush()
	root.CFrame = CFrame.new(0, 200, 0)
	WS.CurrentCamera.FieldOfView = 34
	local nose = p.frame * CFrame.new(0, 2.5, -p.sled.size.Z / 2)
	WS.CurrentCamera.CFrame = CFrame.lookAt((nose * CFrame.new(20, 7, 3)).Position, nose.Position)
	shot("rope_" .. id, "3d")
	p:destroy()
end
return done()
