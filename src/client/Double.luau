--!strict
-- Дублёр: копия персонажа игрока с его внешностью, которую двигает код. Настоящий персонаж ждёт в стороне.
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)

local Double = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, abs, max, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.clamp

type Leg = { side: number, hip: Vector3, thigh: number, shin: number, sole: number } -- hip от середины корня, sole: высота щиколотки над подошвой
type Joint = { motor: Motor6D, base: CFrame, live: boolean? } -- live: шарнир настоящего персонажа, поверх его анимаций
export type Double = { gone: boolean?, model: Model, root: BasePart, joints: { [string]: Joint }, stand: number, leg: number, knees: boolean, legs: { Leg }, chest: CFrame, waist: CFrame, mode: string, since: number, soft: number, rel: CFrame }

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Где начало следующей детали относительно шарнира.
local function foot(j: any): CFrame
	return if j.motor:IsA("Motor6D") then j.motor.C1:Inverse() else j.motor.Attachment1.CFrame:Inverse()
end

-- Шарниры и мерки тела. live: тело самого игрока.
local function measure(model: Model, humanoid: Humanoid, root: BasePart, live: boolean): Double
	local joints: { [string]: Joint } = {}
	for _, o in model:GetDescendants() do
		if o:IsA("Motor6D") then
			joints[(string.gsub(o.Name, " ", ""))] = { motor = o, base = o.C0, live = live }
		elseif live and o:IsA("AnimationConstraint") and o.Attachment0 and o.Attachment1 then
			joints[(string.gsub(o.Name, " ", ""))] = { motor = o :: any, base = o.Attachment0.CFrame, live = true }
		end
	end
	local knees = joints.LeftKnee ~= nil
	local self: Double = {
		model = model, root = root, joints = joints, knees = knees, legs = {}, chest = CFrame.identity, waist = CFrame.identity, mode = "", since = 9, soft = 1, rel = CFrame.identity,
		stand = if knees then humanoid.HipHeight + root.Size.Y / 2 else 3, leg = if knees then humanoid.HipHeight else 2,
	}
	-- Мерки ног в покое: от них считается сгиб колена, чтобы стопа стояла на своём месте.
	local base: any = joints.Root
	local low: CFrame = if knees and base then base.base * foot(base) else CFrame.identity
	for i, name in { "Left", "Right" } do
		local hip, knee, ankle = joints[name .. "Hip"], joints[name .. "Knee"], joints[name .. "Ankle"]
		local h = if hip then low * hip.base.Position else V3(i * 2 - 3, -1, 0)
		if hip and knee and ankle then
			local a = (foot(hip) * knee.base).Position.Magnitude
			local b = (foot(knee) * ankle.base).Position.Magnitude
			table.insert(self.legs, { side = i * 2 - 3, hip = h, thigh = a, shin = b, sole = max(0.05, self.stand + h.Y - a - b) })
		else
			table.insert(self.legs, { side = i * 2 - 3, hip = V3((i * 2 - 3) * 0.5, -1, 0), thigh = 1, shin = 1, sole = 0 })
		end
	end
	local waist: any = joints.Waist
	if knees and waist then
		self.chest = low * CFrame.new(waist.base.Position)
	end
	return self
end

-- who: чужой персонаж, без него свой.
function Double.cast(who: Model?): Double?
	local char = who or Env.player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local model = char:Clone()
	char.Archivable = was
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		model:Destroy()
		return nil
	end
	model.Name = "Double"
	humanoid.RequiresNeck, humanoid.BreakJointsOnDeath, humanoid.EvaluateStateMachine = false, false, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- У новых персонажей шарниры другого класса, и повернуть их кодом сразу нельзя: меняем на Motor6D.
	for _, o in model:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local a, b = o.Attachment0, o.Attachment1
			if a and b then
				local motor = Instance.new("Motor6D")
				motor.Name, motor.C0, motor.C1 = o.Name, a.CFrame, b.CFrame
				motor.Part0, motor.Part1 = a.Parent :: BasePart, b.Parent :: BasePart
				motor.Parent = b.Parent
			end
			o:Destroy()
		elseif o:IsA("LuaSourceContainer") or o:IsA("Animator") or o:IsA("Sound") or o:IsA("BallSocketConstraint") or o:IsA("ForceField") then
			o:Destroy()
		elseif o:IsA("BillboardGui") then
			o.Enabled = true -- метку над настоящим персонажем могли уже спрятать: её несёт дублёр
		elseif o:IsA("BasePart") then
			o.CanCollide, o.CanTouch, o.CanQuery, o.Anchored = false, false, false, o == root
		end
	end
	local self = measure(model, humanoid, root, false)
	model.Parent = Rig.root
	return self
