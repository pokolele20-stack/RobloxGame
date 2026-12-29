--!strict
-- Гусеница, второй удар: боулинг. Обгоняет сани клубком, как и в первый раз, но отскакивает от бортика и встаёт впереди посреди ряда. Выглядывает, прицеливается одним глазом, раскручивается на месте и катится навстречу.
-- По пути подпрыгивает на грибе. Потом догоняет сани по обочине. Попала: выбивает все кегли и подкидывает шляпку. Промах: кегли объехала мимо, разматывается, и голова кружится.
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
local one = require(script.Parent:WaitForChild("shroom")) :: any

type G = Giants.Giant
type Pose = Giants.Pose
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local coil, HUB, ROUND = one.kin.coil, one.kin.hub, one.kin.round
local RAD = math.pi / 180

-- ---------- счёт ----------
local START = -4.5 -- выкатилась рядом с санями, как в первый раз
local JUMP, DOWN = -2.35, -1.92 -- отскочила от бортика и упала в свой ряд
local GO, FULL = -1.3, -1.1 -- сорвалась с места и набрала ход
local BUMP, FALL = -0.74, -0.4 -- подпрыгнула на грибе
local TURN = 0.12 -- разминулись
local OPEN, FEET = 1.55, 1.97 -- догнала, раскрылась в воздухе и встала на хвост
local SIDE = 50 -- обочина, по которой она катится: у самой дороги, она меньше, чем в первый раз
local FACE = 165 -- так повёрнут клубок, когда она выглядывает: голова сверху, лицом к саням
local STEP = 1 / 60

local function arc(t: number, a: number, b: number, high: number): number
	local u = (t - a) / (b - a)
	return if u > 0 and u < 1 then 4 * high * u * (1 - u) else 0
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end
-- Середина опасного места, когда шар на полном ходу: ровно то, что считает Strike.
local function meet(g: G, t: number): number
	local blow = g.data.blow
	return (blow.a + blow.b) / 2 - t * blow.run
end
-- Где середина клубка в секунду t: по дороге, вбок и на сколько подпрыгнула.
local function lane(g: G, t: number): (number, number, number)
	local d: any = g.data
	local sled, x = g.spot.d + t * d.v, d.blow.x
	if t < DOWN then
		local w = math.clamp((t - START) / 1.1, 0, 1)
		local shy = 1 - math.clamp((t - START) / 0.5, 0, 1)
		return mix(sled - 62 + 172 * w * (2 - w), d.rest, step(t, -2.9, DOWN)), mix(SIDE + 26 * shy * shy, x, math.clamp((t - JUMP) / (DOWN - JUMP), 0, 1)), if t < JUMP then one.kin.hop(t) else arc(t, JUMP, DOWN, 17)
	elseif t < GO then
		return d.rest, x, arc(t, DOWN, DOWN + 0.18, 2.4)
	elseif t < FULL then
		local u, long = (t - GO) / (FULL - GO), FULL - GO
		local full = meet(g, FULL)
		return mix(d.rest, full, u * u * (3 - 2 * u)) - (u * u * u - u * u) * d.blow.run * long, x, 0
	end
	local at, up = meet(g, t), arc(t, BUMP, FALL, 6)
	if d.leap then
		up = arc(t, -0.24, 0.4, 20) -- налетела на упряжку, перелетает через сани и мимо камеры
		x += 34 * step(t, -0.02, 0.3)
	end
	if t < 0.2 or not d.stop then
		return at, x, up
	end
	-- За санями разворачивается и догоняет их по обочине.
	local w = math.clamp((t - 0.3) / 1.1, 0, 1)
	local come = mix(sled - 95 + 230 * w * (2 - w), d.stop, step(t, 0.7, OPEN))
	local wide = SIDE + (if g.hit then 0 else 25 * step(t, 0.75, 1.15) * (1 - step(t, 1.35, OPEN)))
	return mix(at, come, step(t, 0.2, 0.55)), mix(x, wide, step(t, 0.2, 0.6)), up + arc(t, 0.75, 1.1, 6)
