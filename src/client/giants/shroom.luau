--!strict
-- Гусеница, грибной мир. Катится клубком за санями, обгоняет их, на последнем подскоке раскрывается и встаёт знаком вопроса. Сверху ей на голову падает шляпка.
-- Втягивает воздух, пока щёки не станут шарами, замирает и дует: ветер сносит сани к левому краю, где из земли вылезли грибы-отбойники.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strike = require(Shared:WaitForChild("Strike"))
local Alive = require(script.Parent.Parent.Alive)
local Breeze = require(script.Parent.Parent.Breeze)
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local TrackView = require(script.Parent.Parent.TrackView)

type G = Giants.Giant
type Pose = Giants.Pose
local add, puff = Giants.add, Giants.puff

local function clone(base: Pose, more: Pose): Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end

-- Клубок: каждый стык согнут на BEND градусов брюшком внутрь. Поправки это изгиб, с которым она вылеплена (tools/sculpt/giant_caterpillar.py, SEG).
local BEND = 34
local function coil(k: number, more: Pose): Pose
	local function at(rest: number): { number }
		return { rest * k }
	end
	return clone({
		S1 = at(-BEND - 36), S2 = at(-BEND - 28), S3 = at(-BEND - 14), S4 = at(-BEND - 6), Head = at(-BEND + 4), T2 = at(BEND + 12), T3 = at(BEND), T4 = at(BEND + 6), T5 = at(BEND + 10),
		LidL = { -78 * k }, LegAL = { 20 * k }, LegBL = { 20 * k }, LegCL = { 20 * k }, HornL1 = { 50 * k }, Plume = { 40 * k },
	}, more)
end
local RING = 3.35 -- радиус клубка по оси тела, единицы лепки
local HUB = Vector3.new(0, 1.65 - RING * 0.97, 1.75 - RING * 0.242) -- середина клубка от корня модели
local ROUND = 5.35 -- до земли от середины

