--!strict
-- Диметродон. Крокодилом: низкий длинный рывок с разинутой пастью, хвать корму и треплет сани, как добычу, волна идёт от головы до хвоста.
-- Хвост с размаху ложится поперёк дороги. На остановке поднимает корму в зубах, каюр съезжает к передку, и роняет сани на полозья. Потом кладёт подбородок на задок и разглядывает улов.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, clamp, max, min, noise = math.sin, math.pi, math.abs, math.clamp, math.max, math.min, math.noise

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	local SWEEP, LIFT, DROP = 0.74, STOP + 0.3, STOP + 0.62 -- хвост поперёк дороги, корма в воздухе, уронил
	local LAND = { FN = 0.46, FF = 0.5, BN = 0.56, BF = 0.6 }
	local STEP = { FN = STOP + 0.12, BF = STOP + 0.2, FF = STOP + 0.28, BN = STOP + 0.38 }

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 3.1, 9.6 }, { 0.11, 0, 2.3, 10.2 }, { 0.22, 0, 3.4, 9.2 }, { 0.34, 0, 3.9, 8 }, { TOUCH, 0, 3, 7.2 }, { 0.56, 0, 2.3, 7.2 }, { 0.72, 0, 2.5, 7.3 }, { 0.9, 0, 2.25, 7.2 }, { 1.1, 0, 2.5, 7.1 },
		{ STOP, 0, 2.15, 7.2 }, { STOP + 0.14, 0, 2.5, 6.9 }, { LIFT + 0.03, 0, 2.85, 7.1 }, { DROP - 0.06, 0, 2.9, 7.1 }, { DROP + 0.06, 0, 2.4, 7 }, { DROP + 0.3, 0, 2.7, 7 }, { STOP + 1.2, 0, 2.65, 7 },
	}
	local R = {
		{ 0, 0, 0, 0 }, { 0.11, -0.16, 0, 0 }, { 0.22, 0.24, 0.04, 0 }, { 0.34, 0.06, 0, 0.04 }, { TOUCH, -0.12, 0, 0 }, { 0.58, 0.04, 0, 0 }, { 1.1, 0.08, 0, 0 },
		{ STOP, 0.12, 0, 0 }, { STOP + 0.14, -0.1, 0, 0 }, { LIFT + 0.04, 0.13, 0, 0 }, { DROP - 0.06, 0.17, 0, 0 }, { DROP + 0.08, 0, 0, 0 }, { STOP + 1.2, 0.05, 0.02, 0 },
	}
	-- Нос вверх на рывке, потом корма вверх, потом бух.
	local PITCH = { { TOUCH, 0 }, { TOUCH + 0.07, 0.19 }, { TOUCH + 0.2, 0.05 }, { 0.8, 0.12 }, { 0.96, 0.05 }, { 1.12, 0.12 }, { STOP + 0.02, 0.18 }, { STOP + 0.16, 0 }, { LIFT, -0.36 }, { LIFT + 0.1, -0.4 }, { DROP - 0.05, -0.38 }, { DROP + 0.05, 0.02 }, { DROP + 0.13, 0.1 }, { DROP + 0.24, 0.03 }, { DROP + 0.45, 0.06 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.7 }, { STOP + 0.42, 0.08 }, { STOP + 0.6, 0 } }

	local SPINE = { "Chest", "Neck", "Head" }
	local SNOUT = V3(0, 4.55, -6.1) -- чем кусает
	local HOMES = { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }
	local TAIL, TIP = { "Tail", "Tail2", "Tail3" }, V3(-4.3, 5.4, 6.2)
	local PAWS = {
		F = { land = { N = LAND.FN, F = LAND.FF }, step = { N = STEP.FN, F = STEP.FF }, x = 2.5, z = 3.6, x2 = 2.4, z2 = 3.3, brace = 0.1, hop = 0.35, lift = 0.7,
			air = { { 0, 1.8, -2.4, -3.4 }, { 0.11, 2, -1.6, -2.4 }, { 0.25, 2.3, -1.8, -5 }, { 0.4, 2.4, -2.2, -5.2 } }, tilt = { { 0, 0 }, { 0.11, -0.4 }, { 0.25, 0.5 }, { 0.4, 0.3 } } },
		B = { land = { N = LAND.BN, F = LAND.BF }, step = { N = STEP.BN, F = STEP.BF }, x = 2.3, z = 7.6, x2 = 2.1, z2 = 7.4, brace = 0, hop = 0.35, lift = 0.7,
			air = { { 0, 1.6, -1.9, 0.6 }, { 0.12, 1.7, -2, 2.2 }, { 0.26, 1.9, -1.9, 2.8 }, { 0.42, 2.2, -1.7, 0.2 } }, tilt = { { 0, 0 }, { 0.12, -0.4 }, { 0.26, -0.9 }, { 0.42, 0 } } },
	}
	local function head(p: Vector3, dir: Vector3, crest: Vector3): any
		return { p = p, dir = dir.Unit, crest = crest }
	end
	local function mix(a: any, b: any, k: number): any
		return if k <= 0 then a elseif k >= 1 then b else { p = a.p:Lerp(b.p, k), dir = a.dir:Lerp(b.dir, k), crest = a.crest:Lerp(b.crest, k), grip = if k > 0.98 then b.grip else nil }
	end
	local function face(from: Vector3, to: Vector3, crest: Vector3): any
		return head(from, to - from, crest)
	end
	local function crown(h: any): Vector3
		return V3(h.eye.X, h.eye.Y - 0.6, h.eye.Z) + (h.shove or Vector3.zero)
	end

	local GESTURE: { any } = {
		-- Парус задрожал, кристаллы зазвенели.
		{ time = 2.1, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.7, 1) * k, u * time
			n.shiver += on
			n.p += V3(0.05 * sin(q * 44), 0.15, 0) * on
			n.maw -= 0.25 * on
			n.sit = if on > 0.5 then { lean = 0.35, arm = 2.4, fold = 1.4, splay = 0.3, neck = -0.3, hip = 0.9, knee = 1.5 } else n.sit
		end },
		-- Жуёт задок, задумался.
		{ time = 2.6, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.15, 0.85, 1) * k, u * time
			local bite = max(0, sin(q * 12))
			n.maw -= 0.3 * bite * on
			n.twist += 0.12 * sin(q * 6) * on
			n.pitch += 0.02 * (1 - bite) * on
			n.up += 0.12 * (1 - bite) * on
			n.sit = if on > 0.5 then { lean = 0.05, arm = 1.5, fold = 0.8, neck = 0.1, turn = -1.2 * h.m, twist = -0.4 * h.m, tip = 0.05 * sin(q * 12), hip = 0.8, knee = 1.3 } else n.sit
		end },
		-- Подтащил сани к себе, раз, два.
		{ time = 2.3, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			for _, a in { 0.35, 1.1 } do
				local load, pull = hill(q, a - 0.3, a, a + 0.05, a + 0.16) * k, hill(q, a + 0.05, a + 0.17, a + 0.3, a + 0.65) * k
				n.p += V3(0, 0.12 * load - 0.35 * pull, -0.15 * load + 0.55 * pull)
				n.hop -= 0.8 * pull
				n.pitch += 0.1 * pull
				n.r += V3(0.08 * pull, 0, 0)
			end
			n.sit = if u > 0.15 and u < 0.8 then { lean = 0.5, arm = 1.8, fold = 0.5, splay = 0.4, neck = -0.1, hip = 0.9, knee = 1.2 } else n.sit
		end },
		-- Отпустил, глянул на зрителя, зевнул во всю пасть, взял обратно.
		{ time = 3.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.16, 0.86, 1) * k, u * time
			local m, seat, yawn = h.m, crown(h), hill(q, 1, 1.45, 1.9, 2.25)
			local spot = V3(m * 5, seat.Y + 6 + 1.6 * yawn, h.edge[1] + 9)
			n.want = { on, head(spot, V3(m, -0.05 + 0.55 * yawn, -0.9), V3(-0.25 * m * yawn, 1, 0.3)) }
			n.maw -= 0.15 * on + 0.85 * yawn * k
			n.sit = if on > 0.6 then { lean = 0.2, arm = if yawn > 0.4 then 2.2 else 1.6, fold = if yawn > 0.4 then 1.4 else 0.8, neck = 0.1, turn = -1.1 * m, twist = -0.3 * m, hip = 0.8, knee = 1.3 } else n.sit -- зажал нос
		end },
	}
	local TAKE: { any } = {
		-- Прожевал, поморщился: невкусно. Выплюнул щепку и взял снова.
		function(h: any, n: any, q: number)
			local m, seat, stern = h.m, crown(h), h.edge[1]
			local on = hill(q, 0.95, 1.15, 2.1, 2.45)
			local chew = max(0, sin((q - 1.1) * 21)) * hill(q, 1.1, 1.2, 1.5, 1.56)
			local yuck, spit = hill(q, 1.5, 1.6, 1.68, 1.76), hill(q, 1.72, 1.79, 1.86, 2.05)
			n.want = { on, head(V3(m * (2 + 1.5 * yuck), seat.Y + 5 + 1.2 * yuck + 0.8 * spit, stern + 9.5), V3(m * (0.2 + 0.3 * spit), -0.3 + 0.45 * yuck - 0.25 * spit, -1), V3(0.5 * yuck * m, 1, 0.2)) }
			n.maw -= 0.3 * chew + 0.2 * yuck + 0.75 * spit
			n.twist += 0.5 * sin(q * 38) * hill(q, 1.52, 1.56, 1.66, 1.7)
			n.spit = spit
			if q > 1.05 and q < 1.72 then
				n.sit = { lean = -0.05, arm = 1.5, fold = 0.9, neck = 0.35, turn = -1.2 * m, twist = -0.4 * m, hip = 0.8, knee = 1.3 }
			elseif q >= 1.74 and q < 2.15 then
				n.sit = { lean = 0.8, arm = 2.4, fold = 1.3, splay = 0, neck = -0.5, hip = 1.2, knee = 1.8 }
			end
		end,
		-- Потрепал, как щенок тапку. Замер, наклонил голову: почему не пищит?
		function(h: any, n: any, q: number)
			local shake = sin((q - 0.95) * 24) * hill(q, 0.95, 1.08, 1.5, 1.65)
			n.wag += 0.62 * shake
			n.yaw += 0.1 * shake * h.m
			n.roll += 0.09 * sin((q - 0.95) * 24 - 0.6) * hill(q, 0.95, 1.08, 1.5, 1.65)
			n.up += 0.5 * abs(shake)
			n.seat += V3(1.1 * sin((q - 0.95) * 24 - 1.2) * hill(q, 1, 1.1, 1.5, 1.6), 0.3 * abs(shake), 0)
			local tilt = hill(q, 1.75, 1.95, 2.5, 2.8)
			local seat, stern = crown(h), h.edge[1]
			n.want = { tilt, face(V3(h.m * 1.5, seat.Y + 5.5, stern + 9), seat, V3(h.m * 0.9, 1, 0)) }
			n.maw -= 0.1 * tilt
			if q > 0.95 and q < 1.62 then
				n.sit = { lean = 0.3, arm = 1.9, fold = 0.2, splay = 0.9, neck = 0.2 * sin(q * 24), tip = 0.35 * sin((q - 0.95) * 24 - 1), hip = 0.8 + 0.4 * sin(q * 24), knee = 0.7 }
			elseif q >= 1.62 and q < 2.6 then
				n.sit = { lean = 0.1, arm = 1.4, fold = 0.9, neck = 0.1, tip = 0.16 * sin(q * 9), turn = -0.9 * h.m * ease((q - 1.8) / 0.2), hip = 0.8, knee = 1.3 } -- голова кругом
			end
		end,
		-- Навис, медленно открыл пасть над каюром. Каюр вжался. Щёлк в пяди от носа.
		function(h: any, n: any, q: number)
			local m, seat, stern = h.m, crown(h), h.edge[1]
			local on, gape = hill(q, 0.85, 1.15, 2, 2.35), ease((q - 1) / 0.55)
			local snap = ease((q - 1.68) / 0.09)
			local up = face(V3(0.3 * sin(q * 5), seat.Y + 8.5 + 1 * gape, stern + 8.5), seat + V3(0, 1.5, 0), V3(0, 1, 0.4))
			local down = face(V3(0, seat.Y + 5.6, stern + 5.6), seat + V3(0, 0, 0.4), V3(0, 1, 0.4))
			n.want = { on, mix(up, down, snap) }
			n.maw -= 1 * gape * (1 - ease((q - 1.72) / 0.05)) * on
			n.shiver += 0.7 * hill(q, 1.1, 1.4, 1.65, 1.75)
			n.p += V3(0, 0.25 * gape - 0.4 * snap, 0.2 * gape - 0.3 * snap) * on
			if q > 0.95 and q < 1.72 then
				n.sit = { lean = -0.1 - 0.35 * gape, arm = 1.6 + 0.7 * gape, fold = 0.9, splay = 0.2, neck = 0.35, turn = -0.7 * m, twist = -0.3 * m, tip = 0.05 * sin(q * 38), hip = 0.9, knee = 1.4 }
				n.seat += V3(0, -0.4, 0.9) * gape
			elseif q >= 1.72 and q < 2.1 then
				n.sit = { lean = -0.4, arm = 2.7, fold = 0.2, splay = 0.9, neck = 0.4, turn = -0.7 * m, hip = 0.9, knee = 0.5 + 0.3 * sin(q * 34) }
				n.seat += V3(0.5, 2 * hill(q, 1.72, 1.8, 1.88, 2.1), 0.9)
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.8
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 6, zoom = 1, pad = { 1.05, 1.9, 0.35 }, fight = { drag = 0.5, sit = 0.35, nose = 0.12, turn = 0.5, sled = 0.5 }, takes = #TAKE, deep = Color3.fromHex("5B3FA8"), glow = Color3.fromHex("9A6BFF"),
		spine = { bite = SPINE } :: any,
		grain = { { "Wedge", V3(0.7, 1.7, 0.7), "B58CFF" }, { "CornerWedge", V3(0.8, 1.5, 0.8), "7FE3FF", true }, { "Wedge", V3(1, 0.9, 1.2), "8F6BFF" }, { "CornerWedge", V3(1, 1.2, 1), "D9C6FF" }, { "Wedge", V3(0.6, 1.5, 0.6), "C9A2FF", true } } :: any,
		-- Зверь длинный и под парусом: камера дальше, сани правее середины.
		eye = { { 0, 38, 8, 5 }, { 0.2, 44, 7, 4 }, { TOUCH, 41, 8, 5 }, { 0.66, 36, 9.5, 5 }, { 0.95, 33, 9.5, 6.5 }, { STOP - 0.05, 25, 9.5, 10 }, { STOP + 0.35, 20, 10.5, 14 }, { STOP + 1, 17, 12.5, 18 } },
		aim = { { 0, 0, 15, -20 }, { 0.2, 0, 18, -21 }, { TOUCH, 0, 17, -16 }, { 0.66, 0, 16, -10 }, { 0.95, 0, 15, -5 }, { STOP - 0.05, 0, 14, -5 }, { STOP + 0.35, 0, 14, -6 }, { STOP + 1, 0, 13.5, -6 } },
		wide = { { 0, 53.8 }, { 0.2, 62.9 }, { TOUCH, 59.2 }, { 0.66, 50.8 }, { 0.95, 47.1 }, { STOP - 0.05, 40 }, { STOP + 0.35, 38.7 }, { STOP + 1, 37.1 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.want, n.maw, n.twist, n.wag, n.shiver, n.spit = nil, 0, 0, 0, 0, 0
		local flip, turn = V3(m, 1, 1), V3(1, m, m)
		n.p, n.r = v3(P, t) * flip, v3(R, t) * turn
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		-- Треплет: голова в одну сторону, таз в другую, хвост ещё позже.
		local strain = hill(t, TOUCH + 0.06, TOUCH + 0.18, STOP - 0.1, STOP + 0.04)
		local w = sin((t - TOUCH) * 16.5)
		n.wag, n.twist = w * strain, 0.8 * sin((t - TOUCH) * 16.5 - 0.5) * strain
		n.yaw = 0.17 * m * w * strain
		n.roll = 0.17 * sin((t - TOUCH) * 16.5 - 0.5) * strain
		n.r += V3(0, -0.13 * m * sin((t - TOUCH) * 16.5 - 0.9), 0.12 * sin((t - TOUCH) * 16.5 - 1.1)) * strain
		n.p += V3(0.45 * m * sin((t - TOUCH) * 16.5 - 1.3), 0, 0) * strain
		n.up = 0.5 * abs(w) * strain + h.size.Z * 0.36 * max(0, -sin(n.pitch)) + 0.9 * hill(t, DROP + 0.05, DROP + 0.13, DROP + 0.15, DROP + 0.27)
		n.squash = 0.9 * hill(t, DROP + 0.03, DROP + 0.08, DROP + 0.12, DROP + 0.4)
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		if t > LIFT - 0.12 and t < DROP then -- корма в воздухе: съехал в передок
			n.sit = { lean = 0.55, arm = 2.2, fold = 0.2, splay = 0.5, neck = 0.3, hip = 0.5, knee = 0.5 + 0.3 * sin(t * 31) }
			n.seat, n.spin = V3(0.4, 1.4, 2.4), -0.3
		elseif t >= DROP and t < DROP + 0.3 then
			n.sit = { lean = -0.35, arm = 2.6, fold = 0.2, splay = 0.8, neck = 0.3, hip = 1.1, knee = 0.8 }
			n.seat = V3(0.6, 1.4 + 1.6 * hill(t, DROP + 0.05, DROP + 0.13, DROP + 0.15, DROP + 0.27), 0.8)
		end
		local q = t - STOP
		if q > 0 then
			local on = ease((t - DROP - 0.1) / 0.4)
			n.p += V3(0.07 * sin(live * 1.13), 0.08 * sin(live * 1.9), 0.06 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.02 * sin(live * 1.9 - 0.5), 0.02 * sin(live * 1.13), 0.02 * sin(live * 1.13 + 0.6)) * on
			n.maw -= 0.05 * (1 + sin(live * 1.9 - 1)) * on
			n.twist += 0.1 * sin(live * 0.9) * on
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

	-- Голова в осях саней: root, где грудь.
	local function plan(h: any, t: number, n: any, root: Vector3): any
		local K, m = h.K, h.m
		local x, y, z = at({ { 0, 0, 1.9, -3.1 }, { 0.13, 0.5, 2.3, -2.5 }, { 0.26, 0.2, 3.2, -2.5 }, { 0.36, 0, 3.4, -3.1 }, { 0.5, 0, 1.6, -3.5 } }, t)
		local dip = at({ { 0, -0.35 }, { 0.14, -0.1 }, { 0.28, 0.45 }, { 0.4, 0.2 }, { 0.5, -0.1 } }, t)
		local out = head(root + V3(x * m, y, z) * K, V3(-0.25 * x * m, dip, -1), V3(0, 1, 0.2))
		local u = clamp((t - TOUCH + 0.31) / 0.21, 0, 1) ^ 1.1
		if u > 0 then
			-- Верх кормы в зубах: верхняя челюсть внутри, нижняя снаружи. Голова ходит вокруг прикуса.
			local free = hill(t, DROP - 0.07, DROP + 0.03, DROP + 0.12, DROP + 0.34) -- разжал зубы, сани упали, взял снова
			local bite = V3(0, h.edge[2] + 1.4 + 0.75 * hill(t, TOUCH - 0.06, TOUCH, 0.56, 0.8) + 0.55 * hill(t, STOP - 0.2, STOP - 0.04, STOP + 0.3, STOP + 0.5) + 7 * (1 - ease((t - TOUCH + 0.14) / 0.15)) + 2.6 * free, h.edge[1] + 0.1) -- сверху
			local lift = max(0, -sin(n.pitch))
			local dir = V3(-0.42 * n.wag * m, -0.5 + 0.35 * lift + 0.45 * (1 - ease((t - TOUCH + 0.04) / 0.2)), -1).Unit
			local hold = head(bite - dir * h.long, dir, V3(0.55 * n.twist, 1, 0.2))
			hold.grip = if free > 0.01 then nil else bite
			out = mix(out, hold, u)
		end
		if n.want and n.want[1] > 0 then
			local k = n.want[1]
			out = mix(out, n.want[2], k)
			out.p += V3(0, 0.35 * K * sin(pi * k), 0)
			if k > 0.02 then
				out.grip = nil
			end
		end
		return out
	end
	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		h.long = (SNOUT - h.rig.nodes[h.rig.index.Head].home / h.K).Magnitude * h.K
		local all, held = T.paws(h, t, body, PAWS)
		held.LegFL, held.LegFR = nil, nil -- передние висят на груди, она гнётся вместе с шеей
		return all, held
	end
	function way.teeth(h: any, t: number, n: any): { [string]: CFrame }
		local spec = plan(h, t, n, Vector3.zero)
		return if spec.grip then { bite = h.sled * CF(spec.p) } else {}
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local first, start = h.first or {}, ease(t / 0.2)
		local sled, base = h.sled, h.base
		local spec: any
		T.chain(h, pose, body, SPINE, HOMES, SNOUT, function(root: Vector3): any
			spec = plan(h, t, n, sled:PointToObjectSpace(root))
			return { grip = spec.grip, p = sled * spec.p, pole = base:VectorToWorldSpace(V3(0, 1, 0.3)), tip = sled:VectorToWorldSpace(spec.dir), face = base:VectorToWorldSpace(V3(0.25 * n.twist, 1, 0)), crest = sled:VectorToWorldSpace(spec.crest), w = start, hold = if spec.grip then 1 else 0.3 }
		end)
		local maw = -0.06 + n.maw + at({ { 0.08, 0 }, { 0.24, -0.85 }, { TOUCH - 0.1, -0.65 }, { TOUCH, -0.14 } }, t) - 0.4 * max(0, -sin(n.pitch)) - 0.6 * hill(t, DROP - 0.1, DROP, DROP + 0.1, DROP + 0.34)
		if n.want then
			maw += 0.24 * ease(n.want[1] * 2) -- борта в зубах нет
		end
		h.maw = maw
		local was = h.mawWas or 0
		maw = was + clamp(maw - was, -15 * h.dt, 15 * h.dt)
		h.mawNow = maw
		pose.Jaw = V3(clamp(maw, -1.1, 0.03), 0, 0)
		if spec.grip and t > TOUCH then
			h.touch.bite = { at = (sled * CF(spec.grip)).Position, got = V3(0, 0, 0), bone = "Head", off = CF(SNOUT * K - h.rig.nodes[h.rig.index.Head].home), far = 0 }
		end
		-- Парус отстаёт от тела и дрожит.
		local lean = -0.5 * n.r.Z - 0.08 * n.wag
		for i, name in { "SailA", "SailB", "SailC" } do
			local late = 0.1 * sin((t - TOUCH) * 16.5 - 1.2 - 0.6 * i) * hill(t, TOUCH + 0.1, TOUCH + 0.2, STOP - 0.1, STOP + 0.1) + 0.14 * ring(t - DROP - 0.03 * i, 26, 5)
			pose[name] = ((first[name] or Vector3.zero) :: Vector3):Lerp(V3(0.03 * sin(live * 1.9 - i * 0.5), 0, lean + late + 0.05 * n.shiver * sin(live * 71 + i * 2)), start)
		end
		-- Хвост: руль в прыжке, с размаху поперёк дороги, волна, потом лениво метёт.
		T.chain(h, pose, body, TAIL, HOMES, TIP, function(root: Vector3): any
			local rel = base:PointToObjectSpace(root) / K
			local x, y, z = at({ { 0, 0, -0.8, 5 }, { 0.14, -1.5, 0.6, 5 }, { 0.3, -3, 1.8, 4 }, { 0.5, -4.2, 3, 2.6 }, { SWEEP, 1.5, -1, 5 } }, t)
			local air = V3(rel.X + m * x, rel.Y + y, rel.Z + z)
			local w = sin((t - TOUCH) * 16.5 - 2) * hill(t, SWEEP, SWEEP + 0.1, STOP - 0.1, STOP + 0.1)
			local calm = ease((t - STOP - 0.1) / 0.3)
			-- На остановке хвост заносит дальше всех, к зрителю.
			local side = m * (2.2 * w + 3.6 * hill(t, STOP - 0.08, STOP + 0.16, STOP + 0.5, STOP + 1.1) + 1.7 * sin(live * 1.25) * calm)
			local px, pz = rel.X * 0.4 + side, rel.Z + 4.6 - 0.12 * abs(side) ^ 1.5
			local tap = 0.9 * hill(live % 4.1, 3, 3.35, 3.4, 3.55) * calm
			local road = V3(px, T.floor(h, px * K, pz * K) / K + 0.95 + tap, pz)
			local u = clamp((t - SWEEP + 0.16) / 0.16, 0, 1) ^ 1.4
			local tip = V3(-0.25 * side - 0.35 * m, 0.75, 0.7)
			local b: any = { p = base * (air:Lerp(road, u) * K), pole = base:VectorToWorldSpace(V3(-0.3 * m, 1, 0.2)), tip = base:VectorToWorldSpace(tip), face = Vector3.yAxis, w = start, hold = 0, low = T.lay(h, px * K, 0, pz * K).Position.Y + 1 * K }
			b.tip = if dt > 0 then T.whip(h, "tail", b.tip.Unit, dt, 18, 0.42) else h.whips and h.whips.tail.x or b.tip
			if u >= 1 and tap < 0.02 then
				h.touch.tail = { at = V3(0, 0, 0), got = V3(0, 0, 0), bone = "Tail3", far = 0.95 * K, road = true }
			end
			return b
		end)
		for name, spot in select(1, way.limbs(h, t, n, body)) do
			if t > (LAND :: any)[string.sub(name, 4, 4) .. (if (string.sub(name, 5, 5) == "R") == (m > 0) then "N" else "F")] then
				h.touch[name] = { at = spot.Position, got = spot.Position, bone = name .. "3", far = 0 }
			end
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		h.mawWas = h.mawNow
		local shard, light = Color3.fromHex("B58CFF"), Color3.fromHex("7FE3FF")
		local mid = n.p.Z * K
		if was < 0 then
			h.jets = {}
			for i = 1, 2 do
				local a = Make.anchor(h.base, Rig.root)
				local e = Make.emitter(a, { color = light, color2 = shard, size = 1.5, life = 0.5, speed = 50, spread = 34, rate = 45, gravity = 90 })
				e.Enabled = false
				h.jets[i] = { a = a, e = e }
				table.insert(h.parts, a)
			end
		end
		local front, hind = h.edge[1] + 3.6 * K, h.edge[1] + 7.6 * K
		for i, j in h.jets do
			local side = if i == 1 then m else -m
			j.e.Enabled = t > (if i == 1 then LAND.FN else LAND.FF) and t < STOP - 0.02
			j.a.CFrame = T.lay(h, side * 2.5 * K, 0.8, front - 3) * A(-0.9, 0, -0.6 * side)
		end
		if was < STOP + 0.1 then
			for side = -1, 1, 2 do
				local id = if side == m then "N" else "F"
				T.rut(h, t, "front" .. side, (LAND :: any)["F" .. id], side * 2.5 * K, front, 1.5 * K)
				T.rut(h, t, "hind" .. side, (LAND :: any)["B" .. id], side * 2.3 * K, hind, 1.2 * K)
				T.berm(h, t, "bank" .. side, (LAND :: any)["F" .. id], side * 2.5 * K, front, side * 1.1 * K, 2.4)
			end
		end
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > LAND.FN and t < STOP + 0.02 then
			T.spray(h, t, was, 62, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local paw = i % 4
				local from = if paw == 0 then h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1) else T.lay(h, side * 2.5 * K, 0.6, if paw == 1 then hind - 4 else front - 4)
				local v = if paw == 0 then V3(side * (24 + 16 * a), 20 + 18 * b, -30) else V3(side * (20 + 26 * a), 38 + 34 * b, -26 + 30 * c)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if paw == 0 then 0.5 + 0.7 * abs(c) else 0.7 + abs(c) + 0.4 * abs(a))
			end)
		end
		if now(0.12) then
			Sound.voice("crystal_dimetrodon", "effort")
			Fx.burst(T.lay(h, 0, 0.8, mid + 1.5 * K), 14, { color = h.ground, color2 = shard, size = 4.5, life = 0.5, speed = 36, spread = 70, smoke = true })
		elseif now(TOUCH) then
			Sound.play("chomp", 0.6)
			Sound.play("smash", 0.8)
			Sound.play("creak", 1)
			Fx.shake(5)
			local spot = h.sled * CF(0, h.edge[2], h.edge[1])
			Fx.burst(spot, 14, { color = Color3.new(1, 1, 1), color2 = light, size = 2, life = 0.4, speed = 42, spread = 80 })
			for i = 1, 6 do -- щепки
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				T.throw(h, t, spot.Position, h.base:VectorToWorldSpace(V3(50 * a, 26 + 24 * b, 10 + 30 * a)), 0.5 + 0.6 * abs(b))
			end
		elseif now(SWEEP) then
			Sound.play("land", 0.6)
			Sound.play("crack", 1.1)
			Fx.shake(3)
			local spot = h.base:PointToObjectSpace(h.rig:node("Tail3").Position)
			Fx.burst(T.lay(h, spot.X, 0.6, spot.Z), 12, { color = h.ground, color2 = light, size = 4, life = 0.5, speed = 38, spread = 80, smoke = true })
		elseif now(STOP) then
			for i = 1, 12 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = if i % 4 > 1 then T.lay(h, side * 2.5 * K, 1, front - 5) else h.sled * CF(side * h.size.X * 0.45, 0.5, -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (14 + 24 * abs(a)), 28 + 28 * b, -28 - 24 * abs(a))), 0.7 + 0.8 * abs(b))
			end
			for side = -1, 1, 2 do
				T.crack(h, T.lay(h, side * 2.5 * K, 0, front - 2), 4, 9)
			end
			for i = 1, min(2, #h.pets) do
				local p = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
				T.crack(h, T.lay(h, p.X, 0, p.Z), 3, 6)
			end
			Fx.shake(5)
			Sound.play("smash", 0.7)
			Sound.play("crack", 0.8)
		elseif now(LIFT) then
			Sound.play("creak", 0.8)
		elseif now(DROP + 0.04) then -- бух
			Sound.play("smash", 0.6)
			Sound.play("land", 0.6)
			Fx.shake(5.5)
			T.crack(h, T.lay(h, 0, 0, h.edge[1]), 5, 7)
			for side = -1, 1, 2 do
				Fx.burst(T.lay(h, side * h.size.X * 0.5, 0.4, h.edge[1] - 2) * A(0, 0, -0.9 * side), 10, { color = h.ground, color2 = light, size = 3.6, life = 0.6, speed = 34, spread = 50, smoke = true })
			end
		end
		T.soar(h, t)
		T.grow(h, t)
		if h.take == 1 then
			for _, a in { 1.2, 1.5 } do
				if now(STOP + a) then
					Sound.play("chomp", 1.2)
				end
			end
			if now(STOP + 1.79) then
				Sound.play("splat", 1.2)
				local spot = h.rig:node("Head") * CF(0, -1 * K, -2.8 * K)
				for i = 1, 4 do
					T.throw(h, t, spot.Position, spot.LookVector * 34 + V3(10 * noise(i * 3.3, h.seed), 14, 0), 0.8 + 0.3 * i)
				end
				Fx.burst(spot * A(-pi / 2, 0, 0), 9, { color = Color3.fromHex("8A5A33"), color2 = Color3.fromHex("D9A05B"), size = 1.6, life = 0.7, speed = 40, spread = 22 })
			end
		elseif h.take == 2 and now(STOP + 1) then
			Sound.voice("crystal_dimetrodon", "pain")
			Sound.play("creak", 1.2)
		elseif h.take == 3 and now(STOP + 1.76) then
			Sound.play("chomp", 0.6)
			Fx.shake(4)
		elseif h.take == 3 and now(STOP + 1.05) then
			Sound.voice("crystal_dimetrodon", "roar")
		end
		if n.shiver > 0.5 and (h.rang or 0) <= 0.5 then
			Sound.play("ice", 1.2)
		end
		h.rang = n.shiver
	end
	return way
end
