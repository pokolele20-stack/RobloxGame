--!strict
-- Большой Бо в сцене спасения: все его позы по ключам. Время ключей настоящее, секунды сцены; места в studs от саней:
-- x вбок, y вверх, вперёд по трассе. Бо бежит навстречу саням, поэтому его правая рука это минус x, а камера стоит со стороны плюса.
-- Углы в градусах: наклон вперёд, поворот влево, завал. Таз начинает раньше груди, грудь раньше плеча, ладонь последней.
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)
local Ways = require(script.Parent.BoWays)

local Act = {
	HIT = 17, -- где таз в миг удара: дальше от хранителя на длину руки
	CUT = 5.42, -- склейка: дальше Бо сидит у саней
}
local V = Vector3.new
local SIDES: { [string]: number } = { L = -1, R = 1 }
local rad = math.rad

-- Сцена: как поставить точку на трассе, как настоящее время переводится во время движения, и где что стоит.
export type Stage = {
	at: (number, number, number) -> CFrame, clock: (number) -> number,
	m: number, m2: number, -- 1 или -1: сцена зеркальна по обочинам, m до склейки у саней, m2 после. Ключи и камеры пишутся для 1
	from: number, run: number, -- где таз в миг отрыва перед перелётом и как быстро он бежит, studs/с
	spot: Vector3, -- где у хранителя место касания, когда сцена началась: вбок, вверх, вперёд от саней
	hit: Vector3, turn: CFrame, -- оно же в мире: сцена двигает его вместе с телом, пока ладонь держит
	way: string, stand: string, mend: string, -- приём (BoWays), как он встаёт против хранителя и как поправляет сани
}
type Grip = { any } -- { время, пространство, x, y, z, пальцы или носок, ладонь или подъём, snap }
export type Act = { doll: Puppet.Doll, tracks: { [string]: Puppet.Track }, limbs: { [string]: { Grip } }, stage: Stage?, steps: { { any } }, stern: number, happy: number }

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
local FOLD = { V(-0.8, 0.5, -0.3), V(-0.3, 0, 1) } -- согнута перед грудью, ладонью к себе
local GRAB = { V(-0.1, -0.55, -0.8), V(0, -0.8, 0.55) } -- берёт сверху
local HAUL = { V(-0.2, 0.9, -0.4), V(0, -0.4, -0.9) } -- держит над головой
local LIFT = { V(-0.45, 0.05, -0.9), V(-0.5, 0.75, -0.3) } -- разворачивается ладонью вверх
local SCOOP = { V(-0.5, 0.15, -0.85), V(-0.1, 1, 0.2) } -- ладонью вверх, под тело
local PUSH = { V(-0.6, 0.8, 0.1), V(0, 0, 1) } -- на задке саней: пальцы вверх и наискось, ладонь вперёд по трассе

local SOFT: { [string]: { any } } = { -- конец, Гц, затухание, предел, доля инерции
	Beard = { V(0, -1.9, 0.6), 1.5, 0.3, 26, 0.32 },
	Mane = { V(0, -2.6, 1.6), 1.7, 0.35, 12, 0.22 },
	Belly = { V(0, -1, -3.2), 2.1, 0.3, 5, 0.12 },
	CapeL = { V(-0.6, -4, 0.8), 1.5, 0.32, 16, 0.25 },
	CapeR = { V(0.6, -4, 0.8), 1.5, 0.32, 16, 0.25 },
}

function Act.new(rig: Rig.Rig): Act
	return { doll = Puppet.new(rig, SOFT, { "ArmL", "ArmR", "LegL", "LegR" }), tracks = {}, limbs = {}, stage = nil, steps = {}, stern = 1, happy = 0 }
end

-- Наклон носка вниз и разворот стопы наружу -> направления носка и подъёма.
local function sole(down: number, out: number): { Vector3 }
	local c = CFrame.fromEulerAnglesYXZ(-rad(down), -rad(out), 0)
	return { c.LookVector, c.UpVector }
end

