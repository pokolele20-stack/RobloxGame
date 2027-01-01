--!strict
-- Друг прыгает на хранителя: общие инструменты сцены (Dive) и приёмов (DiveWays).
local Rig = require(script.Parent.Rig)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Ammo = require(script.Parent.Ammo)

local Kit = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp

-- Сцена одного прыжка. q: секунд после удара, до него отрицательно. K: во сколько раз хранитель больше 30 studs.
export type Scene = {
	t: number, q: number, dt: number, rig: Rig.Rig, K: number, base: CFrame, stand: CFrame, face: CFrame, eye: CFrame,
	pal: Double.Double, at: CFrame, way: any, did: { [string]: boolean }, mark: { [string]: any }, place: (number, number, number) -> CFrame, stiff: boolean?, easy: boolean?, fit: ((CFrame, any) -> ())?,
}

function Kit.ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local ease = Kit.ease
-- Включается в a, выключается в b.
function Kit.gate(t: number, a: number, b: number, up: number, down: number?): number
	return ease((t - a) / up) * (1 - ease((t - b) / (down or up)))
end
-- Толчок в миг at, гаснет сам.
function Kit.kick(t: number, at: number, fade: number): number
	local s = t - at
	return if s < 0 then 0 else math.min(1, s / 0.05) * exp(-fade * s)
end
function Kit.once(c: Scene, name: string, at: number): boolean
	if c.did[name] or c.q < at then
		return false
	end
	c.did[name] = true
	return true
end

-- Нос хранителя и место на его теле. v в studs у хранителя ростом 30.
function Kit.nose(rig: Rig.Rig): CFrame
	local spec = Ammo.of(rig.id)
	return rig:node(spec.head) * CFrame.new(spec.nose * rig.scale)
end
function Kit.on(c: Scene, node: string, x: number, y: number, z: number): CFrame
	return c.rig:node(node) * CFrame.new(V3(x, y, z) * c.K)
end
-- То же от места, где он стоит: x вправо, y вверх, z вперёд, к саням.
function Kit.near(c: Scene, x: number, y: number, z: number): CFrame
	return c.stand * CFrame.new(x * c.K, y * c.K, -z * c.K)
end

-- Цепь костей тянется точкой tip последней кости к цели. k: насколько дотянулась. Начинает каждый раз с позы кадра, поэтому не прыгает.
function Kit.chain(rig: Rig.Rig, names: { string }, tip: Vector3, goal: Vector3, k: number)
	if k <= 0.001 then
		return
	end
	local nodes = rig.nodes :: any
	local list: { any }, world: { CFrame } = {}, {}
	for i, name in names do
		local node = nodes[rig.index[name]]
		list[i], world[i] = node, node.world
	end
	local n = #list
	local aim = (world[n] * tip):Lerp(goal, k)
	for _ = 1, 10 do
		for i = n, 1, -1 do
			local p = world[i].Position
			local a, b = (world[n] * tip) - p, aim - p
			if a.Magnitude > 0.05 and b.Magnitude > 0.05 then
				local axis = a:Cross(b)
				local angle = a:Angle(b)
				if axis.Magnitude > 1e-4 and angle > 1e-4 then
					local turn = CFrame.new(p) * CFrame.fromAxisAngle(axis.Unit, math.min(angle, 0.35) * (if i == 1 then 0.8 else 0.6)) * CFrame.new(-p)
					for j = i, n do
						world[j] = turn * world[j]
					end
				end
			end
		end
		if ((world[n] * tip) - aim).Magnitude < 0.1 then
			break
		end
	end
	for i, node in list do
		local up = if i == 1 then (if node.parent then nodes[node.parent].world else rig.root :: CFrame) else world[i - 1]
		node.rot = (up.Rotation:Inverse() * world[i].Rotation):Orthonormalize()
	end
	rig:place(rig.root :: CFrame)
end

