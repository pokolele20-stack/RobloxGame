--!strict
-- Краб-сумоист, второй удар: шлагбаум. Боком подбегает к самому краю, растирает клешни, разминает плечо, заносит клешню за спину
-- и проводит ею низко над дорогой. От замаха из запястья лезут кристаллы и выносят клешню к дальнему краю: рука закрывает всю дорогу, под ней проезжают пригнувшись.
-- Увернулись: клешня закручивает его самого, он волчком обгоняет сани и садится. Попал: запрыгивает вперёд, бьёт клешнями и кланяется.
local Breeze = require(script.Parent.Parent.Breeze)
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local one = require(script.Parent:WaitForChild("crystal")) :: Giants.Look
local kin = one.kin

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local RAD, UP = math.pi / 180, Vector3.yAxis
local BIG: number = kin.big
local HOME, NEAR = 100, 85 -- где спит и откуда бьёт
local TURN = 22 -- к удару стоит грудью к саням: клешня уходит ровно вбок
local WIND, STOP = -0.56, -0.26 -- клешня пошла и встала. Дальше держит, пока сани с камерой его не миновали
local PLACE = 90 -- где садится впереди саней
local WRIST, GROW = Vector3.new(22, 17.2, 5), 24 -- где над дорогой запястье (вбок, вверх, вперёд от места удара) и насколько кристаллы выносят клешню

local STAND: Giants.Pose, SQUAT: Giants.Pose = kin.poses.stand, kin.poses.squat
local function root(a: number, b: number, c: number, x: number, y: number): { number }
	return { a, b, c, x * BIG, y * BIG }
