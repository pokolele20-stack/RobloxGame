--!strict
-- Каюр спрыгивает с саней на ходу: оглянулся, бросил поводья, вылез за борт и повис на руке, толкнулся. Лапа хранителя бьёт по пустому месту.
-- Дальше снег: скользит грудью, кувырок через плечо, едет ногами вперёд, нагребает вал и выныривает из него, а хранитель уже над ним.
-- Сани ведёт заезд (RunView). Здесь каюр, поза и место хранителя, след на снегу и камера. Зовёт Hop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Hills = require(Shared:WaitForChild("Hills"))
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Sound = require(script.Parent.Sound)
local Film = require(script.Parent.PairFilm)
local Man = require(script.Parent.SnowMan)
local Ammo = require(script.Parent.Ammo)
local Rope = require(script.Parent.SwapRope)
local Kit = require(script.Parent.DiveKit)

local Bail = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, exp, pi, clamp, max = math.sin, math.exp, math.pi, math.clamp, math.max
local ease, gate, flat, track = Kit.ease, Kit.gate, Kit.flat, Film.track

local G = 110
local FLING = 0.2 -- отпустил поводья
local PUSH = 0.8 -- толчок: ноги распрямляются
local OFF = 0.9 -- оторвался
local AIR = 0.46
local TOUCH = OFF + AIR
local SLIDE = 0.72 -- столько его тормозит снег
local STOP = TOUCH + SLIDE
local POP = STOP + 0.12 -- вынырнул
local ROAR = POP + 0.3
local OVER = POP + 0.82
local MISS = OFF + 0.13 -- кулак бьёт по пустому сиденью
local LEAST = 2.15 -- раньше нажатием не кончить: сервер ждёт после ленты Runs.SCENES.catch

---------------------------------------------------------------------------
-- Позы. Каналы запаздывают порознь: голова раньше тела, руки и локти позже.
---------------------------------------------------------------------------
local LATE = { 0, 0.03, 0.01, 0.04, 0.03, 0.05, 0.07, 0.08, 0.03, 0.05, -0.01, -0.05, -0.06, 0, 0, 0 }
local function p(hip: { number }, knee: { number }, arm: { number }, folds: { number }, wide: { number }, lean: number, neck: number, turn: number?, twist: number?): Film.Flat
	return flat({ hip = hip, knee = knee, arm = arm, folds = folds, wide = wide, lean = lean, neck = neck, turn = turn or 0, twist = twist or 0 })
