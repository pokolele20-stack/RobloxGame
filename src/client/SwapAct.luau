--!strict
-- Тело в сцене смены мест: чистый счёт от времени сцены t (0 край обрыва, 1.3 полозья коснулись земли), без пружин и памяти, поэтому при любой частоте кадров одно и то же.
-- Центр тяжести без опоры летит по параболе с одним ускорением, с опорой его ведут кривые. Кисти и стопы стоят в точках опоры, суставы между ними считаются.
-- Оси саней: -Z вперёд. Оси дороги: та же середина, но ровно стоймя.
local Act = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, sqrt = math.sin, math.cos, math.pi, math.clamp, math.sqrt

Act.FLY = 1.3
Act.PULL = 14 -- тело падает быстрее саней: иначе оно от них не вернётся

export type Hold = { a: number, b: number, at: Vector3?, palm: number?, dir: Vector3?, yaw: number?, tip: number?, toe: number?, over: number?, out: number?, step: number? }
-- at: точка на санях; palm: ладони второго. dir: куда смотрит ладонь. yaw, tip: разворот и наклон стопы. toe: пятка поднимается за столько до отрыва.
-- over, out: за сколько рука или нога приходит и уходит. step: переступил с прошлой опоры, высота шага.
export type Limb = { free: { { any } }, hold: { Hold }, turn: { { number } }, mid: { { number } }? }
-- mid: от какого угла рука наводится на цель (без него 2). Рука, ушедшая за спину, меняет его заранее, иначе проворачивается.
export type Role = { mass: { { any } }, pitch: { { number } }, yaw: { { number } }, roll: { { number } }, lean: { { number } }, twist: { { number } }, side: { { number } }, look: { { any } }, seat: { { number } }, LH: Limb, RH: Limb, LF: Limb, RF: Limb }
type Bone = { p: Vector3, k: CFrame }
export type Skel = { [string]: any }
export type Frame = { root: CFrame, turn: { [string]: CFrame }, parts: { [string]: CFrame } }

local function smooth(u: number): number
	u = clamp(u, 0, 1)
	return u * u * u * (u * (6 * u - 15) + 10)
end
Act.smooth = smooth
-- max(0, x) без излома.
function Act.soft(x: number, k: number): number
	return if x > 12 * k then x else k * math.log(1 + math.exp(x / k))
end

-- Кривая через ключи { t, значение }: без остановок на ключах, у концов скорость ноль.
local function track(keys: { { any } }, t: number): any
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	local function slope(j: number): any
		if j <= 1 or j >= n then
			return keys[1][2] * 0
		end
		local a, b, c = keys[j - 1], keys[j], keys[j + 1]
		local h, g = b[1] - a[1], c[1] - b[1]
		return ((b[2] - a[2]) * (g / h) + (c[2] - b[2]) * (h / g)) * (1 / (h + g))
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local u = (t - a[1]) / h
	local w = u * u * (3 - 2 * u)
	return a[2] * (1 - w) + b[2] * w + slope(i) * (h * u * (1 - u) ^ 2) - slope(i + 1) * (h * u * u * (1 - u))
end
Act.track = track

local ORDER = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }
local UP = {
	Root = "", Waist = "Root", Neck = "Waist", LeftShoulder = "Waist", RightShoulder = "Waist", LeftElbow = "LeftShoulder", RightElbow = "RightShoulder", LeftWrist = "LeftElbow", RightWrist = "RightElbow",
	LeftHip = "Root", RightHip = "Root", LeftKnee = "LeftHip", RightKnee = "RightHip", LeftAnkle = "LeftKnee", RightAnkle = "RightKnee",
}
Act.ORDER, Act.UP = ORDER, UP
-- Мерки тела. joints: { [имя]: { base = C0, low = C1:Inverse(), size = размер детали } }.
function Act.skel(joints: { [string]: any }): Skel
	local s: Skel = { bones = {}, heavy = {}, all = 0 }
	for _, name in ORDER do
		local j = joints[name]
		local at = CFrame.new(j.base.Position)
		s.bones[name] = { p = j.base.Position, k = at:Inverse() * j.base * j.low }
		local m = j.size.X * j.size.Y * j.size.Z
		s.heavy[name] = m
		s.all += m
	end
	for _, side in { "Left", "Right" } do
		local b = s.bones
		s[side] = {
			elbow = b[side .. "Shoulder"].k * b[side .. "Elbow"].p, wrist = b[side .. "Elbow"].k * b[side .. "Wrist"].p, palm = -(b[side .. "Wrist"].k.Position.Y - joints[side .. "Wrist"].size.Y / 2),
			knee = b[side .. "Hip"].k * b[side .. "Knee"].p, ankle = b[side .. "Knee"].k * b[side .. "Ankle"].p, sole = -(b[side .. "Ankle"].k.Position.Y - joints[side .. "Ankle"].size.Y / 2),
		}
	end
	return s
