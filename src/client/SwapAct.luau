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
export type Role = { mass: { { any } }, pitch: { { number } }, yaw: { { number } }, roll: { { number } }, sit: { { number } }, lean: { { number } }, twist: { { number } }, side: { { number } }, look: { { any } }, seat: { { number } }, LH: Limb, RH: Limb, LF: Limb, RF: Limb }
type Bone = { p: Vector3, k: CFrame }
export type Skel = { [string]: any }
export type Frame = { root: CFrame, turn: { [string]: CFrame }, parts: { [string]: CFrame }, on: { [string]: Vector3 }, knee: { [string]: number } } -- on: какие кисти и стопы стоят на опоре и где, knee: насколько вывернуты колени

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
-- Тело, под которое написаны движения: сустав в осях родителя, середина детали от сустава, размер детали.
local BLOCK: { [string]: { number } } = {
	Root = { 0, -1, 0, 0, 0.2, 0, 1.991, 0.401, 1.004 },
	Waist = { 0, 0.2, 0, 0, 0.849, 0, 1.943, 1.698, 1.004 },
	Neck = { 0, 0.849, 0, 0, 0.576, 0, 1.159, 1.182, 1.161 },
	LeftShoulder = { -0.972, 0.598, 0, -0.5, -0.419, 0, 1.001, 1.242, 1.002 },
	LeftElbow = { 0, -0.355, 0, 0, -0.275, 0, 1.001, 1.117, 1.002 },
	LeftWrist = { 0, -0.532, 0, 0, -0.132, 0, 0.984, 0.316, 1.028 },
	RightShoulder = { 0.972, 0.598, 0, 0.5, -0.419, 0, 1.001, 1.242, 1.002 },
	RightElbow = { 0, -0.355, 0, 0, -0.275, 0, 1.001, 1.117, 1.002 },
	RightWrist = { 0, -0.532, 0, 0, -0.132, 0, 0.984, 0.316, 1.028 },
	LeftHip = { -0.498, -0.2, 0, 0, -0.471, 0, 0.993, 1.363, 0.973 },
	LeftKnee = { 0, -0.449, 0, 0, -0.413, 0, 0.993, 1.301, 0.973 },
	LeftAnkle = { 0, -0.597, 0, 0, -0.106, 0, 1.009, 0.312, 1.001 },
	RightHip = { 0.498, -0.2, 0, 0, -0.471, 0, 0.993, 1.363, 0.973 },
	RightKnee = { 0, -0.449, 0, 0, -0.413, 0, 0.993, 1.301, 0.973 },
	RightAnkle = { 0, -0.597, 0, 0, -0.106, 0, 1.009, 0.312, 1.001 },
}
-- Мерки тела. joints: { [имя]: { base = C0, low = C1:Inverse(), size = размер детали } }. У R6 (stiff) рука и нога цельные: локоть, кисть, колено и стопа стоят на месте плеча и бедра.
function Act.skel(joints: { [string]: any }): Skel
	local s: Skel = { bones = {}, heavy = {}, all = 0, tip = { Seat = V3(0, -(joints.Root or joints.RootJoint).size.Y / 2, 0) } }
	local chest = (joints.Waist or joints.RootJoint).size
	s.tip.Back = V3(0, 0.26 * chest.Y, 0.5 * chest.Z) -- лопатки
	s.stiff = joints.LeftElbow == nil
	if s.stiff then
		joints = table.clone(joints)
		joints.Root = joints.RootJoint
	end
	for _, name in ORDER do
		local j = joints[name]
		if not j then
			s.bones[name], s.heavy[name] = { p = V3(), k = CFrame.identity }, 0
			continue
		end
		local at = CFrame.new(j.base.Position)
		s.bones[name] = { p = j.base.Position, k = at:Inverse() * j.base * j.low }
		local m = j.size.X * j.size.Y * j.size.Z
		s.heavy[name] = m
		s.all += m
	end
	for _, side in { "Left", "Right" } do
		local b = s.bones
		if s.stiff then
			local function tip(name: string): Vector3
				return b[side .. name].k * V3(0, -joints[side .. name].size.Y / 2, 0)
			end
			s[side] = { hand = tip("Shoulder"), foot = tip("Hip"), palm = 0.001, sole = 0 }
			s.tip[side .. "Hand"], s.tip[side .. "Foot"] = s[side].hand - b[side .. "Shoulder"].k.Position, s[side].foot - b[side .. "Hip"].k.Position
			continue
		end
		s.tip[side .. "Hand"], s.tip[side .. "Foot"] = V3(0, -joints[side .. "Wrist"].size.Y / 2, 0), V3(0, -joints[side .. "Ankle"].size.Y / 2, -0.42)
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
local function reach(a: Vector3, b: Vector3?, to: Vector3, bend: number, turn: number, mid: number): (CFrame, CFrame, number)
	if not b then -- цельная конечность
		return align(a.Unit, to.Unit, mid), CFrame.identity, math.abs(to.Magnitude - a.Magnitude)
	end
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

