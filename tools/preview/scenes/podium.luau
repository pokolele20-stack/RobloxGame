-- Пьедестал в лагере: трое первых по всей игре (атрибут Podium), крупно и издали.
local Plots = require(Shared.Plots)
-- Человек, который стоит или бежит: в head.luau он сидит на санях.
local LIMBS = { { Vector3.new(2, 2, 1), CFrame.new(), 0, 0, "2F7BFF" }, { Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.65, 0), 0, 0, "FFD8A8" },
	{ Vector3.new(0.9, 2, 0.9), CFrame.new(-1.45, 0.9, 0), -1, 1, "FFD8A8" }, { Vector3.new(0.9, 2, 0.9), CFrame.new(1.45, 0.9, 0), 1, 1, "FFD8A8" },
	{ Vector3.new(0.95, 2, 0.95), CFrame.new(-0.5, -1, 0), 1, 1, "2B2B4A" }, { Vector3.new(0.95, 2, 0.95), CFrame.new(0.5, -1, 0), -1, 1, "2B2B4A" } }
for _, row in LIMBS do row[6] = limb("Fig", row[1], 0, 0, 0, Color3.fromHex(row[5])) end
for _, p in body do p.Transparency = 1 end
local swing = 0
local plain = shot
shot = function(name, what)
	if what ~= "gui" then drawSigns() else signs:ClearAllChildren() end
	for _, row in LIMBS do row[6].CFrame = root.CFrame * row[2] * CFrame.Angles(row[3] * swing, 0, 0) * CFrame.new(0, -row[4], 0) end
	-- "3d": без экранного интерфейса, но с вывесками.
	local hidden = {}
	if what == "3d" then for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g ~= signs and g.Enabled then g.Enabled = false table.insert(hidden, g) end end end
	plain(name, if what == "3d" then nil else what)
	for _, g in hidden do g.Enabled = true end
end
local function look(from, to) WS.CurrentCamera.CFrame = CFrame.lookAt(from, to) end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_jerboa:normal:0" })
World.zone(1)
State.set(state({ settings = { mill = true, g_done = true }, speed = 60, rate = 1, coins = 100, pets = pets, team = t, runs = 3, hatched = 1, index = {}, nests = {} }))
root.CFrame = State.campSpawn()
WS:SetAttribute("Podium", "101072|astral_leviathan:radiant:60:eternal|FirstPlayer\n97810|void_tarasque:rainbow:50:cosmic|SecondOne\n96604|crystal_dragon:gold:40|ThirdKid")
for _ = 1, 150 do frame(1 / 30, true) end
WS.CurrentCamera.FieldOfView = 60
look(Vector3.new(0, 13, 226), Vector3.new(0, 9, 262))
shot("podium_near", "3d")
look(Vector3.new(14, 12, 205), Vector3.new(0, 8, 262))
shot("podium_far", "3d")
return done()
