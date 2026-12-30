--!nonstrict
-- Ледяной фонтан с волчонком наверху: волчонок поворачивается, передразнивает и плюётся водой, лёд тает от тёплого дыхания, струя держит парящего. Кто с ним как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local Doll = require(script.Parent.Doll)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp
local ease, hill = Kit.ease, Kit.hill
local MOUTH = V3(0, 6.25, -1.15) -- пасть волчонка, оси вещи
local TOP, RIM, R = V3(0, 7.5, 0), 2.05, 4.4 -- макушка, высота борта, где у борта середина
local ICE, WET = "BFEBFF", "7CCBF7"
local CHIP = { color = Color3.fromHex("E6F8FF"), color2 = Color3.fromHex("A8DDF5"), speed = 9 } -- ледяная крошка

type Life = {
	turn: number?, -- с этой секунды волчонок смотрит на зверя
	away: number?, -- и отвернулся обратно
	hits: { { any } }?, -- { секунда, сила, куда? }: закачался
	tilt: ((number) -> number)?, -- склоняет голову
	puff: ((number) -> number)?, -- надулся: 0 обычный
	from: number,
}
-- Фонтан живой. Возвращает, где сейчас его точка (оси вещи -> сцена).
local function alive(k: any, b: any, o: Life): (number, Vector3) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local d = k.thing:VectorToObjectSpace(-away)
	local face = math.atan2(-d.X, -d.Z)
	local back = o.away or k.long - 0.7
	local function frame(t: number): CFrame
		local v = Vector3.zero
		for _, q in o.hits or {} do
			local u = t - q[1]
			if u > 0 and u < 3 then
				v += (q[3] or away) * (0.055 * q[2] * exp(-3 * u) * sin(15 * u))
			end
		end
		local far = v.Magnitude
		local bend = if far < 0.0005 then CFrame.identity else Bits.tilt(k, v.Unit, far, 4)
		local yaw = 0
		if o.turn then
			local u = (t - o.turn) / 0.45
			yaw = face * (ease(u) + (if u > 1 then 0.1 * exp(-6 * (u - 1)) * sin(12 * (u - 1)) else 0) - ease((t - back) / 0.6))
		end
		return bend * A(0, yaw, 0) * A(0, 0, if o.tilt then o.tilt(t) else 0)
	end
	local function size(t: number): Vector3
		local s = if o.puff then o.puff(t) else 0
		return V3(1 + 0.6 * s, 1 + s, 1 + 0.6 * s)
	end
	-- Первым шевелится он: булькнул, икнул каплей. На это зверь и подошёл.
	local hi = 0.36 - (k.lead or 0)
	local list = { hi }
	if o.from - hi > 1.4 then
		table.insert(list, 0.5 * (hi + o.from) - 0.1) -- ждать долго: икнул ещё раз
	end
	local function burp(t: number): number
		local u = 0
		for _, h in list do
			u += hill(t, h, h + 0.12, h + 0.16, h + 0.42)
		end
		return u
	end
	Doll.perk(k, hi + 0.14)
	if o.from > hi + 0.45 then
		for _, h in list do
			k:cue(h - 0.02, "gust", 0.2)
			k:cue(h + 0.14, "spout", 0.4)
			b:burst(h + 0.14, k.thing * MOUTH, 9, "water", { speed = 13, size = 1 })
		end
	end
	k:cue(o.from, "gust", 0.2) -- лёд скрипнул, вода вздохнула: слышно, что волчонок ожил
	if o.turn then
		k:cue(o.turn, "gust", 0.2)
		k:cue(back, "gust", 0.2)
	end
	for _, q in o.hits or {} do
		k:cue(q[1] - 0.3, "gust", 0.2)
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		if t < o.from then
			local u = if o.from > hi + 0.45 then burp(t) else 0
			return A(0.1 * u, 0, 0), V3(1 + 0.05 * u, 1 + 0.09 * u, 1 + 0.05 * u)
		end
		return frame(t), if o.puff then size(t) else nil
	end)
	return function(t: number, p: Vector3): Vector3
		return if t < o.from then k.thing * p else k.thing * (frame(t) * (p * size(t)))
	end
end
-- Волчонок плюнул струёй в морду.
local function spit(k: any, b: any, where: any, a: number, long: number, target: any, power: number?)
	local p = power or 1
	b:jet(a, a + long, function(now: number)
		return where(now, MOUTH)
	end, target, 1.4 * p, 0.9 * p, WET, 9)
	k:cue(a, "spout", 1.1 * p)
	b:spray(a + 0.25, a + long + 0.25, 0.12, target, 4, "water", { speed = 11, spread = 120 })
end
-- Зверю в морду: зажмурился, голова назад.
local function wet(k: any, a: number, long: number, power: number?)
	local p = power or 1
	k:pose(a, a + 0.1, a + long, a + long + 0.35, { neck = 0.16 * p, head = -0.08, slide = 0.05 * p, shut = 1, ears = -1, jaw = -0.25, tail = -0.3 })
	k:curve(a, a + long + 0.1, "look", function(now: number): number
		return 0.12 * sin((now - a) * 27) * hill(now, a, a + 0.1, a + long, a + long + 0.1)
	end)
	k:cue(a + 0.05, "yip", 0.8)
end
local function nose(b: any): () -> Vector3
	return function(): Vector3
		return b:tip("nose")
	end
end
local function clink(k: any, b: any, t: number, p: any)
	k:cue(t, "peck", 1.1)
	b:burst(t, p, 6, "spark", CHIP)
end

