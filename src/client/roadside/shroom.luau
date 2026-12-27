--!strict
-- Обочина грибного леса: сони на батуте, светляк-фонарщик, мышата на жуке. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- Ставит зверя в точку рамки foot: высота идёт в a.y.
local function seat(c: any, a: any, at: Vector3)
	local spot = Roadside.at(c.d, c.x):PointToObjectSpace(at)
	a.d, a.x, a.y = c.d - spot.Z, c.x + spot.X, spot.Y
end

-- БАТУТ. Две сони скачут на шляпке по очереди. С неба прилетает третья, толстая, животом вниз: шляпка плющится до земли, пауза,
-- и всех троих выстреливает. Маленькие раскрывают грибы-парашюты, толстая машет лапами и плюхается обратно. Парашютистки садятся ей на спину.
-- От хранителя прячутся под шляпку: лежит гриб на земле, наружу три хвоста, и они втягиваются по одному.
local SLAM, FIRE, FLOP, LAND = 0.34, 0.5, 1.22, 1.44
local bounce = { id = "bounce", cast = { "arrive_dormouse", "arrive_dormouse", "arrive_dormouse" }, tall = 2.5, each = { 3.1, 2.35, 2.35 }, aside = 48, broad = 30, pace = 1.3, room = { 70, 40 } }
function bounce.set(c: any)
	c.turn = c.side * 2.35
	for i, a in c.cast do
		a.s = if i == 1 then 0 elseif i == 2 then -1 else 1
		a.d, a.x, a.y, a.yaw = c.d, c.x, 0, c.turn
	end
