--!strict
-- Обочина космоса: тихоходки с флагом, робот-пылесос, хорёк-комета. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- Ставит зверя целиком в рамку spot: тело отвязано, ноги у начала рамки. origin: высота начала кости Body в лепке.
local function ride(a: any, d: number, x: number, spot: CFrame, origin: number)
	local rel = Roadside.at(d, x):PointToObjectSpace(spot.Position)
	a.d, a.x, a.y, a.yaw = d - rel.Z, x + rel.X, rel.Y, 0
	a:fly("Body", spot * CF(0, origin * a.k, 0))
end

-- ФЛАГ. Две тихоходки втыкают флаг в камень с кратерами и скачут от радости. Камень открывает глаза: это черепаха, и её разбудили.
-- Поднялась на лапы, посмотрела на них, фыркнула и пошла, а экспедиция едет на ней, вцепившись в древко.
-- От хранителя черепаха снова камень, тихоходки свернулись в клубки у древка.
local LIFTED, STAB, WAKE, RISE, SNORT, WALK = 0.16, 0.32, 0.66, 0.98, 1.3, 1.46
local flag = { id = "flag", cast = { "arrive_moony", "arrive_tardi", "arrive_tardi" }, tall = 2.3, each = { 2.5, 2.2, 1.85 }, aside = 32, broad = 30, pace = 1.3, room = { 72, 44 } }
function flag.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y, a.turn, a.step = c.d, c.x, 0, c.side * 2.2, 0
	for i = 2, 3 do
		c.cast[i].d, c.cast[i].x, c.cast[i].y = c.d, c.x, 12
	end