-- Направления кисти и заготовки ключей для приёмов (BoWays).
local AIM = { FLAT = FLAT, OFF = OFF, TRAIL = TRAIL, SWING = SWING, REACH = REACH, HANG = HANG, SIDE = SIDE, COCK = COCK, SLAP = SLAP, ACROSS = ACROSS, OPEN = OPEN, ASIDE = ASIDE, LEAD = LEAD, WAVE = WAVE, PUSH = PUSH, FOLD = FOLD, GRAB = GRAB, HAUL = HAUL, SCOOP = SCOOP, LIFT = LIFT }
export type Kit = {
	s: Stage, aim: { [string]: { Vector3 } }, T: (number) -> number, tracks: { [string]: Puppet.Track },
	key: (string, number, ...number) -> (), keys: (string, { { number } }) -> (),
	hand: (number, number, string, number, number, number, { Vector3 }, boolean?) -> (),
	foot: (number, number, string, number, number, number, number, number?, boolean?) -> (),
	step: (number, number, number, number, boolean?) -> (),
	bound: (number, number, (number) -> number, (number) -> number, number?) -> (),
	leap: (number, Vector3, number?) -> (), stance: (number, number) -> (),
	cut: (number, string?) -> (), -- выбрасывает ключи после этого мига, все или только рук: скачка обрывается ударом
}
local G = 330 -- падение в перелёте

