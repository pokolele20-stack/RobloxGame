--!nonstrict
-- Большая миска: у каждого тела свой способ достать еду, а миска от этого качается, плещет и подбрасывает куски. Лапы стоят на снегу, в миску лезет только морда, лапа или хобот.
local Bow = require(script.Parent.Bow)
local Craft = require(script.Parent.Craft)
local Ways = require(script.Parent.Ways)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, exp, sin, cos = math.pi, math.min, math.max, math.exp, math.sin, math.cos
local clamp = math.clamp
local ease, hill = Kit.ease, Kit.hill
local RIM, SOUP = 1.42, 1.35 -- высота края и похлёбки
local MEAT, BONE, FISH = "8A4B2C", "F4EBD8", "5FA8E8"

-- Миску качнули: ближний край вниз на amp радиан, дальше она сама доплясывает. hits: { секунда, наклон (минус: от зверя) }.
local function rock(k: any, hits: { { number } })
	local near = k:at(0, 0, 0) * V3(-1, 0, -1)
	local dir = near.Unit
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local a = 0
		for _, q in hits do
			local u = t - q[1]
			if u > 0 then
				a += q[2] * (hill(u, 0, 0.07, 0.1, 0.3) - 0.45 * exp(-4 * max(0, u - 0.22)) * sin(15 * max(0, u - 0.22)))
			end
		end
		return Bits.tilt(k, if a >= 0 then dir else -dir, math.abs(a), 2.1), nil
	end)
end
-- Кусок вылетел из миски и пойман пастью в секунду z.
local function morsel(k: any, b: any, a: number, z: number, up: number, kind: string, size: number, color: string, from: Vector3?)
	local c = k:at(0, 0, 0)
	local start = from or V3(0.4 * k.dir, SOUP, c.Z)
	b:burst(a, start, 12, "food")
	b:put(kind, size, color, function(t: number): (any, any)
		if t < a or t > z + 0.03 then
			return nil, nil
		end
		return CF(b:fly(start, function()
			return start:Lerp(b:bite(), ease((t - a) / (z - a)))
		end, a, z, up, t)) * A((t - a) * 9, (t - a) * 4, 0), nil
	end)
	k:pose(z - 0.3, z - 0.1, z - 0.03, z + 0.05, { jaw = -0.7 })
	b:burst(z, function()
		return b:bite()
	end, 5, "food", { speed = 7 })
	k:cue(z, "chomp", 1)
end
-- Конец: дожевал и облизнулся.
local function done(k: any, b: any, t: number, chews: number): any
	k:pose(t, t + 0.2, t + 0.5, t + 0.9, { ears = 0.4, tail = 0.3, neck = 0.06 })
	if k.joke and k:at(0, 0, 0).Z < 0 then -- шутка: перец. Чихнул в миску, похлёбка ему же на морду
		local a = t + 0.55
		k:move("sneeze", a - 0.45, 1, 0.8)
		k:cue(a, "sneeze", 1)
		b:burst(a + 0.05, V3(0, SOUP, k:at(0, 0, 0).Z + 1), 20, "food", { speed = 16 })
		b:burst(a + 0.3, function()
			return b:bite()
		end, 9, "food", { speed = 6 })
		k:pose(a + 0.2, a + 0.3, a + 0.6, a + 0.8, { shut = 1, ears = -0.6, neck = 0.1 })
		k:move("shake", a + 0.75, 0.7, 0.6)
		k:finish(max(a + 1.1, Craft.back(k, a + 1.4)))
		return Bow.done(k)
	end
	local home = Craft.back(k, t + 0.1)
	local free = Bits.chew(k, t, math.clamp(math.floor((k.long - t - 0.95) / (0.24 + 0.006 * k.h)), 1, chews)) -- дожёвывает, сколько есть времени
	k:finish(max(free, home))
	return Bow.done(k)
end

local SCENE: { [string]: (any, any) -> any } = {}

