--!strict
-- Обочина лесного мира: качели, караван, смельчак. d растёт по ходу саней, side: с какой стороны дороги идёт сценка.
-- yaw 0 смотрит вперёд по дороге, больше нуля влево. Всё считается от c.q (секунды с завязки) или от расстояния до саней и хранителя.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, spring, mix, hill, lids, blink, once = Roadside.ease, Roadside.spring, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- КАЧЕЛИ. Две белки качаются на доске через бревно. Сани рядом: одна подпрыгивает и приземляется на свой конец, другую подбрасывает,
-- и так всё выше, с сальто. От топота хранителя взлетают обе разом, слетаются над бревном и сидят обнявшись, пока не пробежит.
local ARM = 7.2 -- от бревна до белки, в мерках модели
local TILT = 0.3
local HOPS = { { 0, 8 }, { 0.72, 11 }, { 1.52, 15 }, { 2.42, 18 }, { 3.4, 14 }, { 4.26, 11 }, { 5.04, 9 }, { 5.76, 9 }, { 6.5, 9 }, { 7.24, 9 } } -- когда толкнуло и как высоко

local swing = { id = "swing", cast = { "arrive_squirrel", "arrive_squirrel" }, broad = 26, pace = 1.15, tall = 2.5, aside = 39.5, room = { 30, 30 } }
function swing.set(c: any)
	for i, a in c.cast do
		a.d, a.x, a.yaw, a.y = c.d, c.x, if i == 1 then pi else 0, 0
		c.turn = c.side * 0.95 -- доска наискось к дороге: из саней обе белки видны порознь
	end
