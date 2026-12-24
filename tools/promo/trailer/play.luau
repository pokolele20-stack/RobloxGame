-- Площадка для роликов со своим сюжетом: зверей, человечка, упряжку, снег и обломки двигает сцена, а не заезд.
-- Вставляется в дубль строкой --PLAY (clip.sh). После неё: stage(мир, место), actor(), man(), sled(), chunk(), play(секунды, каждый шаг).
local V, CF, A, clamp, sin, cos, pi, exp, min, max, abs = Vector3.new, CFrame.new, CFrame.Angles, math.clamp, math.sin, math.cos, math.pi, math.exp, math.min, math.max, math.abs
local ActingT, AnimT, DoubleT, PathT, AliveT = mod("Acting"), mod("Animator"), mod("Double"), mod("Path"), mod("Alive")
local function ease(u) u = clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function mix(a, b, u) return a + (b - a) * u end
local function hill(t, a, b, c, d) return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c))) end
-- Число по ключам { { секунда, значение }, … }: между ключами гладко.
local function keyed(keys, now) local a = keys[1] if now <= a[1] then return a[2] end for _, b in keys do if b[1] > now then return a[2] + (b[2] - a[2]) * ease((now - a[1]) / (b[1] - a[1])) end a = b end return a[2] end
local now, D = 0, 0
local cues, cast, men, chunks = {}, {}, {}, {}
local set -- папка своих вещей
local function cue(at, fn) table.insert(cues, { at = at, fn = fn }) end
local function on(d, x, y) return PathT.frame(d, x, y) end
local SNOW = { color = Color3.new(1, 1, 1), size = 3, life = 0.9, speed = 14, spread = 80, smoke = true, gravity = 8, drag = 2 }
local function puff(at, n, size, speed, o) local q = table.clone(SNOW) q.size, q.speed = size, speed for k, v in o or {} do q[k] = v end FxRec.burst(if typeof(at) == "CFrame" then at else CF(at), n, q) end
-- Обломок: падает, отскакивает, ложится. ground: высота земли под ним.
local function chunk(at, size, hex, v, spin, o)
	o = o or {}
	local p = MakeRec.part(size, at, Color3.fromHex(hex), set, o.neon and Enum.Material.Neon or nil, o.ball and Enum.PartType.Ball or nil)
	local c = { p = p, at = at, v = v, w = spin or V((math.random() - 0.5) * 9, (math.random() - 0.5) * 9, (math.random() - 0.5) * 9), low = o.low or 0, r = min(size.X, size.Y, size.Z) * 0.4, life = o.life }
	table.insert(chunks, c)
	return c
end
-- Место: мир и расстояние, вокруг d чистая дорога.
local function stage(zone, d, seed)
	Hud.init() Windows.init()
	local pets, t = team({ "frost_jerboa:normal:100" })
	State.set(state({ speed = 9000, pets = pets, team = t, best = 0, runs = 9, sleds = { sled_start = true }, sled = "sled_start", settings = SEEN }))
	RunView.begin(false, seed or 1, State.data.stats)
	roll(1)
	place(zone, d)
	wipe(d - 420, d + 620) TV.fill(d - 420, d + 620)
	for _ = 1, 60 do TV.update(d, s.t, 0) end
	bare() TV.open(d - 420, d + 620)
	s.d, s.x, s.y, s.v = d, 0, 0, 0
	D = d
	if GuardT.rig then GuardT.rig:destroy() GuardT.rig = nil end
	crew:destroy() crew = nil
	root.CFrame = CF(0, -300, 0)
	set = Instance.new("Folder") set.Name = "Play" set.Parent = Rig.root
	WS.CurrentCamera.CFrame = on(d, 0, 12)
	math.randomseed(7)
end
-- Лапа, которую ведёт сцена: one.hand(секунда) возвращает { ArmR = { to = точка в мире, w = доля, tilt = наклон, turn = разворот } }. Точка для щиколотки, ступня чуть впереди.
do
	local old = ActingT.pose
	ActingT.pose = function(a, dt, at, o, foot, rest, legs, rig, ...)
		local hinge = old(a, dt, at, o, foot, rest, legs, rig, ...)
		if a.hand then
			local list = a.hand(a.t) or {}
			for _, l in legs do
				local q = list[l.name]
				if q and (q.w or 1) > 0.001 then
					local w, p, f = q.w or 1, at:PointToObjectSpace(q.to), foot[l.name]
					if rest[l.name] then rest[l.name] = mix(rest[l.name], 1, w) end
					f[1], f[2], f[3] = mix(f[1], max(0, p.Y) / l.len, w), mix(f[2], (p.Z - l.a.Z) / l.len, w), mix(f[3], q.tilt or 0, w)
					a.aside[l.name] = mix(a.aside[l.name] or 0, p.X - l.a.X, w)
					a.twist[l.name] = mix(a.twist[l.name] or 0, q.turn or 0, w)
				end
			end
		end
		return hinge
	end
