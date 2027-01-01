--!strict
-- Горячее яйцо на экране: катится рядом, друг подхватывает его через борт, перекидывает из руки в руку, роняет, ловит, и оно вылупляется у него на коленях.
-- Когда и что случилось, решает Sim (shared/Egg3), здесь только движение, камера и строки. Предмет в EggShell, хранители в EggFate.
-- Места внутри саней: от сиденья друга, лицом он назад. x: его правая рука, y вверх, -z назад по дороге.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local PetData = require(Shared:WaitForChild("PetData"))
local Rules = require(Shared:WaitForChild("Egg3"))
local Sim = require(Shared:WaitForChild("Sim"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Animator = require(script.Parent.Animator)
local Art = require(script.Parent.Art)
local Env = require(script.Parent.Env)
local Born = require(script.Parent.EggBorn)
local Fate = require(script.Parent.EggFate)
local Film = require(script.Parent.PairFilm)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.DiveKit)
local L = require(script.Parent.L10n)
local Party = require(script.Parent.Party)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Shell = require(script.Parent.EggShell)
local Sound = require(script.Parent.Sound)
local Swerve = require(script.Parent.EggSwerve)
local Teach = require(script.Parent.Teach)
local Tow = require(script.Parent.EggTow)
local Tube = require(script.Parent.Tube)
local Ui = require(script.Parent.Ui)

local M = {}
local V2, V3, A = Vector2.new, Vector3.new, CFrame.Angles
local sin, cos, pi, exp, clamp, max, min, abs = math.sin, math.cos, math.pi, math.exp, math.clamp, math.max, math.min, math.abs
local ease, flat, mix, gate, kick = Kit.ease, Film.flat, Film.mix, Kit.gate, Kit.kick
local track, steps, lob = Born.track, Born.steps, Born.lob
local WHITE, WARM, HOT = Color3.new(1, 1, 1), Color3.fromHex("FFE08A"), Color3.fromHex("FF7A1F")
local G = Born.G
local R, H = Shell.R, Shell.H
local HAND = V3(0.49, 0.5, 0.515) -- половина кисти с низом предплечья, Y вдоль руки
local LAP = V3(0, 0.5, -1.62) -- яйцо на коленях
-- Яйцо лежит на предплечье: рука согнута у бока, лицо между перебросами открыто.
local CUP, ARM = V3(1.42, 1.65, -1.82), 0.66 -- середина яйца над рукой и половина толщины руки
local function cup(sign: number, up: number?): Vector3
	return V3(CUP.X * sign, CUP.Y + (up or 0), CUP.Z)
end
-- Задок у саней разный. На сколько сдвинуть друга вверх и вперёд, чтобы он сидел на нём, а не в нём; высота и место уступа, на который он встаёт; половина ширины у сиденья.
-- Снято с сеток саней вместе с позами ниже: tools/preview/eggfit.py.
local SEAT: { [string]: { number } } = {
	sled_start = { 0, -0.2, -1.43, -0.3, 2 }, sled_husky = { 0.4, 1.1, -1.77, -1.2, 2 }, sled_moss = { 0.7, 0.1, -1.76, -0.4, 2.92 }, sled_crystal = { 0, 0, -1.09, -0.2, 2.18 },
	sled_sun = { 0, 0, -1.68, -0.2, 2.22 }, sled_candy = { 0, -0.1, -0.77, 0.2, 2.62 }, sled_lava = { 0.5, 0.4, -1.45, 0, 1.79 }, sled_shroom = { 0.17, 0.2, -1.24, 0, 1.92 },
	sled_comet = { -0.54, 0.75, -1.46, 0, 1.61 }, sled_yeti = { -0.5, -0.4, -0.48, 0.4, 2.99 }, sled_aurora = { 0.53, 0.3, -1.61, -0.2, 3.71 }, sled_drakkar = { 0.3, 0.2, -1.27, 0, 1.31 },
}
-- У этих саней сзади веер, рога или кристаллы выше друга: камера, которая смотрит с носа назад, поднимается и отходит вбок, чтобы не идти сквозь них.
local CREST: { [string]: number } = { sled_aurora = 2, sled_yeti = 3, sled_crystal = 3, sled_drakkar = 2.4 }
-- Насколько дальше от саней и ниже идёт тело у этих саней: наружу, вверх, вдоль.
-- roll и grab: подхват с дороги, reach: ловля за бортом. foot: куда на самом деле встаёт стопа, post: за что держится рука.
local BERTH: { [string]: Swerve.Swerve } = Swerve.all
local PLAIN = Swerve.plain
-- Места записаны для яйца слева от друга, здесь зеркалятся.
local function over(side: number, at: Vector3): Vector3
	return if side > 0 then V3(-at.X, at.Y, at.Z) else at
end
-- Те же ключи позже на late, для яйца со стороны side, следом за keys.
local function onto(keys: { any }, more: { any }, late: number, side: number?): { any }
	local out = table.clone(keys)
	for _, k in more do
		table.insert(out, { k[1] + late, if side then over(side, k[2]) else k[2] })
	end
	return out
end
local FLING = V3(1.15, 1, 0.45) -- держаться не за что: вторая рука отлетает к саням и вверх, уравновешивает
local MAIN = 1.35 -- большая дуга, секунд

type Key = { any } -- время, место
type Me = {
	-- mode: wait ждёт, roll катится, grab подхватил, hold везёт, air летит, catch поймал, lost упустил, tail друг уже сидит, а хранитель ещё занят, fell хранитель прыгнул на сани, друг выронил яйцо, hatch вылупляется, over всё.
	spec: Rules.Spec, drive: boolean, shell: Shell.Shell?, mode: string, t: number, k: number, clock: number, side: number, half: number, rise: number, pal: { number }, own: number, -- k: ход времени, half: половина ширины саней, rise: высота сиденья
	at: Vector3, turn: CFrame, press: number, from: Vector3, spun: CFrame, seat: CFrame?, was: CFrame?, deck: CFrame?, gone: number?, cling: boolean?, rel: Vector3?, relV: Vector3?, c: any, body: { number }, vel: { number }, wide: number, did: { [string]: boolean },
	ct: number, tight: number, shaken: number, slid: number, hop: number, mouth: CFrame?, -- в руках: место в круге, насколько прижал, насколько выскользнуло и куда
	way: number, how: number, x0: number, hops: { number }, arc: number, pressed: boolean, sure: boolean, deaf: number, free: any, -- в воздухе и на дороге
	pet: { k: number }, rig: Rig.Rig?, pop: number?, petRel: CFrame, kind: string, twist: number, mate: any, crew: any, held: any, skull: Vector3, bang: number, dust: number, grab: number, -- kind: как садится, crew: руки каюра, held: что он в них держит
	eye: Vector3, look: Vector3, fov: number, eyeV: Vector3, lookV: Vector3, fovV: number, cam: number, nest: { number }, sunk: number, berth: Swerve.Swerve?, crest: number, off: Vector3, legs: number, tall: number, drawn: Vector3, relief: boolean, reach: number, floor: Vector3, push: number, pushV: number, calm: number, pose: { number }?, put: { number }?, face: { [number]: number }?, low: number, past: { { any } }, leg: any, slack: { [string]: number }, drag: Vector3?,
	tow: Tow.State?, who: number, hush: boolean, -- tow: яйцо у третьего на ватрушке. who: чей это экран, 1 каюр, 2 друг, 3 третий. hush: идёт чужая сцена
}
local me: Me? = nil
local gift: any = nil -- кого прислал сервер

---------------------------------------------------------------------------
-- Мелочи
---------------------------------------------------------------------------
-- Удар с отдачей: просел, вернулся с перелётом, успокоился. Наибольшее около 0,1 с.
local function shock(t: number): number
	return if t <= 0 then 0 else 1.75 * exp(-5.5 * t) * sin(10.5 * t)
end
-- Движение идёт цепью: таз и корпус первыми, плечо, локоть и кисть за ними, правая сторона позже левой.
local LATE = { 0, 0.05, 0.03, 0.08, 0.05, 0.1, 0.08, 0.14, 0.05, 0.1, 0.02, 0.03, 0, 0.02, 0.02, 0 }
local function chain(m: Me, goal: { number }): { number }
	local now, past = m.c.t, m.past
	table.insert(past, { now, goal })
	while past[3] and past[2][1] < now - 0.2 do
		table.remove(past, 1)
	end
	local out = {}
	for i, late in LATE do
		local at = now - late
		local x = past[1][2][i]
		for n = #past, 2, -1 do
			local a, b = past[n - 1], past[n]
			if at >= a[1] then
				x = a[2][i] + (b[2][i] - a[2][i]) * clamp((at - a[1]) / max(1e-4, b[1] - a[1]), 0, 1)
				break
			end
		end
		out[i] = x
	end
	return out
end
local function once(m: Me, name: string, now: boolean): boolean
	if now and not m.did[name] then
		m.did[name] = true
		return true
	end
	return false
end
local function set(m: Me, mode: string)
	m.mode, m.t = mode, 0
	m.from, m.spun = m.at, m.turn
	table.clear(m.did)
	if m.tow then
		Tow.leave(m.tow)
	end
end
-- Вес пришёлся на того, кто держит яйцо: проседают сани под другом или ватрушка под третьим.
local function thud(m: Me, party: any, v: number)
	if m.tow then
		Tube.thud(v)
	else
		party.dipV -= v
	end
end
-- Чужие камеры от яйца у третьего не вздрагивают.
local function jolt(m: Me, k: number)
	if not m.tow or m.who == 3 then
		Fx.shake(k)
	end
end

-- Позы. Сидит лицом назад, колени впереди.
local SIT = flat({ hip = { 1.45, 1.38 }, knee = { 1.25, 1.12 }, arm = { 1.05, 1.05 }, folds = { 1.1, 1.1 }, wide = { 0.25, 0.25 }, lean = 0.1, neck = 0.02 })
local HUG = flat({ hip = { 1.62, 1.55 }, knee = { 1.55, 1.45 }, arm = { 1.0, 1.0 }, folds = { 1.5, 1.5 }, wide = { 0.12, 0.12 }, lean = 0.26, neck = 0.1 })
local ELBOW = flat({ hip = { 1.7, 1.62 }, knee = { 1.6, 1.5 }, arm = { 0.95, 0.95 }, folds = { 2.35, 2.35 }, wide = { 0.32, 0.32 }, lean = 0.12, neck = 0.18 })
local JUGGLE = flat({ hip = { 1.45, 1.38 }, knee = { 1.25, 1.12 }, arm = { 0.15, 0.15 }, folds = { 1.5, 1.5 }, wide = { 0.12, 0.12 }, lean = 0, neck = 0.05 })
local GAPE = flat({ hip = { 1.4, 1.28 }, knee = { 1.2, 1.02 }, arm = { 2.1, 1.85 }, folds = { 0.6, 0.85 }, wide = { 0.7, 0.55 }, lean = -0.06, neck = 0.35 })
local CROUCH = flat({ hip = { 1.4, 1.52 }, knee = { 1.5, 1.38 }, arm = { 0.35, 0.1 }, folds = { 1.3, 1.0 }, wide = { 0.35, 0.55 }, lean = 0.3, neck = 0.35 })
-- Дальше таз сидит, как сидел, лицом назад, а к яйцу тянется корпус: поворот в поясе, наклон, крен. Дальняя нога задирается противовесом.
-- Записаны для яйца слева от друга, у каждой своё место тела. Подобраны так, чтобы ни одни сани не резали ноги.
type Stance = { pose: { number }, put: { number } }
local function mirror(side: number, s: Stance): ({ number }, { number })
	local p, b = table.clone(s.pose), table.clone(s.put)
	if side > 0 then
		for i = 1, 9, 2 do
			p[i], p[i + 1] = p[i + 1], p[i]
		end
		p[13], p[14], b[1], b[4], b[5] = -p[13], -p[14], -b[1], -b[4], -b[5]
	end
	return p, b
end
local function stance(x: number, y: number, z: number, yaw: number, roll: number, lean: number, twist: number, neck: number, arms: { number }): Stance
	return { put = { x, y, z, yaw, roll }, pose = flat({ hip = { 1.3, 1.0 }, knee = { 1.4, 1.1 }, arm = { arms[1], arms[2] }, folds = { arms[3], arms[4] }, wide = { arms[5], arms[6] }, lean = lean, neck = neck, twist = twist }) }
end
-- Хват с дороги. Привстал и показывает, взялся за спинку и спустился за борт, повис на руке у самой дороги, сани унесли, рывок, через бедро.
local STAND = stance(-0.38, 0.85, -0.05, 0.2, -0.08, 0.06, 0.4, 0.1, { 1.6, 0.6, 0.1, 1.1, 0.1, 0.3 })
local HALF = stance(-1.67, -1.4, -0.54, 0.66, 1.15, 0.13, -0.15, 0.2, { 0.5, 1.5, 0.5, 0.6, 1.0, 0.4 })
local HANG = stance(-2.23, -2.35, -1.02, 1, 1.64, 0.46, -0.29, 0.3, { 0.9, 1.5, 0.3, 0.6, 0.3, 0.4 })
local SWEPT = stance(-2.26, -2.37, -1.02, 1, 1.68, 0.48, -0.34, 0.3, { 0.6, 1.5, 0.2, 0.6, 0.2, 0.4 })
local SWING = stance(-2.51, -2.35, -1.22, 0.83, 1.76, 0.7, -0.43, 0.3, { 0.8, 1.3, 0.4, 0.6, 0.2, 0.3 })
local LIFT = stance(-2.71, -1.54, -1.24, -0.09, 0.86, 0.85, -0.89, 0.59, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local TUCK = stance(-2.76, -1.41, -1.64, -0.22, 0.86, 0.45, -0.05, 0.6, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local UNDER = stance(-2.57, -1.05, -1.76, -0.27, 0.78, 1.21, 0.64, 0.27, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local PULL = stance(-2.16, -0.63, -1.76, -0.24, 0.64, 1.01, 0.63, 0.14, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local KNEE = stance(-1.75, -0.36, -1.64, -0.18, 0.47, 0.74, 0.48, 0.18, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local WAIST = stance(-1.47, -0.15, -1.48, -0.04, 0.25, 0.53, 0.32, 0.21, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local CLUTCH = stance(-1.16, -0.1, -0.9, 0.05, 0.05, 0.36, 0.18, 0.2, { 1.4, 1.4, 0.8, 0.8, 0.2, 0.2 })
local HEAVE = stance(-0.95, -0.08, -0.9, 0, -0.06, 0.12, 0.05, 0.15, { 1.4, 1.4, 0.9, 0.9, 0.2, 0.2 })
local OVER = stance(-0.65, 0.05, -0.68, 0, -0.22, 0.04, -0.08, 0, { 1.3, 1.3, 1, 1, 0.2, 0.2 })
-- Ловля за бортом: повис на одной руке и вытянул вторую, яйцо вдавило его вниз, понёс к себе.
local REACH = stance(-2.38, -1.17, -0.21, 0.85, 1.17, 0.1, -0.3, 0.2, { 1.0, 1.5, 0.2, 0.6, 1.4, 0.4 })
local SAG = stance(-2.36, -1.42, -0.24, 0.82, 1.27, 0.16, -0.16, 0.25, { 0.8, 1.5, 0.3, 0.6, 1.0, 0.4 })
local DRAG = stance(-1.68, -1.23, -0.73, 0.58, 1.04, 0.27, -0.24, 0.26, { 0.9, 1.4, 0.4, 0.6, 0.8, 0.3 })

local DIP = stance(-1.55, -1.24, -1.05, 0.43, 1.2, 0.42, 0.19, 0.55, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local TURN = stance(-1.77, -1.17, -1.21, 0.27, 1.01, 0.75, 0.45, 0.58, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
local DRAW = stance(-2.07, -0.95, -1.53, -0.02, 0.73, 0.93, 0.58, 0.47, { 1.1, 1.1, 0.7, 0.7, 0.2, 0.2 })
-- Подъём общий у хвата и ловли за бортом: тело, яйцо и ладони по часам хвата. Протащил яйцо низом под грудь, взялся второй рукой и разогнулся с ним, как с гирей: голова над яйцом, а не сквозь него.
local HOIST: { Key } = { { 0.54, LIFT }, { 0.7, TUCK }, { 0.83, UNDER }, { 0.95, PULL }, { 1.06, KNEE }, { 1.17, WAIST }, { 1.28, CLUTCH }, { 1.36, HEAVE }, { 1.45, OVER } }
local RISING: { Key } = { { 0.625, V3(-3.35, -4.33, -1.86) }, { 0.785, V3(-2.83, -3.3, -2.84) }, { 0.915, V3(-2.4, -2.79, -3.28) }, { 1.035, V3(-2.13, -1.99, -3.47) }, { 1.145, V3(-1.88, -1.29, -3.4) }, { 1.255, V3(-1.74, -0.55, -3.21) }, { 1.365, V3(-1.48, 0.1, -2.83) }, { 1.44, V3(-1, 0.27, -2.5) }, { 1.52, V3(-0.45, 0.38, -2.22) }, { 1.6, V3(-0.04, 0.45, -1.88) }, { 1.69, LAP - V3(0, 0.1, 0) }, { 1.82, LAP } }
local GRIP: { Key } = { { 0.625, V3(0.06, -0, -1) }, { 0.785, V3(-0.99, -0.13, -0.06) }, { 0.915, V3(-0.99, 0.09, 0.1) }, { 1.035, V3(-0.96, -0.02, 0.28) }, { 1.145, V3(-0.88, -0.19, 0.44) }, { 1.255, V3(-0.87, -0.19, 0.45) }, { 1.365, V3(-0.94, -0.17, 0.31) }, { 1.62, V3(-0.8, -0.5, 0.33) } }
-- То же в осях груди: пока он разгибается, яйцо висит на руке и едет за телом, а не по часам.
local CHEST: { Key } = { { 0.465, V3(-1.31, 0.71, 1.52) }, { 0.625, V3(-2.31, -0.89, 1.44) }, { 0.705, V3(-2.3, -1.05, 0.2) }, { 0.785, V3(-1.77, -0.8, -1.14) }, { 0.915, V3(-0.54, 0.39, -1.61) }, { 1.035, V3(-0.23, 0.42, -1.55) }, { 1.145, V3(-0.13, 0.29, -1.51) }, { 1.255, V3(0.02, 0.28, -1.4) }, { 1.365, V3(0.06, 0.59, -1.54) } }
local CLASP: { Key } = { { 0.465, V3(-0.97, 0.18, -0.18) }, { 0.625, V3(-0.52, 0.76, -0.39) }, { 0.785, V3(-0.71, 0.52, 0.46) }, { 0.915, V3(-0.95, -0.08, 0.29) }, { 1.035, V3(-0.98, -0.15, 0.14) }, { 1.145, V3(-0.96, -0.26, 0.14) }, { 1.255, V3(-0.97, -0.22, 0.14) }, { 1.365, V3(-0.98, -0.21, 0.02) } }
local ASSIST: { Key } = { { 0.915, V3(0.98, -0.2, 0.04) }, { 1.035, V3(0.95, -0.31, 0) }, { 1.145, V3(0.98, -0.21, 0.04) }, { 1.255, V3(0.96, -0.16, 0.24) }, { 1.365, V3(0.94, -0.16, 0.29) } }
local function held(t: number): number
	if me and me.c.pal and not me.c.pal.knees then
		return 0 -- грудь R6 не гнётся: яйцо идёт своей дорогой над санями, рука за ним
	end
	return ease((t - 0.47) / 0.12) * (1 - ease((t - 1.3) / 0.13))
end
local AFTER = 0.22 -- в ловле за бортом подъём идёт по тем же часам, но позже
-- R6 не согнёт колен: сперва встаёт с яйцом на уступ обеими ногами и только потом садится.
local function upright(m: Me): number
	if not m.c.pal or m.c.pal.knees or m.mode ~= "grab" and not (m.mode == "catch" and m.how == 4) then
		return 0
	end
	return (m.nest[3] + m.legs + 0.05) * gate(if m.mode == "grab" then m.t else m.t - AFTER, 0.85, 1.36, 0.3, 0.34)
end
-- Из-за борта яйцо приходит к груди спереди, а не от дороги: начало своё, конец общий.
local function tail(keys: { Key }, from: number, first: { Key }): { Key }
	return table.move(keys, from, #keys, #first + 1, first)
end
local SCOOPED: { Key } = tail(HOIST, 4, { { 0.56, DIP }, { 0.7, TURN }, { 0.83, DRAW } })
local COMING: { Key } = tail(RISING, 4, { { 0.645, V3(-3.61, -1.93, -2.33) }, { 0.785, V3(-3.06, -2.14, -3.01) }, { 0.915, V3(-2.56, -2.11, -3.39) } })
local CHEST4: { Key } = tail(CHEST, 5, { { 0.645, V3(-0.87, 1.43, -1.4) }, { 0.785, V3(-0.66, 1.1, -1.45) }, { 0.915, V3(-0.42, 0.68, -1.51) } })
local CLASP4: { Key } = tail(CLASP, 5, { { 0.645, V3(-0.82, -0.25, 0.52) }, { 0.785, V3(-0.89, -0.23, 0.39) }, { 0.915, V3(-0.96, -0.17, 0.2) } })
local HELP: { Key } = { { 0.915, V3(0.96, 0.15, 0.25) }, { 1.035, V3(0.98, -0.05, 0.2) }, { 1.145, V3(1, 0.02, 0.01) }, { 1.255, V3(1, 0.07, 0.05) }, { 1.365, V3(0.99, -0.06, 0.11) }, { 1.62, V3(0.9, -0.4, 0.05) } }
-- Стартовые сани: где перила, куда упирается ближняя нога и как повёрнута подошва.
local POST, BRACE, SOLE = V3(-2.18, -0.9, 1.12), V3(-2, -3.45, -0.45), V3(-0.75, 0.65, 0).Unit
local OOPS = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 2.55, 2.55 }, folds = { 2.0, 2.0 }, wide = { 0.35, 0.35 }, lean = -0.05, neck = 0.2 })
local SAD = flat({ hip = { 1.45, 1.35 }, knee = { 1.25, 1.1 }, arm = { 0.45, 0.45 }, folds = { 0.35, 0.35 }, wide = { 0.05, 0.05 }, lean = 0.5, neck = -0.35 })
local CHEER = flat({ hip = { 1.35, 1.25 }, knee = { 1.05, 0.95 }, arm = { 2.85, 2.85 }, folds = { 0.15, 0.15 }, wide = { 0.18, 0.18 }, lean = -0.2, neck = 0.4 })

-- Как ловит. body: сдвиг тела x, y, z, поворот вокруг оси, крен. spot: куда падает яйцо. path: где оно потом, last: ложится на колени. s: сторона, куда улетело (для друга).
type Way = { body: (number, number) -> { number }, pose: (number) -> { number }, spot: (number, number, number, number) -> Vector3, path: (number, Vector3) -> { Key }, long: number }
local WAYS: { Way } = {
	{ -- Над головой: вскочил на задок и вытянулся. Вес сажает его в присед, потом на место. up: где середина стоящего тела.
		body = function(s: number, up: number) return { 0, up, -0.25, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { 0.3, 0.1 }, knee = { 0.5, 0.3 }, arm = { 2.95, 2.85 }, folds = { 0.15, 0.3 }, wide = { 0.12, 0.2 }, lean = -0.12, neck = 0.6 }) end,
		spot = function(s: number, half: number, up: number, tall: number) return V3(0, up + 3.4 + tall, -0.55) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.09, p - V3(0.03 * s, 0.35, 0.35) }, { 0.24, p - V3(0.1 * s, 1.2, 1.1) }, { 0.4, p - V3(0.12 * s, 1.95, 1.55) }, { 0.55, p - V3(-0.24 * s, 1.75, 1.5) }, { 0.68, p - V3(-0.2 * s, 2, 1.45) }, { 0.88, LAP + V3(0, 0.95, -0.25) }, { 1.03, LAP + V3(0, 0.1, -0.05) }, { 1.1, LAP - V3(0, 0.1, 0) }, { 1.22, LAP } } end,
		long = 1.26,
	},
	{ -- За спиной: сложился вперёд, яйцо падает на лопатки. Разогнулся и перебросил его через плечо в руки.
		body = function(s: number) return { 0, 0.75, -0.3, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { 1.55, 1.45 }, knee = { 1.35, 1.2 }, arm = { -0.9, -0.9 }, folds = { 0.55, 0.55 }, wide = { 0.5, 0.5 }, lean = 0.95, neck = 0.55, turn = -0.9 * s }) end,
		spot = function(s: number, half: number) return V3(0, 2.4, 0.2) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.1, p - V3(0, 0.25, 0) }, { 0.26, p - V3(-0.2 * s, 0.5, -0.05) }, { 0.4, p - V3(-0.28 * s, 0.42, 0) }, { 0.55, p - V3(0.12 * s, 0.35, 0) }, { 0.64, p + V3(0.75 * s, 0.3, 0.1) }, { 0.76, p + V3(1.05 * s, 1.5, -0.2) }, { 0.88, V3(0.9 * s, 4.4, -1.4) }, { 1.03, V3(0.3 * s, 2.75, -2.05) }, { 1.16, V3(0, 1.6, -2) }, { 1.35, LAP } } end,
		long = 1.45,
	},
	{ -- На колено: яйцо отскакивает от него, как мяч, и только потом в руки.
		body = function(s: number) return { 0, 0.75, -0.1, 0, 0 } end,
		pose = function(s: number) return flat({ hip = { if s < 0 then 2.2 else 1.3, if s < 0 then 1.3 else 2.2 }, knee = { if s < 0 then 1.9 else 1.2, if s < 0 then 1.2 else 1.9 }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.75, 0.75 }, lean = -0.2, neck = 0.1 }) end,
		spot = function(s: number, half: number) return V3(0.5 * s, 2.15, -1.45) end,
		path = function(s: number, p: Vector3) return { { 0, p }, { 0.07, p - V3(0, 0.12, 0) }, { 0.24, p + V3(-0.2 * s, 1.0, -0.15) }, { 0.43, p + V3(-0.35 * s, 0.1, -0.2) }, { 0.58, p + V3(-0.5 * s, -0.75, -0.2) }, { 0.71, p + V3(-0.42 * s, -0.12, -0.25) }, { 0.83, p + V3(-0.4 * s, -0.78, -0.2) }, { 1.02, LAP + V3(0, 0.65, -0.2) }, { 1.16, LAP + V3(0, 0.05, 0) }, { 1.23, LAP - V3(0, 0.1, 0) }, { 1.35, LAP } } end,
		long = 1.38,
	},
	{ -- За бортом: повис на одной руке, яйцо пляшет на кончиках пальцев второй.
		body = function(s: number)
			local _, b = mirror(s, REACH)
			return b
		end,
		pose = function(s: number)
			local pose = mirror(s, REACH)
			return pose :: any
		end,
		spot = function(s: number, half: number) return V3((half + 1.95) * s, -0.4, -0.5) end,
		path = function(s: number, p: Vector3) return onto({ { 0, p }, { 0.14, p - V3(0, 0.75, 0) }, { 0.23, p - V3(0, 0.85, 0.05) }, { 0.36, p + V3(0.05 * s, -0.25, -0.1) }, { 0.5, p - V3(0, 0.85, 0.15) }, { 0.6, p - V3(0, 1, 0.3) } }, COMING, AFTER, s) end,
		long = 2.08,
	},
}

