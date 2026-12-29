--!strict
-- Дотянуться точкой тела до места: носом, лбом, клювом, хоботом, щупальцем, рукой, плавником. Поза уже посчитана, цепочка костей доворачивается так,
-- чтобы точка легла ровно на цель. Насколько далеко кость может уйти от своей позы, ограничено: не дотянулся, значит, стоит далеко, шею не выкручивает.
local Reach = {}

-- bone и tip: кость и точка от её начала (studs). chain: какие кости гнутся, от точки к корню. most: предел довода каждой, радиан. at: цель в мире. k: насколько тянется.
export type Aim = { bone: string, tip: Vector3, chain: { string }, most: number, at: Vector3, k: number }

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

-- Довод каждой кости от кадра к кадру: was прошлый, now нынешний, most сколько успевает за кадр. Без него шея у предела сгиба щёлкала на другую сторону.
export type Keep = { was: { [string]: CFrame }, now: { [string]: CFrame }, most: number }

function Reach.solve(aims: { Aim }, rig: any, pose: { [string]: Vector3 }, root: CFrame, world: (number?) -> CFrame, fresh: () -> (), keep: Keep?)
	for _, aim in aims do
		local tip = rig.index[aim.bone]
		if aim.k <= 0.001 or not tip then
			continue
		end
		fresh()
		local from = world(tip) * aim.tip
		local goal = from:Lerp(root:PointToObjectSpace(aim.at), aim.k)
		local own: { [string]: CFrame } = {}
		for pass = 1, 7 do
			local miss = (world(tip) * aim.tip - goal).Magnitude
			if miss < 0.02 then
				break
			end
			for _, name in aim.chain do
				local i = rig.index[name]
				if not i then
					continue
				end
				local node = rig.nodes[i]
				local bone = world(i)
				local p = bone.Position
				local a, b = world(tip) * aim.tip - p, goal - p
				local axis = a:Cross(b)
				if axis.Magnitude < 1e-5 or a.Magnitude < 0.05 or b.Magnitude < 0.05 then
					continue
				end
				local angle = math.atan2(axis.Magnitude, a:Dot(b)) * (if pass < 3 then 0.4 elseif pass < 6 then 0.75 else 1) -- сперва гнётся вся цепочка понемногу, потом добирает
				local r = pose[name] or Vector3.zero
				local now = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				own[name] = own[name] or now
				local up = if node.parent then world(node.parent).Rotation else CFrame.identity
				local next = up:Inverse() * CFrame.fromAxisAngle(axis.Unit, angle) * up * now
				local _, far = (own[name]:Inverse() * next):ToAxisAngle()
				if math.abs(far) > aim.most then
					next = own[name]:Lerp(next, aim.most / math.abs(far))
				end
				pose[name] = euler(next)
				fresh()
			end
		end
		if keep then
			for name, base in own do
				local r = pose[name]
				local turn = base:Inverse() * CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
				local was = keep.was[name] or CFrame.identity
				local _, far = (was:Inverse() * turn):ToAxisAngle()
				if math.abs(far) > keep.most then
					turn = was:Lerp(turn, keep.most / math.abs(far))
					pose[name] = euler(base * turn)
					fresh()
				end
				keep.now[name] = turn
			end
		end
	end
end

return Reach
