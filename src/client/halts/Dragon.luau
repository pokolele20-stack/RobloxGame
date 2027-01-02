--!strict
-- Дракон. Взмывает, складывает крылья и пикирует, как орёл на рыбу: лапы вперёд, когти на задок. Крылья хлопают настежь, как парашют, он едет за санями и гребёт против хода,
-- хвост пашет дорогу искрами. На остановке его кидает вперёд, он садится на задок и складывает крылья: сани под ним присели, морда висит над каюром.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Art = require(script.Parent.Parent.Art)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, clamp, max, min, noise = math.sin, math.pi, math.abs, math.clamp, math.max, math.min, math.noise

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	local NEXT = 0.53 -- вторая лапа
	local TAIL = 0.86 -- хвост лёг на дорогу

	-- Таз: вбок к камере, вверх, назад от задка. Единицы модели.
	local P = {
		{ 0, 0, 6.6, 6 }, { 0.09, 0, 5.8, 9 }, { 0.18, 0, 11.5, 15 }, { 0.25, 0, 13.4, 15.6 }, { 0.34, 0, 11.6, 11.8 }, { 0.42, 0, 9, 7.6 }, { TOUCH, 0, 8.2, 6.4 }, { 0.54, 0, 7.8, 6.6 }, { 0.68, 0, 9.6, 7.6 }, { 0.82, 0.1, 9, 7.2 }, { 0.98, -0.1, 8.4, 6.9 }, { 1.12, 0.1, 8.8, 6.5 },
		{ STOP, 0, 7.6, 6.5 }, { STOP + 0.16, 0, 9.6, 4.6 }, { STOP + 0.32, 0, 10.8, 3.2 }, { STOP + 0.46, 0, 9.9, 3.4 }, { STOP + 0.64, 0, 10.9, 3.6 }, { STOP + 1, 0, 10.7, 3.6 },
	}
	local R = {
		{ 0, -0.3, 0, 0 }, { 0.09, -0.45, 0, 0 }, { 0.14, -0.05, 0.05, 0.1 }, { 0.28, -1.15, 0, 0.12 }, { 0.35, -1.1, 0, 0 }, { TOUCH, -0.05, -0.05, -0.05 }, { 0.56, 0.6, 0.04, 0.05 }, { 0.68, 0.82, 0.05, 0.06 }, { 0.84, 0.5, 0.05, -0.06 }, { 0.98, 0.55, 0.03, -0.05 }, { 1.12, 0.6, 0, 0.04 },
		{ STOP, 0.6, 0, 0 }, { STOP + 0.16, 0.05, 0, 0 }, { STOP + 0.32, -0.42, 0, 0 }, { STOP + 0.46, -0.2, 0, 0.02 }, { STOP + 0.66, -0.34, 0, 0 }, { STOP + 1, -0.32, 0, 0 },
	}
	-- Грудь, шея, голова, пасть
	local F = {
		{ 0, 0, 0.2, 0 }, { 0.14, 0.1, 0.3, 0 }, { 0.29, 0.1, 0.55, 0 }, { 0.37, 0.1, 0.5, 0 }, { 0.47, 0, 0.05, 0 }, { 0.56, -0.1, -0.5, 0 }, { 0.66, -0.12, -0.5, 0 }, { 0.78, -0.1, -0.35, 0 }, { 0.9, 0.08, -0.15, 0 }, { 1.04, -0.12, -0.35, 0 }, { 1.18, 0.08, -0.15, 0 },
		{ STOP, 0, -0.25, 0 }, { STOP + 0.2, -0.2, -0.5, 0 }, { STOP + 0.42, 0.06, -0.2, 0 }, { STOP + 0.64, -0.08, -0.32, 0 }, { STOP + 1, -0.12, -0.38, 0 },
	}
	local HEAD = { { 0, 0, -0.1 }, { 0.2, 0.1, -0.2 }, { 0.36, 0.1, -0.9 }, { 0.5, -0.1, -0.85 }, { 0.65, -0.25, -0.2 }, { 0.8, -0.1, -0.6 }, { 0.95, -0.25, -0.25 }, { 1.1, -0.1, -0.5 }, { STOP, -0.2, -0.4 }, { STOP + 0.2, 0.25, -0.5 }, { STOP + 0.45, 0.05, -0.1 }, { STOP + 1, 0, -0.12 } }
	-- Крылья: подъём, сложены (1) или выгнуты навстречу ветру (минус), пузырь перепонки
	local WING = {
		{ 0, 0.1, 0.45, 0 }, { 0.09, 0.75, 0.1, 0 }, { 0.17, -0.6, -0.1, -0.15 }, { 0.27, -0.05, 1.05, 0 }, { 0.36, -0.1, 1.05, 0 }, { 0.55, 0.45, -0.4, 0.3 }, { 0.64, 0.3, -0.6, 0.38 }, { 0.78, -0.4, -0.35, 0.1 }, { 0.88, 0.42, 0.1, 0 }, { 0.98, 0.2, -0.45, 0.3 }, { 1.08, -0.38, -0.35, 0.1 }, { 1.2, 0.42, 0, 0 },
		{ STOP, 0, -0.45, 0.25 }, { STOP + 0.15, 0.75, -0.1, 0 }, { STOP + 0.32, 0.55, 0.1, 0 }, { STOP + 0.46, 0.2, 0.25, 0 }, { STOP + 0.62, 0.5, 0.5, 0 }, { STOP + 0.95, 0.12, 1, 0 },
	}
	local PITCH = { { TOUCH, 0 }, { TOUCH + 0.07, 0.2 }, { TOUCH + 0.2, -0.04 }, { 0.76, 0.05 }, { 0.9, -0.09 }, { 1.05, 0.02 }, { 1.2, -0.08 }, { STOP, 0.04 }, { STOP + 0.16, -0.12 }, { STOP + 0.32, 0.12 }, { STOP + 0.44, 0.3 }, { STOP + 0.62, 0.17 }, { STOP + 0.85, 0.21 }, { STOP + 1, 0.2 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.6 }, { STOP + 0.45, 0.05 }, { STOP + 0.6, 0 } }

	local GESTURE: { any } = {
		-- Переминается с лапы на лапу: сани кренятся под ним.
		{ time = 2.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.12, 0.88, 1) * k, u * time
			local w = sin(q * 5.6)
			n.p += V3(0.7 * w, -0.25 * abs(w), 0) * on
			n.r += V3(0, 0, -0.12 * w) * on
			n.roll -= 0.08 * w * on
			n.tilt += 0.18 * w * on
			n.up += 0.25 * abs(w) * on
			n.flap += 0.18 * sin(q * 11.2) * on
			n.open += 0.25 * on
		end },
		-- Крылом укрыл каюра, как зонтом, и заглянул под него.
		{ time = 3.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.25, 0.78, 1) * k, u * time
			n.cover = on
			n.p += V3(0.4 * h.m, -0.5, 0) * on
			n.neck -= 0.2 * on
			n.look += 0.15 * h.m * on
			n.tilt += 0.45 * h.m * hill(q, 0.9, 1.2, 2.3, 2.6) * k
			n.sit = if on > 0.5 then { lean = 0.05, arm = 1.6, fold = 0.9, neck = 0.45, turn = 0.5 * sin(q * 3), hip = 0.8, knee = 1.3 } else n.sit
		end },
		-- Фыркнул дымом каюру в макушку.
		{ time = 2.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			local load, puff = hill(q, 0, 0.5, 0.62, 0.74) * k, hill(q, 0.68, 0.76, 0.9, 1.3) * k
			n.neck += 0.22 * load - 0.25 * puff
			n.head += 0.15 * load - 0.22 * puff
			n.chest += V3(0.12 * load - 0.08 * puff, 0, 0)
			n.jaw += 0.1 * load
			n.snort = puff
			n.sit = if q > 0.74 and q < 1.9 then { lean = 0.7 + 0.15 * sin(q * 22), arm = 1.9, fold = 1.2, neck = -0.5, hip = 0.8, knee = 1.3 } else n.sit -- закашлялся
		end },
		-- Чешет клювом крыло и косится.
		{ time = 2.8, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.22, 0.75, 1) * k, u * time
			n.look -= 1.15 * h.m * on
			n.neck += 0.25 * on
			n.head += (0.1 * sin(q * 19) - 0.2) * on
			n.jaw -= (0.15 + 0.12 * sin(q * 19)) * on
			n.tilt -= 0.25 * h.m * on
			n.gaze *= 1 - 0.95 * on
			n.open += 0.4 * on
		end },
	}
	local TAKE: { any } = {
		-- Набрал воздуха и дыхнул огнём над самой головой.
		function(h: any, n: any, q: number)
			local load, fire = hill(q, 0.42, 0.85, 0.9, 1), hill(q, 0.93, 1.02, 1.55, 1.8)
			local sweep = at({ { 0.95, -0.35 }, { 1.25, 0.35 }, { 1.55, -0.2 }, { 1.75, 0 } }, q)
			n.neck += 0.35 * load + (0.3 + 0.02 * sin(q * 60)) * fire
			n.chest += V3(0.2 * load - 0.1 * fire, 0.5 * sweep * fire, 0)
			n.head += 0.2 * load - 0.02 * fire
			n.look += 0.5 * sweep * fire
			n.jaw += 0.1 * load - 0.85 * fire
			n.p += V3(0, 0.5 * load - 0.3 * fire, 0.4 * load - 0.2 * fire)
			n.open += 0.75 * load + 0.6 * fire
			n.flap += 0.25 * load + 0.06 * sin(q * 41) * fire
			n.gaze *= 1 - 0.95 * fire
			n.fire = fire
			n.scare = fire
			n.room = 0.12 * hill(q, 0.4, 0.9, 1.5, 2.1)
			n.pitch += 0.05 * load + 0.012 * sin(q * 55) * fire
			if q > 0.5 and q < 0.95 then
				n.sit = { lean = -0.1, arm = 1.9, fold = 0.8, splay = 0.4, neck = 0.45, turn = -1 * h.m, twist = -0.3 * h.m, hip = 0.7, knee = 1.3 }
			elseif fire > 0.1 then
				n.sit = { lean = 1.05 + 0.04 * sin(q * 40), arm = 2.5, fold = 1.3, splay = 0, neck = -0.5, hip = 1.3, knee = 1.9 } -- нырнул и закрыл голову
				n.seat += V3(-0.2, -0.9, 0.4)
			elseif q > 1.7 and q < 2.5 then
				n.sit = { lean = 0.1, arm = 2.6 + 0.3 * sin(q * 24), fold = 1.1, splay = 0.3, neck = -0.1, turn = 0.5 * sin(q * 7), hip = 0.8, knee = 1.3 } -- проверяет, цела ли макушка
			end
		end,
		-- Свесился и посмотрел вверх ногами.
		function(h: any, n: any, q: number)
			local on = hill(q, 0.45, 0.95, 1.9, 2.4)
			local blink = hill(q, 1.3, 1.36, 1.4, 1.48)
			n.neck -= 0.12 * on
			n.head += 0.3 * on
			n.lens = 0.95 * on
			n.p += V3(0.6 * h.m, -0.6, -0.4) * on
			n.r += V3(-0.12, 0, -0.08 * h.m) * on
			n.tilt -= (0.85 * on + 0.1 * sin(q * 5) * on) * h.m
			n.look -= 0.75 * h.m * on
			n.jaw -= 0.25 * on + 0.35 * blink
			n.open += 0.3 * on
			n.flap += 0.1 * sin(q * 8) * on
			if q > 0.8 and q < 1.32 then
				n.sit = { lean = -0.05, arm = 1.5, fold = 1, splay = 0.1, neck = 0.4, tip = -0.45 * h.m, turn = -0.9 * h.m, twist = -0.3 * h.m, hip = 0.7, knee = 1.3 } -- тоже наклонил голову
			elseif q >= 1.32 and q < 1.9 then
				n.sit = { lean = -0.4, arm = 2.7, fold = 0.2, splay = 0.9, neck = 0.4, turn = -0.9 * h.m, hip = 0.9, knee = 0.5 + 0.3 * sin(q * 34) }
				n.seat += V3(0.2, 1.6 * hill(q, 1.32, 1.42, 1.5, 1.8), 0.6)
			end
		end,
		-- Моё! Крылья настежь, морда в небо, рёв.
		function(h: any, n: any, q: number)
			local cry = hill(q, 0.55, 0.72, 1.45, 1.8)
			n.open += 1.25 * cry
			n.flap += (0.35 + 0.05 * sin(q * 38)) * cry
			n.r += V3(0.42 * cry, 0, 0.02 * sin(q * 44) * cry)
			-- Мотает мордой по небу и бьёт крыльями, сани под ним пляшут.
			local w = sin((q - 0.55) * 12)
			n.look += 0.45 * w * cry
			n.flap += 0.3 * sin((q - 0.55) * 12 + 1) * cry
			n.chest += V3(0, 0.12 * w, 0.06 * w) * cry
			n.roll += 0.06 * w * cry
			n.p += V3(0.25 * w * cry, (0.6 + 0.35 * sin((q - 0.55) * 24)) * cry, 0.3 * cry)
			n.neck += (0.42 + 0.03 * sin(q * 50)) * cry
			n.head += 0.3 * cry
			n.jaw -= 0.85 * cry
			n.gaze *= 1 - 0.95 * cry
			n.pitch += 0.07 * cry + 0.012 * sin(q * 57) * cry
			n.room = 0.35 * hill(q, 0.35, 0.75, 1.5, 2.1)
			local down = hill(q, 1.8, 1.95, 2.05, 2.4)
			n.neck -= 0.15 * down
			if cry > 0.3 then
				n.sit = { lean = 0.4 + 0.06 * sin(q * 41), arm = 2.4, fold = 1.4, splay = 0.35, neck = -0.4, turn = -0.4 * h.m, hip = 0.9, knee = 1.6 } -- зажал уши
				n.seat += V3(0, -0.4, 0.3)
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.2
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 4, quick = 34, pad = { 2.2, 6, 1.25 }, fight = { drag = 1.6, sit = 0.8, nose = 0.16, turn = 0.6, sled = 1 }, takes = #TAKE, deep = Color3.fromHex("1A1024"), glow = Color3.fromHex("FF7A1F"), zoom = 1,
		grain = { { "Wedge", V3(1, 0.9, 1.2), "3A3348" }, { "CornerWedge", V3(1.1, 1.1, 1.1), "5A4A5E" }, { "Block", V3(0.6, 0.6, 0.6), "FF7A1F", true }, { "Wedge", V3(1.1, 0.7, 1.1), "4A3B52" }, { "CornerWedge", V3(0.8, 1, 0.8), "FFB52E", true } } :: any,
		-- Крылья широкие и высоко: камера дальше всех, к концу ныряет под морду.
		eye = { { 0, 36, 8, 4 }, { 0.17, 43, 8, 1 }, { 0.34, 43, 8.5, 3 }, { 0.5, 41, 9, 5 }, { 0.68, 37, 9.5, 6 }, { 0.95, 34, 9.5, 7 }, { STOP - 0.05, 25, 9, 11 }, { STOP + 0.45, 20, 9.5, 16 }, { STOP + 1, 17.5, 10.5, 19 } },
		aim = { { 0, 0, 15, -24 }, { 0.17, 0, 20, -26 }, { 0.34, 0, 20, -19 }, { 0.5, 0, 18, -11 }, { 0.68, 0, 19, -7 }, { 0.95, 0, 17, -3 }, { STOP - 0.05, 0, 16.5, -3 }, { STOP + 0.45, 0, 18, -4 }, { STOP + 1, 0, 17.5, -2 } },
		wide = { { 0, 56 }, { 0.17, 68.2 }, { 0.34, 64.9 }, { 0.5, 58.7 }, { 0.68, 54.7 }, { 0.95, 50.9 }, { STOP - 0.05, 43.2 }, { STOP + 0.45, 43 }, { STOP + 1, 40.4 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.open, n.flap, n.cover, n.snort, n.fire = 0, 0, 0, 0, 0 -- крылья поверх ключей: раскрыть, поднять, укрыть каюра
		local flip, turn = V3(m, 1, 1), V3(1, m, m)
		n.p, n.r = v3(P, t) * flip, v3(R, t) * turn
		local c, neck = at(F, t)
		n.chest, n.neck = V3(c, 0, 0), neck
		n.head, n.jaw = at(HEAD, t)
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		local strain = hill(t, 0.56, 0.7, STOP - 0.06, STOP + 0.06)
		n.p += V3(0.3 * noise(t * 9, 1), 0.18 * noise(t * 13, 2), 0) * strain
		n.r += V3(0, 0.05 * sin(t * 11), 0.08 * sin(t * 9 + 1)) * strain
		n.roll = 0.08 * sin(t * 9 + 0.6) * strain + 0.09 * m * (ring(t - TOUCH, 22, 8) - ring(t - NEXT, 22, 8))
		n.yaw = 0.06 * m * (ring(t - TOUCH, 15, 6) - ring(t - NEXT, 15, 6)) + 0.04 * sin(t * 9) * strain
		n.squash = 0.8 * hill(t, STOP + 0.36, STOP + 0.44, STOP + 0.48, STOP + 0.7)
		n.gaze = 0.6 * ease((t - STOP - 0.35) / 0.4)
		n.look = -0.25 * m * strain - 0.12 * m * ease((t - STOP) / 0.6)
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		local q = t - STOP
		if q > 0 then
			local on = ease((q - 0.3) / 0.5)
			n.p += V3(0.16 * sin(live * 1.21), 0.14 * sin(live * 2.05), 0.1 * sin(live * 1.21 + 2)) * on
			n.r += V3(0.02 * sin(live * 2.05 - 0.4), 0, 0.03 * sin(live * 1.21 + 0.5)) * on
			n.chest += V3(0.04 * sin(live * 2.05 - 0.7), 0.05 * sin(live * 0.8), 0) * on
			n.neck += 0.06 * sin(live * 2.05 - 1.1) * on
			n.look += 0.14 * sin(live * 0.77) * on
			n.jaw -= 0.07 * (1 + sin(live * 2.05 - 1.5)) * on
			n.flap += 0.04 * sin(live * 2.05 - 0.9) * on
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

	-- От щиколотки до подушечки, которой берёт: в воздухе серединой ступни, сидя пальцами.
	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		local K, m = h.K, h.m
		local all, held = {}, {}
		for side = -1, 1, 2 do
			local name = if side < 0 then "LegBL" else "LegBR"
			local hit = if side == m then TOUCH else NEXT
			local perch = ease((t - STOP - 0.02) / 0.3)
			local turn = A(0, -side * 0.26, 0) * A(0.62 * (1 - perch) - 0.12 * perch, 0, 0)
			local spot = h.sled * CF(side * 4.1, h.edge[2] + 0.1, h.edge[1] - 1.1 + 1.1 * h.slim) * turn * CF(0, 2.5 * K, (3.2 + 1.4 * perch) * K)
			held[name] = if t >= hit then spot else nil
			local goal = spot
			if t < hit then
				-- Толкнулся, лапы подобрал, выбросил вперёд когтями.
				local x, y, z = at({ { 0, 0, -4, 0.6 }, { 0.12, 0, -5, 1.4 }, { 0.24, 0, -4.2, 3.2 }, { 0.33, 0.2, -3.4, 4.2 }, { 0.46, 1.2, -3.2, -4 }, { 0.6, 1.4, -2.8, -5 } }, t)
				local tilt = at({ { 0, 0 }, { 0.22, -0.95 }, { 0.36, -0.5 }, { 0.48, 0.7 } }, t)
				local air = h.base * CF((h.base:PointToObjectSpace(body.Position)) + V3(side * (2 + x), y, z) * K) * A(tilt, 0, 0)
				local limb = h.hang and h.hang[name]
				if limb then
					air = (body * limb):Lerp(air, ease(t / 0.26))
				end
				goal = air:Lerp(spot, clamp((t - hit + 0.195) / 0.195, 0, 1) ^ 1.4)
			end
			all[name] = goal
		end
		return all, held
	end

	local LINK = { "Tail", "Tail2", "Tail3" }
	local HOMES, END = { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }, V3(0, 3.95, 15.08)
	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local first, start = h.first or {}, ease(t / 0.14)
		local function set(name: string, r: Vector3)
			pose[name] = ((first[name] or Vector3.zero) :: Vector3):Lerp(r, start)
		end
		for side = -1, 1, 2 do
			local s = if side < 0 then "L" else "R"
			local cover = if side == m then n.cover else 0
			for i = 1, 3 do -- локоть и перепонка догоняют плечо
				local lift, fold, cup = at(WING, t - 0.045 * (i - 1))
				lift += n.flap * (if i == 1 then 1 else 0.6)
				fold = max(fold - n.open - 1.2 * cover, -0.6)
				local y = ({ 0.55, 0.75, 0.85 })[i] * fold
				local z = ({ 0.75, 0.55, 0.6 })[i] * lift - ({ 0, 0.25, 0.7 })[i] * max(0, fold) + 0.03 * sin(live * 23 + i) * hill(t, 0.55, 0.7, STOP - 0.1, STOP)
				-- Накрыл: крыло вперёд и вниз над санями.
				y -= ({ 0.55, 0.4, 0.2 })[i] * cover
				z -= ({ 0.1, 0.25, 0.3 })[i] * cover
				set(`Wing{s}{i}`, V3(-cup * (if i == 3 then 1 else 0.4), -side * y, side * z))
			end
		end
		-- Хвост: руль в полёте, потом якорь, потом третья опора.
		local base = h.base
		T.chain(h, pose, body, LINK, HOMES, END, function(root: Vector3): any
			local rel = base:PointToObjectSpace(root)
			local sway = 0.5 * sin(t * 8) * (1 - ease((t - TAIL) / 0.2))
			local air = V3(rel.X + sway * 6, rel.Y + (at({ { 0, -2 }, { 0.14, 3 }, { 0.26, -7 }, { 0.38, 5 }, { 0.5, -1.5 }, { 0.9, -4 } }, t)), rel.Z + 16)
			local nodes, index = h.rig.nodes, h.rig.index
			local a, b2, c = nodes[index.Tail].home, nodes[index.Tail2].home, nodes[index.Tail3].home
			local reach, drop = 0.96 * ((b2 - a).Magnitude + (c - b2).Magnitude), rel.Y - 1.1 * K
			local far = rel.Z + min(12 - 3 * ease((t - STOP) / 0.6), math.sqrt(max(4, reach * reach - drop * drop))) -- таз высоко: ставит хвост ближе
			local wag = (if h.calm or t > STOP + 0.8 then 2.4 * sin(live * 1.4) else 1.6 * sin(t * 17) * hill(t, TAIL, TAIL + 0.1, STOP - 0.1, STOP))
			local road = V3(rel.X + wag, T.floor(h, wag, far) + 1.1 * K, far)
			local u = ease((t - TAIL + 0.2) / 0.2)
			local p = air:Lerp(road, u)
			-- Не дотянулся: хвост висит и достаёт дорогу концом.
			local tip = V3(0.12 * wag, -0.25 * (1 - u) - clamp((p.Y - 1.2 * K) / (4 * K), 0, 0.9), 1)
			local b: any = { p = base * p, pole = base:VectorToWorldSpace(V3(0, 0.6, 1)), crest = V3(0, 1, 0), tip = base:VectorToWorldSpace(tip), face = base:VectorToWorldSpace(V3(0, 1, 0)), w = start }
			b.tip = if dt > 0 then T.whip(h, "tail", b.tip.Unit, dt, 20, 0.5) else h.whips and h.whips.tail.x or b.tip
			-- Отставший кончик скребёт по дороге, а не уходит под неё.
			local long = (END - h.rig.nodes[h.rig.index.Tail3].home / K).Magnitude * K
			local dir, least = b.tip.Unit, clamp((T.lay(h, 0, 0, far).Position.Y + 1.6 * K - b.p.Y) / long, -1, 0.5)
			if dir.Y < least then
				b.tip = (V3(dir.X, 0, dir.Z).Unit * math.sqrt(1 - least * least)) + V3(0, least, 0)
			end
			return b
		end)
		set("Tail4", V3(-0.35 + 0.12 * sin(live * 2.2), 0.2 * sin(live * 1.4 - 0.8), 0))
		if t >= TAIL then
			h.touch.tail = { at = V3(0, 0, 0), got = V3(0, 0, 0), bone = "Tail3", far = 1.1 * K, road = true }
		end
		for name, spot in select(2, way.limbs(h, t, n, body)) do
			h.touch[name] = { at = spot.Position, got = spot.Position, bone = name .. "3", far = 0 }
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		local ash, fire = Color3.fromHex("6B5B78"), Color3.fromHex("FF9A3C")
		local mid = n.p.Z * K
		if was < 0 then
			local a = Make.anchor(h.base, Rig.root)
			h.sparks = Make.emitter(a, { color = Color3.fromHex("FFE84A"), color2 = fire, size = 1.7, life = 0.5, speed = 52, spread = 32, rate = 60, gravity = 70 })
			h.sparks.Enabled = false
			-- Огонь: белое ядро, языки, искры и отсвет на всём, что рядом.
			local b = Make.anchor(h.base, Rig.root)
			h.flame = {
				Make.emitter(b, { tex = Art.glow, color = Color3.new(1, 1, 1), color2 = Color3.fromHex("FFD23F"), size = 4, life = 0.3, speed = 170, spread = 2, rate = 70, glow = 1 }),
				Make.emitter(b, { tex = Art.glow, color = Color3.fromHex("FF8A1F"), color2 = Color3.fromHex("C8281C"), size = 6, life = 0.42, speed = 140, spread = 8, rate = 90, glow = 0.7 }),
				Make.emitter(b, { color = Color3.fromHex("FFF3B0"), color2 = fire, size = 1.1, life = 0.7, speed = 95, spread = 14, rate = 45, gravity = 45, glow = 1 }),
			}
			for i, e in h.flame do
				if i < 3 then -- струя к концу толще и рвётся
					e.Size = NumberSequence.new(3 * i, 7 + 4 * i)
				end
			end
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = Color3.fromHex("FF8A2E"), 46, 0, false, b
			h.light = light
			h.tongues = {}
			for i = 1, 30 do
				local p: any = Instance.new(if i % 2 == 0 then "CornerWedgePart" else "WedgePart")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Material, p.Transparency, p.CFrame, p.Parent = Enum.Material.Neon, 1, h.base, Rig.root
				table.insert(h.parts, p)
				h.tongues[i] = p
			end
			h.glare = Make.part(V3(1, 1, 1), h.base, Color3.fromHex("FF9A3C"), Rig.root)
			h.glare.Material, h.glare.CastShadow, h.glare.Transparency = Enum.Material.Neon, false, 1
			table.insert(h.parts, h.glare)
			table.insert(h.parts, b)
		end
		local tail = h.rig:node("Tail4").Position
		local back = h.base:PointToObjectSpace(tail)
		h.sparks.Enabled = t > TAIL and t < STOP - 0.02
		h.sparks.Parent.CFrame = CF(tail) * h.base.Rotation * A(-0.6, 0, 0) + V3(0, -K, 0)
		local burn = n.fire
		for _, e in h.flame do
			e.Enabled = burn > 0.3
		end
		if burn > 0.02 or (h.burnt or 0) > 0.02 then
			-- Струя идёт над упряжкой вперёд, а не в сани.
			local mouth = h.rig:node("Jaw") * CF(0, 0.5 * K, -2.2 * K)
			local ahead = (mouth.LookVector * V3(1, 0.4, 1) + h.base.LookVector * 1.4 + V3(0, 0.02, 0)).Unit
			local from = CFrame.lookAt(mouth.Position, mouth.Position + ahead)
			h.flame[1].Parent.CFrame = from * A(-pi / 2, 0, 0)
			h.light.Brightness = 6 * burn * (0.85 + 0.15 * sin(t * 71))
			-- Языки: гранёные, бегут по струе, растут и рвутся на конце.
			for i, p in h.tongues do
				local u = (t * 3 + i / #h.tongues) % 1
				local size = burn * K * (0.9 + 1.5 * u) * (1 - 0.85 * u ^ 3)
				local turn = i * 2.4 + t * 9
				local wide = (0.15 + 2.3 * u) * K * (0.5 + 1 * abs(noise(i * 5.3, t * 3, 2)))
				p.Color = if u < 0.1 then Color3.fromHex("FFE27A") elseif u < 0.32 then Color3.fromHex("FF9A1F") elseif u < 0.65 then Color3.fromHex("FF5A14") else Color3.fromHex("C8321C")
				p.Transparency = if burn < 0.05 then 1 else 0.05 + 0.5 * u ^ 2
				p.Size = V3(size * 0.5, size * 0.7, size * 1.9)
				p.CFrame = from * CF(wide * math.cos(turn), wide * sin(turn) + 1.2 * K * u * u, -20 * K * (0.3 + 0.7 * burn) * u ^ 0.85) * A(0.75 * sin(turn), pi - 0.75 * math.cos(turn), turn) -- струя сперва короткая
			end
			local spot = h.base:PointToObjectSpace((from * CF(0, 0, -13 * K)).Position)
			h.glare.Size = V3(15 + 2 * sin(t * 53), 0.1, 44) * max(0.05, burn)
			h.glare.CFrame = T.lay(h, spot.X * 0.6, 0.05, spot.Z)
			h.glare.Transparency = 1 - 0.3 * burn
		end
		h.burnt = burn
		if was < STOP + 0.1 then
			T.rut(h, t, "tail", TAIL, 0, back.Z, 3.2)
			T.berm(h, t, "tailL", TAIL, 0, back.Z, -2.4, 2.8)
			T.berm(h, t, "tailR", TAIL, 0, back.Z, 2.4, 2.8)
		end
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > TOUCH and t < STOP + 0.02 then
			T.spray(h, t, was, 70, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local plough = t > TAIL and i % 3 > 0
				local from = if plough then T.lay(h, side * 2, 0.6, back.Z - 3) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if plough then V3(side * (22 + 30 * a), 44 + 40 * b, -20 + 34 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if plough then 0.9 + 1.5 * abs(c) + 0.6 * abs(a) else 0.6 + 0.8 * abs(c))
			end)
		end
		-- Каждый гребок бьёт ветром в дорогу.
		for _, beat in { 0.2, 0.56, 0.74, 1.07, STOP + 0.3 } do
			if now(beat) then
				Sound.play("snow_shake", if beat == 0.56 then 0.5 else 0.7)
				for side = -1, 1, 2 do
					Fx.burst(T.lay(h, side * 17, 1, mid - 4) * A(0, 0, -0.5 * side), if beat == 0.56 then 12 else 8, { color = ash, color2 = h.ground, size = 6, life = 0.6, speed = 38, spread = 60, smoke = true })
				end
				Fx.shake(if beat == 0.56 then 3.5 else 1.6)
			end
		end
		if now(TOUCH) or now(NEXT) then
			local side = if now(TOUCH) then m else -m
			Sound.play("smash", if side == m then 0.8 else 0.95)
			Sound.play("creak", 1.1)
			Fx.shake(if side == m then 5 else 3)
			Fx.burst(h.sled * CF(side * 3, h.edge[2], h.edge[1]), 12, { color = Color3.fromHex("FFE84A"), color2 = fire, size = 1.6, life = 0.4, speed = 40, spread = 80 })
		elseif now(TAIL) then
			Sound.play("land", 0.7)
			Fx.shake(2.6)
		elseif now(STOP) then
			for i = 1, 14 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = if i % 4 > 1 then T.lay(h, side * 2.5, 1, back.Z - 4) else h.sled * CF(side * h.size.X * 0.45, 0.5, -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (14 + 24 * abs(a)), 30 + 30 * b, -30 - 24 * abs(a))), 1 + 1.2 * abs(b))
			end
			for i = 1, min(2, #h.pets) do
				local p = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
				T.crack(h, T.lay(h, p.X, 0, p.Z), 3, 6)
			end
			Fx.shake(4)
			Sound.play("creak", 0.75)
			Sound.play("crack", 0.8)
		elseif now(STOP + 0.4) then -- сел всем весом
			Sound.play("land", 0.55)
			Sound.play("creak", 0.6)
			Fx.shake(5)
			for side = -1, 1, 2 do
				T.crack(h, T.lay(h, side * 4.5, 0, 6), 4, 9)
			end
			Fx.burst(h.sled * CF(0, 0.4, 5), 14, { color = ash, color2 = fire, size = 4, life = 0.6, speed = 34, spread = 85, smoke = true })
		end
		T.soar(h, t)
		T.grow(h, t)
		if h.take == 1 and now(STOP + 0.95) or h.take == 3 and now(STOP + 0.6) then
			Sound.voice("inferno_dragon", "roar")
			Sound.play("fire", 1)
			Fx.shake(3)
		elseif h.take == 2 and now(STOP + 1.32) then
			Sound.play("chomp", 0.9)
		end
		if n.snort > 0.5 and (h.snorted or 0) <= 0.5 then
			Sound.play("steam", 1)
			Fx.burst(h.rig:node("Head") * CF(0, 0, -3.6 * K) * A(-pi / 2, 0, 0), 12, { color = Color3.fromHex("8A7A94"), size = 2.6, life = 0.7, speed = 26, spread = 18, smoke = true })
		end
		h.snorted = n.snort
	end
	return way
end
