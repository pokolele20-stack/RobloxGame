--!nonstrict
-- Дотянется ли. Одной шеей высокий зверь до низкой вещи не достаёт: к вещи наклоняется весь корпус, приседает и подаётся вперёд.
-- fit(k) в конце сцены смотрит каждое касание и добавляет этот наклон сам. stand(k, ...) говорит, где встать, чтобы точка правда достала.
local Reach = require(script.Parent.Parent.Reach)
local Acting = require(script.Parent.Parent.Acting)
local Kit = require(script.Parent.Kit)
local Touch = require(script.Parent.Touch)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local min, max, clamp, abs, sqrt, sin, pi = math.min, math.max, math.clamp, math.abs, math.sqrt, math.sin, math.pi

local Bow = {}
local LOG = false

export type Lean = { lift: number, slide: number, pitch: number, hinge: number? } -- hinge: сцена сама наклоняет вокруг таза (-1) или плеч (1), как в Acting; nil: вокруг середины
-- Вокруг чего Acting наклоняет тело: hinge -1 таз, 0 середина между лапами, 1 плечи. У безногого парящего точка на снегу под ним.
function Bow.axis(k: any, hinge: number): Vector3
	local front, back, n, m = 0, 0, 0, 0
	for _, l in k.legs do
		if l.front then
			front, n = front + l.h.Z, n + 1
		else
			back, m = back + l.h.Z, m + 1
		end
	end
	if m == 0 then
		return Vector3.zero
	end
	back /= m
	front = if n > 0 then front / n else back
	return V3(0, k.legs[1].h.Y * 0.9, (front + back) / 2 + (front - back) / 2 * clamp(hinge, -1, 1))
end
-- Насколько промахнулась точка, если стоять в place с наклоном lean: вектор от точки до цели в осях зверя.
local function miss(k: any, bone: string, tip: Vector3, chain: { string }, most: number, off: Vector3, place: CFrame, lean: Lean, goal: Vector3): Vector3
	local rig, pose = k.rig, {}
	local h = rig.height
	local hinge = Bow.axis(k, lean.hinge or 0)
	local turn = A(lean.pitch, 0, 0)
	local shift = turn + V3(0, lean.lift * h, lean.slide * h) + hinge - turn * hinge
	local root = place * CF(off) * shift
	local memo: { [number]: CFrame } = {}
	local function world(i: number?): CFrame
		if not i then
			return CFrame.identity
		end
		local own = memo[i]
		if not own then
			local node = rig.nodes[i]
			local r = pose[node.name]
			own = world(node.parent) * node.offset * (if r then CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z) else CFrame.identity)
			memo[i] = own
		end
		return own
	end
	Reach.solve({ { bone = bone, tip = tip, chain = chain, most = most, at = goal, k = 1 } }, rig, pose, root, world :: any, function()
		table.clear(memo)
	end)
	return place:VectorToObjectSpace(goal - root * (world(rig.index[bone]) * tip))
end
-- Подбирает наклон под цель. Возвращает его и что осталось.
local function solve(k: any, bone: string, tip: Vector3, chain: { string }, most: number, off: Vector3, place: CFrame, goal: Vector3, old: Lean): (Lean, Vector3)
	local h = k.rig.height
	local leg = if #k.legs > 0 then k.len / h else 0.3
	local low = if k.air then -min(0.3, k:room() / h) else -0.42 * leg
	local lean = { lift = 0, slide = 0, pitch = 0 }
	local function sum(): Lean
		return { lift = old.lift + lean.lift, slide = old.slide + lean.slide, pitch = old.pitch + lean.pitch, hinge = old.hinge }
	end
	Kit.breathe()
	local rest = miss(k, bone, tip, chain, most, off, place, sum(), goal)
	for _ = 1, 4 do
		if rest.Magnitude < 0.12 + 0.004 * h then
			break
		end
		local ahead = max(0.25 * h, -tip.Z - (k.rig.nodes[k.rig.index[bone]] :: any).home.Z)
		lean.pitch = clamp(lean.pitch + 0.55 * rest.Y / ahead, -0.34, 0.16)
		lean.lift = clamp(lean.lift + 0.6 * rest.Y / h, min(0.03, low - old.lift), 0.03)
		lean.slide = clamp(lean.slide + 0.8 * rest.Z / h, -(if k.air then 0.12 else 0.3 * leg), 0.1)
		rest = miss(k, bone, tip, chain, most, off, place, sum(), goal)
	end
	return lean, rest
