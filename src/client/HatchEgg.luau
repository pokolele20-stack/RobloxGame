--!strict
-- Яйцо в сцене вылупления: удары, трещины по скорлупе, дырки, зверь внутри, пауза и раскрытие.
-- Форма скорлупы у всех яиц одна (EGG в tools/sculpt/kit_eggs.py), поэтому трещины ложатся точно на неё. Описание: docs/hatch.md.
local PetData = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetData"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Animator = require(script.Parent.Animator)
local Acting = require(script.Parent.Acting)
local Art = require(script.Parent.Art)
local Shells = require(script.Parent.Shells)

local Egg = {}
local V3, CF, A, rnd = Vector3.new, CFrame.new, CFrame.Angles, math.random
local clamp, sin, cos, pi, exp, max, min, abs = math.clamp, math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.abs
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local TALL = 7 -- рост яйца на сцене вместе с украшением
local BASE = 0.7 -- дно яйца над помостом: оно лежит в гнезде
-- Куда приходятся удары: сторона (0 на камеру) и высота скорлупы. Каждый с новой стороны, поэтому яйцо каждый раз качается иначе.
local HITS = { { 0.62, 0.52 }, { -0.46, 0.44 }, { 0.12, 0.62 }, { 0.5, 0.36 }, { -0.75, 0.62 }, { 0, 0.46 }, { -0.2, 0.56 } }
-- После какого удара откалывается кусок, по числу нужных ударов.
local HOLES: { [number]: { [number]: boolean } } = { [3] = { [2] = true }, [4] = { [2] = true }, [5] = { [2] = true, [4] = true }, [6] = { [2] = true, [4] = true }, [7] = { [3] = true, [5] = true } }

local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Скорлупа: две половины эллипсоидов с общим центром
---------------------------------------------------------------------------
type Oval = { mid: Vector3, r: number, lo: number, up: number, k: number, map: { number }? }
local function onto(o: Oval, p: Vector3, off: number?): (Vector3, Vector3)
	local q = p - o.mid
	local h = if q.Y > 0 then o.up else o.lo
	q = q / ((q.X * q.X + q.Z * q.Z) / (o.r * o.r) + (q.Y / h) ^ 2) ^ 0.5
	local n = V3(q.X / o.r ^ 2, q.Y / h ^ 2, q.Z / o.r ^ 2).Unit
	return o.mid + q + n * (off or 0), n
end
-- a вокруг (0 лицом к -Z), y от 0 до 1 по высоте скорлупы.
local function skin(o: Oval, a: number, y: number, off: number?): (Vector3, Vector3)
	local q = o.mid.Y - o.lo + (o.lo + o.up) * y - o.mid.Y
	local h = if q > 0 then o.up else o.lo
	local r = o.r * max(0.0025, 1 - (q / h) ^ 2) ^ 0.5
	return onto(o, o.mid + V3(sin(a) * r, q, -cos(a) * r), off)
end

-- Рельеф этого яйца: мех, пластины, обода. Трещины и дырки ложатся поверх него.
local ROWS, COLS, STEP = 14, 24, 0.03
local maps: { [string]: { number } } = {}
local function relief(id: string): { number }?
	local text = Shells[id]
	if text and not maps[id] then
		local out: { number } = {}
		for i = 1, #text do
			out[i] = tonumber(string.sub(text, i, i), 36) or 0
		end
		maps[id] = out
	end
	return maps[id]
end
local function over(o: Oval, p: Vector3): number
	local map = o.map
	if not map then
		return 0
	end
	local x = (-math.atan2(p.X, -p.Z) / (2 * pi) * COLS) % COLS
	local y = clamp((p.Y / o.k - 0.35) / 4.95 * (ROWS - 1), 0, ROWS - 1.001)
	local i, j = math.floor(y), math.floor(x)
	local function at(r: number, c: number): number
		return map[r * COLS + c % COLS + 1]
	end
	local u, v = x - j, y - i
	return ((at(i, j) * (1 - u) + at(i, j + 1) * u) * (1 - v) + (at(i + 1, j) * (1 - u) + at(i + 1, j + 1) * u) * v) * STEP * o.k
end
-- Точка поверх рельефа.
local function top(o: Oval, p: Vector3, off: number?): Vector3
	local q: Vector3 = onto(o, p)
	return (onto(o, q, over(o, q) + (off or 0)))
end

