--!strict
-- Нарвал, короткие встречи. Почесали усы, и он чихнул так, что игрок сел в снег; а нарвал закрылся плавниками от стыда. И карусель: кружит игрока за плавник.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local OF = (require(script.Parent.Narwhal) :: Cuddle.Way).of

local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local function fin(bones: { [string]: { Cuddle.Key } }, side: string, list: { any })
	local s = if side == "L" then 1 else -1
	for seg = 1, 2 do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local r: Vector3 = k[seg + 1]
			table.insert(keys, { if k[1] > 0 then k[1] + 0.06 * (seg - 1) else 0, r.X, r.Y * s, r.Z * s })
		end
		bones[`Fin{side}{seg}`] = keys
	end
end
local REST, UP, HIDE = { V3(0, 0, 0.3), V3(0, 0, 0.2) }, { V3(0, 0.1, -0.5), V3(0, 0, -0.3) }, { V3(0, -1.2, 0.05), V3(0, -0.95, 0.1) }
local PEEK = { V3(0, -0.75, 0.15), V3(0, -0.6, 0.1) }
local function row(t: number, p: { Vector3 }): any
	return { t, p[1], p[2] }
end
-- Плывёт на месте: волна по хвосту и плавникам.
local function swim(v: any, t: number, k: number)
	for i, name in { "Tail", "Tail2", "Tail3" } do
		v.add(name, 0.1 * k * sin(t * 4.4 - 0.7 * i), 0, 0)
	end
	for _, s in { -1, 1 } do
		v.add("Fin" .. (if s < 0 then "L" else "R") .. "1", 0, 0, 0.1 * s * sin(t * 4.4 + 0.5))
	end
	v.body += V3(0, 0.12 * sin(t * 2.3), 0)
end

local TICK_R: { Cuddle.Key }, TICK_L: { Cuddle.Key } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 0.75, "r", 0.3, -0.5, -1.25 } }, { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 0.78, "l", 0.3, -0.6, -1.2 } }
do
	local t, i = 0.95, 0
	while t < 1.95 do
		local d = if i % 2 == 0 then 0.25 else -0.25
		table.insert(TICK_R, { t, "Jaw", -0.4, 2.62 + d, -6.01, n = V3(-0.28, 0, -0.95), up = 0.04, pole = V3(1, -0.5, 0) })
		table.insert(TICK_L, { t + 0.02, "Jaw", 0.4, 2.62 - d, -6.01, n = V3(0.28, 0, -0.95), up = 0.04, pole = V3(-1, -0.5, 0) })
		t += 0.17 - 0.006 * i
		i += 1
	end
end
for _, k in { { 2.15, "r", 0.35, -0.2, -1.3 }, { 2.32, "r", 0.5, 0.4, -1.1 }, { 2.55, "r", 0.9, 0.6, -0.9 }, { 2.85, "r", 0.8, -1.5, 0.35 }, { 3.2, "r", 0.6, -1.4, 0.3 }, { 3.5, "r", 0.35, -1.1, -0.8 }, { 4.4, "r", 0.25, -1.8, -0.3 } } do
	table.insert(TICK_R, k)
end
for _, k in { { 2.17, "l", 0.35, -0.3, -1.25 }, { 2.34, "l", 0.5, 0.35, -1.1 }, { 2.57, "l", 0.95, 0.7, -0.8 }, { 2.88, "l", 0.8, -1.45, 0.35 }, { 3.15, "l", 0.7, -1.4, 0.3 }, { 3.45, "l", 0.45, -0.7, -0.9 }, { 3.65, "l", 0.2, -1.1, -0.8 }, { 3.95, "l", 0.35, -1.1, -0.8 }, { 4.4, "l", 0.25, -1.8, -0.3 } } do
	table.insert(TICK_L, k)
