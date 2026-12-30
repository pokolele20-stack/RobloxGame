--!nonstrict
-- Снежный щенок: гавкает, прыгает, теряет нос, подтаивает, рассыпается и собирается снова. Кто с ним как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Doll = require(script.Parent.Doll)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp, abs = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp, math.abs
local ease, hill = Kit.ease, Kit.hill
local NOSE = V3(-0.187, 3.02, -1.157) -- где держится нос, оси вещи
local FACE = V3(-0.1, 2.95, -1.5)
local CROWN = V3(0, 4.1, 0)

local function alive(k: any, b: any, o: any): ((number, Vector3) -> Vector3, (number) -> CFrame)
	o.voice = "leaves"
	return Doll.new(k, b, o)
end
-- Гав! Подскочил, голос тонкий.
local function bark(k: any, b: any, t: number, where: any, power: number?)
	k:cue(t, "yip", 1.1 * (power or 1))
	b:burst(t, function(now: number)
		return where(now, FACE)
	end, 5, "steam", { speed = 7, size = 0.7 })
end
-- Нос отдельно от щенка: at(t) отдаёт место в сцене или nil, если нос на морде.
local function loose(k: any, frame: (number) -> CFrame, at: (number) -> CFrame?)
	k:toy("Nose", function(t: number): (CFrame, Vector3?)
		local w = at(t)
		if not w then
			return CFrame.identity, nil
		end
		return CF(-NOSE) * frame(t):Inverse() * k.thing:ToObjectSpace(w), nil
	end)
end
local function hearts(b: any, t: number, where: any)
	b:burst(t, where, 6, "heart", { size = 1.1 })
end
-- Сколько от носа зверя до щенка, чтобы не толкать.
local function stop(k: any, t: number, gap: number, neck: number?): number
	return if k.air then t else Craft.walk(k, t, Craft.room(k, 0, neck or 0.05, gap))
end

---------------------------------------------------------------------------
-- Кто с ним как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: тык носом, а он обернулся и гав! Отпрянул, припал на передние: играем. Гав, и он гав. Прыгают друг перед другом.
function SCENE.paw(k, b)
	local t = 0.6 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 2, top = 3.8, ways = { "nose", "brow" }, hold = 0.1, depth = 0.05, soft = 0.4 })
	local turn = m.hit + 0.3
	local one = turn + 0.5
	local bow = one + 0.6
	local two, three = bow + 0.5, bow + 1.1
	local four = three + 0.55
	Craft.aside(k, m.free + 0.05, 0.7, 0.05)
	local where = alive(k, b, { from = m.hit, turn = turn, hits = { { m.hit, 0.5 } }, hops = { { one, 0.8 }, { three, 0.9 }, { four, 1.3, 1 }, { four + 0.5, 0.8 } } })
	k:cue(m.hit, "peck", 0.5)
	b:burst(m.hit, m.p, 6, "snow")
	k:look(m.hit, "", 0)
	bark(k, b, one, where)
	Ways.start(k, one + 0.04, 1.1)
	k:pose(bow - 0.12, bow + 0.12, four + 0.4, four + 0.75, { pitch = -0.24, hinge = -1, lift = -0.04, neck = 0.2, tail = 0.6, ears = 0.5 })
	k:move("yard_wag", bow, four - bow + 0.5, 1.1)
	for _, q in { two, four } do -- отвечает
		k:pose(q - 0.12, q, q + 0.05, q + 0.2, { jaw = -0.5, neck = 0.1, slide = -0.03 })
		k:cue(q, "yip", 1.2)
	end
	bark(k, b, three, where)
	bark(k, b, four + 0.5, where)
	hearts(b, four + 0.6, function(now: number)
		return where(now, V3(0, 5, 0))
	end)
	k:look(four + 0.7, "owner", 0.7)
	return Ways.shed(k, b, four + 0.75)
end

