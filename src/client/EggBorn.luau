--!strict
-- Чем кончается дорога горячего яйца: оно пинается у друга в руках, лопается, и зверёк садится по-своему.
-- Четыре посадки по телу зверька: мелкий съезжает с головы на лицо, тяжёлый роняет на спину, летун берёт за руку, скользкий выскакивает из рук к каюру.
-- Здесь только числа и пути. Ставит друга, зверька и руки EggRide. Места в осях сиденья друга: X вправо, Y вверх, -Z вперёд, спиной к упряжке. s: с какой стороны от него камера.
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)

local Born = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, abs = math.sin, math.cos, math.pi, math.clamp, math.max, math.abs
local ease, gate, kick, flat = Kit.ease, Kit.gate, Kit.kick, Film.flat
local G = 40 -- тяжесть для яйца и зверька: яйцо с человека ростом, на глаз падает именно так
Born.G = G
type Key = { any }

-- Плавный путь через точки: { секунда, место }.
function Born.track(keys: { Key }, t: number): Vector3
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local span = b[1] - a[1]
	local u = (t - a[1]) / span
	local function slope(j: number): Vector3
		if j <= 1 or j >= n then
			return Vector3.zero
		end
		return (keys[j + 1][2] - keys[j - 1][2]) / (keys[j + 1][1] - keys[j - 1][1])
	end
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1) + slope(i) * span * (u3 - 2 * u2 + u) + b[2] * (3 * u2 - 2 * u3) + slope(i + 1) * span * (u3 - u2)
end
-- То же для позы и для места тела: наборы чисел. Скорость на ключах не рвётся и не падает до нуля.
function Born.steps(keys: { Key }, t: number): { number }
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t > keys[i + 1][1] do
		i += 1
	end
	local a, b, before, after = keys[i], keys[i + 1], keys[math.max(1, i - 1)], keys[math.min(n, i + 2)]
	local span = b[1] - a[1]
	local u, out = (t - a[1]) / span, {}
	local u2, u3 = u * u, u * u * u
	for j, x in a[2] do
		local y = b[2][j]
		local va = if i == 1 then 0 else (y - before[2][j]) / (b[1] - before[1]) * span
		local vb = if i + 1 == n then 0 else (after[2][j] - x) / (after[1] - a[1]) * span
		out[j] = x * (2 * u3 - 3 * u2 + 1) + va * (u3 - 2 * u2 + u) + y * (3 * u2 - 2 * u3) + vb * (u3 - u2)
	end
	return out
end
-- Прыжок под тяжестью из a в b за span секунд.
function Born.lob(a: Vector3, b: Vector3, t: number, span: number): Vector3
	t = clamp(t, 0, span)
	return a:Lerp(b, t / span) + V3(0, 0.5 * G * t * (span - t), 0)
end

-- Как зверёк мира вылетает из скорлупы: поворот и сдвиг с пути по доле полёта u, чем брызжет мир. У сдвига по краям ноль.
Born.WORLD = {
	{ turn = function(u: number) return A(2 * pi * u, 0, 0) end, off = function(u: number) return V3(0, 0.5 * sin(pi * u), 0) end, tex = "flake", a = "DFF6FF", b = "6FD3FF", down = 20 }, -- козерог: сальто назад
	{ turn = function(u: number) return A(0, 2 * pi * u, 0.5 * sin(u * 26) * sin(pi * u)) end, off = function(u: number) return V3(0.35 * sin(2 * pi * u), 0, 0) end, tex = "leaf", a = "9BE36B", b = "FFC83D", down = 9 }, -- отряхивается на лету
	{ turn = function(u: number) return A(0, 7 * pi * (1 - (1 - u) ^ 2) + pi * u, 0.35 * sin(pi * u)) end, off = function(u: number) return V3(0, 0.7 * sin(pi * u), 0) end, tex = "shard", a = "E7B6FF", b = "8C6BFF", down = 26 }, -- наутилус: волчок
	{ turn = function(u: number) return A(-0.7 * sin(pi * u), 2 * pi * u, 0) end, off = function(u: number) return V3(0.7 * sin(2 * pi * u), 0.6 * sin(pi * u) + 0.12 * sin(u * 40) * sin(pi * u), 0) end, tex = "streak", a = "FFE6A3", b = "F0A93C", down = 14 }, -- секретарь: хлопает крыльями и кружит
	{ turn = function(u: number) return A(1.1 * cos(pi * u) * sin(pi * u), 0, 0.5 * sin(3 * pi * u) * sin(pi * u)) end, off = function(u: number) return V3(-0.5 * sin(2 * pi * u), 0.4 * sin(pi * u), 0) end, tex = "sprinkle", a = "FF8AD8", b = "7CF0FF", down = 22 }, -- гиппокамп: ныряет, как в волну
	{ turn = function(u: number) return A(-4 * pi * u, 0, 0) end, off = function(u: number) return V3(0, -0.2 * sin(pi * u), 0) end, tex = "ember", a = "FFD84A", b = "FF5A1F", down = -8 }, -- бабирусса: ядром, кувырком вперёд
	{ turn = function(u: number) return A(0, 0, 4 * pi * u) end, off = function(u: number) return V3(0, 0.3 * abs(sin(3 * pi * u)) * (1 - u), 0) end, tex = "bubble", a = "C9FF6B", b = "6BFFD0", down = -6 }, -- броненосец: клубком
	{ turn = function(u: number) return A(0.6 * sin(2 * pi * u), pi * sin(pi * u / 2) * 2, 0.8 * sin(pi * u)) end, off = function(u: number) return V3(0.3 * sin(pi * u), 0.9 * sin(pi * u) ^ 2, 0) end, tex = "star", a = "B79BFF", b = "FFFFFF", down = 0 }, -- плывёт в невесомости
} :: { { turn: (number) -> CFrame, off: (number) -> Vector3, tex: string, a: string, b: string, down: number } }

