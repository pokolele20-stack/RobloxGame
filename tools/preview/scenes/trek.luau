-- Походы и стройка лагеря, образец для выбора. SCENE=trek strip.sh sheet_stove | sheet_wheel | camp_now | camp_month | road_now | road_month | fly (отправление шара) | home (возвращение)
-- Поляна стройки за настилом участка: начало координат G, +Z к горам, -Z к дороге. Кода игры здесь нет, только вид.
local arg = "--ARG"
local what, one = string.match(arg, "^(%a+)_?(%w*)")
if what == "ui" then mod("L10n").ru = true end
local Plots, Acting, Animator, Double, Man, Puppet, Rig, Make = require(Shared.Plots), mod("Acting"), mod("Animator"), mod("Double"), mod("Man"), mod("Puppet"), mod("Rig"), mod("Make")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp, rad = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp, math.rad
_G.Near = 520
env.view = if what == "ui" then Vector2.new(844, 390) else Vector2.new(1500, 844)
local STILL = what == "ui" or what == "sheet" or what == "camp" or what == "road"
local PLOT = 3
do
	local list, t = team({ "storm_wolf:normal:300", "sun_lion:normal:600", "snow_markhor:normal:80" })
	State.set(state({ speed = 9e6, best = 4e6, rebirths = 1, pets = list, team = t, tread = 1, runs = 20, hatched = 20, settings = { mill = true, g_done = true } }))
	me.attrs.Plot, me.attrs.Best, me.attrs.Rebirths, me.attrs.Home, me.attrs.NestSlots = PLOT, 4e6, 1, "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10", 4
	me.attrs.Team = "snow_markhor:normal:80,leaf_pangolin:normal:40,moss_shoebill:normal:40"
	me.attrs.Nests = `egg_lava@{os.time() + 90},egg_snow@{os.time() + 900}`
end
Hud.init() Windows.init() Camp.build()
World.zone(1)
local Yards, clock = mod("Yard"), 10000
Yards.now = function() return clock end
if what == "road" or what == "camp" then Yards.init() for _ = 1, 260 do clock += 1 / 30 frame(1 / 30, true) Yards.tick(1 / 30) end end
local G0 = Plots.frame(PLOT) * CF(0, 0, 158)
local HIGH = 9 -- уступ за настилом: стройка на нём видна с дороги над зверями
local G = if arg == "camp_now" or arg == "road_now" or what == "sheet" or arg == "ui_1" or arg == "ui_2" then G0 else G0 * CF(0, HIGH, 0)
real.HumanoidRootPart.Anchored = true
real:PivotTo(CF(0, -300, 0))
char:Destroy()
-- Поляна чистая: ёлки и сугробы долины с неё убраны, дальнее мелкое не пишется.
-- Чужих зверей не трогаем: сцену долины ведёт игра, а без одной кости просмотр не нарисует никого.
local function skinned(m) while m and m ~= WS do if m:GetAttribute("Skin") then return true end m = m.Parent end return false end
for _, m in Rig.root:GetDescendants() do
	if m:IsA("BasePart") and m.Parent and not skinned(m) then
		local up = m:FindFirstAncestorWhichIsA("Model")
		local p = G0:PointToObjectSpace(if up and up ~= WS and #up:GetChildren() < 40 then up:GetPivot().Position else m.Position)
		local small = max(m.Size.X, m.Size.Z) < 60
		if one ~= "now" and small and abs(p.X) < (if STILL and what ~= "sheet" then 116 else 42) and p.Z > -21 and p.Z < 46 then m:Destroy()
		elseif small and not STILL and p.Magnitude > 120 and m.Size.Y < 30 then m:Destroy() end
	end
end
local SNOWY, PATH = Color3.fromHex("E3EEFB"), Color3.fromHex("C9DBF2")
local function solid(id, x, z, yaw, k, y) return Rig.static(id, if k then Rig.tall(id) * k else nil, G * CF(x, y or 0.12, z) * A(0, rad(yaw or 0), 0), nil, Rig.root) end
local function egg(id, x, z, y, h) local e = Rig.new(id, h or 3.1) e:place(G * CF(x, y, z) * A(0, 0.4, 0)) return e end
local pets = {}
-- Звери ближнего двора встают в самый объектив: на время сцены их нет.
local function clear() for _, m in Rig.root:GetDescendants() do if m:IsA("Model") and m.Parent and m:GetAttribute("Skin") then local q = G0:PointToObjectSpace(m:GetPivot().Position) if q.X > -40 and q.X < 75 and q.Z < -12 and q.Z > -80 then m:Destroy() end end end end
-- Ремни сидят на груди: место рюкзака от кости Chest в мерках модели, наклон назад, размер.
local BACK = { storm_wolf = { V3(0, 0.78, 0.55), 0.04, 1.42 }, frost_jerboa = { V3(0, 0.5, 0.62), 0.32, 0.92 }, moss_shoebill = { V3(0, 1.2, 0.95), 0.3, 1.15 }, snow_markhor = { V3(0, 1.2, 0.75), 0.05, 1.15 } }
local function pet(id, h, pack)
	local rig = Rig.new(id, h, nil, "normal", id)
	local p = { id = id, rig = rig, act = Acting.new(G), at = CF() }
	if pack then p.pack = Rig.new(pack) p.pack = Rig.new(pack, p.pack.height * rig.scale * BACK[id][3]) end
	table.insert(pets, p)
	return p
end
local function wear(p)
	local b = BACK[p.id]
	p.pack:place(p.rig:node("Chest") * CF(b[1] * p.rig.scale) * A(b[2], 0, 0))
end
-- Стоит, спит или сидит на месте: t секунд покоя, чтобы поза успокоилась.
local function rest(id, h, x, y, z, yaw, mood, pack, sec)
	local p = pet(id, h, pack)
	local at = G * CF(x, y, z) * A(0, rad(yaw), 0)
	for _ = 1, (sec or 1.5) * 30 do Animator.step(p.rig, 1 / 30, at, mood or "idle", 0) end
	if pack then wear(p) end
	return p
end
-- Фигура игрока в покое или сидя: таз, грудь, кисти и стопы в системе места.
local function person3(x, y, z, yaw, seat, wave)
	local d = Double.cast(real)
	local m = Man.new(d)
	local at = G * CF(x, y, z) * A(0, rad(yaw), 0)
	local hip = if seat then 0.55 else d.stand - 0.06
	local L, R = V3(-0.5, 0, 0), V3(0.5, 0, 0.1)
	if seat then L, R = V3(-0.55, -0.9, -1.9), V3(0.55, -0.9, -1.8) end
	for _ = 1, 12 do
		Man.pose(m, { pelvis = at * CF(0, hip, 0), chest = A(if seat then -0.05 else 0.02, 0, 0), gaze = (at * CF(0, hip + 2, -9)).Position, nod = 0, tilt = 0,
			hands = { L = { at = at * V3(-1.35, hip - 0.85, -0.25), turn = 0 }, R = { at = at * (if wave then V3(1.5, hip + 2.9, -0.5) else V3(1.35, hip - 0.85, -0.2)), turn = 0 } },
			feet = { L = { at = at * L, yaw = rad(yaw) + 0.12 + select(2, G:ToEulerAnglesYXZ()), roll = 0, seat = if seat then 0.6 else nil }, R = { at = at * R, yaw = rad(yaw) - 0.12 + select(2, G:ToEulerAnglesYXZ()), roll = 0, seat = if seat then 0.6 else nil } } }, 1 / 30)
	end
	return d
end
local function ground(w, l, z)
	Make.part(V3(w, 0.2, l), G * CF(0, 0, z or 0), SNOWY, Rig.root)
end
local cam = WS.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
local function look(from, to, fov) cam.CFrame = CFrame.lookAt(G * from, G * to) cam.FieldOfView = fov or 60 end
local SPIN = 0
local function wheel(id, x, z, k, turn)
	local w = Rig.new(id)
	w:set("Spin", 0, turn, 0)
	for i = 1, 6 do w:shift(`Seat{i}`, A(0, turn, 0) * CF(0, 0.5 * sin(i * 2.1), 0)) end
	w:place(G * CF(x, 0.12, z) * A(0, k or 0, 0))
	return w
end
local function smoke(x, y, z)
	local a = Make.anchor(G * CF(x, y, z), Rig.root)
	Make.emitter(a, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("D6E4F6"), size = 1.6, life = 2.6, speed = 4, spread = 12, rate = 7, smoke = true, gravity = -1 })
end
if what == "sheet" then
	ground(100, 80, 0)
	-- Лист: слева направо три ступени (с дороги +X слева).
	if one == "stove" then
		solid("stove_1", 27, 2, 0) solid("stove_2", 10.5, 3, 0) solid("stove_3", -15, 5, 0)
		egg("egg_snow", 22.1, 0, 0.75, 2.7) egg("egg_pine", 17.1, -1.4, 0.9, 3.3) egg("egg_crystal", 3.9, -1.4, 0.9, 3.3)
		for i, e in { "egg_snow", "egg_desert", "egg_lava", "egg_space" } do egg(e, ({ -3.6, -7.4, -22.6, -26.4 })[i], ({ 0, -2, -2, 0 })[i], 0.9, 3.2) end
		person3(20.4, 0.1, -6.5, 0) person3(-2.2, 0.1, -7, 0)
		rest("frost_jerboa", 2.6, 10.5, 9.2, 4.4, 60, "sleep") rest("snow_markhor", 4.2, -24.6, 4.2, 7, 30, "sleep") rest("storm_wolf", 5.2, -15, 11.2, 7.2, 70, "sleep") rest("frost_jerboa", 2.6, -5.2, 4.2, 6.6, -40, "sleep")
	else
		wheel("wheel_1", 30, 2, 0.35, 0.5) wheel("wheel_2", 9.5, 4, 0, 0.35) wheel("wheel_3", -19, 7, 0, 0.12)
		rest("frost_jerboa", 2.8, -19 + 13.1, 24.2, 7.8, 0, "idle") rest("frost_jerboa", 2.8, -19 - 13.1, 24.2, 7.8, 0, "idle")
		person3(19.6, 0.1, -7, 0) person3(-3.2, 0.1, -9, 0)
	end
	for _ = 1, 40 do frame(1 / 30, true) end
	for _, p in WS:GetDescendants() do if p:IsA("BasePart") then local q = G:PointToObjectSpace(p.Position) if abs(q.X) < 60 and q.Z > -150 and q.Z < -21 and max(p.Size.X, p.Size.Z) < 130 then p.Transparency = 1 end end end
	look(V3(if one == "stove" then 0.5 else -1, 13, -47), V3(if one == "stove" then 0.5 else -1, if one == "stove" then 8.5 else 12, 6), if one == "stove" then 46 else 52)
	Rig.flush() snap() snap()
