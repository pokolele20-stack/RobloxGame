-- camp:1 снимает то же по-русски, кадры r_...
local ru = "--ARG" == "1"
if ru then
	mod("L10n").ru = true mod("Ui").russian()
	local en = shot
	shot = function(name, what) if what ~= "3d" then en("r_" .. name, what) end end
end
local Plots = require(Shared.Plots)
-- Человек, который стоит или бежит: в head.luau он сидит на санях.
local LIMBS = { { Vector3.new(2, 2, 1), CFrame.new(), 0, 0, "2F7BFF" }, { Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.65, 0), 0, 0, "FFD8A8" },
	{ Vector3.new(0.9, 2, 0.9), CFrame.new(-1.45, 0.9, 0), -1, 1, "FFD8A8" }, { Vector3.new(0.9, 2, 0.9), CFrame.new(1.45, 0.9, 0), 1, 1, "FFD8A8" },
	{ Vector3.new(0.95, 2, 0.95), CFrame.new(-0.5, -1, 0), 1, 1, "2B2B4A" }, { Vector3.new(0.95, 2, 0.95), CFrame.new(0.5, -1, 0), -1, 1, "2B2B4A" } }
for _, row in LIMBS do row[6] = limb("Fig", row[1], 0, 0, 0, Color3.fromHex(row[5])) end
for _, p in body do p.Transparency = 1 end
local swing = 0
-- Щиты и доски в самом мире снимок не рисует: их копии ложатся поверх кадра туда, где они видны.
local signs = Instance.new("ScreenGui") signs.Name = "Signs" signs.DisplayOrder = 0 signs.Parent = gui
local function fit(o, w, h, k)
	for _, ch in o:GetChildren() do
		if ch:IsA("GuiObject") then
			local cw, chh = ch.Size.X.Scale * w + ch.Size.X.Offset, ch.Size.Y.Scale * h + ch.Size.Y.Offset
			if ch:IsA("TextLabel") and ch.TextScaled then ch.TextScaled = false ch.TextSize = math.max(1, math.min(chh * 0.8, cw / math.max(1, Ui.wide(ch.Text, 100)) * 100)) elseif ch:IsA("TextLabel") then ch.TextSize = math.max(1, ch.TextSize * k) end
			fit(ch, cw, chh, k)
		end
	end
end
local function drawSigns()
	signs:ClearAllChildren()
	local cam = WS.CurrentCamera
	local function to(at) local p = cam.CFrame:PointToObjectSpace(at) local f = env.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -p.Z return env.view.X / 2 + p.X * f, env.view.Y / 2 - p.Y * f, f, p.Z < -1 end
	for _, g in WS.Live:GetDescendants() do
		local x, y, w, h, k = 0, 0, 0, 0, 1
		if g:IsA("BillboardGui") and g.Enabled then
			local cx, cy, f, ahead = to(g.Parent.Position + g.StudsOffsetWorldSpace)
			if not ahead or f < 3 then continue end
			w, h = g.Size.X.Scale * f, g.Size.Y.Scale * f x, y = cx - w / 2, cy - h / 2
		elseif g:IsA("SurfaceGui") and (cam.CFrame.Position - g.Parent.Position):Dot(g.Parent.CFrame.LookVector) > 0 then
			local s = g.Parent.Size
			local ax, ay, f, ahead = to((g.Parent.CFrame * CFrame.new(s.X / 2, s.Y / 2, 0)).Position) local bx, by, _, ahead2 = to((g.Parent.CFrame * CFrame.new(-s.X / 2, -s.Y / 2, 0)).Position)
			if not ahead or not ahead2 or f < 3 then continue end
			x, y, w, h = math.min(ax, bx), math.min(ay, by), math.abs(ax - bx), math.abs(ay - by)
			k = w / (s.X * g.PixelsPerStud)
		else continue end
		local box = Instance.new("Frame") box.BackgroundTransparency = 1 box.Position = UDim2.fromOffset(x, y) box.Size = UDim2.fromOffset(w, h) box.Parent = signs
		for _, ch in g:GetChildren() do if ch:IsA("GuiObject") then ch:Clone().Parent = box end end
		fit(box, w, h, k)
	end
