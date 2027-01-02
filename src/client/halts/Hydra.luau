--!strict
-- Гидра. Три головы, и каждая сама по себе. Ближняя хватает борт первой, сани заносит за ней боком; дальняя дважды щёлкает мимо каюра и берёт другой борт;
-- средняя раздула капюшон и тянет всё тело назад, а на остановке падает каюру к лицу. Лапы пашут, три хвоста шлёпают дорогу по очереди. Потом дальняя берёт в зубы верёвку упряжки.
local Rig = require(script.Parent.Parent.Rig)
local Make = require(script.Parent.Parent.Make)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, clamp, max, min, noise = math.sin, math.pi, math.abs, math.clamp, math.max, math.min, math.noise

return function(T: any): any
	local TOUCH, STOP, ease, hill, v3, at, ring = T.TOUCH, T.STOP, T.ease, T.hill, T.v3, T.at, T.ring
	local SNAP, FAR, ROPE, FACE = 0.6, 0.96, STOP + 0.5, STOP + 0.3 -- дальняя щёлкнула мимо, взяла борт, взяла верёвку; средняя у лица
	local SLAP = { A = 0.78, N = 0.88, F = 0.97 } -- хвосты
	-- Лапы: когда легла после прыжка, когда после остановки переступила ближе.
	local LAND = { FN = 0.5, FF = 0.54, BN = 0.6, BF = 0.64 }
	local STEP = { FN = STOP + 0.16, BF = STOP + 0.24, FF = STOP + 0.32, BN = STOP + 0.42 }

	-- Таз: вбок к камере, вверх, назад от кормы. Единицы модели.
	local P = {
		{ 0, 0, 5.8, 12 }, { 0.11, 0, 4.7, 12.4 }, { 0.22, 0, 7, 11 }, { 0.33, 0, 7.6, 9.8 }, { TOUCH, 0.2, 6.2, 8.5 }, { 0.57, 0.3, 4.9, 8.5 }, { 0.7, 0, 4.4, 8.8 }, { 0.84, -0.3, 4.8, 8.9 }, { 0.98, 0.2, 4.4, 8.9 }, { 1.14, -0.1, 4.7, 8.8 },
		{ STOP, 0, 4.7, 8.9 }, { STOP + 0.15, 0, 5.4, 8 }, { STOP + 0.34, 0, 5, 7.2 }, { STOP + 0.55, 0, 5.7, 6.8 }, { STOP + 1, 0, 5.6, 6.7 },
	}
	local R = {
		{ 0, 0, 0, 0 }, { 0.11, -0.18, 0, 0 }, { 0.22, 0.3, 0.05, 0.04 }, { 0.34, 0.05, 0.05, -0.05 }, { TOUCH, -0.15, -0.1, -0.08 }, { 0.58, -0.05, -0.14, 0.06 }, { 0.72, 0.12, -0.1, -0.05 }, { 0.86, 0.06, 0.08, 0.06 }, { 1, 0.15, -0.05, -0.05 }, { 1.14, 0.08, 0.05, 0.04 },
		{ STOP, 0.18, 0, 0 }, { STOP + 0.15, -0.12, 0, 0 }, { STOP + 0.34, 0.07, 0, 0.02 }, { STOP + 0.55, -0.03, 0.03, 0 }, { STOP + 1, 0, 0.04, 0 },
	}
	local C = { { 0, 0 }, { 0.14, -0.15 }, { 0.26, 0.18 }, { 0.4, 0 }, { 0.52, -0.14 }, { 0.66, 0.05 }, { 0.8, 0.12 }, { 1, 0.06 }, { STOP + 0.05, 0.14 }, { STOP + 0.22, -0.14 }, { STOP + 0.45, 0.05 }, { STOP + 1, 0 } }
	local PITCH = { { TOUCH, 0 }, { TOUCH + 0.07, 0.17 }, { TOUCH + 0.18, 0.06 }, { 0.76, 0.12 }, { 0.92, 0.17 }, { 1.05, 0.1 }, { STOP - 0.1, 0.15 }, { STOP + 0.04, 0.24 }, { STOP + 0.18, -0.03 }, { STOP + 0.36, 0.1 }, { STOP + 0.55, 0.06 }, { STOP + 0.8, 0.08 } }
	local HOP = { { STOP - 0.14, 0 }, { STOP + 0.1, -0.7 }, { STOP + 0.42, 0.08 }, { STOP + 0.6, 0 } }

	-- Шеи: два звена и голова. SNOUT: чем кусает, в осях модели.
	local HEAD: any = {
		A = { bones = { "NeckA", "NeckA2", "HeadA" }, jaw = "JawA", snout = V3(0, 11.7, -5.3) },
		BL = { bones = { "NeckBL", "NeckBL2", "HeadBL" }, jaw = "JawBL", snout = V3(-5.4, 9.2, -5.7) },
		BR = { bones = { "NeckBR", "NeckBR2", "HeadBR" }, jaw = "JawBR", snout = V3(5.4, 9.2, -5.7) },
	}
	local TAIL: any = {
		A = { bones = { "TailA", "TailA2", "TailA3" }, tip = V3(0, 11.2, 8.8) },
		BL = { bones = { "TailBL", "TailBL2", "TailBL3" }, tip = V3(-9.2, 8.6, 7.9) },
		BR = { bones = { "TailBR", "TailBR2", "TailBR3" }, tip = V3(9.2, 8.6, 7.9) },
	}
	-- x, z: где пашет, x2, z2: где стоит после остановки, единицы модели от середины саней и от кормы; air, tilt: в прыжке от таза.
	local PAWS = {
		F = { land = { N = 0.5, F = 0.54 }, step = { N = STEP.FN, F = STEP.FF }, x = 2.7, z = 2, x2 = 2.8, z2 = 2.5, brace = 0.12,
			air = { { 0, 2.3, -4, -4 }, { 0.12, 2.3, -2.6, -3.4 }, { 0.28, 2.6, -2.6, -6 }, { 0.44, 2.8, -3.4, -6.6 } }, tilt = { { 0, 0 }, { 0.12, -0.5 }, { 0.28, 0.5 }, { 0.44, 0.3 } } },
		B = { land = { N = 0.6, F = 0.64 }, step = { N = STEP.BN, F = STEP.BF }, slip = 0.35, x = 2.5, z = 9.6, x2 = 2.5, z2 = 7.8, brace = 0,
			air = { { 0, 2.1, -3.6, 1 }, { 0.14, 2.2, -4.2, 2.6 }, { 0.3, 2.2, -4, 3 }, { 0.46, 2.4, -3.4, -0.6 } }, tilt = { { 0, 0 }, { 0.14, -0.4 }, { 0.3, -0.8 }, { 0.46, 0.1 } } },
	}
	local UP = { V3(0, 1, 0), V3(0, 1, 0), V3(0, 1, 0) }
	local function head(p: Vector3, dir: Vector3, crest: Vector3, pole: Vector3?): any
		return { p = p, dir = dir.Unit, crest = crest, pole = pole or V3(0, 1, 0.5) }
	end
	local function mix(a: any, b: any, k: number): any
		return if k <= 0 then a elseif k >= 1 then b else { p = a.p:Lerp(b.p, k), dir = a.dir:Lerp(b.dir, k), crest = a.crest:Lerp(b.crest, k), pole = a.pole:Lerp(b.pole, k), grip = if k > 0.98 then b.grip else nil }
	end
	-- Мордой к точке: p, где шарнир головы, чтобы нос не доставал до неё на gap.
	local function face(from: Vector3, to: Vector3, crest: Vector3): any
		return head(from, to - from, crest)
	end
	local function crown(h: any): Vector3
		return V3(h.eye.X, h.eye.Y - 0.6, h.eye.Z) + (h.shove or Vector3.zero)
	end

	-- Затеи: n.want[N, F или M] = { вес, голова в осях саней }, n.maw[...] пасть сверх обычного.
	local GESTURE: { any } = {
		-- Дальняя тянет верёвку, как щенок: упряжку дёргает, сани ёрзают.
		{ time = 2.3, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.15, 0.85, 1) * k, u * time
			local tug = max(0, sin(q * 11)) * on
			n.tug += tug
			n.yaw -= 0.05 * h.m * tug
			n.hop += 0.35 * tug
			n.p += V3(0, -0.15 * tug, 0.2 * tug)
			n.sit = if on > 0.6 then { lean = 0.1, arm = 1.6, fold = 0.5, splay = 0.4, neck = 0.1, turn = -0.5 * h.m, hip = 0.8, knee = 1.2 } else n.sit
		end },
		-- Средняя заметила зрителя, раздулась, фыркнула и вернулась к делу.
		{ time = 2.8, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.74, 1) * k, u * time
			local m = h.m
			n.want.M = { on, head(V3(m * 2, h.eye.Y + 9 + 0.6 * sin(q * 5), h.eye.Z + 6), V3(m, 0.05, -0.75), V3(-m * 0.1, 1, 0)) }
			n.maw.M = -0.5 * hill(q, 1.05, 1.2, 1.5, 1.8) * k
			n.sit = if on > 0.6 then { lean = 0.1, arm = 1.7, fold = 0.8, neck = 0.1, turn = 0.9 * m, hip = 0.8, knee = 1.2 } else n.sit
		end },
		-- Ближняя мотает головой, не разжимая зубов: сани трясёт.
		{ time = 2, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.14, 0.8, 1) * k, u * time
			local w = sin(q * 17) * on
			n.shake += w
			n.roll += 0.07 * w * h.m
			n.yaw += 0.03 * w
			n.up += 0.25 * abs(w)
			n.p += V3(0.12 * w, 0, 0)
			n.sit = if on > 0.4 then { lean = 0.4, arm = 1.5, fold = 0.4, splay = 0.6, neck = -0.2, hip = 1, knee = 1.4 } else n.sit
		end },
		-- Две шепчутся, потом обе разом смотрят на каюра и кивают.
		{ time = 3.4, run = function(h: any, n: any, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.16, 0.86, 1) * k, u * time
			local m, both = h.m, ease((q - 1.7) / 0.18)
			local nod = 0.9 * max(0, sin((q - 1.9) * 13)) * hill(q, 1.95, 2, 2.6, 2.7)
			local seat = crown(h)
			local one, two = V3(-m * 1.5, seat.Y + 9.5, seat.Z + 4.5), V3(-m * 9.5, seat.Y + 6.5, seat.Z + 5)
			local chat = 0.6 * sin(q * 14) * (1 - both)
			n.want.M = { on, mix(face(one, two + V3(0, 1.5 + chat, 0), V3(0, 1, 0.2)), face(one - V3(0, nod, 0), seat, V3(0, 1, 0.6)), both) }
			n.want.F = { on, mix(face(two, one + V3(0, -1 - chat, 0), V3(0, 1, 0.2)), face(two - V3(0, nod, 0), seat, V3(0, 1, 0.4)), both) }
			n.maw.M = -0.22 * max(0, sin(q * 19)) * (1 - both) * on
			n.maw.F = -0.22 * max(0, -sin(q * 19)) * (1 - both) * on
			n.sit = if q > 0.6 and q < 1.8 then { lean = -0.05, arm = 1.5, fold = 0.9, neck = 0.35, turn = -1 * m, twist = -0.4 * m, hip = 0.8, knee = 1.3 } else n.sit
		end },
	}
	local TAKE: { any } = {
		-- Чур моё: средняя и ближняя кинулись на каюра разом и стукнулись лбами.
		function(h: any, n: any, q: number)
			local m, seat = h.m, crown(h)
			local load, dash = hill(q, 0.55, 0.85, 0.9, 1), ease((q - 0.9) / 0.13)
			local on, off = ease((q - 0.5) / 0.25), 1 - ease((q - 2) / 0.4)
			local daze = q - 1.03
			local bump = ring(daze, 17, 3.2)
			local over = seat + V3(0, 8.3, 3)
			-- Лбами наискось: обе морды видны сбоку, капюшон ближней не закрывает дальнюю.
			local a, b = V3(-0.8 * m, 0, -0.6) * (5.2 + 4 * load + 1.6 * bump), V3(0.8 * m, 0, 0.6) * (5.2 + 5 * load + 1.6 * bump) - V3(0, 1.5, 0)
			local spin = V3(0, 0.9 * sin(daze * 9), 0.9 * sin(daze * 9 + 1.6)) * hill(daze, 0, 0.2, 0.55, 0.8)
			local glare = ease((daze - 0.6) / 0.25)
			local low = (1 - dash) * 3
			n.want.M = { on * off, face(over + a + spin + V3(0, 1.5 - low * 0.2, 1), over + V3(0, -low - 1 * (1 - glare), 0), V3(0, 1, 0.25)) }
			n.want.N = { on * off, face(over + b - spin + V3(0, 0, 1), over + V3(0, -low, 0), V3(0, 1, 0.25)) }
			local yap = 0.35 * max(0, sin(daze * 21)) * hill(daze, 0.75, 0.85, 1, 1.1)
			n.maw.M = -0.8 * hill(q, 0.6, 0.85, 0.98, 1.05) - yap
			n.maw.N = -0.8 * hill(q, 0.6, 0.85, 0.98, 1.05) - 0.35 * max(0, -sin(daze * 21)) * hill(daze, 0.75, 0.85, 1, 1.1)
			n.p += V3(0, 0.25 * load - 0.3 * hill(q, 0.95, 1.04, 1.08, 1.3), 0)
			n.squash += 0.5 * hill(q, 1, 1.06, 1.1, 1.4)
			if q > 0.9 and q < 1.5 then
				n.sit = { lean = 0.9, arm = 2.5, fold = 1.3, splay = 0, neck = -0.5, hip = 1.2, knee = 1.8 }
				n.seat += V3(0.2, -0.6, 0.6)
			elseif q >= 1.5 and q < 2.2 then
				n.sit = { lean = -0.05, arm = 1.4, fold = 0.9, neck = 0.45, turn = 0.9 * sin(q * 11), hip = 0.8, knee = 1.3 } -- глядит то на одну, то на другую
			end
		end,
		-- Принюхалась, зачесался нос, чихнула ядом. Остальные отвернулись.
		function(h: any, n: any, q: number)
			local m, seat = h.m, crown(h)
			local load, puff = hill(q, 0.6, 1.08, 1.12, 1.2), hill(q, 1.14, 1.2, 1.28, 1.6)
			local hitch = 0.5 * max(0, sin((q - 0.6) * 22)) * hill(q, 0.6, 0.8, 1, 1.1)
			local on = hill(q, 0.4, 0.6, 1.7, 2.1)
			n.want.M = { on, mix(face(seat + V3(-m * 4.5, 8.5, 5), seat + V3(0, 1, 0), V3(0, 1, 0.5)), face(seat + V3(-m * 3.5, 12.5 + hitch, 8), seat + V3(0, 14 + hitch, -4), V3(0, 1, 0.5)), load) }
			if puff > 0 then
				n.want.M = { on, mix(n.want.M[2], face(seat + V3(-m * 4, 5.5, 6), seat + V3(0, -1, 0), V3(0, 1, 0.5)), puff) }
			end
			n.maw.M = 0.15 * hill(q, 0.45, 0.55, 0.65, 0.7) - 0.45 * load - 0.95 * puff
			n.want.F = { hill(q, 0.85, 1.05, 1.7, 2.1), head(V3(-m * 13, 12, 4), V3(-m, 0.35, 0.3), V3(0, 1, 0)) }
			n.shake += 0.6 * hill(q, 1.14, 1.2, 1.25, 1.5)
			n.sneeze = puff
			n.chest += V3(0.12 * load - 0.2 * puff, 0, 0)
			n.p += V3(0, 0.25 * load - 0.4 * puff, 0.35 * load - 0.5 * puff)
			if q > 0.6 and q < 1.14 then
				n.sit = { lean = -0.25, arm = 1.9, fold = 0.2, splay = 0.3, neck = 0.3, turn = -0.8 * m, hip = 0.8, knee = 1.2 } -- руки вперёд: не надо!
			elseif q >= 1.14 and q < 1.6 then
				n.sit = { lean = 0.7, arm = 2.3, fold = 1.4, splay = 0, neck = -0.5, turn = 0.6 * m, hip = 1.1, knee = 1.7 }
				n.seat += V3(0.3, 0.4, 1.4)
			elseif q >= 1.6 and q < 2.6 then
				n.sit = { lean = 0.15, arm = 1.9 + 0.7 * sin(q * 23), fold = 0.6, splay = 0.2, neck = -0.1, turn = 0.5 * sin(q * 9), hip = 0.8, knee = 1.3 } -- разгоняет вонь
			end
		end,
		-- Рёв каноном: ближняя, дальняя, средняя. И щёлк пастью у самого носа.
		function(h: any, n: any, q: number)
			local m, seat = h.m, crown(h)
			local function sing(a: number): number
				return hill(q, a, a + 0.16, 1.42, 1.62)
			end
			local n1, f1, m1 = sing(0.45), sing(0.65), sing(0.85)
			local w = 0.35 * sin(q * 43)
			n.want.N = { n1, head(V3(m * 9.5, seat.Y + 7.5, seat.Z + 7 + w), V3(-m * 0.12, 0.42 + 0.1 * w, -1), V3(m * 0.55, 1, 0.3)) } -- глаз к зрителю, а не глотка
			n.want.F = { f1, head(V3(-m * 9.5, seat.Y + 7.5, seat.Z + 6 - w), V3(-m * 0.45, 0.8, -0.6), V3(0, 0.7, 0.8)) }
			local snap = hill(q, 1.62, 1.78, 2.2, 2.6)
			n.want.M = { max(m1, snap), mix(head(V3(w, seat.Y + 14, seat.Z + 8), V3(0.02 * w, 0.8, -0.7), V3(0, 0.7, 0.8)), face(seat + V3(-m * 4.6, 6.4, 5.5), seat + V3(0, 0, -0.4), V3(0, 1, 0.4)), ease((q - 1.55) / 0.2)) }
			n.maw.N, n.maw.F = -0.9 * n1, -0.9 * f1
			n.maw.M = -0.95 * m1 - 0.9 * hill(q, 1.62, 1.7, 1.78, 1.84)
			n.roar = max(n1, f1, m1)
			n.r += V3(0.12 * m1, 0, 0.015 * sin(q * 47) * n.roar)
			n.p += V3(0, 0.3 * m1, 0.2 * m1)
			n.pitch += 0.01 * sin(q * 53) * n.roar
			if q > 0.55 and q < 1.55 then
				n.sit = { lean = 0.4 + 0.06 * sin(q * 41), arm = 2.4, fold = 1.4, splay = 0.35, neck = -0.4, turn = -0.3 * m, hip = 0.9, knee = 1.6 }
			elseif q >= 1.8 and q < 2.3 then
				n.sit = { lean = -0.35, arm = 2.7, fold = 0.2, splay = 0.9, neck = 0.4, turn = -0.8 * m, hip = 0.9, knee = 0.6 }
				n.seat += V3(0.5, 2 * hill(q, 1.8, 1.9, 1.98, 2.25), 0.9)
			end
		end,
	}
	local ROUND, PAUSE, FIRST = 0, 0.7, 3.3
	for _, g in GESTURE do
		ROUND += g.time + PAUSE
	end

	local way = {
		back = 6, zoom = 1.15, pad = { 1.6, 3, 0.75 }, fight = { drag = 0.25, sit = 0.25, nose = 0.12, turn = 0.35, sled = 0.6 }, takes = #TAKE, deep = Color3.fromHex("1F4A2A"),
		spine = {} :: any,
		grain = { { "Wedge", V3(1, 0.8, 1.2), "5B7A3A" }, { "CornerWedge", V3(1, 1, 1), "8FE04A", true }, { "CornerWedge", V3(1.1, 0.9, 1.1), "3F5A34" }, { "Wedge", V3(0.9, 0.9, 1.1), "7A5BA8" }, { "Ball", V3(0.7, 0.7, 0.7), "B6F24A", true } } :: any,
		eye = { { 0, 35, 8, 6 }, { 0.2, 41, 7, 6 }, { TOUCH, 39, 8, 6 }, { 0.66, 35, 9.5, 5 }, { 0.95, 32, 9.5, 6 }, { STOP - 0.05, 24, 9.5, 10 }, { STOP + 0.4, 19, 11, 14 }, { STOP + 1, 17, 13.5, 17 } },
		aim = { { 0, 0, 15, -11 }, { 0.2, 0, 19, -14 }, { TOUCH, 0, 18, -11 }, { 0.66, 0, 16, -7 }, { 0.95, 0, 15, -3 }, { STOP - 0.05, 0, 14.5, -3 }, { STOP + 0.4, 0, 13.6, -5 }, { STOP + 1, 0, 12.4, -4 } },
		wide = { { 0, 41.4 }, { 0.2, 54.6 }, { TOUCH, 53.1 }, { 0.66, 44.5 }, { 0.95, 41.1 }, { STOP - 0.05, 35.4 }, { STOP + 0.4, 34.4 }, { STOP + 1, 31.5 } },
	} :: any
	for id, o in HEAD do
		way.spine[id] = o.bones
	end

	function way.think(h: any, t: number, n: any)
		local m, live = h.m, if h.calm then h.live else t
		local seat = h.seat or V3(0, 3.7, 0.5)
		h.eye = V3(0, seat.Y + 3.6, seat.Z - 1.2)
		h.wrist = h.wrist or 4
		n.want, n.maw, n.shake, n.tug, n.sneeze, n.roar = {}, {}, 0, 0, 0, 0
		local flip, turn = V3(m, 1, 1), V3(1, m, m)
		n.p, n.r = v3(P, t) * flip, v3(R, t) * turn
		n.chest = V3((at(C, t)), 0, 0)
		n.pitch, n.hop = (at(PITCH, t)), (at(HOP, t))
		-- Одна вцепилась сбоку: сани заносит к ней, пока вторая не возьмёт другой борт.
		n.yaw = 0.2 * m * hill(t, TOUCH, TOUCH + 0.14, FAR - 0.06, FAR + 0.06) - 0.07 * m * ring(t - FAR, 16, 5)
		n.roll = -0.12 * m * hill(t, TOUCH, TOUCH + 0.12, FAR - 0.04, FAR + 0.08) + 0.08 * m * ring(t - FAR, 21, 6)
		local strain = hill(t, 0.6, 0.75, STOP - 0.06, STOP + 0.06)
		n.shake = sin(t * 23) * strain
		n.p += V3(0.15 * sin(t * 21), 0.1 * sin(t * 31 + 1), 0) * strain
		n.r += V3(0.02 * sin(t * 31), 0.05 * sin(t * 21 + 0.7), 0.06 * sin(t * 21)) * strain
		n.roll += 0.04 * sin(t * 23) * strain
		n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
		T.rider(h, t, n)
		if t > SNAP - 0.06 and t < SNAP + 0.14 then -- щёлкнули над макушкой: пригнулся
			n.sit = { lean = 1, arm = 2.4, fold = 1.2, splay = 0.1, neck = -0.5, hip = 1.2, knee = 1.6 }
		end
		local q = t - STOP
		if q > 0 then
			local on = ease((q - 0.2) / 0.5)
			n.p += V3(0.14 * sin(live * 1.13), 0.12 * sin(live * 2), 0.1 * sin(live * 1.13 + 2)) * on
			n.r += V3(0.02 * sin(live * 2 - 0.5), 0.02 * sin(live * 1.13), 0.025 * sin(live * 1.13 + 0.6)) * on
			n.chest += V3(0.04 * sin(live * 2 - 0.8), 0, 0) * on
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

	-- Куда просится голова: в осях саней. root: где начинается шея, тоже в осях саней.
	local function plan(h: any, t: number, n: any, id: string, root: Vector3): any
		local K, m = h.K, h.m
		local live = if h.calm then h.live else t
		local seat, stern, size = crown(h), h.edge[1], h.size
		local role = if id == "A" then "M" elseif (id == "BR") == (m > 0) then "N" else "F"
		local side = if role == "N" then m elseif role == "F" then -m else 0
		local out: any
		-- В прыжке: головы разом назад, как три кобры, и вперёд.
		local sway = V3(0.35 * sin(t * 13 + #id * side), 0.2 * sin(t * 17 + side), 0)
		if role == "M" then
			local x, y, z = at({ { 0, 0, 4.4, -1.6 }, { 0.16, 0, 4.4, 1 }, { 0.34, 0, 4.9, 0.8 }, { TOUCH, 0, 4.7, -1.4 }, { 0.58, 0, 4.6, -1.8 }, { 0.76, 0, 4.9, 1 }, { STOP, 0, 4.7, 1.5 }, { STOP + 0.12, 0, 4.6, 0.6 } }, t)
			local dip = at({ { 0, -0.2 }, { 0.2, 0.05 }, { 0.44, -0.3 }, { 0.6, -0.5 }, { 0.8, 0.35 }, { STOP, 0.5 }, { STOP + 0.1, 0.1 } }, t)
			out = head(root + (V3(x, y, z) + sway) * K, V3(0.25 * sin(t * 9) * ease((t - 0.6) / 0.1), dip, -1), V3(0, 1, 0.3), V3(0, 0.3, 1))
			-- Сани встали: упала к лицу каюра.
			local down = ease((t - STOP - 0.1) / (FACE - STOP - 0.1))
			local from = seat + V3(-m * 3.6 + 0.6 * sin(live * 0.9), 10 + 0.4 * sin(live * 2) + 1.4 * ring(t - FACE, 15, 5), 5)
			out = mix(out, face(from, seat + V3(0.4 * sin(live * 0.7), 0, 0), V3(0, 1, 0.4)), down)
		else
			local hit = if role == "N" then TOUCH else FAR
			local x, y, z = at(if role == "N" then { { 0, 3.2, 2.6, -1.4 }, { 0.15, 3.6, 3, 0.8 }, { 0.3, 3.4, 3.4, 1 }, { TOUCH, 3, 1, -2.4 } }
				else { { 0, 3.2, 2.6, -1.4 }, { 0.18, 3.6, 3, 0.6 }, { 0.38, 3.2, 3.6, 0.8 }, { 0.5, 3, 3.6, 0.4 }, { SNAP, 1.6, 0.6, -4.2 }, { 0.72, 3.4, 2.6, -0.6 }, { FAR, 3, 0.4, -2.6 } }, t)
			out = head(root + (V3(side * x, y, z) + sway) * K, V3(-side * 0.25, if t < 0.34 then 0 else -0.45, -1), V3(0, 1, 0.3), V3(side * 0.8, 1, 0.6))
			local u = clamp((t - hit + (if role == "N" then 0.26 else 0.3)) / (if role == "N" then 0.19 else 0.24), 0, 1) ^ 1.1
			if u > 0 then
				-- Борт в зубах. Мотает головой вокруг прикуса.
				local w = n.shake * (if role == "N" then 1 else -0.8)
				local bite = V3(side * 3.4, 4.7, stern - 3.4)
				local dir = (if role == "N" then V3(-side * 0.42, -0.45 + 0.1 * w, -0.9 - 0.12 * w) else V3(-side * 0.82, -0.5 + 0.1 * w, -0.42 - 0.3 * w)).Unit -- ближняя вдоль саней: капюшон ребром и людей не закрывает
				local hold = head(bite - dir * h.long, dir, V3(0.25 * w, 1, -0.2), V3(side * 0.9, 0.8, 0.5))
				hold.grip = bite
				out = mix(out, hold, u)
				out.p += V3(if role == "F" then side * 3 * sin(pi * u) else 0, 0, 0) -- мимо каюра
				out.near = u -- тело подтягивается заранее, а не рывком
			end
			if role == "F" and t > STOP + 0.2 then
				-- Отпустила борт, взяла верёвку.
				local go, take = ease((t - STOP - 0.2) / 0.14), ease((t - STOP - 0.32) / 0.18)
				local mouth = if h.two then V3(side * 4, seat.Y + 3, 3) else V3(side * (2.2 + 0.3 * sin(live * 1.3)), 6.4 + 0.3 * sin(live * 2) + 0.7 * n.tug, -size.Z / 2 - 0.5 + 2.6 * n.tug)
				local dir = if h.two then (V3(0, 9, 3.5) - V3(side * 9, 13, 5)).Unit else V3(-side * 0.35, -0.5 + 0.3 * n.tug, -1).Unit
				local high = head(V3(side * 7, seat.Y + 7, -1), V3(-side * 0.3, -0.7, -1), V3(0, 1, 0), V3(side, 1, 0.3))
				local rope = head(mouth - dir * h.long * (if h.two then 1.4 else 1), dir, V3(0.15 * sin(live * 1.3), 1, 0), V3(side, 1, 0.3))
				out = mix(mix(out, high, go), rope, take)
				out.grip, out.near = nil, nil
			end
		end
		local want = n.want[role]
		if want and want[1] > 0 then
			local over = 0.5 * K * sin(pi * want[1])
			out = mix(out, want[2], want[1])
			out.p += V3(0, if out.grip then 0 else over, 0)
			if want[1] > 0.02 then
				out.grip, out.near = nil, nil
			end
		end
		return out, role
	end

	-- Лапы и те, кто держит борт зубами: за ними тянется тело.
	function way.limbs(h: any, t: number, n: any, body: CFrame): ({ [string]: CFrame }, { [string]: CFrame })
		local K, nodes, index = h.K, h.rig.nodes, h.rig.index
		h.long = (HEAD.BR.snout - nodes[index.HeadBR].home / K).Magnitude * K
		return T.paws(h, t, body, PAWS)
	end
	-- Зубы на борту: шарнир головы не дальше, чем достаёт шея.
	function way.teeth(h: any, t: number, n: any): ({ [string]: CFrame }, { [string]: number })
		local K = h.K
		local list, slack = {}, {}
		for id in HEAD do
			local spec = plan(h, t, n, id, Vector3.zero)
			if spec.near then
				list[id], slack[id] = h.sled * CF(spec.p), 5 * K * (1 - spec.near)
			end
		end
		return list, slack
	end

	function way.shape(h: any, t: number, n: any, pose: any, body: CFrame, dt: number)
		local K, m, live = h.K, h.m, if h.calm then h.live else t
		local first, start = h.first or {}, ease(t / 0.22)
		local sled, base = h.sled, h.base
		for id, o in HEAD do
			local spec: any, role
			local bones = o.bones
			T.chain(h, pose, body, bones, UP, o.snout, function(root: Vector3): any
				spec, role = plan(h, t, n, id, sled:PointToObjectSpace(root))
				local tip = sled:VectorToWorldSpace(spec.dir)
				local b: any = { grip = spec.grip, p = sled * spec.p, pole = sled:VectorToWorldSpace(spec.pole), tip = tip, face = Vector3.yAxis, crest = sled:VectorToWorldSpace(spec.crest), w = start, hold = if spec.grip then 1 else 0 }
				return b
			end)
			-- Пасть: сжала борт, щёлкнула, дышит.
			local maw = -0.1 - 0.06 * (1 + sin(live * 2 + #id)) * ease((t - STOP) / 0.5)
			if role == "N" then
				maw += at({ { 0.1, 0 }, { 0.3, -0.7 }, { TOUCH - 0.02, -0.95 }, { TOUCH + 0.04, -0.2 } }, t)
			elseif role == "F" then
				maw += at({ { 0.4, 0 }, { SNAP - 0.06, -0.95 }, { SNAP, 0 }, { FAR - 0.1, -0.2 }, { FAR - 0.02, -0.9 }, { FAR + 0.04, -0.2 }, { STOP + 0.18, -0.2 }, { STOP + 0.34, -0.7 }, { ROPE, if h.two then -0.3 else -0.02 } }, t)
			else
				maw += at({ { 0.3, 0 }, { 0.44, -0.6 }, { 0.62, -0.15 }, { 0.8, -0.65 }, { 1, -0.4 }, { STOP, -0.6 }, { FACE - 0.05, -0.85 }, { FACE + 0.03, -0.05 }, { FACE + 0.3, -0.2 } }, t)
			end
			maw += n.maw[role] or 0
			local was = (h.maws and h.maws[id]) or maw
			local now = was + clamp(maw - was, -15 * h.dt, 15 * h.dt)
			h.maw = h.maw or {}
			h.maw[id] = now
			pose[o.jaw] = V3(clamp(now, -1.1, 0.05), 0, 0)
			if spec.grip and t > (if role == "N" then TOUCH else FAR) then
				h.touch[id] = { at = (sled * CF(spec.grip)).Position, got = V3(0, 0, 0), bone = bones[3], off = CF(o.snout * K - h.rig.nodes[h.rig.index[bones[3]]].home), far = 0 }
			end
			if role == "F" then
				h.jawF = { bones[3], CF(o.snout * K - h.rig.nodes[h.rig.index[bones[3]]].home) }
			end
		end
		-- Хвосты: руль в прыжке, шлёпнули дорогу и тормозят, потом лениво виляют.
		for id, o in TAIL do
			local side = if id == "A" then 0 elseif id == "BL" then -1 else 1
			local hit = if side == 0 then SLAP.A elseif side == m then SLAP.N else SLAP.F
			T.chain(h, pose, body, o.bones, UP, o.tip, function(root: Vector3): any
				local rel = base:PointToObjectSpace(root) / K
				local y, z = at({ { 0, -1.5, 6 }, { 0.14, 1.5, 6 }, { 0.28, -3, 6 }, { 0.42, 2.5, 6 }, { hit - 0.12, 5, 4.5 }, { hit, 0, 6 } }, t)
				local air = V3(rel.X + side * 4.4 + 0.8 * sin(t * 12 + side), rel.Y + y, rel.Z + z)
				air = V3(air.X, max(air.Y, T.floor(h, air.X * K, air.Z * K) / K + 1.6), air.Z)
				local wag = 0.9 * sin(live * 1.5 + side * 1.3) * ease((t - STOP - 0.3) / 0.6)
				local x, far = rel.X + side * 4 + wag, rel.Z + (if side == 0 then 6 else 5.6)
				local tap = 1.4 * hill((live + 1.7 * side) % 4.3, 3.2, 3.6, 3.65, 3.8) * ease((t - STOP - 1.2) / 0.3)
				local road = V3(x, T.floor(h, x * K, far * K) / K + 1.05 + tap, far)
				local u = clamp((t - hit + 0.13) / 0.13, 0, 1) ^ 1.6
				local p = air:Lerp(road, u)
				local tip = V3(side * 0.7 + 0.25 * sin(live * 2.1 + side), 1, -0.35 + 0.35 * hill(t, hit, hit + 0.06, STOP, STOP + 0.3))
				local b: any = { p = base * (p * K), pole = base:VectorToWorldSpace(V3(side * 0.4, 1, 0.2)), tip = base:VectorToWorldSpace(tip), face = Vector3.yAxis, w = start, hold = 0, low = T.lay(h, x * K, 0, far * K).Position.Y + 1.1 * K }
				b.tip = if dt > 0 then T.whip(h, "tail" .. id, b.tip.Unit, dt, 19, 0.4) else h.whips and h.whips["tail" .. id].x or b.tip
				if u >= 1 and tap < 0.02 then
					h.touch["tail" .. id] = { at = V3(0, 0, 0), got = V3(0, 0, 0), bone = o.bones[3], far = 1.05 * K, road = true }
				end
				return b
			end)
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
		h.maws = table.clone(h.maw or {})
		local slime, dark = Color3.fromHex("A6F03C"), Color3.fromHex("4E9A2E")
		local mid = n.p.Z * K
		-- Верёвка идёт за пастью дальней.
		h.rope = nil
		if h.jawF and not h.two and t > ROPE - 0.02 and not (n.want.F and n.want.F[1] > 0.05) then
			h.rope = (h.rig:node(h.jawF[1]) * h.jawF[2]).Position
		end
		if was < 0 then
			h.jets = {}
			for i = 1, 2 do
				local a = Make.anchor(h.base, Rig.root)
				local e = Make.emitter(a, { color = slime, color2 = dark, size = 1.5, life = 0.55, speed = 46, spread = 38, rate = 46, gravity = 110 })
				e.Enabled = false
				h.jets[i] = { a = a, e = e }
				table.insert(h.parts, a)
			end
		end
		local dig = (2 + 0.2) * K + h.edge[1]
		for i, j in h.jets do
			local side = if i == 1 then m else -m
			j.e.Enabled = t > (if i == 1 then LAND.FN else LAND.FF) and t < STOP - 0.02
			j.a.CFrame = T.lay(h, side * 2.7 * K, 0.8, dig - 2) * A(-0.9, 0, -0.5 * side)
		end
		if was < STOP + 0.1 then
			for side = -1, 1, 2 do
				local id = if side == m then "N" else "F"
				T.rut(h, t, "front" .. side, (LAND :: any)["F" .. id], side * 2.7 * K, dig, 2.3 * K)
				T.berm(h, t, "bank" .. side, (LAND :: any)["F" .. id], side * 2.7 * K, dig, side * 1.5 * K, 2.1)
				T.rut(h, t, "tail" .. side, (SLAP :: any)[id], side * 5 * K, mid + 6.6 * K, 1.5 * K)
			end
		end
		local hard = clamp((h.v or 60) / 80, 0.55, 1.2) * T.share(h, t) / (h.low or 1)
		if t > LAND.FN and t < STOP + 0.02 then
			T.spray(h, t, was, 60, function(i: number, a: number, b: number, c: number): (Vector3, Vector3, number)
				local side = if i % 2 == 0 then 1 else -1
				local paw = i % 3 > 0
				local from = if paw then T.lay(h, side * 2.9 * K, 0.6, dig - 3) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
				local v = if paw then V3(side * (20 + 26 * a), 38 + 34 * b, -26 + 30 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
				return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if paw then 0.7 + abs(c) + 0.5 * abs(a) else 0.5 + 0.7 * abs(c))
			end)
		end
		if now(0.14) then
			Sound.voice("toxic_hydra", "effort")
			Fx.burst(T.lay(h, 0, 0.8, mid + 1 * K), 12, { color = slime, color2 = h.ground, size = 4, life = 0.5, speed = 34, spread = 70, smoke = true })
		elseif now(TOUCH) or now(FAR) then
			local side = if now(TOUCH) then m else -m
			Sound.play("chomp", if side == m then 0.75 else 0.9)
			Sound.play("smash", if side == m then 0.85 else 1)
			Sound.play("creak", 1.05)
			Fx.shake(if side == m then 5 else 3.4)
			local spot = h.sled * CF(side * 3.6, 4.8, h.edge[1] - 3.4)
			Fx.burst(spot, 12, { color = slime, color2 = Color3.new(1, 1, 1), size = 2.2, life = 0.45, speed = 36, spread = 80 })
			for i = 1, 4 do -- щепки
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				T.throw(h, t, spot.Position, h.base:VectorToWorldSpace(V3(side * (14 + 20 * abs(a)), 24 + 24 * b, -18 + 30 * a)), 0.6 + 0.6 * abs(b))
			end
		elseif now(SNAP) then
			Sound.play("chomp", 1.25)
		elseif now(SLAP.A) or now(SLAP.N) or now(SLAP.F) then
			local side = if now(SLAP.A) then 0 elseif now(SLAP.N) then m else -m
			Sound.play("splat", 0.7 + 0.1 * side * m)
			Fx.shake(2)
			Fx.burst(T.lay(h, side * 5 * K, 0.6, mid + 7 * K), 9, { color = slime, color2 = dark, size = 3.4, life = 0.5, speed = 32, spread = 80, smoke = true })
		elseif now(STOP) then
			for i = 1, 12 do
				local side = if i % 2 == 0 then 1 else -1
				local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
				local from = if i % 4 > 1 then T.lay(h, side * 2.9 * K, 1, dig - 4) else h.sled * CF(side * h.size.X * 0.45, 0.5, -h.size.Z * 0.35)
				T.throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (14 + 24 * abs(a)), 28 + 28 * b, -28 - 24 * abs(a))), 0.8 + 0.8 * abs(b))
			end
			for side = -1, 1, 2 do
				T.crack(h, T.lay(h, side * 2.7 * K, 0, dig - 2), 4, 8)
			end
			for i = 1, min(2, #h.pets) do
				local p = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
				T.crack(h, T.lay(h, p.X, 0, p.Z), 3, 6)
			end
			Fx.shake(5)
			Sound.play("smash", 0.7)
			Sound.play("creak", 0.75)
			Sound.play("crack", 0.8)
		elseif now(FACE) then
			Sound.play("chomp", 0.7)
			Fx.shake(2)
		elseif now(ROPE) and not h.two then
			Sound.play("chomp", 1.1)
		end
		for _, at_ in STEP :: { [string]: number } do
			if now(at_ + 0.2) then
				Sound.play("land", 0.8)
				Fx.shake(1.4)
			end
		end
		T.soar(h, t)
		T.grow(h, t)
		local q, seat = t - STOP, h.sled * CF(crown(h))
		if h.take == 1 and now(STOP + 1.03) then
			Sound.play("bong", 0.9)
			Fx.shake(4)
			Fx.burst(seat * CF(0, 7.5, 3), 12, { color = Color3.fromHex("FFE84A"), color2 = Color3.new(1, 1, 1), size = 2.4, life = 0.7, speed = 30, spread = 180 })
		elseif h.take == 2 and now(STOP + 1.17) then
			Sound.voice("toxic_hydra", "pain")
			Fx.shake(4)
			local nose = h.rig:node("HeadA") * CF(0, -0.6 * K, -3.4 * K)
			Fx.burst(CFrame.lookAt(nose.Position, seat.Position) * A(-pi / 2, 0, 0), 22, { color = slime, color2 = dark, size = 1.3, life = 0.8, speed = 46, spread = 34, gravity = 50 })
		elseif h.take == 3 then
			for i, a in { 0.5, 0.7, 0.9 } do
				if now(STOP + a) then
					Sound.voice("toxic_hydra", "roar")
					Fx.shake(1.5 + i)
				end
			end
			if q > 1.8 and now(STOP + 1.82) then
				Sound.play("chomp", 0.8)
				Fx.shake(3)
			end
		end
	end
	return way
end
