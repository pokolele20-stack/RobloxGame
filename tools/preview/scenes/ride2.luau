-- Варианты новой езды (docs/ride2.md), только для выбора: ride2:obst1a..obst8b препятствия миров, ride2:lane1..3 полосы, ride2:hang1..3 друга заносит, ride2:hill1..3 горки, ride2:leap1..3 друг спасает.
local arg = "--ARG"
local Sim, Double, Guard, Path, Party, Fx = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party"), mod("Fx")
local Controls = mod("Controls")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
local Track, Make = require(Shared.Track), mod("Make")
local what, kind, var = string.match(arg, "(%a+)(%d)(%a?)") kind = tonumber(kind)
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
	for i, p in put do if math.floor(p[2] / 200) == index then table.insert(out, { kind = p[1], d = p[2], x = p[3] * LANE, r = 5, h = 7, y = p[5] or 2.2, model = p[4], zone = if what == "obst" then kind else 1, id = index * 1000 + i }) end end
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
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = if what == "bat" then "sled_start" else "sled_husky", best = 3000 }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local lead = 60
local at, side, high = 0, 0, nil -- полоса, боковая скорость, высота
local function go(sec) for _ = 1, math.floor(sec * 30 + 0.5) do s.lead = lead s.ghost = 9 s.x = at s.vx = side if high then s.y = high s.vy = 1.7 s.air = true end frame(1 / 30, false) end end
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
local function rndm(i) return (math.sin(i * 12.9898) * 43758.5453) % 1 end
local own = Instance.new("Folder") own.Name = "Own" own.Parent = Rig.root
local function box(size, c, hex) return Make.part(size, c, C(hex), own) end
local function P(x, y, z) return party.frame * CFrame.new(x, y, z) end
local function start(sec) RunView.begin(false, 5, State.data.stats) lead = 44 s.d = 300 go(4) s.d = 452 - s.v * 1.2 go(sec or 1.2) end
local function free(d, c, p) pose(d, c, p) end
local throw = { arm = { 2.4, 1.1 }, folds = { 0.5, 0.6 }, wide = { 0.5, 0.3 }, hip = { 1.45, 1.3 }, twist = 0.3 }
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
elseif what == "bat" then -- чем друг отбивает глыбу: 1 сковорода, 2 лопата, 3 матрас, 4 знак с обочины
	Guard.ASIDE = 0
	start(1.5) lead = 24 go(1.6)
	local y = Guard.rig
	local function add(n, a, b, c) for _, o in y.nodes do if o.name == n then o.rot *= CFrame.fromEulerAnglesYXZ(a, b or 0, c or 0) end end end
	add("Head", 0.1) add("Jaw", -0.5) add("ArmR1", 1.0, 0, 0.35) add("ArmL1", -0.3, 0, -0.4)
	y:place(plain(s.d - 64, -7, 0) * A(0.06, 0.12, 0)) Rig.flush()
	local id, up, k = table.unpack(({ { "mate_pan", 2.37, 0.86 }, { "mate_shovel", 2.03, 0.86 }, { "mate_quilt", 1.2, 1 }, { "mate_sign", 1.53, 0.9 } })[kind])
	local stand = party.frame * CFrame.new(party.seat) * CFrame.new(0, 2.6, 3.6) * A(0, math.pi, 0)
	local poses = {
		{ hip = { 0.75, -0.35 }, knee = { 0.8, 0.35 }, arm = { 1.75, 1.6 }, folds = { 0.35, 0.3 }, wide = { -0.35, -0.3 }, lean = 0.12, neck = 0.1, twist = 0.35 },
		{ hip = { 0.9, -0.3 }, knee = { 1.0, 0.5 }, arm = { 1.5, 2.1 }, folds = { 0.3, 0.7 }, wide = { -0.2, -0.3 }, lean = -0.15, neck = 0.15, twist = -0.3 },
		{ hip = { 0.95, 0.5 }, knee = { 1.2, 1.0 }, arm = { 1.5, 1.5 }, folds = { 0.5, 0.5 }, wide = { 0.35, 0.35 }, lean = 0.3, neck = 0.3 },
		{ hip = { 0.8, -0.4 }, knee = { 0.7, 0.3 }, arm = { 1.7, 1.45 }, folds = { 0.25, 0.4 }, wide = { -0.4, -0.25 }, lean = 0.1, neck = 0.1, twist = 0.5 },
	}
	sit(driver, front(), { turn = 1.3, arm = { 1.0, 1.0 }, neck = -0.1 })
	free(friend, stand, poses[kind])
	local hands = (friend.model.LeftHand.Position + friend.model.RightHand.Position) / 2
	local tilt = ({ A(0, 0.6, 0) * A(-0.3, 0, -0.35), A(0, 0.55, 0) * A(-0.7, 0, -0.1), A(0, 0.45, 0) * A(-0.12, 0, 0), A(0, 0.65, 0) * A(-0.25, 0, -0.4) })[kind]
	local grip = CFrame.new(hands) * stand.Rotation * tilt * CFrame.new(0, 0, if kind == 3 then -0.8 else 0)
	local item = Rig.static(id, nil, CFrame.new(), nil, own)
	local part = item:FindFirstChildWhichIsA("BasePart", true)
	part.Size *= k
	part.CFrame = grip * CFrame.new(0, up * k, 0)
	local mid = grip * CFrame.new(0, ({ 4.3, 4.6, 1.6, 4.3 })[kind] * k, ({ -3.2, -2.3, -2.5, -3.1 })[kind])
	local ice = Rig.static("ob_snowball", 5.4, CFrame.new(), nil, own)
	local q = ice:FindFirstChildWhichIsA("BasePart", true)
	q.CFrame = mid * A(0.6, 0.4, 0.2)
	for i = 1, 14 do local a = i * 2.4 ball((mid * CFrame.new(math.cos(a) * (3 + rndm(i) * 2.4), math.sin(a) * (3 + rndm(i) * 2.4), 2 - rndm(i + 9) * 3)).Position, 0.3 + rndm(i + 20) * 0.8) end
	look(P(16.5, 7.2, 4).Position, P(-1.5, 9.6, 14.5).Position, 58)
	shot("r_bat" .. kind, "3d")