end
-- Всё записано для ухода вправо; влево поза отражается. Первая в паре левая, ближняя к саням.
local KEYS: { { any } } = {
	{ 0.14, p({ 1.5, 1.45 }, { 1.4, 1.4 }, { 1.0, 1.35 }, { 0.6, 0.35 }, { 0.15, 0.1 }, 0.05, 0.05, 1.15, 0.45) }, -- оглянулся
	{ 0.26, p({ 1.5, 1.35 }, { 1.5, 1.3 }, { 1.6, 2.05 }, { 0.3, 0.2 }, { 0.3, 0.5 }, -0.15, 0.15, 0.7, 0.2) }, -- швырнул
	{ 0.42, p({ 1.35, 0.7 }, { 1.6, 0.9 }, { 1.7, 0.95 }, { 0.3, 0.5 }, { 0.2, 0.75 }, 0.35, 0.2, -0.35, -0.25) }, -- нога за борт
	{ 0.6, p({ 1.1, 0.35 }, { 1.1, 0.5 }, { 1.75, 0 }, { 0.1, 0.25 }, { 0.3, 1.15 }, -0.05, 0.1, -0.5, -0.5) }, -- висит на одной руке
	{ 0.76, p({ 1.7, 1.2 }, { 1.95, 1.5 }, { 1.7, -0.4 }, { 0.2, 0.35 }, { 0.3, 0.7 }, 0.45, 0.35, -0.3, -0.15) }, -- присел
	{ 0.9, p({ 0.1, -0.3 }, { 0.45, 0.35 }, { 1.8, 0.95 }, { 0.2, 0.1 }, { 0.3, 0.45 }, -0.3, 0.5, 0, 0.1) }, -- толкнулся
	{ 0.97, p({ -0.5, 0 }, { 0.2, 0.5 }, { 2.7, 2.2 }, { 0.1, 0.15 }, { 0.3, 0.7 }, -0.35, 0.55, 0.2, 0.15) }, -- вытянулся
	{ 1.02, p({ 0.35, 0.8 }, { 1.0, 1.5 }, { 1.7, 2.0 }, { 0.7, 0.3 }, { 0.8, 1.1 }, 0, 0.4, 1.1, 0.5) }, -- оглянулся на кулак
	{ 1.07, p({ 1.75, 1.95 }, { 2.0, 2.2 }, { 1.2, 1.6 }, { 1.5, 1.0 }, { 0.6, 1.0 }, 0.5, 0.2, 1.0, 0.45) }, -- поджал от него ноги
	{ 1.14, p({ 1.1, 0.7 }, { 1.5, 1.2 }, { 2.1, 2.4 }, { 0.6, 0.5 }, { 0.6, 0.9 }, 0.1, 0.35, 0.1, 0.1) }, -- руки ищут землю
	{ 1.25, p({ 0, -0.45 }, { 0.8, 0.5 }, { 2.6, 2.55 }, { 0.25, 0.2 }, { 0.6, 0.8 }, -0.3, 0.6, -0.4, 0) },
	{ 1.36, p({ -0.35, -0.2 }, { 0.5, 0.9 }, { 2.5, 2.6 }, { 0.9, 0.7 }, { 0.5, 0.45 }, -0.3, 0.7) }, -- на предплечья
	{ 1.46, p({ -0.5, -0.35 }, { 1.35, 1.0 }, { 2.35, 2.2 }, { 1.35, 1.2 }, { 0.7, 0.6 }, -0.2, 0.45, -0.3) }, -- грудью, ноги вскинуло
	{ 1.6, p({ 1.0, 0.55 }, { 1.5, 1.0 }, { 1.9, 2.2 }, { 1.4, 1.2 }, { 0.6, 0.5 }, 0.65, -0.6, -0.5, -0.2) }, -- плечо зарылось
	{ 1.76, p({ 1.95, 1.55 }, { 1.9, 1.5 }, { 1.5, 1.3 }, { 1.3, 1.0 }, { 0.5, 0.8 }, 0.95, -0.75, -0.3, -0.1) },
	{ 1.9, p({ 1.2, 0.8 }, { 0.8, 0.35 }, { 0.6, 0.35 }, { 0.5, 0.3 }, { 0.85, 1.05 }, 0.35, -0.55, 0, 0.1) }, -- на спине, ногами вперёд
	{ 2.08, p({ 1.35, 1.1 }, { 0.6, 0.85 }, { 1.7, 1.45 }, { 0.6, 0.4 }, { 0.6, 0.7 }, 0.55, -0.3) }, -- въехал
	{ 2.2, p({ 1.45, 1.3 }, { 1.2, 1.4 }, { 1.9, 1.8 }, { 1.0, 1.1 }, { 0.5, 0.5 }, 0.5, -0.4) },
	{ 2.3, p({ 1.35, 1.5 }, { 0.8, 1.1 }, { 2.45, 2.3 }, { 0.2, 0.4 }, { 0.75, 0.8 }, -0.2, 0.4) }, -- вынырнул
	{ 2.42, p({ 1.4, 1.55 }, { 0.9, 1.25 }, { 1.35, 1.2 }, { 0.6, 0.8 }, { 0.75, 0.6 }, 0.25, -0.2, 0.3, 0.1) }, -- отплёвывается
	{ 2.52, p({ 1.4, 1.5 }, { 0.95, 1.2 }, { 0.5, 0.4 }, { 0.3, 0.5 }, { 0.6, 0.5 }, -0.05, 0.15, 0.95, 0.4) }, -- обернулся
	{ 2.62, p({ 1.55, 1.7 }, { 1.4, 1.6 }, { 1.45, 1.15 }, { 1.0, 1.0 }, { 0.4, 0.6 }, 0.45, 0, 0.9, 0.35) }, -- сдуло
	{ 2.74, p({ 1.9, 2.0 }, { 2.0, 2.1 }, { 2.35, 2.2 }, { 1.9, 1.8 }, { 0.35, 0.4 }, 0.85, -0.55, 0.4, 0.1) }, -- осел, голову в снег
	{ 2.84, p({ 1.85, 1.95 }, { 1.9, 2.0 }, { 2.2, 2.0 }, { 1.9, 1.7 }, { 0.3, 0.4 }, 0.8, -0.35, 0.55, 0.15) },
	{ 2.94, p({ 1.7, 1.8 }, { 1.7, 1.8 }, { 2.05, 1.5 }, { 1.7, 1.4 }, { 0.25, 0.5 }, 0.35, 0.4, 0.85, 0.3) }, -- выглянул
	{ 3.02, p({ 1.7, 1.85 }, { 1.7, 1.8 }, { 2.0, 1.6 }, { 1.7, 1.5 }, { 0.25, 0.45 }, 0.4, 0.3, 0.7, 0.2) },
}
-- Поворот тела: наклон вперёд (полный кувырок 2π), рысканье и крен в сторону ухода.
local PITCH = { { 0, 0 }, { 0.3, 0.1 }, { 0.55, 0 }, { 0.76, 0.2 }, { 0.9, 0.7 }, { 0.98, 0.95 }, { 1.07, 0.62 }, { 1.15, 0.95 }, { 1.25, 1.45 }, { 1.36, 1.62 }, { 1.5, 1.7 }, { 1.62, 2.3 }, { 1.76, 3.65 }, { 1.9, 4.75 }, { 2.05, 5.05 }, { 2.2, 5.3 }, { 2.3, 6.15 }, { 2.42, 6.4 }, { 2.6, 6.2 }, { 2.96, 6.5 } }
local YAW = { { 0, 0 }, { 0.3, 0.1 }, { 0.6, 0.55 }, { 0.8, 0.75 }, { 0.96, 0.5 }, { 1.07, 0.05 }, { 1.3, 0.4 }, { 1.6, 0.25 }, { 2, 0.1 }, { 2.3, -0.1 }, { 2.6, -0.25 }, { 2.96, -0.2 } }
local ROLL = { { 0, 0 }, { 0.3, 0.12 }, { 0.6, 0.42 }, { 0.78, 0.28 }, { 0.95, 0.12 }, { 1.2, -0.12 }, { 1.4, 0.1 }, { 1.6, 0.75 }, { 1.78, 0.5 }, { 1.95, 0 }, { 2.3, -0.08 }, { 2.75, 0 }, { 2.94, 0.3 }, { 3.02, 0.26 } }
-- Где середина тела, пока он на санях: в осях саней, x наружу. Первая точка: где сидел.
local OUT: { { any } } = { { 0.24, V3(0.1, 4.8, 0) }, { 0.42, V3(1.4, 5.1, -0.9) }, { 0.6, V3(2.75, 4.55, -1.35) }, { 0.7, V3(2.75, 4.25, -1.35) }, { PUSH, V3(2.6, 4.0, -1.3) } }
-- Опоры на санях: ближняя кисть на передке, стопы на краю настила.
local HAND = V3(1.72, 4.7, -3.2)
local FRONT, REAR = V3(1.75, 2.2, -2.5), V3(1.95, 2.2, -0.95)
local STEP = { V3(-0.55, 2.2, -1.9), V3(0.6, 2.2, -1.9) } -- а пока сидит, перед сиденьем
local SIDE = 15 -- с такой скоростью уходит вбок, если есть куда

