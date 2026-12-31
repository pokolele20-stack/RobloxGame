--!strict
-- Верхом на питомце: свой и чужие. Корень персонажа остаётся на земле и ходит как обычно, поэтому стены, сеть и камера прежние. Зверь стоит в корне, тело всадника поднято позой.
-- Кто на ком, говорит сервер (атрибут "Mount", Shared/Mounts). Каким зверь идёт, решает его файл в mounts, тело ведёт mounts/Kit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Marks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mounts"))
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Ask = require(script.Parent.YardAsk)
local Camp = require(script.Parent.CampView)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.mounts.Kit)
local Lake = require(script.Parent.Lake)
local Land = require(script.Parent.YardLand)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Rig = require(script.Parent.Rig)
local Snow = require(script.Parent.Snow)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local Turn = require(script.Parent.Turn)
local Walk = require(script.Parent.Walk)
local Yard = require(script.Parent.Yard)

local Mount = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp, math.exp, math.sqrt
local ease, near, hill = Kit.ease, Kit.near, Kit.hill
local FLAT = V3(1, 0, 1)
local WALK, FAR = 28, 150 -- шаг в лагере; дальше этого верховых не рисуем
local SNOW: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1.1, life = 0.6, speed = 13, smoke = true, spread = 55, gravity = 22 }
local CRUMB: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFE6FF"), size = 0.45, life = 0.6, speed = 19, spread = 38, gravity = 70 }

export type One = {
	player: Player, char: Model, root: BasePart, hum: Humanoid, doll: Stance.Doll, joints: { any }, text: string?, mark: Marks.Mark?, look: any, body: Kit.Body, phase: string, t: number, w: number,
	at: CFrame, from: CFrame, start: CFrame, goal: CFrame, shown: CFrame, side: number, up: number, vy: number, wasY: number, high: number, air: number, leap: number, landed: number, v0: number,
	lean: Vector3, leanV: Vector3, gaze: number, calm: number, trick: number?, tired: number, gesture: { name: string, t: number, side: number }?, next: number, seed: number, foot0: { Vector3 }, skip: number, hits: { [string]: boolean }, gap: number, late: number, owed: number, seen: boolean, low: number, crouch: number, tuck: number, kept: { CFrame }, want: number, hands: { number }, -- hands: насколько рука держится, для замера
}
local all: { [Player]: One } = {}
Mount.all = all
type Stray = { player: Player, text: string, body: Kit.Body, at: CFrame, t: number, v: number, turn: number }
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
-- Где этот зверь стоял: дорожка или двор.
Mount.source = function(player: Player, m: Marks.Mark): CFrame?
	for _, r in Camp.runners(player) do
		if Marks.key(r.pet.s, r.pet.m, r.pet.level, r.pet.g) == m.key then
			return r.at
		end
	end
	local y = Yard.all[player]
	for _, pet in if y then y.pets else {} do
		if pet.role ~= "visit" and pet.s == m.s and pet.m == m.m and pet.g == (m.g or "") and pet.c > -1e8 then
			return pet.at
		end
	end
	return nil
end
local params = RaycastParams.new()
params.RespectCanCollide = true
params.CollisionGroup = "Players"
local function men(): { Instance }
	local out: { Instance } = { Rig.root }
	for _, p in Env.players() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	return out
end
Mount.ground = function(p: Vector3, up: number, down: number): number?
	local hit = Workspace:Raycast(p + V3(0, up, 0), V3(0, -up - down, 0), params)
	return if hit then hit.Position.Y else nil
end
local function blocked(from: Vector3, way: Vector3): number? -- сколько до стены
	local hit = Workspace:Raycast(from, way, params)
	return if hit and hit.Normal.Y < 0.6 then hit.Distance else nil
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

local looks: { [string]: any } = {}
local function lookOf(s: string): any
	looks[s] = looks[s] or (require :: any)((script.Parent :: any).mounts[Marks.KIND[s]])
	return looks[s]
end
Mount.lookOf = lookOf

-- Зверь: тот же, что во дворе, в росте для езды.
local function beast(m: Marks.Mark): Kit.Body
	local look = lookOf(m.s)
	local rig = Party.petRig(m.s, m.m, Rig.core(m.s).Y, nil, m.g)
	Rig.resize(rig, look.height / rig.height)
	local body = Kit.new(rig, look)
	body.onFoot = function(name: string, at: Vector3, yaw: number, power: number)
		local fast = body.info.speed / look.run
		Land.foot(CF(at) * A(0, yaw, 0) * CF(0, 0, -0.5), "mount", look.height * (look.print or 1))
		if fast > 0.45 and (string.sub(name, 4, 4) == "B" or power > 0.65) then
			puff(at + V3(0, 0.2, 0), 0.25 + 0.5 * fast * power)
		end
		hear(at, "step", clamp(1.3 - look.height * 0.045, 0.6, 1.2), 0.16 + 0.4 * power * fast)
	end
	return body
end
local function drop(body: Kit.Body)
	body.rig:destroy()
end