function Egg.new(e: any)
	local shell = Rig.new(e.r.egg, TALL)
	local k = shell.scale
	local n: any = {
		shell = shell, oval = { mid = V3(0, 2.3 * k, 0), r = 2.2 * k, lo = 2.42 * k, up = 3.2 * k, k = k, map = relief(e.r.egg) }, base = {}, cracks = {}, holes = {}, chunks = {}, lid = 0, lidV = 0, lean = Vector3.zero, leanV = Vector3.zero, squash = 0, squashV = 0,
		hop = 0, hopV = 0, hits = 0, wait = 0.9, seed = rnd() * 9, main = Color3.fromHex(e.egg.shell), spot = Color3.fromHex(e.egg.spot), heat = 0, out = 0, peek = 0, turn = 0,
	}
	for _, node in shell.nodes do
		for i, part in node.parts do
			local pivot = node.offset.Position
			table.insert(n.base, { part = part, at = CF(pivot) * node.rel[i], size = part.Size, cap = node.name == "Cap" })
		end
		if node.name == "Cap" then
			n.split = node.offset.Position
		end
	end
	n.split = n.split or V3(0, TALL * 0.5, 0)
	e.n, e.shell = n, shell
	e.nest = e:prop("nest", 3, CF())
	e.light = e:glow(V3(0, 4, 0), WHITE, 22, 0)
	-- Зверь уже внутри: маленький, свернулся и ждёт.
	local size = e.rig.size
	e.cub = min(5 / size.Y, 4 / size.X, 4.6 / size.Z, 6.2 / e.tall)
	e:scale(e.cub)
	n.body = Acting.new(e.stage)
	n.body.keys = { { 0, { head = 0.3, neck = 0.15, tail = -0.8, spread = -0.3, fold = 0.8, beat = -0.3, reach = -0.6, curl = 0.4 } } }
	n.head = Vector3.zero
	n.body.keys[1][2].F, n.body.keys[1][2].B = { 0.55, 0.35, 0 }, { 0.2, -0.1, 0 } -- лапы поджаты, из скорлупы не торчат
	for _, node in e.rig.nodes do
		if node.name == "Head" or node.name == "Head1" or (n.head == Vector3.zero and string.find(node.name, "^Head")) then
			n.head = node.home :: any
		end
	end
	if n.head == Vector3.zero then
		n.head = V3(0, e.rig.height * 0.6, -e.rig.size.Z * 0.3)
	end
	-- Длина морды от шеи до носа: по ней видно, насколько высовываться.
	n.nose, n.nape = 0.5, 0
	local low = e.rig.ground and e.rig.ground.low
	for _, p in low and (low.Head or low.Head1) or {} do
		n.nose, n.nape = max(n.nose, -p[3] * e.rig.scale), max(n.nape, p[3] * e.rig.scale)
	end
	-- У длинных зверей морда вышла бы с ноготь: такой растёт в яйце крупнее, лишнее прячется за скорлупой.
	local more = clamp(1.2 / n.nose, 1, 1.2)
	if more > 1.02 then
		e.cub *= more
		e:scale(e.cub)
		n.head, n.nose, n.nape = n.head * more, n.nose * more, n.nape * more
	end
end

---------------------------------------------------------------------------
-- Куски скорлупы: летят, стукаются о помост, ложатся плашмя и лежат
---------------------------------------------------------------------------
-- Группа клиньев одним куском: at середина на сцене, своя ось Z наружу.
local function chunk(e: any, parts: { any }, at: CFrame, v: Vector3, life: number?)
	local n = e.n
	table.insert(n.chunks, { parts = parts, at = at, v = v, spin = V3(rnd() * 12 - 6, rnd() * 12 - 6, rnd() * 8 - 4), t = 0, life = life or 1e9, rest = 0 })
end
-- Треугольник скорлупы. Возвращает детали с местами относительно его середины.
local function slab(e: any, a: Vector3, b: Vector3, c: Vector3, thick: number, color: Color3, neon: boolean?): ({ any }, CFrame)
	local mid = (a + b + c) / 3
	local out = (b - a):Cross(c - a).Unit
	if out:Dot(mid - e.n.oval.mid) < 0 then
		out = -out
	end
	local at = CFrame.lookAt(mid, mid - out, V3(0.01, 1, 0.02))
	local parts = {}
	for i, one in e:tri(a, b, c, thick, color) do
		local p: BasePart = one[1]
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		parts[i] = { p, at:ToObjectSpace(one[2]) }
	end
	return parts, at
