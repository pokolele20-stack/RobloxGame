--!strict
-- Взгляд хранителя: морда наведена на того, за кем он гонится. Считается последней, поверх бега, рёва и пружин: сначала доворачивает шея, остальное голова.
-- Guard каждый кадр кладёт в anim.gaze точку мира, Beast зовёт Gaze.aim перед тем, как поставить кости.
local V3 = Vector3.new
local Gaze = {}

-- На сколько радиан может довернуть одна кость.
local NECK, HEAD = 0.45, 0.8
local SWIFT = 5 -- радиан в секунду: быстрее взгляд во дворе не переводят

-- Кратчайший поворот от направления a к направлению b, доля k, не больше top.
local function arc(a: Vector3, b: Vector3, k: number, top: number): CFrame
	local axis = a:Cross(b)
	local angle = math.atan2(axis.Magnitude, a:Dot(b))
	if angle < 1e-3 or axis.Magnitude < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.min(angle * k, top))
end

-- frame: где стоит зверь, world(i): место кости в его осях. mark: сбросить посчитанные места после поворота.
function Gaze.aim(rig: any, kind: any, pose: { [string]: Vector3 }, frame: CFrame, dt: number, world: (number?) -> CFrame, mark: () -> ())
	local a = rig.anim
	local want = a.gaze
	a.gazeK = (a.gazeK or 0) + ((if want then want.k else 0) - (a.gazeK or 0)) * (1 - math.exp(-dt * 6))
	if want then
		a.gazeAt = want.at
		a.gaze = nil -- кладут каждый кадр: сцены, где Guard не ведёт погоню, взгляд отпускает сам
	end
	local k = a.gazeK
	if k < 0.01 or not a.gazeAt then
		a.gazeTurn = nil
		return
	end
	local goal = frame:PointToObjectSpace(a.gazeAt)
	a.gazeTurn = a.gazeTurn or {}
	local turns: { [string]: CFrame } = a.gazeTurn
	for _, x in kind.Head do
		local chain = {}
		local i = rig.nodes[x.i].parent
		while i and string.sub(rig.nodes[i].name, 1, 4) == "Neck" do
			table.insert(chain, 1, i)
			i = rig.nodes[i].parent
		end
		table.insert(chain, x.i)
		local own = if x.side == 0 then k else k * 0.95
		for n, at in chain do
			local last = n == #chain
			local head = world(x.i)
			local now = head:VectorToWorldSpace(V3(math.sin(0.42 * x.side), 0, -math.cos(0.42 * x.side))) -- боковые головы вылеплены мордами врозь
			local turn = arc(now, (goal - head.Position).Unit, own * (if last then 1 else 0.4), if last then HEAD else NECK)
			local node = rig.nodes[at]
			if a.act then -- во дворе цель бывает и за спиной: голова переводит взгляд через нос, а не щелчком с плеча на плечо
				local was: CFrame = turns[node.name] or turn
				local _, gap = (was:Inverse() * turn):ToAxisAngle()
				turn = if gap > SWIFT * dt then was:Lerp(turn, SWIFT * dt / gap) else turn
				turns[node.name] = turn
			end
			local base = world(node.parent).Rotation
			local rx, ry, rz = (base:Inverse() * turn * world(at).Rotation):ToEulerAnglesYXZ()
			pose[node.name] = V3(rx, ry, rz)
			mark()
		end
	end
end

return Gaze