local function floorOf(one: One): CFrame -- земля под корнем
	local _, yaw = one.root.CFrame:ToEulerAnglesYXZ()
	return CF(one.root.Position - V3(0, one.doll.d.stand, 0)) * A(0, yaw, 0)
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
local held: { hum: Humanoid, zoom: number, jump: number, high: number }? = nil
local function mine(): One?
	return all[Env.player]
end
Mount.mine = mine
local function hold(one: One, still: boolean) -- still: стоит, пока садится или слезает
	if not held then
		held = { hum = one.hum, zoom = Env.player.CameraMinZoomDistance, jump = one.hum.JumpPower, high = one.hum.JumpHeight }
	end
	local h = held :: any
	one.hum.AutoRotate = false
	one.hum.JumpPower, one.hum.JumpHeight = if still then 0 else h.jump, if still then 0 else h.high
end
local function release()
	local h = held
	held = nil
	if h then
		if not Env.test then
			Env.player.CameraMinZoomDistance = h.zoom
		end
		if h.hum.Parent then
			h.hum.JumpPower, h.hum.JumpHeight, h.hum.CameraOffset = h.jump, h.high, Vector3.zero
			if h.hum.WalkSpeed > 0 then
				h.hum.WalkSpeed, h.hum.AutoRotate = WALK, true
			end
		end
	end
end

-- Сколько от середины корня до низа таза: у тел с длинными ногами таз не больше обычного, по ногам его не измерить.
local function pelvis(d: Double.Double): number
	local j: any = d.joints.Root or d.joints.RootJoint
	local m: any = j.motor
	local live = m:IsA("AnimationConstraint")
	local part = (if live then m.Attachment1.Parent else m.Part1) :: BasePart
	local rest = j.base * (if live then m.Attachment1.CFrame else m.C1):Inverse()
	return part.Size.Y / 2 - rest.Y
