--!strict
-- Крокодил фараона. Прыгает с разворотом, как мотоцикл в заносе: ложится поперёк дороги и пашет её всем боком, а лапу кладёт на задок саней.
-- Волна песка, которую он нагрёб, обгоняет сани и засыпает упряжку. Потом у него съезжает корона.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, clamp, max, min, noise = math.sin, math.pi, math.abs, math.clamp, math.max, math.min, math.noise
local hex = Color3.fromHex

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	-- Лапы: S та, что на санях. Остальные: когда легла, когда переступила после остановки.
	local LAND: any = { F = 0.52, BN = 0.56, BF = 0.6 }
	local STEP: any = { F = STOP + 0.3, BN = STOP + 0.4, BF = STOP + 0.5 }

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 3.5, 8.6 }, { 0.1, 0, 2.6, 9 }, { 0.2, -0.5, 4.8, 8 }, { 0.31, -1.2, 5.6, 6.4 }, { 0.4, -1.8, 4.6, 5.2 }, { TOUCH, -2, 3.7, 4.7 }, { 0.56, -2, 2.5, 4.4 }, { 0.7, -2, 3, 4.5 }, { 0.84, -2, 2.6, 4.4 }, { 1, -2, 2.9, 4.4 }, { 1.16, -2, 2.6, 4.4 },
		{ STOP, -2, 2.5, 4.3 }, { STOP + 0.16, -1.9, 3.25, 4.1 }, { STOP + 0.3, -1.6, 3, 4.1 }, { STOP + 0.55, -0.9, 3.4, 4.4 }, { STOP + 1, -0.7, 3.4, 4.4 },
	}
	-- Наклон, разворот (минус: мордой к зрителю), крен.
	local R = {
		{ 0, 0, 0, 0 }, { 0.1, -0.12, 0.22, 0.05 }, { 0.2, 0.2, -0.1, 0.05 }, { 0.31, 0.1, -0.6, -0.1 }, { 0.4, 0, -0.9, -0.2 }, { TOUCH, 0, -1, -0.24 }, { 0.56, 0, -1.02, -0.36 }, { 0.7, 0, -0.86, -0.22 }, { 0.84, 0, -0.96, -0.32 }, { 1, 0, -0.84, -0.2 }, { 1.16, 0, -0.92, -0.3 },
		{ STOP, 0, -0.9, -0.3 }, { STOP + 0.17, 0, -0.95, 0.04 }, { STOP + 0.3, 0, -0.75, -0.06 }, { STOP + 0.55, -0.05, -0.42, 0.02 }, { STOP + 1, 0, -0.38, 0 },
	}
	-- Грудь: гнётся к саням, хвост в другую сторону.
	local C = { { 0, 0, 0 }, { 0.12, -0.1, -0.1 }, { 0.26, 0.12, 0.12 }, { TOUCH, -0.05, 0.25 }, { 0.6, -0.1, 0.3 }, { 1.2, 0, 0.26 }, { STOP + 0.13, 0.12, 0.3 }, { STOP + 0.55, 0, 0.12 }, { STOP + 1, 0, 0.1 } }
	-- Шея, голова, пасть, взгляд вбок (к саням).
	local F = {
		{ 0, 0, 0, -0.1 }, { 0.12, 0.15, 0, 0 }, { 0.28, -0.1, 0.1, -0.8 }, { TOUCH, 0.05, 0.1, -0.9 }, { 0.6, 0.1, 0, -0.15 }, { 0.78, 0, 0.1, -0.5 }, { 0.98, 0.1, 0, -0.1 }, { 1.16, 0, 0.1, -0.4 },
		{ STOP, 0.15, 0.1, -0.8 }, { STOP + 0.16, -0.05, 0.1, -0.3 }, { STOP + 0.4, 0.1, 0, -0.05 }, { STOP + 1, 0.1, 0, -0.05 },
	}
	local LOOK = { { 0.25, 0 }, { TOUCH, 0.35 }, { 0.7, 0.5 }, { STOP, 0.5 }, { STOP + 0.5, 0.2 }, { STOP + 1, 0.15 } }
	local PITCH = { { TOUCH, 0 }, { TOUCH + 0.07, 0.24 }, { TOUCH + 0.18, 0.08 }, { 0.76, 0.14 }, { 0.92, 0.05 }, { 1.05, 0.14 }, { STOP - 0.06, 0.1 }, { STOP + 0.05, 0.22 }, { STOP + 0.2, -0.06 }, { STOP + 0.36, 0.08 }, { STOP + 0.56, 0.04 }, { STOP + 0.8, 0.05 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.7 }, { STOP + 0.42, 0.08 }, { STOP + 0.6, 0 } }
	local YAW = { { TOUCH, 0 }, { TOUCH + 0.12, 0.2 }, { 0.8, 0.08 }, { STOP - 0.05, 0.14 }, { STOP + 0.2, -0.03 }, { STOP + 0.4, 0 } }

	local TAIL, TIP = { "Tail", "Tail2", "Tail3" }, V3(3.3, 6.4, 5)
	local UP = { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }
	-- Где стоят: поворот всей стойки и её середина от кормы. drift: в заносе, rest: после.
	local DRIFT, REST = { x = -2, z = 4.4, yaw = -0.92 }, { x = -0.7, z = 4.4, yaw = -0.34 }
	local FOOT: any = { F = { 1.25, -2.75 }, B = { 1.3, 1 } }
	local AIR = {
		F = { { 0, 1.2, -2.7, -2.6 }, { 0.12, 1.3, -1.9, -2.4 }, { 0.26, 1.6, -1.6, -3.6 }, { 0.42, 1.5, -2.2, -3.4 } },
		B = { { 0, 1.2, -2.3, 1 }, { 0.12, 1.2, -2.5, 1.8 }, { 0.28, 1.5, -2.2, 2.2 }, { 0.46, 1.6, -2, 1 } },
	}

	local function crown(h: any): Vector3
		return V3(h.eye.X, h.eye.Y - 0.6, h.eye.Z) + (h.shove or Vector3.zero)
	end
	local GESTURE: { any } = {
		-- Мнёт задок лапой, как кот подушку.
		{ time = 2.6, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.12, 0.85, 1) * k, u * time
			local w = sin(q * 8)
			n.knead = on
			n.pitch += 0.035 * w * on
			n.p += V3(0.1 * w, 0.06 * abs(w), 0) * on
			n.r += V3(0, 0, 0.05 * w) * on
			n.tilt += 0.18 * on
			n.head += 0.1 * on
			n.sit = if on > 0.5 then { lean = 0.1, arm = 1.6, fold = 0.7, splay = 0.5, neck = 0.1, turn = -1.2 * h.m, twist = -0.4 * h.m, tip = 0.06 * w, hip = 0.8, knee = 1.2 } else n.sit
		end },
		-- Зевнул во всю крокодилью пасть, клацнул.
		{ time = 2.9, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			local yawn, snap = hill(q, 0.3, 1.1, 1.75, 1.85) * k, hill(q, 1.8, 1.88, 2, 2.4) * k
			n.neck += 0.25 * yawn - 0.15 * snap
			n.jaw -= 0.95 * yawn
			n.tilt += 0.12 * sin(q * 3) * yawn
			n.p += V3(0, 0.25 * yawn - 0.2 * snap, 0.2 * yawn)
			n.gaze *= 1 - 0.95 * yawn
			n.seat += V3(0, 1.4 * hill(q, 1.84, 1.92, 1.98, 2.2), 0) * k
		end },
		-- Поправил корону. Позирует в профиль.
		{ time = 3, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.8, 1) * k, u * time
			n.fix = on * hill(q, 0.2, 0.7, 1.3, 1.8)
			n.tip += 0.25 * hill(q, 0.2, 0.5, 0.8, 1) * k
			n.gaze *= 1 - 0.95 * on
			n.neck += 0.12 * on
			n.look -= 0.7 * h.m * on
			n.head += 0.12 * on
			n.r += V3(0.06, 0, 0) * on
		end },
		-- Хвостом по дороге: раз, два.
		{ time = 2.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			n.slap = max(hill(q, 0.2, 0.55, 0.58, 0.68), hill(q, 0.85, 1.15, 1.18, 1.28)) * k
			local hit = hill(q, 0.64, 0.7, 0.74, 0.9) + hill(q, 1.24, 1.3, 1.34, 1.5)
			n.up += 0.7 * hit * k
			n.squash += 0.5 * hit * k
			n.p -= V3(0, 0.15 * hit, 0) * k
			n.jaw -= 0.2 * hit * k
		end },
	}
	local TAKE: { any } = {
		-- Отряхнулся от песка, как мокрый пёс: всё в каюра.
		function(h: any, n: any, q: number)
			local on = hill(q, 0.75, 0.95, 1.5, 1.8)
			local w = sin((q - 0.75) * 23)
			n.r += V3(0, 0.07 * sin((q - 0.75) * 23 - 1.4), 0.26 * w) * on
			n.tilt += 0.42 * sin((q - 0.75) * 23 + 0.9) * on
			n.look += 0.15 * w * on
			n.jaw -= 0.25 * on * (0.5 + 0.5 * sin(q * 41))
			n.tip += 0.12 * sin((q - 0.75) * 23 - 1) * on
			n.dust = on
			n.wag = 1.2 * sin((q - 0.75) * 23 - 2.4) * on
			n.roll += 0.04 * w * on
			n.neck -= 0.1 * on
			local proud = hill(q, 1.75, 2, 2.7, 3.1)
			n.neck += 0.14 * proud
			n.tilt += 0.2 * proud
			if q > 0.85 and q < 1.6 then
				n.sit = { lean = -0.1, arm = 2.3, fold = 1.4, splay = 0, neck = -0.4, turn = -0.5 * h.m, hip = 1.1, knee = 1.7, tip = 0.08 * w }
			elseif q >= 1.6 and q < 2.6 then
				local s = sin(q * 27)
				n.sit = { lean = 0.25, arm = 1.3 + 0.5 * s, fold = 1, splay = 0.4, neck = -0.2, turn = 0.5 * sin(q * 30), tip = 0.18 * s, hip = 0.8, knee = 1.2 } -- вытряхивает песок
			end
		end,
		-- Закапывает добычу: три гребка лапой, отвернувшись, как кот. Каюр выныривает и отплёвывается.
		function(h: any, n: any, q: number)
			local on = hill(q, 0.55, 0.8, 1.98, 2.25)
			local ph = ((q - 0.75) / 0.42) % 1
			n.dig = { on, if q > 0.75 and q < 2.01 then ph else 1 }
			local kick = hill(ph, 0.35, 0.5, 0.6, 0.95) * on
			n.gaze *= 1 - 0.95 * on
			n.look -= 0.75 * h.m * on
			n.neck += 0.2 * on
			n.head += 0.1 * on
			n.r += V3(0, 0.1 * kick, 0.08 * kick)
			n.p += V3(0.1 * kick, 0.12 * kick, 0.15 * kick)
			n.up += 0.35 * kick
			if q > 0.85 and q < 2.1 then
				n.sit = { lean = 0.1, arm = 2.2, fold = 1.2, splay = 0.1, neck = 0.1, turn = -0.6 * h.m, hip = 0.9, knee = 1.5, tip = -0.12 * kick * h.m }
				n.seat += V3(0, -0.7, 0)
			elseif q >= 2.1 and q < 2.95 then
				n.sit = { lean = 0.35, arm = 1.2 + 0.4 * sin(q * 24), fold = 0.9, splay = 0.5, neck = 0.3 * sin(q * 24), turn = 0.4 * sin(q * 24), hip = 0.8, knee = 1.1 }
				n.seat += V3(0, 1.6 * hill(q, 2.1, 2.2, 2.35, 2.65), 0.2)
			end
		end,
		-- Корона съехала на глаза. Тычется носом вслепую, поддел лапой, увидел каюра.
		function(h: any, n: any, q: number)
			local m = h.m
			local on = ease((q - 0.1) / 0.14) * (1 - ease((q - 1.62) / 0.12))
			local blind = hill(q, 0.35, 0.55, 1.35, 1.5)
			n.tip += 1.05 * on + 0.1 * ring(q - 0.24, 24, 6) - 0.2 * ring(q - 1.72, 20, 6)
			n.gaze *= 1 - 0.95 * on
			n.look += (0.15 + 0.5 * sin((q - 0.4) * 8.5)) * blind
			n.neck -= 0.2 * blind
			n.jaw -= 0.12 * (1 + sin(q * 30)) * blind -- принюхивается
			n.p += V3(0.15 * sin((q - 0.4) * 8.5), -0.2, -0.3) * blind
			n.fix = hill(q, 0.8, 1.6, 1.75, 2.45)
			local boo = hill(q, 1.8, 1.9, 2.3, 2.7)
			n.p += V3(0, 0.35 * boo, 0.3 * boo)
			n.neck += 0.12 * boo
			n.jaw -= 0.95 * boo
			n.r += V3(0.12 * boo, 0, 0.015 * sin(q * 47) * boo)
			if q > 0.4 and q < 1.4 then
				n.sit = { lean = -0.1 - 0.15 * sin((q - 0.4) * 8.5), arm = 1.4, fold = 1.2, splay = 0.1, neck = 0.2, turn = -1.1 * m, twist = -0.4 * m, tip = -0.2 * m, hip = 0.9, knee = 1.4 } -- затаился
			elseif q >= 1.4 and q < 1.84 then
				n.sit = { lean = 0, arm = 2.8, fold = 0.2, splay = 0.3 + 0.5 * sin(q * 19), neck = 0.2, turn = -0.9 * m, twist = -0.3 * m, hip = 0.6, knee = 0.8 } -- привет
			elseif q >= 1.84 and q < 2.4 then
				n.sit = { lean = -0.45, arm = 2.4, fold = 0.2, splay = 1, neck = 0.5, turn = -0.6 * m, hip = 1, knee = 0.5 + 0.3 * sin(q * 36) }
				n.seat += V3(0.4, 2 * hill(q, 1.84, 1.93, 2, 2.25), 1)
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.5
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 5, zoom = 1, fight = { drag = 0.35, sit = 0.25, nose = 0.02, turn = 0.35, sled = 0.8 }, takes = #TAKE, deep = hex("A8743A"),
		spine = {} :: any,
		bare = true, -- вал перед носом не нужен: там волна
		grain = { { "Wedge", V3(1, 0.7, 1.2), "E8C27A" }, { "Ball", V3(0.8, 0.8, 0.8), "F2D79A" }, { "CornerWedge", V3(1, 0.8, 1), "C99B55" }, { "Cylinder", V3(0.22, 0.9, 0.9), "FFD24A" }, { "Block", V3(0.9, 0.5, 0.6), "D8A85C" } } :: any,
		eye = { { 0, 42, 8, 5 }, { 0.2, 48, 7, 5 }, { TOUCH, 46, 8, 5 }, { 0.66, 41, 9, 6 }, { 0.95, 37, 9.5, 8 }, { STOP - 0.05, 28, 9.5, 12 }, { STOP + 0.4, 21, 11, 17 }, { STOP + 1, 17.5, 12.5, 20 } },
		aim = { { 0, 0, 16, -18 }, { 0.2, 0, 19, -16 }, { TOUCH, 0, 16, -11 }, { 0.66, 0, 14.5, -8 }, { 0.95, 0, 14, -6 }, { STOP - 0.05, 0, 14, -5 }, { STOP + 0.4, 0, 14.5, -6 }, { STOP + 1, 0, 14, -6 } },
		wide = { { 0, 50 }, { 0.2, 58 }, { TOUCH, 57 }, { 0.66, 50 }, { 0.95, 46 }, { STOP - 0.05, 40 }, { STOP + 0.4, 38 }, { STOP + 1, 35 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.tip, n.fix, n.dust, n.wag, n.knead, n.slap, n.dig = 0, 0, 0, 0, 0, 0, nil
		n.p, n.r = v3(P, t) * V3(m, 1, 1), v3(R, t) * V3(1, m, m)
		local cx, cy = at(C, t)
		n.chest = V3(cx, cy * m, 0)
		n.neck, n.head, n.jaw = at(F, t)
		n.look = (at(LOOK, t)) * m
		n.pitch, n.hop, n.yaw = (at(PITCH, t)), (at(HOP, t)), (at(YAW, t)) * m
		n.roll = -0.12 * m * hill(t, TOUCH, TOUCH + 0.12, STOP - 0.05, STOP + 0.15)
		n.up = 0.8 * hill(t, STOP + 0.14, STOP + 0.2, STOP + 0.22, STOP + 0.34)
		-- Пашет боком: мелкая дрожь, корона пляшет.
		local strain = hill(t, 0.56, 0.68, STOP - 0.06, STOP + 0.06)
		n.r += V3(0.02 * sin(t * 47), 0, 0.03 * sin(t * 37)) * strain
		n.tip += 0.1 * sin(t * 33) * strain + 0.22 * ring(t - STOP, 22, 5)
		n.jaw += 0.07 * sin(t * 41) * strain
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		local q = t - STOP
		if q > 0 then
			local on = ease((q - 0.3) / 0.5)
			n.p += V3(0.05 * sin(live * 1.13), 0.06 * sin(live * 1.9), 0.05 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.02 * sin(live * 1.9 - 0.5), 0.02 * sin(live * 1.13), 0.02 * sin(live * 1.13 + 0.6)) * on
			n.chest += V3(0.03 * sin(live * 1.9 - 0.8), 0, 0) * on
			n.tilt += 0.05 * sin(live * 0.9) * on
			n.jaw -= 0.03 * (1 + sin(live * 1.9 - 1)) * on
			n.gaze = 0.75 * ease((q - 0.2) / 0.35)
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
		n.tilt *= m
		n.p += V3(0, 0, (if h.edge then h.edge[1] else 6.5) / h.K)
	end

	-- Лапы. В заносе стойка повёрнута поперёк дороги, к саням ближе та передняя, что смотрит на них: она и ложится на задок.
	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		local K, m, stern = h.K, h.m, h.edge[1] / h.K
		local live = if h.calm then h.live else t
		local nodes, index = h.rig.nodes, h.rig.index
		local all, held = {}, {}
		local speed = min(1, (h.v or 60) * T.share(h, t) / 25)
		for front, o in FOOT do
			for side = -1, 1, 2 do
				local name = `Leg{front}{if side < 0 then "L" else "R"}`
				local ankle = nodes[index[name .. "3"]].home.Y / K
				local ax, ay, az = at((AIR :: any)[front], t)
				local air = body * CF(side * ax * K, ay * K, az * K) * A(0.3 * sin(t * 9 + side), 0, 0)
				local was = h.hang and h.hang[name]
				if was then
					air = (body * was):Lerp(air, ease(t / 0.2))
				end
				local grip = front == "F" and side == -m
				local id = if front == "F" then "F" elseif side == m then "BN" else "BF"
				local spot: CFrame, land: number
				local lifted = 0
				if grip then
					land = TOUCH
					local knead = 0.35 * max(0, sin(live * 8)) * n.knead
					spot = h.sled * CF(-m * 0.1 * K, h.edge[2] + (ankle + 0.04 + knead) * K, h.edge[1] + 1.15 * K) * A(0.5 * knead, -0.25 * m, 0)
					lifted = knead
				else
					land = LAND[id]
					local far = ease((t - STEP[id]) / 0.22)
					local yaw = DRIFT.yaw + (REST.yaw - DRIFT.yaw) * far
					local mid = V3(DRIFT.x + (REST.x - DRIFT.x) * far, 0, DRIFT.z + (REST.z - DRIFT.z) * far)
					local go = hill(t, land, land + 0.06, STOP - 0.08, STOP)
					local ph = ((t - land) * 5.2 + (if side == m then 0 else 0.5)) % 1
					local slip = (if ph < 0.7 then ph / 0.7 else 1 - ease((ph - 0.7) / 0.3)) * go * speed
					local hop = 0.3 * sin(pi * clamp((ph - 0.7) / 0.3, 0, 1)) * go * speed + 0.7 * sin(pi * clamp((t - STEP[id]) / 0.22, 0, 1))
					local q = mid * V3(m, 0, 1) + A(0, yaw * m, 0) * V3(side * o[1], 0, o[2])
					local px, pz = q.X * K, (stern + q.Z + 0.5 * slip) * K
					spot = h.base * CF(px, T.floor(h, px, pz) + (ankle + hop) * K, pz) * A(0, yaw * m, 0)
					lifted = hop
					if front == "F" and n.dig and n.dig[1] > 0 then -- гребёт песок на сани
						local ph2 = n.dig[2]
						local back = ease(ph2 / 0.35) * (1 - ease((ph2 - 0.38) / 0.24))
						local lift = 0.9 * sin(pi * clamp(ph2 / 0.35, 0, 1)) + 0.5 * hill(ph2, 0.5, 0.62, 0.7, 1)
						local x2, z2 = m * (2.7 + 0.5 * back) * K, (stern + 0.6 + 1.3 * back) * K
						local scoop = h.base * CF(x2, T.floor(h, x2, z2) + (ankle + lift) * K, z2) * A(-0.5 * (1 - back), 0.35 * m, 0)
						spot = spot:Lerp(scoop, n.dig[1])
						lifted = max(lifted, n.dig[1])
					end
					if front == "F" and n.fix > 0 then -- лапа к короне
						local up = (h.rig:node("Head") * CF(m * 1 * K, 2.1 * K, -1.6 * K)).Position
						spot = CF(spot.Position:Lerp(up, n.fix) :: Vector3) * spot.Rotation * A(1 * n.fix, 0, 0)
						lifted = max(lifted, n.fix)
					end
				end
				local u = clamp((t - land + 0.16) / 0.16, 0, 1) ^ 1.4
				if u >= 1 then
					all[name] = spot
					if lifted < 0.02 then
						held[name] = spot
					end
				else
					all[name] = air:Lerp(spot, u)
				end
			end
		end
		return all, held
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local base, start = h.base, ease(t / 0.2)
		-- Корона держится на честном слове.
		pose.Crown = V3(-n.tip, 0, 0.35 * n.tip * m)
		pose.ManeL, pose.ManeR = V3(0, 0, 0.12 * sin(live * 1.9) + 0.25 * n.tilt), V3(0, 0, -0.12 * sin(live * 1.9) + 0.25 * n.tilt)
		T.chain(h, pose, body, TAIL, UP, TIP, function(root: Vector3): any
			local rel = body:PointToObjectSpace(root) / K
			local whip = at({ { 0, 0 }, { 0.12, 0.8 }, { 0.3, -1.6 }, { TOUCH, -1.8 }, { 0.62, 1.4 }, { STOP, 1.2 }, { STOP + 0.16, -1.4 }, { STOP + 0.5, 0.5 }, { STOP + 1, 0 } }, t) * m
			local high = at({ { 0, 0.4 }, { 0.3, 1.4 }, { TOUCH, 1.6 }, { 0.62, -0.6 }, { STOP, -0.5 }, { STOP + 0.16, 1 }, { STOP + 0.5, 0 } }, t)
			local wag = 0.8 * sin(live * 1.4) * ease((t - STOP - 0.3) / 0.6) + n.wag
			local p = base:PointToObjectSpace(body * ((rel + V3(whip + wag, high + 2.2 * n.slap, 2.1)) * K))
			local least = T.floor(h, p.X, p.Z) + 0.75 * K
			p = V3(p.X, max(p.Y, least), p.Z)
			local tip = body:VectorToWorldSpace(V3(0.7 * whip + 0.5 * wag, 0.9 - 0.5 * n.slap, 0.4))
			local b: any = { p = base * p, pole = base.UpVector, tip = tip, face = Vector3.yAxis, w = start, hold = 0, low = (base * V3(0, T.floor(h, p.X, p.Z) + 0.8 * K, 0)).Y }
			b.tip = if dt > 0 then T.whip(h, "tail", b.tip.Unit, dt, 18, 0.4) else h.whips and h.whips.tail.x or b.tip
			return b
		end)
		for name, spot in select(2, way.limbs(h, t, n, body)) do
			h.touch[name] = { at = spot.Position, got = spot.Position, bone = name .. "3", far = 0 }
		end
	end

	-----------------------------------------------------------------------
	-- Волна песка: бархан по ту сторону саней. К саням пологий склон, гребень острый, обгоняет их, валится вперёд и рассыпается.
	-- Одна оболочка из граней с общими углами, треугольник из двух клиньев. Со стороны зрителя вдоль полоза низкая гряда.
	-----------------------------------------------------------------------
	local LIGHT, SAND, SHADE = hex("FFE7AE"), hex("EFB765"), hex("C4793C")
	-- Гребень от хвоста к носу: где по ходу за носом волны, высота, на сколько отступил от саней, где под ним подошва.
	-- Вершина на шестом, дальше губа: заворачивается вперёд и вниз, под ней пусто.
	local CREST = { { 34, 0, 8, 34 }, { 26, 2.8, 11.5, 27 }, { 19, 6.4, 14, 20.5 }, { 12.5, 9.2, 15, 15 }, { 7, 12.4, 14.5, 10.5 }, { 2, 13, 13, 7.5 }, { -2.4, 11, 11.4, 5.4 }, { -4.8, 7.4, 10, 4.2 }, { 4, 0, 9, 4 } }
	local LIP = 6
	-- Три угла в мире, out: наружу. Толщина уходит внутрь.
	local function facet(w: { BasePart }, a: Vector3, b: Vector3, c: Vector3, out: Vector3)
		local ab, ac, bc = b - a, c - a, c - b
		if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
			a, b, c = c, a, b
		elseif ac.Magnitude > bc.Magnitude then
			a, b, c = b, a, c
		end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab)
		if right.Magnitude < 0.05 or bc.Magnitude < 0.05 then
			w[1].Size, w[2].Size = V3(0.05, 0.05, 0.05), V3(0.05, 0.05, 0.05)
			return
		end
		right = right.Unit
		local back = bc.Unit
		local up = back:Cross(right).Unit
		local high, thick = max(0.05, abs(ab:Dot(up))), 0.12
		local deep = right * (if right:Dot(out) > 0 then -thick / 2 else thick / 2)
		for i = 1, 2 do
			local edge, k = if i == 1 then ab else ac, if i == 1 then 1 else -1
			w[i].Size = V3(thick, high, max(0.05, abs(edge:Dot(back))))
			w[i].CFrame = CFrame.fromMatrix((a + (if i == 1 then b else c)) / 2 + deep, right * k, up, back * k)
		end
	end
	local function shell(h: any, count: number, tone: (number) -> Color3): any
		local list = {}
		for i = 1, count do
			list[i] = {}
			for k = 1, 2 do
				local p = Make.wedge(Vector3.one, h.base, tone(i), Rig.root)
				p.Transparency = 1
				table.insert(h.parts, p)
				list[i][k] = p
			end
		end
		return list
	end
	-- Полоса между двумя рядами углов: в концах, где ряды сошлись, по одной грани.
	local function strip(list: any, n: number, low: { Vector3 }, high: { Vector3 }, from: number, out: Vector3): number
		for j = from, #low - 1 do
			if j > 1 then
				n += 1
				facet(list[n], low[j], high[j], if j % 2 == 0 and j < #low - 1 then high[j + 1] else low[j + 1], out)
			end
			if j < #low - 1 then
				n += 1
				facet(list[n], if j % 2 == 0 and j > 1 then low[j] else high[j], low[j + 1], high[j + 1], out)
			end
		end
		return n
	end
	local GONE = STOP + 0.56 -- осела и ушла в дорогу
	local function wave(h: any, t: number, was: number)
		if t < 0.6 or was > GONE then
			return
		end
		local m = h.m
		if not h.dune then
			h.dune = shell(h, 33, function(i: number): Color3
				local j = if i > 28 then 14 else (i - 1) % 14 + 1 -- чем ближе к губе, тем темнее: там свет скользит
				local base = (if i <= 14 then SAND elseif j < 10 then LIGHT else LIGHT:Lerp(SAND, 0.6)):Lerp(SHADE, 0.9 * clamp((j - 8) / 5, 0, 1) * (if i <= 14 or j > 13 then 1 else 0.4))
				return base:Lerp(if i % 2 == 0 then SHADE else SAND, 0.13 * (i * 7 % 4) / 2)
			end)
			h.ridge = shell(h, 12, function(i: number): Color3
				return (if i <= 6 then SAND else LIGHT):Lerp(SHADE, 0.12 * (i * 2 % 3))
			end)
		end
		local X, Z = h.size.X * 0.5, h.size.Z
		-- Где нос волны в осях саней: от хранителя мимо кормы и вперёд, к лапам упряжки.
		local run = at({ { 0.6, 14 }, { 0.8, 4 }, { 1, -4 }, { STOP - 0.1, -Z * 0.5 - 8 }, { STOP + 0.06, -Z * 0.5 - 15 }, { STOP + 0.3, -Z * 0.5 - 19 } }, t)
		local rise = at({ { 0.6, 0 }, { 0.76, 0.7 }, { 1, 1 }, { STOP - 0.08, 1.12 }, { STOP + 0.06, 0.95 }, { STOP + 0.24, 0.42 }, { STOP + 0.4, 0.2 }, { GONE, -0.1 } }, t)
		local lean = at({ { 0.6, 0.3 }, { 0.85, 0.8 }, { STOP - 0.12, 1 }, { STOP + 0.06, 1.7 }, { STOP + 0.24, 2.4 } }, t) -- на сколько губа обогнала подошву
		local drop = ease((t - STOP + 0.08) / 0.24) -- валится: губа первой, за ней гребень
		local cross = ease((-Z * 0.5 - 5 - run) / 8) -- прошла нос саней: завернула под лапы
		local live = hill(t, 0.7, 0.8, STOP, STOP + 0.2)
		if h.risen ~= (rise > 0.02) then
			h.risen = rise > 0.02
			for _, list in { h.dune, h.ridge } do
				for _, w in list do
					w[1].Transparency, w[2].Transparency = if h.risen then 0 else 1, if h.risen then 0 else 1
				end
			end
		end
		if not h.risen then
			return
		end
		local foot, belly, top, lee = {}, {}, {}, {}
		for j, o in CREST do
			local a, b = noise(j * 3.3, h.seed, 1), noise(j * 5.7, h.seed, 6)
			local far, heel, lip = o[3] :: number, run + o[4], max(0, j - LIP)
			local tall = max(0, (o[2] + 1.6 * a) * rise + (if o[2] > 0 then 0.35 * sin(t * 19 + 2 * j) * live else 0))
			tall *= 1 - ({ 0, 0, 0, 0.1, 0.25, 0.45, 0.68, 0.85, 0 })[j] * drop
			local z = heel + (o[1] - o[4]) * (if j >= LIP then lean else 1)
			local bend = (X + 2) * cross * clamp((j - 3) / 5, 0, 1) ^ 2
			if j == 1 or j == #CREST then
				local p = T.lay(h, -m * (X + far - bend), -0.3, heel).Position
				foot[j], belly[j], top[j], lee[j] = p, p, p, p
			else
				local near = X + 1.6 + (if lip > 0 then 2.4 * lip else 0.9 * abs(b))
				foot[j] = T.lay(h, -m * (near - bend), -0.3, heel).Position
				-- Склон вогнутый: снизу полого, к гребню круче. Под губой он уходит назад.
				belly[j] = T.lay(h, -m * (near + (if lip > 0 then 0.35 else 0.5 + 0.14 * b) * (far - 1.6) - bend), (if lip > 0 then 0.46 else 0.32 + 0.12 * a) * tall, heel + (if lip > 0 then -0.6 else 0.45 * (z - heel) + 1.6 * b)).Position
				top[j] = T.lay(h, -m * (X + far - bend), tall, z).Position
				lee[j] = T.lay(h, -m * (X + far + 4 - bend), -0.3, heel).Position
			end
		end
		local out = h.base:VectorToWorldSpace(V3(m, 0.8, 0))
		strip(h.dune, strip(h.dune, 0, foot, belly, 1, out), belly, top, 1, out)
		strip(h.dune, 28, lee, top, 6, h.base:VectorToWorldSpace(V3(-m, 0.6, -0.5)))
		-- Гряда вдоль ближнего полоза.
		local outer, crest, inner = {}, {}, {}
		for j = 1, 5 do
			local a, b = noise(j * 4.1, h.seed, 3), noise(j * 6.3, h.seed, 9)
			local z, x = run + 6 + 4.4 * (5 - j) + 1.6 * b, X + 3.4 + 0.8 * a
			local tall = if j == 1 or j == 5 then 0 else (if j == 3 then 1.5 else 2.5 + a) * rise
			local p = T.lay(h, m * x, tall - 0.2, z - 0.3 * tall).Position
			crest[j] = p
			outer[j] = if tall == 0 then p else T.lay(h, m * (x + 2.8 + b), -0.2, z).Position
			inner[j] = if tall == 0 then p else T.lay(h, m * (x - 1.5), -0.2, z).Position
		end
		strip(h.ridge, strip(h.ridge, 0, outer, crest, 1, h.base:VectorToWorldSpace(V3(m, 0.8, 0))), inner, crest, 1, h.base:VectorToWorldSpace(V3(-m, 0.8, 0)))
		-- С гребня бегут струйки и срывает пыль, на завале гуще.
		if t < STOP + 0.4 then
			local n = math.floor(t * 40)
			if n ~= h.gust then
				h.gust = n
				local j = 4 + n % 5
				local p = top[j]:Lerp(top[min(j + 1, #top)], noise(n * 3.1, h.seed) + 0.5)
				local down = CF(p, p + h.base:VectorToWorldSpace(V3(0.5 * m, -0.8, -1))) * A(-pi / 2, 0, 0)
				Fx.burst(down, 5, { color = LIGHT, color2 = SAND, size = 0.9, life = 0.55, speed = 20, spread = 9, gravity = 60 })
				if n % 2 == 0 or t > STOP - 0.05 then
					Fx.burst(CF(p), 2, { color = LIGHT, color2 = SAND, size = 3.2, life = 0.45, speed = 26, spread = 50, smoke = true, gravity = 24 })
				end
			end
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		local sand, gold = hex("E8C27A"), hex("FFD24A")
		local mid, stern = n.p.Z * K, h.edge[1]
		-- Четыре лапы поперёк дороги: широкая полоса.
		if was < STOP + 0.1 then
			for side = -1, 1, 2 do
				local q = A(0, DRIFT.yaw * m, 0) * V3(side * 1.3, 0, 1)
				T.rut(h, t, "hind" .. side, 0.56, (DRIFT.x * m + q.X) * K, stern + (DRIFT.z + q.Z) * K, 1.5 * K)
			end
			local q = A(0, DRIFT.yaw * m, 0) * V3(m * 1.25, 0, -2.75)
			T.rut(h, t, "front", 0.52, (DRIFT.x * m + q.X) * K, stern + (DRIFT.z + q.Z) * K, 1.6 * K)
		end
		wave(h, t, was)
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > 0.52 and t < STOP + 0.02 then
			T.spray(h, t, was, 58, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local paw = i % 4 > 0
				local from = if paw then T.lay(h, (DRIFT.x * m + 5 * a) * K, 0.6, stern + (2.2 + 2 * c) * K) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if paw then V3(44 * a, 36 + 34 * b, -48 + 26 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if paw then 0.7 + 1.1 * abs(c) else 0.5 + 0.7 * abs(c))
			end)
		end
		if now(0.12) then
			Sound.play("roar", 0.9)
			Fx.burst(T.lay(h, 0, 0.8, mid + 2 * K), 14, { color = sand, color2 = h.ground, size = 4.5, life = 0.5, speed = 36, spread = 70, smoke = true })
		elseif now(TOUCH) then
			Sound.play("smash", 0.75)
			Sound.play("creak", 0.95)
			Fx.shake(5)
			Fx.burst(h.sled * CF(0, h.edge[2], h.edge[1]), 12, { color = Color3.new(1, 1, 1), color2 = gold, size = 2, life = 0.4, speed = 40, spread = 80 })
		elseif now(0.54) then
			Sound.play("land", 0.6)
			Sound.play("crash", 0.9)
			Fx.shake(4)
			Fx.burst(T.lay(h, DRIFT.x * m * K, 0.6, stern + 2.4 * K) * A(-0.8, 0, 0), 18, { color = sand, color2 = hex("F2D79A"), size = 5.5, life = 0.6, speed = 44, spread = 60, smoke = true, gravity = 40 })
		elseif now(STOP) then
			Fx.shake(5)
			Sound.play("smash", 0.7)
			Sound.play("snow_out", 0.7)
			for i = 1, 14 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = h.sled * CF(side * h.size.X * (0.4 + 0.5 * abs(a)), 2 + 3 * abs(b), -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (12 + 24 * abs(a)), 22 + 26 * b, -40 - 24 * abs(a))), 0.7 + 0.8 * abs(b))
			end
			Fx.burst(T.lay(h, 0, 3, -h.size.Z * 0.5 - 6), 16, { color = sand, color2 = hex("F2D79A"), size = 6, life = 0.8, speed = 26, spread = 80, smoke = true, gravity = 14 })
		end
		if n.dust > 0.4 and (h.shook or 0) < t then
			h.shook = t + 0.06
			local spot = h.rig:node("Chest")
			Fx.burst(spot * CF(0, 1.4 * K, 0), 4, { color = sand, color2 = hex("F2D79A"), size = 3, life = 0.6, speed = 46, spread = 88, smoke = true, gravity = 30 })
			local a, b = noise(t * 31, h.seed), noise(t * 47, 3, h.seed)
			T.throw(h, t, (spot * CF(0, 1.6 * K, 0)).Position, V3(70 * a, 30 + 20 * b, 60 * b), 0.5 + 0.6 * abs(b))
		end
		local ph = if n.dig then n.dig[2] else 1
		if n.dig and n.dig[1] > 0.6 and ph >= 0.42 and (h.dug or 1) < 0.42 then -- гребок
			Sound.play("snow_throw", 0.8)
			local from = T.lay(h, m * 3 * K, 1, stern + 1.4 * K)
			local to = h.sled * crown(h)
			local v = (to - from.Position) * 2.2 + V3(0, 26, 0)
			Fx.burst(CF(from.Position, from.Position + v) * A(-pi / 2, 0, 0), 14, { color = sand, color2 = hex("F2D79A"), size = 3, life = 0.6, speed = 46, spread = 22, smoke = true, gravity = 60 })
			for i = 1, 6 do
				local a, b = noise(i * 3.1, h.seed, t * 9), noise(i * 4.7, t * 7, h.seed)
				T.throw(h, t, from.Position, v + V3(24 * a, 12 * b, 24 * b), 0.6 + 0.7 * abs(b))
			end
		end
		h.dug = ph
		if h.take == 3 then
			if now(STOP + 0.24) then
				Sound.play("bong", 1.3)
			elseif now(STOP + 1.66) then
				Sound.play("click", 0.8)
			elseif now(STOP + 1.86) then
				Sound.play("roar", 1)
			end
		elseif h.take == 1 and now(STOP + 0.85) then
			Sound.play("snow_shake", 0.7)
		end
		T.soar(h, t)
		T.grow(h, t)
	end
	return way
end