end
local function tumble(e: any, dt: number)
	local n = e.n
	for i = #n.chunks, 1, -1 do
		local s = n.chunks[i]
		s.t += dt
		if s.t > s.life + 0.4 then
			for _, one in s.parts do
				one[1]:Destroy()
			end
			table.remove(n.chunks, i)
			continue
		end
		if s.rest < 1 then
			s.v -= V3(0, 62 * dt, 0)
			local p = s.at.Position + s.v * dt
			local turn = s.at.Rotation
			local floor = if p.X * p.X + p.Z * p.Z < e.R * e.R then 0.12 else -0.6
			if p.Y < floor + 0.35 and s.v.Y < 0 then
				-- Стукнулся: отскок слабее, вращение гаснет, кусок укладывается плашмя.
				if s.v.Y < -7 then
					s.v = V3(s.v.X * 0.55, -s.v.Y * 0.34, s.v.Z * 0.55)
					s.spin *= 0.5
				else
					s.lay = true
				end
			end
			if s.lay then
				if floor < 0 then
					s.life = min(s.life, s.t + 0.5) -- укатился за помост: тает, под ним не висит
				end
				s.rest = min(1, s.rest + dt * 6)
				s.v = V3(s.v.X, 0, s.v.Z) * exp(-dt * 9)
				local up = turn.LookVector
				local flat = CFrame.lookAt(Vector3.zero, if up.Y > 0 then V3(0.08, 1, 0.05) else V3(-0.05, -1, 0.08), turn.UpVector)
				s.at = CF(p.X, p.Y + (floor - p.Y) * s.rest, p.Z) * turn:Lerp(flat, min(1, s.rest * 0.6))
				if s.rest >= 1 then
					s.at = CF(p.X, floor, p.Z) * flat
				end
			else
				s.at = CF(p) * A(s.spin.X * dt, s.spin.Y * dt, s.spin.Z * dt) * turn
			end
		end
		local sink = if s.t > s.life then (s.t - s.life) * 2.5 else 0
		for _, one in s.parts do
			one[1].CFrame = e.stage * CF(0, -sink, 0) * s.at * one[2]
		end
	end
end

---------------------------------------------------------------------------
-- Трещины и дырки
---------------------------------------------------------------------------
local function segment(e: any, a: Vector3, b: Vector3, wide: number, at: number)
	local n = e.n
	a, b = (top(n.oval, a)), (top(n.oval, b))
	local mid = (a + b) / 2
	local _, out = onto(n.oval, mid)
	mid += out * max(0, over(n.oval, mid) - (over(n.oval, a) + over(n.oval, b)) / 2)
	local long = (b - a).Magnitude + wide * 0.4
	local place = CFrame.lookAt(mid, b, out)
	local dark = e:box(V3(wide, 0.1, long), CF(0, -500, 0), n.main:Lerp(BLACK, 0.72))
	local glow = e:box(V3(wide * 0.45, 0.1, long), CF(0, -500, 0), WHITE, true)
	dark.CastShadow = false
	local cap = (mid - n.split):Dot(V3(0.1, 0.98, 0.16)) > 0
	table.insert(n.cracks, { dark = dark, glow = glow, at = place, long = long, wide = wide, start = e.clock + at, cap = cap, lit = 0 })
end
-- Из точки удара расходятся ветки: тоньше к концу, с поворотами, от каждой ещё одна.
local function crack(e: any, a: number, y: number, k: number)
	local n = e.n
	local o = n.oval
	local from, out = skin(o, a, y)
	local side = out:Cross(V3(0, 1, 0)).Unit
	local up = side:Cross(out)
	local turn = rnd() * 6
	local arms = if n.hits >= 3 then 2 else 3
	for i = 1, arms do
		local way = turn + i / arms * 2 * pi + (rnd() - 0.5) * 0.7
		local dir = side * cos(way) + up * sin(way)
		local p, wide, at = from, 0.12 + 0.05 * k, 0
		for j = 1, 3 do
			local bend = (if (i + j) % 2 == 0 then 1 else -1) * (0.35 + rnd() * 0.5)
			local _, normal = onto(o, p)
			dir = (CFrame.fromAxisAngle(normal, bend) * dir)
			dir = (dir - normal * dir:Dot(normal)).Unit
			local q = onto(o, p + dir * (0.5 + rnd() * 0.35) * (0.8 + 0.4 * k))
			if q.Y < 0.7 then
				break
			end
			segment(e, p, q, wide, at)
			if j == 2 then
				local fork = CFrame.fromAxisAngle(normal, if bend > 0 then -0.9 else 0.9) * dir
				segment(e, p, onto(o, p + fork * (0.35 + rnd() * 0.3)), wide * 0.6, at + 0.03)
			end
			p, wide, at = q, wide * 0.72, at + 0.035
		end
	end