end
local function meet(player: Player, char: Model, text: string, m: Marks.Mark): One?
	local d = Double.of(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not d or not hum or not (d.joints.Root or d.joints.RootJoint) or not Rig.exists(m.s) then
		return nil
	end
	local joints = {}
	for _, j in d.joints :: any do
		table.insert(joints, j.motor)
	end
	local body = beast(m)
	local late = Mount.now() - m.at > 3.5 -- вошёл позже: он уже едет
	local one: One = {
		player = player, char = char, root = d.root, hum = hum, doll = Stance.doll(d), joints = joints, text = text, mark = m, look = body.look, body = body, phase = if late then "ride" else "come", t = 0, w = if late then 1 else 0,
		at = CFrame.identity, from = CFrame.identity, start = CFrame.identity, goal = CFrame.identity, shown = CFrame.identity, side = -1, up = 0, vy = 0, wasY = d.root.Position.Y, high = 0, air = 0, leap = 0, landed = 9, v0 = 0,
		lean = Vector3.zero, leanV = Vector3.zero, gaze = 0, calm = 0, trick = nil, tired = 4, gesture = nil, next = 2, seed = math.random() * 40, foot0 = {}, skip = 0, hits = {}, gap = 1, late = 0, owed = 0, seen = true, low = pelvis(d), crouch = 0, tuck = 0, kept = {}, want = 0, hands = { 0, 0 },
	}
	local floor = floorOf(one)
	one.at, one.start, one.goal, one.shown = floor, floor, floor, floor
	if not late then
		local from = if Mount.source then Mount.source(player, m) else nil
		if from and ((from.Position - floor.Position) * FLAT).Magnitude < 45 then
			one.start = CF(from.X, floor.Y, from.Z) * from.Rotation
		else -- вызван из окна: выныривает из снега справа впереди
			one.start = floor * CF(12, 0, -5) * A(0, pi / 2, 0)
			one.hits.dig = true
		end
		one.gap = clamp((one.start.Position - floor.Position).Magnitude / 17, 0.55, 1.25)
		if player == Env.player then
			hold(one, true)
		end
	end
	all[player] = one
	return one
end
-- Всё сразу: заезд уже начинается, персонаж погиб или ушёл далеко.
local function part(one: One, keep: boolean?)
	if all[one.player] == one then
		all[one.player] = nil
	end
	Walk.off[one.player] = nil
	if not keep then
		drop(one.body)
	end
	if one.player == Env.player then
		release()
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
	local one = mine()
	if one then
		if one.phase == "ride" then
			stop, after = true, uid
		end
	elseif uid and os.clock() - asked > 1 then
		asked = os.clock()
		Net.Send("Mount.On", uid)
	end
end

---------------------------------------------------------------------------
-- Поза всадника. Числа в осях земли под зверем, в studs; k: размер тела игрока.
---------------------------------------------------------------------------
local function sitting(one: One): Stance.Spec
	local b, k = one.body, one.doll.k
	local i = b.info
	local q = Kit.seat(b)
	local rx, _, rz = q:ToEulerAnglesYXZ()
	local fast = clamp(i.speed / one.look.run, 0, 1.1)
	local air = one.air > 0
	local pitch = 0.05 + 0.5 * ease(fast) -- пригибается к холке
	local lean = one.lean
	local toss = if air then 0.34 * hill(one.leap, 0.18, 0.42, 0.72, 1) else 0.1 * hill(one.landed, 0.1, 0.2, 0.2, 0.36)
	local hip = q * V3(0, 0, 0) + q.UpVector * (one.low + 0.07) + V3(0, toss, 0)
	local hang = one.look.hang
	local tuck = 0.28 * ease(fast) + 0.35 * one.tuck
	local function foot(side: number): Vector3
		local f = q * V3(hang.X * side, hang.Y * k + 0.1 * tuck, hang.Z + 0.75 * tuck + 0.06 * sin(b.t * 1.4 + side))
		return V3(f.X * side, f.Y, f.Z) / k
	end
	local crouch = one.crouch
	local s: Stance.Spec = {
		hip = (hip - V3(0, one.doll.d.stand, 0)) / k,
		lean = V3(pitch * 0.55 - rx * 0.6 + lean.X * 0.4, 0, -rz * 0.75 + lean.Z * 0.5),
		back = V3(pitch * 0.75 + lean.X * 0.8 + crouch, lean.Y, lean.Z * 0.7),
		look = V3(one.gaze, 0.04 + 0.1 * crouch, -lean.Z * 0.5),
		lh = V3(0.3, -1.4, -0.9), rh = V3(0.3, -1.4, -0.9), lf = foot(-1), rf = foot(1), lt = V3(0.4, 0.15 + tuck, 0), rt = V3(0.4, 0.15 + tuck, 0), tilt = Vector3.zero,
	}
	return s
end

-- Жесты в седле, пока зверь стоит: поправился, погладил, оглянулся, потянулся.
local GESTURE: { [string]: { long: number, run: (One, Stance.Spec, number, number, any) -> () } } = {
	pat = { long = 1.9, run = function(one, s, u, side, o)
		local on = hill(u, 0, 0.22, 0.78, 1)
		local rub = sin(u * 26)
		local p = Kit.grip(one.body, side) + V3(0.35 * side, 0.12 + 0.1 * max(0, rub), -0.3 - 0.25 * sin(u * 13))
		s.back += V3(0.24, -0.16 * side, 0.1 * side) * on
		s.look += V3(-0.35 * side, -0.4, 0) * on
		o[if side > 0 then "rh" else "lh"] = { p = p, w = 1 }
	end },
	shift = { long = 1.5, run = function(_, s, u, side)
		local up, sway = hill(u, 0.05, 0.3, 0.45, 0.8), sin(u * pi * 2) * hill(u, 0, 0.2, 0.8, 1)
		s.hip += V3(0.08 * sway * side, 0.1 * up, -0.05 * up)
		s.back += V3(0.16 * up, 0, 0.13 * sway * side)
		s.lean += V3(0, 0, 0.07 * sway * side)
		s.look += V3(0.2 * sway, -0.1 * up, 0)
	end },
	around = { long = 2.3, run = function(_, s, u, side, o)
		local on = hill(u, 0, 0.25, 0.72, 1)
		s.back += V3(-0.1, 0.5 * side, 0) * on
		s.look += V3(1.05 * side, 0.05, 0) * on
		o[if side > 0 then "lh" else "rh"] = { free = on } -- рука упирается в круп
		if side > 0 then
			s.lh = s.lh:Lerp(V3(0.45, -1.55, 0.75), on)
		else
			s.rh = s.rh:Lerp(V3(0.45, -1.55, 0.75), on)
		end
	end },
	stretch = { long = 2.2, run = function(_, s, u, side, o)
		local on = hill(u, 0.05, 0.35, 0.65, 1)
		s.back += V3(-0.3, 0.12 * side, 0.08 * side) * on
		s.look += V3(0, 0.45, 0.1 * side) * on
		o.lh, o.rh = { free = on }, { free = on }
		s.lh, s.rh = s.lh:Lerp(V3(0.55, 1.5, 0.1), on), s.rh:Lerp(V3(0.5, 1.65, -0.1), on)
	end },
}
local ORDER = { "pat", "shift", "around", "shift", "pat", "stretch" }

-- Садится слева (side -1): шаг к боку, рука в загривок, толчок, правая нога через круп, сел.
-- p: место таза, seat: где он окажется в седле. Всё в осях земли под зверем.
type Trip = { hip: { any }, lean: { any }, back: { any }, look: { any }, lf: { any }, rf: { any }, lt: { any }, rt: { any } }
local function climb(one: One, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = sitting(one)
	local z, h = q.Z, q.Y -- седло
	local y = h + one.low + 0.07 - st -- таз над седлом
	local X = -(one.look.wide + 1.05)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, z) }, { 0.3, v(X + 0.35, -0.08, z - 0.05) }, { 0.52, v(X + 0.4, -0.5, z - 0.1) }, { 0.74, v(X + 0.85, y * 0.45 + 0.1, z - 0.3) }, { 0.94, v(X * 0.36, y + 0.42, z - 0.35) }, { 1.16, v(0, y + 0.12, z - 0.02) }, { 1.3, ride.hip } },
		lean = { { 0, V3(0, -1.57, 0) }, { 0.35, V3(0.1, -1.5, 0) }, { 0.55, V3(0.32, -1.42, 0) }, { 0.78, V3(0.6, -1.0, 0.1) }, { 0.98, V3(0.72, -0.35, 0.12) }, { 1.18, V3(0.3, 0, 0) }, { 1.32, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.5, V3(0.25, 0.1, 0) }, { 0.85, V3(0.3, 0.15, 0) }, { 1.1, V3(0.25, 0, 0) }, { 1.32, V3(0.3, 0, 0) }, { 1.6, ride.back } },
		look = { { 0, V3(-1.2, -0.05, 0) }, { 0.45, V3(-1.1, -0.35, 0) }, { 0.9, V3(-0.2, -0.45, 0) }, { 1.3, V3(0, -0.2, 0) }, { 1.7, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, z - 0.5) }, { 0.12, v(-X + 0.02, 0.05, z - 0.5) }, { 0.22, v(-X - 0.2, 0.28, z - 0.42) }, { 0.32, v(-X - 0.38, 0, z - 0.32), hold = true }, { 0.74, v(-X - 0.38, 0, z - 0.32), hold = true }, { 0.94, v(-X - 0.45, h * 0.32, z + 0.1) }, { 1.16, v(ride.lf.X * k, h - 1.75 * k, z + 0.1) }, { 1.32, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, z + 0.5), hold = true }, { 0.26, v(X - 0.05, 0, z + 0.5) }, { 0.38, v(X + 0.25, 0.3, z + 0.6) }, { 0.48, v(X + 0.4, 0, z + 0.68), hold = true }, { 0.62, v(X + 0.38, 0.12, z + 0.78) }, { 0.78, v(X + 0.55, h * 0.62, z + 1.5) }, { 0.93, v(-0.35, h + 0.85, z + 1.95) }, { 1.08, v(1.25, h + 0.35, z + 1.25) }, { 1.22, v(ride.rf.X * k + 0.1, h - 1.2 * k, z + 0.3) }, { 1.34, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.5, V3(-1.45, 0, 0) }, { 0.76, V3(-1.1, 0.75, 0) }, { 1.05, V3(-0.1, 0.5, 0) }, { 1.3, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.45, V3(1.55, 0, 0) }, { 0.62, V3(1.5, 0.8, 0) }, { 0.95, V3(0.8, 0.9, 0) }, { 1.3, ride.rt } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	local lead = hill(t, 0.14, 0.42, 9, 10)
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = lead }
	local lean = hill(t, 0.3, 0.52, 0.8, 1.04)
	local grab = ease((t - 1.02) / 0.26)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = max(grab, 0.001) } else { at = (q * V3(-0.15, 0.03, 0.55)), n = V3(-0.15, 1, 0), w = lean }
	return s, o