---------------------------------------------------------------------------
-- Последние две секунды: яйцо пинается всё сильнее
---------------------------------------------------------------------------
-- Толчки изнутри: когда, куда бросает (вбок, вверх, от себя), насколько крутит.
local JOLT: { { number } } = { { 0.34, 0.1, 0.14, 0, 0.16 }, { 0.6, -0.12, 0.1, 0.05, 0.12 }, { 0.86, 0.12, 0.34, 0.1, 0.3 }, { 1.08, -0.66, 0.42, 0.1, 0.5 }, { 1.29, 0.7, 0.5, 0.12, 0.6 }, { 1.47, 0, 0.16, 0.05, 0.12 } }
Born.CRACK = {} :: { number } -- трескается ровно в эти миги
for i, j in JOLT do
	Born.CRACK[i] = j[1]
end
Born.POP = 1.9
local EAR, HOT = 0.86, 1.47 -- пнуло в самое ухо; обожгло ладонь
Born.HOT = HOT
-- Толчок резкий, возврат мягкий и с отскоком.
local function hop(t: number): number
	if t <= 0 or t >= 0.42 then
		return 0
	elseif t < 0.24 then
		local u = (t / 0.24) ^ 0.62
		return 4 * u * (1 - u)
	end
	local u = (t - 0.24) / 0.18
	return -0.16 * 4 * u * (1 - u)
end
-- Летит из ладони в ладонь: -1 в левой, 1 в правой, 0 в обеих.
function Born.toss(t: number, s: number): number
	return s * (gate(t, 1.27, 1.46, 0.08, 0.1) - gate(t, 1.06, 1.24, 0.07, 0.08))
end
local function shiver(t: number): number
	return ease((t - 1.5) / 0.35)
end
-- Где яйцо, как повёрнуто и насколько сплюснуто.
function Born.egg(t: number, s: number, lap: Vector3): (Vector3, CFrame, number)
	local ear = gate(t, 0.42, EAR + 0.02, 0.24, 0.12)
	local p = lap + V3(0, 0.02, 0) + V3(0, 0.42, -0.12) * ear
	-- К концу поднимает его перед собой. Дальше нельзя: там древко флага.
	p += (V3(0, 0.92, -1.72) - lap) * ease((t - 1.5) / 0.26)
	local x, y, z, roll, press = 0, 0, 0, 0, 0
	for _, j in JOLT do
		local h = hop(t - j[1])
		x += j[2] * s * h
		y += j[3] * h
		z -= j[4] * h
		roll += j[5] * h * (if j[2] * s >= 0 then -1 else 1)
		press -= 0.12 * h
	end
	local w = shiver(t)
	local buzz = 0.03 + 0.05 * ease(t / 1.5) + 0.05 * w
	x += buzz * 0.5 * sin(t * 47)
	y += w * (0.05 * sin(t * 39) + 0.03)
	roll += buzz * sin(t * 33) + 0.12 * sin(t * 6.1) * ease(t / 0.5) * (1 - ear)
	-- Перед самым хлопком вздувается.
	press += 0.12 * ease((t - 1.74) / 0.16)
	return p + V3(x, y, z), A(0.18 * sin(t * 5.3) * ease(t / 0.5) + 0.25 * y, 0, roll), press
end

