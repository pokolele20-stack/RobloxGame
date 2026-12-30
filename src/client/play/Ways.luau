--!strict
-- Повадки девяти тел, общие для многих вещей: как кто ловит еду, радуется, пугается, отряхивается и греется. Сцены вещей собираются из них и из касаний (Craft).
--   Ways.catch(k, b, { at = h, from = место, kind = "bagel", ... })   еда вылетела в секунду h, зверь поймал её по-своему и проглотил. Возвращает, когда свободен
--   Ways.joy(k, a, z)          радуется на месте с a по z
--   Ways.start(k, t, power)    отпрянул
--   Ways.shed(k, b, t, look)   конец сцены: отряхнулся, look летит во все стороны
--   Ways.fed(k, b, t, chews)   конец сцены: дожевал
local Bow = require(script.Parent.Bow)
local Craft = require(script.Parent.Craft)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local Doll = require(script.Parent.Doll)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, clamp, floor, abs = math.pi, math.min, math.max, math.sin, math.cos, math.clamp, math.floor, math.abs
local ease, hill = Kit.ease, Kit.hill
local Ways = {}

---------------------------------------------------------------------------
-- Конец сцены
---------------------------------------------------------------------------
function Ways.fed(k: any, _: any, t: number, chews: number?): any
	k:pose(t, t + 0.2, t + 0.5, t + 0.9, { ears = 0.4, tail = 0.3, neck = 0.06 })
	local home = Craft.back(k, t + 0.1)
	local free = Bits.chew(k, t, clamp(floor((k.long - t - 0.95) / (0.24 + 0.006 * k.h)), 1, chews or 3))
	k:finish(max(free, home))
	return Bow.done(k)
end
function Ways.shed(k: any, b: any, t: number, look: string?): any
	k:finish(max(t, Craft.back(k, t - 0.3)))
	if look then
		b:spray(t + 0.1, t + 0.7, 0.13, function()
			return b:tip("back")
		end, 6, look, { spread = 80 })
	end
	return Bow.done(k)
end

---------------------------------------------------------------------------
-- Чувства
---------------------------------------------------------------------------
-- Отпрянул: голова назад и вверх, уши прижаты.
function Ways.start(k: any, t: number, power: number?)
	local p = power or 1
	k:pose(t, t + 0.1, t + 0.28, t + 0.65, { neck = 0.2 * p, head = -0.06 * p, slide = 0.045 * p, ears = -0.9 * p, tail = -0.3 * p, beat = 0.35 * p, arms = if k.s == "yeti_king" then 0 else 0.5 * p, lift = -0.015 * p })
end
local function wave(k: any, a: number, z: number, name: string, amp: number, w: number)
	k:curve(a, z + 0.3, name, function(t: number): number
		return amp * sin((t - a) * w) * hill(t, a, a + 0.25, z, z + 0.3)
	end)
