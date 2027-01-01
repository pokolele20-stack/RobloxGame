--!strict
-- Чем и как каждый хранитель кидается: что вырвал, какой частью тела бросает, как получает в морду. Порядок и полёт ведёт PanRock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Foe = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Foe"))
local Rig = require(script.Parent.Rig)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local ease, gate = Kit.ease, Kit.gate
local hex = Color3.fromHex

local THROW = -Foe.FLY -- отпустил
local Ways = {}

-- Кадр броска. stand: место хранителя, K: мерка роста 30, p: где глыбе быть от stand (x вправо, y вверх, z вперёд к саням), spot: то же в мире, k: насколько тело занято ею.
export type Carry = { rig: Rig.Rig, stand: CFrame, K: number, a: number, q: number, p: Vector3, spot: Vector3, k: number, size: number }
-- size: рост глыбы в мерках хранителя, r: насколько её край от середины (в долях роста). dig: появилась, out: вырвана целиком.
-- up: где глыба до броска по a (сколько прошло), throw: по q с секунды split. arc: крутизна полёта. back: огонь тянется следом, а не кувыркается. flat: плоская, обратно летит лицом к тому, кто смотрит сбоку.
-- reach: руки и лапы до постановки хранителя, hold: шея, щупальце, хвост после неё; отдаёт, где глыба на самом деле.
-- trail: светлый след, если глыба теряется на хранителе. view: сдвиг камеры друга, eye: откуда смотрит каюр. brace: чем ждёт отбитую (k от 0 до 1).
-- bridge: переносица от кости головы. whip: на сколько голова и шея откидываются в кадр удара. hurt: чем заканчивает, получив в морду (t с касания).
export type Way = {
	id: string, size: number, r: number?, dig: number, out: number, split: number?, arc: number?, axis: Vector3?, rate: number?, back: boolean?, flat: boolean?, square: boolean?,
	dust: { Color3 }, glow: boolean?, sky: boolean?, trail: Color3?,
	bits: { { size: Vector3, color: Color3, glow: boolean? } }?, -- на что разлетается о морду; нет: комья и облако
	view: Vector3?, eye: Vector3?, brace: ((Rig.Rig, CFrame, number, number) -> ())?,
	up: { { any } }, throw: { { any } }, body: (any, any, number) -> (), reach: ((Carry) -> ())?, hold: (Carry) -> CFrame,
	bridge: Vector3, whip: { [string]: number }, hurt: (Rig.Rig, any, number, any) -> (),
}

local function on(c: Carry, node: string, x: number, y: number, z: number): CFrame
	return c.rig:node(node) * CFrame.new(V3(x, y, z) * c.K)
end
local function near(c: Carry, p: Vector3): Vector3
	return c.stand * V3(p.X * c.K, p.Y * c.K, -p.Z * c.K)
end
local function clasp(rig: Rig.Rig, key: any, at: CFrame, k: number, fist: number)
	rig.anim.clasp = rig.anim.clasp or {}
	rig.anim.clasp[key] = if k > 0.001 then { at = at, free = true, k = k, fist = fist, calm = true } else nil
end
-- Ладонь на глыбе: n куда от ладони глыба, r сколько до неё. Пальцы продолжают руку.
local function palm(c: Carry, side: number, n: Vector3, r: number, fist: number)
	local arm = c.stand:VectorToObjectSpace(c.spot - c.rig:node(if side < 0 then "ArmL1" else "ArmR1").Position).Unit
	local fingers = V3(arm.X, arm.Y, -arm.Z)
	if math.abs(fingers:Dot(n)) > 0.9 then
		fingers += V3(0.5 * side, 0, 0)
	end
	local turn = Kit.hand({ stand = c.stand } :: any, fingers, n)
	clasp(c.rig, side, CFrame.new(c.spot) * turn * CFrame.new(0, r + 0.9 * c.K, 2.6 * c.K), c.k, fist)
end
-- Голова берёт глыбу: точка at головы (мерки роста 30) приходит на место, морда смотрит по look, крен roll.
local function bite(c: Carry, neck: { string }, head: string, at: Vector3, look: Vector3, roll: number): CFrame
	local rig = c.rig
	local dir = c.stand:VectorToWorldSpace(V3(look.X, look.Y, -look.Z))
	Kit.tip({ rig = rig } :: any, neck, head, at * c.K, c.spot, CFrame.lookAt(Vector3.zero, dir) * A(0, 0, roll), c.k)
	return rig:node(head) * CFrame.new(at * c.K)
end
local function bone(rig: Rig.Rig, name: string, x: number, y: number, z: number)
	local extra = rig.anim.extra or {}
	rig.anim.extra = extra
	local was = extra[name] or { 0, 0, 0 }
	extra[name] = { was[1] + x, was[2] + y, was[3] + z }
end
-- Дрожь, что гаснет: с секунды at.
local function ring(t: number, at: number, wave: number, fade: number): number
	return if t < at then 0 else sin((t - at) * wave) * math.exp(-(t - at) * fade)
end
-- Замах и сам бросок корпусом: wind отвёл, out выстрелил.
local function cast(q: number): (number, number)
	return ease((q - THROW + 0.42) / 0.28) * (1 - ease((q - THROW + 0.1) / 0.14)), gate(q, THROW - 0.1, THROW + 0.34, 0.16, 0.45)
end

local WAYS: { [string]: Way } = {}
Ways.list = WAYS

