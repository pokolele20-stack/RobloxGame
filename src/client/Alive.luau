--!strict
-- Живой мир: всё, что двигается в заезде и лагере, кроме зверей и саней.
-- Порывы ветра едут вдоль дороги и гнут кроны, полотнища, фонари; сани и хранитель расталкивают их, пружины отпускают с колебанием.
-- Здесь же осколки разбитого, падающие деревья, полёт собранного в сани, огонь и летучая мелочь каждого мира.
-- Двигается только то, что рядом и перед камерой, части уходят в общий BulkMoveTo (Rig.flush). Узлы предметов делит tools/sculpt/split.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Balance = require(Shared:WaitForChild("Balance"))
local Leap = require(Shared:WaitForChild("Leap"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Env = require(script.Parent.Env)
local World = require(script.Parent.World)

local Models = ReplicatedStorage:WaitForChild("Models")
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local noise, sin, clamp, exp, TAU = math.noise, math.sin, math.clamp, math.exp, 2 * math.pi
local ZERO, WHITE = Vector3.zero, Color3.new(1, 1, 1)
local HALF = Balance.TRACK_HALF

-- fx: сюда себя вписывает Fx, иначе модули требовали бы друг друга. home: сани в мире, к ним летит собранное.
-- duel: гонка вдвоём, мир дорожки не зависит от расстояния. Правее gap лежит дорожка соперника.
local Alive = { fx = nil :: any, home = nil :: CFrame?, duel = nil :: { mine: number, his: number, gap: number }? }
local clock = 0
local road: { d: number, dt: number, v: number, on: boolean } = { d = 0, dt = 0, v = 0, on = false }

local function zoneAt(p: Vector3): Zones.Zone
	local d = Path.near(p)
	local r = Alive.duel
	return Zones.list[if not r then Zones.indexAt(math.max(0, d)) elseif p.X - Track.curve(d) > r.gap / 2 then r.his else r.mine]
end

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function put(part: BasePart, at: CFrame)
	local i = #moveParts + 1
	moveParts[i], moveFrames[i] = part, at
end

local function between(a: number, b: number): number
	return a + math.random() * (b - a)
end

-- Запас предметов дороги: монеты, яйца, препятствия, осколки. Снятое не уничтожается, а ждёт под землёй и встаёт снова:
-- создание и удаление деталей на ходу останавливало кадр на телефоне. Каким предмет был вначале, помнит rest.
-- Под землю каждый уходит под своим местом: тысячи деталей в одной точке движок потом поднимает втрое дольше.
local DEEP = Vector3.new(0, 4000, 0)
local BURIED = CFrame.new(-DEEP)
type Rest = { part: BasePart, node: any, i: number, rel: CFrame, size: Vector3, color: Color3, clear: number, cast: boolean }
type Spare = { rig: Rig.Rig, key: string, rest: { Rest }, idle: boolean, since: number, swaying: boolean }
local spare: { [string]: { Spare } } = {}
local owner: { [Model]: Spare } = {}
local kept: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- декор TrackView: его запас там, здесь его только прячут
local busy: { [Model]: boolean } = {} -- декор, который сейчас падает
Alive.busy = busy

local function sink(model: Model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			put(part, part.CFrame - DEEP)
		end
	end
end
local function shelve(got: Spare)
	got.idle, got.since = true, os.clock()
	sink(got.rig.model)
	table.insert(spare[got.key], got)
end
local function build(id: string, height: number?, key: string): Spare
	local rig = Rig.new(id, height)
	local got: Spare = { rig = rig, key = key, rest = {}, idle = false, since = 0, swaying = false }
	for _, node in rig.nodes do
		for i, part in node.parts do
			table.insert(got.rest, { part = part, node = node, i = i, rel = node.rel[i], size = part.Size, color = part.Color, clear = part.Transparency, cast = part.CastShadow })
		end
	end
	owner[rig.model] = got
	return got
end
local function keyOf(id: string, height: number?): string
	local key = if height then `{id}:{height}` else id
	spare[key] = spare[key] or {}
	return key
end
function Alive.lend(id: string, height: number?): Rig.Rig
	local key = keyOf(id, height)
	local got = table.remove(spare[key])
	if not got then
		return build(id, height, key).rig
	end
	got.idle = false
	local rig = got.rig
	if rig.model.Parent ~= Rig.root then
		rig.model.Parent = Rig.root
	end
	for _, node in rig.nodes do
		node.rot = CFrame.identity
	end
	for _, r in got.rest do
		local part = r.part
		r.node.rel[r.i] = r.rel
		if part.Size ~= r.size then
			part.Size = r.size
		end
		if part.Color ~= r.color then
			part.Color = r.color
		end
		if part.Transparency ~= r.clear then
			part.Transparency = r.clear
		end
		if part.CastShadow ~= r.cast then
			part.CastShadow = r.cast
		end
		part.LocalTransparencyModifier = 0
	end
	return rig
end
-- Держит наготове count штук: то, что понадобится в миг удара, строится заранее. Отдаёт false, пока чего-то не хватает: за раз строится одна.
function Alive.ready(id: string, count: number): boolean
	local key = keyOf(id)
	if #spare[key] >= count then
		return true
	end
	shelve(build(id, nil, key))
	return #spare[key] >= count
end
function Alive.back(rig: Rig.Rig)
	local got = owner[rig.model]
	if not got then
		rig:destroy()
	elseif not got.idle then
		if got.swaying then
			got.swaying = false
			Alive.forget(rig.model)
		end
		shelve(got)
	end
end
function Alive.keep(model: Model)
	kept[model] = true
end
-- Модель больше не нужна: своя уходит в запас, декор прячется, прочее уничтожается.
function Alive.release(model: Model)
	local got = owner[model]
	if got then
		Alive.back(got.rig)
	elseif kept[model] then
		busy[model] = nil
		sink(model)
	else
		model:Destroy()
	end
end
-- Чего не брали полторы минуты, то осталось в пройденном мире: уходит по одному за кадр.
local function trim()
	local now = os.clock()
	for _, list in spare do
		local old = list[1]
		if old and now - old.since > 90 then
			table.remove(list, 1)
			owner[old.rig.model] = nil
			old.rig:destroy()
			return
		end
	end
end

-- Сила ветра около 0,1–1,5: ровный поток и порывы. Порыв это бугор шума, он бежит по дороге навстречу саням, поэтому деревья гнутся волной.
local WIND = Vector3.new(0.85, 0, 0.5)
local function gust(along: number, across: number): number
	return 0.3 + 0.3 * noise(clock * 0.37, along / 40) + 2 * math.max(0, noise((along + clock * 46) / 70, across / 120, clock * 0.05))
end

-- Как стоит на ветру каждый вид: hz собственная частота, z затухание, lean наклон ствола, node размах ветвей (радианы при ветре 1).
type Look = { hz: number, z: number, lean: number, node: number }
local LOOK: { [string]: Look } = {
	snow_a = { hz = 0.55, z = 0.1, lean = 0.03, node = 0.05 }, snow_b = { hz = 1, z = 0.12, lean = 0, node = 0.1 }, snow_c = { hz = 1.2, z = 0.15, lean = 0, node = 0.05 },
	pine_a = { hz = 0.48, z = 0.08, lean = 0.05, node = 0.1 }, pine_b = { hz = 0.85, z = 0.1, lean = 0, node = 0.13 }, pine_c = { hz = 1.3, z = 0.1, lean = 0, node = 0.07 },
	desert_a = { hz = 0.4, z = 0.07, lean = 0.06, node = 0.13 }, desert_b = { hz = 1.2, z = 0.14, lean = 0, node = 0.03 },
	candy_a = { hz = 0.8, z = 0.05, lean = 0.05, node = 0.07 }, candy_b = { hz = 1.7, z = 0.07, lean = 0, node = 0.06 },
	lava_b = { hz = 0.7, z = 0.12, lean = 0, node = 0.05 },
	shroom_a = { hz = 0.6, z = 0.07, lean = 0.03, node = 0.07 }, shroom_b = { hz = 0.7, z = 0.09, lean = 0, node = 0.05 }, shroom_c = { hz = 0.9, z = 0.08, lean = 0, node = 0.13 },
	space_b = { hz = 0.6, z = 0.08, lean = 0.03, node = 0.1 },
	crystal_c = { hz = 0.45, z = 0.1, lean = 0, node = 0.06 }, -- хрустальный лотос дышит лепестками
	bit = { hz = 1.6, z = 0.12, lean = 0, node = 0.14 }, side = { hz = 1.3, z = 0.12, lean = 0, node = 0.07 },
	sled_crystal = { hz = 0.9, z = 0.06, lean = 0.03, node = 0 }, -- сани на витрине стоят на полозьях и покачиваются
	gate = { hz = 0.6, z = 0.09, lean = 0, node = 0.03 }, arch = { hz = 0.55, z = 0.09, lean = 0, node = 0.05 }, big = { hz = 0.22, z = 0.12, lean = 0, node = 0.025 },
}
local CALM: Look = { hz = 0.9, z = 0.12, lean = 0, node = 0.05 }
local CHAIN = { Stack = true, Cloth = true, Drape = true } -- узел висит на предыдущем, остальные на теле

-- Устройство предмета: узлы с осями и частями. Считается один раз на вид.
type Bone = { kind: string, n: number, up: number?, pivot: Vector3, parts: { [string]: CFrame }, mid: Vector3, seed: number }
type Shape = { look: Look, bones: { Bone }, body: { [string]: CFrame }, probe: string, size: number, big: boolean }
local shapes: { [string]: Shape | false } = {}

local function shape(id: string): Shape | false
	local known = shapes[id]
	if known ~= nil then
		return known
	end
	local source = Models:FindFirstChild(id)
	local out: Shape = { look = LOOK[id] or LOOK[string.match(id, "_(%a+)%d?$") or ""] or CALM, bones = {}, body = {}, probe = "", size = 1, big = string.find(id, "_big") ~= nil or string.find(id, "_gate") ~= nil }
	if source then
		local index: { [string]: number } = {}
		local names = {}
		for name in source:GetAttributes() do
			if string.sub(name, 1, 2) == "P_" and name ~= "P_Body" and not string.find(name, "^P_Bit") then
				table.insert(names, string.sub(name, 3))
			end
		end
		table.sort(names)
		for i, name in names do
			local kind, tag, n = string.match(name, "^(%u%l+)(%u?)%l*(%d*)$")
			local number = tonumber(n) or 1
			index[name] = i
			out.bones[i] = { kind = kind or name, n = number, up = if CHAIN[kind or ""] then index[`{kind}{tag}{number - 1}`] else nil, pivot = source:GetAttribute("P_" .. name) :: Vector3, parts = {}, mid = ZERO, seed = i * 7.31 + #id }
		end
		for _, part in source:GetChildren() do
			if part:IsA("BasePart") then
				local i = index[string.match(part.Name, "^(%w-)__") or ""]
				if i then
					local bone = out.bones[i]
					bone.parts[part.Name] = part.CFrame - bone.pivot
					bone.mid = part.Position - bone.pivot
				else
					out.body[part.Name] = part.CFrame
				end
				out.probe, out.size = part.Name, part.Size.Y
			end
		end
	end
	local live = #out.bones > 0 or out.look.lean > 0
	shapes[id] = if live then out else false
	return shapes[id]
end

type Node = { lit: number?, move: (any, any, Vector3, Vector3, number) -> ...any, n: number, up: Node?, off: CFrame, parts: { BasePart }, rel: { CFrame }, size: { Vector3 }, mid: Vector3, seed: number, w: number, z: number, p: Vector3, v: Vector3, world: CFrame }
type Live = {
	id: string, at: CFrame, k: number, look: Look, big: boolean, nodes: { Node }, parts: { BasePart }, rel: { CFrame }, w: number, z: number, p: Vector3, v: Vector3,
	d: number, x: number, wind: Vector3, out: Vector3, fore: Vector3, flow: number, on: number, fire: { { part: BasePart, color: Color3, hot: boolean } }, light: PointLight?, bent: number?,
	hub: Vector3?, -- вокруг чего ходят мелкие осколки кристаллов
}
-- span: за сколько до предмета он оживает (крупное видно раньше), wait: время с его прошлого шага.
type Prop = { model: Model, d: number, x: number, pos: Vector3, reach: number, span: number, wait: number, live: Live? }
local props: { Prop }, camp: { Prop } = {}, {}
local pushes: { { d: number, x: number, reach: number, power: number } } = {}

-- Пружина: тянется к цели и проскакивает её тем дольше, чем меньше z.
local function spring(n: any, to: Vector3, dt: number): Vector3
	local w = math.min(n.w, 1 / dt) -- на редких кадрах жёсткая пружина пошла бы вразнос
	n.v += ((to - n.p) * (w * w) - n.v * (2 * n.z * w)) * dt
	n.p += n.v * dt
	return n.p
end
-- Наклон в сторону вектора: x и z куда, y поворот вокруг себя.
local function lean(p: Vector3): CFrame
	return CFrame.fromEulerAnglesXYZ(p.Z, p.Y, -p.X)
end

local MOVE: { [string]: (n: Node, a: Live, wind: Vector3, push: Vector3, dt: number) -> ...any } = {} -- отдаёт поворот узла и, если тянется, растяжение
-- Ветвь: своё дрожание, отстаёт от ствола, сильнее всего гнётся, когда мимо проносятся сани.
function MOVE.Sway(n, a, wind, push, dt)
	local flutter = noise(clock * 1.9, n.seed)
	local k = a.look.node
	return lean(spring(n, (wind * (0.8 + flutter) + push * 2.4 + Vector3.yAxis * (flutter * 0.8)) * k - a.v * 0.16, dt))
end
function MOVE.Stack(n, a, wind, push, dt)
	return lean(spring(n, wind * (a.look.node * (0.5 + 0.5 * noise(clock * 1.4 - n.n * 0.5, n.seed))) + push * (a.look.node * 0.9) - a.v * 0.05, dt))
end
-- Полотнище: волна бежит от древка к краю и растёт, без ветра край обвисает.
function MOVE.Cloth(n, a, wind, push, dt)
	local g = math.min(1.3, wind.Magnitude + push.Magnitude)
	local yaw = sin(a.flow - n.n * 1.1) * (0.07 + 0.07 * n.n) * (0.3 + g) + (if n.n == 1 then 0.5 * noise(clock * 0.5, n.seed) else 0)
	return CFrame.fromEulerAnglesYXZ(0, yaw * a.on, -a.on * math.sign(n.mid.X) * 0.13 * math.max(0, 1 - g))
end
function MOVE.Drape(n, a, wind, push, dt)
	local g = math.min(1.3, wind.Magnitude + push.Magnitude)
	return CFrame.fromEulerAnglesYXZ(a.on * sin(a.flow * 0.8 - n.n * 0.9) * (0.02 + 0.035 * n.n) * (0.3 + g) + a.on * (wind.Z + push.Z) * 0.07, a.on * sin(a.flow * 0.5 - n.n) * 0.02 * n.n, 0)
end
-- Подвес: тяжёлый маятник, качается долго. Повёрнут вниз, поэтому наклон обратный.
function MOVE.Lamp(n, a, wind, push, dt)
	return lean(spring(n, wind * -0.13 - push * 0.55 + Vector3.new(0, 0.12 * noise(clock * 0.4, n.seed), 0), dt))
end
function MOVE.Swag(n, a, wind, push, dt)
	return CFrame.fromEulerAnglesXYZ(spring(n, wind * -0.16 - push * 0.5, dt).Z, 0, 0)
end
function MOVE.Flag(n, a, wind, push, dt)
	return CFrame.Angles(0, a.on * (0.5 * sin(a.flow * 0.5 + n.seed) + 0.6 * noise(clock * 0.3, n.seed)), 0)
end
-- Сам по себе: плывёт вверх-вниз и крутится. Большое только покачивается, иначе повернётся изнанкой. Мелкие осколки кристаллов ходят хороводом вокруг главного.
function MOVE.Float(n, a, wind, push, dt)
	local s = clock * (0.9 + 0.35 * sin(n.seed)) + n.seed
	if a.hub then
		if n.n == 1 then
			return CFrame.new(spring(n, push * 3, dt) + Vector3.new(0, a.on * a.k * (0.5 + 0.9 * sin(s)), 0)) * CFrame.fromEulerAnglesYXZ(0.1 * a.on * sin(s * 0.7), s * 0.45 * a.on, 0.1 * a.on * sin(s * 0.9 + 1))
		end
		local arm = n.off.Position - a.hub
		local round = CFrame.Angles(0, a.on * (clock * 0.55 + 2.2 * push.Magnitude), 0):VectorToWorldSpace(arm)
		return CFrame.new(round - arm + Vector3.new(0, a.on * a.k * (1.4 + 0.8 * sin(s * 1.3)), 0)) * CFrame.Angles(0.4 * sin(s), s * 1.4, 0)
	end
	local turn = if a.big then 0.35 * sin(s * 0.6) else s * (if n.n % 2 == 0 then 0.5 else -0.4)
	local tilt = if a.big then 0.05 else 0.12
	return CFrame.new(spring(n, push * 3, dt) + Vector3.new(0, 0.5 * a.on * (if a.big then 3 else 1) * sin(s), 0)) * CFrame.fromEulerAnglesYXZ(tilt * a.on * sin(s * 0.7), turn * a.on, tilt * a.on * sin(s * 0.9 + 1))
end
function MOVE.Puff(n, a, wind, push, dt)
	local s = clock * 0.3 + n.seed
	return CFrame.new(1.6 * a.on * sin(s), 2.2 * a.on * sin(s * 0.8 + 1), 0) * CFrame.Angles(0.25 * a.on * sin(s * 0.6), s * (if n.n % 2 == 0 then 0.35 else -0.3) * a.on, 0.2 * a.on * sin(s * 0.7))
end
-- Голова следит за санями (в лагере за камерой), а когда рядом никого, лениво оглядывается.
function MOVE.Look(n, a, wind, push, dt)
	local eye = if road.on and Alive.home then Alive.home.Position else Env.camera().CFrame.Position
	local to = a.at:PointToObjectSpace(eye) - n.off.Position
	local far = to.Magnitude
	local near = clamp(1.4 - far / 170, 0, 1)
	local flip = if to.Z > 0 then -1 else 1 -- у ворот морды с обеих сторон
	local yaw = clamp(math.atan2(-to.X * flip, math.abs(to.Z)), -0.42, 0.42) * near + 0.3 * (1 - near) * noise(clock * 0.21, n.seed) * 2
	local pitch = clamp(math.atan2(to.Y, math.max(20, math.abs(to.Z))), -0.38, 0.2) * near * flip + 0.03 * sin(clock * 1.3 + n.seed)
	local p = spring(n, Vector3.new(pitch + push.Z * 0.1, yaw, 0.22 * noise(clock * 0.27, n.seed, 3) + push.X * 0.1), dt)
	return CFrame.fromEulerAnglesYXZ(p.X, p.Y, p.Z)
end
-- Щит, стрелка, солнце на воротах: держится на гвозде и покачивается.
function MOVE.Rock(n, a, wind, push, dt)
	return lean(spring(n, Vector3.new(0.05 * wind.X + 0.25 * push.Magnitude, 0.14 * noise(clock * 0.6, n.seed) + 0.12 * wind.Z, 0), dt))
end
-- Ухо: лежит спокойно, изредка дёргается, на порыве прижимается.
function MOVE.Ear(n, a, wind, push, dt)
	local flick = math.max(0, noise(clock * 0.9, n.seed) - 0.3) * 1.6
	return lean(spring(n, Vector3.new(0, 0, push.Magnitude * 0.35 + flick * sin(clock * 34)), dt))
end
-- Глаз хамелеона: сам по себе перескакивает с места на место.
function MOVE.Eye(n, a, wind, push, dt)
	local tick = math.floor(clock * 0.8 + n.seed)
	return CFrame.fromEulerAnglesYXZ(spring(n, Vector3.new(noise(tick * 3.7, n.seed) * 0.7, noise(tick * 5.1, n.seed) * 1.1, 0), dt).X, n.p.Y, 0)
end
-- Крыло машет вверх-вниз вокруг своего корня. Снеговик машет рукой саням, кит плывёт медленно.
local FLAP: { [string]: { number } } = { snow_c = { 1.5, 0.4 }, space_big = { 0.13, 0.16 } }
function MOVE.Wing(n, a, wind, push, dt)
	local f = FLAP[a.id] or { 2.4, 0.5 }
	local power = if a.id == "snow_c" then (if n.n == 1 then clamp(0.6 + 2 * noise(clock * 0.3, n.seed), 0, 1) else 0.12) else 1
	local side = Vector3.new(n.mid.X, 0, n.mid.Z)
	return CFrame.fromAxisAngle(side:Cross(Vector3.yAxis).Unit, f[2] * power * a.on * sin(clock * f[1] * TAU + 0.5 * sin(clock * f[1] * TAU)))
end
function MOVE.Spin(n, a, wind, push, dt)
	return CFrame.Angles(0, 0, clock * 0.8)
end
function MOVE.Tail(n, a, wind, push, dt)
	return CFrame.Angles(0, 0, 0.14 * a.on * sin(clock * 0.82 - 1.2))
end
-- Язык огня: тянется и сжимается от низа, всегда разный.
function MOVE.Flame(n, a, wind, push, dt)
	local s = clock * 3.1 + n.seed
	local up = 1 + 0.55 * noise(s, n.seed) + 0.25 * noise(s * 2.7, n.seed, 5)
	return lean(Vector3.new(0.16 * noise(s * 0.8, 9) + 0.1 * wind.X, 0.5 * noise(s * 0.3, 4), 0.16 * noise(s * 0.8, 2) + 0.1 * wind.Z)), Vector3.new(1.18 - 0.18 * up, up, 1.18 - 0.18 * up)
end
-- Искра: вылетает из огня, вьётся и гаснет.
function MOVE.Ember(n, a, wind, push, dt)
	local u = (clock * (0.5 + 0.07 * n.n) + n.seed) % 1
	local h = 7 * a.k * u ^ 0.8
	return CFrame.new(-n.off.Position * Vector3.new(0.7, 0, 0.7) + Vector3.new(sin(clock * 3 + n.seed) * u * 1.4 + wind.X * u * 2, h - n.off.Position.Y * 0.6, sin(clock * 2.3 + n.seed * 2) * u * 1.4)) * CFrame.Angles(clock * 4, clock * 3, 0), Vector3.one * (1.5 * (1 - u) ^ 0.7 + 0.01)
end
-- Огоньки ускорителя бегут вперёд.
local DIM, LIT = hex("1F6F9A"), hex("D8FFFF")
local SLEEP, WAKE = hex("3FA9BE"), hex("C9FFF8")
function MOVE.Run(n, a, wind, push, dt)
	local b = math.max(0, sin(clock * 9 - (3 - n.n) * -1.1)) ^ 3
	for _, part in n.parts do
		part.Color = DIM:Lerp(LIT, b)
	end
	return nil
end
-- Свет поднимается по рёбрам кристалла к верхушке. Когда мимо проносятся сани, друза вспыхивает вся.
function MOVE.Glint(n, a, wind, push, dt)
	local b = math.min(1, math.max(0, sin(clock * 2.1 - n.n * 0.85 + a.flow * 0.02 + a.d * 0.05)) ^ 5 + 0.7 * push.Magnitude)
	b = math.floor(b * 16) / 16 -- почти всё время грань спит, незачем писать ей один и тот же цвет
	if b ~= n.lit then
		n.lit = b
		for _, part in n.parts do
			part.Color = SLEEP:Lerp(WAKE, b)
		end
	end
	return nil
end

local HANG = { Lamp = { 1.05, 0.035 }, Swag = { 1.3, 0.06 }, Look = { 0.75, 0.55 }, Rock = { 0.9, 0.07 }, Ear = { 5, 0.35 }, Eye = { 3.5, 0.75 }, Float = { 0.5, 0.2 } }

local function wake(prop: Prop): Live
	local model = prop.model
	local s = shape(model.Name) :: Shape
	local found: { [string]: BasePart } = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			found[part.Name] = part
		end
	end
	local probe = found[s.probe]
	local k = if probe then probe.Size.Y / s.size else 1
	local at = model.WorldPivot
	local slow = 1 / math.sqrt(math.max(0.6, k)) -- крупное качается медленнее
	local look = s.look
	local way = Path.frame(prop.d)
	local a: Live = {
		id = model.Name, at = at, k = k, look = look, big = s.big, nodes = {}, parts = {}, rel = {}, w = look.hz * TAU * slow, z = look.z, p = ZERO, v = ZERO, d = prop.d, x = prop.x,
		wind = at:VectorToObjectSpace(WIND), out = at:VectorToObjectSpace(way.RightVector * math.sign(prop.x)), fore = at:VectorToObjectSpace(way.LookVector), flow = prop.pos.X + prop.pos.Z * 0.3, on = 0, fire = {},
	}
	if string.sub(a.id, 1, 8) == "crystal_" and not s.big then
		for _, bone in s.bones do
			a.hub = if bone.kind == "Float" and bone.n == 1 then bone.pivot * k else a.hub
		end
	end
	if look.lean > 0 then
		for name, rel in s.body do
			if found[name] then
				table.insert(a.parts, found[name])
				table.insert(a.rel, CFrame.new(rel.Position * k) * rel.Rotation)
			end
		end
	end
	for i, bone in s.bones do
		local up = if bone.up then a.nodes[bone.up] else nil
		local hang = HANG[bone.kind]
		local node: Node = {
			move = MOVE[bone.kind] or MOVE.Sway, n = bone.n, up = up, off = CFrame.new((bone.pivot - (if bone.up then s.bones[bone.up].pivot else ZERO)) * k), parts = {}, rel = {}, size = {}, mid = bone.mid, seed = bone.seed + prop.pos.X * 0.13 + prop.pos.Z * 0.07,
			w = (if hang then hang[1] else look.hz * (1.5 + 0.4 * sin(bone.seed))) * TAU * slow, z = if hang then hang[2] else look.z, p = ZERO, v = ZERO, world = CFrame.identity,
		}
		for name, rel in bone.parts do
			local part = found[name]
			if part then
				table.insert(node.parts, part)
				table.insert(node.rel, CFrame.new(rel.Position * k) * rel.Rotation)
				table.insert(node.size, part.Size)
			end
		end
		a.nodes[i] = node
	end
	for name, part in found do
		local glow = string.match(name, "__Glow(%a*)$")
		if glow and not string.find(name, "^Run") and not string.find(name, "^Glint") then
			-- Высокие языки костра красные, своего цвета им в палитре набора не хватило.
			table.insert(a.fire, { part = part, color = if string.find(name, "^FlameR") then hex("FF5420") else part.Color, hot = glow == "" or glow == "Warm" or glow == "Hot" or glow == "Fire" or glow == "Red" })
		end
	end
	if a.id == "campfire" then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Shadows = hex("FFA24D"), 34, false
		light.Parent = found["FlameR1__GlowFire"]
		a.light = light
	end
	return a
end

local tick = 0
local function step(a: Live, dt: number, near: boolean)
	a.on = math.min(1, a.on + dt * 1.5)
	local g = gust(a.d, a.x)
	local wind, push = a.wind * g, ZERO
	for _, q in pushes do
		local far = math.abs(a.d - q.d) / q.reach
		if far < 1 then
			local side = 1 - clamp((math.abs(a.x - q.x) - 24) / 80, 0, 0.85)
			push += (a.out + a.fore * 0.6) * (q.power * side * (1 - far * far) ^ 2)
		end
	end
	if Alive.gale ~= 0 then
		push += a.out * (math.sign(a.x) * Alive.gale * (1 + 0.3 * sin(clock * 9 + a.d * 0.08))) -- порыв поперёк дороги гнёт обе обочины в одну сторону
	end
	local gale = if a.big then Alive.gale * 0.4 else Alive.gale
	push /= 1 + push.Magnitude / 2 -- сани и хранитель вместе не должны положить всё на землю
	a.flow += dt * (4 + 5 * g + 6 * push.Magnitude)
	local base = a.at
	-- Сильный боковой ветер кладёт предмет целиком, потом он качается обратно, пока не затихнет.
	local bent = if gale ~= 0 then 5 else math.max(0, (a.bent or 0) - dt)
	a.bent = bent
	if gale ~= 0 then
		a.w = math.max(a.w, if a.big then 3.5 else 7)
	end
	if a.look.lean > 0 or bent > 0 then
		local bend = a.out * (math.sign(a.x) * gale * 0.15 * (1 + 0.25 * sin(clock * 8 + a.d * 0.1)))
		base *= lean(spring(a, wind * a.look.lean + push * (a.look.lean * 3) + bend, dt))
		for i, part in a.parts do
			put(part, base * a.rel[i])
		end
	end
	for _, n in a.nodes do
		local by, scale = n.move(n, a, wind, push, dt)
		if by and (not scale or not near or (tick + n.n) % 2 == 0) then -- менять размер дорого: огню хватает каждого второго кадра
			local world = (if n.up then n.up.world else base) * n.off * by
			n.world = world
			for i, part in n.parts do
				local rel = n.rel[i]
				if scale then
					part.Size = n.size[i] * scale
					rel = CFrame.new(rel.Position * scale) * rel.Rotation
				end
				put(part, world * rel)
			end
		end
	end
	-- Огонь за окнами, в фонарях и трещинах подрагивает, холодный свет медленно дышит.
	for i, f in a.fire do
		if not near or (tick + i) % 3 > 0 then
			continue
		end
		f.part.Color = f.color:Lerp(Color3.new(0.12, 0.03, 0.05), if f.hot then clamp(0.08 + 0.26 * noise(clock * 2.4 + i, a.d), 0, 0.22) else 0.14 + 0.12 * sin(clock * 1.3 + i + a.d))
	end
	if a.light then
		a.light.Brightness = a.on * (1.5 + 1.1 * noise(clock * 4.3, 3) + 0.5 * noise(clock * 11, 7))
	end
end

-- Берёт предмет под присмотр. d и x: место на трассе, без них предмет лагерный.
function Alive.add(model: Model, d: number?, x: number?)
	if not shape(model.Name) then
		return
	end
	local pos = model.WorldPivot.Position
	local reach = (model:GetAttribute("Size") :: Vector3).Magnitude / 2
	if owner[model] then
		owner[model].swaying = true
	end
	table.insert(if d then props else camp, { model = model, d = d or Path.near(pos), x = x or pos.X, pos = pos, reach = reach, span = 45 + math.max(math.min(reach * 6, 100), reach * 2.5), wait = 0, live = nil })
end

-- Кто-то большой проносится по дороге: reach докуда достаёт, power насколько гнёт.
Alive.dusk = 0 -- на сколько погашены столбы света над яйцами: 1 совсем. В сцене открытия ворот они перекрывали бы хозяина
Alive.gale = 0 -- ветер поперёк дороги: минус дует влево. Кто дует, ставит его каждый кадр.
function Alive.push(d: number, x: number, reach: number, power: number)
	table.insert(pushes, { d = d + Path.fore, x = x + Path.lane, reach = reach, power = power })
end

function Alive.clear()
	Alive.gale = 0
	table.clear(props)
	Alive.home = nil
end

local function walk(list: { Prop }, dt: number)
	local camera = Env.camera()
	local cam, view = camera.CFrame, Env.view()
	local eye, ahead, right = cam.Position, cam.LookVector, cam.RightVector
	local wide = math.tan(math.rad(camera.FieldOfView) / 2) * math.max(1, view.X / math.max(1, view.Y)) -- за краем кадра предмет стоит
	local running = list == props
	tick += 1
	for i = #list, 1, -1 do
		local p = list[i]
		if running and p.d < road.d - 90 then
			list[i] = list[#list]
			list[#list] = nil
			continue
		elseif running and p.d > road.d + p.span then
			continue
		end
		local to = p.pos - eye
		local deep = to:Dot(ahead)
		if deep < -p.reach - 4 or math.abs(to:Dot(right)) > math.max(0, deep) * wide + p.reach * 1.5 or not running and deep > p.span then
			continue
		end
		local box = p.model.Parent -- занятая площадка убрана из мира вместе с деревьями
		if box and box.Parent then
			p.wait += dt
			-- Дальние шагают через кадр, самые дальние через два и три: их качание мелкое, разницы не видно. На ходу всё ещё и проносится мимо.
			local near = deep < (if running then 45 else 60)
			if near or (tick + i) % (if deep < 90 then 2 elseif deep < 150 then 3 else 4) == 0 then
				p.live = p.live or wake(p)
				step(p.live :: Live, p.wait, near)
				p.wait = 0
			end
		end
	end
end

-- Осколки: летят, бьются о дорогу, скользят и гаснут. holder уничтожается вместе с последним куском.
-- thin: самая тонкая ось куска, на неё он ложится, flat: половина толщины по ней.
-- dim: насколько растаял у камеры, pin: на чём висит обрывок верёвки.
type Loose = { parts: { BasePart }, rel: { CFrame }, at: CFrame, v: Vector3, w: Vector3, r: number, thin: Vector3, flat: number, age: number, life: number, holder: Instance, dim: number, pin: Vector3?, chip: string?, fade: number? }
local loose: { Loose } = {}
-- Далеко за спиной камеры: хранитель крушит всё подряд, но этого никто не видит.
local function behind(p: Vector3): boolean
	local cam = Env.camera().CFrame
	return (p - cam.Position):Dot(cam.LookVector) < -20
end
-- Кусок у самой камеры закрыл бы сани и дорогу, поэтому подлетая он тает: крупный раньше, мелкий позже. 1: не виден.
local function close(p: Vector3, r: number): number
	local cam = Env.camera().CFrame
	local far = clamp(10 + 5 * r, 12, 28)
	return clamp(2 - 2 * (p - cam.Position):Dot(cam.LookVector) / far, 0, 1)
end

local function floorAt(p: Vector3): number
	if p.Z > Path.START_Z then
		return 0.3
	end
	local cx, cy = Path.curve(Path.near(p))
	local off = Path.off(p)
	return if off < HALF + 4 or Alive.duel and math.abs(p.X - cx - Alive.duel.gap) < HALF + 4 then cy else cy - 2.4
end

-- Осколки мира не создаются на каждый удар: отлетевший уходит под землю и ждёт следующего.
local idle: { [string]: { BasePart } } = {}

local function fling(parts: { BasePart }, at: CFrame, v: Vector3, r: number, life: number, holder: Instance, pin: Vector3?)
	local rel = {}
	local main = parts[1]
	for i, part in parts do
		rel[i] = at:ToObjectSpace(part.CFrame)
		part.CastShadow = false
		if part.Size.Magnitude > main.Size.Magnitude then
			main = part
		end
	end
	local size = main.Size
	local least = math.min(size.X, size.Y, size.Z)
	local axis = if least == size.X then Vector3.xAxis elseif least == size.Y then Vector3.yAxis else Vector3.zAxis
	table.insert(loose, { parts = parts, rel = rel, at = at, v = v, w = Vector3.new(between(-1, 1), between(-1, 1), between(-1, 1)) * clamp(18 / r, 5, 16), r = r, thin = at:VectorToObjectSpace(main.CFrame:VectorToWorldSpace(axis)), flat = least / 2, age = 0, life = life, holder = holder, dim = 0, pin = pin })
end

local function tumble(dt: number)
	for i = #loose, 1, -1 do
		local s = loose[i]
		s.age += dt
		local left = s.life - s.age
		if left <= 0 then
			if s.chip then
				put(s.parts[1], s.at - DEEP)
				table.insert(idle[s.chip], s.parts[1])
			else
				Alive.release(s.holder :: Model)
			end
			loose[i] = loose[#loose]
			loose[#loose] = nil
			continue
		elseif behind(s.at.Position) then
			continue
		end
		local dim = close(s.at.Position, s.r)
		if dim ~= s.dim then
			s.dim = dim
			for _, part in s.parts do
				part.LocalTransparencyModifier = dim
			end
		end
		s.v -= Vector3.new(0, if s.pin then 0 else 150 * dt, 0)
		local p = s.at.Position + s.v * dt
		local up = s.at:VectorToWorldSpace(s.thin)
		up = if up.Y < 0 then -up else up
		local floor = floorAt(p) + s.flat + (s.r * 0.8 - s.flat) * math.sqrt(math.max(0, 1 - up.Y * up.Y))
		if p.Y < floor and s.v.Y < 0 then
			p = Vector3.new(p.X, floor, p.Z)
			local hit = -s.v.Y
			if hit > 14 then
				s.v = Vector3.new(s.v.X * 0.75, hit * 0.4, s.v.Z * 0.75)
				s.w *= 0.75
			else
				-- Почти остановился: ложится плашмя, а не застывает на углу.
				s.v = Vector3.new(s.v.X, 0, s.v.Z) * exp(-dt * 5)
				s.w = s.w * exp(-dt * 9) + up:Cross(Vector3.yAxis) * (60 * dt)
			end
		end
		s.at = if s.pin then CFrame.new(s.pin) * CFrame.Angles(0, 0, 0.5 * s.v.X * sin(s.age * 11)) else CFrame.new(p) * CFrame.fromEulerAnglesXYZ(s.w.X * dt, s.w.Y * dt, s.w.Z * dt) * s.at.Rotation
		for k, part in s.parts do
			put(part, s.at * s.rel[k])
			if left < (s.fade or 0.4) then
				part.Transparency = 1 - left / (s.fade or 0.4)
			end
		end
	end
end

-- Поимка: крупное, что ещё летит от удара, закрыло бы её. Гаснет за 0,15 с.
function Alive.hush()
	for _, s in loose do
		if not s.chip and s.life - s.age > 0.15 then
			s.life, s.fade = s.age + 0.15, 0.15
		end
	end
end

-- Мелкая крошка мира: ледяные иглы, щепа с листьями, грани кристалла, плитка и песок, драже, угли, мякоть, звёздная пыль.
type Chip = { shape: string, size: Vector3, color: string, neon: boolean? }
local V = Vector3.new
local CHIP: { [string]: { Chip } } = {
	snow = { { shape = "CornerWedge", size = V(1.3, 1.8, 1.2), color = "8FD0FF" }, { shape = "CornerWedge", size = V(0.9, 1.3, 1), color = "4E9BE8" }, { shape = "Ball", size = V(1.2, 1.2, 1.2), color = "F4FAFF" } },
	pine = { { shape = "Wedge", size = V(0.4, 0.5, 1.6), color = "C58A4E" }, { shape = "Wedge", size = V(0.5, 0.35, 1.1), color = "7A4B2E" }, { shape = "Wedge", size = V(1.2, 0.12, 1), color = "5FBF3F" } },
	crystal = { { shape = "CornerWedge", size = V(0.8, 2.6, 0.8), color = "FF8AF0" }, { shape = "CornerWedge", size = V(0.7, 1.7, 0.7), color = "4FD3CF" }, { shape = "CornerWedge", size = V(0.5, 1.2, 0.5), color = "9CF7F2", neon = true } },
	desert = { { shape = "Block", size = V(1.3, 0.8, 1.1), color = "E0B070" }, { shape = "Wedge", size = V(0.9, 1.1, 1), color = "B8743C" }, { shape = "Block", size = V(0.6, 0.25, 0.8), color = "3FC9C0" } },
	candy = { { shape = "Ball", size = V(1.2, 1.2, 1.2), color = "FF5C8A" }, { shape = "Cylinder", size = V(0.5, 1.3, 1.3), color = "FFF3E0" }, { shape = "Ball", size = V(0.8, 0.8, 0.8), color = "5FE0B8" } },
	lava = { { shape = "Block", size = V(1.2, 0.9, 1), color = "3A3348" }, { shape = "Wedge", size = V(0.7, 1, 0.9), color = "5A4A5E" }, { shape = "Block", size = V(0.6, 0.6, 0.6), color = "FF7A1F", neon = true } },
	shroom = { { shape = "Ball", size = V(1.3, 0.9, 1.3), color = "FFF1E0" }, { shape = "Wedge", size = V(1.1, 0.6, 1.2), color = "D8455C" }, { shape = "Ball", size = V(0.5, 0.5, 0.5), color = "8CFFC8", neon = true } },
	space = { { shape = "CornerWedge", size = V(1, 1.4, 1), color = "7D6BC8" }, { shape = "Wedge", size = V(0.9, 0.6, 1.2), color = "3D3570" }, { shape = "CornerWedge", size = V(0.5, 0.9, 0.5), color = "FFE98A", neon = true } },
}
local function pile(kind: string): { BasePart }
	local list = idle[kind] or {}
	idle[kind] = list
	return list
end
local function crumb(kind: string): BasePart
	local corner = kind == "CornerWedge" or kind == "Wedge"
	local part: any = Instance.new(if corner then kind .. "Part" else "Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if not corner then
		part.Shape = (Enum.PartType :: any)[kind]
	end
	part.CFrame = BURIED
	part.Parent = Rig.root
	return part
end
-- Крошка мира на первый удар готова заранее. По одной за вызов, false: ещё не вся.
function Alive.grit(zone: string): boolean
	for _, chip in CHIP[zone] or CHIP.snow do
		local list = pile(chip.shape)
		if #list < 20 then
			table.insert(list, crumb(chip.shape))
			return false
		end
	end
	return true
end
-- long: разлёт вдоль дороги, для вала крошка крупнее.
function Alive.chips(at: CFrame, forward: Vector3, count: number, long: number?)
	if behind(at.Position) then
		return
	end
	local list = CHIP[zoneAt(at.Position).id] or CHIP.snow
	for i = 1, count do
		local chip = list[i % #list + 1]
		local part: any = table.remove(pile(chip.shape)) or crumb(chip.shape)
		part.Transparency, part.LocalTransparencyModifier = 0, 0
		local k = (0.6 + 0.9 * math.random() ^ 2) * (if long then 2 else 1)
		part.Material = if chip.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Size, part.Color = chip.size * k, hex(chip.color)
		part.CFrame = at * CFrame.new(between(-3.5, 3.5), between(0, 4), between(-1, 1) * (long or 2)) * CFrame.Angles(math.random() * TAU, math.random() * TAU, 0)
		fling({ part }, part.CFrame, forward * between(0.1, 0.4) + V(between(-46, 46), between(28, 78), between(-8, 8)), chip.size.Magnitude * k * 0.35, between(0.9, 1.4), part)
		loose[#loose].chip = chip.shape
	end
end

-- Разбитый предмет разлетается собственными кусками (узлы Bit), крупные тяжелее и медленнее. false: у модели нет осколков.
function Alive.smash(view: any, forward: Vector3): boolean
	local model: Model = if view.rig then view.rig.model else view.model
	local mid = model:GetBoundingBox()
	if behind(mid.Position) then
		return false
	end
	if view.rope then
		-- Верёвка лопнула у груза: верхние звенья качнутся и растают, нижние пропадут вместе с ним.
		local top, below = view.rope[1], view.rope[2]
		top.Parent, below.Parent = Rig.root, top
		local hook = Path.frame(view.item.d, 0, 40)
		fling({ top, below }, hook, V(if mid.X > hook.X then -1 else 1, 0, 0), 1, 0.5, top, hook.Position)
	end
	local tall = view.kind == "drop" or view.kind == "swing" -- его куски на высоте камеры: сани расталкивают их в стороны, а не себе под нос
	local line = if tall and Alive.home then Alive.home.Position.X else mid.X
	local bits: { [string]: { BasePart } } = {}
	for _, part in model:GetChildren() do
		local name = string.match(part.Name, if view.whole then "^(%w+)__" else "^(Bit%d+)__") -- whole: летит целыми узлами
		if name and part:IsA("BasePart") then
			bits[name] = bits[name] or {}
			table.insert(bits[name], part)
		end
	end
	Alive.chips(CFrame.new(mid.Position), forward, 9)
	if not next(bits) then
		return false
	end
	model.Parent = Rig.root
	for _, group in bits do
		local centre = ZERO
		local mass, r = 0, 0.5
		for _, part in group do
			local size = part.Size
			local m = size.X * size.Y * size.Z + 0.01
			centre += part.Position * m
			mass += m
			r = math.max(r, (size.X + size.Y + size.Z) / 6)
		end
		centre /= mass
		local out = centre - mid.Position
		local aside = centre.X - line
		local side = if math.abs(aside) > 0.4 then math.sign(aside) else (if math.random() < 0.5 then -1 else 1)
		local light = clamp(2.2 / r, 0.6, 1.3)
		local throw = if tall then V(side * between(60, 90), between(5, 15), out.Z * 4) else V(side * between(16, 40) * light, between(30, 52) * light + out.Y * 3, out.Z * 4)
		fling(group, CFrame.new(centre), forward * between(0.25, 0.6) * light + throw, r, 1.5, model)
	end
	return true
end

-- Предмет убирают со своего места без падения: качать его больше не надо.
function Alive.forget(model: Model)
	for i, p in props do
		if p.model == model then
			props[i] = props[#props]
			props[#props] = nil
			break
		end
	end
end

-- Дерево, которое снёс хранитель: валится от него, подпрыгивает на кроне и тает. Вал и камни разлетаются.
type Fall = { model: Model, parts: { BasePart }, rel: { CFrame }, at: CFrame, axis: Vector3, away: Vector3, turn: number, spin: number, age: number, gob: Model? } -- gob: ком земли на корнях
local falls: { Fall } = {}
local SHUT: { [string]: boolean } = { snow = true, pine = true, lava = true } -- у этих дно своё
-- slow: никто не толкнул, дерево кренится само и падает с разгоном.
function Alive.fell(model: Model, side: number, forward: Vector3, slow: boolean?)
	Alive.forget(model)
	local size = model:GetExtentsSize()
	if string.find(model.Name, "_side2?$") or size.Y > 9 and size.Y < 0.9 * math.max(size.X, size.Z) then
		-- Вал снизу пустой, а арка или валун шире своей высоты на боку похожи на ком: такое рассыпается глыбами.
		Alive.chips(model.WorldPivot, forward * 0.8, 12, 9)
		Alive.release(model)
		return
	end
	busy[model] = true
	local gob: Model? = nil
	local parts: { BasePart }, rel: { CFrame } = {}, {}
	local at = CFrame.new(model.WorldPivot.Position)
	local zone = zoneAt(at.Position)
	local body = model:FindFirstChild("Body__Skin") :: BasePart?
	if body and size.Y >= 9 and not SHUT[zone.id] then
		-- Дна у модели нет, стоя его не видно. Вывороченная уносит на корнях ком земли.
		gob = Rig.static("gob", nil, at, nil, model)
		local clod = (gob :: Model):FindFirstChildWhichIsA("BasePart") :: BasePart
		clod.Material, clod.Color = Enum.Material.SmoothPlastic, zone.side
		clod.Size = V(body.Size.X * 0.86, 3.4, body.Size.Z * 0.86)
		clod.CFrame = CFrame.new(body.Position.X, at.Y + 0.4, body.Position.Z) * model.WorldPivot.Rotation
		table.insert(parts, clod)
		table.insert(rel, (at:ToObjectSpace(clod.CFrame)))
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(rel, (at:ToObjectSpace(part.CFrame)))
		end
	end
	if size.Y < 9 then
		fling(parts, CFrame.new(model:GetBoundingBox().Position), forward * between(0.3, 0.6) + V(side * between(20, 50), between(35, 65), 0), size.Y / 2, 1.3, model)
		return
	end
	local away = (V(side, 0, 0) + forward.Unit * between(0.4, 1)).Unit
	table.insert(falls, { model = model, parts = parts, rel = rel, at = at, axis = Vector3.yAxis:Cross(away), away = away, turn = 0, spin = if slow then 0.9 else between(1.6, 2.6), age = 0, gob = gob })
end

local function done(f: Fall)
	if f.gob then
		f.gob:Destroy()
	end
	Alive.release(f.model)
end
-- Кусок дороги ушёл назад вместе с падающим деревом: досматривать его некому.
function Alive.halt(model: Model)
	for i = #loose, 1, -1 do
		if loose[i].holder == model then
			table.remove(loose, i)
		end
	end
	for i = #falls, 1, -1 do
		if falls[i].model == model then
			done(table.remove(falls, i) :: Fall)
		end
	end
	Alive.release(model)
end

local function topple(dt: number)
	for i = #falls, 1, -1 do
		local f = falls[i]
		f.age += dt
		if f.age > 2.2 then
			table.remove(falls, i)
			done(f)
			continue
		end
		f.spin += 5 * sin(f.turn + 0.1) * dt
		f.turn += f.spin * dt
		if f.turn > 1.42 and f.spin > 0 then
			f.turn, f.spin = 1.42, -f.spin * 0.24
			if f.spin < -0.3 then
				Alive.fx.burst(f.at * CFrame.new(f.away * 12), 6, { color = WHITE, size = 4, life = 0.6, speed = 16, smoke = true })
			end
		end
		local at = CFrame.new(f.at.Position + f.away * (3 * math.min(1, f.age)) + V(0, 1.2 * math.min(1, f.turn), 0)) * CFrame.fromAxisAngle(f.axis, f.turn)
		for k, part in f.parts do
			put(part, at * f.rel[k])
			if f.age > 1.7 then
				part.Transparency = (f.age - 1.7) / 0.5
			end
		end
	end
end

-- Собранное: монета подскакивает, делает оборот и падает в сани; яйцо сперва сжимается. Летит в системе саней, поэтому не отстаёт на скорости.
type Fly = { model: Model, parts: { BasePart }, rel: { CFrame }, size: { Vector3 }, from: Vector3, turn: CFrame, age: number, time: number, egg: boolean, lane: number }
local flies: { Fly } = {}
local coins, coinAt = 0, 0 -- которая по счёту монета и когда собрана прошлая
function Alive.collect(rig: Rig.Rig, kind: string)
	local home = Alive.home
	if not home then
		Alive.back(rig)
		return
	end
	local parts: { BasePart }, rel: { CFrame }, size: { Vector3 } = {}, {}, {}
	local mid = rig:node("Body")
	for _, node in rig.nodes do
		for i, part in node.parts do
			table.insert(parts, part)
			table.insert(rel, (mid:ToObjectSpace(node.world * node.rel[i])))
			table.insert(size, part.Size)
		end
	end
	-- Монеты подряд летят тремя дугами по очереди и быстрее, иначе слипаются в ком.
	local coin = kind == "coin"
	local rush = coin and clock - coinAt < 0.2
	if coin then
		coins += 1
		coinAt = clock
	end
	table.insert(flies, { model = rig.model, parts = parts, rel = rel, size = size, from = home:PointToObjectSpace(mid.Position), turn = home:ToObjectSpace(mid).Rotation, age = 0, time = if not coin then 0.75 elseif rush then 0.3 else 0.5, egg = not coin, lane = if coin then coins % 3 - 1 else 0 })
end

local BASKET = V(0, 3.4, 2)
local function soar(dt: number)
	local home = Alive.home
	for i = #flies, 1, -1 do
		local f = flies[i]
		f.age += dt
		local u = f.age / f.time
		if u >= 1 or not home then
			Alive.release(f.model)
			table.remove(flies, i)
			if home and f.egg then
				Alive.fx.burst(home * CFrame.new(BASKET), 9, { color = hex("FFF27A"), color2 = WHITE, size = 1.4, life = 0.4, speed = 16 })
			end
			continue
		end
		local hold = if f.egg then 0.16 else 0 -- яйцо приседает перед прыжком
		local e = math.max(0, (u - hold) / (1 - hold)) ^ 1.3
		local top = f.from + V(f.lane * 6.5, if f.egg then 11 else 8 - 3 * f.lane, -2) -- дуга берёт половину сдвига, монета шириной 3,4
		local p = f.from:Lerp(top, e):Lerp(top:Lerp(BASKET, e), e)
		local squash = if f.egg and u < hold then -0.32 * sin(u / hold * math.pi) else 0.22 * sin(math.min(1, e * 1.6) * math.pi)
		local s = if f.egg then 1 - 0.72 * math.max(0, (e - 0.5) / 0.5) ^ 2 else 1 - 0.6 * math.min(1, e * 1.3)
		local grow = V(s * (1 - squash * 0.6), s * (1 + squash), s * (1 - squash * 0.6))
		local at = home * CFrame.new(p) * CFrame.Angles(-e * 2.2, e * (if f.egg then 5 else 8 + 3 * f.lane), 0) * f.turn
		local hide = math.clamp((11 - (at.Position - workspace.CurrentCamera.CFrame.Position).Magnitude) / 4, 0, 1) -- у пассажира летит сквозь камеру
		for k, part in f.parts do
			local rel = f.rel[k]
			part.LocalTransparencyModifier = hide
			part.Size = f.size[k] * grow
			put(part, at * CFrame.new(rel.Position * grow) * rel.Rotation)
		end
	end
end

-- Вещи на дороге. dress ставит добавочные детали, item двигает каждый кадр. Место вещи на трассе запоминается, путь на кадр заново не считается.
local GIFT = { rage = { "potion_speed", "FF9A3D" }, shield = { "shield", "7FC9FF" }, magnet = { "magnet", "FF6B7A" } }
local ROLL = Leap.HURDLE.roller.top / 2 -- радиус катящегося
local SKY, SUNK = 160, 1.3 -- откуда падает и насколько уходит в дорогу: сосулька на острие не стоит

local STREAM, SPRAY = 9, 7
local function disc(size: number, at: CFrame, color: Color3, parent: Instance, neon: boolean?): Part
	local p = Make.part(V(0.12, size, size), at * CFrame.Angles(0, 0, math.pi / 2), color, parent, if neon then Enum.Material.Neon else nil, Enum.PartType.Cylinder)
	p.CastShadow = false
	return p
end

-- Папка для добавочных деталей: у монеты и стены их нет, и папки им не нужно.
local function box(view: any): Folder
	local own = view.extra
	if not own then
		own = Instance.new("Folder")
		own.Parent = view.home
		view.extra = own
	end
	return own
end
Alive.box = box

function Alive.dress(view: any, zone: Zones.Zone, folder: Instance)
	local item = view.item
	local at = Path.frame(item.d, item.x, if item.model == "shield" then 0 else item.y) -- щит стоит на колу, остальное парит
	view.at, view.home = at, folder
	if view.kind == "power" or view.kind == "rage" then
		local gift = GIFT[if view.kind == "rage" then "rage" else item.model]
		view.rig = Alive.lend(gift[1], if item.model == "shield" then 8 else 6.4)
		local spark = Make.emitter(Make.anchor(at * CFrame.new(0, 3.5, 0), box(view)), { color = hex(gift[2]), color2 = WHITE, size = 1.3, life = 0.9, speed = 8, rate = 14 })
		spark.Speed = NumberRange.new(3, 8)
	elseif view.kind == "roller" then
		view.dust = Make.emitter(Make.anchor(at, box(view)), { color = zone.ground:Lerp(WHITE, 0.4), size = 2.4, life = 0.5, speed = 9, spread = 40, rate = 26, smoke = true })
	elseif view.kind == "swing" then
		-- Верёвка из четырёх колен: на разгоне выгибается назад.
		view.rope = {}
		for i = 1, 4 do
			view.rope[i] = Make.part(V(0.5, 0.5, 1), at, hex("7A4A2C"), box(view))
		end
		view.tail = { p = ZERO, v = ZERO, w = 5.2, z = 0.09 }
	elseif view.kind == "drop" then
		view.mark = disc(13, at * CFrame.new(0, 0.28, 0), hex("FF3D4F"), box(view), true)
		view.shade = disc(3, at * CFrame.new(0, 0.42, 0), Color3.new(0.05, 0.06, 0.12), box(view))
	elseif view.kind == "pulse" then
		-- Струя из сгустков: первые STREAM поднимаются столбом, остальные срываются с верхушки брызгами.
		local deep, tint = zone.edge, hex("FFE27A")
		if zone.id == "crystal" then
			deep, tint = hex("FF4FD0"), hex("FFDDFB") -- кромка дороги там лиловая, на её фоне струя терялась
		end
		view.gobs, view.loan = {}, {}
		for i = 1, STREAM + SPRAY do
			local rig = Alive.lend("gob")
			local part = rig.nodes[1].parts[1]
			view.loan[i] = rig
			part.CastShadow, part.Transparency, part.Color = false, 1, deep:Lerp(tint, ({ 0.15, 0.45, 0.75 })[i % 3 + 1])
			view.gobs[i] = part
		end
		view.jet = Make.emitter(Make.anchor(at * CFrame.new(0, 3, 0), box(view)), { color = tint, color2 = deep, size = 5, life = 0.6, speed = 46, spread = 9, rate = 90, glow = 0.7 })
		view.jet.Enabled = false
	end
	if view.model then
		Alive.add(view.model, item.d, item.x)
	end
	-- До первого кадра рядом вещь ждёт на своём месте.
	if view.rig then
		view.rig:place(if view.kind == "drop" then at * CFrame.new(0, SKY, 0) else at)
	end
end

local ITEM: { [string]: (view: any, item: Track.Item, at: CFrame, gap: number, t: number, dt: number) -> () } = {}
-- Монеты в ряду качаются волной.
function ITEM.coin(view, item, at, gap, t)
	local s = t * 3 - item.d * 0.11
	view.rig:place(at * CFrame.new(0, 0.5 * sin(s), 0) * CFrame.fromEulerAnglesYXZ(0, t * 2.9 - item.d * 0.07 + 0.35 * sin(s * 0.7), 0.12 * sin(s * 0.5)))
end
-- Яйцо нетерпеливо подпрыгивает и ещё качается после приземления.
function ITEM.egg(view, item, at, gap, t)
	local u = (t * 0.75 + item.d * 0.13) % 1
	local up = if u < 0.5 then 4 * (u / 0.5) * (1 - u / 0.5) else 0
	local rest = math.max(0, u - 0.5)
	view.rig:shift("Cap", CFrame.new(0, 0.5 * exp(-rest * 7) * math.abs(sin(rest * 22)), 0)) -- на ударе о снег макушка подскакивает
	view.node.Transparency = 0.72 + 0.28 * math.max(Alive.dusk, clamp((45 - gap) / 30, 0, 1)) -- рядом яйцо и так видно, а луч прошёл бы у камеры полосой через весь кадр
	view.rig:place(at * CFrame.new(0, 0.4 + 2.6 * up, 0) * CFrame.fromEulerAnglesYXZ(0.1 * up, t * 1.1, 0.22 * exp(-rest * 8) * sin(rest * 34)))
end
-- Подарки: крылатое зелье порхает, магнит рвётся к монетам, щит пружинит на колу.
function ITEM.rage(view, item, at, gap, t)
	local beat = t * 2.3 * TAU
	local flap = sin(beat + 0.6 * sin(beat))
	view.rig:set("Wing1", 0, 0, -0.5 * flap)
	view.rig:set("Wing2", 0, 0, 0.5 * flap)
	view.rig:place(at * CFrame.new(0, 2 + 0.7 * sin(t * 1.7) - 0.45 * flap, 0) * CFrame.fromEulerAnglesYXZ(0.1 * sin(t * 1.3), 0.7 * sin(t * 0.9), 0.12 * sin(t * 1.9)))
end
function ITEM.power(view, item, at, gap, t)
	if item.model == "rage" then
		return ITEM.rage(view, item, at, gap, t, 0)
	end
	local pulse = math.max(0, sin(t * 3.4)) ^ 4
	if item.model == "magnet" then
		view.rig:place(at * CFrame.new(0, 1.4 + 0.5 * sin(t * 2), 0) * CFrame.fromEulerAnglesYXZ(-0.18 * pulse + 0.05 * pulse * sin(t * 47), t * 1.2 + 0.4 * sin(t * 1.7), 0.28 * sin(t * 1.7)))
	else
		local u = (t * 0.7 + item.d) % 1
		local hop = if u < 0.3 then 4 * (u / 0.3) * (1 - u / 0.3) else 0
		local rest = math.max(0, u - 0.3)
		view.rig:place(at * CFrame.new(0, 1.5 * hop - 0.2, 0) * CFrame.fromEulerAnglesYXZ(0, 0.9 * sin(t * 0.8), 0.26 * exp(-rest * 5) * sin(rest * 26)))
	end
end
-- Катится тяжело: подскакивает на кочках и поднимает пыль, на развороте замирает.
function ITEM.roller(view, item, at, gap, t)
	local x = Sim.itemX(item, t)
	local speed = math.cos(t * 1.5 + (item.phase :: number)) * 1.5 * (item.move :: number)
	local fast = math.min(1, math.abs(speed) / 26)
	local bump = math.abs(sin(x * 0.42 + item.d)) ^ 3 * 1.5 * fast
	local place = Path.frame(item.d, x, ROLL - 0.2 + bump)
	view.rig:place(place * CFrame.Angles(0, 0, -x / ROLL) * CFrame.new(0, -ROLL, 0))
	local dust = view.dust
	dust.Enabled = gap < 260 and fast > 0.35 and bump < 0.5
	dust.Rate = 40 * fast;
	(dust.Parent :: BasePart).CFrame = place * CFrame.new(-math.sign(speed) * 2, 0.6 - ROLL, 0)
end
-- Маятник на верёвке: верёвка отстаёт на разгоне, груз доворачивается позже неё.
function ITEM.swing(view, item, at, gap, t, dt)
	local x = Sim.itemX(item, t)
	local speed = math.cos(t * 1.5 + (item.phase :: number)) * 1.5 * (item.move :: number)
	local hang = Path.frame(item.d, x, 40 - math.sqrt(math.max(1, 34 * 34 - x * x)))
	local swing = spring(view.tail, V(x / 34 - speed * 0.006, 0.15 * sin(t * 0.7), 0), math.min(dt, 0.05))
	local body = hang * CFrame.new(0, 6, 0) * CFrame.fromEulerAnglesYXZ(0, swing.Y, swing.X * 1.2) * CFrame.new(0, -6, 0)
	view.rig:place(body)
	local top, hook = Path.frame(item.d, 0, 40).Position, (hang * CFrame.new(0, 6, 0)).Position
	local mid = (top + hook) / 2 + hang.RightVector * (-speed * 0.07)
	local a = top
	for i, part in view.rope do
		local u = i / 4
		local b = top:Lerp(mid, u):Lerp(mid:Lerp(hook, u), u)
		part.Size = V(0.5, 0.5, (b - a).Magnitude + 0.25)
		put(part, CFrame.lookAt((a + b) / 2, b, Vector3.xAxis))
		a = b
	end
end
-- Падает с ускорением, тень под ним растёт и темнеет. Ложится за секунду до саней, вздрагивает и гонит волну по кустам.
function ITEM.drop(view, item, at, gap, t, dt)
	local left = clamp((gap - 85) / 150, 0, 1)
	local high = SKY * (1 - (1 - left) ^ 2)
	if left > 0 then
		local near = 1 - left
		view.shade.Size = V(0.12, 3 + 9 * near, 3 + 9 * near)
		view.shade.Transparency = 0.85 - 0.5 * near
		view.mark.Transparency = 0.45 + 0.3 * sin(t * (8 + 14 * near))
		view.rig:place(at * CFrame.new(0, high - SUNK, 0) * CFrame.fromEulerAnglesYXZ(0.16 * left * sin(t * 5), left * 2.4, 0.16 * left * sin(t * 6 + 1)))
	elseif not view.fallen then
		view.fallen = 0
		view.mark.Transparency, view.shade.Transparency = 1, 1
		Alive.fx.burst(at * CFrame.new(0, 1, 0), 22, { color = WHITE, size = 5, life = 0.7, speed = 34, smoke = true })
		Alive.fx.shake(1.6)
		Alive.chips(at * CFrame.new(0, 1, 0), ZERO, 6)
	end
	if view.fallen and view.fallen < 1.6 then
		view.fallen += dt
		local u = view.fallen
		if u < 0.35 then
			Alive.push(item.d, item.x, 60, 1.4 * (1 - u / 0.35))
		end
		view.rig:place(at * CFrame.new(0, 2.2 * exp(-u * 5) * math.abs(sin(u * 11)) - SUNK, 0) * CFrame.fromEulerAnglesYXZ(0.12 * exp(-u * 4) * sin(u * 24), 0, 0.09 * exp(-u * 4) * sin(u * 19 + 1)))
	end
end
-- Гейзер: сперва из жерла вспухает и дрожит пузырь, потом столб выстреливает выше нужного, оседает и к концу опадает.
function ITEM.pulse(view, item, at, gap, t)
	if gap > 330 then
		return
	end
	-- Проеханная струя гаснет за девять studs: у камеры она слепила и закрывала сани.
	local gone = clamp(-gap / 9, 0, 1)
	if gap < 0 and view.jet.Enabled then
		view.jet.Enabled = false
		view.jet:Clear()
	end
	local c = (t + (item.phase :: number)) % 2.4 -- бьёт первые 1,2 с
	local swell = clamp((c - 1.6) / 0.8, 0, 1)
	local tall = 0
	if c < 1.2 then
		local rise = clamp(c / 0.16, 0, 1)
		tall = 26 * (1 - (1 - rise) ^ 3) * (1 + 0.22 * exp(-c * 7) * sin(c * 20)) * clamp((1.2 - c) / 0.22, 0, 1) ^ 0.6
	end
	for i, part in view.gobs do
		local w, h = 0, 0
		local x, y, z = 0, 0, 0
		local a = i * 2.4 + item.id
		if tall > 0.5 and i <= STREAM then
			-- Сгусток ползёт вверх по столбу, распухая, и тает на верхушке.
			local u = (i / STREAM + t * 1.9) % 1
			w = (5.2 + 2.6 * u + 0.7 * sin(t * 23 + a)) * clamp((1 - u) * 6, 0, 1) ^ 0.5 * clamp(tall / 9, 0, 1)
			h = tall / STREAM * 3.1
			x, y, z = 0.7 * u * sin(t * 11 + a), u * tall - 1.2, 0.7 * u * sin(t * 9 + a * 2)
		elseif tall > 0.5 then
			-- Брызги: срываются с верхушки и падают дугой, у каждой свой полёт.
			local s = (t * (0.95 + 0.05 * (i % 4)) + i / SPRAY) % 1
			local out = (3 + 8 * s) * (0.75 + 0.1 * (i % 5))
			w = 2.3 * (1 - s) ^ 0.5 * clamp(s * 8, 0, 1)
			h = w * 1.5
			x, y, z = sin(a) * out, tall + 9 * s - 24 * s * s, math.cos(a) * out
		elseif swell > 0 and i <= 6 then
			-- Перед ударом жерло вскипает: пузыри растут и лопаются, посередине поднимается горб.
			local s = (t * (1.6 + 0.15 * i) + i / 6) % 1
			local hump = i == 6
			w = if hump then 6.4 * swell * swell * (1 + 0.08 * sin(t * 44)) else swell * 2.6 * s ^ 0.6 * (if s > 0.9 then (1 - s) * 10 else 1)
			h = w * (if hump then 0.75 else 0.9)
			x, y, z = if hump then 0 else 2.1 * sin(a), 2.2 + (if hump then 0 else 0.7 * swell), if hump then 0 else 2.1 * math.cos(a)
		end
		local seen = w > 0.05
		part.Transparency = if seen then 0.1 + 0.9 * gone else 1
		if seen then
			part.Size = V(w, h, w)
			put(part, at * CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, a + t * 2.5, 0))
		end
	end
	view.jet.Enabled = gap >= 0 and (c < 1.15 or c > 2.05)
	view.jet.Rate = if c < 1.15 then 90 else 18
	if c < 0.12 and not view.shot then
		Alive.push(item.d, item.x, 40, 0.7)
	end
	view.shot = c < 1.2
end
-- Зыбучий песок закручивается.
function ITEM.mud(view, item, at, gap, t)
	view.base:place(at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, -t * 0.7 + item.id % 6, 0))
end
-- Батут дышит, а от прыжка проседает и ходит волной.
function ITEM.bounce(view, item, at, gap, t, dt)
	view.kicked = (view.kicked or 9) + dt
	local u = view.kicked
	view.base:place(at * CFrame.new(0, 0.05 + 0.12 * sin(t * 2 + item.d) - 1.8 * exp(-u * 4.5) * math.cos(u * 21), 0) * CFrame.fromEulerAnglesYXZ(0.1 * exp(-u * 4) * sin(u * 17), item.id % 6, 0))
end

-- gap: сколько осталось до вещи. Одинаковые шаги каждого кадра для всего, что лежит на дороге впереди.
function Alive.item(view: any, d: number, t: number, dt: number)
	local gap = view.item.d - d
	local move = ITEM[view.kind]
	if move and gap < 420 and gap > -60 and (view.rig or view.model) and view.at then
		move(view, view.item, view.at, gap, t, dt)
	end
end

-- Летучая мелочь: у каждого мира своё живое в воздухе. Объём висит впереди саней, частицы остаются в мире.
local AIR: { [string]: Make.Burst } = {
	snow = { color = WHITE, color2 = hex("BFE6FF"), size = 0.55, life = 3, speed = 3, rate = 34, gravity = 1.5 },
	pine = { color = hex("E4FF7A"), color2 = hex("8CFF9E"), size = 0.6, life = 2.6, speed = 4, rate = 22, glow = 1 },
	crystal = { color = hex("F3C9FF"), color2 = hex("8FF3F0"), size = 0.6, life = 2.4, speed = 2, rate = 26, glow = 1 },
	desert = { color = hex("FFE3AE"), size = 1.6, life = 2.6, speed = 12, rate = 9, smoke = true },
	candy = { color = hex("FF9ADB"), color2 = hex("FFF6C8"), size = 0.8, life = 3, speed = 5, rate = 26, gravity = 2 },
	lava = { color = hex("FFD060"), color2 = hex("FF5A1F"), size = 0.6, life = 2.6, speed = 5, rate = 36, gravity = -5, glow = 1 },
	shroom = { color = hex("C9A0FF"), color2 = hex("7BFFCF"), size = 0.7, life = 3.2, speed = 3, rate = 26, gravity = -1.5, glow = 1 },
	space = { color = WHITE, color2 = hex("9FC4FF"), size = 0.55, life = 2.4, speed = 1.5, rate = 30, glow = 1 },
}
local air: Part? = nil
local airs: { [string]: ParticleEmitter } = {}
local streak: { part: Part, age: number, at: Vector3, v: Vector3 }? = nil
local function drift(dt: number)
	local id = if World.indoors then "" elseif road.on then (if Alive.duel then Zones.list[Alive.duel.mine] else Zones.list[Zones.indexAt(math.max(0, road.d + 60))]).id else "snow"
	local box = air
	if not box or not box.Parent then
		box = Make.anchor(CFrame.identity, Rig.root)
		box.Size = V(150, 30, 130)
		air = box
		table.clear(airs)
	end
	if AIR[id] and not airs[id] then
		airs[id] = Make.emitter(box :: Part, AIR[id])
	end
	for name, e in airs do
		e.Enabled = name == id
	end
	(box :: Part).CFrame = if road.on then Path.frame(road.d + 80, 0, 15) else CFrame.new(Env.camera().CFrame.Position + Env.camera().CFrame.LookVector * V(50, 0, 50) + V(0, 6, 0))
	-- Падающая звезда над космосом: редкий росчерк сбоку от дороги.
	if streak then
		local s = streak
		s.age += dt
		local u = s.age / 0.9
		if u > 1 then
			s.part:Destroy()
			streak = nil
		else
			local p = s.at + s.v * s.age
			s.part.Size = V(0.7, 0.7, 46 * sin(u * math.pi) + 1)
			s.part.CFrame = CFrame.lookAt(p, p + s.v)
			s.part.Transparency = 0.9 * u * u
		end
	elseif id == "space" and math.random() < dt * 0.5 then
		local side = if math.random() < 0.5 then -1 else 1
		local from = Path.frame(road.d + 420, side * between(120, 280), between(120, 190)).Position
		streak = { part = Make.part(V(0.7, 0.7, 1), CFrame.new(from), hex("E6F2FF"), Rig.root, Enum.Material.Neon), age = 0, at = from, v = V(-side * between(120, 200), -90, between(40, 120)) }
	end
end

-- Гнездо: яйцо спит и чуть посапывает; готовое трижды толкается изнутри, собирается и подпрыгивает, на толчках из него бьёт свет.
function Alive.nest(rig: Rig.Rig, at: CFrame, ready: boolean, seed: number)
	local roll, up, dip, light = 0.03 * sin(clock * 1.1 + seed), 0, 0, 0
	if ready then
		local u = (clock * 0.4 + seed * 0.37) % 1
		if u < 0.5 then
			local knock = u / 0.5 * 3
			local k, n = knock % 1, math.floor(knock)
			roll = (if n == 1 then -1 else 1) * (0.1 + 0.05 * n) * exp(-k * 4) * sin(k * 16)
			light = exp(-k * 5) * (0.5 + 0.25 * n)
		elseif u < 0.6 then
			dip = sin((u - 0.5) / 0.1 * math.pi)
		elseif u < 0.76 then
			local h = (u - 0.6) / 0.16
			up, roll, light = 8.4 * h * (1 - h), 0.25 * h * (1 - h), 1.2
		else
			local k = (u - 0.76) / 0.24
			roll, light = 0.16 * exp(-k * 4) * sin(k * 20), 1.2 * exp(-k * 5)
			dip = 0.8 * exp(-k * 9)
		end
	end
	local glow = rig.anim.glow
	if ready and not glow then
		glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Shadows = hex("FFE28A"), 13, false
		glow.Parent = rig:part("Body")
		rig.anim.glow = glow
		rig.anim.spark = Make.emitter(rig:part("Body") :: BasePart, { color = hex("FFE28A"), color2 = WHITE, size = 0.9, life = 0.7, speed = 7, rate = 5 })
	end
	if glow then
		glow.Brightness = 2.6 * light
		rig.anim.spark.Rate = 2 + 22 * light
	end
	local lucky = rig.anim.lucky
	if lucky then -- сидит на своих ногах, шевелит носками
		lucky:step(math.min(0.1, clock - (rig.anim.seen or clock)), CFrame.identity)
		lucky:apply(rig)
		rig.anim.seen = clock
	end
	-- Макушка приподнимается на толчках, из щели бьёт свет.
	local cap = if lucky then rig.nodes[rig.index.Cap].rot else CFrame.identity
	rig:shift("Cap", cap * CFrame.new(0, 0.42 * light, 0) * CFrame.Angles(0.1 * light * sin(seed * 5), 0, 0.12 * light * sin(clock * 9)))
	rig:place(at * CFrame.new(0, up - 0.22 * dip, 0) * CFrame.fromEulerAnglesYXZ(roll * 0.5, 0, roll))
end

-- Раз в кадр из TrackView: где сани. Время здесь замедленное, если замедлён заезд.
function Alive.road(d: number, dt: number)
	road.v = if dt > 0 then clamp((d - road.d) / dt, 0, 400) else road.v
	road.d, road.dt, road.on = d, dt, true
	trim()
	-- Воздух расходится перед упряжкой: иначе деревья гнулись бы уже за кадром.
	Alive.push(d + 38, 0, 44, math.min(1.3, road.v / 110))
end

-- Раз в кадр из Fx.update, после заезда и до Rig.flush.
function Alive.update(real: number)
	local dt = math.min(if road.on then road.dt else real, 0.05)
	clock += dt
	walk(if road.on then props else camp, dt)
	tumble(dt)
	topple(dt)
	soar(dt)
	drift(dt)
	table.clear(pushes)
	Alive.gale = 0
	road.on = false
end

return Alive
