--!strict
-- Обочина лавы: игуаны с зефиром, жаба-шар, плащеносец с горящим хвостом. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- Ставит зверя в точку v рамки foot.
local function seat(c: any, a: any, foot: CFrame, v: Vector3)
	local spot = Roadside.at(c.d, c.x):PointToObjectSpace(foot * v)
	a.d, a.x = c.d - spot.Z, c.x + spot.X
end

-- ПРИВАЛ. Две игуаны на бревне держат зефир над костром и разом поворачивают головы за санями. Зефир вспыхивает, огонь выше их самих:
-- обе скачут на месте и машут факелами. Наклонились, дунули вдвоём: дым, на прутиках угольки. Переглянулись, и одна пробует.
-- От хранителя ныряют за бревно: торчат глаза и два прутика с угольками.
local CATCH, BLAZE, BLOW, OUT = 0.3, 0.52, 1.12, 1.3
local camp = { id = "camp", cast = { "arrive_iguana", "arrive_iguana" }, tall = 3.6, each = { 3.8, 3.3 }, aside = 44, broad = 34, pace = 1.7, room = { 70, 40 } }
function camp.set(c: any)
	c.turn = c.side * 2.35
	for i, a in c.cast do
		a.s = if i == 1 then 1 else -1
		seat(c, a, Roadside.at(c.d, c.x) * A(0, c.turn, 0), V3(a.s * 3.1 * a.k, 0, 0))
		a.yaw, a.y = c.turn, 0
	end