-- Йети: на бегу пропахивает лапой снег, вырывает ком и поднимает над головой.
WAYS.yeti_king = {
	id = "ob_ammo_ice", size = 6.2, square = true, dig = 0.42, out = 0.68, dust = { hex("FFFFFF"), hex("CFE6F7") },
	up = {
		{ 0, V3(-13, 13, 8) }, { 0.24, V3(-17, 18, 3) }, { 0.45, V3(-16, 2.5, 13) }, { 0.62, V3(-16.5, 1.5, 6) }, { 0.78, V3(-19, 9, 1) }, { 0.98, V3(-16, 27, 3) }, { 1.16, V3(-10, 40, 0) }, { 1.4, V3(-9.5, 38.5, -1) },
	},
	throw = { { -1.3, V3(-9.5, 38.5, -1) }, { -1.02, V3(-11, 35.5, -9) }, { THROW, V3(-7, 33, 11) }, { -0.68, V3(1, 16, 17) }, { -0.4, V3(6, 9, 9) }, { -0.05, V3(-9, 14, 7) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		-- Косится на обочину, валится на левый бок и пашет, выдёргивает всем корпусом.
		local see = gate(a, 0.02, 0.34, 0.14, 0.2)
		local dig = gate(a, 0.22, 0.62, 0.22, 0.26)
		local up = gate(a, 0.62, 1.2, 0.3, 0.4)
		o.look -= 0.5 * see
		o.tilt -= 0.2 * see
		o.lift -= 0.11 * dig
		o.roll -= 0.26 * dig
		o.pitch -= 0.1 * dig
		o.chestY += 0.34 * dig
		o.jaw -= 0.35 * dig
		o.pitch += 0.12 * up
		o.chest += 0.12 * up
		o.chestY -= 0.2 * up
		o.head += 0.12 * up
		-- Несёт над головой: ревёт и потряхивает.
		local carry = ease((a - 1) / 0.3) * (1 - ease((q - THROW + 0.28) / 0.2))
		o.jaw += (-0.95 - o.jaw) * carry
		o.neck += 0.12 * carry
		o.look += 0.1 * sin(a * 9) * carry
		o.roll += 0.04 * sin(a * 7) * carry
		o.ears -= 0.5 * carry
		-- Бросок: прогнулся назад, скрутился и выстрелил корпусом.
		local wind, out = cast(q)
		o.pitch += 0.24 * wind - 0.27 * out
		o.chest += 0.16 * wind - 0.16 * out
		o.chestY += 0.5 * wind - 0.55 * out
		o.lift -= 0.05 * wind + 0.03 * out
		o.neck -= 0.12 * out
		o.jaw -= 0.3 * out
		o.roll += 0.08 * out
	end,
	reach = function(c: Carry)
		local n: Vector3 = if c.q > -1.3
			then Film.track({ { -1.3, V3(0.1, 1, 0.15) }, { -1.02, V3(0, 0.9, -0.1) }, { THROW, V3(0, 0.25, 1) }, { -0.68, V3(0.2, -0.9, 0.5) }, { -0.4, V3(0.4, -0.6, -0.5) } }, c.q)
			else Film.track({ { 0, V3(0, -0.6, 0.8) }, { 0.45, V3(0.2, -0.2, 1) }, { 0.62, V3(0.4, 0.5, 0.8) }, { 0.98, V3(0.3, 0.8, 0.5) }, { 1.2, V3(0.1, 1, 0.15) } }, c.a)
		palm(c, -1, n.Unit, c.size * 0.5, if c.q < THROW and c.a > 0.58 then 0.3 else 0.12)
	end,
	hold = function(c: Carry): CFrame
		return on(c, "ArmL3", 0, 0, 0) * CFrame.new(0, -(c.size * 0.5 + 0.9 * c.K), -2.6 * c.K) * A(0.6, 0.4, 0)
	end,
	bridge = V3(0, 0.6, -7.4),
	whip = { Head = 0.65, Neck = 0.35, Chest = 0.12 },
	-- Утёрся лапой и заорал.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		local wipe = gate(t, 0.72, 1.32, 0.18, 0.22)
		local sweep = sin((t - 0.8) * 12)
		o.head -= 0.2 * wipe
		o.tilt -= 0.22 * wipe
		o.look += 0.16 * wipe * sweep
		clasp(rig, -1, rig:node("Head") * CFrame.new(V3(-1 - 2.8 * sweep, 0.4 + 1.2 * cos((t - 0.8) * 12), -9.4) * rig.height / 30) * A(1.2, 0, 0), wipe, 0.7)
	end,
}

-- Леший: вцепился в пень двумя руками, дёрнул раз, второй, вырвал с корнем и швыряет из-за головы.
WAYS.forest_leshy = {
	id = "mate_stump", size = 8.6, r = 0.5, trail = hex("FFF1CC"), dig = 0.3, out = 0.86, axis = V3(1, 0, 0.1), rate = 6, dust = { hex("5A4028"), hex("6FA64A") },
	bits = { { size = V3(3, 0.24, 0.8), color = hex("FFD98A") }, { size = V3(2, 0.3, 1), color = hex("F2AE5C") }, { size = V3(1.7, 0.16, 1.3), color = hex("59F03C") }, { size = V3(3.6, 0.24, 0.6), color = hex("FFE08F") } },
	up = {
		{ 0, V3(0, 14, 13) }, { 0.2, V3(0, 15, 14) }, { 0.38, V3(0, 1.2, 16) }, { 0.52, V3(-0.6, 5.2, 14.5) }, { 0.63, V3(0.3, 2, 15.8) }, { 0.7, V3(0.4, 2.2, 15.8) }, { 0.9, V3(0, 21, 17) }, { 1.05, V3(0, 34, 12) }, { 1.3, V3(0, 37.5, 9) },
	},
	throw = { { -1.3, V3(0, 34, 12) }, { -1.16, V3(0, 38, 9) }, { -1.02, V3(0, 37.5, 6.5) }, { THROW, V3(0, 31, 19) }, { -0.68, V3(0, 15, 19) }, { -0.4, V3(0, 8, 13) }, { -0.05, V3(0, 14, 12) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		local dig = gate(a, 0.14, 0.72, 0.22, 0.2)
		local tug = gate(a, 0.42, 0.5, 0.09, 0.12) + 1.3 * gate(a, 0.7, 0.86, 0.12, 0.3)
		o.lift -= 0.13 * dig
		o.pitch += -0.2 * dig + 0.24 * tug
		o.chest += -0.1 * dig + 0.2 * tug
		o.head += 0.18 * dig + 0.2 * tug
		o.neck += 0.1 * dig
		o.slide += 0.05 * tug
		o.roll += 0.05 * dig * sin(a * 40) * (1 - tug)
		o.jaw -= 0.15 * dig + 0.5 * tug
		local carry = ease((a - 0.98) / 0.24) * (1 - ease((q - THROW + 0.24) / 0.2))
		o.pitch += 0.08 * carry
		o.jaw += (-0.9 - o.jaw) * carry
		o.look += 0.12 * sin(a * 10) * carry
		o.ears -= 0.4 * carry
		local wind, out = cast(q)
		o.pitch += 0.22 * wind - 0.36 * out
		o.chest += 0.2 * wind - 0.24 * out
		o.slide += 0.05 * wind - 0.06 * out
		o.lift -= 0.05 * wind + 0.05 * out
		o.head += 0.2 * out
		o.jaw -= 0.4 * out
	end,
	reach = function(c: Carry)
		-- Руки берут пень с боков, на промахнувшемся рывке срываются по очереди.
		local open = c.size * (0.46 + 0.5 * (1 - ease((c.a - 0.2) / 0.18)) + 1.3 * ease((c.q - THROW + 0.04) / 0.2))
		local n = if c.q > -1.3 then Film.track({ { -1.3, V3(1, 0.25, 0) }, { -1.02, V3(1, 0.1, 0.4) }, { THROW, V3(1, -0.1, 0.7) }, { -0.6, V3(1, -0.6, 0.2) } }, c.q) else V3(1, 0.25, 0)
		local fist = if c.a > 0.34 and c.q < THROW then 0.12 else 0
		palm(c, -1, (n :: Vector3).Unit, open, fist)
		palm(c, 1, V3(-n.X, n.Y, n.Z).Unit, open * (1 + 0.12 * gate(c.a, 0.52, 0.6, 0.05)), fist)
	end,
	hold = function(c: Carry): CFrame
		local l, r = on(c, "ArmL3", 0.6, -1.6, -2.6).Position, on(c, "ArmR3", -0.6, -1.6, -2.6).Position
		local x = (r - l).Unit
		local tip = Film.track({ { 0.3, 0 }, { 0.52, 0.3 }, { 0.63, -0.1 }, { 0.9, 0.5 }, { 1.2, 0.2 } }, c.a) + 0.9 * ease((c.q - THROW + 0.2) / 0.25)
		return CFrame.fromMatrix((l + r) / 2 + c.stand:VectorToWorldSpace(V3(0, 0.5, -2.2) * c.K), x, c.stand.UpVector:Cross(x):Cross(x).Unit * -1) * A(-tip, 0, 0)
	end,
	bridge = V3(0, 2, -11.4),
	whip = { Head = 0.6, Neck = 0.32, Chest = 0.14 },
	-- Схватился за голову обеими руками и качается.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		local k = gate(t, 0.42, 1.3, 0.2, 0.24)
		local sway = sin((t - 0.4) * 7)
		o.roll += 0.12 * k * sway
		o.tilt += 0.22 * k * sway
		o.head -= 0.12 * k
		o.pitch -= 0.06 * k
		for side = -1, 1, 2 do
			clasp(rig, side, rig:node("Head") * CFrame.new(V3(side * 8.6, 2.6 + side * 0.8 * sway, -5) * rig.height / 30) * A(0.9, 0, side * 1.35), k, 0.35)
		end
		for _, name in { "CrownA", "CrownBL", "CrownBR", "CrownCL", "CrownCR" } do
			bone(rig, name, 0.28 * ring(t, 0, 21, 3), 0, 0.12 * ring(t, 0.04, 17, 3))
		end
	end,
}

-- Диметродон: нырнул мордой к обочине, отломил кристалл зубами и швыряет рывком шеи.
WAYS.crystal_dimetrodon = {
	id = "crystal_o2", size = 8.6, r = 0.36, dig = 0.44, out = 0.6, axis = V3(0.9, 0.3, 0.5).Unit, rate = 8, dust = { hex("C08BFF"), hex("6FF2E4") }, glow = true,
	up = {
		{ 0, V3(0, 19, 28) }, { 0.22, V3(-3, 25, 26) }, { 0.45, V3(-9, 5, 24) }, { 0.54, V3(-8, 7.5, 21.5) }, { 0.61, V3(-9.4, 4.6, 24) }, { 0.7, V3(-8.8, 5.4, 23) }, { 0.86, V3(-3, 24, 25) }, { 1.05, V3(5, 32, 20) },
	},
	throw = { { -1.3, V3(5, 32, 20) }, { -1.16, V3(9, 31, 16) }, { -1.02, V3(11, 28, 15) }, { THROW, V3(0, 28, 29) }, { -0.7, V3(-9, 19, 25) }, { -0.45, V3(-5, 15, 26) }, { -0.05, V3(0, 19, 28) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		local dig = gate(a, 0.2, 0.68, 0.22, 0.16)
		local tug = gate(a, 0.47, 0.54, 0.07, 0.08) + gate(a, 0.68, 0.84, 0.1, 0.3)
		o.lift -= 0.12 * dig
		o.pitch += -0.16 * dig + 0.14 * tug
		o.roll -= 0.12 * dig
		o.chest += -0.12 * dig + 0.16 * tug
		o.chestY += 0.2 * dig
		o.slide += 0.05 * tug
		o.tail += 0.3 * dig
		-- Гордо задрал морду с добычей, гребень дрожит.
		local carry = ease((a - 0.9) / 0.24) * (1 - ease((q - THROW + 0.3) / 0.2))
		o.pitch += 0.08 * carry
		local wind, out = cast(q)
		o.chestY += -0.4 * wind + 0.45 * out
		o.roll += 0.1 * wind - 0.12 * out
		o.pitch += 0.12 * wind - 0.16 * out
		o.slide += 0.05 * wind - 0.06 * out
		o.tail -= 0.4 * out
		for i, name in { "SailA", "SailB", "SailC" } do
			bone(c.rig, name, 0, 0, (0.06 * carry + 0.12 * out) * sin(a * 30 - i * 0.9))
		end
	end,
	hold = function(c: Carry): CFrame
		local look = if c.q > -1.3 then Film.track({ { -1.3, V3(0.3, 0.35, 1) }, { -1.02, V3(1, 0.3, 0.75) }, { THROW, V3(-0.1, -0.05, 1) }, { -0.7, V3(-0.9, -0.35, 1) }, { -0.05, V3(0, -0.1, 1) } }, c.q)
			else Film.track({ { 0, V3(0, -0.1, 1) }, { 0.22, V3(-0.4, -0.3, 1) }, { 0.45, V3(-0.5, -1, 0.9) }, { 0.7, V3(-0.55, -0.9, 0.9) }, { 0.86, V3(-0.2, 0.1, 1) }, { 1.05, V3(0.3, 0.35, 1) } }, c.a)
		local roll = Film.track({ { 0.3, 0 }, { 0.54, 0.35 }, { 0.61, -0.2 }, { 0.86, 0.25 }, { 1.1, 0 } }, c.a)
		c.rig.anim.grin = nil
		return bite(c, { "Neck" }, "Head", V3(0, -3.8, -13.6), look, roll) * A(0.5, 0, 1.35)
	end,
	bridge = V3(0, 3, -12.6),
	whip = { Head = 0.55, Neck = 0.5, Chest = 0.1 },
	-- Гребень звенит, как гонг; припал на передние и чихнул осколками.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		for i, name in { "SailA", "SailB", "SailC" } do
			bone(rig, name, 0, 0, 0.3 * ring(t, 0.03 * i, 30, 2.4))
		end
		local down = gate(t, 0.62, 1.2, 0.2, 0.2)
		o.pitch -= 0.1 * down
		o.head -= 0.35 * down
		local sneeze = gate(t, 1.22, 1.3, 0.07, 0.16)
		o.head += 0.3 * gate(t, 1.06, 1.18, 0.12, 0.05) - 0.5 * sneeze
		o.jaw -= 0.8 * sneeze
	end,
}

-- Аммит: выкопала лапой барабан колонны, подбросила и бьёт мордой, как мяч.
WAYS.dune_ammit = {
	id = "ob_column", size = 4, r = 0.6, dig = 0.36, out = 0.5, split = -1.79, axis = V3(1, 0.25, 0.1).Unit, rate = 9, dust = { hex("E6B566"), hex("C98C3F") },
	up = { { 0, V3(4, 10, 14) }, { 0.2, V3(4, 9, 15) }, { 0.36, V3(4, 1.5, 17) }, { 0.46, V3(4, 1, 13) }, { 0.56, V3(4, 3, 14) } },
	-- Взлетает и падает с одним ускорением: 227 мерок роста в секунду за секунду.
	throw = {
		{ -1.79, V3(4, 3, 14) }, { -1.69, V3(3.6, 15.2, 15) }, { -1.59, V3(3.2, 25.1, 16) }, { -1.49, V3(2.8, 32.7, 17) }, { -1.39, V3(2.4, 38, 18) }, { -1.29, V3(1.9, 41.1, 19) }, { -1.19, V3(1.4, 41.9, 20) }, { -1.09, V3(1, 40.4, 21) },
		{ -0.99, V3(0.6, 36.7, 22) }, { -0.89, V3(0.2, 30.7, 23) }, { THROW, V3(0, 28.2, 23.6) }, { -0.7, V3(0, 24, 30) },
	},
	body = function(c: any, o: any, q: number)
		local a = c.a
		local dig = gate(a, 0.14, 0.44, 0.18, 0.16)
		local toss = gate(a, 0.46, 0.7, 0.1, 0.24)
		o.lift += -0.12 * dig + 0.04 * toss
		o.pitch += -0.16 * dig + 0.16 * toss
		o.roll += 0.16 * dig
		o.chestY -= 0.22 * dig
		o.head -= 0.3 * dig
		-- Следит за ним: морда задирается и опускается вместе с барабаном.
		local see = ease((a - 0.52) / 0.3) * (1 - ease((q - THROW + 0.3) / 0.2))
		o.head += 0.42 * see
		o.neck += 0.2 * see
		o.jaw += 0.1 * see
		-- Присела, поджалась и боднула вверх-вперёд всем телом.
		local wind, out = cast(q)
		o.lift -= 0.14 * wind
		o.pitch += -0.12 * wind + 0.2 * out
		o.neck += -0.34 * wind + 0.3 * out
		o.head += -0.1 * wind + 0.3 * out
		o.chest += -0.1 * wind + 0.14 * out
		o.slide += 0.07 * wind - 0.12 * out
		o.jaw -= 0.5 * gate(q, THROW + 0.06, THROW + 0.4, 0.1, 0.3)
		o.tail += 0.5 * wind - 0.5 * out
	end,
	reach = function(c: Carry)
		-- Гребёт правой: тычок в песок, на себя и пинок вверх.
		local paw = Film.track({ { 0, V3(5, 4, 9) }, { 0.2, V3(6, 11, 14) }, { 0.36, V3(4.6, 2.4, 17) }, { 0.46, V3(4.4, 1.6, 11) }, { 0.58, V3(4.4, 11, 17) }, { 0.8, V3(5, 4, 9) } }, c.a)
		clasp(c.rig, "LegFR", CFrame.new(near(c, paw)) * c.stand.Rotation * A(Film.track({ { 0.1, 0 }, { 0.2, 0.7 }, { 0.36, -0.5 }, { 0.46, -0.9 }, { 0.58, 0.9 }, { 0.8, 0 } }, c.a), 0, 0), gate(c.a, 0.08, 0.66, 0.12, 0.14), 0.2)
	end,
	hold = function(c: Carry): CFrame
		local q = c.q
		c.k = gate(q, THROW - 0.24, THROW + 0.12, 0.2, 0.34)
		local ball = c.spot
		if c.k > 0 then
			local meet = Film.track({ { -1.1, V3(0, 15, 24) }, { -0.98, V3(0, 14.5, 23) }, { THROW, V3(0, 25.6, 23) }, { -0.76, V3(0, 31, 27) }, { -0.4, V3(0, 24, 23) } }, q)
			c.spot = near(c, meet)
			bite(c, { "Neck" }, "Head", V3(0, 1.2, -11), Film.track({ { -1.1, V3(0, -0.1, 1) }, { -0.98, V3(0, -0.25, 1) }, { THROW, V3(0, 0.45, 1) }, { -0.7, V3(0, 0.8, 1) }, { -0.4, V3(0, 0, 1) } }, q), 0)
		end
		return CFrame.new(ball) * c.stand.Rotation * A(-ease((c.a - 0.5) / 1) * 7, 0.3, 0.1)
	end,
	bridge = V3(0, 1.8, -7.6),
	whip = { Head = 0.6, Neck = 0.45, Chest = 0.12 },
	-- Села на хвост и трёт нос лапой, как обиженная собака.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		local rub = gate(t, 0.58, 1.3, 0.2, 0.22)
		local s = sin((t - 0.6) * 14)
		o.pitch += 0.12 * rub
		o.head -= 0.42 * rub
		o.neck -= 0.12 * rub
		o.tilt += 0.24 * rub
		o.look -= 0.1 * rub * s
		clasp(rig, "LegFR", rig:node("Head") * CFrame.new(V3(1.6 + 0.6 * s, 2.6 + 1.2 * s, -9.6 - 1.6 * s) * rig.height / 30) * A(-0.9, 0, 0.2), rub, 0.5)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			bone(rig, name, 0, 0.3 * ring(t, 0.05 * i, 13, 2), 0)
		end
	end,
}

-- Кракен: щупальцем выдернул леденец с обочины и хлещет из-за спины.
local TENT = { "TentBR", "TentBR2", "TentBR3" }
WAYS.candy_kraken = {
	id = "candy_r", size = 7, r = 0.3, dig = 0.42, out = 0.6, axis = V3(0, 0, 1), rate = 13, flat = true, dust = { hex("FFF3E4"), hex("FF9EC9") },
	up = {
		{ 0, V3(19, 38, 8) }, { 0.2, V3(26, 34, 8) }, { 0.44, V3(24, 7, 14) }, { 0.54, V3(23, 9.5, 12) }, { 0.62, V3(24, 6.5, 14) }, { 0.72, V3(26, 12, 12) }, { 0.9, V3(24, 32, 8) }, { 1.05, V3(17, 41, 2) },
	},
	throw = { { -1.3, V3(17, 41, 2) }, { -1.14, V3(18, 40, -6) }, { -1, V3(20, 34, -10) }, { THROW, V3(10, 36, 15) }, { -0.7, V3(-3, 21, 23) }, { -0.45, V3(4, 18, 18) }, { -0.05, V3(19, 38, 8) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		local dig = gate(a, 0.18, 0.66, 0.22, 0.2)
		o.roll += 0.2 * dig
		o.lift -= 0.05 * dig
		o.look += 0.4 * dig
		o.tilt += 0.15 * dig
		local pull = gate(a, 0.64, 0.84, 0.12, 0.3)
		o.roll -= 0.16 * pull
		o.pitch += 0.1 * pull
		-- Крутит леденцом над собой и раздувается.
		local carry = ease((a - 0.92) / 0.24) * (1 - ease((q - THROW + 0.26) / 0.2))
		o.lift += 0.04 * carry
		o.jaw -= 0.5 * carry
		o.look += 0.14 * sin(a * 11) * carry
		local wind, out = cast(q)
		o.chestY += -0.5 * wind + 0.55 * out
		o.pitch += 0.2 * wind - 0.28 * out
		o.roll += 0.1 * wind - 0.14 * out
		o.jaw -= 0.4 * out
		o.spread += 0.3 * wind - 0.2 * out
		bone(c.rig, "Mantle", 0.14 * wind - 0.2 * out, 0, 0)
		bone(c.rig, "Crown", 0.12 * wind - 0.3 * gate(q, THROW, THROW + 0.3, 0.16, 0.4), 0, 0)
	end,
	hold = function(c: Carry): CFrame
		local tip = V3(2.6, 9.6, -2.4)
		Kit.chain(c.rig, TENT, tip * c.K, c.spot, c.k)
		-- Держит за край, полосатым лицом к саням: так он и полетит, вертясь.
		return CFrame.new(on(c, "TentBR3", tip.X, tip.Y, tip.Z).Position) * c.stand.Rotation * A(-0.15, 0.2, c.a * 5)
	end,
	-- Растопырил верхние щупальца: леденец и глаза открыты.
	brace = function(rig: Rig.Rig, stand: CFrame, K: number, k: number)
		for side = -1, 1, 2 do
			local s = if side < 0 then "TentBL" else "TentBR"
			Kit.chain(rig, { s, s .. "2", s .. "3" }, V3(2.6 * side, 9.6, -2.4) * K, stand * (V3(27 * side, 33, 6) * K), k)
		end
	end,
	bridge = V3(0, 2.6, -6.4),
	whip = { Head = 0.42, Mantle = 0.4 },
	-- Мантия ходит желе, щупальца растопырило, верхние хлопают по глазам.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		bone(rig, "Mantle", 0.3 * ring(t, 0.05, 15, 2.2), 0, 0.2 * ring(t, 0.1, 12, 2))
		bone(rig, "Crown", 0.45 * ring(t, 0.12, 15, 2), 0, 0.26 * ring(t, 0.17, 12, 1.8))
		o.spread += 0.55 * gate(t, 0, 0.5, 0.08, 0.4)
		o.lift -= 0.06 * gate(t, 0.12, 0.6, 0.12, 0.4)
	end,
}

-- Дракон: вдохнул, поперхнулся раз, другой и выкашлял лавовый камень.
WAYS.inferno_dragon = {
	id = "lava_r", size = 6.4, r = 0.46, dig = 1.06, out = 1.5, dust = { hex("FF8A2B"), hex("FFD84A") }, glow = true,
	up = { { 0, V3(0, 25, 12) }, { 0.3, V3(0, 22, 13) }, { 0.52, V3(0, 33, 5) }, { 0.66, V3(0, 24, 15) }, { 0.78, V3(0, 31, 7) }, { 0.9, V3(0, 23, 15) }, { 1.05, V3(0, 32, 5) } },
	throw = { { -1.3, V3(0, 32, 5) }, { -1.14, V3(0, 34, 1) }, { -1.02, V3(0, 33.5, 0.5) }, { THROW, V3(0, 25, 20) }, { -0.7, V3(0, 17, 18) }, { -0.45, V3(0, 20, 15) }, { -0.05, V3(0, 25, 12) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		local breath = gate(a, 0.24, 0.5, 0.26, 0.1)
		local cough = gate(a, 0.58, 0.64, 0.07, 0.12) + gate(a, 0.82, 0.88, 0.07, 0.14)
		o.pitch += 0.16 * breath - 0.16 * cough
		o.chest += 0.24 * breath - 0.2 * cough
		o.lift += 0.03 * breath - 0.06 * cough
		o.beat += 0.5 * cough
		o.jaw -= 0.25 * breath + 0.7 * cough
		o.tail += 0.3 * cough
		o.ears -= 0.5 * cough
		-- Щёки раздуло: терпит, глотка ходит ходуном.
		local full = ease((a - 0.96) / 0.14) * (1 - ease((q - THROW + 0.14) / 0.1))
		o.look += 0.08 * sin(a * 44) * full
		o.roll += 0.04 * sin(a * 38) * full
		o.jaw += (-0.12 - o.jaw) * full
		local wind, out = cast(q)
		o.pitch += 0.24 * wind - 0.3 * out
		o.chest += 0.24 * wind - 0.24 * out
		o.slide += 0.06 * wind - 0.1 * out
		o.lift -= 0.04 * wind
		o.beat += -0.9 * wind + 0.9 * out
		o.jaw += (-1.15 - o.jaw) * gate(q, THROW - 0.12, THROW + 0.26, 0.09, 0.3)
		o.tail -= 0.5 * out
	end,
	hold = function(c: Carry): CFrame
		local look = if c.q > -1.3 then Film.track({ { -1.3, V3(0, 0.6, 1) }, { -1.02, V3(0, 0.8, 1) }, { THROW, V3(0, -0.12, 1) }, { -0.7, V3(0, -0.7, 1) }, { -0.05, V3(0, -0.2, 1) } }, c.q)
			else Film.track({ { 0, V3(0, -0.2, 1) }, { 0.3, V3(0, -0.45, 1) }, { 0.52, V3(0, 0.7, 1) }, { 0.66, V3(0, -0.5, 1) }, { 0.78, V3(0, 0.3, 1) }, { 0.9, V3(0, -0.6, 1) }, { 1.05, V3(0, 0.6, 1) } }, c.a)
		return bite(c, { "Neck", "Neck2" }, "Head", V3(0, -2.6, -5.2), look, 0.06 * sin(c.a * 40) * gate(c.a, 0.96, 1.3, 0.1)) * CFrame.new(0, -0.6 * c.K, -3.2 * c.K * ease((c.q - THROW + 0.3) / 0.25)) * A(c.a * 3, 0, 0)
	end,
	bridge = V3(0, 1.6, -4),
	whip = { Head = 0.45, Neck2 = 0.42, Neck = 0.3, Chest = 0.1 },
	-- Отбросило: молотит крыльями, икает искрами.
	hurt = function(_rig: Rig.Rig, o: any, t: number)
		local flap = gate(t, 0.06, 0.9, 0.08, 0.4)
		o.beat += 1.1 * flap * sin(t * 24)
		o.slide += 0.08 * flap
		o.roll += 0.1 * flap * sin(t * 11)
		for _, at in { 0.95, 1.2 } do
			local hic = gate(t, at, at + 0.04, 0.05, 0.12)
			o.lift += 0.05 * hic
			o.head += 0.3 * hic
			o.jaw -= 0.5 * hic
		end
	end,
}

-- Гидра: левая голова срывает гриб с обочины и пускает тарелкой, остальные провожают взглядом.
WAYS.toxic_hydra = {
	id = "shroom_o2", size = 7.6, r = 0.46, dig = 0.42, out = 0.56, axis = V3(0.16, 1, 0.1).Unit, rate = 12, dust = { hex("7FF5D0"), hex("FF8AD8") },
	up = {
		{ 0, V3(-13, 20, 17) }, { 0.2, V3(-14, 25, 15) }, { 0.44, V3(-15, 5, 19) }, { 0.53, V3(-14, 7.5, 17) }, { 0.6, V3(-15.4, 4.6, 19) }, { 0.7, V3(-15, 6, 18) }, { 0.88, V3(-15, 25, 17) }, { 1.05, V3(-14, 29, 14) },
	},
	throw = { { -1.3, V3(-14, 29, 14) }, { -1.14, V3(-17, 28, 10) }, { -1.02, V3(-18.5, 26, 7.5) }, { THROW, V3(-6, 24, 21) }, { -0.7, V3(0, 17, 19) }, { -0.45, V3(-7, 18, 20) }, { -0.05, V3(-13, 20, 17) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		local rig = c.rig
		local dig = gate(a, 0.18, 0.68, 0.22, 0.18)
		local pull = gate(a, 0.66, 0.84, 0.1, 0.3)
		o.roll += -0.2 * dig + 0.12 * pull
		o.lift -= 0.12 * dig
		o.pitch += -0.1 * dig + 0.12 * pull
		-- Средняя и правая косятся: что она там нашла; на броске пригибаются.
		local see = gate(a, 0.3, 1.1, 0.24, 0.3)
		local duck = gate(q, THROW - 0.3, THROW + 0.1, 0.14, 0.3)
		bone(rig, "NeckA", -0.24 * duck, 0.14 * see, 0)
		bone(rig, "HeadA", 0.1 * see * sin(a * 9), 0.55 * see, 0.2 * see)
		bone(rig, "NeckBR", 0.1 * see, 0.12 * see, 0)
		bone(rig, "HeadBR", 0.12 * see * sin(a * 9 + 1.2), 0.75 * see, -0.24 * see)
		local wind, out = cast(q)
		o.chestY += 0.4 * wind - 0.5 * out
		o.roll += -0.08 * wind + 0.14 * out
		o.pitch += 0.08 * wind - 0.14 * out
		o.slide -= 0.05 * out
		o.tail += 0.4 * wind - 0.4 * out
		-- Попал: все три довольны.
		o.jaw -= 0.7 * gate(q, THROW + 0.1, THROW + 0.5, 0.12, 0.3)
	end,
	hold = function(c: Carry): CFrame
		local look = if c.q > -1.3 then Film.track({ { -1.3, V3(-0.3, 0.1, 1) }, { -1.02, V3(-1, 0.05, 0.6) }, { THROW, V3(0.25, 0, 1) }, { -0.7, V3(1, -0.2, 0.8) }, { -0.05, V3(-0.2, -0.05, 1) } }, c.q)
			else Film.track({ { 0, V3(-0.2, -0.05, 1) }, { 0.2, V3(-0.3, -0.4, 1) }, { 0.44, V3(-0.3, -0.9, 0.8) }, { 0.7, V3(-0.3, -0.75, 0.9) }, { 0.88, V3(-0.3, 0.2, 1) }, { 1.05, V3(-0.3, 0.1, 1) } }, c.a)
		local roll = Film.track({ { 0.3, 0 }, { 0.53, 0.3 }, { 0.6, -0.25 }, { 0.88, 0.2 }, { 1.1, 0 } }, c.a)
		return bite(c, { "NeckBL", "NeckBL2" }, "HeadBL", V3(-1.8, -4, -9.6), look, roll)
	end,
	bridge = V3(0, 2, -7.6),
	whip = { HeadA = 0.5, NeckA2 = 0.42, NeckA = 0.3 },
	-- Средняя обмякла, боковые переглянулись над ней и трогают её носом.
	hurt = function(rig: Rig.Rig, _o: any, t: number)
		local limp = gate(t, 0.36, 1.24, 0.24, 0.16)
		bone(rig, "NeckA", -0.4 * limp, 0, 0.1 * limp * sin(t * 6))
		bone(rig, "NeckA2", -0.3 * limp, 0, 0.14 * limp * sin(t * 6 - 0.5))
		bone(rig, "HeadA", -0.35 * limp, 0, 0.24 * limp * sin(t * 6 - 1))
		local see = gate(t, 0.12, 1.3, 0.16, 0.24)
		local poke = gate(t, 0.7, 0.78, 0.09, 0.12) + gate(t, 0.98, 1.06, 0.09, 0.12)
		for side = -1, 1, 2 do
			local name = if side < 0 then "BL" else "BR"
			bone(rig, "Neck" .. name, 0.06 * see, (0.1 * see + 0.14 * poke) * -side * -1, 0)
			bone(rig, "Head" .. name, -0.2 * see, 0.8 * see * side, 0.2 * see * side)
		end
	end,
}

-- Тараск: топнул, с неба упал метеорит, и он отбивает его хвостом сбоку, как битой.
local TAIL = { "Tail", "Tail2", "Tail3", "Tail4" }
WAYS.void_tarasque = {
	id = "space_s", size = 10, r = 0.3, dig = 0.62, out = 0.63, split = -1.75, back = true, sky = true, view = V3(-4.6, 2.4, 0), eye = V3(29, 22, 7), dust = { hex("FF8A2B"), hex("FFD84A") }, glow = true,
	bits = { { size = V3(0.3, 0.7, 1.1), color = hex("FF8A2B"), glow = true }, { size = V3(0.24, 0.5, 1.5), color = hex("FFD84A"), glow = true }, { size = V3(0.4, 0.8, 0.8), color = hex("FF5A1F"), glow = true } },
	up = { { 0, V3(-36, 130, 26) }, { 0.6, V3(-36, 130, 26) } },
	throw = { { -1.75, V3(-36, 130, 26) }, { -1.5, V3(-33.5, 104, 21) }, { -1.25, V3(-31, 74, 16) }, { -1, V3(-28, 41, 11) }, { THROW, V3(-26, 20, 8) }, { -0.7, V3(-24, -4, 5) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		-- Встал на дыбы, топнул и задрал морду к небу.
		local rear = gate(a, 0.06, 0.26, 0.2, 0.1)
		local stomp = gate(a, 0.34, 0.46, 0.07, 0.24)
		o.pitch += 0.3 * rear - 0.12 * stomp
		o.lift += 0.05 * rear - 0.1 * stomp
		o.chest += 0.14 * rear
		local see = ease((a - 0.48) / 0.24) * (1 - ease((q - THROW + 0.36) / 0.22))
		o.head += 0.5 * see
		o.neck += 0.36 * see
		o.look -= 0.5 * see
		o.jaw += (-0.9 - o.jaw) * see
		-- Косится на него, хвост отводит на другую сторону и бьёт сбоку, как битой.
		local wind, out = cast(q)
		o.pitch += 0.14 * wind - 0.24 * out
		o.lift += -0.08 * wind + 0.05 * out
		o.slide += 0.05 * wind - 0.08 * out
		o.chestY += 0.3 * wind - 0.4 * out
		o.roll += 0.1 * wind - 0.14 * out
		o.look -= 0.4 * wind
		o.jaw -= 0.5 * out
	end,
	hold = function(c: Carry): CFrame
		c.k *= ease((c.a - 0.5) / 0.3)
		local tip = V3(0.5, 13.6, -9.4)
		local goal = Film.track({ { -2.35, V3(0, 41, -16) }, { -1.7, V3(0, 41, -16) }, { -1.3, V3(10, 34, -34) }, { -1.06, V3(2, 22, -52) }, { -0.95, V3(-20, 19, -34) }, { THROW, V3(-25.5, 18, 3.5) }, { -0.76, V3(-16, 22, 16) }, { -0.5, V3(-13, 36, -10) }, { -0.05, V3(0, 41, -16) } }, c.q)
		Kit.chain(c.rig, TAIL, tip * c.K, near(c, goal), c.k)
		return CFrame.new(c.spot)
	end,
	bridge = V3(0, 2.4, -9.4),
	whip = { Head = 0.6, Neck = 0.36, Chest = 0.1 },
	-- Сел на хвост, как кот, искры из глаз; солнце на спине раскачалось.
	hurt = function(rig: Rig.Rig, o: any, t: number)
		local sit = gate(t, 0.14, 1.2, 0.2, 0.3)
		o.pitch += 0.2 * sit
		o.slide += 0.06 * sit
		o.head -= 0.2 * sit
		o.tilt += 0.2 * sit * sin(t * 7)
		bone(rig, "Sun", 0.2 * ring(t, 0.06, 12, 1.8), 0, 0.24 * ring(t, 0.1, 9, 1.6))
		for i, name in TAIL do
			bone(rig, name, 0.14 * ring(t, 0.04 * i, 14, 2.4), 0.2 * ring(t, 0.05 * i, 9, 1.8), 0)
		end
	end,
}

return Ways
