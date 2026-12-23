--!strict
-- Сияние ступени: у каждой ступени три вида, какой из них в игре, говорит PICK.
-- Всё сияние зверя это одна модель aura_* со скелетом (tools/sculpt/auras.py): бабочка, перо, язык пламени сидят на своих костях, поэтому на телефоне это две-три детали.
-- Мерки: 10 единиц это рост зверя, X вправо, Y вверх, Z назад, ноль на земле под зверем. Числа ниже в этих единицах.
-- Кольца и круги сюда не возвращать: владелец их забраковал. Что стоит на земле, держится за землю, а не за тело: от дыхания оно не качается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Models = ReplicatedStorage:WaitForChild("Models")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Crest: { [string]: any } = require(script.Parent.Crest)

local Aura = {}
-- Выбранный вид ступени: 1, 2 или 3. nil: прежнее свечение Fx.tier.
Aura.PICK = {
	mythic = nil,
	apocalyptic = nil,
	celestial = nil,
	eternal = nil,
} :: { [string]: number? }

local sin, cos, abs, max, min, exp, pi, clamp, noise = math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.pi, math.clamp, math.noise
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local UP, SIDE = Vector3.yAxis, Vector3.xAxis
local FAR, GONE = 90, 280 -- дальше FAR от камеры реже считаю и гашу частицы, дальше GONE сияния нет
local AWAY = CF(0, -40, 0) -- сюда убирается то, что сейчас не нужно

type Aura = {
	rig: any, fx: { any }, nodes: { { [string]: any } }, off: { { [string]: Vector3 } }, core: Part, dots: { Attachment }, dust: { ParticleEmitter },
	s: number, -- единица в studs
	w: number, l: number, -- половина ширины и длины тела
	t: number, dt: number, tick: number, seed: number, rnd: Random,
	ground: CFrame, back: CFrame, mid: Vector3, go: number, speed: number, up: number, turn: number,
	step: (any) -> (), x: any, wait: number, tall: number, ridge: number?, head: number,
	view: number, -- поворот от зверя к камере, сглаженный
}

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Выскакивает с перехлёстом.
local function pop(u: number): number
	u = clamp(u, 0, 1) - 1
	return 1 + 2.6 * u * u * u + 1.6 * u * u
end
-- Ставит ось Y вдоль up, лицо по возможности к -Z.
local function grow(at: Vector3, up: Vector3): CFrame
	up = up.Unit
	local x = SIDE - up * SIDE:Dot(up)
	return CFrame.fromMatrix(at, if x.Magnitude > 0.05 then x.Unit else Vector3.zAxis, up)
end
-- Ставит ось Z вдоль back, верх около up.
local function trail(at: Vector3, back: Vector3, up: Vector3): CFrame
	local z = back.Unit
	local x = up:Cross(z)
	x = if x.Magnitude > 0.02 then x.Unit else SIDE
	return CFrame.fromMatrix(at, x, z:Cross(x), z)
end

-- ---------- основа ----------

-- Кость name модели k на место at (в единицах, от земли под зверем). Для костей, которые растут прямо из корня.
local function put(a: Aura, k: number, name: string, at: CFrame)
	a.nodes[k][name].rot = at - at.Position + at.Position * a.s - a.off[k][name]
end
-- То же для места в мире: след остаётся на земле, когда зверь убежал.
local function pin(a: Aura, k: number, name: string, world: CFrame)
	a.nodes[k][name].rot = a.back * world - a.off[k][name]
end
local function turn(a: Aura, k: number, name: string, by: CFrame)
	a.nodes[k][name].rot = by
end
-- Точка на теле зверя, в единицах.
local function spot(a: Aura, p: { any }): Vector3
	local rig = a.rig
	return a.back * (rig:node(p[1]) * (V3(p[2], p[3], p[4]) * rig.scale)) / a.s
end
-- Место на земле в мире.
local function floor(a: Aura, x: number, z: number, yaw: number): CFrame
	local deck = a.rig.deck
	return a.ground * CF(x * a.s, if deck and abs(x) * a.s > deck.half then -deck.high else 0, z * a.s) * ANG(0, yaw, 0)
end
-- Зверь на дорожке: что растёт из земли, отодвигается за её борт, на пол площадки.
local function aside(a: Aura, x: number): number
	local deck = a.rig.deck
	return if deck then math.sign(x) * max(abs(x), deck.half / a.s + 1.6) else x
end

local function dust(a: Aura, at: number?, d: any): ParticleEmitter
	d.size *= a.s * 10
	d.speed *= a.s * 10
	d.up = (d.up or 0) * a.s * 10
	local parent: Instance = a.core
	if at then
		if not a.dots[at] then
			a.dots[at] = Instance.new("Attachment")
			a.dots[at].Parent = a.core
		end
		parent = a.dots[at]
	end
	local e = Make.soft(parent, d)
	table.insert(a.dust, e)
	return e
end
local function dot(a: Aura, i: number, at: Vector3)
	a.dots[i].Position = (at - a.mid) * a.s
end

-- ---------- мифический ----------

-- 1. Рой бабочек: каждая летит куда хочет, садится на спину, складывает крылья и снова взлетает. На бегу летят рядом стайкой.
local function flies(a: Aura)
	a.x = {}
	for i = 1, 7 do
		a.x[i] = { p = V3((if i % 2 == 0 then 1 else -1) * (a.w + 2 + i * 0.4), 4 + i * 0.8, (i - 4) * 0.35 * a.l), v = Vector3.zero, left = i * 0.35, ph = i * 1.3, yaw = i * 0.9, open = 0, seat = nil, name = "F" .. i }
	end
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FF8CF0", "C24DFF" }, size = 0.07, rate = 7, life = 1.1, speed = 0.03, up = -0.12, glow = 0.7, spin = 60 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FF8CF0", "C24DFF" }, size = 0.07, rate = 7, life = 1.1, speed = 0.03, up = -0.12, glow = 0.7, spin = 60 })
	a.step = function()
		local dt, r, go = a.dt, a.rnd, a.go
		local line = Crest[a.rig.id]
		local seated = 0
		for _, f in a.x do
			seated += if f.seat then 1 else 0
		end
		for i, f in a.x do
			f.left -= dt
			if f.seat and go > 0.25 then
				f.seat, f.left = nil, 0
			end
			if f.left <= 0 then
				if not f.seat and go < 0.15 and seated < 3 and r:NextNumber() < 0.6 then
					local k = r:NextInteger(2, 8)
					local free = true
					for _, o in a.x do
						free = free and not (o.seat and abs(o.seat - k) < 2)
					end
					if free then
						f.seat, f.left, f.turn = k, 3.5 + r:NextNumber() * 3, r:NextNumber(-0.9, 0.9)
						seated += 1
					end
				elseif f.seat then
					f.seat = nil
					seated -= 1
				end
				if not f.seat then
					local side = if r:NextNumber() < 0.75 then math.sign(f.p.X) else -math.sign(f.p.X)
					f.goal = V3(side * (a.w + 2.2 + r:NextNumber() * 2.8), 2.8 + r:NextNumber() * (a.tall - 0.5), r:NextNumber(-0.9, 0.95) * a.l + go * a.l * 0.6)
					f.left = 0.8 + r:NextNumber() * 1.3
				end
			end
			local goal = f.goal or f.p
			local perch = f.seat and spot(a, line[f.seat])
			if perch then
				goal = perch + V3(0, 0.12, 0)
			else
				-- Через тело не летит: огибает сверху.
				if abs(f.p.X) < a.w + 0.8 and abs(f.p.Z) < a.l and f.p.Y < a.tall + 1.2 then
					goal = V3(goal.X, a.tall + 3, goal.Z)
				end
				for _, o in a.x do
					local d = f.p - o.p
					if o ~= f and d.Magnitude < 3 then
						goal += d * (3 - d.Magnitude)
					end
				end
				goal += V3(sin(a.t * 2.1 + i * 2) * 0.7, sin(a.t * 3.3 + i) * 0.8, cos(a.t * 1.7 + i * 3) * 0.7)
			end
			local gap = goal - f.p
			local near = perch and gap.Magnitude < 0.45
			if near then
				f.p, f.v = f.p + gap * (1 - exp(-dt * 14)), Vector3.zero
			else
				f.v += (gap * (if perch then 10 else 7) - f.v * (if perch then 5 else 3.2)) * dt
				f.v = if f.v.Magnitude > 13 then f.v.Unit * 13 else f.v
				f.p += f.v * dt
			end
			f.open += ((if near then 1 else 0) - f.open) * (1 - exp(-dt * 7))
			-- Взмах сильнее на подъёме, на спуске парит.
			f.ph += dt * (15 + clamp(f.v.Y, -4, 6) * 0.9 + go * 5)
			local beat = sin(f.ph)
			local fly = 0.3 + (0.95 - 0.35 * clamp(-f.v.Y / 5, 0, 1)) * beat
			local rest = 0.85 + 0.5 * sin(a.t * 1.7 + i * 2.2) * abs(sin(a.t * 0.6 + i))
			local wing = fly + (rest - fly) * f.open
			local flat = V3(f.v.X, 0, f.v.Z)
			local want = if near then f.turn elseif go > 0.3 then -f.v.X * 0.07 elseif flat.Magnitude > 0.6 then math.atan2(-flat.X, -flat.Z) else f.yaw
			f.yaw += ((want - f.yaw + pi) % (2 * pi) - pi) * (1 - exp(-dt * 6))
			put(a, 1, f.name, CF(f.p + V3(0, (1 - f.open) * beat * -0.16, 0)) * ANG(0, f.yaw, 0) * ANG((1 - f.open) * (0.5 - 0.25 * go), 0, clamp(-f.v.X * 0.03, -0.4, 0.4)))
			turn(a, 1, f.name .. "A", ANG(0, 0, wing))
			turn(a, 1, f.name .. "B", ANG(0, 0, -wing))
		end
		dot(a, 1, a.x[1].p)
		dot(a, 2, a.x[3].p)
	end
