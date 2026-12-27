--!strict
-- Обочина сладостей: лемур и сахарная вата, утка в какао, бурундук в пончике. Обозначения те же, что в pine.luau.
return function(Roadside: any): { any }

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, max, min, exp, clamp = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
local ease, mix, hill, lids, blink, once = Roadside.ease, Roadside.mix, Roadside.hill, Roadside.lids, Roadside.blink, Roadside.once
local AWAY = CF(0, -900, 0)

-- ВАТА. Лемур крутит палочку над чашей, ком растёт на глазах. Чаша разгоняется, ком больше, ещё больше, вздулся выше лемура, качнулся туда-сюда и хлопнулся на него:
-- посреди обочины качается облако, из него торчит полосатый хвост. Хлоп: наружу выскакивает голова в колпаке, жуёт и жмурится.
-- От хранителя голова уходит в вату по самые глаза, уши прижаты, облако дрожит, хвост трубой.
local SWELL, BIG, HUGE, GULP, POP = 0.16, 0.4, 0.62, 0.94, 1.46
local cotton = { id = "cotton", cast = { "arrive_lemur" }, tall = 3.6, aside = 44, broad = 26, pace = 1.45, room = { 36, 36 } }
function cotton.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y, a.spin = c.d, c.x, 0, 0
	c.turn = c.side * 2.35
