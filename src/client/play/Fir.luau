--!strict
-- Снежная ёлка: качается, снег с веток падает, снежный колпак с макушки садится на голову и улетает обратно. Кто с ней как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs
local ease, hill = Kit.ease, Kit.hill
local TOP = V3(-0.166, 9.6, 0) -- низ колпака
local RING = { [2] = 5.4, [3] = 3 } -- высота снежных юбок

type Hat = { off: number, on: number, back: number, home: number, where: (number) -> Vector3, size: number?, up: number?, lean: ((number) -> CFrame)? }
type Life = { hits: { { any } }, hat: Hat?, fall: { [number]: number }?, grow: number?, flex: number?, pull: ((number) -> (Vector3, number))?, eat: ((number) -> number)? }
-- Ёлка живая. hits { секунда, сила, куда? }; hat { слетел, сел, снова полетел, на макушке, где сидит }; fall { [юбка] = секунда }; grow: снег нарастает обратно; flex: докуда гнётся; pull(t): куда и насколько её тянут.
-- Возвращает, где сейчас точка ёлки (её оси).
local function alive(k: any, b: any, o: Life): (number, Vector3) -> Vector3
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local function bend(t: number): CFrame
		local v = Vector3.zero
		for _, q in o.hits do
			local u = t - q[1]
			if u > 0 and u < 4 then
				v += (q[3] or away) * (0.17 * q[2] * exp(-1.9 * u) * sin(8.5 * u))
			end
		end
		if o.pull then
			local d, f = o.pull(t)
			v += d * f
		end
		local far = v.Magnitude
		return if far < 0.0005 then CFrame.identity else Bits.tilt(k, v.Unit, min(far, o.flex or 0.5), 0.6)
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		return bend(t), nil
	end)
	local function where(t: number, p: Vector3): Vector3
		return Bits.on(k, bend(t), p)
	end
	local last = k.long - 0.35
	local hat = o.hat
	k:toy("Snow1", function(t: number): (CFrame, Vector3?)
		if not hat or t < hat.off or t > hat.home then
			local s = if o.eat then o.eat(t) else 1
			return CFrame.identity, V3(s, s, s)
		end
		local size = hat.size or 1
		local function seat(now: number): Vector3
			return hat.where(now)
		end
		local top = where(t, TOP)
		local p, s, spin = seat(t), size, CFrame.identity
		if t < hat.on then
			local u = (t - hat.off) / (hat.on - hat.off)
			p, s = b:fly(top, seat, hat.off, hat.on, hat.up or 1.2, t), 1 + (size - 1) * u
			spin = A(0.5 * sin(u * pi), 0, 0.35 * sin(u * 2 * pi))
		elseif t > hat.back then
			local u = (t - hat.back) / (hat.home - hat.back)
			p, s = b:fly(function()
				return hat.where(hat.back)
			end, top, hat.back, hat.home, 3, t), size + (1 - size) * u
			spin = A(2 * pi * u, 0, 0)
		elseif hat.lean then
			spin = hat.lean(t)
		end
		if t >= hat.on and t < hat.on + 0.4 then -- плюх: сплющился и расправился
			local q = t - hat.on
			local flat = 0.3 * exp(-9 * q) * cos(q * 26)
			local at = CF(-TOP) * bend(t):Inverse() * (CF(k.thing:PointToObjectSpace(p)) * spin)
			return at, V3(s * (1 + 0.5 * flat), s * (1 - flat), s * (1 + 0.5 * flat))
		end
		return CF(-TOP) * bend(t):Inverse() * (CF(k.thing:PointToObjectSpace(p)) * spin), V3(s, s, s)
	end)
	local grow = o.grow or last - 0.7
	for i, at in o.fall or {} do
		k:toy("Snow" .. i, function(t: number): (CFrame, Vector3?)
			if t < at then
				return CFrame.identity, nil
			end
			local u = ease((t - at) / 0.22)
			local s = max(0.05, 1 - u) + ease((t - grow - 0.12 * i) / 0.6)
			return CF(0, if t < grow then -1.2 * u else 0, 0), V3(min(1, s), min(1, s), min(1, s))
		end)
		for j = 0, 5 do
			local a = j * pi / 3 + i
			b:burst(at + 0.03 * j, k.thing * V3(cos(a) * 1.8, RING[i], sin(a) * 1.8), 5, "snow", { speed = 5, spread = 60, size = 1.4 })
		end
	end
	if o.fall and next(o.fall) then
		b:spray(grow - 0.35, grow + 0.7, 0.1, function()
			return k.thing * V3(2 * sin(k.dir * 7), 13.5, 0)
		end, 4, "snow", { speed = 5, spread = 180, gravity = 9, size = 0.7, life = 1.4 })
	end
	return where
end

local function crown(k: any, b: any, down: number?): (number) -> Vector3
	return function(_: number): Vector3
		return b:tip("brow"):Lerp(b:tip("back"), if k.air then 0.12 else 0.2) + V3(0, (if k.air then 0 else 0.02) * k.h - (down or 0) * k.h, 0)
	end
end
-- Шапка чуть великовата: от мелкого до великана.
local function size(k: any, share: number?): number
	return clamp((share or 0.3) * k.h / 3.1, 0.7, 1.9)
end
-- Ком снега шлёпнулся на голову: голова вниз, глаза зажмурил.
local function plop(k: any, b: any, t: number, where: any)
	k:pose(t - 0.02, t + 0.07, t + 0.16, t + 0.5, { neck = -0.16, lift = -0.035, shut = 1, ears = -0.7, tail = -0.2 })
	k:cue(t, "thud", 0.8)
	b:burst(t, where, 14, "snow", { speed = 10 })
end
-- Мотнул головой снизу вверх, и колпак улетел на макушку.
local function flick(k: any, t: number)
	k:pose(t - 0.35, t - 0.1, t - 0.05, t + 0.03, { neck = -0.2, lift = -0.02 })
	k:pose(t - 0.03, t + 0.08, t + 0.2, t + 0.55, { neck = 0.24, chest = 0.05, ears = 0.6, tail = 0.4 })
	k:cue(t, "toss", 1)
end
local function bump(k: any, b: any, t: number, o: any): any
	local m = Craft.bump(k, t, { y = o.y or 1.8, top = o.top or 5.5, hold = o.hold or 0.12, depth = 0.35, soft = 1, ways = o.ways })
	k:cue(m.hit, "leaves", 1)
	b:burst(m.hit, m.p, 8, "leaf", { color = Color3.fromHex("3E8F6B"), color2 = Color3.fromHex("2C6B57") })
	return m