local HOLD = flat({ hip = { 1.6, 1.5 }, knee = { 1.5, 1.35 }, arm = { 1.0, 1.0 }, folds = { 1.4, 1.4 }, wide = { 0.16, 0.16 }, lean = 0.2, neck = -0.1 })
local LISTEN = flat({ hip = { 1.72, 1.62 }, knee = { 1.6, 1.5 }, arm = { 1.05, 1.05 }, folds = { 1.55, 1.55 }, wide = { 0.3, 0.3 }, lean = 0.5, neck = -0.05 })
local RECOIL = flat({ hip = { 1.75, 1.5 }, knee = { 1.1, 1.25 }, arm = { 1.25, 1.25 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = -0.24, neck = 0.42 })
local CHASE = flat({ hip = { 1.55, 1.7 }, knee = { 1.2, 1.5 }, arm = { 1.2, 1.2 }, folds = { 0.95, 0.95 }, wide = { 0.3, 0.3 }, lean = 0.12, neck = 0.05 })
local FEND = flat({ hip = { 1.85, 1.7 }, knee = { 1.0, 0.85 }, arm = { 1.45, 1.45 }, folds = { 0.35, 0.35 }, wide = { 0.16, 0.16 }, lean = -0.3, neck = -0.12 })
-- Поза друга и сдвиг тела. Дальше третье и четвёртое: какая рука (-1 левая, 1 правая) отдёрнулась и насколько.
function Born.wait(t: number, s: number, from: { number }): ({ number }, { number }, number, number)
	local goal = Born.steps({ { 0, from }, { 0.3, HOLD }, { 0.44, HOLD }, { 0.66, LISTEN }, { 0.86, LISTEN }, { 0.98, RECOIL }, { 1.12, CHASE }, { 1.44, CHASE }, { 1.58, RECOIL }, { 1.78, FEND }, { 1.9, FEND } }, t)
	goal = table.clone(goal)
	local put = { 0, 0, 0, 0, 0 }
	-- Слушает: лицо к камере, ухо на скорлупе. Потом отворачивается и косится.
	local ear = gate(t, 0.46, EAR + 0.03, 0.2, 0.1)
	goal[13] -= 1.2 * s * ear
	local shy = ease((t - 1.62) / 0.16)
	goal[13] -= 0.75 * s * shy
	goal[14] -= 0.18 * s * shy
	-- Каждый толчок сперва уводит кисти, за ними, на полтакта позже, плечи и таз.
	for i, j in JOLT do
		local late = hop(t - j[1] - 0.06)
		local dir = j[2] * s
		goal[14] -= 0.5 * dir * late
		goal[13] -= 0.55 * dir * hop(t - j[1] - 0.02)
		goal[11] += 0.1 * j[3] * late
		goal[1] += 0.3 * j[3] * hop(t - j[1] - 0.1)
		goal[2] += 0.2 * j[3] * hop(t - j[1] - 0.13)
		put[1] += 0.32 * dir * late
		put[5] -= 0.22 * dir * late
		put[2] += (if i > 3 then 0.12 else 0) * j[3] * late
	end
	goal[11] += 0.035 * sin(t * 37) * shiver(t)
	goal[13] += 0.05 * sin(t * 29) * shiver(t)
	put[2] += 0.09 * ease(t / 0.2)
	return goal, put, s, gate(t, HOT + 0.03, HOT + 0.24, 0.05, 0.1)
end

-- Насколько он сам смотрит на яйцо: прислушивается и отворачивается без взгляда.
function Born.stare(t: number): number
	return (1 - gate(t, 0.44, EAR + 0.06, 0.14, 0.08)) * (1 - ease((t - 1.6) / 0.14))
end

---------------------------------------------------------------------------
-- Посадки
---------------------------------------------------------------------------
-- Кто как садится: по телу, а не по миру.
local KIND: { [string]: string } = {
	frost_jerboa = "face", leaf_pangolin = "face", sand_moloch = "face", ember_tarsier = "face", shroom_armadillo = "face", prism_mantis = "face",
	moss_shoebill = "fly", crystal_dragon = "fly", inferno_dragon = "fly", moon_moth = "fly", nebula_quetzal = "fly", phoenix = "fly", astral_leviathan = "fly",
	crystal_nautilus = "slip", frost_narwhal = "slip", candy_glaucus = "slip", candy_hippocampus = "slip", candy_kraken = "slip", toxic_angler = "slip", star_anomalocaris = "slip", hoop_cobra = "slip", walrus_pup = "slip",
}
function Born.kind(id: string): string
	return KIND[id] or "heavy"
end
-- Бодливые бодаются сильно, остальные тычутся носом. Броненосец съезжает с головы клубком. Скользкие идут то в одну руку первой, то в другую.
local TWIST: { [string]: number } = { snow_markhor = 1, spirit_stag = 1, frost_mammoth = 1, shroom_armadillo = 1, frost_jerboa = 1, candy_hippocampus = 1, candy_glaucus = 1, frost_narwhal = 1 }
function Born.twist(id: string): number
	return TWIST[id] or 0
end
Born.SIZE = { face = 2, heavy = 3.3, fly = 2.5, slip = 2.2 } :: { [string]: number }
Born.LAND = { face = 0.6, heavy = 0.74, fly = 1.34, slip = 0.42 } :: { [string]: number } -- первое касание
Born.BYE = 2.55 -- спрыгнул
Born.JOY = { face = 1.95, heavy = 2, fly = 1.4, slip = 1.35 } :: { [string]: number } -- когда радуется каюр
-- Звуки после касания: когда, какой, высота, громкость.
Born.BEATS = {
	face = { { 1.24, "splat", 1.4, 0.5 }, { 1.86, "lane", 1.6, 0.7 } },
	heavy = { { 1.06, "snow_hit", 1.2, 0.5 }, { 1.25, "snow_hit", 1.3, 0.5 }, { 1.44, "snow_hit", 1.4, 0.5 } },
	fly = { { 0.35, "snow_throw", 1.2, 0.5 }, { 0.7, "snow_throw", 1.35, 0.5 }, { 1.05, "snow_throw", 1.5, 0.5 }, { 2.16, "land", 1.2, 0.7 } },
	slip = { { 0.5, "splat", 1.3, 0.6 }, { 0.86, "splat", 1.45, 0.6 }, { 1.2, "splat", 1.6, 0.7 }, { 1.74, "snow_hit", 1.1, 0.8 } },
} :: { [string]: { { any } } }
local PASS = 1.74 -- скользкий долетел до каюра
Born.PASS = PASS

-- Кто где в этом кадре, всё в осях сиденья. body: таз, chest, head: кости друга, mate: корень каюра. h: рост зверька, size: его размеры, own: чем вылет отличается в этом мире.
export type Scene = { q: number, s: number, h: number, size: Vector3, body: CFrame, chest: CFrame, head: CFrame, skull: Vector3, mate: CFrame, own: any, twist: number }
local START = V3(0, 0.95, -1.95)
Born.START = START

-- Середина зверька и поворот вокруг неё.
local PET: { [string]: (Scene) -> (Vector3, CFrame) } = {}
local FACING = A(0, pi, 0) -- мордой к другу
-- Сел на макушку и знакомится: перегнулся через край, заглянул другу в лицо и дважды лизнул очки. Второе число: сам лизок.
function Born.peek(kind: string, q: number): (number, number)
	if kind ~= "face" then
		return 0, 0
	end
	local k = gate(q, 0.66, 1.08, 0.12, 0.14)
	return k, k * max(0, sin((q - 0.745) / 0.125 * 2 * pi)) * (if q > 0.745 and q < 0.995 then 1 else 0)
end
-- Макушка, соскользнул на лицо, отлепили, нос к носу, к щеке.
PET.face = function(c: Scene): (Vector3, CFrame)
	local q, s = c.q, c.s
	local top = c.head * V3(0, c.skull.Y + 0.42 * c.h, 0)
	if q < 0.6 then
		local u = q / 0.6
		return Born.lob(START, top, q, 0.6) + c.own.off(u) * 0.6, c.own.turn(ease(q / 0.56))
	end
	local over = c.head * V3(0.05 * s, c.skull.Y + 0.24 * c.h, -c.skull.Z * 0.75)
	local hang = c.head * V3(0, 0.12 - 0.22 * ease((q - 1.3) / 0.4), -(c.skull.Z + 0.36 * c.h))
	local off = c.body * V3(-0.35 * s, 1.3, -2.35)
	local kiss = c.body * V3(0, 1.35, -1.95)
	local cheek = c.body * V3(-0.6 * s, 1.05, -1.4) -- к дальней щеке
	local p = Born.track({ { 0.6, top }, { 0.7, top - V3(0, 0.16, 0) }, { 0.8, top }, { 0.98, top }, { 1.12, over }, { 1.28, hang }, { 1.7, hang }, { 1.82, off + V3(0, 0.25, -0.1) }, { 1.95, off }, { 2.14, kiss }, { 2.24, off }, { 2.44, cheek }, { 2.56, cheek } }, q)
	-- Едет носом вниз, брюхом к лицу. Броненосец съезжает кубарем.
	local down = c.head.Rotation * A(-pi / 2 * ease((q - 1) / 0.24) - 2 * pi * c.twist * ease((q - 0.98) / 0.3), 0, 0)
	local wriggle = gate(q, 1.3, 1.72, 0.08, 0.08)
	down *= A(0, 0, 0.26 * sin(q * 30) * wriggle)
	local peek, lick = Born.peek("face", q)
	down *= A((-0.3 * peek + 0.1 * lick) * (1 - ease((q - 1) / 0.12)), 0, 0)
	local up = c.body.Rotation * FACING * A(0.12 * sin(q * 17) * gate(q, 1.95, 2.3, 0.1), 0, 0.2 * s * ease((q - 2.24) / 0.2))
	return p, down:Lerp(up, ease((q - 1.72) / 0.22))
end
-- Падает на грудь, сбивает на спину, стоит на животе и тычется в лицо, потом его берут в охапку.
PET.heavy = function(c: Scene): (Vector3, CFrame)
	local q = c.q
	local front = c.chest.LookVector
	local sat = ease((q - 1.5) / 0.4)
	local up = (front * (1 - sat) + V3(0, 0.55 + sat, 0)).Unit
	local press = 0.22 * kick(q, 0.74, 9)
	-- Боднул: весь корпус вперёд, вниз и назад.
	local poke = 0
	for i = 0, 2 do
		poke += (if c.twist > 0 then 0.34 else 0.24) * gate(q, 1.0 + 0.19 * i, 1.08 + 0.19 * i, 0.06, 0.09)
	end
	local belly = c.chest * V3(0, -0.95, -c.size.Z * 0.1 - 0.55)
	local lap = c.body * V3(0, -0.12, -1.25)
	local face = c.chest.UpVector * poke
	local feet = belly:Lerp(lap, sat) + face
	local p = feet + up * (c.h * 0.5 - press)
	local fwd = c.chest.UpVector:Lerp(V3(0, 0, 1), sat)
	local turn = CFrame.lookAt(Vector3.zero, fwd - up * fwd:Dot(up), up) * A(-0.9 * poke, 0.16 * c.s * sat, 0.07 * sin(q * 11) * (1 - sat))
	if q < 0.74 then
		local fall = Born.lob(START, p, q, 0.74) + c.own.off(q / 0.74) * 0.5
		return fall, c.own.turn(ease(q / 0.6)):Lerp(turn, ease((q - 0.5) / 0.24))
	end
	return p, turn
end
-- Кружит вокруг головы, хватает за руку, поднимает с саней и возвращает.
local LAPS, WIDE = 0.98, 2.35
function Born.grip(q: number, s: number, rise: number): Vector3 -- где он держит руку
	local pull = gate(q, 1.4, 2.08, 0.24, 0.18)
	local at = V3(-1.05 * s, 2.35, -0.8):Lerp(V3(-0.8 * s, 3.05, -0.35), pull)
	at += V3(0.12 * sin(q * 13) * pull, rise * 0.92 + 0.07 * sin(q * 21) * pull, 0.08 * sin(q * 9) * pull)
	return at:Lerp(V3(-1.3 * s, 1.85, -1.4), ease((q - 2.12) / 0.22))
end
PET.fly = function(c: Scene): (Vector3, CFrame)
	local q, s = c.q, c.s
	local u = clamp((q - 0.26) / 0.86, 0, 1)
	local a = 2 * pi * LAPS * ease(u * 0.5 + 0.25 * u * (1 + u)) * s
	local ring = V3(WIDE * sin(a), 2.75 + 0.75 * sin(pi * u * 0.75), 0.15 - WIDE * cos(a))
	local p = Born.track({ { 0, START }, { 0.14, START + V3(0, 1.1, -0.2) }, { 0.3, V3(0, 2.7, -2.15) }, { 0.36, V3(0, 2.75, -2.2) } }, q):Lerp(ring, ease((q - 0.2) / 0.2))
	local grip = Born.grip(q, s, c.body.Position.Y) + V3(0, 0.5 * c.h + 0.05, 0)
	local take = ease((q - 1.06) / 0.28)
	p = p:Lerp(grip, take) + V3(0, 0.5 * sin(pi * take), 0)
	-- Нос по ходу, в вираже валится на крыло.
	local along = V3(cos(a) * s, 0.15, sin(a))
	local head = CFrame.lookAt(Vector3.zero, along) * A(0, 0, -0.55 * s * gate(q, 0.3, 1.05, 0.15, 0.2))
	local start = CFrame.lookAt(Vector3.zero, V3(0, 1, -0.7))
	local hold = A(0, 0, 0) * CFrame.lookAt(Vector3.zero, V3(0.7 * s, 0.1, -1)) * A(0.3 * gate(q, 1.4, 2.05, 0.15) + 0.1 * sin(q * 19), 0, 0.12 * sin(q * 15))
	return p, start:Lerp(head, ease((q - 0.16) / 0.2)):Lerp(hold, take)
end
-- Выскальзывает: из обеих, из одной, из другой, через голову к каюру.
PET.slip = function(c: Scene): (Vector3, CFrame)
	local q, s = c.q, if c.twist > 0 then -c.s else c.s -- в какую руку первой
	local a, b, d = V3(0, 1.0, -1.85), V3(1.42 * s, 1.45, -1.6), V3(-1.42 * s, 1.55, -1.6)
	local mate = c.mate * V3(0, 2.62, -0.62)
	local p
	if q < 0.42 then
		p = Born.lob(START, a, q, 0.42) + V3(0, 0, 0) + c.own.off(q / 0.42) * 0.4
	elseif q < 0.5 then
		p = a - V3(0, 0.14 * sin(pi * (q - 0.42) / 0.08), 0)
	elseif q < 0.8 then
		p = Born.lob(a, b, q - 0.5, 0.3)
	elseif q < 0.86 then
		p = b - V3(0, 0.1 * sin(pi * (q - 0.8) / 0.06), 0)
	elseif q < 1.12 then
		p = Born.lob(b, d, q - 0.86, 0.26) + V3(0, 1.1 * sin(pi * (q - 0.86) / 0.26), 0)
	elseif q < 1.2 then
		p = d - V3(0, 0.12 * sin(pi * (q - 1.12) / 0.08), 0)
	elseif q < PASS then
		p = Born.lob(d, mate, q - 1.2, PASS - 1.2)
	else
		-- У каюра: просел в ладонях, поднят, потом прижат к плечу.
		p = mate - V3(0, 0.45 * kick(q, PASS, 8), 0) + V3(0, 0.12 * sin((q - PASS) * 14) * ease((q - PASS) / 0.2), 0)
	end
	-- Каждый вылет закручивает его вокруг длинной оси.
	local spin = 2 * pi * (ease((q - 0.5) / 0.32) - ease((q - 0.86) / 0.28)) * s
	local flip = 2 * pi * ease((q - 1.2) / 0.5)
	local home = FACING * A(0.12 * sin(q * 16), 0.35 * c.s, 0.14 * sin(q * 12))
	local turn = c.own.turn(clamp(q / 0.4, 0, 1)) * A(0, spin, 0.35 * sin(q * 14) * gate(q, 0.42, 1.2, 0.06, 0.1)) * A(-flip, 0, 0)
	return p, turn:Lerp(home, ease((q - 1.5) / 0.24))
end
-- Ноги зверька и ось, откуда он спрыгнул, считает EggRide: здесь только середина.
function Born.pet(kind: string, c: Scene): (Vector3, CFrame)
	return PET[kind](c)
end
function Born.mood(kind: string, q: number): (string, number)
	if kind == "fly" then
		return (if q > 2.3 then "idle" else "air"), 24
	elseif q < Born.LAND[kind] then
		return "panic", 10
	elseif kind == "face" then
		return (if q > 1.02 and q < 1.86 then "panic" else "joy"), 12
	elseif kind == "slip" then
		return (if q < PASS then "panic" else "joy"), 14
	end
	return (if q < 0.9 then "air" else "joy"), 8
end

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
local FLUNG = flat({ hip = { 1.75, 1.6 }, knee = { 0.7, 0.55 }, arm = { 2.2, 2.3 }, folds = { 0.3, 0.3 }, wide = { 0.95, 0.95 }, lean = -0.42, neck = 0.3 })
local UP = flat({ hip = { 1.5, 1.4 }, knee = { 1.2, 1.05 }, arm = { 1.5, 1.35 }, folds = { 0.9, 1.05 }, wide = { 0.75, 0.6 }, lean = -0.08, neck = 0.55 })
local STILL = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.1 }, arm = { 0.95, 0.8 }, folds = { 1.0, 1.15 }, wide = { 1.0, 1.1 }, lean = 0.02, neck = 0.3 })
local BLIND = flat({ hip = { 1.7, 1.5 }, knee = { 0.8, 1.1 }, arm = { 1.6, 1.6 }, folds = { 0.35, 0.35 }, wide = { 0.7, 0.7 }, lean = -0.22, neck = 0.1 })
local PEEL = flat({ hip = { 1.8, 1.65 }, knee = { 0.9, 0.8 }, arm = { 1.6, 1.6 }, folds = { 0.5, 0.5 }, wide = { 0.3, 0.3 }, lean = -0.3, neck = 0.1 })
local BEAM = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 1.4, 1.4 }, folds = { 0.7, 0.7 }, wide = { 0.25, 0.25 }, lean = 0.05, neck = 0.1 })
local SNUG = flat({ hip = { 1.5, 1.4 }, knee = { 1.3, 1.15 }, arm = { 1.2, 1.2 }, folds = { 1.4, 1.4 }, wide = { 0.2, 0.2 }, lean = -0.02, neck = 0.1 })
local BRACED = flat({ hip = { 1.6, 1.5 }, knee = { 1.1, 0.95 }, arm = { 1.9, 1.8 }, folds = { 0.7, 0.8 }, wide = { 0.5, 0.45 }, lean = -0.05, neck = 0.45 })
local KNOCKED = flat({ hip = { 2.35, 2.15 }, knee = { 0.35, 0.55 }, arm = { 2.0, 2.2 }, folds = { 0.25, 0.2 }, wide = { 1.3, 1.35 }, lean = -1.0, neck = 0.1 })
local LAID = flat({ hip = { 1.75, 1.95 }, knee = { 0.9, 1.15 }, arm = { 1.3, 1.3 }, folds = { 0.9, 0.9 }, wide = { 0.8, 0.8 }, lean = -0.86, neck = -0.4 })
local ARMFUL = flat({ hip = { 1.6, 1.5 }, knee = { 1.3, 1.2 }, arm = { 1.15, 1.15 }, folds = { 0.8, 0.8 }, wide = { 0.5, 0.5 }, lean = 0.02, neck = 0.1 })
local DODGE = flat({ hip = { 1.6, 1.5 }, knee = { 1.35, 1.2 }, arm = { 1.2, 1.2 }, folds = { 1.5, 1.5 }, wide = { 0.6, 0.6 }, lean = 0.15, neck = 0.2 })
local LAUGH = flat({ hip = { 1.55, 1.4 }, knee = { 1.0, 0.85 }, arm = { 1.0, 1.0 }, folds = { 1.3, 1.3 }, wide = { 0.35, 0.35 }, lean = -0.16, neck = 0.28 })
-- Одна рука вверх: side 1 правая.
local function one(p: { number }, side: number, arm: number, fold: number, wide: number): { number }
	local out = table.clone(p)
	local i = if side > 0 then 1 else 0
	out[5 + i], out[7 + i], out[9 + i] = arm, fold, wide
	return out
