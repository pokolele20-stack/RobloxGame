--!strict
-- Краб-сумоист, кристальный мир. Издали это друза у дороги. Друза открывает глаза, встаёт на шесть ног, боком подбегает к дороге,
-- поднимает ногу-столб и топает. От ноги по всей дороге встаёт низкая волна и бежит навстречу саням: её перепрыгивают.
-- Где волна, знает только Strike.span: рисунок и Sim берут одно и то же место.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local TrackView = require(script.Parent.Parent.TrackView)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Strike = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strike"))

type G = Giants.Giant
local add, puff = Giants.add, Giants.puff
local STOMP = -1 -- когда нога бьёт по дороге, секунды до встречи волны с санями
local TALL = 48
local BIG = TALL / 36 -- сдвиги тела и шаги подобраны при росте 36
local HOME, NEAR = 100, 85 -- где спит и откуда топает: на второй точке передняя нога стоит у края дороги
local GEMS = { "8CFFF4", "FF7AD6" }

local function clone(base: Giants.Pose, more: Giants.Pose): Giants.Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end

-- Ноги ставит frame, поэтому PlantL держит всегда.
local STAND: Giants.Pose = { Root = { 0, 0, 0, 0, 0 }, PlantL = { 1 }, Gaze = { 0.45 }, LidL = { -12 }, PinchL = { 0, 0, 8 } }
-- Друза: брюхо на земле, клешни сложены перед мордой, глаза лежат на них.
local SLEEP: Giants.Pose = {
	Root = { 0, 0, 0, 0, -17.5 }, PlantL = { 1 }, Gaze = { 0 }, LidL = { -112 }, StalkL = { -46, 0, 6, 0, -0.9, 0.3 }, BrowL = { 0, 0, -8, 0, -0.25 }, Jaw = { 6 },
	ArmL1 = { -4, -40, 0 }, ArmL2 = { -20, 0, -48 }, ClawL = { -10, 0, -34 }, PinchL = { 0, 0, -10 }, MustL = { 10 },
}
-- Сумо: низко, клешни кулаками перед грудью, усы вверх.
local SQUAT = clone(STAND, {
	Root = { -3, 0, 0, 0, -4.5 }, ArmL1 = { -6, 12, 6 }, ArmL2 = { -12, 0, 12 }, ClawL = { -8, 0, 8 }, PinchL = { 0, 0, 14 }, BrowL = { 0, 0, 16, 0, -0.14 }, LidL = { -30 }, MustL = { 0, 0, -8 }, StalkL = { -8, 0, 0 },
})