end
function cotton.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(POP + 0.05) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > POP + 0.22 and not c.scare and Roadside.feared(c.d, -20) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	local fast = ease(q / 0.6)
	a.spin += dt * mix(7, 30, fast) * (1 - 0.92 * ease((q - GULP - 0.2) / 0.8))
	local foot = Roadside.at(c.d, c.x) * A(0, c.turn, 0)
	local gone = q - GULP
	-- Тележка трясётся всё сильнее, а когда ком сорвался, откатывается вбок и останавливается.
	local shake = 0.09 * fast * (1 - ease(gone / 0.1))
	local roll = ease((gone - 0.02) / 0.5)
	local cart = foot * CF((c.side * -6.2 * roll + shake * sin(q * 61)) * K, 0.28 * shake * abs(sin(q * 47)) * K, (-4.1 + 0.9 * roll) * K)
		* A(0.06 * shake * sin(q * 39), -c.side * 0.5 * roll, c.side * 0.16 * exp(-max(0, gone - 0.4) * 7) * sin(max(0, gone - 0.4) * 22))
	a:fly("Cart", cart)
	a:fly("Drum", cart * CF(0, 2.8 * K, 0) * A(0, a.spin, 0))
	-- Палочка ходит кругами над чашей. Чем больше ком, тем выше её приходится держать и тем сильнее она водит лапами.
	local size = ease((q - SWELL) / 0.12) + ease((q - BIG) / 0.12)
	local w = a.spin * 0.55
	local swing = 0.5 + 0.35 * size
	-- Вздутый ком перевешивает: туда, обратно, и рухнул.
	local huge = ease((q - HUGE + 0.06) / 0.1)
	local hold = V3(swing * cos(w), 4.0 + 0.7 * size + 0.35 * size * sin(w * 2), -3.1 + 1.0 * huge + swing * sin(w) * (1 - huge))
	local tipsy = huge * (1 - ease(gone / 0.05)) * sin((q - HUGE) * 19)
	local lean = A(mix(-0.32 - 0.12 * size + 0.14 * sin(w), 0.2 + 0.14 * huge * ease((q - GULP + 0.14) / 0.14), huge), 0, -0.16 * cos(w) * (1 + 0.45 * size) * (1 - huge) + 0.28 * tipsy)
	local stick = foot * CF(hold * K) * lean
	local eaten = ease(gone / 0.16)
	a:fly("Stick", if eaten >= 1 then AWAY else stick)
	-- Ком: каждый следующий вырастает вокруг прежнего и пружинит.
	local tip = stick * CF(0, 4.7 * K, 0)
	local twist = A(0.4 * sin(w), a.spin * 0.7, 0)
	local pop1 = 0.35 * exp(-max(0, q - SWELL) * 8) * sin(max(0, q - SWELL) * 34)
	local pop2 = 0.5 * exp(-max(0, q - BIG) * 7) * sin(max(0, q - BIG) * 30)
	a:fly("Wool1", if q > BIG + 0.05 then AWAY else tip * CF(0, (if q < 0 then 0 else pop1) * K, 0) * twist)
	a:fly("Wool2", if q > BIG and q < HUGE + 0.05 then tip * CF(0, (0.6 + pop2) * K, 0) * twist else AWAY)
	-- Облако: свалилось на лемура, присело, выпрямилось. Дальше живёт: переваливается, когда внутри жуют.
	local drop = clamp(gone / 0.16, 0, 1)
	local out = Roadside.spring((q - POP) * 1.3, 11) * (1 - 0.42 * ease(z / 0.16) * (1 - calm))
	local settle_ = exp(-max(0, gone - 0.16) * 5) * sin(max(0, gone - 0.16) * 19)
	local chew = ease((q - POP - 0.25) / 0.15) * (1 - ease(z / 0.1))
	local rock = 0.16 * settle_ + 0.05 * sin(q * 9) * chew + 0.1 * hill(q, GULP + 0.28, GULP + 0.36, POP - 0.1, POP) * sin(q * 26)
	local tremble = if c.scare then (1 - calm) * 0.03 * sin(q * 55) else 0
	local cloud = foot * CF(0, 3.55 * K, 0) * A(0, 0, rock + tremble) * CF(0, (0.35 * settle_ + 0.1 * abs(sin(q * 9)) * chew) * K, 0)
	local pop3 = 0.8 * exp(-max(0, q - HUGE) * 7) * sin(max(0, q - HUGE) * 30)
	local from = tip * CF(0, (1.0 + 0.8 * huge + pop3) * K, 0)
	a:fly("Wool3", if q < HUGE then AWAY elseif gone < 0 then from else CF(from.Position:Lerp(cloud.Position, ease(drop)) + V3(0, 4 * K * drop * (1 - drop), 0)) * cloud.Rotation)
	if q > SWELL and once(c, "one") then
		Roadside.sound("boing", 1.5, 0.45, c.near)
	end
	if q > BIG and once(c, "two") then
		Roadside.sound("boing", 1.2, 0.6, c.near)
	end
	if q > HUGE and once(c, "three") then
		Roadside.sound("boing", 0.8, 0.7, c.near)
		Roadside.puff(from, 6)
	end
	if gone > 0.1 and once(c, "swallow") then
		Roadside.sound("whoosh", 0.8, 0.7, c.near)
		Roadside.puff(cloud, 16)
	end
	if q > POP and once(c, "pop") then
		Roadside.sound("boing", 0.9, 0.8, c.near)
		Roadside.puff(cloud * CF(0, 4 * K, 0), 12)
	end
	if z > 0 and once(c, "dive") then
		Roadside.sound("whoosh", 1.4, 0.6, c.near)
	end
	-- Лемур.
	local inside = ease((gone - 0.08) / 0.08)
	local dizzy = hill(q, SWELL, BIG, GULP - 0.1, GULP)
	a.yaw = c.turn + 0.1 * sin(w) * (1 - inside)
	a.y = (inside * (0.42 + 1.4 * abs(sin(a.roll)) + 3.9 * out) + 0.25 * dizzy * abs(sin(q * 21))) * K
	a.roll = (rock + tremble) * inside
	a.pitch = -0.06 * size * (1 - inside)
	local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
	local wow = hill(q, HUGE, HUGE + 0.08, GULP, GULP + 0.1)
	local gape = hill(q, POP, POP + 0.1, POP + 0.24, POP + 0.34)
	local bliss = chew * (1 - gape)
	local fear = ease(z / 0.1) * (1 - calm)
	local buried = inside * (1 - ease((q - POP) / 0.08)) -- сложился внутри, чтобы колпак не торчал раньше времени
	a:bone("Spine", -0.5 * buried + 0.1 * wow + 0.05 * sin(w), 0.12 * sin(w) * (1 - inside), 0.1 * cos(w) * (1 - inside))
	a:bone("Neck", -0.4 * buried + 0.1 * wow, see * 0.3 * inside)
	a:bone("Head", (1 - inside) * (0.06 + 0.42 * wow * ease((q - HUGE - 0.05) / 0.2)) - 0.3 * gape + 0.12 * sin(q * 18) * bliss + 0.2 * calm, see * 0.6 * inside + (1 - inside) * 0.2 * sin(w), 0.16 * sin(q * 9) * bliss)
	a:bone("Jaw", -0.7 * wow - 0.75 * gape - 0.4 * abs(sin(q * 18)) * bliss)
	a:bone("Hat", 0.6 * buried + 0.12 * sin(q * 18 - 1) * bliss - 0.3 * exp(-max(0, q - POP) * 6) * (if q > POP then 1 else 0), 0, 0.12 * sin(w - 1) + 0.16 * settle_)
	a:bone("EarL", -0.3 * fear, 0, -0.12 * sin(w) - 0.3 * bliss)
	a:bone("EarR", -0.3 * fear, 0, -0.12 * sin(w) + 0.3 * bliss)
	for _, s in { "L", "R" } do
		local m = if s == "L" then -1 else 1
		-- Лапы держат палочку перед грудью и ходят за ней.
		a:bone("Arm" .. s, mix(1.25 + 0.16 * sin(w) + 0.25 * size, 0.4, inside), m * 0.35, m * (0.1 + 0.12 * cos(w) * m + 0.5 * inside))
		a:bone("Hand" .. s, 0.5 * (1 - inside), 0, 0)
		a:bone("Leg" .. s, 0, 0, 0.09 * m * dizzy + 0.05 * sin(w))
	end
	-- Хвост: держит равновесие, в облаке торчит наружу, при хранителе поджимается внутрь.
	local tuck = 0.35 * ease((z - 0.1) / 0.25) * (1 - calm)
	local wag = 0.3 * sin(q * 7 - 1) + 0.16 * fear * sin(q * 44)
	a:bone("Tail", -0.3 * dizzy + 0.35 * inside * (1 - tuck) - 1.0 * tuck, 0.25 * sin(w * 0.7) * (1 - inside), 0)
	a:bone("Tail2", 0.2 * sin(w * 0.6) * (1 - inside) - 0.9 * tuck, wag * inside * (1 - tuck), 0.35 * wag * inside * (1 - tuck))
	a:bone("Tail3", 0.3 * sin(w * 0.6 - 1) * (1 - inside) - 0.9 * tuck, wag * 1.3 * inside * (1 - tuck), 0.4 * wag * inside * (1 - tuck))
	lids(a, if wow > 0.3 or gape > 0.4 or fear > 0.4 then 0 else max(0.72 * bliss, blink(c.t, 1)))
