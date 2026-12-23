--!strict
-- Большой Бо в сцене спасения: все его позы по ключам. Время ключей настоящее, секунды сцены; места в studs от саней:
-- x вбок, y вверх, вперёд по трассе. Бо бежит навстречу саням, поэтому его правая рука это минус x, со стороны камеры.
-- Углы в градусах: наклон вперёд, поворот влево, завал. Таз начинает раньше груди, грудь раньше плеча, ладонь последней.
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)

local Act = {
	HIT = 17, -- где таз в миг удара: дальше от хранителя на длину руки
}
local V = Vector3.new
local SIDES: { [string]: number } = { L = -1, R = 1 }
local rad = math.rad

-- Сцена: как поставить точку на трассе, как настоящее время переводится во время движения, и где что стоит.
export type Stage = {
	at: (number, number, number) -> CFrame, clock: (number) -> number,
	from: number, -- где таз в миг отрыва перед перелётом
	run: number, -- скорость скачки
	hit: Vector3, -- точка на теле хранителя, куда придётся ладонь: сцена двигает её вместе с телом до самого удара
}
type Grip = { any } -- { время, пространство, x, y, z, пальцы или носок, ладонь или подъём, snap }
export type Act = { doll: Puppet.Doll, tracks: { [string]: Puppet.Track }, limbs: { [string]: { Grip } }, stage: Stage?, steps: { { any } } }

local HAND = V(0.6, -6, -4.1) -- от запястья до середины ладони у основания пальцев (правая рука), studs
local FOOT = V(1.3, -3.1, -4.5) -- от щиколотки до подушечки стопы
local TIP = { Arm = 6.3, Leg = 4.7 } -- от этих точек до кончиков пальцев: на них кисть и стопа отрываются от земли
-- Куда смотрят пальцы и ладонь. Для левой руки x зеркалится.
local FLAT = { V(0, 0, -1), V(0, -1, 0) } -- на земле
local OFF = { V(0, -0.75, -0.65), V(0, -0.65, 0.75) } -- отрывается, пальцы последними
local TRAIL = { V(0, -1, 0.35), V(0, -0.35, 1) } -- висит на переносе
local SWING = { V(-0.45, -0.85, 0.15), V(0, -0.15, 1) } -- проносится мимо тела стороной: запястье дальше от плеча, чем пальцы
local REACH = { V(0, 0.25, -1), V(0, -1, -0.25) } -- выброшена вперёд перед касанием
local HANG = { V(0.1, -1, -0.15), V(-0.5, 0, -0.8) } -- вдоль тела
local SIDE = { V(0.05, -1, -0.1), V(-1, 0, 0) } -- вдоль тела, ладонью к бедру: через неё ладонь поворачивается вперёд
local COCK = { V(0.35, 0.9, 0.35), V(0, 0.35, -1) } -- замах: пальцы вверх и назад
local SLAP = { V(0.45, 0.85, -0.1), V(-0.4, -0.3, -0.85) } -- ладонь вперёд, вниз и внутрь
local ACROSS = { V(-0.8, -0.1, -0.6), V(-0.45, -0.3, 0.85) } -- прошла мимо тела влево
local OPEN = { V(0.75, 0.65, -0.1), V(0, 0.1, -1) } -- разведены, ладони к хранителю
local ASIDE = { V(1, -0.25, -0.2), V(-0.2, -1, -0.3) } -- вбок, ладонью вниз: через неё ладонь переходит из-за спины вперёд
local LEAD = { V(0.3, -0.3, -1), V(0, -1, 0.3) } -- вперёд, ладонью вниз: держит равновесие в прыжке
local WAVE = { V(0.15, 1, 0), V(0, 0, -1) }
local PUSH = { V(-0.6, 0.8, 0.1), V(0, 0, 1) } -- на задке саней: пальцы вверх и наискось, ладонь вперёд по трассе

local SOFT: { [string]: { any } } = { -- конец, Гц, затухание, предел, доля инерции
	Beard = { V(0, -1.9, 0.6), 1.5, 0.3, 26, 0.32 },
	Mane = { V(0, -2.6, 1.6), 1.7, 0.35, 12, 0.22 },
	Belly = { V(0, -1, -3.2), 2.1, 0.3, 5, 0.12 },
	CapeL = { V(-0.6, -4, 0.8), 1.5, 0.32, 16, 0.25 },
	CapeR = { V(0.6, -4, 0.8), 1.5, 0.32, 16, 0.25 },
	SnowL = { V(-0.8, 1, 2.5), 2.6, 0.3, 6, 0.2 },
	SnowR = { V(0.8, 1, 2.5), 2.6, 0.3, 6, 0.2 },
}