end

-- 2. Аметист прорастает вокруг лап: кристалл пробивает землю, выбивает осколки, стоит и уходит обратно, а рядом лезет другой.
local GEM = { { 2.35, 1 }, { -2.2, 0.95 }, { 1.75, 1.05 }, { -1.65, 1 }, { 2.95, 1.25 }, { -0.95, 1.05 }, { 1.05, 1.1 }, { -2.8, 1.3 }, { -1.25, 1.5 } } -- угол от морды и удаление
local function gems(a: Aura)
	a.x = { gem = {}, bit = {}, next = 1 }
	for i = 1, 9 do
		a.x.gem[i] = { mode = 0, left = 0.12 * i, name = "G" .. i }
		put(a, 1, "G" .. i, AWAY)
	end
	for i = 1, 10 do
		a.x.bit[i] = { left = 0, name = "H" .. i }
		put(a, 1, "H" .. i, AWAY)
	end
	local e = dust(a, nil, { tex = "star", colors = { "FFFFFF", "FFB3F5", "C24DFF" }, size = 0.085, rate = 9, life = 1.4, speed = 0.02, up = 0.1, glow = 0.8, spin = 40 })
	a.core.Size = V3(a.w * 2 + 5, 5, a.l * 2 + 4) * a.s
	e.Rate = 9
	a.step = function()
		local dt, r, go = a.dt, a.rnd, a.go
		for i, g in a.x.gem do
			g.left -= dt
			if g.mode == 2 and go > 0.3 and g.left > 0.3 then -- зверь сорвался с места: стоявшие друзы отпускаю
				g.left = 0.3 * r:NextNumber()
				g.all = max(g.left, 0.01)
			end
			if g.left <= 0 then
				g.mode = (g.mode + 1) % 4 -- 0 ждёт, 1 растёт, 2 стоит, 3 уходит
				if g.mode == 1 then
					local q = GEM[i]
					local x, z = sin(q[1]) * (a.w + 1.9) * q[2], -cos(q[1]) * (a.l + 1.1) * q[2]
					if go > 0.3 then
						x, z = (if i % 2 == 0 then 1 else -1) * (a.w + 1.3 + r:NextNumber()), a.l * 0.3 - a.speed * 0.2 / a.s -- пробивается впереди, на виду оказывается уже рядом
					end
					x = aside(a, x)
					g.lean = V3(x, 0, z).Unit * r:NextNumber(0.2, 0.42)
					g.at = floor(a, x + math.sign(x) * r:NextNumber(0, 0.6), z + r:NextNumber(-0.4, 0.4), 0)
					g.spin, g.deep, g.sunk = r:NextNumber(0, 6), 6.6, if go > 0.3 then 2.4 else 0 -- на трассе только верхушки: высокие друзы спутаешь с препятствием
					g.left = if go > 0.3 then 0.15 else 0.42
					for _ = 1, 2 do
						local b = a.x.bit[a.x.next]
						a.x.next = a.x.next % 10 + 1
						b.p, b.v, b.left, b.at = V3(0, 0.6, 0), V3(r:NextNumber(-5, 5), r:NextNumber(9, 14), r:NextNumber(-5, 5)) + g.lean * 6, 1.2, g.at
					end
				elseif g.mode == 2 then
					g.left = if go > 0.3 then 0.25 else r:NextNumber(3.5, 7)
				elseif g.mode == 3 then
					g.left = if go > 0.3 then 0.3 else 0.8
				else
					g.left = r:NextNumber(0.1, 0.7) * (1 - 0.8 * go)

				end
				g.all = g.left
			end
			if g.mode == 0 then
				turn(a, 1, g.name, AWAY)
			else
				local u = 1 - g.left / g.all
				local down = if g.mode == 1 then 1 - pop(u) elseif g.mode == 3 then ease(u) ^ 1.6 else 0
				-- Стоящий чуть звенит, когда рядом вырос сосед.
				local ring = if g.mode == 2 then 0.05 * exp(-u * g.all * 5) * sin(u * g.all * 40) else 0
				pin(a, 1, g.name, g.at * CF(0, -(down * g.deep + g.sunk) * a.s, 0) * grow(Vector3.zero, UP + g.lean) * ANG(ring, g.spin, ring))
			end
		end
		for i, b in a.x.bit do
			if b.left > 0 then
				b.left -= dt
				b.v -= V3(0, 34, 0) * dt
				b.p += b.v * dt
				if b.p.Y < 0 and b.v.Y < 0 then
					b.v = V3(b.v.X * 0.5, -b.v.Y * 0.35, b.v.Z * 0.5)
					b.p = V3(b.p.X, 0, b.p.Z)
				end
				if b.left <= 0 then
					turn(a, 1, b.name, AWAY)
				else
					pin(a, 1, b.name, b.at * CF(b.p * a.s - V3(0, max(0, 0.25 - b.left) * 3 * a.s, 0)) * ANG(b.left * 9 + i, b.left * 5, 0))
				end
			end
		end
	end
end