end

---------------------------------------------------------------------------
-- Кто с ней как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: встал на задние, передними на ветки, трясёт. С макушки сполз колпак и сел на голову. Красавец.
function SCENE.paw(k, b)
	local t = 0.7 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local skin = Craft.skin(k)
	local front, back = k:front(1), 0
	for _, l in k.legs do
		back = max(back, l.a.Z)
	end
	local angle = 0.55
	local y = (back - front.a.Z) * sin(angle) + 0.55 * k.len
	local far = c.Z + max(skin(y), 1.2) - 0.2
	local z = max(far + 0.1 * k.len + back - (back - front.a.Z) * cos(angle), Craft.room(k, 0, 0.25, 0.05))
	local go = Craft.walk(k, t, z)
	local h = go + 0.72
	local shake = h + 0.55
	local down = shake + 0.62
	local on = down + 0.42
	local toss = on + 1.35
	local home = toss + 0.6
	local where = alive(k, b, { hits = { { h, 0.6 }, { shake, 0.9 }, { shake + 0.3, -0.7 }, { home, 0.35 } }, hat = { off = shake + 0.35, on = on, back = toss, home = home, where = crown(k, b), size = size(k) }, fall = { [3] = shake + 0.05 } })
	local busy = {}
	for _, s in { -1, 1 } do
		local l = k:front(s)
		busy[l] = true
		local p = k.thing:PointToObjectSpace(V3(0.75 * l.a.X, y + 0.12 * s * k.len, far))
		local function on_(now: number): Vector3
			return where(now, p)
		end
		k:paw(l, go, down + 0.02, { { h - 0.16, function(now: number): Vector3
			return on_(now) + V3(0, 0.35 * k.len, 0.4 * k.len)
		end, -0.6 }, { h, on_, -0.2, hit = true }, { down - 0.3, on_, -0.2 }, { down, function(now: number): Vector3
			return k:home(l, now)
		end, 0, hit = true } })
	end
	k:pose(go - 0.12, go + 0.08, go + 0.1, go + 0.28, { pitch = -0.07, lift = -0.05, neck = -0.12 })
	k:pose(go + 0.05, h - 0.1, down - 0.25, down, { pitch = angle, hinge = -1, tail = 0.3, neck = -0.1 })
	k:curve(shake - 0.1, down - 0.15, "slide", function(now: number): number
		return 0.03 * sin((now - shake) * 21) * hill(now, shake - 0.1, shake, down - 0.35, down - 0.15)
	end)
	k:cue(h, "leaves", 0.9)
	k:cue(shake, "leaves", 1.2)
	b:spray(shake, down - 0.2, 0.1, V3(0, 6, c.Z), 6, "snow", { spread = 120 })
	k:cue(down, "thud", 0.5)
	k:look(h, "", 0)
	k:pose(down + 0.05, on - 0.15, on - 0.1, on, { neck = 0.2, ears = 0.6 }) -- что там?
	plop(k, b, on, crown(k, b))
	k:look(on + 0.25, "owner", 0.9)
	k:pose(on + 0.35, on + 0.6, toss - 0.4, toss - 0.2, { neck = 0.08, tilt = 0.24 * k.dir, ears = 0.3, tail = 0.4 })
	k:look(toss - 0.35, "", 0)
	flick(k, toss)
	Ways.joy(k, home - 0.05, home + 0.7)
	return Ways.shed(k, b, home + 0.25)
end

-- Прыгуны: прыг лбом в ветку, прыг выше... Колпак сел по самый нос, скачет вслепую.
function SCENE.hop(k, b)
	local t = 0.7 * Craft.notice(k)
	local z = Craft.room(k, 0, 0, -0.2)
	local go = Craft.walk(k, t, z)
	local hits = {}
	local at = go + 0.08
	for i = 1, 3 do
		local land = k:leap(at, 0, z, 0, (0.1 + 0.07 * i) * k.h)
		table.insert(hits, land) -- ёлка вздрагивает от топота
		k:cue(land, "thud", 1.5)
		k:pose(at, (at + land) / 2, (at + land) / 2 + 0.05, land, { neck = 0.2, head = 0.1, ears = -0.3, arms = 0.8, slide = -0.04 })
		k:cue(hits[i], "leaves", 0.6 + 0.2 * i)
		at = land + 0.12
	end
	local on = hits[3] + 0.6
	local side = 0.35 * k.h * k.dir
	local a = k:leap(on + 0.45, side, z + 0.2 * k.h, 0, 0.12 * k.h, 0.5 * k.dir)
	local c = k:leap(a + 0.1, -0.6 * side, z + 0.3 * k.h, 0, 0.12 * k.h, -0.5 * k.dir)
	local toss = c + 0.5
	local home = toss + 0.6
	alive(k, b, { hits = { { hits[1], 0.3 }, { hits[2], 0.5 }, { hits[3], 0.9 }, { home, 0.35 } }, hat = { off = hits[3] + 0.05, on = on, back = toss, home = home, where = crown(k, b, 0.2), size = size(k, 0.44) }, fall = { [3] = hits[2], [2] = hits[3] } })
	for _, q in hits do
		b:burst(q, function()
			return b:tip("brow")
		end, 8, "snow")
	end
	plop(k, b, on, crown(k, b))
	k:look(go, "", 0)
	k:pose(on + 0.3, on + 0.5, toss - 0.2, toss, { arms = 0.9, ears = -0.5 }) -- лапки вперёд, ничего не видит
	k:cue(on + 0.2, "yip", 0.7)
	flick(k, toss)
	Ways.joy(k, home, home + 0.7)
	return Ways.shed(k, b, home + 0.3)
end

