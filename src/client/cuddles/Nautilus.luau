--!strict
-- Кристальный наутилус. Стесняется: прячет глаза под щупальцами, а потом отворачивается раковиной. Раковину можно завести, как волчок.
-- Главный миг: гость разбежался, отпустил гребень, и волчок встаёт на ребро, а вокруг летают цветные лучи. Кончается тем, что голова кружится у обоих.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease

local ARMS = { "A", "B", "C", "D" }
local soft: any = { Crest = { V3(0, 2, 0.5), 3.4, 0.4, 5, 0.3 } }
for _, a in ARMS do
	for _, s in { "L", "R" } do
		soft[`Tent{a}{s}2`] = { V3(if s == "L" then -0.5 else 0.5, 0.2, -1), 2.6, 0.35, 34, 0.55 }
	end
end
local OF: Cuddle.Species = { soft = soft, legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Head" } }
local HUES = { Color3.fromHex("FF5E7A"), Color3.fromHex("FFB03A"), Color3.fromHex("F7F25A"), Color3.fromHex("5CF08A"), Color3.fromHex("55D8FF"), Color3.fromHex("B27BFF") }

-- Щупальца парами: { миг, A вверх, A к середине, B вверх, B к середине, C вверх, D вверх }. Второе звено догибает.
type Bones = { [string]: { Cuddle.Key } }
local function arms(bones: Bones, list: { any })
	for i, a in ARMS do
		for _, side in { "L", "R" } do
			local s, one, two = if side == "L" then 1 else -1, {}, {}
			for _, k in list do
				local up = if i == 1 then k[2] elseif i == 2 then k[4] elseif i == 3 then k[6] else k[7]
				local inn = if i == 1 then k[3] elseif i == 2 then k[5] else 0
				local t = if k[1] > 0 then k[1] + 0.03 * i + (if s < 0 then 0.03 else 0) else 0
				table.insert(one, { t, up, inn * s, 0, snap = k.snap } :: any)
				table.insert(two, { if t > 0 then t + 0.06 else 0, 0.5 * up, 0.5 * inn * s, 0 })
			end
			bones[`Tent{a}{side}`], bones[`Tent{a}{side}2`] = one, two
		end
	end
end
local HIDE, PEEK, OPEN, FLY, DROOP = { 1.7, 0.6, 0.9, 0.4, 0.2, 0 }, { 1.0, 0.2, 0.7, 0.3, 0.2, 0 }, { 0.35, -0.2, 0.25, -0.1, 0.35, 0.1 }, { 0.6, -0.8, 0.7, -0.6, 0.75, 0.9 }, { 0, 0.2, 0.25, -0.1, 0, 0.35 }
local HOLD = { 0.95, -0.6, 0.85, -0.9, 0.4, -0.2 } -- гость держится за среднюю пару, остальные разведены
local function at(t: number, p: { number }): any
	return { t, p[1], p[2], p[3], p[4], p[5], p[6] }
end
local function ripple(v: any, t: number, k: number) -- щупальца перебирают воздух
	for i, a in ARMS do
		for _, side in { "L", "R" } do
			v.add(`Tent{a}{side}`, 0.1 * k * sin(t * 3.1 + i * 1.4 + (if side == "L" then 0 else 0.8)), 0.08 * k * sin(t * 2.3 + i), 0)
		end
	end
	v.body += V3(0, 0.12 * sin(t * 2.2), 0)
end
local function glitter(c: Cuddle.Scene, bone: string, p: Vector3, count: number, speed: number)
	for i = 0, 2 do
		Fx.burst(CF(Cuddle.on(c, bone, p)), count, { color = HUES[1 + 2 * i], color2 = HUES[2 + 2 * i], size = 0.55, life = 0.8, speed = speed, spread = 180, gravity = 5, glow = 1 })
	end
end

-- Волчок. Отвернулся раковиной, его разгоняют на один круг, отпускают, и он крутится сам, пока не посмотрит на гостя.
local PEEP, TURN, PUSH, GO, DIZZY = 1.25, 1.7, 3.1, 5.05, 8.0
local BACK, OFF, LAST = -2.95, 3.0, 0.863 + 8 * pi
local HUB = V3(0, 0, 1.45) -- ось раковины
local function yaw(t: number): number
	if t < PUSH then
		return BACK * ease((t - TURN) / 0.5)
	elseif t < GO then
		return BACK + (OFF - BACK) * ((t - PUSH) / (GO - PUSH)) ^ 1.6
	end
	-- Скорость: с разгона 4,8 до 13 радиан в секунду, держит, потом тает. Площадь под ней равна оставшимся оборотам.
	local s, a, b, d = t - GO, 0.45, 1.25, DIZZY - GO
	local function area(x: number): number
		local up = math.min(x, a)
		local out = 4.8 * up + 8.2 * up * up / (2 * a)
		if x > a then
			out += 13 * (math.min(x, b) - a)
		end
		if x > b then
			local u = math.min((x - b) / (d - b), 1)
			out += 13 * (d - b) * (u - u ^ 2 + u ^ 3 / 3)
		end
		return out
	end
	return OFF + (LAST - OFF) * area(s) / area(d)
end
local function rear(t: number): (Vector3, number) -- где стоит тот, кто толкает гребень, и куда смотрит
	local w = yaw(t)
	return HUB + A(0, w, 0) * V3(-2.1, 0, 4.05), w - pi / 2
end
local turn: { any }, path: { any }, look: { any } = { { 0, 0 }, { TURN, 0 } }, { { 0, 0, -0.03, -17 }, { 0.95, 0, -0.06, -8.3 }, { TURN, 0, -0.06, -8.3 }, { TURN + 0.25, 0, -0.1, -8.9 }, { 2.35, 0.4, -0.05, -4.7 } }, { { 0, -0.13, pi, 0 }, { 0.95, 0.08, pi, 0 }, { PEEP, -0.12, pi - 0.5, 0 }, { TURN, -0.12, pi - 0.6, 0 }, { TURN + 0.25, 0.2, pi - 0.6, 0 }, { 2.35, 0, pi - 0.5, 0 } }
for i = 1, 50 do
	local t = TURN + (DIZZY - TURN) * i / 50
	table.insert(turn, { t, 0, yaw(t), 0 })
end
table.insert(turn, { 12, 0, LAST, 0 })
do
	local p, w = rear(PUSH)
	table.insert(path, { 2.75, p.X, -0.06, p.Z - 0.1 })
	table.insert(look, { 2.75, -0.05, w + 2 * pi, 0 })
end
for i = 0, 13 do
	local t = PUSH - 0.1 + (GO - PUSH + 0.1) * i / 13
	local p, w = rear(math.max(t, PUSH))
	table.insert(path, { t, p.X, -0.12, p.Z })
	table.insert(look, { t, -0.3, w + 2 * pi, 0.12 * ease((t - PUSH) / 1.2) })
end
local SEAT = V3(-6.15, 0, -5.2)
local FACE = 2 * pi + pi + 0.863 - 2 * pi -- лицом к раковине
for _, k in { { GO + 0.28, -2.6, 0.75, -3.1 }, { GO + 0.55, SEAT.X, -1.6, SEAT.Z, snap = true }, { 8.6, SEAT.X, -1.6, SEAT.Z }, { 9.1, SEAT.X, -0.1, SEAT.Z }, { 12, SEAT.X, -0.1, SEAT.Z } } :: { any } do
	table.insert(path, k)
end
for _, k in { { GO + 0.28, 0.5, 5.9, 0.3 }, { GO + 0.55, 0.25, FACE, 0 }, { 5.95, -0.05, FACE, 0 }, { 6.4, 0.12, FACE, 0 }, { 8.1, 0.1, FACE, 0 }, { 12, 0.02, FACE, 0 } } :: { any } do
	table.insert(look, k)
end

local bones: Bones = {
	Head = { { 0, 0.1 }, { 0.9, 0.1 }, { PEEP, 0.15, 0, 0.15 }, { TURN - 0.1, 0.15, 0, -0.1 }, { TURN + 0.2, -0.15 }, { PUSH, -0.1 }, { GO, 0.1 }, { 5.6, 0.25 }, { DIZZY - 0.4, 0.2 }, { DIZZY + 0.15, -0.2, 0.3, 0.3 }, { 8.45, 0, -0.35, -0.3 }, { 8.8, -0.12, 0.25, 0.2 }, { 9.2, 0.06, 0, 0 }, { 12, 0.06, 0, 0 } },
	Crest = { { 0, 0 }, { 12, 0 } },
}
arms(bones, {
	at(0, OPEN), at(0.55, OPEN), at(0.85, HIDE), at(1.1, HIDE), at(PEEP + 0.05, PEEK), at(TURN - 0.05, PEEK), at(TURN + 0.15, FLY), at(2.35, HIDE), at(PUSH, HIDE), at(3.6, OPEN), at(GO, FLY), at(DIZZY - 0.5, FLY), at(DIZZY + 0.1, DROOP), at(8.7, DROOP), at(9.05, HOLD), at(12, HOLD),
})
local CREST = V3(-0.12, 2.3, 2.5)
local WAY: Cuddle.Way = {
	id = "crystal_nautilus", long = 10.2, of = OF, spot = V3(0, -17, 0), quick = { { TURN, 2.2 }, { GO - 0.3, GO + 0.7 } }, leave = { { 0.9, PUSH, nil :: any, 3.1 }, { PUSH, 8.8, nil :: any, 9.4 } }, show = { 9, 11 },
	feet = {},
	body = { { 0, 0, 0.15, 0 }, { 0.9, 0, 0.05, 0.1 }, { PEEP, 0, 0.1, 0.05 }, { TURN, 0, -0.05, 0 }, { TURN + 0.25, 0, 0.7, 0 }, { 2.3, 0, 0.05, 0 }, { PUSH, 0, 0.1, 0 }, { GO, 0, 0.55, 0 }, { 5.6, 0, 1.5, 0 }, { 7.0, 0, 1.2, 0 }, { DIZZY - 0.1, 0, 0.9, 0 }, { 8.3, 0.2, 0.75, -0.3 }, { 8.55, -0.6, 0.85, -0.3 }, { 8.8, -0.3, 0.6, -0.6 }, { 9.15, -0.8, 0.1, -0.7 }, { 12, -0.85, 0.05, -0.75 } },
	turn = turn, bones = bones,
	man = {
		at = path, turn = look,
		chest = { { 0, -0.05 }, { 1.0, 0.05 }, { PEEP, -0.2 }, { TURN, -0.2 }, { TURN + 0.2, 0.25 }, { 2.4, -0.1 }, { PUSH, -0.25 }, { GO - 0.1, -0.3 }, { GO + 0.25, 0.3 }, { 5.8, -0.1 }, { 6.4, 0.05 }, { 12, 0.02 } },
		nod = { { 0, 0.1 }, { 1.0, -0.1 }, { PEEP, -0.05, 0, 0.35 }, { TURN - 0.1, -0.05, 0, 0.35 }, { TURN + 0.2, 0.2 }, { 2.35, -0.1, 0, -0.25 }, { 2.8, 0 }, { PUSH, 0.25 }, { GO, 0.1 }, { 5.6, -0.3 }, { 6.0, 0.15 }, { 12, 0.1 } },
		gaze = { { 0, "Head", 0, 2.2, -1.5, hold = 2.6 }, { PUSH, "Crest", 0, 4, 2.5, hold = GO - PUSH }, { 5.7, "Body", 0, 3.6, 1, hold = 2.9 }, { 9, "Head", 0, 2.4, -1.5, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.7 }, { PEEP - 0.1, "r", 0.7, 0.4, -0.8, hold = 0.4 }, { TURN + 0.2, "r", 1.2, 0.6, 0.1 }, { 2.3, "r", 0.5, -0.2, -1.0 }, { 2.75, "r", 0.1, 0.1, -1.2 }, { PUSH - 0.05, "Crest", CREST.X, CREST.Y, CREST.Z + 0.2, n = V3(-1, 0, 0), up = 0.05, hold = GO - PUSH },
			{ GO + 0.25, "r", 1.3, 0.8, 0 }, { GO + 0.6, "r", 0.8, -1.05, 0.4, hold = 0.45 }, { 6.5, "h", 0.35, 0.95, -0.35, hold = 0.9 }, { 7.9, "r", 0.8, -1.05, 0.4, hold = 0.7 }, { 9.15, "TentCL2", -0.35, 1.5, -3.75, n = V3(0, 0, -1), up = 0.05, hold = 3 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.7 }, { PEEP, "l", 0.4, -1.2, -0.4 }, { TURN + 0.2, "l", 1.2, 0.5, 0.1 }, { 2.3, "l", 0.6, -0.9, -0.6 }, { 2.75, "l", 0.1, 0, -1.2 }, { PUSH, "Crest", CREST.X, CREST.Y, CREST.Z - 0.2, n = V3(-1, 0, 0), up = 0.05, hold = GO - PUSH - 0.05 },
			{ GO + 0.27, "l", 1.3, 0.9, 0 }, { GO + 0.62, "l", 0.8, -1.05, 0.4, hold = 2.95 }, { 9.2, "TentCR2", 0.35, 1.5, -3.75, n = V3(0, 0, -1), up = 0.05, hold = 3 },
		},
		seat = { { GO + 0.35, 0 }, { GO + 0.55, -1 }, { 8.6, -1 }, { 9.1, 0 }, { 12, 0 } }, air = { { GO + 0.02, GO + 0.55, 0.2 } },
	},
	cam = {
		{ 0, -13.85, 5.06, -11.54, 1.43, 4.39, -6.33, 60.49 }, { 1.0, -9.21, 4.34, -5.27, 1.48, 3.56, -3.87, 54.72 }, { TURN, -12.08, 4.63, -3.47, 0.27, 3.31, -2.22, 62 }, { 2.4, -9.28, 4.04, -0.12, -0.35, 2.35, -1.13, 53.94 }, { PUSH, -8.99, 8.33, 0.3, 0.47, 2.52, 0.49, 49.49 }, { 4.08, -7.02, 11.45, -5.99, -1.78, 3.46, 0.81, 54.99 }, { GO, -2.74, 9.83, -10.84, -1.79, 4.01, 0.98, 62 }, { 5.8, 3.83, 7.01, -12.52, -1.62, 4.4, -0.11, 62 }, { 6.7, 5.98, 5.48, -11.81, -2.18, 4.37, -0.41, 49.74 }, { 7.6, 2.98, 6.89, -12.99, -3.15, 3.92, -1.11, 56.99 }, { 8.8, 5.51, 5.52, -9.76, -3.88, 2.69, -2.3, 55.77 }, { 9.5, 3.4, 4.07, -10.77, -3, 3.12, -1.93, 55.81 }, { 10.2, 3.8, 3.8, -10.6, -3.2, 3, -2, 52 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local spin = hill(t, GO - 0.6, GO + 0.5, 7.0, DIZZY + 0.1)
		ripple(v, t, 1 - spin)
		-- Ось гуляет по кругу сама по себе, поэтому наклон пересчитывается из мира в поворот раковины.
		local w = (t - GO) * 5.2
		local lean = 0.1 * hill(t, PUSH, GO, 5.4, 6) + 0.3 * hill(t, GO, 5.5, 5.7, 6.4) + 0.12 * spin + 0.42 * hill(t, 6.6, 7.7, DIZZY - 0.1, 8.5)
		local tip = A(0, -v.turn.Y, 0) * V3(lean * cos(w), 0, lean * sin(w))
		v.turn += V3(tip.X, 0, tip.Z)
		v.body += V3(0.7 * lean * sin(w), 0.5 * lean, -0.7 * lean * cos(w))
		-- Лучи из гребня: шесть цветных лопастей, чем быстрее крутится, тем длиннее.
		if t > GO - 0.5 and t < DIZZY + 0.4 then
			local rays = c.mark.rays
			if not rays then
				rays = {}
				for i, hue in HUES :: any do
					rays[i] = Make.part(V3(0.1, 0.5, 0.1), c.base, hue, Rig.root, Enum.Material.Neon)
					rays[i].CastShadow = false
					Debris:AddItem(rays[i], 6)
				end
				c.mark.rays = rays
			end
			local hub = Cuddle.on(c, "Body", V3(0, 3, 1))
			local on = hill(t, GO - 0.1, GO + 0.6, 6.9, DIZZY)
			for i, ray in rays do
				local long = (5 + 2.2 * sin(t * 7 + i * 2.1)) * on
				local dir = c.base.Rotation * A(0, v.turn.Y * 0.55 + i * pi / 3, 0) * A(0.2 + 0.25 * sin(t * 2.6 + i * 1.9), 0, 0)
				ray.Size = V3(0.5 * on + 0.05, 0.08, math.max(0.05, long))
				ray.Transparency = 1 - 0.55 * on
				ray.CFrame = CF(hub) * dir * CF(0, 0, -2.6 - long / 2)
			end
		end
		-- Гость следит за огнями, у обоих потом кружится голова: водят по кругу вместе.
		v.man.nod += V3(0.12 * sin(w), 0.35 * cos(w), 0) * hill(t, 5.9, 6.2, 7.7, 8)
		local round = hill(t, DIZZY - 0.1, 8.3, 9.4, 10.1)
		v.man.nod += V3(0.25 * cos(t * 6), 0, 0.35 * sin(t * 6)) * round
		v.man.chest += V3(0, 0, 0.18 * sin(t * 6 - 0.5)) * round
		v.add("Head", 0.12 * round * cos(t * 6), 0, 0.22 * round * sin(t * 6))
		v.turn += V3(0.05 * round * cos(t * 6 - 0.4), 0, 0.12 * round * sin(t * 6 - 0.4))
		-- Держатся за щупальца и качаются.
		local sway = hill(t, 9.2, 9.6, 12, 13) * sin(t * 3)
		v.body += V3(0.2 * sway, 0, -0.25 * sway)
		v.man.turn += V3(0, 0, 0.09 * sway)
		-- Стучит в раковину: есть кто дома?
		v.hands.R = V3(0, 0, 0.3 * hill(t, 2.3, 2.4, 2.75, 2.85) * abs(sin((t - 2.3) * 14)))
	end,
	cues = {
		{ 0.85, function() Sound.play("near", 1.5, 0.2) end }, { PEEP, function() Sound.voice("crystal_nautilus", "call", nil, 0.2) end }, { TURN + 0.02, function(c: Cuddle.Scene) Kit.snow(c, 0, 1, 10, 1.1, 10) Sound.play("glass", 1.4, 0.3) end },
		{ 2.42, function(c: Cuddle.Scene) glitter(c, "Body", V3(0, 3, 3.2), 2, 5) Sound.play("coin", 1.2, 0.3) end }, { 2.64, function(c: Cuddle.Scene) glitter(c, "Body", V3(0, 3, 3.2), 2, 5) Sound.play("coin", 1.35, 0.3) end },
		{ PUSH + 0.1, function() Sound.play("creak", 1.3, 0.35) end }, { 4.0, function(c: Cuddle.Scene) Kit.snow(c, 0, 1.4, 8, 1, 9) Sound.play("snow_kick", 1.1, 0.35) end },
		{ GO, function(c: Cuddle.Scene) Fx.shake(0.3) Kit.snow(c, 0, 1.4, 24, 1.6, 18) glitter(c, "Body", V3(0, 3, 1), 14, 20) Sound.play("bo_fly", 1.4, 0.5) Sound.play("win", 1.4, 0.3) end },
		{ GO + 0.56, function(c: Cuddle.Scene) Kit.snow(c, SEAT.X, SEAT.Z, 16, 1.5, 12) Sound.play("snow_hit", 1.1, 0.5) end }, { 6.4, function(c: Cuddle.Scene) glitter(c, "Body", V3(0, 3, 1), 8, 16) Sound.play("glass", 1.7, 0.25) end },
		{ 7.5, function() Sound.play("creak", 1.6, 0.25) end }, { DIZZY + 0.2, function(c: Cuddle.Scene) Kit.snow(c, 0, 0, 10, 1.1, 8) Sound.play("oops", 1.4, 0.35) end }, { 9.2, function(c: Cuddle.Scene) glitter(c, "Head", V3(0, 2.8, -2), 4, 7) Sound.voice("crystal_nautilus", "soft", nil, 0.35) end },
	},
}
table.sort(path, function(a: any, b: any) return a[1] < b[1] end)
table.sort(look, function(a: any, b: any) return a[1] < b[1] end)
local kit: any = WAY
kit.kit = { arms = arms, at = at, ripple = ripple, glitter = glitter, HIDE = HIDE, PEEK = PEEK, OPEN = OPEN, FLY = FLY, DROOP = DROOP, HUES = HUES }
return WAY