-- 3. Две шёлковые ленты растут с плеч, поднимаются дугой над спиной и текут назад. Волна бежит от плеча к кисти, лента при этом поворачивается то лицом, то изнанкой.
local function silk(a: Aura)
	local P = {}
	local line = Crest[a.rig.id]
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFB3F5" }, size = 0.075, rate = 6, life = 1.2, speed = 0.03, up = -0.05, glow = 0.7, spin = 30 })
	a.step = function()
		local t, go = a.t, a.go
		local root = (spot(a, line[3]) + spot(a, line[4])) / 2
		for k = 1, 2 do
			local side = if k == 1 then 1 else -1
			local name = if k == 1 then "A" else "B"
			local lag = if k == 1 then 0 else 1.9
			local w = a.w
			-- Опорные точки покоя и бега, между ними по go.
			local c0 = root + V3(side * w * 0.5, -0.5, 0)
			local c1 = c0 + V3(side * (1.5 + w * 0.3), 3.6 + 0.5 * sin(t * 0.8 + lag), -0.8):Lerp(V3(side * 1.4, 1.4, 1.5), go)
			local c2 = c0 + V3(side * (2.6 + w * 0.6), 5.2 + 0.7 * sin(t * 0.7 + lag + 1), 4.2):Lerp(V3(side * 2.3, 1.9, 6), go)
			local c3 = c0 + V3(side * (1.4 + w * 0.6), 0.6 + 0.8 * sin(t * 0.9 + lag + 2), 8.2):Lerp(V3(side * 1.8, 1.0, 11), go)
			local c4 = c0 + V3(side * (3.0 + w * 0.6), 1.6 + 1.1 * sin(t * 1.0 + lag + 3), 11.5):Lerp(V3(side * 2.6 - a.turn * 3, 1.6, 15.5), go)
			local rate, size = 2.3 + 7 * go, 1 - 0.35 * go
			for i = 0, 11 do
				local u = i / 11
				local v = 1 - u
				local p = c0 * (v * v * v * v) + c1 * (4 * v * v * v * u) + c2 * (6 * v * v * u * u) + c3 * (4 * v * u * u * u) + c4 * (u * u * u * u)
				local swell = size * min(1, u * 2.2)
				P[i] = p + V3(sin(u * 5.2 - t * rate * 0.8 + lag) * 0.75, sin(u * 6.5 - t * rate + lag * 1.4) * 0.95, 0) * swell
			end
			for i = 0, 11 do
				local along = P[min(11, i + 1)] - P[max(0, i - 1)]
				local twist = side * (0.35 + 0.95 * sin(i * 0.33 - t * (0.9 + 1.6 * go) + lag))
				put(a, 1, name .. (i + 1), trail(P[i], along, UP) * ANG(0, 0, twist))
			end
			if k == 1 then
				dot(a, 1, P[11])
			end
		end
	end
end

-- ---------- апокалипсис ----------

local function fire(a: Aura, wide: number, tall: number, deep: number)
	a.core.Size = V3(wide, tall, deep) * a.s
	dust(a, nil, { tex = "ember", colors = { "FFF0A0", "FF6A1F", "C81F10" }, size = 0.045, rate = 16, life = 1.3, speed = 0.06, up = 0.5, glow = 0.8, spin = 120 })
end

-- 1. Горящая грива: языки сидят по хребту на своих костях, по ним волной бежит вспышка, от верхушек отрываются клочья. На бегу ложатся назад.
local function mane(a: Aura)
	local line = Crest[a.rig.id]
	local P, N = {}, {}
	a.x = {}
	for i = 1, 6 do
		a.x[i] = { left = i * 0.13, name = "L" .. i }
		put(a, 1, "L" .. i, AWAY)
	end
	fire(a, a.w, 2, a.l * 1.6)
	a.step = function()
		local t, go, dt = a.t, a.go, a.dt
		for k = 1, 8 do
			P[k] = spot(a, line[k])
		end
		for k = 1, 8 do
			local d = P[min(8, k + 1)] - P[max(1, k - 1)]
			local n = V3(0, d.Z, -d.Y)
			n = if n.Magnitude > 0.05 then n.Unit else UP
			N[k] = if n:Dot(P[k] - a.mid) < -0.3 then -n else n
		end
		-- Вспышка идёт от темени к хвосту раз в три секунды.
		local wave = (t % 3.1) / 1.0 * 1.5 - 0.25
		for i = 1, 10 do
			local f = 1 + (i - 1) / 9 * 6.6
			local k = math.floor(f)
			local p, n = P[k]:Lerp(P[k + 1], f - k), N[k]:Lerp(N[k + 1], f - k)
			local near = (wave - i / 10) * 4.5
			local flare = exp(-near * near)
			local live = 0.5 + 0.5 * noise(t * 2.2, i * 7.1, a.seed)
			local long = ({ 3.4, 4.6, 5.2, 4.9, 4.6, 4.3, 4.0, 3.6, 3.1, 2.7 })[i]
			local up = (n + V3(0, 0.25, 0.3 + 1.15 * go + 0.25 * sin(t * 1.3 + i * 0.5))).Unit
			local deep = long * (0.44 - 0.26 * live - 0.3 * flare)
			local beat = t * (8.3 + (i % 3) * 0.7)
			put(a, 1, `M{i}A`, grow(p - up * deep, up) * ANG(0.1 * sin(beat * 0.6 + i), i * 1.7 + 0.3 * sin(t * 1.1 + i), 0.13 * sin(beat * 0.7 + i * 2)))
			turn(a, 1, `M{i}B`, ANG(0.14 * sin(beat - 0.9 + i), 0, 0.2 * sin(beat - 1 + i * 2)))
			turn(a, 1, `M{i}C`, ANG(0.2 * sin(beat - 1.9 + i), 0, 0.34 * sin(beat - 2 + i * 2)))
			-- Малые языки по бокам вспыхивают сами по себе и прячутся в шерсть.
			for q, name in { "N", "O" } do
				local side = if q == 1 then 1 else -1
				local on = 0.5 + 0.5 * sin(t * (3.4 + i % 3) + i * 2.4 + q * 1.7)
				local out = (up + V3(side * (0.5 + 0.2 * sin(beat * 0.5 + q)), 0, 0)).Unit
				put(a, 1, name .. i, grow(p + V3(side * min(a.w * 0.42, 1.1), -0.5, 0) - out * (long * 0.4 * (1 - on * 0.75 - 0.4 * flare)), out) * ANG(0, i + q, 0.22 * sin(beat + q * 2)))
			end
		end
		for i, c in a.x do
			c.left -= dt
			if c.left <= 0 then
				c.left = 0.45 + a.rnd:NextNumber() * 0.4
				c.all = c.left
				local k = a.rnd:NextInteger(2, 7)
				c.p, c.v = P[k] + N[k] * 2.6, V3(a.rnd:NextNumber(-1, 1), 5.5 - 2 * go, 1.5 + 11 * go)
			end
			if c.p then
				c.p += c.v * dt
				local u = 1 - c.left / c.all
				-- Догорает, повернувшись ребром вверх и уменьшаясь за спиной языка.
				put(a, 1, c.name, grow(c.p, c.v + V3(sin(t * 11 + i) * 2, 0, 0)) * ANG(0, u * 5 + i, 0))
			end
		end
	end
end

