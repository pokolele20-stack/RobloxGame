--!nonstrict
-- Душ-мамонтёнок: ткнул в бок, он охнул, сплющился и пустил из хобота струю на того, кто ткнул. Каждое тело моется по-своему. Большому струя приходится в один нос.
local Bow = require(script.Parent.Bow)
local Craft = require(script.Parent.Craft)
local Ways = require(script.Parent.Ways)
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, exp, sin, cos, clamp, floor = math.pi, math.min, math.max, math.exp, math.sin, math.cos, math.clamp, math.floor
local hill = Kit.hill
local NECK, TIP = V3(0, 3.7, -1.45), V3(0, 6.7, -2.6) -- откуда растёт хобот и где его конец (оси вещи)

-- Душ живой: hits { секунда, сила } толчки в бок, puff(t) насколько надут (0..1), bend(t) насколько хобот тянется к зверю. Возвращает, где сейчас конец хобота.
local function alive(k: any, hits: { { number } }, puff: (number) -> number, bend: (number) -> number, held: ((number) -> CFrame)?): (number) -> Vector3 -- held: где он в осях сцены, когда его подняли
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local to = k.thing:VectorToObjectSpace(-away)
	local side = clamp(math.atan2(-to.X, -to.Z), -0.75, 0.75)
	local function body(t: number): (CFrame, Vector3)
		local lean, flat = 0, 0
		for _, q in hits do
			local u = t - q[1]
			if u > 0 then
				local v = max(0, u - 0.34) -- распрямляется, когда морда уже ушла
				local ring = exp(-5 * v) * sin(17 * v)
				lean += q[2] * (0.1 * hill(u, 0, 0.08, 0.2, 0.5) - 0.03 * ring)
				flat += q[2] * (0.13 * hill(u, 0, 0.08, 0.16, 0.42) - 0.07 * ring)
			end
		end
		local first = hits[1][1]
		local p = puff(t) + 0.03 * hill(t, first, first + 0.1, first + 99, first + 100) -- проснулся и дышит
		local at = Bits.tilt(k, if lean >= 0 then away else -away, math.abs(lean), 2.8)
		return if held then k.thing:Inverse() * held(t) * at else at, V3(1 + 0.25 * flat + 0.13 * p, 1 - flat + 0.1 * p, 1 + 0.25 * flat + 0.13 * p)
	end
	local function trunk(t: number): CFrame
		local u = bend(t)
		return A(0, side * u, 0) * A(-0.3 * u + 0.05 * u * sin(t * 21), 0, 0)
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		local at, size = body(t)
		return at, size
	end)
	k:toy("Trunk", function(t: number): (CFrame, Vector3?)
		return trunk(t), nil
	end)
	local function mouth(t: number): Vector3
		local at, size = body(t)
		return Bits.on(k, at, (NECK + trunk(t) * (TIP - NECK)) * size)
	end
	return if held then mouth else Bits.steady(mouth)
end
local function none(_: number): number
	return 0
end
-- Струя с брызгами там, куда попала.
local function wash(k: any, b: any, a: number, z: number, from: any, to: any, up: number)
	k:cue(a, "spout", 1)
	local on, off = b:jet(a, z, from, to, up, 0.8, nil, 14)
	b:spray(on, off, 0.13, to, 5, "water", { speed = 10 })
	return on, off
end

