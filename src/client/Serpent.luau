--!strict
-- Кристальный дракон на ходу. Покой у него кольцом, а идёт и бежит он вытянувшись: тело низко над снегом, по нему к хвосту катится волна,
-- передние лапы тянут парой, следом парой толкают задние. Зовёт Beast, когда место корпуса уже известно: кости получают углы из мировых направлений.
local Serpent = {}
local sin, cos, min, max, clamp, pi = math.sin, math.cos, math.min, math.max, math.clamp, math.pi
local V3, ZERO = Vector3.new, Vector3.zero
local TAU = pi * 2

-- Куда у кости в покое смотрит гребень: кольцо закручено, и без этого вытянутое тело легло бы набок.
local BACK = { V3(0.18, 0.6, 0.95), V3(-0.24, -0.67, 0.15), V3(-1.4, 0, 0.27), V3(-0.8, 1.4, 0.3), V3(0.83, 1.3, 0.6), V3(1.05, 0, 1), V3(-0.21, 0.95, 0.25), V3(0.38, 0.9, 0.1), V3(0.38, 0.9, 0.1) }
local SWAY = { 0.7, -0.2, -1, -0.3, 0.9, 0.6, 0.05, -0.3, 0.3 } -- в какую сторону уходит каждое звено: тело лежит змейкой, а не палкой
local TALL = { 0, 0.15, 0.6, 1, 1.05, 0.95, 0.9, 0.7, 0.6 } -- насколько звено выше груди, доли роста волны
local WAVE = { 0.15, 0.5, 0.95, 1.05, 0.85, 0.4, 0.2, 0.6, 1 }
local LOW = 0.135 -- насколько грудь опускается к снегу, доля роста
local PAIR: { [string]: number } = { LegFL = 0, LegFR = 0.07, LegBL = 0.5, LegBR = 0.57 }

type Foot = { toe: Vector3?, from: Vector3?, on: boolean, cut: number?, was: number?, tilt: number?, now: number?, last: number?, rest: number?, goal: Vector3? } -- cut: доля круга, на которой лапа ушла раньше срока, потому что дальше не достаёт
export type State = { k: number, p: number, way: number, past: { { number } }, pos: Vector3?, feet: { [string]: Foot }, free: { [string]: Vector3 }, rate: number, duty: number, S: number, speed: number, neck: number, air: boolean, dt: number }

function Serpent.new(): State
	return { k = 0, p = 0, way = 0, past = {}, pos = nil, feet = {}, free = {}, rate = 1, duty = 0.4, S = 4, speed = 0, neck = 0, air = false, dt = 0 }
end