local STAND: Pose = { Root = { 0, 0, 0, 0, -2.4 }, Gaze = { 1 }, LidL = { -12 } }
local poses: { [string]: Pose } = {
	coil = coil(1, { Root = { 0, 0, 0, 0, -2.4 } }),
	-- Раскрылась в воздухе: струной, ножки врозь, глаза распахнуты.
	open = {
		Root = { 14, 0, 0, 0, -2.4 }, S1 = { -24 }, S2 = { -18 }, S3 = { -4 }, S4 = { 2 }, Head = { 26 }, T2 = { -10 }, T3 = { -12 }, T4 = { -10 }, T5 = { -10 }, LidL = { 12 }, BrowL = { 0, 0, -10, 0, 0.25 }, Jaw = { -22 },
		LegAL = { 0, 40, 0 }, LegBL = { 0, 50, 0 }, LegCL = { 0, 60, 0 }, HornL1 = { -40 }, HornL2 = { -20 }, Plume = { -30 },
	},
	-- Приземлилась на хвост: перёд по инерции клюёт вниз.
	land = clone(STAND, {
		Root = { 0, 0, 0, 0, -2.4 }, S1 = { -32 }, S2 = { -30 }, S3 = { -18 }, S4 = { -8 }, Head = { 62 }, T2 = { 4 }, T3 = { 3 }, T4 = { -4 }, LidL = { -78 }, CheekL = { 0, 0, 0, -0.35, -0.2 }, Gaze = { 0 },
		LegAL = { 0, 24, 0 }, LegBL = { 0, 24, 0 }, LegCL = { 0, 24, 0 }, HornL1 = { 40 }, HornL2 = { 30 }, Plume = { 30 },
	}),
	-- Взлетела вверх и перетянулась назад.
	up = clone(STAND, {
		S1 = { 6 }, S2 = { 9 }, S3 = { 7 }, S4 = { 4 }, Head = { -22 }, LidL = { 10 }, BrowL = { 0, 0, -10, 0, 0.25 }, LegAL = { 0, 20, 0 }, LegBL = { 0, 26, 0 }, LegCL = { 0, 32, 0 }, HornL1 = { -30 }, T2 = { -3 }, Plume = { -14 }, Gaze = { 0.3 },
	}),
	stand = clone(STAND, {}),
	-- Шляпка упала: присела под ней и зажмурилась.
	plop = clone(STAND, { S1 = { -8 }, S2 = { -10 }, S3 = { 8 }, S4 = { 8 }, Head = { -6 }, LidL = { -78 }, CheekL = { 0, 0, 0, -0.25 }, HornL1 = { 26 }, HornL2 = { 30 }, Gaze = { 0.2 } }),
	-- Заметила сани: шея тянется, хитрый прищур.
	notice = clone(STAND, { S1 = { -4 }, S2 = { -7 }, S3 = { -6 }, S4 = { -4 }, Head = { 20, 0, 9 }, LidL = { -34 }, BrowL = { 0, 0, 10, 0, -0.08 }, LegCL = { 24, 34, 0 }, LegBL = { 10, 24, 0 }, HornL1 = { 14 } }),
	-- Втягивает воздух: тело уходит назад, рот открыт, щёки растут.
	inhale = clone(STAND, {
		S1 = { 7 }, S2 = { 10 }, S3 = { 9 }, S4 = { 7 }, Head = { -32 }, Jaw = { -30 }, CheekL = { 0, 0, 0, -0.9, 0, -0.3 }, LidL = { 6 }, BrowL = { 0, 0, -12, 0, 0.3 }, Gaze = { 0.8 },
		LegAL = { -10, 40, 0 }, LegBL = { -14, 48, 0 }, LegCL = { -20, 56, 0 }, HornL1 = { -18 }, HornL2 = { -14 }, T2 = { -4 }, T3 = { -3 }, Plume = { -18 },
	}),
	-- Полные щёки, губы сжаты, стоит на самом хвосте.
	hold = clone(STAND, {
		S1 = { 11 }, S2 = { 15 }, S3 = { 13 }, S4 = { 6 }, Head = { -44 }, Jaw = { 6 }, Lips = { 0, 0, 0, 0, 0, -0.75 }, CheekL = { 0, 0, 0, -2.0, 0.1, -0.7 }, LidL = { 12 }, BrowL = { 0, 0, -16, 0, 0.42 }, Gaze = { 0.8 },
		LegAL = { -10, 62, 0 }, LegBL = { -14, 70, 0 }, LegCL = { -20, 78, 0 }, HornL1 = { -30 }, HornL2 = { -20 }, T2 = { -7 }, T3 = { -6 }, T4 = { -4 }, Plume = { -34 },
	}),
	-- Выдох: голова выстреливает вперёд и вниз, губы трубочкой.
	whip = clone(STAND, {
		S1 = { -20 }, S2 = { -22 }, S3 = { -14 }, S4 = { -6 }, Head = { 48 }, Jaw = { 4 }, Lips = { 0, 0, 0, 0, 0, -1.75 }, CheekL = { 0, 0, 0, -1.8, 0, -0.7 }, LidL = { -48 }, BrowL = { 0, 0, 20, 0, -0.2, -0.05 }, Gaze = { 0.9 },
		LegAL = { 20, 30, 0 }, LegBL = { 26, 34, 0 }, LegCL = { 30, 38, 0 }, HornL1 = { 46 }, HornL2 = { 40 }, Plume = { 30 },
	}),
	blow = clone(STAND, {
		S1 = { -15 }, S2 = { -17 }, S3 = { -12 }, S4 = { -5 }, Head = { 40 }, Jaw = { 4 }, Lips = { 0, 0, 0, 0, 0, -1.7 }, CheekL = { 0, 0, 0, -1.45, 0, -0.6 }, LidL = { -50 }, BrowL = { 0, 0, 20, 0, -0.2, -0.05 }, Gaze = { 1 },
		LegAL = { 20, 30, 0 }, LegBL = { 26, 34, 0 }, LegCL = { 30, 38, 0 }, HornL1 = { -26 }, HornL2 = { -30 }, Plume = { 16 },
	}),
	-- Воздух кончился: щёки впали, тело откинулось назад.
	empty = clone(STAND, {
		S1 = { 9 }, S2 = { 11 }, S3 = { 8 }, S4 = { 4 }, Head = { -14 }, Jaw = { -8 }, Lips = { 0, 0, 0, 0, 0, -0.7 }, CheekL = { 0, 0, 0, 0.45, 0, 0.2 }, LidL = { -44 }, BrowL = { 0, 0, -8, 0, 0.1 }, Gaze = { 1 },
		LegAL = { 10, 10, 0 }, LegBL = { 10, 10, 0 }, LegCL = { 10, 10, 0 }, HornL1 = { 16 }, HornL2 = { 10 }, Plume = { 6 },
	}),
	-- Увернулись: выпрямилась, моргает, язык набок.
	puzzled = clone(STAND, { S1 = { 3 }, S2 = { 5 }, S3 = { 4 }, S4 = { 2 }, Head = { 4, 0, 16 }, Jaw = { -16 }, LidL = { 10 }, BrowL = { 0, 0, -12, 0, 0.3 }, Gaze = { 1 }, LegCL = { 30, 20, 0 }, HornL1 = { -6 }, HornL2 = { -10 } }),
	-- Дунула до донышка и поперхнулась: согнулась, глаза зажмурены, усики вперёд.
	cough = clone(STAND, {
		S1 = { -15 }, S2 = { -17 }, S3 = { -13 }, S4 = { -8 }, Head = { 30, 0, -6 }, Jaw = { -32 }, CheekL = { 0, 0, 0, 0.3 }, LidL = { -78 }, BrowL = { 0, 0, -16, 0, 0.12 }, Gaze = { 0.2 },
		LegAL = { 24, -8, 0 }, LegBL = { 30, -12, 0 }, LegCL = { 40, -18, 0 }, HornL1 = { 44 }, HornL2 = { 36 }, Plume = { 34 },
	}),
	-- Надулась и смотрит вслед исподлобья: щёки шарами, губы бантиком, лапки в бока.
	pout = clone(STAND, {
		S1 = { 6 }, S2 = { 8 }, S3 = { 5 }, S4 = { 2 }, Head = { 8, 0, 11 }, Jaw = { 6 }, Lips = { 0, 0, 0, 0, 0, -0.95 }, CheekL = { 0, 0, 0, -1.05, 0.2, -0.85 }, LidL = { -46 }, BrowL = { 0, 0, 28, 0, -0.3 }, Gaze = { 1 },
		LegAL = { 6, 44, 0 }, LegBL = { 10, 50, 0 }, LegCL = { 34, 46, 0 }, HornL1 = { 24 }, HornL2 = { 22 }, Plume = { -10 },
	}),
	pant = clone(STAND, { S1 = { -9 }, S2 = { -9 }, S3 = { -4 }, S4 = { -2 }, Head = { 20 }, Jaw = { -26 }, LidL = { -40 }, BrowL = { 0, 0, -14, 0, 0.1 }, Gaze = { 0.5 }, HornL1 = { 30 }, HornL2 = { 36 }, LegAL = { 26 }, LegBL = { 26 }, LegCL = { 26 } }),
	-- Снесло: ладошки к щекам, хихикает.
	giggle = clone(STAND, { S1 = { 2 }, S2 = { 3 }, S3 = { 4 }, S4 = { 2 }, Head = { 4 }, Jaw = { -28 }, LidL = { -62 }, BrowL = { 0, 0, -14, 0, 0.25 }, CheekL = { 0, 0, 0, -0.35, 0.22 }, Gaze = { 0.7 }, LegCL = { 44, -20, 0 }, LegBL = { 30, -20, 0 }, HornL1 = { -10 } }),
}