end
function camp.pose(c: any, _dt: number)
	if c.q < 0 and Roadside.due(OUT + 0.15, -12) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > OUT + 0.12 and not c.scare and Roadside.feared(c.d, -26) then
		c.scare = q
		Roadside.sound("whoosh", 1.2, 0.5, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local ground = Roadside.at(c.d, c.x)
	local foot = ground * A(0, c.turn, 0)
	local big = c.cast[1]
	local K1 = big.k
	big:fly("Fire", foot * CF(0, 0, -7.2 * K1))
	big:fly("Log", foot * CF(0, 0, 3.1 * K1) * A(0.05 * exp(-max(0, z - 0.3) * 6) * sin(max(0, z - 0.3) * 30) * (if z > 0 then 1 else 0), 0, 0))
	c.cast[2]:fly("Fire", AWAY)
	c.cast[2]:fly("Log", AWAY)
	if q > CATCH and once(c, "catch") then
		Roadside.sound("fire", 1.2, 0.7, c.near)
	end
	if q > BLAZE and once(c, "blaze") then
		Roadside.sound("fire", 0.8, 0.9, c.near)
	end
	if q > BLOW + 0.06 and once(c, "blow") then
		Roadside.sound("steam", 1.2, 0.8, c.near)
	end
	for i, a in c.cast do
		local K, s = a.k, a.s
		local lag = q - (i - 1) * 0.05
		local w = lag * 27 + i * 1.6
		local panic = hill(lag, BLAZE, BLAZE + 0.08, BLOW - 0.12, BLOW - 0.02)
		local huff = hill(lag, BLOW - 0.1, BLOW, BLOW + 0.12, BLOW + 0.2)
		local after = ease((lag - BLOW - 0.2) / 0.12)
		local taste = if i == 2 then hill(lag, OUT + 0.3, OUT + 0.42, OUT + 0.8, OUT + 0.95) * (1 - ease(z / 0.05)) else 0
		-- Прыжок через бревно: спиной вперёд, приземлилась на живот, подбородок на бревне.
		local u = clamp((z - i * 0.04) / 0.34, 0, 1)
		local hid = ease(u) * (1 - 0.45 * calm)
		seat(c, a, foot, V3(s * 3.1 * K, 0, mix(0, 9.6 * K, ease(u)) + 0.4 * K * panic * sin(w * 0.5)))
		a.y = (abs(sin(w)) * 0.95 * panic + 0.2 * (panic + huff) * (1 - ease(u * 4)) + 7.5 * u * (1 - u) + 1.75 * ease(u)) * K
		a.yaw = c.turn + 0.28 * panic * sin(w * 0.5)
		a.pitch = -0.1 * huff - 1.18 * ease((u - 0.3) / 0.7) * (1 - 0.35 * calm)
		a.roll = 0.1 * panic * sin(w)
		-- Прутик: над костром, факелом над головой, вперёд для дутья, из-за бревна торчком.
		local calmly = 1 - ease((lag - BLAZE) / 0.1)
		local torch = panic
		local base = foot * CF(s * 3.1 * K, 0, 0)
		local hold = V3(-s * 0.7, 2.6 + 0.12 * sin(c.t * 2.2 + i) + 2.2 * torch + abs(sin(w)) * 0.95 * panic, -1.9 + 0.7 * torch - 0.2 * huff)
		local tilt = mix(-1.05 + 0.05 * sin(c.t * 2.2 + i), -0.2 + 0.4 * sin(w * 0.5), torch)
		local stick = base * CF(hold * K) * A(0, s * 0.3 * (1 - torch), 0) * A(tilt, 0, 0.5 * torch * sin(w * 0.5 + 1)) * A(0, c.t * 1.8 * calmly, 0)
		if taste > 0 then -- подносит уголёк ко рту
			stick = stick:Lerp(base * CF(V3(-s * 1.3, 1.0, -2.9) * K) * A(0.05, 0, -s * 0.1), taste)
		end
		if c.scare then
			local up = base * CF(V3(-s * 2.0, 0.2 + 0.25 * sin(q * 17 + i * 2), 4.9) * K) * A(-0.12 + 0.05 * sin(q * 43 + i), 0, -s * 0.14 + 0.05 * sin(q * 39))
			stick = stick:Lerp(up, ease(z / 0.25)) + V3(0, 3 * K * 4 * u * (1 - u), 0)
		end
		a:fly("Stick", stick)
		local tip = stick * CF(0, 6.35 * K, 0)
		local out = lag > BLOW + 0.1
		a:fly("Mal", if lag < BLAZE + 0.06 then tip * CF(0, 0, 0) else AWAY)
		a:fly("Coal", if lag < BLAZE + 0.06 or taste > 0.9 then AWAY else tip)
		-- Пламя стоит торчком, куда бы ни махали, и отстаёт от руки.
		local flick = 0.12 * sin(q * 41 + i) + 0.1 * sin(q * 67)
		local flame = CF(tip.Position) * A(0.22 * sin(w * 0.5 - 1) * panic + (if huff > 0 then -0.9 * huff else 0), c.turn, flick)
		a:fly("Flame1", if lag > CATCH and lag < BLAZE + 0.03 or (lag > BLOW + 0.03 and not out) then flame * CF(0, 0.3 * K * flick, 0) else AWAY)
		a:fly("Flame2", if lag >= BLAZE + 0.03 and lag <= BLOW + 0.03 then flame * CF(0, (0.5 * Roadside.spring((lag - BLAZE) * 1.6, 12) + 0.4 * flick) * K, 0) else AWAY)
		if out and once(a, "smoke") then
			Roadside.puff(tip, 8)
		end
		if taste > 0.9 and once(a, "bite") then
			Roadside.sound("crack", 1.6, 0.6, c.near)
		end
		-- Голова: на зефир, за санями, на огонь, друг на друга, на уголёк.
		local see = Roadside.look(a, c.s.d, c.s.x, 1.2)
		local notice = hill(lag, 0.02, 0.14, BLAZE - 0.04, BLAZE + 0.04)
		local swap = hill(lag, OUT + 0.02, OUT + 0.1, OUT + 0.24, OUT + 0.32) * (1 - ease(z / 0.05))
		local breath = 0.5 + 0.5 * sin(c.t * 2.2 + i)
		a:bone("Spine", -0.08 - 0.05 * breath - 0.3 * huff + 0.12 * panic + 0.25 * hill(lag, BLOW - 0.24, BLOW - 0.12, BLOW - 0.08, BLOW) + 0.35 * hid, s * 0.1 * sin(w) * panic + 0.5 * s * swap, 0.05 * sin(c.t * 2.2) * (1 - panic))
		a:bone("Head", -0.12 + 0.3 * panic - 0.1 * huff + 0.75 * hid - 0.3 * after * (1 - swap) * (1 - hid) * (1 - taste), see * 0.8 * (notice + hid) + s * 0.95 * swap, 0.22 * sin(w) * panic + 0.12 * s * swap)
		a:bone("Jaw", -0.15 * notice - 0.75 * panic * (0.75 + 0.25 * sin(w * 2)) - 0.3 * huff - 0.12 * swap - 0.55 * taste * abs(sin(q * 16)))
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local grip = if m * s < 0 then 1 else 0 -- лапа со стороны костра держит прутик
			local free = 1 - grip
			a:bone("Arm" .. side, grip * (0.75 + 1.1 * panic - 0.5 * hid) + free * (0.3 + 0.9 * panic + 0.5 * huff - 0.4 * hid), 0, m * (0.1 + free * (1.3 + 0.5 * sin(w * 2)) * panic + 0.5 * hid))
			a:bone("Hand" .. side, 0.35 * grip, 0, 0)
			a:bone("Leg" .. side, panic * 0.75 * sin(w + (if m > 0 then pi else 0)) + 0.2 * hid, 0, m * 0.12 * panic)
		end
		a:bone("Tail", -0.1 - 0.35 * panic - 0.2 * hid, 0.22 * sin(c.t * 1.8 + i) + 0.4 * panic * sin(w * 0.5))
		a:bone("Tail2", -0.15 * panic, 0.3 * sin(c.t * 1.8 + i - 0.8) + 0.45 * panic * sin(w * 0.5 - 0.7))
		a:bone("Tail3", -0.2 * panic - 0.3 * hid, 0.35 * sin(c.t * 1.8 + i - 1.6) + 0.5 * panic * sin(w * 0.5 - 1.4) + 0.3 * hid * sin(q * 30))
		lids(a, if panic > 0.3 or notice > 0.3 then 0 elseif huff > 0.4 then 1 else max(0.45 * after * (1 - hid), blink(c.t, i)))
	end
end

-- ШАР. Большая жаба надувает горло, маленькая повторяет: пф, пф, ПФ, и горло больше её самой. Отрывается от земли и болтает лапами.
-- Большая ловит её языком за лапу, но теперь улетают обе. От хранителя шар сдувается: жабы со свистом уносятся вперёд петлями
-- и садятся кучей у дороги. Хранителя нет: висят себе над обочиной и плывут по ветру.
local PUFF1, PUFF2, PUFF3, LIFT, TONGUE, TUG = 0.24, 0.42, 0.6, 0.74, 0.96, 1.16
local HIGH = 33
local balloon = { id = "balloon", cast = { "arrive_toad", "arrive_toad" }, tall = 2.6, each = { 3.3, 2.5 }, aside = 40, broad = 36, late = 1.2, pace = 1.35, room = { 70, 230 } }
function balloon.set(c: any)
	c.turn = c.side * 2.35
	local foot = Roadside.at(c.d, c.x) * A(0, c.turn, 0)
	seat(c, c.cast[1], foot, V3(-c.side * 7, 0, 3))
	seat(c, c.cast[2], foot, V3(c.side * 7, 0, -3))
	for _, a in c.cast do
		a.yaw, a.y = c.turn, 0
		a.d0, a.x0 = a.d, a.x
	end
end
-- Где маленькая в миг t после сдувания: вперёд вдоль дороги петлями, к концу на землю.
local function flight(c: any, t: number): (number, number, number)
	local u = clamp(t / 0.95, 0, 1)
	local a = c.cast[2]
	local run = 1.35 * c.v * (1 - (1 - u) ^ 1.7)
	return a.d1 + run, a.x1 + c.side * 5 * sin(u * 3 * pi) * (1 - u), max(0, a.y1 * (1 - u) ^ 0.8 + 6 * sin(u * 4.4 * pi) * (1 - u) * min(1, u * 5))
end
function balloon.pose(c: any, _dt: number)
	if c.q < 0 and Roadside.due(TUG + 0.1) then
		c.q = 0
	end
	local q = c.q
	local big, small = c.cast[1], c.cast[2]
	local far = Roadside.chase(c.d)
	if q > TUG + 0.75 and not c.scare and Roadside.feared(small.d, 4) then
		c.scare = q
		small.d1, small.x1, small.y1 = small.d, small.x, small.y
		big.d1, big.x1, big.y1 = big.d, big.x, big.y
		Roadside.sound("whoosh", 0.7, 0.9, c.near)
		Roadside.sound("sneeze", 1.7, 0.6, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	for i, at in { PUFF1, PUFF2, PUFF3 } do
		if q > at and once(c, "puff" .. i) then
			Roadside.sound("boing", 1.7 - 0.35 * i, 0.4 + 0.14 * i, c.near)
		end
	end
	if q > TONGUE and once(c, "tongue") then
		Roadside.sound("snap", 1.3, 0.8, c.near)
	end
	local Kb, Ks = big.k, small.k
	-- Маленькая: поднимается рывком и качается под шаром, рывок языка, дальше медленно вверх.
	local rise = q - LIFT
	local up = if rise > 0 then HIGH * (1 - exp(-rise * 1.5)) * ease(rise / 0.25) else 0
	local pull = 2.6 * exp(-max(0, q - TUG) * 5) * sin(max(0, q - TUG) * 17)
	local sway = sin(q * 3.1) * ease(rise / 0.4)
	local wind = 0.6 * c.v * max(0, rise - 0.25 * (1 - exp(-max(0, rise) * 4))) -- ветер от саней несёт вперёд
	local float = ease(rise / 0.2)
	local land = if c.scare then ease((z - 0.86) / 0.12) else 0
	local away = c.scare ~= nil
	local spin = 0
	if away then
		local d, x, y = flight(c, z)
		spin = 7 * pi * clamp(z / 0.95, 0, 1) ^ 0.8
		small.d, small.x, small.y = d, x, y + (4.2 * sin(spin * 0.5) ^ 2 + 2.0 * abs(sin(spin))) * Ks * (1 - land) + 0.1
		small.pitch = mix(1.05, 0, ease(z / 0.1)) * (1 - land)
		small.roll = spin * (if land >= 1 then 0 else 1) % (2 * pi)
		if land >= 1 then
			small.roll = 0
		end
		small.yaw = c.turn * ease((z - 0.8) / 0.15)
	else
		small.d, small.x, small.y = small.d0 + wind, small.x0 - c.side * 1.5 * sway, max(0, up - pull)
		small.pitch = 1.05 * float + 0.1 * sway
		small.roll = 0.16 * sway
		small.yaw = c.turn + 0.3 * float * sin(q * 1.9)
	end
	-- Большая: стоит, стреляет языком, упирается, отрывается и висит на языке вниз лапами.
	local hang = ease((q - TUG - 0.02) / 0.4)
	local LINE = 4.3 * Kb
	if away then
		local d, x, y = flight(c, max(0, z - 0.09))
		local join = ease(z / 0.12)
		big.d, big.x, big.y = mix(big.d1, d - 5.6 * Kb, join), mix(big.x1, x + c.side * 2.5 * land, join), mix(big.y1, max(0, y - 1), join) + (4.2 * sin(0.4 * spin) ^ 2 + 2.0 * abs(sin(0.8 * spin))) * Kb * (1 - land) + 0.1
		big.pitch = mix(1.1, 0.2, ease(z / 0.1)) * (1 - land)
		big.roll = if land >= 1 then 0 else -0.8 * spin % (2 * pi)
		big.yaw = c.turn * ease((z - 0.8) / 0.15)
		if land > 0 then
			-- Плюхнулась на маленькую сверху и медленно сползает с неё набок.
			local slip = ease((z - 1.12) / 0.5)
			big.d = mix(big.d, small.d - 6.2 * Kb * slip * 0.35, land)
			big.x = mix(big.x, small.x + c.side * 5.0 * Kb * slip, land)
			big.y = mix(big.y, (1.9 * Ks * cos(slip * pi / 2)) + 0.12 * Ks * sin(q * 30) * (1 - slip), land)
			big.roll = -c.side * 0.75 * sin(slip * pi) * land + (if slip >= 1 then 0 else 0.05 * sin(q * 26))
			big.yaw += c.side * 0.5 * slip
		end
	else
		local lag = hang * (small.d - big.d0 - 4)
		big.d, big.x = big.d0 + lag, mix(big.x0, small.x - (small.x0 - big.x0) * 0.35, hang) + 0.9 * hang * sin(q * 3.1 - 0.9)
		local dx, dd = small.x - big.x, small.d - big.d
		local flat = math.sqrt(dx * dx + dd * dd)
		big.y = max(0, small.y - math.sqrt(max(4, LINE * LINE - flat * flat)) - 1.7 * Kb) * hang + 0.35 * abs(sin(q * 30)) * hill(q, TONGUE + 0.1, TONGUE + 0.16, TUG, TUG + 0.08)
		big.pitch = 0.95 * hang + 0.12 * hang * sin(q * 3.1 - 1.2)
		big.roll = 0.1 * hang * sin(q * 3.1 - 1.5)
		-- Повернулась к улетающей.
		big.yaw = c.turn + c.side * 0.5 * ease((q - LIFT - 0.05) / 0.15)
	end
	if away and z > 0.9 and once(c, "land") then
		Roadside.sound("land", 0.9, 0.8, c.near)
		Roadside.puff(Roadside.at(small.d, small.x) * CF(0, 1, 0), 18)
	end
	-- Мешки. Каждый выезжает из горла; следующий сменяет прежний на ходу и пружинит.
	local function body(a: any): CFrame
		return Roadside.at(a.d, a.x) * CF(0, a.y, 0) * CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll)
	end
	local throat = body(small) * CF(0, 1.75 * Ks, -0.95 * Ks)
	local idle = 0.5 + 0.5 * sin(c.t * 5.2 - 1.3)
	local size = if away then (if z < 0.12 then 3 elseif z < 0.26 then 2 elseif z < 0.5 then 1 else 0) elseif q > PUFF3 then 3 elseif q > PUFF2 then 2 else 1
	local since = if size == 3 then q - PUFF3 elseif size == 2 then q - PUFF2 else q - PUFF1
	local pop = 0.35 * exp(-max(0, since) * 8) * sin(max(0, since) * 36)
	local flap = if away then 0.25 * sin(q * 90) else 0
	for i = 1, 3 do
		local r = ({ 1.25, 2.2, 3.7 })[i]
		local out = if i == 1 and q < PUFF1 then -1.5 * (1 - idle) else pop * r * 0.5
		small:fly("Sac" .. i, if size == i then throat * A(-0.12 + flap, 0, flap) * CF(0, 0, -out * Ks) else AWAY)
	end
	-- Большая квакает в такт, перед выстрелом языка мешок втянут.
	local boast = hill(q, 0.02, 0.1, 0.3, 0.38)
	local bigthroat = body(big) * CF(0, 1.75 * Kb, -0.85 * Kb)
	local pump = 0.5 + 0.5 * sin(c.t * 5.2)
	big:fly("Sac1", if q < 0 and pump > 0.05 then bigthroat * A(-0.12, 0, 0) * CF(0, 0, 1.5 * (1 - pump) * Kb) else AWAY)
	big:fly("Sac2", if boast > 0.05 then bigthroat * A(-0.12, 0, 0) * CF(0, 0, 2.6 * (1 - boast) * Kb) else AWAY)
	big:fly("Sac3", AWAY)
	-- Сдулись, а воздух ещё остался: маленькая икает пузырём.
	local hic = if away and z > 1.5 then (z - 1.5) % 0.62 else 1
	c.hic = hill(hic, 0, 0.07, 0.12, 0.24)
	if c.hic > 0.05 then
		small:fly("Sac1", throat * A(-0.12, 0, 0) * CF(0, 0, 1.6 * (1 - c.hic) * Ks))
		if not c.burp then
			c.burp = true
			Roadside.sound("peep", 0.6, 0.4, c.near)
		end
	else
		c.burp = false
	end
	-- Язык: четыре звена от пасти к лапе маленькой; пока не нужен, лежит внутри.
	local shot = ease((q - TONGUE) / 0.08) * (1 - (if away then ease((z - 0.82) / 0.1) else 0))
	local from = big.rig:node("Head") * V3(0, -0.15 * Kb, -1.1 * Kb)
	local paw = small.rig:node("FootL") * V3(0, -0.4 * Ks, -0.5 * Ks)
	for i = 1, 4 do
		if shot > 0.02 then
			local line = (paw - from) * shot
			local long = max(line.Magnitude, 0.5)
			local step = (long - 1.25 * Kb) / 3.5
			local p = from + line.Unit * (step * (i - 0.5) + (if i == 4 then 0.1 * Kb else 0))
			local bow = 0.6 * Kb * sin(pi * (i - 0.5) / 4) * sin(q * 40) * exp(-max(0, q - TUG) * 6) * (if q > TUG then 1 else 0)
			big:fly("Tng" .. i, CFrame.lookAt(p, p + line.Unit) + V3(0, bow, 0))
		else
			big:fly("Tng" .. i, AWAY)
		end
	end
	for _, a in c.cast do
		a:fly("Stone", AWAY)
		if a == small then
			for i = 1, 4 do
				a:fly("Tng" .. i, AWAY)
			end
		end
	end
	-- Кости.
	local w = q * 21
	for i, a in c.cast do
		local see = Roadside.look(a, c.s.d, c.s.x, 0.9)
		local air = if i == 2 then float * (1 - land) else hang * (1 - land)
		local puffed = if i == 2 then hill(q, PUFF1, PUFF1 + 0.06, 90, 91) * (1 - land) else boast
		local shock = if i == 1 then hill(q, LIFT + 0.02, LIFT + 0.1, TONGUE - 0.04, TONGUE) else 0
		local open = if i == 1 then shot + 0.6 * shock else 0
		local dazed = land * (1 - ease((z - 1.7) / 0.3))
		a:bone("Head", (if i == 2 then 0.4 * (c.hic or 0) else 0) + 0.12 * puffed + 0.2 * shock + 0.1 * dazed * sin(q * 9), see * 0.6 * (1 - air) * (1 - puffed) + 0.3 * air * sin(q * 5 + i), 0.18 * dazed * sin(q * 9 + 1.4))
		a:bone("Jaw", -0.55 * open - 0.3 * dazed - (if away and i == 2 then 0.4 * (1 - land) else 0))
		a:bone("Body", 0, 0, 0)
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local beat = sin(w + (if m > 0 then pi else 0) + i)
			a:bone("Arm" .. side, air * (-0.4 + 0.6 * beat) + 0.25 * puffed * (1 - air) - 0.5 * land, 0, m * (0.15 + 0.9 * air + 0.8 * land))
			a:bone("Leg" .. side, air * (-0.55 + 0.5 * beat), 0, m * (0.35 * air + 0.35 * land))
			a:bone("Foot" .. side, air * (-0.6 - 0.45 * beat), 0, 0)
		end
		local shut = if i == 2 and puffed > 0.5 and air < 0.3 then 0.75 else 0
		lids(a, if air > 0.4 or shock > 0.3 then 0 else max(max(shut, 0.55 * dazed), max(0.6 * boast * (if i == 1 then 1 else 0), blink(c.t, i))))
	end
end

-- СМЕЛЬЧАК. Плащеносец бежит на задних лапах рядом с санями, воротник веером, поглядывает свысока. На хвост садится искра. Принюхался, оглянулся,
-- и обгоняет сани с криком и факелом позади. Впереди бочка: бултых, столб пара, и над краем блаженная морда.
-- От хранителя уходит под воду, на воде остаётся воротник: просто цветок в бочке.
local SPARK, SNIFF, YELL, DUNK = 0.42, 0.62, 0.86, 0.72
local hotfoot = { id = "hotfoot", cast = { "arrive_basilisk" }, tall = 3.9, aside = 37, broad = 26, late = 0.9, pace = 1.1, room = { 96, 96 } }
function hotfoot.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.y = c.d - 62, c.x, 0, nil
	a.yaw, a.step = c.side * 2.3, 0
	c.tub = c.d + 58
end
function hotfoot.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 1.42 * c.v then
		c.q = 0
		Roadside.sound("whoosh", 1.4, 0.5, c.near)
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	-- Бег. После крика скорость такая, чтобы добежать до бочки в свой срок.
	if q >= 0 and not a.jump then
		if q < YELL then
			a.run = 0.72 * c.v * ease(q / 0.25)
		else
			a.pace = a.pace or clamp((c.tub - 9 * K / 3.9 - a.d) / DUNK, 0.6 * c.v, 1.7 * c.v)
			a.run += (a.pace - a.run) * (1 - exp(-dt * 16))
		end
		a.d += a.run * dt
		if a.d > c.tub - 13 then
			a.jump, a.from = q, a.d
			Roadside.sound("peep", 0.9, 0.7, c.near)
		end
	end
	local v = if a.jump then clamp((q - a.jump) / 0.3, 0, 1) else 0
	local t = if a.jump then q - a.jump - 0.3 else -1 -- секунд с бултыха
	if t > 0.42 and not c.scare and Roadside.feared(a.d, -8) then
		c.scare = q
		Roadside.sound("splat", 1.4, 0.5, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local hide = ease(z / 0.16) * (1 - calm)
	local tub = Roadside.at(c.tub, c.x)
	local slosh = if t > 0 then exp(-t * 4.5) * sin(t * 24) else 0
	local stand = tub * A(0.07 * slosh, c.side * 0.4, 0.05 * slosh)
	a:fly("Tub", stand)
	a:fly("Water", stand * CF(0, (3.9 + 0.3 * slosh) * K, 0) * A(-0.12 * slosh + 0.02 * sin(c.t * 3), 0, 0.1 * slosh))
	-- Тело: старт, наклон в беге, прыжок ногами вперёд, поза в бочке.
	local w = a.step
	a.step += (3 + 0.42 * a.run / K) * dt * (if a.jump then 0.5 else 1)
	local running = if q < 0 then 0 else ease(q / 0.2) * (1 - ease(v * 4))
	local yell = if q > YELL and t < 0 then ease((q - YELL) / 0.08) else 0
	local sunk = if t > 0 then 1 else 0
	local pop = if t > 0 then Roadside.spring((t - 0.16) * 1.5, 9) else 0
	if a.jump then
		a.d = mix(a.from, c.tub, v)
		local top = 4.6 * K
		a.y = if t <= 0 then top * v + 9 * 4 * v * (1 - v) * (1 - 0.3 * v) - 0.4 * K * v else (mix(-1.4, 0.65, pop) - 1.75 * hide + 0.06 * sin(c.t * 2.6)) * K
	else
		a.y = abs(sin(w)) * 0.75 * K * max(running, 0) + (if q < 0 then 0.2 * abs(sin(c.t * 6)) * K else 0)
	end
	a.yaw = if q < 0 then c.side * 2.3 elseif t > 0 then mix(0, c.side * 2.35, ease((t - 0.1) / 0.3)) else c.side * 2.3 * (1 - ease(q / 0.22))
	a.pitch = -0.42 * running * (1 - 0.75 * yell) + 0.35 * hill(v, 0, 0.3, 0.7, 1) * (1 - sunk)
	a.roll = 0.09 * sin(w) * running
	if t > 0 and once(c, "dunk") then
		Roadside.sound("splat", 0.8, 0.9, c.near)
		Roadside.sound("steam", 0.8, 1, c.near)
		Roadside.puff(tub * CF(0, 5 * K, 0), 26)
	end
	if t > 0.14 and once(c, "more") then
		Roadside.puff(tub * CF(0, 7.5 * K, 0), 20)
	end
	for i = 1, 4 do
		local s = (i - 2.5) * 0.9
		local go = t
		local y = (10 + 2 * (i % 2)) * go - 21 * go * go
		a:fly("Drop" .. i, if go > 0 and y > -5 then tub * CF(s * (1.6 + 3.2 * go) * K, (4.6 + y) * K, (1.8 * sin(i * 2.4)) * K) * A(0, 0, -s * go * 2) else AWAY)
	end
	-- Огонь на кончике хвоста: искра, огонёк, факел. Тянется назад от скорости.
	if q > SPARK and once(c, "spark") then
		Roadside.sound("sparkle", 0.8, 0.6, c.near)
	end
	if q > YELL and once(c, "yell") then
		Roadside.sound("fire", 0.9, 0.9, c.near)
		Roadside.sound("peep", 1.3, 0.8, c.near)
	end
	local tip = a.rig:node("Tail3") * V3(0, 1.45 * K, 1.9 * K)
	local flick = 0.12 * sin(q * 43) + 0.1 * sin(q * 71)
	local blown = CF(tip) * A(0.75 * running, 0, flick) * CF(0, 0.25 * flick * K, 0)
	a:fly("Fire1", if q > SPARK and q <= YELL - 0.04 then blown else AWAY)
	a:fly("Fire2", if q > YELL - 0.04 and t <= 0 then blown * CF(0, 0.4 * K * Roadside.spring((q - YELL) * 2, 12), 0) else AWAY)
	-- Кости.
	local see = Roadside.look(a, c.s.d, c.s.x, 1.5)
	local smug = hill(q, 0.2, 0.32, SNIFF - 0.06, SNIFF)
	local sniff = hill(q, SNIFF - 0.04, SNIFF + 0.02, SNIFF + 0.1, SNIFF + 0.14)
	local back = hill(q, SNIFF + 0.1, SNIFF + 0.18, YELL, YELL + 0.06)
	local bliss = if t > 0 then ease((t - 0.3) / 0.12) * (1 - hide) else 0
	local gasp = if t > 0 then hill(t, 0.05, 0.12, 0.26, 0.34) else 0
	a:bone("Spine", 0.1 * running * smug + 0.25 * yell + 0.12 * bliss, 0, 0.1 * sin(w) * running)
	a:bone("Head", 0.3 * running * (1 - yell) + 0.18 * sniff * sin(q * 60) + 0.2 * yell + 0.22 * bliss - 0.3 * hide, see * (0.75 * smug + 0.5 * (if q < 0 then 1 else 0) + 0.4 * calm) + c.side * 2.0 * back, 0.2 * yell * sin(q * 26) + 0.16 * bliss * sin(c.t * 3))
	a:bone("Jaw", -0.2 * smug - 0.85 * yell - 0.6 * gasp - 0.12 * bliss - 0.3 * back)
	local open = 0.15 + 0.55 * smug + 0.95 * yell * (0.8 + 0.2 * sin(q * 38)) + 0.7 * gasp - 0.35 * bliss + 0.9 * hide
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		local step = sin(w + (if m > 0 then pi else 0))
		a:bone("Frill" .. side, -0.5 * hide, m * 0.75 * (1 - open), 0)
		a:bone("Leg" .. side, 1.05 * step * running + 0.9 * hill(v, 0, 0.3, 0.8, 1) * (1 - sunk), 0, m * 0.1 * yell)
		a:bone("Foot" .. side, -0.55 * max(0, step) * running + 0.35 * running * max(0, -step) + 0.2 * v * (1 - sunk))
		a:bone("Arm" .. side, -0.7 * step * running * (1 - yell) + 2.3 * yell + 0.5 * bliss, 0, m * (0.2 + 0.7 * yell + 0.3 * yell * sin(q * 30 + m) + 0.95 * bliss))
		a:bone("Hand" .. side, 0.5 * running * (1 - yell) + 0.4 * bliss, 0, m * 0.3 * yell * sin(q * 34))
	end
	a:bone("Tail", -0.15 * running - 0.5 * sunk + 0.05 * sin(w * 2) * running, 0.25 * sin(w) * running * (1 - yell) + 0.2 * sin(c.t * 2) * (1 - running))
	a:bone("Tail2", -0.1 * running - 0.35 * yell - 0.75 * sunk, 0.35 * sin(w - 0.8) * running + 0.25 * sin(c.t * 2 - 0.8) * (1 - running))
	a:bone("Tail3", -0.2 * yell - 0.7 * sunk, 0.45 * sin(w - 1.6) * running + 0.3 * sin(c.t * 2 - 1.6) * (1 - running))
	lids(a, if yell > 0.3 or back > 0.4 or gasp > 0.4 then 0 else max(0.85 * bliss, max(0.4 * smug, blink(c.t, 1))))
end

return { camp, balloon, hotfoot } :: { any }
end