end
local JOY: { [string]: (any, number, number) -> () } = {
	hop = function(k, a, z) -- притопывает, уши в такт
		k:pose(a, a + 0.2, z, z + 0.3, { arms = 0.7, neck = 0.1 })
		wave(k, a, z, "ears", 0.32, 11)
		wave(k, a, z, "tilt", 0.22, 7.5)
	end,
	paw = function(k, a, z) -- виляет всем задом
		k:move("yard_wag", a, z - a + 0.2, 1.1)
		k:pose(a, a + 0.2, z, z + 0.3, { neck = 0.12, jaw = -0.25, ears = 0.4 })
	end,
	hoof = function(k, a, z) -- голова гордо, топает
		k:pose(a, a + 0.25, z, z + 0.3, { neck = 0.18, chest = 0.06, tail = 0.4, ears = 0.4 })
		k:move("yard_wag", a, z - a + 0.2, 0.5)
		wave(k, a, z, "tilt", 0.12, 8)
	end,
	heavy = function(k, a, z) -- раскачивается с ноги на ногу
		wave(k, a, z, "roll", if k.s == "yeti_king" then 0.02 else 0.045, 7)
		wave(k, a, z, "ears", 0.6, 14)
		k:pose(a, a + 0.25, z, z + 0.3, { neck = 0.08, tail = 0.3 })
	end,
	low = function(k, a, z) -- ползком на месте, хвост метёт
		k:pose(a, a + 0.2, z, z + 0.3, { lift = -0.05, neck = 0.12, jaw = -0.25 })
		wave(k, a, z, "tail", 0.4, 13)
		wave(k, a, z, "tilt", 0.2, 6.5)
	end,
	hand = function(k, a, z) -- машет руками
		k:pose(a, a + 0.25, z, z + 0.3, { neck = 0.12, tail = 0.3 })
		k:curve(a, z + 0.3, "arms", function(t: number): number
			return (0.6 + 0.35 * sin((t - a) * 11)) * hill(t, a, a + 0.25, z, z + 0.3)
		end)
	end,
	bird = function(k, a, z) -- хлопает
		k:pose(a, a + 0.2, z, z + 0.3, { spread = 0.8, neck = 0.14 })
		k:curve(a, z + 0.3, "beat", function(t: number): number
			return (0.28 + 0.28 * sin((t - a) * 16)) * hill(t, a, a + 0.2, z, z + 0.3)
		end)
	end,
	fly = function(k, a, z) -- качается волной
		wave(k, a, z, "roll", 0.2, 6)
		wave(k, a, z, "pitch", 0.06, 8)
		k:pose(a, a + 0.25, z, z + 0.4, { spread = 0.6, tail = 0.4 })
	end,
	tent = function(k, a, z)
		wave(k, a, z, "roll", 0.13, 7)
		k:pose(a, a + 0.3, z, z + 0.4, { spread = 0.9, neck = 0.1 })
	end,
}
-- Крупному одних ушей мало, со стороны он просто стоит: всем телом с боку на бок, парящий вверх-вниз.
local function bulk(k: any, a: number, z: number, w: number)
	if k.big or k.air then
		wave(k, a, z, "neck", 0.1, w)
		if k.air or #k.legs == 0 then -- парящий поднимается и опускается обратно, ниже своего места не идёт: внизу снег
			k:curve(a, z + 0.3, "lift", function(t: number): number
				return 0.03 * (1 - math.cos((t - a) * w)) * hill(t, a, a + 0.25, z, z + 0.3)
			end)
		else
			wave(k, a, z, "shift", 0.032, w)
		end
	end
end
function Ways.joy(k: any, a: number, z: number)
	bulk(k, a, z, 7)
	local joy = if k.s == "yeti_king" then JOY.heavy else JOY[k.kind] or JOY.paw -- йети стоит на руках
	joy(k, a, z)
end
-- Дело кончилось раньше срока: чем занять остаток с a по z. У каждой вещи своё, потом радуется по-своему.
local function sniff(k: any, a: number, z: number) -- понюхал вещь ещё раз
	k:look(a, "thing", 0.7)
	k:pose(a, a + 0.25, z - 0.25, z, { neck = -0.12, slide = -0.02, ears = 0.5 })
	k:curve(a + 0.2, z - 0.15, "head", function(t: number): number
		return 0.045 * sin(20 * (t - a)) * hill(t, a + 0.2, a + 0.35, z - 0.35, z - 0.15)
	end)