local AWAY: { Giants.Key } = { { at = 1.9, pose = "stand" }, { at = 2.35, pose = "land" }, { at = 2.75, pose = "coil", ease = "back" }, { at = 5, pose = "coil" } }
local function after(list: { Giants.Key }): { Giants.Key }
	for _, key in AWAY do
		table.insert(list, key)
	end
	return list
end

-- ---------- клубок ----------
local START, TOP, FLOOR = -4.5, -1.72, -1.27 -- выкатился рядом с санями, оттолкнулся, встал на хвост
local STEP = 1 / 60
-- Где середина клубка в секунду t: вдоль дороги от саней и вбок. Сначала держится рядом с санями, потом уходит вперёд и тормозит у своего места.
local function lane(g: G, t: number, v: number): number
	local sled = g.spot.d + t * v
	local w = math.clamp((t - START) / 1.1, 0, 1)
	local near = sled - 62 + 172 * w * (2 - w)
	local u = math.clamp((t - START - 1.6) / (FLOOR - START - 1.6), 0, 1)
	u = u * u * (3 - 2 * u)
	return near + (g.spot.d + g.look.d - near) * u
end
local function hop(t: number): number
	-- Подскоки: чем дальше, тем выше последний.
	for _, b in { { START, START + 0.5, 5 }, { START + 0.5, START + 1.02, 7 }, { START + 1.02, START + 1.55, 6 }, { START + 1.55, START + 2.15, 8 }, { START + 2.15, TOP - 0.12, 7 }, { TOP - 0.12, TOP, 1.5 } } do
		if t >= b[1] and t < b[2] then
			local u = (t - b[1]) / (b[2] - b[1])
			return 4 * b[3] * u * (1 - u)
		end
	end
	return 0
end
-- Ставит корень так, чтобы клубок с серединой at был повёрнут на turn. Числа пишутся прямо в позу.
local function ball(g: G, at: Vector3, turn: number, yaw: number, w: number)
	local i = g.slot.Root
	local o, k = g.now, g.rig.scale
	local total = (90 + g.look.yaw + yaw) * math.pi / 180
	local p = at - CFrame.Angles(0, total, 0) * CFrame.Angles(turn, 0, 0) * (HUB * k)
	local want = { turn * 180 / math.pi, yaw, 0, p.X - g.look.x, p.Y, -p.Z }
	for n = 1, 6 do
		o[i + n] += (want[n] - o[i + n]) * w
	end
end

-- ---------- ветер ----------
local BUMPS = 9
local function blowing(g: G): (number, number) -- сила ветра 0..1 и сколько он длится
	local live = g.live
	if live then
		g.data.long = live.blows[1].hold
	end
	local long = g.data.long or 1.3
	return math.clamp(g.t / 0.08, 0, 1) * math.clamp((long - g.t) / 0.16, 0, 1), long
end

local function breath(g: G): number -- дует сама: потом ветер ещё идёт, а губы уже закрыты
	return blowing(g) * (1 - Giants.step(g.t, 0.46, 0.58))
end

-- Вихрь: лента идёт дальше, а по дороге делает оборот над самой землёй, как позёмка. Стоячее кольцо висело бы над дорогой обручем. from и long: где он начинается и сколько тянется.
local function loop(q: number, from: number, long: number, r: number, along: Vector3): Vector3
	local u = math.clamp((q - from) / long, 0, 1)
	local a = 2 * math.pi * u * u * (3 - 2 * u)
	r *= 1.35 - 0.8 * u -- завиток сужается внутрь себя
	local over = along:Cross(Vector3.yAxis) * 0.95 + Vector3.yAxis * 0.35
	return along * (r * math.sin(a)) + over * (r * (1 - math.cos(a)))