end
function bounce.pose(c: any, _dt: number)
	if c.q < 0 and Roadside.due(LAND + 0.2) then
		c.q = 0
	end
	local q = c.q
	local U = 2.6 -- размер самого батута
	local far = Roadside.chase(c.d)
	if q > LAND + 0.25 and not c.scare and Roadside.feared(c.d, -8) then
		c.scare = q
		Roadside.sound("whoosh", 1.3, 0.5, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local foot = Roadside.at(c.d, c.x) * A(0, c.turn, 0)
	-- Прогиб шляпки: скачки, удар толстой, отдача, посадки.
	local beat = c.t * 1.35
	local function hop(k: number): (number, number) -- высота прыжка и нажим лапами
		local p = (beat + k * 0.5) % 1
		return if p > 0.26 then 4 * ((p - 0.26) / 0.74) * (1 - (p - 0.26) / 0.74) else 0, if p < 0.26 then sin(p / 0.26 * pi) else 0
	end
	local up2, dip2 = hop(0)
	local up3, dip3 = hop(1)
	local idle = 1 - ease((q - SLAM + 0.1) / 0.1)
	local sag = 0.85 * (dip2 + dip3) * idle
	local tilt = 0.09 * (dip3 - dip2) * idle
	if q > SLAM then
		sag += 3.1 * ease((q - SLAM) / 0.08) * (1 - ease((q - FIRE) / 0.05))
	end
	local function ring(at: number, size: number, rate: number)
		local u = q - at
		return if u > 0 then size * exp(-u * 6) * sin(u * rate) else 0
	end
	sag += ring(FIRE + 0.03, -1.9, 26) + ring(FLOP, 2.6, 21) + ring(LAND, 0.8, 24) + ring(LAND + 0.14, 0.8, 24)
	-- Накрылись: шляпка падает до земли и подпрыгивает от дрожи под ней.
	local shut = ease((z - 0.12) / 0.16)
	local shiver = if z > 0.3 then 0.05 * sin(q * 44) * (1 - calm) else 0
	local peep = calm * (0.5 + 0.5 * sin(c.t * 2)) * 0.7
	local top = mix(5.4 - sag, 2.75 + shiver + peep, shut) + 1.5 * hill(z, 0, 0.1, 0.12, 0.26)
	local cap = foot * CF(0, top * U, 0) * A(ring(FLOP, 0.12, 19), 0, tilt + 0.05 * shut * sin(q * 9) * (1 - calm))
	local prop = c.cast[1]
	prop:fly("Cap", cap)
	for i = 1, 3 do
		local step = max(-0.9, (top - 3.7) / 2)
		prop:fly("Stem" .. i, if shut < 0.9 then foot * CF(0, ((i - 1) * step - 0.2) * U, 0) * A(0, i * 0.7, tilt * (i - 1) * 0.4) else AWAY)
	end
	for i = 2, 3 do
		for _, name in { "Cap", "Stem1", "Stem2", "Stem3" } do
			c.cast[i]:fly(name, AWAY)
		end
	end
	prop:fly("Para", AWAY)
	if q > SLAM and once(c, "slam") then
		Roadside.sound("land", 0.8, 0.9, c.near)
		Roadside.puff(foot * CF(0, 1, 0), 18)
	end
	if q > FIRE and once(c, "fire") then
		Roadside.sound("boing", 0.6, 1, c.near)
		Roadside.sound("whoosh", 1.2, 0.7, c.near)
	end
	if q > FLOP and once(c, "flop") then
		Roadside.sound("boing", 0.9, 0.8, c.near)
	end
	for i, a in c.cast do
		local K, s = a.k, a.s
		local fat = i == 1
		local w = q * 24 + i * 2
		local at: Vector3
		local pitch, roll, spin = 0, 0, 0
		local air, panic, press, lie, glide = 0, 0, 0, 0, 0
		if fat then
			-- Падает, лежит в яме, летит вверх кувырком, шлёпается обратно на живот.
			if q < SLAM then
				local u = clamp(q / SLAM, 0, 1)
				at = cap * V3(0, 58 * (1 - u * u), 0)
				pitch, panic, air = -1.45, 1, 1
				if q < 0 then
					at = V3(0, -900, 0)
				end
			elseif q < FIRE then
				at = cap.Position
				pitch, lie = -1.45, 1
			elseif q < FLOP then
				local u = (q - FIRE) / (FLOP - FIRE)
				at = (cap * CF(0, 34 * 4 * u * (1 - u), 0)).Position
				pitch, panic, air = -1.45 - 2 * pi * ease((u - 0.1) / 0.8), 1, 1
			else
				at = cap.Position
				pitch, lie = -1.45, 1
			end
			-- Лежит животом: спина вверх, центр тела над серединой шляпки.
			at += (foot * CF(0, 0, 0)):VectorToWorldSpace(V3(0, 1.35 * K * abs(sin(pitch)), 2.6 * K * -sin(pitch)))
		else
			local side = s * 3.0 * U
			if q < SLAM then
				local up = if i == 2 then up2 else up3
				press = (if i == 2 then dip2 else dip3) * idle
				at = cap * V3(side, -0.35 * U + up * 9.5 * mix(1, 0.35, ease(q / 0.2)), 0)
				air = min(1, up * 1.6)
			elseif q < FIRE then
				at = cap * V3(side, -0.35 * U + 1.2 * abs(sin((q - SLAM) * 20)), 0)
				panic = 0.5
			else
				-- Выстрел вверх, кувырок, парашют раскрылся, спускается маятником на спину толстой.
				local t = q - FIRE
				local down = LAND + (i - 2) * 0.14 - FIRE
				local u = clamp(t / down, 0, 1)
				local peak = 0.36
				local h = if u < peak then sin(u / peak * pi / 2) else 1 - ((u - peak) / (1 - peak)) ^ 1.25
				local swing = sin(t * 6 + i * 2) * ease((u - peak) / 0.15) * (1 - ease((u - 0.8) / 0.2))
				local home = V3(s * 1.0 * U, 2.65 * prop.k, 0)
				local from = V3(side, 0, 0)
				local out = V3(s * 6.2 * U, 0, 0)
				local path = if u < peak then from:Lerp(out, ease(u / peak)) else out:Lerp(home, ease((u - peak) / (1 - peak)))
				at = (foot * CF(0, 5.4 * U, 0) * CF(path)) * V3(1.6 * swing, h * (38 + 5 * (i - 2)), 0)
				if u >= 1 then
					at = cap * (home + V3(0, 0.5 * abs(sin((t - down) * 14)) * exp(-(t - down) * 6) * U, 0))
				end
				glide = hill(u, peak - 0.06, peak + 0.04, 0.96, 1)
				spin = -2 * pi * ease(u / peak) * (if i == 2 then 1 else -1)
				if u >= peak then
					spin = 0
				end
				roll = 0.28 * swing
				panic = 1 - ease((u - peak) / 0.06)
				air = if u < 1 then 1 else 0
			end
		end
		local para = CF(at) * foot.Rotation * A(0, 0, roll) * CF(0, 8.6 * K, 0)
		if not fat then
			local pop = Roadside.spring((q - FIRE - 0.2) * 2, 10)
			if glide > 0.02 then
				a:fly("Para", para * CF(0, (pop - 1) * K, 0) * A(0, q * 1.4 * s, 0.06 * sin(q * 13)))
			elseif q > LAND + 0.1 then -- сложенный гриб воткнут в землю рядом
				a:fly("Para", foot * CF(s * 7.6 * U, 4.7 * K, 1.5 * U * s) * A(0.14 * s, 0, -0.2 * s))
			else
				a:fly("Para", AWAY)
			end
			if q > FIRE + 0.22 and once(a, "pop") then
				Roadside.sound("peep", 1 + 0.2 * i, 0.6, c.near)
			end
			if q > LAND + (i - 2) * 0.14 and once(a, "land") then
				Roadside.sound("boing", 1.2 + 0.2 * i, 0.5, c.near)
			end
		end
		-- Под шляпку: нырок с краю, лежат хвостами наружу.
		local dive = ease((z - (i - 1) * 0.03) / 0.16)
		if z > 0 then
			local angle = (i - 2) * 1.35 + 0.35 * c.side
			local out = foot * A(0, angle, 0)
			at = at:Lerp((out * CF(0, 0.35 * K, (-1.6 - 1.1 * calm) * U)).Position, dive)
			pitch = mix(pitch, -1.3 * (1 - 0.25 * calm), dive)
			a.yaw = c.turn + (angle + pi) * dive
			roll, spin, panic, lie, air = roll * (1 - dive), 0, 0, 0, 0
		else
			a.yaw = c.turn
		end
		seat(c, a, at)
		a.pitch, a.roll = pitch + spin, roll
		local see = Roadside.look(a, c.s.d, c.s.x, 1.2)
		local awe = if fat then 0 else hill(q, 0.02, 0.1, SLAM, SLAM + 0.05) -- малые задрали головы
		local done = if q > LAND + 0.2 then ease((q - LAND - 0.2) / 0.12) * (1 - dive) else 0
		a:bone("Spine", 0.1 * press + 0.22 * lie, 0, 0.08 * sin(w * 0.4) * panic)
		a:bone("Head", 0.12 * sin(beat * 2 * pi) * idle * (1 - lie) + 0.75 * awe + 0.95 * lie + 0.2 * panic - 0.35 * glide + 0.5 * dive, see * (0.35 + 0.35 * done) * (1 - dive) * (1 - awe), 0.12 * panic * sin(w) + 0.14 * done * sin(q * 9 + i))
		a:bone("Jaw", -0.25 * awe - 0.65 * panic - 0.35 * done - 0.15 * glide)
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local flap = sin(w + (if m > 0 then pi else 0))
			local wave = done * (0.5 + 0.5 * sin(q * 15 + m))
			a:bone("Arm" .. side, 0.3 * air + 0.5 * panic * flap + 2.55 * glide + 0.9 * awe + (if fat then 1.5 * lie else 2.3 * done), 0, m * (0.25 + 0.9 * panic + 0.45 * air * (1 - glide) - 0.35 * glide + 0.6 * wave))
			a:bone("Hand" .. side, 0.3 * glide + 0.4 * panic * flap)
			a:bone("Leg" .. side, 0.55 * press - 0.35 * air * (1 - glide) + 0.55 * panic * -flap + (0.3 + 0.35 * sin(q * 5 + m)) * glide - 0.5 * lie + 0.45 * done * (if fat then 0 else 1), 0, m * (0.15 + 0.35 * panic + 0.4 * lie))
			a:bone("Ear" .. side, 0.35 * press - 0.3 * air, 0, m * (0.25 * air - 0.2 * press + 0.35 * dive))
		end
		local quake = if z > 0.3 then (1 - calm) * sin(q * 40 + i) else 0
		-- Хвосты под шляпкой втягиваются по одному.
		local gone = if c.scare then ease((z - 0.75 - 0.22 * i) / 0.12) * (1 - calm) else 0
		a:bone("Tail", -0.25 * air + 0.5 * press + 0.35 * lie + 0.75 * dive - 0.5 * gone + 0.1 * quake, 0.2 * sin(c.t * 4 + i), 0.12 * quake)
		a:bone("Tail2", -0.3 * air + 0.55 * press + 0.2 * sin(c.t * 4 + i - 1) - 0.55 * dive - 0.6 * gone + 0.12 * quake, 0.2 * sin(c.t * 4 + i - 1), 0.15 * quake)
		if gone > 0 then
			a.y -= 0.0
			local back = (Roadside.at(a.d, a.x) * A(0, a.yaw, 0)):VectorToWorldSpace(V3(0, 0, -2.6 * K * gone))
			local p = (Roadside.at(a.d, a.x) * CF(0, a.y, 0)).Position + back
			seat(c, a, p)
		end
		lids(a, if panic > 0.4 or awe > 0.3 then 0 elseif dive > 0.5 then 1 - calm elseif fat and lie > 0.5 and q < LAND then 0.8 else blink(c.t, i))
	end
end

-- ФОНАРЩИК. Светляк летит вдоль ряда погасших грибов и включает их задом: дзынь, дзынь, дзынь. Четвёртый не горит. Стукнул ещё раз, заглянул
-- в колпак, пнул двумя ногами: фонарь зажёгся, а сам он погас. Оглядел тёмный зад, толкнул фонарь обратно, и всё поменялось местами.
-- От хранителя гаснут все разом, фонарщик повис в колпаке четвёртого вверх ногами.
local TAP = { 0.22, 0.46, 0.7, 0.94 }
local AGAIN, PEER, KICK, SWAP = 1.12, 1.22, 1.62, 2.02
local TALL = { 9.5, 8.2, 10.4, 8.8 }
local lamps = { id = "lamps", cast = { "arrive_firefly" }, tall = 3.0, aside = 46, broad = 24, pace = 1.35, room = { 84, 56 } }
local STEP = 21
function lamps.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y, a.yaw = c.d - 2.1 * STEP, c.x, 20, 0
end
function lamps.pose(c: any, _dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(KICK + 0.2, 22) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d + 1.5 * STEP)
	if q > KICK + 0.3 and not c.scare and Roadside.feared(c.d + 1.5 * STEP, -8) then
		c.scare = q
		Roadside.sound("snap", 0.8, 0.8, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	-- Обмен светом с четвёртым: пнул, горит фонарь; толкнул, горит зад. И так, пока видно.
	local turns = if q < KICK then 0 else 1 + math.floor((q - KICK) / (SWAP - KICK))
	local beat = if q < KICK then -1 else (q - KICK) % (SWAP - KICK)
	local lampOn = turns % 2 == 1
	-- Фонари: колпаком вдоль дороги к саням, каждый качается от своего удара.
	local spots = {}
	for i = 1, 4 do
		local hit = q - TAP[i]
		if i == 4 then
			if q > AGAIN then
				hit = q - AGAIN
			end
			if q > KICK then
				hit = beat
			end
		end
		local rock = if hit > 0 then 0.17 * exp(-hit * 4.5) * sin(hit * 19) else 0
		local stand = Roadside.at(c.d + (i - 2.5) * STEP, c.x + c.side * 1.5) * A(0, c.side * 2.2 - pi / 2, 0)
		local spot = stand * A(0, 0, -rock + 0.015 * sin(c.t * 1.6 + i))
		spots[i] = spot
		a:fly("Post" .. i, spot)
		local on = if i == 4 then lampOn elseif q > TAP[i] then hit > 0.09 or hit % 0.05 < 0.03 else false
		if c.scare then
			on = if calm > 0.2 + 0.2 * i then true else on and z < 0.04 * (5 - i)
			if i == 4 then
				on = on and calm < 0.2
			end
		end
		a:fly("Lit" .. i, if on then spot else AWAY)
		if q > TAP[i] and once(c, "tap" .. i) then
			if i < 4 then
				Roadside.sound("glass", 0.8 + 0.22 * i, 0.7, c.near)
				Roadside.sound("sparkle", 0.9 + 0.15 * i, 0.5, c.near)
			else
				Roadside.sound("bong", 0.7, 0.6, c.near)
			end
		end
	end
	if q > AGAIN and once(c, "again") then
		Roadside.sound("bong", 0.8, 0.7, c.near)
	end
	if q > KICK and once(c, "swap" .. turns) then
		Roadside.sound(if lampOn then "glass" else "sparkle", if lampOn then 1.7 else 1.2, 0.8, c.near)
		Roadside.sound("snap", 1.2, 0.6, c.near)
		Roadside.puff(spots[4] * CF(2.6 * K, (TALL[4] - 2.5) * K, 0), 10)
	end
	-- Полёт: дугой от фонаря к фонарю, у каждого разворот и толчок задом.
	local function bell(i: number): Vector3 -- где он висит, чтобы достать задом до колпака
		return V3(c.x - c.side * 3.4 * K, (TALL[i] - 3.4) * K, c.d + (i - 2.5) * STEP - 2.4 * K)
	end
	local from, to, u = V3(c.x - c.side * 4 * K, (TALL[1] - 2.2 + 0.4 * sin(c.t * 2.4)) * K, c.d - 2.9 * STEP), bell(1), clamp(q / TAP[1], 0, 1)
	for i = 2, 4 do
		if q > TAP[i - 1] then
			from, to, u = bell(i - 1), bell(i), clamp((q - TAP[i - 1]) / (TAP[i] - TAP[i - 1]), 0, 1)
		end
	end
	local p = from:Lerp(to, ease(u)) + V3(0, 2.0 * K * sin(u * pi) * (if q < 0 then 0 else 1), 0)
	local bump, twirl = 0, 0 -- толчок задом: разворот спиной к фонарю и выпад
	for i = 1, 4 do
		bump = max(bump, hill(q, TAP[i] - 0.09, TAP[i], TAP[i] + 0.03, TAP[i] + 0.1))
	end
	bump = max(bump, hill(q, AGAIN - 0.07, AGAIN, AGAIN + 0.03, AGAIN + 0.1))
	local peer = hill(q, PEER, PEER + 0.12, KICK - 0.2, KICK - 0.1)
	local kick = hill(q, KICK - 0.07, KICK, KICK + 0.04, KICK + 0.14)
	local wind = hill(q, KICK - 0.2, KICK - 0.1, KICK - 0.06, KICK)
	local shove = 0
	if q > KICK + 0.2 then
		local left = (SWAP - KICK) - beat
		local back = hill(-left, -0.08, 0, 0.02, 0.1) + (if beat < 0.1 then 1 - ease(beat / 0.1) else 0)
		if (if left < 0.1 then turns else turns - 1) % 2 == 1 then
			shove = min(1, back)
		else
			kick = max(kick, min(1, back))
		end
	end
	local base4 = bell(4)
	if q > TAP[4] then
		p = base4
	end
	p += V3(0, 0, (1.7 * bump + 1.7 * shove + 0.9 * kick - 1.6 * wind) * K)
	p = p:Lerp(V3(c.x - c.side * 1.0 * K, 0.2, base4.Z + 1.5 * K), peer) -- встал под колпак и смотрит вверх
	local bob = 0.35 * sin(q * 9) * K * (1 - peer)
	a.d, a.x, a.y = p.Z, p.X, max(0, p.Y + bob)
	local hang = if c.scare then ease(z / 0.16) * (1 - calm) else 0
	-- Лицом по ходу; толкает задом, значит спиной к колпаку.
	local face = if q < 0 then c.side * 2.2 else mix(0, c.side * 2.75, max(max(bump, shove), ease((q - TAP[4]) / 0.1) * 0.8))
	a.yaw = mix(mix(face, c.side * 0.5, kick + wind), c.side * 2.2, peer)
	a.pitch = -0.32 * sin(u * pi) * (if q > 0 then 1 else 0) * (1 - bump) + 0.42 * (bump + shove) + 0.95 * kick - 0.25 * wind
	a.roll = 0.1 * sin(q * 5) * (1 - peer)
	if hang > 0 then
		local cup = spots[4] * CF(2.6 * K, (TALL[4] - 0.4) * K, 0)
		local rel = Roadside.at(c.d + 1.5 * STEP, c.x):PointToObjectSpace(cup.Position)
		a.d = mix(a.d, c.d + 1.5 * STEP - rel.Z, hang)
		a.x = mix(a.x, c.x + rel.X, hang)
		a.y = mix(a.y, rel.Y + (0.5 + 0.06 * sin(q * 40)) * K, hang)
		a.yaw = c.side * 2.2
		a.roll = pi * hang
		a.pitch = 0
	end
	-- Свет сзади: пульсирует, на толчке отдан фонарю.
	local own = if c.scare then calm > 0.2 elseif q < KICK then true else not lampOn
	a:fly("Bulb", if own then a.rig:node("Bum") * CF(0, 0, 0.12 * K * sin(c.t * 7)) else AWAY)
	local flying = 1 - max(peer, hang)
	local buzz = sin(c.t * 95)
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		a:move("Flap" .. side, V3(0, 0, 0), 0.2, -m * (0.9 - 0.75 * flying), m * (0.45 * buzz * flying + 0.1))
		a:bone("Ely" .. side, -0.35 * flying, m * 0.75 * flying, m * 0.3 * flying)
		a:bone("Ant" .. side, 0.18 * sin(c.t * 8 + m) - 0.35 * bump + 0.3 * wind, 0, m * 0.15 * sin(c.t * 6))
		a:bone("Arm" .. side, 0.35 + 1.5 * peer + 0.5 * wind - 0.7 * kick + 2.2 * hang, 0, m * (0.4 + 0.5 * bump + 0.5 * kick))
		a:bone("Leg" .. side, 0.35 * flying * (1 - kick) + 1.75 * kick - 0.4 * wind + 0.15 * sin(c.t * 5 + m) * flying, 0, m * 0.12)
	end
	a:bone("Bum", 0.25 * sin(c.t * 5) * flying * 0.4 - 0.55 * (bump + shove) + 0.35 * peer, 0.3 * sin(q * 10) * (1 - peer) * 0.3)
	local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
	local sulk = if q > KICK + 0.12 and not c.scare then 1 else 0 -- оглядывается на свой зад
	a:bone("Head", 0.1 + 0.85 * peer - 0.15 * bump + 0.2 * hang, see * 0.6 * (1 - peer) * (1 - sulk) * (1 - 0.6 * bump) + c.side * -1.15 * sulk * (1 - kick) * (1 - shove), 0.35 * peer * sin(q * 14) + 0.12 * sin(c.t * 3))
	a:bone("Jaw", -0.15 - 0.4 * hill(q, TAP[4] + 0.05, TAP[4] + 0.12, AGAIN - 0.08, AGAIN) - 0.45 * kick - 0.35 * sulk * (if lampOn then 1 else 0))
	lids(a, if hang > 0.4 then (if (q * 0.7) % 1 < 0.75 then 0 else 1) elseif wind > 0.4 then 0.6 else max(0.35 * peer, blink(c.t, 1)))
end

-- СМЕЛЬЧАК. Большой мышонок правит жуком-рогачом, маленький болтается сзади. Газ, свечка на задних лапах, малыш летит флажком за хвостом старшего.
-- Жук раскрыл крылья и взлетел. Наверху защёлкнул их обратно: все трое замерли, посмотрели вниз и шлёпнулись. Мышата упали в седло наоборот,
-- и правит теперь маленький. От хранителя жук прижимается к земле, мышата за ним, видны одни уши.
local REV, GO, FLYUP, SHUTTER, DROP, PLOP = 0.02, 0.3, 0.82, 1.42, 1.6, 1.84
local ride = { id = "ride", cast = { "arrive_beetle", "arrive_mouse", "arrive_mouse" }, tall = 2.3, each = { 2.4, 2.15, 1.7 }, aside = 45, broad = 28, late = 0.7, pace = 1.1, room = { 90, 96 } }
function ride.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.y, a.step = c.d - 62, c.x, 0, 0, 0
	for i = 2, 3 do
		c.cast[i].d, c.cast[i].x, c.cast[i].y = a.d, a.x, 10
	end
end
function ride.pose(c: any, dt: number)
	local a, big, small = c.cast[1], c.cast[2], c.cast[3]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 1.5 * c.v then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	if q > PLOP + 0.45 and not c.scare and Roadside.feared(a.d) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local low = ease(z / 0.14) * (1 - 0.5 * calm)
	local full = 0.74 * c.v
	if z > 0 then
		a.run *= exp(-dt * 7)
	elseif q > GO then
		a.run = full * ease((q - GO) / 0.3) * (1 - 0.5 * hill(q, PLOP - 0.04, PLOP + 0.04, PLOP + 0.1, PLOP + 0.4))
	end
	a.d += a.run * dt
	a.step += (2 + 0.3 * a.run / K) * dt
	local w = a.step * 2.1
	local rev = hill(q, REV, REV + 0.1, GO - 0.02, GO + 0.06)
	local wheelie = hill(q, GO, GO + 0.12, GO + 0.36, GO + 0.52)
	local open = hill(q, FLYUP - 0.12, FLYUP, SHUTTER, SHUTTER + 0.05)
	local stuck = hill(q, SHUTTER + 0.02, SHUTTER + 0.05, DROP, DROP + 0.04) -- повисли и смотрят вниз
	local top = 7.2 * K
	local high = if q < FLYUP then 0 elseif q < DROP then top * ease((q - FLYUP) / 0.45) + 0.4 * K * sin(q * 14) * open else top * (1 - clamp((q - DROP) / (PLOP - DROP), 0, 1) ^ 2)
	local splat = if q > PLOP then exp(-(q - PLOP) * 6) else 0
	local ground = if high <= 0.01 then 1 else 0
	local running = ease((q - GO) / 0.15) * ground * (1 - ease(z / 0.1)) * (1 - ease(splat * 2 - 0.2))
	a.y = high + abs(sin(w)) * 0.28 * K * running - (1.15 * splat + 1.45 * low) * K * ground + 0.12 * K * rev * sin(q * 70)
	a.yaw = if q < 0 then c.side * 0.9 else c.side * 0.9 * (1 - ease(q / 0.25)) + c.side * 0.95 * low
	a.pitch = 0.52 * wheelie + 0.1 * rev + 0.12 * open * sin(q * 6) + 0.25 * hill(q, FLYUP, FLYUP + 0.1, FLYUP + 0.25, FLYUP + 0.5) - 0.16 * hill(q, DROP, DROP + 0.05, PLOP - 0.03, PLOP)
	a.roll = 0.05 * sin(w) * running + 0.16 * open * sin(q * 7)
	-- Свечка на задних лапах: поворот вокруг них, иначе хвост уходит под землю.
	a.y += 3.4 * K * sin(max(0, a.pitch)) * ground
	if q > REV and once(c, "rev") then
		Roadside.sound("snore", 1.8, 0.7, c.near)
	end
	if q > GO and once(c, "go") then
		Roadside.sound("whoosh", 1, 0.9, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 4 * K), 18)
	end
	if q > FLYUP and once(c, "up") then
		Roadside.sound("snap", 1.2, 0.8, c.near)
		Roadside.sound("snore", 2.4, 0.8, c.near)
	end
	if q > SHUTTER and once(c, "shut") then
		Roadside.sound("snap", 0.8, 0.9, c.near)
	end
	if q > DROP and once(c, "drop") then
		Roadside.sound("peep", 0.8, 0.7, c.near)
	end
	if q > PLOP and once(c, "plop") then
		Roadside.sound("land", 0.9, 1, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 24)
	end
	local see = Roadside.look(a, c.s.d, c.s.x, 1)
	local buzz = sin(c.t * 90)
	a:bone("Head", 0.12 * sin(w * 2) * running - 0.4 * stuck + 0.2 * open - 0.25 * splat + 0.1 * rev * sin(q * 60), see * 0.35 * (1 - stuck), 0.06 * sin(w) * running)
	a:bone("Jaw", -0.5 * stuck - 0.35 * splat - 0.2 * wheelie)
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		a:bone("Horn" .. side, -0.2 * splat + 0.12 * rev * sin(q * 48 + m), 0, m * 0.1 * sin(c.t * 2))
		a:bone("Rein" .. side, 0.06 * sin(q * 20 + m) * running)
		a:bone("Ant" .. side, 0.2 * sin(c.t * 7 + m) + 0.3 * low * sin(q * 40), 0, m * 0.2 * sin(c.t * 5))
		a:bone("Ely" .. side, -0.6 * open, m * 1.0 * open, m * 0.65 * open)
		a:move("Flap" .. side, V3(0, -1.0 * (1 - open), 0), 0, -m * 1.42 * (1 - open), m * (0.1 + 0.55 * buzz) * open)
		for j, leg in { "F", "M", "B" } do
			local phase = w + (if (j % 2 == 0) == (m > 0) then pi else 0)
			local step = sin(phase)
			local up = max(0, cos(phase))
			local paddle = if ground == 0 then 1 else 0 -- в воздухе гребёт всеми шестью
			local lift = 0.35 * up * running + 0.4 * wheelie * (if j < 3 then 1 else 0) + 0.25 * paddle * sin(q * 26 + j) + 0.62 * splat + 0.62 * low
			a:bone("Leg" .. leg .. side, 0, m * (0.42 * step * running + 0.35 * paddle * cos(q * 26 + j * 1.2) + 0.3 * wheelie * sin(q * 30 + j)), m * lift)
			a:bone("Shin" .. leg .. side, 0, 0, m * (-0.2 * up * running + 0.75 * splat + 0.75 * low - 0.3 * paddle))
		end
	end
	lids(a, if stuck > 0.3 then 0 else max(0.9 * max(splat, low * (1 - calm)), blink(c.t, 1)))
	-- Мышата. Рамка седла та же, что у жука.
	local deck = Roadside.at(a.d, a.x) * CF(0, a.y, 0) * CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll) * CF(0, 4.6 * K, 0)
	local swap = clamp((q - DROP) / (PLOP + 0.22 - DROP), 0, 1) -- летят над седлом и садятся наоборот
	for i, b in { big, small } do
		local k = b.k
		local first = i == 1
		local mine, other = if first then -1.15 else 1.3, if first then 1.5 else -0.95
		local along = mix(mine, other, ease(swap))
		local over = 4 * swap * (1 - swap) * (if first then 3.4 else 5.4)
		-- Малыш на свечке летит сзади, вытянувшись, и держится за хвост старшего.
		local flag = if first then 0 else hill(q, GO + 0.04, GO + 0.16, FLYUP + 0.12, FLYUP + 0.3)
		local hop = 0.35 * abs(sin(w + i)) * running
		local spot = deck * CF((if first then 0.5 else -0.5) * sin(swap * pi) * 2, (over + hop) * K, along * K) * CF(0, 2.6 * k * flag, 2.6 * k * flag) * A(-1.35 * flag + 0.1 * flag * sin(q * 30), 0, 0.25 * flag * sin(q * 22))
		if q > DROP then
			spot *= A(0, (if first then 1 else -1) * 2 * pi * ease(swap), 0)
		end
		if z > 0 then -- спрыгнули за жука, от дороги
			local lee = Roadside.at(a.d, a.x) * A(0, c.side * 2.0, 0) * CF((if first then -1.5 else 1.6) * K, (0.1 + 0.25 * calm) * K, 5.1 * K)
			local u = clamp(z / 0.24, 0, 1)
			spot = spot:Lerp(lee, ease(u)) + V3(0, 14 * u * (1 - u), 0)
		end
		local rel = Roadside.at(a.d, a.x):ToObjectSpace(spot)
		b:fly("Body", spot * CF(0, 0.9 * k, 0))
		b.d, b.x, b.y, b.yaw = a.d - rel.Z, a.x + rel.X, max(0, rel.Y), 0
		local hide = ease((z - 0.1) / 0.14) * (1 - 0.8 * calm)
		local fall = if q > DROP then hill(swap, 0, 0.15, 0.75, 0.95) else 0
		local drive = if (first and swap < 0.5) or (not first and swap >= 0.5) then 1 else 0
		local proud = if q > PLOP + 0.25 then drive * (1 - ease(z / 0.05)) else 0
		local gone = if q > PLOP + 0.25 then 1 - drive else 0
		local look = Roadside.look({ d = b.d, x = b.x, yaw = a.yaw }, c.s.d, c.s.x, 1.2)
		b:bone("Spine", 0.22 * rev + 0.3 * wheelie * drive - 0.18 * running * drive - 0.55 * hide + 0.1 * sin(w * 2 + i) * running, 0, 0.12 * sin(w + i) * running + 0.1 * proud * sin(q * 8))
		b:bone("Head", 0.1 - 0.55 * stuck + 0.35 * fall + 0.45 * flag - 0.3 * hide + 0.15 * proud, look * 0.55 * (1 - stuck) * (1 - flag) * (1 - hide), 0.12 * sin(w + i) * running + 0.3 * gone * sin(q * 5))
		b:bone("Jaw", -0.1 - 0.7 * flag - 0.6 * fall - 0.3 * stuck - 0.35 * proud - 0.3 * wheelie)
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local air = max(fall, 0)
			b:bone("Arm" .. side, 0.55 + 0.35 * drive + 0.35 * rev * sin(q * 48 + m) * drive + 1.6 * flag + air * (0.9 + 0.7 * sin(q * 34 + m)) - 0.2 * stuck + (if first then 0 else 0.5 * (1 - flag) * (1 - drive)), 0, m * (0.1 + 0.9 * air + 0.75 * stuck - 0.15 * flag))
			b:bone("Hand" .. side, 0.25)
			b:bone("Leg" .. side, 0.75 * (1 - flag) * (1 - hide) - (0.5 + 0.35 * sin(q * 30 + m)) * flag - 0.5 * air, 0, m * (0.75 * (1 - flag) * (1 - hide) + 0.3 * air))
			b:bone("Ear" .. side, -0.55 * ease(a.run / full) * (1 - fall) - 0.3 * flag + 0.1 * sin(q * 25 + m) * running, 0, m * (0.25 * stuck - 0.35 * fall + 0.15 * hide * sin(q * 40)))
		end
		local wind = ease(a.run / full)
		for j = 1, 3 do -- шарф: на ходу по ветру, стоя висит
			b:bone("Scarf" .. j, (if j == 1 then -1.25 else -0.12) * (1 - wind) * (1 - fall) + 0.28 * wind * sin(q * 17 - j * 1.1 + i) + 0.7 * fall * (if j == 1 then 1 else 0.2), 0.22 * wind * sin(q * 13 - j + i))
		end
		b:bone("Tail", -0.3 * wind + 0.2 * sin(q * 9 + i) * wind, 0.25 * sin(c.t * 3 + i))
		b:bone("Tail2", 0.3 * sin(q * 9 + i - 1) * wind, 0.35 * sin(c.t * 3 + i - 0.9))
		lids(b, if flag > 0.4 or fall > 0.3 or stuck > 0.3 then 0 elseif hide > 0.6 then 1 else max(0.35 * proud, blink(c.t, i + 1)))
	end
end

return { bounce, lamps, ride } :: { any }
end
