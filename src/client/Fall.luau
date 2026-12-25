--!strict
-- Хранитель в сцене спасения: заметил Бо, согнулся вокруг ладони, отлетел кувырком, два раза ударился о дорогу, проехал на брюхе, встал и пятится.
-- Позу и пружины даёт Beast, здесь путь тела, вращение и опора: в кувырке тело лежит на дороге той точкой, которая сейчас ниже всех.
-- Чем хранители отличаются друг от друга, записано в Foes.
local Animator = require(script.Parent.Animator)
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)
local Foes = require(script.Parent.Foes)

local Fall = {}
local V = Vector3.new
local rad, clamp, sin, cos = math.rad, math.clamp, math.sin, math.cos

type Kind = Foes.Kind
local KIND = Foes.KIND

export type Fall = {
	rig: Rig.Rig, kind: Kind, path: Puppet.Track, roll: Puppet.Track, miss: Vector3, place: (number, number, number) -> CFrame, clock: (number) -> number, m: number,
	free: number, off: number, -- отпустил сани; его отпустил Бо
	parts: { any }, flat: { [number]: Vector3 }, -- куда отогнуты хвосты: направление помнится, иначе у отвесного хвоста оно скачет
	bent: { [number]: CFrame }, -- и как они стояли в прошлом кадре: перехлестнуть за кадр хвост не может
	up: number, fall: number, -- насколько дорога приподняла тело и с какой скоростью оно с этого опускается
	grab: CFrame?, turn: CFrame, -- как его схватили и как он с тех пор повёрнут: кисть Бо поворачивается вместе с ним
	pace: { { t: number, from: number, to: number } }, at: Vector3, on: boolean, z: number, lands: { number },
}

local HIT, DOWN, STOP, RISE, BACK = 3.05, 4.34, 4.8, 4.98, 5.1 -- удар, улёгся, трясёт головой, встаёт, пятится

local GAP = 0.15 -- просвет под опорной точкой: точек на теле немного, между ними сетка чуть ниже

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function Fall.kind(rig: Rig.Rig): Kind
	return KIND[rig.id] or KIND.forest_leshy
end
-- Точка на теле, куда ударит ладонь. m: зеркало сцены, оно меняет бок и щупальце.
local function bone(rig: Rig.Rig, m: number): CFrame
	local node = string.gsub(Fall.kind(rig).node, "[%%#]", { ["%"] = if m > 0 then "R" else "L", ["#"] = if m > 0 then "L" else "R" })
	return rig:node(if rig:has(node) then node elseif rig:has("Chest") then "Chest" else "Body")
end
function Fall.touch(rig: Rig.Rig, m: number): Vector3
	return bone(rig, m) * (Fall.kind(rig).touch * V(m, 1, 1) * rig.height)
end