local poses: { [string]: Giants.Pose } = {
	sleep = SLEEP,
	-- Один глаз открылся: прислушивается.
	peek = clone(SLEEP, { Root = { 0, 0, 0, 0, -17 }, StalkR = { -20, 0, -4, 0, -0.3 }, LidR = { -30 }, BrowR = { 0, 0, 14, 0, 0.1 } }),
	both = clone(SLEEP, { Root = { 0, 0, 0, 0, -16 }, StalkL = { -8, 0, 4 }, LidL = { -10 }, BrowL = { 0, 0, -14, 0, 0.1 } }),
	dip = clone(SLEEP, { Root = { 4, 0, 0, 0, -19 }, StalkL = { -26, 0, 4, 0, -0.5 }, LidL = { -40 }, ArmL2 = { -30, 0, -26 } }),
	-- Встал с запасом: тело выше обычного, клешни в стороны.
	up = clone(STAND, { Root = { 5, 0, 0, 0, 7 }, ArmL1 = { 16, 26, 26 }, ArmL2 = { 10, 0, 24 }, ClawL = { 8, 0, 14 }, PinchL = { 0, 0, 36 }, Jaw = { -16 }, StalkL = { 8, 0, 6, 0, 0.4 }, LidL = { 8 }, BrowL = { 0, 0, -12, 0, 0.15 }, MustL = { 0, 0, -14 } }),
	stand = STAND,
	-- Щёлкнул клешнями над головой.
	clack = clone(STAND, { Root = { 2, 0, 0, 0, 2 }, ArmL1 = { 22, 6, 8 }, ArmL2 = { 14, 0, -6 }, ClawL = { 4, 0, -14 }, PinchL = { 0, 0, -8 }, LidL = { -26 }, Jaw = { -8 }, BrowL = { 0, 0, 10 } }),
	clackOpen = clone(STAND, { Root = { 2, 0, 0, 0, 3 }, ArmL1 = { 22, 16, 14 }, ArmL2 = { 14, 0, 8 }, ClawL = { 4, 0, 4 }, PinchL = { 0, 0, 40 }, LidL = { -6 }, BrowL = { 0, 0, -6, 0, 0.1 } }),
	-- Заметил: глаза вытянулись к саням.
	notice = clone(STAND, { Root = { -5, 0, 0, 0, -1 }, StalkL = { -22, 0, 2, 0, 0.35 }, LidL = { 8 }, BrowL = { 0, 0, -10, 0, 0.15 }, ArmL1 = { -4, 0, 4 }, Jaw = { -10 }, PinchL = { 0, 0, 20 } }),
	run = clone(SQUAT, { Root = { -3, 0, 0, 0, -3 } }),
	squat = SQUAT,
	-- Нога пошла вверх: тело валится на другую сторону, клешня уравновешивает.
	lift = clone(SQUAT, {
		Root = { 0, 0, 13, 5, 2 }, Body = { 4, 0, 0 }, ArmL1 = { 4, 34, 32 }, ArmL2 = { 4, 0, 26 }, ArmR1 = { 10, -10, -26 }, ArmR2 = { 10, 0, -8 }, PinchL = { 0, 0, 24 }, LidL = { -14 }, Jaw = { -10 }, StalkL = { -4, 0, -10 }, StalkR = { -4, 0, -12 },
	}),
	hold = clone(SQUAT, {
		Root = { 2, 0, 19, 7, 4 }, Body = { 6, 0, 0 }, ArmL1 = { 8, 40, 40 }, ArmL2 = { 6, 0, 30 }, ArmR1 = { 16, -12, -34 }, ArmR2 = { 14, 0, -10 }, PinchL = { 0, 0, 32 }, LidL = { -4 }, Jaw = { -18 }, StalkL = { -4, 0, -14, 0, 0.2 }, StalkR = { -4, 0, -18, 0, 0.2 },
		MustL = { 0, 0, -16 },
	}),
	-- Удар: весь вес в ногу у дороги, тело ныряет, глаза зажмурены, усы вверх.
	slam = clone(SQUAT, {
		Root = { -5, 0, -9, -7, -9 }, Body = { -4, 0, 0 }, ArmL1 = { -20, 8, 10 }, ArmL2 = { -30, 0, 6 }, ArmR1 = { -20, -8, -10 }, ArmR2 = { -30, 0, -6 }, PinchL = { 0, 0, -6 }, LidL = { -112 }, Jaw = { 4 }, StalkL = { -20, 0, 4, 0, -0.6 }, MustL = { 0, 0, -26 }, BrowL = { 0, 0, 22, 0, -0.25 },
	}),
	bounce = clone(SQUAT, { Root = { 2, 0, 2, -3, 3 }, LidL = { -20 }, StalkL = { 0, 0, 0, 0, 0.35 }, Jaw = { -14 }, MustL = { 0, 0, 10 }, ArmL1 = { 4, 16, 14 }, ArmL2 = { -4, 0, 14 } }),
	-- Стойка после топа: кулаки в землю, смотрит вслед волне.
	glare = clone(SQUAT, { Root = { -6, 0, 0, -2, -6 }, ArmL1 = { -30, 10, 8 }, ArmL2 = { -44, 0, 6 }, ClawL = { -30, 0, 0 }, LidL = { -34 } }),
	-- Перепрыгнули: глаза вылезли, рот открыт, клешни повисли.
	stare = clone(STAND, { Root = { 6, 0, 0, 0, 5 }, StalkL = { 4, 0, 4, 0, 0.95 }, LidL = { 10 }, BrowL = { 0, 0, -18, 0, 0.12 }, Jaw = { -34 }, ArmL1 = { -8, 14, 8 }, ArmL2 = { -104, 0, 12 }, ClawL = { -34, 0, 10 }, PinchL = { 0, 0, 34 }, MustL = { 0, 0, -16 } }),
	-- Поклон борцу, который выиграл.
	bow = clone(STAND, { Root = { -22, 0, 0, 0, -5 }, StalkL = { -34, 0, 4 }, LidL = { -92 }, BrowL = { 0, 0, -8, 0, -0.35 }, ArmL1 = { -10, -22, 0 }, ArmL2 = { -20, 0, -18 }, ClawL = { -10, 0, -14 }, PinchL = { 0, 0, -8 }, Gaze = { 0 } }),
	-- Попал: качается на ногах и хлопает клешнями.
	laugh = clone(STAND, { Root = { 7, 0, 0, 0, 3 }, Jaw = { -32 }, LidL = { -70 }, BrowL = { 0, 0, -14, 0, 0.3 }, StalkL = { 6, 0, 10 }, ArmL1 = { 14, 14, 12 }, ArmL2 = { 10, 0, 6 }, PinchL = { 0, 0, 24 }, MustL = { 0, 0, -12 } }),
	-- Садится обратно в друзу.
	settle = clone(SLEEP, { Root = { 0, 0, 0, 0, -14 }, LidL = { -60 }, StalkL = { -20, 0, 4, 0, -0.3 } }),
}

