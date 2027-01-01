--!strict
-- Листовой панголин. Характер: стеснительный любитель листьев, лапки сложены у груди, чуть что косится на седока; хвост-веер служит ему лопатой, подъёмником и горкой. Главный миг: испугался шороха, встал дыбом и в рост, веер над плечом седока, притопнул, грохнулся и сам себя застеснялся.
-- Ход взят со степного панголина: идёт на двух задних, корпус почти лежит, передние лапы прижаты к груди, тяжёлый хвост держит противовес и ходит против ног. Быстро: бег с полётом, ноги по очереди.
-- Фазы ноги: стопа встаёт впереди таза и уходит назад, на толчке нога распрямляется, последними отрываются пальцы; вторая в это время складывается и проходит под телом.
-- Посадка: веер лежит на снегу совком, игрок садится на него, хвост заносит его за спину и ставит веер горкой, он съезжает на спину. Сход: веер подставлен сбоку площадкой, опускает игрока на снег.
-- Числа в мерках и радианах модели (assets/models/leaf_pangolin.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	height = 7, toe = 0.25, peel = 0.3, loft = 0.16, run = 30, nose = 2.6, zoom = 21, bounce = 13, start = 0.05, wide = 1.7, print = 0.55, room = 9, spring = 1.1, soak = 0.6, touch = 0.05, close = 0.82, bye = true, fidget = true, bow = 0.3, stoop = 0.1, off = 9, upright = true, near = 0.8,
	hinge = V3(0, 1.8, 0.41), on = "Body", seat = V3(0, 2.62, 1.1), hang = V3(2.05, -0.95, -0.2), grip = { V3(0.6, 2.85, 0.3), V3(0.58, 2.8, 0.4) },
	pad = { { -0.3, 2.93, 0, 1 }, { 0, 3.03, 0, 1 }, { 0.3, 2.93, 0, 1 }, { -0.3, 2.68, 0.3, 0 }, { 0, 2.83, 0.3, 0 }, { 0.3, 2.68, 0.3, 0 }, { -0.3, 2.65, 0.6, 0 }, { 0, 2.75, 0.6, 0 }, { 0.3, 2.65, 0.6, 0 }, { -0.3, 2.48, 0.9, 0 }, { 0, 2.68, 0.9, 0 }, { 0.3, 2.48, 0.9, 0 }, { -0.3, 2.01, 1.2, 0 }, { 0, 2.2, 1.2, 0 }, { 0.3, 2.01, 1.2, 0 } },
	legs = { LegBL = { tip = 1.48, heel = 0.14 }, LegBR = { tip = 1.48, heel = 0.14 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.8 + 0.12 * v end, duty = 0.62, high = { F = 0, B = 0.5 }, curl = { F = 0, B = 0.5 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.2 } },
		{ name = "run", gait = { from = 7.5, rate = function(v) return 1.75 + 0.04 * v end, duty = 0.37, high = { F = 0, B = 0.8 }, curl = { F = 0, B = 0.7 }, off = { LegBL = 0, LegBR = 0.5 }, hit = 0.35 } },
	},
	stride = {
		walk = { B = { roll0 = 0.0765, flat = 0.314, from = 0.348, sl = 0.473, ext = 0.921, swing = { { -0.1, V3(-0.683, -1.25, 1.09) }, { 0, V3(0.438, -0.491, 1.62) }, { 0.314, V3(-0.258, -0.84, 1.19) }, { 0.57, V3(-0.194, -1.06, 0.536) }, { 0.686, V3(-0.261, -1.12, 0.248) }, { 0.91, V3(-0.477, -1.09, -0.0714) }, { 1, V3(0.0765, -0.954, -0.111) }, { 1.1, V3(-0.48, -1.04, 0.183) } } } },
		run = { B = { roll0 = 0.02, flat = 0.353, from = 0.154, sl = 0.169, ext = 0.955, swing = { { -0.1, V3(0.106, -0.422, 1.59) }, { 0, V3(1.01, -0.324, 1.73) }, { 0.102, V3(0.704, -0.419, 1.7) }, { 0.333, V3(0.00667, -0.6, 1.51) }, { 0.621, V3(-0.2, -0.935, 1.14) }, { 0.91, V3(-0.691, -1.43, 0.872) }, { 1, V3(0.02, -1.16, -0.112) }, { 1.1, V3(-0.692, -1.2, 1.89) } } } },
	},
	soft = { Tail = { 3, 0.6, 0.12 }, Tail2 = { 2.7, 0.5, 0.2 }, Tail3 = { 2.5, 0.45, 0.3 }, EarL = { 3, 0.35, 0.4 }, EarR = { 3, 0.35, 0.4 } },
	poses = {},
}
local P = Beast.poses

function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за листья загривка
	local list = b.look.grip
	local g = list[1]:Lerp(list[2], b.own.short or 0)
	return Kit.bone(b, "Chest") * (V3(g.X * side, g.Y, g.Z) * b.s - b.homes.Chest)
end

-- Спина широкая: сидит верхом, колени разведены и обнимают бока, голени лежат снаружи на чешуе.
local HIGH_SEAT = 0.36
local function high(one: any): number -- таз над чешуёй: под ним лежат бёдра, прямая нога R6 толще
	return HIGH_SEAT + (if one.doll.d.knees then 0.12 * max(0, one.doll.k - 1) else 0.32)
end
function Beast.sit(one: any): Stance.Spec
	local s = Saddle.sit(one)
	s.hip += V3(0, high(one) / one.doll.k, 0)
	if not one.doll.d.knees then
		s.lf += V3(0.3, 0, 0)
		s.rf += V3(0.3, 0, 0)
	end
	s.lt, s.rt = V3(1.2, s.lt.Y, -1.6), V3(1.2, s.rt.Y, -1.6) -- колено смотрит наружу и вверх
	return s
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function paws(o: Kit.Pose, up: number, rub: number) -- лапки сложены у груди; up тянет к морде, rub мнёт одну о другую
	o.ArmL1, o.ArmR1 = V3(0.3 + 0.9 * up + 0.14 * rub, 0, 0.26), V3(0.3 + 0.9 * up - 0.14 * rub, 0, -0.26)
	o.ArmL2, o.ArmR2 = V3(0.35 + 0.5 * up - 0.16 * rub, 0, 0.3), V3(0.35 + 0.5 * up + 0.16 * rub, 0, -0.3)
end
local function tail(o: Kit.Pose, a: Vector3, c: Vector3, d: Vector3)
	o.Tail, o.Tail2, o.Tail3 = a, c, d
end
-- Покой: хвост обёрнут вбок, веер не стоит за седоком.
local REST = { V3(-0.05, -0.78, 0), V3(0.3, -0.62, 0), V3(0.72, 0, 0) }
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 2.2)
	o.y, o.swell, o.pitch = -0.05 + 0.02 * air, 0.035 * air, -0.04
	o.x, o.roll = 0.05 * sin(t * 0.7), -0.02 * sin(t * 0.7)
	o.look, o.tilt = 0.28 * sin(t * 0.52) + 0.12 * sin(t * 1.31), 0.07 * sin(t * 0.7 - 0.6)
	o.nose, o.jaw = 0.04 * sin(t * 2.2 - 0.7), 0.05 + 0.05 * max(0, sin(t * 3.1))
	paws(o, 0.06 * air, 0.35 * sin(t * 1.7))
	tail(o, REST[1] + V3(0, 0.05 * sin(t * 0.9), 0), REST[2] + V3(0, 0.07 * sin(t * 0.9 - 0.7), 0), REST[3] + V3(0.05 * sin(t * 1.3), 0.1 * sin(t * 0.9 - 1.3), 0))
	o.EarL, o.EarR = V3(0, 0, 0.1 * sin(t * 1.9)), V3(0, 0, -0.1 * sin(t * 1.9 - 0.4))
