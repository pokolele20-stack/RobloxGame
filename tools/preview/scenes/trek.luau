-- Походы и стройка лагеря, образец для выбора. SCENE=trek strip.sh sheet_stove | sheet_wheel | camp_now | camp_month | road_now | road_month | go | back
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
-- Окно похода на телефоне, три вида на выбор: scene trek ui_1 (карта), ui_2 (три рюкзака), ui_3 (без окна, у столба).
-- Строки пока здесь; в игру пойдут через L10n сразу на двух языках.
---------------------------------------------------------------------------
if what == "ui" then
	local Ui, PetIcon = mod("Ui"), mod("PetIcon")
	local C, U, O, INK = Ui.C, UDim2.new, UDim2.fromOffset, Ui.INK
	local L, MID = Enum.TextXAlignment.Left, Vector2.new(0.5, 0.5)
	local WORLDS = { { "snow", "Снежная долина", "res_ice", "лёд", 14, "35B6FF" }, { "pine", "Сосновый лес", "res_log", "брёвна", 31, "2FBF5B" }, { "crystal", "Кристальная пещера", "res_crystal", "кристаллы", 9, "9358FF" }, { "desert", "Пустыня", "res_brick", "кирпичи", 22, "FFB02E" }, { "candy", "Сладкая страна", "res_candy", "карамель", 6, "FF62B0" }, { "lava", "Вулкан", "res_coal", "угольки", 0, "FF5A3C" }, { "shroom", "Грибной лес", "res_shroom", "светогрибы", 0, "16B8A6" }, { "space", "Космос", "res_star", "звёзды", 0, "4B46D8" } }
	local function thing(parent, id, x, y, px)
		local rig = Rig.new(id) rig:place(CF())
		return Ui.model(parent, rig, O(x, y), O(px, px))
	end
	local function switch(parent, x, y, h) -- 1 ч или 8 ч, выбранное жёлтое
		Ui.button(parent, "1 ч", O(x, y), O(74, h), C.slate, function() end, { px = 24 })
		Ui.button(parent, "8 ч", O(x + 80, y), O(74, h), C.yellow, function() end, { px = 24 })
	end
	local function map(body)
		local paper = Ui.panel(body, O(-4, -4), O(610, 366), Color3.fromHex("DDF1FF"), nil, "card")
		local AT = { { 78, 268 }, { 206, 282 }, { 330, 258 }, { 470, 272 }, { 520, 130 }, { 384, 96 }, { 236, 106 }, { 92, 92 } }
		for i = 1, #AT - 1 do
			local a, b = AT[i], AT[i + 1]
			for k = 1, 5 do
				local u = (k + 0.5) / 7
				local bend = 16 * sin(u * pi) * (if i % 2 == 0 then 1 else -1)
				Ui.pic(paper, "flat", O(a[1] + (b[1] - a[1]) * u + (if i == 4 then bend else 0), a[2] + (b[2] - a[2]) * u + (if i == 4 then 0 else bend)), O(15, 15), if i < 5 then C.orange else Color3.fromHex("9DBBDD"), MID)
			end
		end
		for i, w in WORLDS do
			local x, y = AT[i][1], AT[i][2]
			local on, shut = i == 5, i > 5
			if on then Ui.panel(paper, O(x, y - 6), O(142, 148), C.yellow, MID, "card") end
			local pic = Ui.sticker(paper, "w_" .. w[1], O(x, y - 22), O(104, 104))
			if shut then pic.ImageColor3 = Color3.fromHex("5E7396") end
			if shut then Ui.pic(paper, "bolt", O(x - 34, y + 42), O(22, 22), INK, MID) Ui.text(paper, ({ "6 млрд", "50 млрд", "500 млрд" })[i - 5], O(x - 18, y + 28), O(90, 28), 19, { color = INK, align = L })
			else thing(paper, w[3], x - 24, y + 40, 44) Ui.text(paper, tostring(w[5]), O(x, y + 24), O(60, 32), 26, { color = INK, align = L }) end
		end
		local card = Ui.panel(body, O(618, -4), O(366, 366), C.pink, nil, "card")
		Ui.text(card, "Сладкая страна", O(16, 8), O(334, 36), 30)
		for i, q in { { "storm_wolf.normal", 10 }, { "moss_shoebill.normal", 10 }, { nil } } do
			local x = 66 + (i - 1) * 117
			local f = Ui.panel(card, O(x, 108), O(110, 118), if q[1] then C.violet else Color3.fromHex("C23A85"), MID, "card")
			if q[1] then PetIcon.pet(f, string.split(q[1], ".")[1], "normal", U(0.5, 0, 0, 44), O(92, 92)) Ui.text(f, "+" .. q[2], O(0, 76), O(110, 32), 25) else Ui.text(f, "+", O(0, 0), O(110, 100), 60) end
		end
		thing(card, "res_candy", 118, 216, 96)
		Ui.text(card, "+20", O(166, 192), O(150, 50), 46, { align = L, color = C.yellow })
		switch(card, 18, 288, 58)
		Ui.button(card, "В путь", O(184, 280), O(166, 70), C.green, function() end, { px = 32 })
	end
	local function packs(body)
		local ROW = {
			{ pet = "storm_wolf", w = 5, n = 10, left = 0.62, text = "ещё 3 ч", color = C.pink },
			{ pet = "frost_jerboa", w = 1, n = 14, done = true, color = Color3.fromHex("35B6FF") },
			{ pet = "moss_shoebill", w = 2, n = 14, free = true, color = C.leaf },
		}
		for i, q in ROW do
			local w = WORLDS[q.w]
			local f = Ui.panel(body, O(-4 + (i - 1) * 332, -4), O(324, 276), q.color, nil, "card")
			PetIcon.pet(f, q.pet, "normal", O(88, 92), O(172, 172))
			thing(f, if q.done then "pack_full" else "pack_go", 40, 158, 84)
			thing(f, w[3], 210, 96, 104)
			Ui.text(f, "+" .. q.n, O(166, 140), O(150, 46), 42, { color = C.yellow })
			Ui.text(f, w[2], O(168, 10), O(148, 48), 21, { wrap = true })
			if q.done then Ui.button(f, "Забрать", O(16, 196), O(292, 64), C.yellow, function() end, { px = 32 })
			elseif q.free then Ui.button(f, "Куда", O(16, 200), O(112, 58), C.slate, function() end, { px = 26 }) Ui.button(f, "В путь", O(134, 196), O(174, 64), C.green, function() end, { px = 30 })
			else
				local _, fill = Ui.bar(f, O(20, 236), O(284, 20), C.yellow) fill.Size = UDim2.fromScale(q.left, 1)
				Ui.text(f, q.text, O(20, 200), O(284, 34), 27)
			end
		end
		local strip = Ui.panel(body, O(-4, 280), O(638, 80), Color3.fromHex("DDF1FF"), nil, "plank")
		for i, w in WORLDS do
			local x = 42 + (i - 1) * 78
			local v = thing(strip, w[3], x, 27, 50)
			if i > 5 then v.ImageColor3 = INK v.ImageTransparency = 0.35 end
			if i <= 5 then Ui.text(strip, tostring(w[5]), O(x - 34, 44), O(68, 28), 23, { color = INK }) end
		end
		switch(body, 648, 288, 62)
		Ui.button(body, "Всех", O(812, 282), O(168, 74), C.green, function() end, { px = 36 })
	end
	if one == "1" or one == "2" then
		Windows.add("Походы", "backpack", C.blue, Color3.fromHex("FFB02E"), if one == "1" then map else packs)
		Windows.open("Походы")
		for _ = 1, 3 do frame(1 / 30, true) end
		-- Наклейки рюкзака ещё нет: в шапку ставим саму вещь.
		local cap = nil for _, o in gui:GetDescendants() do if o.Name == "Title" and o:GetAttribute("Text") == "Походы" then cap = o end end
		if cap then thing(cap.Parent, "pack_go", cap.Position.X.Offset - 54, 40, 92) end
		shot("trek_ui_" .. one, "gui")
		return done()
	end
	-- Без окна: игрок стоит у столба, питомцы ждут, внизу полоса миров.
	bluff() solid("trail_3", -5.6, 15, 190)
	rest("storm_wolf", 7.2, 7.4, 0.05, 10, 25, "idle", "pack_go") rest("frost_jerboa", 4.2, 1.4, 0.05, 8.2, 25, "idle", "pack_go") rest("moss_shoebill", 6.4, -10.5, 0.05, 10, -25, "idle")
	person3(-3.6, 0.05, 2.2, 195)
	for _ = 1, 3 do frame(1 / 30, true) end
	for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	look(V3(-1.2, 6.2, -12.5), V3(-1.0, 1.9, 10), 54) Rig.flush()
	local _, safe = Ui.screen("Trek", 9) Ui.fit()
	local k = (safe.Parent:FindFirstChildWhichIsA("UIScale", true) or safe:FindFirstAncestorOfClass("ScreenGui"):FindFirstChildWhichIsA("UIScale", true)).Scale
	local base = Ui.box(safe, O(0, -58 / k), O(1000, 462)) Ui.scale(base, 0.844 / k)
	for i, q in { { 322, 44, "+10" }, { 474, 112, "+10" }, { 790, 70, "+10" } } do
		local f = Ui.panel(base, O(q[1], q[2]), O(112, 56), if i < 3 then C.green else C.slate, MID, "plank")
		Ui.text(f, q[3], O(8, 0), O(56, 48), 27) thing(f, "res_candy", 82, 24, 46)
	end
	for i, w in WORLDS do
		local x = 12 + (i - 1) * 82
		local f = Ui.panel(base, O(x, if i == 5 then 356 else 366), O(78, if i == 5 then 98 else 88), if i == 5 then C.yellow elseif i > 5 then Color3.fromHex("5E7396") else Color3.fromHex(w[6]), nil, "card")
		local pic = Ui.sticker(f, "w_" .. w[1], U(0.5, 0, 0, 34), O(70, 70)) if i > 5 then pic.ImageColor3 = Color3.fromHex("3C4C6E") end
		if i <= 5 then Ui.text(f, tostring(w[5]), U(0, 0, 1, -36), O(78, 28), 22, if i == 5 then { color = INK } else nil) end
	end
	switch(base, 676, 384, 62)
	Ui.button(base, "В путь", O(840, 376), O(150, 76), C.green, function() end, { px = 32 })
	shot("trek_ui_3")
	return done()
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
			feet[side] = { at = (G * CF(f.X, 0.05 + up + f.Z * 0, f.Y)).Position, yaw = yawG + yaw - s * 0.14, roll = 0, seat = seat }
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
if what == "go" or what == "back" then
	bluff()
	solid("stove_1", 22, 8, 0) solid("stake", -20, 10, 10) solid("trail_1", -7.5, 20, 200)
	for _, q in { { -30, 25 }, { 30, 27 } } do solid("snow_a", q[1], q[2], 0, 0.8) end
	for _ = 1, 20 do frame(1 / 30, true) end