elseif what == "obst" then
	local Zones = require(Shared.Zones)
	local base = Zones.list[kind].start + 1500
	RunView.begin(false, 5, State.data.stats, nil, nil, kind, 8) lead = 70 s.d = base - 200 go(1) World.zone(kind)
	s.zone = kind
	local function ride(x, h, vx) at, high, side = x, h, vx or 0 s.d = base - s.v * 1.5 go(1.5) if Guard.rig then Guard.rig:place(CFrame.new(0, -900, 0)) Rig.flush() end end -- босс кадр не закрывает
	local d0 = base
	local function q(d, x, y) return plain(d0 + d, x or 0, y or 0) end
	local function rnd(i) return (math.sin(i * 12.9898) * 43758.5453) % 1 end
	local function neon(size, c, hex) local p = box(size, c, hex) p.Material = Enum.Material.Neon return p end
	local function rod(len, thick, c, hex) return Make.part(V3(len, thick, thick), c, C(hex), own, nil, Enum.PartType.Cylinder) end -- лежит вдоль X
	local function thing(id, h, c) return Rig.static(id, h, c, nil, own) end
	local function riders(p1, p2) sit(driver, front(), p1 or { arm = { 1.2, 1.2 } }) sit(friend, back(), p2 or throw) end
	local function view(x, h, back2, tx, th, ahead, fov) look(q(-back2, x, h).Position, q(ahead, tx, th).Position, fov or 66) end
	local tag = "r_obst" .. kind .. var
	if tostring(kind) .. var == "1a" then -- снежный ком катится поперёк
		ride(18) d0 = s.d
		local c = q(42, -5, 9.5)
		thing("snowball", 21, c * A(0.7, 0.4, 0.5) * CFrame.new(0, -10.5, 0))
		for i = 0, 11 do box(V3(5, 0.24, 12 + i * 0.35), q(42 - i * 0.6, -9 - i * 5, 0.05) * A(0, 0.1, 0), if i % 2 == 0 then "B3CCE4" else "A6C3DF") end
		for i = 1, 16 do ball(q(42 + (rnd(i) - 0.5) * 22, -5 + (rnd(i + 30) - 0.7) * 26, rnd(i + 60) * 9).Position, 0.8 + rnd(i + 90) * 2.6) end
		riders() view(16, 15, 27, 5, 5, 34, 62)
	elseif tostring(kind) .. var == "1b" then -- лёд трескается под полосой
		ride(9, 2.5, 38) d0 = s.d
		for i = -2, 5 do
			box(V3(17.6, 0.3, 20.2), q(i * 20, 0, 0.02), "2E7FC4") box(V3(12, 0.34, 20.2), q(i * 20, 0, 0.03), "1B5C9E")
			for k = 1, 7 do local n = i * 9 + k box(V3(3 + rnd(n) * 5, 0.9, 3 + rnd(n + 7) * 5), q(i * 20 + (rnd(n + 3) - 0.5) * 18, (rnd(n + 5) - 0.5) * 14, 0.2) * A((rnd(n) - 0.5) * 0.9, rnd(n + 1) * 3, (rnd(n + 2) - 0.5) * 0.9), if k % 2 == 0 then "EAF5FF" else "BFE0F8") end
		end
		for i = 0, 26 do local z, x = 12 + i * 4, 18 + math.sin(i * 1.9) * 3 box(V3(0.4, 0.2, 5.2), q(z, x, 0.1) * A(0, math.sin(i * 2.7) * 0.9, 0), "3E8FD0") if i % 3 == 0 then box(V3(0.35, 0.2, 6), q(z, x + 3, 0.1) * A(0, 1.2, 0), "3E8FD0") end end
		for i = 1, 9 do box(V3(1 + rnd(i) * 2, 0.7, 1 + rnd(i + 4) * 2), q(-7 + rnd(i) * 10, 1 + rnd(i + 8) * 8, 2 + rnd(i + 2) * 6) * A(i, i * 2, i), "DDF0FF") end
		riders(nil, { arm = { 2.4, 1.2 }, folds = { 0.3, 0.5 }, wide = { 0.9, 0.6 } }) view(16, 17, 27, 6, 1, 26, 64)
	elseif tostring(kind) .. var == "2a" then -- сосны падают поперёк
		ride(-18) d0 = s.d
		thing("pine_a", 44, q(38, 31, -1) * A(0, 0.25, 0) * A(0, 0, 1.02))
		thing("pine_a", 42, q(100, -31, 1.5) * A(0, -0.2, 0) * A(0, 0, -1.5))
		for i = 1, 14 do ball(q(38 + rnd(i) * 10, 28 + (rnd(i + 5) - 0.5) * 12, rnd(i + 9) * 5).Position, 0.6) end
		riders() view(-12, 11, 25, 3, 9, 30, 70)
	elseif tostring(kind) .. var == "2b" then -- корни: низкий перепрыгнуть, под высоким пригнуться
		ride(0) d0 = s.d
		local function root(d, x, w, h, thick, seed)
			for i = 0, 12 do local u, u2 = i / 13, (i + 1) / 13
				local a, b = q(d + math.sin(u * 3 + seed) * 2, x + (u - 0.5) * w, math.sin(u * math.pi) * h - 1.2), q(d + math.sin(u2 * 3 + seed) * 2, x + (u2 - 0.5) * w, math.sin(u2 * math.pi) * h - 1.2)
				local l = (b.Position - a.Position).Magnitude
				rod(l + 0.9, thick * (1 + 0.15 * math.sin(i * 2 + seed)), CFrame.lookAt((a.Position + b.Position) / 2, b.Position) * A(0, pi2, 0), if i % 2 == 0 then "7A4A2B" else "8C5836")
				if i % 4 == 2 then box(V3(2, 0.5, 2), CFrame.new(b.Position + V3(0, thick * 0.5, 0)) * A(0, i, 0), "57C24F") end
			end
		end
		root(34, 0, 18, 15, 3.6, 1) root(34, 19, 17, 5, 3, 2) root(40, -19, 18, 6, 3.4, 4) root(82, -9, 38, 17, 4, 3) root(84, 19, 18, 5, 3, 5)
		for _, x in { -27, -9, 9, 27 } do for i = 1, 4 do box(V3(3, 1.6, 3), q(34 + (rnd(i + x) - 0.5) * 8, x + (rnd(i * 3 + x) - 0.5) * 5, 0.2) * A(i, x, 0.4), "9A7048") end end
		riders({ arm = { 1.4, 1.4 }, lean = -0.55, neck = -0.2 }, { arm = { 2.9, 2.9 }, folds = { 1.9, 1.9 }, wide = { 0.5, 0.5 }, lean = -0.5, hip = { 1.7, 1.6 } }) view(4, 12, 25, 1, 5, 30, 66)
	elseif tostring(kind) .. var == "3a" then -- лучи: низкий и высокий
		ride(0) d0 = s.d
		for i, b in { { 34, 2.6, "FF4DD8" }, { 78, 9.6, "4DF3FF" }, { 124, 2.6, "FF4DD8" } } do
			for x = -1, 1, 2 do thing("crystal_c", 15, q(b[1], x * 33, -1) * A(0, x, 0)) neon(V3(2.4, 2.4, 2.4), q(b[1], x * 27.5, b[2]) * A(0.6, 0.6, 0.6), b[3]) end
			neon(V3(54, 0.75, 0.75), q(b[1], 0, b[2]), "FFFFFF") local g = neon(V3(54, 1.7, 1.7), q(b[1], 0, b[2]), b[3]) g.Transparency = 0.45
			box(V3(54, 0.2, 1.4), q(b[1], 0, 0.1), b[3]).Transparency = 0.35
		end
		riders() view(9, 12, 27, 0, 4, 34, 66)
	elseif tostring(kind) .. var == "3b" then -- стеклянные стены, одна треснула
		ride(0, nil, -30) d0 = s.d
		for r = 0, 1 do for i = -1, 1 do
			local weak = i == (if r == 0 then -1 else 1)
			local g = box(V3(17, 19, 1.8), q(36 + r * 62, i * 18, 9), if weak then "E9DBFF" else "7A4DEB") g.Transparency = if weak then 0.45 else 0.08
			for x = -1, 1, 2 do box(V3(1.4, 20.5, 2.6), q(36 + r * 62, i * 18 + x * 8.4, 9.4), "5A36D6") end box(V3(18, 1.6, 2.8), q(36 + r * 62, i * 18, 19.4), "5A36D6")
			if weak then for k = 0, 9 do local a = k / 10 * math.pi * 2 local len = 4 + rnd(k) * 5 neon(V3(0.35, len, 0.35), q(35 + r * 62, i * 18, 9) * A(0, 0, a) * CFrame.new(0, len / 2 + 0.6, 0) * A(0, 0, 0.12), "FFFFFF") end
			else for k = -1, 1 do box(V3(1.6, 12, 0.4), q(34.8 + r * 62, i * 18 + k * 4, 9 + k) * A(0, 0, 0.5), "A98BFF") end end
		end end
		riders() view(8, 13, 27, -3, 7, 34, 66)
	elseif tostring(kind) .. var == "4a" then -- песчаная воронка тянет к себе
		ride(-10, nil, 34) d0 = s.d
		local c = q(46, 7, 0)
		for i = 0, 7 do local w = 42 - i * 5 Make.part(V3(0.5, w, w), c * CFrame.new(math.sin(i) * 0.8, -0.1 + i * 0.07, math.cos(i) * 0.8) * A(0, 0, pi2), C(({ "F0BE6A", "E2A650" })[i % 2 + 1]):Lerp(C("6E4218"), i / 8), own, nil, Enum.PartType.Cylinder) end
		for i = 0, 40 do local a = i * 0.42 local rr = 20 - i * 0.42 box(V3(0.8, 0.5, 3.4), c * CFrame.new(math.cos(a) * rr, 0.45, math.sin(a) * rr) * A(0, -a + 0.3, 0), "FFE2A6") end
		thing("desert_c", 9, c * CFrame.new(5, -4, -5) * A(0.5, 0.4, 0.5)) thing("desert_o2", 8, c * CFrame.new(-8, -2.5, 6) * A(-0.35, 1, 0.4))
		riders({ arm = { 0.7, 1.7 }, twist = -0.3 }, { arm = { 1.0, 2.4 }, folds = { 0.6, 0.3 }, wide = { 0.7, 0.9 } }) view(-10, 24, 27, 1, 0, 34, 62)
	elseif tostring(kind) .. var == "4b" then -- колонны катятся навстречу
		ride(9, 5) d0 = s.d
		local function column(d, x, y, len, a) local c = q(d, x, y) * A(a, 0, 0) rod(len, 6, c, "F0D39A") for i = -1, 1, 2 do rod(2.2, 7.6, c * CFrame.new(i * len / 2, 0, 0), "D9A44E") end for k = 0, 9 do local b = k / 10 * math.pi * 2 box(V3(len - 2, 0.5, 0.9), c * A(b, 0, 0) * CFrame.new(0, 3, 0), "DDB876") end end
		column(18, 8, 3.2, 34, 0.4) column(74, -9, 3.2, 34, 1.2) column(122, 10, 3.2, 34, 1.9)
		for i = 1, 12 do ball(q(24 + rnd(i) * 7, 8 + (rnd(i + 5) - 0.5) * 36, 0.4 + rnd(i + 2) * 2).Position, 0.01) box(V3(1.6, 1.4, 1.6), q(23 + rnd(i) * 9, 8 + (rnd(i + 5) - 0.5) * 36, 0.6 + rnd(i + 2) * 3) * A(i, i, i), "F3C877") end
		riders(nil, { arm = { 2.5, 2.4 }, folds = { 0.3, 0.3 }, wide = { 0.8, 0.8 } }) view(-9, 14, 27, 5, 2, 30, 66)
	elseif tostring(kind) .. var == "5a" then -- желе подбрасывает через стену
		ride(0, 17) d0 = s.d
		local function jelly(d, x, k, hex) local g = box(V3(15, 7 * k, 13), q(d, x, 3.5 * k), hex) g.Transparency = 0.25 local g2 = box(V3(13, 1.1, 11), q(d, x, 7 * k + 0.5), hex) g2.Transparency = 0.1 box(V3(5, 0.5, 1.4), q(d - 2, x - 3, 7 * k + 1.1), "FFFFFF") for i = -1, 1, 2 do Make.part(V3(1.7, 1.7, 0.8), q(d - 6.6, x + i * 3, 4 * k), C("3A1B4A"), own, nil, Enum.PartType.Ball) end end
		jelly(-16, 0, 0.55, "FF6FB5") jelly(70, -18, 1, "7CE35B") jelly(70, 0, 1, "FFB13D")
		for i = -1, 1 do thing(if i == 0 then "candy_o2" else "candy_o1", 11, q(18, i * 18, 0)) end
		thing("candy_o1", 11, q(100, 18, 0)) thing("candy_o2", 11, q(100, -18, 0)) thing("candy_o1", 11, q(100, 0, 0))
		riders({ arm = { 2.2, 2.2 }, folds = { 0.4, 0.4 } }, { arm = { 2.8, 2.7 }, folds = { 0.2, 0.2 }, wide = { 0.7, 0.7 } }) look(q(-40, -34, 17).Position, q(12, 3, 10).Position, 62)
	elseif tostring(kind) .. var == "5b" then -- карусель с леденцовыми лапами
		ride(18, 5) d0 = s.d
		local function mill(d, x, a, y)
			for i = 0, 5 do Make.part(V3(3.2, 6.5, 6.5), q(d, x, 1.6 + i * 3.2) * A(0, 0, pi2), C(if i % 2 == 0 then "FF4D8D" else "FFFFFF"), own, nil, Enum.PartType.Cylinder) end
			Make.part(V3(9, 9, 9), q(d, x, 22), C("FFD84D"), own, nil, Enum.PartType.Ball)
			for k = 0, 2 do for i = 0, 6 do rod(3.6, 2.6, q(d, x, y) * A(0, a + k * math.pi * 2 / 3, 0) * CFrame.new(4 + i * 3.6, 0, 0), if i % 2 == 0 then "FFFFFF" else "FF4D8D") end end
		end
		mill(32, 0, -0.35, 2.6) mill(100, 0, 0.6, 10)
		riders(nil, { arm = { 2.5, 2.4 }, folds = { 0.3, 0.3 }, wide = { 0.8, 0.8 } }) view(20, 17, 28, 2, 6, 32, 64)
	elseif tostring(kind) .. var == "6a" then -- плиты тонут в лаве
		ride(-4, 6, -40) d0 = s.d
		for i = -3, 14 do neon(V3(54.5, 0.5, 20.2), q(i * 20, 0, 0.1), if i % 2 == 0 then "FF6A1F" else "FF5A14") for k = 1, 4 do local n = i * 5 + k neon(V3(3 + rnd(n) * 7, 0.3, 1 + rnd(n + 3) * 2), q(i * 20 + (rnd(n + 1) - 0.5) * 18, (rnd(n + 2) - 0.5) * 48, 0.4), "FFC23D") end end
		for i = -2, 9 do for l = -1, 1 do local n = i * 3 + l + 40
			if rnd(n * 1.7) < 0.62 or i == 1 and l == -1 or i == 0 and l == 0 then
				local sink = i == 0 and l == 0 or i == -1 and l == 0
				local c = q(i * 21 + 4, l * 18, if sink then -0.2 else 1.1) * A(if sink then 0.16 else (rnd(n) - 0.5) * 0.05, (rnd(n + 9) - 0.5) * 0.14, if sink then -0.1 else 0)
				box(V3(14.5, 2.4, 16), c, "4A3236") box(V3(13, 0.6, 14.4), c * CFrame.new(0, 1.3, 0), "6E5054") neon(V3(0.5, 0.3, 9), c * CFrame.new(2, 1.65, 0) * A(0, 0.5, 0), "FF8A2B") box(V3(4, 0.5, 4), c * CFrame.new(-3, 1.6, 3), "85656A")
			end
		end end
		riders(nil, { arm = { 2.4, 1.2 }, folds = { 0.3, 0.5 }, wide = { 0.9, 0.6 } }) view(6, 21, 28, -4, 1, 32, 64)
	elseif tostring(kind) .. var == "6b" then -- столбы огня бегут по полосам
		ride(18) d0 = s.d
		for i, f in { { 34, -18, 1 }, { 34, 0, 0.5 }, { 34, 18, 0 }, { 86, 18, 1 }, { 86, 0, 0.5 }, { 86, -18, 0 } } do
			Make.part(V3(0.8, 14, 14), q(f[1], f[2], 0.1) * A(0, 0, pi2), C("2B1A1E"), own, nil, Enum.PartType.Cylinder)
			local m = Make.part(V3(0.9, 10.5, 10.5), q(f[1], f[2], 0.2) * A(0, 0, pi2), C(if f[3] == 0 then "8A3A22" else "FF7A1F"), own, nil, Enum.PartType.Cylinder) if f[3] > 0 then m.Material = Enum.Material.Neon end
			if f[3] > 0 then for k = 0, 8 do local h = 26 * f[3] * (1 - k * 0.07) local a = k * 0.7 Make.shard(V3(6 - k * 0.35, h, 6 - k * 0.35), q(f[1], f[2], h / 2) * CFrame.new(math.cos(a) * 1.6, 0, math.sin(a) * 1.6) * A(0, a, 0), C(({ "FF5A1F", "FF8A2B", "FFC93D" })[k % 3 + 1]), own, true) end end
		end
		riders() view(15, 14, 27, 2, 8, 34, 66)
	elseif tostring(kind) .. var == "7a" then -- верхняя дорога по шляпкам
		ride(0, 13.5) d0 = s.d
		local function cap(d, x, y, w, hex) Make.part(V3(y + 2, w * 0.3, w * 0.3), q(d, x, y / 2 - 2) * A(0, 0, pi2), C("EAD9C0"), own, nil, Enum.PartType.Cylinder)
			for i = 0, 3 do Make.part(V3(1.5, w - i * i * 1.0, w - i * i * 1.0), q(d, x, y - 4.2 + i * 1.3) * A(0, 0, pi2), C(hex):Lerp(C("FFFFFF"), i * 0.05), own, nil, Enum.PartType.Cylinder) end
			for i = 0, 5 do local a = i * 1.05 local m = Make.part(V3(0.5, 2.6, 2.6), q(d, x, y + 0.5) * CFrame.new(math.cos(a) * w * 0.27, 0, math.sin(a) * w * 0.27) * A(0, 0, pi2), C("9DFFE4"), own, nil, Enum.PartType.Cylinder) m.Material = Enum.Material.Neon end end
		cap(4, 0, 13, 22, "E0455E") cap(38, 9, 15, 22, "A457F0") cap(74, -4, 17, 22, "E0455E") cap(112, 6, 13, 22, "2FB7E8")
		for i = 0, 5 do for x = -1, 1 do thing(if (i + x) % 2 == 0 then "shroom_o1" else "shroom_o2", 9, q(8 + i * 24, x * 18 + 6, 0)) end end
		for i = 0, 4 do Make.part(V3(0.7, 3, 3), q(24 + i * 6, 3 + i * 1.5, 19 + math.sin(i / 4 * math.pi) * 4) * A(0, pi2, 0), C("FFC928"), own, nil, Enum.PartType.Cylinder) end
		riders() look(q(-36, 24, 31).Position, q(26, 2, 11).Position, 62)
	elseif tostring(kind) .. var == "7b" then -- лоза схватила сани
		ride(-6, nil, 26) d0 = s.d
		local pts = {} local tail0 = q(-7, -6, 3.2).Position
		for i = 0, 22 do local u = i / 22 local a = q(-7 + 26 * u * (1 - u) + 6 * u, -6 + 38 * u, 3 + 22 * math.sin(u * math.pi * 0.62) * u + 2 * math.sin(u * 9) * u) table.insert(pts, a.Position) end
		for i = 1, 22 do local a, b = pts[i], pts[i + 1] local th = 1.3 + 3.4 * (i / 22) rod((b - a).Magnitude + 1, th, CFrame.lookAt((a + b) / 2, b) * A(0, pi2, 0), if i % 2 == 0 then "2FA05A" else "278A4E") if i % 3 == 0 then Make.part(V3(th * 0.8, th * 0.8, th * 0.8), CFrame.new(a + V3(0, -th * 0.45, 0)), C("FF7AD0"), own, nil, Enum.PartType.Ball) end end
		for k = 0, 13 do local a = k / 14 * math.pi * 2.6 local c = party.frame * CFrame.new(math.cos(a) * 3.9, 3 + math.sin(a) * 2.9, 5 + k * 0.16) rod(2.4, 1.25, c * A(0, 0, a + pi2), if k % 2 == 0 then "2FA05A" else "278A4E") end
		thing("shroom_big", 60, q(4, 58, -6))
		riders({ arm = { 1.6, 0.6 }, lean = 0.2 }, { arm = { 2.6, 0.9 }, folds = { 0.2, 0.4 }, wide = { 0.6, 0.6 }, twist = -0.4 }) look(q(-24, -23, 14).Position, q(3, 3, 6).Position, 66)
	elseif tostring(kind) .. var == "8a" then -- порталы меняют полосу
		ride(-18) d0 = s.d
		local function ring(d, x, a, b) for i = 0, 27 do local g = i / 28 * math.pi * 2 local c = q(d, x, 8.4) * A(0, 0, g) neon(V3(2.1, 1.5, 2.2), c * CFrame.new(0, 8.2, 0), a) box(V3(2.3, 0.9, 1.6), c * CFrame.new(0, 9.4, 0), "2A2C66") end
			for i = 0, 3 do local m = neon(V3(0.3, 15 - i * 3.6, 15 - i * 3.6), q(d - i * 0.2, x, 8.4) * A(0, pi2, 0), b) m.Shape = Enum.PartType.Cylinder m.Transparency = 0.35 + i * 0.12 m.Color = C(a):Lerp(C("FFFFFF"), i * 0.22) end end
		ring(30, -18, "2FA8FF", "2FA8FF") ring(30, 18, "FF8A1F", "FF8A1F") thing("space_o1", 12, q(30, 0, 0))
		ring(112, 18, "2FA8FF", "2FA8FF") ring(112, -18, "FF8A1F", "FF8A1F") thing("space_o2", 12, q(70, -18, 0)) thing("space_o1", 12, q(70, 0, 0))
		riders() view(-6, 15, 28, -2, 6, 36, 68)
	else -- невесомость
		ride(4, 20) d0 = s.d
		for _, o in Rig.root:GetDescendants() do if o:IsA("BasePart") and not o:IsDescendantOf(own) and (o.Size.X == 56 or o.Size.X == 3.4 or o.Size.X == 150 or o.Size.X > 1000) then local z = -(o.Position.Z - q(0).Position.Z) if o.Size.X > 200 or z > 12 and z < 130 then o.Transparency = 1 for _, c in o:GetChildren() do if c:IsA("Texture") then c:Destroy() end end end end end
		for i = 1, 11 do thing(if i % 2 == 0 then "space_o1" else "space_o2", 7 + rnd(i) * 9, q(28 + i * 11, (i % 3 - 1) * 20 + (rnd(i + 3) - 0.5) * 5, 5 + rnd(i + 6) * 26) * A(rnd(i) * 3, rnd(i + 1) * 6, rnd(i + 2) * 3)) end
		for i = 0, 6 do Make.part(V3(0.7, 3, 3), q(20 + i * 8, 4 + math.sin(i * 0.7) * 9, 22 + math.sin(i * 0.9) * 5) * A(0, pi2 + i * 0.4, 0), C("FFC928"), own, nil, Enum.PartType.Cylinder) end
		party.frame *= A(0.12, 0.1, 0.22) party.sled:place(party.frame) Rig.flush()
		sit(driver, front() * CFrame.new(0, 1.6, 0), { arm = { 1.9, 1.3 }, folds = { 0.4, 0.5 }, hip = { 0.7, 0.3 }, knee = { 0.8, 0.5 } })
		sit(friend, back() * CFrame.new(0.6, 5.5, 0.8) * A(-0.9, 0.3, 0.5), { arm = { 2.6, 1.6 }, folds = { 0.3, 0.4 }, wide = { 0.8, 1.1 }, hip = { 0.9, 0.1 }, knee = { 0.6, 1.0 } })
		view(17, 31, 29, 2, 17, 26, 66)
	end
	shot(tag, "3d")