end
-- Слезает на ту же сторону: наклон, нога назад через круп, соскользнул по боку, присел, выпрямился.
local function slide(one: One, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = sitting(one)
	local z, h = q.Z, q.Y
	local y = h + one.low + 0.07 - st
	local X = -(one.look.wide + 1.15)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.16, v(0, y + 0.1, z - 0.12) }, { 0.36, v(-0.55, y + 0.3, z - 0.22) }, { 0.52, v(X * 0.62, y * 0.72, z - 0.1) }, { 0.66, v(X * 0.93, -0.12, z) }, { 0.78, v(X, -0.62, z) }, { 0.95, v(X - 0.02, -0.12, z) }, { 1.12, v(X, 0, z) } },
		lean = { { 0, ride.lean }, { 0.2, V3(0.5, -0.12, 0) }, { 0.4, V3(0.62, -0.8, -0.05) }, { 0.62, V3(0.22, -1.4, 0) }, { 0.8, V3(0.35, -1.5, 0) }, { 1.12, V3(0, -1.57, 0) } },
		back = { { 0, ride.back }, { 0.35, V3(0.3, 0, 0) }, { 0.7, V3(0.1, 0, 0) }, { 0.82, V3(0.3, 0, 0) }, { 1.12, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.5, -0.4, 0) }, { 0.6, V3(-0.6, -0.5, 0) }, { 1.12, V3(-1.1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.14, v(1.35, h - 0.7 * k, z + 0.9) }, { 0.27, v(0.8, h + 0.75, z + 1.7) }, { 0.4, v(-0.7, h + 0.55, z + 1.75) }, { 0.54, v(X + 0.35, h * 0.42, z + 0.95) }, { 0.66, v(X + 0.02, 0, z + 0.5), hold = true }, { 1.2, v(X, 0, z + 0.5) } },
		lf = { { 0, ride.lf }, { 0.3, v(ride.lf.X * k + 0.05, h - 1.8 * k, z) }, { 0.5, v(-X - 0.2, h * 0.32, z - 0.25) }, { 0.64, v(-X + 0.05, 0, z - 0.45), hold = true }, { 1.2, v(-X, 0, z - 0.45) } },
		lt = { { 0, ride.lt }, { 0.35, V3(-0.4, 0.5, 0) }, { 0.6, V3(-1.4, 0.55, 0) }, { 0.7, V3(-1.5, 0.1, 0) }, { 1.12, V3(-1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.3, V3(0.8, 0.9, 0) }, { 0.6, V3(1.4, 0.5, 0) }, { 0.7, V3(1.5, 0.1, 0) }, { 1.12, V3(1.57, 0, 0) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.72) / 0.3) }
	local lean = hill(t, 0.08, 0.2, 0.42, 0.66)
	o.rh = if t < 0.08 then { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease(t / 0.08) } else { at = (q * V3(-0.1, 0.03, 0.5)), n = V3(-0.1, 1, 0), w = lean }
	return s, o
