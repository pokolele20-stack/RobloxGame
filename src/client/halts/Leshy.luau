--!strict
-- Леший. Не догоняет сани руками, а зовёт на помощь лес: бьёт кулаком в дорогу, и из неё лезут корни. Две пары рвутся, третья, самая толстая, держит.
-- Вторая рука ложится на задок. Сани встали, корни пускают листья, а на рогах у лешего качается улей.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, clamp, max, min, noise = math.sin, math.cos, math.pi, math.abs, math.clamp, math.max, math.min, math.noise
local hex = Color3.fromHex

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	local PALM = 0.92 -- дальняя рука легла на задок
	local FREE = STOP + 0.3 -- кулак вышел из дороги
	local LAND = { FN = 0.5, FF = 0.54, BN = 0.6, BF = 0.64 }
	local STEP = { FN = STOP + 0.2, BF = STOP + 0.28, FF = STOP + 0.36, BN = STOP + 0.46 }

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 5.2, 13 }, { 0.08, 0, 4.2, 13.4 }, { 0.17, 0.4, 7, 12.6 }, { 0.27, 0.6, 8.9, 11.2 }, { 0.36, 0.4, 7.6, 10 }, { TOUCH, 0.2, 5.6, 9 }, { 0.55, 0, 4.9, 8.8 }, { 0.68, 0, 5.6, 9.1 }, { 0.84, 0, 5.1, 8.8 }, { 1, 0, 5.6, 9 }, { 1.16, 0, 5.1, 8.8 },
		{ STOP, 0, 4.9, 8.8 }, { STOP + 0.16, 0, 5.4, 8.8 }, { STOP + 0.36, 0, 5, 8.6 }, { STOP + 0.62, 0, 5.7, 8.4 }, { STOP + 1, 0, 5.5, 8.4 },
	}
	-- Наклон (плюс: грудь вверх), разворот, крен.
	local R = {
		{ 0, 0, 0, 0 }, { 0.08, -0.2, -0.05, 0 }, { 0.16, 0.3, 0.12, -0.05 }, { 0.26, 0.55, 0.28, -0.12 }, { 0.35, 0.1, 0.1, 0 }, { TOUCH, -0.3, -0.16, 0.12 }, { 0.55, -0.42, -0.2, 0.14 }, { 0.68, -0.26, -0.14, 0.08 }, { 0.84, -0.17, -0.13, 0.08 }, { 1, -0.2, -0.13, 0.09 }, { 1.16, -0.14, -0.1, 0.06 },
		{ STOP, -0.05, 0, 0 }, { STOP + 0.16, -0.24, -0.04, 0 }, { STOP + 0.36, -0.1, 0.03, 0 }, { STOP + 0.62, -0.2, 0.02, 0.02 }, { STOP + 1, -0.17, 0.03, 0 },
	}
	-- Грудь отстаёт от таза: замах разворачивает её вдвое сильнее.
	local C = {
		{ 0, 0, 0, 0 }, { 0.14, -0.1, 0.05, 0 }, { 0.18, 0.15, 0.3, -0.05 }, { 0.27, 0.2, 0.42, -0.1 }, { 0.36, -0.1, 0, 0 }, { TOUCH, -0.15, -0.25, 0.1 }, { 0.56, -0.2, -0.3, 0.12 }, { 0.74, -0.1, -0.18, 0.05 }, { 0.95, -0.04, -0.16, 0.05 }, { 1.2, 0.02, -0.1, 0.02 },
		{ STOP + 0.05, 0.12, 0, 0 }, { STOP + 0.22, -0.12, 0, 0 }, { STOP + 0.5, 0.05, 0, 0 }, { STOP + 1, 0, 0, 0 },
	}
	-- Шея, голова, пасть.
	local F = {
		{ 0, 0.1, 0, -0.1 }, { 0.12, 0.25, 0, -0.1 }, { 0.26, -0.1, 0.1, -0.5 }, { 0.38, 0, 0.1, -0.8 }, { TOUCH, 0.35, 0.1, -0.6 }, { 0.58, 0.45, 0.05, -0.05 }, { 0.75, 0.2, 0, -0.3 }, { 0.95, 0.25, 0.05, -0.05 }, { 1.15, 0.1, 0, -0.25 },
		{ STOP, 0.35, 0.1, -0.7 }, { STOP + 0.2, 0.1, 0, -0.2 }, { STOP + 0.5, 0.2, 0, -0.08 }, { STOP + 1, 0.15, 0, -0.08 },
	}
	local PITCH = { { TOUCH + 0.02, 0 }, { TOUCH + 0.12, 0.16 }, { 0.68, 0.05 }, { 0.8, 0.13 }, { 0.92, 0.03 }, { 1.05, 0.14 }, { STOP - 0.06, 0.1 }, { STOP + 0.04, 0.22 }, { STOP + 0.2, -0.05 }, { STOP + 0.36, 0.07 }, { STOP + 0.56, 0.03 }, { STOP + 0.8, 0.04 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.8 }, { STOP + 0.42, 0.08 }, { STOP + 0.6, 0 } }

	local PAWS = {
		F = { land = { N = LAND.FN, F = LAND.FF }, step = { N = STEP.FN, F = STEP.FF }, x = 7.8, z = 5.4, x2 = 7.8, z2 = 5, brace = 0.08, hop = 0.7, lift = 1.6,
			air = { { 0, 7.4, -3.6, -6 }, { 0.12, 7, -2.6, -5.4 }, { 0.26, 6.6, -1.4, -6.6 }, { 0.4, 7.4, -2.6, -6.4 } }, tilt = { { 0, 0 }, { 0.12, -0.3 }, { 0.26, 0.4 }, { 0.42, 0.2 } } },
		B = { land = { N = LAND.BN, F = LAND.BF }, step = { N = STEP.BN, F = STEP.BF }, x = 7.4, z = 15.4, x2 = 7.4, z2 = 14.4, brace = 0, hop = 0.7, lift = 1.6,
			air = { { 0, 7.4, -3.6, 6 }, { 0.14, 7, -4, 7 }, { 0.3, 6.6, -4.2, 7.6 }, { 0.46, 7.2, -3.6, 6.2 } }, tilt = { { 0, 0 }, { 0.14, -0.3 }, { 0.3, -0.6 }, { 0.46, 0 } } },
	}
	-- Рука: плечо, локоть, кисть. tip: костяшки сжатого кулака, в осях модели.
	local ARM = { { "ArmL1", "ArmL2", "ArmL3" }, { "ArmR1", "ArmR2", "ArmR3" } }
	local UP = { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }
	-- p: где запястье, dir: куда кисть, crest: куда тыльная сторона, pole: куда локоть. Всё в осях саней.
	local function hand(p: Vector3, dir: Vector3, crest: Vector3, pole: Vector3, curl: number): any
		return { p = p, dir = dir.Unit, crest = crest, pole = pole, curl = curl }
	end
	local function mix(a: any, b: any, k: number): any
		return if k <= 0 then a elseif k >= 1 then b else { p = a.p:Lerp(b.p, k), dir = a.dir:Lerp(b.dir, k), crest = a.crest:Lerp(b.crest, k), pole = a.pole:Lerp(b.pole, k), curl = a.curl + (b.curl - a.curl) * k }
	end
	local function crown(h: any): Vector3
		return V3(h.eye.X, h.eye.Y - 0.6, h.eye.Z) + (h.shove or Vector3.zero)
	end

	local GESTURE: { any } = {
		-- Барабанит пальцами по задку, скучает.
		{ time = 2.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.15, 0.85, 1) * k, u * time
			n.drum = on
			n.tilt -= 0.24 * h.m * on
			n.head += 0.08 * on
			n.roll += 0.02 * max(0, sin(q * 15)) * on
			n.sit = if on > 0.5 then { lean = 0.1, arm = 1.5, fold = 0.8, neck = 0.1 + 0.05 * sin(q * 15), turn = -1.2 * h.m, twist = -0.4 * h.m, hip = 0.8, knee = 1.3 } else n.sit
		end },
		-- Чешет мох за ухом, глаз жмурится.
		{ time = 2.8, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.8, 1) * k, u * time
			local w = sin(q * 17)
			n.ear = on
			n.scratch = w
			n.tilt += (0.3 + 0.04 * w) * h.m * on
			n.look += 0.15 * h.m * on
			n.moss += 0.5 * w * on
			n.p += V3(0, 0.08 * w, 0) * on
			n.frown -= 0.35 * on
		end },
		-- Сжал корни: сани скрипят и подпрыгивают.
		{ time = 2.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			n.fist += hill(u, 0, 0.15, 0.8, 1) * k
			for _, a in { 0.45, 1.2 } do
				local s = hill(q, a, a + 0.16, a + 0.28, a + 0.5) * k
				n.squeeze += s
				n.up += 0.8 * s
				n.frown += 0.3 * s
				n.p -= V3(0, 0.3 * s, 0)
				n.roll += 0.05 * sin(q * 40) * s
			end
			n.sit = if u > 0.15 and u < 0.8 then { lean = 0.4, arm = 1.9, fold = 0.3, splay = 0.6, neck = 0.2, hip = 0.9, knee = 1.1 } else n.sit
		end },
		-- Загляделся в камеру: наклонился, моргнул, отшатнулся.
		{ time = 3, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.25, 0.7, 0.8) * k, u * time
			n.lens, n.gaze = on, 0.9 * max(on, n.gaze)
			n.r += V3(-0.05, -0.12 * h.m, 0) * on
			n.tilt += 0.3 * sin(q * 2.4) * on
			n.frown -= 0.4 * on
			local shy = hill(u, 0.72, 0.8, 0.86, 1) * k
			n.p += V3(0, 0.4, 0.5) * shy
			n.jaw -= 0.5 * shy
		end },
	}
	local TAKE: { any } = {
		-- Корешок вырос перед каюром и протянул цветок. Каюр понюхал, цветок чихнул пыльцой, леший доволен.
		function(h: any, n: any, q: number)
			local on = hill(q, 0.45, 0.8, 2.3, 2.7)
			local puff = hill(q, 1.62, 1.68, 1.76, 1.95)
			n.gift = { grow = ease((q - 0.35) / 0.55) * (1 - ease((q - 2.6) / 0.4)), open = ease((q - 0.95) / 0.22), puff = puff, nod = 0.35 * ring(q - 1.62, 16, 5) + 0.12 * sin(q * 5) }
			n.tilt += 0.34 * h.m * on
			n.neck += 0.1 * on
			n.frown -= 0.45 * on
			n.p += V3(0, -0.4, -0.5) * on
			n.fist += 0.8 * hill(q, 0.4, 0.55, 0.95, 1.1) -- пальцы ведут корешок
			local laugh = hill(q, 1.75, 1.9, 2.35, 2.7)
			n.p += V3(0, 0.2 * sin(q * 23), 0) * laugh
			n.jaw -= (0.35 + 0.2 * sin(q * 23)) * laugh
			n.moss += 0.35 * sin(q * 23 - 1) * laugh
			if q > 0.75 and q < 1.3 then
				n.sit = { lean = -0.25, arm = 1.7, fold = 0.9, splay = 0.3, neck = 0.1, turn = 0.15 * h.m, hip = 0.9, knee = 1.3 } -- отпрянул
			elseif q >= 1.3 and q < 1.62 then
				n.sit = { lean = 0.4, arm = 1.25, fold = 0.5, splay = 0.1, neck = -0.2, hip = 0.9, knee = 1.4 } -- нюхает
			elseif q >= 1.62 and q < 2.1 then
				n.sit = { lean = -0.5, arm = 2.2, fold = 0.6, splay = 1, neck = 0.5, hip = 1.1, knee = 0.6 + 0.3 * sin(q * 34) }
				n.seat += V3(0.2, 1.6 * hill(q, 1.62, 1.72, 1.8, 2.05), -0.5)
			end
		end,
		-- Улей качнулся и ожил: пчёлы сперва на лешего, потом на каюра.
		function(h: any, n: any, q: number)
			local m = h.m
			local on, later = hill(q, 0.35, 0.6, 1.5, 1.75), hill(q, 1.45, 1.75, 5, 5.4)
			n.bees = { on, later }
			local swat = sin((q - 0.7) * 19)
			local arm = hill(q, 0.55, 0.8, 1.5, 1.75)
			n.wave = { arm, swat }
			n.look += 0.3 * swat * arm
			n.tilt += 0.2 * sin((q - 0.7) * 19 - 0.7) * arm
			n.p += V3(0.3 * swat, 0.25 * abs(swat), 0.5) * arm
			n.r += V3(0.1, 0.06 * swat, 0.06 * swat) * arm
			n.frown -= 0.5 * arm
			n.jaw -= 0.4 * arm
			n.moss += 0.5 * swat * arm
			local fun = hill(q, 1.85, 2.05, 2.8, 3.2)
			n.tilt += 0.25 * m * fun
			n.jaw -= 0.25 * fun * (1 + 0.6 * sin(q * 23))
			if q > 0.7 and q < 1.5 then
				n.sit = { lean = 0.15, arm = 1.4, fold = 0.9, neck = 0.25, turn = -1.2 * m, twist = -0.4 * m, hip = 0.8, knee = 1.3 }
			elseif q >= 1.55 and q < 3.6 then
				n.sit = { lean = 0.1 + 0.25 * sin(q * 13), arm = 2.3 + 0.7 * sin(q * 27), fold = 0.6, splay = 0.4 + 0.4 * sin(q * 21), neck = 0.3 * sin(q * 17), turn = 0.9 * sin(q * 8), hip = 0.7 + 0.3 * sin(q * 25), knee = 0.9 }
				n.seat += V3(0.3, 0.8 * abs(sin(q * 12)), 0.2)
			end
		end,
		-- Погрозил пальцем: в моём лесу не гоняют. И дал саням щелбан.
		function(h: any, n: any, q: number)
			local m = h.m
			local on = hill(q, 0.4, 0.68, 1.5, 1.68)
			local w = sin((q - 0.68) * 14)
			local load, snap = hill(q, 1.55, 1.78, 1.86, 1.9), hill(q, 1.86, 1.91, 2.02, 2.3)
			n.scold = { on, w, load, snap }
			n.look += 0.34 * sin((q - 0.68) * 14 - 0.6) * on
			n.frown += 0.45 * on
			n.jaw -= 0.18 * (1 + sin(q * 21)) * on
			n.moss += 0.4 * w * on
			n.p += V3(0, -0.5, -0.4) * on + V3(-0.5 * m * snap, 0, 0)
			n.roll += 0.3 * m * ring(q - 1.9, 17, 5)
			n.yaw += 0.12 * m * ring(q - 1.9, 13, 5)
			n.up += 0.9 * hill(q, 1.9, 1.98, 2, 2.14)
			if q > 0.6 and q < 1.85 then
				n.sit = { lean = 0.2, arm = 1.2, fold = 1.2, splay = 0, neck = -0.35, turn = -0.7 * m, twist = -0.3 * m, hip = 0.9, knee = 1.4 } -- стыдно
			elseif q >= 1.9 and q < 2.4 then
				n.sit = { lean = -0.2, arm = 2.6, fold = 0.2, splay = 0.9, neck = 0.3, tip = -0.5 * m, hip = 0.6 + 0.4 * sin(q * 32), knee = 0.6 }
				n.seat += V3(-0.9, 1.9 * hill(q, 1.9, 2, 2.06, 2.3), 0.3)
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.4
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 6, zoom = 1, fight = { drag = 0.9, sit = 0.6, nose = 0.12, turn = 0.6, sled = 0.8 }, takes = #TAKE, deep = hex("4A3322"),
		low = 4.5, spine = {} :: any,
		grain = { { "Wedge", V3(1, 0.7, 1.2), "6B4A2E" }, { "CornerWedge", V3(0.9, 0.8, 0.9), "7FB83A" }, { "Block", V3(0.35, 0.35, 1.5), "8A6239" }, { "Wedge", V3(0.9, 0.18, 0.6), "A6D94A" }, { "Wedge", V3(0.8, 0.8, 1), "4F7A2C" } } :: any,
		eye = { { 0, 40, 8, 5 }, { 0.2, 47, 7, 5 }, { TOUCH, 44, 8, 6 }, { 0.66, 39, 9, 7 }, { 0.95, 35, 9.5, 8 }, { STOP - 0.05, 26, 9.5, 12 }, { STOP + 0.4, 20, 11, 17 }, { STOP + 1, 17.5, 12.5, 20 } },
		aim = { { 0, 0, 17, -22 }, { 0.2, 0, 21, -21 }, { TOUCH, 0, 18, -15 }, { 0.66, 0, 15, -10 }, { 0.95, 0, 15, -6 }, { STOP - 0.05, 0, 15, -5 }, { STOP + 0.4, 0, 13.2, -6 }, { STOP + 1, 0, 12.2, -6 } },
		wide = { { 0, 50 }, { 0.2, 60 }, { TOUCH, 58 }, { 0.66, 50 }, { 0.95, 46 }, { STOP - 0.05, 40 }, { STOP + 0.4, 38 }, { STOP + 1, 35 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.fist, n.drum, n.ear, n.scratch, n.moss, n.frown, n.squeeze, n.scold, n.wave, n.bees, n.gift = 0, 0, 0, 0, 0, 0, 0, nil, nil, nil, nil
		way.spine.Palm, way.spine.Fist = ARM[if m > 0 then 1 else 2], ARM[if m > 0 then 2 else 1]
		local flip, turn = V3(m, 1, 1), V3(1, m, m)
		n.p, n.r, n.chest = v3(P, t) * flip, v3(R, t) * turn, v3(C, t) * turn
		n.neck, n.head, n.jaw = at(F, t)
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		n.frown = 0.35 * hill(t, 0.2, 0.35, STOP + 0.2, STOP + 0.6)
		-- Кулак в земле: весь дрожит от натуги.
		local strain = hill(t, 0.62, 0.74, STOP - 0.06, STOP + 0.06)
		n.r += V3(0.02 * sin(t * 47), 0, 0.02 * sin(t * 53 + 1)) * strain
		n.moss += 0.5 * sin(t * 26) * strain
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		local q = t - STOP
		if q > 0 then
			local on = ease((q - 0.3) / 0.5)
			n.p += V3(0.12 * sin(live * 1.13), 0.12 * sin(live * 1.9), 0.1 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.02 * sin(live * 1.9 - 0.5), 0.02 * sin(live * 1.13), 0.02 * sin(live * 1.13 + 0.6)) * on
			n.chest += V3(0.035 * sin(live * 1.9 - 0.8), 0, 0) * on
			n.tilt += 0.06 * sin(live * 0.9) * on
			n.gaze = 0.7 * ease((q - 0.25) / 0.4)
			if not h.calm then
				TAKE[h.take](h, n, q)
			end
		end
		if t > FIRST and not h.calm then
			local w, i = (t - FIRST) % ROUND, math.floor(h.seed) % #GESTURE
			while w > GESTURE[i + 1].time + PAUSE do
				w -= GESTURE[i + 1].time + PAUSE
				i = (i + 3) % #GESTURE
			end
			local g = GESTURE[i + 1]
			if w < g.time then
				g.run(h, n, w / g.time, g.time, 1)
			end
		end
		n.p += V3(0, 0, (if h.edge then h.edge[1] else 6.5) / h.K)
	end

	-- Дальняя рука: в прыжке сзади, потом сверху на задок, пальцами через борт.
	local function palm(h: any, t: number, n: any, root: Vector3): any
		local K, m = h.K, h.m
		local x, y, z = at({ { 0, 5, -4, -4 }, { 0.14, 5.5, -5, -1 }, { 0.3, 7, -3, 1 }, { TOUCH, 6, -0.5, -3 }, { 0.6, 4.6, 1.5, -5.5 } }, t)
		local air = hand(root + V3(-m * x, y, z) * K, V3(-m * 0.3, -0.2, -1), V3(0, 1, 0.1), V3(-m, 0.3, 0.4), -0.5)
		local side = -m * h.size.X * 0.36
		local tap = 0
		if n.drum > 0 then
			tap = 0.12 * max(0, sin(h.live * 15)) * n.drum
		end
		local on = hand(V3(side, h.edge[2] + 2.0 * K, h.edge[1] + (if h.two then 3.35 else 3) * K), V3(m * 0.1, -0.2, -1), V3(0, 1, 0.1), V3(-m, 0.7, 0.3), -0.66 + tap - 0.1 * n.squeeze)
		local u = clamp((t - PALM + 0.42) / 0.32, 0, 1) ^ 1.2
		local out = mix(air, on, u)
		out.p += V3(-m * (if h.two then 5 else 2), 2, 0) * sin(pi * u) -- мимо седоков
		out.hold = u
		return out
	end
	-- Где запястье, когда кулак в дороге.
	local function pit(h: any): Vector3
		local x, z = h.m * 5.9 * h.K, h.edge[1] + 0.3 * h.K
		return h.sled:PointToObjectSpace((h.base * CF(x, T.floor(h, x, z) + 2.7 * h.K, z)).Position)
	end
	-- Ближняя: замах над головой, кулак в дорогу, там и едет, пока сани не встанут. Дальше живёт сама.
	local function fist(h: any, t: number, n: any, root: Vector3): any
		local K, m = h.K, h.m
		local live = if h.calm then h.live else t
		local seat = crown(h)
		local x, y, z = at({ { 0, 5, -4, -4 }, { 0.07, 7, -2, 0 }, { 0.15, 7.5, 3.5, 0.5 }, { 0.23, 5.5, 7.2, 0 }, { 0.27, 5, 7, -2.5 }, { 0.34, 4, 1.5, -7.5 }, { 0.4, 3, -5, -6.5 } }, t)
		local swing = at({ { 0, -0.6 }, { 0.14, 0.4 }, { 0.24, 0.8 }, { 0.32, -0.4 } }, t)
		local out = hand(root + V3(m * x, y, z) * K, V3(0, swing, -0.6 + 0.4 * swing), V3(0, 0.5, 1), V3(m, 0.4, 0.6), -1.7)
		local sx, sz = m * 5.9 * K, h.edge[1] + 0.3 * K
		local twist = sin((t - TOUCH) * 21) * hill(t, 0.58, 0.68, STOP - 0.05, STOP)
		local down = pit(h)
		local dig = hand(down, V3(0.12 * twist, -1, -0.15), V3(m * 0.2, 0.15, -1), V3(m, 0.5, 0.5), -1.7)
		out = mix(out, dig, clamp((t - TOUCH + 0.12) / 0.1, 0, 1) ^ 1.2)
		-- Ладонь на дороге рядом с санями: оперся.
		local lean = h.sled:PointToObjectSpace((h.base * CF(sx * 1.02, T.floor(h, sx, sz) + 1.75 * K, sz)).Position)
		local rest = hand(lean, V3(-m * 0.15, -0.3, -1), V3(0, 1, 0), V3(m, 0.7, 0.4), -0.1 + 0.08 * sin(live * 1.3))
		local lift = hill(t, FREE - 0.16, FREE, FREE + 0.02, FREE + 0.18)
		rest.p += V3(0, 1.6 * K * lift, 0)
		out = mix(out, rest, ease((t - FREE + 0.16) / 0.3))
		if n.fist > 0 then
			out = mix(out, hand(V3(m * 12, 11 + 1.4 * sin(live * 7), 5), V3(-m * 0.5, 0.2, -1), V3(0, 1, 0.2), V3(m, -0.3, 0.6), -0.4 - 1.3 * max(n.squeeze, 0.5 + 0.5 * sin(live * 9))), n.fist)
		end
		if n.ear > 0 then
			local head = h.sled:PointToObjectSpace((h.rig:node("Head") * CF(m * 7.6 * K, 0.5 * K, -0.5 * K)).Position)
			out = mix(out, hand(head + V3(m * 1.5, 1.5 * n.scratch, 0), V3(-m, 0.25, -0.1), V3(m * 0.3, 0, -1), V3(m, -0.6, 0.3), -0.9 + 0.35 * n.scratch), n.ear)
		end
		if n.wave and n.wave[1] > 0 then
			local w = n.wave[2]
			out = mix(out, hand(V3(m * (15 + 5 * w), 24 + 3 * w, 6), V3(m * 0.7 * w, 1, -0.2), V3(0, 0, 1), V3(m, -0.5, 0.5), -0.2), n.wave[1])
		end
		if n.scold then
			local on, w, load, snap = n.scold[1], n.scold[2], n.scold[3], n.scold[4]
			out = mix(out, hand(V3(m * (15 + 1.2 * w), 13.5, h.edge[1] + 3), V3(m * (0.25 + 0.55 * w), 1, -0.35), V3(0, 0.3, 1), V3(m, -0.4, 0.6), -0.05), on)
			-- Щелбан: пальцы сжались, распрямились в борт.
			local flick = max(load, snap)
			out = mix(out, hand(V3(m * (h.size.X * 0.5 + 4.6 * K - 0.5 * K * snap), h.edge[2] * 0.75, seat.Z + 2), V3(-m, -0.05, -0.1), V3(0, 1, 0), V3(m * 0.5, 0.8, 0.7), -1.7 * load * (1 - ease(snap * 2))), flick)
		end
		return out
	end

	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		return T.paws(h, t, body, PAWS)
	end
	function way.teeth(h: any, t: number, n: any): ({ [string]: CFrame }, { [string]: number })
		local spec = palm(h, t, n, Vector3.zero)
		local list: any, slack: any = {}, {}
		if spec.hold > 0.2 then
			list.Palm, slack.Palm = h.sled * CF(spec.p), 5 * h.K * (1 - spec.hold)
		end
		if t > TOUCH - 0.08 and t < FREE - 0.16 then
			list.Fist, slack.Fist = h.sled * CF(pit(h)), 4 * h.K * (1 - ease((t - TOUCH + 0.08) / 0.08))
		end
		return list, slack
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local sled, start = h.sled, ease(t / 0.16)
		h.arm = h.arm or (h.rig:node("ArmR1").Position - h.rig:node("ArmR2").Position).Magnitude + (h.rig:node("ArmR2").Position - h.rig:node("ArmR3").Position).Magnitude
		for i, side in { m, -m } do
			local s = if side < 0 then "L" else "R"
			local tip = V3(side * 9.9, 7.9, -8)
			local spec: any
			T.chain(h, pose, body, ARM[if side < 0 then 1 else 2], UP, tip, function(root: Vector3): any
				local r = sled:PointToObjectSpace(root)
				spec = if i == 1 then fist(h, t, n, r) else palm(h, t, n, r)
				if i == 1 and t > TOUCH - 0.02 and t < FREE - 0.16 then -- кулак пашет в дороге: не достаёт, значит, едет к плечу по той же глубине
					local reach, d = 0.97 * h.arm, h.base:VectorToObjectSpace(sled * spec.p - root)
					local flat, most = V3(d.X, 0, d.Z), math.sqrt(max(1, reach * reach - d.Y * d.Y))
					if flat.Magnitude > most then
						spec.p += sled:VectorToObjectSpace(h.base:VectorToWorldSpace(flat.Unit * (most - flat.Magnitude)))
					end
				end
				return { grip = i == 2 and spec.hold >= 1, p = sled * spec.p, pole = sled:VectorToWorldSpace(spec.pole), tip = sled:VectorToWorldSpace(spec.dir), face = sled:VectorToWorldSpace(spec.pole), crest = sled:VectorToWorldSpace(spec.crest), w = start, hold = 0 }
			end)
			local curl = spec.curl
			local drum = if i == 2 and n.drum > 0 then 0.3 * max(0, sin(live * 15)) * n.drum else 0
			pose["Fingers" .. s] = V3(curl + drum, 0, 0)
			pose["Thumb" .. s] = V3(0.6 * curl, side * 0.35 * curl, 0)
			if i == 2 and spec.hold >= 1 and t > PALM then
				h.touch.Palm = { at = (sled * CF(spec.p)).Position, got = V3(0, 0, 0), bone = "Arm" .. s .. "3", far = 0 }
			elseif i == 1 and t > TOUCH and t < FREE - 0.18 then
				h.touch.Fist = { at = (sled * CF(spec.p)).Position, got = V3(0, 0, 0), bone = "Arm" .. s .. "3", far = 0 }
			end
		end
		-- Висячее отстаёт: улей, мох, борода, и брови хмурятся.
		local h2 = T.whip(h, "hive", V3(0.8 * n.r.Z + 0.25 * sin(live * 1.3), -1, 0.5 * n.r.X + 0.35 * hill(t, STOP, STOP + 0.08, STOP + 0.12, STOP + 0.3)), dt, 11, 0.16)
		pose.Hive = V3(clamp(-h2.Z, -0.7, 0.7), 0, clamp(h2.X, -0.7, 0.7))
		pose.MossL, pose.MossR = V3(0.25 * n.moss, 0, 0.12 * n.moss), V3(0.25 * n.moss, 0, -0.12 * n.moss)
		pose.Beard = V3(0.14 * sin(live * 1.9 - 1) - 0.5 * n.chest.X, 0, -0.6 * n.tilt)
		pose.Beard2 = V3(0.2 * sin(live * 1.9 - 1.7) - 0.5 * n.chest.X, 0, -0.3 * n.tilt)
		pose.BrowL, pose.BrowR = V3(0, 0, -0.5 * n.frown), V3(0, 0, 0.5 * n.frown)
		for name, spot in select(2, way.limbs(h, t, n, body)) do
			h.touch[name] = { at = spot.Position, got = spot.Position, bone = name .. "3", far = 0 }
		end
	end

	-----------------------------------------------------------------------
	-- Корни
	-----------------------------------------------------------------------
	local BARK, LIGHT, LEAF = hex("6B4A2E"), hex("8A6239"), { hex("7FB83A"), hex("A6D94A"), hex("5C9A34") }
	local JOINT = 10 -- кусков в корне
	-- born: вылез, snap: лопнул, z: где взял борт в долях длины саней, side: 1 ближний, big: толщина.
	local ROOT: { any } = {
		{ born = TOUCH + 0.05, snap = 0.71, z = 0.12, side = 1, big = 1.3 }, { born = TOUCH + 0.09, snap = 0.73, z = 0.2, side = -1, big = 1.3 },
		{ born = 0.72, snap = 0.93, z = -0.2, side = 1, big = 1.4 }, { born = 0.75, snap = 0.95, z = -0.12, side = -1, big = 1.6 },
		{ born = 0.95, z = 0.3, side = 1, big = 1.55 }, { born = 0.98, z = 0.2, side = -1, big = 2 }, { born = 1.02, z = -0.24, side = 1, big = 1.35 }, { born = 1.05, z = -0.2, side = -1, big = 2 },
	}
	local function curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: number): Vector3
		local v = 1 - u
		return a * v ^ 3 + b * 3 * v * v * u + c * 3 * v * u * u + d * u ^ 3
	end
	local function bark(h: any, i: number, big: number): any
		local p = Make.part(V3(1, 1, 1), h.base, if i % 4 == 0 then LIGHT else BARK, Rig.root, nil, Enum.PartType.Cylinder)
		p.Transparency = 1
		table.insert(h.parts, p)
		return p
	end
	local AXIS = A(0, pi / 2, 0) -- цилиндр лежит вдоль X
	local function roots(h: any, t: number, was: number, n: any)
		h.roots = h.roots or {}
		local X, Z, top = h.size.X * 0.5, h.size.Z, h.edge[2]
		local live = if h.calm then h.live else t
		for k, r in ROOT do
			if t < r.born then
				continue
			end
			local w = h.roots[k]
			local side = r.side * h.m
			local z = r.z * Z
			if not w then
				-- Лопнувший к этому времени уже упал: его куски идут новому.
				local old = if k > 4 then h.roots[k - 4] else nil
				w = { list = old and old.list or {}, leaf = {}, from = T.travel(h, r.born) }
				if old then
					old.list = {}
				end
				for i = #w.list + 1, JOINT do
					w.list[i] = bark(h, i, r.big)
				end
				if not r.snap then
					for i = 1, 3 do
						local p = Make.wedge(V3(0.1, 0.1, 0.1), h.base, LEAF[i], Rig.root)
						p.Transparency = 1
						table.insert(h.parts, p)
						w.leaf[i] = p
					end
				end
				h.roots[k] = w
			end
			if #w.list == 0 or r.snap and t > r.snap + 0.8 then
				continue
			end
			if not w.knot then
				w.knot, w.fat, w.long = {}, {}, {}
				for i = 1, #w.list do
					w.knot[i] = V3(noise(i * 1.7, k, 3), noise(i * 1.9, 7, k), noise(i * 2.3, k, 9)) * 0.7 * r.big -- корень узловатый, не труба
					w.fat[i] = 0.95 + 0.2 * noise(i * 2.7, k * 1.9, 4)
				end
			end
			local gone = T.travel(h, min(t, STOP)) - w.from
			local grow = clamp((t - r.born) / 0.13, 0, 1)
			grow = 1 - (1 - grow) ^ 2
			local squeeze = 0.35 * n.squeeze
			-- Из дороги, где вылез, дугой вверх и вниз на полоз, а там виток с лишним вокруг него.
			local foot = T.lay(h, side * (X + 4.6), -2.6, z + 1.5 + gone).Position
			local taut = clamp(gone / 9, 0, 1)
			local knee = h.base:PointToWorldSpace(V3(side * (X + 5.2 - 1.6 * taut), 6.4 + 0.6 * r.big - 2.4 * taut, z + 2.5 + gone * 0.62))
			local coil = 0.55 + 0.42 * r.big - 0.2 * squeeze -- радиус витка
			local core = V3(side * X * 0.42, 0.85, z)
			local rail = h.sled * (core + V3(side * (coil + 2.6), coil + 3.2, 0.6))
			local hook = h.sled * (core + V3(0, coil, 0))
			local function path(u: number): Vector3
				if u < 0.56 then
					return curve(foot, knee, rail, hook, u / 0.56)
				end
				local a = (u - 0.56) / 0.44
				local turn = a * 2.3 * pi
				return h.sled * (core + V3(-side * coil * sin(turn), coil * math.cos(turn), -a * (2.4 + 1.1 * r.big)))
			end
			local wave = 0.25 * sin(t * 60 + k) * hill(t, r.born + 0.1, r.born + 0.14, STOP - 0.05, STOP)
			local prev = foot
			-- Сани стоят, корень не жмёт: звенья остаются, где были.
			local rest = w.sled and t > STOP + 0.2 and abs(w.squeeze - n.squeeze) < 0.01 and (w.sled.Position - h.sled.Position).Magnitude < 0.03 and (w.sled.LookVector - h.sled.LookVector).Magnitude < 0.003
			if not rest then
				w.sled, w.squeeze = h.sled, n.squeeze
			end
			local torn = if r.snap and t > r.snap then t - r.snap else nil
			for i, p in if rest or torn and torn > 0.8 then {} else w.list do
				local cf: CFrame, size: Vector3
				if torn then
					local c = w.torn and w.torn[i]
					if not c then
						w.torn = w.torn or {}
						local a, b = noise(i * 3.7, k, h.seed), noise(i * 5.1, h.seed, k)
						c = { cf = p.CFrame, size = p.Size, v = h.base:VectorToWorldSpace(V3(side * (6 + 16 * abs(a)), 22 + 36 * abs(b), -26 - 30 * a)), spin = V3(18 * a, 14 * b, 16 * (a - b)) }
						w.torn[i] = c
					end
					cf = CF(c.cf.Position + c.v * torn - V3(0, 60 * torn * torn, 0)) * A(c.spin.X * torn, c.spin.Y * torn, c.spin.Z * torn) * c.cf.Rotation
					size = c.size
					p.Transparency = if torn > 0.7 then 1 else 0
				else
					local u = min(i / #w.list, grow)
					local spot = path(u) + h.base:VectorToWorldSpace(w.knot[i] + V3(wave, 0, 0)) * sin(pi * min(1, u / 0.56))
					local d = spot - prev
					local long = d.Magnitude
					if long > 0.05 then
						local thick = r.big * (w.fat[i] + 0.62 * (1 - min(1, u / 0.7)) - 0.5 * u) * (1 - 0.15 * taut * sin(pi * u)) * (0.4 + 0.6 * grow) * (1 + 0.1 * n.squeeze)
						cf, size = CFrame.lookAt(prev:Lerp(spot, 0.5), spot) * AXIS, V3(long + 0.5 * thick, thick, thick)
						if p.Transparency ~= 0 then
							p.Transparency = 0
						end
					else
						cf, size = CF(spot), V3(0.1, 0.1, 0.1)
						p.Transparency = 1
					end
					prev = spot
				end
				if abs(size.X + size.Y - (w.long[i] or 0)) > 0.04 then
					w.long[i] = size.X + size.Y
					p.Size = size
				end
				p.CFrame = cf
			end
			w.tip = hook
			-- Сани встали: корни пускают листья.
			for i, p in w.leaf do
				local u = clamp((t - STOP - 0.28 - 0.06 * i - 0.04 * k) / 0.22, 0, 1)
				local pop = u * (1 + 0.6 * sin(pi * u))
				local host = w.list[2 + i * 2]
				p.Transparency = if u > 0 then 0 else 1
				p.Size = V3(1.1, 0.16, 1.7) * max(0.05, pop)
				p.CFrame = CF(host.Position + V3(0, 0.45 * r.big, 0)) * h.base.Rotation * A(0.7 + 0.12 * sin(live * 2.3 + i + k), i * 2.1 + k, 0) * CF(0, 0, -0.85 * pop)
			end
			if was < r.born + 0.02 and t >= r.born + 0.02 then
				Fx.burst(CF(foot) * A(0, 0, -0.3 * side), 8, { color = h.ground, color2 = BARK, size = 2.6, life = 0.5, speed = 34, spread = 40, smoke = true, gravity = 60 })
				Sound.play(if r.big > 1.2 then "timber" else "vine", 1.3 - 0.35 * r.big)
				for i = 1, 3 do
					local a, b = noise(i * 3.1, k, 2), noise(i * 4.7, 5, k)
					T.throw(h, t, foot + V3(0, 0.8, 0), h.base:VectorToWorldSpace(V3(side * (10 + 40 * a), 32 + 26 * b, -30)), 0.8 + 0.7 * abs(b))
				end
			elseif r.snap and was < r.snap and t >= r.snap then
				Sound.play("crack", 1.1 - 0.1 * k)
				Fx.shake(2.4)
				Fx.burst(CF(hook), 10, { color = hex("E8C98F"), color2 = LIGHT, size = 1.4, life = 0.4, speed = 46, spread = 90 })
			end
		end
	end

	function way.leave(h: any)
		for k, w in h.roots or {} do
			for _, p in if (ROOT[k].z :: number) > 0 then w.list else {} do
				p.Transparency = 1
			end
			for _, p in if (ROOT[k].z :: number) > 0 then w.leaf else {} do
				p.Transparency = 1
			end
		end
	end

	-- Цветок на корешке, перед лицом каюра.
	local function gift(h: any, t: number, was: number, n: any)
		local g = n.gift
		if not g and not h.gift then
			return
		end
		if not h.gift then
			h.gift = { stem = {}, petal = {} }
			for i = 1, 6 do
				h.gift.stem[i] = bark(h, i, 1)
				h.gift.stem[i].Color = LEAF[3]
			end
			for i = 1, 6 do
				local p = Make.wedge(V3(1, 1, 1), h.base, if i % 2 == 0 then hex("FF7FB0") else hex("FF9FC6"), Rig.root)
				table.insert(h.parts, p)
				h.gift.petal[i] = p
			end
			h.gift.eye = Make.part(V3(1, 1, 1), h.base, hex("FFD93D"), Rig.root, nil, Enum.PartType.Ball)
			table.insert(h.parts, h.gift.eye)
		end
		local grow = g and g.grow or 0
		local m, seat = h.m, crown(h)
		local a = T.lay(h, -m * (h.size.X * 0.5 + 1.6), 0, seat.Z - 6).Position -- с дальней стороны: лица не закрывает
		local d = h.sled * (seat + V3(-m * 2.1, 0.9 + (g and g.nod or 0), -3.3))
		local b, c = a + V3(0, 6, 0), h.sled * V3(-m * 4.4, seat.Y + 3.6, seat.Z - 6)
		local prev, last = a, a
		for i, p in h.gift.stem do
			local spot = curve(a, b, c, d, grow * i / #h.gift.stem)
			local long = (spot - prev).Magnitude
			p.Transparency = if grow > 0.03 then 0 else 1
			if long > 0.02 then
				p.Size, p.CFrame = V3(long + 0.25, 0.6 - 0.05 * i, 0.6 - 0.05 * i), CFrame.lookAt(prev:Lerp(spot, 0.5), spot) * AXIS
			end
			prev, last = spot, prev
		end
		local open = if g then g.open else 0
		local size = grow * (1 + 0.5 * (g and g.puff or 0))
		local face = CFrame.lookAt(prev, h.sled * (h.eye + (h.shove or Vector3.zero)))
		h.gift.eye.Size, h.gift.eye.CFrame, h.gift.eye.Transparency = Vector3.one * max(0.05, 1.1 * size), face, if grow > 0.03 then 0 else 1
		for i, p in h.gift.petal do
			p.Transparency = if grow > 0.03 then 0 else 1
			p.Size = V3(1, 0.3, 1.6) * max(0.05, size)
			p.CFrame = face * A(0, 0, i / 6 * 2 * pi) * A(1.35 - 1.25 * open, 0, 0) * CF(0, 0.4 * size, 0) * A(-pi / 2, 0, 0) * CF(0, 0, -0.75 * size)
		end
		if g and g.puff > 0.5 and (h.puffed or 0) <= 0.5 then
			Sound.play("sneeze", 1.5)
			Fx.burst(face * A(-pi / 2, 0, 0), 16, { color = hex("FFE27A"), color2 = hex("FFF6D0"), size = 1.6, life = 0.8, speed = 22, spread = 45, smoke = true })
		end
		h.puffed = g and g.puff or 0
	end

	-- Пчёлы: восемь, круги разные, жёлто-чёрные.
	local function bees(h: any, t: number, n: any)
		if not n.bees and not h.bees then
			return
		end
		if not h.bees then
			h.bees = {}
			for i = 1, 8 do
				local a = Make.part(V3(0.9, 0.9, 1.3), h.base, hex("FFC93D"), Rig.root, nil, Enum.PartType.Ball)
				local b = Make.part(V3(0.95, 0.95, 0.35), h.base, hex("2B2118"), Rig.root)
				table.insert(h.parts, a)
				table.insert(h.parts, b)
				h.bees[i] = { a, b }
			end
			Sound.play("bees", 1)
		end
		local one, two = 0, 0
		if n.bees then
			one, two = n.bees[1], n.bees[2]
		end
		local hive = (h.rig:node("Hive") * CF(0, -2.6 * h.K, 0)).Position
		local face, head = (h.rig:node("Head") * CF(0, 1.5 * h.K, -3 * h.K)).Position, h.sled * crown(h)
		for i, b in h.bees do
			local s, late = t * (5 + 0.7 * (i % 4)) + i * 2.4, clamp(1.5 * one - 0.06 * i, 0, 1)
			local move = clamp(1.4 * two - 0.05 * i, 0, 1)
			local on = max(late, move)
			local wide = 6.5 * h.K * (1 - move) + 3.4 * move
			local orbit = V3(wide * cos(s), wide * 0.35 * sin(s * 1.7 + i), wide * 0.8 * sin(s))
			local spot = hive:Lerp(face:Lerp(head + V3(0, 0.8, 0), ease(move)), ease(on)) + orbit * on
			local ahead = V3(-sin(s), 0.35 * cos(s * 1.7 + i), 0.8 * cos(s))
			b[1].Transparency, b[2].Transparency = if on > 0.05 then 0 else 1, if on > 0.05 then 0 else 1
			b[1].CFrame = CFrame.lookAt(spot, spot + ahead)
			b[2].CFrame = b[1].CFrame
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		local mid = n.p.Z * K
		local fx, fz = m * 5.9 * K, h.edge[1] + 0.3 * K
		if was < STOP + 0.1 then
			T.rut(h, t, "fist", TOUCH, fx, fz, 2.6 * K)
			T.berm(h, t, "fistA", TOUCH, fx, fz, 1.7 * K, 2.2)
			T.berm(h, t, "fistB", TOUCH, fx, fz, -1.7 * K, 2)
		end
		roots(h, t, was, n)
		gift(h, t, was, n)
		bees(h, t, n)
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > TOUCH and t < STOP + 0.02 then
			T.spray(h, t, was, 46, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local from = if i % 3 > 0 then T.lay(h, fx + 2 * side, 0.6, fz - 2) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if i % 3 > 0 then V3(side * (14 + 30 * a), 36 + 34 * b, -28 + 30 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), 0.6 + 0.9 * abs(c)
			end)
		end
		if now(0.14) then
			Sound.play("roar", 0.75)
			Fx.burst(T.lay(h, 0, 0.8, mid + 5 * K), 14, { color = h.ground, color2 = LEAF[1], size = 4.5, life = 0.5, speed = 36, spread = 70, smoke = true })
		elseif now(TOUCH) then
			Sound.play("smash", 0.6)
			Sound.play("crash", 0.8)
			Fx.shake(6)
			T.crack(h, T.lay(h, fx, 0, fz - 3), 7, 13)
			Fx.burst(T.lay(h, fx, 0.6, fz), 18, { color = h.ground, color2 = LEAF[1], size = 5, life = 0.55, speed = 48, spread = 75, smoke = true })
			for i = 1, 10 do
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				T.throw(h, t, T.lay(h, fx, 1, fz).Position, h.base:VectorToWorldSpace(V3(70 * a, 34 + 34 * abs(b), -30 + 40 * b)), 0.8 + abs(b))
			end
		elseif now(PALM) then
			Sound.play("creak", 0.8)
			Sound.play("land", 0.8)
			Fx.shake(3)
		elseif now(STOP) then
			Fx.shake(5)
			Sound.play("smash", 0.7)
			Sound.play("timber", 0.8)
			for i = 1, min(2, #h.pets) do
				local p = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
				T.crack(h, T.lay(h, p.X, 0, p.Z), 3, 6)
			end
			-- С рогов посыпались листья.
			Fx.burst(h.rig:node("Head") * CF(0, 9 * K, 0), 16, { color = LEAF[1], color2 = LEAF[2], size = 1.5, life = 1.6, speed = 14, spread = 90, gravity = 12 })
		end
		if h.take == 3 and now(STOP + 1.9) then
			Sound.play("boing", 0.9)
			Fx.shake(3)
			Fx.burst(h.sled * CF(m * h.size.X * 0.5, h.edge[2] * 0.7, crown(h).Z), 8, { color = Color3.new(1, 1, 1), color2 = LIGHT, size = 1.6, life = 0.3, speed = 36, spread = 70 })
		elseif h.take == 1 and now(STOP + 0.95) then
			Sound.play("boing", 1.6)
		end
		T.soar(h, t)
		T.grow(h, t)
	end
	return way
end
