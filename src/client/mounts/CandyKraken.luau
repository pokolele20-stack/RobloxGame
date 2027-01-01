--!strict
-- Сладкий кракен. Характер: король, который сам носит гостя. Главный миг: снимает щупальцем корону и надевает её на седока.
-- Как ходят осьминоги на самом деле: щупальце подбирается, присоски встают на дно у тела, щупальце распрямляется и толкает тело прочь; строгого порядка у щупалец нет.
-- Бег взят с их рывка «гребок всеми сразу»: медленно раскрылся, быстро сомкнул и вытянулся стрелой, щупальца пучком сзади. Касание: передние далеко впереди. Опора: тянут, пока тело не прошло над ними.
-- Толчок: задние распрямляются до конца. Вынос: пучком вдоль боков, раскрылся зонтом, поставил.
-- Числа в мерках модели (assets/models/candy_kraken.json); у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt, atan2 = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt, math.atan2
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local TAU, FLAT = pi * 2, V3(1, 0, 1)
local LONG = 4.8 -- трюк, секунды

local SNOW: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.1, life = 0.5, speed = 13, smoke = true, spread = 40, gravity = 24 }
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFE6FF"), size = 0.55, life = 0.6, speed = 20, spread = 34, gravity = 70 }

local Kraken: any = {
	height = 11.4, run = 36, soak = 0.7, nose = 8.6, zoom = 21, bounce = 12, start = 0.6, bow = 0.6, turn = 0.92, room = 13, spring = 1.05, loft = 0.12, settle = 0.2, off = 7, print = 0, fidget = true, bye = true, close = 0.74,
	seat = V3(0, 13.72, 0.65), on = "Mantle", grip = { V3(1.3, 14, -1.8) }, wide = 3.3, hang = V3(2.5, -0.5, 0), legs = {},
	pad = { { 0, 13.47, 0, 0 }, { 0, 13.62, 0.5, 0 }, { 0, 13.72, 1, 0 }, { 0, 13.72, 1.5, 0 }, { 0, 13.67, 2, 0 }, { 0.5, 13.67, 1, 0 }, { -0.5, 13.67, 1, 0 }, { 0.5, 13.67, 1.6, 0 }, { -0.5, 13.67, 1.6, 0 } },
	-- off: доля шага, на которой щупальце встаёт. На шаге задние толкают чаще остальных, поровну не делится ничего.
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.36 + 0.05 * v end, duty = 0.66, high = {}, curl = {}, hit = 0.3, off = { AL = 0, DR = 0.14, CL = 0.36, AR = 0.52, DL = 0.65, CR = 0.86 } } },
		{ name = "gallop", gait = { from = 15, rate = function(v) return 0.56 + 0.014 * v end, duty = 0.28, high = {}, curl = {}, hit = 0.55, off = { AL = 0, AR = 0.03, CL = 0.09, CR = 0.075, DL = 0.165, DR = 0.185 } } },
	},
	soft = {
		Mantle = { 1.7, 0.42, 0.1 }, FinL1 = { 2.2, 0.35, 0.3 }, FinR1 = { 2.1, 0.35, 0.3 },
		BeardBL = { 2.4, 0.3, 0.35 }, BeardBR = { 2.3, 0.3, 0.35 }, BeardCL = { 2.1, 0.3, 0.4 }, BeardCR = { 2, 0.3, 0.4 },
	},
	poses = {},
}
local P = Kraken.poses

---------------------------------------------------------------------------
-- Щупальца
---------------------------------------------------------------------------
-- home: где стоит, когда тело прямо над ним; lead: вбок от этой точки выгибается дуга; trail, sweep: пучком сзади и раскрытый зонтом.
local ARM: { [string]: any } = {
	A = { home = V3(3.5, 0.95, -5.0), out = V3(0.55, 0, -0.83), pole = V3(0.7, 0.85, 0.35), trail = V3(3.3, 2.5, 2.6), sweep = V3(5.6, 3.6, -3.6), duty = 0.21 },
	C = { home = V3(6.1, 0.95, 0.7), out = V3(1, 0, 0.1), pole = V3(0.6, 0.85, 0.45), trail = V3(3.3, 2.1, 7.2), sweep = V3(8, 3.4, -0.4), duty = 0.285 },
	D = { home = V3(3.6, 0.95, 5.0), out = V3(0.5, 0, 0.86), pole = V3(0.7, 0.85, -0.3), trail = V3(1.6, 2.5, 10), sweep = V3(5, 3.2, 4), duty = 0.28 },
}
type Arm = {
	name: string, kind: string, side: number, i: { number }, j: Vector3, v1: Vector3, v2: Vector3, l1: number, l2: number, f1: CFrame, f2: CFrame, face: number,
	mode: string, p: Vector3, from: Vector3, to: Vector3, u: number, dur: number, lift: number, off: number, off0: number, loc: Vector3, hold: CFrame, tip: CFrame?, late: number, pole: Vector3, race: boolean, hung: number, lost: boolean, -- hung: сколько секунд на снегу; lost: не дотягивается, отрывается
}
local GLIDE = V3(-0.35, 0.25, 0.5) -- скользит: пучок вытягивается ещё
local function frame(dir: Vector3, up: Vector3): CFrame -- звено вдоль dir, спинкой к up
	local x = dir:Cross(up)
	x = if x.Magnitude > 1e-3 then x.Unit else dir:Cross(V3(0.3, 0.2, 0.9)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, x:Cross(dir).Unit)
end
-- Где локоть и конец второго звена: тянется к to, дуга к pole.
local function bow(a: Arm, to: Vector3, pole: Vector3): (Vector3, Vector3, Vector3)
	local d = to - a.j
	local far = clamp(d.Magnitude, abs(a.l1 - a.l2) + 0.25 * a.l1, (a.l1 + a.l2) * 0.965)
	local dir = d.Unit
	local perp = pole - dir * pole:Dot(dir)
	perp = if perp.Magnitude > 1e-3 then perp.Unit else dir:Cross(V3(0, 0, 1)).Unit
	local along = (a.l1 ^ 2 - a.l2 ^ 2 + far * far) / (2 * far)
	return a.j + dir * along + perp * sqrt(max(0, a.l1 ^ 2 - along * along)), a.j + dir * far, perp
end
local function build(b: any): any
	local arms: { [string]: Arm }, list = {}, {}
	for _, kind in { "A", "B", "C", "D" } do
		for _, side in { -1, 1 } do
			local name = kind .. (if side < 0 then "L" else "R")
			local j, k, e = b.homes["Tent" .. name], b.homes["Tent" .. name .. "2"], b.homes["Tent" .. name .. "3"]
			local v1, v2 = k - j, e - k
			local up = if kind == "B" then V3(-side, 0, 0.2) else V3(0, 1, 0) -- куда смотрит спинка: присоски с другой стороны
			local at = if kind == "B" then V3(0, 0, 0) else V3(ARM[kind].home.X * side, ARM[kind].home.Y, ARM[kind].home.Z) * b.s
			local arm: Arm = {
				name = name, kind = kind, side = side, i = { b.index["Tent" .. name], b.index["Tent" .. name .. "2"], b.index["Tent" .. name .. "3"] }, j = j, v1 = v1, v2 = v2, l1 = v1.Magnitude, l2 = v2.Magnitude,
				f1 = frame(v1.Unit, up):Inverse(), f2 = frame(v2.Unit, up):Inverse(), face = atan2(-v2.X, -v2.Z),
				mode = "", p = Vector3.zero, from = Vector3.zero, to = Vector3.zero, u = 1, dur = 0.2, lift = 0, off = 0, off0 = 0.5, loc = if kind == "B" then e else at, hold = CFrame.identity, tip = nil, late = 0, pole = V3(0.8, -0.7, 0.1), race = false, hung = 0, lost = false,
			}
			arms[name] = arm
			table.insert(list, arm)
		end
	end
	b.arms, b.armList = arms, list
	local bones: { number } = {}
	for _, a in list do
		for _, i in a.i do
			table.insert(bones, i)
		end
	end
	b.armBones = bones
	return arms
end
local function gaitOf(name: string): Kit.Gait?
	for _, g in Kraken.gaits do
		if g.name == name then
			return g.gait
		end
	end
	return nil
end