-- Чем кто занят под струёй с a по z.
local BATH: { [string]: (any, any, number, number) -> () } = {
	paw = function(k, _, a, z) -- жмурится, подставляет то одну щёку, то другую
		k:pose(a, a + 0.25, z, z + 0.3, { shut = 1, ears = -0.6, neck = 0.12, tail = 0.2 })
		k:pose(a + 0.2, a + 0.45, (a + z) / 2, (a + z) / 2 + 0.25, { tilt = 0.4 * k.dir, look = 0.12 * k.dir })
		k:pose((a + z) / 2, (a + z) / 2 + 0.3, z, z + 0.25, { tilt = -0.4 * k.dir, look = -0.12 * k.dir })
	end,
	hoof = function(k, _, a, z) -- пьёт прямо из струи
		k:pose(a - 0.1, a + 0.2, z, z + 0.3, { neck = 0.16, head = 0.22, jaw = -0.55, ears = 0.4 })
		for t = a + 0.25, z - 0.1, 0.28 do
			k:pose(t, t + 0.1, t + 0.12, t + 0.26, { neck = 0.05, jaw = 0.3, tail = 0.12 })
			k:cue(t, "chomp", 0.35)
		end
	end,
	heavy = function(k, _, a, z) -- качается, уши хлопают
		k:curve(a, z + 0.3, "roll", function(t: number): number
			return 0.05 * sin((t - a) * 7) * hill(t, a, a + 0.3, z - 0.1, z + 0.3)
		end)
		k:curve(a, z + 0.3, "ears", function(t: number): number
			return 0.7 * sin((t - a) * 14) * hill(t, a, a + 0.3, z - 0.1, z + 0.3)
		end)
		k:pose(a, a + 0.3, z, z + 0.3, { neck = 0.1, shut = 1, tail = 0.3 })
	end,
	low = function(k, _, a, z) -- распластался: брюхо в луже
		k:pose(a, a + 0.25, z, z + 0.3, { lift = -0.09, neck = 0.16, head = 0.1, jaw = -0.4, shut = 1 })
		k:curve(a, z + 0.3, "tail", function(t: number): number
			return 0.35 * sin((t - a) * 12) * hill(t, a, a + 0.25, z, z + 0.3)
		end)
		k:curve(a, z + 0.3, "tilt", function(t: number): number
			return 0.25 * sin((t - a) * 6) * hill(t, a, a + 0.25, z, z + 0.3)
		end)
	end,
	hand = function(k, _, a, z) -- трёт макушку то одной рукой, то другой
		for i = 0, 1 do
			local s = if i == 0 then "armL" else "armR"
			local from, to = a + i * (z - a) / 2, a + (i + 1) * (z - a) / 2
			if k:has(s) then
				local mid = k:tip("brow") + V3(0, 0, 0)
				local at = k:last()
				Craft.hold(k, s, from, from + 0.3, to - 0.1, to + 0.25, function(t: number): Vector3
					return V3(0.14 * k.h * sin(t * 15), mid.Y + 0.05 * k.h, mid.Z + at[3] - 0.03 * k.h)
				end, 1.4)
			end
		end
		k:pose(a, a + 0.25, z, z + 0.3, { shut = 1, neck = 0.05, head = -0.1, tail = 0.3 })
	end,
	bird = function(k, b, a, z) -- купается как в луже: присел, распахнул крылья, плещет на себя, распушился
		local hot = k.s == "phoenix" or k.s == "inferno_dragon"
		k:pose(a - 0.1, a + 0.2, z, z + 0.35, { spread = 1, ears = 1, lift = -0.05, tail = 0.4, shut = 0.8 })
		k:curve(a - 0.1, z + 0.35, "beat", function(t: number): number
			return (0.55 + 0.42 * sin((t - a) * 11)) * hill(t, a - 0.1, a + 0.25, z, z + 0.35)
		end)
		for t = a + 0.15, z - 0.3, 0.57 do -- окунул голову и забросил воду на спину
			k:pose(t, t + 0.16, t + 0.18, t + 0.32, { neck = -0.16, chest = -0.05 })
			k:pose(t + 0.18, t + 0.34, t + 0.38, t + 0.56, { neck = 0.16, head = 0.12, chest = 0.05 })
			b:burst(t + 0.34, function()
				return b:tip("brow")
			end, 7, "water", { speed = 13, spread = 40 })
		end
		k:curve(a, z + 0.3, "roll", function(t: number): number
			return 0.08 * sin((t - a) * 5.5) * hill(t, a, a + 0.2, z, z + 0.3)
		end)
		if hot then -- вода на огненных перьях кипит
			b:spray(a + 0.1, z + 0.6, 0.16, function()
				return b:tip("back")
			end, 4, "steam", { size = 1.1 + 0.05 * k.h, spread = 45 })
			k:cue(a + 0.1, "gust", 0.6)
		end
	end,
	fly = function(k, _, a, z) -- вкручивается в струю
		if k.s == "crystal_dragon" then -- длинный: хвост бочкой по снегу, поэтому извивается
			k:curve(a, z + 0.4, "roll", function(t: number): number
				return 0.2 * sin((t - a) * 5) * hill(t, a, a + 0.4, z - 0.2, z + 0.4)
			end)
			k:pose(a, a + 0.3, z, z + 0.4, { shut = 1, neck = 0.14, tail = 0.4 })
			return
		end
		Craft.roll(k, a + 0.25, z, k.dir)
		k:pose(a, a + 0.3, z, z + 0.4, { shut = 1, spread = 0.6, tail = 0.4 })
	end,
	tent = function(k, _, a, z) -- машет щупальцами в струе
		k:pose(a, a + 0.3, z, z + 0.4, { spread = 0.9, neck = 0.1, shut = 1 })
		k:curve(a, z + 0.4, "roll", function(t: number): number
			return 0.13 * sin((t - a) * 7) * hill(t, a, a + 0.3, z, z + 0.4)
		end)
	end,
}

