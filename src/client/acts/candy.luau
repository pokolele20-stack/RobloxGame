--!strict
-- Появления: Сладости и лава. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local Acting = require(script.Parent.Parent.Acting)
local Sound = require(script.Parent.Parent.Sound)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Art = require(script.Parent.Parent.Art)
local V3, A, CF, rnd, sin, cos, pi, TAU, WHITE, BLACK = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, math.pi * 2, Color3.new(1, 1, 1), Color3.new()
local c, ramp, soft, pop, arc, hump, about = Kit.c, Kit.ramp, Kit.soft, Kit.pop, Kit.arc, Kit.hump, Kit.about
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}
local AWAY = CF(0, -500, 0)

---------------------------------------------------------------------------
-- Общее для группы
---------------------------------------------------------------------------
-- Рост по ступеням: { секунда, размер }, каждый шаг с перелётом. Первый размер тот, что был в яйце.
local function grow(e: any, keys: { { number } }): (number) -> ()
	local from = e.scaled
	return function(t: number)
		local k = from
		for i, key in keys do
			local was = if i == 1 then from else keys[i - 1][2]
			k += (key[2] - was) * pop(t, key[1], key[1] + (key[3] or 0.25))
		end
		e:scale(math.max(0.05, k))
	end
end
-- Тело без ног на земле: поза и часы сцены.
local function pose_(e: any, t: number, at: CFrame, mood: string, speed: number): (CFrame, string, number)
	e.body.t = t
	return Acting.follow(e.body, e.rig.anim, { at = at, mood = mood, speed = speed, up = 0, drag = false })
end
-- Полёт: { секунда, место, yaw, hold }. Нос смотрит по ходу, в вираж ложится сам. hold 1: смотрит туда, куда велено.
local function soar(e: any, keys: { { any } }, lean: number, mid: number): (number, number) -> (CFrame, number)
	local function where(t: number, read: (any) -> number): number
		local n, i = #keys, 1
		while i < n and keys[i + 1][1] <= t do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		if not b or t <= a[1] then
			return read(a)
		end
		return Acting.glide(keys, i, (t - a[1]) / (b[1] - a[1]), b[1] - a[1], read)
	end
	local function spot(t: number): Vector3
		return V3(where(t, function(k: any): number
			return k[2].X
		end), where(t, function(k: any): number
			return k[2].Y
		end), where(t, function(k: any): number
			return k[2].Z
		end))
	end
	local yaw: any, pitch: any, roll: any = nil, nil, nil
	return function(t: number, dt: number): (CFrame, number)
		local p = spot(t)
		local v = (spot(t + 0.05) - spot(t - 0.05)) / 0.1
		local flat = V3(v.X, 0, v.Z).Magnitude
		local hold = where(t, function(k: any): number
			return k[4] or 0
		end)
		local face = where(t, function(k: any): number
			return k[3] or 0
		end)
		local w, q = if flat > 0.5 then math.atan2(-v.X, -v.Z) else yaw or face, math.atan2(v.Y, math.max(flat, 1)) * math.min(1, v.Magnitude / 12)
		local to = w + ((face - w + pi) % TAU - pi) * hold
		yaw, pitch, roll = yaw or to, pitch or q, roll or 0
		local turn = (to - yaw + pi) % TAU - pi
		local k = 1 - math.exp(-dt * 14)
		yaw += turn * k
		pitch += (q * (1 - hold) - pitch) * k
		roll += (math.clamp(turn * k / math.max(dt, 1e-3) * lean, -1.1, 1.1) - roll) * (1 - math.exp(-dt * 8))
		return about(p, A(0, yaw, 0) * A(pitch, 0, 0) * A(0, 0, roll), mid), v.Magnitude
	end
end
-- Место кости на помосте.
local function bone(e: any, name: string): Vector3
	return (e.stage:Inverse() * e.rig:node(name)).Position
end
-- Живой огонь: языки заведены заранее, burn(место, куда, сила) зовут каждый кадр.
local function fire(e: any, n: number, size: number): (Vector3, Vector3, number, number) -> ()
	local all = {}
	for i = 1, n do
		all[i] = e:shard(V3(size, size, size), AWAY, ({ c("FF5A1F"), c("FF9A2E"), c("FFE07A") })[i % 3 + 1], true)
	end
	return function(at: Vector3, way: Vector3, power: number, t: number)
		for i, p in all do
			local u = (t * 2.6 + i / n) % 1
			local k = power * sin(math.min(1, u * 1.25 + 0.12) * pi)
			if k < 0.06 then
				e:put(p, AWAY)
			else
				p.Size = V3(size * 0.7 * k, size * 1.8 * k, size * 0.7 * k)
				local side = V3(sin(i * 2.4 + t * 5), 0, cos(i * 2.4 + t * 4)) * size * 0.35 * (1 - u)
				e:put(p, CF(at + side * power + way * u * size * 2.2 * power) * A(0.2 * sin(t * 9 + i), i + t * 4, 0.2 * cos(t * 11 + i)))
			end
		end
	end
end

-- Частые шаги на бегу: пыль и звук не чаще раза в gap секунд, иначе источников частиц больше предела телефона.
local function sparse(e: any, gap: number)
	local last = -9
	e.body.onFoot = function(_, at: Vector3, power: number)
		if e.t - last > gap then
			last = e.t
			e:step_(at, power)
		end
	end
end

---------------------------------------------------------------------------
-- Сладости
---------------------------------------------------------------------------

-- Слизень плавает в воздухе, как в аквариуме: мёртвая петля, носом в стекло экрана, испугался и распушился.
E.candy_glaucus = { time = 2.95, hero = { turn = 0.36, high = 0.26, look = 0.38, see = 1.26 }, shots = {
	{ t = 0, turn = 0.12, high = 0.44, look = 0.62, see = 1.6, on = 0 },
	{ t = 1.0, turn = 0.12, high = 0.44, look = 0.47, see = 1.5, on = 0 },
	{ t = 2.0, turn = 0.12, high = 0.44, look = 0.46, see = 1.5, on = 0 },
}, play = function(e: any): Move
	local h, mid = e.tall, e.size * 0.5
	local size = grow(e, { { 0, 1, 0.55 } })
	local r = h * 0.33
	local low = h * 0.1
	local far = 1.5 * h / (2 * math.tan(math.rad(20)))
	local eye = V3(sin(0.12), 0, -cos(0.12))
	local near = eye * (far - h * 1.02) + V3(0, -h * 0.07, 0)
	local LOOP, GLASS, BACK = 0.95, 1.38, 2.02
	e:pose({
		{ 0, { chest = 0.2, head = 0.3, tail = -0.5, reach = -1 } },
		{ 0.35, { chest = 0.3, head = 0.35, tail = -0.6, reach = 0.4 } },
		{ LOOP, { chest = 0.1, head = 0.1, reach = -0.6 } },
		{ GLASS - 0.12, { reach = -1.2, tail = 0.2 } },
		{ GLASS + 0.12, { reach = 0.9, head = 0.12, tail = 0.5 } },
		{ 1.62, { reach = 0.3, tilt = 0.45, head = 0.05 } },
		{ 1.78, { reach = 0.3, tilt = 0.2 } },
		{ 1.92, { reach = 0.1, tilt = -0.35, head = -0.08 } },
		{ BACK, { reach = -0.6, head = 0.05 } },
		{ BACK + 0.16, { reach = 1.3, head = -0.3, jaw = -0.6, ears = 1, tail = 0.9, chest = 0.1 } },
		{ BACK + 0.36, { reach = -0.5, head = 0.05, jaw = -0.2, tail = 0.4 } },
		{ BACK + 0.62, { reach = 1.2, head = 0.05, jaw = -0.35, tail = 0.8 } },
		{ 3.2, { reach = 0.8, tail = 0.75, look = -0.4 } },
		{ 4.4, { tail = 0.5, look = -0.35 } },
		{ 6, { tail = 0.4 } },
	})
	e:cue(0.02, function()
		e:boom(0.2, "jump", 1.5)
	end)
	e:cue(LOOP - 0.1, function()
		e:boom(0, "near", 1.3)
	end)
	e:cue(GLASS + 0.02, function()
		e:boom(0.5, "feed", 1.4)
	end)
	e:cue(BACK + 0.04, function()
		e:boom(0.5, "tame", 1.6)
		e:gust(V3(0, 0, -6), 0.35)
		e:puff_(near + V3(0, h * 0.2, 1), 10, 2, 16, WHITE)
	end)
	local side = pi / 2 * 0.86
	return function(t: number, dt: number): ...any
		size(t)
		local _ = dt
		local at
		if t < LOOP then
			-- Петля: разгон из скорлупы, по кругу носом вперёд, вверху медленнее.
			local u = t / LOOP
			local a = TAU * (u - 0.07 * sin(u * TAU))
			local fwd = V3(-sin(side), 0, -cos(side))
			local p = V3(0, low + h * 0.05, 0) + fwd * r * 1.15 * sin(a) + V3(0, r * (1 - cos(a)), 0)
			at = about(p, A(0, side, 0) * A(a, 0, 0) * A(0, 0, 0.35 * sin(a)), mid)
		else
			local go, back = soft(t, LOOP, GLASS), 1 - (1 - ramp(t, BACK, BACK + 0.5)) ^ 3
			local rise = V3(0, low + h * 0.05, 0)
			local p = rise:Lerp(near + V3(0, h * 0.1, 0), go):Lerp(V3(0, h * 0.07, 0), back)
			p += V3(sin(t * 7) * 0.02 * h * go, 0, 0) * (1 - back)
			-- В последнем кадре боком к камере: видны спина и плавники, а голова обёрнута к зрителю.
			local yaw = side + (-0.12 - side) * soft(t, LOOP - 0.05, LOOP + 0.3) + 0.12 * back + 0.5 * soft(t, BACK + 0.4, BACK + 1.1)
			local pitch = 0.2 * arc(t, LOOP, GLASS) + 0.5 * arc(t, BACK, BACK + 0.4)
			at = about(p, A(0, yaw, 0) * A(pitch, 0, 0) * A(0, 0, -0.5 * arc(t, LOOP - 0.05, GLASS)), mid)
		end
		return pose_(e, t, at, "idle", 0)
	end
end }