end
function flag.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(WALK + 0.4) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	if q > WALK + 0.5 and not c.scare and Roadside.feared(a.d, -36) then
		c.scare = q
		Roadside.sound("land", 0.7, 0.7, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local hide = ease(z / 0.16) * (1 - calm)
	local up = Roadside.spring((q - RISE) * 1.6, 9) * (1 - hide) -- на лапах
	local out = max(ease((q - WAKE) / 0.14), 0) * (1 - ease(z / 0.1) * (1 - calm)) -- морда наружу
	local go = ease((q - WALK) / 0.3) * (1 - ease(z / 0.08))
	a.step += go * dt * 9
	local w = a.step
	-- Поворачивает вдоль дороги, навстречу саням, и топает.
	a.turn += clamp(c.side * 2.75 - a.turn, -1, 1) * dt * 1.6 * go
	a.d += math.cos(a.turn) * 4.2 * K * go * dt
	a.x -= math.sin(a.turn) * 4.2 * K * go * dt
	local stab = hill(q, STAB, STAB + 0.03, STAB + 0.05, STAB + 0.2)
	a.yaw = a.turn
	a.y = (-2.1 * (1 - up) - 0.1 * stab + 0.12 * abs(sin(w)) * go + 0.03 * sin(q * 44) * hide) * K
	a.pitch = 0.1 * hill(q, RISE, RISE + 0.1, RISE + 0.14, RISE + 0.3) + 0.03 * sin(w * 2) * go
	a.roll = 0.09 * sin(w) * go + 0.05 * hill(q, WAKE, WAKE + 0.05, WAKE + 0.08, WAKE + 0.2) * sin(q * 60)
	local see = Roadside.look(a, c.s.d, c.s.x, 0.9)
	-- Оглядывается через плечо вверх на флаг, потом вперёд.
	local glare = hill(q, RISE + 0.14, RISE + 0.26, WALK, WALK + 0.16) * (1 - hide)
	local snort = hill(q, SNORT - 0.08, SNORT, SNORT + 0.04, SNORT + 0.16)
	local peek = max(calm * 0.7, if hide > 0.5 then 0.5 * hill((z + 0.2) % 1.1, 0.45, 0.55, 0.8, 0.9) else 0)
	a:move("Head", V3(0, 0.2 * out - 0.25 * (1 - out), 3.7 * (1 - max(out, peek))), 0.12 * out + 0.3 * glare - 0.3 * snort + 0.05 * sin(w * 2) * go, c.side * 0.75 * glare + see * 0.5 * (1 - glare) * out, 0.1 * glare)
	a:bone("Jaw", -0.12 * out - 0.35 * snort - 0.1 * glare)
	for i, leg in { "FL", "BR", "FR", "BL" } do
		local s = sin(w + (if i <= 2 then 0 else pi))
		local lift = max(0, math.cos(w + (if i <= 2 then 0 else pi))) * go
		local m = if leg == "FL" or leg == "BL" then -1 else 1
		a:move("Leg" .. leg, V3(-m * 0.9 * (1 - up), 2.3 * (1 - up) + 0.35 * lift, 0), 0.38 * s * go, 0, 0)
	end
	a:move("Tail", V3(0, 0.6 * (1 - up), -2.2 * (1 - up)), 0, 0.3 * sin(w * 2) * go, 0)
	local grumpy = if q < RISE + 0.1 then 0.5 * (1 - ease((q - WAKE - 0.1) / 0.1)) else 0.38 -- недовольные полуоткрытые глаза
	local spy = if hide > 0.5 then hill((z + 0.2) % 1.1, 0.5, 0.56, 0.8, 0.86) else 0 -- из-под панциря открывается один глаз
	lids(a, if out < 0.3 then 1 - max(calm, spy) * 0.6 else max(max(grumpy, 0.9 * snort), blink(c.t, 1)))
	if q > STAB and once(c, "stab") then
		Roadside.sound("step", 0.7, 0.9, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 5 * K, 0), 12)
	end
	if q > WAKE and once(c, "wake") then
		Roadside.sound("creak", 0.7, 0.8, c.near)
	end
	if q > RISE and once(c, "rise") then
		Roadside.sound("roar", 1.7, 0.4, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 20)
	end
	if q > SNORT and once(c, "snort") then
		Roadside.sound("steam", 1.3, 0.8, c.near)
		Roadside.puff(a.rig:node("Head") * CF(0, 0, -4 * K), 10)
	end
	-- Рамка панциря: всё, что на нём, едет вместе с ним.
	local deck = Roadside.at(a.d, a.x) * CF(0, a.y, 0) * CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll)
	local chief = c.cast[2]
	local Kf = chief.k
	local planted = q >= STAB
	local rattle = 0.1 * exp(-max(0, q - STAB) * 5) * sin(max(0, q - STAB) * 34)
	local pole = deck * CF(0, 6.1 * K, 0) * A(rattle, -a.turn - c.side * 0.5, 0.05 * sin(w) * go + 0.12 * hide)
	for i = 2, 3 do
		local b = c.cast[i]
		local k = b.k
		local s = if i == 2 then -1 else 1
		local lag = q - (i - 2) * 0.04
		-- Прыжки радости, замерли, подбросило вставшей черепахой, вцепились в древко.
		local joy = hill(lag, STAB + 0.04, STAB + 0.12, WAKE + 0.02, WAKE + 0.1)
		local beat = (lag - STAB - 0.04) * 11 + (i - 2) * 1.5
		local jump = abs(sin(beat)) * 2.3 * joy
		local ouch = hill(lag, WAKE + 0.06, WAKE + 0.12, RISE, RISE + 0.05) -- застыли и смотрят под ноги
		local toss = clamp((lag - RISE - 0.02) / 0.34, 0, 1)
		local cling = ease((lag - RISE - 0.22) / 0.14) * (1 - hide)
		local stand = 1 - max(cling, hide)
		local reach = mix(3.0, 1.55, max(cling, ease(toss))) -- как далеко от древка
		local spot = deck * CF(s * reach * Kf, (6.85 - 0.045 * reach * reach) * K + (jump + 4.5 * 4 * toss * (1 - toss)) * k, 0)
			* A(0, -a.turn + c.side * (if i == 2 then 2.1 else 2.5) * stand + (s * -pi / 2 + a.turn) * 0 - (if stand < 1 then c.side * 0.5 * (1 - stand) else 0) + s * pi / 2 * (1 - stand), 0)
			* A(0, 0, 0.1 * sin(w + i) * go * (1 - hide))
		if hide > 0 then
			spot *= A(-1.0 * hide, 0, 0)
		end
		ride(b, a.d, a.x, spot, 1.2)
		local lifting = if i == 2 then hill(q, 0, LIFTED, STAB - 0.06, STAB) else 0
		local salute = if i == 3 and q < STAB then 1 else 0
		local look = Roadside.look({ d = b.d, x = b.x, yaw = c.side * 2.3 }, c.s.d, c.s.x, 1)
		b:bone("Chest", 0.16 * lifting - 0.4 * stab * (if i == 2 then 1 else 0) + 0.12 * joy * sin(beat * 2) - 0.7 * hide, 0, 0.12 * joy * sin(beat))
		b:bone("Head", 0.1 + 0.3 * joy - 0.75 * ouch + 0.45 * hill(toss, 0, 0.2, 0.7, 1) - 0.8 * hide + 0.5 * hide * hill((z + 0.3 * i) % 0.8, 0.35, 0.42, 0.6, 0.68) + 0.05 * hide * sin(q * 48 + i), look * 0.6 * (1 - ouch) * (1 - hide) * (1 - 0.6 * cling), 0.14 * sin(beat) * joy + 0.18 * ouch * s)
		b:bone("Jaw", -0.55 * joy - 0.5 * ouch - 0.6 * hill(toss, 0, 0.2, 0.7, 1) - 0.2 * cling * abs(sin(w)))
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			local wild = sin(q * 26 + m)
			local fall = hill(toss, 0, 0.15, 0.8, 1)
			-- Четыре пары лап: верхние две несут флаг и машут, обнимают древко; средние повторяют с опозданием.
			for j, name in { "Arm", "Mid2", "Mid" } do
				local wave = sin(q * 24 + m - j * 0.8)
				local x = 0.25 * sin(c.t * 2.2 + j) * stand
				local out2 = (0.25 + 0.2 * wild) * fall
				x += 0.5 * lifting * (if j < 3 then 1 else 0) - 0.6 * stab * (if i == 2 then 1 else 0)
				local raise = joy * (1.15 - 0.25 * j + 0.35 * wave) + salute * (if m * s > 0 and j == 1 then 1.1 else 0) + 0.8 * lifting * (if j < 3 then 1 else 0) + out2 * 3
				b:bone(name .. side, x, -m * (0.95 * cling + 1.1 * hide), m * raise * (1 - cling) * (1 - hide))
			end
			b:bone("Leg" .. side, 0.55 * sin(beat + (if m > 0 then pi else 0)) * joy + 0.5 * wild * fall + 0.8 * hide, 0, m * (0.1 + 0.3 * fall + 0.25 * cling))
		end
		lids(b, if hide > 0.5 then 1 elseif joy > 0.4 then 0.55 elseif ouch > 0.2 or toss > 0 and toss < 1 then 0 else blink(c.t, i))
		if i == 2 then
			local held = spot * CF(-s * 1.7 * k, (1.9 + 2.6 * lifting + 0.1 * sin(c.t * 3)) * k, -1.5 * k) * A(0.12 * sin(c.t * 2.5) + 0.25 * lifting, c.side * 0.9, 0)
			b:fly("Flag", if planted then pole else held:Lerp(pole, ease((q - STAB + 0.07) / 0.07)))
			local wind = 0.3 + 0.35 * ease((q - STAB) / 0.1)
			b:bone("Cloth", 0, wind * sin(q * 9 + c.t * 3), 0)
			b:bone("Cloth2", 0, 1.5 * wind * sin(q * 9 + c.t * 3 - 1.1), 0)
		else
			b:fly("Flag", AWAY)
		end
	end
