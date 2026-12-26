-- Уроки препятствий в настоящем клиенте. teach:<урок>[_phone][_ru][_pad][_pair]: три кадра: подход, действие, проход. Руль держит бот по той же дорожке.
-- hit_<урок>: не слушаемся, первый удар прощён. strip_<урок>_<a|b|c><0..>: движение, каждый второй кадр из тридцати в секунду, по 6 за запуск. a от начала урока, b вокруг первого нажатия, c вокруг конца.
-- page_<урок>_<0|1>: пять кадров появления и действия, пять кадров действия и итога. again_<урок>: то же препятствие, когда урок пройден.
-- me_<урок> и pal_<урок>: тот же заезд вдвоём глазами каюра и глазами друга, кадры на одних и тех же метрах, в имени кадра время заезда.
-- num_<урок>: числа движения при 24, 30 и 60 кадрах в секунду, без картинок: FPS берётся из хвоста (num_ball_24).
local arg = string.split("--ARG", "_")
local what = table.remove(arg, 1)
local mode = if what == "hit" or what == "strip" or what == "num" or what == "page" or what == "again" or what == "me" or what == "pal" then what else "three"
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
local duo, wire, on = mode == "me" or mode == "pal", {}, {}
local clock, other = 0, nil
if duo then
	Net.On = function(name, f) on[name] = f end
	Net.Send = function(name, ...) table.insert(wire, { t = clock, name = name, ... }) end
	local function human(shirt, skin, legs)
		local look = Instance.new("HumanoidDescription")
		for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
		return m
	end
	local mine = human("1D74D8", "F5CD30", "2B2B4A") other = human("E0489D", "FFD8A8", "3A2B5A")
	local pal = person("Olaf", {}, other) pal.UserId = 22
	me.Character, me.UserId, me.DisplayName = mine, 11, "Me"
	root = mine.HumanoidRootPart env.players = { me, pal }
	other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
end
local party
do local P = mod("Party") local old = P.new P.new = function(...) party = old(...) return party end end
Hud.init() Windows.init() Camp.build()
if duo then mod("PairView").init() mod("DuelHud").init() end
-- На настоящем телефоне клавиш на кнопках нет: Hud решает это по самому устройству, а у облака есть клавиатура.
if device == "touch" then
	for _, o in env.gui:GetDescendants() do if o:IsA("TextLabel") and (o.Text == "Space" or o.Text == "Shift") then o.Parent.Visible = false end end
end
local pets, t = team({ "snow_markhor:normal:20", "frost_jerboa:gold:6", "leaf_pangolin:normal:20" })
State.set(state({ speed = Zones2.list[zone].need * 1.3 + 200, pets = pets, team = t, best = 100, settings = { t_aim = true } }))
local press = {}
Controls.read = function() local p = press press = {} return { steer = p.steer or 0, jump = p.jump or false, duck = p.duck or false, nitro = false } end
-- Зерно, где урок стоит не слишком далеко.
local learn = { [what] = 0 }
local base = Zones2.list[zone].start
local seed, at, plan = 5, nil, nil
for try = 5, 60 do
	if what == "giant" then
		for _, g in Track.giantsOf(try) do if g.zone == zone and not at then seed, at = try, g.d end end
	else
		for n = base // 200 + 3, base // 200 + (if what == "hill" then 60 else 20) do
			local p = Lesson.find(try, n, nil, function(id) return id == what end, base + 500)
			if p then seed, at, plan = try, p.from, p break end
		end
	end
	if at then break end
end
if not at then error("урока нет: " .. what) end
local function start(drive)
	RunView.begin(false, seed, State.data.stats, nil, nil, zone, nil, false, nil, if duo then { drive = drive, id = 22, name = "Olaf", team = me.attrs.Team, sled = "sled_start" } else nil, if mode == "again" then {} else { [what] = 0 })
	if duo then for _ = 1, 6 do frame(1 / 30, false) end mod("PairView").go(1) end
end
start(true)
local mine
local PV = mod("PairView")
if duo then
	-- Каюр едет сам, как в игре, без перемотки; друг смотрит его ленту.
	local marks = { 230, 135, 118, 60, 0, -60, -90, -150 }
	local function ride(drive, tape)
		clock = 0
		local i, k, guide, items, l = 1, 1, nil, nil, nil
		for tick = 1, 60 * 60 do
			clock += 1 / 60
			while tape and tape[i] and tape[i].t + 0.1 <= clock do if tape[i].name == "Pair.Drive" then on["Pair.Tape"](tape[i][1], tape[i][2]) end i += 1 end
			s.lead = 60 s.ghost = if at - s.d > 330 then 1 else 0
			if drive and s.lesson then
				l = l or s.lesson
				items = items or Lesson.items(l, function(n) return Sim.chunk(s, n) end)
				guide = Lesson.guide(l, items, s, guide)
				local step = guide.steps[1]
				if step and s.d + s.v / 60 >= step.d then
					if step.act == "jump" then press = { jump = true } elseif step.act == "duck" then press = { duck = true } elseif step.lane and not step.act then press = { steer = step.lane - s.lane } end
				end
			end
			frame(1 / 60, false)
			if marks[k] and s.d >= at - marks[k] then
				if (mode == "me") == drive then env.far = 500 drawSigns() shot(string.format("%s%s_%d_%.2fs", mode, what, k, s.t)) end
				k += 1
				if not marks[k] and (mode == "me") == drive then break end
			end
			if s.d > at + 420 then break end
			if tick % 20 == 0 then task.wait() end
		end
	end
	ride(true)
	if mode == "me" then return done() end
	local tape = wire wire = {}
	RunView.leave() task.wait(2.4)
	start(false)
	ride(false, tape)
	return done()
