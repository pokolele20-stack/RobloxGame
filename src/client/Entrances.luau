--!strict
-- Появления зверей в сцене вылупления (Hatch). У каждого своё: time секунд до стойки, cam ключи камеры
-- { время, поворот, высота, расстояние, взгляд, true = склейка }, far отодвигает камеру, play(e) ставит реквизит и возвращает ход зверя:
-- место, настроение, скорость, замер ли. nil вместо места: зверя ещё не видно. Помост: центр в нуле, верх y = 0, камера со стороны -Z.
local V3, A, CF, rnd, sin, cos, pi = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi
local TAU = pi * 2
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

type Move = (t: number, dt: number) -> ...any
type Act = { time: number, cam: { { any } }, far: number?, hero: number?, play: (e: any) -> Move }

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local function ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end
local function soft(t: number, a: number, b: number): number
	local u = ramp(t, a, b)
	return u * u * (3 - 2 * u)
end
-- С перелётом: вырос чуть выше и вернулся.
local function pop(t: number, a: number, b: number): number
	local u = ramp(t, a, b) - 1
	return if u <= -1 then 0 else 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end
local function arc(t: number, a: number, b: number): number
	local u = ramp(t, a, b)
	return 4 * u * (1 - u)
end
-- Поворот вокруг середины тела на высоте mid, а не вокруг ступней.
local function about(at: Vector3, turn: CFrame, mid: number): CFrame
	return CF(at + V3(0, mid, 0)) * turn * CF(0, -mid, 0)
end
local function polar(a: number, r: number, y: number?): Vector3
	return V3(sin(a) * r, y or 0, cos(a) * r)
end

local E: { [string]: Act } = {}

---------------------------------------------------------------------------
-- Снег
---------------------------------------------------------------------------
-- Проскакал мимо, затормозил у края и вернулся.
E.frost_jerboa = { time = 1.9, cam = { { 0, 0.1, 0.5, 1.3, 0.55 }, { 1.2, 0.1, 0.5, 1.2, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local path: { any } = { { 0, V3(-r - 7, 0, 4) }, { 0.32, V3(-r * 0.45, 0, 0), h * 0.4 }, { 0.66, V3(r * 0.3, 0, -2), h * 0.35 }, { 0.95, V3(r * 0.86, 0, -1), h * 0.35 }, { 1.2, V3(r * 0.86, 0, -1) }, { 1.6, V3(0, 0, 0), h * 0.45 } }
	for i = 2, #path do
		e:cue(path[i][1], function()
			e:burst(path[i][2], 6, WHITE, 14, 0.7)
			e:boom(0.4, "land", 1.4)
			for side = -1, 1, 2 do
				e:disc(0.5, 0.1, CF(path[i][2] + V3(side * 0.7, 0.05, 0)), e.zone.edge)
			end
		end)
	end
	return function(t: number, dt: number): ...any
		return e:walk(t, dt, path)
	end
end }

-- Скала поднимает хозяина, он спрыгивает с неё.
E.snow_markhor = { time = 2.7, cam = { { 0, 0.5, 0.3, 1.1, 0.5 }, { 1, 0.2, 0.3, 1.3, 0.95 }, { 1.5, 0.3, 0.3, 1.15, 0.6 } }, play = function(e: any): Move
	local h, z = e.tall * 0.95, e.R * 0.55
	local rock = e:prop("snow_s", h * 1.75, CF(0, -60, z))
	local near = { e:prop("snow_s", h * 1.1, CF(0, -60, z)), e:prop("snow_s", h * 0.8, CF(0, -60, z)) }
	for i = 0, 3 do
		e:cue(0.1 + i * 0.22, function()
			e:boom(1, "step", 0.7)
			e:burst(V3(rnd() * 8 - 4, 0, z - 5), 5, c("BFD6EE"), 16)
		end)
	end
	e:cue(1.75, function()
		e:boom(1.8, "land", 0.8)
		e:burst(V3(0, 0, 0), 12, WHITE, 20)
	end)
	e:wave(1.75, WHITE, e.R)
	return function(t: number, dt: number): ...any
		local down = soft(t, 1.9, 2.6) * h * 1.6
		local up = h * pop(t, 0.05, 0.9)
		e:put(rock, CF(0, up - h * 1.75 - down, z))
		for i, p in near do
			local k = h * (0.75 - i * 0.22)
			e:put(p, CF((if i == 1 then -1 else 1) * h * 0.62, k * pop(t, 0.1 + i * 0.15, 0.8 + i * 0.15) - h * (1.4 - i * 0.3) - down, z - 1) * A(0, i * 2, 0))
		end
		local u = ramp(t, 1.3, 1.75)
		return CF(0, (up - 0.7) * (1 - u) + arc(t, 1.3, 1.75) * h * 0.4, z * (1 - u)), if u > 0 and u < 1 then "air" elseif t > 1.8 then "joy" else "idle"
	end
end }

-- Полынья: рог режет воду по кругу, потом зверь вылетает целиком.
E.frost_narwhal = { far = 1.12, time = 3.3, cam = { { 0, 0.2, 0.55, 0.85, 0.1 }, { 1.4, 0.3, 0.4, 0.95, 0.2 }, { 2, 0.4, 0.2, 1.15, 0.8 } }, play = function(e: any): Move
	local r, len, mid = e.R * 0.62, e.long, e.size * 0.5
	local pool = e:disc(r, 0.2, CF(0, 0.1, 0), c("1F8FE0"), true)
	local rim = e:disc(r * 0.8, 0.22, CF(0, 0.13, 0), c("57C8FF"), true)
	local floes = {}
	for i = 1, 10 do
		floes[i] = e:prop("snow_bit1", 2.2 + rnd() * 1.4, CF())
	end
	local function splash(at: Vector3, n: number)
		e:burst(at, n, c("8FDCFF"), 26, 1.1)
	end
	e:cue(1.75, function()
		splash(V3(0, 0, 0), 30)
		e:boom(2.4, "smash", 1.2)
	end)
	e:wave(1.75, WHITE, e.R * 1.2)
	return function(t: number): ...any
		local close = 1 - soft(t, 2.4, 2.9)
		pool.Size, rim.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.5 + 0.16 * sin(t * 9)) * close, r * (1.5 + 0.16 * sin(t * 9)) * close)
		for i, p in floes do
			local a = i / 10 * TAU
			e:put(p, CF(polar(a, r + 0.6, -4 * (1 - close) - 3 * (1 - pop(t, i * 0.02, 0.2 + i * 0.02)))) * A(0, a, 0))
		end
		if t < 1.35 then
			-- Над водой только рог.
			local a = t * 4.6
			local y = -len * 0.5 + len * 0.3 * soft(t, 0, 0.3) * (1 - soft(t, 1.1, 1.35))
			return about(polar(a, r * 0.55, y - mid), A(0, a + pi / 2, 0) * A(1.25, 0, 0), mid), "run", 40
		end
		local up = ramp(t, 1.6, 2.7)
		local y = if up <= 0 then -len else -len * 0.6 + (len * 0.6 + e.tall * 0.9) * sin(up * pi * 0.62) - e.tall * 0.83 * soft(t, 2.2, 2.7)
		return about(V3(0, math.max(y, if up > 0.6 then 0 else -99), 0), A(0, TAU * soft(t, 1.7, 2.7), 0) * A(1.45 * (1 - soft(t, 1.9, 2.7)), 0, 0), mid), if t > 2.7 then "roar" else "run", if t > 2.7 then 0 else 40
	end
end }

