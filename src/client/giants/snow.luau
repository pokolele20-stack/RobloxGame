--!strict
-- Морж-гора, снежный мир. Издали это холм с ёлками. Холм трогается, морж вырывается из-под снега, встаёт на ласты, набирает воздух
-- и бросает себя пузом на половину дороги. Лёжа отряхивается, провожает сани взглядом и съезжает обратно в сугроб.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Sound = require(script.Parent.Parent.Sound)

type G = Giants.Giant
local add, puff = Giants.add, Giants.puff
local WHITE = { "FFFFFF", "DCEEFF" }

local function clone(base: Giants.Pose, more: Giants.Pose): Giants.Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end

-- Стоит на ластах: так он вылеплен.
local STAND: Giants.Pose = { Root = { 0, 0, 0, 0, -2.4 }, Gaze = { 1 }, PlantL = { 1 }, LidL = { -14 } }
-- Лежит пузом на дороге: грудь вниз, подбородок вперёд, ласты в стороны, хвост задран.
local FLAT: Giants.Pose = {
	Root = { 0, -16, 0, 1, 0 }, Gaze = { 0.25 }, PlantL = { 1 },
	Body = { -7 }, Chest = { -26 }, Chest2 = { -18 }, Neck = { 8 }, Head = { 56 }, Hip = { 9 }, Tail = { 16 }, Tail2 = { 18 },
	FlipL1 = { 26, 0, -34 }, FlipL2 = { 14, 0, -10 }, FlipL3 = { 10, 0, 40 }, FlankL = { 0, 0, 0, -0.35, -0.1 }, LidL = { -10 },
}
local poses: { [string]: Giants.Pose } = {
	-- Спит под снегом: снаружи только шапка с ёлками.
	sleep = { Root = { -4, 0, 0, 0, -34 }, Chest = { -34 }, Chest2 = { -34 }, Neck = { -20 }, Head = { 6 }, LidL = { -78 }, FlipL1 = { 40, 0, -20 } },
	stir = { Root = { -2, 0, 0, 0, -31.5 }, Chest = { -34 }, Chest2 = { -34 }, Neck = { -20 }, Head = { 6 }, LidL = { -78 }, FlipL1 = { 40, 0, -20 } },
	-- Приседает перед рывком наверх.
	coil = { Root = { -8, 0, 0, 0, -38 }, Chest = { -40 }, Chest2 = { -38 }, Neck = { -20 }, Head = { 6 }, LidL = { -78 }, FlipL1 = { 40, 0, -20 } },
	-- Вырвался: свечкой вверх, пасть открыта, ласты врозь.
	breach = {
		Root = { 0, 0, 0, 0, 4 }, Body = { 46 }, Hip = { -34 }, Tail = { -8 }, Chest = { 12 }, Chest2 = { 8 }, Neck = { 0 }, Head = { -8 }, Jaw = { -30 },
		FlipL1 = { 10, 0, -58 }, FlipL2 = { 0, 0, -18 }, FlipL3 = { 0, 0, -20 }, BrowL = { 0, 0, -10, 0, 0.2 }, CheekL = { 0, 0, 0, -0.1 }, PadL = { 12 },
	},
	hang = {
		Root = { 0, 0, 0, 0, 7 }, Body = { 38 }, Hip = { -28 }, Tail = { 6 }, Chest = { 4 }, Chest2 = { 0 }, Neck = { -12 }, Head = { -30 }, Jaw = { -20 },
		FlipL1 = { 20, 0, -66 }, FlipL2 = { 0, 0, -26 }, FlipL3 = { 0, 0, -30 }, BrowL = { 0, 0, -10, 0, 0.2 }, LidL = { 8 },
	},
	-- Упал на ласты: грудь проседает, щёки едут вниз.
	land = clone(STAND, {
		Root = { 0, 0, 0, 0, -3.4 }, Body = { -8, 0, 0, 0, -0.35 }, Hip = { 6 }, Chest = { -12 }, Chest2 = { -8 }, Neck = { -10 }, Head = { 8 }, Tail = { 14 }, Tail2 = { 10 },
		LidL = { -70 }, CheekL = { 0, 0, 0, -0.1, -0.2 }, BellyC = { 0, 0, 0, 0, -0.1, -0.35 }, FlankL = { 0, 0, 0, -0.35 },
	}),
	stand = clone(STAND, { Body = { 4 }, Chest = { 4 }, Neck = { 4 } }),
	-- Заметил: шея вперёд, брови вниз.
	notice = clone(STAND, { Body = { -2 }, Chest = { -7 }, Chest2 = { -6 }, Neck = { -6 }, Head = { 12 }, BrowL = { 0, 0, 14, 0, -0.16, -0.05 }, LidL = { -26 }, PadL = { -6 } }),
	-- Вдох: грудь растёт, голова уходит назад, щёки пухнут, ласты ещё стоят.
	inhale = clone(STAND, {
		Root = { 0, 0, 0, -0.1, -2.4 }, Body = { 12, 0, 0, 0, 0.1 }, Hip = { -9 }, Chest = { 10, 0, 0, 0, 0.12, -0.1 }, Chest2 = { 8 }, Neck = { 6 }, Head = { 4 }, Jaw = { -14 },
		BellyC = { 0, 0, 0, 0, 0.25, -0.55 }, FlankL = { 0, 0, 0, -0.4, 0.1 }, CheekL = { 0, 0, 0, -0.35, 0, -0.05 }, BrowL = { 0, 0, -8, 0, 0.18 }, LidL = { -6 }, PadL = { 8 },
	}),
	-- Встал на дыбы: ласты раскрыты, щёки надуты до предела, глаза вниз на сани.
	rear = {
		Root = { 0, 0, 0, -0.2, -5 }, Gaze = { 0.8 }, Body = { 40, 0, 0, 0, 0.3 }, Hip = { -36 }, Tail = { 8 }, Tail2 = { 14 }, Chest = { 14, 0, 0, 0, 0.15, -0.1 }, Chest2 = { 6 }, Neck = { -18 }, Head = { -34 },
		FlipL1 = { 24, 0, -62 }, FlipL2 = { 0, 0, -16 }, FlipL3 = { 0, 0, -16 }, BellyC = { 0, 0, 0, 0, -0.35, -1.0 }, FlankL = { 0, 0, 0, -1.25, -0.9, -0.5 }, FlukeL = { 0, 66, 0, -1.6, -0.6, -1.4 },
		CheekL = { 0, 0, 0, -0.55, 0, -0.12 }, BrowL = { 0, 0, 18, 0, -0.12, -0.05 }, LidL = { -12 }, PadL = { 4 },
	},
	-- Замер на самом верху.
	hold = {
		Root = { 0, 0, 0, -0.24, -4.4 }, Gaze = { 0.8 }, Body = { 46, 0, 0, 0, 0.35 }, Hip = { -40 }, Tail = { 14 }, Tail2 = { 20 }, Chest = { 16, 0, 0, 0, 0.15, -0.1 }, Chest2 = { 7 }, Neck = { -20 }, Head = { -40 },
		FlipL1 = { 34, 0, -74 }, FlipL2 = { 0, 0, -12 }, FlipL3 = { 0, 0, -8 }, BellyC = { 0, 0, 0, 0, -0.4, -1.05 }, FlankL = { 0, 0, 0, -1.35, -0.95, -0.5 }, FlukeL = { 0, 74, 0, -1.8, -0.6, -1.6 },
		CheekL = { 0, 0, 0, -0.6, 0, -0.12 }, BrowL = { 0, 0, 22, 0, -0.12, -0.05 }, LidL = { -4 }, PadL = { 4 },
	},
	-- Летит вниз: тело уже плашмя, ласты назад, глаза зажмурены.
	dive = clone(FLAT, {
		Root = { 0, -10, 0, 0.66, 13 }, Body = { 14 }, Hip = { -4 }, Chest = { -14 }, Chest2 = { -14 }, Neck = { 0 }, Head = { 34 }, PlantL = { 0 }, Gaze = { 0 }, Tail = { 22 }, Tail2 = { 24 },
		FlipL1 = { 6, 0, -84 }, FlipL2 = { 0, 0, -20 }, FlipL3 = { 0, 0, -10 }, CheekL = { 0, 0, 0, -0.4, 0.2 }, LidL = { -70 }, BellyC = { 0, 0, 0, 0, 0.3, -0.5 },
	}),
	slam = clone(FLAT, {}),
	-- Расплющился.
	squash = clone(FLAT, {
		Root = { 0, -16, 0, 1, -1.2 }, Body = { -9, 0, 0, 0, -0.3 }, Chest = { -32 }, Chest2 = { -22, 0, 0, 0, -0.2 }, Neck = { 4 }, Head = { 56 }, BellyC = { 0, 0, 0, 0, 0.5, -0.4 }, FlankL = { 0, 0, 0, -1.0, 0.25 },
		CheekL = { 0, 0, 0, -0.5, -0.25 }, LidL = { -78 }, Tail = { 30 }, Tail2 = { 30 }, Jaw = { -16 }, Gaze = { 0 },
	}),
	bounce = clone(FLAT, { Root = { 0, -16, 0, 1, 2.6 }, Body = { -4, 0, 0, 0, 0.2 }, Chest = { -22 }, Chest2 = { -14 }, Head = { 60 }, FlankL = { 0, 0, 0, 0.1 }, LidL = { -30 }, Tail = { 4 }, Tail2 = { 0 }, Gaze = { 0.7 } }),
	rest = clone(FLAT, { Head = { 60 }, Gaze = { 0.6 } }),
	-- Промахнулся: приподнял голову, моргает вслед, усы вниз.
	puzzled = clone(FLAT, { Chest = { -16 }, Chest2 = { -8 }, Neck = { 10 }, Head = { 34, 0, 14 }, Gaze = { 1 }, BrowL = { 0, 0, -12, 0, 0.22 }, LidL = { 4 }, PadL = { -10 }, Jaw = { -6 } }),
	huff = clone(FLAT, { Chest = { -24 }, Chest2 = { -14 }, Neck = { 4 }, Head = { 44 }, Gaze = { 0.4 }, BrowL = { 0, 0, 16, 0, -0.16 }, LidL = { -40 }, PadL = { 16 }, CheekL = { 0, 0, 0, -0.45 }, Jaw = { 0 } }),
	-- Попал: грудь колесом, голова назад, хохочет.
	proud = clone(FLAT, { Body = { -2 }, Chest = { -16 }, Chest2 = { -10 }, Neck = { 12 }, Head = { 38 }, Gaze = { 0.6 }, Jaw = { -30 }, BrowL = { 0, 0, -14, 0, 0.2 }, LidL = { -44 }, PadL = { 14 }, CheekL = { 0, 0, 0, -0.2, 0.15 } }),
	-- Сползает назад двумя толчками.
	push = clone(STAND, { Root = { 0, -6, 0, 0.62, -0.4 }, Body = { 2, 0, 0, 0, 0.2 }, Chest = { -8 }, Chest2 = { -10 }, Neck = { -4 }, Head = { 22 }, Gaze = { 0.6 }, PlantL = { 0 }, FlipL1 = { -18, 0, -16 }, FlipL2 = { -10 }, FlipL3 = { 20 }, Tail = { 14 } }),
	slide = clone(STAND, { Root = { 0, -2, 0, 0.3, -3 }, Body = { -4 }, Chest = { -18 }, Chest2 = { -14 }, Neck = { -4 }, Head = { 26 }, Gaze = { 0.6 }, PlantL = { 0 }, FlipL1 = { 12, 0, -22 }, FlipL2 = { 6 }, Tail = { 6 } }),
	push2 = clone(STAND, { Root = { 0, 0, 0, 0.12, -2.6 }, Body = { 4, 0, 0, 0, 0.2 }, Chest = { -2 }, Neck = { 0 }, Head = { 12 }, Gaze = { 0.5 }, PlantL = { 0 }, FlipL1 = { -12, 0, -10 }, FlipL2 = { -8 }, FlipL3 = { 14 } }),
	-- Уходит под снег и засыпает.
	sink = { Root = { -4, 0, 0, 0, -20 }, Chest = { -14 }, Chest2 = { -12 }, Head = { 14 }, Gaze = { 0.3 }, LidL = { -56 }, FlipL1 = { 30, 0, -40 } },
	gone = { Root = { -4, 0, 0, 0, -39 }, Chest = { -34 }, Chest2 = { -34 }, Neck = { -20 }, Head = { 6 }, LidL = { -78 }, FlipL1 = { 40, 0, -20 } },
}