---------------------------------------------------------------------------
-- Кто с ним как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: встал лапами на борт, глядит на волчонка. Наклонил голову, и тот наклонил. В другую сторону, и тот. А потом плюнул.
function SCENE.paw(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local front, rear = k:front(1), 0
	for _, l in k.legs do
		rear = max(rear, l.a.Z)
	end
	local angle = 0.26
	local far = c.Z + R
	local z = max(far + 0.06 * k.len + rear - (rear - front.a.Z) * cos(angle), Craft.room(k, 0, 0.25, 0.05))
	local go = Craft.walk(k, t, z)
	local h = go + 0.6
	local one, two = h + 0.75, h + 1.5
	local shot = two + 0.75
	local down = shot + 0.75
	local where = alive(k, b, { from = h, turn = h + 0.15, hits = { { h, 0.35 }, { shot, 0.6 } }, tilt = function(now: number): number
		return 0.3 * k.dir * (hill(now, one + 0.25, one + 0.4, two + 0.1, two + 0.25) - hill(now, two + 0.25, two + 0.4, shot - 0.2, shot - 0.05))
	end, puff = function(now: number): number
		return 0.09 * hill(now, shot - 0.3, shot - 0.05, shot, shot + 0.08) - 0.05 * hill(now, shot, shot + 0.08, shot + 0.4, shot + 0.6)
	end })
	for _, s in { -1, 1 } do
		local l = k:front(s)
		local p = V3(0.8 * l.a.X, RIM, far + 0.1)
		k:paw(l, go, down + 0.02, { { h - 0.16, p + V3(0, 0.3 * k.len, 0.3 * k.len), -0.5 }, { h, p, 0, hit = true }, { down - 0.3, p, 0 }, { down, function(now: number): Vector3
			return k:home(l, now)
		end, 0, hit = true } })
	end
	k:pose(go - 0.12, go + 0.08, go + 0.1, go + 0.28, { pitch = -0.05, lift = -0.04, neck = -0.1 })
	k:pose(go + 0.05, h - 0.1, down - 0.25, down, { pitch = angle, hinge = -1, tail = 0.3 })
	clink(k, b, h, V3(0, RIM, far))
	k:look(h, "thing", 0.8)
	k:pose(one - 0.05, one + 0.15, two - 0.2, two, { tilt = 0.34 * k.dir, ears = 0.6 })
	k:pose(two - 0.05, two + 0.15, shot - 0.2, shot, { tilt = -0.34 * k.dir, ears = 0.6 })
	k:cue(one, "yip", 0.35)
	k:cue(two, "yip", 0.35)
	k:look(shot - 0.1, "", 0)
	spit(k, b, where, shot, 0.55, nose(b))
	wet(k, shot + 0.18, 0.45)
	k:cue(down, "thud", 0.5)
	k:look(down + 0.45, "owner", 0.7)
	Ways.joy(k, down + 0.75, down + 1.4)
	return Ways.shed(k, b, down + 0.15, "water")
end

-- Прыгуны: запрыгнул на ледяной борт и поехал! Круг, лапки врозь, соскочил и ещё шатается.
function SCENE.hop(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local z = max(0, c.Z + R + 0.55 * k.h)
	local go = Craft.walk(k, t, z)
	local s = k.dir
	local r = R - 0.1
	local on = k:leap(go + 0.05, c.X, c.Z + r, RIM, 0.3 * k.h, -0.5 * pi * s)
	local laps = if (k.hurry or 0) > 0.6 then 1 else 2
	local off = on + 0.25 + 1.15 * laps
	k:glide(off, c.X, RIM, c.Z + r, -0.5 * pi * s)
	k.line = function(_: number, _: number, now: number): number?
		return if now > on - 0.05 and now < off + 0.02 then RIM else nil
	end
	local function turn(now: number): number
		local u = clamp((now - on) / (off - on), 0, 1)
		return 2 * pi * laps * (if u < 0.2 then 2.5 * u * u elseif u < 0.8 then u - 0.1 else 0.8 - 2.5 * (1 - u) ^ 2) / 0.8
	end
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > on and now < off then
			local w = hill(now, on, on + 0.3, off - 0.3, off)
			p.at = CF(c) * A(0, s * turn(now), 0) * CF(0, RIM, r) * A(0, -0.5 * pi * s, 0) * A(0, 0.1 * sin(now * 13) * w, 0) * A(0, 0, -0.2 * s * w)
			p.drag = true
		end
	end
	alive(k, b, { from = on, hits = { { on, 0.4 }, { off, 0.3 } }, turn = on + 0.1, away = on + 0.75 })
	k:cue(on, "skid", 0.9)
	k:cue(on + 0.9, "skid", 0.7)
	b:spray(on + 0.1, off - 0.1, 0.07, function(now: number): Vector3
		return c + A(0, s * turn(now), 0) * V3(0, RIM, r)
	end, 3, "snow", { speed = 7, spread = 60 })
	k:pose(on, on + 0.15, off - 0.1, off + 0.1, { arms = 1, ears = -0.5, tail = 0.6, neck = 0.08 })
	k:curve(on + 0.1, off, "roll", function(now: number): number
		return 0.14 * sin(now * 12) * hill(now, on + 0.1, on + 0.3, off - 0.2, off)
	end)
	k:cue(on + 0.35, "yip", 0.9)
	k:look(go, "", 0)
	local land = k:leap(off, 0, max(z, c.Z + R + 0.75 * k.h), 0, 0.22 * k.h, 0)
	for i, l in k.legs do -- стоит как на доске: одна ступня впереди другой, обе на льду
		local ahead = (if i == 1 then 1 else -1) * 0.13 * k.h / r
		local function foot(now: number): Vector3
			return c + A(0, s * (turn(now) + ahead), 0) * V3(0, RIM, r)
		end
		local leave = off + k.body.sink
		k:paw(l, on - 0.12, leave, { { on, foot, 0, hit = true }, { leave - 0.02, foot, 0, hit = true } })
	end
	k:cue(land, "thud", 0.5)
	k:pose(land - 0.02, land + 0.07, land + 0.14, land + 0.4, { lift = -0.06, neck = -0.1 })
	k:curve(land + 0.15, land + 1.2, "roll", function(now: number): number -- голова ещё кружится
		return 0.09 * sin((now - land) * 9) * hill(now, land + 0.15, land + 0.35, land + 0.7, land + 1.2)
	end)
	k:look(land + 0.5, "owner", 0.8)
	Ways.joy(k, land + 0.9, land + 1.5)
	return Ways.shed(k, b, land + 0.95, "snow")
end

-- Копытные: дзынь лбом по льду! Волчонок обернулся, набрал полный рот... и пустил снежинки. Ловит их языком.
function SCENE.hoof(k, b)
	local t = 0.7 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = RIM + 0.4, top = 3.6, ways = if k.s == "lava_babirusa" then { "low7" } else { "brow", "nose" }, hold = 0.05, depth = 0.1, soft = 0.6 })
	clink(k, b, m.hit, m.p)
	Craft.aside(k, m.free + 0.05, 0.5, 0.25)
	local look = m.hit + 0.35
	local blow = look + 0.95
	local where = alive(k, b, { from = m.hit, hits = { { m.hit, 0.8 } }, turn = look, puff = function(now: number): number
		return 0.13 * hill(now, look + 0.45, blow - 0.05, blow, blow + 0.12) - 0.05 * hill(now, blow, blow + 0.1, blow + 0.8, blow + 1)
	end })
	k:look(look, "thing", 0.8)
	k:pose(look + 0.1, look + 0.35, blow - 0.1, blow, { neck = 0.08, tilt = 0.24 * k.dir, ears = 0.8 })
	k:cue(blow, "gust", 0.7)
	b:spray(blow, blow + 0.7, 0.07, function(now: number)
		local p = where(now, MOUTH)
		return CFrame.lookAt(p, b:tip("nose") + V3(0, 4, 0)) * A(-pi / 2, 0, 0)
	end, 4, "snow", { speed = 16, spread = 26, gravity = 14, life = 1.7, size = 0.8 })
	k:look(blow + 0.2, "", 0)
	local many = if (k.hurry or 0) > 0.7 then 2 else 3
	for i = 1, many do -- большая снежинка качается и садится на язык
		local a, q = blow + 0.1 * i, blow + 0.55 + 0.5 * i
		b:put("ball", 0.75, "FFFFFF", function(now: number): (any, any)
			if now < a or now > q + 0.05 then
				return nil, nil
			end
			local u = (now - a) / (q - a)
			return b:fly(function()
				return where(blow, MOUTH)
			end, function()
				return b:bite()
			end, a, q, 0.75 * k.h, now) + V3(1.1 * sin(u * 9) * (1 - u), 0, 0), nil
		end)
		k:pose(q - 0.28, q - 0.05, q + 0.02, q + 0.16, { neck = 0.18, head = 0.16, jaw = -0.45, look = 0.14 * (if i % 2 == 0 then 1 else -1), shut = 0.4 })
		k:cue(q, "chomp", 0.5)
	end
	local free = blow + 0.6 + 0.5 * many
	b:lick(free, free + 0.45)
	k:look(free + 0.2, "owner", 0.7)
	return Ways.shed(k, b, free + 0.45, "snow")