end
local SIT_UP = 0.09 -- чуть выше скамьи: бёдра не входят в доску
local MAN: { [string]: (number, number, number) -> ({ number }, { number }) } = {}
MAN.face = function(q: number, s: number)
	local goal = table.clone(Born.steps({ { 0, FEND }, { 0.12, FLUNG }, { 0.4, UP }, { 0.6, UP }, { 0.72, STILL }, { 1.05, STILL }, { 1.28, BLIND }, { 1.55, BLIND }, { 1.74, SNUG }, { 1.86, PEEL }, { 1.98, BEAM }, { 2.22, BEAM }, { 2.42, SNUG }, { 2.62, SNUG }, { 2.85, BEAM } }, q))
	local sat = kick(q, 0.6, 9)
	goal[12] -= 0.55 * sat
	goal[1] += 0.25 * kick(q, 0.62, 8)
	local _, lick = Born.peek("face", q)
	goal[12] += 0.16 * lick -- жмурится от лизка и отдёргивает голову
	-- Ослеп: молотит руками и мотает головой, пытаясь стряхнуть.
	local blind = gate(q, 1.24, 1.72, 0.1, 0.1)
	goal[5] += 0.55 * blind * sin(q * 21)
	goal[6] -= 0.55 * blind * sin(q * 21 + 0.6)
	goal[13] += 0.5 * blind * sin(q * 17)
	goal[14] += 0.3 * blind * sin(q * 17 - 0.5)
	goal[2] += 0.35 * blind * sin(q * 19)
	goal[4] -= 0.35 * blind * sin(q * 19)
	goal[13] -= 0.3 * s * gate(q, 2.34, 2.7, 0.14)
	goal[12] -= 0.16 * gate(q, 1.74, 1.86, 0.08)
	return goal, { 0.16 * blind * sin(q * 17 - 0.9), -0.16 * sat - 0.1 * kick(q, 1.9, 7), 0, 0, 0.16 * blind * sin(q * 17 - 0.7) - 0.05 * s * gate(q, 2.3, 2.7, 0.15) }
