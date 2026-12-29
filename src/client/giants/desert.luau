--!strict
-- Песчаный червь, пустыня. Дремлет, положив голову на дюну. Просыпается, ныряет, песок закипает, и он вылетает свечкой. Замечает сани, отклоняется,
-- распахивает воротник, замирает и бросается дугой над дорогой: опасно только место, куда он входит, под дугой можно ехать.
-- Тело идёт по одной кривой, как поезд по рельсам. Потом он высовывается далеко впереди слева и смотрит, чем кончилось.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local Thread = require(script.Parent.Parent.Thread)

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local SAND = { "FFEFC4", "EDBE72" }
local UP = Vector3.yAxis
local HOLE = 66 -- нора справа
local LINK, HEAD, LINKS = 3, 6.9, 12 -- звено хребта и голова в единицах лепки
local DEEP = 210 -- сколько кривой лежит под норой: там прячется тело
local GO = -0.54 -- бросок
local TIE = 10 -- ниже этой высоты шея уже не гнётся, а просто уходит в песок

-- Way: { высота головы над песком, отклон назад, вынос вперёд, вбок, раскрыт ли воротник 0..1, круглость шеи }
local UNDER: Giants.Pose = { Way = { -52, 0, 0, 0, 0 }, Gaze = { 0 }, LidL = { -114 }, Jaw = { 0 } }
local STAND: Giants.Pose = { Way = { 46, 9, 12, 0, 0.42 }, Gaze = { 1 }, Head = { -6 }, LidL = { -11 } }
local DIVE: Giants.Pose = { Way = { 34, 20, 6, 0, -0.05 }, Gaze = { 0 }, Head = { -2 }, LidL = { -62 }, BrowL = { 0, 0, 14, 0, -0.14 }, Jaw = { 3 } }
local poses: { [string]: Giants.Pose } = {
	-- Спит: из дюны торчит одна голова, щекой на песке.
	sleep = { Way = { 7, 0, 10, 0, 0.12 }, Gaze = { 0 }, Head = { -3, 14, 9 }, LidL = { -114 }, BrowL = { 0, 0, -6, 0, -0.1 }, Jaw = { -4 } },
	-- Подскочил: глаза круглые, воротник дёрнулся.
	wake = { Way = { 21, 5, 7, 0, 0.75 }, Gaze = { 0.7 }, Head = { 2 }, LidL = { 10 }, BrowL = { 0, 0, -10, 0, 0.32 }, Jaw = { -10 } },
	gulp = { Way = { 15, 2, 5, 0, 0.1 }, Gaze = { 0.3 }, Head = { 16 }, LidL = { -54 }, CheekL = { 0, 0, 0, -0.3 }, Jaw = { 0 } },
	under = UNDER,
	-- Свечкой вверх, пасть настежь, воротник прижат ветром.
	burst = { Way = { 64, -3, 1, 0, 0.1, 1 }, Gaze = { 0 }, Head = { 26 }, LidL = { -40 }, Jaw = { -38 }, BrowL = { 0, 0, -8, 0, 0.25 }, FeelL1 = { -30, 20 }, FeelL2 = { -30 } },
	hang = { Way = { 69, 2, 4, 0, 0.75, 1 }, Gaze = { 0.2 }, Head = { 8 }, LidL = { 8 }, Jaw = { -30 }, BrowL = { 0, 0, -10, 0, 0.3 }, FeelL1 = { 24, -10 }, FeelL2 = { 30 } },
	-- Осел: шея сложилась под весом головы.
	land = { Way = { 33, 13, 15, 0, 0.3 }, Gaze = { 0.4 }, Head = { -20 }, LidL = { -89 }, Jaw = { -5 }, CheekL = { 0, 0, 0, -0.15, -0.25 } },
	stand = STAND,
	-- Заметил: голова вперёд и вниз, брови домиком внутрь.
	notice = { Way = { 41, 2, 25, 0, 0.62 }, Gaze = { 1 }, Head = { -10, 0, -8 }, LidL = { -27 }, BrowL = { 0, 0, 16, 0, -0.18, -0.05 }, Jaw = { -3 } },
	-- Втягивает воздух и уходит назад, воротник раскрывается цветком.
	inhale = { Way = { 45, 24, 3, 0, 1 }, Gaze = { 0.9 }, Head = { 8 }, LidL = { -5 }, BrowL = { 0, 0, -8, 0, 0.2 }, Jaw = { -30 }, CheekL = { 0, 0, 0, -0.3 } },
	-- Сжался пружиной и держит: щёки надуты, пасть закрыта.
	hold = { Way = { 31, 31, 3, 0, 1.12 }, Gaze = { 0.9 }, Head = { 0 }, LidL = { -32 }, BrowL = { 0, 0, 22, 0, -0.2, -0.05 }, Jaw = { 2 }, CheekL = { 0, 0, 0, -0.55 } },
	dive = DIVE,
	dig = over(DIVE, { LidL = { -114 } }),
	-- Высунулся слева впереди.
	peek = { Way = { 17, 0, 6, 0, 0.15 }, Gaze = { 1 }, Head = { 2, 0, 10 }, LidL = { 6 }, BrowL = { 0, 0, -6, 0, 0.2 } },
	-- Промахнулся: глаза на лоб, челюсть отвисла, воротник повис.
	gape = { Way = { 45, 3, 12, 0, 0.5 }, Gaze = { 1 }, Head = { -6, 0, 12 }, LidL = { 12 }, BrowL = { 0, 0, -14, 0, 0.34 }, Jaw = { -30 } },
	sulk = { Way = { 36, 4, 15, 0, 0.02 }, Gaze = { 0.7 }, Head = { -20, 0, -10 }, LidL = { -59 }, BrowL = { 0, 0, -16, 0, 0.1 }, Jaw = { -2 }, FeelL1 = { -20 }, FeelL2 = { -24 } },
	-- Попал: вытянулся столбом и хохочет.
	proud = { Way = { 56, 8, 8, 0, 1 }, Gaze = { 0.8 }, Head = { 10 }, LidL = { -70 }, BrowL = { 0, 0, -12, 0, 0.24 }, Jaw = { -34 } },
}

