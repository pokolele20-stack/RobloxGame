--!strict
-- Звери разносят привезённые ящики к стройке: кто какой берёт, чем несёт, где идёт и когда ставит. Рисует Balloon, замысел в docs/trek.md.
-- Точки в осях уступа без зеркала: ноль у верха лестницы, -Z к дороге. Все идут одной дорожкой по очереди, поэтому друг в друга не входят.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Bluff"))
local Carry = require(script.Parent.Carry)

local Unload = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local max, min, clamp, pi, sin, exp = math.max, math.min, math.clamp, math.pi, math.sin, math.exp
local HALF, HIGH = 1.26, 2.45 -- половина ящика и его рост
Unload.HIGH = HIGH

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end

-- at: куда ставят, по очереди. way: дорожка туда справа, left: слева. go: куда мордой берут справа и слева. out: дорога к лестнице, side: переждать в стороне, пока не пройдут все.
type Site = { at: { { number } }, way: { { number } }, left: { { number } }, go: { { number } }, out: { { number } }, side: { { number } }?, late: boolean? }
local WEST = { { -8.3, 4.4 }, { -8.6, -1 }, { -4, -7 } }
local SITE: { [string]: Site } = {
	stove_1 = { at = { { -8, 11 }, { -5.2, 11 }, { -2.4, 11 }, { 0.4, 11 } }, way = { { 1, 6 } }, left = {}, go = { { -0.3, 0.95 }, { 0, 1 } }, out = WEST },
	stove = { at = { { -8.2, 8.4 }, { -5.4, 8.4 }, { -2.6, 8.4 }, { 0.2, 8.4 } }, way = { { 1.5, 5.4 } }, left = {}, go = { { -0.3, 0.95 }, { 0, 1 } }, out = WEST },
	home = { at = { { -30.9, 19 }, { -28.1, 18.8 }, { -25.3, 19 }, { -22.5, 19.5 } }, way = { { -2, 8 }, { -12, 11 } }, left = {}, go = { { -0.3, 0.95 }, { -0.5, 0.87 } }, out = { { -20, 8 }, { -9, -1 }, { -4, -7 } } },
	wheel = { at = { { -11.4, 1.3 }, { -10.6, 4.2 }, { -10.5, 7.1 }, { -11.2, 10 } }, way = { { -1.5, 6.4 } }, left = {}, go = { { -0.3, 0.95 }, { -1, -0.1 } }, out = { { -8.6, -0.5 }, { -4, -7 } } },
	wheel_3 = { at = { { -25.6, -10.4 }, { -22.8, -10.9 }, { -20, -10.9 }, { -17.2, -10.4 } }, way = { { -2, 6 }, { -7.5, 1 }, { -13.5, -4 } }, left = { { -13.5, -4 } }, go = { { -0.3, 0.95 }, { -0.6, -0.8 } }, out = { { -13.5, -4 }, { -8, -2.5 }, { -4, -7 } }, late = true },
	kettle = { at = { { -13.6, -5 }, { -10.8, -4 }, { -8, -4.2 }, { -5.4, -5.2 } }, way = { { -2, 6 }, { -7.6, 1.6 } }, left = {}, go = { { -0.3, 0.95 }, { -0.2, -0.98 } }, out = { { -5.4, -2 }, { -3, -7.5 } } },
	horn = { at = { { -16.5, 20.3 }, { -13.7, 20.6 }, { -11, 21.6 }, { -8.9, 23.6 } }, way = { { -2, 7.5 }, { -8, 12 } }, left = {}, go = { { -0.3, 0.95 }, { -0.5, 0.87 } }, out = { { -11.4, 11.5 }, { -8.6, 0 }, { -4, -7 } } },
	scope = { at = { { -27, -7 }, { -26.8, -9.8 }, { -24.1, -7.4 }, { -24, -10.4 } }, way = { { -2, 6 }, { -7.5, 1 }, { -13.5, -4 } }, left = { { -13.5, -4 } }, go = { { -0.3, 0.95 }, { -0.6, -0.8 } }, out = { { -13.5, -4 }, { -8, -2.5 }, { -4, -7 } }, late = true },
	stand = { at = { { 24.6, -1.4 }, { 22.8, -4 }, { 22, -6.8 }, { 19.6, -4.8 } }, way = { { 11.5, -4.8 } }, left = { { -4.5, -5 }, { 11.5, -4.8 } }, go = { { 0.3, -0.95 }, { 0.1, -1 } }, out = { { 15, -10 }, { 9.4, -7.4 }, { 4, -9 } } },
}
-- Где лежит ящик каждого после раскрытия мешка, от самого тяжёлого. Третий слева, остальные справа. first: когда лишних нет.
local LIE = { { { 3.9, 1.8 }, { 7.6, 1.6 }, { -7.2, 4.6 }, { 10.4, 5 } }, { { 1.6, 1.5 }, { 5.4, 1.2 }, { -4, 3 }, { 9, 4.4 } } }
local TURN = { { 1 }, { 2, 1 }, { 3, 2, 1 }, { 3, 2, 1, 4 } } -- чья очередь: сперва те, кто стоит ближе к камере
local TURN_STAND = { { 1 }, { 2, 1 }, { 2, 1, 3 }, { 4, 2, 1, 3 } }
-- Лишние ящики: столбик два на два посреди двора.
local HEAP = { { -1.35, 0, -1.3, 0.06 }, { 1.35, 0, -1.25, -0.1 }, { -1.3, 0, 1.4, -0.08 }, { 1.4, 0, 1.4, 0.1 }, { -1.25, HIGH, -1.2, 0.14 }, { 1.3, HIGH, -1.3, -0.05 }, { 1.3, HIGH, 1.35, 0.12 }, { -1.35, HIGH, 1.3, 0.02 }, { 0.1, 2 * HIGH, -0.6, 0.35 } }
local MID = V3(-1.5, 0, 0.2)
local GAP = 1 -- между двумя ящиками