-- Копытные чешут лоб о ветки: снег градом. Колпак повис на роге, показал его хозяину и отдал ёлке.
function SCENE.hoof(k, b)
	local t = 0.7 * Craft.notice(k)
	local m = bump(k, b, t, { ways = { "brow", "nose" }, hold = 1, y = 1.8 })
	local h = m.hit
	local on = h + 1.35
	Craft.aside(k, m.free + 0.02, 0.8, 0.15)
	local toss = on + 1.4
	local home = toss + 0.6
	local point = if k:has("hornR") then (if k.dir > 0 then "hornR" else "hornL") else "brow"
	local function seat(_: number): Vector3
		return b:tip(point) - V3(0, 0.5, 0)
	end
	alive(k, b, { hits = { { h, 0.5 }, { home, 0.35 } }, pull = function(now: number): (Vector3, number)
		return V3(1, 0, 0), 0.09 * sin((now - h) * 17) * hill(now, h, h + 0.15, m.free - 0.15, m.free)
	end, hat = { off = h + 0.85, on = on, back = toss, home = home, where = seat, size = size(k, 0.26) }, fall = { [3] = h + 0.3, [2] = h + 0.6 } })
	k:curve(h, m.free, "tilt", function(now: number): number
		return 0.2 * sin((now - h) * 17) * hill(now, h, h + 0.15, m.free - 0.15, m.free)
	end)
	k:cue(h + 0.35, "leaves", 1)
	k:cue(h + 0.7, "leaves", 1)
	k:pose(h, h + 0.2, m.free - 0.1, m.free, { shut = 0.9, ears = -0.3, tail = 0.4 })
	b:spray(h + 0.3, m.free, 0.1, crown(k, b), 5, "snow")
	plop(k, b, on, seat)
	k:look(on + 0.2, "owner", 0.8)
	k:pose(on + 0.3, on + 0.55, toss - 0.4, toss - 0.25, { neck = 0.12, chest = 0.06, tail = 0.5, ears = 0.6 }) -- гордо
	k:look(toss - 0.3, "", 0)
	flick(k, toss)
	return Ways.shed(k, b, home + 0.2)
end

-- Тяжёлые: лбом бум, весь снег на спину. Колпак сел на нос, щекотно... апчхи, и он на макушке.
function SCENE.heavy(k, b)
	local t = 0.5 * Craft.notice(k)
	local m = bump(k, b, t, { ways = if k.s == "yeti_king" then { "paw", "nose" } elseif k:has("trunk") then { "trunk", "nose" } else { "brow", "nose", "chin" }, hold = 0.1 })
	local h = m.hit
	local on = h + 0.85
	local out = on + 1.35
	local home = out + 0.65
	Craft.aside(k, m.free + 0.05, 1, 0.2)
	local trunk = k:has("trunk")
	local function seat(_: number): Vector3
		return b:tip("nose") + V3(0, 0.01 * k.h, 0)
	end
	alive(k, b, { hits = { { h, 1.5 }, { out + 0.05, 0.7 }, { home, 0.35 } }, hat = { off = h + 0.4, on = on, back = out, home = home, where = seat, size = size(k, 0.2), lean = function(now: number): CFrame
		return A(0.12 * sin(now * 9), 0, 0.1 * sin(now * 7))
	end }, fall = { [3] = h + 0.08, [2] = h + 0.22 } })
	k:cue(h, "thud", 1)
	local function hump(): Vector3
		return b:tip("back")
	end
	b:put("ball", 0.34 * k.h, "FFFFFF", function(now: number): (any, any) -- сугроб на спине
		if now < h + 0.25 or now > out + 0.12 then
			return nil, nil
		end
		local u = min(1, (now - h - 0.25) / 0.35)
		return hump() + V3(0, 7 * (1 - u) - 0.09 * k.h, 0), nil
	end)
	k:pose(h + 0.58, h + 0.66, h + 0.72, h + 1.1, { lift = -0.05, shut = 1 })
	b:burst(h + 0.6, hump, 14, "snow", { speed = 12 })
	k:cue(h + 0.6, "thud", 0.8)
	k:look(h + 0.05, "", 0)
	plop(k, b, on, seat)
	if trunk then
		Craft.show(k, "trunk", on - 0.6, on - 0.1, out - 0.1, out + 0.3, function(now: number): Vector3
			return Craft.at(k, now) * V3(0, 0.42 * k.h, k:tip("nose").Z - 0.15 * k.h)
		end, 1.3)
	end
	k:pose(on + 0.4, on + 0.65, out - 0.5, out - 0.3, { neck = 0.06, tilt = 0.16 * k.dir, ears = -0.4 }) -- скосил глаза
	k:pose(out - 0.5, out - 0.1, out - 0.05, out + 0.03, { neck = 0.28, head = 0.14, jaw = -0.4, shut = 0.7 })
	k:pose(out - 0.02, out + 0.08, out + 0.16, out + 0.55, { neck = -0.18, lift = -0.04, shut = 1, ears = -0.9 })
	k:cue(out, "sneeze", 1.2)
	b:burst(out, seat, 20, "snow", { speed = 16, spread = 80 })
	b:burst(out + 0.1, hump, 18, "snow", { speed = 13, spread = 110 })
	Ways.joy(k, home, home + 0.7)
	return Ways.shed(k, b, home + 0.25)
end