local ROWS: { { { number } } } = {} -- те же ключи по каналам
for i = 1, 16 do
	ROWS[i] = {}
	for j, k in KEYS do
		ROWS[i][j] = { k[1], k[2][i] }
	end
end
local function lagged(t: number, side: number): Film.Flat
	local out = {}
	for i, row in ROWS do
		out[i] = track(row, t - LATE[i])
	end
	if side < 0 then
		for i = 1, 9, 2 do
			out[i], out[i + 1] = out[i + 1], out[i]
		end
		out[13], out[14] = -out[13], -out[14]
	end
	return out
end

---------------------------------------------------------------------------
-- Тело: где у него самая низкая точка. Детали отстают на кадр, поэтому считается по шарнирам.
---------------------------------------------------------------------------
type Piece = { motor: Motor6D, up: number, own: CFrame, half: Vector3 }
local body: { Piece } = {}
local function measure(d: any)
	table.clear(body)
	local index: { [Instance]: number } = { [d.root] = 0 }
	local list: { Motor6D } = {}
	for _, o in d.model:GetDescendants() do
		if o:IsA("Motor6D") and o.Part0 and o.Part1 then
			table.insert(list, o)
		end
	end
	for _ = 1, #list do
		for _, o in list do
			local up, part = index[o.Part0 :: any], o.Part1 :: BasePart
			if up and not index[part] then
				table.insert(body, { motor = o, up = up, own = o.C1:Inverse(), half = part.Size / 2 })
				index[part] = #body
			end
		end
	end
end
-- Насколько самая низкая точка выше дороги road, если середина тела в root.
local function low(root: CFrame, road: CFrame): number
	local at: { CFrame } = {}
	local up = road.UpVector
	local least = if #body > 0 then math.huge else (root.Position - road.Position):Dot(up) - 3 -- тело ещё не догрузилось
	for i, b in body do
		local c = (if b.up == 0 then root else at[b.up]) * b.motor.C0 * b.own
		at[i] = c
		local h = b.half
		least = math.min(least, (c.Position - road.Position):Dot(up) - math.abs(c.RightVector:Dot(up)) * h.X - math.abs(c.UpVector:Dot(up)) * h.Y - math.abs(c.LookVector:Dot(up)) * h.Z)
	end
	return least
end

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
type Lump = { part: BasePart, at: Vector3, size: Vector3, turn: number }
local on: any = nil -- Hop.Options, пока сцена идёт
local t, real = 0, 0
local side = 1 -- в какую сторону уходит
local did: { [string]: boolean } = {}
local rig: Rig.Rig = nil :: any
local close = false -- хранитель успевает ударить
local from: Vector3, first: { number } = Vector3.zero, {} -- где сидел и как
local fly = { side = 0, d = 0, x = 0, y = 0, up = 0, v = 0 } -- откуда оторвался и с какой скоростью
local high = 0 -- высота середины тела
local root = CFrame.identity
local scene: any = nil -- опоры для Kit.limbs
local reins: any = nil
local things: { Instance } = {} -- борозда
local bank: { Lump }, cap: { Lump } = {}, {}
local cut = 0 -- докуда прорезана борозда
local spray, dust, wing = 0, 0, 1
local soil = Color3.new(1, 1, 1)
local was: { any }? = nil -- хранитель: { d, x } на начало торможения
local base = 0 -- x, от которого стоит камера
local nose = Vector3.zero
local aim = Vector3.zero -- куда смотрит камера, относительно места каюра
local tap: RBXScriptConnection? = nil
local tweak: any = nil
local skipped, finished = false, false
local stiff = false -- R6: колени и локти не гнутся

local function once(name: string, at: number): boolean
	if did[name] or t < at then
		return false
	end
	did[name] = true
	return true
end
local function tint(part: BasePart)
	if soil ~= Color3.new(1, 1, 1) then
		Ammo.paint(part, soil:Lerp(Color3.new(1, 1, 1), 0.12 * math.random()))
	end
end
local function lump(list: { Lump }, at: Vector3, size: Vector3)
	local part = Man.lump(1, CFrame.new(0, -50, 0))
	tint(part)
	table.insert(list, { part = part, at = at, size = size, turn = math.random() * 6 })
