--!strict
-- Плитка со следом: наступил, она щёлкнула вниз, след вспыхнул и звякнул. Каждый жмёт по-своему: кошка пробует и прыгает двумя лапами, копытный отбивает дробь, тяжёлого подбрасывает, птица топает и клюёт, прыгун скачет, низкий кладёт подбородок.
-- Выросший накрыл её лапой целиком и ищет. Китоглав сверяет ступню со следом, как проверяющий, и кланяется.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Lanes = require(script.Parent.Lanes)
local Lie = require(script.Parent.Lie)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, abs, sin, exp, clamp = math.pi, math.min, math.max, math.abs, math.sin, math.exp, math.clamp
local ease, hill = Kit.ease, Kit.hill
local HIGH = 0.2 -- верх плитки

local function plate(k: any): any
	local o: any = { hits = {}, dull = {} }
	local function sunk(t: number): number -- 0..1: на сколько вдавлена
		local s = 0
		for _, q in o.hits do
			s = max(s, if t < q.at then 0 elseif t < q.to then q.power * ease((t - q.at) / 0.05) else 0)
			if t > q.to then -- отпустили: выскочила с дрожью
				local u = t - q.to
				s += q.power * exp(-7 * u) * math.cos(24 * u)
			end
		end
		return s
	end
	local function shine(t: number): number
		local s = 0
		for _, q in o.hits do
			if not q.dull and t > q.at then
				s = max(s, ease((t - q.at) / 0.07) * (1 - ease((t - q.to - 0.25) / 0.7)) + 0.35 * exp(-6 * (t - q.at)))
			end
		end
		return s
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local s = sunk(t)
		return CFrame.identity, V3(1 + 0.05 * s, max(0.3, 1 - 0.55 * s), 1 + 0.05 * s)
	end)
	k:toy("Print", function(t: number): (CFrame, Vector3?)
		local s, g = sunk(t), shine(t)
		return CF(0, -0.09 * s + 0.05 * g, 0) * A(0, 0.1 * g * sin(9 * t), 0), Vector3.one * (1 + 0.3 * g)
	end)
	-- Нажали в at, отпустили в to. Искры сразу, ноты со следа чуть позже. dull: нажалась и не загорелась.
	function o.hit(at: number, to: number, power: number, dull: boolean?)
		table.insert(o.hits, { at = at, to = max(to, at + 0.06), power = min(1, power), dull = dull })
		k:cue(at, "peck", 0.4 + 0.4 * power)
		if dull then
			return
		end
		local p = k:at(0, HIGH + 0.2, 0)
		local size = if k.big then 1.6 else 1
		Touch.burst(k, at, p, "spark", math.floor(4 + 5 * power), size)
		Touch.burst(k, at + 0.12, p, "note", math.floor(2 + 3 * power), size)
		k:cue(at + 0.03, "toss", 0.3 + 0.4 * power)
	end
	return o
end
-- Клюв у всех разный: пока голова уходит под снег, цель поднимается ровно на столько.
local function raised(k: any): { number }
	local up, seen = { k.h * (if k.s == "phoenix" then 0.16 else 0) }, nil :: number?
	local head, jaw = Touch.skin(k, nil, "^Head"), Touch.skin(k, nil, "^Jaw")
	local each = k.each
	k.each = function(t: number)
		if each then
			each(t)
		end
		if seen and t > seen then
			local y = 1e9
			for _, s in { head, jaw } do
				s.fresh()
				for _, p in s.list do
					y = min(y, p.Y)
				end
			end
			if y < 0.05 then
				up[1] = min(0.4 * k.h, up[1] + min(25 * (t - seen), 0.7) * (0.05 - y))
			end
		end
		seen = t
	end
	return up
end
local function spot(k: any, l: any?): (number) -> Vector3 -- куда ставить лапу: на свою половину плитки
	local c = k:at(0, 0, 0)
	return function(): Vector3
		return V3(c.X + (if l then 0.25 * l.side else 0), HIGH, c.Z)
	end
end
-- Отошёл назад, чтобы передние лапы были у плитки. Возвращает, когда готов.
local function back(k: any, t: number, more: number?): number
	local far = -99
	for _, l in k.legs do
		if l.front or #k.legs == 2 then
			far = max(far, -l.a.Z)
		end
	end
	local z = max(0, k:at(0, 0, 0).Z + far + (more or 0.25 * k.len))
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	k:wait(t)
	if z < 0.35 then
		return t
	end
	if k.kind == "heavy" or k.kind == "hand" or k.big then
		return k:go(t, 0, z, 0, 0.8)
	end
	return k:leap(t + 0.12, 0, z, 0, 0.7 + 0.05 * k.h, 0) + 0.08
