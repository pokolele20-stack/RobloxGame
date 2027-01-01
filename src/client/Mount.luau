--!strict
-- Верхом на питомце: свой и чужие. Корень персонажа остаётся на земле и ходит как обычно, поэтому стены, сеть и камера прежние. Зверь стоит в корне, тело всадника поднято позой.
-- Кто на ком, говорит сервер (атрибут "Mount", Shared/Mounts). Каким зверь идёт, решает его файл в mounts, тело ведёт mounts/Kit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Marks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mounts"))
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Plots = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plots"))
local Homes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Yard"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Ask = require(script.Parent.YardAsk)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Heave = require(script.Parent.mounts.Heave)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.mounts.Kit)
local Lake = require(script.Parent.Lake)
local Land = require(script.Parent.YardLand)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Rig = require(script.Parent.Rig)
local Saddle = require(script.Parent.mounts.Saddle)
local Snow = require(script.Parent.Snow)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local Turn = require(script.Parent.Turn)
local Walk = require(script.Parent.Walk)
local World = require(script.Parent.World)
local Yard = require(script.Parent.Yard)

local Mount = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp, math.exp, math.sqrt
local ease, near, hill = Kit.ease, Kit.near, Kit.hill
local FLAT = V3(1, 0, 1)
local DIG, LEAP, STEP = 0.42, 0.46, 1.9 -- сугроб вспухает, прыжок из него, шаг игрока навстречу
local WALK, FAR = 28, 150 -- шаг в лагере; дальше этого верховых не рисуем
local SNOW: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.1, life = 0.6, speed = 13, smoke = true, spread = 55, gravity = 22 }
local CRUMB: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFE6FF"), size = 0.45, life = 0.6, speed = 19, spread = 38, gravity = 70 }

-- Взрыв сугроба: облако и комья.
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3.4, life = 0.85, speed = 17, smoke = true, spread = 60, gravity = 16 }
local CHUNK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.95, life = 0.9, speed = 34, spread = 42, gravity = 75 }

type Ease = { p: Vector3, v: Vector3, yaw: number, w: number }
export type One = {
	player: Player, char: Model, root: BasePart, hum: Humanoid, doll: Stance.Doll, joints: { any }, text: string?, mark: Marks.Mark?, look: any, body: Kit.Body, phase: string, t: number, w: number,
	at: CFrame, from: CFrame, start: CFrame, goal: CFrame, shown: CFrame, side: number, up: number, vy: number, wasY: number, air: number, leap: number, landed: number, v0: number,
	lean: Vector3, leanV: Vector3, gaze: number, calm: number, trick: number?, tired: number, gesture: { name: string, t: number, side: number }?, next: number, seed: number, foot0: { Vector3 }, skip: number, hits: { [string]: boolean }, gap: number, late: number, owed: number, seen: boolean, own: boolean, low: number, deep: number, crouch: number, tuck: number, drag: Vector3, dragV: Vector3, rush: number, tip: number, rear: number, force: number, odd: number, phase0: number, spot: CFrame, legs: { boolean }, step: number, mound: BasePart?, kept: { CFrame }, want: number, hands: { number }, rest: any, props: { [string]: BasePart }, -- hands: насколько рука держится, для замера
	heave: any?, coat: any?, -- сугроб прихода и комья на спине (mounts/Heave)
	ease: Ease?, lift: number?, flaps: number?, sink: number?, dip: number?, wind: number?, free: number?, -- откуда прыгнул, взмахи в воздухе, скорость спуска; сколько свободно там, куда слезает
}
local all: { [Player]: One } = {}
Mount.all = all
type Stray = { player: Player, text: string, body: Kit.Body, at: CFrame, t: number, v: number, turn: number, side: number, fresh: boolean } -- turn: на сколько ещё повернуть, чтобы уйти на свободное место
local strays: { Stray } = {} -- звери, с которых слезли: уходят сами
local dead: { [Player]: string } = {} -- эту запись уже закончили, сервер её ещё не стёр

-- Съёмка и проверки подставляют своё.
function Mount.now(): number
	return Workspace:GetServerTimeNow()
end
Mount.input = function(): Vector3
	return Lake.input()
end
Mount.move = Lake.move
-- Где этот зверь стоял во дворе.
Mount.source = function(player: Player, m: Marks.Mark): CFrame?
	local y = Yard.all[player]
	local pet = y and y.by[m.role]
	return if pet and pet.c > -1e8 then pet.at else nil
end
local params = RaycastParams.new()
params.RespectCanCollide = true
params.CollisionGroup = "Players"
-- Лагерь со всеми стенами лежит в Rig.root, поэтому исключаются только люди: у самих зверей и снега столкновений нет.
local function men(): { Instance }
	local out: { Instance } = {}
	for _, p in Env.players() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	return out
end
-- Ноги слезающего ставятся для левого бока, у правого всё зеркально: и то, за что он держится.
local function mirror(g: any): any
	if g then
		g.at *= V3(-1, 1, 1)
		g.n *= V3(-1, 1, 1)
	end
	return g
end
Mount.ground = function(p: Vector3, up: number, down: number): number?
	local hit = Workspace:Raycast(p + V3(0, up, 0), V3(0, -up - down, 0), params)
	return if hit then hit.Position.Y else nil
end
local function blocked(from: Vector3, way: Vector3): number? -- сколько до стены
	local hit = Workspace:Raycast(from, way, params)
	return if hit and hit.Normal.Y < 0.6 then hit.Distance else nil
end
-- То же коробом: size.Z вдоль пути. Короб не видит того, во что упёрся с самого начала, поэтому рядом всегда идёт луч.
local function boxed(at: CFrame, size: Vector3, way: Vector3): (number?, BasePart?) -- и во что
	local hit = Workspace:Blockcast(at, size, way, params)
	if hit and hit.Normal.Y < 0.6 then
		return hit.Distance, hit.Instance
	end
	return nil, nil
end
local function less(a: number?, b: number?): number?
	return if a and b then min(a, b) else a or b
end