-- 2. Следы лавы: каждая лапа ломает землю, в трещинах вспыхивает лава, из них бьёт огонь. Разлом стоит на земле раскалённый, потом проваливается.
local function lava(a: Aura)
	a.x = { mark = {}, jet = {}, next = 1, spurt = 1, leg = 1, left = 0 }
	for i = 1, 8 do
		a.x.mark[i] = { age = 99, life = 1, c = "C" .. i, g = "G" .. i, h = "H" .. i }
	end
	for i = 1, 10 do
		a.x.jet[i] = { age = 9, life = 1, a = `W{i}A`, b = `W{i}B` }
	end
	fire(a, a.w * 2.4, 1, a.l * 2)
	local function stamp(at: CFrame, life: number)
		local m = a.x.mark[a.x.next]
		a.x.next = a.x.next % 8 + 1
		m.at, m.age, m.life, m.seed = at, 0, life, a.rnd:NextNumber(0, 6)
		for _ = 1, 3 do
			local j = a.x.jet[a.x.spurt]
			a.x.spurt = a.x.spurt % 10 + 1
			local q, r = a.rnd:NextNumber(0, 6.28), a.rnd:NextNumber(0.9, 2.1)
			j.m, j.off, j.age, j.life = m, CF(cos(q) * r * a.s, 0, sin(q) * r * a.s), -a.rnd:NextNumber(0, 0.12), a.rnd:NextNumber(0.7, 1.15)
		end
	end
	local feet = {}
	a.step = function()
		local dt, x, go = a.dt, a.x, a.go
		if #feet == 0 then
			local b = a.rig.anim.b
			for _, l in if b then b.legs else {} do
				if l.down then
					table.insert(feet, { l.a.X / a.s, l.a.Z / a.s })
				end
			end
			if #feet < 2 then
				for i = 1, 4 do
					feet[i] = { (if i % 2 == 0 then 1 else -1) * a.w * 0.6, (if i > 2 then 1 else -1) * a.l * 0.45 }
				end
			end
		end
		-- Земля трескается под лапами по очереди: на бегу с каждым шагом, стоя раз в секунду.
		x.left -= dt
		if x.left <= 0 then
			x.leg = x.leg % #feet + 1
			local f = feet[x.leg]
			local deck = a.rig.deck
			local run = go > 0.3 or deck ~= nil
			x.left = if deck then 0.24 elseif run then 0.1 else 0.8
			if a.up < 0.5 then
				stamp(floor(a, f[1] + math.sign(f[1]) * (if deck then 0 elseif run then 1.1 else 1.7), f[2] + math.sign(f[2]) * (if run then 0.4 else 1) - (if run then a.speed * 0.05 / a.s else 0), a.rnd:NextNumber(0, 6.28)), if deck then min(1, (deck.tail + f[2] * a.s) / max(a.speed, 8) - 0.1) elseif run then 0.8 else 3.4)
			end
		end
		for _, m in x.mark do
			m.age += dt
			if a.rig.deck and m.at then -- полотно уносит разлом назад
				m.at += a.ground.LookVector * (-a.speed * dt)
			end
			if not m.at or m.age > m.life then
				for _, n in { m.c, m.g, m.h } do
					turn(a, 1, n, AWAY)
				end
				continue
			end
			local u, left = m.age, m.life - m.age
			local rise, gone = pop(u / 0.16), ease(1 - left / min(0.9, m.life * 0.4))
			local slow = if m.life < 2 then 0.35 else 1
			local pulse = 0.06 * sin(a.t * 3.4 + m.seed)
			local base = m.at * CF(0, -gone * 1.5 * a.s, 0)
			pin(a, 1, m.c, base * CF(0, (rise - 1) * 1.4 * a.s, 0))
			-- Лава стоит в трещинах, пока разлом жив: без неё корка читалась бы кольцом камней.
			pin(a, 1, m.g, base * CF(0, ((1 - ease(u / (1.2 * slow))) * 0.16 - 0.06 + pulse) * a.s, 0))
			pin(a, 1, m.h, base * CF(0, (0.2 * (1 - ease(u / (0.8 * slow))) - 0.1 - 0.22 * ease((u - m.life * 0.55) / (m.life * 0.3)) + pulse) * a.s, 0))
		end
		for i, j in x.jet do
			j.age += dt
			local u = j.age / j.life
			if not j.m or u < 0 or u > 1 or j.m.age > j.m.life then
				turn(a, 1, j.a, AWAY)
				continue
			end
			local high = if u < 0.25 then pop(u / 0.25) else 1 - ease((u - 0.25) / 0.75)
			pin(a, 1, j.a, j.m.at * j.off * CF(0, (high - 1) * 4.2 * a.s, 0) * ANG(0.5 * go + 0.12 * sin(a.t * 13 + i), i, 0.16 * sin(a.t * 11 + i)))
			turn(a, 1, j.b, ANG(0, 0, 0.45 * sin(a.t * 13 + i * 2 - 1)))
		end
	end
end

-- 3. Метеоры: угли падают рядом со зверем по косой, пробивают землю, разбрасывают осколки и догорают в своём кратере.
local METEOR = { { 1.95, 1.25 }, { -2.35, 1.2 }, { 1.2, 1.35 }, { -1.5, 1.4 }, { 3.0, 1.3 } }
local function meteors(a: Aura)
	a.x = { rock = {}, bit = {}, next = 1 }
	for i = 1, 5 do
		a.x.rock[i] = { mode = 0, left = 0.1 + i * 0.62, name = "R" .. i, k = "K" .. i, j = "J" .. i, all = 1 }
	end
	for i = 1, 10 do
		a.x.bit[i] = { left = 0, name = "S" .. i }
		put(a, 1, "S" .. i, AWAY)
	end
	for i = 1, 2 do
		dust(a, i, { tex = "ember", colors = { "FFF0A0", "FF6A1F", "C81F10" }, size = 0.05, rate = 20, life = 0.8, speed = 0.12, up = 0.1, glow = 0.8, spin = 120 })
	end
	a.step = function()
		local dt, r, go = a.dt, a.rnd, a.go
		for i, m in a.x.rock do
			m.left -= dt
			if m.left <= 0 then
				m.mode = (m.mode + 1) % 4 -- 0 ждёт, 1 падает, 2 горит, 3 уходит в землю
				if m.mode == 1 then
					local q = METEOR[i]
					local angle, far = q[1] + r:NextNumber(-0.25, 0.25), q[2]
					m.x, m.z = sin(angle) * (a.w + 2.2) * far, -cos(angle) * (a.l + 1.2) * far
					if go > 0.3 then
						m.x, m.z = (if i % 2 == 0 then 1 else -1) * (a.w + 1.8 + r:NextNumber()), a.l * r:NextNumber(-0.4, 0.3)
					end
					m.x = aside(a, m.x)
					m.from = V3(math.sign(m.x) * r:NextNumber(0.25, 0.5), 1, r:NextNumber(0.35, 0.6)).Unit
					m.left = if go > 0.3 then 0.45 else 0.75
				elseif m.mode == 2 then
					m.at, m.left = floor(a, m.x, m.z, i * 1.3), if go > 0.3 then 0.5 else r:NextNumber(1.5, 2.3)
					for _ = 1, 4 do
						local b = a.x.bit[a.x.next]
						a.x.next = a.x.next % 10 + 1
						local w = r:NextNumber(0, 6.28)
						b.p, b.v, b.left, b.at = V3(0, 0.3, 0), V3(cos(w) * 6, r:NextNumber(8, 15), sin(w) * 6), 0.9, m.at
					end
				elseif m.mode == 3 then
					m.left = 0.7
				else
					m.left = r:NextNumber(0.2, 1.1)
				end
				m.all = m.left
			end
			local u = 1 - m.left / m.all
			local beat = a.t * 17 + i * 2
			for q, n in { "A", "B", "C" } do
				turn(a, 1, m.name .. n, ANG(0.09 * q * sin(beat - q * 1.2), 0, 0.09 * q * sin(beat * 0.8 - q)))
			end
			if m.mode == 1 then
				local p = V3(m.x, 0.2, m.z) + m.from * (17 * (1 - u * (0.55 + 0.45 * u)))
				put(a, 1, m.name, grow(p, m.from))
				turn(a, 1, m.k, AWAY)
				turn(a, 1, m.j, AWAY)
				if i <= 2 then
					dot(a, i, p)
				end
			elseif m.mode == 0 then
				turn(a, 1, m.name, AWAY)
			else
				local age = if m.mode == 2 then u * m.all else 9
				local down = if m.mode == 3 then ease(u) else 0
				-- Упал: пламя выпрямилось вверх и осело, камень вошёл в землю наполовину.
				local lean = UP:Lerp(a.ground:VectorToWorldSpace(m.from), exp(-age * 7))
				local fall = min(1.2, age * 1.1) + down * 5.2
				pin(a, 1, m.name, CF(m.at.Position) * CF(0, (0.25 - fall) * a.s, 0) * grow(Vector3.zero, lean))
				pin(a, 1, m.k, m.at * CF(0, (pop(age / 0.14) - 1 - down * 1.1) * a.s, 0))
				pin(a, 1, m.j, m.at * CF(0, (0.02 + 0.03 * sin(a.t * 6 + i) - 0.12 * ease(age / 2) - down * 1.1) * a.s, 0))
			end
		end
		for i, b in a.x.bit do
			if b.left > 0 then
				b.left -= dt
				b.v -= V3(0, 36, 0) * dt
				b.p += b.v * dt
				if b.left <= 0 or b.p.Y < -0.4 then
					b.left = 0
					turn(a, 1, b.name, AWAY)
				else
					pin(a, 1, b.name, b.at * CF(b.p * a.s) * ANG(b.left * 12, i, 0))
				end
			end
		end
	end
