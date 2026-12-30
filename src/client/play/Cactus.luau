--!nonstrict
-- Кактус-обнимашка: гнётся, машет руками, обнимает в ответ, но колется. Кто с ним как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Doll = require(script.Parent.Doll)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp
local ease, hill = Kit.ease, Kit.hill
local FACE = V3(0, 4, -1.4) -- нос кактуса, оси вещи
local FLOWER = V3(0, 7.4, 0)
local NEEDLE = "FFF6CF"

type Hold = { from: number, to: number, power: number?, pat: number? } -- обнимает: сколько обхвата и сколько похлопываний
-- Руки: o.hug обхватывает, o.wave машет, o.up подняты для «пять».
local function alive(k: any, b: any, o: any): ((number, Vector3) -> Vector3, (number) -> CFrame)
	local hugs: { Hold } = o.hug or {}
	o.voice = "leaves"
	o.arms = function(t: number): (CFrame, CFrame)
		local close, tap, up, wave = 0, 0, 0, 0
		for _, q in hugs do
			local u = hill(t, q.from, q.from + 0.22, q.to, q.to + 0.35)
			close += u * (q.power or 1)
			if q.pat then
				tap += u * 0.3 * max(0, sin((t - q.from - 0.3) * 2 * pi / q.pat))
			end
		end
		for _, q in o.wave or {} do
			wave += hill(t, q[1], q[1] + 0.15, q[2] - 0.15, q[2]) * sin((t - q[1]) * 13)
		end
		for _, q in o.up or {} do -- { секунда, сторона, сколько держит }
			up += q[2] * hill(t, q[1] - 0.25, q[1] - 0.05, q[1] + (q[3] or 0.1), q[1] + (q[3] or 0.1) + 0.25)
		end
		local function arm(s: number): CFrame
			local mine = clamp(up * s, 0, 1)
			local yaw = 1.25 * close + (if s > 0 then -tap else 0) + 0.9 * mine
			return A(0, s * yaw, 0) * A(0, 0, s * (0.35 * wave + 0.3 * mine - 0.25 * close))
		end
		return arm(1), arm(-1)
	end
	for _, list in { o.wave or {}, o.up or {} } do
		for _, q in list do
			k:cue(q[1] - 0.25, "gust", 0.15) -- взмах рукой
		end
	end
	for _, q in hugs do
		k:cue(q.from - 0.2, "gust", 0.2)
	end
	return Doll.new(k, b, o)
end
-- Иголки торчат из места at веером: воткнулись в a, выскочили в z.
local function pins(k: any, b: any, a: number, z: number, at: () -> Vector3, dir: Vector3, many: number)
	local long = clamp(0.1 * k.h, 0.9, 1.9)
	for i = 1, many do
		local d = (dir + V3(0.75 * cos(i * 2.4), 0.55 * sin(i * 2.4) + 0.2, 0)).Unit
		b:rod(0.2 * long, NEEDLE, function(now: number): (Vector3?, Vector3?)
			if now < a or now > z then
				return nil, nil
			end
			local p = at() + d * 0.05
			return p, p + d * long * (1 + 0.25 * exp(-9 * (now - a)) * sin((now - a) * 45))
		end)
	end
	b:burst(z, at, many * 2, "leaf", { color = Color3.fromHex(NEEDLE), color2 = Color3.fromHex("E9D9A0"), speed = 13, spread = 90 })
end
local function hearts(b: any, t: number, where: any, many: number?)
	b:burst(t, where, many or 7, "heart", { size = 1.2 })
end
-- Ой! Отдёрнулся.
local function ouch(k: any, t: number, power: number?)
	k:cue(t, "yip", 1.2)
	k:pose(t - 0.02, t + 0.08, t + 0.22, t + 0.55, { neck = 0.18 * (power or 1), slide = 0.07, ears = -1, jaw = if k.s == "yeti_king" then -0.35 else -0.55, tail = -0.4, arms = if k.s == "yeti_king" then 0 else 0.8 })
end
-- Над цветком.
local function crown(where: any): (number) -> Vector3
	return function(now: number): Vector3
		return where(now, FLOWER + V3(0, 1, 0))
	end
end
local TOWARD = V3(0, 0, 1)

---------------------------------------------------------------------------
-- Кто с ним как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: понюхал, ой! Иголки на носу. А кактус сам испугался: развёл руками, обнял голову и погладил. Иголки выскочили, мир.
function SCENE.paw(k, b)
	local t = 0.6 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 3, top = 5, ways = { "nose" }, hold = 0.06, depth = -0.15, soft = 0.3 })
	local turn = m.hit + 0.45
	local plan = Craft.best(k, { "nose" }, V3(0, 3.4, k:at(0, 0, 0).Z + 2.3), 0.3)
	Craft.aside(k, m.free + 0.03, 0.8, 0.05)
	local hug = max(turn + 0.95, k:last()[1] + 0.35)
	hug = max(hug, Craft.come(k, hug - 0.35, plan, 0.35))
	local off = hug + 1.35
	local where = alive(k, b, { from = m.hit, turn = turn, hits = { { m.hit, 0.7 } }, wave = { { turn + 0.2, turn + 0.75 } }, hug = { { from = hug, to = off, pat = 0.4 } }, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.12 * hill(now, hug - 0.05, hug + 0.25, off, off + 0.35)
	end, hops = { { off + 0.45, 1 } } })
	Craft.lay(k, plan.point, plan, hug - 0.35, hug, off, off + 0.3, V3(0, 3.6, k:at(0, 0, 0).Z + 2.3), 1.2)
	ouch(k, m.hit + 0.02)
	k:cue(m.hit, "peck", 0.9)
	pins(k, b, m.hit, hug + 0.75, function()
		return b:tip("nose")
	end, TOWARD, 4)
	k:look(m.hit, "", 0)
	k:cue(turn + 0.25, "yip", 0.4)
	k:pose(turn + 0.25, turn + 0.4, hug - 0.1, hug + 0.05, { ears = -0.7, neck = -0.05, tilt = 0.18 * k.dir })
	k:pose(hug, hug + 0.2, off - 0.05, off + 0.2, { shut = 1, ears = 0.3, neck = -0.02, tail = 0.4 })
	k:move("yard_wag", hug + 0.3, off - hug, 0.8)
	for i = 0, 2 do
		k:cue(hug + 0.35 + 0.4 * i, "leaves", 0.35)
	end
	k:cue(hug + 0.75, "peck", 0.5)
	hearts(b, hug + 0.85, crown(where))
	Craft.aside(k, off + 0.1, 0.6, 0.1)
	k:look(off + 0.3, "owner", 0.7)
	Ways.joy(k, off + 0.45, off + 1.1)
	return Ways.shed(k, b, off + 0.5)