end
-- На сколько клубок повёрнут: сколько прокатился, столько и повернулся. Перед броском буксует.
local function spins(g: G, from: number, to: number, zero: number, face: number): { number }
	local list, turn, R = {}, 0, ROUND * g.rig.scale
	local n0 = math.floor((zero - from) / STEP + 0.5)
	for n = 0, math.ceil((to - from) / STEP) do
		local t = from + n * STEP
		local a, b = lane(g, t), lane(g, t + STEP)
		list[n] = turn
		turn += (math.clamp((b - a) / STEP / R, -17, 17) - 15 * step(t, -1.5, GO) * (1 - step(t, -1.2, -0.9))) * STEP
	end
	local shift = face * RAD - list[n0]
	for n = 0, #list do
		list[n] += shift
	end
	return list
end
local function read(list: { number }, n: number): number
	n = math.clamp(n, 0, #list - 1)
	local a = math.floor(n)
	return mix(list[a], list[a + 1], n - a)
end
-- Ставит корень так, чтобы середина клубка была в этом месте дороги. yaw: 180 лицом к саням.
local function ball(g: G, at: number, x: number, y: number, turn: number, yaw: number, w: number)
	local i, o = g.slot.Root, g.now
	local p = CFrame.Angles(0, yaw * RAD, 0) * CFrame.Angles(turn, 0, 0) * (HUB * g.rig.scale)
	local want = { turn / RAD, yaw - (g.data.placeYaw or 90 + g.look.yaw), 0, x - p.X - (g.data.placeX or g.look.x), y - p.Y, at - g.at + p.Z }
	for n = 1, 6 do
		o[i + n] = mix(o[i + n], want[n], w)
	end
end

-- ---------- грибы ----------
local PINS = { { 0, 0 }, { 11, -6.5 }, { 11, 6.5 }, { 22, -13 }, { 22, 0 }, { 22, 13 } } -- кегли треугольником: дальше по дороге и вбок
local AWAY = CFrame.new(0, -400, 0)
local function pins(g: G, dt: number, at: number, x: number, speed: number)
	local t, d = g.t, g.data
	for i, pin in d.pins do
		if not d.stop or t < 0.45 then
			continue
		end
		local place, wide = d.stop - 84 + PINS[i][1], SIDE + PINS[i][2]
		if not pin.fly and g.hit and at > place - 9 then
			pin.fly, pin.p = Vector3.new(({ 26, 6, 44, 2, 34, 62 })[i], ({ 84, 62, 58, 50, 72, 48 })[i], math.min(speed, 130) * ({ 0.3, 0.1, 0.34, -0.1, 0.12, 0.2 })[i]), Vector3.new(wide, -2.4, place)
			pin.spin = 0
			d.struck = (d.struck or 0) + 1
			Sound.play("smash", 0.9 + 0.12 * d.struck, 0.8)
			puff(g, "spores", Path.frame(place, wide, 6), 0.12)
		end
		if pin.fly then
			pin.fly -= Vector3.new(0, 150 * dt, 0)
			pin.p += pin.fly * dt
			pin.spin += (4 + i) * dt * (if pin.lies then 0 else 1)
			if pin.p.Y < -1 and pin.fly.Y < 0 then
				pin.lies = pin.fly.Y > -34 -- второй раз уже не подскочит
				pin.fly = if pin.lies then Vector3.zero else pin.fly * Vector3.new(0.5, -0.4, 0.4)
				pin.p = Vector3.new(pin.p.X, -1, pin.p.Z)
			end
			pin.model:PivotTo(Path.frame(pin.p.Z, pin.p.X, pin.p.Y) * CFrame.new(0, 3, 0) * CFrame.Angles(-pin.spin, i, pin.spin * 0.4) * CFrame.new(0, -3, 0))
			continue
		end
		-- Вылезает из земли с отскоком. Шар пронёсся мимо: качается и остаётся стоять.
		pin.v += ((step(t, 0.45 + i * 0.03, 0.6 + i * 0.03) - pin.up) * 420 - pin.v * 13) * dt
		pin.up += pin.v * dt
		if not pin.shaken and at > place - 4 then
			pin.shaken = true
			pin.leanV = 5
		end
		pin.leanV += (-pin.lean * 190 - pin.leanV * 2.6) * dt
		pin.lean += pin.leanV * dt
		local glee = if g.track == "miss" then 2.4 * math.abs(math.sin(t * 8 + i * 0.9)) * step(t, FEET + 0.2, FEET + 0.5) else 0 -- устояли и пляшут
		pin.model:PivotTo(Path.frame(place, wide, -18 + 15.6 * pin.up + glee) * CFrame.Angles(pin.lean * 0.6, 0, pin.lean) * CFrame.Angles(0, i * 1.9, 0))
	end
	-- Гриб на дороге: шар продавил его и подскочил, гриб спрятался.
	local b = d.bump
	local here = meet(g, BUMP)
	local want = step(t, -1.6, -1.35) * (1 - step(t, -0.6, -0.42))
	if g.track == "pass" then
		want = 0
	elseif t > GO and t < BUMP + 0.04 then
		want = math.min(want, math.max(0.15, (math.abs(at - here) - 3) / 9))
	end
	b.v += ((want - b.up) * 700 - b.v * 26) * dt
	b.up += b.v * dt
	b.model:PivotTo(if b.up > 0.02 then Path.frame(here, d.blow.x, -6 + 6 * b.up) else AWAY)
end

local function frame(g: G, dt: number)
	local t, d: any = g.t, g.data
	local k, s = g.rig.scale, g.s
	local clock = (d.clock or 0) + dt
	d.clock = clock
	if not d.v then
		d.v = math.max(s.v, s.stats.cruise * 0.9)
		d.blow = Strike.new(g.spot, d.v).blows[1]
		d.rest = meet(g, FULL) + d.blow.run * (FULL - GO) * 0.55
		d.turns = spins(g, START, 0.5, -1.7, FACE)
	end
	if g.live and not d.sure then
		d.sure = true
		d.blow = g.live.blows[1]
	end
	local side = if s.x < d.blow.x then -1 else 1 -- с какой стороны от шара сани
	if t > -0.24 and d.leap == nil then
		d.leap = g.track ~= "pass" and math.abs(s.x - d.blow.x) < d.blow.r + Strike.WIDE
	end
	if t > TURN and not d.come and (g.track == "hit" or g.track == "miss") then
		d.come = true
		local far = Giants.far(g, 3.4)
		if far > g.spot.d + 100 then
			d.stop = far
			TrackView.clearing(far - 110, far + 40, SIDE + 14, 40)
			d.back = spins(g, 0.5, OPEN, OPEN, 0)
			Giants.move(g, far + 6, SIDE + 4, 152)
		end
	end
	-- Шар.
	local at, x, up = lane(g, t)
	local speed = math.abs(at - (d.at or at)) / math.max(dt, 1 / 240)
	d.at = at
	local rolls = if g.track == "pass" then 1 - step(g.since, 0, 0.5) else 1 - math.clamp((t - OPEN) / (FEET - OPEN), 0, 1)
	if rolls > 0 then
		local turn = if t < 0.5 or not d.back then read(d.turns, (t - START) / STEP) else read(d.back, (t - 0.5) / STEP)
		-- Упала в ряд и покачалась на месте.
		if t > DOWN and t < GO then
			local q = t - DOWN
			turn += 0.3 * math.sin(q * 17) * math.exp(-q * 7)
		end
		local sway = 7 * math.sin(t * 8.4) * step(t, GO, FULL) * (1 - step(t, 0.1, 0.4)) -- катится вперевалку и занимает весь ряд
		if d.back and not g.hit and t > 0.5 then
			sway = 20 * math.sin(t * 13) * step(t, 0.6, 0.9)
		end
		local shake = step(t, -1.5, GO) * (1 - step(t, GO, FULL)) -- буксует: дрожит
		local floor = Giants.floor(x)
		if t >= START then
			ball(g, at, x + 0.5 * shake * math.sin(t * 90), floor + ROUND * k + up + 0.5 * shake * math.abs(math.sin(t * 70)), turn, 180 + sway, if t < OPEN then rolls else rolls ^ 1.5)
			if t >= OPEN then
				g.now[g.slot.Root + 5] += arc(t, OPEN, FEET, 13)
			end
		else
			ball(g, at, x, -400, turn, 180, 1)
		end
		if t > START and t < OPEN and math.abs(x) > 32 and g.track ~= "pass" then
			for n, place in TrackView.sweep(at - 10, at + 10, x, 9, Vector3.new(40, 0, -90)) do
				if n <= 3 then
					Fx.puff(place)
				end
			end
		end
		if t > START and t < OPEN and up < 1 and (t < DOWN or t > -1.5) then
			puff(g, if t > -1.5 and t < GO + 0.05 then "burn" else "dust", Path.frame(at + (if t > -1.5 and t < 0.4 then 9 else -9), x, floor + 1) * CFrame.Angles(0.35, 0, 0), 0.08)
		end
	end
	-- Ветер от шара: ленты тянутся за ним по бокам, сани и хвосты качает.
	local near = step(t, FULL, FULL + 0.25) * (1 - step(t, 0.35, 0.6))
	for i, jet in d.jets do
		if near <= 0 or g.track == "pass" then
			Breeze.hide(jet)
			continue
		end
		local sign = if i % 2 == 0 then 1 else -1
		Breeze.set(jet, function(q: number): Vector3
			return Path.frame(at + 4 + 62 * q, x + sign * (9.5 - 2 * q), up + (if i > 2 then 17 else 6) + 2.4 * math.sin(q * 7 - clock * 19 + i * 2)).Position
		end, 0, near, function(q: number): number
			return 0.6 + 2.6 * (1 - q)
		end, 0.6 * near)
	end
	local blast = math.exp(-((t - 0.02) / 0.13) ^ 2)
	Alive.gale = if g.track == "pass" then 0 else side * 2 * blast
	local push = 0
	if g.track ~= "pass" and not d.leap and t > -0.7 and t < 0.12 then
		-- Мимо шара проходят не ближе 17 studs от его середины: упряжка шире саней.
		local sx = math.clamp(s.x, -24, 24)
		push = math.clamp(if side > 0 then math.max(sx, d.blow.x + 17.5) else math.min(sx, d.blow.x - 17.5), -24, 24) - sx
	end
	d.gust = d.gust or 0
	if t > -0.04 and not d.blown and g.track ~= "pass" then
		d.blown = true
		d.gust += (if d.leap then 14 else 34) * side
	end
	d.gust += ((push - (d.shove or 0)) * 170 - d.gust * 7) * dt
	d.shove = math.clamp((d.shove or 0) + d.gust * dt, -6, 6)
	pins(g, dt, if d.back then at else -math.huge, x, speed)
	-- Выглянула: смотрит на сани одним глазом и качается вместе с шаром.
	if t > -1.8 and t < -1.4 then
		add(g, "Head", 0, 7 * math.sin((t + 1.8) * 16), 6 * math.sin((t + 1.8) * 11))
	end
	-- Шляпка: пока катится, спрятана. Потом вылетает из клубка и садится на голову.
	local head = g.rig:node("Head") * CFrame.new(0, 2.96 * k, 1.05 * k)
	local again = 0.86 -- столько летит каждый следующий бросок
	local toss = (t - OPEN - 0.1) / 0.8
	if g.track ~= "main" and g.hit and toss >= 1 then
		toss = ((t - OPEN - 0.9) / again) % 1
		toss = math.max(0, (toss - 0.25) / 0.75)
		if toss == 0 then
			toss = 1
		end
		d.hat = nil
	end
	if (g.track == "main" or g.track == "pass" and g.since < 0.2) or toss <= 0 then
		g.fixed.Hat = AWAY
	elseif toss < 1 and g.track ~= "pass" then
		local from: Vector3 = d.hat or (if t < OPEN + 0.9 then (g.rig:node("Body") * CFrame.new(0, 2, 0)).Position else head.Position)
		d.hat = if t < OPEN + 0.9 then from else nil
		local p = from:Lerp(head.Position, toss) + Vector3.new(0, 4 * (if t < OPEN + 0.9 then 20 else 13) * toss * (1 - toss), 0)
		g.fixed.Hat = CFrame.new(p) * g.root.Rotation * CFrame.Angles(-(1 - toss) * 2 * math.pi * (if t < OPEN + 0.9 then 2 else 1), 0, 0)
	else
		g.fixed.Hat = nil :: any
		if g.track == "miss" then
			add(g, "Hat", 13, 0, 19 + 4 * math.sin(clock * 5), 0.35) -- съехала на глаз
		end
	end
	if t < OPEN + 0.2 or g.track == "main" then
		return
	end
	if g.track == "miss" then
		-- Голова кружится: тело ходит кругами, волна идёт к голове, зрачки врозь.
		local w = step(t, FEET, FEET + 0.35)
		for n, name in { "T2", "S1", "S2", "S3", "S4", "Head" } do
			local a = clock * 5.2 - n * 0.55
			add(g, name, 5.5 * math.sin(a) * w, 0, 6.5 * math.cos(a) * w)
		end
		add(g, "EyeL", 15 * math.sin(clock * 9) * w, 19 * math.cos(clock * 9) * w)
		add(g, "EyeR", 15 * math.sin(clock * 9 + 2.4) * w, -19 * math.cos(clock * 9 + 0.6) * w)
		if w > 0.5 then
			local a = clock * 6
			puff(g, "stars", head * CFrame.new(3.4 * k * math.cos(a), 1.5 * k, 3.4 * k * math.sin(a)), 0.06)
		end
	else
		-- Радуется: приседает и подкидывает шляпку, ножки хлопают.
		local q = ((t - OPEN - 0.9) / again) % 1
		local w = step(t, FEET, FEET + 0.3)
		local dip = math.sin(math.pi * math.clamp(q / 0.25, 0, 1)) * w
		for _, name in { "S1", "S2" } do
			add(g, name, -11 * dip)
		end
		add(g, "S4", 9 * dip)
		add(g, "Head", 16 * dip - 10 * math.sin(math.pi * math.clamp((q - 0.25) / 0.75, 0, 1)) * w)
		local clap = math.sin(clock * 24) * w
		for n, name in { "LegAL", "LegBL", "LegCL", "LegAR", "LegBR", "LegCR" } do
			add(g, name, 8 * clap, (if n > 3 then -1 else 1) * 22 * clap)
		end
	end
	for n, name in { "T3", "T2", "S1", "S2", "S3" } do
		add(g, name, 1.3 * math.sin(clock * 2.6 - n * 0.7))
	end
end

local p = one.poses
local ROOT = { 0, 0, 0, 0, -2.4 }
local BALL: Pose = coil(1, { Root = ROOT, LidL = { -112 }, HornL2 = { 0, 0, 60 } })
local DIZZY: Pose = over(p.stand, { Gaze = { 0 }, S1 = { -4 }, S3 = { 4 }, Head = { 2 }, Jaw = { -6 }, Lips = { 0, 0, 0, 0, 0, -0.9 }, CheekL = { 0, 0, 0, -0.5, 0.1 }, LidL = { 12 }, LidR = { -30 }, BrowL = { 0, 0, -16, 0, 0.35 }, BrowR = { 0, 0, -12, 0, 0.05 }, LegAL = { 0, 40, 0 }, LegBL = { 0, 46, 0 }, LegCL = { 0, 52, 0 }, HornL1 = { 20 } })
local JOY: Pose = over(p.stand, { S1 = { 3 }, S2 = { 4 }, Head = { 6 }, Jaw = { -32 }, LidL = { -40 }, BrowL = { 0, 0, -14, 0, 0.35 }, CheekL = { 0, 0, 0, -0.3, 0.3 }, LegAL = { -10, 50, 0 }, LegBL = { -20, 58, 0 }, LegCL = { -40, 66, 0 }, HornL1 = { -20 } })
local TO = OPEN - TURN
local look: Giants.Look = {
	id = "giant_caterpillar", height = 40, x = SIDE, d = 40, yaw = 90, reach = 0, turn = TURN,
	far = 2600, wake = 4.6,
	poses = {
		coil = BALL, open = p.open, land = p.land, up = p.up, stand = p.stand, notice = p.notice, joy = JOY, dizzy = DIZZY,
		-- Голова вынырнула из клубка: один глаз распахнут, второй прикрыт.
		peek = over(BALL, { S3 = { -40 }, S4 = { -8 }, Head = { 22 }, LidL = { 12 }, LidR = { -112 }, BrowL = { 0, 0, -8, 0, 0.35 }, BrowR = { 0, 0, 14, 0, -0.1 }, HornL1 = { -20 }, Gaze = { 0.2 } }),
		aim = over(BALL, { S3 = { -42 }, S4 = { -14 }, Head = { 16 }, LidL = { -34 }, LidR = { -112 }, BrowL = { 0, 0, 20, 0, -0.1 }, BrowR = { 0, 0, 20, 0, -0.1 }, HornL1 = { 24 }, CheekL = { 0, 0, 0, -0.25, 0.2 }, Gaze = { 0.2 } }),
	},
	main = {
		{ at = START, pose = "coil" }, { at = -1.86, pose = "coil" }, { at = -1.72, pose = "peek", ease = "back" }, { at = -1.64, pose = "peek" }, { at = -1.55, pose = "aim", ease = "back" }, { at = -1.5, pose = "aim" }, { at = -1.38, pose = "coil", ease = "rise" }, { at = 1, pose = "coil" },
	},
	hit = { { at = 0.05, pose = "coil" }, { at = TO, pose = "coil" }, { at = TO + 0.22, pose = "open", ease = "rise" }, { at = TO + 0.45, pose = "land", ease = "fall" }, { at = TO + 0.68, pose = "up", ease = "rise" }, { at = TO + 0.88, pose = "joy", ease = "back" }, { at = 6, pose = "joy" } },
	miss = { { at = 0.05, pose = "coil" }, { at = TO, pose = "coil" }, { at = TO + 0.22, pose = "open", ease = "rise" }, { at = TO + 0.45, pose = "land", ease = "fall" }, { at = TO + 0.75, pose = "dizzy", ease = "back" }, { at = 6, pose = "dizzy" } },
	pass = { { at = 0.25, pose = "open" }, { at = 0.5, pose = "land", ease = "fall" }, { at = 0.8, pose = "notice", ease = "back" }, { at = 1.9, pose = "notice" }, { at = 2.4, pose = "stand" }, { at = 6, pose = "stand" } },
	soft = one.soft, feet = {}, gaze = one.gaze,
	build = function(g: G)
		Giants.cloud(g, "dust", Vector3.new(12, 3, 10), { tex = "smoke", colors = { "BFF5E6", "5FA89E" }, size = 8, rate = 50, life = 0.6, speed = 12, up = 12, spin = 60, alpha = 0.35, grow = 1.5 })
		Giants.cloud(g, "burn", Vector3.new(9, 2, 3), { tex = "leaf", colors = { "FF62AB", "FFD23F", "BFF5E6" }, size = 4, rate = 110, life = 0.7, speed = 60, up = 26, jet = 24, spin = 260, grow = 0.9 })
		Giants.cloud(g, "spores", Vector3.new(14, 6, 14), { tex = "glow", colors = { "B8FFE6", "5CFFD0" }, size = 2.2, rate = 60, life = 0.9, speed = 22, up = 12, glow = 1 })
		Giants.cloud(g, "gust", Vector3.new(6, 9, 40), { tex = "leaf", colors = { "FFD23F", "FF62AB", "5CFFD0" }, size = 3.4, rate = 60, life = 0.6, speed = 26, spin = 260, grow = 0.9 })
		Giants.cloud(g, "stars", Vector3.new(1, 1, 1), { tex = "star", colors = { "FFE45C", "FFFFFF" }, size = 3, rate = 16, life = 0.45, speed = 2, spin = 120 })
		Giants.cloud(g, "hit", Vector3.new(16, 4, 20), { tex = "glow", colors = { "FFFFFF", "FF7FE6", "5CFFD0" }, size = 4, rate = 90, life = 0.7, speed = 26, up = 10, glow = 1 })
		local d: any = g.data
		d.jets, d.pins = {}, {}
		for i = 1, 4 do
			d.jets[i] = Breeze.new(g.folder, 6, Color3.fromHex("E9FFF8"), Color3.fromHex("8FF2DC"))
		end
		for i = 1, #PINS do
			d.pins[i] = { model = Rig.static("shroom_a", 15, AWAY, nil, g.folder), up = 0, v = 0, lean = 0, leanV = 0 }
		end
		d.bump = { model = Rig.static("shroom_s", 3.9, AWAY, nil, g.folder), up = 0, v = 0 }
	end,
	frame = frame,
	mark = function(g: G, live: Strike.Live)
		-- Закрашен весь путь шара до саней, а не только место под ним.
		local blow = live.blows[1]
		if g.data.at then
			local all = table.clone(blow)
			all.run = 0
			all.b = math.max(blow.b, g.data.at + 10)
			Giants.blow(g.zone, live, all)
		end
	end,
	cues = {
		one.cues[1], one.cues[2], { at = START + 1.02, act = function()
			Sound.play("land", 0.66, 1.1)
			Fx.shake(0.8)
		end }, one.cues[4],
		{ at = JUMP, act = function(g: G) -- отскочила от бортика
			Sound.play("boing", 0.7, 1)
			Alive.push(g.data.rest or g.at, SIDE, 80, 0.7)
		end },
		{ at = DOWN, act = function(g: G)
			Sound.play("land", 0.55, 1.3)
			puff(g, "dust", Path.frame(g.data.at, g.data.blow.x, 1), 0.15)
			Alive.push(g.data.at, 0, 90, 0.8)
			Fx.shake(1.2)
		end },
		{ at = -1.8, act = function()
			Sound.play("jump", 1.3, 0.7)
		end },
		{ at = -1.48, act = function()
			Sound.voice("giant_caterpillar", "effort")
			Sound.play("boost", 1.1, 1)
		end },
		{ at = GO, act = function()
			Sound.play("nitro", 0.8, 1.1)
			Fx.shake(1)
		end },
		{ at = BUMP, act = function()
			Sound.play("boing", 1, 1)
		end },
		{ at = FALL, act = function(g: G)
			if not g.data.leap then
				Sound.play("land", 0.6, 1.2)
				Fx.shake(1.6)
			end
		end },
		{ at = -0.06, act = function(g: G)
			Sound.play("whoosh", 0.7, 1.4)
			puff(g, "gust", Path.frame(g.spot.d + 14, (g.s.x + g.data.blow.x) / 2, 6), 0.25)
			Fx.shake(2)
		end },
		{ at = OPEN, act = function()
			Sound.play("jump", 0.7, 1.2)
		end },
		{ at = FEET, act = function(g: G)
			Sound.play("land", 0.6, 1.1)
			puff(g, "dust", g.home * CFrame.new(0, 2, 0), 0.2)
			Alive.push(g.at, SIDE, 80, 0.8)
		end },
		{ at = FEET + 0.25, act = function(g: G)
			Sound.voice("giant_caterpillar", if g.hit then "win" else "pain")
		end },
	},
}
return look