end

---------------------------------------------------------------------------
-- Каждый кадр до физики: где тело будет, поза зверя и всадника
---------------------------------------------------------------------------
local function brisk(one: One, dt: number, base: CFrame) -- пружина спины и взгляд
	local b = one.body
	local i = b.info
	local fast = clamp(i.speed / one.look.run, 0, 1)
	local go = b.spin[1]
	-- Всадник глядит в поворот раньше зверя и ложится внутрь.
	local gaze = clamp(near(one.want) * 0.8 + go * 0.12, -0.9, 0.9)
	one.gaze += (gaze - one.gaze) * (1 - exp(-dt * 11))
	local chest = b.bobV
	local goal = V3(clamp(-i.accel * 0.011, -0.2, 0.42) + 0.09 * fast * Kit.wave(b.phase, 0.24) + clamp(-chest * 0.012, -0.12, 0.16), clamp(go * 0.05, -0.2, 0.2), clamp(-go * 0.11 * (0.35 + fast), -0.42, 0.42))
	-- Поджатые ноги и согнутая спина перетекают из полёта в приземление: скачком нельзя.
	local air = one.air > 0
	local crouch = if air then 0.3 * hill(one.leap, 0, 0.12, 0.3, 0.6) - 0.22 * hill(one.leap, 0.6, 0.85, 0.95, 1.2) else 0.42 * hill(one.landed, 0, 0.1, 0.13, 0.42)
	one.crouch += (crouch - one.crouch) * (1 - exp(-dt * 26))
	one.tuck += ((if air then 1 else 0) - one.tuck) * (1 - exp(-dt * 16))
	local n = max(1, math.ceil(dt / 0.012))
	for _ = 1, n do
		one.leanV += ((goal - one.lean) * 130 - one.leanV * 15) * dt / n
		one.lean += one.leanV * dt / n
	end
	local _ = base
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
			if vy > 10 then
				puff(base.Position - V3(0, up, 0), 0.7)
				hear(base.Position, "jump", 0.8, 0.5)
			end
		end
	elseif up < 0.35 and vy < 4 then
		one.air, one.landed = 0, 0
		one.body.phase = one.look.touch or 0.43
		Kit.hit(one.body, clamp(-one.vy, 0, 90) * 0.2 * one.body.s)
		puff(base.Position, 1)
		hear(base.Position, "land", 0.85, 0.7)
		if one.want ~= 0 or one.hits.twice then
			one.hits.twice = false
		end
	else
		one.air += dt
		local g = Workspace.Gravity
		local left = max(0, one.vy + sqrt(max(0, one.vy * one.vy + 2 * g * max(0, up)))) / g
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
local function berth(one: One): CFrame
	local floor = floorOf(one)
	local turn = floor * A(0, -one.side * pi / 2, 0)
	local seat = one.look.seat * one.body.s
	return turn * CF(-one.side * (one.look.wide + 1.05), 0, -seat.Z)
end