end
local poses: { [string]: Giants.Pose } = table.clone(kin.poses)
-- Клешни сошлись перед грудью: трёт одну о другую.
poses.rub = over(SQUAT, {
	Root = root(-4, TURN, 0, 0, -5.5), ArmL1 = { -26, -34, 0 }, ArmL2 = { -24, 0, -30 }, ClawL = { -8, 0, -26 }, PinchL = { 0, 0, -6 }, LidL = { -44 }, Jaw = { -12 }, BrowL = { 0, 0, 18, 0, -0.16 }, StalkL = { -14, 0, 4 },
})
-- Разминает плечо: ближняя к дороге рука локтем вверх, косится на неё.
poses.roll = over(SQUAT, {
	Root = root(2, TURN - 6, 6, 3, -3), ArmL1 = { -6, 4, 0 }, ArmL2 = { -20, 0, -10 }, ArmR1 = { 10, 0, -30 }, ArmR2 = { -30, 0, 34 }, ClawR = { -10, 0, 20 }, LidL = { -30 }, StalkL = { -6, 0, -14 }, StalkR = { -6, 0, -18 }, Jaw = { -6 },
})
-- Занёс за спину: тело закручено прочь от дороги, вес на дальних ногах, вторая клешня целится вперёд.
poses.cock = over(SQUAT, {
	Root = root(3, TURN - 30, 8, 0.5, -4), Gaze = { 0.9 }, ArmL1 = { -14, -16, 4 }, ArmL2 = { -46, 0, 0 }, ClawL = { -26, 0, 0 }, PinchL = { 0, 0, 10 }, PinchR = { 0, 0, -34 }, LidL = { -26 }, BrowL = { 0, 0, 22, 0, -0.2 }, Jaw = { -8 }, StalkL = { -10, 0, 6, 0, 0.2 }, MustL = { 0, 0, -12 },
})
poses.coil = over(poses.cock, { Root = root(5, TURN - 38, 10, 1, -6), LidL = { -40 }, Jaw = { 4 }, MustL = { 0, 0, -20 } })
-- Шлагбаум: тянется всем телом, дальняя клешня держит равновесие.
poses.bar = over(SQUAT, {
	Root = root(-2, TURN + 8, -15, -9, -9), LegAR1 = { 0, 0, 75 }, Gaze = { 1 }, ArmL1 = { 14, 10, 40 }, ArmL2 = { 10, 0, 34 }, ClawL = { 0, 0, 18 }, PinchL = { 0, 0, 30 }, PinchR = { 0, 0, -30 }, LidL = { -8 }, BrowL = { 0, 0, 16, 0, -0.1 }, Jaw = { 4 }, StalkL = { -14, 0, 6, 0, 0.5 }, MustL = { 0, 0, -16 },
})
-- Сани прошли под клешнёй: глаза на лоб.
poses.gape = over(poses.bar, { Root = root(-6, TURN + 14, -17, -10, -9), LidL = { 10 }, BrowL = { 0, 0, -18, 0, 0.15 }, Jaw = { -34 }, StalkL = { -20, 0, 6, 0, 1 } })
poses.gotcha = over(poses.bar, { Root = root(2, TURN + 4, -12, -8.5, -7), LidL = { -66 }, BrowL = { 0, 0, -14, 0, 0.25 }, Jaw = { -30 }, StalkL = { 0, 0, 12, 0, 0.3 } })
-- Волчок: на пузе, клешни разнесло, глаза зажмурены.
poses.spin = over(STAND, {
	Root = root(0, 0, 0, 0, -14.5), Gaze = { 0 }, ArmL1 = { 8, 22, 26 }, ArmL2 = { -10, 0, 40 }, ClawL = { 0, 0, 16 }, PinchL = { 0, 0, 34 }, LidL = { -112 }, Jaw = { -30 }, StalkL = { 0, 0, 34 }, MustL = { 0, 0, 24 }, BrowL = { 0, 0, 20, 0, -0.2 },
})
-- Сел: лапы вперёд, клешни повисли, глаза ходят кругами.
poses.sit = over(STAND, {
	Root = root(12, 0, 0, 0, -17.5), Gaze = { 0 }, ArmL1 = { -16, 20, 14 }, ArmL2 = { -58, 0, 10 }, ClawL = { -32, 0, 6 }, PinchL = { 0, 0, 34 }, LidL = { -52 }, Jaw = { -28 }, StalkL = { 0, 0, 6, 0, 0.5 }, BrowL = { 0, 0, -20, 0, 0.1 }, MustL = { 0, 0, 14 },
})
-- Очухался и нашёл глазами сани.
poses.blink = over(poses.sit, { Root = root(4, 0, 0, 0, -17), ArmL1 = { -4, 20, 14 }, Gaze = { 1 }, LidL = { 8 }, StalkL = { -14, 0, 4, 0, 0.7 }, Jaw = { -16 } })
poses.fly = over(STAND, { Root = root(12, 0, 0, 0, 0), ArmL1 = { 20, 20, 30 }, ArmL2 = { 10, 0, 24 }, PinchL = { 0, 0, 34 }, LidL = { -10 }, Jaw = { -30 }, MustL = { 0, 0, -18 } })
poses.land = over(SQUAT, { Root = root(-8, 0, 0, 0, -10), ArmL1 = { -20, 14, 14 }, ArmL2 = { -40, 0, 10 }, LidL = { -112 }, StalkL = { -20, 0, 4, 0, -0.6 }, Jaw = { 4 } })
poses.wide = over(STAND, { Root = root(4, 0, 0, 0, 1), ArmL1 = { 8, 34, 44 }, ArmL2 = { 4, 0, 40 }, ClawL = { 0, 0, 10 }, PinchL = { 0, 0, -10 }, Jaw = { -26 }, LidL = { -30 }, BrowL = { 0, 0, -10, 0, 0.2 } })
poses.clash = over(STAND, { Root = root(-3, 0, 0, 0, -2), ArmL1 = { 0, -36, 0 }, ArmL2 = { -10, 0, -40 }, ClawL = { 0, 0, -6 }, PinchL = { 0, 0, -10 }, Jaw = { -8 }, LidL = { -90 }, BrowL = { 0, 0, 10 } })
poses.bow = over(kin.poses.bow, { Gaze = { 0 } })

-- ---------- клешня ----------
-- Кость на своём месте по позе этого кадра: root ещё не посчитан, поэтому считаем сами.
local function stand(g: G): CFrame
	local i, o = g.slot.Root, g.now
	return Path.frame(g.at + o[i + 6], (g.data.placeX or g.look.x) + o[i + 4], o[i + 5]) * CFrame.Angles(0, ((g.data.placeYaw or 90 + g.look.yaw) + o[i + 2]) * RAD, 0) * CFrame.Angles(o[i + 1] * RAD, 0, o[i + 3] * RAD)
end
local function bone(g: G, base: CFrame, name: string): CFrame
	local i, o, k = g.slot[name], g.now, g.rig.scale
	return base * g.rig.nodes[g.rig.index[name]].offset * CFrame.new(o[i + 4] * k, o[i + 5] * k, o[i + 6] * k) * CFrame.fromEulerAnglesYXZ(o[i + 1] * RAD, o[i + 2] * RAD, o[i + 3] * RAD)