local look: Giants.Look

-- Осыпь у норы: где она и насколько поднята, 0 скрыта, 1 вся на виду.
local function heap(g: G, name: string, at: Vector3, high: number, turn: number)
	g.fixed[name] = CFrame.new(at + UP * (high * 7 - 7)) * CFrame.Angles(0, turn, 0)
end

-- Стоящая шея: из норы base, лицом к f. Возвращает кривую, конец которой держит голову.
local points: { Vector3 } = {}
local function neck(g: G, base: Vector3, f: Vector3, way: { number }): (any, number)
	local tall = math.max(way[1], TIE)
	local k = math.clamp((tall - TIE) / 22, 0, 1)
	local back, out, side = way[2] * k, way[3], way[4]
	local r = f:Cross(UP)
	local round = math.clamp(way[6], 0, 1) -- 1: тело тянется прямо вверх, голова туда же
	points[1] = base - UP * DEEP
	points[2] = base - UP * DEEP * 0.5
	points[3] = base - UP * 26
	points[4] = base - UP * 2
	points[5] = base + UP * tall * 0.42 - f * back * 0.75 + r * side * 0.4
	points[6] = base + UP * tall * 0.8 - f * back + r * side * 0.8
	points[7] = base + UP * tall * (1 + 0.06 * round) - f * back * 0.45 * (1 - round) + f * out * 0.55 * (1 - round) + r * side
	points[8] = points[7] + (f * (0.96 - 0.72 * round) + UP * (-0.05 + 0.9 * round)) * (9 + out * 0.4)
	local c = Thread.curve(points, g.data.neck)
	g.data.neck = c
	return c, c.long - math.max(0, TIE - way[1])
end

