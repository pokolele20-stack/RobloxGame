--!strict
-- Обочина пустыни: раскопки фенеков, змейка в трёх кувшинах, верблюжонок на ковре. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- Поставить зверя в точку площадки: вправо, вперёд и вверх от её середины, в studs.
local function place(c: any, a: any, foot: CFrame, x: number, z: number, y: number?)
	local rel = Roadside.at(c.d, c.x):PointToObjectSpace((foot * CF(x, 0, z)).Position)
	a.d, a.x, a.y = c.d - rel.Z, c.x + rel.X, y
end

-- РАСКОПКИ. Два фенека роют наперегонки, песок летит дугой. Стукнуло: из ямы сам собой поднимается саркофаг, крышка улетает,
-- а там котёнок-мумия: сладко зевает и выпрыгивает навстречу саням. Фенеки ныряют в песок, наружу торчат одни уши.
-- От хранителя котёнок прыгает обратно, крышка падает на место, и саркофаг тонет.
local THUNK, RISE, OPEN, OUT = 0.3, 0.4, 0.86, 1.12
local dig = { id = "dig", cast = { "arrive_fennec", "arrive_fennec", "arrive_mummy" }, tall = 3.1, aside = 46, pace = 1.2, room = { 70, 40 }, broad = 30 }
function dig.set(c: any)
	c.turn = c.side * 2.4
	for _, a in c.cast do
		a.d, a.x, a.y = c.d, c.x, 0
	end
