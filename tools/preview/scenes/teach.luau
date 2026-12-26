-- Уроки препятствий в настоящем клиенте. teach:<урок>[_phone][_ru][_pad][_pair]: три кадра: подход, действие, проход. Руль держит бот по той же дорожке.
-- hit_<урок>: не слушаемся, первый удар прощён. aim: пассажир, его первая подсказка. strip_<урок>: 12 кадров по 0,25 с.
local arg = string.split("--ARG", "_")
local what = table.remove(arg, 1)
local mode = if what == "hit" or what == "strip" then what else "three"
if mode ~= "three" then what = table.remove(arg, 1) end
local function has(k) return table.find(arg, k) ~= nil end
local Sim, Lesson, Pieces, Track, Zones2 = require(Shared.Sim), require(Shared.Lesson), require(Shared.Pieces), require(Shared.Track), require(Shared.Zones)
local Controls = mod("Controls")
local zone = ({ steer = 1, duck = 2, ramp = 1, hill = 3, giant = 4, fall = 2, roots = 2 })[what] or 1
for z, kinds in Pieces.OF do for _, k in kinds do if Lesson.OF[k] == what then zone = z end end end
if has("wave") then zone = 3 elseif has("lava") then zone = 6 end
if has("phone") then env.view = Vector2.new(844, 390) end
if has("ru") then mod("L10n").ru = true end
local device = if has("phone") then "touch" elseif has("pad") then "pad" else "keys"
Controls.device = function() return device end
local s
local old = Sim.new Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "snow_markhor:normal:20", "frost_jerboa:gold:6", "leaf_pangolin:normal:20" })
State.set(state({ speed = Zones2.list[zone].need * 1.3 + 200, pets = pets, team = t, best = 100, settings = {} }))
local press = {}
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = p.jump or false, duck = p.duck or false, nitro = false } end
-- Зерно, где урок стоит не слишком далеко.
local learn = { [what] = 0 }
local base = Zones2.list[zone].start
local seed, at = 5, nil
for try = 5, 60 do
	if what == "giant" then
		for _, g in Track.giantsOf(try) do if g.zone == zone and not at then seed, at = try, g.d end end
	else
		for n = base // 200 + 3, base // 200 + (if what == "hill" then 60 else 20) do
			local p = Lesson.find(try, n, nil, function(id) return id == what end, base + 500)
			if p then seed, at = try, p.from break end
		end
	end
	if at then break end
end
if not at then error("урока нет: " .. what) end
RunView.begin(false, seed, State.data.stats, nil, nil, zone, nil, false, nil, nil, learn)
local mine
for i = 1, 130 do frame(1 / 30, false) end
local function sit() for _ = 1, 1 do frame(1 / 60, false) end end
-- До урока проматываем: дорога проходится неуязвимым.
local i = 0
while not s.lesson and i < 4000 do
	i += 1
	s.lead, s.slow = 60, 0
	if at - s.d > 700 then s.d += 120 s.ghost = 1 frame(1 / 60, false) else s.ghost = if what == "giant" then 0 else 0.2 frame(1 / 30, false) end
end
s.ghost = 0
if not s.lesson then error("урок не начался: " .. what .. " " .. s.d .. " " .. at) end
local l = s.lesson
local guide
local items = if what == "giant" then {} else Lesson.items(l, function(n) return Sim.chunk(s, n) end)
local name = table.concat(string.split("--ARG", "_"), "")
local first, acted, t0, n = true, false, s.t, 0
local events = {}
local function snap(k) drawSigns() shot(name .. k) end
for tick = 1, 60 * 12 do
	s.lead = 60
	guide = Lesson.guide(l, items, s, guide)
	local step = guide.steps[1]
	if step and mode ~= "hit" and s.d + s.v / 60 >= step.d then
		if step.act == "jump" then press = { jump = true } elseif step.act == "duck" then press = { duck = true } elseif step.lane and not step.act then press = { steer = step.lane - s.lane } end
		if not acted then acted = tick end
	end
	frame(1 / 60, false)
	local T = s.t - t0
	if mode == "strip" then
		env.far = 500 if tick % 15 == 0 and n < 9 then n += 1 snap(string.format("_%02d", n)) end
	elseif mode == "hit" then
		if l.hit and not acted then acted = tick end
		if acted and (tick == acted + 4 or tick == acted + 40) then snap(tick - acted) if tick > acted + 9 then break end end
		if tick == 60 then snap(0) end
	else
		if tick == 62 then snap("1") end
		if first and (acted and tick == acted + 11 or not acted and l.from > 0 and s.d > l.from + 25) then first = false snap("2") end
		if not s.lesson and not mine then mine = tick end
		if mine and tick == mine + 14 then snap("3") break end
	end
	if not s.lesson and mode == "strip" and tick > 200 then break end
end
return done()