-- Дуга над дорогой. Ныряет он всегда внутри круга, у дальнего от саней края, и дорогу не покидает. Кто остался в круге, того отодвигает вал песка.
local BESIDE = 17 -- ось тела не ближе этого к середине саней
local THICK = 9.6 -- половина толщины тела
local spots: { Vector3 } = {}
local function arc(g: G, hole: Vector3): any
	local data = g.data
	local blow = g.live and g.live.blows[1]
	local mid = data.mark or if blow then blow.x else -8
	local ed = data.ed or (if blow then (blow.a + blow.b) / 2 else g.spot.d + 13) + 2
	local x = g.ride.x
	if not data.kick then
		data.mark, data.kick, data.x = mid, if x < mid - 5 and mid > -9 then -1 else 1, mid -- kick: в какую сторону от него отбросит сани
	end
	local rim = 1.5 + 11 - THICK
	local want = math.clamp(if data.kick > 0 then x - BESIDE else x + BESIDE, math.max(mid - rim, THICK - 27), math.min(mid + rim, 27 - THICK))
	data.x += (want - data.x) * (1 - math.exp(-g.dt * (if g.t < 0 then 14 else 5)))
	local ex = data.x
	local down = Path.frame(ed, ex, math.max(Giants.floor(ex), -2.4)).Position
	local list = spots
	list[1], list[2], list[3] = hole - UP * DEEP, hole - UP * DEEP * 0.5, hole - UP * 26
	local tall = 66
	for i = 0, 10 do
		local a = i / 10 * math.pi
		local u = (1 - math.cos(a)) / 2
		list[4 + i] = hole:Lerp(down, u) + UP * tall * math.sin(a) ^ 0.92
	end
	list[15], list[16], list[17] = down - UP * 30, down - UP * 130, down - UP * 420
	local c = Thread.curve(list, data.arc)
	data.arc, data.down, data.ed = c, down, ed
	-- Где кривая входит в дорогу: ближайшая к этому месту точка.
	local best, at = math.huge, 0
	for i, p in c.p do
		local far = (p - down).Magnitude
		if far < best then
			best, at = far, c.s[i]
		end
	end
	data.long = at
	return c
end

local PETALS = { { "FrilA", 0, 1 }, { "FrilBL", -0.85, 0.53 }, { "FrilBR", 0.85, 0.53 }, { "FrilCL", -0.88, -0.47 }, { "FrilCR", 0.88, -0.47 } } :: { { any } }

-- Воротник: open 0 прижат, 1 торчит кольцом. fast: треплет ветром. Заодно шевелятся усы.
local function frill(g: G, open: number, clock: number, fast: boolean)
	for n, petal in PETALS do
		local r = Vector3.new(petal[2], petal[3], 0)
		local ripple = math.sin(clock * 3.1 + n * 1.3) * 3 + (if fast then math.sin(clock * 40 + n * 2) * 4 else 0)
		Giants.swing(g, petal[1], Vector3.zAxis:Cross(r), (open - 0.5) * 82 + ripple)
	end
	add(g, "FeelL1", math.sin(clock * 2.6) * 6, math.sin(clock * 1.9) * 5)
	add(g, "FeelR1", math.sin(clock * 2.6 + 1) * 6, -math.sin(clock * 1.9 + 1) * 5)
end

