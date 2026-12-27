-- Следы и снег на телах: SCENE=trace strip.sh <скорость>[_long][_short][_shake][_hill][_start][_duo][_f24|_f60][_z<мир>][_t<упряжка>][_k<сани>][_storm|_gold|_moon|_aurora|_parade]. Поворот, прыжок, посадка.
-- Все камеры лежат в одной записи: tools/preview/cams.py выбирает нужную (game, feet, runner, body, beast, back, top).
local arg = string.split("--ARG", "_")
local function has(x) return table.find(arg, x) ~= nil end
for _, a in arg do FPS = tonumber(string.match(a, "^f(%d+)$")) or FPS end
local V3 = Vector3.new
local cam = WS.CurrentCamera
local GuardT = mod("Guard")
-- Зимняя шапка: у голого тела снегу лечь некуда.
-- Тело свежее, мимо sit(): у того шарниры без имён, и дублёр сидит истуканом.
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = skin, RightArm = skin, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	local one, h, at = Instance.new("Accessory"), Instance.new("Part"), Instance.new("Attachment")
	h.Name, h.Size, h.Color, h.CanCollide = "Handle", V3(1.7, 0.95, 1.7), Color3.fromHex("C0392B"), false
	at.Name, at.Position = "HatAttachment", V3(0, -0.35, 0)
	at.Parent, h.Parent = h, one
	local fur = Instance.new("Part")
	fur.Name, fur.Size, fur.Color, fur.CanCollide, fur.Massless = "Fur", V3(1.95, 0.45, 1.95), Color3.fromHex("FFF0D2"), false, true
	fur.CFrame = h.CFrame * CFrame.new(0, -0.35, 0) fur.Parent = h
	local w = Instance.new("Weld") w.Part0, w.Part1, w.C0, w.Parent = h, fur, CFrame.new(0, -0.35, 0), fur
	m.Humanoid:AddAccessory(one)
	return m
end
local home, crew, ride = 1, 1, 1
for _, a in arg do home, crew, ride = tonumber(string.match(a, "^z(%d+)$")) or home, tonumber(string.match(a, "^t(%d+)$")) or crew, tonumber(string.match(a, "^k(%d+)$")) or ride end
local CREW = { { "storm_wolf", "snow_markhor", "dune_secretary" }, { "sun_lion", "spirit_stag", "leaf_pangolin" }, { "frost_mammoth", "grove_tortoise", "night_panther" }, { "candy_baku", "prism_mantis", "lava_babirusa" }, { "sand_moloch", "shroom_armadillo", "magma_therizino" }, { "celestial_qilin", "frost_jerboa", "ember_tarsier" },
	{ "frost_narwhal", "crystal_nautilus", "candy_glaucus" }, { "crystal_dragon", "moon_moth", "candy_hippocampus" }, { "astral_leviathan", "toxic_angler", "star_anomalocaris" }, { "moss_shoebill", "nebula_quetzal", "phoenix" },
	{ "yeti_king", "crystal_dimetrodon", "dune_ammit" }, { "inferno_dragon", "toxic_hydra", "void_tarasque" }, { "candy_kraken", "storm_wolf", "snow_markhor" } }
local SLEDS = { "sled_start", "sled_husky", "sled_moss", "sled_crystal", "sled_sun", "sled_candy", "sled_lava", "sled_shroom", "sled_comet", "sled_yeti", "sled_aurora", "sled_drakkar" }
local SKY = if has("storm") then "blizzard" elseif has("gold") then "goldrain" elseif has("moon") then "fullmoon" elseif has("aurora") then "aurora" elseif has("parade") then "parade" else "clear"
local names = {} for i, id in CREW[crew] do names[i] = id .. ":normal:60" end
setup(names, SLEDS[ride], tonumber(arg[1]) or 60)
if home > 1 then local st = State.data.stats st.home = home end
if SKY ~= "clear" then World.weather(SKY) end
real.Parent = nil
real = human("1D74D8", "F5CD30", "8FC63D") real.Name = "Me" me.Character, me.UserId, root = real, 11, real.HumanoidRootPart
if has("duo") then
	local pal = person("Olaf", {}, human("E0489D", "FFD8A8", "3A2B5A")) pal.UserId = 22 pal.Character.Name = "Olaf"
	env.players = { me, pal } mod("PairView").init()
	for _, o in pal.Character:GetDescendants() do if o:IsA("BasePart") or o:IsA("Decal") then o:SetAttribute("hide", true) end end
	RunView.begin(false, 5, State.data.stats, nil, nil, home, nil, nil, nil, { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = SLEDS[ride] })
	mod("PairView").go(1)
	for _, o in pal.Character:GetDescendants() do if o:GetAttribute("hide") then o.Transparency = 1 end end