end

-- ---------- целестиал ----------

-- 1. Крылья из света. Взмах редкий: сильно вниз, мягко вверх, долгая пауза. Перья отстают от плеча и гнутся. На бегу крылья прижаты назад, в прыжке раскрываются.
local BEAT = { { 0, 1.02 }, { 0.11, 1.12 }, { 0.26, 0.2 }, { 0.5, 1.08 }, { 0.62, 1.0 }, { 1, 1.02 } }
local function flap(u: number): number
	u %= 1
	for i = 2, #BEAT do
		local p, q = BEAT[i - 1], BEAT[i]
		if u <= q[1] then
			return p[2] + (q[2] - p[2]) * ease((u - p[1]) / (q[1] - p[1]))
		end
	end
	return 1
end
local function wings(a: Aura)
	local line = Crest[a.rig.id]
	a.x = { fold = 0, air = 0, was = { 0, 0 } }
	dust(a, 1, { tex = "petal", colors = { "FFFFFF", "BDE8FF" }, size = 0.055, rate = 4, life = 2, speed = 0.03, up = -0.1, glow = 0.4, spin = 90 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FFF0A8", "5CC8FF" }, size = 0.09, rate = 6, life = 1.3, speed = 0.03, glow = 0.8 })
	a.step = function()
		local t, x, dt = a.t, a.x, a.dt
		x.air += ((if a.up > 1.2 then 1 else 0) - x.air) * (1 - exp(-dt * 9))
		x.fold += (a.go * (1 - x.air) - x.fold) * (1 - exp(-dt * 6))
		local root = spot(a, line[4])
		local fold, air = x.fold, x.air
		for k, side in { 1, -1 } do
			local tag = if k == 1 then "A" else "B"
			local u = t / 4.4 + (if k == 1 then 0 else 0.012)
			-- high: насколько крыло поднято; back: насколько отведено назад.
			local function high(late: number): number
				local idle = flap(u - late)
				local run = 0.72 + 0.1 * sin(t * 8 - late * 9)
				return idle + (run - idle) * fold + (0.42 - idle) * air
			end
			local h0, h1, h2 = high(0), high(0.02), high(0.045)
			local bend = clamp((h2 - high(0.075)) * 2.6, -0.55, 0.55)
			local back = 0.42 + 0.62 * fold - 0.2 * air
			local function out(h: number, b: number): Vector3
				return V3(side * cos(h) * cos(b), sin(h), cos(h) * sin(b))
			end
			local d0, d1 = out(h0 + 0.15, back * 0.7), out(h1 - 0.12 + 0.2 * fold, back + 0.15)
			local shoulder = root + V3(side * a.w * 0.22, -0.35, 0)
			local elbow = shoulder + d0 * 2.7
			local wrist = elbow + d1 * 2.5
			put(a, 1, "T" .. tag, grow(shoulder, d0))
			-- Плоскость крыла: вдоль и назад-вниз.
			local d2 = out(h2, back + 0.1)
			local rear = (V3(0, -0.55 + 0.25 * fold, 1) - d2 * d2:Dot(V3(0, -0.55 + 0.25 * fold, 1))).Unit
			local face = (d2:Cross(rear) * side).Unit
			local function plume(name: string, at: Vector3, angle: number, lift: number, tilt: number)
				local along = d2 * cos(angle) + rear * sin(angle)
				put(a, 1, name .. tag, CFrame.fromMatrix(at + face * lift, along:Cross(face), along, face) * ANG(tilt, 0, 0))
			end
			local spread = (1 - 0.42 * fold) * (1 + 0.1 * air)
			for i = 1, 6 do
				local f = (i - 1) / 5
				local shake = 0.025 * sin(t * 5 + i * 1.4) * (1 + 2 * fold)
				plume("P" .. i, wrist - d1 * (0.42 * (i - 1) * 0.6), (0.12 + 1.12 * f) * spread + shake + 0.3 * fold, 0.07 * i, 0)
				turn(a, 1, `Q{i}{tag}`, ANG(-bend * side * side * (1.1 - 0.4 * f) - 0.12, 0, 0))
			end
			for i = 1, 5 do
				local f = (i - 1) / 4
				plume("S" .. i, elbow + (wrist - elbow) * (0.62 - f * 1.35), (1.3 + 0.42 * f) * (1 - 0.2 * fold) + 0.02 * sin(t * 4 + i), 0.42 + 0.06 * i, 0.03 * i)
			end
			for i = 1, 4 do
				local f = (i - 1) / 3
				plume("U" .. i, shoulder:Lerp(wrist, 0.98 - f * 0.78), (0.75 + 0.75 * f) * (1 - 0.2 * fold), 0.85, 0.05 * i)
			end
			if k == 1 then
				dot(a, 1, wrist + d2 * 3)
			else
				dot(a, 2, wrist + d2 * 4)
			end
		end
	end
end

-- 2. Созвездие над зверем: звёзды слетаются в рисунок, линии протягиваются от звезды к звезде, мимо проносится падающая звезда, и рисунок складывается в другой.
-- Точки рисунка: вправо, вверх (в долях), назад.
local SKY: { { p: { { number } }, link: { { number } } } } = {
	{ p = { { 0, 1, 0.1 }, { 0.62, 0.62, 0.2 }, { -0.62, 0.62, 0.2 }, { 0.36, 0.3, 0 }, { -0.36, 0.3, 0 }, { 1.05, 0.95, 0.45 }, { -1.05, 0.95, 0.45 }, { 1.2, 0.35, 0.6 }, { -1.2, 0.35, 0.6 } }, link = { { 9, 3 }, { 7, 3 }, { 3, 5 }, { 5, 1 }, { 1, 4 }, { 4, 2 }, { 2, 6 }, { 2, 8 } } }, -- крылатая корона
	{ p = { { -1.25, 0.55, 0.2 }, { -0.75, 0.88, 0.1 }, { -0.3, 0.62, 0 }, { 0.16, 0.5, 0 }, { 0.3, 0.12, 0.1 }, { 0.95, 0.06, 0.3 }, { 1.05, 0.56, 0.35 }, { -0.1, 1.15, 0.3 }, { 0.75, 1.05, 0.5 } }, link = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 4 }, { 8, 9 } } }, -- ковш
	{ p = { { 0, 1.2, 0.5 }, { 0, 0.75, 0.25 }, { 0, 0.25, 0 }, { 0.6, 0.85, 0.3 }, { -0.6, 0.85, 0.3 }, { 1.2, 0.68, 0.5 }, { -1.2, 0.68, 0.5 }, { 0.3, 0.02, 0 }, { -0.3, 0.02, 0 } }, link = { { 1, 2 }, { 2, 3 }, { 2, 4 }, { 4, 6 }, { 2, 5 }, { 5, 7 }, { 3, 8 }, { 3, 9 } } }, -- лебедь
}
local HOLD = 5.2
local function stars(a: Aura)
	local ends, beams = {}, {}
	for i = 1, 16 do
		ends[i] = Instance.new("Attachment")
		ends[i].Parent = a.core
	end
	for i = 1, 8 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = ends[i], ends[i + 8], true, 1
		b.Color = ColorSequence.new(Color3.fromHex("FFD84A"), Color3.fromHex("2E9BFF"))
		b.Width0, b.Width1 = 0.3 * a.s, 0.3 * a.s
		b.Transparency = NumberSequence.new(0.1)
		b.LightEmission, b.LightInfluence = 0.25, 0
		b.Parent = a.core
		beams[i] = b
	end
	a.x = { now = 1, age = 0, p = {}, v = {}, comet = 9, from = {} }
	local base = Vector3.zero
	local function place(k: number, i: number): Vector3
		local q = SKY[k].p[i]
		return V3(q[1] * (3.6 + a.w * 0.5), q[2] * 5.2, q[3] * 5)
	end
	for i = 1, 9 do
		a.x.p[i] = place(1, i)
		a.x.from[i] = a.x.p[i]
	end
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFF0A8", "5CC8FF" }, size = 0.08, rate = 18, life = 0.8, speed = 0.03, glow = 0.8 })
	a.step = function()
		local x, t = a.x, a.t
		x.age += a.dt
		if x.age > HOLD then
			x.age = 0
			for i = 1, 9 do
				x.from[i] = x.p[i]
			end
			x.now = x.now % #SKY + 1
		end
		base = V3(0, max(a.tall + 0.7, a.head - 1) - 1.2 * a.go, a.mid.Z + 0.45 * a.l + 1.5 * a.go)
		local face = ANG(0, a.view + 0.3 * sin(t * 0.37), 0) -- рисунок держится лицом к игроку, иначе сбоку это куча звёзд
		for i = 1, 9 do
			local late = 0.05 * i
			local u = ease((x.age - late) / 0.85)
			local flat, goal = x.from[i], place(x.now, i)
			-- Летит по дуге, а не по прямой.
			x.p[i] = flat:Lerp(goal, u) + V3(0, 0, sin(u * pi) * (if i % 2 == 0 then 1.6 else -1.6))
			local p = base + face * (x.p[i] * V3(1 - 0.2 * a.go, 1 - 0.2 * a.go, 0.6)) + V3(0, 0.16 * sin(t * 1.3 + i * 1.7), 0.12 * sin(t * 0.9 + i))
			x.v[i] = p
			-- Поворачивается рывком и замирает: грань вспыхивает.
			local beat = (t * 0.36 + i * 0.37) % 1
			put(a, 1, "D" .. i, CF(p) * ANG(0, ease(beat / 0.3) * pi / 2 + 0.2 * sin(t + i), 0.12 * sin(t * 1.1 + i)))
		end
		for i, q in SKY[x.now].link do
			local from, to = x.v[q[1]], x.v[q[2]]
			local on = ease((x.age - 0.95 - i * 0.13) / 0.22) * (1 - ease((x.age - HOLD + 0.35) / 0.3))
			beams[i].Enabled = on > 0.02
			if on > 0.02 then
				local d = (to - from).Unit
				ends[i].Position, ends[i + 8].Position = (from + d * 0.35 - a.mid) * a.s, (from:Lerp(to, on) - d * 0.35 * on - a.mid) * a.s
			end
		end
		-- Искра бежит по нарисованным линиям.
		for i = 1, 6 do
			local run = x.age * 1.5 - 3.6 - i * 0.5
			local q = SKY[x.now].link[i]
			if run > 0 and run < 1 and x.age < HOLD - 0.4 then
				put(a, 1, "V" .. i, CF(x.v[q[1]]:Lerp(x.v[q[2]], ease(run)) :: Vector3) * ANG(0, t * 5, 0))
			else
				turn(a, 1, "V" .. i, AWAY)
			end
		end
		-- Падающая звезда: раз за рисунок, наискосок над спиной.
		local u = (x.age - 2.6) / 1.05
		local side = if x.now % 2 == 0 then 1 else -1
		if u > 0 and u < 1 then
			local function fall(q: number): Vector3
				return base + face * V3(side * (7.5 - 15 * q), 7 - 5.5 * q * q, -1.5 + 2 * q)
			end
			for i = 0, 5 do
				local q = max(-0.1, u - 0.045 * i)
				local p = fall(q)
				put(a, 1, if i == 0 then "E" else "E" .. i, trail(p, fall(q - 0.03) - p, UP) * ANG(0, 0, if i == 0 then t * 7 else 0))
			end
			dot(a, 1, fall(u))
		else
			for i = 0, 5 do
				turn(a, 1, if i == 0 then "E" else "E" .. i, AWAY)
			end
			dot(a, 1, x.v[1 + math.floor(t * 0.8) % 9])
		end
	end