elseif what == "toss" then -- как каждый хранитель избавляется от друга
	local Zones = require(Shared.Zones)
	RunView.begin(false, 5, State.data.stats, nil, nil, kind, 8) lead = 70 s.d = Zones.list[kind].start + 1000 go(3.2) World.zone(kind)
	s.d += 0 local y = Guard.rig
	y:place(plain(s.d - 44, 0, 0)) Rig.flush()
	local function add(n, a, b, c) for _, o in y.nodes do if o.name == n then o.rot *= CFrame.fromEulerAnglesYXZ(a, b or 0, c or 0) end end end
	local function hold() y:place(y.root) Rig.flush() end
	local function N(n) return y:node(n) end
	local function R(x, h, z) return y.root * CFrame.new(x, h, z) end
	-- Цепь суставов тянется концом к точке.
	local function reach(names, tip, target, wide, face)
		local rnd, best = Random.new(4), 1e9
		local list, keep = {}, {}
		for _, n in names do for _, o in y.nodes do if o.name == n then table.insert(list, o) table.insert(keep, o.rot) end end end
		for n = 1, 1500 do
			local k = if n < 600 then wide or 1 elseif n < 1100 then 0.35 else 0.08
			for i, o in list do o.rot = keep[i] * CFrame.fromEulerAnglesYXZ(rnd:NextNumber(-k, k), rnd:NextNumber(-k, k), rnd:NextNumber(-k, k) * 0.4) end
			y:place(y.root)
			local far = (y:node(tip).Position - target).Magnitude if face then far += 9 * (1 - y:node(tip).LookVector:Dot(face)) + 3 * (1 - y:node(tip).UpVector.Y) end
			if far < best then best = far for i, o in list do keep[i] = o.rot end end
		end
		for i, o in list do o.rot = keep[i] end hold()
	end
	local LIMP = { hip = { 0.5, -0.3 }, knee = { 0.4, 1.0 }, arm = { 2.5, 1.9 }, folds = { 0.2, 0.3 }, wide = { 0.5, 1.0 }, fold = 0.2, lean = 0.1, neck = 0.2 }
	local function cut(e, a, fov) look(R(e[1], e[2], e[3]).Position, R(a[1], a[2], a[3]).Position, fov or 50) end
	sit(driver, front(), { turn = 1.4, arm = { 1.0, 1.0 } })
	if kind == 1 then
		add("Head", 0.15, 0.3) add("Jaw", -0.3) reach({ "ArmL1", "ArmL2" }, "ArmL3", R(-19, 37, -4).Position, 2)
		free(friend, R(-23, 47, 10) * A(0.6, 0.8, 2.4), LIMP) cut({ -34, 15, -48 }, { -6, 25, 0 }, 58)
	elseif kind == 2 then -- зубами за шиворот и мотает
		add("Neck", 0.2, 0, 0.25) add("Head", 0.1, 0.45, 0.45) add("Jaw", -0.35) hold()
		local h = N("Jaw") free(friend, h * CFrame.new(0.4, -0.6, -8.4) * A(0, pi2, 0) * A(0, 0, 0.5) * A(-1.2, 0, 0) * CFrame.new(0, -2.2, 0), { hip = { -0.4, 0.5 }, knee = { 0.5, 0.2 }, arm = { 1.4, 0.4 }, folds = { 0.2, 0.2 }, wide = { 1.2, 1.4 }, fold = 0.2, lean = 0, neck = 0.3 })
		cut({ -19, 21, -34 }, { 0, 19, -9 }, 48)
	elseif kind == 3 then -- отбивает хвостом
		add("Body", 0, 0.5) add("Head", 0, 0.9) add("Jaw", -0.35) add("Neck", 0, 0.5) reach({ "Tail", "Tail2" }, "Tail3", R(-21, 20, 8).Position, 1.1)
		free(friend, R(-27, 31, 4) * A(0.4, 0.6, 1.9), LIMP) for i = 1, 6 do ball(R(-23 - i * 0.7, 23 + i * 1.2, 6 - i * 0.4).Position, 1.9 - i * 0.22) end cut({ -30, 22, -50 }, { -8, 18, 3 }, 54)
	elseif kind == 4 then -- пасть захлопывается, друг держит её распоркой
		add("Neck", 0.1) add("Head", 0.12, 0.1) add("Jaw", -0.62) hold()
		local h = N("Jaw") free(friend, h * CFrame.new(-0.6, 3.5, -5.2) * A(0.25, math.pi, 0), { hip = { 0.5, -0.3 }, knee = { 0.6, 0.5 }, arm = { 2.9, 2.9 }, folds = { 0.35, 0.35 }, wide = { 0.35, 0.35 }, fold = 0.3, lean = 0, neck = 0.2 }) cut({ -17, 25, -36 }, { 0, 24, -12 }, 46)
	elseif kind == 5 then -- перекидывает со щупальца на щупальце
		reach({ "TentBL", "TentBL2" }, "TentBL3", R(-13, 27, -17).Position, 0.7) reach({ "TentBR", "TentBR2" }, "TentBR3", R(16, 24, -15).Position, 0.7)
		local c = N("TentBL3") free(friend, CFrame.new(c.Position + V3(-4.5, 3.6, 0)) * y.root.Rotation * A(0, math.pi + 0.4, 0) * A(0, 0, math.pi + 0.25), LIMP) cut({ -14, 24, -58 }, { -2, 22, -4 }, 52)
	elseif kind == 6 then -- чихнул дымом: друг весь в саже
		add("Neck2", -0.2) add("Head", -0.1, 0.25) add("Jaw", -0.25) hold()
		for _, o in friend.model:GetDescendants() do if o:IsA("BasePart") then o.Color = C("2B2527") elseif o:IsA("BodyColors") then for _, k in { "HeadColor3", "LeftArmColor3", "RightArmColor3", "TorsoColor3", "LeftLegColor3", "RightLegColor3" } do o[k] = C("2B2527") end end end
		for i, h in hats[friend] do h[1].Color = C(if i == 1 then "4A2A2A" else "4A4444") end
		local h = N("Head") free(friend, h * CFrame.new(0.3, 3.1, -7.6) * A(0, math.pi, 0), { hip = { 1.5, 1.4 }, knee = { 1.2, 1.4 }, arm = { 0.5, 0.5 }, folds = { 0.3, 0.3 }, wide = { 0.5, 0.5 }, fold = 0.3, lean = 0, neck = -0.1 })
		for i = 1, 12 do local b = Rig.static("snowball", 1.2 + rndm(i) * 2.6, h * CFrame.new((rndm(i + 4) - 0.5) * 9, 5 + rndm(i + 8) * 9, -7 + (rndm(i + 2) - 0.5) * 6), { Main = "4A4246" }, Rig.root) for _, o in b:GetDescendants() do if o:IsA("BasePart") then o.Color = C(if i % 2 == 0 then "5A5054" else "3E373A") end end end
		cut({ -17, 36, -50 }, { 0, 31, -13 }, 46)
	elseif kind == 7 then -- две головы тянут его в разные стороны, третья смотрит
		local c = R(0, 19.5, -23).Position local r = y.root.RightVector
		reach({ "NeckBL", "NeckBL2", "HeadBL" }, "JawBL", c - r * 10.5 - y.root.LookVector * 1.5, 0.9, r) reach({ "NeckBR", "NeckBR2", "HeadBR" }, "JawBR", c + r * 10.5 - y.root.LookVector * 1.5, 0.9, -r)
		add("JawBL", -0.3) add("JawBR", -0.3) add("NeckA2", -0.1) add("HeadA", -0.7) add("JawA", -0.2) hold()
		free(friend, CFrame.new(c) * y.root.Rotation * A(0, math.pi, 0) * A(0, 0, pi2 - 0.08), { hip = { 0.1, -0.1 }, knee = { 0, 0 }, arm = { 3.0, 3.1 }, folds = { 0, 0 }, wide = { 0.1, 0.1 }, fold = 0, lean = 0, neck = 0.1 }) cut({ -7, 21, -54 }, { 0, 21, -8 }, 46)
	else -- вдыхает: друг держится за ухо, как флаг
		add("Head", -0.15, 0.1) add("Jaw", -0.5) hold()
		free(friend, CFrame.new(N("Jaw").Position + y.root.LookVector * 15 + V3(0, 1, 0)) * y.root.Rotation * A(0, 0.25, 0) * A(-pi2 + 0.25, 0, 0) * A(0, 2.4, 0), { hip = { -0.2, 0.3 }, knee = { 0.4, 0.2 }, arm = { 3.0, 2.4 }, folds = { 0.05, 0.3 }, wide = { 0.1, 0.6 }, fold = 0.1, lean = -0.2, neck = 0.3 })
		for i = 1, 16 do local a = i * 0.9 box(V3(0.7, 0.7, 0.7) * (0.6 + rndm(i) * 1.6), R(math.cos(a) * (3 + i * 0.8), 30 + math.sin(a) * (3 + i * 0.7), -26 - i * 1.3) * A(i, i, i), ({ "FF6BF2", "8A7BFF", "7FE3FF" })[i % 3 + 1]) end
		cut({ -34, 31, -52 }, { 0, 29, -20 }, 52)
	end
	shot("r_toss" .. kind, "3d")