end
-- Круг 14 с: вынюхивает снег языком; мнёт лапки и косится на седока; переступил; застеснялся, спрятал морду в лапки, выглянул; встряхнул веером.
local CYCLE = 14
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 13) % CYCLE
	local sniff, peek = hill(t, 0.6, 1.3, 2.9, 3.5), hill(t, 4.2, 4.6, 6, 6.5)
	local shy, shake = hill(t, 8.3, 8.8, 10.5, 10.9), hill(t, 12, 12.2, 12.8, 13.2)
	o.look *= 1 - max(sniff, peek, shy)
	-- Нос к снегу, водит им и трогает языком.
	o.pitch -= 0.3 * sniff
	o.neck = -0.5 * sniff + 0.12 * peek - 0.22 * shy
	o.nose += -0.25 * sniff + 0.12 * peek - 0.55 * shy + 0.05 * sniff * sin(t * 13)
	o.look += 0.55 * sniff * sin((t - 0.6) * 2.4) + 1.05 * peek
	o.jaw += 0.16 * sniff * max(0, sin(t * 13))
	o.tilt += 0.22 * peek + 0.1 * shy
	paws(o, 0.06 * sin(t * 2) + 0.75 * shy, 0.35 * sin(t * 1.7) + 1.1 * peek * sin(t * 11))
	local out = hill(t, 9.5, 9.7, 10.1, 10.4) -- выглянул одним глазом
	o.look += 0.55 * out
	o.nose += 0.35 * out
	o.tilt += 0.2 * out
	for _, from in { 3.7, 7.2, 11.3 } do -- переступает: одна, следом другая
		local l, r = clamp((t - from) / 0.26, 0, 1), clamp((t - from - 0.28) / 0.26, 0, 1)
		if l > 0 and r < 1 then
			local a, c = sin(pi * l), sin(pi * r)
			o.fBL, o.fBR = if a > 0.05 then 1 else 0, if c > 0.05 then 1 else 0
			o.BL, o.BR = V3(0.03 * a, 0.22 * a, -0.1 * a), V3(0.03 * c, 0.22 * c, -0.1 * c)
			o.cBL, o.cBR = 0.25 * a, 0.25 * c
			o.x += 0.1 * a - 0.1 * c
			o.roll += 0.05 * c - 0.05 * a
		end
	end
	local q = sin(t * 27)
	o.roll += 0.05 * shake * q
	o.tilt += 0.16 * shake * sin(t * 27 + 0.7)
	o.twist = 0.05 * shake * sin(t * 27 - 0.6)
	o.Tail3 += V3(-0.25 * shake, 0.3 * shake * sin(t * 27 - 1.4), 0)
	o.Tail2 += V3(-0.15 * shake, 0.1 * shake * sin(t * 27 - 1), 0)
end

-- Шаг: корпус лежит почти ровно, переваливается над опорной ногой, хвост уходит в другую сторону, голова кивает на каждый шаг.
local LEAN = -0.24
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.1 + 0.06 * wave(p, 0.32, 2)
	o.x, o.roll = -0.09 * wave(p, 0.29), 0.06 * wave(p, 0.29)
	o.pitch = LEAN + 0.025 * wave(p, 0.1, 2)
	o.yaw, o.bend = -0.08 * wave(p, 0), 0.16 * wave(p, 0.03)
	o.neck, o.nose = 0.04 + 0.07 * wave(p, 0.16, 2), -0.05 * wave(p, 0.24, 2)
	o.look, o.tilt, o.jaw = -0.08 * wave(p, 0.03), -0.05 * wave(p, 0.34), 0.06
	paws(o, 0.1 + 0.08 * wave(p, 0.2, 2), 0.4 * wave(p, 0.1))
	tail(o, V3(-0.12 + 0.05 * wave(p, 0.36, 2), 0.14 * wave(p, 0.1), 0), V3(0.12 + 0.06 * wave(p, 0.46, 2), 0.14 * wave(p, 0.22), 0), V3(1.5 + 0.08 * wave(p, 0.58, 2), 0.16 * wave(p, 0.36), 0))
	o.EarL, o.EarR = V3(0, 0, 0.12 * wave(p, 0.4, 2)), V3(0, 0, -0.12 * wave(p, 0.4, 2))
	local _ = i
	o.BL, o.BR = V3(0, 0, 0.886), V3(0, 0, 0.886)