end

-- Настоящий персонаж вместо копии: позу надо ставить каждый шаг после его анимаций (RunService.Stepped), корень при этом закреплён.
function Double.wear(): Double?
	local char = Env.player.Character
	local root, humanoid = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?, char and char:FindFirstChildOfClass("Humanoid")
	return if char and root and humanoid then measure(char, humanoid, root, true) else nil
end

-- Чужой живой персонаж: броски и пинки ложатся поверх его анимаций (SnowMove), корень не трогается.
function Double.of(char: Model): Double?
	local root, humanoid = char:FindFirstChild("HumanoidRootPart") :: BasePart?, char:FindFirstChildOfClass("Humanoid")
	return if root and humanoid then measure(char, humanoid, root, true) else nil
end
-- Мерки ещё верны? Сразу после появления тело приходит раньше своего роста и своих ног, поэтому замер того мига потом негоден.
function Double.same(d: Double): boolean
	local humanoid = d.model:FindFirstChildOfClass("Humanoid")
	if not humanoid or d.knees and abs(d.stand - humanoid.HipHeight - d.root.Size.Y / 2) > 0.02 then
		return false
	end
	for _, j in d.joints :: any do
		local now = if j.motor:IsA("Motor6D") then j.base elseif j.motor.Attachment0 then j.motor.Attachment0.CFrame else nil
		if not now or not j.motor.Parent or (now.Position - j.base.Position).Magnitude > 0.02 then
			return false
		end
	end
	return true
end
-- Подмешивает поворот одного шарнира. w: 0 оставляет анимацию как есть, 1 ставит только этот поворот. У дублёра поза каждый кадр сначала ставится заново.
function Double.mix(d: Double, name: string, x: number, y: number, z: number, w: number)
	local j = d.joints[name]
	if j then
		local at = CFrame.new(j.base.Position)
		local want = at * A(x, y, z) * at:Inverse() * j.base
		if j.live then
			j.motor.Transform = j.motor.Transform:Lerp(j.base:Inverse() * want, w)
		else
			j.motor.C0 = j.motor.C0:Lerp(want, w)
		end
	end
end

-- Таз опускается на y: согнутые ноги стоят на земле, а не висят.
function Double.sink(d: Double, y: number)
	local j = d.joints.Root
	if not j or not d.knees then
		return
	elseif j.live then
		j.motor.Transform *= CFrame.new(0, -y, 0)
	else
		j.motor.C0 *= CFrame.new(0, -y, 0)
	end
end

-- Чем занят дублёр. Со сменой занятия поза перетекает в новую за треть секунды.
function Double.mode(d: Double, mode: string, dt: number)
	if d.mode ~= mode then
		d.since = if d.mode == "" then 9 else 0
		d.mode = mode
	end
	d.since += dt
	d.soft = if d.since < 0.35 then 1 - math.exp(-dt * (8 + 60 * d.since)) else 1
end
local function put(d: Double, at: CFrame, root: CFrame)
	local rel = at:Inverse() * root
	d.rel = if d.soft < 1 then d.rel:Lerp(rel, d.soft) else rel
	d.root.CFrame = at * d.rel
end

-- Поворот шарнира вокруг его точки в осях родителя: x вперёд-вверх.
local function bend(d: Double, name: string, x: number, y: number?, z: number?)
	local j = d.joints[name]
	if j then
		local at = CFrame.new(j.base.Position)
		local want = at * A(x, y or 0, z or 0) * at:Inverse() * j.base
		if j.live then
			j.motor.Transform = j.base:Inverse() * want
			return
		end
		j.motor.C0 = if d.soft < 1 then j.motor.C0:Lerp(want, d.soft) else want
	end