end
MAN.heavy = function(q: number, s: number)
	local proud = one(ARMFUL, -s, 2.8, 0.2, 0.4)
	local goal = table.clone(Born.steps({ { 0, FEND }, { 0.12, FLUNG }, { 0.4, UP }, { 0.66, BRACED }, { 0.74, BRACED }, { 0.86, KNOCKED }, { 1.04, LAID }, { 1.52, LAID }, { 1.86, ARMFUL }, { 2.06, ARMFUL }, { 2.24, proud }, { 2.52, proud }, { 2.8, BEAM } }, q))
	-- Его тычут носом, он мотает головой и хохочет, ноги болтаются.
	local fun = gate(q, 1.0, 1.55, 0.1, 0.15)
	goal[13] += 0.5 * fun * sin((q - 1) * 21)
	goal[1] += 0.3 * fun * sin(q * 18)
	goal[2] -= 0.3 * fun * sin(q * 18 + 0.7)
	goal[3] -= 0.35 * fun * sin(q * 18 - 0.6)
	goal[5 + (if s > 0 then 0 else 1)] += 0.22 * gate(q, 2.2, 2.55, 0.1) * sin(q * 20)
	local hit = kick(q, 0.74, 7)
	return goal, { 0, -0.12 * hit + 0.2 * gate(q, 0.82, 1.14, 0.1, 0.2) + 0.1 * gate(q, 1.62, 1.9, 0.12, 0.12), 0.02 * hit - 0.24 * gate(q, 0.7, 1.14, 0.1, 0.2), 0, 0.09 * s * ease((q - 1.7) / 0.3) * (1 - ease((q - 2.6) / 0.2)) }