end
local function home(k: any, t: number, up: number?): number
	local s = k:last()
	if V3(s[2], 0, s[3]).Magnitude < 0.05 and abs(s.yaw % (2 * pi)) < 0.02 then
		return t
	end
	if k.kind == "heavy" or k.kind == "hand" or k.big then
		return k:go(t, 0, 0, s.yaw - (s.yaw + pi) % (2 * pi) + pi, 0.8)
	end
	return k:leap(t, 0, 0, 0, up or 0.8 + 0.05 * k.h, 0)
end
-- Одна лапа нажала: поднял, занёс, топ. held: сколько держит.
local function stomp(k: any, o: any, at: number, side: number, held: number, power: number, high: number?, dull: boolean?): any
	local l = k:front(side)
	k:press(side, at, at + held, spot(k, l), high, 0.26)
	o.hit(at, at + held, power, dull)
	return l
end

-- Отошёл так, чтобы клюв доставал до следа.
local function away(k: any, t: number): number
	local _, z = k:stand("nose", k:at(0, HIGH, 0), 0, 0.92)
	z = clamp(z, 0, 1.2 * k.h)
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	k:wait(t)
	return if z < 0.35 then t elseif k.big or k.kind == "hand" then k:go(t, 0, z, 0, 0.9) else k:leap(t + 0.1, 0, z, 0, 0.7 + 0.05 * k.h, 0) + 0.08
end
-- Клюёт след n раз, начиная с at. Возвращает последний удар.
local function peck(k: any, o: any, at: number, n: number): number
	local where, up = spot(k), raised(k)
	local function goal(now: number): Vector3
		return where(now) + V3(0, up[1], 0)
	end
	for i = 0, n - 1 do
		local hit = at + 0.38 * i
		k:touch("nose", hit - 0.26, hit, hit + 0.03, hit + 0.2, goal, 1)
		k:pose(hit - 0.24, hit - 0.03, hit + 0.02, hit + 0.18, { pitch = -0.12, tail = 0.5, lift = -0.05, arms = 0.5 })
		o.hit(hit, hit + 0.05, min(1, 0.4 + 0.2 * i))
		k:cue(hit, "peck", 0.7)
		if i % 2 == 1 then -- между ударами косит глазом
			k:pose(hit + 0.05, hit + 0.12, hit + 0.16, hit + 0.28, { tilt = 0.4 * k.dir, neck = 0.1 })
		end
	end
	return at + 0.38 * (n - 1)
end
-- Богомол: отошёл на длину клешни, примерился и бьёт: левой, правой, серия всё чаще. Дунул на клешню.
local function box(k: any, o: any, t: number): number
	local d = k.dir
	local _, z = Bow.stand(k, "armR", k:at(0, HIGH, 0), 0, 0.85, 1)
	z = clamp(z, 0, 1.2 * k.h)
	while z > 0.3 and not Kit.free(k.info, 0, z, 0) do
		z -= 0.4
	end
	k:wait(t)
	local a = if z < 0.35 then t else k:go(t, 0, z, 0, 0.9)
	local n = 5 + math.floor(k.extra / 0.42)
	local at = a + 0.5
	k:pose(a, a + 0.25, at - 0.2, at, { arms = 0.6, neck = 0.1, ears = 0.8, tail = 0.7, spread = 0.5 })
	local last = at
	for i = 0, n - 1 do
		local side = if i % 2 == 0 then d else -d
		local hit = at
		k:touch(if side < 0 then "armL" else "armR", hit - 0.2, hit, hit + 0.04, hit + 0.2, function(): Vector3
			return k:at(0, HIGH + 0.02 * k.h, 0) + V3(0.03 * k.h * side, 0, 0)
		end, 1)
		k:pose(hit - 0.2, hit - 0.02, hit + 0.04, hit + 0.2, { chestY = 0.16 * side, roll = 0.05 * side, look = 0.12 * side, tail = 0.6, spread = 0.7 })
		o.hit(hit, hit + 0.06, min(1, 0.5 + 0.12 * i))
		k:cue(hit, "peck", 0.9)
		last = hit
		at += if i % 4 == 3 then 0.62 else 0.36
	end
	k:pose(last + 0.15, last + 0.35, last + 0.6, last + 0.85, { arms = 1.4, spread = 1.5, neck = 0.25, tail = 1, chest = 0.1 })
	k:cue(last + 0.3, "yip", 0.7)
	return home(k, last + 0.5)