end
function dig.pose(c: any, _dt: number)
	local cat = c.cast[3]
	local K = cat.k
	if c.q < 0 and Roadside.due(OUT + 0.6) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > OUT + 0.55 and not c.scare and Roadside.feared(c.d) then
		c.scare = q
	end
	local y0 = if c.scare then q - c.scare else -1
	local foot = Roadside.at(c.d, c.x) * A(0, c.turn, 0)
	-- Саркофаг: сначала из кучи торчит макушка, потом вырастает рывками.
	local up = ease((q - RISE) / 0.4)
	local shake = hill(q, RISE - 0.05, RISE, OPEN, OPEN + 0.1)
	local down = ease((y0 - 0.62) / 0.5)
	local deep = mix(-6.6, 0, up) + 0.5 * exp(-max(0, q - RISE - 0.36) * 9) * sin(max(0, q - RISE - 0.36) * 26) - 7.4 * down
	local box = foot * CF(0.05 * sin(q * 75) * shake * K, deep * K, 2.2 * K) * A(-0.06, 0, 0.03 * sin(q * 48) * shake)
	cat:fly("Box", box)
	cat:fly("Sand", foot * CF(0, (0.1 + 0.15 * shake * sin(q * 40)) * K, 0.6 * K))
	-- Крышка: сорвалась, крутится, воткнулась в песок сбоку; от хранителя летит обратно.
	local shut = box * CF(0, 0, -0.02 * K)
	local lid = shut
	local side = foot * CF(-c.side * 8.6 * K, -1.0 * K, 3.2 * K) * A(-0.35, -c.side * 0.5, c.side * 0.32)
	if q > OPEN then
		local u = clamp((q - OPEN) / 0.6, 0, 1)
		lid = CF(shut.Position:Lerp(side.Position, u) + V3(0, 34 * u * (1 - u) * 1.6, 0)) * shut.Rotation:Lerp(side.Rotation, ease(u)) * CF(0, 4 * K, 0) * A(-2 * pi * u, 0, 0) * CF(0, -4 * K, 0)
		if u >= 1 and once(c, "stuck") then
			Roadside.sound("land", 1.3, 0.5, c.near)
			Roadside.puff(side * CF(0, 1, 0), 8)
		end
	end
	if y0 > 0.12 then
		local u = clamp((y0 - 0.12) / 0.36, 0, 1)
		lid = CF(side.Position:Lerp(shut.Position, ease(u)) + V3(0, 30 * u * (1 - u), 0)) * side.Rotation:Lerp(shut.Rotation, ease(u)) * CF(0, 4 * K, 0) * A(2 * pi * u, 0, 0) * CF(0, -4 * K, 0)
		if u >= 1 and once(c, "shut") then
			Roadside.sound("land", 0.9, 0.8, c.near)
			Roadside.puff(foot * CF(0, 1, 0), 14)
		end
	end
	cat:fly("Lid", lid)
	if q > THUNK and once(c, "thunk") then
		Roadside.sound("bong", 0.7, 0.7, c.near)
	end
	if q > RISE and once(c, "rise") then
		Roadside.sound("creak", 0.7, 0.8, c.near)
		Roadside.puff(foot * CF(0, 1, 0), 18)
	end
	if q > OPEN and once(c, "open") then
		Roadside.sound("boing", 0.8, 0.8, c.near)
	end
	-- Котёнок: стоит в ящике, зевает, выпрыгивает, потягивается и машет.
	do
		local a = cat
		local hop = clamp((q - OUT) / 0.36, 0, 1)
		local z = mix(2.9, -3.6, ease(hop))
		local y = (deep + 0.35) * K * (1 - hop) + 8 * K * hop * (1 - hop)
		local back = if c.scare then clamp(y0 / 0.3, 0, 1) else 0
		if back > 0 then
			z = mix(z, 2.9, ease(back))
			y = 9 * K * back * (1 - back) + (if back >= 1 then (deep + 0.35) * K else 0)
		end
		place(c, a, foot, 0, z * K, y)
		a.yaw = c.turn
		local land = if hop >= 1 then exp(-(q - OUT - 0.36) * 8) * cos((q - OUT - 0.36) * 20) else 0
		local yawn = hill(q, OPEN + 0.02, OPEN + 0.16, OUT, OUT + 0.14)
		local wave = hill(q, OUT + 0.42, OUT + 0.56, 90, 91) * (1 - ease(y0 / 0.1))
		local fear = ease(y0 / 0.12)
		local see = Roadside.look(a, c.s.d, c.s.x, 1.2) * ease((q - OUT) / 0.3) * (1 - fear)
		local reach = 0.5 * yawn + hill(hop, 0.05, 0.3, 0.7, 1)
		a.pitch = 0.25 * sin(pi * hop) * (1 - back) - 0.2 * sin(pi * back)
		a:bone("Spine", 0.22 * yawn - 0.3 * land - 0.1 * fear, see * 0.3, 0.08 * sin(q * 9) * wave)
		a:bone("Head", 0.42 * yawn + 0.2 * land - 0.35 * fear, see * 0.7, 0.14 * sin(q * 9 + 1) * wave)
		a:bone("Jaw", -0.85 * yawn - 0.35 * wave - 0.5 * fear)
		for _, s in { "L", "R" } do
			local m = if s == "L" then -1 else 1
			local hi = if s == (if c.side > 0 then "L" else "R") then wave else 0
			a:bone("Arm" .. s, 1.2 * reach + 0.6 * hi + 1.7 * fear, 0, m * (0.9 * yawn + (1.7 + 0.4 * sin(q * 15)) * hi))
			a:bone("Hand" .. s, 0.3 * reach, 0, m * 0.45 * sin(q * 15 - 0.8) * hi)
			a:bone("Leg" .. s, 0.5 * sin(pi * hop) - 0.4 * sin(pi * back))
			a:bone("Ear" .. s, -0.35 * fear, 0, m * (0.25 * yawn + 0.5 * fear + 0.08 * sin(c.t * 4)))
		end
		a:bone("Rag", 0.35 * sin(pi * hop) + 0.12 * sin(q * 7), 0, 0.2 * sin(q * 6))
		a:bone("Rag2", 0.5 * sin(pi * hop) + 0.2 * sin(q * 7 - 0.9), 0, 0.3 * sin(q * 6 - 0.9))
		lids(a, max(yawn, if q > OPEN then blink(c.t, 3) else 1) * (1 - fear) + 0.7 * fear)
	end
	-- Фенеки.
	for i = 1, 2 do
		local a = c.cast[i]
		local k = a.k
		local s = if i == 1 then -1 else 1 -- с какой стороны ямы
		local w = c.t * 17 + i * 1.7
		local alert = hill(q, 0.02 + 0.05 * i, 0.12 + 0.05 * i, 0.2, 0.28) -- вскинулись на сани, и снова рыть
		local digs = if q < 0 then 1 else (1 - alert) * (1 - ease((q - THUNK) / 0.08))
		local shock = clamp((q - RISE - 0.04 * i) / 0.34, 0, 1)
		local dive = clamp((q - OUT - 0.1 - 0.08 * i) / 0.46, 0, 1)
		local gone = if dive >= 1 then 1 else 0
		local near = if s * c.side > 0 then 0.3 else 1 -- к дороге почти не прыгает: на бровку нельзя
		local x = s * (5.0 + (3.6 * ease(shock) + 3.2 * ease(dive)) * near)
		local y: number? = nil
		a.lift = 3.2 * k * 4 * shock * (1 - shock)
		a.pitch = -0.42 * digs + 0.05 * sin(w * 2) * digs + 0.22 * sin(pi * shock)
		a.roll = 0.07 * sin(w) * digs
		if dive > 0 then
			-- Нырок: вверх, носом вниз, в песок. Потом наружу выставляются уши.
			y = 7.5 * k * 4 * dive * (1 - dive) * 0.62 - 7 * k * ease((dive - 0.55) / 0.45)
			a.pitch = 0.5 * hill(dive, 0, 0.18, 0.25, 0.45) - 1.35 * ease((dive - 0.3) / 0.35)
			local peek = ease((q - OUT - 0.75 - 0.1 * i) / 0.22)
			local wary = if c.scare then ease(y0 / 0.1) * (1 - ease((-far - 34) / 14)) else 0
			if gone == 1 then
				a.pitch = 0
				y = (mix(-7, -4.35, peek) - 1.3 * wary) * k
			end
			if dive > 0.72 and once(a, "splash") then
				Roadside.puff(foot * CF(x * K, 1, -1.5 * K), 16)
				Roadside.sound("snow_hit", 1.1, 0.4, c.near)
			end
		end
		place(c, a, foot, x * K, -1.5 * K, y)
		a.yaw = c.turn + s * (if gone == 1 then 0 else mix(1.15, -1.2, ease((dive - 0.02) / 0.2)))
		if digs > 0.5 and c.t > (a.next or 0) then
			a.next = c.t + 0.24
			Roadside.puff(foot * CF((x + s * 3.4) * K, 1.2 * K, -1.5 * K), 5)
		end
		local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
		local fear = ease(shock * 3) * (1 - gone)
		local turn = if gone == 1 then see * 0.9 else see * alert + s * 0.35 * fear
		a:bone("Chest", 0.1 * sin(w) * digs)
		a:bone("Head", 0.15 * digs + 0.35 * alert + 0.1 * fear + 0.1 * sin(w + 1) * digs, turn, 0.12 * sin(w) * digs)
		a:bone("Jaw", -0.5 * fear)
		local run = dive * (1 - gone)
		a:bone("LegFL", (0.35 + 0.8 * sin(w)) * digs + 0.7 * run + 0.5 * sin(pi * shock))
		a:bone("LegFR", (0.35 - 0.8 * sin(w)) * digs + 0.7 * run + 0.5 * sin(pi * shock))
		a:bone("LegBL", -0.25 * digs - 0.8 * run - 0.5 * sin(pi * shock))
		a:bone("LegBR", -0.25 * digs - 0.8 * run - 0.5 * sin(pi * shock))
		for _, e in { "L", "R" } do
			local m = if e == "L" then -1 else 1
			a:bone("Ear" .. e, -0.5 * run - 0.12 * sin(w + m) * digs, gone * 0.5 * see, m * (0.5 * fear + 0.12 * digs + 0.12 * sin(c.t * 6 + i + m) * gone))
		end
		a:bone("Tail", -0.55 * digs - 0.6 * fear, 0.35 * sin(w * 0.6) * digs)
		a:bone("Tail2", -0.35 * digs - 0.4 * fear, 0.5 * sin(w * 0.6 - 0.9) * digs)
		lids(a, if fear > 0.3 then 0 else blink(c.t, i))
	end
