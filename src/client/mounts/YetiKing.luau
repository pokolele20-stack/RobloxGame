--!strict
-- Король йети. Характер: медленный и гордый, шагает как по тронному залу, седока носит на загривке за короной, как вторую корону. Главный миг: бьёт обоими кулаками в снег, снег встаёт кольцом, седока подбрасывает.
-- Модель стоит на кулаках, а король ходит на двух ногах. Взят шаг человекообразных на двух ногах (шимпанзе, бонобо, горилла): таз и колени всегда подсогнуты, корпус валится над опорной ногой и таз разворачивается за шагом.
-- Фазы ноги. Шаг: стопа на снегу 0,6 круга, бег 0,3. Касание стопой чуть впереди таза; опора с проседанием колена; толчок: бедро и колено распрямляются назад, пятка отрывается, последними уходят пальцы; вынос: колено сильнее всего согнуто в первой трети, потом бедро вперёд и голень распрямляется к касанию. Руки навстречу ногам.
-- Посадка: опёрся кулаком, положил раскрытую ладонь на снег; игрок встаёт на неё, король поднимает его выше плеча и ссаживает за корону. Сход: наклонился, рука горкой до снега, игрок съезжает по ней.
-- Числа в мерках и радианах модели (assets/models/yeti_king.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local TALL = 14.6 -- рост во дворе: под седлом не мельче
local function grow(x: any): number -- рост зависит от уровня питомца, места кулаков, ладони и игрока в файле сняты при росте 8,7
	return x.look.height / 8.7
end
local Beast: any = {
	loft = 0.28, settle = 0.24, height = TALL, run = 32, nose = 8.5, zoom = 31, bounce = 9, start = 0.55, wide = 5.2, upright = true, near = 0.96, touch = 0.1, turn = 0.8, print = 1.1, room = 13, spring = 1.05, soak = 0.8, close = 0.8, bye = true, fidget = true, bow = 0.5, off = 14,
	hinge = V3(0, 6.4, 4.5), on = "Neck", seat = V3(0, 15.8, -2.4), hang = V3(1.7, -0.1, -1.2), grip = { V3(1.15, 17.5, -4.3), V3(1.05, 16.9, -4.3) },
	pad = { { -0.73, 14.34, -4.47, 1 }, { 0, 14.58, -4.59, 1 }, { 0.73, 14.51, -4.55, 1 }, { -0.73, 14.78, -3.93, 1 }, { 0, 14.92, -3.96, 1 }, { 0.73, 14.85, -3.92, 1 }, { -0.73, 15.06, -3.26, 1 }, { 0, 15.23, -3.34, 1 }, { 0.73, 15.06, -3.26, 1 }, { -0.73, 15.48, -2.65, 1 }, { 0, 15.7, -2.77, 1 }, { 0.73, 15.48, -2.65, 1 }, { -0.73, 15.75, -1.97, 1 }, { 0, 15.98, -2.09, 1 }, { 0.73, 15.75, -1.97, 1 } },
	legs = { LegL = { tip = 3.5, heel = 0.7 }, LegR = { tip = 3.5, heel = 0.7 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.27 + 0.047 * v end, duty = 0.6, high = { F = 0, B = 0.6 }, curl = { F = 0, B = 0.5 }, off = { LegL = 0, LegR = 0.5 }, hit = 0.7 } },
		{ name = "run", gait = { from = 16, rate = function(v) return 0.75 + 0.0128 * v end, duty = 0.275, high = { F = 0, B = 0.75 }, curl = { F = 0, B = 0.5 }, off = { LegL = 0, LegR = 0.5 }, hit = 1.2 } },
	},
	stride = {
		walk = { B = { roll0 = 0.12, flat = 0.287, from = 0.164, sl = -0.354, ext = 0.922, swing = { { -0.1, V3(-0.318, -3.09, 4.17) }, { 0, V3(0.694, -2.85, 4.88) }, { 0.3, V3(0.268, -1.64, 4.92) }, { 0.439, V3(0.241, -2.6, 4.14) }, { 0.698, V3(0.0622, -4.97, 1.63) }, { 0.91, V3(-0.494, -5.55, 0.00342) }, { 1, V3(0.12, -5.28, -1.84) }, { 1.1, V3(-0.5, -5.46, 1.25) } } } },
		run = { B = { roll0 = 0.12, flat = 0.6, from = 0.295, sl = 0.00125, ext = 0.921, swing = { { -0.1, V3(-0.382, -4.1, 4.04) }, { 0, V3(0.725, -2.98, 4.79) }, { 0.09, V3(0.618, -3.12, 4.51) }, { 0.466, V3(0.231, -2.49, 3.15) }, { 0.729, V3(-0.356, -4.45, -0.0565) }, { 0.91, V3(-1.99, -1.34, -5.8) }, { 1, V3(0.12, -5.01, -1.84) }, { 1.1, V3(-2, -0.343, -1.15) } } } },
	},
	soft = { CapeL = { 1.7, 0.35, 0.3 }, CapeR = { 1.6, 0.35, 0.3 }, Beard = { 2.1, 0.35, 0.3 }, ArmL1 = { 3.6, 0.7, 0.1 }, ArmR1 = { 3.6, 0.7, 0.1 }, ArmL2 = { 3.2, 0.6, 0.15 }, ArmR2 = { 3.2, 0.6, 0.15 } },
	poses = {},
}
local P = Beast.poses

---------------------------------------------------------------------------
-- Тело: корпус, руки, кисти
---------------------------------------------------------------------------
-- Таз над стопами, спина поднята. up: насколько поднят корпус, chest: сколько из этого гнёт поясница. Каждая поза начинается с этого.
local BACK, HIP = 4.3, V3(0, 6.4, 4.5)
local function stand(o: Kit.Pose, up: number, chest: number)
	o.z, o.pitch, o.chest = -BACK, up, chest
	o.L, o.R = V3(0.15, 0, -BACK), V3(0.15, 0, -BACK)
	o.up = up + chest
end
-- Рука: swing вперёд от отвеса, out в сторону, bend локоть, turn вокруг себя.
local function arm(o: Kit.Pose, side: string, swing: number, out: number, bend: number, turn: number?)
	local x = if side == "L" then -1 else 1
	o["Arm" .. side .. "1"] = V3(swing - o.up, (turn or 0) * x, out * x)
	o["Arm" .. side .. "2"] = V3(bend - 0.4, 0, 0) -- предплечье в модели вынесено вперёд: ноль это прямая рука
	o["Arm" .. side .. "3"] = V3(-0.35 - 0.3 * bend, 0, 0)
end
-- Нога в воздухе: низ щиколотки от таза в осях земли, roll: пятка вверх.
local function dangle(o: Kit.Pose, side: string, low: number, back: number, roll: number)
	local p = A(-o.pitch, 0, 0) * V3(0, -low, back)
	o["f" .. side], o[side] = 1, V3(0.1, p.Y - (1.3 - HIP.Y), p.Z - (BACK - HIP.Z))
	o["c" .. side] = o.pitch + roll
