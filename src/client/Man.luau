--!strict
-- Тело игрока по точкам: таз, спина и взгляд задаёт сцена, а кисти и стопы сами приходят туда, куда их поставили.
-- Работает на дублёре (Double.cast): у тела R15 локоть, колено и запястье гнутся по длине костей, у R6 рука и нога целиком смотрят в точку.
local Double = require(script.Parent.Double)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, sqrt, max, min, abs = math.clamp, math.sqrt, math.max, math.min, math.abs

type Bone = { motor: any, live: boolean?, base: CFrame, at: Vector3, turn: CFrame, own: CFrame, was: CFrame? }
type Limb = { a: Bone, b: Bone?, c: Bone?, v1: Vector3, v2: Vector3, edge: Vector3, l1: number, l2: number, side: number, arm: boolean, side0: Vector3?, dir0: Vector3?, hand: Vector3?, heel: number?, toe: number, back: number } -- toe, back: от щиколотки до носка и до пятки
export type Man = { d: Double.Double, limbs: { [string]: Limb }, root: Bone?, waist: Bone?, neck: Bone?, stand: number, chest: CFrame, pelvis: CFrame, head: CFrame, hip: { Vector3 }, look: Vector3 }
-- at и n: куда приходит низ кисти и куда смотрит поверхность под ней. turn: насколько ладонь ложится по поверхности.
export type Hand = { at: Vector3, n: Vector3?, turn: number, pole: Vector3?, swing: number? }
export type Foot = { at: Vector3, yaw: number, roll: number, seat: number?, stay: boolean?, free: number? } -- at: точка под щиколоткой на земле, roll: больше нуля пятка вверх, free: стопа в воздухе и держится голени
export type Body = { pelvis: CFrame, chest: CFrame, gaze: Vector3?, tilt: number, nod: number, hands: { L: Hand, R: Hand }, feet: { L: Foot, R: Foot }, stiff: boolean?, quick: boolean?, behind: boolean?, from: CFrame? } -- behind: цель бывает за спиной

local NAMES: { [string]: { string } } = {
	LH = { "LeftShoulder", "LeftElbow", "LeftWrist", "LeftHand", "Left Arm" }, RH = { "RightShoulder", "RightElbow", "RightWrist", "RightHand", "Right Arm" },
	LF = { "LeftHip", "LeftKnee", "LeftAnkle", "LeftFoot", "Left Leg" }, RF = { "RightHip", "RightKnee", "RightAnkle", "RightFoot", "Right Leg" },
}

local function bone(d: any, name: string): any
	local j = d.joints[name]
	if not j then
		return nil
	end
	local own = if j.motor:IsA("Motor6D") then j.motor.C1:Inverse() else j.motor.Attachment1.CFrame:Inverse()
	return { motor = j.motor, live = j.live, base = j.base, at = j.base.Position, turn = (j.base * own).Rotation, own = own }
