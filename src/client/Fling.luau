--!strict
-- Друг сам бросается с саней на хранителя (Hop, kind = "leap"): встал на задок, шаг, толчок, ласточкой прямо в морду.
-- Шлёпнулся, сполз, повис, перехватился, закрыл ему глаз; тот вслепую мотает головой и сбрасывает. Сани в это время едут дальше.
-- Сани и хранителя ведёт заезд (RunView, Guard). Здесь друг, поправка к позе хранителя и камера.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Hills = require(Shared:WaitForChild("Hills"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local Film = require(script.Parent.PairFilm)
local Man = require(script.Parent.SnowMan)
local Sway = require(script.Parent.Sway)
local Soil = require(script.Parent.BailSoil)
local Trace = require(script.Parent.Trace)
local Pan = require(script.Parent.Pan)
local Kit = require(script.Parent.DiveKit)
local Foe = require(script.Parent.BailFoe)
local Giants = require(script.Parent.Giants)
local WAY = require(script.Parent.FlingWays)

local Fling = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp, max = math.sin, math.cos, math.exp, math.pi, math.clamp, math.max
local ease, gate, mix, flat, track = Kit.ease, Kit.gate, Kit.mix, Kit.flat, Film.track

local G = 110
local PUSH, OFF = 0.74, 0.86 -- нога распрямляется, оторвался
local SLID, CLIMB, SLAP = 0.36, 0.5, 0.84 -- после удара: сполз, полез, закрыл глаз
local TURNED = 1 -- у каюра хранитель бежит рядом, повернувшись к саням: сзади видно морду, а не затылок
local DODGE, SLOW = 0.24, 0.06 -- перед срывом: отцепился и поджал ноги, сколько из этого замедлено
local POP, SAT, LIE = 0.42, 0.66, 1.4 -- после падения: выдернул голову, сел, конец

-- Морда каждого хранителя, печатает tools/preview/face.py. Три строки: шлёпнулся, сполз, подтянулся. В строке точка под грудью, куда голова, куда спина,
-- правая и левая рука. side: какой глаз закрывает, eye: где он. Мерки от кости головы у роста 30.
type Face = { side: number, eye: Vector3, [number]: { Vector3 } }
local FACE: { [string]: Face } = {
	yeti_king = {
		side = -1, eye = V3(-2.62, -0.46, -6.65),
		{ V3(-0.3, 3.93, -7.61), V3(0, 0.98, 0.19), V3(0.25, 0.18, -0.95), V3(-1.99, 5.06, -7.1), V3(1.39, 5.22, -6.55) },
		{ V3(0, -0.35, -8.7), V3(-0, 0.93, 0.36), V3(0, 0.36, -0.93), V3(-0.85, 2.32, -7.81), V3(0.85, 2.32, -7.8) },
		{ V3(-1.5, 0.02, -8.93), V3(0, 0.99, 0.16), V3(-0.53, 0.14, -0.84), V3(-2.14, 2.84, -8.55), V3(-0.86, 1.83, -8.2) },
	},
	forest_leshy = {
		side = 1, eye = V3(3.63, 1.56, -6.26),
		{ V3(0.4, 3.64, -10.15), V3(-0, 0.66, 0.75), V3(0.24, 0.73, -0.64), V3(-1.3, 4.73, -8.8), V3(2.1, 5, -9.14) },
		{ V3(0.4, 1.92, -11.54), V3(-0, 0.83, 0.55), V3(0.37, 0.51, -0.77), V3(-0.39, 3.87, -9.76), V3(1.19, 3.84, -9.56) },
		{ V3(2, 3.5, -10.43), V3(0, 0.92, 0.4), V3(0.04, 0.39, -0.92), V3(1.25, 4.93, -8.59), V3(2.75, 5.42, -9.05) },
	},
	crystal_dimetrodon = {
		side = -1, eye = V3(-4.42, 2.12, -5.94),
		{ V3(-0.8, 4.23, -10.74), V3(-0, 0.36, 0.93), V3(-0.73, 0.64, -0.24), V3(-2, 3.47, -8.52), V3(0.4, 5.24, -8.82) },
		{ V3(-1.5, 2.83, -12.16), V3(0, 0.45, 0.89), V3(-0.75, 0.59, -0.3), V3(-2.06, 3.33, -9.25), V3(-0.94, 3.54, -8.89) },
		{ V3(-2.9, 3.04, -8.98), V3(-0, 0.93, 0.37), V3(-0.74, 0.25, -0.63), V3(-3.4, 4.68, -7.06), V3(-2.4, 4.45, -7.46) },
	},
	dune_ammit = {
		side = -1, eye = V3(-4.14, 2.45, -4.6),
		{ V3(-0.3, 2.79, -7.03), V3(0, 0.47, 0.88), V3(0.25, 0.85, -0.46), V3(-2, 4.23, -5.99), V3(1.4, 3.87, -5.98) },
		{ V3(-0.6, 2.1, -9.74), V3(0, 0.05, 1), V3(0.06, 1, -0.05), V3(-1.45, 2.08, -6.78), V3(0.25, 1.8, -6.6) },
		{ V3(-2.3, 2.75, -7.28), V3(0, 0.92, 0.39), V3(-0.68, 0.29, -0.67), V3(-2.85, 4.7, -5.68), V3(-1.75, 4.27, -5.79) },
	},
	candy_kraken = {
		side = -1, eye = V3(-5.04, -4.23, -7.49),
		{ V3(-1.5, 0.7, -6.64), V3(0, 0.86, 0.5), V3(-0.15, 0.5, -0.85), V3(-3.03, 1.9, -5.7), V3(0.03, 2.21, -6.19) },
		{ V3(-1.6, -2.27, -8.19), V3(0, 0.92, 0.38), V3(0.19, 0.38, -0.91), V3(-2.34, -0.29, -7.07), V3(-0.86, -0.05, -7.16) },
		{ V3(-3.3, -4.21, -8.52), V3(0, 1, -0.09), V3(-0, -0.09, -1), V3(-3.96, -2.47, -8.26), V3(-2.64, -2.3, -8.43) },
	},
	inferno_dragon = {
		side = -1, eye = V3(-1.94, 0.27, -2.49),
		{ V3(0, 1.47, -3.17), V3(0, 0.92, 0.38), V3(0, 0.38, -0.92), V3(-1.46, 2, -1.85), V3(1.46, 2, -1.85) },
		{ V3(0, 0.47, -5.28), V3(-0, 0.53, 0.85), V3(0, 0.85, -0.53), V3(-0.71, 1.12, -2.77), V3(0.71, 1.12, -2.77) },
		{ V3(-0.4, 0.59, -4.69), V3(-0, 0.61, 0.79), V3(-0.59, 0.64, -0.49), V3(-0.9, 1.38, -2.62), V3(0.1, 1.92, -3.03) },
	},
	toxic_hydra = {
		side = -1, eye = V3(-2.62, 1.65, -4.07),
		{ V3(0, 4.13, -7.24), V3(0, 0.72, 0.69), V3(0, 0.69, -0.72), V3(-1.54, 3.29, -4.28), V3(1.54, 3.29, -4.28) },
		{ V3(0, 2.14, -8.64), V3(-0, 0.85, 0.52), V3(0.02, 0.52, -0.85), V3(-0.75, 2.12, -5.29), V3(0.75, 2.13, -5.29) },
		{ V3(-0.8, 2.87, -7.54), V3(-0, 0.48, 0.88), V3(-0.76, 0.57, -0.32), V3(-1.23, 2.84, -4.71), V3(-0.37, 2.92, -4.4) },
	},
	void_tarasque = {
		side = -1, eye = V3(-3.21, 0.86, -7.39),
		{ V3(-0.4, 3.98, -8.22), V3(-0, 0.85, 0.53), V3(-0.14, 0.53, -0.84), V3(-1.84, 4.38, -6.6), V3(1.04, 4.99, -7.35) },
		{ V3(-0.6, 1.7, -10.75), V3(-0, 0.59, 0.81), V3(-0.34, 0.76, -0.55), V3(-1.27, 2.88, -8.79), V3(0.07, 2.83, -8.63) },
		{ V3(-1.5, 1.82, -10.02), V3(0, 0.76, 0.65), V3(-0.77, 0.42, -0.49), V3(-1.9, 3.33, -8.54), V3(-1.1, 3.1, -8.42) },
	},
} :: any

-- Каждый сустав идёт по своей дорожке.
local function rows(keys: { { any } }): { { { any } } }
	local out = {}
	for i = 1, 16 do
		out[i] = {}
		for j, k in keys do
			out[i][j] = { k[1], k[2][i] }
		end
	end
	return out
end
local function play(list: { { { any } } }, at: number): Film.Flat
	local out = {}
	for i, row in list do
		out[i] = track(row, at)
	end
	return out
end
-- Та же морда зеркально.
local function other(f: Face): Face
	local function turn(v: Vector3): Vector3
		return V3(-v.X, v.Y, v.Z)
	end
	local out = { side = -f.side, eye = turn(f.eye) } :: any
	for i = 1, 3 do
		local p = f[i]
		out[i] = { turn(p[1]), turn(p[2]), turn(p[3]), turn(p[5]), turn(p[4]) }
	end
	return out
end
-- { миг, поза }. Правая рука и нога вторые: ими он закрывает глаз и толкается.
local RISE = rows({
	{ 0.16, flat({ hip = { 1.7, 1.75 }, knee = { 1.9, 1.75 }, arm = { -0.3, -0.45 }, folds = { 0.5, 0.4 }, wide = { 0.55, 0.6 }, lean = 0.7, neck = 0.5 }) }, -- упёрся и подаётся вперёд
	{ 0.32, flat({ hip = { 0.75, 0.6 }, knee = { 0.95, 0.85 }, arm = { 0.7, 1.15 }, folds = { 0.4, 0.3 }, wide = { 1.15, 0.95 }, lean = 0.25, neck = 0.35, twist = 0.15 }) }, -- встал, ловит равновесие
	{ 0.45, flat({ hip = { 0.35, 0.3 }, knee = { 0.5, 0.45 }, arm = { 1.0, 0.5 }, folds = { 0.35, 0.5 }, wide = { 0.95, 1.2 }, lean = 0.05, neck = 0.15, twist = -0.2, turn = 0.1 }) },
	{ 0.58, flat({ hip = { 1.1, 0.75 }, knee = { 1.4, 1.15 }, arm = { -0.95, -0.7 }, folds = { 0.5, 0.4 }, wide = { 0.4, 0.45 }, lean = 0.55, neck = 0.6, twist = 0.2 }) }, -- завёл руки
	{ 0.72, flat({ hip = { 0.6, 1.25 }, knee = { 1.5, 1.5 }, arm = { -0.9, -1.1 }, folds = { 0.25, 0.25 }, wide = { 0.35, 0.35 }, lean = 0.65, neck = 0.75, twist = -0.1 }) }, -- сел на толчковую
	{ 0.8, flat({ hip = { 1.4, 0.5 }, knee = { 1.75, 0.7 }, arm = { 1.2, 1.0 }, folds = { 0.35, 0.35 }, wide = { 0.4, 0.4 }, lean = 0.25, neck = 0.5 }) },
	{ 0.88, flat({ hip = { 1.0, -0.55 }, knee = { 1.55, 0.1 }, arm = { 2.75, 2.6 }, folds = { 0.15, 0.2 }, wide = { 0.45, 0.45 }, lean = -0.2, neck = 0.45 }) }, -- выстрелил
})
local SWAN = flat({ hip = { -0.3, -0.38 }, knee = { 0.12, 0.2 }, arm = { 1.5, 1.45 }, folds = { 0.1, 0.12 }, wide = { 1.45, 1.4 }, lean = -0.42, neck = 0.7 }) -- ласточка
local OPEN = flat({ hip = { -0.1, -0.25 }, knee = { 0.5, 0.75 }, arm = { 2.55, 2.4 }, folds = { 0.15, 0.2 }, wide = { 0.75, 0.8 }, lean = -0.4, neck = 0.55 }) -- тянется обнять
local SPLAT = flat({ hip = { 0.1, 0.05 }, knee = { 0.15, 0.3 }, arm = { 2.3, 2.45 }, folds = { 0.25, 0.2 }, wide = { 1.0, 1.05 }, lean = -0.05, neck = 0, turn = 0.9 }) -- распластался щекой
local DROOP = flat({ hip = { 0.25, 0.05 }, knee = { 0.2, 0.55 }, arm = { 2.95, 2.95 }, folds = { 0.2, 0.2 }, wide = { 0.25, 0.25 }, lean = -0.12, neck = 0.45 }) -- висит
local CLING = flat({ hip = { 0.75, 0.35 }, knee = { 1.3, 0.9 }, arm = { 2.6, 1.9 }, folds = { 0.7, 0.4 }, wide = { 0.35, 0.75 }, lean = 0.05, neck = 0.25, turn = -0.35 }) -- подтянулся, рука на глазу
local FLAG = flat({ hip = { -0.25, 0.3 }, knee = { 0.35, 0.6 }, arm = { 3.0, 1.6 }, folds = { 0.1, 0.35 }, wide = { 0.2, 1.1 }, lean = -0.3, neck = 0.35, turn = 0.3 }) -- мотает на одной руке
local TUCK = flat({ hip = { 1.95, 1.75 }, knee = { 2.2, 2.0 }, arm = { 2.7, 2.5 }, folds = { 0.5, 0.5 }, wide = { 0.3, 0.4 }, lean = 0.45, neck = -0.1, turn = 0.5 }) -- поджал ноги: лапа летит
local AIR = rows({ -- после броска, в долях полёта
	{ 0, FLAG },
	{ 0.12, flat({ hip = { -0.5, -0.3 }, knee = { 0.5, 0.8 }, arm = { 2.9, 2.6 }, folds = { 0.15, 0.2 }, wide = { 0.6, 0.8 }, lean = -0.5, neck = 0.6 }) }, -- отлетел ногами вперёд
	{ 0.3, flat({ hip = { 1.5, 1.2 }, knee = { 1.7, 1.9 }, arm = { 1.2, 0.9 }, folds = { 1.3, 1.0 }, wide = { 0.5, 0.7 }, lean = 0.6, neck = -0.2, turn = 0.4 }) }, -- скрутило
	{ 0.46, flat({ hip = { 0.35, -0.3 }, knee = { 0.5, 0.7 }, arm = { 1.6, 1.4 }, folds = { 0.2, 0.2 }, wide = { 1.35, 1.4 }, lean = -0.35, neck = 0.5 }) }, -- раскрылся: на миг летит сам
	{ 0.62, flat({ hip = { 0.8, -0.2 }, knee = { 1.2, 0.6 }, arm = { 2.7, 0.6 }, folds = { 0.3, 0.3 }, wide = { 0.9, 1.0 }, lean = -0.15, neck = 0.4, turn = -0.4 }) }, -- гребёт
	{ 0.76, flat({ hip = { -0.2, 0.9 }, knee = { 0.7, 1.3 }, arm = { 0.7, 2.8 }, folds = { 0.3, 0.3 }, wide = { 1.0, 0.9 }, lean = -0.1, neck = 0.35, turn = 0.4 }) },
	{ 0.9, flat({ hip = { 0.4, 0.6 }, knee = { 0.9, 1.1 }, arm = { 2.5, 2.5 }, folds = { 1.0, 0.9 }, wide = { 0.5, 0.5 }, lean = 0.2, neck = -0.4 }) }, -- закрылся
	{ 1, flat({ hip = { 0.15, 0.3 }, knee = { 0.4, 0.7 }, arm = { 2.4, 2.4 }, folds = { 0.8, 0.8 }, wide = { 0.7, 0.7 }, lean = 0.1, neck = -0.3 }) },
})
local TURN = { { 0, 0 }, { 0.12, 0.7 }, { 0.3, 3.4 }, { 0.46, 5.2 }, { 0.62, 6.0 }, { 0.8, 7.6 }, { 1, 3 * pi } } -- сальто назад: полтора оборота, наверху почти замирает
local SIT = flat({ hip = { 1.35, 1.6 }, knee = { 0.9, 1.35 }, arm = { -0.35, 0.2 }, folds = { 0.2, 0.3 }, wide = { 0.5, 0.3 }, lean = -0.05, neck = 0.1 })
local WON = flat({ hip = { 1.4, 1.55 }, knee = { 0.95, 1.3 }, arm = { -0.45, 3.0 }, folds = { 0.25, 0.35 }, wide = { 0.55, 0.3 }, lean = -0.12, neck = 0.3, turn = 0.35 }) -- кулак вверх

local on: any = nil -- Hop.Options
local t = 0
local did: { [string]: boolean } = {}
local rig: Rig.Rig = nil :: any
local face: Face = FACE.yeti_king
local scene: any = nil -- опоры для Kit.limbs
local deck: any = nil -- куда на этих санях встают ноги (Pan)
local from: Vector3, first: Film.Flat = Vector3.zero, Kit.STAND -- как сидел, в осях саней
local pose: Film.Flat, last = Kit.STAND, CFrame.identity
local hit, throw, toss = math.huge, math.huge, 1.35
local launch, leave = Vector3.zero, CFrame.identity -- откуда оторвался (в осях дороги у саней) и откуда сбросили
local path = { d = 0, x = 0, y = 0, d2 = 0, x2 = 0, up = 0 } -- откуда, куда и как круто его сбросили
local way: any = WAY.yeti_king -- FlingWays.Way
local perch: CFrame? = nil -- откуда отскочил, в осях бегущего хранителя
local held: Film.Flat = Kit.STAND -- с какой позой сорвался
local charge: { number }? = nil -- у каюра хранитель подбегает: откуда и докуда
local lag = 0 -- на сколько хранитель отстаёт от саней на картинке
local aim: Vector3? = nil
local swing, bob = Sway.body(), Sway.body() -- тело на руках: вбок и от морды
local was: Vector3? = nil
local land = CFrame.identity
local off = 1 -- с какой стороны от хранителя он падает
local pile: { { part: BasePart, size: Vector3, mid: Vector3 } } = {}
local zone = 1
local glow: Highlight? = nil
local tag: BillboardGui? = nil
local function dark()
	if tag then
		tag:Destroy()
		tag = nil
	end
	if glow then
		glow:Destroy()
		glow = nil
	end
end
local loosed: number? = nil -- когда его отлепили
local nose = Vector3.zero -- сглажено для камеры
local view: { rel: CFrame, fov: number } = { rel = CFrame.identity, fov = 70 }

local function once(name: string, at: number): boolean
	if did[name] or t < at then
		return false
	end
	did[name] = true
	return true
end
local function ground(at: Vector3): number -- расстояние по дороге
	return Path.START_Z - at.Z
end
local function loud(k: number): number -- каюр слышит издали
	return if on.watch then k else 0.6 * k
end
local function lump(shape: string, k: number)
	local part = Man.lump(k, CFrame.identity, `hp{zone}_{shape}`)
	table.insert(pile, { part = part, size = part.Size, mid = part.Position * k })
	part.Position = V3(0, -50, 0)
end
local function chunks(at: Vector3, count: number, power: number, size: number, floor: number)
	Man.chunks(at, count, power, size, floor, nil, Soil.list[zone].pull, { `hp{zone}_bit`, `hp{zone}_chip` })
end

---------------------------------------------------------------------------
-- На санях: встал, шагнул назад на край, толкнулся одной ногой
---------------------------------------------------------------------------
local function rise(dt: number)
	local party = on.party
	local sled: CFrame = party.frame
	local F, P: Vector3 = deck.feet, deck.push
	local right = V3(-F.X, deck.right or F.Y, F.Z)
	local step = V3(-P.X, P.Y, P.Z)
	local keys = {
		{ 0, from }, { 0.1, from + V3(0, -0.1, -0.12) }, { 0.2, V3(0, F.Y + 1.7, F.Z + 0.1) }, { 0.32, V3(0, F.Y + 2.55, F.Z) }, { 0.45, V3(0.12, F.Y + 2.8, F.Z - 0.2) },
		{ 0.58, V3(0, F.Y + 2.15, F.Z - 0.25) }, { 0.7, V3(-0.15, P.Y + 2.5, P.Z - 0.35) }, { PUSH, V3(-0.15, P.Y + 2.3, P.Z - 0.1) }, { OFF, V3(-0.15, P.Y + 2.75, P.Z + 0.4) },
	}
	local at: Vector3 = track(keys, t)
	pose = mix(first, play(RISE, t), ease(t / 0.16))
	if t > PUSH then -- разгоняется ногой, а не срывается с места
		local u = (t - PUSH) / (OFF - PUSH)
		at += V3(0, 0.9, 1.1) * u * u
	end
	local pitch = track({ { 0.05, 0 }, { 0.3, -0.05 }, { 0.45, 0.08 }, { 0.6, -0.15 }, { 0.74, -0.35 }, { OFF, -0.75 } }, t)
	local wobble = sin(t * 17) * gate(t, 0.2, 0.5, 0.15, 0.1)
	last = sled * CFrame.new(at) * A(0, pi, 0) * A(pitch, 0, 0.12 * wobble - on.s.vx / 260 * ease(t / 0.3))
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	local up = sled.UpVector
	if t > 0.05 and t < 0.72 then
		Kit.hold(scene, "LF", "deck", sled * F, { up = up, soft = 0.17, lift = 0.6, free = t < 0.3 })
	end
	if t > 0.13 and t < 0.54 then
		Kit.hold(scene, "RF", "deck", sled * right, { up = up, soft = 0.17, lift = 0.6, free = t < 0.32 })
	elseif t >= 0.54 and t < OFF - 0.01 then
		Kit.hold(scene, "RF", "edge", sled * step, { up = sled:VectorToWorldSpace(V3(0, 0.88, 0.47)), soft = 0.15, lift = 0.5, free = t < 0.68 })
	end
	last = Kit.limbs(scene, last)
	if once("up", 0.05) then
		Sound.play("snow_out", 1.1, loud(0.8))
	end
	if once("tread", 0.69) then -- сани просели под толчковой
		party.dipV -= 13
		party.noseV += 0.5
		Sound.play("step", 1.5, loud(0.5))
	end
end

---------------------------------------------------------------------------
-- Морда
---------------------------------------------------------------------------
local function head(): CFrame
	return rig:node(if rig.id == "toxic_hydra" then "HeadA" elseif rig.id == "candy_kraken" then "Mantle" else "Head")
end
-- То же место на теле, но зеркально, если у каюра хранитель бежит с другой стороны.
local flip = false
local OTHER = { LH = "RH", RH = "LH", LF = "RF", RF = "LF" }
local function bone(name: string): CFrame
	local a, b, c = string.match(name, "^(.-)([LR])(%d*)$")
	return rig:node(if flip and a then `{a}{if b == "L" then "R" else "L"}{c}` else name)
end
local function there(v: Vector3): Vector3
	return if flip then V3(-v.X, v.Y, v.Z) else v
end
-- Где тело, когда держится за своё место: way.hold.at.
local function stuck(q: number): CFrame
	local hold, K = way.hold :: any, rig.height / 30
	local list = hold.at
	local i = 1
	while i < #list - 1 and q > list[i + 1].q do
		i += 1
	end
	local function put(key: any): CFrame
		local x, y, z, a, b, c, d, e, f, g, h, j = key.cf:GetComponents()
		return bone(key.node) * (if flip then CFrame.new(-x * K, y * K, z * K, a, -b, -c, -d, e, f, -g, h, j) else CFrame.new(x * K, y * K, z * K) * key.cf.Rotation)
	end
	return put(list[i]):Lerp(put(list[i + 1]), ease((q - list[i].q) / (list[i + 1].q - list[i].q)))
end
local function mirror(p: Film.Flat): Film.Flat
	if not flip then
		return p
	end
	local out = table.clone(p)
	for i = 1, 9, 2 do
		out[i], out[i + 1] = p[i + 1], p[i]
	end
	out[13], out[14] = -p[13], -p[14]
	return out
end
local function ahead(): CFrame -- куда он бежит, без рывков самой морды
	return Path.frame(Guard.d, Guard.x) * A(0, Guard.turn * Guard.side, 0)
end
-- Тело, прижатое грудью к морде: строка i из FACE. lift: на сколько отошло.
local function spot(i: number, lift: number): CFrame
	local f, K = face[i], rig.height / 30
	local back, up = f[3].Unit, f[2]
	up = (up - back * up:Dot(back)).Unit
	return CFrame.fromMatrix(f[1] * K + back * lift, up:Cross(back), up, back)
end
local HALF = 0.6 -- от спины до груди пополам
-- Где он на морде в осях головы: сползает сам, всё быстрее, потом подтягивается.
local function clung(q: number): (CFrame, number, number)
	local slide, climb = clamp((q - 0.1) / (SLID - 0.1), 0, 1) ^ 2, ease((q - CLIMB - 0.04) / 0.3)
	local press = -0.12 * exp(-14 * q) * cos(26 * q)
	return spot(1, HALF + press):Lerp(spot(2, HALF + 0.1), slide):Lerp(spot(3, HALF + 0.05), climb), slide, climb
end

-- Куда он влетает.
local function target(): CFrame
	return if way.hold then stuck(0) else head() * spot(1, HALF)
end

local function fly(dt: number)
	local T = hit - OFF
	local w = t - OFF
	local u = clamp(w / T, 0, 1)
	-- Сани под ним рулят, а он летит, откуда прыгнул. Морда на бегу скачет: целится в её среднее место, точно ложится под конец.
	local run = Path.frame(Guard.d, Guard.x)
	local goal = target()
	local mark = run:PointToObjectSpace(goal.Position)
	local a, b = Path.frame(on.s.d) * launch, run * (aim or mark):Lerp(mark, ease((u - 0.6) / 0.4))
	local p = Kit.arc(a, b, u, G * T * T / 8)
	local rest = hit - t -- до удара
	pose = mix(play(RISE, 1), SWAN, ease(w / 0.16))
	pose = mix(mix(pose, OPEN, ease((0.3 - rest) / 0.14)), SPLAT, ease((0.1 - rest) / 0.1))
	local kick = 0.13 * sin(t * 24) * gate(w, 0.14, T - 0.25, 0.08, 0.1) -- ноги дорабатывают
	pose[1] += kick
	pose[2] -= kick
	pose[5] += 0.12 * sin(t * 13)
	pose[6] += 0.12 * sin(t * 13 + 1.2)
	local flight = CFrame.lookAt(p, V3(b.X, p.Y, b.Z)) * A(track({ { 0, -0.75 }, { 0.14, -1.25 }, { 0.5, -1.35 }, { 1, -1.45 } }, u), 0, 0.16 * sin(pi * u))
	last = CFrame.new(p) * flight.Rotation:Lerp(goal.Rotation, ease((0.2 - rest) / 0.2))
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	last = Kit.limbs(scene, last)
end

-- Хранитель вот-вот ударит: оттолкнулся и поджал ноги, удар проходит под ним. over: над каким местом головы, w: сколько уже летит.
local function dodge(w: number, over: Vector3, dt: number)
	local run, K = ahead(), rig.height / 30
	perch = perch or run:ToObjectSpace(last)
	local p = perch :: CFrame
	local to = run:PointToObjectSpace(head() * (over * K)) -- держится над мордой, куда бы она ни дёрнулась
	last = run * CFrame.new(p.Position:Lerp(to, ease(w / 0.16)) + V3(0, 5.2 * K * ease(w / 0.18), 0)) * p.Rotation:Lerp(A(0.15, pi, 0), ease(w / 0.2))
	pose = mix(pose, TUCK, ease(w / 0.14))
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	last = Kit.limbs(scene, last)
end

-- Держится, как сказано в way.hold: тело едет по своим местам, руки и ноги на опорах, болтается от рывков головы.
local function grab(dt: number)
	local q, K = t - hit, rig.height / 30
	local hold: any = way.hold
	pose = mirror(play(hold.rows, q))
	local move = hold.move :: ((Film.Flat, number, number) -> ())?
	local free = hold.free :: ((number, (string) -> CFrame, number, CFrame, number) -> CFrame?)?
	if move then
		move(pose, q, t)
	end
	local w = q - way.fall + DODGE
	if hold.over and w > 0 then
		dodge(w, there(hold.over), dt)
		return
	end
	local body = stuck(q)
	local far = if free then free(q, bone, K, ahead(), if flip then -1 else 1) else nil
	if far then
		loosed = loosed or q
		body = body:Lerp(far, ease((q - loosed :: number) / 0.14)) -- отлепляют не рывком
	end
	local grip, n = Vector3.zero, 0
	local list = {}
	for _, g in hold.grips do
		if q >= g.from and q < g.to then
			local at = bone(g.node) * (there(g.at) * K)
			table.insert(list, { g = g, at = at })
			if string.sub(g.limb, 2) == "H" then
				grip, n = grip + at, n + 1
			end
		end
	end
	local p = Path.frame(Guard.d, Guard.x):PointToObjectSpace(body.Position)
	local v = if was and dt > 0 then (p - was :: Vector3) / dt else Vector3.zero
	was = p
	local loose = track(hold.loose, q)
	local side = clamp(Sway.step(swing, dt, v.X, 0.045, 10, 0.2), -1.2, 1.2) * loose
	local peel = clamp(Sway.step(bob, dt, v.Y, 0.012, 11, 0.25), -0.15, 0.6) * loose
	local pivot = CFrame.new(if n > 0 then grip / n else body * V3(0, 1.5, 0)) * body.Rotation
	last = pivot * A(-max(0, peel), 0, side) * pivot:ToObjectSpace(body)
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	for _, x in list do
		local g = x.g
		local limb = if flip then OTHER[g.limb] else g.limb
		Kit.hold(scene, limb, g.node .. tostring(g.at), x.at, { up = if g.up then bone(g.node):VectorToWorldSpace(there(g.up)) else nil, soft = if q < 0.12 then 0.05 else 0.12, lift = 0.4, free = g.free } :: any)
	end
	last = Kit.limbs(scene, last)
end

local function hang(dt: number)
	local q, K, base = t - hit, rig.height / 30, head()
	local body, slide, climb = clung(q)
	local blind = gate(q, SLAP + 0.04, way.fall, 0.12, 0.05)
	-- Голову дёргает, тело отстаёт: качается вокруг кистей.
	local p = Path.frame(Guard.d, Guard.x):PointToObjectSpace(Kit.nose(rig).Position)
	local v = if was and dt > 0 then (p - was :: Vector3) / dt else Vector3.zero
	was = p
	local loose = max(slide * (1 - climb), ease((q - SLAP - 0.14) / 0.16))
	local side = clamp(Sway.step(swing, dt, v.X, 0.045, 10, 0.2), -1.2, 1.2) * (0.35 + 0.65 * loose)
	local peel = clamp(Sway.step(bob, dt, v.Y, 0.012, 11, 0.25), -0.15, 0.5) * loose + 0.6 * Kit.shock(q, SLID, 5, 13) + 0.1 * loose + 0.3 * ease((q - way.fall + 0.22) / 0.16)
	local hands: { Vector3 } = {}
	for i = 4, 5 do
		hands[i] = (face[1][i] + face[1][3] * 0.25):Lerp(face[2][i] + face[2][3] * 0.15, slide) * K
	end
	local grip = (hands[4]:Lerp(hands[5], 0.5)):Lerp((if face.side < 0 then face[3][5] else face[3][4]) * K, climb)
	local pivot = CFrame.new(grip) * body.Rotation
	body = pivot * A(-max(0, peel), 0, side) * pivot:ToObjectSpace(body)
	last = base * body
	local drop = if way.act then 0 else ease((q - way.fall + 0.28) / 0.14)
	pose = mix(SPLAT, DROOP, ease((q - 0.1) / 0.24))
	pose = mix(mix(pose, CLING, climb), FLAG, drop)
	if face.side > 0 then -- закрывает левой
		local other = mix(CLING, FLAG, drop)
		for i = 1, 9, 2 do
			other[i], other[i + 1] = other[i + 1], other[i]
		end
		other[13], other[14] = -other[13], -other[14]
		pose = mix(mix(SPLAT, DROOP, ease((q - 0.1) / 0.24)), other, climb)
	end
	local w = q - way.fall + DODGE
	if way.act and w > 0 then
		dodge(w, face[3][1] + face[3][3].Unit * 1.4, dt)
		return
	end
	-- Ноги: их занесло, скребут по морде, болтаются.
	local run = t * 21
	local scrape, dangle = gate(q, SLID + 0.04, SLAP - 0.08, 0.08, 0.1), ease((q - SLAP - 0.1) / 0.2)
	pose[1] += scrape * 0.65 * sin(run) + dangle * 0.8 * sin(t * 16) - 0.6 * Kit.shock(q, SLID, 6, 15)
	pose[2] -= scrape * 0.65 * sin(run) + dangle * 0.8 * sin(t * 16) + 0.8 * Kit.shock(q, SLID, 6, 15)
	pose[3] += scrape * (0.5 + 0.5 * cos(run))
	pose[4] += scrape * (0.5 - 0.5 * cos(run))
	pose[12] += 0.2 * sin(t * 15) * blind
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	local cover, hold = if face.side < 0 then "RH" else "LH", if face.side < 0 then "LH" else "RH"
	local function at(limb: string): Vector3
		return hands[if limb == "RH" then 4 else 5]
	end
	if q < way.fall - 0.03 then
		Kit.hold(scene, hold, if q < CLIMB then "a" else "b", base * (if q < CLIMB then at(hold) else (face[3][if hold == "RH" then 4 else 5] + face[3][3] * 0.15) * K), { soft = if q < 0.1 then 0.05 else 0.13, lift = 0.4 })
	end
	if q < SLAP - 0.17 then
		Kit.hold(scene, cover, "a", base * at(cover), { soft = if q < 0.1 then 0.05 else 0.13, free = q > CLIMB })
	elseif q < way.fall - 0.22 then
		-- Хлопает по глазу и прихлопывает ещё раз.
		Kit.hold(scene, cover, "eye", base * (face.eye * K + body.LookVector * -(0.25 + 0.6 * (1 - ease((q - SLAP + 0.1) / 0.1)) + 0.5 * Kit.kick(q, SLAP + 0.14, 16))), { soft = 0.14, lift = 0.9, free = true })
	end
	last = Kit.limbs(scene, last)
end

---------------------------------------------------------------------------
-- Сбросил
---------------------------------------------------------------------------
local HEAD = CFrame.new(0, 1.9, 0) * A(0, pi, 0) * A(3 * pi, 0, 0) -- воткнулся головой
local DEEP = 1 -- ушёл в кучу по пояс
-- Конец у каждого свой. turn: на сколько перевернулся к земле, high: где середина тела в миг касания, pop: вылетел из кучи, sat: сел.
-- run: поза и место тела, cap: где шапка из снега, пока её видно.
type Fin = { turn: number, high: number, pop: number, sat: number, run: (number, number) -> (), cap: (number) -> CFrame?, from: Vector3?, thud: number? } -- from: коснулся земли не у кучи, доехал до неё к thud
local FIN: { [string]: Fin } = {}
local fin: Fin
local pace, foeD = 0, 0 -- как быстро бежит хранитель
local function release()
	throw, leave, held = t, last, pose
	-- Подбросило высоко и назад: хранитель пробегает под ним. Дальше только тяжесть.
	local high = rig.height
	local d0 = ground(leave.Position)
	local at = Path.frame(d0, 0):PointToObjectSpace(leave.Position)
	local rise = max(0.85 * high, 1.8 * high - at.Y)
	local up = math.sqrt(2 * G * rise)
	toss = (up + math.sqrt(2 * G * (at.Y + rise - fin.high))) / G
	local d = d0 + (pace + (way.toss or -0.8) * high) * toss
	local hill = Hills.at(d)
	if hill and d > hill.lip - 8 and d < hill.land + 8 then
		d = hill.land + 10 -- над обрывом дороги нет
	end
	off = face.side
	local x = clamp(at.X + 11 * off, -21, 21)
	land = Path.frame(d, x)
	path = { d = d0, x = at.X, y = at.Y, d2 = d, x2 = x, up = up }
	zone = Zones.indexAt(d)
	lump("heap", 1.28)
	lump("cap", 0.86)
	if on.watch then
		local back = ground(leave.Position) - 40
		TrackView.open(back, d + 60)
		TrackView.fill(back, d + 60)
		TrackView.sweep(back, d + 40, x + 30 * off, 16)
	end
	Sound.play("bo_fly", 1.25, loud(1))
	Sound.play("near", 0.7)
end
local function tumble(dt: number)
	local u = clamp((t - throw) / toss, 0, 1)
	local w = u * toss
	local out = 8 * sin(pi * u) + (if way.trip then 6 * ease(w / 0.12) * (1 - u) else 0) -- мимо морды
	local road = Path.frame(path.d + (path.d2 - path.d) * u + out, path.x + (path.x2 - path.x) * u)
	local high = path.y + path.up * w - G / 2 * w * w
	local spin = land.Rotation * A(0, pi + 0.5 * sin(pi * u), 0) * A(track(TURN, u) * fin.turn / (3 * pi), 0, 0) * A(0, 0.5 * sin(2 * pi * u), 0)
	pose = mix(held, play(AIR, u), ease(w / 0.12))
	if fin.from then
		road += land:VectorToWorldSpace((fin.from :: Vector3) * V3(off, 1, 1)) * u
	end
	last = CFrame.new(road * V3(0, high, 0)) * leave.Rotation:Lerp(spin, ease(u / 0.12))
	Film.put(on.who, pose, nil, last)
	scene.dt = dt
	last = Kit.limbs(scene, last)
	if once("puff" .. math.floor((t - throw) / 0.09), 0) then
		Soil.puff(zone, last.Position, 0.45)
	end
end
-- Торчит ногами вверх, выдёргивает голову, садится в шапке, стряхивает её и машет кулаком вслед.
local function after(q: number)
	local kick, stop = sin(q * 21), exp(-7 * q)
	local legs = flat({
		hip = { 0.2 + 0.95 * kick + 0.7 * stop, 0.15 - 0.95 * kick + 0.7 * stop }, knee = { 0.7 + 0.65 * sin(q * 21 + 0.9), 0.7 - 0.65 * sin(q * 21 + 0.9) },
		arm = { 2, 2 }, folds = { 0.9, 0.9 }, wide = { 0.95, 0.95 }, lean = 0.2 * stop, neck = -0.3,
	})
	local inside = land * CFrame.new(0, -DEEP * ease(q / 0.05) - 0.5 * exp(-9 * q) * cos(17 * q), 0) * HEAD * A(0.1 * sin(q * 9), 0, 0.08 * sin(q * 13))
	local k = clamp((q - POP) / (SAT - POP), 0, 1)
	local rest = max(0, q - SAT)
	local seat = land * CFrame.new(0, 1.75 - 0.4 * exp(-9 * rest) * cos(17 * rest), 0.3) * A(0, -1.05 * off, 0)
	local shake = gate(q, SAT + 0.08, SAT + 0.26, 0.06, 0.08)
	local up = mix(SIT, WON, ease((q - SAT - 0.26) / 0.16))
	if off < 0 then -- поднимает дальнюю от камеры руку: ближняя закрыла бы лицо
		up[5], up[6] = up[6], up[5]
	end
	up[13] = up[13] * off + 0.55 * sin(q * 38) * shake
	up[if off < 0 then 5 else 6] += 0.3 * sin(q * 17) * ease((q - SAT - 0.4) / 0.1)
	up[12] += 0.12 * exp(-3 * rest) * sin(rest * 16)
	pose = mix(legs, up, ease(k))
	last = CFrame.new(Kit.arc(inside.Position, seat.Position, k, G * (SAT - POP) ^ 2 / 8)) * (seat.Rotation * A(pi * (1 - ease(k)), 0, 0))
	if k == 0 then
		last = inside
	end
	Film.put(on.who, pose, nil, last)
end
local function crown(): CFrame -- шапка на голове
	local _, _, top = Kit.joints(on.who, last)
	return top * CFrame.new(0.03, 0.42, 0.05)
end
FIN.head = {
	turn = 3 * pi, high = 1.9, pop = POP, sat = SAT, run = after,
	cap = function(q: number): CFrame?
		local at, gone = crown(), q - SAT - 0.12 -- слетает с головы набок
		if q < POP or gone > 0.45 then
			return nil
		end
		return if gone > 0 then CFrame.new(land.Rotation * V3(-13 * off, 15 - 45 * gone, -5) * gone) * at * A(0, 0, -9 * gone * off) else at
	end,
}
-- Шлёпнулся спиной, куча подбросила, сел. Сверху на голову падает ком, как шляпка гриба; приподнимает её: здрасьте.
FIN.back = {
	turn = 2.5 * pi, high = 1.5, pop = 0.07, sat = 0.52,
	run = function(q: number)
		local k, rest = clamp((q - 0.07) / 0.45, 0, 1), max(0, q - 0.52)
		local bonk = Kit.kick(q, 0.8, 7)
		local a, b = land * V3(0, 1.5 - 0.5 * ease(q / 0.05), 0), land * V3(0, 1.75 - 0.4 * exp(-9 * rest) * cos(17 * rest) - 0.35 * bonk, 0.3)
		local yaw = (pi - (pi + 1.05 * off) * ease(k))
		last = CFrame.new(Kit.arc(a, b, k, G * 0.45 * 0.45 / 8)) * land.Rotation * A(0, yaw, 0) * A(pi / 2 * (1 - ease(k / 0.85)), 0, 0.1 * bonk)
		local up = mix(SIT, WON, ease((q - 1.0) / 0.12))
		if off < 0 then
			up[5], up[6] = up[6], up[5]
		end
		up[12] += 0.5 * gate(q, 0.6, 0.76, 0.1, 0.05) - 0.6 * bonk -- глянул вверх, получил по макушке
		up[if off < 0 then 5 else 6] += 0.25 * sin(q * 16) * ease((q - 1.08) / 0.1)
		pose = mix(Kit.flail(q, 0.8), up, ease((k - 0.4) / 0.6))
		Film.put(on.who, pose, nil, last)
	end,
	cap = function(q: number): CFrame?
		if q < 0.12 then
			return nil
		end
		local at = crown()
		local fall = max(0, 0.8 - q)
		local lift = ease((q - 1.0) / 0.12)
		if lift > 0 then
			local hand = Kit.ends(on.who, if off < 0 then "LH" else "RH")
			return at:Lerp(at.Rotation + (hand or at.Position), lift)
		end
		return CFrame.new(0, 40 * fall - 62 * fall * fall + (if fall > 0 then 4 * fall else 0), 0) * at * A(9 * fall, 0, 5 * fall)
	end,
}
-- Сидит в куче, повернувшись к камере. rest: сколько уже сидит, wave: поднял руку.
local function seat(rest: number, wave: number, y: number?): (CFrame, Film.Flat)
	local up = mix(SIT, WON, wave)
	if off < 0 then
		up[5], up[6] = up[6], up[5]
	end
	up[12] += 0.12 * exp(-3 * rest) * sin(rest * 16) + 0.05 * sin(rest * 5)
	local puff = 0.09 * sin(rest * 5) * ease(rest / 0.3) -- отдувается
	up[5] += puff
	up[6] += puff
	up[11] += puff
	up[13] += 0.2 * sin(rest * 3.5)
	return land * CFrame.new(0, (y or 1.75) - 0.4 * exp(-9 * rest) * cos(17 * rest), 0.3) * A(0, -1.05 * off, 0), up
end
-- Воткнулся ногами по пояс. На подбородке клок, как борода лешего; поглаживает её и трясёт кулаком.
FIN.deep = {
	turn = 2 * pi, high = 2.6, pop = 0.02, sat = 0.3,
	run = function(q: number)
		local dip = 2.6 - 1.7 * ease(q / 0.08) + 0.35 * Kit.shock(q, 0.08, 6, 16)
		local at, up = seat(max(0, q - 0.1), 0)
		local stroke, shake = gate(q, 0.45, 0.95, 0.12, 0.1), ease((q - 0.95) / 0.12)
		local hand = if off < 0 then 5 else 6
		up[1], up[2], up[3], up[4] = 0.15, 0.05, 0.1, 0.2
		up[hand] = 0.1 + 1.75 * stroke + 3 * shake + 0.3 * shake * sin(q * 24)
		up[hand + 2] = 0.3 + (1.75 + 0.25 * sin(q * 20)) * stroke
		up[11] = 0.3 * Kit.kick(q, 0.02, 6)
		up[12] += 0.25 * stroke
		pose = mix(Kit.flail(q, 0.8), up, ease(q / 0.2))
		last = CFrame.new(at.Position.X, land.Position.Y + dip, at.Position.Z) * at.Rotation
		Film.put(on.who, pose, nil, last)
	end,
	cap = function(q: number): CFrame?
		local _, _, top = Kit.joints(on.who, last)
		return if q > 0.1 then top * CFrame.new(0, -0.8, -0.5) * A(pi - 0.25, 0, 0) else nil
	end,
}
-- Шлёпнулся пузом, раскрутился на спине, как шайба, и доехал до сугроба. Из него торчит рука: всё хорошо.
FIN.slide = {
	turn = 1.5 * pi, high = 0.9, pop = 0.02, sat = 0.62, from = V3(-15, 0, -3), thud = 0.46,
	run = function(q: number)
		local u = clamp(q / 0.46, 0, 1)
		local go = 1 - (1 - u) ^ 1.6
		local rest = max(0, q - 0.46)
		local at, up = seat(rest, ease((q - 0.72) / 0.14), 1.5)
		local from = land * ((FIN.slide.from :: Vector3) * V3(off, 1, 1) + V3(0, 0.9 + 0.8 * sin(pi * clamp(q / 0.16, 0, 1)), 0))
		local lie = CFrame.new(from:Lerp(land * V3(0, 0.95, 0.3), go)) * land.Rotation * A(0, pi + 9 * u * off, 0) * A(-pi / 2, 0, 0)
		pose = mix(mix(Kit.flail(q, 0.5), OPEN, 0.6), up, ease(rest / 0.16))
		last = lie:Lerp(at, ease(rest / 0.16))
		Film.put(on.who, pose, nil, last)
		if q < 0.44 and once("ice" .. math.floor(q / 0.06), 0) then
			Soil.puff(zone, last.Position, 0.5)
		end
	end,
	cap = function(q: number): CFrame?
		return if q > 0.5 then crown() else nil
	end,
}
-- Ушёл в песок с головой. Высунулась рука, пошарила, потом голова: выплюнул песок.
FIN.bury = {
	turn = 2 * pi, high = 2.2, pop = 0.74, sat = 0.86,
	run = function(q: number)
		local up = ease((q - 0.24) / 0.12)
		local out = ease((q - 0.74) / 0.1)
		local at, sit = seat(max(0, q - 0.84), 0)
		local grope = gate(q, 0.42, 0.72, 0.06, 0.06)
		local hand = if off < 0 then 5 else 6
		local reach = flat({ hip = { 0.1, 0.1 }, knee = { 0.2, 0.2 }, arm = { 0.2, 0.2 }, folds = { 0.3, 0.3 }, wide = { 0.2, 0.2 }, neck = 0.2 })
		reach[hand] = 3.1 + 0.35 * grope * sin(q * 26)
		reach[hand + 4] = 0.15 + 0.5 * grope * cos(q * 21)
		sit[hand] = 2.6 * (1 - ease((q - 0.9) / 0.2)) + 0.3
		local spit = Kit.kick(q, 0.98, 8)
		sit[12] += 0.45 * gate(q, 0.86, 0.97, 0.06, 0.03) - 0.5 * spit
		sit[13] = 0.45 * sin(q * 36) * gate(q, 1.12, 1.3, 0.05, 0.06)
		pose = mix(mix(Kit.flail(q, 0.8), reach, ease(q / 0.12)), sit, out)
		local y = 2.2 - 6.2 * ease(q / 0.13) + 3.7 * up + 1.2 * out + 0.3 * Kit.shock(q, 0.84, 7, 15)
		last = CFrame.new(at.Position.X, land.Position.Y + y, at.Position.Z) * at.Rotation
		Film.put(on.who, pose, nil, last)
		if q > 0.98 and once("spit", 0) then
			local _, _, top = Kit.joints(on.who, last)
			chunks(top * V3(0, -0.2, -0.8), 5, 14, 0.5, land.Position.Y)
		end
	end,
	cap = function(q: number): CFrame?
		return if q > 0.76 and q < 1.14 then crown() else nil
	end,
}
-- Отскочил от крема раз, другой, сел, и голова кружится.
FIN.bounce = {
	turn = 2 * pi, high = 1.6, pop = 0.06, sat = 0.86,
	run = function(q: number)
		local a, b = 0.46, 0.28
		local high = if q < 0.06 then 0 elseif q < 0.06 + a then 4 * 1.0 * G * a * a / 8 * ((q - 0.06) / a) * (1 - (q - 0.06) / a) elseif q < 0.06 + a + b then G * b * b / 2 * ((q - 0.06 - a) / b) * (1 - (q - 0.06 - a) / b) else 0
		local rest = max(0, q - 0.06 - a - b)
		local at, up = seat(rest, 0)
		local dizzy = ease(rest / 0.15)
		up[11] += 0.22 * dizzy * sin(q * 9)
		up[12] += 0.3 * dizzy * sin(q * 9 + 1.6)
		up[13] += 0.5 * dizzy * sin(q * 9)
		pose = mix(Kit.flail(q, 0.6), up, ease((q - 0.5) / 0.3))
		pose[1] += 0.4 * Kit.kick(q, 0.52, 9)
		pose[2] += 0.4 * Kit.kick(q, 0.52, 9)
		last = CFrame.new(0, high, 0) * at * A(0, (pi + 1.05 * off) * (1 - ease(q / 0.5)), 0.14 * dizzy * sin(q * 9))
		Film.put(on.who, pose, nil, last)
	end,
	cap = function(q: number): CFrame?
		return if q > 0.1 then crown() * CFrame.new(0, 0.9 * Kit.kick(q, 0.52, 9), 0) else nil
	end,
}
-- Сел, а сзади дымится. Подскочил, схватился и плюхнулся обратно: пшш, хорошо.
FIN.hot = {
	turn = 2 * pi, high = 1.7, pop = 0.2, sat = 0.78,
	run = function(q: number)
		local u = clamp((q - 0.22) / 0.52, 0, 1)
		local rest = max(0, q - 0.74)
		local at, up = seat(if q < 0.22 then q else rest, 0)
		local relief = ease((rest - 0.16) / 0.2)
		up[12] += 0.55 * relief
		up[11] -= 0.3 * relief
		up[5], up[6] = up[5] - 0.5 * relief, up[6] - 0.5 * relief
		local yelp = flat({ hip = { 0.9 + 0.7 * sin(q * 30), 0.9 - 0.7 * sin(q * 30) }, knee = { 1.3, 1.3 }, arm = { -0.85, -0.85 }, folds = { 0.9, 0.9 }, wide = { 0.1, 0.1 }, lean = -0.3, neck = 0.45 })
		local fly = gate(q, 0.2, 0.68, 0.06, 0.1)
		pose = mix(mix(Kit.flail(q, 0.6), up, ease(q / 0.12)), yelp, fly)
		last = CFrame.new(0, G * 0.52 * 0.52 / 2 * u * (1 - u), 0) * at * A(0, 2 * pi * ease(u) + (pi + 1.05 * off) * (1 - ease(q / 0.18)), 0)
		Film.put(on.who, pose, nil, last)
		if q < 0.74 and once("smoke" .. math.floor(q / 0.05), 0) then
			Fx.burst(CFrame.new(last * V3(0, -1.1, 0.7)), 3, { color = Color3.fromRGB(70, 60, 60), size = 1.1, life = 0.6, speed = 6, smoke = true })
		elseif q > 0.76 and once("steam", 0) then
			Fx.burst(CFrame.new(last * V3(0, -0.6, 0)), 22, { color = Color3.new(1, 1, 1), size = 2, life = 0.9, speed = 17, smoke = true })
			Sound.play("snow_out", 1.5, loud(1))
		end
	end,
	cap = function(q: number): CFrame?
		return if q > 0.8 then crown() else nil
	end,
}
-- У самой земли тяжесть отпустила: висит и гребёт, как пловец. Посмотрел в камеру, и она вернулась.
FIN.hover = {
	turn = 1.5 * pi, high = 4.4, pop = 0.02, sat = 1.0, thud = 0.72,
	run = function(q: number)
		local w = max(0, q - 0.55)
		local rest = max(0, q - 0.74)
		local swim = flat({ hip = { 0.1 + 0.4 * sin(q * 20), 0.1 - 0.4 * sin(q * 20) }, knee = { 0.4, 0.4 }, arm = { 1.6 + 1.1 * sin(q * 14), 1.6 - 1.1 * sin(q * 14) }, folds = { 0.3, 0.3 }, wide = { 0.8, 0.8 }, lean = -0.3, neck = 0.6, turn = -0.9 * off * gate(q, 0.36, 1, 0.1) })
		local at, up = seat(max(0, q - 1.0), ease((q - 1.12) / 0.12))
		local y = if q < 0.55 then 4.4 - 1.1 * exp(-7 * q) * sin(9 * q) + 0.35 * ease(q / 0.3) * sin(q * 9) else max(1.0, 4.4 - G / 2 * w * w)
		local lie = land * CFrame.new(0, y, 0.3) * A(0, pi, 0) * A(-pi / 2 + 0.15, 0, 0)
		local back = ease((rest - 0.12) / 0.16)
		pose = mix(mix(swim, OPEN, ease(w / 0.08)), up, back)
		last = lie:Lerp(at, back)
		Film.put(on.who, pose, nil, last)
	end,
	cap = function(q: number): CFrame?
		return if q > 0.9 then crown() else nil
	end,
}
local function drift(q: number)
	if #pile == 0 then
		return
	end
	q -= fin.thud or 0
	-- Невысокий намёт ждёт его на дороге: видно, куда летит. От удара он вспухает.
	local k = 0.62 + 0.38 * ease((q + 0.02) / 0.09)
	local tall = k * (1 + 0.35 * exp(-10 * max(q, 0)) * sin(24 * max(q, 0)) - 0.12 * ease((q + (fin.thud or 0) - fin.sat) / 0.1))
	local heap, cap = pile[1], pile[2]
	heap.part.Size = heap.size * V3(max(k, 0.02), max(tall, 0.02), max(k, 0.02))
	heap.part.CFrame = land * (if k > 0 then A(0, if off < 0 then pi else 0.1, 0) * CFrame.new(heap.mid * V3(k, tall, k)) else CFrame.new(0, -50, 0))
	local at = if q > 0 then fin.cap(q + (fin.thud or 0)) else nil
	cap.part.CFrame = if at then at * CFrame.new(cap.mid) else CFrame.new(0, -50, 0)
	if q > -0.02 then
		Trace.bowl(land.Position, land.LookVector, ease((q + 0.02) / 0.09))
	end
end

---------------------------------------------------------------------------
-- Хранитель: увидел летящего, получил в морду, ослеп, мотает головой, клюёт вниз и вскидывает
---------------------------------------------------------------------------
-- От какой точки считаются пути лап, шей и щупалец.
local function strike(): CFrame
	local K, mark = rig.height / 30, way.mark
	return ahead().Rotation + (if mark then bone(mark.node) * (there(mark.at) * K) else head() * ((face[3][1] - face[3][2].Unit * 3.4) * K))
end
function Fling.pose(who: Rig.Rig, o: any)
	if not on or who ~= rig or t < OFF then
		return
	end
	local q, s = t - hit, -face.side
	if q > -0.05 and q < way.fall + 0.3 then
		rig.anim.gaze = nil -- смотреть ему некуда: взгляд гасил бы рывки головы
	end
	local see = gate(q, -0.45, -0.03, 0.2, 0.05)
	local blow = if q < 0 then 0 else ease(q / 0.07) * exp(-3.2 * q) * cos(7 * q)
	local jerk = Kit.shock(q, SLID, 6, 15)
	local blind = gate(q, SLAP + 0.03, way.fall - 0.1, 0.1, 0.12)
	local wind, out = gate(q, way.fall - 0.24, way.fall - 0.1, 0.14, 0.07), gate(q, way.fall - 0.1, way.fall + 0.22, 0.1, 0.4) -- отрывается, когда голова уже наверху
	if way.act then
		wind, out = 0, 0
		if way.hold then
			blind, jerk, blow = 0, 0, blow * 0.6
		end
		if way.hold or throw < math.huge or q > way.fall - 0.52 then
			Foe.pose(rig, way.act, q - way.fall, if way.hold then (if flip then -1 else 1) else -face.side, strike(), o)
		end
	end
	if not on.watch then
		o.look -= 0.6 * gate(q, -0.25, way.fall + 0.1, 0.25, 0.2) * face.side -- каюру видно морду сбоку
	end
	o.head += 0.28 * see - 0.35 * blow - 0.16 * jerk - 0.4 * wind + 0.8 * out
	o.neck += 0.12 * see - 0.4 * blow - 0.12 * jerk - 0.34 * wind + 0.5 * out
	o.look += (0.85 * blow + 0.62 * sin(q * 18) * blind) * s
	o.tilt += (0.5 * blow + 0.36 * sin(q * 18 + 0.8) * blind) * s
	o.chestY += (0.35 * blow + 0.12 * sin(q * 10) * blind) * s
	o.roll += 0.14 * sin(q * 10 + 1) * blind * s
	o.pitch += -0.12 * blow - 0.09 * wind + 0.14 * out
	o.jaw -= 0.55 * see + 0.35 * jerk + 0.45 * blind + 0.6 * out
	o.ears -= 0.6 * max(blow, blind)
end

-- Глаза лезут на лоб, а от шлепка голова вминается в плечи и челюсть съезжает набок. После того, как встали кости.
local stare: { BasePart } = {}
local function gape()
	local q = t - hit - way.fall
	if #stare == 0 then
		if not way.stare or q < -DODGE or q > 0.4 then
			return
		end
		local glow = rig.model:FindFirstChild("GlowEye", true) :: BasePart?
		for i = 1, 4 do -- белок и зрачок на каждый глаз
			local ball = Instance.new("Part")
			ball.Shape, ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = Enum.PartType.Ball, true, false, false, false, false
			ball.Material = if i < 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			ball.Color = if i > 2 then Color3.fromRGB(16, 20, 40) elseif glow then glow.Color else Color3.new(1, 1, 1)
			ball.Parent = rig.model.Parent
			stare[i] = ball
		end
	end
	local K, base = rig.height / 30, head()
	local wide = ease((q + DODGE) / 0.1) * (1 - ease((q - (way.cross or 0.02)) / 0.06))
	local cross = if way.cross then ease(q / 0.05) else 0
	for i, ball in stare do
		local side = if i % 2 == 1 then 1 else -1
		local size = (if i < 3 then 2.7 else 1.15) * K * wide
		local out = V3(side * (0.25 * face.side * (1 - cross) - 0.75 * cross), 0.35 - 0.3 * cross, -1).Unit
		ball.Size = Vector3.one * max(size, 0.05)
		ball.CFrame = CFrame.new(base * (V3(face.eye.X * side, face.eye.Y, face.eye.Z) * K + out * (if i < 3 then 0.1 else 1.0) * K * wide)) * (if wide > 0 then CFrame.identity else CFrame.new(0, -500, 0))
	end
	local hurt = Kit.shock(q, 0, 7, 16) * K
	if way.stare and q > 0 and q < 0.8 then
		local nodes = rig.nodes :: any
		local top, jaw = nodes[rig.index[if rig.id == "toxic_hydra" then "HeadA" else "Head"]], rig.index[if rig.id == "toxic_hydra" then "JawA" else "Jaw"]
		top.rot = CFrame.new(0, -0.7 * hurt, 1.3 * hurt) * top.rot
		if jaw then
			nodes[jaw].rot = CFrame.new(1.1 * hurt * face.side, 0, 0.6 * hurt) * nodes[jaw].rot * A(0, 0, 0.25 * hurt * face.side)
		end
		rig:place(rig.root :: CFrame)
	end
end

---------------------------------------------------------------------------
-- Камера друга: сбоку на санях, следом за ним, вокруг морды, рядом в полёте и у кучи
---------------------------------------------------------------------------
local function frame(rows: any, q: number): { number }
	local a, b = rows[1], rows[1]
	for _, row in rows do
		a, b = b, row
		if row[1] > q then
			break
		end
	end
	local u = if b[1] > a[1] then ease((q - a[1]) / (b[1] - a[1])) else 1
	local out = {}
	for i = 2, 6 do
		out[i - 1] = (a[i] or 0) + ((b[i] or 0) - (a[i] or 0)) * u
	end
	return out
end
local function chase(dt: number): (CFrame, number)
	local K, s = rig.height / 30, on.s
	local hand = face.side -- с той стороны, где глаз
	local d = ground(last.Position)
	local axis = Path.frame(d).Rotation
	local body = last.Position
	local look, target, fov
	if t < throw then
		local go, k = ease((t - OFF + 0.1) / 0.45), ease((t - hit + 0.12) / 0.35)
		-- Сбоку от саней, чтобы видеть ноги, потом наискосок за летящим.
		local stand = body + axis * V3(10.5 * hand, 0.4, -3.8)
		local tail = body + axis * V3(6.8 * hand, 1.2, -6.5)
		look = stand:Lerp(tail, go)
		target = body:Lerp(V3(nose.X, math.min(nose.Y, body.Y + 0.6 * rig.height), nose.Z), 0.13 + 0.17 * go) + V3(0, 0.3 * go - 0.6, 0)
		fov = 62
		-- Сбоку и спереди от морды, но не впереди саней: иначе кадр закроет упряжка.
		local far = math.min(13.5 - 2 * ease((t - hit) / way.fall), s.d - ground(nose) - 9)
		local shot = if way.shot and hit < math.huge then frame(way.shot, t - hit) else { 0.6, 0, 0, 0, 0 }
		local aim, up, lift, back = shot[1], shot[2], shot[3], shot[4]
		look = look:Lerp(nose:Lerp(body, aim - 0.1) + axis * V3((8 + 0.4 * max(0, 12 - far) + 0.4 * back + shot[5]) * hand, 1.2 + lift, -(far + back + 2.5 * ease((t - hit - way.fall + 0.4) / 0.2)) * K), k)
		target = target:Lerp(nose:Lerp(body, aim) + axis * V3(0, up * K, 0), k)
		fov -= 8 * k
		local w = if way.stare then ease((t - hit - way.fall + DODGE + 0.12) / 0.16) else 0
		local high = if way.linger then 0 else 3.4 -- друг вот-вот взлетит: над мордой есть куда
		look = look:Lerp(nose + axis * V3(6.5 * hand, 0.5, -19 - high) * K, w) -- миг перед шлепком: морда целиком, друг над лапой
		target = target:Lerp(nose + axis * V3(0, high - 0.6, 0) * K, w)
	else
		local w, q = t - throw, t - throw - toss
		local fast, near = ease((w - (way.linger or 0)) / (if way.stare then 0.2 else 0.3)), ease((q + 0.55) / 0.35)
		-- Обходит его вокруг: наверху смотрит вперёд через друга, под ним бежит хранитель, вдали уходят сани.
		local a = 1.25 + 1.4 * ease((w - 0.25 - 0.4 * (way.trip or 0)) / 0.6)
		local side = body + axis * V3(14 * sin(a) * off, 2.5 * ease((w - 0.3) / 0.5) - 2, -14 * cos(a))
		local ahead = ease((w - 0.35) / 0.5)
		local tall = clamp(body.Y - land.Position.Y - 3, 0, 26) -- пока он высоко, в кадре и он, и ком под ним
		local first = if way.stare then nose + axis * V3(6.5 * hand, 0.5, if way.linger then -19 else -22.4) * K else nose:Lerp(body, 0.5) + axis * V3(8 * hand, 1.2, -18 * K)
		look = first:Lerp(side, fast):Lerp(land * V3((8.5 + 0.8 * tall - 1.5 * ease(q / 0.5)) * off, 3.6 + 0.2 * tall, 3.4 + 0.4 * tall), near)
		target = (if way.stare then nose + axis * V3(0, if way.linger then 0 else 3.4 * K, 0) else body):Lerp(body + axis * V3(-2 * ahead * off, -3 * fast - 4 * ahead, -9 * ahead), if way.stare then fast else 1):Lerp(land * V3(-1.2 * off, 2.6 + 0.4 * tall, -2.2), near)
		fov = 60
	end
	local floor = Path.frame(ground(look), 0).Position.Y + 1.6
	look = V3(look.X, max(look.Y, floor), look.Z)
	local want = CFrame.lookAt(look, target)
	if t >= throw then
		-- Камера спускается к куче раньше него: он всё равно остаётся в кадре.
		local p = want:PointToObjectSpace(body)
		local rise, room = math.atan2(p.Y, -p.Z), math.rad(fov / 2) * 0.7
		want *= A(rise - clamp(rise, -room, room), 0, 0)
	end
	local k = ease(t / 0.4)
	local base = Path.frame(s.d, s.x, s.y * 0.7)
	return (base * view.rel):Lerp(want, k), view.fov + (fov - view.fov) * k
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
function Fling.play(o: any)
	Fling.clear()
	on, t = o, 0
	table.clear(did)
	rig = Guard.rig :: Rig.Rig
	face = FACE[rig.id] or FACE.yeti_king
	flip = false
	if not o.watch and Guard.lead > 45 and o.s.x * Guard.side < -6 then
		Guard.cross(-Guard.side, o.s.x) -- с этого бока ему мешала бы дорога
	end
	if not o.watch and (if Guard.x > o.s.x then -1 else 1) ~= face.side then
		face, flip = other(face), true -- каюр смотрит с другого бока: друг закрывает ближний к нему глаз
	end
	deck = Pan.deck(o.party.sled.id)
	pose, first, last = o.pose, o.pose, o.who.root.CFrame
	from = o.party.frame:PointToObjectSpace(last.Position)
	swing, bob, was, aim = Sway.body(), Sway.body(), nil, nil
	perch, loosed = nil, nil
	hit, throw = math.huge, math.huge
	nose = Kit.nose(rig).Position
	way = WAY[rig.id] or { fall = 1.36 }
	fin = FIN[way.fin or "head"]
	if way.hold then
		local hold = way.hold :: any
		hold.rows = hold.rows or rows(hold.pose)
	end
	lag, pace, foeD = clamp(Guard.lead, 40, if o.watch then 56 else 90), o.s.v, Guard.d
	charge = if o.watch then nil else { lag, -6 }
	scene = { pal = o.who, dt = 0, mark = { turns = 4 }, stiff = true, easy = true, did = {} }
	local cam, s = Env.camera(), o.s
	if not o.watch then -- друг далеко и на тёмной морде: каюру его обводит контур
		local line = Instance.new("Highlight")
		line.FillTransparency, line.OutlineColor, line.DepthMode, line.Enabled = 1, Color3.new(1, 1, 1), Enum.HighlightDepthMode.Occluded, false
		line.Adornee = o.who.model
		line.Parent = o.who.model
		glow = line
		-- На телефоне контура может не быть, а друг мелкий: над ним имя.
		local body = (o.who.model :: Model):FindFirstChild("Head") :: BasePart?
		if o.name and body then
			tag = Ui.new("BillboardGui", { Name = "Friend", Size = UDim2.fromOffset(Ui.wide(o.name, 24) + 60, 50), StudsOffsetWorldSpace = V3(0, 3.6, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, AutoLocalize = false }, body)
			Ui.tag(tag, o.name, UDim2.fromScale(0.5, 0.5), 24, Ui.WHITE, Vector2.new(0.5, 0.5))
		end
	end
	view = { rel = Path.frame(s.d, s.x, s.y * 0.7):ToObjectSpace(cam.CFrame), fov = cam.FieldOfView }
end

-- Каждый кадр, когда сани и хранитель уже стоят на своих местах. Отдаёт true, когда сцена доиграна.
function Fling.update(dt: number): boolean
	if not on then
		return false
	end
	local real = dt
	if way.stare and t > hit + way.fall - SLOW - 0.01 and t < hit + way.fall - 0.01 then
		dt *= 0.3 -- главный миг: друг над лапой, лапа ещё не долетела
	elseif way.linger and t >= throw and t < throw + way.linger then
		dt *= 0.5 -- и сам удар: камера ещё на морде, друга над ней уже нет
	end
	t += dt
	if rig == Guard.rig then
		nose = nose:Lerp(Kit.nose(rig).Position, if t < 0.1 then 1 else 1 - exp(-real * 14))
	elseif throw == math.huge then
		release() -- на границе мира хранитель сменился: держаться больше не за что
	end
	-- Картинка: до удара хранитель держится рядом, от удара сбивается с бега, а сани уезжают.
	local v = on.s.v
	local gap = t - hit
	local run = if gap < 0 then 1 elseif charge and t < throw + 1.4 then 0.94 - 0.5 * ease((t - throw) / 0.35) - 0.4 * ease((t - throw - 0.4) / 0.4) elseif way.trip and t >= throw and t < throw + way.trip then 0 elseif way.act and gap > way.fall - 0.4 and t < throw + 0.25 then 0.25 elseif gap < 0.4 then 0.35 elseif t < throw then 0.8 elseif t < throw + 0.35 then 0.35 elseif t < throw + 0.9 * toss then 0.85 else 0.35
	lag += (1 - run) * v * real
	if charge and gap < 0 then
		lag = charge[1] + (charge[2] - charge[1]) * ease(t / 1.05)
	end
	Guard.drag = lag - on.s.lead
	if charge then
		Guard.flank = Fling.near()
		Guard.room = way.room or 14
		Guard.turn = TURNED * ease((t - 0.7) / 0.45) * (1 - ease((t - throw - 0.9) / 0.4))
	end
	if dt > 0 then
		pace += ((Guard.d - foeD) / real - pace) * (1 - exp(-dt * 10))
		foeD = Guard.d
	end
	if once("leap", OFF) then
		hit = OFF + clamp((target().Position - last.Position).Magnitude / 62, 0.6, 1.05)
		launch = Path.frame(on.s.d):PointToObjectSpace(last.Position)
		Soil.puff(Zones.indexAt(on.s.d), last.Position - V3(0, 2.5, 0), 1.2)
		on.party.dipV += 9
		Fx.shake(1.2)
		Sound.play("jump", 0.75)
		Sound.voice("pal", "effort")
	end
	if rig == Guard.rig then
		if way.hold and t > OFF then
			Foe.limbs(rig, way.act, t - hit - way.fall, if flip then -1 else 1, strike())
		end
		gape()
		if way.shut and rig.anim and t > hit + way.shut[1] and t < hit + way.shut[2] then
			rig.anim.blink = rig.anim.t -- Beast держит веки закрытыми, пока это время не прошло
		end
	end
	if on.watch and rig == Guard.rig and t > hit + 0.6 and once("clear", 0) then
		Giants.aside(on.s.d, 700) -- великан у дороги встал бы между камерой и летящим; сейчас она смотрит назад, пропажи не видно
	end
	if glow then
		glow.Enabled = t > OFF
	end
	if tag then
		tag.Enabled = t > OFF
	end
	if t < OFF then
		local mark = Path.frame(Guard.d, Guard.x):PointToObjectSpace(target().Position)
		mark = A(0, (if charge then TURNED - Guard.turn else 0) * Guard.side, 0) * mark
		aim = if aim then (aim :: Vector3):Lerp(mark, math.min(1, dt / t)) else mark -- среднее за разбег: морда скачет
		rise(dt)
	elseif throw < math.huge then
		local q = t - throw - toss
		if q < 0 then
			tumble(dt)
		else
			fin.run(q, dt)
			if once("down", 0) then
				Soil.puff(zone, (if fin.from then last.Position else land.Position + V3(0, 0.6, 0)), 1) -- у самой земли и невысоко: торчащие ноги облако не закрывает
				chunks((if fin.from then last.Position else land.Position) + V3(0, 1.5, 0), if fin.thud then 6 else 16, 34, 1.3, land.Position.Y)
				Sound.play("bo_fall", 1.3, loud(1))
				Fx.shake(if on.watch then 4 else 0)
			end
			if fin.thud and q > fin.thud and once("thud", 0) then
				Soil.puff(zone, land.Position + V3(0, 2, 0), 2)
				chunks(land.Position + V3(0, 1.5, 0), 14, 32, 1.2, land.Position.Y)
				Sound.play("bo_fall", 1.2, loud(1))
				Fx.shake(if on.watch then 3 else 0)
			end
			if q > fin.pop and once("pop", 0) then
				Soil.puff(zone, land.Position + V3(0, 2.5, 0), 1)
				chunks(land.Position + V3(0, 2, 0), 8, 22, 1, land.Position.Y)
				Sound.play("snow_out", 1, loud(1))
			end
		end
		drift(q)
	elseif t < hit then
		fly(dt)
	else
		if once("hit", hit) then
			local at = last.Position
			local k = if on.watch then 1 else 0.45 -- у каюра пыль меньше: она закрывала друга
			Fx.burst(CFrame.new(at), 26 * k // 1, { color = Color3.new(1, 1, 1), size = 2.6 * k * rig.height / 30, life = 0.5, speed = 46, smoke = true })
			Soil.spray(Zones.indexAt(Guard.d), at, 18, 1.3, 44, 80, Path.frame(Guard.d).LookVector)
			Fx.shake(if on.watch then 5 else 1.6)
			Sound.play("bo_hit", 1.25, loud(1))
			Sound.play("splat", 0.8, loud(0.8))
			if on.hit then
				on.hit()
			end
		end
		if way.hold then
			grab(dt)
			for i, b in (way.hold :: any).beats do
				if once("beat" .. i, hit + b.at) then
					Sound.play(b.sound, b.pitch, loud(b.power))
					Fx.shake(if on.watch then b.shake or 0 else 0)
					if b.node then
						Fx.burst(CFrame.new(bone(b.node) * (there(b.spot) * (rig.height / 30))), 10, { color = Color3.new(1, 1, 1), size = 1.1, life = 0.35, speed = 22, smoke = true })
					end
				end
			end
		else
			hang(dt)
		end
		if not way.hold and once("catch", hit + SLID) then
			Fx.shake(if on.watch then 1.4 else 0)
			Sound.play("grab", 1, loud(0.8))
		end
		if not way.hold and once("slap", hit + SLAP) then
			Fx.burst(CFrame.new(head() * (face.eye * (rig.height / 30))), 9, { color = Color3.new(1, 1, 1), size = 1, life = 0.35, speed = 20, smoke = true })
			Sound.play("snow_hit", 1.3, loud(1))
			Sound.voice(rig.id, "pain", nil, 0.9)
		end
		if t >= hit + way.fall then
			if way.act then
				local at = strike().Position
				Fx.burst(CFrame.new(at - V3(0, 2.5, 0)), 13, { color = Color3.new(1, 1, 1), size = 1.4, life = 0.35, speed = 34, smoke = true })
				Fx.shake(if on.watch then 5 else 2)
				Sound.play("bo_hit", 0.9, loud(1))
			end
			release()
		end
	end
	local over = t >= throw + toss + (if on.watch then LIE else 0)
	if over then
		dark()
	end
	return over
end
function Fling.view(): (CFrame, number)
	return chase(0)
end
-- У каюра хранитель на это время догоняет сани сбоку, как перед поимкой, а камера остаётся обычной: 0..1.
function Fling.near(): number
	return if on and not on.watch then ease(t / 0.4) * (1 - ease((t - throw - 0.9) / 0.4)) else 0
end
-- Камера каюра доворачивает к морде, пока друг летит и держится: насколько, 0..1, и куда.
function Fling.focus(): (number, Vector3)
	return if on and not on.watch then gate(t, 0.55, throw + 0.3, 0.45, 0.6) else 0, nose
end
-- Каюр оглядывается вслед другу: 0..1.
function Fling.glance(): number
	return if on then gate(t, 0.7, 1.7, 0.15, 0.3) else 0
end

-- Лицо друга в этот миг (Face).
function Fling.mood(): string?
	if not on then
		return nil
	elseif t < OFF - 0.42 then
		return "smug"
	elseif t < OFF then
		return "effort"
	elseif throw == math.huge or t < throw then
		local q = t - hit
		if q < 0 then
			return "cheer"
		elseif q < SLID then
			return "oof"
		elseif way.hold then
			return if q < way.fall - 0.5 then "effort" else "scared"
		end
		return if q < SLAP then "effort" elseif q < way.fall - DODGE - 0.1 then "grin" else "shock"
	end
	local q = t - throw - toss
	return if q < 0 then "scream" elseif q < fin.pop + 0.15 then "oof" else "dizzy"
end
function Fling.clear()
	if on and way.act and rig.anim then
		rig.anim.clasp, rig.anim.extra = nil, nil
	end
	on = nil
	Guard.flank, Guard.turn = 0, 0
	dark()
	for _, ball in stare do
		ball:Destroy()
	end
	table.clear(stare)
	for _, b in pile do
		Man.gone(b.part)
	end
	table.clear(pile)
end

return Fling