end

-- Прыгуны с разбега прыгают обниматься и прилипают. Дёрг, дёрг... чпок! Весь живот в иголках. Встряхнулся.
function SCENE.hop(k, b)
	local t = 0.5 * Craft.notice(k)
	local z = Craft.room(k, 0, 0, 0.5 + 0.12 * k.h)
	local go = if k.air then t + 0.4 else Craft.walk(k, t, z)
	if k.air then
		k:wait(t)
		k:glide(go, 0, 0, z)
	end
	local near = Craft.room(k, 0.12, 0, -0.25)
	local up = 1.1 + 0.06 * k.h
	local leap = go + 0.2
	local fly = 0.3
	local stick = leap + fly
	local pull = stick + 0.75
	local pop = pull + 0.85
	local down = pop + 0.42
	k:wait(down + 0.05)
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now <= leap or now >= down then
			return
		end
		local y, w
		if now < stick then
			local u = (now - leap) / fly
			y, w = up * u + 0.5 * 4 * u * (1 - u), near - z + (z - near) * (1 - u)
		elseif now < pop then
			local tug = 0.05 * k.h * max(0, sin((now - pull) * 2 * pi / 0.4)) * hill(now, pull, pull + 0.05, pop - 0.02, pop)
			y, w = up - 0.35 * ease((now - stick) / (pop - stick)), near - z + tug
		else
			local u = (now - pop) / (down - pop)
			y, w = (up - 0.35) * (1 - u) + 4 * 0.9 * u * (1 - u), (near - z) * (1 - u)
		end
		p.at = p.at + V3(0, y, w)
		p.tau = 0.4
		p.up = p.at.Position.Y
	end
	k.info.pet.act.hung = true
	local where = alive(k, b, { from = t, turn = t + 0.1, hits = { { stick, 1.2 }, { pop, 1.3 } }, hug = { { from = stick, to = pop - 0.02 } }, wave = { { t + 0.35, leap } }, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.16 * max(0, sin((now - pull) * 2 * pi / 0.4)) * hill(now, pull, pull + 0.05, pop - 0.02, pop)
	end, hops = { { down + 0.35, 1 } } })
	k:look(t, "", 0)
	k:pose(leap - 0.2, leap - 0.04, leap, leap + 0.1, { lift = -0.05, ears = -0.3 })
	k:pose(leap, stick, pop - 0.1, pop + 0.1, { pitch = 0.12, arms = 1, reach = 0.6, spread = 0.6, neck = 0.05 })
	k:pose(stick + 0.03, stick + 0.15, pull - 0.1, pull, { shut = 1, ears = 0.4 })
	k:pose(pull, pull + 0.1, pop, pop + 0.15, { ears = -0.9, neck = 0.16, tail = 0.5 }) -- эй, пусти!
	k:cue(leap, "gust", 0.3)
	k:cue(stick, "thud", 0.9)
	k:cue(stick, "leaves", 0.9)
	hearts(b, stick + 0.35, crown(where), 5)
	k:cue(pull + 0.05, "yip", 0.7)
	k:cue(pull + 0.45, "yip", 0.9)
	k:cue(pop, "toss", 1.1)
	k:cue(pop, "gust", 0.4)
	k:cue(down, "thud", 1)
	local shake = down + 0.55
	pins(k, b, pop, shake, function()
		return b:tip("belly")
	end, TOWARD * -1, 5)
	k:pose(down + 0.02, down + 0.14, down + 0.35, shake, { neck = -0.16, ears = 0.8, tilt = 0.2 * k.dir }) -- ух ты, сколько
	Craft.wring(k, shake - 0.08, shake + 0.45, 0.9)
	k:look(shake + 0.4, "owner", 0.7)
	Ways.joy(k, shake + 0.5, shake + 1.2)
	return Ways.shed(k, b, shake + 0.55)
end

-- Копытные: кактус нагнулся и протянул цветок. Нюхнул... а-апчхи! Пыльца столбом, кактус отлетел и вернулся. Снова протянул: осторожно вдохнул. Ммм.
function SCENE.hoof(k, b)
	local t = 0.6 * Craft.notice(k)
	local turn = t
	local bend = 0.62
	local c = k:at(0, 0, 0)
	local flower = c + V3(0, 1.35 + (FLOWER.Y - 1.35) * cos(bend) + 0.2, FLOWER.Y * sin(bend))
	local plan = Craft.best(k, { "nose" }, flower + V3(0, -0.2, 0.7), 0.3)
	local h = max(turn + 0.95, Craft.come(k, turn + 0.4, plan, 0.4))
	if k.air then
		k:wait(h + 0.05)
	end
	local out = h + 0.95
	local again = out + 1.15
	local where = alive(k, b, { from = t, turn = turn, lean = function(now: number): (Vector3, number)
		return TOWARD, bend * hill(now, turn + 0.35, h - 0.1, out, out + 0.12) - 0.35 * hill(now, out + 0.02, out + 0.14, out + 0.2, out + 0.5) + bend * hill(now, out + 0.45, again - 0.05, again + 0.6, again + 1)
	end, squash = function(now: number): number
		return if now > out then 0.12 * exp(-4 * (now - out)) * sin((now - out) * 20) else 0
	end, wave = { { out + 0.05, out + 0.5 } } })
	k:look(t, "", 0)
	local function petal(now: number): Vector3
		return where(now, FLOWER) + V3(0, 0, 0.6)
	end
	Craft.lay(k, "nose", plan, h - 0.36, h, h + 0.4, h + 0.6, petal, 1)
	k:cue(h + 0.05, "sneeze", 0.2)
	k:pose(out - 0.5, out - 0.12, out - 0.06, out + 0.03, { neck = 0.24, head = 0.14, jaw = -0.5, shut = 0.9, slide = 0.03 })
	k:pose(out - 0.02, out + 0.08, out + 0.18, out + 0.45, { neck = -0.12, slide = -0.03, shut = 1, ears = -0.9 })
	k:cue(out, "sneeze", 1.3)
	b:burst(out, function(now: number)
		return where(now, FLOWER)
	end, 26, "leaf", { color = Color3.fromHex("FFE36B"), color2 = Color3.fromHex("FFB8DC"), speed = 13, spread = 160 })
	k:pose(out + 0.45, out + 0.6, again - 0.2, again, { ears = -0.6, tilt = 0.15 * k.dir, neck = -0.02 })
	Craft.lay(k, "nose", plan, again - 0.36, again, again + 0.45, again + 0.75, petal, 1)
	k:pose(again, again + 0.2, again + 0.6, again + 0.9, { shut = 1, ears = 0.3, tail = 0.3 })
	hearts(b, again + 0.35, petal)
	Craft.aside(k, again + 0.65, 0.5, 0.1)
	k:look(again + 0.9, "owner", 0.7)
	Ways.joy(k, again + 1, again + 1.6)
	return Ways.shed(k, b, again + 1.1)
