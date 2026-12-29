--!strict
-- Мармеладный осьминог, второй удар: скакалка. Раскатывает лопатками мармеладную верёвку, перебрасывает одну лапу через дорогу, ставит её на левую обочину и крутит верёвку над дорогой.
-- Два шлепка по дороге задают счёт, на третий прыгают сани. Подпрыгивает в такт сам. Промах: верёвка срывается и обматывает его. Попал: скачет через неё сам, вдвое быстрее.
local Alive = require(script.Parent.Parent.Alive)
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Make = require(script.Parent.Parent.Make)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local Thread = require(script.Parent.Parent.Thread)
local one = require(script.Parent:WaitForChild("candy")) :: any

type G = Giants.Giant
type Move = { at: number, to: string, ease: string?, lag: number? }
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local UP, RAD = Vector3.yAxis, math.pi / 180
local ARMS = 3

-- ---------- счёт ----------
local TURN = 0.76 -- один оборот
local FIRST = -2 * TURN -- первый шлепок, ещё через два оборота третий: ровно в 0
local LET = 0.1 -- верёвка прошла под санями, дальше она уже не в лад
local SKIP, OWN = 0.4, 0.36 -- оборот, когда прыгает сам, и с какой секунды крутит: сперва верёвка долетает до него понизу
local function own(g: G): number
	return math.max(0, g.since - OWN)
end
-- Угол верёвки от нижней точки: до шлепка больше нуля, она впереди и падает к саням. Внизу она вязнет на дороге, вверху летит.
local function phase(t: number): number
	local a = math.max(t, FIRST - TURN / 2) / TURN * 2 * math.pi
	return -(a - 0.6 * math.sin(a))
end
-- Секунд до ближайшего шлепка, с минусом после него.
local function near(t: number, turn: number): number
	return (t / turn + 0.5) % 1 * turn - turn / 2
end