end
MAN.fly = function(q: number, s: number)
	local wow = one(UP, s, 0.75, 0.5, 0.45) -- ближняя к камере рука низко, лица не закрывает
	local reach = one(one(wow, s, 0.4, 0.5, 0.4), -s, 2.45, 0.35, 0.35)
	local hung = one(flat({ hip = { 1.1, 0.85 }, knee = { 0.75, 1.0 }, arm = { 0.35, 0.35 }, folds = { 0.4, 0.4 }, wide = { 0.6, 0.6 }, lean = -0.05, neck = 0.35 }), -s, 3.0, 0.1, 0.1)
	local perch = one(one(BEAM, -s, 1.5, 0.75, 0.45), s, 0.7, 1.0, 0.5)
	local hail = one(perch, s, 2.5, 0.2, 0.75)
	local goal = table.clone(Born.steps({ { 0, FEND }, { 0.12, FLUNG }, { 0.4, wow }, { 0.98, wow }, { 1.26, reach }, { 1.38, reach }, { 1.62, hung }, { 2.02, hung }, { 2.2, perch }, { 2.3, perch }, { 2.44, hail }, { 2.62, hail }, { 2.85, BEAM } }, q))
	-- Дрыгает ногами в воздухе.
	local air = gate(q, 1.46, 2.06, 0.14, 0.1)
	for i = 1, 4 do
		goal[i] += 0.5 * air * sin(q * 19 + (if i % 2 == 0 then pi else 0) - (if i > 2 then 0.9 else 0))
	end
	-- Голова за кругами чуть раньше, чем пояс.
	goal[14] += 0.25 * s * gate(q, 0.4, 1.1, 0.2) * sin((q - 0.3) * 7.3)
	local up = gate(q, 1.4, 2.08, 0.26, 0.1)
	return goal, { -0.14 * s * up, 1.55 * up - 0.12 * kick(q, 1.36, 8) - 0.24 * kick(q, 2.16, 7), -0.35 * up, 0.2 * sin(q * 9) * up, 0.14 * s * up + 0.1 * sin(q * 11) * up }