end
local function bluff()
	for i = -2, 1 do Rig.static("bluff", nil, G0 * CF(74 * i, 0, 0), nil, Rig.root) end
end
if what == "camp" or what == "road" then
	if one == "month" then
		bluff()
		solid("stove_3", 21, 6, 0) wheel("wheel_3", -22.5, 9, 0, 0.12)
		solid("trail_3", 9.5, 19, 180) solid("home_2", 2.5, 28, 14) solid("kettle_2", -2.6, 4.5, 0) solid("scope_2", -33, -10, 8) solid("horn_2", 14, 27, 160)
		local s0 = V3(-5.5 + 24, 0, -33 + 61 - 158) -- постамент во дворе, на месте малого круга
		solid("stand_2", s0.X, s0.Z, 0, nil, 0.45 - HIGH)
		local w = Rig.new("storm_wolf", 6.4, nil, "gold", "storm_wolf")
		local act = Acting.new(G) act.t = 0 Acting.add(act, "howl", 0, 2.4)
		for i = 1, 33 do act.t = i / 30 w.anim.act = act Animator.step(w, 1 / 30, G * CF(s0.X, 5.9 - HIGH, s0.Z) * A(0, 0.5, 0), "idle", 0) end
		egg("egg_snow", 13.4, -1, 0.9, 3.2) egg("egg_desert", 9.6, 1, 0.9, 3.2) egg("egg_lava", 28.6, -1, 0.9, 3.2) egg("egg_space", 32.4, 1, 0.9, 3.2)
		rest("frost_jerboa", 2.6, 30.8, 4.2, 8, 30, "sleep") rest("frost_jerboa", 2.8, -22.5 + 13.1, 24.2, 8.2, 0) rest("frost_jerboa", 2.8, -22.5 - 13.1, 24.2, 8.2, 0)
		person3(-3.4, 0.1, -4, 176) person3(4.6, 0.1, -0.5, 110)
		smoke(21, 17.5, 15.6)
	end
	for _ = 1, 3 do frame(1 / 30, true) end
	if what == "camp" then -- зверь на ближней дорожке стоял бы в самом объективе
		for _, m in Rig.root:GetChildren() do if m:IsA("Model") and m:GetAttribute("Skin") then local q = G:PointToObjectSpace(m:GetPivot().Position) if abs(q.X) < 40 and q.Z < -20 and q.Z > -70 then m:Destroy() end end end
	end
	if what == "camp" then local d = HIGH * (if one == "now" then 1 else 0) look(V3(2.5, 24 + d, -33.5), V3(-1.8, 2.5 + d, 8), 82) else local d = HIGH * (if one == "now" then 1 else 0) look(V3(-12, 56 + d, -122), V3(-2, -4 + d, -20), 60) end
	Rig.flush()
	snap() snap()
end
---------------------------------------------------------------------------
-- Сцены похода. Время своё, 30 кадров в секунду. Звери идут путём Acting, поверх него сцена гнёт то, чего в походке нет.
---------------------------------------------------------------------------
local function ease(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function hill(t, a, b, c, d) return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c))) end
local function key(track, t) local x, y, z = Puppet.at(track, t) return V3(x, y, z) end
local yawG = select(2, G:ToEulerAnglesYXZ())
local T, DT = 0, 1 / 30
-- Игрок по дорожкам: at {t, x, над стойкой, z}, yaw {t, градусы}, chest, L и R кисти в системе тела (y от земли), feet {t, x, z} без скольжения.
local function actor(w)
	local d = Double.cast(real)
	local m = Man.new(d)
	local o = { d = d, m = m, w = w }
	function o.step(t)
		local at, yaw = key(w.at, t), rad(Puppet.at(w.yaw, t))
		local hop = if w.hop then w.hop(t) else 0 at += V3(0, hop, 0)
		local flat = G * CF(at.X, 0.05, at.Z) * A(0, yaw, 0)
		o.flat = flat
		local c, tip = key(w.chest, t), if w.tip then key(w.tip, t) else V3()
		local pelvis = flat * CF(0, d.stand - 0.05 + at.Y, 0) * A(tip.X, tip.Y, tip.Z)
		local feet = {}
		for side, s in { L = -1, R = 1 } do
			local tr = w["F" .. side]
			local f, up = key(tr, t), 0
			for i = 1, #tr - 1 do if t > tr[i][1] and t < tr[i + 1][1] and (V3(tr[i][2], 0, tr[i][3]) - V3(tr[i + 1][2], 0, tr[i + 1][3])).Magnitude > 0.2 then up = (tr[i + 1].up or 0.5) * sin(pi * (t - tr[i][1]) / (tr[i + 1][1] - tr[i][1])) end end
			local seat = if w.seat then Puppet.at(w.seat, t) else 0
			feet[side] = { at = (G * CF(f.X, 0.05 + up + hop, f.Y)).Position, yaw = yawG + yaw - s * 0.14, roll = 0, seat = seat }
		end
		local gaze = if type(w.gaze) == "function" then w.gaze(t) else (G * CF(key(w.gaze, t))).Position
		Man.pose(m, { pelvis = pelvis, chest = A(c.X, c.Y, c.Z), gaze = gaze, nod = 0, tilt = 0,
			hands = { L = { at = flat * key(w.L, t), turn = 0 }, R = { at = flat * key(w.R, t), turn = 0 } }, feet = feet, quick = true, behind = true }, DT)
	end
	return o
