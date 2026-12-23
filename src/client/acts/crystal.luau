--!strict
-- Появления: Кристаллы и пустыня. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Fx, Art, Sound = require(script.Parent.Parent.Fx), require(script.Parent.Parent.Art), require(script.Parent.Parent.Sound)
local V3, A, CF, rnd, sin, cos, pi, WHITE = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, Color3.new(1, 1, 1)
local c, ramp, soft, pop, hump, polar = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.hump, Kit.polar
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}
local HIDE = CF(0, -500, 0)

-- Углы костей по ключам { секунда, { кость = Vector3 } }: клешни, хохолок, парус. Чего в ключе нет, то ноль.
local function bones(e: any, keys: { { any } })
	local names: { [string]: boolean } = {}
	for _, k in keys do
		for name in k[2] do
			names[name] = true
		end
	end
	local raw: { [string]: Vector3 } = {}
	e.body.raw = raw
	e:live(function(t: number)
		local i = 1
		while i < #keys and keys[i + 1][1] <= t do
			i += 1
		end
		local a, b = keys[i], keys[math.min(#keys, i + 1)]
		local u = if a == b then 0 else soft(t, a[1], b[1])
		for name in names do
			local from: Vector3, to: Vector3 = a[2][name] or Vector3.zero, b[2][name] or Vector3.zero
			raw[name] = from:Lerp(to, u)
		end
	end)
	return raw
end
-- Кость в координатах помоста.
local function node(e: any, name: string): CFrame
	return e.stage:Inverse() * e.rig:node(name)
end
-- Пузыри и искры одним залпом: водяной след, крошка.
local function fizz(e: any, at: Vector3, n: number, art: string, color: Color3, size: number, speed: number, gravity: number?)
	Fx.burst(e.stage * CF(at), n, { color = color, color2 = WHITE, size = size, life = 0.8, speed = speed, gravity = gravity or -4, drag = 2.5, tex = (Art :: any)[art], glow = 0.7 })
end

-- Из чаши торчит одна друза, будто яйцо в яйце. Повернулась, а под ней глаз. Испугался, пшикнул и уплыл раковиной вперёд, потом любопытство вернуло.
E.crystal_nautilus = { time = 3, bowl = true, hero = { turn = 0.45, high = 0.34, look = 0.42, see = 1.42 }, shots = {
	{ t = 0, turn = 0.2, high = 0.5, look = 0.4, see = 1.0, on = 0 },
	{ t = 1.15, turn = 0.02, high = 0.42, look = 0.44, see = 0.8, on = 0 },
	{ t = 1.7, turn = 0.2, high = 0.3, look = 0.42, see = 1.75, on = 0.75 },
	{ t = 2.4, turn = 0.4, high = 0.3, look = 0.4, see = 1.6 },
}, play = function(e: any): Move
	local h = e.tall
	local play = e:path({
		{ 0, 0, 0.2, y = -2.2, yaw = 2.9 },
		{ 0.34, 0, 0.2, y = 1.3, yaw = 2.9 },
		{ 0.62, 0, 0.2, y = 1.1, yaw = 2.75 },
		{ 1, 0, 0.2, y = 1.9, yaw = 0.1 },
		{ 1.3, 0, 0, y = 1.6, yaw = 0 },
		{ 1.72, -h * 0.72, h * 0.75, y = h * 0.62, how = "fly", yaw = -0.75 },
		{ 2.05, -h * 0.66, h * 0.62, y = h * 0.5, how = "fly", yaw = 0.2 },
		{ 2.62, h * 0.1, -h * 0.05, y = h * 0.16, how = "fly", yaw = 0.75 },
		{ 3.1, 0, 0, y = h * 0.04, how = "fly", yaw = 0.42 },
	}, 1.32, 1.66, { 0.1, 0.8, e.cub * 1.15 })
	e:pose({
		{ 0, { reach = -0.8, pitch = -0.2 } },
		{ 0.62, { reach = -0.8, roll = 0.12 } },
		{ 0.75, { reach = -0.6, roll = -0.12 } },
		{ 1.0, { reach = 0.7, pitch = 0.05 } },
		{ 1.22, { reach = 0.9, pitch = 0.1, lift = 0.03 } },
		{ 1.33, { reach = -1.4, pitch = 0.25, lift = -0.06 } },
		{ 1.5, { reach = -1.6, pitch = -0.75 } },
		{ 1.85, { reach = 0.5, pitch = -0.25 } },
		{ 2.1, { reach = -1.2, pitch = 0.1, roll = 0.1 } },
		{ 2.3, { reach = -1.3, pitch = 0.3, roll = -0.25 } },
		{ 2.62, { reach = 1.3, pitch = -0.22, roll = 0.1 } },
		{ 3.0, { reach = 0.3 } },
		{ 3.4, {} },
	})
	e:act_("tilt", 1.02, 0.3, 0.7, 1)
	e:act_("tilt", 2.75, 1.1, 0.9, -1)
	e:cue(0.62, function()
		e:boom(0, "tame", 1.7)
	end)
	e:cue(1.34, function()
		e:shatter()
		e:boom(0.8, "jump", 0.8)
		e:gust(V3(0, 0, 0), 0.3)
		fizz(e, V3(0, 3.5, -1), 14, "bubble", c("BFF4FF"), 1.7, 26)
	end)
	-- Два толчка воды: пузыри остаются там, откуда он ушёл.
	for i, at in { 1.5, 2.12, 2.24 } do
		e:cue(at, function()
			fizz(e, node(e, "TentCL").Position, 7, "bubble", c("BFF4FF"), 1.5 - i * 0.2, 11)
			if i > 1 then
				e:boom(0, "jump", 1.35)
			end
		end)
	end
	e:cue(2.62, function()
		e:gust(V3(0, 0, 0), 0.25)
		e:puff_(V3(0, 0, -1), 6, 2, 12)
	end)
	return play
end }

-- Боксёр. Из чаши поднялись глаза на стеблях, осмотрелись. Кулак выбил скорлупу, три шага боком к кристаллу, раз-два, и веер хвоста во всю ширь.
E.prism_mantis = { time = 3.5, bowl = true, hero = { turn = 0.36, high = 0.24, look = 0.38, see = 1.38 }, shots = {
	{ t = 0, turn = 0.25, high = 0.32, look = 0.27, see = 0.72, on = 0 },
	{ t = 0.75, turn = 0.05, high = 0.26, look = 0.29, see = 0.62, on = 0 },
	{ t = 1.1, turn = -0.1, high = 0.14, look = 0.34, see = 1.3, on = 0.8 },
	{ t = 1.75, turn = -0.3, high = 0.1, look = 0.3, see = 1.12, side = 0.16 },
	{ t = 2.2, turn = -0.2, high = 0.1, look = 0.32, see = 1.02, side = 0.12 },
	{ t = 2.75, turn = 0.2, high = 0.14, look = 0.36, see = 1.25 },
}, play = function(e: any): Move
	local h = e.tall
	local rock = V3(-h * 0.68, 0, h * 0.05)
	local play = e:path({
		{ 0, 0, 0.3, y = -2.6, yaw = 0.3 },
		{ 0.3, 0, 0.3, y = -0.5, yaw = 0.25 },
		{ 0.74, 0, 0.3, y = -0.1, yaw = -0.1 },
		{ 1.06, h * 0.12, -h * 0.02, how = "leap", high = h * 0.12, yaw = 0.35, sink = 0.14, set = 0.2 },
		{ 1.3, h * 0.12, 0, yaw = 0.9 },
		{ 1.62, -h * 0.13, h * 0.04, how = "run", yaw = 1.35 },
		{ 2.3, -h * 0.13, h * 0.04, yaw = 1.35 },
		{ 2.85, 0, -h * 0.02, yaw = 0.25 },
		{ 4, 0, 0, yaw = 0.25 },
	}, 0.76, 1.04, { 0.1, 0.5, e.cub * 1.2 })
	e:act_("look", 0.32, 0.22, 1, 1)
	e:act_("look", 0.52, 0.24, 1, -1)
	-- Кулаки: замах и удар за два кадра. Третий удар двойной, в сторону зрителя уже победный подъём.
	local back, hit = V3(-0.75, 0, 0), V3(1.35, 0, 0)
	bones(e, {
		{ 0.62, {} }, { 0.74, { ClawR1 = back, ClawR2 = V3(-0.5, 0, 0) } }, { 0.79, { ClawR1 = hit, ClawR2 = V3(0.5, 0, 0) } }, { 1.05, {} },
		{ 1.62, { ClawL1 = V3(-0.3, 0, 0), ClawR1 = V3(-0.3, 0, 0) } }, { 1.84, { ClawL1 = back, ClawR1 = V3(-0.4, 0, 0), ClawL2 = V3(-0.5, 0, 0) } },
		{ 1.9, { ClawL1 = hit, ClawL2 = V3(0.6, 0, 0), ClawR1 = back, ClawR2 = V3(-0.5, 0, 0) } }, { 2.02, { ClawL1 = V3(0.2, 0, 0), ClawR1 = back, ClawR2 = V3(-0.6, 0, 0) } },
		{ 2.08, { ClawR1 = hit * 1.1, ClawR2 = V3(0.6, 0, 0) } }, { 2.32, { ClawR1 = hit * 1.05, ClawR2 = V3(0.6, 0, 0) } }, { 2.7, {} },
		{ 3.0, { ClawL1 = V3(1.1, 0.3, 0), ClawR1 = V3(1.1, -0.3, 0), ClawL2 = V3(0.8, 0, 0), ClawR2 = V3(0.8, 0, 0) } },
		{ 3.7, { ClawL1 = V3(0.9, 0.3, 0), ClawR1 = V3(0.9, -0.3, 0), ClawL2 = V3(0.7, 0, 0), ClawR2 = V3(0.7, 0, 0) } }, { 4.6, {} },
	})
	e:pose({
		{ 0, {} }, { 0.66, { slide = 0.05, pitch = -0.05 } }, { 0.8, { slide = -0.05, pitch = 0.05 } }, { 1.1, {} },
		{ 1.62, { slide = 0.02 } }, { 1.84, { slide = 0.1, pitch = 0.06, tail = 0.3 } }, { 1.92, { slide = -0.1, pitch = -0.04, chestY = -0.12 } },
		{ 2.02, { slide = 0.04, chestY = 0.1, pitch = 0.05 } }, { 2.1, { slide = -0.14, chestY = 0.16, pitch = -0.06, tail = 0.4 } }, { 2.34, { slide = -0.13, pitch = -0.05, tail = 0.35 } },
		{ 2.75, { tail = -0.1, lift = -0.03 } }, { 3.05, { tail = 0.55, spread = 1, pitch = 0.12, lift = 0.03, neck = 0.1 } }, { 3.8, { tail = 0.4, spread = 1, pitch = 0.08 } }, { 4.8, {} },
	})
	-- Кристалл выбило из-под снега взрывом скорлупы.
	local gem = e:prop("crystal_c", h * 0.44, HIDE)
	local broke = false
	e:cue(0.79, function()
		e:shatter()
		e:boom(1, "smash", 1.35)
		fizz(e, V3(-0.6, 3, -3), 12, "star", c("FFC8F4"), 2.4, 22, 0)
	end)
	e:cue(1.06, function()
		e:slam(V3(h * 0.12, 0, 0), 0.4)
	end)
	e:cue(1.9, function()
		e:boom(0.8, "crack", 0.8)
		fizz(e, V3(rock.X + h * 0.16, h * 0.18, rock.Z), 8, "star", c("BFF4FF"), 2.2, 18, 0)
		e:spray(V3(rock.X, h * 0.2, rock.Z), V3(-6, 6, -4), 4, 0.8)
	end)
	e:cue(2.08, function()
		broke = true
		e:put(gem, HIDE)
		e:boom(1.7, "smash", 0.95)
		Sound.play("crash", 1.2)
		e:gust(rock, 0.6)
		local tint = { c("7FE6FF"), c("FF8FE0"), c("A58BFF"), c("38DDE6") }
		for i = 1, 26 do
			local up = V3(0, h * (0.05 + 0.3 * rnd()), 0)
			local s = h * (0.03 + 0.05 * rnd())
			e:toss(e:shard(V3(s, s * 2, s), CF(rock + up + polar(i * 2.4, h * 0.08)) * A(rnd() * 6, rnd() * 6, 0), tint[i % 4 + 1], i % 3 == 0), V3(-8 - rnd() * 26, 8 + rnd() * 22, rnd() * 34 - 22))
		end
		-- Хлопок воды после удара: круглый пузырь, который тут же схлопнулся.
		fizz(e, rock + V3(h * 0.1, h * 0.2, 0), 16, "bubble", c("DFFBFF"), 2.6, 24, 0)
		e:puff_(rock, 10, h * 0.16, 20)
	end)
	e:cue(3.02, function()
		e:boom(0.3, "tame", 1.2)
		e:gust(V3(0, 0, h * 0.3), 0.3)
		fizz(e, V3(0, h * 0.7, h * 0.25), 10, "star", c("9DFFE6"), 2, 14, 0)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		if not broke then
			local jolt = if t > 1.9 then math.exp(-(t - 1.9) * 9) else 0
			e:put(gem, CF(rock + V3(-jolt * 1.2, -h * 0.5 * (1 - pop(t, 0.02, 0.3)), 0)) * A(0, 0.6, jolt * 0.2 * cos((t - 1.9) * 40)))
		end
		-- Боком ноги перебирают от пройденного пути, как и вперёд.
		local v = e.body.vel
		e.body.crawl += math.abs(v.X) * dt / (h * 0.3)
		return at, mood, speed
	end
end }

-- Парус первым: над чашей раскрывается витраж. Чаша лопнула под тяжестью, зверь идёт боком через тьму, огни бегут по парусу, и крик зажигает небо.
E.crystal_dimetrodon = { time = 4, bowl = true, hero = { turn = -0.42, high = 0.16, look = 0.36, see = 1.38 }, shots = {
	{ t = 0, turn = 0.12, high = 0.22, look = 0.24, see = 0.62, on = 0 },
	{ t = 0.95, turn = -0.05, high = 0.14, look = 0.25, see = 0.58, on = 0 },
	{ t = 1.35, turn = -0.05, high = 0.09, look = 0.34, see = 1.2, on = 0.6 },
	{ t = 2.35, turn = 0.1, high = 0.07, look = 0.4, see = 1.02 },
	{ t = 2.75, turn = -0.3, high = 0.16, look = 0.0, see = 0.62, node = "Head", fov = 34, cut = true },
	{ t = 3.35, turn = -0.42, high = 0.12, look = 0.04, see = 0.56, node = "Head", fov = 34 },
	{ t = 3.62, turn = -0.42, high = 0.12, look = 0.36, see = 1.22 },
}, play = function(e: any): Move
	local h = e.tall
	local violet, mint = c("C79BFF"), c("8FF0FF")
	e.world.want = 0.42
	local far = h * 0.3
	local play = e:path({
		{ 0, 0, 0.2, y = -3.4, yaw = -1.3 },
		{ 0.5, 0, 0.2, y = 0.1, yaw = -1.3 },
		{ 1, 0, 0.2, y = 0.4, yaw = -1.3 },
		{ 1.24, 0, 0, how = "leap", high = h * 0.05, yaw = -1.3, sink = 0.12, set = 0.5 },
		{ 1.5, 0, 0, yaw = -1.3 },
		{ 2.6, far, -h * 0.04, yaw = -1.2 },
		{ 3.2, far + h * 0.04, -h * 0.08, yaw = -0.75 },
		{ 5, far + h * 0.04, -h * 0.08, yaw = -0.72 },
	}, 1.02, 1.3, { 0.05, 0.9, e.cub * 1.4 })
	-- Парус лежит назад и встаёт лучами: передний, средний, задний.
	local fold = { SailA = V3(-1.1, 0, 0), SailB = V3(-0.9, 0, 0), SailC = V3(-0.7, 0, 0) }
	local raw = bones(e, {
		{ 0, fold }, { 0.3, { SailA = V3(-0.8, 0, 0), SailB = V3(-0.8, 0, 0), SailC = V3(-0.7, 0, 0) } },
		{ 0.62, { SailA = V3(0.12, 0, 0), SailB = V3(-0.3, 0, 0), SailC = V3(-0.5, 0, 0) } }, { 0.85, { SailB = V3(0.1, 0, 0), SailC = V3(0.05, 0, 0) } }, { 1.02, {} }, { 1.26, fold }, { 1.75, {} },
	})
	e:act_("land", 1.24, 0.9, 1.1)
	e:act_("whip", 1.55, 0.9, 1, 1)
	e:act_("look", 1.7, 0.8, 0.5, -1)
	e:pose({
		{ 0, { neck = -0.2 } }, { 1.5, {} }, { 1.9, { neck = -0.18, head = 0.1, jaw = -0.2 } }, { 2.5, { neck = -0.14, head = 0.06, jaw = -0.12 } },
		{ 2.9, { neck = -0.2, look = -0.25, head = 0.12, jaw = -0.25, tail = 0.2 } }, { 3.2, { look = -0.3 } }, { 4.6, { look = -0.3 } }, { 5.2, { look = -0.15 } },
	})
	local cry = e:act_("roar", 3.1, 1.5, 1, 1)
	e:cue(0.6, function()
		e:boom(0.2, "tame", 0.8)
	end)
	e:cue(1.03, function()
		e:shatter()
		e:boom(1.4, "smash", 0.75)
	end)
	e:cue(1.24, function()
		e:slam(V3(0, 0, 0), 1.2)
	end)
	e:cue(1.55 + 0.9 * 0.45, function()
		-- Хвост сгрёб остатки скорлупы с помоста.
		local tail = node(e, "Tail3").Position
		e:spray(V3(tail.X, 0, tail.Z), V3(4, 4, -14), 7, 1)
		e:puff_(tail, 6, h * 0.12, 16)
		e:boom(0.5, "near", 0.7)
	end)
	e:cue(cry, function()
		e:boom(1.7, "roar", 0.8)
		e:gust(V3(far, 0, -4), 0.7)
		e.world.want = 1
		e:flash(c("E6D8FF"))
		local mouth = node(e, "Jaw").Position
		fizz(e, mouth, 14, "shard", mint, 1.8, 30, 6)
	end)
	-- Огни на концах лучей: загораются от загривка к хвосту, на крике все разом.
	local tips = { { "SailA", 4.6, 0.1 }, { "SailA", 5.6, 1.1 }, { "SailB", 6.3, -0.4 }, { "SailB", 6.3, 0.7 }, { "SailC", 5.4, -0.1 }, { "SailC", 4.2, 1 } }
	local lamps = {}
	for i in tips do
		lamps[i] = e:orb("glow", if i % 2 == 0 then mint else violet, 1)
	end
	local glow = e:glow(V3(0, h * 0.6, 0), violet, h * 1.1, 0)
	for i = 1, 6 do
		e:cue(1.8 + i * 0.12, function()
			Sound.play("coin", 0.7 + i * 0.1, 0.35)
		end)
	end
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local k = e.rig.scale
		for i, tip in tips do
			local one = hump(t, 1.74 + i * 0.12, 1.86 + i * 0.12, 2 + i * 0.12, 2.5 + i * 0.12)
			local all = hump(t, cry - 0.08, cry + 0.1, cry + 0.7, cry + 1.5)
			e:put(lamps[i], if one + all > 0.02 then node(e, tip[1] :: string) * CF(0, (tip[2] :: number) * k, (tip[3] :: number) * k) else HIDE)
			e:puff(lamps[i], h * (0.03 + 0.2 * one + 0.26 * all))
		end
		glow.Parent.CFrame = e.rig:node("SailB") * CF(0, 3 * k, 0)
		glow.Brightness = 1.6 * hump(t, 1.8, 2.2, 2.6, 3) + 2.4 * hump(t, cry - 0.1, cry + 0.1, cry + 0.8, cry + 1.7)
		-- На крике парус дрожит, как лист стекла.
		if t > cry then
			local shiver = 0.05 * hump(t, cry, cry + 0.1, cry + 0.8, cry + 1.1) * sin(t * 75)
			raw.SailA, raw.SailB, raw.SailC = V3(0.1 + shiver, 0, shiver), V3(shiver, 0, -shiver), V3(-0.1 - shiver, 0, shiver)
		end
		return at, mood, speed
	end
end }

---------------------------------------------------------------------------
-- Дракон летит по кривой, и всё тело идёт за головой след в след.
---------------------------------------------------------------------------
type Curve = { len: number, at: (number) -> Vector3 }
local function curve(points: { Vector3 }): Curve
	local way: { { any } } = { { 0, points[1] } }
	local len, last = 0, points[1]
	for i = 1, #points - 1 do
		local a, b, p, q = points[math.max(1, i - 1)], points[i], points[i + 1], points[math.min(#points, i + 2)]
		for k = 1, 18 do
			local u = k / 18
			local at = 0.5 * (2 * b + (p - a) * u + (2 * a - 5 * b + 4 * p - q) * u * u + (3 * b - a - 3 * p + q) * u * u * u)
			len += (at - last).Magnitude
			last = at
			table.insert(way, { len, at })
		end
	end
	return { len = len, at = function(s: number): Vector3
		if s <= 0 then
			return points[1] + (points[2] - points[1]).Unit * s
		end
		local lo, hi = 1, #way
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if way[mid][1] <= s then
				lo = mid
			else
				hi = mid
			end
		end
		local a, b = way[lo], way[hi]
		return a[2]:Lerp(b[2], math.clamp((s - a[1]) / math.max(1e-4, b[1] - a[1]), 0, 1))
	end }
end
local function turnTo(from: Vector3, to: Vector3): CFrame
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1)))
end

-- Столб света, из него бесконечное тело. Круг над миром, бросок над самым помостом в лицо зрителю, свернулся кольцом, и на рёв из земли встали кристаллы.
E.crystal_dragon = { time = 5.2, hero = { turn = 0.42, high = 0.14, look = 0.42, see = 1.42 }, shots = {
	{ t = 0, turn = 0.12, high = 0.07, look = 0.62, see = 2.1, on = 0 },
	{ t = 1.1, turn = 0.05, high = 0.06, look = 0.95, see = 2.9, on = 0 },
	{ t = 2.1, turn = -0.05, high = 0.08, look = 0.8, see = 2.6, on = 0.1 },
	{ t = 2.45, turn = -0.2, high = 0.12, look = 0.0, see = 0.95, node = "Head", fov = 46, cut = true },
	{ t = 3.1, turn = 0.1, high = 0.14, look = 0.0, see = 0.85, node = "Head", fov = 46 },
	{ t = 3.75, turn = 0.35, high = 0.08, look = 0.42, see = 1.5 },
	{ t = 4.3, turn = 0.38, high = 0.09, look = 0.44, see = 1.24 },
}, play = function(e: any): Move
	local h = e.tall
	local pale, violet = c("E6D8FF"), c("B79BFF")
	e.world.want, e.world.light = 0.32, 0.32
	local rig = e.rig
	local nodes = rig.nodes
	local full = 1 / e.scaled -- во сколько раз вырастет с этой минуты
	local home = nodes[rig.index.Body].home * full
	local chain: { any } = {}
	local len = 0
	for i = 1, 9 do
		local p = nodes[rig.index["Spine" .. i]].home * full
		local n = rig.index["Spine" .. i + 1]
		local d = if n then nodes[n].home * full - p else (chain[8] :: any).d * 0.8
		chain[i] = { name = "Spine" .. i, d = d, from = len }
		len += d.Magnitude
	end
	local rest = V3(0, home.Y + h * 0.03, home.Z)
	local way = curve({
		V3(0, -h * 0.4, 0), V3(0, h * 0.3, 0), V3(h * 0.12, h * 1.0, h * 0.12), V3(h * 0.85, h * 1.5, h * 0.7), V3(h * 0.35, h * 1.32, h * 1.75), V3(-h * 0.9, h * 1.05, h * 1.35),
		V3(-h * 1.15, h * 0.62, h * 0.15), V3(-h * 0.55, h * 0.4, -h * 0.65), V3(h * 0.3, h * 0.42, -h * 0.62), V3(h * 0.68, h * 0.62, h * 0.05), V3(h * 0.3, h * 0.72, h * 0.5), rest + V3(0, h * 0.12, h * 0.22), rest,
	})
	-- Разгон из скорлупы, ровный полёт, торможение у места.
	local stop = 3.75
	local function gone(t: number): number
		local u = ramp(t, 0, stop)
		return way.len * (0.62 * u + 0.38 * u * u * (3 - 2 * u)) - h * 0.1
	end
	local raw: { [string]: Vector3 } = {}
	e.body.raw = raw
	e.body.keys = { { 0, { B = { 0.3, 0.4, -0.7 } } } }
	local cry = e:act_("roar", 3.95, 1.7, 1.1, -1)
	local pillar = e:orb("glow", pale, 1)
	local lamp = e:glow(V3(0, 4, 0), violet, h * 1.3, 0)
	e:cue(0, function()
		e:flash(pale)
		e:boom(1.4, "nitro", 0.8)
	end)
	e:cue(0.7, function()
		e:gust(V3(0, 0, 0), 0.45)
	end)
	e:cue(2.55, function()
		e:boom(1, "near", 0.5)
		Sound.play("boost", 0.7)
		e:gust(V3(-h * 0.5, 0, -h * 0.4), 0.8)
	end)
	for i = 0, 3 do
		e:cue(2.5 + i * 0.12, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 5, h * 0.13, 16)
		end)
	end
	e:cue(3.7, function()
		e:puff_(V3(0, 0, 0), 10, h * 0.14, 24)
		e:gust(V3(0, 0, 0), 0.4)
	end)
	-- Кристаллы ждут крика: растут из земли от ближних к дальним.
	local gems = {}
	for i, g in { { -0.95, 0.75, 0.62, "crystal_a" }, { 1.0, 0.7, 0.55, "crystal_b" }, { -1.5, 0.2, 0.36, "crystal_c" }, { 1.5, 0.15, 0.4, "crystal_c" } } do
		local tall = h * (g[3] :: number)
		gems[i] = { e:prop(g[4] :: string, tall, HIDE), V3(h * (g[1] :: number), 0, h * (g[2] :: number)), tall, cry + 0.08 + i * 0.09 }
		e:cue(gems[i][4], function()
			e:boom(0.9, "crack", 0.55 + i * 0.1)
			e:puff_(gems[i][2], 5, tall * 0.25, 14)
			e:spray(gems[i][2], V3(0, 16, -5), 4, 1)
		end)
	end
	e:cue(cry, function()
		e:boom(1.8, "roar", 0.72)
		Sound.play("zone", 1.1)
		e:gust(V3(0, 0, -3), 0.8)
		e:flash(pale)
		e.world.want = 1
	end)
	local was = nil :: Vector3?
	return function(t: number, dt: number): ...any
		e:scale(e.cub + (1 - e.cub) * (1 - (1 - ramp(t, 0, 0.7)) ^ 1.8))
		local k = e.scaled
		local s = gone(t)
		-- Кольцо смыкается: кости возвращаются в свёрнутую позу, тело встаёт лицом к зрителю.
		local coil = soft(t, stop - 0.75, stop + 0.35)
		local p = way.at(s)
		local dir = (way.at(s + 2) - way.at(s - 2)).Unit
		if s > way.len - 2 then
			dir = V3(0, 0, -1)
		end
		local bank = way.at(s + 5) + way.at(s - 5) - 2 * p
		local up = V3(0, 1.05 - math.abs(dir.Y), 0.9 * math.max(0, dir.Y)) + bank * 0.12
		local fly = CFrame.lookAt(Vector3.zero, dir, up)
		local turn = fly:Lerp(A(0, 0.35, 0), coil)
		local at = CF(p) * turn * CF(-home * k)
		local q, r = p, turn
		for i = 1, 9 do
			local one = chain[i]
			local goal = way.at(s - (one.from + one.d.Magnitude) * k) - q
			local bend = turnTo(one.d.Unit, (r:Inverse() * goal).Unit):Lerp(CFrame.identity, coil)
			r *= bend
			q += r * (one.d * k)
			local x, y, z = bend:ToEulerAnglesYXZ()
			raw[one.name] = V3(x, y, z)
		end
		local air = 1 - coil
		raw.Neck, raw.Neck2, raw.Head = V3(-0.45 * air, 0, 0), V3(-0.4 * air, 0, 0), V3(0.7 * air, 0, 0)
		-- Полётный клевок носом от скорости вниз здесь лишний: тело уже повёрнуто по пути.
		local vy = if was and dt > 0 then (at.Position.Y - was.Y) / dt else 0
		was = at.Position
		local flying = t < stop - 0.1
		e.body.keys[1][2].pitch = if flying then -math.clamp(vy * 0.011, -0.3, 0.34) else 0
		e.body.t = t
		rig.anim.act, rig.anim.tau, rig.anim.up, rig.anim.floor, rig.anim.vault = e.body, nil, 0, 0, false
		-- Свет в месте яйца, пока оттуда выходит хвост.
		local hole = 1 - soft(t, 0.75, 1.3)
		e:put(pillar, if hole > 0 then CF(0, 2.5, 0) else HIDE)
		e:puff(pillar, h * (0.9 + 0.1 * sin(t * 30)) * hole + 0.1)
		lamp.Parent.CFrame = e.stage * CF(p + V3(0, 0, -h * 0.2))
		lamp.Brightness = 1.2 + 1.6 * hump(t, cry - 0.1, cry + 0.1, cry + 0.7, cry + 1.5) - 1.2 * soft(t, cry + 1, cry + 2)
		for _, g in gems do
			if t > g[4] and t < g[4] + 0.6 then
				e:put(g[1], CF(g[2] - V3(0, g[3] * (1 - pop(t, g[4], g[4] + 0.4)), 0)) * A(0, g[2].X, 0))
			end
		end
		return at, if flying then "air" else "idle", 0
	end
end }

-- Сердитая кочка с куском скорлупы на голове: ничего не видит, идёт раскачиваясь, стукается о камень, стряхивает шлем и делает вид, что так и было.
E.sand_moloch = { time = 3.1, hero = { turn = 0.46, high = 0.3, look = 0.38, see = 1.66 }, shots = {
	{ t = 0, turn = 0.1, high = 0.42, look = 0.46, see = 1.95, on = 0.3 },
	{ t = 1.0, turn = 0.02, high = 0.3, look = 0.5, see = 1.95, on = 0.6, side = -0.16 },
	{ t = 1.7, turn = 0.12, high = 0.3, look = 0.48, see = 1.75, on = 0.9 },
	{ t = 2.3, turn = 0.3, high = 0.2, look = 0.4, see = 1.45 },
}, play = function(e: any): Move
	local h = e.tall
	local s = e.rig.scale / e.scaled
	local x = h * 0.42
	local play = e:path({
		{ 0, 0, 0, y = 1, yaw = -0.3 },
		{ 0.3, 0, 0, how = "leap", high = h * 0.22, yaw = -0.5, sink = 0.01, set = 0.2 },
		{ 0.45, 0, 0, yaw = -0.9 },
		{ 1.12, x, -h * 0.02, yaw = -1.2 },
		{ 1.24, x - h * 0.08, -h * 0.02, how = "slide", yaw = -1.1 },
		{ 1.45, x - h * 0.08, -h * 0.02, yaw = -0.8 },
		{ 2.05, x * 0.6, -h * 0.04, yaw = 0.1 },
		{ 4, x * 0.6, -h * 0.04, yaw = 0.3 },
	}, 0, 0.3)
	-- Молох и правда ходит с раскачкой: шаг вперёд, полшага назад.
	local keys: { any } = { { 0, {} }, { 0.4, { neck = -0.1 } } }
	for i = 0, 4 do
		table.insert(keys, { 0.5 + i * 0.12, { slide = if i % 2 == 0 then -0.05 else 0.05, roll = if i % 2 == 0 then 0.09 else -0.09, tail = 0.3, neck = -0.1 } })
	end
	for _, k in {
		{ 1.13, { slide = -0.06, neck = -0.05 } }, { 1.2, { slide = 0.1, neck = 0.35, head = 0.2, pitch = 0.14, tail = -0.3 } }, { 1.42, { lift = -0.05, neck = -0.1, head = -0.1 } }, { 1.5, {} },
		{ 2.05, {} }, { 2.2, { shut = 1 } }, { 2.26, {} }, { 2.34, { shut = 1 } }, { 2.4, { neck = 0.05 } },
		{ 2.62, { neck = -0.12, head = -0.05 } }, { 3.0, { neck = 0.02, look = -0.18, chest = 0.05, lift = 0.02, tail = 0.4 } }, { 3.7, { look = -0.18, tail = 0.35 } }, { 4.4, {} },
	} do
		table.insert(keys, k)
	end
	e:pose(keys)
	e:act_("shake", 1.5, 0.75, 1.15, 1)
	local foot = e:act_("stomp", 2.36, 0.7, 1, 1)
	-- Шлем из скорлупы. Без яйца это ком песка.
	local shell = if e.egg then Color3.fromHex(e.egg.shell) else c("F2C46A")
	local spot = if e.egg then Color3.fromHex(e.egg.spot) else c("D99A48")
	local rim, high = {}, {}
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		rim[i] = V3(sin(a) * 1.5, if i % 2 == 0 then -0.95 else -0.35, cos(a) * 1.6) * s
		high[i] = V3(sin(a + 0.5) * 1.15, 0.75, cos(a + 0.5) * 1.25) * s
	end
	local cap: { any } = {}
	for i = 0, 5 do
		local j = (i + 1) % 6
		for n, tri in { { rim[i], rim[j], high[i] }, { rim[j], high[j], high[i] }, { high[i], high[j], V3(0, 1.65, 0) * s } } do
			for _, w in e:tri(tri[1], tri[2], tri[3], 0.22, if (i + n) % 3 == 0 then spot else shell) do
				w[1].Material = Enum.Material.SmoothPlastic
				w[1].CastShadow = true
				table.insert(cap, w)
			end
		end
	end
	local rock = e:prop("desert_bit2", h * 0.42, HIDE)
	local stone = V3(x + h * 0.78, 0, -h * 0.12)
	local off, v, spin, loose = nil :: CFrame?, V3(-3, 24, -30), 0, 1.74
	e:cue(0.3, function()
		e:slam(V3(0, 0, 0), 0.5)
	end)
	e:cue(1.14, function()
		e:boom(0.9, "land", 1.5)
		Sound.play("crack", 1.2)
		fizz(e, stone + V3(-h * 0.2, h * 0.35, 0), 6, "star", c("FFF2B0"), 1.6, 12, 6)
		e:puff_(stone, 6, 1.8, 10)
	end)
	e:cue(loose, function()
		off = node(e, "Head") * CF(0, 0.75 * s, -1.1 * s)
		e:boom(0.4, "jump", 1.4)
		e:puff_(node(e, "Head").Position + V3(0, 1, 0), 5, 1.4, 12)
	end)
	e:cue(foot, function()
		e:slam(V3(x * 0.6 - h * 0.2, 0, -h * 0.4), 0.7)
		e:boom(0.3, "wild", 1.7)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local jolt = if t > 1.13 then math.exp(-(t - 1.13) * 8) * sin((t - 1.13) * 34) else 0
		e:put(rock, CF(stone + V3(jolt * 0.5, -h * 0.45 * (1 - soft(t, 0.05, 0.3)), 0)) * A(0, 0.5, -jolt * 0.16))
		local place: CFrame
		if off then
			v -= V3(0, 70 * dt, 0)
			spin += dt
			off = CF(v * dt) * off
			place = off * A(-spin * 7, spin * 3, 0)
		else
			-- На стуке шлем подпрыгнул и сел косо.
			local tip = soft(t, 1.13, 1.2)
			place = node(e, "Head") * CF(0, (0.45 + 0.3 * tip) * s, -1.1 * s) * A(0.1 + 0.25 * tip, 0, 0.3 * tip)
		end
		if t < loose + 1.2 then
			for _, w in cap do
				e:put(w[1], if t > 0.02 then place * w[2] else HIDE)
			end
		elseif cap[1] then
			for _, w in cap do
				w[1]:Destroy()
			end
			table.clear(cap)
		end
		return at, mood, speed
	end
end }

-- Хозяйка подиума. Пинком разбила чашу, прошлась на ходулях, заметила, что под песком кто-то ползёт, хохолок дыбом, замерла на одной ноге и припечатала.
E.dune_secretary = { time = 3.6, bowl = true, hero = { turn = 0.42, high = 0.2, look = 0.4, see = 1.36 }, shots = {
	{ t = 0, turn = 0.18, high = 0.4, look = 0.42, see = 0.9, on = 0 },
	{ t = 0.8, turn = 0.0, high = 0.34, look = 0.42, see = 0.85, on = 0 },
	{ t = 1.15, turn = -0.05, high = 0.1, look = 0.42, see = 1.35, on = 0.6 },
	{ t = 2.0, turn = 0.0, high = 0.07, look = 0.4, see = 1.18 },
	{ t = 2.55, turn = 0.1, high = 0.05, look = 0.4, see = 1.12 },
	{ t = 2.75, turn = 0.15, high = 0.06, look = 0.4, see = 1.2 },
}, play = function(e: any): Move
	local h = e.tall
	local x = -h * 0.34
	local play = e:path({
		{ 0, 0, 0.2, y = -3.6, yaw = 0.5 },
		{ 0.35, 0, 0.2, y = -0.4, yaw = 0.45 },
		{ 0.85, 0, 0.2, y = 0.3, yaw = 0.1 },
		{ 1.15, -h * 0.05, -h * 0.04, how = "leap", high = h * 0.08, yaw = 0.9, sink = 0.12, set = 0.22 },
		{ 1.95, x, -h * 0.04, yaw = 1.1 },
		{ 2.3, x, -h * 0.04, yaw = 0.75 },
		{ 3.1, x, -h * 0.04, yaw = 0.55 },
		{ 5, x, -h * 0.04, yaw = 0.5 },
	}, 0.88, 1.12, { 0.1, 0.6, e.cub * 1.25 })
	-- Хохолок: прижат, веер, снова прижат; на добыче встаёт колом.
	local flat = { Crest = V3(-0.7, 0, 0), CrestL = V3(-0.7, 0, 0), CrestR = V3(-0.7, 0, 0) }
	local fan = { Crest = V3(0.45, 0, 0), CrestL = V3(0.3, 0, 0.35), CrestR = V3(0.3, 0, -0.35) }
	bones(e, { { 0, flat }, { 0.4, flat }, { 0.52, fan }, { 0.8, {} }, { 1.1, flat }, { 1.4, {} }, { 1.98, {} }, { 2.08, fan }, { 2.6, fan }, { 2.68, flat }, { 2.95, {} }, { 3.15, fan }, { 4.2, fan }, { 5, {} } })
	e:act_("look", 0.45, 0.36, 0.9, 1)
	e:pose({
		{ 0, { neck = -0.4 } }, { 0.4, { neck = 0.1 } }, { 0.7, {} }, { 0.82, { FR = { 0.5, 0.3, -0.5 }, pitch = 0.05 } }, { 0.9, { FR = { 0.7, -0.75, 0.2 }, pitch = 0.18 } }, { 1.02, { FR = { 0.3, -0.3, 0 } } }, { 1.12, {} },
		{ 1.5, { neck = 0.12, head = 0.06, tail = 0.15 } }, { 1.95, { neck = 0.1, head = 0.05, tail = 0.15 } },
		-- Увидела: шея вниз, один глаз на песок. Потом нога медленно вверх и пауза.
		{ 2.12, { neck = -0.35, head = -0.25, tilt = 0.35, tail = 0.3 } }, { 2.3, { neck = -0.3, head = -0.2, tilt = 0.3, FR = { 0.25, -0.1, -0.4 }, tail = 0.4 } },
		{ 2.46, { neck = -0.1, head = -0.25, FR = { 1.05, -0.45, -0.6 }, pitch = 0.1, lift = 0.02, beat = 0.7, spread = 1, tail = 0.1 } },
		{ 2.62, { neck = -0.08, head = -0.28, FR = { 1.12, -0.5, -0.6 }, pitch = 0.12, lift = 0.03, beat = 0.9, spread = 1, tail = 0.05 } },
		{ 2.7, { neck = -0.4, head = -0.1, FR = { 0.02, -0.42, 0 }, pitch = -0.14, lift = -0.05, beat = -0.6, spread = 1, tail = 0.6 } },
		{ 2.88, { neck = -0.32, head = -0.15, FR = { 0.02, -0.42, 0 }, pitch = -0.1, lift = -0.03, tail = 0.4 } },
		{ 3.25, { neck = 0.2, head = 0.12, FR = { 0.02, -0.42, 0 }, chest = 0.08, beat = 0.55, spread = 1, tail = 0.1 } }, { 3.7, { neck = 0.16, head = 0.08, FR = { 0.02, -0.42, 0 }, beat = 0.3, spread = 0.8 } },
		{ 4.4, {} },
	})
	local sand = e.zone.ground:Lerp(c("E0A650"), 0.35)
	local worm = {}
	for i = 1, 4 do
		worm[i] = e:ball(V3(1, 1, 1), HIDE, sand:Lerp(c("B97A34"), i * 0.07))
	end
	local foot = V3(x - h * 0.16, 0, -h * 0.3)
	local kick, hit = 0.89, 2.7
	e:cue(kick, function()
		e:shatter()
		e:boom(0.9, "smash", 1.3)
	end)
	e:cue(1.15, function()
		e:puff_(e.here, 6, 1.8, 12)
	end)
	e:cue(2.02, function()
		e:boom(0, "tame", 1.8)
	end)
	e:cue(hit, function()
		e:slam(foot, 1.25, "land")
		Sound.play("crash", 1.4, 0.6)
		for i = 1, 10 do
			e:spray(foot, polar(i * 0.63, 11, 12), 1, 1.1)
		end
	end)
	e:cue(3.2, function()
		e:gust(V3(x, 0, 0), 0.4)
		e:boom(0, "near", 1.2)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- Горбик ползёт под песком и замирает, когда на него посмотрели.
		local u = soft(t, 1.0, 2.2)
		local flatten = soft(t, hit - 0.02, hit + 0.04)
		for i, b in worm do
			local back = (i - 1) * 0.075
			local k = u - back
			local head = V3(h * 1.05, 0, -h * 0.75):Lerp(foot, math.max(-0.1, k)) + V3(0, 0, sin(k * 9) * h * 0.05 * (1 - k))
			local size = h * (0.2 - i * 0.03) * soft(t, 0.95 + i * 0.05, 1.2 + i * 0.05) * (1 + 0.12 * sin(t * 16 - i))
			local tall = size * 0.75 * (1 - flatten)
			b.Size = V3(size * (1 + flatten * 0.8) + 0.05, tall + 0.05, size * (1 + flatten * 0.8) + 0.05)
			e:put(b, if size > 0.1 and t < hit + 0.5 then CF(head) else HIDE)
		end
		return at, mood, speed
	end
end }

-- Изваяние. Песок схлынул, на помосте лежит сфинкс, и ничто не движется. Открылись глаза, песок потёк, зверь встал и один раз сомкнул челюсти.
E.dune_ammit = { time = 4.3, hero = { turn = 0.44, high = 0.12, look = 0.38, see = 1.36 }, shots = {
	{ t = 0, turn = 0.0, high = 0.1, look = 0.3, see = 1.25, on = 0 },
	{ t = 0.75, turn = 0.0, high = 0.07, look = 0.32, see = 1.05, on = 0 },
	{ t = 1.05, turn = 0.16, high = 0.05, look = 0.0, see = 0.5, node = "Head", fov = 34, cut = true },
	{ t = 1.7, turn = 0.1, high = 0.05, look = 0.02, see = 0.4, node = "Head", fov = 34 },
	{ t = 1.75, turn = 0.3, high = 0.05, look = 0.34, see = 1.1, cut = true },
	{ t = 2.6, turn = 0.22, high = 0.05, look = 0.4, see = 1.2 },
	{ t = 3.3, turn = 0.3, high = 0.07, look = 0.46, see = 0.98 },
	{ t = 3.75, turn = 0.34, high = 0.09, look = 0.42, see = 1.08 },
}, play = function(e: any): Move
	local h = e.tall
	local turq = c("7DFFE9")
	e.world.want, e.world.light = 0.36, 0.36
	local play = e:path({
		{ 0, 0, h * 0.1, yaw = 0 },
		{ 2.35, 0, h * 0.1, yaw = 0 },
		{ 3.0, 0, -h * 0.08, yaw = 0.22 },
		{ 5, 0, -h * 0.08, yaw = 0.3 },
	}, 0, 0.34)
	-- Поза сфинкса: живот на песке, передние вытянуты к зрителю, голова высоко и прямо.
	local lie = { lift = -0.17, F = { 0.02, -0.75, 0 }, B = { 0.02, -0.12, 0 }, neck = 0.12, head = 0.02, chest = 0.06, tail = -0.3, pitch = 0.03 }
	local function pose(more: { [string]: any }): { [string]: any }
		local out = table.clone(lie :: any)
		for name, value in more do
			out[name] = value
		end
		return out
	end
	e:pose({
		{ 0, pose({ shut = 1 }) }, { 1.28, pose({ shut = 1 }) }, { 1.3, pose({ flash = 1 }) }, { 1.5, pose({ flash = 1, neck = 0.16, look = 0.1 }) }, { 1.75, pose({ look = -0.12, neck = 0.1 }) },
		-- Встаёт тяжело: сначала грудь, потом круп.
		{ 2.0, { lift = -0.09, F = { 0.02, -0.4, 0 }, B = { 0.02, -0.1, 0 }, pitch = 0.12, hinge = -1, neck = -0.05, tail = 0.2 } }, { 2.35, { lift = -0.01, pitch = 0.02, neck = -0.08 } }, { 2.6, {} },
		{ 3.05, { neck = -0.1, jaw = -0.1 } },
		-- Пасть открывается медленно, пауза, и щелчок.
		{ 3.42, { neck = 0.34, head = 0.25, jaw = -1.2, pitch = 0.1, slide = 0.05, tail = 0.35, spread = 1 } }, { 3.62, { neck = 0.36, head = 0.28, jaw = -1.3, pitch = 0.11, slide = 0.06, tail = 0.4, spread = 1 } },
		{ 3.7, { neck = -0.12, head = -0.02, jaw = 0.05, pitch = -0.08, slide = -0.09, lift = -0.03, tail = 0.1 } }, { 3.95, { neck = -0.06, slide = -0.05, tail = 0.1 } }, { 4.5, { look = -0.2 } },
	})
	e:act_("shake", 1.95, 0.7, 0.45, 1)
	local foot = e:act_("stomp", 2.65, 0.7, 1.1, 1)
	local snap = 3.7
	-- Барханы, под которыми он лежал.
	local dunes = {}
	for i, d in { { 0.46, 0.1, 0.34, 0.25 }, { -0.5, 0.14, 0.38, pi - 0.2 }, { 0.05, 0.62, 0.42, pi / 2 } } do
		dunes[i] = { e:prop(if i == 2 then "desert_side2" else "desert_side", h * (d[3] :: number), HIDE), V3(h * d[1], 0, h * d[2]), h * (d[3] :: number), d[4] }
	end
	-- Песок стекает со спины струйками.
	local grains = {}
	for i = 1, 24 do
		grains[i] = e:shard(V3(0.5, 0.9, 0.5), HIDE, c("FFE7AE"):Lerp(c("EBA24A"), rnd()))
	end
	e:cue(0, function()
		e:slam(V3(0, 0, 0), 1, "crash")
	end)
	e:cue(1.3, function()
		e:boom(0.5, "zone", 0.75)
		fizz(e, node(e, "Head").Position + V3(0, 0, -h * 0.12), 8, "star", turq, 1.6, 8, 0)
	end)
	e:cue(1.85, function()
		e:boom(1, "smash", 0.6)
		e:puff_(V3(0, 0, 0), 12, h * 0.16, 26)
	end)
	e:cue(foot, function()
		e:slam(V3(-h * 0.1, 0, -h * 0.35), 1.1)
	end)
	e:cue(3.3, function()
		e:boom(0, "wild", 0.55)
	end)
	e:cue(snap, function()
		e:boom(2, "crash", 0.75)
		Sound.play("smash", 0.8)
		e:gust(V3(0, 0, -h * 0.3), 0.8)
		e:flash(c("FFF1A0"))
		e.world.want = 1
		for i = 1, 3 do
			e:puff_(V3((i - 2) * h * 0.3, h * 0.05, -h * 0.4), 5, h * 0.13, 30)
		end
	end)
	local eyes = e:glow(V3(0, h * 0.5, 0), turq, h * 0.8, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local sink = soft(t, 1.8, 2.7)
		for _, d in dunes do
			local up = pop(t, 0, 0.32)
			e:put(d[1], if sink < 1 then CF(d[2] - V3(0, d[3] * (1.02 - up + sink * 1.1) + 0.2, 0)) * A(0, d[4], 0) else HIDE)
		end
		local body, k = node(e, "Body"), e.rig.scale
		for i, g in grains do
			local from = 0.4 + (i * 0.37) % 1.9
			local u = (t - from) * 1.5
			local side = if i % 2 == 0 then 1 else -1
			if u > 0 and u < 1 and t < 2.5 then
				local z = ((i * 0.618) % 1 - 0.75) * 4.6
				e:put(g, body * CF(side * (1.1 + 1.5 * u) * k, (2.2 - 5.2 * u * u) * k, z * k) * A(u * 9, i, 0))
			else
				e:put(g, HIDE)
			end
		end
		eyes.Parent.CFrame = e.rig:node("Head") * CF(0, 0, -h * 0.12)
		eyes.Brightness = 2.6 * hump(t, 1.28, 1.34, 1.9, 2.6)
		return at, mood, speed
	end
end }

-- Ночь. Лев встаёт из осколков на дыбы выше всего мира и рушится. Медленные лапы на зрителя, закрытые глаза, открыл, поднял голову, и с его гривы начинается день.
E.sun_lion = { time = 5.3, hero = { turn = 0.4, high = 0.1, look = 0.37, see = 1.38 }, shots = {
	{ t = 0, turn = 0.35, high = 0.06, look = 0.4, see = 1.25, on = 0 },
	{ t = 0.8, turn = 0.42, high = 0.05, look = 0.56, see = 1.55, on = 0.5 },
	{ t = 1.4, turn = 0.4, high = 0.05, look = 0.36, see = 1.3, on = 0.6 },
	{ t = 1.75, turn = -0.42, high = 0.05, look = 0.13, see = 0.5, on = 0.75, cut = true },
	{ t = 2.75, turn = -0.3, high = 0.05, look = 0.16, see = 0.56, on = 0.95 },
	{ t = 2.8, turn = 0.14, high = 0.06, look = 0.01, see = 0.5, node = "Head", fov = 34, cut = true },
	{ t = 3.6, turn = 0.05, high = 0.06, look = 0.02, see = 0.4, node = "Head", fov = 34 },
	{ t = 3.95, turn = 0.25, high = 0.06, look = 0.4, see = 0.95 },
	{ t = 4.5, turn = 0.36, high = 0.06, look = 0.42, see = 1.2 },
}, play = function(e: any): Move
	local h = e.tall
	local warm, gold = c("FFB04A"), c("FFE9A0")
	e.world.want, e.world.light = 0.26, 0.26
	local play = e:path({
		{ 0, 0, 0, yaw = 0.35 },
		{ 1.6, 0, 0, yaw = 0.3 },
		{ 2.85, -h * 0.03, -h * 0.34, yaw = 0.05 },
		{ 3.7, -h * 0.03, -h * 0.34, yaw = 0.1 },
		{ 4.4, -h * 0.03, -h * 0.36, yaw = 0.32 },
		{ 6, -h * 0.03, -h * 0.36, yaw = 0.35 },
	}, 0, 0.42)
	local fall = e:act_("rear", -0.32, 1.85, 1.15, 1)
	e:act_("whip", 1.7, 1.1, 0.8, -1)
	e:pose({
		{ 0, {} }, { 1.5, { neck = -0.1 } }, { 2.0, { neck = -0.24, head = 0.1, jaw = -0.05 } }, { 2.7, { neck = -0.26, head = 0.06, shut = 1 } },
		{ 3.2, { neck = -0.28, head = 0.02, shut = 1 } }, { 3.24, { neck = -0.28, head = 0.04 } }, { 3.6, { neck = -0.24, head = 0.12, jaw = -0.12 } }, { 4.0, {} },
	})
	local cry = e:act_("roar", 3.72, 1.75, 1.15, 1)
	e:cue(0.02, function()
		e:boom(1, "roar", 1.05)
		e:puff_(V3(0, 0, 0), 10, h * 0.14, 24)
	end)
	e:cue(fall, function()
		e:slam(V3(0, 0, -h * 0.25), 1.6, "crash")
		Sound.play("land", 0.7)
	end)
	e:cue(3.24, function()
		e:boom(0.2, "zone", 0.9)
	end)
	-- Искры с гривы: редкие в темноте, на рёве сноп.
	local sparks = {}
	for i = 1, 26 do
		sparks[i] = { e:shard(V3(0.4, 0.8, 0.4), HIDE, if i % 3 == 0 then gold else warm, true), rnd() * 6.3, 0.8 + rnd() * 0.5, rnd() }
	end
	e:cue(cry, function()
		e:boom(2.2, "roar", 0.6)
		Sound.play("win", 0.7, 0.5)
		e:flash(gold)
		e:gust(V3(0, 0, -h * 0.4), 0.9)
		e:slam(V3(0, 0, -h * 0.5), 0.9, "zone")
		e.world.want = 1
	end)
	local mane = e:glow(V3(0, h * 0.6, 0), warm, h * 1.5, 0)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local head, k = node(e, "Head"), e.rig.scale
		local heat = soft(t, 3.2, 3.8)
		for i, s in sparks do
			-- Поднимаются по дуге от гривы и гаснут.
			local rate = if t > cry then 1.1 else 0.55
			local u = (t * rate * s[3] + s[4]) % 1
			local on = t > 1.7 and (i <= 6 or t > cry)
			local r = h * (0.2 + 0.34 * u * (0.4 + heat))
			local p = head.Position + V3(sin(s[2]) * r, h * (0.02 + 0.3 * u) + cos(s[2]) * r * 0.7, h * 0.1)
			local z = (1 - u) * sin(pi * math.min(1, u * 4)) * h * 0.035
			s[1].Size = V3(0.5, 1, 0.5) * z + V3(0.05, 0.05, 0.05)
			e:put(s[1], if on and t < cry + 2 then CF(p) * A(u * 5, i, 0) else HIDE)
		end
		mane.Parent.CFrame = e.stage * head * CF(0, h * 0.1, -h * 0.25)
		mane.Brightness = 0.9 * soft(t, 0.1, 0.5) + 1.4 * heat + 1.6 * hump(t, cry - 0.1, cry + 0.1, cry + 0.9, cry + 1.6) - 1.6 * soft(t, cry + 1, cry + 2)
		return at, mood, speed
	end
end }

return E