function Act.new(rig: Rig.Rig): Act
	return { doll = Puppet.new(rig, SOFT, { "ArmL", "ArmR", "LegL", "LegR" }), tracks = {}, limbs = {}, stage = nil, steps = {} }
end

-- Наклон носка вниз и разворот стопы наружу -> направления носка и подъёма.
local function sole(down: number, out: number): { Vector3 }
	local c = CFrame.fromEulerAnglesYXZ(-rad(down), -rad(out), 0)
	return { c.LookVector, c.UpVector }
end

function Act.plan(bo: Act, s: Stage)
	bo.stage = s
	local T = s.clock
	local tr: { [string]: Puppet.Track } = { hips = {}, turn = {}, chest = {}, head = {}, brow = {}, lip = {}, low = {}, lid = {}, jaw = {}, curl = {} }
	local arms: { [string]: { Grip } } = { ArmL = {}, ArmR = {}, LegL = {}, LegR = {} }
	bo.steps = {}
	local function key(name: string, t: number, ...: number)
		table.insert(tr[name], { T(t), ... })
	end
	local function keys(name: string, list: { { number } })
		for _, k in list do
			key(name, table.unpack(k))
		end
	end
	-- side: 1 правая, -1 левая. where: "g" место на трассе, "b" от таза, "c" от груди, "h" от точки удара.
	local function limb(name: string, side: number, t: number, where: string, x: number, y: number, z: number, aim: { Vector3 }, snap: boolean?)
		local flip = V(side, 1, 1)
		local k: any = { T(t), where, if where == "g" then V(x, y, z) else V(x * side, y, z), aim[1] * flip, aim[2] * flip }
		k.snap = snap
		k.tip = TIP[name]
		if snap and where == "g" then -- на землю приходит сверху, а не скользя
			local near = table.clone(k)
			near[1], near[3], near.snap = T(t - 0.035), k[3] + V(0, 3.5, 0), nil
			table.insert(arms[name .. (if side > 0 then "R" else "L")], near)
		end
		table.insert(arms[name .. (if side > 0 then "R" else "L")], k)
	end
	local function hand(side: number, t: number, where: string, x: number, y: number, z: number, aim: { Vector3 }, snap: boolean?)
		limb("Arm", side, t, where, x, y, z, aim, snap)
	end
	local function foot(side: number, t: number, where: string, x: number, y: number, z: number, down: number, out: number?, snap: boolean?)
		limb("Leg", side, t, where, x, y, z, sole(down, out or 8), snap)
	end
	-- Касание земли: отсюда снег, след и тряска.
	local function step(t: number, x: number, z: number, power: number, palm: boolean?)
		table.insert(bo.steps, { t, x, z, power, palm == true })
	end

	-- Скачка. Удар ладоней на долю, ступни через долю после них, полёт перед следующими ладонями.
	local gather = s.from + 21 -- таз, когда ступни встают под прыжок
	local function run(t: number): number
		return gather + s.run * (2.05 - t)
	end
	for i, b in { 0.284, 1.074 } do
		local lead = if i % 2 == 1 then 1 else -1 -- какая ладонь падает первой
		for _, k in { { 0, 15.6 }, { 0.09, 13.8 }, { 0.22, 13.3 }, { 0.395, 12.4 }, { 0.48, 10.8 }, { 0.6, 15 }, { 0.7, 17.6 } } do
			key("hips", b + k[1], 1.2 * lead * math.cos(k[1] / 0.79 * 6.28), k[2], run(b + k[1]))
		end
		keys("turn", { { b, 50, 5 * lead, 4 * lead }, { b + 0.1, 46, 2 * lead, 2 * lead }, { b + 0.25, 35, -4 * lead, -3 * lead }, { b + 0.4, 23, -5 * lead, -3 * lead }, { b + 0.48, 26, -2 * lead, 0 }, { b + 0.6, 38, 3 * lead, 2 * lead }, { b + 0.7, 47, 5 * lead, 4 * lead } })
		keys("chest", { { b + 0.02, 24, 6 * lead, 3 * lead }, { b + 0.12, 13, 2 * lead, 0 }, { b + 0.28, 14, -5 * lead, -3 * lead }, { b + 0.44, 17, -6 * lead, -2 * lead }, { b + 0.62, 20, 3 * lead, 2 * lead }, { b + 0.74, 27, 7 * lead, 4 * lead } })
		keys("head", { { b + 0.03, 10, 0, 2 * lead }, { b + 0.14, -3, 2 * lead, 0 }, { b + 0.36, 1, 0, -2 * lead }, { b + 0.52, 9, -2 * lead, 0 }, { b + 0.7, 1, 0, 2 * lead } })
		for side = -1, 1, 2 do
			local d = if side == lead then 0 else 0.045
			local x = -9.5 * side
			local z = run(b + d) - 25
			hand(side, b + d, "g", x, 0, z, FLAT, true)
			hand(side, b + d + 0.17, "g", x, 0, z, FLAT)
			hand(side, b + d + 0.235, "g", x, 2.4, z, OFF)
			hand(side, b + d + 0.31, "b", 19, -2, 6, SWING)
			hand(side, b + d + 0.38, "b", 20, -2, -1, SWING)
			hand(side, b + d + 0.52, "b", 21, -4, -15, SWING)
			hand(side, b + d + 0.67, "b", 14, -2, -27, REACH)
			step(b + d, x, z, if side == lead then 1 else 0, true)
			d = if side == lead then 0.395 else 0.435
			x, z = -8 * side, run(b + d) - 13
			foot(side, b + d, "g", x, 0, z, 0, 8, true)
			foot(side, b + d + 0.1, "g", x, 0, z, 0)
			foot(side, b + d + 0.2, "g", x, 0.2, z, 52)
			local soon = if i == 2 then 0.8 else 1 -- перед прыжком ступни встают раньше
			foot(side, b + d + 0.28, "b", 7, -9, 14, 70)
			foot(side, b + d + 0.44 * soon, "b", 7.5, -10, 6, 40)
			foot(side, b + d + 0.64 * soon, "b", 8, -9, -13, -8)
			step(b + d, x, z, if side == lead then 0.8 else 0)
		end
	end

	-- Последние ладони, присед под прыжок, отрыв.
	local fly, land = 2.33, 3.4
	keys("hips", { { 1.863, 0, 15.6, run(1.863) }, { 1.95, 0, 13.2, run(1.95) }, { 2.05, 0, 11.6, gather }, { 2.16, 0, 9, gather - 8 }, { 2.25, 0, 11.8, gather - 14 } })
	keys("turn", { { 1.863, 50, 5, 4 }, { 1.96, 46, 2, 2 }, { 2.08, 44, -2, 0 }, { 2.18, 46, 0, 0 }, { fly, 26, 0, 0 } })
	keys("chest", { { 1.883, 24, 6, 3 }, { 1.98, 13, 0, 0 }, { 2.12, 20, -3, 0 }, { 2.22, 22, 0, 0 }, { 2.37, 0, 0, 0 } })
	keys("head", { { 1.89, 10, 0, 2 }, { 2.0, -3, 0, 0 }, { 2.17, 4, 0, 0 }, { 2.36, -8, 0, 0 } })
	for side = -1, 1, 2 do
		local d = if side == 1 then 0 else 0.045
		local z = run(1.863 + d) - 25
		hand(side, 1.863 + d, "g", -9.5 * side, 0, z, FLAT, true)
		hand(side, 2.03 + d, "g", -9.5 * side, 0, z, FLAT)
		hand(side, 2.08 + d, "g", -9.5 * side, 2.4, z, OFF)
		step(1.863 + d, -9.5 * side, z, if side == 1 then 1.15 else 0, true)
		z = gather - 12
		foot(side, 2.05, "g", -8.5 * side, 0, z, 0, 14, true)
		foot(side, 2.24, "g", -8.5 * side, 0, z, 0, 14)
		foot(side, fly, "g", -8.5 * side, 0.2, z, 48, 14)
		step(2.05, -8.5 * side, z, if side == 1 then 0.9 else 0)
		step(fly, -8.5 * side, z, if side == 1 then 0.6 else 0)
	end

	-- Перелёт: таз идёт по дуге броска, на ней он и бьёт.
	local a0, a1 = T(fly), T(3.05)
	local G = 330
	local up = (28 - 17.5) / (a1 - a0) + G * (a1 - a0) / 2
	for i = 0, 5 do
		local a = a0 + (a1 - a0) * i / 5
		local u = i / 5
		table.insert(tr.hips, { a, 6 * u * u, 17.5 + up * (a - a0) - G / 2 * (a - a0) ^ 2, s.from + (Act.HIT - s.from) * u })
	end
	keys("hips", { { 3.135, 6.4, 27.6, Act.HIT - 0.8 }, { 3.26, 11, 24.5, 5 }, { land, 13.4, 15.6, -9.5 }, { 3.53, 13, 11.6, -17.5 }, { 3.66, 12.6, 11.2, -21.5 }, { 3.88, 12, 11.4, -24 }, { 4.14, 12, 11.2, -24.6 }, { 4.42, 12, 13.6, -24.6 }, { 4.65, 12, 16.6, -24.4 }, { 4.84, 12, 15.9, -25 }, { 5.02, 12, 14.8, -29.4 }, { 5.2, 12, 15.7, -30.4 }, { 5.42, 12, 15.8, -30.4 }, { 5.5795, 11.4, 15, -30 } })
	keys("turn", { { 2.5, 16, -14, 0 }, { 2.72, 4, -24, 6 }, { 2.88, 4, -27, 7 }, { 3.05, 24, 14, 6 }, { 3.135, 26, 16, 6 }, { 3.28, 34, 30, 6 }, { 3.5, 42, 20, 2 }, { 3.68, 40, 12, 0 }, { 4.1, 37, 6, 0 }, { 4.42, 20, 2, 0 }, { 4.65, -5, 0, 0 }, { 4.86, -2, 2, 0 }, { 5.03, 12, -5, 0 }, { 5.22, 7, -4, 0 }, { 5.42, 6, -4, 0 }, { 5.5795, 6, -26, 0 } })
	keys("chest", { { 2.55, -4, -6, 0 }, { 2.78, -12, -17, 6 }, { 2.92, -12, -20, 7 }, { 3.055, 18, 22, 8 }, { 3.135, 20, 24, 8 }, { 3.3, 22, 34, 5 }, { 3.56, 20, 20, 0 }, { 3.76, 18, 8, 0 }, { 4.15, 16, 2, 0 }, { 4.48, 6, 0, 0 }, { 4.72, -11, 0, 0 }, { 4.92, -6, 0, 0 }, { 5.06, 8, 0, 0 }, { 5.28, 0, 0, 0 }, { 5.42, -1, -4, 0 }, { 5.5795, 0, -34, 0 } })
	keys("head", { { 2.6, 14, 2, 4 }, { 2.88, 30, 4, 6 }, { 3.05, 32, 4, 0 }, { 3.16, 34, 8, -4 }, { 3.34, 22, 10, -6 }, { 3.6, 4, 2, 0 }, { 4.15, 2, 0, 0 }, { 4.5, 6, 0, 0 }, { 4.74, -8, 8, 0 }, { 5.0, -3, 10, 0 }, { 5.12, 6, 8, 0 }, { 5.36, 0, 6, 0 }, { 5.5795, 10, -112, -4 } })
	-- Правая рука: назад на отрыве, вверх за голову, удар, проводка мимо тела.
	hand(1, 2.2, "b", 15, -7, 7, TRAIL)
	hand(1, fly + 0.05, "b", 17, -1, -8, TRAIL)
	hand(1, 2.46, "c", 23, -3, -5, ASIDE)
	hand(1, 2.57, "c", 21, 8, -5, OPEN)
	hand(1, 2.7, "c", 20, 23, -11, COCK)
	hand(1, 2.86, "c", 14, 29, -10, COCK)
	hand(1, 2.97, "c", 15, 23, -13, COCK)
	hand(1, 3.05, "h", 0, 0, 0, SLAP, true)
	hand(1, 3.135, "h", 0, 0, 0, SLAP)
	hand(1, 3.2, "h", -1, -1.5, -10, SLAP)
	hand(1, 3.36, "b", 1, 0, -25, ACROSS)
	hand(1, 3.56, "b", -10, -2, -18, ACROSS)
	hand(1, 3.8, "b", -2, -2, -17, ACROSS)
	hand(1, 4.15, "b", 12, 2, -13, SIDE)
	hand(1, 4.45, "c", 21, -5, -10, SIDE)
	hand(1, 4.7, "c", 29, 13, -2, OPEN)
	hand(1, 4.95, "c", 29, 10, -4, OPEN)
	hand(1, 5.08, "c", 27, 6, -11, OPEN)
	hand(1, 5.3, "c", 29, 10, -6, OPEN)
	hand(1, 5.5795, "c", 24, -8, -6, OPEN)
	hand(-1, 2.24, "b", 15, -7, 7, TRAIL)
	hand(-1, fly + 0.07, "b", 17, -1, -10, TRAIL)
	hand(-1, 2.6, "c", 24, -4, -8, LEAD)
	hand(-1, 2.86, "c", 23, -8, -12, LEAD)
	hand(-1, 3.07, "c", 21, -10, 2, HANG)
	hand(-1, 3.4, "b", 18, -2, -14, REACH)
	hand(-1, 3.58, "g", 21, 0, -36, FLAT, true)
	hand(-1, 4.07, "g", 21, 0, -36, FLAT)
	hand(-1, 4.17, "g", 21, 2.4, -36, OFF)
	hand(-1, 4.45, "c", 21, -7, -10, SIDE)
	hand(-1, 4.76, "c", 29, 14, -2, OPEN)
	hand(-1, 4.98, "c", 29, 11, -4, OPEN)
	hand(-1, 5.1, "c", 27, 9, -11, OPEN)
	hand(-1, 5.32, "c", 29, 12, -6, OPEN)
	hand(-1, 5.5795, "c", 25, -2, -6, OPEN)
	step(3.58, 21, -36, 0.7, true)
	for side = -1, 1, 2 do
		foot(side, 2.43, "b", 7, -13.5, 7, 66)
		foot(side, 2.68, "b", 9, -10, 1, 34, 16)
	end
	foot(-1, 2.98, "b", 8.5, -11, -5, 6, 12)
	foot(-1, land, "g", 20.5, 0, -17, 0, 14, true)
	foot(-1, 4.84, "g", 20.5, 0, -17, 0, 14)
	foot(-1, 4.88, "g", 20.5, 0.2, -17, 26, 14)
	foot(-1, 4.96, "g", 20.5, 6, -30, 6, 12)
	foot(-1, 5.021, "g", 20, 0, -37, 0, 12, true)
	foot(-1, 5.5795, "g", 20, 0, -37, 0, 12)
	foot(1, 2.98, "b", 8.5, -8.5, 3, 24, 12)
	foot(1, land, "b", 8, -9.5, -5, 0, 12)
	foot(1, 3.52, "g", 4.5, 0, -28, 0, 10, true)
	foot(1, 5.44, "g", 4.5, 0, -28, 0, 10)
	foot(1, 5.5, "g", 4, 1.5, -27, 14, 24)
	foot(1, 5.5795, "g", 2, 2, -24, 8, 60)
	step(land, 20.5, -17, 1.6)
	step(3.52, 4.5, -28, 1.6)
	step(5.021, 20, -37, 1.1)

	-- Склейка. Присел у саней сбоку: лицо сверху к игроку, потом ладонь на задок и толчок.
	local yaw = -150
	local fx, fz = math.sin(rad(yaw)), -math.cos(rad(yaw)) -- куда он смотрит, вбок и по трассе
	local hx, hz = 15, -25
	local function spot(right: number, ahead: number): (number, number)
		return hx + fz * right + fx * ahead, hz - fx * right + fz * ahead
	end
	local C = 5.58
	keys("hips", { { C, hx + 1, 12, hz - 1 }, { 5.74, hx, 10.9, hz }, { 6.05, hx, 11.2, hz }, { 6.2, hx, 11.1, hz }, { 6.42, hx + 1.4, 10.8, hz - 3.4 }, { 6.6, hx - 1.4, 11.6, hz + 3.6 }, { 6.72, hx - 2, 12.4, hz + 5 }, { 7.0, hx - 1, 13.6, hz + 3.6 }, { 7.7, hx - 1, 16.1, hz + 3 }, { 9.2, hx - 1, 16, hz + 3 } })
	keys("turn", { { C, 26, yaw - 4, 0 }, { 5.76, 32, yaw, 0 }, { 6.2, 31, yaw, 0 }, { 6.44, 27, yaw + 12, 0 }, { 6.6, 38, yaw - 14, 0 }, { 6.73, 35, yaw - 18, 0 }, { 7.0, 14, yaw - 8, 0 }, { 7.7, 2, yaw - 8, 0 }, { 9.2, 2, yaw - 8, 0 } })
	keys("chest", { { C, 12, 8, 0 }, { 5.8, 20, 4, 0 }, { 5.98, 15, 2, 0 }, { 6.2, 19, 0, 0 }, { 6.46, 16, 12, 0 }, { 6.62, 24, -22, 0 }, { 6.77, 21, -24, 0 }, { 7.05, 1, -4, 0 }, { 7.4, -3, 0, 0 }, { 9.2, -2, 0, 0 } })
	keys("head", { { C, 24, yaw + 26, 6 }, { 5.8, 30, yaw + 24, 9 }, { 6.05, 27, yaw + 22, 5 }, { 6.25, 30, yaw + 10, 0 }, { 6.46, 26, yaw + 6, 0 }, { 6.64, 22, yaw - 8, 0 }, { 6.84, 14, yaw + 6, 0 }, { 7.1, 4, yaw + 16, 4 }, { 9.2, 3, yaw - 6, 4 } })
	local rx, rz = spot(8.5, 3)
	local lx, lz = spot(-9, -1)
	local kx, kz = spot(16, 17)
	foot(1, C, "g", rx, 0, rz, 0, -yaw + 10)
	foot(1, 9.2, "g", rx, 0, rz, 0, -yaw + 10)
	foot(-1, C, "g", lx, 0, lz, 0, yaw + 12)
	foot(-1, 9.2, "g", lx, 0, lz, 0, yaw + 12)
	-- Правая держит вес на земле, потом машет.
	local lean = CFrame.Angles(0, rad(yaw), 0)
	local flat = { lean:VectorToWorldSpace(FLAT[1]), FLAT[2] }
	local off = { lean:VectorToWorldSpace(OFF[1]), lean:VectorToWorldSpace(OFF[2]) }
	hand(1, C, "g", kx, 0, kz, flat)
	hand(1, 6.66, "g", kx, 0, kz, flat)
	hand(1, 6.76, "g", kx, 2.4, kz, off)
	hand(1, 7.08, "c", 19, -4, -9, SIDE)
	hand(1, 7.5, "b", 15, -5, -4, SIDE)
	hand(1, 9.2, "b", 15, -5, -4, SIDE)
	-- Левая: поправила сани двумя пальцами, легла на задок, толкнула и пошла следом.
	hand(-1, C, "b", 14, -2, -15, HANG)
	hand(-1, 5.78, "g", 1.5, 10.8, -11, PUSH)
	hand(-1, 5.92, "g", 1.5, 10, -10.4, PUSH)
	hand(-1, 6.06, "g", 1.6, 11, -11, PUSH)
	hand(-1, 6.2, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.3, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.44, "g", 0.6, 8.5, -9.4, PUSH)
	hand(-1, 6.6, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.72, "g", 0.4, 10, 3, PUSH)
	-- Толкнувшая рука не опускается, а сразу поднимается и машет: камера уходит за санями и застаёт только первый взмах.
	for i = 0, 7 do
		hand(-1, 6.88 + i * 0.22, "c", if i % 2 == 0 then 22 else 14, if i % 2 == 0 then 8 else 10, -13, WAVE)
	end

	-- Лицо: грозное до удара, на вставании хмурое, при виде саней добреет.
	keys("brow", { { 0, 24 }, { 2.4, 24 }, { 2.8, 26 }, { 3.4, 26 }, { 4.6, 22 }, { 5.02, 26 }, { 5.45, 14 }, { 5.62, 2 }, { 5.9, -10 }, { 6.4, -6 }, { 6.6, 4 }, { 7, -10 }, { 9, -10 } })
	keys("lip", { { 0, 28 }, { 2.7, 28 }, { 3.0, 30 }, { 3.6, 22 }, { 4.7, 26 }, { 5.4, 12 }, { 5.62, 0 }, { 5.92, -12 }, { 6.5, -8 }, { 7, -12 }, { 9, -12 } })
	keys("low", { { 0, 6 }, { 5.4, 8 }, { 5.6, 8 }, { 5.94, 24 }, { 6.5, 14 }, { 7, 24 }, { 9, 24 } })
	keys("lid", { { 0, 6 }, { 2.8, 13 }, { 3.4, 13 }, { 5.4, 10 }, { 5.6, 4 }, { 5.8, 4 }, { 5.84, 40 }, { 5.92, 6 }, { 7, 8 }, { 9, 8 } })
	keys("jaw", { { 0, 6 }, { 2.4, 8 }, { 2.9, 22 }, { 3.1, 26 }, { 3.5, 8 }, { 4.1, 4 }, { 4.62, 14 }, { 4.9, 24 }, { 5.2, 20 }, { 5.44, 4 }, { 5.76, 3 }, { 5.86, 13 }, { 6.02, 8 }, { 6.3, 4 }, { 6.6, 12 }, { 7, 7 }, { 9, 7 } })
	-- Сгиб пальцев: правая, левая.
	keys("curl", { { 0, 6, 6 }, { 2.3, 20, 20 }, { 2.8, -6, 0 }, { 3.05, 4, 24 }, { 3.5, 26, 6 }, { 4.3, 24, 20 }, { 4.7, -4, -4 }, { 5.4, -2, -2 }, { 5.5795, 10, 10 }, { C, 6, 34 }, { 5.76, 6, 30 }, { 5.92, 6, 44 }, { 6.08, 6, 20 }, { 6.2, 6, 4 }, { 6.6, 6, 2 }, { 6.75, 20, 4 }, { 6.95, 20, -4 }, { 9, 20, -4 } })
	bo.tracks, bo.limbs = tr, arms