-- Отряхнулся: капли веером во все стороны.
local function dry(k: any, b: any, t: number): any
	k:finish(max(t, Craft.back(k, t - 0.35)))
	b:spray(t + 0.1, t + 0.7, 0.12, function()
		return b:tip("back")
	end, 8, "water", { speed = 17, spread = 80 })
	return Bow.done(k)
end

local function normal(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.bump(k, t, { y = 1.4, top = 5.4, hold = 0.12 })
	local h = m.hit
	local a, z = h + 0.4, h + 1.9
	local from = alive(k, { { h, 1 } }, function(now: number): number
		return 0.4 * hill(now, a - 0.05, a + 0.1, z - 0.2, z + 0.1)
	end, function(now: number): number
		return hill(now, h, h + 0.22, z, z + 0.5)
	end)
	k:cue(h, "thud", 0.6)
	local spot = if k.kind == "hoof" then "bite" elseif k.kind == "low" or k.kind == "paw" or k.kind == "tent" then "brow" else "back"
	local function to(): Vector3
		return if spot == "bite" then b:bite() else b:tip(spot)
	end
	local on, off = wash(k, b, a, z, from, to, 2.2 + 0.12 * k.h)
	if k.kind == "fly" then
		k.stops[#k.stops] = nil
		k:glide(on + 0.35, 0, Craft.clear(k), max(m.z, Craft.room(k, 0, 0, 1)) + 0.08 * k.h)
		k:glide(off, 0, Craft.clear(k), k:last()[3])
	elseif k.kind ~= "hop" then
		Craft.aside(k, m.free + 0.1, nil, 0.1)
	end
	k:look(h + 0.1, "", 0)
	if k.kind == "hop" then -- подскочил от холодной воды, а потом понравилось
		local high = 1.6 + 0.12 * k.h
		local land = k:leap(on - k.body.sink, 0, k:last()[3], 0, high)
		k:pose(on, on + 0.12, land - 0.15, land + 0.1, { ears = 0.9, arms = 1, neck = 0.15 })
		k:pose(land, land + 0.2, off, off + 0.3, { shut = 1, ears = -0.8, neck = 0.1 })
		k:curve(land, off + 0.2, "tilt", function(now: number): number
			return 0.3 * sin((now - land) * 9) * hill(now, land, land + 0.15, off, off + 0.2)
		end)
		off = max(off, land + 0.4)
	else
		(BATH[k.kind] or BATH.paw)(k, b, on, off)
	end
	if k.joke then -- шутка: вода кончилась, и тут остаток, прямо в нос
		local again = off + 0.5
		b:burst(again, function()
			return b:bite()
		end, 14, "water", { speed = 14 })
		b:jet(again - 0.3, again, from, function()
			return b:bite()
		end, 1.6, 0.9, nil, 6)
		k:cue(again, "sneeze", 0.8)
		k:pose(again - 0.02, again + 0.08, again + 0.2, again + 0.5, { neck = 0.2, ears = -0.9, shut = 1, slide = 0.04 })
		off = again + 0.25
	end
	return dry(k, b, off + 0.12)
end

-- В шерсти осталась вода: по дороге домой встряхнул головой ещё раз.
local function drip(k: any, b: any, t: number)
	Craft.wring(k, t, t + 0.6, 0.7)
	k:cue(t + 0.12, "leaves", 0.45)
	b:spray(t + 0.08, t + 0.42, 0.11, function()
		return b:tip("brow")
	end, 5, "water", { speed = 10 + 0.5 * k.h, spread = 90, size = 0.7 + 0.03 * k.h })
end

-- Йети чешет спину о душ, как медведь о сосну: повернулся задом, сел и откинулся, трётся и скребёт пузо, со шкуры валит снег. Душ не выдержал и окатил. Встряхнулся.
local function yeti(k: any, b: any): any
	local t = 0.15 * Craft.notice(k)
	local LEAN = 0.27
	k.straight = true -- лежит на вещи спиной, поворачивать его нельзя
	local h = k:spin(t, 0, Craft.rump(k, LEAN) + 0.75, pi * 0.98 * k.dir) + 0.45
	local rub = 0.95 + 0.4 * Craft.calm(k)
	local shot, z = h + rub, h + rub + 0.6
	local beat = 0.42
	local function scrub(now: number): number -- вверх-вниз
		return sin((now - h) * 2 * pi / beat) * hill(now, h, h + 0.15, shot - 0.15, shot)
	end
	local from = alive(k, { { h, 0.7 }, { h + 0.5, 0.35 }, { h + 0.95, 0.35 }, { h + 1.4, 0.35 } }, function(now: number): number
		return 0.8 * hill(now, shot - 0.5, shot - 0.05, shot, shot + 0.3)
	end, function(now: number): number
		return hill(now, shot - 0.3, shot, z, z + 0.4)
	end)
	k:cue(h, "thud", 0.9)
	k:pose(h - 0.32, h, shot, shot + 0.3, { pitch = LEAN, hinge = -1, neck = 0.1, head = 0.12, shut = 1, jaw = -0.35 }) -- блаженство
	k:raw(function(now: number, out: { [string]: Vector3 }) -- шкура на боках не метёт по снегу: прижата к душу
		local u = hill(now, h - 0.4, h, shot, shot + 0.4)
		out.CapeL, out.CapeR = V3(-0.55 * u, 0, 0), V3(-0.55 * u, 0, 0)
	end)
	k:curve(h - 0.3, shot + 0.25, "lift", function(now: number): number
		return -0.05 * hill(now, h - 0.3, h, shot, shot + 0.25) + 0.035 * scrub(now)
	end)
	k:curve(h - 0.05, shot + 0.05, "tilt", function(now: number): number
		return -0.35 * sin((now - h) * pi / beat) * hill(now, h, h + 0.2, shot - 0.2, shot)
	end)
	for _, s in { -1, 1 } do -- одна лапа скребёт пузо, вторая висит и дрыгается в такт
		local l = k:front(s)
		local mine = s == k.dir
		local rest = if mine then V3(s * 0.1 * k.h, 0.5 * k.h, l.a.Z + 0.14 * k.h) else V3(s * 0.62 * k.h, 0.8 * k.h, l.a.Z + 0.1 * k.h)
		local function itch(now: number): Vector3
			local w = (now - h) * (if mine then 19 else 7.5)
			return k.path(now).at * (rest + V3(0, (if mine then 0.07 else 0.09) * k.h * sin(w), 0))
		end
		k:paw(l, h - 0.3, shot + 0.32, { { h + 0.05, itch, -0.6 }, { shot, itch, -0.6 } })
	end
	b:spray(h + 0.1, shot, 0.14, function()
		return b:tip("back") + V3(0, -0.2 * k.h, 0)
	end, 4, "snow", { size = 0.7 + 0.05 * k.h, spread = 100, speed = 6 })
	local on, off = wash(k, b, shot, z, from, function()
		return b:tip("brow")
	end, 2 + 0.25 * k.h)
	k:pose(on, on + 0.1, on + 0.25, on + 0.45, { neck = 0.2, ears = -0.8, jaw = -0.6, lift = 0.03, slide = -0.04 }) -- ой
	Craft.wring(k, on + 0.35, on + 1.15, 1)
	b:spray(on + 0.5, on + 1.2, 0.1, function()
		return b:tip("back")
	end, 5, "water", { speed = 12 + 0.6 * k.h, spread = 90, size = 0.7 + 0.03 * k.h })
	b:spray(on + 0.55, on + 1.1, 0.16, function()
		return b:tip("back")
	end, 6, "snow", { speed = 10 + 0.5 * k.h, spread = 90 })
	k:finish(k:go(on + 1.05, 0, 0.06 * k.h, pi * 0.6 * k.dir, 0.7)) -- отошёл от душа и только тогда разворачивается
	drip(k, b, on + 2.05)
	return Bow.done(k)
end

-- Выросший йети берёт душ двумя лапами, как лейку, и поливает себе морду.
local function kettle(k: any, b: any): any
	local t = 0.25 * Craft.notice(k)
	local c = k:at(0, 0, 0)
	local l = k:front(-1)
	local go, F, W = Craft.beside(k, t, clamp(c.Z + 1.6 - l.a.Z - 0.15 * k.len, -0.35 * k.h, 0.3 * k.h), c)
	local quick = 1 - 0.28 * (k.hurry or 0) -- короткое дело: те же движения, но живее, иначе не успевает домой
	local h = go + 0.4 * quick
	local up = h + 0.65 * quick
	local shot, z = up, up + 0.75 * quick + 0.7 * Craft.calm(k)
	local down = z + 0.65 * quick
	local rest: CFrame = k.thing
	local function held(now: number): CFrame
		local u = Kit.ease((now - h - 0.04) / (up - h - 0.04)) * (1 - Kit.ease((now - z) / (down - z)))
		if u <= 0 then
			return rest
		end
		local bite = F:Inverse() * b:bite()
		local pour = 0.35 * hill(now, up - 0.2, up + 0.2, z - 0.1, z + 0.2) + 0.08 * sin((now - up) * 9) * hill(now, up, up + 0.3, z - 0.3, z)
		local high = F * CF(0.05 * k.h * sin((now - up) * 4.5) * hill(now, up, up + 0.3, z - 0.3, z), bite.Y - 0.2 * k.h, bite.Z - 0.12 * k.h - 3) * A(0, pi, 0) * A(-pour, 0, 0)
		return CF(rest.Position:Lerp(high.Position, u)) * rest.Rotation:Lerp(high.Rotation, u)
	end
	local from = alive(k, { { h, 0.6 }, { down, 0.7 } }, function(now: number): number
		return 0.9 * hill(now, h + 0.2, shot - 0.1, shot, shot + 0.3)
	end, function(now: number): number
		return hill(now, shot - 0.3, shot, z, z + 0.4)
	end, held)
	for _, side in { -1, 1 } do
		local function grab(now: number): Vector3
			local f = held(now)
			return f.Position + W * V3(side * 2.9, 2.6, 0.4)
		end
		k:paw(k:front(side), h - 0.45, down + 0.4, { { h - 0.12, function(now: number): Vector3
			return grab(now) + W * V3(side * 0.12 * k.h, 0.05 * k.h, 0)
		end, -0.2 }, { h, grab, 0, hit = true }, { down, grab, 0 } })
	end
	Craft.squat(k, h - 0.55, h - 0.12, h + 0.05, up)
	Craft.sit(k, h + 0.12, up + 0.12, z - 0.1, down - 0.2)
	Craft.squat(k, down - 0.32, down - 0.02, down + 0.1, down + 0.5)
	k:cue(h, "peck", 0.8)
	local on, off = wash(k, b, shot, z, from, function()
		return b:tip("brow") + V3(0, -0.2 * k.h, 0)
	end, 0.1 * k.h)
	k:look(h, "", 0)
	k:pose(on - 0.05, on + 0.15, off - 0.1, off + 0.2, { neck = 0.08, head = 0.12, shut = 1, jaw = -0.45 })
	k:curve(on, off, "look", function(now: number): number
		return 0.3 * sin((now - on) * 6) * hill(now, on, on + 0.2, off - 0.2, off)
	end)
	k:curve(on, off, "tilt", function(now: number): number
		return 0.3 * cos((now - on) * 6) * hill(now, on, on + 0.2, off - 0.2, off)
	end)
	k:cue(down, "thud", 1)
	k:finish(max(down + 0.2, Craft.back(k, down + 0.4 * quick)))
	drip(k, b, max(down + 1.05, k.long - 1.3))
	b:spray(down + 0.3, down + 0.9, 0.12, function()
		return b:tip("brow")
	end, 8, "water", { speed = 20, spread = 80, size = 1.3 })
	return Bow.done(k)
end

-- Большой: ткнул, а оттуда капля. Наклонился поглядеть, что там, и получил всю струю в нос.
local function giant(k: any, b: any): any
	local t = Craft.notice(k)
	local m = Craft.bump(k, t, { y = 2.4, top = 5.4, hold = 0.12 })
	local h = m.hit
	local drip, shot = h + 0.35, h + 1.35
	local z = shot + 0.75
	local from = alive(k, { { h, 0.8 }, { shot, 0.9 } }, function(now: number): number
		return 0.9 * hill(now, h + 0.6, shot - 0.1, shot, shot + 0.3)
	end, function(now: number): number
		return 0.5 * hill(now, h, h + 0.2, h + 0.4, h + 0.7) + hill(now, shot - 0.3, shot - 0.05, z, z + 0.4)
	end)
	k:cue(h, "thud", 0.7)
	b:put("ball", 0.7, "8FD8FF", function(now: number): (any, any) -- одна капля
		local u = (now - drip) / 0.55
		if u < 0 or u > 1 then
			return nil, nil
		end
		return from(drip) + V3(0, -6.3 * u * u, 0), min(1, u * 5)
	end, 0.1)
	Craft.aside(k, m.free + 0.1)
	k:cue(drip + 0.55, "peck", 0.4)
	Craft.eager(k, drip + 0.1, shot)
	k:pose(drip, drip + 0.35, shot - 0.08, shot + 0.02, { neck = -0.1, tilt = 0.4 * k.dir, ears = 0.6, slide = -0.02 })
	local on, off = wash(k, b, shot, z, from, function()
		return b:tip("nose")
	end, 1)
	k:look(on, "", 0)
	k:pose(on - 0.02, on + 0.1, off, off + 0.35, { neck = 0.24, head = 0.12, shut = 1, ears = -0.9, slide = 0.05, jaw = -0.3, beat = 0.4 })
	k:curve(on, off + 0.2, "look", function(now: number): number
		return 0.16 * sin((now - on) * 13) * hill(now, on, on + 0.12, off, off + 0.2)
	end)
	k:pose(off + 0.05, off + 0.2, off + 0.24, off + 0.4, { neck = -0.18, jaw = -0.4 })
	k:cue(off + 0.2, "sneeze", 1)
	b:burst(off + 0.2, function()
		return b:tip("nose")
	end, 14, "steam", { speed = 12 })
	return dry(k, b, off + 0.4)
end

-- Выросший рогач подставил рога, как ветки под дождь: вода бежит с отростка на отросток, а он ловит последнюю каплю языком.
local function antlers(k: any, b: any): any
	local t = 0.6 * Craft.notice(k)
	local want = { y = 2.4, top = 5.4, hold = 0.1 }
	local plan = Craft.find(k, want)
	local m: any
	if (plan.miss or 0) > 1 then -- носом не достаёт, а завалится корпусом, копыта уйдут в снег: фыркнул на слоника
		local go = Craft.walk(k, t, plan.z)
		m = { hit = go + 0.6, free = go + 0.7 }
		Ways.blow(k, b, m.hit, function(): Vector3
			return V3(0, 4, k:at(0, 0, 0).Z)
		end)
	else
		m = Craft.bump(k, t, want)
	end
	local h = m.hit
	local a, z = h + 0.45, h + 2.25
	local s = k.dir
	local from = alive(k, { { h, 0.9 } }, function(now: number): number
		return 0.4 * hill(now, a - 0.05, a + 0.1, z - 0.2, z + 0.1)
	end, function(now: number): number
		return hill(now, h, h + 0.22, z, z + 0.5)
	end)
	k:cue(h, "thud", 0.7)
	local top, low = if s > 0 then "hornL" else "hornR", if s > 0 then "hornR" else "hornL"
	if not k:has(top) then
		top, low = "brow", "brow"
	end
	local function crown(): Vector3
		return b:tip(top)
	end
	local on, off = wash(k, b, a, z, from, crown, 0.22 * k.h)
	Craft.aside(k, m.free + 0.05, 0.6, 0.1)
	-- С верхнего отростка на нижний, оттуда на нос, с носа в рот.
	local way = { crown, function(): Vector3
		return crown():Lerp(b:tip("brow"), 0.5) + V3(0, 0.02 * k.h, 0)
	end, function(): Vector3
		return b:tip("brow"):Lerp(b:tip(low), 0.45)
	end, function(): Vector3
		return b:tip("nose") + V3(0, 0.02 * k.h, 0)
	end }
	for i = 0, 10 do
		local go = on + 0.1 + i * 0.16
		b:put("ball", 0.05 * k.h, if i % 2 == 0 then "7CCBFA" else "9ADCFF", function(now: number): (any, any)
			local u = (now - go) / 0.24
			local j = floor(u)
			if u < 0 or j > 2 then
				return nil, nil
			end
			u -= j
			return way[j + 1]():Lerp(way[j + 2](), u) + V3(0, 0.09 * k.h * u * (1 - u), 0), 1 - 0.12 * j
		end, 0.1)
	end
	b:spray(on + 0.3, off + 0.3, 0.2, way[2], 4, "water", { speed = 6 })
	b:spray(on + 0.4, off + 0.4, 0.2, way[3], 4, "water", { speed = 6 })
	k:look(h + 0.1, "", 0)
	k:pose(a - 0.1, on + 0.25, off, off + 0.35, { neck = 0.14, tilt = 0.5 * s, look = 0.22 * s, ears = 0.5, tail = 0.3 }) -- голову набок: рога поперёк струи
	k:curve(on + 0.2, off, "roll", function(now: number): number
		return 0.05 * sin((now - on) * 5) * hill(now, on + 0.2, on + 0.5, off - 0.3, off)
	end)
	for i = 0, 3 do
		Craft.step(k, on + 0.25 + 0.42 * i, if i % 2 == 0 then s else -s, 0.26)
	end
	k:pose(off - 0.1, off + 0.2, off + 0.45, off + 0.7, { neck = 0.06, head = 0.14, jaw = -0.4, tilt = -0.2 * s })
	b:lick(off + 0.12, off + 0.6)
	k:cue(off + 0.3, "chomp", 0.5)
	return dry(k, b, off + 0.6)
end

-- Любимец: мамонт. Потрогал хоботом хобот, помылся, заткнул струю, малыш раздулся; отпустил, и фонтан выше ёлки. Погладил.
local function mammoth(k: any, b: any): any
	k.again = true
	local brief = k.tight == true -- времени мало: моется короче
	local away = brief and k.full < 9.8 -- и сразу домой, без «погладил по макушке»
	local t = Craft.notice(k) + 0.15
	local c = k:at(0, 0, 0)
	local function near(now: number, from: any): Vector3
		return from(now)
	end
	local from: any
	local plan = Craft.plan(k, "trunk", k:at(0, 0, 0) + V3(0, 5.4, 2.4), 0.3)
	local go = Craft.walk(k, t, plan.z)
	local hi = go + 0.7
	local press = hi + 1.1
	local a, plug = press + 0.15, press + (if brief then 1.6 else 2.1)
	local free = plug + 1.25
	local z = free + 1.1
	local pat = z + 0.55
	from = alive(k, { { press, 1 }, { free, 1.3 }, if away then nil else { pat, 0.35 }, if away then nil else { pat + 0.45, 0.35 } }, function(now: number): number
		return 0.35 * hill(now, a, a + 0.15, plug - 0.1, plug + 0.1) + 1.7 * hill(now, plug + 0.1, free - 0.1, free, free + 0.25)
	end, function(now: number): number
		return 0.8 * hill(now, hi - 0.4, hi - 0.1, plug + 0.2, free) - 0.35 * hill(now, free, free + 0.12, z, z + 0.4)
	end)
	local head = V3(0, 5.6, c.Z + 1.2)
	local far = from(0).Z < c.Z - 0.8 -- лейка с той стороны: не дотянуться, гладит и прижимает макушку
	k:touch("trunk", go - 0.1, hi, hi + 0.45, hi + 0.8, function(now: number): Vector3
		return if far then head else near(now, from)
	end, 1.3)
	k:cue(hi - 0.42, "gust", 0.15) -- лейка потянулась навстречу
	k:cue(hi, "peck", 0.5)
	k:pose(hi, hi + 0.2, hi + 0.5, hi + 0.8, { ears = 0.8, tail = 0.3, tilt = 0.12 * k.dir })
	local skin = Craft.skin(k)
	local side = V3(0, 3, c.Z + skin(3))
	k:touch("trunk", press - 0.35, press, press + 0.12, press + 0.45, side, 1.3)
	k:cue(press, "thud", 0.6)
	wash(k, b, a, plug, from, function()
		return b:tip("back")
	end, 3)
	BATH.heavy(k, b, a + 0.35, plug - 0.3)
	k:touch("trunk", plug - 0.45, plug, free - 0.08, free + 0.24, function(now: number): Vector3
		return if far then head else near(now, from)
	end, 1.4)
	k:pose(plug, plug + 0.4, free - 0.05, free + 0.1, { lift = -0.02, ears = 0.8, neck = -0.03 })
	k:curve(plug + 0.4, free, "shift", function(now: number): number
		return 0.006 * sin(now * 40) * hill(now, plug + 0.4, free - 0.2, free - 0.05, free)
	end)
	k:cue(free, "spout", 1.5)
	b:jet(free, z, from, function(now: number)
		return from(now) + V3(1.8 * sin(now * 7), -4.5, 1.8 * cos(now * 6))
	end, 11, 1, nil, 20)
	b:spray(free, z, 0.12, from, 9, "water", { speed = 30, spread = 25 })
	b:spray(free + 0.5, z + 0.5, 0.15, function()
		return b:tip("back")
	end, 5, "water")
	k:pose(free, free + 0.12, free + 0.5, free + 1, { neck = 0.16, ears = -0.8, slide = 0.03, head = 0.1 })
	k:cue(free + 0.35, "trumpet", 0.9)
	if away then
		return dry(k, b, z + 0.1)
	end
	k:touch("trunk", pat - 0.5, pat, pat + 0.6, pat + 1, function(now: number): Vector3
		return head + V3(0, 0.5 * math.abs(sin((now - pat) * pi / 0.45)), 0)
	end, 1.3)
	k:pose(pat - 0.2, pat, pat + 0.6, pat + 1, { tilt = 0.14 * k.dir, ears = 0.5, tail = 0.4 })
	b:burst(pat + 0.1, V3(0, 7.4, c.Z), 4, "heart")
	return dry(k, b, pat + 0.95)
end

return {
	shower = Craft.scene(function(k: any): any
		local b = Bits.new(k)
		Ways.more(k, b)
		if k.fan and k.s == "frost_mammoth" then
			return mammoth(k, b)
		elseif k.s == "yeti_king" then
			return if k.big then kettle(k, b) else yeti(k, b)
		elseif k.big then
			return if k.kind == "hoof" then antlers(k, b) else giant(k, b)
		end
		return normal(k, b)
	end),
}
