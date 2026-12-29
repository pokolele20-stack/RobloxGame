--!strict
-- Песчаный червь, второй удар: прошивает дорогу стежками, как нитка. Просыпается как в первый раз, ныряет головой вперёд, бугор бежит под дорогу,
-- и тело встаёт кольцом над открытым рядом, уходит в песок и через 0,75 с пути вырастает вторым кольцом в соседнем. Сани проезжают сквозь оба.
-- Тело одно и всё время течёт: первое кольцо пустеет, пока растёт второе. Потом он высовывается впереди: завязался хвостом за шею или хвастает воротником.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Strike = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strike"))
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Thread = require(script.Parent.Parent.Thread)
local one = require(script.Parent:WaitForChild("desert")) :: any
local kin = one.kin

type G = Giants.Giant
type Arc = { a: Vector3, b: Vector3, high: number, long: number, c: any, side: Vector3, squash: number }
local add, puff, step, over = Giants.add, Giants.puff, Giants.step, Giants.over
local UP = Vector3.yAxis
local LINKS, GAP, NOSE = 12, 10.7, 25 -- звенья, между ними, от первого до кончика морды
local DEEP = 210
local GO, IN, FULL = -1.22, -0.64, -0.06 -- нырнул у норы, вышел у дороги, первое кольцо встало
local UNDER = 34 -- столько пути между стежками: под песком тело не видно, поэтому он короче настоящего
local WIDE, HIGH = 20, 47 -- кольцо: от середины до оси тела и высота
local THICK = 17 -- от оси тела до середины саней, чтобы упряжка его не касалась
local HEAP = 7

-- ---------- позы ----------
local poses: { [string]: Giants.Pose } = table.clone(one.poses)
local FLY: Giants.Pose = { Way = { -52, 0, 0, 0, 0.1 }, Gaze = { 0 }, Head = { 4 }, LidL = { 6 }, Jaw = { -30 }, BrowL = { 0, 0, -8, 0, 0.25 }, FeelL1 = { -24, 16 }, FeelL2 = { -26 } }
for name, pose in {
	-- Прицелился: сжался, прищурен, голова клонится туда, куда нырнёт.
	aim = { Way = { 30, 26, 4, 0, 1 }, Gaze = { 0.8 }, Head = { 2 }, LidL = { -34 }, BrowL = { 0, 0, 20, 0, -0.18, -0.05 }, Jaw = { 2 }, CheekL = { 0, 0, 0, -0.45 } },
	dip = { Way = { 40, 8, 10, 0, -0.05 }, Gaze = { 0 }, Head = { -8 }, LidL = { -62 }, Jaw = { 3 }, BrowL = { 0, 0, 14, 0, -0.14 } },
	fly = FLY,
	-- Над проездом косится вниз на сани.
	peer = over(FLY, { Way = { -52, 0, 0, 0, 0.55 }, Gaze = { 0.7 }, Head = { -8 }, Jaw = { -16 }, LidL = { -6 } }),
	dig = over(FLY, { Way = { -52, 0, 0, 0, -0.05 }, Head = { -2 }, LidL = { -114 }, Jaw = { 3 }, BrowL = { 0, 0, 12, 0, -0.1 } }),
	-- Промахнулся: оглянулся на сани, увидел хвост у себя на шее, дёрнул и придушил себя, осел.
	pop = { Way = { 40, 2, 10, 0, 0.4 }, Gaze = { 1 }, Head = { -2, 0, 8 }, LidL = { 6 }, BrowL = { 0, 0, -8, 0, 0.24 }, Jaw = { -8 } },
	find = { Way = { 41, 10, 5, 0, 0.7 }, Gaze = { 0.2 }, Head = { -26, 0, -8 }, LidL = { 12 }, BrowL = { 0, 0, -14, 0, 0.34 }, Jaw = { -30 } },
	tug = { Way = { 52, 12, 2, 0, 0.05 }, Gaze = { 0.2 }, Head = { 16, 0, 6 }, LidL = { 14 }, BrowL = { 0, 0, -16, 0, 0.36 }, Jaw = { -6 }, CheekL = { 0, 0, 0, -0.6 } },
	slump = { Way = { 31, 2, 17, 7, 0 }, Gaze = { 0.6 }, Head = { -18, 0, -16 }, LidL = { -62 }, BrowL = { 0, 0, -16, 0, 0.1 }, Jaw = { -12 }, FeelL1 = { -20 }, FeelL2 = { -24 } },
	-- Попал: набрал воздуха, распахнул воротник и красуется.
	swell = { Way = { 26, 12, 8, 0, -0.05 }, Gaze = { 0.6 }, Head = { -14 }, LidL = { -60 }, Jaw = { 2 }, CheekL = { 0, 0, 0, -0.55 }, BrowL = { 0, 0, 10, 0, -0.1 } },
	flaunt = { Way = { 44, 9, 8, 0, 1.15 }, Gaze = { 0.35 }, Head = { 5 }, LidL = { -60 }, Jaw = { -9 }, BrowL = { 0, 0, -12, 0, 0.3 } },
} :: { [string]: Giants.Pose } do
	poses[name] = pose
