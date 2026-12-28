--!strict
-- Кукла: зверь со скелетом, которого сцена ведёт по ключам, а не походкой Beast. Здесь только счёт, сами позы у того, кто её водит.
-- Кости тела ставит put, руку и ногу к нужной точке сгибает reach, мягкие части отстают сами (soft).
local Rig = require(script.Parent.Rig)

local Puppet = {}
local clamp, sqrt = math.clamp, math.sqrt

export type Key = { any } -- { время, x, y, z, snap = удар: приходит с разгоном и встаёт }
export type Track = { Key }
type Soft = { tip: Vector3, w: number, z: number, limit: number, share: number, soil: boolean?, q: Vector3?, v: Vector3, was: Vector3 }
type Limb = { up: string, bones: { string }, joint: CFrame, l1: number, l2: number, rest1: CFrame, rest2: CFrame, axis: Vector3, side: Vector3?, dir: Vector3, twist: number, turn: number, post: number? }
export type Doll = { rig: Rig.Rig, at: { [string]: CFrame }, rot: { [string]: CFrame }, soft: { [string]: Soft }, limbs: { [string]: Limb }, root: string, dt: number, loose: number, floor: number?, fast: any, slow: { [string]: CFrame }? } -- slow: прошлые повороты костей, которым быстрый рывок запрещён, loose: во сколько раз сильнее отстаёт мягкое, floor: ниже этой высоты хвост не проваливается

-- Ход кривой между ключами b и c. Через промежуточный ключ она идёт не сбавляя, у крайней точки замирает и дальше ключа не проскакивает.
-- Соседи ближе 2 мс это склейка: через неё кривая не тянется.
function Puppet.curve(t: number, a: Key?, b: Key, c: Key, d: Key?, i: number): number
	local from, to = b[i] or 0, c[i] or 0
	local h = c[1] - b[1]
	local mid = (to - from) / h
	local function slope(l: number, r: number, x: number, y: number): number
		return if l * r <= 0 then 0 else 3 * (x + y) / ((2 * y + x) / l + (y + 2 * x) / r)
	end
	local m0, m1 = mid, mid
	if (b :: any).snap then
		m0 = mid
	elseif a and b[1] - a[1] > 0.002 then
		m0 = slope((from - (a[i] or 0)) / (b[1] - a[1]), mid, b[1] - a[1], h)
	end
	if (c :: any).snap then
		m1 = mid * 1.6
	elseif d and d[1] - c[1] > 0.002 then
		m1 = slope(mid, ((d[i] or 0) - to) / (d[1] - c[1]), h, d[1] - c[1])
	end
	local u = (t - b[1]) / h
	local v = 1 - u
	return from * v * v * (1 + 2 * u) + to * u * u * (3 - 2 * u) + h * u * v * (m0 * v - m1 * u)
end

-- Номер ключа, после которого идёт время t.
function Puppet.find(keys: { any }, t: number): number
	local lo, hi = 1, #keys
	while hi - lo > 1 do
		local m = (lo + hi) // 2
		if keys[m][1] <= t then
			lo = m
		else
			hi = m
		end
	end
	return lo
end

function Puppet.at(keys: Track, t: number): (number, number, number)
	local n = #keys
	local k = if t <= keys[1][1] then keys[1] elseif t >= keys[n][1] then keys[n] else nil
	if k then
		return k[2], k[3] or 0, k[4] or 0
	end
	local i = Puppet.find(keys, t)
	local a, b, c, d = keys[i - 1], keys[i], keys[i + 1], keys[i + 2]
	local curve = Puppet.curve
	return curve(t, a, b, c, d, 2), curve(t, a, b, c, d, 3), curve(t, a, b, c, d, 4)
end