else RunView.begin(false, 5, State.data.stats, nil, nil, home) end
for _, o in real:GetDescendants() do if o:IsA("BasePart") or o:IsA("Decal") then o.Transparency = 1 end end -- запись не знает LocalTransparencyModifier у головы
World.weather(SKY)
local D0 = s.d -- начало мира
local lead = if has("rear") then 260 else 46
local function step(rec)
	if s.d > D0 + 5 then s.lead, s.ghost = math.max(s.lead, lead), 9 end
	frame(1 / FPS, false)
	if rec then snap() end
end
local party
-- _rear: след стареет так, как его видит друг на задке: вид игрока смотрит вперёд, и позади него угасание не считается.
if has("rear") then local T = mod("Trace") local old = T.update T.update = function(...) local c = cam.CFrame cam.CFrame = CFrame.lookAt(party.frame.Position + V3(0, 9, -30), party.frame.Position + V3(0, 0, 60)) old(...) cam.CFrame = c end end
do local P = mod("Party") local old = P.update P.update = function(self, ...) if self.loud then party = self end return old(self, ...) end end
local old = _G.Mark
_G.Mark = function(f, ids)
	old(f, ids)
	local function view(name, eye, to, fov)
		local c = { CFrame.lookAt(eye, to):GetComponents() }
		for i, v in c do c[i] = math.floor(v * 1e4 + 0.5) / 1e4 end
		f.cams = f.cams or {} f.cams[name] = { c, fov }
	end
	local at = function(d, x, y) return Track3.frame(s.d + d, x, y).Position end
	local mid = (party.pets[1].rig.at :: CFrame).Position
	view("feet", mid + V3(9, 5.5, 13), mid + V3(-0.5, 0.6, 2), 50)
	view("runner", at(-13, s.x + 7, 5.5), at(-3, s.x, s.y * 0.6), 50)
	view("back", at(6, s.x + 1, 13 + s.y), at(-46, s.x, 0), 62)
	local gd = -GuardT.lead - 4
	view("guard", at(gd + 34, GuardT.x + 20, 13), at(gd - 2, GuardT.x, 5), 58)
	view("top", at(-8, s.x, 46), at(8, s.x, 0), 55)
	-- Одно и то же место дороги в три возраста: свежее, половина срока, почти ушло.
	for i, age in { 0.3, 1.5, 3.08 } do view("age" .. i, at(-s.v * age - 9, s.x + 3.5, 6.5), at(-s.v * age + 2, s.x - 1.2, 0), 50) end
	view("arc", (party.frame * CFrame.new(0, 46, 34)).Position, (party.frame * CFrame.new(0, 0, 31)).Position, 60) -- колея сверху: дуга на смене полосы
	view("sled", (party.frame * CFrame.new(12, 11, 13)).Position, (party.frame * CFrame.new(0, 4, 1)).Position, 55)
	view("wide", at(4, s.x + 40, 16), at(4, s.x, 3), 55)
	local me = WS:FindFirstChild("Double", true)
	local head = me and me:FindFirstChild("Head")
	if head then local p = head.Position view("body", p + V3(5.5, 2.6, -5), p + V3(0, -0.6, 0), 45) view("bodyback", p + V3(4, 3.4, 7), p + V3(0, -0.8, 1), 45) view("face", p + V3(-2.6, -0.2, -5.6), p + V3(0, -0.3, 0), 45) end
	for i, name in { [2] = "goat", [3] = "bird" } do
		local o = (party.pets[i].rig.at :: CFrame).Position
		view(name, o + V3(7, 8, 6), o + V3(0, 3.4, -1), 46)
	end
	for i, name in { "one", "two", "three" } do -- камера по росту зверя: спина и ноги целиком
		local rig = party.pets[i] and party.pets[i].rig if not rig then continue end
		local o, k = (rig.at :: CFrame).Position, math.max(rig.height, rig.size.Z * 0.6) / 7
		view(name, o + V3(8, 9, 8) * k, o + V3(0, rig.height * 0.42, 0), 52)
	end
	view("beast", mid + V3(7, 11, 7), mid + V3(0, 4.4, -2), 50)