-- Глыба льда с тенью внутри: три толчка, и лёд разлетается.
E.frost_mammoth = { time = 4, cam = { { 0, 0.5, 0.35, 1.05, 0.5 }, { 2.1, 0.15, 0.3, 0.8, 0.55 }, { 2.4, 0.3, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local size = V3(e.wide * 1.15, e.tall * 1.06, e.long * 0.95)
	local ice = {}
	for i, k in { 1, 0.94 } do
		ice[i] = e:box(size * V3(0.9, 0.86, 0.9) * k, CF(0, size.Y * 0.43 * k, 0) * A(0, (i - 1) * 0.3, 0), if i == 1 then c("9ADCFF") else c("D6F3FF"))
		ice[i].Transparency = if i == 1 then 0.35 else 0.55
		e:gone(ice[i], 2.3)
	end
	-- Грани вокруг глыбы: высокие спереди ниже, чтобы зверя внутри было видно.
	for i = 1, 14 do
		local a = i / 14 * TAU
		local high = size.Y * (0.62 + i * 5 % 7 * 0.09) * (if cos(a) < -0.2 then 0.5 else 1)
		local p = e:shard(V3(size.X * 0.34, high, size.X * 0.3), CF(sin(a) * size.X * 0.5, high * 0.46, cos(a) * size.Z * 0.5) * A(0, a + pi * 0.75, 0) * A(0.1, 0, 0.1), c(if i % 2 == 0 then "BDE9FF" else "8FD4FA"))
		p.Transparency = if i % 3 == 0 then 0.1 else 0.3
		e:gone(p, 2.3)
	end
	local hits = { 0.7, 1.3, 1.9 }
	for i, at in hits do
		e:cue(at, function()
			e:boom(1.2 + i * 0.5, "crack", 0.55 + i * 0.1)
			local x, y = (i - 2) * size.X * 0.22, size.Y * 0.2
			for k = 1, 6 do
				local nx, ny = x + (rnd() - 0.5) * size.X * 0.24, y + size.Y * 0.12
				local from, to = V3(x, y, -size.Z * 0.505), V3(nx, ny, -size.Z * 0.505)
				e:gone(e:box(V3(0.4, 0.4, (to - from).Magnitude + 0.3), CFrame.lookAt((from + to) / 2, to), WHITE, true), 2.3)
				x, y = nx, ny
			end
		end)
	end
	e:cue(2.3, function()
		e:boom(4, "smash", 0.7)
		e:flash(c("BFEFFF"))
		for _ = 1, 34 do
			local at = V3((rnd() - 0.5) * size.X, rnd() * size.Y, (rnd() - 0.5) * size.Z)
			local k = 1.4 + rnd() * 2.6
			e:toss(e:shard(V3(k, k * 1.3, k * 0.7), CF(at) * A(rnd() * 6, rnd() * 6, 0), c("A8E2FF"):Lerp(WHITE, rnd() * 0.6)), V3(at.X * 3, 12 + rnd() * 26, at.Z * 3))
		end
	end)
	e:wave(2.3, WHITE, e.R * 1.3)
	return function(t: number): ...any
		local shake = 0
		for _, at in hits do
			shake += math.exp(-math.max(0, t - at) * 7) * (if t > at then 1 else 0)
		end
		return CF(sin(t * 60) * 0.25 * shake, 0, 0), if t > 2.3 then "roar" else "idle", 0, t < 2.3
	end
end }

---------------------------------------------------------------------------
-- Лес
---------------------------------------------------------------------------
-- Клубок из чешуи вкатился, подпрыгнул и раскрылся.
E.leaf_pangolin = { far = 1.06, time = 1.9, cam = { { 0, -0.1, 0.45, 1.2, 0.4 } }, play = function(e: any): Move
	local s, r = e.size * 0.8, e.R
	local ball = { { e:ball(V3(s, s, s), CF(), c("3F8F3A")), CF() } }
	for i = 1, 22 do
		local a, b = i * 2.4, math.asin((i - 11.5) / 11.5)
		local at = A(0, a, 0) * A(b, 0, 0) * CF(0, 0, -s * 0.47) * A(0.5, 0, 0)
		table.insert(ball, { e:box(V3(s * 0.3, s * 0.36, s * 0.08), CF(), (if i % 3 == 0 then c("E8C84A") else c("5FB84A")):Lerp(BLACK, i % 4 * 0.05)), at })
	end
	for _, b in ball do
		e:gone(b[1], 1.12)
	end
	for i = 1, 4 do
		e:cue(i * 0.17, function()
			e:burst(V3(r * (1.1 - i * 0.28), 0.5, 0), 3, c("6FC24E"), 12, 0.6)
			e:boom(0.2, "step", 1.3)
		end)
	end
	e:cue(1.12, function()
		e:burst(V3(0, s * 1.3, 0), 22, c("5FB84A"), 24, 0.9)
		e:boom(1, "hatch", 1.3)
	end)
	return function(t: number): ...any
		local x = (r + 7) * (1 - soft(t, 0, 0.8))
		local y = arc(t, 0.8, 1.4) * s * 0.75
		if t < 1.12 then
			local at = CF(x, s / 2 + y, 0) * A(0, pi / 2, 0) * A(-x / s * 2, 0, 0)
			for _, b in ball do
				e:put(b[1], at * b[2])
			end
			return nil
		end
		return CF(0, y, 0), if t < 1.4 then "air" else "joy"
	end
end }

-- Папоротник вырос стеной, расступился, а он там стоял всё это время.
E.moss_shoebill = { time = 2.7, cam = { { 0, 0.1, 0.4, 1.1, 0.4 }, { 1.2, 0, 0.42, 0.95, 0.55 }, { 2, 0.05, 0.42, 0.85, 0.6 } }, play = function(e: any): Move
	local h = e.tall
	local ferns = {}
	for i = 1, 7 do
		local x = (i - 4) * h * 0.22
		ferns[i] = { e:prop("pine_b", h * (0.95 + i % 3 * 0.12), CF(0, -60, 0)), x, -h * (0.42 + i % 2 * 0.14), i }
	end
	for i = 1, 7 do
		e:cue(i * 0.09, function()
			e:boom(0.25, "step", 1.2)
		end)
	end
	e:cue(1.25, function()
		e:boom(0.4, "near", 0.6)
	end)
	e:cue(1.95, function()
		e.rig.anim.want, e.rig.anim.next = "flare", e.rig.anim.t
	end)
	return function(t: number): ...any
		for _, f in ferns do
			local up = pop(t, f[4] * 0.09 - 0.05, f[4] * 0.09 + 0.3)
			local side = if f[2] < 0 or f[4] == 4 then -1 else 1
			local out = soft(t, 1.15, 1.6)
			e:put(f[1], CF(f[2] + side * out * h * 1.05, -h * 1.3 * (1 - up) - h * 1.6 * soft(t, 1.4, 2.1), f[3]) * A(0, f[4], 0) * A(0, 0, -side * out * 0.7))
		end
		return CF(), "idle"
	end
end }

-- Из земли показалась роща, под ней оказалась черепаха.
E.grove_tortoise = { time = 3.4, cam = { { 0, 0.6, 0.6, 0.85, 0.2 }, { 2.2, 0.2, 0.3, 1.05, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, math.max(e.wide, e.long) * 0.5
	local soil = {}
	for i = 1, 16 do
		local a = i / 16 * TAU
		local k = 1.6 + rnd() * 1.6
		soil[i] = { e:shard(V3(k * 1.4, k, k), CF(0, -20, 0), c("7A5636"):Lerp(c("4FA84A"), if i % 3 == 0 then 0.8 else rnd() * 0.2)), a, k }
	end
	local pit = e:disc(w, 0.16, CF(0, 0.08, 0), c("4A3222"))
	for i = 0, 6 do
		e:cue(0.4 + i * 0.3, function()
			e:boom(0.9, "step", 0.55)
			e:burst(polar(rnd() * TAU, w * 0.8), 5, c("8A623E"), 16)
		end)
	end
	return function(t: number): ...any
		local up = soft(t, 0.2, 2.4)
		local pw = w * 2 * soft(t, 0, 0.5) * (1 - soft(t, 2.7, 3.2)) + 0.05
		pit.Size = V3(0.16, pw, pw)
		for _, s in soil do
			e:put(s[1], CF(polar(s[2], w * (0.75 + 0.35 * up), -s[3] + s[3] * 1.4 * soft(t, 0.05, 0.6) - s[3] * 1.6 * soft(t, 2.5, 3.1))) * A(0.4, s[2], up * 0.6))
		end
		return CF(sin(t * 40) * 0.12 * (1 - up), -h * 1.02 * (1 - up), 0) * A(0.1 * (1 - up), 0, 0), if t > 2.5 then "roar" else "idle"
	end
end }

-- Огни зажигаются парами, олень проходит между ними, огни садятся ему на рога.
E.spirit_stag = { time = 4.4, cam = { { 0, 0, 0.3, 1.05, 0.45 }, { 3, 0.12, 0.28, 0.95, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	e.rig.gait = "walk"
	local lamps = {}
	for i = 0, 9 do
		local side, row = if i % 2 == 0 then -1 else 1, math.floor(i / 2)
		local at = V3(side * e.wide * (0.62 + row * 0.03), h * (0.4 + (row % 2) * 0.18), r + 6 - row * (r + 14) / 4)
		local ball = e:ball(V3(2.2, 2.6, 2.2), CF(at), c("4A5A4A"))
		local light = e:glow(at, c("FFE7A0"), 18, 0)
		lamps[i + 1] = { ball, at, light, 0.25 + row * 0.35, e:box(V3(1.3, 0.4, 1.3), CF(at + V3(0, 1.5, 0)), c("5A3A28")) }
		e:cue(0.25 + row * 0.35, function()
			ball.Material, ball.Color, light.Brightness = Enum.Material.Neon, c("FFE08A"), 1.4
			e:boom(0.1, "coin", 0.6 + row * 0.12)
		end)
		e:gone(ball, 3.6)
		e:gone(lamps[i + 1][5], 3.6)
	end
	e:cue(3.6, function()
		e:flash(c("FFE7A0"))
		e:burst(V3(0, h * 0.85, -1), 24, c("FFE08A"), 26, 0.8)
		e:boom(1.4, "egg")
	end)
	return function(t: number, dt: number): ...any
		for i, l in lamps do
			local u = soft(t, 2.9, 3.6)
			local at = l[2]:Lerp(V3((i - 5.5) * 0.5, h * 0.85, -h * 0.1), u) + V3(0, sin(t * 2 + i) * 0.4 + 4 * u * (1 - u) * 5, 0)
			e:put(l[1], CF(at))
			e:put(l[5], CF(at + V3(0, 1.5, 0)))
			l[3].Parent.CFrame = l[1].CFrame
			if u >= 1 then
				l[3].Enabled = false
			end
		end
		if t > 3 then
			return CF(), if t > 3.6 then "roar" else "idle"
		end
		return e:walk(t, dt, { { 0.3, V3(0, -3.2, r + 14) }, { 1.35, V3(0, -3.2, r + 4) }, { 1.65, V3(0, 0, r - 1), 2 }, { 2.95, V3(0, 0, 0) }, { 3, V3(0, 0, 0) } })
	end
end }

---------------------------------------------------------------------------
-- Кристаллы
---------------------------------------------------------------------------
-- Волчком по спирали вниз, осколки кружат следом.
E.crystal_nautilus = { time = 1.9, cam = { { 0, 0.3, 0.9, 1.3, 0.8 }, { 1.3, 0.35, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local bits = {}
	for i = 1, 9 do
		bits[i] = e:shard(V3(0.9, 2, 0.9), CF(), ({ c("8FF0FF"), c("C79BFF"), c("FF9AE6") })[i % 3 + 1], i % 3 == 0)
	end
	e:cue(1.5, function()
		e:boom(0.6, "egg", 1.3)
	end)
	return function(t: number): ...any
		local u = 1 - soft(t, 0, 1.5)
		for i, b in bits do
			local a = i / 9 * TAU + t * 5 + u * 6
			e:put(b, CF(polar(a, e.wide * (0.75 + u * 1.6), 1.2 + u * e.tall * 1.6 * (i / 9) + (1 - u) * 0.4)) * A(0.3, a, t * 3))
		end
		return CF(polar(u * 11 + pi, u * e.R * 0.8, u * e.tall * 1.7)) * A(0, u * 26, 0.35 * u), if u > 0.02 then "run" else "joy", 40
	end
end }

-- Витраж между зверем и камерой. Два удара, и стекло летит на зрителя.
E.prism_mantis = { time = 2.7, cam = { { 0, 0.18, 0.5, 1, 0.5 }, { 1.2, 0.05, 0.45, 0.95, 0.5 }, { 1.5, 0.3, 0.4, 1.1, 0.5 } }, play = function(e: any): Move
	local w, h, z = e.wide * 0.42, e.tall * 0.4, -e.size * 0.95
	-- Витраж: неровные треугольники в светящихся перемычках.
	local glass, dots = {}, {}
	for x = 0, 4 do
		dots[x] = {}
		for y = 0, 3 do
			local free = V3(if x % 4 == 0 then 0 else (rnd() - 0.5) * w * 0.55, if y % 3 == 0 then 0 else (rnd() - 0.5) * h * 0.55, 0)
			dots[x][y] = V3((x - 2) * w, y * h, z) + free
		end
	end
	local HUE = { c("7FE6FF"), c("A58BFF"), c("FF8FE0"), c("6F8CFF"), c("FFE38A"), c("8BFFD0") }
	local rims = {}
	local function rim(a: Vector3, b: Vector3)
		local p = e:box(V3(0.28, 0.28, (b - a).Magnitude + 0.2), CFrame.lookAt((a + b) / 2, b), c("F4F0FF"), true)
		table.insert(rims, { p, CFrame.lookAt((a + b) / 2, b) })
		e:gone(p, 1.3)
	end
	for x = 0, 3 do
		for y = 0, 2 do
			local a, b, d, f = dots[x][y], dots[x + 1][y], dots[x][y + 1], dots[x + 1][y + 1]
			local list = if (x + y) % 2 == 0 then { { a, b, d }, { b, f, d } } else { { a, b, f }, { a, f, d } }
			for k, q in list do
				local mid = (q[1] + q[2] + q[3]) / 3
				for _, half in e:tri(q[1], q[2], q[3], 0.2, HUE[(x * 3 + y * 5 + k * 2) % 6 + 1]) do
					half[1].Transparency = 0.38
					table.insert(glass, { half[1], mid, half[2] })
					e:gone(half[1], 1.3)
				end
			end
			rim(a, b)
			rim(a, d)
			rim(if (x + y) % 2 == 0 then b else a, if (x + y) % 2 == 0 then d else f)
		end
		rim(dots[x][3], dots[x + 1][3])
	end
	for y = 0, 2 do
		rim(dots[4][y], dots[4][y + 1])
	end
	local shine = e:orb("glow", c("FFC8F4"), h * 5)
	e:put(shine, CF(0, h * 1.5, z + 3))
	e:gone(shine, 1.3)
	for _, at in { 0.65, 1.3 } do
		e:cue(at, function()
			e:boom(if at > 1 then 3 else 1.6, if at > 1 then "smash" else "crash", 1.3)
			if at > 1 then
				e:flash(WHITE)
				for _, g in glass do
					for _ = 1, 2 do
						local p = e:shard(V3(w * (0.2 + rnd() * 0.3), h * (0.2 + rnd() * 0.35), 0.25), CF(g[2] + V3(rnd() - 0.5, rnd() - 0.5, 0) * w) * A(0, 0, rnd() * 6), g[1].Color, true)
						e:toss(p, V3(g[2].X * 3 + rnd() * 10 - 5, 6 + rnd() * 26, -14 - rnd() * 26))
					end
				end
			end
		end)
	end
	return function(t: number, dt: number): ...any
		for _, g in glass do
			local k = if t > 0.65 then math.exp(-(t - 0.65) * 4) else 0
			if g[1].Parent then
				e:put(g[1], CF(0, 0, -k * 1.2 * (1 + sin(t * 50 + g[2].X))) * g[3])
			end
		end
		for _, g in rims do
			if g[1].Parent then
				e:put(g[1], CF(0, 0, if t > 0.65 then -math.exp(-(t - 0.65) * 4) * 1.2 * (1 + sin(t * 50)) else 0) * g[2])
			end
		end
		local z0 = e.R
		local at, _, speed = e:walk(t, dt, { { 0, V3(0, 0, z0) }, { 0.6, V3(0, 0, 0) }, { 0.95, V3(0, 0, 4) }, { 1.25, V3(0, 0, -1) }, { 1.5, V3(0, 0, 0) } })
		-- Отступает лицом к стеклу.
		return CF(at.Position), if t > 1.3 then "roar" else "run", if t > 1.3 then 0 else math.max(speed, 20)
	end
end }

-- Парус режет помост, как плавник, потом зверь выпрыгивает.
E.crystal_dimetrodon = { time = 3.4, cam = { { 0, 0.2, 0.7, 1.05, 0.2 }, { 1.9, 0.1, 0.5, 0.95, 0.25 }, { 2.3, 0.4, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local r, s = e.R, e.size
	local dive = V3(0, -s * 0.98, 0)
	local path: { any } = { { 0, V3(r * 0.45, 0, r * 0.35) + dive * 1.7 }, { 0.2, V3(r * 0.25, 0, r * 0.35) + dive }, { 0.75, V3(-r * 0.42, 0, r * 0.2) + dive }, { 1.3, V3(r * 0.36, 0, r * 0.05) + dive }, { 1.9, V3(-r * 0.2, 0, r * 0.25) + dive }, { 2.1, V3(0, 0, r * 0.2) + dive }, { 2.5, V3(0, 0, 0), s * 0.9 } }
	local last = 0
	e:cue(2.12, function()
		e:burst(V3(0, 0, 2), 24, c("B79BFF"), 28, 1.3)
		e:boom(2, "smash", 1.1)
	end)
	e:cue(2.5, function()
		e:boom(2, "land", 0.7)
	end)
	e:wave(2.5, c("C9A8FF"), r * 1.2)
	return function(t: number, dt: number): ...any
		local at, mood, speed = e:walk(t, dt, path)
		if t < 2.1 and t - last > 0.05 then
			-- Борозда светится и гаснет.
			last = t
			local p = at.Position
			local cut = e:box(V3(0.8, 0.14, 2.6), CF(p.X, 0.09, p.Z) * at.Rotation, c("8FF0FF"), true)
			e:live(function(now: number)
				cut.Transparency = ramp(now, t + 0.5, t + 1.1)
			end)
			e:burst(V3(p.X, 0, p.Z), 1, c("D8C6FF"), 14, 0.8)
		end
		return at, if t > 2.55 then "roar" else mood, speed
	end
end }

-- Кристальный бутон вырос, трижды мигнул и лопнул, дракон раскрутился вверх.
E.crystal_dragon = { time = 4.3, cam = { { 0, 0.6, 0.5, 1.15, 0.45 }, { 1.9, 0.2, 0.35, 1, 0.5 }, { 2.4, 0.4, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall * 1.05, e.wide * 0.34
	local tint = { c("8FE8FF"), c("B79BFF"), c("FF9AE6") }
	local spikes = {}
	for i = 1, 7 do
		local high = if i == 7 then h * 1.15 else h * (0.72 + i % 3 * 0.12)
		spikes[i] = { e:prop("crystal_a", high, CF()), i / 6 * TAU, if i == 7 then 0 else r, high }
		e:gone(spikes[i][1], 2.2)
	end
	local core = e:ball(Vector3.one, CF(0, h * 0.4, 0), WHITE, true)
	e:gone(core, 2.2)
	local light = e:glow(V3(0, h * 0.4, 0), c("C9A8FF"), 40, 0)
	for i = 1, 3 do
		e:cue(0.7 + i * 0.4, function()
			e:boom(0.6 + i * 0.4, "crack", 0.6 + i * 0.15)
		end)
	end
	e:cue(2.2, function()
		e:boom(3.6, "smash", 1.2)
		e:flash(c("D8C6FF"))
		for i = 1, 40 do
			local at = polar(i * 2.4, r * (0.6 + rnd()), rnd() * h)
			e:toss(e:shard(V3(1.4, 2 + rnd() * 3, 1.4), CF(at) * A(rnd() * 6, 0, rnd() * 6), tint[i % 3 + 1]:Lerp(WHITE, rnd() * 0.4), i % 5 == 0), V3(at.X * 4, 10 + rnd() * 26, at.Z * 4))
		end
	end)
	e:wave(2.2, c("E6D8FF"), e.R * 1.3)
	return function(t: number): ...any
		local beat = 0
		for i = 1, 3 do
			local d = t - 0.7 - i * 0.4
			beat += if d > 0 then math.exp(-d * 6) else 0
		end
		if core.Parent then
			core.Size = Vector3.one * r * (0.9 + beat * 2)
		end
		light.Brightness = if t < 2.2 then 0.6 + beat * 2 else 0
		for i, s in spikes do
			if s[1].Parent then
				local up = pop(t, i * 0.07, i * 0.07 + 0.5)
				e:put(s[1], A(0, s[2], 0) * CF(0, -s[4] * (1 - up), s[3] * (1 + beat * 0.12)) * A(if i == 7 then 0 else -0.2 - beat * 0.05, i * 1.3, 0))
			end
		end
		if t < 2.2 then
			return nil
		end
		local u = 1 - soft(t, 2.2, 3.3)
		return CF(0, -e.tall * 0.5 * u + arc(t, 2.2, 3.3) * e.tall * 0.25, 0) * A(0, u * TAU * 1.75, 0), if t > 3.3 then "roar" else "run", 50
	end
end }

---------------------------------------------------------------------------
-- Пустыня
---------------------------------------------------------------------------
-- Холмик песка дрожит, из него выскакивает колючка.
E.sand_moloch = { far = 1.12, time = 1.8, cam = { { 0, 0.35, 0.8, 1.1, 0.3 }, { 1.2, 0.4, 0.5, 1.05, 0.5 } }, play = function(e: any): Move
	local s = e.size
	local hill = e:ball(V3(s * 2.4, s * 1.5, s * 2.4), CF(), c("F2C46A"))
	local low = e:ball(V3(s * 3.4, s * 0.7, s * 3.2), CF(), c("E0A84E"))
	e:cue(0.95, function()
		e:burst(V3(0, s * 0.5, 0), 26, c("F2C46A"), 22, 1)
		e:boom(1.3, "smash", 1.4)
	end)
	for i = 1, 3 do
		e:cue(i * 0.24, function()
			e:burst(V3(0, s * 0.7, 0), 3, c("F2C46A"), 9, 0.6)
			e:boom(0.4, "step", 1)
		end)
	end
	return function(t: number): ...any
		local q = 1 - soft(t, 0.95, 1.15)
		local w = 1 + 0.09 * sin(t * 42) * ramp(t, 0.1, 0.9)
		hill.Size = V3(s * 2.4 / w, s * 1.5 * w * q + 0.05, s * 2.4 / w)
		local rest = 1 - soft(t, 1.2, 1.7)
		low.Size = V3(s * 3.4 * rest, s * 0.7 * (0.25 + 0.75 * q) * rest, s * 3.2 * rest) + Vector3.one * 0.05
		return CF(0, -s * 1.4 * (1 - ramp(t, 0.95, 1.08)) + arc(t, 1, 1.45) * s * 0.6, 0) * A(0, (1 - soft(t, 1, 1.4)) * TAU, 0), if t < 1.45 then "air" else "joy"
	end
end }

-- По помосту ползёт змея. Птица падает на неё ногами вперёд.
E.dune_secretary = { time = 2.6, cam = { { 0, 0.5, 0.35, 0.62, 0.08 }, { 0.95, 0.45, 0.3, 0.66, 0.1 }, { 1.4, 0.25, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local green, sand = c("3E8F4A"), c("E6D24A")
	local snake = {}
	for i = 1, 20 do
		local k = if i == 1 then 1.7 else 1.3 - i * 0.045
		snake[i] = e:ball(V3(k, k * 0.8, 1.7), CF(), if i % 4 < 2 then green else sand)
	end
	local tongue = e:box(V3(0.14, 0.1, 1.2), CF(), c("F0415E"), true)
	local eyes = { e:ball(Vector3.one * 0.42, CF(), BLACK), e:ball(Vector3.one * 0.42, CF(), BLACK) }
	e:cue(1.2, function()
		e:boom(2, "land", 1.1)
		e:burst(V3(0, 0.4, 0), 18, c("F2C46A"), 24, 0.9)
	end)
	e:wave(1.2, c("FFE6A8"), e.R)
	for i = 1, 2 do
		e:cue(1.35 + i * 0.25, function()
			e:boom(0.8, "step", 1)
		end)
	end
	return function(t: number, dt: number): ...any
		-- После удара змея удирает с помоста во весь ход.
		local run = t * 8 - 4 + 46 * math.max(0, t - 1.2)
		for i, p in snake do
			local s = run - i * 0.72
			local at = CF(s, (if s > e.R then -2.4 else 0) + 0.5, sin(s * 0.75) * 1.5 - 1.5) * A(0, -pi / 2 - 0.85 * cos(s * 0.75), 0)
			e:put(p, at)
			if i == 1 then
				e:put(tongue, at * CF(0, -0.1, -1.2 - 0.4 * sin(t * 22)))
				e:put(eyes[1], at * CF(0.5, 0.45, -0.35))
				e:put(eyes[2], at * CF(-0.5, 0.45, -0.35))
			end
		end
		if t < 0.85 then
			return nil
		end
		return CF(0, e.tall * 2.6 * (1 - ramp(t, 0.85, 1.2) ^ 1.6), 0), if t < 1.2 then "air" elseif t > 1.7 then "joy" else "idle"
	end
end }

-- Песчаный смерч раскручивается шире и отпускает зверя.
E.dune_ammit = { time = 3.4, cam = { { 0, 0.5, 0.5, 1.15, 0.5 }, { 1.9, 0.1, 0.4, 1, 0.55 }, { 2.4, 0.35, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, math.max(e.wide, e.long) * 0.34
	local pit = e:prop("desert_s", 0.9, CF(0, 0, 0))
	local whirl = {}
	for i = 1, 90 do
		local y = (i / 90) ^ 0.8
		local k = 1.6 + y * 2.2
		whirl[i] = { e:shard(V3(k * 1.7, k * 0.7, k * 0.6), CF(), c("F0C06A"):Lerp(c("B97A34"), rnd() * 0.7)), y, i * 2.4, 0.8 + rnd() * 0.4 }
		e:gone(whirl[i][1], 2.4)
	end
	for i = 0, 5 do
		e:cue(i * 0.35, function()
			e:boom(0.5 + i * 0.15, "near", 0.5 + i * 0.06)
		end)
	end
	e:cue(2.05, function()
		e:boom(2.6, "smash", 0.8)
	end)
	return function(t: number): ...any
		local open, up = soft(t, 1.95, 2.4), soft(t, 0, 0.6)
		e:put(pit, CF(0, 0.1 - open * 2, 0) * A(0, -t * 7, 0))
		for _, p in whirl do
			if p[1].Parent then
				local a = p[3] + t * (9 - p[2] * 3)
				e:put(p[1], CF(polar(a, w * (0.55 + p[2] * 1.1) * p[4] * (1 + open * 3), p[2] * h * 1.3 * up + open * 4)) * A(0, a, 0.25))
				p[1].Transparency = open
			end
		end
		return CF(0, -h * 1.5 * (1 - soft(t, 0.9, 1.9)), 0) * A(0, (1 - soft(t, 1, 2.4)) * -14, 0), if t > 2.4 then "roar" else "idle"
	end
end }

-- Солнце всходит из-за бархана, на гребне лев.
E.sun_lion = { time = 4.4, hero = 0.08, cam = { { 0, 0, 0.22, 1.2, 0.55 }, { 2.4, 0, 0.2, 1.05, 0.7 }, { 3.2, 0.04, 0.25, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local back = r + 12
	-- Солнце из мягкого света: жар, ореол и блик, который вспыхивает на рыке.
	local halo = e:orb("glow", c("FF9A3C"), h * 3.4)
	local sun = e:orb("glow", c("FFE9A0"), h * 1.7)
	local flare = e:orb("star", c("FFF6D0"), 1)
	local dune = e:ball(V3(r * 3.4, h * 1.1, r * 1.5), CF(0, -1, r * 0.95), c("E0A650"))
	e:ball(V3(r * 2, h * 0.6, r), CF(r * 1.3, -1, r * 0.8), c("CF9040"))
	e:ball(V3(r * 1.8, h * 0.5, r), CF(-r * 1.4, -1, r * 0.75), c("CF9040"))
	e:cue(3, function()
		e:boom(2.4, "land", 0.7)
		e:burst(V3(0, 0, 0), 14, c("F2C46A"), 22)
	end)
	e:wave(3, c("FFE6A8"), r * 1.2)
	return function(t: number, dt: number): ...any
		local y = -h * 0.45 + h * soft(t, 0, 1.7)
		local at = CF(0, y, back)
		e:put(sun, at)
		e:put(halo, at * CF(0, 0, 2))
		e:put(flare, at * CF(0, 0, -2))
		local out = h * (1.2 + 3.4 * pop(t, 3, 3.5) + 0.25 * sin(t * 2))
		flare.Art.Size = UDim2.fromScale(out, out)
		-- Прыгнул: бархан оседает и уходит назад, задние лапы на виду.
		local sink = soft(t, 2.9, 3.7)
		e:put(dune, CF(0, -1 - h * 0.8 * sink, r * (0.95 + 0.75 * sink)))
		local top = h * 0.55 - 1.4
		local p, mood, speed = e:walk(t, dt, { { 0.8, V3(0, -h * 0.5, r * 1.5) }, { 2, V3(0, top, r * 0.95) }, { 2.45, V3(0, top, r * 0.95) }, { 3, V3(0, 0, 0), h * 0.35 } })
		if t < 0.8 then
			return nil
		end
		return p * A(0, 0.36 * soft(t, 3.1, 3.9), 0), if t > 3 then "roar" else mood, speed
	end
end }

---------------------------------------------------------------------------
-- Сладости
---------------------------------------------------------------------------
-- Качается вниз, как лист, вокруг сыплется драже.
E.candy_glaucus = { time = 1.9, cam = { { 0, 0.1, 0.9, 1.4, 1 }, { 1.4, 0.3, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local drops = {}
	local col = { c("FF7FBF"), c("7FE3FF"), c("FFF27A"), c("B79BFF"), c("8FE86A") }
	for i = 1, 26 do
		drops[i] = { e:ball(Vector3.one * (0.9 + rnd() * 0.7), CF(0, -20, 0), col[i % 5 + 1]), polar(rnd() * TAU, e.R * (0.25 + rnd() * 0.7)), rnd() * 1.1 }
	end
	return function(t: number): ...any
		for _, d in drops do
			local u = (t - d[3]) / 0.5
			local y = if u < 1 then e.tall * 2.6 * (1 - math.max(0, u) ^ 2) else math.abs(sin((u - 1) * 3)) * 2 * math.exp(-(u - 1) * 1.6)
			e:put(d[1], CF(d[2] + V3(0, 0.5 + y, 0)))
		end
		local u = 1 - soft(t, 0, 1.6)
		local swing = sin(t * 5.6) * math.min(1, u * 1.6)
		return CF(swing * e.R * 0.55, u * e.tall * 1.9 + math.abs(swing) * 1.5, 0) * A(0, u * -1.2, -cos(t * 5.6) * 0.5 * math.min(1, u * 1.6)), if t > 1.6 then "joy" else "run", 25
	end
end }

-- Спит на облаке сахарной ваты. Облако садится, лопается, зверь просыпается на лету.
E.candy_baku = { time = 3, cam = { { 0, 0.3, 1, 1.3, 1 }, { 1.2, 0.2, 0.7, 0.85, 0.75 }, { 2, 0.3, 0.4, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size, e.size * 0.75
	local puffs = {}
	for i = 1, 24 do
		-- Нижний ряд широкий, верхний поуже, в середине подушка под зверем.
		local low = i <= 14
		local k = if i == 24 then 1.5 else 0.5 + i * 7 % 5 * 0.07
		local at = if i == 24 then V3(0, top * 0.42, 0) else polar(i / (if low then 14 else 9) * TAU, s * (if low then 0.95 else 0.62), if low then top * 0.36 else top * 0.74)
		puffs[i] = { e:ball(V3(s * k, s * k * 0.86, s * k), CF(), ({ c("FFB3DC"), WHITE, c("FFD1EC") })[i % 3 + 1]), at, i }
		e:gone(puffs[i][1], 1.95)
	end
	e:cue(1.95, function()
		e:boom(0.9, "hatch", 1.2)
		for _, p in puffs do
			e:burst(p[2], 2, p[1].Color, 18, 1.4)
		end
	end)
	e:cue(2.2, function()
		e:boom(0.9, "land", 1)
	end)
	return function(t: number): ...any
		local y = e.tall * 1.7 * (1 - soft(t, 0, 1.2))
		for _, p in puffs do
			if p[1].Parent then
				local k = 1 + 0.1 * arc(t, 1.15, 1.45) + 0.03 * sin(t * 3 + p[3])
				e:put(p[1], CF(p[2] * k + V3(0, y - 0.8 * arc(t, 1.15, 1.45), 0)))
			end
		end
		e.rig.anim.awake = soft(t, 1.4, 1.7)
		local fall = ramp(t, 1.95, 2.2)
		return CF(0, y + top * 1.05 * (1 - fall * fall), 0) * A(0, 0.7 * (1 - soft(t, 1.95, 2.3)), 0), if t < 1.95 then "sleep" elseif t < 2.2 then "air" else "joy"
	end
end }

-- Карусель: конёк делает круг и сходит с неё.
E.candy_hippocampus = { time = 3.6, cam = { { 0, 0.3, 0.45, 1.35, 0.55 }, { 2.3, 0.2, 0.4, 1.2, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall * 1.25, e.R * 0.62
	local parts = {}
	local function add(p: any, at: CFrame)
		table.insert(parts, { p, at })
	end
	for i = 0, 9 do
		add(e:disc(1.1, h / 10, CF(), if i % 2 == 0 then c("FF5FA8") else WHITE), CF(0, h * (i + 0.5) / 10, 0))
	end
	add(e:disc(r + 4, 0.7, CF(), c("FFE07A")), CF(0, 0.35, 0))
	add(e:disc(r + 5, 1, CF(), c("FF6FB5")), CF(0, h, 0))
	add(e:disc(r * 0.72, 1.4, CF(), WHITE), CF(0, h + 1.1, 0))
	add(e:disc(r * 0.36, 1.8, CF(), c("FF6FB5")), CF(0, h + 2.6, 0))
	for i = 1, 12 do
		add(e:ball(Vector3.one * 1.5, CF(), if i % 2 == 0 then c("FFF27A") else c("7FE3FF"), true), CF(polar(i / 12 * TAU, r + 5, h - 0.4)))
	end
	for i = 1, 3 do
		local a = i / 3 * TAU
		add(e:disc(0.35, h, CF(), WHITE), CF(polar(a, r, h / 2)))
		if i < 3 then
			add(e:prop("candy_r", e.size * 0.42, CF()), CF(polar(a, r, h * 0.3)) * A(0, a, 0))
		end
	end
	for i = 0, 5 do
		e:cue(i * 0.36, function()
			e:boom(0, "coin", 0.7 + (i % 3) * 0.16)
		end)
	end
	e:cue(2.35, function()
		e:boom(1, "land", 0.8)
	end)
	return function(t: number): ...any
		local spin = t * 3 - 0.5 * soft(t, 1.6, 2.4)
		local sink = soft(t, 2.3, 2.9)
		for _, p in parts do
			e:put(p[1], CF(0, -(h + 8) * sink, 0) * A(0, spin, 0) * p[2])
		end
		local u = soft(t, 2.2, 2.9)
		local at = A(0, spin, 0) * CF(0, 0.7 + 1.4 * (1 + sin(t * 5)) * (1 - u), r * (1 - u)) * A(0, -pi / 2 * (1 - u), 0)
		if u > 0 then
			at = at:Lerp(CF(0, arc(t, 2.2, 2.9) * 2, 0), u)
		end
		return at, if u >= 1 then "roar" else "run", 24
	end
end }

-- Озеро сиропа: сначала карамельные щупальца по краю, удар, и поднимается сам.
E.candy_kraken = { time = 4.6, cam = { { 0, 0.4, 0.55, 1.15, 0.35 }, { 2, 0.15, 0.4, 1, 0.4 }, { 2.7, 0.35, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, r = e.tall, e.R * 0.88
	local pool = e:disc(r, 0.2, CF(0, 0.12, 0), c("E8559F"), true)
	local shine = e:disc(r * 0.6, 0.22, CF(0, 0.14, 0), c("FF8AC4"), true)
	local arms: { any } = {}
	for i = 1, 7 do
		local segs = {}
		for k = 1, 11 do
			local w = 3.4 - k * 0.24
			segs[k] = e:disc(w / 2, h * 0.1, CF(0, -40, 0), if k % 2 == 0 then WHITE else c("E23B5E"))
		end
		arms[i] = { segs, (i - 0.5) / 7 * TAU, 0.15 + i * 0.2 }
		e:cue(arms[i][3], function()
			e:burst(polar(arms[i][2], r * 0.8), 7, c("FF7FBF"), 18)
			e:boom(0.6, "land", 0.8 + i * 0.06)
		end)
	end
	e:cue(2.25, function()
		e:boom(3, "smash", 0.7)
		for _, a in arms do
			e:burst(polar(a[2], r * 1.1), 6, c("FF9AD5"), 24, 1.2)
		end
	end)
	e:cue(2.6, function()
		e:burst(V3(0, 0, 0), 26, c("FF7FBF"), 34, 1.3)
		e:boom(2, "zone", 0.8)
	end)
	return function(t: number): ...any
		local close = 1 - soft(t, 3.4, 4)
		pool.Size, shine.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.2 + 0.1 * sin(t * 6)) * close, r * (1.2 + 0.1 * sin(t * 6)) * close)
		for i, a in arms do
			-- Дуга щупальца: изгиб внутрь, на ударе хлещет наружу.
			local up = pop(t, a[3], a[3] + 0.45) * (1 - soft(t, 2.7, 3.3))
			local slap = soft(t, 1.85, 2.02) * -1 + soft(t, 2.02, 2.25) * 2
			local bend = 0.1 + 0.05 * sin(t * 3 + i) - slap * 0.11
			local at = A(0, a[2], 0) * CF(0, -h * 1.15 * (1 - up), r * 0.8)
			for _, p in a[1] do
				at *= A(-bend, 0, 0) * CF(0, h * 0.088, 0)
				e:put(p, at)
			end
		end
		return CF(0, -h * 1.15 * (1 - soft(t, 2.5, 3.5)) + arc(t, 2.9, 3.8) * h * 0.12, 0) * A(0, 1.4 * (1 - soft(t, 2.5, 3.6)), 0), if t > 3.5 then "roar" else "run", 20
	end
end }

---------------------------------------------------------------------------
-- Лава
---------------------------------------------------------------------------
-- Висит вниз головой на лиане, моргает, кувыркается на пол.
E.ember_tarsier = { time = 2.1, cam = { { 0, 0.1, 0.9, 1.25, 0.95 }, { 1, 0.15, 0.9, 1.1, 0.92 }, { 1.5, 0.35, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size, e.tall * 1.45
	local vine = e:box(V3(0.4, 40, 0.4), CF(), c("5A3A2A"))
	local leaf = {}
	for i = 1, 5 do
		leaf[i] = e:shard(V3(1.5, 0.25, 0.8), CF(), c("FF7A2E"), true)
	end
	e:cue(1.5, function()
		e:boom(0.9, "land", 1.3)
		e:burst(V3(0, 0, 0), 12, c("FF8A3D"), 18, 0.8)
	end)
	return function(t: number): ...any
		local sway = sin(t * 4.2) * 0.22 * (1 - soft(t, 0.9, 1.2))
		local drop = soft(t, 0, 0.35)
		local up = 24 * soft(t, 1.2, 1.7)
		local hook = CF(0, top + 40, 0) * A(0, 0, sway)
		e:put(vine, hook * CF(0, -20 + up + 26 * (1 - drop), 0))
		for i, p in leaf do
			e:put(p, hook * CF(0.7 * (if i % 2 == 0 then 1 else -1), -39 + i * 4 + up + 26 * (1 - drop), 0) * A(0, 0, 0.5))
		end
		local u = ramp(t, 1.15, 1.5)
		if u <= 0 then
			return hook * CF(0, -40 + 26 * (1 - drop), 0) * A(0, 0, pi), "idle"
		end
		return about(V3(0, (top - s) * (1 - u * u), 0), A(-pi * (1 - soft(t, 1.15, 1.45)), 0, 0) * A(0, pi * (1 - soft(t, 1.15, 1.45)), 0), s * 0.5), if u < 1 then "air" else "joy"
	end
end }

-- Несётся издалека прямо на камеру и тормозит в шаге от неё, за ним горит дорога.
E.lava_babirusa = { time = 2.7, cam = { { 0, 0.05, 0.35, 1.05, 0.45 }, { 1.6, 0.05, 0.3, 1.05, 0.5 } }, play = function(e: any): Move
	local r = e.R
	local path: { any } = { { 0, V3(-6, -3, 120) }, { 0.95, V3(0, -3, r + 8) }, { 1.2, V3(0, 0, r * 0.5), 3 }, { 1.55, V3(0, 0, -r * 0.55) }, { 1.8, V3(0, 0, -r * 0.55) }, { 2.2, V3(0, 0, 0), 2.5 } }
	local last, n = V3(0, 0, 999), 0
	e:cue(1.2, function()
		e:boom(1.4, "land", 0.8)
	end)
	e:cue(1.5, function()
		e:boom(2.4, "crash", 0.9)
		e:burst(V3(0, 0.5, -r * 0.6), 22, c("FF7A2E"), 26, 0.9)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = e:walk(t, dt, path)
		local p = at.Position
		if t < 1.55 and (p - last).Magnitude > 4 then
			last = p
			local fire = e:box(V3(3.2, 0.3, 4.4), CF(p.X, if p.Z > r then -2.7 else 0.12, p.Z) * A(0, rnd() - 0.5, 0), if rnd() < 0.5 then c("FF6A1F") else c("FFB02E"), true)
			local tongue = e:shard(V3(1.2, 4, 1.2), CF(), if n % 3 == 0 then c("FFD05A") else c("FF8A2E"), true)
			n += 1
			local side = (if n % 2 == 0 then -1 else 1) * (2.2 + rnd() * 1.6)
			e:live(function(now: number)
				local u = 1 - ramp(now, t + 0.4, t + 1.3)
				fire.Size = V3(6.4 * u + 0.05, 0.3, 4.4 * u + 0.05)
				local high = (e.tall * 0.42 + sin(now * 20 + p.Z) * 1.4) * u * ramp(now, t, t + 0.15)
				tongue.Size = V3(1.2 * u + 0.05, high + 0.05, 1.2 * u + 0.05)
				e:put(tongue, CF(p.X + side, (if p.Z > r then -2.7 else 0) + high / 2, p.Z) * A(0, now * 3, 0))
			end)
		end
		if t > 1.55 and t < 2.2 then
			-- Пятится, не отворачиваясь.
			return CF(p) * A(if t < 1.8 then -0.12 * arc(t, 1.55, 1.8) else 0, 0, 0), if t < 1.8 then "idle" else "air", 0
		end
		return at, if t > 2.2 then "roar" else mood, speed
	end
end }

-- Три росчерка когтей по базальтовой стене, стена разваливается.
E.magma_therizino = { time = 3.6, cam = { { 0, 0.2, 0.45, 1.05, 0.5 }, { 1.5, 0.05, 0.4, 0.95, 0.5 }, { 2.1, 0.35, 0.28, 1.1, 0.5 } }, play = function(e: any): Move
	local h, w, z = e.tall * 1.12, e.wide * 1.25, -e.size * 0.62
	local cols = {}
	for i = 1, 8 do
		local k = w / 8
		local high = h * (0.86 + (i * 5 % 4) * 0.06)
		cols[i] = { e:box(V3(k * 1.05, high, k * 1.3), CF(), c("4E434F"):Lerp(BLACK, i % 3 * 0.12)), e:box(V3(k * 0.95, 0.5, k * 1.1), CF(), c("7A6672")), (i - 4.5) * k, high }
	end
	for i, at in { 0.5, 0.95, 1.4 } do
		local lean = if i == 2 then -0.75 else 0.75
		e:cue(at, function()
			e:boom(1.2 + i * 0.4, "crash", 1.5 - i * 0.15)
			for k = -1, 1 do
				local at = CF(k * w * 0.13 + (i - 2) * w * 0.1, h * 0.5, z - w * 0.09) * A(0, 0, lean)
				for j = -2, 2 do
					local mark = e:box(V3(0.95 - math.abs(j) * 0.32, h * 0.22, 0.5), at * CF(-j * j * h * 0.018, j * h * 0.19, 0) * A(0, 0, j * 0.19), if i == 3 then c("FFF0B0") else c("FF7A2E"), true)
					e:gone(mark, 1.85)
				end
			end
			e:burst(V3((i - 2) * 3, h * 0.6, z - 2), 10, c("FF8A3D"), 22, 0.6)
		end)
	end
	e:cue(1.85, function()
		e:boom(3, "smash", 0.65)
		e:burst(V3(0, h * 0.5, z), 26, c("5A4A56"), 26, 1.6)
	end)
	return function(t: number): ...any
		for i, p in cols do
			local side = if i <= 4 then -1 else 1
			local u = ramp(t, 1.8 + math.abs(i - 4.5) * 0.05, 2.5) ^ 1.7
			local lift = soft(t, 2.5, 3.1)
			local at = CF(p[3] + side * u * w * 0.2, -lift * 6, z) * A(0, 0, -side * u * 1.5) * A(0, i * 0.4 * u, 0)
			e:put(p[1], at * CF(0, p[4] / 2, 0))
			e:put(p[2], at * CF(0, p[4] + 0.2, 0))
		end
		return CF(0, 0, 3 * (1 - soft(t, 1.9, 2.4))), if t > 1.95 then "roar" else "idle"
	end
end }

-- Тень растёт на полу, дракон падает сверху, помост трескается, вокруг встаёт огонь.
E.inferno_dragon = { time = 4.6, cam = { { 0, 0.3, 0.8, 0.8, 0.05 }, { 1.2, 0.2, 0.7, 0.9, 0.2 }, { 1.45, 0.1, 0.12, 1.05, 0.75 }, { 2.6, 0.4, 0.2, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local shade = e:disc(1, 0.12, CF(0, 0.1, 0), c("2A1414"))
	local HIT = 1.6
	local fires = {}
	for i = 1, 14 do
		fires[i] = e:prop("lava_bit2", h * (0.24 + i * 5 % 4 * 0.05), CF())
	end
	local cracks = {}
	for i = 1, 9 do
		local a = i / 9 * TAU + rnd() * 0.3
		for k = 1, 3 do
			cracks[#cracks + 1] = { e:box(V3(0.7 - k * 0.14, 0.14, r * 0.3), CF(0, -20, 0), c("FFB02E"), true), CF(polar(a + (k % 2) * 0.12, r * (k * 0.29 - 0.08), 0.1)) * A(0, a + (k % 2 - 0.5) * 0.6, 0) }
		end
	end
	local light = e:glow(V3(0, h * 0.3, -r * 0.6), c("FF7A2E"), 50, 0)
	e:cue(0.9, function()
		e:boom(0.5, "wild", 0.6)
	end)
	e:cue(HIT, function()
		e:boom(5, "crash", 0.6)
		e:flash(c("FFB02E"))
		e:burst(V3(0, 0, 0), 30, c("8A4A3A"), 36, 1.5)
	end)
	e:wave(HIT, c("FFD27A"), r * 1.5)
	return function(t: number): ...any
		local s = r * 0.8 * soft(t, 0, HIT) * (1 - soft(t, HIT, HIT + 0.3))
		shade.Size = V3(0.12, s * 2 + 0.05, s * 1.5 + 0.05)
		light.Brightness = 3 * arc(t, HIT, 4.2)
		for _, k in cracks do
			if t >= HIT then
				e:put(k[1], k[2])
			end
		end
		for i, f in fires do
			local a = i / 14 * TAU
			local begin = HIT + 0.12 + (i % 7) * 0.05
			local u = pop(t, begin, begin + 0.3) * (1 - soft(t, 3.1 + i % 3 * 0.15, 3.8))
			e:put(f, CF(polar(a, r * 0.98, -h * 0.6 * (1 - u) + 0.5 * sin(t * 19 + i * 2))) * A(0.12 * sin(t * 13 + i), a + t * 1.5, 0.12 * sin(t * 17 + i * 3)))
		end
		if t < HIT - 0.55 then
			return nil
		end
		local u = ramp(t, HIT - 0.55, HIT)
		return about(V3(0, h * 2.6 * (1 - u ^ 1.5), r * 1.5 * (1 - u)), A(-1.1 * (1 - soft(u, 0.6, 1)), 0, 0), h * 0.3), if t < HIT then "air" elseif t < HIT + 0.35 then "idle" else "roar"
	end
end }

---------------------------------------------------------------------------
-- Грибной лес
---------------------------------------------------------------------------
-- Кто-то роет под полом зигзагом, над ходом лезут грибы, в конце вылезает сам.
E.shroom_armadillo = { time = 2.1, cam = { { 0, 0.3, 1, 1.3, 0.1 }, { 1.3, 0.3, 0.6, 1.1, 0.4 } }, play = function(e: any): Move
	local s, r = e.size, e.R
	local pts = { V3(r * 0.95, 0, r * 0.4), V3(-r * 0.6, 0, r * 0.25), V3(r * 0.45, 0, -r * 0.35), V3(0, 0, 0) }
	local mound = e:ball(V3(s * 1.5, s * 0.9, s * 1.5), CF(), c("5A4638"))
	local last, n = V3(0, 0, 99), 0
	e:cue(1.35, function()
		e:burst(V3(0, 0.5, 0), 24, c("6A5242"), 24, 1.1)
		e:boom(1.4, "smash", 1.3)
	end)
	return function(t: number): ...any
		local u = ramp(t, 0, 1.25) * 3
		local i = math.min(3, math.floor(u) + 1)
		local p = pts[i]:Lerp(pts[i + 1], u - i + 1)
		mound.Size = V3(s * 1.5, s * 0.9 * (1 + 0.15 * sin(t * 40)), s * 1.5) * (1 - soft(t, 1.35, 1.5)) + Vector3.one * 0.05
		e:put(mound, CF(p))
		if t < 1.2 and (p - last).Magnitude > 2.6 then
			last = p
			n += 1
			e:ball(V3(s * 0.8, s * 0.35, s * 0.8), CF(p), c("4A3A30"))
			e:burst(p, 2, c("6A5242"), 12, 0.7)
			if n % 2 == 0 then
				local cap = e:prop(if n % 4 == 0 then "shroom_bit1" else "shroom_bit2", s * 0.6, CF(p + V3(0, -5, 0)))
				e:live(function(now: number)
					e:put(cap, CF(p + V3(0, -s * 0.7 * (1 - pop(now, t + 0.1, t + 0.4)), 0)))
				end)
			end
		end
		if t < 1.3 then
			return nil
		end
		return CF(0, -s * (1 - ramp(t, 1.3, 1.42)) + arc(t, 1.35, 1.75) * s * 0.9, 0), if t < 1.75 then "air" else "joy"
	end
end }

-- Тёмная завеса, в ней плывёт один огонёк. Потом из темноты вылетает пасть.
E.toxic_angler = { far = 1.08, time = 2.9, cam = { { 0, 0, 0.5, 1, 0.5 }, { 1.4, 0, 0.45, 0.8, 0.5 }, { 1.75, 0.05, 0.4, 1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local z = -r - 7
	local veil = e:box(V3(230, 260, 1), CF(0, 60, z), e.dark, true)
	veil.Transparency = 0.12
	e:mood(0.1, 0.97, 1.5)
	local lamp = e:ball(Vector3.one * 1.6, CF(), c("C8FF5A"), true)
	local ring = e:ball(Vector3.one * 2.6, CF(), c("6FD84A"), true)
	ring.Transparency = 0.6
	e:gone(veil, 1.5)
	e:gone(lamp, 1.5)
	e:gone(ring, 1.5)
	for i = 0, 2 do
		e:cue(0.15 + i * 0.42, function()
			e:boom(0, "near", 0.5 + i * 0.1)
		end)
	end
	e:cue(1.5, function()
		e:boom(3, "roar", 1.5)
		e:flash(c("B8FF3D"))
	end)
	return function(t: number): ...any
		local k = 0.5 + 0.5 * soft(t, 0, 1.3)
		local at = CF(sin(t * 2.6) * r * 0.55 * (1 - soft(t, 1, 1.4)), h * (0.62 + 0.1 * sin(t * 3.4)), z - 1.5)
		if lamp.Parent then
			lamp.Size, ring.Size = Vector3.one * 1.7 * k * (1 + 0.12 * sin(t * 11)), Vector3.one * 3.2 * k * (1 + 0.1 * sin(t * 7))
			e:put(lamp, at)
			e:put(ring, at)
		end
		if t < 1.5 then
			return nil
		end
		return CF(0, 0, 6 - (6 + r * 0.55) * soft(t, 1.5, 1.72) + r * 0.55 * soft(t, 2, 2.5)), if t > 2.6 then "roar" elseif t < 2.1 then "grab" else "idle"
	end
end }

-- В полной темноте глаза: здесь, там, рядом. Потом прыжок.
E.night_panther = { time = 3.5, cam = { { 0, 0, 0.5, 1, 0.5 }, { 2.05, 0, 0.5, 1, 0.5 }, { 2.5, 0.35, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h = e.tall
	local z = -e.R - 7
	local veil = e:box(V3(230, 260, 1), CF(0, 60, z), e.dark, true)
	veil.Transparency = 0.12
	e:mood(0.1, 0.97, 2.1)
	e:gone(veil, 2.1)
	local eyes = {}
	for side = -1, 1, 2 do
		eyes[side] = { e:ball(Vector3.one, CF(), c("7CFFD2"), true), e:ball(Vector3.one, CF(), e.dark, true) }
		e:gone(eyes[side][1], 2.1)
		e:gone(eyes[side][2], 2.1)
	end
	local spots = { { 0.1, 0.65, -0.55, 0.3, 0.8 }, { 0.75, 1.25, 0.55, 0.75, 1.1 }, { 1.35, 2.05, 0, 0.5, 2 } }
	for i, s in spots do
		e:cue(s[1], function()
			e:boom(0, "wild", 0.5 + i * 0.1)
		end)
	end
	e:cue(2.1, function()
		e:boom(2.2, "roar", 1.2)
		e:flash(c("7CFFD2"))
	end)
	e:cue(2.6, function()
		e:boom(1.6, "land", 0.9)
	end)
	e:wave(2.6, c("7CFFD2"), e.R * 1.1)
	return function(t: number): ...any
		for _, s in spots do
			if t >= s[1] and t < s[2] or s == spots[3] and t >= s[1] then
				local open = soft(t, s[1], s[1] + 0.12) * (1 - (if s == spots[3] then 0 else soft(t, s[2] - 0.12, s[2])))
				open *= 1 - arc(t, s[1] + 0.28, s[1] + 0.42)
				local k = s[5] * (if s == spots[3] then 0.6 + 0.4 * soft(t, 1.7, 2.05) else 1)
				for side = -1, 1, 2 do
					if eyes[side][1].Parent then
						local at = CF(s[3] * e.wide * 1.3 + side * h * 0.12 * k, h * s[4], z - 1) * A(0, 0, side * 0.3)
						eyes[side][1].Size = V3(h * 0.12 * k, h * 0.066 * k * open + 0.02, 0.5)
						eyes[side][2].Size = V3(h * 0.024 * k, h * 0.058 * k * open + 0.02, 0.5)
						e:put(eyes[side][1], at)
						e:put(eyes[side][2], at * CF(0, 0, -0.2))
					end
				end
			end
		end
		if t < 2.1 then
			return nil
		end
		local u = ramp(t, 2.1, 2.6)
		return CF(-e.R * 0.6 * (1 - u), h * 0.3 * (1 - u) + arc(t, 2.1, 2.6) * h * 0.3, e.R * 0.8 * (1 - u)) * A(0, -0.6 * (1 - u), 0), if u < 1 then "air" else "roar"
	end
end }

-- Три пузыря яда надуваются по очереди. Каждый хлопок выталкивает гидру выше.
E.toxic_hydra = { time = 4.5, cam = { { 0, 0.4, 0.6, 1.1, 0.3 }, { 2, 0.15, 0.4, 1, 0.4 }, { 2.7, 0.4, 0.25, 1.12, 0.52 } }, play = function(e: any): Move
	local h, r = e.tall, e.R * 0.9
	local pool = e:disc(r, 0.2, CF(0, 0.12, 0), c("4FA82E"), true)
	local shine = e:disc(r * 0.6, 0.22, CF(0, 0.14, 0), c("9BE84A"), true)
	local pops = { 0.9, 1.5, 2.1 }
	local spots = { V3(-r * 0.45, 0, -r * 0.15), V3(r * 0.48, 0, 0), V3(0, 0, -r * 0.35) }
	local balls = {}
	for i, at in pops do
		balls[i] = e:ball(Vector3.one, CF(spots[i]), ({ c("B8FF5A"), c("7CFFB0"), c("E4FF7A") })[i], true)
		balls[i].Transparency = 0.3
		e:gone(balls[i], at)
		e:cue(at, function()
			e:boom(1.4 + i * 0.6, "land", 1.3 - i * 0.2)
			e:burst(spots[i] + V3(0, h * 0.25, 0), 18, balls[i].Color, 30, 1.2)
		end)
	end
	for i = 1, 8 do
		e:prop(if i % 2 == 0 then "shroom_bit1" else "shroom_bit2", 2.6, CF(polar(i / 8 * TAU, r + 1)) * A(0, i, 0))
	end
	return function(t: number): ...any
		local close = 1 - soft(t, 3.4, 4)
		pool.Size, shine.Size = V3(0.2, r * 2 * close, r * 2 * close), V3(0.22, r * (1.2 + 0.1 * sin(t * 7)) * close, r * (1.2 + 0.1 * sin(t * 7)) * close)
		for i, b in balls do
			local k = h * (0.36 + i * 0.05) * soft(t, pops[i] - 0.8, pops[i]) * (1 + 0.05 * sin(t * 30))
			b.Size = Vector3.one * (k + 0.05)
			if b.Parent then
				e:put(b, CF(spots[i] + V3(0, k * 0.32, 0)))
			end
		end
		local up = 0.3 * pop(t, 0.9, 1.2) + 0.3 * pop(t, 1.5, 1.8) + 0.4 * pop(t, 2.1, 2.6)
		if t < 0.88 then
			return nil
		end
		return CF(0, -h * 1.05 * (1 - up), 0), if t > 2.5 then "roar" else "idle"
	end
end }

---------------------------------------------------------------------------
-- Космос
---------------------------------------------------------------------------
-- Кокон качается на нити, раскрывается пополам, бабочка слетает вниз.
E.moon_moth = { time = 2.1, cam = { { 0, 0.15, 1.05, 1.15, 1.05 }, { 0.9, 0.1, 1, 1.05, 1.05 }, { 1.6, 0.3, 0.5, 1.1, 0.5 } }, play = function(e: any): Move
	local s, top = e.size * 0.85, e.tall * 0.9
	local thread = e:box(V3(0.18, 40, 0.18), CF(), WHITE, true)
	local halves = {}
	for side = -1, 1, 2 do
		local list = {}
		for i = 1, 6 do
			local y = (i - 3.5) / 3.5
			local w = s * 0.72 * math.sqrt(1 - y * y * 0.8)
			list[i] = { e:ball(V3(w * 0.62, s * 0.36, w), CF(), if i % 2 == 0 then c("CFC3F2") else c("F2ECFF")), CF(side * w * 0.2, y * s * 0.78, 0) }
		end
		halves[side] = list
	end
	local gleam = e:ball(V3(s * 0.4, s * 1.1, s * 0.4), CF(), c("BFFFF0"), true)
	e:gone(gleam, 1)
	e:cue(0.95, function()
		e:boom(0.6, "egg", 1.2)
		e:burst(V3(0, top + s * 0.5, 0), 10, c("E6DCFF"), 14, 0.7)
	end)
	return function(t: number): ...any
		local sway = sin(t * 7) * 0.13 * (1 - soft(t, 0.75, 0.95))
		local hook = CF(0, top + 40, 0) * A(0, 0, sway)
		local open = soft(t, 0.95, 1.7)
		e:put(thread, hook * CF(0, -18 + s * 0.8 + 30 * open, 0))
		for side, list in halves do
			for _, p in list do
				e:put(p[1], hook * CF(side * open * s * 1.6, -40 + s * 0.5 - open * open * 30, 0) * A(0, 0, -side * open * 1.8) * p[2])
			end
		end
		if gleam.Parent then
			gleam.Transparency = 0.5 - 0.5 * soft(t, 0.4, 0.95)
			e:put(gleam, hook * CF(0, -40 + s * 0.5, -s * 0.24))
		end
		if t < 0.95 then
			return nil
		end
		return CF(sin(t * 6) * 1.5 * (1 - soft(t, 1.5, 1.9)), top * (1 - soft(t, 1.1, 1.85)), 0), if t > 1.85 then "joy" else "run", 20
	end
end }

-- Созвездие: точки, линии между ними, вспышка, и по линиям плывёт сам зверь.
E.star_anomalocaris = { far = 1.1, time = 2.8, cam = { { 0, 0, 0.5, 1.1, 0.5 }, { 1.7, 0.05, 0.45, 1, 0.5 } }, play = function(e: any): Move
	local h, w = e.tall, e.wide * 0.62
	local pts = {}
	for i, p in { { -1, 0.35 }, { -0.62, 0.72 }, { -0.2, 0.55 }, { 0, 0.92 }, { 0.2, 0.55 }, { 0.62, 0.72 }, { 1, 0.35 }, { 0.45, 0.22 }, { 0, 0.4 }, { -0.45, 0.22 }, { -1, 0.35 } } do
		pts[i] = V3(p[1] * w, p[2] * h * 1.1, 0)
	end
	local stars, lines = {}, {}
	for i, p in pts do
		stars[i] = { e:box(Vector3.one * 0.1, CF(p), c("FFF6C8"), true), e:box(Vector3.one * 0.1, CF(p), c("FFF6C8"), true) }
		if i > 1 then
			lines[i - 1] = e:box(V3(0.22, 0.22, 0.1), CF(p), c("8FC8FF"), true)
		end
		e:cue(i * 0.09, function()
			e:boom(0, "coin", 0.8 + i * 0.07)
		end)
	end
	e:cue(1.6, function()
		e:flash(c("C8E4FF"))
		e:boom(1.6, "egg", 0.8)
		for _, p in pts do
			e:burst(p, 3, c("FFF6C8"), 20, 0.7)
		end
	end)
	return function(t: number): ...any
		local out = soft(t, 1.55, 1.85)
		for i, p in stars do
			local k = pop(t, i * 0.09, i * 0.09 + 0.2) * (1 - out) * (1.5 + 0.3 * sin(t * 12 + i))
			local at = CF(pts[i] * (1 + out * 0.6)) * A(0, 0, t * 1.5 + i)
			p[1].Size, p[2].Size = V3(k * 0.3, k * 1.7, k * 0.3) + Vector3.one * 0.02, V3(k * 1.7, k * 0.3, k * 0.3) + Vector3.one * 0.02
			e:put(p[1], at)
			e:put(p[2], at)
		end
		for i, p in lines do
			local u = ramp(t, i * 0.1 + 0.08, i * 0.1 + 0.2)
			local a, b = pts[i] * (1 + out * 0.6), pts[i + 1] * (1 + out * 0.6)
			p.Size = V3(0.3, 0.3, (b - a).Magnitude * u + 0.02)
			p.Transparency = out
			e:put(p, CFrame.lookAt(a:Lerp(b, u / 2), b))
		end
		if t < 1.58 then
			return nil
		end
		return CF(0, h * 0.12 * (1 - soft(t, 1.6, 2.3)), 5 * (1 - soft(t, 1.6, 2.3))) * A(0, 0, (1 - soft(t, 1.6, 2.3)) * 0.4), if t > 2.3 then "roar" else "run", 30
	end
end }

-- Кольцо врат раскручивается, из него вылетает ящер.
E.nebula_quetzal = { time = 3.6, cam = { { 0, 0.25, 0.5, 1.15, 0.55 }, { 1.4, 0.05, 0.4, 1, 0.55 }, { 2.4, 0.35, 0.28, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local big = math.max(h * 0.62, e.wide * 0.6)
	local z = r * 0.75
	-- Врата: тёмная середина, светящиеся кольца в плоскости и искры, которые несёт по кругу.
	local halo, hole = e:orb("glow", c("A24DFF"), 1), e:orb("glow", c("0B0630"), 1)
	local rings = {}
	for i, hue in { "FF6BF2", "6FD8FF", "FFFFFF" } do
		rings[i] = e:film("ring", c(hue))
	end
	local ring = {}
	for i = 1, 22 do
		ring[i] = { e:orb(if i % 3 == 0 then "star" else "glow", if i % 4 == 0 then WHITE elseif i % 2 == 0 then c("FF6BF2") else c("6FD8FF"), big * 0.2), 0.86 + rnd() * 0.4, 1.6 + rnd() * 1.6 }
	end
	e:cue(0.1, function()
		e:boom(0.8, "zone", 1.1)
	end)
	e:cue(1.5, function()
		e:boom(2, "nitro", 0.9)
		e:flash(c("FF9AF6"))
	end)
	e:cue(2.3, function()
		e:boom(1.6, "land", 0.9)
	end)
	e:wave(2.3, c("FF9AF6"), r * 1.1)
	return function(t: number): ...any
		local open = pop(t, 0.05, 0.9) * (1 - soft(t, 2.3, 2.8))
		local at = CF(0, big * 0.95, z)
		for i, p in rings do
			local d = big * (2.15 + i * 0.28 + 0.1 * sin(t * 5 + i * 2)) * open + 0.05
			p.Size = V3(d, d, 0.05)
			e:put(p, at * CF(0, 0, -0.1 * i) * A(0.06 * sin(t * 3 + i), 0.06 * math.cos(t * 3 + i), 0))
		end
		e:put(halo, at * CF(0, 0, 2))
		e:put(hole, at)
		e:puff(halo, big * 4.4 * open)
		e:puff(hole, big * 3 * open)
		for i, p in ring do
			local a = i / 22 * TAU + t * p[3]
			e:puff(p[1], big * 0.2 * open)
			e:put(p[1], if open < 0.03 then CF(0, -90, 0) else at * A(0, 0, a) * CF(0, big * open * p[2], -0.5))
		end
		if t < 1.45 then
			return nil
		end
		-- Пока зверь за плоскостью врат, его не видно: выходит сразу перед ней.
		local u = soft(t, 1.45, 2.3)
		return CF(0, h * 0.25 * (1 - u) + arc(t, 1.45, 2.3) * h * 0.2, (z - 1) * (1 - u)) * A(0.25 * arc(t, 1.45, 2.3), 0, 0), if t < 2.3 then "air" else "roar"
	end
end }

-- Планеты кружат над помостом, из-под края выныривает левиафан и проплывает над камерой.
E.astral_leviathan = { time = 4.8, cam = { { 0, 0.3, 0.7, 1.15, 0.5 }, { 1.2, 0.1, 0.12, 1.25, 0.7 }, { 3.2, 0.1, 0.2, 1.25, 0.6 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local planets = {}
	for i, p in { { 3.4, "FF8A5C" }, { 5.2, "7FC8FF" }, { 2.6, "FFE07A" }, { 4.2, "C79BFF" } } :: { any } do
		local ball = e:ball(Vector3.one * p[1], CF(), c(p[2]))
		local belt = if i % 2 == 0 then e:disc(p[1] * 0.86, 0.2, CF(), c(p[2]):Lerp(WHITE, 0.5), true) else nil
		planets[i] = { ball, belt, i / 4 * TAU, p[1] }
	end
	e:cue(1.1, function()
		e:boom(1.6, "zone", 0.7)
	end)
	e:cue(1.7, function()
		e:boom(2.4, "smash", 0.6)
		e:burst(V3(-r * 0.6, -1, r * 0.7), 24, c("8FA8FF"), 34, 1.3)
	end)
	return function(t: number): ...any
		local out = soft(t, 1, 2.2)
		for i, p in planets do
			local a = p[3] + t * (1.5 - out * 0.7)
			local at = CF(polar(a, r * (0.45 + 0.75 * out), h * (0.4 + 0.18 * i * out) + sin(t * 2 + i) * 0.8))
			-- Кит развернулся мордой: планеты висят за ним дугой и вперёд не заходят.
			local side = (i - 2.5) / 1.5
			at = at:Lerp(CF(side * r * 1.25 + r * 0.35, h * (1.02 - 0.3 * side * side) + sin(t * 1.3 + i) * 0.6, r * 0.9), soft(t, 2.2, 3.4))
			e:put(p[1], at)
			if p[2] then
				e:put(p[2], at * A(0.12, 0, 0.32))
			end
		end
		if t < 1.4 then
			return nil
		end
		-- Дуга кита: снизу сзади вверх, боком к камере, и разворот мордой к ней.
		local u = ramp(t, 1.4, 3.4)
		local e1 = u * u * (3 - 2 * u)
		local pos = V3(-r * 1.5 * (1 - e1) + sin(u * pi) * r * 0.5, -h * 1.5 * (1 - soft(u, 0, 0.45)) + sin(u * pi) * h * 0.75, r * 1.1 * (1 - e1))
		return about(pos, A(0, -1.9 * (1 - soft(u, 0.35, 1)), 0) * A(0.95 * (1 - soft(u, 0.1, 0.6)) - 0.3 * arc(u, 0.5, 1), 0, 0) * A(0, 0, 0.4 * sin(u * TAU)), e.size * 0.5), if u >= 1 then "roar" else "run", 40
	end
end }

---------------------------------------------------------------------------
-- Особые
---------------------------------------------------------------------------
-- Три молнии. С третьей на обожжённом круге стоит волк.
E.storm_wolf = { time = 3.8, cam = { { 0, 0.2, 0.45, 1.15, 0.5 }, { 1.5, 0.05, 0.4, 0.95, 0.5 }, { 1.7, 0.1, 0.25, 0.85, 0.55, true }, { 2.6, 0.35, 0.28, 1.05, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	e:mood(0.32, 0.97, 1.75) -- гроза: темно до главного удара
	local function bolt(to: Vector3, at: number, thick: number, col: Color3, from: Vector3?)
		local a = from or to + V3(rnd() * 16 - 8, h * 2.6, rnd() * 8)
		local halo = e:beam(a, to, col, thick * 9)
		e:live(function(t: number)
			local d = t - at
			halo(if d < 0 or d > 0.42 or (d > 0.1 and d < 0.15) then 0 else 0.75 * (1 - d / 0.42))
		end)
		for i = 1, 8 do
			local b = if i == 8 then to else a:Lerp(to, 1 / (9 - i)) + V3(rnd() * 5 - 2.5, 0, rnd() * 3 - 1.5) * thick
			local p = e:box(V3(thick, thick, (b - a).Magnitude + thick * 0.6), CFrame.lookAt((a + b) / 2, b), col, true)
			p.Transparency = 1
			e:live(function(t: number)
				local d = t - at
				p.Transparency = if d < 0 or d > 0.42 or (d > 0.1 and d < 0.15) then 1 else math.max(0, (d - 0.2) / 0.22)
			end)
			a = b
		end
	end
	local scorch = e:disc(0.1, 0.14, CF(0, 0.1, 0), c("22324A"))
	local ember = e:disc(0.1, 0.12, CF(0, 0.09, 0), c("7CE0FF"), true)
	for i, s in { { -r * 0.6, r * 0.1, 0.35, 0.9 }, { r * 0.62, -r * 0.1, 0.85, 0.9 }, { 0, 0, 1.6, 2 } } do
		local to = V3(s[1], 0, s[2])
		bolt(to, s[3], s[4], c("D6F4FF"))
		bolt(to, s[3], s[4] * 0.6, c("5CB8FF"))
		if i == 3 then
			bolt(to, s[3] + 0.06, 1.2, WHITE)
		end
		e:cue(s[3], function()
			e:flash(c("D6F4FF"))
			e:boom(1.4 + i * 0.9, "crash", 1.5 - i * 0.25)
			e:burst(to, 8 + i * 5, c("9FE0FF"), 26, 0.8)
		end)
	end
	-- Разряды бегают по шерсти.
	for i = 0, 6 do
		local a = i * 2.2
		bolt(polar(a, e.wide * 0.8, 0.2), 1.9 + i * 0.22, 0.3, c("9FE8FF"), polar(a + 0.7, e.wide * 0.35, h * 0.75))
	end
	e:wave(1.6, c("B8ECFF"), r * 1.4)
	return function(t: number): ...any
		local k = e.wide * 0.85 * soft(t, 1.6, 1.75)
		scorch.Size, ember.Size = V3(0.14, k * 2 + 0.05, k * 2 + 0.05), V3(0.12, k * 2.25 + 0.05, k * 2.25 + 0.05)
		if t < 1.62 then
			return nil
		end
		return CF(), if t > 1.9 then "roar" else "idle"
	end
end }

-- Горка золы, угли разгораются, огонь закручивается вверх, и феникс встаёт из пепла.
E.phoenix = { time = 4.6, cam = { { 0, 0.4, 0.4, 0.75, 0.1 }, { 1.5, 0.3, 0.4, 0.85, 0.2 }, { 2.4, 0.1, 0.25, 1.15, 0.55 } }, play = function(e: any): Move
	local h, s = e.tall, e.size * 0.42
	local ash = {}
	for i = 1, 9 do
		local k = if i == 9 then 1.5 else 0.8 + i % 3 * 0.22
		ash[i] = { e:ball(V3(s * k * 1.4, s * k * 0.8, s * k * 1.4), CF(if i == 9 then Vector3.zero else polar(i / 8 * TAU, s * 0.75)), c("6E6468"):Lerp(c("A89CA0"), i % 4 * 0.22)), s * k }
	end
	local coals = {}
	for i = 1, 16 do
		local a = i * 2.4
		local d = s * 0.95 * math.sqrt(i / 16)
		coals[i] = e:shard(Vector3.one * 0.9, CF(polar(a, d, s * 0.62 * math.sqrt(math.max(0.05, 1.05 - (d / s) ^ 2)))) * A(a, a, 0), c("3A2A2A"), true)
	end
	local flames = {}
	for i = 1, 36 do
		flames[i] = e:shard(V3(1.8, 4.6, 1.8), CF(0, -30, 0), ({ c("FF5A1F"), c("FF9A2E"), c("FFE07A") })[i % 3 + 1], true)
	end
	local light = e:glow(V3(0, 5, -3), c("FF8A2E"), 40, 0)
	for i = 0, 3 do
		e:cue(0.3 + i * 0.3, function()
			e:boom(0.2 + i * 0.1, "feed", 0.7 + i * 0.12)
		end)
	end
	e:cue(1.9, function()
		e:boom(2.6, "nitro", 0.9)
		e:flash(c("FFB02E"))
		e:burst(V3(0, 1, 0), 26, c("8A7E82"), 26, 1.2)
	end)
	return function(t: number): ...any
		local heat = soft(t, 0.2, 1.7)
		local sink = soft(t, 1.9, 2.6)
		for i, a in ash do
			a[1].Size = V3(a[2] * (1.4 + sink * 0.8), a[2] * 0.8 * (1 - sink * 0.85), a[2] * (1.4 + sink * 0.8)) * (1 + 0.03 * heat * sin(t * 26 + i))
		end
		for i, p in coals do
			local on = math.clamp(heat * 1.6 - i % 5 * 0.12 + 0.2 * sin(t * 9 + i), 0, 1)
			p.Color = c("3A2A2A"):Lerp(if i % 3 == 0 then c("FFD86A") else c("FF6A1F"), on)
			p.Transparency = sink
		end
		light.Brightness = 1.6 * heat + 1.4 * arc(t, 1.9, 4)
		for i, p in flames do
			-- Два витка огня поднимаются вокруг и гаснут наверху.
			local u = (t - 1.45 - i * 0.035) / 1.5
			if u > 0 and u < 1 then
				local k = sin(u * pi)
				p.Size = V3(2.2 * k + 0.05, 6.2 * k + 0.05, 2.2 * k + 0.05)
				e:put(p, CF(polar(u * 10 + (i % 2) * pi, e.wide * (0.16 + 0.24 * u), u * h * 1.15)) * A(0.3, u * 10, 0.4))
			else
				p.Transparency = if u >= 1 then 1 else 0
			end
		end
		if t < 1.9 then
			return nil
		end
		local u = soft(t, 1.9, 3)
		return CF(0, -h * 0.75 * (1 - u) + arc(t, 2.4, 3.6) * h * 0.22, 0) * A(0, TAU * (1 - soft(t, 1.9, 3)), 0), if t > 3.55 then "roar" else "air"
	end
end }

-- Заснеженный холм с ёлками дышит. Это не холм.
E.yeti_king = { time = 6, cam = { { 0, 0.5, 0.55, 1.2, 0.3 }, { 1.7, 0.25, 0.35, 0.95, 0.35 }, { 2.1, 0.02, 0.3, 0.52, 0.42, true }, { 3, 0.02, 0.3, 0.5, 0.42 }, { 3.1, 0.15, 0.12, 1.13, 0.55, true }, { 5, 0.35, 0.18, 1.17, 0.5 } }, play = function(e: any): Move
	local h, w, len = e.tall, e.wide, e.long
	local snow = {}
	for i, p in { { 0, 0.3, 0.12, 1.15, 0.62, 1 }, { -0.36, 0.14, 0.05, 0.7, 0.42, 0.85 }, { 0.36, 0.14, 0.08, 0.72, 0.44, 0.85 }, { 0, 0.1, -0.3, 0.75, 0.22, 0.4 }, { 0.12, 0.5, 0.18, 0.6, 0.3, 0.55 } } do
		snow[i] = { e:ball(V3(p[4] * w, p[5] * h, p[6] * len), CF(), c("EAF4FF"):Lerp(c("BFD8EE"), i % 3 * 0.2)), V3(p[1] * w, p[2] * h, p[3] * len) }
	end
	local trees = {}
	for i, p in { { -0.28, 0.42, 0.1, 0.34 }, { 0.2, 0.62, 0.2, 0.42 }, { 0.42, 0.3, -0.02, 0.28 }, { -0.05, 0.6, 0.3, 0.3 } } do
		trees[i] = { e:prop("snow_a", h * p[4], CF()), V3(p[1] * w, p[2] * h, p[3] * len) }
	end
	local UP = 3.1
	for i = 0, 2 do
		e:cue(1.1 + i * 0.35, function()
			e:boom(0.8 + i * 0.3, "step", 0.5)
			e:burst(V3((i - 1) * w * 0.25, h * 0.5, -len * 0.2), 5, WHITE, 12, 1.3)
		end)
	end
	e:cue(2.35, function()
		e:boom(0.8, "caught", 1.1)
	end)
	e:cue(UP, function()
		e:boom(5, "roar", 0.8)
		e:flash(WHITE)
		for _, s in snow do
			for _ = 1, 9 do
				local at = s[2] + V3(rnd() - 0.5, rnd() * 0.5, rnd() - 0.5) * w * 0.5
				local k = 1.6 + rnd() * 3
				e:toss(e:shard(V3(k, k * 0.8, k), CF(at) * A(rnd() * 6, rnd() * 6, 0), WHITE:Lerp(c("BFD8EE"), rnd())), V3(at.X * 2.2, 20 + rnd() * 34, at.Z * 2.2 - 14))
			end
		end
	end)
	e:wave(UP, WHITE, e.R * 1.6)
	e.rig.anim.onStep = function(at: Vector3)
		e:wave(e.t, c("BFEFFF"), e.R, V3(0, 0.1, -len * 0.3))
		e:boom(3, "land", 0.6)
		local _ = at
	end
	return function(t: number): ...any
		local breath = 1 + 0.035 * sin(t * 3.4) * (1 - soft(t, 1, 1.4))
		local slip = soft(t, 1.1, 2.3)
		local off = ramp(t, UP, UP + 0.9)
		for i, s in snow do
			-- Сугробы сползают с морды, потом их разбрасывает.
			local fall = if i == 4 or i == 1 then slip * h * 0.3 else 0
			s[1].Transparency = if off > 0 then 1 else 0
			e:put(s[1], CF(s[2] * breath - V3(0, fall, 0)))
		end
		for i, s in trees do
			local dir = V3(s[2].X, 0, s[2].Z + 0.1).Unit
			e:put(s[1], CF(s[2] * breath + V3(sin(t * 34 + i) * 0.2 * slip, 0, 0) + dir * off * 70 + V3(0, off * 50 - off * off * 120, 0)) * A(off * 5, i, off * 4))
		end
		local a = e.rig.anim
		a.awake = soft(t, 2.35, 2.6)
		a.ease = if t < UP + 0.6 then 4 else nil
		return CF(), if t < UP then "sleep" else "roar"
	end
end }

-- Облака складываются в лестницу, цилинь спускается по ней, ступени загораются под копытами.
E.celestial_qilin = { time = 6, cam = { { 0, 0.1, 0.5, 1.5, 0.95 }, { 1.4, 0.2, 0.7, 1.35, 1 }, { 3.6, 0.45, 0.3, 1.1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local steps = {}
	for i = 1, 7 do
		local u = (7 - i) / 6
		local a = 0.9 + u * 2.4
		steps[i] = { at = polar(a, r * (0.35 + u * 1.15), h * 1.05 * u + 0.4), parts = {}, on = 0.9 + i * 0.36, col = Color3.fromHSV((0.1 + i * 0.13) % 1, 0.45, 1) }
		for k = 1, 5 do
			local b = k / 5 * TAU
			steps[i].parts[k] = { e:ball(V3(h * 0.26, h * 0.1, h * 0.22), CF(), if k % 2 == 0 then WHITE else c("FFF0D0")), polar(b, h * 0.13, -h * 0.04) }
		end
		steps[i].plate = e:disc(h * 0.2, 0.35, CF(), steps[i].col, true)
		e:cue(steps[i].on, function()
			e:boom(0.4, "coin", 0.7 + i * 0.1)
			e:burst(steps[i].at, 6, steps[i].col, 14, 0.7)
		end)
	end
	local path: { any } = { { 0.9, steps[1].at + V3(0, 0, 14) } }
	for i, s in steps do
		path[i + 1] = { s.on, s.at + V3(0, 0.3, 0), h * 0.12 }
	end
	path[9] = { 3.95, V3(0, 0, 0), h * 0.3 }
	e:cue(3.95, function()
		e:boom(2.4, "land", 0.8)
		e:flash(c("FFE7A0"))
		e:burst(V3(0, 0, 0), 24, c("FFE08A"), 30, 1)
	end)
	e:wave(3.95, c("FFE7A0"), r * 1.4)
	return function(t: number, dt: number): ...any
		for i, s in steps do
			local come = pop(t, i * 0.09, i * 0.09 + 0.5)
			local leave = soft(t, s.on + 0.5, s.on + 1.1)
			local at = s.at + V3((1 - come) * (if i % 2 == 0 then 50 else -50), -math.exp(-math.max(0, t - s.on) * 8) * (if t > s.on then 0.9 else 0) + leave * 3, 0)
			for _, p in s.parts do
				p[1].Size = V3(h * 0.26, h * 0.1, h * 0.22) * (1 - leave) + Vector3.one * 0.02
				e:put(p[1], CF(at + p[2] * (1 - leave)))
			end
			s.plate.Size = V3(0.35, h * 0.4 * (1 - leave) + 0.02, h * 0.4 * (1 - leave) + 0.02)
			s.plate.Transparency = if t < s.on then 1 else 0
			e:put(s.plate, CF(at + V3(0, 0.05, 0)))
		end
		if t < 0.95 then
			return nil
		end
		local at, mood, speed = e:walk(t, dt, path)
		return at, if t > 4 then "roar" else mood, speed
	end
end }

-- Чёрная дыра затягивает обломки. Из неё, лапа за лапой, выходит тараск.
E.void_tarasque = { time = 6.2, cam = { { 0, 0.35, 0.5, 1.25, 0.45 }, { 2.4, 0.1, 0.35, 1.05, 0.45 }, { 2.6, 0.02, 0.1, 0.8, 0.4, true }, { 4.4, 0.2, 0.18, 1, 0.5 } }, play = function(e: any): Move
	local h, r = e.tall, e.R
	local big = math.max(h * 0.72, e.long * 0.56)
	local mid = V3(0, h * 0.42, r * 0.75)
	-- Дыра: чёрная середина с мягким краем, горящий ободок, наклонные кольца света и пыль, которую затягивает.
	local far, halo, hole = e:orb("glow", c("7A2BFF"), 1), e:orb("glow", c("FFB4EE"), 1), e:orb("glow", BLACK, 1)
	local core = e:orb("glow", BLACK, 1)
	local rims = {}
	for i, hue in { "FFE0A8", "FF6BF2", "8F6BFF" } do
		rims[i] = e:film("ring", c(hue))
	end
	local ring = {}
	for i = 1, 34 do
		ring[i] = { e:orb(if i % 4 == 0 then "star" else "glow", ({ c("FF6BF2"), c("8F6BFF"), c("FFE0A8") })[i % 3 + 1], 1), i * 2.4, 1.05 + rnd() * 0.6, big * (0.07 + rnd() * 0.12) }
	end
	local junk = {}
	for i = 1, 14 do
		junk[i] = { if i % 3 == 0 then e:prop("space_bit1", 3, CF()) else e:shard(V3(2, 1.4, 1.8) * (0.7 + rnd()), CF(), e.zone.ground:Lerp(e.zone.edge, rnd() * 0.5)), i * 2.4, 0.5 + rnd() * 1.6 }
	end
	for i = 0, 4 do
		e:cue(0.2 + i * 0.45, function()
			e:boom(0.6 + i * 0.3, "wild", 0.45 + i * 0.04)
		end)
	end
	for i = 0, 3 do
		e:cue(2.9 + i * 0.42, function()
			e:boom(1.6, "step", 0.45)
		end)
	end
	e:cue(4.55, function()
		e:boom(4.5, "roar", 0.7)
		e:flash(c("C88AFF"))
		e:burst(mid, 30, c("B05CFF"), 40, 1.3)
	end)
	e:wave(4.55, c("D8A8FF"), r * 1.6, V3(0, 0, 0))
	return function(t: number, dt: number): ...any
		local k = big * 2 * pop(t, 0.1, 2.2) * (1 - soft(t, 4.2, 4.6)) * (1 + 0.015 * sin(t * 20))
		e:put(far, CF(mid + V3(0, 0, 3)))
		e:put(halo, CF(mid + V3(0, 0, 1.5)))
		e:put(hole, CF(mid))
		e:put(core, CF(mid + V3(0, 0, -0.1)))
		e:puff(far, k * 3)
		e:puff(halo, k * (2.5 + 0.08 * sin(t * 9)))
		e:puff(hole, k * 1.5)
		e:puff(core, k * 1.25)
		for i, p in rims do
			local d = k * (1.5 + i * 0.3) + 0.05
			p.Size = V3(d, d, 0.05)
			e:put(p, CF(mid) * A(-0.42, 0, 0.18) * A(pi / 2 + 0.05 * sin(t * 2 + i), 0, 0))
		end
		for _, p in ring do
			local a = p[2] + t * 3.2 / p[3]
			local d = k * 0.5 * p[3]
			e:puff(p[1], if k < 1 then 0 else p[4])
			e:put(p[1], CF(mid) * A(-0.42, 0, 0.18) * CF(polar(a, d)))
		end
		for i, p in junk do
			-- Обломки по спирали уходят в дыру.
			local u = ramp(t, p[3], p[3] + 1.1)
			local at = polar(p[2] + u * 4, r * 0.85 * (1 - u), 0.6):Lerp(mid, u * u) + V3(0, sin(u * pi) * h * 0.25, 0)
			if u >= 1 then
				at = V3(0, -60, 0)
			end
			e:put(p[1], CF(at) * A(u * 7, i, u * 5))
		end
		if t < 2.5 then
			return nil
		end
		local u = ramp(t, 2.6, 4.5)
		local at = CF(0, 0, (mid.Z + 1) * (1 - u))
		return at, if t > 4.55 then "roar" else "run", if t > 4.55 then 0 else 11
	end
end }

return E
