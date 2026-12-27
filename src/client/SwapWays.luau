--!strict
-- Смена мест на горке: четыре способа разойтись над санями и то, как этому удивляется каждый хранитель. Показывает Swap.
-- Время q: -1 присели перед краем, 0 край обрыва, 1 полозья коснулись земли, дальше садятся. Место: вбок, вверх и доля пути от козел (0) до задка (1).
-- Поворот: кувырок вперёд, вокруг себя (0 лицом вперёд, pi назад, плюс через левое плечо), набок.
local Rig = require(script.Parent.Rig)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)

local Ways = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local flat, ease, gate = Film.flat, Kit.ease, Kit.gate

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local FRONT = flat({ hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = { 1.1, 1.1 }, fold = 0.35, splay = 0.05, lean = 0.05 })
local BACK = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.8, 1.25 }, folds = { 0.7, 1.35 }, wide = { 0.2, 0.3 }, twist = -0.12 })
Ways.FRONT, Ways.BACK = FRONT, BACK
local RISE = flat({ hip = { 0.75, 0.35 }, knee = { 1.05, 0.7 }, arm = { 0.9, 0.5 }, folds = { 0.5, 0.6 }, wide = { 0.8, 0.9 }, lean = 0.3, neck = 0.1 })
local LOW = flat({ hip = { 1.75, 1.35 }, knee = { 2.0, 1.85 }, arm = { -0.75, -0.9 }, folds = { 0.4, 0.3 }, wide = { 0.35, 0.35 }, lean = 0.6, neck = 0.65 })
local SPRING = flat({ hip = { -0.3, 0.3 }, knee = { 0.1, 0.45 }, arm = { 2.5, 2.35 }, folds = { 0.15, 0.2 }, wide = { 0.35, 0.4 }, lean = 0.05, neck = 0.3 })
-- Стойка на ладонях: руки над головой, ноги ножницами, смотрит другу в лицо.
local STAND = flat({ hip = { 0.7, -0.65 }, knee = { 0.35, 0.75 }, arm = { 2.95, 2.95 }, folds = { 0.12, 0.12 }, wide = { 0.12, 0.12 }, lean = -0.18, neck = 0.75 })
local SCISSOR = flat({ hip = { -0.6, 0.75 }, knee = { 0.8, 0.3 }, arm = { 2.95, 2.95 }, folds = { 0.12, 0.12 }, wide = { 0.12, 0.12 }, lean = -0.18, neck = 0.75 })
local TUCK = flat({ hip = { 1.9, 1.7 }, knee = { 2.0, 1.85 }, arm = { 1.5, 1.4 }, folds = { 0.7, 0.8 }, wide = { 0.5, 0.5 }, lean = 0.6, neck = 0.1 })
local OPEN = flat({ hip = { 1.25, 0.95 }, knee = { 0.7, 0.55 }, arm = { 1.7, 1.9 }, folds = { 0.25, 0.25 }, wide = { 1.1, 1.15 }, lean = 0.15, neck = -0.1 })
-- Поднял ладони над головой и несёт на них каюра, смотрит ему в лицо.
local LIFT = flat({ hip = { 1.35, 0.7 }, knee = { 1.5, 1.35 }, arm = { 2.95, 2.95 }, folds = { 0.12, 0.12 }, wide = { 0.15, 0.15 }, lean = -0.05, neck = 0.85 })
local CATCH = flat({ hip = { 1.3, 1.0 }, knee = { 1.4, 1.2 }, arm = { 1.6, 2.3 }, folds = { 0.35, 0.1 }, wide = { 0.7, 0.3 }, lean = 0.25, neck = 0.25 })
local PLOP = flat({ hip = { 1.95, 1.85 }, knee = { 1.55, 1.4 }, arm = { 0.75, 0.9 }, folds = { 0.6, 0.6 }, wide = { 0.75, 0.75 }, lean = 0.85, neck = -0.4 })
local HAUL = flat({ hip = { 1.85, 1.75 }, knee = { 1.7, 1.55 }, arm = { 1.15, 1.25 }, folds = { 1.0, 0.8 }, wide = { 0.3, 0.3 }, lean = 0.7, neck = 0.05 }) -- сел с поводьями и упёрся
local JOLT = flat({ hip = { 1.3, 1.45 }, knee = { 0.8, 1.0 }, arm = { 1.7, 1.5 }, folds = { 0.35, 0.35 }, wide = { 0.65, 0.65 }, lean = -0.15, neck = 0.2 })
-- Вылетел за борт на руках: ноги по воздуху наружу.
local VAULT = flat({ hip = { 0.35, -0.25 }, knee = { 0.2, 0.55 }, arm = { 2.0, 2.0 }, folds = { 0.15, 0.15 }, wide = { 0.35, 0.35 }, lean = 0.05, neck = 0.75 })
local KICK = flat({ hip = { -0.3, 0.45 }, knee = { 0.6, 0.2 }, arm = { 2.0, 2.0 }, folds = { 0.15, 0.15 }, wide = { 0.35, 0.35 }, lean = 0.05, neck = 0.75 })
local GRAB = flat({ hip = { 1.4, 1.05 }, knee = { 1.6, 1.5 }, arm = { 1.2, 1.2 }, folds = { 0.4, 0.4 }, wide = { 0.5, 0.5 }, lean = 0.65, neck = 0.3 })
-- Держатся за руки, ноги разнесло.
local WHIRL = flat({ hip = { -0.25, 0.3 }, knee = { 0.45, 0.25 }, arm = { 1.95, 1.95 }, folds = { 0.12, 0.12 }, wide = { 0.3, 0.3 }, lean = -0.05, neck = 0.5 })
local TWIST = flat({ hip = { 0.6, 0.35 }, knee = { 0.9, 0.7 }, arm = { 1.0, 1.1 }, folds = { 1.5, 1.4 }, wide = { 0.1, 0.1 }, lean = 0.15, neck = 0.1 })
-- Чехарда: ноги врозь, рука вниз, к ладони друга.
local STRADDLE = flat({ hip = { 1.9, 1.75 }, knee = { 0.55, 0.8 }, arm = { 1.75, 2.1 }, folds = { 0.1, 0.4 }, wide = { 0.15, 1.1 }, lean = 0.45, neck = 0.05 })
-- Проехал под ним на спине.
local SLIDE = flat({ hip = { 1.0, 0.45 }, knee = { 0.9, 0.35 }, arm = { 1.5, 0.2 }, folds = { 0.1, 0.4 }, wide = { 0.15, 1.0 }, lean = 0.2, neck = 0.1 })