end

-- Поворот, который наводит линию from (она смотрит вниз) на to кратчайшим путём от середины mid. Единственное место, где рука или нога проворачивается, напротив середины, туда они не ходят.
local function align(from: Vector3, to: Vector3, mid: number): CFrame
	local first = A(mid, 0, 0)
	local u = first * from
	local ax = u:Cross(to)
	local far = ax.Magnitude
	return if far < 1e-5 then first else CFrame.fromAxisAngle(ax / far, math.atan2(far, u:Dot(to))) * first
end

-- Поворот двух звеньев: от сустава в осях родителя до цели. bend: 1 колено, -1 локоть. turn: насколько колено или локоть вывернуты вокруг линии к цели.
local function reach(a: Vector3, b: Vector3, to: Vector3, bend: number, turn: number, mid: number): (CFrame, CFrame, number)
	local l1, l2 = sqrt(a.Y * a.Y + a.Z * a.Z), sqrt(b.Y * b.Y + b.Z * b.Z)
	local off = a.X + b.X
	local far = to.Magnitude
	local most, least = l1 + l2, math.abs(l1 - l2) + 0.25
	local rho = sqrt(math.max(0.01, far * far - off * off))
	local miss = math.max(0, rho - most)
	-- У самого предела сустав распрямляется плавно.
	local soft = most * 0.93
	if rho > soft then
		rho = soft + (most * 0.998 - soft) * (1 - math.exp(-(rho - soft) / (most * 0.998 - soft)))
		miss = math.max(0, sqrt(math.max(0.01, far * far - off * off)) - rho)
	end
	miss += math.max(0, least - rho)
	rho = math.max(rho, least)
	local long = sqrt(rho * rho + off * off)
	local d = to / math.max(far, 1e-4)
	local one = math.acos(clamp((l1 * l1 + rho * rho - l2 * l2) / (2 * l1 * rho), -1, 1))
	local two = pi - math.acos(clamp((l1 * l1 + l2 * l2 - rho * rho) / (2 * l1 * l2), -1, 1))
	-- Выворот вокруг линии к цели.
	local dir = V3(off, -rho, 0) / long
	local c, s = cos(turn), sin(turn)
	local x, y, o = dir.X, dir.Y, 1 - c
	local spin = CFrame.fromMatrix(Vector3.zero, V3(c + x * x * o, x * y * o, -y * s), V3(x * y * o, c + y * y * o, x * s), V3(y * s, -x * s, c))
	return align(dir, d, mid) * spin * A(bend * one, 0, 0), A(-bend * two, 0, 0), miss
end

local function between(a: CFrame, b: CFrame, u: number): CFrame
	return if u <= 0 then a elseif u >= 1 then b else a:Lerp(b, u)
end

export type World = { tilt: (number) -> CFrame, real: CFrame, palms: { { any } }?, sight: { [string]: Vector3 } }
-- tilt: сани в осях дороги в любой миг сцены. real: сани сейчас, вместе с их качкой. palms: где сходятся ладони, оси саней. sight: куда можно смотреть, оси дороги.

