--!nonstrict
-- Пруд с ледяной уткой: вода плещет, проседает, бьёт столбом, а утка на круге катается на всём этом и ни разу не пугается.
local Bow = require(script.Parent.Bow)
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs, floor = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs, math.floor
local ease, hill = Kit.ease, Kit.hill
local WET = 0.55 -- высота воды
local DUCK = V3(-2.2, 0.45, 1.7) -- где утка в покое, оси вещи
local SEAT = 0.5 -- на сколько круг утки ниже её оси

type Pool = {
	hits: { { number } }, -- { секунда, сила }: шлёпнули по воде
	level: ((number) -> number)?, -- сколько воды: 1 полный, 0 пусто
	drift: { { any } }?, -- { секунда, место }: куда утку прибило, оси сцены
	duck: ((number, CFrame) -> CFrame?)?, -- утка не на воде: где она (оси сцены, мордой к -z). nil: на воде
}
-- Пруд живой. Возвращает, где утка (оси сцены).
local function pool(k: any, o: Pool): (number) -> CFrame
	local c = k:at(0, 0, 0)
	local turn: CFrame = k.thing.Rotation
	local home = k:at(DUCK.X, DUCK.Y, DUCK.Z)
	local first = o.hits[1][1]
	local function heave(t: number): (number, number) -- вода ходит: высота и крен
		local up, lean = 0, 0
		for _, q in o.hits do
			local u = t - q[1]
			if u > 0 then
				up += q[2] * exp(-2.6 * u) * sin(11 * u) * min(1, 8 * u)
				lean += q[2] * exp(-1.6 * u) * sin(6.5 * u + 0.6) * min(1, 6 * u)
			end
		end
		return up, lean
	end
	local function afloat(t: number): CFrame
		local up, lean = heave(t)
		local p = home
		for i, q in o.drift or {} do
			local from = if i == 1 then first else (o.drift :: any)[i - 1][1]
			p = p:Lerp(q[2], ease((t - from) / (q[1] - from)))
		end
		local low = if o.level then 1 - o.level(t) else 0
		return CF(p + V3(0, 0.42 * up - 0.32 * low, 0)) * A(0.16 * lean, 0.25 * lean, 0.2 * lean)
	end
	local function duck(t: number): CFrame
		local water = afloat(t)
		if o.duck then
			local at = o.duck(t, water)
			if at then
				return at
			end
		end
		return water * turn
	end
	for _, q in o.hits do -- плеск негромкий, но у каждой волны свой
		k:cue(q[1] - 0.02, "gust", 0.12)
	end
	k:toy("Duck", function(t: number): (CFrame, Vector3?)
		if t < first then
			return CFrame.identity, nil
		end
		local at = turn:Inverse() * (duck(t) - home)
		return CF(at.Position) * at.Rotation, nil
	end)
	k:toy("Water", function(t: number): (CFrame, Vector3?)
		if t < first then
			return CFrame.identity, nil
		end
		local up, lean = heave(t)
		local full = if o.level then o.level(t) else 1
		local r = 0.55 + 0.45 * min(1, full) -- пруд мелеет к середине
		return CF(0, -0.42 * (1 - full) + 0.1 * up, 0) * A(0.035 * lean, 0, 0.03 * lean), V3(r, 1 + max(-0.5, 0.8 * up), r)
	end)
	if o.level then -- вода ушла: белый лёд, галька и рыбка, которая бьётся, пока воду не вернут
		local b, floorY = k.bits, 0.16
		local function dry(t: number): boolean
			return t > first and (o.level :: any)(t) < 0.8
		end
		b:put("disc", V3(10.6, 0.34, 10.6), "F4FAFF", function(t: number): (any, any)
			return if dry(t) then V3(c.X, floorY, c.Z) else nil, nil
		end)
		for i, q in { { 2.9, 1.2, 0.9, "9FB4C8" }, { 3.3, 0.2, 0.6, "C3CFDB" }, { -0.6, -2.8, 1, "8EA6BD" }, { 0.5, 3.2, 0.7, "B4C4D4" }, { -3.1, -1.4, 0.75, "9FB4C8" } } do
			b:put("box", V3(1.2, 0.6, 1) * q[3], q[4], function(t: number): (any, any)
				return if dry(t) then CF(c.X + q[1], floorY + 0.3, c.Z + q[2]) * A(0, i * 1.3, 0) else nil, nil
			end)
		end
		b:put("fish", 1.9, "FF9A3D", function(t: number): (any, any)
			if not dry(t) then
				return nil, nil
			end
			local u = (t - first) * 9
			return CF(c.X + 1 + 0.3 * sin(u * 0.31), floorY + 0.5 + 0.9 * abs(sin(u)), c.Z + 0.6) * A(0.3, u * 0.35, 0.5 * cos(u)), nil
		end)
	end
	k:look(0, "thing", 0.9)
	return duck
end
-- Вода встала стеной от места p: крупные капли веером и брызги.
local function wall(k: any, b: any, t: number, p: Vector3, power: number)
	k:cue(t, "spout", 0.9 * power)
	b:burst(t, p, 26, "water", { speed = 22 * power, spread = 55, size = 1.1 })
	b:burst(t + 0.06, p, 14, "water", { speed = 13 * power, spread = 85, size = 1.4 })
	local n = 12
	for i = 1, n do
		local a = 2 * pi * i / n + 0.3 * sin(i * 5)
		local far = (3.6 + 1.3 * sin(i * 3.7)) * (0.6 + 0.4 * power)
		local up = (4.2 + 1.6 * cos(i * 2.9)) * power
		local z = t + 2 * math.sqrt(2 * up / 60) + 0.05
		local w = (1.05 + 0.45 * sin(i * 2.1)) * (0.7 + 0.3 * power)
		b:put("ball", w, if i % 3 == 0 then "D8F2FF" else "7CCBFA", function(now: number): (any, any)
			if now < t or now > z then
				return nil, nil
			end
			local u = (now - t) / (z - t)
			return b:fly(p, p + V3(cos(a) * far, -0.3, sin(a) * far), t, z, up, now), (0.6 + 0.4 * hill(u, 0, 0.3, 0.6, 1)) * V3(1, 1.25, 1)
		end, 0.15)
	end
end
-- Утка взлетела с воды в a и плюхнулась в z.
local function hop(a: number, z: number, up: number, turns: number): (number, CFrame) -> CFrame?
	return function(t: number, water: CFrame): CFrame?
		if t < a or t > z then
			return nil
		end
		local u = (t - a) / (z - a)
		return water * CF(0, 4 * up * u * (1 - u), 0) * A(0, turns * 2 * pi * u, 0.3 * sin(u * 2 * pi))
	end