---------------------------------------------------------------------------
-- Кто, где, куда
---------------------------------------------------------------------------
function M.on(): boolean
	return me ~= nil and me.mode ~= "wait"
end
-- Где середина тела, когда он стоит на задке саней, и насколько выше или ниже обычного он достаёт руками над головой.
local function stood(m: Me): (number, number)
	return m.nest[3] + m.legs, m.tall
end
-- Куда падает яйцо. R6 отбивает его ногой сидя, поэтому ниже.
local function spotOf(m: Me, s: number): Vector3
	if m.tow then
		return Tow.spotOf(m.tow, m.side)
	end
	local up, tall = stood(m)
	return WAYS[m.how].spot(s, m.half, up, tall) - V3(0, if m.how == 3 and m.c.pal and not m.c.pal.knees then 0.6 else 0, 0)
		+ (if m.how == 4 and m.berth then over(s, m.berth.reach[3]) else Vector3.zero)
end
-- Обход бортов этих саней, для яйца со стороны side.
local function berth(m: Me, side: number): Vector3
	local own = m.berth
	if not own then
		return Vector3.zero
	end
	local keys: { Key }
	if m.mode == "roll" then
		keys = { { 0.05, own.grab[1] }, { 0.15, own.grab[2] }, { 0.3, own.grab[3] }, { 0.5, own.grab[4] } }
		return over(side, track(keys, m.reach))
	elseif m.mode == "grab" then
		keys = { { 0, own.grab[4] }, { 0.15, own.grab[5] }, { 0.45, own.grab[6] }, { 0.76, own.grab[7] }, { 1.05, own.grab[8] }, { 1.25, own.grab[9] }, { 1.45, own.grab[10] }, { 1.56, own.grab[11] }, { 1.68, Vector3.zero } }
		return over(side, track(keys, m.t))
	elseif m.mode == "air" then
		keys = { { 0.3, Vector3.zero }, { 0.5, own.reach[1] }, { 0.68, own.reach[2] }, { 0.87, own.reach[3] } }
		return over(side, track(keys, m.arc))
	end
	keys = { { 0, own.reach[3] }, { 0.16, own.reach[4] }, { 0.48, own.reach[5] }, { 0.8, own.reach[6] }, { 1.05, own.reach[7] }, { 1.28, own.reach[8] }, { 1.48, own.reach[9] }, { 1.68, own.reach[10] }, { own.home or 1.84, Vector3.zero } }
	return over(side, track(keys, m.t))
end
local function wider(m: Me): number
	return if m.berth then -m.berth.grab[4].X else 0
end
-- За что держится рука, пока он висит. nil: не достаёт.
local function rail(m: Me): Vector3?
	if not m.berth then
		return POST
	end
	return (if m.mode == "roll" or m.mode == "grab" then m.berth.post else m.berth.post4) or nil
end
-- Для замера раскадровки: tools/preview/scenes/egg.luau.
function M.spy(): any
	return me
end
-- Яйцо везёт третий.
function M.towed(): boolean
	return me ~= nil and me.tow ~= nil
end
local function busy(): boolean
	local m = me
	return m ~= nil and m.mode ~= "wait" and m.mode ~= "over" and m.mode ~= "fell" and not (m.mode == "roll" and m.t < 0.3) and (m.mode ~= "tail" or M.watch())
end
-- Руки друга заняты: кидать нечем.
function M.busy(): boolean
	return busy() and not M.towed()
end
-- Кнопка третьего сейчас про яйцо: ловит, а подсечка ждёт.
function M.mine(): boolean
	local m = me
	return m ~= nil and m.tow ~= nil and m.who == 3 and (m.mode == "grab" or m.mode == "hold" or m.mode == "air" or m.mode == "catch")
end
-- Насколько кочка вправе подбросить друга над санями: пока он стоит ногами на задке или держится за спинку, ни на сколько.
function M.loose(): number
	local m = me
	return if m and not m.tow and (m.mode == "roll" and m.t > 0.3 or m.mode == "grab" or m.mode == "air" or m.mode == "catch" or m.mode == "hatch") then 0.05 else 1.3
end
-- Яйцо упущено, и видно, что с ним будет.
function M.watch(): boolean
	local m = me
	if not m or m.mode ~= "lost" and m.mode ~= "tail" or m.t < 0.1 then
		return false
	end
	local left = Fate.left()
	return if left then left > 0 else m.shell ~= nil and m.t < 4
end
-- Поймали с яйцом в руках: до рывка он ещё держит его, и ведёт его по-прежнему эта сцена.
-- Лицо друга в этот миг (Face) и куда он смотрит: вбок и вверх.
function M.mood(third: boolean?): (string?, number, number)
	local m = me
	if not m or (m.tow ~= nil) ~= (third == true) then
		return nil, 0, 0
	elseif m.mode == "roll" then
		return "firm", 0, -0.5
	elseif m.mode == "grab" then
		return if m.t < 0.9 then "effort" else "cheer", 0, -0.4
	elseif m.mode == "hold" then
		return "grin", 0, -0.35
	elseif m.mode == "air" then
		return "scared", 0, 0.9
	elseif m.mode == "catch" then
		return if m.t < 0.45 then "effort" else "cheer", 0, 0
	elseif m.mode == "hatch" then
		local q = if m.pop then m.t - m.pop else nil
		if q then
			local face = m.kind == "face"
			return if q < 0.22 then "oof" elseif q < (if face then 0.62 else 0.74) then "shock" elseif face and q < 1.02 then "worry" elseif q < (if face then 1.8 else 1.5) then "oof" else "cheer", 0, if q < 1.1 then 1 else 0
		end
		local t = m.t
		return if t < 0.45 then "worry" elseif t < 0.9 then "smug" elseif t < 1.12 then "shock" elseif t < 1.5 then "worry" else "scared", if t > 0.45 and t < 0.9 then 0.7 else 0, if t < 0.45 or t > 0.9 then -0.5 else 0
	end
	return nil, 0, 0
end
function M.clings(): boolean
	return me ~= nil and me.cling == true and not me.tow
end
-- Каюр оборачивается: 0 смотрит на дорогу, 1 на друга. И в какую сторону.
function M.glance(): (number, number)
	local m = me
	if not m then
		return 0, 1
	elseif m.tow and m.mode ~= "hatch" then
		return 0, 1 -- третий далеко позади: каюр смотрит на дорогу
	elseif m.mode == "hatch" then
		return gate(m.t, 0.3, Rules.FILM - 0.75, 0.45, 0.5), m.side
	elseif m.mode == "roll" then
		return 0.85 * ease((0.45 - (Rules.ROLL - m.t)) / 0.3) * (if m.reach > 0.8 then 1 else 0), m.side
	elseif m.mode == "grab" then
		return 0.85 * gate(m.t, -1, 0.75, 0.2, 0.3), m.side
	elseif m.mode == "air" then
		return 0.7 * gate(m.t, 0.15, 0.8, 0.18, 0.3), -m.way
	elseif m.mode == "catch" then
		return 0.6 * gate(m.t, 0.1, 0.55, 0.2, 0.3), m.side
	end
	return 0, 1
end
-- Каюр радуется вместе с другом, когда питомца поднимают над головой.
-- Кто правит санями: скользкий зверёк уходит к нему в руки.
-- Поменялись местами (Swap): за рулём теперь я или уже не я.
function M.turn(drive: boolean)
	if me then
		me.drive = drive
	end
end
-- Насколько друг уже встал к яйцу: 0 сидит как обычно.
function M.sunk(): number
	return if me then ease(me.sunk) else 0
end
function M.crew(mate: any)
	if me then
		me.mate = mate
	end
end
function M.joy(): boolean
	local m = me
	return m ~= nil and m.mode == "hatch" and m.pop ~= nil and m.t - m.pop > Born.JOY[m.kind] and m.t - m.pop < 2.6
end
-- Как идёт время: рядом с хватом и в миг, когда скорлупа лопается, медленнее. У обоих одинаково, чтобы лента пассажира не отставала.
function M.slow(): number
	return if me then me.k else 1
end
local function pace(m: Me, dt: number)
	local to = 1
	if m.tow and m.who ~= 3 then
		-- время замедляется только тому, кто ловит
	elseif m.mode == "grab" then
		to = if m.t < 0.2 then 0.5 else 1
	elseif m.mode == "hatch" then
		local at = m.pop or Born.POP
		to = if m.t > 1.72 and m.t < at + 0.3 then 0.38 else 1
	elseif m.mode == "catch" and not m.drive then
		to = if m.t < 0.13 then 0.42 else 1
	end
	m.k += (to - m.k) * (1 - exp(-dt * (if to < m.k then 26 else 9)))
end

-- Место друга без поправки под посадку этих саней (Seats): вся сцена снята от него.
local function bench(party: any): Vector3
	return party.hind - V3(0, party.fit.pal[1], party.fit.pal[2])
end
-- Дорога у сиденья друга: выровнена, без качки саней. Лицом назад, как друг.
local function roadAt(s: any, party: any, m: Me): CFrame
	if m.tow then
		return Tow.road(m.tow, 1 - m.arc) -- подбросило вместе с ним, в большой дуге летит уже само
	end
	local hind = bench(party)
	local d = s.d - hind.Z
	return Path.frame(d, s.x + hind.X, 0) * CFrame.new(0, m.rise, 0) * A(0, pi, 0)
end

-- Ладони на скорлупе: кисть подходит с той стороны, где локоть, и ложится плашмя.
local function palm(m: Me, limb: string, shoulder: Vector3, body: CFrame, egg: Vector3, o: any?)
	local opt: any = o or {}
	local side = if limb == "LH" then -1 else 1
	local elbow = shoulder:Lerp(egg, 0.42) + body:VectorToWorldSpace(V3(0.62 * side, -0.4, 0.1))
	local dir = (elbow - egg).Unit
	if opt.dir then
		dir = dir:Lerp(body:VectorToWorldSpace(V3(opt.dir.X * side, opt.dir.Y, opt.dir.Z)).Unit, opt.bias or 0.6).Unit
	end
	if opt.to then
		dir = dir:Lerp(opt.to, opt.bias).Unit
	end
	local far = shoulder - egg
	if far.Magnitude > R + (if m.mode == "grab" or m.how == 4 then 3.2 else 2.6) then
		return -- не достаёт: рука идёт в позе
	end
	local shell = m.shell :: Shell.Shell
	local x = Shell.reach(shell, m.turn:VectorToObjectSpace(dir))
	-- Кисть с предплечьем это коробка: едет к яйцу вдоль dir, пока не коснётся скорлупы любым местом.
	local st = m.c.mark.limbs and m.c.mark.limbs[limb]
	if st and st.bend then
		local knob = body * st.bend - shoulder -- локоть прошлого кадра: с той же стороны он будет и сейчас
		for _ = 1, 2 do
			local way = egg + dir * x - shoulder
			local far = clamp(way.Magnitude, 0.3, (st.l1 + st.l2) * 0.985)
			way = way.Unit
			local cosine = clamp((st.l1 ^ 2 + far ^ 2 - st.l2 ^ 2) / (2 * st.l1 * far), -1, 1)
			local out = knob - way * knob:Dot(way)
			local upper = (way * cosine + (if out.Magnitude > 0.01 then out.Unit else body.RightVector) * math.sqrt(1 - cosine * cosine)) * st.l1
			local fore = (way * far - upper).Unit
			local wing = upper:Cross(fore)
			local box = CFrame.fromMatrix(Vector3.zero, if wing.Magnitude > 0.02 then wing.Unit else fore:Cross(body.LookVector).Unit, fore)
			x += 0.6
			for _ = 1, 6 do
				local mid = dir * x - fore * HAND.Y
				local p = box:VectorToObjectSpace(-mid)
				local near = mid + box:VectorToWorldSpace(V3(clamp(p.X, -HAND.X, HAND.X), clamp(p.Y, -HAND.Y, HAND.Y), clamp(p.Z, -HAND.Z, HAND.Z)))
				local face = if near.Magnitude > 0.05 then near.Unit else dir
				x -= (near.Magnitude - Shell.reach(shell, m.turn:VectorToObjectSpace(face)) + 0.05) / max(0.35, face:Dot(dir))
			end
		end
	end
	if not opt.key then
		x -= m.slack[limb] -- сколько не хватило до скорлупы в прошлых кадрах
	end
	local at = dir * x
	Kit.hold(m.c, limb, opt.key or "shell", egg + at + dir * (opt.gap or -0.02), { soft = opt.soft or 0.12, lift = opt.lift, free = opt.free })
end
-- Рука тянется к яйцу, но не касается.
local function under(m: Me): number
	return Shell.reach(m.shell :: Shell.Shell, m.turn:VectorToObjectSpace(V3(0, -1, 0))) + ARM
end
local function toward(m: Me, limb: string, shoulder: Vector3, body: CFrame, to: Vector3, far: number, spread: number, soft: number?, rest: Vector3?, k: number?)
	local side = if limb == "LH" then -1 else 1
	local way = to - shoulder
	local len = min(far, max(0.8, way.Magnitude - R - 0.35))
	local at = way.Unit * len + body.RightVector * side * spread
	if rest and k then -- яйцо ещё высоко: руки наготове у груди
		at = at:Lerp(body:VectorToWorldSpace(rest * V3(side, 1, 1)), k)
	end
	Kit.hold(m.c, limb, "toward", shoulder + at, { soft = soft or 0.2, free = m.mode == "hatch" })
end
-- Рука от плеча в осях саней, пока показывает на яйцо: минус X к яйцу, Z вперёд. SWAY: чем отвечает тело (вбок, вверх, наклон).
local POINT: { Key } = { { 0.3, V3(-0.5, -0.9, -0.2) }, { 0.52, V3(-0.7, 1.45, 1.15) }, { 0.62, V3(-0.72, 1.2, 1.3) }, { 0.8, V3(-0.75, 1.3, 1.2) }, { 0.98, V3(-1.7, 1.15, 0) }, { 1.14, V3(-0.75, -1.25, 0.55) }, { 1.3, V3(-1.7, 1.15, 0) }, { 1.46, V3(-0.7, -1.3, 0.45) }, { 1.64, V3(-0.95, 1.05, 1.35) }, { 1.76, V3(-1, 0.85, 1.4) }, { 2, V3(-1.05, 0.9, 1.35) } }
local SWAY: { Key } = { { 0.25, V3(0, -0.03, 0.5) }, { 0.47, V3(0.12, 0.2, 0.3) }, { 0.7, V3(0.05, 0.05, -0.2) }, { 0.9, V3(0.3, 0.12, -0.5) }, { 1.06, V3(-0.12, -0.2, 0.7) }, { 1.22, V3(0.34, 0.12, -0.5) }, { 1.38, V3(-0.12, -0.24, 0.8) }, { 1.56, V3(0.25, 0.16, -0.5) }, { 1.75, V3(0.12, 0, 0) }, { 1.95, V3(0.1, 0, 0) } }
-- Голова и плечи поворачиваются к точке.
local function gaze(pose: { number }, body: CFrame, to: Vector3, k: number, waist: number?)
	local p = body:PointToObjectSpace(to) - V3(0, 1.5, 0)
	local turn = math.atan2(-p.X, -p.Z)
	local up = math.atan2(p.Y, V2(p.X, p.Z).Magnitude)
	if waist then -- пояс уже повёрнут позой: голова доворачивает, насколько может шея
		local mid = waist * pi / 2 -- смотрит всегда через одно плечо: иначе голова мечется, когда яйцо точно за спиной
		turn = mid + (turn - mid + pi) % (2 * pi) - pi
		pose[13] += (clamp(turn, pose[14] - 0.95, pose[14] + 0.95) - pose[13]) * k
	else
		turn = clamp(turn, -1.5, 1.5)
		pose[13] += (turn * 0.62 - pose[13]) * k
		pose[14] += (turn * 0.32 - pose[14]) * k
	end
	pose[12] += (clamp(up + pose[11] * (if waist then 0.5 else 0.85), -0.55, 0.8) - pose[12]) * k