end
local function sink(z) if z < 30 then return 0 end return 8.8 * (1 - (1 - min(1, (z - 30) / 15)) ^ 1.4) end -- за кромкой уступа склон вниз
local movers, after = {}, {}
local function runner(id, h, pack, stops, moves, keys)
	local p = pet(id, h, pack)
	for _, s in stops do s.how = s[4] end
	p.path, p.act.moves, p.act.keys = Acting.path(stops), {}, keys or {}
	for _, m in moves or {} do Acting.add(p.act, m[1], m[2], m[3], m[4], m[5]) end
	p.act.onFoot = function(_, q, power)
		local v = p.act.vel.Magnitude
		if v > 5 then FxRec.burst(G * CF(q.X, 0.3, q.Z), math.ceil(2 + v / 5), { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DCEBFB"), size = 0.55, life = 0.5, speed = 4 + v * 0.25, smoke = true, spread = 60 }) end
	end
	table.insert(movers, p)
	return p
end
local function node(p, name, x, y, z) local i = p.rig.index[name] if i then p.rig.nodes[i].rot = CFrame.fromEulerAnglesYXZ(x, y or 0, z or 0) end end
local function add(p, name, x, y, z) local i = p.rig.index[name] if i then p.rig.nodes[i].rot = p.rig.nodes[i].rot * CFrame.fromEulerAnglesYXZ(x, y or 0, z or 0) end end
local function snowburst(x, y, z, n, size, speed, spread)
	FxRec.burst(G * CF(x, y, z), n, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("D5E6FA"), size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 80 })
	FxRec.burst(G * CF(x, y, z), n, { color = Color3.fromHex("FFFFFF"), size = 0.35, life = 0.8, speed = speed * 1.3, gravity = 60, spread = spread or 80 })
end
local man, camera, cues = nil, nil, {}
local function run(long, from, to)
	for i = 0, math.floor(long * 30 + 0.5) do
		T = i / 30
		tapeClock += DT
		for _, c in cues do if not c.done and T >= c[1] then c.done = true c[2]() end end
		for _, p in movers do
			p.act.t = T
			local at, mood, speed = Acting.follow(p.act, p.rig.anim, p.path(T))
			at = G * CF(0, -sink(at.Z), 0) * at
			if p.gaze then local g, k = p.gaze(T) if g then p.rig.anim.gaze = { at = (G * CF(g)).Position, k = k or 1 } else p.rig.anim.gaze = nil end end
			Animator.step(p.rig, DT, at, mood, speed)
			p.at = at
			if p.post then p.at = p.post(T, at) or at p.rig:place(p.at) end
			if p.pack and not p.bare then wear(p) end
		end
		if man then man.step(T) end
		for _, f in after do f(T) end
		local e, l, f = camera(T)
		cam.CFrame = CFrame.lookAt((G * CF(e)).Position, (G * CF(l)).Position) * FxRec.shakeOffset(DT)
		cam.FieldOfView = f
		FxRec.update(DT) Rig.flush()
		if T >= (from or 0) and T <= (to or 99) then snap() end
	end
end
local function lens(keys) -- { секунда, глаз, взгляд, угол }
	local E, L, F = {}, {}, {}
	for _, k in keys do
		table.insert(E, { k[1], k[2].X, k[2].Y, k[2].Z }) table.insert(L, { k[1], k[3].X, k[3].Y, k[3].Z }) table.insert(F, { k[1], k[4] })
	end
	return function(t) return key(E, t), key(L, t), (Puppet.at(F, t)) end
end
---------------------------------------------------------------------------
-- Шар. Модель yeti_balloon стоит началом на месте корзины, лицом к -Z. Всё ниже в мерках модели.
-- s: air воздух 0…1, pitch наклон (1 лежит за корзиной, 0 стоит), puff щёки, o рот трубочкой, shut рот сжат, lid веко (0 открыто, 1 закрыто, больше: зажмурен),
-- horn рога (0 лежат, 1 стоят), basket корзина (CFrame), slack провис верёвок, pull натяг растяжек, look зрачки, brow брови, fly полёт (CFrame), peg[j] вылет колышка.
---------------------------------------------------------------------------
local function balloon(at)
	local b = Rig.new("yeti_balloon")
	local bone, home, rest0, local0, up = {}, {}, {}, {}, {}
	for _, n in b.nodes do bone[n.name] = n.bone or b.model:FindFirstChild(n.name, true) end
	for n, x in bone do rest0[n] = x.WorldCFrame home[n] = x.WorldPosition local0[n] = x.CFrame up[n] = if x.Parent:IsA("Bone") then x.Parent.Name else nil end
	local order = {}
	for _, n in b.nodes do table.insert(order, n.name) end
	b:place(at)
	local NECK, HIGHT = V3(0, 11.2, 0), 27.4
	local yo = {} for i = 1, 7 do yo[i] = home[`G{i}0`].Y end yo[0] = home.G00.Y
	-- доли точки между костями ткани, как в лепке
	local function share(p)
		local a = math.atan2(-p.X, -p.Z) -- сектор растёт туда, где x лепки > 0, то есть к -X игры
		local q = (a % (2 * pi)) / (pi / 4) local j, f = math.floor(q) % 8, q % 1
		local i = 0 while i < 6 and p.Y < yo[i + 1] do i += 1 end
		local g = math.clamp((yo[i] - p.Y) / (yo[i] - yo[i + 1]), 0, 1)
		local r = {}
		for _, k in { { i, 1 - g }, { i + 1, g } } do for _, c in { { j, 1 - f }, { (j + 1) % 8, f } } do table.insert(r, { if k[1] == 0 then "G00" else `G{k[1]}{c[1]}`, k[2] * c[2] }) end end
		return r
	end
	local where = {}
	for _, n in { "EyeL", "EyeR", "BrowL", "BrowR", "HornL1", "HornR1", "MC", "TeethU", "TeethD", "Tongue" } do where[n] = share(home[n]) end
	for k = 0, 9 do where[`M{k}`] = share(home[`M{k}`]) end
	where.EyeL, where.EyeR = share(home.EyeL * V3(1, 1, 1) + V3(0, 0, -4)), share(home.EyeR + V3(0, 0, -4))
	local D, spot = {}, {} -- перенос кости от покоя, готовые места
	local function ride(p, w) -- точка покоя едет вместе с тканью
		local pos, rot, sum = V3(), nil, 0
		for _, x in w do if x[2] > 0.001 then pos += (D[x[1]] * p) * x[2] sum += x[2] rot = if rot then rot:Lerp(D[x[1]].Rotation, x[2] / sum) else D[x[1]].Rotation end end
		return CF(pos / sum) * rot
	end
	b.s = { air = 0, pitch = 1, puff = 0, o = 0, shut = 0, lid = 1, horn = 0, basket = CF(), slack = 1, pull = 0, look = V3(), brow = 0, fly = CF(), peg = {}, ripple = 0, nod = 0, roll = 0, squash = 0 }
	function b.pose(t)
		local s = b.s
		local ang = s.pitch * pi / 2
		-- горловина: лежит на снегу за корзиной, стоит над корзиной
		local air0 = ease(s.air)
		local P, low = {}, 99
		local turnH = A(ang + s.nod, 0, s.roll)
		for i = 0, 7 do
			for j = 0, if i == 0 then 0 else 7 do
				local n = if i == 0 then "G00" else `G{i}{j}`
				local q = home[n] - NECK
				local h = q.Y / HIGHT -- 0 горловина, 1 макушка
				local front = if i == 0 then 0 else cos(j * pi / 4)
				-- воздух идёт ото рта: сначала щёки, потом лоб, макушка последней
				local a = ease(math.clamp(s.air * 1.75 - 0.75 * abs(h - 0.26) / 0.74, 0, 1)) * min(1.12, 0.94 + s.air * 0.06)
				local side = if i == 0 then 0 else sin(j * pi / 4)
				local fold = (if (i + j) % 2 == 0 then 1 else -0.2) * 0.75 + 0.45 * sin(i * 2.3 + j * 1.7)
				local flat = V3(q.X * (1.02 + 0.13 * abs(side)) + 0.7 * sin(i * 1.9 + j), q.Y * 0.97 + 0.8 * sin(j * 2.1 + i), -(if front > 0.1 then 1.5 + fold * 0.8 + 0.5 * front else -1.3))
				local full = q
				if (i == 5 or i == 4 or i == 6) and (j == 1 or j == 7) then
					local k = s.puff * (if i == 5 then 1 elseif i == 4 then 0.62 else 0.5)
					full += V3(q.X, 0, q.Z).Unit * 4.6 * k + V3(0, 0.6 * k, 0)
				elseif j == 0 and i >= 4 and i < 7 then full += V3(0, 0, -1.6 * s.puff) end
				if i > 0 and s.squash ~= 0 then full = V3(full.X * (1 + s.squash * 0.6 * sin(pi * h)), full.Y * (1 - s.squash), full.Z * (1 + s.squash * 0.6 * sin(pi * h))) elseif s.squash ~= 0 then full = V3(0, full.Y * (1 - s.squash), 0) end
				local v = flat:Lerp(full, a)
				if s.ripple > 0 and i > 0 then v += V3(0, 0, -s.ripple * (0.5 + 0.5 * sin(t * 26 - i * 1.4 + j * 2)) * (1 - a)) end
				P[n] = turnH * v
				low = min(low, P[n].Y)
			end
		end
		-- лежит: горловина у земли за корзиной; стоит: над корзиной
		local k = 1 - s.pitch
		low += 1.3 * (1 - air0) -- изнанка тряпки утоплена в снег, иначе её мех торчит сквозь лицо
		local neck = V3(0, max(0.15 - low, 0.6), 9.5):Lerp(NECK, ease(k))
		neck = V3(neck.X, max(neck.Y, 0.15 - low) + (s.rise or 0), neck.Z)
		local own = s.fly * s.basket * CF(neck) -- шар держится над корзиной
		local C = s.fly * CF(s.basket.Position * 0.35) * s.basket.Rotation:Lerp(CF(), 0.65)
		for n, v in P do P[n] = C * (neck + v) end
		-- поворот кости по соседям
		local function frameOf(get, i, j)
			local u = get(i, (j + 1) % 8) - get(i, (j + 7) % 8)
			local d = if i == 7 then get(6, j) - get(7, j) else get(i - 1, j) - get(i + 1, j)
			local z = u:Cross(d) if z.Magnitude < 0.05 then z = V3(0, 0, 1) end
			return CFrame.fromMatrix(V3(), u.Unit, z.Unit:Cross(u.Unit), z.Unit)
		end
		local now = function(i, j) return P[if i == 0 then "G00" else `G{i}{j}`] end
		local was = function(i, j) return home[if i == 0 then "G00" else `G{i}{j}`] end
		for i = 1, 7 do for j = 0, 7 do local n = `G{i}{j}` D[n] = CF(P[n]) * frameOf(now, i, j) * frameOf(was, i, j):Inverse() * CF(-home[n]) end end
		do
			local x, z = P.G16 - P.G12, P.G14 - P.G10
			local y = z:Cross(x) local x0 = home.G16 - home.G12
			local f = CFrame.fromMatrix(V3(), x.Unit, y.Unit, x.Unit:Cross(y.Unit))
			D.G00 = CF(P.G00) * (if x0.X < 0 then f * A(0, pi, 0) else f) * CF(-home.G00)
		end
		for n, m in D do spot[n] = m * rest0[n] end
		-- лицо
		for _, e in { "L", "R" } do
			local f = ride(home["Eye" .. e], where["Eye" .. e]) local sgn = if home["Eye" .. e].X < 0 then -1 else 1
			local sq = s.sink or 0
			local E = f * A(s.look.X, s.look.Y, 0)
			local r0 = rest0["Eye" .. e].Rotation
			spot["Eye" .. e] = E * r0
			local wide = s.lid < 0 and -s.lid or 0
			spot["Lid" .. e] = f * A((1 - math.clamp(s.lid, 0, 1)) * 1.12 + 0.2 * wide - 0.12 * max(0, s.lid - 1), 0, 0) * rest0["Lid" .. e].Rotation
			spot["Under" .. e] = f * A(-(1 - math.clamp(s.lid, 0, 1)) * 1.0 - 0.2 * wide, 0, 0) * rest0["Under" .. e].Rotation
			spot["Brow" .. e] = ride(home["Brow" .. e] + V3(0, s.brow * 1.6 - 1.3 * max(0, s.lid - 1), 0), where["Brow" .. e]) * A(0, 0, sgn * (-0.16 * max(0, s.brow) + 0.3 * min(0, s.brow) - 0.45 * max(0, s.lid - 1))) * rest0["Brow" .. e].Rotation
			local fl = (1 - s.horn)
			local H = ride(home["Horn" .. e .. "1"], where["Horn" .. e .. "1"])
			local bend = V3(0, 0, sgn * -1.25 * fl) -- мягкий рог падает наружу
			local w1 = H * A(0.25 * fl, 0, bend.Z + sgn * (s.hornz or 0)) spot["Horn" .. e .. "1"] = w1 * rest0["Horn" .. e .. "1"].Rotation
			local w2 = w1 * CF(home["Horn" .. e .. "2"] - home["Horn" .. e .. "1"]) * A(0, 0, bend.Z * 0.45 + sgn * (s.hornz or 0) * 1.4) spot["Horn" .. e .. "2"] = w2 * rest0["Horn" .. e .. "2"].Rotation
			spot["Horn" .. e .. "3"] = w2 * CF(home["Horn" .. e .. "3"] - home["Horn" .. e .. "2"]) * A(0, 0, bend.Z * 0.35 + sgn * (s.hornz or 0) * 1.8) * rest0["Horn" .. e .. "3"].Rotation
		end
		local mc = home.MC
		for q = 0, 9 do
			local n = `M{q}` local p0, th = home[n], q * pi / 5
			local kx, ky = -cos(th), sin(th)
			local po = V3(mc.X + kx * (1.5 + (s.wide or 0)), mc.Y + 0.6 + ky * (1.5 + (s.wide or 0)), mc.Z - 1.9)
			local ps = V3(mc.X + kx * 2.6, mc.Y + 0.9 + ky * 0.28 + 0.35 * cos(th * 2), mc.Z - 0.7)
			local p1 = p0 + (po - p0) * s.o + (ps - p0) * s.shut
			local a1, a2 = ride(p1, where[n]), ride(p1, where.MC)
			spot[n] = a1:Lerp(a2, math.clamp(s.o + s.shut, 0, 1)) * rest0[n].Rotation
		end
		local hid = math.clamp(s.o + s.shut, 0, 1)
		spot.MC = ride(mc + V3(0, 0.6 * hid, -0.4 * s.o + 0.2), where.MC) * rest0.MC.Rotation
		for _, n in { "TeethU", "TeethD", "Tongue" } do spot[n] = ride(home[n] + V3(0, 0, 4 * ease(min(1, hid * 1.6))), where.MC) * rest0[n].Rotation end
		-- корзина, мешочки, верёвки, колышки
		local K = s.fly * s.basket
		spot.Basket = K * rest0.Basket
		for j = 0, 3 do spot[`S{j}`] = K * CF(home[`S{j}`]) * K.Rotation:Inverse() * A((s.swing or V3()).X, 0, (s.swing or V3()).Z) * K.Rotation:Lerp(CF(), 0) * rest0[`S{j}`].Rotation end
		for j = 0, 7 do
			local a = (j + 0.5) * pi / 4
			local from = K * V3(-sin(a) * 7.6, 5, -cos(a) * 5.8)
			local to = (P[`G7{j}`] + P[`G7{(j + 1) % 8}`]) / 2
			local mid = (from + to) / 2 - V3(0, 3.2 * s.slack * (0.7 + 0.3 * sin(j * 2.4)), 0) + V3(sin(j * 3.1), 0, cos(j * 1.7)) * 1.4 * s.slack
			spot[`C{j}`] = CF(V3(mid.X, max(mid.Y, 0.25), mid.Z)) * rest0[`C{j}`].Rotation
		end
		for j = 0, 3 do
			local a = pi / 4 + j * pi / 2
			local from = K * V3(-sin(a) * 7.6 * 1.03, 4.6, -cos(a) * 5.8 * 1.03)
			local pg = s.peg[j] or CF(home[`P{j}`])
			spot[`P{j}`] = pg * rest0[`P{j}`].Rotation
			local to = pg * V3(0, 1, 0)
			local mid = (from + to) / 2 - V3(0, 2.2 * (1 - s.pull), 0) + (s.whip and s.whip[j] or V3())
			spot[`T{j}`] = CF(V3(mid.X, max(mid.Y, 0.2), mid.Z)) * rest0[`T{j}`].Rotation
		end
		-- в кости: родители раньше детей
		local world = {}
		for _, n in order do
			local par = if up[n] then world[up[n]] else CF()
			local base = par * (if up[n] then local0[n] else rest0[n])
			local want = spot[n] or base
			bone[n].Transform = base:Inverse() * want
			world[n] = want
		end
	end
	b.pose(0)
	function b.mouth() return (at * spot.MC) end
	return b
end
if what == "fly" then
	-- Отправление. Главный миг: лицо расправляется и глаза распахиваются (2,9 с).
	bluff()
	G *= CF(18, 0, 0) -- место шара: сбоку от тренажёра, оттуда его видно с дороги и из двора
	solid("stove_2", -32, 14, 14) solid("home_2", -52, 26, 24)
	for _, q in { { -20, 31, 0.8 }, { 35, 29, 0.8 } } do solid("snow_a", q[1], q[2], 0, q[3]) end
	Make.part(V3(5, 1, 45), G * CF(19, -0.42, 7.5), SNOWY, Rig.root) -- щель между уступами соседей
	for _ = 1, 20 do frame(1 / 30, true) end
	clear()
	local SITE = G * CF(0, 0.05, -3)
	local B = balloon(SITE)
	local s = B.s
	local rng = Random.new(5)
	local SNAP, HEAVY, OFF = 2.86, 5.12, 6.2
	local PEGS = { [0] = 5.98, 6.2, 6.1, 5.86 }
	local function osc(t, t0, amp, w, d) local u = t - t0 return if u < 0 then 0 else amp * exp(-d * u) * sin(w * u) end
	-- кто где сядет: место в корзине
	local seats = {}
	local function rider(id, h, stops, land, x, z, yaw, moves, keys)
		table.insert(stops, { 9, x, z - 3, yaw = yaw, y = 2 })
		local p = runner(id, h, nil, stops, moves, keys)
		local foot = p.act.onFoot
		p.act.onFoot = function(...) if T < land then foot(...) end end
		p.seat, p.land = { x, z, yaw }, land
		p.post = function(t)
			if t < land then return nil end
			local hop = if p.hop then p.hop(t) else 0
			local n = p.tumble and p.tumble(t) or CF()
			return SITE * s.fly * s.basket * CF(x, 2 + hop, z) * A(0, yaw, 0) * n
		end
		return p
	end
	local head = function() return (G * CF(0, if T < 2.6 then 3 else 20, if T < 2.6 then 18 else -8)).Position end
	local bun = rider("frost_jerboa", 3.4, { { 0, -11, -8, yaw = -2.5 }, { SNAP + 0.05, -11, -8, yaw = -2.5 }, { 3.2, -12, -9.4, "leap", high = 1.4, yaw = -2.6, sink = 0.05, set = 0.1 }, { 3.32, -12, -9.4, yaw = -2.2 }, { 3.62, -9.4, -8.4, "leap", high = 1.3, yaw = -1.9, sink = 0.08, set = 0.06 }, { 3.7, -9.4, -8.4, yaw = -1.9 }, { 4.12, -5.2, -5.4, "leap", high = 6.6, yaw = -0.3, y = 2, sink = 0.08, set = 0.14 } }, 4.12, -5.2, -2.4, -0.2)
	local bird = rider("moss_shoebill", 6.0, { { 0, 10, 2, yaw = 2.3 }, { 3.3, 10, 2, yaw = 2.2 }, { 3.62, 8.8, 0.8, "walk", yaw = 1.6 }, { 4.42, 5.0, -3.2, "fly", yaw = 0.3, y = 2 } }, 4.42, 5.0, -0.2, 0.2)
	local lion = rider("sun_lion", 6.2, { { 0, -15.6, 0, yaw = -1.9 }, { 3.55, -15.6, 0, yaw = -1.75 }, { 4.05, -10.6, -1.8, "run", yaw = -1.5 }, { 4.66, 1.8, -2.4, "leap", high = 6.6, yaw = -0.2, y = 2, sink = 0.12, set = 0.2 } }, 4.66, 1.8, 0.8, 0.1)
	local mam = rider("frost_mammoth", 6.8, { { 0, -23.5, 1.5, yaw = -1.7 }, { 3.7, -23.5, 1.5, yaw = -1.6 }, { 4.5, -12.8, 0.6, "run", yaw = -1.5 }, { HEAVY, -2.0, -2.4, "leap", high = 7.6, yaw = -0.2, y = 2, sink = 0.16, set = 0.3 } }, HEAVY, -2.0, 0.6, -0.12)
	for _, p in { bun, bird, lion, mam } do p.gaze = function(t) if t < p.land - 0.7 then local g = if t < 2.6 then V3(0, 3, 16) else V3(0, 19, -6) return g, 0.9 end return nil end end
	local function toss(t0, up, long) return function(t) local u = (t - t0) / long return if u > 0 and u < 1 then up * 4 * u * (1 - u) else 0 end end
	local h3 = toss(HEAVY + 0.02, 2.2, 0.62) bird.hop = h3
	local h4 = toss(HEAVY + 0.02, 1.2, 0.46) lion.hop = h4
	-- зайчика подбросило, и он сел мамонту на голову
	local sit = bun.post
	bun.post = function(t)
		if t < HEAVY + 0.02 then return sit(t) end
		local top = mam.rig:node("Head") * CF(0, 2.0 * mam.rig.scale, 0.2)
		top = CF(top.Position) * SITE.Rotation * (s.fly * s.basket).Rotation * A(0, -0.15, 0)
		local u = math.clamp((t - HEAVY - 0.02) / 0.84, 0, 1)
		if u >= 1 then return top * CF(0, 0.6 * exp(-9 * (t - HEAVY - 0.86)) * abs(sin(14 * (t - HEAVY - 0.86))), 0) end
		local from = SITE * s.fly * s.basket * CF(-5.2, 2, -2.4) * A(0, -0.2, 0)
		return from:Lerp(top, u) * CF(0, 5.2 * 4 * u * (1 - u), 0) * CF(0, 1.6, 0) * A(-2 * pi * ease(u), 0, 0) * CF(0, -1.6, 0)
	end
	-- шар
	local air = { { 0, 0 }, { 0.42, 0.0 }, { 1.12, 0.46 }, { 1.4, 0.42 }, { 1.5, 0.42 }, { 2.4, 1.0 }, { SNAP, 1.0 }, { 8, 1.0 } }
	local pitch = { { 0, 1 }, { 0.42, 1 }, { 1.1, 0.66 }, { 1.4, 0.73 }, { 1.52, 0.73 }, { 2.35, 0.29 }, { SNAP - 0.08, 0.36 }, { SNAP + 0.22, -0.11, snap = true }, { SNAP + 0.46, 0.055 }, { SNAP + 0.74, -0.017 }, { SNAP + 1.0, 0 }, { 9, 0 } }
	local puff = { { 0, 0 }, { 0.45, 0 }, { 1.1, 0.75 }, { 1.4, 0.7 }, { 1.55, 0.6 }, { 2.4, 1.15 }, { SNAP - 0.05, 1.35 }, { SNAP + 0.12, -0.05, snap = true }, { 8, 0 } }
	local o = { { 0, 0 }, { 0.12, 0 }, { 0.4, 1 }, { 1.1, 1 }, { 1.22, 0 }, { 1.42, 0 }, { 1.54, 1 }, { 2.38, 1 }, { 2.5, 0 }, { 8, 0 } }
	local shut = { { 0, 1 }, { 0.12, 1 }, { 0.4, 0 }, { 1.1, 0 }, { 1.22, 1 }, { 1.42, 1 }, { 1.54, 0 }, { 2.38, 0 }, { 2.5, 1 }, { SNAP - 0.02, 1 }, { SNAP + 0.12, 0, snap = true }, { 8, 0 } }
	local lid = { { 0, 1 }, { 2.35, 1 }, { 2.52, 2 }, { SNAP, 2 }, { SNAP + 0.1, -1, snap = true }, { SNAP + 0.6, -0.6 }, { 3.9, 0.12 }, { HEAVY - 0.1, 0.1 }, { HEAVY + 0.08, -0.9, snap = true }, { 5.7, 0.15 }, { 8, 0.1 } }
	local brow = { { 0, 0 }, { 2.4, -0.2 }, { SNAP, -0.4 }, { SNAP + 0.12, 1.5, snap = true }, { 3.9, 0.5 }, { HEAVY, 0.4 }, { HEAVY + 0.1, 1.4 }, { 5.8, 0.2 }, { OFF, 0.8 }, { 8, 0.6 } }
	local gazeX = { { 0, 0 }, { 3.5, 0 }, { 3.85, -0.42 }, { 5.4, -0.45 }, { 5.9, 0.0 }, { 6.6, 0.12 }, { 7.0, -0.35 }, { 8, -0.55 } }
	local gazeY = { { 0, 0 }, { 3.5, 0 }, { 3.85, 0.25 }, { 4.6, 0.05 }, { 5.0, 0.2 }, { 5.9, 0 }, { 6.6, 0 }, { 7.0, -0.1 }, { 8, 0 } }
	table.insert(after, 1, function(t)
		local g = function(tr) return (Puppet.at(tr, t)) end
		s.air, s.pitch, s.puff, s.o, s.shut, s.lid, s.brow = g(air), g(pitch), g(puff), g(o), g(shut), g(lid), g(brow)
		s.look = V3(g(gazeX), g(gazeY), 0)
		local tremble = hill(t, 2.45, 2.6, SNAP - 0.02, SNAP)
		s.roll = 0.018 * tremble * sin(t * 70) + osc(t, SNAP + 0.1, 0.05, 6, 1.6) + osc(t, HEAVY, 0.10, 6.2, 1.5) s.nod = osc(t, HEAVY, 0.05, 7, 1.8)
		s.ripple = 1.5 * (hill(t, 0.1, 0.35, 1.0, 1.25) + 0.7 * hill(t, 1.5, 1.7, 2.1, 2.4))
		s.squash = osc(t, SNAP + 0.2, 0.07, 11, 3.2) + osc(t, HEAVY, 0.055, 10, 2.8) - 0.05 * hill(t, 5.7, 6.1, OFF, OFF + 0.35)
		s.horn = if t < SNAP then 0.12 * ease(t / 2.4) else 1 - exp(-7 * (t - SNAP)) * cos(15 * (t - SNAP)) * 0.88
		s.hornz = osc(t, HEAVY, 0.10, 13, 3) + osc(t, OFF + 0.1, 0.09, 11, 2.5)
		s.slack = 1 - ease((t - 1.6) / 1.35) s.rise = 3.9 * ease((t - HEAVY + 0.02) / 0.4)
		-- корзина: шар её чуть поднял, каждый гость её качает
		local up = 0.75 * ease((t - SNAP - 0.15) / 0.4) - 0.12 * ease((t - 4.1) / 0.1) - 0.15 * ease((t - 4.4) / 0.1) - 0.2 * ease((t - 4.64) / 0.12) - 0.55 * ease((t - HEAVY + 0.01) / 0.07) + 0.75 * ease((t - 5.5) / 0.35)
		up += osc(t, 4.12, -0.18, 15, 5) + osc(t, 4.42, -0.22, 14, 5) + osc(t, 4.66, -0.35, 13, 4.5) + osc(t, SNAP + 0.3, 0.25, 12, 4)
		local tiltZ = osc(t, 4.12, 0.04, 11, 4) + osc(t, 4.42, -0.05, 11, 4) + osc(t, 4.66, 0.05, 10, 3.5) + osc(t, HEAVY, -0.5, 8.2, 2.7)
		local tiltX = osc(t, 4.66, 0.05, 9, 4) + osc(t, HEAVY, -0.14, 9, 3) + osc(t, OFF, 0.05, 6, 1.5)
		s.basket = CF(0, max(up, -0.35) + 6.5 * abs(sin(tiltZ)) * 0.8, 0) * A(tiltX, 0, tiltZ)
		s.swing = V3(tiltX * 1.5 + osc(t, OFF, 0.2, 7, 1.4), 0, osc(t, HEAVY, 0.8, 7, 2))
		s.pull = 0.15 + 0.85 * ease((t - 5.45) / 0.35)
		local u = max(0, t - OFF)
		s.fly = CF(1.2 * sin(u * 1.3) * min(1, u), 3.1 * u * u + 3.6 * u * ease(u / 0.4), 1.0 * u) * A(0, -0.42 * ease((u - 0.25) / 1.3), 0.05 * sin(u * 2.4) * min(1, u * 2))
		s.whip = {}
		for j = 0, 3 do
			local v = t - PEGS[j]
			local base = B.pegs[j]
			if v <= 0 then
				local w = hill(t, 5.55, 5.8, PEGS[j] - 0.01, PEGS[j]) s.peg[j] = CF(base) * A(0.12 * w * sin(t * 60 + j), 0, 0.12 * w * cos(t * 55 + j))
			else
				local K = s.fly * s.basket
				local a = pi / 4 + j * pi / 2
				local hang = K * V3(-sin(a) * 7.9, 4.6, -cos(a) * 6.1) + V3(sin(v * 5 + j) * 2.2 * exp(-v * 0.8), -8.5, cos(v * 4.4 + j) * 1.8 * exp(-v * 0.8))
				local hop = base + V3(-sin(a) * -3.5 * v, 15 * v - 16 * v * v, 0)
				s.peg[j] = CF(hop:Lerp(hang, ease(v / 0.75))) * A(-v * 9 * exp(-v * 1.6), j, 0.4 * sin(v * 6))
				s.whip[j] = V3(sin(a + 1) * 1.5, 1.6, 1) * exp(-v * 4) * sin(v * 18)
			end
		end
		B.pose(t)
	end)
	B.pegs = {} for j = 0, 3 do local a = pi / 4 + j * pi / 2 B.pegs[j] = V3(-sin(a) * 15, 0, -cos(a) * 12.5) end
	-- вдох: снег тянется в рот
	local flakes = {}
	for i = 1, 130 do
		local p = Make.part(V3(0.4, 0.4, 0.4), CF(0, -200, 0), Color3.fromHex(if i % 3 == 0 then "CFE2FB" else "FFFFFF"), Rig.root) p.Shape = Enum.PartType.Ball
		local a = rng:NextNumber(0, 2 * pi) local r = rng:NextNumber(9, 19)
		flakes[i] = { p = p, from = V3(cos(a) * r * 1.1, rng:NextNumber(0.2, 5.5), sin(a) * r * 0.8), at = if i <= 50 then rng:NextNumber(0.35, 0.85) else rng:NextNumber(1.5, 2.1), long = rng:NextNumber(0.28, 0.44), k = rng:NextNumber(0.5, 1.15) }
	end
	table.insert(after, function(t)
		local m = B.mouth()
		for _, f in flakes do
			local u = (t - f.at) / f.long
			if u <= 0 or u >= 1 then f.p.CFrame = CF(0, -200, 0) else
				local w = u * u local from = m.Position + V3(f.from.X, 0, f.from.Z) from = V3(from.X, (G * V3(0, f.from.Y, 0)).Y, from.Z)
				local d = from:Lerp(m.Position, w) + V3(0, 3.0 * sin(pi * w) * (0.4 + f.k), 0)
				f.p.Size = V3(1, 1, 1) * f.k * 1.1 * (1 - 0.6 * w) * min(1, u * 6) f.p.CFrame = CF(d)
			end
		end
	end)
	man = actor({
		at = { { 0, 14, 0, -9 }, { 1.0, 14, -0.12, -9 }, { 2.5, 14, -0.2, -9 }, { SNAP + 0.02, 14, -0.25, -9 }, { SNAP + 0.22, 14.3, 0.05, -9.5, snap = true }, { 3.6, 14.2, -0.05, -9.3 }, { HEAVY, 14.2, -0.05, -9.3 }, { HEAVY + 0.16, 14.2, -0.3, -9.3 }, { 5.6, 14.2, 0, -9.3 }, { 8, 14.2, 0, -9.3 } },
		yaw = { { 0, 138 }, { 6.2, 136 }, { 7.2, 128 }, { 8, 128 } },
		chest = { { 0, 0 }, { 0.9, -0.12 }, { 2.4, -0.16 }, { SNAP, -0.18 }, { SNAP + 0.2, 0.26, snap = true }, { 3.7, 0.1 }, { HEAVY, 0.05 }, { HEAVY + 0.15, -0.1 }, { 5.7, 0.05 }, { 6.6, 0.2 }, { 8, 0.3 } },
		L = { { 0, -1.35, 2.2, -0.3 }, { 2.4, -1.3, 2.5, -0.6 }, { SNAP, -1.3, 2.5, -0.6 }, { SNAP + 0.2, -1.9, 4.6, -0.9, snap = true }, { 3.8, -1.5, 2.6, -0.4 }, { 8, -1.4, 2.3, -0.2 } },
		R = { { 0, 1.35, 2.2, -0.3 }, { 2.4, 1.3, 2.5, -0.6 }, { SNAP, 1.3, 2.5, -0.6 }, { SNAP + 0.2, 1.9, 4.6, -0.9, snap = true }, { 3.8, 1.5, 2.6, -0.4 }, { 6.1, 1.4, 2.4, -0.3 }, { 6.45, 1.5, 6.0, -0.5 }, { 6.7, 2.4, 5.7, -0.5 }, { 6.95, 1.1, 6.1, -0.5 }, { 7.2, 2.4, 5.7, -0.5 }, { 7.45, 1.1, 6.1, -0.5 }, { 7.7, 2.4, 5.7, -0.5 }, { 7.95, 1.4, 5.9, -0.5 }, { 8.35, 1.4, 2.6, -0.4 }, { 8.6, 1.4, 2.3, -0.2 } },
		FL = { { 0, 14.5, -9.4 }, { SNAP + 0.02, 14.5, -9.4 }, { SNAP + 0.22, 14.9, -10.1 }, { 8, 14.9, -10.1 } }, FR = { { 0, 13.6, -8.6 }, { SNAP + 0.05, 13.6, -8.6 }, { SNAP + 0.3, 13.7, -9.2 }, { 8, 13.7, -9.2 } },
		gaze = function(t) return B.mouth().Position + V3(0, if t > SNAP then 4 else 0, 0) end,
	})
	cues = {
		{ SNAP + 0.06, function() FxRec.shake(0.45) for x = -12, 12, 4 do snowburst(x, 0.4, 3 + rng:NextNumber(-3, 4), 7, 1.3, 12, 75) end end },
		{ 4.12, function() snowburst(4, 0.2, -8, 4, 0.7, 6) end }, { 4.66, function() snowburst(0, 0.2, -9, 9, 0.9, 9) end },
		{ HEAVY, function() FxRec.shake(0.8) for i = 0, 11 do local a = i * pi / 6 snowburst(sin(a) * 8, 0.3, -3 + cos(a) * 6.5, 6, 1.5, 15, 60) end end },
		{ OFF, function() FxRec.shake(0.35) for i = 0, 7 do local a = i * pi / 4 snowburst(sin(a) * 6.5, 0.3, -3 + cos(a) * 5, 5, 1.2, 9, 70) end end },
	}
	for j = 0, 3 do table.insert(cues, { PEGS[j], function() local q = B.pegs[j] snowburst(q.X, 0.3, q.Z - 3, 12, 1.1, 14, 50) end }) end
	camera = lens({ { 0, V3(5, 25, -15), V3(0, 0, 11.5), 56 }, { 1.2, V3(5, 26.5, -18), V3(0, 5, 12), 57 }, { 1.5, V3(5, 26.5, -19), V3(0, 5.5, 12), 57 }, { 2.35, V3(6, 26, -31), V3(0, 14.5, 4), 58 }, { SNAP, V3(7, 23, -37), V3(0, 17, 2), 58 }, { SNAP + 0.3, V3(8, 16, -43), V3(0, 21.5, -2), 58 }, { 3.6, V3(8.5, 13, -45), V3(-0.8, 20.6, -2), 58 }, { 4.2, V3(8.2, 11.5, -45.5), V3(-1.6, 19.6, -2), 58 }, { HEAVY, V3(8, 10.6, -44), V3(-1.4, 19.4, -2), 58 }, { 5.6, V3(8.6, 9.6, -43.5), V3(-0.8, 20, -2), 58 }, { 6.25, V3(14, 6.4, -38), V3(1.6, 20, -2), 61 }, { 7.0, V3(20, 4.4, -32), V3(3.2, 19.5, -2), 66 }, { 7.9, V3(21.5, 4.0, -33), V3(3.8, 23, -2), 70 }, { 8.6, V3(21.8, 4.0, -33.8), V3(4, 24.2, -2), 71 } })
	run(8.5)
end
if what == "home" then
	-- Возвращение. Главный миг: мешок раскрылся, и наседка раскладывается из него, как книжка (4,3 с).
	bluff()
	G *= CF(18, 0, 0)
	solid("home_2", -46, 24, 24) solid("snow_a", -20, 32, 0, 0.8) solid("snow_a", 38, 29, 0, 0.8)
	Make.part(V3(5, 1, 45), G * CF(19, -0.42, 7.5), SNOWY, Rig.root)
	for _ = 1, 20 do frame(1 / 30, true) end
	clear()
	local rng = Random.new(7)
	local LETGO, HIT, OPEN = 3.2, 3.62, 4.22
	local HOUSE = G * CF(-3, 0.05, 5) * A(0, -0.82, 0)
	local B = balloon(G * CF(0, 0.05, 0))
	local s = B.s
	local function osc(t, t0, amp, w, d) local u = t - t0 return if u < 0 then 0 else amp * exp(-d * u) * sin(w * u) end
	local function osk(t, t0, amp, w, d) local u = t - t0 return if u < 0 then 0 else amp * exp(-d * u) * cos(w * u) end
	local function spring(t, t0, w, d) local u = t - t0 return if u <= 0 then 0 else 1 - exp(-d * u) * cos(w * u) end
	-- Предмет набора по узлам: каждому узлу перенос и растяжение вокруг своей точки.
	local function toy(id, at, h, ghost)
		local o = { rig = Rig.new(id, h), at = at, parts = {} }
		local k = o.rig.scale or 1
		o.rig:place(CF()) Rig.flush() -- без этого части ещё стоят по меркам размера 1
		local src = game.ReplicatedStorage.Models[id]
		o.pivot = function(n) return (src:GetAttribute("P_" .. n) or V3()) * k end
		for _, q in o.rig.model:GetDescendants() do if q:IsA("BasePart") then
			local n = string.match(q.Name, "^(%w-)__")
			table.insert(o.parts, { q, n, q.CFrame, q.Size })
			if ghost then q.TextureID = "" q.Color = Color3.fromHex("8FC7FF") q.Transparency = 0.62 q.Material = Enum.Material.SmoothPlastic end
		end end
		function o.set(T, Z) for _, q in o.parts do
			local z, m, pv = Z[q[2]] or Z.Body or V3(1, 1, 1), T[q[2]] or CF(), o.pivot(q[2])
			if z.Y < 0.01 then q[1].CFrame = CF(0, -300, 0) continue end
			q[1].Size = q[4] * z
			q[1].CFrame = o.at * CF(pv) * m * CF((q[3].Position - pv) * z) * q[3].Rotation
		end end
		return o
	end
	local ghost, hen = toy("stove_2", HOUSE, nil, true), toy("stove_2", HOUSE)
	local HAUL = 1.35
	local sack = toy("haul_snow", CF(), 11.69 * HAUL)
	local TOP = 0 for _, q in sack.parts do if q[2] == "K" then TOP = max(TOP, q[3].Position.Y + q[4].Y / 2) end end TOP -= 0.35
	local KN = TOP - sack.pivot("K").Y -- от точки узла до его верха
	-- полоса перед призраком: семь из десяти, мешок добавит недостающее и вдавит её в снег
	local SIGN = G * CF(-3, 0, -8.5)
	local board, cells = { { Make.part(V3(11.4, 1.8, 0.35), SIGN, Color3.fromHex("26305A"), Rig.root), CF(0, 2.6, 0) } }, {}
	for _, x in { -5, 5 } do table.insert(board, { Make.part(V3(0.45, 3, 0.45), SIGN, Color3.fromHex("8A5530"), Rig.root), CF(x, 1.3, 0.3) }) end
	for i = 1, 10 do cells[i] = Make.part(V3(0.92, 1.25, 0.3), SIGN, Color3.fromHex(if i <= 7 then "FFC53A" else "4A5688"), Rig.root) table.insert(board, { cells[i], CF(5.5 - i, 2.6, -0.2) }) end
	-- тень шара
	local shade = Make.part(V3(0.08, 36, 36), CF(0, -200, 0), Color3.fromHex("4F6BA8"), Rig.root) shade.Shape = Enum.PartType.Cylinder
	-- путь шара: корзина над землёй
	local FX = { { 0, -40 }, { 0.6, -34 }, { 2.3, -4.5 }, { 2.9, -2.6 }, { 3.2, -3 }, { 4.3, -3 }, { 4.7, 0 }, { 5.45, 18.6 }, { 6, 19.4 }, { 9, 19.4 } }
	local FY = { { 0, 88 }, { 0.6, 82 }, { 2.35, 37 }, { 2.8, 32.2 }, { 3.2, 33.6 }, { HIT - 0.1, 36.5 }, { 4.0, 29 }, { OPEN - 0.04, 29 }, { OPEN + 0.12, 32 }, { 4.65, 31 }, { 5.45, 8.6 }, { 5.8, 7.2 }, { 6.3, 7.8 }, { 7.4, 7.3 }, { 9, 7.8 } }
	local FZ = { { 0, 32 }, { 0.6, 28 }, { 2.3, 6 }, { 3.2, 5 }, { 4.3, 5 }, { 5.45, 13 }, { 9, 13 } }
	local function flight(t) return CF((Puppet.at(FX, t)), (Puppet.at(FY, t)), (Puppet.at(FZ, t))) end
	local lean = function(t) local a, b = flight(t - 0.05).Position, flight(t + 0.05).Position return (b - a) / 0.1 end
	local ROPE, TALL = 3.2, TOP
	local swing, sv = V3(), V3()
	local rope = Make.part(V3(0.4, 1, 0.4), CF(0, -200, 0), Color3.fromHex("F0D9A4"), Rig.root)
	local prev = lean(0)
	local E0 = CF()
	table.insert(after, 1, function(t)
		local g = function(tr) return (Puppet.at(tr, t)) end
		local v = lean(t)
		s.air, s.pitch, s.horn, s.slack, s.pull, s.rise = 1, 0, 1, 0, 0, 1.7
		s.fly = flight(t) * A(math.clamp(v.Z * 0.004, -0.12, 0.12), 0, math.clamp(-v.X * 0.006, -0.16, 0.16))
		s.basket = A(osc(t, OPEN, 0.05, 8, 2), 0, osc(t, LETGO, 0.05, 9, 2) + 0.03 * sin(t * 2.1))
		-- тормозит выдохом: щёки полны, рот трубочкой; отпустил мешок и заулыбался
		s.puff = g({ { 0, 1.1 }, { 1.5, 1.1 }, { 2.7, 0.35 }, { 3.0, 0 }, { 9, 0 } }) s.o = g({ { 0, 0.2 }, { 1.2, 0.2 }, { 1.45, 1 }, { 2.7, 1 }, { 2.95, 0 }, { 9, 0 } }) s.shut = 0
		s.lid = g({ { 0, 0.3 }, { 1.4, 0.3 }, { 2.7, 0.35 }, { 3.0, 0 }, { HIT - 0.05, 0.1 }, { HIT + 0.08, -0.8, snap = true }, { 4.1, 0 }, { OPEN + 0.05, 0 }, { OPEN + 0.25, -1 }, { 5.6, 0.1 }, { 7.1, 0.1 }, { 7.2, 1 }, { 7.32, 0.1 }, { 9, 0.1 } })
		s.brow = g({ { 0, 0.2 }, { 1.5, -0.2 }, { 2.8, 0 }, { HIT, 0.4 }, { HIT + 0.1, 1.4 }, { 4.1, 0.5 }, { OPEN + 0.2, 1.3 }, { 5.8, 0.6 }, { 9, 0.6 } })
		s.look = V3(g({ { 0, -0.4 }, { 5, -0.55 }, { 5.8, -0.3 }, { 9, -0.3 } }), g({ { 0, 0 }, { 4.6, 0 }, { 5.6, 0.45 }, { 9, 0.45 } }), 0)
		s.squash = osc(t, LETGO, -0.05, 9, 2.5) + osc(t, 5.5, 0.04, 8, 2)
		s.hornz = osc(t, LETGO, 0.1, 12, 2.5) + osc(t, 5.45, 0.08, 11, 2.5)
		s.roll = -math.clamp(v.X * 0.003, -0.08, 0.08) + osc(t, 5.45, 0.05, 5, 1.5) s.nod = 0
		s.swing = V3(math.clamp(-v.Z * 0.012, -0.5, 0.5), 0, math.clamp(v.X * 0.012, -0.5, 0.5))
		for j = 0, 3 do local a = pi / 4 + j * pi / 2 local K = s.fly * s.basket s.peg[j] = CF(K * V3(-sin(a) * 7.9, 4.6, -cos(a) * 6.1) + V3(sin(t * 2.6 + j) * 1.1 - v.X * 0.05, -7.5, cos(t * 2.2 + j) * 0.9 - v.Z * 0.05)) end
		B.pose(t)
		-- мешок на верёвке: отстаёт от шара и раскачивается
		local acc = (v - prev) / DT prev = v
		sv += (V3(-acc.X * 0.012, 0, -acc.Z * 0.012) - swing * 9 - sv * 0.9) * DT swing += sv * DT
		local hook = G * (s.fly * s.basket * V3(0, 0.2, 0))
		local at, knot
		if t < LETGO then
			at = CF(hook) * G.Rotation * A(-swing.Z, 0, swing.X) * CF(0, -ROPE - TALL, 0) E0 = at
		else
			local u = (t - LETGO) / (HIT - LETGO)
			at = if u < 1 then CF(E0.Position:Lerp(HOUSE.Position, 0) + (HOUSE.Position - E0.Position) * V3(ease(u), u * u, ease(u))) * E0.Rotation:Lerp(HOUSE.Rotation, u) else HOUSE
		end
		sack.at = at
		local T, Z = {}, {}
		local q = osk(t, HIT, 0.34, 17, 5.5) if t < HIT then q = -0.06 * ease((t - LETGO) / 0.3) end
		local stir = hill(t, 3.95, 4.05, OPEN - 0.02, OPEN) * 0.09 * sin(t * 46) -- внутри что-то рвётся наружу
		for _, n in { "Body", "F0", "F1", "F2", "F3", "F4", "F5", "G0", "G1", "G2", "G3", "G4", "G5", "K" } do Z[n] = V3(1 + 0.5 * q + stir, 1 - q - stir * 0.6, 1 + 0.5 * q - stir) end
		-- сплющивается весь мешок от земли, а не каждый лоскут от своей петли
		for n, z in Z do local pv = sack.pivot(n) T[n] = CF(pv * z - pv) end
		if t >= OPEN then
			local u = spring(t, OPEN, 9, 5)
			for i = 0, 5 do
				local a = i * pi / 3 local axis = V3(cos(a), 0, -sin(a)) -- касательная к краю
				local k1 = math.clamp(u * (0.95 + 0.08 * sin(i * 2)), 0, 1.12)
				local rot = CFrame.fromAxisAngle(axis, -0.74 * k1)
				local pf, pg = sack.pivot(`F{i}`), sack.pivot(`G{i}`)
				T[`F{i}`] = rot
				local whole = CF(pf) * rot * CF(pg - pf) * CFrame.fromAxisAngle(axis, -1.97 * spring(t, OPEN + 0.05, 8, 5))
				T[`G{i}`] = CF(-pg) * whole
				-- лопнувшая ткань съёживается и ложится вокруг наседки
				local limp = ease((t - OPEN - 0.28) / 0.35) Z[`G{i}`] = V3(1, 1 - 0.62 * limp, 1) Z[`F{i}`] = V3(1, 1 - 0.3 * limp, 1)
				local pf2 = CF(pf) * rot * CF((pg - pf) * V3(1, 1 - 0.3 * limp, 1)) * CFrame.fromAxisAngle(axis, -1.97 * spring(t, OPEN + 0.05, 8, 5)) T[`G{i}`] = CF(-pg) * pf2
			end
		end
		if t >= OPEN then -- лоскуты проседают в снег: на поляне остаётся только наседка
			local gone = ease((t - OPEN - 0.5) / 0.55)
			sack.at = at * CF(0, -3.2 * gone, 0)
			if gone >= 1 then for n in Z do if n ~= "K" then Z[n] = V3() end end Z.Body = V3() end
		end
		sack.set(T, Z)
		-- узел уходит вверх вместе с верёвкой: она его и развязала
		if t < OPEN then
			knot = at * (sack.pivot("K") * Z.K + V3(0, KN * Z.K.Y, 0))
		else
			local L = ROPE + 2
			local u = ease((t - OPEN) / 0.35)
			local from = HOUSE * V3(0, TOP, 0)
			local down = hook + V3(sin(t * 3) * 0.8 - v.X * 0.06, -L, -v.Z * 0.06)
			knot = from:Lerp(down, u)
			for _, p in sack.parts do if p[2] == "K" then p[1].Size = p[4] p[1].CFrame = CF(knot - V3(0, KN, 0)) * CF(p[3].Position - sack.pivot("K")) * p[3].Rotation end end
		end
		local d = hook - knot rope.Size = V3(0.36, max(0.1, d.Magnitude), 0.36) rope.CFrame = CFrame.lookAt((hook + knot) / 2, hook, V3(1, 0, 0)) * A(pi / 2, 0, 0)
		-- наседка раскладывается: тело пружиной вверх, крылья, хвост веером, труба, голова последней
		local z1 = function(t0) return max(0, spring(t, t0, 13, 5.5)) end
		local b = z1(OPEN + 0.04)
		local thump = osc(t, 6.0, -0.05, 16, 6) + osc(t, 6.35, -0.03, 16, 6) + osc(t, 6.62, -0.035, 15, 5)
		local H, Q = {}, {}
		Q.Body = if t < OPEN + 0.04 then V3(0, 0, 0) else V3(0.55 + 0.45 * min(1.1, spring(t, OPEN, 11, 7)) - thump * 0.6, max(0.05, b) + thump, 0.55 + 0.45 * min(1.1, spring(t, OPEN, 11, 7)) - thump * 0.6)
		local lift = function(n) local pv = hen.pivot(n) return CF(pv * Q.Body - pv) end
		for i, n in { "Wing1", "Wing2" } do local u = z1(OPEN + 0.3 + 0.09 * (i - 1)) local sg = if hen.pivot(n).X > 0 then 1 else -1 Q[n] = V3(1, 1, 1) * min(1, u * 3 + 0.001) H[n] = lift(n) * A(0, 0, -sg * 1.5 * (1 - u)) * A(0, sg * 0.9 * osc(t, OPEN + 0.55, 0.5, 15, 3.5), 0) if t < OPEN + 0.3 + 0.09 * (i - 1) then Q[n] = V3() end end
		do local t0 = OPEN + 0.5 local u = z1(t0) Q.Tail = if t < t0 then V3() else V3(max(0.08, u), min(1, 0.5 + u * 0.5), 1) H.Tail = lift("Tail") * A(1.35 * (1 - u), 0, 0) end
		do local t0 = OPEN + 0.62 local u = z1(t0) Q.Pipe = if t < t0 then V3() else V3(1, max(0.05, u), 1) H.Pipe = lift("Pipe") end
		do local t0 = OPEN + 0.78 local u = z1(t0) Q.Head = if t < t0 then V3() else V3(1, 1, 1) * max(0.1, min(1.15, u)) H.Head = lift("Head") * CF(0, -3.2 * (1 - min(1.2, u)), 0) * A(0.5 * (1 - u), 0.35 * osc(t, 5.7, 1, 5, 1.6), 0) end
		for i, n in { "Nest1", "Nest2" } do local t0 = OPEN + 0.4 + 0.1 * i local u = z1(t0) Q[n] = if t < t0 then V3() else V3(1, 1, 1) * max(0.05, u) end
		hen.set(H, Q)
		-- призрак уступает место настоящему узлу, как только тот встал
		local W = {} local up = { Body = OPEN + 0.12, Wing1 = OPEN + 0.34, Wing2 = OPEN + 0.43, Tail = OPEN + 0.56, Pipe = OPEN + 0.68, Head = OPEN + 0.84, Nest1 = OPEN + 0.54, Nest2 = OPEN + 0.64 }
		-- мешок садится прямо на призрак и вминает его в снег
		local over = (G:Inverse() * at).Position.Y / 15.7
		for n in up do W[n] = if t >= HIT then V3() elseif t < LETGO then V3(1, 1 + 0.012 * sin(t * 3), 1) else V3(1 + 0.35 * (1 - min(1, over)), math.clamp(over, 0.02, 1), 1 + 0.35 * (1 - min(1, over))) end
		local under = {} for n in up do local pv = ghost.pivot(n) under[n] = CF(pv * (W[n].Y > 0 and W[n] or V3(1, 1, 1)) - pv) end
		ghost.set(under, W)
		local fall = 5.4 * ease((t - HIT - 0.42) / 0.16)
		for _, x in board do x[1].CFrame = SIGN * CF(0, osc(t, HIT, 0.35, 20, 6) - fall, 0) * x[2] end
		for i = 8, 10 do if t > HIT + 0.03 + 0.08 * (i - 8) then cells[i].Color = Color3.fromHex("FFC53A") local e = 1 + osc(t, HIT + 0.03 + 0.08 * (i - 8), 0.5, 16, 6) cells[i].Size = V3(0.92, 1.2, 0.3) * e end end
		-- тень накрывает лагерь раньше, чем видно шар
		local f = flight(t)
		local k = 1 - ease((t - 2.0) / 0.9)
		shade.Transparency = 1 - 0.6 * k shade.CFrame = if k < 0.02 then CF(0, -200, 0) else G * CF(f.X * 0.9 + 2, 0.34, 1 + f.Z * 0.12) * A(0, 0, pi / 2)
	end)
	-- звери: сидят в корзине, потом лезут на новую наседку
	local function rider(id, h, x, z, yaw, off, land, how, tx, ty, tz, tyaw, high)
		local f = flight(off) * V3(x, 2, z)
		if how then local to = G:Inverse() * (HOUSE * V3(tx, ty, tz)) if id ~= "frost_mammoth" then tx, tz = to.X, to.Z end end
		local p = runner(id, h, nil, { { 0, f.X, f.Z, yaw = yaw, y = f.Y }, { off, f.X, f.Z, yaw = yaw, y = f.Y }, { land, tx, tz, how, high = high, yaw = tyaw, y = ty, sink = 0.14, set = 0.25 }, { 9, tx, tz, yaw = tyaw, y = ty } })
		p.act.onFoot = nil
		p.post = function(t, at)
			if t >= off then return nil end
			return G * CF(0, 0.05, 0) * s.fly * s.basket * CF(x, 2 + max(0, osc(t, HIT, 0, 1, 1)), z) * A(0, yaw, 0)
		end
		return p
	end
	local lion = rider("sun_lion", 6.2, -1.8, 0.8, 0.1, 5.5, 6.0, "leap", 0, 9.0, 1.6, -0.3, 3.4)
	local bird = rider("moss_shoebill", 6.0, 5.0, -0.2, 0.2, 5.6, 6.35, "fly", 0, 15.7, 7.4, -0.2)
	local bun = rider("frost_jerboa", 3.4, -5.2, -2.4, -0.2, 5.78, 6.32, "leap", 0, 13.7, -3.4, -0.4, 3.0)
	local mam = rider("frost_mammoth", 6.8, 2.0, 0.6, 0.12, 6.0, 6.62, "leap", 11.5, 0, -7, -0.15, 2.4)
	local goat = runner("snow_markhor", 5.4, nil, { { 0, -16, -3, yaw = -2.4 }, { 9, -16, -3, yaw = -2.4 } })
	local function toss(t0, up, long) return function(t) local u = (t - t0) / long return if u > 0 and u < 1 then up * 4 * u * (1 - u) else 0 end end
	local g1, g2 = toss(HIT + 0.03, 2.0, 0.5), toss(6.64, 0.9, 0.32)
	goat.post = function(t, at) return CF(0, g1(t) + g2(t), 0) * at end
	goat.gaze = function(t) return if t < 1.0 then V3(-3, 6, 5) elseif t < HIT then (G:Inverse() * CF(B.mouth().Position)).Position else V3(-3, 9, 2), 1 end
	local m1, m2 = toss(HIT + 0.04, 1.7, 0.46), toss(6.66, 0.7, 0.3)
	man = actor({
		at = { { 0, 18.5, 0, -8.5 }, { 1.0, 18.5, 0, -8.5 }, { 1.6, 18.5, -0.1, -8.5 }, { HIT, 18.5, -0.15, -8.5 }, { HIT + 0.5, 18.5, 0, -8.5 }, { HIT + 0.62, 18.5, -0.55, -8.5 }, { 4.5, 18.5, 0, -8.5 }, { 5.3, 18.5, 0, -8.5 }, { 9, 18.5, 0, -8.5 } },
		hop = function(t) return m1(t) + m2(t) end,
		yaw = { { 0, 128 }, { 9, 128 } },
		chest = { { 0, 0 }, { 0.8, 0 }, { 1.5, 0.32 }, { 2.8, 0.25 }, { 3.2, 0.1 }, { HIT + 0.1, 0 }, { HIT + 0.3, 0.2 }, { HIT + 0.6, -0.25 }, { 4.5, 0.12 }, { 5.2, 0.05 }, { 9, 0.05 } },
		L = { { 0, -1.35, 2.2, -0.3 }, { 1.0, -1.35, 2.2, -0.3 }, { 1.5, -1.1, 5.0, -0.9 }, { 3.0, -1.0, 5.1, -0.9 }, { HIT, -1.5, 3.0, -0.6 }, { HIT + 0.25, -2.6, 5.4, -0.2 }, { HIT + 0.7, -1.7, 2.6, -0.5 }, { 4.9, -1.6, 2.8, -0.6 }, { 5.3, -1.5, 6.4, -0.3 }, { 5.6, -1.5, 5.4, -0.5 }, { 5.9, -1.5, 6.5, -0.3 }, { 6.2, -1.5, 5.4, -0.5 }, { 6.5, -1.5, 6.5, -0.3 }, { 7.2, -1.5, 5.6, -0.4 }, { 7.7, -1.4, 2.4, -0.4 }, { 9, -1.4, 2.3, -0.3 } },
		R = { { 0, 1.35, 2.2, -0.3 }, { HIT, 1.4, 2.6, -0.5 }, { HIT + 0.25, 2.6, 5.4, -0.2 }, { HIT + 0.7, 1.7, 2.6, -0.5 }, { 4.9, 1.6, 2.8, -0.6 }, { 5.3, 1.5, 6.4, -0.3 }, { 5.6, 1.5, 5.4, -0.5 }, { 5.9, 1.5, 6.5, -0.3 }, { 6.2, 1.5, 5.4, -0.5 }, { 6.5, 1.5, 6.5, -0.3 }, { 7.2, 1.5, 5.6, -0.4 }, { 7.7, 1.4, 2.4, -0.4 }, { 9, 1.4, 2.3, -0.3 } },
		FL = { { 0, 19, -9 }, { 9, 19, -9 } }, FR = { { 0, 18, -8 }, { 9, 18, -8 } },
		gaze = function(t) return if t < 0.8 then HOUSE * V3(0, 7, 0) elseif t < LETGO + 0.15 then B.mouth().Position elseif t < 5 then HOUSE * V3(0, 5, 0) else HOUSE * V3(0, 12, 0) end,
	})
	cues = {
		{ HIT, function() FxRec.shake(1.0) for i = 0, 15 do local a = i * pi / 8 snowburst(-3 + sin(a) * 6, 0.4, 5 + cos(a) * 6, 6, 1.7, 17, 45) end end },
		{ OPEN, function() FxRec.shake(0.45) for i = 0, 9 do local a = i * pi / 5 snowburst(-3 + sin(a) * 7, 0.4, 5 + cos(a) * 7, 4, 1.2, 12, 60) end end },
		{ 6.0, function() snowburst(-3, 9.4, 6, 6, 0.7, 6) end }, { 6.62, function() FxRec.shake(0.5) for i = 0, 7 do local a = i * pi / 4 snowburst(11.5 + sin(a) * 2.5, 0.3, -7 + cos(a) * 3, 5, 1.3, 11, 60) end end },
	}
	for i = 0, 9 do table.insert(cues, { 1.6 + 0.12 * i, function() for q = 0, 5 do local a = q * pi / 3 + i snowburst(-3 + sin(a) * (4 + i), 0.3, 4 + cos(a) * (3 + i * 0.7), 2, 1.2, 9, 70) end end }) end
	camera = lens({ { 0, V3(10, 8, -35), V3(3, 9, 2), 58 }, { 0.75, V3(10, 7.4, -35.5), V3(3, 10.5, 2), 60 }, { 1.7, V3(10, 5.4, -38), V3(1.5, 29, 3), 72 }, { 2.8, V3(10, 5, -38.5), V3(1.5, 30, 3), 74 }, { LETGO, V3(10, 5.2, -38), V3(1.5, 28, 3), 72 }, { HIT + 0.05, V3(10, 6.6, -35), V3(2, 10.5, 3), 62 }, { OPEN, V3(9.5, 7.6, -31.5), V3(1.6, 8.8, 3), 60 }, { 5.0, V3(9.2, 8, -31), V3(2, 9.8, 3), 60 }, { 5.6, V3(9.5, 8.2, -34), V3(4.6, 15, 4), 66 }, { 6.6, V3(10, 8.4, -37), V3(7.2, 18.4, 5), 69 }, { 8.6, V3(10.4, 8.2, -37.6), V3(7.4, 18.8, 5), 69 } })
	run(8.5)
end
return tapeOut()