export type World = { tilt: (number) -> CFrame, real: CFrame, palms: { { any } }?, lift: { { any } }?, sight: { [string]: Vector3 }, spine: CFrame? }
-- tilt: сани в осях дороги в любой миг сцены. real: сани сейчас, вместе с их качкой. palms: где сходятся ладони, lift: их сдвиг у других тел (fit), оси саней. spine: спина, на которую они легли. sight: куда можно смотреть, оси дороги.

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
-- drop: когда эта рука отпускает последнюю опору, см. Act.fit.
local function place(limb: Limb, t: number, spot: (Hold) -> CFrame, free: Vector3, drop: number?): (Vector3, CFrame?, number)
	local last: Hold?, next_: Hold? = nil, nil
	for _, h in limb.hold do
		local stop = if drop and h.b >= 9 then drop else h.b
		if t >= h.a and t <= stop then
			local c = spot(h)
			return c.Position, c, 1
		elseif t > stop then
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
		local w = if drop and last.b >= 9 then 1 - smooth((t - drop) / 0.4) else 1 - smooth((t - last.b) / (last.out or 0.16))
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

-- Спина под ладони чехарды: mid сдвигает их вбок по спине.
function Act.spine(role: Role, s: Skel, t: number, w: World, mid: number): (CFrame, Frame)
	local f = Act.pose(role, s, t, w)
	return f.parts[if s.stiff then "Root" else "Waist"] * CFrame.new(s.tip.Back + V3(mid, 0, 0)), f
end