end
-- На обороте лента вперёд почти не идёт, иначе петля сплющится и края ленты лягут друг на друга.
local function pause(q: number, from: number, long: number): number
	local u = math.clamp((q - from) / long, 0, 1)
	return (q - 0.62 * long * u * u * (3 - 2 * u)) / (1 - 0.62 * long)
end
local JET, LAST = 0.62, 0.5 -- через сколько из губ вылетает следующая лента; позже этой секунды новых нет
-- Ленты: сперва воздух закручивается к ней в рот, потом широкие струи с завитком летят из губ через дорогу, и порыв ходит поперёк дороги, пока держится ветер.
local function winds(g: G, s: any, clock: number)
	local t, k = g.t, g.rig.scale
	local left = -Path.frame(s.d, 0, 0).RightVector
	local lips = g.rig:node("Lips") * CFrame.new(0, 0, -1.4 * k)
	for i, jet in g.data.jets do
		if t < 0 then
			local u = (t + 0.66 - i * 0.05) / 0.3
			local mouth = g.rig:node("Head") * CFrame.new(0, 0.4 * k, -2.3 * k)
			local function path(q: number): Vector3
				local far, a = 52 * (1 - q) ^ 1.4, i * 1.6 + q * 4.6
				return mouth * Vector3.new(math.cos(a) * far * 0.5, math.sin(a) * far * 0.42, -far - 1)
			end
			Breeze.set(jet, path, math.clamp(u - 0.55, 0, 1), math.clamp(u, 0, 1), function(q: number): number
				return 1 + 6 * (1 - q)
			end, 0.5)
			continue
		end
		-- Каждая лента рождается, пролетает и тает, за ней следующая.
		local born = (i - 1) * JET / 4 - 0.02
		born += math.floor((t - born) / JET) * JET
		local age = t - born
		if t < (i - 1) * JET / 4 - 0.02 or born > LAST then
			Breeze.hide(jet)
			continue
		end
		local goal = Path.frame(s.d + 6 + i * 17, 12 - 14 * (i % 2), 3 + (i * 0.618 % 1) * 6).Position
		-- Струя собирается чуть впереди и ниже губ и густеет не сразу: морду она не закрывает.
		local from = (lips * CFrame.new(0, -0.9 * k, -1.4 * k)).Position
		local len = (goal - from).Magnitude
		local m0, m1 = lips.LookVector * len * 0.75, left * len * 0.9
		local curl = i % 2 -- завиток у каждой второй, остальные идут широкой волной
		local bend = 0.42 + 0.06 * (i % 3)
		local function path(at: number): Vector3
			local q = if curl == 1 then pause(at, bend, 0.42) else at
			local e = math.min(q / 0.6, 1)
			local e2, e3 = e * e, e * e * e
			local p = from * (2 * e3 - 3 * e2 + 1) + m0 * (e3 - 2 * e2 + e) + goal * (3 * e2 - 2 * e3) + m1 * (e3 - e2)
			p += Vector3.new(0, (13 - 6 * curl) * math.sin(q * 7 - clock * 7 + i * 1.9) * q * (1.3 - q), 0)
			if q > 0.6 then
				p += left * ((q - 0.6) / 0.6 * len * 0.9)
			end
			return p + loop(at, bend, 0.42, 14 * curl, left)
		end
		local head, tail = math.clamp(age / 0.27, 0, 1), math.clamp((age - 0.24) / 0.36, 0, 1)
		head = 1 - (1 - head) ^ 1.5
		Breeze.set(jet, path, tail, head, function(q: number): number
			return 3 + 10 * math.sqrt(q)
		end, 0.25 + 0.55 * math.clamp((age - 0.05) / 0.2, 0, 1))
		if i % 2 == 0 and head < 1 then
			puff(g, "ride", CFrame.new(path(head * 0.9)), 0.05)
		elseif head > 0.3 then
			puff(g, "glint", CFrame.new(path((head + tail) / 2)), 0.05)
		end
	end
	local wind = blowing(g)
	for i, gust in g.data.gusts do
		local u = (t - 0.12 - i * 0.15) / 0.62
		local n = math.floor(u)
		if wind <= 0 or u < 0 then
			Breeze.hide(gust)
			continue
		end
		u -= n
		local at, high = s.d + 14 + ((i + n * 2) * 0.618 % 1) * 96, 5 + ((i + n) * 0.382 % 1) * 13
		local turn = 0.3 + ((i * 0.27 + n * 0.41) % 0.35)
		local function path(p: number): Vector3
			local q = if i % 2 == 0 then pause(p, turn, 0.36) else p
			return Path.frame(at + 24 * math.sin(q * 3 + i), 78 - 156 * q, high + (if i % 2 == 0 then 3.5 else 6) * math.sin(q * 8 + i * 2 - clock * 4)).Position + loop(p, turn, 0.36, if i % 2 == 0 then 14 else 0, left)
		end
		local head, tail = math.clamp(u * 1.75, 0, 1), math.clamp(u * 1.75 - 0.7, 0, 1)
		Breeze.set(gust, path, tail, head, function(q: number): number
			return 6 + 5 * math.sin(math.pi * q)
		end, 0.7 * wind)
	end
