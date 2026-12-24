--!strict
-- Землерой-медведь, лесной мир. Издали это бугор с пнём. Пень выглядывает, под ним оказывается морда, потом медведь вырывается наружу,
-- отряхивает землю, чует сани носом-звездой и ныряет в нору. Кротовый ход бежит под дорогу, и три бугра взрываются по очереди:
-- лапа, другая лапа, голова в пне. Напоследок он выныривает на обочине впереди, чтобы досмотреть, чем кончилось.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local TrackView = require(script.Parent.Parent.TrackView)

type G = Giants.Giant
local add, puff = Giants.add, Giants.puff
local SOIL = { "B07A54", "7A4A34" }
local HOME = 78 -- где нора
local FACE = 62 -- доворот к игроку, когда вылезает на дороге

local function clone(base: Giants.Pose, more: Giants.Pose): Giants.Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end

-- Стоит на передних лапах: так он вылеплен.
local STAND: Giants.Pose = { Root = { 0, 0, 0, 0, -2.4 }, Gaze = { 1 }, PlantL = { 1 }, LidL = { -14 } }
local HID: Giants.Pose = { Root = { 0, 0, 0, 0, -43.5 }, LidL = { -78 }, EarL = { -70, 0, 10 }, ArmL1 = { -6, 0, 14 }, Head = { -10 } }
local DOWN: Giants.Pose = { Root = { 0, 0, 0, 0, -95 }, Gaze = { 0 }, LidL = { -20 }, ArmL1 = { 60 } }
-- По пояс в норе: лапы на краю.
local BUST: Giants.Pose = { Root = { 0, 0, 0, 0, -11 }, Gaze = { 1 }, PlantL = { 1 }, Body = { 6 }, Chest = { 4 }, LidL = { -8 } }
-- Лапа из-под земли: плечо вверх, голова ушла вниз и вбок, снаружи только лапа.
local function punch(side: string, high: number, curl: number): Giants.Pose
	local s = if side == "L" then -1 else 1
	local rest = if side == "L" then "R" else "L"
	return {
		Root = { -4, 0, 38 * s, 0, high }, Neck = { -30 }, Head = { -30 }, LidL = { -60 },
		["Arm" .. side .. "1"] = { 150, 0, -14 * s }, ["Arm" .. side .. "2"] = { 24 }, ["Arm" .. side .. "3"] = { -84 + curl }, ["Claw" .. side] = { curl * 0.5 },
		["Arm" .. rest .. "1"] = { 20, 0, 20 * s }, ["Arm" .. rest .. "2"] = { 0 }, ["Arm" .. rest .. "3"] = { 0 }, ["Claw" .. rest] = { 0 },
	}
end
-- Голова посреди дороги: лапы под землёй, вширь он не больше бугра.
local PEEK: Giants.Pose = {
	Root = { 0, 0, 0, 0, -25 }, Gaze = { 0.6 }, Body = { 4 }, Neck = { 6 }, Head = { 6 }, Jaw = { -26 }, LidL = { 6 }, BrowL = { 0, 0, -12, 0, 0.25 }, EarL = { 10, 0, -14 }, CheekL = { 0, 0, 0, -0.12 },
	ArmL1 = { 10, 0, 26, 1.4, -1.2 }, ArmL2 = { 0, 0, 0 }, ArmL3 = { -20 },
}