-- Оси кости: вниз вдоль неё, x вдоль оси сустава.
local function frame(along: Vector3, hinge: Vector3): CFrame
	local y = -along.Unit
	local x = (hinge - y * hinge:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end
-- Поворот по двум направлениям: куда смотрят пальцы (-y кости) и ладонь (-z).
function Puppet.palm(fingers: Vector3, palm: Vector3): CFrame
	local y = -fingers.Unit
	local z = -(palm - y * palm:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

Puppet.SOLE = 0.35 -- высота опоры у ноги без щиколотки, в мерках модели
-- soft: кость -> { конец от точки сгиба, частота Гц, затухание, предел градусов, доля инерции, true: ложится на землю }, в единицах модели.
function Puppet.new(rig: Rig.Rig, soft: { [string]: { any } }, limbs: { string }): Doll
	local nodes = rig.nodes :: any
	local d: Doll = { rig = rig, at = {}, rot = {}, soft = {}, limbs = {}, root = nodes[1].name, dt = 0, loose = 1 }
	for name, s in soft do
		if rig:has(name) then
			d.soft[name] = { tip = s[1] * rig.scale, w = s[2] * 2 * math.pi, z = s[3], limit = math.rad(s[4]), share = s[5], soil = s[6], v = Vector3.zero, was = Vector3.zero }
		end
	end
	for _, name in limbs do
		local one, two, three = rig.index[name .. "1"], rig.index[name .. "2"], rig.index[name .. "3"]
		if one and two then
			local a, b = nodes[two].offset.Position, if three then nodes[three].offset.Position else Vector3.zero
			if not three then -- нога столбом: щиколотки нет, точка опоры у самой подошвы
				local y, i = 0, two
				while i do
					y += nodes[i].offset.Position.Y
					i = nodes[i].parent
				end
				b = Vector3.new(0, Puppet.SOLE * rig.scale - y, 0)
			end
			local hinge = a:Cross(b)
			d.limbs[name] = {
				up = nodes[nodes[one].parent].name, bones = if three then { name .. "1", name .. "2", name .. "3" } else { name .. "1", name .. "2" }, joint = nodes[one].offset, l1 = a.Magnitude, l2 = b.Magnitude,
				rest1 = frame(a, hinge):Inverse(), rest2 = frame(b, hinge):Inverse(), axis = b.Unit, turn = 0, dir = b.Unit,
				twist = if string.sub(name, 1, 3) ~= "Arm" then 0 elseif string.sub(name, -1) == "R" then -1.3 else 1.3, -- ладонь поворачивается внутрь
			}
		end
	end
	return d
end

-- Тело ставится от первой кости (таз, ствол): at это её место и поворот.
function Puppet.start(d: Doll, at: CFrame, dt: number)
	d.dt = dt
	table.clear(d.rot)
	table.clear(d.at)
	d.at[d.root] = at
end

-- Поворот кости относительно родителя. Отдаёт, где она оказалась.
function Puppet.put(d: Doll, name: string, rot: CFrame): CFrame
	local i = d.rig.index[name]
	if not i then
		return CFrame.identity
	end
	local node = (d.rig.nodes :: any)[i]
	d.rot[name] = rot
	local world = d.at[(d.rig.nodes :: any)[node.parent].name] * node.offset * rot
	d.at[name] = world
	return world
end

-- Сгибает конечность так, чтобы третья кость встала в goal. pole: куда смотрит локоть или колено, shrug: насколько плечо может подать руку вперёд.
function Puppet.turnTo(from: Vector3, to: Vector3): CFrame
	local axis = from:Cross(to)
	return if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to))) else CFrame.identity
end
function Puppet.reach(d: Doll, name: string, goal: CFrame, pole: Vector3, shrug: number)
	local l = d.limbs[name]
	if not l then
		return
	end
	local base = d.at[l.up] * l.joint
	local from = base.Position
	local to = goal.Position - from
	local full = (l.l1 + l.l2) * 0.985
	if to.Magnitude > full and shrug > 0 then
		from += to.Unit * math.min(shrug, to.Magnitude - full)
		to = goal.Position - from
	end
	local far = clamp(to.Magnitude, math.abs(l.l1 - l.l2) + 0.1, (l.l1 + l.l2) * 0.999)
	local dir = to.Unit
	local side = pole - dir * pole:Dot(dir)
	-- Локоть помнит, где был: когда рука проходит вдоль pole, он не перескакивает на другую сторону, а обходит.
	local was = l.side
	if was then
		local bend = l.dir:Cross(dir)
		if bend.Magnitude > 1e-4 then -- сторона поворачивается вместе с рукой
			was = CFrame.fromAxisAngle(bend.Unit, math.asin(math.min(1, bend.Magnitude))):VectorToWorldSpace(was)
		end
		was = was - dir * was:Dot(dir)
		side = was.Unit * math.exp(-d.dt * 9 * side.Magnitude) + side * (1 - math.exp(-d.dt * 9 * side.Magnitude))
	end
	side = if side.Magnitude > 0.01 then side.Unit else dir:Cross(Vector3.xAxis).Unit
	l.side, l.dir = side, dir
	local c = clamp((l.l1 * l.l1 + far * far - l.l2 * l.l2) / (2 * l.l1 * far), -1, 1)
	local joint = from + dir * (l.l1 * c) + side * (l.l1 * sqrt(1 - c * c))
	local tip = from + dir * far
	local hinge = side:Cross(dir)
	if not l.bones[3] then
		-- Нога-столб без стопы: голень стоит ровно, присед прячется в бедро. Высоко поднятая гнётся, как у всех.
		local down = goal.Rotation:VectorToWorldSpace(l.axis)
		local knee = tip - down * l.l2 - from
		local w = clamp(((l.l1 - knee.Magnitude) / l.l1 - 0.2) / 0.25, 0, 1) * (1 - (l.post or 0)) -- стоящая не гнётся совсем
		local aim = (tip - joint).Unit:Lerp((tip - from - knee.Unit * math.min(knee.Magnitude, l.l1 * 1.05)).Unit, 1 - w * w * (3 - 2 * w)).Unit
		joint = tip - aim * l.l2
		local one = frame(joint - from, hinge) * l.rest1
		local two = Puppet.turnTo(down, aim) * goal.Rotation
		d.rot[l.bones[1]], d.at[l.bones[1]] = base:Inverse() * (one + from), one + from
		d.at[l.bones[2]] = two + joint
		d.rot[l.bones[2]] = (d.at[l.bones[1]] * d.rig.nodes[d.rig.index[l.bones[2]]].offset):Inverse() * d.at[l.bones[2]]
		return
	end
	local one = frame(joint - from, hinge) * l.rest1
	local two = frame(tip - joint, hinge) * l.rest2
	-- Половину поворота кисти вокруг предплечья берёт на себя предплечье: иначе запястье скручивается фантиком.
	local axis, angle = (two:Inverse() * goal.Rotation):ToAxisAngle()
	local twist = 2 * math.atan2(axis:Dot(l.axis) * math.sin(angle / 2), math.cos(angle / 2))
	-- У самого предела предплечье не прокручивается за кадр, а доворачивается: кисть при этом стоит как задано.
	twist = l.twist + (twist - l.twist + math.pi) % (2 * math.pi) - math.pi
	l.turn = if was then l.turn + clamp(twist - l.turn, -14 * d.dt, 14 * d.dt) else twist
	twist = l.turn
	two *= CFrame.fromAxisAngle(l.axis, twist * 0.5)
	d.rot[l.bones[1]], d.at[l.bones[1]] = base:Inverse() * (one + from), one + from
	d.rot[l.bones[2]], d.at[l.bones[2]] = one:Inverse() * two, two + joint
	if l.bones[3] then
		d.rot[l.bones[3]], d.at[l.bones[3]] = two:Inverse() * goal.Rotation, goal.Rotation + tip
	end