end

-- Тяжёлым кактус чешет лоб: прислонил голову, трётся, а тот скребёт обеими руками. Нога сама топает.
function SCENE.heavy(k, b)
	if k.s == "yeti_king" then
		return SCENE.low(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local high, plan = 3, nil :: any
	for y = 2.2, 5, 0.4 do -- на какой высоте лоб сам ложится на кактус
		local q = Craft.best(k, if k:has("trunk") then { "trunk" } else { "brow", "nose" }, V3(0, y, c.Z + 1.45), 0.4)
		if not plan or q.cost < plan.cost - 0.05 then
			high, plan = y, q
		end
	end
	local h = max(t + 0.5, Craft.come(k, t + 0.1, plan, 0.5))
	local calm = Craft.calm(k)
	local off = h + 1.5 + 0.6 * calm
	local where = alive(k, b, { from = t, turn = t + 0.02, hits = { { h, 0.5 } }, hug = { { from = h + 0.15, to = off, power = 0.8, pat = 0.28 } }, lean = function(now: number): (Vector3, number)
		return V3(1, 0, 0), 0.1 * sin((now - h) * 2 * pi / 0.56) * hill(now, h, h + 0.3, off - 0.2, off)
	end, hops = { { off + 0.35, 0.9 } } })
	k:look(t, "", 0)
	Craft.lay(k, plan.point, plan, h - 0.42, h, off, off + 0.35, function(now: number): Vector3
		return V3(0.25 * sin((now - h) * 2 * pi / 0.56), high + 0.3 * sin((now - h) * 2 * pi / 0.56 + 1), c.Z + 1.5)
	end, 1.2)
	k:cue(h, "thud", 0.4)
	k:pose(h + 0.1, h + 0.3, off - 0.05, off + 0.2, { shut = 1, jaw = -0.3, ears = 0.2, tail = 0.3 })
	k:curve(h, off, "tilt", function(now: number): number
		return 0.1 * sin((now - h) * 2 * pi / 0.56) * hill(now, h, h + 0.2, off - 0.2, off)
	end)
	for i = 1, math.floor((off - h - 0.3) / 0.28) do
		local q = h + 0.2 + 0.28 * i
		k:cue(q, "dig", 0.35)
		b:burst(q, function()
			return b:tip(plan.point)
		end, 4, "snow", { size = 0.8 })
	end
	b:lick(h + 0.7, off - 0.1)
	hearts(b, off - 0.3, crown(where))
	Craft.aside(k, off + 0.1, 0.6, 0.1)
	k:look(off + 0.4, "owner", 0.7)
	Ways.joy(k, off + 0.5, off + 1.2)
	return Ways.shed(k, b, off + 0.55)
end

-- Низкие: кактус раскинул руки, обнимемся? Глядит на иголки... Осторожно, носом. А тот как обнимет! Глаза по пять копеек, и не больно.
-- Молоху (любимцу) не страшно: он сам колючий. Встопорщились оба и обнялись.
function SCENE.low(k, b)
	local own = k.s == "sand_moloch"
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = if k.air then t + 0.3 else Craft.walk(k, t, Craft.room(k, 0, 0.05, 1.4 + 0.06 * k.h))
	if k.air then
		k:wait(go)
	end
	local open = go + 0.1
	local think = open + (if own then 0.55 else 1)
	local face = V3(0, clamp(0.62 * k.h, 2.2, 4.2), c.Z + (if k.s == "yeti_king" then 3.1 else 2.3))
	local plan = Craft.best(k, { "nose" }, face, 0.3)
	local h = Craft.come(k, think, plan, 0.45)
	local calm = Craft.calm(k)
	local off = h + 1.3 + (if own then 0.9 else 0.4) * calm
	if k.air then
		k:wait(off)
	end
	local where = alive(k, b, { from = t, turn = go - 0.1, wave = { { open, think } }, hug = { { from = h, to = off, pat = 0.42 } }, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.13 * hill(now, h, h + 0.22, off, off + 0.35)
	end, squash = function(now: number): number
		return 0.12 * hill(now, h, h + 0.15, h + 0.3, h + 0.5) + (if own then 0.05 * sin((now - h) * 12) * hill(now, h + 0.4, h + 0.6, off - 0.2, off) else 0)
	end, hops = { { off + 0.4, 1.1 } } })
	k:look(go - 0.1, "thing", 0.5)
	if not own then
		k:pose(open + 0.2, open + 0.35, think - 0.2, think, { neck = 0.08, ears = -0.6, tilt = 0.24 * k.dir, slide = 0.05 }) -- а не уколюсь?
	else
		k:pose(open + 0.1, open + 0.25, think, think + 0.2, { spread = 1, neck = 0.14, tail = 0.6, ears = 0.8, lift = 0.02 }) -- и я колючий!
		k:cue(open + 0.15, "yip", 0.8)
	end
	k:look(think, "", 0)
	Craft.lay(k, plan.point, plan, h - 0.4, h, off, off + 0.35, face, 1)
	k:cue(h, "leaves", 0.8)
	k:pose(h, h + 0.08, h + 0.35, h + 0.55, { ears = 1, tail = 0.7, neck = 0.03 }) -- глаза по пять копеек
	k:pose(h + 0.5, h + 0.75, off - 0.05, off + 0.25, { shut = 1, ears = 0.1, tail = 0.3, tilt = 0.08 * k.dir })
	for i = 0, math.floor((off - h - 0.4) / 0.42) do
		k:cue(h + 0.4 + 0.42 * i, "leaves", 0.35)
	end
	hearts(b, h + 0.7, crown(where), if own then 12 else 7)
	if own then
		b:spray(h + 0.6, off, 0.2, crown(where), 2, "heart", { size = 1 })
	end
	Craft.aside(k, off + 0.1, 0.6, 0.1)
	k:look(off + 0.4, "owner", 0.7)
	Ways.joy(k, off + 0.5, off + 1.2)
	return Ways.shed(k, b, off + 0.55)
end

-- Рукастые: дай пять левой! Дай пять правой! А теперь... кактус убрал руку: опоздал. Рукастый промахнулся, погрозил, и вместе смеются.
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.low(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local s = k.dir
	local high = 5
	local plan = Craft.best(k, { "armL" }, V3(-1.9, high, c.Z + 2.4), 0.4)
	local h = max(t + 0.75, Craft.come(k, t + 0.1, plan, 0.42))
	local two = h + 0.8
	local miss = two + 0.95
	local five = miss + 1.35
	local rest = five + 0.4
	if k.air then
		k:glide(rest, 0, plan.y, plan.z)
	else
		k:wait(rest)
	end
	local where = alive(k, b, { from = t, turn = t + 0.02, up = { { h, s, 0.12 }, { two, -s, 0.12 }, { miss - 0.22, s, 0 }, { five, -s, 0.15 } }, hits = { { h, 0.35 }, { two, 0.35 }, { five, 0.6 } }, squash = function(now: number): number
		return 0.06 * sin(now * 32) * hill(now, miss + 0.15, miss + 0.3, miss + 0.8, miss + 1)
	end, hops = { { rest + 0.3, 1.1 } } })
	k:look(t, "", 0)
	for i, q in { { h, s }, { two, -s }, { miss, s }, { five, -s } } do
		local x = q[2] -- рука кактуса стоит лицом к зверю: его правая слева от нас
		local palm = V3(x * 1.9, high, c.Z + 2.1)
		local gone = i == 3
		k:touch(if x < 0 then "armL" else "armR", q[1] - 0.34, q[1], q[1] + 0.08, q[1] + 0.36, if gone then palm + V3(-0.6 * x, -1.3, -0.2) else palm, 1.4)
		k:pose(q[1] - 0.3, q[1] - 0.12, q[1] - 0.05, q[1] + 0.1, { neck = 0.06, look = 0.16 * x })
		if not gone then
			k:cue(q[1], "peck", 1.1)
			k:cue(q[1], "gust", 0.25)
			b:burst(q[1], palm, 8, "spark", { size = 1.1 })
		end
	end
	k:pose(miss, miss + 0.12, miss + 0.3, miss + 0.55, { roll = 0.06 * s, neck = -0.08, ears = 0.8, jaw = -0.4 }) -- мимо!
	k:cue(miss + 0.05, "gust", 0.5)
	k:cue(miss + 0.3, "yip", 0.6)
	k:pose(miss + 0.5, miss + 0.65, five - 0.4, five - 0.25, { tilt = 0.2 * s, ears = -0.4, neck = 0.08 })
	hearts(b, five + 0.15, crown(where))
	Craft.aside(k, rest, 0.5, 0.1)
	k:look(rest + 0.1, "owner", 0.7)
	Ways.joy(k, rest + 0.2, rest + 0.9)
	return Ways.shed(k, b, rest + 0.35)
end

-- Птицы выдернули иголку (кактус: ай!) и ковыряют ею в клюве, как зубочисткой. Довольно цыкнули и выплюнули: дзынь.
function SCENE.bird(k, b)
	local t = 0.6 * Craft.notice(k)
	local plan, p = Craft.find(k, { y = 3, top = 5.4, ways = { "nose" }, depth = 0, soft = 0.3, calm = true })
	local h = Craft.come(k, t, plan, 0.42)
	k:wait(h + 0.1)
	Craft.taps(k, plan, { h }, p)
	local pull = h + 0.42
	local pick = pull + 0.75
	local spit = pick + 1.35
	Craft.aside(k, pull + 0.05, 0.9, 0.15)
	local where = alive(k, b, { from = h, turn = pull + 0.12, hits = { { pull, 0.9 } }, hops = { { pull + 0.1, 1.3 } }, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.12 * hill(now, h + 0.1, pull - 0.05, pull, pull + 0.08)
	end, wave = { { pull + 0.45, pick } } })
	k:look(h, "", 0)
	k:cue(h, "peck", 0.8)
	k:pose(h + 0.08, pull - 0.05, pull, pull + 0.2, { slide = 0.05, neck = 0.02 })
	k:pose(pull, pull + 0.1, pull + 0.25, pull + 0.5, { neck = 0.14, head = 0.08 })
	k:cue(pull, "toss", 0.6)
	k:cue(pull + 0.12, "yip", 0.8)
	local long = clamp(0.2 * k.h, 2, 3.6)
	b:rod(0.14 * long, NEEDLE, function(now: number): (Vector3?, Vector3?)
		if now < h or now > spit + 0.5 then
			return nil, nil
		end
		local m = b:bite()
		if now < spit then
			local u = hill(now, pick - 0.15, pick + 0.05, spit - 0.2, spit)
			local d = (V3(0.95, 0.12 + 0.5 * sin((now - pick) * 17) * u, 0.12 + 0.35 * u * cos((now - pick) * 17))).Unit
			return m - d * long * 0.5, m + d * long * 0.5
		end
		local u = now - spit
		local q = m + V3(k.dir * 9 * u, 3.2 * u - 16 * u * u, -3 * u)
		if q.Y < 0.2 then
			q = V3(q.X, 0.2, q.Z)
		end
		local d = V3(cos(u * 22), sin(u * 22), 0)
		return q - d * long * 0.5, q + d * long * 0.5
	end)
	k:curve(pick - 0.1, spit, "tilt", function(now: number): number
		return 0.16 * sin((now - pick) * 8.5) * hill(now, pick - 0.1, pick + 0.1, spit - 0.2, spit)
	end)
	k:pose(pick - 0.15, pick + 0.1, spit - 0.25, spit - 0.1, { jaw = -0.2, neck = 0.12, shut = 0.5, spread = 0.2 })
	for i = 0, 3 do
		k:cue(pick + 0.1 + 0.28 * i, "peck", 0.3)
	end
	k:pose(spit - 0.12, spit - 0.02, spit + 0.04, spit + 0.25, { look = 0.35 * k.dir, neck = -0.05, jaw = -0.4 })
	k:cue(spit, "spout", 0.4)
	k:cue(spit + 0.45, "peck", 0.6)
	hearts(b, spit + 0.3, crown(where), 4)
	k:look(spit + 0.3, "owner", 0.8)
	Ways.joy(k, spit + 0.4, spit + 1.1)
	return Ways.shed(k, b, spit + 0.5)
end

-- Парящие укололись и сдулись, как шарик: ПШШШ кругами вокруг кактуса, всё ниже, плюх на брюхо. Кактус подул, и он снова надулся.
function SCENE.fly(k, b)
	k.straight = true -- дорога по кругу своя, вполоборота её не повернуть
	local t = 0.6 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 3, top = 5, ways = { if k.s == "toxic_angler" then "chin" else "nose" }, hold = 0.08, depth = 0, soft = 0.3 })
	local c = k:at(0, 0, 0)
	local go = m.free + 0.05
	k:wait(go)
	local home = Craft.room(k, 0, 0, 1.2)
	k:glide(max(go, k:last()[1]) + 0.35 + 0.01 * k.h, 0, 0.02 * k.h, home)
	home = k:last()[3]
	local fly = k:last()[1] + 0.02
	local laps = if (k.hurry or 0) > 0.5 or k.h > 6 then 1 else 2
	local z = fly + (1.4 + 0.035 * k.h) * laps + 0.3
	local flat = z + 0.25
	local blow = flat + 0.75
	local full = blow + 0.6
	k:wait(full + 0.25)
	local s = k.dir
	local r0 = home - c.Z
	local wide = 3.6 + 0.24 * k.h
	local low = k:low(0.15)
	local base = k:last().y or 0
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now <= fly or now > full + 0.3 then
			return
		end
		local u = clamp((now - fly) / (z - fly), 0, 1)
		local v = if u < 0.3 then u * u / 0.6 elseif u < 0.75 then u - 0.15 else 0.725 - 2 * (1 - u) ^ 2
		local a = 2 * pi * laps * v / 0.725 * s
		local r = r0 + (wide - r0) * hill(u, 0, 0.3, 0.7, 1)
		local go_ = hill(now, fly, fly + 0.4, z - 0.45, z)
		local y = (0.1 * k.h * sin(u * 15) + 0.42 * k.h + 1) * hill(u, 0, 0.25, 0.65, 1) + (low - base) * ease((now - z + 0.25) / 0.35) * (1 - ease((now - blow - 0.1) / (full - blow)))
		if now > z then -- круг пройден: дальше ведёт свой путь, он может уже отплывать
			p.at += V3(0, y, 0)
			return
		end
		p.at = CF(c.X + sin(a) * r, p.at.Position.Y + y, c.Z + cos(a) * r) * A(0, a + 0.5 * pi * s * go_, 0) * A(0.2 * sin(u * 17) * go_, 0, (if k.s == "frost_narwhal" then 0.2 else 0.45) * sin(u * 15) * go_)
	end
	local where = alive(k, b, { from = m.hit, turn = m.hit + 0.15, hits = { { m.hit, 0.5 } }, away = k.long - 0.7, slide = function(now: number): (Vector3, number)
		local u = clamp((now - fly) / (z - fly), 0, 1)
		return Vector3.zero, if now > fly then 2 * pi * laps * ease(u) * s else 0
	end, squash = function(now: number): number
		return -0.12 * hill(now, blow - 0.35, blow - 0.08, blow, blow + 0.1) + 0.12 * hill(now, blow, blow + 0.1, full - 0.1, full + 0.1)
	end, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.3 * hill(now, blow - 0.05, blow + 0.12, full - 0.05, full + 0.3)
	end, hops = { { full + 0.35, 1.1 } } })
	k:cue(m.hit, "peck", 1.1)
	ouch(k, m.hit + 0.02)
	k:look(m.hit, "", 0)
	k:cue(fly, "sneeze", 0.9)
	k:cue(fly + 0.5, "gust", 1)
	if laps == 2 then
		k:cue(fly + 1.4, "gust", 0.7)
	end
	b:spray(fly, z - 0.1, 0.07, function()
		return b:tip("tail")
	end, 3, "steam", { speed = 9, size = 1.1, gravity = 0 })
	k:pose(fly, fly + 0.15, z - 0.2, z, { jaw = -0.6, ears = -0.6, spread = 0.4, tail = 0.4 })
	k:cue(z + 0.05, "thud", 1.1)
	b:burst(z + 0.05, function()
		return b:tip("belly")
	end, 14, "snow", { spread = 130 })
	k:pose(z - 0.05, z + 0.12, blow + 0.1, full, { shut = 0.8, ears = -1, spread = -0.3, tail = -0.4, neck = -0.05, fold = 0.5 }) -- сдулся
	k:lie(z - 0.1, z + 0.12, blow + 0.1, full)
	b:spray(blow, full - 0.1, 0.06, function()
		return CFrame.lookAt(where(blow + 0.2, FACE), b:tip("nose")) * A(-pi / 2, 0, 0)
	end, 3, "steam", { speed = 13, spread = 14, gravity = 0 })
	k:cue(blow, "gust", 0.8)
	k:pose(full - 0.1, full + 0.08, full + 0.25, full + 0.6, { spread = 1, beat = 0.5, neck = 0.14, ears = 1, tail = 0.5 }) -- чпок
	k:cue(full, "yip", 0.9)
	k:cue(full, "toss", 0.7)
	hearts(b, full + 0.4, crown(where))
	k:look(full + 0.4, "owner", 0.7)
	Ways.joy(k, full + 0.5, full + 1.1)
	return Ways.shed(k, b, full + 0.55)