end
-- Бег: лёг вперёд, нос, спина и хвост одной линией; каждый толчок отрывает от снега, хвост бьёт против ноги.
function P.run(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.02 + 0.16 * wave(p, 0.41, 2)
	o.x, o.roll = -0.06 * wave(p, 0.16), 0.07 * wave(p, 0.18)
	o.pitch = LEAN - 0.1 + 0.05 * wave(p, 0.24, 2)
	o.arch = 0.05 * wave(p, 0.14, 2)
	o.yaw, o.bend = -0.12 * wave(p, 0), 0.22 * wave(p, 0.03)
	o.neck, o.nose = 0.06 + 0.08 * wave(p, 0.22, 2), 0.02 - 0.06 * wave(p, 0.3, 2)
	o.look, o.tilt, o.jaw = -0.1 * wave(p, 0.03), -0.06 * wave(p, 0.24), 0.14 + 0.08 * wave(p, 0.2, 2)
	paws(o, 0.25 + 0.16 * wave(p, 0.2, 2), 0.8 * wave(p, 0.06))
	tail(o, V3(-0.16 + 0.09 * wave(p, 0.32, 2), 0.19 * wave(p, 0.08), 0), V3(0.1 + 0.12 * wave(p, 0.42, 2), 0.17 * wave(p, 0.2), 0), V3(1.62 + 0.14 * wave(p, 0.54, 2), 0.18 * wave(p, 0.34), 0))
	o.EarL, o.EarR = V3(0.3, 0, 0.1 + 0.2 * wave(p, 0.4, 2)), V3(0.3, 0, -0.1 - 0.2 * wave(p, 0.4, 2))
	local _ = i
	o.BL, o.BR = V3(0, 0, 1.32), V3(0, 0, 1.32)
end
-- Нога в воздухе: low насколько щиколотка ниже таза, back за тазом, roll пятка вверх; всё от отвеса, корпус может лежать.
local HIP = V3(0, 1.8, 0.41)
local function dangle(o: Kit.Pose, key: string, low: number, back: number, roll: number)
	local q = A(-(o.pitch or 0), 0, 0) * V3(0, -low, back)
	o["f" .. key], o[key] = 1, V3(0.02, HIP.Y + q.Y - 0.59, HIP.Z + q.Z - 0.5)
	o["c" .. key] = (o.pitch or 0) + roll
end
-- Прыжок: вытолкнулся обеими, поджал, раскрыл веер парашютом и вынес стопы к земле.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.pitch = LEAN + keys({ { 0, 0.22 }, { 0.35, 0.16 }, { 0.75, 0.02 }, { 1, 0.1 } }, u)
	o.arch = keys({ { 0, -0.08 }, { 0.5, 0.08 }, { 1, 0.1 } }, u)
	o.neck, o.nose, o.jaw = 0.1, 0.05, 0.18
	local low = keys({ { 0, 1.62 }, { 0.14, 1.55 }, { 0.48, 0.85 }, { 0.8, 1.2 }, { 1, 1.28 } }, u)
	local back = keys({ { 0, 0.45 }, { 0.14, 0.62 }, { 0.48, 0.2 }, { 0.8, -0.28 }, { 1, -0.2 } }, u)
	local roll = keys({ { 0, 0.85 }, { 0.2, 1.05 }, { 0.55, 0.5 }, { 1, 0 } }, u)
	local split = 0.22 * hill(u, 0.15, 0.4, 0.55, 0.85)
	dangle(o, "BL", low - split, back - split, roll)
	dangle(o, "BR", low + 0.5 * split, back + 1.2 * split, roll + split - 0.1 * ease((u - 0.7) / 0.3))
	o.fBL = keys({ { 0.08, 6 }, { 0.2, 1 } }, u) -- поза набирается плавно, а стопа отпускает снег сразу
	o.fBR = o.fBL
	paws(o, 0.5 * hill(u, 0, 0.3, 0.7, 1), 0.6 * sin(u * 9))
	local open = hill(u, 0.25, 0.55, 0.9, 1.15)
	tail(o, V3(0.05 - 0.5 * open, 0, 0), V3(0.25 - 0.25 * open, 0, 0), V3(1.6 - 0.75 * open, 0, 0))
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch = -0.42, -0.16
	o.nose -= 0.12
	paws(o, 0.5, 0)
	tail(o, V3(0.05, -0.2, 0), V3(0.35, -0.2, 0), V3(1.2, 0, 0))
end

-- Клубок: нос к брюху, лапы поджаты, хвост и веер обнимают спереди. Катит его тот, кто зовёт: тело крутится вокруг CORE.
local CORE = 1.75
function P.ball(o: Kit.Pose, _: number, _: Kit.Info)
	o.y, o.pitch, o.arch, o.neck, o.nose = 0.75, 0, 1.1, -1.1, -1.75
	o.look, o.tilt, o.x, o.roll, o.jaw = 0, 0, 0, 0, 0
	o.fBL, o.fBR, o.cBL, o.cBR = 1, 1, 0.9, 0.9
	o.BL, o.BR = V3(-0.1, 0.72, 0.05), V3(-0.1, 0.72, 0.05)
	paws(o, 0.9, 0)
	tail(o, V3(1.3, 0, 0), V3(1.55, 0, 0), V3(2.75, 0, 0))
end

---------------------------------------------------------------------------
-- Веер под игроком
---------------------------------------------------------------------------
-- Хвост кладут вбок, общее lay поднимает только лежащий сзади: здесь кость поворачивается от снега в ту сторону, куда провалился лист.
local BEDS: { any } = { { "Tail", "Tail2", 0.4 }, { "Tail2", "Tail3", 0.3 }, { "Tail3" } }
function Beast.plant(b: any, _: CFrame?)
	local ground = b.rig.ground
	if b.gripped or not ground then
		return
	end
	local s, snow = b.s, 0.05 * b.s - (b.info.up or 0)
	local w = if b.freed then ease((b.t - b.freed - 0.2) / 0.3) else 1 -- раскрывается из клубка: сперва хвост выходит из-под брюха
	for _, bed in BEDS do
		local name: string, child: string?, thick: number? = bed[1], bed[2], bed[3]
		local node, list = b.rig.nodes[b.index[name]], ground.low[name]
		for _ = 1, if child then 2 else 5 do
			local bone = Kit.bone(b, name)
			local best, axis = 0.004, nil :: Vector3?
			local function check(p: Vector3, over: number)
				local r = bone.Rotation * (p * s)
				local y = bone.Y + r.Y
				if y < over then
					local flat = V3(r.X, 0, r.Z)
					local long = max(0.3 * s, flat.Magnitude)
					local a = min(1.2, math.asin(clamp((over - bone.Y) / r.Magnitude, -1, 0.95)) - math.atan2(r.Y, long))
					if a > best then
						best, axis = a, flat:Cross(V3(0, 1, 0)).Unit
					end
				end
			end
			for _, q in list do
				check(V3(q[1], q[2], q[3]), snow)
			end
			if child then
				check((b.homes[child] - b.homes[name]) / s, snow + (thick or 0) * s)
			end
			if not axis then
				break
			end
			node.rot *= CFrame.fromAxisAngle(bone:VectorToObjectSpace(axis), best * w)
		end
	end
end
-- Точка кости там, где она сейчас, для левого бока: p в мерках модели от сустава.
local function at(one: any, bone: string, p: Vector3): Vector3
	local b = one.body
	local q = Kit.bone(b, bone) * (V3(-one.side * p.X, p.Y, p.Z) * b.s)
	return V3(-one.side * q.X, q.Y, q.Z)
end
local RIDGE = { { 0, 0.37 }, { 0.4, 0.28 }, { 0.8, 0.25 }, { 1.2, 0.4 }, { 1.7, 0.5 }, { 2.2, 0.57 }, { 2.5, 0.55 }, { 2.8, 0.3 }, { 3.4, 0.27 } } -- высота листьев над осью веера под тазом и ногами, снято с сетки
local function fan(one: any, x: number, y: number): Vector3 -- верх листьев веера: y от черенка к кончикам
	return at(one, "Tail3", V3(x, y, -keys(RIDGE, y)))
end
local function ways(one: any): (Vector3, Vector3) -- куда смотрит веер и куда его лицо
	local o = at(one, "Tail3", Vector3.zero)
	return (at(one, "Tail3", V3(0, 1, 0)) - o).Unit, (at(one, "Tail3", V3(0, 0, -1)) - o).Unit
end
local function pose(o: Kit.Pose, side: number, list: { any }, t: number)
	for n, name in { "Tail", "Tail2", "Tail3" } do
		local q = {}
		for i, k in list do
			local v: Vector3 = k[1 + n]
			q[i] = { k[1], if k.rest then v else V3(v.X, v.Y * -side, v.Z * -side) }
		end
		o[name] = keys(q, t)
	end
end

---------------------------------------------------------------------------
-- Посадка
---------------------------------------------------------------------------
local AWAY, MID = 11, 1.5 -- где стоит игрок: за кончиками веера, сбоку от середины и вдоль тела, снято при росте 7
local function grow(one: any): number -- рост зависит от уровня питомца
	return one.look.height / 7
end
local LAID = 0.42 -- за сколько кладёт веер
local LIFT, SLIDE, SAT = 0.5, 0.98, 1.38 -- понёс, горка, сел
function Beast.berth(one: any): CFrame
	local side = one.side
	return (CF(side * AWAY * grow(one), 0, MID * grow(one)) * A(0, side * pi / 2, 0)):Inverse()
end
local DOWN = { V3(-0.26, -1.21, 0.04), V3(1.02, -0.62, 0.23), V3(0.66, 0.09, -0.1) }
local BOARD = {
	{ -0.24, V3(0.1, -1.5, 0), V3(0.6, -1.2, 0), V3(2.4, 0, 0) }, { -0.04, DOWN[1], DOWN[2], DOWN[3] }, { LIFT, DOWN[1], DOWN[2], DOWN[3] }, { 0.74, V3(-0.45, -0.62, 0), V3(0.5, -0.5, 0), V3(1.15, 0, 0.05) },
	{ SLIDE, V3(-1.1, -0.06, 0), V3(0, 0, 0), V3(1.72, 0, 0) }, { 1.26, V3(-1.15, 0, 0), V3(0.02, 0, 0), V3(1.8, 0, 0) },
	{ 1.44, V3(-0.5, 0, 0), V3(0.3, 0, 0), V3(1.35, 0, 0), rest = true }, { 1.95, REST[1], REST[2], REST[3], rest = true },
}
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	pose(o, side, BOARD, t)
	-- Косится на игрока, пока несёт: присел, привстал с натугой, отклонился вперёд, чтобы хвост не перевесил; сел седок, спина продавилась.
	local heave, carry, sag = hill(t, LIFT - 0.16, LIFT, LIFT + 0.04, LIFT + 0.24), hill(t, LIFT, LIFT + 0.24, 1.2, SAT + 0.1), hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.14, SAT + 0.42)
	o.look = -side * keys({ { 0, 0.95 }, { 0.5, 1 }, { 0.85, 0.75 }, { 1.2, 0.1 }, { 1.5, 0 } }, t)
	o.tilt = -side * keys({ { 0, 0.16 }, { 0.5, 0.2 }, { 1.2, 0 } }, t)
	o.y += 0.5 * hill(t, -0.42, -0.3, -0.18, 0.02) + 0.1 * (1 - ease(t / 0.3)) - 0.13 * heave + 0.04 * carry - 0.14 * sag -- последний шаг делает на высоких ногах
	if t < -0.14 then -- из клубка: ноги раскрываются вниз и встают
		local w = ease((t + 0.42) / 0.26)
		o.fBL, o.fBR, o.cBL, o.cBR = 1, 1, 0.9 * (1 - w), 0.9 * (1 - w)
		o.BL = V3(-0.1 * (1 - w), 0.72 - (0.72 + o.y) * w, 0.05)
		o.BR = o.BL
	end
	o.pitch += 0.03 * heave - 0.16 * carry + 0.05 * sag
	o.x = -side * 0.1 * hill(t, LIFT - 0.1, LIFT + 0.1, 0.74, SLIDE) -- вес веера тянет вбок, таз уходит в другую сторону
	o.roll = side * 0.06 * hill(t, LIFT - 0.1, LIFT + 0.1, 0.74, SLIDE)
	o.neck = 0.12 * carry - 0.15 * sag
	paws(o, 0.35 * heave + 0.25 * carry, 0.9 * hill(t, 0, 0.1, 0.3, LIFT) * sin(t * 17))
