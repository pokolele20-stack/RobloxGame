--!strict
-- Мармеладный осьминог, мир сладостей. Дремлет растёкшейся мармеладкой, надувается, как желе из формы, потирает лопатки и шлёпает ими по рядам по очереди:
-- один ряд всё время свободен. Лапа ложится вдоль ряда, а над свободным проходит аркой. Тело трясётся от каждого шлепка, долька на макушке догоняет.
-- Передние лапы идут по кривым: у каждого состояния семь точек, между состояниями точки переезжают с запаздыванием от плеча к кончику.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local Thread = require(script.Parent.Parent.Thread)

type G = Giants.Giant
type Shape = { p: { Vector3 }, flat: number } -- flat: насколько лопатка лежит брюшком вниз
type Move = { at: number, to: string, ease: string?, lag: number? }
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local SUGAR = { "FFFFFF", "FFE3F1" }
local UP = Vector3.yAxis
local WRIST = 15 -- кость, с которой начинается лопатка: до неё 14 звеньев плеча
local CUT: { number } = {} -- как в tools/sculpt/giant_octopus.py
for i = 1, 18 do
	CUT[i] = if i < 15 then 0.68 * (i - 1) / 14 else 0.68 + 0.08 * (i - 15)
end
local LONG, BLADE = 20, 0.68 -- длина лапы в модели и доля, с которой начинается лопатка
local ARMS = { "ArmL", "ArmM", "ArmR" } -- по порядку ударов: левая ближе к игроку
local BESIDE = 13.5 -- середина лопатки не ближе этого к середине саней
local RIM = 2 -- насколько лопатка отходит от середины метки: она почти во всю её ширину и дорогу не покидает
local LATE = { 0, 0.36, 0.72 } -- шлепки: так их расставляет Strike

-- Body: { наклон, поворот, завал, вбок, вверх, вперёд } в studs. Mid и Top поднимают купол, FlankL раздаёт его вбок.
local MELT: Giants.Pose = {
	Body = { 0, 0, 0, 0, -1.5 }, Mid = { 6, 0, 0, 0, -1.75, 0.1 }, Top = { 4, 0, 0, 0, -1.65 }, FlankL = { 0, 0, 0, -1.0, -0.35 }, Gaze = { 0 },
	LidL = { -124 }, BrowL = { 0, 0, -8, 0, -0.35 }, Jaw = { -2 }, Slice = { 0, 0, -26 }, LegAL1 = { 4 }, CheekL = { 0, 0, 0, -0.2, -0.1 },
}
local STAND: Giants.Pose = { Gaze = { 1 }, LidL = { -14 } }
local poses: { [string]: Giants.Pose } = {
	sleep = MELT,
	-- Приоткрыл один глаз.
	stir = over(MELT, { LidL = { -124 }, LidR = { -46 }, BrowR = { 0, 0, 8, 0, 0.1 }, Mid = { 6, 0, 0, 0, -1.55, 0.1 } }),
	coil = over(MELT, { Mid = { 8, 0, 0, 0, -2.25, 0.1 }, Top = { 6, 0, 0, 0, -1.95 }, FlankL = { 0, 0, 0, -1.4, -0.5 }, LidL = { -124 }, LidR = { -124 } }),
	-- Выскочил из формы: вытянулся, глаза во всю ширину, долька подлетела.
	pop = { Body = { 0, 0, 0, 0, 5 }, Mid = { -4, 0, 0, 0, 1.15 }, Top = { -3, 0, 0, 0, 1.35 }, FlankL = { 0, 0, 0, 0.75, 0.3 }, Gaze = { 0.3 }, LidL = { 16 }, BrowL = { 0, 0, -10, 0, 0.5 }, Jaw = { -20, 0, 0, 0, -0.2 }, Slice = { 0, 0, 20, 0, 3.4 } },
	land = { Mid = { 3, 0, 0, 0, -0.95 }, Top = { 2, 0, 0, 0, -0.8 }, FlankL = { 0, 0, 0, -0.8, -0.2 }, Gaze = { 0.4 }, LidL = { -54 }, Jaw = { -4 }, Slice = { 0, 0, -10, 0, 0.2 } },
	stand = STAND,
	-- Заметил и ухмыляется: брови внутрь, глаза щёлками.
	smirk = { Mid = { -7, 0, 5, 0, -0.1, -0.2 }, Top = { -5, 0, 4 }, Gaze = { 1 }, LidL = { -40 }, BrowL = { 0, 0, 17, 0, -0.22, -0.05 }, Jaw = { -9 }, CheekL = { 0, 0, 0, -0.1, 0.2 } },
	-- Замах: уходит назад, щёки надуты.
	inhale = { Body = { 5, 0, 0, 0, 0, 2.5 }, Mid = { 9, 0, 0, 0, 0.35, 0.3 }, Top = { 7, 0, 0, 0, 0.4 }, FlankL = { 0, 0, 0, 0.2 }, Gaze = { 1 }, LidL = { -3 }, BrowL = { 0, 0, 12, 0, 0.1 }, Jaw = { 3 }, CheekL = { 0, 0, 0, -0.45, 0, -0.1 } },
	-- Шлёпает: лицо сосредоточено, тело двигают сами шлепки.
	work = { Body = { -3, 0, 0, 0, 0, -1.5 }, Mid = { -4 }, Gaze = { 0.9 }, LidL = { -27 }, BrowL = { 0, 0, 20, 0, -0.2, -0.05 }, Jaw = { -12 } },
	-- Промахнулся: заглядывает под лопатку.
	peek = { Mid = { -10, 12, 9 }, Top = { -6, 0, 8 }, Gaze = { 0.2 }, LidL = { 12 }, BrowL = { 0, 0, -12, 0, 0.35 }, BrowR = { 0, 0, 12, 0, 0.1 }, Jaw = { -8 } },
	sad = { Mid = { -6, 0, 0, 0, -0.6 }, Top = { -8, 0, 0, 0, -0.6 }, FlankL = { 0, 0, 0, -0.4, -0.1 }, Gaze = { 0.6 }, LidL = { -54 }, BrowL = { 0, 0, -20, 0, 0.15 }, Jaw = { 2 }, Slice = { -20, 0, -22 } },
	-- Попал: хлопает лопатками и подпрыгивает.
	glad = { Mid = { 6, 0, 0, 0, 0.3 }, Top = { 6, 0, 0, 0, 0.35 }, Gaze = { 0.5 }, LidL = { -84 }, BrowL = { 0, 0, -10, 0, 0.35 }, Jaw = { -26, 0, 0, 0, -0.15 }, CheekL = { 0, 0, 0, -0.1, 0.35 } },
}

