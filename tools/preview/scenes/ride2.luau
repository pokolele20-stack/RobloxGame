-- Варианты новой езды (docs/ride2.md), только для выбора: ride2:lane1..3 полосы, ride2:hang1..3 друга заносит, ride2:hill1..3 горки, ride2:leap1..3 друг спасает.
local arg = "--ARG"
local Sim, Double, Guard, Path, Party, Fx = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party"), mod("Fx")
local Controls = mod("Controls")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
local Track, Make = require(Shared.Track), mod("Make")
local what, kind = string.match(arg, "(%a+)(%d)") kind = tonumber(kind)
local C = Color3.fromHex
-- Дорога вариантов: свои предметы, своя высота, у ледяного жёлоба и форма.
local curve, plain = Track.curve, Path.frame
local pi2 = math.pi / 2
local LANE = if what == "lane" and kind == 2 then 11 else 18
Track.giantsOf = function() return {} end
Track.wildOf = function() return {} end
local put = {} -- предметы: { вид, d, полоса, модель }
Track.chunk = function(_, index)
	local out = {}
	for i, p in put do if math.floor(p[2] / 200) == index then table.insert(out, { kind = p[1], d = p[2], x = p[3] * LANE, r = 5, h = 7, y = p[5] or 2.2, model = p[4], zone = 1, id = index * 1000 + i }) end end
	return out