end
Beast.board = { view = 1.4, long = 1.9, root = 0.55, free = 1.55, sat = SAT, weight = 4, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.85 then "board" else nil, if t < 1.85 then LAID else 0.3
end }
local LEAF = { Color3.fromHex("2F9A4C"), Color3.fromHex("7CCB45"), Color3.fromHex("C4E84A"), Color3.fromHex("FFC938"), Color3.fromHex("F5852B"), Color3.fromHex("1D6A45") }
local SHED: Make.Burst = { color = LEAF[2], color2 = LEAF[4], size = 0.5, life = 1.2, speed = 6, spread = 60, gravity = 10, drag = 1.6 }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.6, life = 0.55, speed = 14, spread = 34, gravity = 58 }
-- Издалека катится клубком, раскрывается с юзом; стоял рядом, подходит сам. У игрока кладёт веер на снег.
local DIG = 0.42
local function roll(base: CFrame, s: number, angle: number, up: number): CFrame -- катится вперёд вокруг своей середины
	return base * CF(0, CORE * s + up, 0) * A(-angle, 0, 0) * CF(0, -CORE * s, 0)
end
-- В клубке хвост держится мышцами: вращение его не раскидывает.
local function grip(b: any, held: boolean)
	if b.gripped ~= held then
		b.gripped, b.freed = held, b.t
		for _, q in b.soft do
			q.g = if held then 0 else Beast.soft[q.name][3]
		end
	end
end
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.2
	b.own.side = one.side
	grip(b, one.hits.dig and left > LAID)
	if left < LAID then
		b.own.board = if one.hits.dig then -left else 0
		want, swift = "board", if one.hits.dig then 0.2 else LAID
		if one.hits.dig and left < 0.2 and not one.hits.sweep then -- веер проходит под боком и черпает снег
			one.hits.sweep = true
			local p = base * CF(one.side * 3, 0.3, -1)
			Fx.burst(p * A(0, -one.side * 0.9, 0) * A(0.5, 0, 0), 12, KICK)
			Fx.burst(p * A(0.6, 0, 0), 5, SHED)
			tools.puff(p.Position, 0.8)
			tools.hear(p.Position, "snow_shake", 1.2, 0.5)
		end
	elseif one.hits.dig then
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
			Fx.burst(CF(p + V3(0, 1, 0)), 14, SHED)
		end
		local j = clamp((t - DIG) / max(0.1, one.gap - LAID - DIG), 0, 1)
		if j < 1 then
			want, swift = "ball", 0.16
			base = roll(base, b.s, -TAU * 2 * (1 - j) ^ 1.3, -9 * (1 - ease(j / 0.2)) + 1.5 * hill(j, 0.05, 0.22, 0.24, 0.42) + 0.5 * hill(j, 0.44, 0.56, 0.58, 0.72))
			local k = math.floor(t / 0.05)
			if j > 0.25 and k ~= b.own.trail then
				b.own.trail = k
				Fx.burst(base.Rotation * CF(0, 0, 0) + (one.at :: CFrame).Position + V3(0, 0.4, 0), 2, if k % 2 == 0 then SHED else KICK)
			end
		end
	end
	return base, want, swift
