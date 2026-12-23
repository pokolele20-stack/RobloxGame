--!strict
-- Ступень зверя: сцена после его появления, до имени. У каждой ступени своя; в момент удара зверь получает своё свечение.
local PetData = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetData"))
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local HatchWorld = require(script.Parent.HatchWorld)
local Art = require(script.Parent.Art)

local Ascend = {}
local V3, CF, A, rnd = Vector3.new, CFrame.new, CFrame.Angles, math.random
local WHITE = Color3.new(1, 1, 1)
local TAU, pi, sin = math.pi * 2, math.pi, math.sin
local AWAY = CF(0, -400, 0)

local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function span(t: number, a: number, b: number): number
	return soft((t - a) / (b - a))
end
local c = Color3.fromHex

-- Ход сцены: реплики и всё, что живёт по её часам.
type Run = { e: any, t: number, cues: { any }, lives: { (number, number) -> () } }

local function cue(s: Run, at: number, fn: () -> ())
	table.insert(s.cues, { at = at, fn = fn })
end
local function live(s: Run, fn: (number, number) -> ())
	table.insert(s.lives, fn)
end

-- Кольцо света по полу. back: сходится к лапам вместо того, чтобы расходиться.
local function ring(s: Run, at: number, color: Color3, r: number, back: boolean?)
	local p, g = HatchWorld.plane(Vector2.new(1, 1), s.e.props)
	local pic = HatchWorld.pic(g, Art.ring, color)
	p.CFrame = s.e.stage * CF(0, 0.32, 0) * A(pi / 2, 0, 0)
	live(s, function(t: number)
		local u = math.clamp((t - at) / 0.75, 0, 1)
		local k = if back then (1 - u) ^ 1.5 else 1 - (1 - u) ^ 2
		p.Size = V3(1 + r * 2.4 * k, 1 + r * 2.4 * k, 0.05)
		pic.ImageTransparency = if u <= 0 or u >= 1 then 1 elseif back then 1 - sin(u * pi) else u * u
	end)
end

-- Искра с хвостом.
local function spark(s: Run, art: string, color: Color3, size: number, tail: number): any
	local p = s.e:orb(art, color, size)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = V3(0, size * 0.14, 0), V3(0, -size * 0.14, 0)
	a.Parent, b.Parent = p, p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1, trail.Color = a, b, ColorSequence.new(color)
	trail.Transparency, trail.WidthScale = NumberSequence.new(0.1, 1), NumberSequence.new(1, 0)
	trail.Lifetime, trail.LightEmission, trail.LightInfluence, trail.FaceCamera = tail, 1, 0, true
	trail.Enabled = false -- включается, когда искра уже на месте: иначе хвост тянется из-под земли
	trail.Parent = p
	return { p = p, trail = trail }
end
local function fly(s: Run, o: any, at: Vector3?)
	s.e:put(o.p, if at then CF(at) else AWAY)
	o.trail.Enabled = at ~= nil and o.on == true
	o.on = at ~= nil
end

-- Прямая светящаяся полоса между двумя точками.
local function line(s: Run, color: Color3, w0: number, w1: number, glow: number): any
	local o = HatchWorld.shaft(s.e, color, s.e.props)
	o.beam.Width0, o.beam.Width1, o.beam.LightEmission = w0, w1, glow
	return o
end
local function stretch(s: Run, o: any, a: Vector3, b: Vector3, clear: number)
	s.e:put(o.top, CF(a))
	s.e:put(o.foot, CF(b))
	o.beam.Transparency = NumberSequence.new(math.clamp(clear, 0, 1))
end

local function wash(s: Run, color: string, amount: number, light: number)
	local w = s.e.world
	w.wash, w.washTo, w.want = c(color), amount, light
end

-- Удар: зверь загорается своей ступенью.
local function ignite(s: Run, tier: PetData.Tier, power: number)
	local e = s.e
	e:flash(c(tier.color):Lerp(WHITE, 0.35))
	e:boom(power, "smash", 0.8)
	e:burst(V3(0, e.tall * 0.5, 0), 26 + tier.order * 8, c(tier.color), 34 + tier.order * 5, 1.2)
	e:burst(V3(0, e.tall * 0.5, 0), 12, c(tier.color2), 22, 1)
	Fx.tier(e.rig, tier.id)
	e.lit = true
end

---------------------------------------------------------------------------
-- Мифический: искры сходятся по спирали в звезду над головой, звезда падает в зверя.
---------------------------------------------------------------------------
local Scene: { [string]: (Run, PetData.Tier) -> (number, (number, number) -> (CFrame, string)) } = {}