local DEFAULT: { [string]: any } = {
	aA = Vector3.zero, aC = Vector3.zero, aD = Vector3.zero, fA = 0, fC = 0, fD = 0, fAL = 0, fAR = 0, fCL = 0, fCR = 0, -- сдвиг опоры; держит тело, а не снег
	hL = V3(7, 9.6, 1.2), hR = V3(7, 9.6, 1.2), cL = V3(0.45, 0.8, -0.3), cR = V3(0.45, 0.8, -0.3), -- поднятая пара: куда тянется, куда смотрит завиток (x наружу). Места едут вместе с куполом
	cr = 0, drum = 0, beard = 0, rip = 0, wag = 0, -- корона сдвинута на лоб; барабанит кончиками; усы; рябь завитков
}
local function mirror(v: Vector3, side: number): Vector3
	return V3(v.X * side, v.Y, v.Z)
end

-- Шаги. Место тела этого кадра известно (b.base), сами кости ставит plant.
function Kraken.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		if o[k] == nil then
			o[k] = v
		end
	end
	local arms: { Arm } = b.armList
	if not arms then
		build(b)
		arms = b.armList
	end
	b.adt = dt
	local s, base, info = b.s, b.base :: CFrame, b.info
	local gait = gaitOf(b.gait) :: any
	local going = gait ~= nil and b.state == b.gait
	local rate = if gait then gait.rate(info.speed / s ^ 0.5) / s ^ 0.5 else 1
	local race = going and b.gait == "gallop"
	b.racing = (b.racing or 0) + ((if race then 1 else 0) - (b.racing or 0)) * (1 - exp(-dt * 7))
	local yaw = b.yaw
	local function floor(p: Vector3): Vector3
		local y = b.own.floor or base.Y
		if b.ground and not b.own.floor then
			local g = (b.ground :: any)(p)
			if abs(g - base.Y) < 2.4 then
				y = g
			end
		end
		return V3(p.X, y, p.Z)
	end
	-- Место опоры: дом щупальца через t секунд; встаёт оно через land, и дальше своей длины не дотянется.
	local function spot(a: Arm, t: number, land: number): Vector3
		local q = ARM[a.kind].home + (o["a" .. a.kind] :: Vector3) * V3(1, 0, 1)
		local p = CF(base.Position + b.vel * t) * A(0, yaw + clamp(b.turn * t, -0.7, 0.7), 0) * (V3(q.X * a.side, 0, q.Z) * s)
		local root = CF(base.Position + b.vel * land) * A(0, yaw + clamp(b.turn * land, -0.7, 0.7), 0) * (a.j * FLAT)
		local d = (p - root) * FLAT
		local far = sqrt(max(1, (0.94 * (a.l1 + a.l2)) ^ 2 - (a.j.Y + 0.5 * s) ^ 2))
		return floor(root + d.Unit * min(d.Magnitude, far))
	end
	local function lift(a: Arm, to: Vector3, dur: number, high: number)
		a.from, a.to, a.u, a.dur, a.lift, a.mode, a.lost = a.p, to, 0, dur, high, "step", false
	end
	local worst, best = nil :: Arm?, 0.55 * s
	local busy = 0
	for _, a in arms do
		if a.kind == "B" then
			continue
		end
		if a.mode == "" or b.vel.Magnitude < 1 and (a.p - base.Position).Magnitude > 22 * s then
			a.p, a.mode = spot(a, 0, 0), "on"
			a.hold = A(0, yaw, 0)
		end
		if a.mode == "step" then
			busy += 1
		end
		local free = max(o["f" .. a.kind], o["f" .. a.name] or 0) > 0.5
		if free then
			if a.mode ~= "free" then
				a.mode = "free"
				a.loc = (base * b.body):PointToObjectSpace(a.p)
			end
		elseif going and gait then
			local off = gait.off[a.name] + 0.03 * sin(b.t * 0.7 + a.off0 * 9) -- у осьминога шаги не по линейке
			a.off += near((off - a.off) * TAU) / TAU * (1 - exp(-dt * 9))
			local duty = if race then ARM[a.kind].duty else gait.duty
			local u = (b.phase - a.off) % 1
			if a.mode ~= "step" and (u > duty and u < 0.95 or a.lost or a.mode == "free") then
				a.off0 = if a.mode == "free" then min(u, 0.6) else clamp(u, 0.2, 0.8)
				lift(a, a.p, 1, if race then 1.4 * s else 1.5 * s)
				a.race = race
			end
			if a.mode == "step" then
				local v = if u > a.off0 then (u - a.off0) / (1 - a.off0) elseif a.u > 0.5 then 1 else a.u
				local left = max(0, 1 - v) * (1 - a.off0) / rate
				a.to = spot(a, left + 0.5 * duty / rate, left)
				a.u = clamp(max(v, a.u), a.u, a.u + dt / 0.08)
			end
		else
			if a.mode == "free" then
				lift(a, spot(a, 0, 0), if b.state == "land" then 0.07 else 0.2, 0)
			elseif a.mode == "step" then
				if a.dur >= 1 then
					a.dur = 0.24
				end
				a.to = spot(a, (1 - a.u) * a.dur, (1 - a.u) * a.dur)
				a.u = min(1, a.u + dt / a.dur)
			else
				local miss = ((spot(a, 0, 0) - a.p) * FLAT).Magnitude
				a.late = if miss > 0.35 * s then a.late + dt else 0
				miss += if a.lost then 9 else 0
				if miss > (if b.still > 0.3 then 0.6 else 1.5) * s and miss > best then
					worst, best = a, miss
				end
			end
		end
	end
	if worst and busy < 2 then
		lift(worst, spot(worst, 0.2, 0.2), clamp(1.3 / max(1, abs(b.turn)), 0.16, 0.3), 1.1 * s)
		worst.race = false
	end
	for _, a in arms do
		if a.mode == "step" and a.u >= 1 then
			a.p, a.mode, a.hung = a.to, "on", 0
			local out = (a.to - base.Position) * FLAT
			a.hold = A(0, atan2(-out.X, -out.Z) - (if a.kind == "C" then a.face else a.face), 0)
			local power = if going and gait then gait.hit else 0.25
			Kit.hit(b, power * 1.5 * s)
			b.slap = { a = a.name, t = 0 }
			if b.onFoot then
				(b.onFoot :: any)("Tent" .. a.name, a.p, yaw, power)
			end
		elseif a.mode == "on" then
			a.hung += dt
		end
	end
	-- Корона: своё место или лоб перед седоком.
	local want = CF(V3(0, -0.41, -3.47) * s * o.cr) * A(-1.22 * o.cr, 0, 0.05 * sin(b.t * 1.3) * (1 - o.cr))
	b.crown = if b.crown then b.crown:Lerp(want, 1 - exp(-dt * 12)) else want
	o.Crown = nil
	b.rig.nodes[b.index.Crown].rot = b.crown
	for _, n in { "BeardBL", "BeardBR", "BeardCL", "BeardCR" } do
		o[n] = V3(o.beard + 0.14 * sin(b.t * 2.1 + #n + (if string.sub(n, 6, 6) == "C" then 1.3 else 0) + (if string.sub(n, 7) == "L" then 0.7 else 0)), 0, 0.08 * sin(b.t * 1.5))
	end
end

-- Кости: присоска стоит в мире, пока тело едет мимо.
-- Тянется к цели без рывка: скорость не меняется скачком, даже когда цель прыгнула.
local function chase(x: Vector3, v: Vector3, goal: Vector3, w: number, dt: number): (Vector3, Vector3)
	local d, e = x - goal, exp(-w * dt)
	local c = v + d * w
	return goal + (d + c * dt) * e, (v - c * w * dt) * e
end
local function tame(was: CFrame, now: CFrame, most: number): CFrame
	local _, turn = (was:Inverse() * now):ToAxisAngle()
	return if abs(turn) > most then was:Lerp(now, most / abs(turn)) else now
end
local function curl(b: any, a: Arm, full: CFrame, bone2: CFrame, goal: CFrame, fast: number): CFrame -- завиток догоняет, поэтому на махе отстаёт, как плеть
	local was: CFrame = a.tip or goal
	local tip = was:Lerp(goal, 1 - exp(-(b.tdt or 0) * fast)):Orthonormalize() -- без выравнивания ошибка копится кадр за кадром
	if tip.LookVector.X ~= tip.LookVector.X then -- полный разворот: оси нет, остаётся прежним
		tip = if was.LookVector.X == was.LookVector.X then was else full.Rotation * bone2
	end
	a.tip = tip
	return bone2:Inverse() * (full.Rotation:Inverse() * tip)
end
local LIE = {}
for _, name in { "AL", "AR", "BL", "BR", "CL", "CR", "DL", "DR" } do
	table.insert(LIE, { "Tent" .. name, "Tent" .. name .. "2", 0.5 })
	table.insert(LIE, { "Tent" .. name .. "2", "Tent" .. name .. "3", 0.45 })
	table.insert(LIE, { "Tent" .. name .. "3" })
end
local function above(b: any, full: CFrame, to: Vector3, over: number): Vector3 -- конец щупальца не ниже снега
	local low = (full * to).Y - (b.base :: CFrame).Y
	return if low < over then to + full:VectorToObjectSpace(V3(0, over - low, 0)) else to
end
function Kraken.plant(b: any, full: CFrame)
	local nodes, s, o = b.rig.nodes, b.s, b.o
	local dt = b.adt or 0
	b.adt, b.tdt = 0, dt
	for _, a in b.armList or {} do
		if a.kind == "B" then
			continue
		end
		local set = ARM[a.kind]
		local to: Vector3
		local home = V3(set.home.X * a.side, set.home.Y, set.home.Z) * s
		if a.mode == "free" then
			local goal = home + mirror(o["a" .. a.kind], a.side) * s
			a.loc = a.loc:Lerp(goal, 1 - exp(-dt * 13))
			to = a.loc
			a.p = (full * to) * FLAT + V3(0, (b.base :: CFrame).Y, 0)
		else
			local grip = V3(0, set.home.Y * s, 0)
			local p = a.p
			if a.mode == "step" then
				local e = ease(a.u)
				p = a.from:Lerp(a.to, e) + V3(0, a.lift * sin(pi * a.u ^ 0.8), 0)
				a.p = p
				local side = full:VectorToWorldSpace(V3(a.side, 0, 0)) -- проносит дугой наружу, мимо тела и соседей
				p += side * 0.9 * s * sin(pi * a.u)
				if a.race then -- гребок кончился: пучком вдоль боков, потом раскрылся
					local w = full:PointToObjectSpace(a.from + grip)
					local z = full:PointToObjectSpace(a.to + grip)
					local q = keys({ { 0, w }, { 0.25, mirror(set.trail, a.side) * s }, { 0.46, mirror(set.trail + GLIDE, a.side) * s }, { 0.77, mirror(set.sweep, a.side) * s }, { 1, z } }, a.u)
					p = p:Lerp(full * q - grip, b.racing)
				end
			end
			to = full:PointToObjectSpace(p + grip)
			a.loc = to
		end
		local pole = mirror(set.pole, a.side)
		if a.mode ~= "on" and (b.own.rise or 9) > 0.75 then
			to = above(b, full, to, set.home.Y * s)
		end
		local k, e, perp = bow(a, to, pole)
		if (full * k).Y < (b.base :: CFrame).Y + 0.7 * s and a.mode ~= "free" and (b.own.rise or 9) > 0.75 then -- локоть ушёл под снег: дуга вверх
			k, e, perp = bow(a, to, full:VectorToObjectSpace(V3(0, 1, 0)) + pole * 0.25)
		end
		if a.mode == "on" and (to - e).Magnitude > 0.06 * s then -- щупальце кончилось: присоска отрывается там, докуда дотянулось
			a.lost = true
			a.p = full * e - V3(0, set.home.Y * s, 0)
		end
		local w1 = frame((k - a.j).Unit, perp) * a.f1
		local w2 = frame((e - k).Unit, perp) * a.f2
		if a.mode ~= "on" and a.w1 then -- на махе звено не поворачивается быстрее живого
			w1, w2 = tame(a.w1, w1, 16 * dt), tame(a.w2, w2, 16 * dt)
		end
		a.w1, a.w2 = w1, w2
		nodes[a.i[1]].rot, nodes[a.i[2]].rot = w1, w1:Inverse() * w2
		-- Завиток: на снегу лежит, как лёг; на махе волочится за щупальцем.
		local goal, fast
		if a.mode == "on" then
			local tap = if a.kind == "A" then o.drum * max(0, sin(b.t * 15 - (if a.side < 0 then 0 else 1.3))) else 0
			local peel = ease((a.hung - 0.08) / 0.25) * 0.25 * (b.racing or 0)
			goal, fast = a.hold * A(0, a.face, 0) * A(0.5 * tap - peel, 0, 0) * A(0, -a.face, 0), 26
			goal = goal:Lerp(full.Rotation * w2, min(0.33, 0.14 / max(0.1, abs(full:VectorToWorldSpace((e - k).Unit).Y)))) -- без излома на запястье, но и не в снег
		else
			local wag = o.rip * sin(b.t * 7 + a.side)
			goal, fast = full.Rotation * w2 * A(0, a.face, 0) * A(-0.3 + wag, 0, 0) * A(0, -a.face, 0), 11
			local low = ((full * e).Y - (b.base :: CFrame).Y) / s - set.home.Y -- у самого снега расстилается, а не втыкается
			local near = 2.8 + 2.4 * (b.racing or 0)
			if low < near and (b.own.rise or 9) > 0.75 then
				local out = full:VectorToWorldSpace(e - k)
				goal = goal:Lerp(A(0, atan2(-out.X, -out.Z) - a.face, 0), ease(1.25 * (1 - low / near)))
				fast += 34 * ease(1.25 * (1 - low / near))
			end
		end
		nodes[a.i[3]].rot = curl(b, a, full, w2, goal, fast)
	end
	-- Поднятая пара: руки короля.
	local dome = Kit.bone(b, "Mantle") -- в осях земли
	local flat = b.body:Inverse()
	for _, side in { -1, 1 } do
		local x = if side < 0 then "L" else "R"
		local a: Arm? = b.arms and b.arms["B" .. x]
		if not a then
			continue
		end
		local lay: Vector3 = o["h" .. x]
		-- Подходит к игроку: рука с его стороны поднята над головой, опускается уже на посадке.
		local guest = b.own.guest :: Vector3?
		local shy = b.shy or { L = 0, R = 0 }
		b.shy = shy
		local near = if guest and guest.X * side > -s then ease((20 - ((guest * FLAT) / s - V3(6 * side, 0, 0)).Magnitude) / 8) else 0
		shy[x] += (near - shy[x]) * (1 - exp(-dt * (if near > shy[x] then 9 else 5)))
		lay = lay:Lerp(V3(6.4, 15, 4.5), shy[x])
		local goal = flat * (dome * (mirror(lay, side) * s - b.homes.Mantle))
		local look = (flat * dome).Rotation * mirror(o["c" .. x], side)
		local rib = V3(-side, 0.1, 0.2)
		local grab = b.own["grab" .. x] :: any -- держит седока или корону: точка в осях земли
		local w = b.own["hold" .. x] or 0
		if grab and w > 0 then
			goal = goal:Lerp(flat * grab, w)
			local turn = b.own["turn" .. x] :: any
			if turn then
				look = look:Lerp(flat.Rotation * turn, w)
			end
			local edge = b.own["edge" .. x] :: any
			if edge then
				rib = rib:Lerp(flat.Rotation * edge, w)
			end
		end
		local held: any = b.armPull or { L = { v = Vector3.zero, pv = Vector3.zero, w = 18 }, R = { v = Vector3.zero, pv = Vector3.zero, w = 18 } }
		b.armPull = held
		local pull = held[x]
		pull.w = if w > 0.6 then 1 else min(18 + 62 * (b.racing or 0), pull.w + 22 * dt) -- отпустил седока: рука сперва идёт по инерции, потом поднимается
		if w < 1 and pull.w < 18 then -- отпустила: сперва в сторону, дугой, потом вверх, иначе сложилась бы у плеча
			local part = clamp((18 - pull.w) / 17, 0, 1)
			goal = goal:Lerp(a.j + mirror(V3(0.8, 0.45, -0.4), side) * 0.85 * (a.l1 + a.l2), part * (1 - w))
		end
		local before = a.loc
		a.loc, pull.v = chase(a.loc, pull.v, goal, if w > 0.6 then 30 + 90 * ease((w - 0.6) / 0.38) else pull.w, dt)
		if w > 0.6 and dt > 0 then
			pull.v = (a.loc - before) / dt -- вела цель: дальше с той же скоростью
		end
		local wob = V3(0, 0.25 * s * sin(b.t * 1.7 + side), 0.25 * s * sin(b.t * 1.1 + 2 * side)) * (1 - w)
		a.pole, pull.pv = chase(a.pole, pull.pv, b.o["p" .. x] or V3(0.8, -0.7, 0.1), if w > 0.6 then 30 else min(pull.w, 14 + 30 * (b.racing or 0)), dt)
		local hand: Vector3 = a.loc + wob
		if w < 1 and (b.own.rise or 9) >= 0.75 then
			hand = hand:Lerp(above(b, full, hand, 1.1 * s), ease((1 - w) / 0.9)) -- отпускает плавно: конец у снега не подскакивает
		end
		local slack = hand - a.j
		-- У предела вытягивается всё медленнее: локоть не упирается и не выщёлкивает. Отпускает: сгибается раньше.
		local r, free = slack.Magnitude / (a.l1 + a.l2), ease((1 - w) / 0.14)
		local knee, wide = 0.91 - 0.05 * free, 0.055 + 0.045 * free
		if r > knee then
			hand = a.j + slack * ((knee + wide * (1 - exp((knee - r) / wide))) / r)
		end
		local k, e, perp = bow(a, hand, mirror(a.pole, side))
		local w1 = frame((k - a.j).Unit, -perp) * a.f1
		local w2 = frame((e - k).Unit, -perp) * a.f2
		nodes[a.i[1]].rot, nodes[a.i[2]].rot = w1, w1:Inverse() * w2
		local world = frame(full:VectorToWorldSpace(look.Unit), full:VectorToWorldSpace(rib)) * frame(V3(0.1 * side, 1, 0).Unit, V3(-side, 0, 0.2)):Inverse()
		nodes[a.i[3]].rot = curl(b, a, full, w2, world, if w > 0.6 then 30 else 13 + 7 * (b.racing or 0))
	end
	if b.armBones then
		Sea.calm(b, b.armBones, 20 - 2.4 * clamp((1 - s) * 4, 0, 1))
	end
	Sea.lie(b, LIE)
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function fins(o: any, back: number, up: number)
	o.FinL1, o.FinR1 = V3(0, back, up), V3(0, -back, -up)
end
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.5) -- дышит мантией
	o.x, o.y, o.roll = 0.16 * sin(t * 0.8), 0.1 + 0.12 * air, 0.02 * sin(t * 0.8 + 0.6)
	o.pitch, o.nose = 0.012 * sin(t * 0.6), 0.04 * sin(t * 0.7)
	o.look, o.tilt = 0.16 * sin(t * 0.45) + 0.5 * (i.own.glance or 0) * 0, 0.04 * sin(t * 0.8 - 0.6)
	o.Mantle = V3(0.02 * air, 0, 0.02 * sin(t * 0.8 - 1))
	o.jaw = 0.1 + 0.05 * sin(t * 2.3)
	fins(o, 0.18 * sin(t * 1.5 - 0.6), 0.1 * sin(t * 1.5 - 0.9))
	o.hL, o.hR = V3(7, 9.6 + 0.5 * sin(t * 1.1), 1.2), V3(7, 9.6 + 0.5 * sin(t * 1.1 + 2), 1.2) -- подбоченился: седока с боков не закрывает
	o.cr = 1
end
-- Стоит: барабанит кончиками, чешет купол, поправляет корону, оглядывает владения. Круг 13 с.
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.t + 12) % 13
	local drum = hill(t, 0.3, 0.6, 2.2, 2.5)
	local fix = hill(t, 3.4, 4, 5, 5.7)
	local peer = hill(t, 6.4, 7, 8.6, 9.3)
	local wave_ = hill(t, 10, 10.5, 11.8, 12.4)
	o.drum = drum
	o.look += -0.25 * drum + 0.7 * peer * sin((t - 6.4) * 2.1)
	o.tilt += 0.08 * drum + 0.06 * fix
	o.nose += -0.08 * drum + 0.08 * peer
	o.y += 0.7 * peer - 0.15 * drum
	-- корону поправляет правым, седоку она уже поперёк лба
	o.hR = o.hR:Lerp(V3(2.7, 14.2 + 0.25 * sin(t * 9), -1.2), fix)
	o.cR = V3(0.5, 0.8, -0.35):Lerp(V3(-0.75, 0.1, -0.6), fix)
	o.Mantle += V3(-0.05, 0, 0.05 * sin(t * 9)) * fix
	-- левым машет народу
	o.hL = o.hL:Lerp(V3(5.2 + 1.1 * sin(t * 7), 15.3, -0.6), wave_)
	o.roll += 0.03 * wave_