-- ---------- верёвка ----------
local HIGH, REACH, BACK, TOP = 32, 50, 22, 40 -- высота концов; насколько верёвка уходит вперёд, назад и вверх от них
local LINKS, THICK = 22, 2.6
local ALONG = { 0, 0.03, 0.085, 0.18, 0.34, 0.5, 0.66, 0.82, 0.915, 0.97, 1 } -- опорные точки по длине
local EVEN: { number } = {} -- те же точки через равные промежутки: для витков
for i = 1, #ALONG do
	EVEN[i] = (i - 1) / (#ALONG - 1)
end
local BELLY = { 0, 0.42, 0.85, 0.985, 1, 1, 1, 0.985, 0.85, 0.42, 0 } -- насколько точка ушла от рук: внизу верёвка лежит плашмя во всю дорогу

local function spot(g: G, d: number, x: number, y: number): Vector3
	return Path.frame(g.spot.d + d, x, y).Position
end
-- Над дорогой между лапами.
local function swing(g: G, a: Vector3, b: Vector3, out: { Vector3 })
	local t = g.t
	local open = step(t, -2.05, -1.74)
	-- На медленных санях упряжка к предыдущему шлепку уже рядом: он ложится дальше.
	local early = math.max(0, 57 - 0.575 * g.pace) * (1 - step(t, -0.55, -0.3))
	for i, along in ALONG do
		local w = BELLY[i]
		local mid = 1 - (along * 2 - 1) ^ 2
		local ph = phase(t) + 0.1 * mid - 0.3 * (1 - w) -- бока идут за руками, середина отстаёт
		local s, c = math.sin(ph), math.cos(ph)
		local d = 4.5 + early + (if s < 0 then BACK * s elseif c > 0 then REACH * s else REACH * s * s)
		local y = HIGH - (if c > 0 then HIGH + 1.5 else TOP) * c
		local p = a:Lerp(b, along)
		local flat = Path.frame(g.spot.d + d):PointToObjectSpace(p).X
		local since = -near(t, TURN)
		if since > 0 and since < 0.3 then -- шлёпнулась: по ней бежит волна
			y += 1.6 * math.exp(-since * 10) * math.sin(since * 60 - along * 22) * w
		end
		out[i] = p:Lerp(spot(g, d, flat, y), w * open)
		if i > 1 and i < #ALONG then
			out[i] = Vector3.new(out[i].X, math.max(out[i].Y, Path.frame(g.spot.d).Y + Giants.floor(flat) + THICK / 2), out[i].Z)
		end
	end
end
-- Вокруг него самого: over голову и под собой, пока он в прыжке.
local function skip(g: G, a: Vector3, b: Vector3, out: { Vector3 })
	local f = g.home.LookVector
	local ph = -own(g) / SKIP * 2 * math.pi
	for i, along in ALONG do
		local w = BELLY[i]
		local q = ph + 0.25 * (1 - (along * 2 - 1) ^ 2)
		local s, c = math.sin(q), math.cos(q)
		local p = a:Lerp(b, along)
		local y = p.Y - (if c > 0 then p.Y - g.home.Position.Y - 4 else 40) * c
		out[i] = p:Lerp(Vector3.new(p.X, y, p.Z) + f * (36 * s), w)
	end
end
-- Обмотала его: виток через рот, виток через лоб, глаза между ними.
local function wrap(g: G, body: CFrame, out: { Vector3 }, clock: number)
	local sink = (g.out[g.slot.Mid + 5] + g.out[g.slot.Top + 5] * 0.6) * g.rig.scale -- оседает вместе с макушкой
	for i, u in EVEN do
		local a = 9 - u * 10.4
		local y = 7 + 17 * a / 2 / math.pi
		local r = 24.5 - 0.32 * y + 0.4 * math.sin(clock * 13 + i)
		out[i] = body * Vector3.new(math.sin(a) * r, y + sink * math.clamp(y / 22, 0, 1), -math.cos(a) * r)
	end
end

local function rope(g: G, body: CFrame, clock: number)
	local data = g.data
	local tie = data.arms[3].p :: { Vector3 }
	local k = step(g.t, -1.95, -1.76) * 2 -- у стоящей лапы верёвка держится за середину, а не за кончик
	local at = 7 - k
	local a = tie[math.floor(at)]:Lerp(tie[math.ceil(at)], at % 1)
	local b = data.arms[1].p[7]
	local list, new = data.rope, data.next
	local thick = THICK * step(g.t, -2.42, -2.2)
	if g.track == "main" then
		swing(g, a, b, list)
	else
		if not data.loose and not data.moved then
			data.loose = table.clone(list)
		end
		local u = g.since / 0.42
		if g.track == "hit" then
			skip(g, a, b, new)
			thick *= 1 - step(g.since, 3.5, 3.8)
		elseif g.track == "miss" then
			wrap(g, body, new, clock)
			thick *= (1 + 0.5 * step(g.since, 0.2, 0.5)) * (1 - step(g.since, 3.0, 3.3)) -- сжалась и стала толще
		else
			for i in ALONG do
				new[i] = (body * CFrame.new(0, 8, -16)).Position -- втянул обратно
			end
			thick *= 1 - math.clamp(u, 0, 1)
		end
		for i, along in ALONG do
			-- Правый конец в лапе, левый сорвался и летит последним, как хлыст.
			local v = if data.moved then 1 else math.clamp(u * 1.6 - 0.6 * (1 - along), 0, 1)
			if v >= 1 then
				list[i] = new[i]
			else
				-- Сперва падает, волочится низом и только у него взлетает: сани и камеру не задевает.
				local from: Vector3 = data.loose[i]
				local w, low = v * v * (3 - 2 * v), Path.frame(g.at).Y + 1.5
				local y = low + (from.Y - low) * math.max(0, 1 - g.since / 0.14) ^ 2
				local q = from:Lerp(new[i], w)
				q = Vector3.new(q.X, y + (new[i].Y - y) * w ^ 3, q.Z)
				-- Пока не миновала сани вбок, остаётся позади них.
				local sled = Path.frame(g.ride.d, g.ride.x)
				local rel = sled:PointToObjectSpace(q)
				local back = 3 + 7 * math.min(1, g.since / 0.1) - math.max(0, rel.X - 8) * 2
				list[i] = sled * Vector3.new(rel.X, rel.Y, math.max(rel.Z, back))
			end
		end
	end
	local c = Thread.curve(list, data.curve)
	data.curve = c
	data.mid = list[6]
	local cuts = Thread.links(c, c.long, LINKS, 0.5, data.cuts)
	data.cuts = cuts
	local from = Thread.at(c, 0)
	for i, link in data.links do
		local to = Thread.at(c, cuts[i + 1] or c.long)
		local gap = to - from
		if thick < 0.05 or gap.Magnitude < 0.05 then
			link[1].CFrame, link[2].CFrame = CFrame.new(0, -500, 0), CFrame.new(0, -500, 0)
		else
			link[1].Size = Vector3.new(gap.Magnitude, thick, thick)
			link[1].CFrame = CFrame.lookAt((from + to) / 2, to, if math.abs(gap.Unit.Y) > 0.95 then Vector3.zAxis else UP) * CFrame.Angles(0, math.pi / 2, 0)
			link[2].Size = Vector3.one * thick
			link[2].CFrame = CFrame.new(to)
		end
		from = to
	end
end

-- ---------- лапы ----------
-- Точки лапы: 1 правая сторона дороги (ближе к игроку), 2 средняя, 3 через дорогу.
local SHAPES: { [string]: (G, number, Vector3, number) -> { Vector3 } } = setmetatable({}, { __index = one.kin.shapes }) :: any
local FLAT: { [string]: number } = { rest = 1, rub = 1, plant = 1, tap = 1 }
local function side(g: G): (Vector3, Vector3)
	return g.home.LookVector, g.home.RightVector
end
-- Растягивает раскатанную верёвку перед собой.
function SHAPES.pull(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	if w == 0 then
		return SHAPES.tap(g, n, s, clock)
	end
	local c = g.home.Position + f * 30 + UP * 24 + r * (w * 29)
	return { s, s + f * 5 + r * w * 8 + UP * 3, s + f * 10 + r * w * 17 + UP * 5, c - UP * 12 + r * w * 7 - f * 3, c - UP * 4 + r * w * 6, c + UP * 1 + r * w * 3, c }
end
-- Крутит правый конец: рука чуть впереди верёвки. Держит низко, лицо остаётся на виду.
function SHAPES.crank(g, n, s, clock)
	local a = phase(g.t) - 0.7
	local hand = spot(g, 4.5 + 7 * math.sin(a), 38, 13 - 5 * math.cos(a))
	local function at(u: number, out: number, up: number): Vector3
		local p = s:Lerp(hand, u)
		return p + Vector3.new(out, up, 0)
	end
	return { s, at(0.12, 3, 4), at(0.3, 7, 8), at(0.5, 9, 9), at(0.7, 8, 7), at(0.87, 5, 4), hand }
end
-- Летит через дорогу верхом.
function SHAPES.over(g, n, s, clock)
	local d = g.at - g.spot.d
	return { s, s + UP * 20 + Vector3.new(-3, 0, 0), spot(g, d + 6, 46, 58), spot(g, d + 4, 24, 72), spot(g, d - 4, 0, 78), spot(g, d - 14, -16, 74), spot(g, d - 26, -26, 68) }
end
-- Стоит лопаткой на левой обочине, верёвка завязана у запястья. Каждый оборот тянет её за собой.
function SHAPES.plant(g, n, s, clock)
	local d = g.at - g.spot.d
	local a = phase(g.t) - 0.7
	local tug = 3 * math.sin(a)
	return { s, spot(g, d + 7, 54, 44), spot(g, d + 5, 14, 68), spot(g, d - 8, -30, 63), spot(g, 9 + tug, -45, HIGH - 2 * math.cos(a)), spot(g, 6 + tug * 0.3, -48, 5), spot(g, -15, -48, 0.4) }
end
-- Отпустило: лапа взлетает и уходит обратно над дорогой.
function SHAPES.lift(g, n, s, clock)
	local d = g.at - g.spot.d
	return { s, s + UP * 20 + Vector3.new(-3, 0, 0), spot(g, d + 6, 52, 60), spot(g, d + 6, 34, 78), spot(g, d + 4, 14, 86), spot(g, d + 2, -4, 84), spot(g, d, -18, 76) }
end
-- Лежит завитком и прихлопывает кончиком в такт.
function SHAPES.tap(g, n, s, clock)
	local f, r = side(g)
	local x = if g.track == "hit" then near(own(g), SKIP) else near(if g.track == "main" then g.t else g.since, TURN)
	local up = 13 * math.min(1, math.abs(x) / 0.2) ^ 0.7
	return { s, s + f * 8 + UP * 1.5 - r * 2, s + f * 15 - UP * 1 - r * 5, s + f * 21 - UP * 2 - r * 11, s + f * 22 + UP * (up * 0.2 - 2) - r * 19, s + f * 18 + UP * (up * 0.6 - 2) - r * 25, s + f * 12 + UP * (up - 2) - r * 29 }
end
-- Скачет сам: концы в разведённых лопатках.
function SHAPES.hold(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	if w == 0 then
		return SHAPES.tap(g, n, s, clock)
	end
	local a = -own(g) / SKIP * 2 * math.pi - 0.7
	local c = g.home.Position + f * (4 + 4 * math.sin(a)) + UP * (28 - 4 * math.cos(a)) + r * (w * 39)
	return { s, s + f * 4 + r * w * 5 + UP * 1, s + f * 6 + r * w * 11 + UP * 1, s + f * 6 + r * w * 17 + UP * 4, c - UP * 9 - r * w * 3, c - UP * 4 + r * w * 1, c }
end
-- Примотана к боку, кончик трепыхается.
function SHAPES.bound(g, n, s, clock)
	local f, r = side(g)
	local w = n - 2
	local b = math.sin(clock * 21 + n * 2) * 4
	if w == 0 then
		return SHAPES.tap(g, n, s, clock)
	end
	return { s, s + f * 4 + r * w * 3 + UP * 2, s + f * 5 + r * w * 4 + UP * 6, s + f * 4 + r * w * 5 + UP * 12, s + f * 2 + r * w * 8 + UP * 18, s + r * w * (13 + b * 0.4) + UP * (24 + b * 0.3), s + r * w * (20 + b) + UP * (27 + b) }
end

local EASE: { [string]: (number) -> number } = {
	soft = function(u) return u * u * (3 - 2 * u) end,
	fall = function(u) return u * u end,
	rise = function(u) return 1 - (1 - u) ^ 3 end,
}
local START: { Move } = { { at = -4.22, to = "rest" }, { at = -3.75, to = "sway", ease = "rise", lag = 0.5 }, { at = -2.75, to = "sway" }, { at = -2.45, to = "rub", lag = 0.2 }, { at = -2.36, to = "rub" }, { at = -2.16, to = "pull", ease = "rise" } }
local function then_(more: { Move }): { Move }
	local out = table.clone(START)
	table.move(more, 1, #more, #out + 1, out)
	return out
end
local MAIN: { { Move } } = {
	then_({ { at = -1.78, to = "crank", lag = 0.2 } }),
	{ { at = -4.22, to = "rest" }, { at = -3.75, to = "sway", ease = "rise", lag = 0.5 }, { at = -2.4, to = "sway" }, { at = -1.9, to = "tap" } },
	then_({ { at = -2.1, to = "pull" }, { at = -1.92, to = "over", lag = 0.25 }, { at = -1.74, to = "plant", ease = "fall", lag = 0.2 } }),
}
local HIT: { Move } = { { at = 0.45, to = "hold", lag = 0.2 }, { at = 3.4, to = "hold" }, { at = 3.9, to = "rest", lag = 0.3 } }
local HIT3: { Move } = { { at = 0.2, to = "lift", ease = "rise", lag = 0.2 }, { at = 0.55, to = "hold", lag = 0.2 }, { at = 3.4, to = "hold" }, { at = 3.9, to = "rest", lag = 0.3 } }
local MISS: { Move } = { { at = 0.4, to = "bound", lag = 0.2 }, { at = 2.9, to = "bound" }, { at = 3.5, to = "rest", lag = 0.3 } }
local MISS3: { Move } = { { at = 0.2, to = "lift", ease = "rise", lag = 0.2 }, { at = 0.55, to = "bound", lag = 0.2 }, { at = 2.9, to = "bound" }, { at = 3.5, to = "rest", lag = 0.3 } }
local PASS: { Move } = { { at = 0.3, to = "lift", lag = 0.2 }, { at = 1, to = "rest", lag = 0.3 } }

-- Семь точек лапы n сейчас: между состояниями плечо идёт первым, кончик последним. Кости по ним ставит лапа первого удара.
local function arm(g: G, n: number, body: CFrame, clock: number)
	local nodes, index = g.rig.nodes, g.rig.index
	local s = (body * CFrame.new((nodes[index["Arm" .. (if n == 1 then "L" elseif n == 2 then "M" else "R") .. "1"]].home :: Vector3) - (nodes[index.Body].home :: Vector3))).Position
	local mine = g.data.arms[n]
	if mine.track ~= g.track then
		mine.track, mine.from, mine.was = g.track, table.clone(mine.p), mine.flat
	end
	local main = g.track == "main"
	local list = if main then MAIN[n] elseif g.track == "hit" then (if n == 3 then HIT3 else HIT) elseif g.track == "miss" then (if n == 3 then MISS3 else MISS) else PASS
	local t = if main then g.t else g.since
	local a, b = nil :: Move?, list[1]
	for i, move in list do
		if move.at > t then
			b, a = move, list[i - 1]
			break
		end
		a, b = move, move
	end
	local new = SHAPES[b.to](g, n, s, clock)
	local old = if a then SHAPES[a.to](g, n, s, clock) else mine.from or new
	if #old == 0 then
		old = new
	end
	local begin = if a then a.at else 0
	local u = if a == b or not a and main then 1 else math.clamp((t - begin) / math.max(b.at - begin, 1e-3), 0, 1)
	local ease, lag = EASE[b.ease or "soft"], b.lag or 0
	for i = 1, 7 do
		mine.p[i] = old[i]:Lerp(new[i], ease(math.clamp(u * (1 + lag) - lag * (i - 1) / 6, 0, 1)))
	end
	local f0 = if a then FLAT[a.to] or 0 else mine.was
	mine.flat = f0 + ((FLAT[b.to] or 0) - f0) * ease(u)
	-- limb в миг смены дорожки ставит лапу ровно по точкам from.
	local key = "arm" .. n
	local skin = g.data[key] or { p = table.create(7, s), track = "pass" }
	g.data[key] = skin
	skin.from, skin.was = mine.p, mine.flat
	local track, since = g.track, g.since
	g.track, g.since = "pass", 0
	one.kin.limb(g, n, body, clock)
	g.track, g.since = track, since
end

-- ---------- тело ----------
local function frame(g: G, dt: number)
	local t, data, k = g.t, g.data, g.rig.scale
	local clock = (data.clock or 0) + dt
	data.clock = clock
	local o, i = g.now, g.slot.Body
	if (g.track == "hit" or g.track == "miss") and not data.moved and g.since > 0.56 and g.ride.d > g.at + 12 then
		data.moved = true
		Giants.move(g, Giants.far(g, 3.5), -74, -124)
		Giants.crush(g, -72, 44, 90, g.at - 36)
		data.rise, data.shore = g.since, g.home
		g.data.loose = nil -- верёвка уже на нём
	end
	if data.rise then -- впереди выныривает из лужи
		local u = math.clamp((g.since - data.rise) / 0.3, 0, 1)
		g.home = data.shore * CFrame.new(0, -46 * (1 - u) ^ 2 + 9 * math.sin(math.pi * u), 0)
	end
	local breath = math.sin(clock * (if t < -4.3 then 1.7 else 2.6))
	add(g, "Mid", 0, 0, math.sin(clock * 1.3) * 1.6, 0, 0.09 * breath)
	add(g, "Top", 0, 0, math.sin(clock * 1.3 - 0.8) * 2.2, 0, 0.09 * breath)
	add(g, "FlankL", 0, 0, 0, -0.09 * breath)
	add(g, "FlankR", 0, 0, 0, 0.09 * breath)
	-- Скачет в такт: в воздухе, пока верёвка внизу. Между прыжками приседает.
	local up, lean = 0, 0
	local solo = g.track == "hit"
	solo = solo and t > 0.21 -- последний прыжок в лад с дорогой он допрыгивает
	local beat = if solo then step(g.since, 0.2, 0.36) * (1 - step(g.since, 3.2, 3.4)) elseif t < 0.21 then step(t, -1.85, -1.6) else 0
	if beat > 0 then
		local x = if solo then near(own(g), SKIP) else near(t, TURN)
		local air = if solo then 0.14 else 0.21
		local h = math.max(0, 1 - (x / air) ^ 2)
		local rest = math.clamp((math.abs(x) - air) / ((if solo then SKIP else TURN) / 2 - air), 0, 1)
		local sink = math.sin(math.min(rest, 1) * math.pi * 0.5) * beat
		up = (if solo then 9 else 7) * h * beat
		add(g, "Mid", 0, 0, 0, 0, (0.5 * h - 0.75 * sink) * beat)
		add(g, "Top", 0, 0, 0, 0, (0.4 * h - 0.6 * sink) * beat)
		add(g, "FlankL", 0, 0, 0, (0.35 * h - 0.6 * sink) * beat)
		add(g, "FlankR", 0, 0, 0, (0.6 * sink - 0.35 * h) * beat)
		lean = (if math.floor((t + 9.12) / TURN + 0.5) % 2 == 0 then 5 else -5) * h * beat
		-- Передние лапки хлопают перед собой на каждый шлепок.
		local clap = math.max(0, 1 - math.abs(x) / 0.2) * beat
		add(g, "LegAL1", 26 * clap, -58 * clap)
		add(g, "LegAR1", 26 * clap, 58 * clap)
	end
	if g.track == "miss" and data.moved then
		-- Связан: бьётся, прыгает на месте и заваливается.
		local x = g.since
		local wild = step(x, 0.9, 1.1) * (1 - step(x, 2.3, 2.6))
		up += 5 * math.abs(math.sin(x * 9)) * wild
		lean += 11 * math.sin(x * 4.5) * wild
	end
	local home = g.home * CFrame.new(o[i + 4], (g.rig.nodes[g.rig.index.Body].home :: Vector3).Y + o[i + 5] + up, o[i + 6])
	local body = home * CFrame.Angles(o[i + 1] * RAD, o[i + 2] * RAD, (o[i + 3] + lean) * RAD)
	g.fixed.Body = body
	data.body = body
	g.fixed.Pool = (data.shore or g.home) * CFrame.new(0, 0, 0.6 * k)
	for n = 1, ARMS do
		arm(g, n, body, clock)
	end
	rope(g, body, clock)
	-- Глаза ходят за верёвкой, голова кивает следом. Связанный косит.
	local look = if g.track == "main" then step(t, -1.95, -1.75) elseif solo then step(g.since, 0.3, 0.5) else 0
	if look > 0 then
		local p = body:PointToObjectSpace(data.mid)
		local pitch, yaw = math.atan2(p.Y - 15, Vector2.new(p.X, p.Z).Magnitude) / RAD, math.atan2(-p.X, -p.Z) / RAD
		for _, eye in { "EyeL", "EyeR" } do
			add(g, eye, math.clamp(pitch, -20, 24) * look, math.clamp(yaw, -24, 24) * look)
		end
		add(g, "Mid", math.clamp(pitch, -30, 40) * 0.2 * look, math.clamp(yaw, -40, 40) * 0.25 * look)
	elseif g.track == "miss" then
		local cross = step(g.since, 0.15, 0.35)
		local a = clock * 9
		add(g, "EyeL", 14 * math.sin(a) * cross, 18 * math.cos(a) * cross)
		add(g, "EyeR", 14 * math.sin(a + 2.4) * cross, -18 * math.cos(a) * cross)
	end
	for n, leg in { "LegAL2", "LegAR2", "LegBL2", "LegBR2", "LegC2" } do
		add(g, leg, math.sin(clock * 1.9 + n * 1.3) * 5, math.sin(clock * 1.5 + n * 2) * 6)
	end
	if t < -4.7 and math.sin(clock * 1.7) > 0.7 then
		puff(g, "snore", body * CFrame.new(0, 5, -22), 0.1)
	end
end

-- ---------- шлепок ----------
local function slap(n: number): (G) -> ()
	return function(g: G)
		local early = if n == 3 then 0 else math.max(0, 57 - 0.575 * g.pace)
		local at = Path.frame(g.spot.d + 4.5 + early, 0, 0.8)
		puff(g, if n % 2 == 1 then "slapA" else "slapB", at, 0.12)
		Fx.shake(if n == 3 then 3 else 1.6)
		Alive.push(g.spot.d + 4.5, -44, 70, 0.5)
		Alive.push(g.spot.d + 4.5, 44, 70, 0.5)
		Sound.play("crash", 1.05 + n * 0.12, if n == 3 then 1 else 0.7)
		Sound.play("jump", 0.42 + n * 0.08, 0.9) -- счёт: каждый шлепок выше тоном
	end
end

local p = one.poses
local JOY: Giants.Pose = { Mid = { 3 }, Top = { 3 }, Gaze = { 0.15 }, LidL = { 4 }, BrowL = { 0, 0, 5, 0, 0.42 }, Jaw = { -30, 0, 0, 0, -0.1 }, CheekL = { 0, 0, 0, -0.1, 0.28 } }
local look: Giants.Look = {
	id = "giant_octopus", height = 40, x = 76, d = 24, ahead = { 0.3, 18, 56 }, yaw = 32, reach = 0, turn = LET,
	poses = {
		sleep = p.sleep, stir = p.stir, coil = p.coil, pop = p.pop, land = p.land, stand = p.stand, smirk = p.smirk, sad = p.sad,
		joy = JOY,
		party = over(JOY, { LidL = { 12 }, Jaw = { -36, 0, 0, 0, -0.2 }, CheekL = { 0, 0, 0, -0.15, 0.4 } }),
		-- Раскатал и тянет: щёки надуты, откинулся.
		heave = over(p.inhale, { Body = { 6, 0, 0, 0, 0, 1.5 }, Gaze = { 0.6 } }),
		-- Верёвка сдавила: бока внутрь, щёки и глаза наружу.
		bound = { Mid = { -3, 0, 0, 0, 0.3 }, Top = { -3, 0, 0, 0, 0.5 }, FlankL = { 0, 0, 0, 0.7, 0.2 }, Gaze = { 0 }, LidL = { 14 }, BrowL = { 0, 0, -16, 0, 0.45 }, Jaw = { 3 }, CheekL = { 0, 0, 0, -0.6, 0.15, -0.1 } },
	},
	main = {
		{ at = -4.95, pose = "sleep" }, { at = -4.75, pose = "stir" }, { at = -4.42, pose = "stir" }, { at = -4.2, pose = "coil" }, { at = -3.96, pose = "pop", ease = "rise" }, { at = -3.8, pose = "pop" },
		{ at = -3.58, pose = "land", ease = "fall" }, { at = -3.3, pose = "stand", ease = "back" }, { at = -2.8, pose = "stand" }, { at = -2.45, pose = "smirk" }, { at = -2.25, pose = "smirk" },
		{ at = -2.05, pose = "heave", ease = "rise" }, { at = -1.6, pose = "joy", ease = "back" }, { at = 1, pose = "joy" },
	},
	hit = { { at = 0.25, pose = "party", ease = "back" }, { at = 3.1, pose = "party" }, { at = 3.4, pose = "stand" }, { at = 4.1, pose = "sleep" } },
	miss = { { at = 0.3, pose = "bound", ease = "back" }, { at = 2.3, pose = "bound" }, { at = 2.6, pose = "sad" }, { at = 3, pose = "sad" }, { at = 3.5, pose = "sleep" } },
	pass = one.pass,
	soft = one.soft, feet = {}, gaze = one.gaze,
	build = function(g: G)
		for _, name in { "slapA", "slapB" } do
			Giants.cloud(g, name, Vector3.new(54, 1, 8), { tex = "smoke", colors = { "FFFFFF", "FFE3F1" }, size = 6, rate = 150, life = 0.55, speed = 16, up = 10, spin = 60, alpha = 0.2, grow = 1.4 })
		end
		Giants.cloud(g, "sugar", Vector3.new(34, 26, 34), { tex = "sprinkle", colors = { "FFFFFF", "FFF3A8" }, size = 1.8, rate = 60, life = 1.2, speed = 30, up = -50, spin = 160 })
		Giants.cloud(g, "hit", Vector3.new(16, 3, 26), { tex = "smoke", colors = { "FFFFFF", "FFE3F1" }, size = 9, rate = 60, life = 0.8, speed = 14, up = -10, spin = 60, alpha = 0.15, grow = 1.5 })
		Giants.cloud(g, "snore", Vector3.new(2, 2, 2), { tex = "bubble", colors = { "FFFFFF" }, size = 5, rate = 6, life = 1.6, speed = 4, up = 9, alpha = 0.25, grow = 1.2 })
		local d = g.data
		d.arms, d.rope, d.next, d.links = {}, {}, {}, {}
		for n = 1, ARMS do
			d.arms[n] = { p = {}, from = nil, track = "main", flat = 1, was = 1 }
		end
		-- Полосатая: по чередованию видно, что она крутится.
		local tones = { Color3.fromHex("FFDF3D"), Color3.fromHex("D81F68") }
		local away = CFrame.new(0, -500, 0)
		for i = 1, LINKS do
			local tone = tones[i % 2 + 1]
			d.links[i] = { Make.part(Vector3.one, away, tone, g.folder, nil, Enum.PartType.Cylinder), Make.part(Vector3.one, away, tone, g.folder, nil, Enum.PartType.Ball) }
			d.links[i][2].CastShadow = false
		end
	end,
	frame = frame,
	cues = {
		one.cues[1], one.cues[2], one.cues[3], one.cues[4],
		{ at = -2.08, act = function(g: G)
			puff(g, "sugar", g.home * CFrame.new(0, 24, -30), 0.2)
			Sound.play("jump", 0.7, 1.4)
		end },
		{ at = -1.95, act = function()
			Sound.play("boost", 0.8, 0.8)
		end },
		{ at = -1.74, act = function(g: G) -- лапа встала на левой обочине
			Giants.crush(g, -47, 7, 14, g.spot.d - 4)
			Sound.play("land", 0.8, 1)
		end },
		{ at = FIRST, act = slap(1) },
		{ at = FIRST + TURN, act = slap(2) },
		{ at = 0, act = slap(3) },
		{ at = 0.3, act = function(g: G)
			Sound.play("whoosh", 1, 1)
			Sound.voice("giant_octopus", if g.hit then "win" else "pain", nil, 1)
		end },
	},
}
return look
