--!strict
-- Хранитель в сцене спасения: заметил Бо, согнулся вокруг ладони, отлетел кувырком, два раза ударился о дорогу, проехал на брюхе, встал и пятится.
-- Позу и пружины даёт Beast, здесь путь тела, вращение и опора: в кувырке тело лежит на дороге той точкой, которая сейчас ниже всех.
-- Чем хранители отличаются друг от друга, записано в KIND.
local Animator = require(script.Parent.Animator)
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)

local Fall = {}
local V = Vector3.new
local rad, clamp, sin = math.rad, math.clamp, math.sin

export type Kind = {
	node: string, touch: Vector3, -- куда приходится ладонь: кость и точка от неё в долях роста
	mid: number, -- высота середины тела в долях роста, вокруг неё он вращается
	top: { [string]: { Vector3 } }, -- верх тела: в мерках земли (Ground) его нет, а в кувырке он на дороге. Точки от кости в единицах модели
	roll: { { number } }, -- вращение по ключам: { время, через спину, вбок, завал }
}
local KIND: { [string]: Kind } = {
	-- Волк катится кубарем: на спину, на лапы, дальше на брюхе.
	storm_wolf = {
		node = "Neck", touch = V(-0.13, 0.07, -0.13), mid = 0.42,
		top = { Body = { V(-0.18, 1.11, -1.65), V(0.24, 0.93, 0.41), V(0.74, 0.55, -2.25), V(-1.05, 0.42, 0.65), V(-0.68, 0.62, -2.05), V(1.12, 0.29, 1.01) }, Chest = { V(0, 1.95, -1.36), V(-1.08, 1.2, -2.65), V(1.08, 1.2, -2.65), V(1.3, 0.69, -0.43), V(-1.18, 1.06, -0.81), V(0.54, 0.82, 0.3) }, Neck = { V(0.1, 2.63, -0.73), V(-0.54, 2.42, -1.25), V(1.06, 1.58, -1.14), V(-0.74, 1.34, 0.62), V(0.54, 2.42, -1.25), V(0.42, -0.67, -1.22) }, Head = { V(0, 2.24, 0.62), V(0, 1.82, 2.25), V(1.12, 1.06, -0.77), V(2.06, 1.28, 0.76), V(-1.12, 1.06, -0.77), V(-2.06, 1.28, 0.76) }, Jaw = { V(-0.24, -0.39, -1.62) }, EarL = { V(-0.55, 1.57, -0.05), V(0.48, 0.1, -0.31), V(-0.5, -0.26, 0.05), V(-0.33, 0.55, -0.45), V(-0.04, -0.14, -0.43) }, EarR = { V(0.55, 1.57, -0.05), V(-0.48, 0.1, -0.31), V(0.5, -0.26, 0.05), V(0.33, 0.55, -0.45), V(0.04, -0.14, -0.43) }, LegFL1 = { V(0.24, -1.04, 0.99), V(-0.05, -0.1, -0.84) }, LegFR1 = { V(-0.24, -1.04, 0.99), V(0.05, -0.13, -0.84) }, LegFL2 = { V(0.42, -2, -0.62), V(0.52, -0.03, -0.2) }, LegFR2 = { V(-0.36, -0, -0.4), V(0.39, 0, 0.43) }, LegFL3 = { V(-0.97, -0.89, -1) }, LegFR3 = { V(-0.79, -0.77, -0.36), V(0.97, -0.89, -1) }, LegBL1 = { V(0.7, -0.74, 0.34), V(-0.09, -1.56, -1.25), V(-0.89, -0.71, -0.53) }, LegBR1 = { V(-0.4, -0.28, 0.89), V(0.84, -0.64, -0.65), V(0.09, -1.56, -1.25) }, LegBL2 = { V(0.41, -1.1, 1.4), V(-0.32, -0.02, 0.77) }, LegBR2 = { V(-0.41, -1.1, 1.4), V(-0.06, -0.22, 1.63) }, LegBL3 = { V(0.2, 0, 0.27) }, LegBR3 = { V(0.16, 0.05, 0.32), V(-0.33, 0.04, 0.13) }, TailA = { V(0.12, 0.76, 1.66), V(-0.21, 2.22, 3.09), V(-0.31, 0.84, 1.59), V(0.14, 0.17, -0.02) }, TailA2 = { V(-0.26, 3.42, 0.96), V(0.8, 1.49, 0.17), V(0.68, 3.4, 0.73), V(-0.68, 3.4, 0.73), V(-0.25, 1.66, -0.39), V(0.74, 4.58, 0.08) }, TailBL2 = { V(-0.47, 1.22, -0.47), V(-1.33, 4.96, -0.43), V(-1.47, 1.08, 0.34) }, TailBR2 = { V(0.47, 1.22, -0.47), V(1.33, 4.96, -0.43), V(1.47, 1.08, 0.34), V(0.83, 1.21, 0.83) }, TailCL = { V(-0.82, 0.02, 1.45), V(-1.68, 1.24, 2.4) }, TailCR = { V(1.68, 1.24, 2.4), V(0.82, 0.02, 1.45) }, TailCL2 = { V(-1.07, 0.81, 0.56), V(-2.01, 0.27, 0.28), V(-1.53, 2.09, -0.41), V(-0.42, 0.36, -0.42), V(-1.43, -0.28, 0.41) }, TailCR2 = { V(1.95, 0.27, -0.08), V(1.07, 0.81, 0.56), V(0.42, 0.36, -0.42), V(1.53, 2.09, -0.41), V(1.43, -0.28, 0.41) } },
		roll = { { 3.05, 0, 0, 0 }, { 3.135, 4, -4, 5 }, { 3.32, 52, -14, 16 }, { 3.837, 208, 12, 14 }, { 4.05, 285, 18, -8 }, { 4.232, 338, 14, -6 }, { 4.36, 360, 12, 0 } },
	},
}