local function kit(bo: Act, s: Stage): Kit
	local T = s.clock
	local tr: { [string]: Puppet.Track } = { hips = {}, turn = {}, chest = {}, head = {}, stern = {}, happy = {}, lid = {}, eye = {}, jaw = {}, curl = {} }
	local arms: { [string]: { Grip } } = { ArmL = {}, ArmR = {}, LegL = {}, LegR = {} }
	bo.tracks, bo.limbs, bo.steps = tr, arms, {}
	-- Зеркало: вбок, повороты и завалы меняют знак, руки и ноги меняются местами.
	local function key(name: string, t: number, ...: number)
		local m = if t < Act.CUT then s.m else s.m2
		local a, b, c = ...
		if name == "hips" then
			a *= m
		elseif name == "turn" or name == "chest" or name == "head" then
			b, c = (b or 0) * m, (c or 0) * m
		elseif name == "eye" then
			a *= m
		elseif name == "curl" and m < 0 then
			a, b = b, a
		end
		table.insert(tr[name], { T(t), a, b, c })
	end
	local function keys(name: string, list: { { number } })
		for _, k in list do
			key(name, table.unpack(k))
		end
	end
	-- side: 1 правая, -1 левая. where: "g" место на трассе, "b" от таза, "c" от груди, "h" от точки удара.
	local function limb(name: string, side: number, t: number, where: string, x: number, y: number, z: number, aim: { Vector3 }, snap: boolean?)
		local m = if t < Act.CUT then s.m else s.m2
		side *= m
		local flip = V(side, 1, 1)
		local k: any = { T(t), where, if where == "g" then V(x * m, y, z) else V(x * side, y, z), aim[1] * flip, aim[2] * flip }
		k.snap = snap
		k.tip = TIP[name]
		local list = arms[name .. (if side > 0 then "R" else "L")]
		if snap and where == "g" then -- на землю приходит сверху, а не скользя
			local near = table.clone(k)
			near[1], near[3], near.snap = T(t - 0.035), k[3] + V(0, 3.5, 0), nil
			table.insert(list, near)
		end
		table.insert(list, k)
	end
	local function hand(side: number, t: number, where: string, x: number, y: number, z: number, aim: { Vector3 }, snap: boolean?)
		limb("Arm", side, t, where, x, y, z, aim, snap)
	end
	local function foot(side: number, t: number, where: string, x: number, y: number, z: number, down: number, out: number?, snap: boolean?)
		limb("Leg", side, t, where, x, y, z, sole(down, out or 8), snap)
	end
	-- Касание земли: отсюда снег, след и тряска.
	local function step(t: number, x: number, z: number, power: number, palm: boolean?)
		table.insert(bo.steps, { t, x * (if t < Act.CUT then s.m else s.m2), z, power, palm == true })
	end

	-- Одна скачка с доли b. lead: какая ладонь падает первой. run и lane: где таз по трассе и вбок, soon меньше 1: ступни встают раньше.
	local function bound(b: number, lead: number, run: (number) -> number, lane: (number) -> number, soon: number?)
		for _, k in { { 0, 15.6 }, { 0.09, 13.8 }, { 0.22, 13.3 }, { 0.395, 12.4 }, { 0.48, 10.8 }, { 0.6, 15 }, { 0.7, 17.6 } } do
			key("hips", b + k[1], lane(b + k[1]) + 1.2 * lead * math.cos(k[1] / 0.79 * 6.28), k[2], run(b + k[1]))
		end
		local function yaw(t: number): number -- смотрит туда, куда бежит
			return math.deg(math.atan2(lane(t + 0.05) - lane(t - 0.05), run(t - 0.05) - run(t + 0.05)))
		end
		local list: { any } = { { 0, 50, 5, 4 }, { 0.1, 46, 2, 2 }, { 0.25, 35, -4, -3 }, { 0.4, 23, -5, -3 }, { 0.48, 26, -2, 0 }, { 0.6, 38, 3, 2 }, { 0.7, 47, 5, 4 } }
		for _, k in list do
			key("turn", b + k[1], k[2], k[3] * lead + yaw(b + k[1]), k[4] * lead)
		end
		keys("chest", { { b + 0.02, 24, 6 * lead, 3 * lead }, { b + 0.12, 13, 2 * lead, 0 }, { b + 0.28, 14, -5 * lead, -3 * lead }, { b + 0.44, 17, -6 * lead, -2 * lead }, { b + 0.62, 20, 3 * lead, 2 * lead }, { b + 0.74, 27, 7 * lead, 4 * lead } })
		keys("head", { { b + 0.03, 10, 0, 2 * lead }, { b + 0.14, -3, 2 * lead, 0 }, { b + 0.36, 1, 0, -2 * lead }, { b + 0.52, 9, -2 * lead, 0 }, { b + 0.7, 1, 0, 2 * lead } })
		for side = -1, 1, 2 do
			local d = if side == lead then 0 else 0.045
			local x = lane(b + d) - 9.5 * side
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
			x, z = lane(b + d) - 8 * side, run(b + d) - 13
			foot(side, b + d, "g", x, 0, z, 0, 8, true)
			foot(side, b + d + 0.1, "g", x, 0, z, 0)
			foot(side, b + d + 0.2, "g", x, 0.2, z, 52)
			local k = soon or 1
			foot(side, b + d + 0.28, "b", 7, -9, 14, 70)
			foot(side, b + d + 0.44 * k, "b", 7.5, -10, 6, 40)
			foot(side, b + d + 0.64 * k, "b", 8, -9, -13, -8)
			step(b + d, x, z, if side == lead then 0.8 else 0)
		end
	end

	-- Последние ладони, присед и перелёт через упряжку. at: миг, к которому таз приходит в точку to по дуге броска. bend: меньше 2, если вбок уходит раньше.
	local function leap(at: number, to: Vector3, bend: number?)
		local function run(t: number): number
			return s.from + 21 + s.run * (2.05 - t)
		end
		local gather, fly = s.from + 21, 2.33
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
			foot(side, fly, "g", -8.5 * side, 0.5, z, 48, 14)
			step(2.05, -8.5 * side, z, if side == 1 then 0.9 else 0)
			step(fly, -8.5 * side, z, if side == 1 then 0.6 else 0)
		end
		local a0, a1 = T(fly), T(at)
		local up = (to.Y - 17.5) / (a1 - a0) + G * (a1 - a0) / 2
		for i = 0, 5 do
			local u = i / 5
			local a = a0 + (a1 - a0) * u
			table.insert(tr.hips, { a, to.X * u ^ (bend or 2) * s.m, 17.5 + up * (a - a0) - G / 2 * (a - a0) ^ 2, s.from + (to.Z - s.from) * u })
		end
	end

	-- Встал между хранителем и санями и прогнал его: шагнул и рявкнул (stomp), упёрся ладонями и зарычал в морду (roar) или молча отодвинул воздух ладонью (hush).
	-- x, z: насколько это место сдвинуто от того, где он встаёт после шлепка.
	local function stance(x: number, z: number)
		local C, how = Act.CUT - 5e-4, s.stand
		keys("hips", { { 4.42, 12 + x, 13.6, -24.6 + z }, { 4.63, 12 + x, 16.6, -24.4 + z } })
		keys("turn", { { 4.42, 20, 2, 0 }, { 4.63, -4, 0, 0 } })
		keys("chest", { { 4.48, 6, 0, 0 }, { 4.65, -11, 0, 0 } })
		keys("head", { { 4.5, 6, 0, 0 }, { 4.66, -4, 4, 0 } })
		keys("jaw", { { 4.62, 6 } })
		foot(1, C, "g", 4.5 + x, 0, -28 + z, 0, 10)
		if how == "stomp" then
			foot(-1, 4.8, "g", 20.5 + x, 0, -17 + z, 0, 14)
			foot(-1, 4.85, "g", 20.5 + x, 0.2, -17 + z, 26, 14)
			foot(-1, 4.94, "g", 20.5 + x, 10, -29 + z, 4, 12)
			foot(-1, 5.02, "g", 20 + x, 0, -37 + z, 0, 12, true)
			foot(-1, C, "g", 20 + x, 0, -37 + z, 0, 12)
			step(5.02, 20 + x, -37 + z, 1.3)
			keys("hips", { { 4.82, 12 + x, 17.2, -23.9 + z }, { 4.92, 12 + x, 16.4, -26 + z }, { 5.02, 12 + x, 14.2, -30 + z }, { 5.17, 12 + x, 15.6, -31.2 + z }, { C, 12 + x, 15.4, -31 + z } })
			keys("turn", { { 4.82, -8, 2, 0 }, { 4.92, -3, 3, 0 }, { 5.03, 15, -5, 0 }, { 5.2, 9, -4, 0 }, { C, 7, -4, 0 } })
			keys("chest", { { 4.84, -16, 0, 0 }, { 4.95, -8, 0, 0 }, { 5.06, 12, 0, 0 }, { 5.24, 4, 0, 0 }, { C, 0, 0, 0 } })
			keys("head", { { 4.84, -12, 6, 0 }, { 4.97, -2, 6, 0 }, { 5.07, 14, 4, 0 }, { 5.28, 9, 4, 0 }, { C, 6, 4, 0 } })
			keys("jaw", { { 4.86, 12 }, { 5.05, 34 }, { 5.24, 28 } })
		else
			foot(-1, C, "g", 20.5 + x, 0, -17 + z, 0, 14)
		end
		if how == "roar" then
			keys("hips", { { 4.8, 12 + x, 17, -24 + z }, { 4.9, 12 + x, 14.6, -26 + z }, { 5, 12 + x, 11.4, -28 + z }, { 5.16, 12 + x, 12, -29 + z }, { C, 12 + x, 11.8, -29 + z } })
			keys("turn", { { 4.8, -4, 0, 0 }, { 4.9, 22, 0, 0 }, { 5, 44, 0, 0 }, { 5.16, 39, 0, 0 }, { C, 40, 0, 0 } })
			keys("chest", { { 4.82, -14, 0, 0 }, { 4.93, 2, 0, 0 }, { 5.03, 18, 0, 0 }, { 5.2, 10, 0, 0 }, { C, 11, 0, 0 } })
			keys("head", { { 4.82, -10, 0, 0 }, { 4.95, 4, 0, 0 }, { 5.08, 0, 0, -3 }, { 5.18, -3, 5, 3 }, { 5.28, -2, -4, -3 }, { C, 0, 0, 0 } }) -- рычит и мотает мордой
			keys("jaw", { { 4.9, 10 }, { 5.08, 36 }, { 5.3, 30 } })
		elseif how == "hush" then
			keys("hips", { { 4.84, 12 + x, 17, -24.2 + z }, { 5.08, 12 + x, 16.2, -26.4 + z }, { C, 12 + x, 15.8, -27.4 + z } })
			keys("turn", { { 4.84, -3, -8, 0 }, { 5.08, 9, 14, 0 }, { C, 10, 16, 0 } })
			keys("chest", { { 4.86, -6, -14, 0 }, { 5.1, 6, 14, 0 }, { C, 7, 16, 0 } })
			keys("head", { { 4.86, 0, 0, 0 }, { 5.1, 9, 0, 0 }, { C, 11, 0, 0 } })
			keys("jaw", { { 5.2, 4 } })
		end
		for side = -1, 1, 2 do
			local d = if side == 1 then 0 else 0.03
			hand(side, 4.45 + d, "c", 24, -4, -12, OPEN)
			if how == "hush" then
				if side == 1 then -- ладонь к груди и медленно вперёд: стой
					hand(1, 4.68, "c", 22, 6, -10, OPEN)
					hand(1, 4.86, "c", 14, 5, -15, WAVE)
					hand(1, 5.1, "c", 11, 8, -26, WAVE)
					hand(1, C, "c", 10, 9, -28, WAVE)
				else
					hand(-1, 4.75, "b", 18, -3, -7, LEAD)
					hand(-1, C, "b", 19, -3, -5, LEAD)
				end
				continue
			end
			hand(side, 4.68 + d, "c", 28, 11, -4, OPEN)
			hand(side, 4.86 + d, "c", 28, 16, 0, OPEN)
			if how == "roar" then
				local px, pz = 12 + x - 11 * side, -49 + z
				hand(side, 5 + d / 2, "g", px, 0, pz, FLAT, true)
				hand(side, C, "g", px, 0, pz, FLAT)
				step(5 + d / 2, px, pz, if side == 1 then 1.2 else 0, true)
			else
				hand(side, 4.98 + d / 2, "c", 28, 14, -6, OPEN)
				hand(side, 5.06 + d / 2, "c", 25, 8, -18, OPEN)
				hand(side, 5.2 + d, "c", 27, 7, -14, OPEN)
				hand(side, C, "c", 27, 3, -12, OPEN)
			end
		end
	end
	local function cut(t: number, only: string?)
		for _, list in { tr, arms } :: { { [string]: { any } } } do
			for name, track in list do
				while (not only or string.sub(name, 1, 3) == only) and name ~= "stern" and name ~= "happy" and name ~= "lid" and #track > 0 and track[#track][1] > T(t) do
					table.remove(track)
				end
			end
		end
	end
	return { s = s, cut = cut, aim = AIM, T = T, tracks = tr, key = key, keys = keys, hand = hand, foot = foot, step = step, bound = bound, leap = leap, stance = stance }