end

-- КУВШИНЫ. Голова змейки торчит из одного, кончик хвоста из другого. Юрк: голова уже в среднем, хвост в крайнем, и так по кругу за санями.
-- На третий раз голова выныривает рядом с собственным хвостом, пугается и кусает его. От хранителя прячется вся,
-- и три кувшина вприпрыжку удирают от дороги.
local JUGS = { { "JugA", -7.4, 5.2 }, { "JugB", 0, 6.4 }, { "JugC", 7.4, 4.6 } }
local SHOW = { { -9, 1, 3 }, { 0.16, 2, 1 }, { 0.72, 3, 2 }, { 1.24, 2, 3 } } -- когда, в каком голова, в каком хвост
local BITE = 1.62
local jugs = { id = "jugs", cast = { "arrive_cobra" }, tall = 3.5, aside = 42, pace = 1.3, room = { 70, 40 }, broad = 32 }
function jugs.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y, a.away = c.d, c.x, 0, 0
	c.turn = c.side * 2.4
end
function jugs.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(BITE + 0.15, -8) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > BITE + 0.12 and not c.scare and Roadside.feared(c.d) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local hide = ease(z / 0.14)
	-- Удирают вприпрыжку: по очереди, с подскоком и наклоном.
	local flee = max(0, z - 0.22)
	a.away = if z > 0.22 then a.away + 15 * dt * ease(flee / 0.3) * (1 - ease((-far - 60) / 30)) else 0
	local foot = Roadside.at(c.d, c.x + c.side * a.away) * A(0, c.turn, 0)
	local bite = q - BITE
	local ouch = if bite > 0.12 then exp(-(bite - 0.12) * 4) else 0
	local n = 1
	for i, s in SHOW do
		if q >= s[1] then
			n = i
		end
	end
	local since = q - SHOW[n][1]
	local first = n == 1
	local rim = {}
	for i, j in JUGS do
		local name, x, h = j[1], j[2], j[3]
		-- Кувшин вздрагивает, когда из него выныривают, а от укуса подпрыгивают все.
		local kick = if not first and i == SHOW[n][2] then exp(-max(0, since - 0.1) * 7) * sin(max(0, since - 0.1) * 28) else 0
		local rock = 0.05 * sin(c.t * 2.6) * (if i == SHOW[n][2] then 1 else 0) + 0.14 * kick
		local hop = 0.9 * abs(sin(min(bite - 0.12, 0.3) / 0.3 * pi)) * (if bite > 0.12 and bite < 0.42 then 1 else 0)
		if flee > 0 and a.away > 0 then
			local w = flee * 11 + i * 2.1
			hop += 2.0 * abs(sin(w / 2)) * ease(flee / 0.2)
			rock += (if i == 2 then 0.09 else 0.2) * cos(w) -- в среднем змейка: шея не должна резать край
		end
		local spot = foot * CF(x * K, hop * K, (if i == 2 then 1.2 else -0.6) * K) * A(0.1 * kick, 0, rock)
		a:fly(name, spot)
		rim[i] = spot * CF(0, h * K, 0)
	end
	-- Голова и хвост: выныривают за 0,14 с, прячутся за 0,12 до следующего раза.
	local long = if SHOW[n + 1] then SHOW[n + 1][1] - SHOW[n][1] else 99
	local out = (if first then 1 else ease((since - 0.03) / 0.16)) * (1 - ease((since - long + 0.13) / 0.12)) * (1 - hide)
	local tipOut = (if first then 1 else ease((since - 0.14) / 0.16)) * (1 - ease((since - long + 0.16) / 0.12)) * (1 - ease(z / 0.1))
	if not first and c.shown_ ~= n then
		c.shown_ = n
		Roadside.sound("boing", 1 + 0.15 * n, 0.5, c.near)
		Roadside.puff(rim[SHOW[n][2]], 3)
	end
	local at = rim[SHOW[n][2]]
	local over = 0.7 * exp(-max(0, since - 0.12) * 6) * sin(max(0, since - 0.12) * 18) * (if first then 0 else 1) -- перелёт пружиной
	-- Удирая, змейка выглядывает из среднего кувшина: гонятся или нет.
	local peek = if c.scare then ease((z - 0.45) / 0.16) else 0
	out = max(out, (0.62 + 0.38 * ease((-far - 70) / 20)) * peek)
	-- Из прыгающего кувшина шея снизу не торчит: выглядывая на бегу, змейка целиком внутри.
	local deep = mix(-11, -3.1, out)
	deep = mix(deep, max(deep, -3.9), ease((peek - 0.05) / 0.3))
	local root = at * CF(0, (deep + over - 14 * ease((z - 0.14) / 0.08) * (1 - peek)) * K, 0)
	local rel = Roadside.at(c.d, c.x):PointToObjectSpace(root.Position)
	a.d, a.x, a.y, a.yaw = c.d - rel.Z, c.x + rel.X, rel.Y, c.turn
	-- Шея волной под дудку, которую никто не играет; в третий раз поворачивается к хвосту.
	local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
	local startled = hill(q, SHOW[4][1] + 0.18, SHOW[4][1] + 0.26, BITE, BITE + 0.1)
	local lunge = hill(bite, -0.06, 0.05, 0.16, 0.32)
	local tail = -1.45 -- хвост в правом кувшине
	local face = mix(see, tail, max(startled, lunge))
	local dance = out * (1 - max(startled, lunge))
	local w = c.t * 4.2
	for i = 1, 5 do
		local lean = 0.2 * sin(w - i * 0.9) * dance
		local s = 0.12 * startled - 0.02 * i * startled
		a:bone("Neck" .. i, ((if i > 2 then 0.12 else -0.1) * (1 - lunge) - 0.05 * over) * out, if i > 1 then face * 0.13 * out else 0, (lean + s - 0.27 * lunge) * out)
	end
	-- В горловину и обратно носом вверх, иначе морда проходит сквозь стенку.
	a:bone("Head", mix(1.35, -0.15, ease((out - 0.45) / 0.4)) + 0.25 * startled + 0.2 * ouch, face * 0.45 * ease((out - 0.45) / 0.4), 0.1 * sin(w) * out)
	a:bone("Jaw", -0.12 - 0.6 * startled - 0.75 * hill(bite, -0.08, 0, 0.04, 0.09) - 0.7 * ouch)
	local lick = max(0, sin(c.t * 7)) ^ 3
	a:bone("Tongue", 0.5 * sin(c.t * 30) * lick)
	local hood = out * (0.9 + 0.25 * startled)
	a:bone("HoodL", 0, -1.25 * (1 - hood))
	a:bone("HoodR", 0, 1.25 * (1 - hood))
	lids(a, if startled > 0.3 or ouch > 0.3 then 0 else blink(c.t, 1))
	local tip = rim[SHOW[n][3]] * CF(0, (mix(-6.5, -1.2, tipOut) + 0.6 * ouch * abs(sin(bite * 30))) * K, 0)
	a:fly("Tip", (if z > 0.12 then AWAY else tip) * A(0, 0, 0.16 * sin(w * 1.3) + 0.35 * ouch * sin(q * 32)))
	a:bone("Tip2", 0.1 * sin(q * 9), 0, 0.35 * sin(w * 1.3 - 0.9) + 0.25 * sin(c.t * 38) * (0.4 + ouch))
	if bite > 0 and once(c, "chomp") then
		Roadside.sound("chomp", 1.4, 0.7, c.near)
	end
	if bite > 0.12 and once(c, "ouch") then
		Roadside.sound("peep", 1.7, 0.8, c.near)
	end
	if z > 0.22 and once(c, "ran") then
		Roadside.sound("glass", 0.7, 0.6, c.near)
	end