end

-- Тяжёлые: подышал теплом, лёд пустил ручьи. Все струи ожили, одна прямо в рот. Напился, а фонтан хрусть и снова замёрз.
function SCENE.heavy(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = Craft.walk(k, t, Craft.room(k, 0, 0.12, 0.5))
	local breath = max(go + 0.1, 0.62)
	local run = breath + 0.6
	local stop = run + 1.9
	local c = k:at(0, 0, 0)
	local where = alive(k, b, { from = breath, hits = { { run, 0.5 }, { stop + 0.1, 0.4 } }, puff = function(now: number): number
		return 0.03 * sin(now * 21) * hill(now, breath + 0.3, run, stop, stop + 0.1) + 0.06 * hill(now, run - 0.25, run - 0.03, run, run + 0.1)
	end })
	Ways.blow(k, b, breath, function(): Vector3
		return c + V3(0, 4.5, 2.5)
	end)
	b:spray(breath + 0.3, run + 0.1, 0.09, c + V3(0, 4.5, 2.6), 4, "steam", { speed = 6, size = 1.4 })
	k:look(breath + 0.2, "", 0)
	for i = 1, 5 do -- ручьи по кругу, кроме того, что к морде
		local a = pi / 3 * i
		local d = V3(sin(a), 0, cos(a))
		b:jet(run + 0.04 * i, stop - 0.03 * i, k.thing * V3(0, 6.2, 0) + d * 0.8, V3(c.X, 1.3, c.Z) + d * 3.6, 1.6, 0.95, WET, 6)
	end
	local function mouth(): Vector3
		return b:bite()
	end
	b:jet(run + 0.1, stop - 0.1, function(now: number)
		return where(now, V3(0, 6.2, 0)) + V3(0, 0, 0.9)
	end, mouth, 1.8, 0.95, WET, 9)
	k:cue(run, "spout", 1.2)
	k:cue(run + 0.8, "spout", 0.7)
	b:spray(run + 0.4, stop, 0.18, mouth, 3, "water", { speed = 8, spread = 130 })
	k:pose(run - 0.1, run + 0.3, stop, stop + 0.25, { neck = 0.14, head = 0.14, jaw = if k.s == "yeti_king" then -0.35 else -0.7, ears = 0.5, tail = 0.4, shut = 0.5 })
	k:curve(run + 0.4, stop, "head", function(now: number): number -- глотает
		return 0.05 * sin((now - run) * 15) * hill(now, run + 0.4, run + 0.5, stop - 0.1, stop)
	end)
	for q = run + 0.5, stop - 0.1, 0.42 do
		k:cue(q, "chomp", 0.4)
	end
	k:cue(stop + 0.1, "peck", 1.2)
	b:burst(stop + 0.1, c + V3(0, 5, 0), 26, "spark", { color = CHIP.color, color2 = CHIP.color2, speed = 13, spread = 160 })
	k:pose(stop + 0.1, stop + 0.2, stop + 0.35, stop + 0.6, { neck = 0.12, ears = 0.9 })
	k:look(stop + 0.4, "owner", 0.7)
	b:lick(stop + 0.55, stop + 1)
	Ways.joy(k, stop + 0.9, stop + 1.5)
	return Ways.shed(k, b, stop + 0.95, "water")
end

-- Низкие: лизнул лёд, язык примёрз! Пятится, язык тянется... Волчонок плюнул на язык тёплой водой: чпок, и тот хлопнул по морде.
function SCENE.low(k, b)
	local t = 0.7 * Craft.notice(k)
	local go = Craft.walk(k, t, Craft.room(k, 0, 0.1, 0.9 + 0.05 * k.h))
	local skin, c = Craft.skin(k), k:at(0, 0, 0)
	local p = V3(0, 1.5, c.Z + skin(1.5))
	local h = go + 0.45
	local pull = h + 0.45
	local s = k:last()
	local shot = k:go(pull, 0, s[3] + 0.24 * k.h, 0, 0.32) + 0.35
	local free = shot + 0.32
	local where = alive(k, b, { from = h, hits = { { h, 0.2 }, { free, 0.7 } }, turn = pull + 0.3, puff = function(now: number): number
		return 0.1 * hill(now, shot - 0.3, shot - 0.04, shot, shot + 0.1)
	end })
	b:rod(0.065 * k.h, "FF7D9C", function(now: number): (Vector3?, Vector3?)
		if now < h - 0.14 or now > free + 0.16 then
			return nil, nil
		end
		local from = b:bite()
		if now > free then -- отлетел в морду
			local u = (now - free) / 0.16
			return from, from + (p - from) * (1 - u) + V3(0, 0.12 * k.h * sin(pi * u), 0)
		end
		return from, from:Lerp(p, min(1, (now - h + 0.14) / 0.14))
	end)
	k:pose(h - 0.4, h - 0.12, h - 0.1, h, { neck = -0.04, lift = -0.02 })
	k:pose(h - 0.14, h, free, free + 0.12, { jaw = -0.4 })
	clink(k, b, h, p)
	k:cue(h - 0.02, "gust", 0.2)
	k:pose(h + 0.2, h + 0.35, pull, pull + 0.2, { ears = 1, neck = 0.05 }) -- не понял
	k:pose(pull, pull + 0.3, free - 0.02, free + 0.05, { slide = 0.1, lift = -0.05, neck = 0.06, ears = -0.8, tail = 0.5, shut = 0.6 })
	k:curve(pull + 0.2, free, "tilt", function(now: number): number
		return 0.13 * sin(now * 18) * hill(now, pull + 0.2, pull + 0.4, free - 0.1, free)
	end)
	k:cue(pull + 0.3, "yip", 0.7)
	k:cue(pull + 0.8, "yip", 0.8)
	k:look(h, "", 0)
	k:cue(shot - 0.3, "gust", 0.25) -- набрал в щёки
	spit(k, b, where, shot, 0.3, p, 0.9)
	k:cue(free, "peck", 1.3)
	Ways.start(k, free + 0.02, 1.4)
	b:burst(free + 0.16, nose(b), 12, "water", { speed = 11 })
	k:cue(free + 0.15, "thud", 0.6)
	k:look(free + 0.5, "owner", 0.8)
	b:lick(free + 0.75, free + 1.2)
	return Ways.shed(k, b, free + 1.1, "water")
end

-- Рукастые отломили сосульку с борта и грызут, как леденец: хрум, хрум. Последний кусок показали хозяину.
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.heavy(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local arm = "armL"
	local plan, p = Craft.find(k, { y = RIM, top = 3, ways = { arm }, depth = 0, soft = 0.4, calm = true })
	local h = Craft.come(k, t, plan, 0.45)
	local snap = h + 0.55
	local eat = snap + 0.75
	local long = clamp(0.32 * k.h, 2, 4)
	alive(k, b, { from = h, hits = { { h, 0.2 }, { snap, 0.8 } }, turn = snap + 0.2 })
	Craft.lay(k, arm, plan, h - 0.4, h, snap, snap + 0.3, p, 1.2)
	k:curve(h, snap, "tilt", function(now: number): number -- расшатывает
		return 0.1 * sin((now - h) * 23) * hill(now, h, h + 0.1, snap - 0.05, snap)
	end)
	clink(k, b, h, p)
	clink(k, b, snap, p)
	if not k.air then
		k:wait(snap)
	end
	Craft.aside(k, snap + 0.05, 0.7, 0.2)
	local W = Craft.here(k)
	local hold = W * V3(-0.06 * k.h, 0.6 * k.h, k:tip("nose").Z - 0.1 * k.h)
	local many = if (k.hurry or 0) > 0.6 then 2 else 3
	local bites = {}
	for i = 1, many do
		bites[i] = eat + 0.42 * (i - 1)
	end
	local last = bites[many] + 0.55
	k:touch(arm, snap + 0.1, eat - 0.1, last + 0.35, last + 0.75, function(now: number): Vector3
		return b:bite() * 0.35 + hold * 0.65 + V3(0, 0.02 * k.h * sin(now * 7), 0)
	end, 1.5)
	b:rod(0.075 * k.h, ICE, function(now: number): (Vector3?, Vector3?)
		if now < h or now > last + 0.5 then
			return nil, nil
		end
		local hand = b:tip(arm)
		if now < snap then
			return p + V3(0, 0.4, 0), p + V3(0, 0.4 - 0.55 * long * ease((now - h) / 0.2), 0.1)
		end
		local left = 1
		for _, q in bites do
			if now > q then
				left -= 0.62 / many
			end
		end
		local to = b:bite() - hand
		return hand, hand + (if to.Magnitude > 0.1 then to.Unit else V3(0, 1, 0)) * long * left
	end)
	for i, q in bites do
		k:pose(q - 0.18, q - 0.04, q, q + 0.08, { jaw = -0.6, neck = -0.05 })
		k:pose(q + 0.02, q + 0.1, q + 0.25, q + 0.34, { jaw = -0.15, tilt = 0.14 * (if i % 2 == 0 then -1 else 1) })
		k:cue(q, "peck", 0.9)
		k:cue(q + 0.15, "chomp", 0.7)
		b:burst(q, function()
			return b:bite()
		end, 7, "spark", CHIP)
	end
	k:look(snap, "", 0)
	k:look(last - 0.1, "owner", 0.9)
	k:pose(last, last + 0.15, last + 0.35, last + 0.6, { neck = 0.1, tail = 0.4, tilt = 0.15 * k.dir })
	return Ways.fed(k, b, last + 0.4, 2)
end

-- Птицы: набрал воды, голову назад, прополоскал горло и пустил струю в волчонка. А тот в ответ вдвое сильнее.
function SCENE.bird(k, b)
	local t = 0.7 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local sip = V3(0, 2.2, c.Z + 3.9)
	local plan = Craft.best(k, { "nose" }, sip, 1.2)
	local h = Craft.come(k, t, plan, 0.45)
	Craft.lay(k, "nose", plan, h - 0.42, h, h + 0.3, h + 0.6, sip, 1)
	k:cue(h, "peck", 0.6)
	b:burst(h, sip - V3(0, 0.5, 0), 8, "water")
	if not k.air then
		k:wait(h + 0.35)
	end
	Craft.aside(k, h + 0.4, 0.9, 0.2)
	local gargle = h + 0.75
	local shot = gargle + 0.95
	local reply = shot + 0.85
	local where = alive(k, b, { from = shot + 0.2, hits = { { shot + 0.25, 0.7 }, { reply, 0.7 } }, turn = shot + 0.3, puff = function(now: number): number
		return 0.17 * hill(now, reply - 0.4, reply - 0.05, reply, reply + 0.1) - 0.06 * hill(now, reply, reply + 0.1, reply + 0.55, reply + 0.8)
	end })
	k:look(h, "", 0)
	k:pose(gargle - 0.15, gargle + 0.1, shot - 0.2, shot - 0.05, { neck = 0.32, head = 0.4, jaw = -0.35, shut = 0.6 })
	k:curve(gargle, shot - 0.1, "head", function(now: number): number
		return 0.05 * sin(now * 38) * hill(now, gargle, gargle + 0.1, shot - 0.2, shot - 0.1)
	end)
	b:spray(gargle + 0.05, shot - 0.2, 0.08, function()
		return b:bite()
	end, 3, "water", { speed = 7, spread = 60 })
	for i = 0, 3 do
		k:cue(gargle + 0.05 + 0.18 * i, "chomp", 0.35)
	end
	k:pose(shot - 0.05, shot + 0.06, shot + 0.4, shot + 0.6, { neck = -0.08, jaw = -0.35, slide = -0.03, tail = 0.3 })
	b:jet(shot, shot + 0.35, function()
		return b:bite()
	end, function(now: number)
		return where(now, V3(0, 6.3, 0)) + V3(0, 0, 1)
	end, 1.6, 0.6, WET, 7)
	k:cue(shot, "spout", 0.8)
	b:spray(shot + 0.25, shot + 0.55, 0.08, k.thing * V3(0, 6.3, 0) + V3(0, 0, 1), 4, "water")
	k:look(shot + 0.6, "thing", 0.7)
	k:pose(shot + 0.6, shot + 0.72, reply - 0.05, reply + 0.05, { neck = 0.12, ears = 0.5, tail = 0.3 }) -- гордая
	k:look(reply, "", 0)
	spit(k, b, where, reply, 0.6, nose(b), 1.35)
	wet(k, reply + 0.18, 0.5, 1.3)
	k:pose(reply + 0.18, reply + 0.3, reply + 0.7, reply + 1, { spread = 1, beat = 0.6 })
	k:look(reply + 1.05, "owner", 0.8)
	return Ways.shed(k, b, reply + 1, "water")
end

-- Парящие: завис над фонтаном, а оттуда струя! Подбросило, и крутится на ней, как мячик. Струя кончилась: плюх, и поплыл домой.
-- frozen: ледяной дракон дунул вниз, столб замёрз, и он на нём, как на троне. Пока трон не треснул.
local function float(k: any, b: any, frozen: boolean): any
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local high = 8.2 -- ниже нельзя: ушки волчонка
	local slow = 1 + 0.02 * k.h
	local over = t + 1.05 * slow
	local run = over + 0.3
	local laps = if frozen or (k.hurry or 0) > 0.6 then 1 else 2
	local stop = run + 0.9 * laps + 0.9
	local crack = stop + 1
	local fall = if frozen then crack else stop
	k:wait(t)
	k:glide(t + 0.5 * slow, 0, high * 0.75, 0.25 * c.Z)
	k:glide(over, c.X, high, c.Z)
	k:glide(fall + 0.05, c.X, high, c.Z)
	local function up(now: number): number
		local u = max(0, now - run - 0.3)
		return 2.6 * (ease((now - run) / 0.35) + 0.25 * exp(-3 * u) * sin(u * 11)) * (1 - ease((now - fall) / 0.4)) + 0.35 * sin((now - run) * 8) * hill(now, run + 0.3, run + 0.8, stop - 0.2, stop)
	end
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > run and now < fall + 0.45 then
			p.at = CF(0, up(now), 0) * p.at * A(0, 2 * pi * laps * k.dir * ease((now - run - 0.2) / (stop - run - 0.2)), 0)
		end
	end
	local where = alive(k, b, { from = run - 0.25, hits = { { run, 0.6 }, { fall, 0.5 } }, puff = function(now: number): number
		return 0.12 * hill(now, run - 0.25, run - 0.02, run, run + 0.1) + 0.02 * sin(now * 30) * hill(now, run, run + 0.1, stop - 0.1, stop)
	end })
	local function belly(now: number): Vector3
		local top = where(now, TOP)
		return V3(top.X, max(top.Y + 0.4, b:tip("back").Y - 0.42 * k.h), top.Z)
	end
	b:column(1.35, function(now: number): (Vector3?, Vector3?)
		if now < run or now > stop + 0.06 then
			return nil, nil
		end
		local from = where(now, TOP)
		return from - V3(0, 0.6, 0), from:Lerp(belly(now), min(1, (now - run) / 0.1)) + V3(0, 0.3, 0)
	end)
	b:spray(run, stop - 0.05, 0.09, belly, 4, "water", { speed = 13, spread = 150 })
	k:cue(run, "spout", 1.4)
	k:cue(run + 0.7, "spout", 0.8)
	k:cue(run + 0.1, "yip", 0.9)
	k:look(over, "", 0)
	k:pose(run - 0.02, run + 0.12, run + 0.25, run + 0.5, { spread = 1, tail = 0.5, ears = -0.8, neck = 0.12 })
	k:pose(run + 0.45, run + 0.7, stop - 0.1, stop + 0.1, { spread = 0.8, neck = 0.12, tail = 0.4, jaw = -0.3, shut = 0.4 })
	if frozen then
		k:pose(stop - 0.3, stop - 0.05, stop + 0.15, stop + 0.35, { neck = -0.24, jaw = -0.5 })
		k:cue(stop - 0.1, "gust", 1)
		b:spray(stop - 0.15, stop + 0.1, 0.05, function()
			return CFrame.lookAt(b:bite(), k.thing * TOP) * A(-pi / 2, 0, 0)
		end, 5, "snow", { speed = 18, spread = 20, gravity = 0 })
		for i, w in { 2.2, 1.75, 2 } do -- лёд застыл наплывами
			b:put("disc", 1, if i == 2 then "E9F7FF" else ICE, function(now: number): (any, any)
				if now < stop or now > crack then
					return nil, nil
				end
				local low = where(now, TOP) - V3(0, 0.6, 0)
				local far = belly(now) - low
				return CF(low + far * (i - 0.5) / 3) * A(0, 0.4 * i, 0), V3(w, far.Magnitude / 3 * 1.02, w)
			end)
		end
		k:cue(stop, "peck", 1.2)
		k:look(stop + 0.35, "owner", 0.9)
		k:pose(stop + 0.35, stop + 0.55, crack - 0.1, crack, { neck = 0.16, chest = 0.06, fold = 0.7, tail = 0.5 })
		k:cue(crack - 0.35, "peck", 0.7)
		k:pose(crack - 0.35, crack - 0.28, crack - 0.1, crack, { ears = -1, look = 0.2 })
		k:cue(crack, "peck", 1.5)
		b:burst(crack, function(now: number)
			return where(now, TOP) + V3(0, 1.5, 0)
		end, 18, "spark", { color = CHIP.color, color2 = CHIP.color2, speed = 17, spread = 170, size = 1.8 })
	end
	k:pose(fall, fall + 0.12, fall + 0.3, fall + 0.6, { spread = 1, beat = 0.7, ears = 0.6, tail = -0.3 })
	k:look(fall, "", 0)
	b:burst(fall + 0.3, k.thing * TOP, 16, "water", { speed = 13, spread = 140 })
	if frozen then -- столб не пропадает: треснул под ним и осыпался, куски съезжают вниз
		for i = 0, 6 do
			local a, y = i * 2.4, 0.35 + 0.42 * i
			local out = V3(cos(a), 0, sin(a))
			b:put("box", V3(0.95, 0.8, 0.9), if i % 2 == 0 then ICE else "E9F7FF", function(now: number): (any, any)
				local u = now - crack
				if u < 0 or u > 1.5 then
					return nil, nil
				end
				local far = 1.3 + 0.35 * i
				local p = where(crack, TOP) + V3(0, y, 0) + out * (far * 1.9 * u) + V3(0, 5 * u - 30 * u * u, 0)
				local low = 0.35
				if p.Y < low then -- упал и лежит, пока не растает
					p = V3(p.X, low, p.Z)
				end
				return CF(p) * A(a + min(u, 0.6) * 7, i, min(u, 0.6) * 5), 1 - ease((u - 1) / 0.5)
			end)
		end
	end
	k:wait(fall + 0.4)
	k:glide(fall + 0.4 + 0.55 * slow, 0, high * 0.6, 0.35 * c.Z)
	k:glide(fall + 0.4 + 1.2 * slow, 0, 0, 0)
	return Ways.shed(k, b, fall + 0.6 + 1.1 * slow, "water")
end
function SCENE.fly(k, b)
	return float(k, b, false)
end

-- Щупальца заткнули носики. Фонтан надувается, дрожит... ПУФ! Вода во все стороны.
function SCENE.tent(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.find(k, { y = 3, top = 4.2, ways = { "tentAL", "nose" }, depth = 0, soft = 0.8 })
	local h = Craft.come(k, t, plan, 0.5)
	local pop = h + 1.55
	k:glide(pop, 0, plan.y, plan.z)
	Craft.aside(k, pop, 1.4, 0)
	local function swell(now: number): number
		return ease((now - h - 0.15) / (pop - h - 0.2))
	end
	local where = alive(k, b, { from = h, hits = { { pop, 1.2 } }, puff = function(now: number): number
		if now < pop then
			return swell(now) * (0.17 + 0.025 * sin(now * (22 + 14 * swell(now))))
		end
		return 0.17 * exp(-5 * (now - pop)) * cos((now - pop) * 22)
	end })
	for i, s in { -1, 1 } do
		local on = h + 0.1 * (i - 1)
		local p = V3(c.X + 1.9 * s, 3.6, c.Z + 3)
		k:touch(if s < 0 then "tentAL" else "tentAR", on - 0.45, on, pop, pop + 0.35, function(now: number): Vector3
			return where(min(now, pop), k.thing:PointToObjectSpace(p))
		end, 1.5)
		clink(k, b, on, p)
	end
	k:look(h, "", 0)
	k:pose(h + 0.4, h + 0.8, pop - 0.05, pop + 0.05, { lift = -0.03, neck = -0.04, shut = 0.3, ears = -0.5 })
	k:curve(h + 0.5, pop, "roll", function(now: number): number
		return 0.03 * sin(now * 33) * swell(now)
	end)
	k:cue(h + 0.5, "spout", 0.4)
	k:cue(h + 1, "spout", 0.6)
	k:cue(pop, "spout", 1.6)
	k:cue(pop + 0.02, "thud", 0.8)
	for i = 0, 5 do
		local a = pi / 3 * i + 0.2
		local d = V3(sin(a), 0, cos(a))
		b:jet(pop + 0.02 * i, pop + 0.75, k.thing * V3(0, 5.6, 0) + d * 1.4, V3(c.X, 0.3, c.Z) + d * 7.5, 4, 1.15, WET, 5)
	end
	b:jet(pop, pop + 0.6, function(now: number)
		return where(now, TOP)
	end, nose(b), 3.5, 1.2, WET, 8)
	wet(k, pop + 0.35, 0.5, 1.2)
	k:pose(pop + 0.05, pop + 0.2, pop + 0.7, pop + 1.1, { spread = 1 })
	k:look(pop + 1.1, "owner", 0.8)
	Ways.joy(k, pop + 1.25, pop + 1.9)
	return Ways.shed(k, b, pop + 1.05, "water")
end

-- Выросший наклонился к волчонку, а тот ему: пфф! Великан отпрянул. Наклонился снова, а тот ещё раз. Тогда дунул он, и волчонок в снежной шапке.
local function tiny(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local z = Craft.room(k, -0.05, -0.05, 1.2 + 0.04 * k.h)
	local go
	if k.air then
		go = t + 0.8
		k:wait(t)
		k:glide(go, 0, 0.03 * k.h, z)
	else
		go = Craft.walk(k, t, z)
	end
	local one = go + 0.6
	local two = one + 1.35
	local blow = two + 1.25
	local melt = blow + 1.15
	local where = alive(k, b, { from = go, hits = { { one, 0.4 }, { two, 0.5 }, { blow + 0.1, 1 }, { melt, 0.6 } }, turn = go, puff = function(now: number): number
		local u = 0
		for _, q in { one, two } do
			u += 0.13 * hill(now, q - 0.3, q - 0.04, q, q + 0.1) - 0.05 * hill(now, q, q + 0.08, q + 0.3, q + 0.5)
		end
		return u - 0.1 * hill(now, blow + 0.05, blow + 0.25, melt - 0.3, melt - 0.1)
	end })
	k:look(go, "", 0)
	for i, q in { one, two } do
		k:pose(q - 0.55, q - 0.15, q + 0.08, q + 0.16, { neck = -0.12, head = 0.05, ears = 0.6, tilt = 0.12 * (if i == 1 then 1 else -1) }) -- наклонился
		spit(k, b, where, q, 0.32, nose(b), 1 + 0.3 * i)
		wet(k, q + 0.16, 0.3, 0.7 + 0.35 * i)
	end
	k:pose(two + 0.18, two + 0.35, two + 0.6, two + 0.85, { slide = 0.05, spread = 0.7, beat = 0.4 })
	Ways.blow(k, b, blow, function(now: number): Vector3
		return where(now, MOUTH)
	end)
	b:spray(blow + 0.05, blow + 0.5, 0.06, function(now: number)
		return CFrame.lookAt(b:bite(), where(now, MOUTH)) * A(-pi / 2, 0, 0)
	end, 4, "snow", { speed = 26, spread = 14, gravity = 0 })
	for i, q in { { 2.6, 6.95 }, { 1.7, 8.05 } } do -- шапка из снега
		b:put("ball", q[1], "FFFFFF", function(now: number): (any, any)
			if now < blow + 0.2 or now > melt + 0.55 then
				return nil, nil
			end
			local p = where(now, V3(0, q[2], 0))
			if now > melt then -- отряхнул
				local u = now - melt
				return p + V3(k.dir * 7 * u, 5 * u - 26 * u * u + 0.1 * i, 0), max(0.1, 1 - u)
			end
			return p, min(1, (now - blow - 0.2) / 0.2)
		end)
	end
	k:cue(melt, "leaves", 0.8)
	k:cue(melt, "gust", 0.3)
	k:look(blow + 0.75, "owner", 0.8)
	k:pose(blow + 0.75, blow + 0.95, blow + 1.4, blow + 1.7, { neck = 0.14, chest = 0.05, tail = 0.4, ears = 0.6 })
	Ways.joy(k, blow + 0.95, blow + 1.5)
	return Ways.shed(k, b, blow + 1.2, "water")
end

-- Выросший заткнул макушку фонтана: вода полезла по кругу изо всех щелей, и ему на пузо. Отпустил, отпрянул.
local function plug(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.best(k, if k:has("trunk") then { "trunk" } else { "chin", "nose" }, V3(0, 7.6, c.Z + 0.2), 1.4)
	if (plan.miss or 0) > 0.5 then
		return tiny(k, b)
	end
	local h = Craft.come(k, t, plan, 0.6)
	local run = h + 0.55
	local free = run + 1.5
	if k.air then
		k:glide(free, 0, plan.y, plan.z)
	end
	local where = alive(k, b, { from = h, hits = { { free, 0.9 }, { free + 1.75, if k:has("trunk") then 0.6 else 0 } }, puff = function(now: number): number
		return if now < free then -0.13 * ease((now - h) / 0.35) + 0.02 * sin(now * 33) * hill(now, run, run + 0.1, free - 0.1, free) else -0.13 * exp(-4 * (now - free)) * cos((now - free) * 18)
	end })
	Craft.lay(k, plan.point, plan, h - 0.45, h, free, free + 0.4, function(now: number): Vector3
		return where(min(now, free), V3(0, 7.6, 0)) + V3(0, 0, 0.2)
	end, 1.1)
	clink(k, b, h, V3(c.X, 7.6, c.Z))
	k:cue(h + 0.1, "gust", 0.3)
	for i = 0, 4 do
		local a = 2 * pi / 5 * (i + 0.5)
		local d = V3(sin(a), 0, cos(a))
		b:jet(run + 0.05 * i, free + 0.1, V3(c.X, 2.2, c.Z) + d * 4.4, V3(c.X, 0.2, c.Z) + d * 8.6, 3.4, 1.15, WET, 6)
	end
	k:cue(run, "spout", 1.3)
	k:cue(run + 0.7, "spout", 1)
	k:look(h, "", 0)
	k:pose(run + 0.1, run + 0.25, run + 0.6, run + 0.8, { ears = 0.9, tail = 0.3 })
	k:curve(run + 0.3, free, "roll", function(now: number): number -- щекотно
		return 0.022 * sin(now * 26) * hill(now, run + 0.3, run + 0.5, free - 0.2, free)
	end)
	k:cue(run + 0.4, "yip", 0.5)
	k:cue(run + 0.9, "yip", 0.6)
	k:cue(free, "toss", 0.9)
	b:burst(free, function(now: number)
		return where(now, TOP)
	end, 14, "water", { speed = 22, spread = 50 })
	-- Напор копился и рванул в морду. Кто с хоботом, успел набрать и плеснул в ответ.
	local face = nose(b)
	b:jet(free + 0.02, free + 0.55, function(now: number)
		return where(now, TOP)
	end, face, 2, 1.9, WET, 9)
	k:cue(free + 0.02, "spout", 1.6)
	b:spray(free + 0.18, free + 0.7, 0.13, face, 4, "water", { speed = 15, spread = 130, size = 1.2 })
	wet(k, free + 0.12, 0.5, 1.6)
	Craft.aside(k, free + 0.15, 1, 0.1)
	local over = free + 1.05
	if k:has("trunk") then
		local shot = over + 0.45
		b:jet(shot, shot + 0.35, function()
			return b:tip("trunk")
		end, function(now: number)
			return where(now, TOP)
		end, 2.5, 1.5, WET, 9)
		k:cue(shot, "spout", 1.2)
		k:cue(shot + 0.25, "peck", 0.6)
		b:spray(shot + 0.25, shot + 0.6, 0.1, function(now: number)
			return where(now, TOP)
		end, 4, "water", { speed = 12, spread = 110 })
		k:pose(shot - 0.4, shot - 0.1, shot - 0.05, shot + 0.08, { neck = 0.16, trunk = 0.3, ears = 0.8 })
		k:pose(shot - 0.04, shot + 0.08, shot + 0.35, shot + 0.6, { neck = -0.12, ears = -0.4, tail = 0.4 })
		over = shot + 0.6
	end
	k:look(over, "owner", 0.8)
	Ways.joy(k, over + 0.1, over + 0.75)
	return Ways.shed(k, b, over + 0.15, "water")
end

-- Шутка: ждал воды, ждал... тишина. Повернулся к хозяину пожаловаться, а волчонок ему в затылок.
local function sly(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local go = if k.air then t else Craft.walk(k, t, Craft.room(k, 0, 0.2, 0.8))
	local bored = go + 0.85
	k:pose(go + 0.05, go + 0.25, go + 0.6, bored, { neck = -0.06, tilt = 0.25 * k.dir, ears = 0.7 })
	k:look(go, "thing", 0.7)
	local yaw = 0.8 * pi * k.dir
	local turn
	if k.air then
		k:wait(bored)
		turn = bored + 0.75
		k:glide(turn, 0, 0, 0.25 * k.h, yaw)
	else
		turn = k:spin(bored, 0, k:last()[3] + 0.25 * k.h, yaw)
	end
	local shot = turn + 0.55
	local where = alive(k, b, { from = turn - 0.1, turn = turn - 0.05, hits = { { shot, 0.6 } }, puff = function(now: number): number
		return 0.13 * hill(now, shot - 0.35, shot - 0.04, shot, shot + 0.1)
	end })
	k:look(turn - 0.3, "owner", 0.8)
	k:pose(turn, turn + 0.15, shot, shot + 0.12, { neck = -0.04, ears = -0.3, tail = -0.2 })
	spit(k, b, where, shot, 0.5, function(): Vector3
		return b:tip("brow"):Lerp(b:tip("back"), 0.35)
	end, 1.3)
	k:look(shot + 0.15, "", 0)
	wet(k, shot + 0.17, 0.45, 1.1)
	k:pose(shot + 0.7, shot + 0.95, shot + 1.2, shot + 1.45, { look = 0.7 * k.dir, ears = 0.6 }) -- это кто?
	return Ways.shed(k, b, shot + 1.25, "water")
end

return {
	fountain = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "crystal_dragon" and not k.big then
			return float(k, b, true)
		elseif k.big then
			if k.kind == "heavy" or k.kind == "low" or k.kind == "tent" or k.kind == "hoof" then
				return plug(k, b)
			end
			return tiny(k, b)
		elseif k.joke then
			return sly(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