end
-- Шаг: каждое щупальце подбирается, ставит присоски и распрямляется. Тело плывёт ровно, качаются купол и руки.
function P.walk(o: any, p: number, i: Kit.Info)
	rest(o, i)
	o.x, o.y = 0.3 * wave(p, 0.2), 0.35 + 0.14 * wave(p, 0.1, 2)
	o.roll, o.yaw = 0.035 * wave(p, 0.3), 0.045 * wave(p, 0.55)
	o.pitch = -0.03 + 0.02 * wave(p, 0.4, 2)
	o.look = 0.1 * wave(p, 0.7)
	o.Mantle = V3(0.03 * wave(p, 0.25, 2), 0, -0.05 * wave(p, 0.45))
	o.hL, o.hR = V3(6.8, 9.4 + 0.9 * wave(p, 0.3), 2 + 1.1 * wave(p, 0.55)), V3(6.8, 9.4 - 0.9 * wave(p, 0.3), 2 - 1.1 * wave(p, 0.55))
	fins(o, 0.25 + 0.15 * wave(p, 0.5, 2), 0)
	o.rip = 0.15
end
-- Бег: раскрылся зонтом, ударил, рванул себя вперёд, задние дожали, вытянулся стрелой.
-- Гребок занимает первые 0,45 шага, дальше скользит: тяжёлое тело разгоняется резко, а летит долго.
local STROKE = { { -0.55, -0.38 }, { 0, 0 }, { 0.45, 0.62 }, { 1, 1 }, { 1.45, 1.62 } }
local SURGE = { { -0.25, 0.42 }, { 0, 0.85 }, { 0.12, 0.95 }, { 0.42, -0.95 }, { 0.6, -0.75 }, { 0.75, 0.42 - 0.25 }, { 1, 0.85 } }
function P.gallop(o: any, p: number, i: Kit.Info)
	local on = 0.75 + 0.25 * clamp((i.speed - 20) / 16, 0, 1)
	local surge = keys(SURGE, p)
	p = keys(STROKE, p)
	o.y = 0.5 + on * (0.95 * wave(p, 0.8) + 0.14 * wave(p, 0.8, 2))
	o.z = on * surge
	o.pitch = -0.1 + on * 0.21 * wave(p, 0.6)
	o.roll = 0.015 * wave(p, 0.1)
	o.nose = 0.05 * wave(p, 0.7)
	o.Mantle = V3(-0.04 - 0.13 * on * wave(p, 0.66), 0, 0)
	o.jaw = 0.22 + 0.12 * wave(p, 0.55)
	o.beard = 0.35 + 0.15 * wave(p, 0.7)
	fins(o, 0.75 + 0.35 * wave(p, 0.78), 0.1 * wave(p, 0.2))
	-- Поднятая пара гребёт вместе с остальными, только воздух: вынесла вперёд, хлестнула вдоль бока назад, понизу; возвращается поверху. Кончик опаздывает.
	for _, side in { -1, 1 } do
		local x, q = if side < 0 then "L" else "R", p + 0.03 * side
		o["h" .. x] = V3(6.6 + 0.9 * on * wave(q, 0.18), 9.3 + 2.8 * on * wave(q, 0.72), 1.2 + 6.4 * on * wave(q, 0.46) + 0.9 * wave(q, 0.1, 2))
		o["c" .. x] = V3(0.45, 0.25 - 0.85 * on * wave(q, 0.5), 0.15 + 1.05 * on * wave(q, 0.62))
		o["p" .. x] = V3(0.85, 0.75 + 0.35 * wave(q, 0.72), 0.25 * wave(q, 0.95))
	end
	o.rip, o.cr = 0.3, 1
	o.aA = V3(0, 0, 1.5) -- чужая длина не берётся: дальше передние не достанут