end
if what == "go" then
	-- Уход. Главный миг: рюкзак больше зайчика, он гордо встал и опрокинулся на спину, лапы в воздухе.
	local J, SLAM, BITE, DOWN = V3(0.6, 0, 10.6), 2.86, 4.95, 6.05
	local wolf = runner("storm_wolf", 7.6, "pack_go", { { 0, 8.6, 15.5, yaw = 0.55 }, { 3.55, 8.6, 15.5, yaw = 0.7 }, { 4.55, 5.4, 13.1, "walk", yaw = 1.45 }, { 6.35, 5.4, 13.1, yaw = 1.45 }, { 7.4, 4.6, 16.5, "walk", yaw = 2.9 }, { 10.6, 4.4, 39, "walk", yaw = 3.14 } },
		{ { "tilt", 2.95, 1.1, 1, 1 }, { "look", 6.5, 0.9, 1, -1 } },
		{ { 0, {} }, { 4.3, {} }, { 4.8, { neck = -0.95, head = 0.2, lift = -0.05, pitch = -0.1 } }, { 4.95, { neck = -1.0, head = 0.25, lift = -0.06, pitch = -0.1, jaw = -0.2 } }, { 5.35, { neck = 0.6, head = -0.15, pitch = 0.1 } }, { 5.7, { neck = 0.55, head = -0.2, pitch = 0.1 } }, { 6.02, { neck = -0.62, head = 0.1, pitch = -0.06, lift = -0.03 } }, { 6.45, {} } })
	wolf.gaze = function(t) if t < 6.5 then return V3(J.X, if t < 2.8 then 3 else 1.6, J.Z), 0.9 end return nil end
	local bird = runner("moss_shoebill", 6.6, "pack_go", { { 0, -9.5, 15, yaw = -0.6 }, { 6.7, -9.5, 15, yaw = -0.7 }, { 7.5, -8.4, 17.5, "walk", yaw = -2.9 }, { 10.6, -5.4, 38, "walk", yaw = -3.1 } }, { { "tilt", 3.2, 1.6, 1, -1 } })
	bird.gaze = function(t) if t < 6.6 then return V3(J.X, 2, J.Z), 0.8 end return nil end
	local bun = runner("frost_jerboa", 4.0, "pack_go", {
		{ 0, J.X, J.Z, yaw = 0.25 }, { 0.12, J.X, J.Z, yaw = 0.25 }, { 0.42, J.X, J.Z, "leap", high = 0.8, yaw = 0.25, sink = 0.1, set = 0.12 }, { 0.6, J.X, J.Z, yaw = 0.25 }, { 0.9, J.X, J.Z, "leap", high = 1.0, yaw = 0.25, sink = 0.1, set = 0.12 },
		{ 1.26, J.X, J.Z, yaw = 0.25 }, { 1.84, J.X, J.Z + 0.2, "leap", high = 3.4, yaw = 0.15, sink = 0.2, set = 0.3 }, { 2.0, J.X, J.Z + 0.2, yaw = 0.15 }, { 2.28, J.X, J.Z + 0.2, "leap", high = 0.5, yaw = 1.3, sink = 0.08, set = 0.1 }, { 6.3, J.X, J.Z + 0.2, yaw = 1.3 },
		{ 6.32, 0.9, 12.4, yaw = 3.0 }, { 6.55, 0.9, 12.4, yaw = 3.0 }, { 7.15, 0.9, 12.4, yaw = 6.28 - 0.35 }, { 7.95, 0.9, 12.4, yaw = 6.28 - 0.35 }, { 8.35, 0.9, 12.6, yaw = 9.42 }, { 10.6, 0.2, 36, "run", yaw = 9.42 } },
		{ { "shake", 6.35, 0.75, 0.8 }, { "bow", 7.25, 0.7, 0.9 } })
	bun.gaze = function(t) if t < 1.2 then return V3(-3, 4.4, 4), 1 end return nil end
	bun.bare = true
	local FALL = { { 0, 0, 0 }, { 2.28, 0, 0 }, { 2.42, -0.1, 0 }, { 2.56, 0.2, 0 }, { 2.7, 0.6, 0.15 }, { SLAM, 1.78, 1.74, snap = true }, { 2.98, 1.62, 2.0 }, { 3.12, 1.78, 1.71 }, { 3.6, 1.7, 1.74 }, { 4.9, 1.75, 1.74 } }
	local mouth = function() return wolf.rig:node("Head") * CF(0, -0.35 * wolf.rig.scale, -2.35 * wolf.rig.scale) end
	bun.post = function(t, at)
		local s = bun.rig.scale
		local ang, up = Puppet.at(FALL, t)
		if t > 2.4 and t < DOWN then
			local kick = hill(t, SLAM - 0.15, SLAM + 0.1, 4.6, 5.0)
			local hang = hill(t, 4.95, 5.2, 5.85, DOWN)
			local w = t * 21
			for i, n in { "L", "R" } do
				local g = if i == 1 then 0 else pi
				node(bun, "LegB" .. n .. "1", 0.55 * kick + (0.5 * kick + 0.5 * hang) * sin(w * (1 - 0.35 * hang) + g), 0, 0.35 * kick * (i * 2 - 3)) node(bun, "LegB" .. n .. "2", -0.5 * kick + 0.7 * kick * sin(w + g + 1), 0, 0)
				node(bun, "Arm" .. n .. "1", -0.7 * kick + 0.55 * kick * sin(w * 1.1 + g + 0.6) + 0.5 * hang, 0, (i * 2 - 3) * (1.2 * kick + 0.5 * hang)) 
				node(bun, "Ear" .. n .. "1", -0.5 * kick + 0.25 * kick * sin(w * 0.5 + g) - 0.2 * hang, 0, (i * 2 - 3) * (0.7 * kick)) node(bun, "Ear" .. n .. "2", -0.4 * kick, 0, (i * 2 - 3) * 0.3 * kick)
			end
			node(bun, "Head", 0.35 * kick + 0.1 * sin(w * 0.5) * kick, 0.35 * kick * sin(t * 5), 0) node(bun, "Jaw", -0.45 * kick, 0, 0)
			local roll = 0.2 * kick * sin(t * 9)
			local lie = at * CF(0, up, 0.35) * A(ang, 0, roll) * CF(0, 0, -0.35)
			if t < BITE then return lie end
			-- Волк держит рюкзак за верх: зайчик висит под ним и перебирает лапами.
			local top = CF(bun.rig.nodes[bun.rig.index.Chest].home or V3()) * CF(BACK.frost_jerboa[1] * s) * A(BACK.frost_jerboa[2], 0, 0) * CF(0, 2.1 * s * BACK.frost_jerboa[3], 0)
			local grip = mouth().Position
			local face = G * A(0, 1.3 + (3.0 - 1.3) * ease((t - 5.1) / 0.7), 0)
			local swing = 0.35 * hang * sin((t - 5.0) * 8) * exp(-(t - 5.0) * 1.2)
			local hung = CF(grip) * face.Rotation * A(-0.15 + swing, 0, swing * 0.5) * CF(top.Position):Inverse()
			local low = (G:Inverse() * hung).Position.Y -- не ниже снега
			hung = hung + V3(0, max(0, 0.9 - low), 0)
			local u = ease((t - BITE) / 0.3)
			local v = ease((t - (DOWN - 0.16)) / 0.16)
			local foot = G * CF(0.9, 0, 12.4) * A(0, 3.0, 0)
			return lie:Lerp(hung, u):Lerp(foot, v)
		elseif t >= DOWN and t < 6.34 then
			return G * CF(0.9, 0, 12.4) * A(0, 3.0, 0)
		elseif t >= 7.2 and t < 8.3 then -- лапа к уху: понял
			local k = hill(t, 7.3, 7.5, 7.95, 8.2)
			node(bun, "ArmR1", 2.5 * k, 0, 0.7 * k) node(bun, "ArmR2", 0.7 * k, 0, 0)
		elseif t > 1.2 and t < 1.7 then
			local k = hill(t, 1.25, 1.45, 1.55, 1.75)
			node(bun, "ArmL1", 2.4 * k, 0, -0.6 * k) node(bun, "ArmR1", 2.4 * k, 0, 0.6 * k)
		end
		return nil
	end
	man = actor({
		at = { { 0, -3.4, 0, 4.2 }, { 0.3, -3.4, -0.1, 4.2 }, { 0.72, -3.45, -0.55, 4.1 }, { 0.98, -3.3, 0.02, 4.45 }, { 1.4, -3.35, -0.05, 4.3 }, { 2.7, -3.35, -0.05, 4.3 }, { 2.95, -3.5, -0.3, 4.1, snap = true }, { 3.3, -3.4, -0.18, 4.25 }, { 4.6, -3.4, -0.12, 4.3 }, { 6.5, -3.4, -0.05, 4.3 }, { 10.6, -3.4, -0.05, 4.3 } },
		yaw = { { 0, 212 }, { 6.6, 212 }, { 7.6, 200 }, { 10.6, 186 } },
		chest = { { 0, -0.05 }, { 0.72, -0.5 }, { 0.98, 0.2, snap = true }, { 1.4, 0.02 }, { 2.7, -0.05 }, { 2.95, 0.22, snap = true }, { 3.4, -0.25 }, { 4.8, -0.2 }, { 5.6, 0 }, { 10.6, 0.05 } },
		L = { { 0, -0.95, 2.9, -1.35 }, { 0.3, -0.95, 2.8, -1.35 }, { 0.72, -0.9, 1.6, -0.9 }, { 0.98, -0.95, 5.0, -1.7, snap = true }, { 1.3, -1.2, 4.4, -1.4 }, { 1.9, -1.35, 2.2, -0.5 }, { 2.75, -1.35, 2.2, -0.5 }, { 3.0, -0.95, 5.15, -0.45, snap = true }, { 4.3, -0.9, 5.05, -0.5 }, { 4.9, -1.3, 2.4, -0.6 }, { 6.4, -1.35, 2.1, -0.3 }, { 10.6, -1.35, 2.1, -0.3 } },
		R = { { 0, 0.95, 2.9, -1.35 }, { 0.3, 0.95, 2.8, -1.35 }, { 0.72, 0.9, 1.6, -0.9 }, { 0.98, 0.95, 5.0, -1.7, snap = true }, { 1.3, 1.2, 4.4, -1.4 }, { 1.9, 1.35, 2.2, -0.5 }, { 2.75, 1.35, 2.2, -0.5 }, { 3.0, 0.95, 5.15, -0.45, snap = true }, { 4.3, 0.9, 5.05, -0.5 }, { 4.9, 1.3, 2.4, -0.6 }, { 7.2, 1.35, 2.1, -0.3 }, { 7.7, 1.7, 5.9, -0.6 }, { 8.0, 2.4, 5.7, -0.5 }, { 8.3, 1.2, 6.1, -0.5 }, { 8.6, 2.4, 5.7, -0.5 }, { 8.9, 1.2, 6.1, -0.5 }, { 9.2, 2.4, 5.7, -0.5 }, { 9.5, 1.2, 6.1, -0.5 }, { 10.6, 1.8, 6.0, -0.5 } },
		FL = { { 0, -2.75, 4.7 }, { 10.6, -2.75, 4.7 } }, FR = { { 0, -3.95, 4.0 }, { 10.6, -3.95, 4.0 } },
		gaze = function(t) return (if t < 6.4 then bun.at * V3(0, 2, 0) else (G * CF(0.6, 3, 24)).Position) end,
	})
	local HAND = function() return man.flat * CF(0, key(man.w.L, T).Y - 0.75, key(man.w.L, T).Z - 0.55) end
	table.insert(after, function(t)
		local b = BACK.frost_jerboa
		local on = bun.rig:node("Chest") * CF(b[1] * bun.rig.scale) * A(b[2], 0, 0)
		if t <= 0.98 then bun.pack:place(HAND() * A(0, pi, 0) * CF(0, -0.6, 0)) bun.from = HAND() * A(0, pi, 0) * CF(0, -0.6, 0)
		elseif t < 1.58 then
			local u = (t - 0.98) / 0.6
			local pos = bun.from.Position:Lerp(on.Position, u) + V3(0, 9 * u * (1 - u), 0)
			bun.pack:place(CF(pos) * bun.from.Rotation:Lerp(on.Rotation, ease(u)) * A(-2 * pi * u, 0, 0))
		else bun.pack:place(on) end
	end)
	cues = { { 1.84, function() snowburst(J.X, 0.2, J.Z, 10, 0.7, 7) end }, { SLAM, function() snowburst(J.X + 1.9, 0.3, J.Z - 0.2, 34, 1.5, 15, 88) FxRec.shake(0.5) end }, { 3.12, function() snowburst(J.X + 1.9, 0.2, J.Z - 0.2, 8, 0.8, 6) end }, { 6.06, function() snowburst(0.9, 0.2, 12.4, 10, 0.7, 6) end } }
	camera = lens({ { 0, V3(5.2, 5.4, -3.6), V3(-0.8, 3.2, 9), 50 }, { 0.9, V3(5.2, 5.0, -3.4), V3(-0.4, 3.6, 9), 50 }, { 1.7, V3(5.0, 3.6, -1.8), V3(0.2, 3.3, 10), 48 }, { 2.6, V3(2.2, 3.0, 0.4), V3(0.7, 2.7, 10.6), 42 }, { 3.0, V3(1.8, 3.4, 1.0), V3(3.1, 2.3, 10.8), 34 }, { 4.1, V3(1.5, 3.2, 1.4), V3(3.2, 2.5, 10.8), 36 }, { 5.0, V3(3.2, 3.2, -1.6), V3(2.0, 3.2, 11.5), 52 }, { 6.2, V3(1.8, 3.8, -2.4), V3(1.2, 3.2, 12), 54 }, { 7.6, V3(0.6, 5.4, -4.6), V3(0.2, 4.0, 14), 60 }, { 10.6, V3(-0.6, 8.2, -7.5), V3(-0.6, 8.5, 22), 66 } })
	run(10.4)