end
local MORE: { [string]: (any, any, number, number) -> () } = {
	bowl = function(k, b, a, z) -- облизнулся и обнюхал край: ещё есть?
		wave(k, a + 0.2, z - 0.3, "look", 0.22, 4.5)
		b:lick(a, a + 0.45)
		sniff(k, a + 0.3, z)
	end,
	shower = function(k, b, a, z) -- вода ещё в шерсти
		Craft.wring(k, a, z - 0.1, 0.8)
		b:spray(a + 0.1, z - 0.3, 0.1, function()
			return b:tip("back")
		end, 5, "water", { spread = 80 })
	end,
	stove = function(k, b, a, z) -- внутри тепло: выдохнул пар и млеет
		wave(k, a, z - 0.3, "neck", 0.12, 5)
		k:pose(a, a + 0.3, z - 0.3, z, { neck = 0.14, shut = 0.9, jaw = -0.28, ears = 0.3, chest = 0.04 })
		b:spray(a + 0.25, z - 0.35, 0.12, function()
			return b:bite()
		end, 2, "steam", { size = 0.8 + 0.02 * k.h, speed = 6, spread = 20, gravity = 0 })
	end,
	pond = function(k, b, a, z) -- капли с носа
		wave(k, a, z - 0.35, "look", 0.16, 17)
		k:pose(a, a + 0.12, z - 0.3, z, { shut = 1, ears = -0.5, neck = 0.05 })
		b:spray(a + 0.05, z - 0.4, 0.08, function()
			return b:tip("nose")
		end, 3, "water", { spread = 90, speed = 9 })
	end,
	lantern = function(k, _, a, z) -- водит глазами за зайчиком
		k:look(a, "", 0)
		wave(k, a, z - 0.3, "look", 0.3, 5)
		k:pose(a, a + 0.2, z - 0.25, z, { neck = -0.08, ears = 0.7, tail = 0.4 })
	end,
	fire = function(k, _, a, z) -- греется, жмурится
		wave(k, a, z - 0.3, "roll", 0.045, 5)
		wave(k, a + 0.1, z - 0.3, "neck", 0.13, 5)
		k:pose(a, a + 0.3, z - 0.3, z, { shut = 1, neck = 0.1, chest = 0.05, ears = 0.3, tail = 0.2 })
	end,
	fir = function(k, b, a, z) -- снег с ушей
		Craft.wring(k, a, z - 0.1, 0.7)
		b:spray(a + 0.1, z - 0.3, 0.12, function()
			return b:tip("brow")
		end, 4, "snow", { spread = 90 })
	end,
	fish = function(k, b, a, z) -- облизнулся и сглотнул
		b:lick(a, a + 0.5)
		wave(k, a + 0.3, z - 0.3, "neck", 0.16, 7)
		k:pose(a + 0.35, a + 0.5, a + 0.6, z, { neck = 0.12, head = -0.08, shut = 1, ears = 0.4 })
	end,
	fountain = function(k, _, a, z) -- голову набок: ещё плюнешь?
		k:look(a, "thing", 0.7)
		local mid = (a + z) / 2
		wave(k, a, z - 0.3, "look", 0.2, 5)
		k:pose(a, a + 0.15, mid - 0.1, mid + 0.05, { tilt = 0.26 * k.dir, ears = 0.7 })
		k:pose(mid - 0.05, mid + 0.1, z - 0.2, z, { tilt = -0.26 * k.dir, ears = 0.7 })
	end,
	bush = function(k, _, a, z) -- принюхивается: где-то ещё ягода
		wave(k, a, z - 0.3, "look", 0.26, 5)
		sniff(k, a, z)
	end,
	pup = function(k, _, a, z) -- зовёт играть дальше
		k:look(a, "thing", 0.7)
		k:pose(a, a + 0.18, z - 0.3, z, { pitch = if k.air or #k.legs == 0 then -0.1 else -0.16, hinge = -1, lift = -0.03, neck = 0.14, tail = 0.6, ears = 0.6 })
		wave(k, a + 0.1, z - 0.35, "tail", 0.4, 13)
	end,
	cactus = function(k, _, a, z) -- нос ещё чешется
		if k.kind == "low" then -- ящеры здороваются отжиманиями: он вниз, кактус вверх
			k:look(a, "thing", 0.8)
			k:curve(a, z + 0.3, "lift", function(t: number): number
				return 0.055 * sin((t - a - 0.45) * 2 * pi / 0.575 - pi / 2) * hill(t, a, a + 0.25, z, z + 0.3)
			end)
			k:curve(a, z + 0.3, "neck", function(t: number): number
				return (0.1 + 0.16 * sin((t - a - 0.45) * 2 * pi / 0.575 - pi / 2)) * hill(t, a, a + 0.25, z, z + 0.3)
			end)
			k:pose(a, a + 0.2, z - 0.2, z + 0.1, { tail = 0.6, ears = 0.4 })
			return
		end
		wave(k, a, z - 0.3, "head", 0.06, 19)
		k:pose(a, a + 0.15, z - 0.25, z, { shut = 0.8, ears = -0.4, tilt = 0.18 * k.dir, neck = -0.05 })
	end,
}
-- Чем вещь подзывает, пока зверь присматривается: откуда (оси вещи), что летит, звук. У куста, щенка, кактуса и фонтана это их собственный шорох.
local CALL: { [string]: { any } } = {
	bowl = { V3(0, 3.2, 0), "steam", "gust", { size = 1.5, spread = 40 } }, -- похлёбка дохнула паром
	shower = { V3(0, 6.7, -2.6), "water", "spout", { size = 1.3, speed = 5, spread = 30 } }, -- капнул
	stove = { V3(0, 8.9, 0), "steam", "tok", { size = 1.7, spread = 30 } }, -- пыхнула трубой
	pond = { V3(1.2, 0.6, 0.8), "water", "spout", { size = 1.3, speed = 17, spread = 40 } }, -- булькнуло
	lantern = { V3(0, 7.75, -0.14), "spark", "tok", { speed = 9, spread = 130 } }, -- мигнул
	fire = { V3(0, 2.6, 0), "spark", "peck", { speed = 19 } }, -- стрельнул искрой
	fir = { V3(0, 8.6, 0), "snow", "leaves", { size = 1.2, speed = 6, spread = 120 } }, -- сронила снег
	fountain = { V3(0, 6.25, -1.15), "water", "spout", { size = 1, speed = 13 } }, -- икнул каплей
	fish = { V3(0.027, 2, 0), "water", "leaves", { size = 0.8, speed = 4, spread = 30 } }, -- капнуло с рыбы
}
local function puff(k: any, b: any, q: { any }, t: number)
	k:cue(t, q[3], 0.45)
	b:burst(t, k.thing * q[1], 9, q[2], q[4])
	b:burst(t + 0.12, k.thing * q[1], 6, q[2], q[4])
end
local function call(k: any, b: any)
	local id, lead = k.info.thing.id, k.lead or 0
	local q = CALL[id]
	if not q or id == "fountain" then -- фонтан икает сам, со своим телом
		return
	end
	local t = 0.34 - lead
	Doll.perk(k, t + 0.04)
	for i = 0, if lead > 1.3 then 1 else 0 do
		puff(k, b, q, t + i * min(1.15, lead - 0.4))
	end
end
function Ways.more(k: any, b: any)
	call(k, b)
	local q = CALL[k.info.thing.id]
	-- Сцена собрана: где дольше 1,3 с тишина, вещь пыхнула, капнула или стрельнула искрой, а зверь повёл ухом (Bow.done).
	k.fill = if q then function()
		local lead = k.lead or 0
		local list = { -lead, k.full - lead }
		for _, c in k.cuelist do
			if c[2] ~= "gust" and c[1] > -lead and c[1] < k.full - lead then
				table.insert(list, c[1])
			end
		end
		table.sort(list)
		for i = 2, #list do
			local a, gap = list[i - 1], list[i] - list[i - 1]
			local n = floor(gap / 1.3)
			for j = 1, n do
				local t = a + gap * j / (n + 1)
				puff(k, b, q, t)
				k:pose(t + 0.04, t + 0.12, t + 0.26, t + 0.5, { ears = 0.5, tail = 0.25, tilt = 0.06 * k.dir })
			end
		end
	end else nil
	local act = MORE[k.info.thing.id]
	if act then
		k.more = function(a: number, z: number)
			local mid = if z - a > 1.7 and not (k.fan and k.kind == "low") then a + 0.55 * (z - a) else z
			act(k, b, a, mid)
			if k.hop then -- и вещь не молчит, подпрыгивает
				local n = 0
				for t = a + 0.45, z - 0.7, 1.15 do
					k.hop(t, 0.8 + 0.5 * (n % 2), n % 2)
					n += 1
				end
			end
			bulk(k, a, mid - 0.3, 4.5)
			if mid < z then
				Ways.joy(k, mid - 0.15, z - 0.25)
			end
		end
	end
end
-- Мотает головой: стряхивает.
function Ways.no(k: any, a: number, z: number, amp: number?)
	wave(k, a, z - 0.2, "look", amp or 0.2, 16)
	k:pose(a, a + 0.12, z - 0.15, z + 0.1, { ears = -0.6, shut = 1 })
end

-- Набрал воздуха и дунул в секунду at туда, где target(t).
function Ways.blow(k: any, b: any, at: number, target: (number) -> Vector3)
	k:pose(at - 0.62, at - 0.16, at - 0.1, at + 0.02, { neck = 0.24, head = 0.1, chest = 0.05, slide = 0.05, lift = 0.012, ears = 0.4, shut = 0.6 })
	k:pose(at - 0.06, at + 0.1, at + 0.5, at + 0.78, { neck = -0.12, jaw = -0.35, slide = -0.05, ears = -0.5, tail = 0.2 })
	k:cue(at, "gust", 1.1)
	local from = if k:has("trunk") then "trunk" else nil
	b:spray(at, at + 0.45, 0.075, function(now: number)
		local p = if from then b:tip(from) else b:bite()
		return CFrame.lookAt(p, target(now)) * A(-pi / 2, 0, 0)
	end, 5, "steam", { speed = 20 + 0.5 * k.h, spread = 12, gravity = 0, size = 0.8 + 0.02 * k.h })
end

---------------------------------------------------------------------------
-- Поймал и съел
---------------------------------------------------------------------------
export type Food = { at: number, from: any, kind: string, color: string, size: number?, up: number?, look: string?, spin: boolean? }
local function food(k: any, f: Food): number
	return f.size or clamp(0.16 * k.h, 1, 2)
end
-- Летит из from прямо в пасть к секунде z.
local function gulp(k: any, b: any, f: Food, z: number, from: any?, a: number?, size: number?, up: number?)
	local go, start = a or f.at, from or f.from
	b:put(f.kind, size or food(k, f), f.color, function(t: number): (any, any)
		if t < go or t > z + 0.04 then
			return nil, nil
		end
		return CF(b:fly(start, function()
			return b:bite()
		end, go, z, up or f.up or 3 + 0.3 * k.h, t)) * A((t - go) * 8, (t - go) * 3, 0), nil
	end)
	k:pose(z - 0.3, z - 0.1, z - 0.03, z + 0.05, { jaw = -0.65 })
	k:cue(z, "chomp", 1)
	if f.look then
		b:burst(z, function()
			return b:bite()
		end, 5, f.look, { speed = 7 })
	end
end
Ways.gulp = gulp

local CATCH: { [string]: (any, any, Food) -> number } = {}
function CATCH.paw(k, b, f) -- на дыбы и пастью
	local z = f.at + 1.05
	gulp(k, b, f, z)
	k:rear(f.at + 0.45, z - 0.05, z + 0.5, 0.5)
	k:pose(z - 0.35, z - 0.05, z + 0.02, z + 0.3, { neck = 0.16, head = 0.2 })
	k:pose(z + 0.4, z + 0.52, z + 0.56, z + 0.85, { lift = -0.04, neck = -0.12, tail = 0.35 })
	k:cue(z + 0.5, "thud", 0.5)
	return z + 0.55
end
function CATCH.hoof(k, b, f) -- на лоб, балансирует, подкинул, проглотил
	local sit, toss = f.at + 0.8, f.at + 1.55
	local z = toss + 0.7
	local r = food(k, f) / 2
	local flat = if f.kind == "bagel" then 0.25 else 0.8
	local function brow(): Vector3
		return b:tip("brow") + V3(0, r * flat, 0)
	end
	b:put(f.kind, 2 * r, f.color, function(t: number): (any, any)
		if t < f.at or t > toss then
			return nil, nil
		elseif t < sit then
			return CF(b:fly(f.from, brow, f.at, sit, f.up or 2 + 0.25 * k.h, t)) * A((t - f.at) * 8 * (1 - ease((t - sit + 0.2) / 0.2)), 0, 0), nil
		end
		local u = (t - sit) * 9
		return CF(brow() + V3(0.12 * sin(u), 0, 0)) * A(0, (t - sit) * 6, -0.3 * sin(u)), nil
	end)
	k:pose(f.at + 0.3, sit - 0.05, sit, sit + 0.2, { neck = 0.2, head = 0.05 })
	k:pose(sit, sit + 0.08, sit + 0.1, sit + 0.35, { neck = -0.12, lift = -0.02, shut = 1 })
	for i = 0, 1 do
		local a, s = sit + 0.06 + i * 0.29, if i == 0 then k.dir else -k.dir
		k:pose(a, a + 0.15, a + 0.17, a + 0.36, { tilt = 0.3 * s, shift = 0.035 * s, roll = -0.09 * s, look = 0.14 * s, ears = 0.6, tail = 0.35, lift = -0.02 })
		Craft.step(k, a, s, 0.22)
	end
	k:pose(toss - 0.24, toss - 0.08, toss - 0.06, toss + 0.06, { neck = -0.22, lift = -0.03 })
	k:pose(toss - 0.04, toss + 0.1, z - 0.02, z + 0.3, { neck = 0.28, head = 0.2, pitch = 0.07, tail = 0.3 })
	gulp(k, b, f, z, brow, toss, 2 * r, 0.22 * k.h)
	return z + 0.1
end
function CATCH.heavy(k, b, f) -- хоботом или пастью, не сходя с места
	local z = f.at + 0.95
	if k:has("trunk") then
		local grab = z
		z = grab + 0.65
		local r = food(k, f)
		local spot = Craft.here(k) * V3(0, 0.95 * k.h, k:tip("nose").Z - 0.1 * k.h)
		b:put(f.kind, r, f.color, function(t: number): (any, any)
			if t < f.at or t > z then
				return nil, nil
			elseif t < grab then
				return CF(b:fly(f.from, function()
					return b:tip("trunk")
				end, f.at, grab, f.up or 3, t)) * A((t - f.at) * 7, 0, 0), nil
			end
			return b:tip("trunk"), nil
		end)
		k:touch("trunk", f.at + 0.25, grab - 0.08, grab + 0.05, z - 0.1, spot, 1.4)
		k:touch("trunk", grab + 0.1, z - 0.05, z + 0.05, z + 0.5, function()
			return b:bite()
		end, 1.5)
		k:pose(grab, z - 0.15, z, z + 0.2, { jaw = -0.5, neck = 0.1, ears = 0.6 })
		k:cue(grab, "peck", 0.5)
		k:cue(z, "chomp", 1)
		return z + 0.15
	end
	gulp(k, b, f, z)
	k:pose(f.at + 0.3, z - 0.15, z + 0.05, z + 0.35, { neck = 0.26, head = 0.22, ears = 0.4 })
	k:pose(z + 0.05, z + 0.2, z + 0.22, z + 0.5, { neck = -0.1, lift = -0.02, shut = 1 })
	return z + 0.25
end
function CATCH.low(k, b, f) -- языком на лету
	local hit, z = f.at + 0.75, f.at + 1.05
	local r = food(k, f)
	local spot = V3(0, 0, 0)
	local function place(t: number): Vector3
		return b:fly(f.from, function()
			return b:bite() + V3(0, 0.55 * k.h, -0.28 * k.h)
		end, f.at, hit, f.up or 3, t)
	end
	b:put(f.kind, r, f.color, function(t: number): (any, any)
		if t < f.at or t > z + 0.3 then
			return nil, nil
		elseif t < hit then
			spot = place(t)
			return CF(spot) * A((t - f.at) * 7, 0, 0), nil
		end
		return spot:Lerp(b:bite(), ease((t - hit) / (z - hit))), if t > z then max(0.05, 1 - (t - z) / 0.3) else 1
	end)
	b:rod(0.36, "FF7D9C", function(t: number): (Vector3?, Vector3?)
		if t < hit - 0.12 or t > z then
			return nil, nil
		end
		local bite = b:bite()
		local tip = if t < hit then place(hit) else spot
		return bite, bite:Lerp(tip, if t < hit then ease((t - hit + 0.12) / 0.12) else 1 - ease((t - hit) / (z - hit)))
	end)
	k:pose(f.at + 0.25, hit - 0.05, z, z + 0.2, { neck = 0.18, head = 0.2, jaw = -0.5 })
	k:pose(z - 0.02, z + 0.07, z + 0.1, z + 0.35, { neck = -0.12, slide = 0.03, tail = 0.4 })
	k:cue(hit, "peck", 0.7)
	k:cue(z, "chomp", 0.9)
	return z + 0.25
end
function CATCH.hand(k, b, f) -- поймал рукой, рассмотрел, отправил в рот
	local side = if k.dir > 0 then "armR" else "armL"
	if not k:has(side) then
		return CATCH.heavy(k, b, f)
	end
	local grab = f.at + 0.85
	local z = grab + 0.85
	local r = food(k, f)
	local high = Craft.here(k) * (k:tip("nose") + V3(0.12 * k.h * k.dir, 0.1 * k.h, -0.16 * k.h))
	local function palm(): Vector3
		return if k.s == "yeti_king" then b:frame(if k.dir > 0 then "ArmR2" else "ArmL2").Position + V3(0, 0.3, 0) else b:tip(side)
	end
	b:put(f.kind, r, f.color, function(t: number): (any, any)
		if t < f.at or t > z + 0.03 then
			return nil, nil
		elseif t < grab then
			return CF(b:fly(f.from, palm, f.at, grab, f.up or 3, t)) * A((t - f.at) * 7, 0, 0), nil
		end
		return palm(), 1 - 0.5 * ease((t - z + 0.12) / 0.12)
	end)
	Craft.hold(k, side, f.at + 0.2, grab - 0.06, z, z + 0.45, function(t: number): Vector3
		return high:Lerp(b:bite(), ease((t - z + 0.35) / 0.3))
	end, 1.5)
	k:pose(grab, grab + 0.15, z - 0.35, z - 0.1, { tilt = 0.25 * k.dir, ears = 0.4 })
	k:pose(z - 0.35, z - 0.12, z, z + 0.12, { jaw = -0.6 })
	k:cue(grab, "peck", 0.5)
	k:cue(z, "chomp", 1)
	return z + 0.15
end
function CATCH.bird(k, b, f) -- клювом, подбросил, проглотил волной по шее
	local grab, r = f.at + 0.8, food(k, f)
	local toss = grab + 0.3
	local z = toss + 0.65
	gulp(k, b, f, grab)
	b:put(f.kind, r, f.color, function(t: number): (any, any)
		if t < grab + 0.04 or t > toss then
			return nil, nil
		end
		return b:bite(), nil
	end)
	k:pose(f.at + 0.2, grab - 0.1, grab, grab + 0.2, { neck = 0.16, head = 0.14 })
	k:pose(grab, toss - 0.08, toss - 0.06, toss + 0.05, { neck = -0.14 })
	k:pose(toss - 0.06, toss + 0.08, z, z + 0.3, { neck = 0.3, head = 0.22, spread = 0.5, beat = 0.35 })
	gulp(k, b, f, z, function()
		return b:bite()
	end, toss, r, 0.3 * k.h)
	k:pose(z, z + 0.14, z + 0.18, z + 0.4, { neck = 0.12, head = -0.1 })
	k:pose(z + 0.2, z + 0.36, z + 0.4, z + 0.7, { neck = -0.14, chest = 0.05, shut = 1 })
	return z + 0.35
end
function CATCH.fly(k, b, f) -- бочкой навстречу
	local z = f.at + 1.05
	local s = k:last()
	gulp(k, b, f, z)
	if k.s == "crystal_dragon" then
		k:pose(f.at + 0.2, z - 0.1, z + 0.1, z + 0.5, { neck = 0.2, roll = 0.2 * k.dir, tail = 0.3 })
	else
		local high = max(Craft.clear(k), 0.12 * k.h)
		local back = max(s[3], Craft.room(k, 0, 0, 0.8))
		k:wait(f.at)
		k:glide(f.at + 0.45, 0, high, back)
		k:glide(z + 0.15, 0, high, back)
		Craft.roll(k, f.at + 0.3, z - 0.05, k.dir)
	end
	k:pose(z, z + 0.15, z + 0.25, z + 0.6, { neck = 0.1, tail = 0.4, fold = 0.3 })
	return z + 0.2
end
function CATCH.tent(k, b, f) -- щупальцем, передал другому, в рот
	local grab = f.at + 0.8
	local pass = grab + 0.4
	local z = pass + 0.45
	local r = food(k, f)
	local y, front = 0.62 * k.h, k:tip("nose").Z - 0.24 * k.h
	local one, two = Craft.here(k) * V3(-0.2 * k.h, y, front), Craft.here(k) * V3(0.2 * k.h, y, front)
	b:put(f.kind, r, f.color, function(t: number): (any, any)
		if t < f.at or t > z + 0.03 then
			return nil, nil
		elseif t < grab then
			return CF(b:fly(f.from, function()
				return b:tip("tentAL")
			end, f.at, grab, f.up or 3, t)) * A((t - f.at) * 7, 0, 0), nil
		elseif t < pass then
			return CF(b:fly(function()
				return b:tip("tentAL")
			end, function()
				return b:tip("tentAR")
			end, grab + 0.1, pass, 0.12 * k.h, t)), nil
		end
		return CF(b:fly(function()
			return b:tip("tentAR")
		end, function()
			return b:bite()
		end, pass + 0.05, z, 0.1 * k.h, t)), nil
	end)
	k:touch("tentAL", f.at + 0.15, grab - 0.05, pass, pass + 0.5, one, 1.5)
	k:touch("tentAR", grab - 0.2, pass - 0.05, z - 0.05, z + 0.45, two, 1.5)
	k:pose(z - 0.25, z - 0.08, z - 0.02, z + 0.06, { jaw = -0.5 })
	k:pose(grab - 0.2, grab, pass, z, { roll = 0.08, neck = 0.08 })
	k:cue(grab, "peck", 0.4)
	k:cue(z, "chomp", 0.9)
	return z + 0.15
end
function CATCH.hop(k, b, f) -- подпрыгнул и снял с неба
	local high = 2.2 + 0.12 * k.h
	local fly = 2 * math.sqrt(2 * high / Kit.G)
	local z0 = f.at + 0.95
	local s = k:last()
	local land = k:leap(z0 - fly / 2 - k.body.sink, 0, s[3], 0, high)
	local z = land - fly / 2
	gulp(k, b, f, z)
	k:pose(z - 0.2, z - 0.03, z + 0.05, land, { neck = 0.2, arms = 0.9, ears = -0.5 })
	k:cue(land, "thud", 0.5)
	return land + 0.2
end
function Ways.catch(k: any, b: any, f: Food): number
	k:look(f.at + 0.05, "", 0)
	k:pose(f.at + 0.05, f.at + 0.22, f.at + 0.3, f.at + 0.5, { neck = 0.14, ears = 0.6 })
	return (CATCH[k.kind] or CATCH.heavy)(k, b, f)
end

return Ways