end

-- КАКАО. Утка дремлет в кружке какао среди зефира. От топота какао ходит волной, кружку качает с бока на бок, и волна выстреливает утку вверх.
-- Она удивлённо машет крыльями, кувыркается и ныряет клювом вниз: над какао дрыгаются лапы. Выныривает с зефиром в клюве и глотает его.
-- От хранителя уходит под какао по самые глаза, на макушку берёт зефир и косится из-под него.
local ROCK, FIRE, DIVE, BACK = 0.0, 0.45, 0.98, 1.38
local cocoa = { id = "cocoa", cast = { "arrive_duck" }, tall = 4.0, aside = 36, broad = 28, pace = 1.45, room = { 34, 34 } }
local LEVEL = 3.5 -- где гладь в кружке
function cocoa.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.y = c.d, c.x, 0
	c.turn = c.side * 2.3
end
function cocoa.pose(c: any, _dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and Roadside.due(BACK + 0.15, -20) then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(c.d)
	if q > BACK + 0.12 and not c.scare and Roadside.feared(c.d, -16) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	-- Кружку качает всё сильнее; после выстрела она присаживается и успокаивается, от нырка вздрагивает.
	local storm = clamp((q - ROCK) / (FIRE - ROCK), 0, 1) * (if q < FIRE then 1 else exp(-(q - FIRE) * 4.5))
	local w = max(0, q) * 15.5
	local splash = if q > DIVE then exp(-(q - DIVE) * 6) * sin((q - DIVE) * 28) else 0
	local tilt = 0.27 * storm ^ 1.3 * sin(w) + 0.05 * splash
	local foot = Roadside.at(c.d, c.x) * A(0, c.turn, 0)
	-- Качается на краю донышка, а не вокруг середины.
	local rim = 2.3 * K * (if tilt > 0 then -1 else 1)
	local cup = foot * CF(rim, 0, 0) * A(0, 0, tilt) * CF(-rim, 0, 0)
	a:fly("Cup", cup * A(0, -c.side * 0.9, 0))
	-- Гладь остаётся поперёк отвеса и плещет с опозданием.
	local lap = -tilt * 0.55 + 0.17 * storm * sin(w - 1.1) + 0.03 * sin(c.t * 2)
	local pool = cup * CF(0, (LEVEL + 0.12 * sin(w * 2) * storm) * K, 0)
	local top = pool * A(0.05 * sin(c.t * 1.6), 0, lap)
	a:fly("Cocoa", top)
	-- Зефир: плавает кругами, подпрыгивает на волне. Третий забирает утка.
	local t = q - BACK
	for i = 1, 3 do
		local turn = c.t * 0.35 + i * 2.1
		local r = if i == 3 then 1.4 else 1.9
		local hop = 2.4 * hill(q, FIRE - 0.02, FIRE + 0.16, FIRE + 0.18, FIRE + 0.42) * (if i == 2 then 0.7 else 1)
		local at = top * CF(r * cos(turn) * K, (0.25 + 0.08 * sin(c.t * 3 + i) + hop) * K, r * sin(turn) * K) * A(0.1 * sin(c.t * 2 + i) + hop * 1.6, turn, 0.1 * cos(c.t * 2 + i))
		if i == 3 and t > -0.1 and not a.ate then
			at = a.rig:node("Head") * CF(0, -0.55 * K, -2.5 * K) * A(0.2, 0.3, 0)
		elseif i == 3 and a.ate then
			at = AWAY
		elseif i == 1 and z > 0 then
			-- Зефир на макушку.
			local cap = a.rig:node("Head") * CF(0, 2.15 * K, 0.1 * K) * A(0.08 * sin(q * 38), 0, 0.06 * sin(q * 47))
			local u = ease(z / 0.3)
			at = CF(at.Position:Lerp(cap.Position, u) + V3(0, 3 * K * u * (1 - u), 0)) * at.Rotation:Lerp(cap.Rotation, u)
		end
		a:fly("Mallow" .. i, at)
	end
	-- Брызги какао: за уткой вверх, потом от нырка в стороны.
	for i = 1, 4 do
		local go = if q > DIVE then q - DIVE else q - FIRE
		local s = (i - 2.5) * 0.9
		local high = if q > DIVE then 9 else 13 + 2 * (i % 2)
		local y = high * go - 21 * go * go
		local at = pool * CF((s * (0.6 + go * (if q > DIVE then 3.4 else 1.6))) * K, y * K, (0.6 * sin(i * 2) - go) * K) * A(0, 0, -s * go * 2)
		a:fly("Drop" .. i, if go > 0 and y > -1.2 then at else AWAY)
	end
	if q > FIRE and once(c, "fire") then
		Roadside.sound("splat", 1.2, 0.8, c.near)
		Roadside.sound("whoosh", 1.3, 0.6, c.near)
	end
	if q > DIVE and once(c, "dive") then
		Roadside.sound("splat", 0.8, 0.9, c.near)
	end
	if q > BACK and once(c, "back") then
		Roadside.sound("boing", 1.3, 0.6, c.near)
	end
	-- Утка. В полёте оборот носом вниз; лапами вверх сидит в какао; выныривает.
	local u = clamp((q - FIRE) / (DIVE - FIRE), 0, 1)
	local flying = if u > 0 and u < 1 then 1 else 0
	local under = hill(q, DIVE - 0.02, DIVE + 0.03, BACK - 0.05, BACK + 0.1)
	local rise = Roadside.spring(t * 1.2, 10)
	local float = LEVEL - 0.7 + 0.16 * sin(c.t * 2.4) + 0.5 * storm * sin(w * 2 - 0.8)
	local y = float
	local pitch = 0.06 * sin(c.t * 2.4 + 1)
	if u > 0 and u < 1 then
		y = float + 8 * 4 * u * (1 - u)
		pitch = -(pi - 0.35) * ease((u - 0.38) / 0.5) + 0.35 * hill(u, 0, 0.2, 0.3, 0.45)
	elseif u >= 1 and t < 0.12 then
		-- Клюв внизу, лапы сверху: корень зверя у лап, поэтому он поднят на свой рост.
		local go = ease(t / 0.12 + 1)
		y = mix(LEVEL + 2.4 + 0.35 * sin(q * 13), float, go)
		pitch = mix(-(pi - 0.35) + 0.16 * sin(q * 17), -2 * pi, go)
	elseif t >= 0.12 then
		y = float + 1.1 * (rise - 1)
		a.turned = true
	end
	local hide = ease(z / 0.22) * (1 - 0.72 * calm)
	y -= 1.45 * hide
	a.y = (cup.Position - foot.Position).Y + y * K
	a.pitch = pitch
	a.roll = if flying > 0 then 0 else (tilt * 0.6 + lap * 0.6) * (1 - under)
	a.yaw = c.turn
	-- Сидит у дальнего края кружки: клюв длинный.
	local back = Roadside.at(c.d, c.x):PointToObjectSpace(foot * V3(0, 0, 0.6 * K))
	a.d, a.x = c.d - back.Z, c.x + back.X
	local see = Roadside.look(a, c.s.d, c.s.x, 1.3)
	local asleep = 1 - ease((q - 0.06) / 0.14)
	local worry = hill(q, 0.1, 0.25, FIRE, FIRE + 0.1)
	local gulp = hill(t, 0.3, 0.38, 0.42, 0.55)
	if t > 0.42 and not a.ate then
		a.ate = true
		Roadside.sound("chomp", 0.8, 0.7, c.near)
	end
	local proud = ease((t - 0.6) / 0.15) * (1 - hide)
	local awake = (1 - asleep) * (1 - flying) * (1 - under)
	a:bone("Neck", -0.45 * asleep + 0.25 * worry + 0.6 * gulp + 0.25 * proud - 0.5 * flying * u, see * 0.35 * awake)
	a:bone("Head", -0.35 * asleep + 0.55 * gulp + 0.12 * proud * sin(q * 9) + 0.2 * calm, see * 0.6 * awake + 0.7 * worry * sin(w * 0.5) + 0.35 * hide * (1 - calm) * sin(q * 9), 0.25 * asleep)
	a:bone("Jaw", -0.5 * worry - 0.75 * flying - 0.35 * hill(t, -0.1, 0, 0.3, 0.36) - 0.8 * gulp - 0.35 * proud * abs(sin(q * 14)))
	local flap = flying * sin(q * 46) + 0.7 * proud * (0.5 + 0.5 * sin(q * 26))
	for _, s in { "L", "R" } do
		local m = if s == "L" then -1 else 1
		a:bone("Wing" .. s, 0.15 * flap, 0, m * (0.9 * flying + 0.55 * worry + 0.5 * proud + 0.6 * flap))
		-- Лапы над какао крутят педали.
		a:bone("Leg" .. s, (0.9 * under + 0.5 * flying) * sin(q * 27 + (if m > 0 then pi else 0)) + 0.3 * sin(c.t * 5 + (if m > 0 then pi else 0)) * awake, 0, m * 0.25 * under)
	end
	a:bone("Tail", -0.35 * proud - 0.2 * worry, 0.5 * sin(q * 22) * max(proud, 0.5 * under))
	lids(a, if flying > 0 or worry > 0.3 then 0 elseif asleep > 0.5 then 1 else max(0.9 * gulp, blink(c.t, 1)))
end

-- СМЕЛЬЧАК. Бурундук бежит в пончике, как в колесе, наравне с санями. Засмотрелся, помахал, сбился с ноги, и пончик понёс его самого:
-- два полных круга вместе с колесом. Пончик подпрыгнул, шлёпнулся и звенит, как монетка: качается с края на край, из-под него пылит сахарная пудра. Из дырки поднимается голова, глаза в кучу,
-- и бурундук утешается: кусает пончик. От хранителя прячется в дырку, пончик дрожит.
local WAVE, TRIP, HOP, LAID = 0.42, 0.8, 1.42, 2.24
local FALL = 2.02 -- упал плашмя первый раз
local RING = { { 0.21, 0.5 }, { 0.15, 0.27 }, { 0.1, 0.12 } } -- звон монетки: сколько длится качание и какой наклон
local REACH = 6.65 -- от оси пончика до земли
local donut = { id = "donut", cast = { "arrive_chip" }, tall = 2.9, aside = 34, broad = 40, late = 1.4, pace = 1.2, room = { 80, 80 } }
function donut.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.run, a.y, a.spin, a.with, a.out = c.d - 62, c.x, 0, 0, 0, 0, 46
end
function donut.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	local R = REACH * K
	if c.q < 0 and a.d - c.s.d < 2.0 * c.v then
		c.q = 0
	end
	local q = c.q
	local far = Roadside.chase(a.d)
	if q > LAID + 0.3 and not c.scare and Roadside.feared(a.d) then
		c.scare = q
	end
	local z = if c.scare then q - c.scare else -1
	local calm = if c.scare then ease((-far - 34) / 16) else 0
	-- Ход: разбежался ещё до встречи, после прыжка докатывается.
	local full = clamp(0.62 * c.v, 26, 58)
	if q > HOP then
		a.run *= exp(-dt * 2.6)
		if q > LAID then
			a.run = 0
		end
	else
		a.run = full * (if q < 0 then 0.35 else mix(0.35, 1, ease(q / 0.3)))
	end
	-- Катит наискось к дороге: так из саней видно, кто внутри. У дороги выравнивается.
	local h = 0.5 * (1 - ease((q - HOP + 0.2) / 0.3))
	a.d += a.run * dt * cos(h)
	a.out = max(0, a.out - a.run * dt * sin(h))
	a.x = c.x + c.side * a.out
	a.spin += a.run * dt / R
	-- Прыжок, потом монетка: ось описывает круг, наклон растёт, пока пончик не ляжет.
	local v = clamp((q - HOP) / 0.42, 0, 1)
	local air = 3.4 * K * 4 * v * (1 - v)
	local coin = clamp((q - HOP - 0.3) / (FALL - HOP - 0.3), 0, 1)
	local tip = pi / 2 * coin ^ 1.8 -- 0 стоит, pi/2 лежит
	local round = c.side * 0.9 * pi * ease((q - HOP) / (FALL - HOP))
	-- Качания после падения: край поднялся, стукнул, поднялся соседний.
	local edge, lift, hit = 0, 0, FALL
	for i, r in RING do
		if q > hit and once(c, "ring" .. i) then
			Roadside.sound("bong", 1.2 + 0.22 * i, 0.8 - 0.17 * i, c.near)
			Roadside.puff(Roadside.at(a.d, a.x) * CF(0, 0.6, 0) * A(0, i * 2.2, 0) * CF(0, 0, -4.6 * K), 9 - 2 * i)
		end
		local g = (q - hit) / r[1]
		if g > 0 and g < 1 then
			edge, lift = i * 2.2 + 0.9 * g, r[2] * 4 * g * (1 - g)
		end
		hit += r[1]
	end
	local tube = 1.75 * K
	local centre = (R - tube) * (cos(tip) + sin(lift)) + tube + air
	local base = Roadside.at(a.d, a.x)
	local wobble = 0.05 * sin(q * 8) * (if q < 0 then 0.4 else 1) * (1 - coin)
	local axle = base * CF(0, centre, 0) * A(0, edge, 0) * A(lift, 0, 0) * A(0, -edge, 0) * A(0, round + wobble + c.side * h, 0) * A(0, 0, -c.side * tip)
	local shiver = if c.scare then (1 - calm) * 0.05 * sin(q * 52) else 0
	a:fly("Donut", axle * CF(shiver * K, 0, 0) * A(-a.spin, 0, 0))
	-- Бурундук: на дне дырки, сбился и поехал по кругу вместе с колесом, в монетке вжался спиной, потом вылез.
	local lost = ease((q - TRIP) / 0.12)
	if q > TRIP and coin < 0.5 then
		a.with += a.run * dt / R * ease((q - TRIP) / 0.15) * 2.1
	end
	local circle = 4 * pi
	local ride = min(a.with, circle)
	local lay = ease((coin - 0.55) / 0.4)
	local up = Roadside.spring((q - LAID) * 1.7, 9)
	local duck = ease(z / 0.13) * (1 - 0.6 * calm)
	local inner = 3.15 * K
	local w = a.spin * 2.4
	local trot = (1 - lost) * abs(sin(w)) * 0.25 * K
	local wheel = axle * A(-ride, 0, 0) * CF(0, -inner + trot, 0.35 * K)
	-- Лежит в дырке на животе и поднимается на лапы.
	local flat = 1 - max(0, up) * (1 - duck)
	local hole = base * A(0, c.side * 2.35, 0) * CF(0, (0.2 + 2.15 * sin(1.35 * clamp(flat, 0, 1))) * K, 2.7 * K * flat) * A(-1.35 * flat, 0, 0)
	local spot = wheel:Lerp(hole, lay)
	local rel = base:ToObjectSpace(spot)
	a:fly("Body", spot * CF(0, 0.9 * K, 0))
	a.y, a.yaw = rel.Y, if lay > 0.5 then c.side * 2.35 else c.side * h
	local see = Roadside.look(a, c.s.d, c.s.x, 1.4)
	local wave = hill(q, WAVE - 0.1, WAVE, TRIP - 0.06, TRIP)
	local yell = hill(q, TRIP, TRIP + 0.08, LAID - 0.2, LAID)
	local dizzy = hill(q, LAID, LAID + 0.05, LAID + 0.4, LAID + 0.55)
	local bite = hill(q, LAID + 0.5, LAID + 0.6, 90, 91) * (1 - ease(z / 0.08))
	local run = 1 - lost
	a:bone("Spine", -0.28 * run + 0.25 * yell - 0.45 * bite * (0.6 + 0.4 * sin(q * 15)), 0, 0.2 * dizzy * sin(q * 12))
	a:bone("Neck", 0.12 * run, see * 0.35 * (1 - yell))
	a:bone("Head", 0.12 * run - 0.2 * yell + 0.1 * sin(w * 2) * run - 0.25 * bite, see * 0.65 * (1 - yell) * max(ease((q + 0.2) / 0.3), lay), 0.45 * dizzy * sin(q * 12 - 0.7) + 0.2 * yell * sin(q * 17))
	a:bone("Jaw", -0.25 * wave - 0.8 * yell - 0.55 * bite * max(0, sin(q * 15)))
	for i, s in { "L", "R" } do
		local m = if s == "L" then -1 else 1
		local step = sin(w + (if i == 1 then 0 else pi))
		local near = if (m < 0) == (c.side > 0) then 1 else 0 -- лапа со стороны саней машет
		local hi = wave * near
		a:bone("Arm" .. s, run * (0.8 * step * (1 - hi) + 0.3) + 2.3 * hi + 1.2 * yell + 1.35 * bite, 0, m * (0.15 + 0.35 * hi + (0.35 + 0.35 * sin(q * 24)) * hi + 1.1 * yell - 0.15 * bite))
		a:bone("Hand" .. s, 0.3 * run + 0.5 * bite, 0, m * 0.3 * hi * sin(q * 24))
		a:bone("Leg" .. s, -run * 1.0 * step + 0.5 * yell, 0, m * 0.7 * yell)
		a:bone("Foot" .. s, run * 0.45 * step)
		a:bone("Ear" .. s, -0.35 * run - 0.5 * ease(z / 0.1) * (1 - calm), 0, m * 0.3 * dizzy * sin(q * 14))
	end
	a:bone("Tail", -0.15 * run + 0.3 * yell - 0.3 * lay, 0.3 * sin(w * 0.5))
	a:bone("Tail2", 0.25 * sin(w - 1) * run - 0.4 * yell * sin(q * 15), 0.35 * sin(w * 0.5 - 0.8) + 0.4 * bite * sin(q * 15))
	lids(a, if yell > 0.3 or wave > 0.4 then 0 else max(0.55 * dizzy, max(0.6 * bite, blink(c.t, 1))))
	-- Крошки от укуса.
	local crumb = (q - LAID - 0.62) % 0.42
	a:fly("Bite", if bite > 0.5 then base * CF(c.side * -3.2 * K - c.side * crumb * 5 * K, (4.4 + 5 * crumb - 22 * crumb * crumb) * K, 2.4 * K) * A(crumb * 9, 0, crumb * 5) else AWAY)
	if q > TRIP and once(a, "trip") then
		Roadside.sound("peep", 1.4, 0.7, c.near)
	end
	if q > HOP and once(a, "hop") then
		Roadside.sound("boing", 0.8, 0.8, c.near)
	end
	if v >= 1 and once(a, "land") then
		Roadside.sound("land", 1.1, 0.6, c.near)
		Roadside.puff(base * CF(0, 1, 0), 12)
	end
	if q > LAID and once(a, "laid") then
		Roadside.sound("land", 0.8, 0.8, c.near)
		Roadside.puff(base * CF(0, 1, 0), 16)
	end
	if bite > 0.5 and once(a, "bite") then
		Roadside.sound("chomp", 1.2, 0.6, c.near)
	end
end

return { cotton, cocoa, donut } :: { any }
end
