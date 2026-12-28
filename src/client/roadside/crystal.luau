--!strict
-- Обочина кристаллов: хор летучих мышей, ювелир-аксолотль, саламандра на осколке. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- ХОР. Три летучие мыши висят на хрустальной дуге и поют саням по очереди. Набрали воздуха, грянули вместе, а маленькая тянет ноту выше всех,
-- большие зажимают уши. Дуга лопается посередине: вспышка, осколки, половины провисают. Все трое падают, у земли раскрывают крылья и садятся на то, что осталось, головой не туда.
-- Стоят и моргают. От хранителя опрокидываются обратно вниз головой, заворачиваются в крылья и качаются гроздью,
-- ближний приоткрывает крыло, как занавеску, выглядывает одним глазом и захлопывается.
local SEAT = { -5.3, 5.3, 0 } -- где кто на дуге, в мерках модели; маленькая посередине
local CHORD, SOLO, BREAK, HOME = 0.35, 0.66, 1.15, 0.72
local choir = { id = "choir", cast = { "arrive_bat", "arrive_bat", "arrive_bat" }, broad = 34, pace = 1.2, tall = 2.8, each = { 2.8, 2.8, 2.15 }, aside = 38, room = { 74, 34 } }
function choir.set(c: any)
	c.face = c.side * 2.45
	for _, a in c.cast do
		a.d, a.x, a.y = c.d, c.x, 0
	end