end

-- 3. Месяц и северное сияние: над спиной качается золотой месяц, под ним на нитях раскачиваются звёзды, за ним колышутся два полотна сияния. На бегу полотна и нити тянет назад.
local function moon(a: Aura)
	a.fx[2].skin.Parent.Skin.Transparency = 0.22
	local P, tie = {}, {}
	for i = 1, 5 do
		tie[i] = (a.off[1]["H" .. i] - a.off[1].M) / a.s
	end
	a.x = {}
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "7CFFD8", "5CC8FF" }, size = 0.09, rate = 7, life = 1.6, speed = 0.04, up = 0.06, glow = 0.8 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FFF0A8" }, size = 0.08, rate = 5, life = 1.2, speed = 0.03, up = -0.06, glow = 0.8 })
	a.step = function()
		local x, t, dt, go = a.x, a.t, a.dt, a.go
		-- Месяц идёт за зверем с запаздыванием, как на пружине.
		local want = V3(-a.turn * 0.8, max(a.tall + 4.4, a.head + 2.4) - 0.8 * go, a.mid.Z + 0.5 * a.l + 1.2 * go)
		x.v = (x.v or Vector3.zero) + ((want - (x.p or want)) * 60 - (x.v or Vector3.zero) * 9) * dt
		x.p = (x.p or want) + x.v * dt
		local at = CF(x.p + V3(0, 0.35 * sin(t * 1.05), 0)) * ANG(0, a.view + 0.45 * sin(t * 0.43), 0) * ANG(0.16 * go, 0, 0.13 * sin(t * 0.8 + 1))
		put(a, 1, "M", at)
		for i = 1, 5 do
			local swing = 0.2 * sin(t * (2.3 - 0.13 * i) + i * 1.1)
			local back = -(0.1 + 0.95 * go + 0.12 * go * sin(t * 9 + i * 1.7)) - x.v.Z * 0.02
			put(a, 1, "H" .. i, CF(at * tie[i]) * ANG(back + 0.1 * sin(t * 1.7 + i * 2), 0, swing - x.v.X * 0.03) * ANG(0, sin(t * 0.9 + i * 1.9) * 1.1, 0))
		end
		for k = 1, 2 do
			local name = if k == 1 then "X" else "W"
			local dir = if k == 1 then 1 else -1
			local rate = 0.8 + 3.4 * go
			for i = 0, 11 do
				local u = i / 11
				local fold = sin(u * 7.5 + t * rate * dir + k * 2) -- складки полотна
				-- Стоя: одно полотно за крупом, другое наискось вдоль бока. На бегу оба тянутся назад.
				local idle = if k == 1 then V3((u - 0.5) * (14 + a.w), a.tall + 1.2 + 0.5 * sin(u * 5 - t * 0.9), a.l * 0.9 + 1.4 * fold + (u - 0.5) * 5) else V3(-a.w - 1.2 + 0.9 * fold, a.tall - 0.4 + 0.5 * sin(u * 5 - t * 0.8 + 2), -a.l * 0.5 + u * 14)
				local run = V3((if k == 1 then 1.9 else -1.9) + 0.9 * fold, a.tall - 0.2 + 0.6 * sin(u * 6 - t * 5 + k), -a.l * 0.1 + u * 15)
				P[i] = idle:Lerp(run, go)
			end
			for i = 0, 11 do
				local along = (P[min(11, i + 1)] - P[max(0, i - 1)]).Unit
				local up = UP + V3(0, 0, 0.28 * sin(t * 0.7 + i * 0.5 + k) + 0.3 * go)
				up = (up - along * up:Dot(along)).Unit
				put(a, 2, name .. (i + 1), CFrame.fromMatrix(P[i], along, up))
			end
			if k == 1 then
				dot(a, 1, P[3 + math.floor(t * 0.7) % 7] + V3(0, 2, 0))
			end
		end
		dot(a, 2, x.p + V3(0, -2.5, 0))
	end
