-- Движение мира крупно, проверка по кадрам. ARG: 1w езда по миру w (ветер и волна от саней), 2w удар в мире w, 3w все виды препятствий мира w вблизи,
-- Несколько подряд пишутся слитно: alive:4145.
-- 41 монета и яйцо, 42 подарки, 43 ворота, 44 хранитель валит деревья, 45 падение, 46 47 48 деревья леса, снега и пустыни, мимо проносятся сани и хранитель, 51 костёр, 52 площадь, 53 гнёзда, 54 дорога лагеря, 55 помост с санями, 56 лавка, 57 ворота и доска.
local TV, Path, Track = mod("TrackView"), mod("Path"), require(Shared.Track)
-- Игра оживляет только то, что видит её камера, поэтому съёмочную точку подставляем и ей: запись в неё от RunView не доходит.
local spot = nil
local Env = mod("Env")
do local old = Env.camera Env.camera = function() return if spot then setmetatable({}, { __index = spot, __newindex = function() end }) else old() end end
local function eye(from, to, fov)
	local cam = WS.CurrentCamera
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(from, to), fov or 50
	spot = { CFrame = cam.CFrame, FieldOfView = cam.FieldOfView }
end
if ARG % 100 > 50 then -- лагерь
	_G.Mark = nil
	setup({ "sun_lion:normal:300" }, "sled_husky")
	me.attrs.Nests = "egg_snow@0,egg_candy@0,egg_lava@99999999999"
	Camp.build()
	local base = require(Shared.Plots).frame(1)
	local side = require(Shared.Plots).side(1)
	local views = {
		{ Vector3.new(9, 7, 240), Vector3.new(0, 3.5, 222), 44 }, { Vector3.new(0, 20, 168), Vector3.new(0, 16, 262), 66 },
		{ (base * CFrame.new(side * 17, 11, -4)).Position, (base * CFrame.new(side * 17, 3, -26)).Position, 52 }, { Vector3.new(-10, 9, 110), Vector3.new(30, 8, 176), 60 },
		{ Vector3.new(8, 10, 218), Vector3.new(44, 7, 238), 52 }, { Vector3.new(-6, 10, 218), Vector3.new(-44, 8, 238), 50 }, { Vector3.new(6, 12, -58), Vector3.new(-10, 13, -140), 66 },
	}
	for n in string.gmatch(tostring(ARG), "5(%d)") do
		local v = views[tonumber(n)]
		cut(n)
		for i = 1, 40 + (if n == "3" then 80 else 60) do eye(v[1], v[2], v[3]) frame(1 / FPS, true) eye(v[1], v[2], v[3]) if i > 40 then snap() end end
	end
	return tapeOut()
end
setup(if ARG == 41 then { "frost_jerboa:normal:300" } else { "sun_lion:normal:300", "storm_wolf:normal:300" }, "sled_husky", 1e7) -- за маленьким зверем видно, как собранное прыгает в сани
RunView.begin(false, 5, State.data.stats)
roll(2.6)
local zone, start
local function go(d, v) s.zone, s.d, s.v, s.x, s.lead, s.slow = zone, d, v, 0, 90, 0 mod("Guard").spawn(zone, 1) mod("Guard").chase(4, s, false) World.zone(zone) end
local function find(kinds, from)
	for i = math.floor(from / 200), math.floor(from / 200) + 16 do for _, it in Sim.chunk(s, i) do if it.d > from and kinds[it.kind] and not s.taken[it.id] then return it end end end
	return nil
end
local function run(sec, view, still) for _ = 1, math.floor(sec * FPS) do if still then s.v = 0 end s.lead = 90 s.ghost = 9 frame(1 / FPS) if view then view() end snap() end end
for code in string.gmatch(tostring(ARG), "%d%d") do
local kind, w = math.floor(tonumber(code) / 10), tonumber(code) % 10
zone = if kind == 4 then (if w == 7 then 1 elseif w == 8 then 4 else 2) else w
start = Zones.list[zone].start
cut(code)
spot = nil
if kind == 1 then
	s.stats.cruise = 120
	go(start + 500, 120)
	for _ = 1, 20 do frame(1 / FPS) end
	run(2.4)