end
-- Кусок скорлупы вылетает, на его месте светится дыра. Через неё потом высовывается зверь.
local function hole(e: any, a: number, y: number)
	local n = e.n
	local o = n.oval
	local mid, out = skin(o, a, y)
	local side = out:Cross(V3(0, 1, 0)).Unit
	local up = side:Cross(out)
	local rim, wide, high = {}, 0.9, over(o, mid)
	for i = 1, 6 do
		local w = i / 6 * 2 * pi + (rnd() - 0.5) * 0.4
		rim[i] = mid + (side * cos(w) + up * sin(w)) * wide * ((if i % 2 == 0 then 0.74 else 1.04) + rnd() * 0.24)
		high = max(high, over(o, onto(o, rim[i])), over(o, onto(o, (rim[i] + mid) / 2)))
	end
	high += 0.05
	local one: any = { parts = {}, edge = {}, at = mid, out = out, a = a, cap = (mid - n.split):Dot(V3(0.1, 0.98, 0.16)) > 0 }
	for i = 1, 6 do
		local p, q = onto(o, rim[i], high + 0.03), onto(o, rim[i % 6 + 1], high + 0.03)
		local c = onto(o, mid, high + 0.03)
		-- Глубина: у края тёмное нутро, к середине два слоя света, всё ярче.
		for layer, part in { 1, 0.74, 0.46 } do
			local push = out * 0.035 * (layer - 1)
			for _, w in e:tri(c + push, c:Lerp(p, part) + push, c:Lerp(q, part) + push, 0.05, WHITE) do
				w[1].Material = if layer == 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				table.insert(one.parts, { w[1], w[2], layer })
			end
		end
		-- Толщина скорлупы по краю: светлая кромка, иначе дыра смотрится наклейкой.
		local away = ((p + q) / 2 - c).Unit * 0.05
		local edge = e:box(V3(0.13, 0.16 + high, (q - p).Magnitude + 0.08), CF(0, -500, 0), n.main:Lerp(BLACK, 0.35))
		edge.CastShadow = false
		table.insert(one.parts, { edge, CFrame.lookAt((p + q) / 2 + away, q + away, out) * CF(0, -high / 2, 0) })
		if i % 2 == 0 then
			local parts, at = slab(e, onto(o, mid, high + 0.2), onto(o, rim[i], high + 0.2), onto(o, rim[i % 6 + 1], high + 0.2), 0.24, if i == 4 then n.spot else n.main)
			chunk(e, parts, CF(0, BASE, 0) * at, out * (13 + rnd() * 6) + side * (rnd() * 10 - 5) + V3(0, 9 + rnd() * 5, 0))
		end
	end
	table.insert(n.holes, one)
end

local function tone(e: any, u: number): Color3
	local rank = clamp(math.ceil(u * e.pet.rarity), 1, 5)
	if rank == 1 then
		return Color3.fromHex("FFD27A") -- серый цвет обычных не светится, у них тёплая лампа
	end
	return if u >= 1 and e.rise then e.tint else Color3.fromHex(PetData.RARITY[rank].color)
end

