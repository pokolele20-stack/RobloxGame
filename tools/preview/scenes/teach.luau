-- Уроки препятствий в настоящем клиенте. teach:<урок>[_phone][_ru][_pad][_pair]: три кадра: подход, действие, проход. Руль держит бот по той же дорожке.
-- hit_<урок>: не слушаемся, первый удар прощён. strip_<урок>_<a|b|c><0..>: движение, каждый второй кадр из тридцати в секунду, по 6 за запуск. a от начала урока, b вокруг первого нажатия, c вокруг конца.
-- num_<урок>: числа движения при 24, 30 и 60 кадрах в секунду, без картинок: FPS берётся из хвоста (num_ball_24).
local arg = string.split("--ARG", "_")
local what = table.remove(arg, 1)
local mode = if what == "hit" or what == "strip" or what == "num" then what else "three"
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
local part, piece = "a", 0
for _, w in arg do local a, b = string.match(w, "^([abc])(%d+)$") if a then part, piece = a, tonumber(b) end end
local fps = 60 for _, w in arg do fps = tonumber(w) or fps end
local log = {}
local first, acted, t0, n = true, false, s.t, 0
local events = {}
local function snap(k) drawSigns() shot(name .. k) end
for tick = 1, fps * 12 do
	s.lead = 60
	guide = Lesson.guide(l, items, s, guide)
	local step = guide.steps[1]
	if step and mode ~= "hit" and s.d + s.v / fps >= step.d then
		if step.act == "jump" then press = { jump = true } elseif step.act == "duck" then press = { duck = true } elseif step.lane and not step.act then press = { steer = step.lane - s.lane } end
		if not acted then acted = tick end
	end
	frame(1 / fps, false)
	local T = s.t - t0
	if mode == "strip" then
		if not s.lesson and not mine then mine = tick end
		local from = if part == "a" then 2 elseif part == "b" then acted or nil else mine
		if from then
			local k = (tick - from) / 4 - piece * 6
			if k >= 0 and k < 6 and k % 1 == 0 then snap(part .. string.format("%02d", piece * 6 + k)) elseif k >= 6 then break end
		end
	elseif mode == "num" then
		local card = env.gui:FindFirstChild("Teach", true) card = card and card:FindFirstChildWhichIsA("ImageLabel", true)
		local row = { t = T, press = acted ~= false }
		if card then row.x, row.w, row.r, row.k = card.Position.X.Offset, card.Size.X.Offset, card.Rotation, card:FindFirstChildWhichIsA("UIScale").Scale end
		row.marks = {}
		local box = Rig.root:FindFirstChild("Teach")
		if box then for i, p in box:GetChildren() do if p.Position.Y > -400 then row.marks[i] = { p.CFrame, p.Size, p.Color } end end end
		row.d = s.d
		table.insert(log, row)
		if not s.lesson and not mine then mine = tick end
		if mine and tick > mine + fps then break end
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
	end
if mode == "num" then
	-- Наибольшая скорость и излом скорости за кадр: наклейка и половины стрелок. Половина сравнивается сама с собой, пока она на своём месте дороги.
	local top = { slide = 0, turn = 0, move = 0, spin = 0, grow = 0 }
	local appear, vanish = 0, 0
	local rows = {}
	for i = 2, #log do
		local a, b = log[i - 1], log[i]
		if a.x and b.x then top.slide = math.max(top.slide, math.abs(b.x - a.x)) top.turn = math.max(top.turn, math.abs(b.r - a.r)) end
		for k, m in b.marks do
			local w = a.marks[k]
			if w and (w[1].Position - m[1].Position).Magnitude < 12 then
				top.move = math.max(top.move, (w[1].Position - m[1].Position).Magnitude)
				top.spin = math.max(top.spin, math.acos(math.clamp(w[1].LookVector:Dot(m[1].LookVector), -1, 1)))
				top.grow = math.max(top.grow, math.abs(w[2].X - m[2].X))
			elseif not w then appear = math.max(appear, math.min(m[2].X, m[2].Z)) end
		end
		for k, w in a.marks do if not b.marks[k] then vanish = math.max(vanish, math.min(w[2].X, w[2].Z)) end end
	end
	for _, at in { 1 / 6, 1 / 3, 0.5, 1, 2 } do for _, r in log do if r.t >= at - 1e-4 then table.insert(rows, string.format("%.2f:%.1f/%.2f", at, r.x or -1, r.r or 0)) break end end end
	return string.format("NUM %s fps %d наклейка за кадр %.1f точек %.2f град, стрелка %.2f studs %.2f рад рост %.2f, появилась размером %.2f, пропала %.2f, наклейка %s", what, fps, top.slide, top.turn, top.move, top.spin, top.grow, appear, vanish, table.concat(rows, " "))
end
return done()