end
function choir.pose(c: any, _dt: number)
	local K = c.cast[1].k
	if c.q < 0 and Roadside.due(BREAK + HOME + 0.45) then
		c.q = 0
		Roadside.sound("peep", 0.7, 0.5, c.near)
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > BREAK + HOME + 0.1 and not c.scare and Roadside.feared(c.d) then
		c.scare = q
	end
	local foot = Roadside.at(c.d, c.x) * A(0, c.face, 0)
	-- Дуга гудит от хора и вздрагивает от каждой посадки.
	local ring = 0.012 * hill(q, SOLO, BREAK, BREAK, BREAK + 0.5) * sin(q * 70)
	local first = c.cast[1]
	for i = 2, 3 do
		for _, name in { "Perch", "Arc", "Arc1", "Arc2", "Flash", "Sh1", "Sh2", "Sh3", "Sh4", "Sh5" } do
			c.cast[i]:fly(name, AWAY)
		end
	end
	first:fly("Perch", foot)
	local broken = q - BREAK
	first:fly("Arc", if broken < 0 then foot * A(0, 0, ring) else AWAY)
	-- Половины держатся за колонны и провисают; каждая посадка их качает.
	local bent = { 0, 0 }
	for k = 1, 2 do
		local m = if k == 1 then 1 else -1
		if broken >= 0 then
			local sat = broken - HOME - 0.09 * k
			bent[k] = m * ((if k == 1 then 0.13 else 0.21) * Roadside.spring(broken * 1.4, 11) + (if sat > 0 then 0.09 * exp(-sat * 5) * sin(sat * 22) else 0))
			first:fly("Arc" .. k, foot * CF(m * 7.9 * K, 11 * K, 0) * A(0, 0, bent[k]))
		else
			first:fly("Arc" .. k, AWAY)
		end
	end
	local middle = foot * CF(0, 12.4 * K, -0.6 * K)
	first:fly("Flash", if broken >= 0 and broken < 0.11 then middle * A(0, 0, broken * 9) else AWAY)
	for k = 1, 5 do
		local u = broken / 1.0
		if broken < 0 then
			first:fly("Sh" .. k, AWAY)
		else
			-- Веером из разлома, падают и остаются лежать.
			local ang = (k - 3) * 0.62
			local t = min(broken, 0.62 + 0.06 * k)
			local y = 12.4 + (9 + 3 * (k % 2)) * t - 0.5 * 80 * t * t
			local p = V3(sin(ang) * 7 * t, max(0.35, y), -(1.5 + 1.5 * (k % 3)) * t)
			local still = y <= 0.35 or u > 1
			first:fly("Sh" .. k, foot * CF(p * K) * A(if still then 1.45 else broken * (9 + k), k * 1.3, if still then 0.2 * k else broken * 7))
		end
	end
	for i, a in c.cast do
		local small = i == 3
		local s = SEAT[i]
		local spread0 = 0.7 -- соседи близко: крылья в хоре не во всю ширь
		-- Вокруг дуги: pi висит вниз головой, 2 pi стоит на ней, 3 pi снова висит.
		local over, yaw, wrap = pi, pi, 0.75
		local spread, flap, jaw, up, shut, ears = 0, 0, 0, 0, blink(c.t, i), 0
		local swing = 0.07 * sin(c.t * 2.4) -- качаются в лад
		local off = V3(0, 0, 0)
		a.d, a.x, a.yaw = c.d, c.x, c.face
		local peep = 0
		local see = Roadside.look(a, c.s.d, c.s.x, 1.2)
		-- Распевка: каждый на свою долю.
		local beat = (c.t / 1.2 + (i - 1) / 3) % 1
		local sing = hill(beat, 0, 0.08, 0.2, 0.34)
		if q < 0 then
			jaw, up = -0.5 * sing, 0.18 * sing
			see *= 0.6
			spread = 0.12 * sing
		else
			local breath = hill(q, 0.02 * i, 0.3, CHORD - 0.04, CHORD + 0.04)
			local loud = hill(q, CHORD, CHORD + 0.08, SOLO, SOLO + 0.12)
			local solo = hill(q, SOLO - 0.05, SOLO + 0.14, BREAK - 0.02, BREAK + 0.06)
			swing += 0.22 * breath - 0.5 * loud
			up = -0.25 * breath + 0.35 * loud
			jaw = -0.75 * loud
			spread = spread0 * loud
			wrap *= 1 - loud
			ears = 0.5 * breath
			if small then
				jaw = -0.85 * max(loud, solo)
				up += 0.4 * solo
				spread = max(spread, 0.6 * solo + 0.08 * sin(q * 50) * solo)
				wrap *= 1 - solo
				swing -= 0.3 * solo + 0.03 * sin(q * 60) * solo
			else
				-- Большие косятся на маленькую и зажимают уши крыльями.
				see = mix(see, if s < 0 then -1.1 else 1.1, solo)
				shut = max(shut, 0.75 * solo)
				ears = mix(ears, -0.9, solo)
				c.clasp = solo
				swing += 0.12 * solo * sin(q * 22 + i)
			end
		end
		-- Сорвались: падение, вираж у земли, наверх и на дугу стоя.
		local t = q - BREAK - (if small then 0 else 0.09 * i)
		local clasp = if small then 0 else hill(q, SOLO, SOLO + 0.2, BREAK - 0.02, BREAK + 0.05)
		local hold = foot
		if t > 0 then
			local u = clamp(t / HOME, 0, 1)
			if small then
				s = 1.45 * ease(u) -- посередине теперь дыра: подсела к большому
			end
			local m = if s < 0 then 1 else -1
			hold = foot * CF(m * 7.9 * K, 11 * K, 0) * A(0, 0, (if s < 0 then bent[1] else bent[2]) * ease(u)) * CF(-m * 7.9 * K, -11 * K, 0)
			local zb = 11 + 1.4 * cos(pi * s / 16.4)
			local drop = hill(u, 0, 0.4, 0.42, 0.98)
			local fly = hill(u, 0.3, 0.42, 0.9, 1)
			off = V3(0, -(zb - 5.6) * (if u < 0.4 then (u / 0.4) ^ 2 else drop) + 1.8 * hill(u, 0.7, 0.88, 0.88, 1), -3.4 * hill(u, 0.12, 0.45, 0.55, 0.95))
			over = pi + pi * ease((u - 0.16) / 0.36)
			yaw = pi + pi * ease((u - 0.3) / 0.4)
			swing = 0.35 * fly * (1 - u)
			spread = 0.75 * fly
			flap = fly
			wrap = 0.5 * (1 - fly) * (if u >= 1 then 1 else 0)
			jaw = -0.6 * (1 - ease((u - 0.8) / 0.2))
			ears = 0.7 * (1 - u)
			up = 0.3 * (1 - u)
			shut = if u < 0.9 then 0 else blink(c.t * 2.4, i)
			see = Roadside.look(a, c.s.d, c.s.x, 1.2) * u
			if u >= 1 then
				-- Стоит на дуге и не понимает, где верх: покачивается, оглядывается на соседей.
				local z = t - HOME
				if once(a, "sat") then
					Roadside.sound("glass", 1.2 + 0.1 * i, 0.35, c.near)
				end
				swing = 0.16 * exp(-z * 4) * sin(z * 15) + 0.05 * sin(q * 3 + i)
				see = mix(see, if small then 1.1 * sin(z * 4.5) else -s / 5.3 * 0.9, hill(z, 0.05, 0.2, 0.5, 0.75))
				up = 0.12 * hill(z, 0.05, 0.2, 0.5, 0.75)
				spread = 0.3 * exp(-z * 5) * abs(sin(z * 15))
				wrap = 0.5
			end
		end
		if c.scare then
			-- Опрокинулись, закутались на обороте и повисли гроздью. Последний выглядывает.
			local z = q - c.scare - 0.05 * i
			local calm = ease((-far - 34) / 16)
			over = 2 * pi + pi * ease(z / 0.34)
			yaw = 2 * pi + pi * ease((z - 0.22) / 0.34)
			local hung = max(0, z - 0.3)
			swing = (0.5 * exp(-hung * 2.2) + 0.12) * sin(hung * 9 - 0.4 * i) * (if hung > 0 then 1 else 0) + 0.03 * sin(q * 46 + i) * (1 - calm)
			wrap = mix(0.5, if small then 1.35 - 0.7 * calm else 1.35 - 0.4 * calm, ease((z - 0.12) / 0.26))
			spread, jaw = 0, 0
			ears = -0.8 * ease(z / 0.2) * (1 - calm)
			up = -0.4 * ease(z / 0.3) * (1 - calm)
			shut = ease(z / 0.12) * (1 - calm)
			see *= calm
			if i ~= 2 or far < 30 then -- выглядывают по очереди, чаще ближний
				peep = hill((z + (if i == 1 then 0.0 else 0.55)) % 1.25, 0.44, 0.56, 0.98, 1.06) * (if z > 0.3 then 1 - calm else 0)
				shut *= 1 - peep
				up = mix(up, 0.3, peep)
				see = mix(see, 0.9 * sin(z * 7), peep)
			end
			if z > 0.3 and once(a, "hung") then
				Roadside.sound("glass", 0.9 + 0.1 * i, 0.3, c.near)
			end
		end
		-- Корень на оси дуги: радиус разный, когда висит и когда стоит.
		local r = mix(0.5, 1.15, 0.5 + 0.5 * cos(over)) * a.k
		local zb = 11 + 1.4 * cos(pi * s / 16.4)
		local spot = hold * CF(-s * K, zb * K, 0) * CF(off * K) * A(0, yaw, 0) * A(over + swing, 0, 0) * CF(0, r, 0)
		local rel = Roadside.at(c.d, c.x):PointToObjectSpace(spot.Position)
		a.d, a.x, a.y = c.d - rel.Z, c.x + rel.X, rel.Y
		a.yaw, a.pitch = c.face + yaw, over + swing
		local down = if cos(over) < 0 then -1 else 1 -- вниз головой лево и право меняются
		a:bone("Head", up, see * down * 0.9, 0.08 * sin(c.t * 2.4 + i))
		a:bone("Jaw", jaw)
		local w = q * 22 + i
		local all = wrap
		for _, side in { "L", "R" } do
			local m = if side == "L" then -1 else 1
			wrap = all * (1 - 0.8 * peep * (if (m > 0) == (c.side > 0) then 1 else 0.15))
			local beatIt = flap * sin(w)
			a:bone("Wing" .. side, 0.35 * flap * cos(w), m * (wrap * (1 - spread * 0.6) + 0.55 * clasp), m * (0.75 * spread + 0.75 * beatIt + 1.5 * clasp - 0.25 * wrap))
			a:bone("Wing" .. side .. "2", 0, m * (1.15 * wrap * (1 - spread) + 1.0 * clasp), m * (0.3 * spread + 0.6 * flap * sin(w - 0.9)))
			a:bone("Ear" .. side, 0.3 * ears, 0, m * (0.25 * ears + 0.06 * sin(c.t * 5 + i)))
			a:bone("Leg" .. side, 0.5 * flap + 0.1 * sin(c.t * 2.4), 0, 0)
		end
		lids(a, shut)
		-- Звонкая капля вылетает изо рта и поднимается, кружась.
		local born, age = false, 0
		if q < 0 then
			age = beat * 1.2 - 0.1
			born = age > 0
		elseif t <= 0 then
			age = if q > CHORD then q - CHORD else q + 0.6
			born = true
		else
			age = BREAK - CHORD + t * 2.4
			born = t < 0.5
		end
		if born and age < 1.7 then
			local side = foot * CF(-s * K + 1.4 * sin(age * 6 + i), (zb - 3.6 + 5.5 * age) * K, -(2.4 + 2.4 * ease(age / 0.5)) * K)
			a:fly("Note", side * A(0, age * 7, 0.3 * sin(age * 9)))
		else
			a:fly("Note", AWAY)
		end
	end
	if q > CHORD and once(c, "sang") then
		Roadside.sound("peep", 1, 0.7, c.near)
		Roadside.sound("bong", 1.7, 0.4, c.near)
	end
	if q > SOLO + 0.1 and once(c, "high") then
		Roadside.sound("peep", 1.9, 0.7, c.near)
	end
	if q > BREAK and once(c, "broke") then
		Roadside.sound("glass", 1.5, 1, c.near)
		Roadside.sound("crack", 1.3, 0.9, c.near)
		Roadside.puff(middle, 26)
	end
