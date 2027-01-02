--!strict
-- Кракен. Взлетает зонтом, все щупальца наружу, и шлёпает их на сани одно за другим: ближнее на борт, дальнее через сани на нос, третье обнимает корму.
-- Остальными пяти тормозит: присоски липнут к дороге и отрываются по одной. Меховая тяжёлая мантия на остановке кидается вперёд и догоняет тело.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, clamp, max, min, noise = math.sin, math.pi, math.abs, math.clamp, math.max, math.min, math.noise

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring

	-- Где конец последнего звена и куда в покое глядят присоски, правая сторона.
	local LAST = { A = V3(4.86, 3.42, -5.84), B = V3(10.43, 14.36, -3.48), C = V3(8.77, 4.85, 1.73), D = V3(7.85, 4.32, 12.06) }
	local FACE = { A = { V3(-0.4, -0.6, 0.5), V3(0, -1, 0), V3(0, -1, 0) }, B = { V3(0.3, -1, -0.1), V3(1, -0.18, -0.24), V3(1, -0.18, -0.24) }, C = { V3(-0.5, -0.8, 0), V3(0, -1, 0), V3(0, -1, 0) }, D = { V3(-0.3, -0.85, -0.5), V3(0, -1, 0), V3(0, -1, 0) } }
	local FAT = 1.25 -- от середины щупальца до присосок

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 4.4, 5.6 }, { 0.12, 0, 3.7, 7.2 }, { 0.22, 0, 6.2, 8.6 }, { 0.34, 0, 8.4, 8.8 }, { TOUCH, 0, 7.8, 8 }, { 0.58, 0.1, 5.8, 7.2 }, { 0.72, 0, 4, 7 }, { 0.82, -0.1, 3, 6.6 }, { 0.94, 0.15, 3.9, 6.2 }, { 1.1, -0.15, 3.4, 5.9 },
		{ STOP, 0, 3.3, 5.8 }, { STOP + 0.13, 0, 4.3, 5.1 }, { STOP + 0.3, -0.1, 3.4, 5.6 }, { STOP + 0.48, -0.3, 4.1, 5.3 }, { STOP + 0.7, -0.4, 4.1, 5.2 }, { STOP + 1, -0.4, 4.2, 5.1 },
	}
	local R = {
		{ 0, 0, 0, 0 }, { 0.12, -0.32, 0.06, 0 }, { 0.24, 0.32, 0.04, 0.05 }, { 0.36, 0.42, -0.04, 0 }, { 0.5, 0.2, -0.08, -0.06 }, { 0.62, 0.05, 0.08, 0.07 }, { 0.76, 0.12, 0.03, -0.05 }, { 0.92, 0.3, -0.07, 0.06 }, { 1.1, 0.26, 0.07, -0.06 },
		{ STOP, 0.3, 0, 0 }, { STOP + 0.14, -0.26, 0, 0 }, { STOP + 0.32, 0.12, 0, 0.03 }, { STOP + 0.5, -0.05, -0.1, -0.02 }, { STOP + 0.75, -0.1, -0.2, 0 }, { STOP + 1, -0.1, -0.22, 0 },
	}
	local MANTLE = {
		{ 0, 0.1 }, { 0.14, 0.32 }, { 0.26, 0.46 }, { 0.38, 0.1 }, { 0.5, -0.18 }, { 0.66, 0.12 }, { 0.8, -0.3 }, { 0.94, 0.22 }, { 1.1, 0.08 }, { STOP, 0.18 }, { STOP + 0.09, 0.05 }, { STOP + 0.21, -0.52 }, { STOP + 0.4, 0.2 }, { STOP + 0.58, -0.12 }, { STOP + 0.78, 0.04 }, { STOP + 1, 0 },
	}
	-- Голова, пасть.
	local F = { { 0, 0, -0.2 }, { 0.14, 0.12, 0 }, { 0.28, 0, -0.75 }, { 0.44, -0.12, -0.9 }, { 0.6, 0, -0.2 }, { 0.8, -0.12, -0.5 }, { 0.95, 0, -0.15 }, { STOP, 0, -0.4 }, { STOP + 0.15, -0.16, -0.7 }, { STOP + 0.35, 0.05, -0.1 }, { STOP + 0.8, -0.05, -0.12 } }
	local PITCH = { { TOUCH, 0 }, { TOUCH + 0.07, 0.2 }, { TOUCH + 0.15, 0.1 }, { TOUCH + 0.22, 0.17 }, { 0.8, 0.12 }, { 0.95, 0.17 }, { STOP - 0.08, 0.15 }, { STOP + 0.04, 0.22 }, { STOP + 0.2, -0.02 }, { STOP + 0.36, 0.1 }, { STOP + 0.54, 0.05 }, { STOP + 0.8, 0.07 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.7 }, { STOP + 0.42, 0.1 }, { STOP + 0.6, 0 } }

	-- Куда шлёпает каждое: когда, сколько летит. N ближнее к камере, F дальнее.
	local HIT = { BN = TOUCH, BF = 0.58, AF = 0.68, AN = 0.8, CF = 0.87, CN = 0.93, DN = 1, DF = 1.06 }
	-- Где лежит на дороге: вбок и назад от тела, studs, и куда вытянуто.
	local SPAN: any = { A = { 15.5, -11, 0.9, -0.45 }, C = { 17.5, 13, 0.7, 0.7 }, D = { 11, 24, 0.3, 0.9 } }
	local SPANZ: any = { A = -6, B = -3, C = 6, D = 14 } -- где примерно локоть: там меряется дорога
	local SWING = { B = 0.29, A = 0.27, C = 0.3, D = 0.32 }
	local REST = { AN = 0.5, CF = 0.42, CN = 0.6, DN = 0.36, DF = 0.52 } -- когда после остановки переступает поудобнее

	-- Затеи: want[щупальце] = { вес, куда }. Точка в осях саней, studs.
	local function bend(p: Vector3, pole: Vector3, tip: Vector3, face: Vector3): any
		return { p = p, pole = pole, tip = tip, face = face }
	end
	-- Голова каюра сейчас, в осях саней.
	local function crown(h: any): Vector3
		local s = h.shove or Vector3.zero
		return V3(h.eye.X, h.eye.Y - 1.1, h.eye.Z + 1.2) + s + V3(0, 1.5, 0)
	end
	local GESTURE: { any } = {
		-- Барабанит кончиком по борту, волной.
		{ time = 2.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.15, 0.85, 1) * k, u * time
			n.drum = on
			n.roll += 0.03 * h.m * max(0, sin(q * 15)) * on
			n.tilt -= 0.22 * h.m * on
			n.look += 0.2 * h.m * on
		end },
		-- Помахал зрителю.
		{ time = 2.7, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.22, 0.78, 1) * k, u * time
			local w = sin(q * 9)
			n.want.AN = { on, bend(V3(h.m * (15 + 2 * w), 17, 4), V3(h.m, -0.4, 0.4), V3(h.m * (0.5 * w), 1, -0.3), V3(h.m, 0, -0.7)) }
			n.look -= 0.35 * h.m * on
			n.tilt += 0.16 * w * on
			n.sit = if on > 0.6 then { lean = 0.1, arm = 1.7, fold = 0.8, neck = 0.1, turn = 0.9 * h.m, hip = 0.8, knee = 1.2 } else n.sit
		end },
		-- Ку-ку: закрыл глаза щупальцами и распахнул.
		{ time = 3.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			local on, open = hill(q, 0, 0.45, 2.9, 3.4) * k, hill(q, 1.55, 1.68, 2.5, 2.8)
			n.eyes = { on, open }
			n.p += V3(0, 0.2, -0.5) * on + V3(0, 0.3, -0.5) * open * k
			n.neck -= 0.12 * on - 0.12 * open * k
			n.jaw -= 0.75 * open * k
			n.mantle -= 0.22 * ring(q - 1.6, 13, 3.5) * k
			n.sit = if open > 0.4 then { lean = -0.1, arm = 2.8, fold = 0.1, splay = 0.8, neck = 0.3, hip = 0.7, knee = 0.7 } elseif on > 0.6 then { lean = 0.2, arm = 1.5, fold = 0.8, neck = 0.3, turn = -1.2 * h.m, twist = -0.4 * h.m, hip = 0.8, knee = 1.3 } else n.sit
			n.seat += V3(0, 2.2, 0.5) * hill(q, 1.58, 1.68, 1.8, 2.05) * k
		end },
		-- Стиснул сани: скрипят, каюр подскакивает.
		{ time = 2.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			for _, a in { 0.35, 1.05 } do
				local s = hill(q, a, a + 0.18, a + 0.3, a + 0.55) * k
				n.squeeze += s
				n.up += 0.7 * s
				n.squash -= 0.7 * hill(q, a + 0.08, a + 0.2, a + 0.26, a + 0.5) * k
				n.mantle += 0.12 * s
				n.p -= V3(0, 0.35 * s, 0)
			end
			n.roll += 0.05 * sin(q * 40) * n.squeeze
			n.jaw += 0.1 * n.squeeze
		end },
	}
	local TAKE: { any } = {
		-- Чпок: присоска на макушку, тянет каюра вверх и отпускает.
		function(h: any, n: any, q: number)
			local down, pull = ease((q - 0.5) / 0.24), ease((q - 0.86) / 0.3) * (1 - ease((q - 1.2) / 0.05))
			local free = ease((q - 1.2) / 0.14)
			local off = ease((q - 1.85) / 0.4)
			local top = crown(h) + V3(0, (FAT + 0.4) * h.K + 5 * (1 - down) + 3.5 * free, 2.5 * (1 - down))
			-- Дальним: оно идёт сверху из-за спины и не закрывает морду.
			n.want.BF = { ease((q - 0.42) / 0.2) * (1 - off), bend(top, V3(-h.m, 1, 0.2), V3(h.m * 0.5, 0.5 + 0.8 * free, -0.8), V3(0, -1, 0)) }
			n.seat += V3(0, 3 * pull, 0)
			n.squash += 1.1 * hill(q, 1.24, 1.32, 1.36, 1.6) + 0.35 * hill(q, 0.72, 0.76, 0.78, 0.86)
			n.p += V3(-0.3 * h.m, 0.5 * pull, 0)
			n.tilt += 0.25 * h.m * hill(q, 0.4, 0.7, 1.9, 2.3)
			-- Отлипает не сразу: тянет рывками, сам раскачивается.
			local tug = sin((q - 0.86) * 21) * hill(q, 0.86, 0.95, 1.18, 1.25)
			n.seat += V3(0.5 * sin(q * 17) * pull, 1.1 * tug, 0)
			n.p += V3(0.35 * sin(q * 10), 0.45 * tug, -0.2 * tug)
			n.r += V3(0.12 * tug, 0.08 * sin(q * 10), 0.1 * sin(q * 10 - 0.5)) * hill(q, 0.5, 0.8, 1.3, 1.6)
			n.up += 0.5 * max(0, tug)
			n.mantle += 0.25 * tug
			if q > 0.72 and q < 1.25 then
				n.sit = { lean = 0.05, arm = 1.7 + 0.4 * sin(q * 31), fold = 0.2, splay = 1, neck = 0.1, hip = 0.15 + 0.5 * sin(q * 27), knee = 0.4 + 0.3 * sin(q * 33) } -- машет и болтает ногами
			elseif q >= 1.25 and q < 1.65 then
				n.sit = { lean = 0.35, arm = 1.6, fold = 1.3, splay = 0.1, neck = -0.4, hip = 0.9, knee = 1.4 } -- трёт макушку
			end
			local laugh = hill(q, 1.35, 1.5, 2.1, 2.5)
			n.p += V3(0, 0.16 * sin(q * 24), 0) * laugh
			n.mantle += 0.09 * sin(q * 24 - 1) * laugh
			n.jaw -= (0.3 + 0.2 * sin(q * 24)) * laugh
		end,
		-- Постучал по дальнему плечу. Каюр обернулся, там никого. А с другой стороны ему машут.
		function(h: any, n: any, q: number)
			local m = h.m
			local on = hill(q, 0.4, 0.62, 1.06, 1.24)
			local tap = max(hill(q, 0.68, 0.74, 0.76, 0.84), hill(q, 0.86, 0.92, 0.94, 1.04))
			local s = h.shove or Vector3.zero
			n.want.BF = { on, bend(V3(-m * ((if h.two then 7.3 else 6.47) - 0.8 * tap), h.eye.Y + (if h.two then 5.8 else 4.02) - 0.9 * tap, h.eye.Z + 4.2 + s.Z), V3(-m, 1, 0.3), V3(m * 0.34, -0.42 - 0.5 * tap, -0.8), V3(m * 0.6, -1, 0)) }
			local hi = hill(q, 1.05, 1.35, 2.2, 2.6)
			n.want.AN = { hi, bend(V3(m * 8.5, 12 + 0.8 * sin(q * 13), 3.5), V3(m, -0.6, 0.6), V3(m * 0.6 * sin(q * 13), 1, -0.5), V3(-m * 0.4, 0, -1)) }
			n.squash += 0.25 * tap
			n.look += (0.25 * on - 0.2 * hi) * m
			n.tilt += 0.24 * hi * m
			if q > 0.74 and q < 1.5 then
				n.sit = { lean = 0.05, arm = 1.6, fold = 0.9, neck = 0.1, turn = 1.35 * m, twist = 0.6 * m, hip = 0.8, knee = 1.3 }
				n.spin = 0.7
			elseif q >= 1.5 and q < 2.1 then
				n.sit = { lean = -0.2, arm = 2.8, fold = 0.1, splay = 0.9, neck = 0.2, turn = -1 * m, twist = -0.3 * m, hip = 0.5 + 0.3 * sin(q * 36), knee = 0.6 }
				n.seat += V3(-0.4, 2.4 * hill(q, 1.5, 1.6, 1.72, 1.95), 0.5)
			end
		end,
		-- Надулся и плюнул желе.
		function(h: any, n: any, q: number)
			local load, spit = hill(q, 0.45, 0.92, 0.96, 1.05), hill(q, 0.99, 1.06, 1.16, 1.5)
			n.r += V3(0.3 * load - 0.14 * spit, 0, 0)
			n.p += V3(0, 0.7 * load + 0.1 * spit, 0.9 * load - 0.2 * spit)
			n.mantle += 0.3 * load - 0.5 * hill(q, 1.03, 1.12, 1.18, 1.4) + 0.15 * ring(q - 1.35, 14, 4)
			n.neck += 0.05 * load - 0.12 * spit
			n.jaw += 0.35 * load - 1.1 * spit
			n.flutter = 1.4 * spit
			if q > 0.55 and q < 1.02 then
				n.sit = { lean = 0, arm = 2.2, fold = 0.9, splay = 0.2, neck = 0.3, turn = -1.2 * h.m, twist = -0.4 * h.m, hip = 0.7, knee = 1.3 }
			elseif q >= 1.02 and q < 1.5 then
				n.sit = { lean = -0.5, arm = 2.6, fold = 0.2, splay = 1, neck = 0.5, turn = -0.8 * h.m, hip = 1.1, knee = 0.4 + 0.3 * sin(q * 30) }
				n.seat += V3(0.2, 0.9, 1.5) * spit
			elseif q >= 1.5 and q < 2.3 then
				n.sit = { lean = 0.2, arm = 2.2 + 0.35 * sin(q * 19), fold = 1.2, splay = 0.1, neck = -0.3, turn = 0.35 * sin(q * 26), hip = 0.8, knee = 1.3 } -- отряхивается
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.2
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 5.2, zoom = 1.12, fight = { drag = 1.5, sit = 0.9, nose = 0.2, turn = 0.7, sled = 1 }, takes = #TAKE, deep = Color3.fromHex("C2215C"),
		grain = { { "Ball", V3(1, 1, 1), "FF5C8A" }, { "Wedge", V3(0.9, 0.45, 1), "FFC4E6" }, { "Cylinder", V3(0.45, 1.2, 1.2), "FFF3E0" }, { "CornerWedge", V3(0.9, 0.6, 0.9), "EA8CB7" }, { "Ball", V3(0.75, 0.75, 0.75), "5FE0B8" }, { "Wedge", V3(1, 0.6, 1.3), "FFD5ED" }, { "Ball", V3(0.6, 0.6, 0.6), "FFE04A" } } :: any,
		-- Мантия высокая, сани между щупалец: камера чуть дальше и выше, к концу спереди.
		eye = { { 0, 33, 8, 6 }, { 0.2, 39, 7, 7 }, { TOUCH, 37, 8, 6 }, { 0.66, 34, 9, 5 }, { 0.95, 32, 9.5, 6 }, { STOP - 0.05, 23, 9.5, 10 }, { STOP + 0.4, 18.5, 11, 14 }, { STOP + 1, 16.5, 13.5, 17 } },
		aim = { { 0, 0, 13, -10 }, { 0.2, 0, 17, -15 }, { TOUCH, 0, 17, -12 }, { 0.66, 0, 15, -7 }, { 0.95, 0, 14, -3 }, { STOP - 0.05, 0, 13, -3 }, { STOP + 0.4, 0, 13.5, -6 }, { STOP + 1, 0, 13.4, -6 } },
		wide = { { 0, 36.5 }, { 0.2, 50.3 }, { TOUCH, 50.5 }, { 0.66, 42.6 }, { 0.95, 39.6 }, { STOP - 0.05, 32.8 }, { STOP + 0.4, 32.8 }, { STOP + 1, 30.2 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.want, n.mantle, n.squeeze, n.drum, n.flutter = {}, (at(MANTLE, t)), 0, 0, 0
		local flip, turn = V3(m, 1, 1), V3(1, m, m)
		n.p, n.r = v3(P, t) * flip, v3(R, t) * turn
		n.neck, n.jaw = at(F, t)
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		-- Тормозит рывками: какая присоска оторвалась, в ту сторону и качнуло.
		local strain = hill(t, 0.78, 0.9, STOP - 0.06, STOP + 0.06)
		n.p += V3(0.22 * sin(t * 29), 0.16 * sin(t * 37 + 1), 0) * strain
		n.r += V3(0.03 * sin(t * 33), 0.05 * sin(t * 25), 0.07 * sin(t * 29 + 0.6)) * strain
		n.roll = 0.07 * sin(t * 21) * strain + 0.1 * m * (ring(t - TOUCH, 24, 8) - ring(t - HIT.BF, 24, 8))
		n.yaw = 0.07 * m * (ring(t - TOUCH, 15, 6) - ring(t - HIT.BF, 15, 6))
		n.up = 0.8 * hill(t, HIT.AF, HIT.AF + 0.05, HIT.AF + 0.07, HIT.AF + 0.22)
		n.look = 0.2 * m * strain - 0.18 * m * ease((t - STOP) / 0.6)
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		local q = t - STOP
		if q > 0 then
			local on = ease(q / 0.5)
			n.p += V3(0.2 * sin(live * 1.13), 0.2 * sin(live * 2), 0.12 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.025 * sin(live * 2 - 0.5), 0.03 * sin(live * 1.13), 0.035 * sin(live * 1.13 + 0.6)) * on
			n.mantle += 0.07 * sin(live * 2 - 1) * on
			n.jaw -= 0.08 * (1 + sin(live * 2 - 1.3)) * on
			n.tilt = 0.07 * sin(live * 0.9) * on
			n.look += 0.1 * sin(live * 0.7) * on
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
		n.p += V3(0, 0, (if h.size then h.size.Z / 2 else 6.5) / h.K)
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m = h.K, h.m
		local live = if h.calm then h.live else t
		local start, first = ease(t / 0.24), h.first or {} -- из бега
		local function set(name: string, r: Vector3)
			pose[name] = ((first[name] or Vector3.zero) :: Vector3):Lerp(r, start)
		end
		set("Mantle", V3(n.mantle, 0.05 * sin(live * 1.1), -0.5 * n.r.Z))
		set("Crown", V3(1.25 * n.mantle + 0.05 * sin(live * 2 - 1.6), 0, 0.06 * sin(live * 1.6)))
		local limp = clamp(1 - (t - 0.3) / 0.5, 0, 1)
		for side = -1, 1, 2 do
			local s = if side < 0 then "L" else "R"
			set(`Fin{s}1`, V3(-0.4 * n.mantle, 0, side * (0.5 * limp + 0.16 * sin(live * 3.1) - 0.5 * n.mantle)))
			for i, b in { "B", "C" } do -- усы у пасти
				local wave = 0.16 * sin(live * (3 + i) + i * 2 + side) + n.flutter * 0.3 * sin(live * 27 + i + side)
				set(`Beard{b}{s}`, V3(0.35 * clamp(-n.jaw, 0, 1) + wave, side * 0.25 * clamp(-n.jaw, 0, 1), 0.5 * wave))
			end
		end

		local sled, stern, deck = h.sled, h.size.Z / 2, FAT * K
		local base = h.base
		local speed = (h.v or 60) * T.share(h, t)
		local mid = n.p.Z * K -- тело позади саней
		for i, id in { "BN", "BF", "AF", "AN", "CN", "CF", "DN", "DF" } do
			local kind = string.sub(id, 1, 1)
			local side = if string.sub(id, 2, 2) == "N" then m else -m
			local s = if side < 0 then "L" else "R"
			local names = { "Tent" .. kind .. s, "Tent" .. kind .. s .. "2", "Tent" .. kind .. s .. "3" }
			local mirror = V3(side, 1, 1)
			local face, home = {}, (FACE :: any)[kind]
			for k = 1, 3 do
				face[k] = home[k] * mirror
			end
			local hit, fly = (HIT :: any)[id], (SWING :: any)[kind]
			local u = clamp((t - hit + fly + (if id == "BN" then 0.05 else 0.03)) / fly, 0, 1) ^ (if kind == "B" then 1 else 1.25)
			local road = false
			local grip: Vector3? = nil
			local got = T.chain(h, pose, body, names, face, (LAST :: any)[kind] * mirror, function(root: Vector3): any
				-- В воздухе: зонтом. Замах за голову, щупальца отстают от тела.
				local x, y, z
				if kind == "B" then
					x, y, z = at({ { 0, 4.5, 6.5, 1 }, { 0.16, 5.6, 5, 3 }, { 0.28, 5, 7.6, 0.6 }, { 0.38, 4.6, 7.2, -2.6 }, { 0.6, 3.5, 7, -4.4 } }, t)
				elseif kind == "A" then
					x, y, z = at({ { 0, 2.5, -2.5, -4 }, { 0.14, 4.4, -1.4, -3 }, { 0.3, 4.6, 0.6, -4 }, { 0.5, 4.4, 2.6, -4.2 }, { 0.8, 4, 1, -4 } }, t)
				elseif kind == "C" then
					x, y, z = at({ { 0, 5.5, -2, 1 }, { 0.14, 5, -2.8, 3.5 }, { 0.32, 7, 3.4, 1 }, { 0.55, 6.6, 4.6, 0.5 }, { 0.9, 6.6, 2.8, 0 } }, t)
				else
					x, y, z = at({ { 0, 3.5, -2.6, 5 }, { 0.14, 3.2, -2.8, 6.5 }, { 0.32, 4.2, -2.4, 7.4 }, { 0.6, 4.6, 1.6, 7.2 }, { 1, 4, 2, 7 } }, t)
				end
				local fly = base:PointToObjectSpace(root) + V3(x * side, y, z) * K
				fly = V3(fly.X, max(fly.Y, T.floor(h, fly.X, fly.Z) + 1.6 * K), fly.Z)
				local air = bend(base * fly, base:VectorToWorldSpace(V3(side, 0.35, 0.3)), base:VectorToWorldSpace(V3(side * 0.6, 0.7, if kind == "D" then 0.8 else 0.2)), base:VectorToWorldSpace(if kind == "B" then V3(-side * 0.4, -0.5, -1) else V3(0, -0.8, -0.8)))
				-- Цель
				local goal
				if id == "BN" or id == "BF" then
					local press = 0.35 * n.squeeze + 0.14 * ring(t - hit, 30, 9)
					local f = if id == "BN" then V3(-side * 0.2, -1, -0.45).Unit else V3(-side, -0.4, 0).Unit
					local rail = if id == "BN" then V3(side * 2.2, h.edge[2] - 0.1, h.edge[1] - 0.2) else V3(side * 3, 4.8, -stern + 5.4)
					local tap = if id == "BN" then n.drum * max(0, sin(live * 15)) else 0
					local tip = if id == "BN" then V3(-side, -0.3 + 1.1 * tap + 0.18 * (1 - ease((t - hit - 0.02) / 0.16)), 0.12) else V3(side * 0.12, -0.2, -1)
					grip = (sled * CF(rail)).Position
					goal = bend((sled * CF(rail - f * (deck - press))).Position, sled:VectorToWorldSpace(if id == "BN" then V3(side, 0.05, 0.9) else V3(side * 0.6, 1, 0.3)), sled:VectorToWorldSpace(tip), sled:VectorToWorldSpace(f))
				elseif id == "AF" then
					local spot = V3(-side * 1.2, 3.4, stern)
					grip = (sled * CF(spot)).Position
					goal = bend((sled * CF(spot + V3(0, 0, deck - 0.4 * n.squeeze))).Position, sled:VectorToWorldSpace(V3(side * 0.7, -0.35, -0.7)), sled:VectorToWorldSpace(V3(-side, 0.4 + 0.12 * sin(live * 2.6), -0.35)), sled:VectorToWorldSpace(V3(0, -0.1, -1)))
				else
					road = true
					-- Присоска прилипла, дорога уносит её назад, чпок, снова вперёд.
					local go = hill(t, hit, hit + 0.05, STOP - 0.06, STOP + 0.02)
					local ph = ((t - hit) * 5.5) % 1
					local slip = if ph < 0.62 then ph / 0.62 else 1 - ease((ph - 0.62) / 0.38)
					local drag = min(4.5, speed * 0.11) * slip * go
					local hop = 0.7 * K * sin(pi * clamp((ph - 0.62) / 0.38, 0, 1)) * go * min(1, speed / 25)
					local far = ease((t - STOP - ((REST :: any)[id] or 0.4)) / 0.24)
					local step = (REST :: any)[id] and sin(pi * clamp((t - STOP - (REST :: any)[id]) / 0.24, 0, 1)) or 0
					local px = SPAN[kind][1] + (if kind == "D" then 2 else -1) * far
					local pz = SPAN[kind][2] - 1.5 * far
					local z = mid + pz + drag
					local y = T.floor(h, side * px, z) + deck + 0.2 * K + hop + 0.9 * K * step
					grip = (base * CF(side * px, y - deck, z)).Position
					local curl = 0.35 + 0.3 * sin(live * 1.7 + i) * ease((t - STOP) / 0.6) + 0.3 * slip * go
					goal = bend((base * CF(side * px, y, z)).Position, base:VectorToWorldSpace(V3(side, 0.2, 0)), base:VectorToWorldSpace(V3(side * SPAN[kind][3], curl, SPAN[kind][4])), base:VectorToWorldSpace(V3(0, -1, 0)))
				end
				local b = if u >= 1 then goal else bend(air.p:Lerp(goal.p, u), air.pole:Lerp(goal.pole, u), air.tip:Lerp(goal.tip, u), air.face:Lerp(goal.face, u))
				local w = n.want[id]
				if w and w[1] > 0 then
					local k, g = w[1], w[2]
					local over = 1.2 * K * sin(pi * k) -- по дуге, не сквозь борт
					b = bend(b.p:Lerp((sled * CF(g.p)).Position, k) + V3(0, over, 0) + sled.RightVector * (if id == "BF" then side * over * 1.2 else 0), b.pole:Lerp(sled:VectorToWorldSpace(g.pole), k), b.tip:Lerp(sled:VectorToWorldSpace(g.tip), k), b.face:Lerp(sled:VectorToWorldSpace(g.face), k))
					road, grip = road and k < 0.02, if k < 0.02 then grip else nil
				end
				if n.eyes and kind == "A" and n.eyes[1] > 0 then
					local on, open = n.eyes[1], n.eyes[2]
					local head = body * CF(0, 6.6 * K, -(4.6 + 1.2) * K)
					local p = (head * CF(side * (2.1 + 5 * open) * K, (1.5 * open) * K, -0.4 * K * open)).Position
					b = bend(b.p:Lerp(p, on), b.pole:Lerp(base:VectorToWorldSpace(V3(side, -0.6, -0.4)), on), b.tip:Lerp(base:VectorToWorldSpace(V3(side * (-0.5 + 1.6 * open), 0.8, -0.2)), on), b.face:Lerp(base:VectorToWorldSpace(V3(0, 0, 1)), on))
					road, grip = road and on < 0.02, if on < 0.02 then grip else nil
				end
				local want = b.tip.Unit
				b.tip = if dt > 0 then T.whip(h, id, want, dt, if t > hit then 26 else 19, 0.42) else h.whips and h.whips[id].x or want
				b.w, b.hold = start, u
				b.low = T.lay(h, side * 10, 0, mid + SPANZ[kind]).Position.Y + 1.6 * K
				return b
			end)
			if u >= 1 and grip then
				h.touch[id] = { at = grip, got = got, far = FAT * K, road = road }
			end
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		local cream, berry = Color3.fromHex("FFF3E0"), Color3.fromHex("FF5C8A")
		local mid = n.p.Z * K
		if was < 0 then
			h.jets = {}
			for side = -1, 1, 2 do
				local a = Make.anchor(h.base, Rig.root)
				local e = Make.emitter(a, { color = cream, color2 = berry, size = 5, life = 0.55, speed = 46, spread = 24, rate = 45, smoke = true, gravity = 80 })
				e.Enabled = false
				h.jets[side] = { a = a, e = e }
				table.insert(h.parts, a)
			end
		end
		for id, hit in HIT :: { [string]: number } do
			local side = if string.sub(id, 2, 2) == "N" then m else -m
			local kind = string.sub(id, 1, 1)
			if now(hit) then
				local touch = h.touch[id]
				local spot = if touch then CF(touch.at) else h.sled
				Fx.burst(spot, if kind == "B" then 14 else 9, { color = cream, color2 = berry, size = 2.8, life = 0.5, speed = 34, spread = 80, smoke = true })
				Sound.play("splat", 0.75 + 0.07 * (hit * 10 % 4))
				Fx.shake(if id == "BN" then 5 elseif kind == "B" then 3.4 else 1.8)
				if id == "BN" then
					Sound.play("creak", 1.05)
				end
			end
			if (kind == "C" or kind == "D") and was < STOP + 0.1 then
				local x, z = side * SPAN[kind][1], mid + SPAN[kind][2]
				T.rut(h, t, "brake" .. id, hit, x, z, 2.1 * K * (if kind == "C" then 1 else 0.8))
				if side == m or kind == "D" then
					T.berm(h, t, "berm" .. id, hit, x, z, side * 1.35 * K, 2.6)
				end
			end
		end
		if was < STOP + 0.1 then
			for side = -1, 1, 2 do
				local jet = h.jets[side]
				jet.e.Enabled = t > (if side == m then HIT.CN else HIT.CF) and t < STOP - 0.03
				jet.a.CFrame = T.lay(h, side * 16, 0.5, mid + 9) * A(-0.45, 0, -0.75 * side)
			end
		end
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > TOUCH and t < STOP + 0.02 then
			T.spray(h, t, was, 85, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local brake = t > HIT.CF and i % 4 > 0
				local from = if brake then T.lay(h, side * (15 + 6 * a), 0.6, mid + 8) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if brake then V3(side * (10 + 26 * a), 42 + 36 * b, -30 + 30 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if brake then 0.8 + 1.4 * abs(c) + 0.5 * abs(a) else 0.6 + 0.8 * abs(c))
			end)
		end
		if now(STOP) then
			for i = 1, 14 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = if i % 4 > 1 then T.lay(h, side * 14, 1, mid + 5) else h.sled * CF(side * h.size.X * 0.45, 0.5, -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (12 + 20 * abs(a)), 30 + 30 * b, -30 - 24 * abs(a))), 1 + 1.1 * abs(b))
			end
			for side = -1, 1, 2 do
				T.crack(h, T.lay(h, side * 15, 0, mid + 1), 4, 11)
			end
			for i = 1, min(2, #h.pets) do
				local p = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
				T.crack(h, T.lay(h, p.X, 0, p.Z), 3, 6)
			end
			Fx.shake(5)
			Sound.play("smash", 0.7)
			Sound.play("creak", 0.75)
			Sound.play("boing", 0.6)
		end
		T.soar(h, t)
		T.grow(h, t)
		-- Присоски отрываются от дороги
		if t > 0.9 and t < STOP and math.floor(t * 11) ~= math.floor(was * 11) then
			Sound.play("step", 1.5 + 0.2 * sin(t * 40), 0.5)
		end
		if h.take == 1 and now(STOP + 0.74) or h.take == 2 and (now(STOP + 0.74) or now(STOP + 0.92)) then
			Sound.play("step", 1.3)
		elseif h.take == 1 and now(STOP + 1.21) then
			Sound.play("boing", 1.3)
			Fx.burst(h.sled * CF(crown(h) + V3(0, 1, 0)), 8, { color = cream, color2 = berry, size = 1.6, life = 0.4, speed = 24, smoke = true })
		elseif h.take == 3 and now(STOP + 1.02) then
			Sound.play("splat", 0.7)
			Sound.voice("candy_kraken", "roar")
			Fx.shake(2.2)
			local mouth = h.rig:node("Jaw") * CF(0, 0, -1.5 * K)
			Fx.burst(CFrame.lookAt(mouth.Position, (h.sled * CF(h.eye)).Position) * A(-pi / 2, 0, 0), 20, { color = berry, color2 = Color3.fromHex("FF86AC"), size = 2.4, life = 0.5, speed = 62, spread = 13, smoke = true })
			Fx.burst(h.sled * CF(h.eye), 10, { color = berry, size = 2, life = 0.6, speed = 26, smoke = true })
		end
		if n.squeeze > 0.5 and (h.squeezed or 0) <= 0.5 then
			Sound.play("creak", 1.2)
		end
		h.squeezed = n.squeeze
	end
	return way
end
