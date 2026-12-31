--!strict
-- Дотянуться точкой тела до места: носом, лбом, клювом, хоботом, щупальцем, рукой, плавником. Поза уже посчитана, цепочка костей доворачивается так,
-- чтобы точка легла ровно на цель. Насколько далеко кость может уйти от своей позы, ограничено: не дотянулся, значит, стоит далеко, шею не выкручивает.
local Reach = {}

-- bone и tip: кость и точка от её начала (studs). chain: какие кости гнутся, от точки к корню. most: предел довода каждой, радиан. at: цель в мире. k: насколько тянется.
export type Aim = { bone: string, tip: Vector3, chain: { string }, most: number, at: Vector3, k: number, key: any? }

local function euler(r: CFrame): Vector3
	return Vector3.new(r:ToEulerAnglesYXZ())
end

-- Делит касания: aims те, что гнут кость с ногами на ней (их считают до ног), after всё, что остаётся после ног. own: поза цепочек до касания.
-- rest у цели: кости цепочки, которые ног не несут.
function Reach.split(all: { any }, rig: any, legs: { any }, pose: { [string]: Vector3 }): ({ any }?, { any }, { [string]: Vector3 }?)
	local early, after, own: { [string]: Vector3 } = {}, {}, {}
	for _, aim in all do
		local rest = {}
		for _, name in aim.chain do
			local carries, i = false, rig.index[name]
			for _, l in legs do
				local up = if l.down then l.parent else nil
				while up and not carries do
					carries = up == i
					up = rig.nodes[up].parent
				end
			end
			if not carries then
				table.insert(rest, name)
			end
		end
		if #rest < #aim.chain then
			local one = table.clone(aim)
			one.rest = rest
			table.insert(early, one)
			for _, name in aim.chain do
				own[name] = pose[name] or Vector3.zero
			end
			aim = table.clone(aim)
			aim.chain = rest
		end
		table.insert(after, aim)
	end
	return if #early > 0 then early else nil, after, own
end

-- key: какое это касание. Старое отпускает, новое уже берётся теми же костями: у каждого свой прошлый довод, иначе они сбивали друг друга и хобот щёлкал.
-- Довод каждой кости от кадра к кадру: was прошлый, now нынешний, most сколько успевает за кадр. Без него шея у предела сгиба щёлкала на другую сторону.
export type Keep = { was: { [any]: { [string]: CFrame } }, now: { [any]: { [string]: CFrame } }, most: number, fold: { [any]: { [number]: number } }, folded: { [any]: { [number]: number } } } -- folded: у какого корня цепочка в прошлый кадр гнулась сразу к цели (way): так и держится, пока её тянет

-- Звено цепочки: место кости, поворот родителя, поворот кости сейчас и до касания.
type Link = { name: string, p: Vector3, up: CFrame, now: CFrame, own: CFrame, hit: boolean, bent: number } -- bent: сколько всего повёрнуто

-- Полпути от позы до цели. Дугой вокруг корня цепочки, а не по прямой: прямая от поднятой головы к полу идёт сквозь грудь, и шея складывалась вбок.
-- Точка с другой стороны корня (подбородок над самой шеей, а цель внизу): полпути искать негде, шея складывалась и щёлкала. Тогда гнётся сразу к цели, а на полпути стоит сама поза. Второе число: какая доля сгиба берётся.
local function way(point: Vector3, goal: Vector3, k: number, root: number?, world: (number?) -> CFrame, keep: Keep?, key: any): (Vector3, number)
	if k >= 0.999 or not root then
		return goal, 1
	end
	local p = world(root).Position
	local a, b = point - p, goal - p
	local ra, rb = a.Magnitude, b.Magnitude
	local axis = a:Cross(b)
	if ra < 0.05 or rb < 0.05 or axis.Magnitude < 0.02 * ra * rb then
		return point:Lerp(goal, k), 1
	end
	local angle = math.atan2(axis.Magnitude, a:Dot(b))
	local turn = CFrame.fromAxisAngle(axis.Unit, k * angle)
	local half = p + (turn * (a / ra)) * (ra + (rb - ra) * k)
	local w = math.clamp((angle - 2.2) / 0.4, 0, 1) * math.clamp((0.45 - ra / rb) / 0.15, 0, 1) -- только у самого корня: издалека дуга лучше
	w *= w * (3 - 2 * w)
	if keep then
		local last = keep.folded[key]
		w = math.max(w, last and last[root] or 0)
		keep.fold[key] = keep.fold[key] or {}
		keep.fold[key][root] = w
	end
	return half:Lerp(goal, w), 1 + (k - 1) * w