local function frame(g: G, dt: number)
	local t, data, k = g.t, g.data, g.rig.scale
	local clock = (data.clock or 0) + dt
	data.clock = clock
	local i = g.slot.Way
	local way: { number } = data.way or {}
	data.way = way
	for n = 1, 6 do
		way[n] = g.now[i + n]
	end
	local away = g.track == "hit" or g.track == "miss" -- уже слева впереди
	local road = Path.frame(if away then data.farAt else g.at)
	local right, back = road.RightVector, -road.LookVector
	local base = if away then data.far else g.home.Position
	local f = (right * (if away then 0.62 else -0.86) + back * (if away then 0.78 else 0.5)).Unit
	-- Поза никогда не стоит: шея покачивается, дышит.
	local live = math.clamp(way[1] / 30, 0, 1)
	way[1] += math.sin(clock * 2.1) * 1.3 * live
	way[4] += math.sin(clock * 1.4) * 3 * live
	way[2] += math.sin(clock * 2.1 - 0.8) * 1.2 * live
	-- Отряхивает песок.
	local wag = if g.track == "main" then step(t, -2.5, -2.38) * (1 - step(t, -2.1, -1.88)) else 0
	if wag > 0 then
		local a = (t + 2.5) * 27
		way[4] += math.sin(a) * 6 * wag
		add(g, "Head", 0, math.sin(a - 0.9) * 22 * wag, math.sin(a - 0.9) * 14 * wag)
		way[5] += 0.3 * wag * (0.5 + 0.5 * math.sin(a * 2))
	end
	if g.track == "main" and t > -0.95 and t < GO then -- дрожит от натуги
		local hard = step(t, -0.95, -0.7)
		way[4] += math.sin(clock * 61) * 0.7 * hard
		way[5] += math.sin(clock * 47) * 0.05 * hard
	end
	if g.track == "hit" and g.since > 0.7 and g.since < 2.8 then
		local ha = math.sin(g.since * 21)
		way[1] += ha * 2.4
		way[2] += ha * 1.6
		add(g, "Head", 7 * ha)
		add(g, "Jaw", 9 * ha)
		way[5] += 0.12 * ha
	end
	if away then -- коробка сетки едет с ним, иначе его не нарисуют
		g.at, data.placeX = data.farAt, -20
	end
	local c, s = neck(g, base, f, way)
	local b = UP:Cross(f)
	-- Бросок: с шеи на дугу, дальше голова тянет тело за собой.
	local w, run, a = 0, 0, nil :: any
	if g.track == "main" and t >= GO and g.live or data.launched then
		a = if data.arc and (t > 0.6 or away) then data.arc else arc(g, base)
		if not data.launched then
			data.launched = true
			data.from = c.long - DEEP
		end
		local late = t - GO
		local need = data.long - DEEP - HEAD * k - data.from
		local first = 70
		local more = (need - first * -GO) / (GO * GO)
		if t < 0 then
			run = DEEP + data.from + first * late + more * late * late
		else
			local fast = first + 2 * more * -GO
			run = DEEP + data.from + need + fast * t + math.min(t, 1) ^ 2 * 430 -- тянет себя под землю всё быстрее: брюхо не висит перед камерой
		end
		w = if away then 0 else step(t, GO, GO + 0.2)
	end
	local fa = Vector3.zero
	if a then
		local flat = (data.down - g.home.Position) * Vector3.new(1, 0, 1)
		fa = UP:Cross(flat.Unit)
	end
	for n = 1, LINKS do
		local far = (n - 1) * LINK * k
		local p, way2 = Thread.at(c, s - far)
		local at = Thread.frame(p, way2, way2:Cross(b))
		if w > 0 then
			local q, way3 = Thread.at(a, run - far)
			local on = Thread.frame(q, way3, way3:Cross(fa))
			at = if w >= 1 then on else at:Lerp(on, w)
		end
		g.fixed[if n == 1 then "Body" else "Spine" .. n] = at
	end
	data.body = g.fixed.Body
	-- Тело вошло в дорогу: вал песка держит упряжку сбоку, пока хвост не ушёл.
	local low, high = -99, 99
	if data.down and g.track == "main" then
		local ahead = data.ed - g.ride.d
		local power = step(t, -0.13, 0) * (1 - step(t, 0.42, 0.66)) * math.clamp((ahead + 26) / 8, 0, 1) * math.clamp((60 - ahead) / 8, 0, 1)
		if data.kick > 0 then
			low = data.x + BESIDE - 45 * (1 - power)
		else
			high = data.x - BESIDE + 45 * (1 - power)
		end
	end
	Giants.squeeze(g, dt, low, high)
	-- Воротник: в покое полураскрыт на 45 градусов, 0 прижат к шее, 1 торчит кольцом.
	frill(g, way[5], clock, w > 0)
	-- Песок у нор: вспухает перед рывком, дрожит, пока идёт тело, и оседает следом.
	local hum = math.sin(clock * 39) * 0.05
	if away then
		local u = g.since
		heap(g, "HoleA", base, step(u, 0.05, 0.3) * 1.05 - step(u, if g.hit then 3.7 else 2.7, if g.hit then 4.3 else 3.3) * 1.3 + (if u < 0.4 then hum else 0), 1)
	else
		local boil = step(t, -3.75, -3.15) * (1 - step(t, -3.1, -2.8))
		heap(g, "HoleA", base, (if t < -3.75 then 0.55 else 0.55 + 0.45 * step(t, -3.75, -3.1)) + boil * (0.2 + hum * 3) - step(t, 0.55, 0.95) * 1.5, 0)
	end
	local pour = if data.down then math.clamp(t / 0.07, 0, 1) else 0
	heap(g, "HoleB", (if data.down then data.down - right * (data.kick * 3) else base - UP * 60) + UP * 0.2, pour * (0.94 + (if t < 0.9 then hum * 1.4 else 0)) - step(t, 0.95, 1.6) * 1.5, 2)
	if t >= 0 and t < 0.8 and data.down then
		puff(g, "spray", CFrame.new(data.down + right * data.kick * math.min(t * 70, 20)), 0.1) -- песок стеной идёт от норы через сани
	end
	if data.launched and t < 0.62 then
		puff(g, "pour", CFrame.new(g.home.Position), 0.1)
	end
end