end
---------------------------------------------------------------------------
local SCENE: { [string]: (k: any, o: any, t: number) -> number } = {}
-- Кошки: тронул кончиком, отпрянул, наклонился, понюхал и прыгнул двумя лапами сразу.
function SCENE.paw(k, o, t)
	local d = k.dir
	local a = back(k, t)
	stomp(k, o, a + 0.4, d, 0.1, 0.5, 0.3 * k.len)
	k:pose(a, a + 0.3, a + 0.38, a + 0.5, { neck = -0.16, slide = 0.03, ears = 0.4 })
	k:pose(a + 0.42, a + 0.54, a + 0.7, a + 1, { slide = -0.06, neck = 0.3, ears = -0.9, tail = 0.8, lift = -0.04 })
	k:pose(a + 0.95, a + 1.2, a + 1.4, a + 1.6, { neck = -0.28, tilt = 0.35 * d, ears = 0.8, lift = -0.05 })
	local up = a + 1.5
	local more = math.floor(k.extra / 0.72)
	for i = 1, more do -- понравилось: шлёп двумя, ещё и ещё
		local hit = up + 0.44
		k:rear(up, up + 0.24, hit, 0.4)
		for _, q in { d, -d } do
			k:paw(k:front(q), hit - 0.02, hit + 0.26, { { hit, spot(k, k:front(q)), 0 }, { hit + 0.14, spot(k, k:front(q)), 0 } })
		end
		o.hit(hit, hit + 0.16, 0.7)
		k:cue(hit, "thud", 0.3)
		k:pose(hit + 0.02, hit + 0.1, hit + 0.16, hit + 0.3, { lift = -0.08, neck = -0.16, tail = 0.9, ears = 0.8, tilt = 0.4 * (if i % 2 == 0 then d else -d) })
		up += 0.72
	end
	k:rear(up, up + 0.26, up + 0.5, 0.5)
	local hit = up + 0.5
	for _, q in { d, -d } do
		k:paw(k:front(q), hit - 0.02, hit + 0.75, { { hit, spot(k, k:front(q)), 0 }, { hit + 0.45, spot(k, k:front(q)), 0 } })
	end
	o.hit(hit, hit + 0.5, 1)
	k:cue(hit, "thud", 0.4)
	k:pose(hit + 0.02, hit + 0.15, hit + 0.45, hit + 0.7, { lift = -0.1, pitch = -0.1, tail = 1, ears = 0.7, neck = 0.1 })
	k:curve(hit + 0.1, hit + 0.7, "whip", function(now: number): number
		return sin(16 * (now - hit)) * hill(now, hit + 0.1, hit + 0.2, hit + 0.5, hit + 0.7)
	end)
	return home(k, hit + 0.74)