end

-- ПЫЛЕСОС. Робот собирает упавшие звёзды: одна, другая, третья, и на животе загораются огоньки. Большая не лезет: щётка присосалась, гусеницы буксуют,
-- и всё-таки проглотил. Ком едет по хоботу, робота трясёт, крышка трубы стреляет, и все звёзды салютом обратно в небо.
-- От хранителя втягивает глаза и прикидывается бочкой, хобот торчит перископом.
local EAT = { 0.1, 0.27, 0.44 }
local STUCK, GULP, BOOM = 0.62, 1.08, 1.44
local vacuum = { id = "vacuum", cast = { "arrive_sweep" }, tall = 3.1, aside = 37, broad = 26, pace = 1.4, room = { 70, 44 } }
function vacuum.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y, a.yaw = c.d, c.x, 0, c.side * 2.25
end
function vacuum.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(BOOM + 0.35) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > BOOM + 0.5 and not c.scare and Roadside.feared(c.d, -30) then
		c.scare = q
		Roadside.sound("creak", 1.4, 0.7, c.near)
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local hide = ease(z / 0.16) * (1 - calm)
	local turn = c.side * 2.25
	local foot = Roadside.at(c.d, c.x) * A(0, turn, 0)
	local stuck = hill(q, STUCK, STUCK + 0.06, GULP - 0.03, GULP + 0.02)
	local strain = stuck * (0.6 + 0.4 * sin(q * 17))
	local full = hill(q, GULP + 0.06, GULP + 0.2, BOOM - 0.02, BOOM + 0.02) -- распирает
	local kick = if q > BOOM then exp(-(q - BOOM) * 5) * cos((q - BOOM) * 22) else 0
	-- Туда-сюда по земле щёткой; едет к каждой звезде.
	local sweep = sin(c.t * 3.2) * (1 - ease(q / 0.1))
	local aim = 0
	for i, at in EAT do
		aim += ({ -0.42, 0.4, -0.1 })[i] * hill(q, at - 0.1, at - 0.02, at + 0.03, at + 0.12)
	end
	local shift = foot * V3(0, 0, (0.5 * sweep + 1.1 * stuck + 0.16 * stuck * sin(q * 46)) * K)
	local rel = Roadside.at(c.d, c.x):PointToObjectSpace(shift)
	a.d, a.x = c.d - rel.Z, c.x + rel.X
	a.y = (0.1 * abs(sin(q * 52)) * full - 0.35 * max(0, kick)) * K
	a.yaw = turn + 0.25 * aim + 0.08 * full * sin(q * 41)
	a.pitch = 0.2 * strain + 0.1 * full * sin(q * 37) - 0.1 * kick
	a.roll = 0.11 * full * sin(q * 45 + 1) + 0.04 * stuck * sin(q * 50) + 0.03 * hide * sin(q * 43)
	-- Хобот: у земли, натянут, волной от проглоченного, перископом.
	local fired = ease((q - BOOM) / 0.1)
	local sigh = ease((q - BOOM - 0.55) / 0.3) * (1 - hide)
	local periscope = hide
	for i = 1, 5 do
		local slack = 0.09 * sin(q * 30 - i * 1.2) * (full + 0.5 * stuck)
		local lift = 0.16 * fired * (1 - sigh) * (if i < 3 then 1 else -0.2)
		local rise = if i == 1 then 1.0 elseif i == 2 then 0.75 elseif i < 5 then 0.3 else 0.15
		a:bone("Hose" .. i, (if i == 1 then a.tip or 0 else 0) + slack + lift + 0.17 * stuck * (if i < 4 then 1 else -0.6) + rise * periscope + 0.05 * sin(c.t * 2 - i) * (1 - stuck), (0.22 * sweep + 0.5 * aim) * (if i == 1 then 1 else 0.3) + 0.3 * periscope * sin(q * 5 - i * 0.35))
	end
	a:bone("Nozzle", -1.1 * periscope + 0.15 * sin(q * 40) * (1 - ease((q - STUCK) / 0.05)) * (if q > 0 then 1 else 0.5), 0.7 * periscope * sin(q * 5 - 2))
	-- Звёзды: лежат, засасываются со вращением, потом салют из трубы и дождь вокруг.
	local mouth = a.rig:node("Nozzle") * CF(0, -0.8 * K, -0.5 * K)
	-- Раструб не роет землю: хобот сам приподнимается, если опустился слишком низко.
	local clear = Roadside.at(a.d, a.x):PointToObjectSpace(a.rig:node("Nozzle").Position).Y
	a.tip = clamp((a.tip or 0) + clamp(4.4 - clear, -1, 1) * 1.5 * dt, 0, 0.45)
	local pipe = Roadside.at(a.d, a.x) * CF(0, a.y, 0) * CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll) * CF(0, 7.4 * K, 1.75 * K)
	local lies = { V3(3.6, 0.9, -7.0), V3(-3.4, 0.9, -7.4), V3(0.9, 0.9, -8.4) }
	for i = 1, 6 do
		local spot = AWAY
		if q > BOOM then
			local t = q - BOOM - (i - 1) * 0.045
			if t > 0 then
				-- Летят веером, падают вокруг и подпрыгивают.
				local ang = i * 2.4 + 0.6
				local fly = 1.15
				local u = t / fly
				local r = (3.4 + 1.3 * (i % 3)) * K
				local high = (17 + 3.4 * (i % 3)) * K
				local out = min(u, 1.25)
				local y = if u < 1 then 7.4 * K * (1 - u) + high * 4 * u * (1 - u) * 0.36 + 0.9 * K else 0.9 * K + 1.3 * K * max(0, 1 - ((u - 1.12) / 0.12) ^ 2) * (if u < 1.24 then 1 else 0)
				spot = foot * CF(cos(ang) * r * out, y, sin(ang) * r * out * 0.8) * A(0, -turn + c.side * 2.4, 0) * A(0, 0, q * 7 * (1 - min(1, u * 0.8)) + i)
			end
		elseif i <= 3 and q < EAT[i] + 0.02 then
			local u = clamp((q - EAT[i] + 0.12) / 0.13, 0, 1)
			local rest = foot * CF(lies[i] * K) * A(0, 0.4 * sin(c.t * 1.5 + i), 0.12 * sin(c.t * 3 + i))
			spot = rest:Lerp(mouth, u * u) * A(0, 0, 9 * u * u)
		end
		a:fly("Star" .. i, spot)
	end
	local big = AWAY
	if q < STUCK then
		big = foot * CF(0, (1.95 + 0.1 * sin(c.t * 3)) * K, -8.3 * K) * A(0, 0, 0.1 * sin(c.t * 2)) -- ждёт перед роботом
		big = big:Lerp(mouth * CF(0, -0.9 * K, -0.5 * K), ease((q - STUCK + 0.07) / 0.07))
	elseif q < GULP then
		big = mouth * CF(0, -0.9 * K, -0.5 * K) * A(0, 0, 0.35 * sin(q * 40) * stuck)
	end
	a:fly("Big", big)
	-- Ком в хоботе: бежит от щётки к животу.
	local lump = AWAY
	local function crawl(at: number, long: number)
		local u = (q - at) / long
		if u > 0 and u < 1 then
			local f = (1 - u) * 5
			local n = clamp(math.floor(f), 0, 4)
			local from = a.rig:node("Hose" .. (n + 1))
			local to = if n < 4 then a.rig:node("Hose" .. (n + 2)) else a.rig:node("Nozzle")
			local p = from.Position:Lerp(to.Position, f - n)
			local along = to.Position - from.Position
			lump = CFrame.lookAt(p, p + along) * A(pi / 2, 0, 0)
		end
	end
	for _, at in EAT do
		crawl(at + 0.02, 0.16)
	end
	crawl(GULP, 0.26)
	a:fly("Lump", lump)
	-- Огоньки на животе: по одному за звезду, потом мигают все, после салюта гаснут.
	for i = 1, 4 do
		local at = if i < 4 then EAT[i] + 0.18 else GULP + 0.26
		local on = q > at and q < BOOM
		if full > 0.3 and q % 0.1 < 0.045 then
			on = false
		end
		a:move("Bar" .. i, V3(0, 0, if on then 0 else 0.6))
		if q > at and once(c, "bar" .. i) then
			Roadside.sound("glass", 0.9 + 0.2 * i, 0.6, c.near)
		end
	end
	for i, at in EAT do
		if q > at and once(c, "eat" .. i) then
			Roadside.sound("whoosh", 1.5 + 0.15 * i, 0.5, c.near)
		end
	end
	if q > STUCK and once(c, "stuck") then
		Roadside.sound("splat", 1.2, 0.7, c.near)
		Roadside.sound("snore", 2, 0.7, c.near)
	end
	if q > GULP and once(c, "gulp") then
		Roadside.sound("boing", 0.7, 0.8, c.near)
	end
	if q > BOOM and once(c, "boom") then
		Roadside.sound("smash", 1.3, 0.8, c.near)
		Roadside.sound("sparkle", 1, 1, c.near)
		Roadside.puff(pipe, 26)
	end
	if q > BOOM + 0.12 and once(c, "smoke") then
		Roadside.puff(pipe, 14)
	end
	-- Крышка: дребезжит, улетела вверх кувырком, хлопнулась обратно.
	local lid = clamp((q - BOOM) / 0.95, 0, 1)
	local cap = pipe * CF(0, -0.25 * K, 0)
	if lid > 0 and lid < 1 then
		cap = CF(pipe.Position + V3(0, 9 * K * 4 * lid * (1 - lid) * 0.9, 0)) * cap.Rotation * A(4 * pi * lid, 0, 0)
	else
		cap *= A(0.2 * full * sin(q * 60), 0, 0.2 * full * sin(q * 53)) * CF(0, 0.2 * full * abs(sin(q * 57)) * K, 0)
	end
	a:fly("Lid", cap)
	if lid >= 1 and once(c, "lid") then
		Roadside.sound("bong", 1.4, 0.6, c.near)
	end
	-- Глаза и руки.
	local see = Roadside.look(a, c.s.d, c.s.x, 1.1)
	local awe = hill(q, BOOM + 0.05, BOOM + 0.15, BOOM + 0.6, BOOM + 0.8) * (1 - hide)
	local down = 1 - ease((q - GULP) / 0.1)
	a:move("Head", V3(0, -1.55 * hide + 0.5 * hill(q, BOOM, BOOM + 0.05, BOOM + 0.1, BOOM + 0.3) + 0.2 * full * sin(q * 48), 0), -0.35 * down * (1 - stuck) + 0.1 * stuck + 0.7 * awe - 0.4 * sigh, see * (0.6 * sigh + 0.4 * (if q < 0 then 1 else 0)) + 0.4 * aim, 0.1 * sin(q * 31) * stuck + 0.16 * sigh * sin(c.t * 2))
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		a:bone("Arm" .. side, 0.2 * sin(c.t * 4 + m) + 1.3 * awe - 0.5 * stuck + 0.4 * full * sin(q * 44 + m) - 0.4 * sigh, 0, m * (0.1 + 0.6 * awe + 0.5 * stuck - 0.3 * sigh))
		a:bone("Tread" .. side, 0.1 * stuck * sin(q * 55 + m * 1.5))
	end
	lids(a, if hide > 0.5 then 1 elseif awe > 0.2 or full > 0.5 then 0 elseif stuck > 0.4 then 0.55 else max(0.45 * sigh, blink(c.t, 1)))
