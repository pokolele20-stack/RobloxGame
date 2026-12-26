--!strict
-- Друг прыгает на хранителя: общие инструменты сцены (Dive) и приёмов (DiveWays).
local Rig = require(script.Parent.Rig)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Ammo = require(script.Parent.Ammo)
local Man = require(script.Parent.SnowMan)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))

local Kit = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp

-- Сцена одного прыжка. q: секунд после удара, до него отрицательно. K: во сколько раз хранитель больше 30 studs.
export type Scene = {
	t: number, q: number, dt: number, rig: Rig.Rig, K: number, base: CFrame, stand: CFrame, face: CFrame, eye: CFrame,
	pal: Double.Double, at: CFrame, way: any, did: { [string]: boolean }, mark: { [string]: any }, place: (number, number, number) -> CFrame,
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

-- Голова на длинной шее берёт в зубы: сама смотрит по look, шея приводит зубы (точка teeth головы) к goal.
function Kit.bite(c: Scene, neck: { string }, head: string, teeth: Vector3, goal: Vector3, look: Vector3, k: number)
	if k <= 0.001 then
		return
	end
	local rig = c.rig
	local node = (rig.nodes :: any)[rig.index[head]]
	local up = (rig.nodes :: any)[rig.index[neck[#neck]]]
	local turn = node.world.Rotation:Lerp(CFrame.lookAt(Vector3.zero, look), k)
	-- Где должна быть сама голова, чтобы зубы пришли в цель.
	local mouth = (node.world * teeth):Lerp(goal, k)
	Kit.chain(rig, neck, up.world:PointToObjectSpace(node.world.Position), mouth - turn * teeth, 1)
	node.rot = (up.world.Rotation:Inverse() * turn):Orthonormalize()
	rig:place(rig.root :: CFrame)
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
	if i > 1 then
		local k = ease((c.q - part.from) / (part.soft or 0.14))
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

-- Куча, в которую падают: снег, песок или пепел мира. Отдаёт её цвет и чем красить комья.
function Kit.heap(land: CFrame, zone: number): ({ BasePart }, Color3, (BasePart) -> ())
	local soil = Zones.list[zone].side:Lerp(Color3.new(1, 1, 1), if zone > 6 then 0.3 else 0) -- на тёмной дороге тёмная куча не видна
	local function tint(part: BasePart)
		if zone > 1 then -- у снега своя картинка
			Ammo.paint(part, soil:Lerp(Color3.new(1, 1, 1), 0.12 * math.random()))
		end
	end
	local pile = {}
	for _, p in { { 0, 0, 9, 4.4 }, { -4.6, 1.5, 6.5, 2.8 }, { 4.4, 2.4, 7, 2.6 }, { 1.4, -4.4, 7.5, 2.6 }, { -2.6, 5, 5.5, 2 } } do
		local part = Man.lump(p[3], land)
		part.Size = V3(p[3], p[4], p[3] * 0.9)
		part.CFrame = land * CFrame.new(p[1], p[4] * 0.2, p[2]) * A(0, p[1] * 2, 0)
		tint(part)
		table.insert(pile, part)
	end
	return pile, if zone > 1 then soil else Color3.new(1, 1, 1), tint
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
Kit.CHEER = flat({ hip = { 0.1, -0.1 }, knee = { 0.15, 0.15 }, arm = { 2.85, 2.85 }, folds = { 0.2, 0.2 }, wide = { 0.45, 0.45 }, lean = -0.15, neck = 0.25 })

-- Машет всем, чем может.
function Kit.flail(t: number, k: number?): Film.Flat
	local w, e = t * 19, k or 1
	return flat({
		hip = { 0.6 + 0.85 * e * sin(w), 0.5 - 0.85 * e * sin(w) }, knee = { 0.9 + 0.5 * e * sin(w + 1), 0.9 - 0.5 * e * sin(w + 1) },
		arm = { 1.8 + 0.9 * e * sin(w * 0.9), 1.8 - 0.9 * e * sin(w * 0.9) }, folds = { 0.35 + 0.25 * sin(w), 0.35 - 0.25 * sin(w) }, wide = { 0.85, 0.85 }, lean = -0.15 + 0.12 * sin(w * 0.5), neck = 0.2,
	})
end
-- Торчит из кучи ногами вверх, ноги бьются и устают. q: секунд после падения.
function Kit.stuck(land: CFrame, q: number): (Film.Flat, CFrame)
	local tired = 1 - ease((q - 0.9) / 0.9)
	local w = q * 17
	local flop = exp(-7 * q)
	local pose = flat({
		hip = { 0.2 + 0.8 * tired * sin(w) + 0.9 * flop + 0.5 * (1 - tired), 0.15 - 0.8 * tired * sin(w) + 0.9 * flop - 0.25 * (1 - tired) }, knee = { 0.8 + 0.55 * tired * sin(w + 0.9), 0.8 - 0.55 * tired * sin(w + 0.9) + 0.5 * (1 - tired) },
		arm = { 2, 2 }, folds = { 0.9, 0.9 }, wide = { 0.95, 0.95 }, lean = 0.2 * flop, neck = -0.3,
	})
	return pose, land * CFrame.new(0, 2.8 - 0.7 * exp(-9 * q) * cos(17 * q), 0) * A(0.1 * sin(w * 0.5) * tired, 0.6, pi)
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

return Kit
