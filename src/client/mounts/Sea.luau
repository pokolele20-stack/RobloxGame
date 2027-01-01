--!strict
-- Водяные под седлом: общее для тех, кто плывёт по снегу без лап (нарвал, удильщик, слизень, левиафан). Здесь только счёт: как мягко догнать, как вылететь из сугроба, как уплыть. Чем кто гребёт и как сажает, решает файл вида.
local Env = require(script.Parent.Parent.Env)
local Kit = require(script.Parent.Kit)
local Sound = require(script.Parent.Parent.Sound)
local Sea = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, max, min, clamp, exp, sqrt = math.sin, math.pi, math.max, math.min, math.clamp, math.exp, math.sqrt
local ease = Kit.ease

function Sea.flip(v: Vector3, side: number): Vector3 -- место слева от зверя для того, кто садится справа
	return if side > 0 then V3(-v.X, v.Y, v.Z) else v
end
function Sea.step(t: number, from: Vector3, to: Vector3, a: number, c: number, high: number): Vector3 -- стопа переносится с a до c секунды
	local u = clamp((t - a) / (c - a), 0, 1)
	return from:Lerp(to, ease(u)) + V3(0, high * sin(pi * u), 0)
end
-- Число догоняет цель и само помнит, где было: сколько раз за кадр ни спроси, сдвинется один раз. Походка пропала, а седок выпрямился плавно.
function Sea.soft(one: any, key: string, t: number, goal: Vector3, rate: number): Vector3
	local all: { [string]: any } = one.soft_ or {}
	one.soft_ = all
	local e = all[key]
	if not e then
		e = { t = t, was = goal, now = goal, dt = 0 }
		all[key] = e
	elseif e.t ~= t then
		e.dt, e.t, e.was = clamp(t - e.t, 0, 0.2), t, e.now
	end
	local now = (e.was :: Vector3):Lerp(goal, 1 - exp(-e.dt * rate))
	e.now = now
	return now
end
-- Цепь костей на пружинах: каждая тянется к своему углу (вниз, вбок, набок), кончик отстаёт. list: { кость, частота, затухание }.
type Link = { i: number, w: number, z: number, x: Vector3, v: Vector3 }
function Sea.chain(b: any, list: { any }): { Link }
	local out: { Link } = {}
	for _, q in list do
		table.insert(out, { i = b.index[q[1]], w = q[2] * pi * 2, z = q[3], x = Vector3.zero, v = Vector3.zero })
	end
	return out
end
function Sea.bend(b: any, l: Link, goal: Vector3, dt: number)
	local n = max(1, math.ceil(dt / 0.01))
	local h = dt / n
	for _ = 1, n do
		l.v += (l.w * l.w * (goal - l.x) - 2 * l.z * l.w * l.v) * h
		l.x += l.v * h
	end
	b.rig.nodes[l.i].rot = A(0, l.x.Y, 0) * A(l.x.X, 0, l.x.Z)
end
-- Кость не перескакивает: за секунду поворачивается не больше чем на rate радиан. Щупальце, которому резко сменили место, доходит до него дугой.
-- Прыжок игрока в трюке: настоящая тяжесть, та же, что у прыжка зверя. Присел, вытолкнулся ровным усилием, полетел по дуге, погасил удар ногами.
Sea.PUSH = 0.055 -- столько секунд длится толчок и столько же гасится удар
function Sea.arc(from: Vector3, to: Vector3, p: number, long: number): (Vector3, number) -- где он через p секунд полёта длиной long, и какая доля полёта прошла
	p = clamp(p, 0, long)
	return from:Lerp(to, p / long) + V3(0, workspace.Gravity / 2 * p * (long - p), 0), p / long
end
function Sea.kick(from: number, to: number, long: number): number -- скорость отрыва вверх; с обратным знаком drop скорость удара
	return (to - from) / long + workspace.Gravity * long / 2
end
function Sea.squat(p: number, q: number, hit: number, go: number): number -- насколько присел: p секунд как приземлился, q осталось до отрыва, hit и go скорости
	p, q = max(0, p), max(0, q)
	local deep = max(hit, go) * Sea.PUSH / 2
	local a, c = if hit > 0 then 2 * deep / hit else 0, if go > 0 then 2 * deep / go else 0
	if q < c then
		return deep * (1 - ((c - q) / c) ^ 2)
	elseif p < a then
		return deep * (1 - ((a - p) / a) ^ 2)
	end
	local span = max(0, p + q - a - c)
	return deep - min(span * 2, 0.5) * deep * sin(pi * clamp((p - a) / max(1e-3, span), 0, 1)) ^ 2