end

-- ЮВЕЛИР. Аксолотль качает педаль и точит камень. Завидев сани, поднимает его над головой, а камень скользкий: выскользнул, ладонь, макушка.
-- Камень падает на крутящийся круг, вылетает из-под него уже короной и садится мастеру на голову. Мастер щупает зубцы то одной лапой, то другой,
-- корона съезжает ему на глаз, он подпихивает её обратно и важничает.
-- От хранителя мастер падает за станок и держит корону двумя руками.
local LIFT, SLIP = 0.1, 0.56
local TOSS = { { 0.56, 0.24, 3 }, { 0.8, 0.26, 3.6 }, { 1.06, 0.24, 2.4 }, { 1.3, 0.62, 11 } } -- когда, сколько летит, как высоко
local CROWN = 1.92
local jewel = { id = "jewel", cast = { "arrive_axolotl" }, broad = 26, pace = 1.35, tall = 3.5, aside = 32, room = { 60, 24 } }
function jewel.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.turn, a.rate = c.d, c.x, 0, 13
end
function jewel.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(CROWN + 0.6) then
		c.q = 0
		Roadside.sound("peep", 0.8, 0.5, c.near)
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > CROWN + 1.3 and not c.scare and Roadside.feared(c.d, -25) then
		c.scare = q
	end
	a.yaw = c.side * 2.35
	local home = Roadside.at(c.d, c.x) * A(0, a.yaw, 0)
	local P = function(x: number, y: number, z: number): Vector3 return (home * CF(-x * K, z * K, y * K)).Position end -- точка в мерках лепки
	local up = ease((q - LIFT) / 0.3) * (1 - ease((q - SLIP) / 0.12))
	local pump = if q < LIFT then 1 else 0
	local w = c.t * 9
	local o = c.side * 1.8 -- станок сбоку от мастера, дальше от дороги
	local bend, twist, head, tilt, jaw, shut = 0.12 + 0.05 * sin(w) * pump, c.side * 0.42 * (1 - ease(q / 0.25)), -0.22, 0, 0, blink(c.t, 1)
	local see = Roadside.look(a, c.s.d, c.s.x, 1.5) * ease(q / 0.2)
	local arms: { [string]: number }, out: { [string]: number }, hands: { [string]: number } = { L = 0.95, R = 0.95 }, { L = -0.25, R = -0.25 }, { L = 0.35, R = 0.35 }
	local gill, tail, tailUp, hop = 0.08 * sin(c.t * 2.2), 0.25 * sin(c.t * 2.2), 0, 0
	local knee = 0.35 * max(0, sin(w)) * pump
	local eyesUp = 0
	if q >= 0 then
		gill += 0.55 * hill(q, 0, 0.12, 0.6, 0.95)
		-- Поднял напоказ, привстал и ведёт за санями.
		bend = mix(0.12, -0.16, up)
		head = mix(-0.22, 0.12, ease((q - LIFT) / 0.3))
		twist += 0.35 * see * up
		jaw = -0.4 * up
		for _, k in { "L", "R" } do
			arms[k] = mix(0.95, 2.75, up)
			hands[k] = mix(0.35, 0.1, up)
		end
	end
	-- Точки, от которых камень отскакивает.
	local grind = P(o * 0.72, -2.75, 5.5)
	local palm, hat = P(-2.6, -1.9, 5.4), P(0, -0.4, 7.9)
	local top = P(0, -0.7, 8.6)
	local stops = { top, palm, hat, P(o, -3.3, 5.9), hat }
	local gem: CFrame
	if q < SLIP then
		local at = grind:Lerp(top, ease((q - LIFT) / 0.3))
		gem = CF(at) * A(0, a.yaw + (if q < 0 then 0.6 * sin(c.t * 1.7) else q * 5), 0.12 * sin(w * 1.5) * pump)
		a.last = 5 * q
	elseif q < CROWN then
		local n = 1
		for i, h in TOSS do
			if q >= h[1] then
				n = i
			end
		end
		local h = TOSS[n]
		local z = clamp((q - h[1]) / h[2], 0, 1)
		gem = CF(stops[n]:Lerp(stops[n + 1], z) + V3(0, h[3] * K * 4 * z * (1 - z), 0)) * A(0, a.yaw + 5 * SLIP, 0) * A(0, 0, (if n == 4 then 6 else 2) * pi * ease(z) * (if n % 2 == 0 then -1 else 1))
		if a.toss ~= n then
			a.toss = n
			Roadside.sound(if n == 4 then "whoosh" else "boing", 0.9 + 0.12 * n, 0.55, c.near)
			if n == 4 then
				Roadside.puff(CF(P(o, -3.3, 5)), 18)
				Roadside.sound("crack", 1.7, 0.6, c.near)
			end
		end
		local since = q - h[1]
		local soon = ease(1 - (h[1] + h[2] - q) / 0.2) -- вот-вот поймает
		-- Глаза всё время на камне: шея за ним.
		local eye = P(0, -0.4, 5.6)
		local to = home:VectorToObjectSpace(gem.Position - eye)
		see = clamp(math.atan2(-to.X, -to.Z), -1.3, 1.3)
		if to.Z > 0 then
			see = 0.9
		end
		head = clamp(math.atan2(to.Y, 5 * K), -0.5, 0.75)
		eyesUp = 1
		jaw = -0.55
		gill = 0.6 + 0.25 * sin(q * 20)
		if n == 1 then
			arms.R, out.R = 1.5, 0.5
			arms.L, out.L = 2.3, 0.6
		elseif n == 2 then
			arms.R, out.R = 1.5 + 1.1 * hill(since, 0, 0.1, 0.14, 0.34), 0.5
			arms.L, out.L = 1.6, 1.2
			bend = 0.2 * soon
			hop = 0.5 * hill(since, 0, 0.12, 0.2, 0.36)
		elseif n == 3 then
			head = 0.35 - 0.6 * exp(-since * 12) -- отбил макушкой
			bend = 0.3 * exp(-since * 10) + 0.35 * soon
			arms.L, arms.R, out.L, out.R = 1.3, 1.3, 1.5, 1.5
			hop = 0.7 * hill(since, 0.02, 0.14, 0.2, 0.4)
		else
			-- Проводил взглядом в небо, руки опустились, потом заметался: где он.
			head = 0.75
			see = 0.5 * sin(since * 16) * hill(since, 0.3, 0.42, 0.72, 0.85)
			arms.L, arms.R = mix(1.7, 0.9, ease(since / 0.4)), mix(1.7, 0.9, ease(since / 0.4))
			out.L, out.R = 0.5 * ease(since / 0.5), 0.5 * ease(since / 0.5)
			bend = -0.12
		end
	else
		-- Корона. Присел от удара, скосил глаза вверх, понял, расправил плечи.
		local z = q - CROWN
		local hit = exp(-z * 7) * cos(z * 20)
		local left = hill(z, 0.12, 0.22, 0.34, 0.46) -- глаза на лоб, лапы щупают зубцы по очереди
		local right = hill(z, 0.34, 0.45, 0.56, 0.68)
		local over = hill(z, 0.6, 0.7, 1.02, 1.12) -- от щупанья съехала на глаз
		local push = hill(z, 0.84, 0.98, 1.12, 1.3) -- и правая лапа пихает её на место
		local feel = max(left, right)
		local proud = ease((z - 1.16) / 0.2)
		a.over = over
		bend = 0.35 * hit - 0.2 * proud
		head = mix(-0.34 * max(feel, push) - 0.25 * hit - 0.15 * over, 0.14, proud) -- наклоняет голову под лапу
		tilt = 0.2 * (left - right) + 0.22 * over - 0.3 * hill(z, 1.02, 1.1, 1.14, 1.3)
		see *= proud
		eyesUp = 1.5 * (1 - proud) * (1 - over)
		see += 0.4 * over
		gill = 0.6 * proud + 0.15 * sin(q * 5) * proud
		jaw = -0.35 * proud - 0.5 * feel - 0.25 * over
		tail = 0.5 * sin(q * 6) * proud
		tailUp = 0.4 * proud
		arms.L, arms.R = 0.35 + 2.45 * left, 0.35 + 2.45 * max(right, push)
		out.L, out.R = 0.95 * proud + 0.35 * left + 0.7 * over, 0.95 * proud + 0.35 * max(right, push)
		hop += 0.35 * hill(z, 1.02, 1.1, 1.14, 1.28)
		hands.L, hands.R = 1.2 * proud - 0.35 * left, 1.2 * proud - 0.35 * max(right, push)
		if once(a, "crown") then
			Roadside.sound("bong", 1.5, 0.7, c.near)
			Roadside.sound("sparkle", 1.2, 0.6, c.near)
		end
		if c.scare then
			-- Рухнул за станок: из-за круга торчит корона и дрожит.
			local y = q - c.scare
			local calm = ease((-far - 26) / 16)
			local duck = ease(y / 0.16) * (1 - calm) * (1 - 0.5 * hill((y + 0.15) % 0.95, 0.5, 0.58, 0.72, 0.8)) -- выглянет и снова вниз
			local to = Roadside.at(c.d, c.x):PointToObjectSpace(home * V3(-o * K * duck, 0, 0))
			a.d, a.x = c.d - to.Z, c.x + to.X -- шмыгнул за станок
			bend = mix(bend, 0.75, duck)
			head = mix(head, -0.35, duck)
			see *= 1 - duck
			gill = mix(gill, -0.9, duck)
			shut = max(shut, duck)
			tailUp = mix(tailUp, 0.9, duck)
			arms.L, arms.R = mix(arms.L, 2.9, duck), mix(arms.R, 2.9, duck)
			out.L, out.R = mix(out.L, 0.15, duck), mix(out.R, 0.15, duck)
			hands.L, hands.R = mix(hands.L, 0.8, duck), mix(hands.R, 0.8, duck)
			jaw *= 1 - duck
			a.roll = 0.035 * sin(q * 46) * duck
			if once(a, "duck") then
				Roadside.sound("peep", 1.4, 0.5, c.near)
			end
		end
		gem = CFrame.identity
	end
	a.lift = hop * K
	a:bone("Spine", -bend, twist)
	a:bone("Head", head + bend * 0.6, see * 0.75, tilt)
	a:bone("Jaw", jaw)
	for _, side in { "L", "R" } do
		local m = if side == "L" then -1 else 1
		a:bone("Arm" .. side, arms[side], 0, m * out[side])
		a:bone("Hand" .. side, hands[side] + 0.1 * sin(w * 1.4) * pump, 0, -m * 0.2)
		a:bone("Leg" .. side, if side == "R" then knee else 0)
		for i = 1, 3 do
			a:bone("Gill" .. side .. i, 0, m * -0.25 * gill, m * (gill * (1.2 - 0.3 * i) + 0.1 * sin(c.t * 3.1 - i * 0.7)))
		end
	end
	a:bone("Tail", -0.35 * tailUp, tail)
	a:bone("Tail2", -0.6 * tailUp, tail * 1.2)
	-- Глаза косит вверх: зрачки поднимаются к камню.
	a:bone("EyeL", 0.5 * eyesUp)
	a:bone("EyeR", 0.5 * eyesUp)
	lids(a, shut)
	-- Станок. Круг разгоняется, когда выстреливает, и теряет ход.
	a.rate = if q > 1.62 and q < 1.72 then 34 elseif q < LIFT then 13 else max(5, a.rate * exp(-dt * 0.4))
	a.turn += a.rate * dt
	local stand = home * CF(-o * K, 0, -3.3 * K) * A(0, c.side * 0.87, 0) -- боком: круг виден кругом, морда и лапы на чистом фоне
	a:fly("Bench", stand)
	a:fly("Wheel", stand * CF(0, 3.05 * K, 0) * A(-a.turn, 0, 0))
	if q >= CROWN then
		local z = q - CROWN
		local h: CFrame = a.rig:node("Head")
		local over: number = a.over
		gem = h * CF(0.95 * K * over, (2.35 - 1.0 * over + 0.3 * exp(-z * 6) * abs(sin(z * 16))) * K, (-0.25 - 0.45 * over) * K) * A(-0.2 * over, 0, 0.16 * exp(-z * 3) * sin(z * 14) - 0.6 * over)
	end
	local made = q >= TOSS[4][1] -- из-под круга вышла корона
	a:fly("Gemma", if made then AWAY else gem)
	a:fly("Crown", if made then gem else AWAY)