end
-- Копыта: дробь. Тук, тук, тук-тук-тук, и обоими с дыбов.
function SCENE.hoof(k, o, t)
	local d = k.dir
	local a = back(k, t) + 0.3
	local beats = { 0.05, 0.42, 0.79, 1.02, 1.25 }
	for i = 1, math.floor(k.extra / 1.2) do -- припев
		for _, b in { 0.37, 0.74, 0.97, 1.2 } do
			table.insert(beats, 0.05 + 1.2 * i + b)
		end
	end
	for i, b in beats do
		local side = if i % 2 == 0 then -d else d
		local at = a + b
		local l = k:front(side)
		local where = spot(k, l)
		k:paw(l, at - 0.2, at + 0.2, { { at - 0.08, function(now: number): Vector3
			return where(now) + V3(0, 0.36 * k.len, 0.05 * k.len)
		end, -0.6 }, { at, where, 0, hit = true }, { at + 0.05, where, 0 } })
		o.hit(at, at + 0.06, if i > 2 then 0.7 else 0.5)
		k:pose(at - 0.1, at, at + 0.03, at + 0.18, { neck = -0.12, look = 0.12 * side, ears = 0.4, tilt = 0.12 * side })
	end
	local up = a + beats[#beats] + 0.2
	k:rear(up, up + 0.32, up + 0.75, 0.6)
	local hit = up + 0.75
	for _, q in { d, -d } do
		k:paw(k:front(q), hit - 0.02, hit + 0.6, { { hit, spot(k, k:front(q)), 0 }, { hit + 0.3, spot(k, k:front(q)), 0 } })
	end
	o.hit(hit, hit + 0.35, 1)
	k:cue(hit, "thud", 0.6)
	k:pose(hit + 0.02, hit + 0.12, hit + 0.3, hit + 0.55, { lift = -0.06, neck = 0.2, tail = 0.9, ears = 0.6 })
	return home(k, hit + 0.62)
end
-- Тяжёлые: поставил всю ногу, плитка ушла вниз, и её пружина подбросила ему ногу. Второй ногой уже наваливается всерьёз.
function SCENE.heavy(k, o, t)
	local d = k.dir
	local a = back(k, t)
	local hit = a + 0.55
	local l = k:front(d)
	local where = spot(k, l)
	k:paw(l, a, hit + 1, { { hit - 0.14, function(now: number): Vector3
		return where(now) + V3(0, 0.4 * k.len, 0)
	end, -0.4 }, { hit, where, 0, hit = true }, { hit + 0.3, where, 0 }, { hit + 0.46, function(now: number): Vector3
		return where(now) + V3(0, 0.75 * k.len, -0.2 * k.len)
	end, -0.9 }, { hit + 0.72, function(now: number): Vector3
		return k:home(l, now) + V3(0, 0.3 * k.len, 0)
	end, -0.3 } })
	o.hit(hit, hit + 0.32, 0.9)
	k:cue(hit, "thud", 0.6)
	k:pose(hit, hit + 0.08, hit + 0.26, hit + 0.36, { neck = -0.16, lift = -0.04, roll = 0.06 * d })
	k:pose(hit + 0.32, hit + 0.46, hit + 0.62, hit + 1, { neck = 0.24, ears = 1, roll = -0.1 * d, jaw = -0.5, tail = 0.8, pitch = 0.06 })
	local two = hit + 1.5
	local held = 0.9 + min(k.extra, 1.6)
	stomp(k, o, two, -d, held, 1, 0.5 * k.len)
	for q = two + 0.9, two + held - 0.2, 0.5 do -- пружинит на ней всем весом
		k:pose(q - 0.2, q, q + 0.05, q + 0.25, { lift = -0.05, neck = -0.12, roll = -0.06 * d, ears = 0.4 })
		o.hit(q, q + 0.2, 1)
	end
	k:cue(two, "thud", 0.9)
	k:pose(two - 0.35, two - 0.1, two - 0.05, two + 0.05, { neck = 0.16, roll = 0.08 * d })
	k:pose(two, two + 0.15, two + held - 0.1, two + held + 0.25, { neck = -0.05, roll = -0.09 * d, lift = -0.05, ears = 0.6, tail = 0.7 })
	k:pose(two + 0.3, two + 0.5, two + 0.8, two + 1.1, { neck = 0.36, jaw = -0.6 })
	k:cue(two + 0.45, if k.s == "frost_mammoth" then "trumpet" else "yip", 0.7)
	return home(k, two + held + 0.35)
end
-- Рукастые: хлопнул ладонью, посмотрел на неё, посмотрел на след. Подходит! И двумя.
function SCENE.hand(k, o, t)
	if k.s == "prism_mantis" then -- рак-богомол боксирует: левой, правой, след вспыхивает от каждого удара
		return box(k, o, t)
	end
	local d = k.dir
	local a = back(k, t)
	local hit = a + 0.5
	local l = k:front(d)
	local where = spot(k, l)
	local function palm(now: number): Vector3 -- ладонь перед лицом
		return k.path(now).at * V3(0.5 * l.a.X, 0.8 * k.len + 0.1 * sin(6 * now), l.a.Z - 0.35 * k.len)
	end
	k:paw(l, a, hit + 1.35, { { hit - 0.14, function(now: number): Vector3
		return where(now) + V3(0, 0.5 * k.len, 0)
	end, -0.5 }, { hit, where, 0, hit = true }, { hit + 0.28, where, 0 }, { hit + 0.55, palm, 1.1 }, { hit + 1.05, palm, 1.1 } })
	o.hit(hit, hit + 0.3, 0.8)
	k:cue(hit, "thud", 0.4)
	k:pose(hit - 0.1, hit, hit + 0.26, hit + 0.4, { pitch = -0.16, neck = -0.2, lift = -0.05 })
	k:pose(hit + 0.4, hit + 0.58, hit + 0.75, hit + 0.9, { neck = 0.02, look = 0.35 * d, tilt = 0.35 * d, ears = 0.5 })
	k:pose(hit + 0.8, hit + 0.95, hit + 1.1, hit + 1.3, { neck = -0.32, look = -0.1 * d, tilt = -0.2 * d })
	local up = hit + 1.3
	k:rear(up, up + 0.32, up + 0.62, 0.45)
	local two = up + 0.62
	for _, q in { d, -d } do
		k:paw(k:front(q), two - 0.02, two + 0.7, { { two, spot(k, k:front(q)), 0 }, { two + 0.4, spot(k, k:front(q)), 0 } })
	end
	o.hit(two, two + 0.45, 1)
	k:cue(two, "thud", 0.8)
	k:pose(two + 0.02, two + 0.14, two + 0.4, two + 0.7, { lift = -0.08, neck = 0.26, jaw = -0.5, ears = 0.6 })
	local on = two + 0.7
	for i = 0, math.floor(k.extra / 0.42) - 1 do -- и ладушки: левой, правой
		stomp(k, o, on + 0.3 + 0.42 * i, if i % 2 == 0 then d else -d, 0.12, 0.7, 0.55 * k.len)
		k:pose(on + 0.1 + 0.42 * i, on + 0.28 + 0.42 * i, on + 0.36 + 0.42 * i, on + 0.52 + 0.42 * i, { roll = 0.08 * (if i % 2 == 0 then -d else d), tilt = 0.25 * (if i % 2 == 0 then d else -d), neck = -0.12, jaw = -0.4 })
	end
	return home(k, on + 0.05 + 0.42 * math.floor(k.extra / 0.42))
end
-- Птицы: боком глаз, топ одной ногой, клюнул след, он звякнул, крылья врозь.
function SCENE.bird(k, o, t)
	local d = k.dir
	local a = back(k, t, 0.35 * k.len)
	stomp(k, o, a + 0.45, d, 0.35, 0.7, 0.7 * k.len)
	k:pose(a, a + 0.25, a + 0.5, a + 0.8, { neck = 0.12, tilt = 0.4 * d, spread = 0.6, beat = 0.4 })
	local e
	if k.s == "phoenix" then -- хохол тяжёлый, до снега не клюёт: отбивает след ногами, раскрывая крылья
		local n = 4 + math.floor(k.extra / 0.42)
		for i = 1, n do
			local at = a + 0.95 + 0.42 * i
			local side = if i % 2 == 0 then d else -d
			stomp(k, o, at, side, 0.1, min(1, 0.5 + 0.12 * i), 0.7 * k.len)
			k:pose(at - 0.2, at - 0.03, at + 0.05, at + 0.22, { roll = 0.08 * side, tilt = 0.3 * side, spread = min(1.2, 0.4 + 0.15 * i), beat = 0.5, tail = 0.6 })
		end
		e = a + 0.95 + 0.42 * n + 0.2
	else
		e = peck(k, o, away(k, a + 1.2) + 0.35, 3 + math.floor(k.extra / 0.38)) + 0.25
	end
	k:pose(e, e + 0.2, e + 0.6, e + 0.9, { spread = 1.4, beat = 1, neck = 0.3, chest = 0.1, jaw = -0.5, tail = 0.8 })
	k:cue(e + 0.15, "gust", 0.4)
	return home(k, e + 0.55, 1.1 + 0.06 * k.h)
end
-- Прыгуны: стоит прямо на ней и скачет, раз от разу выше. Последний раз с оборотом.
function SCENE.hop(k, o, t)
	k:wait(t)
	local at = t + 0.02
	local keep = k.body.sink
	local n = 4 + math.floor(k.extra / 0.62)
	local yaw = 0
	for i = 1, n do
		k.body.sink = if i == 1 then keep else 0.13
		yaw += if i == n then 2 * pi * k.dir else 0
		local land = k:leap(at, 0, 0, 0, (if i == n then 2.7 else 0.5 + 0.55 * (1 + (i - 1) % 4)) + 0.03 * k.h, yaw)
		o.hit(land, land + 0.12, 0.35 + 0.2 * min(i, 4))
		k:cue(land, "thud", 0.2 + 0.06 * min(i, 4))
		k:pose(land - 0.36, land - 0.22, land - 0.1, land + 0.1, { ears = 0.9, arms = 0.9, tail = 0.7, neck = -0.12 })
		at = land + 0.02
	end
	k.body.sink = keep
	k:pose(at, at + 0.15, at + 0.4, at + 0.65, { ears = 0.6, neck = 0.2, tilt = 0.25 * k.dir, tail = 0.8, lift = -0.05 })
	return at + 0.6
end
-- Низкие: принюхался, лёг, подбородок на след. Светится, щекотно, хвост ходит.
function SCENE.low(k, o, t)
	local a = back(k, t, 0.5 * k.len)
	local down = a + 0.5
	local up = down + 1.2 + k.extra
	Lie.flop(k, a + 0.1, down, up, up + 0.45)
	k:touch("chin", a + 0.1, down, up, up + 0.3, function(): Vector3
		return k:at(0, HIGH + 0.06, 0)
	end, 0.9)
	k:pose(a, a + 0.25, down, down + 0.3, { neck = -0.15, ears = 0.4 })
	o.hit(down, up + 0.05, 0.9)
	k:cue(down, "thud", 0.35)
	k:curve(down, up, "whip", function(now: number): number
		return 0.9 * sin(12 * (now - down)) * hill(now, down, down + 0.2, up - 0.2, up)
	end)
	k:curve(down, up, "tail", function(now: number): number
		return 0.6 * hill(now, down, down + 0.2, up - 0.2, up)
	end)
	k:curve(down + 0.2, up, "roll", function(now: number): number
		return 0.05 * sin(18 * (now - down)) * hill(now, down + 0.2, down + 0.4, up - 0.2, up)
	end)
	for q = down + 0.4, up - 0.2, 0.4 do
		Touch.burst(k, q, k:at(0, HIGH + 0.3, 0), "note", 2, 1)
	end
	return home(k, up + 0.5)
end
-- Парящие: клюёт след носом с лёта, каждый раз с другой стороны, на третий взлетает винтом.
local function float(k: any, o: any, t: number): number
	local d = k.dir
	k:wait(t)
	local tent = k.kind == "tent"
	-- Наклонился на dip: где окажется самая нижняя точка морды, та и тронет след.
	local dip = if tent or k.big and (k.s == "star_anomalocaris" or k.s == "crystal_dragon" or k.s == "astral_leviathan") then 0.18 else 0.42
	local point, low, reach = "nose", 1e9, 0
	for _, name in { "nose", "chin" } do
		local p = k:tip(name)
		local y = p.Y * math.cos(dip) + p.Z * sin(dip)
		if k:has(name) and y < low then
			point, low, reach = name, y, max(0.8, -p.Z * math.cos(dip) + p.Y * sin(dip))
		end
	end
	local down = if k.big then (if k.s == "crystal_dragon" or k.s == "star_anomalocaris" then 2.6 elseif tent or k.s == "astral_leviathan" then 2 else 0.4) - Touch.keel(k, -dip) else clamp(HIGH - low, -0.35 * k.h, 2)
	local at, old = t, 0
	local n = 3 + math.floor(k.extra / 0.62)
	for i = 0, n - 1 do
		local yaw = 2.1 * d * i / (n - 1)
		local p = A(0, yaw, 0) * V3(0, 0, reach + 0.1)
		if not Kit.free(k.info, p.X, p.Z, yaw) then -- с этой стороны тесно: с прежней
			yaw, p = old, A(0, old, 0) * V3(0, 0, reach + 0.1)
		end
		old = yaw
		local hit = at + (if i == 0 then max(0.75, reach / k.body.speed + 0.35) else 0.62)
		local bow = math.sin(pi * i / 2)
		k:glide(hit, p.X, down, p.Z, yaw)
		if k.big or tent or k.s == "star_anomalocaris" or k.s == "toxic_angler" then -- мордой до снега не достать: дунул, след вспыхнул
			k:cue(hit - 0.04, "gust", 0.8)
			k:pose(hit - 0.3, hit - 0.12, hit - 0.08, hit, { chest = 0.08, neck = 0.1, jaw = -0.2 })
			k:pose(hit - 0.08, hit, hit + 0.12, hit + 0.26, { chest = -0.06, neck = -0.08, jaw = if k.s == "astral_leviathan" then -0.5 else -1 })
			Touch.burst(k, hit, k:at(0, HIGH + 0.3, 0), "snow", 9, 2)
		else
			k:touch(point, hit - 0.35, hit, hit + 0.04, hit + 0.28, spot(k), 1.4)
		end
		k:pose(hit - 0.3, hit - 0.02, hit + 0.03, hit + 0.25, { pitch = -dip, tail = if k.big then -0.2 else 0.6, beat = 0.5, roll = 0.12 * d * bow })
		o.hit(hit, hit + 0.07, min(1, 0.5 + 0.25 * i))
		local b = p * 1.12
		k:glide(hit + 0.24, b.X, max(0.8, down + 0.8), b.Z, yaw)
		at = hit + 0.2
	end
	local yaw = 2.1 * d
	k:glide(at + 0.6, 0, 2 + 0.05 * k.h, 0, yaw + 0.7 * (2 * pi * d - yaw))
	k:pose(at + 0.05, at + 0.3, at + 0.6, at + 1, { pitch = 0.3, spread = 1.2, beat = 1, arms = 1, tail = 0.5 })
	k:cue(at + 0.2, "gust", 0.4)
	k:glide(at + 1.25, 0, 0, 0, 2 * pi * d)
	Touch.aloft(k, t + 0.1, at + 0.2)
	return at + 1.25
end
-- Большой: наступил, и плитки нет. Заглянул под одну лапу, под другую, поднял ту самую: вот она, светится!
local function lost(k: any, o: any, t: number): number
	local d = k.dir
	local a = back(k, t, 0.1 * k.len)
	local hit = a + 0.55
	local one, two = k:front(d), k:front(-d)
	if not one then
		return SCENE.hand(k, o, t)
	end
	local where = spot(k, one)
	local more = if k.extra > 0.8 then min(k.extra, 1.3) else 0
	local open = hit + 1.75 + more
	k:paw(one, a, open + 0.1, { { hit - 0.14, function(now: number): Vector3
		return where(now) + V3(0, 0.6 * k.len, 0)
	end, -0.5 }, { hit, where, 0, hit = true }, { open, where, 0 } })
	o.hit(hit, open + 0.12, 1, true)
	o.hit(open + 0.14, open + 0.3, 1)
	k:cue(hit, "thud", 0.9)
	k:snow(hit, V3(0, 0.2, 0), 1 + 0.08 * k.h, 0.8)
	k:pose(a + 0.1, hit - 0.16, hit - 0.1, hit, { roll = 0.14 * d, neck = 0.15 })
	-- Припал к снегу, как щенок перед игрой: зад вверх, заглядывает под одну лапу, под другую.
	local bow = if k.kind == "hand" then -0.3 elseif k.s == "grove_tortoise" then -0.1 else -0.24 -- у черепахи под панцирем коленям некуда деться
	k:pose(hit + 0.05, hit + 0.35, open - 0.3, open, { pitch = bow, tail = 1, ears = 0.6, lift = -0.05 })
	k:pose(hit + 0.1, hit + 0.38, hit + 0.62, hit + 0.86, { look = 0.8 * d, tilt = 0.5 * d, roll = 0.16 * d, shift = 0.05 * d })
	local see = hit + 1.05
	k:pose(see - 0.25, see, see + 0.3, see + 0.55, { look = -0.8 * d, tilt = -0.5 * d, roll = -0.2 * d, shift = -0.06 * d })
	k:paw(two, see - 0.25, see + 0.55, { { see, function(now: number): Vector3
		return k:home(two, now) + V3(0.5 * two.side * k.len, 0.75 * k.len, 0)
	end, -0.7 }, { see + 0.28, function(now: number): Vector3
		return k:home(two, now) + V3(0.5 * two.side * k.len, 0.75 * k.len, 0)
	end, -0.7 } })
	if more > 0 then -- и ещё раз под первую, носом к самому снегу
		local w = see + 0.9
		k:pose(w - 0.25, w + 0.05, w + more - 0.35, w + more - 0.05, { look = 0.8 * d, tilt = 0.6 * d, roll = 0.2 * d, shift = 0.06 * d, neck = -0.2 })
	end
	-- Вскочил на дыбы: вот она! Топнул рядом от радости.
	local land = open + 0.95
	k:rear(open, open + 0.36, land, if k.kind == "heavy" then 0.45 elseif k.kind == "hand" then 0.85 else 0.65)
	k:pose(open + 0.1, open + 0.3, open + 0.7, land, { ears = 1, jaw = -0.6, arms = 1.4, spread = 1.2, tail = 0.8 })
	k:cue(open + 0.2, if k.s == "frost_mammoth" then "trumpet" else "yip", 0.8)
	k:cue(land, "thud", 1.1)
	k:snow(land, V3(0, 0.2, 0), 1.4 + 0.1 * k.h, 1)
	o.hit(land, land + 0.2, 1)
	local e = land + 0.12
	k:pose(e - 0.1, e + 0.15, e + 0.4, e + 0.7, { neck = 0.32, chest = 0.08, tail = 1, ears = 0.6 })
	return home(k, e + 0.15)
end
-- Шутка: жмёт раз, жмёт два, не горит. Махнул лапой, сел, и под ним как вспыхнет.
local function stubborn(k: any, o: any, t: number): number
	local d = k.dir
	local a = back(k, t)
	stomp(k, o, a + 0.4, d, 0.12, 0.5, nil, true)
	stomp(k, o, a + 0.95, -d, 0.15, 0.7, 0.5 * k.len, true)
	k:pose(a + 1.1, a + 1.3, a + 1.45, a + 1.65, { neck = 0.2, look = 0.6 * d, ears = -0.6, tilt = 0.3 * d })
	local s = k:last()
	-- Садится задом на плитку: место тела впереди неё.
	local go = k:go(a + 1.35, 0, k:at(0, 0, 0).Z - k.foot.mid - 0.2, 0, 1.1)
	local _ = s
	local down = go + 0.32
	local up = down + 1 + min(k.extra, 1)
	Lie.rump(k, go, down, up, up + 0.4, 0.75)
	o.hit(down, up, 1)
	k:cue(down, "thud", 0.5)
	k:pose(down, down + 0.1, down + 0.35, down + 0.6, { neck = 0.3, ears = 1, jaw = -0.6, tail = 0.9, arms = 0.8 })
	k:pose(down + 0.4, down + 0.6, up, up + 0.3, { neck = -0.2, look = 0.8 * d, tilt = 0.3 * d })
	return home(k, up + 0.42)
end
-- Китоглав: навис и смотрит в упор, поднял ступню, сверил, медленно опустил. Подошло. Кланяется и щёлкает клювом, след отвечает.
local function inspector(k: any, o: any): number
	local d = k.dir
	k:look(0, "thing", 0.9)
	k:pose(0.1, 0.45, 0.9, 1.2, { neck = -0.2, tilt = 0.4 * d, spread = 0.3 })
	local a = back(k, 0.65, 0.3 * k.len)
	k:pose(a, a + 0.35, a + 0.6, a + 0.85, { pitch = -0.25, neck = -0.25, tilt = -0.4 * d, tail = 0.4 })
	local function measure(at: number, side: number): number -- ступня над следом, взгляд вниз, топ
		local l = k:front(side)
		local where = spot(k, l)
		local hit = at + 1.1
		k:paw(l, at, hit + 0.75, { { at + 0.35, function(now: number): Vector3
			return where(now) + V3(0, 0.55 * k.len, 0)
		end, 0.2 }, { at + 0.85, function(now: number): Vector3
			return where(now) + V3(0.12 * sin(8 * now), 0.28 * k.len, 0)
		end, 0 }, { hit, where, 0 }, { hit + 0.45, where, 0 } })
		k:pose(at + 0.2, at + 0.5, hit, hit + 0.2, { neck = -0.26, tilt = 0.35 * side, roll = -0.06 * side })
		k:pose(hit, hit + 0.12, hit + 0.35, hit + 0.6, { neck = 0.24, tilt = 0, jaw = -0.4, tail = 0.5 })
		o.hit(hit, hit + 0.5, 0.8)
		return hit + 0.8
	end
	local b = measure(a + 0.45, d)
	local c = measure(b, -d)
	-- Поклон с щёлканьем.
	local n = 3 + math.floor(k.extra / 0.62)
	for i = 0, n - 1 do
		local q = c + 0.62 * i
		k:pose(q, q + 0.22, q + 0.38, q + 0.6, { pitch = -0.36, neck = -0.3, spread = 0.7 + 0.2 * min(i, 3), tail = 0.6 })
		k:curve(q + 0.15, q + 0.5, "jaw", function(now: number): number
			return -0.5 * abs(sin(22 * (now - q)))
		end)
		for j = 0, 2 do
			k:cue(q + 0.18 + 0.1 * j, "peck", 0.6)
		end
		local hit = q + 0.3
		k:touch("nose", q, hit, hit + 0.06, q + 0.55, spot(k), 1.2)
		o.hit(hit, hit + 0.08, min(1, 0.5 + 0.2 * i))
	end
	local e = c + 0.62 * n + 0.04
	k:pose(e, e + 0.22, e + 0.6, e + 0.9, { spread = 1.5, beat = 1, neck = 0.3, chest = 0.1, tail = 0.8 })
	k:cue(e + 0.15, "gust", 0.5)
	return home(k, e + 0.6, 1.4 + 0.06 * k.h)
end

return {
	tile = Bow.hurry(Lanes.fit(function(k: any): any
		k.straight = true
		local o = plate(k)
		local fan = k.fan and k.s == "moss_shoebill"
		local stop
		if fan then
			stop = inspector(k, o)
		else
			local t = min(0.35, k:notice(true) * 0.4)
			if k.air then
				stop = float(k, o, t)
			elseif k.big and k.kind ~= "hop" and #k.legs > 2 then
				stop = lost(k, o, t)
			elseif k.joke and (k.kind == "paw" or k.kind == "heavy" or k.kind == "hoof") then
				stop = stubborn(k, o, t)
			else
				stop = (SCENE[k.kind] or SCENE.paw)(k, o, t)
			end
		end
		Touch.guard(k)
		Lanes.finish(k, stop)
		return Bow.done(k)
	end)),
}