for _, pose in poses do
	local r = pose.Root
	pose.Root = { r[1], r[2], r[3], r[4] * BIG, r[5] * BIG, r[6] }
end

-- Группы ног идут через одну: три стоят, три шагают.
local LEGS = { "AL", "AR", "BL", "BR", "CL", "CR" }
local TURN = { 1, 2, 2, 1, 1, 2 }
local AR = 2 -- нога, которой топает: со стороны дороги

-- Место ноги под телом: сдвиг тела к дороге, ширина стойки, поворот сверх своего.
local function under(g: G, k: number, x: number, wide: number, turn: number?): Vector3
	local node = g.rig.nodes[g.rig.index["Leg" .. LEGS[k] .. "3"]]
	local home = node.home :: Vector3
	local road = Path.frame(g.spot.d + g.look.d)
	local at = CFrame.new(g.look.x + x, 0, 0) * CFrame.Angles(0, math.rad(90 + g.look.yaw + (turn or 0)), 0) * Vector3.new(home.X * wide, 0, home.Z * wide)
	local side = math.abs(at.X)
	-- Башмак большой: на бортике он стоит с края дороги.
	return road * Vector3.new(at.X, (if side < 30 then 0.05 else Giants.floor(side)) + home.Y, at.Z)
end

-- Шаги: когда, какая тройка (0: все сразу), куда встаёт тело, насколько широко, как высоко поднимается нога.
type Step = { a: number, b: number, set: number, x: number, wide: number, lift: number }
local GO = NEAR - HOME
local STEPS: { Step } = {
	{ a = -3.55, b = -3.4, set = 1, x = 0, wide = 1, lift = 4 }, { a = -3.44, b = -3.29, set = 2, x = 0, wide = 1, lift = 4 },
	{ a = -2.3, b = -2.16, set = 1, x = GO * 0.4, wide = 1, lift = 5 }, { a = -2.18, b = -2.04, set = 2, x = GO * 0.65, wide = 1, lift = 5 },
	{ a = -2.06, b = -1.92, set = 1, x = GO, wide = 1.04, lift = 5 }, { a = -1.94, b = -1.8, set = 2, x = GO, wide = 1.04, lift = 5 },
}
-- После удара: отступает от дороги и садится.
local BACK: { Step } = {
	{ a = 2.05, b = 2.2, set = 1, x = GO * 0.6, wide = 1.12, lift = 4 }, { a = 2.2, b = 2.35, set = 2, x = GO * 0.6, wide = 1.12, lift = 4 },
	{ a = 2.4, b = 2.55, set = 1, x = GO * 0.5, wide = 1.26, lift = 3 }, { a = 2.5, b = 2.65, set = 2, x = GO * 0.5, wide = 1.26, lift = 3 },
}
local function walk(g: G, k: number, from: Vector3, steps: { Step }, t: number): Vector3
	local at = from
	for _, s in steps do
		if t < s.a then
			break
		elseif s.set == TURN[k] then
			local u = math.clamp((t - s.a) / (s.b - s.a), 0, 1)
			at = at:Lerp(under(g, k, s.x, s.wide), u * u * (3 - 2 * u)) + Vector3.new(0, s.lift * BIG * math.sin(u * math.pi), 0)
		end
	end
	return at
end