function Scene.mythic(s, tier)
	local e = s.e
	local h, r = e.tall, math.max(e.wide, e.long) * 0.6 + 3
	local one, two = c(tier.color), c(tier.color2)
	wash(s, "8a3cff", 0.75, 0.42)
	local sparks = {}
	for i = 1, 10 do
		sparks[i] = spark(s, "star", if i % 2 == 0 then one else two, 3.6, 0.7)
	end
	local core, halo = e:orb("star", WHITE, h * 0.5), e:orb("glow", one, h * 0.7)
	for i = 0, 2 do
		ring(s, 0.2 + i * 0.55, one:Lerp(two, i / 2), r * 1.5, true)
		cue(s, 0.25 + i * 0.55, function()
			e:boom(0.4, "near", 0.8 + i * 0.15)
		end)
	end
	cue(s, 2.45, function()
		ignite(s, tier, 3)
		e:boom(3, "roar", 1)
		wash(s, "b46bff", 0.45, 1)
	end)
	for i = 0, 2 do
		ring(s, 2.45 + i * 0.16, two:Lerp(WHITE, i * 0.3), r * (2 - i * 0.3))
	end
	local top = V3(0, h * 1.18, 0)
	return 3.7, function(t: number)
		for i, o in sparks do
			local u = math.clamp((t - i * 0.06) / 1.9, 0, 1)
			local a = i / 10 * TAU + u * u * 9
			local wide = r * 1.7 * (1 - u) ^ 0.7
			fly(s, o, if t > i * 0.06 and u < 1 then V3(sin(a) * wide, 0.6 + top.Y * soft(u), math.cos(a) * wide) else nil)
		end
		local drop = span(t, 2.2, 2.45)
		local k = span(t, 0.7, 2.1) * (if t < 2.45 then 1 + 0.12 * sin(t * 22) else 0)
		local at = top:Lerp(V3(0, h * 0.5, 0), drop * drop)
		e:put(core, if k > 0 then CF(at) else AWAY)
		e:put(halo, if k > 0 then CF(at) else AWAY)
		HatchWorld.size(core, h * 0.55 * k)
		HatchWorld.size(halo, h * 0.95 * k)
		local jolt = if t > 2.45 then math.exp(-(t - 2.45) * 5) * h * 0.05 * math.abs(sin((t - 2.45) * 16)) else 0
		return CF(0, jolt, 0), if t < 2.4 then "idle" else "roar"
	end
end