end

-- Место кисти или стопы: соседние ключи переводятся в мир из своего пространства, кривая идёт уже там. Поэтому рука, лежащая на земле, не едет за телом.
local function grip(bo: Act, keys: { Grip }, t: number, heading: CFrame, chest: CFrame, road: number): CFrame
	local stage = bo.stage :: Stage
	local function flat(k: any): Puppet.Key?
		if not k then
			return nil
		end
		if k.world then
			return k.world
		end
		local base = if k[2] == "g" then stage.at(k[3].X, k[3].Y, k[3].Z) * CFrame.Angles(0, math.pi, 0) elseif k[2] == "b" then heading elseif k[2] == "c" then chest else (stage.at(0, 0, 0) * CFrame.Angles(0, math.pi, 0)).Rotation + stage.hit
		local p = if k[2] == "g" then base.Position else base * k[3]
		local a, b = base:VectorToWorldSpace(k[4]), base:VectorToWorldSpace(k[5])
		local down = -k[4].Unit.Y
		if k[2] == "g" and down > 0.01 and down < 0.99 then -- носок остаётся на месте, поднимается пятка
			p += (base:VectorToWorldSpace((k[4] * V(1, 0, 1)).Unit) - a.Unit) * k.tip
		end
		local out: any = { k[1], p.X, p.Y, p.Z, a.X, a.Y, a.Z, b.X, b.Y, b.Z, snap = k.snap, tip = k.tip }
		if k[2] == "g" then
			k.world = out
		end
		return out
	end
	local n = #keys
	local i = if t <= keys[1][1] then 1 elseif t >= keys[n][1] then n - 1 else Puppet.find(keys, t)
	local a, b, c, d = flat(keys[i - 1]), flat(keys[i]), flat(keys[i + 1]), flat(keys[i + 2])
	t = math.clamp(t, keys[1][1], keys[n][1])
	local v = {}
	for k = 2, 10 do
		v[k] = Puppet.curve(t, a, b :: any, c :: any, d, k)
	end
	-- Кончики пальцев под дорогу не уходят, где бы ни была рука.
	local raw, tip = V(v[5], v[6], v[7]), (b :: any).tip
	local toe = raw.Unit
	local p = V(v[2], v[3], v[4]) + (raw - toe) * tip -- между ключами ровно едет кончик, а не середина ладони
	return Puppet.palm(toe, V(v[8], v[9], v[10])) + p + V(0, math.max(0, road - p.Y - math.min(0, toe.Y) * tip), 0)