end
-- Прыжок: присел на всех, выстрелил собой вверх, пучок под собой; к земле раскрыл зонт.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local dart, drop = 1 - ease((u - 0.3) / 0.35), ease((u - 0.42) / 0.3)
	o.fA, o.fC, o.fD = 1, 1, 1
	o.aA = V3(-1.7, -3.2, 3.6):Lerp(V3(2.4, 0.9, 0.2), 1 - dart)
	o.aC = V3(-3.7, -3.4, 1.4):Lerp(V3(1.7, 1.2, 0), 1 - dart)
	o.aD = V3(-2, -3, 0.2):Lerp(V3(2, 1, 0.6), 1 - dart)
	o.y, o.pitch = 0.5, 0.16 * dart - 0.1 * drop
	o.Mantle = V3(0.12 * dart - 0.16 * drop, 0, 0)
	fins(o, 0.9 * dart - 0.35 * drop, 0.35 * drop)
	o.beard, o.jaw = 0.5 * dart - 0.5 * drop, 0.15 + 0.35 * drop
	o.hL, o.hR = V3(4, 8.4, 6.5):Lerp(V3(6.6, 15.4, 0.6), drop), V3(4, 8.4, 6.5):Lerp(V3(6.6, 15.4, 0.6), drop)
	o.cL, o.cR = V3(0.2, -0.6, 0.8):Lerp(V3(0.2, 1, 0), drop), V3(0.2, -0.6, 0.8):Lerp(V3(0.2, 1, 0), drop)
	o.rip, o.cr = 0.4, 1
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y, o.pitch = -1.5, -0.05
	o.aA, o.aC, o.aD = V3(1.4, 0, -0.6), V3(1.4, 0, 0), V3(1.4, 0, 0.6)
	o.Mantle = V3(-0.1, 0, 0)
	o.hL, o.hR = V3(6, 11.2, 0.6), V3(6, 11.2, 0.6)
	fins(o, -0.3, -0.2)