end
for i = 1, 130 do frame(1 / 30, false) end
-- До урока проматываем: дорога проходится неуязвимым.
local i = 0
local function near() return if mode == "again" then s.d > plan.from - math.max(s.v, 90) * 2.8 else s.lesson end
while not near() and i < 4000 do
	i += 1
	s.lead, s.slow = 60, 0
	if at - s.d > 700 then s.d += 120 s.ghost = 1 frame(1 / 60, false) else s.ghost = if what == "giant" then 0 else 0.2 frame(1 / 30, false) end
end
s.ghost = 0
if not near() then error("урок не начался: " .. what .. " " .. s.d .. " " .. at) end
local l = s.lesson or plan
local guide
local items = if what == "giant" then {} else Lesson.items(l, function(n) return Sim.chunk(s, n) end)
local name = table.concat(string.split("--ARG", "_"), "")
local part, piece = "a", 0
for _, w in arg do local a, b = string.match(w, "^([abc])(%d+)$") if a then part, piece = a, tonumber(b) end end
local fps = 60 if mode == "num" then for _, w in arg do fps = tonumber(w) or fps end end
local log = {}
local again, over2 = nil, nil -- второе нажатие, конец препятствия
local half = if table.find(arg, "1") then 1 else 0
local close = {} -- самые малые зазоры с комом: сани и звери
local function gaps()
	for _, item in items do
		if item.kind ~= "ball" then continue end
		local bx, bd, r = Pieces.x(item, s.t), Pieces.d(item, s.t), Pieces.size(item, s.t)
		local function gap(who, x, d, w, long)
			local a = math.sqrt(math.max(0, math.abs(bx - x) - w) ^ 2 + math.max(0, math.abs(bd - d) - long) ^ 2) - r
			local key = `{who} ком {item.d // 1}`
			if not close[key] or a < close[key][1] then close[key] = { a, s.d } end
		end
		gap("сани", s.x, s.d, party.sled.size.X / 2, party.sled.size.Z / 2)
		for i, p in party.pets do gap("зверь " .. i, p.x + p.lane * math.cos(p.lean) + p.side, s.d + p.ahead + p.fore, p.body.half, p.rig.size.Z / 2) end
	end
end
local lured = false
local first, acted, t0, n = true, false, s.t, 0
local events = {}
local function snap(k) drawSigns() shot(name .. k) end
for tick = 1, fps * 12 do
	s.lead = 60
	guide = Lesson.guide(l, items, s, guide)
	local step = guide.steps[1]
	if step and mode ~= "hit" and s.d + s.v / fps >= step.d and not (lured and tick < 50) then
		if step.act == "jump" then press = { jump = true } elseif step.act == "duck" then press = { duck = true } elseif step.lane and not step.act then press = { steer = step.lane - s.lane } end
		if not acted then acted = tick elseif not again and tick > acted + 20 then again = tick end
	end
	-- Великан: сани уже стояли на безопасной полосе, учить нечему. Уводим их на опасную, как сделал бы новичок.
	if what == "giant" and not has("wave") and s.giant and tick > 4 and not acted and not lured then
		for _, by in { -1, 1 } do
			if not lured and math.abs(s.lane + by) <= 1 and not guide.steps[1] and #Lesson.route("giant", {}, s.lane + by, s.d, s.v, s.giant) > 0 then press = { steer = by } lured = true end
		end
	end
	frame(1 / fps, false)
	if mode == "num" then gaps() end
	local T = s.t - t0
	if mode == "strip" then
		if not s.lesson and not mine then mine = tick end
		local from = if part == "a" then 2 elseif part == "b" then acted or nil else mine
		if from then
			local k = (tick - from) / 4 - piece * 6
			if k >= 0 and k < 6 and k % 1 == 0 then snap(part .. string.format("%02d", piece * 6 + k)) elseif k >= 6 then break end
		end
	elseif mode == "page" or mode == "again" then
		env.far = 500
		if not acted and l.from > 0 and s.d > l.from - 10 then acted = tick end
		if not mine and (if mode == "again" then s.d > l.to + 14 else not s.lesson) then mine = tick end
		local want = if half == 0 then { 8, 24, 44, acted and acted + 3, acted and acted + 14 } else { again and again + 8 or acted and acted + 30, l.to > 0 and l.to, mine and mine + 6, mine and mine + 30, mine and mine + 62 }
		if mode == "again" then want = { 8, 62, acted and acted + 10, l.to > 0 and l.to, mine and mine + 10 } end
		n = n == 0 and 1 or n
		local at2 = want[n]
		if at2 and (if at2 == l.to then s.d >= l.to or mine else tick >= at2) then snap(string.format("_%02d", half * 5 + n)) n += 1 end
		if half == 1 and mine and n == 2 and l.to <= 0 then n = 3 end
		if n > 5 then break end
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
	local out = {} for k, v in close do table.insert(out, string.format("%s: %.1f на %d", k, v[1], v[2])) end table.sort(out)
	if #out > 0 then return "GAP " .. table.concat(out, "; ") end
	return string.format("NUM %s fps %d наклейка за кадр %.1f точек %.2f град, стрелка %.2f studs %.2f рад рост %.2f, появилась размером %.2f, пропала %.2f, наклейка %s", what, fps, top.slide, top.turn, top.move, top.spin, top.grow, appear, vanish, table.concat(rows, " "))
end
return done()