end

local function euler(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAnglesYXZ(-rad(x), rad(y), rad(z))
end

-- t: время движения.
function Act.step(bo: Act, t: number, dt: number)
	local d, tr, stage = bo.doll, bo.tracks, bo.stage :: Stage
	local at, put = Puppet.at, Puppet.put
	local _, high = at(tr.hips, t)
	local base = stage.at(at(tr.hips, t)) * CFrame.Angles(0, math.pi, 0)
	local pitch, yaw, roll = at(tr.turn, t)
	local road = base.Position.Y - high
	local heading = base * CFrame.Angles(0, rad(yaw), 0)
	Puppet.start(d, base * euler(pitch, yaw, roll), dt)
	local chest = put(d, "Chest", euler(at(tr.chest, t)))
	-- Голова держит взгляд сама, шея берёт на себя часть поворота.
	local look = chest.Rotation:Inverse() * base.Rotation * euler(at(tr.head, t))
	local neck = CFrame.identity:Lerp(look, 0.42)
	put(d, "Neck", neck)
	put(d, "Head", neck:Inverse() * look)
	for name, side in SIDES do
		local palm = grip(bo, bo.limbs["Arm" .. name], t, heading, chest, road)
		Puppet.reach(d, "Arm" .. name, palm * CFrame.new(-HAND * V(side, 1, 1)), chest:VectorToWorldSpace(V(0.75 * side, if t > stage.clock(5.58) and side < 0 then 0 else -0.4, 0.6)), 3.5)
		-- Стопа задана носком и подъёмом, а Puppet.palm ждёт «вниз» и «вперёд».
		local ball = grip(bo, bo.limbs["Leg" .. name], t, heading, chest, road)
		local toe, up = -ball.UpVector, ball.LookVector
		ball = Puppet.palm(-up, toe) + ball.Position
		Puppet.reach(d, "Leg" .. name, ball * CFrame.new(-FOOT * V(side, 1, 1)), heading:VectorToWorldSpace(V(0.4 * side, 0, -1)), 0)
	end
	-- Снег лежит на плече сверху: с опущенной рукой он едет вместе, с поднятой почти остаётся на месте.
	local level = base.Rotation * euler(pitch * 0.3, yaw, 0)
	for name in SIDES do
		local arm = d.at["Arm" .. name .. "1"]
		local off = CFrame.new((d.rig.nodes :: any)[d.rig.index["Snow" .. name]].offset.Position)
		local down = -(d.at["Arm" .. name .. "2"].Position - arm.Position).Unit.Y
		put(d, "Snow" .. name, off:Inverse() * (arm.Rotation:Inverse() * level:Lerp(arm.Rotation, 0.5 + 0.35 * down)) * off)
	end
	local right, left = at(tr.curl, t)
	for name in SIDES do
		local curl = if name == "R" then right else left
		-- На земле ладонь плоская: пальцы разгибаются тем сильнее, чем ближе она к дороге.
		local palm = d.at["Arm" .. name .. "3"]
		local spot = base:PointToObjectSpace(palm * HAND)
		local low = math.clamp((10 - spot.Y - high) / 4, 0, 1)
		curl += (math.min(curl, -8) - curl) * low
		local flat = math.clamp((-base:VectorToObjectSpace(palm.LookVector).Y - 0.25) / 0.35, 0, 1) * math.clamp((10 - spot.Y - high) / 4, 0, 1)
		put(d, "Fingers" .. name, CFrame.Angles(rad(curl + (-30 - curl) * flat), 0, 0))
		put(d, "Fingers" .. name .. "2", CFrame.Angles(rad(curl * 1.2 + (-20 - curl * 1.2) * flat), 0, 0))
		put(d, "Thumb" .. name, CFrame.Angles(rad(curl * 0.5 + (-38 - curl * 0.5) * flat), 0, 0))
	end
	local jaw, brow, lip, low, lid = at(tr.jaw, t), at(tr.brow, t), at(tr.lip, t), at(tr.low, t), at(tr.lid, t)
	put(d, "Jaw", CFrame.Angles(-rad(jaw), 0, 0))
	for name, side in SIDES do
		put(d, "Brow" .. name, CFrame.Angles(-rad(math.max(0, brow) * 0.4), 0, rad(brow * side)))
		put(d, "Lip" .. name, CFrame.Angles(0, 0, -rad(lip * side)))
		put(d, "Low" .. name, CFrame.Angles(rad(low), 0, 0))
		put(d, "Lid" .. name, CFrame.Angles(-rad(lid), 0, 0))
	end
	Puppet.finish(d, dt)
end

return Act