---------------------------------------------------------------------------
-- Способы
---------------------------------------------------------------------------
-- { q, вбок, вверх, доля, кувырок, вокруг себя, набок, поза }
type Key = { any }
-- hold: чья конечность что держит и когда. rail: борт (доля пути вдоль саней), mate: ладони или плечи второго.
export type Hold = { who: number, limb: string, a: number, b: number, to: string, z: number?, soft: number? }
export type Way = { old: { Key }, new: { Key }, holds: { Hold }, meet: number, high: number, far: number } -- high, far: насколько выше и дальше обычного камера
local function down(turn: number, over: number, sit: any, crush: any): { Key } -- посадка одна на всех: удар, подскок, сел
	return {
		{ 1.0, 0, 0.75, 0, over, turn, 0, OPEN }, { 1.22, 0, -0.35, 0, over + 0.2, turn, 0, crush }, { 1.62, 0, 0.42, 0, over - 0.12, turn, 0.05, JOLT }, { 1.95, 0, -0.08, 0, over + 0.04, turn, 0, sit }, { 2.5, 0, 0, 0, over, turn, 0, sit },
	}
end
local function track(keys: { Key }, z: number, turn: number, over: number, sit: any, crush: any): { Key }
	for _, k in down(turn, over, sit, crush) do
		k[4] = z
		table.insert(keys, k)
	end
	return keys
end