end
local function fingers(o: Kit.Pose, side: string, open: number) -- в модели кулак, 1 раскрытая ладонь
	for _, f in { "A", "B", "C", "D" } do
		o["Fingers" .. f .. side], o["Fingers" .. f .. side .. "2"] = V3(0.45 * open, 0, 0), V3(2.35 * open, 0, 0)
	end
	local x = if side == "L" then 1 else -1
	o["FingersT" .. side], o["FingersT" .. side .. "2"] = V3(0.3 * open, 0.5 * open * x, 0), V3(0.2 * open, 0.6 * open * x, 0)
end
-- Поворот кисти: dir куда смотрят костяшки, palm куда ладонь.
local function palmTo(dir: Vector3, palm: Vector3): CFrame
	local z = -dir.Unit
	local y = -(palm - z * palm:Dot(z)).Unit
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end
-- Запястье встаёт в at (оси земли под королём), плечо и локоть считаются от него. Зовётся после позы, поверх неё: pole куда смотрит локоть, w насколько держит.
local function put(b: any, side: string, at: Vector3, want: CFrame?, pole: Vector3, w: number, glide: boolean?)
	if w <= 0 then
		return
	end
	local nodes, index, homes = b.rig.nodes, b.index, b.homes
	local n1, n2, n3 = "Arm" .. side .. "1", "Arm" .. side .. "2", "Arm" .. side .. "3"
	local root = b.chest * CF(homes[n1] - homes.Chest)
	local u1, u2 = homes[n2] - homes[n1], homes[n3] - homes[n2]
	local to, out = root:PointToObjectSpace(at), root:VectorToObjectSpace(pole)
	-- Локоть складывается вокруг своей оси, угол задаёт расстояние от плеча до запястья.
	local a, c = V3(0, u1.Y, u1.Z), V3(0, u2.Y, u2.Z)
	local full = u1.Magnitude + u2.Magnitude
	local far = clamp(to.Magnitude, 2.6 * b.s, full * 0.985)
	if glide and to.Magnitude > full * 0.84 then -- к прямой руке подходим плавно, иначе локоть щёлкает
		far = full * (0.84 + 0.1 * (1 - math.exp((0.84 - to.Magnitude / full) / 0.1)))
	end
	local k = clamp((far * far - u1.Magnitude ^ 2 - u2.Magnitude ^ 2 - 2 * u1.X * u2.X) / (2 * a.Magnitude * c.Magnitude), -1, 1)
	local low = A(Kit.near(math.acos(k) + math.atan2(a.Z, a.Y) - math.atan2(c.Z, c.Y)), 0, 0)
	if w < 1 and glide then -- не весь вес: ведём сгиб локтя и сторону кисти, плечо вокруг себя не крутится
		local q1, q2 = nodes[index[n1]].rot, nodes[index[n2]].rot
		local hand, elbow = q1 * (u1 + q2 * u2), q1 * u1
		to, out = hand:Lerp(to, w), (elbow - hand * (elbow:Dot(hand) / hand:Dot(hand))).Unit:Lerp(out.Unit, w)
		low = q2:Lerp(low, w)
	end
	local v = u1 + low * u2
	local function frame(dir: Vector3, out: Vector3): CFrame
		local y = dir.Unit
		local x = y:Cross(out).Unit
		return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
	end
	local r1 = frame(to, out) * frame(v, u1 - v * (u1:Dot(v) / v:Dot(v))):Inverse()
	local r3 = if want then (root.Rotation * r1 * low):Inverse() * want else nodes[index[n3]].rot
	if w < 1 then
		if not glide then
			r1, low = nodes[index[n1]].rot:Lerp(r1, w), nodes[index[n2]].rot:Lerp(low, w)
		end
		r3 = nodes[index[n3]].rot:Lerp(r3, w)
	end
	nodes[index[n1]].rot, nodes[index[n2]].rot, nodes[index[n3]].rot = r1, low, r3
end
Beast.put, Beast.palmTo = put, palmTo
local FIST = 1.37 -- от запястья до снега, когда кулак стоит, studs
local function fist(b: any, side: string, x: number, z: number, w: number, up: number?, glide: boolean?) -- кулак стоит на снегу; места при росте 8,7
	local k = if side == "L" then -1 else 1
	put(b, side, V3(x * k, FIST + (up or 0), z) * grow(b), A(0, -0.15 * k, 0), V3(k, 0.1, 0.5), w, glide)
end
-- Точка ладони, где стоит игрок, и её нормаль. Место кисти даёт Kit.bone.
local PALM = V3(0.1, -2.4, -2.8) -- на ладони ближе к пальцам: у запястья мех

function Beast.chair(b: Kit.Body): CFrame -- седло на загривке: спину короля держит он сам, седок от его наклона отклоняется меньше
	local n = Kit.bone(b, "Neck")
	local x, y, z = n:ToEulerAnglesYXZ()
	return CF(n * (b.look.seat * b.s - b.homes.Neck)) * A(0, y, 0) * A(x - 0.47, 0, z)
end
function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за задние зубцы короны
	local list = b.look.grip
	local g = list[1]:Lerp(list[2], b.own.short or 0) * b.s
	return Kit.bone(b, "Head") * (V3(g.X * side, g.Y, g.Z) - b.homes.Head)
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 1.45)
	o.y = -0.05 + 0.1 * air
	o.swell, o.chest = 0.1 * air, o.chest + 0.025 * air
	o.x, o.roll = 0.28 * sin(t * 0.62), -0.022 * sin(t * 0.62)
	o.nose, o.look, o.tilt = 0.03 * sin(t * 1.45 - 0.7), 0.3 * sin(t * 0.47) + 0.12 * sin(t * 1.13), 0.03 * sin(t * 0.62 - 0.6)
	o.jaw = 0.05 + 0.05 * sin(t * 1.45 - 1)
	arm(o, "L", 0.02 + 0.04 * sin(t * 1.45 - 0.5), 0.05 + 0.03 * air, 0.3 + 0.05 * sin(t * 1.45 - 1))
	arm(o, "R", 0.02 + 0.04 * sin(t * 1.45 - 0.7), 0.05 + 0.03 * air, 0.3 + 0.05 * sin(t * 1.45 - 1.2))
	o.Beard, o.CapeL, o.CapeR = V3(0.04 * air, 0, 0.05 * sin(t * 0.9)), V3(0.03 * air, 0, 0), V3(0.03 * air, 0, 0)
