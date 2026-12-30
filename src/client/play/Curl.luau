--!nonstrict
-- Клубок: хвост вдоль брюха к морде, лапы и голова внутри. Катится вокруг середины круга, а круг лежит на земле самой нижней своей точкой.
-- Углы подобраны по сетке: вид сбоку ближе всего к кругу. y, z: середина круга в покое, до роста; r: его радиус.
-- rim: сколько от середины вниз до земли на каждой доле оборота, по всей сетке и сглажено: чешуя мнёт снег не глубже 0,14 (в мерах сетки), а клубок не подпрыгивает на гранях.
-- Сворачивается кувырком: пока зад поднимается, под ним есть место, и хвост проходит к брюху, не роя снег. when: с какой доли кувырка и сколько его гнётся каждая кость, tip: на сколько к концу перевернулся.
local Kit = require(script.Parent.Kit)
local Hull = require(script.Parent.Hull)
local V3 = Vector3.new
local pi, min, max, sin, cos, floor = math.pi, math.min, math.max, math.sin, math.cos, math.floor
local N, M = 48, 20 -- на столько углов поделён оборот и на столько долей кувырок

type Ball = { y: number, z: number, r: number, bones: { [string]: number }, peek: { [string]: number }, when: { [string]: { number } }, tip: number, rim: { number } }
local BALL: { [string]: Ball } = {
	leaf_pangolin = { y = 1.044, z = -0.457, r = 1.85, tip = 0.98,
		bones = { Chest = -1, Neck = -0.98, Head = 0.31, Tail = 0.8, Tail2 = 1.98, Tail3 = 2.65, LegB1 = 0.08, LegB2 = -0.03, LegB3 = 0.72 },
		peek = { Chest = -0.62, Neck = -0.15, Head = 0.1, LegB1 = -0.71, LegB2 = 1.1, LegB3 = -0.42 }, -- сидит на лапах, обняв хвост
		when = { Chest = { 0.25, 0.35 }, Neck = { 0.25, 0.35 }, Head = { 0.25, 0.35 }, Tail = { 0.61, 0.38 }, Tail2 = { 0.23, 0.62 }, Tail3 = { 0.08, 0.56 }, Leg = { 0.43, 0.51 }, Body = { 0.21, 0.56 } },
		rim = { 1.80, 1.89, 1.97, 2.04, 2.08, 2.11, 2.13, 2.13, 2.13, 2.11, 2.08, 2.04, 2.01, 1.99, 1.99, 2.00, 2.01, 2.02, 2.03, 2.02, 2.00, 1.97, 1.92, 1.88, 1.83, 1.80, 1.77, 1.76, 1.75, 1.76, 1.78, 1.80, 1.82, 1.85, 1.87, 1.90, 1.92, 1.93, 1.94, 1.94, 1.92, 1.89, 1.83, 1.75, 1.68, 1.64, 1.66, 1.72 } },
}
local Curl = {}
Curl.BALL = BALL