export type Fall = {
	rig: Rig.Rig, kind: Kind, start: CFrame, path: Puppet.Track, roll: Puppet.Track, miss: Vector3, place: (number, number, number) -> CFrame, clock: (number) -> number,
	parts: { any }, flat: { [number]: Vector3 }, -- куда отогнуты хвосты: направление помнится, иначе у отвесного хвоста оно скачет
	bent: { [number]: CFrame }, -- и как они стояли в прошлом кадре: перехлестнуть за кадр хвост не может
	pace: { { t: number, from: number, to: number } }, at: Vector3, on: boolean, z: number,
}

local HIT, FREE = 3.05, 3.135 -- удар и конец стоп-кадра
local LAND, AGAIN, DOWN, STOP, RISE = 3.837, 4.232, 4.34, 4.8, 4.86 -- упал, упал ещё раз, лёг на брюхо, остановился, встаёт
Fall.LAND, Fall.AGAIN, Fall.STOP = LAND, AGAIN, STOP

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function Fall.kind(rig: Rig.Rig): Kind
	return KIND[rig.id] or KIND.storm_wolf
end
-- Точка на теле, куда ударит ладонь.
function Fall.touch(rig: Rig.Rig): Vector3
	local k = Fall.kind(rig)
	return rig:node(if rig:has(k.node) then k.node elseif rig:has("Chest") then "Chest" else "Body") * (k.touch * rig.height)
end

-- t: сцена в настоящих секундах. at: где он стоит, пока держит сани. x, z: то же место в мерках сцены.
function Fall.new(rig: Rig.Rig, place: (number, number, number) -> CFrame, clock: (number) -> number): Fall
	local k = Fall.kind(rig)
	local roll: Puppet.Track = {}
	for _, r in k.roll do
		table.insert(roll, { clock(r[1]), r[2], r[3], r[4] })
	end
	local parts = table.clone(rig.anim.b.low)
	for name, tips in k.top do
		if not rig.index[name] then
			continue
		end
		local q = {}
		for _, tip in tips do
			table.insert(q, tip * rig.scale)
		end
		local g: any = { i = rig.index[name], q = q, bend = if string.sub(name, 1, 3) == "Ear" then Vector3.xAxis else nil }
		g.chain = { g }
		table.insert(parts, g)
	end
	-- Пятится: пары лап по очереди, каждая переставляется, пока тело едет назад.
	local pace = {}
	for i = 0, 6 do
		table.insert(pace, { t = 5.3 + i * 0.3, from = i * 3.2, to = (i + 2) * 3.2 })
	end
	return { rig = rig, kind = k, start = CFrame.identity, path = {}, roll = roll, miss = Vector3.zero, place = place, clock = clock, pace = pace, at = Vector3.zero, on = false, z = 0, flat = {}, bent = {}, parts = parts }
end