local function rider(one: One, dt: number)
	local root, doll, b = one.root, one.doll, one.body
	local from = root.CFrame + (if root.Anchored then Vector3.zero else root.AssemblyLinearVelocity * dt)
	local _, yaw = from:ToEulerAnglesYXZ()
	local floor = CF(from.Position - V3(0, doll.d.stand, 0)) * A(0, yaw, 0)
	one.from = from
	one.t += dt
	local spec: Stance.Spec, o: any, name: string = nil :: any, {}, ""
	local soft = 0.24
	b.ground = groundOf(one)
	if one.phase == "come" then
		-- Зверь подходит, игрок поворачивается к нему.
		one.goal = berth(one)
		local u = min(1, one.t / one.gap)
		local e = ease(u)
		local p, q = one.start.Position, one.goal.Position
		local far = (q - p).Magnitude
		local a, c = p + one.start.LookVector * far * 0.35, q - one.goal.LookVector * far * 0.45
		local v = 1 - e
		local at = p * v ^ 3 + a * (3 * v * v * e) + c * (3 * v * e * e) + q * e ^ 3
		local way = (a - p) * (v * v) + (c - a) * (2 * v * e) + (q - c) * (e * e)
		local _, y0 = one.start:ToEulerAnglesYXZ()
		local _, y1 = one.goal:ToEulerAnglesYXZ()
		local face = if way.Magnitude > 0.5 then math.atan2(-way.X, -way.Z) else y1
		face = y0 + near(face - y0) * ease(u / 0.25)
		face += near(y1 - face) * ease((u - 0.6) / 0.4)
		local base = CF(at) * A(0, face, 0)
		if one.hits.dig then -- выныривает
			if one.t < dt * 1.5 then
				puff(at, 1.2)
				hear(at, "snow_out", 0.8, 0.6)
			end
			base *= CF(0, -9 * (1 - ease(one.t / 0.32)), 0)
		end
		one.at = base
		b.own.glance = 0.5 * one.side
		Kit.move(b, dt, base, nil)
		if u >= 1 then
			one.phase, one.t = "up", 0
			one.at = one.goal
		end
		return
	elseif one.phase == "up" then
		local t = one.t
		local base = one.goal
		if one.player ~= Env.player and t > 1.35 then -- чужой: дальше зверь там, где корень
			base = base:Lerp(floor, ease((t - 1.35) / 0.4))
		elseif one.player == Env.player and t > 1.35 then
			base = floor
		end
		one.at = base
		b.own.glance = one.side * -0.75 * hill(t, 0, 0.3, 0.9, 1.3)
		Kit.move(b, dt, base, if t < 1.28 then "lie" else nil, if t < 1.28 then 0.42 else 0.5)
		if t > 1.2 and not one.hits.sat then
			one.hits.sat = true
			Kit.hit(b, 4)
			hear(base.Position, "land", 1.5, 0.25)
			Sound.voice(one.look.voice or b.rig.id, "soft", base.Position, 0.8)
		end
		brisk(one, dt, base)
		spec, o = climb(one, t)
		if one.side > 0 then
			spec, o.lh, o.rh = Stance.flip(spec), o.rh, o.lh
		end
		name, soft = "up", 0.2
		one.w = min(1, one.w + dt / 0.16)
		if t >= Marks.UP then
			one.phase, one.t, one.landed = "ride", 0, 9
		end
	elseif one.phase == "ride" then
		local base = flying(one, dt, floor)
		one.at = base
		local i = b.info
		one.calm = if i.speed > 1 or abs(b.turn) > 0.4 or one.air > 0 then 0 else one.calm + dt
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
		local want = if one.air > 0 then "air" elseif one.landed < 0.24 and i.speed < 6 then "land" elseif one.trick then "trick" else nil
		Kit.move(b, dt, base, want, if want == "air" then 0.08 elseif want == "trick" then 0.4 elseif one.landed < 0.3 then 0.13 else 0.24, one.vy, one.up)
		brisk(one, dt, base)
		spec = sitting(one)
		local hands: any = {}
		if one.calm > 0.5 and not one.trick then
			local g = one.gesture
			if not g and b.t > one.next then
				one.skip = one.skip % #ORDER + 1
				g = { name = ORDER[one.skip], t = 0, side = if math.random() < 0.5 then -1 else 1 }
				one.gesture = g
			end
			-- Между жестами он живёт: дышит, качается вместе со зверем, смотрит туда же.
			spec.back += V3(0.035 * sin(b.t * 2.1 - 0.5), 0.05 * sin(b.t * 0.9 + one.seed), 0.03 * sin(b.t * 0.83))
			spec.look += V3(0.35 * sin(b.t * 0.62 + one.seed), 0.08 * sin(b.t * 0.77), 0.05 * sin(b.t * 1.1))
			if g then
				g.t += dt
				local G = GESTURE[g.name]
				local u = g.t / G.long
				if u < 1 then
					G.run(one, spec, u, g.side, hands)
				else
					one.gesture, one.next = nil, b.t + 0.7 + math.random() * 0.8
				end
			end
		elseif one.calm == 0 then
			one.gesture, one.next = nil, b.t + 1.6
		end
		if one.trick then -- всадник подвывает: откинулся, голова в небо, рука у рта
			local u = one.trick :: number
			local draw, cry = hill(u, 0, 0.17, 0.2, 0.33), hill(u, 0.22, 0.42, 0.82, 1)
			spec.back += V3(0.22 * draw - 0.42 * cry, 0, 0.05 * sin(u * 14) * cry)
			spec.lean += V3(0.06 * cry, 0, 0)
			spec.hip += V3(0, 0.3 * cry, -0.1 * cry) -- спина зверя выгибается: всадник привстаёт
			spec.look += V3(0.1 * sin(u * 9) * cry, -0.2 * draw + 0.75 * cry, 0)
			hands.rh = { free = cry }
			spec.rh = spec.rh:Lerp(V3(-0.15, 0.62, -0.75), cry)
		end
		o.gap = hands
		local function grip(side: number, h: any): any
			local at = Kit.grip(b, side)
			local n = V3(0.45 * side, 0.85, 0.1)
			if h and h.p then
				return { at = at:Lerp(h.p, 1), n = n, w = 1 }
			end
			return { at = at, n = n, w = if h and h.free then 1 - h.free else 1 }
		end
		o.lh, o.rh = grip(-1, hands.lh), grip(1, hands.rh)
		one.hands[1], one.hands[2] = o.lh.w, o.rh.w
		name, soft = "ride", 0.3
		one.w = min(1, one.w + dt / 0.16)
	elseif one.phase == "down" then
		local t = one.t
		-- На ходу слезть нельзя: зверь докатывается.
		one.at = one.goal
		b.own.glance = one.side * -0.6 * hill(t, 0.3, 0.7, 5, 6)
		Kit.move(b, dt, one.goal, "lie", 0.4)
		brisk(one, dt, one.goal)
		spec, o = slide(one, t)
		if one.side > 0 then
			spec, o.lh, o.rh = Stance.flip(spec), o.rh, o.lh
		end
		if t > 0.65 and not one.hits.feet then
			one.hits.feet = true
			puff((one.goal * CF(one.side * 2.4, 0.2, 0.5)).Position, 0.35)
			hear(one.goal.Position, "land", 1.3, 0.35)
		end
		name, soft = "down", 0.12
		if t > Marks.DOWN - 0.12 then
			one.w = max(0, one.w - dt / 0.24)
		end
	end
	local at = one.at
	if one.phase ~= "down" and one.phase ~= "up" then
		at = one.at
	end
	local before: { CFrame } = {}
	local w = ease(one.w)
	if w < 1 then
		for i, m in one.joints do
			before[i] = m.Transform
		end
	end
	Walk.off[one.player] = if w > 0.5 then true else nil
	local function world(g: any): any
		if g then
			g.at = at * g.at
			g.n = at:VectorToWorldSpace(g.n)
		end
		return g
	end
	Stance.put(doll, at, Stance.turnTo(doll, name, spec, dt, soft), dt, { from = from, lh = world(o.lh), rh = world(o.rh), quick = true, sunk = one.phase == "ride" or o.step, step = o.step, air = if one.phase == "ride" then 1 else nil })
	if w < 1 then
		for i, m in one.joints do
			m.Transform = before[i]:Lerp(m.Transform, w)
		end
	end
	one.shown = at