end
-- Круг 13 с: разминает шею и плечи; косится вверх на седока и фыркает; бьёт кулаком в ладонь; притопывает.
local CYCLE, KNOCK = 13, { 7.35, 7.95, 8.5 }
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.t + 12.5) % CYCLE
	stand(o, 0.5, 0.25)
	breathe(o, i.t)
	local crack, peek, knock = hill(t, 0.6, 0.95, 2.3, 2.7), hill(t, 3.7, 4.1, 5.3, 5.8), hill(t, 6.7, 7.1, 8.8, 9.2)
	local lean = keys({ { 0.6, 0 }, { 1.1, 1 }, { 1.35, 1 }, { 1.85, -1 }, { 2.1, -1 }, { 2.7, 0 } }, t)
	o.look *= 1 - max(crack, peek, knock)
	o.tilt += 0.22 * lean
	o.nose += 0.08 * crack - 0.18 * knock + 0.2 * peek - 0.2 * hill(t, 4.75, 4.85, 4.9, 5.15)
	o.look += 0.5 * peek
	o.jaw += 0.3 * hill(t, 4.75, 4.85, 4.95, 5.2)
	o.ArmL1 += V3(0, 0, -0.16 * max(0, lean)) o.ArmR1 += V3(0, 0, 0.16 * max(0, -lean))
	o.roll += 0.03 * lean
	o.y -= 0.12 * knock
	if knock > 0 then
		fingers(o, "L", knock)
		for _, at in KNOCK do
			o.y -= 0.14 * hill(t, at - 0.03, at + 0.03, at + 0.05, at + 0.25)
			o.chest -= 0.05 * hill(t, at - 0.06, at, at + 0.04, at + 0.3)
		end
	end
	-- Притоп: вес на левую, правая дважды бьёт снег.
	local over = hill(t, 9.9, 10.3, 11.7, 12.1)
	o.x -= 0.55 * over
	o.roll += 0.06 * over
	for _, at in { 10.75, 11.45 } do
		local up = hill(t, at - 0.42, at - 0.14, at - 0.12, at)
		if up > 0.02 then
			local was = o.pitch
			dangle(o, "R", 5.1 - 1.5 * up, -0.2 - 0.9 * up, 0.25 * up)
			o.pitch = was
		end
		o.y -= 0.2 * hill(t, at - 0.02, at + 0.05, at + 0.07, at + 0.3)
	end
end
-- Удар: вниз под нагрузкой быстро, вверх медленно. at: доля круга, где ступила первая нога, вторая через половину.
local function thump(p: number, at: number): number
	local u = ((p - at) * 2) % 1
	return if u < 0.4 then ease(u / 0.4) else 1 - ease((u - 0.4) / 0.6)
end
-- Шаг: корпус валится над опорной ногой, таз идёт за шагом, плечи против таза, голова несёт корону ровно.
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	stand(o, 0.5, 0.24)
	o.y = 0.2 - 0.5 * thump(p, 0)
	o.x, o.roll = -0.75 * wave(p, 0.3), 0.1 * wave(p, 0.3)
	o.yaw, o.bend = -0.15 * wave(p, 0), 0.3 * wave(p, 0.03)
	o.pitch += 0.035 * wave(p, 0.12, 2)
	o.nose, o.tilt, o.look = -0.05 - 0.07 * thump(p, 0.1), -0.06 * wave(p, 0.36), -0.1 * wave(p, 0.03)
	o.jaw = 0.05 + 0.05 * thump(p, 0.1)
	local s = wave(p, 0.06)
	arm(o, "R", -0.02 + 0.42 * s, 0.08, 0.3 + 0.2 * wave(p, 0.12)) arm(o, "L", -0.02 - 0.42 * s, 0.08, 0.3 - 0.2 * wave(p, 0.12))
	o.Beard, o.CapeL, o.CapeR = V3(0.1 * wave(p, 0.2, 2), 0, 0.12 * wave(p, 0.4)), V3(-0.08 + 0.1 * wave(p, 0.35), 0, 0), V3(-0.08 - 0.1 * wave(p, 0.35), 0, 0)
	local _ = i
	o.L, o.R = V3(0.15, 0, -1.68), V3(0.15, 0, -1.68)
end
-- Бег: валится вперёд, каждый толчок отрывает тушу от снега, приземление продавливает колено. Руки тяжёлые, локти согнуты, догоняют.
function P.run(o: Kit.Pose, p: number, i: Kit.Info)
	stand(o, 0.3, 0.2)
	o.L += V3(0, 0, 1.25) o.R += V3(0, 0, 1.25)
	o.y = 0.12 + 0.55 * wave(p, 0.39, 2)
	o.x, o.roll = -0.4 * wave(p, 0.15), 0.1 * wave(p, 0.18)
	o.yaw, o.bend = -0.2 * wave(p, 0), 0.42 * wave(p, 0.03)
	o.pitch += 0.05 * wave(p, 0.2, 2)
	o.arch = 0.05 * wave(p, 0.17, 2)
	o.nose, o.tilt, o.look = 0.02 - 0.07 * wave(p, 0.24, 2), -0.07 * wave(p, 0.22), -0.12 * wave(p, 0.03)
	o.jaw = 0.22 + 0.1 * wave(p, 0.2, 2)
	-- Мах: вперёд до груди, вниз мимо бедра, назад за таз. Плечо ведёт, локоть и кисть догоняют; вверху и сзади не задерживается.
	for k, side in { "R", "L" } do
		local q = p - 0.03 + 0.5 * (k - 1)
		local s, e, h = wave(q, 0) + 0.12 * wave(q, 0, 3), wave(q, 0.07), wave(q, 0.16)
		arm(o, side, -0.33 + 0.66 * s, 0.17 - 0.07 * s, 0.78 + 0.5 * e)
		o["Arm" .. side .. "3"] += V3(0.3 * h, 0, 0)
	end
	o.Beard, o.CapeL, o.CapeR = V3(0.3 + 0.16 * wave(p, 0.3, 2), 0, 0.12 * wave(p, 0.4)), V3(-0.4 + 0.2 * wave(p, 0.4), 0, 0), V3(-0.4 - 0.2 * wave(p, 0.4), 0, 0)
	local _ = i
	o.L, o.R = V3(0.15, 0, -2.11), V3(0.15, 0, -2.11)
end
-- Прыжок: распрямился в толчке, в полёте поджал ноги и раскинул руки, к земле вынес стопы. own.dive: ныряет головой в снег, руки вперёд.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local dive = i.own.dive or 0
	o.dug = if i.own.dug then 1 else nil -- вылетает из-под снега, стопы ещё там
	stand(o, keys({ { 0, 0.55 }, { 0.35, 0.5 }, { 1, 0.38 } }, u), keys({ { 0, 0.34 }, { 0.5, 0.15 }, { 1, 0.15 } }, u))
	local low = keys({ { 0, 6.1 }, { 0.15, 5.9 }, { 0.5, 3.9 }, { 0.85, 5.2 }, { 1, 5.15 } }, u)
	local back = keys({ { 0, 1.2 }, { 0.15, 1.8 }, { 0.5, 0.3 }, { 0.85, -1.2 }, { 1, -1.1 } }, u)
	local roll = keys({ { 0, 0.9 }, { 0.2, 1 }, { 0.6, 0.5 }, { 1, -0.1 } }, u)
	dangle(o, "L", low, back, roll)
	dangle(o, "R", low + 0.35 * hill(u, 0.2, 0.45, 0.6, 0.9), back + 0.9 * hill(u, 0.2, 0.45, 0.6, 0.9), roll + 0.2 - 0.3 * ease((u - 0.6) / 0.35))
	local out = keys({ { 0, 0.1 }, { 0.45, 0.75 }, { 1, 0.3 } }, u)
	local swing = keys({ { 0, 0.5 }, { 0.2, 1.2 }, { 0.6, 0.7 }, { 1, 0.55 } }, u) * (1 - dive) + 2.5 * dive
	arm(o, "L", swing, out * (1 - dive), 0.55 * (1 - 0.7 * dive)) arm(o, "R", swing - 0.12, out * (1 - dive), 0.6 * (1 - 0.7 * dive))
	o.nose, o.jaw = 0.1 * hill(u, 0, 0.3, 0.5, 1), 0.3
	o.Beard, o.CapeL, o.CapeR = V3(0.35 - 0.6 * u, 0, 0), V3(-0.2 - 0.6 * u, 0, 0), V3(-0.2 - 0.6 * u, 0, 0)