end
function swing.pose(c: any, _dt: number)
	local first = c.cast[1]
	local K = first.k
	if c.q < 0 and Roadside.due(2.2) and (sin(2.6 * c.t) > 0.9 or Roadside.due(1.6)) then -- лучше в миг, когда первая внизу
		c.q = 0
		c.first = -TILT * sin(2.6 * c.t) * 0.8
		Roadside.sound("peep", 1.3, 0.5, c.near)
	end
	if c.q >= HOPS[#HOPS][1] then -- сани ползут, толчки кончились: последние два идут по кругу
		local back = HOPS[#HOPS][1] - HOPS[#HOPS - 2][1]
		c.q -= back
		c.scare = c.scare and c.scare - back
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	local n = 0
	for i, h in HOPS do
		if q >= h[1] then
			n = i
		end
	end
	if q > 1 and not c.scare and Roadside.feared(c.d) then
		c.scare = q
		c.from = {}
		for i, a in c.cast do
			c.from[i] = V3(a.along, a.y, a.pitch % (2 * pi))
		end
		Roadside.sound("timber", 1.3, 0.6, c.near)
		Roadside.sound("peep", 1.6, 0.6, c.near)
	end
	-- Наклон доски: больше нуля поднимает дальний конец, там первая.
	local tilt = -TILT * sin(2.6 * c.t) * 0.8
	local since = 0
	if q >= 0 then
		since = q - HOPS[n][1]
		local to = if n % 2 == 1 then TILT else -TILT -- нечётный толчок подбрасывает первую
		local was = if n == 1 then c.first else -to
		tilt = mix(was, to, min(1, since / 0.09)) + 0.07 * exp(-since * 7) * sin(since * 38)
	end
	if c.scare then
		tilt = mix(tilt, 0, ease((q - c.scare) / 0.2)) + 0.06 * exp(-(q - c.scare) * 4) * sin((q - c.scare) * 26)
	end
	local ground = Roadside.at(c.d, c.x)
	local foot = ground * A(0, c.turn, 0)
	local pivot = foot * CF(0, 3.35 * K, 0) * A(tilt, 0, 0)
	first:fly("Log", foot * A(0, 0, 0.02 * sin(q * 30) * (if c.scare then exp(-(q - c.scare) * 4) else 0)))
	first:fly("Plank", pivot)
	c.cast[2]:fly("Log", AWAY)
	c.cast[2]:fly("Plank", AWAY)
	for i, a in c.cast do
		a:fly("Nut", AWAY)
		local s = if i == 1 then 1 else -1 -- первая на дальнем конце
		local seat = pivot * V3(0, 0.3 * K, -s * ARM * K)
		local rel = foot:PointToObjectSpace(seat)
		local d, y = -rel.Z, rel.Y
		local turnTo = c.turn + (if i == 1 then pi else 0)
		a.yaw = turnTo
		local lean = -s * tilt
		local pitch: number, up: number, wing: number, legs: number, tail: number, jaw: number, shut: number, bend: number = lean, 0, 0.12, 0, 0, 0, blink(c.t, i), 0
		local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
		local wave = 0
		if q >= 0 then
			local flies = (n % 2 == 1) == (i == 1)
			local long = HOPS[n + 1][1] - HOPS[n][1]
			local u = clamp(since / long, 0, 1)
			if flies then
				-- Толчок вытягивает, посередине сальто клубком, к посадке лапы вниз и хвост парашютом.
				local tuck = hill(u, 0.12, 0.3, 0.55, 0.75)
				local over = ease((u - 0.1) / 0.68)
				y += HOPS[n][2] * 4 * u * (1 - u)
				pitch = lean * (1 - ease(u / 0.12)) + (if HOPS[n][2] > 10 then 2 * pi * over else 0.3 * sin(2 * pi * u)) + lean * ease((u - 0.88) / 0.12)
				wing = 0.25 + 1.7 * hill(u, 0, 0.12, 0.2, 0.34) + 1.6 * ease((u - 0.6) / 0.16)
				legs = 0.5 * tuck - 0.45 * hill(u, 0.02, 0.12, 0.16, 0.3)
				tail = -0.5 * hill(u, 0.6, 0.76, 0.9, 1) + 0.35 * tuck
				bend = 0.25 * tuck
				jaw = -0.4
				see *= 1 - hill(u, 0.08, 0.16, 0.7, 0.8)
				if u > 0.86 then
					up = 0.2
				end
			else
				-- Только что приземлилась: присела, потом машет саням и ждёт, когда подбросит.
				local squash = exp(-since * 8)
				bend = 0.4 * squash
				legs = 0.3 * squash
				wave = ease((since - 0.16) / 0.14) * (1 - ease((u - 0.86) / 0.14))
				tail = 0.3 * squash
				up = 0.15 * wave
				jaw = -0.25 * wave
			end
			if since < 0.05 and c.knock ~= n then
				c.knock = n
				Roadside.puff(foot * CF(0, 0.4, s * ARM * K), 4)
				Roadside.sound(if n % 2 == 1 then "boing" else "creak", 0.9 + 0.08 * n, 0.5, c.near)
			end
		else
			see *= 0.8
			tail = 0.12 * sin(c.t * 2.6 + i * pi)
			bend = 0.06 * sin(c.t * 2.6 + i * pi)
		end
		if c.scare then
			-- Съехались к бревну, повернулись мордами к саням, щека к щеке, лапа на плече, хвосты накрыли обеих. Пробежал: выглядывают вслед.
			local from = c.from[i]
			local z = clamp((q - c.scare) / 0.42, 0, 1)
			local calm = ease((-far - 14) / 16)
			local held = ease((z - 0.55) / 0.4)
			d = mix(from.X, s * 2.17 * K, z)
			y = mix(from.Y, 3.65 * K, z) + 11 * z * (1 - z) * 4 * (if from.Y > 14 then 0.35 else 1) - 0.5 * hill(z, 0.98, 1, 1, 1.2)
			local spin = if from.Z > pi then from.Z - 2 * pi else from.Z
			pitch = spin * (1 - ease(z / 0.7))
			local face = c.side * 2.35
			a.yaw = turnTo + ((face - turnTo + pi) % (2 * pi) - pi) * ease((z - 0.2) / 0.7)
			local beside = -s * sin(c.turn - face) -- с какого бока подруга: больше нуля слева
			a.beside = beside
			a.shake = held * (1 - calm)
			a.roll = 0.12 * beside * held + 0.035 * sin(q * 46 + i * 2) * a.shake
			y += 0.07 * K * abs(sin(q * 33 + i)) * a.shake
			wing = mix(1.6 * (1 - z) + 0.2, 0.1, held)
			legs, wave = 0.15 * held, 0
			a.hug = held
			tail = 0.34 * held
			up = mix(0, -0.16 + 0.2 * calm, held)
			see = mix(0, Roadside.look(a, c.s.d, c.s.x, 0.7), calm)
			-- Одна зажмурилась, вторая подглядывает одним глазом и зажмуривается снова.
			local t = (q - c.scare - 0.52) % 0.95
			a.peep = if i == 1 then hill(t, 0, 0.08, 0.5, 0.58) * a.shake else 0
			shut = max(held * (1 - calm), shut * calm)
			jaw = -0.5 * (1 - held)
			bend = 0.1 * held
			if z >= 1 and once(c, "sat") then
				Roadside.sound("creak", 1.1, 0.5, c.near)
			end
		end
		a.along = d
		local spot = ground:PointToObjectSpace(foot * V3(0, 0, -d))
		a.d, a.x, a.y, a.pitch = c.d - spot.Z, c.x + spot.X, y, pitch
		local hug = if c.scare then a.hug or 0 else 0
		local w = q * 15 + i
		local lean2 = (a.beside or 0) * hug
		a:bone("Spine", -bend - 0.06 * hug, see * 0.25)
		a:bone("Head", up + bend * 0.5, see * 0.7, 0.1 * sin(w * 0.5) * wave + 0.16 * lean2)
		a:bone("Jaw", jaw)
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local waving = if side == (if c.side * s > 0 then "R" else "L") then wave else 0 -- лапой к дороге
			-- Лапа со стороны подруги ложится ей на плечо сзади, другая прижата к груди.
			local over = if m * lean2 < 0 then hug else 0
			local chest = hug - over
			a:bone("Arm" .. side, 0.9 * chest - 0.55 * over + 0.6 * waving, 0, m * (wing + (1.9 + 0.35 * sin(w)) * waving - 0.1 * chest + 1.35 * over))
			a:bone("Hand" .. side, 0.35 * chest + 0.4 * waving, -m * 0.6 * chest, m * (0.4 * sin(w - 0.7) * waving - 0.5 * over))
			a:bone("Leg" .. side, legs, 0, m * 0.1 * wing)
			a:bone("Ear" .. side, -0.3 * hug - 0.12 * sin(c.t * 5 + i), 0, m * 0.25 * hug)
		end
		local shake = a.shake or 0
		a:bone("Tail", tail + 0.06 * sin(c.t * 4 + i) + 0.05 * shake * sin(q * 52 + i), 0, 0.07 * shake * sin(q * 41 + i))
		a:bone("Tail2", 0.7 * tail * (1 - hug) - 0.1 * hug + 0.09 * shake * sin(q * 52 + i - 1) + 0.12 * sin(c.t * 4 + i - 0.8))
		a:bone("Tail3", 0.8 * tail * (1 - hug) - 0.34 * hug + 0.13 * shake * sin(q * 52 + i - 2) + 0.2 * sin(c.t * 4 + i - 1.6))
		lids(a, shut)
		if a.peep and a.peep > 0 then
			a:bone(if (a.beside or 0) > 0 then "LidR" else "LidL", -2 * shut * (1 - 0.8 * a.peep))
		end
	end
end

-- КАРАВАН. Навстречу саням гуськом идут трое ежат с грибками, самый маленький впереди, за ними ежиха с огромным мухомором. Сани пугают: все подпрыгивают, грибы взлетают и падают
-- не на те спины. Мамин накрывает самого маленького целиком, он бредёт под ним вслепую. От хранителя сворачиваются в шары,
-- а маленький просто садится: стоит себе гриб и стоит.
local PLACE = { 48, 14.5, -10.5, -34 } -- кто где вдоль дороги: ежиха дальше всех, её видно над ежатами
local JUMP, FLY = 0.5, 1.15
local SLANT = -0.3 -- хвост каравана ближе к дороге: из саней видны все четверо, никто никого не закрывает
local caravan = { id = "caravan", cast = { "arrive_hedgehog", "arrive_hedgehog", "arrive_hedgehog", "arrive_hedgehog" }, tall = 1.75, broad = 24, each = { 4.4, 3.1, 2.8, 2.5 }, aside = 34, room = { 58, 60 } }
local HATS = { 4, 1, 2, 3 } -- чей гриб кому достался: гриб i падает на спину HATS[i]
function caravan.set(c: any)
	for i, a in c.cast do
		a.d, a.x, a.step = c.d + PLACE[i] + 8, c.x + c.side * PLACE[i] * SLANT, i * 0.37
		a.face = pi - c.side * math.atan(SLANT)
		a.yaw = a.face
	end
end
function caravan.pose(c: any, dt: number)
	if c.q < 0 and Roadside.due(JUMP + FLY + 0.05, 24) then
		c.q = 0
		Roadside.sound("peep", 0.9, 0.6, c.near)
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > JUMP + FLY and not c.scare and Roadside.feared(c.d, 24) then
		c.scare = q
	end
	local backs = {}
	for i, a in c.cast do
		local K = a.k
		local late = 0.05 * (4 - i) -- замечает передний, волна бежит к маме
		local u = clamp((q - JUMP + 0.2 - late) / 0.5, 0, 1)
		local after = q - JUMP - FLY - 0.06 * i
		local scare = if c.scare then q - c.scare - 0.07 * i else -1
		local tiny = i == 4
		local walk = if q < 0 then 1 elseif after > 0.35 then ease((after - 0.35) / 0.3) else 1 - ease((q - late) / 0.15)
		local calm = if c.scare then ease((-far - 26 - 5 * i) / 12) else 0
		if scare > 0 then
			walk = 0
		end
		-- Семенят: шаг считается по пройденному.
		local speed = (5.2 + (if after > 0 then 3 else 0)) * walk
		a.d -= speed * dt
		a.x -= c.side * SLANT * speed * dt
		a.step += speed * dt / (1.9 * K)
		local w = a.step * 2 * pi
		local hop = 4 * u * (1 - u)
		local pitch, roll = 0.16 * sin(pi * u) * cos(pi * u) * 2, 0.07 * sin(w) * walk
		local lift = 0.9 * K * hop + 0.12 * K * abs(sin(w)) * walk
		local see = Roadside.look(a, c.s.d, c.s.x, 1.35) * ease((q - late) / 0.16)
		local up, jaw, shut = 0.05 * sin(c.t * 3 + i), 0, blink(c.t, i)
		if q >= 0 then
			up += 0.2 * hill(q, late, late + 0.15, JUMP + FLY - 0.25, JUMP + FLY) + 0.35 * hill(q, JUMP + 0.15, JUMP + 0.4, JUMP + FLY - 0.2, JUMP + FLY)
			jaw = -0.45 * hill(q, late, late + 0.12, JUMP + FLY - 0.1, JUMP + FLY + 0.1)
			see *= 1 - 0.8 * hill(q, JUMP + 0.1, JUMP + 0.25, JUMP + FLY - 0.2, JUMP + FLY)
		end
		-- Чужой гриб упал на спину: приседает, самого маленького придавило.
		local sag = if after > 0 then exp(-after * 6) * cos(after * 16) else 0
		local splay = if after > 0 then 0.35 * abs(sag) + (if tiny then 0.22 else 0) else 0
		if tiny and after > 0 then
			see, up = 0.3 * sin(q * 5), -0.1
			roll += 0.1 * sin(w) * walk
			a.yaw = a.face + 0.55 * sin((after - 0.3) * 2.6) * ease(after / 0.6) * (1 - ease(scare / 0.2)) -- бредёт зигзагом
		end
		-- Шар: подпрыгнул, свернулся в воздухе, шлёпнулся и качается. Потом разворачивается.
		local curl = scare > 0 and not tiny and calm < 0.5
		if scare > 0 and not tiny then
			local z = clamp(scare / 0.3, 0, 1)
			lift += 1.6 * K * 4 * z * (1 - z) * (if calm > 0 then 0 else 1) + 1.2 * K * 4 * calm * (1 - calm)
			curl = scare > 0.12 and calm < 0.5
			pitch -= 0.5 * ease(scare / 0.12) * (1 - calm)
			if curl ~= (a.curl or false) then
				a.curl = curl
				Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 2 * K, 0), 12)
				Roadside.sound(if curl then "snap" else "peep", 1 + 0.1 * i, 0.4, c.near)
			end
		elseif scare > 0 then
			splay = 0.9 * ease(scare / 0.15) * (1 - calm) -- сел: из-под шляпки одни лапки
			shut = 1 - calm
		end
		a.pitch, a.roll, a.lift = pitch, roll, max(0, lift)
		if curl then
			local z = scare - 0.12
			local rock = 0.6 * exp(-z * 1.7) * sin(z * 11) + 0.03 * sin(q * 40 + i)
			local drop = max(0, (1 - z / 0.18)) * 1.4 * K
			a:fly("Ball", Roadside.at(a.d, a.x) * CF(0, 2.5 * K + drop, 0) * A(0, a.yaw, 0) * A(rock - 0.25, 0, rock * 0.6))
			a.free.Body = nil
			a:move("Body", V3(0, -14, 0), 0, 0, 0)
			a.y = 0
		else
			a:fly("Ball", AWAY)
			a:move("Body", Vector3.zero, 0, 0, 0)
			a.y = nil
		end
		a:bone("Head", up, see * 0.9)
		a:bone("Jaw", jaw)
		local gait = 0.55 * walk
		a:bone("LegFL", gait * sin(w) + splay, 0, -splay)
		a:bone("LegBR", gait * sin(w) - splay, 0, splay)
		a:bone("LegFR", -gait * sin(w) + splay, 0, splay)
		a:bone("LegBL", -gait * sin(w) - splay, 0, -splay)
		a:bone("EarL", 0, 0, -0.3 * sin(c.t * 6 + i))
		a:bone("EarR", 0, 0, 0.3 * sin(c.t * 6 + i))
		lids(a, shut)
		-- Где у него спина: туда садится гриб.
		local base = Roadside.at(a.d, a.x) * CF(0, a.lift, 0) * CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll)
		backs[i] = if curl then Roadside.at(a.d, a.x) * CF(0, 4.6 * K, 0) * A(0, a.yaw, 0.06 * sin(q * 9 + i)) else base * CF(0, (3.75 - 0.5 * abs(sag)) * K, -0.6 * -K)
	end
	-- Грибы.
	for i, a in c.cast do
		if q < JUMP then
			a.free.Mush = nil
			a:bone("Mush", 0, 0, 0.1 * sin(a.step * 2 * pi - 0.7))
			continue
		end
		if not a.hat then
			a.hat = a.rig:node("Mush")
			Roadside.puff(a.hat, 3)
			Roadside.sound("boing", 0.8 + 0.12 * i, 0.4, c.near)
		end
		local to = HATS[i]
		local host = c.cast[to]
		local long = FLY + 0.06 * to
		local u = clamp((q - JUMP) / long, 0, 1)
		local tiny = i == 1
		-- Мамин садится на малыша шляпкой до земли: ножка уходит под снегом листвы, видны только лапки.
		local rest: CFrame = backs[to] * CF(0, if tiny then -3.75 * host.k - 0.9 * a.k else 0, 0) * A(0.05 * sin(host.step * 2 * pi), 0, (if tiny then 0.1 else 0.16) * sin(host.step * 2 * pi - 0.7))
		if u < 1 then
			local at = a.hat.Position:Lerp(rest.Position, u) + V3(0, (13 + 3 * i) * 4 * u * (1 - u), 0)
			local turn = rest.Rotation:Lerp(a.hat.Rotation, (1 - u) ^ 2)
			a:fly("Mush", CF(at) * turn * CF(0, 1.5 * a.k, 0) * A(2 * pi * ease(u) * (if i % 2 == 0 then 1 else -1), 0, 0) * CF(0, -1.5 * a.k, 0))
		else
			if once(a, "sat") then
				Roadside.puff(CF(rest.Position), if tiny then 14 else 5)
				Roadside.sound(if tiny then "land" else "splat", 1.2, if tiny then 0.7 else 0.35, c.near)
			end
			a:fly("Mush", rest)
		end
	end