-- Прыгуны: ткнул в нос, а нос отвалился! Ой. Подобрал, прилепил обратно. Щенок чихнул и лизнул... то есть гавкнул.
function SCENE.hop(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local toward = -(c * V3(1, 0, 1)).Unit
	local face = V3(0, 3, c.Z + 1.5)
	local turn = t
	local plan = Craft.best(k, { "nose" }, face, 0.3)
	local h = Craft.come(k, max(t, turn + 0.35), plan, 0.4)
	Craft.lay(k, "nose", plan, h - 0.34, h, h + 0.05, h + 0.3, face, 0.9)
	k:cue(h, "peck", 0.9)
	local fall = h + 0.42
	Craft.aside(k, h + 0.3, 0.8 + 0.06 * k.h, -0.1)
	local W = Craft.here(k)
	local tip = W * k:tip("nose")
	local ground = V3(0.2 * k.dir, 0.3, tip.Z - 0.02 * k.h)
	local pick = max(fall + 0.8, k:last()[1] + 0.4)
	local back = pick + 0.85
	local plan2 = Craft.best(k, { "nose" }, face, 0.3)
	if k.air then
		k:wait(pick + 0.25)
	end
	local put = Craft.come(k, pick + 0.25, plan2, 0.4)
	back = max(back, put)
	local sneeze = back + 0.6
	local where, frame = alive(k, b, { from = t, turn = turn, hits = { { h, 0.35 }, { back, 0.5 } }, hops = { { sneeze + 0.02, 0.9 }, { sneeze + 0.55, 1.3 } }, squash = function(now: number): number
		return -0.12 * hill(now, sneeze - 0.35, sneeze - 0.05, sneeze - 0.02, sneeze + 0.05) + 0.03 * sin(now * 30) * hill(now, fall, fall + 0.1, pick, pick + 0.1)
	end })
	loose(k, frame, function(now: number): CFrame?
		if now < h or now > back then
			return nil
		elseif now < fall then
			return CF(b:fly(function()
				return where(h, NOSE)
			end, ground, h, fall, 0.9, now)) * A(now * 11, 0, 0)
		elseif now > pick - 0.36 and now < pick then
			return CF(b:fly(ground, function()
				return b:bite()
			end, pick - 0.36, pick, 0.5, now)) * A(now * 14, 0, 0)
		elseif now < pick then
			local u = now - fall
			return CF(ground + V3(0, 0.5 * abs(sin(u * 12)) * exp(-5 * u), 0)) * A(h * 11, 0.3 * sin(u * 14) * exp(-3 * u), 0)
		end
		return CFrame.lookAt(b:bite(), b:bite() + toward)
	end)
	k:look(t, "", 0)
	k:pose(h + 0.12, h + 0.25, fall + 0.3, fall + 0.45, { ears = -0.9, neck = 0.1, arms = 0.9 }) -- ой!
	k:cue(fall, "peck", 0.5)
	k:cue(h + 0.15, "yip", 0.6)
	k:pose(fall + 0.2, fall + 0.35, pick - 0.35, pick - 0.2, { tilt = 0.25 * k.dir, ears = 0.4, neck = -0.08 })
	local stomp = pick - 0.36 -- топнул, нос подскочил прямо в рот
	k:pose(stomp - 0.2, stomp - 0.08, stomp - 0.05, stomp, { lift = 0.05, neck = 0.06 })
	k:pose(stomp - 0.02, stomp + 0.05, stomp + 0.1, stomp + 0.25, { lift = -0.08, neck = -0.04 })
	k:cue(stomp, "thud", 0.9)
	b:burst(stomp, ground, 7, "snow")
	k:pose(pick - 0.16, pick - 0.04, pick, pick + 0.15, { jaw = -0.45, head = 0.05 })
	k:cue(pick, "chomp", 0.5)
	Craft.lay(k, "nose", plan2, put - 0.34, back, back + 0.06, back + 0.3, face, 0.9)
	k:cue(back, "peck", 0.8)
	Craft.aside(k, back + 0.2, 0.7, 0.1)
	k:cue(sneeze, "sneeze", 0.8)
	b:burst(sneeze, function(now: number)
		return where(now, FACE)
	end, 14, "snow", { speed = 13, spread = 60 })
	bark(k, b, sneeze + 0.55, where)
	hearts(b, sneeze + 0.75, function(now: number)
		return where(now, V3(0, 5, 0))
	end)
	k:look(sneeze + 0.5, "owner", 0.7)
	Ways.joy(k, sneeze + 0.4, sneeze + 1.1)
	return Ways.shed(k, b, sneeze + 0.75)
end

-- Копытные подышали теплом, а щенок потёк! Ой-ой. Дунули холодом: хрусть, и он опять стоит, гав.
function SCENE.hoof(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = stop(k, t, 0.5, -0.05)
	local warm = go + 0.65
	local melt = warm + 0.35
	local oh = melt + 0.95
	local cold = oh + 0.95
	local where = alive(k, b, { from = t, turn = t + 0.05, squash = function(now: number): number
		if now < cold + 0.12 then
			return 0.42 * ease((now - melt) / 0.85) + 0.02 * sin(now * 12) * hill(now, melt, melt + 0.3, cold, cold + 0.1)
		end
		return 0.42 * exp(-9 * (now - cold - 0.12)) * cos((now - cold - 0.12) * 26)
	end, hops = { { cold + 0.6, 1.1 }, { cold + 1.02, 0.7 } } })
	k:look(t, "thing", 0.4)
	k:look(warm - 0.3, "", 0)
	k:pose(warm - 0.5, warm - 0.1, melt + 0.35, melt + 0.6, { neck = -0.12, head = 0.04, jaw = -0.25, slide = -0.03, shut = 0.6, ears = 0.4 })
	b:spray(warm, melt + 0.35, 0.08, function()
		return CFrame.lookAt(b:bite(), where(warm, FACE)) * A(-pi / 2, 0, 0)
	end, 3, "steam", { speed = 9, spread = 22, gravity = 0 })
	k:cue(warm, "gust", 0.4)
	b:spray(melt + 0.2, cold, 0.13, function(now: number)
		return where(now, V3(0, 2.6, 0))
	end, 3, "water", { speed = 5, spread = 110 })
	k:cue(oh, "yip", 0.7)
	k:pose(oh, oh + 0.12, oh + 0.3, oh + 0.5, { ears = 1, neck = 0.14, look = 0.25 * k.dir }) -- ой-ой
	Ways.blow(k, b, cold, function(now: number): Vector3
		return where(now, FACE)
	end)
	b:spray(cold, cold + 0.4, 0.06, function()
		return CFrame.lookAt(b:bite(), where(cold, FACE)) * A(-pi / 2, 0, 0)
	end, 4, "snow", { speed = 20, spread = 14, gravity = 0 })
	k:cue(cold + 0.14, "peck", 1.1)
	b:burst(cold + 0.14, k:at(0, 2, 0), 14, "spark", { color = Color3.fromHex("E6F8FF"), color2 = Color3.fromHex("A8DDF5") })
	bark(k, b, cold + 0.6, where)
	bark(k, b, cold + 1.02, where)
	k:look(cold + 0.8, "owner", 0.7)
	Ways.joy(k, cold + 0.85, cold + 1.5)
	return Ways.shed(k, b, cold + 0.9)
end

-- Тяжёлые принюхались... апчхи! От щенка остался сугробик. Виновато подгребает снег: раз, два, и он выскочил оттуда целый, гав!
function SCENE.heavy(k, b)
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = stop(k, t, 0.6, 0)
	local out = go + 0.8
	local sorry = out + 0.35
	local many = if (k.hurry or 0) > 0.6 then 1 else 2
	local scoop = {}
	for i = 1, many do
		scoop[i] = sorry + 0.45 + 0.62 * i
	end
	local pop = scoop[many] + 0.5
	local where = alive(k, b, { from = t, turn = t + 0.05, grow = function(now: number): number
		if now < out + 0.05 then
			return 1
		elseif now < pop then
			return max(0.05, 1 - (now - out - 0.05) / 0.12)
		end
		local u = now - pop
		return min(1, u / 0.1) + 0.25 * exp(-6 * u) * sin(u * 22)
	end, hops = { { pop, 2 }, { pop + 0.62, 0.8 }, { pop + 0.98, 0.8 } } })
	k:look(t, "thing", 0.4)
	k:look(go, "", 0)
	k:pose(go + 0.05, go + 0.2, go + 0.3, go + 0.42, { neck = -0.06, slide = -0.02 })
	k:cue(go + 0.2, "sneeze", 0.2)
	k:pose(out - 0.4, out - 0.08, out - 0.05, out + 0.03, { neck = 0.24, head = 0.12, jaw = if k.s == "yeti_king" then -0.3 else -0.5, shut = 0.8 })
	k:pose(out - 0.02, out + 0.08, out + 0.16, out + 0.45, { neck = -0.14, slide = -0.03, shut = 1, ears = -0.9 })
	k:cue(out, "sneeze", 1.3)
	b:burst(out + 0.05, c + V3(0, 2.4, 0), 34, "snow", { speed = 18, spread = 100, size = 1.8 })
	for i, q in { { 0, 0, 2.3 }, { -1, 0.5, 1.6 }, { 0.95, 0.4, 1.7 }, { 0.1, -0.8, 1.5 } } do -- сугробик растёт от каждого толчка
		b:put("ball", q[3], if i % 2 == 0 then "F4F9FF" else "FFFFFF", function(now: number): (any, any)
			if now < out + 0.08 or now > pop + 0.05 then
				return nil, nil
			end
			local s = 1
			for _, z in scoop do
				s += 0.3 * ease((now - z) / 0.12)
			end
			local shake = if now > pop - 0.3 then 0.08 * sin(now * 50) else 0
			return c + V3(q[1] * s + shake, 0.22 * q[3] * s, q[2] * s), min(1, (now - out - 0.08) / 0.1) * s
		end)
	end
	for i, q in { { "6B4427", V3(0.6, 0.45, 0.4), V3(-0.75, 1.5, 0.35) }, { "6B4427", V3(0.6, 0.45, 0.4), V3(0.7, 1.65, 0.2) }, { "D8343F", V3(2.2, 0.35, 0.9), V3(0.05, 0.75, 1.1) } } do -- торчат уши и шарф
		b:put(if i == 3 then "box" else "ball", q[2], q[1], function(now: number): (any, any)
			if now < out + 0.12 or now > pop + 0.03 then
				return nil, nil
			end
			local s = 0
			for _, z in scoop do
				s += 0.3 * ease((now - z) / 0.12)
			end
			local shake = if now > pop - 0.3 then 0.1 * sin(now * 50 + i) else 0
			return CF(c + q[3] * (1 + 0.8 * s) + V3(shake, 0, 0)) * A(0, 0, 0.25 * (i - 2) + 2 * shake), min(1, (now - out - 0.12) / 0.1)
		end)
	end
	b:burst(pop, c + V3(0, 1, 0), 26, "snow", { speed = 16, spread = 110, size = 1.6 })
	k:pose(sorry, sorry + 0.15, sorry + 0.45, sorry + 0.6, { ears = -1, neck = -0.04, look = 0.3 * k.dir, tail = -0.4 }) -- это не я
	k:cue(sorry + 0.1, "yip", 0.5)
	for i, q in scoop do
		local s = if i % 2 == 0 then -1 else 1
		if k.s == "yeti_king" or not k:has("trunk") then
			k:pose(q - 0.3, q - 0.05, q + 0.02, q + 0.26, { neck = -0.16, slide = -0.05, look = 0.14 * s })
		else
			k:touch("trunk", q - 0.36, q, q + 0.05, q + 0.3, V3(1.4 * s, 0.7, c.Z + 2), 1.2)
		end
		k:cue(q, "dig", 0.7)
		b:burst(q, V3(1.2 * s, 0.4, c.Z + 1.9), 10, "snow")
	end
	k:pose(pop, pop + 0.12, pop + 0.3, pop + 0.6, { ears = 1, neck = 0.14, tail = 0.4 })
	bark(k, b, pop + 0.12, where, 1.1)
	bark(k, b, pop + 0.62, where)
	k:look(pop + 0.7, "owner", 0.7)
	Ways.joy(k, pop + 0.8, pop + 1.5)
	return Ways.shed(k, b, pop + 0.8)
end

-- Низкие лижут: каждый лизь подбрасывает щенка. На третий он сделал сальто, а язык у лизуна замёрз.
function SCENE.low(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = stop(k, t, 0.5 + 0.05 * k.h, 0.05)
	local lick = { go + 0.5, go + 1.1, go + 1.75 }
	local cold = lick[3] + 0.75
	local where = alive(k, b, { from = t, turn = t + 0.05, hops = { { lick[1] + 0.05, 0.8 }, { lick[2] + 0.05, 1.3 }, { lick[3] + 0.05, 3, 1 }, { cold + 0.75, 0.8 } } })
	k:look(t, "", 0)
	for i, q in lick do
		b:rod(0.07 * k.h, "FF7D9C", function(now: number): (Vector3?, Vector3?)
			local u = hill(now, q - 0.12, q, q + 0.08, q + 0.2)
			if u < 0.05 then
				return nil, nil
			end
			local from = b:bite()
			local rise = clamp((now - q + 0.05) / 0.18, 0, 1)
			return from, from:Lerp(k:at(0, 0, 0) + V3(0, 1.2 + 2.6 * rise, 1.4), u)
		end)
		k:pose(q - 0.2, q - 0.03, q + 0.06, q + 0.26, { jaw = -0.35, neck = -0.05 })
		k:pose(q, q + 0.1, q + 0.14, q + 0.34, { neck = 0.1 + 0.02 * i, head = 0.06 })
		k:cue(q, "peck", 0.5)
		k:cue(q + 0.03, "gust", 0.25)
		b:burst(q + 0.05, k:at(0, 3, 0), 6, "snow")
	end
	bark(k, b, lick[3] + 0.4, where, 0.8)
	b:rod(0.06 * k.h, "9FC4FF", function(now: number): (Vector3?, Vector3?) -- язык торчит, синий
		local u = hill(now, cold - 0.1, cold + 0.05, cold + 0.65, cold + 0.75)
		if u < 0.05 then
			return nil, nil
		end
		local from = b:bite()
		return from, from + V3(0.01 * k.h * sin(now * 50), -0.05 * k.h, -0.09 * k.h) * u
	end)
	k:pose(cold - 0.1, cold + 0.05, cold + 0.65, cold + 0.8, { jaw = -0.3, shut = 0.5, ears = -0.8, lift = -0.02 })
	k:curve(cold, cold + 0.8, "tilt", function(now: number): number
		return 0.05 * sin(now * 47) * hill(now, cold, cold + 0.1, cold + 0.6, cold + 0.8)
	end)
	k:cue(cold, "yip", 0.6)
	bark(k, b, cold + 0.75, where)
	k:look(cold + 0.7, "owner", 0.7)
	return Ways.shed(k, b, cold + 0.85)
end

-- Рукастые гладят по голове: щенок жмурится и трясёт лапой. Перестали, а он боднул руку: ещё!
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.heavy(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local crown = V3(0.2, 4.4, c.Z + 0.5)
	local plan = Craft.best(k, { "armL" }, crown, 0.6)
	local h = Craft.come(k, t, plan, 0.42)
	local pats = { h, h + 0.32, h + 0.64 }
	local stop_ = pats[3] + 0.3
	local more = stop_ + 0.55
	local again = more + 0.65
	local list = { h, h + 0.32, h + 0.64, again, again + 0.28, again + 0.56 }
	local last = again + 0.8
	if k.air then
		k:glide(last, 0, plan.y, plan.z)
	else
		k:wait(last)
	end
	local where = alive(k, b, { from = t, turn = t + 0.05, hops = { { more, 1 }, { last + 0.35, 1.1 } }, squash = function(now: number): number
		local s = 0
		for _, q in list do
			s += 0.2 * hill(now, q - 0.04, q + 0.05, q + 0.09, q + 0.26)
		end
		return s + 0.03 * sin(now * 44) * (hill(now, h + 0.3, h + 0.5, stop_, stop_ + 0.15) + hill(now, again + 0.2, again + 0.35, last, last + 0.2))
	end })
	local function hand(now: number): Vector3
		return where(now, CROWN) + V3(0.1, 0.25, 0.45)
	end
	for _, q in { { pats[1] - 0.36, pats[1], pats[3] + 0.1, pats[3] + 0.35 }, { more - 0.1, more + 0.18, last - 0.1, last + 0.25 } } do
		Craft.lay(k, "armL", plan, q[1], q[2], q[3], q[4], function(now: number): Vector3
			local up = 0
			for i, z in list do
				if i ~= 1 and i ~= 4 then
					up += hill(now, z - 0.2, z - 0.11, z - 0.09, z)
				end
			end
			return hand(now) + V3(0, 0.9 * up, 0)
		end, 1.3)
	end
	for i, q in list do
		k:cue(q, "peck", 0.35)
		b:burst(q, hand, 4, "snow", { speed = 6 })
		k:pose(q - 0.1, q, q + 0.05, q + 0.2, { tilt = 0.08 * (if i % 2 == 0 then 1 else -1), neck = -0.03 })
	end
	k:look(t, "", 0)
	k:look(stop_, "owner", 0.7)
	k:look(more - 0.02, "", 0)
	bark(k, b, more + 0.05, where, 0.8)
	k:pose(more + 0.05, more + 0.15, more + 0.3, more + 0.5, { ears = 0.9, neck = 0.08 })
	hearts(b, again + 0.4, function(now: number)
		return where(now, V3(0, 5.2, 0))
	end)
	bark(k, b, last + 0.35, where)
	Craft.aside(k, last, 0.5, 0.1)
	k:look(last + 0.4, "owner", 0.6)
	Ways.joy(k, last + 0.5, last + 1.2)
	return Ways.shed(k, b, last + 0.55)
end

-- Птицы стащили нос и задрали клюв: не достанешь! Щенок гавкает и прыгает всё выше... Хвать! Нос на месте.
function SCENE.bird(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local toward = -(c * V3(1, 0, 1)).Unit
	local face = V3(0, 3.05, c.Z + 1.65)
	local plan = Craft.best(k, { "nose" }, face, 0.3)
	local h = Craft.come(k, max(t, 0.35), plan, 0.4)
	Craft.lay(k, "nose", plan, h - 0.34, h, h + 0.08, h + 0.35, face, 0.9)
	k:cue(h, "peck", 1)
	if not k.air then
		k:wait(h + 0.15)
	end
	Craft.aside(k, h + 0.15, 0.6, 0.15)
	local high = clamp(k:tip("nose").Y - 2.2, 2, 7)
	local list = { h + 0.75, h + 1.35, h + 2 }
	local long = math.sqrt(8 * high / 60)
	local get = list[3] + long * 0.5
	local where, frame = alive(k, b, { from = t, turn = t + 0.02, hits = { { h, 0.4 } }, hops = { { list[1], 0.22 * high }, { list[2], 0.5 * high }, { list[3], high }, { list[3] + long + 0.3, 0.8 } }, slide = function(now: number): (Vector3, number)
		return toward * (0.9 * hill(now, list[1], list[1] + 0.3, get, get + 0.4)), 0
	end })
	loose(k, frame, function(now: number): CFrame?
		if now < h or now > get + 0.14 then
			return nil
		end
		local p = b:bite()
		if now > get then
			p = p:Lerp(where(now, NOSE), (now - get) / 0.14)
		end
		return CFrame.lookAt(p, p + toward)
	end)
	k:look(t, "", 0)
	k:pose(h + 0.2, h + 0.4, get - 0.15, get, { neck = 0.14, head = 0.12, spread = 0.3, tail = 0.3, ears = 0.3 })
	k:curve(h + 0.5, get, "look", function(now: number): number -- дразнится
		return 0.16 * sin((now - h) * 7) * hill(now, h + 0.5, h + 0.7, get - 0.3, get)
	end)
	for i, q in list do
		bark(k, b, q, where, 0.7 + 0.15 * i)
	end
	k:cue(get, "chomp", 0.9)
	k:cue(get, "gust", 0.3)
	b:burst(get, function()
		return b:bite()
	end, 10, "snow")
	Ways.start(k, get + 0.02, 1.2)
	k:pose(get, get + 0.12, get + 0.4, get + 0.75, { spread = 0.9, beat = 0.6 })
	bark(k, b, list[3] + long + 0.3, where)
	k:look(get + 0.7, "owner", 0.7)
	Ways.joy(k, get + 0.8, get + 1.5)
	return Ways.shed(k, b, get + 0.95)
end

-- Парящие: щенок прыг, прыг... и на спину! Круг верхом над двором, уши по ветру. Спрыгнул и гавкает: ещё!
function SCENE.fly(k, b)
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local on = t + 1.25
	local laps = 1
	local z = on + 1.75 + 0.03 * k.h
	local slow = 0.8 + 0.012 * k.h
	local off = z + 0.1
	local home = off + 0.62
	local r0, wide = c.Magnitude, 3.2 + 0.34 * k.h
	local s = k.dir
	k:wait(t)
	k:glide(on - 0.15, 0, 0.01, 0.02)
	k:glide(off + slow, 0, 0.01, 0)
	local function part(now: number): number
		local v = clamp((now - on) / (z - on), 0, 1)
		return (if v < 0.25 then 2 * v * v elseif v < 0.75 then v - 0.125 else 0.75 - 2 * (1 - v) ^ 2) / 0.75
	end
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > on and now < z + slow then
			local u = clamp((now - on) / (z - on), 0, 1)
			local a = 2 * pi * laps * part(now) * s
			local r = r0 + (min(wide, r0) - r0) * hill(u, 0, 0.25, 0.7, 1)
			local v = hill(now, on, on + 0.6, z - 0.6, z)
			local y = (0.2 * k.h + 1) * ease((now - on) / 0.5) * (1 - ease((now - z + 0.1) / slow))
			p.at = CF(c.X + sin(a) * r, p.at.Position.Y + y + 0.25 * sin((now - on) * 7) * v, c.Z + cos(a) * r) * A(0, a + 0.5 * pi * s * v, 0) * A(0, 0, 0.2 * s * v)
		end
	end
	local jump = on - 0.6
	local size = clamp(0.085 * k.h, 0.55, 1)
	local function saddle(now: number): CFrame
		local at = k.path(now).at
		return CF(b:tip("back") - V3(0, 0.02 * k.h, 0)) * at.Rotation
	end
	local where = alive(k, b, { from = t, turn = t + 0.02, hops = { { t + 0.2, 0.9 }, { home + 0.15, 1.1 }, { home + 0.6, 0.9 } }, grow = function(now: number): number
		return 1 + (size - 1) * hill(now, jump, on, off, home)
	end, squash = function(now: number): number
		return 0.25 * (if now > on then exp(-7 * (now - on)) * cos((now - on) * 19) else 0) + 0.25 * (if now > home then exp(-7 * (now - home)) * cos((now - home) * 19) else 0) + 0.05 * sin(now * 14) * hill(now, on + 0.4, on + 0.7, off - 0.2, off)
	end, hold = function(now: number, at: CFrame): CFrame?
		if now < jump or now > home then
			return nil
		elseif now < on then
			local u = (now - jump) / (on - jump)
			return CF(b:fly(c, function()
				return saddle(now).Position
			end, jump, on, 0.12 * k.h, now)) * at.Rotation:Lerp(saddle(now).Rotation, ease(u))
		elseif now < off then
			return saddle(now)
		end
		local u = (now - off) / (home - off)
		return CF(b:fly(function()
			return saddle(off).Position
		end, c, off, home, 0.12 * k.h, now)) * saddle(off).Rotation:Lerp(at.Rotation, ease(u)) * A(-0.5 * sin(pi * u), 2 * pi * u, 0)
	end })
	k:look(t, "", 0)
	k:pose(jump - 0.3, jump, on, on + 0.1, { lift = -0.06, neck = -0.1, ears = 0.5 }) -- подставил спину
	k:pose(on - 0.02, on + 0.08, on + 0.15, on + 0.4, { lift = -0.05, ears = 0.8 })
	k:cue(jump, "gust", 0.4)
	k:cue(on, "thud", 0.5)
	k:cue(on + 0.5, "gust", 0.6)
	bark(k, b, t + 0.25, where, 0.8)
	bark(k, b, on + 0.6, where)
	bark(k, b, on + 1.2, where)
	bark(k, b, home + 0.15, where)
	bark(k, b, home + 0.6, where)
	hearts(b, home + 0.4, function(now: number)
		return where(now, V3(0, 5, 0))
	end)
	k:look(home + 0.2, "owner", 0.7)
	Ways.joy(k, home + 0.3, home + 1)
	return Ways.shed(k, b, max(home + 0.5, off + slow))
end

-- Щупальца перекидывают щенка с одного на другое: оп, оп, оп! Высокая свечка, и поставили. Щенок шатается: гав... гав...
function SCENE.tent(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.find(k, { y = 1.4, top = 2.6, ways = { "tentAL", "nose" }, depth = 0.05, soft = 0.4 })
	local h = Craft.come(k, t, plan, 0.45)
	local beat = 0.62
	local many = if (k.hurry or 0) > 0.6 then 3 else 4
	local up = h + 0.35
	local last = up + beat * many
	local down = last + 0.95
	k:glide(down, 0, plan.y, plan.z)
	local hold = {}
	for s = -1, 1, 2 do
		hold[s] = V3(2.8 * s, 4 + 0.05 * k.h, c.Z + 1)
	end
	local function palm(s: number, now: number): Vector3
		return hold[s] - V3(0, 0.5 * abs(sin((now - up) / beat * pi)), 0)
	end
	local where = alive(k, b, { from = t, turn = t + 0.05, hops = { { down + 0.75, 0.7 }, { down + 1.1, 0.7 } }, squash = function(now: number): number
		return if now > down then 0.3 * exp(-7 * (now - down)) * cos((now - down) * 19) else 0
	end, lean = function(now: number): (Vector3, number)
		return V3(cos(now * 7), 0, sin(now * 7)), 0.2 * hill(now, down + 0.05, down + 0.25, down + 0.45, down + 0.75)
	end, hold = function(now: number, at: CFrame): CFrame?
		if now < h or now > down then
			return nil
		elseif now < up then
			return CF(c:Lerp(hold[-1], ease((now - h) / (up - h)))) * at.Rotation
		elseif now < last then
			local n = math.floor((now - up) / beat)
			local s = if n % 2 == 0 then -1 else 1
			local a = up + n * beat
			return CF(b:fly(hold[s], hold[-s], a, a + beat, 1.6 + 0.4 * n, now)) * A(0, 0, -s * 0.5 * sin(pi * (now - a) / beat)) * at.Rotation * A(0, s * 2 * pi * (now - a) / beat, 0)
		end
		return CF(b:fly(hold[if many % 2 == 0 then -1 else 1], c, last, down, 5, now)) * at.Rotation * A(0, 4 * pi * (now - last) / (down - last), 0)
	end })
	for _, s in { -1, 1 } do
		k:touch(if s < 0 then "tentAL" else "tentAR", if s < 0 then h - 0.45 else up, if s < 0 then h else up + 0.4, last, last + 0.45, function(now: number): Vector3
			if now < up and s < 0 then
				return c:Lerp(hold[-1], ease((now - h) / (up - h))) + V3(-0.6, 0.6, 0.9)
			end
			return palm(s, now) + V3(0, 0.1, 0.3)
		end, 1.5)
	end
	for i = 0, many do
		k:cue(up + beat * i, "toss", 0.5)
	end
	k:look(h, "", 0)
	k:curve(up, last, "tilt", function(now: number): number
		return 0.12 * sin((now - up) / beat * pi) * hill(now, up, up + 0.2, last - 0.1, last)
	end)
	k:pose(last - 0.1, last + 0.15, down - 0.2, down, { neck = 0.16, head = 0.12, ears = 0.6 })
	k:cue(last, "gust", 0.4)
	k:cue(down, "thud", 0.6)
	b:burst(down, c + V3(0, 0.3, 0), 14, "snow", { spread = 130 })
	bark(k, b, down + 0.75, where, 0.7)
	bark(k, b, down + 1.1, where)
	Craft.aside(k, down, 0.8, 0)
	k:look(down + 0.7, "owner", 0.7)
	Ways.joy(k, down + 0.6, down + 1.2)
	return Ways.shed(k, b, down + 0.75)
end

-- Волк учит щенка выть. Волк: ауу! Щенок: гав. Нет, смотри: аууу! Щенок задрал нос: и-и-и! Воют вдвоём.
local function lesson(k: any, b: any): any
	local t = Craft.notice(k)
	local go = Craft.walk(k, t, Craft.room(k, 0, 0.3, 0.9))
	local one = go + 0.55
	local woof = one + 1.35
	local no = woof + 0.35
	local two = no + 1
	local try_ = two + 1.25
	local both = try_ + 0.95
	local fin = both + 1.45
	local c = k:at(0, 0, 0)
	local away = (c * V3(1, 0, 1)).Unit
	local where = alive(k, b, { from = go, turn = go + 0.05, hops = { { woof, 0.9 }, { fin + 0.25, 1.4, 1 } }, lean = function(now: number): (Vector3, number)
		return away, 0.3 * hill(now, try_ - 0.1, try_ + 0.1, try_ + 0.45, try_ + 0.6) + 0.4 * hill(now, both, both + 0.2, fin - 0.2, fin)
	end, squash = function(now: number): number
		return -0.14 * hill(now, try_, try_ + 0.1, try_ + 0.4, try_ + 0.55) - (0.2 + 0.02 * sin(now * 40)) * hill(now, both, both + 0.2, fin - 0.2, fin)
	end })
	local function howl(a: number, z: number, power: number)
		k:look(a - 0.3, "", 0)
		k:look(z, "thing", 0.6)
		k:pose(a - 0.35, a - 0.1, a - 0.05, a + 0.1, { neck = -0.1, lift = -0.02 })
		k:pose(a, a + 0.25, z - 0.2, z + 0.1, { neck = 0.36, head = 0.42, jaw = -0.4, chest = 0.08, ears = -0.7, shut = 1, tail = 0.2 })
		k:cue(a + 0.1, "howl", power)
		b:spray(a + 0.2, z - 0.2, 0.2, function()
			return b:bite()
		end, 2, "steam", { speed = 7, size = 0.9 })
	end
	k:look(go, "thing", 0.5)
	howl(one, one + 1, 0.8)
	bark(k, b, woof, where)
	k:look(woof - 0.1, "thing", 0.7)
	k:pose(woof + 0.05, woof + 0.15, woof + 0.25, woof + 0.4, { ears = 0.9 })
	Ways.no(k, no, no + 0.6, 0.14)
	howl(two, two + 1, 0.9)
	k:cue(try_, "yip", 0.7)
	k:cue(try_ + 0.2, "yip", 0.5)
	k:pose(try_ + 0.1, try_ + 0.25, both - 0.4, both - 0.25, { tilt = 0.28 * k.dir, ears = 0.9, tail = 0.5 }) -- почти!
	howl(both, fin, 1.1)
	k:cue(both + 0.3, "yip", 0.6)
	k:cue(both + 0.6, "yip", 0.7)
	b:burst(fin, function(now: number)
		return where(now, V3(0, 5, 0))
	end, 8, "heart", { size = 1.2 })
	bark(k, b, fin + 0.3, where)
	k:look(fin + 0.1, "owner", 0.8)
	Ways.joy(k, fin + 0.2, fin + 1)
	return Ways.shed(k, b, fin + 0.5)
end

-- Щенок гонит великана: гав! Тот пятится. Гав! Отпрыгнул и присел от страха. Щенок гордо повернулся к хозяину... а великан ему подмигнул.
local function chase(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local go = if k.air then t + 0.1 else Craft.walk(k, t, Craft.room(k, 0, 0, 0.6 + 0.04 * k.h))
	local one = go + 0.7
	local two = one + 0.75
	local three = two + 0.75
	local cower = three + 0.55
	local toward = -(k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local where = alive(k, b, { from = go - 0.1, turn = go, hops = { { one, 0.9 }, { two, 1.2 }, { three, 1.8 }, { cower + 0.75, 0.9, 0.5 }, { cower + 1.5, 0.9, 0.5 } }, slide = function(now: number): (Vector3, number)
		return toward * ((0.8 * ease((now - one) / 0.3) + 0.8 * ease((now - two) / 0.35) + 0.9 * ease((now - three) / 0.45)) * (1 - ease((now - cower - 1.5) / 0.5))), if now > cower + 1 and now < cower + 1.5 then pi else 0
	end })
	k:look(go, "thing", 0.3)
	k:pose(go, go + 0.3, one - 0.05, one + 0.03, { neck = -0.12, head = 0.04, ears = 0.6 }) -- это кто тут?
	k:look(one, "", 0)
	for i, q in { one, two } do
		bark(k, b, q, where, 0.8 + 0.2 * i)
		Ways.start(k, q + 0.05, 0.8 + 0.4 * i)
	end
	bark(k, b, three, where, 1.3)
	local s = k:last()
	if k.air then
		k:wait(three + 0.05)
		k:glide(three + 0.55, 0, 0.06 * k.h, s[3] + 0.22 * k.h)
		k:glide(cower + 1.4, 0, 0.02 * k.h, s[3] + 0.22 * k.h)
	elseif k.kind == "heavy" then
		k:go(three + 0.05, 0, s[3] + 0.14 * k.h, 0, 0.8)
	else
		k:cue(k:leap(three + 0.06 - k.body.sink, 0, s[3] + 0.16 * k.h, 0, 0.08 * k.h, 0), "thud", 1.2)
	end
	k:pose(three + 0.03, three + 0.13, three + 0.35, three + 0.6, { neck = 0.16, ears = -1, jaw = if k.s == "yeti_king" then -0.3 else -0.5, spread = 0.8 })
	k:pose(cower - 0.1, cower + 0.15, cower + 1.05, cower + 1.35, { lift = -0.05, neck = -0.16, ears = -1, tail = -0.5, shut = 0.5, fold = 0.6 }) -- боюсь-боюсь
	k:curve(cower, cower + 1.1, "roll", function(now: number): number
		return 0.012 * sin(now * 40) * hill(now, cower, cower + 0.2, cower + 0.8, cower + 1.1)
	end)
	hearts(b, cower + 1, function(now: number)
		return where(now, V3(0, 5, 0))
	end)
	k:cue(cower + 0.8, "yip", 0.7)
	k:look(cower + 1.1, "owner", 0.9)
	k:pose(cower + 1.2, cower + 1.35, cower + 1.6, cower + 1.85, { tilt = 0.18 * k.dir, ears = 0.6, neck = 0.05, tail = 0.4 })
	return Ways.shed(k, b, cower + 1.4)
end

-- Выросший вдохнул, и щенок прилип к ноздре! Косит, трясёт головой... А-а-апчхи! Щенок свечкой, сальто, и на место: гав.
local function stuck(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = if k.air then t + 0.1 else Craft.walk(k, t, Craft.room(k, 0, -0.05, 0.6 + 0.03 * k.h))
	local a = go + 0.35
	local on = a + 0.55
	local out = on + 1.75
	local home = out + 1
	if k.air then
		k:wait(home)
	end
	local toward = -(c * V3(1, 0, 1)).Unit
	local size = clamp(0.05 * k.h, 0.7, 1)
	local snout = if k:has("trunk") then "trunk" else "nose"
	local function nostril(): Vector3
		return b:tip(snout) - V3(0, 1.2 * size, 0) - toward * 0.9 * size
	end
	local where = alive(k, b, { from = go - 0.1, turn = go - 0.1, hops = { { home + 0.3, 1 }, { home + 0.72, 0.8 } }, grow = function(now: number): number
		return 1 + (size - 1) * hill(now, a, on, out, home)
	end, squash = function(now: number): number
		return -0.25 * hill(now, a, a + 0.2, on - 0.05, on) + (if now > on and now < out then 0.22 * exp(-6 * (now - on)) * cos((now - on) * 21) else 0) + (if now > home then 0.3 * exp(-7 * (now - home)) * cos((now - home) * 19) else 0)
	end, hold = function(now: number, at: CFrame): CFrame?
		if now < a + 0.2 or now > home then
			return nil
		elseif now < on then
			return CF(b:fly(c, nostril, a + 0.2, on, 0.02 * k.h, now)) * at.Rotation
		elseif now < out then
			return CF(nostril()) * at.Rotation * A(0.2 * sin(now * 19) * hill(now, on + 0.2, on + 0.4, out - 0.3, out), 0, 0.25 * sin(now * 13) * hill(now, on + 0.2, on + 0.4, out - 0.3, out))
		end
		return CF(b:fly(nostril, c, out, home, 0.42 * k.h, now)) * A(-0.7 * sin(pi * (now - out) / (home - out)), 0, 0) * at.Rotation * A(0, 6 * pi * (now - out) / (home - out), 0)
	end })
	k:look(go, "", 0)
	k:pose(go, go + 0.25, on, on + 0.12, { neck = -0.12, head = 0.06, chest = 0.06, ears = 0.4 })
	k:cue(a, "gust", 1)
	b:spray(a, on - 0.1, 0.07, c + V3(0, 2, 1), 4, "snow", { speed = 8 })
	k:cue(on, "peck", 1.2)
	k:pose(on, on + 0.1, on + 0.3, on + 0.5, { neck = 0.14, ears = 1, tail = -0.3 }) -- что это?!
	k:curve(on + 0.55, on + 1.3, "look", function(now: number): number
		return 0.17 * sin((now - on) * 17) * hill(now, on + 0.55, on + 0.7, on + 1.1, on + 1.3)
	end)
	k:cue(on + 0.6, "yip", 0.6)
	bark(k, b, on + 0.95, where, 0.7)
	k:pose(out - 0.45, out - 0.1, out - 0.05, out + 0.03, { neck = 0.26, head = 0.16, jaw = if k.s == "yeti_king" then -0.3 else -0.55, shut = 0.9 })
	k:pose(out - 0.02, out + 0.08, out + 0.2, out + 0.55, { neck = -0.12, slide = -0.04, shut = 1, ears = -1, lift = -0.03, tail = 0.4 })
	k:cue(out, "sneeze", 1.5)
	b:burst(out, nostril, 22, "snow", { speed = 20, spread = 70 })
	k:pose(out + 0.5, out + 0.65, home - 0.1, home + 0.15, { neck = 0.14, head = 0.1, ears = 0.7 }) -- провожает взглядом
	k:cue(home, "thud", 0.7)
	b:burst(home, c + V3(0, 0.4, 0), 16, "snow", { spread = 130 })
	bark(k, b, home + 0.3, where)
	bark(k, b, home + 0.72, where)
	k:look(home + 0.3, "owner", 0.8)
	Ways.joy(k, home + 0.4, home + 1.1)
	return Ways.shed(k, b, home + 0.45)
end

-- Шутка: отвернулся, а щенок ближе. Обернулся: стоит как стоял. Отвернулся, а он ещё ближе... и гав прямо в ухо!
local function freeze(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local go = stop(k, t, 0.9 + 0.09 * k.h, 0.1)
	local toward = -(k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local tip = Craft.here(k) * k:tip("nose")
	local gap = max(0, tip.Z - k:at(0, 0, 0).Z - 1.8)
	local one, two = go + 0.55, go + 1.6
	local boo = two + 1
	local where = alive(k, b, { from = go - 0.05, turn = go, hops = { { one + 0.22, 0.6 }, { two + 0.22, 0.6 }, { boo, 1.7 } }, slide = function(now: number): (Vector3, number)
		return toward * (gap * (0.45 * ease((now - one - 0.22) / 0.28) + 0.45 * ease((now - two - 0.22) / 0.28)) * (1 - ease((now - boo - 1) / 0.6))), 0
	end })
	k:look(go, "thing", 0.6)
	for _, q in { one, two } do
		k:look(q - 0.05, "owner", 1)
		k:look(q + 0.55, "thing", 0.8)
		k:pose(q, q + 0.15, q + 0.4, q + 0.55, { neck = 0.08, ears = 0.2, look = 0.3 * k.dir })
		k:pose(q + 0.55, q + 0.68, q + 0.85, q + 1, { tilt = 0.24 * k.dir, ears = 0.8, neck = -0.04 }) -- показалось?
	end
	bark(k, b, boo, where, 1.4)
	k:look(boo, "", 0)
	Ways.start(k, boo + 0.05, 2)
	local s = k:last()
	if k.air then
		k:wait(boo + 0.05)
		k:glide(boo + 0.55, 0, (s.y or 0) + 0.1 * k.h, s[3] + 0.2 * k.h)
	elseif k.kind ~= "heavy" then
		k:leap(boo + 0.07 - k.body.sink, 0, s[3] + 0.16 * k.h, 0, 0.14 * k.h, 0)
	end
	k:cue(boo + 0.12, "yip", 1.2)
	b:burst(boo, function(now: number)
		return where(now, V3(0, 2, 0))
	end, 14, "snow", { speed = 13, spread = 120 })
	k:look(boo + 0.9, "owner", 0.7)
	Ways.joy(k, boo + 1, boo + 1.7)
	return Ways.shed(k, b, boo + 1.1)
end

return {
	pup = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "storm_wolf" and not k.big then
			return lesson(k, b)
		elseif k.big then
			if k.kind == "heavy" or k.kind == "fly" or k.kind == "tent" or k.kind == "hand" or k.kind == "bird" then
				return stuck(k, b)
			end
			return chase(k, b)
		elseif k.joke then
			return freeze(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