-- Дышит, усы и глаза живут отдельно.
local function alive(g: G, clock: number)
	local breath = math.sin(clock * 2.6)
	add(g, "Root", 0, 0, 0, 0, 0.35 * breath)
	add(g, "StalkL", 1.5 * math.sin(clock * 3.1), 0, 1.5 * math.sin(clock * 2.3))
	add(g, "StalkR", 1.5 * math.sin(clock * 2.7 + 1), 0, 1.5 * math.sin(clock * 2.1 + 2))
	add(g, "MustL", 0, 0, 2.5 * math.sin(clock * 4))
	add(g, "MustR", 0, 0, -2.5 * math.sin(clock * 4 + 0.6))
	-- Глаза на стеблях поворачиваются за санями дальше тела.
	local w = g.now[g.slot.Gaze + 1]
	add(g, "StalkL", 0, g.yaw * 0.7 * w)
	add(g, "StalkR", 0, g.yaw * 0.7 * w)
end

local PARTS = { "WaveA", "WaveB", "WaveC", "WaveD", "WaveE" }

local look: Giants.Look = {
	id = "giant_crab", height = TALL, x = HOME, d = 5 - STOMP * 70, yaw = 68, reach = 0, turn = 0.16, sole = 1,
	-- Волна встаёт там, откуда ей ровно секунда до встречи с санями: чем быстрее сани, тем дальше.
	ahead = { -STOMP * 0.25, 0, 1e4 },
	poses = poses,
	kin = { poses = poses, alive = alive, under = under, big = BIG }, -- для второго удара, crystal2.luau
	-- Дорожки после удара начинаются с позы на нуле: сдвиг тела добавляет frame, из прошлого кадра его брать нельзя.
	main = {
		{ at = -4.7, pose = "sleep" }, { at = -4.45, pose = "peek", ease = "back" }, { at = -4.2, pose = "peek" }, { at = -4.05, pose = "both", ease = "back" }, { at = -3.8, pose = "both" }, { at = -3.62, pose = "dip" },
		{ at = -3.36, pose = "up", ease = "rise" }, { at = -3.14, pose = "stand", ease = "soft" }, { at = -3.02, pose = "clackOpen", ease = "rise" }, { at = -2.94, pose = "clack", ease = "fall" }, { at = -2.8, pose = "clackOpen", ease = "rise" }, { at = -2.72, pose = "clack", ease = "fall" },
		{ at = -2.52, pose = "notice", ease = "back" }, { at = -2.34, pose = "notice" }, { at = -2.2, pose = "run" }, { at = -1.88, pose = "run" }, { at = -1.74, pose = "squat", ease = "back" },
		{ at = -1.62, pose = "squat" }, { at = -1.4, pose = "lift" }, { at = -1.24, pose = "hold", ease = "rise" }, { at = -1.13, pose = "hold" }, { at = STOMP, pose = "slam", ease = "fall" }, { at = -0.92, pose = "slam" },
		{ at = -0.72, pose = "bounce", ease = "rise" }, { at = -0.48, pose = "glare", ease = "back" }, { at = 0.16, pose = "glare" },
	},
	miss = { { at = 0, pose = "glare" }, { at = 0.18, pose = "stare", ease = "back" }, { at = 0.95, pose = "stare" }, { at = 1.25, pose = "bow" }, { at = 1.7, pose = "bow" }, { at = 1.95, pose = "stand", ease = "back" }, { at = 2.45, pose = "settle" }, { at = 2.9, pose = "sleep" } },
	hit = { { at = 0, pose = "glare" }, { at = 0.2, pose = "laugh", ease = "back" }, { at = 1.7, pose = "laugh" }, { at = 1.95, pose = "stand" }, { at = 2.45, pose = "settle" }, { at = 2.9, pose = "sleep" } },
	pass = { { at = 0, pose = "squat" }, { at = 0.5, pose = "stand" }, { at = 1.6, pose = "notice" }, { at = 2.2, pose = "stand" }, { at = 2.9, pose = "settle" }, { at = 3.4, pose = "sleep" } },
	soft = {
		Crys = { 24, 0.16, 0.014 }, StalkL = { 17, 0.2, 0.035 }, StalkR = { 16, 0.2, 0.035 }, MustL = { 14, 0.22, 0.05 }, MustR = { 14, 0.22, 0.05 }, Jaw = { 24, 0.35, 0.02 }, BrowL = { 22, 0.3, 0.02 }, BrowR = { 22, 0.3, 0.02 },
		ClawL = { 22, 0.35, 0.015 }, ClawR = { 22, 0.35, 0.015 }, PinchL = { 26, 0.3, 0.01 }, PinchR = { 26, 0.3, 0.01 },
	},
	feet = {
		{ "LegAL1", "LegAL2", "LegAL3" }, { "LegAR1", "LegAR2", "LegAR3" }, { "LegBL1", "LegBL2", "LegBL3" }, { "LegBR1", "LegBR2", "LegBR3" }, { "LegCL1", "LegCL2", "LegCL3" }, { "LegCR1", "LegCR2", "LegCR3" },
	},
	gaze = { neck = "Body", head = "Body", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 9 },
	build = function(g: G)
		Giants.cloud(g, "shine", Vector3.new(34, 16, 26), { tex = "shard", colors = GEMS, size = 1.6, rate = 26, life = 0.9, speed = 5, glow = 0.8, spin = 60 })
		Giants.cloud(g, "dust", Vector3.new(60, 2, 40), { tex = "smoke", colors = { "B79CFF", "E8DEFF" }, size = 8, rate = 46, life = 0.7, speed = 9, up = 2, spin = 40, alpha = 0.35, grow = 1.6 })
		Giants.cloud(g, "stomp", Vector3.new(18, 2, 18), { tex = "smoke", colors = { "B79CFF", "E8DEFF" }, size = 12, rate = 120, life = 0.7, speed = 34, up = -6, spin = 40, alpha = 0.2, grow = 1.7 })
		Giants.cloud(g, "chips", Vector3.new(16, 3, 16), { tex = "shard", colors = GEMS, size = 2.6, rate = 140, life = 0.8, speed = 44, up = -60, glow = 0.5, spin = 200 })
		Giants.cloud(g, "crest", Vector3.new(54, 2, 4), { tex = "shard", colors = GEMS, size = 1.8, rate = 90, life = 0.55, speed = 14, up = -34, glow = 0.7, spin = 160 })
		Giants.cloud(g, "hit", Vector3.new(16, 4, 20), { tex = "shard", colors = GEMS, size = 2.4, rate = 110, life = 0.7, speed = 26, up = -30, glow = 0.5, spin = 200 })
	end,
	mark = function(g: G, live: Strike.Live)
		-- Полоса там, где встанет волна, потом её передний край. Бежит вместе с ней.
		local blow = live.blows[1]
		local t = live.t - Strike.WARN
		if t > blow.hold - 0.2 then
			return
		end
		local main, rim = Giants.colors(g.zone)
		local come = math.clamp((t + Strike.WARN) * 6, 0, 1)
		local a, b = Strike.span(blow, math.max(live.t, blow.at + STOMP))
		local beat = if t < STOMP then 0.3 + 0.25 * math.sin(t * 26) else 0.1
		Giants.bar(Vector3.new(56, 0.3, b - a + 5), Path.frame((a + b) / 2 - 1, 0, 0.2), main, 1 - come * (1 - beat))
		Giants.bar(Vector3.new(56, 0.32, 1.8), Path.frame(a - 5, 0, 0.24), rim, 1 - come)
	end,
	frame = function(g: G, dt: number)
		local t, data = g.t, g.data
		local k = g.rig.scale
		local clock = (data.clock or 0) + dt
		data.clock = clock
		local blow = g.live and g.live.blows[1] or data.blow
		-- Нога бьёт ровно туда, где встаёт волна: тело доезжает до неё на последнем шаге.
		if g.live and not data.blow then
			data.blow = blow
			data.far = math.clamp((blow.a + blow.b) / 2 - STOMP * blow.run - (g.spot.d + g.look.d), -30, 30)
		end
		local far = data.far or 0

		-- Тело едет за ногами.
		local after = g.track == "hit" or g.track == "miss"
		local go = math.clamp((t + 2.3) / 0.5, 0, 1)
		go = go * go * (3 - 2 * go)
		local lean = math.clamp((t + 1.6) / 0.4, 0, 1) -- к самой волне тянется уже с поднятой ногой
		lean = lean * lean * (3 - 2 * lean)
		local bob = if t > -2.3 and t < -1.8 then math.abs(math.sin((t + 2.3) / 0.12 * math.pi)) else 0
		local home = if after then math.clamp((g.since - 2.05) / 0.5, 0, 1) else 0
		add(g, "Root", 0, 0, 0, GO * go * (1 - 0.5 * home), 2 * bob, far * lean * (1 - home))

		-- Ноги.
		for i = 1, 6 do
			local at = walk(g, i, under(g, i, 0, 1.26), STEPS, t)
			if i == AR and g.track ~= "pass" and t > -1.62 then
				-- Топ: нога идёт вверх и в сторону, замирает, падает. Потом отходит от дороги.
				local up = math.clamp((t + 1.6) / 0.34, 0, 1)
				up = up * up * (3 - 2 * up)
				local down = math.clamp((t + 1.12) / (STOMP + 1.12), 0, 1) ^ 3
				local h = up * (1 - down)
				local road = Path.frame(g.spot.d + g.look.d)
				at += Vector3.new(0, 27 * BIG * h, 0) - road.RightVector * (9 * BIG * h + 3 * down) + road.LookVector * far * up
			end
			if after then
				at = walk(g, i, at, BACK, g.since)
			end
			g.foot[i] = at
		end

		-- Присел и ждёт волну: пружинит на ногах, переваливается, перебирает ногами по очереди.
		local wait = if g.track == "main" then math.clamp((t + 0.72) / 0.14, 0, 1) else math.clamp(1 - g.since / 0.25, 0, 1)
		if wait > 0 and g.track ~= "pass" then
			local beat = clock * 11
			add(g, "Root", 2.2 * math.sin(beat - 0.8) * wait, 0, 3 * math.sin(beat / 2) * wait, 0, 1.7 * math.sin(beat) * wait)
			add(g, "PinchL", 0, 0, 9 * math.sin(beat * 1.5) * wait)
			add(g, "PinchR", 0, 0, -9 * math.sin(beat * 1.5 + 1) * wait)
			for i = 1, 6 do
				local lift = math.max(0, math.sin(beat / 2 + i * 2.1)) ^ 3
				g.foot[i] += Vector3.new(0, 3.2 * lift * wait, 0)
			end
		end
		-- Сани проезжают мимо: ближняя к дороге нога подбирается, край кадра чистый.
		if after then
			local tuck = math.clamp((g.since - 0.3) / 0.35, 0, 1) * math.clamp((2.1 - g.since) / 0.2, 0, 1)
			local out = Path.frame(g.spot.d + g.look.d).RightVector
			for i = 1, 6 do
				if LEGS[i]:sub(2) == "R" then
					g.foot[i] += out * (8 * tuck * math.sign(g.look.x))
				end
			end
			add(g, "Root", 0, 0, 0, -math.sign(GO) * 7 * tuck)
		end

		alive(g, clock)
		if g.track == "main" then
			local wake = math.clamp((t + 4.75) / 0.1, 0, 1) * math.clamp((-4.3 - t) / 0.2, 0, 1)
			add(g, "Crys", 0, 0, math.sin(clock * 46) * 1.6 * wake)
			if t > -1.26 and t < -1.1 then
				add(g, "Root", 0, 0, math.sin(clock * 62) * 0.7) -- дрожит под своим весом
			end
			if t > STOMP and t < STOMP + 0.5 then
				local ring = 1 - (t - STOMP) / 0.5
				add(g, "Crys", math.sin(clock * 70) * 3 * ring, 0, math.cos(clock * 63) * 3 * ring)
			end
		elseif g.track == "hit" and g.since > 0.15 and g.since < 1.75 then
			local a = math.sin(g.since * 20)
			add(g, "Root", 2.5 * a, 0, 3 * math.sin(g.since * 10), 0, 1.8 * math.abs(a))
			add(g, "Jaw", 8 * a)
			local clap = math.max(0, math.sin(g.since * 20))
			add(g, "ArmL1", 0, -16 * clap, -10 * clap)
			add(g, "ArmR1", 0, 16 * clap, 10 * clap)
			add(g, "PinchL", 0, 0, -30 * clap)
			add(g, "PinchR", 0, 0, 30 * clap)
		elseif g.track == "miss" and g.since > 0.25 and g.since < 1 then
			add(g, "BrowL", 0, 0, 0, 0, 0.1 * math.sin(g.since * 24))
			add(g, "BrowR", 0, 0, 0, 0, 0.1 * math.sin(g.since * 24))
		end

		-- Волна: куски встают один за другим от ноги, бегут ровно по Strike.span и осыпаются за санями.
		local run = if blow and g.track ~= "pass" then t - STOMP else -1
		local seen = run > 0 and t < blow.hold + 0.2
		for i, name in PARTS do
			local at = CFrame.new(g.home.Position - Vector3.new(0, 60, 0))
			if seen then
				local a, b = Strike.span(blow, Strike.WARN + t)
				local u = math.clamp((run - (i - 1) * 0.035) / 0.16, 0, 1)
				local rise = 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2
				local sink = math.clamp((t - blow.hold + 0.25) / 0.4, 0, 1)
				local ripple = math.sin(clock * 24 - i * 1.3)
				at = Path.frame((a + b) / 2 + 0.6 * math.sin(clock * 15 + i), (3 - i) * 2.8 * k, -8 + 6.4 * rise - 8 * sink + 0.35 * ripple) * CFrame.Angles(0, math.pi, math.rad(1.5 * ripple))
			end
			g.fixed[name] = at
		end
		if seen and t < blow.hold - 0.1 then
			local a = Strike.span(blow, Strike.WARN + t)
			puff(g, "crest", Path.frame(a + 2.5, 0, 4), 0.1)
		end
	end,
	-- Краб стоит дальше других великанов: чтобы морда была ниже полосы погони, взгляд поднимается сильнее.
	camera = function(g: G, _pos: any, look: any)
		local k = math.clamp((g.t + 2.4) / 0.8, 0, 1) * math.clamp((0.3 - g.t) / 0.6, 0, 1)
		look.y += 7 * k * k * (3 - 2 * k)
	end,
	cues = {
		{ at = -4.7, act = function(g: G)
			puff(g, "shine", g.home * CFrame.new(0, 26, 0), 0.6)
			Sound.play("level", 1.5, 0.35)
		end },
		{ at = -4.05, act = function()
			Sound.play("step", 1.3, 0.8)
		end },
		{ at = -3.54, act = function(g: G)
			puff(g, "dust", g.home * CFrame.new(0, 1, 0), 0.35)
			puff(g, "chips", g.home * CFrame.new(0, 14, 0), 0.12)
			Sound.play("smash", 0.75, 0.8)
			Fx.shake(1)
		end },
		{ at = -2.94, act = function()
			Sound.play("crack", 1.2, 1)
		end },
		{ at = -2.72, act = function()
			Sound.play("crack", 1.35, 1)
		end },
		{ at = -2.5, act = function()
			Sound.play("near", 0.8, 0.6)
		end },
		{ at = -1.35, act = function()
			Sound.voice("giant_crab", "roar", nil, 0.8)
		end },
		{ at = STOMP, act = function(g: G)
			local at = Path.frame(g.spot.d + g.look.d + (g.data.far or 0), 36, 1)
			puff(g, "stomp", at, 0.25)
			puff(g, "chips", at, 0.22)
			Fx.smash(at * CFrame.new(0, 2, 0), Vector3.zero)
			local mid = g.spot.d + g.look.d + (g.data.far or 0)
			TrackView.sweep(mid - 12, mid + 12, 34, 10, Vector3.new(-14, 0, 0))
			Sound.play("crash", 0.6, 1.4)
			Sound.play("land", 0.45, 1.6)
			Fx.shake(4.5)
		end },
		{ at = -0.95, act = function()
			Sound.play("level", 0.7, 0.4)
		end },
		{ at = -0.1, act = function()
			Sound.play("ride", 0.6, 0.7)
		end },
		{ at = 0.4, act = function(g: G)
			Sound.voice("giant_crab", if g.hit then "win" else "effort", nil, 0.6)
		end },
	},
}
-- Топот по земле, когда бежит боком.
for i = 0, 3 do
	table.insert(look.cues, 7 + i, { at = -2.16 + i * 0.12, act = function(g: G)
		puff(g, "dust", Path.frame(g.spot.d + g.look.d, g.look.x + GO * i / 3, -1.4), 0.1)
		Sound.play("step", 0.6 + (i % 2) * 0.1, 1.3)
		Fx.shake(0.5)
	end })
end
return look