end
MAN.slip = function(q: number, s: number, twist: number)
	local back = one(one(LAUGH, s, 2.7, 0.2, 0.55), -s, 0.5, 0.9, 0.4)
	local goal = table.clone(Born.steps({ { 0, FEND }, { 0.12, FLUNG }, { 0.34, DODGE }, { 0.5, DODGE }, { 0.66, CHASE }, { 1.16, CHASE }, { 1.32, UP }, { 1.5, FLUNG }, { 1.72, LAUGH }, { 1.94, back }, { 2.5, back }, { 2.8, BEAM } }, q))
	-- Тело мечется за ним: таз, пояс, голова.
	local chase = gate(q, 0.5, 0.92, 0.14, 0.14) - gate(q, 0.92, 1.3, 0.14, 0.18)
	local e = if twist > 0 then -s else s
	goal[14] -= 0.42 * e * chase
	-- Проводил через голову и обернулся к каюру, к камере лицом.
	local round_ = ease((q - 1.36) / 0.3) * (1 - ease((q - 2.6) / 0.25))
	goal[14] -= 0.75 * s * round_
	goal[13] -= 0.95 * s * round_
	goal[11] += 0.05 * round_ * sin(q * 24)
	-- Хохочет: плечи трясутся, рука машет, ноги топочут.
	local fun = gate(q, 1.86, 2.7, 0.15, 0.2)
	local up = if s > 0 then 1 else 0
	goal[5 + up] += 0.3 * fun * sin(q * 15)
	goal[9 + up] += 0.2 * fun * sin(q * 15 - 0.8)
	goal[6 - up] += 0.3 * fun * abs(sin(q * 10))
	goal[1] += 0.22 * fun * sin(q * 20)
	goal[2] -= 0.22 * fun * sin(q * 20)
	goal[12] += 0.12 * fun * sin(q * 24 - 0.6)
	goal[13] += 0.1 * fun * sin(q * 9)
	return goal, { 0.3 * e * chase, -0.1 * kick(q, 0.44, 9) + 0.14 * gate(q, 1.16, 1.34, 0.08, 0.14) + 0.18 * round_ + 0.3 * gate(q, 1.32, 1.66, 0.12, 0.2) + 0.12 * fun, -0.3 * round_, -0.3 * s * round_, -0.2 * e * chase + 0.05 * fun * sin(q * 10) }
end
function Born.man(kind: string, q: number, s: number, twist: number): ({ number }, { number })
	local goal, put = MAN[kind](q, s, twist)
	put[2] += SIT_UP * ease(q / 0.2)
	return goal, put
end
-- Насколько голова сама следит за зверьком: там, где её ведёт поза, взгляд молчит.
function Born.eyes(kind: string, q: number): number
	if kind == "face" then
		return 1 - gate(q, 0.6, 1.9, 0.14, 0.12) - ease((q - 2.3) / 0.16)
	elseif kind == "heavy" then
		return 1 - ease((q - 0.7) / 0.1)
	elseif kind == "slip" then
		return 1 - ease((q - 1.3) / 0.2)
	end
	return 1 - ease((q - 2.4) / 0.2)