end
-- Зовёт; веер подъехал к ногам: смотрит на него и разводит руки.
function Beast.call(one: any, t: number, left: number, to: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.5, to)
	local near = ease((LAID - 0.06 - left) / 0.3)
	s.look = s.look:Lerp(V3(0, -0.5, 0), near)
	s.back += V3(0.16 * near, 0, 0)
	s.lh, s.rh = s.lh:Lerp(V3(0.9, -0.55, -0.55), near), s.rh:Lerp(V3(0.9, -0.4, -0.55), near)
	how.reach = 0
	return s, how
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	Beast.plant(b)
	local ride = Beast.sit(one)
	local stand, low = one.doll.d.stand, one.low + (if one.doll.d.knees then 0 else 0.62)
	local d, n = ways(one)
	local face = -pi / 2 + Kit.near(math.atan2(d.X, d.Z) + pi / 2) * ease((t - 0.1) / 0.3)
	local tilt = math.asin(clamp(d.Y, -1, 1))
	local slip = ease((t - SLIDE) / (1.3 - SLIDE)) ^ 1.3
	local y = 2.05 - 1.75 * slip
	-- Присел, подпрыгнул, поставил ноги на веер и сел на него; дальше едет вместе с ним.
	local dip, sit = hill(t, 0, 0.1, 0.12, 0.24), ease((t - 0.15) / 0.32)
	local G = grow(one)
	local ground = V3(-AWAY * G, -0.5 * k * dip, MID * G)
	local seat = fan(one, 0, y) + n * (low + HIGH_SEAT) - V3(0, stand, 0)
	local fly = hill(t, LIFT, LIFT + 0.18, SLIDE, 1.2)
	local stiff = if one.doll.d.knees then 0 else 1 -- прямая нога R6 не сгибается: летит выше и держится над веером
	local s = Stance.of({}) :: Stance.Spec
	s.hip = (ground:Lerp(seat, sit) + V3(0, (0.35 + 0.9 * k) * sin(pi * clamp((t - 0.1) / 0.36, 0, 1) ^ 0.78) + (0.15 + 0.7 * max(0, stand - 3) + stiff * 0.55 + 1.8 * max(0, 1 - G) * max(stiff, min(1, 2 * (k - 1)))) * hill(t, 1.1, 1.22, 1.28, 1.42), 0)) / k
	local splash = hill(t, 0.4, 0.5, 0.52, 0.72)
	s.lean = V3(0.35 * dip + 0.16 * sin(pi * sit) - 0.28 * sit * (1 - slip) + 0.45 * tilt * sit - 0.25 * slip, face, 0)
	s.back = V3(0.3 * dip + 0.38 * sit * (1 - slip) + 0.22 * splash - 0.2 * slip, 0, 0)
	s.look = V3(face, -0.35 * (1 - sit) + 0.25 * fly - 0.15 * splash, 0)
	local function foot(x: number, late: number): Vector3
		local from = V3(-AWAY * G, 0, MID * G) + A(0, -pi / 2, 0) * V3(0.5 * k * x, 0, 0.12 * x)
		local u = ease((t - 0.17 - late) / 0.27)
		local to = fan(one, (0.32 + stiff * 0.13) * x, max(0, y - 1.55 * k / b.s)) + n * (0.3 + stiff * 0.85 + 0.25 * sin(clamp((t - SLIDE) * 9, 0, pi)))
		return from:Lerp(to, u) + V3(0, 2.5 * sin(pi * clamp((t - 0.1 - late) / 0.42, 0, 1) ^ 0.66), 0) -- сначала вверх, потом над листьями
	end
	local rf, lf = foot(1, 0), foot(-1, 0.02)
	s.rf, s.lf = rf / k, V3(-lf.X, lf.Y, lf.Z) / k
	s.rt, s.lt = V3(-face, 0.35 * sit, 0), V3(face, 0.35 * sit, 0)
	local up = V3(0.75, 1.3 + 0.15 * sin(t * 20), -0.35) -- съезжает с поднятыми руками
	s.lh, s.rh = V3(0.9, 0.2, -0.5):Lerp(up, slip), V3(0.9, 0.35, -0.5):Lerp(up, slip)
	s = Stance.mix(s, ride, ease((t - 1.2) / (SAT - 1.2)))
	local part = hill(t, 1.14, 1.26, 1.28, SAT + 0.04) -- над спиной ноги расходятся в стороны и только потом обнимают бока
	local wide = V3(0.55 + stiff * 0.40, 0.35 + stiff * 0.40, 0)
	s.lf += wide * part
	s.rf += wide * part
	if t >= SAT then
		s = ride
		local sag = hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.42)
		s.back += V3(0.42 * sag, 0, 0)
		s.look += V3(0, -0.22 * sag, 0)
	end
	if t > LIFT + 0.05 and not one.hits.up then
		one.hits.up = true
		Fx.burst(one.at * CF(side * AWAY * grow(one), 0.6, MID * grow(one)), 10, SHED)
		tools.puff((one.at * CF(side * AWAY * grow(one), 0.3, MID * grow(one))).Position, 0.8)
		tools.hear(one.at.Position, "snow_shake", 1.3, 0.6)
	elseif t > SLIDE + 0.05 and not one.hits.slid then
		one.hits.slid = true
		tools.hear(one.at.Position, "snow_shake", 1.7, 0.4)
	end
	local o: any = { step = true }
	local hold, grab = ease((t - 0.34) / 0.14) * (1 - ease((t - SLIDE) / 0.1)), ease((t - SAT + 0.08) / 0.2)
	if grab > 0 then
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
	elseif hold > 0 then -- держится за края веера
		local bone = Kit.bone(b, "Tail3")
		local function h(x: number): any
			return { at = bone * (V3(x, y - 0.25, -0.35) * b.s), n = V3(0, 1, 0), w = hold }
		end
		o.lh, o.rh = h(-0.72), h(0.72)
	end
	if side > 0 then -- Mount меняет руки местами
		o.lh, o.rh = o.rh, o.lh
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.14 -- запись на 1,28 с, управление отдаётся раньше 1,2
local OUT, SIDE = 9.9, -1.2
local HIGH, LOW = { V3(-0.48, -0.85, 0), V3(0.3, -1.5, 0), V3(1.18, 0.05, 0) }, { V3(-0.54, -1.32, -0.22), V3(0.72, -0.86, 0.17), V3(0.96, 0.08, 0.17) }
local RAMP = { { 0, REST[1], REST[2], REST[3], rest = true }, { 0.26, HIGH[1], HIGH[2], HIGH[3] }, { 0.42, HIGH[1], HIGH[2], HIGH[3] }, { 0.64, LOW[1], LOW[2], LOW[3] }, { 0.78, LOW[1], LOW[2], LOW[3] }, { 0.98, V3(-0.3, -0.75, 0), V3(0.72, 0, 0), V3(0.9, 0.1, 0) }, { 1.28, V3(-0.05, -0.45, 0), V3(0.45, -0.4, 0), V3(0.95, 0, 0) } }
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	pose(o, side, RAMP, t)
	local load, low = hill(t, 0.34, 0.46, 0.5, 0.75), hill(t, 0.4, 0.62, 0.74, 1.1)
	o.look = -side * keys({ { 0, 0 }, { 0.19, -0.4 }, { 0.32, -0.35 }, { 0.58, 0.85 }, { 1.28, 0.95 } }, t) -- отводит голову, пока над загривком идёт нога
	o.tilt = -side * 0.14 * ease((t - 0.3) / 0.3)
	o.neck = -0.2 * hill(t, 0, 0.17, 0.32, 0.52)
	o.y -= 0.1 * load + 0.2 * low
	o.roll = -side * 0.06 * low
	o.x = -side * 0.08 * load
	paws(o, 0.3 * load, 0.3 * sin(t * 5))
end
Beast.leave = { long = 1.14, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.14
end }
local function away(one: any): number -- длинному телу дальше прыгать за кончики веера
	return min(OUT * grow(one) + 0.8 * max(0, one.doll.d.stand - 3), (one.free or 99) - 1)
