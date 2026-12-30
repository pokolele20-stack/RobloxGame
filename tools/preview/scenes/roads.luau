-- Развилка на три и на четыре дороги, пример для показа: roads:<three|four>,<camera|phone|top>. Дороги рисует настоящий TrackView, что лежит на них, расставлено здесь.
-- three, снег: слева лёд с монетами, прямо спокойно, справа перина из рыхлого снега. four, сладости: четвёртая дорога мармеладный мост, на него подбрасывает желе посередине.
local Controls, Path, Alive, TV = mod("Controls"), mod("Path"), mod("Alive"), mod("TrackView")
local Sim, Track, Fork = require(Shared.Sim), require(Shared.Track), require(Shared.Fork)
local arg = string.split("--ARG", ",")
mod("Yard").plan = function() return nil end
local cam = WS.CurrentCamera
local four, view = arg[1] == "four", arg[2] or "camera"
if view == "phone" then env.view = Vector2.new(844, 390) Controls.device = function() return "touch" end end
local world = if four then 5 else 1
local z = Zones.list[world]
Hud.init()
local pets, t = team({ "frost_narwhal:normal:900", "leaf_pangolin:normal:100", "moss_shoebill:normal:40" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 120000, runs = 9, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
Fork.fill = function() end
local seed, f = 977, nil
for try = 1, 60 do
	seed = 977 + try
	for _, x in Track.ways(seed, Track.wildOf(seed), Track.giantsOf(seed)) do
		if x.zone == world and x.from > z.start + 900 and x.from < z.start + 6000 then f = x break end
	end
	if f then break end
end
f = Track.forkOver(seed, f.at, f.at)
f.three, f.sep, f.kind = true, 108, "heap"
RunView.begin(false, seed, State.data.stats, nil, nil, world, 8, true)
for _ = 1, 140 do frame(1 / 30, false) end
s.giantNext, s.wildNext = 0, 99
local pace = Balance.paceAt(f.from)
s.stats.cruise = pace
Path.hold = 0
s.d, s.v, s.lane, s.x, s.left = f.at - pace * 1.75, pace, 0, 0, 0
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local function step() s.lead, s.ghost = 90, 9 frame(1 / 60, false) end
for _ = 1, 45 do step() end
-- Что на дорогах.
local function put(id, h, at) return Rig.static(id, h, at, nil, Rig.root) end
local function part(size, at, color, neon)
	local p = Instance.new("Part") p.Anchored, p.Size, p.CFrame, p.Color, p.Material = true, size, at, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth p.Parent = Rig.root return p
end
local hex = Color3.fromHex
local function road(d, x, y, side) return Path.frame(d, x, y, nil, side) end
local function coins(d, side, lane, n, arc, gap)
	for i = 0, n - 1 do put("coin", 3.4, road(d + i * (gap or 9), lane * 18, 2.2 + (if arc then math.sin(i / (n - 1) * math.pi) * arc else 0), side)) end
end
-- Щиты над полосами: полоса и есть дорога. Висят на перекладине прямо перед тем местом, где дороги расходятся.
local gate = f.at + pace * 0.2
local base = Path.frame(gate, 0, 0, true, 0)
local wood = hex("8A5A35")
local sign, whole = {}, part
local function part(...) local p = whole(...) sign[#sign + 1] = p return p end
local white = hex("FFFFFF")
local top = if four then 34 else 21.5
for side = -1, 1, 2 do part(Vector3.new(3, top + 6, 3), base * CFrame.new(side * 52, top / 2 - 3, 0), wood) end
part(Vector3.new(108, 2.4, 2.4), base * CFrame.new(0, 21.5, 0), wood)
if four then part(Vector3.new(26, 2.4, 2.4), base * CFrame.new(0, 34, 0), wood) for side = -1, 1, 2 do part(Vector3.new(1.6, 12, 1.6), base * CFrame.new(side * 11, 28, 0), wood) end end
local function board(x, y, kind)
	local at = base * CFrame.new(x, y, 1.6)
	part(Vector3.new(20, 11.4, 1), at * CFrame.new(0, 0, -0.3), white)
	part(Vector3.new(18.4, 9.8, 1), at, hex(({ way = "3FE06A", coin = "FFB52E", no = "FF4A5E", up = "3E9BFF" })[kind]))
	local function bar(px, py, turn, long, wide) part(Vector3.new(long, wide or 1.7, 0.8), at * CFrame.new(px, py, 0.7) * CFrame.Angles(0, 0, math.rad(turn)), white, true) end
	if kind == "way" then bar(-1.7, 1.2, 45, 6.4) bar(1.7, 1.2, -45, 6.4) bar(0, -0.6, 90, 6.6)
	elseif kind == "up" then for k = 0, 1 do bar(-2.2, -1.6 + k * 3.2, 38, 6.6) bar(2.2, -1.6 + k * 3.2, -38, 6.6) end
	elseif kind == "no" then bar(0, 0, 45, 9.4) bar(0, 0, -45, 9.4)
	else for k = -1, 1 do sign[#sign + 1] = put("coin", 6.4, at * CFrame.new(k * 5.2, -0.2, 1.3)) end end
end
board(-31, 14, "coin") board(0, 14, "way") board(31, 14, "no")
if four then board(0, 27, "up") end
part = whole
local a = f.at + f.split * 0.45
if not four then
	-- Слева: лёд и монеты змейкой. Прямо: монеты по середине. Справа: перина, в ней снеговики.
	for i = 0, 5 do put("ob_ice", nil, road(a + 40 + i * 34, (i % 3 - 1) * 18, 0.05, -1)) end
	for i = 0, 5 do coins(a + 20 + i * 34, -1, i % 3 - 1, 4) end
	coins(a + 10, 0, 0, 8, nil, 14)
	local rand = Random.new(4)
	for i = 0, 34 do
		local r = 9 + rand:NextNumber() * 8
		local p = part(Vector3.new(r * 2, r, r * 2), road(a + 24 + i * 7, (rand:NextNumber() - 0.5) * 40, -r * 0.18, 1), hex(if i % 3 == 0 then "E6F3FF" else "FFFFFF"))
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(r, r, r)
	end
	for i = 0, 2 do put("snow_c", 9, road(a + 60 + i * 60, (i - 1) * 16, 1.5, 1)) end
else
	-- Слева монеты и вафли, справа липкий мармелад, прямо желе, с него на мост.
	for i = 0, 3 do coins(a + 20 + i * 40, -1, i % 3 - 1, 4) put("ob_waffle", nil, road(a + 34 + i * 40, ((i + 1) % 3 - 1) * 18, 0, -1)) end
	local goo = { hex("B3125F"), hex("C91F70"), hex("9C0E52") }
	local rand = Random.new(7)
	for i = 0, 26 do
		local r = 10 + rand:NextNumber() * 12
		part(Vector3.new(0.7, r, r), road(a + 20 + i * 8, (rand:NextNumber() - 0.5) * 42, 0.06 + 0.02 * (i % 5), 1) * CFrame.Angles(0, 0, math.pi / 2), goo[i % 3 + 1]).Shape = Enum.PartType.Cylinder
	end
	local pad = f.at + pace * 0.85
	put("ob_jelly", nil, road(pad, 0, 0, 0))
	coins(pad + 8, 0, 0, 7, 17, 8)
	local from, to, up = pad + 52, f.back + 40, 17
	local n = 0
	for d = from, to, 10 do
		n += 1
		local fall = math.max(0, d - (to - 110)) / 110
		local y = up * (1 - fall)
		part(Vector3.new(24, 2.4, 10.4), road(d, 0, y - 1.2, 0), hex(if n % 2 == 0 then "FFF0B8" else "FFE28A"))
		for side = -1, 1, 2 do part(Vector3.new(2.4, 3.6, 10.4), road(d, side * 12.6, y - 0.4, 0), hex(if n % 2 == 0 then "FF5C9E" else "FFFFFF")) end
		if n % 5 == 1 and fall == 0 then for side = -1, 1, 2 do part(Vector3.new(3, up + 2, 3), road(d, side * 11, up / 2 - 2.6, 0), hex("FF8AC9")) end end
	end
	for lane = -1, 1, 2 do for i = 0, 9 do put("coin", 3.4, road(from + 6 + i * 9, lane * 5, up + 2.2, 0)) end end
	for i = 0, 5 do put("candy_a", 14, road(a + 60 + i * 40, (if i % 2 == 0 then 1 else -1) * 21, -1, 0)) end
end
local function cut(name)
	if view == "top" then
		local mid = (f.from + f.to) / 2
		cam.CFrame = CFrame.lookAt(Path.frame(mid - 60, 0, 640, true, 0).Position, Path.frame(mid + 8, 0, 0, true, 0).Position, Vector3.new(0, 0, -1)) cam.FieldOfView = if four then 66 else 50
		for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	end
	if view ~= "top" then -- предложение: перед развилкой камера приподнимается и смотрит дальше
		cam.CFrame = CFrame.lookAt(Path.frame(s.d - 34, 0, 33, nil, 0).Position, Path.frame(s.d + 92, 0, 0, nil, 0).Position) cam.FieldOfView = 62
	end
	shot(name)
end
local marks = if view == "top" then { -1 } else if view == "phone" then { -0.7 } elseif four then { -0.7, -0.28, 0.42 } else { -1.05, -0.5, 0.35 }
for i, m in marks do
	while s.d < f.at + pace * m do step() end
	if m > 0 or view == "top" then for _, p in sign do p.Parent = nil end end -- в игре перекладина у самой камеры гаснет, как балки
	cut(string.format("roads_%s_%s_%d", arg[1], view, i))
end
return done()