-- place: точка на трассе в мерках сцены, clock: время движения, m: зеркало сцены, free: когда он отпускает сани.
function Fall.new(rig: Rig.Rig, place: (number, number, number) -> CFrame, clock: (number) -> number, m: number, free: number): Fall
	local k = Fall.kind(rig)
	local roll: Puppet.Track = {}
	for _, r in k.roll do
		table.insert(roll, { clock(r[1]), r[2], r[3] * m, r[4] * m })
	end
	local parts: { any } = {}
	for _, g in rig.anim.b.low do -- у подобранной лапы кожа тянется за телом, и точки кости торчат из неё: опирался бы на них, висел бы над дорогой
		local sink = (k.skin or {})[(rig.nodes :: any)[g.i].name]
		if sink and not g.bend then
			g = table.clone(g)
			g.sink = sink
		end
		table.insert(parts, g)
	end
	for name, tips in k.top do
		if not rig.index[name] then
			continue
		end
		local q = {}
		for _, tip in tips do
			table.insert(q, tip * rig.scale)
		end
		local g: any = { i = rig.index[name], q = q, bend = if string.sub(name, 1, 3) == "Ear" then Vector3.xAxis else nil, sink = (k.sink or {})[name] or (k.skin or {})[name] }
		g.chain = { g }
		table.insert(parts, g)
	end
	-- Пятится: пары лап по очереди, каждая переставляется, пока тело едет назад.
	local pace = {}
	for i = 0, 6 do
		table.insert(pace, { t = BACK + i * 0.3, from = i * 5, to = (i + 2) * 5 })
	end
	local lands = {}
	for _, arc in k.arcs do
		table.insert(lands, arc[2])
	end
	return {
		rig = rig, kind = k, path = {}, roll = roll, miss = Vector3.zero,
		place = function(x: number, y: number, z: number): CFrame
			return place(x * m, y, z)
		end, clock = clock, m = m, pace = pace, at = Vector3.zero, on = false, z = 0, up = 0, fall = 0, grab = nil, turn = CFrame.identity, flat = {}, bent = {}, parts = parts,
		free = free, off = if k.hold then k.hold[#k.hold][1] else free, lands = lands,
	}
end

-- Где точка мира в мерках сцены.
local function inside(f: Fall, p: Vector3): (number, number, number)
	local o = f.place(0, 0, 0):PointToObjectSpace(p)
	return o.X * f.m, o.Y, -o.Z
end

-- Тело отпущено и летит само: дуги по очереди, скорость гасит воздух, потом скользит и встаёт.
local function launch(f: Fall, c: Vector3)
	local h, k, T = f.rig.height, f.kind, f.clock
	local x, y, z = inside(f, c)
	local a0 = T(f.off)
	local last = k.arcs[#k.arcs][2]
	local function far(a: number): number
		return k.far * (1 - math.exp(-1.2 * (a - a0))) / (1 - math.exp(-1.2 * (T(last) - a0)))
	end
	local path: Puppet.Track = { { a0, x, y, z } }
	local lie = (k.lie or 0.34) * h -- на такой высоте середина тела, когда он лежит
	local from = y
	for _, arc in k.arcs do
		local s0, s1 = T(math.max(arc[1], f.off)), T(arc[2])
		for j = 1, 6 do
			local a = s0 + (s1 - s0) * j / 6
			local w = j / 6
			table.insert(path, { a, x + (k.side - x) * ease((a - a0) / 0.9), from + (lie - from) * w + arc[3] * 4 * w * (1 - w), z - far(a) })
		end
		from = lie
	end
	-- Дальше высоту держит дорога (rest): середина нарочно ниже, чем он может лечь.
	local low, z2 = 0.1 * h, path[#path][4]
	table.insert(path, { T(last + 0.14), k.side, low, z2 - 9 })
	table.insert(path, { T(last + 0.5), k.side, low, z2 - 15 })
	table.insert(path, { T(12), k.side, low, z2 - 15.01 })
	f.path = path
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
-- soft: только отгибает: тело держит Бо. quick: быстрее этого, рад/с, хвост не гнётся.
local function rest(f: Fall, road: CFrame, dt: number, quick: number, soft: boolean?)
	local rig = f.rig
	local parts = f.parts
	local hard = math.huge
	for _, g in parts do
		if not g.bend then
			hard = math.min(hard, (lowest(rig, g, road)) + (g.sink or 0) * rig.height)
		end
	end
	local up = 0 -- насколько тело поднято над своим путём
	if hard < GAP and not soft then
		up = GAP - hard
		rig:place((rig.root :: CFrame) + road.UpVector * up)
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
				node.rot = was:Lerp(node.rot, math.min(1, quick * dt / math.max(angle, 1e-3)))
			end
			f.bent[i] = node.rot
		end
	end
	rig:place(rig.root :: CFrame)
	-- Что не отогнулось, держит на себе всё тело: на голову он тоже опирается. Кончикам хвостов можно уйти в снег.
	local left = 0
	for _, g in parts do
		left = math.min(left, (lowest(rig, g, road)) + (if g.bend then 0.02 else g.sink or 0) * rig.height)
	end
	if left < GAP and not soft then
		up += GAP - left
	else
		left = GAP
	end
	-- Поднимается сразу, а опускается падая: лапа убралась из-под тела, и оно не проваливается за кадр, но и не висит: за 0,07 с просвет вчетверо меньше, а когда встаёт, почти сразу: лапы под ним двигаются сами, и он не отрывается.
	f.fall += 190 * dt
	local gap = f.up - up
	local slow = math.max(0, math.min(gap - f.fall * dt, gap * (if quick < 12 then 0.0005 else 0.25) ^ (dt * 15)))
	f.up = up + slow
	if slow == 0 then
		f.fall = 0
	end
	if left < GAP or slow > 0 then
		rig:place((rig.root :: CFrame) + road.UpVector * (GAP - left + slow))
	end
end

-- Толчок: 0 до второго second, за 3 кадра до 1, потом гаснет.
local function jolt(t: number, second: number, fade: number): number
	return if t < second then 0 else ease((t - second) / 0.05) * math.exp(-math.max(0, t - second - 0.05) * fade)
end

-- Поправки позы: вздрагивает на шагах, смотрит на бегущего Бо, на ударе сжимается, в полёте болтается, потом лежит, трясёт головой и пятится.
function Fall.pose(f: Fall, t: number)
	local anim, m = f.rig.anim, f.m
	local h = f.rig.height
	anim.plain = not f.kind.hunt
	anim.tweak = function(o: any, foot: { [string]: { number } }): number?
		if t < f.free then
			local one, two = jolt(t, 0.284, 7), jolt(t, 0.679, 5)
			local see = ease((t - 0.34) / 0.12)
			local over = 1 + 0.15 * math.exp(-math.max(0, t - 0.46) * 9) * cos(math.max(0, t - 0.46) * 16)
			local fear = ease((t - 1.7) / 0.9)
			local crush = ease((t - HIT) / 0.034)
			o.look = o.look * (1 - see) - 0.35 * m * see * over * (1 - fear)
			o.neck += (0.02 - o.neck) * see * over + 0.3 * fear - 0.45 * crush -- голова с добычи поднимается ровно вперёд, на дорогу
			o.head += (0.08 - o.head) * see + 0.12 * fear
			o.jaw += (-0.08 - o.jaw) * math.max(one, see * (1 - fear)) + (-0.5 - o.jaw) * crush
			o.pitch += 0.07 * fear
			o.slide += 0.05 * fear
			o.spread -= 4 * ease((t - 2.3) / 0.4) -- крылья прижал: раскрытые закрыли бы удар
			o.ears -= 0.6 * math.max(one, two) + 0.3 * fear
			o.tail -= 0.5 * ease((t - 0.679) / 0.12)
			o.lift -= (1.1 * one + 0.8 * two + 1.5 * crush) / h
			o.tilt += 0.35 * m * crush
			o.chestY -= 0.3 * m * crush
			for _, l in anim.b.legs do -- на втором ударе отступает задней
				if not l.front and l.side == -m and l.down then
					local u = clamp((t - 0.7) / 0.22, 0, 1)
					foot[l.name][1] += 0.22 * sin(math.pi * u)
					foot[l.name][2] -= 2.5 / l.len * ease(u) * (if l.front then 0 else 1)
				end
			end
			return nil
		end
		local wide, beat = o.spread, o.beat
		if t < DOWN + 0.16 then
			local own = f.kind.air
			local whip = math.exp(-(t - f.free) * 5)
			o.look, o.tilt = -0.9 * whip * m, 0.5 * whip * m
			o.chestY = -0.35 * whip * m
			o.neck = -0.5 * whip + 0.25 * sin((t - f.free) * 9)
			o.jaw, o.ears = -0.5, -0.6
			o.tail = 0.5 * sin((t - f.free) * 8)
			o.pitch, o.lift = 0, 0
			for _, l in anim.b.legs do
				local w = (t - f.free) * 13 + (if l.front then 0 else 1.9) + l.side * 0.7
				foot[l.name] = { 0.24 + 0.16 * sin(w), (if l.front then -0.25 else 0.25) + 0.3 * sin(w + 1), 0.3 * sin(w) }
			end
			if own then
				own(o, foot, t, anim.b, f.m)
			end
			if t < DOWN then
				return 0
			end
		end
		-- Поза лёжа приходит за 0,16 с поверх кувырка.
		local fly, kick = table.clone(o), {}
		for name, v in foot do
			kick[name] = table.clone(v)
		end
		-- Лежит, трясёт головой, встаёт низко, хвост поджат, пятится.
		local up = ease((t - RISE) / 0.22)
		local shake = sin((t - STOP) * 34) * math.exp(-math.max(0, t - STOP - 0.12) * 9) * ease((t - STOP) / 0.06)
		o.look = 0.34 * shake
		o.tilt = 0.34 * shake
		o.neck += (-0.28 - o.neck) * (1 - up) - 0.55 * up
		o.head += 0.35 * up
		o.ears, o.tail = -0.95, 0.15 - 0.85 * up
		o.jaw = -0.12 * (1 - up)
		o.pitch *= up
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
			local w = t * 5 + l.side
			local limp = 1 - up -- лёжа лапы полусогнуты и чуть шевелятся
			foot[l.name] = { 0.22 * rise + (0.2 + 0.05 * sin(w)) * limp, (stand - back) / l.len + (if l.front then -0.3 else 0.3) * limp, 0.2 * limp }
		end
		-- Встаёт через живот: лапы подобраны, пока корпус переваливается с бока, потом разгибаются и поднимают его.
		local fold = 0.55 * ease((t - STOP + 0.1) / 0.14) * (1 - ease((t - 5.04) / 0.24))
		for _, l in anim.b.legs do
			foot[l.name][1] += fold
		end
		local calm = ease((t - DOWN) / 0.16)
		for _, name in { "look", "tilt", "neck", "head", "ears", "tail", "jaw", "chestY" } do
			o[name] = fly[name] + (o[name] - fly[name]) * calm
		end
		o.spread, o.beat = fly.spread + (wide - fly.spread) * calm, fly.beat + (beat - fly.beat) * calm -- крылья складываются вместе с падением
		for name, v in foot do
			for i = 1, 3 do
				v[i] = kick[name][i] + (v[i] - kick[name][i]) * calm
			end
		end
		return if up < 1 then up else nil
	end
end

-- t: время сцены, a и dt: время движения. from: где он стоял, когда отпустил сани.
function Fall.step(f: Fall, t: number, a: number, dt: number, from: CFrame)
	local rig, k = f.rig, f.kind
	local anim = rig.anim
	local mid = CFrame.new(0, k.mid * rig.height, 0)
	Fall.pose(f, t)
	anim.tau, anim.up, anim.road, anim.sunk, anim.face, anim.clasp = nil, 0, nil, 0, nil, nil
	anim.next = anim.t + 9 -- жестам покоя здесь не место
	local turn, yaw, roll = Puppet.at(f.roll, a)
	local rot = CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(turn), 0, 0) * CFrame.Angles(0, 0, rad(roll))
	local hold = k.hold
	if hold and #f.path == 0 then
		local x, y, z = inside(f, Fall.touch(rig, f.m))
		for i, h in hold do
			table.insert(f.path, { f.clock(h[1]), h[2], h[3], h[4] })
			if i == 1 then
				f.path[1] = { f.clock(f.free), x, y, z }
			end
		end
		f.miss = Fall.touch(rig, f.m) - f.place(x, y, z).Position
		f.grab = bone(rig, f.m).Rotation:Inverse()
	elseif not hold and not f.on then
		launch(f, (from * mid).Position)
	end
	f.on = true
	if hold and t < f.off then
		local x, y, z = Puppet.at(f.path, a)
		local grip = f.place(x, y, z).Position + f.miss
		f.miss *= math.exp(-dt * 6)
		local root = (rig.root :: CFrame)
		local c = root:PointToObjectSpace(Fall.touch(rig, f.m))
		anim.ease, anim.crouch = 16, 0
		Animator.step(rig, dt, CFrame.new(grip) * f.place(0, 0, z).Rotation * rot * CFrame.new(-c), "air", 0)
		rig:place((rig.root :: CFrame) + (grip - Fall.touch(rig, f.m))) -- шея гнётся, а точка в ладони остаётся в ладони
		if k.bend then
			k.bend(rig, t, f.m, f.place(0, 0, z).Position.Y)
		end
		rest(f, f.place(0, 0, z), dt, 12, true)
		f.turn = if k.hook then CFrame.identity else bone(rig, f.m).Rotation * (f.grab or CFrame.identity)
		f.at = (rig:node(if rig:has("Chest") then "Chest" else "Body").Position + rig:node("Body").Position) / 2
		return
	elseif hold then
		launch(f, ((rig.root :: CFrame) * mid).Position)
		k = table.clone(k)
		k.hold = nil
		f.kind = k
	end
	local x, y, z = Puppet.at(f.path, a)
	f.miss *= math.exp(-dt * 6)
	-- Назад тело идёт ровно, лапы шагают под ним.
	local p = f.pace
	f.z = clamp((t - p[1].t - 0.05) / 0.3, 0, #p - 1) * 5
	anim.ease = if t < DOWN then 16 elseif t < RISE then 9 else 12
	anim.crouch = if t < RISE then 0 else ease((t - RISE) / 0.2)
	local c = CFrame.new(f.place(x, y, z - f.z).Position + f.miss) * f.place(0, 0, z - f.z).Rotation
	local at = c * rot * mid:Inverse()
	Animator.step(rig, dt, at, if t < RISE then "air" else "idle", 0)
	if t < RISE + 0.22 then -- пока не встал, корпус ведёт кувырок: покачивание стоящего зверя здесь дало бы рывок
		rig:place(at:Lerp(rig.root :: CFrame, ease((t - RISE) / 0.22)))
	end
	if k.bend then -- до опоры: лежит он на том, что отогнуто
		k.bend(rig, t, f.m, f.place(0, 0, z).Position.Y)
	end
	rest(f, f.place(0, 0, z - f.z), dt, if t < STOP then 12 else 5)
	f.at = (rig:node(if rig:has("Chest") then "Chest" else "Body").Position + rig:node("Body").Position) / 2
end

return Fall