end
local function snow(at: Vector3, count: number, size: number, speed: number, spread: number, way: Vector3)
	Fx.burst(CFrame.new(at, at + way) * A(-pi / 2, 0, 0), count, { color = soil, color2 = soil:Lerp(Color3.fromHex("8FB6E6"), 0.35), size = size, life = 0.5, speed = speed, spread = spread, smoke = true, gravity = 40 })
end

local function ground(at: Vector3): number -- расстояние по дороге
	return Path.START_Z - at.Z
end
-- Где он по дороге через w секунд после касания: тормозит ровно, как снег.
local function slid(w: number): number
	w = clamp(w, 0, SLIDE)
	return w - w * w / (2 * SLIDE)
end
local function place(at: number): (number, number)
	local a = clamp(at - OFF, 0, AIR)
	local w = a + slid(at - TOUCH)
	return fly.d + fly.v * w, fly.x + fly.side * side * w
end
local function turned(at: number): CFrame
	return A(0, -track(YAW, at) * side, 0) * A(-track(PITCH, at), 0, 0) * A(0, 0, -track(ROLL, at) * side)
end

local function act(dt: number)
	local o = on
	local party, s = o.party, o.s
	local sled: CFrame = party.frame
	local pose = lagged(t, side)
	if t < 0.14 then
		pose = Film.mix(first, pose, ease(t / 0.14))
	end
	local wind = ease((t - ROAR) / 0.08) -- рёв треплет его, как флаг
	pose[5] += 0.16 * sin(t * 31) * wind
	pose[6] += 0.2 * sin(t * 27 + 1) * wind
	pose[9] += 0.12 * sin(t * 24) * wind
	pose[12] += 0.1 * sin(t * 35) * wind
	pose[13] += 0.12 * sin(t * 22) * wind
	local function out(v: Vector3): Vector3
		return sled * V3(v.X * side, v.Y, v.Z)
	end
	local sole = V3(0, if stiff then 0.24 else 0, 0) -- широкая прямая нога стоит ребром, а не подошвой
	if t < OFF then
		-- Скорость на отрыве та же, с какой он полетит: ноги разгоняют его, а не подбрасывают.
		local keys = table.clone(OUT)
		table.insert(keys, 1, { 0, from })
		local at: Vector3 = track(keys, t)
		if t > PUSH then
			local u = t - PUSH
			at += V3(fly.side, fly.up, 0) * u * u / (2 * (OFF - PUSH))
		end
		if stiff then
			at += V3(0, 0.3 * gate(t, 0.05, 0.6, 0.1, 0.12), 0) -- нога не гнётся: несёт её над настилом
		end
		root = CFrame.new(out(at)) * sled.Rotation * turned(t)
		Film.put(o.who, pose, nil, root)
		scene.dt = dt
		local near, far = if side > 0 then "L" else "R", if side > 0 then "R" else "L"
		for i, foot in { near, far } do
			if t < (if i == 1 then 0.33 else 0.2) then
				Kit.hold(scene, foot .. "F", "deck", out(STEP[i] + sole), { up = sled.UpVector, soft = 0.12, free = true })
			end
		end
		if t > 0.24 and t < PUSH + 0.03 then
			Kit.hold(scene, near .. "H", "board", out(HAND), { soft = 0.17, free = t < 0.45 })
		end
		if t >= 0.2 and t < OFF then
			Kit.hold(scene, far .. "F", "rear", out(REAR + sole), { up = sled.UpVector, soft = 0.25, lift = 1, free = t < 0.45 })
		end
		if t >= 0.33 and t < OFF then
			Kit.hold(scene, near .. "F", "front", out(FRONT + sole), { up = sled.UpVector, soft = 0.24, lift = 0.9, free = t < 0.56 })
		end
		root = Kit.limbs(scene, root)
		o.who.root.CFrame = root
		-- Сани чувствуют вес.
		party.weigh = side * (0.95 * ease((t - 0.36) / 0.22) + 0.45 * gate(t, 0.62, PUSH, 0.12, 0.05)) * (1 - ease((t - PUSH) / 0.08))
	else
		party.weigh = 0
		if once("off", OFF) then
			-- Летит оттуда, где сани отпустили его на самом деле: они накренились и просели.
			local d = ground(root.Position)
			local at, rest = Path.frame(d, 0):PointToObjectSpace(root.Position), OFF - t + dt
			fly.d, fly.x, fly.y = d + fly.v * rest, at.X + fly.side * side * rest, at.Y + fly.up * rest
			party.dipV -= 9
			party.tiltV -= 5 * side
		end
		local d, x = place(t)
		local road = Path.frame(d, x)
		local at = road * turned(t)
		Film.put(o.who, pose, nil, at)
		local under = -low(at, road)
		local a = t - OFF
		local free = fly.y + fly.up * a - G / 2 * a * a
		-- Как только тело достало до снега, его несёт снег, а не дуга.
		local hide = 1.5 * ease((t - 2.63) / 0.12) - 0.62 * ease((t - 2.85) / 0.1) -- нырнул в вал и выглянул
		local sink = hide + 0.12 + 0.3 * ease((t - STOP + 0.1) / 0.2) * (1 - 0.4 * ease((t - POP) / 0.1))
		if not did.touch and (free > under - 0.1 and t < TOUCH + 0.08) then
			high = free
		else
			if not did.touch then
				did.touch = true
			end
			high += (under - sink - high) * (1 - exp(-dt * 70))
		end
		root = road * CFrame.new(0, high, 0) * at.Rotation
		o.who.root.CFrame = root
		scene.dt = dt
		Kit.limbs(scene, root)
	end