end
local function turn(from: Vector3, to: Vector3): CFrame
	local a, b = from.Unit, to.Unit
	local axis = a:Cross(b)
	return if axis.Magnitude < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(a:Dot(b), -1, 1)))
end

-- Куда смотрит рука, пока клешня идёт из-за спины к дороге. u: доля пути. Оси дороги: вбок, вверх, вперёд.
local BACK, SIDE = Vector3.new(-0.12, 1, 0.55), Vector3.new(-0.6, 0.6, 1.2)
local function sweep(u: number, last: Vector3): Vector3
	return (BACK * (1 - u) ^ 2 + SIDE * (2 * u * (1 - u)) + last * u * u).Unit
end
local function going(t: number): number
	return math.clamp((t - WIND) / (STOP - WIND), 0, 1) ^ 1.7
end

local PARTS = { "WaveA", "WaveB", "WaveC", "WaveD", "WaveE" }
-- w: насколько рукой правит удар, а не поза.
local function reach(g: G, w: number, t: number)
	local data = g.data
	local road = Path.frame(g.spot.d)
	local function world(v: Vector3): Vector3
		return road.RightVector * v.X + UP * v.Y + road.LookVector * v.Z
	end
	local body = bone(g, stand(g), "Body")
	local a = bone(g, body, "ArmR1")
	local b = bone(g, a, "ArmR2")
	local c = bone(g, b, "ClawR")
	local s, elbow = a.Position, b.Position
	local l1, l2 = (elbow - s).Magnitude, (c.Position - elbow).Magnitude
	-- Встала с перелётом и дрожит, как линейка на краю стола.
	local x = math.max(0, t - STOP)
	local ring = math.exp(-6.5 * x) * math.sin(34 * x)
	local final = road * Vector3.new(WRIST.X, WRIST.Y + 0.8 * ring, -WRIST.Z)
	local to = road:VectorToObjectSpace(final - s)
	local last = Vector3.new(to.X, to.Y, -to.Z)
	-- Попал: кристаллы разлетелись о сани, клешню отбрасывает тем же путём назад.
	local back = if data.smash then 1 - (1 - math.clamp((t - data.smash :: number) / 0.34, 0, 1)) ^ 3 else 0
	local u = going(t) * (1 - back)
	local way = world(sweep(u, last.Unit))
	local wrist = c.Position:Lerp(s + way * ((l1 + l2) * (0.72 + 0.22 * step(t, -0.9, WIND)) * (1 - u) + math.min(last.Magnitude, (l1 + l2) * 0.995) * u), w)
	-- Локоть остаётся с той стороны, куда смотрел.
	local line = wrist - s
	local far = math.clamp(line.Magnitude, math.abs(l1 - l2) + 0.1, (l1 + l2) * 0.999)
	local dir = line.Unit
	local out = (elbow - s) - dir * (elbow - s):Dot(dir)
	out = if out.Magnitude > 0.01 then out.Unit else UP
	local along = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
	local mid = s + dir * along + out * math.sqrt(math.max(0, l1 * l1 - along * along))
	local ra = turn(elbow - s, mid - s) * a.Rotation
	local rb = ra * a.Rotation:Inverse() * b.Rotation
	local held = CFrame.new(mid) * rb
	rb = turn((held * (b:PointToObjectSpace(c.Position))) - mid, s + dir * far - mid) * rb
	-- Клешня запаздывает за рукой и доворачивается последней. Она лежит плашмя: шире вдоль дороги, чем вверх.
	local late = going(t - 0.035) * (1 - back)
	local aim = sweep(late, Vector3.new(-1, 0.02, 0))
	local point = CFrame.fromAxisAngle(UP, -0.2 * ring * step(late, 0.9, 1)):VectorToWorldSpace(world(aim))
	local wide = world(Vector3.new(0, 0.22, 1))
	local flat = point:Cross(wide).Unit
	local rc = c.Rotation:Lerp(CFrame.fromMatrix(Vector3.zero, flat:Cross(point).Unit, point, -flat), w)
	local grow = data.grow
	local base = s + dir * far + point * (GROW * grow)
	g.fixed.ArmR1, g.fixed.ArmR2, g.fixed.ClawR = CFrame.new(s) * ra, CFrame.new(mid) * rb, CFrame.new(base) * rc
	data.tip = base + point * (4.4 * g.rig.scale)
	-- Кристаллы сидят в клешне, вылезают следом за ней и держат её: две гряды спина к спине.
	local from = s + dir * far
	for i, name in PARTS do
		local at = CFrame.new(g.home.Position - UP * 80)
		if grow > 0.02 then
			local q = ({ 0.1, 0.5, 0.9, 0.3, 0.7 })[i]
			local shiver = math.sin(x * 46 - q * 9) * math.exp(-3.2 * x) * step(t, STOP - 0.02, STOP + 0.04)
			local spot = from:Lerp(base, q * math.min(grow, 1) + (1 - math.min(grow, 1)) * 1.1)
			local face = if i > 3 then -1 else 1
			local side = point * face
			at = CFrame.fromMatrix(spot - UP * 3.6 + UP * 1.5 * shiver, side, -flat) * CFrame.Angles(0.08 * shiver, 0, 0.05 * shiver)
		end
		g.fixed[name] = at
	end