end
-- Сел с прыжка на три точки: колени до упора, кулаки в снег (ставит act).
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	stand(o, 0.31, 0.11)
	breathe(o, i.t)
	o.y, o.nose, o.look = -1.05, 0.1, 0
	arm(o, "L", 0.45, 0.1, 0.5) arm(o, "R", 0.45, 0.1, 0.5)
end

---------------------------------------------------------------------------
-- Трюк, 4,8 с: вдохнул, барабанит в грудь и ревёт; кулаки над головой; удар в снег, кольцо снега, седока подбросило; поднимает ладонь, «дай пять».
---------------------------------------------------------------------------
local LONG = 4.8
local BEAT, RAISE, SLAM, UP, FIVE = { 0.45, 0.66, 0.86, 1.04, 1.21, 1.37, 1.53, 1.69 }, 1.8, 2.66, 3.1, 4.02
local function beat(t: number, side: number): number -- 1 кулак на груди, 0 отведён; side 0 левая, 1 правая
	local w = 0
	for n, at in BEAT do
		if n % 2 == side then
			w = max(w, hill(t, at - 0.12, at, at + 0.02, at + 0.17))
		end
	end
	return w
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = i.own.view or 1 -- с какого бока смотрит игрок: там и ладонь
	local tall = hill(t, 0, 0.34, 1.7, 1.95)
	local high = hill(t, RAISE - 0.05, 2.06, 2.08, SLAM) -- корпус валится раньше рук: замах хлещет от поясницы
	local down = hill(t, 1.93, SLAM + 0.04, UP, UP + 0.5)
	local five = hill(t, UP + 0.35, FIVE - 0.2, 4.34, LONG)
	stand(o, 0.5 + 0.12 * tall + 0.16 * high - 0.38 * down, 0.25 + 0.1 * tall + 0.16 * high - 0.3 * down)
	breathe(o, i.t)
	local calm = 1 - max(tall, high, down, five)
	o.look, o.x, o.roll = o.look * calm, o.x * calm, o.roll * calm
	o.swell += 0.28 * hill(t, 0, 0.34, 0.5, 1.7)
	o.y += -0.35 * hill(t, 0, 0.12, 0.14, 0.34) + 0.45 * tall + 0.7 * high - 1 * down
	local l, r = beat(t, 1), beat(t, 0)
	o.bend = 0.07 * (l - r)
	o.chest -= 0.04 * (l + r)
	-- Ревёт: голова запрокинута, челюсть дрожит.
	local roar = hill(t, 0.3, 0.5, 1.7, 1.95)
	o.nose += 0.32 * roar + 0.15 * high - 0.1 * down + 0.16 * five
	o.tilt += 0.07 * roar * sin(t * 9)
	o.jaw += (0.42 + 0.05 * sin(t * 47)) * roar + 0.35 * hill(t, 2.4, SLAM, SLAM + 0.15, UP)
	o.look += 0.5 * five * -way
	arm(o, "L", 0.3 * tall, 0.3 * tall, 0.3 + 0.9 * tall) arm(o, "R", 0.3 * tall, 0.3 * tall, 0.3 + 0.9 * tall)
	o.Beard += V3(0.3 * down, 0, 0)
	local jolt = hill(t, SLAM, SLAM + 0.05, SLAM + 0.1, SLAM + 0.4)
	o.CapeL += V3(-0.9 * jolt, 0, 0) o.CapeR += V3(-0.9 * jolt, 0, 0)
	fingers(o, if way > 0 then "R" else "L", five)
end
Beast.trick = { long = LONG, sound = 0.3 / LONG, event = "big" }

-- Руки, которым нужно точное место. Поза уже посчитана, кости ещё не поставлены.
local function act(one: any)
	local b = one.body
	local G = grow(b)
	local base = b.chest
	local own = b.own
	local function still(name: string): number
		return ease(b.w[name] or 0)
	end
	-- Кулак в ладонь.
	local t = (b.t + 12.5) % CYCLE
	local w = still("idle") * hill(t, 6.7, 7.15, 8.75, 9.2)
	if w > 0 then
		local far = 1
		for _, at in KNOCK do
			far = min(far, 1 - hill(t, at - 0.2, at, at + 0.06, at + 0.34))
		end
		local spot = (base * CF(V3(-1.1, -2.6, -2.6) * G) * A(-0.75, 0, 0)).Position + V3(0, 0, -0.5 * G)
		put(b, "L", spot + V3(-0.35 * G, 0, 0), palmTo(V3(0.25, 0.9, -0.4), V3(1, 0, 0.1)), V3(-1, -0.5, 0.3), w)
		put(b, "R", spot + V3(1.9 + 1.5 * far, 0.15 + 0.5 * far, 0.1) * G, palmTo(V3(-1, 0.05, -0.1), V3(0, -1, 0)), V3(1, -0.3, 0.5), w)
	end
	local land = still("land") * hill(one.landed, -0.05, 0.05, 0.2, 0.4)
	fist(b, "L", 2.9, -3.3, land) fist(b, "R", 2.9, -3.3, land)
	w = still("trick")
	if w > 0 and own.trick then -- трюк оборвали: руки гаснут вместе с позой
		t = own.trick * LONG
		local way = own.view or 1
		for k, side in { "L", "R" } do
			local x = if k == 1 then -1 else 1
			-- По груди: кулак костяшками к середине, отмах наружу.
			local on = hill(t, 0.12, 0.36, 1.74, 1.98)
			local hit = beat(t, k % 2)
			local touch = base * (V3(2.3 * x, -1.9, -4) * b.s) + V3(0.7 * x, 0.35, -2.1) * G * (1 - hit)
			local face = palmTo(V3(-x, 0.35, 0), V3(0, 0, 1)):Lerp(palmTo(V3(-x, 0.9, -0.5), V3(-0.5 * x, 0, 1)), 1 - hit)
			put(b, side, touch - face * (V3(0, -2.4, -1.8) * b.s), face, V3(x, -0.35, 0.35), on * w)
			-- Над головой и вниз.
			local lift = hill(t, RAISE, 2.06, UP + 0.05, UP + 0.45)
			if lift > 0 then
				local u = ease((t - 2.07) / (SLAM - 2.07))
				local top, low = V3(3.1 * x, 14, 0.4) * G, V3(1.75 * x, FIST, -5) * G
				local at = top:Lerp(low, u) + V3(0.5 * x, 0, -2.6) * G * sin(pi * u)
				put(b, side, at, palmTo(V3(-0.25 * x, 1, 0), V3(0, 0, -1)):Lerp(A(0, -0.1 * x, 0), u), V3(x, 0.2, 0.6), lift * w)
			end
		end
		local five = hill(t, UP + 0.3, FIVE - 0.14, 4.34, LONG - 0.05)
		local give = hill(t, FIVE - 0.02, FIVE + 0.06, FIVE + 0.1, FIVE + 0.35)
		put(b, if way > 0 then "R" else "L", Beast.five(one, way) + V3((0.72 + 0.1 * give) * way, -1.15, 0) * G, palmTo(V3(0.15 * way, 1, 0), V3(-way, 0, 0)), V3(way, -0.6, 0.3), five * w)
	end
