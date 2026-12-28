--!strict
-- Обочина снежного мира: рыбаки, перископы, смельчак. d растёт по ходу саней, side: с какой стороны дороги идёт сценка.
-- yaw 0 смотрит вперёд по дороге, больше нуля влево. Всё считается от c.q (секунды с завязки) или от расстояния до саней и хранителя.
return function(Roadside: any): { any }

local V3 = Vector3.new
local pi, sin, cos, clamp, abs, max, min = math.pi, math.sin, math.cos, math.clamp, math.abs, math.max, math.min
local ease, spring, hill, exp = Roadside.ease, Roadside.spring, Roadside.hill, math.exp

local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end
-- Веки: 0 открыты, 1 закрыты.
local function lids(a: any, u: number)
	a:bone("LidL", -2 * u)
	a:bone("LidR", -2 * u)
end
local function blink(t: number, i: number): number
	local u = (t + i * 0.83) % 2.7
	return if u < 0.24 then sin(u / 0.24 * pi) else 0
end

-- РЫБАКИ. Три тупика гуськом несут улов навстречу саням. Первый увидел погоню и застыл, остальные врезаются в него и друг в друга,
-- рыба взлетает, и одна падает прямо в клюв последнему. От хранителя валятся плашмя и закрываются крыльями.
local GAP, TOUCH = 20.4, 15.6
local LEG = 1.2
local WALK = 9.5
local BUMP = { 0.72, 1.18 }
local TOSS = { { from = BUMP[1], long = 1.5, high = 25 }, { from = BUMP[1] + 0.05, long = 1.25, high = 18 }, { from = BUMP[2], long = 1.2, high = 20 } }

local fish = { id = "fish", cast = { "arrive_puffin", "arrive_puffin", "arrive_puffin" }, tall = 2.7, aside = 24, broad = 22, room = { 56, 60 } }
function fish.set(c: any)
	for i, a in c.cast do
		a.d, a.x, a.yaw = c.d + (i - 1) * GAP, c.x, pi - c.side * 0.1
		a.step = i * 1.7
		a:bone("Fish", 0)
	end