end

---------------------------------------------------------------------------
-- Поводья, снег
---------------------------------------------------------------------------
local function rope(dt: number)
	if not reins then
		return
	elseif t > 1.35 then
		reins:cut()
		reins = nil
		return
	end
	local o = on
	local sled: CFrame = o.party.frame
	local l, r = Kit.ends(o.who, "LH"), Kit.ends(o.who, "RH")
	local hand = if l and r then l:Lerp(r, 0.5) else root.Position
	local throw = once("throw", FLING) or close and once("whip", MISS + 0.02)
	reins:step(dt, CFrame.new(sled.Position) * Path.frame(o.s.d).Rotation, {
		from = sled * V3(1.5 * side, 3.4, -4.3), hand = hand, hold = if t < FLING then 1 else 0, air = if t < FLING then 0 else 0.6,
		toss = if throw then V3(9 * side, 30, -10) else nil, goal = hand, lure = 0,
		floor = function(at: Vector3): number
			return if math.abs(at.X) < 2.1 and at.Z > -4 and at.Z < 4.6 then 2.4 else 0.2
		end,
	}, 0.28)
end
local function trail(dt: number)
	local o = on
	local sled: CFrame = o.party.frame
	if t > 0.36 and t < OFF then
		-- Полоз под ним режет снег глубже.
		spray += dt
		while spray > 0.05 do
			spray -= 0.05
			snow(sled * V3(2 * side, 0.2, -1.5), 4, 1.5, 22, 22, Path.frame(o.s.d).Rotation * V3(1 * side, 0.55, -0.9))
		end
	end
	if not did.touch then
		return
	end
	local d, x = place(t)
	local road = Path.frame(d, x)
	local w = t - TOUCH
	local left = 1 - clamp(w / SLIDE, 0, 1) -- доля скорости
	if once("land", 0) then
		cut = d
		Man.puff(road.Position + V3(0, 0.6, 0), 2)
		Man.chunks(road * V3(0, 0.8, -1.5), 13, 27, 1, road.Position.Y, tint)
		Man.stick(o.who.model, road * V3(0, -2, -3), 5)
		Sound.play("bo_fall", 1.45, 0.8)
		Sound.play("snow_kick", 0.9, 1.2)
		Fx.shake(1.3)
	end
	-- Борозда: тёмное дно и рваные края.
	while cut < d - 0.4 and w < SLIDE + 0.05 and #things < 60 do
		local q = clamp((cut - fly.d - fly.v * AIR) / max(1, fly.v * SLIDE / 2), 0, 1)
		local step = max(1.7, fly.v * 0.03)
		local at = Path.frame(cut, fly.x + (x - fly.x) * (cut - fly.d) / max(1, d - fly.d))
		local wide = 2.3 + 0.5 * sin(cut * 1.3)
		local floor = Make.part(V3(wide, 0.12, step * 1.25), at * CFrame.new(0, 0.2, 0) * A(0, -math.atan(fly.side / fly.v) * side, 0), soil:Lerp(Color3.fromHex("5F93D6"), 0.85), Rig.root)
		floor.CastShadow = false
		table.insert(things, floor)
		for k = -1, 1, 2 do
			local edge = Man.lump(1, at)
			local big = 0.85 + 0.35 * sin(cut * 2.7 + k) + 0.45 * q
			edge.Size = V3(big * 1.2, big * 0.9, step * 1.2)
			edge.CFrame = at * CFrame.new(k * (wide / 2 + 0.3 + 0.2 * sin(cut * 5 + k)), 0.15, 0) * A(0.3 * sin(cut), 0.4 * sin(cut * 3 + k), 0)
			tint(edge)
			table.insert(things, edge)
		end
		cut += step
	end
	dust += dt
	while dust > 0.035 do
		dust -= 0.035
		if left > 0.05 then
			wing = -wing
			snow(road * V3(wing * 0.8, 0.4, -1.2), 4, 1 + 1.2 * left, 12 + 26 * left, 24, road.Rotation * V3(wing * 1.1, 0.8, -0.8))
		end
	end
	for i, at in { 1.63, 1.86 } do
		if once("thud" .. i, at) then
			Man.chunks(road * V3(0, 0.6, -0.8), 5, 18, 0.8, road.Position.Y, tint)
			Man.puff(road * V3(0, 0.6, 0), 1.2)
			Sound.play("snow_kick", 1.1 - 0.12 * i, 1)
			Fx.shake(0.8)
		end
	end
	-- Вал: растёт перед ним, потом накрывает.
	local grow = clamp(w / SLIDE, 0, 1)
	local over = ease((t - STOP + 0.16) / 0.16) -- снег перехлёстывает через него
	local open = ease((t - POP) / 0.09)
	for i, b in if t < POP + 0.12 then bank else {} do -- дальше лежит
		local k = clamp(grow * 1.35 - 0.05 * i, 0, 1)
		local top = b.at.Y > 1.8 -- эти ложатся сверху и разлетаются
		if top then
			k = over * (1 - open)
		end
		if k == 0 and b.part.Size.X < 0.1 then
			continue
		end
		local at = V3(b.at.X, b.at.Y * (if top then 1 else k), b.at.Z * (0.55 + 0.45 * k))
		local push = if top then V3(0, 1.5 * (1 - over), -2 * (1 - over)) else Vector3.zero
		b.part.Size = b.size * max(0.02, k)
		b.part.CFrame = road * CFrame.new(at + push) * A(-3 * slid(w) * (1 + 0.2 * (i % 3)) * (if top then 0 else 1), b.turn, 0)
	end
	if once("in", STOP - 0.05) then
		snow(road * V3(0, 1, -1.5), 16, 2.6, 26, 60, V3(0, 1, 0))
		Sound.play("snow_hit", 0.8, 1)
		Fx.shake(1)
	end
	if once("pop", POP) then
		Man.puff(road * V3(0, 2.4, 0), 2)
		Man.chunks(road * V3(0, 2.4, 0), 10, 27, 1.1, road.Position.Y, tint)
		Sound.play("snow_out", 1, 1)
		Fx.shake(0.8)
		lump(cap, V3(0.05, 0.85, 0.05), V3(1.5, 0.75, 1.4))
		lump(cap, V3(-0.25, 1.2, 0), V3(0.85, 0.6, 0.8))
	end
	-- Шапка снега сидит на голове, пока её не сдует.
	if #cap > 0 then
		local _, _, head = Kit.joints(o.who, root)
		local gone_ = t - ROAR - 0.06
		for i, c in cap do
			c.part.Size = c.size
			local at = head * CFrame.new(c.at) * A(0, c.turn, 0)
			if gone_ > 0 then
				at = CFrame.new(road.Rotation * V3(-2 * i, 9 - 14 * gone_, -34) * gone_) * at * A(-9 * gone_, 0, 4 * gone_)
			end
			c.part.CFrame = at
		end
	end
	if once("roar", ROAR) then
		local mouth = Kit.nose(rig).Position
		local way = (root.Position + V3(0, 2, 0) - mouth).Unit
		snow(mouth, 14, 1.7, 60, 14, way)
		snow(root.Position + V3(0, 1, 0), 18, 1.4, 44, 22, way)
		Sound.play("roar", 0.95, 1.1)
		Fx.shake(1.5)
	end