export type Who = { id: string, scale: number, fly: boolean, land: number }
export type Job = { way: string, from: Vector3, yaw: number, to: Vector3, turn: number, grab: number, go: number, set: number, home: number, reach: number, side: Vector3, stand: Vector3, stops: { any } }
export type Plan = { jobs: { [number]: Job }, heap: { CFrame }, first: number, last: number, tail: number, order: { Job } }

function Unload.key(id: string, stage: number): string
	local own = `{id}_{stage}`
	return if SITE[own] then own else id
end
function Unload.middle(id: string, stage: number): Vector3 -- середина места, куда ставят
	local at = SITE[Unload.key(id, stage)].at
	return V3((at[2][1] + at[3][1]) / 2, 0, (at[2][2] + at[3][2]) / 2)
end
local function spec(who: Who): any
	return Carry[who.id] or { head = "Head", face = { 0, -2 }, bite = { -0.5, -2 }, front = { 3, 4 } }
end
local function flat(p: { number }): Vector3
	return V3(p[1], 0, p[2])
end
local function face(v: Vector3): number
	return math.atan2(-v.X, -v.Z)
end

-- Кто как берёт. rank 1 самый тяжёлый.
local function manner(who: Who, rank: number): string
	if who.fly then
		return "claw"
	end
	local s = spec(who)
	local low = (s.front[1] * who.scale) < 4.2 -- мордой достаёт до ящика
	if rank == 2 and s.back or rank == 1 and not low and s.back then
		return "back"
	end
	return if low and rank ~= 3 then "push" else "bite"
end