-- Низкие: колпак упал рожком перед носом. Мороженое! Лизь, лизь, хап... и мозг замёрз.
function SCENE.low(k, b)
	local t = 0.7 * Craft.notice(k)
	local m = bump(k, b, t, { ways = { "nose", "brow" }, y = 1.4, top = 3 })
	local h = m.hit
	Craft.aside(k, m.free + 0.02, 0.6 + 0.16 * k.h, 0)
	local on = max(h + 0.8, k:last()[1] - 0.15)
	local own = Craft.here(k) * k:tip("nose")
	local c = k:at(0, 0, 0)
	local r = size(k, 0.46)
	local spot = V3(0, 0, max(c.Z + 3, own.Z - 0.7 * r))
	local lick = { on + 0.55, on + 0.95, on + 1.35 }
	local gulp = lick[3] + 0.5
	local cold = gulp + 0.4
	local melt = cold + 1
	local where = nil
	local function high(now: number): number -- сколько ещё осталось
		local s = 1
		for _, q in lick do
			s -= 0.17 * ease((now - q) / 0.12)
		end
		return s
	end
	local grow = melt - 0.1
	where = alive(k, b, { hits = { { h, 0.9 } }, hat = { off = h + 0.25, on = on, back = gulp, home = gulp + 0.02, where = function(): Vector3
		return spot
	end, size = r }, fall = { [3] = h + 0.1 }, grow = grow, eat = function(now: number): number
		return if now < gulp then 1 else max(0.03, ease((now - grow) / 0.6))
	end })
	local _ = where
	k:cue(on, "thud", 0.5)
	b:burst(on, spot, 10, "snow")
	k:look(h + 0.05, "", 0)
	k:pose(on - 0.1, on + 0.1, on + 0.25, on + 0.45, { neck = 0.08, ears = 0.8, tail = 0.4 })
	for i, q in lick do
		local s = if i % 2 == 0 then -1 else 1
		b:rod(0.05 * k.h, "FF7D9C", function(now: number): (Vector3?, Vector3?)
			local u = hill(now, q - 0.12, q, q + 0.1, q + 0.2)
			if u < 0.05 then
				return nil, nil
			end
			local p = b:bite()
			return p, p:Lerp(spot + V3(0.3 * s, 2 * r * high(now) * (0.75 + 0.5 * (now - q)), 0.7 * r), u)
		end)
		k:pose(q - 0.18, q - 0.02, q + 0.1, q + 0.24, { neck = -0.06 + 0.02 * i, jaw = -0.25, tilt = 0.12 * s })
		k:cue(q, "peck", 0.4)
		b:burst(q, spot + V3(0, 1.5 * r, 0.5), 4, "snow")
	end
	k:pose(gulp - 0.25, gulp - 0.05, gulp, gulp + 0.12, { neck = -0.14, jaw = -0.8, slide = -0.05 })
	k:cue(gulp, "chomp", 1)
	b:burst(gulp, spot + V3(0, 1, 0), 14, "snow")
	k:pose(cold - 0.05, cold + 0.08, melt - 0.1, melt + 0.1, { shut = 1, neck = 0.12, tilt = 0.24 * k.dir, ears = -1, tail = -0.6, lift = -0.02 }) -- мозг замёрз
	k:curve(cold, melt, "look", function(now: number): number
		return 0.09 * sin(now * 47) * hill(now, cold, cold + 0.1, melt - 0.25, melt)
	end)
	k:cue(cold, "yip", 0.8)
	b:spray(cold, melt - 0.1, 0.12, function()
		return b:tip("brow")
	end, 3, "steam", { color = Color3.fromHex("BFE6FF"), size = 0.9 })
	return Ways.fed(k, b, melt + 0.05, 2)
end