elseif what == "ammo" then -- чем кидаются в каждом мире
	start() local wall = cam wall.CFrame = CFrame.identity
	local function P2(k) return CFrame.new(((k - 1) % 4 - 1.5) * 7, 1700 - math.floor((k - 1) / 4) * 7.5, 0) * A(0, math.pi, 0) end
	for k = 1, 8 do local z = require(Shared.Zones).list[k] local q = P2(k) q = (q - q.Position) + V3(q.X * 1.103, 1696.25 + (q.Y - 1696.25) * 1.103, -3.4) box(V3(7.2, 7.7, 0.5), q, "FFFFFF") box(V3(6.8, 7.3, 0.5), q + V3(0, 0, 0.1), "FFFFFF").Color = z.ground end
	local function B(k, d, x, yy, zz, hex, neon) local p = Make.part(V3(d, d, d), P2(k) * CFrame.new(x, yy, zz), C(hex), own, nil, Enum.PartType.Ball) if neon then p.Material = Enum.Material.Neon end return p end
	local function K(k, size, c, hex, neon) local p = box(size, P2(k) * c, hex) if neon then p.Material = Enum.Material.Neon end return p end
	local function Y(k, len, d, c, hex) return Make.part(V3(len, d, d), P2(k) * c * A(0, 0, pi2), C(hex), own, nil, Enum.PartType.Cylinder) end
	Rig.static("snowball", 4, P2(1) * CFrame.new(0, -2, 0) * A(0.4, 0.5, 0.3), nil, own)
	for i = 0, 6 do Y(2, 0.62, 2.0 + 2.0 * math.sin((i + 0.8) / 7.4 * math.pi), CFrame.new(0, -1.9 + i * 0.58, 0), if i % 2 == 0 then "F2B233" else "D9922A") end B(2, 1.1, 0, -0.5, -1.7, "4A2A16") for i = 1, 5 do local a = i * 1.3 local q2 = CFrame.new(math.cos(a) * 2.5, math.sin(a) * 2.1, -1.4) K(2, V3(0.5, 0.32, 0.32), q2, "FFD43D") K(2, V3(0.17, 0.34, 0.34), q2, "2B1A10") K(2, V3(0.1, 0.4, 0.3), q2 * CFrame.new(0, 0.3, 0), "FFFFFF") end
	for i = 0, 11 do local a = i / 12 * math.pi * 2 Make.shard(V3(1.2, 2.4, 1.2), P2(3) * A(0.3, 0, a) * CFrame.new(0, 1.3, 0) * A(i, 0, 0), C(({ "FF4DD8", "4DF3FF", "A98BFF" })[i % 3 + 1]), own, i % 3 == 1) end B(3, 2.7, 0, 0, 0, "5A36D6") B(3, 1.7, 0, 0, -0.8, "FFFFFF", true)
	B(4, 3.4, 0, -0.2, 0, "E8486F") for i = 0, 40 do local u = i / 40 local h2, a = 1 - 2 * u, i * 2.4 local rr = math.sqrt(1 - h2 * h2) local dir = V3(rr * math.cos(a), h2, rr * math.sin(a)) box(V3(0.12, 0.9, 0.12), P2(4) * CFrame.new(0, -0.2, 0) * CFrame.lookAt(dir * 1.95, dir * 3) * A(pi2, 0, 0), "FFF3C4") end for i = 0, 4 do K(4, V3(0.7, 1.1, 0.3), CFrame.new(0, 1.7, 0) * A(0, i * 1.25, 0) * CFrame.new(0, 0, -0.5) * A(-0.7, 0, 0), "FFC93D") end
	Y(5, 0.7, 4.2, CFrame.new(0, -1.5, 0), "C98A4B") Y(5, 1.0, 3.9, CFrame.new(0, -0.8, 0), "FFF6EC") for i = 0, 3 do Y(5, 0.65, 3.3 - i * 0.85, CFrame.new(math.sin(i) * 0.15, 0 + i * 0.5, 0), if i % 2 == 0 then "FF9CCB" else "FFF6EC") end B(5, 1, 0, 2.2, 0, "E8283F")
	for i = 0, 6 do K(6, V3(2.6 - i * 0.12, 2.4, 2.2), CFrame.new(math.cos(i * 1.8) * 0.35, math.sin(i * 1.4) * 0.35, 0) * A(i * 0.9, i * 0.7, i * 0.5), ({ "9FE3FF", "D8F6FF", "6FC6F5" })[i % 3 + 1]).Transparency = 0.12 end for i = 1, 4 do B(6, 0.6, -2 + i * 0.85, 2.2 + (i % 2) * 0.5, 0, "FFFFFF") end
	Y(7, 2.2, 1.5, CFrame.new(0, -1.2, 0), "F1E2C6") for i = 0, 3 do Y(7, 0.62, 4 - i * i * 0.36, CFrame.new(0, 0.2 + i * 0.55, 0), "A457F0") end for i = 1, 5 do B(7, 0.7, math.cos(i * 1.3) * 1.4, 0.7 + (i % 3) * 0.4, -1.35, "9DFFE4", true) end for i = 1, 6 do B(7, 0.35, math.cos(i * 2.1) * 2.4, -1.4 + rndm(i) * 3.8, -1, "C8FF5C", true) end
	for i = 0, 9 do local long = i % 2 == 0 K(8, V3(0.95, if long then 2.6 else 1.2, 0.95), A(0, 0, i / 10 * math.pi * 2) * CFrame.new(0, 0.9, 0), "FFD43D", true) end B(8, 2.3, 0, 0, 0, "FFF3A8", true) for i = 1, 7 do K(8, V3(0.35, 0.35, 0.35), CFrame.new(math.cos(i * 0.9) * 2.6, math.sin(i * 0.9) * 2.6, 0) * A(i, i, i), "FF6BF2", true) end
	for _, h in hats do for _, p2 in h do p2[1].Transparency = 1 end end
	cam.CFrame = CFrame.lookAt(V3(0, 1696.25, 33), V3(0, 1696.25, 0)) cam.FieldOfView = 27 shot("r_ammo1", "3d")