end
P.lie = P.land

local ELBOW = V3(0.55, 0.1, 0.85) -- локоть назад и наружу: не сквозь седока и не сквозь морду
local SCOOP = V3(0.45, 1, -0.85) -- пока подхватывает: дуга сверху и от морды, конец подныривает игроку под колени сбоку
local function crook(f: number): Vector3 -- f 1: локоть сзади, 0: спереди; между ними проходит поверху, а не через морду
	local top = V3(0.35, 1.25, 0.15)
	return if f > 0.5 then top:Lerp(ELBOW, 2 * f - 1) else SCOOP:Lerp(top, 2 * f)
end
-- Посадка: стоит низко, косится на игрока и подставляет щупальце. own.lean: сколько клонится к нему.
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local own = i.own
	local lean = own.lean or 0
	local side = own.side or -1
	o.y, o.roll, o.x = -1.1 * lean + 0.06 * sin(i.t * 2), -0.1 * side * lean, 0.35 * side * lean
	o.look, o.nose = -0.75 * side * lean, -0.1 * lean
	o.cr = own.cr or 1
	local tip = own.hat or 0 -- другим щупальцем приподнимает корону: здоровается и освобождает место
	local x, y = if side < 0 then "R" else "L", if side < 0 then "L" else "R"
	o["h" .. x] = (o["h" .. x] :: Vector3):Lerp(V3(2.6, 14.6 + 1.6 * tip, 1.2 - 3.2 * o.cr), max(tip, own.shove or 0))
	o["c" .. x] = V3(0.5, 0.8, -0.35):Lerp(V3(-0.7, 0.3, -0.5), max(tip, own.shove or 0))
	o["p" .. y] = crook(own.fling or 1)
end

---------------------------------------------------------------------------
-- Седок
---------------------------------------------------------------------------
-- Держится за вафельные зубцы короны.
local HORN = V3(1.34, 0.95, 1.95)
function Kraken.rest(b: any, side: number): Vector3
	return Kit.bone(b, "Crown") * (mirror(HORN, side) * b.s)
end
function Kraken.sit(one: any, hands: any?): Stance.Spec
	local s = Saddle.sit(one)
	local b = one.body
	-- Купол мягкий: на рывке седока вжимает, в полёте он привстаёт.
	local w = b.racing or 0
	s.back += V3(0.1 * w * wave(b.phase, 0.45), 0.05 * w * wave(b.phase, 0.1), 0)
	s.look += V3(0, 0.08 + 0.1 * w, 0)
	local _ = hands
	return s
end

---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local BESIDE, AHEAD = 6, -2.1 -- где стоит игрок сбоку от кракена
function Kraken.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * BESIDE, 0, -AHEAD)
end
local RISE = 1.45
function Kraken.enter(one: any, _: CFrame)
	one.body.own.side = one.side
	if one.hits.dig then
		one.gap = RISE
	end
end
-- Точка под тазом седока, на неё он садится. hip: сдвиг таза от стойки.
local function under(one: any, hip: Vector3): Vector3
	return hip + V3(0, one.doll.d.stand - one.low - 1.05, 0)
end
local function hold(b: any, side: number, at: Vector3?, w: number, turn: Vector3?, edge: Vector3?) -- turn: куда смотрит завиток, edge: ребро, от которого он закручен
	local x = if side < 0 then "L" else "R"
	local own: any = b.own
	own["grab" .. x], own["hold" .. x], own["turn" .. x], own["edge" .. x] = at, w, turn, edge
end
-- Завиток лежит блином: сиденье. Конец щупальца слева-спереди от седока, сам блин у него под бёдрами.
local PAN = V3(-1.5, 0, -0.5)
local function pan(b: any, side: number, seat: Vector3, turn: number, w: number)
	local spin = A(0, turn, 0)
	local at, look, edge = seat + spin * PAN, spin * V3(1, 0.06, 0), spin * V3(0, 0, -1)
	if side > 0 then
		at, look, edge = V3(-at.X, at.Y, at.Z), V3(-look.X, look.Y, look.Z), V3(-edge.X, edge.Y, edge.Z)
	end
	hold(b, side, at, w, look, edge)
end
-- Вызвали: из сугроба высовываются руки, щупальца хлопают по снегу и вытаскивают тело. Стоял рядом: подползает.
function Kraken.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t, side = one.body, one.t, one.side
	local own = b.own
	own.side = side
	local left = one.gap - t
	local near_ = ease(1 - left / 0.5)
	own.lean, own.cr = near_, 0
	own.hat = hill(t, one.gap - 0.75, one.gap - 0.45, one.gap - 0.2, one.gap)
	-- Щупальце тянется игроку под колени уже на подходе.
	local feet: CFrame = base:ToObjectSpace(one.spot)
	local big = clamp(one.doll.k - 1, 0, 0.5) -- рослого обносит шире
	local reach = ease(1 - left / 0.55) -- сперва перед мордой и поверху, потом вниз: не сквозь подходящего
	own.fling = 1 - reach
	pan(b, side, V3(-abs(feet.X) - 1 + (2 + 3 * big) * sin(pi * reach), 3.2 + 5 * (1 - ease(1 - left / 0.3)), feet.Z - 3.4 - (1.5 + 5 * big) * sin(pi * reach)), -pi / 2, 0.9 * reach)
	if not one.hits.dig then
		return base, if left < 0.45 then "offer" else nil, 0.3
	end
	local at = one.goal.Position
	base = one.goal
	local w = if t < 0.4 then ease(t / 0.4) else 1 - ease((t - 0.45) / 0.3)
	tools.mound(one, at, w, if t < 0.4 then w * sin(t * 46) else 0, 1.35 * Sea.small(one))
	if t > 0.36 and not one.hits.out then
		one.hits.out = true
		tools.blast(at)
	end
	local up = ease((t - 0.34) / 0.62)
	local deep = -13.5 * (1 - up) + 0.9 * hill(t, 0.75, 0.98, 1.0, 1.28)
	deep += Sea.hidden(t, 0.34, 3)
	own.floor, own.rise = at.Y, t
	if t > 0.95 and not one.hits.cry then
		one.hits.cry = true
		tools.hear(at, "splat", 0.6, 0.5)
	end
	local _ = dt
	return base * CF(0, deep * Sea.small(one), 0) * A(0.12 * hill(t, 0.6, 0.8, 0.9, 1.2), 0, 0), if left > 0.5 then "burst" else "offer", if left > 0.5 then 0.05 else 0.35