end

function Reach.solve(aims: { Aim }, rig: any, pose: { [string]: Vector3 }, root: CFrame, world: (number?) -> CFrame, fresh: () -> (), keep: Keep?)
	for _, aim in aims do
		local tip = rig.index[aim.bone]
		if aim.k <= 0.001 or not tip then
			continue
		end
		fresh()
		local point = world(tip) * aim.tip
		local key = aim.key or aim.bone
		local goal, part = way(point, root:PointToObjectSpace(aim.at), aim.k, rig.index[aim.chain[#aim.chain]], world, keep, key)
		if (point - goal).Magnitude < 0.02 then
			continue
		end
		-- Кости ставятся один раз, дальше поворот звена просто вращает вокруг него всё, что ближе к точке: заново весь скелет не считается.
		local links: { Link } = {}
		local whole = true -- звенья идут подряд, от точки к корню: поворот родителя берётся у соседнего звена
		local above: number? = nil
		for _, name in aim.chain do
			local i = rig.index[name]
			if i then
				local node = rig.nodes[i]
				whole = whole and (not above or above == i)
				above = node.parent
				local r = pose[name] or Vector3.zero
				local now = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				table.insert(links, { name = name, p = world(i).Position, up = if node.parent then world(node.parent).Rotation else CFrame.identity, now = now, own = now, hit = false, bent = 0 })
			end
		end
		for pass = 1, 7 do
			if (point - goal).Magnitude < 0.02 then
				break
			end
			if whole and pass > 1 then
				for n = #links - 1, 1, -1 do
					local e = links[n + 1]
					links[n].up = e.up * e.now
				end
			end
			for n, q in links do
				local p, now = q.p, q.now
				local a, b = point - p, goal - p
				local axis = a:Cross(b)
				local size = axis.Magnitude
				if size < 1e-5 or a.Magnitude < 0.05 or b.Magnitude < 0.05 then
					continue
				end
				local angle = math.atan2(size, a:Dot(b)) * (if pass < 3 then 0.4 elseif pass < 6 then 0.75 else 1) -- сперва гнётся вся цепочка понемногу, потом добирает
				local up = q.up
				local turn = CFrame.fromAxisAngle(axis / size, angle)
				local next = CFrame.fromAxisAngle(up:VectorToObjectSpace(axis / size), angle) * now
				q.bent += angle
				if q.bent > aim.most then -- меньше этого предел сгиба не достать, и мерить нечего
					local _, far = (q.own:Inverse() * next):ToAxisAngle()
					if math.abs(far) > aim.most then
						next = q.own:Lerp(next, aim.most / math.abs(far))
						turn = up * next * now:Inverse() * up:Inverse()
					end
				end
				q.now, q.hit = next, true
				point = p + turn * a
				for m = 1, n - 1 do
					local e = links[m]
					e.p = p + turn * (e.p - p)
					if not whole then
						e.up = turn * e.up
					end
				end
			end
		end
		local before = keep and keep.was[key]
		local after = keep and keep.now[key] or {}
		if keep then
			keep.now[key] = after
		end
		for _, q in links do
			if not q.hit then
				continue
			end
			local name = q.name
			if part < 1 then
				q.now = q.own:Lerp(q.now, part)
			end
			if keep then
				local turn = q.own:Inverse() * q.now
				local was = before and before[name] or CFrame.identity
				local _, far = (was:Inverse() * turn):ToAxisAngle()
				if math.abs(far) > keep.most then
					turn = was:Lerp(turn, keep.most / math.abs(far))
					q.now = q.own * turn
				end
				after[name] = turn
			end
			pose[name] = euler(q.now)
		end
		fresh()
	end
end

return Reach