-- Центр тяжести в осях дороги и насколько он прикован к саням.
local function mass(role: Role, t: number, w: World): Vector3
	local keys = role.mass
	local n = #keys
	local function fly(i: number, q: number): Vector3
		local a, b = keys[i], keys[i + 1]
		local from, to = w.tilt(a[1]) * a[2], w.tilt(b[1]) * b[2]
		local long, u = b[1] - a[1], q - a[1]
		return from + (to - from) * (u / long) + V3(0, Act.PULL / 2 * u * (long - u), 0)
	end
	if t <= keys[1][1] or t >= keys[n][1] then
		return w.tilt(t) * (if t <= keys[1][1] then keys[1][2] else keys[n][2])
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	if keys[i][3] then
		return fly(i, t)
	end
	local function slope(j: number): Vector3
		if j <= 1 or j >= n then
			return Vector3.zero
		elseif keys[j][3] or keys[j - 1][3] then -- на стыке с полётом скорость та же
			local q, k = keys[j][1], if keys[j][3] then j else j - 1
			local e = if keys[j][3] then 0.004 else -0.004
			return (w.tilt(q + e):Inverse() * fly(k, q + e) - keys[j][2]) / e
		end
		local a, b, c = keys[j - 1], keys[j], keys[j + 1]
		local h, g = b[1] - a[1], c[1] - b[1]
		return ((b[2] - a[2]) * (g / h) + (c[2] - b[2]) * (h / g)) / (h + g)
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local u = (t - a[1]) / h
	local k = u * u * (3 - 2 * u)
	return w.tilt(t) * (a[2] * (1 - k) + b[2] * k + slope(i) * (h * u * (1 - u) ^ 2) - slope(i + 1) * (h * u * u * (1 - u)))
end
Act.mass = mass

local function facing(role: Role, t: number): CFrame
	return A(0, track(role.yaw, t), 0) * A(-track(role.pitch, t), 0, track(role.roll, t))
end

-- Куда смотрит: ключи { с какого мига, что, за сколько перевёл взгляд }.
local function gaze(role: Role, t: number, w: World, eye: Vector3): Vector3
	local p = (w.sight[role.look[1][2]] - eye).Unit
	for i = 2, #role.look do
		local k = role.look[i]
		local e = smooth((t - k[1]) / (k[3] or 0.16))
		if e > 0 then -- по дуге: с того, кто за спиной, на того, кто впереди, взгляд идёт ровно, а не рывком на середине
			local q = (w.sight[k[2]] - eye).Unit
			local ang = math.acos(clamp(p:Dot(q), -0.9999, 0.9999))
			p = (p * sin((1 - e) * ang) + q * sin(e * ang)).Unit
		end
	end
	return p
end

-- Где конечность: точка и насколько это опора. free: где она без опоры.
local function place(limb: Limb, t: number, spot: (Hold) -> CFrame, free: Vector3): (Vector3, CFrame?, number)
	local last: Hold?, next_: Hold? = nil, nil
	for _, h in limb.hold do
		if t >= h.a and t <= h.b then
			local c = spot(h)
			return c.Position, c, 1
		elseif t > h.b then
			last = h
		elseif not next_ then
			next_ = h
		end
	end
	if last and next_ and next_.step then
		local u = (t - last.b) / (next_.a - last.b)
		local e = smooth(u)
		local function mix(a: number?, b: number?): number
			return (a or 0) * (1 - e) + (b or 0) * e
		end
		local c = spot({ a = 0, b = 9, at = (last.at :: Vector3):Lerp(next_.at :: Vector3, e), yaw = mix(last.yaw, next_.yaw), tip = mix(last.tip, next_.tip) - (if last.toe then 0.55 * (1 - smooth(u * 2)) else 0) })
		return c.Position + V3(0, next_.step * 16 * (u * (1 - u)) ^ 2, 0), c, 0.999
	end
	local p, k = free, 0 :: number
	local turn: CFrame? = nil
	if last then
		local w = 1 - smooth((t - last.b) / (last.out or 0.16))
		if w > 0 then
			local c = spot(last)
			p = p:Lerp(c.Position, w)
			turn = c
			k = w
		end
	end
	if next_ then
		local w = smooth((t - next_.a + (next_.over or 0.16)) / (next_.over or 0.16))
		if w > 0 then
			local c = spot(next_)
			p = p:Lerp(c.Position, w)
			k = math.max(k, w)
			turn = if turn then between(turn, c, w) else c
		end
	end
	return p, turn, k :: number