end

-- hip и knee: левая и правая нога; arm и fold: плечи и локти; lean: наклон спины, fall: всего тела. Опорная стопа всегда на земле,
-- кроме бега (run): там ноги врозь это полёт, а не присед.
export type Pose = { hip: { number }, knee: { number }, arm: { number }, fold: number, lean: number, neck: number, turn: number?, tip: number?, hop: number?, splay: number?, fall: number?, twist: number?, run: boolean?, wide: { number }?, folds: { number }? } -- twist: плечи повёрнуты против таза; wide и folds: у каждой руки свои splay и fold
local SIDES = { "Left", "Right" }
function Double.act(d: Double, at: CFrame, p: Pose)
	local reach = 0
	for i, side in SIDES do
		local dir = if i == 1 then -1 else 1
		local hip, knee = p.hip[i], if d.knees then p.knee[i] else 0
		bend(d, side .. "Hip", hip)
		bend(d, side .. "Knee", -knee)
		bend(d, side .. "Ankle", clamp(knee - hip, -0.8, 0.8) - (p.tip or 0))
		bend(d, side .. "Shoulder", p.arm[i], 0, dir * (if p.wide then p.wide[i] else p.splay or 0))
		bend(d, side .. "Elbow", if p.folds then p.folds[i] else p.fold)
		reach = max(reach, if d.knees then (cos(hip) + cos(hip - knee)) / 2 else cos(hip))
	end
	bend(d, "Waist", -p.lean, p.twist)
	bend(d, "Neck", p.neck, (p.turn or 0) - (p.twist or 0))
	put(d, at, at * A(-(p.fall or 0), 0, 0) * CFrame.new(0, d.stand - (if p.run then 0 else d.leg * (1 - reach)) + (p.hop or 0) + (if d.knees then 0.12 * (p.tip or 0) else 0), 0) * A(if d.knees then 0 else -p.lean * 0.5, 0, 0))
	d.waist = d.root.CFrame * d.chest * A(if d.knees then -p.lean else 0, 0, 0)
end

-- Шаг бега: фаза u, размах, как высоко поднимается колено.
function Double.step(u: number, swing: number, lift: number): (number, number)
	u %= 1
	if u < 0.5 then
		return swing - swing * 4 * u, 0.08
	end
	local q = u * 2 - 1
	return -swing + swing * 2 * ease(q) + lift * 0.55 * sin(pi * q), lift * sin(pi * q ^ 0.8)
end

-- Шаг бега по кругу u: пока стопа на ленте, нога идёт назад ровно, потом складывается и выносится коленом вперёд.
local function leg(u: number, swing: number): (number, number)
	u %= 1
	if u < 0.42 then -- стопа на ленте: в середине колено чуть пружинит
		local q = u / 0.42
		return swing * (0.85 - 1.85 * q), 0.18 + 0.3 * sin(pi * q)
	end
	local q = (u - 0.42) / 0.58
	local fold = sin(pi * q ^ 0.75)
	return -swing + swing * 1.85 * ease(q) + 0.8 * fold, 0.18 + 1.85 * fold
end

-- Бег по ленте. u: сколько шагов пройдено, целый круг это два шага: конец круга совпадает с началом, скачка на повторе нет.
function Double.run(u: number): any
	local l, lk = leg(u, 0.86)
	local r, rk = leg(u + 0.5, 0.86)
	local beat = u * 2 * pi
	local wave = sin(beat + 0.35)
	return {
		hip = { l + 0.16, r + 0.16 }, knee = { lk, rk }, arm = { 0.15 - 0.95 * wave, 0.15 + 0.95 * wave }, fold = 1.45 + 0.15 * cos(beat * 2),
		lean = 0.13 + 0.03 * cos(beat * 2), neck = 0.02, fall = 0.13, twist = 0.2 * wave, splay = 0.08, hop = 0.34 - 0.34 * cos(beat * 2 + 1.1), side = 0.045 * sin(beat), turn = 0,
	}