local poses: { [string]: Giants.Pose } = {
	sleep = HID,
	stir = clone(HID, { Root = { 0, 0, 5, 0, -40.5 } }),
	-- Приподнял пень: одни глаза над краем норы.
	peek = clone(HID, { Root = { 0, 0, -4, 0, -30 }, Head = { 6 }, LidL = { -34 }, EarL = { 0 }, BrowL = { 0, 0, -10, 0, 0.2 } }),
	coil = clone(HID, { Root = { 0, 0, 0, 0, -43 }, Head = { -8 }, LidL = { -78 } }),
	-- Вырвался: лапы вверх, пасть открыта.
	breach = {
		Root = { 0, 0, 0, 0, 5 }, Body = { 20 }, Chest = { 10 }, Neck = { 6 }, Head = { 2 }, Jaw = { -34 }, LidL = { 6 }, BrowL = { 0, 0, -12, 0, 0.25 }, EarL = { -20 },
		ArmL1 = { 104, 0, -44 }, ArmL2 = { 16, 0, -8 }, ArmL3 = { -50 }, ClawL = { 18 }, LegL1 = { 26, 0, -16 }, LegL3 = { -30 }, Tail = { 20 },
	},
	hang = {
		Root = { 0, 0, 0, 0, 9 }, Body = { 12 }, Chest = { 4 }, Neck = { 0 }, Head = { -10 }, Jaw = { -22 }, LidL = { 8 }, BrowL = { 0, 0, -12, 0, 0.25 }, EarL = { 24 },
		ArmL1 = { 84, 0, -56 }, ArmL2 = { 10, 0, -10 }, ArmL3 = { -30 }, ClawL = { 24 }, LegL1 = { 44, 0, -20 }, LegL3 = { -30 }, Tail = { -10 },
	},
	-- Упал на лапы: плечи выше головы, брюхо проседает.
	land = clone(STAND, {
		Root = { 0, 0, 0, 0, -7 }, Body = { -10, 0, 0, 0, -0.3 }, Chest = { -12 }, Neck = { -14 }, Head = { 10 }, Jaw = { -6 }, LidL = { -74 }, EarL = { -26 }, BellyC = { 0, 0, 0, 0, -0.3, -0.15 },
		CheekL = { 0, 0, 0, -0.1, -0.2 }, Tail = { 26 }, ClawL = { 16 },
	}),
	stand = clone(STAND, { Body = { 3 }, Chest = { 3 }, Neck = { 4 } }),
	-- Чует: шея вытянута, нос вперёд.
	notice = clone(STAND, { Body = { -4 }, Chest = { -8 }, Neck = { -4, 0, 0, 0, 0, -0.3 }, Head = { 14 }, BrowL = { 0, 0, 12, 0, -0.1 }, LidL = { -24 }, EarL = { 14, -16 }, Nose = { 0, 0, 0, 0, 0, -0.12 } }),
	-- Встал на дыбы, лапы над головой: сейчас нырнёт. Морда смотрит на сани.
	rear = {
		Root = { 0, 0, 0, -3, -1 }, Gaze = { 0.7 }, Body = { 22, 0, 0, 0, 0.4 }, Chest = { 16 }, Neck = { -8 }, Head = { -20 }, Jaw = { -8 }, CheekL = { 0, 0, 0, -0.35 }, BellyC = { 0, 0, 0, 0, 0.1, -0.4 },
		ArmL1 = { 122, 0, -34 }, ArmL2 = { 20, 0, 20 }, ArmL3 = { -58 }, ClawL = { 8 }, LegL1 = { -14, 0, -8 }, LegL3 = { 0 }, BrowL = { 0, 0, 16, 0, -0.1 }, LidL = { -16 }, EarL = { -14 },
	},
	hold = {
		Root = { 0, 0, 0, -4, 1.5 }, Gaze = { 0.7 }, Body = { 29, 0, 0, 0, 0.6 }, Chest = { 20 }, Neck = { -10 }, Head = { -26 }, Jaw = { 0 }, CheekL = { 0, 0, 0, -0.5 }, BellyC = { 0, 0, 0, 0, 0.1, -0.55 },
		ArmL1 = { 140, 0, -26 }, ArmL2 = { 22, 0, 26 }, ArmL3 = { -66 }, ClawL = { 0 }, LegL1 = { -20, 0, -8 }, LegL3 = { -14 }, BrowL = { 0, 0, 22, 0, -0.12 }, LidL = { -6 }, EarL = { -20 },
	},
	-- Прыжок дугой: спина горбом, лапы вытянуты в нору.
	leap = {
		Root = { 0, 0, 0, 0, 19 }, Body = { -58, 0, 0, 0, 0.4, -0.6 }, Chest = { -20 }, Neck = { 6 }, Head = { 16 }, LidL = { -40 }, ArmL1 = { 156, 0, 8 }, ArmL2 = { 22 }, ArmL3 = { -84 }, EarL = { 40 },
		LegL1 = { 34, 0, -10 }, LegL2 = { -30 }, LegL3 = { -20 }, Tail = { -20 }, CheekL = { 0, 0, 0, -0.45 },
	},
	plunge = {
		Root = { 0, 0, 0, 0, 7 }, Body = { -128, 0, 0, 0, 0, -1.6 }, Chest = { -16 }, Neck = { -6 }, Head = { 0 }, LidL = { -78 }, ArmL1 = { 168, 0, 10 }, ArmL2 = { 16 }, ArmL3 = { -84 }, EarL = { 50 },
		LegL1 = { 4, 0, -14 }, LegL2 = { -44 }, LegL3 = { -30 }, Tail = { -10 },
	},
	-- Застрял: снаружи зад и задние лапы, болтает ими.
	kick = {
		Root = { 0, 0, 0, 0, -5 }, Body = { -160, 0, 0, 0, 0, -2 }, Chest = { -8 }, LidL = { -78 }, ArmL1 = { 160, 0, 10 }, ArmL3 = { -84 }, LegL1 = { -26, 0, -20 }, LegL2 = { -16 }, LegL3 = { -10 }, Tail = { 14 },
	},
	gulp = { Root = { 0, 0, 0, 0, -62 }, Body = { -172, 0, 0, 0, 0, -2 }, LidL = { -78 }, ArmL1 = { 160, 0, 10 }, ArmL3 = { -84 }, LegL1 = { -10, 0, -6 }, LegL2 = { -10 }, LegL3 = { -30 } },
	under = DOWN,
	lowR = punch("R", -76, 0), upR = punch("R", -37, 0), curlR = punch("R", -41, 46),
	lowL = punch("L", -76, 0), upL = punch("L", -37, 0), curlL = punch("L", -41, 46),
	lowC = clone(PEEK, { Root = { 0, 0, 0, 0, -64 }, Head = { -14 } }),
	-- Голова в пне выскочила и огляделась.
	pop = clone(PEEK, { Root = { 0, 0, 0, 0, -26 }, Head = { 14 } }),
	look = clone(PEEK, { Root = { 0, 0, 0, 0, -29 }, Head = { 4 }, Jaw = { -10 }, LidL = { -10 } }),
	-- Вынырнул на обочине впереди.
	out = clone(BUST, { Root = { 0, 0, 0, 0, -5 }, Head = { 6 }, Jaw = { -18 }, LidL = { 6 }, BrowL = { 0, 0, -12, 0, 0.25 }, EarL = { -16 } }),
	-- Промахнулся: лапа чешет под пнём, пень съехал, пасть приоткрыта.
	puzzled = clone(BUST, {
		Root = { 0, 0, 0, 0, -9 }, Body = { 8 }, Chest = { 4, 0, 4 }, Neck = { 0, 0, -6 }, Head = { 0, 0, -15 }, Hat = { 0, 0, -22, 0.35 }, Jaw = { -14 }, LidL = { 8 }, LidR = { -26 }, BrowL = { 0, 0, -14, 0, 0.32 }, BrowR = { 0, 0, -10, 0, -0.06 },
		PlantR = { 0 }, ArmR1 = { 116, 10, 24 }, ArmR2 = { 70, 0, -16 }, ArmR3 = { -46 }, ClawR = { -20 }, EarL = { 0, 0, -10 },
	}),
	-- Фыркнул и махнул лапой вслед.
	huff = clone(BUST, {
		Root = { 0, 0, 0, 0, -12 }, Chest = { -8 }, Neck = { -4 }, Head = { 2, 0, 6 }, Hat = { 0, 0, 6 }, LidL = { -44 }, BrowL = { 0, 0, 18, 0, -0.14 }, CheekL = { 0, 0, 0, -0.4 }, EarL = { -24 },
		PlantR = { 0 }, ArmR1 = { 74, 0, 30 }, ArmR2 = { 24 }, ArmR3 = { -20 }, ClawR = { 20 },
	}),
	-- Попал: голова назад, лапой по земле, хохочет.
	laugh = clone(BUST, {
		Root = { 0, 0, 0, 0, -8 }, Body = { 12 }, Chest = { 10 }, Neck = { 8 }, Head = { 0 }, Hat = { -12 }, Jaw = { -36 }, LidL = { -52 }, BrowL = { 0, 0, -14, 0, 0.25 }, CheekL = { 0, 0, 0, -0.15, 0.2 }, EarL = { 14 },
		PlantR = { 0 }, ArmR1 = { 66, 0, 22 }, ArmR2 = { 30 }, ArmR3 = { -30 },
	}),
	sink = clone(BUST, { Root = { 0, 0, 0, 0, -30 }, Head = { 6 }, LidL = { -40 }, EarL = { -40 } }),
	gone = clone(HID, { Root = { 0, 0, 0, 0, -70 } }),
}