end
local function soft(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
if what == "hill" then
	Track.curve = function(d)
		local x = curve(d) * 0.4
		return x, (if kind == 1 then 120 * soft((d - 470) / 190) - 190 * soft((d - 690) / 150) elseif kind == 2 then (if d > 690 then 66 else 105 * math.clamp((d - 470) / 170, 0, 1)) else -230 * soft((d - 470) / 330))
	end
end
Hud.init() Windows.init() Camp.build()
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
local mine = human("1D74D8", "F5CD30", "2B2B4A") me.Character = mine root = mine.HumanoidRootPart
local pal = human("E0489D", "FFD8A8", "3A2B5A")
local driver, friend = Double.cast(mine), Double.cast(pal)
pal.Parent = nil
for _, p in mine:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1 end end
-- Веером: шляпа и шарф, чтобы было видно, где чья голова.
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local lead = 60
local at, side = 0, 0 -- полоса и боковая скорость
local function go(sec) for _ = 1, math.floor(sec * 30 + 0.5) do s.lead = lead s.ghost = 9 s.x = at s.vx = side frame(1 / 30, false) end end
local function pose(d, at, p) d.soft = 1 Double.act(d, CFrame.identity, p) d.root.CFrame = at end
-- Шапки: у пассажира красная с помпоном, у водителя синяя. Вне Roblox голова персонажа рисуется кубом, под шапкой его не видно.
local hats = {}
local function hat(d, hex)
	local function part(shape, size, y, c) local p = Instance.new("Part") p.Shape = shape p.Size = size p.Anchored = true p.Color = Color3.fromHex(c) p.Material = "SmoothPlastic" p.Parent = Rig.root return { p, y } end
	hats[d] = { part("Ball", V3(1.75, 1.75, 1.75), 0.42, hex), part("Cylinder", V3(0.5, 1.95, 1.95), 0.3, "FFF6E6"), part("Ball", V3(0.75, 0.75, 0.75), 1.35, "FFF6E6") }
end
hat(friend, "EE3B4C") hat(driver, "2C8DFF")
local function wear(off)
	for d, h in hats do for i, p in h do
		p[1].CFrame = d.model.Head.CFrame * CFrame.new(0, p[2], 0) * (if i == 2 then A(0, 0, math.pi / 2) else CFrame.identity)
		p[1].Transparency = if off == d then 1 else 0
	end end
end
local function sit(d, at, p)
	p = p or {}
	pose(d, at * A(p.lean or 0, 0, 0), { hip = p.hip or { 1.45, 1.35 }, knee = p.knee or { 1.2, 1.05 }, arm = p.arm or { 0.8, 0.8 }, folds = p.folds or { 0.7, 0.7 }, fold = 0.7, lean = 0, neck = p.neck or 0, turn = p.turn, twist = p.twist, wide = p.wide, splay = 0.15 })
end
-- Места: водитель у носа, пассажир на задке спиной к нему.
local function front() return party.frame * CFrame.new(party.seat) * CFrame.new(0, 1.2, -1.5) end
local function back() return party.frame * CFrame.new(party.seat) * CFrame.new(0, 3, 3) * A(0, math.pi, 0) end
local balls = {}
local function ball(p, k) table.insert(balls, Rig.static("snowball", k, CFrame.new(p) * A(1, 2, 0), nil, Rig.root)) end
local function puffs(c, n, wide, big) for i = 1, n do ball((c * CFrame.new(math.sin(i * 7) * wide, math.abs(math.cos(i * 5)) * wide * 0.8, math.cos(i * 11) * wide)).Position, (0.5 + (i * 37 % 10) / 9) * (big or 1)) end end
local function clean() for _, b in balls do b:Destroy() end table.clear(balls) end
local function look(eye, to, fov) wear() cam.CFrame = CFrame.lookAt(eye, to) cam.FieldOfView = fov end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local own = Instance.new("Folder") own.Name = "Own" own.Parent = Rig.root
local function box(size, c, hex) return Make.part(size, c, C(hex), own) end
local function P(x, y, z) return party.frame * CFrame.new(x, y, z) end
local function start(sec) RunView.begin(false, 5, State.data.stats) lead = 44 s.d = 300 go(4) s.d = 452 - s.v * 1.2 go(sec or 1.2) end
local function free(d, c, p) pose(d, c, p) end
local AWAY = { hip = { 0.4, -0.5 }, knee = { 0.5, 0.9 }, arm = { 2.6, 0.6 }, folds = { 0.1, 0.4 }, wide = { 0.5, 1.1 }, fold = 0.2, lean = 0, neck = 0.2 }
if what == "lane" then
	for _, p in { { "block", 470, 0, "o1" }, { "block", 540, 1, "o2" }, { "block", 540, 0, "o1" }, { "block", 690, -1, "o2" }, { "block", 690, 1, "o1" }, { "roller", 1500, 0, "r" } } do table.insert(put, p) end
	for i = 0, 7 do table.insert(put, { "coin", 500 + i * 9, -1, nil, 2.2 }) end
	for i = 0, 6 do table.insert(put, { "coin", 588 + i * 9, 0, nil, 2.2 }) end
	-- Балка, под которой надо пригнуться.
	start()
	local bar = Path.frame(620, 0, 0)
	for x = -1, 1, 2 do box(V3(2.4, 13, 2.4), bar * CFrame.new(x * (LANE * 1.5 + 1.5), 5, 0) * A(0, 0, x * 0.06), "7A4A2B") end
	local log = box(V3(LANE * 3 + 8, 3.4, 3.4), bar * CFrame.new(0, 9.4, 0) * A(0, 0, 0.02), "8C5A34")
	box(V3(LANE * 3 + 6, 1.1, 3.8), bar * CFrame.new(0, 11.4, 0) * A(0, 0, 0.02), "FFFFFF")
	for i = -4, 4 do box(V3(1.6, 2.4, 0.4), bar * CFrame.new(i * LANE * 0.34, 7, -0.1) * A(0, 0, 0.1 * math.sin(i * 3)), if i % 2 == 0 then "EE3B4C" else "FFFFFF") end
	if kind == 2 then -- узкая дорога: валы подходят вплотную
		for d = 440, 1100, 20 do for x = -1, 1, 2 do
			box(V3(3, 4.4, 21), Path.frame(d, x * 19, -0.6), if d / 20 % 2 == 0 then "5FB8FF" else "FFFFFF")
			box(V3(9, 7, 21.4), Path.frame(d, x * 25, -0.6) * A(0, 0, x * 0.3), "EAF3FC")
			Rig.static(if d / 20 % 3 == 0 then "snow_side" else "snow_side2", nil, Path.frame(d, x * 27, -2) * A(0, if x < 0 then 0 else math.pi, 0), nil, own)
		end end
		for d = 440, 1100, 20 do for x = -1, 1, 2 do box(V3(0.7, 0.2, 21), Path.frame(d, x * 5.5, 0.06), "9FD4FF") end end
	elseif kind == 3 then -- ледяной жёлоб: сани въезжают на стенку
		local R = 30
		local function bowl(d, a, y) return Path.frame(d, 0, 0) * CFrame.new(math.sin(a) * R, R - math.cos(a) * R + 0.4, 0) * A(0, 0, a) * CFrame.new(0, y or 0, 0) end
		for d = 440, 1100, 20 do for i = -5, 5 do
			local a = i * 0.2
			box(V3(6.3, 1, 20.8), bowl(d, a, -0.5), if math.abs(i) == 5 then "FFFFFF" elseif (d / 20 + i) % 2 == 0 then "BFE4FF" else "A9D8FA")
		end
			for x = -1, 1, 2 do box(V3(0.8, 0.3, 11), bowl(d, x * 0.32, 0.1), "FFFFFF") end
		end
		_G.bowl = bowl
	end
	at, side = LANE * -0.45, -42 go(0.12)
	party.frame *= CFrame.identity
	if kind == 3 then
		Path.frame = function(d, x, y) x = x or 0 if math.abs(x) > 27 then return plain(d, x, y) end local a = x / 22 return plain(d, 0, 0) * CFrame.new(math.sin(a) * 30, 30 - math.cos(a) * 30 + 0.4, 0) * A(0, 0, a) * CFrame.new(0, y or 0, 0) end
		at = -15 go(0.2)
	end
	local lean = -0.45
	sit(driver, front() * A(0, 0, 0.25), { arm = { 1.2, 1.2 } })
	sit(friend, back() * CFrame.new(0.5, 0.1, 0) * A(0, 0, lean), { arm = { 2.2, 0.9 }, folds = { 0.3, 0.6 }, wide = { 0.9, 0.7 }, hip = { 1.5, 1.0 }, knee = { 1.2, 0.5 }, twist = 0.3 })
	puffs(P(2.5, 0, 3), 7, 1.8)
	local f = plain(s.d, 0, 0)
	if kind == 1 then look((f * CFrame.new(at * 0.6, 17, 25)).Position, (f * CFrame.new(at * 0.35, 1, -32)).Position, 66)
	elseif kind == 2 then look((f * CFrame.new(at * 0.7, 13, 21)).Position, (f * CFrame.new(at * 0.4, 1.5, -26)).Position, 68)
	else look((f * CFrame.new(-4, 17, 25)).Position, (f * CFrame.new(-5, 3, -30)).Position, 70) end
	shot("r_lane" .. kind, "3d")
elseif what == "hang" then
	start(1.2) at, side = -8, -40 go(0.15)
	sit(driver, front() * A(0, 0, 0.2), { arm = { 1.2, 1.2 }, turn = -0.9 })
	if kind == 1 then -- за бортом на одной руке, ноги чертят по снегу
		free(friend, P(6.2, 3.6, 5) * A(0, math.pi - 0.2, 0) * A(0.1, 0, -0.95), { hip = { 0.2, 1.0 }, knee = { 0.3, 1.4 }, arm = { 1.2, 2.95 }, folds = { 0.3, 0.05 }, wide = { 1.5, 0.05 }, fold = 0.2, lean = -0.1, neck = 0.15 })
		puffs(P(9, 0, 6.5), 9, 1.6)
		look(P(15, 7.5, 13).Position, P(1.5, 3.4, 1).Position, 52)
	elseif kind == 2 then -- выпал и едет за санями на верёвке, животом по снегу
		local f = P(3, 1.5, 17) * A(0, -0.12, 0)
		free(friend, f * A(-pi2, 0, 0) * A(0.12, 0, 0), { hip = { -0.35, 0.1 }, knee = { 0.5, 1.1 }, arm = { 2.95, 2.95 }, folds = { 0.05, 0.05 }, wide = { 0.05, 0.05 }, fold = 0, lean = -0.3, neck = 0.5 })
		local a, b = P(0.4, 2.6, 5.2).Position, (friend.model.LeftHand.Position + friend.model.RightHand.Position) / 2
		box(V3(0.35, 0.35, (a - b).Magnitude), CFrame.lookAt((a + b) / 2, b), "FF4D5E")
		for i = -1, 1, 2 do puffs(f * CFrame.new(i * 2, -1.2, 1.5), 9, 1.5, 1.2) end
		look(P(16, 7, 19).Position, P(1, 2.6, 8).Position, 54)
	else -- перекинуло через спинку: держится ногами, голова над снегом
		free(friend, P(0.3, 3.9, 6.6) * A(0, 0, 0.12) * A(-pi2 * 1.62, 0, 0), { hip = { 1.5, 1.2 }, knee = { 1.7, 1.5 }, arm = { 2.7, 2.2 }, folds = { 0.2, 0.5 }, wide = { 0.8, 1.0 }, fold = 0.2, lean = -0.3, neck = 0.4 })
		puffs(P(0, 0, 9), 8, 1.5)
		look(P(10, 5.5, 18).Position, P(0, 3.6, 3).Position, 50)
	end
	shot("r_hang" .. kind, "3d")
elseif what == "hill" then
	start(0.3)
	local function bare(from, to, all) -- земля обочины висела бы в воздухе вместе с дорогой
		for _, o in Rig.root:GetDescendants() do if o:IsA("BasePart") and o:IsDescendantOf(own) == false then
			local z = -190 - o.Position.Z
			if o.Size.X > 1000 or all and z > from and z < to and (o.Size.X == 150 or o:FindFirstAncestor("Ground")) then o.Transparency = 1 for _, c in o:GetChildren() do if c:IsA("Texture") then c:Destroy() end end end
		end end
	end
	if kind == 1 then
		s.d = 500 go(0.7) bare(0, 0)
		sit(driver, front() * A(-0.25, 0, 0), { arm = { 1.5, 1.5 } }) sit(friend, back() * A(0.3, 0, 0), { arm = { 0.3, 0.3 }, neck = -0.2 })
		puffs(P(0, 0, 5), 8, 2.4)
		look(P(-30, 13, 24).Position, P(4, 6, -10).Position, 66) shot("r_hill1a", "3d") clean()
		s.d = 660 go(0.6) lead = 60 bare(0, 0)
		party.frame *= CFrame.new(0, 7, 0) * A(-0.08, 0, 0) party.sled:place(party.frame) Rig.flush()
		sit(driver, front() * CFrame.new(0, 2.2, 0.5) * A(-0.3, 0, 0), { arm = { 1.2, 1.2 }, hip = { 0.6, 0.3 }, knee = { 0.8, 0.5 } })
		sit(friend, back() * CFrame.new(0, 3.6, 0) * A(0.5, 0, 0), { arm = { 2.7, 2.5 }, folds = { 0.2, 0.3 }, wide = { 0.8, 0.8 }, hip = { 0.8, 0.1 }, knee = { 0.6, 1.1 } })
		puffs(P(0, -4, 9), 10, 3)
		look(P(-9, 14, 23).Position, P(1, -2, -22).Position, 76) shot("r_hill1b", "3d")
	elseif kind == 2 then
		s.d = 585 go(0.45) bare(468, 700, true)
		-- Упавшая ледяная башня: дорога идёт по её стене и обрывается у зубцов.
		local up = math.atan(105 / 170)
		local base = CFrame.new(Path.frame(555).Position) * A(up, 0, 0)
		local L = 206
		local hexes = { "7C86C8", "8A95D6" }
		for i = 0, 9 do local c = base * CFrame.new(0, -27, 93 - i * 20.6) box(V3(60, 52, 20.7), c, hexes[i % 2 + 1])
			box(V3(56, 1, 20.7), base * CFrame.new(0, -0.4, 93 - i * 20.6), if i % 2 == 0 then "D3E3F1" else "C6D8EA")
			for x = -1, 1, 2 do box(V3(3, 4, 14), base * CFrame.new(x * 28.5, 1.4, 93 - i * 20.6), "A5AEE8")
				if i % 2 == 1 then box(V3(0.8, 15, 7), c * CFrame.new(x * 30.1, 2, 0), "FFD45C").Material = Enum.Material.Neon box(V3(0.6, 18, 9.5), c * CFrame.new(x * 30, 2, 0), "4A5299") end end
		end
		for i = -2, 2 do box(V3(8, 9, 9), base * CFrame.new(i * 13, -4 + (i % 2) * 3, -107), "A5AEE8") box(V3(8, 40, 9), base * CFrame.new(i * 13, -30, -106), "7C86C8") end
		sit(driver, front() * A(-0.2, 0, 0), { arm = { 1.5, 1.5 } }) sit(friend, back() * A(0.2, 0, 0), throw)
		puffs(P(0, 0, 5), 8, 2.4)
		look((Path.frame(600) * CFrame.new(-74, 26, -36)).Position, Path.frame(598).Position + V3(0, -6, 0), 66) shot("r_hill2", "3d")
	else
		s.d = 600 go(0.7) bare(0, 0)
		-- Дорога под йети ломается и уходит вниз.
		local n = 0
		for _, o in Rig.root:GetDescendants() do if o:IsA("BasePart") and (o.Size.X == 56 or o.Size.X == 3.4 or o.Size.X == 150) then
			local z = -190 - o.Position.Z - s.d
			if z < -14 and z > -150 then n += 1 local k = math.min(1, (-14 - z) / 60) o.CFrame = CFrame.new(o.Position + V3(math.sin(n * 3) * 9 * k, -6 * k - 26 * k * math.abs(math.sin(n * 5)), 0)) * o.CFrame.Rotation * A(math.sin(n * 2) * 0.6 * k, math.sin(n * 7) * 0.4 * k, math.sin(n * 4) * 0.7 * k) end
		end end
		sit(driver, front(), { arm = { 1.4, 1.4 }, lean = -0.1 }) sit(friend, back(), { arm = { 2.6, 2.4 }, folds = { 0.3, 0.3 }, wide = { 0.7, 0.7 }, lean = 0.2 })
		puffs(P(0, 0, 6), 10, 3)
		look(P(-13, 6, -26).Position, P(2, 7, 18).Position, 74) shot("r_hill3", "3d")
	end
elseif what == "leap" then
	Guard.ASIDE = 0
	start(1.5) lead = 22 go(1.6)
	local y = Guard.rig
	local function add(n, a, b, c) for _, o in y.nodes do if o.name == n then o.rot *= CFrame.fromEulerAnglesYXZ(a, b or 0, c or 0) end end end
	local function hold() y:place(y.root) Rig.flush() end
	local function Y(n) return y:node(n) end
	-- Облако комикса слева от летящего.
	local paper = Instance.new("ScreenGui") paper.Parent = gui
	local function cloud(text, x, y0, k)
		local puffs2 = { { 0, 0, 150 }, { -110, 22, 118 }, { 110, 18, 124 }, { -62, -46, 118 }, { 58, -50, 122 }, { -52, 58, 112 }, { 62, 58, 108 }, { 158, 34, 66 }, { -158, 8, 74 } }
		for pass = 1, 2 do for _, b in puffs2 do
			local d = (b[3] + (if pass == 1 then 16 else 0)) * k
			local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + b[1] * k, y0 + b[2] * k), Size = UDim2.fromOffset(d, d), BackgroundColor3 = if pass == 1 then Ui.INK else Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = pass }, paper) Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		end end
		for i, b in { { 190, 96, 40 }, { 226, 122, 24 } } do for pass = 1, 2 do local d = (b[3] + (if pass == 1 then 14 else 0)) * k local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + b[1] * k, y0 + b[2] * k), Size = UDim2.fromOffset(d, d), BackgroundColor3 = if pass == 1 then Ui.INK else Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = pass }, paper) Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f) end end
		for i, line in string.split(text, "|") do Ui.text(paper, line, UDim2.fromOffset(x - 170 * k, y0 + (i * 62 - 124) * k), UDim2.fromOffset(340 * k, 62 * k), math.floor(62 * k), { over = true, raw = true, color = Ui.C.red }).ZIndex = 5 end
	end
	-- Йети ровно за санями, во весь рост.
	local spot = plain(s.d - 30, 0, 0)
	local rest = {} for _, o in y.nodes do rest[o.name] = o.rot end
	local function stand(z, pitch) y:place(plain(s.d - z, 0, 0) * CFrame.new(0, 0, 0) * A(pitch or 0, 0, 0)) Rig.flush() end
	-- Рука тянется кистью к точке: перебор поворотов плеча и локтя.
	local function reach(arm, target)
		local rnd, best, keep = Random.new(4), 1e9, nil
		local a, b for _, o in y.nodes do if o.name == arm .. "1" then a = o elseif o.name == arm .. "2" then b = o end end
		local a0, b0 = a.rot, b.rot
		for n = 1, 1400 do
			local k = if n < 500 then 1.7 elseif n < 1000 then 0.4 else 0.1
			local from = if n < 500 then { a0, b0 } else keep
			a.rot = from[1] * CFrame.fromEulerAnglesYXZ(rnd:NextNumber(-k, k), rnd:NextNumber(-k, k), rnd:NextNumber(-k, k))
			b.rot = from[2] * CFrame.fromEulerAnglesYXZ(rnd:NextNumber(-k, k) * 0.6, rnd:NextNumber(-k, k) * 0.3, 0)
			y:place(y.root)
			local far = (y:node(arm .. "3").Position - target).Magnitude
			if far < best then best, keep = far, { a.rot, b.rot } end
		end
		a.rot, b.rot = keep[1], keep[2] hold()
	end
	local function at2(x, h, z) return plain(s.d, 0, 0) * CFrame.new(x, h, z) end
	if kind == 1 then -- полёт: сбоку, сани слева, йети справа
		add("Head", 0.15) add("Jaw", -0.45) add("ArmL1", 0.3, 0, -0.5) add("ArmR1", 0.3, 0, 0.5) stand(40, 0.1)
		local face = Y("Head").Position + V3(0, 2, -7)
		local mid = at2(0, 23, 15).Position
		sit(driver, front(), { turn = 1.3, arm = { 2.3, 0.9 }, folds = { 0.3, 0.6 } })
		free(friend, CFrame.lookAt(mid, face) * A(-0.35, 0, 0.1), { hip = { 1.6, -0.5 }, knee = { 2.0, 1.0 }, arm = { 2.7, 2.5 }, folds = { 1.0, 0.8 }, wide = { 0.5, 0.35 }, fold = 0.9, lean = -0.4, neck = 0.3 })
		for q = 0, 6 do local u = q / 7 ball(at2(math.sin(q * 5) * 0.8, 8 + 15 * u * (2 - u) - 2, 3 + 10 * u).Position, 1.5 - u) end
		look(at2(-27, 11, -5).Position, at2(4, 16.5, 17).Position, 66)
		cloud("BIG|MONSTER", 290, 190, 1.1) shot("r_leap1")
	elseif kind == 2 then -- вцепился в морду и колотит
		add("Neck", 0.12) add("Head", 0.28, 0.1, 0.12) add("Jaw", -0.6) add("ArmL1", 0.5, 0, -1.0) add("ArmR1", 0.5, 0, 1.0) stand(34, 0.12)
		local h = Y("Head")
		sit(driver, front(), { turn = 1.5, arm = { 2.6, 2.6 }, folds = { 0.2, 0.2 } })
		free(friend, h * CFrame.new(-1.8, 3.1, -9.2) * A(0.45, math.pi, 0), { hip = { 1.3, 1.0 }, knee = { 1.8, 1.6 }, arm = { 3.0, 1.5 }, folds = { 0.5, 0.2 }, wide = { 0.7, 0.4 }, fold = 0.4, lean = 0.2, neck = 0.1, twist = 0.5 })
		puffs(h * CFrame.new(1.5, 3, -9), 5, 3, 0.8)
		look((y.root * CFrame.new(-21, 25, -40)).Position, (h * CFrame.new(0, 2.5, -5)).Position, 48) shot("r_leap2", "3d")
	elseif kind == 3 then -- снял за ногу и разглядывает
		add("Head", 0.05, -0.3, 0.2) add("Jaw", 0.2) stand(36, 0.05)
		reach("ArmR", (y.root * CFrame.new(11, 27, -19)).Position)
		local tip = Y("ArmR3").Position
		sit(driver, front(), { turn = 1.4, arm = { 0.8, 0.8 }, neck = 0.3 })
		free(friend, CFrame.new((Y("ArmR3") * CFrame.new(0, 0, 0)).Position + V3(0, -5.6, 0) + y.root.LookVector * 4) * y.root.Rotation * A(0, math.pi + 0.7, 0) * A(0, 0, math.pi), { hip = { 0.05, 0.9 }, knee = { 0.05, 1.5 }, arm = { 2.6, 2.9 }, folds = { 0.25, 0.2 }, wide = { 0.5, 0.4 }, fold = 0.3, lean = 0.05, neck = 0.25 })
		look((y.root * CFrame.new(-6, 21, -50)).Position, (y.root * CFrame.new(3.5, 19.5, -10)).Position, 52) shot("r_leap3", "3d")
	else -- щёлкнул, и тот шлёпнулся в сани плашмя
		add("Head", 0.05, 0.1, -0.2) add("Jaw", 0.2) stand(36, 0.05)
		reach("ArmR", (y.root * CFrame.new(12, 24, -17)).Position)
		sit(driver, front(), { turn = 1.5, arm = { 1.0, 0.8 }, neck = -0.25, lean = -0.1 })
		free(friend, party.frame * CFrame.new(party.hind) * CFrame.new(0.3, 0.6, 1.2) * A(0, pi2, 0) * A(-pi2 * 0.96, 0, 0), { hip = { -0.3, 0.1 }, knee = { 0.9, 0.2 }, arm = { 1.6, 0.3 }, folds = { 0.2, 0.2 }, wide = { 1.2, 1.4 }, fold = 0.2, lean = -0.4, neck = 0.2, turn = 1.1 })
		puffs(P(0, 5, 4), 6, 3.2)
		look(P(-10, 9.5, -17).Position, P(1.5, 10.5, 12).Position, 58) shot("r_leap4", "3d")
	end
elseif what == "nodes" then
	start() local out = {} for _, n in Guard.rig.nodes do local p = Guard.rig.root:PointToObjectSpace(n.world.Position) table.insert(out, string.format("%s %.1f %.1f %.1f", n.name, p.X, p.Y, p.Z)) end
	return table.concat(out, "\n") .. "\nрост " .. Guard.rig.height .. " d " .. s.d .. " v " .. s.v
end
return done()