-- Соня. Яйцо под ним развалилось, а он спит. Просыпается нос: хобот нашёл сон из ваты, втянул целиком, и сон вышел звёздами.
E.candy_baku = { time = 3.6, bowl = true, hero = { turn = 0.4, high = 0.3, look = 0.32, see = 1.4 }, shots = {
	{ t = 0, turn = 0.2, high = 0.42, look = 0.3, see = 0.74, on = 0 },
	{ t = 0.85, turn = 0.12, high = 0.36, look = 0.28, see = 0.8, on = 0 },
	{ t = 1.4, turn = 0.02, high = 0.18, look = 0.42, see = 1.35, side = 0.22 },
	{ t = 2.55, turn = -0.04, high = 0.16, look = 0.46, see = 1.32, side = 0.24 },
	{ t = 2.95, turn = 0.1, high = 0.12, look = 0.52, see = 1.46, side = 0.1 },
}, play = function(e: any): Move
	local h, leg = e.tall, e.size * 0.39
	local DROP, WAKE, SIP, BLOW = 0.86, 1.38, 1.72, 2.86
	local play = e:path({
		{ 0, 0, 0.4, y = 2.2, yaw = 0.45 },
		{ DROP, 0, 0.4, y = 2.6, yaw = 0.45 },
		{ DROP + 0.26, 0, 0, how = "fly", yaw = 0.7 },
		{ SIP, 0, 0, yaw = 1.0 },
		{ BLOW - 0.1, 0, 0, yaw = 1.0 },
		{ BLOW + 0.2, 0, 0, yaw = 1.0 },
		{ BLOW + 0.95, 0, 0, yaw = 0.05 },
	}, DROP, DROP + 0.34, { 0.02, 0.5, e.cub * 1.3 })
	-- Сон висит над хоботом: шесть комков сахарной ваты, от мелкого у хобота до большого. Уходят в хобот по одному. Комок слеплен из трёх шаров, иначе похож на воздушный шарик.
	local puffs: { { any } } = {}
	for i, one in { { -0.26, -0.03, 0.12 }, { 0.27, 0, 0.13 }, { -0.14, 0.1, 0.17 }, { 0.17, 0.12, 0.15 }, { -0.09, -0.03, 0.2 }, { 0.09, 0.02, 0.22 } } do
		for j = 1, 3 do
			local k = h * one[3] * ({ 1, 0.8, 0.66 })[j]
			local off = V3(({ 0, 0.55, -0.6 })[j], ({ 0, 0.3, 0.12 })[j], ({ 0, -0.35, 0.3 })[j]) * h * one[3]
			local tint = math.clamp(0.35 + one[2] * 4 + ({ 0, 0.35, 0.2 })[j], 0, 1)
			table.insert(puffs, { e:ball(V3(k, k, k), AWAY, c("FFA9D6"):Lerp(c("FFF4FB"), tint)), V3(one[1] * h, one[2] * h, (i % 3 - 1) * h * 0.05), SIP + 0.16 + (i - 1) * 0.125, k, off })
		end
	end
	local bubble = e:orb("bubble", WHITE, 0.1)
	e:act_("sneeze", BLOW - 0.52, 0.95, 0.55)
	e:pose({
		{ 0, { shut = 1, lift = -0.1 } },
		{ DROP + 0.26, { shut = 1, lift = -0.12 } },
		{ DROP + 0.34, { shut = 1, lift = -0.8 * leg / h, neck = -0.3, ears = -0.6, tail = 0.5 } },
		{ WAKE - 0.1, { shut = 1, lift = -0.55 * leg / h, neck = -0.2 } },
		{ WAKE + 0.05, { shut = 1, lift = -0.4 * leg / h, neck = 0.05, ears = 0.5 } },
		{ WAKE + 0.12, { shut = 0, lift = -0.35 * leg / h, neck = 0.1, ears = 0.6 } },
		{ SIP + 0.05, { neck = 0.12, head = 0.12, ears = 0.5, F = { 0, 0, 0 } } },
		{ SIP + 0.22, { neck = 0.02, head = -0.05, slide = -0.05, pitch = -0.05, chest = -0.08, ears = -0.3, lift = -0.03 } },
		{ SIP + 0.5, { neck = 0.14, head = 0.04, slide = 0.0, pitch = 0.02, chest = 0.05, ears = 0.5 } },
		{ SIP + 0.62, { neck = 0.12, head = 0, slide = -0.01, pitch = 0, chest = 0.02, ears = 0.1 } },
		{ SIP + 0.78, { neck = 0.24, head = 0.08, slide = 0.03, pitch = 0.06, chest = 0.1, ears = 0.5 } },
		{ SIP + 0.95, { neck = 0.3, head = 0.12, slide = 0.05, pitch = 0.09, chest = 0.12, ears = 0.2, tail = 0.4 } },
		{ BLOW - 0.06, { neck = 0.35, head = 0.2, slide = 0.07, pitch = 0.1, chest = 0.16, shut = 1, tail = 0.6 } },
		{ BLOW + 0.12, { neck = 0.25, head = 0.35, slide = -0.05, pitch = 0.02, jaw = -0.7, tail = 0.3 } },
		{ BLOW + 0.5, { neck = 0.12, head = 0.15, jaw = -0.4 } },
		{ 3.9, {} },
	})
	e:cue(DROP, function()
		e:shatter()
	end)
	e:cue(DROP + 0.26, function()
		e:slam(V3(0, 0, 0), 0.5)
		e:puff_(V3(0, 0, 0), 9, 3, 16)
	end)
	e:cue(WAKE, function()
		e:boom(0, "click", 0.8)
	end)
	e:cue(SIP + 0.2, function()
		e:boom(0.2, "boost", 1.5)
	end)
	e:cue(BLOW, function()
		e:boom(1.1, "zone", 1.5)
		local tip = e.stage * CF(bone(e, "Trunk5"))
		Fx.burst(tip, 24, { color = c("FFD23F"), color2 = c("FFE88A"), size = h * 0.16, life = 1.2, speed = h * 1.7, gravity = 14, tex = Art.star, glow = 0.35 })
		Fx.burst(tip, 22, { color = c("FF9AD0"), color2 = WHITE, size = h * 0.06, life = 1.2, speed = h * 2, gravity = 14, tex = Art.glow, glow = 1 })
		e:gust(V3(0, 0, 0), 0.4)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local extra = e.body.extra
		-- Хобот: висит через край, ищет, тянется, втягивает волной и трубит вверх.
		local seek = hump(t, WAKE - 0.25, WAKE, SIP, SIP + 0.2)
		local reach = hump(t, SIP - 0.05, SIP + 0.25, SIP + 0.95, BLOW - 0.05)
		local up = hump(t, BLOW - 0.1, BLOW + 0.03, BLOW + 0.4, BLOW + 0.9)
		local hang = 1 - soft(t, WAKE - 0.4, WAKE - 0.1)
		for i = 1, 5 do
			local gulp = 0.16 * sin(t * 26 - i * 1.3) * hump(t, SIP + 0.25, SIP + 0.4, SIP + 0.9, SIP + 1)
			extra[if i == 1 then "Trunk" else "Trunk" .. i] = {
				-0.16 * hang + seek * (0.16 + 0.12 * sin(t * 13 - i)) + reach * (if i == 1 then 0.3 else 0.12) + up * (if i == 1 then 0.75 else 0.3) + gulp,
				seek * 0.22 * sin(t * 11 - i * 0.7),
				0,
			}
		end
		local tip = bone(e, "Trunk5")
		-- Пузырь сна дышит у хобота и лопается вместе с яйцом.
		local puff = if t < DROP then soft(t, 0.1, 0.3) * (0.62 + 0.38 * sin(t * 8 - 1.2)) else 0
		e:puff(bubble, 0.05 + h * 0.13 * puff)
		e:put(bubble, CF(tip + V3(0, h * 0.05 * puff, -0.6)))
		-- Вата спускается к хоботу и уходит в него, комок за комком.
		local yaw = 1
		local base = V3(-sin(yaw), 0, -cos(yaw)) * h * 0.9 + V3(0, h * (0.64 + 0.7 * (1 - soft(t, 0.6, SIP - 0.1)) + 0.015 * sin(t * 5)), 0)
		for _, p in puffs do
			local u = ramp(t, p[3], p[3] + 0.27)
			if u >= 1 or t < 0.6 then
				e:put(p[1], AWAY)
			else
				-- Сначала вздрогнул, потом сорвался и сжался у самого хобота.
				local v = u * u * (1.35 * u - 0.35)
				local less = 1 - 0.72 * u ^ 3
				local k = p[4] * less * (1 + 0.03 * sin(t * 6 + p[4] * 9))
				p[1].Size = V3(k, k, k)
				local spot: Vector3 = (base + p[2]):Lerp(tip, v) + p[5] * less
				e:put(p[1], CF(spot))
			end
		end
		return at, if t < DROP + 0.3 then "sleep" else mood, speed
	end
end }

-- Прибой. Вылетел дугой, обошёл сцену виражом и мчит над самым полом: концы крыльев режут сахар. Осадил себя на дыбы, крылья настежь.
E.candy_hippocampus = { time = 3.7, hero = { turn = 0.4, high = 0.2, look = 0.39, see = 1.42 }, shots = {
	{ t = 0, turn = 0.05, high = 0.2, look = 0.62, see = 1.7, on = 0.7 },
	{ t = 0.5, turn = 0, high = 0.16, look = 0.6, see = 1.6, on = 0.8 },
	-- Камера уходит влево: голова на бреющем пролёте видна на небе, бирюзовый кекс остаётся в стороне.
	{ t = 1.15, turn = 0.24, high = 0.12, look = 0.46, see = 1.5, on = 0.85, side = -0.08 },
	{ t = 1.7, turn = 0.42, high = 0.06, look = 0.44, see = 1.36, on = 0.9, side = -0.12 },
	{ t = 2.2, turn = 0.42, high = 0.05, look = 0.5, see = 1.34, on = 0.95, side = -0.08 },
	{ t = 2.75, turn = 0.38, high = 0.05, look = 0.52, see = 1.36 },
}, play = function(e: any): Move
	local h, w = e.tall, e.wide
	local size = grow(e, { { 0, 1, 0.5 } })
	local STOP, DOWN = 2.16, 2.86
	-- Весь круг мордой к зрителю: вверх вправо, разворот через камеру, бреющий пролёт влево.
	local fly = soar(e, {
		{ 0, V3(0, h * 0.02, 0), 1.4, 0.5 },
		{ 0.38, V3(-h * 0.42, h * 0.15, h * 0.12), 1.4, 0 },
		{ 0.7, V3(-h * 0.68, h * 0.28, 0), 0.7, 0 },
		{ 0.96, V3(-h * 0.66, h * 0.3, -h * 0.26), 0, 0 },
		{ 1.22, V3(-h * 0.42, h * 0.22, -h * 0.42), -0.8, 0 },
		{ 1.5, V3(-h * 0.1, h * 0.13, -h * 0.38), -1.3, 0 },
		{ 1.78, V3(h * 0.1, h * 0.07, -h * 0.26), -1.5, 0 },
		{ STOP, V3(h * 0.18, h * 0.05, -h * 0.08), -1.25, 0.8 },
		{ 2.5, V3(h * 0.12, h * 0.2, 0), -1.05, 1 },
		{ DOWN, V3(0, -h * 0.02, 0), -0.6, 1 },
		{ 3.5, V3(0, -h * 0.03, 0), 0, 1 },
	}, 0.2, h * 0.35)
	e:pose({
		{ 0, { fold = 1, neck = -0.4, head = -0.2, tail = -0.5 } },
		{ 0.18, { fold = 0.2, spread = 1, beat = 0.6, neck = -0.5, head = 0.1, tail = -0.6 } },
		{ 0.6, { neck = -0.35, head = 0.2, tail = -0.7, spread = 1 } },
		{ 1.2, { neck = -0.2, head = 0.1, tail = -0.7, spread = 1 } },
		-- Над полом голова поднята: силуэт читается на небе, а не на кексе.
		{ 1.6, { neck = 0.32, head = -0.05, tail = -0.8, spread = 1, beat = -0.3 } },
		{ 2.0, { neck = 0.3, head = -0.1, tail = -0.5, spread = 1, beat = -0.3 } },
		{ STOP + 0.16, { pitch = 0.42, neck = 0, head = -0.25, tail = 0.4, spread = 1, beat = 0.9, jaw = -0.5, flash = 1 } },
		{ 2.6, { pitch = 0.36, neck = 0.05, head = -0.12, tail = 0.35, spread = 1, beat = 0.95, jaw = -0.7, flash = 1 } },
		{ DOWN - 0.02, { pitch = 0.1, neck = -0.1, head = 0, spread = 1, beat = -0.7, tail = -0.2 } },
		{ 3.2, { spread = 0.8, beat = 0.3 } },
		{ 3.9, { spread = 0.6, beat = 0.2 } },
		{ 4.8, {} },
	})
	e:act_("shake", 2.95, 0.7, 0.55)
	e:cue(0.02, function()
		e:boom(1, "jump", 0.8)
	end)
	e:cue(0.4, function()
		e:boom(0.2, "boost", 1.1)
	end)
	e:cue(1.4, function()
		e:boom(0.4, "nitro", 1.1)
	end)
	-- Борозды сахара от концов крыльев.
	for i = 0, 6 do
		e:cue(1.6 + i * 0.08, function()
			local p = e.here
			for k = -1, 1, 2 do
				e:spray(V3(p.X - h * 0.1, 0, p.Z + k * w * 0.3), V3(-10, 0, k * 8), if i % 2 == 0 then 3 else 2, 1.1)
			end
			if i % 2 == 0 then
				e:puff_(V3(p.X - h * 0.15, 0, p.Z), 6, 2.4, 12, WHITE)
			end
		end)
	end
	e:cue(STOP + 0.12, function()
		e:boom(1.3, "wild", 1.2)
		e:gust(V3(-h, 0, 0), 0.7)
		e:flash(c("FFE1F2"))
	end)
	e:cue(DOWN, function()
		e:slam(V3(0, 0, 0), 0.6, "boost")
	end)
	return function(t: number, dt: number): ...any
		size(t)
		local at, v = fly(t, dt)
		return pose_(e, t, at, if t < 1.5 and v > 4 then "run" else "idle", 40)
	end
end }

-- Король без короны. Щупальца бьют о пол, с каждым ударом он больше. Открывает глаза, взмывает, рушится, и корона падает на своё место.
E.candy_kraken = { time = 4.8, hero = { turn = 0.36, high = 0.14, look = 0.35, see = 1.48 }, shots = {
	{ t = 0, turn = 0.1, high = 0.1, look = 0.2, see = 0.66, on = 0.5 },
	{ t = 1.55, turn = -0.1, high = 0.05, look = 0.38, see = 1.12 },
	-- Глаза.
	{ t = 1.75, turn = 0.06, high = 0.3, look = 0.05, see = 0.62, node = "Head", fov = 34, cut = true },
	{ t = 2.6, turn = -0.02, high = 0.26, look = 0.04, see = 0.5, node = "Head", fov = 34 },
	-- Взлёт и обвал: камера у пола.
	{ t = 2.65, turn = 0.2, high = 0.06, look = 0.42, see = 1.3, on = 0.2, cut = true },
	{ t = 3.3, turn = 0.2, high = 0.14, look = 0.44, see = 1.62, on = 0.45 },
	{ t = 3.72, turn = 0.24, high = 0.08, look = 0.4, see = 1.36, on = 0.5 },
	{ t = 4.3, turn = 0.3, high = 0.08, look = 0.42, see = 1.42 },
}, play = function(e: any): Move
	local h = e.tall
	local pink, deep = c("FF8AC4"), c("B0246E")
	e.world.want, e.world.light = 0.22, 0.3
	local HIT = { 0.34, 0.68, 1.02, 1.4 }
	local JET, FALL, DING = 2.95, 3.72, 4.34
	local size = grow(e, { { 0, 0.4, 0.3 }, { HIT[1], 0.54, 0.22 }, { HIT[2], 0.68, 0.22 }, { HIT[3], 0.82, 0.22 }, { HIT[4], 1, 0.3 } })
	-- Щупальца: корень и два звена, ось подъёма у каждого своя.
	local arms = {}
	for i, name in { "TentAL", "TentAR", "TentBL", "TentBR", "TentCL", "TentCR", "TentDL", "TentDR" } do
		local one, two = e.rig.nodes[e.rig.index[name]].home, e.rig.nodes[e.rig.index[name .. "3"]].home
		local d = V3(two.X - one.X, 0, two.Z - one.Z).Unit
		arms[i] = { name = name, axis = V3(-d.Z, 0, d.X), high = two.Y > one.Y }
	end
	local ORDER = { { 3 }, { 4 }, { 1, 2 }, { 3, 4 } } -- чем бьёт: два больших по очереди, передние, оба больших разом
	for i, at in HIT do
		e:cue(at, function()
			for _, k in ORDER[i] do
				local p = bone(e, arms[k].name .. "3")
				e:slam(V3(p.X, 0, p.Z), 0.4 + 0.12 * i, if i % 2 == 0 then "smash" else "land")
			end
			e:boom(0.8 + 0.4 * i)
			e.world.want = 0.3
		end)
		e:cue(at + 0.1, function()
			e.world.want = 0.16
		end)
	end
	e:cue(2.02, function()
		e:boom(0.4, "caught", 0.6)
	end)
	e:cue(JET, function()
		e:slam(V3(0, 0, 0), 0.9, "jump")
		e:puff_(V3(0, 2, 0), 12, h * 0.16, h * 0.7, pink)
	end)
	e:cue(FALL, function()
		e:slam(V3(0, 0, 0), 1.7, "crash")
		e:flash(c("FFC2E2"))
		e:boom(3.4, "smash", 0.7)
		e.world.want = 1
		for i = 1, 3 do
			local a = i / 3 * TAU
			e:puff_(V3(sin(a) * h * 0.45, 0, cos(a) * h * 0.45), 6, h * 0.12, 16, pink)
		end
	end)
	local cry = e:act_("roar", FALL + 0.14, 0.62, 0.12)
	e:cue(cry, function()
		e:boom(1.6, "roar", 0.75)
		e:gust(V3(0, 0, -4), 0.5)
	end)
	e:cue(DING, function()
		e:boom(0.7, "level", 1.2)
		local p = bone(e, "Crown")
		e:burst(p, 9, c("FFE27A"), 18, 0.5)
	end)
	e:pose({
		{ 0, { shut = 1, reach = -1.4, head = -0.3 } },
		{ 0.2, { shut = 1, reach = -0.2, head = -0.2 } },
		{ 1.4, { shut = 1, head = -0.12 } },
		{ 1.99, { shut = 1, head = -0.2, tilt = -0.12 } },
		{ 2.0, { shut = 0, head = -0.2, tilt = -0.12 } },
		{ 2.3, { head = 0.08, tilt = 0.1, flash = 1 } },
		{ 2.55, { head = 0.06, tilt = 0.06 } },
		{ JET - 0.06, { lift = -0.16, reach = 0.9, head = -0.15, pitch = -0.05 } },
		{ JET + 0.12, { lift = 0.05, reach = -1.8, head = 0.2, pitch = 0.1 } },
		{ 3.42, { reach = -0.9, head = -0.1 } },
		{ FALL - 0.03, { reach = 0.7, head = -0.2 } },
		{ FALL + 0.1, { reach = 0.1, head = -0.28, pitch = -0.08 } },
		{ FALL + 0.34, { head = 0.06, jaw = -0.45, flash = 1 } },
		{ DING - 0.12, { head = 0.1, jaw = -0.3, flash = 1 } },
		{ DING, { head = 0.08 } },
		{ DING + 0.1, { head = -0.24, shut = 1 } },
		{ DING + 0.34, { head = 0.06 } },
		{ 5.7, {} },
	})
	local eyes = e:glow(V3(0, h * 0.4, 0), c("52FFE0"), h * 0.7, 0)
	-- После обвала он на полу: нижние щупальца растеклись и держат тушу. Кости с их высотой над полом, когда щупальце лежит.
	local LIE: { [string]: number } = { TentAL2 = 1.2, TentAR2 = 1.2, TentAL3 = 1.5, TentAR3 = 1.5, TentCL2 = 2.1, TentCR2 = 2.1, TentCL3 = 2.7, TentCR3 = 2.7, TentDL2 = 1.5, TentDR2 = 1.5, TentDL3 = 2.1, TentDR3 = 2.1 }
	local sit = 0
	return function(t: number, dt: number): ...any
		size(t)
		-- Насколько туша осела: удар о пол, отдача, крик, корона придавила, пружина.
		local flat = 0.75 * soft(t, FALL - 0.05, FALL + 0.02) + 0.75 * hump(t, FALL - 0.03, FALL + 0.07, FALL + 0.1, FALL + 0.34) - 0.2 * hump(t, FALL + 0.2, FALL + 0.36, FALL + 0.4, FALL + 0.6)
			+ 0.6 * hump(t, DING - 0.01, DING + 0.08, DING + 0.1, DING + 0.28) - 0.25 * hump(t, DING + 0.14, DING + 0.3, DING + 0.32, DING + 0.55) + 0.06 * sin(t * 2.2) * soft(t, 4.6, 5.4)
		-- Взмах каждого щупальца: замах вверх, хлёст вниз, кончик опаздывает.
		for i, a in arms do
			local up, down = 0, 0
			local tipUp, tipDown = 0, 0
			for k, at in HIT do
				if table.find(ORDER[k], i) then
					up += hump(t, at - 0.3, at - 0.1, at - 0.08, at)
					down += hump(t, at - 0.06, at + 0.01, at + 0.12, at + 0.34)
					tipUp += hump(t, at - 0.24, at - 0.05, at - 0.03, at + 0.04)
					tipDown += hump(t, at - 0.02, at + 0.05, at + 0.14, at + 0.38)
				end
			end
			local v = a.axis * (if a.high then 0.3 * up - 1.5 * down else 1.2 * up - 0.4 * down)
			local w = a.axis * (if a.high then 0.4 * tipUp - 0.4 * tipDown else 0.8 * tipUp - 0.35 * tipDown)
			if not a.high then -- корень поднят, звено за ним лежит плашмя
				v += a.axis * 0.5 * flat
				w -= a.axis * 0.5 * flat
			end
			e.body.extra[a.name] = { v.X, 0, v.Z }
			e.body.extra[a.name .. "2"] = { w.X, 0, w.Z }
			local x = if a.high then w * 0.7 else w * 0.7 + a.axis * 0.35 * flat
			e.body.extra[a.name .. "3"] = { x.X, 0, x.Z }
		end
		-- Корона: улетела вместе со скорлупой, возвращается последней.
		local u = ramp(t, DING - 0.6, DING)
		local hop = arc(t, DING, DING + 0.16) * h * 0.03
		e.body.move.Crown = if t < DING - 0.6 then CF(0, 400, 0) elseif u < 1 then CF(0, h * 0.95 * (1 - u * u), 0) * A(0, 5 * (1 - u), 0.5 * (1 - u)) else CF(0, hop, 0)
		eyes.Parent.CFrame = e.rig:node("Head")
		eyes.Brightness = 2.4 * hump(t, 2.0, 2.12, 2.6, 3)
		local v = ramp(t, JET, FALL)
		local y = if v <= 0 or v >= 1 then 0 else h * 0.46 * (1 - (2 * v ^ 0.82 - 1) ^ 2)
		-- Вес: тело опускается, пока нижнее щупальце не ляжет на пол, и дальше держится за него.
		if t > FALL - 0.04 then
			local low = math.huge
			for name, up in LIE do
				low = math.min(low, bone(e, name).Y - up * h / 20)
			end
			-- Сажаю кость тела уже после пружин: поправка самого места раскачивала щупальца, и туша зависала над полом.
			sit = math.clamp(sit - (low + h * 0.012) * (1 - math.exp(-dt * 34)), -h * 0.36, h * 0.12)
			e.body.extra.Body, e.body.move.Body = { 0, 0, 0 }, CF(0, sit, 0)
		end
		local turn = 0.5 * (1 - soft(t, 0, 1.4)) + 0.04 * soft(t, FALL, 5)
		return pose_(e, t, CF(0, y, 0) * A(0, turn, 0), "idle", 0)
	end
end }

---------------------------------------------------------------------------
-- Лава
---------------------------------------------------------------------------

-- Запахло палёным. Голова у долгопята крутится, как у совы: повёл носом, обернулся назад, а там горит его хвост. Подпрыгнул, задул, гордо к зрителю, и хвост вспыхнул опять.
E.ember_tarsier = { time = 3.35, hero = { turn = 0.3, high = 0.34, look = 0.41, see = 1.7 }, shots = {
	{ t = 0, turn = 0.1, high = 0.3, look = 0.46, see = 1.5, on = 0.6 },
	{ t = 0.5, turn = 0.02, high = 0.36, look = 0.5, see = 1.36 },
	{ t = 1.36, turn = 0, high = 0.38, look = 0.52, see = 1.36 },
	{ t = 1.62, turn = 0.02, high = 0.32, look = 0.46, see = 1.5, on = 0.75 },
	{ t = 2.1, turn = 0.04, high = 0.34, look = 0.5, see = 1.24 },
	{ t = 2.75, turn = 0.1, high = 0.34, look = 0.58, see = 1.52 },
	{ t = 3.12, turn = 0.2, high = 0.34, look = 0.63, see = 1.62 },
}, play = function(e: any): Move
	local h = e.tall
	local far = h * 0.2
	local JUMP, DOWN, BLOW, FLARE = 1.42, 1.82, 2.24, 2.76
	local side = -1.2
	local play = e:path({
		{ 0, 0, 0, y = 0.6, yaw = -0.6 },
		{ 0.44, far, 0, how = "leap", high = h * 0.28, yaw = side, sink = 0.01, set = 0.2 },
		{ JUMP, far, 0, yaw = side },
		{ DOWN, far * 0.6, 0, how = "leap", high = h * 0.42, yaw = side, sink = 0.1, set = 0.18 },
		{ FLARE + 0.05, far * 0.6, 0, yaw = side },
		{ FLARE + 0.6, 0, 0, yaw = -0.1 },
	}, 0, 0.36)
	-- look 1.2 к зрителю, дальше к хвосту голову доворачивает back.
	e:pose({
		{ 0, { arms = 1.6, jaw = -0.3 } },
		{ 0.4, { arms = 1.1, look = 0.9 } },
		{ 0.56, { look = 1.1 } },
		{ 0.64, { look = 1.15, head = 0.3, neck = 0.1, ears = 0.4 } },
		{ 0.72, { look = 1.15, head = 0.1, ears = 0.3 } },
		{ 0.82, { look = 1.2, head = 0.36, ears = 0.5, tilt = -0.15 } },
		{ 0.92, { look = 1.2, head = 0.12, ears = 0.2 } },
		{ 1.12, { look = 1.2, chestY = 0.3, head = 0.05, ears = 0.4 } },
		{ JUMP - 0.1, { look = 1.2, chestY = 0.3, ears = 1, head = 0.1, arms = 0.3 } },
		{ JUMP + 0.08, { look = 1.1, arms = 2, jaw = -0.95, ears = -1, tail = 0.4 } },
		{ DOWN - 0.08, { look = 1.1, arms = 2.2, jaw = -0.95, ears = 0.6, tail = 0.2 } },
		{ DOWN + 0.12, { look = 1.2, chestY = 0.3, arms = 0.6 } },
		{ BLOW - 0.05, { look = 1.2, chestY = 0.35, head = 0.32, chest = 0.2, arms = 0.8, jaw = -0.3, lift = 0.03 } },
		{ BLOW + 0.06, { look = 1.2, chestY = 0.45, head = -0.2, chest = -0.1, arms = 0.4, jaw = -0.3, shut = 1 } },
		{ BLOW + 0.22, { look = 1.2, chestY = 0.4, head = -0.12, jaw = -0.2, shut = 1 } },
		{ BLOW + 0.34, { look = 1.2, chestY = 0.1, head = 0.1, ears = 0.3 } },
		{ FLARE - 0.02, { look = 1.15, head = 0.2, ears = 0.3, lift = 0.02, shut = 1, arms = 0.2 } },
		{ FLARE + 0.08, { look = 1.0, lift = 0.06, ears = 1.2, arms = 1.2, head = 0.1, tail = 0.3, shut = 0 } },
		{ 3.12, { look = 0.4, ears = -0.5, tilt = 0.3, lift = -0.02, arms = 0.5, jaw = -0.3 } },
		{ 3.8, { ears = -0.2, tilt = 0.25, arms = 0.2 } },
		{ 4.3, {} },
	})
	local function tip(): Vector3
		return (e.stage:Inverse() * e.rig:node("Tail4") * CF(0, h * 0.3, h * 0.03)).Position
	end
	local flame = fire(e, 9, h * 0.13)
	local light = e:glow(V3(0, 3, 0), c("FF8A2E"), 22, 0)
	e:cue(0.44, function()
		local p = e.here
		e:puff_(V3(p.X, 0, p.Z), 7, 2, 11)
		e:boom(0.4, "land", 1.4)
	end)
	for i, at in { 0.6, 0.8 } do
		e:cue(at, function()
			Sound.play("near", 1.7 + i * 0.1, 0.4)
		end)
	end
	e:cue(JUMP, function()
		e:boom(0.4, "jump", 1.5)
		Sound.voice(e.rig.id, "call", nil, 0.6)
	end)
	e:cue(DOWN, function()
		e:puff_(V3(0, 0, 0), 9, 2.2, 13)
		e:boom(0.6, "land", 1.3)
		e:gust(V3(0, 0, 0), 0.2)
	end)
	e:cue(BLOW, function()
		e:boom(0.1, "boost", 1.8)
	end)
	e:cue(BLOW + 0.16, function()
		e:puff_(tip(), 9, 2.6, 9, c("E8DCE0"))
	end)
	e:cue(FLARE, function()
		e:boom(0.8, "nitro", 1.6)
		e:burst(tip(), 7, c("FF9A2E"), 16, 0.4)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local power = 0.55 * soft(t, 0.3, 0.7) + 0.6 * soft(t, 0.8, 1.35)
		if t > BLOW then
			power *= 1 - soft(t, BLOW + 0.04, BLOW + 0.2)
			power += 1.7 * pop(t, FLARE, FLARE + 0.2) * (1 - 0.4 * soft(t, 3.1, 3.7))
		end
		power *= 1 - soft(t, 4.4, 5)
		flame(tip() + V3(0, h * 0.03, 0), V3(0, 1, 0), power, t)
		-- Доворот головы назад, к хвосту.
		e.body.extra.Head = { 0, 1.25 * (hump(t, 0.98, 1.24, JUMP, JUMP + 0.14) + hump(t, DOWN - 0.04, DOWN + 0.14, BLOW + 0.24, BLOW + 0.4)), 0 }
		light.Parent.CFrame = e.rig:node("Tail4")
		light.Brightness = 1.4 * power
		return at, mood, speed
	end
end }

-- Вепрь. Выскочил мордой к зрителю, упёрся копытами и отъехал юзом для разгона, роет копытом, пар из ноздрей, разгон в экран и юз: рыло в шаге от зрителя.
E.lava_babirusa = { time = 3.45, hero = { turn = 0.44, high = 0.14, look = 0.32, see = 1.4 }, shots = {
	{ t = 0, turn = 0.05, high = 0.12, look = 0.5, see = 1.55, on = 0.6 },
	{ t = 0.4, turn = 0.1, high = 0.08, look = 0.4, see = 1.36, on = 0.75 },
	{ t = 0.75, turn = 0.1, high = 0.08, look = 0.36, see = 1.14, on = 0.95 },
	{ t = 1.1, turn = 0.1, high = 0.12, look = 0.36, see = 1.02, on = 1 },
	{ t = 1.56, turn = 0.06, high = 0.1, look = 0.36, see = 0.94, on = 0.95 },
	{ t = 1.86, turn = 0.05, high = 0.06, look = 0.38, see = 1.16, on = 0.45 },
	{ t = 2.1, turn = 0.04, high = 0.05, look = 0.4, see = 1.16, on = 0.45 },
	{ t = 2.45, turn = 0.02, high = 0.07, look = 0.42, see = 1.12, on = 1 },
	{ t = 2.85, turn = 0.06, high = 0.08, look = 0.42, see = 1.14, on = 1 },
}, play = function(e: any): Move
	local h, far = e.tall, e.R * 0.8
	e.world.want = 0.42
	sparse(e, 0.3)
	local foot = e.body.onFoot
	e.body.onFoot = function(name: string, at: Vector3, power: number)
		if e.t > 0.6 then -- на посадке пыль ставит сцена: низкая и редкая
			foot(name, at, power)
		end
	end
	local GO, BRAKE, STILL = 1.62, 2.02, 2.42
	local play = e:path({
		{ 0, 0, 0, y = 0.8, yaw = 0.6 },
		-- Приземляется перед дымом от скорлупы, а не за ним.
		{ 0.38, -h * 0.22, -h * 0.1, how = "leap", high = h * 0.18, yaw = 0.7, sink = 0.01, set = 0.2 },
		{ 0.94, 0, far, how = "slide", yaw = 0.32 },
		{ GO, 0, far + h * 0.03, yaw = 0 },
		{ BRAKE, 0, h * 0.34, how = "run", yaw = 0 },
		{ STILL, 0, 0, how = "slide", yaw = 0 },
		{ 3.0, 0, 0, yaw = 0 },
		{ 3.7, 0, 0, yaw = 0.1 },
	}, 0, 0.4)
	local function hoof(t: number, k: number): { any }
		return { t, { FR = { 0.42 * k, -0.35 * k, -0.6 * k }, lift = -0.05, neck = -0.28, head = 0.04, pitch = -0.05, ears = -0.6, tail = 0.5 } }
	end
	local function drag(t: number): { any }
		return { t, { FR = { 0.05, 0.42, -0.5 }, lift = -0.07, neck = -0.34, head = 0.0, pitch = -0.07, slide = -0.02, ears = -0.7, tail = 0.5 } }
	end
	e:pose({
		{ 0, { neck = 0.1, jaw = -0.5, F = { 0.2, 0.3, 0.3 } } },
		{ 0.2, { neck = 0.15, head = 0.05, jaw = -0.6, look = -0.2 } },
		-- Юз: голова уже у зрителя, грудь за ней, круп доезжает последним.
		{ 0.44, { lift = -0.05, neck = 0, look = -0.12, chestY = -0.06, pitch = 0.05, tail = 0.5 } },
		{ 0.7, { lift = -0.08, neck = -0.1, look = -0.2, chestY = -0.08, roll = 0.06, pitch = 0.05, tail = 0.6 } },
		{ 0.94, { lift = -0.05, neck = -0.2, look = -0.12, roll = -0.02 } },
		hoof(1.1, 1),
		drag(1.22),
		hoof(1.34, 1),
		drag(1.46),
		{ GO - 0.02, { lift = -0.11, slide = 0.09, neck = -0.4, head = 0.12, pitch = -0.06, ears = -1, tail = 0.8 } },
		{ GO + 0.14, { neck = -0.42, head = 0.02, pitch = -0.06, ears = -1 } },
		{ BRAKE, { neck = -0.4, head = 0.04, ears = -1 } },
		{ BRAKE + 0.14, { lift = -0.12, pitch = 0.13, hinge = -1, neck = -0.1, head = -0.05, tail = 0.6 } },
		{ STILL, { lift = -0.08, pitch = -0.1, hinge = 1, neck = -0.25, head = 0.12, ears = -0.5 } },
		{ STILL + 0.2, { neck = -0.12, head = 0.1 } },
		{ 2.76, { neck = 0.2, head = 0.05, chest = 0.08, pitch = 0.04, slide = 0.04, jaw = -0.1 } },
		{ 2.9, { neck = -0.2, head = 0.22, slide = -0.05, jaw = -0.7, flash = 1, ears = -0.8 } },
		{ 3.2, { neck = 0.05, head = 0.1, jaw = -0.2, look = 0.12 } },
		-- Голова вполоборота: бивень не закрывает глаз.
		{ 3.7, { look = 0.24 } },
		{ 5, { look = 0.2 } },
		{ 6, {} },
	})
	-- Пыль ниже колен: первый кадр после скорлупы принадлежит морде.
	e:cue(0.38, function()
		local p = e.here
		e:puff_(V3(p.X, 0, p.Z + h * 0.1), 3, 1.1, 10)
		e:gust(V3(p.X, 0, p.Z), 0.25)
		e:boom(0.8, "land", 0.9)
	end)
	for i = 0, 5 do
		e:cue(0.42 + i * 0.07, function()
			local p = e.here
			e:spray(V3(p.X + (if i % 2 == 0 then 1 else -1) * h * 0.12, 0, p.Z + h * 0.1), V3(if i % 2 == 0 then 6 else -6, 0, 11 - i), 2, 0.9)
			if i == 3 then
				e:puff_(V3(p.X, 0, p.Z + h * 0.15), 3, 1.2, 9)
			end
		end)
	end
	for i, at in { 1.2, 1.44 } do
		e:cue(at, function()
			local p = bone(e, "LegFR3")
			e:spray(V3(p.X, 0, p.Z), V3(-2, 0, 16), 5, 0.8)
			e:puff_(V3(p.X, 0, p.Z + 1), 4, 2.2, 10)
			if i == 1 then
				e:burst(V3(p.X, 0.4, p.Z), 3, c("FF9A2E"), 16, 0.35)
			end
			e:boom(0.5 + 0.2 * i, "step", 0.8)
		end)
	end
	-- Пар из ноздрей перед разгоном и рыло в рыло.
	-- Две короткие струи вниз и в стороны от рыла: морду пар не закрывает.
	local function steam(power: number)
		local head = e.stage:Inverse() * e.rig:node("Head")
		for s = -1, 1, 2 do
			local at = CFrame.lookAt(head * V3(s * h * 0.09, -h * 0.1, -h * 0.3), head * V3(s * h * 0.6, -h * 0.55, -h * 0.5))
			Fx.burst(e.stage * at * A(-pi / 2, 0, 0), math.ceil(5 * power), { color = WHITE, size = h * 0.045 * power, life = 0.45, speed = h * 1.5 * power, spread = 12, smoke = true, drag = 4, tex = Art.smoke })
		end
	end
	e:cue(1.56, function()
		steam(1)
		Sound.play("boost", 0.8, 0.5)
	end)
	-- Огненный след копыт: языки встают за ним и опадают.
	local flames = {}
	for i = 1, 20 do
		flames[i] = { e:shard(V3(1, 1, 1), AWAY, ({ c("FF5A1F"), c("FF9A2E"), c("FFE07A") })[i % 3 + 1], true), 0, V3(0, 0, 0) }
	end
	for i = 1, 20 do
		e:cue(GO + 0.05 + i * 0.026, function()
			local p = e.here
			flames[i][2], flames[i][3] = e.t, V3(p.X + (if i % 2 == 0 then 1 else -1) * h * (0.08 + 0.05 * rnd()), 0, p.Z + h * 0.12)
		end)
	end
	e:cue(GO, function()
		e:slam(V3(0, 0, far), 0.7, "nitro")
		e.world.want = 0.75
	end)
	for i = 0, 4 do
		e:cue(BRAKE + 0.02 + i * 0.07, function()
			local p = e.here
			e:spray(V3(p.X + (if i % 2 == 0 then 1 else -1) * h * 0.12, 0, p.Z - h * 0.2), V3(if i % 2 == 0 then 7 else -7, 0, -10), 3, 1.1)
			if i % 2 == 1 then
				e:puff_(V3(p.X, 0, p.Z - h * 0.12), 7, 3, 14)
			end
		end)
	end
	e:cue(BRAKE + 0.06, function()
		e:slam(V3(0, 0, h * 0.2), 0.9, "crash")
	end)
	e:cue(2.88, function()
		steam(1.5)
		e:boom(1, "roar", 1.35)
		e:gust(V3(0, 0, -4), 0.5)
		e.world.want = 1
	end)
	return function(t: number, dt: number): ...any
		for _, f in flames do
			local u = if f[2] > 0 then (t - f[2]) / 0.9 else 1
			if u >= 1 then
				e:put(f[1], AWAY)
			else
				local k = h * 0.24 * sin(math.min(1, u * 2.4 + 0.1) * pi / 2) * (1 - u) * (1 + 0.15 * sin(t * 24 + f[3].X * 9))
				f[1].Size = V3(k * 0.36 + 0.05, k + 0.05, k * 0.36 + 0.05)
				e:put(f[1], CF(f[3] + V3(0, k * 0.5, 0)) * A(0, t * 3 + f[3].X, 0.1 * sin(t * 17 + f[3].Z)))
			end
		end
		return play(t, dt)
	end
end }

-- Сначала только когти: вонзились в пол и тащат его из темноты. Потом шея, выше и выше, крошечная голова, гребень вспыхнул: кукареку.
E.magma_therizino = { time = 4.05, hero = { turn = 0.4, high = 0.13, look = 0.34, see = 1.36 }, shots = {
	{ t = 0, turn = 0.05, high = 0.12, look = 0.82, see = 1.86, on = 0.7 },
	{ t = 0.32, turn = 0.03, high = 0.13, look = 0.55, see = 1.5, on = 0.7 },
	{ t = 0.66, turn = 0.0, high = 0.16, look = 0.26, see = 0.96, on = 0.7 },
	{ t = 1.35, turn = -0.12, high = 0.17, look = 0.31, see = 0.9, on = 0.6 },
	-- Камера поднимается вместе с шеей.
	{ t = 1.8, turn = -0.06, high = 0.14, look = 0.52, see = 1.04, on = 0.8 },
	{ t = 2.2, turn = 0.0, high = 0.1, look = 0.63, see = 1.06 },
	{ t = 2.65, turn = 0.12, high = 0.18, look = 0.68, see = 1.06 },
	{ t = 3.3, turn = 0.3, high = 0.1, look = 0.53, see = 1.32 },
}, play = function(e: any): Move
	local h = e.tall
	local leg = e.size * 0.34 / h
	local STAB, PULL, RISE, CREST, CROW = 0.5, 1.25, 1.45, 2.42, 2.62
	e.world.want, e.world.light = 0.2, 0.3
	local play = e:path({
		{ 0, 0, h * 0.1, y = 1, yaw = 0.2 },
		{ STAB, 0, h * 0.2, how = "leap", high = h * 0.06, yaw = 0, sink = 0.01, set = 0.3 },
		{ RISE, 0, h * 0.2, yaw = 0 },
		{ 2.2, 0, 0, yaw = 0.05 },
		{ 3.3, 0, 0, yaw = 0.22 },
		{ 3.9, 0, 0, yaw = 0.05 },
	}, 0, 0.42)
	e:pose({
		{ 0, { arms = 1.2, neck = -0.5, head = -0.2 } },
		{ 0.34, { arms = 2.3, neck = -0.5, head = 0.2, chest = 0.2, jaw = -0.5 } },
		{ STAB, { arms = 0.7, lift = -0.42 * leg, pitch = -0.3, neck = -0.7, head = 0.5, chest = -0.2 } },
		{ STAB + 0.08, { arms = -0.05, lift = -0.48 * leg, pitch = -0.34, neck = -0.74, head = 0.62, chest = -0.22 } },
		{ STAB + 0.24, { arms = -0.02, lift = -0.5 * leg, pitch = -0.34, neck = -0.75, head = 0.75, chest = -0.22 } },
		{ 0.98, { arms = -0.02, lift = -0.54 * leg, pitch = -0.34, neck = -0.8, head = 0.9, chest = -0.2, slide = 0.02, jaw = -0.25 } },
		{ PULL, { arms = -0.2, lift = -0.5 * leg, pitch = -0.28, neck = -0.8, head = 0.75, chest = -0.1, slide = 0.04 } },
		{ RISE, { arms = 0.25, lift = -0.5 * leg, pitch = -0.26, neck = -0.75, head = 0.65, look = 0.3, tilt = 0.15 } },
		{ 1.8, { arms = 0.2, lift = -0.2 * leg, pitch = -0.1, neck = -0.5, head = 0.45, look = -0.3, tilt = -0.1 } },
		{ 2.15, { arms = 0.2, lift = 0.02, neck = -0.05, head = 0.1, look = 0.35, tilt = 0.1 } },
		{ CREST - 0.05, { arms = 0.15, lift = 0.03, neck = 0.18, head = 0, look = 0 } },
		{ CREST + 0.08, { arms = 0.3, lift = 0.03, neck = 0.16, head = -0.12, look = -0.1 } },
		-- Кукареку: вдох с кивком, вытянулся в струну, дрожит, выдохнул.
		{ CROW - 0.02, { arms = 0.2, lift = -0.03, neck = -0.28, head = -0.18, chest = -0.05 } },
		{ CROW + 0.16, { arms = 0.9, lift = 0.05, neck = 0.14, head = 0.42, chest = 0.12, jaw = -0.95, flash = 1, tail = 0.4, F = { 0, 0, 0 } } },
		{ CROW + 0.62, { arms = 1.0, lift = 0.06, neck = 0.18, head = 0.48, chest = 0.14, jaw = -1, flash = 1, tail = 0.4 } },
		{ CROW + 0.84, { arms = 0.3, neck = 0, head = 0.1, jaw = -0.2 } },
		{ 3.8, { look = -0.35, chestY = -0.05 } },
		{ 5.2, {} },
	})
	local crow = CROW + 0.08
	e:cue(0.02, function()
		e:boom(0.6, "wild", 0.8)
	end)
	-- Борозды: рваная тёмная щель, внутри тонкий свет. Кусок появляется под когтем, пока коготь в полу, и остывает за секунду.
	local PIECES = 5
	local lines = {}
	for i = 1, 6 do
		local bits = {}
		for k = 1, PIECES do
			bits[k] = { dark = Make.wedge(V3(1, 1, 1), e.stage * AWAY, c("1C0E12"), e.props), hot = Make.wedge(V3(1, 1, 1), e.stage * AWAY, c("FF7A24"), e.props), wide = 0.75 + 0.45 * rnd(), born = nil :: number? }
			bits[k].hot.Material = Enum.Material.Neon
			bits[k].dark.CastShadow, bits[k].hot.CastShadow = false, false
		end
		lines[i] = { bits = bits, s = if i <= 3 then -1 else 1, k = (i - 1) % 3, from = nil :: Vector3?, last = nil :: Vector3? }
	end
	local function claw(s: number, k: number): Vector3
		local p = e.stage:Inverse() * e.rig:node(if s < 0 then "ArmL3" else "ArmR3") * V3(s * h * (0.03 + 0.07 * k), -h * 0.27, -h * 0.12)
		return p
	end
	e:cue(STAB + 0.12, function()
		e:boom(1.6, "crash", 0.9)
		e:gust(V3(0, 0, -4), 0.35)
		for s = -1, 1, 2 do
			local p = claw(s, 1)
			e:burst(V3(p.X, 0.3, p.Z), 6, c("FF9A2E"), 20, 0.4)
		end
	end)
	for i = 0, 3 do
		e:cue(STAB + 0.26 + i * 0.12, function()
			for s = -1, 1, 2 do
				local p = claw(s, 1)
				e:spray(V3(p.X, 0, p.Z), V3(s * 4, 0, 9), 2, 0.7)
			end
			Sound.play("crack", 0.6 + 0.05 * i, 0.7)
			e:boom(0.5)
		end)
	end
	e:cue(CREST, function()
		e:boom(0.8, "nitro", 1.2)
		e:flash(c("FFB45C"))
		e.world.want = 1
	end)
	e:cue(crow, function()
		e:boom(1.2, "roar", 1.6)
		e:gust(V3(0, 0, -2), 0.5)
	end)
	local flame = fire(e, 9, h * 0.066)
	local light = e:glow(V3(0, h * 0.6, 0), c("FF8A2E"), h * 1.2, 0)
	return function(t: number, dt: number): ...any
		for _, l in lines do
			local p = claw(l.s, l.k)
			if p.Y < 0.35 and t > STAB and t < PULL + 0.05 then
				local at = V3(p.X, 0, p.Z)
				local from = l.from or at
				l.from = from
				-- Кусок длиной в шаг ложится, когда коготь прошёл его.
				local step = h * 0.07
				local n = math.min(PIECES, 1 + math.floor((at - from).Magnitude / step))
				for k = 1, n do
					local bit = l.bits[k]
					if not bit.born then
						bit.born = t
						local was = l.last or at
						local way = if (at - was).Magnitude > 0.01 then (at - was).Unit else V3(0, 0, 1)
						local long = step * 1.7
						-- Клин лежит на боку, узким концом вперёд, через один зеркально: край рваный.
						local turn = CFrame.lookAt(at, at + way) * A(0, 0.16 * (if k % 2 == 0 then 1 else -1), if k % 2 == 0 then pi / 2 else -pi / 2)
						bit.dark.Size, bit.hot.Size = V3(0.06, bit.wide * (if k == 1 then 0.7 else 1), long), V3(0.06, 0.24, long * 0.8)
						e:put(bit.dark, turn + V3(0, 0.05, 0))
						e:put(bit.hot, turn + V3(0, 0.09, 0))
						l.last = at
					end
				end
			end
			for _, bit in l.bits do
				if bit.born then
					local u = ramp(t, bit.born + 0.15, bit.born + 1.15)
					bit.hot.Color = c("FF8A2E"):Lerp(c("3A1210"), u)
					if u >= 1 then
						e:put(bit.hot, AWAY)
					end
				end
			end
		end
		-- Гребень: лежал, встал дыбом и загорелся.
		local flare = pop(t, CREST, CREST + 0.22)
		e.body.extra.Crest = { 0.75 * (1 - flare), 0, 0 }
		local head = bone(e, "Crest")
		flame(head + V3(0, h * 0.02, h * 0.06), V3(0, 1, 0.55), 1.1 * hump(t, CREST, CREST + 0.1, 3.3, 3.9), t)
		light.Parent.CFrame = e.stage * CF(head)
		light.Brightness = 2.2 * hump(t, CREST, CREST + 0.1, 3.2, 4)
		-- Когти на крике расходятся в стороны.
		local open = hump(t, CROW, CROW + 0.25, 3.3, 3.8)
		e.body.extra.ArmL1, e.body.extra.ArmR1 = { 0.3 * open, 0, -0.55 * open }, { 0.3 * open, 0, 0.55 * open }
		return play(t, dt)
	end
end }

-- Огонь внутри. Закрыт крыльями, во тьме один глаз. Вдох: угли со всей сцены летят в пасть, темнеет. Удержал. И столб огня в небо, крылья настежь.
E.inferno_dragon = { time = 5.05, hero = { turn = 0.34, high = 0.09, look = 0.36, see = 1.38 }, shots = {
	{ t = 0, turn = 0.3, high = 0.06, look = 0.26, see = 0.95, on = 0.6 },
	{ t = 0.95, turn = 0.2, high = 0.05, look = 0.28, see = 0.82, on = 1 },
	-- Глаз и пасть.
	{ t = 1.0, turn = 0.55, high = 0.34, look = -0.01, see = 0.42, node = "Head", fov = 34, cut = true },
	{ t = 2.2, turn = 0.38, high = 0.4, look = -0.02, see = 0.36, node = "Head", fov = 34 },
	-- Столб огня: камера у лап.
	{ t = 2.32, turn = 0.02, high = 0.2, look = 0.48, see = 0.72, side = 0.1, cut = true },
	{ t = 2.7, turn = 0.02, high = 0.08, look = 0.6, see = 1.14, side = 0.14 },
	{ t = 3.3, turn = 0.1, high = 0.06, look = 0.63, see = 1.3, side = 0.14 },
	{ t = 4.0, turn = 0.26, high = 0.06, look = 0.46, see = 1.34, side = 0.02 },
}, play = function(e: any): Move
	local h = e.tall
	local leg = 0.13
	local INHALE, HOLD, BLOW, OVER, BEAT = 1.2, 2.08, 2.36, 3.45, 3.86
	e.world.want, e.world.light = 0.22, 0.3
	local play = e:path({
		{ 0, 0, 0, y = 0.6, yaw = 0.55 },
		{ 0.34, 0, h * 0.06, how = "leap", high = h * 0.08, yaw = 0.45, sink = 0.01, set = 0.4 },
		{ 1.6, 0, h * 0.06, yaw = 0.6 },
		{ 2.2, 0, h * 0.06, yaw = 0.95 },
		{ OVER, 0, h * 0.06, yaw = 1.0 },
		{ BEAT + 0.35, 0, 0, yaw = 0.25 },
		{ 5, 0, 0, yaw = 0 },
	}, 0, 0.45)
	e:pose({
		{ 0, { fold = 1.2, beat = -0.6, neck = -0.8, head = -0.3, lift = -leg * 0.8, shut = 1 } },
		{ 0.5, { fold = 1.2, beat = -0.7, neck = -0.85, head = -0.2, lift = -leg * 0.9, pitch = -0.12, shut = 1 } },
		{ 0.95, { fold = 1.1, beat = -0.7, neck = -0.7, head = -0.1, lift = -leg * 0.75, pitch = -0.1, shut = 1 } },
		{ 1.12, { fold = 1.1, beat = -0.7, neck = -0.62, head = 0, lift = -leg * 0.7, pitch = -0.08, look = 0.1 } },
		{ INHALE + 0.1, { fold = 1.0, beat = -0.6, neck = -0.5, head = 0.05, lift = -leg * 0.6, jaw = -0.45 } },
		{ HOLD, { fold = 0.9, beat = -0.5, neck = 0.35, head = -0.25, lift = -leg * 0.7, chest = 0.2, slide = 0.07, jaw = -0.55, flash = 0.6 } },
		{ BLOW - 0.06, { fold = 0.9, beat = -0.5, neck = 0.4, head = -0.4, lift = -leg * 0.9, chest = 0.24, slide = 0.1, jaw = 0, shut = 1, flash = 1 } },
		{ BLOW + 0.1, { spread = 1, beat = 0.7, neck = 0.1, head = 0.34, lift = 0.02, chest = 0.1, pitch = 0.1, jaw = -1.1, flash = 1, tail = 0.2 } },
		{ 3.1, { spread = 1, beat = 0.85, neck = 0.16, head = 0.46, lift = 0.03, chest = 0.14, pitch = 0.12, jaw = -1.1, flash = 1, tail = 0.15 } },
		{ OVER, { spread = 1, beat = 0.7, neck = 0.16, head = 0.42, chest = 0.1, pitch = 0.08, jaw = -0.8, flash = 1 } },
		{ BEAT - 0.18, { spread = 1, beat = 0.95, neck = 0.15, head = 0.2, lift = 0.02, jaw = -0.3 } },
		{ BEAT, { spread = 1, beat = -0.75, neck = -0.2, head = 0.1, lift = -leg * 0.5, tail = 0.3 } },
		{ BEAT + 0.4, { spread = 1, beat = 0.3, neck = -0.1, head = 0.05 } },
		{ 5.0, { spread = 1, beat = 0.4, neck = 0, head = 0.02 } },
		{ 6.2, { spread = 0.4, beat = 0.1 } },
	})
	e:cue(0.34, function()
		e:slam(V3(0, 0, 0), 0.9, "land")
	end)
	e:cue(1.05, function()
		e:boom(0.3, "wild", 0.5)
	end)
	e:cue(INHALE, function()
		e:boom(0.5, "boost", 0.6)
		e.world.want = 0.1
	end)
	e:cue(HOLD, function()
		e.world.want = 0.05
	end)
	-- Угли, которые он втягивает.
	local sparks = {}
	for i = 1, 22 do
		local a = i * 2.4
		local d = h * (0.3 + 0.35 * rnd())
		sparks[i] = { e:orb("glow", if i % 3 == 0 then c("FFE07A") else c("FF8A3A"), 0.1), V3(cos(a) * d, sin(a) * d * 0.7, -h * (0.1 + 0.3 * rnd())), INHALE + (i / 22) * (HOLD - INHALE - 0.25), h * (0.01 + 0.008 * rnd()) }
	end
	-- Столб огня: пятна света и языки, все заведены заранее.
	local blobs, tongues, around = {}, {}, {}
	for i = 1, 20 do
		blobs[i] = e:orb("glow", ({ c("FF4A14"), c("FF8A1F"), c("FFD25A") })[i % 3 + 1], 0.1)
	end
	for i = 1, 56 do
		tongues[i] = e:shard(V3(1, 1, 1), AWAY, ({ c("E8401A"), c("FF6A1F"), c("FF9A2E"), c("FFD25A") })[i % 4 + 1], true)
		around[i] = rnd() * pi * 2 -- угол случайный: любой шаг по номеру сложил бы языки в одну спираль сбоку струи
	end
	local core = e:orb("glow", c("FFB04A"), 0.1)
	local light = e:glow(V3(0, h * 0.5, 0), c("FF8A2E"), h * 2, 0)
	e:cue(BLOW, function()
		e:slam(V3(0, 0, 0), 1.3, "nitro")
		e:boom(3, "roar", 0.62)
		e:flash(c("FFC46A"))
		e:gust(V3(0, 0, 0), 0.9)
		e.world.want = 1
	end)
	e:cue(2.9, function()
		e:boom(1.4)
		e:gust(V3(0, 0, 0), 0.5)
	end)
	-- Дым по краю струи и последний выдох.
	for i, at in { BLOW + 0.22, BLOW + 0.5, BLOW + 0.78, OVER - 0.02 } do
		e:cue(at, function()
			local jaw, way = bone(e, "Jaw"), (e.stage:Inverse() * e.rig:node("Head")).LookVector
			local last = i == 4
			Fx.burst(e.stage * CF(jaw + way * h * (if last then 0.08 else 0.2) + V3(0, 0, h * 0.04)), if last then 4 else 7, { color = c("9A7068"), color2 = c("5A4048"), size = h * (if last then 0.08 else 0.13), life = 1, speed = h * 0.3, gravity = -h * 0.12, glow = 0, smoke = true, drag = 1.5, tex = Art.smoke })
		end)
	end
	e:cue(BEAT, function()
		e:slam(V3(0, 0, 0), 1.4, "smash")
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		local jaw = e.stage:Inverse() * e.rig:node("Jaw")
		local head = e.stage:Inverse() * e.rig:node("Head")
		local way = head.LookVector
		local mouth = jaw.Position + way * h * 0.07
		for _, s in sparks do
			local u = ramp(t, s[3], s[3] + 0.42)
			if u <= 0 or u >= 1 then
				e:put(s[1], AWAY)
			else
				-- Искра плывёт дугой и у самой пасти срывается внутрь.
				e:puff(s[1], s[4] * sin(math.min(1, u * 4) * pi / 2))
				e:put(s[1], CF((head.Position + s[2]):Lerp(mouth, u * u) + V3(0, h * 0.05 * sin(u * pi), 0)))
			end
		end
		-- Жар в пасти растёт на вдохе и гаснет, когда он её закрыл.
		local heat = soft(t, INHALE + 0.2, HOLD) * (1 - 0.8 * soft(t, HOLD + 0.05, HOLD + 0.16))
		local blow = hump(t, BLOW, BLOW + 0.12, OVER - 0.25, OVER)
		if t > BLOW then
			heat = blow
		end
		e:puff(core, 0.05 + h * (0.12 * heat + 0.16 * blow) * (1 + 0.08 * sin(t * 40)))
		e:put(core, CF(mouth))
		local side = way:Cross(V3(0, 1, 0.01)).Unit
		local over = side:Cross(way)
		-- Конец: струя втягивается к пасти и тает там, отдельного огня в небе нет.
		local left = 1 - soft(t, OVER - 0.36, OVER)
		if t > OVER + 0.1 and #tongues > 0 then
			-- Погасло: сотня деталей пламени не ждёт конца сцены, за ней может идти ещё сцена ступени.
			for _, s in sparks do
				s[1]:Destroy()
			end
			for _, list in { blobs, tongues } do
				for _, p in list do
					p:Destroy()
				end
				table.clear(list)
			end
			table.clear(sparks)
		end
		for i, p in blobs do
			local u = (t * 1.9 + i / 20) % 1
			local on = soft(t - u * 0.5, BLOW - 0.02, BLOW + 0.06) * left ^ 0.6
			if on < 0.05 then
				e:put(p, AWAY)
			else
				e:puff(p, h * (0.1 + 0.55 * u) * on * (1 - 0.6 * soft(u, 0.75, 1)))
				e:put(p, CF(mouth + way * h * 1.15 * u ^ 0.85 * left + (side * sin(i * 2.4) + over * cos(i * 2.4)) * h * 0.06 * u + V3(0, h * 0.1 * u * u, 0)))
			end
		end
		for i, p in tongues do
			local u = (t * 2.3 + i * 0.618) % 1 -- золотое сечение: языки идут ровно, без сгустков
			local on = soft(t - u * 0.43, BLOW - 0.02, BLOW + 0.05) * left ^ 0.6
			local k = on * math.max(0, sin(math.min(1, u + 0.12) * pi)) ^ 0.7 * (0.75 + 0.12 * (i % 5)) * (1 - 0.35 * u)
			if k < 0.05 or k ~= k then
				e:put(p, AWAY)
			else
				local a = around[i] + t * 3
				local out = side * sin(a) + over * cos(a)
				local q = mouth + way * h * 1.1 * u * left + out * h * (0.012 + (0.08 + 0.03 * (i % 5)) * u) + V3(0, h * 0.08 * u * u, 0)
				-- Остриё у осколка на оси Y: кладу её по ходу струи, тупой конец остаётся в жару.
				p.Size = V3(h * 0.05 * k, h * 0.2 * k, h * 0.05 * k)
				e:put(p, CFrame.lookAt(q, q + way + out * 0.3) * A(-pi / 2, 0, 0) * A(0, a, 0))
			end
		end
		light.Parent.CFrame = e.stage * CF(mouth)
		light.Brightness = 1.6 * heat + 3.5 * blow
		return at, mood, speed
	end
end }

return E