end

local main: { Giants.Key } = {}
for _, key in one.main do
	if key.at < -2 then
		table.insert(main, key)
	end
end
for _, key in {
	{ at = -1.78, pose = "notice", ease = "rise" }, { at = -1.62, pose = "notice" }, { at = -1.36, pose = "aim" }, { at = GO, pose = "aim" }, { at = GO + 0.14, pose = "dip", ease = "rise" }, { at = -0.96, pose = "dig" }, { at = -0.74, pose = "dig" },
	{ at = IN + 0.06, pose = "fly", ease = "rise" }, { at = -0.34, pose = "peer" }, { at = -0.24, pose = "peer" }, { at = -0.14, pose = "dig" }, { at = 0.12, pose = "dig" },
	{ at = 0.24, pose = "fly", ease = "rise" }, { at = 0.44, pose = "peer" }, { at = 0.6, pose = "dig" }, { at = 2, pose = "dig" },
} :: { Giants.Key } do
	table.insert(main, key)
end

-- ---------- стежки ----------
local points: { Vector3 } = {}
-- Дуга из песка в песок. grow: насколько она раздалась.
local function bend(arc: Arc, grow: number)
	for i = 0, 12 do
		local a = i / 12 * math.pi
		local u = (1 - math.cos(a)) / 2
		u = 0.5 + (u - 0.5) * (if i == 0 or i == 12 then 1 else grow)
		points[i + 1] = arc.a:Lerp(arc.b, u) + UP * (arc.high * grow * math.sin(a) ^ 0.8)
	end
	arc.c = Thread.curve(points, arc.c)
	arc.long = arc.c.long
end
local function stitch(a: Vector3, b: Vector3, high: number): Arc
	local arc: Arc = { a = a, b = b, high = high, long = 0, c = nil, side = UP:Cross(((b - a) * Vector3.new(1, 0, 1)).Unit), squash = 1 }
	bend(arc, 1)
	return arc
end
-- Звено на дуге, s от её начала. За концами оно уходит вниз всё круче: соседний стежок далеко, а кожа между ними тянется под песком.
local function on(arc: Arc, s: number): CFrame
	local p, way
	if s < 0 then
		p, way = arc.a - UP * (s * s / 12 - s), UP
	elseif s > arc.long then
		local u = s - arc.long
		p, way = arc.b - UP * (u + u * u / 12), -UP
	else
		p, way = Thread.at(arc.c, s)
	end
	return Thread.frame(p, way, way:Cross(arc.side))
end

-- Где морда в секунду t: гладко через { t, путь }.
local function along(keys: { { number } }, t: number): number
	local n = #keys
	local function slope(i: number): number
		local a, b = keys[math.max(i - 1, 1)], keys[math.min(i + 1, n)]
		return (b[2] - a[2]) / (b[1] - a[1])
	end
	if t >= keys[n][1] then
		return keys[n][2] + slope(n) * (t - keys[n][1])
	end
	local i = 1
	while i < n - 1 and t >= keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local u = math.clamp((t - a[1]) / h, 0, 1)
	local v = u * u * (3 - 2 * u)
	return a[2] + (b[2] - a[2]) * v + h * (slope(i) * u * (1 - u) ^ 2 - slope(i + 1) * u * u * (1 - u))