end

local function smoke(at: Vector3, count: number, size: number, way: Vector3?)
	Fx.burst(if way then CFrame.lookAt(at, at + way) * A(-pi / 2, 0, 0) else CFrame.new(at), count, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = size, life = 0.55, speed = if way then 16 else 7, spread = if way then 16 else nil, smoke = true, gravity = -9 })
end
-- Брызги едут вместе с санями. Частицы остаются там, где родились, и на полном ходу летели бы в камеру, поэтому пускаем их вперёд со скоростью саней, а в стороны расходится конус.
local function spray(at: Vector3, way: Vector3, v: number, count: number, o: Make.Burst)
	local a = Make.anchor(CFrame.lookAt(at, at + way) * A(-pi / 2, 0, 0), Rig.root)
	local e = Make.emitter(a, o)
	e.Speed = NumberRange.new(v * 0.94, v + 0.2 * o.speed)
	local cone = math.deg(math.atan(0.7 * o.speed / max(v, 20)))
	e.SpreadAngle = Vector2.new(cone, cone)
	e:Emit(count)
	Debris:AddItem(a, o.life + 0.3)
end
local function sparks(at: Vector3, count: number, size: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WARM, color2 = HOT, size = size, life = 0.55, speed = speed, glow = 1, gravity = 45, tex = Art.ember })
end
---------------------------------------------------------------------------
-- Яйцо по дороге
---------------------------------------------------------------------------
-- За сколько до хвата подскакивает на кочке: ровно столько, чтобы у борта быть в верхней точке.
local function near(m: Me, s: any): boolean
	return abs(s.x - m.spec.lane * Balance.LANE) < Rules.NEAR
end
local function rolling(m: Me, s: any, party: any): (Vector3, CFrame)
	local t = m.t
	if m.tow then
		local d, x = Tow.rolling(m, s, near(m, s))
		local road = Path.frame(d, x, R + abs(sin(min(t, 1.38) / 0.46 * pi)) * 5 * exp(-t * 2))
		return road.Position, road.Rotation * A(-t * 13, 0, 0) * A(0, 0, pi / 2)
	end
	local r = Rules.ROLL - t
	local d = s.d - bench(party).Z + Rules.gap(t)
	local lane = m.spec.lane * Balance.LANE
	-- Упряжка шире саней: яйцо обкатывает её и у самых саней подваливает к борту.
	local x = lane + m.side * max(Rules.SIDE, m.wide)
	local start = m.side * (Balance.TRACK_HALF + 7)
	x += (start - x) * (1 - ease(t / 1.15))
	if near(m, s) then
		x += (s.x + m.side * (m.half + wider(m) + 0.8) - x) * ease((1.25 - r) / 1)
	end
	local road = Path.frame(d, x, R + abs(sin(min(t, 1.38) / 0.46 * pi)) * 5 * exp(-t * 2))
	-- Катится на боку. Быстрее 13 радиан в секунду глаз видит рябь.
	return road.Position, road.Rotation * A(-t * 13, 0, 0) * A(0, 0, pi / 2)
end

-- Полёт от дороги road, а не от саней: пока яйцо в воздухе, их качка его не касается, руки сами идут туда, где оно.
-- Возвращает место и поворот, насколько поворот ещё от саней, и долю большой дуги.
local function flying(m: Me, t: number, road: CFrame, root: CFrame): (Vector3, CFrame, number, number)
	local s = -m.way
	local leg = m.leg
	while not leg or t >= leg.at + leg.span and leg.n <= #m.hops do
		local n = if leg then leg.n + 1 else 1
		local span = m.hops[n]
		local to = if span then road:PointToObjectSpace(root * cup((if n % 2 == 1 then 1 else -1) * s, 0.12 * n)) else spotOf(m, s)
		leg = { n = n, at = if leg then leg.at + leg.span else 0, span = span or MAIN, from = if leg then leg.to else road:PointToObjectSpace(root * m.from), to = to }
		m.leg = leg
	end
	local u = clamp((t - leg.at) / leg.span, 0, 1)
	local p = lob(leg.from, leg.to, t - leg.at, leg.span)
	if leg.n <= #m.hops then
		return p, A(0.5 * sin(pi * u), 0, 0.6 * s * sin(pi * u)), 1, 0
	end
	return p, A(4 * pi * u, 0, 0) * A(0, 0, 2 * pi * u * s), max(1 - u * 5, u * 5 - 4, 0), u
end
local function flight(m: Me): number
	local sum = MAIN
	for _, h in m.hops do
		sum += h
	end
	return sum
end

-- Упало: летит и прыгает по дороге само, теряет ход, хранитель его догоняет.
local function loose(m: Me, s: any, dt: number)
	local f = m.free
	f.v -= V3(0, 62 * dt, 0)
	local d = Path.near(f.p)
	local road = Path.frame(d, 0)
	local ahead = road.LookVector
	local along = f.v:Dot(ahead)
	local want = s.v * (if f.hit then 0.5 else 0.72)
	f.v += ahead * (want - along) * (1 - exp(-dt * (if f.hit then 3.4 else 1.5)))
	-- К хранителю под нос, а не мимо.
	local rel = road:PointToObjectSpace(f.p)
	f.v += road.RightVector * ((Guard.x - rel.X) * 1.6 - f.v:Dot(road.RightVector)) * (1 - exp(-dt * 2.2)) * (if f.hit then 1 else 0)
	f.p += f.v * dt
	local floor = road.Position.Y + R
	if f.p.Y < floor and f.v.Y < 0 then
		f.p = V3(f.p.X, floor, f.p.Z)
		local slam = -f.v.Y
		f.v = V3(f.v.X, if slam > 7 then slam * 0.52 else 0, f.v.Z)
		f.hit = true
		if slam > 9 then
			Sound.play("land", 1.35, clamp(slam / 40, 0.2, 0.8))
			Fx.burst(CFrame.new(f.p - V3(0, R, 0)), 7, { color = WHITE, color2 = WARM, size = 1.4, life = 0.5, speed = 14, smoke = true, gravity = 14 })
			f.press = 0.3
		end
	end
	f.press = (f.press or 0) * exp(-dt * 14)
	f.w = min(f.w + dt * 20, 13)
	f.rot = CFrame.fromAxisAngle(road.RightVector, -f.w * dt * 0.8) * f.rot
	m.at, m.turn = f.p, f.rot
end
local function spill(m: Me, s: any, throw: Vector3)
	local road = Path.frame(s.d, 0)
	set(m, "lost")
	m.free = { p = m.at, v = road.LookVector * s.v * 0.9 + road:VectorToWorldSpace(throw), rot = m.turn, w = 5, hit = false }
end

-- Хранитель прыгает на сани, друг вздрогнул и выронил яйцо. Летит к камере, прыгает по снегу рядом с санями, катится, пока они тормозят, ложится на бок и остаётся на дороге.
-- Всё считается от саней: скорость теряют вместе. Сани тормозят резче, и часть их хода достаётся яйцу.
local function under_(party: any): CFrame
	local p = party.frame.Position
	local road = Path.frame(Path.near(p) - Path.fore, 0)
	return road * CFrame.new(road:PointToObjectSpace(p).X, 0, 0)
end
-- С какой скоростью бросить, чтобы упало у борта с той стороны, где камера.
local function aim(m: Me, party: any, up: number): Vector3
	local p = under_(party):PointToObjectSpace(m.at)
	local way = if Guard.side < 0 then -1 else 1
	if m.tow then -- с ватрушки: рядом с ней, в сторону от саней
		local off = m.side * max(m.half + R + 3.1, m.side * p.X + 4)
		local long = (up + math.sqrt(up * up + 124 * max(p.Y - R, 0))) / 62
		return V3((off - p.X) / long, up, 0.8)
	end
	local long = (up + math.sqrt(up * up + 124 * max(p.Y - R, 0))) / 62
	return V3(((m.half + R + 3.1) * way - p.X) / long, up, (clamp(p.Z, 1, 4.5) - p.Z) / long + 0.8)
end
local function fall(m: Me, party: any, v: Vector3)
	local road = under_(party)
	set(m, "fell")
	m.cling = false
	Tube.egg = nil
	m.free = { p = road:PointToObjectSpace(m.at), v = v, rot = road.Rotation:Inverse() * m.turn, press = 0.2, home = road, hits = 0, rock = 0, rockV = 0 }
end
-- Лапа хранителя, его хвост или борода на пути: яйцо соскальзывает с них и откатывается, а не проходит насквозь. Место каждой берётся по точкам её подошвы.
local function shoved(f: any, road: CFrame, half: number, long: number): Vector3
	local out = Vector3.zero
	local rig = Guard.rig
	local way = if f.p.X < 0 then -1 else 1
	for _, g in if rig and rig.anim and rig.anim.b then rig.anim.b.low else {} do
		local bone = (rig :: any).nodes[g.i].world
		local joint = road:PointToObjectSpace(bone.Position)
		if V2(joint.X - f.p.X, joint.Z - f.p.Z).Magnitude < g.reach + 2 * R and #g.q > 0 then
			local mid, deep = Vector3.zero, 1e9
			for _, q in g.q do
				local w = road:PointToObjectSpace(bone * q)
				mid += w / #g.q
				deep = min(deep, w.Y)
			end
			local wide = 0
			for _, q in g.q do
				local w = road:PointToObjectSpace(bone * q)
				wide = max(wide, V2(w.X - mid.X, w.Z - mid.Z).Magnitude)
			end
			local gap = V3(f.p.X - mid.X, 0, f.p.Z - mid.Z)
			local need = (if rig and rig.id == "forest_leshy" then 1.5 else 0.85) * wide + R - gap.Magnitude -- у лешего пальцы длиннее подошвы
			if need > 0 and f.p.Y - R < max(joint.Y, mid.Y) and f.p.Y + R > deep then
				gap += V3(way * 0.7 * wide, 0, 0) -- к камере, там пусто
				out += gap.Unit * need
			end
		end
	end
	local side = half + R + 0.2 - abs(f.p.X)
	if f.hits > 0 and side > 0 and abs(f.p.Z) < long + R then
		out += V3(way * side, 0, 0) -- сани
	end
	return out
end
local function tumble(m: Me, sh: Shell.Shell, party: any, dt: number)
	local f = m.free
	-- Сани трогаются дальше без него: последнее место запомнено.
	local road: CFrame = f.home
	if not f.left then
		road = under_(party)
		local gone = max(0, -f.home:PointToObjectSpace(road.Position).Z) -- сколько сани проехали за кадр
		local pace = gone / max(dt, 1e-3)
		f.v -= V3(0, 0, clamp((f.pace or pace) - pace, 0, 60) * 0.012)
		f.pace, f.home = pace, road
		f.left = m.t > 1.2 and pace < 0.5
	end
	f.v -= V3(0, 62 * dt, 0)
	f.p += f.v * dt
	local push = if m.t > 0.35 and not f.left then shoved(f, road, m.half, party.sled.size.Z / 2) else Vector3.zero
	if push.Magnitude > 0.02 then
		local n = push.Unit
		f.v -= n * min(f.v:Dot(n), 0) * 1.35
		push = n * min(push.Magnitude * (1 - exp(-dt * 16)), 16 * dt)
		f.p += push
		f.calm = false
	end
	local out = f.rot:Inverse() * V3(0, -1, 0)
	local floor = Shell.skin(sh, out)
	local low = f.p.Y <= floor + 0.02
	if low then
		local slam = -f.v.Y
		f.p = V3(f.p.X, floor, f.p.Z)
		if slam > 7 then
			f.hits += 1
			f.v = V3(f.v.X * (if f.hits > 1 then 0.6 else 0.26), slam * 0.42, f.v.Z * 0.5)
			f.press = min(0.34, slam / 90)
			f.spin = (f.spin or 0) * 0.6
			local at = road * V3(f.p.X, 0.1, f.p.Z)
			Sound.play("land", 1.3, clamp(slam / 36, 0.25, 0.8))
			Fx.burst(CFrame.new(at + V3(0, 0.6, 0)), 6 + math.floor(slam / 4), { color = WHITE, color2 = WARM, size = 1.3, life = 0.55, speed = 7 + slam * 0.3, smoke = true, gravity = 16 })
			if f.hits == 1 then
				Shell.crack(sh, max(sh.level, 1), road:VectorToWorldSpace(f.v))
			end
		else
			f.v = V3(f.v.X, 0, f.v.Z) * exp(-dt * 2.8)
			low = true
		end
	end
	local flat_ = V3(f.v.X, 0, f.v.Z) + push / max(dt, 1e-3)
	if low and f.hits > 0 then
		-- На снегу: длинная ось опускается поперёк хода, и дальше катится вокруг неё.
		local axis = f.rot.UpVector
		local lie = V3(axis.X, 0, axis.Z)
		if flat_.Magnitude > 1.5 then
			local across = flat_.Unit:Cross(V3(0, 1, 0))
			lie += across * 0.35 * (if lie:Dot(across) < 0 then -1 else 1)
		end
		if lie.Magnitude > 0.05 then
			local to = lie.Unit
			local turn = axis:Cross(to)
			if turn.Magnitude > 1e-4 then
				f.rot = CFrame.fromAxisAngle(turn.Unit, math.asin(clamp(turn.Magnitude, 0, 1)) * (1 - exp(-dt * 8))) * f.rot
			end
		end
		axis = f.rot.UpVector
		local roll = flat_:Dot(V3(0, 1, 0):Cross(axis)) / R -- без проскальзывания
		f.rockV += (-46 * f.rock - 3.2 * f.rockV) * dt
		f.rock += f.rockV * dt
		if flat_.Magnitude < 1.4 and not f.calm then
			f.calm, f.rockV = true, (if roll < 0 then -1 else 1) * 2.4 -- остановилось: качнулось туда-сюда
		end
		f.rot = CFrame.fromAxisAngle(axis, (if f.calm then f.rockV else -roll) * dt) * f.rot
	else
		f.spin = f.spin or 7
		local round = if flat_.Magnitude > 0.5 then V3(0, 1, 0):Cross(flat_).Unit else V3(1, 0, 0)
		f.rot = CFrame.fromAxisAngle(round, f.spin * dt) * f.rot
	end
	f.press = (f.press or 0) * exp(-dt * 13)
	m.at, m.turn = road * f.p, road.Rotation * f.rot
	Shell.put(sh, CFrame.new(m.at) * m.turn, f.press)
end

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
-- Круг в пути: перекинул из руки в руку, подул, остудил пальцы, прижал локтями.
local HOP, DWELL, UP = 0.44, 0.14, 0.34 -- UP: подбросил с колен и поймал обратно на колени
local TOSS = UP + 4 * (HOP + DWELL) + DWELL + UP
local LOOP = TOSS + 4.28
local BEAT = 1.08 -- передышка после ловли
type Hold = { at: Vector3, pose: { number }, left: string, right: string, tilt: number }
local function carrying(m: Me): Hold
	if m.ct < 0 then
		return { at = LAP, pose = mix(SIT, HUG, 0.9), left = "side", right = "side", tilt = 0 }
	end
	local t = m.ct % LOOP
	if t < UP then
		return { at = lob(LAP, cup(1), t, UP), pose = mix(HUG, JUGGLE, ease(t / UP)), left = "toss", right = "toss", tilt = -0.3 * ease(t / UP) }
	elseif t > TOSS - UP - DWELL and t < TOSS then
		local q = t - TOSS + UP
		local k = ease(q / UP)
		return { at = if q < 0 then cup(1) - V3(0, 0.2 * sin(pi * (q / DWELL + 1)), 0) else lob(cup(1), LAP, q, UP), pose = mix(JUGGLE, HUG, k), left = if q < 0 then "toss" else "side", right = if q < 0.1 then "toss" else "side", tilt = -0.3 * (1 - k) }
	elseif t < TOSS then
		t -= UP
		local n = math.floor(t / (HOP + DWELL))
		local from = if n % 2 == 0 then 1 else -1
		local q = t - n * (HOP + DWELL)
		local a, b = cup(from), cup(-from)
		local at = if q < DWELL then a - V3(0, 0.2 * sin(pi * q / DWELL), 0) else lob(a, b, q - DWELL, HOP)
		local pose = mix(JUGGLE, JUGGLE, 0)
		pose[15] += 0.1 * from * (if q < DWELL then 1 else 1 - 2 * (q - DWELL) / HOP) -- клонится за яйцом
		return { at = at, pose = pose, left = "toss", right = "toss", tilt = -0.3 * from * (if q < DWELL then 1 else 1 - 2 * (q - DWELL) / HOP) }
	elseif t < TOSS + 1.58 then
		-- Набрал воздуха и дует. Два раза.
		local q = t - TOSS
		local blow = max(gate(q, 0.35, 0.68, 0.12), gate(q, 0.98, 1.3, 0.12))
		local wind = max(gate(q, 0.05, 0.3, 0.18, 0.1), gate(q, 0.72, 0.95, 0.12, 0.08))
		local pose = mix(SIT, HUG, 0.9)
		pose[11] += 0.05 * blow - 0.42 * wind
		pose[12] += -0.3 * blow + 0.3 * wind
		return { at = LAP + V3(0, 0.1 * wind, 0), pose = pose, left = "side", right = "side", tilt = 0.06 * sin(t * 9) }
	elseif t < TOSS + 2.88 then
		-- Левая держит, правую трясёт и дует на пальцы.
		local q = t - TOSS - 1.58
		local pose = mix(SIT, HUG, 0.6)
		local cool = gate(q, 0.42, 1.05, 0.16)
		pose[6], pose[8], pose[10] = 1.5 + 0.25 * cool, 1.1 + 0.95 * cool, 0.75 - 0.6 * cool
		return { at = LAP + V3(-0.12, 0.02, 0), pose = pose, left = "side", right = if q > 1.12 then "side" else "shake", tilt = 0.12 }
	end
	-- Ладоням горячо: держит локтями, кисти в воздухе.
	local q = t - TOSS - 2.88
	local pose = mix(HUG, ELBOW, gate(q, 0, 1.1, 0.2, 0.25))
	return { at = LAP + V3(0, -0.02, 0.1 * gate(q, 0, 1.1, 0.2, 0.25)), pose = pose, left = if q > 1.12 then "side" else "elbow", right = if q > 1.12 then "side" else "elbow", tilt = 0.05 * sin(t * 14) }
end

-- Опоры, подобранные под эти сани: с полными руками он ни кадра не висит в воздухе. Пока одна стопа переступает, другая уже держит.
local function propped(m: Me, side: number, put: (string, string, Vector3, number, number?, Vector3?) -> ()): boolean
	local out = m.how == 4 and (m.mode == "air" or m.mode == "catch") -- ловит за бортом
	local own = m.berth and (if m.mode == "roll" or m.mode == "grab" then m.berth.prop elseif out then m.berth.prop4 else nil)
	local t = if m.mode == "roll" then m.t - Rules.ROLL elseif m.mode == "air" then m.t - flight(m) else m.t
	if not own or t < own[1][2] or not m.c.pal.knees then
		return false
	end
	local on = not (m.berth and m.berth.perch)
	for i, p in own do
		if t >= p[2] and t < p[3] then
			on = true
			put(if (p[1] == "near") == (side < 0) then "LF" else "RF", (if p[8] then "hook" else "prop") .. i, over(side, p[4]), p[6] or 0.2, p[7] or 1.05, over(side, p[5]))
		end
	end
	return on
