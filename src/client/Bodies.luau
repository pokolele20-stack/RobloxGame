--!strict
-- Звери лагеря твёрдые: игрок обходит их, а не идёт насквозь. Преграда считается в числах, деталей у неё нет:
-- зверь не бьёт рывком и не зажимает, а камера, кнопки и луч походки её не видят.
local Workspace = game:GetService("Workspace")
local Env = require(script.Parent.Env)

local Bodies = {}
local V3 = Vector3.new
local abs, min, max, clamp = math.abs, math.min, math.max, math.clamp
local ME = 1 -- полширины игрока
local HOLD, SHOVE = 44, 22 -- studs в секунду: держит идущего на зверя, отодвигает стоящего
type Trunk = { front: number, back: number, wide: number, tail: number, high: number, far: number }
type Body = { at: CFrame, trunk: Trunk }
local list: { Body } = {}
local many = 0
local trunks: { [any]: Trunk } = setmetatable({}, { __mode = "k" }) :: any
local params = RaycastParams.new()
params.RespectCanCollide = true

-- Туловище от морды до крупа и тонкий хвост. Крылья, усы и щупальца не мешают.
function Bodies.trunk(rig: any): Trunk
	local ready = trunks[rig]
	if ready then
		return ready
	end
	local at: { Vector3 } = {}
	local front, back, tail, wide = 0, 0, 0, 0
	for i, node in rig.nodes do
		at[i] = if node.parent then at[node.parent] + node.offset.Position else Vector3.zero
		local kind = string.sub(node.name, 1, 4)
		if kind == "Tail" then
			tail = max(tail, at[i].Z)
		elseif kind ~= "Wing" and kind ~= "Tent" and kind ~= "Whis" then
			front, back, wide = min(front, at[i].Z), max(back, at[i].Z), max(wide, abs(at[i].X))
		end
	end
	local tall = rig.height
	local new = { front = front - 0.12 * tall, back = back + 0.14 * tall, wide = max(wide + 0.08 * tall, 0.42 * rig.size.X), tail = tail, high = rig.size.Y, far = 0 }
	new.far = max(-new.front, new.back, new.wide) + ME -- ближе к середине зверя с худшей стороны не встать
	trunks[rig] = new
	return new
end

local function mine(): BasePart?
	local char = Env.player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Зверь в этом кадре стоит здесь. at: земля под ним.
function Bodies.put(rig: any, at: CFrame)
	local root = mine()
	if root and (at.Position - root.Position).Magnitude < 40 then
		many += 1
		local b = list[many]
		if b then
			b.at, b.trunk = at, Bodies.trunk(rig)
		else
			list[many] = { at = at, trunk = Bodies.trunk(rig) }
		end
	end
end

-- Насколько и куда вытолкнуть из полосы шириной wide от a до b.
local function out(l: Vector3, a: number, b: number, wide: number): (number, Vector3)
	a, b = a + wide, b - wide
	if a > b then
		a = (a + b) / 2
		b = a
	end
	local d = V3(l.X, 0, l.Z - clamp(l.Z, a, b))
	local far = d.Magnitude
	return wide + ME - far, if far > 0.05 then d / far else Vector3.xAxis
end

-- После всех зверей. on: игрок свободно ходит по лагерю.
function Bodies.step(dt: number, on: boolean)
	local count = many
	many = 0
	local root = mine()
	if count == 0 or not on or not root or root.Anchored then
		return
	end
	local char = root.Parent :: Model
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Sit then
		return
	end
	local stand = hum.HipHeight + root.Size.Y / 2
	local push, deep = Vector3.zero, 0
	for i = 1, count do
		local b = list[i]
		local t = b.trunk
		local l = b.at:PointToObjectSpace(root.Position)
		if l.Y - stand < 0.75 * t.high and l.Y > -2 then -- не на спине у зверя и не под летящим
			local over, way = out(l, t.front, t.back, t.wide)
			local more, side = out(l, t.back, t.tail, 0.08 * t.high)
			if t.tail > t.back + 1 and more > over then
				over, way = more, side
			end
			if over > 0 then
				way = b.at:VectorToWorldSpace(way) * V3(1, 0, 1)
				push += way * over
				deep = max(deep, over)
			end
		end
	end
	if deep == 0 or push.Magnitude < 0.001 then
		return
	end
	local speed = if hum.MoveDirection.Magnitude > 0.1 then HOLD else min(SHOVE, 4 + 24 * deep)
	push = push.Unit * min(push.Magnitude, speed * dt)
	-- Прижатого к стене не давит: зверь пройдёт сквозь него.
	params.FilterDescendantsInstances = { char }
	if not Workspace:Raycast(root.Position - V3(0, 1, 0), push.Unit * (push.Magnitude + ME + 0.2), params) then
		root.CFrame += push
	end
end

return Bodies
