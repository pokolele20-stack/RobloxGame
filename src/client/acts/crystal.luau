--!strict
-- Появления: Кристаллы и пустыня. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Fx, Art, Sound, Env = require(script.Parent.Parent.Fx), require(script.Parent.Parent.Art), require(script.Parent.Parent.Sound), require(script.Parent.Parent.Env)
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
-- Деталь сцены на кости: едет вместе со зверем кадр в кадр. at считается от кости.
local function pin(e: any, bone: string, part: BasePart, at: CFrame)
	local on = e.rig.nodes[e.rig.index[bone]]
	table.insert(on.parts, part)
	table.insert(on.rel, at)
end
-- Пузыри и искры одним залпом: водяной след, крошка.
local function fizz(e: any, at: Vector3, n: number, art: string, color: Color3, size: number, speed: number, gravity: number?)
	Fx.burst(e.stage * CF(at), n, { color = color, color2 = WHITE, size = size, life = 0.8, speed = speed, gravity = gravity or -4, drag = 2.5, tex = (Art :: any)[art], glow = 0.7 })
end

-- Пойманный зверь приходит без яйца: чаши под ним нет, поэтому он сразу крупнее и стоит на помосте. Возвращает, на сколько его поднимает чаша.
local function perch(e: any): number
	if e.n then
		return 1
	end
	e.cub = 0.5
	e:scale(e.cub)
	return 0
end

-- Из чаши торчит одна друза, будто яйцо в яйце. Повернулась, а под ней глаз. Испугался, пшикнул и уплыл раковиной вперёд, потом любопытство вернуло.
E.crystal_nautilus = { time = 2.75, bowl = true, hero = { turn = 0.45, high = 0.34, look = 0.38, see = 1.52 }, shots = {
	{ t = 0, turn = 0.2, high = 0.5, look = 0.4, see = 1.0, on = 0 },
	{ t = 0.95, turn = 0.02, high = 0.46, look = 0.5, see = 0.98, on = 0 },
	{ t = 1.42, turn = 0.2, high = 0.34, look = 0.5, see = 1.42, on = 0.9 },
	{ t = 2.15, turn = 0.4, high = 0.32, look = 0.42, see = 1.38 },
}, play = function(e: any): Move
	local h = e.tall
	local seat = perch(e)
	local play = e:path({
		{ 0, 0, 0.2, y = if seat == 1 then -2 else 1, yaw = 2.9 },
		{ 0.28, 0, 0.2, y = 1.5, yaw = 2.9 },
		{ 0.46, 0, 0.2, y = 1.3, yaw = 2.75 },
		{ 0.8, 0, 0.2, y = 2.7, yaw = 0.1 },
		{ 1.06, 0, 0, y = 2.3, yaw = 0 },
		{ 1.48, -h * 0.72, h * 0.75, y = h * 0.62, how = "fly", yaw = -0.75 },
		{ 1.8, -h * 0.66, h * 0.62, y = h * 0.5, how = "fly", yaw = 0.2 },
		{ 2.36, h * 0.1, -h * 0.05, y = h * 0.18, how = "fly", yaw = 0.75 },
		{ 2.85, 0, 0, y = h * 0.1, how = "fly", yaw = 0.42 },
	}, 1.02, 1.28, { 0.1, 0.6, e.cub * 1.15 })
	e:pose({
		{ 0, { reach = -0.8, pitch = -0.2 } },
		{ 0.44, { reach = -0.8, roll = 0.14 } },
		{ 0.58, { reach = -0.6, roll = -0.14 } },
		{ 0.8, { reach = 0.7, pitch = 0.05 } },
		{ 0.98, { reach = 0.9, pitch = 0.1, lift = 0.03 } },
		{ 1.09, { reach = -1.4, pitch = 0.25, lift = -0.06 } },
		{ 1.26, { reach = -1.6, pitch = -0.75 } },
		{ 1.6, { reach = 0.5, pitch = -0.25 } },
		{ 1.85, { reach = -1.2, pitch = 0.1, roll = 0.1 } },
		{ 2.05, { reach = -1.3, pitch = 0.3, roll = -0.25 } },
		{ 2.36, { reach = 1.3, pitch = -0.22, roll = 0.1 } },
		{ 2.75, { reach = 0.3 } },
		{ 3.2, {} },
	})
	e:act_("tilt", 0.8, 0.3, 0.7, 1)
	e:act_("tilt", 2.5, 1.1, 0.9, -1)
	e:cue(0.46, function()
		e:boom(0, "tame", 1.7)
	end)
	e:cue(1.1, function()
		e:shatter()
		e:boom(0.8, "jump", 0.8)
		e:gust(V3(0, 0, 0), 0.3)
		fizz(e, V3(0, 3.5, -1), 14, "bubble", c("BFF4FF"), 1.7, 26)
	end)
	-- Два толчка воды: пузыри остаются там, откуда он ушёл.
	for i, at in { 1.26, 1.87, 1.99 } do
		e:cue(at, function()
			fizz(e, node(e, "TentCL").Position, 7, "bubble", c("BFF4FF"), 1.5 - i * 0.2, 11)
			if i > 1 then
				e:boom(0, "jump", 1.35)
			end
		end)
	end
	e:cue(2.36, function()
		e:gust(V3(0, 0, 0), 0.25)
		e:puff_(V3(0, 0, -1), 6, 2, 12)
	end)
	return play
end }