end
if what == "back" then
	-- Возвращение. Главный миг: волк тормозит, рюкзаки по инерции вываливают добычу, и игрок стоит в ней по шею.
	local HIT, POP, HOME = 3.15, 5.95, V3(0, 0, 3)
	local rng = Random.new(7)
	local wolf = runner("storm_wolf", 7.6, "pack_full", { { 0, 6, 47, yaw = 0 }, { 1.45, 6, 47, yaw = 0 }, { 1.7, 5.6, 33, "run", yaw = 0.05 }, { 2.05, 5.0, 25, "leap", high = 3.2, yaw = 0.1 }, { 2.5, 4.2, 16.5, "run", yaw = 0.15 }, { 3.2, 3.6, 11, "slide", yaw = 0.3 }, { 9.4, 3.6, 11, yaw = 0.3 } },
		{ { "crouch", 2.45, 1.0, 1.2 }, { "tilt", 4.5, 1.2, 1, 1 }, { "howl", 6.9, 1.9, 1 } })
	local bird = runner("moss_shoebill", 6.6, "pack_full", { { 0, -7, 47, yaw = 0 }, { 1.65, -7, 47, yaw = 0 }, { 1.95, -7, 33, "run", yaw = 0 }, { 2.7, -8.6, 14, "run", yaw = 0.2 }, { 3.35, -9.4, 7.4, "slide", yaw = -0.8 }, { 9.4, -9.4, 7.4, yaw = -0.9 } }, { { "shake", 3.8, 0.8, 1 }, { "tilt", 4.9, 1.0, 1, -1 } })
	local bun = runner("frost_jerboa", 4.0, "pack_full", { { 0, 0.5, 47, yaw = 0 }, { 1.2, 0.5, 47, yaw = 0 }, { 1.45, 0.5, 33, "run", yaw = 0 }, { 1.9, 0.6, 22, "leap", high = 5, yaw = 0 }, { 2.45, 0.4, 11, "run", yaw = 0 }, { 2.95, 0.1, 5.2, "leap", high = 3.6, y = 1.7, yaw = 0 }, { 3.6, 0, 4.2, "fly", y = 0.6, yaw = 0 }, { 9.4, 0, 4.2, y = 0.6, yaw = 0 } })
	local all = { wolf, bird, bun }
	local eye = function(t) return if t > 3.6 then V3(0, 5, 3) else V3(0, 4, 4) end
	wolf.gaze = function(t) if t > 6.8 then return nil end return eye(t), 0.9 end
	bird.gaze = function(t) return eye(t), 0.8 end
	for _, p in all do p.light = Rig.new("pack_go") p.light = Rig.new("pack_go", p.light.height * p.rig.scale * BACK[p.id][3]) p.light:place(CF(0, -300, 0)) end
	local headTop = function() return man.flat.Position.Y - G.Position.Y end
	-- Зайчик выныривает на макушку игрока со звездой над головой.
	local star = Rig.new("res_star") star = Rig.new("res_star", 2.3) star:place(CF(0, -300, 0))
	local SEAT = V3(0, 4.35, 3)
	bun.post = function(t, at)
		if t < 3.7 then
			local k = hill(t, 2.5, 2.8, 3.6, 3.7)
			node(bun, "ArmL1", 1.7 * k, 0, -0.7 * k) node(bun, "ArmR1", 1.7 * k, 0, 0.7 * k)
			return nil
		end
		local y, sq = Puppet.at({ { 3.7, 0, 0 }, { POP - 0.05, 0.4, 0 }, { POP + 0.25, 7.6, 0 }, { POP + 0.5, SEAT.Y, 1, snap = true }, { POP + 0.62, SEAT.Y - 0.35, 1 }, { POP + 0.9, SEAT.Y, 0 }, { 9.4, SEAT.Y, 0 } }, t)
		local spin = -0.9 - 2 * pi * (1 - ease((t - POP) / 0.5))
		local hold = ease((t - POP) / 0.15)
		local bob = 0.12 * sin((t - POP) * 9) * hill(t, 6.6, 6.9, 9, 9.4)
		node(bun, "ArmL1", 2.6 * hold, 0, -0.35 * hold) node(bun, "ArmR1", 2.6 * hold, 0, 0.35 * hold)
		node(bun, "LegBL1", 0.9 * hold, 0, 0) node(bun, "LegBR1", 0.9 * hold, 0, 0)
		return G * CF(SEAT.X, y - (if t < POP - 0.05 then 0.5 else 0) + bob, SEAT.Z) * A(0, spin, 0)
	end
	bun.bare = false
	table.insert(after, function(t)
		if t >= POP - 0.25 then star:place(bun.at * CF(0, 3.35, -1.0) * A(0, 0.4 * sin(t * 3), 0.12 * sin(t * 5))) end
		for _, p in all do
			local gone = t > (if p == bun then 3.3 else 3.45)
			if gone and not p.bare then p.bare = true p.pack:place(CF(0, -300, 0)) end
			if p.bare then
				local b = BACK[p.id]
				if p == bun then p.light:place(CF(0, -300, 0)) else p.light:place(p.rig:node("Chest") * CF(b[1] * p.rig.scale) * A(b[2], 0, 0)) end
			end
		end
	end)
	-- Куча: кольца вокруг игрока, снизу вверх. Каждая вещь летит из рюкзака по дуге и ложится на своё место.
	local KIND = { "res_ice", "res_log", "res_crystal", "res_brick", "res_candy", "res_coal", "res_shroom", "res_star" }
	local loot = {}
	local function thing(x, y, z, land, from, size)
		local id = KIND[#loot % #KIND + 1]
		local rig = Rig.new(id) rig = Rig.new(id, rig.height * size)
		rig:place(CF(0, -300, 0))
		table.insert(loot, { rig = rig, to = V3(x, y, z), land = land, fly = rng:NextNumber(0.42, 0.6), from = from, turn = A(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 6.2), rng:NextNumber(-0.7, 0.7)), axis = rng:NextUnitVector(), spin = rng:NextNumber(5, 11), h = rig.height })
	end
	local one0 = Rig.new("res_brick") print("кирпич", one0.height) one0:place(CF(0, -300, 0))
	local rings = { { 4.9, 0.1, 15 }, { 3.8, 0.5, 13 }, { 3.5, 1.3, 11 }, { 2.8, 1.8, 10 }, { 2.2, 2.35, 8 } }
	for k, q in rings do
		for i = 1, q[3] do
			local a = 2 * pi * (i + 0.5 * (k % 2)) / q[3] + rng:NextNumber(-0.12, 0.12)
			local d = q[1] + rng:NextNumber(-0.25, 0.25)
			thing(HOME.X + d * sin(a), q[2] + rng:NextNumber(-0.1, 0.15), HOME.Z + d * cos(a), HIT - 0.12 + 0.95 * (k - 1 + rng:NextNumber(0, 1)) / #rings, if i % 5 == 0 then bun elseif i % 5 < 3 then wolf else bird, rng:NextNumber(0.95, 1.25))
		end
	end
	for i = 1, 9 do local a = rng:NextNumber(0, 6.2) thing(HOME.X + 7.2 * sin(a), 0.05, HOME.Z + 6.6 * cos(a) - 0.5, HIT + rng:NextNumber(0.1, 0.8), if i % 2 == 0 then wolf else bird, 1) end
	KIND = { "res_candy" }
	local last = nil
	thing(0, 5.2, 3, 4.95, wolf, 1.1) last = loot[#loot]
	table.insert(after, function(t)
		for _, o in loot do
			local t0 = o.land - o.fly
			if o == last then t0 = o.land - 1.15 end
			if t >= t0 and not o.start then
				local pack = if o.from.bare then o.from.light else o.from.pack
				o.start = if o == last then G * V3(1.4, 17, 5.5) else (o.from.rig:node("Chest") * CF(V3(rng:NextNumber(-0.6, 0.6), 1.6, 0) * o.from.rig.scale)).Position
			end
			if not o.start then continue end
			local to = G * o.to
			local u = (t - t0) / (o.land - t0)
			if u < 1 then
				local arc = if o == last then 0 else 7.5
				local fall = if o == last then u * u else u
				o.rig:place(CF(o.start:Lerp(to, fall) + V3(0, arc * u * (1 - u), 0)) * CFrame.fromAxisAngle(o.axis, (1 - u) * o.spin) * o.turn)
			else
				if not o.done then o.done = true if rng:NextNumber() < 0.35 then snowburst(o.to.X, max(o.to.Y, 0.1), o.to.Z, 3, 0.7, 7) end end
				local w = t - o.land
				local y = 0.45 * abs(sin(w * 13)) * exp(-w * 7) -- отскок
				if o == last then -- стукнула по макушке и скатилась
					local v = min(1, w / 0.55)
					local e = V3(-3.9, 0.9, 1.0):Lerp(V3(), 0)
					o.rig:place(CF(to:Lerp(G * e, v) + V3(0, 9 * v * (1 - v), 0)) * CFrame.fromAxisAngle(o.axis, v * 7) * o.turn)
					continue
				end
				if o.to.Y > 2.2 and t > POP - 0.1 then -- зайчик раздвинул верх
					local v = min(1, (t - POP + 0.1) / 0.6)
					local out = V3(o.to.X, 0, o.to.Z - 3).Unit * 1.1 * v
					y = -0.5 * v + 5 * v * (1 - v)
					o.rig:place(CF(to + V3(out.X, y, out.Z)) * A(v * 1.5, 0, v) * o.turn)
					continue
				end
				local sag = -0.12 * ease((t - 4.1) / 0.3) * (o.to.Y / 3)
				o.rig:place(CF(to + V3(0, y + sag, 0)) * o.turn)
			end
		end
	end)
	man = actor({
		at = { { 0, 0, 0, 3 }, { 2.4, 0, 0, 3 }, { 2.75, 0, -0.35, 3.1 }, { 3.0, 0, -0.1, 2.7, snap = true }, { 3.3, 0, -0.35, 2.4 }, { 3.7, 0, -0.15, 3 }, { 4.95, 0, -0.1, 3 }, { 5.03, 0, -0.35, 3, snap = true }, { 5.3, 0, -0.1, 3 }, { POP + 0.5, 0, 0, 3 }, { POP + 0.62, 0, -0.4, 3, snap = true }, { POP + 0.95, 0, -0.05, 3 }, { 9.4, 0, -0.05, 3 } },
		yaw = { { 0, 190 }, { 2.9, 190 }, { 3.6, 309 }, { 9.4, 309 } },
		chest = { { 0, 0.05 }, { 1.4, 0.12 }, { 2.75, -0.15 }, { 3.0, 0.35, snap = true }, { 3.5, -0.1 }, { 9.4, 0 } },
		L = { { 0, -1.4, 2.2, -0.4 }, { 1.5, -1.4, 2.2, -0.4 }, { 1.85, -1.9, 5.8, -0.6 }, { 2.4, -1.7, 5.4, -0.9 }, { 2.75, -1.3, 3.6, -1.5 }, { 3.0, -0.8, 3.5, -1.4 }, { 3.2, -1.9, 4.9, -0.8, snap = true }, { 3.8, -1.3, 2.2, -0.6 }, { 6.9, -1.3, 2.2, -0.6 }, { 7.3, -1.9, 6.0, -0.3 }, { 7.7, -1.5, 5.6, -0.5 }, { 8.1, -1.9, 6.0, -0.3 }, { 8.5, -1.5, 5.6, -0.5 }, { 9.4, -1.9, 6.0, -0.3 } },
		R = { { 0, 0.5, 4.75, -0.95 }, { 1.4, 0.5, 4.75, -0.95 }, { 1.85, 1.9, 5.8, -0.6 }, { 2.4, 1.7, 5.4, -0.9 }, { 2.75, 1.3, 3.6, -1.5 }, { 3.0, 0.8, 3.5, -1.4 }, { 3.2, 1.9, 4.9, -0.8, snap = true }, { 3.8, 1.3, 2.2, -0.6 }, { 6.9, 1.3, 2.2, -0.6 }, { 7.3, 1.9, 6.0, -0.3 }, { 7.7, 1.5, 5.6, -0.5 }, { 8.1, 1.9, 6.0, -0.3 }, { 8.5, 1.5, 5.6, -0.5 }, { 9.4, 1.9, 6.0, -0.3 } },
		FL = { { 0, 0.55, 2.8 }, { 9.4, 0.55, 2.8 } }, FR = { { 0, -0.55, 3.2 }, { 9.4, -0.55, 3.2 } },
		gaze = function(t)
			if t < 1.5 then return (G * CF(1, 3, 30)).Position elseif t < 3.2 then return bun.at * V3(0, 2.4, 0) elseif t < 5.0 then return (G * CF(8, 4.6, -4)).Position elseif t < POP + 0.2 then return (G * CF(-4, 3.4, 0)).Position end
			return (G * CF(5, 9, -2)).Position
		end,
	})
	cues = { { HIT, function() FxRec.shake(0.7) snowburst(0, 1, 3, 26, 1.6, 15, 90) end }, { 3.45, function() snowburst(0, 0.4, 3, 20, 1.5, 12, 90) end }, { 1.72, function() snowburst(5.6, 0.3, 30, 24, 1.8, 14, 70) end }, { POP, function() snowburst(0, 4.4, 3, 16, 1.0, 12, 60) end },
		{ POP + 0.3, function() FxRec.burst(star.nodes and bun.at * CF(0, 4.2, -1) or G, 26, { color = Color3.fromHex("FFE36B"), color2 = Color3.fromHex("FFFFFF"), size = 0.7, life = 0.8, speed = 11, gravity = 14, spread = 180 }) end } }
	for i = 0, 11 do table.insert(cues, { 0.1 + 0.13 * i, function() local k = i / 11 for _, x in { -6, 0.5, 6 } do snowburst(x + rng:NextNumber(-2, 2), -1.4, 33, math.ceil(3 + 5 * k), 1.6 + 1.4 * k, 6 + 9 * k, 50) end if i > 4 then FxRec.shake(0.08 + 0.12 * k) end end }) end
	for i = 0, 7 do table.insert(cues, { 2.5 + 0.08 * i, function() local q = G:Inverse() * wolf.at snowburst(q.X, 0.3, q.Z - 2, 7, 1.3, 13, 60) local w = G:Inverse() * bird.at snowburst(w.X, 0.3, w.Z - 1, 4, 1.0, 9, 60) end }) end
	camera = lens({ { 0, V3(8.0, 4.0, -7), V3(-0.5, 4.6, 14), 50 }, { 1.6, V3(7.6, 3.8, -6.2), V3(0, 4.6, 14), 48 }, { 2.6, V3(8.0, 3.8, -5.6), V3(0.8, 4.0, 8), 54 }, { 3.2, V3(8.4, 4.0, -5.4), V3(0.6, 3.4, 5), 54 }, { 4.4, V3(8.0, 6.4, -5.0), V3(0, 3.7, 3.6), 48 }, { 5.7, V3(7.5, 6.3, -4.6), V3(0, 3.9, 3.4), 46 }, { 6.6, V3(8.8, 6.3, -6.2), V3(0, 5.0, 4), 54 }, { 9.4, V3(9.8, 6.8, -7.4), V3(-0.4, 5.0, 4.6), 54 } })
	run(8.9)
end
return tapeOut()