end

-- ---------- вечный ----------

-- 1. Корона из семи призм парит над головой, с плеч течёт радуга из семи полос. Призмы стоят порознь, раз в несколько секунд по ним пробегает оборот.
local function crown(a: Aura)
	local line = Crest[a.rig.id]
	local P = {}
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFB0E0", "A0F0FF" }, size = 0.1, rate = 8, life = 1.4, speed = 0.05, up = 0.05, glow = 0.9 })
	dust(a, 2, { tex = "shard", colors = { "FF8CC8", "FFE06B", "6BE8FF" }, size = 0.06, rate = 9, life = 1.5, speed = 0.08, up = -0.05, glow = 0.6, spin = 120 })
	a.step = function()
		local t, go, x = a.t, a.go, a.x
		local head = spot(a, line.head)
		x.head = if x.head then x.head:Lerp(head, 1 - exp(-a.dt * 9)) else head
		local top = x.head + V3(0, 1.7, 0.4 + 0.5 * go)
		local face = ANG(0, a.view + 0.25 * sin(t * 0.5), 0) -- тиара открыта к игроку: видны все семь
		for i = 1, 7 do
			local q = (i - 4) * 0.5
			local tip = face * V3(sin(q), 0, -cos(q))
			local chime = ease(((t % 3.6) - 0.09 * i) / 0.75)
			local p = top + V3(tip.X * 2.1, 0.2 * sin(t * 1.6 + i * 0.95) + 0.35 * sin(chime * pi) + 0.32 * abs(q), tip.Z * 2.1 + 0.6 + 0.5 * go * abs(q))
			put(a, 1, "K" .. i, grow(p, UP + tip * 0.3 + V3(0, 0, 0.35 * go)) * ANG(0, i + chime * pi * 2, 0))
		end
		-- Радуга: дугой со спины на землю позади, на бегу летит следом.
		local root = spot(a, line[4]) + V3(0, 0.1, 0)
		local far = a.l + 5.5
		local c1 = root + V3(0, 3.4, 1.5):Lerp(V3(0, 1.8, 3), go)
		local c2 = root + V3(1.5 * sin(t * 0.6), 4.2, 7):Lerp(V3(-a.turn * 2, 1.4, 9), go)
		local c3 = V3(2.2 * sin(t * 0.5 + 1), 0.5, root.Z + far + 3.4):Lerp(root + V3(-a.turn * 5, -1.0, 16), go)
		for i = 0, 11 do
			local u = i / 11
			local v = 1 - u
			local wave = min(1, u * 2) * (0.38 + 0.25 * go)
			P[i] = root * (v * v * v) + c1 * (3 * v * v * u) + c2 * (3 * v * u * u) + c3 * (u * u * u) + V3(sin(u * 5 - t * (1.7 + 5 * go)) * wave * 1.3, sin(u * 6.5 - t * (2.1 + 6 * go)) * wave, 0)
		end
		for i = 0, 11 do
			local along = P[min(11, i + 1)] - P[max(0, i - 1)]
			put(a, 1, "N" .. (i + 1), trail(P[i], along, UP) * ANG(0, 0, 0.34 * sin(i * 0.42 - t * (1.2 + 3 * go))))
		end
		dot(a, 1, top + V3(0, 1, 0))
		dot(a, 2, P[8])
	end
	a.x = {}
end

-- 2. Семь комет семи цветов летят стаей: восьмёркой над спиной, хвост каждой точно повторяет её путь, вместе они как живая радуга. Раз в восемь секунд сходятся над спиной в одну звезду и разлетаются.
local MEET = 8.5
local function comets(a: Aura)
	a.x = {}
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFD6F4", "A0F0FF" }, size = 0.12, rate = 14, life = 1.1, speed = 0.12, up = 0.05, glow = 0.9, spin = 30 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FFE06B" }, size = 0.07, rate = 9, life = 0.9, speed = 0.03, glow = 0.8 })
	local function join(t: number): number
		local u = t % MEET
		return ease((u - 6.2) / 0.9) * (1 - pop((u - 7.65) / 0.6))
	end
	a.step = function()
		local t, go = a.t, a.go
		local wide, long, mid = max(a.w, 2) + 3, a.l * 0.85 + 1.6, a.mid
		local star = V3(0, a.tall + 5.6, mid.Z + go * 3)
		local lag = 0.062
		local low, high = a.tall + 0.6, 2.8
		-- Восьмёрка: по бокам на высоте спины, поперёк неё выше. Сквозь тело путь не проходит и зверя не закрывает.
		local function path(q: number, out: number, lift: number): Vector3
			local x = sin(q)
			local over = 1 - x * x
			return V3(x * (wide + out), low + high * (over * over * 0.35 + over * 0.65) + lift, mid.Z + sin(q * 2) * (long + out * 0.5) + go * 2.5)
		end
		local J = {}
		for j = 0, 8 do
			J[j] = join(t - lag * j)
		end
		for i = 1, 7 do
			local n = i - 4
			local last = Vector3.zero
			for j = 0, 8 do
				local q = t - lag * j
				-- Дорожки то сходятся, то расходятся, соседи меняются, кто впереди.
				local open = 0.62 + 0.3 * sin(q * 0.8)
				local p = path(q * 1.75 - 0.05 * abs(n) + 0.09 * sin(q * 1.3 + i * 2.1), n * open * 0.8 + 0.25 * sin(q * 2.3 + i * 1.7), n * open * 0.95 + 0.3 * cos(q * 1.9 + i * 2.6))
				p += V3(0, 0, go * j * 0.8)
				p = p:Lerp(star, J[j])
				if j > 0 then
					local name = if j == 1 then "A" .. i else `A{i}{string.char(95 + j)}`
					put(a, 1, name, trail(last, if (p - last).Magnitude > 0.01 then p - last else Vector3.zAxis, UP) * ANG(0, 0, if j == 1 then t * 3 + i else 0))
				end
				last = p
			end
		end
		-- Звезда видна, только пока кометы вместе.
		local on = J[0]
		if on > 0.93 or (t % MEET > 7 and on > 0.3) then
			put(a, 1, "O", CF(star) * ANG(0, t * 2.4, 0.2 * sin(t * 9)))
			dot(a, 1, star)
		else
			turn(a, 1, "O", AWAY)
			dot(a, 1, path(t * 1.75 - 0.3, 0, 0))
		end
		dot(a, 2, path(t * 1.75 - 0.8, 0, 0))
	end
end

-- 3. Семь хвостов кицунэ раскрыты веером за спиной. У каждого своя волна, время от времени веер раскрывается шире и по нему проходит дрожь. На бегу хвосты ложатся назад.
local function tails(a: Aura)
	local line = Crest[a.rig.id]
	a.x = { sway = 0, swayV = 0 }
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFB0E0", "A0F0FF" }, size = 0.1, rate = 9, life = 1.5, speed = 0.06, up = 0.08, glow = 0.9 })
	a.core.Size = V3(9, 6, 2) * a.s
	a.step = function()
		local t, go, x = a.t, a.go, a.x
		-- Поворот зверя заносит хвосты в сторону пружиной.
		x.swayV += ((a.turn * 0.5 - x.sway) * 50 - x.swayV * 6) * a.dt
		x.sway += x.swayV * a.dt
		local root = spot(a, line.tail)
		local show = ease((t % 6.2 - 3) / 0.6) * (1 - ease((t % 6.2 - 4.8) / 1.0)) * (1 - go)
		for i = 1, 7 do
			local n = i - 4
			local seed = i * 1.31
			local fan = n * (0.31 + 0.07 * show - 0.13 * go)
			local rise = (1.02 - 0.05 * abs(n)) * (1 - go) + (0.42 + 0.07 * (3 - abs(n))) * go
			local rate = 1.7 + 6.3 * go
			local roll = CFrame.fromAxisAngle(Vector3.zAxis, -fan * 1.12 + x.sway * 0.4)
			put(a, 1, `T{i}a`, CF(root + V3(n * 0.16, 0.15, -0.35 + 0.06 * abs(n))) * roll * ANG(-(rise + 0.06 * sin(t * rate * 0.6 + seed)), 0.1 * sin(t * rate * 0.5 + seed * 2), 0))
			for j, q in { "b", "c", "d", "e" } do
				local late = j * 0.75
				local curl = ({ -0.12, 0.1, 0.2, 0.26 })[j] * (1 - 0.75 * go)
				local shiver = show * 0.09 * sin(t * 19 - i * 0.9 - late)
				local lift = (0.1 + 0.05 * go) * sin(t * rate - late + seed)
				local side = (0.13 + 0.05 * go) * sin(t * rate * 0.77 - late + seed * 1.7) + shiver + x.sway * 0.12
				turn(a, 1, `T{i}{q}`, ANG(curl + lift, side, 0))
			end
		end
	end