end

local function finish(one: One) -- игрок на земле: дальше зверь сам
	table.insert(strays, { player = one.player, text = one.text or "", body = one.body, at = one.goal, t = 0, v = 0, turn = one.side })
	part(one, true)
	if one.player == Env.player and after then
		local uid = after
		after = nil
		Mount.press(uid)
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
function Mount.pose(dt: number)
	for _, one in all do
		if one.root.Parent then
			one.owed += dt
			local rare = rarity(one)
			if one.owed > (rare - 0.5) / 60 then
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
			if one.phase == "down" and one.w <= 0 then
				finish(one)
			end
		end
	end
	for i = #strays, 1, -1 do
		local s = strays[i]
		local b, look = s.body, s.body.look
		s.t += dt
		local go = s.t - 0.35
		if go > 0 then
			s.v = min(look.run * 0.72, s.v + 30 * dt)
			local curve = s.turn * 1.5 * hill(go, 0.2, 0.45, 0.6, 1)
			s.at = s.at * A(0, curve * dt, 0) * CF(0, 0, -s.v * dt)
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
		s.at = s.at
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
local ride = { v = 0, yaw = 0, on = false }
local function drive(dt: number)
	local one = mine()
	if not one or one.hum.Health <= 0 then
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
				if not blocked(at.Position, at.LookVector * (look.wide * 2 + 3)) and not blocked((at * CF(0, 0, -3)).Position, at.RightVector * 6) and not blocked((at * CF(0, 0, -3)).Position, at.RightVector * -6) then
					one.want = first + turn
					break
				end
			end
		end
		yaw += clamp(near(one.want - yaw), -9 * dt, 9 * dt)
		Mount.move(one, 0, 0, yaw)
		ride.on = false
		return
	elseif one.phase == "up" then
		one.want = 0
		local to = one.goal
		if one.t > 0.5 then -- корень уезжает под седло, тело в это время ведёт поза
			local u = ease((one.t - 0.5) / 0.7)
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
		local spot = one.goal * CF(one.side * (look.wide + 1.15), 0, seat.Z) * A(0, one.side * pi / 2, 0)
		if one.t > 0.35 and not one.hits.off then
			one.hits.off = true
			root.CFrame = spot + V3(0, one.doll.d.stand, 0)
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
		ride.on, ride.v, ride.yaw = true, 0, yaw
		hold(one, false)
	end
	local free = one.air <= 0
	local want = if stop then Vector3.zero else Mount.input()
	local push = min(1, want.Magnitude)
	local top = look.run * (if push > 0.85 then 1 else push / 0.85)
	local miss = 0
	if push > 0.1 then
		miss = near(math.atan2(-want.X, -want.Z) - ride.yaw)
		top *= clamp(1.25 - abs(miss) * 0.55, 0.12, 1)
		if ride.v < 4 and abs(miss) > 0.9 then -- с места сначала поворачивается
			top = 1.5
		end
	else
		top = 0
	end
	one.want = miss
	local fast = clamp(ride.v / look.run, 0, 1)
	local rate = (look.turn or 1) * (6.6 - 2.9 * fast) * (if free then 1 else 0.55)
	ride.yaw += clamp(miss * 9, -rate, rate) * dt
	if free then
		ride.v += clamp(top - ride.v, -(if top < 1 then 72 else 46) * dt, (if ride.v < 12 then 62 else 38) * dt)
	end
	-- Стена впереди: зверь длиннее игрока, морда в неё не входит.
	local at = CF(root.Position) * A(0, ride.yaw, 0)
	local long = look.nose * one.body.s
	for _, x in { -0.9, 0.9 } do
		local far = blocked((at * CF(x * look.wide, 0.3, 0)).Position, at.LookVector * (long + ride.v * 0.14 + 0.5))
		if far then
			ride.v = min(ride.v, max(0, (far - long) * 8))
		end
	end
	local side = 0
	for _, x in { -1, 1 } do
		local far = blocked((at * CF(0, 0.3, -1.5)).Position, at.RightVector * x * (look.wide + 0.9))
		if far then
			side -= x * min(6, (look.wide + 0.9 - far) * 9)
		end
	end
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
		if blocked(spot.Position, -spot.RightVector * (look.wide + 2.6)) then
			one.side = 1
		end
		begin(one)
	end