end

---------------------------------------------------------------------------
-- Хранитель
---------------------------------------------------------------------------
-- Сцена ведёт его сама: сравнялся с санями, ударил по пустому месту, затормозил над каюром.
local function guard(_: number, s: any, _: number): any
	if not on or rig ~= Guard.rig or Hills.tau(Guard.d) then
		return nil
	end
	local start = was :: any
	if t < MISS + 0.14 then
		local k = if close then ease(t / (MISS - 0.12)) else 0
		local x = start.x + (s.x - 15.5 * side - start.x) * k
		return { d = s.d - (start.gap + (16 - start.gap) * k), x = if close then x else Guard.x }
	end
	if not start.d then
		start.d, start.t, start.x2, start.v = Guard.d, t, Guard.x, s.v
	end
	-- Встаёт за ним на расстоянии морды.
	local d, x = place(STOP)
	local T = POP + 0.3 - start.t
	local u = clamp((t - start.t) / T, 0, 1)
	local goal = max(start.d, d - 21 * rig.height / 30)
	local v = math.min(start.v * T, 3 * (goal - start.d))
	local u2, u3 = u * u, u * u * u
	return { d = start.d + (goal - start.d) * (3 * u2 - 2 * u3) + v * (u3 - 2 * u2 + u), x = start.x2 + (x - 5 * side - start.x2) * ease(u), mood = if u > 0.93 then "idle" else nil }