end

-- Кольцо i: d, середина проезда и с какой стороны растёт. В среднем ряду лапы кольца в обоих крайних, в крайнем одна встаёт между закрытыми рядами, другая за бортиком.
local function rings(g: G)
	local data = g.data
	local blows = (g.live or Strike.new(g.spot, g.pace)).blows
	for i = 1, 2 do
		local p, q = blows[i * 2 - 1], blows[i * 2]
		data.free[i], data.at[i] = -p.x - q.x, (p.a + p.b) / 2
	end
	local way = math.sign(data.free[2] - data.free[1]) -- растёт оттуда, куда саням дальше: эта сторона опустеет первой
	for i = 1, 2 do
		local side, d = math.sign(data.free[i]), data.at[i]
		local left, right = if side == 0 then -WIDE elseif side > 0 then -9 else -40, if side == 0 then WIDE elseif side > 0 then 40 else 9
		local a, b = if way > 0 then right else left, if way > 0 then left else right
		data.feet[i] = { a, b }
		data.arcs[i + 1] = stitch(Path.frame(d - 2, a, Giants.floor(a) - 1).Position, Path.frame(d + 2, b, Giants.floor(b) - 1).Position, HIGH)
	end
end

-- Куча песка у ноги кольца: up 0 спрятана, 1 вся.
local function mound(g: G, i: number, d: number, x: number, up: number)
	g.data.heaps[i]:PivotTo(Path.frame(d, x, Giants.floor(x) - 0.4 - (HEAP + 1) * (1 - up)))
end