end

-- Склейка. Присел у саней сбоку: ещё хмурый, увидел игрока и подобрел, ладонь на задок и толчок.
local function sled(k: Kit)
	local keys, hand, foot = k.keys, k.hand, k.foot
	local yaw = -150
	local fx, fz = math.sin(rad(yaw)), -math.cos(rad(yaw)) -- куда он смотрит, вбок и по трассе
	local hx, hz = 15, -25
	local function spot(right: number, ahead: number): (number, number)
		return hx + fz * right + fx * ahead, hz - fx * right + fz * ahead
	end
	local C = Act.CUT
	keys("hips", { { C, hx, 11.9, hz - 0.4 }, { 5.74, hx, 11.9, hz }, { 5.86, hx, 12.2, hz }, { 6.04, hx, 11.1, hz }, { 6.2, hx, 11, hz }, { 6.44, hx + 2.4, 9.4, hz - 6 }, { 6.6, hx - 1.3, 11.6, hz + 4 }, { 6.72, hx - 3, 12.6, hz + 6.4 }, { 7.0, hx - 2, 13.6, hz + 5 }, { 7.7, hx - 1, 16.1, hz + 3 }, { 9.2, hx - 1, 16, hz + 3 } })
	keys("turn", { { C, 29, yaw + 3, 0 }, { 5.76, 31, yaw, 0 }, { 6.2, 31, yaw, 0 }, { 6.44, 25, yaw + 20, 0 }, { 6.6, 40, yaw - 14, 0 }, { 6.73, 37, yaw - 18, 0 }, { 7.0, 14, yaw - 8, 0 }, { 7.7, 2, yaw - 8, 0 }, { 9.2, 2, yaw - 8, 0 } })
	keys("chest", { { C, 12, 10, 0 }, { 5.62, 12, 9, 0 }, { 5.86, 13, 4, 0 }, { 6.04, 17, 2, 0 }, { 6.2, 18, 0, 0 }, { 6.46, 14, 14, 0 }, { 6.63, 17, -22, 0 }, { 6.78, 22, -24, 0 }, { 7.05, 1, -4, 0 }, { 7.4, -3, 0, 0 }, { 9.2, -2, 0, 0 } })
	keys("head", { { C, 14, yaw + 52, 2 }, { 5.62, 15, yaw + 51, 2 } })
	keys("head", if k.s.mend == "pat" then { { 5.77, 29, yaw + 24, -6 }, { 5.88, 26, yaw + 24, -10 }, { 6.05, 30, yaw + 20, -7 } } else { { 5.77, 29, yaw + 24, 8 }, { 6.05, 27, yaw + 22, 5 } })
	keys("head", { { 6.25, 30, yaw + 10, 0 }, { 6.46, 26, yaw + 6, 0 }, { 6.64, 22, yaw - 8, 0 }, { 6.84, 14, yaw + 6, 0 }, { 7.1, 4, yaw + 16, 4 }, { 9.2, 3, yaw - 6, 4 } })
	keys("eye", { { 0, 0 }, { 5.57, 0 }, { 5.64, -15 }, { 5.7, -15 }, { 5.79, 0 }, { 9, 0 } }) -- глаза приходят раньше головы
	local rx, rz = spot(8.5, 3)
	local lx, lz = spot(-9, -1)
	local kx, kz = spot(16, 17)
	foot(1, C, "g", rx, 0, rz, 0, -yaw + 10)
	foot(1, 9.2, "g", rx, 0, rz, 0, -yaw + 10)
	foot(-1, C, "g", lx, 0, lz, 0, yaw + 12)
	foot(-1, 6.42, "g", lx, 0, lz, 0, yaw + 12)
	foot(-1, 6.6, "g", lx, 0.2, lz, 30, yaw + 12) -- толкает с носка
	foot(-1, 6.8, "g", lx, 0.2, lz, 26, yaw + 12)
	foot(-1, 7.05, "g", lx, 0, lz, 0, yaw + 12)
	foot(-1, 9.2, "g", lx, 0, lz, 0, yaw + 12)
	-- Правая держит вес на земле, а машет ещё до толчка: через треть секунды после него камера уже смотрит на дорогу.
	local lean = CFrame.Angles(0, rad(yaw), 0)
	local flat = { lean:VectorToWorldSpace(FLAT[1]), FLAT[2] }
	local off = { lean:VectorToWorldSpace(OFF[1]), lean:VectorToWorldSpace(OFF[2]) }
	hand(1, C, "g", kx, 0, kz, flat)
	hand(1, 6.2, "g", kx, 0, kz, flat)
	hand(1, 6.28, "g", kx, 2.4, kz, off)
	hand(1, 6.42, "c", 27, 5, -9, WAVE)
	for i = 0, 12 do -- ладонью к камере, рядом с лицом
		local to = if i % 2 == 0 then 1 else -1
		hand(1, 6.55 + i * 0.14, "g", 9, 29, (if i == 0 then 3 else 12) + 5 * to, { V(0, 1, -0.7 * to), V(1, 0.1, 0) })
	end
	-- Левая: поправила сани, легла на задок, толкнула и пошла следом.
	hand(-1, C, "g", 3, 13, -14, PUSH)
	if k.s.mend == "pat" then -- дважды хлопает по задку, как по холке
		hand(-1, 5.6, "g", 1.5, 11, -12, PUSH)
		hand(-1, 5.7, "g", 2, 17, -13, PUSH)
		hand(-1, 5.8, "g", 1.4, 11.4, -11, PUSH)
		hand(-1, 5.91, "g", 2, 15, -12.5, PUSH)
		hand(-1, 6.01, "g", 1.4, 11.4, -11, PUSH)
		hand(-1, 6.1, "g", 1.4, 11.6, -11, PUSH)
	else
		hand(-1, 5.62, "g", 3, 13, -14, PUSH)
		hand(-1, 5.8, "g", 1.5, 10.6, -11, PUSH)
		hand(-1, 5.92, "g", 1.5, 10, -10.4, PUSH)
		hand(-1, 6.06, "g", 1.6, 11, -11, PUSH)
	end
	hand(-1, 6.2, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.24, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.44, "g", 0.6, 8.5, -11.2, PUSH)
	hand(-1, 6.6, "g", 0.6, 8.5, -8, PUSH)
	hand(-1, 6.72, "g", 0.4, 10, 4, PUSH)
	hand(-1, 6.86, "b", 17, -1, -10, LEAD)
	hand(-1, 7.2, "b", 15, -5, -4, SIDE)
	hand(-1, 9.2, "b", 15, -5, -4, SIDE)