-- Рукастые наряжают: красный шар, золотой, ещё один. Отошёл, глянул, и ёлка загорелась огоньками.
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.heavy(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local skin = Craft.skin(k)
	local plan = Craft.find(k, { y = 3.6, top = 5.6, ways = { "armL" }, depth = 0.2, soft = 0.6, calm = true })
	local go = Craft.come(k, t, plan, 0.4) - 0.4
	local many = if (k.hurry or 0) > 0.6 then 2 else 3
	local toys = {}
	local color = { "E8364E", "FFC93A", "4BA3FF" }
	local r = clamp(0.15 * k.h, 1.3, 2.2)
	local hang = {}
	for i = 1, many do
		local s = if i % 2 == 1 then -k.dir else k.dir
		local h = go + 0.45 + (i - 1) * 0.72
		hang[i] = h
		local y = clamp(plan.y + 0, 0, 0) + 3.4 + 0.9 * i
		local x = 0.55 * s
		local spot = V3(x, y, c.Z + skin(y) + 0.1)
		toys[i] = spot
		local arm = if s > 0 then "armR" else "armL"
		k:touch(arm, h - 0.42, h, h + 0.06, h + 0.4, spot, 1.4)
		k:pose(h - 0.3, h, h + 0.08, h + 0.35, { pitch = plan.tilt, hinge = -1, tilt = 0.14 * s, neck = 0.04 })
		k:cue(h, "peck", 0.8)
		b:burst(h, spot, 5, "snow")
		if k.air then
			k:glide(h + 0.1, 0, plan.y, plan.z)
		else
			k:wait(h + 0.1)
		end
	end
	local last = hang[many]
	Craft.aside(k, last + 0.3, 1.6, 0.25)
	local lit = max(k:last()[1], last + 0.85) + 0.25
	local out = k.long - 0.45
	local shakes = {}
	for i, h in hang do
		table.insert(shakes, { h, 0.25 })
	end
	local where = alive(k, b, { hits = shakes })
	for i, spot in toys do
		local arm = if (if i % 2 == 1 then -k.dir else k.dir) > 0 then "armR" else "armL"
		local own = k.thing:PointToObjectSpace(spot)
		b:put("berry", r, color[i], function(now: number): (any, any)
			if now < hang[i] - 0.4 or now > out then
				return nil, nil
			elseif now < hang[i] then
				return b:tip(arm), min(1, (now - hang[i] + 0.4) / 0.12)
			end
			return where(now, own) - V3(0, 0.3 * r, 0), 1 - ease((now - out + 0.15) / 0.15) * 0.9
		end)
	end
	for j = 0, 8 do -- огоньки спиралью
		local y = 2.6 + j * 1.05
		local a = j * 2.1
		b:put("ball", 1.1, ({ "FFD84A", "FF6B8B", "7BE0FF" })[j % 3 + 1], function(now: number): (any, any)
			if now < lit + 0.05 * j or now > out then
				return nil, nil
			end
			local w = max(0.5, 3.3 - 0.27 * y)
			return where(now, V3(cos(a) * w, y, sin(a) * w)), 1 + 0.35 * sin(now * 9 + j * 2)
		end, 0, true)
	end
	k:look(go, "", 0)
	k:pose(last + 0.35, last + 0.6, lit - 0.1, lit, { tilt = 0.28 * k.dir, neck = 0.1, ears = 0.4 }) -- ровно?
	k:cue(lit, "toss", 0.8)
	k:pose(lit, lit + 0.12, lit + 0.6, lit + 0.9, { neck = 0.2, arms = 0.9, jaw = -0.4, ears = 0.8, tail = 0.4 })
	k:cue(lit + 0.1, "yip", 0.9)
	k:look(lit + 0.4, "owner", 0.8)
	Ways.joy(k, lit + 0.5, lit + 1.3)
	return Ways.shed(k, b, lit + 0.9)
end

-- Птицы: углядела шишку, тянет, ёлка гнётся за ней. Чпок! Ёлка отпрянула, снег на голову, шишка внутри.
function SCENE.bird(k, b)
	local t = 0.7 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan, p = Craft.find(k, { y = 3, top = 6.4, ways = { "nose" }, depth = 0.1, soft = 0.8, calm = true })
	local h = Craft.come(k, t, plan, 0.4)
	local pull = h + 0.35
	local pop = pull + 0.85
	local on = pop + 0.55
	local toss = on + 1.25
	local home = toss + 0.6
	local away = (c * V3(1, 0, 1)).Unit
	local far = 0.13 * k.h
	local own = k.thing:PointToObjectSpace(p)
	local where = alive(k, b, { hits = { { pop, 1.3 }, { home, 0.35 } }, pull = function(now: number): (Vector3, number)
		local u = if now < pop then ease((now - pull) / (pop - pull)) * (1 + 0.14 * sin(now * 34)) else 0
		return -away, 0.24 * u
	end, hat = { off = pop + 0.12, on = on, back = toss, home = home, where = crown(k, b), size = size(k) }, fall = { [3] = pop, [2] = pop + 0.1 } })
	local function cone(now: number): Vector3
		return where(now, own)
	end
	Craft.lay(k, "nose", plan, h - 0.35, h, pop, pop + 0.2, cone)
	b:put("ball", clamp(0.1 * k.h, 0.8, 1.6), "8A5A33", function(now: number): (any, any)
		return if now < h - 0.35 or now > on + 0.75 then nil elseif now < pop then cone(now) else b:bite(), if now > on + 0.6 then 0.5 else 1
	end)
	k:pose(pull, pop - 0.1, pop, pop + 0.12, { slide = 0.1, pitch = 0.06, spread = 0.5, tail = 0.3, ears = -0.4 }) -- упёрлась
	k:cue(pull, "leaves", 0.6)
	k:cue(pull + 0.4, "leaves", 0.6)
	k:cue(pop, "peck", 1.3)
	k:cue(pop + 0.05, "leaves", 1.2)
	k:pose(pop, pop + 0.1, pop + 0.25, pop + 0.5, { slide = 0.1, neck = 0.24, spread = 1, beat = 0.6 })
	b:burst(pop, p, 14, "leaf", { color = Color3.fromHex("3E8F6B") })
	if not k.air then
		k:wait(pop)
	end
	Craft.aside(k, pop + 0.02, 0.4 + far * 0.3, 0.2)
	k:look(h, "", 0)
	plop(k, b, on, crown(k, b))
	k:pose(on + 0.35, on + 0.5, on + 0.65, on + 0.9, { neck = 0.3, head = 0.3, jaw = -0.3 }) -- глотает
	k:cue(on + 0.6, "chomp", 0.8)
	k:look(on + 0.8, "owner", 0.7)
	k:look(toss - 0.3, "", 0)
	flick(k, toss)
	return Ways.shed(k, b, home + 0.2)
end

-- Парящие: закружил вокруг ёлки снизу вверх, за хвостом огоньки, а на макушке вспыхнула звезда.
function SCENE.fly(k, b)
	local t = 0.55 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local laps = if (k.hurry or 0) > 0.5 or k.h > 11 then 1.0 else 2.0
	local z = t + (1.35 + 0.02 * k.h) * laps + 0.45
	local star = z + 0.15
	local out = k.long - 0.4
	local r0 = c.Magnitude
	local wide = 2.7 + 0.3 * k.h
	local slow = 1 + 0.012 * k.h
	local rise = 5.5
	k:wait(t)
	k:glide(z + 0.2, 0, 0.01, 0)
	local function round(now: number): (number, number, number) -- угол, радиус, высота
		local v = clamp((now - t) / (z - t), 0, 1)
		local u = (if v < 0.25 then 2 * v * v elseif v < 0.75 then v - 0.125 else 0.75 - 2 * (1 - v) ^ 2) / 0.75 -- разгон, круг, торможение
		return 2 * pi * laps * u * k.dir, r0 + (min(wide, r0) - r0) * hill(v, 0, 0.22, 0.72, 1), (0.17 * k.h * ease(v / 0.14) + rise * ease(v / 0.85)) * (1 - ease((now - z + 0.15) / slow))
	end
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > t and now < z + slow then
			local a, r, y = round(now)
			local v = hill(now, t, t + 0.7, z - 0.7, z)
			local spot = c + V3(sin(a) * r, 0, cos(a) * r)
			p.at = CF(spot.X, p.at.Position.Y + y, spot.Z) * A(0, a + 0.5 * pi * k.dir * v, 0) * A(0, 0, 0.3 * k.dir * v)
		end
	end
	local where = alive(k, b, { hits = { { star, 0.4 } } })
	local n = 11
	for j = 1, n do
		local at = t + 0.25 + (z - t - 0.35) * j / n
		local a, _, _ = round(at)
		local y = 1.8 + 8 * j / n
		local w = max(0.45, 3.3 - 0.28 * y)
		local own = k.thing:PointToObjectSpace(V3(c.X + sin(a) * w, y, c.Z + cos(a) * w))
		b:put("ball", 1.15, ({ "FFD84A", "FF6B8B", "7BE0FF" })[j % 3 + 1], function(now: number): (any, any)
			return if now > at and now < out then where(now, own) else nil, min(1, (now - at) / 0.1) * (1 + (if now > star then 0.4 else 0.15) * sin(now * 10 + j * 2))
		end, 0, true)
		k:cue(at, "peck", 0.25)
	end
	b:put("ball", 1.7, "FFE14D", function(now: number): (any, any)
		return if now > star and now < out then where(now, V3(-0.16, 13.2, 0)) else nil, min(1, (now - star) / 0.12) * (1 + 0.25 * sin(now * 8))
	end, 0, true)
	b:burst(star, function(now: number)
		return where(now, V3(0, 13.2, 0))
	end, 24, "spark", { speed = 16, spread = 180 })
	k:cue(t + 0.1, "gust", 0.6)
	k:cue(star, "toss", 1)
	k:cue(star, "gust", 0.3)
	k:cue(star + 0.05, "yip", 0.8)
	k:look(z - 0.2, "", 0)
	k:pose(star, star + 0.2, star + 0.8, star + 1.1, { neck = 0.24, spread = 1, tail = 0.4, ears = 0.6 }) -- любуется
	Ways.joy(k, star + 0.8, star + 1.6)
	return Ways.shed(k, b, star + 1.2)
end

-- Щупальца: обхватил и трясёт, весь снег долой. Колпак сел на макушку; снял щупальцем и вернул.
function SCENE.tent(k, b)
	local t = 0.7 * Craft.notice(k)
	local plan = Craft.find(k, { y = 3.4, top = 5, ways = { "tentAL", "nose" }, depth = 0.3, soft = 1 })
	local h = Craft.come(k, t, plan, 0.5)
	local free = h + 1.15
	k:glide(free, 0, plan.y, plan.z)
	Craft.aside(k, free, 0.9, 0)
	local on = free + 0.4
	local toss = on + 1.15
	local home = toss + 0.65
	local c = k:at(0, 0, 0)
	local where = alive(k, b, { hits = { { h, 0.4 }, { home, 0.35 } }, pull = function(now: number): (Vector3, number)
		return V3(1, 0, 0), 0.15 * sin((now - h) * 14) * hill(now, h, h + 0.15, free - 0.1, free)
	end, hat = { off = h + 0.9, on = on, back = toss, home = home, where = crown(k, b), size = size(k) }, fall = { [3] = h + 0.25, [2] = h + 0.55 } })
	for _, s in { -1, 1 } do
		local own = k.thing:PointToObjectSpace(V3(1.5 * s, 4.2, c.Z + 1.2))
		k:touch(if s < 0 then "tentAL" else "tentAR", h - 0.45, h, free, free + 0.4, function(now: number): Vector3
			return where(now, own)
		end, 1.5)
	end
	k:curve(h, free, "roll", function(now: number): number
		return 0.07 * sin((now - h) * 14) * hill(now, h, h + 0.15, free - 0.1, free)
	end)
	for i = 0, 2 do
		k:cue(h + 0.35 * i, "leaves", 1)
	end
	b:spray(h + 0.2, free, 0.1, V3(0, 6, c.Z), 6, "snow", { spread = 130 })
	k:look(h, "", 0)
	plop(k, b, on, crown(k, b))
	k:look(on + 0.2, "owner", 0.8)
	k:pose(on + 0.25, on + 0.5, toss - 0.4, toss - 0.2, { tilt = 0.25 * k.dir, spread = 0.4 })
	k:look(toss - 0.35, "", 0)
	k:touch(if k.dir > 0 then "tentAR" else "tentAL", toss - 0.5, toss - 0.05, toss, toss + 0.4, crown(k, b), 1.5)
	flick(k, toss)
	Ways.joy(k, home, home + 0.7)
	return Ways.shed(k, b, home + 0.3)
end

-- Выросший понюхал макушку, снег в нос... Замахнулся всей головой и апчхи вниз! Ёлка легла макушкой в снег, голая, распрямилась и щёлкнула его по носу. Квиты: снег пошёл и одел её снова.
local function sneeze(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local gap = 2.4
	local plan, p = Craft.find(k, { y = 5.6, top = 9, ways = if k:has("trunk") then { "trunk" } else { "nose", "chin", "brow" }, depth = 0.1, soft = 0.6 }) -- сюда придётся щелчок
	local z = max(plan.z + gap, Craft.room(k, 0, 0.1, 0.6))
	local go
	if k.air then
		go = t + 0.7
		k:wait(t)
		k:glide(go, 0, plan.y, z)
	else
		go = Craft.walk(k, t, z)
	end
	local out = go + 1.5
	local up = out + 0.62 -- распрямляется
	local slap = up + 0.2
	local sorry = slap + 0.5
	local grow = sorry + 0.7
	local reach = math.asin(clamp((k:last()[3] - plan.z) / p.Y, 0.1, 0.8)) -- на столько ёлка перелетает назад, к нему
	local c = k:at(0, 0, 0)
	local away = (c * V3(1, 0, 1)).Unit
	alive(k, b, { hits = {}, flex = 1.35, fall = { [2] = out + 0.05, [3] = out + 0.05 }, grow = grow, eat = function(now: number): number
		return if now < out + 0.02 then 1 else max(0.03, max(1 - ease((now - out) / 0.12), ease((now - grow) / 0.6)))
	end, pull = function(now: number): (Vector3, number)
		local bend = -0.13 * hill(now, go + 0.5, out - 0.15, out - 0.05, out) -- вдохнул: макушку потянуло к нему
		if now > slap then
			bend = -reach * exp(-3.2 * (now - slap)) * cos(11 * (now - slap))
		elseif now > up then
			local u = (now - up) / (slap - up)
			bend = 1.3 - (1.3 + reach) * u * u
		elseif now > out then
			bend = (1.3 + 0.03 * sin(now * 47)) * ease((now - out) / 0.16)
		end
		return if bend < 0 then -away else away, abs(bend)
	end })
	b:burst(out + 0.06, V3(c.X, 7, c.Z), 34, "snow", { speed = 26, spread = 70, size = 1.8 })
	b:burst(out + 0.14, k.thing.Position + away * 9 + V3(0, 0.5, 0), 20, "snow", { speed = 14, spread = 80, size = 1.6 })
	for i = 0, 1 do -- нюхает
		local q = go + 0.02 + 0.27 * i
		k:pose(q - 0.05, q + 0.09, q + 0.13, q + 0.27, { neck = -0.08, head = 0.1, slide = -0.02, ears = 0.4 })
		k:cue(q + 0.1, "sneeze", 0.2)
	end
	b:spray(go, go + 0.6, 0.09, function()
		return b:fly(V3(c.X, 10.5, c.Z), b:tip("nose"), 0, 1, 1, 0.6)
	end, 2, "snow", { size = 0.6, speed = 4 })
	k:look(go, "", 0)
	-- замах: голова вверх, задержал дыхание, выдохнул вниз всем телом
	local jaw = if k.s == "yeti_king" then -0.3 else -0.6
	k:pose(go + 0.55, out - 0.38, out - 0.1, out + 0.05, { neck = 0.42, head = 0.24, jaw = jaw, shut = 0.9, chest = 0.08, ears = 0.6, spread = 0.7, slide = 0.06, lift = 0.02 })
	k:curve(out - 0.4, out - 0.08, "head", function(now: number): number
		return 0.05 * sin((now - out) * 55) * hill(now, out - 0.4, out - 0.3, out - 0.14, out - 0.08)
	end)
	k:pose(out - 0.05, out + 0.07, up - 0.1, up + 0.12, { neck = -0.26, slide = -0.07, lift = -0.05, shut = 1, ears = -1, tail = 0.6, spread = -0.2, jaw = 0.6 * jaw })
	if k:has("trunk") then
		local high = CF(0, 0, k:last()[3]) * V3(0, 1.02 * k.h, k:tip("nose").Z - 0.12 * k.h)
		k:touch("trunk", go + 0.6, out - 0.38, out - 0.08, out + 0.16, high, 1.4)
	end
	k:cue(out, "sneeze", 1.8)
	k:cue(out + 0.04, "leaves", 1.4)
	b:spray(out, out + 0.4, 0.06, function()
		return CFrame.lookAt(b:tip(if k:has("trunk") then "trunk" else "nose"), V3(c.X, 1.5, c.Z)) * A(-pi / 2, 0, 0)
	end, 7, "steam", { speed = 34, spread = 20, gravity = 0, size = 1.8 })
	-- щелчок
	local at = V3(p.X, p.Y * cos(reach), k:last()[3] - plan.z + p.Z)
	Craft.lay(k, plan.point, plan, up - 0.12, slap, slap + 0.03, slap + 0.35, at)
	k:cue(slap, "peck", 1.2)
	k:cue(slap, "yip", 0.8)
	b:burst(slap, at, 12, "leaf", { color = Color3.fromHex("3E8F6B"), color2 = Color3.fromHex("2C6B57"), speed = 12 })
	k:pose(slap, slap + 0.1, slap + 0.3, slap + 0.8, { neck = 0.34, head = 0.08, slide = 0.07, shut = 1, ears = -0.9, tail = -0.2 })
	k:look(sorry + 0.1, "owner", 0.9)
	k:pose(sorry - 0.05, sorry + 0.15, grow - 0.05, grow + 0.15, { neck = 0.08, ears = 0.8, tilt = 0.22 * k.dir }) -- видал?
	k:look(grow + 0.05, "", 0)
	k:pose(grow + 0.05, grow + 0.3, grow + 0.7, grow + 1, { neck = 0.2, head = 0.1, ears = 0.3, tail = 0.3 })
	k:cue(grow + 0.2, "toss", 0.5)
	return Ways.shed(k, b, grow + 0.6)
end

-- Выросший чешет подбородок о макушку, глаза закрыл, ёлка ходит под ним. Отпустил, она распрямилась и шлёп колпаком по носу.
local function scratch(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local plan, p = Craft.find(k, { y = clamp(0.44 * k.h, 7.6, 10.4), top = 10.8, ways = if k.s == "snow_markhor" then { "nose", "brow" } else { "chin", "nose", "brow" }, depth = 0.4, soft = 1.4, calm = true })
	if plan.cost > 5 or (plan.miss or 0) > 0.8 then
		return sneeze(k, b)
	end
	local h = Craft.come(k, t, plan, 0.55)
	local free = h + 1.7
	local on = free + 0.42
	local out = on + 1.2
	local home = out + 0.6
	if k.air then
		k:glide(free, 0, plan.y, plan.z)
	end
	local own = k.thing:PointToObjectSpace(p)
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local function rub(now: number): number
		return sin((now - h) * 8) * hill(now, h, h + 0.3, free - 0.25, free)
	end
	local where = alive(k, b, { hits = { { free, 1.4, -away }, { home, 0.35 } }, pull = function(now: number): (Vector3, number)
		local f = 0.09 * hill(now, h, h + 0.2, free - 0.02, free)
		local v = away * f + V3(0.1 * rub(now), 0, 0)
		return if v.Magnitude > 1e-3 then v.Unit else away, v.Magnitude
	end, hat = { off = free + 0.08, on = on, back = out, home = home, where = function(): Vector3
		return b:tip("nose") + V3(0, 0.01 * k.h, 0)
	end, size = size(k, 0.13), up = 2.5 }, fall = { [2] = h + 0.35, [3] = h + 0.8 } })
	Craft.lay(k, plan.point, plan, h - 0.4, h, free, free + 0.35, function(now: number): Vector3
		return where(now, own)
	end)
	k:curve(h, free, "tilt", function(now: number): number
		return 0.13 * rub(now)
	end)
	k:pose(h + 0.05, h + 0.3, free - 0.1, free, { shut = 1, ears = 0.4, tail = 0.4, spread = 0.3 })
	for i = 0, 3 do
		k:cue(h + 0.1 + 0.4 * i, "leaves", 0.7)
	end
	b:spray(h + 0.2, free, 0.14, function(now: number)
		return where(now, V3(0, 9, 0))
	end, 4, "snow", { spread = 120 })
	k:look(h, "", 0)
	k:cue(free + 0.05, "leaves", 1.2)
	Craft.aside(k, free + 0.05, 0.9, 0.1)
	plop(k, b, on, function()
		return b:tip("nose")
	end)
	k:pose(on + 0.35, on + 0.55, out - 0.45, out - 0.3, { neck = 0.08, head = -0.14, tilt = 0.14 * k.dir }) -- это что?
	k:look(on + 0.4, "owner", 0.6)
	k:look(out - 0.4, "", 0)
	k:cue(out, "sneeze", 0.9)
	flick(k, out)
	return Ways.shed(k, b, home + 0.2)
end

-- Китоглав замер и смотрит в упор. На голову падает ком, второй, колпак. Не дрогнул, только глаз косит. Колпак сполз на клюв... щёлк! Снег осыпался, и он снова столб. Поклонился: ёлка поклонилась в ответ.
local function statue(k: any, b: any): any
	local go = Craft.walk(k, 0.25 * Craft.notice(k), Craft.room(k, 0, 0, 0.7))
	local first = max(0.8, go + 0.1)
	local fall = { first, first + 1, first + 2 }
	local turn = fall[3] + 0.55
	local slip = turn + 0.65
	local clack = slip + 0.75
	local home = clack + 0.6
	local bow = home + 1.05
	local answer = bow + 0.6
	local r = clamp(0.24 * k.h, 1.6, 4.5)
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local function slid(now: number): number
		return ease((now - slip) / (clack - 0.2 - slip))
	end
	local function drop(i: number): number -- оба кома едут следом и валятся с клюва
		return clack + 0.02 * i
	end
	alive(k, b, { hits = { { fall[1] - 0.4, 0.3 }, { fall[2] - 0.4, 0.4 }, { fall[3] - 0.45, 0.5 }, { home, 0.4 } }, pull = function(now: number): (Vector3, number)
		return -away, 0.32 * hill(now, answer - 0.35, answer, answer + 0.3, answer + 0.75)
	end, fall = { [3] = fall[1] - 0.35, [2] = fall[2] - 0.35 }, hat = { off = fall[3] - 0.42, on = fall[3], back = clack, home = home, size = 0.7 * r / 3.1 * 1.6, where = function(now: number): Vector3
		local u = slid(now)
		return (b:tip("brow") + V3(0, 1.3 * r, 0)):Lerp(b:tip("nose"):Lerp(b:tip("brow"), 0.62) + V3(0, 0.1 * r, 0), u)
	end, lean = function(now: number): CFrame
		return A(-0.7 * slid(now), 0, 0.05 * sin(now * 30) * hill(now, slip, slip + 0.1, clack - 0.3, clack - 0.2))
	end } })
	local c = k:at(0, 0, 0)
	for i, w in { r, 0.72 * r } do -- снеговик на голове
		b:put("ball", w, "FFFFFF", function(now: number): (any, any)
			if now < fall[i] - 0.35 or now > drop(i) then
				return nil, nil
			end
			local function seat(): Vector3
				return b:tip("brow") + V3(0, if i == 1 then 0.3 * r else 0.98 * r, 0)
			end
			local size = if now > slip then 1 - 0.35 * slid(now) else 1
			return if now < fall[i] then b:fly(V3(c.X, 9 - 2 * i, c.Z + 1), seat, fall[i] - 0.35, fall[i], 2, now) else seat(), size
		end)
	end
	k:look(go, "thing", 1)
	for i, q in fall do -- только чуть осел
		k:pose(q - 0.01, q + 0.05, q + 0.09, q + 0.3, { lift = -0.02, neck = -0.03 })
		k:cue(q, "thud", 0.6)
		k:cue(q - 0.38, "leaves", 0.5)
		k:cue(q - 0.45, "gust", 0.3)
		b:burst(q, function()
			return b:tip("brow")
		end, 10, "snow")
		k:pose(q + 0.22, q + 0.27, q + 0.31, q + 0.38, { shut = 1 }) -- моргнул
		k:pose(q + 0.36, q + 0.44, q + 0.68, q + 0.8, { tilt = 0.3 * k.dir, look = 0.16 * k.dir }) -- и покосился: это что было?
		k:curve(q + 0.35, q + 0.75, "tail", function(now: number): number -- один хвост и выдаёт
			return 0.25 * sin((now - q) * 20) * hill(now, q + 0.35, q + 0.4, q + 0.6, q + 0.75)
		end)
	end
	k:pose(turn, slip, clack - 0.12, clack + 0.1, { look = -0.6 * k.dir, tilt = -0.42 * k.dir }) -- медленно повернул голову одним глазом к ёлке
	k:cue(slip, "skid", 0.4)
	k:pose(clack - 0.34, clack - 0.1, clack - 0.05, clack + 0.03, { jaw = -0.7, head = 0.1 })
	k:pose(clack - 0.02, clack + 0.05, clack + 0.1, clack + 0.32, { neck = 0.14, shut = 1, ears = 0.8, tail = 0.4 })
	k:cue(clack, "peck", 1.4)
	b:burst(clack, function()
		return b:tip("nose")
	end, 26, "snow", { speed = 15, spread = 110 })
	k:pose(home + 0.25, home + 0.3, home + 0.34, home + 0.42, { shut = 1 }) -- снова столб
	k:pose(bow - 0.45, bow, bow + 0.35, bow + 0.8, { neck = -0.24, pitch = -0.08, hinge = -1, spread = 0.4 })
	k:cue(answer, "leaves", 0.8)
	k.more = function(a: number, z: number) -- и дальше столбом, только голову то на один бок, то на другой
		local s = k.dir
		for q = a, z - 0.75, 0.8 do
			k:pose(q, q + 0.14, q + 0.6, q + 0.78, { tilt = 0.4 * s, look = 0.35 * s, neck = -0.05 })
			k:pose(q + 0.3, q + 0.35, q + 0.38, q + 0.45, { shut = 1 })
			s = -s
		end
	end
	return Ways.shed(k, b, answer + 0.8)
end

-- Шутка: толкнул раз, другой: ничего. Ну и ладно, повернулся к хозяину. Тут-то всё и упало.
local function later(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local m = bump(k, b, t, { y = 1.8 })
	local two = m.free + 0.62
	k:wait(two + 0.1)
	local free = two + 0.12
	local z = m.z + 0.02 * k.h
	local turn = if k.air then free + 0.7 else k:spin(free + 0.35, 0, z + 0.25 * k.h, 0.8 * pi * k.dir)
	if k.air then
		k:glide(turn, 0, k:last().y, z + 0.25 * k.h, 0.8 * pi * k.dir)
	end
	local on = turn + 0.65
	local shake = on + 0.75
	alive(k, b, { hits = { { m.hit, 0.35 }, { two, 0.45 }, { on - 0.3, 0.3 } }, fall = { [2] = on - 0.32, [3] = on - 0.25 }, eat = function(now: number): number
		return if now < on - 0.3 then 1 else max(0.03, max(1 - ease((now - on + 0.3) / 0.12), ease((now - k.long + 1) / 0.6)))
	end })
	k:pose(two - 0.25, two, two + 0.05, two + 0.3, { slide = -0.07, neck = -0.05 })
	k:cue(two, "leaves", 0.9)
	k:pose(two + 0.15, two + 0.35, free + 0.4, free + 0.6, { neck = 0.2, tilt = 0.2 * k.dir }) -- глядит вверх: и всё?
	k:look(turn - 0.2, "owner", 0.7)
	k:pose(turn, turn + 0.2, on - 0.05, on, { neck = 0.1, ears = -0.2 })
	local r = 0.62 * k.h
	local function back(): Vector3
		return b:tip("brow"):Lerp(b:tip("back"), 0.4)
	end
	b:put("ball", r, "FFFFFF", function(now: number): (any, any)
		if now < on - 0.28 or now > shake + 0.18 then
			return nil, nil
		end
		return if now < on then b:fly(k.thing * V3(0, 9, 0), back, on - 0.28, on, 1.5, now) else back(), if now > shake then 1 - 0.7 * (now - shake) / 0.18 else 1
	end)
	plop(k, b, on, back)
	k:cue(on - 0.3, "leaves", 1.2)
	Craft.wring(k, shake, shake + 0.8, 1.3)
	b:burst(shake + 0.1, back, 30, "snow", { speed = 16, spread = 120, size = 1.4 })
	return Ways.shed(k, b, shake + 0.75)
end

return {
	fir = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "moss_shoebill" then
			return statue(k, b)
		elseif k.big then
			if k.kind == "paw" or k.kind == "hoof" or k.kind == "fly" or k.kind == "bird" then
				return scratch(k, b)
			end
			return sneeze(k, b)
		elseif k.joke then
			return later(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