end
local function float(k: any, point: string): Vector3
	return if k.air then k:now(point) - k:tip(point) else Vector3.zero
end
-- Что уже делает корпус в этот миг.
local function busy(k: any, t: number): Lean
	local o: any = { lift = 0, slide = 0, pitch = 0, hinge = 0 }
	for _, q in k.hills do
		local w = Kit.hill(t, q[1], q[2], q[3], q[4])
		if w > 0 then
			for name in o do
				o[name] += w * (q[5][name] or 0)
			end
		end
	end
	return o
end

-- Сколько не хватает точке до goal, если тело стоит в place: в осях зверя. Для хвоста, бока, руки, где k:stand не помощник.
function Bow.miss(k: any, point: string, place: CFrame, goal: Vector3, most: number?): Vector3
	local p = (require(script.Parent.Points) :: any)[k.s][point]
	return miss(k, p[1], V3(p[2], p[3], p[4]) * k.rig.scale, k:chain(point), (most or 0.75) * 0.92, float(k, point), place, { lift = 0, slide = 0, pitch = 0 }, goal)
end
local places: { [string]: { number } } = {}
-- Где встать лицом yaw, чтобы точка point легла на goal (most: предел сгиба того же касания). Возвращает x, z.
function Bow.stand(k: any, point: string, goal: Vector3, yaw: number, slack: number?, most: number?): (number, number)
	local x, z = k:stand(point, goal, yaw, slack)
	local look = A(0, yaw, 0)
	local p = (require(script.Parent.Points) :: any)[k.s]
	p = p and p[point]
	if not p then
		return x, z
	end
	local flat = V3(goal.X, 0, goal.Z)
	local back = (look:Inverse() * (V3(x, 0, z) - flat)).Z
	local key = string.format("%s %.1f %s %.1f %.1f %.2f", k.s, k.h, point, goal.Y, back, most or 0.75)
	local own = places[key]
	if not own then
		local tip, d = V3(p[2], p[3], p[4]) * k.rig.scale, back
		for _ = 1, 5 do
			local _, rest = solve(k, p[1], tip, k:chain(point), (most or 0.75) * 0.92, float(k, point), CF(0, 0, d), V3(0, goal.Y, 0), { lift = 0, slide = 0, pitch = 0 })
			if abs(rest.Z) < 0.15 or rest.Magnitude < 0.3 then
				break
			end
			d += rest.Z * 0.9 -- не достал: ближе, перелетел: дальше
		end
		own = { d }
		places[key] = own
	end
	local at = flat + look * V3(0, 0, own[1])
	return at.X, at.Z
end

-- Все касания сцены: где шеи не хватает, наклоняется корпус. Звать перед k:done().
function Bow.fit(k: any)
	local path = Acting.path(k.stops)
	local list = table.clone(k.touches)
	table.sort(list, function(a: any, b: any): boolean
		return a.b < b.b
	end)
	for _, q in list do
		local where = q.where
		local ok, goal = true, where
		if type(where) == "function" then
			ok, goal = pcall(where, q.b)
		end
		if q.own then -- сцена уже сама нагнулась под это касание или тянется вверх на показ
			continue
		end
		if string.sub(q.bone, 1, 4) == "Tent" then -- щупальце длинное само, а их сразу шесть
			continue
		end
		if not ok or typeof(goal) ~= "Vector3" or q.d - q.a < 0.05 then
			continue
		end
		local point = q.point
		local lean, rest = solve(k, q.bone, q.tip, q.chain, q.most, if point then float(k, point) else Vector3.zero, path(q.b).at, goal, busy(k, q.b))
		if false then print(k.s, q.point, string.format('hit %.2f lean %.3f %.3f %.3f rest %.2f %.2f %.2f', q.b, lean.lift, lean.slide, lean.pitch, rest.X, rest.Y, rest.Z)) end
		if abs(lean.lift) + abs(lean.slide) + abs(lean.pitch) > 0.012 then
			-- Корпус тяжелее шеи: наклоняется чуть раньше и дольше, но не держится дольше касания.
			local early = min(0.12, 0.3 * (q.b - q.a))
			k:pose(q.a - early, q.b, q.c, q.d + 0.1, lean)
		end
	end