end
function Beast.five(one: any, way: number): Vector3 -- где встречаются ладони: сбоку и чуть выше плеча седока
	local q = Kit.seat(one.body)
	local k = one.doll.k
	return q.Position + V3((1 + 2 * k) * way, 3.15 * k, -0.35)
end
local function busy(one: any) -- руки доигрывают начатое: и в седле, и на сходе
	local own = one.body.own
	if own.board and own.board < 2.45 then -- игрок уже едет, король ещё опускает руку
		own.board += one.body.dt
		own.serve(one, 1)
	end
	act(one)
end
local function high(one: any): number -- таз над мехом загривка: под ним лежат бёдра, прямая нога R6 ложится ниже
	return if one.doll.d.knees then 0.6 else 1.15
end
local function perch(one: any): Stance.Spec
	local s = Saddle.sit(one)
	s.hip += V3(0, high(one) / one.doll.k, 0)
	s.back -= V3(0.9 * max(0, one.doll.k - 1), 0, 0) -- высокий сидит прямее: перед лицом корона
	s.lt, s.rt = V3(0.6, s.lt.Y, -0.8), V3(0.6, s.rt.Y, -0.8)
	return s
end
function Beast.sit(one: any): Stance.Spec
	busy(one)
	return perch(one)
end

local SNOW, SHADE = Color3.fromHex("F6FBFF"), Color3.fromHex("BBD6F0")
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.9, life = 0.7, speed = 19, spread = 34, gravity = 62 }
local WALL: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3, life = 0.9, speed = 20, smoke = true, spread = 24, gravity = 30 }
local RINGS = 18
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame = b.own, one.at
	local G = grow(b)
	local way = own.view or 1
	if u < 0.03 then
		own.lit = 0
	end
	local n = 0
	for k, at in BEAT do
		n = if t >= at then k else n
	end
	n = if t >= FIVE then 12 elseif t >= SLAM + 0.12 then 11 elseif t >= SLAM then 10 else n
	if n > own.lit then
		own.lit = n
		if n < 9 then
			tools.hear(base.Position, "step", 0.55, 0.7)
			Kit.hit(b, 0.5)
		elseif n == 10 then
			Kit.hit(b, 9 * b.s)
			tools.hear(base.Position, "land", 0.55, 1)
			tools.hear(base.Position, "snow_out", 0.75, 0.9)
			for k = 0, 11 do
				local out = base * CF(0, 0.3, -4.4 * G) * A(0, k * TAU / 12, 0) * CF(0, 0, -2.6 * G) * A(-0.7, 0, 0)
				Fx.burst(out, 5, WALL)
				Fx.burst(out, 5, KICK)
			end
		elseif n == 12 then
			tools.hear(base.Position, "step", 1.7, 0.8)
		end
	end
	-- Кольцо снега бежит от кулаков: вал поднимается, уходит наружу и опадает.
	local w = (t - SLAM) / 0.75
	for k = 1, RINGS do
		local key = "ring" .. k
		if w > 0 and w < 1 then
			local a, r = k * TAU / RINGS, 0.55 + 0.85 * ((k * 0.37) % 1)
			local far = (2.5 + 7.5 * (1 - (1 - w) ^ 2)) * G
			local high = 2.6 * G * r * sin(pi * min(1, w * 1.15) ^ 0.7)
			tools.lump(one, key, V3(far * TAU / RINGS * (1.6 + 0.5 * r), max(0.1, high), (2.2 + 1.6 * w) * G), base * CF(0, 0, -4.4 * G) * A(0, a, 0) * CF(0, -0.06 * high, -far - 0.5 * r) * A(0.35, 0.25 * (r - 1), 0), SNOW:Lerp(SHADE, 0.1 + 0.3 * ((k * 0.61) % 1)))
		else
			tools.bare(one, key)
		end
	end
	if w > 0 and w < 0.8 then -- с гребня летит пыль
		local a = (own.dust or 0) * 2.4
		own.dust = (own.dust or 0) + 1
		Fx.burst(base * CF(0, 1, -4.4 * G) * A(0, a, 0) * CF(0, 0, (-2.5 - 7.5 * (1 - (1 - w) ^ 2)) * G) * A(0.5, 0, 0), 2, WALL)
	end
	-- Седок: бьёт себя в грудь вместе с ним и кричит; увидел кулаки над собой, вцепился; подбросило, машет руками; плюхнулся; хлопает по огромной ладони.
	local copy = hill(t, 0.5, 0.72, 1.62, 1.82)
	local grab = hill(t, 1.8, 2, SLAM, SLAM + 0.1)
	local fly = hill(t, SLAM + 0.02, SLAM + 0.26, SLAM + 0.3, SLAM + 0.66)
	local slump = hill(t, SLAM + 0.62, SLAM + 0.72, SLAM + 0.76, SLAM + 1.05)
	local five = hill(t, UP + 0.42, FIVE - 0.14, FIVE + 0.14, FIVE + 0.48)
	local slap = hill(t, FIVE - 0.34, FIVE - 0.2, FIVE - 0.18, FIVE - 0.07) -- кисть догоняет с опозданием в три кадра
	local glad = hill(t, FIVE + 0.02, FIVE + 0.2, LONG - 0.35, LONG - 0.05)
	local l, r = beat(t - 0.05, 1), beat(t - 0.05, 0)
	s.back += V3(-0.2 * copy + 0.3 * grab - 0.18 * fly + 0.5 * slump - 0.1 * glad, 0.2 * copy * (r - l) - 0.45 * five * way, 0.12 * five * way)
	s.look += V3(-0.5 * five * way + 0.2 * fly * sin(t * 9), 0.3 * copy + 0.5 * hill(t, 1.85, 2.05, 2.15, 2.35) - 0.35 * fly - 0.2 * slump, 0)
	local kick = sin(t * 24)
	s.lf += V3(0.35 * fly, (0.5 + 0.2 * kick) * fly, 0.25 * fly * kick) s.rf += V3(0.35 * fly, (0.6 - 0.2 * kick) * fly, -0.25 * fly * kick)
	hands.lh, hands.rh = { free = max(copy, fly) }, { free = max(copy, fly) }
	local function drum(h: Vector3, on: number): Vector3
		return h:Lerp(V3(0.35, -0.35, -1.15):Lerp(V3(-0.45, -0.5, -0.62), on), copy)
	end
	s.lh, s.rh = drum(s.lh, l), drum(s.rh, r)
	s.lh, s.rh = s.lh:Lerp(V3(0.9, 1.15 + 0.35 * kick, -0.2), fly), s.rh:Lerp(V3(0.9, 1.25 - 0.35 * kick, -0.2), fly)
	if five > 0 then -- замахнулся назад и хлопнул
		local at = Beast.five(one, way) + V3(0.1 * hill(t, FIVE - 0.02, FIVE + 0.06, FIVE + 0.1, FIVE + 0.35) * way, 0, 0)
		hands[if way > 0 then "rh" else "lh"] = { p = at + V3(-1.1 * way, 0.2, 0.7) * slap, n = V3(-way, 0, 0), on = five }
	end
	Saddle.rest(one, s, high(one) + 2.3 * fly)