elseif kind == 2 then
	s.stats.cruise = 100
	local at = start + 300
	for _, k in { "block", "roller", "swing", "drop", "bounce", "mud" } do
		local it = find({ [k] = true }, at)
		if it and it.d < start + 2900 then
			go(it.d - 60, 100) cut(k)
			for _ = 1, 10 do s.v, s.ghost = 0, 9 frame(1 / FPS) end
			local x = Sim.itemX(it, s.t + 0.5)
			s.v = 100
			local from = it.d
			local side = if x > 0 then -1 else 1
			for _ = 1, 42 do
				s.x, s.vx, s.lead, s.ghost, s.v = s.x + (Sim.itemX(it, s.t) - s.x) * 0.3, 0, 90, 9, 100
				frame(1 / FPS)
				eye(Path.frame(from - 14 + (s.d - from) * 0.3, side * 24, 13).Position, Path.frame(from + 12 + (s.d - from) * 0.3, x, 5).Position, 62) snap()
			end
			at = it.d + 60
		end
	end
elseif kind == 3 then
	for _, k in { "roller", "swing", "pulse", "mud", "bounce" } do
		local it = find({ [k] = true }, start + 200)
		if it and it.d < start + 2900 then
			go(it.d - 70, 0) cut(k)
			for i = 1, 88 do s.v, s.lead, s.d, s.x = 0, 90, it.d - 70, 0 frame(1 / FPS) eye(Path.frame(it.d - 34, 12, 13).Position, Path.frame(it.d, if k == "swing" or k == "roller" then 0 else it.x, if k == "swing" then 14 else 6).Position, 64) if i > 16 then snap() end end
		end
	end
elseif w == 1 then
	s.stats.cruise = 70
	for _, k in { "coin", "egg" } do
		local it = find({ [k] = true }, start + 300)
		go(it.d - 45, 70) cut(k)
		for i = 1, 40 do s.x, s.vx, s.lead, s.ghost, s.v = it.x, 0, 90, 9, 70 frame(1 / FPS) look(-20, 7, 21, 9, -1, 5, 50) snap() end
	end
elseif w == 2 then
	for _, k in { "rage", "magnet", "shield" } do
		local it, at = nil, 400
		repeat it = find({ rage = true, power = true }, at) at = it and it.d or 1e9 until not it or at > 30000 or it.kind == k or it.model == k
		if it and at < 30000 then
			zone = Zones.indexAt(it.d) go(it.d - 50, 0) cut(k)
			for i = 1, 60 do s.v, s.lead, s.d, s.x = 0, 90, it.d - 50, 0 frame(1 / FPS) eye(Path.frame(it.d - 17, it.x + 5, 7).Position, Path.frame(it.d, it.x, 4.5).Position, 46) if i > 8 then snap() end end
		end
	end
elseif w == 3 then
	s.stats.cruise = 90
	go(start - 170, 90)
	for i = 1, 75 do s.lead, s.ghost = 90, 9 frame(1 / FPS) snap() end
elseif w == 4 then
	s.stats.cruise = 90
	go(start + 500, 90)
	for i = 1, 90 do s.lead, s.ghost, s.x, mod("Guard").side = 24, 9, 5, 1 frame(1 / FPS) eye(Path.frame(s.d - 2, -16, 15).Position, Path.frame(s.d - 30, 40, 8).Position, 62) if i > 20 then snap() end end
elseif w == 5 then
	zone = 1 start = 0
	local it = find({ drop = true }, 700)
	s.stats.cruise = 90
	go(it.d - 210, 90)
	for i = 1, 80 do s.lead, s.ghost, s.x = 90, 9, 0 frame(1 / FPS) eye(Path.frame(it.d - 40, 14, 10).Position, Path.frame(it.d, it.x, 9).Position, 66) snap() end
elseif w <= 8 then
	s.stats.cruise = 80
	local at = start + 700
	go(at - 100, 80)
	for i = 1, 100 do s.lead, s.ghost, s.x, mod("Guard").side = 26, 9, 5, 1 frame(1 / FPS) eye(Path.frame(at - 60, 8, 27).Position, Path.frame(at + 20, 44, 6).Position, 60) if i > 15 then snap() end end
end
end
return tapeOut()