end
function P.burst(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.cr = 0
	o.hL, o.hR = V3(3.4 + 0.8 * sin(i.t * 11), 17.6, 0.5), V3(3.4 + 0.8 * sin(i.t * 11 + 1.5), 17.2, 0.5)
	o.cL, o.cR = V3(0.6 * sin(i.t * 11 - 0.7), 1, 0), V3(0.6 * sin(i.t * 11 + 0.8), 1, 0)
	o.aA, o.aC, o.aD = V3(0.6, 0, -0.4), V3(0.8, 0, 0), V3(0.6, 0, 0.6)
	local u = i.own.rise or 1
	if u < 0.4 then -- ещё под снегом, подобрался; выпростал и хлопнул по краям ямы
		o.fA, o.fC, o.fD = 1, 1, 1
		local w = ease((u - 0.3) / 0.1)
		o.aA, o.aC, o.aD = V3(-1.5, 9 * w, 2.4), V3(-3.4, 9 * w, 0), V3(-1.5, 9 * w, -2.4)
	end
	fins(o, 0.8, 0)
end

local SIT = 1.3
Kraken.board = { long = 1.95, root = 0.35, free = 1.34, sat = SIT, weight = 6, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.floor, own.rise = nil, nil
	own.side = one.side
	own.lean = 1 - ease((t - 0.35) / 0.6)
	own.shove = hill(t, 0.3, 0.5, 0.85, 1.05)
	own.cr = ease((t - 0.48) / 0.35)
	own.hat = 0
	own.fling = ease((t - 0.5) / 0.4)
	return "offer", 0.2
end }
-- Куда рукой: за само щупальце перед собой.
local function rope(b: any, side: number, far: number): (Vector3, Vector3)
	local a: Arm = b.arms[if side < 0 then "BL" else "BR"]
	local flat = b.body:Inverse()
	local to = (b.own["grab" .. (if side < 0 then "L" else "R")] :: any) or Vector3.zero
	local k, e = bow(a, flat * to, mirror(a.pole, side))
	k, e = b.body * k, b.body * e
	return e + (k - e).Unit * far, (k - e).Unit
end
-- Щупальце подхватило под колени, как качели: сел, взлетел, перенесло над куполом и ссадило за короной.
function Kraken.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Kraken.sit(one, nil)
	local H = ride.hip * k
	local X, Z = -BESIDE, AHEAD
	local yaw = -pi / 2
	local low = max(-0.95 * k, 0.75 - under(one, Vector3.zero).Y) -- присел до завитка, а тот лежит на снегу
	local path = {
		{ 0, V3(X, 0, Z) }, { 0.14, V3(X, -0.12, Z) }, { 0.34, V3(X - 1.1, low, Z), hold = true }, { 0.48, V3(X - 0.95, -0.1, Z + 0.1) }, { 0.78, V3(X + 0.5, 0.78 * H.Y, Z + 1) },
		{ 1.03, V3(-1.9, H.Y + 1.75, H.Z + 0.3) }, { 1.16, V3(-0.6, H.Y + 1.55, H.Z + 0.1) }, { SIT, H },
	}
	local hip: Vector3 = keys(path, t)
	local on = ease((t - 0.2) / 0.1) -- сидит на щупальце
	local off = ease((t - 1.1) / 0.1)
	local turn = yaw * (1 - ease((t - 0.55) / 0.55))
	local air = on * (1 - off)
	local swing = 0.28 * hill(t, 0.36, 0.5, 0.6, 0.8) - 0.22 * hill(t, 0.78, 0.98, 1.02, 1.2) -- рывок вверх и торможение
	local s = Stance.of({})
	s.hip = hip / k
	s.lean = V3(-0.12 * on + swing, turn, 0)
	s.back = V3(0.12 * (1 - on) + 0.1 * on + 0.8 * swing, 0, 0)
	s.look = V3(turn * (1 - 0.6 * hill(t, 0.5, 0.7, 0.9, 1.1)) , -0.25 * hill(t, 0.05, 0.2, 0.3, 0.45) - 0.35 * hill(t, 0.55, 0.75, 0.95, 1.15), 0)
	local st = one.doll.d.stand
	local spin = A(0, turn, 0)
	local function foot(side: number): Vector3
		local ground = V3(X, 0, Z) + A(0, yaw, 0) * V3(0.5 * k * side, 0, 0)
		local kick = air * sin(t * 13 + side * 0.9)
		local hang = hip + V3(0, st, 0) + spin * (V3(0.42 * side, -1.75, -1.3 + 0.35 * kick) * k * (st / 3 / k))
		local f = ground:Lerp(hang, ease((t - (if side < 0 then 0.3 else 0.34)) / 0.14))
		return V3(f.X * side, max(0, f.Y), f.Z) / k
	end
	s.lf, s.rf = foot(-1), foot(1)
	s.lt, s.rt = V3(turn, 0.3 * air, 0), V3(-turn, 0.3 * air, 0)
	-- Руки: обе за щупальце перед собой; на вершине одна взлетает от восторга.
	local whee = hill(t, 0.62, 0.78, 1.0, 1.15)
	s.lh = V3(0.4, -1.3, -0.8)
	s.rh = V3(0.4, -1.3, -0.8):Lerp(V3(0.75, 1.55, -0.1 + 0.25 * sin(t * 15)), whee)
	-- Щупальце: заходит сбоку за колени, несёт, ссадив, вытягивается туда же, откуда пришло.
	local seat = under(one, hip)
	if t < 0.34 then
		local set = under(one, V3(X - 1.1, low, Z))
		local w = ease((t - 0.05) / 0.23)
		seat = V3(X - 1, 3.2 - 1.2 * ease(t / 0.14), Z - 3.4):Lerp(V3(set.X - 0.15 * (1 - w), set.Y - 0.25 * hill(t, 0.1, 0.24, 0.26, 0.34), set.Z), w)
	elseif t > 1.04 then -- подбросил и выдернулся, седок долетает сам
		local w = (t - 1.04) / 0.2
		seat = under(one, keys(path, 1.04) :: Vector3) + V3(-3.6 * ease(w), -0.5 * w, 0.3 * w)
	end
	pan(b, one.side, seat, turn, 1 - ease((t - 1.2) / 0.25))
	local o: any = { step = t < 0.36 }
	local r1, dir = rope(b, one.side, 1.0)
	local r2: Vector3 = (rope(b, one.side, 1.5))
	if one.side > 0 then
		r1, r2 = V3(-r1.X, r1.Y, r1.Z), V3(-r2.X, r2.Y, r2.Z)
	end
	local _ = dir
	local take = hill(t, 0.16, 0.3, 1.0, 1.07)
	local horn = ease((t - 1.24) / 0.16)
	local function hand(side: number, p: Vector3, w: number): any
		if horn > 0 then
			return { at = Kraken.rest(b, side), n = V3(0.45 * side, 0.85, 0.1), w = horn }
		end
		return if w > 0 then { at = p + V3(0, 0.34, 0), n = V3(0, 1, 0), w = w } else nil
	end
	o.lh, o.rh = hand(-1, r1, take), hand(1, r2 :: Vector3, take * (1 - whee))
	s = Stance.mix(s, ride, ease((t - 1.16) / 0.16))
	-- Купол сыграл под ним: просел и подбросил.
	local push, toss = hill(t, SIT, SIT + 0.08, SIT + 0.1, SIT + 0.28), hill(t, SIT + 0.2, SIT + 0.32, SIT + 0.34, SIT + 0.5)
	s.back += V3(0.26 * push - 0.1 * toss, 0, 0)
	s.look += V3(0, -0.2 * push + 0.12 * toss, 0)
	return s, o
end

local DROP, LAND = 0.74, 0.88 -- завиток донёс до снега; обе ноги на снегу
local function aside(one: any): number -- у малыша щупальце короче: ставит ближе, иначе завиток уходил бы сквозь игрока
	return 1.5 + 6.8 * min(1, Sea.small(one))
end
Kraken.leave = { long = 1.2, off = 0.3, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.lean = ease((t - 0.25) / 0.4)
	own.cr = 1 - ease((t - 0.62) / 0.35)
	own.shove = hill(t, 0.5, 0.62, 0.9, 1.1)
	own.hat = 0
	own.fling = 1 - hill(t, 0.36, 0.66, 0.84, 1.34)
	return "offer", 0.2
end }
function Kraken.spot(one: any): CFrame
	return CF(aside(one) * one.side, 0, AHEAD) * A(0, one.side * pi / 2, 0)
end
-- Щупальце подставляет завиток сбоку; седок перескакивает на него, съезжает дугой вниз, у снега завиток пружинит, и седок спрыгивает.
local function away(seat: Vector3, t: number, k: number): Vector3 -- куда завиток уходит из-под седока
	local w = ease((t - 0.84) / 0.36)
	return seat + V3(4.5 * ease((t - 0.94) / 0.7), 0.35 * hill(t, DROP, 0.8, 0.82, 0.9) + 1.6 * w * w * k, -4.6 * w * (1 + k) / 2)
end
local function loose(t: number): number
	return 1 - ease((t - 1.02) / 1)
end
function Kraken.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Kraken.sit(one, nil)
	local H = ride.hip * k
	local X, Z = -aside(one), AHEAD
	local st = one.doll.d.stand
	local low = max(-0.95 * k, 0.75 - under(one, Vector3.zero).Y)
	local path = {
		{ 0, H }, { 0.08, H + V3(0, -0.18, 0) }, { 0.2, V3(-1.5, H.Y + 0.95, H.Z - 0.1) }, { 0.29, V3(-2.6, H.Y + 0.35, H.Z - 0.3) }, { 0.51, V3(X - 1.1, 0.6 * H.Y, Z + 0.5) },
		{ DROP, V3(X - 1, low + 0.1, Z), hold = true }, { LAND, V3(X, 0, Z), hold = true },
	}
	local hip: Vector3 = keys(path, t)
	local turn = -pi / 2 * ease((t - 0.3) / 0.38)
	local on = hill(t, 0.1, 0.24, DROP - 0.01, 0.84) -- ноги висят
	local swing = 0.3 * hill(t, 0.32, 0.48, 0.55, DROP) - 0.25 * hill(t, 0.62, DROP, DROP + 0.02, LAND) -- откинулся на спуске, кивнул на остановке
	local dip = hill(t, LAND - 0.02, LAND + 0.08, LAND + 0.1, LAND + 0.3)
	local s = Stance.of({})
	s.hip = hip / k - V3(0, 0.8 * dip, 0)
	s.lean = V3(-0.1 * on + swing + 0.24 * dip, turn, 0.3 * hill(t, 0.08, 0.16, 0.22, 0.34))
	s.back = V3(0.1 * on + 0.7 * swing + 0.25 * dip, 0, 0)
	s.look = V3(turn * (1 - 0.5 * hill(t, 0.34, 0.45, 0.55, 0.7)), -0.3 * hill(t, 0.3, 0.45, 0.62, 0.8) + 0.16 * ease((t - LAND - 0.12) / 0.16), 0)
	local spin = A(0, turn, 0)
	local function foot(side: number): Vector3
		local kick = on * sin(t * 15 + side * 0.9)
		local hang = hip + V3(0, st, 0) + spin * (V3(0.42 * side, -1.75, -1.3 + 0.3 * kick) * k * (st / 3 / k))
		local down = V3(X, 0, Z) + A(0, -pi / 2, 0) * V3(0.5 * k * side, 0, if side < 0 then 0.16 else -0.12)
		local f = hang:Lerp(down, ease((t - (if side < 0 then 0.72 else 0.74)) / 0.13))
		return V3(f.X * side, max(0, f.Y), f.Z) / k
	end
	s.lf, s.rf = foot(-1), foot(1)
	local toe = 0.35 * on
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	-- Приземлился: руки вперёд для равновесия, потом вдоль тела.
	local calm = ease((t - LAND - 0.1) / 0.2)
	s.lh, s.rh = V3(0.75, -0.55, -1.05):Lerp(V3(0.7, -1.35, -0.1), calm), V3(0.8, -0.5, -0.95):Lerp(V3(0.7, -1.35, -0.1), calm)
	s.lh = (s.lh :: Vector3):Lerp(V3(1.3, 0.25, -0.15), hill(t, 0.52, 0.62, 0.98, 1.16)) -- рука, у которой щупальце, поднята над ним
	-- Завиток: ждёт слева от купола, едет под седоком, у снега приседает и убирается туда же, откуда подходил.
	local seat = under(one, hip)
	if t < 0.3 then
		seat = under(one, keys(path, 0.3) :: Vector3) + V3(-2.4 * (1 - ease(t / 0.2)), 0.2 - 0.2 * ease((t - 0.2) / 0.1), 0)
	elseif t > DROP then
		seat = away(under(one, V3(X - 1.1, low + 0.1, Z)), t, k)
	end
	pan(b, one.side, seat, turn, ease(t / 0.24) * loose(t))
	-- Отпускает уже на прощании: оно продолжает то же движение с того же места, даже если сход оборвали ручкой.
	b.own.tail = { seat = under(one, V3(X - 1.1, low + 0.1, Z)), t = t, k = k, turn = turn }
	s = Stance.mix(ride, s, ease((t - 0.05) / 0.12))
	local o: any = { step = true }
	local take, horn = hill(t, 0.18, 0.28, 0.7, 0.78), 1 - ease((t - 0.06) / 0.09)
	local r1, r2 = (rope(b, one.side, 1.0)), (rope(b, one.side, 1.5)) :: any
	if one.side > 0 then
		r1, r2 = V3(-r1.X, r1.Y, r1.Z), V3(-r2.X, r2.Y, r2.Z)
	end
	local function hand(side: number, p: Vector3): any
		if horn > 0 then
			return { at = Kraken.rest(b, side), n = V3(0.45 * side, 0.85, 0.1), w = horn }
		end
		return if take > 0 then { at = p + V3(0, 0.34, 0), n = V3(0, 1, 0), w = take } else nil
	end
	o.lh, o.rh = hand(-1, r1), hand(1, r2)
	return s, o
end

-- Уходит: машет, обнимает себя щупальцами, проваливается в снег; последней скрывается машущая рука.
function P.sink(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = i.own.off or 0
	local w = ease((t - 0.7) / 0.4)
	o.cr = 0
	o.y = -0.6 * hill(t, 0.55, 0.8, 0.9, 1.1)
	o.aA, o.aC, o.aD = V3(-1, 0, 1.4) * w, V3(-2.4, 0, 0) * w, V3(-1, 0, -1.4) * w
	local side = i.own.side or -1
	local x, y = if side < 0 then "L" else "R", if side < 0 then "R" else "L"
	o["h" .. x] = V3(3.2 + 1.7 * sin(t * 8.5), 17.6, 0.2)
	o["p" .. x] = ELBOW:Lerp(V3(0.8, -0.7, 0.1), ease((t - 0.35) / 0.4))
	o["c" .. x] = V3(0.8 * sin(t * 8.5 - 0.8), 1, 0)
	o["h" .. y] = V3(7, 9.6, 1.2):Lerp(V3(2.4, 9.5, -4), w)
	o.look, o.nose = -0.6 * side * (1 - w), 0.1 * w
	fins(o, 0.8 * w, 0)
end
function Kraken.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side = if b.own.side then b.own.side else -1
	b.own.off, b.own.floor = t, q.at.Y
	local tail = (b.own :: any).tail
	if tail and tail.t + t < 2.02 then
		pan(b, side, away(tail.seat, tail.t + t, tail.k), tail.turn, loose(tail.t + t))
	else
		hold(b, side, nil, 0, nil)
	end
	local go = ease((t - 0.8) / 0.85)
	local last = ease((t - 1.75) / 0.35)
	if t > 0.85 and not q.dug then
		q.dug = true
		tools.hear(q.at.Position, "snow_out", 0.75, 0.6)
	end
	q.puff = (q.puff or 0) + dt
	if t > 0.85 and t < 1.7 and q.puff > 0.16 then
		q.puff = 0
		local a = t * 9
		Fx.burst(q.at * CF(3 * cos(a), 0.3, 3 * sin(a)), 5, SNOW)
	end
	if last > 0.6 and not q.gone then
		q.gone = true
		Fx.burst(q.at * CF(0, 0.4, 0), 10, SNOW)
		Fx.burst(q.at * CF(0, 0.4, 0), 10, CLOD)
		tools.hear(q.at.Position, "snow_hit", 0.9, 0.5)
	end
	return q.at * CF(0, -9 * go - 4.6 * last, 0) * A(0, 0.5 * go * side, 0), "sink", 0.25, last >= 1
end

---------------------------------------------------------------------------
-- Трюк: коронация
---------------------------------------------------------------------------
Kraken.trick = { long = LONG, sound = 2.15 / LONG, event = "big" }
local TAKE, TOP, CROWN, BACK, HOME = 0.42, 0.95, 1.45, 3.7, 4.25
local BEAT = TAU / 0.62 -- такт веселья
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local far = if (i.own.view or 1) > 0 then -1 else 1 -- корону несёт дальняя от камеры рука
	local dip = hill(t, 0, 0.24, 0.36, 0.72) -- замах с первого кадра: осел, руки врозь, косится вверх на седока
	local tall = hill(t, 0.6, 1.1, 1.35, 1.7)
	local cheer = hill(t, 2.0, 2.3, 3.4, 3.75)
	o.y = o.y * (1 - dip) - 2 * dip + 1.7 * tall - 0.5 * hill(t, CROWN, CROWN + 0.12, CROWN + 0.16, CROWN + 0.5) + 0.75 * cheer * abs(sin((t - 2) * BEAT / 2))
	o.pitch = 0.05 * tall - 0.09 * dip + 0.03 * cheer * sin((t - 2) * BEAT)
	o.nose = 0.3 * dip + 0.25 * tall + (0.2 + 0.07 * sin((t - 2) * BEAT - 0.9)) * cheer
	o.look = o.look * (1 - max(tall, cheer, dip)) + 0.2 * cheer * sin((t - 2) * BEAT / 2 + 0.6)
	o.roll = o.roll + 0.14 * dip * far + 0.085 * cheer * sin((t - 2) * BEAT / 2)
	o.x = 0.5 * cheer * sin((t - 2) * BEAT / 2 - 0.25)
	o.jaw = 0.12 + 0.75 * hill(t, 2.1, 2.3, 3.0, 3.3)
	o.beard = -0.5 * hill(t, 2.1, 2.3, 3.0, 3.3)
	o.Mantle = V3(0.1 * dip + 0.06 * tall + cheer * (0.05 + 0.05 * sin((t - 2) * BEAT - 0.7)), 0, -0.1 * cheer * sin((t - 2) * BEAT / 2 - 0.7)) -- купол опаздывает за телом
	fins(o, 0.3 * tall - 0.45 * cheer, 0.3 * cheer + 0.12 * cheer * sin(t * 20))
	local a, z = if far < 0 then "L" else "R", if far < 0 then "R" else "L"
	o["h" .. z] = V3(7, 9.6, 1.2):Lerp(V3(9.4, 11.5, -1), dip):Lerp(V3(6 + 3.2 * sin((t - 2) * BEAT / 2), 15 + 1.6 * cos((t - 2) * BEAT), 0.4), cheer)
	o["c" .. z] = V3(0.5, 0.8, -0.35):Lerp(V3(0.9 * sin((t - 2) * BEAT / 2 - 0.9), 1, 0), cheer)
	o["h" .. a] = V3(7, 9.6, 1.2):Lerp(V3(6 - 3.2 * sin((t - 2) * BEAT / 2), 15 + 1.6 * cos((t - 2) * BEAT), 0.4), cheer)
	-- Бьёт по снегу боковыми, по очереди: салют.
	for n, side in { "CL", "CR", "CL", "CR" } do
		local at = 2.05 + 0.31 * n
		if t > at - 0.27 and t < at then
			o["f" .. side] = 1
			o.aC = V3(1.4, 4.4, 0) * sin(pi * clamp((t - at + 0.27) / 0.36, 0, 1))
		end
	end
	o.aA = V3(0.8, 0, -0.5) * cheer
	o.cr = 1
end
-- Где корона в эту секунду: лоб, высоко над обоими, голова седока, снова лоб.
local function crowned(one: any, t: number): CFrame?
	local b = one.body
	local s = b.s
	local man, k = one.doll.man, one.doll.k
	local base: CFrame = one.at
	if not man.head or t < TAKE or t > HOME + 0.1 then
		return nil
	end
	local home = base * Kit.bone(b, "Mantle") * CF(b.homes.Crown - b.homes.Mantle) * CF(V3(0, -0.41, -3.47) * s) * A(-1.22, 0, 0)
	local head = one.char:FindFirstChild("Head") :: BasePart?
	local slip = hill(t, CROWN + 0.06, CROWN + 0.2, CROWN + 0.55, CROWN + 0.75) -- велика: съехала на глаза, он поправил
	local again = hill(t, 2.72, 2.95, 3.12, 3.34) -- распрыгались: поехала набок, придержал другой рукой
	local on = man.head * CF(0, (if head then head.Size.Y * 0.5 else 0.6) + 0.12 * s - (0.5 * slip + 0.18 * again) * k, -0.12 * slip * k) * A(-0.346 - 0.3 * slip, 0, 0.12 * slip - 0.34 * again)
	local top = base * CF(0, home.Position.Y - base.Y + 5.4 * s, -1.4 * s) * A(-0.2, 0, 0)
	if t < TOP then
		local u = ease((t - TAKE) / (TOP - TAKE))
		return home:Lerp(top, u)
	elseif t < CROWN then
		local u = ease((t - TOP) / (CROWN - TOP))
		local mid = top:Lerp(on, u)
		return mid + V3(0, 0.9 * sin(pi * u), 0)
	elseif t < BACK then
		return on
	end
	local u = ease((t - BACK) / (HOME - BACK))
	return on:Lerp(home, u) + V3(0, 3 * s * sin(pi * u), 0)
end
function Kraken.wear(one: any, u: number, _: any)
	local b, t = one.body, u * LONG
	local at = crowned(one, t)
	if at then
		local up = one.at * Kit.bone(b, "Mantle") * CF(b.homes.Crown - b.homes.Mantle)
		b.crown = up:ToObjectSpace(at)
		b.rig.nodes[b.index.Crown].rot = b.crown
	end
end
function Kraken.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local b, t = one.body, u * LONG
	local far = if (b.own.view or 1) > 0 then -1 else 1
	-- Рука короля идёт за короной: взяла, несёт, отпустила, потом снова.
	local c: CFrame? = crowned(one, clamp(t, TAKE + 0.001, HOME))
	if c then
		local rim = one.at:PointToObjectSpace(c * (V3(2.3 * far, 0.7, 0.3) * b.s))
		local w = max(hill(t, 0.04, TAKE - 0.04, CROWN + 0.08, CROWN + 0.4), hill(t, BACK - 0.35, BACK - 0.03, HOME, HOME + 0.35))
		hold(b, far, rim, w, V3(-0.8 * far, 0.5, 0))
	end
	local see = hill(t, 0.14, 0.4, CROWN - 0.1, CROWN)
	local slip = hill(t, CROWN + 0.02, CROWN + 0.14, CROWN + 0.5, CROWN + 0.7)
	local fix = hill(t, CROWN + 0.22, CROWN + 0.42, CROWN + 0.62, CROWN + 0.85)
	local king = hill(t, 2.15, 2.45, BACK - 0.35, BACK - 0.1)
	local bow_ = hill(t, BACK - 0.2, BACK, HOME - 0.1, HOME + 0.2)
	local sink = hill(t, CROWN - 0.02, CROWN + 0.07, CROWN + 0.1, CROWN + 0.35)
	local catch = hill(t, 2.82, 3.06, 3.2, 3.42)
	local free = hill(t, 0.16, 0.34, BACK + 0.1, HOME + 0.25)
	hands.lh, hands.rh = { free = free }, { free = free }
	s.back += V3(-0.16 * see + 0.22 * sink - 0.2 * king + 0.2 * bow_, 0.12 * king * sin(t * 2.4), 0.06 * king * sin(t * 4.8))
	s.look += V3(0, 0.55 * see - 0.3 * sink + 0.12 * king - 0.2 * bow_, 0.12 * slip + 0.2 * catch)
	-- ладони вверх под корону, поправил её правой, левую в бок, машет народу
	local lap = V3(0.45, -1.1, -0.9)
	local under_ = V3(0.35, 0.5, -0.8)
	s.lh = s.lh:Lerp(lap:Lerp(under_, see):Lerp(V3(1.05, -0.95, 0.1), king):Lerp(V3(0.3, 1.15, -0.5), catch), free)
	s.rh = s.rh:Lerp(lap:Lerp(under_, see):Lerp(V3(0.3, 1.15, -0.55), fix):Lerp(V3(0.85 + 0.3 * sin(t * 7), 1.55, -0.2), king), free)
	if t > CROWN and not one.hits.pop then
		one.hits.pop = true
		tools.hear(one.at.Position, "tok", 0.8, 0.5)
	elseif t < 0.2 then
		one.hits.pop = false
	end
end

-- Хлопок присоской: мокрый шлепок, снег веером от конца щупальца.
function Kraken.footfall(b: any, _: string, at: Vector3, power: number, tools: any)
	local out = (at - (b.base :: CFrame).Position) * FLAT
	local face = if out.Magnitude > 0.1 then CFrame.lookAlong(at + V3(0, 0.15, 0), out.Unit + V3(0, 0.55, 0)) else CF(at)
	if power > 0.4 then
		Fx.burst(face * A(-pi / 2, 0, 0), 4, CLOD)
	end
	tools.hear(at, "splat", 1.25 - 0.35 * power + 0.15 * sin(b.t * 31), 0.1 + 0.2 * power)
end
function Kraken.thud(one: any, power: number, tools: any)
	for n = 0, 5 do
		Fx.burst(one.at * A(0, n * pi / 3 + 0.4, 0) * CF(0, 0.2, -3.4) * A(-0.9, 0, 0), math.ceil(4 * power), SNOW)
	end
	tools.hear(one.at.Position, "splat", 0.65, 0.5 * power)
end

return Kraken :: Kit.Look