-- Поза целиком в осях дороги. off: сдвиг, который надо прибавить (первое тело догоняет сцену).
function Act.pose(role: Role, s: Skel, t: number, w: World): (Frame, { [string]: number })
	local seat = track(role.seat, t)
	local tilt, real = w.tilt(t), w.real
	local base = between(tilt, real, seat)
	local heart = base * (tilt:Inverse() * mass(role, t, w) + (if s.fix then track(s.fix :: any, t) else V3()))
	local face = base.Rotation * facing(role, t)
	local lean, twist, bow = track(role.lean, t), track(role.twist, t), track(role.side, t)
	if s.stiff then -- поясницы нет: часть наклона берёт всё тело
		face *= A(-0.5 * lean, 0, 0)
		lean, twist, bow = 0, 0, 0
	end
	local on: { [string]: Vector3 } = {}
	local knees: { [string]: number } = {}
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
			local f: Vector3 = track(limb.free, t) * (me.arm or 1)
			local rest = sh * drag(0.05, 0.6, V3(f.X * out, f.Y, f.Z))
			local at, hand, k = place(limb, t, function(h: Hold): CFrame
				local p = if h.palm and w.spine then w.spine * V3(0.5 * h.palm, 0, 0) elseif h.palm then tilt * ((track(w.palms :: any, t) :: Vector3) * V3(h.palm, 1, 1) + (if w.lift then track(w.lift :: { { any } }, t) :: Vector3 else V3())) else real * (h.at :: Vector3)
				local d = real.Rotation * (h.dir or V3(0, -1, 0))
				return CFrame.lookAt(p - d * me.palm, p) -- смотрит туда, куда ладонь
			end, rest, s.drop and s.drop[side])
			local r1, r2, gap = reach(me.elbow or me.hand, me.wrist, sh:PointToObjectSpace(at), -1, track(limb.turn, t) * out, if limb.mid then track(limb.mid, t) else 2)
			turn[side .. "Shoulder"], turn[side .. "Elbow"], miss[side .. "Hand"] = r1, r2, if k == 1 then gap else 0
			put(side .. "Shoulder", root)
			put(side .. "Elbow", root)
			local loose = A(-0.18 + 0.12 * sin(t * 13 + i * 2), 0, 0.1 * out)
			local wrist = loose
			if k == 1 then
				on[side .. "Hand"] = at + (hand :: CFrame).LookVector * me.palm
			end
			if s.stiff then
				wrist = CFrame.identity
			elseif hand then
				-- Ладонь ложится на опору, остальной поворот кисти от предплечья.
				local down = -parts[side .. "Elbow"].UpVector
				local want = (hand :: CFrame).LookVector
				local ax = down:Cross(want)
				local ang = math.asin(clamp(ax.Magnitude, 0, 1))
				if down:Dot(want) < 0 then
					ang = pi - ang
				end
				if ax.Magnitude > 1e-4 then
					local bend = CFrame.fromAxisAngle(ax.Unit, math.min(ang, 1.5) * smooth((pi - ang) / 0.6))
					wrist = loose:Lerp(parts[side .. "Elbow"].Rotation:Inverse() * bend * parts[side .. "Elbow"].Rotation, k)
				end
			end
			turn[side .. "Wrist"] = wrist
			put(side .. "Wrist", root)
			-- Нога.
			limb = if i == 1 then role.LF else role.RF
			local hip = joint(side .. "Hip")
			f = track(limb.free, t) * (me.leg or 1)
			rest = hip * drag(0.035, 0.6, V3(f.X * out, f.Y, f.Z))
			local ankle, foot, on_ = place(limb, t, function(h: Hold): CFrame
				local heel = if h.toe then smooth((t - h.b + (h.toe :: number)) / (h.toe :: number)) * 0.55 else 0
				local c = real * CFrame.new(h.at :: Vector3) * A(0, h.yaw or 0, 0) * A(h.tip or 0, 0, 0)
				return c * CFrame.new(0, 0, -0.42) * A(-heel, 0, 0) * CFrame.new(0, me.sole, 0.42)
			end, rest)
			local to = hip:PointToObjectSpace(ankle)
			local knee = track(limb.turn, t) * out
			if s.knee then -- вывернуто так же, как у тела, под которое написано
				knee = track(s.knee[side], t)
			elseif foot then
				-- Колено смотрит туда же, куда носок.
				local nose = (hip.Rotation:Inverse() * (foot :: CFrame)).LookVector
				local plain = align(V3(0, -1, 0), to.Unit, 0.35)
				local v = plain:VectorToObjectSpace(nose)
				local yaw = math.atan2(-v.X, 0.3 - v.Z)
				knee -= 0.7 * on_ * smooth(sqrt(v.X * v.X + v.Z * v.Z) / 0.7) * clamp(yaw, -1.3, 1.3) * (1 - smooth((math.abs(yaw) - 1.3) / 1.5))
			end
			knees[side] = knee
			r1, r2, gap = reach(me.knee or me.foot, me.ankle, to, 1, knee, 0.35)
			turn[side .. "Hip"], turn[side .. "Knee"], miss[side .. "Foot"] = r1, r2, if on_ == 1 then gap else 0
			put(side .. "Hip", root)
			put(side .. "Knee", root)
			local shin = parts[side .. "Knee"].Rotation
			local toe = A(-0.45 + 0.15 * sin(t * 11 + i), 0, 0)
			if foot and on_ == 1 then
				on[side .. "Foot"] = (foot :: CFrame) * V3(0, -me.sole, if s.stiff then 0 else -0.42)
			end
			turn[side .. "Ankle"] = if s.stiff then CFrame.identity elseif foot then between(toe, shin:Inverse() * (foot :: CFrame).Rotation, on_) else toe
			put(side .. "Ankle", root)
		end
		local sum = Vector3.zero
		for name, m in s.heavy do
			sum += parts[name].Position * (m / s.all)
		end
		center = root:PointToObjectSpace(sum)
	end
	return { root = root, turn = turn, parts = parts, on = on, knee = knees }, miss
end