-- Удар: отсюда тело летит само. from: где он стоял.
function Fall.launch(f: Fall, from: CFrame)
	local h = f.rig.height
	local c = (from * CFrame.new(0, f.kind.mid * h, 0)).Position
	local o = f.place(0, 0, 0):PointToObjectSpace(c)
	local x, y, z = o.X, o.Y, -o.Z
	local T = f.clock
	local a0 = T(FREE)
	local function far(t: number): number -- разгон ладонью, дальше гасит воздух
		return 72 * (1 - math.exp(-1.2 * (T(t) - a0))) / 0.542
	end
	local path: Puppet.Track = { { T(HIT), x, y, z }, { a0, x, y - 0.3, z - 0.6 } }
	local lie = 0.34 * h -- на такой высоте середина тела, когда он лежит
	for i, leg in { { FREE, LAND, y - 0.3, 26 }, { LAND, AGAIN, lie, 13 } } do
		local s0, s1 = T(leg[1]), T(leg[2])
		local span = s1 - s0
		for j = 1, 6 do
			local u = j / 6
			local t = leg[1] + (leg[2] - leg[1]) * u
			local w = (T(t) - s0) / span
			table.insert(path, { T(t), x + (-6 - x) * ease((t - FREE) / 1.2), leg[3] + (lie - leg[3]) * w + leg[4] * 4 * w * (1 - w) * (if i == 1 then 0.55 else 0.5), z - 0.6 - far(t) })
		end
	end
	local z2 = path[#path][4]
	table.insert(path, { T(4.42), -6, 0, z2 - 9 })
	table.insert(path, { T(STOP), -6, 0, z2 - 15 })
	table.insert(path, { T(12), -6, 0, z2 - 15.01 })
	f.path, f.start, f.on = path, from, true
	f.miss = c - f.place(x, y, z).Position
end

-- Нижняя точка тела над дорогой: твёрдые части отдельно от хвостов и крыльев.
local function lowest(rig: Rig.Rig, g: any, road: CFrame): (number, Vector3)
	local world = (rig.nodes :: any)[g.i].world
	local row = road:VectorToObjectSpace(Vector3.yAxis)
	local up, zero = road.UpVector, road.Position
	local low, tip = math.huge, row
	for _, q in g.q do
		local p = world * q
		local y = (p - zero):Dot(up)
		if y < low then
			low, tip = y, p
		end
	end
	return low, tip
end
-- Кладёт тело на дорогу: поднимает, если оно ниже, а хвосты и крылья отгибает.
local function rest(f: Fall, road: CFrame, dt: number)
	local rig = f.rig
	local parts = f.parts
	local hard = math.huge
	for _, g in parts do
		if not g.bend then
			hard = math.min(hard, (lowest(rig, g, road)))
		end
	end
	if hard < -0.1 then
		rig:place((rig.root :: CFrame) + road.UpVector * (-0.1 - hard))
	end
	for _ = 1, 2 do
		local turns: { [number]: { axis: Vector3, by: number } } = {}
		for _, g in parts do
			if not g.bend then
				continue
			end
			local low, tip = lowest(rig, g, road)
			if low < 0 then
				local root = g.chain[1].i
				local arm = tip - (rig.nodes :: any)[root].world.Position
				local flat = arm - road.UpVector * arm:Dot(road.UpVector)
				local kept = (f.flat[root] or Vector3.zero) * arm.Magnitude * 0.6 + flat
				f.flat[root] = if kept.Magnitude > 0.01 then kept.Unit else nil :: any
				local by = clamp(-low / math.max(flat.Magnitude, 0.3 * arm.Magnitude, 0.1), 0, 0.9)
				if not turns[root] or turns[root].by < by then
					turns[root] = { axis = kept:Cross(road.UpVector), by = by }
				end
			end
		end
		if not next(turns) then
			break
		end
		for i, turn in turns do
			local node = (rig.nodes :: any)[i]
			local w = node.world.Rotation
			node.rot *= w:Inverse() * CFrame.fromAxisAngle(turn.axis.Unit, turn.by) * w
		end
		rig:place(rig.root :: CFrame)
	end
	for _, g in parts do
		if g.bend then
			local i = g.chain[1].i
			local node = (rig.nodes :: any)[i]
			local was = f.bent[i]
			if was and was ~= node.rot then
				local _, angle = (was:Inverse() * node.rot):ToAxisAngle()
				node.rot = was:Lerp(node.rot, math.min(1, 12 * dt / math.max(angle, 1e-3)))
			end
			f.bent[i] = node.rot
		end
	end
	rig:place(rig.root :: CFrame)
	-- Что не отогнулось, держит на себе всё тело: на голову он тоже опирается. Кончикам хвостов можно уйти в снег.
	local left = 0
	for _, g in parts do
		left = math.min(left, (lowest(rig, g, road)) + (if g.bend then 0.02 * rig.height else 0))
	end
	if left < -0.1 then
		rig:place((rig.root :: CFrame) + road.UpVector * (-0.1 - left))
	end
end

-- Поправки позы: сперва смотрит на бегущего Бо, на ударе голова отстаёт от тела, в кувырке лапы болтаются, потом встаёт с опущенной головой.
function Fall.pose(f: Fall, t: number)
	local anim = f.rig.anim
	anim.act = function(o: any, foot: { [string]: { number } }): number?
		if t < FREE then
			local see = ease((t - 0.3) / 0.35)
			local fear = ease((t - 1.7) / 0.9)
			o.look *= 1 - see
			o.neck += 0.34 * see + 0.22 * fear
			o.head += 0.1 * see + 0.12 * fear
			o.jaw += (-0.12 - o.jaw) * see * (1 - fear)
			o.pitch += 0.07 * fear
			o.slide += 0.05 * fear
			o.ears -= 0.3 * fear
			return nil
		end
		if t < DOWN then
			local whip = math.exp(-(t - FREE) * 5)
			o.look, o.tilt = -0.9 * whip, 0.5 * whip
			o.chestY = -0.35 * whip
			o.neck = -0.5 * whip + 0.25 * sin((t - FREE) * 9)
			o.jaw, o.ears = -0.5, -0.6
			o.tail = 0.5 * sin((t - FREE) * 8)
			o.pitch, o.lift = 0, 0
			for _, l in anim.b.legs do
				local w = (t - FREE) * 13 + (if l.front then 0 else 1.9) + l.side * 0.7
				foot[l.name] = { 0.24 + 0.16 * sin(w), (if l.front then -0.25 else 0.25) + 0.3 * sin(w + 1), 0.3 * sin(w) }
			end
			return 0
		end
		-- Лежит, трясёт головой, встаёт низко, хвост поджат, пятится.
		local up = ease((t - RISE) / 0.5)
		local shake = sin((t - STOP) * 34) * math.exp(-math.max(0, t - STOP) * 5) * ease((t - STOP) / 0.08)
		o.look += 0.28 * shake
		o.tilt += 0.3 * shake
		o.neck -= 0.3 * up
		o.head += 0.16 * up
		o.ears, o.tail = -0.9, -0.55 * up
		o.jaw = -0.1
		local back = f.z
		for _, l in anim.b.legs do
			local pair = (l.front == (l.side > 0))
			local stand, rise = 0, 0
			for i, p in f.pace do
				if (i % 2 == 0) == pair and t > p.t then
					local u = clamp((t - p.t) / 0.26, 0, 1)
					stand = (if i > 2 then p.from else 0) + (p.to - (if i > 2 then p.from else 0)) * ease(u)
					rise = sin(math.pi * u)
				end
			end
			foot[l.name] = { 0.22 * rise, (stand - back) / l.len, 0 }
		end
		return nil
	end
end

-- t: время сцены, a и dt: время движения.
function Fall.step(f: Fall, t: number, a: number, dt: number)
	local rig = f.rig
	local anim = rig.anim
	Fall.pose(f, t)
	anim.tau, anim.up, anim.road, anim.sunk, anim.face = nil, 0, nil, 0, nil
	anim.next = anim.t + 9 -- жестам покоя здесь не место
	local x, y, z = Puppet.at(f.path, a)
	local turn, yaw, roll = Puppet.at(f.roll, a)
	local mid = f.kind.mid * rig.height
	f.miss *= math.exp(-dt * 6)
	if t < DOWN then
		local c = CFrame.new(f.place(x, y, z).Position + f.miss) * f.place(0, 0, z).Rotation
		anim.ease = 16
		anim.crouch = 0
		Animator.step(rig, dt, c * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(turn), 0, 0) * CFrame.Angles(0, 0, rad(roll)) * CFrame.new(0, -mid, 0), "air", 0)
		rest(f, f.place(0, 0, z), dt)
	else
		-- Назад тело идёт ровно, лапы шагают под ним.
		local p = f.pace
		f.z = clamp((t - p[1].t - 0.05) / 0.3, 0, #p - 1) * 3.2
		anim.ease = if t < RISE then 13 else 6
		anim.awake = ease((t - 4.5) / 0.3)
		anim.crouch = 0.75 * ease((t - RISE) / 0.3)
		Animator.step(rig, dt, f.place(x, 0, z - f.z) * CFrame.Angles(0, rad(yaw), 0), if t < RISE then "sleep" else "idle", 0)
	end
	f.at = (rig:node("Chest").Position + rig:node("Body").Position) / 2
end

return Fall