local function ease(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function turned(r: CFrame): Vector3
	local x, y, z = r:ToEulerAnglesYXZ()
	return V3(x, y, z)
end

-- Поворот, который ведёт пару «вдоль, вверх» из покоя в нужную.
local function basis(along: Vector3, up: Vector3): CFrame
	local z = along.Unit
	local x = up:Cross(z).Unit
	return CFrame.fromMatrix(ZERO, x, z:Cross(x), z)
end

-- Раз за кадр: фаза, сколько тела уже вытянулось, след головы.
function Serpent.step(s: State, legs: { any }, pose: { [string]: Vector3 }, at: CFrame, goes: boolean, air: boolean, speed: number, dt: number): number
	local look = at.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local pos = at.Position
	local was = s.pos
	local moved = if was then V3(pos.X - was.X, 0, pos.Z - was.Z).Magnitude else 0
	if moved > 12 then -- переставили: след старый
		moved = 0
		table.clear(s.past)
		table.clear(s.feet)
	end
	s.pos, s.air = pos, air
	s.way += moved
	local last = s.past[1]
	if last then
		yaw = last[2] + (yaw - last[2] + pi) % TAU - pi
	end
	if not last or s.way - last[1] > 0.4 then
		table.insert(s.past, 1, { s.way, yaw })
		if #s.past > 110 then
			table.remove(s.past)
		end
	else
		last[2] = yaw
	end
	s.speed += ((if dt > 0 then moved / dt else speed) - s.speed) * (1 - math.exp(-dt * 12))
	local goal = if goes then 1 else 0
	s.k = if goal > s.k then min(1, s.k + dt / 0.45) else max(0, s.k - dt / 0.7)
	local fast = clamp((s.speed - 8) / 7, 0, 1)
	s.S = 4.2 + 0.5 * fast
	s.duty = 0.56 - 0.2 * fast
	s.rate = clamp(s.speed * s.duty / s.S, 0.45, 1.5)
	s.p = (s.p + dt * s.rate) % 1
	for _, l in legs do
		for _, name in l.bones do
			s.free[name] = pose[name] or ZERO
		end
	end
	s.dt = dt
	for _, f in s.feet do
		f.last = f.now
	end
	s.neck += (fast - s.neck) * (1 - math.exp(-dt * 4))
	local stretch = 0.8 * ease(s.k) * s.neck -- на бегу шея вытянута вперёд, голова смотрит на дорогу, а не в небо
	for name, x in { Neck = -0.4, Neck2 = -0.25, Head = 0.3 } :: { [string]: number } do
		pose[name] = (pose[name] or ZERO):Lerp(V3(x + 0.05 * sin(TAU * s.p), 0, 0), stretch)
	end
	return ease(s.k)
end

-- Высота груди сейчас, доля роста: её прибавляет Beast.
function Serpent.lift(s: State): number
	local k = ease(s.k)
	return k * (-LOW + 0.022 * sin(TAU * (s.p - 0.1)))
end

local function trail(s: State, far: number): number -- курс в той точке пути, где сейчас это звено
	local want = s.way - far
	local past = s.past
	local now = past[1][2]
	for i = 1, #past do
		if past[i][1] <= want then
			local b, a = past[i], past[i - 1]
			local y = if a then b[2] + (a[2] - b[2]) * (want - b[1]) / (a[1] - b[1]) else b[2]
			return now + clamp(y - now, -2.4, 2.4)
		end
	end
	return now + clamp(past[#past][2] - now, -2.4, 2.4)
end

-- Каждый проход Beast: звенья и лапы по месту корпуса body (мир кости Body), high: высота снега.
function Serpent.lay(s: State, rig: any, legs: { any }, pose: { [string]: Vector3 }, body: CFrame, chest: CFrame, high: number)
	local k = ease(s.k)
	if k <= 0 then
		return
	end
	local nodes, index, h = rig.nodes, rig.index, rig.height
	local w, far = TAU * s.p, 0
	local swim = s.way * 0.16
	local spine: { [number]: CFrame } = {}
	local root = nodes[index.Spine1]
	local world = body * CFrame.new(root.home - nodes[root.parent].home)
	local rest, before = body.Rotation, body.Rotation -- кольцо, как оно было бы; поворот отца
	local front = world.Position.Y
	local tall, size = 0.1 * h, 0.085 * h
	local function level(i: number): number
		return front + tall * TALL[i] + size * (WAVE[i] * sin(w - 0.95 * i + 2.4) - WAVE[1] * sin(w - 0.95 + 2.4))
	end
	local hips = world
	for i = 1, 9 do
		local node = nodes[index["Spine" .. i]]
		local next = nodes[index["Spine" .. i + 1]]
		local bone = if next then next.home - node.home else node.home - nodes[node.parent].home
		local long = bone.Magnitude
		local r = pose[node.name] or ZERO
		rest *= CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
		local course = trail(s, far) + SWAY[i] + 0.22 * sin(w * 1 - 0.95 * i) + 0.12 * sin(swim - 0.8 * i)
		local rise = clamp((level(min(9, i + 1)) - level(i)) / long, -0.75, 0.75)
		local flat = (1 - rise * rise) ^ 0.5
		local along = V3(sin(course) * flat, rise, cos(course) * flat)
		local want = basis(along, Vector3.yAxis) * basis(bone, BACK[i]):Inverse()
		local mine = rest:Lerp(want, k)
		if i > 1 and k < 1 then -- разворачивается из кольца: спина и таз не проваливаются к снегу
			local way = mine * bone
			local least = high + 0.3 * h * min(1, i / 4)
			local y = world.Position.Y + way.Y
			if y < least then
				local up = clamp((least - world.Position.Y) / long, -0.95, 0.95)
				local side = V3(way.X, 0, way.Z)
				local to = (if side.Magnitude > 0.05 then side.Unit else V3(sin(course), 0, cos(course))) * (1 - up * up) ^ 0.5 + V3(0, up, 0)
				local axis = way.Unit:Cross(to)
				if axis.Magnitude > 0.001 then
					mine = CFrame.fromAxisAngle(axis.Unit, math.asin(min(1, axis.Magnitude))) * mine
				end
			end
		end
		pose[node.name] = turned(before:Inverse() * mine)
		before = mine
		world = CFrame.new(world.Position) * mine
		spine[i] = world
		if i == 7 then
			hips = world
		end
		world = CFrame.new(world * bone)
		far += long * 0.72
	end
	-- Лапы парами: достал, встал, проехал над стопой, оттолкнулся, вынес.
	local hipHome, chestHome = nodes[index.Spine7].home, nodes[index.Chest].home
	for _, l in legs do
		local hind = l.down
		local parent = if hind then hips else chest
		local one, two, three = nodes[index[l.bones[1]]], nodes[index[l.bones[2]]], nodes[index[l.bones[3]]]
		local hip = parent * (one.home - (if hind then hipHome else chestHome))
		local yaw = trail(s, if hind then 20 else 0)
		local ahead, out = V3(-sin(yaw), 0, -cos(yaw)), V3(cos(yaw), 0, -sin(yaw)) * (if string.sub(l.name, -1) == "L" then -1 else 1)
		-- В покое задние лапы смотрят вдоль +X, левая наружу -Z; передние вперёд по -Z.
		local own = if hind then basis(V3(-1, 0, 0), Vector3.yAxis) else CFrame.identity
		local stand = basis(-ahead, Vector3.yAxis) * own:Inverse()
		local toe = if hind then V3(2, -2.9, 0) else V3(0.5 * (if string.sub(l.name, -1) == "L" then 1 else -1), -1.15, -1.5)
		toe *= rig.scale
		local f: Foot = s.feet[l.name] or { on = false } :: Foot
		s.feet[l.name] = f
		local q = (s.p - PAIR[l.name]) % 1
		if q < (f.was or 0) then
			f.cut = nil -- новый круг
		end
		f.was = q
		local cut = min(f.cut or s.duty, s.duty)
		local held = q < cut and not s.air
		local under = V3(hip.X, high, hip.Z) + out * (if hind then 1 else 0.35)
		local reach = s.S * (if hind then 0.75 else 0.8)
		local tilt, spot
		if held then
			if not f.on then
				f.on, f.goal = true, nil
				f.rest = if k > 0.95 then (under - body.Position):Dot(ahead) else nil -- разгон не в счёт: волна ещё не набрала размах
				f.toe = f.toe or under + ahead * reach
				f.toe = V3((f.toe :: Vector3).X, high, (f.toe :: Vector3).Z)
			end
			spot = f.toe :: Vector3
			tilt = -0.75 * ease((q / s.duty - 0.45) / 0.55)
			f.from = spot
		else
			local u = if s.air then 0.45 else (q - cut) / (1 - cut)
			local left = if s.air then 0 else (1 - q) / s.rate
			-- Ставит туда, куда нога достаёт: дальше лапа после касания поехала бы за телом.
			local l = (two.home - one.home).Magnitude + (three.home - two.home).Magnitude
			local sole = stand * toe
			local most = max(0.2, (0.95 * l) ^ 2 - (hip.Y - high + sole.Y) ^ 2) ^ 0.5
			local far = most + sole:Dot(ahead)
			-- Спина складывается и тянется, таз то догоняет грудь, то стоит: место касания считается от всего тела,
			-- с тем отставанием таза, какое было при прошлом касании. Иначе лапа у самой земли едет вместе с тазом.
			local now = (under - body.Position):Dot(ahead)
			local goal = under + ahead * (s.speed * left + min(reach, far) + clamp((f.rest or now) - now, -2, 2))
			local from = f.from or under - ahead * reach
			local slow = clamp((u - 0.08) / (if hind then 0.7 else 0.8), 0, 1) -- сперва отрывается, потом несётся; доносится и только тогда опускается
			if slow >= 1 and not s.air then -- над самой землёй место уже выбрано и больше не сдвигается
				goal = f.goal or goal
				f.goal = goal
			end
			local glide = 0.3 * slow + 0.7 * ease(slow)
			spot = from:Lerp(goal, glide)
			if s.air then
				spot = under + ahead * (if hind then -2.6 else 2.4)
			end
			spot += V3(0, (if hind then 1.1 else 1.3) * sin(pi * u ^ 0.52) * (if s.air then 1.6 else 1), 0)
			tilt = if hind then (f.tilt or -0.75) * (1 - ease((u - 0.25) / 0.6)) -- после толчка носок ещё висит, стопа раскрывается только к касанию
				else (f.tilt or -0.75) * (1 - ease(u / 0.3)) - 0.9 * sin(pi * clamp(u / 0.75, 0, 1)) + 0.15 * sin(pi * clamp((u - 0.6) / 0.4, 0, 1))
			f.toe, f.on = spot, false
		end
		-- Два звена до щиколотки.
		local a, b = two.home - one.home, three.home - two.home
		local l1, l2 = a.Magnitude, b.Magnitude
		local foot = stand * own * CFrame.Angles(tilt, 0, 0) * own:Inverse()
		local ankle = spot - foot * toe
		local full = (l1 + l2) * 0.985
		if held and q > 0.3 * s.duty then -- отстала: пятка поднимается, пока нога достаёт, а дальше лапа отрывается, не волочится
			if (ankle - hip).Magnitude > full then
				local low, high = min(tilt, -1.2), tilt
				for _ = 1, 7 do
					tilt = (low + high) / 2
					foot = stand * own * CFrame.Angles(tilt, 0, 0) * own:Inverse()
					ankle = spot - foot * toe
					if (ankle - hip).Magnitude > full then
						high = tilt
					else
						low = tilt
					end
				end
			end
			if (ankle - hip).Magnitude > full * (if hind then 0.93 else 1.03) then
				f.cut = q
			end
		end
		if held then
			f.tilt = tilt
		end
		if hind and not held then -- щиколотка держится ниже таза: дошла до него, и колено вывернется, а лапа ляжет на спину
			local top = hip.Y - 0.15 * (l1 + l2)
			if ankle.Y > top then -- сначала ниже выносит лапу, потом подбирает пальцы
				spot -= V3(0, clamp(ankle.Y - top, 0, max(0, spot.Y - high - 0.7 * sin(pi * clamp((q - cut) / (1 - cut), 0, 1) ^ 0.52))), 0)
				ankle = spot - foot * toe
				for _ = 1, 8 do
					if ankle.Y <= top or tilt > 0.9 then
						break
					end
					tilt += 0.15 * min(1, (ankle.Y - top) / 0.3)
					foot = stand * own * CFrame.Angles(tilt, 0, 0) * own:Inverse()
					ankle = spot - foot * toe
				end
			end
		end
		if f.last and math.abs(tilt - f.last) > 9 * s.dt then -- стопа доворачивается, а не щёлкает
			tilt = clamp(tilt, f.last - 9 * s.dt, f.last + 9 * s.dt)
			foot = stand * own * CFrame.Angles(tilt, 0, 0) * own:Inverse()
			ankle = spot - foot * toe
		end
		f.now = tilt
		local line = a + b
		local span = ankle - hip
		local d = clamp(span.Magnitude, math.abs(l1 - l2) + 0.1, (l1 + l2) * 0.985)
		local dir = span.Unit
		local poleHome = a - line.Unit * a:Dot(line.Unit)
		local pole = stand * poleHome
		pole -= dir * pole:Dot(dir)
		pole = if pole.Magnitude > 0.05 then pole.Unit else ahead
		local x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
		local knee = dir * x + pole * max(0, l1 * l1 - x * x) ^ 0.5
		local upper = basis(knee, pole) * basis(a, poleHome.Unit):Inverse()
		local lower = basis(dir * d - knee, pole) * basis(b, poleHome.Unit):Inverse()
		local turn = parent.Rotation
		local free: { [string]: Vector3 } = if hind then pose else s.free
		local r1 = free[one.name] or ZERO
		local r2, r3 = free[two.name] or ZERO, free[three.name] or ZERO
		local A = CFrame.fromEulerAnglesYXZ
		pose[one.name] = turned(A(r1.X, r1.Y, r1.Z):Lerp(turn:Inverse() * upper, k))
		pose[two.name] = turned(A(r2.X, r2.Y, r2.Z):Lerp(upper:Inverse() * lower, k))
		pose[three.name] = turned(A(r3.X, r3.Y, r3.Z):Lerp(lower:Inverse() * foot, k))
	end
end

return Serpent