end
function fish.pose(c: any, dt: number)
	local first = c.cast[1]
	if c.q < 0 and first.d - c.s.d < 3.1 * c.v then
		c.q = 0
		Roadside.sound("peep", 0.8, 0.5, c.near)
	end
	local q = c.q
	for i, a in c.cast do
		local K = a.k
		-- Идут вперевалку: шаг считается по пройденному, поэтому ласта на снегу не скользит.
		local stopAt = if i == 1 then 0.2 else BUMP[i - 1]
		local speed = if q < 0 then WALK elseif q < stopAt then (if i == 1 then WALK * (1 - q / 0.2) else WALK + 2) else 0
		if i > 1 and q >= 0 then -- не ближе, чем клюв до хвоста
			speed = min(speed, max(0, (a.d - c.cast[i - 1].d - TOUCH)) / max(dt, 1e-3))
		end
		a.d -= speed * dt
		local A = 0.42
		a.step += speed * dt / (4 * LEG * K * sin(A))
		local f = a.step % 1
		local go = if speed > 0.5 then 1 else 0
		a.go = (a.go or 1) + (go - (a.go or 1)) * min(1, dt * 14)
		local swing = A * (if f < 0.5 then 1 - 4 * f else 4 * f - 3) * a.go
		local roll = 0.12 * sin(2 * pi * f) * a.go
		local pitch: number, lift: number, wing: number, spread: number, look: number, up: number, jaw: number, chest: number = 0, 0, 0.12, 0, 0, 0, 0, 0
		local legs = 0
		local see = Roadside.look(a, c.s.d, c.s.x, 1.5)
		if q >= 0 then
			-- Первый замечает сразу, остальные по цепочке.
			look = see * ease((q - (i - 1) * 0.22) / 0.2)
			if i == 1 then
				up = 0.22 * ease(q / 0.2) * (1 - ease((q - BUMP[1]) / 0.2))
				wing += 0.5 * ease(q / 0.25)
			end
		end
		-- Толчок сзади: клюёт вперёд и подскакивает, задний отскакивает.
		for k, at in BUMP do
			local u = (q - at) / 0.5
			if u > 0 and u < 1 then
				if i == k then
					pitch -= 0.42 * sin(pi * u) * (1 - u * 0.5)
					lift += 1.4 * K * sin(pi * u)
				elseif i == k + 1 then
					pitch += 0.32 * sin(pi * min(1, u * 1.2))
					a.d += 2.1 * (1 - u) * dt * 4
				end
				wing += 0.7 * sin(pi * u)
			end
		end
		-- Суматоха: хлопают и подпрыгивают, каждый в свой такт, лицом к саням.
		local fuss = ease((q - BUMP[1] - 0.15 * i) / 0.25) * (1 - ease((q - 2.6) / 0.4))
		if fuss > 0 then
			local w = q * (17.5 + i) + i * 2
			wing += fuss * (0.72 + 0.46 * sin(w))
			lift += fuss * 1.1 * K * abs(sin(w / 2))
			legs = fuss * 0.3 * sin(w)
			a.yaw = mix(pi - c.side * 0.1, pi - c.side * 0.75, fuss)
			chest = -0.12 * fuss
		end
		-- Рыба. Своя у каждого, рыба первого падает в клюв последнему.
		local toss = TOSS[i] :: any
		local z = (q - toss.from) / toss.long
		if z > 0 then
			jaw = -0.5 * ease(z * 4) * (1 - ease((z - 0.75) / 0.3))
			if not a.threw then
				a.threw = a.rig:node("Fish")
				Roadside.puff(a.threw, 5)
				Roadside.sound(if i == 1 then "boing" else "peep", 1.1 + i * 0.12, 0.5, c.near)
			end
			local last = c.cast[3]
			local down = if i == 1 then nil else Roadside.at(a.d + (i - 2.4) * 8, a.x - c.side * (2 + i * 2))
			if i == 1 and z >= 1 then
				a:fly("Fish", last.mouth or a.threw)
			else
				local u = min(1, z)
				local from, to = a.threw.Position, if down then down.Position + V3(0, 2.1, 0) else (last.mouth or a.threw).Position
				local at = from:Lerp(to, u) + V3(0, toss.high * 4 * u * (1 - u), 0)
				local base = Roadside.at(a.d, a.x).Rotation
				local spin = if down then CFrame.Angles(0, u * 5, 0) * CFrame.Angles(0, 0, mix(0, 1.5 * pi + 0.3 * (i - 2), u)) else CFrame.Angles(0, mix(a.yaw, last.yaw, u), 0) * CFrame.Angles(0, 0, u * 4 * pi)
				a:fly("Fish", CFrame.new(at) * base * spin)
				if down and u >= 1 and not a.stuck then
					a.stuck = true
					Roadside.puff(CFrame.new(to), 6)
				end
			end
		end
		if i == 3 then
			-- Ловит: задирает голову с раскрытым клювом, захлопывает и гордо расправляет крылья.
			local come = TOSS[1].from + TOSS[1].long
			local ready = ease((q - come + 0.75) / 0.3) * (1 - ease((q - come - 0.05) / 0.2))
			up += 0.55 * ready
			look *= 1 - ready
			jaw = min(jaw, -0.62 * ease((q - come + 0.7) / 0.25) * (1 - ease((q - come) / 0.12)))
			local proud = ease((q - come - 0.1) / 0.25)
			wing, lift = mix(wing, 1.25, proud), mix(lift, 0, proud)
			chest += 0.2 * proud
			if q > come and not a.got then
				a.got = true
				Roadside.sound("chomp", 1.3, 0.6, c.near)
			end
		elseif q > 2.3 then
			look = mix(look, clamp(Roadside.look(a, c.cast[3].d, c.cast[3].x - c.side * 4, 1.3), -1.3, 1.3), ease((q - 2.3) / 0.3)) -- двое смотрят на везунчика
		end
		-- Хранитель: плашмя в снег, крылья на голову. Пробежал: приподнимают голову вслед.
		local far = Roadside.chase(a.d)
		if q > 2.45 + i * 0.07 and not a.fell and (far < 42 - i * 3 or c.hunted and a.d - c.s.d < 0.62 * c.v) then
			a.fell, a.stood = q, V3(a.d, a.x, 0)
			Roadside.sound("snow_hit", 1 + i * 0.1, 0.4, c.near)
		end
		if a.fell then
			local u = clamp((q - a.fell) / 0.32, 0, 1)
			local f2 = u * u
			a.d, a.x = a.stood.X + 2.6 * (i - 1) * u, a.stood.Y + (if i == 2 then c.side * 5 * u else 0) -- лёжа длиннее: расходятся, чтобы не лечь друг на друга
			pitch, lift, roll = mix(pitch, -1.45, f2), mix(lift :: number, 0, u) + 2 * sin(pi * u), 0
			legs = mix(legs, 0.25, u)
			wing, spread, chest = mix(wing, 1.5, f2), 1.1 * f2, 0
			up, look = mix(up, 0.95, f2) + 0.25 * ease((-far - 16) / 14), look * 0.3 * (1 - u)
			jaw *= 1 - u
			if u >= 1 and not a.flat then
				a.flat = true
				Roadside.puff(Roadside.at(a.d - 5, a.x), 9)
			end
		end
		a.pitch, a.roll, a.lift = pitch, roll, max(0, lift :: number)
		a:bone("LegL", swing + legs)
		a:bone("LegR", -swing - legs)
		local flat = if a.fell then -0.4 else 0
		a:bone("FootL", -swing - legs + flat, 0, -roll)
		a:bone("FootR", swing + legs + flat, 0, -roll)
		a:bone("WingL", spread, 0, -wing)
		a:bone("WingR", spread, 0, wing)
		a:bone("Chest", chest, look * 0.25)
		a:bone("Head", up - chest, look * 0.75, -roll * 0.8)
		a:bone("Jaw", jaw)
		a:bone("Tuft", 0.25 * sin(c.t * 9 + i) * (if q >= 0 then 1 else 0.3) + (if q >= 0 and q < BUMP[1] and i == 1 then -0.35 else 0))
		a:bone("Tail", 0.2 * sin(c.t * 11 + i))
		lids(a, if a.fell then ease((q - a.fell) / 0.2) * (1 - ease((-far - 16) / 14)) elseif q < 0 then blink(c.t, i) else 0)
		if i == 3 then -- где окажется рыба: поперёк клюва
			local head = a.rig:node("Head")
			local node = a.rig.nodes[a.rig.index.Fish]
			a.mouth = head * node.offset
		end
	end