end
local SNEEZE: Cuddle.Way = {
	id = "frost_narwhal", long = 4.3, come = 0.75, of = OF, spot = V3(0, -12.4, 0),
	quick = { { 2.2, 3.0 }, { 3.7, 4.2 } },
	body = { { 0, 0, 0.7, 0 }, { 0.8, 0, 0.95, 0 }, { 1.4, 0, 1.0, 0.1 }, { 1.75, 0, 1.1, 0.2 }, { 1.95, 0, 1.45, 0.5 }, { 2.12, 0, 1.5, 0.55 }, { 2.28, 0, 2.0, 0.95 }, { 2.4, 0, 1.25, 0.55, snap = true } :: any, { 2.56, 0, 1.15, 1.0 }, { 2.85, 0, 1.3, 1.2 }, { 3.3, 0, 1.0, 1.1 }, { 4.3, 0, 0.9, 0.9 } },
	turn = { { 0, 0 }, { 0.8, -0.03 }, { 1.4, 0, 0, 0.05 }, { 1.75, 0.06, 0, -0.05 }, { 1.95, 0.18 }, { 2.12, 0.17 }, { 2.28, 0.32 }, { 2.4, -0.05, snap = true } :: any, { 2.58, 0.06 }, { 2.85, -0.05 }, { 3.3, -0.08, 0, 0.08 }, { 3.6, -0.06, 0.05, -0.04 }, { 4.3, -0.03 } },
	bones = {
		Chest = { { 0, 0 }, { 1.95, 0.05 }, { 2.28, 0.12 }, { 2.4, -0.12, snap = true } :: any, { 2.6, 0 }, { 4.3, 0 } },
		Head = { { 0, 0 }, { 0.8, 0.08 }, { 1.1, 0.1, 0, 0.1 }, { 1.4, 0.1, 0, -0.1 }, { 1.75, 0.12 }, { 1.95, 0.24 }, { 2.12, 0.2 }, { 2.28, 0.34 }, { 2.4, -0.12, snap = true } :: any, { 2.6, 0.1 }, { 2.9, -0.12 }, { 3.35, -0.14, 0.05, 0.1 }, { 3.6, -0.02, 0.1, 0.12 }, { 4.3, 0, 0.05, 0.05 } },
		Jaw = { { 0, 0 }, { 1.7, 0 }, { 1.95, -0.3 }, { 2.12, -0.2 }, { 2.28, -0.5 }, { 2.38, -0.6 }, { 2.7, 0 }, { 4.3, 0 } },
		Tail = { { 0, 0 }, { 2.28, 0.15 }, { 2.42, -0.35 }, { 2.8, 0 }, { 4.3, 0 } }, Tail2 = { { 0, 0 }, { 2.3, 0.2 }, { 2.46, -0.4 }, { 2.85, 0 }, { 4.3, 0 } }, Tail3 = { { 0, 0 }, { 2.32, 0.2 }, { 2.5, -0.4 }, { 2.9, 0 }, { 4.3, 0 } },
	},
	eyes = { { 0, 0 }, { 1.76, 0 }, { 1.78, 1 }, { 2.62, 1 }, { 2.64, 0 } },
	feet = {},
	man = {
		at = { { 0, 0, -0.03, -12.4 }, { 0.75, 0, -0.06, -8.7 }, { 0.98, 0, -0.1, -8.05 }, { 1.95, 0, -0.08, -8.0 }, { 2.2, 0, -0.1, -8.3 }, { 2.34, 0, -0.22, -8.9 }, { 2.56, 0, 0.35, -10.6 }, { 2.76, 0, -1.58, -12.1, snap = true } :: any, { 2.9, 0, -1.68, -12.2 }, { 3.6, 0, -1.6, -12.2 }, { 4.1, 0, -0.15, -12.1 }, { 4.3, 0, -0.03, -12.1 } },
		turn = { { 0, -0.12, pi, 0 }, { 0.9, -0.05, pi, 0 }, { 1.95, -0.05, pi, 0 }, { 2.36, 0.15, pi, 0 }, { 2.56, 0.5, pi, 0 }, { 2.78, 0.25, pi, 0 }, { 3.1, 0.12, pi, 0 }, { 3.7, 0, pi, 0 }, { 3.95, -0.3, pi, 0 }, { 4.3, 0, pi, 0 } },
		chest = { { 0, -0.05 }, { 0.95, -0.08 }, { 1.4, 0, 0, 0.06 }, { 1.95, -0.05 }, { 2.36, 0.15 }, { 2.56, -0.25 }, { 2.8, 0.2 }, { 3.2, -0.05 }, { 3.9, -0.15 }, { 4.3, 0 } },
		nod = { { 0, 0 }, { 0.9, 0.1 }, { 1.95, 0.15 }, { 2.36, 0.2 }, { 2.56, -0.3 }, { 2.8, 0.2 }, { 3.4, 0 }, { 4.3, 0.1 } },
		gaze = { { 0, "Head", 0, 4.6, -5.6, hold = 4.2 } }, L = TICK_L, R = TICK_R,
		seat = { { 2.4, 0 }, { 2.72, -1 }, { 3.6, -1 }, { 4.05, 0 } }, air = { { 2.36, 2.78, 0.5 } },
	},
	cam = {
		{ 0, -14.39, 3.8, -8.97, 0.5, 4.11, -7.19, 53.33 }, { 1.0, -16.36, 7.06, -6.62, -0.91, 4.96, -6.45, 52.89 }, { 2.0, -13.83, 5.07, -10.95, -0.08, 7.17, -7.16, 60.47 }, { 2.5, -13.38, 4.32, -14.07, -2.07, 6.95, -6.89, 62 }, { 3.3, -15.09, 5.97, -14.45, 0.31, 4.54, -7.95, 47.38 }, { 4.3, -15.43, 4.31, -14.85, 1.2, 4.59, -7.98, 52.84 },
	},
	live = function(_: Cuddle.Scene, v: any, t: number)
		swim(v, t, 1)
		-- Щекотно в носу: морда дрожит всё сильнее.
		local k = hill(t, 1.2, 2.1, 2.28, 2.36)
		v.add("Head", 0.05 * k * sin(t * 47), 0.05 * k * sin(t * 39), 0)
		v.add("Jaw", 0.08 * k * sin(t * 53), 0, 0)
		v.add("Head", 0, 0.05 * hill(t, 2.7, 2.9, 3.2, 3.4) * sin(t * 24), 0) -- стыдно, прячется
		v.man.at += V3(0, 0, 0) + V3(0, -0.05 * hill(t, 2.95, 3.1, 3.5, 3.7) * abs(sin(t * 11)), 0)
		v.man.nod += V3(0, 0, 0.12 * hill(t, 2.8, 2.9, 3.0, 3.3) * sin(t * 26)) -- отряхивается
	end,
	cues = {
		{ 1.8, function() Sound.voice("frost_narwhal", "puff", nil, 0.25) end },
		{ 2.39, function(c: Cuddle.Scene)
			local at = CFrame.lookAt(Cuddle.on(c, "Jaw", V3(0, 3.4, -6.4)), (c.base * CF(0, 3, -14)).Position) * CFrame.Angles(-pi / 2, 0, 0)
			Fx.burst(at, 26, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("D3F1FF"), size = 1.7, life = 0.6, speed = 34, smoke = true, gravity = 14, spread = 24 })
			Fx.burst(at, 20, { color = Color3.fromHex("F4FAFF"), size = 0.5, life = 0.8, speed = 38, gravity = 50, spread = 30 })
			Fx.shake(0.4)
			Sound.voice("frost_narwhal", "puff", nil, 0.9)
		end },
		{ 2.76, function(c: Cuddle.Scene) Fx.burst(c.base * CF(0, 0.4, -12.4), 14, { color = Color3.fromHex("FFFFFF"), size = 1.6, life = 0.6, speed = 14, smoke = true, gravity = 18, spread = 75 }) Sound.play("land", 1.1, 0.5) end },
	},
}
fin(SNEEZE.bones, "L", { row(0, REST), row(1.75, REST), row(2.28, UP), row(2.42, REST), row(2.6, REST), row(2.86, HIDE), row(3.3, HIDE), row(3.55, HIDE), row(4.0, PEEK), row(4.3, REST) })
fin(SNEEZE.bones, "R", { row(0, REST), row(1.75, REST), row(2.28, UP), row(2.42, REST), row(2.63, REST), row(2.9, HIDE), row(3.25, HIDE), row(3.5, PEEK), row(3.8, PEEK), row(4.3, REST) })