-- Последняя кость цепи встаёт как turn, остальные подводят её точку point к goal.
function Kit.tip(c: Scene, names: { string }, last: string, point: Vector3, goal: Vector3, turn: CFrame, k: number)
	if k <= 0.001 then
		return
	end
	local rig = c.rig
	local node = (rig.nodes :: any)[rig.index[last]]
	local up = (rig.nodes :: any)[rig.index[names[#names]]]
	turn = node.world.Rotation:Lerp(turn.Rotation, k)
	Kit.chain(rig, names, up.world:PointToObjectSpace(node.world.Position), (node.world * point):Lerp(goal, k) - turn * point, 1)
	node.rot = (up.world.Rotation:Inverse() * turn):Orthonormalize()
	rig:place(rig.root :: CFrame)
end
-- Голова на длинной шее берёт в зубы: сама смотрит по look, шея приводит зубы (точка teeth головы) к goal.
function Kit.bite(c: Scene, neck: { string }, head: string, teeth: Vector3, goal: Vector3, look: Vector3, k: number)
	Kit.tip(c, neck, head, teeth, goal, CFrame.lookAt(Vector3.zero, look), k)
end

-- На морде: x вправо, y вверх, z от носа к саням. Лицом к хранителю.
function Kit.snout(c: Scene, x: number, y: number, z: number): CFrame
	return Kit.nose(c.rig) * CFrame.new(x * c.K, y * c.K, -z * c.K) * A(0, pi, 0)
end
-- Поправка к отдельной кости. С k поза подмешивается вместо прежней.
function Kit.bone(c: Scene, name: string, x: number, y: number?, z: number?, k: number?)
	c.rig.anim.extra[name] = { x, y or 0, z or 0, k }
end
-- Друга нет в кадре: он в пасти.
function Kit.hide(c: Scene, on: boolean)
	if not c.pal.gone then -- удалённого дублёра в мир не вернуть: Roblox отвечает ошибкой, и возврат в лагерь обрывался
		c.pal.model.Parent = if on then nil else Rig.root
	end
end
-- Друг по частям: каждая с какой секунды и что делает. Начало новой дотягивается от того, где он был.
export type Part = { from: number, soft: number?, go: (Scene, number) -> (Film.Flat, CFrame) }
function Kit.play(c: Scene, parts: { Part }): (Film.Flat, CFrame)
	local i = 1
	while parts[i + 1] and c.q >= parts[i + 1].from do
		i += 1
	end
	local part = parts[i]
	local pose, root = part.go(c, c.q - part.from)
	if c.mark.part ~= i then
		c.mark.part, c.mark.from, c.mark.pose = i, c.at, c.mark.last or pose
	end
	local soft = part.soft or 0.14
	if i > 1 and soft > 0 then
		local k = ease((c.q - part.from) / soft)
		root = (c.mark.from :: CFrame):Lerp(root, k)
		pose = Kit.mix(c.mark.pose, pose, k)
	end
	c.mark.last = pose
	return pose, root
end
-- Бросок из точки в точку: u от 0 до 1, high насколько выше середины.
function Kit.arc(a: Vector3, b: Vector3, u: number, high: number): Vector3
	return a:Lerp(b, u) + V3(0, 4 * high * u * (1 - u), 0)
end

---------------------------------------------------------------------------
-- Позы друга
---------------------------------------------------------------------------
local flat, mix = Film.flat, Film.mix
Kit.mix = mix
Kit.flat = flat
-- Проверяет, кого видит, и встаёт.
Kit.UP = flat({ hip = { 0.1, -0.15 }, knee = { 0.2, 0.15 }, arm = { -0.15, -0.1 }, folds = { 0.5, 0.5 }, wide = { 0.38, 0.38 }, lean = -0.12, neck = 0.32 })
Kit.CROUCH = flat({ hip = { 1.75, 1.2 }, knee = { 2.0, 1.75 }, arm = { -1.05, -1.15 }, folds = { 0.35, 0.3 }, wide = { 0.35, 0.35 }, lean = 0.75, neck = 0.75 })
Kit.PUSH = flat({ hip = { -0.45, 0.35 }, knee = { 0.1, 0.5 }, arm = { 2.7, 2.6 }, folds = { 0.15, 0.15 }, wide = { 0.35, 0.35 }, lean = -0.2, neck = 0.35 })
-- Оба кулака за головой, спина дугой, одно колено вперёд.
Kit.ARCH = flat({ hip = { 1.35, -0.65 }, knee = { 1.9, 1.25 }, arm = { 3.25, 3.15 }, folds = { 1.0, 1.0 }, wide = { -0.12, -0.12 }, lean = -0.5, neck = 0.15 })
-- Раскрылся в воздухе, как парашютист. LOAD: кулаки заведены до предела, спина выгнута.
Kit.SOAR = flat({ hip = { 0.75, -0.55 }, knee = { 1.3, 0.75 }, arm = { 2.2, 2.05 }, folds = { 0.35, 0.35 }, wide = { 0.8, 0.8 }, lean = -0.25, neck = 0.25 })
Kit.LOAD = flat({ hip = { 1.55, -0.95 }, knee = { 2.05, 1.7 }, arm = { 3.45, 3.4 }, folds = { 1.45, 1.45 }, wide = { -0.05, -0.05 }, lean = -0.68, neck = 0.3 })
Kit.SLAM = flat({ hip = { 1.0, 0.8 }, knee = { 0.9, 1.2 }, arm = { 1.05, 1.0 }, folds = { 0.1, 0.1 }, wide = { -0.05, -0.05 }, lean = 0.55, neck = -0.1 })
-- Держится левой, сидит на морде.
Kit.HOLD = flat({ hip = { 1.45, 1.15 }, knee = { 1.7, 1.45 }, arm = { 1.75, 1.5 }, folds = { 0.45, 0.45 }, wide = { 0.35, 0.35 }, lean = 0.2, neck = 0.1 })
-- Удар правой: замах и касание.
Kit.WIND = flat({ hip = { 1.45, 1.1 }, knee = { 1.7, 1.4 }, arm = { 1.7, 2.95 }, folds = { 0.5, 1.45 }, wide = { 0.35, 0.55 }, lean = -0.12, neck = 0.0, twist = -0.55, turn = 0.1 })
Kit.HIT = flat({ hip = { 1.55, 1.2 }, knee = { 1.75, 1.5 }, arm = { 1.45, 1.15 }, folds = { 0.8, 0.1 }, wide = { 0.35, 0.0 }, lean = 0.5, neck = 0.15, twist = 0.5 })
-- Висит тряпкой.
Kit.LIMP = flat({ hip = { 0.05, 0.7 }, knee = { 0.05, 1.3 }, arm = { 2.7, 2.95 }, folds = { 0.25, 0.2 }, wide = { 0.35, 0.3 }, lean = 0.1, neck = 0.25 })
Kit.STAR = flat({ hip = { 0.25, -0.2 }, knee = { 0.2, 0.35 }, arm = { 2.3, 2.4 }, folds = { 0.15, 0.15 }, wide = { 0.95, 0.95 }, lean = -0.35, neck = 0.3 })

-- Стоит на морде, колени чуть согнуты, руки в стороны для равновесия.
Kit.STAND = flat({ hip = { 0.35, 0.2 }, knee = { 0.55, 0.4 }, arm = { 0.35, 0.35 }, folds = { 0.4, 0.4 }, wide = { 0.75, 0.75 }, lean = 0.15, neck = 0.1 })
Kit.TUCK = flat({ hip = { 2.0, 1.9 }, knee = { 2.1, 2.0 }, arm = { 2.3, 2.3 }, folds = { 2.0, 2.0 }, wide = { 0.1, 0.1 }, lean = 0.9, neck = 0.3 })
-- Летит к опоре руками вперёд.
Kit.REACH = flat({ hip = { 0.9, 0.6 }, knee = { 1.2, 1.1 }, arm = { 2.5, 2.4 }, folds = { 0.25, 0.25 }, wide = { 0.15, 0.15 }, lean = 0.05, neck = 0.2 })
Kit.CHEER = flat({ hip = { 0.1, -0.1 }, knee = { 0.15, 0.15 }, arm = { 2.85, 2.85 }, folds = { 0.2, 0.2 }, wide = { 0.45, 0.45 }, lean = -0.15, neck = 0.25 })

-- Машет всем, чем может.
function Kit.flail(t: number, k: number?): Film.Flat
	local w, e = t * 19, k or 1
	return flat({
		hip = { 0.6 + 0.85 * e * sin(w), 0.5 - 0.85 * e * sin(w) }, knee = { 0.9 + 0.5 * e * sin(w + 1), 0.9 - 0.5 * e * sin(w + 1) },
		arm = { 1.8 + 0.9 * e * sin(w * 0.9), 1.8 - 0.9 * e * sin(w * 0.9) }, folds = { 0.35 + 0.25 * sin(w), 0.35 - 0.25 * sin(w) }, wide = { 0.85, 0.85 }, lean = -0.15 + 0.12 * sin(w * 0.5), neck = 0.2,
	})
end
-- Удары по очереди: beats моменты касания. Возвращает позу поверх hold.
function Kit.punch(q: number, beats: { number }, hold: Film.Flat): Film.Flat
	local pose = hold
	for _, at in beats do
		local s = q - at
		if s > -0.24 and s < 0.2 then
			if s < 0 then
				-- Замах дольше удара: 0,15 с назад, 0,07 с вниз.
				pose = if s < -0.07 then mix(hold, Kit.WIND, ease((s + 0.24) / 0.15)) else mix(Kit.WIND, Kit.HIT, ((s + 0.07) / 0.07) ^ 2)
			else
				pose = mix(Kit.HIT, hold, ease((s - 0.05) / 0.15))
			end
		end
	end
	return pose
end

---------------------------------------------------------------------------
-- Опора: кисть или стопа держит точку на хранителе
---------------------------------------------------------------------------
-- Раньше поза и хранитель жили порознь: голова ушла, а кулак бил по воздуху. Теперь конечность гнётся сама, чтобы достать до точки,
-- а если не достаёт, к точке тянется всё тело.
local on = Kit.on
type Limb = { joints: { string }, tip: string, old: string, hinge: number, spare: Vector3, arm: boolean }
local LIMBS: { [string]: Limb } = {
	LH = { joints = { "LeftShoulder", "LeftElbow", "LeftWrist" }, tip = "LeftHand", old = "Left Arm", hinge = 1, spare = V3(-0.8, -0.7, 0.6), arm = true },
	RH = { joints = { "RightShoulder", "RightElbow", "RightWrist" }, tip = "RightHand", old = "Right Arm", hinge = 1, spare = V3(0.8, -0.7, 0.6), arm = true },
	LF = { joints = { "LeftHip", "LeftKnee", "LeftAnkle" }, tip = "LeftFoot", old = "Left Leg", hinge = -1, spare = V3(-0.35, 0.1, -1), arm = false },
	RF = { joints = { "RightHip", "RightKnee", "RightAnkle" }, tip = "RightFoot", old = "Right Leg", hinge = -1, spare = V3(0.35, 0.1, -1), arm = false },
}
type Bone = { motor: Motor6D, base: CFrame, at: Vector3, turn: CFrame, own: CFrame }
type Arm = { a: Bone, b: Bone, c: Bone, v1: Vector3, v2: Vector3, edge: Vector3, high: number, l1: number, l2: number }
local function bone(d: any, name: string): Bone
	local j = d.joints[name]
	local child = j.motor.C1:Inverse()
	return { motor = j.motor, base = j.base, at = j.base.Position, turn = (j.base * child).Rotation, own = child }
end
-- stiff: и телу R6, у него рука и нога из одной кости.
local function bones(d: any, stiff: boolean?): any
	if d.arms == nil or stiff and not d.arms and not d.knees then
		d.arms = false
		if stiff and not d.knees and d.joints.LeftShoulder and d.joints.RightShoulder and d.joints.LeftHip and d.joints.RightHip then -- у недособранного тела руки не ставим
			local out: any = { stiff = true }
			for name, l in LIMBS do
				local a = bone(d, l.joints[1])
				local tip = d.model:FindFirstChild(l.old) :: BasePart
				local v1: Vector3 = (a.base.Rotation * a.own * CFrame.new(0, -tip.Size.Y / 2, 0)).Position
				out[name] = { a = a, v1 = v1, high = 0, l1 = v1.Magnitude, l2 = 0 }
			end
			d.arms = out
		end
		for _, l in LIMBS do -- тело ещё собирается или уже разобрано: в этот кадр без рук
			if d.knees and not d.model:FindFirstChild(l.tip) then
				d.arms = nil
				return nil
			end
		end
		if d.knees and d.joints.Waist and d.joints.Root and d.joints.LeftElbow and d.joints.LeftWrist then
			local out: any = { root = bone(d, "Root"), waist = bone(d, "Waist") }
			for name, l in LIMBS do
				local a, b, c = bone(d, l.joints[1]), bone(d, l.joints[2]), bone(d, l.joints[3])
				local edge = V3(0, -(d.model:FindFirstChild(l.tip) :: BasePart).Size.Y / 2, 0) -- низ кулака или подошва
				local v1: Vector3 = (a.base.Rotation * a.own * b.base).Position
				local wrist: CFrame = b.base.Rotation * b.own * c.base
				local v2: Vector3 = if l.arm then wrist * c.own * edge else wrist.Position
				out[name] = { a = a, b = b, c = c, v1 = v1, v2 = v2, edge = edge, high = -(c.base.Rotation * c.own * edge).Y, l1 = v1.Magnitude, l2 = v2.Magnitude }
			end
			d.arms = out
		end
	end
	return d.arms
end
-- Длина руки от плеча до низа кулака и где плечо: от груди, у R6 от середины тела.
function Kit.arm(d: any, limb: string): (number, Vector3)
	local all = bones(d, true)
	local b = all and all[limb]
	return if b then b.l1 + b.l2 else 2.02, if b then b.a.at else Vector3.zero
end
-- Где сейчас низ кулака или подошва.
function Kit.ends(d: any, limb: string): Vector3?
	local all = d.arms
	local b = all and all[limb]
	if not b then
		return nil
	elseif all.stiff then
		return d.root.CFrame * b.a.motor.C0 * (b.a.base.Rotation:Inverse() * b.v1)
	end
	local base = d.root.CFrame * all.root.motor.C0 * all.root.own
	if LIMBS[limb].arm then
		base *= all.waist.motor.C0 * all.waist.own
	end
	return base * b.a.motor.C0 * b.a.own * b.b.motor.C0 * b.b.own * b.c.motor.C0 * b.c.own * b.edge
end
local function frame(y: Vector3, x: Vector3): CFrame
	x = (x - y * x:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end
-- Где сейчас плечи и голова, если корень стоит в root. Суставы читаются из позы кадра, а не с деталей: те отстают на кадр.
function Kit.joints(d: any, root: CFrame): (Vector3, Vector3, CFrame, CFrame)
	local all = bones(d, true)
	local neck = d.joints.Neck
	if not all or not neck then
		return root * V3(-1, 0.9, 0), root * V3(1, 0.9, 0), root * CFrame.new(0, 1.7, 0), root
	end
	if all.stiff then
		return root * all.LH.a.at, root * all.RH.a.at, root * neck.motor.C0 * neck.motor.C1:Inverse(), root
	end
	local high = root * all.root.motor.C0 * all.root.own * all.waist.motor.C0 * all.waist.own
	return high * all.LH.a.at, high * all.RH.a.at, high * neck.motor.C0 * neck.motor.C1:Inverse(), high
end
-- Где кулак вместе с низом предплечья после Kit.limbs: коробка и половина её размера. У ноги это бедро. fore: само предплечье.
function Kit.palm(d: any, root: CFrame, limb: string, part: string?): (CFrame?, Vector3)
	local all = bones(d, true)
	local b = all and all[limb]
	if not b then
		return nil, Vector3.zero
	end
	local l = LIMBS[limb]
	local size = (d.model:FindFirstChild(if all.stiff then l.old else l.tip) :: BasePart).Size / 2
	local half = V3(size.X, 0.5, size.Z)
	if all.stiff then
		return root * b.a.motor.C0 * b.a.own * CFrame.new(0, -0.15, 0), size - V3(0, 0.15, 0) -- рука не гнётся: держит всей длиной
	end
	local low = root * all.root.motor.C0 * all.root.own
	if not l.arm then
		return low * b.a.motor.C0 * b.a.own, (d.model:FindFirstChild((string.gsub(l.joints[1], "Hip", "UpperLeg"))) :: BasePart).Size / 2
	end
	local arm = low * all.waist.motor.C0 * all.waist.own * b.a.motor.C0 * b.a.own
	if part == "UpperArm" then
		return arm, (d.model:FindFirstChild((string.gsub(l.tip, "Hand", part))) :: BasePart).Size / 2
	end
	arm *= b.b.motor.C0 * b.b.own
	if part then
		return arm, (d.model:FindFirstChild((string.gsub(l.tip, "Hand", "LowerArm"))) :: BasePart).Size / 2
	end
	return arm * b.c.motor.C0 * b.c.own * CFrame.new(0, 0.5 - size.Y, 0), half
end
-- Держит точку at (в мире). key: имя точки. Конечность подключается к ней за soft секунд по дуге сустава, со сменой имени переходит на новую,
-- поднявшись на lift (шаг). free: тянется сама, тело за ней не идёт. up: куда смотрит поверхность под стопой. k: насколько уже достала. out: опора сбоку, шаг идёт не вверх, а от неё, и отпущенная стопа тоже сначала отходит. Не звали в этом кадре, значит отпустила.
function Kit.hold(c: Scene, limb: string, key: any, at: Vector3, o: { up: Vector3?, soft: number?, lift: number?, k: number?, pole: Vector3?, free: boolean?, out: boolean? }?)
	c.mark.holds = c.mark.holds or {}
	c.mark.holds[limb] = { key = key, at = at, o = o or {} }
end
local DROP = 0.17 -- за сколько отпускает
local FAST = 30 -- радиан в секунду
local KNEE = 0.62 -- насколько колено не подходит к борту, в который упёрлась стопа
-- Ставит конечности после позы (Film.put). Возвращает, где теперь середина тела.
function Kit.limbs(c: Scene, root: CFrame): CFrame
	local d: any = c.pal
	local all = bones(d, c.stiff)
	local holds = c.mark.holds or {}
	c.mark.holds = {}
	if not all or d.gone or all.stiff and not c.stiff then
		return root
	end
	local state: any = c.mark.limbs or {}
	c.mark.limbs = state
	local low = if all.stiff then CFrame.identity else all.root.motor.C0 * all.root.own
	local high = if all.stiff then low else low * all.waist.motor.C0 * all.waist.own
	local list: { [string]: any } = {}
	for name, l in LIMBS do
		local st, hold = state[name], holds[name]
		if hold then
			if not st or st.w <= 0 then
				st = { w = 0, step = 1, key = hold.key }
				state[name] = st
			elseif st.key ~= hold.key then
				st.key, st.from, st.step, st.lift, st.off = hold.key, st.goal, 0, hold.o.lift or 0, st.up
			end
			st.w = math.min(1, st.w + c.dt / (hold.o.soft or 0.1))
			st.step = math.min(1, st.step + c.dt / (hold.o.soft or 0.1))
			st.k, st.pole, st.out = hold.o.k or 1, hold.o.pole, hold.o.out and (hold.o.lift or 0)
		elseif st then
			st.w -= c.dt / DROP
		end
		if st and st.w > 0 then
			list[name] = { l = l, b = all[name], base = if l.arm then high else low, st = st, hold = hold, w = ease(st.w) * st.k }
		end
	end
	-- Не достаёт: тело подаётся к точке. Слишком близко: отжимается от неё, иначе локоть и колено крутились бы волчком.
	-- late: эти ещё в шаге, тело к ним пока не идёт.
	local function settle(root: CFrame, late: { [any]: boolean }): CFrame
		for turn = 1, if c.stiff then 12 else (c.mark.turns or 4) do
			if c.fit and turn == 1 then
				c.fit(root, list)
			end
			local push, sum = Vector3.zero, 0
			for _, x in list do
				if x.hold and not late[x] and not x.hold.o.free and not (x.l.arm and all.stiff and (list.LF or list.RF)) then
					local goal = x.hold.at :: Vector3
					if not x.l.arm then
						goal += (x.hold.o.up or root.UpVector) * x.b.high
					end
					local far = goal - (root * x.base * CFrame.new(x.b.a.at)).Position
					local over = far.Magnitude - (x.b.l1 + x.b.l2) * (if all.stiff then 1 else 0.985)
					local under = (x.b.l1 + x.b.l2) * (if all.stiff then 1 else 0.5) - far.Magnitude
					if over > 0 then
						push += far.Unit * over * x.w
						sum += x.w
					elseif under > 0 and far.Magnitude > 1e-3 then
						push -= far.Unit * under * x.w
						sum += x.w
					end
				end
			end
			root += push / math.max(1, sum)
		end
		return root
	end
	local late: { [any]: boolean }, steps: { any } = {}, {}
	for _, x in list do
		if x.hold and x.st.step < 1 then
			late[x] = true
			table.insert(steps, x)
		end
	end
	local start = root
	root = settle(start, late)
	if c.mark.turns and #steps > 0 then
		-- Конечность ещё переступает, а тело уже переносит на неё вес: иначе в миг касания оно прыгало бы.
		table.sort(steps, function(a: any, b: any): boolean
			return a.st.step > b.st.step
		end)
		for _, x in steps do
			late[x] = nil
			root = root:Lerp(settle(start, late), ease((x.st.step - 0.25) / 0.75))
		end
	end
	if c.mark.glide then
		-- Опора схватилась или отпустила, и тело к ней тянется не разом: разгоняется, доезжает и тормозит. Иначе за один кадр оно перескакивало бы на два studs.
		local push = start:VectorToObjectSpace(root.Position - start.Position)
		local was: Vector3 = c.mark.push or push
		local gap = push - was
		local want = gap.Magnitude / c.dt
		local cap = math.min(c.mark.glide, (c.mark.pushV or 0) + 120 * c.dt, math.sqrt(240 * gap.Magnitude) + 1)
		if want > cap then
			push = was + gap.Unit * cap * c.dt
			root += start:VectorToWorldSpace(push) - (root.Position - start.Position)
		end
		c.mark.push, c.mark.pushV = push, math.min(want, cap)
	end
	if c.fit then
		c.fit(root, list)
	end
	for _, x in list do
		local b: Arm, st, hold = x.b, x.st, x.hold
		local base: CFrame, w: number = x.base, x.w
		if hold then
			st.goal, st.up = root:PointToObjectSpace(hold.at), if hold.o.up then root:VectorToObjectSpace(hold.o.up) else nil
			if st.step < 1 then
				local u = ease(st.step)
				local off = if st.out and st.up then st.up + (st.off or st.up) else V3(0, 1, 0)
				st.goal = (st.from :: Vector3):Lerp(st.goal, u) + (if off.Magnitude > 0.1 then off.Unit else st.up) * st.lift * sin(pi * u)
			elseif st.out and st.up and st.w < 1 then
				st.goal += st.up * st.out * 1.4 * (1 - ease(st.w)) -- подходит к опоре снаружи, а не сквозь неё
			end
		elseif st.out and st.up then
			st.goal += st.up * st.out * 1.4 * c.dt / DROP
		end
		if all.stiff then
			local rest = base.Rotation * b.a.motor.C0.Rotation * b.a.base.Rotation:Inverse()
			local to = (st.goal - (base * CFrame.new(b.a.at)).Position).Unit
			local dir = rest * b.v1.Unit
			local axis = dir:Cross(to)
			local turned = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(dir:Dot(to), -1, 1)) * w) * rest else rest
			b.a.motor.C0 = CFrame.new(b.a.at) * (base.Rotation:Inverse() * turned) * b.a.base.Rotation
			continue
		end
		-- Как она стояла бы в позе.
		local upper = base * b.a.motor.C0 * b.a.own
		local foot = (upper * b.b.motor.C0 * b.b.own * b.c.motor.C0 * b.c.own).Rotation
		local goal: Vector3, flat: CFrame? = st.goal, nil
		if not x.l.arm then
			-- Подошва ложится на поверхность, носок смотрит туда же, куда смотрел.
			local sole: Vector3 = st.up or foot.UpVector
			flat = frame(sole, foot.RightVector)
			goal += sole * b.high
		end
		local from = (base * CFrame.new(b.a.at)).Position
		local to = goal - from
		local far = clamp(to.Magnitude, math.abs(b.l1 - b.l2) + 0.05, (b.l1 + b.l2) * 0.998)
		if c.easy and far > (b.l1 + b.l2) * 0.94 then -- у самого вытяжения колено и локоть садятся мягко, а не щёлкают
			far = (b.l1 + b.l2) * (1 - 0.06 * math.exp(-(far / (b.l1 + b.l2) - 0.94) / 0.06))
		end
		local dir = if to.Magnitude > 1e-3 then to.Unit else V3(0, -1, 0)
		local pole = base:VectorToWorldSpace(st.pole or x.l.spare) -- куда гнутся локоть и колено
		pole -= dir * pole:Dot(dir)
		pole = if pole.Magnitude > 1e-3 then pole.Unit else dir:Cross(V3(1, 0, 0.01)).Unit
		local cosine = clamp((b.l1 ^ 2 + far ^ 2 - b.l2 ^ 2) / (2 * b.l1 * far), -1, 1)
		local bare = pole
		if flat and st.out and st.up and hold then
			-- Упёрся в борт сбоку: колено держится снаружи от борта, иначе голень шла бы сквозь него.
			local sole = st.up :: Vector3
			local aside = sole - dir * sole:Dot(dir)
			local tall = math.sqrt(1 - cosine * cosine) * b.l1 * aside.Magnitude
			if tall > 0.05 then
				local u = aside.Unit
				local has = pole:Dot(u)
				local want = clamp((KNEE - (from + dir * cosine * b.l1 - (goal - sole * b.high)):Dot(sole)) / tall, -1, 0.95)
				if want > has then
					local rest = pole - u * has
					pole = u * want + (if rest.Magnitude > 1e-3 then rest.Unit else dir:Cross(u)) * math.sqrt(1 - want * want)
				end
			end
		end
		if not x.l.arm and (st.knee or bare ~= pole) then
			-- Колено переходит на другую сторону плавно, вокруг линии от бедра к стопе: стопа при этом стоит, где стояла.
			local want = math.atan2(dir:Dot(bare:Cross(pole)), bare:Dot(pole))
			local was: number = st.knee or want
			local gap = (want - was + pi) % (2 * pi) - pi
			st.knee = was + clamp(gap * (1 - math.exp(-c.dt * 16)), -9 * c.dt, 9 * c.dt)
			pole = bare * math.cos(st.knee) + dir:Cross(bare) * sin(st.knee)
		end
		local clear = c.mark.clear :: ((Vector3) -> number)?
		if x.l.arm and clear then
			-- Рука не идёт сквозь ношу: локоть отводится вокруг линии от плеча к кисти, насколько нужно. clear: сколько от точки до ноши.
			local out, aside = math.sqrt(1 - cosine * cosine) * b.l1, dir:Cross(pole)
			local best, low = 0, math.huge
			for i = 0, 14 do
				local turn = (if i % 2 == 0 then 0.2 else -0.2) * math.ceil(i / 2)
				local elbow = dir * (cosine * b.l1) + (pole * math.cos(turn) + aside * sin(turn)) * out
				local cost = math.abs(turn) * 0.1
				for _, at in { elbow * 0.6, elbow, elbow:Lerp(dir * far, 0.35), elbow:Lerp(dir * far, 0.65) } do
					cost += math.max(0, -clear(root * (from + at)))
				end
				if cost < low then
					best, low = turn, cost
				end
			end
			st.swing = (st.swing or 0) + (best - (st.swing or 0)) * (1 - math.exp(-c.dt * 14))
			pole = pole * math.cos(st.swing) + aside * sin(st.swing)
		end
		local one = dir * (cosine * b.l1) + pole * (math.sqrt(1 - cosine * cosine) * b.l1)
		local two = dir * far - one
		local axis = pole:Cross(dir) * x.l.hinge
		st.bend, st.l1, st.l2 = from + one, b.l1, b.l2 -- где локоть: по нему ладонь ложится плашмя
		local r1 = frame(one.Unit, axis) * frame(b.v1.Unit, V3(1, 0, 0)):Inverse()
		local r2 = frame(two.Unit, axis) * frame(b.v2.Unit, V3(1, 0, 0)):Inverse()
		b.a.motor.C0 = b.a.motor.C0:Lerp(CFrame.new(b.a.at) * (base.Rotation:Inverse() * r1) * b.a.base.Rotation, w)
		b.b.motor.C0 = b.b.motor.C0:Lerp(CFrame.new(b.b.at) * ((r1 * b.a.turn):Inverse() * r2) * b.b.base.Rotation, w)
		if flat then
			local bend = (r2 * b.b.turn):Inverse() * flat * b.c.turn:Inverse()
			local around, angle = bend:ToAxisAngle()
			b.c.motor.C0 = b.c.motor.C0:Lerp(CFrame.new(b.c.at) * CFrame.fromAxisAngle(around, clamp(angle, -1.1, 1.1)) * b.c.base.Rotation, w)
		else
			b.c.motor.C0 = b.c.motor.C0:Lerp(b.c.base, w)
		end
	end
	-- Сустав не поворачивается быстрее, чем может рука.
	local fresh = c.mark.joints == nil
	local last: { [string]: CFrame } = c.mark.joints or {}
	c.mark.joints = last
	for name in LIMBS do
		local limb = all[name] :: any
		for i, part in { limb.a, limb.b :: any, limb.c } :: { any } do
			local motor, key = part.motor :: Motor6D, name .. i
			local now = motor.C0
			if not fresh then
				local _, angle = (last[key]:Inverse() * now):ToAxisAngle()
				local most = (c.mark.fast or FAST) * c.dt
				if math.abs(angle) > most then
					now = CFrame.new(now.Position) * last[key]:Lerp(now.Rotation, most / math.abs(angle))
					motor.C0 = now
				end
			end
			last[key] = now.Rotation
		end
	end
	d.root.CFrame = root
	return root
end

---------------------------------------------------------------------------
-- Живое тело
---------------------------------------------------------------------------
-- Каждый сустав догоняет позу пружиной: голова и руки запаздывают и проскакивают, а не едут по линейке. Плюс дыхание, чтобы поза не застывала.
-- hip, knee, arm, folds, wide, lean, neck, turn, twist, fall, hop
local STIFF = { 42, 42, 42, 42, 46, 46, 50, 50, 42, 42, 34, 26, 26, 38, 60, 60 }
local SWAY = { 0.02, 0.02, 0.03, 0.03, 0.04, 0.04, 0.05, 0.05, 0.03, 0.03, 0.03, 0.05, 0.07, 0.03, 0, 0 }
function Kit.live(c: Scene, pose: Film.Flat): Film.Flat
	local at: { number }, v: { number } = c.mark.pose1, c.mark.pose2
	if not at then
		at, v = table.clone(pose), table.create(16, 0)
		c.mark.pose1, c.mark.pose2 = at, v
	end
	local steps = math.ceil(math.min(c.dt, 0.1) * 120 - 1e-6)
	local h = math.min(c.dt, 0.1) / math.max(1, steps)
	for i = 1, 16 do
		local w = STIFF[i]
		local want = pose[i] + SWAY[i] * sin(c.t * (5 + i * 1.7) + i * 2.1)
		for _ = 1, steps do
			v[i] += (w * w * (want - at[i]) - 1.25 * w * v[i]) * h
			at[i] += v[i] * h
		end
	end
	return table.clone(at)
end
-- Тело отстаёт от рывка и догоняет. most: на сколько studs, дальше едет вместе.
function Kit.lag(c: Scene, name: string, goal: Vector3, stiff: number, most: number): Vector3
	local st = c.mark[name]
	if not st then
		st = { at = goal, v = Vector3.zero, goal = goal }
		c.mark[name] = st
	end
	local steps = math.ceil(math.min(c.dt, 0.1) * 120 - 1e-6)
	local h = math.min(c.dt, 0.1) / math.max(1, steps)
	for i = 1, steps do
		local to = (st.goal :: Vector3):Lerp(goal, i / steps)
		st.v += ((to - st.at) * stiff * stiff - st.v * 1.1 * stiff) * h
		st.at += st.v * h
		local off = st.at - to
		if off.Magnitude > most then
			st.at = to + off.Unit * most
		end
	end
	st.goal = goal
	return st.at
end
-- Свободный полёт: за span секунд из a в b, падая как положено.
Kit.G = 170
Kit.STANDS = 3.19 -- от середины тела до подошв, когда стоит прямо
function Kit.lob(a: Vector3, b: Vector3, s: number, span: number): Vector3
	return a:Lerp(b, s / span) + V3(0, 0.5 * Kit.G * s * (span - s), 0)
end
-- Удар: рывок и отдача в другую сторону, гаснет.
function Kit.shock(t: number, at: number, fade: number, wave: number): number
	local s = t - at
	return if s < 0 then 0 else math.min(1, s / 0.045) * exp(-fade * s) * cos(wave * math.max(0, s - 0.045))
end

---------------------------------------------------------------------------
-- На теле хранителя
---------------------------------------------------------------------------
-- Точка опоры: кость, место на ней в мерках роста 30 (их даёт tools/preview/surf.py) и куда смотрит поверхность, если там стоит стопа.
export type Spot = { node: string, at: Vector3, up: Vector3? }
function Kit.spot(node: string, x: number, y: number, z: number, up: Vector3?): Spot
	return { node = node, at = V3(x, y, z), up = up and up.Unit }
end
function Kit.where(c: Scene, s: Spot): Vector3
	return c.rig:node(s.node) * (s.at * c.K)
end
function Kit.grip(c: Scene, limb: string, s: Spot, o: any?)
	local h = if o then table.clone(o) else {}
	if s.up then
		h.up = c.rig:node(s.node):VectorToWorldSpace(s.up)
	end
	Kit.hold(c, limb, s :: any, Kit.where(c, s), h)
end
-- Друг лицом к хранителю у места на кости. calm: насколько он держится прямо, когда голова под ним мотается.
function Kit.mount(c: Scene, node: string, x: number, y: number, z: number, calm: number?): CFrame
	local at = on(c, node, x, y, z)
	return CFrame.new(at.Position) * at.Rotation:Lerp(c.stand.Rotation, calm or 0.5) * A(0, pi, 0)
end
-- Перелетает оттуда, где был, на новое место, падая как положено. wide: на сколько облетает вперёд, к саням. Второе значение: доля пути.
function Kit.hop(c: Scene, name: string, to: CFrame, s: number, span: number, wide: number?): (CFrame, number)
	local a = (c.mark[name] or c.at) :: CFrame
	c.mark[name] = a
	local u = clamp(s / span, 0, 1)
	local e, turn = ease(u), a.Rotation
	if turn.LookVector:Dot(to.LookVector) < 0 then -- разворот: через своё плечо, иначе на полпути он перекинулся бы за один кадр
		c.mark[name .. "turn"] = true
	end
	if c.mark[name .. "turn"] then
		turn *= A(0, pi * e, 0)
	end
	return CFrame.new(Kit.lob(a.Position, to.Position, u * span, span) + c.stand.LookVector * ((wide or 0) * c.K * sin(pi * u))) * turn:Lerp(to.Rotation, e), u
end
-- Кувырок в воздухе от того, как он был повёрнут: over вперёд-назад, turn вокруг себя.
function Kit.tumble(c: Scene, a: CFrame, over: number, turn: number): CFrame
	local r = c.stand.Rotation
	return r * A(over, 0, 0) * r:Inverse() * a.Rotation * A(0, turn, 0)
end
-- Удары кулаком: замах из позы, на касании кисть приходит точно в точку, и всё на миг встаёт.
function Kit.punches(c: Scene, q: number, beats: { number }, hold: Film.Flat, at: Spot, left: Spot?): Film.Flat
	for i, b in beats do
		local s = q - b
		if s > -0.055 and s < 0.09 then
			Kit.grip(c, "RH", at, { soft = 0.055 })
			if left then
				Kit.grip(c, "LH", left, { soft = 0.055 })
			end
		end
	end
	return Kit.punch(q, beats, hold)
end
-- Тело висит на точке pivot и качается само: рука дёрнула, оно отстало, рука встала, оно пролетело дальше. Возвращает, где его середина.
function Kit.pend(c: Scene, name: string, pivot: Vector3, len: number, drag: number): Vector3
	local st = c.mark[name]
	if not st then
		st = { p = c.at.Position, v = Vector3.zero, pivot = pivot }
		c.mark[name] = st
	end
	local dt = math.min(c.dt, 0.1)
	local steps = math.ceil(dt * 240 - 1e-6)
	local h = dt / math.max(1, steps)
	for i = 1, steps do
		local hook = (st.pivot :: Vector3):Lerp(pivot, i / steps)
		st.v = st.v * exp(-drag * h) - V3(0, 150 * h, 0)
		local was = st.p
		local to = was + st.v * h - hook
		st.p = hook + (if to.Magnitude > 1e-3 then to.Unit else V3(0, -1, 0)) * len
		st.v = (st.p - was) / h
	end
	st.pivot = pivot
	return st.p
end
-- Ладонь хранителя: куда смотрят пальцы и куда они сгибаются, от места, где он стоит (x вправо, y вверх, z вперёд, к саням).
function Kit.hand(c: Scene, fingers: Vector3, curl: Vector3): CFrame
	local z = -V3(fingers.X, fingers.Y, -fingers.Z).Unit
	local y = -V3(curl.X, curl.Y, -curl.Z)
	y = (y - z * y:Dot(z)).Unit
	return c.stand.Rotation * CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end

-- Кисть встаёт ровно так, как просили: сама она дальше предела не поворачивается, а у предела ещё и перескакивает на другую сторону.
function Kit.wrists(c: Scene)
	local rig = c.rig
	for side, clasp in rig.anim.clasp or {} do
		local node = (rig.nodes :: any)[rig.index[if side > 0 then "ArmR3" else "ArmL3"]]
		if clasp.wrist and node and clasp.k > 0 then
			node.rot = node.rot:Lerp((rig.nodes :: any)[node.parent].world.Rotation:Inverse() * clasp.at.Rotation, clasp.k):Orthonormalize()
			rig:place(rig.root :: CFrame)
		end
	end
end
-- Кисть в броске через плечо: пальцы продолжают руку, ладонь сначала вверх, потом назад. 
function Kit.toss(c: Scene, shoulder: string, at: Vector3): CFrame
	local v = c.stand:VectorToObjectSpace(at - c.rig:node(shoulder).Position).Unit
	return Kit.hand(c, V3(v.X, v.Y, -v.Z), V3(0, -v.Z, -v.Y))
end

return Kit