end

-- Сцена длиннее дела игралась бы рывком: Kit ускоряет всё подряд, и прыжок, и падение, лапы едут. Вместо этого зверь торопится там, где это можно: короче присматривается, быстрее идёт и разворачивается. Полёты и удары прежние.
-- Bow.hurry(сборщик) возвращает сборщик; k.hurry 0..1 сцене виден: по нему сокращать повторы.
local function speed(k: any, h: number)
	k.hurry = h
	local own = Kit.K
	k.notice = function(self: any, short: boolean?): number
		local n, m = #self.hills, #self.looks
		local t = own.notice(self, true)
		local f = 1 - h * max(0, 1 - 0.4 / max(0.4, t))
		for i = n + 1, #self.hills do
			for j = 1, 4 do
				self.hills[i][j] *= f
			end
		end
		for i = m + 1, #self.looks do
			self.looks[i][1] *= f
		end
		return t * f
	end
	k.go = function(self: any, t: number, x: number, z: number, yaw: number?, rate: number?, y: number?): number
		return own.go(self, t, x, z, yaw, max(rate or 1, min(2.4, (rate or 1) * (1 + 0.8 * h))), y)
	end
	k.spin = function(self: any, t: number, x: number, z: number, yaw: number): number
		self:wait(t)
		local from = self:last()[1]
		local to = own.spin(self, t, x, z, yaw)
		local s = self:last()
		s[1] = from + (to - from) * (1 - 0.3 * h)
		return s[1]
	end
	k.finish = function(self: any, from: number, by: number?): number
		local n = #self.stops
		local calm = own.finish(self, from, by)
		local f, last = 1 - 0.42 * h, from
		for i = n + 1, #self.stops do
			local s = self.stops[i]
			if s[1] > from and (s[2] ~= self.stops[i - 1][2] or s[3] ~= self.stops[i - 1][3] or s.yaw ~= self.stops[i - 1].yaw) then
				s[1] = from + (s[1] - from) * f
				last = s[1]
			end
		end
		self.ended = max(from + 0.8 - 0.15 * h, last)
		return min(calm, self.ended)
	end
end
function Bow.hurry(build: (any) -> any): (any) -> any
	return function(k: any): any
		local scene = build(k)
		local again, own = false, k
		local function late(q: any): boolean -- дело кончится, а он ещё далеко от своего места или вещь в воздухе (k.must)
			local at = if q.path then q.path(q.full).at.Position else Vector3.zero
			return abs(at.X) + abs(at.Z) > 1.5 or (q.must or 0) > q.full
		end
		for i, h in { 0.5, 1, 1, 1 } do -- третий раз (q.tight) только если сцена просит (k.again): вместо длинной шутки короткая
			if not scene or (k.ended or 0) <= k.full + 0.05 then
				break
			elseif i == 3 and not again then
				continue
			elseif i == 4 and not (k.fan and late(own)) then -- любимец в гостях: на свою сцену времени нет, играет, как все
				break
			end
			local q = Kit.new(k.info, k.lead)
			q.tight = i > 2
			if i == 4 then
				q.fan = false
			end
			speed(q, h)
			local other = build(q)
			if i == 4 and (not other or q.ended > k.ended) then
				break
			end
			scene, own = other, q
			k.ended, again = q.ended, q.again
		end
		if LOG and k.ended and k.ended > k.full + 0.05 then
			print("OVER", k.s, k.big, string.format("full %.1f ended %.2f", k.full, k.ended))
		end
		return scene
	end