end
-- Числа: далеко ли новый отпечаток от подошвы и далеко ли начало колеи от полоза. Считается по деталям и костям, а не по самому Trace.
local RUNNER = { { 1.83, 4.04 }, { 2.2, 4.07 }, { 2.18, 3.71 }, { 2.2, 3.73 }, { 2.12, 4.27 }, { 2.4, 4 }, { 2.28, 3.86 }, { 2.24, 4.06 }, { 2.08, 4.02 }, { 2.02, 4.67 }, { 1.96, 3.69 }, { 1.84, 3.75 } }
local SpotsT, planted = mod("Spots"), {}
local steps = {}
local seen, SRC = {}, game.ReplicatedStorage.Models
local was, riderD = {}, nil
do local F = Client:FindFirstChild("Frost") and mod("Frost") if F then local old = F.update F.update = function(dt, s, party, d, ...) riderD = d return old(dt, s, party, d, ...) end end end
-- Повороты суставов за кадр: то, чем трясёт Frost (спина, шея, голова, хвост зверя и шея каюра).
local function joints(f)
	f.j = {}
	local function turn(key, name, rot)
		local old = was[key] was[key] = rot
		if old then local _, a = (old:Inverse() * rot):ToAxisAngle() table.insert(f.j, { name, r3(math.abs(a)) }) end
	end
	for i, p in party.pets do for _, name in { "Head", "Neck", "Chest", "Body", "Tail" } do
		local k = p.rig.index[name]
		if k then
			local up = p.rig.nodes[k].parent
			turn(i .. name, p.rig.id .. "." .. name, (if up then p.rig:node(p.rig.nodes[up].name) else party.frame).Rotation:Inverse() * p.rig:node(name).Rotation)
		end
	end end
	if riderD then
		local neck, head, chest = riderD.joints.Neck, riderD.model:FindFirstChild("Head"), riderD.model:FindFirstChild("UpperTorso")
		if neck then turn("c0", "driver.Neck.C0", neck.motor.C0.Rotation) else table.insert(f.j, { "driver:no Neck", 0 }) end
		if head and chest then turn("head", "driver.head", chest.CFrame.Rotation:Inverse() * head.CFrame.Rotation) end
	end