end
function Beast.spot(one: any): CFrame
	return CF(one.side * away(one), 0, SIDE * grow(one)) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k = one.body, one.doll.k
	Beast.plant(b)
	local ride = Beast.sit(one)
	local stand, low = one.doll.d.stand, one.low
	local yaw, X, SIDE, G = pi / 2, -away(one), SIDE * grow(one), grow(one)
	local y, Z = ride.hip.Y * k, ride.hip.Z * k
	local over = 0.9 * max(0, stand - 3) + (if one.doll.d.knees then 0 else 1.1) -- длинной и прямой ноге надо больше места над загривком
	local function v(p: Vector3): Vector3
		return p / k
	end
	-- Встаёт на веер: стопы на листьях, колени согнуты; веер опускается вместе с ним.
	local c, l, r = fan(one, 0, 1.55), fan(one, -0.2, 1.1) , fan(one, -0.2, 2)
	local knee = if one.doll.d.knees then k else 0.1
	local bow = 0.95 * knee
	local S: any = {
		hip = { { 0, ride.hip }, { 0.13, ride.hip + V3(-0.1, 0.3 + over, 0) }, { 0.28, v(V3(-2.1 * G, y + 0.6 + over, Z)) }, { 0.42, v(c - V3(0, 0.45 * knee, 0)) }, { 0.52, v(c - V3(0, bow, 0)) }, { 0.63, v(c - V3(0.5, 0.2 * knee, 0)) }, { 0.76, v(V3(X + 0.9, 0.9, SIDE)) }, { 0.88, v(V3(X, -0.62, SIDE)) }, { 1, v(V3(X, -0.6, SIDE)) }, { 1.28, v(V3(X, 0, SIDE)) } },
		lean = { { 0, ride.lean }, { 0.14, V3(0, 0.55, 0) }, { 0.28, V3(-0.1, yaw, 0) }, { 0.5, V3(0.3, yaw, 0) }, { 0.66, V3(0.14, yaw, 0) }, { 0.9, V3(0.3, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.28, V3(0.1, 0, 0) }, { 0.52, V3(0.4, 0, 0) }, { 0.7, V3(0.1, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.14, V3(0.9, -0.35, 0) }, { 0.5, V3(yaw, -0.35, 0) }, { 0.95, V3(yaw, -0.2, 0) }, { 1.28, V3(yaw, 0.05, 0) } },
		rf = { { 0, ride.rf }, { 0.09, v(V3(1.6, y + 1.7 + over, Z - 0.9)) }, { 0.17, v(V3(0, y + 2.4 + 1.5 * over, Z - 1.4)) }, { 0.27, v(V3(-2.6 * G, y + 1.6 + over, Z - 1)) }, { 0.4, v(r) }, { 0.6, v(r) }, { 0.7, v(V3(X + 1.5, 2.8, SIDE - 0.5)) }, { 0.8, v(V3(X - 0.3, 0, SIDE - 0.46)), hold = true }, { 1.28, v(V3(X - 0.1, 0, SIDE - 0.45)) } },
		lf = { { 0, ride.lf }, { 0.14, v(V3(2.5, y + 1, Z)) }, { 0.28, v(V3(3.3, y + 0.3, Z)) }, { 0.4, v(V3(-l.X, l.Y, l.Z)) }, { 0.66, v(V3(-l.X, l.Y, l.Z)) }, { 0.77, v(V3(-X - 1.3, 2.3, SIDE + 0.4)) }, { 0.87, v(V3(-X + 0.2, 0, SIDE + 0.46)), hold = true }, { 1.28, v(V3(-X, 0, SIDE + 0.45)) } },
		lt = { { 0, ride.lt }, { 0.28, V3(yaw, 0.15, 0) }, { 1.28, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.28, V3(-yaw, 0.15, 0) }, { 1.28, V3(-yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.28, V3(1, 0.1, 0.1) }, { 0.5, V3(1.1, -0.15, -0.35) }, { 0.72, V3(1, 0.3, 0) }, { 0.95, V3(0.6, -1, -0.6) }, { 1.28, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.28, V3(1, 0.25, 0) }, { 0.5, V3(1.1, 0, -0.35) }, { 0.72, V3(1, 0.4, 0) }, { 0.95, V3(0.6, -1, -0.6) }, { 1.28, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.1) / 0.14) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.04) / 0.14) }
	local _ = stand + low
	return s, o
end

---------------------------------------------------------------------------
-- Трюк «грозный куст», 4,5 с: услышал что-то, замер; чешуя встаёт дыбом волной от макушки к хвосту, зверь вырастает на задних, веер стоит над плечом седока, притопывает раз и другой; подпрыгнул и грохнулся обеими; чешуя волной легла, а он сам себя застеснялся, спрятал морду и подглядывает.
---------------------------------------------------------------------------
local LONG = 4.5
local WAVE, TALL, LEAP, HOME = 0.5, 0.92, 2.66, 3.2 -- пошла волна, встал в рост, оторвался, приземлился
local STAMP = { 1.56, 2.06 } -- притопнул левой, правой
local function bristle(t: number, z: number): number -- насколько стоит чешуя; z 0 у макушки, 1 у веера
	local u = (t - WAVE - 0.42 * z) / 0.2
	return ease(u) * (1 + 0.25 * sin(pi * clamp(u - 0.7, 0, 1))) * (1 - ease((t - HOME - 0.06 - 0.42 * z) / 0.22))
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t, way = (i.own.trick or 0) * LONG, -(i.own.view or 1)
	breathe(o, i.t)
	local hark, duck = hill(t, 0, 0.14, 0.4, 0.55), hill(t, 0.34, 0.56, 0.66, TALL)
	local tall = hill(t, WAVE + 0.1, TALL + 0.06, LEAP - 0.3, LEAP - 0.1)
	local aim, fly = hill(t, LEAP - 0.34, LEAP - 0.12, LEAP - 0.04, LEAP + 0.08), hill(t, LEAP, LEAP + 0.1, HOME - 0.1, HOME)
	local slam, shy = hill(t, HOME - 0.02, HOME + 0.07, HOME + 0.1, HOME + 0.36), hill(t, HOME + 0.34, HOME + 0.56, LONG - 0.3, LONG - 0.02)
	local peek = hill(t, HOME + 0.66, HOME + 0.76, LONG - 0.42, LONG - 0.28)
	local calm = 1 - max(hark, duck, tall, aim, fly, slam, shy)
	local hum = bristle(t, 0.5) * (1 - 0.7 * fly) -- дрожит, пока стоит дыбом
	local q = sin(t * 31)
	o.x, o.roll, o.look, o.tilt = o.x * calm, o.roll * calm, o.look * calm, o.tilt * calm
	o.y += -0.34 * duck + 0.34 * tall - 0.36 * aim - 0.42 * slam + 0.02 * hum * q
	local u = clamp((t - LEAP) / (HOME - LEAP), 0, 1)
	o.y += 4 * 1.05 * u * (1 - u)
	o.pitch += -0.1 * duck + 0.42 * tall + 0.1 * aim + 0.34 * fly * (1 - u) - 0.1 * slam
	o.z = -0.3 * tall - 0.12 * aim
	o.swell += 0.12 * max(tall, fly)
	-- Голова держит дорогу: корпус задрался, шея сложилась.
	o.neck = 0.1 * hark - 0.15 * duck - 0.16 * tall - 0.14 * fly - 0.22 * shy
	o.nose += 0.12 * hark - 0.15 * duck - 0.14 * tall - 0.55 * shy + 0.35 * peek + 0.2 * slam
	o.look += 0.7 * way * hark + 0.45 * way * tall * sin((t - TALL) * 3.9) + 0.5 * way * peek
	o.tilt += 0.18 * way * hark + 0.05 * hum * q + 0.2 * peek
	o.jaw += 0.45 * tall + 0.3 * fly + 0.25 * slam
	o.roll += 0.03 * hum * q
	o.twist = 0.03 * hum * sin(t * 31 - 0.8)
	o.EarL, o.EarR = o.EarL - V3(0, 0, 0.35 * hark + 0.3 * tall), o.EarR + V3(0, 0, 0.35 * hark + 0.3 * tall)
	-- Передние: сжал, раскинул, как может; потом ладони к морде.
	paws(o, 0.35 * duck + 0.5 * aim + 0.95 * shy, 0.35 * sin(t * 1.7) * calm + 0.25 * hum * q)
	local wide = max(tall, fly)
	o.ArmL1 += V3(0.45, 0, -1.05) * wide
	o.ArmR1 += V3(0.45, 0, 1.05) * wide
	o.ArmL2 -= V3(0.2, 0, 0.35) * wide
	o.ArmR2 -= V3(0.2, 0, -0.35) * wide
	-- Притопы: вес на другую ногу, колено вверх, удар.
	for n, at in STAMP do
		local up, hit = hill(t, at - 0.26, at - 0.1, at - 0.07, at), hill(t, at - 0.01, at + 0.05, at + 0.08, at + 0.24)
		local s = if n == 1 then 1 else -1
		o.x += 0.16 * s * up
		o.roll -= 0.1 * s * up
		o.y -= 0.14 * hit
		if up > 0.02 then
			local key = if n == 1 then "BL" else "BR"
			o["f" .. key], o[key], o["c" .. key] = min(1, up * 5), V3(0.05 * up, 0.5 * up, -0.05 * up), 0.35 * up
		end
	end
	if t > LEAP + 0.02 and t < HOME then
		local low = keys({ { 0, 1.62 }, { 0.2, 1.5 }, { 0.5, 0.95 }, { 1, 1.25 } }, u)
		local back = keys({ { 0, 0.3 }, { 0.2, 0.5 }, { 0.5, 0.15 }, { 1, -0.1 } }, u)
		local turn = keys({ { 0, 0.7 }, { 0.2, 0.95 }, { 0.5, 0.4 }, { 1, 0 } }, u)
		dangle(o, "BL", low, back, turn)
		dangle(o, "BR", low + 0.07, back + 0.1, turn + 0.08)
	end
	-- Веер: обёрнут вокруг, потом встал флагом сбоку от седока и трепещет; в прыжке раскрыт; лёг последним.
	local flag = max(tall, aim, fly)
	local open = 0.14 * bristle(t, 1) * sin(t * 31 - 1.5)
	o.Tail = o.Tail:Lerp(V3(0.1, 0.95 * way, 0), flag):Lerp(V3(0.05, 0.5 * way, 0), slam)
	o.Tail2 = o.Tail2:Lerp(V3(-0.2, 0.15 * way + 0.5 * open, 0), flag):Lerp(V3(0.35, 0.3 * way, 0), slam)
	o.Tail3 = o.Tail3:Lerp(V3(0.1, -0.1 * way + open, 0), flag):Lerp(V3(0.5, 0.2 * way, 0), slam)
	o.Tail3 += V3(-0.1, 0, 0) * duck
end
Beast.trick = { long = LONG, sound = (TALL - 0.1) / LONG, event = "big" }

-- Чешуя дыбом: пластины растут из своих мест на теле и туда же ложатся. Кость, корень в мерках, длина, куда по волне.
local HUE = { Color3.fromHex("2F9A4C"), Color3.fromHex("7CCB45"), Color3.fromHex("F5B52B") }
local PLATE: { any } = {
	{ "Head", V3(0, 3.98, -0.8), 1.05, 0 }, { "Head", V3(-0.42, 3.86, -0.62), 1, 0.06 }, { "Head", V3(0.42, 3.86, -0.62), 1, 0.06 },
	{ "Chest", V3(-0.72, 3, -0.05), 0.85, 0.25 }, { "Chest", V3(0.72, 3, -0.05), 0.85, 0.25 },
	{ "Body", V3(-0.62, 2.15, 1.05), 1.15, 0.45 }, { "Body", V3(0.62, 2.15, 1.05), 1.15, 0.45 }, { "Body", V3(0, 2.05, 1.35), 1.3, 0.5 },
	{ "Tail", V3(-0.42, 1.55, 1.6), 1.25, 0.6 }, { "Tail", V3(0.42, 1.55, 1.6), 1.25, 0.6 }, { "Tail", V3(0, 1.48, 1.95), 1.3, 0.7 },
	{ "Tail2", V3(-0.5, 1.45, 2.35), 0.9, 0.82 }, { "Tail2", V3(0.5, 1.45, 2.35), 0.9, 0.82 }, { "Tail2", V3(0, 1.45, 2.5), 0.9, 0.88 },
}
local function plates(one: any, t: number, tools: any)
	local b, base: CFrame = one.body, one.at
	for n, q in PLATE do
		local p: Vector3, key = q[2], "plate" .. n
		local w = bristle(t, q[4])
		if w > 0.03 and t < LONG - 0.1 then
			local raise = 0.1 + 0.85 * w + 0.07 * w * sin(t * 33 + n * 2.1)
			local size = q[3] * (0.45 + 0.55 * min(1, w)) * b.s
			local root = Kit.bone(b, q[1]) * CF(p * b.s - b.homes[q[1]]) * A(0, 0, -p.X) * A(0, 0.7 * p.X, 0) * A(-raise, 0, 0)
			tools.thing(one, key, "ask2_leaf", V3(size, 0.17 * size, 0.55 * size), base * root * CF(0, -0.08 * b.s, 0.42 * size) * A(0, pi / 2, 0), HUE[n % 3 + 1])
		else
			tools.bare(one, key)
		end
	end
	-- Пять листиков со снега у лап: подбросило ударом, порхнули и легли.
	local v = t - HOME
	for n = 1, 5 do
		local a = n * TAU / 5 + 0.5
		local key = "leaf" .. n
		if v > 0 and v < 1 then
			local fall = min(v, 0.62 + 0.03 * n)
			local out = (1.5 + 1.5 * (1 - math.exp(-4 * fall))) * b.s
			local y = max(0.06, (5.2 + 0.5 * n) * fall - 8.5 * fall * fall)
			local flat = ease((v - 0.5) / 0.15)
			local size = 0.72 * (1 - ease((v - 0.78) / 0.2))
			tools.thing(one, key, "ask2_leaf", V3(1, 0.15, 0.55) * max(0.02, size), base * CF(cos(a) * out, y, sin(a) * out) * (A(7 * fall + n, a, 4 * fall):Lerp(A(0, a + n, 0), flat)), HUE[n % 3 + 1])
		else
			tools.bare(one, key)
		end
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame, G = b.own, one.at, grow(one)
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	own.soar = 1.2 * hill(t, LEAP, LEAP + 0.2, HOME - 0.14, HOME + 0.2)
	plates(one, t, tools)
	-- 1…4 треск волны, 5 встал, 6 и 7 притопы, 8 оторвался, 9 грохнулся, 10…13 чешуя ложится.
	local n = if t < WAVE then 0 elseif t < TALL then 1 + math.floor((t - WAVE) / 0.106) elseif t < STAMP[1] then 5 elseif t < STAMP[2] then 6 elseif t < LEAP then 7 elseif t < HOME then 8 elseif t < HOME + 0.1 then 9 else min(13, 10 + math.floor((t - HOME - 0.1) / 0.12))
	if n > own.lit then
		own.lit = n
		if n <= 4 then
			tools.hear(base.Position, "snow_shake", 1.35 + 0.12 * n, 0.5)
		elseif n == 5 then
			tools.hear(base.Position, "snow_shake", 0.8, 0.9)
			tools.puff(base.Position, 0.8)
		elseif n == 6 or n == 7 then
			local side = if n == 6 then -1 else 1
			local p = base * CF(side * 0.75 * G, 0.2, -0.5 * G)
			Fx.burst(p * A(0.9, 0, 0), 8, KICK)
			Fx.burst(p * A(-0.9, 0, 0), 5, KICK)
			tools.hear(p.Position, "land", 1.15, 0.55)
			Kit.hit(b, 1.4 * b.s)
		elseif n == 8 then
			Fx.burst(base * CF(0, 0.3, 0.6) * A(0.7, pi, 0), 10, KICK)
			tools.hear(base.Position, "jump", 0.95, 0.8)
		elseif n == 9 then
			for k = 0, 7 do
				Fx.burst(base * A(0, k * TAU / 8, 0) * CF(0, 0.3, -1.4 * G) * A(-0.45, 0, 0), 4, KICK)
			end
			tools.puff(base.Position, 1.7)
			tools.hear(base.Position, "land", 0.8, 1)
			Kit.hit(b, 4 * b.s)
		else
			tools.hear(base.Position, "snow_shake", 1.9 - 0.12 * (n - 9), 0.4)
		end
	end
	-- Седок: оглянулся вместе с ним; его тянет назад, он ложится на загривок и держится; на притопах вздрагивает, машет; в прыжке отрывается от седла и садится обратно глубоко; гладит застенчивого по шее.
	local hark, tall = hill(t, 0.06, 0.24, 0.45, 0.62), hill(t, WAVE + 0.16, TALL + 0.12, LEAP - 0.28, LEAP - 0.06)
	local wave2, air = hill(t, 1.1, 1.3, LEAP - 0.5, LEAP - 0.26), hill(t, LEAP + 0.02, LEAP + 0.16, HOME - 0.14, HOME + 0.04)
	local slam, pat = hill(t, HOME, HOME + 0.08, HOME + 0.12, HOME + 0.44), hill(t, HOME + 0.46, HOME + 0.66, LONG - 0.26, LONG - 0.04)
	local jolt = hill(t, STAMP[1], STAMP[1] + 0.06, STAMP[1] + 0.08, STAMP[1] + 0.28) + hill(t, STAMP[2], STAMP[2] + 0.06, STAMP[2] + 0.08, STAMP[2] + 0.28)
	s.back += V3(0.2 * tall + 0.16 * jolt - 0.1 * air + 0.42 * slam + 0.2 * pat, 0.15 * way * hark, 0.03 * tall * sin(t * 31 - 1))
	s.look += V3(way * (0.5 * hark + 0.5 * tall * hill(t, 1, 1.2, 1.5, 1.8)), 0.1 * tall + 0.15 * air - 0.2 * slam - 0.25 * pat, 0)
	local kick = V3(0.3, 0.4, 0.25) * air
	s.lf += kick
	s.rf += kick * 1.15
	local dodge = (if one.doll.d.knees then V3(-0.15, 0.45, -0.3) else V3(-0.3, 0.55, -1.2)) * hill(t, 0.5, 0.8, HOME - 0.1, HOME + 0.3) * (0.4 + 2 * (1 - min(1, G)) + 1.2 * max(0, one.doll.k - 1)) -- веер проходит у самой ноги: поджимает её
	if way < 0 then
		s.lf += dodge
	else
		s.rf += dodge
	end
	local far = if way < 0 then "rh" else "lh" -- машет рукой с той стороны, где нет веера
	local free = max(wave2, pat)
	if free > 0 then
		hands[far] = { free = free }
		;(s :: any)[far] = (s :: any)[far]:Lerp(V3(0.75, 1.5 - 0.2 * jolt, 0.1 + 0.22 * sin(t * 13)), wave2):Lerp(V3(-0.25, 0.1 + 0.08 * sin(t * 12), -1.35), pat)
	end
	s.hip -= V3(0, high(one) / one.doll.k, 0) -- опору ищет с той же высоты, что и Saddle.sit
	Saddle.rest(one, s, high(one) + 0.45 * air + 0.22 * tall + 0.06 * jolt)
end

---------------------------------------------------------------------------
-- Мир отвечает
---------------------------------------------------------------------------
function Beast.footfall(b: Kit.Body, _: string, where: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(where + V3(0, 0.15, 0), 0.18 + 0.25 * fast)
	if fast > 0.4 then
		Fx.burst(CF(where + V3(0, 0.2, 0)) * (b.base :: CFrame).Rotation * A(0.6, 0, 0), 2 + math.floor(3 * fast), KICK)
	end
	tools.hear(where, "step", 1.05, 0.1 + 0.14 * fast)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for k = 0, 5 do
		Fx.burst(base * CF(0, 0.3, 0) * A(0, k * TAU / 6, 0) * CF(0, 0, -1.8) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 0.7 + 0.6 * power)
end

---------------------------------------------------------------------------
-- Прощание: сложил лапки, поклонился, покраснел и спрятал нос; отвернулся, побежал, свернулся клубком и укатился в сугроб
---------------------------------------------------------------------------
local STAY, TROT, ROLL = 1.2, 0.75, 1.15
function P.nod(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local dip, shy = hill(t, 0.35, 0.55, 0.65, 0.85), hill(t, 0.75, 0.95, 1.05, 1.3)
	o.look, o.x, o.roll = -side * (0.95 - 0.5 * shy), 0, 0
	o.pitch -= 0.2 * dip
	o.neck = -0.3 * dip - 0.1 * shy
	o.nose += -0.2 * dip - 0.3 * shy
	o.tilt = -side * 0.22 * shy
	paws(o, 0.2 * dip + 0.7 * shy, 0.7 * sin(t * 12) * (1 - shy))
	local q = sin(t * 15)
	tail(o, V3(-0.3, 0.12 * q, 0), V3(0.1, 0.2 * sin(t * 15 - 0.8), 0), V3(0.75, 0.35 * sin(t * 15 - 1.6), 0)) -- виляет веером
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - STAY
	if go <= 0 then
		return s.at, "nod", 0.25, false
	end
	local rolling = go > TROT and abs(s.turn) < 0.9 or s.rolled
	s.v = min(look.run * (if rolling then 0.95 elseif abs(s.turn) > 0.8 then 0.22 else 0.7), s.v + 34 * dt)
	local curve = clamp(s.turn * 7, -5, 5) * min(1, go / 0.2) * dt
	s.turn -= curve
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
	if not rolling then
		return s.at, nil, 0.25, false
	end
	s.rolled = (s.rolled or 0) + dt
	grip(b, true)
	local u = s.rolled / ROLL
	local r = s.rolled
	s.spun = (s.spun or 0) + dt * s.v / (CORE * b.s) * ease(r / 0.4)
	local up = 2.2 * 4 * clamp(r / 0.34, 0, 1) * (1 - clamp(r / 0.34, 0, 1)) + 0.9 * sin(pi * clamp((r - 0.34) / 0.3, 0, 1))
	up += 2.4 * sin(pi * clamp((r - 0.72) / 0.36, 0, 1)) - 14 * max(0, u - 0.86) ^ 1.1 * 3
	if r > 0.34 and not s.dug then
		s.dug = true
		tools.puff(s.at.Position, 1)
		tools.hear(s.at.Position, "land", 1, 0.6)
		Fx.burst(CF(s.at.Position + V3(0, 0.5, 0)), 10, SHED)
	elseif u > 0.84 and not s.gone then
		s.gone = true
		tools.blast(s.at.Position)
		Fx.burst(CF(s.at.Position + V3(0, 1, 0)), 16, SHED)
	end
	local k = math.floor(t / 0.07)
	if k ~= own.trail then
		own.trail = k
		Fx.burst(CF(s.at.Position + V3(0, 0.4, 0)), 1, SHED)
	end
	return roll(s.at, b.s, s.spun, up), "ball", 0.28, u >= 1.1
end

return Beast :: Kit.Look