-- riders: от самого лёгкого, как в корзине. n: сколько ящиков привезли.
function Unload.plan(id: string, stage: number, n: number, riders: { Who }): Plan
	local site = SITE[Unload.key(id, stage)]
	local c = min(n, #riders, 4)
	local out: Plan = { jobs = {}, heap = {}, first = 1e9, last = 0, tail = 0, order = {} }
	for i = 1, min(n - c, #HEAP) do
		local q = HEAP[i]
		out.heap[i] = CF(MID + V3(q[1], q[2], q[3])) * A(0, q[4], 0)
	end
	if c == 0 then
		return out
	end
	local lie = LIE[if n > c then 1 else 2]
	local ready = 0
	for turn, rank in (if id == "stand" then TURN_STAND else TURN)[c] do
		local i = #riders + 1 - rank
		local who = riders[i]
		local s = spec(who)
		local way = manner(who, rank)
		local left = rank == 3
		local reach = if way == "claw" then 0 else s.front[2] * who.scale + HALF
		local from, to = flat(lie[rank]), flat(site.at[if c == 1 then 2 else turn])
		local u = flat(site.go[if left then 2 else 1]).Unit
		-- Дорога: от ящика по дорожке к месту. На спине ящик едет над зверем, поэтому на месте он встаёт боком.
		local line = { from - u * reach }
		for _, w in if left then site.left else site.way do
			table.insert(line, flat(w))
		end
		local was = if #line > 1 then line[#line] else from
		local into = ((to - was) * V3(1, 0, 1)).Unit
		local side = V3()
		local stop = to - into * reach
		if way == "back" then
			side = V3(-into.Z, 0, into.X)
			if (was - to):Dot(side) > 0 or id ~= "stand" and side.Z < 0 then
				side = -side
			end
			stop = to - side * (1.6 + 0.32 * who.scale * s.front[1]) - into * 0.6
		end
		if #line > 1 and ((stop - line[#line]).Magnitude < 2.6 or (stop - line[#line]):Dot(into) < 0) then
			table.remove(line)
		end
		table.insert(line, stop)
		local far = 0
		for k = 2, #line do
			far += (line[k] - line[k - 1]).Magnitude
		end
		local pace = if way == "claw" then 21 elseif way == "push" then 13 else 17
		local travel = max(0.7, far / pace + 0.25)
		local take = if way == "back" then 0.75 elseif way == "bite" then 0.42 else 0.3
		local lay = if way == "back" then 0.45 elseif way == "bite" then 0.2 else 0
		local start = max(who.land + 0.18, ready - travel - take - lay)
		local go = start + take
		local set = go + travel + lay
		ready = set + GAP
		out.first, out.last = min(out.first, set), max(out.last, set)
		-- Ход.
		local yaw0, yaw1 = face(u), face(into)
		local high = if way == "claw" then HIGH else 0
		local stops: { any } = { { start, line[1].X, line[1].Z, y = high, yaw = yaw0 }, { go, line[1].X, line[1].Z, y = high, yaw = yaw0 } }
		local t = go
		for k = 2, #line do
			t += travel * (line[k] - line[k - 1]).Magnitude / max(far, 0.01)
			local last = k == #line
			local y = if way ~= "claw" then 0 elseif last then HIGH else HIGH + 3.2
			if way == "claw" and last then
				local mid = line[k]:Lerp(line[k - 1], 0.3)
				table.insert(stops, { t - 0.3 * (t - stops[#stops][1]), mid.X, mid.Z, "fly", y = HIGH + 2.8, yaw = yaw1 })
			end
			table.insert(stops, { t, line[k].X, line[k].Z, if way == "claw" then "fly" else "run", y = y, yaw = if last then yaw1 else nil })
		end
		local job: Job = { way = way, from = from, yaw = yaw0, to = to, turn = yaw1, grab = start, go = go, set = set, home = 0, reach = reach, side = side, stand = line[1], stops = stops }
		out.jobs[i] = job
		table.insert(out.order, job)
	end
	-- Домой: поставил, посмотрел на стройку и ушёл к лестнице, пока дорожка свободна.
	for _, job in out.order do
		local stops = job.stops
		local now = stops[#stops]
		local t = job.set + 0.35
		local at = V3(now[2], now.y, now[3])
		table.insert(stops, { t, at.X, at.Z, y = at.Y, yaw = now.yaw })
		if site.late and job.set < out.last then
			t = out.last + 0.5 + 0.5 * (out.last - job.set)
			table.insert(stops, { t, at.X, at.Z, y = at.Y, yaw = now.yaw })
		end
		if job.way == "claw" then -- слез с ящика
			local p = flat(site.out[1])
			local way = p - at * V3(1, 0, 1)
			at = at * V3(1, 0, 1) + way.Unit * min(4.5, way.Magnitude * 0.7)
			t += 0.5
			table.insert(stops, { t, at.X, at.Z, "leap", high = 1.8, y = 0, yaw = face(way), sink = 0.12, set = 0.12 })
		end
		for _, w in site.out do
			local p = flat(w)
			t += max(0.12, (p - at).Magnitude / 20)
			table.insert(stops, { t, p.X, p.Z, "run", y = 0 })
			at = p
		end
		local x = clamp(at.X * 0.5, -3, 3)
		t += (V3(x, 0, -8.2) - at).Magnitude / 20 + 0.1
		table.insert(stops, { t, x, -8.2, "run", y = 0, yaw = 0 })
		table.insert(stops, { t + 0.75, x, -21.6, "run", y = -9, yaw = 0 })
		table.insert(stops, { t + 1.2, x, -31, "run", y = -9, yaw = 0 })
		job.home = min(t + 1.2, 14.8)
		out.tail = max(out.tail, job.home)
	end
	return out
end
-- Место зверя, когда он прыгает из корзины: перед своим ящиком, летучему на ящик.
function Unload.perch(job: Job): Vector3
	return job.stand + V3(0, if job.way == "claw" then HIGH else 0, 0)
end

-- Поза носильщика по секундам.
function Unload.pose(job: Job, m: number): { any }
	local a, b, c = job.grab, job.go, job.set
	if job.way == "push" then
		local lean = { neck = -0.42, head = 0.12, pitch = -0.07, lift = -0.05, ears = -0.5, tail = 0.35 }
		return { { a - 0.25, {} }, { a, { neck = 0.12, slide = 0.05, lift = -0.03 } }, { b - 0.08, lean }, { c - 0.05, lean }, { c + 0.12, { neck = -0.5, head = 0.1, pitch = -0.1, ears = -0.6 } }, { c + 0.4, { neck = 0.25, head = 0.1, ears = 0.4, tail = 0.4 } }, { c + 0.8, {} } }
	elseif job.way == "bite" then
		local hold = { neck = 0.16, head = 0.1, jaw = -0.35, ears = -0.2, tail = 0.25 }
		return { { a - 0.1, {} }, { a + 0.2, { neck = -0.6, head = -0.05, pitch = -0.14, jaw = -0.7, lift = -0.05 } }, { b, hold }, { c - 0.25, hold }, { c - 0.02, { neck = -0.6, head = -0.05, pitch = -0.14, jaw = -0.35, lift = -0.05 } }, { c + 0.1, { neck = -0.5, jaw = -0.7, pitch = -0.1 } }, { c + 0.4, { neck = 0.25, head = 0.1, ears = 0.4 } }, { c + 0.8, {} } }
	elseif job.way == "back" then
		return {
			{ a - 0.1, {} }, { a + 0.24, { neck = -0.62, head = -0.1, pitch = -0.16, lift = -0.06, tail = 0.3 } }, { a + 0.42, { neck = 0.55, head = 0.35, pitch = 0.1, lift = 0.02 } }, { a + 0.62, { neck = 0.2, lift = -0.11, tail = -0.2 } }, { b, { neck = 0.1, lift = -0.03 } },
			{ c - 0.5, { neck = 0.08, lift = -0.03 } }, { c - 0.28, { roll = 0.34 * m * Unload.sign(job), lift = -0.1, neck = 0.1 } }, { c, { roll = 0.2 * m * Unload.sign(job), lift = -0.06 } }, { c + 0.3, { neck = 0.25, ears = 0.4, tail = 0.3 } }, { c + 0.8, {} },
		}
	end
	return { { a, {} }, { a + 0.15, { lift = -0.08, beat = 0.8 } }, { b, { lift = 0.02 } }, { c - 0.1, {} }, { c + 0.06, { lift = -0.1, beat = 0.5 } }, { c + 0.35, { neck = 0.2, beat = 0.4 } }, { c + 0.8, {} } }
end
-- С какой стороны от зверя встаёт ящик со спины: 1 справа.
function Unload.sign(job: Job): number
	local right = V3(math.cos(job.turn), 0, -sin(job.turn))
	return if job.side:Dot(right) > 0 then 1 else -1
end

-- Где ящик сейчас. base: уступ в мире (без зеркала x уже умножен на m), at: место зверя в мире.
function Unload.crate(job: Job, who: Who, rig: any, base: CFrame, m: number, at: CFrame, t: number): CFrame
	local function world(p: Vector3, yaw: number): CFrame
		return base * CF(p.X * m, p.Y, p.Z) * A(0, yaw * m, 0)
	end
	local start, stop = world(job.from, job.yaw), world(job.to, job.turn)
	if t <= job.grab then
		return start
	elseif t >= job.set then
		return stop
	end
	local s = spec(who)
	local ahead = at * CF(0, 0, -job.reach)
	if job.way == "push" then
		-- Ящик едет по снегу перед мордой: морда его и двигает.
		local u = clamp((t - job.go) / max(0.1, job.set - job.go), 0, 1)
		local to = CF(ahead.X, start.Y, ahead.Z) * at.Rotation * A(0.02 * sin(t * 31) * sin(pi * u), 0, 0)
		return to:Lerp(stop, ease((t - job.set + 0.12) / 0.12))
	elseif job.way == "claw" then
		local v = hill(t, job.go, job.go + 0.3, job.set - 0.3, job.set)
		local held = at * CF(0, -HIGH - 0.02, 0) * A(-0.16 * v + 0.05 * v * sin(t * 9), 0, 0.06 * v * sin(t * 7))
		if held.Y < start.Y then
			held += V3(0, start.Y - held.Y, 0)
		end
		return held:Lerp(stop, ease((t - job.set + 0.1) / 0.1))
	end
	local head = rig:node(s.head) * V3(0, s.bite[1] * rig.scale, s.bite[2] * rig.scale)
	-- В пасти: держит за верхний край, низ не уходит в снег.
	local swing = 0.1 * sin(t * 8.5)
	local held = CF(head) * at.Rotation * A(-0.22 + swing, 0, 0.06 * sin(t * 6)) * CF(0, -HIGH + 0.25, -HALF + 0.3)
	if held.Y < start.Y then
		held += V3(0, start.Y - held.Y, 0)
	end
	if job.way == "bite" then
		local up, down = ease((t - job.grab - 0.2) / 0.22), ease((t - job.set + 0.2) / 0.2)
		return start:Lerp(held, up):Lerp(stop, down)
	end
	-- Поддел, закинул мордой на спину; на месте накренился, ящик съехал по боку на снег.
	local body = rig:node("Body") * CF(0, (s.back or { 1, 0 })[1] * rig.scale - 0.12, (s.back or { 1, 0 })[2] * rig.scale)
	local ride = CF(body.Position) * (body.Rotation * A(0, 0.12, 0))
	local up, over = ease((t - job.grab - 0.2) / 0.12), clamp((t - job.grab - 0.34) / 0.28, 0, 1)
	local put = start:Lerp(held, up):Lerp(ride, over) * CF(0, 4 * over * (1 - over) * 1.3, 0)
	local off = clamp((t - job.set + 0.3) / 0.3, 0, 1)
	if off <= 0 then
		return put
	end
	local fall = put:Lerp(stop, ease(off))
	return fall.Rotation + V3(fall.X, put.Y + (stop.Y - put.Y) * off ^ 2.2, fall.Z)
end
return Unload