end

-- ---------- ноги ----------
local WAKE = { { -3.55, -3.4 }, { -3.44, -3.29 } } -- те же шаги, что в первом ударе
local RUN = { { -2.3, -2.16, 0.4 }, { -2.18, -2.04, 0.65 }, { -2.06, -1.92, 1 }, { -1.94, -1.8, 1 } }
local SET = { 1, 2, 2, 1, 1, 2 }
local function hop(a: Vector3, b: Vector3, u: number, high: number): Vector3
	return a:Lerp(b, u * u * (3 - 2 * u)) + UP * (high * math.sin(u * math.pi))
end
local function legs(g: G, t: number)
	local road = Path.frame(g.spot.d + g.look.d)
	for i = 1, 6 do
		local at = kin.under(g, i, 0, 1.26)
		local w = WAKE[SET[i]]
		at = hop(at, kin.under(g, i, 0, 1), math.clamp((t - w[1]) / (w[2] - w[1]), 0, 1), 4 * BIG)
		for n, s in RUN do
			if (n - 1) % 2 + 1 == SET[i] then
				at = hop(at, kin.under(g, i, (NEAR - HOME) * s[3], 1.04, TURN * s[3]), math.clamp((t - s[1]) / (s[2] - s[1]), 0, 1), 5 * BIG)
			end
		end
		-- Замах: переступает от дороги. Удар: дальние ноги догоняют тело, одна остаётся в воздухе для равновесия.
		if i % 2 == 1 then
			local u = math.clamp((t - WIND - 0.06) / 0.24, 0, 1)
			local near = kin.under(g, i, -27, 1, TURN)
			if i == 3 then
				near += road.RightVector * 4 + UP * (26 + 3 * math.sin(t * 13))
			end
			at = hop(at, near, u, 9)
		end
		g.foot[i] = at
	end
end
-- Ноги вместе с телом: wide во сколько раз шире, lift выше земли, front сидит с лапами вперёд.
local function carry(g: G, body: CFrame, wide: number, lift: number, front: number)
	local _, yaw = body:ToEulerAnglesYXZ()
	local flat = CFrame.new(body.X, Path.frame(g.at).Y - 2.4, body.Z) * CFrame.Angles(0, yaw, 0)
	for i, name in { "AL", "AR", "BL", "BR", "CL", "CR" } do
		local home = g.rig.nodes[g.rig.index["Leg" .. name .. "3"]].home :: Vector3
		local k = g.rig.scale
		local seat = Vector3.new(home.X * (if i < 3 then 0.72 else 1.05), 0, if i < 3 then -6.6 * k else home.Z)
		g.foot[i] = flat * (Vector3.new(home.X * wide, 0, home.Z * wide):Lerp(seat, front) + UP * (home.Y + lift))
	end
end

