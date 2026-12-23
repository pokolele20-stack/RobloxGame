-- Погоня покадрово: chase:0 старт, chase:N выход хранителя мира N и поимка, chase:hop прыжки упряжки через препятствие.
local Sim, Zones = require(Shared.Sim), require(Shared.Zones)
local Controls = mod("Controls")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:100", "sun_lion:normal:50" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
local arg = "--ARG"
local input = { steer = 0, jump = false, nitro = false }
Controls.read = function() return { steer = input.steer, jump = false, nitro = false } end
local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do frame(1 / 60, false) end end
RunView.begin(false, 5, State.data.stats)
if arg == "0" then
	local names = { 0.35, 0.65, 0.9, 1.15, 1.6, 2.0, 2.4 }
	local at = 0
	for i, x in names do run(x - at) at = x shot("c0_" .. i, "3d") end
elseif arg == "hop" then
	run(2.6)
	-- едем прямо на препятствие, перед ним звери прыгают; сани в последний миг берут вбок
	local target
	for i = 2, 12 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and not target and math.abs(it.x) < 9 then target = it end end end
	s.d, s.x, s.lead, s.v, s.ghost = target.d - 130, target.x, 150, 130, 9
	local names = {}
	for i = 1, 12 do run(0.075) s.lead = 150 shot("c_hop" .. i, "3d") end
else
	local z = tonumber(arg)
	run(2.6)
	s.d, s.zone, s.lead = Zones.list[z].start - 6, math.max(1, z - 1), 120
	s.ghost = 60
	if z == 1 then s.d = 400 end
	run(0.3)
	if z > 1 then
		local at = 0
		for i, x in { 0.5, 1.2, 1.8, 2.1 } do run(x - at) at = x shot("c" .. z .. "_e" .. i, "3d") end
	end
	run(1) s.lead = 14 run(0.7) shot("c" .. z .. "_g", "3d")
	s.ghost = 0 s.lead = 0.01 s.v = 60 s.slow = 0.8
	for _ = 1, 30 do if not s.caught then s.lead = 0.001 s.slow = 0.8 frame(1 / 60, false) end end
	local at = 0
	for i, x in { 0.2, 0.55, 0.85, 1.3, 2.2, 3.4 } do run(x - at) at = x shot("c" .. z .. "_k" .. i, "3d") end
end
return done()