-- Карусель. Нарвал плывёт вокруг игрока, держит его за плавник: P середина круга, R до хребта.
local P, R, D, GO, STOP = V3(-0.5, 0, -14), 6, 4.86, 0.9, 3.45
local RING: Cuddle.Way = {
	id = "frost_narwhal", long = 4.4, come = 0.8, of = OF, spot = V3(-0.5, -15, 0),
	quick = { { 0.9, 3.6 } },
	body = { { 0, 0, 0.7, 0 }, { 0.45, 2.7, 1.2, -5.0 } }, turn = { { 0, 0 }, { 0.45, 0.05, -0.3, -0.1 } },
	bones = {
		Chest = { { 0, 0 }, { 0.9, 0, 0.12 }, { 3.3, 0, 0.12 }, { 3.7, 0, 0.05 }, { 4.4, 0, 0.05 } }, Head = { { 0, 0 }, { 0.45, 0, -0.1 }, { 0.9, 0, 0.14 }, { 3.3, 0, 0.14 }, { 3.7, 0, 0.3, 0.1 }, { 4.4, 0.05, 0.32, 0.16 } },
		Jaw = { { 0, 0 }, { 1.2, -0.25 }, { 3.2, -0.25 }, { 3.6, 0 }, { 4.4, 0 } },
		Tail = { { 0, 0 }, { 0.9, 0, -0.14 }, { 3.3, 0, -0.14 }, { 3.7, 0 }, { 4.4, 0 } }, Tail2 = { { 0, 0 }, { 0.95, 0, -0.18 }, { 3.35, 0, -0.18 }, { 3.8, 0 }, { 4.4, 0 } }, Tail3 = { { 0, 0 }, { 1.0, 0, -0.2 }, { 3.4, 0, -0.2 }, { 3.9, 0 }, { 4.4, 0 } },
	},
	feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -15 }, { 0.6, -0.4, -0.08, -14.2 } }, turn = { { 0, -0.05, pi, 0 }, { 0.6, 0, pi + 0.9, 0 } },
		chest = { { 0, -0.05 }, { 0.95, 0 }, { 1.5, 0.12 }, { 3.2, 0.12 }, { 3.5, -0.1 }, { 3.8, 0.1 }, { 4.4, 0 } },
		nod = { { 0, 0 }, { 0.9, 0.1 }, { 1.5, 0.2 }, { 3.3, 0.2 }, { 3.6, 0 }, { 4.4, 0 } },
		gaze = { { 0, "Head", 0, 5, -5, hold = 0.8 }, { 1.2, "FinL1", -2, 4.5, -2, hold = 2.0 }, { 3.7, "Head", 0, 4.8, -5, hold = 1 } },
		R = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.2 }, { 0.6, "r", 0.2, 0.5, -1.3 }, { 0.92, "FinL2", -4.3, 4.2, -1.6, n = V3(-0.72, -0.49, -0.5), up = 0.05, pole = V3(0.3, -1, 0.2), hold = 2.4 }, { 3.6, "r", 0.7, 0.6, -0.9 }, { 3.85, "r", 0.9, 0.0, -0.7 }, { 4.4, "r", 0.5, -1.4, -0.5 } },
		L = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.3 }, { 0.9, "l", 0.8, -1.1, -0.5 }, { 1.3, "l", 1.45, 0.3, 0.2 }, { 3.0, "l", 1.45, 0.5, 0.2 }, { 3.55, "l", 1.2, 0.1, -0.7 }, { 3.85, "l", 1.1, -0.3, -0.6 }, { 4.4, "l", 0.5, -1.5, -0.4 } },
	},
	cam = {
		{ 0, -15.1, 10.56, -20.32, -0.45, 3.9, -10.31, 51.58 }, { 0.8, -10.88, 14.33, -25.43, 0.12, 4.67, -12.41, 47.62 }, { 1.4, -7.73, 18.08, -26.99, 0.58, 3.82, -14.13, 44.55 }, { 2.15, -7.78, 23.05, -25.95, -0.28, 2.55, -12.45, 52.03 }, { 2.9, -8.01, 18.32, -27.4, 0.3, 3.22, -13.49, 50.97 }, { 3.6, -9.25, 14.08, -24.65, 0.22, 4.23, -12.47, 52.35 }, { 4.4, -10.36, 11.75, -25.12, 0.67, 4.24, -12.46, 44.22 },
	}, -- сверху, чтобы нарвал не заслонил игрока
	live = function(_: Cuddle.Scene, v: any, t: number)
		swim(v, t, 1.6)
		-- Кружится голова.
		local k = hill(t, 3.35, 3.6, 4.0, 4.5)
		v.man.at += V3(0.16 * sin(t * 7), 0, 0.16 * cos(t * 7)) * k
		v.man.turn += V3(0.1 * sin(t * 7), 0, 0.1 * cos(t * 7)) * k
		v.man.nod += V3(0.18 * sin(t * 7 - 0.6), 0, 0.2 * cos(t * 7 - 0.6)) * k
	end,
	cues = {
		{ 0.95, function() Sound.play("near", 1.1, 0.4) end }, { 2.2, function() Sound.play("near", 1.4, 0.4) end },
		{ 3.5, function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.where(c, { 0, "h", 0, 1, 0 })), 10, { color = Color3.fromHex("FFE27A"), color2 = Color3.fromHex("FFFFFF"), size = 0.7, life = 0.8, speed = 7, glow = 0.9 }) end },
	},
}
for i = 0, 10 do
	local u = i / 10
	local a = 2 * pi * (0.5 * u + 0.5 * ease(u))
	local t = GO + (STOP - GO) * u
	local side, fwd = V3(cos(a), 0, -sin(a)), V3(-sin(a), 0, -cos(a))
	local pivot = P + side * R - fwd * D
	table.insert(RING.body, { t, pivot.X, 1.25, pivot.Z - 3.13 })
	table.insert(RING.turn, { t, 0.02, a, 0.2 * hill(u, 0, 0.15, 0.85, 1) })
	table.insert(RING.man.at, { t, P.X + 0.3 * cos(a), -0.08, P.Z - 0.3 * sin(a) })
	table.insert(RING.man.turn, { t, 0.14 * hill(u, 0, 0.2, 0.8, 1), 1.5 * pi + a, 0 })