end
-- Широкие (йети, тараска) спиной к камере закрывают собой и лапу, и вещь. Стоят к ней вполоборота: весь путь повёрнут вокруг места касания, так что лапа и нос ложатся туда же.
local WIDE = { yeti_king = 0.52, void_tarasque = 0.52 }
-- Выросший спиной к калитке закрывает собой мелкую вещь: встаёт к ней вполоборота. Какой поворот взять (0: и так видно или тесно); spot(yaw): где он тогда встанет.
-- Бьёт той лапой, что с этой стороны видна (k.dir). Звать до сборки сцены.
function Bow.aside(k: any, angle: number, spot: (number) -> (number, number), long: number?): number
	if k.info.spot.LookVector.Z > -0.3 then
		return 0
	end
	local right = k.info.spot.RightVector.Z
	local own = if abs(right) < 0.2 then k.dir elseif right > 0 then -1 else 1
	local b = k.body
	local function cost(a: number): (number, number, number) -- за сколько дойдёт (Acts.walk)
		local x, z = spot(a)
		local far, rate = V3(x, 0, z).Magnitude, if abs(a) > 0.6 then 1.15 else 1.9
		local side = if far > 0.1 then abs((A(0, a / 2, 0):VectorToObjectSpace(V3(x, 0, z) / far)).X) else 0
		return 1.25 * max(far * (1 + 0.9 * side) / (0.62 * rate * b.speed), abs(a) / (rate * b.whirl)), x, z
	end
	local most = max(1.4, min(cost(0) + (if long then 1 else 0.5), long or if (k.hurry or 0) >= 1 then 1.4 else 2.2)) -- дольше обходить некогда
	for _, a in { angle * own, -angle * own, 0.9 * own, -0.9 * own, 0.6 * own, -0.6 * own, 0.47 * own, -0.47 * own, 0.35 * own, -0.35 * own } do
		local time, x, z = cost(a)
		if time < most and Kit.free(k.info, x, z, a) then
			k.straight, k.dir = true, if a > 0 then -1 else 1
			return a
		end
	end
	return 0
end
local function slant(k: any)
	local a = WIDE[k.s]
	if not a or k.straight or #k.touches == 0 and next(k.paws) == nil and not k.aslant then -- aslant: касаний нет, а повернуться просит (рык на миску)
		return
	end
	local function away(s: any): boolean
		return abs(s[2]) + abs(s[3]) > 0.05 or abs(s.yaw or 0) > 0.05
	end
	local first, last = nil :: number?, 0
	for i, s in k.stops do
		if away(s) then
			first, last = first or i, i
		end
	end
	if not first then
		return
	end
	while last > first and last < #k.stops do -- последний шаг почти дома: он уже дом, иначе разворот уносит его вбок и домой скачком
		local s = k.stops[last]
		if abs(s[2]) + abs(s[3]) > 1.2 or abs(s.yaw or 0) > 0.05 then
			break
		end
		table.remove(k.stops, last)
		last -= 1
	end
	local c = k:at(0, 0, 0)
	local pivot, near = V3(c.X, 0, c.Z), nil :: any
	for i = first, last do
		local s = k.stops[i]
		if not near or s[3] < near[3] then
			near = s
		end
	end
	pivot = V3(near[2], 0, near[3]) + (pivot - V3(near[2], 0, near[3])) * 0.75
	-- Хозяин смотрит от калитки (ось двора +z): мордой повернулся к нему.
	local side = k.info.spot.RightVector.Z
	local own = if abs(side) < 0.2 then k.dir elseif side > 0 then -1 else 1
	-- Разворот сдвигает и место, а срок удара прежний: выходит раньше, а если всё равно не успевает дойти шагом, поворачивается меньше.
	local from, to = k.stops[first - 1], k.stops[first]
	if from and not k.air then
		local pace = k.body.speed * 0.62 * 1.9 / 1.25
		local function takes(b: number): number
			local q = pivot + A(0, b, 0) * (V3(to[2], 0, to[3]) - pivot) - V3(from[2], 0, from[3])
			local far = q.Magnitude
			return if far < 0.05 then 0 else far * (1 + 0.9 * abs((A(0, -b / 2, 0) * (q / far)).X)) / pace
		end
		local prior = k.stops[first - 2]
		local soon = if first == 2 then to[1] - from[1] else to[1] - max(0.3, if prior then prior[1] + 0.05 else 0)
		if takes(a * own) > max(soon, 0.3) then -- самый большой разворот, до которого дойдёт, а нет такого, то самый близкий
			local best = a
			for b = a, 0.12, -0.04 do
				if takes(b * own) < takes(best * own) then
					best = b
				end
				if takes(b * own) <= soon then
					break
				end
			end
			a = best
		end
		if first > 2 then
			from[1] = min(from[1], max(to[1] - soon, to[1] - takes(a * own)))
		end
	end
	for _, d in { own, -own } do
		local turn = A(0, a * d, 0)
		local p = pivot + turn * (V3(near[2], 0, near[3]) - pivot)
		if Kit.free(k.info, p.X, p.Z, near.yaw + a * d) then
			for i = first, last do
				local s = k.stops[i]
				local q = pivot + turn * (V3(s[2], 0, s[3]) - pivot)
				s[2], s[3], s.yaw = q.X, q.Z, (s.yaw or 0) + a * d
			end
			-- Домой от повёрнутого места дальше: времени на дорогу столько же, сколько нужно ногам, иначе проскальзывает.
			local out, home = k.stops[last], k.stops[last + 1]
			if home and not k.air then
				local far = V3(home[2] - out[2], 0, home[3] - out[3]).Magnitude
				local late = out[1] + far * 1.25 / (k.body.speed * 0.62 * 1.9 / 1.25) + 0.1 - home[1]
				if late > 0.02 then
					for i = last + 1, #k.stops do
						k.stops[i][1] += late
					end
					k.ended = (k.ended or 0) + late
				end
			end
			return
		end
	end