-- ---------- после удара: впереди саней ----------
local LANDED = { hit = 0.76, miss = 1.04 } -- через сколько секунд он на новом месте
local function ahead(g: G)
	local u = g.since
	local data = g.data
	if not data.moved then
		data.moved = true
		data.start = g.ride.d - 34
		g.was, g.speed = Vector3.zero, Vector3.zero
		Giants.move(g, Giants.far(g, g.t + (if g.track == "hit" then 3.2 else 2.95) - 0.55 * step(g.pace, 95, 200)), PLACE, 180)
		Giants.crush(g, PLACE, 45, 45)
	end
	local done = if g.track == "hit" then LANDED.hit else LANDED.miss
	local v = math.clamp(u / done, 0, 1)
	local go = 1 - (1 - v) ^ 1.7 -- тормозит
	local back = (1 - go) * (data.start - g.at)
	if g.track == "hit" then
		-- Прыгает из-за спины саней по дуге.
		add(g, "Root", 24 * (v - 0.4) * (1 - step(u, done, done + 0.08)), 0, 0, 46 * (1 - v) ^ 2, 150 * v * (1 - v) + 30 * (1 - v), (1 - v) * (data.start - g.at))
	else
		-- Обороты замедляются, под конец его водит, как монету на столе.
		local w = math.clamp(u / 1.55, 0, 1)
		local angle = 360 * 5 * (1 - (1 - w) ^ 2.2)
		local wobble = 9 * step(w, 0.35, 0.8) * (1 - step(u, 1.5, 1.8))
		add(g, "Root", wobble * math.sin(angle * 1.4 * RAD), angle, wobble * math.cos(angle * 1.4 * RAD), 46 * (1 - go), 0.6 * wobble, back)
		if v < 1 or w < 0.9 then
			puff(g, "dust", Path.frame(g.at + back, PLACE + 46 * (1 - go), -1), 0.08)
		end
	end
	local body = stand(g)
	if g.track == "hit" then
		local air = 1 - step(v, 0.85, 1)
		carry(g, body, 1.12 - 0.3 * air, body.Y + 2.4 + 6 * air, 0)
		if v >= 1 then
			carry(g, CFrame.new(Path.frame(g.at, PLACE, 0).Position) * CFrame.Angles(0, math.pi, 0), 1.12, 0, 0)
		end
	else
		local sit = step(u, 1.14, 1.44)
		carry(g, body, 1.05, 12 * (1 - sit), sit)
	end
end

local function trail(g: G, t: number)
	-- Свист: две ленты тянутся за кончиком клешни.
	for i, r in g.data.wind do
		if t < WIND + 0.08 or t > STOP + 0.16 or not g.data.tip then
			Breeze.hide(r)
			continue
		end
		local s = bone(g, bone(g, stand(g), "Body"), "ArmR1").Position
		local road = Path.frame(g.spot.d)
		local function path(q: number): Vector3
			local at = t - 0.2 * (1 - q)
			local u = going(at)
			local v = sweep(u, Vector3.new(-1, -0.02, 0)) * ((26 + 44 * u) * (1 - 0.18 * i))
			return s + road.RightVector * v.X + UP * v.Y + road.LookVector * v.Z
		end
		Breeze.set(r, path, 0, 1, function(q)
			return 5 + 9 * q
		end, 0.7 * (1 - step(t, STOP, STOP + 0.16)))
	end
end

-- Звук и пыль ответа, секунды от его начала.
local function clash(g: G)
	puff(g, "chips", g.rig:node("PinchL"):Lerp(g.rig:node("PinchR"), 0.5), 0.1)
	Sound.play("crack", 0.9, 1.3)
	Fx.shake(0.8)
end
local AFTER: { [string]: { { any } } } = {
	hit = {
		{ LANDED.hit, function(g: G)
			puff(g, "stomp", Path.frame(g.at, PLACE, 0), 0.25)
			Giants.shake(g.at, 60, 90, 1)
			Sound.play("crash", 0.6, 1.3)
			Fx.shake(3)
		end },
		{ 1.2, clash },
		{ 1.5, clash },
		{ 1.9, function()
			Sound.voice("giant_crab", "win", nil, 0.8)
		end },
	},
	miss = {
		{ 0.1, function()
			Sound.play("ride", 0.7, 1)
		end },
		{ 1.36, function(g: G)
			puff(g, "dust", Path.frame(g.at, PLACE, 0), 0.3)
			Sound.play("land", 0.45, 1.5)
			Fx.shake(1.8)
		end },
		{ 1.7, function()
			Sound.play("level", 0.6, 0.5)
		end },
	},
}