local LIST: { Way } = {}
-- Через голову: каюр выходит в стойку на ладонях друга, тот проносит его над собой и проскакивает вперёд.
LIST[1] = {
	meet = 0.46, high = 1, far = 4.3,
	old = track({
		{ -1, 0, 0, 0, 0, 0, 0, FRONT }, { -0.6, 0, 1.7, 0, 0.1, 0.5 * pi, 0.1, RISE }, { -0.22, 0, 0.75, 0, 0.3, pi, 0, LOW }, { 0.02, 0, 2.4, 0.06, 0.35, pi, 0, SPRING },
		{ 0.22, 0, 6.2, 0.26, 2.1, pi, 0, SPRING }, { 0.34, 0, 7.3, 0.38, 2.8, pi, 0, STAND }, { 0.5, 0, 7.6, 0.54, 3.3, pi, 0, SCISSOR }, { 0.62, 0, 7.3, 0.66, 3.85, pi, 0, SCISSOR }, { 0.78, 0, 4.4, 0.86, 5.1, pi, 0, TUCK },
	}, 1, pi, 2 * pi, BACK, PLOP),
	new = track({
		{ -1, 0, 0, 1, 0, pi, 0, BACK }, { -0.6, 0, 1.5, 1, 0.1, 1.5 * pi, -0.1, RISE }, { -0.22, 0, 0.6, 1, 0.35, 2 * pi, 0, LOW }, { 0.04, 0, 0.75, 0.96, 0.45, 2 * pi, 0, LOW },
		{ 0.24, 0, 1.3, 0.74, 0.3, 2 * pi, 0, LIFT }, { 0.46, 0, 1.6, 0.48, 0.05, 2 * pi, 0, LIFT }, { 0.62, 0, 1.7, 0.28, 0.1, 2 * pi, 0, LIFT }, { 0.88, 0, 1.5, 0.03, 0.1, 2 * pi, 0, CATCH },
	}, 0, 2 * pi, 0, FRONT, HAUL),
	holds = {
		{ who = 1, limb = "LH", a = 0.3, b = 0.6, to = "palms", soft = 0.12 }, { who = 1, limb = "RH", a = 0.3, b = 0.6, to = "palms", soft = 0.12 },
		{ who = 2, limb = "LH", a = 0.3, b = 0.6, to = "palms", soft = 0.12 }, { who = 2, limb = "RH", a = 0.3, b = 0.6, to = "palms", soft = 0.12 },
	},
}
-- По бортам: каюр через правый, друг через левый, на руках, лицом друг к другу.
local SIDES: Way = {
	meet = 0.5, high = 1.3, far = 4,
	old = track({
		{ -1, 0, 0, 0, 0, 0, 0, FRONT }, { -0.55, 0.3, 1.5, 0, 0.2, 0.15 * pi, 0, RISE }, { -0.18, 0.9, 0.6, 0.04, 0.45, 0.4 * pi, 0, GRAB }, { 0.04, 2.2, 1.4, 0.1, 0.8, 0.5 * pi, 0, VAULT },
		{ 0.28, 4.5, 3.4, 0.28, 1.25, 0.5 * pi, 0, VAULT }, { 0.52, 4.8, 3.7, 0.52, 1.35, 0.52 * pi, 0, KICK }, { 0.74, 3.7, 3.0, 0.76, 1.0, 0.62 * pi, 0, TUCK }, { 0.9, 1.2, 1.7, 0.95, 0.4, 0.92 * pi, 0, TUCK },
	}, 1, pi, 0, BACK, PLOP),
	new = track({
		{ -1, 0, 0, 1, 0, pi, 0, BACK }, { -0.55, -0.3, 1.4, 1, 0.2, 1.15 * pi, 0, RISE }, { -0.18, -0.9, 0.4, 0.96, 0.45, 1.4 * pi, 0, GRAB }, { 0.04, -2.2, 1.0, 0.9, 0.8, 1.5 * pi, 0, VAULT },
		{ 0.28, -4.5, 2.6, 0.72, 1.25, 1.5 * pi, 0, VAULT }, { 0.52, -4.8, 3.6, 0.48, 1.35, 1.52 * pi, 0, KICK }, { 0.74, -3.5, 3.2, 0.22, 1.0, 1.65 * pi, 0, TUCK }, { 0.89, -0.9, 1.6, 0.04, 0.3, 1.95 * pi, 0, CATCH },
	}, 0, 2 * pi, 0, FRONT, HAUL),
	holds = {
		{ who = 1, limb = "RH", a = -0.3, b = 0.46, to = "rail", z = 0.12 }, { who = 1, limb = "LH", a = -0.2, b = 0.6, to = "rail", z = 0.5 }, { who = 1, limb = "RH", a = 0.5, b = 0.84, to = "rail", z = 0.78, soft = 0.2 },
		{ who = 2, limb = "RH", a = -0.3, b = 0.46, to = "rail", z = 0.88 }, { who = 2, limb = "LH", a = -0.2, b = 0.6, to = "rail", z = 0.5 }, { who = 2, limb = "RH", a = 0.5, b = 0.8, to = "rail", z = 0.22, soft = 0.2 },
	},
}
LIST[2] = SIDES
Ways.SIDES = SIDES -- высота этого способа считается от борта
-- За руки: сцепились, полоборота вокруг общей середины, расцепились и докрутились каждый сам.
LIST[3] = {
	meet = 0.42, high = 2.5, far = 0.5,
	old = track({
		{ -1, 0, 0, 0, 0, 0, 0, FRONT }, { -0.6, 0, 1.7, 0, 0.1, 0.5 * pi, 0.1, RISE }, { -0.2, 0, 1.0, 0.04, 0.4, pi, 0, GRAB }, { 0.04, 0, 2.7, 0.08, 0.35, pi, 0, WHIRL },
		{ 0.24, 1.9, 4.0, 0.21, 0.75, 0.75 * pi, 0, WHIRL }, { 0.42, 2.7, 4.1, 0.5, 0.9, 0.5 * pi, 0, WHIRL }, { 0.6, 1.9, 3.5, 0.79, 0.75, 0.25 * pi, 0, WHIRL }, { 0.74, 0.4, 2.8, 0.95, 0.35, 0, 0, WHIRL }, { 0.88, 0, 1.9, 1, 0.1, -0.7 * pi, 0, TWIST },
	}, 1, -pi, 0, BACK, PLOP),
	new = track({
		{ -1, 0, 0, 1, 0, pi, 0, BACK }, { -0.6, 0, 1.3, 1, 0.1, 0.5 * pi, -0.1, RISE }, { -0.2, 0, 0.4, 0.96, 0.4, 0, 0, GRAB }, { 0.04, 0, 1.3, 0.92, 0.35, 0, 0, WHIRL },
		{ 0.24, -1.9, 3.1, 0.79, 0.75, -0.25 * pi, 0, WHIRL }, { 0.42, -2.7, 4.1, 0.5, 0.9, -0.5 * pi, 0, WHIRL }, { 0.6, -1.9, 4.4, 0.21, 0.75, -0.75 * pi, 0, WHIRL }, { 0.74, -0.4, 3.8, 0.05, 0.3, -pi, 0, WHIRL }, { 0.88, 0, 2.2, 0, 0.05, -1.75 * pi, 0, CATCH },
	}, 0, -2 * pi, 0, FRONT, HAUL),
	holds = {
		{ who = 1, limb = "RH", a = -0.24, b = 0.68, to = "hands", soft = 0.12 }, { who = 1, limb = "LH", a = -0.24, b = 0.74, to = "hands", soft = 0.12 },
		{ who = 2, limb = "RH", a = -0.24, b = 0.74, to = "hands", soft = 0.12 }, { who = 2, limb = "LH", a = -0.24, b = 0.68, to = "hands", soft = 0.12 },
	},
}
-- Чехарда: друг прыгает вперёд через каюра, тот проезжает под ним на спине, на полпути хлопают по ладони.
LIST[4] = {
	meet = 0.44, high = 0.5, far = 0.5,
	old = track({
		{ -1, 0, 0, 0, 0, 0, 0, FRONT }, { -0.6, 0, 1.4, 0, 0.1, 0.5 * pi, 0.1, RISE }, { -0.22, 0, 0.5, 0.02, 0.2, pi, 0, LOW }, { 0.04, 0, 0.7, 0.08, -0.3, pi, 0, SLIDE },
		{ 0.24, 0, 1.2, 0.27, -1.15, pi, 0, SLIDE }, { 0.46, 0, 1.6, 0.5, -1.35, pi, 0, SLIDE }, { 0.68, 0, 2.0, 0.76, -0.9, pi, 0, SLIDE }, { 0.86, 0, 1.9, 0.96, -0.1, pi, 0, OPEN },
	}, 1, pi, 0, BACK, PLOP),
	new = track({
		{ -1, 0, 0, 1, 0, pi, 0, BACK }, { -0.6, 0, 1.6, 1, 0.1, 1.5 * pi, -0.1, RISE }, { -0.22, 0, 0.7, 1, 0.3, 2 * pi, 0, LOW }, { 0.02, 0, 2.3, 0.94, 0.3, 2 * pi, 0, SPRING },
		{ 0.22, 0, 5.9, 0.76, 0.55, 2 * pi, 0, STRADDLE }, { 0.44, 0, 7.3, 0.5, 0.75, 2 * pi, 0, STRADDLE }, { 0.66, 0, 6.2, 0.22, 0.6, 2 * pi, 0, STRADDLE }, { 0.86, 0, 2.2, 0.04, 0.05, 2 * pi, 0, CATCH },
	}, 0, 2 * pi, 0, FRONT, HAUL),
	holds = { { who = 1, limb = "LH", a = 0.32, b = 0.54, to = "clap", soft = 0.12 }, { who = 2, limb = "LH", a = 0.32, b = 0.54, to = "clap", soft = 0.12 } },
}
-- Каким способом на какой горке: в каждом мире два разных.
local TURN = { 1, 2, 4, 3, 2, 1, 3, 4, 1, 3, 2, 4, 3, 1, 4, 2 }
-- За высокими бортами, крыльями и парусом того, кто внизу или за бортом, не видно: там только верхние способы.
local TALL = { sled_crystal = true, sled_aurora = true, sled_drakkar = true, sled_yeti = true }
function Ways.of(hill: number, sled: string): Way
	local way = TURN[(hill - 1) % #TURN + 1]
	return LIST[if TALL[sled] and way % 2 == 0 then way - 1 else way]
end
-- Борт саней: на сколько вбок и на какой высоте от середины между местами, у козел, посередине и у задка. Замерено по моделям (tools/preview/seatfit.py).
local RAIL: { [string]: { number } } = {
	sled_start = { 2.1, -2.8, -2.5, -0.5 }, sled_husky = { 2.4, -2, -1.9, -1.9 }, sled_moss = { 2.2, -1.6, -1, 0.6 }, sled_sun = { 2.3, -2.3, -2.3, -0.6 }, sled_candy = { 2.4, -2.5, -2, -0.7 },
	sled_lava = { 2.2, -1.2, -1.9, -1.5 }, sled_shroom = { 2.3, -2.7, -2.8, -0.4 }, sled_comet = { 2.4, -1.6, -2.3, -0.9 }, sled_yeti = { 2.2, -3.1, -3.1, 1 },
}
function Ways.rail(sled: string, z: number): (number, number)
	local r = RAIL[sled] or { 2.3, -2, -2, -1.5 }
	return r[1], if z < 0.5 then r[2] + (r[3] - r[2]) * z * 2 else r[3] + (r[4] - r[3]) * (z * 2 - 1)
end
Ways.LIST = LIST
-- Сам перелезает на козлы: второй вышел. Рука на спинке, перешагнул, сел.
Ways.CLIMB = track({ { 0, 0, 0, 1, 0, pi, 0, BACK }, { 0.32, 0.3, 1.7, 0.8, 0.35, 1.45 * pi, 0, RISE }, { 0.68, 0, 1.9, 0.32, 0.35, 1.95 * pi, 0, TUCK } }, 0, 2 * pi, 0, FRONT, HAUL)

local function pick(keys: { Key }, i: number, q: number): number
	local one = {} :: { { any } }
	for j, k in keys do
		one[j] = { k[1], k[i] :: any }
	end
	return Film.track(one, q)
end
-- Поза и середина тела в санях. a: где она сидя на козлах, b: на задке.
function Ways.at(keys: { Key }, q: number, a: Vector3, b: Vector3): (Film.Flat, CFrame)
	local p = a:Lerp(b, pick(keys, 4, q)) + V3(pick(keys, 2, q), pick(keys, 3, q), 0)
	local list = {} :: { { any } }
	for j, k in keys do
		list[j] = { k[1], k[8] :: any }
	end
	return Film.poses(list, q), CFrame.new(p) * A(0, pick(keys, 6, q), 0) * A(-pick(keys, 5, q), 0, pick(keys, 7, q))
end

---------------------------------------------------------------------------
-- Хранитель это видит
---------------------------------------------------------------------------
Ways.WOW = 1.7 -- секунд
-- on: насколько он удивлён, t: секунд с начала, add: поправка к отдельной кости.
type Wow = (o: any, t: number, on: number, rig: Rig.Rig, add: (string, number, number?, number?) -> ()) -> ()
local WOW: { [string]: Wow } = {
	-- Хватается за голову.
	yeti_king = function(o, t, on, rig)
		o.jaw -= 0.8 * on
		o.head += 0.15 * on
		o.look += 0.28 * on * sin(t * 7)
		rig.anim.clasp = rig.anim.clasp or {}
		for side = -1, 1, 2 do
			local at = Kit.nose(rig) * CFrame.new(V3(side * 3.6, 2.4, 4.2) * rig.scale) * A(0.9, 0, side * 0.5);
			(rig.anim.clasp :: any)[side] = { at = at, k = on, fist = 0.2 }
		end
	end,
	-- Склоняет голову набок до упора, как сова, и обратно на другую сторону.
	forest_leshy = function(o, t, on)
		local side = 1 - 2 * ease((t - 0.75) / 0.2)
		o.tilt += 0.75 * on * side
		o.head += 0.12 * on
		o.jaw -= 0.35 * on
	end,
	-- Глянул, отвернулся, сообразил и рывком обратно.
	crystal_dimetrodon = function(o, t, on)
		local off = gate(t, 0.3, 0.72, 0.14, 0.07)
		o.look += 0.85 * off
		o.head -= 0.12 * off
		local back = gate(t, 0.76, 1.45, 0.06, 0.25)
		o.neck += 0.4 * back
		o.jaw -= 0.95 * back
		o.tail += 0.5 * back
	end,
	-- Уши торчком, челюсть отвисла и болтается.
	dune_ammit = function(o, t, on)
		o.ears += 1.1 * on
		o.head += 0.22 * on
		o.jaw -= (0.95 + 0.12 * sin(t * 19)) * on
		o.tail += 0.6 * on * sin(t * 9)
	end,
	-- Аплодирует двумя большими щупальцами.
	candy_kraken = function(o, t, on, _, add)
		local clap = 0.5 + 0.5 * sin(t * 15)
		for side = -1, 1, 2 do
			local name = "TentB" .. (if side > 0 then "R" else "L")
			add(name, -1.0 * on, (0.35 + 0.5 * clap) * side * on, -0.3 * side * on)
			add(name .. "2", 0.7 * on, -0.4 * side * on, 0.9 * side * on)
		end
		o.jaw -= 0.4 * on
		o.lift += 0.03 * on * sin(t * 15)
	end,
	-- Отдёрнул голову на длинной шее назад и захлопал крыльями невпопад.
	inferno_dragon = function(o, t, on)
		local jerk = gate(t, 0.12, 1.2, 0.09, 0.4)
		o.neck += 0.55 * jerk
		o.head -= 0.4 * jerk
		o.jaw -= 0.6 * jerk
		o.beat += 0.45 * on * sin(t * 23)
		o.look += 0.12 * jerk * sin(t * 31)
	end,
	-- Головы переглядываются: ты это видела.
	toxic_hydra = function(o, t, on, _, add)
		local turn = sin(t * 5.2)
		add("HeadBL", 0.1 * on, -0.75 * on, 0.2 * on * turn)
		add("HeadBR", 0.1 * on, 0.75 * on, 0.2 * on * turn)
		add("HeadA", 0.15 * on, 0.6 * on * turn)
		add("JawA", -0.7 * on)
		add("JawBL", -0.45 * on)
		add("JawBR", -0.45 * on)
	end,
	-- Втянул голову в панцирь, потом медленно высунул.
	void_tarasque = function(o, t, on)
		local hide = gate(t, 0.1, 0.62, 0.1, 0.5)
		o.neck -= 0.5 * hide
		o.head += 0.55 * hide
		o.slide += 0.05 * hide
		local out = gate(t, 0.95, 1.5, 0.25, 0.2)
		o.neck += 0.25 * out
		o.jaw -= 0.7 * out
		o.tilt += 0.35 * out
	end,
}
-- t: секунд с начала.
function Ways.wow(rig: Rig.Rig, o: any, t: number, k: number)
	local f = WOW[rig.id]
	if not f or t <= 0 or t >= Ways.WOW or k <= 0 then
		return
	end
	local on = gate(t, 0, Ways.WOW - 0.35, 0.14, 0.35) * k
	for _, name in { "head", "neck", "jaw", "look", "tilt" } do
		o[name] *= 1 - 0.75 * on
	end
	f(o, t, on, rig, function(name: string, x: number, y: number?, z: number?)
		local extra = rig.anim.extra
		if not extra then
			extra = {}
			rig.anim.extra = extra
		end
		extra[name] = { x, y or 0, z or 0 }
	end)
end

return Ways