end
-- Кулак относительно пустого сиденья: x в сторону ухода, y над дорогой, z назад. Секунды от промаха.
local FIST = { { -0.62, V3(-10, 20, 9) }, { -0.34, V3(-11, 27, 9) }, { -0.18, V3(-9, 26, 7) }, { -0.09, V3(-5, 19, 4) }, { -0.03, V3(-1.5, 10, 1) }, { 0, V3(0, 5.3, 0) }, { 0.05, V3(0.2, 4.8, 0) }, { 0.11, V3(-0.5, 7.5, 0.5) }, { 0.26, V3(-4, 17, 3) }, { 0.55, V3(-9, 13, 8) } }
local REACH = { { -0.62, 0 }, { -0.35, 1 }, { 0.25, 1 }, { 0.6, 0 } }
local WRIST = { { -0.6, 0 }, { -0.25, 0.7 }, { -0.05, -0.6 }, { 0, -1.2 }, { 0.1, -1.1 }, { 0.3, -0.4 }, { 0.55, 0 } }
function Bail.pose(who: Rig.Rig, o: any)
	if not on or who ~= rig then
		return
	end
	local a = rig.anim :: any
	a.next = a.t + 0.6 -- сам ничего не затевает
	local q = t - MISS
	if close and q > -0.62 and q < 0.6 then
		local axis = CFrame.new(on.party.frame.Position) * Path.frame(on.s.d).Rotation
		local v: Vector3 = track(FIST, q)
		local turn = axis.Rotation * A(0, -0.9 * side * ease((q + 0.3) / 0.3), 0) * A(track(WRIST, q), 0, 0)
		a.clasp = { [side] = { at = CFrame.new(axis * V3(v.X * side, v.Y, v.Z) - turn * (V3(0, -2.2, -3.1) * rig.scale)) * turn, k = clamp(track(REACH, q), 0, 1), fist = 0.85 * ease((q + 0.5) / 0.2), free = true } }
		local wind, hit = gate(q, -0.5, -0.12, 0.25, 0.1), gate(q, -0.08, 0.2, 0.1, 0.3)
		o.chestY += side * (0.4 * wind - 0.45 * hit)
		o.pitch += 0.06 * wind - 0.16 * hit
		o.roll += side * (0.08 * wind - 0.1 * hit)
		o.jaw -= 0.55 * hit
	elseif a.clasp and did.fist == nil and q >= 0.6 then
		did.fist = true
		a.clasp = nil
	end
	-- Навис: морда идёт вниз, к самому каюру, набирает воздуха и рявкает.
	local down, breath, blow = ease((t - STOP + 0.05) / 0.35), gate(t, ROAR - 0.16, ROAR, 0.12, 0.05), ease((t - ROAR) / 0.07)
	o.pitch -= 0.2 * down + 0.08 * blow - 0.08 * breath
	o.neck -= 0.3 * down - 0.3 * breath - 0.2 * blow
	o.head -= 0.1 * down - 0.2 * breath - 0.55 * blow
	o.lift -= 0.05 * down
	o.jaw += (-0.95 - o.jaw) * blow
	o.ears -= 0.6 * blow
	o.look += 0.05 * sin(t * 46) * blow
	o.tilt += 0.04 * sin(t * 39) * blow
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Относительно каюра по дороге и саней поперёк: x наружу, y над дорогой, z вперёд.
local EYE = { { 0, V3(10.5, 2.7, 9.5) }, { 0.45, V3(10, 2.1, 8.5) }, { 0.7, V3(10.2, 5, 10) }, { 0.95, V3(10.6, 8.6, 11) }, { 1.13, V3(11.2, 8.8, 11.2) }, { 1.42, V3(14.2, 6.6, 12) }, { 1.75, V3(15.5, 6, 12) }, { 2.05, V3(12.3, 5.9, 12) }, { 2.4, V3(11, 3.7, 11.6) }, { 3.02, V3(11, 2.9, 10) } }
local LENS = { { 0, 62 }, { 0.8, 60 }, { 1.0, 56 }, { 1.3, 58 }, { 2, 60 }, { 2.96, 57 } }
local function focus(): number
	return if t < OFF then on.s.d + 1.3 * ease(t / OFF) else place(t)
end
-- Взгляд идёт за ним с запаздыванием: сам он дёргается, камера нет.
local function watch(dt: number)
	local look = root.Position
	-- Хранитель в кадре вместе с ним, но не вместо него.
	local far = V3(nose.X, math.min(nose.Y, look.Y + 14), nose.Z)
	look = look:Lerp(far, (if close then 0.3 else 0.12) * (1 - ease((t - 0.5) / 0.4)) + 0.2 * ease((t - STOP + 0.1) / 0.4)) + V3(0, 0.6, 0)
	-- Главный миг: он и пустое сиденье в одном кадре.
	look = look:Lerp(on.party.frame * V3(0, 3.5, 0), 0.5 * gate(t, 0.6, MISS + 0.16, 0.25, 0.25))
	local want = Path.frame(focus(), base):PointToObjectSpace(look)
	aim = if t < 0.05 then want else aim:Lerp(want, 1 - exp(-dt * 13))
end
function Bail.view(): (CFrame, number)
	local d = focus()
	local e: Vector3 = track(EYE, t)
	local eye = Path.frame(d + e.Z, base + (e.X - (SIDE - fly.side) * 0.85 * ease((t - PUSH) / 0.9)) * side, e.Y).Position
	return CFrame.lookAt(eye, Path.frame(d, base) * aim), track(LENS, t)
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
-- Главный миг: лапа идёт по пустому месту, а он уже в воздухе.
function Bail.rate(): number
	return if on then 1 - (if close then 0.76 else 0.5) * gate(t, MISS - 0.07, MISS + 0.07, 0.04, 0.05) else 1
end
-- Время сцены без замедления, для замера.
function Bail.clock(): number
	return t
