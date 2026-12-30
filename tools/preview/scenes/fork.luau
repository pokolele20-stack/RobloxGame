-- Развилка из-за саней: fork:<мир>,<heap|rich|shut|bend>,<полоса>,<camera|top|side>,<номер>. Кадры по ходу проезда.
local Controls, Path = mod("Controls"), mod("Path")
local Sim, Track, Fork = require(Shared.Sim), require(Shared.Track), require(Shared.Fork)
local arg = string.split("--ARG", ",")
local world, kind, lane, view, nth = tonumber(arg[1]), arg[2], tonumber(arg[3] or "1"), arg[4] or "camera", tonumber(arg[5] or "0")
if view == "phone" then env.view = Vector2.new(844, 390) end
mod("Yard").plan = function() return nil end -- у человека съёмки нет двора
Hud.init()
local pets, t = team({ "frost_narwhal:normal:900", "leaf_pangolin:normal:100", "moss_shoebill:normal:40" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 120000, runs = 9, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
local seed, f = 977, nil
for try = 1, 40 do
	seed = 977 + try
	local forks, bends = Track.ways(seed, Track.wildOf(seed), Track.giantsOf(seed))
	for _, x in if kind == "bend" then bends else forks do
		if (kind == "bend" and Zones.indexAt(x.from) == world or x.kind == kind and x.zone == world) and x.from > Zones.list[world].start + 900 then f = x break end
	end
	if f then break end
end
RunView.begin(false, seed, State.data.stats, nil, nil, world, 8, true)
for _ = 1, 140 do frame(1 / 30, false) end
s.giantNext, s.wildNext = 0, 99
local pace = Balance.paceAt(f.from)
s.stats.cruise = pace
local from = if kind == "bend" then f.from - 60 else f.from - pace * 1.2
s.d, s.v, s.lane, s.x, s.left = from - 40, pace, lane, lane * 18, lane * 18
Controls.read = function()
	-- Бот: завал перепрыгивает, стены объезжает.
	local at, row = 1e9, {}
	for k = s.d // 200, s.d // 200 + 1 do for _, it in Sim.chunk(s, k) do if (it.kind == "block" or it.kind == "bar") and it.d > s.d and it.d < s.d + pace and not s.taken[it.id] then if it.d < at - 3 then at, row = it.d, {} end if math.abs(it.d - at) < 3 then row[#row + 1] = it end end end end
	local input = { steer = 0, jump = false, nitro = false }
	if row[1] then
		if row[1].model == "heap" then input.jump = at - s.d < pace * 0.42 and not s.air
		else for _, l in { s.lane, s.lane - 1, s.lane + 1, s.lane - 2, s.lane + 2 } do local ok = math.abs(l) < 2 for _, it in row do ok = ok and math.abs(it.x - l * 18 - Sim.base(s)) > it.r + 3 end if ok then input.steer = if s.t - s.leftAt > 0.25 then math.sign(l - s.lane) else 0 break end end end
	end
	return input
end
local shots = 15
local stop = if kind == "bend" then f.to else f.to + 20
local n = 0
local lo, hi = nth * 5 + 1, nth * 5 + 5 -- ответ облака не больше четырёх мегабайт: по пять кадров за раз
while s.d < stop do
	s.lead, s.ghost = 70, 0
	frame(1 / 60, false)
	if s.d > from + (stop - from) * n / shots then
		n += 1
		if view == "top" then
			local cam = WS.CurrentCamera
			cam.CFrame = CFrame.lookAt(Path.frame(s.d + 120, 0, 330, true, 0).Position, Path.frame(s.d + 160, 0, 0, true, 0).Position, Vector3.new(0, 0, -1)) cam.FieldOfView = 70
		end
		if view == "back" then -- глазами пассажира: лицом к хранителю
			mod("Guard").center = true
			local cam = WS.CurrentCamera
			cam.CFrame = CFrame.lookAt(Path.frame(s.d + 6, s.x, 13).Position, Path.frame(s.d - 60, s.x, 6).Position) cam.FieldOfView = 70
		end
		if view == "top" or n >= lo and n <= hi then shot(string.format("fork_%d_%s_%s_%s_%02d", world, kind, tostring(lane), view, n)) end
		if view == "top" and n >= 4 or view ~= "top" and n >= hi then break end
	end
	if n % 4 == 0 then task.wait() end
end
return done()