end

-- ПЕРИСКОПЫ. Горностаи в бурых летних шубах высовываются из нор один за другим вслед за санями и машут, шарфы вьются.
-- От хранителя ближний ныряет первым и застревает по пояс: дёргается, и сугроб подскакивает вместе с ним, как круг на пузе.
-- Остальные ныряют по очереди, второй высовывает одни глаза и смотрит на него.
local ROW = 36
local DEEP = 9.4 -- ниже края норы вместе с ушами
local scope = { id = "scope", cast = { "arrive_ermine", "arrive_ermine", "arrive_ermine", "arrive_ermine" }, tall = 4.2, aside = 20.5, broad = 26, room = { 74, 66 } }
function scope.set(c: any)
	for i, a in c.cast do
		a.d, a.x, a.yaw, a.y = c.d + (i - 2.5) * ROW, c.x + c.side * (if i % 2 == 0 then 5 else 0), c.side * 2.15, 0
		a.height = -DEEP
	end
end
function scope.pose(c: any, dt: number)
	c.q = max(c.q, 0)
	for i, a in c.cast do
		local far = a.d - c.s.d
		local eta = far / c.v
		local guard = Roadside.chase(a.d)
		-- Сначала над краем только уши и глаза, потом выскакивает столбиком.
		if not a.peek and eta < 3.6 then
			a.peek = 0
		end
		if a.peek then
			a.peek += dt
		end
		if not a.pop and eta < 2.9 - i * 0.06 then
			a.pop = 0
			Roadside.puff(Roadside.at(a.d, a.x) * CFrame.new(0, 2, 0), 7)
			Roadside.sound("peep", 0.95 + i * 0.12, 0.45, far)
		end
		if a.pop then
			a.pop += dt
		end
		local stuck = i == 1 -- ближний к саням: на нём вся шутка
		if a.pop and not a.duck and (guard < 42 or stuck and c.hunted and eta < 1.34 or not stuck and c.fled and c.t - c.fled > 0.1 + 0.13 * i) then
			a.duck = 0
			if stuck then
				c.fled = c.t
			end
			Roadside.sound(if stuck then "boing" else "snow_out", 1.2 + i * 0.05, 0.4, far)
		end
		if a.duck then
			a.duck += dt
		end
		local y = mix(-DEEP, -6.9, ease((a.peek or 0) / 0.3))
		if a.pop then
			y = mix(-6.9, 0, spring(a.pop / 0.55, 5))
		end
		local see = Roadside.look(a, c.s.d, c.s.x, 2.4)
		local wave = if a.pop then ease((a.pop - 0.3) / 0.2) * (1 - ease((-far - 20) / 25)) else 0
		local w = c.t * 9.5 + i * 1.3
		local right = if c.side > 0 then "L" else "R" -- ближняя к камере
		local left = if right == "R" then "L" else "R"
		local sway: number, shut: number, arms: number, tail: number, jaw: number = 0.05 * sin(c.t * 2.2 + i), blink(c.t, i), 0, 0, -0.22 * wave
		local twist, nod = see, 0
		local push, ringUp = 0, 0
		if a.duck then
			local u = a.duck
			if stuck then
				-- Плечи не проходят: дёргается, упирается лапами, глаза зажмурены. Хранитель пробежал, и он проваливается.
				if not a.slip and u > 0.95 and (guard < -4 or eta < 0.05) then
					a.slip = 0
					Roadside.puff(Roadside.at(a.d, a.x) * CFrame.new(0, 2, 0), 10)
					Roadside.sound("snow_hit", 1.3, 0.4, far)
				end
				if a.slip then
					a.slip += dt
				end
				local fit = ease(u / 0.16)
				local yank = max(0, sin(u * 13 - 0.9))
				y = mix(0, -3.3, fit) + 1.25 * yank * fit
				ringUp = 1.5 * max(0, yank - 0.45) * fit
				sway = 0.24 * sin(u * 15) * fit
				nod, twist = -0.25 * fit, mix(see, 0.55 * sin(u * 12), fit)
				shut, push, wave, jaw = fit, fit, 0, -0.45 * fit
				if a.slip then
					y = mix(y, -DEEP, ease(a.slip / 0.16))
				end
			else
				y = mix(0, -DEEP, (clamp(u / 0.24, 0, 1)) ^ 2)
				twist, nod, wave, jaw = mix(see, 0, ease(u / 0.12)), -0.2, 0, 0
				if i == 2 and guard > 24 then -- любопытный: одни глаза над краем, и на соседа
					local spy = ease((u - 0.62) / 0.12)
					y = mix(y, -5.7 + 0.12 * sin(u * 9), spy)
					twist = mix(twist, -a.yaw, spy)
				end
				if u > 0.2 and not a.gone then
					a.gone = true
					Roadside.puff(Roadside.at(a.d, a.x) * CFrame.new(0, 2, 0), 6)
				end
			end
		end
		a.height = y
		local down = clamp(-y / 6.4, 0, 1)
		tail = 1.15 * down -- хвост складывается вдоль спины, иначе не пройдёт в нору
		a.free.Body = nil
		a.turnNow = (a.turnNow or 0) + clamp(twist * 0.45 - (a.turnNow or 0), -7 * dt, 7 * dt)
		a:move("Mound", V3(0, ringUp, 0), 0, 0, 0.05 * ringUp * sin(c.t * 26))
		a:move("Body", V3(0, y, 0), 0, a.turnNow, 0)
		a:bone("Spine", 0.04, twist * 0.12, sway)
		a:bone("Neck", 0, twist * 0.18, -sway * 0.4)
		a:bone("Head", nod + 0.06 * sin(c.t * 3 + i), twist * 0.25, 0.14 * sin(w * 0.5) * wave - sway * 0.6)
		a:bone("Jaw", jaw)
		local s = if right == "R" then 1 else -1
		-- Машет поднятой лапой, вторая прижата к груди. Застрявший упирается обеими.
		a:bone("Arm" .. right, 0.7 * wave - 0.5 * push, 0, s * (2.05 * wave + 0.34 * sin(w) * wave + 0.9 * push + 0.25 * push * sin((a.duck or 0) * 17)))
		a:bone("Hand" .. right, 0.6 * wave, 0, s * (0.35 * sin(w - 0.7) * wave - 0.7 * push))
		a:bone("Arm" .. left, 0.25 * wave - 0.5 * push, 0, -s * (0.9 * push + 0.25 * push * sin((a.duck or 0) * 17 + 2)))
		a:bone("Hand" .. left, 0, 0, s * 0.7 * push)
		a:bone("Tail", tail + 0.1 * sin(c.t * 3.4 + i))
		a:bone("Tail2", 0.5 * down + 0.16 * sin(c.t * 3.4 + i - 0.8), 0, 0.2 * sin(c.t * 2.3 + i))
		a:bone("Tail3", 0.3 * down + 0.22 * sin(c.t * 3.4 + i - 1.6))
		a:bone("EarL", -0.5 * (if a.duck then 1 else 0), 0, 0.12 * sin(c.t * 5 + i))
		a:bone("EarR", -0.5 * (if a.duck then 1 else 0), 0, -0.12 * sin(c.t * 5 + i))
		a:bone("Scarf", 0.35 + 0.3 * sin(c.t * 8 + i), 0, 0.25 * sin(c.t * 6 + i))
		lids(a, shut)
	end