-- Мягкая лапа: шлёпнул по краю, миска клюнула и выстрелила куском, встал на дыбы и поймал.
function SCENE.paw(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.bump(k, t, { y = RIM, flat = true, ways = { "paw" }, hold = 0.12 })
	local h = m.hit
	rock(k, { { h, 0.24 } })
	k:cue(h, "thud", 0.8)
	local z = h + 1.05
	morsel(k, b, h + 0.03, z, 3 + 0.35 * k.h, "ball", 1.5, MEAT)
	k:look(h + 0.1, "", 0)
	k:pose(h + 0.12, h + 0.3, h + 0.4, h + 0.6, { neck = 0.25, ears = 0.6 })
	k:rear(h + 0.5, z - 0.05, z + 0.5, 0.5)
	k:pose(z - 0.35, z - 0.05, z + 0.02, z + 0.3, { neck = 0.16, head = 0.2 })
	k:pose(z + 0.4, z + 0.52, z + 0.56, z + 0.85, { lift = -0.05, neck = -0.12, tail = 0.35 })
	k:cue(z + 0.5, "thud", 0.5)
	return done(k, b, z + 0.55, 2)
end

-- Копыто: топнул по краю, кусок сел на лоб между рогами; балансирует, подкинул и проглотил.
function SCENE.hoof(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.bump(k, t, { y = RIM, flat = true, ways = { "paw" }, hold = 0.1 })
	local h = m.hit
	rock(k, { { h, 0.22 } })
	k:cue(h, "thud", 0.8)
	local sit, toss = h + 0.7, h + 1.36
	local z = toss + 0.6
	local c = k:at(0, 0, 0)
	local start = V3(0.3 * k.dir, SOUP, c.Z)
	local r = 0.65
	b:burst(h + 0.03, start, 12, "food")
	local function brow(): Vector3
		return b:tip("brow") + V3(0, r * 0.8, 0)
	end
	b:put("ball", 2 * r, MEAT, function(now: number): (any, any)
		if now < h + 0.03 or now > z + 0.03 then
			return nil, nil
		elseif now < sit then
			return CF(b:fly(start, brow, h + 0.03, sit, 2 + 0.25 * k.h, now)) * A((now - h) * 8, 0, 0), nil
		elseif now < toss then
			return CF(brow() + V3(0.12 * sin((now - sit) * 9), 0, 0)) * A(0, 0, -0.5 * sin((now - sit) * 9)), nil
		end
		return CF(b:fly(brow, function()
			return b:bite()
		end, toss, z, 0.22 * k.h, now)) * A((now - toss) * 10, 0, 0), nil
	end)
	k:look(h + 0.1, "", 0)
	k:pose(h + 0.3, sit - 0.05, sit, sit + 0.2, { neck = 0.2, head = 0.05 })
	k:pose(sit, sit + 0.08, sit + 0.1, sit + 0.35, { neck = -0.14, lift = -0.02, shut = 1 })
	for i = 0, 1 do -- ловит равновесие всем телом: голова в одну сторону, круп в другую, нога переступает
		local a = sit + 0.06 + i * 0.27
		local q = if i % 2 == 0 then k.dir else -k.dir
		k:pose(a, a + 0.15, a + 0.17, a + 0.36, { tilt = 0.3 * q, shift = 0.035 * q, roll = -0.09 * q, look = 0.14 * q, ears = 0.6, tail = 0.35, lift = -0.02 })
		Craft.step(k, a, q, 0.22)
	end
	k:pose(toss - 0.26, toss - 0.08, toss - 0.06, toss + 0.06, { neck = -0.24, lift = -0.03 })
	k:pose(toss - 0.04, toss + 0.1, z - 0.02, z + 0.3, { neck = 0.3, head = 0.22, pitch = 0.08, tail = 0.3 })
	k:pose(z - 0.3, z - 0.1, z - 0.03, z + 0.05, { jaw = -0.6 })
	k:cue(z, "chomp", 1)
	return done(k, b, z + 0.1, 3)
end

-- Хобот: втянул похлёбку, хобот вверх, струя себе в рот.
local function trunk(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local m = Craft.bump(k, t, { y = SOUP - 0.1, depth = 1.1, ways = { "trunk" }, hold = 0.75, soft = 0.4 })
	local h = m.hit
	rock(k, { { h, 0.06 } })
	b:spray(h, h + 0.6, 0.15, V3(0, SOUP, c.Z + 1.4), 4, "food", { speed = 6, size = 0.45 })
	k:cue(h + 0.1, "spout", 0.4)
	k:pose(h + 0.1, h + 0.5, m.free, m.free + 0.3, { lift = -0.02, tail = 0.35, ears = -0.3 })
	local up = m.free + 0.5 + 0.012 * k.h
	local z = up + 0.9
	k:pose(m.free, up, z, z + 0.4, { pitch = 0.16, hinge = -1, neck = 0.24, head = 0.2, jaw = -0.6, ears = 0.8, tail = 0.4 })
	local top = V3(0, 0.94 * k.h, k:tip("nose").Z + m.z - 0.2 * k.h)
	k:touch("trunk", m.free + 0.05, up, z, z + 0.5 + 0.012 * k.h, function(now: number): Vector3
		return top + V3(0.3 * sin(now * 7), 0.15 * sin(now * 11), 0)
	end, 1.4)
	b:jet(up, z, function()
		return b:tip("trunk")
	end, function()
		return b:bite()
	end, 0.32 * k.h, 0.62 + 0.035 * k.h, "F2A24A", 12)
	k:cue(up, "trumpet", 0.8)
	b:spray(up + 0.35, z + 0.3, 0.14, function()
		return b:bite()
	end, 3, "food", { speed = 7, size = 0.4 })
	return done(k, b, z + 0.2, 2)
end

-- Тяжёлый: рухнул передними лапами на край, вся еда взлетела столбом и посыпалась ему в рот. У гидры рта два.
function SCENE.heavy(k: any, b: any): any
	if k:has("trunk") then
		return trunk(k, b)
	end
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local m = Craft.slam(k, t - 0.1, { y = RIM, soft = 0.2 })
	local h = m.hit
	rock(k, { { h, 0.3 } })
	k:cue(h, "thud", 1.4)
	k:cue(h, "gust", 0.25)
	k:snow(h, V3(0, 0, c.Z), 3.2, 1)
	b:burst(h + 0.02, V3(0, SOUP, c.Z), 22, "food", { speed = 18, spread = 35 })
	local mouths = if k.s == "toxic_hydra" then { "nose", "noseBL", "noseBR" } else { "" }
	local z = 0
	for i = 0, 5 do
		local a, to = h + 0.03, h + 0.72 + i * 0.13
		z = to
		local start = V3(0.5 * sin(i * 2.4), SOUP, c.Z + 0.5 * cos(i * 2.4))
		local mouth = mouths[i % #mouths + 1]
		b:put(if i % 3 == 1 then "fish" else "ball", 0.9 + 0.25 * (i % 2), if i % 3 == 1 then FISH else MEAT, function(now: number): (any, any)
			if now < a or now > to + 0.03 then
				return nil, nil
			end
			return CF(b:fly(start, function()
				return start:Lerp(if mouth == "" then b:bite() else b:tip(mouth), ease((now - a) / (to - a)))
			end, a, to, 2.5 + 0.35 * k.h + i * 0.35, now)) * A((now - a) * 9, now * 3, 0), nil
		end)
		k:cue(to, "chomp", 0.7)
		k:pose(to - 0.09, to - 0.01, to, to + 0.08, { neck = 0.05, tail = 0.08 })
	end
	k:look(h + 0.05, "", 0)
	k:pose(h + 0.35, h + 0.65, z, z + 0.25, { neck = 0.24, head = 0.22, jaw = -0.55, ears = 0.4 })
	return done(k, b, z + 0.12, 3)
end

-- Язык стрелой: раз, два, а третий кусок больше головы.
function SCENE.low(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local list = { { 0.95, "ball", MEAT }, { 1.05, "fish", FISH }, { 1.7, "ball", MEAT } }
	local at = t + 0.35
	k:pose(t - 0.1, t + 0.25, at + 2, at + 2.4, { lift = -0.05, neck = 0.04, tail = 0.25 })
	k:look(t, "", 0)
	for i, q in list do
		local out, home = at + 0.14, at + 0.14 + (if i == 3 then 0.45 else 0.28)
		local spot = V3((i - 2) * 0.9 * k.dir, SOUP + 0.2, c.Z + 1.2)
		local size: number, from = q[1] :: any, at
		b:rod(0.38, "FF7D9C", function(now: number): (Vector3?, Vector3?)
			if now < from or now > home then
				return nil, nil
			end
			local bite = b:bite()
			local u = if now < out then ease((now - from) / 0.14) else 1 - ((now - out) / (home - out)) ^ 2
			return bite, bite:Lerp(spot, u)
		end)
		b:put(q[2], size, q[3], function(now: number): (any, any)
			if now < out or now > home + (if i == 3 then 0.35 else 0.02) then
				return nil, nil
			end
			local bite = b:bite()
			local u = math.clamp(1 - ((now - out) / (home - out)) ^ 2, 0, 1)
			return bite:Lerp(spot, u), if now > home then 1 - 0.9 * (now - home) / 0.35 else 1
		end)
		b:burst(out, spot, if i == 3 then 14 else 7, "food")
		k:pose(at - 0.18, at - 0.05, at - 0.04, at + 0.05, { neck = 0.1, slide = 0.02 })
		k:pose(at - 0.04, at + 0.06, home - 0.05, home + 0.1, { jaw = -0.55, neck = -0.1, slide = -0.03 })
		k:pose(home - 0.03, home + 0.05, home + 0.07, home + 0.28, { slide = 0.02 * i, neck = 0.08 * i, ears = -0.4, tail = 0.15 * i })
		k:cue(out, "peck", 0.6)
		k:cue(home, "chomp", 0.6 + 0.2 * i)
		at = home + (if i == 2 then 0.55 else 0.3)
	end
	local z = at - 0.3
	k:pose(z, z + 0.12, z + 0.5, z + 0.8, { jaw = -0.35, shut = 1, neck = 0.12 }) -- еле влезло
	return done(k, b, z + 0.6, 3)
end

-- Рука: поднял миску двумя руками и пьёт через край.
function SCENE.hand(k: any, b: any): any
	local arm = if k:has("armL") then "arm" elseif k:has("tentAL") then "tentA" else nil
	if not arm then
		return SCENE.heavy(k, b)
	end
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local wide = min(2.8, 0.3 * k.h)
	local plan = Craft.plan(k, arm .. "L", V3(0, RIM - 0.2, c.Z + 2.2), 0.2)
	local go = t + 0.35
	if k.air then
		k:glide(go, 0, max(0, plan.y), plan.z)
	else
		go = Craft.walk(k, t, plan.z)
	end
	local h = go + 0.45
	local up, z = h + 0.55, h + 1.6
	local down = z + 0.45
	-- Где миска: центр едет ко рту, край наклоняется в рот.
	local bite = k:tip("nose") + V3(0, 0, plan.z)
	local rest = V3(0, 0, c.Z)
	local function place(now: number): (Vector3, number)
		local u = ease((now - h - 0.05) / (up - h - 0.05)) * (1 - ease((now - z) / (down - z)))
		local a = 0.55 * hill(now, up - 0.1, up + 0.4, z - 0.15, z + 0.2)
		if u > 0 then -- к настоящей пасти, где бы она сейчас ни была: ближний край под губой, миска перед мордой, а не на лбу
			bite = b:bite()
		end
		return rest:Lerp(V3(0, bite.Y - 1.75 - 0.04 * k.h, bite.Z - 3 - 0.04 * k.h), u) - V3(0, 0, 1.6 * u * (1 - u)), a
	end
	local spin = k.thing.Rotation
	local function frame(now: number): CFrame -- миска в осях сцены
		local p, a = place(now)
		return CF(p) * CF(0, RIM, 2.6) * A(a, 0, 0) * CF(0, -RIM, -2.6) * spin
	end
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		return k.thing:Inverse() * frame(now), nil
	end)
	for _, side in { -1, 1 } do
		Craft.hold(k, arm .. (if side < 0 then "L" else "R"), h - 0.3, h, down, down + 0.4, function(now: number): Vector3
			return frame(now) * spin:Inverse() * V3(side * wide, RIM - 0.35, 1.2)
		end, 1.5)
	end
	k:pose(h - 0.35, h, h + 0.1, h + 0.5, { pitch = plan.tilt, hinge = -1, lift = -plan.drop, arms = 0.4 })
	k:pose(down - 0.35, down, down + 0.05, down + 0.4, { pitch = plan.tilt, hinge = -1, lift = -plan.drop })
	k:pose(up - 0.1, up + 0.35, z - 0.1, z + 0.25, { neck = 0.14, head = 0.2, jaw = -0.5, shut = 1, slide = 0.03, tail = 0.3 })
	for i = 0, 2 do
		local a = up + 0.3 + i * 0.25
		k:pose(a, a + 0.1, a + 0.12, a + 0.24, { neck = 0.05, chest = 0.03 })
		k:cue(a + 0.05, "chomp", 0.6)
	end
	b:spray(up + 0.3, z - 0.1, 0.16, function()
		return b:bite()
	end, 3, "food", { speed = 5, size = 0.4 })
	k:cue(down, "thud", 0.8)
	k:pose(down + 0.3, down + 0.6, down + 0.8, down + 1.2, { neck = 0.2, jaw = -0.4, ears = 0.5, arms = 0.6 }) -- выдохнул
	b:burst(down + 0.55, function()
		return b:bite()
	end, 6, "steam")
	k:finish(max(down + 0.6, Craft.back(k, down + 0.3)))
	return Bow.done(k)
end

-- Клюв: выдернул рыбу за хвост, запрокинул голову, подкинул, поймал, проглотил волной по шее.
function SCENE.bird(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	if k.s == "moss_shoebill" then -- замер над миской, как на охоте: один глаз, другой, моргнул, и вдруг
		local s = k.dir
		for i = 0, 1 do
			local a = t + i * 0.42
			k:pose(a, a + 0.07, a + 0.34, a + 0.42, { tilt = 0.5 * s, look = 0.32 * s, neck = -0.06 - 0.05 * i })
			k:pose(a + 0.14, a + 0.18, a + 0.2, a + 0.27, { shut = 1 })
			k:pose(a + 0.08, a + 0.2, a + 0.24, a + 0.4, { ears = 0.8, tail = 0.25 })
			s = -s
		end
		Craft.step(k, t + 0.2, k.dir, 0.3)
		t += 0.85
	end
	local m = Craft.bump(k, t, { y = SOUP + 0.3, depth = 0.5, ways = { "nose" }, hold = 0.12, soft = 0.3, wind = if k.s == "moss_shoebill" then 0.16 else nil })
	local h = m.hit
	rock(k, { { h, 0.1 }, { h + 0.22, -0.08 } })
	k:cue(h, "peck", 1)
	b:burst(h, V3(0, SOUP, c.Z + 1.6), 12, "food")
	local up = h + 0.55
	local toss = up + 0.35
	local z = toss + 0.75
	b:put("fish", 1.9, FISH, function(now: number): (any, any)
		if now < h or now > z + 0.12 then
			return nil, nil
		elseif now < toss then
			local flap = sin(now * 26) * 0.4
			return CF(b:bite()) * A(0, flap, pi / 2) * CF(0.5, 0, 0), nil
		end
		return CF(b:fly(function()
			return b:bite()
		end, function()
			return b:bite()
		end, toss, z, 0.3 * k.h, now)) * A(0, 0, pi / 2 + (now - toss) * 2 * pi / (z - toss)), 1 - 0.8 * ease((now - z) / 0.12)
	end)
	k:look(h, "", 0)
	k:pose(h + 0.1, up, up + 0.05, toss, { neck = 0.16, head = 0.1, pitch = 0.05 })
	k:pose(up, toss - 0.1, toss - 0.08, toss + 0.05, { neck = -0.14 })
	k:pose(toss - 0.06, toss + 0.08, z, z + 0.3, { neck = 0.32, head = 0.24, pitch = 0.1, jaw = -0.35, spread = 0.5, beat = 0.35 })
	k:cue(z, "chomp", 1)
	k:pose(z, z + 0.14, z + 0.18, z + 0.4, { neck = 0.12, head = -0.1 })
	k:pose(z + 0.2, z + 0.36, z + 0.4, z + 0.7, { neck = -0.16, chest = 0.06, shut = 1 })
	k:move("flare", z + 0.35, 1, 0.55)
	k:finish(max(z + 0.7, Craft.back(k, z + 0.3)))
	return Bow.done(k)
end

-- Парящий: нырнул мордой в похлёбку, всплеск стеной, вынырнул с куском на носу, бочка, проглотил.
function SCENE.fly(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local m = Craft.bump(k, t, { y = SOUP - 0.1, depth = 1.3, hold = 0.15, soft = 0.5 })
	local h = m.hit
	rock(k, { { h, 0.14 } })
	k:cue(h, "spout", 0.8)
	b:burst(h, V3(0, SOUP, c.Z + 1.2), 20, "food", { speed = 17, spread = 40 })
	local up = m.free + 0.65
	local z = up + 0.85
	k.stops[#k.stops] = nil
	local high = max(0.3 * k.h, Craft.clear(k))
	k:glide(up, 0, high, m.z + 0.12 * k.h, 0)
	k:glide(z, 0, high, m.z + 0.16 * k.h, 0)
	k:pose(m.free, m.free + 0.3, up, up + 0.4, { pitch = 0.3, tail = -0.3, beat = 0.5, spread = 0.8 })
	Craft.roll(k, up - 0.2, z, k.dir)
	morsel(k, b, m.free, z, high * 0.6 + 2, "ball", 1.4, MEAT, V3(0, SOUP, c.Z + 1.2))
	k:pose(z, z + 0.15, z + 0.25, z + 0.6, { neck = 0.1, tail = 0.4, fold = 0.3 })
	b:burst(z, function()
		return b:bite()
	end, 8, "food")
	return done(k, b, z + 0.15, 2)
end

-- Щупальца: левое присосалось к куску и несёт под бороду, а правое уже тянется за следующим; третий кусок тащат вдвоём.
function SCENE.tent(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.plan(k, "tentAL", V3(0, SOUP + 0.3, c.Z + 1.7), 0.5, 1.5)
	local go = t + 0.45
	k:glide(go, 0, max(0, plan.y), plan.z)
	local one, two, three = go + 0.3, go + 0.75, go + 1.4 -- присосалось
	local TIME = 0.55
	local out = three + 0.8
	local function spot(x: number): Vector3
		return V3(x, SOUP + 0.25, c.Z + 1.7)
	end
	local over = V3(0, 0.26 * k.h, -0.36 * k.h) -- проносит высоко перед бородой, на фоне неба
	local function mouth(): Vector3
		return b:bite() + V3(0, 0, -0.03 * k.h)
	end
	local function by(): Vector3
		return b:bite() + over
	end
	local x = 0.09 * k.h
	local left = Craft.route({ { go - 0.2, spot(-x) + V3(0, 1.5, 0.5) }, { one, spot(-x) }, { one + 0.08, spot(-x) }, { one + 0.36, by }, { one + TIME, mouth }, { one + TIME + 0.1, mouth }, { one + 0.95, by }, { three, spot(-x) }, { three + 0.1, spot(-x) }, { three + 0.45, by }, { out, mouth } })
	local right = Craft.route({ { two - 0.35, spot(x) + V3(0, 1.8, 0.5) }, { two, spot(x) }, { two + 0.08, spot(x) }, { two + 0.36, by }, { two + TIME, mouth }, { two + TIME + 0.05, mouth }, { three, spot(x) }, { three + 0.1, spot(x) }, { three + 0.45, by }, { out, mouth } })
	k:touch("tentAL", go - 0.35, one, out, out + 0.5, left, 1.5)
	k:touch("tentAR", two - 0.5, two, out, out + 0.5, right, 1.5)
	rock(k, { { one, 0.08 }, { two, 0.08 }, { three, 0.16 } })
	-- Кусок сидит в кольце щупальца, пока не дошёл до рта.
	local function carried(kind: string, size: number, color: string, from: number, to: number, hand: () -> Vector3)
		b:burst(from + 0.06, function()
			return hand()
		end, 7, "food")
		b:put(kind, size, color, function(now: number): (any, any)
			if now < from or now > to + 0.12 then
				return nil, nil
			end
			return CF(hand():Lerp(b:bite(), ease((now - to + 0.1) / 0.1))) * A(0, now * 2, 0), 1 - 0.85 * ease((now - to) / 0.12)
		end)
		k:cue(from, "peck", 0.6)
		k:pose(to - 0.26, to - 0.08, to - 0.02, to + 0.08, { jaw = -0.55, neck = -0.05 })
		k:pose(to + 0.04, to + 0.14, to + 0.16, to + 0.36, { neck = 0.08, lift = 0.02, shut = 1 })
		k:cue(to, "chomp", 0.9)
	end
	local r = 0.185 * k.h
	carried("ball", r, MEAT, one, one + TIME, function()
		return b:tip("tentAL") + V3(0, 0, 0.2 * r)
	end)
	carried("fish", 1.2 * r, FISH, two, two + TIME, function()
		return b:tip("tentAR") + V3(0, 0, 0.2 * r)
	end)
	carried("ball", 1.8 * r, MEAT, three, out, function()
		return (b:tip("tentAL") + b:tip("tentAR")) / 2
	end)
	k:look(go, "", 0)
	k:pose(one, one + 0.15, one + 0.4, one + 0.6, { roll = 0.06 })
	k:pose(two, two + 0.15, two + 0.4, two + 0.6, { roll = -0.06 })
	k:pose(three - 0.1, three + 0.1, three + 0.3, out, { lift = -0.03, pitch = -0.04 }) -- тяжёлый, упёрся
	b:lick(out + 0.3, out + 0.75)
	return done(k, b, out + 0.45, 2)
end

-- Йети садится, поднимает миску двумя лапами над мордой и опрокидывает в пасть. Выросшему это на один глоток.
local function yeti(k: any, b: any): any
	local t = 0.25 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local l = k:front(-1)
	local grab = if k.big then 2 else 2.5 -- за бока, на ширине миски
	local go, F, W = Craft.beside(k, t, clamp(c.Z + 0.9 - l.a.Z - 0.15 * k.len, -0.35 * k.h, 0.3 * k.h), c)
	local h = go + 0.4
	local up = h + 0.6
	local z = up + 0.6 + 0.7 * Craft.calm(k)
	local down = z + 0.6
	local rest = CF(c.X, 0, c.Z)
	local spin = k.thing.Rotation
	local function part(now: number): number
		return sin(pi * (ease((now - h - 0.04) / (up - h - 0.04)) * (1 - ease((now - z) / (down - z)))) ^ 4)
	end
	local function cup(now: number): CFrame -- миска в осях сцены: перед пастью и выше неё, край к морде
		local u = ease((now - h - 0.04) / (up - h - 0.04)) * (1 - ease((now - z) / (down - z)))
		if u <= 0 then
			return F * rest
		end
		local a = 0.8 * hill(now, up - 0.05, up + 0.45, z - 0.2, z + 0.15)
		local bite = F:Inverse() * b:bite()
		local edge = V3(0, bite.Y - 0.07 * k.h, bite.Z - 0.05 * k.h) -- где ближний край
		local high = CF(edge) * A(a, 0, 0) * CF(0, -RIM, -2.9)
		return F * CF(rest.Position:Lerp(high.Position, u) + V3(0, 0.8 * k.h * 0.045 * part(now), 0)) * CFrame.identity:Lerp(high.Rotation, u)
	end
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		return k.thing:Inverse() * cup(now) * W:Inverse() * spin, nil
	end)
	for _, side in { -1, 1 } do
		local arm = k:front(side)
		local function hold(now: number): Vector3
			return cup(now) * V3(side * grab, RIM - 0.5, 0.6) + W * V3(side * (5 * k.h * 0.045 * part(now)), 0, 0)
		end
		k:paw(arm, h - 0.45, down + 0.4, { { h - 0.12, function(now: number): Vector3
			return hold(now) + W * V3(side * 0.12 * k.h, 0.05 * k.h, 0)
		end, -0.2 }, { h, hold, 0, hit = true }, { down, hold, 0 } })
	end
	Craft.squat(k, h - 0.55, h - 0.12, h + 0.05, up)
	Craft.sit(k, h + 0.12, up + 0.12, z - 0.1, down - 0.2)
	k:pose(up - 0.1, up + 0.4, z - 0.1, z + 0.25, { neck = 0.02, head = 0.1, jaw = -0.7, shut = 1 })
	k:look(h, "", 0)
	k:cue(h, "peck", 0.8)
	b:jet(up + 0.35, z - 0.25, function(now: number): Vector3
		return cup(now) * V3(0, SOUP, 2.6)
	end, function()
		return b:bite()
	end, 0.2, 1 + 0.05 * k.h, "F2A24A", 6)
	for a = up + 0.45, z - 0.25, 0.27 do
		k:pose(a, a + 0.1, a + 0.12, a + 0.25, { neck = 0.05, chest = 0.04 })
		k:cue(a + 0.05, "chomp", 0.8)
	end
	k:cue(down, "thud", 1)
	Craft.squat(k, down - 0.32, down - 0.02, down + 0.1, down + 0.5)
	b:lick(down + 0.25, down + 0.75)
	k:move("yard_wag", down + 0.3, 0.8, 0.6)
	b:lick(down + 1.05, down + 1.55, -k.dir) -- по дороге домой ещё раз, с другой стороны
	k:cue(down + 1.3, "chomp", 0.5)
	k:finish(max(down + 0.5, Craft.back(k, down + 0.4)))
	return Bow.done(k)
end

-- Прыгун: обеими лапками надавил на край, кусок улетел выше головы, подпрыгнул и снял его с неба.
function SCENE.hop(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.bump(k, t, { y = RIM, hold = 0.12, soft = 0.2 })
	local h = m.hit
	rock(k, { { h, 0.3 } })
	k:cue(h, "thud", 0.6)
	k:look(h + 0.05, "", 0)
	k:pose(h + 0.1, h + 0.3, h + 0.4, h + 0.55, { neck = 0.25, ears = 0.7 })
	local high = 2.6 + 0.12 * k.h
	local fly = 2 * math.sqrt(2 * high / Kit.G)
	local off = h + 0.75
	local land = k:leap(off - k.body.sink, 0, m.z, 0, high)
	local z = land - fly * 0.5
	morsel(k, b, h + 0.03, z, 4.2 + 0.4 * k.h, "ball", 1.3, MEAT)
	k:pose(off, z - 0.03, z + 0.05, land, { neck = 0.2, arms = 0.9, ears = -0.5 })
	k:cue(land, "thud", 0.5)
	return done(k, b, land + 0.2, 3)
end

-- Большому миска на один нос: сунул морду, вдохнул всё разом, миска присосалась. Поднял голову вместе с ней, не видит, потряс, она слетела на место.
local function giant(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local way = { y = SOUP + 0.45, depth = 1.3, ways = { "nose", "chin", "brow" }, hold = 0.35, soft = 1.2 }
	local hop = Craft.find(k, way).cost > 9 and #k.legs > 2 -- шеей до миски не нагнуться: топнул, и миска сама прыгнула ему на морду
	local m, thud = nil :: any, 0
	if hop then
		local go = Craft.near(k, t, 0.1)
		thud = go + 0.75
		k:rear(go + 0.05, thud - 0.25, thud, 0.36)
		k:cue(thud, "thud", 1.5)
		k:cue(thud, "gust", 0.25)
		k:snow(thud, V3(0, 0, k:last()[3] - 0.25 * k.h), 0.25 * k.h, 1)
		k:look(thud, "", 0)
		k:pose(thud - 0.1, thud + 0.05, thud + 0.4, thud + 0.5, { neck = -0.08, ears = 0.6 })
		m = { hit = thud + 0.55, free = thud + 0.7 }
	else
		m = Craft.bump(k, t, way)
	end
	local h = m.hit
	local up = m.free + 0.7
	local off = up + 1.25
	local land = off + 0.55
	b:burst(h, function()
		return b:bite()
	end, 18, "food", { speed = 15 })
	k:cue(h, "spout", 0.5)
	k:cue(h + 0.15, "chomp", 1)
	local rest = CF(c.X, 0, c.Z)
	local spin = k.thing.Rotation
	-- Миска на морде: дном наружу, пасть в похлёбке.
	local function worn(): CFrame
		local head = b:frame(k:chain("nose")[1] or "Head")
		return CF(b:bite()) * head.Rotation * A(pi / 2, 0, 0) * CF(0, -0.9, 0)
	end
	local last: CFrame? = nil
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		local at = rest
		if hop and now > thud and now <= h then -- летит вверх дном на морду
			local u = (now - thud) / (h - thud)
			local to = worn()
			at = CF(rest.Position:Lerp(to.Position, u) + V3(0, 0.1 * k.h * 4 * u * (1 - u), 0)) * rest.Rotation:Lerp(to.Rotation, ease(u))
		elseif now > h and now < off then
			last = worn()
			at = if hop then last :: CFrame else rest:Lerp(last :: CFrame, ease((now - h - 0.1) / 0.3))
		elseif now >= off and now < land + 1 then
			local u = min(1, (now - off) / (land - off))
			last = last or worn()
			local from = last :: CFrame
			at = CF(from.Position:Lerp(rest.Position, u) + V3(0, 0.25 * k.h * 4 * u * (1 - u), 0)) * from.Rotation:Lerp(CFrame.identity, ease(u))
			local v = now - land
			if v > 0 then
				at = rest * CF(0, 0, -2.1) * A(0.14 * exp(-4 * v) * math.abs(cos(13 * v)), 0, 0) * CF(0, 0, 2.1)
			end
		end
		return k.thing:Inverse() * at * spin, nil
	end)
	k:look(h, "", 0)
	k:pose(m.free, up, off - 0.1, off + 0.2, { neck = 0.16, head = 0.06, pitch = 0.05, ears = 0.8, tail = 0.4 })
	-- Замер, повёл головой туда и сюда: ничего не видно.
	k:pose(up, up + 0.2, up + 0.28, up + 0.5, { look = 0.32, tilt = 0.2 })
	k:pose(up + 0.32, up + 0.52, up + 0.6, up + 0.8, { look = -0.32, tilt = -0.2 })
	k:pose(off - 0.36, off - 0.14, off - 0.12, off, { neck = -0.24, lift = -0.03 }) -- замах вниз и сбросил вверх
	k:pose(off - 0.05, off + 0.1, off + 0.2, off + 0.6, { neck = 0.24, head = 0.2, jaw = -0.5 })
	k:cue(off, "sneeze", 1)
	k:cue(land, "thud", 1.2)
	b:burst(land, V3(0, 0.4, c.Z), 14, "snow")
	k:pose(land, land + 0.1, land + 0.15, land + 0.5, { ears = -0.5, neck = 0.08, lift = -0.015 })
	k:finish(max(land + 0.35, Craft.back(k, off + 0.25)))
	local scene = Bow.done(k)
	local rate = scene.ended / k.ended -- длинную сцену основа играет живее
	scene.worn = { Body = true, a = (if hop then h - 0.15 else h) * rate, b = land * rate }
	return scene
end

-- Выросший тараск до миски не нагибается: рыкнул на неё, она подпрыгнула, и вся еда сама прилетела в пасть.
local function roarer(k: any, b: any): any
	local t = 0.4 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	k.aslant = true
	local go = Craft.walk(k, t, 0.03 * k.h)
	local r = go + 0.62 -- рык
	k:look(go - 0.2, "", 0)
	k:pose(go - 0.2, r - 0.15, r - 0.1, r + 0.06, { neck = 0.42, head = 0.14, pitch = 0.05, slide = 0.05, chest = 0.06, ears = 0.5, tail = 0.3 }) -- набрал воздуха
	k:pose(r - 0.08, r + 0.08, r + 0.75, r + 1.05, { neck = -0.16, head = 0.12, jaw = -1, slide = -0.07, ears = -0.9, tail = 0.45 })
	k:curve(r, r + 0.9, "look", function(now: number): number
		return 0.05 * sin((now - r) * 44) * hill(now, r, r + 0.1, r + 0.6, r + 0.9)
	end)
	k:cue(r, "roar", 1.5)
	b:spray(r, r + 0.6, 0.15, function()
		return b:bite()
	end, 6, "steam", { speed = 26, spread = 22, size = 0.05 * k.h })
	local hop = r + 0.14 -- докатилось до миски
	local land = hop + 0.62
	k:toy("Body", function(now: number): (CFrame, Vector3?)
		local u = now - hop
		if u <= 0 or now > land + 1.2 then
			return CFrame.identity, nil
		elseif now < land then
			local v = u / (land - hop)
			return CF(0, 4 * 3.4 * v * (1 - v), 0) * A(0.16 * sin(u * 21), 0.5 * v, 0.16 * cos(u * 17) * min(1, u * 9) * (1 - v)), nil
		end
		local v = now - land
		return A(0.13 * exp(-4 * v) * sin(17 * v), 0.5 * (1 - ease(v / 1.1)), 0.1 * exp(-4 * v) * sin(13 * v)), nil
	end)
	b:burst(hop, V3(0, SOUP, c.Z), 20, "food", { speed = 20, spread = 35 })
	b:burst(hop, V3(0, 0.4, c.Z), 12, "snow")
	k:cue(land, "thud", 1.1)
	k:snow(land, V3(0, 0, c.Z), 3, 0.8)
	local z = 0
	for i = 0, 5 do
		local a, to = hop + 0.03 * i, hop + 0.72 + i * 0.17
		z = to
		local start = V3(0.7 * sin(i * 2.4), SOUP + 0.5, c.Z + 0.7 * cos(i * 2.4))
		local fish = i % 3 == 1
		b:put(if fish then "fish" else "ball", (if fish then 0.15 else 0.12) * k.h, if fish then FISH else MEAT, function(now: number): (any, any)
			if now < a or now > to + 0.03 then
				return nil, nil
			end
			return CF(b:fly(start, function()
				return b:bite()
			end, a, to, 0.3 * k.h + 0.5 * (i % 3), now)) * A((now - a) * 9, now * 3, 0), nil
		end)
		k:cue(to, "chomp", 0.8)
	end
	k:pose(r + 0.7, hop + 0.85, z - 0.05, z + 0.12, { neck = 0.4, head = 0.26, jaw = -0.8, ears = 0.4 })
	for i = 0, 5 do
		local to = hop + 0.72 + i * 0.17
		k:pose(to - 0.1, to - 0.02, to, to + 0.08, { jaw = 0.4, neck = -0.05 })
	end
	k:pose(z + 0.1, z + 0.3, z + 0.35, z + 0.6, { neck = -0.2, shut = 1 }) -- проглотил
	k:pose(z + 0.5, z + 0.65, z + 0.8, z + 1.05, { neck = 0.3, head = 0.14, jaw = -0.6 }) -- отрыжка
	k:cue(z + 0.62, "gust", 0.7)
	b:burst(z + 0.65, function()
		return b:bite()
	end, 8, "steam", { size = 0.07 * k.h, speed = 14 })
	k:finish(max(z + 0.9, Craft.back(k, z + 0.35)))
	return Bow.done(k)
end

-- Любимец: волк. Поймал мясо, учуял что-то на дне, роет носом, и оттуда вылетает кость с него длиной.
local function wolf(k: any, b: any): any
	local t = Craft.notice(k)
	local c = k:at(0, 0, 0)
	local m = Craft.bump(k, t, { y = RIM, flat = true, ways = { "paw" }, hold = 0.12 })
	local h = m.hit
	local z = h + 1.05
	morsel(k, b, h + 0.03, z, 3 + 0.35 * k.h, "ball", 1.5, MEAT)
	k:look(h + 0.1, "", 0)
	k:rear(h + 0.5, z - 0.05, z + 0.5, 0.5)
	k:pose(z - 0.35, z - 0.05, z + 0.02, z + 0.3, { neck = 0.16, head = 0.2 })
	k:cue(z + 0.5, "thud", 0.5)
	local n = Craft.bump(k, z + 0.75, { y = SOUP, depth = 0.9, ways = { "nose" }, hold = 0.75, soft = 0.6 })
	b:spray(n.hit, n.free, 0.14, V3(0, SOUP, c.Z + 1.6), 5, "food")
	k:move("yard_wag", n.hit - 0.1, 1.1, 1)
	for i = 0, 2 do
		local a = n.hit + i * 0.25
		k:cue(a, "dig", 0.6)
		k:pose(a, a + 0.09, a + 0.1, a + 0.24, { pitch = -0.03, tail = 0.15 })
	end
	rock(k, { { h, 0.24 }, { n.hit, 0.1 }, { n.free - 0.05, 0.3 } })
	local a = n.free
	local y = a + 1.05
	local hold = y + 1.5
	b:burst(a, V3(0, SOUP, c.Z), 20, "food", { speed = 18 })
	b:put("bone", 3.4, BONE, function(now: number): (any, any)
		if now < a or now > hold + 0.6 then
			return nil, nil
		elseif now < y then
			return CF(b:fly(V3(0, SOUP, c.Z), function()
				return b:bite()
			end, a, y, 4 + 0.35 * k.h, now)) * A(0, 0, (now - a) / (y - a) * 2 * pi), nil
		end
		return CF(b:bite()) * b:frame("Head").Rotation, 1 - ease((now - hold) / 0.5) * 0.98
	end)
	k:rear(a + 0.5, y - 0.05, y + 0.5, 0.6)
	k:pose(y - 0.3, y - 0.08, hold, hold + 0.5, { jaw = -0.35 })
	k:pose(a + 0.7, y, y + 0.05, y + 0.35, { neck = 0.14, head = 0.16 })
	k:cue(y, "chomp", 1.2)
	k:cue(y + 0.5, "thud", 0.7)
	k:move("yard_wag", y + 0.5, 1.6, 1.2)
	k:look(y + 0.5, "owner", 0.9)
	k:pose(y + 0.5, y + 0.75, hold, hold + 0.4, { neck = 0.14, ears = 0.5, chest = 0.05 }) -- гордо показывает
	k:finish(hold)
	return Bow.done(k)
end

return {
	bowl = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.big and k:has("trunk") then
			return trunk(k, b)
		elseif k.big and k.kind == "tent" then
			return SCENE.hand(k, b)
		elseif k.big and k.s == "void_tarasque" then
			return roarer(k, b)
		elseif k.big and k.s ~= "yeti_king" and not k:has("armL") then
			return giant(k, b)
		elseif k.fan and k.s == "storm_wolf" then
			return wolf(k, b)
		elseif k.s == "yeti_king" then
			return yeti(k, b)
		end
		return (SCENE[k.kind] or SCENE.heavy)(k, b)
	end),
}
