--!strict
-- Листовой панголин. Характер: стеснительный любитель листьев, лапки сложены у груди, чуть что косится на седока; хвост-веер служит ему лопатой, подъёмником и горкой. Главный миг: намёл хвостом кучу листьев и прыгнул в неё с головой, торчит один росток.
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
	b.own.heap = false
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
-- Трюк «прыжок в листья», 4,8 с: косится на седока; хвостом намётывает перед собой кучу себе по грудь; приседает и виляет задом; ныряет в неё носом, торчит один веер и виляет; рывком вверх, листья столбом, отряхнулся, отскочил назад, седок снимает с макушки лист.
---------------------------------------------------------------------------
local LONG = 4.8
local SWEEP = { 0.5, 0.88, 1.26 } -- взмахи
local LEAP, HIT, POP, BACK, HOME = 2.02, 2.54, 2.98, 3.84, 4.26 -- прыгнул, в куче, вынырнул, отскок, встал
local FAR = -2.9 -- куда улетает тело, мерки модели
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t, way = (i.own.trick or 0) * LONG, -(i.own.view or 1)
	breathe(o, i.t)
	local plot, sweep = hill(t, 0, 0.16, 0.3, 0.45), hill(t, 0.26, 0.42, 1.36, 1.6)
	local aim, fly = hill(t, 1.46, 1.66, LEAP - 0.06, LEAP + 0.08), hill(t, LEAP, LEAP + 0.12, HIT - 0.12, HIT)
	local deep, dive = hill(t, HIT - 0.3, HIT + 0.1, BACK - 0.16, BACK), hill(t, HIT - 0.08, HIT + 0.04, POP - 0.08, POP + 0.12)
	local under = hill(t, HIT - 0.06, HIT + 0.22, POP - 0.06, POP + 0.14) -- в куче по пояс седоку
	local shake, hop = hill(t, 3.3, 3.42, 3.66, 3.8), hill(t, BACK, BACK + 0.1, HOME - 0.1, HOME)
	local calm = 1 - max(plot, sweep, aim, fly, deep, hop)
	o.x, o.roll, o.look, o.tilt = o.x * calm, o.roll * calm, o.look * calm, o.tilt * calm
	-- Взмах: таз и плечи идут против хвоста.
	local wag = way * keys({ { 0.24, 0 }, { SWEEP[1] - 0.1, 1 }, { SWEEP[1] + 0.08, -1 }, { SWEEP[2] - 0.1, -1 }, { SWEEP[2] + 0.08, 1 }, { SWEEP[3] - 0.1, 1 }, { SWEEP[3] + 0.08, -1 }, { 1.6, 0 } }, t)
	local butt = aim * sin(t * 23)
	o.look += 0.95 * way * plot + 0.4 * sweep * wag - 0.9 * way * hill(t, 3.02, 3.16, 3.22, 3.36)
	o.tilt += 0.2 * way * plot
	o.y += -0.1 * sweep - 0.3 * aim - 0.35 * deep - 0.5 * under - 0.3 * hill(t, HOME - 0.02, HOME + 0.07, HOME + 0.1, HOME + 0.34) - 0.2 * hill(t, BACK - 0.22, BACK - 0.08, BACK - 0.05, BACK + 0.04)
	o.y += 0.8 * sin(pi * clamp((t - LEAP) / (HIT - LEAP), 0, 1)) + 0.55 * sin(pi * clamp((t - BACK) / (HOME - BACK), 0, 1))
	o.z = FAR * (clamp((t - LEAP) / (HIT - LEAP), 0, 1) - ease((t - BACK) / (HOME - BACK)))
	o.pitch += -0.16 * aim - 0.1 * sweep - 0.1 * deep + keys({ { LEAP - 0.08, 0 }, { LEAP + 0.15, 0.3 }, { HIT - 0.1, -0.5 }, { HIT + 0.08, -0.6 }, { POP - 0.07, -0.56 }, { POP + 0.14, 0.24 }, { POP + 0.34, 0 } }, t) + 0.035 * under * sin(t * 15) + 0.14 * hop
	o.bend, o.twist = 0.16 * wag + 0.1 * butt, 0.07 * shake * sin(t * 29 - 0.6)
	o.x += 0.1 * butt - 0.08 * wag
	o.roll += -0.05 * butt + 0.07 * shake * sin(t * 29)
	o.neck = 0.25 * aim - 0.25 * dive + 0.2 * (deep - dive) * deep
	o.nose += 0.1 * plot + 0.1 * aim - 0.3 * dive + 0.2 * hill(t, POP, POP + 0.12, 3.2, 3.35)
	o.tilt += 0.2 * shake * sin(t * 29 + 0.7)
	o.jaw += 0.3 * hill(t, POP, POP + 0.12, 3.25, 3.4) + 0.12 * aim
	paws(o, 0.45 * aim + 0.5 * fly + 0.3 * deep, sweep * sin(t * 15) + aim * sin(t * 23))
	-- Хвост метёт по снегу; дальше лежит с дальнего от камеры бока, чтобы не закрыть ни седока, ни кучу: дрожит на вилянии, в куче торчит флажком.
	o.Tail = o.Tail:Lerp(V3(0.02, 1.15 * wag, 0), sweep):Lerp(V3(-0.3, 0.8 * way + 0.3 * butt, 0), aim):Lerp(V3(-0.35, 0.5 * way, 0), fly):Lerp(V3(-0.5 + 0.6 * under, 0.95 * way * (1 - 0.55 * under) + (0.15 + 0.15 * under) * sin(t * 15), 0), deep):Lerp(V3(-0.2, 0, 0), hop)
	o.Tail2 = o.Tail2:Lerp(V3(0.4, 0.75 * wag, 0), sweep):Lerp(V3(0.1, 0.3 * way + 0.3 * aim * sin(t * 23 - 0.8), 0), aim):Lerp(V3(0.1, 0, 0), fly):Lerp(V3(-0.1 - 0.1 * under, 0.25 * way + (0.25 + 0.1 * under) * sin(t * 15 - 0.8), 0), deep):Lerp(V3(0.2, 0, 0), hop)
	o.Tail3 = o.Tail3:Lerp(V3(0.55, 0.5 * wag, 0), sweep):Lerp(V3(0.9, 0.35 * aim * sin(t * 23 - 1.6), 0), aim):Lerp(V3(1.4, 0, 0), fly):Lerp(V3(0.95 - 0.45 * under, (0.3 + 0.2 * under) * sin(t * 15 - 1.6), 0), deep):Lerp(V3(1.3, 0, 0), hop)
	-- Ноги: стоят там, где тело; в прыжках вытянулись назад, поджались и вышли вперёд.
	o.BL, o.BR = V3(0, 0, o.z), V3(0, 0, o.z)
	local function legs(u: number, up: number)
		local low = keys({ { 0, 1.6 }, { 0.2, 1.5 }, { 0.55, 0.9 }, { 1, 1.1 } }, u)
		local back = keys({ { 0, 0.35 }, { 0.2, 0.7 }, { 0.55, 0.45 }, { 1, -0.15 } }, u) * up
		local turn = keys({ { 0, 0.7 }, { 0.2, 1 }, { 0.55, 0.5 }, { 1, 0 } }, u)
		dangle(o, "BL", low, back, turn) dangle(o, "BR", low + 0.08, back + 0.12, turn + 0.1)
	end
	if t > LEAP + 0.03 and t < HIT then
		legs((t - LEAP) / (HIT - LEAP), 1)
	elseif t > BACK + 0.03 and t < HOME then
		legs((t - BACK) / (HOME - BACK), -0.5)
	end