end

---------------------------------------------------------------------------
-- Мир отвечает на вес
---------------------------------------------------------------------------
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(at + V3(0, 0.2, 0), 0.45 + 0.7 * fast)
	if fast > 0.3 then
		Fx.burst(CF(at + V3(0, 0.3, 0)) * (b.base :: CFrame).Rotation * A(0.6, 0, 0), 4 + math.floor(8 * fast), KICK)
	end
	tools.hear(at, "land", 0.62, 0.12 + 0.28 * fast)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame, G = one.at, grow(one)
	for k = 0, 7 do
		Fx.burst(base * CF(0, 0.3, -G) * A(0, k * TAU / 8, 0) * CF(0, 0, -2 * G) * A(-0.8, 0, 0), 2 + math.floor(4 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 1.2 + power)
end

---------------------------------------------------------------------------
-- Посадка: с ладони на загривок
---------------------------------------------------------------------------
local STAND = V3(-4.6, 0, -9.9) -- где стоит игрок, в осях короля
local TURN = pi + 0.35 -- и куда смотрит: на короля
function Beast.berth(one: any): CFrame
	return (CF(STAND * grow(one)) * A(0, TURN, 0)):Inverse()
end
-- Пришёл: тяжёлыми шагами от своего места; вызван издалека: сугроб вспухает, король выпрыгивает из него.
local DIG, LEAP = 0.42, 0.5
local KNEEL = 0.42
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	if one.hits.dig then
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1.3)
		local j = (t - DIG) / LEAP
		if j > 0 and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			b.own.dug = true
			base *= CF(0, -11.5 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 3 * grow(one) * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
		elseif not one.hits.down then
			one.hits.down, b.own.dug = true, nil
			Kit.hit(b, 11 * b.s)
			tools.puff(base.Position, 1.6)
			tools.hear(base.Position, "land", 0.6, 0.9)
		end
	end
	if left < KNEEL and want == nil then
		b.own.board = 0
		want, swift = "board", KNEEL
	end
	return base, want, swift
end
-- own.board: 0 наклонился, правый кулак в снег, левая ладонь лежит перед игроком; поднялся; ладонь выше плеча; наклонил её, проводил взглядом.
local LIFT, HIGH, TIP, SAT = 0.36, 1.18, 1.28, 1.72
local function carry(b: any): (Vector3, CFrame) -- запястье левой и её поворот
	local t = b.own.board or 0
	local at = keys({ { LIFT, V3(-3.3, 0.35, -4.7) }, { 0.64, V3(-5.3, 4, -4.9) }, { 0.92, V3(-5.3, 8, -3.2) }, { HIGH, V3(-3.5, 10.9, -1) }, { SAT - 0.3, V3(-3, 11.1, -0.9) }, { SAT, V3(-5.59, 11.31, -0.90) }, { 2.08, V3(-5.00, 8.99, -1.84) } }, t)
	local turn = keys({ { LIFT, 0.45 }, { 0.92, 1 }, { HIGH, 1.5 }, { 2, 1.5 } }, t)
	local tip = hill(t, HIGH, TIP + 0.15, SAT + 0.05, 2.08) -- наклоняет к шее
	return at * grow(b), palmTo(V3(-sin(turn), 0.42 * tip, -cos(turn)), V3(0.42 * tip, 1, 0))
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.own.board or 0
	local low = 1 - ease((t - LIFT + 0.06) / 0.5)
	local load = hill(t, 0.1, 0.24, 0.3, 0.46) -- на ладонь встали: просел
	local sag = hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.42)
	stand(o, 0.5 - 0.3 * low - 0.05 * sag, 0.25 - 0.2 * low)
	breathe(o, i.t)
	local up = hill(t, LIFT, 0.85, 1.6, 2.1)
	o.x, o.roll = 0.35 * up, 0.07 * up - 0.03 * low
	o.y += -1.75 * low - 0.22 * load - 0.3 * sag + 0.15 * hill(t, 0.76, HIGH, HIGH, 1.5)
	o.look = keys({ { 0, 0.42 }, { 0.5, 0.5 }, { 1.1, 0.35 }, { 1.42, -0.3 }, { SAT, -0.1 }, { 2, 0 } }, t) -- проводил взглядом и отвёл голову: рядом проходит нога
	o.nose = keys({ { 0, -0.12 }, { 0.5, 0 }, { 1.1, 0.15 }, { 1.42, -0.22 }, { SAT, -0.05 }, { 2, 0 } }, t) - 0.12 * sag
	o.tilt = -0.1 * up
	o.jaw = 0.05 + 0.2 * sag
	arm(o, "L", 0.2, 0.1, 0.5) arm(o, "R", 0.25 * low, 0.05, 0.3 + 0.2 * low)
	fingers(o, "L", hill(t, -1, -0.5, SAT + 0.05, 2))
end
-- Руки короля на посадке: w насколько уже держит.
local function serve(one: any, w: number)
	local b = one.body
	local t = b.own.board or 0
	local at, turn = carry(b)
	put(b, "L", at, turn, V3(-1, -0.45, 0.35), w * (1 - ease((t - SAT - 0.10) / 0.47)))
	fist(b, "R", 3.1, -3.4, w * (1 - ease((t - LIFT - 0.02) / 0.24)))
end
Beast.board = { long = 1.88, root = 0.5, view = 1.5, free = 1.68, sat = SAT, weight = 4, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.serve = t, serve
	return if t < 2.05 then "board" else nil, if t < 2.05 then KNEEL else 0.35
end }
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	serve(one, ease((KNEEL - left) / (KNEEL - 0.06)))
	local s, how = Saddle.call(one, t, left + 0.3, at)
	how.reach = 0
	return s, how