local function hear(at: Vector3, name: string, pitch: number?, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 80 then
		Sound.play(name, pitch, loud * (1 - far / 80))
	end
end
local function puff(at: Vector3, k: number)
	if (Env.camera().CFrame.Position - at).Magnitude < 90 then
		local a, b = table.clone(SNOW), table.clone(CRUMB)
		a.size, a.speed = 0.7 + 0.6 * k, 7 + 9 * k
		b.speed = 9 + 13 * k
		Fx.burst(CF(at), math.ceil(3 + 9 * k), a)
		Fx.burst(CF(at), math.ceil(3 + 9 * k), b)
	end
end

local TOOLS: any = { puff = puff, hear = hear }
local looks: { [string]: any } = {}
local STUDS = { "height", "wide", "zoom", "room", "off" } -- мерки вида в studs: растут вместе со зверем, остальное в единицах модели
-- level: зверь этого уровня, того же роста, что и во дворе. Без уровня: как он записан в файле вида.
local function lookOf(s: string, level: number?): any
	looks[s] = looks[s] or (require :: any)((script.Parent :: any).mounts[Marks.KIND[s]])
	local tuned = looks[s]
	if not level then
		return tuned
	end
	local k = Party.saddle(s, level, tuned.height)
	local look: any = { k = k, run = tuned.run * min(1, k) ^ 0.5 } -- ноги короче: малыш бежит медленнее тем же шагом
	for _, key in STUDS do
		look[key] = tuned[key] and tuned[key] * k
	end
	return setmetatable(look, { __index = tuned })
end
Mount.lookOf = lookOf

-- Зверь: тот же, что во дворе, и того же роста.
local function beast(m: Marks.Mark): Kit.Body
	local look: any = lookOf(m.s, m.level)
	local rig, ribbon = Party.petRig(m.s, m.m, Rig.core(m.s).Y, nil, m.g)
	if ribbon then -- лента за спиной на бегу висела бы клином позади всадника
		ribbon:Destroy()
	end
	Rig.resize(rig, look.height / rig.height)
	local body = Kit.new(rig, look)
	body.onFoot = function(name: string, at: Vector3, yaw: number, power: number)
		local fast = body.info.speed / look.run
		if look.footfall then
			(look.footfall :: any)(body, name, at, power, TOOLS)
		end
		if look.print ~= 0 then
			Land.foot(CF(at) * A(0, yaw, 0) * CF(0, 0, -0.5), look.track or "paw", look.height * (look.print or 1))
		end
		if fast > 0.45 and (string.sub(name, 4, 4) == "B" or power > 0.65) then
			puff(at + V3(0, 0.2, 0), 0.25 + 0.5 * fast * power)
		end
		hear(at, "step", clamp(1.3 - look.height * 0.045, 0.6, 1.2), 0.16 + 0.4 * power * fast)
	end
	return body
end
-- Зверь, который встал между камерой и игроком, просвечивает: только на приходе, посадке и сходе. Гаснет и возвращается за 0,15 с, сияние ступени прячется само (Aura).
-- Прозрачнее половины нарочно: шерсть и шипы лежат в несколько слоёв, и каждый закрывает заново.
local CLEAR, VEIL = 0.85, 0.15
local veil: { rig: any, body: any, now: number, hold: number } = { rig = nil, body = nil, now = 0, hold = 0 }
Mount.veil = veil
local function tint(k: number)
	for _, o in veil.rig.model:GetDescendants() do
		if o:IsA("BasePart") or o:IsA("ParticleEmitter") or o:IsA("Trail") then
			(o :: any).LocalTransparencyModifier = k
		end
	end
	for _, o in (veil.body and veil.body.worn) or {} do -- седло и рукояти гаснут вместе со зверем
		o.LocalTransparencyModifier = k
	end
	veil.now = k
end
local function drop(body: Kit.Body)
	if veil.rig == body.rig then
		veil.rig, veil.body, veil.now = nil, nil, 0
	end
	body.rig:destroy()
end
-- Идёт ли луч от from к to сквозь тело: короб от снега до седла, без хвоста и лап. Из середины тела тоже идёт.
local function covers(b: Kit.Body, from: Vector3, to: Vector3): boolean
	local look = b.look
	local high = math.min(look.seat.Y * b.s, Kit.seat(b).Y) -- лёг или присел: игрок сверху уже виден
	local half = V3(0.9 * look.wide, 0.45 * max(1, high), 0.6 * look.nose * b.s)
	local at = (b.base :: CFrame) * CF(0, half.Y, 0)
	local a, way = at:PointToObjectSpace(from), at:VectorToObjectSpace(to - from)
	local one, two = (-half - a) / way, (half - a) / way
	local low, high = one:Min(two), one:Max(two)
	return max(low.X, low.Y, low.Z, 0) <= min(high.X, high.Y, high.Z, 1)
end
local function unveil(one: any, eye: Vector3, dt: number)
	local b: Kit.Body? = if one and one.phase ~= "ride" and not (one.phase == "up" and one.look.mound) then one.body else nil -- mound: вылетает из-под ног, игрок сразу сверху, прятать зверя в его главный миг незачем
	if b and b.base and b.rig ~= veil.rig then
		if veil.rig then
			tint(0)
		end
		veil.rig, veil.body, veil.hold = b.rig, b, 0
	end
	if not veil.rig then
		veil.hold = 0 -- остаток прежнего зверя не гасит следующего
		return
	end
	local man = if one then one.player.Character else nil
	local chest = man and (man:FindFirstChild("UpperTorso") or man:FindFirstChild("Torso"))
	veil.hold = if b and b.base and chest and covers(b, eye, (chest :: BasePart).Position) then 0.2 else veil.hold - dt -- луч скользит по краю: не мигает
	local now = clamp(veil.now + (if veil.hold > 0 then dt else -dt) * CLEAR / VEIL, 0, CLEAR)
	if now > 0 or veil.now > 0 then
		tint(now)
	elseif not b then
		veil.rig, veil.body = nil, nil
	end
end

local function floorOf(one: One): CFrame -- земля под корнем
	local _, yaw = one.root.CFrame:ToEulerAnglesYXZ()
	return CF(one.root.Position - V3(0, one.doll.d.stand, 0)) * A(0, yaw, 0)
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
-- Взгляд на сошедшего: морда плавно поворачивается к нему ещё на сходе и держится в начале прощания. Kit кладёт его поверх любой позы.
local function watch(b: Kit.Body, base: CFrame, at: Vector3, on: boolean, dt: number)
	local own, to = b.own, base:PointToObjectSpace(at)
	local yaw = math.atan2(-to.X, -to.Z)
	on = on and abs(yaw) < 2.4
	own.watching = (own.watching or 0) + ((if on then 1 else 0) - (own.watching or 0)) * (1 - math.exp(-dt * 11))
	own.watched = (own.watched or 0) + (own.watching - (own.watched or 0)) * (1 - math.exp(-dt * 11)) -- два подряд: голова трогается плавно
	if on then
		yaw = clamp(yaw, -0.75, 0.75)
		own.watch = (own.watch or yaw) + (yaw - (own.watch or yaw)) * (1 - math.exp(-dt * 9))
	end
end
local held: { hum: Humanoid, jump: number, high: number }? = nil
-- Взгляд игрока: выше и дальше, пока он верхом. Разгоняется и встаёт плавно, за всю посадку; на сходе спускается к игроку, а отъезд держит, пока зверь не уйдёт.
type Lens = { hum: Humanoid, root: BasePart, look: any, s: number, min: number, max: number, from: number, high: number, hv: number, far: number, fv: number, dist: number, soar: number, slip: Vector3, sv: Vector3, now: number?, want: number? } -- now: на сколько отъехал сам игрок, want: столько он выбрал в седле
local lens: Lens? = nil
Mount.lens = function(): Lens?
	return lens
end
local function mine(): One?
	return all[Env.player]
end
Mount.mine = mine
local function hold(one: One, still: boolean) -- still: стоит, пока садится или слезает
	if not held then
		held = { hum = one.hum, jump = one.hum.JumpPower, high = one.hum.JumpHeight }
	end
	local h = held :: any
	one.hum.AutoRotate = false
	local k = if still then 0 else one.look.spring or 1 -- во сколько раз сильнее толчок, чем у игрока
	one.hum.JumpPower, one.hum.JumpHeight = h.jump * k, h.high * k * k
end
local function snowed(): boolean
	return ((Env.player:GetAttribute("Snowman") :: number?) or 0) > Mount.now()
end
local function release()
	local h = held
	held = nil
	if h then
		if h.hum.Parent and snowed() then -- слепили снеговика: стоит, ход ему вернёт Snow, когда растает
			h.hum.WalkSpeed, h.hum.JumpPower, h.hum.JumpHeight, h.hum.AutoRotate = 0, 0, 0, false
		elseif h.hum.Parent then
			h.hum.JumpPower, h.hum.JumpHeight = h.jump, h.high
			if h.hum.WalkSpeed > 0 then
				h.hum.WalkSpeed, h.hum.AutoRotate = WALK, true
			end
		end
	end
end

local function blur() -- камера снова как была до езды
	local l = lens
	lens = nil
	if l then
		if not Env.test then
			Env.player.CameraMinZoomDistance, Env.player.CameraMaxZoomDistance = l.min, l.max
		end
		if l.hum.Parent then
			l.hum.CameraOffset = Vector3.zero
		end
	end
end
-- Сколько от середины корня до низа таза: у тел с длинными ногами таз не больше обычного, по ногам его не измерить.
local function pelvis(d: Double.Double): (number, number) -- и половина таза вперёд-назад
	local j: any = d.joints.Root or d.joints.RootJoint
	local m: any = j.motor
	local live = m:IsA("AnimationConstraint")
	local part = (if live then m.Attachment1.Parent else m.Part1) :: BasePart
	local rest = j.base * (if live then m.Attachment1.CFrame else m.C1):Inverse()
	return part.Size.Y / 2 - rest.Y, min(0.4, part.Size.Z / 2 * 0.8)
end
local berth: (one: One, spot: CFrame) -> CFrame
local function meet(player: Player, char: Model, text: string, m: Marks.Mark): One?
	local d = Double.of(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not d or not hum or not (d.joints.Root or d.joints.RootJoint) or not Rig.exists(m.s) then
		return nil
	end
	local joints, legs = {}, {}
	for name, j in d.joints :: any do
		table.insert(joints, j.motor)
		table.insert(legs, string.find(name, "Hip") ~= nil or string.find(name, "Knee") ~= nil or string.find(name, "Ankle") ~= nil or string.find(name, "Root") ~= nil)
	end
	local low, deep = pelvis(d)
	local body = beast(m)
	body.own.short = if d.knees then clamp((1 - d.stand / 3) / 0.2, 0, 1) else 1 -- короткая рука берётся ближе
	local late = Mount.now() - m.at > 3.5 -- вошёл позже: он уже едет
	local one: One = {
		player = player, char = char, root = d.root, hum = hum, doll = Stance.doll(d), joints = joints, text = text, mark = m, look = body.look, body = body, phase = if late then "ride" else "come", t = 0, w = if late then 1 else 0,
		at = CFrame.identity, from = CFrame.identity, start = CFrame.identity, goal = CFrame.identity, shown = CFrame.identity, side = -1, up = 0, vy = 0, wasY = d.root.Position.Y, air = 0, leap = 0, landed = 9, v0 = 0,
		lean = Vector3.zero, leanV = Vector3.zero, gaze = 0, calm = 0, trick = nil, tired = 4, gesture = nil, next = 2, seed = math.random() * 40, foot0 = {}, skip = 0, hits = {}, gap = 1, late = 0, owed = 0, seen = true, own = player == Env.player, low = low, deep = deep, crouch = 0, tuck = 0, drag = Vector3.zero, dragV = Vector3.zero, rush = 0, tip = 0, rear = 0, force = 1, odd = 1, phase0 = 0, spot = CFrame.identity, legs = legs, step = 0, mound = nil, kept = {}, want = 0, hands = { 1, 1 }, rest = { mode = "", add = {}, left = {}, hand = {} }, props = {},
	}
	local floor = floorOf(one)
	one.at, one.start, one.goal, one.shown, one.spot = floor, floor, floor, floor, floor
	if not late then
		local from = if Mount.source then Mount.source(player, m) else nil
		if from and ((from.Position - floor.Position) * FLAT).Magnitude < 45 then
			one.start = CF(from.X, floor.Y, from.Z) * from.Rotation
			local way = (one.start.Position - floor.Position) * FLAT
			local goal = berth(one, CF(floor.Position) * A(0, math.atan2(-way.X, -way.Z), 0)) -- игрок повернётся к нему лицом
			local turn = math.acos(clamp(goal.LookVector:Dot(one.start.LookVector), -1, 1))
			if way.Magnitude > 10 then -- издалека сперва поворачивается мордой к игроку
				turn = max(turn, math.acos(clamp(-way.Unit:Dot(one.start.LookVector), -1, 1)))
			end
			one.gap = clamp(way.Magnitude / 17, 1.15, 1.7) + 0.6 * clamp(turn / (pi / 2) - 1, 0, 1) -- стоял хвостом вперёд: обходит, а не крутится на месте
			local y = Yard.all[player]
			local pet = y and y.by[m.role]
			if pet and pet.rig then
				Kit.morph(one.body, pet.rig, if one.look.enter then 0.5 else nil)
			end
		else -- вызван из окна: справа впереди вспухает сугроб, и зверь выпрыгивает из него
			one.start = floor * (body.look.from or CF(12.5, 0, -6.5) * A(0, pi / 2, 0))
			one.hits.dig = true
			one.gap = DIG + LEAP + 0.68
		end
		if one.look.enter then -- откуда и сколько секунд идёт, решает файл вида
			(one.look.enter :: any)(one, floor)
		end
		if player == Env.player then
			hold(one, true)
		end
	end
	all[player] = one
	return one
end
-- Вещи трюка: снег на плечах, вздутие в хоботе. Живут, пока идёт трюк.
local function prop(one: One, key: string, size: Vector3, at: CFrame, color: Color3): BasePart
	local p = one.props[key]
	if not p then
		p = Make.part(size, at, color, Rig.root)
		Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
		one.props[key] = p
	end
	p.Size, p.CFrame = size, at
	return p
end
-- Вещь из лепных моделей: цветок, ком. size в студах; color: другой цвет вместо своей раскраски.
local function thing(one: One, key: string, id: string, size: Vector3, at: CFrame, color: Color3?): BasePart
	local p = one.props[key]
	if not p then
		p = Rig.static(id, nil, at, nil, Rig.root):FindFirstChildWhichIsA("BasePart", true) :: BasePart
		if color then
			(p :: any).TextureID = ""
			p.Color = color
		end
		one.props[key] = p
	end
	p.Size, p.CFrame = size, at
	return p
end
local function lump(one: One, key: string, size: Vector3, at: CFrame, color: Color3?): BasePart -- гранёный ком, как снежок двора
	return thing(one, key, "snowball", size, at, color)
end
local function strip(one: One, key: string?)
	for k, p in one.props do
		if not key or k == key then
			(if p.Parent and p.Parent:IsA("Model") then p.Parent else p):Destroy()
			one.props[k] = nil
		end
	end
end
TOOLS.prop, TOOLS.thing, TOOLS.lump, TOOLS.bare = prop, thing, lump, strip

-- Всё сразу: заезд уже начинается, персонаж погиб или ушёл далеко.
local function part(one: One, keep: boolean?)
	if all[one.player] == one then
		all[one.player] = nil
	end
	Walk.off[one.player] = nil
	strip(one)
	if one.mound then
		one.mound:Destroy()
		one.mound = nil
	end
	if not keep then
		drop(one.body)
	end
	if one.player == Env.player then
		release()
		if lens and not keep then -- началось другое дело: камера уже его
			blur()
		end
	end
end
local after: string? = nil -- пересаживается: на кого сядет, когда слезет
-- Началось другое дело: зверь пропадает вместе с затемнением.
function Mount.quit()
	local one = mine()
	after = nil
	if one then
		dead[one.player] = one.text or ""
		part(one)
		Net.Send("Mount.Off")
	end
end
function Mount.on(): boolean
	return mine() ~= nil
end
Mount.send, Mount.away = Net.Send, Marks.away -- для проверок: та же дорога и та же таблица
-- Кнопка. Слезть можно и на бегу: сперва зверь встанет.
local asked, stop = -9, false
function Mount.waiting(): boolean -- попросился, сервер ещё не ответил
	return os.clock() - asked < 1
end
function Mount.press(uid: string?)
	if World.indoors then -- клавиши сейчас стучат по яйцу
		return
	end
	local one = mine()
	if one then
		if one.phase == "ride" then
			stop, after = true, if uid and one.mark and one.mark.role == Homes.name(uid) then nil else uid -- тот же самый: просто слезает
		end
	elseif uid and os.clock() - asked > 1 then
		asked = os.clock()
		Net.Send("Mount.On", uid)
	end
end

---------------------------------------------------------------------------
-- Каждый кадр до физики: где тело будет, поза зверя и всадника
---------------------------------------------------------------------------
local function flap(one: One, strong: boolean) -- взмах: поза считает от него, снег отвечает
	local own = one.body.own
	if strong and one.air > 0.2 then -- уже в воздухе: сперва поднимает крылья, поза отматывается к началу взмаха, а не прыгает
		own.flap = min(own.flap, 1.1)
		one.wind = own.flap / 0.24
	else
		own.flap, one.wind = if strong then 0 else 0.45, nil
	end
	if strong and one.look.flap then
		(one.look.flap :: any)(one, TOOLS)
	end
end
local function flying(one: One, dt: number, base: CFrame): CFrame -- высота над землёй, прыжок и посадка
	local y = base.Y
	local floor = Mount.ground(base.Position + V3(0, 0.5, 0), 1.5, 40)
	local up = if floor then y - floor else 0
	local vy = if dt > 0 then (one.root.Position.Y - one.wasY) / dt else 0
	one.wasY = one.root.Position.Y
	one.vy += (vy - one.vy) * (1 - exp(-dt * 30))
	if one.air <= 0 then
		if up > 0.3 and vy > 10 or up > 1.6 then
			one.air, one.leap, one.v0 = dt, 0, max(vy, 1)
			one.lift, one.flaps, one.dip = y - up, 0, 99 -- пол, с которого он прыгнул
			if one.look.glide then
				flap(one, vy > 10)
			end
			if vy > 10 then
				puff(base.Position - V3(0, up, 0), 0.7)
				hear(base.Position, "jump", 0.8, 0.5)
			end
		end
	elseif up < (if one.look.glide and vy < -1 then 0.1 else 0.35) and vy < 4 then -- на крыльях спускается тихо: до снега доходит сам, а не проваливается на последней пяди
		one.air, one.landed = 0, 0
		one.body.phase = one.look.touch or 0.43
		Kit.hit(one.body, clamp(-one.vy, 0, 90) * 0.2 * (one.look.soak or 1) * one.body.s) -- soak: сколько удара гасят ноги
		puff(base.Position, 1)
		hear(base.Position, "land", 0.85, 0.7)
		if one.look.thud then
			(one.look.thud :: any)(one, clamp(-one.vy / 50, 0.3, 1.2), TOOLS)
		end
		if one.want ~= 0 or one.hits.twice then
			one.hits.twice = false
		end
	else
		one.air += dt
		local g = Workspace.Gravity
		local left = max(0, one.vy + sqrt(max(0, one.vy * one.vy + 2 * g * max(0, up)))) / g
		if one.look.glide then -- на крыльях падает ровно
			left = max(0, one.vy) / g + (max(0, up) + max(0, one.vy) ^ 2 / (2 * g)) / one.look.glide.fall
			local own = one.body.own
			own.flap = if one.wind then max(0, own.flap - one.wind * dt) else own.flap + dt
			if own.flap <= 0 then
				one.wind = nil
			end
			local dip = min(one.dip or 99, one.vy)
			one.dip = dip
			if one.player ~= Env.player and one.flaps == 0 and dip < 4 and one.vy > max(dip + 12, 6) then -- чужой взмах: спускался и полетел вверх; заминка пакета так высоко не толкнёт
				one.flaps = 2
				flap(one, true)
			end
		end
		one.leap = max(one.leap, one.air / max(0.05, one.air + left))
	end
	one.landed += dt
	one.up = if one.air > 0 then up else 0
	return if one.air > 0 or not floor then base else CF(V3(base.X, floor, base.Z)) * base.Rotation
end

local function groundOf(one: One): ((Vector3) -> number)?
	return if (Env.camera().CFrame.Position - one.root.Position).Magnitude < 70 then function(p: Vector3): number
		return Mount.ground(p, 2.3, 4) or p.Y
	end else nil
end

-- Куда зверю встать, чтобы игрок оказался у его бока: игрок смотрит на зверя.
function berth(one: One, spot: CFrame): CFrame
	if one.look.berth then
		return spot * (one.look.berth :: any)(one)
	end
	local seat = one.look.seat * one.body.s
	return spot * A(0, -one.side * pi / 2, 0) * CF(-one.side * (one.look.wide + 1.05), 0, -seat.Z)
end
-- Бугор снега: w от 0 до 1 насколько вспух, shake: дрожь, k: размер. Один на всадника, убирает его part.
local function mound(one: One, at: Vector3, w: number, shake: number, k: number)
	local p = one.mound
	if w <= 0 then
		if p then
			p:Destroy()
			one.mound = nil
		end
		return
	end
	if not p then
		p = Make.part(V3(1, 1, 1), CF(at), SNOW.color, Rig.root, nil, Enum.PartType.Ball)
		;(p :: BasePart).CastShadow = false
		one.mound = p
	end
	;(p :: BasePart).Size = V3(9, 5.4, 9) * k * (0.35 + 0.65 * w)
	;(p :: BasePart).CFrame = CF(at + V3(0.12 * shake, (2.6 * w - 2.9 + 0.12 * shake) * k, 0)) * A(0.05 * shake, 0, 0.05 * shake)
end
local function blast(at: Vector3) -- снег взлетает облаком и комьями
	Fx.burst(CF(at + V3(0, 1, 0)), 22, CLOUD)
	Fx.burst(CF(at + V3(0, 1.5, 0)), 26, CHUNK)
	hear(at, "snow_out", 0.7, 0.8)
end
TOOLS.mound, TOOLS.blast = mound, blast
-- Сугроб, из которого он выпрыгнет: вспухает, трескается и лопается (mounts/Heave). Сколько рос и когда тает, дальше считает сам.
local function heap(one: One, at: Vector3, t: number)
	if t > 2 then
		mound(one, at, 0, 0, 1)
	elseif not one.hits.heap then
		one.hits.heap = true
		local k = one.look.height / 8.2
		Heave.start(one, CF(at) * one.start.Rotation, V3(8.5 * k, 4.6 * k, clamp(2.1 * one.look.nose * one.body.s + 2, 10.5 * k, 13 * k)), DIG) -- длинная морда не торчит из склона
	end
end

local OFF = 1.2 -- за сколько секунд от схода управление у игрока
-- Отходит от зверя: сильнее оттолкнулся и приземлился дальше, потом два шага. Сдвиг таза и ступней прочь от зверя, studs. aside: на сколько всего; у стены меньше.
local function aside(one: One): number
	local look = one.look
	local all = (look.leave.aside or 0) * look.k
	return if one.free then clamp(one.free - look.wide - 1.9, 0, all) else all
end
local function retreat(one: One, s: Stance.Spec, t: number)
	local all, leave = aside(one), one.look.leave
	if all <= 0 then
		return
	end
	local k = one.doll.k
	local jump = all * 0.4 * ease((t - leave.feet + 0.34) / 0.34)
	local u = clamp((t - leave.feet - 0.05) / (min(leave.long, OFF) - 0.03 - leave.feet - 0.05), 0, 1)
	local go, r, l = all * 0.6, ease(u / 0.55), ease((u - 0.45) / 0.55)
	s.hip -= V3(jump + go * ease(u), 0.16 * hill(u, 0, 0.35, 0.65, 1), 0) / k
	s.rf += V3(-jump - go * r, 0.35 * sin(pi * r), 0) / k
	s.lf += V3(jump + go * l, 0.35 * sin(pi * l), 0) / k
end
local function pushed(one: One): boolean -- игрок толкает ручку
	return one.player == Env.player and Mount.input().Magnitude > 0.1
end
-- Чужой едет по сети: его место приходит толчками. Зверь и седок идут за ним ровно, с той же скоростью.
local function calmed(one: One, floor: CFrame, dt: number): CFrame
	local _, yaw = floor:ToEulerAnglesYXZ()
	local e = one.ease
	if not e or ((floor.Position - e.p) * FLAT).Magnitude > 7 then
		e = { p = floor.Position, v = one.body.vel, yaw = yaw, w = 0 }
		one.ease = e
	end
	local s = e :: Ease
	local k = 1 - exp(-dt * 9) -- место догоняет за 0,1 с, скорость медленнее: она и держит ход ровным
	local high = floor.Y
	if one.air > 0 then -- высота в прыжке: сама летит по дуге, пакеты её только поправляют; на земле её держит снег
		local h = 1 - exp(-dt * 24)
		s.v += V3(0, if one.look.glide then 0 else -Workspace.Gravity * dt, 0)
		high = s.p.Y + s.v.Y * dt
		local off = floor.Y - high
		high += off * h
		s.v += V3(0, off * h * h / (4 * max(dt, 1e-3)), 0)
	else
		s.v = V3(s.v.X, max(0, one.vy), s.v.Z)
	end
	s.p = V3(s.p.X + s.v.X * dt, high, s.p.Z + s.v.Z * dt)
	local miss = (floor.Position - s.p) * FLAT
	s.p += miss * k
	s.v += miss * (k * k / (4 * max(dt, 1e-3)))
	s.yaw += s.w * dt
	local off = near(yaw - s.yaw)
	s.yaw += off * k
	s.w += off * (k * k / (4 * max(dt, 1e-3)))
	return CF(s.p) * A(0, s.yaw, 0)
end
local function rider(one: One, dt: number)
	local root, doll, b = one.root, one.doll, one.body
	local from = root.CFrame + (if root.Anchored then Vector3.zero else root.AssemblyLinearVelocity * dt)
	local _, yaw = from:ToEulerAnglesYXZ()
	local floor = CF(from.Position - V3(0, doll.d.stand, 0)) * A(0, yaw, 0)
	if one.player ~= Env.player and one.phase == "ride" then
		floor = calmed(one, floor, dt)
	else
		one.ease = nil
	end
	one.from = from
	one.t += dt
	local spec: Stance.Spec, o: any, name: string = nil :: any, {}, ""
	local soft = 0.24
	b.ground = groundOf(one)
	local grab: CFrame? = nil -- за что держится рука, если не там, где стоит тело
	if one.phase == "come" then
		-- Зверь бежит к игроку, игрок зовёт его, поворачивается и шагает навстречу.
		local own = one.player == Env.player
		local left = one.gap - one.t
		if not own or not one.hits.face then
			one.spot = floor * CF(0, 0, -STEP * (if own then 1 else ease(left / (one.gap * 0.5))))
		end
		one.goal = berth(one, one.spot)
		local dig = one.hits.dig
		local u = if dig then clamp((one.t - DIG) / (one.gap - DIG), 0, 1) else min(1, one.t / one.gap)
		local p, q = one.start.Position, one.goal.Position
		local base: CFrame
		if dig then
			local e, v = 1 - (1 - u) ^ 1.8, (1 - u) ^ 1.8
			local far = (q - p).Magnitude
			local a, c = p + one.start.LookVector * far * 0.35, q - one.goal.LookVector * far * 0.45
			local at = p * v ^ 3 + a * (3 * v * v * e) + c * (3 * v * e * e) + q * e ^ 3
			local way = (a - p) * (v * v) + (c - a) * (2 * v * e) + (q - c) * (e * e)
			local _, y0 = one.start:ToEulerAnglesYXZ()
			local _, y1 = one.goal:ToEulerAnglesYXZ()
			local face = if way.Magnitude > 0.5 then math.atan2(-way.X, -way.Z) else y1
			face = y0 + near(face - y0) * ease(u / 0.25)
			face += near(y1 - face) * ease((u - 0.6) / 0.4)
			base = CF(at) * A(0, face, 0)
		else -- стоял рядом
			base = Kit.way(one, u)
		end
		local at = base.Position
		local want: string? = nil
		if dig and not one.look.arrive then
			local j = (one.t - DIG) / LEAP
			heap(one, p, one.t)
			if j > 0 and not one.hits.out then
				one.hits.out = true
				blast(p)
				Sound.voice(b.rig.id, "call", p, 0.7)
			end
			if j < 1 then
				b.own.leap = clamp(0.12 + 0.88 * j, 0, 1)
				want = "air"
				base *= CF(0, -one.look.height * (1.35 * (1 - ease((j + 0.1) / 0.42)) + 0.9 * (1 - ease((j + 0.33) / 0.3))) + 3 * (one.look.hop or 1) * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			elseif not one.hits.down then
				one.hits.down = true
				b.phase = one.look.alight or one.look.touch or 0.43
				Kit.hit(b, 11 * b.s)
				puff(at, 1)
				hear(at, "land", 0.8, 0.6)
			end
		end
		local swift = if want then 0.05 else 0.16
		if one.look.arrive then
			base, want, swift = (one.look.arrive :: any)(one, base, dt, TOOLS)
		end
		one.at = base
		b.own.guest = base:PointToObjectSpace(from.Position) -- где от зверя стоит игрок: вид уберёт с дороги голову, руку или крыло
		if not one.look.arrive then -- свой приход сам решает, куда смотрит зверь
			b.own.glance = 0.5 * one.side
		end
		Kit.move(b, dt, base, want, swift, 0, if dig then nil else 0)
		if dig and want == "air" and one.t < DIG + 0.32 * LEAP then -- ещё вылетает из сугроба: лапы в снегу и должны быть
			b.o.dug = true
		end
		if left <= 0 then
			if not one.look.mound then -- иначе бугор уже под игроком, дальше его ведёт посадка
				heap(one, p, 9)
			end
			left = 0
		end
		if not one.hits.whistle and one.t > 0.27 then
			one.hits.whistle = true
			hear(from.Position, "peep", 0.72, 0.5)
		elseif not one.hits.slap and one.t > 0.86 and left > 0.3 then
			one.hits.slap = true
			hear(from.Position, "step", 1.5, 0.3)
		end
		local how
		spec, how = ((one.look.call or Saddle.call) :: any)(one, one.t, left, base.Position)
		if one.side > 0 then
			spec = Stance.flip(spec)
		end
		if how.reach > 0 then
			local hand = { at = how.at or Kit.grip(b, one.side), n = V3(0.45 * one.side, 0.85, 0.1), w = 0.92 * how.reach }
			o[if one.side < 0 then "lh" else "rh"] = hand
			if how.at2 then -- тянет обе руки
				o[if one.side < 0 then "rh" else "lh"] = { at = how.at2, n = hand.n, w = hand.w }
			end
		end
		grab = base
		one.at = base
		name, soft = "call", 0.2
		one.w, one.step = min(1, one.w + dt / 0.16), 0
	elseif one.phase == "up" then
		local t = one.t
		local base = one.goal
		local board = one.look.board
		if t > board.free then -- дальше зверь там, где корень
			base = if one.player == Env.player then floor else base:Lerp(floor, ease((t - board.free) / 0.4))
		end
		one.at = base
		local want, long = board.pose(one, t)
		Kit.move(b, dt, base, want, long, 0, 0)
		if t > board.sat and not one.hits.sat then
			one.hits.sat = true
			Kit.hit(b, board.weight * b.s)
			hear(base.Position, "land", 1.5, 0.25)
			Sound.voice(one.look.voice or b.rig.id, "soft", base.Position, 0.8)
		end
		Saddle.feel(one, dt)
		spec, o = one.look.climb(one, t, TOOLS)
		if one.side > 0 then
			spec, o.lh, o.rh = Stance.flip(spec), o.rh, o.lh
		end
		one.hands[1], one.hands[2] = if o.lh then o.lh.w else 0, if o.rh then o.rh.w else 0
		name, soft = "up", 0.2
		one.w, one.step = min(1, one.w + dt / 0.16), min(1, one.step + dt / 0.18)
		if t >= board.long or t >= max(board.sat, board.free) and pushed(one) then -- сел: ручка сразу обрывает хвост посадки
			one.phase, one.t, one.landed = "ride", 0, 9
		end
	elseif one.phase == "ride" then
		local base = flying(one, dt, floor)
		one.at = base
		local i, look = b.info, one.look
		one.calm = if i.speed > 1 or abs(b.turn) > 0.4 or one.air > 0 or one.rear > 0 then 0 else one.calm + dt
		one.tired += dt
		b.own.leap = one.leap
		if one.trick then
			one.trick += dt / one.look.trick.long
			if one.calm == 0 and (one.trick :: number) > 0.03 or one.trick :: number >= 1 then
				one.trick, one.tired, one.gesture, one.next = nil, 0, nil, b.t + 1.1
			end
		elseif one.calm > (if one.hits.twice then 0.25 else 6) and one.tired > 8 then
			one.trick, one.gesture, one.hits.twice, one.hits.cry = 0, nil, false, false
		end
		b.own.trick = one.trick or b.own.trick
		if one.trick and one.trick > one.look.trick.sound and not one.hits.cry then
			one.hits.cry = true
			Sound.voice(b.rig.id, one.look.trick.event, base.Position, 1)
		end
		-- Тяжёлый на месте не прыгает, а встаёт на дыбы и бьёт передними.
		if look.rear and (one.rear > 0 or one.air > 0 and i.speed < 6) then
			local was = one.rear
			one.rear += dt / look.rear * (if i.speed > 6 then 2 else 1)
			if was < 0.8 and one.rear >= 0.8 then
				local at = base * V3(0, 0, -2.2 * b.s)
				Kit.hit(b, 10 * b.s)
				for _, x in { -1.6, 0, 1.6 } do
					puff((base * CF(x * b.s, 0.2, -2.2 * b.s)).Position, 1.5)
				end
				hear(at, "land", 0.6, 1)
			end
			b.own.rear = min(one.rear, 1) -- остаётся 1, пока поза гаснет
			if one.rear >= 1 and one.air <= 0 then
				one.rear = 0
			end
			if one.rear > 0 then -- задние стоят на земле, хотя корень подпрыгнул
				base *= CF(0, -one.up, 0)
				one.at = base
			end
		elseif one.air > 0 then
			b.own.rear = 0
		end
		local want = if one.air > 0 or one.rear > 0 then "air" elseif one.landed < 0.24 and i.speed < 6 then "land" elseif one.trick then "trick" else nil
		Kit.move(b, dt, base, want, if want == "air" then look.loft or 0.08 elseif want == "trick" then 0.4 elseif one.landed < 0.3 then (look.settle or 0.13) else 0.24, one.vy, if one.rear > 0 then 0 else one.up)
		Saddle.feel(one, dt)
		local hands: any = {}
		spec = if look.sit then (look.sit :: any)(one, hands, dt) else Saddle.sit(one)
		local bare = table.clone(spec)
		local mode: any = if one.trick then "trick" elseif one.calm > 0.5 then "calm" else "go"
		if one.calm > 0.5 and not one.trick then
			local g = one.gesture
			if not g and b.t > one.next then
				one.skip = one.skip % #Saddle.ORDER + 1
				g = { name = if look.fidget then Saddle.fidget(one) else Saddle.ORDER[one.skip], t = 0, side = if math.random() < 0.5 then -1 else 1 }
				one.gesture = g
			end
			-- Между жестами он живёт: дышит, качается вместе со зверем, смотрит туда же.
			spec.back += V3(0.05 * sin(b.t * 2.1 - 0.5), 0.09 * sin(b.t * 0.9 + one.seed), 0.06 * sin(b.t * 0.83))
			spec.look += V3(0.35 * sin(b.t * 0.62 + one.seed), 0.08 * sin(b.t * 0.77), 0.05 * sin(b.t * 1.1))
			if g then
				g.t += dt
				local G = Saddle.GESTURE[g.name]
				local u = g.t / G.long
				if u < 1 then
					G.run(one, spec, u, g.side, hands)
				else
					one.gesture, one.next = nil, b.t + (if look.fidget then 0.3 + 1.3 * math.random() else 0.7 + math.random() * 0.8)
				end
			end
		elseif one.calm == 0 then
			local g = one.gesture
			if one.air > 0 or i.speed < 0.7 * one.look.run or one.landed < 0.6 or abs(b.turn) > 1.2 or not Saddle.GESTURE[if g then g.name else "low"] or g and not table.find(Saddle.RACE, g.name) then
				one.gesture, one.next = nil, b.t + 1.1
			elseif g then
				g.t += dt
				local G = Saddle.GESTURE[g.name]
				if g.t < G.long then
					G.run(one, spec, g.t / G.long, g.side, hands)
				else
					one.gesture, one.next = nil, b.t + 0.8 + 1.6 * math.random()
				end
			elseif b.t > one.next then
				one.skip = one.skip % #Saddle.RACE + 1
				one.gesture = { name = Saddle.RACE[one.skip], t = 0, side = if math.random() < 0.5 then -1 else 1 }
			end
		end
		if one.trick and one.look.stunt then -- что в это время делает седок, решает файл вида
			(one.look.stunt :: any)(one, one.trick, spec, hands, dt, TOOLS)
		end
		if not one.trick and next(one.props) then
			strip(one)
		end
		-- Жест или трюк оборвали на полпути (прыгнул, поехал): то, что от него осталось, гаснет за десятые доли секунды, а не за кадр.
		mode = one.gesture or mode
		local rest = one.rest
		if mode ~= rest.mode then
			for k, v in bare :: any do
				rest.left[k] = (rest.left[k] or v * 0) + (rest.add[k] or v * 0) - ((spec :: any)[k] - v)
			end
			rest.mode = mode
		end
		for k, v in bare :: any do
			rest.add[k] = (spec :: any)[k] - v
			local left = (rest.left[k] or v * 0) * exp(-dt * 11)
			rest.left[k] = left
			;(spec :: any)[k] += left
		end
		o.gap = hands
		local function grip(side: number, h: any): any
			local at = Kit.grip(b, side)
			local n = V3(0.45 * side, 0.85, 0.1)
			local pole = if look.elbow then look.elbow * V3(side, 1, 1) else nil -- куда смотрит локоть: между крыльями прижат
			if h and h.p then
				return { at = at:Lerp(h.p, h.on or 1), n = if h.n then n:Lerp(h.n, h.on or 1) else n, w = 1, pole = pole }
			end
			return { at = at, n = n, pole = pole, w = if h and h.free then 1 - h.free else 1 }
		end
		o.lh, o.rh = grip(-1, hands.lh), grip(1, hands.rh)
		for x, h in { o.lh, o.rh } do -- рука возвращается на загривок не прыжком
			local was = one.hands[x]
			h.w = clamp(h.w, was - 7 * dt, was + 7 * dt)
			local gap = h.at - Kit.grip(b, x * 2 - 3)
			local old = rest.hand[x] or gap
			gap = old + (gap - old) * (1 - exp(-dt * 20))
			rest.hand[x] = gap
			h.at += gap - (h.at - Kit.grip(b, x * 2 - 3))
			one.hands[x] = h.w
		end
		name, soft = "ride", 0.3
		one.w, one.step = min(1, one.w + dt / 0.16), 1
	elseif one.phase == "down" then
		local t = one.t
		-- На ходу слезть нельзя: зверь докатывается.
		one.at = one.goal
		local leave = one.look.leave
		local want, long = leave.pose(one, t)
		if not one.look.depart or one.look.watch then
			watch(b, one.goal, one.root.Position, t > (leave.watch or leave.off), dt) -- leave.watch: седок ещё стоит на самой голове, поворачивать её рано
		end
		Kit.move(b, dt, one.goal, want, long, 0, 0)
		Saddle.feel(one, dt)
		spec, o = one.look.slide(one, t, TOOLS)
		retreat(one, spec, t)
		if one.side > 0 then
			spec, o.lh, o.rh = Stance.flip(spec), mirror(o.rh), mirror(o.lh)
		end
		if t > leave.feet and not one.hits.feet then
			one.hits.feet = true
			puff((one.goal * CF(one.side * 2.4, 0.2, 0.5)).Position, 0.35)
			hear(one.goal.Position, "land", 1.3, 0.35)
		end
		name, soft = "down", 0.12
		one.hits.over = t >= min(leave.long, OFF) or t > leave.feet + 0.06 and pushed(one)
	end
	local at = if grab then floor else one.at
	local before: { CFrame } = {}
	local w = ease(one.w)
	local step = ease(one.step)
	if w < 1 or step < 1 then
		for i, m in one.joints do
			before[i] = m.Transform
		end
	end
	Walk.off[one.player] = if w > 0.5 and step > 0.5 then true else nil
	local hold: CFrame = (grab or at) :: any
	local function world(g: any): any
		if g then
			g.at = hold * g.at
			g.n = hold:VectorToWorldSpace(g.n)
		end
		return g
	end
	Stance.put(doll, at, Stance.turnTo(doll, name, spec, dt, soft), dt, { from = from, lh = world(o.lh), rh = world(o.rh), quick = true, sunk = one.phase == "ride" or one.phase == "come" or o.step, step = o.step, air = if one.phase == "ride" then 1 else nil })
	Heave.step(one, dt, TOOLS)
	if one.trick and one.look.wear then -- то, что лежит на седоке: ставится по телу этого кадра
		(one.look.wear :: any)(one, one.trick, TOOLS)
	end
	if w < 1 or step < 1 then
		for i, m in one.joints do
			m.Transform = before[i]:Lerp(m.Transform, if one.legs[i] then w * step else w)
		end
	end
	if one.phase == "come" and one.t >= one.gap then -- поза зова этого кадра уже стоит: посадка начнётся с неё
		one.phase, one.t = "up", 0
		one.at = one.goal
		b.own.guest = nil
		Saddle.shift(doll, one.goal:ToObjectSpace(floor))
	end
	one.shown = one.at
end

-- Сошёл: поза схода перетекает в обычную, а у кого есть прощание, сперва в него.
-- Провожает: повернулся к зверю, хлопнул по боку, машет вслед. Управление уже у игрока: шагнул, и проводы кончились.
local byes: { [Player]: { one: One, s: Stray, t: number, over: boolean, plain: boolean } } = {}
Mount.byes = byes
local function farewell(player: Player, e: any, dt: number)
	local one: One = e.one
	local root = one.root
	if all[player] or player.Character ~= one.char or not root.Parent or one.hum.Health <= 0 then
		byes[player] = nil
		return
	end
	e.t += dt
	local at = root.CFrame.Position
	local gone = (at - one.from.Position) * V3(1, 0, 1)
	if e.t > 0.1 and dt > 0 and gone.Magnitude / dt > 3 or e.t > (Saddle.BYE :: number) then
		e.over = true
	end
	one.w = clamp(one.w + (if e.over then -dt / 0.2 else dt / 0.18), 0, 1)
	one.step = max(0, one.step - dt / 0.18) -- ноги сразу отдаёт походке
	one.from = root.CFrame
	if e.over and one.w <= 0 then
		byes[player] = nil
		return
	end
	local floor = floorOf(one)
	local to = ((e.s :: any).shown or e.s.at) :: CFrame
	local spec: Stance.Spec, o: any = Stance.of({}), {}
	if not e.plain then
		spec, o = Saddle.bye(one, e.t, floor:PointToObjectSpace(to.Position))
	end
	local before: { CFrame } = {}
	for i, m in one.joints do
		before[i] = m.Transform
	end
	Stance.put(one.doll, floor, Stance.turnTo(one.doll, "bye", spec, dt, 0.2), dt, { from = root.CFrame, lh = o.lh, rh = o.rh, quick = true, sunk = true })
	local w, step = ease(one.w), ease(one.step)
	for i, m in one.joints do
		m.Transform = before[i]:Lerp(m.Transform, if one.legs[i] then w * step else w)
	end
end
-- Куда уйти пешком: не в стену и не в камеру. Поворот от морды.
local AWAY = { 0.3, -0.3, 0.8, -0.8, 1.4, -1.4, 2.1, -2.1, 3 }
local function way(one: One): number
	local at, best, turn = one.goal * CF(0, 3, 0), -1e9, 0.3
	local eye = (Env.camera().CFrame.Position - at.Position) * FLAT
	for _, off in AWAY do
		local face = at * A(0, off * one.side, 0)
		local out = face.LookVector
		local open = boxed(face, V3(2 * (one.look.wide or 1.5) + 0.6, 3, 1), out * 26) or 26
		local score = open - 2 * abs(off)
		if one.player == Env.player then
			score -= 3 * max(0, 11 - (eye - out * clamp(eye:Dot(out), 0, 26)).Magnitude)
		end
		if score > best then
			best, turn = score, off * one.side
		end
	end
	return turn
end
local STAY = 0.5 -- столько прощается на месте
local function toward(s: Stray): Vector3 -- где сейчас сошедший
	local char = s.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root then (root :: BasePart).Position else s.at * V3(0, 0, -9)
end
local function finish(one: One) -- игрок на земле: дальше зверь сам
	local s: Stray = { player = one.player, text = one.text or "", body = one.body, at = one.goal, t = 0, v = 0, turn = way(one), side = one.side, fresh = true }
	table.insert(strays, s)
	part(one, true)
	if one.doll.spec and one.root.Parent then
		Saddle.shift(one.doll, floorOf(one):ToObjectSpace(one.at))
		local spec = one.doll.spec :: Stance.Spec -- сальто и развороты считались от нуля: лишние обороты снимаются, иначе он раскрутился бы назад
		local lean = spec.lean
		local yaw = near(lean.Y) - lean.Y
		spec.lean = V3(near(lean.X), near(lean.Y), near(lean.Z))
		spec.look += V3(yaw, 0, 0)
		spec.lt += V3(yaw, 0, 0)
		spec.rt -= V3(yaw, 0, 0)
		one.w, one.step, one.from = 1, 1, one.root.CFrame
		local plain = not one.look.bye or one.player == Env.player and after ~= nil
		byes[one.player] = { one = one, s = s, t = 0, over = plain, plain = plain }
	end
end
local function begin(one: One) -- слезает: зверь остаётся, где встал
	one.phase, one.t, one.goal, one.gesture, one.trick = "down", 0, one.at, nil, nil
	one.hits.feet = false
	if one.player == Env.player then
		hold(one, true)
	end
end

-- Во сколько раз реже считать чужого: своего и ближних каждый кадр, вдали через один, за спиной почти никогда.
local function rarity(one: One): number
	if one.player == Env.player or one.phase ~= "ride" or Env.film then
		return 1
	end
	local seen = Env.camera().CFrame:PointToObjectSpace(one.root.Position)
	local far = seen.Magnitude
	return if seen.Z > 14 then 12 elseif far < 120 then 1 elseif far < 220 then 2 elseif far < 330 then 3 else 6
end
Mount.rarity = rarity
local function spring(x: number, v: number, to: number, w: number, dt: number): (number, number) -- без рывка с места и без перелёта
	local e, gone = x - to, exp(-w * dt)
	local c = (v + w * e) * dt
	return to + (e + c) * gone, (v - w * c) * gone
end
-- slip: корень переставили на место схода, а камера доезжает туда сама. Сдвиг Roblox считает в осях корня.
local function aim(l: any)
	l.hum.CameraOffset = V3(0, l.high + l.soar, 0) + l.root.CFrame:VectorToObjectSpace(l.slip)
end
local function gaze(dt: number)
	local one = mine()
	if one and one.phase == "come" and one.t < one.gap - (one.look.early or 1.1) or Env.film then -- отходит заранее: зверь уже рядом, когда встаёт
		one = nil
	end
	local l = lens
	if one and (not l or l.hum ~= one.hum) then
		local p = Env.player
		local out = (Env.camera().CFrame.Position - one.root.Position - V3(0, 1.5, 0)).Magnitude
		local new: Lens = { hum = one.hum, root = one.root, look = one.look, s = one.body.s, min = if l then l.min else p.CameraMinZoomDistance, max = if l then l.max else p.CameraMaxZoomDistance, from = clamp(out, 4, 60), high = 0, hv = 0, far = 0, fv = 0, dist = out, soar = 0, slip = Vector3.zero, sv = Vector3.zero }
		l, lens = new, new
	end
	if not l then
		return
	end
	local small = Env.view().Y < 500 -- телефон: хвост и круп закрывали бы дорогу, поэтому выше
	local high, far, soar, quick, rise = 0, 0, 0, 3.4, 5
	if one then
		l.look, l.s = one.look, one.body.s
		if one.phase ~= "down" then
			quick = 4.7 / ((one.look.early or 1.1) + 0.5 * one.look.board.long) -- отъезд растянут до середины посадки
			rise = 5 / one.look.board.long
		end
		if one.phase == "up" or one.phase == "ride" then -- поднимается вместе с игроком, а не раньше
			high = (if one.look.tall then (one.look.tall :: any)(one) else one.look.seat.Y * one.body.s) - 0.7 + (if small then 1 else 0)
			soar = if one.trick then one.body.own.soar or 0 else 0 -- soar: зверь в трюке взлетел сам, камера провожает
		end
		far = 1
	else
		for _, s in strays do -- отъезд держится, пока зверь рядом: иначе он вставал во весь экран
			if s.player == Env.player and (s.at.Position - l.root.Position).Magnitude < 22 then
				far = 1
			end
		end
	end
	l.high, l.hv = spring(l.high, l.hv, high, rise, dt)
	l.far, l.fv = spring(l.far, l.fv, far, if one then quick else 2.6, dt)
	l.soar += (soar - l.soar) * (1 - exp(-dt * 3.2))
	if not one and (not l.hum.Parent or l.far < 0.01 and l.high < 0.02) then
		blur()
		return
	end
	local ride = max(l.from, (l.look.zoom or 17) + (if small then 2.5 else 0.5))
	local free = one ~= nil and one.phase == "ride" and l.far > 0.985 -- уже отъехала: дальше колесо и щипок у игрока
	if free then
		l.want = l.now or l.want
	end
	l.dist = l.from + ((l.want or ride) - l.from) * l.far
	local gone = (l.sv + l.slip * 6.5) * dt
	l.slip, l.sv = (l.slip + gone) * exp(-6.5 * dt), (l.sv - gone * 6.5) * exp(-6.5 * dt)
	aim(l)
	if l.max then -- в седле игрок приближает и отдаляет сам; уходя, камера возвращается туда, где была
		local near = min(ride, max(l.look.nose * l.s + 4, 0.55 * (l.look.zoom or 17))) -- ближе камера окажется в шерсти
		Env.player.CameraMinZoomDistance = min(if free then near else l.dist, l.max)
		Env.player.CameraMaxZoomDistance = if one then l.max else max(l.min, min(l.max, l.dist + 0.05))
	end
end
function Mount.pose(dt: number)
	for _, one in all do
		if one.root.Parent then
			one.owed += dt
			local rare = rarity(one)
			if rare == 1 or one.owed > (rare - 0.5) / 60 then -- своего и ближних каждый кадр, сколько бы их ни было в секунде: на пропущенном игрок мигал бы стоя
				local since = os.clock()
				Env.safe(rider, one, min(one.owed, 0.2))
				Turn.done(since)
				one.owed, one.seen = 0, rare < 10
				if rare > 1 then
					for i, m in one.joints do
						one.kept[i] = m.Transform
					end
				end
			elseif one.kept[1] then -- поза прежняя: Roblox каждый кадр ставит суставы заново
				for i, m in one.joints do
					m.Transform = one.kept[i]
				end
			end
			if one.hits.over then
				finish(one)
			end
		end
	end
	for player, e in byes do
		Env.safe(farewell, player, e, dt)
	end
	for i = #strays, 1, -1 do
		local s = strays[i]
		if s.fresh then -- в этом кадре его уже двигал сход: второй раз было бы рывком
			s.fresh = false
			continue
		end
		local b, look = s.body, s.body.look
		s.t += dt
		if look.depart then -- уходит по-своему
			local own: any = s
			if look.watch then -- до скольких секунд прощания смотрит на игрока
				watch(b, s.at, toward(s), s.t < look.watch, dt)
			end
			local base, want, swift, gone = (look.depart :: any)(own, dt, TOOLS)
			b.ground = nil
			Kit.move(b, dt, base, want, swift)
			own.shown = b.base
			if gone then
				drop(b)
				table.remove(strays, i)
			end
			continue
		end
		local go = s.t - STAY
		watch(b, s.at, toward(s), go < 0.2, dt)
		if go > 0 then
			s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.2 else 0.72), s.v + 30 * dt)
			local curve = clamp(s.turn * 6, -4.5, 4.5) * min(1, go / 0.2) * dt
			s.turn -= curve
			s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
		end
		local dive = clamp((go - 1.15) / 0.4, 0, 1)
		if dive > 0 and not (s :: any).dug then
			(s :: any).dug = true
			puff((s.at * CF(0, 0, -3)).Position, 1.3)
			hear(s.at.Position, "snow_hit", 0.7, 0.6)
		end
		b.own.leap = 0.55 + 0.5 * dive
		b.ground = nil
		Kit.move(b, dt, s.at * CF(0, 2.2 * sin(pi * min(1, dive * 1.4)) - 11 * dive * dive, 0) * A(-1.1 * ease(dive), 0, 0), if dive > 0 then "air" else nil, if dive > 0 then 0.1 else 0.3)
		;(s :: any).shown = b.base
		if dive >= 1 then
			drop(b)
			table.remove(strays, i)
		end
	end
end

---------------------------------------------------------------------------
-- Управление своим
---------------------------------------------------------------------------
local ride = { v = 0, w = 0, yaw = 0, shy = 0, pass = 0, on = false }
local view: { cam: CFrame?, k: number, up: number, side: number, way: number, last: Vector3?, own: boolean, turn: number } = { turn = 0, cam = nil, k = 1, up = 0, side = 0, way = 1, last = nil, own = false }
local function drive(dt: number)
	if view.cam then -- обзор считает камеру от прошлого кадра: ему возвращается его собственная
		if not World.indoors then -- над яйцом камера уже чужая
			Env.camera().CFrame = view.cam :: CFrame
		end
		view.cam = nil
	end
	local one = mine()
	local left = byes[Env.player]
	if not one and left and not left.over then -- провожает: поворачивается вслед, пока игрок сам не пошёл
		if Mount.input().Magnitude > 0.1 or left.one.hum.Health <= 0 then
			left.over = true
		else
			local root = left.one.root
			local to = ((((left.s :: any).shown or left.s.at) :: CFrame).Position - root.Position) * FLAT
			local _, yaw = root.CFrame:ToEulerAnglesYXZ()
			local miss = near(math.atan2(-to.X, -to.Z) - yaw)
			if left.t < 1.9 and abs(miss) > 0.25 then
				local pace = left.one.hum.WalkSpeed
				Mount.move(left.one, 0, 0, yaw + clamp(miss * (1 - exp(-dt * 8)), -6 * dt, 6 * dt))
				left.one.hum.WalkSpeed = pace -- шаг уже отдан игроку: без этого он остался бы стоять
			end
		end
	end
	if not one or one.hum.Health <= 0 or snowed() then -- снеговик стоит на месте, пока зверь не убежал
		if one and one.hum.Health > 0 then
			one.hum.WalkSpeed = 0
		end
		ride.on = false
		return
	end
	local root, hum, look = one.root, one.hum, one.look
	params.FilterDescendantsInstances = men()
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	if one.phase == "come" then
		-- Поворачивается к зверю, а если там стена, то туда, где есть место.
		if not one.hits.face then
			one.hits.face = true
			local to = (one.start.Position - root.Position) * FLAT
			local first = if to.Magnitude > 1 and not one.hits.dig then math.atan2(-to.X, -to.Z) else yaw
			one.want = first
			for _, turn in { 0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, pi } do
				local at = CF(root.Position - V3(0, 1, 0)) * A(0, first + turn, 0)
				if not blocked(at.Position, at.LookVector * ((look.room or look.wide * 2 + 3) + STEP)) and not blocked((at * CF(0, 0, -3)).Position, at.RightVector * 6) and not blocked((at * CF(0, 0, -3)).Position, at.RightVector * -6) then
					one.want = first + turn
					break
				end
			end
		end
		if not one.hits.dock then -- сюда игрок шагнёт
			one.hits.dock = true
			one.spot = CF(root.Position - V3(0, one.doll.d.stand, 0)) * A(0, one.want, 0) * CF(0, 0, -STEP)
		end
		if one.t > 0.3 then -- сперва голова, потом корпус
			local turn = near(one.want - yaw)
			yaw += clamp(turn * (1 - exp(-dt * 9)), -7 * dt, 7 * dt)
		end
		local left = one.gap - one.t
		local go = (one.spot.Position - root.Position) * FLAT
		go = if left < 0.62 then go / max(left - 0.06, 0.05) else Vector3.zero
		if go.Magnitude > 8 then
			go = go.Unit * 8
		end
		Mount.move(one, go.X, go.Z, yaw)
		ride.on = false
		return
	elseif one.phase == "up" then
		one.want = 0
		local to = one.goal
		local board = look.board
		if one.t > board.root then -- корень уезжает под седло, тело в это время ведёт поза
			local u = ease((one.t - board.root) / (board.free - board.root - 0.1))
			local a = one.hits.root and one.start or root.CFrame
			one.hits.root = true
			one.start = a
			local p = a.Position:Lerp(V3(to.X, a.Y, to.Z), u)
			local _, y0 = a:ToEulerAnglesYXZ()
			local _, y1 = to:ToEulerAnglesYXZ()
			root.CFrame = CF(p.X, root.Position.Y, p.Z) * A(0, y0 + near(y1 - y0) * u, 0)
			if not Env.test then
				hum:Move(Vector3.zero)
			end
		else
			Mount.move(one, 0, 0, yaw)
		end
		ride.on = false
		return
	elseif one.phase == "down" then
		local seat = look.seat * one.body.s
		local spot = one.goal * CF(one.side * aside(one), 0, 0) * (if look.spot then (look.spot :: any)(one) else CF(one.side * (look.wide + 1.15), 0, seat.Z) * A(0, one.side * pi / 2, 0))
		if one.t > look.leave.off and not one.hits.off then
			one.hits.off = true
			local was = root.Position
			root.CFrame = spot + V3(0, one.doll.d.stand, 0)
			if lens then
				lens.slip += (was - root.Position) * FLAT
				aim(lens)
			end
		end
		if one.hits.off then
			local _, y = spot:ToEulerAnglesYXZ()
			Mount.move(one, 0, 0, y)
		else
			Mount.move(one, 0, 0, yaw)
		end
		ride.on = false
		return
	end
	if not ride.on then
		ride.on, ride.v, ride.w, ride.shy, ride.pass, ride.yaw = true, 0, 0, 0, 0, yaw
		hold(one, false)
	end
	local free = one.air <= 0
	local want = if stop or World.indoors or Env.build then Vector3.zero else Mount.input() -- открывается яйцо или идёт стройка: зверь стоит под игроком и ждёт
	local push = min(1, want.Magnitude)
	local top = look.run * (if push > 0.85 then 1 else push / 0.85)
	local miss = 0
	if push > 0.1 then
		miss = near(math.atan2(-want.X, -want.Z) - ride.yaw)
		if abs(miss) < 1.2 then -- уперся носом в столб или угол, а игрок жмёт туда же: сам обходит
			miss += ride.pass
		end
		top *= clamp(1.25 - abs(miss) * 0.55, 0.12, 1)
		if ride.v < 4 and abs(miss) > 0.9 then -- с места сначала поворачивается
			top = 1.5
		end
	else
		top = 0
	end
	one.want = miss
	local fast = clamp(ride.v / look.run, 0, 1)
	local rate = (look.turn or 1) * (6.6 - 2.9 * fast) * (if free then 1 elseif look.glide then 0.8 else 0.55)
	local spin = clamp(miss * 9, -rate, rate)
	ride.w += clamp(spin - ride.w, -48 * dt, 48 * dt) -- раскручивается, а не щёлкает
	local wing = if free then nil else look.glide
	if wing then
		ride.v += clamp(top - ride.v, -26 * dt, 22 * dt)
		if not Env.test then
			local now = root.AssemblyLinearVelocity
			local vy = Mount.fall(now.Y, dt)
			if vy then -- тяжесть успеет прибавить своё ещё в этом кадре
				root.AssemblyLinearVelocity = V3(now.X, vy + (if vy < now.Y then 0 else Workspace.Gravity * dt / 2), now.Z)
			end
		end
	end
	if free then
		ride.v += clamp(top - ride.v, -(if top < 1 then 72 else 46) * dt, (if ride.v < 12 then 62 else 38) * dt)
	end
	-- Упор по зверю, а не по игроку: короб от колен до плеч во всю ширину. Морда в стену не входит, у стены он сбавляет ход и отворачивает голову.
	local at = CF(root.Position) * A(0, ride.yaw, 0)
	local long, half = look.nose * one.body.s, look.wide + 0.6
	local plot = Env.player:GetAttribute("Plot") :: number?
	local spot = if plot then Plots.yard(plot):PointToObjectSpace(root.Position) else nil
	if spot and abs(spot.X) < 48 and spot.Z > -14 and spot.Z < Plots.LONG + 2 then -- в своём дворе между вещами и в проходе под аркой тесно: края широких задевают, иначе не проехать
		-- Морда уже за проходом: там щиты и столбы, ширина растёт вместе с тем, сколько зверя вышло.
		local nose = abs(Plots.yard(plot :: number):PointToObjectSpace((at * CF(0, 0, -long)).Position).X)
		half = min(half, 2.3 + max(0, half - 2.3) * clamp((nose - 48) / (0.8 * long), 0, 1))
	end
	local low, high = 1.7 - one.doll.d.stand, 0.8 * look.height - one.doll.d.stand
	if not free and look.glide then -- летит: упирается во всё, что выше пяти от места толчка, и на крышу с забора не попадёт
		low = min(low, (one.lift or root.Position.Y) + 5 - root.Position.Y)
	end
	local mid, tall = V3(0, (low + high) / 2, 0), high - low
	local reach = long + ride.v * 0.22 + 2.5
	local ahead, post = boxed(at + mid, V3(half * 2, tall, 0.4), at.LookVector * reach)
	for _, x in { -0.8, 0, 0.8 } do
		ahead = less(ahead, blocked((at * CF(x * half, 0.3, 0)).Position, at.LookVector * reach))
	end
	local side, shy, tight, pinch = 0, 0, 0, 0
	local tight0 = ahead ~= nil and ahead - long < 1.5 -- морда у стены и бок у стены: ждать нечего, пятится раньше
	for _, x in { -1, 1 } do
		local span = V3(0.4, tall, long * 1.1)
		local from = at * CF(0, mid.Y, -long * 0.47)
		local gap = less(boxed(from, span, at.RightVector * x * (half + 2.2)), blocked((at * CF(0, 0.3, -1.5)).Position, at.RightVector * x * (half + 2.2)))
		if gap then
			gap -= half
			if gap < 0 then
				pinch += 1
			end
			side -= x * clamp((0.3 - gap) * 9, 0, 7)
			shy += x * clamp(1 - gap / 2.2, 0, 1) -- влево плюс
			if ride.w * x < 0 then -- мордой в стену не машет
				local most = max(0, (gap - 0.1) * 9 / long)
				ride.w = clamp(ride.w, -most, most)
				if gap < (if tight0 then 1.2 else 0.3) and abs(miss) > 0.6 then -- длинному не развернуться: сдаёт назад и доворачивает
					ride.v = min(ride.v, max(-6, ride.v - 60 * dt))
				end
			end
		end
	end
	if ahead then
		local room = ahead - long
		tight = clamp(1 - room / 3, 0, 1)
		if room < -0.2 and blocked((at * CF(0, 0.3, 0)).Position, -at.LookVector * (long * 0.7 + 1)) then -- сзади тоже стена
			room = 0
		end
		ride.v = min(ride.v, max(-9, room * (if room < 0 then min(14, 0.8 / dt) else 6)))
	end
	if pinch == 2 then -- зажат с двух сторон: щель уже его, пятится
		ride.v = min(ride.v, -4)
	end
	if tight > 0 and shy == 0 then -- стена прямо перед носом: смотрит туда, где просторнее
		local l = blocked((at * CF(0, 0.3, 0)).Position, (at * A(0, 0.7, 0)).LookVector * (long + 6)) or 99
		local r = blocked((at * CF(0, 0.3, 0)).Position, (at * A(0, -0.7, 0)).LookVector * (long + 6)) or 99
		if abs(l - r) < 0.5 then -- столб: уходит от его середины, а если она против носа, то в прежнюю сторону
			local x = if post then at:PointToObjectSpace(post.Position).X else 0
			shy = if abs(x) > 0.1 then math.sign(x) elseif ride.shy < 0 then -1 else 1
		else
			shy = if l > r then 1 else -1
		end
	end
	-- Обходит только то, у чего рядом пусто: перед стеной луч вбок тоже упирается, и зверь просто стоит.
	local pass = 0
	if tight > 0.2 and push > 0.1 then
		local skew = (long + 5) / 0.765 -- косой луч достаёт до той же стены, что и прямой
		local way = if ride.pass ~= 0 then math.sign(ride.pass) else math.sign(shy)
		if way ~= 0 and not blocked((at * CF(-way * 0.8 * half, 0.3, 0)).Position, (at * A(0, 0.7 * way, 0)).LookVector * skew) then
			pass = way
		elseif way ~= 0 and not blocked((at * CF(way * 0.8 * half, 0.3, 0)).Position, (at * A(0, -0.7 * way, 0)).LookVector * skew) then
			pass = -way
		end
	end
	ride.pass += (0.9 * pass - ride.pass) * (1 - exp(-dt * (if pass ~= 0 then 8 else 3)))
	if abs(ride.pass) < 0.02 then
		ride.pass = 0
	end
	ride.shy += (clamp(shy, -1, 1) * max(tight, 0.35 * abs(shy)) - ride.shy) * (1 - exp(-dt * 7))
	one.body.own.shy = ride.shy
	ride.yaw += ride.w * dt
	local v = at.LookVector * ride.v + at.RightVector * side
	Mount.move(one, v.X, v.Z, ride.yaw)
	if stop and ride.v < 1.5 and one.air <= 0 then
		stop = false
		if Env.player:GetAttribute("Mount") ~= nil then
			Net.Send("Mount.Off")
		end
		dead[one.player] = one.text or ""
		one.side = -1
		local spot = one.at * CF(0, 2, 0)
		local far = (look.off or look.wide + 2.6) + (look.leave.aside or 0) * look.k
		local gap = blocked(spot.Position, -spot.RightVector * far)
		if gap then
			local other = blocked(spot.Position, spot.RightVector * far)
			if not other or other > gap then
				one.side, gap = 1, other
			end
		end
		one.free = gap -- сколько там свободно, nil: хватает
		begin(one)
	end
end
Mount.drive = drive
function Mount.shift(yaw: number) -- переставили: едет заново отсюда
	ride.v, ride.w, ride.shy, ride.pass, ride.yaw = 0, 0, 0, 0, yaw
end

-- Камера не заходит в стены, дома и горы: ищет место выше, а если и там тесно, подъезжает. Сама возвращается плавно.
local SIDE, LOWER = 0.72, 0.17 -- на трюке: вбок на 41 градус и ниже на 10; swing вида: на сколько вбок у него
local TURN = 0.5 -- за сколько до посадки камера пошла вбок; раньше нельзя: прошла бы сквозь идущего зверя
local function turnEye(dt: number, one: One?, cam: Camera)
	local l = lens
	local come = one and one.phase == "come" and one.hits.dock
	if not come and (not l or one and one.phase == "come") or Env.film or not Env.test and cam.CameraType ~= Enum.CameraType.Custom then
		view.k, view.up, view.side, view.last = 1, 0, 0, nil
		return
	end
	local look = if l then l.look else (one :: One).look
	local focus = (if l then l.root else (one :: One).root).Position + V3(0, 1.5 + (if l then l.high + l.soar else 0) - 4 * (1 - (look.close or 1)) * view.side, 0)
	local out = cam.CFrame.Position - focus
	local far = out.Magnitude
	if far < 1 then
		return
	end
	params.FilterDescendantsInstances = men()
	local dir = out / far
	local right = cam.CFrame.RightVector
	-- Трюк сзади не прочесть: камера сама отходит вбок и ниже, к концу возвращается. Игрок повернул обзор: уступает сразу и до конца трюка не лезет.
	local u = one and one.phase == "ride" and one.trick or nil
	local board: number? = nil -- доля пути камеры на посадке
	if one and (come or one.phase == "up") then
		local t = (if come then one.t - one.gap else one.t) + TURN
		board = if t > 0 then t / (TURN + 0.4 * one.look.board.long) else nil
	end
	if not u and not board then
		view.own, view.turn = false, 0
	elseif view.last and cam.CFrame.LookVector:Dot(view.last) < 0.99995 then
		view.own = true
	end
	if one and board and not view.own then -- пока зверь подходит и игрок садится, взгляд заходит за круп с той стороны, где игрок: видно его, ногу через спину и голову зверя; к концу встаёт за спину. Игрок повернул обзор сам: не лезет
		local now = ease(board)
		local miss = near(math.atan2(-one.goal.LookVector.X, -one.goal.LookVector.Z) + one.side * (one.look.board.view or 0.65) - math.atan2(dir.X, dir.Z))
		if view.turn == 0 and abs(miss) > 2.9 then -- смотрит в морду: оба пути равны, идёт туда, где просторнее
			miss = near(miss + 0.3 * one.side) - 0.3 * one.side
		end
		local k = if now >= 1 then 1 - exp(-dt * 12) else clamp((now - view.turn) / (1 - view.turn), 0, 1)
		view.turn = max(0.001, now)
		local swing = A(0, miss * k, 0)
		cam.CFrame = CF(focus) * swing * CF(-focus) * cam.CFrame
		dir, right = swing * dir, swing * right
	end
	view.last = cam.CFrame.LookVector
	if not l then
		return
	end
	if one and u and u < 0.05 and view.side < 0.02 then -- с какой стороны просторнее, с той и смотрит
		local most: number = (look :: any).swing or SIDE
		local _, yaw = one.at:ToEulerAnglesYXZ()
		local off = near(math.atan2(dir.X, dir.Z) - yaw) -- откуда уже смотрит: 0 сзади, плюс справа
		local function turn(x: number): number -- сколько ещё зайти вбок; кто и так смотрит сбоку, остаётся там
			return x * clamp(max(most, 0.72) + 0.2 - x * off, 0, most)
		end
		local function room(x: number): number
			local hit = Workspace:Spherecast(focus, 1.2, A(0, turn(x), 0):VectorToWorldSpace(dir) * far, params)
			return if hit then hit.Distance else far
		end
		local side = if abs(off) > 0.25 then math.sign(off) else look.way or 1 -- вид сам говорит, с какого бока его лучше видно
		local way = if room(side) >= room(-side) then side else -side
		view.way = turn(way)
		one.body.own.view = way -- с какого бока смотрит игрок: 1 справа
	end
	local to = if u and not view.own then hill(u, 0, 0.02, 0.86, 0.88) else 0
	view.side += (to - view.side) * (1 - exp(-dt * (if view.own then 7 else 4)))
	far *= 1 - (1 - (look.close or 1)) * view.side -- на трюке ближе: на телефоне зверь мелкий
	if view.side > 0.003 then
		local turned = A(0, view.way * view.side, 0)
		right = turned:VectorToWorldSpace(right)
		dir = CFrame.fromAxisAngle(right, LOWER * view.side):VectorToWorldSpace(turned:VectorToWorldSpace(dir))
	end
	local function free(up: number): number
		local d = CFrame.fromAxisAngle(right, -up):VectorToWorldSpace(dir)
		local room, skip = far, false
		for _ = 1, 4 do
			local hit = Workspace:Spherecast(focus, 1.2, d * far, params)
			if not hit then
				break
			end
			local o = hit.Instance
			if not (o:IsA("Part") and (o :: Part).Shape == Enum.PartType.Cylinder and o.Size.Y < 5) then
				room = max(1.5, hit.Distance - 0.3)
				break
			end
			skip = true
			params:AddToFilter(o) -- столбы и фонари не в счёт, но то, что за ними, в счёт
		end
		if skip then
			params.FilterDescendantsInstances = men()
		end
		return room
	end
	local need = min(far, look.nose * l.s + 4) -- ближе камера окажется в шерсти
	local best, up = free(0), 0
	if best < need then
		for _, u in { 0.3, 0.55, 0.8, 1.05 } do
			local room = free(u)
			if room > best + 0.5 then
				best, up = room, u
			end
			if best >= need then
				break
			end
		end
	end
	view.up += (up - view.up) * (1 - exp(-dt * (if up > view.up then 9 else 2.5)))
	local k = min(best, free(view.up)) / far
	view.k = if k < view.k then min(k + (view.k - k) * exp(-dt * 22), k + 0.5 / far) else view.k + (k - view.k) * (1 - exp(-dt * 2.5))
	if view.k < 0.995 or view.up > 0.01 or view.side > 0.003 then
		view.cam = cam.CFrame
		local d = CFrame.fromAxisAngle(right, -view.up):VectorToWorldSpace(dir)
		cam.CFrame = CFrame.lookAt(focus + d * far * view.k, focus)
	end
end

function Mount.eye(dt: number)
	local one, cam = mine(), Env.camera()
	local l = lens
	if l and not Env.film and not World.indoors and cam.CameraType == Enum.CameraType.Custom then
		l.now = (cam.CFrame.Position - l.root.Position - V3(0, 1.5 + l.high + l.soar, 0)).Magnitude
	end
	turnEye(dt, one, cam)
	unveil(if Env.film then nil else one, cam.CFrame.Position, dt)
end

Mount.base = function(): CFrame? -- где камера игрока, пока её не сдвинул Mount.eye
	return view.cam
end

-- На крыльях (glide в файле вида): падает не быстрее fall, у земли ещё тише, второе нажатие толкает вверх, выше over от места толчка не поднимается. Отдаёт скорость по высоте или nil.
function Mount.fall(vy: number, dt: number): number?
	local one = mine()
	local w = one and one.look.glide
	if not one or not w or one.phase ~= "ride" or one.air <= 0 then
		return nil
	end
	local lift = one.lift or one.root.Position.Y
	local up = one.root.Position.Y - one.doll.d.stand - lift
	if one.flaps == 1 then
		one.flaps = 2
		vy = w.flap
		flap(one, true)
	end
	vy = min(vy, sqrt(2 * Workspace.Gravity * max(0, w.over - up)))
	if vy < 0 then
		local most = w.fall * (0.55 + 0.45 * ease((one.up - 1) / 4))
		one.sink = max(vy, (one.sink or 0) - 45 * dt, -most) -- крылья подхватывают плавно, а не щелчком
		return one.sink
	end
	one.sink = 0
	return vy
end
local twice = 0
function Mount.jump()
	local one = if World.indoors or Env.build then nil else mine()
	if one and one.phase == "ride" and one.look.glide and one.air > 0.22 and (one.flaps or 1) == 0 then
		one.flaps = 1 -- ещё взмах, один на прыжок: исполнит Mount.fall
	elseif one and one.phase == "ride" and one.air > 0.12 and one.air - twice > 0 then
		one.hits.twice = true -- второй прыжок в воздухе: завоет, когда сядет и встанет
	end
end

-- Одна кнопка «Слезть» в седле, пока стоит, на том же месте и на той же клавише, что «Верхом». «Верхом» у зверя показывает Yard, у вещей лагеря кнопки Place: они важнее.
local shows, showing, idle = 0, false, 0
local LEAVE: { Ask.More } = { { id = "ride", pic = "ride_off", say = "mount_off", act = function()
	Mount.press()
end } }
local function invite(dt: number)
	local one, char = mine(), Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local others = Ask.shows ~= shows
	idle = if one and one.phase == "ride" and one.body.info.speed < 1 and one.air <= 0 and not stop then idle + dt else 0
	local taught = Hud.learning and Hud.step == 3 -- новичка ведёт обучение: у ящика он слезет сам, «Слезть» только сбила бы
	if others or not root or not one or idle < 0.6 or taught or not Hud.free() or Env.egg then -- у готового яйца клавиша открывает его
		if showing and not others then
			Ask.hide()
		end
		showing, shows = false, Ask.shows
		return
	end
	showing = true
	Ask.show(one.body.rig.id, one.at, one.look.height * 0.7, one.look.height * 0.5, root.Position, dt, nil, nil, LEAVE)
	shows = Ask.shows
end

-- Пока на нём едут или он убегает, другого такого же ни во дворе, ни на дорожке нет.
local function hide(player: Player, text: string)
	local m = Marks.read(text)
	if m then
		Marks.away[player] = { role = m.role }
	end
end
---------------------------------------------------------------------------
-- Каждый кадр перед показом
---------------------------------------------------------------------------
function Mount.update(dt: number)
	params.FilterDescendantsInstances = men()
	local eye = Env.camera().CFrame.Position
	for _, player in Env.players() do
		local text = player:GetAttribute("Mount") :: string?
		local char = player.Character
		local one = all[player]
		if text ~= dead[player] then
			dead[player] = nil
		end
		if one and (one.char ~= char or not one.root.Parent or one.hum.Health <= 0) then
			part(one)
			one = nil :: any
		end
		local away = player:GetAttribute("Running") == true or not char or ((char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart or Rig.root) :: any).ClassName == "Folder"
		if one then
			if away then
				part(one)
			elseif text ~= one.text and one.phase ~= "down" and dead[player] == nil then
				local m = Marks.read(text)
				if m and one.mark and m.at == one.mark.at then -- подрос под седлом
					one.text, one.mark = text, m
				elseif one.phase == "come" then
					finish(one)
				elseif ((player:GetAttribute("Snowman") :: number?) or 0) > Mount.now() then -- слепили снеговика: слезать некогда, зверь убегает
					one.goal = one.at
					finish(one)
				elseif one.phase == "ride" and (one.body.info.speed > 3 or one.air > 0) and one.late < 1 then -- докатывается
					one.late += dt
					stop = stop or player == Env.player
				else
					stop = false
					begin(one)
				end
			end
		elseif text and not away and char and not dead[player] then
			local m = Marks.read(text)
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m and root and (player == Env.player or (root.Position - eye).Magnitude < FAR) then
				meet(player, char, text, m)
			end
		end
	end
	for player, one in all do
		if not player.Parent and not Env.test then
			part(one)
		elseif one.body.base and (one.seen or one.owed == 0) then -- за спиной тело переставляется вместе с позой
			local at = one.at
			if one.phase == "ride" and not one.root.Anchored then -- тело ставится туда, где корень стоит в этом кадре
				at += one.root.Position - one.from.Position
			end
			Kit.place(one.body, at)
		end
	end
	for _, s in strays do
		if s.body.base then
			Kit.place(s.body, s.body.base :: CFrame)
		end
	end
	table.clear(Marks.away)
	for _, s in strays do
		hide(s.player, s.text)
	end
	for player, one in all do
		hide(player, one.text or "")
	end
	local uid = after
	if uid and not mine() then -- пересаживается: второго зовёт, когда первый уже ушёл
		local there = false
		for _, s in strays do
			there = there or s.player == Env.player
		end
		if not there and os.clock() - asked > 1 then
			after = nil
			Mount.press(uid)
		end
	end
	invite(dt)
	Env.safe(gaze, dt)
end

function Mount.init()
	Hud.unride = function() -- слезть: обучение ссаживает у ящика
		if mine() then
			Mount.press()
		end
	end
	Yard.ride = function(uid: string)
		Mount.press(uid)
	end
	local under = Snow.under
	Snow.under = function(dt: number)
		if under then
			Env.safe(under, dt)
		end
		Mount.pose(dt)
	end
	if not Env.test then
		UserInputService.JumpRequest:Connect(Mount.jump)
		RunService:BindToRenderStep("Mount", Enum.RenderPriority.Input.Value + 1, drive)
		RunService:BindToRenderStep("MountEye", Enum.RenderPriority.Camera.Value + 1, Mount.eye)
	end
end
return Mount