end
-- Ноги на санях. Для ловли над головой вскакивает на уступ задка, для хвата одна остаётся на уступе, другая упирается в борт.
local function stand(m: Me, root: CFrame)
	local c, side = m.c, -m.side
	local loose = false -- эта стопа только идёт к опоре, тело к ней пока не тянется
	local function put(limb: string, key: string, at: Vector3, soft: number, lift: number?, up: Vector3?)
		local own_ = string.find(key, "^prop") or string.find(key, "^hook") -- hook: зацепился носком, колену можно быть по любую сторону
		if not c.pal.knees and string.sub(key, 1, 3) == "far" and (key ~= "far0.3" or m.mode ~= "grab" and m.mode ~= "catch") then
			return -- у R6 колени не гнутся: стоит на одной ноге, вторая свободна
		end
		if not own_ and m.berth and (m.mode == "roll" or m.mode == "grab" or m.how == 4) then
			local own = if m.mode == "roll" or m.mode == "grab" then m.berth.foot[key] else m.berth.foot4[key]
			if own == false then
				return
			end
			local s_ = if m.mode == "roll" or m.mode == "grab" then side else -m.way
			at = if own then over(s_, own) else at
			local face_ = m.berth.sole and m.berth.sole[key]
			up = if face_ and (m.mode == "roll" or m.mode == "grab") then over(s_, face_.Unit) else up
		end
		Kit.hold(c, limb, key, (if key == "perch" and m.deck then m.deck else root) * at, { up = root:VectorToWorldSpace(up or V3(0, 1, 0)), soft = soft, lift = lift, free = loose or key == "lift" and m.mode == "catch", out = string.find(key, "prop", 1, true) == 1 })
	end
	if not c.pal.knees and (m.how == 2 or m.how == 3) and (m.mode == "air" or m.mode == "catch") then
		return -- R6 складывается пополам и поддаёт ногой сидя
	end
	if propped(m, if m.mode == "roll" or m.mode == "grab" then side else -m.way, put) then
		local b = m.berth
		if b and b.perch and b.share and m.how == 4 and m.mode == "catch" and m.t > b.share then
			for i, limb in { "LF", "RF" } do
				if not (c.mark.holds and c.mark.holds[limb]) then
					put(limb, "perch", V3((i * 2 - 3) * b.perch.X, b.perch.Y, b.perch.Z), 0.25, 0.35)
				end
			end
		end
		return
	end
	local last = if m.how == 1 then 0.94 elseif m.how == 2 then 1 else 0.92
	local perch = m.berth and c.pal.knees and m.berth.perch
	local rise = m.berth and m.berth.rise -- этим встаёт на уступ, по бокам упирается только сидя
	local late = if m.berth and m.berth.late then m.berth.late elseif rise then 0.2 else 0.35 -- вторая стопа ждёт, пока таз опустится
	if perch and (m.mode == "hold" or m.mode == "grab" or m.mode == "air" and m.how < 4 and (not rise or m.arc <= 0.42) or m.mode == "catch" and (if m.how == 4 then m.t > 1 else not rise or m.t >= last + late)) then
		-- Под этим местом саней нет: стоит и сидит, упираясь стопами в две дуги по бокам.
		for i, limb in { "LF", "RF" } do
			if not (m.how == 3 and (i == 1) == (m.way > 0) and (m.mode == "air" and m.arc > 0.72 or m.mode == "catch" and m.t < 0.5)) then
				put(limb, "perch", V3((i * 2 - 3) * perch.X, perch.Y, perch.Z), 0.25, 0.35)
			end
		end
		return
	end
	if m.how < 4 and (m.mode == "air" and m.arc > 0.42 or m.mode == "catch" and m.t < last + late) then
		for i, limb in { "LF", "RF" } do
			local knee = m.how == 3 and (i == 1) == (m.way > 0) and (m.mode == "air" and m.arc > 0.72 or m.mode == "catch" and m.t < 0.5) -- этим коленом он отбивает
			if not knee and (i == 1 or m.mode == "catch" or m.arc > 0.48) and (m.mode == "air" or m.t < last + late * (i - 1)) then
				local up = if m.mode == "air" then m.arc < 0.5 + 0.06 * i else m.t > last - 0.2 + late * (i - 1) -- вставая, переносит стопу над краем, садясь, свешивает за него: сперва одну, потом другую
				local x = (i * 2 - 3) * 0.48
				-- Вес повёл в сторону: переступил.
				local aside = m.mode == "catch" and m.t > 0.2 and (i == 2) == (m.way < 0)
				if aside then
					x += (m.berth and m.berth.aside or 0.42) * (i * 2 - 3)
				elseif m.mode == "air" and not up and m.arc > 0.6 + 0.05 * i and m.arc < 0.74 + 0.05 * i then
					aside = true -- шаг под яйцо и обратно, пока оно падает
					x -= 0.34 * m.way
				end
				if not c.pal.knees and m.mode == "catch" and m.t > 0.34 and not aside then
					continue -- прямые ноги врозь не достанут до уступа обе: стоит на одной
				end
				if perch and up and m.mode == "catch" then
					loose = true
					put(limb, "perch", V3((i * 2 - 3) * perch.X, perch.Y, perch.Z), 0.25, 0.35)
					loose = false
					continue
				end
				put(limb, if up then "lift" elseif aside then "aside" else "step", V3(x, m.nest[3] + (if up then 0.55 elseif i == 1 and m.berth and m.berth.sag then -(if aside then m.berth.sag.Y else m.berth.sag.X) else 0), m.nest[4] - (if up then 0.7 else 0)), if up then 0.14 elseif aside then 0.17 else 0.25, if aside then 0.28 else 0.15)
			end
		end
	elseif m.how == 4 and (m.mode == "air" and m.arc > 0.4 or m.mode == "catch" and m.t < (if m.berth then 1.6 elseif not c.pal.knees then 1.72 else 1.9)) then
		local w = -m.way
		local low = if m.mode == "catch" then 0.08 * ease((m.t - 0.6) / 0.2) else 0 -- таз ушёл назад, носок приподнялся
		local on = if m.mode == "air" then m.arc < 0.52 else m.t > (if not c.pal.knees then 1.26 elseif m.berth then m.berth.early or 1.12 else 1.12) -- нога уходит за край раньше, чем опустится таз
		local over_ = m.mode == "air" and not on and m.arc < 0.74 -- переносит ногу сзади над углом саней
		local low_ = not c.pal.knees and not on and not over_ and not (m.mode == "catch" and m.t > 0.72) -- прямая нога до уступа шла бы сквозь борт: пока висит, упирается в полоз
		if low_ then
			put(if w < 0 then "LF" else "RF", "brace", over(w, BRACE), 0.24, 0.1, over(w, SOLE))
			return
		end
		if m.mode == "air" or m.t < 1.6 then -- садясь, снимает стопы по одной: последней ту, что на середине уступа
			put(if w < 0 then "LF" else "RF", if on then "ledge" elseif over_ then "clear" else "edge", over(w, if over_ then V3(-1.75, m.nest[3] + 0.35, m.nest[4] - 0.85) else V3(if on then -0.75 else -1.36, m.nest[3] - (if on then 0 else 0.07 + low), m.nest[4])), if over_ then 0.16 else 0.22, if m.berth then m.berth.lift or 0.2 else 0.2)
		end
		if m.mode == "catch" or m.arc > 0.5 then
			local back = m.mode == "catch" and m.t > 1.26
			local near_ = m.mode == "catch" and m.t > 0.96 and c.pal.knees -- таз вынесло далеко вбок: подшагнул под него
			put(if w < 0 then "RF" else "LF", if back then "far0.3" elseif near_ then "far-0.8" else "far-0.6", over(w, V3(if back then 0.3 elseif near_ then -0.8 else -0.6, m.nest[3] - (if back then 0 else 0.08 + low), m.nest[4])), 0.22, 0.2)
		end
	elseif m.mode == "lost" and m.arc <= 0 and m.t < 0.3 + 0.4 * m.reach then
		put(if side < 0 then "RF" else "LF", "far0.3", over(side, V3(0.3, m.nest[3], m.nest[4])), 0.24, 0.2)
		put(if side < 0 then "LF" else "RF", "ledge", over(side, V3(-0.75, m.nest[3], m.nest[4])), 0.28, 0.2)
	elseif m.mode == "roll" and m.t > 0.3 or m.mode == "grab" and m.t < (if m.c.pal.knees then 1.46 else 1.6) then
		local near_, far = if side < 0 then "LF" else "RF", if side < 0 then "RF" else "LF"
		local h, t = m.reach, if m.mode == "grab" then m.t else 0
		local x = if h < 0.07 or t > 1.2 then 0.3 elseif t > (if m.berth then 0.32 else 0.52) or h < 0.3 then -0.6 else -1.2 -- переступает к краю вслед за тазом: иначе нога тянула бы его назад
		put(far, "far" .. x, over(side, V3(x, m.nest[3] - (if x < -1 then 0.13 elseif x < 0 then 0.08 else 0), m.nest[4])), 0.24, if t > 0.5 and t < 0.8 and not m.berth then 0.4 else 0.2) -- в подхвате голень переступает через угол борта
		if t > (if not m.berth then 0.5 elseif m.berth.sole and m.berth.sole.brace then 0.37 else 0.44) or h < 0.17 then
			local out = t > 0 and t < 1.02
			put(near_, if out then "edge" else "ledge", over(side, V3(if out then -1.42 else -0.75, m.nest[3] - (if out then 0.07 else 0), m.nest[4])), 0.28, 0.2)
		else
			-- Нога обходит край саней сзади и только потом ищет упор.
			local way = h < 0.28
			put(near_, if way then "clear" else "brace", over(side, if way then V3(-1.7, -1.7, -1.35) else BRACE), if way then 0.2 else 0.3, 0.1, over(side, SOLE))
		end
	end
end

local SPRING = { 15, 15, 15, 13, 13 }
-- Тело съезжает по скамье и поворачивается на пружинах: у сцен нет стыков.
local function shift(m: Me, dt: number, want: { number }): CFrame
	local n = max(1, math.ceil(min(dt, 0.1) * 120 - 1e-6))
	local h = min(dt, 0.1) / n
	for i = 1, 5 do
		local w = SPRING[i]
		for _ = 1, n do
			m.vel[i] += ((want[i] - m.body[i]) * w * w - m.vel[i] * 1.35 * w) * h
			m.body[i] += m.vel[i] * h
		end
	end
	local b = m.body
	return CFrame.new(b[1], b[2], b[3]) * A(0, b[4], 0) * A(0, 0, b[5])
end

-- Сиденье друга, поправленное под задок этих саней: вместо поправки обычной посадки, сколько её сейчас осталось (own).
local function nested(m: Me?, root: CFrame): CFrame
	local k = if m then ease(m.sunk) else 0
	return if m and k > 0 then root * CFrame.new(0, (m.nest[1] - m.pal[1] * m.own) * k, (m.nest[2] + m.pal[2] * m.own) * k) else root
end
-- Голова и грудь отодвигают яйцо от себя: у каждого тела они свои.
local function aside(m: Me, d: any, chest: CFrame, head: CFrame, extra: { any }?): Vector3
	local at, trunk = m.at, d.model:FindFirstChild("UpperTorso") or d.model:FindFirstChild("Torso")
	local all: { any } = { { chest, trunk.Size / 2, if d.knees then nil else -0.06 }, { head, d.model.Head.Size / 2, 0.02 } }
	for _, b in extra or {} do
		table.insert(all, b)
	end
	for _ = 1, 3 do
		for _, b in all do
			local half: Vector3 = b[2]
			local p = b[1]:PointToObjectSpace(at)
			local far = at - b[1] * V3(clamp(p.X, -half.X, half.X), clamp(p.Y, -half.Y, half.Y), clamp(p.Z, -half.Z, half.Z))
			if far.Magnitude > 0.05 then
				at += far.Unit * max(0, Shell.reach(m.shell :: Shell.Shell, m.turn:VectorToObjectSpace(-far.Unit)) - (b[3] or 0.08) - far.Magnitude)
			end
		end
	end
	return at