---------------------------------------------------------------------------
-- Другое тело
---------------------------------------------------------------------------
local HANG = { LeftHand = "LeftWrist", RightHand = "RightWrist", LeftFoot = "LeftAnkle", RightFoot = "RightAnkle" }
-- Та же поза на другом теле, корень в нуле: где его детали и центр тяжести.
local function dress(s: Skel, turn: { [string]: CFrame }): ({ [string]: CFrame }, Vector3)
	local parts: { [string]: CFrame } = {}
	local sum = V3()
	for _, name in ORDER do
		local b, up = s.bones[name], UP[name]
		parts[name] = (if up == "" then CFrame.identity else parts[up]) * CFrame.new(b.p) * turn[name] * b.k
		sum += parts[name].Position * (s.heavy[name] / s.all)
	end
	return parts, sum
end
-- Точка опоры на теле: ладонь, подошва под носком.
local function sole(s: Skel, parts: { [string]: CFrame }, name: string): Vector3
	return parts[HANG[name]] * s.tip[name]
end
-- Сдвиги по кадрам без излома. Между опорами (false) по прямой, поэтому ускорение полёта не меняется.
local function settle(keys: { { any } }, soft: number): { { any } }
	local n = #keys
	local free: { { number } } = {}
	local i = 1
	while i <= n do
		if keys[i][2] then
			i += 1
			continue
		end
		local a, b = i - 1, i
		while b <= n and not keys[b][2] do
			b += 1
		end
		table.insert(free, { math.max(a, 1), math.min(b, n) })
		if a < 1 then
			keys[1][2] = if b <= n then keys[b][2] else V3()
		end
		if b > n then
			keys[n][2] = keys[math.max(a, 1)][2]
		end
		i = b
	end
	local function line()
		for _, f in free do
			local a, b = f[1], f[2]
			for k = a + 1, b - 1 do
				keys[k][2] = (keys[a][2] :: Vector3):Lerp(keys[b][2], (k - a) / (b - a))
			end
		end
	end
	line()
	for _ = 1, soft do
		local last = keys[1][2]
		for k = 2, n - 1 do
			local me = keys[k][2]
			keys[k][2], last = last * 0.25 + me * 0.5 + keys[k + 1][2] * 0.25, me
		end
		line()
	end
	return keys
end
local block: Skel? = nil
local function during(list: { any }, t: number, palm: boolean?): boolean
	for _, h in list do
		if (not palm or h.palm) and t >= (h.a or h[1]) and t <= (h.b or h[2]) then
			return true
		end
	end
	return false