local AWAY: { Giants.Key } = {
	{ at = 1.5, pose = "push" }, { at = 1.85, pose = "slide", ease = "fall" }, { at = 2.2, pose = "push2" }, { at = 2.6, pose = "stand" }, { at = 3.2, pose = "sink" }, { at = 3.8, pose = "gone", ease = "fall" },
}
local function after(list: { Giants.Key }): { Giants.Key }
	for _, key in AWAY do
		table.insert(list, key)
	end
	return list
end

-- Брызги снега из-под тела в сторону dir.
local function spray(g: G, name: string, at: CFrame, time: number)
	puff(g, name, at, time)
end

-- Общее для обоих ударов: дыхание, дрожь холма, отряхивание, сугроб.
local function alive(g: G, dt: number): number
	local t = g.t
	local clock = g.data.clock or 0
	clock += dt
	g.data.clock = clock
	-- Дышит всегда: пузо и бока ходят, голова чуть плывёт.
	local breath = math.sin(clock * 2.3)
	add(g, "BellyC", 0, 0, 0, 0, 0.05 * breath, -0.12 * breath)
	add(g, "FlankL", 0, 0, 0, -0.1 * breath)
	add(g, "FlankR", 0, 0, 0, 0.1 * breath)
	add(g, "Chest", 0.8 * breath)
	add(g, "Head", -0.7 * math.sin(clock * 2.3 - 0.7))
	-- Холм дрожит перед тем, как встать.
	local shake = math.clamp((t + 4.7) / 0.5, 0, 1) * math.clamp((-3.95 - t) / 0.2, 0, 1)
	if shake > 0 then
		add(g, "Root", 0, 0, math.sin(clock * 43) * 1.2 * shake, 0, math.sin(clock * 31) * 0.5 * shake)
		for i, tree in { "TreeA", "TreeB", "TreeC" } do
			add(g, tree, math.sin(clock * 24 + i) * 9 * shake, 0, math.cos(clock * 21 + i * 2) * 9 * shake)
		end
	end
	-- Отряхивается: голова и шея мотаются, щёки и усы догоняют.
	local wag = if g.track == "main" then math.clamp((t + 2.75) / 0.12, 0, 1) * math.clamp((-2.1 - t) / 0.25, 0, 1) else 0
	if wag > 0 then
		local a = math.sin((t + 2.75) * 26)
		add(g, "Chest2", 0, a * 7 * wag, a * 4 * wag)
		add(g, "Neck", 0, a * 14 * wag, a * 9 * wag)
		add(g, "Head", 0, math.sin((t + 2.75) * 26 - 0.8) * 20 * wag, math.sin((t + 2.75) * 26 - 0.8) * 13 * wag)
		add(g, "LidL", -50 * wag)
		add(g, "LidR", -50 * wag)
	end
	-- Сугроб стоит на месте всегда: спящего моржа он прячет, при рывке вздувается, под ушедшим оседает.
	local rise = math.clamp((t + 4.08) / 0.24, 0, 1)
	local gone = if g.track == "main" then 0 else math.clamp((g.since - 3.1) / 0.8, 0, 1)
	local high = 1.8 * (1 - (1 - rise) ^ 2) - 0.8 * math.clamp((t + 3.84) / 0.3, 0, 1)
	local home = g.home * CFrame.new(0, 0, 1.5 * g.rig.scale)
	g.fixed.Mound = home * CFrame.new(0, -1.6 + 1.6 * high - 1.6 * gone, 0)
	return clock
