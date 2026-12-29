--!strict
-- Дотянется ли. Одной шеей высокий зверь до низкой вещи не достаёт: к вещи наклоняется весь корпус, приседает и подаётся вперёд.
-- fit(k) в конце сцены смотрит каждое касание и добавляет этот наклон сам. stand(k, ...) говорит, где встать, чтобы точка правда достала.
local Reach = require(script.Parent.Parent.Reach)
local Acting = require(script.Parent.Parent.Acting)
local Kit = require(script.Parent.Kit)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local min, max, clamp, abs, sqrt = math.min, math.max, math.clamp, math.abs, math.sqrt

local Bow = {}
local LOG = false

export type Lean = { lift: number, slide: number, pitch: number }
-- Насколько промахнулась точка, если стоять в place с наклоном lean: вектор от точки до цели в осях зверя.
local function miss(k: any, bone: string, tip: Vector3, chain: { string }, most: number, off: Vector3, place: CFrame, lean: Lean, goal: Vector3): Vector3
	local rig, pose = k.rig, {}
	local h = rig.height
	local hinge = V3(0, 0.35 * h, 0)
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
		return { lift = old.lift + lean.lift, slide = old.slide + lean.slide, pitch = old.pitch + lean.pitch }
	end
	local rest = miss(k, bone, tip, chain, most, off, place, sum(), goal)
	for _ = 1, 4 do
		if rest.Magnitude < 0.12 + 0.004 * h then
			break
		end
		local ahead = max(0.25 * h, -tip.Z - (k.rig.nodes[k.rig.index[bone]] :: any).home.Z)
		lean.pitch = clamp(lean.pitch + 0.55 * rest.Y / ahead, -0.34, 0.16)
		lean.lift = clamp(lean.lift + 0.6 * rest.Y / h, low - old.lift, 0.03)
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
	local o: any = { lift = 0, slide = 0, pitch = 0 }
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
	k.finish = function(self: any, from: number): number
		local n = #self.stops
		local calm = own.finish(self, from)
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
		for _, h in { 0.5, 1 } do
			if not scene or (k.ended or 0) <= k.full + 0.05 then
				break
			end
			local q = Kit.new(k.info, k.lead)
			speed(q, h)
			scene = build(q)
			k.ended = q.ended
		end
		if LOG and k.ended and k.ended > k.full + 0.05 then
			print("OVER", k.s, k.big, string.format("full %.1f ended %.2f", k.full, k.ended))
		end
		return scene
	end
end
function Bow.done(k: any): any
	Bow.fit(k)
	return k:done()
end
return Bow