end
-- o: Hop.Options, off: в какую сторону уходит.
function Bail.play(o: any, off: number)
	Bail.clear()
	on, side, t, real = o, off, 0, 0
	skipped, finished = false, false
	table.clear(did)
	rig = Guard.rig :: Rig.Rig
	local s, party = o.s, o.party
	local seat: CFrame = party.frame:ToObjectSpace(o.who.root.CFrame)
	from, first = V3(seat.X * side, seat.Y, seat.Z), o.pose
	root = o.who.root.CFrame
	measure(o.who)
	stiff = o.who.model:FindFirstChild("Torso") ~= nil
	scene = { pal = o.who, dt = 0, mark = { turns = 4 }, stiff = true, easy = true, did = {} }
	base = s.x
	fly.v = s.v
	local gap = s.d - Guard.d
	close = gap < 45 and Guard.x * side < s.x * side
	was = { gap = gap, x = Guard.x }
	nose = Kit.nose(rig).Position
	-- Где оторвётся и с какой высоты: последняя точка на санях плюс половина разгона.
	local last: Vector3 = OUT[#OUT][2]
	fly.side = clamp((24.5 - s.x * side - last.X) / (AIR + SLIDE / 2 + (OFF - PUSH) / 2), 4, SIDE) -- лежать остаётся на дороге
	fly.d, fly.x = s.d + s.v * OFF - last.Z, s.x + (last.X + fly.side * (OFF - PUSH) / 2) * side
	Film.put(o.who, lagged(TOUCH, side), nil, turned(TOUCH))
	local down = -low(turned(TOUCH), CFrame.identity)
	-- last.Y + up * 0.05 + up * AIR - G/2 * AIR² = down
	fly.up = (down - last.Y + G / 2 * AIR * AIR) / (AIR + (OFF - PUSH) / 2)
	fly.y = last.Y + fly.up * (OFF - PUSH) / 2
	local zone = Zones.indexAt(s.d)
	soil = if zone > 1 then Zones.list[zone].side:Lerp(Color3.new(1, 1, 1), if zone > 6 then 0.3 else 0) else Color3.new(1, 1, 1)
	for _, b in {
		{ 0, 0.5, -3.1, 3, 2 }, { -1.7, 0.45, -2.4, 2.5, 1.7 }, { 1.8, 0.4, -2.5, 2.4, 1.6 }, { -2.5, 0.35, -0.9, 2.2, 1.5 }, { 2.6, 0.35, -1, 2.3, 1.5 }, { 0.9, 0.9, -2.7, 1.9, 1.5 }, { -2.2, 0.3, 0.9, 1.9, 1.3 }, { 2.3, 0.3, 0.8, 1.8, 1.2 },
		{ 0.1, 2.1, -0.8, 3.4, 2.4 }, { -0.7, 2.0, 0.5, 2.8, 2.2 }, { 0.9, 1.9, 0.2, 2.6, 2 },
	} do
		lump(bank, V3(b[1], b[2], b[3]), V3(b[4], b[5], b[4] * 0.9))
	end
	reins = Rope.new(1)
	for _, part in reins.parts do
		part.Color = Color3.fromHex("A8263C") -- из той же кожи, что постромки
	end
	local d = place(STOP)
	TrackView.open(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.fill(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.sweep(s.d - 40, d + 40, side * 42, 20)
	Guard.act = guard
	if not rig.anim.tweak then -- в заезде без друга поправку к позе никто не вешает (PairView)
		tweak = function(q: any)
			Bail.pose(rig, q)
		end
		rig.anim.tweak = tweak
	end
	if o.watch then
		tap = UserInputService.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if did.touch and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
				skipped = true
			end
		end)
	end
end

-- Каждый кадр, когда сани и хранитель уже на местах. Один раз отдаёт true: сцена кончилась.
function Bail.update(dt: number): boolean
	if not on then
		return false
	end
	real += dt
	dt *= Bail.rate()
	t += dt
	if once("look", 0.02) then
		Sound.play("near", 0.8, 0.8)
	end
	if once("fling", FLING) then
		Sound.play("snow_throw", 0.8, 0.9)
	end
	if once("jump", OFF - 0.04) then
		Sound.play("jump", 0.8)
		Sound.play("bo_fly", 1.3, 0.8)
	end
	if close and once("swish", MISS - 0.12) then
		Sound.play("bo_fly", 0.6, 1.1)
	end
	if close and once("miss", MISS) then
		-- Сани просели под кулаком, потом подпрыгнули; снег с настила веером, вожжи подбросило.
		local party = on.party
		local seat = party.frame * V3(0, party.seat.Y + 0.4, party.seat.Z)
		party.dipV -= 20
		party.noseV += 0.8
		Man.chunks(seat, 18, 34, 1.5, Path.frame(on.s.d, on.s.x).Position.Y, tint)
		snow(seat, 18, 2.6, 44, 70, V3(0, 1, 0))
		snow(party.frame * V3(0, 0.4, 0), 14, 2.4, 40, 88, V3(0, 1, 0))
		Sound.play("crash", 0.8, 1)
		Fx.shake(2.4)
	end
	if close and once("spring", MISS + 0.05) then
		on.party.dipV += 20
		on.party:bump(side, 0.45)
	end
	act(dt)
	rope(dt)
	trail(dt)
	if rig == Guard.rig then
		nose = nose:Lerp(Kit.nose(rig).Position, 1 - exp(-dt * (if t < STOP then 14 else 4)))
	end
	watch(dt)
	Guard.prey = root.Position + V3(0, 1, 0)
	if not finished and (t >= OVER or skipped and real >= LEAST) then
		finished = true
		return true
	end
	return false
end

function Bail.clear()
	if not on then
		return
	end
	on.party.weigh = 0
	on = nil
	Guard.act, Guard.prey = nil, nil
	if rig and rig.anim then
		rig.anim.clasp = nil
		if rig.anim.tweak == tweak then
			rig.anim.tweak = nil
		end
	end
	tweak = nil
	if tap then
		tap:Disconnect()
		tap = nil
	end
	if reins then
		reins:cut()
		reins = nil
	end
	for _, list in { bank, cap } do
		for _, b in list do
			Man.gone(b.part)
		end
		table.clear(list)
	end
	for _, part in things do
		Man.gone(part :: BasePart)
		part:Destroy()
	end
	table.clear(things)
end

return Bail
