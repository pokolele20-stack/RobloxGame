--!nonstrict
-- Ягодный куст с лицом: поворачивается к зверю, прыгает, пищит, если сжать, дразнится и делится ягодой. Кто с ним как: SCENE.
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Doll = require(script.Parent.Doll)
local Kit = require(script.Parent.Kit)
local Ways = require(script.Parent.Ways)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp
local ease, hill = Kit.ease, Kit.hill
local BERRY = V3(-1.87, 3.1, -1.6) -- гроздь у щеки, оси вещи
local FACE = V3(0, 2.6, -2) -- нос куста
local RED = "E03148"
local LEAF = { color = Color3.fromHex("7CC93F"), color2 = Color3.fromHex("4E9A2C") }

-- Куст живой, а с секунды gone без ягоды: новая вырастет к концу.
local function alive(k: any, b: any, o: any): (number, Vector3) -> Vector3
	if o.gone then
		local gone: number = o.gone
		k:toy("Berry", function(t: number): (CFrame, Vector3?)
			local s = max(0.03, 1 - ease((t - gone) / 0.05), ease((t - k.long + 0.8) / 0.5))
			return CFrame.identity, V3(s, s, s)
		end)
	end
	if o.gone then
		k:cue(k.long - 0.8, "gust", 0.15) -- новая ягода: пух
	end
	return (Doll.new(k, b, o))
end
local function rustle(k: any, b: any, t: number, p: any, power: number?)
	local w = power or 1
	k:cue(t, "leaves", w)
	b:burst(t, p, math.floor(9 * w), "leaf", LEAF)
end
local function fruit(k: any): number
	return clamp(0.15 * k.h, 1.1, 2.4)
end
local function hearts(b: any, t: number, where: any)
	b:burst(t, where, 6, "heart", { size = 1.2 })
end

---------------------------------------------------------------------------
-- Кто с ним как
---------------------------------------------------------------------------
local SCENE: { [string]: (any, any) -> any } = {}

-- Кошки: тык носом, а куст обернулся! Нос к носу, замерли. Припал на передние: играем? Куст запрыгал и подкинул ягоду.
function SCENE.paw(k, b)
	local t = 0.6 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 2.4, top = 4, ways = { "nose", "brow" }, hold = 0.12, depth = 0.25, soft = 0.8 })
	rustle(k, b, m.hit, m.p)
	local turn = m.hit + 0.4
	local bow = turn + 0.95
	local jump = bow + 0.55
	local toss = jump + 0.95
	Craft.aside(k, m.free + 0.05, 0.6, 0.1)
	local where = alive(k, b, { from = m.hit, turn = turn, hits = { { m.hit, 0.7 } }, hops = { { jump, 0.9 }, { jump + 0.47, 1.2 }, { toss - 0.05, 1.6 } }, gone = toss })
	k:look(m.hit, "", 0)
	Ways.start(k, turn + 0.05, 0.7)
	k:cue(turn + 0.1, "yip", 0.7)
	k:pose(turn + 0.45, turn + 0.6, bow - 0.15, bow, { tilt = 0.3 * k.dir, ears = 0.8, neck = -0.04 }) -- ты живой?
	k:pose(bow - 0.1, bow + 0.15, toss - 0.2, toss, { pitch = -0.24, hinge = -1, lift = -0.04, neck = 0.2, tail = 0.6, ears = 0.4 }) -- играем!
	k:move("yard_wag", bow, toss - bow, 1)
	k:cue(bow + 0.1, "yip", 0.8)
	local free = Ways.catch(k, b, { at = toss, from = function(now: number): Vector3
		return where(now, BERRY)
	end, kind = "berry", color = RED, size = fruit(k), look = "berry" })
	return Ways.fed(k, b, free, 2)
end

-- Прыгуны и куст танцуют: скок-скок один, скок-скок другой, а потом вместе. Из куста вылетела ягода.
function SCENE.hop(k, b)
	local t = max(0.45, 0.5 * Craft.notice(k))
	local z = Craft.room(k, 0, 0, 0.8)
	local go = Craft.walk(k, t, z)
	local x = 0.16 * k.h * k.dir
	local function pair(at: number, high: number, side: number): number
		for i = 1, 2 do
			local a = at
			at = k:leap(a, x * side * (if i == 1 then 1 else 0), z, 0, high, 0.3 * side * (if i == 1 then 1 else 0)) + 0.07
			k:pose(a, a + 0.12, at - 0.15, at, { arms = 0.9, ears = 0.4, tail = 0.3 })
			k:cue(at - 0.07, "thud", 1.5)
		end
		return at
	end
	local one = pair(go, 0.13 * k.h, 1)
	local reply = one + 0.12
	local two = reply + 1
	k:wait(two)
	k:pose(reply, reply + 0.15, two - 0.2, two, { tilt = 0.28 * k.dir, ears = 0.8, neck = 0.06 })
	local at = pair(two, 0.16 * k.h, -1)
	local where = alive(k, b, { from = go + 0.2, turn = go + 0.25, hops = { { reply, 1.1 }, { reply + 0.48, 1.4 }, { two + 0.1, 1.2, 1 }, { two + 0.62, 2, -1 } }, gone = at + 0.12 })
	k:look(go, "thing", 0.5)
	local toss = at + 0.12
	k:cue(reply, "yip", 0.4)
	k:cue(toss, "yip", 0.8)
	local free = Ways.catch(k, b, { at = toss, from = function(now: number): Vector3
		return where(now, BERRY)
	end, kind = "berry", color = RED, size = fruit(k), look = "berry" })
	return Ways.fed(k, b, free, 2)