local look: Giants.Look = {
	id = one.id, height = one.height, x = HOME, d = 5 + 15 + 3, yaw = one.yaw, reach = 0, sole = 1,
	turn = function(g: G)
		return if g.ride.d > g.at + 70 then 0 else 2.6
	end,
	poses = poses,
	main = {
		{ at = -2.52, pose = "notice", ease = "back" }, { at = -2.34, pose = "notice" }, { at = -2.2, pose = "run" }, { at = -1.88, pose = "run" }, { at = -1.72, pose = "rub", ease = "back" }, { at = -1.4, pose = "rub" }, { at = -1.26, pose = "roll" }, { at = -1.1, pose = "roll" },
		{ at = -0.84, pose = "cock", ease = "rise" }, { at = WIND, pose = "coil" }, { at = STOP, pose = "bar", ease = "fall" }, { at = -0.02, pose = "bar" }, { at = 0.14, pose = "gape", ease = "back" },
	},
	miss = { { at = 0, pose = "spin" }, { at = 1.1, pose = "spin" }, { at = 1.44, pose = "sit", ease = "back" }, { at = 2.05, pose = "sit" }, { at = 2.25, pose = "blink", ease = "back" }, { at = 3.4, pose = "blink" }, { at = 4, pose = "sleep" } },
	hit = {
		{ at = 0, pose = "fly" }, { at = 0.64, pose = "fly" }, { at = 0.84, pose = "land", ease = "fall" }, { at = 1.06, pose = "wide", ease = "back" }, { at = 1.2, pose = "clash", ease = "drop" }, { at = 1.36, pose = "wide", ease = "rise" }, { at = 1.5, pose = "clash", ease = "drop" },
		{ at = 1.66, pose = "wide" }, { at = 1.96, pose = "bow" }, { at = 2.5, pose = "bow" }, { at = 2.8, pose = "stand", ease = "back" }, { at = 4, pose = "sleep" },
	},
	pass = one.pass,
	soft = one.soft, feet = one.feet, gaze = one.gaze,
	build = function(g: G)
		(one.build :: any)(g)
		g.data.grow, g.data.next = 0, 1
		g.data.past = g.pace * 1.5 + 200 -- на большой скорости сани уезжают раньше, чем он соберётся вслед
		g.data.wind = {}
		for i = 1, 2 do
			g.data.wind[i] = Breeze.new(g.folder, 4, Color3.fromHex("8CFFF4"), Color3.new(1, 1, 1))
		end
	end,
	frame = function(g: G, dt: number)
		local t, data, u = g.t, g.data, g.since
		local clock = (data.clock or 0) + dt
		data.clock = clock
		table.clear(g.fixed)
		for _, name in PARTS do
			g.fixed[name] = CFrame.new(g.home.Position - UP * 80)
		end
		kin.alive(g, clock)
		local go = step(t, -2.3, -1.8)
		if g.track == "main" or g.track == "pass" then
			add(g, "Root", 0, 0, 0, (NEAR - HOME) * go, if t > -2.3 and t < -1.8 then 2 * math.abs(math.sin((t + 2.3) / 0.12 * math.pi)) else 0)
			legs(g, if g.track == "pass" then math.min(t, WIND) else t)
			local wake = step(t, -4.75, -4.65) * (1 - step(t, -4.5, -4.3))
			add(g, "Crys", 0, 0, math.sin(clock * 46) * 1.6 * wake)
		end
		if g.track == "main" then
			-- Клешни трутся навстречу друг другу.
			local rub = step(t, -1.74, -1.66) * (1 - step(t, -1.42, -1.34))
			local a = math.sin((t + 1.7) * 36) * rub
			add(g, "ArmL1", 7 * a, 0, 0)
			add(g, "ArmR1", -7 * a, 0, 0)
			add(g, "Root", 0, 0, 1.6 * a)
			-- Плечо описывает круг, корона звякает.
			local q = math.clamp((t + 1.36) / 0.3, 0, 1)
			local roll = math.sin(q * math.pi)
			add(g, "ArmR1", 30 * math.sin(q * 2 * math.pi) * roll, 0, 22 * math.cos(q * 2 * math.pi) * roll)
			-- Дрожит от натуги.
			local tense = step(t, -0.86, WIND) * (1 - going(t))
			add(g, "Root", 0, 0, math.sin(clock * 62) * 0.9 * tense)
			-- Встал: корона мотнулась, тело тянет дальше за клешнёй.
			local x = math.max(0, t - STOP)
			local ring = if x > 0 then math.exp(-5 * x) * math.sin(30 * x) else 0
			add(g, "Crys", 5 * ring, 0, 9 * ring)
			add(g, "Root", 0, 0, 2.5 * ring, -2 * ring)
			add(g, "PinchR", 0, 0, -10 * ring)
			local held = step(t, 0.1, 0.3)
			add(g, "Root", 0, 2 * math.sin(clock * 9) * held, 1.2 * math.sin(clock * 11) * held)
			local grow = math.clamp((going(t) - 0.4) / 0.6, 0, 1)
			data.grow = 1 + 2.7 * (grow - 1) ^ 3 + 1.7 * (grow - 1) ^ 2
			if g.hit and t > 0 and not data.smash then
				data.smash = t
				for i = -1, 1 do
					puff(g, "crest", Path.frame(g.ride.d + 6, g.ride.x + i * 9, 11), 0.3)
					puff(g, "chips", Path.frame(g.ride.d + 6, g.ride.x + i * 9, 11), 0.2)
				end
				Sound.play("crash", 1.2, 1.2)
			end
			if data.smash then
				data.grow = 0
			end
			reach(g, step(t, -1.12, -0.86), t)
			trail(g, t)
		elseif g.track == "hit" or g.track == "miss" then
			ahead(g)
			local list = AFTER[g.track]
			while list[data.next] and u >= list[data.next][1] do
				list[data.next][2](g)
				data.next += 1
			end
			if g.track == "miss" and u > 1.1 then
				-- Глаза ходят кругами вразнобой.
				local dizzy = step(u, 1.14, 1.44) * (1 - step(u, 2.05, 2.25))
				for i, name in { "StalkL", "StalkR" } do
					local a = u * 13 + i * 1.8
					add(g, name, 17 * math.sin(a) * dizzy, 0, 17 * math.cos(a) * dizzy)
				end
				add(g, "Crys", 0, 0, 5 * math.sin(u * 13) * dizzy)
			end
		end
	end,
	camera = one.camera,
	cues = {},
}