elseif what == "boss" then
	local Zones = require(Shared.Zones)
	RunView.begin(false, 5, State.data.stats, nil, nil, kind, 8) lead = 70 s.d = Zones.list[kind].start + 1300 go(1.5) World.zone(kind)
	local y = Guard.rig
	y:place(plain(s.d - 50, 0, 0)) Rig.flush()
	local out = {} for _, n in y.nodes do local p = y.root:PointToObjectSpace(n.world.Position) table.insert(out, string.format("%s %.0f,%.0f,%.0f", n.name, p.X, p.Y, p.Z)) end
	print(Zones.list[kind].guard .. " рост " .. y.height .. ": " .. table.concat(out, " | "))
	look((y.root * CFrame.new(-28, 22, -62)).Position, (y.root * CFrame.new(0, 14, -4)).Position, 50)
	shot("r_boss" .. kind, "3d")
elseif what == "nodes" then
	start() local out = {} for _, n in Guard.rig.nodes do local p = Guard.rig.root:PointToObjectSpace(n.world.Position) table.insert(out, string.format("%s %.1f %.1f %.1f", n.name, p.X, p.Y, p.Z)) end
	return table.concat(out, "\n") .. "\nрост " .. Guard.rig.height .. " d " .. s.d .. " v " .. s.v
end
return done()