-- ---------- лапы ----------
-- Плечо, направление от тела, куда идёт удар. Все точки в мире.
local SHAPES: { [string]: (G, number, Vector3, number) -> { Vector3 } } = {}
local FLAT: { [string]: number } = { rest = 1, rub = 1, down = 1, press = 1, peel = 0.6 }
local function side(g: G): (Vector3, Vector3, Vector3)
	local home = g.home
	return home.LookVector, home.RightVector, Path.frame(g.at).LookVector -- вперёд от тела, вправо от тела, вдоль дороги
end
-- Лежит на обочине: левая к игроку, правая от него, средняя колечком перед телом.
function SHAPES.rest(g, n, s, clock)
	local f, _, d = side(g)
	local w = n - 2
	local y = g.home.Position.Y + 2.6
	local function at(a: number, b: number, up: number): Vector3
		local p = s + f * a + d * b
		return Vector3.new(p.X, y + up, p.Z)
	end
	local b = math.sin(clock * 1.7 + n) * 1.2
	if w == 0 then
		return { s, at(7, 0, 5), at(14, -3, 1.4), at(17, -12, 0.6), at(11, -20, 0.6), at(3, -20, 0.8 + b * 0.3), at(-1, -13, 3 + b) }
	end
	return { s, at(5, w * 6, 5), at(9, w * 15, 1.4), at(8, w * 26, 0.6), at(3, w * 36, 0.6), at(-5, w * 43, 0.8), at(-13, w * 41, 5 + b) }