-- Пробуждение то же, что перед первым ударом: какой будет, заранее не видно.
local early = {}
for _, key in one.main do
	if key.at < -2.6 then
		table.insert(early, key)
	end
end
table.move(look.main, 1, #look.main, #early + 1, early)
look.main = early
for _, cue in one.cues do
	if cue.at < -2.3 then
		table.insert(look.cues, cue)
	end
end
for i = 0, 3 do
	table.insert(look.cues, { at = -2.16 + i * 0.12, act = function(g: G)
		puff(g, "dust", Path.frame(g.spot.d + g.look.d, HOME + (NEAR - HOME) * i / 3, -1.4), 0.1)
		Sound.play("step", 0.6 + (i % 2) * 0.1, 1.3)
		Fx.shake(0.5)
	end })
end
for _, cue in {
	{ at = -1.66, act = function()
		Sound.play("ride", 1.3, 0.6)
	end },
	{ at = -1.48, act = function()
		Sound.play("ride", 1.5, 0.6)
	end },
	{ at = -1.22, act = function()
		Sound.play("crack", 0.8, 0.8)
	end },
	{ at = -0.9, act = function()
		Sound.voice("giant_crab", "roar", nil, 0.8)
	end },
	{ at = -0.84, act = function(g: G)
		puff(g, "shine", CFrame.new(g.data.tip or g.home.Position), 0.3) -- кристаллы просятся наружу
	end },
	{ at = WIND + 0.04, act = function()
		Sound.play("jump", 0.45, 1.6)
	end },
	{ at = -0.38, act = function(g: G)
		Sound.play("level", 1.4, 0.7)
		Giants.shake(g.spot.d + 20, 50, 60, 1)
	end },
	{ at = STOP, act = function(g: G)
		-- Искры бегут от запястья к кончику.
		puff(g, "crest", Path.frame(g.spot.d + 5, -4, 20), 0.35)
		puff(g, "chips", Path.frame(g.spot.d + 5, 10, 16), 0.12)
		puff(g, "dust", Path.frame(g.at, 74, -1), 0.2)
		Sound.play("smash", 1.1, 1.1)
		Sound.play("crack", 0.7, 1.2)
		Fx.shake(3.2)
	end },
	{ at = 0.1, act = function(g: G)
		Sound.voice("giant_crab", if g.hit then "win" else "effort", nil, 0.7)
	end },
} do
	table.insert(look.cues, cue)
end
return look