end
-- Сустав мог не успеть за яйцом: тогда яйцо остаётся в ладони, а не там, где его ждали.
local POLE = 1.76 -- дальше от себя яйцо упёрлось бы в древко флага
local function cling(m: Me, d: any, body: CFrame)
	local shell = m.shell :: Shell.Shell
	local goal = m.at
	local _, _, head, chest = Kit.joints(d, body)
	-- Бёдра тоже отодвигают яйцо, и пустая ладонь, когда оно падает в неё, а у R6, где рука из одной кости, и любая рука, которая его не держит.
	local extra: { any } = {}
	for _, limb in { "LH", "RH", "LF", "RF" } do
		local st = m.c.mark.limbs and m.c.mark.limbs[limb]
		local bone, half: Vector3 = Kit.palm(d, body, limb)
		if d.knees and bone and st and st.key == "shell" then
			-- Толстое предплечье входило в скорлупу раньше ладони.
			for _, part in { "LowerArm", "UpperArm" } do
				local fore, thick = Kit.palm(d, body, limb, part)
				table.insert(extra, { fore, thick, 0.11 })
			end
		elseif bone and not (st and st.key == "shell") and (limb == "LF" or limb == "RF" or not d.knees or m.mode == "hold" or m.mode == "catch" and m.how == 2) then
			table.insert(extra, { bone, half })
		end
	end
	local squash = Shell.grow(m.press)
	for turn = 1, 11 do
		local move = Vector3.zero
		for _, limb in { "LH", "RH" } do
			local st = m.c.mark.limbs and m.c.mark.limbs[limb]
			local fist: any, half: Vector3 = Kit.palm(d, body, limb)
			if not st or st.key ~= "shell" then
				m.slack[limb] = 0
			end
			if st and fist and st.key == "shell" then
				local p = fist:PointToObjectSpace(m.at)
				local far = fist * V3(clamp(p.X, -half.X, half.X), clamp(p.Y, -half.Y, half.Y), clamp(p.Z, -half.Z, half.Z)) - m.at
				local axis = fist * V3(0, clamp(p.Y, -half.Y, half.Y), 0) - m.at
				if far.Magnitude < 0.05 and axis.Magnitude > 0.01 then
					move -= axis.Unit * (Shell.reach(shell, m.turn:VectorToObjectSpace(axis.Unit)) + half.X - axis.Magnitude) -- середина яйца внутри руки
				elseif far.Magnitude > 0.05 then
					-- Скорлупа не шар: первой её касается та точка ладони, под которой меньше всего места.
					local gap = 9
					for i = 0, 99 do
						local q = fist * (half * V3(i % 5 / 2 - 1, i // 5 % 4 / 1.5 - 1, i // 20 / 2 - 1)) - m.at
						local o = m.turn:VectorToObjectSpace(q) / squash
						local s = o.Magnitude - Shell.skin(shell, o.Unit)
						if s < gap then
							far, gap = q, s
						end
					end
					if turn > 10 then
						-- Две ладони с разных сторон тянут яйцо каждая к себе и не дотягиваются обе: дальше сомкнутся сами.
						m.slack[limb] = clamp(m.slack[limb] + (gap + 0.02) * min(1, m.c.dt * 14) * (if st.step >= 1 then 1 else 0), -0.12, 0.3)
					end
					-- От 0 до 0,06 вглубь ладонь просто лежит: иначе две руки тянут яйцо каждая к себе.
					move += far.Unit * clamp(if gap > 0 then gap + 0.04 else min(gap + 0.06, 0), -0.6, 0.6) * ease(st.w) * max(ease(st.step), 1 - max(0, abs(gap) - 0.1) / 0.3) -- почти коснулась: уже держит
				end
			end
		end
		if turn > 10 then
			-- Плечо и предплечье отодвинули яйцо, а ладонь должна касаться: доводит до неё, сколько не хватает.
			if move.Magnitude > 0.1 then
				m.at += move.Unit * min(0.09, move.Magnitude - 0.1)
			end
			break
		end
		m.at += move * 0.8
		m.at = aside(m, d, chest, head, extra)
	end
	local seat = m.seat
	if m.mode == "hatch" and not m.pop and seat then
		-- Рука берётся за скорлупу и отпускает её сразу, а сдвиг от неё приходит мягко: иначе яйцо прыгает за кадр.
		local drag = seat:VectorToObjectSpace(m.at - goal)
		drag = if m.drag then m.drag:Lerp(drag, 1 - exp(-m.c.dt * 20)) else drag
		m.drag = drag
		local p = seat:PointToObjectSpace(goal + seat:VectorToWorldSpace(drag))
		m.at = seat * V3(p.X, p.Y, max(p.Z, if m.tow then -2.2 else -POLE))
	else
		m.drag = nil
	end
	Shell.put(shell, CFrame.new(m.at) * m.turn, m.press)
end

-- Зверёк: место после позы друга, до его рук. Последние полсекунды спрыгивает и тает в звёздах.
local function born(m: Me, root: CFrame, body: CFrame, chest: CFrame, head: CFrame, l: Vector3, r: Vector3, dt: number)
	local rig, q = m.rig, m.t - (m.pop :: number)
	if not rig then
		return
	end
	local mate = m.mate
	local h = rig.height / m.pet.k
	local scene: Born.Scene = {
		q = min(q, Born.BYE), s = -m.side, h = h, size = rig.size / m.pet.k, twist = m.twist, own = Born.WORLD[m.spec.zone] or Born.WORLD[1], skull = m.skull,
		body = root:ToObjectSpace(body), chest = root:ToObjectSpace(chest), head = root:ToObjectSpace(head),
		mate = if mate then root:ToObjectSpace(mate.d.root.CFrame) else CFrame.new(0, 0.5, 3.2) * A(0, pi, 0),
	}
	local mid, turn = Born.pet(m.kind, scene)
	if m.shell and q < 0.5 then
		Shell.shine(m.shell, root * CFrame.new(Born.START)) -- свет изнутри падает на лицо и едет вместе с санями
	end
	local size = 0.55 + 0.45 * ease(q / 0.16)
	local s = q - Born.BYE
	if s > 0 then
		mid = lob(mid, mid + V3(1.3 * scene.s, 0.9, -0.9), s, 0.45)
		turn *= A(0, 4 * s * scene.s, 0)
		size = 1 - 0.85 * ease((s - 0.2) / 0.2)
		if once(m, "bye", s > 0.36) then
			Fx.burst(root * CFrame.new(mid), 22, { color = Color3.fromHex("FFE04A"), color2 = WHITE, size = 0.9, life = 0.6, speed = 18, glow = 0.7, tex = Art.star })
			Sound.play("near", 1.35, 0.8)
			rig:destroy()
			m.rig = nil
			return
		end
	end
	if abs(size - m.pet.k) > 0.03 or size == 1 and m.pet.k ~= 1 then
		rig:resize(size / m.pet.k)
		m.pet.k = size
	end
	m.petRel = CFrame.new(mid)
	local mood, speed = Born.mood(m.kind, q)
	local peek, lick = Born.peek(m.kind, q)
	rig.anim.extra = if peek > 0
		then { Neck = { -0.6 * peek + 0.3 * lick, 0, 0 }, Head = { -0.35 * peek + 0.4 * lick, 0, 0.22 * scene.s * peek }, Jaw = { -0.45 * lick, 0, 0 } }
		else nil
	Animator.step(rig, dt, root * (CFrame.new(mid) * turn * CFrame.new(0, -h * size / 2, 0)), mood :: any, speed)
	for i, limb in { "LH", "RH" } do
		local how, at, key = Born.hand(m.kind, scene, i * 2 - 3, mid, turn)
		if how == 2 then
			Kit.hold(m.c, limb, key, root * at, { soft = 0.07, free = true, pole = V3(0.35 * (i * 2 - 3), -1, 0.15) }) -- локти вниз: лицо открыто
		elseif how == 1 then
			local from = if i == 1 then l else r
			local way = root * at - from
			Kit.hold(m.c, limb, "toward", from + way.Unit * min(way.Magnitude, 1.95), { soft = 0.12, free = true })
		end
	end
	m.held = if m.kind == "slip" and q > Born.PASS - 0.3 and s < 0 then { mid = mid, wide = clamp(scene.size.X * 0.36, 0.3, 0.9), near = q > Born.PASS } else nil
end
-- Каюр принимает зверька в обе ладони.
local function receive(m: Me, dt: number)
	local mate, got = m.mate, m.held
	if not mate or not m.seat then
		return
	end
	local c = m.crew
	c.pal, c.dt = mate.d, dt
	c.t += dt
	if got then
		local at = mate.d.root.CFrame
		for i, limb in { "LH", "RH" } do
			Kit.hold(c, limb, if got.near then "pet" else "up", (m.seat :: CFrame) * got.mid + at.RightVector * (i * 2 - 3) * (got.wide + (if got.near then 0 else 0.3)), { soft = if got.near then 0.06 else 0.16, free = true })
		end
	end
	if got or c.mark.limbs then
		Kit.limbs(c, mate.d.root.CFrame)
	end
end

-- Ставит и друга, и яйцо. now: поза, в которой он сидел бы сам, root: его место. Ничего не вернул: ведёт обычный код.
function M.pal(d: any, dt: number, s: any, party: any, now: Film.Flat, root: CFrame): boolean
	local m = me
	local tow = m and m.tow
	root = nested(m, root)
	if not m or m.mode == "wait" or m.mode == "over" or m.mode == "fell" or m.mode == "roll" and m.t < 0.3 or tow and (d ~= tow.spot.d or not Tow.ready(m)) then
		return false
	end
	dt *= m.k
	local c = m.c
	c.pal, c.dt = d, dt
	c.t += dt
	if not c.mark.pose1 then
		local man, chest = d.model:FindFirstChildOfClass("Humanoid"), d.model:FindFirstChild("UpperTorso") :: BasePart?
		if d.knees and man and chest then
			local arm = 0
			for _, name in { "RightUpperArm", "RightLowerArm", "RightHand" } do
				arm += (d.model:FindFirstChild(name) :: BasePart).Size.Y
			end
			m.legs, m.tall = man.HipHeight + d.root.Size.Y / 2 - 0.24, 0.9 * (chest.Size.Y - 1.7 + arm - 2.68)
		elseif not d.knees and not tow then
			m.half += 0.35 -- R6 висит дальше от борта, и яйцо к нему падает дальше
		end
		m.skull = (d.model:FindFirstChild("Head") :: BasePart).Size / 2
		c.mark.pose1, c.mark.pose2 = table.clone(now), table.create(16, 0)
	end
	local egg = m.at
	local side = if tow then m.side else -m.side -- сторона яйца для друга. Третий сидит боком: с этой стороны от него камера
	-- Короткое предплечье на спинке ложится круче: кисть чуть выше, чтобы оно не вошло в доску.
	local fore = d.model:FindFirstChild("RightLowerArm") :: BasePart?
	local rise = V3(0, if fore then 0.11 + clamp((1.12 - fore.Size.Y) * 0.8, 0, 0.2) else 0, 0)
	local bar = rail(m)
	local goal: { number } = now
	local put = { 0, 0, 0, 0, 0 }
	local hands: ((CFrame, Vector3, Vector3) -> ())? = nil
	local chest = root
	-- Куда лицом ладонь, что держит снизу: at по сиденью, пока разгибается, по груди.
	local function lay(s: number, at: Vector3, t: number, keys: { Key }): Vector3
		return root:VectorToWorldSpace(over(s, at)):Lerp(chest:VectorToWorldSpace(over(s, track(keys, t))), held(t)).Unit
	end
	local look: Vector3?, eyes = egg, 1
	local waist: number? = nil -- поясом правит поза, голова смотрит через это плечо
	if tow and Tow.owns(m) then
		goal, hands, eyes = Tow.act(m, root)
		if m.mode == "lost" and m.t > 2.6 then
			m.mode = if m.shell then "tail" else "over"
		end
	elseif m.mode == "roll" then
		local r = Rules.ROLL - m.t
		local lead, rear = if side > 0 then "RH" else "LH", if side > 0 then "LH" else "RH" -- ведущая рука со стороны яйца
		local h = m.reach
		waist = -side
		eyes = ease((m.t - 0.15) / 0.5)
		local u = ease((m.t - 0.25) / 0.45)
		local a, b = mirror(side, STAND)
		local a2, b2 = mirror(side, HALF)
		local a3, b3 = mirror(side, HANG)
		local down, out = ease(h / 0.5), ease((h - 0.5) / 0.5)
		goal = mix(mix(mix(now, a :: any, u) :: any, a2 :: any, down) :: any, a3 :: any, out)
		for i = 1, 5 do
			-- Сперва перевешивается вбок, потом опускается: иначе спина шла бы сквозь спинку.
			local k = if i == 1 then ease(h / 0.3) elseif i == 2 then ease((h - 0.16) / 0.34) else down
			put[i] = ((b[i] * u) * (1 - k) + b2[i] * k) * (1 - out) + b3[i] * out
		end
		-- Показывает каюру: ткнул в яйцо, дважды загрёб рукой «туда правь», ткнул ещё раз. Таз начинает раньше руки на полтора кадра.
		local free_ = u * (1 - down)
		-- Каюр не там: друг зовёт снова и снова.
		local again = h < 0.07 and m.t > 1.9
		local beat_ = if again then 0.8 + (m.t - 1.9) % 0.96 else m.t
		local beat = track(SWAY, beat_ + 0.05) * free_
		put[1] -= side * beat.X
		put[2] += beat.Y
		put[3] -= 0.42 * gate(m.t, 0.1, 0.95, 0.12, 0.3) * (1 - down)
		put[5] += 0.22 * side * beat.X
		goal[11] += 0.25 * beat.Z
		goal[14] -= side * 0.3 * beat.Z
		-- Вторая рука уравновешивает взмах.
		local n = if side > 0 then 5 else 6
		goal[n] -= 0.5 * beat.Z
		goal[n + 2] += 0.6 * beat.Z
		goal[n + 4] += 0.4 * beat.X
		local back = gate(m.t, 0.8, 1.3, 0.16, 0.16) * free_
		if back > 0 then
			look = egg:Lerp(root * V3(0.4 * side, 1.4, 6), ease(back))
		end
		-- Перелезает по дуге: таз обходит край задка.
		local round_ = sin(pi * clamp(h / 0.46, 0, 1))
		put[1] += 0.6 * side * round_
		put[3] -= 0.8 * round_
		-- Повис: дышит, подтягивается на руке, примеряется к дороге.
		put[2] += 0.15 * sin(m.t * 5.2) * down * (1 - 0.6 * out)
		put[3] += (0.07 * sin(m.t * 5.2 + 1.2) - 0.42) * down * (1 - out)
		put[5] += 0.08 * sin(m.t * 3.7 + 1) * down
		goal[14] += 0.12 * sin(m.t * 5.2 + 0.7) * down * (1 - out)
		-- Быстрый взгляд на каюра: видишь его? И снова на яйцо.
		local ask = gate(r, 1.3, 1.85, 0.14, 0.14) * down
		if ask > 0 then
			look = egg:Lerp(root * V3(0.4 * side, 1.4, 6), ease(ask))
		end
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			local mine, other = if lead == "LH" then l else rh, if rear == "LH" then l else rh
			if h < 0.22 then
				if again and r < 1 then
					toward(m, lead, mine, body, egg, 2.1, 0) -- провожает его рукой
				else
					Kit.hold(c, lead, "toward", mine + root:VectorToWorldSpace(over(side, track(POINT, beat_))), { soft = 0.2, free = true })
				end
			elseif h > 0.34 and h <= 0.55 then
				-- Подгребает к себе: ну же, ближе. Кисть обходит круг, выпрямляясь к яйцу и сгибаясь у борта.
				local q = m.t * 10.5
				Kit.hold(c, lead, "toward", mine + root:VectorToWorldSpace(over(side, V3(-0.95 - 0.22 * sin(q), -0.7 + 0.5 * cos(q), 0.95 + 0.5 * sin(q)))), { soft = 0.2, free = true })
			elseif h > 0.55 then
				-- Ладонь у самого снега ждёт яйцо, раскрыта ему навстречу. Дальше оно само на неё накатится.
				local road = roadAt(s, party, m)
				local p = road:PointToObjectSpace(egg)
				local at = V3(side * (m.half + wider(m) + 0.8) - side * 0.12, R - m.rise - 0.17, min(-0.55 + 0.25 * gate(r, 0.16, 0.7, 0.2), p.Z - 0.78))
				Kit.hold(c, lead, "scoop", (road * at):Lerp(mine + body:VectorToWorldSpace(V3(-0.5 * -side, -0.7, -1.1)), 1 - ease((h - 0.6) / 0.35)), { soft = 0.25 })
			end
			if h > 0.04 and h < 0.4 then
				Kit.hold(c, rear, "cross", body * over(side, V3(0, 0.35, -1.8):Lerp(V3(-0.9, 1.25, -1.35), ease((h - 0.1) / 0.25))), { soft = 0.16, free = true }) -- к перилам ведёт руку перед грудью, а не сквозь неё
			elseif h > 0.16 and bar then
				Kit.hold(c, rear, "post", root * over(side, (bar :: Vector3) + rise), { soft = 0.24, lift = 0.5, free = h < 0.45 })
			end
		end
	elseif m.mode == "grab" then
		local t = m.t
		local lead = if side > 0 then "RH" else "LH"
		local keys: { any }, puts: { any } = {}, {}
		for _, k in onto({ { 0, HANG }, { 0.19, SWEPT }, { 0.38, SWING } }, HOIST, 0) do
			local pose, b = mirror(side, k[2] :: any)
			table.insert(keys, { k[1], pose })
			table.insert(puts, { k[1], b })
		end
		table.insert(keys, { 1.6, HUG })
		table.insert(keys, { 1.8, SIT })
		table.insert(puts, { 1.6, { 0, 0, 0, 0, 0 } })
		goal, put = steps(keys :: any, t) :: any, steps(puts :: any, t)
		waist = if t < 1.2 then -side else nil
		-- Ожёгся: ладони отдёрнулись, трясёт ими. Левая раньше, правая дольше.
		local burn = gate(t, 1.76, 2.2, 0.07, 0.16)
		goal = mix(goal, ELBOW, burn)
		goal[11] -= 0.15 * burn
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			for i, limb in { "LH", "RH" } do
				local shoulder = if i == 1 then l else rh
				if t < 1.76 + 0.05 * i then
					if limb == lead then
						-- Сперва снизу и сзади: яйцо упёрлось в ладонь и утягивает руку назад.
						local scoop = track(onto({ { 0, V3(0, 0.1, -1) }, { 0.26, V3(0, 0, -1) }, { 0.45, V3(0, -0.66, -0.75) } }, GRIP, 0), t)
						palm(m, limb, shoulder, body, egg, { soft = 0.05, free = held(t) > 0.3, to = lay(side, scoop, t, CLASP), bias = 1 - ease((t - 1.4) / 0.36) })
					elseif t < 0.27 and bar then
						Kit.hold(c, limb, "post", root * over(side, (bar :: Vector3) + rise), { soft = 0.1 })
					elseif t > 0.56 then
						palm(m, limb, shoulder, body, egg, { key = if t < 0.9 then "wait" else nil, gap = 0.6 * (1 - ease((t - 0.75) / 0.15)), soft = 0.16, free = held(t) > 0.3, to = lay(side, track(HELP, t), t, ASSIST), bias = 1 - ease((t - 1.4) / 0.36) })
					end
				else
					Kit.hold(c, limb, "burn", shoulder + body:VectorToWorldSpace(V3((i * 2 - 3) * (0.6 + 0.16 * sin(m.t * (43 + 4 * i) + i)), 0.2 + 0.25 * i + 0.12 * sin(m.t * (57 - 5 * i)), -1.3)), { soft = 0.06 + 0.03 * i })
				end
			end
		end
	elseif m.mode == "hold" then
		local h = carrying(m)
		local tight = m.tight
		goal = mix(h.pose :: any, HUG, tight)
		if s.duck > 0 or s.slow > 0.45 then
			goal[11] += 0.55
		end
		if m.shaken > 0.05 then
			goal[5] += 0.05 * sin(m.clock * 41) * m.shaken
		end
		eyes = 0.85
		-- Поймал и выдохнул: смахнул пот, глянул на каюра. И тут же снова обжёгся.
		local q = m.t
		local beat = m.relief and q < BEAT
		local wipe, hot = gate(q, 0.08, 0.46, 0.18, 0.14), gate(q, 0.66, 0.98, 0.07, 0.14)
		if beat then
			local back = gate(q, 0.26, 0.62, 0.36, 0.3)
			goal = mix(mix(goal, SIT, 0.5 * max(wipe, back)), ELBOW, hot)
			goal[11] += -0.22 * wipe - 0.25 * hot
			goal[15] += 0.06 * wipe
			eyes = 0.85 * (1 - max(wipe, back))
			goal[12] += 0.4 * wipe
			goal[13] += 1.3 * back
			goal[14] += 0.2 * back
		end
		if h.right == "shake" and tight < 0.45 then
			look = root * V3(1.1, 1.75, -1.3)
		end
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			for i, limb in { "LH", "RH" } do
				local kind = if tight > 0.45 then "side" elseif i == 1 then h.left else h.right
				local shoulder = if i == 1 then l else rh
				local sign = i * 2 - 3
				if beat and q > 0.64 + 0.04 * i and q < 0.96 + 0.05 * i then
					Kit.hold(c, limb, "burn", shoulder + body:VectorToWorldSpace(V3(sign * (0.6 + 0.16 * sin(q * (43 + 4 * i) + i)), 0.2 + 0.25 * i + 0.12 * sin(q * (57 - 5 * i)), -1.3)), { soft = 0.06 + 0.03 * i })
				elseif beat and i == 2 and q > 0.06 and q < 0.6 then
					Kit.hold(c, limb, "brow", shoulder + body:VectorToWorldSpace(V3(-0.55 - 0.45 * sin((q - 0.08) * 8.5), 0.95 + 0.08 * sin(q * 15), -0.95)), { soft = 0.16 })
				elseif kind == "side" then
					palm(m, limb, shoulder, body, egg, { soft = 0.3 })
				elseif kind == "toss" and m.ct % LOOP < 0.08 + 0.03 * i then
					palm(m, limb, shoulder, body, egg, { soft = 0.3 }) -- подкидывает обеими ладонями
				elseif kind == "toss" then
					-- Ладонь под яйцом, пока оно в ней, и раньше яйца там, куда оно упадёт. Пустая дрожит: горячо.
					local rel = root:PointToObjectSpace(egg) - cup(sign)
					local own = clamp(1 - abs(rel.X) / 0.4, 0, 1)
					local rest = V3(0.1 * sign, -0.2 + 0.09 * sin(m.clock * 44 + i), 0.05)
					local at = cup(sign, -under(m)) + V3(0, clamp(rel.Y, -0.25, 0.1), 0) * own + rest * (1 - own)
					Kit.hold(c, limb, "toss", root * at, { soft = 0.14 })
				elseif kind == "shake" then
					-- Пальцы у самого рта: трясёт ими и дует.
					local q = m.ct % LOOP - TOSS - 1.58
					Kit.hold(c, limb, "shake", shoulder + body:VectorToWorldSpace(V3(-0.1 + 0.16 * sin(q * 44), 0.75 + 0.1 * sin(q * 37), -1.15)), { soft = 0.16 })
				end
			end
		end
	elseif m.mode == "air" then
		local u = m.arc
		local way = WAYS[m.how]
		local w = -m.way
		if u <= 0 then
			goal = mix(SIT, GAPE, 0.55)
			goal[11] -= 0.3 * gate(m.t, 0, 0.2, 0.04, 0.15) -- яйцо выбило у самого лица: отшатнулся
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				if m.t < 0.13 then -- руки раскидало
					for i, limb in { "LH", "RH" } do
						local sign = i * 2 - 3
						Kit.hold(c, limb, "open", (if i == 1 then l else rh) + body:VectorToWorldSpace(if i == 1 then V3(-1.62, 0.18, -0.62) else V3(0.1, 0.45, -1.2)), { soft = 0.05 })
					end
					return
				end
				-- Подбивает снизу то одной, то другой.
				local low = egg - V3(0, under(m), 0)
				local which = if root:PointToObjectSpace(egg).X > 0 then 2 else 1
				for i, limb in { "LH", "RH" } do
					local at = if i == which then low else root * cup(i * 2 - 3, -H - ARM - 0.15)
					Kit.hold(c, limb, "bat" .. (if i == which then 1 else 0), at, { soft = 0.12 })
				end
			end
		else
			local ready = ease((u - 0.48) / 0.4)
			-- Сперва присел под него, потом вытянулся навстречу.
			local wind = gate(u, 0.12, 0.5, 0.2, 0.2)
			goal = mix(mix(GAPE, way.pose(w) :: any, ready) :: any, CROUCH, 0.85 * wind)
			local to = way.body(w, (stood(m)))
			for i = 1, 5 do
				put[i] = to[i] * ready
			end
			put[1] -= 0.18 * w * wind
			put[2] -= 0.06 * wind
			put[3] -= 0.12 * wind
			if m.how == 1 then
				-- Прыжок на задок: таз взлетает раньше ног, сел на корточки на уступе и только потом выпрямился.
				local up = to[2]
				put = steps({ { 0, { 0, 0, 0, 0, 0 } }, { 0.3, { -0.18 * w, -0.1, -0.1, 0.1 * w, 0.04 * w } }, { 0.4, { -0.16 * w, -0.12, -0.16, 0.1 * w, 0.05 * w } }, { 0.56, { 0.05 * w, up - 0.5, -0.3, -0.05 * w, -0.04 * w } }, { 0.67, { 0.32 * w, up - 0.3, -0.3, 0.05 * w, 0.07 * w } }, { 0.78, { 0.12 * w, up - 0.24, -0.28, -0.03 * w, -0.05 * w } }, { 0.87, { 0, up - 0.62, -0.28, 0, 0 } }, { 0.98, to } }, u) -- переступил под яйцо, присел и вытянулся навстречу
			end
			if m.how == 4 then
				put = steps({ { 0, { 0, 0, 0, 0, 0 } }, { 0.28, { -0.3 * w, 0.02, -0.15, -0.1 * w, -0.1 * w } }, { 0.42, { 0.45 * w, 0.75, -0.6, -0.3 * w, -0.2 * w } }, { 0.56, { 1.35 * w, 0.45, -0.95, -0.5 * w, -0.35 * w } }, { 0.7, { to[1] + 0.12 * w, to[2] + 0.5, to[3] - 0.3, to[4] * 0.7, to[5] * 0.7 } }, { 0.87, to } }, u) -- таз обходит стопу снаружи и только потом опускается
			elseif m.how > 1 then
				put = steps({ { 0, { 0, 0, 0, 0, 0 } }, { 0.3, { -0.16 * w, -0.1, -0.12, 0.08 * w, 0.04 * w } }, { 0.56, { 0.04 * w, 0.5, -0.32, 0, -0.03 * w } }, { 0.67, { 0.3 * w, 0.62, -0.32, 0.05 * w, 0.07 * w } }, { 0.78, { 0.1 * w, 0.66, -0.3, -0.03 * w, -0.05 * w } }, { 0.87, { 0.02 * w, 0.34, -0.3, 0, 0 } }, { 0.98, to } }, u)
			end
			local spot = root * spotOf(m, w)
			local near = ease((u - 0.72) / 0.28)
			local open = if m.pressed then 0.12 else 0.45
			if m.how == 4 or m.how == 2 then
				eyes = 0.9
			end
			waist = if m.how == 4 and u > 0.5 then w else nil
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				if m.how == 4 then
					local lead, rear = if w > 0 then "RH" else "LH", if w > 0 then "LH" else "RH"
					local mine = if w > 0 then rh else l
					if u > 0.42 and bar then
						Kit.hold(c, rear, "post", root * over(w, (bar :: Vector3) + rise + V3(-0.1, 0.68, 0) * (1 - ease((u - 0.82) / 0.12))), { soft = 0.3, lift = 1.45, free = u < 0.9 }) -- через верх спинки и ложится на неё сверху
					elseif u > 0.42 then
						Kit.hold(c, rear, "sway", (if w > 0 then l else rh) + root:VectorToWorldSpace(over(w, FLING + V3(0.2 * sin(u * 9), 0.15 * cos(u * 11), 0))), { soft = 0.16, free = true })
					end
					if near > 0.3 then
						Kit.hold(c, lead, "loft", spot + root:VectorToWorldSpace(over(w, V3(0.12, ARM - under(m) - 0.04 - 0.5 * open * (1 - near) - 1.4 * max(0, m.nest[1] - 0.4), 0))), { soft = 0.2 }) -- на высоком задке яйцо приходит ниже этого места
					else
						toward(m, lead, mine, body, egg:Lerp(spot, ready), 1.7, 0, 0.2)
					end
					return
				end
				if m.how == 2 and ready > 0.4 or m.how == 3 and near > 0.5 then
					if m.pressed or m.how == 2 then
						palm(m, "LH", l, body, spot, { key = "wait", gap = 0.35 + open, soft = 0.2 })
						palm(m, "RH", rh, body, spot, { key = "wait", gap = 0.35 + open, soft = 0.2 })
					end
					return
				end
				local aim = egg:Lerp(spot, ready)
				local low = 0.9 * gate(u, 0.2, 0.74, 0.14, 0.18)
				local beat = 0.24 * sin(m.t * 9.5)
				toward(m, "LH", l, body, aim, 1.5 + 0.65 * near, 0.3 + open * near, 0.22, V3(0.12, -0.1 + beat, -1.3), low)
				toward(m, "RH", rh, body, aim, 1.5 + 0.65 * near, 0.3 + open * near, 0.22, V3(0.12, -0.1 - beat, -1.3), low)
			end
		end
	elseif m.mode == "catch" then
		local t, way, w = m.t, WAYS[m.how], -m.way
		local back = if m.how == 2 then ease((t - 0.5) / 0.42) else ease((t - way.long + 0.62) / 0.4)
		goal = mix(way.pose(w) :: any, HUG, back)
		local to = way.body(w, (stood(m)))
		local hit, lag = shock(t), shock(t - 0.05)
		for i = 1, 5 do
			put[i] = to[i] * (1 - back)
		end
		if m.how == 1 then
			-- Принимает вес: сперва подаются руки, за ними локти, колени и таз. Потом его ведёт вбок, переступает, выравнивается и садится.
			local up = to[2]
			put = steps({ { 0, to }, { 0.07, { 0.02 * w, up - 0.12, -0.27, 0.02 * w, 0.02 * w } }, { 0.24, { 0.08 * w, up - 0.78, -0.4, 0.04 * w, 0.06 * w } }, { 0.36, { 0.14 * w, up - 0.86, -0.42, 0.08 * w, 0.12 * w } }, { 0.52, { -0.24 * w, up - 0.5, -0.38, -0.08 * w, -0.14 * w } }, { 0.66, { -0.2 * w, up - 0.66, -0.34, -0.04 * w, -0.06 * w } }, { 0.94, { 0, 0.02, 0, 0, 0 } } }, t)
			goal[11] += 0.3 * gate(t, 0.06, 0.5, 0.14, 0.2) -- сложился под ним
			goal[12] -= 0.25 * gate(t, 0.12, 0.45, 0.1, 0.2)
			goal[5] += 0.12 * sin(t * 13)
			goal[6] -= 0.1 * sin(t * 11)
		end
		if m.how == 2 then
			-- Рухнуло на лопатки: колени сложились, повело, переступил, поддал спиной.
			put = steps({ { 0, to }, { 0.07, { 0.02 * w, 0.62, -0.3, 0, 0.02 * w } }, { 0.24, { 0.12 * w, 0.28, -0.3, 0.04 * w, 0.12 * w } }, { 0.36, { 0.14 * w, 0.26, -0.3, 0.05 * w, 0.14 * w } }, { 0.52, { -0.12 * w, 0.4, -0.34, -0.04 * w, -0.1 * w } }, { 0.66, { -0.04 * w, 0.85, -0.36, 0, 0 } }, { 0.8, { 0, 0.75, -0.5, 0, 0 } }, { 0.95, { 0, 0.62, -0.85, 0, 0 } }, { 1.12, { 0, 0, 0, 0, 0 } } }, t)
			goal[11] += 0.18 * gate(t, 0.05, 0.4, 0.12, 0.2) - 0.55 * gate(t, 0.58, 0.8, 0.08, 0.16)
		elseif m.how == 3 then
			-- Поддал коленом, поймал у груди, осел на одной ноге, поставил вторую.
			put = steps({ { 0, to }, { 0.09, { -0.06 * w, 0.58, -0.12, 0, -0.06 * w } }, { 0.24, { -0.1 * w, 0.88, -0.2, 0, -0.1 * w } }, { 0.42, { -0.04 * w, 0.72, -0.24, 0, -0.04 * w } }, { 0.58, { 0.14 * w, 0.24, -0.3, 0.05 * w, 0.13 * w } }, { 0.7, { 0.02 * w, 0.72, -0.32, 0, -0.03 * w } }, { 0.83, { -0.1 * w, 0.22, -0.3, -0.04 * w, -0.1 * w } }, { 1.08, { 0, 0, 0, 0, 0 } } }, t) -- вес подбросил его, и он сел во второй раз, уже на другую ногу
			goal[11] += 0.42 * (gate(t, 0.46, 0.6, 0.1, 0.12) + gate(t, 0.72, 0.86, 0.1, 0.2))
			goal[if w < 0 then 1 else 2] += 0.45 * gate(t, 0.12, 0.26, 0.08, 0.14)
		elseif m.how == 4 then
			local keys: { any }, puts: { any } = {}, {}
			for _, k in onto({ { 0, REACH }, { 0.16, SAG }, { 0.32, REACH }, { 0.48, SAG }, { 0.62, DRAG } }, SCOOPED, AFTER) do
				local pose, b = mirror(w, k[2] :: any)
				table.insert(keys, { k[1], pose })
				table.insert(puts, { k[1], b })
			end
			table.insert(keys, { 1.82, HUG })
			table.insert(puts, { 1.82, { 0, 0, 0, 0, 0 } })
			goal, put = steps(keys :: any, t) :: any, steps(puts :: any, t)
			waist = if t < 1.42 then w else nil
			hit, lag = 0, 0
		end
		goal[1] += 0.3 * hit
		goal[2] += 0.2 * lag
		goal[3] += 0.45 * hit
		goal[4] += 0.3 * lag
		goal[11] += 0.16 * lag
		goal[12] -= 0.12 * shock(t - 0.09)
		local got = if m.how == 3 then 0.36 else 0
		hands = function(body: CFrame, l: Vector3, rh: Vector3)
			if m.how == 4 then
				local lead = if w > 0 then "RH" else "LH"
				for i, limb in { "LH", "RH" } do
					local shoulder = if i == 1 then l else rh
					if limb ~= lead then
						if t < 0.6 and bar then
							Kit.hold(c, limb, "post", root * over(w, (bar :: Vector3) + rise), { soft = 0.1 })
						elseif t < 0.6 then
							Kit.hold(c, limb, "sway", shoulder + root:VectorToWorldSpace(over(w, FLING + V3(0.25 * sin(t * 13), 0.3 * hit, 0))), { soft = 0.14, free = true })
						elseif t > 0.8 then
							palm(m, limb, shoulder, body, egg, { key = if t < 1.13 then "wait" else nil, gap = 0.6 * (1 - ease((t - 0.98) / 0.15)), soft = 0.16, free = held(t - AFTER) > 0.3, to = lay(w, track(HELP, t - AFTER), t - AFTER, ASSIST), bias = 1 - ease((t - 1.62) / 0.36) })
						end
					elseif t > 0.22 and t < 0.44 then
						-- Соскользнуло с пальцев, подпрыгнуло: рука ждёт под ним.
						Kit.hold(c, limb, "loft", root * (way.spot(w, m.half, 0, 0) + berth(m, w) + over(w, V3(0.12, ARM - under(m) - (if m.berth then 1.2 else 1.02), -0.1))), { soft = 0.05 })
					else
						local from = track(onto({ { 0, V3(0, -1, 0) }, { 0.6, V3(0, -1, 0) } }, GRIP, AFTER), t)
						palm(m, limb, shoulder, body, egg, { soft = 0.05, free = t > 0.6, to = lay(w, from, t - AFTER, CLASP4), bias = 1 - ease((t - 1.62) / 0.36) })
					end
				end
			elseif m.how == 2 and t > 0.56 and t < 0.92 then
				toward(m, "LH", l, body, egg, 1.9, 0.5, 0.16)
				toward(m, "RH", rh, body, egg, 1.9, 0.5, 0.16)
			elseif t >= got then
				-- Горячо: после подскока отрывает ладони по одной.
				local off = if m.how == 3 and t > 0.66 and t < 0.78 then "LH" elseif m.how == 3 and t > 0.84 and t < 0.96 then "RH" else ""
				for i, limb in { "LH", "RH" } do
					palm(m, limb, if i == 1 then l else rh, body, egg, if limb == off then { key = "wait", gap = 0.45, soft = 0.07 } else { soft = 0.07 })
				end
			else
				palm(m, "LH", l, body, egg, { key = "wait", gap = 0.5, soft = 0.15 })
				palm(m, "RH", rh, body, egg, { key = "wait", gap = 0.5, soft = 0.15 })
			end
		end
	elseif m.mode == "lost" then
		-- Проводил взглядом, схватился за голову, сник.
		local t = m.t
		local by = if m.arc <= 0 then 0.12 + 0.5 * m.reach else 0 -- проехали мимо: сперва слезает
		goal = steps({ { 0, m.pose or SIT }, { 0.25 + by, GAPE }, { 0.6 + by, OOPS }, { 1.35, OOPS }, { 1.75, SAD }, { 2.3, SAD }, { 2.7, now } }, t) :: any
		put = steps({ { 0, m.put or put }, { 0.45 + by, { 0, 0.05, 0, 0, 0 } }, { 1.35, { 0, 0, 0, 0, 0 } } }, t)
		eyes = 1 - ease((t - 1.35) / 0.4)
		if t > 0.62 and t < 1.35 then
			goal[13] += 0.22 * sin((t - 0.62) * 15) -- не верит
		end
		if t < 0.3 then
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				toward(m, "LH", l, body, egg, 2.1, 0.2, 0.12)
				toward(m, "RH", rh, body, egg, 2.1, 0.2, 0.12)
			end
		elseif t > 2.9 then
			m.mode = if m.shell then "tail" else "over"
		end
	elseif m.mode == "tail" then
		if not m.shell then
			m.mode = "over"
		end
		return false
	elseif m.mode == "hatch" then
		local s_ = side -- камера с этой стороны
		if not m.pop then
			-- Последние метры: яйцо пинается, он перехватывает, прислушивается, обжигается.
			local first = c.mark.first
			if not first then
				first = m.pose or HUG
				c.mark.first = first
			end
			local off: number?, gone: number? = nil, nil
			goal, put, off, gone = Born.wait(m.t, s_, first)
			eyes = Born.stare(m.t)
			hands = function(body: CFrame, l: Vector3, rh: Vector3)
				for i, limb in { "LH", "RH" } do
					local side_ = i * 2 - 3
					local free: number = if side_ == off then gone or 0 else 0
					-- Держит с двух сторон, как мяч: ладони друг против друга, чуть снизу. Перебрасывает: в кого летит, та подставляется снизу, другая ждёт раскрытой.
					local toss = Born.toss(m.t, s_) * side_
					local sides = ease((m.t - 0.95) / 0.12)
					local way = { dir = V3(1 - 0.35 * max(0, toss), -0.12 - 0.75 * max(0, toss), 0.12), bias = 0.92 * sides, soft = 0.06 } :: any
					free = max(free, 0.8 * max(0, -toss))
					if free > 0.05 then
						way.key, way.gap, way.soft = "wait", 0.1 + 0.75 * free, 0.07
					end
					palm(m, limb, if i == 1 then l else rh, body, egg, way)
				end
			end
		else
			local q = m.t - m.pop
			goal, put = Born.man(m.kind, q, s_, m.twist)
			look = root * m.petRel.Position + V3(0, 0.6, 0)
			eyes = Born.eyes(m.kind, q)
		end
	end
	local calm = if tow then table.clone(put) else put -- поправки ниже про сани, на ватрушке они ни к чему
	if tow and not Tow.owns(m) then
		goal = Tow.legs(goal, m.clock)
	end
	if not d.knees and (m.mode == "roll" or m.mode == "grab" and m.t < 0.6) and not tow then
		local k = ease(m.reach / 0.4) * (if m.mode == "grab" then 1 - ease((m.t - 0.3) / 0.3) else 1)
		put[1] += 0.35 * side * ease(m.reach / 0.4) -- тело R6 не гнётся в поясе: висит дальше от борта
		-- Корпус нырнул к дороге и качается, свободная нога машет противовесом чуть позже него.
		put[5] += side * (0.26 + 0.13 * sin(m.t * 5.2)) * k
		put[4] += side * 0.12 * sin(m.t * 5.2 - 0.5) * k
		local free_ = if side < 0 then 2 else 1
		goal[free_] += (0.1 + 0.5 * sin(m.t * 5.2 - 1)) * k
	elseif not d.knees and m.how == 4 and (m.mode == "air" or m.mode == "catch") then
		put[1] -= 0.4 * m.way * (if m.mode == "air" then ease((m.arc - 0.45) / 0.2) else 1 - ease((m.t - 0.7) / 0.4))
	elseif not d.knees and (m.mode == "air" or m.mode == "catch") then
		put[3] -= 0.3 * (if m.mode == "air" then ease((m.arc - 0.2) / 0.2) else 1 - ease((m.t - 0.8) / 0.4))
		if m.how == 1 then
			-- Ноги R6 не гнутся: на корточки он не сядет, иначе ноги уйдут в задок. Взлетает сразу стоя.
			local up = stood(m)
			put[2] = max(put[2], if m.mode == "air" then (up - 0.1) * ease((m.arc - 0.3) / 0.22) else (up - 0.25) * (1 - ease((m.t - 0.6) / 0.3)))
		end
	end
	if not d.knees and (m.how == 2 or m.how == 3) and (m.mode == "air" or m.mode == "catch") then
		put[2] *= 0.25 -- ловит сидя: прямые ноги под согнутым телом некуда деть
	end
	if d.knees then
		-- Чуть дальше от борта, когда висит, и чуть выше скамьи, когда сидит с яйцом.
		if m.how == 4 and (m.mode == "air" or m.mode == "catch") then
			put[1] -= 0.07 * m.way * (if m.mode == "air" then ease((m.arc - 0.45) / 0.2) else 1 - ease((m.t - 0.7) / 0.4))
		end
		put[2] += 0.05 * (if m.mode == "hold" then ease(m.t / 0.3) elseif m.mode == "air" then 1 - ease(m.arc / 0.1) elseif m.mode == "catch" then ease((m.t - WAYS[m.how].long + 0.5) / 0.3) else 0)
	end
	put[2] += upright(m)
	if d.knees and m.how < 4 and m.mode == "air" then
		-- Встаёт на задок: колени проходят над краем, у длинноногого выше и дальше от спинки.
		local over_ = gate(m.arc, 0.08, 0.66, 0.17, 0.12) * (0.14 + 0.6 * clamp(m.legs - 2.95, 0, 0.6))
		put[2] += over_
		put[3] -= 0.7 * over_
	end
	if not d.knees and m.mode ~= "roll" and not tow then
		-- Прямые ноги R6 сидя лежат на задке. Встаёт рывком: пятки скользят по краю, корпус наклонён вперёд, от спинки.
		local on = 1 - clamp(abs(put[1]) / 0.8, 0, 1)
		local rise_ = clamp((put[2] - 0.2) / max(0.5, stood(m) - 0.2), 0, 1)
		for i = 1, 2 do
			goal[i] += max(0, math.acos(rise_) - goal[i]) * on
		end
		local half_ = sin(pi * rise_) * on
		goal[11] += 0.3 * half_
		put[3] -= 0.35 * half_
	end
	put[3] -= (if d.knees then 1 else 1.7) * max(0, -goal[11]) -- за спиной спинка саней: откидывается, подав таз от неё. R6 целиком, от самых бёдер
	if m.berth then
		-- Сани шире или выше стартовых: обходит их дальше от борта. Своё место тело занимает на пружинах, как и всё остальное.
		local reach_ = m.how == 4 and (m.mode == "air" or m.mode == "catch")
		m.off = if m.mode == "roll" or m.mode == "grab" or reach_ then berth(m, if reach_ then -m.way else side) else m.off * exp(-6 * dt)
		put[1] += m.off.X
		put[2] += m.off.Y
		put[3] += m.off.Z
	end
	if tow then
		put = calm
	else
		-- Поправки этих саней: колено над краем, рука мимо спинки.
		local near = if m.how == 4 and (m.mode == "air" or m.mode == "catch") then -m.way else side
		local alone = if m.mode == "grab" then nil else m.mode .. (if m.how == 4 then "4" else "3") -- только ловля за бортом или только три остальные
		goal = table.clone(goal) -- поза бывает общей таблицей: прибавка копилась бы в ней
		for _, b in (if m.berth then m.berth.bend or {} else PLAIN) :: { Swerve.Bend } do
			if (b[1] == m.mode or b[1] == alone) and d.knees then
				local k = gate(m.t, b[2], b[3], 0.12, 0.12)
				if b[4] == "body" then
					put[1] += near * b[6] * k
					put[2] += b[7] * k
					put[3] += b[8] * k
				elseif k > 0 then
					local left = (near < 0) == (b[4] == "near")
					local i = if left then 1 else 2
					local arm = if b[5] == "arm" then 4 else 0
					goal[i + arm] += b[6] * k
					goal[i + arm + 2] += b[7] * k
					if arm > 0 then
						goal[i + 8] += b[8] * k -- у бедра поворота наружу нет
					end
				end
			end
		end
	end
	m.c.mark.fast, m.c.mark.turns, m.c.mark.glide = 10.3, 10, 16
	local shell = if m.mode == "roll" or m.mode == "lost" or m.pop then nil else m.shell
	-- Локтям мешают скорлупа и, пока он висит за бортом, сами сани. outer: с какой стороны висит.
	local outer = if tow then 0 elseif m.mode == "roll" or m.mode == "grab" and m.t < 0.35 then side elseif m.how == 4 and (m.mode == "air" and m.arc > 0.5 or m.mode == "catch" and m.t < 0.65) then -m.way else 0
	c.mark.clear = if shell or outer ~= 0
		then function(p: Vector3): number
			local free = 9
			if shell then
				local far = p - egg
				free = far.Magnitude - Shell.reach(shell, m.turn:VectorToObjectSpace(far.Unit)) - 0.62
			end
			local lump = m.berth and m.berth.lump
			if lump then
				local q = root:PointToObjectSpace(p)
				free = min(free, (V3(abs(q.X), q.Y, q.Z) - lump).Magnitude - 1.05)
			end
			if outer ~= 0 then
				local q = root:PointToObjectSpace(p)
				free = min(free, max(q.X * outer - 2, q.Y + 0.4) - 0.2)
			end
			return free
		end
		else nil
	local body = root * CFrame.new(m.drawn) * (if tow then tow.rel else CFrame.identity) * shift(m, dt, put)
	local pose = chain(m, goal)
	-- Поднимает: голову ведёт поза, взгляд на яйцо воткнул бы в него лицо.
	local up = if tow then 0 elseif m.mode == "grab" then m.t elseif m.mode == "catch" and m.how == 4 then m.t - AFTER else 0
	eyes *= 1 - ease((up - 0.4) / 0.26) * (1 - ease((up - 1.28) / 0.26))
	if look and eyes > 0 then
		gaze(pose, body, look, eyes, waist)
	end
	if tow then
		-- голову ведёт взгляд
	elseif m.mode == "catch" and m.how == 2 or m.mode == "air" and m.how == 2 and m.arc > 0.55 then
		pose[13], pose[14] = 1.05 * m.way, 0.25 * m.way -- смотрит через плечо
	end
	-- Голова не мечется, когда меняется, за чем она следит.
	for i, was in m.face or {} do
		pose[i] = was + clamp(pose[i] - was, -6 * dt, 6 * dt)
	end
	m.face = { [12] = pose[12], [13] = pose[13], [14] = pose[14] }
	m.pose, m.put = goal, put
	pose = Kit.live(c, pose :: any) :: any
	if tow and not d.knees and not (tow.how == 4 and (m.mode == "air" or m.mode == "catch")) then
		pose[1], pose[2] = min(pose[1], 1.62), min(pose[2], 1.58) -- прямые ноги лежат на бортике, а не упираются в яйцо
	end
	Film.put(d, pose :: any, nil, body)
	if m.mode == "lost" and m.t < 0.5 and m.free and m.shell and not Fate.busy() then
		-- Упущенное яйцо отскакивает от тела, а не проходит сквозь него.
		local _, _, head, high = Kit.joints(d, body)
		local off = aside(m, d, high, head) - m.at
		if off.Magnitude > 1e-3 then
			m.free.p += off
			m.free.v += off.Unit * max(0, 5 - m.free.v:Dot(off.Unit)) * 0.5
			m.at += off
			egg = m.at
			Shell.put(m.shell :: Shell.Shell, CFrame.new(egg) * m.turn, 0)
		end
	end
	if m.mode == "hatch" and m.pop then
		local l, r, head, high = Kit.joints(d, body)
		born(m, root, body, high, head, l, r, dt)
	end
	if hands then
		local l, r, head, high = Kit.joints(d, body)
		chest = high
		local k = held(up)
		if k > 0 then
			egg = egg:Lerp(chest * over(if m.mode == "grab" then side else -m.way, track(if m.mode == "grab" then CHEST else CHEST4, up)), k)
			m.at = egg
			m.press = 0
		end
		if shell then
			egg = aside(m, d, chest, head)
			m.at = egg
		end
		local act: any = hands
		act(body, l, r)
		m.mouth = head * CFrame.new(0, -0.25, -0.62)
	end
	if tow then
		Tow.stand(m, root)
	else
		stand(m, root)
	end
	if tow and (m.mode == "air" and m.arc <= 0 or m.mode == "lost") then
		for _, x in c.mark.holds do
			x.o.free = true -- за улетающим яйцом тянутся руки, а не он весь
		end
	end
	if not d.knees and abs(put[1]) < 0.8 then
		-- Рука R6 не гнётся: иначе каждая точка ближе её длины отжимала бы тело в спинку саней.
		for limb, x in c.mark.holds do
			x.o.free = x.o.free or (limb == "LH" or limb == "RH") and x.key ~= "post"
		end
	end
	local was = body.Position
	body = Kit.limbs(c, body)
	-- Короткой руке не хватило, и она сдвинула тело: таз запоминает это и дальше тянется туда сам. Иначе, сменив хват, тело прыгнуло бы обратно.
	m.drawn = (m.drawn + root:VectorToObjectSpace(body.Position - was) * (1 - math.exp(-12 * dt))) * math.exp(-3 * dt)
	if m.mode == "hold" and m.drawn.Y > 0 then
		m.drawn *= V3(1, exp(-dt * 8 * ease(m.t / 0.1)), 1) -- поймал, под ним сиденье: оседает на него сразу, а не парит
	end
	if shell then
		cling(m, d, body)
	end
	receive(m, dt)
	return true
end
-- Поза, на которой отпустил друга: обычный код продолжает с неё.
function M.last(): { number }?
	local m = me
	return if m and m.c.mark.pose1 then table.clone(m.c.mark.pose1) else nil
end

---------------------------------------------------------------------------
-- Яйцо в руках, в полёте и на коленях
---------------------------------------------------------------------------
local function carry(m: Me, dt: number, s: any, party: any, root: CFrame)
	local sh = m.shell
	if not sh then
		return
	end
	if once(m, "start", true) then
		local was = m.was or root -- яйцо стоит там, где его оставил прошлый кадр, и сиденье берётся оттуда же
		m.from, m.spun = was:PointToObjectSpace(m.at), was.Rotation:Inverse() * m.turn
	end
	local tow = m.tow
	local t, side = m.t, if tow then m.side else -m.side
	local p, rot, press = LAP, CFrame.identity, 0
	local soft = 0.22 -- за сколько догоняет новый путь
	if m.mode == "grab" then
		local a = m.from
		p = if tow then Tow.path(m) else track(onto({ { 0, a }, { 0.26, over(side, V3(-3.25, -5.05, -0.4)) }, { 0.45, over(side, V3(-3.3, -4.6, -1)) } }, RISING, 0, side), t) + berth(m, side) * ease(t / 0.26)
		-- Пока ладонь только упёрлась, оно ещё катится по дороге и отстаёт от саней.
		if t < 0.26 and not tow then
			local road = roadAt(s, party, m)
			local f = m.floor
			p = root:PointToObjectSpace(road * V3(f.X, R - m.rise, f.Z - 6.8 * t * (1 - 2.6 * t))):Lerp(p, ease((t - 0.08) / 0.18))
		end
		rot = m.spun:Lerp(CFrame.identity, ease(t / 0.6)) * A(0.35 * gate(t, 0.02, 0.3, 0.12), 0, 0)
		local down = if tow then 0.7 else 1.67 -- упал с ним на место
		press = 0.2 * kick(t, 0, 12) + 0.25 * kick(t, down, 11)
		if tow and once(m, "flop", t > 0.72) then
			thud(m, party, 5)
			jolt(m, 0.7)
		end
		if once(m, "sit", t > down) then
			Sound.play("land", 1.2, 0.6)
			smoke(m.at, 6, 0.9)
		end
		if once(m, "hot", t > down + 0.08) then
			Sound.play("steam", 1.5, 0.5)
		end
	elseif m.mode == "hold" then
		local h = carrying(m)
		p = h.at:Lerp(LAP + V3(0, 0.02, 0.06), m.tight)
		local slip = m.shaken * -m.slid -- съезжает туда, куда его бросило
		p += V3(0.55 * slip, 0.12 * m.shaken * abs(sin(m.clock * 13)), 0)
		rot = A(0.03 * sin(m.clock * 31), 0.05 * sin(m.clock * 3), h.tilt * (1 - m.tight) - 0.5 * slip + 0.035 * sin(m.clock * 37))
		local q = m.ct % LOOP
		if m.tight < 0.4 then
			local n = math.floor((q - UP) / (HOP + DWELL)) -- и -1, и 4: подброс с колен и обратно
			if q < TOSS and m.hop ~= n + 2 then
				m.hop = n + 2
				Sound.play("lane", 1.5 + 0.1 * (n % 2), 0.5)
			elseif q >= TOSS then
				m.hop = -1
			end
			if m.mouth then
				for i, at in { TOSS + 0.36, TOSS + 0.99, TOSS + 2.1, TOSS + 2.4 } do
					local key = "puff" .. i
					if q > at and q < at + 0.2 and not m.did[key] then
						m.did[key] = true
						local mouth: CFrame = m.mouth
						if i < 3 then
							smoke(mouth.Position, 7, 0.55, m.at - mouth.Position)
							Sound.play("snow_throw", 1.5, 0.35)
						else
							smoke(mouth.Position, 4, 0.35, mouth.LookVector)
						end
					elseif q < 1 then
						m.did[key] = nil
					end
				end
			end
		end
	elseif m.mode == "air" then
		local road = roadAt(s, party, m)
		local q, r, w, u = flying(m, t, road, root)
		m.arc = u
		if u >= 1 then
			q += V3(0, 0.4 * abs(sin((t - flight(m)) * 8.5)), 0) -- у каюра ответ друга ещё в пути: яйцо пляшет на пальцах
		end
		-- Сани уходят из-под него вбок и вперёд, к концу дуги оно их догоняет.
		if tow then
			local off = V3(clamp(m.x0 - tow.spot.x, -6, 6) * (if u > 0 then 1 - ease(u) else 0), 0, 4.4 * u * (1 - u))
			m.at = (road * q + Path.frame(tow.spot.at, 0):VectorToWorldSpace(off)):Lerp(root * q, ease((u - 0.65) / 0.35))
		else
			m.at = road * (q + V3(-clamp(m.x0 - s.x, -6, 6) * (if u > 0 then 1 - ease(u) else 0), 0, -4.4 * u * (1 - u)))
		end
		m.turn = road.Rotation:Lerp(root.Rotation, w) * r
		press = -0.12 * (1 - w)
		Shell.put(sh, CFrame.new(m.at) * m.turn, press)
		return
	elseif m.mode == "catch" then
		local w = -m.way
		local way = WAYS[m.how]
		local out = if m.how == 4 and m.berth then berth(m, w) else Vector3.zero
		p = if tow then Tow.path(m) else track(way.path(w, spotOf(m, w) - (if m.how == 4 and m.berth then over(w, m.berth.reach[3]) else Vector3.zero)), t) + out
		local wob = exp(-t * 3) * sin(t * 24)
		rot = A(0.16 * wob, 0, 0.2 * wob * w)
		press = 0.3 * kick(t, 0, 13) + (if m.how == 3 then 0.25 * kick(t, 0.43, 13) elseif m.how == 4 then 0.14 * kick(t, 0.36, 13) else 0)
		if tow and once(m, "flop", t > (if tow.how == 1 then 0.72 elseif tow.how == 2 then 0.7 else 0.3)) then
			thud(m, party, Tow.way(tow).dip * 0.8) -- свалился обратно на место
		end
		soft = 0.08
	elseif m.mode == "hatch" then
		local pop = m.pop
		if not pop then
			p, rot, press = Born.egg(t, side, LAP)
			Shell.blaze(sh, ease((t - Born.POP + 0.34) / 0.3))
			local bang = 0
			for i, at in Born.CRACK do
				if t >= at then
					Shell.crack(sh, i, Path.frame(s.d, 0).LookVector * s.v)
					bang = i
				end
			end
			if bang > m.bang then
				m.bang = bang
				Sound.play("crack", 0.9 + 0.08 * bang, 0.5 + 0.09 * bang)
				Sound.play("snow_hit", 1.5, 0.12 * bang)
				spray(m.at, Path.frame(s.d, 0).LookVector, s.v, 3 + bang, { color = WARM, color2 = HOT, size = 0.32, life = 0.55, speed = 10 + bang, glow = 1, gravity = 45, tex = Art.ember })
				if not tow then
					party.dipV -= 0.25 * bang
				end
			end
			if once(m, "burn", t > Born.HOT) then
				Sound.play("steam", 1.5, 0.7)
				smoke(m.at + root:VectorToWorldSpace(V3(R * side, 0.2, 0)), 6, 0.6)
			end
			if t > Born.POP and (gift or t > Born.POP + 0.7) then
				m.pop = t
				m.at = root * p
				Shell.put(sh, CFrame.new(m.at) * root.Rotation, 0)
				local road = Path.frame(s.d, 0)
				Shell.burst(sh, road.LookVector * s.v + road.RightVector * s.vx, 1)
				spray(m.at, road.LookVector, s.v, 8, { color = WARM, color2 = HOT, size = 0.34, life = 0.7, speed = 26, gravity = 30, tex = Art.star })
				local own = Born.WORLD[m.spec.zone] or Born.WORLD[1]
				local a, b = Color3.fromHex(own.a), Color3.fromHex(own.b)
				spray(m.at, road.LookVector, s.v, 14, { color = a, color2 = b, size = 0.5, life = 0.9, speed = 19, glow = 0.3, gravity = own.down, tex = (Art :: any)[own.tex] })
				party.yay = 0
				thud(m, party, 3)
				jolt(m, 1.1)
				Sound.play("hatch", 1.05)
				if gift then
					m.pet = { k = 1 }
					m.kind = Born.kind(gift.s)
					if tow and m.kind == "slip" then
						m.kind = "face" -- до каюра с ватрушки не долететь
					end
					m.twist = Born.twist(gift.s)
					m.rig = Party.petRig(gift.s, gift.m, Born.SIZE[m.kind])
					local pet = PetData.pets[gift.s]
					Hud.pop(L.t(if tow then "egg_all" else "egg_both", L.name(pet)), gift.s .. "." .. gift.m)
					gift.shown = true
				end
				return
			end
		else
			local q = t - pop
			-- Приземлился: у каждого свой вес.
			if m.rig and once(m, "land", q > Born.LAND[m.kind]) then
				if m.kind == "heavy" then
					thud(m, party, 7)
					jolt(m, 1.6)
					Sound.play("land", 0.9, 1)
					smoke(root * m.petRel.Position, 12, 1.3)
				else
					thud(m, party, 1.6)
					Sound.play("snow_hit", 1.3, 0.6)
				end
			end
			for i, at in Born.BEATS[m.kind] do
				if m.rig and once(m, "beat" .. i, q > at[1]) then
					Sound.play(at[2] :: any, at[3] :: any, at[4] :: any)
				end
			end
			-- И салют из-под обочин: столбы бьют впереди саней, сани пролетают между ними.
			for i = 1, 6 do
				if once(m, "salute" .. i, q > 0.06 + 0.17 * i) then
					local own = Born.WORLD[m.spec.zone] or Born.WORLD[1]
					for side = -1, 1, 2 do
						Fx.burst(Path.frame(s.d, 0) * CFrame.new(side * (m.half + 7), 0.4, -46), 12, { color = Color3.fromHex(own.a), color2 = Color3.fromHex(own.b), size = 1.9, life = 1.1, speed = 34, spread = 14, glow = 0.6, gravity = max(own.down, 18), tex = (Art :: any)[own.tex] })
					end
				end
			end
			if once(m, "yay", q > Born.JOY[m.kind]) then
				Sound.play("win", 1.1, 0.8)
				for i = 1, 2 do
					Fx.burst(root * CFrame.new((i * 2 - 3) * 2.4, 0.6, 0), 9, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 0.4, life = 0.9, speed = 22, spread = 60, gravity = 34, tex = Art.star })
				end
			end
			return
		end
	else
		return
	end
	p += V3(0, upright(m), 0)
	if tow and (m.mode == "hold" or m.mode == "hatch") then
		p += Tow.AWAY
	end
	local gap = 1 - ease(t / soft)
	if gap > 0 and m.mode ~= "grab" and not (tow and m.mode == "catch") then
		p = p:Lerp(m.from, gap)
		rot = rot:Lerp(m.spun, gap)
	end
	m.at, m.turn, m.press = root * p, root.Rotation * rot, press
	Shell.put(sh, CFrame.new(m.at) * m.turn, press)
end

---------------------------------------------------------------------------
-- События заезда
---------------------------------------------------------------------------
local function launch(m: Me, s: any, way: number)
	local egg = s.egg3
	set(m, "air")
	m.did.start = true -- место уже пересчитано ниже, от сиденья
	m.way, m.x0, m.arc, m.leg = way, s.x, 0, nil
	m.how = if egg then Rules.how(egg) else 1
	if m.tow then
		m.how = 1 -- чем ловит друг, здесь ни при чём
		Tow.pick(m.tow, m.side, way, egg)
		m.tow.face, m.x0 = m.tow.spot.turn, m.tow.spot.x
	end
	m.hops = if m.drive then { 0.4, 0.55 } else { 0.4 } -- у каюра друг дольше жонглирует: пока летит дуга, его ответ успевает дойти
	m.pressed, m.sure, m.deaf = false, false, 0
	if m.seat then
		m.from = m.seat:PointToObjectSpace(m.at)
	end
	Sound.play("oops", 1, 0.8)
	jolt(m, 0.7)
end
local function got(m: Me, party: any)
	set(m, "catch")
	thud(m, party, 4.4)
	if not m.tow then
		party.tiltV -= 0.9 * m.way
	end
	Sound.play("snow_hit", 1.1, 0.8)
	Sound.play("tame", 1.25, 0.7)
	Fx.burst(CFrame.new(m.at), 12, { color = WARM, color2 = WHITE, size = 0.9, life = 0.45, speed = 20, glow = 1, tex = Art.star })
	jolt(m, 0.9)
end
local function miss(m: Me, s: any)
	Sound.play("oops", 0.8, 0.8)
	spill(m, s, V3(m.way * 11, 11, 0))
end

-- Что случилось по правилам. react в RunView отдаёт сюда всё, что начинается на egg_.
function M.event(kind: string, value: any, s: any, party: any)
	local m = me
	if not m then
		return
	end
	if kind == "egg_roll" then
		gift = nil
		m.shell = Shell.new(Eggs.forZone(m.spec.zone))
		m.at, m.turn = Path.frame(s.d + Rules.FAR, m.side * 34, R).Position, CFrame.identity
		m.rise = if m.tow then Tow.RISE else (party.frame * bench(party)).Y - Path.frame(s.d - bench(party).Z, 0).Position.Y - s.y
		set(m, "roll")
		Sound.play("wild", 1.2, 0.6)
	elseif not m.shell then
		return
	elseif kind == "egg_got" then
		set(m, "grab")
		m.grab = s.d
		if m.tow then
			Tube.thud(4, 0.12) -- яйцо тащит ватрушку назад, верёвка натягивается
		else
			party.dipV -= 4
		end
		Sound.play("snow_hit", 0.85, 0.9)
		Sound.play("steam", 1.2, 0.5)
		smoke(m.at, 12, 1.2)
		jolt(m, 1)
	elseif kind == "egg_by" then
		Sound.play("near", 0.7, 0.6)
		spill(m, s, Vector3.zero)
		m.free.hit, m.free.w = true, 13
	elseif kind == "egg_out" then
		launch(m, s, value or 1)
	elseif kind == "egg_catch" then
		if m.mode == "air" then
			m.sure = true
		end
	elseif kind == "egg_lost" then
		if m.mode ~= "lost" then
			miss(m, s)
		end
	elseif kind == "egg_gone" then
		if not s.caught then
			if m.mode ~= "lost" then
				spill(m, s, V3(m.side * 14, 12, 0))
			end
		elseif m.mode == "hold" or m.mode == "grab" or m.mode == "catch" then
			m.cling = true -- поймали: прижал к себе и тут же выронит
		elseif m.mode == "air" or m.mode == "roll" then
			local v = m.relV or Vector3.zero
			fall(m, party, if m.mode == "air" then aim(m, party, clamp(v.Y, 4, 24)) else v)
		end
	elseif kind == "egg_hatch" then
		set(m, "hatch")
		Teach.done("egg")
		m.pop, m.bang = nil, 0
	elseif kind == "egg_done" then
		Shell.destroy(m.shell :: Shell.Shell)
		m.shell = nil
		if m.rig then
			m.rig:destroy()
			m.rig = nil
		end
		m.mode = "over"
	end
end

-- Друг нажал. Говорит, ушло ли нажатие яйцу: снежок тогда не летит.
function M.press(): boolean
	local m = me
	if not m or not busy() or m.tow and not M.mine() then
		return false
	end
	if m.mode == "air" and not m.pressed and m.deaf <= 0 then
		local left = flight(m) - m.t
		if left <= Rules.OPEN then
			m.pressed = true
			Net.Send("Pair.Egg", true)
			Sound.play("near", 1.4, 0.8)
		else
			m.deaf = Rules.MISS -- рано: хлопнул по воздуху
			Sound.play("lane", 0.8, 0.6)
		end
	end
	return m.mode ~= "lost" or M.watch()
end

---------------------------------------------------------------------------
-- Строки: сколько осталось и одна подсказка
---------------------------------------------------------------------------
local sheet: Frame? = nil
local pill: ImageLabel?, far: TextLabel?, ring: Frame?, line: UIStroke? = nil, nil, nil, nil
local farText = ""
local function build(m: Me)
	local screen, safe = Ui.screen("HotEgg", 2)
	sheet = screen
	local p = Ui.panel(safe, UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(176, 56), Ui.INK, V2(0.5, 0), "chip")
	Ui.sticker(p, Eggs.forZone(m.spec.zone), UDim2.new(0, 26, 0.5, -3), UDim2.fromOffset(70, 70)).Rotation = -8
	pill = p
	far = Ui.text(p, "", UDim2.fromOffset(58, 0), UDim2.new(1, -66, 1, -5), 28, { raw = true })
	local r = Ui.box(screen, UDim2.new(), UDim2.fromOffset(100, 100), V2(0.5, 0.5))
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, r)
	line = Ui.new("UIStroke", { Thickness = 7, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
	ring = r
end
local function words(m: Me, s: any)
	if not sheet then
		build(m)
	end
	local egg = s.egg3
	local carry_ = m.shell ~= nil and (m.mode == "grab" or m.mode == "hold" or m.mode == "air" or m.mode == "catch");
	(pill :: ImageLabel).Visible = carry_
	if carry_ and egg then
		local text = L.t("far", L.far(Rules.left(s)))
		if text ~= farText then
			farText = text;
			(far :: TextLabel).Text = text
		end
	end
	local key = if m.tow and m.who == 2 then nil elseif m.mode == "roll" then (if m.drive then "egg_near" else "egg_grab") elseif not m.drive and (m.mode == "hold" and m.t < 3 or m.mode == "air") then "egg_tap" else nil
	if key then
		Teach.tip("egg", { act = if key == "egg_near" then "steer" elseif key == "egg_tap" then "throw" else "none", text = L.t(key), pic = if key == "egg_tap" then M.zone() else nil })
	end
	-- Кольцо сходится к яйцу: сошлось, значит сейчас упадёт. Пожелтело: пора.
	local r = ring :: Frame
	local on = m.mode == "air" and not m.drive and (not m.tow or M.mine()) and m.arc > 0 and not m.pressed
	r.Visible = on
	if on then
		local cam, view = Env.camera(), Env.view()
		local q = cam.CFrame:PointToObjectSpace(m.at)
		if q.Z < -1 then
			local f = view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -q.Z
			local left = flight(m) - m.t
			local size = 2 * f * R * (1.25 + 2.2 * clamp(left / MAIN, 0, 1))
			r.Position = UDim2.fromScale(0.5 + q.X * f / view.X, 0.5 - q.Y * f / view.Y)
			r.Size = UDim2.fromOffset(size, size);
			(line :: UIStroke).Color = if m.deaf > 0 then Ui.C.red elseif left <= Rules.OPEN then Ui.C.yellow else Ui.WHITE
		end
	end
end
-- Пора жать: кнопка друга пульсирует.
function M.hot(): number
	local m = me
	return if m and m.mode == "air" and not m.pressed and flight(m) - m.t <= Rules.OPEN then 0.5 + 0.5 * sin(m.clock * 22) else 0
end
function M.zone(): string?
	return if me then Eggs.forZone(me.spec.zone) else nil
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
-- До позы друга: часы, дорога, хранитель. free: заезд идёт сам по себе, сцен поимки нет.
function M.step(dt: number, s: any, party: any, free: boolean)
	local m = me
	if not m then
		return
	end
	local tow = m.tow
	if tow then
		local _, spot = Tube.rider()
		tow.spot = spot or tow.spot
		Tube.egg = if m.shell then tow else nil
	end
	m.hush = not free
	pace(m, dt)
	dt *= m.k
	m.clock += dt
	m.t += dt
	m.deaf = max(0, m.deaf - dt)
	local egg = s.egg3
	if egg and (m.mode == "roll" or m.mode == "hatch") then
		m.t += clamp(egg.t - m.t, -0.4 * dt, 0.4 * dt) -- часы правил у пассажира идут порциями
	end
	words(m, s)
	Fate.see(m.mode, m.t, m.at, if m.mode == "roll" then Rules.ROLL - m.t else flight(m) - m.t)
	local sh = m.shell
	if not sh then
		return
	end
	local heat = 0.45
	do
		local rel = under_(party):PointToObjectSpace(m.at)
		m.relV = if m.rel and dt > 0 then (rel - m.rel) / dt else Vector3.zero
		m.rel = rel
	end
	if m.cling then
		m.tight += (1 - m.tight) * (1 - exp(-dt * 16))
		local gone = (m.gone or 0) + dt
		m.gone = gone
		if gone > 0.1 then
			-- Сидит лицом назад и видит прыжок первым: вздрогнул, руки вскинулись, яйцо вылетело. Пока лапы не легли, над санями пусто; падает с той стороны, где камера.
			fall(m, party, aim(m, party, 24))
			Sound.play("oops", 1, 0.8)
			smoke(m.at, 9, 1)
		end
	end
	if m.mode == "roll" then
		if m.t > Rules.ROLL + 0.5 then
			m.t = Rules.ROLL + 0.5
		end
		m.at, m.turn = rolling(m, s, party)
		m.floor = roadAt(s, party, m):PointToObjectSpace(m.at)
		-- Спускается за борт, пока каюр держит нужную полосу. Увёл сани: друг лезет обратно и снова машет.
		local r = Rules.ROLL - m.t
		local want = if not near(m, s) or s.y > 2.5 or m.t < 1.7 then 0 elseif tow then (if r < 1.8 then 1 else 0) elseif r > 1.25 then 0.5 else 1
		m.low += clamp((if r > 1.7 or m.reach > 0.4 then 1 else 0) - m.low, -2.5 * dt, 2.5 * dt)
		m.reach += clamp(want - m.reach, -2 * dt, (if want == 1 then 0.75 else 0.7) * (if tow then 1.25 else 1) * dt)
		-- Вдали крупнее: иначе за упряжкой его не разглядеть. У саней уже своего роста.
		Shell.put(sh, CFrame.new(m.at) * m.turn, 0, 1 + 2.4 * ease((Rules.gap(m.t) - 12) / 120))
		Shell.beam(sh, min(ease(m.t / 0.3), ease((r - 0.5) / 0.5)))
		m.dust -= dt
		if m.dust <= 0 then
			m.dust = 0.09
			Fx.burst(CFrame.new(m.at - V3(0, R * 0.8, 0)), 3, { color = WHITE, color2 = WARM, size = 1.8, life = 0.7, speed = 9, smoke = true, gravity = -7 })
		end
	elseif m.mode == "hold" and egg then
		local left = Rules.left(s) / max(s.v, 1)
		local tight = s.air or s.y > 0.4 or s.duck > 0 or s.slow > 0.3 or egg.shake > 0.3 or abs(s.vx) > 22 or left < Rules.HUG or party.climb > 0.05 or party.drop ~= nil
		m.tight += ((if tight then 1 else 0) - m.tight) * (1 - exp(-dt * (if tight then 16 else 6)))
		if m.relief and m.t < BEAT then
			m.tight = 1
			if once(m, "hot2", m.t > 0.66) then
				Sound.play("steam", 1.5, 0.5)
				smoke(m.at + V3(0, H, 0), 5, 0.7)
			end
		elseif m.relief then
			m.relief = false
		end
		m.ct += dt * (1 - m.tight)
		m.shaken += (egg.shake - m.shaken) * (1 - exp(-dt * 18))
		if abs(s.vx) > 8 then
			m.slid = -math.sign(s.vx)
		end
		heat = 0.35 + 0.45 * clamp(1 - Rules.left(s) / max(1, m.spec.goal - m.grab), 0, 1) + (if left < Rules.HUG then 0.2 else 0)
		if left < Rules.HUG then
			local level = if left < 0.9 then 3 else 2
			if sh.level < level then
				Shell.crack(sh, level, Path.frame(s.d, 0).LookVector * s.v)
				Sound.play("crack", 0.8 + 0.1 * level, 0.6)
				sparks(m.at, 6, 0.4, 9)
			end
		end
	elseif m.mode == "grab" and m.t >= (if tow then 1.42 else 2.24) then
		set(m, "hold")
		m.ct, m.tight, m.hop, m.relief = -0.2, 0, -1, false -- сперва ладони возвращаются на скорлупу
	elseif m.mode == "catch" and m.t >= (if tow then Tow.way(tow).long else WAYS[m.how].long) then
		set(m, "hold")
		m.ct, m.tight, m.hop, m.relief = -0.2, 1, -1, true
	elseif m.mode == "air" then
		heat = 0.7
		-- Огненный след: в небе яйцо не спутать с монетами.
		m.dust -= dt
		if m.dust <= 0 and m.t > 0.3 then
			m.dust = 0.03
			Fx.burst(CFrame.new(m.at), 1, { color = Color3.fromHex("FF5A3C"), color2 = Color3.fromHex("FF2E63"), size = 2.1, life = 0.5, speed = 0.5, smoke = true, gravity = 0 })
		end
		local land = m.t >= flight(m)
		if m.drive then
			if land and m.sure then
				got(m, party)
			end
		elseif land then
			if m.pressed then
				got(m, party)
			else
				Net.Send("Pair.Egg", false)
				miss(m, s)
			end
		end
	elseif m.mode == "fell" then
		heat = 0.45 * exp(-m.t * 0.35)
		tumble(m, sh, party, dt * (if Guard.halt and m.free.left == nil then Guard.halt:rate(Guard.halt.t or 0) else 1))
		if Guard.halt then
			Guard.halt.prize = { at = m.at, r = H } -- камера поимки держит яйцо в кадре
		end
		if s.d - (Path.near(m.at)) > 90 then
			Shell.destroy(sh)
			m.shell, m.mode = nil, "over"
			return
		end
	elseif m.mode == "hatch" then
		heat = 1
	elseif m.mode == "lost" or m.mode == "tail" then
		if not Fate.busy() then
			loose(m, s, dt)
			local rig = Guard.rig
			local front = if rig then Path.frame(Guard.d, 0):PointToObjectSpace(m.at).Z else 0 -- отрицательно: яйцо ещё впереди него
			if rig and free and not Guard.act and -front < Fate.reach(rig) then
				Fate.start(rig, sh, m.at, m.turn, m.free.v)
			elseif not rig or not free and m.t > 1 or front > 20 or m.t > 6 then
				Shell.destroy(sh)
				m.shell = nil
				return
			end
			Shell.put(sh, CFrame.new(m.at) * m.turn, m.free.press)
		elseif Guard.halt or Fate.step(dt) then -- поймал посреди сцены с яйцом: позу ведёт поимка
			Fate.clear()
			Shell.destroy(sh)
			m.shell = nil
			return
		end
	end
	-- Друг висит за бортом: сани кренятся под ним, а когда он вынырнул, качаются обратно.
	party.weigh = if tow then 0 else m.side * (if m.mode == "roll" then 0.13 * ease(m.reach) elseif m.mode == "grab" then 0.13 + 0.05 * gate(m.t, 0, 0.5, 0.12, 0.1) - 0.13 * ease((m.t - 0.55) / 0.12) else 0)
	if m.how == 4 and (m.mode == "air" or m.mode == "catch") and not tow then
		party.weigh = m.way * (if m.mode == "air" then 0.12 * ease((m.arc - 0.5) / 0.35) else 0.12 + 0.05 * gate(m.t, 0, 0.55, 0.1, 0.1) - 0.12 * ease((m.t - 0.68) / 0.12))
	end
	Shell.step(sh, dt, heat)
end
-- Место сиденья известно только в позе друга: яйцо в руках встаёт здесь, раньше ладоней.
function M.sit(dt: number, s: any, party: any, root: CFrame)
	local m = me
	if m and not m.tow then
		local leave = m.mode == "lost" and m.t > 2.3 or m.mode == "tail" or m.mode == "over" or m.mode == "fell" or m.mode == "hatch" and m.t > Rules.FILM - 0.6
		m.sunk = clamp(m.sunk + (if m.mode == "wait" or leave or m.mode == "roll" and m.t < 0.3 then -1 else 1) * dt * m.k * (if m.mode == "roll" then 6 else 2.5), 0, 1) -- пока сидит сам, гнездо его не поднимает: иначе в миг перехода он подскочит
		party.tuck = ease(m.sunk)
		m.own = party.own or 1 -- ловит хранитель: обычная посадка уходит сама (PairView)
		root = nested(m, root)
		m.was, m.seat = m.seat, root
		m.deck = nested(m, party:hindFrame() * CFrame.Angles(0, pi, 0)) -- то же место, но без покачивания друга
		carry(m, dt * m.k, s, party, root)
	end
end
-- Третий на ватрушке, раз за кадр: его место, яйцо и он сам. ride: заезд идёт, сцен поимки нет.
function M.third(dt: number, s: any, party: any, ride: boolean)
	local m = me
	local d = Tube.rider()
	local tow = m and m.tow
	local held = false
	if m and tow and d and d == tow.spot.d then
		local root = Tow.seat(m, dt * m.k)
		m.was, m.seat, m.deck = m.seat, root, root
		carry(m, dt * m.k, s, party, root)
		held = (ride or m.cling == true) and M.pal(d, dt, s, party, Tow.REST :: any, root)
		if not ride and not held then
			Tube.egg = nil
		end
	end
	Tube.settle(dt, held)
end
-- Третий сошёл. Ещё не тронулись: яйцо повезёт друг, как вдвоём. На ходу оно падает и достаётся хранителю.
function M.alone(s: any, on: boolean)
	local m = me
	if not m or not m.tow then
		return
	elseif m.mode == "wait" and not on then
		m.tow, m.spec.tow, m.drive = nil, nil, m.who == 1
	elseif m.shell and m.mode ~= "lost" and m.mode ~= "tail" and m.mode ~= "fell" then
		spill(m, s, V3(m.side * 6, 8, 0))
	end
	Tube.egg = nil
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Где стоит и куда смотрит, от сиденья друга по дороге: x вправо, y вверх, z назад. Второе число угол.
local function shot(m: Me, egg: Vector3, home: CFrame): (Vector3?, Vector3, number)
	local cs = m.side
	local crest = m.crest
	-- На широких и высоких санях друг висит дальше и ниже: камера у снега отходит на столько же, иначе яйцо за краем кадра.
	local hang = if m.berth then m.berth.grab[4] else Vector3.zero
	local eye0, look0 = V3(cs * (10.6 - hang.X), -0.4, 5.4), V3(cs * (1.9 - hang.X), -1.8 + 0.6 * hang.Y, -1.4)
	local eye1, look1 = V3(cs * 5.6, 3.1, 6.2), V3(-cs * 1.2, 1.3, -1.5)
	if m.mode == "roll" and m.t > 0.25 then
		local r = Rules.ROLL - m.t
		-- Сперва вдоль борта, по которому прикатится яйцо: друг у края тычет в него рукой, упряжка не заслоняет. К хвату уходит вбок и вниз, к самому снегу: видны и рука, и яйцо, и полозья.
		local k = ease((2.1 - r) / 1.5)
		local far = V3(cs * 9.2, 4.6, 11.5)
		local ahead = (egg + V3(-cs * 0.17 * (egg - far).Magnitude, 0.6, 0)):Lerp(V3(cs * 1.5, 1.2, -4), 1 - ease((m.t - 0.45) / 0.9)) -- сперва друг, потом яйцо
		k *= m.low -- каюр увёл сани: снизу смотреть не на что, друг стоит
		return far:Lerp(eye0, k), ahead:Lerp(look0, k), 50 + 2 * k
	elseif m.mode == "grab" then
		local k = ease((m.t - 0.36) / 1.1)
		return eye0:Lerp(eye1, k), look0:Lerp(look1, k), 52 + 8 * k
	elseif m.mode == "hold" then
		-- Лицо друга, яйцо, за ними каюр, упряжка и дорога: друг заранее видит, где сани дёрнет.
		return eye1, look1, 60
	elseif m.mode == "air" or m.mode == "catch" then
		-- С той же стороны, что и в руках: камера только отходит, чтобы яйцо влезло, и подходит к хвату. Разворот назад на каждом толчке укачивал.
		local p = spotOf(m, -m.way)
		local spot = V3(-p.X, p.Y, -p.Z) -- от друга к дороге
		local k = if m.mode == "air" then ease((m.arc - 0.62) / 0.36) else 1
		local over = if m.how == 4 and m.way ~= cs then 1 else 0 -- свесился за дальний борт: смотрим почти прямо сзади, иначе спинка его закроет
		local far = V3(cs * (6.4 - 4 * over + crest), 2.4 + 0.8 * crest + 0.8 * over, 10.2)
		local near = V3(cs * (5.8 - 4 * over + crest), 2 + 0.5 * crest + 0.8 * over, 7.6)
		local wide = V2(far.X, far.Z).Magnitude
		local high = math.atan(((if m.mode == "air" and m.arc < 0.5 then (3 + p.Y) / 2 + G * MAIN * MAIN / 8 else max(egg.Y, 3)) + 1.8 - far.Y) / wide)
		local low = math.atan((-2.2 - far.Y) / wide)
		local open = clamp(math.deg(high - low) + 5, 48, 78)
		local eye, look = far:Lerp(near, k), V3(egg.X * 0.4, far.Y + wide * math.tan((high + low) / 2), 0):Lerp(spot * 0.5 + V3(0, 0.6, 0), k)
		-- Поймал: к концу движения камера уже стоит там, где ждёт следующего толчка.
		local back = if m.mode == "catch" then ease((m.t - 0.5) / 0.6) else 0
		return eye:Lerp(eye1, back), look:Lerp(look1, back), (open + (56 - open) * k) * (1 - back) + 60 * back
	-- Не поймал: камера возвращается за плечо друга, и ответ хранителя виден оттуда, откуда друг кидает снежки.
	elseif m.mode == "hatch" and m.t > 0.1 and m.t < Rules.FILM - 0.5 then
		local eye, look, open = Born.shot(if m.kind == "heavy" and m.spec.zone == 1 then "snow" else m.kind, m.t, m.pop, cs)
		return eye + V3(0.25 * cs * crest, 0.35 * crest, 0), look, open
	end
	return nil, V3(0, 0, 0), 0
end
-- at: камера, какой она была бы без яйца. Уходит от неё и возвращается по дуге вокруг друга.
function M.view(dt: number, s: any, party: any, at: CFrame, fov: number): (CFrame, number)
	local m = me
	if not m or m.mode == "wait" or m.mode == "fell" then
		return at, fov
	end
	local tow = m.tow
	if tow and m.who ~= 3 then
		return at, fov -- каюра и друга яйцо третьего не отвлекает
	end
	m.calm += ((if tow then tow.spot.x else s.x) - m.calm) * (if m.cam <= 0 then 1 else 1 - exp(-dt * 28))
	local home = if tow then Path.frame(tow.spot.at, m.calm, Tow.RISE + 0.7 * tow.spot.high) else Path.frame(s.d - bench(party).Z, m.calm + party.hind.X, m.rise + 0.7 * s.y)
	local eye: Vector3?, look, angle
	if tow then
		local egg = home:PointToObjectSpace(m.at)
		if m.mode == "lost" and egg.Z > Guard.lead then
			egg = home:PointToObjectSpace((Path.frame(Guard.d, Guard.x) * CFrame.new(0, 6, 0)).Position) -- оно уже у хранителя
		end
		eye, look, angle = Tow.shot(m, egg, Guard.lead, G, MAIN)
		if m.hush and m.mode ~= "air" and m.mode ~= "catch" then
			eye = nil -- друг прыгает на хранителя: это видно обычной камерой
		end
	else
		eye, look, angle = shot(m, home:PointToObjectSpace(m.at), home)
	end
	if m.drive and m.mode ~= "hatch" then
		eye = nil -- каюр в пути видит дорогу
		-- Но на хвате и на ловле камера подъезжает к саням. Дорога и сани остаются почти там же, где были, только крупнее.
		local near = if m.mode == "roll" and Rules.ROLL - m.t < 0.9 or m.mode == "grab" and m.t < 1.1 then 0.46 elseif m.mode == "air" then 0.32 elseif m.mode == "catch" and m.t < 0.9 or m.mode == "lost" and m.t < 0.8 then 0.4 else 0
		local w = if near > m.push then 6 else 3.6
		for _ = 1, 4 do
			m.pushV += ((near - m.push) * w * w - 2 * w * m.pushV) * dt / 4
			m.push += m.pushV * dt / 4
		end
		at = (at + (home * V3(0, 1.5, 0) - at.Position) * m.push) * A(-0.16 * m.push, 0, 0)
	end
	if eye then
		-- Место камеры хранится углом вокруг друга, расстоянием и высотой: из плана в план она обходит его, а не едет насквозь.
		local round_ = math.atan2(eye.X, eye.Z)
		if m.cam <= 0 then
			m.eye, m.look, m.fov = V3(round_, V2(eye.X, eye.Z).Magnitude, eye.Y), look, angle
			m.eyeV, m.lookV, m.fovV = Vector3.zero, Vector3.zero, 0
		end
		local want = V3(m.eye.X + (round_ - m.eye.X + pi) % (2 * pi) - pi, V2(eye.X, eye.Z).Magnitude, eye.Y)
		-- Трогается и останавливается плавно, как оператор.
		local w = if tow and m.mode == "lost" then 3 elseif m.mode == "air" then 8.5 elseif m.mode == "hold" then 4.6 else 6.5
		local n = max(1, math.ceil(dt * 120))
		local h = dt / n
		for _ = 1, n do
			m.eyeV += ((want - m.eye) * w * w - m.eyeV * 2 * w) * h
			m.lookV += ((look - m.look) * w * w * 1.3 - m.lookV * 2.2 * w) * h
			m.fovV += ((angle - m.fov) * w * w - m.fovV * 2 * w) * h
			m.eye += m.eyeV * h
			m.look += m.lookV * h
			m.fov += m.fovV * h
		end
	end
	m.cam = clamp(m.cam + (if eye then dt / 1.4 else -dt / 1.5), 0, 1)
	if m.cam <= 0 then
		return at, fov
	end
	local w = ease(m.cam)
	local own = CFrame.lookAt(V3(sin(m.eye.X) * m.eye.Y, m.eye.Z, cos(m.eye.X) * m.eye.Y), m.look) * A(0.007 * math.noise(m.clock * 0.9, 1), 0.009 * math.noise(m.clock * 0.7, 5), 0.006 * math.noise(m.clock * 0.6, 9))
	local base = home:ToObjectSpace(at)
	local a, b = base.Position, own.Position
	local ra, rb = V2(a.X, a.Z).Magnitude, V2(b.X, b.Z).Magnitude
	local wa, wb = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
	local arc = (wb - wa + pi) % (2 * pi) - pi
	if abs(arc) > 2 then
		-- Почти полкруга: всегда с той стороны, где яйцо. Упущенное летит назад вдоль борта way: камера обходит другим, иначе оно влетает в объектив.
		local mid = (if m.mode == "lost" or m.mode == "tail" then -m.way else m.side) * pi / 2
		arc = (mid - wa + pi) % (2 * pi) - pi + (wb - mid + pi) % (2 * pi) - pi
	end
	local turn = wa + arc * w
	local r = ra + (rb - ra) * w
	-- От хранителя возвращается верхом, а не сквозь сани.
	local hop = if not eye and rb > 14 then 7 * sin(pi * w) else 0
	local pos = V3(sin(turn) * r, a.Y + (b.Y - a.Y) * w + hop, cos(turn) * r)
	local mid = (V3(0, 1, 0) - pos).Unit
	local dir = if w >= 1 then own.LookVector else base.LookVector:Lerp(mid, ease(2 * w)):Lerp(own.LookVector, ease(2 * w - 1) ^ 2) -- друг не выпадает из кадра, пока камера идёт
	local out = home * CFrame.lookAt(pos, pos + dir)
	if out.Position.Y < home.Position.Y - m.rise + 1.6 then
		out += V3(0, home.Position.Y - m.rise + 1.6 - out.Position.Y, 0) -- не ниже дороги
	end
	return out, fov + (m.fov - fov) * w
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
-- who: чей это экран, 1 каюр, 2 друг, 3 третий.
function M.begin(spec: Rules.Spec, drive: boolean, s: any, party: any, who: number)
	M.finish()
	if spec.tow then
		drive = who ~= 3 -- ответ третьего и каюр, и друг узнают с опозданием
	end
	local wide = 0
	for _, p in party.pets do
		wide = max(wide, abs(p.x) + p.rig.size.X / 2)
	end
	local nest = SEAT[party.sled.id] or SEAT.sled_start
	me = {
		tow = if spec.tow then Tow.new(spec.side) else nil, who = who, hush = false,
		spec = spec, drive = drive, shell = nil, mode = "wait", t = 0, k = 1, clock = 0, side = spec.side, half = nest[5] + 0.35, rise = bench(party).Y, pal = party.fit.pal, own = 1,
		at = Vector3.zero, turn = CFrame.identity, press = 0, from = Vector3.zero, spun = CFrame.identity, seat = nil, was = nil, deck = nil, c = { t = 0, dt = 0, mark = {}, stiff = true }, body = { 0, 0, 0, 0, 0 }, vel = { 0, 0, 0, 0, 0 }, wide = min(wide + R + 0.4, 8.2), did = {},
		ct = 0, tight = 0, shaken = 0, slid = 1, hop = -1, mouth = nil,
		way = 1, how = 1, x0 = 0, hops = {}, arc = 0, pressed = false, sure = false, deaf = 0, free = nil,
		pet = { k = 1 }, rig = nil, pop = nil, petRel = CFrame.new(0, 1, -2), kind = "heavy", twist = 0, mate = nil, crew = { t = 0, dt = 0, mark = {}, stiff = true }, held = nil, skull = V3(0.6, 0.6, 0.6), bang = 0, dust = 0, grab = s.d,
		eye = Vector3.zero, look = Vector3.zero, fov = 60, eyeV = Vector3.zero, lookV = Vector3.zero, fovV = 0, cam = 0, nest = nest, sunk = 0, berth = if spec.tow then nil else BERTH[party.sled.id], crest = CREST[party.sled.id] or 0, off = Vector3.zero, legs = 2.95, tall = 0, drawn = Vector3.zero, relief = false, reach = 0, floor = Vector3.zero, push = 0, pushV = 0, calm = s.x, pose = nil, put = nil, face = nil, low = 1, past = {}, leg = nil, slack = { LH = 0, RH = 0 },
	}
	Rules.begin(s, spec, Sim.clear)
end
function M.finish()
	local m = me
	if not m then
		return
	end
	me, Tube.egg = nil, nil
	Fate.clear()
	if m.shell then
		Shell.destroy(m.shell)
	end
	if m.rig then
		m.rig:destroy()
	end
	if sheet then
		(sheet.Parent :: ScreenGui):Destroy()
		sheet, pill, far, ring, line, farText = nil, nil, nil, nil, nil, ""
	end
end
function M.init()
	Net.On("Pair.Pet", function(pet: any)
		gift = pet
		if not me or me.mode ~= "hatch" then
			task.delay(3, function()
				-- Сцены на экране не было, а питомец в сумке есть: хотя бы строка.
				if gift == pet and not pet.shown and (not me or me.mode ~= "hatch") then
					Hud.pop(L.t(if M.towed() then "egg_all" else "egg_both", L.name(PetData.pets[pet.s])), pet.s .. "." .. pet.m)
				end
			end)
		end
	end)
end

Tow.use({ palm = palm, toward = toward })
return M