end

local look: Giants.Look = {
	id = "giant_walrus", height = 50, x = 80, d = 17, yaw = 26, reach = 49,
	poses = poses,
	main = {
		{ at = -4.7, pose = "sleep" }, { at = -4.35, pose = "stir" }, { at = -4.1, pose = "coil" }, { at = -3.72, pose = "breach", ease = "rise" }, { at = -3.42, pose = "hang" },
		{ at = -3.1, pose = "land", ease = "fall" }, { at = -2.7, pose = "stand", ease = "back" }, { at = -2.25, pose = "stand" }, { at = -1.95, pose = "notice", ease = "rise" }, { at = -1.65, pose = "notice" },
		{ at = -1.0, pose = "inhale" }, { at = -0.58, pose = "rear", ease = "soft" }, { at = -0.32, pose = "hold", ease = "rise" },
		{ at = -0.12, pose = "dive", ease = "fall" }, { at = 0, pose = "slam", ease = "line" }, { at = 0.07, pose = "squash", ease = "rise" }, { at = 0.24, pose = "bounce" }, { at = 0.42, pose = "rest", ease = "fall" },
	},
	miss = after({ { at = 0.3, pose = "puzzled", ease = "rise" }, { at = 0.8, pose = "puzzled" }, { at = 1.05, pose = "huff" }, { at = 1.2, pose = "huff" } }),
	hit = after({ { at = 0.3, pose = "proud", ease = "back" }, { at = 1.2, pose = "proud" } }),
	pass = { { at = 0.5, pose = "notice" }, { at = 1.4, pose = "stand" }, { at = 2.6, pose = "stand" }, { at = 3.2, pose = "sink" }, { at = 3.8, pose = "gone", ease = "fall" } },
	soft = {
		TreeA = { 9, 0.16, 0.05 }, TreeB = { 11, 0.16, 0.06 }, TreeC = { 13, 0.16, 0.06 }, CheekL = { 15, 0.25, 0.03 }, CheekR = { 15, 0.25, 0.03 }, PadL = { 17, 0.25, 0.03 }, PadR = { 17, 0.25, 0.03 },
		BellyC = { 13, 0.24, 0.02 }, FlankL = { 13, 0.24, 0.02 }, FlankR = { 13, 0.24, 0.02 }, Tail = { 13, 0.5, 0.01 }, Tail2 = { 10, 0.4, 0.02 }, FlukeL = { 11, 0.3, 0.05 }, FlukeR = { 11, 0.3, 0.05 },
		BrowL = { 22, 0.3, 0.02 }, BrowR = { 22, 0.3, 0.02 }, Jaw = { 24, 0.35, 0.02 },
	},
	kin = { poses = poses, alive = alive, stand = STAND, flat = FLAT },
	feet = { { "FlipL1", "FlipL2", "FlipL3" }, { "FlipR1", "FlipR2", "FlipR3" } },
	gaze = { neck = "Neck", head = "Head", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 9 },
	build = function(g: G)
		Giants.cloud(g, "burst", Vector3.new(60, 6, 60), { tex = "smoke", colors = WHITE, size = 17, rate = 70, life = 1, speed = 26, up = -22, spin = 60, alpha = 0.12, grow = 1.3 })
		Giants.cloud(g, "flakes", Vector3.new(66, 10, 66), { tex = "flake", colors = { "FFFFFF" }, size = 2.6, rate = 60, life = 1.5, speed = 34, up = -34, spin = 120 })
		Giants.cloud(g, "wave", Vector3.new(12, 5, 74), { tex = "smoke", colors = WHITE, size = 20, rate = 90, life = 0.9, speed = 30, up = -26, spin = 60, alpha = 0.1, grow = 1.4 })
		Giants.cloud(g, "hit", Vector3.new(16, 3, 26), { tex = "smoke", colors = WHITE, size = 9, rate = 60, life = 0.8, speed = 14, up = -10, spin = 60, alpha = 0.15, grow = 1.5 })
		Giants.cloud(g, "breath", Vector3.new(4, 3, 4), { tex = "smoke", colors = WHITE, size = 6, rate = 24, life = 0.8, speed = 9, up = 6, spin = 40, alpha = 0.35, grow = 1.8 })
	end,
	frame = function(g: G, dt: number)
		local t, clock = g.t, alive(g, dt)
		-- Держит воздух на самом верху: мелкая дрожь от натуги.
		if g.track == "main" and t > -0.6 and t < -0.3 then
			add(g, "Head", math.sin(clock * 60) * 1.1)
			add(g, "Chest", math.sin(clock * 53) * 0.7)
		end
		-- На дыбах переваливается: пузо и бока отстают от спины.
		local rock = if g.track == "main" then Giants.step(t, -0.85, -0.65) * (1 - Giants.step(t, -0.22, -0.1)) else 0
		if rock > 0 then
			local a = math.sin((t + 0.8) * 10.5)
			add(g, "Root", 0, 0, 6.5 * a * rock)
			add(g, "Chest2", 0, 0, -5 * a * rock)
			-- Ласты растопырены и подрагивают, голова всё тянется вверх.
			local reach = Giants.step(t, -0.72, -0.16) * rock
			for n, name in { "FlipL1", "FlipR1" } do
				local side = if n == 1 then -1 else 1
				add(g, name, 7 * math.sin(clock * 13 + n) * rock, 0, side * 9 * math.sin((t + 0.8) * 10.5 - 0.7) * rock)
				add(g, (string.gsub(name, "1", "2")), 0, 0, side * 7 * math.sin((t + 0.8) * 10.5 - 1.5) * rock)
			end
			add(g, "Neck", 9 * reach - 4)
			add(g, "Head", 6 * reach, 0, -4 * a * rock)
			add(g, "Tail", 8 * math.sin((t + 0.8) * 10.5 - 1.2) * rock)
			add(g, "BellyC", 0, 0, 0, -0.22 * math.sin((t + 0.8) * 10.5 - 0.9) * rock)
		end
		if g.track == "hit" and g.since > 0.25 and g.since < 1.3 then
			local ha = math.sin(g.since * 22)
			add(g, "Chest", 3 * ha)
			add(g, "Head", 5 * ha)
			add(g, "Jaw", 10 * ha)
			add(g, "BellyC", 0, 0, 0, 0, 0.16 * ha)
		elseif g.track == "miss" and g.since > 0.85 and g.since < 1.25 then
			add(g, "Head", 0, math.sin((g.since - 0.85) * 32) * 12)
		end
		-- Снежный вал расходится от шлепка вдоль дороги и оседает.
		local w = math.clamp(t / 0.75, 0, 1)
		local mark: CFrame = if t < 0 then g.root else (g.data.fall or g.root)
		if t >= 0 and not g.data.fall then
			g.data.fall = g.root
		end
		local far, up = 34 * (1 - (1 - w) ^ 2), if w <= 0 or w >= 1 then -14 else -12 + 13.5 * math.sin(math.pi * math.min(1, 0.12 + w) ^ 0.7)
		for name, side in { WaveL = -1, WaveR = 1 } :: { [string]: number } do
			g.fixed[name] = mark * CFrame.new(side * far * 0.9, up, -1.5 * g.rig.scale - far * 0.12) * CFrame.Angles(0, 0, side * -0.25 * w)
		end
	end,
	cues = {
		{ at = -4.6, act = function(g: G)
			Sound.play("step", 0.4, 1.4)
			puff(g, "flakes", g.home * CFrame.new(0, 14, 0), 0.6)
		end },
		{ at = -4.25, act = function()
			Sound.play("step", 0.45, 1.6)
		end },
		{ at = -4.02, act = function(g: G)
			puff(g, "burst", g.home * CFrame.new(0, 5, -8), 0.35)
			puff(g, "flakes", g.home * CFrame.new(0, 20, -8), 0.5)
			Fx.smash(g.home * CFrame.new(0, 8, -16), Vector3.zero)
			Sound.play("smash", 0.5, 1.2)
			Fx.shake(1.2)
		end },
		{ at = -3.75, act = function()
			Sound.voice("giant_walrus", "roar", nil, 0.9)
		end },
		{ at = -3.1, act = function(g: G)
			puff(g, "burst", g.home * CFrame.new(0, 2, -24), 0.18)
			Sound.play("land", 0.45, 1.5)
			Fx.shake(1.6)
		end },
		{ at = -2.7, act = function(g: G)
			puff(g, "flakes", g.root * CFrame.new(0, 40, -14), 0.5)
		end },
		{ at = -1.6, act = function()
			Sound.play("boost", 0.5, 1)
		end },
		{ at = -0.6, act = function()
			Sound.voice("giant_walrus", "effort", nil, 0.5)
		end },
		{ at = -0.14, act = function(g: G)
			Giants.crush(g, 44, 22, 34)
		end },
		{ at = 0, act = function(g: G)
			local at = g.root * CFrame.new(0, 2, -16)
			puff(g, "wave", at * CFrame.Angles(0, math.pi / 2, 0), 0.22)
			puff(g, "flakes", at, 0.3)
			Fx.smash(at * CFrame.new(-20, 0, 0), Vector3.zero)
			Fx.smash(at * CFrame.new(20, 0, 0), Vector3.zero)
			Sound.play("crash", 0.5, 1.4)
			Sound.play("land", 0.4, 1.6)
			Fx.shake(5)
		end },
		{ at = 1.35, act = function(g: G)
			puff(g, "breath", g.rig:node("Head") * CFrame.new(0, -3, -14), 0.3)
			Sound.play("land", 0.6, 0.6)
		end },
	},
}
return look