end
-- Последняя точка: сцена кончилась раньше дела, и зверь не стоит столбом, а оглядывается на вещь по-своему.
local LAST: { [string]: any } = {
	brave = { chest = 0.16, neck = 0.14, ears = 0.3, tail = 0.4, beat = 0.25 },
	naughty = { lift = -0.05, neck = -0.12, tilt = 0.3, ears = 0.45, tail = 0.8, whip = 0.3 },
	shy = { slide = 0.05, lift = -0.03, neck = 0.1, ears = -0.5, tail = -0.35 },
	sleepy = { neck = -0.14, head = 0.2, jaw = -0.5, ears = -0.3, lift = -0.025 },
	proud = { neck = 0.24, head = -0.1, tilt = -0.12, tail = 0.45, ears = 0.2 },
	kind = { tilt = 0.32, neck = 0.05, ears = 0.35, tail = 0.5 },
	stern = { neck = -0.12, head = -0.14, ears = 0.25, chest = 0.05 },
}
-- Дома, а дело ещё идёт: не стоит столбом, а выходит на бис, каждое тело своим движением. Меньше 0,9 с в запасе: хватит коды.
local function encore(k: any)
	local s = k:last()
	local e = (k.ended or 0) + 0.05
	local room = max(k.long, k.full) - e
	if not k.ended or room < 0.85 or (s.y or 0) > 0.3 then
		return
	end
	local len, h = clamp(room - 0.2, 0.7, 3), k.h
	local times = max(1, math.round(len / 1.3))
	k:look(e, "owner", 0.95)
	if k.more then -- сцена сама знает, чем занять остаток: движение от того же дела
		k.more(e, e + len)
		k.ended = e + len
		k:wait(max(k.ended, k.long))
		return
	end
	if k.air or #k.legs == 0 then -- парящий: вздымается и ныряет обратно, заложив бок
		s[1] = min(s[1], e)
		for i = 1, times do
			k:glide(e + (i - 0.5) * len / times, s[2], 0.1 * h, s[3], s.yaw)
			k:glide(e + i * len / times, s[2], s.y or 0, s[3], s.yaw)
		end
		k:curve(e, e + len, "roll", function(now: number): number
			return 0.16 * sin(2 * pi * times * (now - e) / len) * k.dir
		end)
		k:pose(e, e + 0.3 * len, e + 0.6 * len, e + len, { tail = 0.5, spread = 0.6, beat = 0.5, ears = 0.4 })
	elseif not k.big and (k.kind == "hop" or k.kind == "paw" or k.kind == "bird") then -- мелкий подскочил на месте от радости
		s[1] = min(s[1], e)
		local on = e
		for i = 1, times do
			local from = e + (i - 1) * len / times
			on = k:leap(from, s[2], s[3], 0, (0.3 + 0.06 * h) * (1 + 0.25 * (i - 1)), s.yaw)
			k:cue(on, "tok", 0.5)
			k:pose(from, on - 0.1, on, on + 0.3, { tail = 0.8, ears = 0.6, neck = 0.12, jaw = -0.3 })
		end
	else -- тяжёлый раскачивается с боку на бок и кивает
		k:curve(e, e + len, "roll", function(now: number): number
			local u = (now - e) / len
			return 0.055 * sin(4 * pi * times * u) * min(1, 5 * u, 5 - 5 * u) * k.dir
		end)
		k:curve(e, e + len, "neck", function(now: number): number
			local u = (now - e) / len
			return 0.2 * sin(4 * pi * times * u + 0.8) * min(1, 5 * u, 5 - 5 * u)
		end)
		k:pose(e, e + 0.2, e + len - 0.3, e + len, { tail = 0.6, ears = 0.6, jaw = -0.3 })
	end
	k.ended = e + len
	k:wait(max(k.ended, k.long))