-- Где сейчас медведь: 0 у себя, 1..3 под бугром, 4 на обочине впереди.
local function stage(g: G): number
	if g.track == "hit" or g.track == "miss" then
		return 4
	elseif g.track == "pass" or g.t < -0.48 or not g.data.spots then
		return 0
	end
	return if g.t < 0.345 then 1 elseif g.t < 0.755 then 2 else 3
end

-- Выскакивает рядом с санями, а не в них: край бугра всё равно накрывает землёй.
local function beside(g: G, x: number, i: number): number
	-- Правая лапа клонится вправо, левая влево: с той стороны саням нужно больше места.
	local left, right = g.ride.x - (if i == 1 then 27 elseif i == 2 then 17.5 else 21), g.ride.x + (if i == 2 then 27 elseif i == 1 then 17.5 else 21)
	if x <= left or x >= right then
		return x
	end
	return if right > 30 or left > -30 and x - left < right - x then left else right
end

local RUNS = { { -0.54, -0.06 }, { 0.2, 0.37 }, { 0.62, 0.79 } } -- когда ход бежит к каждому бугру

local look: Giants.Look = {
	id = "giant_mole", height = 43.5, x = HOME, d = 17, yaw = 30, reach = 0, turn = 1.24, sole = 1.1,
	poses = poses,
	main = {
		{ at = -4.8, pose = "sleep" }, { at = -4.5, pose = "stir" }, { at = -4.25, pose = "peek", ease = "back" }, { at = -3.75, pose = "peek" }, { at = -3.55, pose = "coil" },
		{ at = -3.22, pose = "breach", ease = "rise" }, { at = -3.0, pose = "hang" }, { at = -2.76, pose = "land", ease = "fall" }, { at = -2.4, pose = "stand", ease = "back" }, { at = -2.12, pose = "stand" },
		{ at = -1.86, pose = "notice", ease = "rise" }, { at = -1.72, pose = "notice" }, { at = -1.46, pose = "rear" }, { at = -1.22, pose = "hold", ease = "rise" },
		{ at = -1.05, pose = "leap", ease = "soft" }, { at = -0.92, pose = "plunge", ease = "line" }, { at = -0.8, pose = "kick", ease = "rise" }, { at = -0.6, pose = "kick" }, { at = -0.5, pose = "gulp", ease = "fall" },
		{ at = -0.47, pose = "under" }, { at = -0.2, pose = "lowR" }, { at = -0.05, pose = "lowR" }, { at = 0.05, pose = "upR", ease = "rise" }, { at = 0.17, pose = "curlR" }, { at = 0.33, pose = "lowR", ease = "fall" },
		{ at = 0.35, pose = "lowL" }, { at = 0.37, pose = "lowL" }, { at = 0.47, pose = "upL", ease = "rise" }, { at = 0.59, pose = "curlL" }, { at = 0.74, pose = "lowL", ease = "fall" },
		{ at = 0.76, pose = "lowC" }, { at = 0.79, pose = "lowC" }, { at = 0.9, pose = "pop", ease = "rise" }, { at = 0.97, pose = "look" }, { at = 1.12, pose = "under", ease = "fall" },
	},
	miss = {
		{ at = 0.02, pose = "gone", ease = "line" }, { at = 0.14, pose = "gone" }, { at = 0.4, pose = "out", ease = "rise" }, { at = 0.68, pose = "puzzled", ease = "back" }, { at = 1.35, pose = "puzzled" },
		{ at = 1.6, pose = "huff", ease = "back" }, { at = 2.0, pose = "huff" }, { at = 2.4, pose = "sink" }, { at = 2.8, pose = "gone", ease = "fall" },
	},
	hit = {
		{ at = 0.02, pose = "gone", ease = "line" }, { at = 0.14, pose = "gone" }, { at = 0.4, pose = "out", ease = "rise" }, { at = 0.66, pose = "laugh", ease = "back" }, { at = 2.1, pose = "laugh" },
		{ at = 2.5, pose = "sink" }, { at = 2.9, pose = "gone", ease = "fall" },
	},
	pass = { { at = 0.5, pose = "notice" }, { at = 1.4, pose = "stand" }, { at = 2.6, pose = "stand" }, { at = 3.2, pose = "sink" }, { at = 3.8, pose = "gone", ease = "fall" } },
	soft = {
		Hat = { 12, 0.2, 0.05 }, EarL = { 17, 0.25, 0.04 }, EarR = { 17, 0.25, 0.04 }, CheekL = { 15, 0.25, 0.03 }, CheekR = { 15, 0.25, 0.03 }, Nose = { 22, 0.2, 0.04 }, BellyC = { 13, 0.25, 0.02 }, Tail = { 14, 0.25, 0.05 },
		BrowL = { 22, 0.3, 0.02 }, BrowR = { 22, 0.3, 0.02 }, Jaw = { 24, 0.35, 0.02 }, ClawL = { 24, 0.35, 0.01 }, ClawR = { 24, 0.35, 0.01 },
	},
	feet = { { "ArmL1", "ArmL2", "ArmL3" }, { "ArmR1", "ArmR2", "ArmR3" } },
	gaze = { neck = "Neck", head = "Head", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 9 },
	build = function(g: G)
		Giants.cloud(g, "burst", Vector3.new(34, 4, 34), { tex = "smoke", colors = SOIL, size = 14, rate = 70, life = 0.8, speed = 24, up = -26, spin = 60, alpha = 0.12, grow = 1.3 })
		Giants.cloud(g, "clods", Vector3.new(16, 4, 16), { tex = "shard", colors = { "8A5238", "6E3A2C" }, size = 2.8, rate = 120, life = 0.9, speed = 46, up = -70, spin = 200 })
		Giants.cloud(g, "leaves", Vector3.new(30, 10, 30), { tex = "leaf", colors = { "8FD43C", "4A9A3C" }, size = 2.4, rate = 40, life = 1.4, speed = 24, up = -26, spin = 160 })
		Giants.cloud(g, "trail", Vector3.new(9, 2, 9), { tex = "smoke", colors = SOIL, size = 7, rate = 70, life = 0.7, speed = 11, up = -6, spin = 60, alpha = 0.2, grow = 1.4 })
		Giants.cloud(g, "hit", Vector3.new(14, 3, 22), { tex = "smoke", colors = SOIL, size = 9, rate = 60, life = 0.8, speed = 14, up = -10, spin = 60, alpha = 0.15, grow = 1.5 })
		Giants.cloud(g, "pop", Vector3.new(15, 3, 15), { tex = "smoke", colors = SOIL, size = 9, rate = 120, life = 0.7, speed = 24, up = -20, spin = 60, alpha = 0.12, grow = 1.4 })
	end,
	gone = function(g: G)
		local far = g.data.far
		return if far then g.ride.d > far + 40 or g.since > 5 else g.ride.d > g.spot.d + 900
	end,
	frame = function(g: G, dt: number)
		local t, data = g.t, g.data
		local k = g.rig.scale
		local clock = (data.clock or 0) + dt
		data.clock = clock
		local base = g.spot.d + g.look.d
		local now0 = data.stage or 0
		if g.live and not data.spots then
			local spots = {}
			for i, blow in g.live.blows do
				spots[i] = { x = math.clamp(blow.x, -17, 17), home = math.clamp(blow.x, -17, 17), d = (blow.a + blow.b) / 2 }
			end
			data.spots = spots
		end
		-- Бугор уползает из-под саней вместе с медведем: лапа и голова всегда выходят из середины ямы, а сани цепляет край и земля.
		if data.spots and g.track == "main" then
			for i, spot in data.spots do
				local late = t - (i - 1) * 0.42
				if late > -0.5 and late < 0.9 then
					local close = g.ride.d + 45 > spot.d - 14 and g.ride.d - 8 < spot.d + 14
					local want = if close or late < 0 then beside(g, spot.home, i) else spot.x
					spot.x += (want - spot.x) * (1 - math.exp(-dt * (if late < 0 then 12 else 7)))
				end
			end
			if now0 > 0 and now0 < 4 then
				data.x = data.spots[now0].x
				data.kick = if data.x > g.ride.x then -1 else 1
			end
		end
		-- Место: переходит под землёй, снаружи этого не видно.
		local now = stage(g)
		if now ~= data.stage then
			data.stage = now
			g.was, g.speed = Vector3.zero, Vector3.zero
			if now == 4 then
				-- Впереди саней: чем быстрее едут, тем раньше проедут мимо.
				data.far = g.ride.d + g.ride.v * math.clamp(1.75 - (g.ride.v - 100) * 0.002, 1.05, 1.75) + 14
				TrackView.sweep(data.far - 34, data.far + 34, 62, 34, Vector3.new(-20, 0, 0))
			elseif now > 0 then
				data.x = data.spots[now].x
			end
		end
		if now == 4 then
			add(g, "Root", 0, 24, 0, 60 - HOME, 0, data.far - base)
		elseif now > 0 then
			-- Лапа торчит ровно из середины ямы: тело под землёй сдвинуто так, чтобы над ней было плечо с локтем.
			local cx, cd = 0, 0
			local side = if now == 1 then "ArmR" elseif now == 2 then "ArmL" else nil
			if side then
				local index, nodes = g.rig.index, g.rig.nodes
				local at = Path.frame(data.spots[now].d):PointToObjectSpace(nodes[index[side .. "1"]].world.Position:Lerp(nodes[index[side .. "2"]].world.Position, 0.7))
				if data.lean == now then
					cx, cd = data.cx + data.x - at.X, data.cd + at.Z
				end
				data.lean, data.cx, data.cd = now, cx, cd
			end
			add(g, "Root", 0, FACE, 0, data.x - HOME + cx, 0, data.spots[now].d - base + cd)
		end

		-- Дышит всегда.
		local breath = math.sin(clock * 2.4)
		add(g, "BellyC", 0, 0, 0, 0, 0.04 * breath, -0.1 * breath)
		add(g, "Chest", 0.8 * breath)
		add(g, "Head", -0.7 * math.sin(clock * 2.4 - 0.7))
		if g.track == "main" then
			-- Пень ворочается, глаза из-под него смотрят влево и вправо.
			local stir = math.clamp((t + 4.8) / 0.2, 0, 1) * math.clamp((-4.4 - t) / 0.2, 0, 1)
			add(g, "Hat", 0, 0, math.sin(clock * 34) * 7 * stir)
			local spy = math.clamp((t + 4.15) / 0.1, 0, 1) * math.clamp((-3.7 - t) / 0.1, 0, 1)
			if spy > 0 then
				local a = math.sin((t + 4.15) * 13)
				add(g, "Head", 0, a * 24 * spy, a * 4 * spy)
				add(g, "EyeL", 0, a * 16 * spy)
				add(g, "EyeR", 0, a * 16 * spy)
			end
			-- Отряхивается: волна идёт от плеч к носу, пень догоняет.
			local wag = math.clamp((t + 2.62) / 0.12, 0, 1) * math.clamp((-1.95 - t) / 0.25, 0, 1)
			if wag > 0 then
				local a, b = math.sin((t + 2.62) * 25), math.sin((t + 2.62) * 25 - 0.9)
				add(g, "Chest", 0, a * 6 * wag, a * 5 * wag)
				add(g, "Neck", 0, a * 12 * wag, a * 9 * wag)
				add(g, "Head", 0, b * 20 * wag, b * 14 * wag)
				add(g, "LidL", -50 * wag)
				add(g, "LidR", -50 * wag)
			end
			-- Нюхает: нос-звезда дёргается, голова ведёт следом.
			local sniff = math.clamp((t + 1.9) / 0.1, 0, 1) * math.clamp((-1.3 - t) / 0.15, 0, 1)
			if sniff > 0 then
				local a = math.max(0, math.sin((t + 1.9) * 31))
				add(g, "Nose", -8 * a * sniff, 0, 0, 0, 0.14 * a * sniff, -0.16 * a * sniff)
				add(g, "Head", 5 * a * sniff)
			end
			-- Задние лапы болтаются над норой.
			local kick = math.clamp((t + 0.92) / 0.06, 0, 1) * math.clamp((-0.5 - t) / 0.06, 0, 1)
			if kick > 0 then
				local a = math.sin((t + 0.92) * 40)
				add(g, "LegL1", 34 * a * kick)
				add(g, "LegR1", -34 * a * kick)
				add(g, "LegL2", -30 * math.max(0, a) * kick)
				add(g, "LegR2", -30 * math.max(0, -a) * kick)
				add(g, "Body", 0, 5 * a * kick)
			end
			if t > -1.44 and t < -1.18 then
				add(g, "Head", math.sin(clock * 60) * 1.1)
			end
		elseif g.track == "hit" and g.since > 0.6 and g.since < 2.3 then
			local a = math.sin(g.since * 21)
			add(g, "Chest", 4 * a)
			add(g, "Head", 5 * a)
			add(g, "Jaw", 9 * a)
			add(g, "BellyC", 0, 0, 0, 0, 0.16 * a)
			add(g, "ArmR1", 24 * math.max(0, a)) -- хлопает по земле
		elseif g.track == "miss" and g.since > 0.65 and g.since < 1.4 then
			local a = math.sin(g.since * 26)
			add(g, "ArmR2", 7 * a)
			add(g, "ArmR3", 12 * a)
			add(g, "Hat", 0, 0, -4 * a)
		elseif g.track == "miss" and g.since > 1.55 and g.since < 2.1 then
			add(g, "ArmR1", 14 * math.sin((g.since - 1.55) * 17))
		end

		-- Бугор у норы: вздувается от рывка, оседает; когда медведь вынырнул впереди, бугор уже там.
		local rise = math.clamp((t + 3.5) / 0.2, 0, 1)
		local high = if now == 4 then -7 + 7.4 * math.clamp((g.since - 0.12) / 0.16, 0, 1) - 6 * math.clamp((g.since - 2.4) / 0.6, 0, 1) else 1.6 * rise - 1 * math.clamp((t + 3.2) / 0.3, 0, 1)
		g.fixed.Mound = if now == 4 then Path.frame(data.far, 60, -2.4 + high) else g.home * CFrame.new(0, high, 0)

		-- Бегущий ход: от норы к первому бугру и дальше от бугра к бугру.
		local hump: CFrame? = nil
		if data.spots and g.track == "main" then
			for i, run in RUNS do
				if t > run[1] and t < run[2] + 0.05 then
					local u = math.clamp((t - run[1]) / (run[2] - run[1]), 0, 1)
					u = u * u * (3 - 2 * u)
					local a = if i == 1 then { x = HOME - 14, d = base } else data.spots[i - 1]
					local b = data.spots[i]
					local x, d = a.x + (b.x - a.x) * u, a.d + (b.d - a.d) * u
					-- К дороге ход несётся высоким валом, под дорогой между буграми он вдвое ниже: там едут сани.
					local deep = (if i == 1 then 0 else -3) - 5 * Giants.step(math.abs(x), 40, 26) - 12 * math.clamp((t - run[2]) / 0.05, 0, 1)
					local up = -12 * (1 - math.clamp((t - run[1]) / 0.07, 0, 1)) + deep
					if i == 1 then
						Giants.shake(d, x, 34, 0.7) -- кусты и бортик вздрагивают, когда он проходит мимо
					end
					local at = Path.frame(d, x, math.min(0.4, Giants.floor(x)) + up).Position
					local ahead = Path.frame(d + (b.d - a.d) * 0.05 + 0.01, x + (b.x - a.x) * 0.05, 0).Position
					local wave = math.sin(clock * 38)
					hump = CFrame.lookAt(at, Vector3.new(ahead.X, at.Y, ahead.Z)) * CFrame.new(0, wave * 0.7, 0) * CFrame.Angles(wave * 0.05, 0, math.sin(clock * 29) * 0.08)
					puff(g, "trail", CFrame.new(at), 0.1)
					puff(g, "clods", CFrame.new(at + Vector3.new(0, 7, 0)), 0.06)
				end
			end
		end
		g.fixed.Hump = hump or CFrame.new(g.home.Position - Vector3.new(0, 60, 0))

		-- Три бугра: пучатся с предупреждения, в миг удара бугра больше нет, на его месте вал земли вокруг ямы. Потом оседает.
		for i, letter in { "A", "B", "C" } do
			local spot = if data.spots then data.spots[i] else nil
			local mound, rim = CFrame.new(g.home.Position - Vector3.new(0, 60, 0)), CFrame.new(g.home.Position - Vector3.new(0, 60, 0))
			if spot and g.track ~= "pass" then
				local late = t - (i - 1) * 0.42
				if late < 0.05 then
					local grow = math.clamp((late + 1.6) / 1.3, 0, 1)
					local near = math.clamp((late + 0.2) / 0.17, 0, 1) -- медведь подошёл
					local jolt = math.sin(clock * 41 + i * 2) * (0.25 + 0.5 * grow)
					local up = -7.4 + 4.2 * grow * grow + 2.8 * near * near - 9 * math.clamp(late / 0.05, 0, 1)
					mound = Path.frame(spot.d, spot.x, up + jolt * 0.4) * CFrame.Angles(0, 0, math.rad(jolt * 1.5))
				end
				if late > -0.02 and late < 3 then
					local u = math.clamp((late + 0.02) / 0.12, 0, 1)
					local pop = 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2
					rim = Path.frame(spot.d, spot.x, -8 + 8 * pop - 0.7 * math.clamp((late - 0.3) / 0.6, 0, 1))
				end
			end
			g.fixed["Mound" .. letter], g.fixed["Rim" .. letter] = mound, rim
		end
		-- Выныривает впереди: звук и земля один раз.
		if now == 4 and g.since > 0.14 and not data.up then
			data.up = true
			puff(g, "burst", Path.frame(data.far, 60, 0), 0.2)
			puff(g, "clods", Path.frame(data.far, 60, 3), 0.15)
			Sound.play("smash", 0.6, 0.7)
		elseif now == 4 and g.since > 0.62 and not data.said then
			data.said = true
			Sound.play("roar", if g.track == "hit" then 1.35 else 1.7, 0.45)
		end
	end,
	-- Голова выскакивает рядом с санями: камера обходит её с другой стороны.
	camera = function(g: G, pos: any, look: any)
		local tall = math.clamp((g.t + 1.8) / 0.4, 0, 1) * math.clamp((-0.7 - g.t) / 0.4, 0, 1)
		look.y += 6 * tall * tall * (3 - 2 * tall) -- на дыбах он выше: морда остаётся под полосой погони
		local x = g.data.x
		if x and g.track == "main" then
			local k = math.clamp((g.t + 0.1) / 0.3, 0, 1) * math.clamp((1.24 - g.t) / 0.2, 0, 1)
			local away = if x > g.ride.x then -1 else 1
			g.data.cam = (g.data.cam or 0) + (away * k * 7 - (g.data.cam or 0)) * 0.12
			pos.x += g.data.cam
		end
	end,
	cues = {
		{ at = -4.7, act = function()
			Sound.play("step", 0.6, 1)
		end },
		{ at = -4.35, act = function(g: G)
			puff(g, "leaves", g.home * CFrame.new(0, 10, 0), 0.25)
			Sound.play("step", 0.8, 1)
		end },
		{ at = -3.42, act = function(g: G)
			puff(g, "burst", g.home * CFrame.new(0, 3, -4), 0.35)
			puff(g, "clods", g.home * CFrame.new(0, 6, -4), 0.3)
			Fx.smash(g.home * CFrame.new(0, 6, -14), Vector3.zero)
			Sound.play("smash", 0.6, 1.2)
			Fx.shake(1.2)
		end },
		{ at = -3.2, act = function()
			Sound.play("roar", 0.85, 0.8)
		end },
		{ at = -2.76, act = function(g: G)
			puff(g, "burst", g.home * CFrame.new(0, 1, -22), 0.15)
			Sound.play("land", 0.55, 1.4)
			Fx.shake(1.5)
		end },
		{ at = -2.4, act = function(g: G)
			puff(g, "clods", g.root * CFrame.new(0, 38, -10), 0.35)
			puff(g, "leaves", g.root * CFrame.new(0, 40, -10), 0.4)
		end },
		{ at = -1.8, act = function()
			Sound.play("near", 0.6, 0.8)
		end },
		{ at = -1.36, act = function()
			Sound.play("roar", 1.15, 0.5)
		end },
		{ at = -0.9, act = function(g: G)
			puff(g, "burst", g.home * CFrame.new(0, 2, 0), 0.3)
			puff(g, "clods", g.home * CFrame.new(0, 4, 0), 0.3)
			Sound.play("land", 0.5, 1.2)
			Fx.shake(1.5)
		end },
		{ at = -0.42, act = function(g: G)
			-- Ход проходит под бортиком: вал падает.
			TrackView.sweep(g.spot.d - 4, g.spot.d + 34, 34, 8, Vector3.new(-20, 0, 0))
			Sound.play("step", 0.45, 1.6)
		end },
		{ at = -0.2, act = function()
			Sound.play("step", 0.5, 1.6)
		end },
	},
}

-- Три взрыва по часам Sim: земля столбом, тряска тем сильнее, чем ближе.
for i = 1, 3 do
	table.insert(look.cues, { at = (i - 1) * 0.42 - 0.01, act = function(g: G)
		local spot = g.data.spots and g.data.spots[i]
		if not spot then
			return
		end
		local at = Path.frame(spot.d, spot.x, 1)
		puff(g, "pop", at, 0.16)
		puff(g, "clods", at, 0.14)
		Fx.smash(at * CFrame.new(0, 2, 0), Vector3.zero)
		Sound.play("crash", 0.62 + i * 0.09, 1.1)
		Sound.play("land", 0.45 + i * 0.05, 1.3)
		Fx.shake(if i == 3 then 4.5 else 3)
	end })
end
return look