local function boom(g: G, at: Vector3, power: number)
	puff(g, "burst", CFrame.new(at), 0.3)
	puff(g, "grit", CFrame.new(at + UP * 4), 0.3)
	Fx.smash(CFrame.new(at + UP * 4), Vector3.zero)
	Fx.shake(power)
end

look = {
	id = "giant_worm", height = 17, x = HOLE, d = 16, yaw = 0, reach = 0, turn = 0.95,
	poses = poses,
	main = {
		{ at = -4.95, pose = "sleep" }, { at = -4.7, pose = "wake", ease = "rise" }, { at = -4.35, pose = "wake" }, { at = -4.18, pose = "gulp" }, { at = -3.86, pose = "under", ease = "fall" }, { at = -3.28, pose = "under" },
		{ at = -2.98, pose = "burst", ease = "rise" }, { at = -2.74, pose = "hang" }, { at = -2.44, pose = "land", ease = "fall" }, { at = -2.08, pose = "stand", ease = "back" }, { at = -1.92, pose = "stand" },
		{ at = -1.72, pose = "notice", ease = "rise" }, { at = -1.45, pose = "notice" }, { at = -1.02, pose = "inhale" }, { at = -0.78, pose = "hold", ease = "soft" }, { at = GO, pose = "hold" },
		{ at = GO + 0.16, pose = "dive", ease = "rise" }, { at = -0.1, pose = "dive" }, { at = 0, pose = "dig" }, { at = 1, pose = "dig" },
	},
	miss = {
		{ at = 0, pose = "under" }, { at = 0.3, pose = "under" }, { at = 0.55, pose = "peek", ease = "back" }, { at = 0.85, pose = "peek" }, { at = 1.1, pose = "gape", ease = "back" }, { at = 1.75, pose = "gape" },
		{ at = 2.1, pose = "sulk" }, { at = 2.5, pose = "sulk" }, { at = 3.1, pose = "under", ease = "fall" },
	},
	-- Задетые сани едут медленнее, поэтому хохот длиннее.
	hit = { { at = 0, pose = "under" }, { at = 0.25, pose = "under" }, { at = 0.6, pose = "proud", ease = "back" }, { at = 2.9, pose = "proud" }, { at = 3.2, pose = "stand" }, { at = 3.9, pose = "under", ease = "fall" } },
	pass = { { at = 0.6, pose = "gulp" }, { at = 1.1, pose = "under", ease = "fall" } },
	soft = {
		FeelL1 = { 15, 0.2, 0.09 }, FeelR1 = { 15, 0.2, 0.09 }, FeelL2 = { 11, 0.16, 0.12 }, FeelR2 = { 11, 0.16, 0.12 }, Tuft = { 10, 0.2, 0 }, CheekL = { 16, 0.25, 0.0 }, CheekR = { 16, 0.25, 0.0 },
		FrilA = { 15, 0.24, 0.05 }, FrilBL = { 16, 0.24, 0.05 }, FrilBR = { 16, 0.24, 0.05 }, FrilCL = { 14, 0.24, 0.05 }, FrilCR = { 14, 0.24, 0.05 }, Jaw = { 24, 0.34, 0.02 }, BrowL = { 22, 0.3, 0 }, BrowR = { 22, 0.3, 0 },
	},
	feet = {},
	gaze = { neck = "Head", head = "Head", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 0, shut = -114 },
	build = function(g: G)
		Giants.cloud(g, "burst", Vector3.new(30, 4, 30), { tex = "smoke", colors = SAND, size = 16, rate = 60, life = 1, speed = 26, up = -14, spin = 60, alpha = 0.12, grow = 1.4 })
		Giants.cloud(g, "grit", Vector3.new(24, 6, 24), { tex = "shard", colors = { "FFE2A0", "D99A45" }, size = 2, rate = 60, life = 1.1, speed = 40, up = -70, spin = 160 })
		Giants.cloud(g, "pour", Vector3.new(16, 3, 16), { tex = "smoke", colors = SAND, size = 9, rate = 40, life = 0.7, speed = 18, up = -8, spin = 60, alpha = 0.2, grow = 1.5 })
		Giants.cloud(g, "spray", Vector3.new(18, 3, 18), { tex = "smoke", colors = SAND, size = 10, rate = 60, life = 0.7, speed = 24, up = -20, spin = 60, alpha = 0.15, grow = 1.4 })
		Giants.cloud(g, "hit", Vector3.new(16, 3, 26), { tex = "smoke", colors = SAND, size = 9, rate = 60, life = 0.8, speed = 14, up = -10, spin = 60, alpha = 0.15, grow = 1.5 })
		Giants.cloud(g, "snore", Vector3.new(3, 2, 3), { tex = "smoke", colors = SAND, size = 4, rate = 14, life = 0.9, speed = 6, up = 10, spin = 40, alpha = 0.4, grow = 1.8 })
		-- Где он высунется после броска: сани в это время ещё подъезжают.
		local far = Giants.far(g, 3.2)
		g.data.farAt, g.data.far, g.data.past = far, Path.frame(far, -62, -2.4).Position, math.max(300, far - g.spot.d + 60)
	end,
	frame = frame,
	camera = function(g: G, pos: any, look: any)
		-- Дуга проходит над камерой: она держится со стороны саней и ниже тела.
		local ed = g.data.ed
		if ed then
			local near = 1 - math.clamp((math.abs(g.ride.d + pos.d - ed) - 40) / 38, 0, 1) -- заранее, пока тело ещё далеко
			near *= step(g.t, -0.3, 0) * (1 - step(g.t, 0.9, 1.1))
			local x = g.data.x
			local free = if g.data.kick > 0 then math.max(pos.x, x + 41) else math.min(pos.x, x - 36)
			local aside = (free - pos.x) * near
			pos.x += aside
			look.x += aside * 0.45 -- взгляд идёт следом, иначе тело вернётся в кадр
			pos.y -= 6 * near
		end
		-- Взгляд выше, пока он летит, чтобы дуга была в кадре.
		local fly = step(g.t, GO - 0.1, GO + 0.25) * (1 - step(g.t, 0.02, 0.24))
		look.y += 5 * fly
		look.x -= 10 * fly
	end,
	cues = {
		{ at = -4.72, act = function(g: G)
			puff(g, "snore", g.rig:node("Head") * CFrame.new(0, 2, -26), 0.3)
			Sound.voice("giant_worm", "effort", nil, 0.6)
		end },
		{ at = -3.95, act = function(g: G)
			puff(g, "pour", CFrame.new(g.home.Position), 0.35)
			Sound.play("land", 0.6, 1)
		end },
		{ at = -3.7, act = function(g: G)
			puff(g, "pour", CFrame.new(g.home.Position), 0.55)
			Sound.play("step", 0.4, 1.6)
			Fx.shake(0.8)
		end },
		{ at = -3.4, act = function()
			Sound.play("step", 0.5, 1.8)
		end },
		{ at = -3.22, act = function(g: G)
			boom(g, g.home.Position, 1.8)
			Sound.play("smash", 0.55, 1.3)
			Sound.voice("giant_worm", "roar", nil, 0.8)
		end },
		{ at = -2.46, act = function(g: G)
			puff(g, "burst", CFrame.new(g.home.Position), 0.15)
			Sound.play("land", 0.5, 1.4)
			Fx.shake(1.2)
		end },
		{ at = -2.3, act = function(g: G)
			puff(g, "grit", CFrame.new(g.home.Position + UP * 40), 0.4)
		end },
		{ at = -1.4, act = function()
			Sound.play("boost", 0.55, 1)
		end },
		{ at = -0.8, act = function()
			Sound.voice("giant_worm", "effort", nil, 0.7)
		end },
		{ at = GO, act = function(g: G)
			boom(g, g.home.Position, 1.4)
			Sound.play("jump", 0.45, 1.5)
		end },
		{ at = 0, act = function(g: G)
			boom(g, g.data.down or g.home.Position, 5)
			if (g.data.x or 0) < -10 then -- край воронки достал до бортика: этот кусок ограды ломается в миг касания
				Giants.crush(g, -31, 4, 24, g.data.ed)
			end
			Sound.play("crash", 0.55, 1.4)
			Sound.play("smash", 0.5, 1.2)
		end },
		{ at = 1.05, act = function(g: G)
			Giants.crush(g, -58, 32, 80, g.data.farAt - 40)
			puff(g, "pour", CFrame.new(g.data.far), 0.3)
			Sound.play("step", 0.5, 1)
		end },
		{ at = 1.35, act = function(g: G)
			puff(g, "burst", CFrame.new(g.data.far), 0.2)
			Sound.voice("giant_worm", if g.hit then "win" else "pain", nil, 0.8)
		end },
	},
}
look.kin = { neck = neck, heap = heap, boom = boom, frill = frill }
return look