end

-- Поза целиком в осях дороги. off: сдвиг, который надо прибавить (первое тело догоняет сцену).
function Act.pose(role: Role, s: Skel, t: number, w: World): (Frame, { [string]: number })
	local seat = track(role.seat, t)
	local tilt, real = w.tilt(t), w.real
	local base = between(tilt, real, seat)
	local heart = base * (tilt:Inverse() * mass(role, t, w))
	local face = base.Rotation * facing(role, t)
	local lean, twist, bow = track(role.lean, t), track(role.twist, t), track(role.side, t)
	local turn: { [string]: CFrame } = { Root = CFrame.identity, Waist = A(-lean, 0, 0) * A(0, twist, 0) * A(0, 0, bow) }
	local parts: { [string]: CFrame } = {}
	local miss: { [string]: number } = {}
	local function put(name: string, root: CFrame)
		local b = s.bones[name]
		local up = UP[name]
		local over = if up == "" then root else parts[up]
		parts[name] = over * CFrame.new(b.p) * turn[name] * b.k
	end
	local function joint(name: string): CFrame
		return parts[UP[name]] * CFrame.new(s.bones[name].p)
	end
	-- Насколько тело опережает руки и ноги: они отстают и догоняют.
	local function drag(delay: number, k: number, p: Vector3): Vector3
		local was = w.tilt(t - delay).Rotation * facing(role, t - delay)
		local lag = (was:Inverse() * (tilt.Rotation * facing(role, t))):Inverse()
		local ang = math.acos(clamp((lag.RightVector.X + lag.UpVector.Y - lag.LookVector.Z - 1) / 2, -1, 1))
		if ang > 0.01 then -- в быстром сальто не отстают на пол-оборота
			lag = CFrame.identity:Lerp(lag, 0.45 * math.tanh(ang / 0.45) / ang)
		end
		return lag * p * k + p * (1 - k)
	end
	local center = V3(0, 0, 0)
	local root = CFrame.new(heart) * face
	for round = 1, 3 do
		root = CFrame.new(heart) * face * CFrame.new(-center)
		put("Root", root)
		put("Waist", root)
		-- Взгляд.
		local eye = joint("Neck")
		-- В сальто подбородок прижат; ищет спинку у левого бока; оглянулся через левое плечо; прямо: с плеча на плечо голова идёт через лицо, а не через затылок.
		w.sight.front, w.sight.knees, w.sight.back, w.sight.left = eye * V3(0, 0.1, -2), eye * V3(0, -0.9, -1.6), eye * V3(-1.3, -1.2, -0.4), eye * V3(-1.6, 0.1, -0.1)
		local to = eye:VectorToObjectSpace(gaze(role, t, w, eye.Position)).Unit
		-- Голова поворачивается к цели кратчайшим путём, до предела шеи; за спину не выворачивается.
		local off = sqrt(to.X * to.X + to.Y * to.Y)
		local ang = math.atan2(off, -to.Z)
		local bend = 1.1 * math.tanh(ang / 1.1) * (1 - smooth((ang - 1.7) / 1.3))
		turn.Neck = if off > 1e-4 then CFrame.fromAxisAngle(V3(to.Y / off, -to.X / off, 0), bend) else CFrame.identity
		put("Neck", root)
		for i, side in { "Left", "Right" } do
			local out = i * 2 - 3
			local me = s[side]
			-- Рука.
			local limb: Limb = if i == 1 then role.LH else role.RH
			local sh = joint(side .. "Shoulder")
			local f: Vector3 = track(limb.free, t)
			local rest = sh * drag(0.05, 0.6, V3(f.X * out, f.Y, f.Z))
			local at, hand, k = place(limb, t, function(h: Hold): CFrame
				local p = if h.palm then tilt * ((track(w.palms :: any, t) :: Vector3) * V3(h.palm, 1, 1)) else real * (h.at :: Vector3)
				local d = real.Rotation * (h.dir or V3(0, -1, 0))
				return CFrame.lookAt(p - d * me.palm, p) -- смотрит туда, куда ладонь
			end, rest)
			local r1, r2, gap = reach(me.elbow, me.wrist, sh:PointToObjectSpace(at), -1, track(limb.turn, t) * out, if limb.mid then track(limb.mid, t) else 2)
			turn[side .. "Shoulder"], turn[side .. "Elbow"], miss[side .. "Hand"] = r1, r2, if k == 1 then gap else 0
			put(side .. "Shoulder", root)
			put(side .. "Elbow", root)
			local loose = A(-0.18 + 0.12 * sin(t * 13 + i * 2), 0, 0.1 * out)
			local wrist = loose
			if hand then
				-- Ладонь ложится на опору, остальной поворот кисти от предплечья.
				local down = -parts[side .. "Elbow"].UpVector
				local want = (hand :: CFrame).LookVector
				local ax = down:Cross(want)
				local ang = math.asin(clamp(ax.Magnitude, 0, 1))
				if down:Dot(want) < 0 then
					ang = pi - ang
				end
				if ax.Magnitude > 1e-4 then
					local bend = CFrame.fromAxisAngle(ax.Unit, math.min(ang, 1.5))
					wrist = loose:Lerp(parts[side .. "Elbow"].Rotation:Inverse() * bend * parts[side .. "Elbow"].Rotation, k)
				end
			end
			turn[side .. "Wrist"] = wrist
			put(side .. "Wrist", root)
			-- Нога.
			limb = if i == 1 then role.LF else role.RF
			local hip = joint(side .. "Hip")
			f = track(limb.free, t)
			rest = hip * drag(0.035, 0.6, V3(f.X * out, f.Y, f.Z))
			local ankle, foot, on = place(limb, t, function(h: Hold): CFrame
				local heel = if h.toe then smooth((t - h.b + (h.toe :: number)) / (h.toe :: number)) * 0.55 else 0
				local c = real * CFrame.new(h.at :: Vector3) * A(0, h.yaw or 0, 0) * A(h.tip or 0, 0, 0)
				return c * CFrame.new(0, 0, -0.42) * A(-heel, 0, 0) * CFrame.new(0, me.sole, 0.42)
			end, rest)
			local to = hip:PointToObjectSpace(ankle)
			local knee = track(limb.turn, t) * out
			if foot then
				-- Колено смотрит туда же, куда носок.
				local nose = (hip.Rotation:Inverse() * (foot :: CFrame)).LookVector
				local plain = align(V3(0, -1, 0), to.Unit, 0.35)
				local v = plain:VectorToObjectSpace(nose)
				local yaw = math.atan2(-v.X, 0.3 - v.Z)
				knee -= 0.7 * on * smooth(sqrt(v.X * v.X + v.Z * v.Z) / 0.7) * clamp(yaw, -1.3, 1.3) * (1 - smooth((math.abs(yaw) - 1.3) / 1.5))
			end
			r1, r2, gap = reach(me.knee, me.ankle, to, 1, knee, 0.35)
			turn[side .. "Hip"], turn[side .. "Knee"], miss[side .. "Foot"] = r1, r2, if on == 1 then gap else 0
			put(side .. "Hip", root)
			put(side .. "Knee", root)
			local shin = parts[side .. "Knee"].Rotation
			local toe = A(-0.45 + 0.15 * sin(t * 11 + i), 0, 0)
			turn[side .. "Ankle"] = if foot then between(toe, shin:Inverse() * (foot :: CFrame).Rotation, on) else toe
			put(side .. "Ankle", root)
		end
		local sum = Vector3.zero
		for name, m in s.heavy do
			sum += parts[name].Position * (m / s.all)
		end
		center = root:PointToObjectSpace(sum)
	end
	return { root = root, turn = turn, parts = parts }, miss
end

return Act