end
local function near(k: any, x: number, deep: number): Vector3 -- вода у ближнего края
	local c = k:at(0, 0, 0)
	return V3(x, WET, c.Z + 4.9 - deep)
end
local function dip(k: any, t: number, hold: number, ways: { string }?, deep: number?): any -- нагнулся мордой в воду
	return Craft.bump(k, t, { y = if k.big and k.air then WET + 0.05 * k.h else WET, r = 4.6 - (deep or 0), soft = 9, hold = hold, ways = ways or { "nose" } })
end

local SCENE: { [string]: (any, any) -> any } = {}

-- Хищник: встал и рухнул передними в воду. Вода стеной, утка взлетела и села обратно.
function SCENE.paw(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.slam(k, t, { y = WET, r = 4.6, soft = 9, hold = 0.12 })
	local h = m.hit
	local up = 5 + 0.45 * k.h
	local z = h + 2 * math.sqrt(2 * up / 60)
	local spit = z + 0.42
	local duck = pool(k, { hits = { { h, 1.4 }, { z, 0.7 }, { spit, 0.25 } }, duck = hop(h, z, up, 1) })
	k:cue(h, "thud", 0.8)
	wall(k, b, h, V3(0, WET, m.p.Z - 0.5), 1.25)
	k:pose(h + 0.02, h + 0.1, h + 0.25, h + 0.5, { shut = 1, ears = -0.8 })
	Craft.aside(k, m.free + 0.45, 0.4, 0.2)
	k:look(h + 0.25, "", 0)
	k:pose(h + 0.25, h + 0.5, z - 0.35, z, { neck = 0.32, head = 0.12, ears = 0.8 }) -- следит за уткой
	k:pose(z - 0.1, z + 0.08, z + 0.2, z + 0.5, { neck = -0.12, ears = 0.9, tilt = 0.25 * k.dir })
	k:look(z, "thing", 0.9)
	k:cue(z, "chomp", 0.6)
	b:burst(z, k:at(DUCK.X, 0.6, DUCK.Z), 14, "water")
	-- Наклонился к ней, а она брызнула в ответ: отскочил.
	k:pose(z + 0.15, z + 0.35, spit + 0.05, spit + 0.16, { neck = -0.2, slide = -0.05, ears = 0.8, tail = 0.4 })
	k:cue(spit, "spout", 0.7)
	local wet = b:jet(spit, spit + 0.4, function(now: number): Vector3
		return duck(now).Position + V3(0, 0.9, 0)
	end, function()
		return b:tip("nose")
	end, 1.6, 0.6)
	b:burst(wet, function()
		return b:tip("nose")
	end, 16, "water", { speed = 12, spread = 80 })
	k:pose(wet - 0.02, wet + 0.08, wet + 0.35, wet + 0.6, { shut = 1, neck = 0.16, ears = -0.9 })
	local off = k:leap(max(wet + 0.05, k:last()[1]), 0, k:last()[3] + 0.3 * k.h, 0, 1.4 + 0.08 * k.h)
	k:cue(off, "yip", 0.8)
	k:pose(off, off + 0.08, off + 0.14, off + 0.4, { lift = -0.05, ears = -0.5 })
	return Ways.shed(k, b, off + 0.2, "water")
end

-- Копытный: шлёпнул копытом, волной прибило утку. Поддел её лбом и носит, как корону.
function SCENE.hoof(k: any, b: any): any
	local t = Craft.notice(k)
	local l = k:front(k.dir)
	local x = l.a.X * 0.6
	local rim = V3(x, 1.2, near(k, 0, -0.95).Z)
	local z0 = clamp(near(k, 0, -2.2).Z - l.a.Z, -0.6 * k.h, 0.5 * k.h)
	local go = Craft.walk(k, t, z0)
	local h = go + 0.5
	k:press(k.dir, h, h + 0.1, rim, 0.55 * k.len, 0.45) -- топает по бортику
	k:pose(h - 0.3, h - 0.1, h, h + 0.25, { neck = 0.12, ears = 0.5 })
	k:cue(h, "thud", 0.9)
	b:burst(h, rim, 8, "snow")
	b:burst(h, near(k, x, 0.4), 18, "water", { speed = 15 })
	local spot = near(k, 0, 1.1)
	local m = Craft.bump(k, h + 0.55, { y = 2, r = 4.2, soft = 9, hold = 0.12, ways = { "brow", "nose" } })
	local on = m.hit
	local toss = on + 2
	local z = toss + 0.75
	local down = near(k, -0.8 * k.dir, 2.6)
	local r = 0.05 * k.h
	pool(k, {
		hits = { { h, 0.9 }, { on, 0.3 }, { z, 0.9 } },
		drift = { { on - 0.05, spot }, { on + 0.6, down } },
		duck = function(now: number, water: CFrame): CFrame?
			if now < on or now > z then
				return nil
			end
			local crown = b:tip("brow") + V3(0, SEAT + r, 0.02 * k.h)
			if now < toss then
				local u = ease((now - on) / 0.25)
				return CF((water.Position):Lerp(crown, u)) * A(0, 0, 0.1 * sin(now * 9) * u) * water.Rotation:Lerp(CFrame.identity, u)
			end
			return CF(b:fly(crown, water.Position, toss, z, 0.15 * k.h + 1, now)) * A(-6.28 * ease((now - toss) / (z - toss)), 0, 0)
		end,
	})
	k:look(on, "", 0)
	Craft.aside(k, m.free + 0.05, 0.4, 0.2)
	k:pose(on + 0.05, on + 0.5, toss - 0.3, toss - 0.1, { neck = 0.12, chest = 0.05, ears = 0.5, tail = 0.4 }) -- горд
	k:curve(on + 0.4, toss - 0.2, "tilt", function(now: number): number
		return 0.1 * sin((now - on) * 6) * hill(now, on + 0.4, on + 0.7, toss - 0.4, toss - 0.2)
	end)
	for i = 0, 2 do
		Craft.step(k, on + 0.55 + 0.38 * i, if i % 2 == 0 then 1 else -1, 0.28)
	end
	k:pose(toss - 0.28, toss - 0.08, toss - 0.05, toss + 0.06, { neck = -0.2, lift = -0.03 })
	k:pose(toss - 0.04, toss + 0.1, toss + 0.2, toss + 0.5, { neck = 0.2, head = 0.1 })
	k:cue(toss, "toss", 0.6)
	k:look(toss + 0.3, "thing", 0.9)
	k:cue(z, "chomp", 0.8)
	b:burst(z, down, 18, "water", { speed = 18 })
	k:pose(z, z + 0.08, z + 0.2, z + 0.5, { shut = 1, neck = 0.08, ears = -0.5 })
	return Ways.shed(k, b, z + 0.3, "water")
end

-- Тяжёлый набирает полный хобот (или щёки) и пускает фонтан на себя.
function SCENE.heavy(k: any, b: any): any
	local t = Craft.notice(k)
	local trunk = k:has("trunk")
	local tool = if trunk then "trunk" else "nose"
	local q = Craft.calm(k)
	local m = dip(k, t, 0.35 + 0.4 * q, { tool })
	local h = m.hit
	local up = m.free + 0.6
	local z = up + 0.8 + 0.55 * q
	pool(k, { hits = { { h, 0.5 }, { m.free, 0.4 }, { up + 0.6, 0.5 } }, level = function(now: number): number
		return 1 - 0.55 * ease((now - h - 0.05) / (m.free - h)) + 0.55 * ease((now - up - 0.5) / 1)
	end })
	local function from(): Vector3
		return if trunk then b:tip("trunk") else b:bite()
	end
	k:cue(h, "chomp", 0.8)
	b:spray(h + 0.1, m.free, 0.16, from, 5, "water", { speed = 7 }) -- булькает
	k:pose(h + 0.1, h + 0.35, m.free + 0.4, up, { shut = 0.7, chest = 0.03, lift = -0.02 })
	Craft.aside(k, m.free + 0.05, 0.5, 0.25)
	k:look(m.free, "", 0)
	if trunk then
		local high = k:tip("brow") + V3(0, 0.1 * k.h, -0.28 * k.h)
		Craft.show(k, "trunk", m.free + 0.1, up, z, z + 0.5, function(now: number): Vector3
			return Craft.at(k, now) * (high + V3(0.05 * k.h * sin(now * 7), 0, 0))
		end, 1.3)
	end
	k:pose(up - 0.35, up, z, z + 0.4, { neck = 0.3, head = 0.22, jaw = if trunk then -0.4 else -0.5, ears = 0.6, tail = 0.4, shut = 0.7 })
	k:cue(up, "spout", 1.2)
	b:jet(up, z, from, function(now: number)
		return b:tip("back") + V3(0.08 * k.h * sin(now * 5), 0, 0.1 * k.h * cos(now * 3))
	end, 0.3 * k.h + 1.5, 1.1, nil, 14)
	b:spray(up + 0.35, z + 0.4, 0.14, function()
		return b:tip("back")
	end, 8, "water", { speed = 11, spread = 80 })
	return Ways.shed(k, b, z + 0.3, "water")
end

-- Низкий: лакает длинным языком, язык прилип к утке. Тянет, утка на резинке, чмок, уехала крутиться.
function SCENE.low(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local z0 = max(Craft.room(k, 0, 0.05, 0.3), k:last()[3])
	local go = Craft.walk(k, t, z0)
	local one = go + 0.3 -- выстрелил языком и промахнулся
	local stick = one + 0.85
	local kiss = stick + 1.05
	local free = kiss + 0.3
	local home = k:at(DUCK.X, 1, DUCK.Z)
	local front = V3(0, 1.2, Craft.here(k):PointToWorldSpace(k:tip("nose")).Z - 1.6)
	local float = near(k, 0, 0.9)
	pool(k, {
		hits = { { one, 0.35 }, { stick, 0.5 }, { free, 0.9 } },
		drift = { { kiss - 0.35, float }, { free, float }, { free + 1.5, k:at(DUCK.X, DUCK.Y, DUCK.Z) } },
		duck = function(now: number, water: CFrame): CFrame?
			if now < kiss - 0.35 or now > free + 1.5 then
				return nil
			end
			local u = hill(now, kiss - 0.35, kiss, free - 0.02, free + 0.2)
			return CF(water.Position:Lerp(front, u)) * A(0.25 * u, 9 * ease((now - free) / 1.4), 0) * water.Rotation
		end,
	})
	local duck = function(now: number): Vector3
		return if now < kiss - 0.35 then home:Lerp(float + V3(0, 0.6, 0.6), ease((now - stick) / (kiss - 0.35 - stick))) else (float + V3(0, 0.6, 0.6)):Lerp(front + V3(0, 0.3, 0.7), ease((now - kiss + 0.35) / 0.35))
	end
	local past = home + V3(if home.X > 0 then -2.1 else 2.1, -0.4, 0.7) -- мимо утки
	local tongue = function(now: number): Vector3?
		if now > one - 0.12 and now < one + 0.26 then
			return b:bite():Lerp(past, hill(now, one - 0.12, one, one + 0.08, one + 0.26))
		end
		if now > stick - 0.12 and now < free then
			return b:bite():Lerp(duck(now), ease((now - stick + 0.12) / 0.12))
		end
		return nil
	end
	b:rod(0.4, "FF7D9C", function(now: number): (Vector3?, Vector3?)
		local p = tongue(now)
		return if p then b:bite() else nil, p
	end)
	k:pose(one - 0.45, one - 0.2, one - 0.16, one, { neck = 0.14, slide = 0.04, ears = 0.6, tail = 0.3 }) -- прицелился
	k:pose(one - 0.14, one, one + 0.12, one + 0.3, { jaw = -0.5, neck = -0.06, slide = -0.03 })
	k:cue(one, "chomp", 0.7)
	b:burst(one, past, 14, "water", { speed = 13 })
	k:pose(one + 0.2, one + 0.36, one + 0.5, stick - 0.18, { tilt = -0.35 * k.dir, shut = 0.5, neck = 0.08, tail = -0.2 }) -- не понял
	k:cue(stick, "peck", 0.9)
	k:pose(stick - 0.15, stick, free - 0.05, free + 0.1, { jaw = -0.5 })
	k:pose(stick, stick + 0.15, stick + 0.3, stick + 0.5, { ears = 0.9, shut = 0, tilt = 0.18 * k.dir })
	k:look(stick, "", 0)
	k:pose(stick + 0.25, kiss - 0.3, kiss - 0.2, kiss, { slide = 0.05, neck = 0.14, lift = -0.03, shut = 0.7, tail = 0.5 }) -- упёрся
	k:pose(kiss - 0.05, kiss + 0.05, free - 0.05, free + 0.08, { shut = 1, neck = -0.04 })
	k:cue(free, "yip", 0.8)
	b:burst(free, front, 6, "heart", { speed = 5 })
	b:burst(free, front, 10, "water")
	Ways.start(k, free + 0.02, 0.6)
	k:look(free + 0.35, "thing", 0.9)
	Ways.joy(k, free + 0.6, free + 1.4)
	return Ways.shed(k, b, free + 1.35)
end

-- Рука: зачерпнул двумя и вылил себе на макушку.
function SCENE.hand(k: any, b: any): any
	local arm = if k:has("armL") then "arm" else nil
	if not arm then
		return SCENE.heavy(k, b)
	end
	local t = Craft.notice(k)
	local wide = min(1.6, 0.13 * k.h)
	local plan = Craft.plan(k, "armL", near(k, 0, 0.6), 9)
	local go
	if k.air then
		k:wait(t)
		go = t + 0.45
		k:glide(go, 0, max(0, plan.y), plan.z)
	else
		go = Craft.walk(k, t, plan.z)
	end
	local h = go + 0.45
	local over = h + 0.65
	local z = over + 0.7
	pool(k, { hits = { { h, 0.8 }, { over + 0.4, 0.4 } }, level = function(now: number): number
		return 1 - 0.3 * ease((now - h) / 0.3) + 0.3 * ease((now - over - 0.2) / 0.8)
	end })
	k:pose(h - 0.35, h, h + 0.1, h + 0.45, { pitch = plan.tilt, hinge = -1, lift = -plan.drop })
	local function cup(): Vector3
		return (b:tip("armL") + b:tip("armR")) / 2
	end
	for _, side in { -1, 1 } do
		local low = near(k, side * wide, 0.6)
		k:touch(if side < 0 then "armL" else "armR", h - 0.35, h, z, z + 0.45, function(now: number): Vector3
			if now < h + 0.08 then
				return low
			end
			local u = ease((now - h - 0.08) / (over - h - 0.08))
			return low:Lerp(b:tip("brow") + V3(side * 0.09 * k.h, 0.14 * k.h, -0.1 * k.h), u) + V3(0, 0, -0.35 * k.h * u * (1 - u))
		end, 1.5)
	end
	k:cue(h, "chomp", 0.8)
	b:burst(h, near(k, 0, 0.6), 16, "water")
	b:put("ball", 0.2 * k.h, "7CCBFA", function(now: number): (any, any) -- пригоршня воды
		if now < h + 0.05 or now > over + 0.35 then
			return nil, nil
		end
		return cup(), V3(1, 0.6, 1) * (1 - ease((now - over) / 0.35))
	end, 0.2)
	b:spray(h + 0.15, over, 0.12, cup, 3, "water", { speed = 3 })
	k:cue(over, "spout", 0.8)
	b:jet(over, over + 0.45, cup, function()
		return b:tip("brow")
	end, 0.3, 1.3, nil, 7)
	b:spray(over + 0.08, z + 0.1, 0.09, function()
		return b:tip("brow")
	end, 9, "water", { speed = 12, spread = 80 })
	k:look(h, "", 0)
	k:pose(over - 0.2, over + 0.05, z, z + 0.3, { shut = 1, neck = 0.1, head = 0.08, ears = -0.4 })
	k:pose(over + 0.05, over + 0.2, z, z + 0.3, { lift = -0.03, tilt = 0.14 * k.dir })
	return Ways.shed(k, b, z + 0.35, "water")
end

-- Йети сел у края мордой к пруду, зачерпнул пригоршней и вылил на голову. Понравилось: вторую подбросил, и она упала дождём.
local function yeti(k: any, b: any): any
	local t = 0.1 * Craft.notice(k)
	local edge = near(k, 0, 0.1)
	local l = k:front(-1)
	local go, F, W = Craft.beside(k, t, clamp(near(k, 0, -2.3).Z - l.a.Z, -0.7 * k.h, 0.4 * k.h), edge, 0.3)
	local many = if k.big and (k.hurry or 0) > 0.8 then 1 else 2
	local beat = 1.6
	local first = go + 0.34
	local wide = min(1.8, abs(l.a.X) * 0.8)
	local hits, last = {}, first + (many - 1) * beat + 1.1
	for i = 0, many - 1 do
		table.insert(hits, { first + i * beat, 1 })
		table.insert(hits, { first + i * beat + 1.1, 0.5 })
	end
	pool(k, { hits = hits, level = function(now: number): number
		local full = 1
		for i = 0, many - 1 do
			local h = first + i * beat
			full -= 0.45 * (ease((now - h) / 0.3) - ease((now - h - 0.9) / 0.5))
		end
		return full
	end })
	local function hand(side: number, high: number): (number) -> Vector3
		return function(_: number): Vector3
			return b:tip("brow") + W * V3(side * 0.1 * k.h, high * k.h, -0.13 * k.h)
		end
	end
	local function cup(): Vector3
		return b:tip("brow") + W * V3(0, 0.15 * k.h, -0.12 * k.h)
	end
	for _, side in { -1, 1 } do
		local low = F * V3(side * wide, WET, edge.Z)
		local keys: { any } = {}
		for i = 0, many - 1 do
			local h = first + i * beat
			local over = h + 0.62
			table.insert(keys, { h - 0.12, low + V3(0, 1.4, 0.2), -0.2 })
			table.insert(keys, { h, low, 0, hit = true })
			table.insert(keys, { h + 0.08, low, 0 })
			table.insert(keys, { over, hand(side, if i == 1 then 0.24 else 0.12), 0.9 })
			table.insert(keys, { over + 0.5, hand(side, if i == 1 then 0.3 else 0.12), 0.9 })
		end
		k:paw(k:front(side), first - 0.45, last + 0.45, keys)
	end
	for i = 0, many - 1 do
		local h = first + i * beat
		local over = h + 0.62
		local z = over + 0.55
		Craft.squat(k, h - 0.42, h - 0.1, h + 0.08, h + 0.4)
		Craft.sit(k, h + 0.1, over - 0.05, z - 0.1, z + 0.22)
		k:cue(h, "thud", 0.6)
		k:cue(h, "chomp", 0.8)
		b:burst(h, F * V3(0, WET, edge.Z), 24, "water", { speed = 18 })
		k:cue(over, "spout", 1.1)
		if i == 0 then
			b:jet(over, z - 0.05, cup, function()
				return b:tip("brow")
			end, 0.5, 2, nil, 8)
		else
			for n = 1, 9 do -- подбросил: капли с кулак вверх и на него же
				local a = n * 2.4
				local r = (0.05 + 0.02 * (n % 4)) * k.h
				local down = over + 0.62 + 0.03 * (n % 5)
				b:put("ball", 0.75 + 0.05 * k.h, if n % 3 == 0 then "D8F2FF" else "7CCBFA", function(now: number): (any, any)
					if now < over or now > down then
						return nil, nil
					end
					return b:fly(cup, function()
						return b:tip("brow") + V3(cos(a) * r, 0, sin(a) * r)
					end, over, down, 0.16 * k.h + 0.4 * (n % 3), now), nil
				end, 0.1)
			end
		end
		b:spray(over + (if i == 0 then 0.08 else 0.6), z + 0.25, 0.09, function()
			return b:tip("brow")
		end, 12, "water", { speed = 14, spread = 80 })
		k:pose(over - 0.1, over + 0.1, z, z + 0.3, { shut = if i == 0 then 1 else 0.3, jaw = -0.55, ears = -0.4, neck = 0.1 * i })
	end
	k:look(first, "", 0)
	k:cue(last, "howl", 0.6)
	return Ways.shed(k, b, last + 0.2, "water")
end

-- Птица: набрала в клюв, запрокинула голову, ещё раз; потом хлопнула крыльями по воде.
function SCENE.bird(k: any, b: any): any
	local t = Craft.notice(k)
	local m = dip(k, t, 0.14)
	local h = m.hit
	local two = h + 1.05
	local slap = two + 1.05
	pool(k, { hits = { { h, 0.35 }, { two, 0.35 }, { slap, 0.9 }, { slap + 0.32, 0.9 }, { slap + 0.64, 1 } } })
	Craft.lay(k, "nose", Craft.find(k, { y = WET, r = 4.6, soft = 9, ways = { "nose" } }), two - 0.35, two, two + 0.14, two + 0.45, m.p, 0.85)
	for _, q in { h, two } do
		k:cue(q, "peck", 0.7)
		b:burst(q, m.p, 8, "water", { speed = 9 })
		k:pose(q + 0.2, q + 0.42, q + 0.62, q + 0.78, { neck = 0.42, head = 0.3, shut = 0.8 }) -- запрокинула
		k:curve(q + 0.4, q + 0.7, "jaw", function(now: number): number
			return -0.22 * abs(sin((now - q) * 20))
		end)
		b:spray(q + 0.2, q + 0.5, 0.1, function()
			return b:bite()
		end, 2, "water", { speed = 2 })
	end
	k:look(h, "", 0)
	k:pose(slap - 0.3, slap - 0.12, slap + 0.7, slap + 1, { neck = 0.16, ears = 0.4, tail = 0.5 })
	for i = 0, 2 do -- крыльями по воде
		local a = slap + i * 0.32
		k:pose(a - 0.2, a - 0.08, a - 0.06, a, { beat = 0.9, spread = 0.7 })
		k:pose(a - 0.06, a + 0.02, a + 0.05, a + 0.14, { beat = -0.55, spread = 0.7 })
		k:cue(a, "chomp", 0.9)
		b:burst(a, near(k, -1.6, 0.6), 14, "water", { speed = 19, spread = 45 })
		b:burst(a, near(k, 1.6, 0.6), 14, "water", { speed = 19, spread = 45 })
	end
	return Ways.shed(k, b, slap + 0.85, "water")
end

-- Парящий: взмыл, плашмя брюхом в пруд, вода стеной, вынырнул бочкой под струями.
function SCENE.fly(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local s = k:last()
	local mid = c.Z - (k:tip("belly").Z + k:tip("rump").Z) / 2 * 0.5
	mid = max(mid, s[3] - 1.3 * k.h)
	local hang = Craft.hover(k)
	local top = t + 0.75
	local h = top + 0.42
	k:wait(t)
	k:glide(top, 0, 0.42 * k.h + 1.5, mid + 0.12 * k.h)
	k:glide(h, 0, 0.45 - hang, mid)
	k:pose(t, t + 0.3, top - 0.1, top + 0.15, { pitch = 0.3, tail = 0.4, beat = 0.6 })
	k:pose(top - 0.05, top + 0.2, h, h + 0.3, { pitch = -0.06, spread = 0.8, beat = 0.6, jaw = -0.3 })
	local high = max(Craft.clear(k), 0.25 * k.h)
	local out = h + 0.75
	k:glide(h + 0.22, 0, 0.3 - hang, mid)
	k:glide(out, 0, high, mid + 0.05 * k.h)
	local up = 5 + 0.3 * k.h
	local z = h + 2 * math.sqrt(2 * up / 60)
	pool(k, { hits = { { h, 1.5 }, { out - 0.3, 0.6 }, { z, 0.6 } }, duck = hop(h, z, up, 1.5), level = function(now: number): number
		return 1 - 0.8 * hill(now, h, h + 0.12, h + 0.3, h + 1.1) -- на миг весь пруд в воздухе
	end })
	k:cue(h, "thud", 1.2)
	wall(k, b, h, V3(0, WET, c.Z), 1.5)
	b:burst(h, V3(0, WET, c.Z + 3), 20, "water", { speed = 24, spread = 40 })
	k:pose(h, h + 0.08, h + 0.2, h + 0.45, { shut = 1, lift = -0.02, beat = 0.5 })
	k:look(h, "", 0)
	local back = out + 1.15
	k:glide(back, 0, high, max(s[3], Craft.room(k, 0, 0, 0.6)))
	if k.s == "crystal_dragon" then
		k:pose(out - 0.2, out + 0.1, back - 0.3, back, { neck = 0.2, roll = 0.25 * k.dir, tail = 0.4 })
	else
		Craft.roll(k, out - 0.05, back - 0.1, k.dir)
	end
	b:spray(h + 0.35, back, 0.12, function()
		return b:tip("back")
	end, 6, "water", { speed = 10, spread = 80 })
	k:cue(z, "chomp", 0.6)
	return Ways.shed(k, b, back + 0.05, "water")
end

-- Щупальца держатся за край. Набрал воды и выдул столб, утка танцует на самой верхушке.
function SCENE.tent(k: any, b: any): any
	local t = Craft.notice(k)
	local spot = near(k, 0, 0.8)
	local plan = Craft.plan(k, "tentAL", near(k, 0, 0.3), 9, 1.5)
	local go = t + 0.45 + 0.006 * k.h
	k:wait(t)
	k:glide(go, 0, max(0, plan.y), plan.z)
	local h = go + 0.3
	local full = h + 0.5
	local up = full + 0.5
	local z = up + 1.75
	local high = 0.55 * k.h + 3
	for _, name in { "tentAL", "tentAR" } do
		local x = (if name == "tentAL" then -1 else 1) * min(2.6, 0.17 * k.h)
		k:touch(name, h - 0.4, h, z, z + 0.4, function(now: number): Vector3 -- сосёт концами, потом держится за край
			return near(k, x, 0.3):Lerp(V3(x * 1.2, 1.5, near(k, 0, -0.9).Z), ease((now - full) / 0.4))
		end, 1.5)
	end
	local function tall(now: number): number
		return high * hill(now, up, up + 0.3, z - 0.1, z + 0.35) + 0.35 * sin(now * 9) * hill(now, up + 0.3, up + 0.5, z - 0.3, z)
	end
	pool(k, {
		hits = { { h, 0.4 }, { up, 0.7 }, { z + 0.3, 1 } },
		drift = { { up - 0.1, spot } },
		level = function(now: number): number
			return 1 - 0.5 * ease((now - h) / (full - h)) + 0.5 * ease((now - up) / 1.6)
		end,
		duck = function(now: number, water: CFrame): CFrame?
			if now < up or now > z + 0.35 then
				return nil
			end
			return CF(water.Position + V3(0.35 * sin(now * 4), tall(now), 0)) * A(0.12 * sin(now * 7), now * 5, 0.12 * cos(now * 6)) * water.Rotation
		end,
	})
	k:cue(h, "chomp", 0.7)
	b:spray(h + 0.1, full, 0.13, near(k, 0, 0.3), 5, "water", { speed = 6 })
	k:pose(h, h + 0.3, full, up, { lift = -0.02, spread = 0.4, shut = 0.6 })
	k:pose(up - 0.12, up + 0.05, z, z + 0.3, { neck = 0.1, jaw = -0.4, slide = 0.02 })
	k:cue(up, "spout", 1.3)
	b:column(1.25, function(now: number): (Vector3?, Vector3?)
		local y = tall(now)
		if y < 0.3 then
			return nil, nil
		end
		local x = 0.18 * sin(now * 4)
		return V3(x, WET - 0.1, spot.Z), V3(x, WET + y, spot.Z)
	end)
	b:spray(up + 0.1, z, 0.09, function(now: number)
		return V3(0, WET + tall(now), spot.Z)
	end, 8, "water", { speed = 10, spread = 85 })
	k:look(up, "", 0)
	k:pose(up + 0.3, up + 0.6, z - 0.2, z + 0.1, { ears = 0.5, roll = 0.04 * k.dir })
	k:cue(z + 0.33, "chomp", 0.9)
	b:burst(z + 0.33, spot, 20, "water", { speed = 18 })
	Craft.aside(k, z + 0.3, 0.6, 0.2)
	return Ways.shed(k, b, z + 0.6, "water")
end

-- Прыгун: бомбочкой в середину. Вода наружу, утка вверх, вынырнул, отпрыгнул и вытряхнул ухо.
function SCENE.hop(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local mid = k.foot.mid
	local floor = 0.35
	local aside = (k:at(DUCK.X, 0, DUCK.Z) - c).Unit * -1.5 -- рядом с уткой, не на неё
	local h = k:leap(t + 0.1, aside.X, c.Z - mid + aside.Z, floor, 0.5 * k.h + 1.5, 0)
	k:pose(h - 0.4, h - 0.2, h - 0.04, h + 0.1, { arms = 0.8, ears = 0.8, jaw = -0.4, spread = 0.7 })
	local up = 5 + 0.4 * k.h
	local z = h + 2 * math.sqrt(2 * up / 60)
	pool(k, { hits = { { h, 1.6 }, { z, 0.6 } }, duck = hop(h, z, up, 2), level = function(now: number): number
		return 1 - 0.75 * hill(now, h, h + 0.12, h + 0.35, h + 1.1)
	end })
	k:cue(h, "thud", 0.8)
	wall(k, b, h, V3(0, WET, c.Z), 1.5)
	k:pose(h, h + 0.1, h + 0.3, h + 0.6, { shut = 1, lift = -0.06, ears = -0.7 })
	k:look(h + 0.3, "", 0)
	k:pose(h + 0.4, h + 0.65, z - 0.1, z + 0.15, { neck = 0.25, ears = 0.6, arms = 0.5 }) -- где утка
	k:cue(z, "chomp", 0.7)
	b:burst(z, k:at(DUCK.X, 0.6, DUCK.Z), 14, "water")
	local off = z + 0.4
	local yaw = k:away()
	if yaw ~= 0 then
		off = k:bounce({ 0.6 }, 0.1, yaw) + 0.15
		off = max(off, z + 0.4)
	end
	local down = k:descend(off, 1.4 + 0.08 * k.h)
	k:cue(down, "thud", 0.5)
	b:burst(down, V3(0, 0.3, 0), 12, "water")
	b:spray(down + 0.15, down + 0.75, 0.13, function()
		return b:tip("back")
	end, 6, "water", { spread = 80 })
	k:finish(down + k.body.set * 0.6)
	return Bow.done(k)
end

-- Выросший выпил пруд до дна: утка легла на лёд. Икнул, и всё вернулось струёй обратно.
local function drinker(k: any, b: any, tool: string): any
	local q = Craft.calm(k)
	local t = 0.3 * Craft.notice(k)
	local m = dip(k, t, 0.65 + 0.5 * q, { tool }, 0.4)
	local h = m.hit
	local empty = m.free
	local burp = empty + 0.5 + 0.45 * q
	local high = 0.27 * k:tip("brow").Y -- струя выходит почти ровно и провисает
	local fall = math.sqrt(8 * high / 60)
	local wet = burp + fall -- долетела
	local z = burp + 0.7 + 0.35 * q
	local spot = V3(0, WET, k:at(0, 0, 0).Z + 0.5)
	local up = 0.22 * k.h
	local land = z + fall
	pool(k, {
		hits = { { h, 0.4 }, { wet, 0.8 }, { land, 0.8 } },
		level = function(now: number): number
			return 1 - ease((now - h - 0.1) / (empty - h - 0.1)) + ease((now - wet) / (z - burp))
		end,
		duck = function(now: number, water: CFrame): CFrame? -- утку крутит в воронке, потом подбрасывает
			if now > h and now < wet + 0.05 then
				return water * A(0, 7 * ease((now - h - 0.2) / (empty - h)), 0.35 * ease((now - empty + 0.2) / 0.25))
			elseif now >= wet + 0.05 and now < land then
				local u = (now - wet - 0.05) / (land - wet - 0.05)
				return water * CF(0, 4 * up * u * (1 - u), 0) * A(0, 7 + 5.6 * u, 0.35 * (1 - ease(u * 2)))
			end
			return nil
		end,
	})
	local function mouth(): Vector3
		return if tool == "trunk" then b:tip("trunk") else b:bite()
	end
	for i = 0, floor((empty - h - 0.35) / 0.26) do -- глотает: шея ходит
		k:cue(h + 0.15 + i * 0.26, "chomp", 0.6)
		k:pose(h + 0.1 + i * 0.26, h + 0.2 + i * 0.26, h + 0.22 + i * 0.26, h + 0.34 + i * 0.26, { lift = 0.012, chest = 0.02 })
	end
	b:spray(h, empty, 0.2, m.p, 6, "water", { speed = 9 })
	Craft.aside(k, empty + 0.05, 0.4, 0.2)
	k:look(empty, "", 0)
	k:pose(empty + 0.1, empty + 0.4, burp - 0.25, burp - 0.05, { neck = 0.1, shut = 1, tilt = 0.12 * k.dir, ears = 0.5 }) -- доволен
	k:pose(burp - 0.3, burp - 0.1, burp - 0.06, burp + 0.05, { neck = 0.24, head = 0.1, lift = 0.015, ears = 0.9 })
	k:pose(burp - 0.02, burp + 0.1, z, z + 0.3, { neck = 0.02, jaw = -0.7, slide = 0.03, ears = -0.5 })
	k:cue(burp, "spout", 1.5)
	if tool == "trunk" then
		Craft.show(k, "trunk", burp - 0.4, burp, z, z + 0.4, function(now: number): Vector3
			return Craft.at(k, now) * (k:tip("brow") + V3(0, 0, -0.36 * k.h + 0.02 * k.h * sin(now * 20)))
		end, 1.3)
	end
	b:jet(burp, z, mouth, spot, high, clamp((if tool == "trunk" then 0.048 else 0.062) * k.h, 0.9, 2.1), nil, 16)
	b:spray(wet, land, 0.12, spot, 10, "water", { speed = 18, spread = 65, size = 1.1 })
	k:cue(land, "chomp", 0.9)
	b:burst(land, k:at(DUCK.X, 0.6, DUCK.Z), 18, "water", { speed = 18 })
	k:pose(z + 0.15, z + 0.3, z + 0.7, z + 1, { tilt = -0.2 * k.dir, neck = 0.08, ears = 0.8 })
	return Ways.shed(k, b, z + 0.55)
end

-- Кому до воды не нагнуться: топнул, и пруд выскочил из берегов вместе с уткой. Понравилось: топает ещё, в тот миг, когда она села.
local function stomp(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = Craft.near(k, t)
	local four = #k.legs > 2 and not k.air
	local first = go + (if k.air then 0.75 + 0.008 * k.h elseif four then 0.75 else 0.6)
	local up = 8 + 0.25 * k.h
	local fly = 2 * math.sqrt(2 * up / 60)
	local many = clamp(floor((k.long - 1.3 - first) / (fly + 0.08)), 1, 3)
	local hits, falls = {}, {}
	for i = 0, many - 1 do
		local h = first + i * (fly + 0.08)
		local a, p = h + 0.08, 1 + 0.12 * i
		if k.air then
			local s = k:last()
			Craft.flop(k, max(s[1], h - 0.75 - 0.008 * k.h))
		elseif four then
			k:rear(h - 0.7, h - 0.25, h, if #k.legs > 4 then 0.14 else 0.32 + 0.05 * i)
		else
			k:pose(h - 0.6, h - 0.12, h - 0.08, h, { neck = 0.2, tail = 0.4 })
			k:pose(h - 0.05, h + 0.06, h + 0.12, h + 0.4, { neck = -0.18, lift = -0.05, tail = -0.4 })
		end
		k:cue(h, "thud", 1.6)
		k:cue(h, "gust", 0.25)
		k:snow(h, V3(0, 0, k:last()[3] - 0.25 * k.h), 0.25 * k.h, 1)
		table.insert(hits, { a, 1.8 * p })
		table.insert(falls, { a, a + fly })
		wall(k, b, a, V3(0, WET, c.Z), 1.8 * p)
		if i < many - 1 then
			k:pose(h + 0.12, h + 0.35, h + 0.45, h + 0.7, { neck = 0.3, head = 0.14, ears = 0.7, jaw = -0.25, tail = 0.4 }) -- следит за уткой
		else
			k:pose(h + 0.2, h + 0.5, a + fly - 0.15, a + fly + 0.05, { neck = 0.34, head = 0.16, ears = 0.7, jaw = -0.2 })
		end
	end
	local z = falls[many][2]
	table.insert(hits, { z, 1.2 })
	pool(k, { hits = hits, duck = function(now: number, water: CFrame): CFrame?
		for i, q in falls do
			local at = hop(q[1], q[2], up * (1 + 0.12 * (i - 1)), if i % 2 == 0 then -2 else 2)(now, water)
			if at then
				return at
			end
		end
		return nil
	end, level = function(now: number): number
		return 1 - hill(now, falls[1][1], falls[1][1] + 0.1, z - 0.1, z + 0.5)
	end })
	k:look(first, "", 0)
	wall(k, b, z, V3(0, WET, c.Z), 1.3)
	k:pose(z + 0.05, z + 0.13, z + 0.4, z + 0.65, { shut = 1, neck = 0.06, ears = -0.8, slide = 0.03 })
	return Ways.shed(k, b, z + 0.5, "water")
end

-- Шутка: наклонился попить, а утка плюнула ему струёй в нос.
local function spit(k: any, b: any): any
	local t = Craft.notice(k)
	local z0 = max(Craft.room(k, 0, 0.05, 0.3), k:last()[3])
	local go = t
	if k.air then
		k:wait(t)
		go = t + 0.6
		k:glide(go, 0, 0, z0)
	else
		go = Craft.walk(k, t, z0)
	end
	local sip = go + 0.5
	local a = sip + 0.85
	local z = a + 0.75
	local duck = pool(k, { hits = { { sip, 0.3 }, { a, 0.4 } }, duck = function(now: number, water: CFrame): CFrame?
		if now < sip then
			return nil
		end
		local u = hill(now, sip + 0.1, sip + 0.55, z + 0.6, z + 1.2)
		local to = Craft.at(k, now):PointToWorldSpace(k:tip("nose")) - water.Position
		local face = A(0, math.atan2(-to.X, -to.Z), 0)
		return CF(water.Position) * k.thing.Rotation:Lerp(face, u) * A(0.28 * hill(now, a - 0.25, a - 0.05, z, z + 0.2), 0, 0)
	end })
	k:pose(go, sip, sip + 0.35, a - 0.1, { neck = -0.24, head = -0.1, ears = 0.4, slide = -0.03 })
	b:lick(sip, sip + 0.5)
	k:cue(sip, "chomp", 0.5)
	b:burst(sip, near(k, 0, 0.5), 8, "water")
	k:pose(sip + 0.45, sip + 0.6, a - 0.05, a, { tilt = 0.24 * k.dir, ears = 0.9 }) -- заметил: на него смотрят
	k:cue(a, "spout", 0.9)
	b:jet(a, z, function(now: number)
		return (duck(now) * CF(0, 1.5, -1.1)).Position
	end, function()
		return b:tip("nose")
	end, 1.5 + 0.08 * k.h, 0.9, nil, 12)
	b:spray(a + 0.2, z + 0.2, 0.08, function()
		return b:tip("nose")
	end, 8, "water", { speed = 11, spread = 80 })
	Ways.start(k, a + 0.18, 1)
	k:pose(a + 0.2, a + 0.3, z, z + 0.3, { shut = 1, neck = 0.14, jaw = -0.2 })
	k:look(a, "", 0)
	Craft.wring(k, z + 0.1, z + 0.85, 1)
	b:spray(z + 0.15, z + 0.7, 0.12, function()
		return b:tip("brow")
	end, 5, "water", { spread = 85 })
	k:look(z + 0.8, "thing", 1)
	return Ways.shed(k, b, z + 0.95)
end

-- Любимец: нарвал. Смерил бивнем глубину: мелко. Всё равно взмыл и плашмя. Пруд встал стеной, собрался и поднял его; фонтан из дыхала, а утка на бивне.
local function narwhal(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local s = k:last()
	local hang = Craft.hover(k)
	local tusk = "nose"
	local look = t + 0.75 + 0.01 * k.h -- завис над краем и смотрит вдоль бивня: мелко
	k.again = true
	local brief = k.tight == true -- времени мало: глянул с одной стороны, взлетел с одним оборотом
	local free = look + (if brief then 0.4 else 0.75)
	k:wait(t)
	k:glide(look, 0, 0.3 * k.h, max(s[3] - 0.25 * k.h, c.Z + 0.3 * k.h))
	k:glide(free, 0, 0.3 * k.h, max(s[3] - 0.25 * k.h, c.Z + 0.3 * k.h))
	k:pose(t + 0.15, look, free - 0.1, free + 0.3, { pitch = -0.45, neck = -0.35, tail = 0.3 })
	k:pose(look, look + 0.18, look + 0.26, look + 0.45, { tilt = 0.3 })
	if not brief then
		k:pose(look + 0.32, look + 0.5, look + 0.58, look + 0.78, { tilt = -0.3 })
	end
	local top = free + 0.75 + 0.012 * k.h
	local h = top + 0.45 + 0.008 * k.h
	local mid = max(c.Z - 0.02 * k.h, s[3] - 1.4 * k.h)
	k:pose(free, free + 0.25, free + 0.45, free + 0.7, { tilt = 0.25 * k.dir, neck = 0.1 })
	k:glide(top, 0, 0.6 * k.h + 2, mid + 0.1 * k.h)
	k:glide(h, 0, 0.4 - hang, mid)
	k:glide(h + 0.3, 0, 0.25 - hang, mid)
	local high = max(Craft.clear(k), 0.35 * k.h)
	local out = h + 1.1
	k:glide(out, 0, high, mid + 0.04 * k.h)
	local turns = if k.big or brief then 1 else 2 -- выросшему хватает одного оборота: два за то же время уже пропеллер
	local rolled = out + (if not brief then 1.5 elseif k.big then 1.15 else 0.95)
	k:glide(rolled, 0, high, mid + 0.06 * k.h)
	Craft.roll(k, out - 0.1, rolled - 0.1, k.dir * turns)
	local back = rolled + 0.9
	k:glide(back, 0, max(0, 0.06 * k.h), max(s[3], Craft.room(k, 0, 0, 0.8)))
	local up = 5 + 0.75 * k.h
	local sit = back - 0.1
	local bye = sit + (if brief then 1.1 else 1.3)
	pool(k, {
		hits = { { h, 2 }, { h + 0.7, 0.9 }, { bye + 0.6, 0.8 } },
		level = function(now: number): number
			return 1 - hill(now, h, h + 0.1, h + 0.35, h + 1)
		end,
		duck = function(now: number, water: CFrame): CFrame?
			if now < h or now > bye + 0.6 then
				return nil
			end
			local on = b:tip(tusk) + V3(0, SEAT, 0)
			if now < sit then -- летала всё это время
				local u = (now - h) / (sit - h)
				return CF(water.Position:Lerp(on, u) + V3(0, 4 * (up + 0.2 * k.h) * u * (1 - u), 0)) * A(0, 14 * u, 0.4 * sin(now * 5) * (1 - u))
			elseif now < bye then
				return CF(on) * A(0.05 * sin(now * 8), 0, 0.08 * sin(now * 6))
			end
			return CF(b:fly(on, water.Position, bye, bye + 0.6, 0.1 * k.h + 1, now)) * A(0, 0, 0)
		end,
	})
	k:pose(free + 0.3, free + 0.6, top - 0.1, top + 0.15, { pitch = 0.35, tail = 0.5, beat = 0.7 })
	k:pose(top - 0.05, top + 0.2, h, h + 0.3, { pitch = -0.05, spread = 0.9, beat = 0.7, jaw = -0.3 })
	k:cue(h, "thud", 1.5)
	k:cue(h, "gust", 0.25)
	wall(k, b, h, V3(0, WET, c.Z), 2.1)
	wall(k, b, h + 0.08, V3(0, WET, c.Z), 1.3)
	k:look(h, "", 0)
	k:pose(h, h + 0.1, h + 0.3, h + 0.6, { shut = 1, beat = 0.6 })
	k:cue(out + 0.1, "spout", 1.3) -- фонтан из дыхала
	b:spray(out - 0.4, rolled, 0.08, function()
		return b:tip("brow")
	end, 6, "water", { speed = 26, spread = 14 })
	b:spray(out - 0.4, rolled, 0.13, function()
		return b:tip("back")
	end, 7, "water", { speed = 12, spread = 85 })
	k:look(sit, "owner", 0.8)
	k:pose(sit, sit + 0.07, sit + 0.12, sit + 0.35, { neck = -0.08, ears = 0.8 })
	k:pose(sit + 0.2, sit + 0.5, bye - 0.25, bye - 0.1, { neck = 0.14, tail = 0.4, tilt = 0.12 * k.dir })
	k:pose(bye - 0.22, bye - 0.08, bye - 0.05, bye + 0.04, { neck = -0.16 })
	k:pose(bye - 0.04, bye + 0.1, bye + 0.2, bye + 0.5, { neck = 0.18 })
	k:cue(bye + 0.6, "chomp", 0.8)
	b:burst(bye + 0.6, k:at(DUCK.X, 0.6, DUCK.Z), 16, "water")
	return Ways.shed(k, b, bye + 0.35, "water")
end

return {
	pond = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "frost_narwhal" then
			return narwhal(k, b)
		elseif k.s == "yeti_king" then
			return yeti(k, b)
		elseif k.joke and not k.big and k.kind ~= "tent" and k.kind ~= "fly" then
			return spit(k, b)
		elseif k.big and k.kind == "tent" then
			return SCENE.tent(k, b)
		elseif k.big then
			local tool = if k:has("trunk") then "trunk" else "nose"
			local plan = Craft.plan(k, tool, V3(0, WET, k:at(0, 0, 0).Z + 4), 9)
			return if plan.cost < 7 then drinker(k, b, tool) else stomp(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
