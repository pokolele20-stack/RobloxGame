-- Большой Бо в лагере: виден ли с точек появления, что с ним рядом, приветствие по шагам. campbo:phone то же на экране телефона 844×390, campbo:full все площадки заняты, campbo:ru по-русски.
local Plots = require(Shared.Plots)
local arg = "--ARG"
if arg == "ru" then mod("L10n").ru = true Ui.russian() end
if arg == "phone" then env.view = Vector2.new(844, 390) end
local LIMBS = { { Vector3.new(2, 2, 1), CFrame.new(), "2F7BFF" }, { Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.65, 0), "FFD8A8" }, { Vector3.new(0.9, 2, 0.9), CFrame.new(-1.45, 0, 0), "FFD8A8" },
	{ Vector3.new(0.9, 2, 0.9), CFrame.new(1.45, 0, 0), "FFD8A8" }, { Vector3.new(0.95, 2, 0.95), CFrame.new(-0.5, -2, 0), "2B2B4A" }, { Vector3.new(0.95, 2, 0.95), CFrame.new(0.5, -2, 0), "2B2B4A" } }
for _, row in LIMBS do row[4] = limb("Fig", row[1], 0, 0, 0, Color3.fromHex(row[3])) end
for _, p in body do p.Transparency = 1 end
local plain = shot
shot = function(name, what)
	drawSigns()
	for _, row in LIMBS do row[4].CFrame = root.CFrame * row[2] end
	local hidden = {}
	if what == "3d" then for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g ~= signs and g.Enabled then g.Enabled = false table.insert(hidden, g) end end end
	plain(name)
	for _, g in hidden do g.Enabled = true end
end
Hud.init() Windows.init() Camp.build() World.zone(1)
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
State.set(state({ speed = 8.4e5, rate = 5200, pets = pets, team = t, best = 5230, runs = 30, hatched = 40, settings = { mill = true } }))
local cam = WS.CurrentCamera
if arg == "full" then
	for i = 2, 8 do table.insert(env.players, person("P" .. i, { Plot = i, Team = "void_tarasque:normal:25,crystal_dragon:normal:25,celestial_qilin:normal:25", Nests = "", NestSlots = 3, Tread = 3, Sled = "sled_husky", Rebirths = 0, Speed = 100, Coins = 0, Rate = 1, Best = 0 }, nil)) end
end
local function stand(at, to, n) -- камера игры: в 15 studs за спиной
	root.CFrame = CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z))
	cam.FieldOfView = 70
	for _ = 1, n do cam.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, 6, 15)).Position, (root.CFrame * CFrame.new(0, 3, 0)).Position) frame(1 / 30, true) end
end
local GATE = Vector3.new(0, 3, -128)
for _, i in { 1, 2, 5, 7, 8 } do
	stand((Plots.frame(i) * CFrame.new(0, 3.4, -48)).Position, GATE, 24)
	shot("cb_plot" .. i, if i == 1 then nil else "3d")
end
stand(Vector3.new(0, 3.6, 180), GATE, 24) shot("cb_plaza", "3d")
if arg ~= "full" then
	-- Подошёл: смотрит, машет, подпись над доской.
	stand(Vector3.new(-40, 3, -105), Vector3.new(-86, 3, -156), 10) shot("cb_near1", nil)
	for i = 2, 5 do for _ = 1, 24 do frame(1 / 30, true) end shot("cb_near" .. i, if i == 3 then nil else "3d") end
	stand(Vector3.new(-74, 3, -140), Vector3.new(-86, 3, -156), 60) shot("cb_feet", "3d")
	stand(Vector3.new(-96, 3, -136), Vector3.new(-40, 3, -60), 60) shot("cb_away", "3d")
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 34, -40), Vector3.new(0, 10, -170)) for _ = 1, 30 do frame(1 / 30, true) end shot("cb_both", "3d")
	cam.CFrame = CFrame.lookAt(Vector3.new(-20, 14, -196), Vector3.new(-86, 20, -156)) for _ = 1, 10 do frame(1 / 30, true) end shot("cb_road", "3d")
	-- Идёт фильм: его и таблички быть не должно, после фильма он на месте.
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 34, -40), Vector3.new(0, 10, -170))
	Camp.film = true for _ = 1, 3 do frame(1 / 30, true) end shot("cb_film", "3d")
	Camp.film = false for _ = 1, 10 do frame(1 / 30, true) end shot("cb_after", "3d")
end
return done()
