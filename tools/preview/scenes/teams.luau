-- Упряжки сбоку и сверху: не налезают ли звери друг на друга.
local Party, Path = mod("Party"), mod("Path")
Lighting.ClockTime = 14
env.view = Vector2.new(1600, 620)
local floor = Instance.new("Part") floor.Size = Vector3.new(400, 1, 900) floor.Anchored = true floor.CFrame = CFrame.new(0, -0.5, Path.START_Z - 300) floor.Color = Color3.fromHex("DDEDFA") floor.Parent = WS
for i, text in {
	"frost_mammoth:normal:9,moss_shoebill:normal:5,moss_shoebill:ice:4",
	"frost_narwhal:normal:8,snow_markhor:normal:5,frost_jerboa:gold:4,leaf_pangolin:normal:3,moss_shoebill:normal:2",
	"storm_wolf:normal:12,sun_lion:normal:10,frost_mammoth:normal:9,spirit_stag:gold:9,night_panther:normal:8,toxic_hydra:normal:7",
	"inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17",
	"void_tarasque:normal:20,yeti_king:normal:18,celestial_qilin:normal:15,candy_kraken:normal:12,phoenix:normal:12,crystal_dragon:normal:10",
} do
	local p = Party.new(Party.parse(text), ({ "sled_husky", "sled_start", "sled_husky", "sled_husky", "sled_husky" })[i])
	for f = 1, 50 do p:update(1 / 30, 100 + f * 3, 0, 0, 90, 0, "run") end
	Rig.flush()
	local mid = Path.frame(250 + p.length / 2 - 4, 0, 0).Position
	WS.CurrentCamera.FieldOfView = 40
	WS.CurrentCamera.CFrame = CFrame.lookAt(mid + Vector3.new(p.length * 0.72 + 14, p.length * 0.3 + 8, 0), mid + Vector3.new(0, 3, 0))
	shot("team" .. i, "3d")
	WS.CurrentCamera.CFrame = CFrame.lookAt(mid + Vector3.new(1, p.length * 0.85 + 14, 0), mid)
	shot("teamtop" .. i, "3d")
	-- Как в заезде: сзади и сверху.
	local seat = Path.frame(250, 0, 0).Position
	WS.CurrentCamera.FieldOfView = 70
	WS.CurrentCamera.CFrame = CFrame.lookAt(seat + Vector3.new(0, 26, 24), seat + Vector3.new(0, 0, -16))
	shot("teamback" .. i, "3d")
	p:destroy()
end
return done()