end
local function coda(k: any)
	local n = #k.stops
	if not k.ended or n < 2 then
		return
	end
	local a = k.ended - 0.75 -- встряхнулся на месте и тут же смотрит, что натворил
	for i = n, 2, -1 do -- разворачивался к вещи: голова ищет её, только когда тело довернулось, иначе морды метут по ней
		if abs((k.stops[i].yaw or 0) - (k.stops[i - 1].yaw or 0)) > 0.6 then
			a = max(a, k.stops[i][1] - 0.05)
			break
		end
	end
	local b = min(max(k.long, k.full), a + 2)
	local d = b - a
	if d < 0.7 then
		return
	end
	k:look(a, "thing", 0.95)
	local pose = table.clone(LAST[k.temper] or LAST.kind)
	if k.kind == "heavy" or k.kind == "low" then -- корпус тяжёлый: говорит головой и хвостом
		pose.lift, pose.slide, pose.chest = nil, nil, nil
	end
	k:pose(a, a + 0.3 * d, a + 0.6 * d, b, pose)
	k:look(a + 0.62 * d, "owner", 0.95)
end
-- Лишнее время Kit отдаёт началу (lead). Стоять и смотреть его скучно: обнюхивает вещь понизу, вытягивается к верхушке, склоняет голову, ведёт ухом, переминается.
local function eye(k: any)
	local lead = k.lead
	if lead < 0.45 or k.eager then -- eager: сцена заняла начало сама
		return
	end
	local n = math.max(1, math.floor(lead / 0.62 + 0.5))
	local pace = lead / n
	local soft = if k.s == "prism_mantis" then 0.12 elseif k.kind == "heavy" or k.kind == "tent" then 0.6 elseif k.air then 0.75 else 1
	table.insert(k.looks, 1, { -lead + 0.12, "", 0 })
	table.insert(k.looks, 1, { -lead, "thing", 0.9 })
	for i = 1, n do
		local a, d = -lead + pace * (i - 1), if i % 2 == 1 then k.dir else -k.dir
		local up = (i + k.info.seed) % 2 == 0 and n > 1
		k:pose(a, a + 0.42 * pace, a + 0.66 * pace, a + 1.12 * pace, if up then { neck = 0.3 * soft, head = 0.12 * soft, look = -0.3 * d * soft, tilt = 0.3 * d * soft, chest = 0.06 * soft, ears = 0.7, tail = 0.3, lift = 0.008 } else { neck = -0.5 * soft, head = -0.1 * soft, look = 0.42 * d * soft, tilt = -0.28 * d * soft, chestY = 0.14 * d * soft, ears = -0.3, lift = -0.035 * soft, whip = 0.5 * d })
		if not up then -- втягивает воздух
			k:curve(a + 0.3 * pace, a + 0.8 * pace, "head", function(now: number): number
				return 0.045 * math.sin(20 * (now - a)) * Kit.hill(now, a + 0.3 * pace, a + 0.42 * pace, a + 0.7 * pace, a + 0.8 * pace)
			end)
		end
	end