end
function Sea.calm(b: any, list: { number }, rate: number)
	local m: any = b.calm_
	if not m then
		m = { t = b.t, now = {}, was = {}, dt = 0 }
		b.calm_ = m
	elseif m.t ~= b.t then
		m.was, m.now, m.dt, m.t = m.now, {}, clamp(b.t - m.t, 0, 0.1), b.t
	end
	for _, i in list do
		local node = b.rig.nodes[i]
		local was: CFrame?, now: CFrame = m.was[i], node.rot.Rotation
		if was then
			local _, turn = (was:Inverse() * now):ToAxisAngle()
			if math.abs(turn) > rate * m.dt then
				node.rot = was:Lerp(now, rate * m.dt / math.abs(turn))
			end
		end
		m.now[i] = node.rot.Rotation
	end
end
-- Пока сугроб растёт, зверь целиком под снегом и поднимается всё быстрее: hide, на сколько он в начале глубже, чем в миг вылета.
function Sea.hidden(t: number, out: number, hide: number): number
	return -hide * (1 - clamp(t / out, 0, 1) ^ 2.5)
end
-- Из-под снега: бугор дрожит, потом зверь вылетает, плюхается и закачивается. Отдаёт высоту и сколько секунд он уже снаружи.
function Sea.rise(one: any, t: number, tools: any, out: number, deep: number, over: number, size: number, hide: number): (number, number)
	local at = one.goal.Position
	tools.mound(one, at, if t < out then ease(t / out) else 1 - ease((t - out) / 0.3), if t < out then ease(t / out) * sin(t * 46) else 0, size)
	local u = t - out
	if u <= 0 then
		return -deep + Sea.hidden(t, out, hide), u
	end
	if not one.hits.out then
		one.hits.out = true
		tools.blast(at)
	end
	local up = 0.26
	return if u < up then -deep + (deep + over) * (1 - (1 - u / up) ^ 2) else over * (1 - min(1, (u - up) / 0.24) ^ 2), u
end
-- Уплывает: с go секунды разгоняется и сворачивает на q.turn, с dive ныряет за long секунд. Отдаёт место, долю нырка и «пропал».
function Sea.leave(q: any, dt: number, go: number, speed: number, dive: number, long: number, rate: number?): (CFrame, number, boolean) -- rate: как резво берёт с места
	local t = q.t
	if t > go then
		q.v += (speed - q.v) * (1 - exp(-dt * (rate or 3.2)))
		local curve = clamp(q.turn * 4, -2.6, 2.6) * min(1, (t - go) / 0.3) * dt
		q.turn -= curve
		q.at = q.at * A(0, curve, 0) * CF(0, 0, -q.v * dt)
	end
	local w = clamp((t - dive) / long, 0, 1)
	return q.at, w, w >= 1
end
-- Посадка, сход и прощание: числа позы лежат в own.put. Прощание начинается с той позы, в которой кончился сход (own.was), и за BYE секунд переходит в свою.
local BYE = 0.34
function Sea.offer(o: any, own: any, keys: { string })
	local put, t = own.put, own.bye
	local fresh = if t then ease(t / BYE) else 1
	local was: any = if t and own.was then own.was else {}
	for _, k in keys do
		local v = if put and put[k] ~= nil then put[k] else o[k]
		local old = was[k]
		if t and old ~= nil and fresh < 1 then
			v = if v == nil then old * (1 - fresh) elseif typeof(v) == "number" then old + (v - old) * fresh else (old :: Vector3):Lerp(v, fresh)
		elseif not t then
			was[k] = v
		end
		o[k] = v
	end
	if not t then
		own.was = was
	end