-- Удар. Каждый следующий сильнее; на нужном ударе откалывается кусок.
function Egg.knock(e: any)
	local n = e.n
	e.hits += 1
	n.hits, e.idle = e.hits, 0
	local u = e.hits / e.need
	local place = HITS[(e.hits - 1) % #HITS + 1]
	local a, y = (e.seen or 0.3) + place[1], place[2]
	local at, out = skin(n.oval, a, y)
	local power = 0.55 + 0.75 * u
	n.color = tone(e, u)
	n.heat, n.wave, n.from = 1, e.clock, at
	-- Яйцо заваливается от удара, приседает и пружинит обратно.
	n.leanV += V3(-out.X, 0, -out.Z).Unit * (3.4 * power)
	n.squashV -= 4.2 * power
	n.hopV = max(n.hopV, 5 * power)
	n.lidV += 5 * power
	n.wait, n.peek = 0.55, if #n.holes > 0 then -0.2 else 0
	crack(e, a, y, u)
	if HOLES[e.need][e.hits] then
		hole(e, a, y)
		n.open, n.peekAt = #n.holes, e.clock + 0.24
		Sound.play("smash", 1.5, 0.5)
	end
	-- Крошка от точки удара, а не из середины.
	local here = CF(0, BASE, 0) * CF(at)
	for _ = 1, 3 + e.hits do
		local dir = (out + V3(rnd() - 0.5, rnd() * 0.9, rnd() - 0.5) * 1.3).Unit
		local s = 0.16 + rnd() * 0.22
		e:toss(e:shard(V3(s, s * 1.7, s), here * A(rnd() * 6, rnd() * 6, 0), if rnd() < 0.3 then n.spot else n.main), dir * (11 + rnd() * 12) * power)
	end
	Fx.burst(e.stage * here, 7 + 2 * e.hits, { color = n.color:Lerp(WHITE, 0.4), color2 = n.color, size = 0.7 + 0.5 * u, life = 0.5, speed = 15 * power, gravity = 20, tex = Art.glow, glow = 1 })
	Fx.burst(e.stage * CF(0, 0.7, 0), 5 + e.hits, { color = WHITE, size = 2 + u, life = 0.6, speed = 9 * power, smoke = true, tex = Art.smoke })
	Sound.play("crack", 0.8 + 0.35 * u)
	Sound.play("land", 1.5 - 0.5 * u, 0.35 + 0.4 * u)
	Fx.shake(0.25 + 0.75 * u * u)
	e.kick = 0.5 + 0.5 * u
end

---------------------------------------------------------------------------
-- Последний удар: всё замерло, и скорлупу рвёт изнутри
---------------------------------------------------------------------------
function Egg.tension(e: any): number
	return if e.pet.rarity >= 4 or e.rise then (if e.pet.rarity == 5 then 1.4 else 1.15) else 0.42
end
function Egg.brace(e: any)
	e.phase, e.t = "brace", 0
	e.span = Egg.tension(e)
	e.world.want = if e.span > 1 then 0.2 else 0.34
	local n = e.n
	n.beats = if e.span > 1 then { 0.1, 0.42, 0.68, if e.span > 1.3 then 0.9 else nil } else {}
	n.peek = -1
end
local function bracing(e: any, dt: number)
	local n = e.n
	e.t += dt
	local left = e.span - e.t
	-- Удары изнутри один за другим, всё сильнее. Потом тишина, скорлупа сжимается, и взрыв.
	if n.beats[1] and e.t >= n.beats[1] then
		local at = table.remove(n.beats, 1) / e.span
		local side = if #n.beats % 2 == 0 then 1 else -1
		n.heat, n.wave, n.from = 1, e.clock, n.oval.mid
		n.squashV += 4 + 3 * at
		n.lidV += 9 + 7 * at
		n.leanV += V3(side * (2.2 + 2 * at), 0, 0)
		Sound.play("land", 0.8, 0.7)
		Sound.play("crack", 0.7 + 0.3 * at, 0.8)
		Fx.shake(0.4 + 0.6 * at)
	end
	n.tight = soft((0.3 - left) / 0.22)
	n.swell = soft((0.05 - left) / 0.05)
end

-- Раскрытие. bowl: нижняя половина остаётся чашей, пока появление не разобьёт её само (e:shatter).
local function pieces(e: any, y0: number, y1: number, rows: number, v: number, life: number)
	local n = e.n
	local o, sides = n.oval, 7
	local function at(i: number, j: number): Vector3
		return (skin(o, (j + (i % 2) * 0.5) / sides * 2 * pi, y0 + (y1 - y0) * i / rows))
	end
	for i = 0, rows - 1 do
		for j = 1, sides do
			local a, b = at(i, j), at(i, j + 1)
			local c, d = at(i + 1, j), at(i + 1, j + 1)
			local odd = i % 2 == 1
			for k, t in { { a, b, if odd then d else c }, { c, d, if odd then a else b } } do
				local parts, place = slab(e, t[1], t[2], t[3], 0.26, if (i * 5 + j * 3 + k) % 4 == 0 then n.spot else n.main)
				local out = -place.LookVector
				out = V3(place.Position.X, 0, place.Position.Z).Unit * 0.8 + V3(0, 0.25 + rnd() * 0.5, 0) + out * 0.3
				local go = out * v * (0.6 + rnd() * 0.75)
				chunk(e, parts, CF(0, BASE, 0) * CF(go * 0.05) * place, go, if rnd() < 0.3 then 1e9 else life + rnd() * 0.6) -- уже тронулись: целого многогранника не видно ни кадра
			end
		end
	end
end
local function sweep(e: any, cap: boolean?)
	local n = e.n
	for i = #n.cracks, 1, -1 do
		local s = n.cracks[i]
		if not cap or s.cap then
			s.dark:Destroy()
			s.glow:Destroy()
			table.remove(n.cracks, i)
		end
	end
	for i = #n.holes, 1, -1 do
		if not cap or n.holes[i].cap then
			for _, p in n.holes[i].parts do
				p[1]:Destroy()
			end
			table.remove(n.holes, i)
		end
	end
end
function Egg.open(e: any, bowl: boolean?)
	local n = e.n
	local mid = V3(0, BASE + n.oval.mid.Y, 0)
	-- Макушка улетает целиком и потом лежит на помосте.
	local cap = {}
	local rest = {}
	local lid = Instance.new("Model")
	lid.Name, lid.Parent = e.r.egg, e.props
	local at = CF(0, BASE, 0) * CF(n.split)
	for _, b in n.base do
		if b.cap then
			b.part.Size = b.size
			b.part.Parent = lid
			if string.find(b.part.Name, "GlowGold") then
				b.part.Material, b.part.Color = Enum.Material.SmoothPlastic, n.main:Lerp(BLACK, 0.3) -- изнанка скорлупы больше не светится
			end
			table.insert(cap, { b.part, CF(n.split):Inverse() * b.at })
		else
			table.insert(rest, b)
			if bowl and string.find(b.part.Name, "GlowGold") then
				b.part.Color = e.tint:Lerp(WHITE, 0.55)
			end
		end
	end
	local side = if rnd() < 0.5 then -1 else 1
	n.cap = { parts = cap, at = at, v = V3(side * (15 + rnd() * 5), 34, 9), t = 0, spin = V3(3, 1, -side * 6) }
	n.base = rest
	n.lid = 0
	sweep(e, bowl)
	if bowl then
		n.bowl = true
		n.squashV -= 5
	else
		pieces(e, 0.03, 0.72, 3, 27, 1.7)
		e.shell:destroy()
		e.shell, n.base = nil, {}
		if e.nest then
			e.nest:Destroy()
			e.nest = nil
		end
	end
	local tint = e.tint
	Fx.burst(e.stage * CF(mid), if bowl then 12 else 26, { color = tint:Lerp(WHITE, 0.6), color2 = tint, size = 1.5, life = 0.7, speed = 34, gravity = 22, tex = Art.glow, glow = 1 })
	Fx.burst(e.stage * CF(0, 1, 0), 14, { color = WHITE, color2 = n.main, size = 4.4, life = 0.9, speed = 20, smoke = true, tex = Art.smoke })
	Sound.play("hatch")
	Sound.play("smash", 0.9, 0.8)
	Fx.shake(if bowl then 1.1 else 1.8)
	n.after = 1
end
-- Чаша разлетается: зверь оттолкнулся от неё.
function Egg.shatter(e: any)
	local n = e.n
	if not n or not n.bowl then
		return
	end
	n.bowl = false
	sweep(e)
	pieces(e, 0.03, 0.5, 2, 20, 1.6)
	if e.shell then
		e.shell:destroy()
		e.shell, n.base = nil, {}
	end
	if e.nest then
		e.nest:Destroy()
		e.nest = nil
	end
	n.after = max(n.after or 0, 0.6)
	Sound.play("smash", 1.2, 0.8)
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
-- Зверь внутри: ждёт в темноте, а к дырке подходит, высовывает нос, смотрит и прячется.
local function inside(e: any, dt: number)
	local n = e.n
	local rig, body = e.rig, n.body
	body.t += dt
	local spot = n.holes[n.open or 1]
	if e.phase == "egg" and spot then
		if n.peekAt and e.clock > n.peekAt then
			n.peekAt = e.clock + 2.3 + rnd() * 1.2
			n.peek = 1.15
			local t = body.t
			table.clear(body.moves)
			Acting.add(body, if rnd() < 0.5 then "tilt" else "look", t + 0.3, 0.75, 0.8, if rnd() < 0.5 then 1 else -1)
		end
	end
	n.peek -= dt
	local want = if n.peek > 0 then 1 else 0
	n.outV = (n.outV or 0) + ((want - n.out) * (if n.peek < -0.05 then 260 else 130) - (n.outV or 0) * 16) * dt
	n.out = clamp(n.out + n.outV * dt, -0.1, 1.2)
	if not spot or e.phase ~= "egg" or n.out < 0.03 then
		rig:place(CF(0, -500, 0)) -- снаружи всё равно не видно
		return
	end
	local head = n.head
	-- Из дырки выходит только морда: шея остаётся за скорлупой.
	local deep = -n.nose - 0.5 + (0.5 + 0.6 * (n.nose + n.nape)) * n.out
	local look = CFrame.lookAt(Vector3.zero, V3(spot.out.X, 0, spot.out.Z))
	local goal = spot.at + spot.out * (deep + over(n.oval, spot.at)) - V3(0, 0.1, 0)
	local at = n.at * CF(goal) * look * A(-0.36, 0, 0) * CF(-head) -- грудь и лапы уходят назад, под скорлупу
	rig.anim.act = body
	Animator.step(rig, dt, e.stage * at, "idle", 0)
	-- Пышный хвост в скорлупе не помещается: пока зверь в яйце, хвост отодвинут за него, спереди его не видно.
	local away = false
	for _, node in rig.nodes do
		local up = node.parent and rig.nodes[node.parent]
		if string.find(node.name, "^Wing[FH][LR]1$") or string.find(node.name, "^Tail") and not (up and string.find(up.name, "^Tail")) then -- и четыре крыла бабочки
			node.rot = CF(0, -3.6, 4.6) * node.rot
			away = true
		end
	end
	if away then
		rig:place(rig.root)
	end
end

function Egg.step(e: any, dt: number)
	local n = e.n
	if not n then
		return
	end
	if e.phase == "brace" then
		bracing(e, dt)
	end
	n.heat *= exp(-dt * 3.2)
	-- Между ударами яйцо живое: прислушалось, вздрогнуло, подпрыгнуло от толчка изнутри.
	if e.phase == "egg" then
		n.wait -= dt
		if n.wait < 0 then
			local what = (math.floor(e.clock * 3) + e.hits) % 3
			local k = 0.5 + 0.5 * e.hits / e.need
			if what == 0 then
				n.leanV += V3(if rnd() < 0.5 then -1 else 1, 0, (rnd() - 0.5) * 0.6) * 1.7 * k
			elseif what == 1 then
				n.hopV, n.squashV = 6 * k, n.squashV + 2.2 * k
				n.lidV += 5 * k
				n.heat = max(n.heat, 0.5)
				Sound.play("land", 1.9, 0.25)
			else
				n.tilt = (if rnd() < 0.5 then -1 else 1) * 0.12
				n.leanV += V3(0, 0, -0.8)
			end
			n.wait = 0.75 + rnd() * 0.7
			n.listen = 0.55
		end
		n.listen = (n.listen or 0) - dt
		if n.listen < 0 then
			n.tilt = 0
		end
	end
	-- Пружины: наклон, сжатие, подскок, крышка.
	local ease = 1 - exp(-dt * 9)
	n.lying = (n.lying or 0) + ((n.tilt or 0) - (n.lying or 0)) * ease
	for _ = 1, 2 do
		local h = dt / 2
		n.leanV += (-n.lean * 190 - n.leanV * 6.5) * h
		n.lean += n.leanV * h
		n.squashV += (-n.squash * 420 - n.squashV * 11) * h
		n.squash = clamp(n.squash + n.squashV * h, -0.2, 0.18)
		n.hopV -= 60 * h
		n.hop += n.hopV * h
		if n.hop < 0 then
			if n.hopV < -3 then
				n.squashV -= 0.35 * -n.hopV
			end
			n.hop, n.hopV = 0, 0
		end
		n.lidV += (-n.lid * 260 - n.lidV * 12) * h
		n.lid = clamp(n.lid + n.lidV * h, 0, 0.9)
	end
	local u = if e.need then clamp(e.hits / e.need, 0, 1) else 1
	local tight, swell = n.tight or 0, n.swell or 0
	local shake = if e.phase == "brace" then (0.02 + 0.05 * e.t / e.span) * (1 - tight) else 0
	-- Качается на круглом дне: наклон вокруг точки у пола и лёгкий сдвиг туда же.
	local lean = n.lean + V3(n.lying, 0, 0)
	local at = CF(lean.X * 1.3 + sin(e.clock * 61) * shake, BASE + n.hop * 0.5, lean.Z * 1.3 + sin(e.clock * 53) * shake) * CFrame.fromEulerAnglesYXZ(lean.Z, n.turn, -lean.X)
	n.at = at
	local s = n.squash - 0.07 * tight + 0.1 * swell
	local kx, ky = 1 - s * 0.55 + swell * 0.08, 1 + s
	local grow = V3(kx, ky, kx)
	-- Крышка приоткрыта тем больше, чем больше ударов: из щели бьёт свет.
	local gap = n.lid + (if u > 0.55 then 0.05 + 0.1 * u else 0) * (1 - tight)
	local lift = CF(n.split) * CF(0, gap * 0.5, 0) * A(gap * 0.16, 0, gap * 0.12) * CF(-n.split)
	local sized = abs(s - (n.sized or 9)) > 0.002
	if sized then
		n.sized = s
	end
	for _, b in n.base do
		local place = if b.cap then lift * b.at else b.at
		if sized then
			b.part.Size = b.size * grow
		end
		table.insert(Rig.moveParts, b.part)
		table.insert(Rig.moveFrames, e.stage * at * CF(place.Position * grow) * place.Rotation)
	end
	-- Свет: волна от точки удара бежит по трещинам, потом они тлеют цветом редкости.
	local color: Color3 = n.color or WHITE
	local breath = 0.5 + 0.5 * sin(e.clock * (4 + 5 * u))
	local age = if n.wave then e.clock - n.wave else 9
	for _, c in n.cracks do
		local show = clamp((e.clock - c.start) / 0.07, 0, 1)
		local place = if c.cap then lift * c.at else c.at
		local far = if n.from then (c.at.Position - n.from).Magnitude else 0
		local ring = max(0, 1 - abs(age * 16 - far) / 1.6)
		c.glow.Color = color:Lerp(WHITE, clamp(0.05 + ring + 0.15 * breath * u + swell, 0, 1))
		if show < 1 or not c.done then
			c.done = show >= 1
			local fat = 0.4 + 0.6 * show
			c.dark.Size = V3(c.wide * fat, 0.1, c.long * show + 0.01)
			c.glow.Size = V3(c.wide * 0.38 * fat, 0.1, c.long * show + 0.01)
		end
		local slide = CF(0, 0, c.long * (1 - show) / 2)
		local base = e.stage * at * CF(place.Position * grow) * place.Rotation * slide
		c.dark.CFrame, c.glow.CFrame = base * CF(0, -0.02, 0), base * CF(0, 0.004, 0)
	end
	for _, w in n.holes do
		local bright = 0.35 * breath + 0.4 * n.heat + swell
		local flat = { n.main:Lerp(BLACK, 0.78):Lerp(color, 0.18 + 0.2 * bright), color:Lerp(BLACK, clamp(0.42 - 0.35 * bright, 0, 1)), color:Lerp(WHITE, clamp(0.3 + 0.5 * bright, 0, 1)) }
		for _, p in w.parts do
			local place = if w.cap then lift * p[2] else p[2]
			p[1].CFrame = e.stage * at * CF(place.Position * grow + w.out * (0.3 * max(0, s))) * place.Rotation
			if p[3] then
				p[1].Color = flat[p[3]]
			end
		end
	end
	n.after = (n.after or 0) * exp(-dt * 4)
	e.light.Color = color
	e.light.Brightness = if e.shell then (0.12 + 0.5 * u) * (0.7 + 0.3 * breath) * (1 - 0.6 * tight) + n.heat * 0.7 + 1.6 * swell + 2 * n.after else 2.5 * n.after
	if e.phase == "egg" or e.phase == "brace" then
		inside(e, dt)
	end
	tumble(e, dt)
	-- Макушка.
	local cap = n.cap
	if cap and cap.t < 9 then
		cap.t += dt
		cap.v -= V3(0, 62 * dt, 0)
		local p = cap.at.Position + cap.v * dt
		if p.Y < 0.7 and cap.v.Y < 0 then
			cap.v = V3(cap.v.X * 0.5, if cap.v.Y < -8 then -cap.v.Y * 0.35 else 0, cap.v.Z * 0.5)
			cap.spin *= 0.45
			p = V3(p.X, 0.7, p.Z)
			if cap.v.Y == 0 and cap.v.Magnitude < 1 then
				cap.t = 10
			end
			Sound.play("land", 1.6, 0.3)
		end
		cap.at = CF(p) * A(cap.spin.X * dt, cap.spin.Y * dt, cap.spin.Z * dt) * cap.at.Rotation
		for _, one in cap.parts do
			one[1].CFrame = e.stage * cap.at * one[2]
		end
	end
end

return Egg