end
Beast.trick = { long = LONG, sound = (POP + 0.05) / LONG, event = "big" }

local FLOOD: Make.Burst = { color = LEAF[1], color2 = LEAF[4], size = 0.7, life = 1.3, speed = 17, spread = 42, gravity = 26, drag = 1.4 }
local GUSH: Make.Burst = { color = LEAF[1], color2 = LEAF[2], size = 0.75, life = 1.3, speed = 27, spread = 20, gravity = 36, drag = 0.7 }
local PILE = -6.2 -- где куча перед зверем, studs; высотой она ему по грудь
local HUE = { Color3.fromHex("2F9A4C"), Color3.fromHex("7CCB45"), Color3.fromHex("DDA136") }
local HEAP: { any } = { { V3(0, 0.95, 0), V3(5.9, 6.1, 5.5), 1 }, { V3(-1.9, 0.5, 0.7), V3(4.3, 4.3, 4.1), 2 }, { V3(1.9, 0.45, 0.5), V3(4.4, 4, 4), 2 }, { V3(0.4, 0.4, -1.8), V3(4.6, 4.1, 3.9), 1 }, { V3(-0.2, 0.3, 1.7), V3(4.4, 3.4, 3.4), 3 } }
local function crest(x: number, z: number): number -- верх кучи в этой точке
	local top = 0
	for _, q in HEAP do
		local c: Vector3, d: Vector3 = q[1], q[2] / 2
		top = max(top, c.Y + d.Y * math.sqrt(max(0, 1 - ((x - c.X) / d.X) ^ 2 - ((z - c.Z) / d.Z) ^ 2)) * (if abs(x - c.X) < d.X then 1 else 0))
	end
	return top