end

-- Щупальца здороваются с кактусом по очереди: тык, ай, тык, ай. Последними обеими сразу, и кактус жмёт их осторожно.
function SCENE.tent(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.find(k, { y = 3.4, top = 4.6, ways = { "tentAL", "nose" }, depth = 0, soft = 0.3 })
	local h = max(t + 0.7, Craft.come(k, t + 0.05, plan, 0.45))
	local many = if (k.hurry or 0) > 0.6 then 2 else 4
	local list = {}
	for i = 1, many do
		list[i] = h + 0.5 * (i - 1)
	end
	local both = list[many] + 1
	local off = both + 1.4
	k:glide(off, 0, plan.y, plan.z)
	local up, hits = {}, {}
	for i, q in list do
		up[i] = { q, if i % 2 == 0 then -1 else 1, 0.1 }
		hits[i] = { q, 0.35 }
	end
	local where = alive(k, b, { from = t, turn = t + 0.02, up = up, hits = hits, hug = { { from = both - 0.1, to = off - 0.15, power = 0.6 } }, lean = function(now: number): (Vector3, number)
		return V3(0, 0, 1), 0.1 * sin((now - both) * 11) * hill(now, both, both + 0.2, off - 0.3, off)
	end, hops = { { off + 0.35, 1 } } })
	k:look(t, "", 0)
	for i, q in list do
		local x = if i % 2 == 0 then -1 else 1
		local palm = V3(x * 1.9, 4.6, c.Z + 2.2)
		k:touch(if x < 0 then "tentAL" else "tentAR", q - 0.34, q, q + 0.03, q + 0.2, palm, 1.5)
		k:cue(q, "peck", 0.9)
		k:cue(q, "gust", 0.25)
		b:burst(q, palm, 6, "spark")
		k:cue(q + 0.05, "yip", 0.35 + 0.1 * i)
		k:pose(q + 0.02, q + 0.1, q + 0.16, q + 0.38, { roll = -0.09 * x, ears = -0.8, shut = 0.7, neck = 0.04 })
	end
	for _, x in { -1, 1 } do
		k:touch(if x < 0 then "tentAL" else "tentAR", both - 0.45, both, off - 0.1, off + 0.3, function(now: number): Vector3
			return V3(x * 1.1, 4.2 + 0.35 * sin((now - both) * 11) * hill(now, both, both + 0.2, off - 0.3, off), c.Z + 2.6)
		end, 1.5)
	end
	k:cue(both, "leaves", 0.6)
	k:pose(both, both + 0.2, off - 0.1, off + 0.2, { shut = 0.6, neck = 0.05, ears = 0.4 })
	hearts(b, both + 0.45, crown(where))
	Craft.aside(k, off + 0.05, 0.6, 0.05)
	k:look(off + 0.2, "owner", 0.7)
	Ways.joy(k, off + 0.3, off + 1)
	return Ways.shed(k, b, off + 0.4)
end

-- Выросшему кактус вынимает занозу: ткнулся носом, взвыл, на носу иголка. Кактус вытянулся, ухватился... раз, два, ЧПОК! Облегчение.
local function splinter(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local snout = if k:has("trunk") then "trunk" elseif k.s == "toxic_angler" then "chin" else "nose"
	local m = Craft.bump(k, t, { y = if snout == "trunk" then 2.4 else 3.6, top = 6, ways = { snout }, hold = 0.06, depth = -0.15, soft = 0.3 })
	local c = k:at(0, 0, 0)
	local turn = m.hit + 0.5
	local grab = V3(0, 5.6, c.Z + 3.6)
	local plan = Craft.best(k, { snout }, grab, 0.3)
	Craft.aside(k, m.free + 0.03, 0.7, 0.1)
	local h = max(turn + 0.8, Craft.come(k, k:last()[1] + 0.15, plan, 0.6))
	local pull = h + 0.3
	local pop = pull + 1.05
	if k.air then
		k:wait(pop + 0.1)
	end
	local function tug(now: number): number
		return max(0, sin((now - pull) * 2 * pi / 0.5)) * hill(now, pull, pull + 0.05, pop - 0.03, pop)
	end
	local where = alive(k, b, { from = m.hit, turn = turn, hits = { { m.hit, 0.8 }, { pop, 1.2 } }, wave = { { turn + 0.2, turn + 0.65 } }, hug = { { from = h - 0.15, to = pop, power = 1.05 } }, squash = function(now: number): number
		return -0.12 * hill(now, h - 0.3, h, pop, pop + 0.2) + 0.1 * tug(now)
	end, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.18 * hill(now, h - 0.25, h, pop - 0.03, pop + 0.05) - 0.2 * tug(now) - 0.35 * hill(now, pop, pop + 0.12, pop + 0.25, pop + 0.6)
	end, hops = { { pop + 0.85, 1.3 } } })
	k:cue(m.hit, "peck", 1.1)
	k:cue(m.hit + 0.06, "roar", 0.8)
	ouch(k, m.hit + 0.02, 1.2)
	k:look(m.hit, "", 0)
	local long = clamp(0.16 * k.h, 1.6, 2.8)
	b:rod(0.15 * long, NEEDLE, function(now: number): (Vector3?, Vector3?) -- заноза
		if now < m.hit or now > pop + 1.5 then
			return nil, nil
		end
		local d = V3(0, 0.15, -1).Unit
		if now < pop then
			local p = b:tip(snout)
			return p, p + d * long
		end
		local p = where(now, V3(1.2, 6.6, -1.9)) -- держит трофей
		return p, p + V3(0.25, 1, 0).Unit * long
	end)
	k:pose(turn + 0.05, turn + 0.25, h - 0.3, h, { ears = -0.8, shut = 0.4, head = 0.04, tilt = 0.08 * k.dir }) -- мамочки
	if k.s == "toxic_angler" then -- удочка за спину, иначе приманка висит перед кактусом
		k:raw(function(now: number, out: { [string]: Vector3 })
			local back = hill(now, h - 0.9, h - 0.3, pop + 0.3, pop + 1)
			out.Rod1 = (out.Rod1 or V3(0, 0, 0)) + V3(0.95 * back, 0, 0)
			out.Rod2 = (out.Rod2 or V3(0, 0, 0)) + V3(0.5 * back, 0, 0)
		end)
	end
	Craft.lay(k, plan.point, plan, h - 0.45, h, pop - 0.02, pop + 0.2, grab, 1.1)
	k:pose(pull, pull + 0.15, pop - 0.05, pop + 0.03, { shut = 1, ears = -1, tail = -0.3 })
	k:curve(pull, pop, "neck", function(now: number): number
		return -0.035 * tug(now)
	end)
	k:cue(pull + 0.12, "leaves", 0.5)
	k:cue(pull + 0.62, "leaves", 0.7)
	k:cue(pull + 0.15, "yip", 0.6)
	k:cue(pop, "toss", 1.3)
	k:cue(pop, "gust", 0.5)
	b:burst(pop, function()
		return b:tip(snout)
	end, 18, "spark", { speed = 15, spread = 130 })
	k:pose(pop, pop + 0.1, pop + 0.25, pop + 0.6, { neck = 0.16, head = 0.08, ears = 1, tail = 0.5 })
	hearts(b, pop + 0.6, crown(where))
	Craft.aside(k, pop + 0.25, 0.5, 0.1)
	k:look(pop + 0.7, "owner", 0.7)
	Ways.joy(k, pop + 0.8, pop + 1.6)
	return Ways.shed(k, b, pop + 0.85)
end

-- Выросшие кошки и волк: потрогал лапой, ОЙ! Заноза. Поджал лапу, показывает: больно. Кактус подъехал, ухватился, раз, два, ЧПОК.
local function thorn(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = Craft.walk(k, t, Craft.room(k, 0, 0.2, 0.15 + 0.07 * k.h))
	local stand = k:last()[3]
	local l = k:front(k.dir)
	local home = V3(l.a.X, 0, stand + l.a.Z)
	local skin = Craft.skin(k)
	local reach = min(home.Z - c.Z - skin(2.6) - 0.55, 0.75 * k.len)
	local poke = V3(0.55 * home.X, 0.34 * k.len + 0.8, home.Z - reach)
	local h = go + 0.6
	local show = V3(0.75 * home.X, 0.46 * k.len + 0.6, home.Z - 0.06 * k.len) -- держит на весу, поджал к себе
	local turn = h + 0.35
	local near = h + 1.05
	local pull = near + 0.3
	local pop = pull + 1
	local down = pop + 0.6
	local slip = max(0, show.Z - 5.5 - 0.06 * k.len - c.Z)
	local function tug(now: number): number
		return max(0, sin((now - pull) * 2 * pi / 0.5)) * hill(now, pull, pull + 0.05, pop - 0.03, pop)
	end
	local function paw(now: number): Vector3
		local hurt = hill(now, h + 0.1, h + 0.25, near - 0.1, near)
		return show + V3(0, 0.05 * k.len * sin(now * 15) * hurt, -0.05 * k.len * tug(now))
	end
	k:paw(l, h - 0.5, down, { { h - 0.12, poke + V3(0, 0.12 * k.len, 0.14 * k.len), -0.3 }, { h, poke, 0, hit = true }, { h + 0.2, show + V3(0, 0.12 * k.len, 0.1 * k.len), -0.5 }, { h + 0.4, paw, -0.5 }, { pop, paw, -0.5 }, { pop + 0.12, show + V3(0, 0.14 * k.len, 0.05 * k.len), -0.5 }, { down, function(now: number): Vector3
		return k:home(l, now)
	end, 0, hit = true } })
	local where = alive(k, b, { from = h, turn = turn, hits = { { h, 0.8 }, { pop, 1.2 } }, wave = { { turn + 0.1, near - 0.2 } }, hug = { { from = near - 0.1, to = pop, power = 1.05 } }, slide = function(now: number): (Vector3, number)
		return V3(poke.X, 0, slip) * hill(now, near - 0.4, near, pop + 0.7, pop + 1.2), 0
	end, squash = function(now: number): number
		return -0.06 * hill(now, near - 0.1, near + 0.1, pop, pop + 0.2) - 0.08 * tug(now)
	end, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.1 * hill(now, near - 0.2, near, pop - 0.03, pop + 0.05) - 0.22 * tug(now) - 0.35 * hill(now, pop, pop + 0.12, pop + 0.25, pop + 0.6)
	end, hops = { { pop + 0.72, 0.9 }, { pop + 1.3, 1.2 } } })
	k:cue(h, "peck", 1.1)
	k:cue(h + 0.06, "roar", 0.8)
	ouch(k, h + 0.04, 1.2)
	k:look(h, "", 0)
	local long = clamp(0.17 * k.h, 1.7, 2.8)
	b:rod(0.15 * long, NEEDLE, function(now: number): (Vector3?, Vector3?) -- заноза
		if now < h or now > pop + 1.5 then
			return nil, nil
		end
		if now < pop then
			local p = b:bone(l.bones[#l.bones])
			local d = V3(0, 0.35, -1).Unit
			return p, p + d * (long + 0.12 * k.len)
		end
		local p = where(now, V3(1.2, 6.6, -1.9)) -- держит трофей
		return p, p + V3(0.25, 1, 0).Unit * long
	end)
	k:pose(h + 0.45, h + 0.65, pull - 0.1, pull + 0.05, { neck = -0.12, look = -0.18 * k.dir, ears = -0.8, tilt = 0.14 * k.dir, shut = 0.3 }) -- глядите, что сделали
	k:cue(h + 0.6, "yip", 0.7)
	k:pose(pull, pull + 0.15, pop - 0.05, pop + 0.03, { shut = 1, ears = -1, tail = -0.3, neck = 0.08, look = 0.4 * k.dir }) -- отвернулся, боится
	k:cue(pull + 0.12, "leaves", 0.5)
	k:cue(pull + 0.62, "leaves", 0.7)
	k:cue(pull + 0.15, "yip", 0.6)
	k:cue(pop, "toss", 1.3)
	k:cue(pop, "gust", 0.5)
	b:burst(pop, paw, 18, "spark", { speed = 15, spread = 130 })
	k:pose(pop, pop + 0.1, pop + 0.25, pop + 0.6, { neck = 0.14, head = 0.06, ears = 1, tail = 0.5 })
	k:cue(down, "thud", 0.8)
	hearts(b, pop + 0.6, crown(where))
	k:look(down + 0.15, "owner", 0.7)
	Ways.joy(k, down + 0.25, down + 1)
	return Ways.shed(k, b, down + 0.25)
end

-- Выросшие прыгуны решили присесть, не глядя куда. Ууу... ОЙ! Свечой вперёд, на заду иголки. Кактус машет: места мало, но заходи.
local function seat(k: any, b: any): any
	local t = 0.15 * Craft.notice(k)
	local LEAN = 0.1
	k.straight = true
	local z = Craft.rump(k, LEAN)
	local h = k:leap(max(0.35, t), 0, z + 0.8, 0, 0.14 * k.h, pi * k.dir) + 0.75 -- развернулся прыжком
	local ow = h + 0.22
	local far = z + 0.3 * k.h
	local land = k:leap(ow + 0.05 - k.body.sink, 0, far, 0, 0.22 * k.h, 0) -- в воздухе развернулся: что это было?!
	local where = alive(k, b, { from = h, hits = { { h, 0.9 } }, turn = land, squash = function(now: number): number
		return 0.24 * hill(now, h - 0.03, h + 0.1, ow, ow + 0.08) + (if now > ow then -0.2 * exp(-5 * (now - ow)) * cos((now - ow) * 20) else 0)
	end, wave = { { land + 0.2, land + 1.3 } } })
	k:look(t, "", 0)
	k:look(h - 0.6, "owner", 0.8)
	k:pose(h - 0.5, h, ow, ow + 0.12, { pitch = LEAN, hinge = -1, lift = -0.05, shut = 0.9, neck = 0.05, tail = -0.4 })
	k:pose(h - 0.85, h - 0.65, h - 0.15, h + 0.1, { tail = -0.9 }) -- садится: хвост вверх, не сквозь кактус
	k:cue(h, "leaves", 0.8)
	k:cue(h, "thud", 0.6)
	k:look(ow, "", 0)
	k:pose(ow, ow + 0.1, land - 0.05, land + 0.25, { neck = 0.24, head = 0.12, ears = 1, tail = 0.8, spread = 0.7, jaw = -0.9 })
	k:cue(ow, "roar", 1.2)
	k:cue(ow, "yip", 1.2)
	k:cue(land, "thud", 1.8)
	k:snow(land, V3(0, 0, far), 0.4 * k.h, 1)
	local function hips(): Vector3
		return b:tip("rump")
	end
	pins(k, b, ow, land + 1.05, hips, V3(0, 0.5, -0.8), 5)
	Craft.wring(k, land + 0.75, land + 1.4, 0.8)
	hearts(b, land + 0.9, crown(where), 5)
	k:look(land + 0.15, "thing", 0.8)
	return Ways.shed(k, b, land + 1.3)
end

-- Шутка: обнял и не отпускает. Зверь пятится, а кактус едет за ним. Дёрнулся: отпустил, помахал и поскакал домой.
local function cling(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local face = V3(0, clamp(0.62 * k.h, 2.4, 4.4), c.Z + (if k.s == "yeti_king" then 3.1 else 2.3))
	local plan = Craft.best(k, { "nose" }, face, 0.3)
	local h = max(t + 0.5, Craft.come(k, t, plan, 0.42))
	local tug = h + 0.8
	local far = 0.16 * k.h + 1.2
	if k.air then
		k:wait(tug)
		k:glide(tug + 0.9, 0, plan.y, plan.z + far)
	else
		k:wait(tug)
		k:go(tug, 0, plan.z + far, 0, 0.8)
	end
	local stop = k:last()[1]
	local free = stop + 0.55
	local function drag(now: number): number
		return if now < tug then 0 else max(0, k.path(now).at.Position.Z - plan.z)
	end
	local where = alive(k, b, { from = t, turn = t + 0.02, hug = { { from = h, to = free, pat = 0.4 } }, wave = { { free + 0.35, free + 0.95 } }, slide = function(now: number): (Vector3, number)
		if now < free then
			return TOWARD * drag(now), 0
		end
		return TOWARD * far * (1 - ease((now - free - 0.95) / 0.6)), 0
	end, lean = function(now: number): (Vector3, number)
		return TOWARD, 0.2 * hill(now, h, h + 0.2, free, free + 0.25) + 0.06 * sin(now * 25) * hill(now, stop, stop + 0.1, free - 0.05, free)
	end, hops = { { free + 0.95, 0.8 }, { free + 1.28, 0.6 } } })
	k:look(t, "", 0)
	Craft.lay(k, plan.point, plan, h - 0.36, h, tug - 0.05, tug + 0.2, face, 1)
	k:cue(h, "leaves", 0.8)
	hearts(b, h + 0.3, crown(where), 5)
	k:pose(h + 0.1, h + 0.25, tug - 0.1, tug, { shut = 0.9, tail = 0.4 })
	k:pose(tug - 0.05, tug + 0.1, free - 0.1, free, { ears = -0.9, tail = -0.3, jaw = -0.2 }) -- ну всё, пусти
	k:cue(tug + 0.05, "yip", 0.6)
	k:cue(tug + 0.1, "dig", 0.8)
	b:spray(tug, stop, 0.08, function(now: number)
		return where(now, V3(0, 0.2, 0))
	end, 3, "snow")
	k:cue(stop + 0.15, "yip", 0.8)
	k:pose(free - 0.03, free + 0.08, free + 0.2, free + 0.5, { neck = 0.16, ears = 0.8, slide = 0.05 })
	k:cue(free, "toss", 0.8)
	k:look(free + 0.5, "owner", 0.8)
	k:pose(free + 0.6, free + 0.75, free + 1.1, free + 1.35, { tilt = 0.22 * k.dir, ears = 0.4 })
	return Ways.shed(k, b, free + 1.1)
end

return {
	cactus = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.big then
			if k.kind == "paw" then
				return thorn(k, b)
			elseif k.kind == "hop" then
				return seat(k, b)
			end
			return splinter(k, b)
		elseif k.joke and k.s ~= "sand_moloch" then
			return cling(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