end
local function measure(f)
	joints(f)
	local box = WS.Live:FindFirstChild("Trace") if not box then return end
	f.m = { p = {}, r = {}, n = 0 }
	local feet = {}
	-- Середина подошвы снята с сетки зверя (Spots), она же под отпечатком. Едет ли стопа: путь подошвы, пока она лежит на дороге.
	local function add(rig) for name, q in SpotsT[rig.id].feet do
		local node = rig.index[name] and rig:node(name)
		if node then
			local at = node * (V3(q[1], q[2], q[3]) * rig.scale)
			table.insert(feet, { at, at.Y, rig.id, name })
			local ground, key, big = Track3.frame(s.d - (at.Z - party.frame.Position.Z)).Position.Y, rig.id .. name, math.max(1, rig.height / 10)
			f.m.l = f.m.l or {} f.m.l[rig.id .. "." .. name] = r3(at.Y - ground)
			local o = planted[key]
			if at.Y - ground < 0.1 * big and not (s.air and s.y > 0.3) then
				if not o then o = { at, 0, 0 } planted[key] = o end
				o[2] = math.max(o[2], V3(at.X - o[1].X, 0, at.Z - o[1].Z).Magnitude) o[3] += 1
			elseif o then planted[key] = nil if o[3] > 1 then f.m.g = f.m.g or {} table.insert(f.m.g, { rig.id, name, r3(o[2]), o[3] }) end end
		end
	end end
	for _, p in party.pets do add(p.rig) end
	if GuardT.rig then add(GuardT.rig) end
	-- След ложится под самую низкую точку подошвы, это до трёх кадров назад.
	table.insert(steps, 1, feet) steps[6] = nil
	for _, model in box:GetChildren() do for _, part in model:GetChildren() do
		if part.Position.Y < -1000 then seen[part] = nil continue end
		f.m.n += 1
		if not SRC:FindFirstChild(model.Name) then continue end
		local src = SRC[model.Name]:FindFirstChildWhichIsA("BasePart")
		local zero = part.CFrame * CFrame.new(-src.Position * part.Size / src.Size)
		local old = seen[part]
		seen[part] = zero.Position
		local shape = string.match(model.Name, "_(%a+)$")
		if shape == "rut" or shape == "skid" or shape == "grow" or shape == "taper" or shape == "tip" then continue end
		if shape ~= "dent" and (not old or (old - zero.Position).Magnitude > 3) then
			local best
			for _, feet in steps do for _, a in feet do local g = V3(a[1].X - zero.X, 0, a[1].Z - zero.Z).Magnitude local h = a[2] - zero.Y if not best or g < best[1] - 0.05 or g < best[1] + 0.05 and h < best[2] then best = { g, h, a[3], a[4] } end end end
			table.insert(f.m.p, { r3(best[1]), r3(best[2]), best[3], best[4] })
		end
	end end
	for x = -1, 1, 2 do
		local at, best = party.frame * V3(x * RUNNER[ride][1], 0, RUNNER[ride][2]), nil
		local high = 0
		f.m.u = f.m.u or {} table.insert(f.m.u, r3(at.Y - Track3.frame(s.d - (at.Z - party.frame.Position.Z)).Position.Y))
		if s.y > 0.3 and s.air then continue end
		f.h = r3(at.Y - party.frame.Position.Y)
		for _, kind in { "rut", "skid", "grow", "taper" } do for _, part in if box:FindFirstChild(`tr{home}_{kind}`) then box[`tr{home}_{kind}`]:GetChildren() else {} do
			if part.Position.Y < -1000 then continue end
			local src = SRC[part.Parent.Name]:FindFirstChildWhichIsA("BasePart")
			local q = part.CFrame:PointToObjectSpace(at)
			local over, side = math.max(0, math.abs(q.Z) - part.Size.Z / 2), math.abs(q.X + src.Position.X)
			local g = math.sqrt(over * over + side * side)
			if not best or g < best then best = g high = (part.CFrame * CFrame.new(-src.Position * part.Size / src.Size)):PointToObjectSpace(at).Y end
		end end
		table.insert(f.m.r, { r3(best or 99), r3(high) })
	end
end
do local old = _G.Mark _G.Mark = function(f, ids) old(f, ids) measure(f) end end
-- Дорога чистая: снимаем движение, а не препятствия.
if has("start") then for i = 1, FPS * 4 do step(true) if i % 10 == 0 then task.wait() end end return tapeOut() end
if has("hill") then while s.d < D0 + 5 do step(false) end s.d = require(Shared.Hills).list[1].a - 40 end
while s.d < D0 + 60 do step(false) if s.d > D0 + 1 then wipe(s.d, s.d + 900) bare() end end
local t0 = 0
local plan = if has("shake") or has("hill") then {} else { { 0.9, "steer", 1 }, { 1.9, "steer", -1 }, { 3.0, "jump", true } }
local from = if has("long") then 5 else 0 -- сколько ехать до съёмки: снег успевает лечь
if SKY == "clear" and home == 1 then World.weather("blizzard") end -- пока не снимаем, метёт: снег успевает лечь
for i = 1, math.floor(from * FPS) do wipe(s.d, s.d + 600) press = { steer = 0 } step(false) if i % 20 == 0 then task.wait() end end
World.weather(SKY)
wipe(s.d, s.d + 900) bare()
local total = if has("short") then 4.6 else 6.4
for i = 1, math.floor(total * FPS) do
	local t = i / FPS
	press = { steer = 0 }
	for _, p in plan do if t >= p[1] and t0 < p[1] then press[p[2]] = p[3] end end
	t0 = t
	step(true)
	if i % 10 == 0 then task.wait() end
end
return tapeOut()
