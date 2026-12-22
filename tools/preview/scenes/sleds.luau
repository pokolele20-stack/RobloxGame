-- Все сани с упряжкой и ездоком: камера заезда (сзади сверху) и вид сбоку.
local Party, Path = mod("Party"), mod("Path")
Lighting.ClockTime = 14
env.view = Vector2.new(1200, 620)
local floor = Instance.new("Part") floor.Size = Vector3.new(400, 1, 900) floor.Anchored = true floor.CFrame = CFrame.new(0, -0.5, Path.START_Z - 300) floor.Color = Color3.fromHex("DDEDFA") floor.Parent = WS
for _, id in { "sled_start", "sled_husky", "sled_moss", "sled_crystal", "sled_sun", "sled_candy", "sled_lava", "sled_shroom", "sled_comet", "sled_yeti", "sled_aurora", "sled_drakkar" } do
	if not mod("Rig").exists(id) then continue end
	local p = Party.new(Party.parse("storm_wolf:normal:6,snow_markhor:normal:5,night_panther:normal:5"), id)
	for f = 1, 40 do p:update(1 / 30, 100 + f * 3, 0, 0, 90, 0, "run") end
	Rig.flush()
	root.CFrame = p:seatFrame() * CFrame.new(0, 1.6, 0)
	WS.CurrentCamera.FieldOfView = 72
	WS.CurrentCamera.CFrame = CFrame.lookAt(Path.frame(220 - 29, 0, 25).Position, Path.frame(250, 0, 1).Position)
	shot("s_" .. id, "3d")
	WS.CurrentCamera.FieldOfView = 40
	WS.CurrentCamera.CFrame = CFrame.lookAt(Path.frame(212, 26, 13).Position, Path.frame(221, 0, 4.5).Position)
	shot("t_" .. id, "3d")
	p:destroy()
end
return done()