---------------------------------------------------------------------------
-- Апокалиптический: небо краснеет, помост трескается, вокруг падают метеоры, зверь ревёт из огненного столба.
---------------------------------------------------------------------------
function Scene.apocalyptic(s, tier)
	local e = s.e
	local h, R = e.tall, e.R
	local one, two = c(tier.color), c(tier.color2)
	wash(s, "ff2a12", 0.9, 0.5)
	e:boom(1.4, "wild", 0.5)
	-- Трещины от лап к краю, каждая растёт по звеньям.
	local cracks = {}
	for i = 1, 9 do
		local a = i / 9 * TAU + rnd() * 0.4
		local from = V3(sin(a), 0, math.cos(a)) * R * 0.16
		for k = 1, 5 do
			a += (rnd() - 0.5) * 0.7
			local to = from + V3(sin(a), 0, math.cos(a)) * R * 0.17
			local way = to - from
			local p = e:box(V3(0.62 - k * 0.09, 0.1, way.Magnitude + 0.15), CF(), if k < 3 then two else one, true)
			table.insert(cracks, { p = p, at = CFrame.lookAt((from + to) / 2 + V3(0, 0.06, 0), to + V3(0, 0.06, 0)), on = 0.15 + k * 0.22 + i * 0.03 })
			from = to
		end
	end
	local yaw = A(0, -(e.act.hero or 0.42), 0)
	local rocks = {}
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		local land = yaw * V3(side * (R * 0.75 + rnd() * e.unit * 0.55), 0, R * 0.5 + rnd() * 26)
		local at = 0.75 + i * 0.27
		local o = spark(s, "glow", two, 5.5, 0.45)
		o.stone = e:shard(V3(2.2, 2.6, 2) * (0.7 + rnd() * 0.5), AWAY, c("2A1418"))
		o.from, o.to, o.at = land + yaw * V3(side * -9 + 14, e.unit * 1.1, 8), land, at
		rocks[i] = o
		cue(s, at, function()
			e:boom(1.6, "crash", 0.6 + rnd() * 0.2)
			e:burst(land + V3(0, 0.5, 0), 9, one, 24, 1)
		end)
	end
	local fire = {}
	for i = 1, 5 do
		fire[i] = line(s, if i % 2 == 0 then two else one, h * 0.35, h * 0.75, 1)
	end
	local ball = e:orb("glow", two, h * 2)
	cue(s, 3.15, function()
		ignite(s, tier, 5)
		e:boom(5, "roar", 0.72)
		wash(s, "ff4a22", 0.5, 0.95)
	end)
	for i = 0, 2 do
		ring(s, 3.15 + i * 0.14, one:Lerp(two, i / 2), R * (1.7 - i * 0.25))
	end
	return 4.6, function(t: number)
		for _, p in cracks do
			p.p.Transparency = if t < p.on then 1 else 0.05 + 0.25 * (0.5 + 0.5 * sin(t * 7 + p.on * 9))
			e:put(p.p, if t < p.on then AWAY else p.at)
		end
		for _, o in rocks do
			local u = (t - o.at + 0.5) / 0.5
			local at = if u > 0 and u < 1 then o.from:Lerp(o.to, u) else nil
			fly(s, o, at)
			e:put(o.stone, if at then CF(at) * A(t * 9, t * 6, 0) else AWAY)
		end
		local k = span(t, 2.85, 3.15) * (1 - span(t, 3.5, 4.3))
		for i, o in fire do
			local x = sin(t * 9 + i * 2.1) * h * 0.12 + (i - 3) * h * 0.13
			stretch(s, o, V3(x * 1.4, h * 3.4, 1), V3(x, -1, 1), 1 - k * (0.5 + 0.2 * sin(t * 23 + i)))
		end
		e:put(ball, if k > 0 then CF(0, h * 0.4, 1.5) else AWAY)
		HatchWorld.size(ball, h * 2.2 * k)
		return CF(), if t < 3.05 then "idle" else "roar"
	end
end

---------------------------------------------------------------------------
-- Целестиал: за спиной по звёздам проступают крылья, взмах поднимает зверя в столб света, он опускается в золотом сиянии.
---------------------------------------------------------------------------
-- Крыло в ростах зверя: x от спины вбок, y вверх. Линия идёт по порядку, у последней пары числа с какой точкой ещё соединить.
local WING = { { 0.1, 0.6 }, { 0.36, 0.98 }, { 0.74, 1.26 }, { 1.2, 1.36 }, { 1.02, 1 }, { 1.22, 0.8 }, { 0.9, 0.68 }, { 1, 0.44 }, { 0.62, 0.44 }, { 0.5, 0.2 }, { 0.1, 0.42 } }
local BONES = { { 2, 5 }, { 2, 7 }, { 1, 9 } }

