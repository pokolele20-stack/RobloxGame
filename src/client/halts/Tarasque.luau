--!strict
-- Тараск. Падает с неба за кормой: по дороге кругом идёт волна, сани подбрасывает, и на приземлении он прижимает их лапой.
-- Солнце над панцирем тянет к себе обломки: пока он тормозит, они кружат вокруг, на остановке всё падает.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, clamp, max, min, noise = math.sin, math.cos, math.pi, math.abs, math.clamp, math.max, math.min, math.noise
local hex = Color3.fromHex

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	local PIN = 0.86 -- лапа прижала сани

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 6.1, 15.5 }, { 0.09, 0, 6.4, 16 }, { 0.19, -0.3, 9.4, 15.6 }, { 0.27, -0.6, 13.3, 14.7 }, { 0.34, -0.7, 11.8, 13.9 }, { TOUCH, -0.4, 7.3, 12.7 }, { 0.53, -0.4, 6.2, 12.5 }, { 0.64, -0.4, 6.2, 12.6 }, { 0.77, -0.9, 5.5, 12.9 },
		{ PIN, -1.2, 5.7, 12.4 }, { 0.96, -1.2, 5.7, 12.5 }, { 1.06, -1.2, 5.65, 12.7 }, { 1.2, -1.2, 5.8, 12.5 }, { STOP, -1.2, 5.7, 12.7 }, { STOP + 0.14, -1.2, 5.9, 12.4 }, { STOP + 0.34, -1.2, 5.5, 12.6 }, { STOP + 0.6, -0.9, 5.9, 12.8 }, { STOP + 1, -0.7, 5.9, 12.8 },
	}
	-- Наклон, разворот (минус: мордой к зрителю), крен.
	local R = {
		{ 0, 0, 0, 0 }, { 0.09, 0, 0, 0 }, { 0.19, 0.38, -0.06, 0.05 }, { 0.29, 0.2, -0.1, 0.05 }, { 0.38, -0.05, -0.13, 0 }, { TOUCH, -0.08, -0.14, 0 }, { 0.53, -0.04, -0.14, 0 }, { 0.64, 0, -0.11, -0.06 }, { 0.77, 0.02, -0.06, -0.12 },
		{ PIN, -0.05, -0.15, 0.06 }, { 0.96, -0.06, -0.15, 0.05 }, { 1.06, 0.05, -0.11, 0 }, { 1.18, -0.04, -0.14, 0.04 }, { STOP, -0.02, -0.13, 0 }, { STOP + 0.14, -0.1, -0.15, 0 }, { STOP + 0.34, 0.03, -0.14, 0.02 }, { STOP + 0.6, -0.02, -0.15, 0 }, { STOP + 1, 0, -0.15, 0 },
	}
	local C = { { 0, 0 }, { 0.1, -0.05 }, { 0.22, 0.2 }, { 0.4, -0.1 }, { 0.56, -0.16 }, { 0.8, 0.04 }, { 0.94, -0.12 }, { 1.1, 0.06 }, { STOP + 0.05, 0.08 }, { STOP + 0.22, -0.12 }, { STOP + 0.5, 0.03 }, { STOP + 1, 0 } }
	-- Шея (плюс: вверх), голова, пасть.
	local F = {
		{ 0, 0, 0, -0.1 }, { 0.1, 0.1, 0.05, 0 }, { 0.24, 0.3, 0.15, -0.6 }, { 0.4, 0.25, 0.05, -0.9 }, { 0.55, 0.08, 0, -0.1 }, { 0.66, 0.34, 0.1, -0.35 }, { 0.78, 0.38, 0.1, -0.5 }, { 0.94, 0.2, -0.15, -0.05 }, { 1.08, 0.36, -0.05, -0.35 }, { 1.2, 0.24, -0.1, -0.05 },
		{ STOP, 0.3, 0.05, -0.7 }, { STOP + 0.2, 0.16, -0.15, -0.15 }, { STOP + 0.5, 0.36, -0.25, -0.05 }, { STOP + 1, 0.34, -0.25, -0.05 },
	}
	-- Сани на волне: подбросило, повисли, лапа вбила обратно.
	local UP = { { 0.52, 0 }, { 0.62, 2.2 }, { 0.7, 3.1 }, { 0.78, 2 }, { PIN, 0 }, { 0.92, 0.5 }, { 0.98, 0 } }
	local PITCH = { { 0.5, 0 }, { 0.6, 0.3 }, { 0.72, 0.1 }, { 0.8, 0 }, { PIN, 0.08 }, { 0.93, 0.16 }, { 1.05, 0.13 }, { STOP - 0.06, 0.08 }, { STOP + 0.05, 0.2 }, { STOP + 0.2, -0.05 }, { STOP + 0.36, 0.06 }, { STOP + 0.56, 0.03 }, { STOP + 0.8, 0.04 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.7 }, { STOP + 0.42, 0.08 }, { STOP + 0.6, 0 } }

	local FEET = {
		F = { land = { N = TOUCH, F = TOUCH + 0.03 }, step = { N = STOP + 9, F = STOP + 0.3 }, slip = 0.35, fall = 0.17, x = 4, z = 3.7, x2 = 3.9, z2 = 3.2, brace = 0, hop = 0.5, lift = 1.3,
			air = { { 0, 4.3, -4.6, -8.6 }, { 0.12, 4.4, -3, -8 }, { 0.24, 4.6, -2.6, -9.6 }, { 0.4, 4.8, -3.3, -9.4 } }, tilt = { { 0, 0 }, { 0.12, -0.3 }, { 0.26, 0.5 }, { 0.42, 0.1 } } },
		M = { land = { N = 0.51, F = 0.54 }, step = { N = STOP + 0.24, F = STOP + 0.4 }, slip = 0.35, fall = 0.17, x = 4.7, z = 8.9, x2 = 4.7, z2 = 9.1, brace = 0, hop = 0.5, lift = 1.3,
			air = { { 0, 5.2, -4.6, -4 }, { 0.12, 5.2, -4, -3 }, { 0.26, 5.6, -4.4, -4 }, { 0.42, 5.6, -3.2, -4 } }, tilt = { { 0, 0 }, { 0.2, -0.4 }, { 0.4, 0 } } },
		B = { land = { N = 0.52, F = 0.55 }, step = { N = STOP + 0.46, F = STOP + 0.34 }, slip = 0.35, fall = 0.17, x = 4, z = 14.5, x2 = 4, z2 = 14.3, brace = 0, hop = 0.5, lift = 1.3,
			air = { { 0, 4.4, -4.5, 2.4 }, { 0.12, 4.4, -5, 3 }, { 0.26, 4.6, -4.6, 4 }, { 0.42, 4.8, -3.4, 2.6 } }, tilt = { { 0, 0 }, { 0.14, -0.4 }, { 0.3, -0.8 }, { 0.46, 0 } } },
	}
	local TAIL, TIP, SKY = { "Tail", "Tail2", "Tail3" }, V3(0, 11.53, 11.25), { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }

	local function crown(h: any): Vector3
		return V3(h.eye.X, h.eye.Y - 0.6, h.eye.Z) + (h.shove or Vector3.zero)
	end
	local GESTURE: { any } = {
		-- Крутит солнышко над спиной, следит за ним носом.
		{ time = 2.8, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.8, 1) * k, u * time
			n.sun += 7 * on
			n.gaze *= 1 - 0.95 * on
			n.look += 0.5 * sin(q * 5) * on
			n.head += (0.25 + 0.2 * cos(q * 5)) * on
			n.neck += 0.15 * on
			n.tilt += 0.2 * sin(q * 5 + 0.6) * on
			n.ears += 0.6 * on
		end },
		-- Придавил сильнее: сани скрипнули, каюр присел.
		{ time = 2.2, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			local push = max(hill(q, 0.2, 0.4, 0.55, 0.75), hill(q, 0.95, 1.15, 1.35, 1.6)) * k
			n.p += V3(0, -0.3, -0.25) * push
			n.r += V3(-0.05, 0, 0.05) * push
			n.pitch += 0.05 * push
			n.squash += 0.6 * push
			n.jaw -= 0.15 * push
			n.tilt += 0.15 * push
		end },
		-- Обнюхал макушку. Чихнул звёздами.
		{ time = 2.7, run = function(h: any, n: any, u: number, time: number, k: number)
			local q = u * time
			local sniff, load, puff = hill(q, 0.1, 0.4, 0.9, 1.2) * k, hill(q, 1, 1.4, 1.5, 1.58) * k, hill(q, 1.52, 1.58, 1.68, 2.1) * k
			n.neck -= 0.16 * sniff - 0.3 * load + 0.22 * puff
			n.head += 0.04 * sin(q * 34) * sniff
			n.jaw -= 0.3 * load + 0.6 * puff
			n.p += V3(0, 0.4 * load - 0.3 * puff, 0.4 * load - 0.3 * puff)
			n.sneeze = q > 1.54 and q < 1.62
			n.sit = if q > 1.5 and q < 2.3 then { lean = 0.6, arm = 2, fold = 1.2, neck = -0.5, hip = 0.8, knee = 1.4 } else n.sit
		end },
		-- Переступил всеми шестью, как кот перед сном.
		{ time = 2.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.12, 0.85, 1) * k, u * time
			n.march = on * sin(q * 9)
			n.r += V3(0, 0, 0.035 * sin(q * 9)) * on
			n.p += V3(0.12 * sin(q * 9), 0.08 * abs(sin(q * 9)), 0) * on
			n.tilt -= 0.12 * sin(q * 9) * on
		end },
	}
	local TAKE: { any } = {
		-- Невесомость: каюра уносит вверх, он гребёт руками, тараск удивлён не меньше. Шлёп обратно.
		function(h: any, n: any, q: number)
			local m = h.m
			local up = ease((q - 0.35) / 0.8) * (1 - clamp((q - 1.62) / 0.2, 0, 1) ^ 2)
			n.sun += 9 * up
			n.weigh = up
			n.gaze = max(n.gaze, 0.95 * up)
			n.head += 0.1 * up
			n.neck += 0.2 * up
			n.p += V3(0, 0.3, 0.9) * up
			n.ears += 0.9 * up
			n.tilt += 0.3 * hill(q, 0.8, 1, 1.5, 1.65)
			local thud = hill(q, 1.8, 1.86, 1.9, 2.2)
			n.jaw -= 0.45 * hill(q, 1.75, 1.85, 2.3, 2.6)
			n.squash += 1.1 * thud
			n.pitch += 0.06 * thud
			if q > 0.35 and q < 1.84 then
				local s = sin(q * 11)
				n.sit = { lean = 0.35 + 0.15 * s, arm = 1.7 + 0.7 * s, fold = 0.5 + 0.3 * cos(q * 11), splay = 0.8, neck = 0.1, turn = -0.3 * m, tip = 0.5 * sin(q * 3.6) * up, hip = 0.5 + 0.4 * s, knee = 0.8 - 0.4 * s }
				n.seat = V3(2.6 * up, 1 + 3.4 * up + 0.2 * sin(q * 5), 0.6 + 2.4 * up)
				n.spin += 1.1 * up
			elseif q >= 1.84 and q < 2.5 then
				n.sit = { lean = 0.8, arm = 2.3, fold = 0.2, splay = 1, neck = -0.4, hip = 1.4, knee = 0.3 }
				n.seat = V3(0.5, 0.2, 0.6)
			end
		end,
		-- Сам испугался грохота: втянул голову. Высунулся одним глазом, а каюр машет. Бу!
		function(h: any, n: any, q: number)
			local m = h.m
			local hide = ease((q - 0.3) / 0.14) * (1 - 0.45 * ease((q - 1.05) / 0.3)) * (1 - ease((q - 1.75) / 0.12))
			n.hide = hide
			n.neck -= 0.45 * hide
			n.head += 0.2 * hide
			local peek = hill(q, 0.95, 1.12, 1.7, 1.8) -- выглядывает сверху
			n.neck += 0.4 * peek
			n.p += V3(0, 0.7, 0.6) * peek
			n.p += V3(0, -0.55, 2) * hide
			n.ears -= 0.8 * hide
			n.gaze *= 1 - 0.8 * ease((q - 0.25) / 0.1) * (1 - ease((q - 1) / 0.2))
			n.r += V3(0, 0, 0.015 * sin(q * 43)) * hide
			n.look -= 0.5 * m * hill(q, 0.3, 0.44, 0.95, 1.2) -- отвернулся к зрителю: страшно
			n.tilt += 0.4 * hill(q, 1.1, 1.3, 1.65, 1.78)
			local boo = hill(q, 1.76, 1.88, 2.25, 2.7)
			n.neck += 0.4 * boo
			n.jaw -= 0.95 * boo
			n.p += V3(0, 0.6, 1) * boo
			n.tilt += 0.03 * sin(q * 45) * boo
			if q > 0.55 and q < 1.2 then
				n.sit = { lean = -0.05, arm = 1.3, fold = 1, splay = 0.3, neck = 0.35, turn = -1 * m, twist = -0.4 * m, tip = -0.3 * m, hip = 0.7, knee = 1.1 } -- ау?
			elseif q >= 1.2 and q < 1.8 then
				n.sit = { lean = -0.1, arm = 2.7, fold = 0.2, splay = 0.4 + 0.5 * sin(q * 20), neck = 0.35, turn = -0.9 * m, twist = -0.3 * m, hip = 0.6, knee = 0.8 }
			elseif q >= 1.8 and q < 2.5 then
				n.sit = { lean = -0.5, arm = 2.5, fold = 0.2, splay = 1, neck = 0.5, turn = -0.6 * m, hip = 1, knee = 0.5 + 0.3 * sin(q * 36) }
				n.seat += V3(0.4, 2 * hill(q, 1.8, 1.9, 2, 2.25), 1)
			end
		end,
		-- Набегался: кладёт голову рядом с санями, щекой к борту, мордой к зрителю. Вздыхает. Каюр чешет его за ухом.
		function(h: any, n: any, q: number)
			local m = h.m
			local down = ease((q - 0.35) / 0.5) * (1 - ease((q - 2.7) / 0.4))
			local rest = down * (0.5 + 0.5 * ease((q - 0.8) / 0.1))
			n.neck -= 0.55 * rest
			n.head += 0.4 * rest
			n.look -= 0.62 * m * rest
			n.tilt -= 0.12 * rest
			n.p += V3(1 * m * rest, -0.7 * rest, 0.8 * rest)
			n.gaze *= 1 - 0.95 * rest
			n.ears -= 0.5 * rest
			local load, sigh = hill(q, 0.95, 1.2, 1.25, 1.35), hill(q, 1.28, 1.36, 1.6, 2)
			n.p += V3(0, 0.35 * load - 0.25 * sigh, 0)
			n.jaw -= 0.12 * load + 0.32 * sigh
			n.sigh = q > 1.3 and q < 1.6
			n.pitch += 0.05 * rest
			n.squash += 0.5 * hill(q, 0.82, 0.88, 0.92, 1.1)
			if q > 0.6 and q < 1.3 then
				n.sit = { lean = 0.25, arm = 1.7, fold = 1.2, splay = 0, neck = 0.3, turn = -0.8 * m, hip = 1, knee = 1.6 }
			elseif q >= 1.3 and q < 1.7 then
				n.sit = { lean = 0.75 + 0.05 * sin(q * 50), arm = 2.4, fold = 0.2, splay = 0.6 + 0.2 * sin(q * 44), neck = -0.1, turn = 0.3 * m, hip = 0.6, knee = 0.5 }
				n.seat += V3(0, 0.6, 1.2)
			elseif q >= 1.7 and q < 2.7 then
				n.sit = { lean = -0.2, arm = 1.7, fold = 0.35 + 0.25 * sin(q * 17), splay = 0.15, neck = 0.2, turn = -1.1 * m, twist = -0.7 * m, hip = 0.6, knee = 0.9 }
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.5
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 5, zoom = 1.05, pad = { 1.95, 3.7, 1.05 }, fight = { drag = 0.35, sit = 0.25, nose = 0.02, turn = 0.4, sled = 0.8 }, takes = #TAKE, deep = hex("2A1B5C"), glow = hex("9A6BFF"), spine = {} :: any,
		grain = { { "Wedge", V3(1, 0.7, 1.2), "8E7BD0" }, { "CornerWedge", V3(1, 0.9, 0.9), "FFD84A", true }, { "Block", V3(0.9, 0.6, 0.7), "A48CF0" }, { "Wedge", V3(0.7, 1.1, 0.8), "C9BCF5" }, { "Ball", V3(0.6, 0.6, 0.6), "FF9A3C", true } } :: any,
		eye = { { 0, 44, 10, 6 }, { 0.2, 50, 9, 6 }, { TOUCH, 48, 9, 6 }, { 0.7, 42, 9, 5 }, { 0.95, 38, 9.5, 7 }, { STOP - 0.05, 30, 9.5, 11 }, { STOP + 0.4, 22, 10, 14 }, { STOP + 1, 18.5, 10.5, 17 } },
		aim = { { 0, 0, 17, -20 }, { 0.2, 0, 26, -20 }, { 0.3, 0, 25, -18 }, { TOUCH, 0, 19.5, -13 }, { 0.62, 0, 16.5, -10 }, { 0.95, 0, 15.5, -7 }, { STOP - 0.05, 0, 16, -6 }, { STOP + 0.4, 0, 15.5, -6 }, { STOP + 1, 0, 14.5, -6 } },
		wide = { { 0, 52 }, { 0.2, 64 }, { TOUCH, 60 }, { 0.7, 54 }, { 0.95, 52 }, { STOP - 0.05, 48 }, { STOP + 0.4, 44 }, { STOP + 1, 39.5 } },
	} :: any

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.sun, n.hide, n.march, n.weigh, n.sneeze, n.sigh = 1.2, 0, 0, 0, false, false
		n.p, n.r = v3(P, t) * V3(m, 1, 1), v3(R, t) * V3(1, m, m)
		n.p += V3(0, 0.38 * hill(t, 0.38, 0.48, 0.53, 0.66) + (if h.two then 0.55 * ease((t - 0.64) / 0.26) else 0) + (if h.two then 0.25 else 0.45) * hill(t, 1.36, 1.46, 1.53, 1.66), 0) -- сел на лапы и прижал корму: плечи над дорогой
		n.chest = V3((at(C, t)), 0.5 * n.r.Y, 0)
		n.neck, n.head, n.jaw = at(F, t)
		n.neck += (if h.two then 0.24 else 0.04) * hill(t, 0.5, 0.63, 0.76, 0.92) -- друга подбросило под самую челюсть
		n.look = -0.25 * m * hill(t, 0.3, 0.5, STOP, STOP + 0.4)
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		n.up = (at(UP, t)) + 0.8 * hill(t, STOP + 0.14, STOP + 0.2, STOP + 0.22, STOP + 0.34)
		n.roll = 0.13 * m * hill(t, 0.54, 0.66, 0.76, PIN)
		n.sun += 9 * hill(t, 0.5, 0.8, STOP - 0.1, STOP + 0.1)
		local strain = hill(t, PIN, PIN + 0.08, STOP - 0.06, STOP + 0.06)
		n.r += V3(0.012 * sin(t * 43), 0, 0.02 * sin(t * 37)) * strain
		n.jaw += 0.05 * sin(t * 39) * strain
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		if t > 0.56 and t < PIN then -- все повисли в воздухе
			local s = sin(t * 22)
			n.sit = { lean = 0.1 + 0.2 * s, arm = 2.7, fold = 0.2, splay = 0.7, neck = 0.3, turn = -0.5 * m, tip = 0.25 * s, hip = 0.5, knee = 0.5 + 0.3 * s }
			n.seat = V3(0.4, 0.8 + 2.4 * hill(t, 0.56, 0.72, 0.76, PIN), 0.4)
		elseif t >= PIN and t < PIN + 0.12 then
			n.sit = { lean = 0.7, arm = 1.5, fold = 0.6, splay = 0.8, neck = -0.3, hip = 1.3, knee = 1.2 }
			n.squash += 0.9
		end
		local q = t - STOP
		if q > 0 then
			local on = ease((q - 0.3) / 0.5)
			n.p += V3(0.04 * sin(live * 1.13), 0.07 * sin(live * 1.8), 0.05 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.018 * sin(live * 1.8 - 0.5), 0.015 * sin(live * 1.13), 0.018 * sin(live * 1.13 + 0.6)) * on
			n.chest += V3(0.025 * sin(live * 1.8 - 0.8), 0, 0) * on
			n.tilt += 0.05 * sin(live * 0.9) * on
			n.jaw -= 0.03 * (1 + sin(live * 1.8 - 1)) * on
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

	-- Шесть лап пашут, ближняя передняя поднимается и вбивает задок саней в дорогу.
	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		local K, m = h.K, h.m
		local all, held = T.paws(h, t, body, FEET)
		local name = if m > 0 then "LegFR" else "LegFL"
		local ankle = h.rig.nodes[h.rig.index[name .. "3"]].home.Y
		if t > 0.52 then
			local pin = h.sled * CF(m * (if h.two then 1.45 else 0.8) * K, h.edge[2] + ankle + 0.03 * K, h.edge[1] + 0.9 * h.slim + (if h.two then 2.2 else 0.78) * K) * A(0, 0.2 * m, 0)
			local high = body * CF(m * 4 * K, 1.5 * K, -11.2 * K) * A(0.5, 0, 0)
			local up, down = ease((t - 0.52) / 0.24), clamp((t - PIN + 0.36) / 0.36, 0, 1)
			local spot = (all[name] :: CFrame):Lerp(high, up)
			all[name] = spot:Lerp(pin, down) + h.base.RightVector * (if h.two then 0.6 else 0.4) * m * sin(pi * down) + V3(0, 1.4 * sin(pi * down), 0) -- мимо седоков и кормы
			held[name] = if down >= 1 then pin else nil
		end
		if n.march ~= 0 then
			local i = 0
			for id, spot in all do
				i += 1
				if id ~= name then
					local lift = max(0, n.march * (if id:sub(4, 4) == "M" == (id:sub(5, 5) == "L") then 1 else -1))
					all[id] = spot + V3(0, 0.6 * K * lift, 0)
					held[id] = if lift > 0.03 then nil else held[id]
				end
			end
		end
		return all, held
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local base, start = h.base, ease(t / 0.2)
		h.orb = (h.orb or 0) + n.sun * dt
		pose.Sun = V3(0.12 * sin(h.orb * 0.7), h.orb % (2 * pi), 0)
		pose.ManeL, pose.ManeR = V3(0, 0, 0.1 * sin(live * 1.8) + 0.25 * n.tilt - 0.3 * n.hide), V3(0, 0, -0.1 * sin(live * 1.8) + 0.25 * n.tilt + 0.3 * n.hide)
		T.chain(h, pose, body, TAIL, SKY, TIP, function(root: Vector3): any
			local rel = body:PointToObjectSpace(root) / K
			local whip = at({ { 0, 0 }, { 0.12, 0.5 }, { 0.3, -1 }, { TOUCH, -0.6 }, { 0.62, 1.6 }, { 0.8, -1 }, { STOP, 1.2 }, { STOP + 0.16, -1.2 }, { STOP + 0.5, 0.4 }, { STOP + 1, 0 } }, t) * m
			local high = at({ { 0, 1 }, { 0.12, 1.8 }, { 0.3, -0.6 }, { TOUCH, 2.6 }, { 0.6, 0 }, { 0.8, 1.6 }, { PIN, 2.2 }, { 0.98, 0.4 }, { STOP, 1 }, { STOP + 0.12, 2.2 }, { STOP + 0.4, 0.8 }, { STOP + 1, 1.2 } }, t)
			local wag = 1 * sin(live * 1.4) * ease((t - STOP - 0.3) / 0.6)
			local p = base:PointToObjectSpace(body * ((rel + V3(whip + wag, high, 3)) * K))
			p = V3(p.X, max(p.Y, T.floor(h, p.X, p.Z) + 1.6 * K), p.Z)
			local tip = body:VectorToWorldSpace(V3(0.6 * whip + 0.6 * wag, 3, 0.4))
			local b: any = { p = base * p, pole = -base.UpVector, tip = tip, face = Vector3.yAxis, w = start, hold = 0, low = (base * V3(0, T.floor(h, p.X, p.Z) + 1.4 * K, 0)).Y }
			b.tip = if dt > 0 then T.whip(h, "tail", b.tip.Unit, dt, 16, 0.4) else h.whips and h.whips.tail.x or b.tip
			return b
		end)
		pose.Tail4 = V3(0.1 * sin(live * 1.4 - 1) - 0.3 * hill(t, TOUCH, 0.56, 0.6, 0.8), 0, 0.25 * sin(live * 1.4 - 1.2))
		for name, spot in select(2, way.limbs(h, t, n, body)) do
			h.touch[name] = { at = spot.Position, got = spot.Position, bone = name .. "3", far = 0 }
		end
	end

	-----------------------------------------------------------------------
	-- Волна под дорогой: кольцо плит бежит от удара, поднимает их и кладёт обратно
	-----------------------------------------------------------------------
	local SLABS, MOONS = 22, 12
	local function wave(h: any, t: number)
		if t < TOUCH - 0.02 or h.waved then
			return
		end
		h.waved = t > PIN + 0.5
		if not h.wave then
			h.wave = {}
			for i = 1, SLABS do
				local p = Make.wedge(V3(1, 1, 1), h.base, h.ground:Lerp(if i % 2 == 0 then Color3.new(1, 1, 1) else hex("9A6BFF"), 0.28), Rig.root)
				p.Transparency = 1
				table.insert(h.parts, p)
				h.wave[i] = p
			end
		end
		local second = t > PIN
		local q = t - (if second then PIN else TOUCH)
		local far, tall = 8 + 95 * q, (if second then 3.6 else 6.2) * clamp(q / 0.05, 0, 1) * (1 - ease((q - 0.12) / 0.3))
		local z = h.edge[1] + (if second then 1 else 3) * h.K
		local wide = far * 2 * pi / SLABS * 0.96
		local seen = tall > 0.05
		if seen ~= h.crest then
			h.crest = seen
			for _, p in h.wave do
				p.Transparency = if seen then 0 else 1
			end
		end
		for i, p in if seen then h.wave else {} do
			local a = (i + 0.5 * noise(i * 3.1, h.seed)) / SLABS * 2 * pi
			local x, dz = far * cos(a), far * sin(a)
			local high = tall * (0.8 + 0.6 * abs(noise(i * 5.3, h.seed, 2)))
			high *= if x * h.m > 0 then 0.5 else 1 -- перед камерой ниже
			local flat = clamp(abs(x) / (h.size.X * 0.5 + 4), 0, 1) -- под санями низкая, плита не протыкает днище
			p.Size = V3(max(0.1, wide), max(0.05, high * (if dz < 0 then flat else 1)), 5)
			p.CFrame = T.lay(h, x, p.Size.Y * 0.5 - 0.2, z + dz) * A(0, -a - pi / 2, 0)
		end
	end
	-- Обломки кружат вокруг солнца, на остановке падают.
	local function moons(h: any, t: number)
		if t < 0.5 then
			return
		end
		local K = h.K
		if not h.moons then
			h.moons = {}
			for i = 1, MOONS do
				local p, form = nil, nil
				p, form = (T.chunk :: any)(h, i)
				local a, b = noise(i * 3.3, h.seed), noise(i * 5.1, h.seed, 7)
				h.moons[i] = { p = p, form = form, size = 1.8 + 2.4 * abs(a), r = (3.4 + 3 * abs(b)) * K, y = (5 * b - 1) * K, a = i / MOONS * 2 * pi, t = 0.5 + 0.03 * i, from = V3((if i % 2 == 0 then 1 else -1) * (4 + 14 * abs(a)), 0, h.edge[1] + 24 * b) }
			end
		end
		local sun, ground = h.rig:node("Sun").Position, T.lay(h, 0, 0, 0).Y
		for _, c in h.moons do
			if c.gone then
				continue
			end
			c.gone = c.dead
			local q = t - c.t
			local seen = q > 0 and not c.dead
			if seen ~= c.seen then
				c.seen, c.p.Transparency, c.p.Size = seen, if seen then 0 else 1, c.form * c.size
			end
			if seen then
				if t < STOP + 0.04 then
					local a = c.a + 5.2 * q
					local spot = sun + h.base:VectorToWorldSpace(V3(c.r * cos(a), c.y + 0.12 * c.r * sin(a * 2), c.r * sin(a)))
					local pull = ease(q / 0.4)
					local now = T.lay(h, c.from.X, 0.4, c.from.Z).Position:Lerp(spot, pull)
					c.v = if c.at and t > (c.was or 0) then (now - c.at) / (t - c.was) else Vector3.zero
					c.at, c.was = now, t
					c.p.CFrame = CF(now) * A(q * 4 + c.size, q * 3, 0)
				else
					local f = t - c.was
					local now = c.at + c.v * 0.35 * f - V3(0, 85 * f * f, 0)
					local low = ground + 0.3 * c.size
					if now.Y < low then
						if not c.down then
							c.down = f
							if c.size > 1.7 then
								Fx.burst(CF(now), 4, { color = h.ground, color2 = hex("C9BCF5"), size = 2.4, life = 0.4, speed = 20, spread = 80, smoke = true })
							end
						end
						local g = c.down
						local old = c.at + c.v * 0.35 * g
						now = V3(old.X, low + 1.4 * hill(f - g, 0, 0.07, 0.08, 0.17), old.Z)
						c.p.Size = c.form * c.size * max(0.02, 1 - ease((f - g - 0.1) / 0.3)) * T.fade(h, now) -- лёг и ушёл в дорогу
						c.dead = f - g > 0.42
						f = min(f, g + 0.17)
					end
					c.p.CFrame = CF(now) * A(c.size + f * 6, f * 4, f)
				end
			end
		end
	end

	function way.fx(h: any, t: number, was: number, n: any)
		local K, m = h.K, h.m
		local function now(a: number): boolean
			return was < a and t >= a
		end
		local pale, star = hex("C9BCF5"), hex("FFD84A")
		local mid, stern = n.p.Z * K, h.edge[1]
		if was < STOP + 0.1 then
			for side = -1, 1, 2 do
				T.rut(h, t, "mid" .. side, 0.52, side * 4.7 * K, stern + 8.9 * K, 1.5 * K)
				if side ~= m or t < 0.56 then
					T.rut(h, t, "front" .. side, TOUCH, side * 4 * K, stern + 3.7 * K, 1.5 * K)
					T.berm(h, t, "bank" .. side, TOUCH, side * 4 * K, stern + 3.7 * K, side * 0.9 * K, 1.7)
				end
			end
		end
		wave(h, t)
		moons(h, t)
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > TOUCH and t < STOP + 0.02 then
			T.spray(h, t, was, 44, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local paw = i % 4 > 1
				local from = if paw then T.lay(h, side * 4.3 * K, 1, stern + 2.4 * K) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if paw then V3(side * (16 + 26 * abs(a)), 26 + 28 * b, -40 + 30 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if paw then 0.6 + 1 * abs(c) else 0.4 + 0.6 * abs(c))
			end)
		end
		if now(0.1) then
			Sound.play("jump", 0.5)
			Fx.burst(T.lay(h, 0, 0.8, mid), 14, { color = h.ground, color2 = pale, size = 5, life = 0.5, speed = 38, spread = 75, smoke = true })
		elseif now(TOUCH) then
			Sound.play("land", 0.45)
			Sound.play("smash", 0.55)
			Fx.shake(5)
			for side = -1, 1, 2 do
				T.crack(h, T.lay(h, side * 4.3 * K, 0, stern + 3.5 * K), 5, 11)
			end
			Fx.burst(T.lay(h, 0, 0.6, stern + 4 * K), 20, { color = pale, color2 = h.ground, size = 5, life = 0.6, speed = 56, spread = 86, smoke = true })
		elseif now(0.56) then
			Sound.play("boing", 0.7)
		elseif now(PIN) then
			Sound.play("smash", 0.8)
			Sound.play("creak", 0.7)
			Fx.shake(6)
			T.crack(h, T.lay(h, 0, 0, stern), 6, 9)
			Fx.burst(h.sled * CF(0, h.edge[2], h.edge[1]), 12, { color = Color3.new(1, 1, 1), color2 = star, size = 2.2, life = 0.4, speed = 44, spread = 80 })
			for side = -1, 1, 2 do
				Fx.burst(T.lay(h, side * h.size.X * 0.5, 0.4, stern - 2) * A(0, 0, -0.9 * side), 9, { color = pale, color2 = h.ground, size = 3.6, life = 0.5, speed = 40, spread = 40, smoke = true })
			end
		elseif now(STOP) then
			Fx.shake(5)
			Sound.play("smash", 0.6)
			for i = 1, 10 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = h.sled * CF(side * h.size.X * (0.4 + 0.4 * abs(a)), 1, -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (12 + 24 * abs(a)), 22 + 26 * b, -36 - 24 * abs(a))), 0.6 + 0.8 * abs(b))
			end
			Fx.burst(T.lay(h, 0, 1, -h.size.Z * 0.5 - 4), 12, { color = pale, color2 = h.ground, size = 4.5, life = 0.7, speed = 26, spread = 80, smoke = true })
		elseif now(STOP + 0.28) then
			Sound.play("steam", 0.6)
		end
		if n.weigh > 0.3 and (h.float or 0) < t then -- звёздочки вверх
			h.float = t + 0.09
			local a = noise(t * 31, h.seed)
			Fx.burst(h.sled * CF(h.size.X * a, 2, h.size.Z * 0.5 * noise(t * 17, 4, h.seed)), 1, { color = star, color2 = pale, size = 1, life = 0.9, speed = 9, spread = 10 })
		end
		if n.sneeze and (h.spat or 0) < t then
			h.spat = t + 1
			Sound.voice("void_tarasque", "pain")
			local head = h.rig:node("Head") * CF(0, -0.6 * K, -5.4 * K)
			Fx.burst(CF(head.Position, h.sled * crown(h)) * A(-pi / 2, 0, 0), 16, { color = star, color2 = hex("FF9A3C"), size = 1.8, life = 0.7, speed = 40, spread = 26 })
		end
		if n.sigh and (h.sighed or 0) < t then
			h.sighed = t + 0.1
			local head = h.rig:node("Head") * CF(0, -0.8 * K, -5.4 * K)
			Fx.burst(CF(head.Position, h.sled * crown(h)) * A(-pi / 2, 0, 0), 4, { color = Color3.new(1, 1, 1), color2 = pale, size = 3, life = 0.5, speed = 38, spread = 14, smoke = true })
		end
		if h.take == 1 then
			if now(STOP + 0.4) then
				Sound.play("portal", 1.3)
			elseif now(STOP + 1.82) then
				Sound.play("splat", 0.9)
				Fx.shake(2)
			end
		elseif h.take == 2 then
			if now(STOP + 0.36) then
				Sound.play("bong", 0.7)
			elseif now(STOP + 1.8) then
				Sound.voice("void_tarasque", "roar")
			end
		elseif now(STOP + 0.86) then
			Sound.play("creak", 0.6)
		elseif now(STOP + 1.3) then
			Sound.play("steam", 0.5)
		end
		T.soar(h, t)
		T.grow(h, t)
	end
	return way
end