end
do
	local b, m = RING.body[#RING.body], RING.man.at[#RING.man.at]
	table.insert(RING.body, { 4.0, b[2] + 0.2, 1.0, b[4] - 0.7 })
	table.insert(RING.body, { 4.4, b[2] + 0.2, 0.9, b[4] - 0.75 })
	table.insert(RING.turn, { 4.0, 0, 2 * pi, 0 })
	table.insert(RING.turn, { 4.4, 0, 2 * pi, 0 })
	table.insert(RING.man.at, { 4.0, m[2] - 0.5, -0.15, m[4] })
	table.insert(RING.man.at, { 4.4, m[2] - 0.5, -0.05, m[4] })
	table.insert(RING.man.turn, { 4.0, 0, 3.5 * pi - 0.3, 0 })
	table.insert(RING.man.turn, { 4.4, 0, 3.5 * pi - 0.3, 0 })
end
fin(RING.bones, "L", { row(0, REST), row(0.5, UP), row(0.95, { V3(0, 0, 0), V3(0, 0, 0) }), row(3.35, { V3(0, 0, 0), V3(0, 0, 0) }), row(3.65, UP), row(4.0, UP), row(4.4, UP) })
fin(RING.bones, "R", { row(0, REST), row(0.5, REST), row(0.95, UP), row(1.4, REST), row(1.9, UP), row(2.4, REST), row(2.9, UP), row(3.4, REST), row(4.4, REST) })
return { SNEEZE, RING }