end
local ActT = mod("Act")
-- Зверь: rig, a (Acting) и step(dt), который ставит его каждый шаг. base: оси сцены этого зверя.
local function actor(id, reach, base, o)
	o = o or {}
	local rig = Rig.new(id, Rig.heightFor(id, reach), nil, "normal", id)
	local one = { rig = rig, a = ActingT.new(base), base = base, h = rig.size.Y, mood = "idle", speed = 0 }
	rig.anim.act = one.a
	one.body = ActT.new(rig.anim) -- brace, sit, no, look, bow: one.body.want
	one.a.onFoot = function(_, at, power) if one.quiet then return end puff(base * CF(at), 4, one.h * 0.09, 7) if one.foot then one.foot(base * at, power) end end
	function one.stand(at, mood, speed) one.at, one.mood, one.speed = at, mood or "idle", speed or 0 end
	function one.go(stops) one.where = ActingT.path(stops) end
	function one.move(...) return ActingT.add(one.a, ...) end
	table.insert(cast, one)
	print(id, "рост", rig.size.Y, "ширина", rig.size.X, "длина", rig.size.Z)
	return one
end
local function man()
	local d = DoubleT.cast(real)
	table.insert(men, d)
	return d
end
local OVER = 2.9
local function tiptoe(d, at, phase, o)
	local l, lk = DoubleT.step(phase, 0.42, 1.5)
	local r, rk = DoubleT.step(phase + 0.5, 0.42, 1.5)
	local sway, up = sin(phase * 2 * pi), o and o.over
	DoubleT.act(d, at * A(0, 0, sway * 0.05), { hip = { l, r }, knee = { lk, rk }, arm = if up then { OVER, OVER } else { 1.15 + 0.25 * sway, 1.15 - 0.25 * sway }, fold = if up then 0.12 else 1.1, lean = if up then 0.12 else 0.4, neck = 0.3, tip = 0.5, turn = (o and o.turn or 0) + 0.15 * sway })
end
local function aloft(d, wobble) return d.root.CFrame * CF(0, d.stand - 0.15, -0.15) * A(0, 0, wobble or 0) end
local function seat(d, party, o)
	o = o or {}
	local at = party:seatFrame() * CF(0, 1.6, 0)
	DoubleT.act(d, at, { hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = o.arm or { 1.2, 1.2 }, fold = o.fold or 0.3, lean = o.lean or 0, neck = o.neck or 0, turn = o.turn or 0, twist = o.twist, splay = o.splay })
	d.root.CFrame = at
end
-- Упряжка сама по себе: d, x, y, v задаёт сцена.
local function sledge(list, sled) crew = nil local p = PartyT.new(PartyT.parse(list), sled) crew = p return p end
local BUMP = 0
local function advance(dt, each)
	now += dt tapeClock += dt
	for k = #cues, 1, -1 do if cues[k].at <= now then local c = table.remove(cues, k) c.fn() end end
	if each then each(now, dt) end
	for _, one in cast do
		one.a.t = now
		if one.where then
			local at, mood, speed = ActingT.follow(one.a, one.rig.anim, one.where(now))
			AnimT.step(one.rig, dt, one.base * at, if one.mood ~= "idle" and mood == "idle" then one.mood else mood, speed)
		elseif one.at then
			AnimT.step(one.rig, dt, one.at, one.mood, one.speed)
		end
		if one.after then one.after(now, dt) end
	end
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		if c.life then c.life -= dt if c.life <= 0 then c.p:Destroy() table.remove(chunks, i) continue end end
		if c.still then continue end
		c.v -= V(0, 120 * dt, 0)
		local rot = c.at.Rotation * A(c.w.X * dt, c.w.Y * dt, c.w.Z * dt)
		local pos = c.at.Position + c.v * dt
		if pos.Y < c.low + c.r and c.v.Y < 0 then
			pos = V(pos.X, c.low + c.r, pos.Z)
			if c.v.Y > -14 then c.still = true end
			c.v = V(c.v.X * 0.45, -c.v.Y * 0.24, c.v.Z * 0.45) c.w *= 0.4
		end
		c.at = CF(pos) * rot c.p.CFrame = c.at
	end
	AliveT.road(D, dt)
	World.update(dt) FxRec.update(dt) Rig.flush()
end
local steps = 0
local function play(sec, each, silent)
	for _ = 1, math.floor(sec * HZ + 0.5) do
		advance(1 / HZ, each)
		if not silent then snap() end
		steps += 1
		if steps % 15 == 0 then task.wait() end
	end
end