-- q: кувыркнулся в клубок с a по b, развернулся тем же кувырком назад с c по d; roll(t): на сколько ещё провернулся (вместе с tip целые обороты, когда надо встать ровно); peek(t) и look(t): нос из клубка и куда глядит.
function Curl.ball(k: any, q: { a: number, b: number, c: number, d: number, roll: (number) -> number, peek: ((number) -> number)?, look: ((number) -> number)? })
	local own = BALL[k.s]
	local rig = k.rig
	local nodes, index, scale = rig.nodes, rig.index, rig.scale
	local names, turn, wide, when = {}, {}, {}, {} -- имя, угол клубка, угол, когда выглянул, и доля кувырка
	for i, node in nodes do
		local name = node.name
		local both = string.gsub(name, "[LR](%d)$", "%1") -- у левой и правой одно
		local x = own.bones[both] or 0
		names[i], turn[i], wide[i] = name, x, own.peek[both] or x
		when[i] = own.when[name] or own.when.Leg
	end
	local function part(i: number, u: number): number -- насколько согнулась кость на доле кувырка u
		return Kit.ease((u - when[i][1]) / when[i][2])
	end
	local over = own.when.Body
	local function tip(u: number): number
		return -own.tip * Kit.ease((u - over[1]) / over[2])
	end
	local cy, cz = own.y * scale, own.z * scale
	local points = {}
	for bone, text in (Hull :: any)[k.s] do
		local list = {}
		for n in string.gmatch(text, "%S+") do
			table.insert(list, tonumber(n) :: number / 10 * scale)
		end
		points[index[bone] or 0] = list
	end
	-- Точки шкуры сбоку, от середины круга. Все кости гнутся только вокруг поперечной оси.
	local function side(w: number): ({ number }, { number })
		local ang, py, pz, ys, zs = {}, {}, {}, {}, {}
		for i, node in nodes do -- родитель в списке всегда раньше
			local up = node.parent
			local h = node.home
			if up then
				local p = nodes[up].home
				local s, c = sin(ang[up]), cos(ang[up])
				local dy, dz = h.Y - p.Y, h.Z - p.Z
				py[i], pz[i], ang[i] = py[up] + dy * c - dz * s, pz[up] + dy * s + dz * c, ang[up] + turn[i] * part(i, w)
			else
				py[i], pz[i], ang[i] = h.Y, h.Z, 0
			end
			local list = points[i]
			if list then
				local s, c = sin(ang[i]), cos(ang[i])
				for j = 1, #list, 3 do
					local y, z = list[j + 1], list[j + 2]
					table.insert(ys, py[i] + y * c - z * s - cy)
					table.insert(zs, pz[i] + y * s + z * c - cz)
				end
			end
		end
		return ys, zs
	end
	local function lowest(ys: { number }, zs: { number }, a: number): number
		local s, c, y = sin(a), cos(a), 1e9
		for i = 1, #ys do
			y = min(y, ys[i] * c - zs[i] * s)
		end
		return y
	end
	local soft = {}
	for i, y in own.rim do
		soft[i - 1] = -(y + 0.02) * scale
	end
	local ys, zs
	local function fold(t0: number, t1: number): { [number]: number } -- низ, пока кувыркается: u от стоящего к клубку
		local raw, steps = {}, {}
		for i = 0, M do
			ys, zs = side(i / M)
			raw[i] = lowest(ys, zs, tip(i / M) + q.roll(t0 + (t1 - t0) * i / M))
			if i % 5 == 4 then
				Kit.breathe()
			end
		end
		local stand = raw[0] + cy -- стоя шкура и так на столько ниже или выше снега
		for i = 0, M do
			raw[i] -= stand * (1 - i / M) + 0.12 * scale * sin(pi * i / M) -- с запасом: челюсть и хвост в кувырке идут чуть иначе
		end
		for i = 0, M do
			steps[i] = if i == 0 or i == M then raw[i] else (raw[i - 1] + 2 * raw[i] + raw[i + 1]) / 4
		end
		return steps
	end
	local rise, fall = fold(q.a, q.b), fold(q.d, q.c)
	local function at(list: { [number]: number }, u: number, wrap: boolean?): number
		local i = floor(u)
		local f = u - i
		local function get(j: number): number
			return if wrap then list[j % N] else list[max(0, min(M, j))]
		end
		-- кривая, а не ломаная: иначе на каждом узле толчок
		local p0, p1, p2, p3 = get(i - 1), get(i), get(i + 1), get(i + 2)
		return p1 + 0.5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)))
	end
	local function weight(t: number): number
		return min(1, max(0, (t - q.a) / (q.b - q.a))) * min(1, max(0, (q.d - t) / (q.d - q.c)))
	end
	local function spin(t: number): number
		return tip(weight(t)) + q.roll(t)
	end
	local pivot = nodes[index.Body].home
	local py, pz = pivot.Y - cy, pivot.Z - cz
	local before = k.over
	k.over = function(t: number, p: any)
		if before then
			before(t, p)
		end
		local w = weight(t)
		if w > 0 then
			local a = spin(t)
			local low = at(soft, a / (2 * pi) * N, true)
			if w < 1 then
				local u = Kit.ease((w - 0.8) / 0.2)
				low = low * u + at(if t < q.c then rise else fall, M * w) * (1 - u)
			end
			local s, c = sin(a), cos(a)
			-- Beast крутит вокруг кости Body, а катиться надо вокруг середины круга
			p.at *= CFrame.new(0, -low - cy + (py * c - pz * s) - py, (py * s + pz * c) - pz)
		end
	end
	local anim = rig.anim
	local clock, first = 0, nil :: { [string]: CFrame }?
	local chin = 0 -- Beast держал морду над снегом: отпускает плавно
	local function shape(pose: { [string]: Vector3 })
		local w = weight(clock)
		if anim.gaze then -- свёрнутый по сторонам не смотрит
			anim.gaze = { at = anim.gaze.at, k = anim.gaze.k * (1 - Kit.ease(4 * w)) }
		end
		local from = first
		if not from then -- лапы и хвост до этого кадра ставила земля: от них и сворачивается
			from = {}
			for i, node in nodes do
				from[names[i]] = node.rot
			end
			first, chin = from, anim.chin or 0
		end
		if clock < q.b then
			pose.Head = (pose.Head or Vector3.zero) + V3(chin * (1 - Kit.ease(4 * w)), 0, 0)
		else
			anim.chin = nil
		end
		local out = if q.peek and w >= 1 then q.peek(clock) else 0
		local look = if out > 0 and q.look then q.look(clock) else 0
		for i, name in names do
			local x, w = turn[i] + (wide[i] - turn[i]) * out, if name == "Body" then w else part(i, w)
			if name == "Body" then
				pose.Body = (pose.Body or Vector3.zero) * (1 - Kit.ease(3 * w)) + V3(spin(clock), 0, 0)
			elseif x ~= 0 then
				local to = V3(x, if name == "Neck" or name == "Head" then look / 2 else 0, 0)
				local leg = string.find(name, "^Leg") ~= nil
				if clock < q.b and (leg or string.find(name, "^Tail")) then
					local was = if leg then from[name]:Lerp(CFrame.identity, Kit.ease((clock - q.a) / 0.15)) else from[name] -- колени разгибаются вместе с телом, оно ещё приседало
					pose[name] = V3(was:Lerp(CFrame.Angles(to.X, to.Y, 0), w):ToEulerAnglesYXZ())
				elseif leg then
					pose[name] = to * w
				else
					pose[name] = (pose[name] or Vector3.zero):Lerp(to, w)
				end
			end
		end
	end
	local each, leave = k.each, k.leave
	k.each = function(t: number)
		if each then
			each(t)
		end
		clock = t
		if weight(t) > 0 then
			anim.shape = shape
		elseif anim.shape == shape then
			anim.shape = nil
		end
	end
	k.leave = function()
		if leave then
			leave()
		end
		if anim.shape == shape then -- сцену оборвали: разворачивается за полсекунды, а не за кадр
			local was, start = {}, anim.t
			for i, node in nodes do
				was[names[i]] = node.rot
			end
			local function open(pose: { [string]: Vector3 })
				local w = 1 - Kit.ease((anim.t - start) / 0.5)
				if w <= 0 then
					anim.shape = nil
					return
				end
				for name, rot in was do
					local legs = string.find(name, "^Leg") ~= nil
					local to = if legs then Vector3.zero else pose[name] or Vector3.zero
					local now = CFrame.fromEulerAnglesYXZ(to.X, to.Y, to.Z):Lerp(rot, w)
					if name == "Tail" then -- хвост разворачивается вбок, по снегу, а не сквозь него
						now *= CFrame.Angles(0, 0, 1.5 * k.dir * Kit.ease(5 * (1 - w)) * Kit.ease(4 * w))
					end
					pose[name] = V3(now:ToEulerAnglesYXZ())
				end
			end
			anim.shape = open
		end
	end
	for _, l in k.legs do -- лапы ведёт клубок: двор их не переставляет
		local function home(t: number): Vector3
			local p = k.path(t).at * V3(l.a.X, 0, l.a.Z)
			return V3(p.X, k:top(p.X, p.Z), p.Z)
		end
		k.paws[l.name] = k.paws[l.name] or {}
		table.insert(k.paws[l.name], { from = q.a, to = q.d, l = l, loose = weight, points = { { q.b, home, 0 }, { q.c, home, 0 } } })
	end
	table.insert(k.lies, { q.a, q.b, q.c, q.d })
	k.balled = function(t: number): boolean
		return t > q.a - 0.1 and t < q.d + 0.1
	end
end

return Curl