end
function Sea.hear(at: Vector3, name: string, pitch: number, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 80 then
		Sound.play(name, pitch, loud * (1 - far / 80))
	end
end
-- Щупальце или плавник не уходит в снег: кость, чья нижняя точка ушла, поднимается вокруг своего сустава. list: { кость, следующая или nil, её толщина }, от корня к концу.
function Sea.lie(b: any, list: { { any } }, drop: number?) -- drop: как быстро опускается обратно, рад/с; own.dig: кость, что вспахивает снег краем, её держит только сустав следующей
	local s, ground = b.s, b.rig.ground
	if not ground then
		return
	end
	for _, part in list do
		local name: string = part[1]
		local low = ground.low[name]
		if not low then
			continue
		end
		local bone = Kit.bone(b, name)
		local way: Vector3? = nil -- куда кость тянется по земле
		local lift = 0
		local function raise(to: Vector3, over: number)
			local d: Vector3 = way or Vector3.zero
			local out = to.X * d.X + to.Z * d.Z
			local far = sqrt(out * out + to.Y * to.Y)
			if bone.Y + to.Y < over and out > 0.2 * far then
				lift = max(lift, (math.asin(clamp((over - bone.Y) / far, -1, 0.95)) - math.atan2(to.Y, out)) * clamp((out / far - 0.2) / 0.5, 0, 1)) -- крутую кость подъём не спасёт: без щелчка
			end
		end
		local far: Vector3 = Vector3.zero
		for _, q in low do
			local to = bone.Rotation * V3(q[1], q[2], q[3])
			if to.Magnitude > far.Magnitude then
				far = to
			end
		end
		local child = if part[2] then bone.Rotation * (b.homes[part[2]] - b.homes[name]) else nil
		local flat: Vector3 = (child or far) * V3(1, 0, 1)
		if flat.Magnitude > 0.05 then
			way = flat.Unit
			for _, q in low do
				local to = bone.Rotation * V3(q[1], q[2], q[3]) * s
				raise(to, 0.08 - (if b.own.dig == name then 9 else 0))
			end
			if child then
				raise(child, part[3] * s)
			end
		end
		local was: number = b.own["lie" .. name] or 0
		lift = clamp(min(lift, 1), was - (drop or 5) * b.dt, was + 8 * b.dt)
		b.own["lie" .. name] = lift
		if lift > 0 and way then
			b.own["way" .. name] = way
		end
		local turn: Vector3? = b.own["way" .. name]
		if lift > 0.001 and turn then
			local node = b.rig.nodes[b.index[name]]
			node.rot *= CFrame.fromAxisAngle(bone:VectorToObjectSpace(turn:Cross(V3(0, 1, 0))), lift)
		end
	end
end
-- Стоял рядом и идёт к месту посадки: широкий зверь обходит игрока, а не проходит сквозь него. ring: круги тела { z, радиус } в studs. Дуга подбирается один раз, в первом кадре.
function Sea.skirt(one: any, base: CFrame, ring: { { number } }): CFrame
	local q = one.skirt
	if not q then
		local way = {}
		for n = 0, 18 do
			way[n + 1] = Kit.way(one, n / 18)
		end
		local p = one.root.Position
		local best, most = nil, -1e9
		local stop = one.spot.Position
		local function free(dx: number, dz: number, early: number): number
			local cost = 0
			for n, c in way do
				local u = (n - 1) / 18
				local w = sin(pi * u ^ early)
				local at = c + V3(dx * w, 0, dz * w)
				local who = p:Lerp(stop, ease((u - 0.3) / 0.6))
				for _, r in ring do
					local d = at * V3(0, 0, r[1]) - who
					local near = max(0, 1.5 - sqrt(d.X * d.X + d.Z * d.Z) + r[2]) -- чем глубже, тем хуже
					cost += near * near
				end
			end
			return cost
		end
		for _, far in { 0, 3, 5, 7, 9, 12 } do
			for a = 0, if far == 0 then 0 else 11 do
				for _, early in if far == 0 then { 1 } else { 0.6, 1 } do
					local dx, dz = far * math.cos(a * pi / 6), far * sin(a * pi / 6)
					local d = -free(dx, dz, early) - 0.4 * far
					if d > most then
						most, best = d, { V3(dx, 0, dz), early }
					end
				end
			end
		end
		q = best :: any
		one.skirt = q
		one.gap = max(one.gap, min(1.7, 1.15 + 0.05 * q[1].Magnitude))
	end
	local u = clamp(one.t / one.gap, 0, 1)
	return base + q[1] * sin(pi * u ^ q[2])
end
return Sea