end
Mount.drive = drive

local twice = 0
function Mount.jump()
	local one = mine()
	if one and one.phase == "ride" and one.air > 0.12 and one.air - twice > 0 then
		one.hits.twice = true -- второй прыжок в воздухе: завоет, когда сядет и встанет
	end
end

-- Кнопка у зверя на дорожке и в седле, пока стоит. У зверя во дворе её показывает Yard, у вещей лагеря Place: они важнее.
local shows, showing, idle = 0, false, 0
local RIDE: { Ask.More } = { { id = "ride", pic = "ride", say = "mount_on", act = function() end } }
local LEAVE: { Ask.More } = { { id = "ride", pic = "ride_off", say = "mount_off", act = function()
	Mount.press()
end } }
local function invite(dt: number)
	local one, char = mine(), Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local others = Ask.shows ~= shows
	idle = if one and one.phase == "ride" and one.body.info.speed < 1 and one.air <= 0 and not stop then idle + dt else 0
	local best, far = nil, 13
	if root and not one and State.data and State.data.intro and not Mount.waiting() and Hud.free() and Hud.home() and Env.player:GetAttribute("Running") ~= true and Env.player:GetAttribute("Place") == nil and Env.player:GetAttribute("Lake") == nil then
		for _, r in Camp.runners(Env.player) do
			local gap = ((r.at.Position - root.Position) * FLAT).Magnitude - r.long * 0.5
			if Marks.KIND[r.pet.s] and gap < far then
				best, far = r, gap
			end
		end
	end
	if others or not root or not (best or idle > 0.6 and Hud.free()) then
		if showing and not others then
			Ask.hide()
		end
		showing, shows = false, Ask.shows
		return
	end
	showing = true
	if best then
		local pet = best.pet
		RIDE[1].act = function()
			local data = State.data
			for _, uid in data.team do
				local mine = data.pets[uid]
				if mine and mine.s == pet.s and mine.m == pet.m and mine.g == pet.g and PetData.level(mine.x or 0) == pet.level then
					Mount.press(uid)
					return
				end
			end
		end
		Ask.show(pet.s, best.at, best.height, best.long, root.Position, dt, nil, nil, RIDE)
	elseif one then
		Ask.show(one.body.rig.id, one.at, one.look.height * 0.7, one.look.height * 0.5, root.Position, dt, nil, nil, LEAVE)
	end
	shows = Ask.shows
end

-- Пока на нём едут или он убегает, другого такого же ни во дворе, ни на дорожке нет.
local function hide(player: Player, text: string, was: any)
	local m = Marks.read(text)
	if m then
		Marks.away[player] = if was and was.key == m.key then was else { key = m.key, s = m.s, m = m.m, g = m.g, mill = nil }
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
	local was = table.clone(Marks.away)
	table.clear(Marks.away)
	for _, s in strays do
		hide(s.player, s.text, was[s.player])
	end
	for player, one in all do
		hide(player, one.text or "", was[player])
	end
	invite(dt)
	-- Камера выше и чуть дальше, без качки.
	local one = mine()
	if one and one.phase ~= "come" and not Env.film then
		local seat = one.look.seat.Y * one.body.s
		local to = if one.phase == "down" then 0 else seat - 1.6
		one.high += (to - one.high) * (1 - exp(-dt * 3.2))
		one.hum.CameraOffset = V3(0, one.high, 0)
		if not Env.test and held then
			local zoom = (held :: any).zoom + (max((held :: any).zoom, one.look.zoom or 17) - (held :: any).zoom) * clamp(one.high / max(0.1, seat - 1.6), 0, 1)
			Env.player.CameraMinZoomDistance = min(zoom, Env.player.CameraMaxZoomDistance)
		end
	end
end

function Mount.init()
	Hud.ride_ = Mount.press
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
	end
end
return Mount