end

-- Копытные: куснул листик сзади, а куст подпрыгнул: ай! Развернулся и топает. Виновато жуёт, кланяется... Куст оттаял и поклонился в ответ.
function SCENE.hoof(k, b)
	local t = 0.7 * Craft.notice(k)
	local m = Craft.bump(k, t, { y = 2.6, top = 4.4, ways = { "nose" }, hold = 0.55, depth = 0.2, soft = 0.8 })
	local pull = m.hit + 0.12
	local pop = m.free
	k:cue(m.hit, "chomp", 0.8)
	Craft.aside(k, pop + 0.05, 0.9, 0.1)
	local toward = -(k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local turn = pop + 0.06
	local bow = turn + 1.35
	local nod = bow + 0.65
	alive(k, b, { from = m.hit, turn = turn, hits = { { pop, 1.1 } }, hops = { { turn + 0.02, 1.8 }, { turn + 0.62, 0.45 }, { turn + 0.86, 0.45 }, { turn + 1.1, 0.45 } }, lean = function(now: number): (Vector3, number)
		return toward, 0.22 * ease((now - pull) / (pop - pull)) * (1 - ease((now - pop) / 0.06)) + 0.32 * hill(now, nod, nod + 0.25, nod + 0.45, nod + 0.8)
	end })
	b:put("ball", V3(0.9, 0.35, 0.7) * clamp(0.13 * k.h, 1, 2), "6DBB37", function(now: number): (any, any) -- листик
		if now < m.hit or now > pop + 1.35 then
			return nil, nil
		end
		return CF(b:bite()) * A(0.3 * sin(now * 13), 0.4, 0), 1 - 0.7 * ease((now - pop - 0.3) / 1)
	end)
	k:pose(pull, pop - 0.05, pop, pop + 0.15, { slide = 0.06, ears = -0.3 })
	rustle(k, b, pop, m.p, 1.3)
	k:cue(turn + 0.05, "yip", 0.9)
	k:look(m.hit, "", 0)
	Ways.start(k, turn + 0.1, 1)
	Bits.chew(k, turn + 0.6, 2, 0.8)
	k:pose(turn + 0.55, turn + 0.7, bow - 0.25, bow - 0.1, { look = 0.3 * k.dir, ears = -0.7, neck = -0.03 }) -- глаза в сторону
	k:pose(bow - 0.1, bow + 0.25, bow + 0.65, bow + 1, { neck = -0.24, pitch = -0.08, hinge = -1, shut = 0.8, ears = -0.3 })
	hearts(b, nod + 0.5, k:at(0, 5.5, 0))
	k:look(nod + 0.7, "owner", 0.7)
	Ways.joy(k, nod + 0.75, nod + 1.4)
	return Ways.shed(k, b, nod + 0.75)
end

-- Тяжёлые нажали сверху: пииик! Как резиновая уточка. Ещё раз: пииик! А на третий он как подпрыгнет.
function SCENE.heavy(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local top = V3(0, 5.5, c.Z + 0.7)
	local plan = Craft.best(k, if k.s == "yeti_king" then { "nose" } elseif k:has("trunk") then { "trunk" } else { "chin", "nose" }, top, 1.6)
	local h = Craft.come(k, t, plan, 0.5)
	local press = { { h, h + 0.55 }, { h + 0.95, h + 1.5 } }
	local boing = h + 1.95
	local up = 3.4
	local function flat(now: number): number
		local s = 0
		for i, q in press do
			local deep = 0.26 + 0.1 * i
			s += if now < q[1] then 0 elseif now < q[2] then deep * ease((now - q[1]) / 0.18) else deep * exp(-7 * (now - q[2])) * cos((now - q[2]) * 24)
		end
		return s
	end
	local where = alive(k, b, { from = h, squash = flat, hops = { { boing, up, 2 } }, turn = boing, gone = boing + 0.35 })
	for i, q in press do
		Craft.lay(k, plan.point, plan, q[1] - (if i == 1 then 0.42 else 0.26), q[1], q[2], q[2] + 0.2, function(now: number): Vector3
			return where(min(now, q[2]), V3(0, 5.6, 0)) + V3(0, 0, 0.6)
		end, 1.2)
		k:cue(q[1] + 0.04, "yip", 1)
		rustle(k, b, q[1], top, 0.7)
		k:pose(q[2] + 0.03, q[2] + 0.12, q[2] + 0.22, q[2] + 0.4, { ears = 0.9, neck = 0.05, tilt = 0.12 * (if i == 1 then 1 else -1) })
	end
	k:look(h, "", 0)
	Craft.aside(k, press[2][2] + 0.1, 0.8, 0.2)
	k:cue(boing, "toss", 1.2)
	k:cue(boing, "yip", 1.1)
	rustle(k, b, boing, top, 1.8)
	Ways.start(k, boing + 0.03, 1.4)
	b:burst(boing + 0.35, function(now: number)
		return where(now, V3(0, 3, 0))
	end, 12, "berry", { speed = 14, spread = 120 })
	local free = Ways.catch(k, b, { at = boing + 0.45, from = function(now: number): Vector3
		return where(now, BERRY)
	end, kind = "berry", color = RED, size = fruit(k), up = 3 + 0.2 * k.h, look = "berry" })
	return Ways.fed(k, b, free, 3)
end

-- Низкие: куст обернулся, а язык хвать ягоду со щеки! Куст ищет: слева, справа... А этот смотрит в небо, щека оттопырена.
function SCENE.low(k, b)
	local t = 0.6 * Craft.notice(k)
	local go = Craft.walk(k, t, Craft.room(k, 0, 0.1, 1 + 0.06 * k.h))
	local turn = go + 0.05
	local h = turn + 0.75
	local seek = h + 0.5
	local many = if (k.hurry or 0) > 0.6 then 2 else 3
	local found = seek + 0.55 * many
	local where = alive(k, b, { from = turn, turn = turn, hits = { { h, 0.5 } }, hops = { { found + 0.05, 1.7 } }, gone = h + 0.02, slide = function(now: number): (Vector3, number)
		local u = 0
		for i = 1, many do
			local a = seek + 0.55 * (i - 1)
			u += (if i % 2 == 0 then 0.8 else -0.8) * hill(now, a, a + 0.18, a + 0.37, a + 0.55)
		end
		return Vector3.zero, u
	end })
	local home = h + 0.17
	local r = fruit(k)
	b:rod(0.055 * k.h, "FF7D9C", function(now: number): (Vector3?, Vector3?)
		if now < h - 0.13 or now > home then
			return nil, nil
		end
		local from = b:bite()
		return from, from:Lerp(where(h, BERRY), if now < h then 1 - (h - now) / 0.13 else 1 - (now - h) / 0.17)
	end)
	b:put("berry", r, RED, function(now: number): (any, any)
		if now < h or now > found + 0.2 then
			return nil, nil
		elseif now < home then
			return where(h, BERRY):Lerp(b:bite(), (now - h) / 0.17), nil
		end
		return b:bite() + V3(0.3 * r * k.dir, 0.1 * r * sin(now * 9), 0.2 * r), 0.85 -- торчит из-за щеки
	end)
	k:look(turn - 0.1, "thing", 0.6)
	k:pose(turn + 0.05, turn + 0.2, h - 0.35, h - 0.2, { neck = -0.05, ears = 0.7, tilt = 0.18 * k.dir })
	k:pose(h - 0.3, h - 0.1, h - 0.06, h + 0.02, { slide = 0.05, lift = -0.03 })
	k:pose(h - 0.12, h, home, home + 0.1, { jaw = -0.6, slide = -0.05 })
	k:cue(h, "peck", 0.9)
	k:cue(home, "chomp", 0.7)
	k:look(home, "", 0)
	k:pose(seek - 0.15, seek + 0.1, found - 0.05, found + 0.08, { neck = 0.24, head = 0.1, look = 0.3 * k.dir, ears = -0.2 }) -- а что я? я ничего
	k:curve(seek, found, "tail", function(now: number): number
		return 0.35 * sin((now - seek) * 12) * hill(now, seek, seek + 0.15, found - 0.15, found)
	end)
	for i = 1, many do
		k:cue(seek + 0.55 * (i - 1), "leaves", 0.4)
		k:cue(seek + 0.55 * (i - 1), "gust", 0.25)
	end
	k:cue(found + 0.1, "yip", 0.9)
	Ways.start(k, found + 0.08, 0.9)
	k:cue(found + 0.2, "chomp", 1)
	b:burst(found + 0.2, function()
		return b:bite()
	end, 8, "berry")
	k:look(found + 0.6, "owner", 0.7)
	b:lick(found + 0.75, found + 1.2)
	return Ways.fed(k, b, found + 0.8, 2)
end

-- Рукастые щекочут: с одного бока, с другого. Куст трясётся от смеха, ягоды сыплются.
function SCENE.hand(k, b)
	if k.s == "yeti_king" then
		return SCENE.heavy(k, b)
	end
	local t = 0.6 * Craft.notice(k)
	local plan = Craft.find(k, { y = 2.6, top = 4, ways = { "armL" }, depth = 0.1, soft = 0.8, calm = true })
	local h = Craft.come(k, t, plan, 0.42)
	local c = k:at(0, 0, 0)
	local many = if (k.hurry or 0) > 0.6 then 5 else 7
	local gap = 0.24
	local stop = h + gap * many
	if k.air then
		k:glide(stop, 0, plan.y, plan.z)
	else
		k:wait(stop)
	end
	local hits = {}
	for i = 0, many - 1 do
		table.insert(hits, { h + gap * i, 0.45, V3(if i % 2 == 0 then 1 else -1, 0, 0) })
	end
	local where = alive(k, b, { from = h, hits = hits, turn = stop + 0.15, hops = { { stop + 0.2, 1.4 } }, gone = stop + 0.3, squash = function(now: number): number
		return 0.06 * sin(now * 40) * hill(now, h + 0.2, h + 0.5, stop + 0.1, stop + 0.4)
	end })
	for i, s in { -1, 1 } do -- руки по очереди
		local own = V3(1.7 * s, 3.2, c.Z + 1.7)
		k:touch(if s < 0 then "armL" else "armR", h - 0.4 + 0.1 * i, h + gap * (i - 1), stop - 0.1, stop + 0.3, function(now: number): Vector3
			return own + V3(0.18 * sin(now * 26 + i), 0.45 * sin((now - h) * pi / gap + i * pi), 0.12)
		end, 1.4)
	end
	for i = 0, many - 1 do
		rustle(k, b, h + gap * i, V3(if i % 2 == 0 then -1.6 else 1.6, 3.4, c.Z + 1.7), 0.5)
		if i % 2 == 1 then
			k:cue(h + gap * i, "yip", 0.5)
			b:burst(h + gap * i, function(now: number)
				return where(now, V3(0, 4.4, 0))
			end, 3, "berry", { speed = 10, spread = 130 })
		end
	end
	k:look(h, "", 0)
	k:curve(h, stop, "tilt", function(now: number): number
		return 0.13 * sin((now - h) * pi / gap) * hill(now, h, h + 0.2, stop - 0.2, stop)
	end)
	k:pose(h, h + 0.2, stop - 0.1, stop + 0.1, { jaw = -0.25, tail = 0.4, ears = 0.5 })
	Craft.aside(k, stop + 0.05, 0.8, 0.2)
	local free = Ways.catch(k, b, { at = stop + 0.4, from = function(now: number): Vector3
		return where(now, BERRY)
	end, kind = "berry", color = RED, size = fruit(k), look = "berry" })
	return Ways.fed(k, b, free, 2)
end

-- Птицы: тюк, тюк, тюк по спине. Куст терпел, терпел... и БУ! Птица отпрыгнула, перья дыбом. Оба хохочут.
function SCENE.bird(k, b)
	local t = 0.7 * Craft.notice(k)
	local plan, p = Craft.find(k, { y = 2.6, top = 4.6, ways = { "nose" }, depth = 0.1, soft = 0.8, calm = true })
	local h = Craft.come(k, t, plan, 0.42)
	local hits = { h, h + 0.34, h + 0.68 }
	local boo = h + 1.5
	k:wait(hits[3] + 0.05)
	Craft.taps(k, plan, hits, p)
	local shakes = {}
	for i, q in hits do
		shakes[i] = { q, 0.35 + 0.1 * i }
		rustle(k, b, q, p, 0.5)
		k:cue(q, "peck", 0.7)
	end
	Craft.aside(k, hits[3] + 0.1, 0.5, 0.1)
	alive(k, b, { from = h, hits = shakes, turn = boo - 0.12, hops = { { boo, 2.2 } }, grow = function(now: number): number
		return 1 + 0.32 * hill(now, boo, boo + 0.1, boo + 0.45, boo + 0.8)
	end, squash = function(now: number): number
		return 0.22 * hill(now, hits[3] + 0.25, boo - 0.2, boo - 0.1, boo) + 0.05 * sin(now * 32) * hill(now, boo + 1, boo + 1.15, boo + 1.7, boo + 2)
	end })
	k:look(h, "", 0)
	k:pose(hits[3] + 0.3, hits[3] + 0.45, boo - 0.05, boo + 0.02, { neck = -0.06, tilt = 0.3 * k.dir, ears = 0.6 }) -- эй?
	k:cue(boo, "roar", 0.5)
	rustle(k, b, boo, k:at(0, 4, 0), 1.6)
	local s = k:last()
	if k.air then
		k:wait(boo + 0.04)
		k:glide(boo + 0.5, 0, (s.y or 0) + 0.12 * k.h, s[3] + 0.25 * k.h)
	else
		k:leap(boo + 0.06 - k.body.sink, 0, s[3] + 0.18 * k.h, 0, 0.16 * k.h, 0)
	end
	k:cue(boo + 0.08, "yip", 1.2)
	k:pose(boo + 0.04, boo + 0.14, boo + 0.6, boo + 0.95, { spread = 1, beat = 0.8, neck = 0.24, jaw = -0.5, ears = 1, tail = 0.5 })
	b:burst(boo + 0.1, function()
		return b:tip("back")
	end, 10, "leaf", { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DDE6F2") })
	k:look(boo + 0.95, "owner", 0.6)
	Ways.joy(k, boo + 1.05, boo + 1.8)
	k:cue(boo + 1.15, "yip", 0.5)
	return Ways.shed(k, b, boo + 1.2)
end

-- Парящие кружат вокруг, куст вертится следом. Быстрее, быстрее... Оба остановились, и мир едет.
-- bloom: лунный мотылёк сыплет пыльцу, и куст весь зацветает.
local function whirl(k: any, b: any, bloom: boolean): any
	local t = 0.5 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local laps = if (k.hurry or 0) > 0.5 or k.h > 11 then 1 elseif bloom then clamp(math.floor((k.full - 4) / (1.35 + 0.02 * k.h)), 2, 4) else 2 -- любимице кругов столько, сколько есть времени
	local z = t + (1.35 + 0.02 * k.h) * laps + 0.45
	local slow = 0.9 + 0.012 * k.h
	local r0, wide = c.Magnitude, 3.4 + 0.3 * k.h
	local s = k.dir
	k:wait(t)
	k:glide(z + 0.3, 0, 0.01, 0)
	local function part(now: number): number
		local v = clamp((now - t) / (z - t), 0, 1)
		return (if v < 0.25 then 2 * v * v elseif v < 0.75 then v - 0.125 else 0.75 - 2 * (1 - v) ^ 2) / 0.75
	end
	local was = k.over
	k.over = function(now: number, p: any)
		if was then
			was(now, p)
		end
		if now > t and now < z + slow then
			local u = clamp((now - t) / (z - t), 0, 1)
			local a = 2 * pi * laps * part(now) * s
			local r = r0 + (min(wide, r0) - r0) * hill(u, 0, 0.22, 0.72, 1)
			local v = hill(now, t, t + 0.7, z - 0.7, z)
			local y = (0.16 * k.h + 1.3) * ease(u / 0.15) * (1 - ease((now - z + 0.15) / slow))
			p.at = CF(c.X + sin(a) * r, p.at.Position.Y + y, c.Z + cos(a) * r) * A(0, a + 0.5 * pi * s * v, 0) * A(0, 0, 0.26 * s * v)
		end
	end
	local reel = z + 0.1
	local where = alive(k, b, { from = t + 0.1, turn = t + 0.1, away = k.long - 0.7, slide = function(now: number): (Vector3, number)
		return Vector3.zero, if now < z + 0.3 then 2 * pi * laps * part(now - 0.12) * s + 0.25 * exp(-5 * max(0, now - z)) * sin(max(0, now - z) * 12) else 0.25 * exp(-5 * (now - z)) * sin((now - z) * 12)
	end, lean = function(now: number): (Vector3, number)
		return V3(cos((now - reel) * 7), 0, sin((now - reel) * 7)), 0.17 * hill(now, reel, reel + 0.25, reel + 0.7, reel + 1.3)
	end, hops = if bloom then { { reel + 0.5, 1.8, 1 } } else nil })
	k:cue(t + 0.1, "gust", 0.6)
	k:cue(t + 0.7, "leaves", 0.6)
	k:cue(z - 0.5, "leaves", 0.8)
	if bloom then
		local n = 5 + 4 * laps
		for j = 1, n do
			local at = t + 0.4 + (z - t - 0.4) * j / n
			local a, y = j * 2.4, 1.6 + 3.4 * (j * 0.618 % 1)
			local w = 3 * math.sqrt(max(0.05, 1 - ((y - 2.4) / 3.4) ^ 2))
			local own = V3(cos(a) * w, y, sin(a) * w)
			b:put("ball", 1, ({ "FF9AD5", "FFF3A6", "C9A6FF" })[j % 3 + 1], function(now: number): (any, any)
				if now < at or now > k.long - 0.45 then
					return nil, nil
				end
				local u = min(1, (now - at) / 0.18)
				return where(now, own), u * (1 + 0.35 * exp(-5 * (now - at)) * sin((now - at) * 22) + 0.2 * hill(now, reel + 0.5, reel + 0.8, reel + 1.2, reel + 1.6))
			end, 0, true)
		end
		b:spray(t + 0.3, z, 0.08, function()
			return b:tip("back")
		end, 4, "spark", { speed = 4, spread = 180, gravity = 8 })
		b:burst(reel + 0.75, c + V3(0, 5, 0), 26, "spark", { speed = 15, spread = 170 })
		k:cue(reel + 0.6, "toss", 1)
	else
		for j = 0, 2 do -- звёздочки над кустом
			b:put("ball", 0.55, "FFE14D", function(now: number): (any, any)
				if now < reel or now > reel + 1.3 then
					return nil, nil
				end
				local a = now * 6 + j * 2 * pi / 3
				return where(now, V3(0, 6.6, 0)) + V3(cos(a) * 1.6, 0.2 * sin(a * 2), sin(a) * 1.6), hill(now, reel, reel + 0.15, reel + 1.1, reel + 1.3)
			end, 0, true)
		end
	end
	k:look(z - 0.2, "", 0)
	k:curve(reel, reel + 1.3, "tilt", function(now: number): number
		return 0.24 * sin((now - reel) * 7) * hill(now, reel, reel + 0.25, reel + 0.7, reel + 1.3)
	end)
	k:cue(reel + 0.2, "yip", 0.6)
	k:pose(reel, reel + 0.3, reel + 1, reel + 1.3, { shut = if bloom then 0.2 else 0.7, spread = 0.6, ears = -0.2 })
	k:look(reel + 1.1, "owner", 0.7)
	Ways.joy(k, reel + 1.2, reel + 1.9)
	return Ways.shed(k, b, reel + 1.25)
end
function SCENE.fly(k, b)
	return whirl(k, b, false)
end

-- Щупальца подняли куст и баюкают: влево, вправо. Поставили обратно, а он подпрыгнул и сердечко.
function SCENE.tent(k, b)
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local plan = Craft.find(k, { y = 2.4, top = 3.6, ways = { "tentAL", "nose" }, depth = 0.2, soft = 1 })
	local h = Craft.come(k, t, plan, 0.5)
	local up = h + 0.55
	local down = up + 1.75
	local set = down + 0.4
	k:glide(set, 0, plan.y, plan.z)
	Craft.aside(k, set + 0.05, 1, 0)
	local function rock(now: number): number
		return sin((now - up) * 5) * hill(now, up, up + 0.3, down - 0.3, down)
	end
	local high = clamp(0.24 * k.h, 1.6, 2.6)
	local where = alive(k, b, { from = h, turn = h - 0.35, hops = { { set + 0.3, 1.5 } }, hold = function(now: number, at: CFrame): CFrame?
		if now < h or now > set then
			return nil
		end
		local u = hill(now, h + 0.1, up, down, set)
		local r = rock(now)
		return CF(1.5 * r, high * u, 0.5 * u) * at
	end, lean = function(now: number): (Vector3, number)
		return V3(1, 0, 0), 0.42 * rock(now)
	end })
	for _, s in { -1, 1 } do
		k:touch(if s < 0 then "tentAL" else "tentAR", h - 0.45, h, set, set + 0.35, function(now: number): Vector3
			return where(now, k.thing:PointToObjectSpace(V3(2.1 * s, 2.2, c.Z + 1.5)))
		end, 1.5)
	end
	rustle(k, b, h, c + V3(0, 3, 2), 0.7)
	k:look(h, "", 0)
	k:pose(up, up + 0.3, down - 0.1, down + 0.2, { shut = 0.8, neck = -0.05, ears = 0.3 })
	k:curve(up, down, "roll", function(now: number): number
		return 0.09 * rock(now)
	end)
	k:cue(set, "leaves", 0.6)
	hearts(b, set + 0.45, function(now: number)
		return where(now, V3(0, 6, 0))
	end)
	k:look(set + 0.5, "owner", 0.7)
	Ways.joy(k, set + 0.65, set + 1.3)
	return Ways.shed(k, b, set + 0.6)
end

-- Выросшему куст запрыгнул на нос! Сидит, а тот косит глазами. Кивнул: оп, кувырок, и на место.
local function perch(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local go = if k.air then t else Craft.walk(k, t, Craft.room(k, 0, 0.1, 1))
	local c = k:at(0, 0, 0)
	local turn = go + 0.05
	local jump = turn + 0.7
	local on = jump + 0.62
	local off = on + 1.5
	local home = off + 0.8
	local size = clamp(0.045 * k.h, 0.62, 1)
	if k.air then
		k:wait(home)
	end
	local function seat(): Vector3
		return b:tip("nose") + V3(0, 0.015 * k.h, 0.02 * k.h)
	end
	alive(k, b, { from = turn, turn = turn, hops = nil, squash = function(now: number): number
		local s = 0.25 * hill(now, jump - 0.25, jump - 0.05, jump - 0.02, jump + 0.06)
		for _, q in { on, home } do
			if now > q and now < q + 1 then
				s += 0.3 * exp(-6 * (now - q)) * cos((now - q) * 19)
			end
		end
		return s
	end, grow = function(now: number): number
		return 1 + (size - 1) * hill(now, jump, on, off, home)
	end, hold = function(now: number, at: CFrame): CFrame?
		if now < jump or now > home then
			return nil
		elseif now < on then
			local u = (now - jump) / (on - jump)
			return CF(b:fly(c, seat, jump, on, 0.18 * k.h, now)) * A(0.5 * sin(pi * u), 0, 0) * at.Rotation * A(0, 2 * pi * u, 0)
		elseif now < off then
			return CF(seat()) * A(0, 0.5 * sin((now - on) * 6) * hill(now, on + 0.3, on + 0.5, off - 0.3, off), 0) * at.Rotation
		end
		local u = (now - off) / (home - off)
		return CF(b:fly(function()
			return seat()
		end, c, off, home, 0.3 * k.h, now)) * A(-0.6 * sin(pi * u), 0, 0) * at.Rotation * A(0, 4 * pi * ease(u), 0)
	end })
	k:look(turn, "thing", 0.6)
	k:pose(turn + 0.1, turn + 0.4, jump, on - 0.05, { neck = -0.05, ears = 0.6, tilt = 0.1 * k.dir })
	k:cue(jump, "gust", 0.6)
	k:cue(jump, "yip", 0.6)
	rustle(k, b, jump, c + V3(0, 1, 0), 0.8)
	k:look(on - 0.1, "", 0)
	k:pose(on - 0.02, on + 0.08, on + 0.2, on + 0.5, { neck = -0.09, shut = 1, ears = -0.5, lift = -0.02 })
	k:cue(on, "leaves", 0.8)
	k:pose(on + 0.4, on + 0.6, off - 0.5, off - 0.3, { head = -0.05, tilt = 0.09 * k.dir, ears = 0.6 }) -- косит глазами
	k:pose(off - 0.32, off - 0.1, off - 0.06, off + 0.02, { neck = -0.16, lift = -0.03 })
	k:pose(off - 0.02, off + 0.1, off + 0.25, off + 0.6, { neck = 0.2, chest = 0.04, ears = 0.6, tail = 0.4 })
	k:cue(off, "toss", 1.1)
	k:cue(off, "gust", 0.4)
	rustle(k, b, off, seat, 1)
	k:cue(home, "thud", 0.7)
	b:burst(home, c + V3(0, 0.4, 0), 14, "snow", { spread = 130 })
	hearts(b, home + 0.3, c + V3(0, 6, 0))
	k:look(home + 0.2, "owner", 0.7)
	Ways.joy(k, home + 0.3, home + 1)
	return Ways.shed(k, b, home + 0.35)
end

-- Выросший рявкнул: куст лёг на снег, листья летят. А куст встал, надулся и как пискнет в ответ! Великан отпрянул.
local function shout(k: any, b: any): any
	local t = 0.5 * Craft.notice(k)
	local go = if k.air then t + 0.1 else Craft.walk(k, t, Craft.room(k, -0.03, 0, 1.6 + 0.05 * k.h))
	local c = k:at(0, 0, 0)
	local away = (c * V3(1, 0, 1)).Unit
	local roar = go + 0.85
	local stop = roar + 0.85
	local puff = stop + 0.75
	local where = alive(k, b, { from = go, turn = go, hops = { { puff, 1.6 }, { puff + 0.85, 0.7 }, { puff + 1.2, 0.7 } }, lean = function(now: number): (Vector3, number)
		return away, (0.62 + 0.05 * sin(now * 40)) * hill(now, roar + 0.03, roar + 0.2, stop - 0.05, stop + 0.4)
	end, grow = function(now: number): number
		return 1 - 0.12 * hill(now, puff - 0.45, puff - 0.1, puff - 0.05, puff) + 0.35 * hill(now, puff, puff + 0.1, puff + 0.55, puff + 0.8)
	end })
	k:look(go, "thing", 0.4)
	k:pose(roar - 0.7, roar - 0.2, roar - 0.1, roar + 0.02, { neck = 0.2, head = 0.1, chest = 0.06, slide = 0.04, ears = 0.3, spread = 0.4 })
	k:pose(roar - 0.03, roar + 0.1, stop - 0.1, stop + 0.2, { neck = -0.14, jaw = if k.s == "yeti_king" then -0.4 else -0.9, slide = -0.04, ears = -0.8, tail = 0.4, spread = 0.7 })
	k:curve(roar, stop, "head", function(now: number): number
		return 0.02 * sin(now * 45) * hill(now, roar, roar + 0.1, stop - 0.2, stop)
	end)
	k:cue(roar, "roar", 1.5)
	k:look(roar, "", 0)
	b:spray(roar + 0.05, stop - 0.1, 0.06, function()
		return CFrame.lookAt(c + V3(0, 3, 0), c + away * 10 + V3(0, 4, 0)) * A(-pi / 2, 0, 0)
	end, 5, "leaf", { color = LEAF.color, color2 = LEAF.color2, speed = 24, spread = 30 })
	k:cue(roar + 0.2, "leaves", 1.3)
	k:pose(stop + 0.25, stop + 0.4, puff - 0.05, puff + 0.05, { neck = 0.06, tilt = 0.18 * k.dir, ears = 0.6 }) -- ну что?
	k:cue(puff, "yip", 1.4)
	k:cue(puff, "leaves", 1)
	b:burst(puff + 0.05, function(now: number)
		return where(now, FACE)
	end, 14, "berry", { speed = 13, spread = 60 })
	Ways.start(k, puff + 0.08, 2)
	if k.air then
		k:wait(puff + 0.08)
		k:glide(puff + 0.6, 0, 0.05 * k.h, k:last()[3] + 0.18 * k.h)
	else
		k:cue(puff + 0.2, "thud", 0.8)
	end
	k:look(puff + 0.75, "owner", 0.9)
	k:pose(puff + 0.75, puff + 0.95, puff + 1.4, puff + 1.7, { neck = -0.03, ears = -0.5, tilt = -0.14 * k.dir })
	return Ways.shed(k, b, puff + 1.3)
end

-- Шутка: тянется к ягоде, а куст шмыг в сторону. Ещё раз, шмыг в другую! Обиделся, отвернулся, и тут куст сам ткнул ему ягодой в нос.
local function dodge(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local go = if k.air then t + 0.2 else Craft.walk(k, t, Craft.room(k, 0, 0, 1.1))
	local one, two = go + 0.75, go + 1.65
	local sulk = two + 0.55
	local give = sulk + 1
	local function side(now: number): number
		return 2.7 * k.dir * (hill(now, one - 0.12, one + 0.1, two - 0.3, two - 0.05) - hill(now, two - 0.05, two + 0.17, sulk + 0.2, sulk + 0.6))
	end
	local own = Craft.here(k) * k:tip("nose")
	local near = clamp(c.Z - own.Z, -9, 0)
	local where = alive(k, b, { from = go, turn = go, hops = { { one - 0.12, 0.9 }, { two - 0.08, 1 }, { sulk + 0.25, 0.8 }, { give - 0.32, 1.3 } }, gone = give + 0.12, slide = function(now: number): (Vector3, number)
		return V3(side(now), 0, min(0, near + 3.2) * -hill(now, give - 0.32, give, give + 0.5, give + 1)), 0
	end })
	k:look(go, "thing", 0.6)
	for i, q in { one, two } do
		k:pose(q - 0.35, q - 0.14, q - 0.1, q, { slide = 0.05, neck = 0.06, ears = 0.6 })
		k:pose(q - 0.08, q + 0.05, q + 0.15, q + 0.4, { slide = -0.09, neck = -0.1, jaw = -0.5, look = 0.12 * (if i == 1 then 0 else 1) * k.dir })
		k:cue(q + 0.05, "chomp", 0.8)
		k:pose(q + 0.35, q + 0.5, q + 0.6, q + 0.75, { ears = 1, look = (if i == 1 then -0.3 else 0.3) * k.dir })
	end
	k:look(sulk, "", 0)
	k:pose(sulk, sulk + 0.2, give - 0.05, give + 0.03, { look = 0.6 * k.dir, neck = 0.1, shut = 0.8, ears = -0.7, tail = -0.3 }) -- не очень-то и хотелось
	k:cue(sulk + 0.1, "sneeze", 0.3)
	k:cue(give, "peck", 0.8)
	hearts(b, give + 0.1, function(now: number)
		return where(now, V3(0, 6, 0))
	end)
	local eat = give + 0.65
	Ways.gulp(k, b, { at = give + 0.1, from = function(now: number): Vector3
		return where(now, BERRY)
	end, kind = "berry", color = RED, look = "berry" }, eat)
	k:pose(give, give + 0.12, give + 0.35, give + 0.55, { ears = 1, neck = 0.05 })
	return Ways.fed(k, b, eat + 0.05, 2)
end

return {
	bush = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "moon_moth" and not k.big then
			return whirl(k, b, true)
		elseif k.big then
			if k.kind == "paw" or k.kind == "low" or k.kind == "heavy" or k.kind == "tent" then
				return shout(k, b)
			end
			return perch(k, b)
		elseif k.joke then
			return dodge(k, b)
		end
		return SCENE[k.kind](k, b)
	end),
}