end
local function palmAt(b: any): CFrame -- место на ладони и куда она повёрнута
	return Kit.bone(b, "ArmL3") * CF(PALM * b.s)
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	serve(one, 1)
	local b, k = one.body, one.doll.k
	local ride, stood = perch(one), STAND * grow(one)
	local p = palmAt(b).Position
	local yaw = keys({ { 0, TURN - TAU }, { 0.34, TURN - TAU + 0.1 }, { 0.88, -1.75 }, { HIGH, -0.9 }, { 1.55, 0 } }, t)
	local face = A(0, yaw, 0)
	-- Шагнул правой, встал левой; колени берут подъём; наверху подсел, перенёс правую через шею и съехал с ладони.
	local r1, l1 = ease((t + 0.02) / 0.24), ease((t - 0.13) / 0.24)
	local on = ease((t - 0.06) / 0.3)
	local push = hill(t, LIFT - 0.02, LIFT + 0.14, 0.62, 0.9) + 0.45 * hill(t, 0.06, 0.16, 0.2, 0.34)
	local go = ease((t - TIP + 0.06) / (SAT - TIP + 0.02))
	local s = Stance.of({}) :: Stance.Spec
	local function foot(side: number, u: number): Vector3
		local from = stood + A(0, TURN, 0) * V3(0.5 * k * side, 0, if side < 0 then 0.65 * k else -0.2 * k) -- подошёл шагом: левая ещё сзади
		local to = from:Lerp(p + face * V3(0.34 * k * side, 0, 0.08 * side), ease((u - 0.30) / 0.7))
		return V3(to.X, from.Y + (p.Y - from.Y) * ease(u / 0.41) + 1.06 * k * sin(pi * u ^ 0.7), to.Z) -- сперва вверх, потом над когтями
	end
	local rf, lf = foot(1, r1), foot(-1, l1)
	local hip = stood:Lerp(V3(p.X, 0, p.Z), ease((t - 0.13) / 0.28)) + V3(0, p.Y * ease((t - 0.04) / 0.24) + 0.47 * k * hill(t, 0.08, 0.2, 0.22, 0.38) - 0.55 * k * push - 0.1 * on, 0) + face * V3(0, 0, 0.12 * push)
	s.hip, s.lf, s.rf = hip / k, V3(-lf.X, lf.Y, lf.Z) / k, rf / k
	s.lean = V3(0.16 * hill(t, 0, 0.12, 0.2, 0.36) + 0.1 * push, yaw, 0)
	s.back = V3(0.12 + 0.28 * push, 0, 0.1 * sin(t * 11) * hill(t, 0.3, 0.45, 0.8, 1.1))
	s.look = V3(yaw + 0.25, 0.25 * hill(t, 0, 0.15, 0.3, 0.6) - 0.15 * push, 0)
	s.lt, s.rt = V3(yaw + 0.15, 0, 0), V3(-yaw + 0.15, 0, 0)
	local wag = 0.16 * sin(t * 13)
	s.lh, s.rh = V3(0.75, -0.9 + wag, -0.3), V3(1.1, -0.45 - wag, -0.55) -- левая ближе к телу: рядом голова короля
	local o: any = { step = true }
	if go > 0 then
		local over = hill(go, 0, 0.3, 0.45, 1)
		local r = table.clone(ride)
		r.rf += V3(0.1, 2.5, 1.7) * hill(go, 0, 0.35, 0.5, 0.95) / k
		r.lf += V3(0, 2, 0) * hill(go, 0, 0.3, 0.45, 0.9) / k
		r.hip += V3(0, 1.1 * over, 0) / k
		r.lh, r.rh = V3(0.7, 0.9, -0.4), V3(0.9, 0.1, -0.9)
		s = Stance.mix(s, r, go)
		s.back += V3(0.2 * over, 0, 0.14 * over)
	end
	if t >= SAT then
		s = ride
		local slump = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.12, SAT + 0.38)
		s.back += V3(0.34 * slump, 0, 0)
		s.look += V3(0, -0.15 * slump, 0)
	end
	-- Правая рука по пути держится за рог, потом обе за корону.
	local horn = hill(t, 0.66, 0.84, TIP, TIP + 0.16)
	local crown = ease((t - SAT + 0.2) / 0.22)
	if crown > 0 then
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = crown }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = crown }
	elseif horn > 0 then
		o.rh = { at = Kit.bone(b, "Head") * ((V3(-5.2, 15.6, -6.2) - b.homes.Head / b.s) * b.s), n = V3(0, 1, 0), w = horn }
	end
	if t > 0.06 and not one.hits.step then
		one.hits.step = true
		tools.hear(one.goal.Position, "step", 1.3, 0.3)
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: рука горкой
---------------------------------------------------------------------------
local QUICK = 1.3 / 1.13 -- запись на 1,3 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.ramp or 0) * QUICK
	local down = ease(t / 0.42) * (1 - 0.75 * ease((t - 0.72) / 0.45))
	local side = i.own.side or -1
	local sag = hill(t, 0.3, 0.42, 0.46, 0.75)
	stand(o, 0.5 - 0.22 * down, 0.25 - 0.1 * down)
	breathe(o, i.t)
	o.y += -2.1 * down - 0.2 * sag
	o.x, o.roll = 0.5 * side * down, 0.16 * side * down
	o.look, o.nose, o.tilt = side * 0.45 * (1 - 2 * ease((t - 0.45) / 0.3)), 0.02 - 0.24 * hill(t, 0, 0.08, 0.24, 0.42), 0.08 * side * down
	arm(o, "L", 0.2, 0.2, 0.3) arm(o, "R", 0.2, 0.2, 0.3)
end
Beast.leave = { long = 1.13, off = 0.42, feet = 0.76, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.26
end }
local AWAY, NEAR = 7.7, -2.6
function Beast.spot(one: any): CFrame
	local G = grow(one)
	return CF(one.side * min(AWAY * G, (one.free or 99) - 1), 0, NEAR * G) * A(0, -one.side * 1.25, 0)
end
-- Место на руке-горке: u от 0 (плечо) до 1 (кулак), сверху на мехе.
local function chute(b: any, side: string, u: number): Vector3
	local p1, p2, p3 = Kit.bone(b, "Arm" .. side .. "1").Position, Kit.bone(b, "Arm" .. side .. "2").Position, Kit.bone(b, "Arm" .. side .. "3").Position
	local p = if u < 0.5 then p1:Lerp(p2, u * 2) else p2:Lerp(p3, u * 2 - 1)
	return p + V3(1.15 * (if side == "L" then -1 else 1), 1.75 - 0.4 * u, -0.95) * grow(b)
end
-- Кулаки на снегу: рука-горка отходит от игрока к бедру, вторая отпускает. Начинает сход, доводит прощание: ручкой сход обрывают раньше.
local function prop(b: any, side: string, t: number)
	local on, free = ease(t / 0.32), ease((t - 0.72) / 0.42)
	fist(b, side, 5.40 - 2.2 * free, -2.57 + 0.8 * free, on * (1 - ease((t - 0.95) / 0.3)), 1.3 * sin(pi * free), true)
	fist(b, if side == "L" then "R" else "L", 3.2, -2.9, on * (1 - ease((t - 0.9) / 0.35)), 0, true)
	b.own.prop, b.own.arm = t, side