end
-- Членистые руки аномалокариса растут из головы и висят до снега: пока морда внизу, держит их на весу.
local function hold(k: any)
	local list = {}
	for _, q in k.touches do
		local ok, goal = true, q.where
		if type(goal) == "function" then
			ok, goal = pcall(goal, q.b)
		end
		if q.bone == "Head" and ok and typeof(goal) == "Vector3" then
			table.insert(list, { q.a, q.b, q.c, q.d, clamp((k:now(q.point).Y - goal.Y) / (0.2 * k.h), 0, 1) })
		end
	end
	k:raw(function(now: number, out: { [string]: Vector3 })
		local w = 0
		for _, q in list do
			w = max(w, q[5] * Kit.hill(now, q[1] - 0.1, q[1] + 0.6 * (q[2] - q[1]), q[3], q[4] + 0.3))
		end
		if w > 0 then
			for _, name in { "ArmL2", "ArmR2" } do
				out[name] = (out[name] or Vector3.zero) - V3(w, 0, 0)
			end
		end
	end)
end
-- Первой голос подаёт вещь: на неё шлёпнулся ком снега или её шевельнул ветер. Зверь вздрагивает на это и идёт, а не стоит секунду перед мёртвой вещью. До первого дела далеко: ещё раз.
-- k.hint = { cue, power, at (оси сцены), kind, count, clump (упал ком), move(u) -> CFrame, Vector3? (как качнулась, u от 0 до 1) }
local function hint(k: any)
	local q = k.hint
	if not q then
		return
	end
	local first = k.full
	for _, c in k.cuelist do
		first = min(first, c[1])
	end
	local at = 0.32 - k.lead
	if first - at < 0.35 then
		return
	end
	local times = { at }
	while not q.once and first - times[#times] > 1.4 do
		table.insert(times, times[#times] + clamp((first - times[#times]) / 2, 0.8, 1.2))
	end
	local p = (if k.kind == "heavy" or k.kind == "tent" then 0.6 else 0.9) * (if k.big then 0.8 else 1)
	k:pose(at + 0.05, at + 0.14, at + 0.3, at + 0.56, { neck = 0.2 * p, head = 0.05 * p, ears = p, slide = 0.03 * p, tail = 0.4 * p, spread = 0.4 * p })
	for i, s in times do
		k:cue(s, "gust", 0.15)
		k:cue(s + 0.02, q.cue, q.power * (if i == 1 then 1 else 0.7))
		if q.sing then
			q.sing(s)
		end
		Touch.burst(k, s, q.at, q.kind, q.count, 0.8)
	end
	for _, toy in k.toys do
		local own = toy[2]
		toy[2] = function(t: number): (CFrame, Vector3?)
			local cf, size = own(t)
			for _, s in times do
				local u = (t - s) / 0.55
				if u > 0 and u < 1 then
					local by, much = q.move(u, toy[1])
					cf *= by
					if much then
						size = (size or Vector3.one) * much
					end
				end
			end
			return cf, size
		end
	end
	if q.clump then
		local part: Part? = nil
		local each, leave = k.each, k.leave
		local function drop()
			if part then
				part:Destroy()
				part = nil
			end
		end
		k.each = function(t: number)
			if each then
				each(t)
			end
			for _, s in times do
				local u = s - t
				if u > 0 and u < 0.36 then
					local size = 0.9 + 0.02 * k.h
					if not part then
						part = Make.part(Vector3.new(1.1, 0.9, 1.1) * size, CFrame.identity, Color3.new(1, 1, 1), Rig.root)
						Instance.new("SpecialMesh", part).MeshType = Enum.MeshType.Sphere -- ком, а не кубик
					end
					local own = part :: Part
					own.CFrame = k.info.pet.act.base * k.info.spot * CFrame.new(q.at + Vector3.new(0, 0.4 * size + 60 * u * u, 0)) * A(3 * u, 0, 5 * u)
					return
				end
			end
			drop()
		end
		k.leave = function()
			if leave then
				leave()
			end
			drop()
		end
	end
end
function Bow.done(k: any): any
	hint(k)
	eye(k)
	if k.s == "star_anomalocaris" then
		hold(k)
	end
	slant(k)
	encore(k)
	coda(k)
	if k.fill then -- сцена сама заполняет долгую тишину (Ways.more)
		k.fill()
	end
	Bow.fit(k)
	for i = 2, #k.stops do -- остановки строго по времени: ноль между ними даёт NaN во всей позе
		k.stops[i][1] = max(k.stops[i][1], k.stops[i - 1][1] + 0.02)
	end
	return k:done()
end
return Bow