end

-- СМЕЛЬЧАК. Овцебычок дремлет под снежной шапкой. Сани рядом: просыпается и скачет наперегонки, язык набок,
-- пока не влетит в сугроб по самый хвост. От топота хранителя вываливается, садится на зад лицом к саням, снежная шапка
-- съезжает ему на глаза, и он дрыгает всеми четырьмя ногами вразнобой.
local PILE = 34 -- где сугроб
local START = -56
local BEAT = 0.4 -- один скок
local SIT = 0.75 -- на сколько поднять корень, чтобы зад сел на снег
local racer = { id = "racer", cast = { "arrive_calf" }, tall = 2.7, aside = 27, broad = 22, room = { 76, 54 } }
function racer.set(c: any)
	local a = c.cast[1]
	a.d, a.x, a.yaw, a.run = c.d + START, c.x, c.side * 2.0, 0
end
function racer.pose(c: any, dt: number)
	local a = c.cast[1]
	local K = a.k
	if c.q < 0 and a.d - c.s.d < 3.3 * c.v then
		c.q = 0
		Roadside.sound("sneeze", 0.7, 0.5, c.near)
	end
	local q = c.q
	local pile = Roadside.at(c.d + PILE, c.x)
	local nose = c.d + PILE - 4.4 * K -- тут он уже по пояс в сугробе
	local see = Roadside.look(a, c.s.d, c.s.x, 1.1)
	local wake = ease(q / 0.22)
	local pitch: number, roll: number, lift: number, head: number, turn: number, jaw: number, shut: number = 0, 0, 0, -0.35 * (1 - wake), see * 0.6 * wake, 0, 1 - wake
	local sat = 0
	local front: number, back: number, frontLow: number, backLow: number, ears: number, wag: number = 0, 0, 0, 0, 0, 0
	if q < 0 then
		-- Дремлет: бока ходят, голова клонится, изредка жуёт.
		head = -0.45 + 0.07 * sin(c.t * 1.9)
		jaw = -0.14 * max(0, sin(c.t * 5.5)) * (if sin(c.t * 0.9) > 0 then 1 else 0)
		wag = 0.15 * sin(c.t * 2)
	elseif not a.crash then
		-- Разворот в прыжке и скачки на прямых ногах.
		a.yaw = mix(c.side * 2.0, 0.06 * c.side, ease((q - 0.12) / 0.4))
		local full = clamp(0.66 * c.v, 26, 60)
		a.run = full * ease((q - 0.35) / 0.35)
		a.d += a.run * dt
		if q > 0.12 then
			local u = (q - 0.12) / BEAT
			local f = u % 1
			local hop = sin(pi * clamp((f - 0.12) / 0.88, 0, 1))
			lift = 2.3 * K * hop
			pitch = 0.17 * cos(pi * f) * min(1, u)
			-- В воздухе передние вперёд, задние назад, к снегу сходятся.
			front, back = mix(-0.32, 0.72, hop), mix(0.32, -0.72, hop)
			frontLow, backLow = -0.35 * hop, 0.35 * hop
			ears = 0.6 * cos(2 * pi * f)
			wag = 0.7 * sin(2 * pi * f)
			local beat = math.floor(u)
			if beat ~= a.beat then
				a.beat = beat
				Roadside.puff(Roadside.at(a.d, a.x), 6)
				Roadside.sound("step", 1.5, 0.45, c.near)
			end
		end
		head, jaw = 0.1 * sin(q * 9), -0.42 * ease((q - 0.5) / 0.3)
		-- Перед самым сугробом замечает его.
		local left = nose - a.d
		if left < 24 then
			local u = ease((24 - left) / 18)
			turn, head = turn * (1 - u), mix(head, 0.35, u)
			jaw *= 1 + 0.4 * u
		end
		if a.d >= nose then
			a.d, a.crash = nose, q
			Roadside.puff(pile * CFrame.new(0, 11, -3), 24)
			Roadside.puff(pile * CFrame.new(-6, 6, 10), 14)
			Roadside.puff(pile * CFrame.new(6, 6, 10), 14)
			Roadside.sound("snow_hit", 0.7, 0.9, c.near)
		end
	else
		-- Торчит наружу зад: задние ноги молотят воздух, хвост вертится.
		local u = q - a.crash
		local far = Roadside.chase(a.d)
		if not a.out and u > 0.45 and Roadside.feared(a.d, 40) then
			a.out = q
			Roadside.puff(pile * CFrame.new(0, 8, 8), 20)
			Roadside.sound("snow_shake", 1, 0.8, c.near)
		end
		local kick = ease(u / 0.2)
		pitch = -0.36 * kick
		roll = 0.09 * sin(u * 11) * kick
		back, backLow = -0.35 + 0.42 * sin(u * 14), 0.5 + 0.3 * sin(u * 14 + 1.4)
		front, frontLow = 0.6, 0
		wag = 0.8 * sin(u * 11)
		head, turn, shut = -0.9 * kick, 0, 1
		if a.out then
			-- Вывалился: крутанулся в воздухе и сел на зад лицом к саням, как малыш в сугробе, все четыре копыта вперёд.
			local w = clamp((q - a.out) / 0.55, 0, 1)
			local e = ease(w)
			a.d = nose - 17 * e
			lift = 3 * K * sin(pi * w) + SIT * K * e
			a.yaw = mix(0.06 * c.side, c.side * 2.45, e)
			pitch, roll = mix(pitch, 1.02, e), roll * (1 - e)
			local kickUp = ease((w - 0.4) / 0.6)
			sat = kickUp
			wag = 0
			head, turn, jaw, shut = -1.05 * kickUp, see * 0.7 * kickUp, -0.45 * kickUp, 0
			if a.flat then -- шапка шлёпнулась на лоб: зажмурился, мотнул головой, выглянул
				local n = q - a.flat - 0.3
				shut = hill(n, -0.06, 0.02, 0.2, 0.32)
				head -= 0.3 * exp(-max(0, n) * 8) * (if n > 0 then 1 else 0)
				turn += 0.32 * sin(n * 17) * hill(n, 0.1, 0.2, 0.42, 0.6)
			end
			if w >= 0.62 and not a.flat then
				a.flat = q -- шапка уже летит следом
			end
			if w >= 1 and not a.sat then
				a.sat = true
				Roadside.puff(Roadside.at(a.d, a.x), 12)
				Roadside.sound("snow_kick", 0.8, 0.7, c.near)
			end
		end
	end
	a.pitch, a.roll, a.lift = pitch, roll, lift
	a:bone("Chest", 0.02 * sin(c.t * 1.9))
	-- Сидя каждая нога дрыгается в своём ритме.
	local function kick(name: string, base: number, low: number, rate: number, by: number)
		local w = q * rate + by
		a:bone(name, mix(if string.sub(name, 4, 4) == "F" then front else (back :: number), base + 0.42 * sin(w), sat), 0, sat * (if string.sub(name, 5, 5) == "L" then -0.3 else 0.3))
		a:bone(name .. "2", mix(if string.sub(name, 4, 4) == "F" then frontLow else (backLow :: number), low + 0.35 * sin(w - 1.1), sat))
	end
	a:bone("Neck", head * 0.4, turn * 0.4)
	a:bone("Head", head * 0.6, turn * 0.6, if q > 0.5 and not a.crash then 0.12 * sin(q * 6) else 0)
	a:bone("Jaw", jaw)
	if sat > 0 then
		kick("LegFL", 0.5, -0.5, 13, 0)
		kick("LegFR", 0.5, -0.5, 10.5, 2)
		kick("LegBL", 0.75, -0.1, 11.5, 4)
		kick("LegBR", 0.75, -0.1, 9, 1)
	else
		a:bone("LegFL", front)
		a:bone("LegFR", front * 0.94)
		a:bone("LegFL2", frontLow)
		a:bone("LegFR2", frontLow)
		a:bone("LegBL", back)
		a:bone("LegBR", if a.crash and not a.out then -0.35 - 0.42 * sin((q - a.crash) * 14) else (back :: number) * 0.94)
		a:bone("LegBL2", backLow)
		a:bone("LegBR2", backLow)
	end
	local fur = if a.run > 0 then 0.16 * sin(q * 2 * pi / BEAT - 0.9) else 0.02 * sin(c.t * 1.9)
	a:bone("SkirtL", 0, 0, -abs(fur) - fur * 0.4)
	a:bone("SkirtR", 0, 0, abs(fur) + fur * 0.4)
	a:bone("SkirtBL", 0, 0, -abs(fur) + fur * 0.4)
	a:bone("SkirtBR", 0, 0, abs(fur) - fur * 0.4)
	a:bone("EarL", 0, 0, -ears + 0.1 * sin(c.t * 4))
	a:bone("EarR", 0, 0, ears - 0.1 * sin(c.t * 4))
	a:bone("Tail", 0.2, wag)
	lids(a, shut)
	-- Сугроб стоит сам по себе, от удара и топота вздрагивает.
	local hit = if a.out then q - a.out elseif a.crash then q - a.crash else 9
	local rock = math.exp(-hit * 6) * sin(hit * 26)
	a:fly("Drift", pile * CFrame.Angles(0.1 * rock, c.side * 0.5, 0.06 * rock))
	-- Снежная шапка: слетает на старте, ложится за спиной, потом падает на живот.
	if q >= 0 and not a.cap then
		a.cap = a.rig:node("Snow")
	end
	if a.cap then
		local u = q / 0.75
		local rest: CFrame = Roadside.at(c.d + START - 7, c.x + c.side * 12) * CFrame.new(0, 0.35, 0)
		if a.flat then
			-- Падает на макушку и съезжает на глаза.
			local w = min(1, (q - a.flat) / 0.3)
			local slide = Roadside.spring((q - a.flat - 0.3) / 0.3, 6) * (if q - a.flat > 0.3 then 1 else 0)
			local crown = a.rig:node("Head") * CFrame.new(0, (1.0 - 0.18 * slide) * K, (-0.55 - 0.25 * slide) * K)
			a:fly("Snow", CFrame.new(crown.Position + V3(0, 20 * (1 - w * w), 0)) * crown.Rotation * CFrame.Angles(-0.16 * slide, 1.45, 0.1 * sin(q * 9) * (1 - w)))
		elseif u < 1 then
			local at = a.cap.Position:Lerp(rest.Position, u) + V3(0, 14 * 4 * u * (1 - u), 0)
			a:fly("Snow", CFrame.new(at) * rest.Rotation * CFrame.Angles(-1.2 * sin(pi * u), 1.2 * u, 0.5 * sin(pi * u)))
		else
			a:fly("Snow", rest * CFrame.Angles(0, 1.2, 0))
		end
	end
end

return { fish, scope, racer } :: { any }
end