end
-- Подгоняет сцену под тело s: сгибы те же, а центр тяжести сдвинут (s.fix) так, чтобы стопы, ладони и седалище остались на своих опорах. world(t): сани в миг t.
-- rest: зовётся после каждой позы, здесь счёт можно отложить до следующего кадра. lift: насколько сдвинулись ладони того, кто держит. Без него считается сам держащий, и ответ это и есть сдвиг его ладоней.
function Act.fit(role: Role, s: Skel, from: number, to: number, world: (number) -> World, lift: { { any } }?, rest: (() -> ())?): { { any } }
	if not block then
		local list: { [string]: any } = {}
		for name, b in BLOCK do
			list[name] = { base = CFrame.new(b[1], b[2], b[3]), low = CFrame.new(b[4], b[5], b[6]), size = V3(b[7], b[8], b[9]) }
		end
		block = Act.skel(list)
	end
	local ref = block :: Skel
	for _, side in { "Left", "Right" } do
		local me, he = s[side], ref[side]
		me.arm = (if s.stiff then me.hand.Magnitude else me.elbow.Magnitude + me.wrist.Magnitude + me.palm) / (he.elbow.Magnitude + he.wrist.Magnitude + he.palm)
		me.leg = (if s.stiff then me.foot.Magnitude else me.knee.Magnitude + me.ankle.Magnitude + me.sole) / (he.knee.Magnitude + he.ankle.Magnitude + he.sole)
	end
	local n = math.ceil((to - from) / 0.03)
	-- Считается в осях дороги, где полёт прямой, хранится в осях саней: на гребне они стоят не совсем так, как здесь.
	local function onto(keys: { { any } }): { { any } }
		local out = {}
		for i, k in keys do
			out[i] = { k[1], world(k[1]).real:VectorToObjectSpace(k[2]) }
		end
		return out
	end
	local under = lift == nil
	s.knee, s.fix, s.drop = nil, nil, nil
	local knee: { [string]: { { any } } } = { Left = {}, Right = {} }
	local fix: { { any } }, raise: { { any } } = {}, {}
	local function hand(name: string, t: number): boolean -- ладонь в ладони
		return string.find(name, "Hand") ~= nil and during((if name == "LeftHand" then role.LH else role.RH).hold, t, true)
	end
	for i = 1, n + 1 do
		local t = from + (to - from) * (i - 1) / n
		local f = Act.pose(role, ref, t, world(t))
		for side, turn in f.knee do
			knee[side][i] = { t, turn }
		end
		-- У R6 сгибов нет, его сдвиг целиком находит вторая часть.
		local parts, center = dress(s, f.turn)
		local _, was = dress(ref, f.turn)
		local heart = f.root * was
		local e, k = V3(), 0
		if during((role :: any).sit, t) then
			e, k = f.parts.Root * ref.tip.Seat - heart - f.root.Rotation * (parts.Root * s.tip.Seat - center), 1
		else
			for name, at in f.on do
				local palm = hand(name, t)
				if if palm then not under else string.find(name, "Foot") then -- рука на спинке дотянется сама
					e += if s.stiff then V3() else at + (if palm then world(t).real:VectorToWorldSpace(track(lift :: any, t)) else V3()) - heart - f.root.Rotation * (sole(s, parts, name) - center)
					k += 1
				end
			end
		end
		fix[i] = { t, if k > 0 then e / k else false }
		if rest then
			rest()
		end
		local left, right = f.on.LeftHand, f.on.RightHand
		raise[i] = { t, if under and left and right and hand("LeftHand", t) then heart + f.root.Rotation * ((sole(s, parts, "LeftHand") + sole(s, parts, "RightHand")) / 2 - center) - (left + right) / 2 else false }
	end
	s.fix, s.knee = onto(settle(fix, 12)), knee
	if under and not s.stiff then
		for i, r in raise do
			r[2] = if r[2] then r[2] + fix[i][2] else false
		end
		lift = onto(settle(raise, 12))
	end
	-- Где конечность не дотянулась, тело подходит ближе.
	for _ = 1, if s.stiff then 8 else 4 do
		local next_: { { any } } = {}
		for i = 1, n + 1 do
			local t = fix[i][1]
			local w = world(t)
			w.lift = lift
			local f = Act.pose(role, s, t, w)
			if rest then
				rest()
			end
			local e, k = V3(), 0
			for name, at in f.on do
				local far = at - sole(s, f.parts, name)
				if far.Magnitude > 0.01 and (lift or not hand(name, t)) then
					e += far
					k += 1
				end
			end
			next_[i] = { t, if k > 0 then fix[i][2] + e / k elseif next(f.on) or during((role :: any).sit, t) then fix[i][2] else false }
			if not lift and raise[i][2] then
				raise[i][2] = (sole(s, f.parts, "LeftHand") + sole(s, f.parts, "RightHand") - (f.on.LeftHand or V3()) - (f.on.RightHand or V3())) / 2
			end
		end
		fix = settle(next_, 2)
		s.fix = onto(fix)
	end
	-- Сел так близко к спинке, что рука на ней проворачивается за спиной: он убирает её раньше.
	if not s.stiff then
		local drop: { [string]: number } = {}
		local last: Frame? = nil
		for _, k in fix do
			local t = k[1]
			if t < 1.2 then
				continue
			end
			local w = world(t)
			w.lift = lift
			local f = Act.pose(role, s, t, w)
			for _, side in if last then { "Left", "Right" } else {} do
				local name = side .. "Shoulder"
				local _, far = ((last :: Frame).turn[name]:Inverse() * f.turn[name]):ToAxisAngle()
				if f.on[side .. "Hand"] and not drop[side] and far > 0.5 then
					drop[side] = t - 0.3
				end
			end
			last = f
			if rest then
				rest()
			end
		end
		s.drop = drop
	end
	return lift or onto(settle(raise, 12))
end

-- Летит в стороне от своей дуги, самое большее на way: разойтись с крупным напарником. Дуга параболой, поэтому падение остаётся падением.
function Act.hop(role: Role, s: Skel, way: Vector3)
	for i, k in role.mass do
		if k[3] then
			for _, f in s.fix or {} do
				local u = (f[1] - k[1]) / (role.mass[i + 1][1] - k[1])
				f[2] += way * (if u > 0 and u < 1 then 4 * u * (1 - u) else 0)
			end
		end
	end
end

return Act