end
-- Листья лежат черепицей по самой куче: шесть наверху, девять поясом, девять по кромке. Каждый второй крупный.
local TILE: { any } = {}
local laid = { 0, 0, 0 }
for n = 1, 24 do
	local ring = if n % 8 < 2 then 1 elseif n % 8 < 5 then 2 else 3
	laid[ring] += 1
	local a = laid[ring] * ({ 2.1, 1.4, 1.4 })[ring] + 0.35 * ring -- через одного по кругу
	local out = V3(cos(a), 0, sin(a))
	local r = ({ 0.75, 1.9, 0 })[ring]
	if ring == 3 then
		r = 2.4
		while r < 4.6 and crest(out.X * r, out.Z * r) > 1.1 do
			r += 0.1
		end
	end
	local p = out * r
	local y = crest(p.X, p.Z)
	TILE[n] = { V3(p.X, max(0.25, y) + 0.12, p.Z), clamp(math.atan2(crest(p.X - out.X * 0.5, p.Z - out.Z * 0.5) - crest(p.X + out.X * 0.3, p.Z + out.Z * 0.3), 0.8), 0, 1), a }
end
-- Где лист: n по порядку, летит из-под веера дугой в кучу, потом рывок зверя выносит его столбом вверх.
local function leaves(one: any, t: number, tools: any, way: number)
	local base: CFrame, G = one.at, grow(one)
	local heap = keys({ { 0.86, 0 }, { 1.04, 0.45 }, { 1.24, 0.45 }, { 1.42, 0.78 }, { 1.62, 0.78 }, { 1.84, 1 } }, t)
	local push, gone, melt = ease((t - HIT + 0.1) / 0.16), ease((t - POP) / 0.16), ease((t - 4.05) / 0.6)
	local rustle = 0.05 * push * (1 - gone) + 0.03 * hill(t, 3.3, 3.4, 3.66, 3.8)
	local wide, tall = 1 + 0.14 * push + 0.12 * gone, heap * (1 - 0.1 * push) * (1 - 0.52 * gone) * (1 - 0.6 * melt)
	for w, at0 in SWEEP do
		local side = -way * (if w == 2 then -1 else 1)
		for m = 1, 8 do
			local n = (w - 1) * 8 + m
			local r1, r2, r3 = sin(n * 12.99) * 0.5 + 0.5, sin(n * 78.2) * 0.5 + 0.5, sin(n * 37.7) * 0.5 + 0.5
			local u = clamp((t - at0 - 0.016 * m) / (0.42 + 0.14 * r1), 0, 1)
			if u > 0 then
				local from = V3(side * (3 + 1.6 * r2), 0.5, 3.4 - r3)
				local tile = TILE[n]
				local a = tile[3]
				local to = V3(tile[1].X * wide, tile[1].Y * tall + rustle * 4 * sin(t * 23 + n), tile[1].Z * wide + PILE)
				local p = from:Lerp(to, u) + V3(side * 1.4 * sin(pi * u), (3.2 + 2.2 * r3) * 4 * u * (1 - u), 0)
				local lie = A(0, -tile[3], 0) * A(0, 0, -tile[2]) * A(0.25 * (r1 - 0.5), 0.9 * (r2 - 0.5), 0)
				local turn = (A(n + 7 * u, n * 2, 5 * u * (r2 - 0.3))):Lerp(lie, ease((u - 0.55) / 0.45))
				local big = if m % 2 == 1 then 1.45 + 0.35 * r3 else 0.9 + 0.3 * r3
				local v = t - POP - 0.02 - 0.03 * r1
				if v > 0 then -- столб: вверх выше седока, оттуда осыпается на снег и тает
					local up = 17 + 9 * r3
					local fall = min(v, (up + math.sqrt(up * up + 2 * 34 * p.Y)) / 34)
					local glide = (1 - math.exp(-fall * 1.1)) / 1.1 * (1.2 + 3.6 * r2)
					p += V3(cos(a) * glide, up * fall - 17 * fall * fall, sin(a) * glide)
					p = V3(p.X, max(0.12, p.Y), p.Z)
					turn = (lie * A(8 * fall * (r1 - 0.3), 3 * fall, 9 * fall * (r2 - 0.5))):Lerp(A(0.1 * sin(n), n * 2, 0.1 * cos(n)), ease((v - 1) / 0.35))
					big *= 1 - ease((t - 4.35 - 0.3 * r1) / 0.25)
				end
				if big > 0.02 then
					tools.thing(one, "leaf" .. n, "ask2_leaf", V3(2.2, 0.34, 1.33) * big * G, base * CF(p * G) * turn, HUE[n % 3 + 1])
				else
					tools.bare(one, "leaf" .. n)
				end
			end
		end
	end
	if heap > 0.01 then
		for n, q in HEAP do
			local ground: Vector3, size: Vector3 = q[1], q[2]
			local w = (0.25 + 0.75 * heap) * (1 - melt)
			local bump = 1 + rustle * sin(t * 23 + n * 1.7)
			if melt < 0.99 then
				tools.lump(one, "heap" .. n, V3(size.X * wide, size.Y * tall, size.Z * wide) * w * bump * G, base * CF((ground * V3(wide, tall, wide) + V3(0, -0.5 * melt, PILE)) * G) * A(0, n * 1.3, 0), HUE[q[3]])
			else
				tools.bare(one, "heap" .. n)
			end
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
	own.heap = t > HIT - 0.1 and t < BACK + 0.1
	own.soar = 1.1 * hill(t, LEAP, LEAP + 0.2, HIT - 0.1, HIT + 0.2)
	leaves(one, t, tools, way)
	-- 1 3 5 взмахи, 2 4 6 горсть легла, 7 толчок, 8 плюх, 9 вынырнул, 10…15 отряхивается, 16 отскочил, 17 встал.
	local n = if t < SWEEP[1] - 0.04 then 0 elseif t < SWEEP[1] + 0.5 then (if t < SWEEP[2] - 0.04 then 1 else 2) elseif t < SWEEP[3] - 0.04 then 3 elseif t < 1.7 then 4 elseif t < LEAP then 5 elseif t < HIT then 7 elseif t < POP then 8 elseif t < 3.32 then 9 elseif t < 3.72 then 10 + math.floor((t - 3.32) / 0.08) elseif t < BACK then 15 elseif t < HOME then 16 else 17
	if n > own.lit then
		own.lit = n
		if n <= 4 and n ~= 1 or n == 1 then
			local side = if n == 2 then way else -way
			local p = base * CF(side * 3.6 * G, 0.4, 3 * G)
			Fx.burst(p * A(0.9, 0, 0), 9, FLOOD)
			Fx.burst(p * A(0.7, 0, 0), 6, KICK)
			tools.hear(p.Position, "snow_shake", 1.05 + 0.12 * n, 0.8)
		elseif n == 7 then
			Fx.burst(base * CF(0, 0.3, 0.6) * A(0.7, pi, 0), 12, KICK)
			tools.hear(base.Position, "jump", 0.95, 0.8)
		elseif n == 8 then
			local p = base * CF(0, 1.4, PILE * G)
			for k = 0, 7 do
				Fx.burst(p * A(0, k * TAU / 8, 0) * CF(0, 0, -2) * A(-0.5, 0, 0), 4, FLOOD)
			end
			tools.hear(p.Position, "land", 0.85, 0.9)
			tools.hear(p.Position, "snow_shake", 0.75, 1)
			Kit.hit(b, 4 * b.s)
		elseif n == 9 then
			for k = 0, 3 do
				Fx.burst(base * CF(0, 2.5, PILE * G) * A(0, k * TAU / 4, 0) * CF(0, 0, -1.2) * A(pi / 2 - 0.12, 0, 0), 9, GUSH)
			end
			tools.hear(base.Position, "snow_shake", 0.9, 1)
			tools.hear(base.Position, "jump", 0.8, 0.7)
			Kit.hit(b, -3 * b.s)
		elseif n < 15 then
			Fx.burst(base * CF(0, 3.4, (PILE + 1) * G) * A(0, n * 2.4, 0) * A(-0.5, 0, 0), 5, SHED)
			if n % 2 == 0 then
				tools.hear(base.Position, "snow_shake", 1.5, 0.4)
			end
		elseif n == 16 then
			tools.hear(base.Position, "jump", 1.15, 0.5)
		elseif n == 17 then
			tools.puff(base.Position, 0.9)
			tools.hear(base.Position, "land", 1, 0.5)
			Kit.hit(b, 2 * b.s)
		end
	end
	-- Седок: оглядывается на хвост то через одно плечо, то через другое; прижался на вилянии; в прыжке отрывается; в куче закрылся рукой; вынырнул, трясёт головой; снимает лист с макушки.
	local look = hill(t, 0.3, 0.5, 1.3, 1.55)
	local wag = way * keys({ { 0.24, 0 }, { SWEEP[1], 1 }, { SWEEP[1] + 0.2, -1 }, { SWEEP[2], -1 }, { SWEEP[2] + 0.2, 1 }, { SWEEP[3], 1 }, { SWEEP[3] + 0.2, -1 }, { 1.6, 0 } }, t)
	local brace, air = hill(t, 1.5, 1.75, LEAP, LEAP + 0.12), hill(t, LEAP + 0.02, LEAP + 0.2, HIT - 0.16, HIT + 0.08)
	local slam, hide = hill(t, HIT, HIT + 0.08, HIT + 0.14, HIT + 0.45), hill(t, HIT - 0.12, HIT + 0.02, POP - 0.1, POP + 0.12)
	local laugh, shiver = hill(t, POP + 0.05, POP + 0.2, 3.25, 3.4), hill(t, 3.34, 3.46, 3.68, 3.84)
	local take = hill(t, HOME - 0.06, HOME + 0.1, HOME + 0.2, LONG - 0.06)
	s.back += V3(0.35 * brace - 0.2 * air + 0.45 * slam - 0.15 * laugh, 0.45 * look * -wag, 0.1 * look * wag + 0.07 * brace * sin(t * 23 - 1) - 0.12 * shiver * sin(t * 29 - 1))
	s.look += V3(-0.55 * look * wag, -0.25 * look - 0.1 * brace + 0.2 * air - 0.3 * hide + 0.25 * laugh + 0.15 * take, -0.2 * shiver * sin(t * 29 - 1.6) + 0.12 * take)
	local kick = V3(0.35, 0.45, 0.35) * air
	s.lf += kick
	s.rf += kick * 1.15
	local dodge = (if one.doll.d.knees then V3(-0.15, 0.55, -0.3) else V3(-0.3, 0.55, -1.2)) * hill(t, 1.45, 1.7, 3.7, 3.95) * (2 * (1 - min(1, G)) + 1.2 * max(0, one.doll.k - 1)) -- у малыша веер проходит у самой ноги: поджимает её
	if way < 0 then
		s.lf += dodge
	else
		s.rf += dodge
	end
	if hide > 0 or air > 0 or take > 0 then
		local free = max(air, hide, take)
		hands.rh = { free = free }
		s.rh = s.rh:Lerp(V3(0.9, 1.25, -0.4), air):Lerp(V3(-0.15, 0.85, -0.85), hide):Lerp(keys({ { HOME - 0.06, V3(0.35, 0.9, -0.6) }, { HOME + 0.14, V3(-0.1, 1.72, -0.35) }, { HOME + 0.24, V3(-0.1, 1.74, -0.3) }, { HOME + 0.4, V3(1.2, 1.2, -0.5) }, { LONG, V3(0.9, 0.4, -0.6) } }, t), take)
	end
	s.hip -= V3(0, high(one) / one.doll.k, 0) -- опору ищет с той же высоты, что и Saddle.sit
	Saddle.rest(one, s, high(one) + 0.5 * air + 0.25 * hill(t, BACK, BACK + 0.14, HOME - 0.12, HOME))
	local head = one.char:FindFirstChild("Head") :: BasePart?
	if head and t > POP and t < HOME + 0.62 then -- лист на макушке
		local top: CFrame = one.doll.man.head * CF(0.1, head.Size.Y * 0.5 + 0.14, 0) * A(0.15, 0.6, 0.2)
		local v = t - HOME - 0.24
		if v > 0 then -- смахнул
			top = CF(top.Position + base:VectorToWorldSpace(V3(5 * v, 3.5 * v - 12 * v * v, -1.5 * v))) * A(6 * v, 4 * v, 0)
		end
		tools.thing(one, "hat", "ask2_leaf", V3(1.9, 0.3, 1.15) * min(1, (t - POP) * 9), top, LEAF[5])
	else
		tools.bare(one, "hat")
	end