end
function Beast.plant(b: any)
	if b.own.bid and (b.own.prop or 9) < 1.3 then
		prop(b, b.own.arm, b.own.prop + b.dt * QUICK)
	end
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k = one.body, one.doll.k
	local side = if one.side < 0 then "L" else "R"
	busy(one)
	prop(b, side, t) -- игрок спрыгнул: кулак идёт от него, к своему бедру
	local ride = perch(one)
	local function at(u: number): Vector3 -- всё считается для левого бока
		local p = chute(b, side, u)
		return V3(-abs(p.X), p.Y, p.Z)
	end
	local stand = one.doll.d.stand
	local low = one.low
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function sitAt(p: Vector3): Vector3 -- таз лежит на мехе
		return V3(p.X, p.Y + low - stand, p.Z) / k
	end
	local yaw = 1.25
	local G, R = grow(one), one.look.height / TALL -- ключи сняты при росте TALL
	local X, Z = -min(AWAY * G, (one.free or 99) - 1), NEAR * G
	local y = ride.hip.Y * k
	local function over(x: number, up: number, z: number): Vector3 -- от шеи через плечо
		return V3(x * R, y + up * R, z * R) / k
	end
	local a, c, d = at(0.15) + V3(0.30, 1.16, -1.86) * R, at(0.45) + V3(-0.47, -0.08, -1.93) * R, at(0.8) + V3(-0.72, 0.55, 0.00) * R -- мимо ледяного шипа на плече, перед ним
	local T1, T2, T3, T4, T5 = 0.12, 0.23, 0.40, 0.55, 0.65
	local S: any = {
		hip = { { 0, ride.hip }, { 0.05, ride.hip + V3(0, -0.05, 0) }, { T1, over(-0.64, 0.72, -1.36) }, { T2, over(-2.74, 1.47, -3.64) }, { T3, sitAt(a) }, { T4, sitAt(c) }, { T5, sitAt(d) }, { 0.77, v(V3(d.X * 0.35 + X * 0.65, (d.Y - stand) * 0.37, Z + 0.1)) }, { 0.87, v(V3(X + 0.3, 0, Z)) }, { 0.93, v(V3(X, -0.6, Z)) }, { 1.01, v(V3(X, -0.78, Z)) }, { 1.3, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.14, V3(0.1, 0.35, 0) }, { 0.3, V3(-0.15, 1, 0) }, { 0.54, V3(-0.32, yaw, 0) }, { 0.7, V3(0, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.3, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.14, V3(0.2, 0, 0) }, { 0.4, V3(0.15, 0, 0) }, { 0.66, V3(0.1, 0, 0) }, { 0.97, V3(0.4, 0, 0) }, { 1.3, Vector3.zero } },
		look = { { 0, ride.look }, { 0.16, V3(0.9, -0.35, 0) }, { 0.5, V3(yaw, -0.45, 0) }, { 0.95, V3(yaw, -0.25, 0) }, { 1.3, V3(yaw, 0.05, 0) } },
		rf = { { 0, ride.rf }, { 0.07, over(2.00, 1.56, -0.40) }, { T1, over(0.24, 2.47, -1.28) }, { T2 - 0.01, over(-5.10, 2.03, -4.12) }, { T3, v(a + V3(-1.3, -0.45, -0.75)) }, { T4, v(c + V3(-1.35, -0.75, -0.6)) }, { T5, v(d + V3(-1.4, -0.95, -0.5)) }, { 0.77, v(V3(d.X * 0.35 + X * 0.65 - 0.9, max(0.5, (d.Y - 1.4) * 0.45), Z - 0.5)) }, { 0.86, v(V3(X - 0.2, 0, Z - 0.45)), hold = true }, { 1.3, v(V3(X - 0.1, 0, Z - 0.42)) } },
		lf = { { 0, ride.lf }, { 0.09, over(2.80, 0.73, -0.71) }, { T1 + 0.02, over(2.36, 1.83, -1.80) }, { T2 + 0.01, over(5.84, 2.85, -5.00) }, { T3, v(V3(-a.X + 1.2, a.Y - 0.6, a.Z + 0.3)) }, { T4, v(V3(-c.X + 1.25, c.Y - 0.9, c.Z + 0.35)) }, { T5, v(V3(-d.X + 1.2, d.Y - 1, d.Z + 0.35)) }, { 0.77, v(V3(-d.X * 0.35 - X * 0.65 + 0.7, max(0.6, (d.Y - 1.3) * 0.45), Z + 0.5)) }, { 0.86, v(V3(-X + 0.1, 0, Z + 0.45)), hold = true }, { 1.3, v(V3(-X, 0, Z + 0.42)) } },
		lt = { { 0, ride.lt }, { 0.5, V3(yaw, 0.1, 0) }, { 1.3, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.5, V3(-yaw, 0.1, 0) }, { 1.3, V3(-yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.1, V3(1.1, 0.93, 0.56) }, { 0.3, V3(0.98, 1.06, -0.3) }, { 0.54, V3(0.6, 1.4, -0.1) }, { 0.72, V3(0.50, 1.2, -0.2) }, { 0.98, V3(0.7, -0.9, -0.6) }, { 1.3, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.1, V3(1.1, 0.5, 0.5) }, { 0.3, V3(1, 0.7, -0.4) }, { 0.54, V3(0.7, 1.3, -0.3) }, { 0.72, V3(0.9, 1, -0.3) }, { 0.98, V3(0.7, -0.9, -0.6) }, { 1.3, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease(t / 0.08) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease(t / 0.08) }
	return s, o
end

---------------------------------------------------------------------------
-- Уходит: поднял кулак, кивнул, развернулся, разбежался и нырнул в снег руками вперёд.
---------------------------------------------------------------------------
function P.salute(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.own.bid or 0
	local on, nod = hill(t, 0.08, 0.5, 0.88, 1.25), hill(t, 0.5, 0.66, 0.74, 1)
	stand(o, 0.5 + 0.06 * on, 0.25 + 0.04 * on)
	breathe(o, i.t)
	o.look, o.tilt, o.nose = 0, 0.08 * on, 0.1 * on - 0.32 * nod
	o.y += 0.15 * on - 0.2 * nod
	o.x, o.roll = -0.3 * on, 0.04 * on
	arm(o, "R", 2.05 * on + 0.16 * nod, 0.05 + 0.4 * on, 0.3 + 1.1 * on - 0.35 * nod)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	local G = grow(b)
	own.bid = t
	if t > 0.46 and not s.knock then
		s.knock = true
		tools.hear(s.at.Position, "step", 0.55, 0.5)
	end
	local go = t - 1.12
	if go <= 0 then
		return s.at, "salute", 0.22, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.2 else 0.75), s.v + 30 * dt)
	local curve = clamp(s.turn * 6, -4.2, 4.2) * min(1, go / 0.2) * dt
	s.turn -= curve
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
	local dive = clamp((go - 1.3) / 0.62, 0, 1)
	if dive <= 0 then
		return s.at, nil, 0.25, false
	end
	own.leap, own.dive = 0.1 + 0.5 * dive, ease(dive / 0.35)
	if dive > 0.52 and not s.dug then
		s.dug = true
		tools.blast((s.at * CF(0, 0, -4 * G)).Position)
		tools.puff((s.at * CF(0, 0, -4 * G)).Position, 2)
	end
	return s.at * CF(0, (3.4 * sin(pi * min(1, dive * 1.5)) - 17 * max(0, dive - 0.45) ^ 1.3 * 2) * G, 0) * A(-1.5 * ease((dive - 0.12) / 0.5), 0, 0), "air", 0.12, dive >= 1
end

return Beast :: Kit.Look