end
local function frame(y: Vector3, x: Vector3): CFrame
	x = (x - y * x:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end

function Man.new(d: Double.Double): Man
	local limbs: { [string]: Limb } = {}
	for name, n in NAMES do
		local a, b, c = bone(d, n[1]), bone(d, n[2]), bone(d, n[3])
		local arm = string.sub(name, 2) == "H"
		local side = if string.sub(name, 1, 1) == "L" then -1 else 1
		if a and b and c then
			local tip = d.model:FindFirstChild(n[4]) :: BasePart
			local edge = V3(0, -tip.Size.Y / 2, 0)
			local v1 = (a.base.Rotation * a.own * b.base).Position
			local mid = (c.base.Rotation * c.own).Position.Z
			local v2 = (b.base.Rotation * b.own * c.base).Position
			limbs[name] = { a = a, b = b, c = c, v1 = v1, v2 = v2, edge = (c.base.Rotation * c.own * edge), l1 = v1.Magnitude, l2 = v2.Magnitude, side = side, arm = arm, toe = tip.Size.Z / 2 - mid, back = tip.Size.Z / 2 + mid }
		elseif a then
			local tip = d.model:FindFirstChild(n[5]) :: BasePart
			local v1 = if tip then (a.base.Rotation * a.own * CF(0, -tip.Size.Y / 2, 0)).Position else V3(0, -2, 0)
			limbs[name] = { a = a, v1 = v1, v2 = Vector3.zero, edge = Vector3.zero, l1 = v1.Magnitude, l2 = 0, side = side, arm = arm, toe = 0.5, back = 0.5 }
		end
	end
	local self: Man = { d = d, limbs = limbs, root = bone(d, "Root") or bone(d, "RootJoint"), waist = bone(d, "Waist"), neck = bone(d, "Neck"), stand = d.stand, chest = CFrame.identity, pelvis = CFrame.identity, head = CFrame.identity, hip = {}, look = V3(0, 0, -1) }
	return self
end

-- Два звена до точки. Возвращает повороты звеньев в мире.
local function two(l: Limb, from: Vector3, goal: Vector3, pole: Vector3): (CFrame, CFrame)
	local to = goal - from
	local full = l.l1 + l.l2
	local far = clamp(to.Magnitude, abs(l.l1 - l.l2) + 0.05, full * 0.999)
	-- Колено не щёлкает у самого выпрямления: последние доли длины нога добирает всё медленнее.
	local soft = full * 0.94
	if not l.arm and far > soft then
		far = min(full * 0.999, soft + (full - soft) * (1 - math.exp((soft - far) / (full - soft))) * 1.35)
	end
	local dir = if to.Magnitude > 1e-3 then to.Unit else V3(0, -1, 0)
	pole -= dir * pole:Dot(dir)
	pole = if pole.Magnitude > 1e-3 then pole.Unit else dir:Cross(V3(1, 0, 0.01)).Unit
	local c = clamp((l.l1 ^ 2 + far ^ 2 - l.l2 ^ 2) / (2 * l.l1 * far), -1, 1)
	local one = dir * (c * l.l1) + pole * (sqrt(1 - c * c) * l.l1)
	local rest = dir * far - one
	local axis = pole:Cross(dir) * (if l.arm then 1 else -1)
	local r1 = frame(one.Unit, axis) * frame(l.v1.Unit, V3(1, 0, 0)):Inverse()
	local r2 = frame(rest.Unit, axis) * frame(l.v2.Unit, V3(1, 0, 0)):Inverse()
	return r1, r2
end
local function limit(r: CFrame, most: number): CFrame
	local axis, angle = r:ToAxisAngle()
	return if abs(angle) > most then CFrame.fromAxisAngle(axis, most * math.sign(angle)) else r
end
-- Возвращает, где теперь начало следующей детали. live: шарнир живого персонажа, поза ложится поверх его анимаций.
local function put(b: Bone, r: CFrame): CFrame
	local at = CF(b.at) * r * b.base.Rotation
	if b.live then
		b.motor.Transform = b.base:Inverse() * at
	else
		b.motor.C0 = at
	end
	return at
end
-- Сустав не щёлкает: быстрее этого не гнётся, в прыжке и испуге предел выше.
local FAST, QUICK = 10.4, 16
local function slow(b: Bone, r: CFrame, dt: number, cap: number)
	local was = b.was
	if was and dt > 0 then
		local _, angle = (was:Inverse() * r):ToAxisAngle()
		if abs(angle) > cap * dt then
			r = was:Lerp(r, cap * dt / abs(angle))
		end
	end
	b.was = r
	put(b, r)
end

-- Плечо сустава в мире: по нему сцена проверяет, достанет ли рука.
function Man.shoulder(m: Man, side: string): Vector3
	return m.chest * m.limbs[side .. "H"].a.at
end

-- Локоть и колено помнят, где были: сгиб обходит руку по кругу, а не перескакивает на другую сторону.
local function steady(l: Limb, dir: Vector3, pole: Vector3, dt: number): Vector3
	local side = pole - dir * pole:Dot(dir)
	local was = l.side0
	if was and l.dir0 then
		local bend = l.dir0:Cross(dir)
		if bend.Magnitude > 1e-4 then
			was = CFrame.fromAxisAngle(bend.Unit, math.atan2(bend.Magnitude, l.dir0:Dot(dir))):VectorToWorldSpace(was)
		end
		was -= dir * was:Dot(dir)
		if was.Magnitude > 1e-3 and side.Magnitude > 1e-3 then
			local k = 1 - math.exp(-dt * 11 * side.Magnitude)
			local turn = was:Cross(side)
			local angle = math.atan2(turn:Dot(dir), was:Dot(side))
			side = CFrame.fromAxisAngle(dir, clamp(angle * k, -7 * dt, 7 * dt)):VectorToWorldSpace(was.Unit)
		elseif was.Magnitude > 1e-3 then
			side = was
		end
	end
	side = if side.Magnitude > 1e-3 then side.Unit else dir:Cross(V3(1, 0, 0.01)).Unit
	l.side0, l.dir0 = side, dir
	return side
end
-- Тело повернулось целиком (вращение, полёт): локти и колени едут с ним, а не догоняют.
function Man.carry(m: Man, turn: CFrame)
	for _, l in m.limbs do
		if l.side0 and l.dir0 then
			l.side0, l.dir0 = turn * l.side0, turn * l.dir0
		end
	end
end
function Man.pose(m: Man, b: Body, dt: number)
	local d = m.d
	if not m.root or not m.root.live then
		d.root.CFrame = b.pelvis
	end
	local cap = if b.quick then QUICK else FAST
	-- Таз и грудь.
	local low, high = b.pelvis, b.pelvis
	if m.root then
		low = b.pelvis * m.root.base * m.root.own
		if m.root.live then -- корень ведёт физика: таз ставится от того места, где корень будет в кадре
			local from = b.from or d.root.CFrame
			m.root.motor.Transform = (from * m.root.base):Inverse() * b.pelvis * m.root.base
		else
			m.root.motor.C0 = m.root.base
		end
		high = low
	end
	if m.waist then
		high = low * put(m.waist, b.chest) * m.waist.own
	end
	m.pelvis, m.chest = low, high
	-- Голова: куда смотрит, но не дальше, чем может шея. За самую спину не тянется: иначе щёлкает с плеча на плечо.
	local neck = m.neck
	if neck then
		local at = (high * CF(neck.at)).Position
		local way = V3(0, 0, -1)
		if b.gaze then
			local v = high:VectorToObjectSpace(b.gaze - at - high.UpVector * 0.6)
			if v.Magnitude > 0.1 then
				way = v.Unit
			end
		end
		local back = math.atan2(-way.X, -way.Z)
		local yaw, pitch = clamp(back, -1.15, 1.15) * (if b.behind then math.min(1, (math.pi - math.abs(back)) / 0.9) else 1), clamp(math.asin(clamp(way.Y, -1, 1)), -0.8, 0.75)
		slow(neck, A(0, yaw, 0) * A(pitch + b.nod, 0, b.tilt), dt, if b.behind then 16.5 else 1e3)
		m.head = high * CF(neck.at) * (neck.was or CFrame.identity) * neck.base.Rotation * neck.own
	end
	-- Руки.
	for side, h in b.hands :: any do
		local l = m.limbs[side .. "H"]
		if not l then
			continue
		end
		local from = high * l.a.at
		if not l.b or not l.c then
			local to = high:VectorToObjectSpace((h.at - from).Unit)
			local rest = l.v1.Unit
			local axis = rest:Cross(to)
			slow(l.a, if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(rest:Dot(to), -1, 1))) else CFrame.identity, dt, if b.from then 16.5 else 1e3)
			continue
		end
		local pole = high:VectorToWorldSpace(h.pole or V3(l.side * 0.75, -0.75, 0.65))
		if (h.at - from).Magnitude > 1e-3 then
			if h.swing then -- локоть обходит зверя
				local dir = (h.at - from).Unit
				pole = CFrame.fromAxisAngle(dir, h.swing):VectorToWorldSpace(pole - dir * pole:Dot(dir))
			end
			pole = steady(l, (h.at - from).Unit, pole, dt)
		end
		-- Локоть не складывается вплотную: у самого плеча рука крутилась бы волчком.
		local goal, near = h.at, (l.l1 + l.l2) * 0.5
		if not h.n and (goal - from).Magnitude < near * 1.6 and (goal - from).Magnitude > 1e-3 then
			local far = (goal - from).Magnitude
			goal = from + (goal - from).Unit * (near + 0.6 * near * math.exp((far - 1.6 * near) / (0.6 * near)))
		end
		-- Кисть от запястья до низа: где она окажется, зависит от предплечья, а оно от неё. Начинаю с прошлого кадра, поэтому не дрожит.
		local hand: Vector3 = l.hand or Vector3.zero
		local r1, r2, turn = CFrame.identity, CFrame.identity, CFrame.identity
		for i = 1, 8 do
			r1, r2 = two(l, from, goal - hand, pole)
			local straight = r2 * (l.b :: Bone).turn
			local now = straight:VectorToWorldSpace(l.edge)
			turn = CFrame.identity
			if h.n and h.turn > 0 then
				-- Низ кисти ложится на поверхность, запястье гнётся не дальше предела и подходит к нему плавно.
				local want = -h.n.Unit
				local axis = now:Cross(want)
				local angle = math.atan2(axis.Magnitude, now:Dot(want))
				if axis.Magnitude > 1e-4 then
					turn = CFrame.fromAxisAngle(axis.Unit, 1.2 * math.sin(math.min(angle, 2.4) / 2.4 * math.pi / 2) * h.turn * clamp((math.pi - angle) / 0.6, 0, 1))
				end
			end
			hand = if i < 8 then hand:Lerp(turn * now, 0.6) else hand
		end
		l.hand = hand
		local fast = min(cap + 30 * max(0, h.turn - 0.4), 16.5) -- на шерсти рука точна
		slow(l.a, high.Rotation:Inverse() * r1, dt, fast)
		slow(l.b :: Bone, (r1 * l.a.turn):Inverse() * r2, dt, fast)
		local straight = r2 * (l.b :: Bone).turn
		slow(l.c :: Bone, straight:Inverse() * turn * straight, dt, if b.behind then 16.5 else 1e3)
	end
	-- Ноги: стопа стоит, где поставили. Не достаёт: пятка поднимается, носок остаётся на месте.
	for side, f in b.feet :: any do
		local l = m.limbs[side .. "F"]
		if not l then
			continue
		end
		local from = low * l.a.at
		if not l.b or not l.c then
			local to = low:VectorToObjectSpace((f.at - from).Unit)
			local rest = l.v1.Unit
			local axis = rest:Cross(to)
			slow(l.a, if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(rest:Dot(to), -1, 1))) else CFrame.identity, dt, if b.from then 16.5 else 1e3)
			continue
		end
		local high1 = -l.edge.Y
		local face = CFrame.Angles(0, f.yaw, 0)
		local full = (l.l1 + l.l2) * 0.995
		local ankle, sole = Vector3.zero, CFrame.identity
		local function stand(roll: number): number
			local toe = V3(0, 0, if roll > 0 then -0.85 * l.toe else 0.85 * l.back)
			sole = face * A(-roll, 0, 0)
			ankle = f.at + face * toe + sole * (V3(0, high1, 0) - toe)
			return (ankle - from).Magnitude
		end
		-- На коленях голень лежит на снегу, носок вытянут назад; сидя смотрит носком вверх.
		local seat = f.seat or 0
		local lay = max(0, seat)
		local lean = f.roll + 0.45 * min(0, seat)
		local most = lean
		if stand(lean) > full and lean >= 0 and lay < 0.5 then
			-- Подъём пятки ищу делением пополам: ступеньками щиколотка дрожала бы.
			local least = lean
			most += 1.1
			for _ = 1, 8 do
				local mid = (least + most) / 2
				if stand(mid) > full then
					least = mid
				else
					most = mid
				end
			end
			stand(most)
		end
		ankle = ankle:Lerp(f.at + V3(0, 0.5, 0), lay)
		local pole = (low.Rotation:Lerp(face, 0.5)):VectorToWorldSpace(V3(l.side * (0.22 - 0.2 * abs(seat)), if seat > 0 then 0.15 - 0.9 * seat else 0.15 - seat, -1))
		pole = steady(l, (ankle - from).Unit, pole, dt)
		local r1, r2 = two(l, from, ankle, pole)
		local ankleTurn = CFrame.identity
		local function bend(): number
			local shin = r2 * (l.b :: Bone).turn
			ankleTurn = shin:Inverse() * (sole * (l.a.turn * (l.b :: Bone).turn)) -- стопа ровно, как в покое
			local _, angle = ankleTurn:ToAxisAngle()
			return if shin.UpVector:Dot(face.LookVector) < 0 then 0 else abs(angle)
		end
		-- Глубокий присед: щиколотка дальше не гнётся, пятка плавно поднимается, носок стоит.
		local over = max(0, bend() - 0.95) * (1 - lay)
		local heel = l.heel or over
		heel += (min(over, 0.8) - heel) * (1 - math.exp(-dt * (if b.stiff then 40 else 9)))
		l.heel = heel
		if heel > 0.001 then
			stand(most + heel)
			ankle = ankle:Lerp(f.at + V3(0, 0.5, 0), lay)
			r1, r2 = two(l, from, ankle, pole)
			bend()
		end
		ankleTurn = ankleTurn:Lerp(A(-1.2, 0, 0), lay)
		if f.free and f.free > 0 then -- в воздухе стопа не держится за землю: носок чуть вытянут по голени
			ankleTurn = ankleTurn:Lerp(A(-0.2 - 0.45 * clamp(f.roll, 0, 1), 0, 0), f.free)
		end
		local fast = if f.stay then 18 else QUICK
		slow(l.a, low.Rotation:Inverse() * r1, dt, fast)
		slow(l.b :: Bone, (r1 * l.a.turn):Inverse() * r2, dt, fast)
		slow(l.c :: Bone, limit(ankleTurn, 1.2), dt, cap)
	end
end

return Man
