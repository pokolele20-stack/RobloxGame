-- Препятствия миров на настоящей дороге (docs/obstacles.md). Готовит кадры без препятствий, расставляет их tools/preview/obst.py по obst_plan.py.
-- Запуск: python3 tools/preview/obst.py base 1   один раз на мир; python3 tools/preview/obst.py 1   кадры; python3 tools/preview/obst.py real 1   модели из черновика.
local kind = tonumber(string.match("--ARG", "%d")) :: number
local real = nil --REAL
local Sim, Double, Guard, Path, Party = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party")
local Controls = mod("Controls")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
local Track = require(Shared.Track)
Track.giantsOf = function() return {} end
Track.wildOf = function() return {} end
Track.chunk = function() return {} end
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
local function look(eye, to, fov) wear() cam.CFrame = CFrame.lookAt(eye, to) cam.FieldOfView = fov end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local own = Instance.new("Folder") own.Name = "Own" own.Parent = Rig.root
local throw = { arm = { 2.4, 1.1 }, folds = { 0.5, 0.6 }, wide = { 0.5, 0.3 }, hip = { 1.45, 1.3 }, twist = 0.3 }
local Zones = require(Shared.Zones)
local base = Zones.list[kind].start + 1500
RunView.begin(false, 5, State.data.stats, nil, nil, kind, 8) lead = 70 s.d = base - 200 go(1) World.zone(kind) s.zone = kind
-- Места кадров: полоса, высота саней, боковая скорость.
for i, ride in { { 0 }, { 18 }, { -18, 9 } } do
	at, high, side = ride[1], ride[2], 0 s.d = base + i * 260 - s.v * 1.5 go(1.5)
	if Guard.rig then Guard.rig:place(CFrame.new(0, -900, 0)) Rig.flush() end
	sit(driver, front(), { arm = { 1.2, 1.2 } }) sit(friend, back(), throw) wear()
	local line = {} -- рамки дороги каждые 4 studs, по ним obst.py ставит предметы и камеры
	for d = -60, 320, 4 do table.insert(line, { Path.frame(s.d + d, 0, 0):GetComponents() }) end
	local chase = { cam.CFrame:GetComponents() }
	if real then
		for _, p in real[i] or {} do
			local r = Rig.new(p.id, p.k and Rig.tall(p.id) * p.k) for n, q in p.rot or {} do r:set(n, q[1], q[2], q[3]) end for n, q in p.shift or {} do r:shift(n, CFrame.new(q[1], q[2], q[3])) end
			r:place(CFrame.new(table.unpack(p.at))) Rig.flush()
		end
	end
	shot("ob" .. kind .. "_" .. i, "3d")
	shots[#shots].line, shots[#shots].chase, shots[#shots].fov = line, chase, cam.FieldOfView
	for _, m in Rig.root:GetChildren() do if real and m:IsA("Model") and string.sub(m.Name, 1, 3) == "ob_" then m:Destroy() end end
end
return done()