end

-- СМЕЛЬЧАК. Улитка с вертушкой на раковине. Глаза вытягиваются на сани, вертушка раскручивается, и улитку уносит вперёд, вытянув лентой.
-- На кочке раковина улетает дальше одна, а улитка остаётся в трусах в сердечко. От хранителя прятаться негде: зажмурилась,
-- и тут раковина возвращается сверху и накрывает её.
local GO, OFF = -46, 1.55
local racer = { id = "snail", cast = { "arrive_snail" }, broad = 20, tall = 3.3, aside = 27, room = { 60, 64 } }
function racer.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.yaw, a.run, a.spin = c.d + GO, c.x, c.side * 2.3, 0, 0
end
function racer.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 2.5 * c.v then
		c.q = 0
		Roadside.sound("bong", 1.6, 0.4, c.near)
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	a.yaw = c.side * 2.3 * (1 - ease((q - 0.24) / 0.34)) -- смотрела навстречу, развернулась на старт
	if q > OFF + 0.45 then
		a.yaw = c.side * 2.5 * ease((q - OFF - 0.45) / 0.35) -- без раковины оборачивается к саням
	end
	local see = Roadside.look(a, c.s.d, c.s.x, 2.2)
	local rev = ease((q - 0.2) / 0.5) -- раскручивается
	local go = ease((q - 0.55) / 0.3)
	local alone = q > OFF
	a.spin += (2 + 34 * rev) * dt
	local full = clamp(0.7 * c.v, 28, 62)
	if q > 0.55 then
		if not alone then
			a.run = full * go
			if once(a, "gone") then
				Roadside.sound("whoosh", 1.2, 0.7, c.near)
				Roadside.puff(Roadside.at(a.d + 6, a.x), 14)
			end
		else
			a.run *= exp(-dt * 3.4)
			if a.run < 1.5 then
				a.run = 0
			end
		end
	end
	a.d += a.run * dt
	local fast = min(1, a.run / 28)
	-- Скачет по кочкам: раз в 0,3 с.
	local w = q * 2 * pi / 0.36
	local bump = if alone then 0 else abs(sin(w / 2)) * go
	local slide = if alone then exp(-(q - OFF) * 4) else 0
	local pitch, lift = 0.1 * cos(w) * go * (1 - slide), 1.5 * K * bump
	local wake = ease(q / 0.16)
	local neck, head, jaw, shut, stalk, tail = -0.22 + 0.05 * sin(c.t * 2), 0.15, 0, blink(c.t, 1), 0.08 * sin(c.t * 2.6), 0.1 * sin(c.t * 2.2)
	if q >= 0 then
		stalk = 0.35 * hill(q, 0, 0.12, 0.5, 0.75)
		-- Ветром всё назад: шея вытянута вперёд, стебельки по ветру, рот до ушей.
		neck = -0.55 * go * (1 - ease((q - OFF - 0.3) / 0.4))
		stalk -= 0.75 * go * (if alone then slide else 1)
		jaw = -0.55 * go * (1 - ease((q - OFF - 0.5) / 0.2))
		tail += 0.25 * sin(w * 1.3) * go
	end
	-- Раковина.
	local home = CF(0, 3.4 * K, -0.9 * -K)
	local body = Roadside.at(a.d, a.x) * CF(0, lift, 0) * CFrame.fromEulerAnglesYXZ(pitch, a.yaw, 0)
	local shell: CFrame
	if not alone then
		shell = body * home * A(0.06 * sin(q * 60) * rev + 0.12 * go, 0, 0)
		a.left = shell
	else
		local u = q - OFF
		if once(a, "off") then
			Roadside.sound("boing", 1.1, 0.8, c.near)
			Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 12)
			a.at = a.d
		end
		if not a.back and u > 0.9 and Roadside.feared(a.d) then
			a.back = q
		end
		-- Улетает вперёд и вверх, кружит над обочиной, по зову возвращается сверху.
		local out = ease(u / 0.9)
		local ring = u * 2.4
		local sky = Roadside.at(a.at + 30 * out + 7 * sin(ring) * out, a.x + c.side * 7 * (1 - cos(ring)) * out) * CF(0, 4 * K + 17 * out + 2 * sin(u * 5), 0)
		sky = CF(sky.Position) * a.left.Rotation * A(0.25 * sin(u * 6), u * 5 * out, 0.3 * sin(u * 7) * out)
		if a.back then
			local z = clamp((q - a.back) / 0.42, 0, 1)
			local e = z * z
			shell = sky:Lerp(body * home, ease(z))
			shell = CF(sky.Position:Lerp((body * home).Position, e) + V3(0, 6 * 4 * z * (1 - z), 0)) * shell.Rotation
			if z >= 1 and once(a, "on") then
				a.hit = q
				Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 16)
				Roadside.sound("land", 1.3, 0.8, c.near)
			end
			if z >= 1 then
				local h = q - a.hit
				shell = body * home * CF(0, 0.35 * K * exp(-h * 6) * sin(h * 24), 0) * A(0, 0, 0.1 * exp(-h * 5) * sin(h * 20))
			end
		else
			shell = sky
		end
		-- Осталась без дома: смотрит вниз на трусы, на раковину, краснеет и прикрывается хвостом.
		local slow = ease((u - 0.55) / 0.25)
		local worry = ease((u - 0.95) / 0.2)
		local hide = if a.hit then ease((q - a.hit) / 0.12) * (1 - ease((-far - 30) / 14)) else 0
		local fear = if a.back then 1 - hide else 0
		neck = mix(neck, 0.35 - 0.5 * worry * (1 - fear), slow)
		head = mix(0, -0.75 * hill(u, 0.6, 0.75, 1, 1.15) + 0.5 * worry * (1 - fear), slow)
		stalk = mix(stalk, 0.25 * worry - 0.5 * fear, slow)
		see = mix(see, if worry > 0.5 and fear < 0.5 then 0.35 * sin(q * 5) else 0, slow)
		tail = mix(tail, 0.9 * worry, slow)
		shut = max(shut, fear * ease((q - (a.back or q)) / 0.12))
		jaw = min(jaw, -0.6 * fear)
		neck, head, stalk = mix(neck, 1.25, hide), mix(head, 0.5, hide), mix(stalk, -1.3, hide)
		tail, see = mix(tail, 0.5, hide), mix(see, 0, hide)
		pitch += 0.03 * sin(q * 44) * max(fear, hide)
	end
	a.pitch, a.lift = pitch, lift + 0.1
	a:fly("Shell", shell)
	local prop = shell * CF(0, 2.9 * K, 0) * A(0, a.spin * (if a.hit then 0.3 else 1), 0)
	a:fly("Prop", prop)
	local wave = 0.07 * sin(a.d * 0.5 / K + c.t * 3) -- ползёт волной
	a:bone("Neck", neck + wave, see * 0.2)
	a:bone("Head", head - wave, see * 0.35 * wake)
	a:bone("Jaw", jaw)
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		a:bone("Stalk" .. side, stalk, see * 0.25 * wake, m * 0.1 * sin(c.t * 3 + m) + m * 0.25 * hill(q, 0, 0.12, 0.45, 0.6))
		a:bone("Stalk" .. side .. "2", stalk * 0.8 + 0.12 * sin(w * 1.3 - 0.8) * fast, see * 0.25 * wake, 0)
	end
	a:bone("Tail", tail)
	lids(a, shut)
end

return { swing, caravan, racer } :: { any }
end