end
-- Потирает лопатки перед собой.
function SHAPES.rub(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	if w == 0 then
		return SHAPES.sway(g, n, s, clock)
	end
	-- Ладонь на ладони, низко перед собой: лицо остаётся на виду.
	local a = math.sin(clock * 15) * w
	local c = g.home.Position + f * (36 + a * 4) + UP * (if w > 0 then 9.5 + a * 0.7 else 5) + r * (w * 3)
	return { s, s + f * 5 + UP * 2 + r * w * 11, s + f * 14 + UP * 4 + r * w * 19, c - f * 11 + UP * 2 + r * w * 13, c + r * w * 6, c + f * 5 - r * w * 3, c + f * 7 - r * w * 13 }
end
-- Стоит столбиком и покачивается.
function SHAPES.sway(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	local a, b = math.sin(clock * 3 + n), math.sin(clock * 3 + n - 0.9)
	if w == 0 then -- средняя лежит завитком внизу и постукивает кончиком, лицо она не закрывает
		return { s, s + f * 8 + UP * 1.5 - r * 2, s + f * 15 - UP * 1 - r * 5, s + f * 21 - UP * 2 - r * 11, s + f * 22 - UP * 2 - r * 19, s + f * 17 - UP * 1 - r * 25, s + f * 10 + UP * (3 + 3 * b) - r * 26 }
	end
	return { s, s + f * 9 + UP * 2 + r * w * 5, s + f * 17 + UP * 10 + r * w * 9, s + f * 18 + UP * 22 + r * (w * 11 + a * 2), s + f * 14 + UP * 33 + r * (w * 12 + a * 4), s + f * 15 + UP * 43 + r * (w * 12 + b * 6), s + f * 22 + UP * 50 + r * (w * 12 + b * 8) }
end
-- Куда ложится лапа: начало и конец полосы и направление на неё от плеча.
local function target(g: G, n: number, s: Vector3): (Vector3, Vector3, Vector3, number)
	local blow = g.data.blows and g.data.blows[n]
	local d0, d1, x = g.spot.d + 38, g.spot.d + 2, 0
	if blow then
		d0, d1, x = blow.a, blow.b, blow.x
		if n ~= 2 then
			d0, d1 = d1, d0 -- кончик к игроку: лапа спускается за дальним краем метки и уходит вверх раньше, чем подъедет камера
		end
	else
		d0, d1, x = g.at - (2 - n) * 34, g.at - (2 - n) * 34 + (if n == 1 then -36 else 36), -18 + n * 9
	end
	-- Лопатка ложится в свою метку, у дальнего от саней края. Кто остался в метке, того отодвигает волна.
	local shift = g.data.shift
	if blow and shift then
		x += shift[n]
	end
	local a, b = Path.frame(d0, x, 3.1).Position, Path.frame(d1, x, 2.9).Position
	local flat = (a - s) * Vector3.new(1, 0, 1)
	return a, b, flat.Unit, flat.Magnitude
end
-- Поднята над целью, ладонь смотрит на дорогу. back: ещё и отведена назад.
local function high(g: G, n: number, s: Vector3, back: number, clock: number): { Vector3 }
	local _, _, to = target(g, n, s)
	local shake = math.sin(clock * 57 + n) * 0.6 * back
	if n == 2 then -- средняя растёт прямо из-под морды: обходит её с дальней от саней стороны
		local _, r = side(g)
		return { s, s + UP * 5 + r * 11, s + UP * 24 + r * 19 - to * 6 * back, s + UP * 44 + r * 15 - to * (2 + 13 * back), s + UP * (60 - 3 * back) + r * 9 + to * (5 - 20 * back), s + UP * (70 - 2 * back) + r * 4 + to * (17 - 25 * back) + UP * shake, s + UP * (71 + 6 * back) + to * (31 - 24 * back) + UP * shake }
	end
	return { s, s + UP * 14 - to * (3 + 3 * back), s + UP * 31 - to * (5 + 9 * back), s + UP * 47 - to * (2 + 15 * back), s + UP * (61 - 3 * back) + to * (7 - 20 * back), s + UP * (70 - 2 * back) + to * (19 - 25 * back) + UP * shake, s + UP * (70 + 6 * back) + to * (33 - 24 * back) + UP * shake }
end
function SHAPES.up(g, n, s, clock)
	return high(g, n, s, 0, clock)
end
function SHAPES.cock(g, n, s, clock)
	return high(g, n, s, 1, clock)
end
-- Лежит на ряду. Над свободными рядами лапа идёт аркой.
local function laid(g: G, n: number, s: Vector3, low: number): { Vector3 }
	local a, b, to, far = target(g, n, s)
	local along = (b - a).Unit
	-- До дальнего ряда арка высокая, а спуск отвесный и с наружной стороны ряда: камера проходит под аркой, лапа остаётся за краем кадра.
	local wide = step(far, 46, 70)
	local top = math.clamp(far * 0.6, 28, 52) + 18 * wide
	local _, r = side(g)
	local past = r * (if n == 2 then 9 elseif n == 1 then -22 else 14) -- арка встаёт сбоку от морды, глаза видны
	return { s, s + to * far * 0.16 + UP * top * 0.62 + past, s + to * far * (0.42 + 0.08 * wide) + UP * top + (if n == 2 then Vector3.zero else past * 0.6), s + to * far * (0.76 + 0.25 * wide) + UP * top * (0.8 - 0.1 * wide) - along * 6, a - along * 2 + UP * (3.5 - low), a + along * 17 - UP * low, b - along * 0.5 - UP * low }
end
function SHAPES.down(g, n, s)
	return laid(g, n, s, 0)
end
function SHAPES.press(g, n, s)
	return laid(g, n, s, 0.9)
end
-- Отлипает: плечо тянет вверх, кончик ещё держится.
function SHAPES.peel(g, n, s)
	local p = laid(g, n, s, 0)
	return { p[1], p[2] + UP * 9, p[3] + UP * 14, p[4] + UP * 17, p[5] + UP * 16, p[6] + UP * 8, p[7] + UP * 0.5 }
end
-- Взлетает над своим рядом и чуть наружу: через дорогу лапа возвращается уже выше кадра.
function SHAPES.lift(g, n, s)
	local p = laid(g, n, s, 0)
	local _, _, to, far = target(g, n, s)
	local out = to * 10 * step(far, 46, 70)
	return { p[1], p[2] + UP * 12, p[3] + UP * 24, p[4] + UP * 38 + out, p[5] + UP * 66 + out, p[6] + UP * 74 + out, p[7] + UP * 82 + out }
end
-- Заглядывает под неё: лопатка поднята перед лицом.
function SHAPES.show(g, n, s, clock)
	local f, r = side(g)
	local a = math.sin(clock * 6) * 1.5
	-- Впереди саней он стоит слева от дороги, и сани видят его справа: лопатка уходит в другую сторону.
	return { s, s + f * 8 + UP * 1 - r * 6, s + f * 15 + UP * 5 - r * 14, s + f * 19 + UP * 15 - r * 19, s + f * 19 + UP * 26 - r * 20, s + f * 16 + UP * 35 - r * (19 + a), s + f * 10 + UP * 43 - r * (18 + a) }
end
-- Хлопает: w это сторона, в хлопке лопатки сходятся.
function SHAPES.clap(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	if w == 0 then
		return SHAPES.sway(g, n, s, clock)
	end
	local gap = 2 + 17 * math.abs(math.sin(clock * 9.5)) ^ 1.4
	-- Над головой: перед мордой они закрывали бы смех.
	local c = g.home.Position + f * 17 + UP * 62
	return { s, s + f * 7 + UP * 5 + r * w * 12, s + f * 7 + UP * 22 + r * w * 22, c - UP * 15 + r * w * (gap + 14), c - UP * 5 + r * w * (gap + 7), c + UP * 5 + r * w * gap, c + UP * 17 + r * w * (gap + 1) }
end

local EASE: { [string]: (number) -> number } = {
	soft = function(u) return u * u * (3 - 2 * u) end,
	whip = function(u) return u ^ 2.6 end,
	rise = function(u) return 1 - (1 - u) ^ 3 end,
}
-- Что делает лапа n до конца шлепков.
local function plan(n: number): { Move }
	local z = LATE[n]
	local list: { Move } = {
		{ at = -4.22, to = "rest" }, { at = -3.75, to = "sway", ease = "rise", lag = 0.5 }, { at = -2.75, to = "sway" }, { at = -2.45, to = "rub", lag = 0.2 }, { at = -1.45 + z * 0.35, to = "rub" },
		{ at = z - 0.82, to = "up", ease = "rise", lag = 0.45 }, { at = z - 0.42, to = "cock", lag = 0.2 }, { at = z - 0.2, to = "cock" },
		{ at = z, to = "down", ease = "whip", lag = 0.32 }, { at = z + 0.05, to = "press" }, { at = z + 0.14, to = "down" }, { at = z + 0.16, to = "down" }, { at = z + 0.21, to = "peel", lag = 0.1 }, { at = z + 0.37, to = "lift", ease = "rise", lag = 0.25 }, { at = z + 1.1, to = "sway", lag = 0.2 },
	}
	return list
end
local PLAN = { plan(1), plan(2), plan(3) }
local function finale(n: number, hit: boolean): { Move }
	-- Сначала стекает в лужу и лишь потом надувается впереди.
	if hit then
		return { { at = 0.3, to = "rest", lag = 0.2 }, { at = 0.56, to = "rest" }, { at = 0.9, to = "clap", ease = "rise", lag = 0.3 }, { at = 3.1, to = "clap" }, { at = 3.7, to = "rest", lag = 0.3 } }
	elseif n == 2 then
		return { { at = 0.3, to = "rest", lag = 0.2 }, { at = 0.56, to = "rest" }, { at = 1.0, to = "show", ease = "rise", lag = 0.3 }, { at = 2.0, to = "show" }, { at = 2.7, to = "rest", lag = 0.3 } }
	end
	return { { at = 0.3, to = "rest", lag = 0.2 }, { at = 0.56, to = "rest" }, { at = 0.9 + n * 0.05, to = "sway", ease = "rise", lag = 0.4 }, { at = 1.9, to = "sway" }, { at = 2.6, to = "rest", lag = 0.3 } }
end
local HIT, MISS = { finale(1, true), finale(2, true), finale(3, true) }, { finale(1, false), finale(2, false), finale(3, false) }
local PASS: { Move } = { { at = 0.8, to = "rest", lag = 0.3 } }

local function limb(g: G, n: number, body: CFrame, clock: number)
	local k = g.rig.scale
	local name = ARMS[n]
	local s = (body * CFrame.new(((g.rig.nodes[g.rig.index[name .. "1"]].home :: Vector3) - (g.rig.nodes[g.rig.index.Body].home :: Vector3)))).Position
	local key = "arm" .. n
	local mine = g.data[key]
	if not mine then
		mine = { p = table.create(7, s), from = nil, track = "main", flat = 1, was = 1 }
		g.data[key] = mine
	end
	if mine.track ~= g.track then
		mine.track, mine.from, mine.was = g.track, table.clone(mine.p), mine.flat
	end
	local list: { Move } = if g.track == "main" then PLAN[n] elseif g.track == "hit" then HIT[n] elseif g.track == "miss" then MISS[n] else PASS
	local real = if g.track == "main" then g.t else g.since
	-- Задетые сани едут медленно, и последняя лапа, возвращаясь, прошла бы прямо перед камерой. Она ждёт наверху, пока все проедут.
	local t = if g.track == "main" and g.hit and n == 3 then math.min(real, LATE[3] + 0.5) else real
	local a, b = nil :: Move?, list[1]
	for i, move in list do
		if move.at > t then
			b, a = move, list[i - 1]
			break
		end
		a, b = move, move
	end
	local old = if a then SHAPES[a.to](g, n, s, clock) else mine.from
	local new = SHAPES[b.to](g, n, s, clock)
	if not old then
		old = new
	end
	local begin = if a then a.at else 0
	local u = if a == b then 1 else math.clamp((t - begin) / math.max(b.at - begin, 1e-3), 0, 1)
	local ease, lag = EASE[b.ease or "soft"], b.lag or 0
	for i = 1, 7 do
		-- Плечо идёт первым, кончик последним.
		local v = ease(math.clamp(u * (1 + lag) - lag * (i - 1) / 6, 0, 1))
		local p, q = (old :: { Vector3 })[i], new[i]
		if b.ease == "whip" then
			-- Шлепок сверху: сперва над местом, потом вниз. Наискось лапа прошла бы сквозь упряжку.
			local w = math.clamp(v * 1.6, 0, 1)
			mine.p[i] = Vector3.new(p.X + (q.X - p.X) * w, p.Y + (q.Y - p.Y) * v * v, p.Z + (q.Z - p.Z) * w)
		else
			mine.p[i] = p:Lerp(q, v)
		end
	end
	local f0 = if a then FLAT[a.to] or 0 else mine.was
	mine.flat = f0 + ((FLAT[b.to] or 0) - f0) * ease(u)
	-- После шлепка по лапе бежит волна.
	local hit = if g.track == "main" then real - LATE[n] else -1
	if hit > 0 and hit < 0.4 then
		for i = 3, 6 do
			mine.p[i] += UP * (math.sin(hit * 34 - i * 1.4) * 2.6 * math.exp(-hit * 8) * (if i >= 5 then 0.5 else 1) + (if i >= 5 then 0.6 * math.exp(-hit * 8) else 0))
		end
	end
	if hit > 0 and hit < 0.4 then -- кончик захлёстывает: шлёпнулся последним и отскочил
		mine.p[7] += UP * (math.abs(math.sin(hit * 17)) * 7 * math.exp(-hit * 9))
	end
	local c = Thread.curve(mine.p, mine.c)
	mine.c = c
	local chord = (mine.p[4] - mine.p[1]) * Vector3.new(1, 0, 1)
	local plane = UP:Cross(if chord.Magnitude > 2 then chord.Unit else g.home.LookVector)
	local tail = math.min(LONG * k, c.long) * (1 - BLADE)
	-- Скрутка делится на всю длину: спина переносится вдоль кривой без поворота, а разница с лопаткой набирается понемногу. Вся на запястье, она стянула бы его в нитку.
	local at: { Vector3 }, along: { Vector3 }, ups: { Vector3 } = {}, {}, {}
	local links = Thread.links(c, c.long - tail, WRIST - 1, 1.1, mine.links)
	mine.links = links
	for i, cut in CUT do
		-- Тянется плечо, а лопатка своей длины не меняет и ложится во всю метку. Звенья плеча гуще там, где оно гнётся: излома нет.
		local p, way = Thread.at(c, if i < WRIST then links[i] else c.long - tail * (1 - cut) / (1 - BLADE))
		local out = way:Cross(plane)
		local q = mine.flat * step(cut, 0.3, 0.6)
		local up = out:Lerp(UP, q)
		if up.Magnitude < 0.1 or math.abs(up.Unit:Dot(way)) > 0.98 then
			up = out + UP * 0.2 + g.home.LookVector * -0.2
		end
		at[i], along[i], ups[i] = p, way, up
	end
	if _G.ARM then local z="" for i=2,#CUT do z ..= string.format(" %d", math.deg(math.acos(math.clamp(along[i-1]:Dot(along[i]),-1,1)))) end print("УГОЛ", n, string.format("%.2f", g.t), z) end
	local carry: { Vector3 } = { ups[1] }
	for i = 2, WRIST do
		local axis = along[i - 1]:Cross(along[i])
		carry[i] = if axis.Magnitude < 1e-3 then carry[i - 1] else CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, along[i - 1]:Dot(along[i]))):VectorToWorldSpace(carry[i - 1])
	end
	local way = along[WRIST]
	local have, want = carry[WRIST] - way * carry[WRIST]:Dot(way), ups[WRIST] - way * ups[WRIST]:Dot(way)
	local turn = math.atan2(have:Cross(want):Dot(way), have:Dot(want))
	-- Возле полуоборота угол перескакивает с плюса на минус: держимся стороны прошлого кадра.
	local was = mine.turn or 0
	if turn - was > math.pi and was > -4 then
		turn -= 2 * math.pi
	elseif was - turn > math.pi and was < 4 then
		turn += 2 * math.pi
	end
	mine.turn = turn
	for i = 1, #CUT do
		local up = if i < WRIST then CFrame.fromAxisAngle(along[i], turn * (i - 1) / (WRIST - 1)):VectorToWorldSpace(carry[i]) else ups[i]
		g.fixed[name .. i] = Thread.frame(at[i], along[i], up)
	end
end

-- Шлепок качает всё тело: подскок перед ним, просадка после.
local function beat(x: number): (number, number)
	local jump = if x > -0.24 and x < 0.02 then math.sin((x + 0.24) / 0.26 * math.pi) else 0
	local sink = if x >= 0 then math.exp(-x * 7) * math.cos(x * 15) else 0
	return jump, sink
end

local function frame(g: G, dt: number)
	local t, data, k = g.t, g.data, g.rig.scale
	local clock = (data.clock or 0) + dt
	data.clock = clock
	if g.live then -- быстрые сани уезжают раньше последнего шлепка, а лапе всё равно надо лечь на своё место
		data.blows = g.live.blows
	end
	local low, high = -99, 99
	if data.blows and g.track == "main" then
		local shift = data.shift or { 0, 0, 0 }
		data.shift = shift
		data.turned = data.turned or {}
		for n, late in LATE do
			local blow = data.blows[n]
			if t < late - 0.6 or not blow then
				continue
			end
			local sx = g.ride.x + (data.shove or 0)
			local ahead, behind = blow.a - g.ride.d, g.ride.d - blow.b
			local way = data.turned[n] -- в какую сторону от лопатки уходят сани
			if not way then
				local gap = sx - blow.x
				way = if math.abs(gap) > 5 then math.sign(gap) elseif math.abs(blow.x) > 4 then -math.sign(blow.x) else (if gap >= 0 then 1 else -1)
				if t > late - 0.13 then
					data.turned[n], data.kick = way, way
				end
			end
			if t < late then
				shift[n] += ((if ahead < 60 and behind < 10 then -way * RIM else 0) - shift[n]) * (1 - math.exp(-dt * 16))
			end
			local power = step(t, late - 0.13, late) * (1 - step(t, late + 0.26, late + 0.42)) * math.clamp((44 - ahead) / 8, 0, 1) * math.clamp((14 - behind) / 6, 0, 1)
			local edge = blow.x + shift[n] + way * (BESIDE - 45 * (1 - power))
			if way > 0 then
				low = math.max(low, edge)
			else
				high = math.min(high, edge)
			end
		end
	end
	Giants.squeeze(g, dt, low, high)
	local o, i = g.now, g.slot.Body
	if (g.track == "hit" or g.track == "miss") and g.since > 0.36 and not data.moved then
		data.moved = true
		Giants.move(g, Giants.far(g, 3.5), -74, -124)
		Giants.crush(g, -72, 44, 90, g.at - 36)
		for n = 1, 3 do -- лапы переезжают вместе с телом
			data["arm" .. n].from = nil
		end
	end
	-- Дышит и чуть колышется всегда.
	local breath = math.sin(clock * (if t < -4.3 then 1.7 else 2.6))
	add(g, "Mid", 0, 0, math.sin(clock * 1.3) * 1.6, 0, 0.09 * breath)
	add(g, "Top", 0, 0, math.sin(clock * 1.3 - 0.8) * 2.2, 0, 0.09 * breath)
	add(g, "FlankL", 0, 0, 0, -0.09 * breath)
	add(g, "FlankR", 0, 0, 0, 0.09 * breath)
	local up, lean = 0, 0
	if g.track == "main" and t > -0.5 then
		for n, late in LATE do
			local jump, sink = beat(t - late)
			up += jump * 4.5
			add(g, "Mid", -7 * sink, 0, (n - 2) * 6 * sink, 0, 0.55 * jump - 0.8 * sink)
			add(g, "Top", -5 * sink, 0, (n - 2) * 5 * sink, 0, 0.5 * jump - 0.7 * sink)
			add(g, "FlankL", 0, 0, 0, 0.3 * jump - 0.5 * sink)
			add(g, "FlankR", 0, 0, 0, -0.3 * jump + 0.5 * sink)
			lean += (n - 2) * 3 * jump
		end
	elseif g.track == "hit" and g.since > 0.9 and g.since < 3.1 then
		local h = math.abs(math.sin(g.since * 9.5))
		up += 6 * h
		add(g, "Mid", 0, 0, 0, 0, 0.6 * h - 0.4)
		add(g, "Top", 0, 0, 0, 0, 0.6 * h - 0.4)
		add(g, "FlankL", 0, 0, 0, 0.4 * h - 0.3)
		add(g, "FlankR", 0, 0, 0, 0.3 - 0.4 * h)
	end
	local home = g.home * CFrame.new(o[i + 4], (g.rig.nodes[g.rig.index.Body].home :: Vector3).Y + o[i + 5] + up, o[i + 6])
	local body = home * CFrame.Angles(o[i + 1] * math.pi / 180, o[i + 2] * math.pi / 180, (o[i + 3] + lean) * math.pi / 180)
	g.fixed.Body = body
	data.body = body
	g.fixed.Pool = g.home * CFrame.new(0, 0, 0.6 * k)
	for n = 1, 3 do
		limb(g, n, body, clock)
	end
	-- Опорные лапы переступают кончиками.
	for n, leg in { "LegAL2", "LegAR2", "LegBL2", "LegBR2", "LegC2" } do
		add(g, leg, math.sin(clock * 1.9 + n * 1.3) * 5, math.sin(clock * 1.5 + n * 2) * 6)
	end
	-- Пузырь дремоты.
	if t < -4.7 and math.sin(clock * 1.7) > 0.7 then
		puff(g, "snore", body * CFrame.new(0, 5, -22), 0.1)
	end
end

local function slap(n: number): (G) -> ()
	return function(g: G)
		local blow = g.data.blows and g.data.blows[n]
		if not blow then
			return
		end
		local at = Path.frame((blow.a + blow.b) / 2, blow.x, 1)
		puff(g, if n % 2 == 1 then "slapA" else "slapB", at, 0.16)
		Fx.smash(at * CFrame.new(0, 1, if n == 1 then 14 else -14), Vector3.zero)
		Fx.shake(3.4)
		Sound.play("crash", 0.75 + n * 0.08, 1)
		Sound.play("jump", 0.42 + n * 0.05, 1.3)
	end
end

local look: Giants.Look = {
	id = "giant_octopus", height = 40, x = 76, d = 20, ahead = { 0.36, 0, 1e4 }, yaw = 32, reach = 0, turn = function(g: G): number return if g.hit then 1.6 else 1.25 end, -- над задетыми санями лапа сначала поднимается
	poses = poses,
	main = {
		{ at = -4.95, pose = "sleep" }, { at = -4.75, pose = "stir" }, { at = -4.42, pose = "stir" }, { at = -4.2, pose = "coil" }, { at = -3.96, pose = "pop", ease = "rise" }, { at = -3.8, pose = "pop" },
		{ at = -3.58, pose = "land", ease = "fall" }, { at = -3.3, pose = "stand", ease = "back" }, { at = -2.8, pose = "stand" }, { at = -2.45, pose = "smirk" }, { at = -1.5, pose = "smirk" },
		{ at = -0.85, pose = "inhale" }, { at = -0.3, pose = "inhale" }, { at = 0, pose = "work", ease = "fall" }, { at = 1.0, pose = "work" }, { at = 1.25, pose = "stand" },
	},
	miss = { { at = 0.3, pose = "coil", ease = "fall" }, { at = 0.52, pose = "coil" }, { at = 0.74, pose = "pop", ease = "rise" }, { at = 1.0, pose = "peek" }, { at = 1.75, pose = "peek" }, { at = 2.0, pose = "sad" }, { at = 2.5, pose = "sad" }, { at = 3.2, pose = "sleep" } },
	hit = { { at = 0.3, pose = "coil", ease = "fall" }, { at = 0.52, pose = "coil" }, { at = 0.74, pose = "pop", ease = "rise" }, { at = 0.95, pose = "glad" }, { at = 3.1, pose = "glad" }, { at = 3.4, pose = "stand" }, { at = 4.1, pose = "sleep" } },
	pass = { { at = 0.5, pose = "stand" }, { at = 1.4, pose = "stand" }, { at = 2.3, pose = "sleep" } },
	soft = {
		Mid = { 15, 0.16, 0.012 }, Top = { 13, 0.14, 0.02 }, Slice = { 11, 0.12, 0.05 }, FlankL = { 14, 0.16, 0.01 }, FlankR = { 14, 0.16, 0.01 }, CheekL = { 16, 0.2, 0.02 }, CheekR = { 16, 0.2, 0.02 }, Jaw = { 24, 0.3, 0.01 }, BrowL = { 22, 0.3, 0.01 }, BrowR = { 22, 0.3, 0.01 },
	},
	feet = {},
	gaze = { neck = "Mid", head = "Mid", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 3.4, shut = -124 },
	build = function(g: G)
		for _, name in { "slapA", "slapB" } do
			Giants.cloud(g, name, Vector3.new(16, 2, 34), { tex = "smoke", colors = SUGAR, size = 9, rate = 70, life = 0.7, speed = 24, up = -14, spin = 60, alpha = 0.15, grow = 1.4 })
		end
		Giants.cloud(g, "sugar", Vector3.new(34, 26, 34), { tex = "sprinkle", colors = { "FFFFFF", "FFF3A8" }, size = 1.8, rate = 60, life = 1.2, speed = 30, up = -50, spin = 160 })
		Giants.cloud(g, "hit", Vector3.new(16, 3, 26), { tex = "smoke", colors = SUGAR, size = 9, rate = 60, life = 0.8, speed = 14, up = -10, spin = 60, alpha = 0.15, grow = 1.5 })
		Giants.cloud(g, "snore", Vector3.new(2, 2, 2), { tex = "bubble", colors = { "FFFFFF" }, size = 5, rate = 6, life = 1.6, speed = 4, up = 9, alpha = 0.25, grow = 1.2 })
	end,
	frame = frame,
	camera = function(g: G, pos: any, look: any)
		-- Лапы проходят высоко: взгляд выше на замахе, во время шлепков обратно на дорогу.
		local k = step(g.t, -1.3, -0.8) * (1 - step(g.t, -0.1, 0.25))
		pos.d -= 8 * k
		look.y += 4 * k
		-- Лапа отлипает рядом с камерой: та держится от неё подальше.
		local near, shift = step(g.t, 0.56, 0.74) * (1 - step(g.t, 1.15, 1.4)), g.data.shift
		if near > 0 and shift then
			local edge = -40
			for n, blow in g.data.blows do
				local x = blow.x + shift[n]
				if x < g.ride.x then
					edge = math.max(edge, x)
				end
			end
			local aside = (math.max(pos.x, edge + 36) - pos.x) * near
			pos.x += aside
			look.x += aside * 0.3
		end
	end,
	cues = {
		{ at = -4.72, act = function()
			Sound.play("feed", 0.7, 0.8)
		end },
		{ at = -4.12, act = function(g: G)
			puff(g, "sugar", g.home * CFrame.new(0, 22, 0), 0.5)
			Sound.play("jump", 0.5, 1.6)
			Sound.play("hatch", 0.8, 0.7)
		end },
		{ at = -3.6, act = function()
			Sound.play("land", 0.7, 1.2)
			Fx.shake(1.2)
		end },
		{ at = -2.4, act = function()
			Sound.play("wild", 0.85, 0.7)
		end },
		{ at = -0.8, act = function()
			Sound.play("boost", 0.7, 0.9)
		end },
		{ at = 0, act = slap(1) },
		{ at = 0.36, act = slap(2) },
		{ at = 0.72, act = slap(3) },
		{ at = 1.8, act = function(g: G)
			puff(g, "sugar", g.home * CFrame.new(0, 22, 0), 0.4)
			Sound.play("jump", 0.55, 1.1)
		end },
		{ at = 2.2, act = function(g: G)
			Sound.play(if g.hit then "tame" else "feed", if g.hit then 0.9 else 0.6, 0.8)
		end },
	},
}
return look