-- Боксёр. Из чаши поднялись глаза на стеблях, осмотрелись. Кулак выбил скорлупу, три шага боком к кристаллу, раз-два, и веер хвоста во всю ширь.
E.prism_mantis = { time = 3.4, bowl = true, hero = { turn = 0.42, high = 0.26, look = 0.46, see = 1.78 }, shots = {
	{ t = 0, turn = 0.25, high = 0.36, look = 0.3, see = 0.76, on = 0 },
	{ t = 0.66, turn = 0.05, high = 0.3, look = 0.34, see = 0.7, on = 0 },
	{ t = 1.0, turn = -0.1, high = 0.14, look = 0.5, see = 1.78, on = 0.8 },
	{ t = 1.7, turn = -0.3, high = 0.1, look = 0.52, see = 1.6, side = 0.14 },
	{ t = 2.15, turn = -0.22, high = 0.1, look = 0.58, see = 1.62, side = 0.12 },
	{ t = 2.75, turn = 0.25, high = 0.16, look = 0.58, see = 1.72 },
}, play = function(e: any): Move
	local h = e.tall
	local rock = V3(-h * 0.76, 0, h * 0.1)
	local seat = perch(e)
	local play = e:path({
		{ 0, 0, 0.5, y = -1.2 * seat, yaw = 0.3 },
		{ 0.26, 0, 0.5, y = 1.5 * seat, yaw = 0.25 },
		{ 0.66, 0, 0.5, y = 1.7 * seat, yaw = -0.1 },
		{ 0.98, h * 0.12, -h * 0.02, how = "leap", high = h * 0.1, yaw = 0.35, sink = 0.14, set = 0.2 },
		{ 1.2, h * 0.12, 0, yaw = 0.9 },
		{ 1.52, -h * 0.13, h * 0.04, how = "run", yaw = 1.35 },
		{ 2.2, -h * 0.13, h * 0.04, yaw = 1.35 },
		{ 2.75, 0, -h * 0.02, yaw = 0.3 },
		{ 4, 0, 0, yaw = 0.3 },
	}, 0.68, 0.96)
	e:act_("look", 0.28, 0.2, 1, 1)
	e:act_("look", 0.46, 0.22, 1, -1)
	e:act_("look", 1.1, 0.5, 0.6, -1)
	-- Кулак: замах к груди, удар прямой рукой за два кадра. Плечо идёт вперёд, локоть разгибается навстречу, и кулак летит ровно.
	local up, fore = V3(-0.7, 0, 0), V3(0.7, 0, 0)
	local out, long = V3(1.05, 0, 0), V3(-0.95, 0, 0)
	local tuck = { ClawL1 = V3(-0.8, 0, 0), ClawR1 = V3(-0.8, 0, 0), ClawL2 = V3(1.1, 0, 0), ClawR2 = V3(1.1, 0, 0) }
	-- Веер стоит над спиной: хребет выгнут, лучи врозь.
	local fan: { [string]: Vector3 } = { ClawL1 = V3(0.1, 0.3, 0), ClawR1 = V3(0.1, -0.3, 0), ClawL2 = V3(0.2, 0, 0), ClawR2 = V3(0.2, 0, 0), Spine2 = V3(-0.3, 0, 0), Spine3 = V3(-0.35, 0, 0), Spine4 = V3(-0.35, 0, 0), TailL = V3(-0.1, -0.35, 0), TailR = V3(-0.1, 0.35, 0) }
	bones(e, {
		{ 0, tuck }, { 0.6, tuck }, { 0.71, { ClawR1 = out, ClawR2 = long, ClawL1 = up } }, { 0.8, { ClawR1 = out, ClawR2 = long } }, { 1.0, {} },
		{ 1.52, { ClawL1 = V3(-0.3, 0, 0), ClawR1 = V3(-0.3, 0, 0) } }, { 1.74, { ClawL1 = up, ClawL2 = fore, ClawR1 = V3(-0.4, 0, 0) } },
		{ 1.8, { ClawL1 = out, ClawL2 = long, ClawR1 = up, ClawR2 = fore } }, { 1.94, { ClawL1 = V3(0.2, 0, 0), ClawR1 = up * 1.2, ClawR2 = fore * 1.2 } },
		{ 2.0, { ClawR1 = out, ClawR2 = long } }, { 2.24, { ClawR1 = out, ClawR2 = long } }, { 2.6, {} },
		{ 2.92, fan }, { 3.9, fan }, { 4.9, {} },
	})
	e:pose({
		{ 0, { pitch = 0.25 } }, { 0.55, { slide = 0.05, pitch = 0.2 } }, { 0.72, { slide = -0.05, pitch = 0.05 } }, { 1.0, {} },
		{ 1.52, { slide = 0.02 } }, { 1.74, { slide = 0.1, pitch = 0.06 } }, { 1.82, { slide = -0.1, pitch = -0.04, chestY = -0.12 } },
		{ 1.94, { slide = 0.05, chestY = 0.1, pitch = 0.05 } }, { 2.02, { slide = -0.14, chestY = 0.16, pitch = -0.06 } }, { 2.26, { slide = -0.13, pitch = -0.05 } },
		{ 2.65, { lift = -0.05, pitch = -0.05 } }, { 2.95, { spread = 1, pitch = 0.14, lift = 0.03, neck = 0.05 } }, { 3.8, { spread = 1, pitch = 0.1 } }, { 4.8, {} },
	})
	-- Кристалл выбило из-под снега взрывом скорлупы.
	local gem = e:prop("crystal_a", h * 0.95, HIDE)
	local broke = false
	e:cue(0.7, function()
		e:shatter()
		e:boom(1, "smash", 1.35)
		fizz(e, V3(-0.6, 3, -3), 12, "star", c("FFC8F4"), 2.4, 22, 0)
	end)
	e:cue(0.98, function()
		e:slam(V3(h * 0.12, 0, 0), 0.4)
	end)
	e:cue(1.8, function()
		e:boom(0.8, "crack", 0.8)
		fizz(e, V3(rock.X + h * 0.16, h * 0.32, rock.Z), 8, "star", c("BFF4FF"), 2.2, 18, 0)
		e:spray(V3(rock.X, h * 0.34, rock.Z), V3(-6, 6, -4), 4, 0.8)
	end)
	e:cue(2, function()
		broke = true
		e:put(gem, HIDE)
		e:boom(1.7, "smash", 0.95)
		Sound.play("crash", 1.2)
		e:gust(rock, 0.6)
		local tint = { c("7FE6FF"), c("FF8FE0"), c("A58BFF"), c("38DDE6") }
		for i = 1, 26 do
			local up = V3(0, h * (0.05 + 0.5 * rnd()), 0)
			local s = h * (0.03 + 0.05 * rnd())
			e:toss(e:shard(V3(s, s * 2, s), CF(rock + up + polar(i * 2.4, h * 0.08)) * A(rnd() * 6, rnd() * 6, 0), tint[i % 4 + 1], i % 3 == 0), V3(-8 - rnd() * 26, 8 + rnd() * 22, rnd() * 34 - 22))
		end
		-- Хлопок воды после удара: круглый пузырь, который тут же схлопнулся.
		fizz(e, rock + V3(h * 0.1, h * 0.32, 0), 16, "bubble", c("DFFBFF"), 2.6, 24, 0)
		e:puff_(rock, 10, h * 0.16, 20)
	end)
	e:cue(2.9, function()
		e:boom(0.3, "tame", 1.2)
		e:gust(V3(0, 0, h * 0.3), 0.3)
		fizz(e, V3(0, h * 0.7, h * 0.25), 10, "star", c("9DFFE6"), 2, 14, 0)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		if not broke then
			local jolt = if t > 1.8 then math.exp(-(t - 1.8) * 9) else 0
			e:put(gem, CF(rock + V3(-jolt * 1.2, -h * 0.7 * (1 - pop(t, 0.02, 0.35)), 0)) * A(0, 0.6, jolt * 0.2 * cos((t - 1.8) * 40)))
		end
		-- Боком ноги перебирают от пройденного пути, как и вперёд.
		local v = e.body.vel
		e.body.crawl += math.abs(v.X) * dt / (h * 0.3)
		return at, mood, speed
	end
end }

-- Панели витража между лучами паруса: { кость, три точки снизу вверх у переднего луча, три у заднего: вверх, назад }, в долях модели от кости. Посчитано по tools/sculpt/dimetrodon.py.
local PANES: { { any } } = {
	{ "SailA", 1.94, -1.54, 2.59, -2.21, 3.18, -2.83, 2.07, -1.01, 3.02, -1.69, 3.89, -2.32 },
	{ "SailA", 2.09, -0.86, 3.11, -1.52, 4.04, -2.14, 2.12, -0.18, 3.42, -0.72, 4.60, -1.22 },
	{ "SailB", 2.35, -2.00, 3.71, -2.50, 4.94, -2.96, 2.24, -1.20, 3.78, -1.47, 5.18, -1.72 },
	{ "SailB", 2.19, -0.99, 3.76, -1.20, 5.19, -1.39, 1.93, -0.12, 3.57, -0.05, 5.05, 0.02 },
	{ "SailB", 1.88, 0.09, 3.52, 0.24, 5.00, 0.38, 1.72, 0.95, 3.28, 1.38, 4.70, 1.78 },
	{ "SailB", 1.67, 1.16, 3.19, 1.64, 4.58, 2.10, 1.39, 1.95, 2.72, 2.65, 3.92, 3.31 },
	{ "SailC", 1.39, 0.28, 2.66, 1.02, 3.81, 1.72, 1.02, 0.95, 2.02, 1.79, 2.91, 2.59 },
	{ "SailC", 0.93, 1.09, 1.85, 1.95, 2.68, 2.76, 0.51, 1.61, 1.13, 2.43, 1.70, 3.21 },
}
-- Скорлупа осела, на помосте лежит спинорог с прижатым парусом. Парус раскрывается веером, хвост хлещет, лапа бьёт в помост. Морда к зрителю, вдох складывает парус, и на крике он распахивается, а по стёклам бежит свет.
E.crystal_dimetrodon = { time = 3.4, hero = { turn = -0.42, high = 0.16, look = 0.35, see = 1.5 }, shots = {
	{ t = 0, turn = 0.06, high = 0.12, look = 0.34, see = 1.4, on = 0 },
	{ t = 0.5, turn = 0, high = 0.1, look = 0.36, see = 1.28, on = 0.3 },
	{ t = 0.95, turn = -0.03, high = 0.07, look = 0.44, see = 1.28, on = 0.6 },
	{ t = 1.4, turn = 0.06, high = 0.06, look = 0.4, see = 1.12, on = 0.6 },
	{ t = 1.42, turn = 0.02, high = 0.34, look = 0.02, see = 0.66, node = "Head", fov = 34, cut = true },
	{ t = 2.1, turn = -0.2, high = 0.36, look = 0.02, see = 0.56, node = "Head", fov = 34 },
	{ t = 2.24, turn = -0.46, high = 0.15, look = 0.07, see = 0.78, node = "Head", side = 0.1, fov = 42, cut = true },
	{ t = 2.72, turn = -0.44, high = 0.15, look = 0.07, see = 0.86, node = "Head", side = 0.1, fov = 42 },
}, play = function(e: any): Move
	local h = e.tall
	local violet, mint = c("C79BFF"), c("8FF0FF")
	e.world.want = 0.5
	local far = h * 0.2
	local play = e:path({
		{ 0, -h * 0.06, 0, yaw = -1.2 },
		{ 1.3, -h * 0.06, 0, yaw = -1.28 },
		{ 1.95, far, -h * 0.05, yaw = -0.72 },
		{ 2.15, far, -h * 0.06, yaw = -0.62 },
		{ 5, far, -h * 0.06, yaw = -0.6 },
	}, 0, 0.36)
	-- Парус лежит назад и встаёт лучами: передний, средний, задний. На вдохе складывается снова.
	local fold = { SailA = V3(1.15, 0, 0), SailB = V3(0.95, 0, 0), SailC = V3(0.7, 0, 0) }
	local raw = bones(e, {
		{ 0, fold }, { 0.38, fold }, { 0.62, { SailA = V3(-0.1, 0, 0), SailB = V3(0.45, 0, 0), SailC = V3(0.5, 0, 0) } }, { 0.78, { SailA = V3(0.05, 0, 0), SailB = V3(-0.1, 0, 0), SailC = V3(0.12, 0, 0) } }, { 0.9, { SailC = V3(-0.07, 0, 0) } }, { 1.02, {} },
		{ 1.62, {} }, { 2.08, { SailA = V3(0.75, 0, 0), SailB = V3(0.6, 0, 0), SailC = V3(0.45, 0, 0) } }, { 2.2, { SailA = V3(0.7, 0, 0), SailB = V3(0.6, 0, 0), SailC = V3(0.45, 0, 0) } },
		{ 2.33, { SailA = V3(-0.14, 0, 0), SailB = V3(0.06, 0, 0), SailC = V3(0.2, 0, 0) } }, { 2.46, { SailB = V3(-0.08, 0, 0), SailC = V3(-0.1, 0, 0) } }, { 2.6, {} },
	})
	local lash = e:act_("whip", 0.52, 0.85, 1.15, 1)
	local step = e:act_("stomp", 0.86, 0.6, 0.9, 1)
	local low = { lift = -0.2, F = { 0, 0.12, 0 }, B = { 0, -0.1, 0 }, neck = 0.28, head = 0.12, tail = -0.15 }
	e:pose({
		{ 0, low }, { 0.36, low }, { 0.64, { lift = -0.05, neck = -0.06, head = 0.02, tail = 0.25 } }, { 0.8, {} }, { 1.1, { neck = 0.08, head = 0.05, jaw = -0.1 } }, { 1.24, { neck = -0.2, head = 0.08, jaw = -0.25 } }, { 1.45, { neck = -0.16, head = 0.08, jaw = -0.12 } },
		{ 1.75, { neck = -0.2, look = 0.22, head = 0.12, jaw = -0.22, tail = 0.2 } }, { 2.05, { look = 0.25 } }, { 3.9, { look = 0.3 } }, { 4.6, { look = 0.15 } },
	})
	local cry = e:act_("roar", 1.82, 1.5, 1, 1)
	e:cue(0.02, function()
		e:slam(V3(0, 0, 0), 0.9)
	end)
	e:cue(lash, function()
		-- Хвост сгрёб остатки скорлупы с помоста.
		local tail = node(e, "Tail3").Position
		e:spray(V3(tail.X, 0, tail.Z), V3(4, 4, -14), 7, 1)
		e:puff_(V3(tail.X, 0, tail.Z), 5, h * 0.07, 14)
		e:boom(0.5, "near", 0.7)
	end)
	e:cue(step, function()
		e:slam(V3(h * 0.2, 0, -h * 0.16), 0.8)
	end)
	e:cue(cry, function()
		e:boom(1.7, "roar", 0.8)
		e:gust(V3(far, 0, -4), 0.7)
		e.world.want = 1
		local mouth = node(e, "Jaw").Position
		fizz(e, mouth, 10, "shard", mint, 1.4, 30, 6)
	end)
	-- Стёкла паруса: светятся сами грани, ряд за рядом от загривка к хвосту.
	local k0 = e.rig.scale / e.scaled
	local panes: { any } = {}
	local hot = { c("FF9BE4"), c("FFC45C"), c("FFF3A8") }
	local function glaze(row: number)
		for i, one in PANES do
			local q: { Vector3 } = {}
			for n = 1, 6 do
				q[n] = V3(0, one[2 * n], one[2 * n + 1]) * k0
			end
			local a, b, d, f = q[row], q[row + 1], q[row + 3], q[row + 4]
			for _, tri in { { a, b, f }, { a, f, d } } do
				for _, w in e:tri(tri[1], tri[2], tri[3], 0.42 * k0, hot[row + i % 2]) do
					w[1].Transparency = 1
					pin(e, one[1], w[1], w[2])
					table.insert(panes, { w[1], i * 0.05 + row * 0.03 })
				end
			end
		end
	end
	glaze(2)
	e:cue(2, function()
		glaze(1) -- к крику, когда осколки яйца уже растаяли: разом их было бы слишком много
	end)
	local glow = e:glow(V3(0, h * 0.6, 0), violet, h * 1.1, 0)
	for i = 1, 6 do
		e:cue(0.44 + i * 0.09, function()
			Sound.play("coin", 0.7 + i * 0.1, 0.35)
		end)
	end
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local k = e.rig.scale
		-- Жёлтые стёкла паруса одного меша с глазом и на моргании чернеют, поэтому здесь он не моргает.
		e.rig.anim.blink = math.huge
		-- На крике парус дрожит, как лист стекла.
		if t > 2.6 then
			local shiver = 0.05 * hump(t, 2.6, 2.65, cry + 0.8, cry + 1.1) * sin(t * 75)
			raw.SailA, raw.SailB, raw.SailC = V3(shiver, 0, shiver), V3(shiver, 0, -shiver), V3(-shiver, 0, shiver)
		end
		for _, w in panes do
			local wave = w[2]
			local on = 0.55 * hump(t, 0.5 + wave * 1.4, 0.58 + wave * 1.4, 0.62 + wave * 1.4, 0.95 + wave * 1.4) + 0.6 * hump(t, cry + wave, cry + 0.07 + wave, cry + 0.2 + wave, cry + 0.6 + wave)
			on += 0.4 * hump(t, cry + 0.45 + wave, cry + 0.55 + wave, cry + 0.6 + wave, cry + 1.1 + wave)
			local clear = 1 - math.min(0.38, on) -- плотнее нельзя: пропадает переплёт витража
			if w[1].Transparency ~= clear then
				w[1].Transparency = clear
			end
		end
		glow.Parent.CFrame = e.rig:node("SailB") * CF(0, 3 * k, 0)
		glow.Brightness = 1.8 * hump(t, 0.4, 0.8, 1.1, 1.6) + 2.4 * hump(t, cry - 0.1, cry + 0.1, cry + 0.8, cry + 1.7)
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

-- Столб света, из него морда и бесконечное тело. Круг над миром, бросок над самым помостом прямо на зрителя, голову отвёл назад, тело догнало и свернулось кольцом, и на рёв из земли встали кристаллы.
E.crystal_dragon = { time = 4.75, hero = { turn = 0.42, high = 0.2, look = 0.54, see = 1.44 }, shots = {
	{ t = 0, turn = 0.16, high = 0.1, look = 0, see = 0.6, node = "Head" },
	{ t = 0.5, turn = 0.12, high = 0.12, look = -0.03, see = 0.66, node = "Head" },
	{ t = 0.95, turn = 0.08, high = 0.2, look = 0.62, see = 1.4, on = 0.1 },
	{ t = 1.4, turn = 0.02, high = 0.42, look = 0.62, see = 1.4, on = 0.5 },
	{ t = 1.98, turn = -0.06, high = 0.42, look = 0.56, see = 1.2, on = 0.6 },
	{ t = 2.0, turn = 0.62, high = 0.3, look = 0.0, see = 1.0, node = "Head", fov = 46, cut = true },
	{ t = 2.5, turn = 0.66, high = 0.3, look = 0.0, see = 0.92, node = "Head", fov = 46 },
	{ t = 2.95, turn = 0.5, high = 0.32, look = 0.5, see = 1.3 },
	{ t = 3.6, turn = 0.38, high = 0.24, look = 0.54, see = 1.38 },
	{ t = 4.1, turn = 0.38, high = 0.22, look = 0.54, see = 1.34 },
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
		V3(0, -h * 0.4, 0), V3(0, h * 0.3, 0), V3(h * 0.12, h * 0.9, h * 0.12), V3(h * 0.8, h * 1.14, h * 0.45), V3(h * 0.4, h * 1.06, h * 1.2), V3(-h * 0.75, h * 0.9, h * 1.0),
		V3(-h * 1.1, h * 0.62, h * 0.1), V3(-h * 0.55, h * 0.4, -h * 0.65), V3(h * 0.02, h * 0.42, -h * 0.72), V3(h * 0.42, h * 0.5, -h * 0.55),
	})
	-- Разгон из скорлупы, ровный полёт, торможение у места.
	local stop = 2.95
	local function gone(t: number): number
		local u = ramp(t, 0, stop)
		-- Сначала высунулся и задержался, глядя на зрителя, потом рванул.
		return way.len * (0.62 * u + 0.38 * u * u * (3 - 2 * u)) + h * (0.12 - 0.4 * soft(t, 0.12, 0.5) * (1 - soft(t, 0.5, 1.3)) - 0.22 * soft(t, 1.3, 2))
	end
	if e.n then
		e.n.after = 0.35 -- свет яйца не должен заливать морду
	end
	local raw: { [string]: Vector3 } = {}
	e.body.raw = raw
	e.body.keys = { { 0, { B = { 0.3, 0.4, -0.7 } } } }
	local cry = e:act_("roar", 3.5, 1.7, 1.1, -1)
	local pillar = e:orb("glow", pale, 1)
	local lamp = e:glow(V3(0, 4, 0), violet, h * 1.3, 0)
	e:cue(0, function()
		e:boom(1.4, "nitro", 0.8)
	end)
	e:cue(0.7, function()
		e:gust(V3(0, 0, 0), 0.45)
	end)
	e:cue(2.05, function()
		e:boom(1, "near", 0.5)
		Sound.play("boost", 0.7)
		e:gust(V3(-h * 0.5, 0, -h * 0.4), 0.8)
	end)
	for i = 0, 3 do
		e:cue(2 + i * 0.12, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 5, h * 0.13, 16)
		end)
	end
	e:cue(3.3, function()
		e:puff_(V3(0, 0, 0), 10, h * 0.14, 24)
		e:gust(V3(0, 0, 0), 0.4)
	end)
	-- Кристаллы ждут крика: растут из земли от ближних к дальним.
	local gems: { any } = {}
	e:cue(2.4, function() -- заводим, когда осколки яйца растаяли
		for i, g in { { -0.95, 0.75, 0.62, "crystal_a" }, { 1.0, 0.7, 0.55, "crystal_b" }, { -1.5, 0.2, 0.36, "crystal_c" }, { 1.5, 0.15, 0.4, "crystal_c" } } do
			local tall = h * (g[3] :: number)
			gems[i] = { e:prop(g[4] :: string, tall, HIDE), V3(h * (g[1] :: number), 0, h * (g[2] :: number)), tall, cry + 0.08 + i * 0.09 }
		end
	end)
	for i = 1, 4 do
		e:cue(cry + 0.08 + i * 0.09, function()
			local g = gems[i]
			e:boom(0.9, "crack", 0.55 + i * 0.1)
			e:puff_(g[2], 5, g[3] * 0.25, 14)
			e:spray(g[2], V3(0, 16, -5), 4, 1)
		end)
	end
	-- Жемчужина в лапах: у модели она гладкая и светится плоским пятном, поэтому поверх надета огранка, светлая сверху и янтарная снизу, и блик.
	local pearl: { any } = {}
	local k1 = rig.scale
	do
		local g = (1 + 5 ^ 0.5) / 2
		local v: { Vector3 } = {}
		for _, one in { { -1, g }, { 1, g }, { -1, -g }, { 1, -g } } do
			table.insert(v, V3(one[1], one[2], 0).Unit * 1.13 * k1)
			table.insert(v, V3(0, one[1], one[2]).Unit * 1.13 * k1)
			table.insert(v, V3(one[2], 0, one[1]).Unit * 1.13 * k1)
		end
		local side = (v[1] - v[4]).Magnitude * 1.05
		for i = 1, 12 do
			for j = i + 1, 12 do
				for n = j + 1, 12 do
					if (v[i] - v[j]).Magnitude < side and (v[j] - v[n]).Magnitude < side and (v[i] - v[n]).Magnitude < side then
						local up = (v[i] + v[j] + v[n]).Unit
						local tone = c("F0A034"):Lerp(c("FFF8DC"), math.clamp(0.5 + 0.55 * up.Y - 0.25 * up.X + 0.12 * ((i + j + n) % 3 - 1), 0, 1))
						for _, w in e:tri(v[i], v[j], v[n], 0.06 * k1, tone) do
							w[1].Material = Enum.Material.SmoothPlastic
							pin(e, "Chest", w[1], w[2])
							table.insert(pearl, { w[1], w[2], w[1].Size })
						end
					end
				end
			end
		end
	end
	local glint = e:orb("star", WHITE, 1)
	e:cue(cry, function()
		e:boom(1.8, "roar", 0.72)
		Sound.play("zone", 1.1)
		e:gust(V3(0, 0, -3), 0.8)
		e:flash(pale)
		e.world.want = 1
	end)
	local was, gaze, nod, grown = nil :: Vector3?, 0, 0, 0
	return function(t: number, dt: number): ...any
		e:scale(e.cub + (1 - e.cub) * (1 - (1 - ramp(t, 0, 0.7)) ^ 1.8))
		local k = e.scaled
		local s = gone(t)
		-- Кольцо смыкается: кости возвращаются в свёрнутую позу, тело встаёт лицом к зрителю.
		-- Из броска голова отходит назад к своему месту, как у змеи перед ударом.
		local coil = soft(t, stop - 0.55, stop + 0.6)
		local p = way.at(s):Lerp(rest, soft(t, stop - 0.45, stop + 0.6))
		local dir = (way.at(s + 2) - way.at(s - 2)).Unit
		if s > way.len - 2 then
			dir = (way.at(way.len) - way.at(way.len - 4)).Unit
		end
		local bank = way.at(s + 5) + way.at(s - 5) - 2 * way.at(s)
		local up = V3(0, 1.05 - math.abs(dir.Y), 0.9 * math.max(0, dir.Y)) + bank * 0.12
		local fly = CFrame.lookAt(Vector3.zero, dir, up)
		local turn = fly:Lerp(A(0, 0.35, 0), coil)
		local at = CF(p) * turn * CF(-home * k)
		local q, r = p, turn
		for i = 1, 9 do
			local one = chain[i]
			local goal = way.at(s - (one.from + one.d.Magnitude) * k):Lerp(q + r * (one.d * k), coil) - q
			local bend = turnTo(one.d.Unit, (r:Inverse() * goal).Unit):Lerp(CFrame.identity, coil)
			r *= bend
			q += r * (one.d * k)
			local x, y, z = bend:ToEulerAnglesYXZ()
			raw[one.name] = V3(x, y, z)
		end
		local air = 1 - coil
		-- Морда всё время ищет зрителя: шея доворачивает её к камере, пока та не за спиной.
		local eye = turn:Inverse() * ((e.stage:Inverse() * Env.camera().CFrame.Position) - p)
		local want = math.atan2(-eye.X, -eye.Z)
		local flat = (eye.X * eye.X + eye.Z * eye.Z) ^ 0.5
		want = if math.abs(want) < 2.3 then math.clamp(want, -1.1, 1.1) * air * math.min(1, flat / eye.Magnitude * 1.4) else 0
		gaze += (want - gaze) * (1 - math.exp(-dt * 7))
		nod = math.clamp(math.atan2(eye.Y, math.max(flat, 0.01)), -1.25, 0.2) * (1 - soft(t, 0.65, 1.1)) -- летит вверх, а смотрит вперёд
		raw.Neck, raw.Neck2, raw.Head = V3(-0.45 * air + nod * 0.4, gaze * 0.3, 0), V3(-0.4 * air + nod * 0.4, gaze * 0.3, 0), V3(0.7 * air + nod * 0.35, gaze * 0.4, 0)
		-- Полётный клевок носом от скорости вниз здесь лишний: тело уже повёрнуто по пути.
		local vy = if was and dt > 0 then (at.Position.Y - was.Y) / dt else 0
		was = at.Position
		local flying = t < stop + 0.6 -- в покое низ тела упирается в помост, и недокрученный хвост вытолкнул бы зверя вверх
		e.body.keys[1][2].pitch = if flying then -math.clamp(vy * 0.011, -0.3, 0.34) else 0
		e.body.t = t
		rig.anim.act, rig.anim.tau, rig.anim.up, rig.anim.floor, rig.anim.vault = e.body, nil, 0, 0, false
		-- Свет в месте яйца, пока оттуда выходит хвост.
		local hole = 1 - soft(t, 0.75, 1.3)
		e:put(pillar, if hole > 0 then CF(0, 2.5, 0) else HIDE)
		e:puff(pillar, h * (0.4 + 0.05 * sin(t * 30)) * hole + 0.1)
		lamp.Parent.CFrame = e.stage * CF(p + V3(0, 0, -h * 0.2))
		lamp.Brightness = 1.2 * soft(t, 0.5, 1.2) + 1.6 * hump(t, cry - 0.1, cry + 0.1, cry + 0.7, cry + 1.5) - 1.2 * soft(t, cry + 1, cry + 2)
		local gem = node(e, "Chest") * CF(0, -2.019 * rig.scale, -2.199 * rig.scale)
		local z = rig.scale / k1
		if grown ~= z then
			for i, w in pearl do
				w[1].Size = w[3] * z
				nodes[rig.index.Chest].rel[i] = CF(V3(0, -2.019, -2.199) * rig.scale + w[2].Position * z) * w[2].Rotation
			end
		end
		grown = z
		e:put(glint, CF(gem.Position + V3(0.35, 0.45, -1.05) * rig.scale))
		e:puff(glint, rig.scale * (0.7 + 0.5 * math.max(0, sin(t * 3.1))))
		for _, g in gems do
			if t > g[4] and t < g[4] + 0.6 then
				e:put(g[1], CF(g[2] - V3(0, g[3] * (1 - pop(t, g[4], g[4] + 0.4)), 0)) * A(0, g[2].X, 0))
			end
		end
		return at, if flying then "air" else "idle", 0
	end
end }