end

-- Строка вида: как двигать, затем модели и во сколько раз они крупнее, чем вылеплены.
local KIND: { [string]: { { any } } } = {
	mythic = { { flies, "aura_flies", 1.6 }, { gems, "aura_gems", 1.25 }, { silk, "aura_silk", 1.25 } },
	apocalyptic = { { mane, "aura_mane", 1.05 }, { lava, "aura_lava", 1.55 }, { meteors, "aura_meteors", 1.4 } },
	celestial = { { wings, "aura_wings", 1.1 }, { stars, "aura_stars", 1.55 }, { moon, "aura_moon", 1.3, "aura_veil", 1.35 } },
	eternal = { { crown, "aura_crown", 1.05 }, { comets, "aura_comets", 1.2 }, { tails, "aura_tails", 1.05 } },
}

-- ---------- жизнь ----------

local list: { Aura } = {}
Aura.list = list

local function build(a: Aura, id: string, kind: number)
	local rig = a.rig
	a.s, a.tick = rig.height / 10, 0
	a.w, a.l = rig.size.X / 2 / a.s, rig.size.Z / 2 / a.s
	a.fx, a.nodes, a.off, a.dots, a.dust = {}, {}, {}, {}, {}
	local row = KIND[id][kind]
	for k = 2, #row, 2 do
		local source = Models:FindFirstChild(row[k]) :: Instance
		local fx = Rig.new(row[k], (source:GetAttribute("Size") :: Vector3).Y * a.s * row[k + 1]) :: any
		local nodes, off = {}, {}
		for _, node in fx.nodes do
			nodes[node.name], off[node.name] = node, node.offset.Position
		end
		for _, part in fx.model:GetChildren() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
		table.insert(a.fx, fx)
		table.insert(a.nodes, nodes)
		table.insert(a.off, off)
	end
	a.core = Make.anchor(CFrame.identity, Rig.root)
	a.core.Name = "Aura"
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex(PetData.TIER[id].color), rig.height * 1.6, 0.35, false
	light.Parent = a.core
	row[1](a)
end

local function clear(a: Aura)
	for _, fx in a.fx do
		fx:destroy()
	end
	a.core:Destroy()
end

-- Вешает на зверя сияние ступени id вида kind (1…3). Живёт, пока жив зверь.
function Aura.new(rig: any, id: string, kind: number)
	local size = rig.size.Y
	local a = { rig = rig, id = id, kind = kind, made = size, t = math.random() * 20, dt = 0, tick = 0, seed = math.random() * 50, rnd = Random.new(), go = 0, speed = 0, up = 0, turn = 0, wait = 0, tall = 10, head = 0 / 0, view = 0, mid = V3(0, 6, 0), ground = CFrame.identity, back = CFrame.identity } :: any
	if not Crest[rig.id] then
		return
	end
	build(a, id, kind)
	table.insert(list, a)
	return a
end

-- Зовётся после того, как все звери встали на места, и до Rig.flush.
function Aura.update(dt: number)
	local eye = Workspace.CurrentCamera and (Workspace.CurrentCamera :: Camera).CFrame or CFrame.identity
	for i = #list, 1, -1 do
		local a: any = list[i]
		local rig = a.rig
		if not rig.model.Parent then
			clear(a)
			table.remove(list, i)
			continue
		end
		if abs(rig.height / 10 / a.s - 1) > 0.02 then -- зверь подрос
			clear(a)
			build(a, a.id, a.kind)
		end
		local at: CFrame? = rig.at or rig.root
		if not at then
			continue
		end
		local up = rig.anim.up or 0
		local ground = at * CF(0, -up, 0)
		local gap = ground.Position - eye.Position
		-- Зверя убрали из вида или спрятали, пока он закрывает игрока: сияние прячется с ним.
		local hidden = rig.root and (rig.root.Position - at.Position).Magnitude > rig.height * 4 or rig.skin.LocalTransparencyModifier > 0.5
		local far = gap.Magnitude
		local seen = not hidden and far < GONE and (far < rig.height * 3 or gap:Dot(eye.LookVector) > -rig.height)
		-- Скорость и поворот по тому, как зверь на деле сдвинулся. Прыжок через полмира это не бег.
		local was = a.ground.Position
		local moved = (ground.Position - was).Magnitude
		local v = if moved < 40 and dt > 0 then moved / dt else 0
		v = max(v, rig.pace or 0)
		a.speed += (v - a.speed) * (1 - exp(-dt * 8))
		a.go += (clamp((a.speed - 12) / 50, 0, 1) - a.go) * (1 - exp(-dt * 6))
		local yaw = clamp(-a.ground.RightVector:Dot(ground.LookVector) / max(dt, 0.004), -3, 3)
		a.turn += ((if moved < 40 then yaw else 0) - a.turn) * (1 - exp(-dt * 6))
		a.ground, a.back, a.up = ground, ground:Inverse(), up / a.s
		a.t += dt
		a.wait += dt
		a.tick += 1
		local close = far < FAR
		if a.close ~= (close and seen) then
			a.close = close and seen
			for _, e in a.dust do
				e.Enabled = a.close
			end
		end
		if not seen then
			for _, fx in a.fx do
				table.insert(Rig.moveParts, fx.skin)
				table.insert(Rig.moveFrames, ground * CF(0, -600, 0))
			end
			continue
		end
		-- Середина зверя без качки от дыхания; прыжок в ней остаётся.
		local body = a.back * rig.nodes[1].world.Position / a.s - V3(0, a.up, 0)
		a.calm = if a.calm and a.calm.X == a.calm.X then a.calm:Lerp(body, 1 - exp(-dt * 1.6)) else body
		a.mid = a.calm + V3(0, a.up, 0)
		local see = a.back * eye.Position
		local side = math.atan2(see.X, see.Z)
		a.view += if a.view == 0 then side else ((side - a.view + pi) % (2 * pi) - pi) * (1 - exp(-dt * 2.5))
		if close or a.tick % 3 == 0 then
			local head = spot(a, Crest[rig.id].head).Y
			local line = Crest[rig.id]
			local top = max(spot(a, line[4]).Y, spot(a, line[6]).Y) + 0.8 - a.up
			a.ridge = if a.ridge then a.ridge + (top - a.ridge) * (1 - exp(-a.wait * 2)) else top
			a.tall = a.ridge + a.up -- чуть выше спины, дыхание сглажено
			a.head = if a.head and a.head == a.head then a.head + (head - a.head) * (1 - exp(-a.wait * 2)) else head -- темя, сглаженное: голова кивает, а месяц и звёзды нет
			a.dt = min(a.wait, 0.1)
			a.wait = 0
			a.step(a)
			for _, fx in a.fx do
				fx:place(ground)
			end
			table.insert(Rig.moveParts, a.core)
			table.insert(Rig.moveFrames, (ground - ground.Position) + ground * (a.mid * a.s))
		else
			for _, fx in a.fx do
				table.insert(Rig.moveParts, fx.skin)
				table.insert(Rig.moveFrames, ground * fx.rest)
			end
		end
	end
end

return Aura