local WRAP = { { 175, -40, 1.1 }, { 155, -12, 1.1 }, { 128, 4, 1.05 }, { 88, 12, 1 }, { 38, 19, 1 }, { -12, 25, 1 }, { -58, 32, 1.15 }, { -86, 49, 1.35 } } -- хвост вокруг шеи: угол от морды, высота, радиус; кончик торчит сбоку
local function frame(g: G, dt: number)
	local t, data = g.t, g.data
	local clock = (data.clock or 0) + dt
	data.clock = clock
	local i = g.slot.Way
	local way: { number } = data.way
	for n = 1, 6 do
		way[n] = g.now[i + n]
	end
	local away = g.track == "hit" or g.track == "miss"
	local since = g.since
	if g.live and not data.set and t > GO - 0.3 then
		data.set = true
		rings(g)
	end
	if away and not data.away then
		data.away = true
		g.was, g.speed = Vector3.zero, Vector3.zero
		Giants.crush(g, -58, 32, 80, data.farAt - 40)
	end
	if away and since > 0.1 and not data.up then
		data.up = true
		puff(g, "burst", CFrame.new(data.far), 0.2)
		puff(g, "grit", CFrame.new(data.far + UP * 6), 0.2)
		Sound.play("smash", 0.5, 1.3)
	end
	if away and since > (if g.hit then 0.46 else 0.95) and not data.said then
		data.said = true
		Sound.voice("giant_worm", if g.hit then "win" else "pain", nil, 0.8)
	end
	local road = Path.frame(if away then data.farAt else g.at)
	local right, back = road.RightVector, -road.LookVector
	local base = if away then data.far else g.home.Position
	local f = (right * (if away then 0.62 else -0.86) + back * (if away then 0.78 else 0.5)).Unit
	-- Шея покачивается и дышит, поза не стоит.
	local live = math.clamp(way[1] / 30, 0, 1)
	way[1] += math.sin(clock * 2.1) * 1.3 * live
	way[4] += math.sin(clock * 1.4) * 3 * live
	way[2] += math.sin(clock * 2.1 - 0.8) * 1.2 * live
	local wag = if g.track == "main" then step(t, -2.5, -2.38) * (1 - step(t, -2.1, -1.88)) else 0
	if wag > 0 then -- отряхивается, как в первый раз
		local a = (t + 2.5) * 27
		way[4] += math.sin(a) * 6 * wag
		add(g, "Head", 0, math.sin(a - 0.9) * 22 * wag, math.sin(a - 0.9) * 14 * wag)
		way[5] += 0.3 * wag * (0.5 + 0.5 * math.sin(a * 2))
	end
	if g.track == "main" and t > -1.46 and t < GO then
		way[4] += math.sin(clock * 61) * 0.7
		way[5] += math.sin(clock * 47) * 0.05
	end
	local tight = 0 -- насколько затянут хвост
	if g.track == "miss" then
		tight = step(since, 0.95, 1.15) * (1 - step(since, 1.6, 1.8))
		local pull = math.sin(since * 38) * tight
		way[4] += 1.6 * pull
		way[1] += 3.5 * math.sin(since * 14) * tight
		add(g, "Head", 0, 0, 5 * pull)
		way[5] += 0.06 * pull
	elseif g.track == "hit" and since > 0.55 then
		-- Поворачивается то одним боком, то другим, воротник идёт волной.
		local a = math.sin((since - 0.55) * 4.4)
		way[4] += 7 * a
		add(g, "Head", 3 * math.sin(since * 8.8), 26 * a, 9 * a)
		way[5] += 0.05 * math.sin(since * 23) - 0.4 * math.max(0, math.sin((since - 0.75) * 7)) ^ 3 -- раздувает воротник толчками
	end

	if away then
		g.at, data.placeX = data.farAt, -20
	elseif data.launched then
		g.at, data.placeX = data.at[1], 0
	end
	local c, s = kin.neck(g, base, f, way)
	local side = UP:Cross(f)
	local arcs: { Arc } = data.arcs
	local run, w = 0, 0
	if g.track == "main" and t >= GO and data.set then
		if not data.launched then
			data.launched = true
			local L0, L1, L2 = arcs[1].long, arcs[2].long, arcs[3].long
			local two = L1 + UNDER + L2
			data.run = { { GO, c.long - DEEP + NOSE - UNDER - L0 }, { IN, 0 }, { FULL, L1 }, { 0.15, L1 + UNDER }, { 0.66, two }, { 0.96, two + 58 }, { 1.2, two + 170 } }
		end
		run = along(data.run, t) - NOSE
		w = step(t, GO, GO + 0.18)
	end
	-- Кольцо раздаётся навстречу саням и чуть сжимается за ними.
	if w >= 1 then
		for n = 1, 2 do
			local past = g.ride.d - data.at[n]
			local arc = arcs[n + 1]
			arc.squash += ((if past < -6 then 1.03 else 0.95) - arc.squash) * (1 - math.exp(-dt * 9))
			bend(arc, arc.squash + 0.012 * math.sin(clock * 9 + n))
		end
	end
	for n = 1, LINKS do
		local far = (n - 1) * GAP
		local at: CFrame
		if w < 1 then
			local p, dir = Thread.at(c, s - far)
			at = Thread.frame(p, dir, dir:Cross(side))
		end
		if w > 0 then
			-- Чей это стежок: у норы, первое кольцо или второе.
			local q = run - far
			local L1 = data.run[3][2]
			local at2 = if q < -UNDER / 2 then on(arcs[1], q + UNDER + arcs[1].long) elseif q < L1 + UNDER / 2 then on(arcs[2], q) else on(arcs[3], q - L1 - UNDER)
			at = if w >= 1 then at2 else at:Lerp(at2, w)
		end
		g.fixed[if n == 1 then "Body" else "Spine" .. n] = at
	end
	if g.track == "miss" then
		-- Хвост вышел из песка рядом и обмотан вокруг шеи.
		local out = 1 - step(since, 0.12, 0.42) + step(since, 2.05, 2.4)
		local list = data.wrap
		for n, p in WRAP do
			local mid = Thread.at(c, DEEP + math.max(p[2], 0))
			local a = math.rad(p[1] + (if n == #WRAP then 14 * math.sin(clock * 9) else 0))
			list[n] = Vector3.new(mid.X, base.Y, mid.Z) + (f * math.cos(a) + f:Cross(UP) * math.sin(a)) * p[3] * (20 - 4 * tight) + UP * (p[2] + 5 * tight - 60 * out)
		end
		data.tail = Thread.curve(list, data.tail)
		for n = 6, LINKS do
			local p, dir = Thread.at(data.tail, data.tail.long - 14 - (LINKS - n) * GAP)
			local mid = Thread.at(c, DEEP + math.max(p.Y - base.Y, 0))
			g.fixed["Spine" .. n] = Thread.frame(p, -dir, p - mid)
		end
	end
	data.body = g.fixed.Body

	-- Кто задел бок кольца, того песок сдвигает в проезд.
	local low, high = -99, 99
	if data.launched and not away then
		for n = 1, 2 do
			local ahead = data.at[n] - g.ride.d
			local power = (if n == 1 then step(t, IN - 0.16, IN + 0.02) * (1 - step(t, 0.5, 0.75)) else step(t, 0.4, 0.62)) * math.clamp((ahead + 26) / 8, 0, 1) * math.clamp((60 + g.ride.v * 0.1 - ahead) / 8, 0, 1)
			local feet = data.feet[n]
			low = math.max(low, math.min(feet[1], feet[2]) + THICK - 60 * (1 - power))
			high = math.min(high, math.max(feet[1], feet[2]) - THICK + 60 * (1 - power))
		end
	end
	Giants.squeeze(g, dt, low, high)
	kin.frill(g, way[5], clock, w > 0)

	-- Песок: осыпи у норы и там, где он нырнул, бугор бежит под дорогу, кучи у каждой ноги.
	local hum = math.sin(clock * 39) * 0.05
	if away then
		kin.heap(g, "HoleA", base, step(since, 0.02, 0.2) * 1.05 - step(since, if g.hit then 2.7 else 2.4, 3.3) * 1.3 + (if since < 0.4 then hum else 0), 1)
	else
		local boil = step(t, -3.75, -3.15) * (1 - step(t, -3.1, -2.8))
		kin.heap(g, "HoleA", base, (if t < -3.75 then 0.55 else 0.55 + 0.45 * step(t, -3.75, -3.1)) + boil * (0.2 + hum * 3) - step(t, 0.3, 0.8) * 1.5, 0)
	end
	local dive: Vector3 = arcs[1].b
	kin.heap(g, "HoleB", dive, (if away or not data.launched then 0 else step(t, -0.94, -0.82) + hum) - step(t, 0.2, 0.6), 2)
	for n = 1, 2 do
		for k = 1, 2 do
			local x = data.feet[n][k]
			local when = if n == 1 then (if k == 1 then IN else FULL) else (if k == 1 then 0.15 else 0.66)
			local up = if away or not data.set then 0 else step(t, when - 0.02, when + 0.08)
			local d = data.at[n] + (k * 2 - 3) * 2
			if n == 1 and k == 1 and data.set and t > -0.86 and t < IN then
				-- Он ещё под песком: бугор бежит от норы к дороге.
				local u = step(t, -0.86, IN)
				local from = Path.frame(g.spot.d):PointToObjectSpace(dive)
				x, d, up = from.X + (x - from.X) * u, g.spot.d - from.Z + (d - g.spot.d + from.Z) * u, 0.4 + 0.2 * u + hum
				puff(g, "pour", Path.frame(d, x, 1), 0.06)
			end
			mound(g, (n - 1) * 2 + k, d, x, up + (if up > 0 and up < 1 then hum else 0))
			if up >= 1 and t < when + (if k == 1 then 0.7 else 0.75) then
				puff(g, if n == 1 then "pour" else "spray", Path.frame(d, x, 2), 0.05) -- песок сыплется, пока течёт тело
			end
		end
	end
end

-- Нога кольца пробила или вошла в дорогу.
local function foot(n: number, k: number, power: number): (G) -> ()
	return function(g: G)
		local x, d = g.data.feet[n][k], g.data.at[n]
		kin.boom(g, Path.frame(d, x, 0).Position, power)
		if math.abs(x) > 15 then -- бортик под ним ломается
			Giants.crush(g, math.sign(x) * 34, 12, 14, d)
		end
		Giants.shake(d, x, 70, 1)
		Sound.play(if k == 1 then "smash" else "land", 0.6, if k == 1 then 1.2 else 0.9)
	end
end
local cues: { any } = {}
for _, cue in one.cues do
	if cue.at < -2 then
		table.insert(cues, cue)
	end
end
for _, cue in {
	{ at = -1.5, act = function()
		Sound.voice("giant_worm", "effort", nil, 0.7)
	end },
	{ at = GO, act = function(g: G)
		puff(g, "burst", CFrame.new(g.home.Position), 0.15)
		Sound.play("jump", 0.5, 1.4)
	end },
	{ at = -0.86, act = function(g: G)
		kin.boom(g, g.data.arcs[1].b, 1.6)
		Sound.play("land", 0.6, 1.1)
	end },
	{ at = IN + 0.06, act = function(g: G)
		foot(1, 1, 3)(g)
		Sound.voice("giant_worm", "roar", nil, 0.8)
	end },
	{ at = FULL, act = foot(1, 2, 4) },
	{ at = 0.15, act = foot(2, 1, 3) },
	{ at = 0.66, act = foot(2, 2, 4) },
} :: { any } do
	table.insert(cues, cue)
end

local look: Giants.Look = {
	id = one.id, height = one.height, x = one.x, d = one.d, yaw = one.yaw, reach = 0, prop = "hp4_heap",
	poses = poses, main = main, pass = one.pass, soft = one.soft, feet = {}, gaze = one.gaze, frame = frame, cues = cues,
	-- Впереди он появится, когда камера прошла второе кольцо.
	turn = function(g: G): number
		return if g.ride.d > g.data.at[2] + 48 then -1 else 2.4
	end,
	miss = {
		{ at = 0, pose = "under" }, { at = 0.14, pose = "under" }, { at = 0.42, pose = "pop", ease = "back" }, { at = 0.56, pose = "pop" }, { at = 0.72, pose = "find", ease = "back" }, { at = 0.94, pose = "find" },
		{ at = 1.12, pose = "tug", ease = "rise" }, { at = 1.6, pose = "tug" }, { at = 1.85, pose = "slump", ease = "fall" }, { at = 2.1, pose = "slump" }, { at = 2.6, pose = "under", ease = "fall" },
	},
	hit = {
		{ at = 0, pose = "under" }, { at = 0.12, pose = "under" }, { at = 0.32, pose = "swell", ease = "rise" }, { at = 0.44, pose = "swell" }, { at = 0.6, pose = "flaunt", ease = "back" }, { at = 2.4, pose = "flaunt" },
		{ at = 3, pose = "under", ease = "fall" },
	},
	build = function(g: G)
		one.build(g)
		local data = g.data
		data.way, data.free, data.at, data.feet, data.arcs, data.heaps, data.wrap = {}, {}, {}, {}, {}, {}, {}
		data.arcs[1] = stitch(g.home.Position - UP, Path.frame(g.spot.d - 18, 47, -3.4).Position, 52)
		for i = 1, 4 do
			data.heaps[i] = Rig.static("hp4_heap", HEAP, CFrame.new(0, -60, 0), nil, g.folder)
		end
		rings(g)
	end,
	camera = function(g: G, pos: any, look: any)
		-- Камера пролетает кольца посередине и ниже: они проходят вокруг неё.
		if g.track ~= "main" then
			return
		end
		for n = 1, 2 do
			local feet = g.data.feet[n]
			local far = math.abs(g.ride.d + pos.d - g.data.at[n])
			local near = (1 - step(far, 12, 46)) * step(g.t, GO, IN)
			local mid = if g.data.free[n] == 0 then 0 else (feet[1] + feet[2]) / 2
			pos.x += (mid - pos.x) * near
			look.x += (g.data.free[n] - look.x) * near * 0.5
			pos.y += (21 - pos.y) * near
			look.y += 6 * near
		end
	end,
}
return look