-- Сердитая кочка в макушке от яйца, съехавшей набекрень: одним глазом что-то видит, семенит вслепую, злится, стряхивает. Проводил взглядом, посмотрел на зрителя и топнул так, что макушка подпрыгнула.
E.sand_moloch = { time = 2.9, hero = { turn = 0.46, high = 0.3, look = 0.33, see = 1.8 }, shots = {
	{ t = 0, turn = 0.1, high = 0.42, look = 0.44, see = 1.6, on = 0.3 },
	{ t = 0.7, turn = 0.04, high = 0.3, look = 0.46, see = 1.5, on = 0.7, side = -0.08 },
	{ t = 1.35, turn = 0.08, high = 0.26, look = 0.48, see = 1.72, on = 0.9, side = -0.16 },
	{ t = 2.1, turn = 0.3, high = 0.2, look = 0.48, see = 1.66 },
}, play = function(e: any): Move
	local h = e.tall
	local s = e.rig.scale / e.scaled
	local x = h * 0.2
	local play = e:path({
		{ 0, 0, 0, y = 1, yaw = -0.3 },
		{ 0.28, 0, 0, how = "leap", high = h * 0.2, yaw = -0.5, sink = 0.01, set = 0.18 },
		{ 0.4, 0, 0, yaw = -0.62 },
		{ 0.76, x, -h * 0.02, yaw = -0.8 },
		{ 1.6, x, -h * 0.02, yaw = -0.72 },
		{ 2.1, x * 0.6, -h * 0.04, yaw = 0.05 },
		{ 4, x * 0.6, -h * 0.04, yaw = 0.3 },
	}, 0, 0.28)
	-- Молох и правда ходит с раскачкой: шаг вперёд, полшага назад.
	local keys: { any } = { { 0, {} }, { 0.34, { neck = -0.1 } } }
	for i = 0, 2 do
		table.insert(keys, { 0.44 + i * 0.12, { slide = if i % 2 == 0 then -0.05 else 0.05, roll = if i % 2 == 0 then 0.09 else -0.09, tail = 0.3, neck = -0.05 } })
	end
	for _, k in {
		{ 0.8, { neck = -0.22, head = -0.1, lift = -0.05, tail = -0.1 } }, { 0.9, {} },
		-- Проводил макушку глазами: вверх, вниз, моргнул на стуке.
		{ 1.12, { neck = 0.12, head = 0.12 } }, { 1.3, { neck = 0.16, head = 0.1, tail = 0.2 } }, { 1.6, { neck = -0.1, head = -0.12, tail = 0.2 } }, { 1.66, { neck = -0.1, head = -0.1, shut = 1 } }, { 1.74, { neck = -0.06 } },
		{ 2.0, {} }, { 2.06, { shut = 1 } }, { 2.12, {} },
		{ 2.5, { neck = -0.12, head = -0.05 } }, { 2.85, { neck = 0.02, look = -0.18, chest = 0.05, lift = 0.02, tail = 0.4 } }, { 3.6, { look = -0.18, tail = 0.35 } }, { 4.3, {} },
	} do
		table.insert(keys, k)
	end
	e:pose(keys)
	e:act_("shake", 0.76, 0.6, 1.2, 1)
	local foot = e:act_("stomp", 2.12, 0.7, 1.1, 1)
	-- Настоящая макушка яйца. Без яйца он приземлился в кактус и пришёл в нём.
	local hat: { any } = {}
	if e.n and e.n.cap then
		e.n.cap.t = 9 -- дальше её двигает сцена
		for i, one in e.n.cap.parts do
			one[1].Size *= 0.85
			hat[i] = { one[1], CF(one[2].Position * 0.85) * one[2].Rotation }
		end
	else
		for i, part in e:prop("desert_bit1", h * 0.34, CF()):GetChildren() do
			if part:IsA("BasePart") then
				hat[i] = { part, (e.stage:Inverse() * part.CFrame) }
			end
		end
	end
	for _, one in hat do
		pin(e, "Head", one[1], one[2])
	end
	local head = e.rig.nodes[e.rig.index.Head]
	local loose, off, v, laid = 0.97, nil :: CFrame?, V3(4.4, 16, 5), 0
	e:cue(0.28, function()
		e:slam(V3(0, 0, 0), 0.5)
	end)
	e:cue(0.8, function()
		e:boom(0, "wild", 1.8)
	end)
	e:cue(loose, function()
		e:boom(0.4, "jump", 1.4)
		e:puff_(node(e, "Head").Position + V3(0, 1, 0), 5, 1.4, 12)
	end)
	e:cue(foot, function()
		e:slam(V3(x * 0.6 - h * 0.2, 0, -h * 0.4), 0.8)
		e:boom(0.3, "wild", 1.7)
		if off then
			v, laid = V3(-0.6, 13, 0), 0
		end
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local place = off
		if t < loose then
			-- Сидит набекрень: ближний к зрителю глаз открыт. С каждым шагом сползает и подпрыгивает.
			local jog = 0.08 * math.abs(sin(t * 26)) * hump(t, 0.4, 0.45, 0.7, 0.8)
			local slip = soft(t, 0.28, 0.76)
			local sits = CF((0.24 + 0.2 * slip) * s, (0.72 + jog) * s, 0.1 * s) * A(-0.12, 0.4, -0.3 - 0.22 * slip - 0.25 * hump(t, 0.78, 0.86, 0.88, 0.96))
			for i, one in hat do
				head.rel[i] = sits * one[2]
			end
		elseif laid < 1 then
			table.clear(head.parts)
			table.clear(head.rel)
			local was: CFrame = off or (node(e, "Head") * CF(0.44 * s, 0.8 * s, 0.1 * s) * A(-0.12, 0.4, -0.5))
			v -= V3(0, 62 * dt, 0)
			local p = was.Position + v * dt
			local turn = was.Rotation
			if p.Y < 0.35 and v.Y < 0 then
				if v.Y < -6 then
					e:boom(0.35, "land", 1.5)
					e:puff_(V3(p.X, 0, p.Z), 5, 1.5, 9)
				end
				v = V3(v.X * 0.45, if v.Y < -6 then -v.Y * 0.3 else 0, v.Z * 0.45)
				p = V3(p.X, 0.35, p.Z)
			end
			if v.Y == 0 or p.Y < 1.2 and v.Y < 6 then
				-- Улеглась, покачиваясь, как крышка на столе.
				laid = math.min(1, laid + dt * 3)
				turn = turn:Lerp(A(0.06 * sin(t * 30) * (1 - laid), 0.6, 0.1 + 0.08 * cos(t * 30) * (1 - laid)), 1 - math.exp(-dt * 16))
			else
				turn = A(-7 * dt, 0, -6.6 * dt) * turn
			end
			place = CF(p) * turn
		end
		off = if t < loose then nil else place
		if place and t >= loose and laid < 1 then
			for _, one in hat do
				e:put(one[1], place * one[2])
			end
		end
		return at, mood, speed
	end
end }

-- Хозяйка подиума. Пинком разбила чашу, прошлась на ходулях и упёрлась в горшок. Посмотрела на него одним глазом, нога медленно вверх, от горшка черепки. Собралась и раскрылась вся: хохолок и крылья.
E.dune_secretary = { time = 3.6, bowl = true, hero = { turn = 0.42, high = 0.2, look = 0.36, see = 1.5 }, shots = {
	{ t = 0, turn = 0.18, high = 0.4, look = 0.42, see = 0.9, on = 0 },
	{ t = 0.8, turn = 0.0, high = 0.34, look = 0.42, see = 0.85, on = 0 },
	{ t = 1.15, turn = -0.05, high = 0.1, look = 0.42, see = 1.35, on = 0.6 },
	{ t = 2.0, turn = 0.0, high = 0.09, look = 0.45, see = 1.26 },
	{ t = 2.55, turn = 0.1, high = 0.08, look = 0.46, see = 1.22 },
	{ t = 2.75, turn = 0.15, high = 0.08, look = 0.44, see = 1.26 },
}, play = function(e: any): Move
	local h = e.tall
	local x = -h * 0.34
	local seat = perch(e)
	local play = e:path({
		{ 0, 0, 0.2, y = -3.6 * seat, yaw = 0.5 },
		{ 0.35, 0, 0.2, y = -0.4 * seat, yaw = 0.45 },
		{ 0.85, 0, 0.2, y = 0.3 * seat, yaw = 0.1 },
		{ 1.15, -h * 0.05, -h * 0.04, how = "leap", high = h * 0.08, yaw = 0.9, sink = 0.12, set = 0.22 },
		{ 1.95, x, -h * 0.04, yaw = 1.1 },
		{ 2.3, x, -h * 0.04, yaw = 0.75 },
		{ 2.86, x, -h * 0.04, yaw = 0.7 },
		{ 3.3, x * 0.7, -h * 0.06, yaw = 0.16 },
		{ 5, x * 0.7, -h * 0.06, yaw = 0.16 },
	}, 0.88, 1.12, { 0.1, 0.6, e.cub * 1.25 })
	-- Хохолок: прижат, веер, снова прижат; на добыче встаёт колом.
	local flat = { Crest = V3(-0.7, 0, 0), CrestL = V3(-0.7, 0, 0), CrestR = V3(-0.7, 0, 0) }
	local fan = { Crest = V3(0.45, 0, 0), CrestL = V3(0.3, 0, 0.35), CrestR = V3(0.3, 0, -0.35) }
	-- Крыло лежит вдоль бока; раскрыть его значит отвести вбок и поднять, чтобы маховые встали веером лицом к зрителю.
	local wide = { Crest = V3(0.5, 0, 0), CrestL = V3(0.35, 0, 0.5), CrestR = V3(0.35, 0, -0.5), WingL1 = V3(-0.75, -1.25, 0), WingR1 = V3(-0.75, 1.25, 0), WingL2 = V3(-0.25, -0.15, 0), WingR2 = V3(-0.25, 0.15, 0) }
	local high = table.clone(wide)
	high.WingL1, high.WingR1 = V3(-1.2, -1.3, 0), V3(-1.2, 1.3, 0)
	bones(e, { { 0, flat }, { 0.4, flat }, { 0.52, fan }, { 0.8, {} }, { 1.1, flat }, { 1.4, {} }, { 1.98, {} }, { 2.08, fan }, { 2.6, fan }, { 2.68, flat }, { 3.2, flat }, { 3.44, high }, { 3.7, wide }, { 4.8, wide }, { 5.6, {} } })
	e:act_("look", 0.45, 0.36, 0.9, 1)
	e:pose({
		{ 0, { neck = -0.4 } }, { 0.4, { neck = 0.1 } }, { 0.7, {} }, { 0.8, { FR = { 0.3, 0.2, -0.5 }, pitch = 0.05 } }, { 0.88, { FR = { 0.5, -0.5, 1.1 }, pitch = 0.18 } }, { 1.02, { FR = { 0.3, -0.3, 0.6 } } }, { 1.12, {} },
		{ 1.5, { neck = 0.12, head = 0.06, tail = 0.15 } }, { 1.95, { neck = 0.1, head = 0.05, tail = 0.15 } },
		-- Увидела: шея вниз, один глаз на песок. Потом нога медленно вверх и пауза.
		{ 2.12, { neck = -0.35, head = -0.25, tilt = 0.35, tail = 0.3 } }, { 2.3, { neck = -0.3, head = -0.2, tilt = 0.3, FR = { 0.12, -0.05, -0.5 }, tail = 0.4 } },
		{ 2.46, { neck = -0.1, head = -0.25, FR = { 0.85, -0.5, 0.9 }, pitch = 0.1, lift = 0.02, beat = 0.7, spread = 1, tail = 0.1 } },
		{ 2.62, { neck = -0.08, head = -0.28, FR = { 0.9, -0.55, 1.1 }, pitch = 0.12, lift = 0.03, beat = 0.9, spread = 1, tail = 0.05 } },
		{ 2.7, { neck = -0.4, head = -0.1, FR = { 0.02, -0.42, 0 }, pitch = -0.14, lift = -0.05, beat = -0.6, spread = 1, tail = 0.6 } },
		{ 2.88, { neck = -0.32, head = -0.15, FR = { 0.02, -0.42, 0 }, pitch = -0.1, lift = -0.03, tail = 0.4 } },
		-- Собралась, шея вниз, и раскрылась во весь мах. Крылья стоят, пока выходит имя.
		{ 3.2, { neck = -0.25, head = 0.05, chest = -0.05, lift = -0.05, beat = -0.35, fold = 0.2, tail = 0.2 } },
		{ 3.44, { neck = 0.18, head = -0.3, look = -0.12, chest = 0.1, pitch = 0.1, lift = 0.03, beat = 0.3, spread = 1, tail = 0.1 } }, { 3.62, { neck = 0.16, head = -0.3, look = -0.12, chest = 0.09, pitch = 0.08, lift = 0.02, beat = 0.1, spread = 1, tail = 0.1 } },
		{ 4.6, { neck = 0.14, head = -0.28, look = -0.12, chest = 0.08, pitch = 0.07, spread = 1 } }, { 5.4, {} },
	})
	local pot = e:prop("desert_bit2", h * 0.22, HIDE)
	local foot = V3(x - h * 0.2, 0, -h * 0.3)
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
		local tint = { c("2F63EA"), c("77A8FF"), c("FFF7E2") }
		for i = 1, 14 do
			local s = h * (0.03 + 0.035 * rnd())
			e:toss(e:shard(V3(s, s * 1.6, s * 0.6), CF(foot + V3(0, h * 0.1, 0)) * A(rnd() * 6, rnd() * 6, 0), tint[i % 3 + 1]), polar(i * 2.4, 9 + rnd() * 9, 12 + rnd() * 14))
		end
	end)
	e:cue(3.4, function()
		e:gust(V3(x, 0, 0), 0.7)
		e:boom(0.4, "near", 1.2)
		Sound.play("jump", 0.7, 0.6)
		e:puff_(e.here, 8, h * 0.09, 22)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- Горшок стоит на её пути с первого кадра и дрожит только под занесённой ногой.
		local fear = if t > 2.4 and t < hit then sin(t * 70) * 0.06 else 0
		e:put(pot, if t < hit then CF(foot - V3(0, h * 0.3 * (1 - soft(t, 0.02, 0.3)), 0)) * A(0, 3, fear) else HIDE)
		return at, mood, speed
	end
end }

-- Изваяние. Песок схлынул, на помосте лежит сфинкс, и ничто не движется. Открылись глаза, песок потёк, зверь встал и один раз сомкнул челюсти.
E.dune_ammit = { time = 4.3, hero = { turn = 0.44, high = 0.12, look = 0.4, see = 1.42 }, shots = {
	{ t = 0, turn = 0.0, high = 0.1, look = 0.3, see = 1.25, on = 0 },
	{ t = 0.75, turn = 0.0, high = 0.07, look = 0.36, see = 1.16, on = 0 },
	{ t = 1.05, turn = 0.62, high = 0.4, look = 0.03, see = 0.54, node = "Head", fov = 34, cut = true },
	{ t = 1.7, turn = 0.5, high = 0.4, look = 0.03, see = 0.44, node = "Head", fov = 34 },
	{ t = 1.75, turn = 0.3, high = 0.05, look = 0.41, see = 1.24, cut = true },
	{ t = 2.6, turn = 0.22, high = 0.05, look = 0.45, see = 1.28 },
	{ t = 3.3, turn = 0.3, high = 0.08, look = 0.53, see = 1.2 },
	{ t = 3.75, turn = 0.34, high = 0.1, look = 0.51, see = 1.26 },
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
	local lie = { lift = -0.3, F = { 0.02, -0.85, 0 }, B = { 0.02, -0.2, 0 }, neck = 0.1, head = -0.2, jaw = 0.22, chest = 0.06, tail = -0.3, pitch = 0.04 }
	local function pose(more: { [string]: any }): { [string]: any }
		local out = table.clone(lie :: any)
		for name, value in more do
			out[name] = value
		end
		return out
	end
	e:pose({
		{ 0, pose({ shut = 1 }) }, { 1.28, pose({ shut = 1 }) }, { 1.3, pose({ flash = 1 }) }, { 1.42, pose({ flash = 1 }) }, { 1.6, pose({ flash = 0.6, look = -0.3, neck = 0.14 }) }, { 1.75, pose({ look = -0.3, neck = 0.1, jaw = 0.1 }) },
		-- Встаёт тяжело: подтянул одну лапу, другую, и распрямился. Лапы переступают, а не едут по песку.
		{ 1.87, { lift = -0.27, FL = { 0.02, -0.85, 0 }, FR = { 0.2, -0.5, 0.5 }, B = { 0.02, -0.2, 0 }, pitch = 0.06, neck = 0.02, head = -0.1 } },
		{ 1.98, { lift = -0.26, FL = { 0.02, -0.85, 0 }, FR = { 0, 0, 0 }, B = { 0, -0.2, 0 }, pitch = 0.07, neck = -0.05, tail = 0.1 } },
		{ 2.1, { lift = -0.24, FL = { 0.2, -0.5, 0.5 }, FR = { 0, 0, 0 }, B = { 0, -0.2, 0 }, pitch = 0.09, neck = -0.05, tail = 0.15 } },
		{ 2.2, { lift = -0.2, FL = { 0, 0, 0 }, FR = { 0, 0, 0 }, B = { 0, -0.2, 0 }, pitch = 0.12, neck = -0.05, tail = 0.2 } },
		{ 2.42, { lift = -0.04, FL = { 0, 0, 0 }, FR = { 0, 0, 0 }, B = { 0, -0.2, 0 }, pitch = 0.05, neck = -0.08, tail = 0.2 } }, { 2.6, {} },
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
	for i, d in { { 0.62, 0.05, 0.24, pi / 2 + 0.25 }, { -0.64, 0.08, 0.27, pi / 2 - 0.3 }, { 0.05, 0.5, 0.36, pi / 2 } } do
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
		e:puff_(V3(0, 0, 0), 12, h * 0.1, 26)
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
			e:puff_(V3((i - 2) * h * 0.3, h * 0.05, -h * 0.4), 4, h * 0.08, 30)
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
E.sun_lion = { time = 5.1, hero = { turn = 0.4, high = 0.1, look = 0.35, see = 1.34 }, shots = {
	{ t = 0, turn = 0.35, high = 0.06, look = 0.56, see = 1.32, on = 0 },
	{ t = 0.8, turn = 0.42, high = 0.05, look = 0.52, see = 1.22, on = 0.5 },
	{ t = 1.4, turn = 0.4, high = 0.05, look = 0.36, see = 1.08, on = 0.6 },
	{ t = 1.75, turn = -0.42, high = 0.05, look = 0.13, see = 0.5, on = 0.75, cut = true },
	{ t = 2.75, turn = -0.3, high = 0.05, look = 0.16, see = 0.56, on = 0.95 },
	{ t = 2.8, turn = 0.2, high = 0.4, look = 0.01, see = 0.6, node = "Head", fov = 34, cut = true },
	{ t = 3.6, turn = 0.08, high = 0.4, look = 0.0, see = 0.5, node = "Head", fov = 34 },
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
	local fall = e:act_("rear", -0.32, 1.85, 1.45, 1)
	e:act_("whip", 1.7, 1.1, 0.8, -1)
	e:pose({
		{ 0, {} }, { 1.5, { neck = -0.1 } }, { 2.0, { neck = -0.24, head = 0.1, jaw = -0.05 } }, { 2.7, { neck = -0.3, head = -0.3, jaw = 0.1, shut = 1 } },
		{ 3.12, { neck = -0.34, head = -0.34, jaw = 0.1, shut = 1 } }, { 3.16, { neck = -0.34, head = -0.34, jaw = 0.1 } }, { 3.32, { neck = -0.32, head = -0.3, jaw = 0.1 } }, { 3.62, { neck = -0.14, head = -0.02 } }, { 4.0, {} },
	})
	local cry = e:act_("roar", 3.72, 1.75, 1.15, 1)
	e:cue(0.02, function()
		e:boom(1, "roar", 1.05)
		e:puff_(V3(0, 0, 0), 10, h * 0.14, 24)
	end)
	e:cue(fall, function()
		e:slam(V3(0, 0, -h * 0.25), 1.2, "crash")
		Sound.play("land", 0.7)
	end)
	e:cue(3.14, function()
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
			local z = (1 - u) * sin(pi * math.min(1, u * 4)) * h * 0.075
			s[1].Size = V3(0.5, 1, 0.5) * z + V3(0.05, 0.05, 0.05)
			e:put(s[1], if on and t < cry + 2 then CF(p) * A(u * 5, i, 0) else HIDE)
		end
		mane.Parent.CFrame = e.stage * head * CF(0, h * 0.1, -h * 0.25)
		mane.Brightness = 0.9 * soft(t, 0.1, 0.5) + 1.4 * heat + 1.6 * hump(t, cry - 0.1, cry + 0.1, cry + 0.9, cry + 1.6) - 1.6 * soft(t, cry + 1, cry + 2)
		return at, mood, speed
	end
end }

return E