end
-- Чем и как рука держит зверька. k: 0 нет, 1 тянется, 2 держит. at: точка в осях сиденья.
function Born.hand(kind: string, c: Scene, side: number, mid: Vector3, turn: CFrame): (number, Vector3, string)
	local q, s = c.q, c.s
	local e = if c.twist > 0 then -s else s
	-- Полширины зверька вдоль оси тела друга.
	local x = turn:VectorToObjectSpace(c.body.RightVector)
	local wide = clamp(0.36 * (abs(x.X) * c.size.X + abs(x.Y) * c.h + abs(x.Z) * c.size.Z), 0.35, 0.95)
	local flank = mid + c.body.RightVector * side * wide
	if kind == "face" then
		if q > 1.6 and q < Born.BYE then
			return 2, if side == s then mid + c.body.RightVector * side * wide * 0.5 - V3(0, 0.42 * c.h, 0) else flank, "pet" -- ближняя снизу: лицо открыто
		end
	elseif kind == "heavy" then
		if q > 0.98 and q < (if side == -s then 2.1 else Born.BYE) then
			return 2, flank + V3(0, if side == s then -0.3 * c.h else 0.05 * c.h, 0), "pet"
		end
	elseif kind == "fly" then
		if side == -s and q > 1.16 and q < Born.BYE then
			return (if q > 1.32 then 2 else 1), Born.grip(q, s, c.body.Position.Y), "grip"
		end
	elseif q < 0.54 and q > 0.26 then
		return (if q > 0.4 then 2 else 1), flank, "both"
	elseif side == e and q > 0.6 and q < 0.92 then
		return (if q > 0.78 then 2 else 1), mid + V3(0.12 * e, -0.42 * c.h, 0.1), "near"
	elseif side == -e and q > 0.94 and q < 1.26 then
		return (if q > 1.1 then 2 else 1), mid + V3(-0.12 * e, -0.42 * c.h, 0.1), "far"
	end
	return 0, mid, ""
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Откуда, куда и угол. x к борту, где яйцо, z назад от саней: лицо друга видно в три четверти.
local CAM: { [string]: { Key } } = {
	face = { { 0, V3(4.6, 2.7, 6.6), V3(0, 2.15, 1.1), 60 }, { 0.62, V3(3.3, 2.7, 6.2), V3(0, 2.3, 0.7), 56 }, { 1.3, V3(3.1, 2.3, 5.8), V3(0, 1.55, 0.8), 45 }, { 1.95, V3(5, 3.2, 5.6), V3(0, 1.4, 1), 47 }, { 2.6, V3(6, 3.4, 5.6), V3(0, 1.5, -0.4), 51 } },
	heavy = { { 0, V3(5.4, 2.2, 7), V3(0, 2.7, 1.1), 64 }, { 0.36, V3(6.6, 2, 6.2), V3(0, 3, 0.8), 67 }, { 0.66, V3(7.2, 2.2, 4.8), V3(0, 2.3, 0.5), 61 }, { 1.1, V3(7, 2.8, 3.6), V3(0, 1.4, 0.2), 53 }, { 2, V3(6.4, 3.3, 6), V3(0, 1.6, 0), 52 }, { 2.6, V3(6.8, 3.4, 6.2), V3(0, 1.7, -0.5), 54 } },
	-- Бело-синий козерог мира 1: камера ближе к дороге за санями, чтобы он летел на фоне неба, а не белых скал.
	snow = { { 0, V3(1.9, 1.7, 8.4), V3(-0.3, 3, 1.1), 65 }, { 0.14, V3(1.5, 1.2, 8.8), V3(-0.4, 4.9, 0.8), 70 }, { 0.36, V3(1.3, 1.2, 8.8), V3(-0.4, 4.7, 0.8), 72 }, { 0.66, V3(2.4, 1.6, 7.6), V3(-0.3, 2.6, 0.5), 62 }, { 1.1, V3(6.2, 2.7, 4.6), V3(0, 1.4, 0.2), 54 }, { 2, V3(6.4, 3.3, 6), V3(0, 1.6, 0), 52 }, { 2.6, V3(6.8, 3.4, 6.2), V3(0, 1.7, -0.5), 54 } },
	fly = { { 0, V3(5, 2.2, 7.4), V3(0, 2.3, 1), 58 }, { 0.6, V3(5.8, 1.5, 8), V3(0, 2.5, 0.4), 62 }, { 1.4, V3(6.4, 1.3, 6.6), V3(0, 2.9, 0.2), 61 }, { 2.1, V3(5.8, 2.1, 6.8), V3(0, 2.3, 0.4), 56 }, { 2.6, V3(6.8, 2.5, 5.8), V3(0, 1.9, -0.4), 54 } },
	slip = { { 0, V3(4.6, 2.5, 6.8), V3(0, 1.8, 1.1), 55 }, { 0.9, V3(5.2, 2.6, 6.8), V3(0, 1.7, 0.8), 54 }, { 1.3, V3(8.2, 3, 4), V3(0, 2.4, -0.9), 56 }, { 1.8, V3(8.4, 2.9, 2), V3(0, 2, -1.7), 54 }, { 2.6, V3(8.4, 2.9, 1.6), V3(0, 2, -1.7), 54 } },
}
local WAIT: { Key } = { { 0, V3(5.4, 3.2, 8.4), V3(0, 1, 1.1), 50 }, { 0.6, V3(4.4, 2.9, 6.6), V3(0, 1.1, 1), 45 }, { 1.45, V3(3.9, 2.5, 5.8), V3(0, 1.1, 1), 44 }, { 1.9, V3(4.1, 2.4, 6), V3(0, 1.2, 1.2), 47 } }
function Born.shot(kind: string, t: number, pop: number?, cs: number): (Vector3, Vector3, number)
	local keys, at = if pop then CAM[kind] else WAIT, if pop then t - pop else t
	local n = #keys
	local i = 1
	while i < n - 1 and at > keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local u = ease((at - a[1]) / (b[1] - a[1]))
	local eye: Vector3, look: Vector3 = a[2]:Lerp(b[2], u), a[3]:Lerp(b[3], u)
	return V3(eye.X * cs, eye.Y, eye.Z), V3(look.X * cs, look.Y, look.Z), a[4] + (b[4] - a[4]) * u
end

return Born