end

-- Где она встанет, там пусто. Дорога впереди строится по кускам, поэтому место готовится дважды.
local function room(g: G)
	local at = g.spot.d + g.look.d
	TrackView.clearing(at - 50, at + 62, 88, 50)
end
local look: Giants.Look = {
	id = "giant_caterpillar", height = 76, x = 85, d = 66, yaw = 46, reach = 0,
	far = 2600, ahead = { 0.72, 62, 320 }, wake = 4.6,
	turn = function(g: G): number
		return 0.52 -- выдохнула и отвечает, пока сани не проехали. Последний порыв ещё летит через дорогу.
	end,
	poses = poses,
	main = {
		{ at = START, pose = "coil" }, { at = TOP, pose = "coil" }, { at = TOP + 0.24, pose = "open", ease = "rise" }, { at = FLOOR + 0.06, pose = "land", ease = "fall" }, { at = -0.99, pose = "up", ease = "rise" }, { at = -0.9, pose = "stand" },
		{ at = -0.81, pose = "plop", ease = "rise" }, { at = -0.68, pose = "notice", ease = "back" }, { at = -0.62, pose = "notice" },
		{ at = -0.32, pose = "inhale" }, { at = -0.22, pose = "hold", ease = "rise" }, { at = -0.12, pose = "hold" }, { at = 0, pose = "whip", ease = "fall" }, { at = 0.16, pose = "blow", ease = "soft" }, { at = 0.72, pose = "blow" }, { at = 1.3, pose = "empty" }, { at = 1.6, pose = "empty" },
	},
	miss = after({ { at = 0.07, pose = "empty", ease = "rise" }, { at = 0.14, pose = "cough", ease = "fall" }, { at = 0.2, pose = "cough" }, { at = 0.34, pose = "pout", ease = "back" }, { at = 1.1, pose = "pout" }, { at = 1.35, pose = "pant" }, { at = 1.6, pose = "pant" } }),
	hit = after({ { at = 0.08, pose = "empty", ease = "rise" }, { at = 0.13, pose = "empty" }, { at = 0.29, pose = "giggle", ease = "back" }, { at = 1.6, pose = "giggle" } }),
	pass = { { at = 0.5, pose = "notice", ease = "back" }, { at = 1.6, pose = "notice" }, { at = 2.2, pose = "stand" }, { at = 6, pose = "stand" } },
	soft = {
		HornL1 = { 15, 0.2, 0.05 }, HornR1 = { 15, 0.2, 0.05 }, HornL2 = { 19, 0.16, 0.08 }, HornR2 = { 19, 0.16, 0.08 }, CheekL = { 26, 0.3, 0.01 }, CheekR = { 26, 0.3, 0.01 }, BrushA = { 17, 0.2, 0.05 }, BrushB = { 16, 0.2, 0.05 }, BrushC = { 15, 0.2, 0.05 }, BrushD = { 14, 0.2, 0.05 },
		Plume = { 11, 0.2, 0.07 }, ShroomA = { 12, 0.18, 0.05 }, ShroomB = { 14, 0.18, 0.05 }, BrowL = { 24, 0.32, 0.02 }, BrowR = { 24, 0.32, 0.02 }, LegAL = { 19, 0.28, 0.05 }, LegAR = { 19, 0.28, 0.05 }, LegBL = { 19, 0.28, 0.05 }, LegBR = { 19, 0.28, 0.05 }, LegCL = { 19, 0.28, 0.05 }, LegCR = { 19, 0.28, 0.05 },
	},
	feet = {},
	gaze = { neck = "S4", head = "Head", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 10.5 },
	build = function(g: G)
		Giants.cloud(g, "dust", Vector3.new(16, 4, 26), { tex = "smoke", colors = { "BFF5E6", "5FA89E" }, size = 13, rate = 46, life = 0.8, speed = 16, up = 14, spin = 60, alpha = 0.35, grow = 1.5 })
		Giants.cloud(g, "spores", Vector3.new(44, 30, 44), { tex = "glow", colors = { "B8FFE6", "5CFFD0" }, size = 2.2, rate = 36, life = 1.4, speed = 16, up = 10, glow = 1 })
		Giants.cloud(g, "gust", Vector3.new(6, 16, 130), { tex = "leaf", colors = { "FFD23F", "FF62AB", "5CFFD0" }, size = 5, rate = 30, life = 0.8, speed = 14, side = -340, spin = 260, grow = 0.9 })
		Giants.cloud(g, "breath", Vector3.new(5, 5, 4), { tex = "leaf", colors = { "FFD23F", "5CFFD0", "FF62AB" }, size = 6, rate = 26, life = 0.75, speed = 170, jet = 12, spin = 300, grow = 0.9 })
		-- Едут внутри лент: листья покрупнее и светящиеся споры.
		Giants.cloud(g, "ride", Vector3.new(12, 9, 12), { tex = "leaf", colors = { "FF62AB", "FFD23F" }, size = 6.5, rate = 34, life = 0.6, speed = 9, side = -160, spin = 220, grow = 0.8 })
		Giants.cloud(g, "glint", Vector3.new(16, 12, 16), { tex = "glow", colors = { "D8FFF0", "5CFFD0" }, size = 2.6, rate = 70, life = 0.7, speed = 9, side = -120, glow = 1 })
		Giants.cloud(g, "ahem", Vector3.new(7, 5, 5), { tex = "smoke", colors = { "DDFFF2", "7FD9C4" }, size = 9, rate = 60, life = 0.6, speed = 34, jet = 26, spin = 80, alpha = 0.3, grow = 1.6 })
		-- Ленты ветра: четыре летят из губ, четыре поперёк дороги.
		g.data.jets, g.data.gusts = {}, {}
		for i = 1, 4 do
			local tone = Color3.fromHex(if i == 3 then "FFC2E6" else "E9FFF8")
			g.data.jets[i] = Breeze.new(g.folder, 7, tone, Color3.fromHex(if i == 3 then "D9A8FF" else "8FF2DC"))
			g.data.gusts[i] = Breeze.new(g.folder, 7, Color3.fromHex("8FF2DC"), Color3.fromHex(if i == 2 then "FFC2E6" else "DFFFF6"))
		end
		Giants.cloud(g, "hit", Vector3.new(16, 4, 20), { tex = "glow", colors = { "FFFFFF", "FF7FE6", "5CFFD0" }, size = 4, rate = 90, life = 0.7, speed = 26, up = 10, glow = 1 })
		-- Отбойники: здешние грибы-батуты, вылезают у левого края, когда она вдыхает.
		local bumps = {}
		for i = 1, BUMPS do
			local model = Rig.static("shroom_s", 4.6, CFrame.new(0, -400, 0), nil, g.folder)
			bumps[i] = { model = model, p = 0, v = 0, lean = 0, sat = false, shown = false }
		end
		g.data.bumps = bumps
	end,
	frame = function(g: G, dt: number)
		local t, d: any = g.t, g.data
		local k = g.rig.scale
		local clock = (d.clock or 0) + dt
		d.clock = clock
		local s = g.s
		-- Клубок катится рядом с санями и обгоняет их. Сколько он прокатился, столько и повернулся.
		if not d.v then
			d.v = math.max(s.v, s.stats.cruise * 0.9)
			local turn, list: { number } = 0, {}
			for n = 0, math.ceil((FLOOR - START) / STEP) do
				local a = TOP - n * STEP
				list[n] = turn
				local w = (lane(g, a, d.v) - lane(g, a - STEP, d.v)) / STEP / (ROUND * k)
				turn += math.min(w, 17) * STEP -- на глаз быстрее не видно, а на шестидесяти кадрах спицы пошли бы назад
			end
			d.turns = list
		end
		local wind, long = blowing(g)
		local own = breath(g)
		Alive.gale = -1.5 * wind
		-- Ветер прижимает к левому краю, но упряжка шире саней: рисуем её так, чтобы волк не вошёл в бортик.
		Giants.squeeze(g, dt, if g.track == "pass" then -99 else -16.5, 99)
		if g.track == "main" and t < FLOOR + 0.02 then
			local y = -2.4 + ROUND * k
			if t < TOP then
				local n = math.clamp((TOP - t) / STEP, 0, #d.turns - 1)
				local a = math.floor(n)
				local turn = d.turns[a] + (d.turns[a + 1] - d.turns[a]) * (n - a)
				local away = lane(g, t, d.v) - g.spot.d - g.look.d
				local shy = 1 - math.clamp((t - START) / 0.5, 0, 1)
				if t < START then
					y = -400
				end
				ball(g, Vector3.new(g.look.x + 6 + 26 * shy * shy, y + hop(t), -away), -turn, 90 - g.look.yaw, 1)
				if t > START then
					for n, place in TrackView.sweep(g.spot.d + g.look.d + away - 14, g.spot.d + g.look.d + away + 7, g.look.x + 6, 12, Vector3.new(40, 0, -90)) do
						if n <= 3 then
							Fx.puff(place)
						end
					end
					puff(g, "dust", Path.frame(g.spot.d + g.look.d + away - 6, g.look.x + 6, 0), 0.1)
				end
			else
				-- Последний подскок: летит по дуге, раскрываясь, и разворачивается лицом к дороге.
				local u = math.clamp((t - TOP) / (FLOOR - TOP), 0, 1)
				local away = lane(g, TOP, d.v) - g.spot.d - g.look.d
				local yaw = (90 - g.look.yaw) * (1 - u * u * (3 - 2 * u))
				local w = (1 - u) ^ 1.5
				ball(g, Vector3.new(g.look.x + 6 * (1 - u), y, -away * (1 - u)), 0, yaw, w)
				local i = g.slot.Root
				g.now[i + 2] = yaw
				g.now[i + 5] += 4 * 17 * u * (1 - u)
			end
		end
		-- Шляпка: вылетает из клубка, кувыркается и садится на голову.
		local toss = (t - TOP - 0.05) / 0.82
		if g.track == "main" and toss < 1 then
			local head = g.rig:node("Head") * CFrame.new(0, 2.96 * k, 1.05 * k)
			if toss <= 0 then
				g.fixed.Hat = CFrame.new(g.root.Position) - Vector3.new(0, 300, 0)
				d.hat = false
			else
				local from: Vector3 = d.hat or (g.rig:node("Body") * CFrame.new(0, 6, 0)).Position
				d.hat = from
				local p = from:Lerp(head.Position, toss) + Vector3.new(0, 4 * 46 * toss * (1 - toss), 0)
				local _, heading = head:ToEulerAnglesYXZ()
				local spin = 1 - toss
				g.fixed.Hat = CFrame.new(p) * CFrame.Angles(0, heading, 0) * CFrame.Angles(spin * 9.4, spin * 5, 0)
			end
		else
			g.fixed.Hat = nil :: any
			-- Сидит плотно, от рывков только подскакивает и клонится.
			local up = g.rig:node("Head").LookVector.Y
			local jolt = (up - (d.nod or up)) / math.max(dt, 1 / 240)
			d.nod = up
			d.hatV = (d.hatV or 0) + ((math.clamp(jolt, -6, 6) * 0.16 - (d.hatP or 0)) * 300 - (d.hatV or 0) * 15) * dt
			d.hatP = math.clamp((d.hatP or 0) + d.hatV * dt, -0.5, 0.5)
			add(g, "Hat", d.hatP * 26, 0, 0, 0, math.abs(d.hatP) * 0.5)
		end
		-- Дышит всегда, волна идёт по телу от хвоста к голове.
		local calm = 1 - own
		for n, name in { "T3", "T2", "S1", "S2", "S3", "S4" } do
			add(g, name, 1.3 * math.sin(clock * 2.6 - n * 0.7) * calm)
		end
		add(g, "Head", -1.6 * math.sin(clock * 2.6 - 4.2) * calm)
		add(g, "CheekL", 0, 0, 0, -0.05 * math.sin(clock * 2.6))
		add(g, "CheekR", 0, 0, 0, 0.05 * math.sin(clock * 2.6))
		if g.track == "main" and t > -0.36 and t < 0 then
			-- Держит воздух: дрожит от натуги.
			local a = math.clamp((t + 0.36) / 0.12, 0, 1) * math.clamp(-t / 0.06, 0, 1)
			add(g, "Head", math.sin(clock * 63) * 1.4 * a, 0, math.sin(clock * 51) * 1.6 * a)
			add(g, "S3", math.sin(clock * 57) * 0.8 * a)
			add(g, "Lips", 0, 0, 0, 0, 0, math.sin(clock * 47) * 0.08 * a)
		end
		if own > 0 then
			local wind = own
			-- Дует: щёки и губы дребезжат, щётки и усики треплет назад.
			local a = math.sin(clock * 41)
			add(g, "Lips", 0, 0, 0, 0, a * 0.05 * wind, a * 0.12 * wind)
			add(g, "CheekL", 0, 0, 0, -0.07 * a * wind)
			add(g, "CheekR", 0, 0, 0, 0.07 * a * wind)
			add(g, "Head", a * 0.7 * wind)
			for _, name in { "HornL2", "HornR2", "Plume", "BrushA", "BrushB" } do
				add(g, name, math.sin(clock * 34 + #name) * 9 * wind)
			end
		end
		if g.track == "miss" and g.since > 0.09 and g.since < 0.27 then
			-- Кашляет: два коротких толчка, изо рта вылетает облачко.
			local jab = math.sin((g.since - 0.09) * 66) * 8
			add(g, "S3", -0.4 * jab)
			add(g, "Head", jab)
			puff(g, "ahem", g.rig:node("Lips") * CFrame.new(0, -1.5 * k, -2.8 * k), 0.06)
		elseif g.track == "miss" and g.since > 0.34 and g.since < 1.2 then
			local hm = math.sin(g.since * 23) -- сопит надутыми щеками
			add(g, "CheekL", 0, 0, 0, -0.12 * hm)
			add(g, "CheekR", 0, 0, 0, 0.12 * hm)
			add(g, "Head", 0, 0, 2 * math.sin(g.since * 7))
		end
		if g.track == "hit" and g.since > 0.3 and g.since < 1.7 then
			local ha = math.sin(g.since * 21)
			add(g, "S1", 2 * ha)
			add(g, "S3", 3 * ha)
			add(g, "Head", 5 * ha)
			add(g, "Jaw", 9 * ha)
			add(g, "LegCL", 14 * ha)
			add(g, "LegCR", 14 * ha)
		elseif g.track == "miss" and g.since > 1.0 and g.since < 1.8 then
			local ha = math.sin(g.since * 15)
			add(g, "S2", 4 * ha)
			add(g, "Head", -5 * ha)
		elseif g.track == "pass" and g.since > 0.4 and g.since < 1.7 then
			add(g, "LegCL", 0, 0, 34 * math.sin(g.since * 13)) -- машет вслед
		end
		-- Уходит: снова клубок и укатывается в лес.
		if g.track ~= "main" and g.track ~= "pass" and g.since > 2.7 then
			local u = g.since - 2.7
			local far = 46 * u * u
			local w = math.clamp(u / 0.2, 0, 1)
			local total = (90 + g.look.yaw) * math.pi / 180
			local back = CFrame.Angles(0, total, 0) * Vector3.new(0, 0, far)
			ball(g, Vector3.new(g.look.x, -2.4 + ROUND * k, 0) + back, far / (ROUND * k), 0, w * w * (3 - 2 * w))
		end
		-- Отбойники: вырастают по очереди, на ветру клонятся, от саней пружинят.
		local v = d.v
		local rise = if g.track == "main" and t > -1.5 then math.clamp((t + 1.5) / 1.1, 0, 1) else 0
		local gone = math.clamp((t - long - 0.7) / 0.5, 0, 1)
		for i, b in d.bumps do
			local at = g.spot.d + 6 + (i - 0.5) / BUMPS * v * 1.5
			local want = if g.track == "pass" then 0 else math.clamp(rise * 1.6 - i * 0.6 / BUMPS, 0, 1) * (1 - gone)
			if s.x < -15 and at - s.d > -14 and at - s.d < 14 + v * 0.1 then
				want = math.min(want, 0.22) -- сани на нём: проминается и выпрыгивает следом
			end
			b.v += ((want - b.p) * 420 - b.v * 15) * dt
			b.p += b.v * dt
			-- Гнётся по ветру с размаху, а когда стихло, качается обратно.
			b.leanV = (b.leanV or 0) + ((wind * 0.34 * (1 + 0.35 * math.sin(clock * 15 + i * 1.7)) - b.lean) * 150 - (b.leanV or 0) * 4.5) * dt
			b.lean = math.clamp(b.lean + b.leanV * dt, -0.6, 0.7)
			if g.hit and not b.sat and math.abs(at - s.d - 4) < v * 0.09 + 9 then
				b.sat = true
				b.v = -13
			end
			if b.p > 0.01 or b.shown then
				b.shown = b.p > 0.01
				b.model:PivotTo(if b.shown then Path.frame(at, -29.5, -5.2 + 5.4 * b.p) * CFrame.Angles(0, i * 1.9, 0) * CFrame.Angles(0, 0, 0) * CFrame.Angles(0, -i * 1.9, b.lean) else CFrame.new(0, -400, 0))
			end
		end
		if wind > 0 then
			puff(g, "gust", Path.frame(s.d + 60, 34, 9), 0.1)
			if own > 0.3 then
				-- Листья вылетают из губ вместе со струёй.
				local lips = (g.rig:node("Lips") * CFrame.new(0, 0, -1.6 * k)).Position
				puff(g, "breath", CFrame.lookAt(lips, Path.frame(s.d + 34, s.x, 5).Position), 0.1)
			end
			if (d.push or 0) < clock then
				d.push = clock + 0.12
				Fx.shake(0.7)
			end
		end
	end,
	mark = function(g: G, live: Strike.Live)
		for _, blow in live.blows do
			if blow.kind == "hit" then
				Giants.blow(g.zone, live, blow)
			end
		end
		local s, clock = g.s, g.data.clock or 0
		winds(g, s, clock)
	end,
	cues = {
		{ at = START + 0.05, act = function()
			Sound.play("step", 0.5, 1.5)
			Sound.play("boost", 0.55, 0.9)
		end },
		{ at = START + 0.5, act = function()
			Sound.play("land", 0.6, 1.2)
			Fx.shake(1)
		end },
		{ at = START + 1.02, act = function(g: G)
			room(g)
			Sound.play("land", 0.66, 1.1)
			Fx.shake(0.8)
		end },
		{ at = START + 1.55, act = function()
			Sound.play("land", 0.58, 1)
			Fx.shake(0.6)
		end },
		{ at = TOP, act = function(g: G)
			room(g)
			Sound.play("jump", 0.6, 1.3)
			puff(g, "spores", g.root * CFrame.new(0, 20, 0), 0.25)
		end },
		{ at = FLOOR + 0.02, act = function(g: G)
			Sound.play("land", 0.42, 1.5)
			puff(g, "dust", g.home * CFrame.new(0, 2, 6), 0.25)
			Alive.push(g.spot.d + g.look.d, g.look.x, 90, 1)
			Fx.shake(1.4)
		end },
		{ at = -0.84, act = function()
			Sound.voice("giant_caterpillar", "effort")
		end },
		{ at = -0.6, act = function()
			Sound.play("boost", 0.42, 1.3)
		end },
		{ at = -0.02, act = function(g: G)
			Sound.play("nitro", 0.6, 1.5)
			Sound.voice("giant_caterpillar", "roar", nil, 1.3)
			puff(g, "spores", g.root * CFrame.new(0, 34, -26), 0.35)
			Fx.shake(2.4)
		end },
		{ at = 2.1, act = function()
			Sound.voice("giant_caterpillar", "win", nil, 0.6)
		end },
	},
	kin = { coil = coil, hub = HUB, round = ROUND, hop = hop }, -- для второго удара: клубок и подскоки
}
return look