end

-- СМЕЛЬЧАК. Хорёк спит клубком, хвост горит кометой. Сани рядом: сорвался и летит дельфином, бочка вокруг оси. Оглянулся: сзади что-то светится.
-- Догнал, вцепился в собственный хвост и покатился огненным колесом. Отпустил и растянулся на пузе, перед глазами плывёт.
-- От хранителя сворачивается клубком и накрывает хвост собой.
local OFF, ROLL, BACK, BITE, LET = 0.12, 0.6, 1.0, 1.24, 2.0
local comet = { id = "comet", cast = { "arrive_ferret" }, tall = 2.6, aside = 31, broad = 24, late = 1.0, pace = 1.1, room = { 90, 100 } }
local CHAIN: { { any } } = { { "Chest", -0.6 }, { "Neck", -0.7 }, { "Head", -0.55 }, { "Hip", 0.62 }, { "Tail1", 0.74 }, { "Tail2", 0.78 }, { "Tail3", 0.78 }, { "Tail4", 0.78 }, { "Tail5", 0.78 } }
function comet.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.y, a.spin = c.d - 60, c.x, 0, 0, 0
end
function comet.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 1.3 * c.v then
		c.q = 0
		Roadside.sound("whoosh", 1.4, 0.7, c.near)
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	if q > LET + 0.4 and not c.scare and Roadside.feared(a.d) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local full = 0.72 * c.v
	if q > LET then
		a.run *= exp(-dt * 3.2)
	elseif q > OFF then
		a.run = full * ease((q - OFF) / 0.35)
	end
	a.d += a.run * dt
	local asleep = 1 - ease((q - 0.02) / 0.2)
	local fly = ease((q - OFF) / 0.25) * (1 - ease((q - BITE) / 0.12))
	local wheel = ease((q - BITE) / 0.14) * (1 - ease((q - LET) / 0.14)) -- колесо стоит на ребре
	local flat = max(asleep, ease(z / 0.2) * (1 - 0.4 * calm)) -- клубок лежит на боку
	local curl = max(wheel, flat)
	local dizzy = if q > LET then ease((q - LET - 0.1) / 0.15) * (1 - ease(z / 0.1)) else 0
	-- Раскрутка: быстрее, чем катится, и затухает после броска.
	a.spin += dt * (15 * wheel)
	if q > LET + 0.05 then
		a.spin = 0
	end
	local w = q * 13
	local R = 2.85 * K -- радиус клубка
	local u = clamp((q - ROLL) / 0.42, 0, 1)
	local bend = 2 * pi * ease(u)
	local high = (3.2 * K + 1.6 * K * sin(q * 6)) * fly + 3.4 * K * hill(q, ROLL - 0.05, ROLL + 0.15, ROLL + 0.3, ROLL + 0.5)
	local base = Roadside.at(a.d, a.x)
	local body: CFrame
	-- В полёте: носом по волне, бочка; оглянулся, и нос уходит назад за хвостом.
	local free = base * CF(-c.side * 0.6 * K * sin(bend), high + 0.1, 0) * A(0.3 * cos(q * 6) * fly, 0, 0) * CF(0, 1.75 * K, 0) * A(0, 0, -c.side * bend) * CF(0, -1.75 * K, 0)
	-- Колесо: ось поперёк дороги, зверь спиной наружу.
	local hub = base * CF(0, R + 1.9 * K, 0) * A(0, 0, 0.1 * sin(q * 9))
	local round = hub * A(-a.spin, 0, 0) * CF(0, R - 1.75 * K, 0)
	-- Клубок: лежит на боку, мордой к дороге.
	local nest = base * CF(0, 2.1 * K, 0) * A(0, c.side * 0.9 + 0.06 * sin(c.t * 2), 0) * A(0, 0, c.side * pi / 2) * CF(0, R - 1.75 * K, 0)
	local sprawl = base * CF(0, -0.75 * K, 0) * A(0, c.side * 0.9 * ease((q - LET) / 0.5) + 0.25 * sin(q * 9) * exp(-max(0, q - LET) * 3), 0)
	body = if q < 0 then nest else nest:Lerp(free, ease(q / 0.22))
	if q > BITE then
		body = free:Lerp(round, ease((q - BITE) / 0.14))
	end
	if q > LET then
		body = round:Lerp(sprawl, ease((q - LET) / 0.18)) + V3(0, 2.4 * K * hill(q, LET, LET + 0.08, LET + 0.1, LET + 0.26), 0)
	end
	if z > 0 then
		body = sprawl:Lerp(nest, ease(z / 0.2)) + V3(0, 2.6 * K * sin(clamp(z / 0.2, 0, 1) * pi), 0)
	end
	local rel = base:PointToObjectSpace(body.Position)
	a.x0 = a.x0 or a.x
	a.y, a.yaw = max(0, rel.Y), 0
	a:fly("Body", body * CF(0, 1.75 * K, 0))
	if q > OFF and once(c, "off") then
		Roadside.sound("fire", 1.3, 0.8, c.near)
		Roadside.puff(base * CF(0, 1, 3 * K), 14)
	end
	if q > BITE and once(c, "bite") then
		Roadside.sound("chomp", 1.4, 0.8, c.near)
		Roadside.sound("sparkle", 0.8, 0.9, c.near)
	end
	if wheel > 0.6 and q > (a.puff or 0) then
		a.puff = q + 0.16
		Roadside.puff(base * CF(0, 1, 1.5 * K), 6)
		Roadside.sound("whoosh", 1.6, 0.35, c.near)
	end
	if q > LET + 0.12 and once(c, "flop") then
		Roadside.sound("splat", 1, 0.7, c.near)
		Roadside.puff(base * CF(0, 1, 0), 14)
	end
	-- Цепочка костей: волна в полёте, кольцо в клубке и в колесе.
	local see = Roadside.look({ d = a.d, x = a.x, yaw = 0 }, c.s.d, c.s.x, 1)
	local back = hill(q, BACK - 0.06, BACK + 0.06, BITE, BITE + 0.1) -- оглядывается на хвост
	for i, j in CHAIN do
		local head = i <= 3
		local phase = if head then i else -(i - 3)
		local wave = 0.24 * sin(w + phase * 0.8) * fly * (1 - 0.6 * back)
		local droop = dizzy * (if head then 0.02 elseif i == 4 then -0.16 else -0.05) - (if i > 4 then 0.16 * hill(q, LET, LET + 0.12, LET + 0.2, LET + 0.45) else 0)
		local x = j[2] * curl + (if head then wave else -wave) + droop + (if i == 3 then 0.12 * dizzy else 0)
		local y = back * c.side * (if head then 0.42 else -0.2) + (1 - curl) * (if head then 0 else 0.12 * sin(w * 0.7 + phase)) * fly + (if i == 3 then (1 - curl) * (1 - back) * see * 0.4 * (1 - dizzy) else 0)
		if not head then
			y += 0.14 * sin(q * 6 + phase) * dizzy
		end
		a:bone(j[1], x, y, if i == 3 then 0.35 * dizzy * sin(q * 7) else 0)
	end
	a:bone("Jaw", -0.3 * fly * (1 - back) - 0.55 * hill(q, BITE - 0.1, BITE, BITE + 0.02, BITE + 0.08) - 0.35 * dizzy - 0.15 * wheel)
	for _, s in { "L", "R" } do
		local m = if s == "L" then -1 else 1
		a:bone("LegF" .. s, 1.25 * fly - 0.5 * curl + 1.0 * dizzy + 0.2 * sin(w * 1.6 + m) * wheel, 0, m * (0.15 + 0.75 * dizzy))
		a:bone("LegB" .. s, -1.25 * fly + 0.5 * curl - 1.0 * dizzy + 0.2 * sin(w * 1.6 - m) * wheel, 0, m * (0.15 + 0.75 * dizzy))
		a:bone("Ear" .. s, -0.4 * fly - 0.3 * wheel, 0, m * (0.1 * sin(c.t * 6) + 0.3 * dizzy))
	end
	lids(a, if q < 0 then 1 elseif back > 0.3 then 0 elseif dizzy > 0.3 then 0.35 + 0.3 * sin(q * 8 + 1) elseif z > 0.1 then 1 - calm * 0.7 else blink(c.t, 1))
end

return { flag, vacuum, comet } :: { any }
end