end

-- Мягкая часть: конец на пружине тянется за своим местом и опаздывает, когда тело разгоняется, встаёт или бьёт.
local function lag(s: Soft, base: CFrame, dt: number, loose: number, floor: number?): CFrame
	local share = s.share * loose
	local goal = base * s.tip
	local q = s.q or goal
	if not s.q then
		s.was = goal
	end
	local step = goal - s.was
	s.was = goal
	if dt > 0 then
		q += step * (1 - share)
		local speed = step * share / dt
		s.v += ((goal - q) * (s.w * s.w) - (s.v - speed) * (2 * s.z * s.w)) * dt
		q += s.v * dt
	end
	if floor and q.Y < floor then
		q, s.v = Vector3.new(q.X, floor, q.Z), Vector3.new(s.v.X, math.max(0, s.v.Y), s.v.Z)
	end
	local rest, now = goal - base.Position, q - base.Position
	local axis = rest:Cross(now)
	local angle = math.atan2(axis.Magnitude, rest:Dot(now))
	local held = s.limit * math.tanh(angle / s.limit)
	local turn = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, held) else CFrame.identity
	-- Конец дальше предела не копится: иначе часть висела бы на нём и возвращалась рывком.
	s.q = if angle > s.limit * 1.6 then base.Position + CFrame.fromAxisAngle(axis.Unit, s.limit * 1.6):VectorToWorldSpace(rest) else base.Position + now.Unit * rest.Magnitude
	return base.Rotation:Inverse() * turn * base.Rotation
end

-- Склейка: пружины встают на место, локти забывают прошлое.
function Puppet.rest(d: Doll)
	for _, s in d.soft do
		s.q, s.v = nil, Vector3.zero
	end
	for _, l in d.limbs do
		l.side = nil
	end
end

-- Ставит всё остальное и двигает модель.
function Puppet.finish(d: Doll, dt: number)
	local nodes = d.rig.nodes :: any
	for _, node in nodes do
		local rot = d.rot[node.name] or CFrame.identity
		if not node.parent then
			d.rig:shift(node.name, CFrame.identity)
			continue
		end
		local base = d.at[nodes[node.parent].name] * node.offset
		local s = d.soft[node.name]
		if s then
			rot *= lag(s, base * rot, dt, d.loose, if s.soil then d.floor else nil)
		end
		local was = d.slow and d.slow[node.name] -- суставы не щёлкают
		if was then
			local _, angle = (was:Inverse() * rot):ToAxisAngle()
			local top = (if d.fast and d.fast[node.name] then 26 else 16.5) * dt
			if dt > 0 and math.abs(angle) > top then
				rot = was:Lerp(rot, top / math.abs(angle))
			end
			(d.slow :: any)[node.name] = rot
		end
		d.at[node.name] = base * rot
		d.rig:shift(node.name, rot)
	end
	d.rig:place(d.at[d.root] * nodes[1].offset:Inverse())
end

return Puppet