end

-- СМЕЛЬЧАК. Саламандра спит на осколке. Топот откалывает его, и осколок едет вдоль дороги. Она скребёт лапами по льду, вдруг находит равновесие,
-- встаёт боком и катит рядом с санями, как на доске. Прыжок с оборотом, осколок трескается пополам, передние лапы уезжают от задних,
-- и её растягивает, пока не щёлкнет обратно. От хранителя накрывается половинкой, как крышей.
local SLIDE, FOUND, FLIP, SPLIT, SNAP = 0.2, 0.7, 1.15, 1.85, 2.4
local surf = { id = "surf", cast = { "arrive_newt" }, broad = 24, tall = 3.6, aside = 34, late = 0.3, room = { 70, 90 } }
function surf.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.board, a.y = c.d - 56, c.x, 0, 0, 0
	a.front, a.gap = 0, 0
end
function surf.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 1.75 * c.v then
		c.q = 0
		Roadside.sound("crack", 1.2, 0.8, c.near)
		Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 1, 0), 14)
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	local full: number = clamp(0.72 * c.v, 30, 66)
	if q > SPLIT then
		a.run *= exp(-dt * (if q < SNAP then 0.9 else 2.6))
		if a.run < 1.2 then
			a.run = 0
		end
	elseif q > SLIDE then
		a.run = full * ease((q - SLIDE) / 0.6)
	end
	if q > SPLIT and q < SNAP then
		local was = a.gap
		a.gap = 3.6 * ease((q - SPLIT) / (SNAP - SPLIT)) ^ 0.8
		a.d += a.run * dt - (a.gap - was) * K * 0.5 -- задние лапы отстают
	else
		a.d += a.run * dt
	end
	local wake = ease((q - 0.04) / 0.12)
	local panic = hill(q, 0.12, 0.25, FOUND - 0.1, FOUND + 0.1)
	local ride = hill(q, FOUND - 0.1, FOUND + 0.2, FLIP + 0.1, FLIP + 0.3)
	local u = clamp((q - FLIP) / (SPLIT - FLIP), 0, 1)
	local air = 4 * u * (1 - u)
	local fast = min(1, a.run / 30)
	local w = q * 26
	-- Доска: дрожит на ходу, задирает нос, в прыжке делает полный оборот под лапами.
	local rattle = 0.03 * sin(q * 40) * fast * (1 - min(1, air * 3))
	local nose = 0.1 * hill(q, SLIDE, SLIDE + 0.2, 0.7, 0.95) + 0.34 * hill(u, 0, 0.14, 0.3, 0.5) - 0.18 * hill(u, 0.55, 0.75, 0.92, 1)
	local lean = -c.side * 0.16 * ride * sin((q - FOUND) * 5)
	local spin = 2 * pi * ease((u - 0.1) / 0.78)
	local rise = 5.5 * K * air
	local side = c.side * 1.15 * ride * (if u > 0 then 1 - ease(u / 0.8) else 1) -- стоит боком, лицом к дороге
	local base = Roadside.at(a.d, a.x) * CF(0, rise, 0)
	local board = base * A(0, spin * c.side, 0) * A(nose, 0, lean + rattle)
	a:fly("Board", if q < SPLIT then board * CF(0, 0, 0) else AWAY)
	if q >= SPLIT and once(a, "split") then
		Roadside.sound("crack", 0.9, 0.9, c.near)
		Roadside.sound("glass", 1.1, 0.7, c.near)
		Roadside.puff(base * CF(0, 1, 0), 18)
	end
	if q >= SNAP and once(a, "snap") then
		Roadside.sound("boing", 1.2, 0.9, c.near)
		a.join = a.gap
		a.rear = a.d - 0.5 * K
	end
	-- Щелчок: зад догоняет перед, половина доски остаётся позади.
	local tense = a.gap
	local back = 1
	if q >= SNAP then
		back = 1 - ease((q - SNAP) / 0.14)
		tense = a.join * back
		if not a.moved then
			a.moved = 0
		end
		local to = a.join * K * (1 - back)
		a.d += to - a.moved
		a.moved = to
	end
	local flop = if q < SNAP then 0 else ease((q - SNAP - 0.05) / 0.12)
	local bob = if q >= SNAP then exp(-(q - SNAP) * 6) * cos((q - SNAP) * 20) else 0
	-- Крыша из половинки.
	if q > SNAP + 0.3 and not c.scare and Roadside.feared(a.d) then
		c.scare = q
	end
	local z = if c.scare then clamp((q - c.scare) / 0.36, 0, 1) else 0
	local calm = if c.scare then ease((-far - 34) / 18) else 0
	local hide = ease((z - 0.1) / 0.8)
	local sit = 0.95 * K * (1 - z) -- на доске, пока та под ней
	if q >= SPLIT then
		local front = Roadside.at(a.d + tense * K, a.x)
		local slide = front * CF(0, 0, 0) * A(0.05 * sin(q * 9) * fast, 0.25 * sin((q - SPLIT) * 3) * fast, 0.05 * sin(q * 7) * fast)
		if c.scare then
			-- Подлетела, перевернулась в воздухе и накрыла. Потом край приподнимается: ушёл или нет.
			local roof = front * CF(0, (3.5 - 0.15 * bob) * K, -0.4 * K) * A(-0.12 - 0.2 * calm, 0, pi) * CF(0, 0, 0.6 * K)
			roof *= CF(0.04 * sin(q * 50) * (1 - calm), 0, 0)
			local at = slide.Position:Lerp(roof.Position, ease(z)) + V3(0, 5 * K * 4 * z * (1 - z), 0)
			a:fly("Half", CF(at) * slide.Rotation:Lerp(roof.Rotation, ease(z)))
			if z >= 1 and once(a, "roof") then
				Roadside.sound("glass", 0.8, 0.6, c.near)
				Roadside.puff(front, 8)
			end
		else
			a:fly("Half", slide)
		end
		local rear = if q < SNAP then a.d else a.rear
		if q >= SNAP then
			-- Отдача: обломок уносит назад и вбок от дороги, крутит, из-под него искры.
			local gone = q - SNAP
			a.rear -= 30 * exp(-gone * 1.1) * dt
			a.slip = (a.slip or 0) + 15 * exp(-gone * 1.4) * dt
			if gone < 1.1 and q > (a.spark or 0) then
				a.spark = q + 0.09
				Roadside.puff(Roadside.at(a.rear, a.x + c.side * a.slip) * CF(0, 0.6, 0), 5)
			end
		end
		a:fly("Half2", Roadside.at(rear, a.x + c.side * (a.slip or 0)) * A(0, (-0.4 * ease((q - SPLIT) / 0.9) - 5.5 * (1 - exp(-max(0, q - SNAP) * 1.3))) * c.side, 0))
	else
		a:fly("Half", AWAY)
		a:fly("Half2", AWAY)
	end
	local lie = max(1 - wake, flop, hide) -- на пузе
	a.yaw = side + spin * c.side
	a.pitch = nose * 0.8 * (1 - ride * 0.7) + 0.05 * sin(c.t * 2) * (1 - wake)
	a.roll = lean
	a.y = rise + sit + (0.12 * sin(c.t * 2) * (1 - wake) - 0.5 * lie + 0.2 * bob - 0.15 * ride) * K + abs(rattle) * 6
	if q > 0.04 and q < 0.4 then
		a.y += 1.4 * K * hill(q, 0.04, 0.14, 0.16, 0.34) -- подбросило
	end
	local see = Roadside.look(a, c.s.d, c.s.x, 1.5) * wake * (1 - hide)
	local head, jaw, shut = mix(-0.25, 0.1, wake), 0, if q < 0 then 1 else blink(c.t, 1)
	shut *= 1 - hill(q, 0, 0.06, 1, 1.2)
	jaw = -0.6 * panic - 0.35 * ride - 0.6 * hill(q, SPLIT, SPLIT + 0.1, SNAP, SNAP + 0.2) - 0.4 * air
	head += 0.3 * panic * sin(q * 9) - 0.25 * hill(q, SPLIT + 0.05, SPLIT + 0.2, SNAP - 0.1, SNAP) -- смотрит, как лапы разъезжаются
	if q > SPLIT and q < SNAP then
		see *= 0.3
	end
	if flop > 0 then
		head = mix(head, -0.1 + 0.3 * bob, flop)
		see *= ease((q - SNAP - 0.2) / 0.2)
	end
	if c.scare then
		head = mix(head, -0.45, hide * (1 - calm))
		shut = max(shut, hide * (1 - calm))
		see = mix(see, Roadside.look(a, c.s.d, c.s.x, 0.9), calm)
	end
	a:move("Chest", V3(0, 0, -tense), 0.12 * sin(q * 30) * (if q > SPLIT and q < SNAP then 0.3 else 0), 0.25 * side, 0)
	a:bone("Head", head, see * 0.85 - 0.25 * side)
	a:bone("Jaw", jaw)
	local splay = max(lie, 0.55 * ride)
	for i, leg in { "FL", "BR", "FR", "BL" } do
		local m = if leg == "FL" or leg == "BL" then -1 else 1
		local f = if leg == "FL" or leg == "FR" then 1 else -1
		local scr = panic * 0.95 * sin(w + (if i <= 2 then 0 else pi))
		local split = 0.7 * tense / 3.6 * f
		a:bone("Leg" .. leg, scr + split + 0.25 * air * -f + 0.5 * lie * f, 0, m * (0.95 * splay + 0.35 * air))
	end
	for k = 1, 3 do
		local n = if k == 1 then "Tail" else "Tail" .. k
		a:bone(n, 0.1 * wake - 0.14 * flop + 0.22 * air * k * 0.5 + 0.12 * panic * sin(w * 0.5 - k), (0.12 + 0.16 * ride) * k * 0.6 * sin((if q < 0 then c.t * 1.6 else q * 7) - k * 0.9) * (1 - 0.7 * hide))
	end
	a:bone("EarL", 0, 0.35 * fast, -0.4 * panic)
	a:bone("EarR", 0, -0.35 * fast, 0.4 * panic)
	lids(a, shut)
end

return { choir, jewel, surf } :: { any }
end