end
-- Ноги ставятся к земле: at точка под телом, root где тело. up и rel: щиколотка выше земли и позади тела, в studs; roll: меньше нуля пятка вверх. lean: наклон тела, стопа его не повторяет.
export type Step = { rel: number, up: number, roll: number }
function Double.tread(d: Double, at: CFrame, root: CFrame, feet: { Step }, lean: number, wide: number?)
	for i, leg in d.legs do
		local f, side = feet[i], SIDES[i]
		local goal = root:PointToObjectSpace(at * V3(leg.hip.X * (wide or 1), leg.sole + f.up, f.rel)) - leg.hip
		local far = Vector2.new(goal.Y, goal.Z).Magnitude
		local way = math.atan2(-goal.Z, -goal.Y)
		if d.knees then
			far = clamp(far, 0.3, (leg.thigh + leg.shin) * 0.995)
			local a = math.acos(clamp((leg.thigh ^ 2 + far ^ 2 - leg.shin ^ 2) / (2 * leg.thigh * far), -1, 1))
			local k = pi - math.acos(clamp((leg.thigh ^ 2 + leg.shin ^ 2 - far ^ 2) / (2 * leg.thigh * leg.shin), -1, 1))
			bend(d, side .. "Hip", way + a)
			bend(d, side .. "Knee", -k)
			bend(d, side .. "Ankle", clamp(k - way - a + lean + f.roll, -1.1, 1.1))
		else
			bend(d, side .. "Hip", way)
		end
	end
end
-- Тянет груз: верёвка через правое плечо, тело лежит вперёд. feet: где стопы (Haul.walk), work 0…1 насколько навалился, jerk толчок рывка.
function Double.pull(d: Double, at: CFrame, feet: { { len: number, rel: number, up: number, roll: number } }, work: number, jerk: number, turn: number)
	local lean = 0.1 + 0.4 * work + 0.16 * jerk
	local back = 0.12 + 0.32 * work + 0.2 * jerk -- спина сверх наклона всего тела
	local sink = d.leg * (0.04 + 0.1 * work - 0.05 * jerk)
	local root = at * CFrame.new(0, d.stand - sink, -0.35 * work - 0.3 * jerk) * A(-lean, 0, 0)
	local steps: { Step } = {}
	for i, f in feet do
		steps[i] = { rel = f.rel * f.len, up = f.up * f.len, roll = f.roll }
	end
	Double.tread(d, at, root, steps, lean, 1.15)
	-- Обе руки держат верёвку у правого плеча.
	bend(d, "RightShoulder", 0.75 + 0.2 * jerk, 0, 0.12)
	bend(d, "RightElbow", 1.75)
	bend(d, "LeftShoulder", 1.15 + 0.2 * jerk, 0, 0.5)
	bend(d, "LeftElbow", 1.15)
	bend(d, "Waist", -back)
	bend(d, "Neck", 0.7 * (lean + back) + 0.15 * jerk, turn)
	put(d, at, root)
	d.waist = d.root.CFrame * d.chest * A(if d.knees then -back else 0, 0, 0)
end

-- Где верёвка лежит на плече и где её держат руки.
function Double.grip(d: Double): (Vector3, Vector3)
	if d.knees then
		return d.waist * V3(0.62, 1.55, 0.1), d.waist * V3(0.42, 0.95, -1.15)
	end
	return d.root.CFrame * V3(0.9, 1.1, 0), d.root.CFrame * V3(0.7, 0.3, -1.3)
end

-- Дублёр подтягивается к живому персонажу: w 1 совпал с ним целиком.
function Double.melt(d: Double, live: Double, w: number)
	for name, j in d.joints do
		local to = live.joints[name]
		if to then
			j.motor.C0 = j.motor.C0:Lerp(to.base * to.motor.Transform, w)
		end
	end
	d.root.CFrame = d.root.CFrame:Lerp(live.root.CFrame, w)
end

function Double.destroy(d: Double)
	d.gone = true
	d.model:Destroy()
end

return Double