end

function Act.plan(bo: Act, s: Stage)
	bo.stage = s
	local k = kit(bo, s)
	local C = Act.CUT
	k.keys("stern", { { 0, 1 }, { 5.74, 1 }, { 5.92, 0 }, { 9, 0 } })
	k.keys("happy", { { 0, 0 }, { 5.78, 0 }, { 5.98, 1 }, { 6.4, 0.8 }, { 6.6, 0.4 }, { 7, 1 }, { 9, 1 } })
	k.keys("lid", { { 0, 0 }, { 5.68, 0 }, { 5.725, 38 }, { 5.745, 38 }, { 5.8, 0 }, { 7.6, 0 }, { 7.65, 38 }, { 7.67, 38 }, { 7.75, 0 }, { 9, 0 } })
	Ways[s.way].plan(k)
	sled(k)
	k.keys("jaw", { { C - 5e-4, 4 }, { C, 5 }, { 5.74, 4 }, { 5.86, 14 }, { 6.02, 9 }, { 6.3, 5 }, { 6.6, 12 }, { 7, 8 }, { 9, 8 } })
	k.keys("curl", { { C - 5e-4, 0, 0 }, { C, 6, 26 }, { 5.78, 6, 30 }, { 5.92, 6, 42 }, { 6.08, 6, 20 }, { 6.2, 6, 4 }, { 6.45, 6, 2 }, { 6.6, -4, 4 }, { 6.8, -4, 20 }, { 9, 0, 20 } })
	for _, list: { any } in { bo.tracks, bo.limbs } :: { any } do -- части добавляют ключи каждая от себя
		for _, track in list do
			table.sort(track, function(a: any, b: any): boolean
				return a[1] < b[1]
			end)
		end
	end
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
		local base = if k[2] == "g" then stage.at(k[3].X, k[3].Y, k[3].Z) * CFrame.Angles(0, math.pi, 0) elseif k[2] == "b" then heading elseif k[2] == "c" then chest else stage.turn * (stage.at(0, 0, 0) * CFrame.Angles(0, math.pi, 0)).Rotation + stage.hit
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
		Puppet.reach(d, "Arm" .. name, palm * CFrame.new(-HAND * V(side, 1, 1)), chest:VectorToWorldSpace(V(0.75 * side, if t > stage.clock(Act.CUT) and side == -stage.m2 then 0 else -0.4, 0.6)), 3.5)
		-- Стопа задана носком и подъёмом, а Puppet.palm ждёт «вниз» и «вперёд».
		local ball = grip(bo, bo.limbs["Leg" .. name], t, heading, chest, road)
		local toe, up = -ball.UpVector, ball.LookVector
		ball = Puppet.palm(-up, toe) + ball.Position
		Puppet.reach(d, "Leg" .. name, ball * CFrame.new(-FOOT * V(side, 1, 1)), heading:VectorToWorldSpace(V(0.4 * side, 0, -1)), 0)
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
	-- Лицо ставит Bo по этим двум числам: здесь только веки, челюсть и глаза.
	bo.stern, bo.happy = at(tr.stern, t), at(tr.happy, t)
	local lid, eye = at(tr.lid, t), at(tr.eye, t)
	put(d, "Jaw", CFrame.Angles(-rad((at(tr.jaw, t))), 0, 0))
	for name in SIDES do
		put(d, "Lid" .. name, CFrame.Angles(-rad(lid), 0, 0))
		put(d, "Low" .. name, CFrame.Angles(rad(lid * 0.8), 0, 0))
		put(d, "Eye" .. name, CFrame.Angles(0, rad(eye), 0))
	end
	Puppet.finish(d, dt)
end

return Act