end

---------------------------------------------------------------------------
-- Мир отвечает
---------------------------------------------------------------------------
function Beast.footfall(b: Kit.Body, _: string, where: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	if b.own.heap then -- стоит в листьях: шуршит, снега под лапой нет
		Fx.burst(CF(where + V3(0, 0.5, 0)), 2, SHED)
		return
	end
	tools.puff(where + V3(0, 0.15, 0), 0.18 + 0.25 * fast)
	if fast > 0.4 then
		Fx.burst(CF(where + V3(0, 0.2, 0)) * (b.base :: CFrame).Rotation * A(0.6, 0, 0), 2 + math.floor(3 * fast), KICK)
		if math.random() < 0.35 * fast then -- с хвоста слетает лист
			Fx.burst((b.base :: CFrame) * Kit.bone(b, "Tail3"), 1, SHED)
		end
	end
	tools.hear(where, "step", 1.05, 0.1 + 0.14 * fast)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for k = 0, 5 do
		Fx.burst(base * CF(0, 0.3, 0) * A(0, k * TAU / 6, 0) * CF(0, 0, -1.8) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	Fx.burst(base * Kit.bone(one.body, "Tail3"), 3 + math.floor(4 * power), SHED)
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
		Fx.burst(CF(s.at.Position + V3(0, 1, 0)), 16, FLOOD)
	end
	local k = math.floor(t / 0.07)
	if k ~= own.trail then
		own.trail = k
		Fx.burst(CF(s.at.Position + V3(0, 0.4, 0)), 1, SHED)
	end
	return roll(s.at, b.s, s.spun, up), "ball", 0.28, u >= 1.1
end

return Beast :: Kit.Look