end

-- СМЕЛЬЧАК. Верблюжонок дремлет на ковре. Ковёр принюхивается к саням краем, натягивается и срывается в полёт вместе с ним.
-- Верблюжонок лежит на нём животом и держит передний край зубами; рядом с санями ковёр крутит петлю, наверху зад отрывается и болтается, зубы держат. Понравилось: встал и правит стоя.
-- От хранителя ковёр сворачивается в рулон вместе с хозяином, наружу торчит голова.
local SNIFF, TAKE, LOOP, STAND = 0.0, 0.26, 0.95, 1.65
local RUG = 13 / 3 -- длина трети ковра
local carpet = { id = "carpet", cast = { "arrive_camel" }, tall = 3.4, aside = 33, broad = 22, late = 0.6, room = { 66, 80 } }
function carpet.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.y, a.high = c.d - 60, c.x, 0, 0, 0
end
function carpet.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 1.45 * c.v then
		c.q = 0
		Roadside.sound("sparkle", 0.9, 0.5, c.near)
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	if q > STAND + 0.35 and not c.scare and Roadside.feared(a.d) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local full = clamp(0.62 * c.v, 26, 58)
	if z > 0 then
		a.run *= exp(-dt * 4)
		if a.run < 1.5 then
			a.run = 0
		end
	elseif q > TAKE then
		a.run = full * ease((q - TAKE) / 0.5)
	end
	a.d += a.run * dt
	local fly = ease((q - TAKE) / 0.35) * (1 - ease(z / 0.3))
	local u = clamp((q - LOOP) / 0.62, 0, 1)
	local turn = 2 * pi * ease(u)
	local R = 3.6 * K
	local bob = 0.5 * sin(q * 5) * fly
	local high = (2.6 + bob) * K * fly
	-- Петля: вперёд-вверх-назад-вниз, ковёр всегда под ногами.
	local mid = Roadside.at(a.d, a.x) * CF(0, 0.35 * K + high + R * (1 - cos(turn)), 0) * CF(0, 0, -R * sin(turn) * 0.55)
	local stood = ease((q - STAND) / 0.22) * (1 - ease(z / 0.08))
	local bank = -c.side * (0.22 * stood * sin((q - STAND) * 4) + 0.1 * fly * sin(q * 3))
	local tug = hill(q, TAKE - 0.08, TAKE + 0.02, TAKE + 0.12, TAKE + 0.4)
	local deck = mid * A(turn + 0.22 * tug, 0, bank)
	-- Ковёр бежит волной; пока спит, лежит, край принюхивается.
	local w = q * 15
	local amp = 0.16 * fly + 0.02
	local sniff = hill(q, SNIFF, 0.1, TAKE - 0.04, TAKE + 0.05)
	-- Середина ковра всегда под животом, волной ходят края; передний загнут вверх, за него и держится.
	local curl = 0.44 * ease((q - TAKE + 0.05) / 0.14) * (1 - 0.75 * ease((q - STAND) / 0.22))
	local lead = 1.1 * amp * sin(w - 1.4) - 0.62 * sniff * (0.8 + 0.2 * sin(q * 40)) - curl
	local trail = 1.4 * amp * sin(w - 2.8)
	local rolled = clamp(z / 0.3, 0, 1)
	if rolled < 0.5 then
		local bend = lead - 1.4 * rolled
		a:fly("Rug1", deck * (CF(0, 0, RUG * K) * A(bend, 0, 0) * CF(0, 0, 0.5 * RUG * K)):Inverse())
		a:bone("Rug2", bend)
		a:bone("Rug3", (if fly > 0.5 then trail else min(0, trail)) - 1.4 * rolled)
		a:fly("Roll", AWAY)
	else
		a:fly("Rug1", AWAY)
		-- Рулон докатился и дрожит.
		a.spin = (a.spin or 0) + a.run * dt / (2 * K)
		local calm = ease((-far - 34) / 16)
		local roll = Roadside.at(a.d, a.x) * CF(0, 2.05 * K, 0) * A(0, c.side * 0.35, 0)
		a:fly("Roll", roll * A(-0.25 * sin(min(1, z) * 14) * exp(-z * 2.6) + 0.02 * sin(q * 46) * (1 - calm), 0, 0))
		if once(a, "rolled") then
			Roadside.sound("whoosh", 0.8, 0.6, c.near)
			Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 12)
		end
	end
	if q > TAKE and once(a, "off") then
		Roadside.sound("whoosh", 1.1, 0.8, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 16)
	end
	if q > LOOP and once(a, "loop") then
		Roadside.sound("whoosh", 1.4, 0.8, c.near)
	end
	-- Верблюжонок. Распластан: ноги в стороны, живот на ковре, шея вытянута.
	local asleep = 1 - ease((q - 0.1) / 0.12)
	local flat = (1 - stood) * (1 - ease(z / 0.05))
	local cling = ease((q - TAKE + 0.05) / 0.14) * flat
	local shake = sin(w * 1.7)
	local hang = hill(u, 0.22, 0.42, 0.6, 0.82) -- вниз головой: зад отвис, держат зубы
	local body: CFrame
	local calm = if z > 0 then ease((-far - 34) / 16) else 0
	if rolled < 0.5 then
		body = deck * CF(0, (0.12 + 0.2 * stood - 1.38 * flat * ease((q - TAKE + 0.05) / 0.14) + 0.25 * stood * abs(sin(q * 7))) * K, mix(0.6, 0.05, cling) * K) * CF(0, 1.6 * K, -1.7 * K) * A(-0.42 * hang, 0, 0) * CF(0, -1.6 * K, 1.7 * K)
	else
		-- Внутри рулона, головой к дороге.
		body = Roadside.at(a.d, a.x) * CF(0, 2.05 * K, 0) * A(0, c.side * (pi / 2 + 0.35), 0) * CF(0, (-2.75 + 1.0 * (1 - ease((z - 0.12) / 0.2)) + 0.04 * sin(q * 46) * (1 - calm)) * K, 0.6 * K)
	end
	local rel = Roadside.at(a.d, a.x):ToObjectSpace(body)
	a:fly("Body", body * CF(0, 2.2 * K, -0.2 * -K))
	a.yaw, a.y = 0, rel.Y
	local side = if rolled < 0.5 then 0 else 1
	local see = mix(Roadside.look(a, c.s.d, c.s.x, 1.5) * (1 - asleep), 0, side)
	if side == 1 then
		see = c.side * -0.5 * calm
	end
	a:bone("Chest", 0.06 * shake * cling)
	a:bone("Neck", mix(mix(-0.25, 0.2, stood), -0.72 + 0.4 * hang, max(cling, asleep)) - 0.9 * side + 0.35 * calm, see * 0.35)
	a:bone("Head", mix(0.05, 0.5, max(cling, asleep)) + 0.55 * side, see * 0.6, 0.1 * stood * sin(q * 7))
	a:bone("Jaw", -0.12 * cling - 0.45 * stood - 0.3 * side * (1 - calm))
	for _, s in { "L", "R" } do
		local m = if s == "L" then -1 else 1
		local wide = max(cling, asleep * 0.8) * 1.3
		local ride = stood * 0.35
		a:bone("LegF" .. s, 1.15 * flat + ride + 1.4 * side, 0, m * (wide + 0.2 * stood))
		a:bone("LegB" .. s, -0.9 * flat - ride - 1.4 * side + 0.3 * hang * sin(q * 24 + m), 0, m * (wide * 1.14 + 0.2 * stood))
		a:bone("Ear" .. s, -0.4 * cling, 0, m * (0.3 * shake * cling + 0.2 * sin(c.t * 5)))
	end
	a:bone("Hump1", 0.22 * sin(w * 0.9) * fly + 0.4 * tug, 0, 0.18 * sin(w * 0.7) * fly)
	a:bone("Hump2", 0.22 * sin(w * 0.9 - 1) * fly + 0.4 * tug, 0, 0.18 * sin(w * 0.7 - 1) * fly)
	a:bone("Tail", -0.7 * cling, 0, 0.5 * sin(q * 9))
	lids(a, max(asleep, max(hill(u, 0.05, 0.2, 0.75, 0.95), if side == 1 then 1 - calm else blink(c.t, 1))))
end

return { dig, jugs, carpet } :: { any }
end