end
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
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600", "moss_shoebill:ice:300", "prism_mantis:normal:80", "frost_jerboa:rainbow:40", "leaf_pangolin:normal:40", "candy_baku:normal", "crystal_nautilus:normal", "frost_jerboa:normal", "frost_jerboa:normal", "frost_jerboa:normal", "candy_kraken:normal" })
local now = os.time()
World.zone(1)
-- Новичок сразу после первой погони: яйцо готово, стоит у своей площадки, камеру поставила сама игра.
local few, two = team({ "frost_jerboa:normal:0" })
local fresh = { speed = 60, rate = 1, coins = 100, pets = few, team = two, runs = 1, hatched = 0, index = { ["frost_jerboa:normal"] = true }, nests = { { egg = "egg_snow", at = now - 5 } } }
State.set(state(fresh))
root.CFrame = State.campSpawn()
WS.CurrentCamera.FieldOfView = 70
for _ = 1, 40 do frame(1 / 30, true) end
shot("new_egg")
few, two = team({ "snow_markhor:normal:30", "frost_jerboa:normal:0" })
fresh.pets, fresh.team, fresh.hatched, fresh.nests, fresh.rate = few, two, 1, {}, 9
State.set(state(fresh))
for _ = 1, 20 do frame(1 / 30, true) end
shot("new_mill")
-- Встал на дорожку.
root.CFrame = Plots.mill(1) * CFrame.new(3, 3, 0)
for _ = 1, 20 do frame(1 / 30, true) end
me.attrs.Training, me.attrs.Rate = true, 18 swing = 0.8
frame(1 / 30, true) task.wait(0.3) frame(1 / 30, true)
look((root.CFrame * CFrame.new(5, 5, 14)).Position, (root.CFrame * CFrame.new(0, 0, -8)).Position)
shot("mill_run")
look((root.CFrame * CFrame.new(20, 7, -10)).Position, root.Position)
shot("mill_side", "3d")
-- Дорожка освоена: дальше ворота.
fresh.settings = { mill = true }
State.set(state(fresh)) swing = 0
frame(1 / 30, false) me.attrs.Training = false
root.CFrame = CFrame.new(-6, 3.4, 60) * CFrame.Angles(0, 0.1, 0)
for _ = 1, 10 do frame(1 / 30, true) end
look(Vector3.new(-6, 13, 80), Vector3.new(-3, 4, 20))
shot("new_gate")
local index = {} for _, p in pets do index[p.s .. ":" .. p.m] = true end
State.set(state({ settings = { mill = true }, speed = 8.4e5, rate = 5200, coins = 3.1e5, pets = pets, team = t, best = 5230, tread = 4, rebirths = 2, slots = 5, runs = 30, hatched = 40, coinMult = 1.6, index = index,
	up = { runners = 9, magnet = 3, nitro = 2 }, sleds = { sled_start = true, sled_husky = true, sled_moss = true, sled_crystal = true }, sled = "sled_crystal", pity = { 6, 21, 40 }, journey = { Step = 18, Have = 11 }, nests = { { egg = "egg_crystal", at = now - 5 }, { egg = "egg_desert", at = now + 240 }, { egg = "egg_candy", at = now + 1200 } },
	boosts = { speed = now + 600 }, items = { potion_speed = 2, potion_luck = 1, egg_pine = 3 },
	quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "dist20k", goal = 20000, have = 8300, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
me.attrs.Coins = 3.1e5
local other = person("Mia", { Plot = 2, Team = "inferno_dragon:normal:12,storm_wolf:normal:8,void_tarasque:normal:5", Sled = "sled_comet", Nests = "egg_lava@" .. (now + 90), NestSlots = 3, Tread = 6, Rebirths = 7, Best = 21000 })
table.insert(env.players, other)
root.CFrame = CFrame.new(-26, 3.6, 130) * CFrame.Angles(0, math.pi / 2, 0)
for _ = 1, 40 do frame(1 / 30, true) end
look(Vector3.new(-14, 12, 126), Vector3.new(-60, 4, 120))
shot("nests")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(30, 26, 158), Vector3.new(-50, 4, 108))
WS.CurrentCamera.FieldOfView = 70
shot("camp")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 34, 170), Vector3.new(0, 4, 20))
shot("camp2", "3d")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(6, 16, 186), Vector3.new(0, 10, 262))
shot("plaza", "3d")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-10, 12, -70), Vector3.new(-6, 12, -170))
shot("gate", "3d")
-- Пустоты: с 70 studs вверх и от каждой стены, камера на пределе отдаления.
for i, at in { { Vector3.new(-40, 60, 170), Vector3.new(-50, 0, 90) }, { Vector3.new(0, 72, 30), Vector3.new(0, 0, -170) }, { Vector3.new(20, 50, -80), Vector3.new(-150, 0, -240) }, { Vector3.new(-20, 50, -80), Vector3.new(170, 0, -260) },
	{ Vector3.new(-160, 50, -60), Vector3.new(-260, 0, 0) }, { Vector3.new(170, 50, 20), Vector3.new(250, 10, 130) }, { Vector3.new(-215, 55, -150), Vector3.new(-160, 0, -120) }, { Vector3.new(200, 60, -215), Vector3.new(150, 0, -165) },
	{ Vector3.new(0, 60, 180), Vector3.new(0, 0, 262) }, { Vector3.new(20, 30, -150), Vector3.new(20, 0, -230) } } do
	look(at[1], at[2]) shot("edge" .. i, "3d")
end
for _, w in { "pets", "nests", "garage", "trade", "tracks", "upgrades", "shop", "quests", "gifts", "index", "rebirth", "settings" } do Windows.open(w) shot("w_" .. w, "gui") Windows.close() end
answers["Daily.Status"] = { canClaim = true, rewardIndex = 3, nextStreak = 3 }
Windows.loadDaily() Windows.open("daily") shot("w_daily", "gui") Windows.close()
Hud.result({ coins = 12840, eggs = { "egg_candy", "egg_desert" }, lost = 3, distance = 5230, best = true, wild = { { s = "dune_secretary", m = "normal" } } }, { d = 5230 })
shot("w_result", "gui")
return done()