function Scene.celestial(s, tier)
	local e = s.e
	local h = e.tall
	local blue, gold = c(tier.color), c(tier.color2)
	wash(s, "3f6dff", 0.7, 0.4)
	local w0 = math.max(e.size * 0.95, e.wide * 0.55) -- размах крыла: по телу, рога не в счёт
	local back = e.long * 0.22
	local yaw = A(0, -(e.act.hero or 0.42), 0)
	local stars, lines = {}, {}
	for side = -1, 1, 2 do
		for i = 1, #WING do
			table.insert(stars, { side = side, i = i, orb = e:orb("star", if i % 3 == 0 then gold else WHITE, w0 * 0.2), on = 0.15 + i * 0.11 })
			table.insert(lines, { side = side, a = i, b = i % #WING + 1, o = line(s, blue, w0 * 0.06, w0 * 0.06, 1), on = 0.25 + i * 0.11 })
		end
		-- Перья: широкие мягкие полосы от плеча к кончикам, вместе они и дают крыло.
		for _, tip in { 3, 4, 5, 6, 7, 8, 9, 10 } do
			table.insert(lines, { side = side, a = 1, b = tip, o = line(s, if tip % 2 == 0 then blue else gold, w0 * 0.1, w0 * 0.34, 0.9), on = 1.35 + tip * 0.03, feather = true })
		end
		for _, b in BONES do
			table.insert(lines, { side = side, a = b[1], b = b[2], o = line(s, blue, w0 * 0.05, w0 * 0.05, 1), on = 1.5 })
		end
	end
	for i = 1, #WING do
		cue(s, 0.15 + i * 0.11, function()
			e:boom(0.05, "coin", 0.7 + i * 0.07)
		end)
	end
	local pillar, inner = line(s, gold, h * 1.7, h * 2.2, 0.7), line(s, WHITE, h * 0.5, h * 0.8, 0.8)
	cue(s, 1.75, function()
		e:boom(1.4, "nitro", 0.8)
		wash(s, "8fb0ff", 0.5, 0.75)
	end)
	cue(s, 2.45, function()
		e:boom(1, "jump", 0.7)
	end)
	cue(s, 3.4, function()
		ignite(s, tier, 3)
		e:boom(3, "win", 1)
		wash(s, "ffe9b0", 0.3, 0.92)
		-- Перья света опускаются вокруг.
		local rain = HatchWorld.drift(e, { tex = "petal", colors = { "ffffff", "fff0a8", "a8e0ff" }, size = h * 0.09, rate = 16, life = 5, speed = 2, up = -2.2, glow = 0.8, spin = 90 }, CF(0, h * 1.3, 0), V3(e.wide * 1.8 + 10, h * 0.4, e.long + 6), e.props)
		rain:Emit(26)
	end)
	for i = 0, 2 do
		ring(s, 3.4 + i * 0.16, gold:Lerp(blue, i / 2), e.R * (1.6 - i * 0.2))
	end
	return 4.9, function(t: number)
		-- Два взмаха, потом крылья складываются в зверя.
		local flap = if t > 1.7 then 0.45 * sin((t - 1.7) * 7.4) * (1 - span(t, 2.9, 3.4)) else 0
		local shut = span(t, 3.05, 3.4)
		local up = h * 0.34 * (span(t, 1.8, 2.7) - span(t, 3, 3.42)) + 0.02 * h * sin(t * 3) * span(t, 1.8, 2.4) * (1 - span(t, 3, 3.3))
		local function spot(side: number, i: number): Vector3
			local w = WING[i]
			local x, y = w[1] * (1 - shut), (w[2] - 0.5) * (1 - shut)
			local tilt = flap * w[1]
			return yaw * V3(side * x * w0 * (1 - math.abs(flap) * 0.25), e.size * 0.6 + (y + tilt * 0.6) * w0 + up, back + math.abs(tilt) * w0 * 0.3)
		end
		for _, q in stars do
			local grow = span(t, q.on, q.on + 0.25) * (if shut >= 1 then 0 else 1)
			e:put(q.orb, if grow > 0 then CF(spot(q.side, q.i)) else AWAY)
			HatchWorld.size(q.orb, w0 * 0.2 * grow * (1 + 0.8 * (1 - span(t, q.on, q.on + 0.5)) + 0.15 * sin(t * 6 + q.i)))
		end
		for _, q in lines do
			local grow = span(t, q.on, q.on + 0.3)
			local a, b = spot(q.side, q.a), spot(q.side, q.b)
			stretch(s, q.o, a, a:Lerp(b, math.max(grow, 0.01)), if grow <= 0 or shut >= 1 then 1 elseif q.feather then 0.5 else 0.15)
		end
		local beam = span(t, 1.6, 2.2) * (1 - span(t, 3.7, 4.7))
		stretch(s, pillar, V3(0, h * 4, back + 3), V3(0, -1, back + 3), 1 - beam * 0.5)
		stretch(s, inner, V3(0, h * 4, back + 2), V3(0, -1, back + 2), 1 - beam * 0.4)
		return CF(0, math.max(0, up), 0), if t < 1.8 then "idle" elseif t < 3.42 then "air" else "roar"
	end
end

---------------------------------------------------------------------------
-- Вечный: свет гаснет, семь цветных лучей по одному бьют в зверя, и мир вспыхивает всеми цветами.
---------------------------------------------------------------------------
function Scene.eternal(s, tier)
	local e = s.e
	local h, R = e.tall, e.R
	wash(s, "20203a", 0.85, 0.1)
	local yaw = A(0, -(e.act.hero or 0.42), 0)
	local heart = V3(0, h * 0.5, 0)
	local rays = {}
	for i = 1, 7 do
		local hue = Color3.fromHSV((i - 1) / 7.6, 0.75, 1)
		local a = (i - 4) / 3.4
		local at = 0.55 + i * 0.27
		local o = line(s, hue, h * 0.55, h * 0.3, 1)
		o.from, o.at = yaw * V3(sin(a) * h * 3.4, h * (0.5 + math.cos(a) * 3), h * 0.8), at
		o.hue = hue
		rays[i] = o
		cue(s, at, function()
			e:boom(0.5 + i * 0.18, "coin", 0.55 + i * 0.1)
			e:burst(heart, 7, hue, 20, 0.8)
			e.world.want = 0.1 + i * 0.045
		end)
		ring(s, at, hue, R * 0.9)
	end
	local ball = e:orb("glow", WHITE, 1)
	local star = e:orb("star", WHITE, 1)
	local out = {}
	for i = 1, 14 do
		out[i] = spark(s, "star", Color3.fromHSV(i / 14, 0.65, 1), 4.2, 0.9)
		out[i].dir = A(0, i / 14 * TAU, 0) * V3(0, 0.25 + (i % 3) * 0.35, 1).Unit
	end
	cue(s, 2.9, function()
		e:boom(2.2, "zone", 1.2)
	end)
	cue(s, 3.6, function()
		ignite(s, tier, 6)
		e:boom(6, "roar", 0.8)
		e:boom(0, "win", 1)
		wash(s, "ffffff", 0.35, 0.9)
		e.world.prism = true
	end)
	for i = 0, 5 do
		ring(s, 3.6 + i * 0.12, Color3.fromHSV(i / 6, 0.6, 1), R * (2.2 - i * 0.22))
	end
	return 5.4, function(t: number)
		local gather = span(t, 2.7, 3.55)
		for i, o in rays do
			local on = span(t, o.at - 0.12, o.at) * (1 - span(t, 3.6, 3.75))
			local from = A(0, gather * 2.4 + t * 0.15, 0) * o.from
			stretch(s, o, from, heart, 1 - on * (0.72 + 0.12 * sin(t * 12 + i)))
		end
		local up = h * 0.22 * (span(t, 1.2, 2.8) - span(t, 3.6, 3.95))
		local k = span(t, 0.8, 3.5) * (if t < 3.62 then 1 else 0)
		e:put(ball, if k > 0 then CF(heart + V3(0, up, 0)) else AWAY)
		e:put(star, if k > 0 then CF(heart + V3(0, up, 0)) else AWAY)
		HatchWorld.size(ball, h * (0.5 + 1.6 * gather) * k)
		HatchWorld.size(star, h * (0.6 + 1.8 * gather) * k * (1 + 0.1 * sin(t * 25)))
		for _, o in out do
			local u = (t - 3.6) / 1.1
			fly(s, o, if u > 0 and u < 1 then heart + o.dir * (2 + e.unit * 0.75 * (1 - (1 - u) ^ 2)) - V3(0, u * u * h * 0.3, 0) else nil)
		end
		return CF(0, up, 0), if t < 1.2 then "idle" elseif t < 3.9 then "air" else "roar"
	end
end

-- Ставит сцену ступени. step(dt) -> смещение зверя, его дело, кончилась ли сцена.
function Ascend.begin(e: any, id: string): any
	local s: Run = { e = e, t = 0, cues = {}, lives = {} }
	local time, play = Scene[id](s, PetData.TIER[id])
	local near = if id == "mythic" or id == "apocalyptic" then 0.13 else 0.02 -- кто взлетает, тому нужен воздух над головой
	local a: any = { time = time, zoom = 1, swing = 0, id = id }
	function a.step(dt: number): (CFrame, string, boolean)
		s.t += dt
		local t = s.t
		for i = #s.cues, 1, -1 do
			if s.cues[i].at <= t then
				table.remove(s.cues, i).fn()
			end
		end
		for _, fn in s.lives do
			fn(t, dt)
		end
		-- Камера подбирается ближе, от удара отходит и возвращается на место.
		local hit = time - 1.3
		a.zoom = 1 - near * span(t, 0, hit) + (near + 0.14) * span(t, hit, hit + 0.2) - 0.14 * span(t, hit + 0.3, time)
		a.swing = 0.34 * sin(pi * math.clamp(t / time, 0, 1)) ^ 2
		local at, mood = play(t, dt)
		return at, mood, t >= time
	end
	-- Пропустили: только свечение и цвет неба. Удар мог уже случиться: второй раз свечение не вешается.
	function a.skip()
		local w = e.world
		if not e.lit then
			Fx.tier(e.rig, id)
			w.wash, w.prism = c(PetData.TIER[id].color), id == "eternal"
		end
		w.washTo, w.want = 0.4, 1
	end
	return a
end

return Ascend
