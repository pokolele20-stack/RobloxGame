--!strict
-- Спящий король йети: сидит в пещере, как старый медведь, спит, хихикает, приоткрывает глаз, чихает, сгребает игрока вместо игрушки и хохочет.
-- Каждая поза считается от секунды и от смеха, памяти между кадрами нет: у всех на экране одно и то же. Все длины в мерках лепки (Rules.K), оси места.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Doze"))
local Kit = require(script.Parent.IntroKit)
local Rig = require(script.Parent.Rig)

local Yeti = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, max, exp, clamp = math.sin, math.pi, math.abs, math.max, math.exp, math.clamp
local palm, ease = Kit.palm, Kit.ease
type Pose = Kit.Pose
local SIDES: { [string]: number } = { L = -1, R = 1 }

-- Спина у стены, подошвы к гостям, подбородок на груди, в охапке игрушка.
Yeti.SIT = {
	p = V3(0, -5, 2.2), r = V3(0.72, 0, 0), chest = V3(-0.12, 0, 0), neck = V3(-0.5, 0, 0.05), head = V3(-0.42, 0.1, 0.14), jaw = 0.1,
	HL = palm(V3(-2.3, 3.3, -5.9), V3(0.3, -0.1, 1), V3(1, -0.1, -0.2)), HR = palm(V3(2.5, 2.4, -6), V3(-0.3, -0.1, 1), V3(-1, -0.1, -0.2)), gL = { 0.55, 0.6, 0.6, 0.55, 0.7 }, gR = { 0.5, 0.6, 0.65, 0.6, 0.7 }, eL = V3(-1, -0.1, 0.3), eR = V3(1, -0.2, 0.3),
	FL = Rules.FOOT.L * A(1.45, 0, 0), FR = Rules.FOOT.R * A(1.45, 0, 0), knee = 1.6, lid = { 1, 1 }, brow = { -0.5, -0.5 }, beard = V3(0.3, 0, 0), cape = V3(0, 0, 0),
} :: Pose
local SIT = Yeti.SIT

-- Ноги у него короткие: сидя он вытягивает их из шерсти. Стопа встаёт ровно туда, куда поставили, колено приподнято.
function Yeti.put(rig: Rig.Rig, stand: CFrame, p: Pose)
	local legs = table.clone(p)
	legs.FL, legs.FR = nil, nil
	Kit.yeti(rig, stand, legs)
	local K = rig.scale
	local nodes, index = rig.nodes :: any, rig.index
	local function again()
		rig:place(rig.root :: CFrame)
	end
	for side, x in SIDES do
		local want: CFrame = p["F" .. side]
		local goal = stand * CF(want.Position * K) * want.Rotation
		local names = { "Leg" .. side .. "1", "Leg" .. side .. "2", "Leg" .. side .. "3" }
		local hip = rig:node(names[1]).Position
		local knee = hip:Lerp(goal.Position, 0.5) + stand:VectorToWorldSpace(V3(0.7 * x, p.knee, 0)) * K
		local function aim(i: number, from: Vector3, to: Vector3) -- кость смотрит вдоль ноги
			local node = nodes[index[names[i]]]
			local now = rig:node(names[i])
			local a, b = now:VectorToWorldSpace(nodes[index[names[i + 1]]].home - node.home).Unit, (to - from).Unit
			local axis = a:Cross(b)
			local spin = if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(a:Dot(b), -1, 1))) else CFrame.identity
			node.rot = now:Inverse() * (CF(from) * spin * now.Rotation)
			again()
		end
		aim(1, hip, knee)
		aim(2, knee, goal.Position)
		nodes[index[names[3]]].rot = rig:node(names[3]):Inverse() * goal
		again()
	end
end

---------------------------------------------------------------------------
-- Кривые
---------------------------------------------------------------------------
local function bell(t: number, a: number, b: number, c: number, d: number): number -- растёт от a до b, стоит, гаснет от c до d
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
local function snap(t: number, a: number, k: number): number -- удар: сразу вверх, дальше тает
	return if t < a then 0 else ease((t - a) / 0.07) * exp(-(t - a) * k)
end
Yeti.bell = bell
local function mirror(p: Pose): Pose -- левое стало правым
	local out: Pose = {}
	local function flip(c: CFrame): CFrame
		local x, y, z, a, b, c1, d, e, f, g, h, i = c:GetComponents()
		return CFrame.new(-x, y, z, a, -b, -c1, -d, e, f, -g, h, i)
	end
	for name, v in p do
		local to = name
		local tail = string.sub(name, -1)
		if #name == 2 and (tail == "L" or tail == "R") then
			to = string.sub(name, 1, 1) .. (if tail == "L" then "R" else "L")
		end
		if typeof(v) == "CFrame" then
			out[to] = flip(v)
		elseif typeof(v) == "Vector3" then
			out[to] = if #name == 2 then V3(-v.X, v.Y, v.Z) elseif name == "p" then V3(-v.X, v.Y, v.Z) else V3(v.X, -v.Y, -v.Z)
		elseif name == "lid" or name == "brow" then
			out[to] = { v[2], v[1] }
		else
			out[to] = v
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Сон и щекотка
---------------------------------------------------------------------------
Yeti.BREATH = 3.8 -- вдох и выдох
-- L: смех от 0 до 1, foot: сколько щекочут каждую пятку, now: часы сервера.
export type Mood = { now: number, laugh: number, L: number, R: number }
local function add(p: Pose, name: string, v: Vector3)
	p[name] = p[name] + v
end
local function asleep(m: Mood): Pose
	local p: Pose = table.clone(SIT)
	local t, J = m.now % 600, m.laugh
	local calm = 1 - ease(J * 2.2)
	local b = t * 2 * pi / Yeti.BREATH
	local u, v = sin(b), sin(b - 0.55)
	add(p, "p", V3(0, 0.16 * u * calm, 0))
	add(p, "chest", V3(0.055 * u * calm, 0, 0.015 * sin(t * 0.31)))
	add(p, "neck", V3(0.05 * v * calm, 0, 0.03 * sin(t * 0.37)))
	add(p, "head", V3(0.06 * v * calm - 0.02, 0.05 * sin(t * 0.23), 0.03 * v))
	p.jaw = 0.1 + 0.16 * max(0, v) * calm
	add(p, "beard", V3(0.08 * v, 0, 0))
	add(p, "cape", V3(0.05 * v, 0, 0.03 * v))
	-- Руки ездят на груди вместе с дыханием
	local lift = V3(0, 0.22 * u, -0.16 * u) * calm
	p.HL += lift
	p.HR += lift
	-- Смешинка: сначала дёргается пятка и уголок морды, потом трясёт плечи, потом он хохочет во сне
	local grin, shake, roar = ease(J / 0.12), ease((J - 0.06) / 0.25), ease((J - 0.5) / 0.3)
	local h = t * 8.5
	local ha = max(0, sin(h)) ^ 0.7 * (0.55 + 0.45 * sin(t * 1.7)) -- «хи-хи-хи» пачками
	local jig = shake * ha + 0.8 * roar * abs(sin(h * 0.75))
	add(p, "p", V3(0.14 * roar * sin(t * 5.1), 0.6 * jig, 0.1 * jig))
	add(p, "chest", V3(0.12 * jig + 0.16 * roar, 0.05 * shake * sin(t * 3.3), 0.09 * roar * sin(t * 5.1)))
	add(p, "neck", V3(0.24 * jig + 0.12 * roar, 0.16 * shake * sin(t * 2.1), 0.14 * shake * sin(t * 2.9)))
	add(p, "head", V3(0.22 * jig + 0.16 * roar, 0.12 * shake * sin(t * 2.6), 0.2 * roar * sin(t * 5.1 + 0.6) + 0.1 * grin * sin(t * 1.9)))
	p.jaw += 0.1 * grin + 0.3 * shake * ha + 0.45 * roar * (0.6 + 0.4 * abs(sin(h * 0.75)))
	p.brow = { -0.5 - 0.7 * grin + 0.5 * grin * sin(t * 7.3), -0.5 - 0.7 * grin - 0.5 * grin * sin(t * 6.1 + 1) }
	add(p, "beard", V3(0.2 * jig, 0, 0.12 * shake * sin(t * 6.7)))
	add(p, "cape", V3(-0.12 * jig, 0.1 * jig, 0.1 * jig))
	-- Одна лапа прижимает мишку, другая хлопает по земле
	local slap = roar * max(0, sin(h * 0.75 * 0.5 + 0.4)) ^ 2
	if roar > 0 then
		local down = palm(V3(11.4, 0.9 + 4.6 * slap, -3.4 - 0.6 * slap), V3(0, -1, 0), V3(0.35, 0, -1))
		p.HR = p.HR:Lerp(down, roar)
		p.gR = { 0.5 + 0.5 * roar, 0.6 + 0.4 * roar, 0.65 + 0.35 * roar, 0.6 + 0.4 * roar, 0.7 + 0.2 * roar }
	end
	-- Пятки: ту, что щекочут, дёргает, поджимает и трёт о другую
	for side, x in SIDES do
		local k = if side == "L" then m.L else m.R
		local near = if side == "L" then t else t + 0.9
		local twitch = k * (0.7 + 0.3 * J)
		local tug = max(0, sin(near * 5.2)) ^ 3 * twitch -- отдёргивает и тут же подставляет снова
		local f: CFrame = p["F" .. side]
		local kick = roar * sin(h * 0.75 + x) -- бьёт пятками по снегу
		f = f * A(0.2 * twitch * sin(near * 17) - 0.42 * tug, 0.16 * twitch * sin(near * 11), 0.3 * twitch * sin(near * 12.5) * x)
		p["F" .. side] = f + V3(-0.5 * x * tug, 0.5 * tug + 0.7 * max(0, kick), 0.6 * tug + 0.5 * max(0, kick))
	end
	return p
end
Yeti.asleep = asleep

-- Приоткрыл глаз: смех обрывается, веко ползёт вверх, голова медленно обводит гостей, хмык, снова спит.
Yeti.eye = 1 -- какой глаз приоткроет: 1 левый, 2 правый
local function peek(m: Mood, u: number): Pose
	local quiet = 1 - bell(u, 0, 0.12, 1.95, 2.4)
	local p = asleep({ now = m.now, laugh = m.laugh * quiet, L = m.L * quiet, R = m.R * quiet })
	local look = bell(u, 0.1, 0.4, 1.7, 2.1)
	local scan = Kit.track({ { 0.4, -0.42 }, { 0.8, -0.4 }, { 1.35, 0.42 }, { 1.75, 0.38 }, { 2.1, 0 } } :: { any }, u) :: any
	local a, b = 1 - 0.8 * look, 1 - 0.1 * look
	local c, d = -0.5 + 0.9 * look, -0.5 + 0.2 * look
	local left = Yeti.eye == 1
	p.lid = if left then { a, b } else { b, a }
	p.brow = if left then { c, d } else { d, c }
	add(p, "neck", V3(0.2 * look, 0.5 * -scan * look, 0))
	add(p, "head", V3(0.22 * look, 0.45 * -scan * look, 0.12 * look))
	p.jaw = p.jaw * (1 - look) + 0.02
	return p
end
-- Чих: «а-а-а», замер, удар всем телом, отдача, чешет нос, чмокает и спит дальше.
local B = Rules.BLAST
local function sneeze(m: Mood, u: number): Pose
	local rest = asleep({ now = m.now, laugh = 0, L = 0, R = 0 })
	local laugh = asleep({ now = m.now, laugh = 0.9, L = 0, R = 0 })
	local p = Kit.blend(laugh, rest, ease(u / 0.3))
	local draw = ease(u / (B - 0.25)) * (if u < B then 1 else 0) -- набирает
	local sob = draw * max(0, sin(u * 11)) * 0.12
	local hit, back = snap(u, B, 3.2), bell(u, B + 0.35, B + 0.7, B + 0.9, B + 1.5)
	local rub = bell(u, B + 0.8, B + 1.15, B + 1.9, B + 2.4)
	add(p, "p", V3(0, 0.35 * draw + 0.5 * hit, 0.5 * draw - 1.1 * hit))
	add(p, "r", V3(0.16 * draw - 0.3 * hit, 0, 0))
	add(p, "chest", V3(0.24 * draw + sob - 0.34 * hit, 0, 0))
	add(p, "neck", V3(0.3 * draw + sob - 0.5 * hit + 0.1 * back, 0, 0))
	add(p, "head", V3(0.32 * draw + sob - 0.35 * hit + 0.1 * back, 0, 0.1 * sin(u * 30) * draw * 0.6))
	p.jaw = p.jaw + 0.55 * draw + sob + 0.9 * hit
	p.brow = { -0.5 + 1.6 * draw + 1.2 * hit, -0.5 + 1.6 * draw + 1.2 * hit }
	p.lid = { 1 - 0.35 * draw * sin(u * 9) ^ 2, 1 }
	add(p, "beard", V3(-0.9 * hit + 0.2 * draw, 0, 0))
	add(p, "cape", V3(-0.5 * hit, 0.3 * hit, 0.35 * hit))
	-- Лапы разлетаются от удара
	p.HL = p.HL:Lerp(palm(V3(-8.5, 2.2, -4.4), V3(0.2, -1, 0), V3(-0.4, 0, -1)), clamp(1.3 * hit, 0, 1))
	p.HR = p.HR:Lerp(palm(V3(8.5, 2.2, -4.4), V3(-0.2, -1, 0), V3(0.4, 0, -1)), clamp(1.3 * hit, 0, 1))
	for side in SIDES do
		p["F" .. side] = p["F" .. side] * A(0.35 * hit - 0.2 * draw, 0, 0) + V3(0, 0.5 * hit, -0.3 * hit)
	end
	-- Кулаком трёт нос
	if rub > 0 then
		local nose = V3(0.9 + 0.5 * sin(u * 13), 6.6, -7.6)
		p.HR = p.HR:Lerp(palm(nose, V3(-0.5, 0.2, 1), V3(-0.8, 0.6, 0)), rub)
		p.gR = { 0.1, 0.1, 0.1, 0.15, 0.4 }
		add(p, "head", V3(0, 0.14 * sin(u * 13) * rub, 0.08 * sin(u * 13) * rub))
	end
	return p
end

-- Лягнул: смех сорвался, нога ушла назад, пятка выстрелила, отдача, чешет ступню о ступню и спит. Пишется для правой.
local G = Rules.BOOT
local function kicks(m: Mood, u: number): Pose
	local p = Kit.blend(asleep({ now = m.now, laugh = 0.97, L = 0, R = 0 }), asleep({ now = m.now, laugh = 0, L = 0, R = 0 }), ease((u - 1) / 0.7))
	local cock = bell(u, 0.02, 0.3, G - 0.1, G + 0.02)
	local boot = ease((u - G + 0.1) / 0.12) * (1 - ease((u - G - 0.2) / 0.5))
	local rub = bell(u, 1.25, 1.55, 2.15, 2.5)
	local way = Rules.FOOT.R.LookVector
	add(p, "p", V3(-0.5 * cock, 0.5 * boot, 0.9 * boot + 0.4 * cock))
	add(p, "r", V3(0.1 * cock + 0.16 * boot, -0.1 * cock + 0.16 * boot, 0.08 * cock))
	add(p, "neck", V3(-0.2 * cock + 0.2 * boot, 0, 0.1 * boot))
	add(p, "head", V3(-0.25 * cock + 0.2 * boot, 0, -0.12 * cock))
	p.jaw = clamp(p.jaw - 0.5 * cock + 0.4 * boot, 0, 1)
	p.brow = { p.brow[1] + 1.3 * cock - 0.5 * boot, p.brow[2] + 1.5 * cock - 0.5 * boot }
	add(p, "cape", V3(-0.3 * boot, 0.2 * boot, 0.2 * boot))
	add(p, "beard", V3(0.3 * cock - 0.6 * boot, 0, 0))
	p.HR = (p.HR :: CFrame):Lerp(palm(V3(8.6, 7.5, -5.2), V3(-0.2, 0.7, -0.6), V3(0.7, 0.9, 0)), max(cock * 0.6, boot))
	p.gR = { 1, 1, 1, 1, 0.9 }
	local f: CFrame = p.FR
	f = (f - f.Position) * A(0.5 * cock - 0.22 * boot + 0.06 * rub * sin(u * 17), 0, 0.5 * rub) + f.Position
	p.FR = f + way * (-3 * cock + 4 * boot) + V3(-2.1 * rub, 3.6 * cock + 1.1 * boot + (0.9 + 0.55 * sin(u * 17)) * rub, 0)
	p.FL = p.FL * A(0, 0, -0.12 * rub)
	p.knee += 1.6 * cock + 0.5 * boot
	return p
end

---------------------------------------------------------------------------
-- Сгрёб, обнимает, отпускает. Всё пишется для правой лапы, для левой зеркало.
---------------------------------------------------------------------------
-- Середина груди, где лежит игрушка: и мишка, и игрок. Лицом к гостям, от середины тела.
Yeti.NEST = CF(0.2, 4.2, -4.7) * A(0.12, 0, 0.1)
-- Где тело игрока (середина, ноги вниз) в секунду объятий. from: где его взяли. Мерки лепки.
function Yeti.catch(from: CFrame, u: number, now: number): CFrame
	local nest = Yeti.lap(now, 0)
	if u < 1.05 then
		return from
	end
	local a = ease((u - 1.05) / 0.75)
	local b = ease((u - 1.85) / 0.75)
	local top = CF(from.X * 0.6, 7.2, -9.6) * A(0.15, pi * 0.5, 0.35 * sin((u - 1.05) * 6))
	local up = CF(from.Position:Lerp(top.Position, a) + V3(0, 1.5 * sin(pi * a), 0)) * from.Rotation:Lerp(top.Rotation, ease((u - 1.15) / 0.8))
	return up:Lerp(nest, b)
end
function Yeti.nest(now: number, laugh: number): CFrame
	local t = now % 600
	local calm = 1 - ease(laugh * 2.2)
	local u = sin(t * 2 * pi / Yeti.BREATH)
	local jig = ease((laugh - 0.25) / 0.35) * max(0, sin(t * 8.5)) ^ 0.7
	local cuddle = max(0, sin(t * 0.9)) ^ 8 -- раз в семь секунд тискает
	return Yeti.NEST * CF(0, 0.22 * u * calm + 0.3 * jig, -0.16 * u * calm + 0.25 * cuddle) * A(0, 0.12 * sin(t * 0.7), 0.14 * cuddle + 0.06 * sin(t * 5.1) * jig)
end
-- Игрок сидит выше мишки, в сгибе: левая лапа снизу, правая накрыла по пояс, щека короля рядом с его головой.
local UP = CF(-2.0, 1.65, -0.7)
function Yeti.lap(now: number, laugh: number): CFrame
	return UP * Yeti.nest(now, laugh)
end
local LOWL, LOWR = palm(V3(-1.8, 1.2, -6.4), V3(0.2, 0.05, 1), V3(1, -0.05, -0.2)), palm(V3(1.6, 2.2, -6.4), V3(-0.2, 0.05, 1), V3(-1, -0.05, -0.2))
local function cradle(p: Pose, w: number)
	if w <= 0 then
		return
	end
	local ride = p.HL.Position - SIT.HL.Position -- дыхание
	p.HL, p.HR = p.HL:Lerp(LOWL + ride, w), p.HR:Lerp(LOWR + ride, w)
	add(p, "p", V3(0, 0, -0.7 * w))
	add(p, "r", V3(-0.2 * w, 0, 0))
	add(p, "neck", V3(0.18 * w, -0.5 * w, 0.25 * w))
	add(p, "head", V3(0.2 * w, -0.25 * w, -0.4 * w))
	p.jaw *= 1 - 0.8 * w
end
local OPEN, FIST = { 1, 1, 1, 1, 0.9 }, { 0.42, 0.42, 0.42, 0.42, 0.5 }
local function mixed(a: { number }, b: { number }, w: number): { number }
	local out = {}
	for i, x in a do
		out[i] = x + (b[i] - x) * w
	end
	return out
end
local function hug(m: Mood, u: number, from: CFrame): Pose -- u от начала, from: где стоял (мерки лепки, уже для правой стороны)
	local p = asleep({ now = m.now, laugh = m.laugh, L = m.L, R = m.R })
	local cut = 1 - ease(u / 0.35) -- смех оборвался
	if cut > 0 then
		p = Kit.blend(p, asleep({ now = m.now, laugh = 0.95, L = 0, R = 0 }), cut)
	end
	cradle(p, ease((u - 1.7) / 0.6))
	if u >= Rules.GRAB then
		local cuddle = max(0, sin((m.now % 600) * 0.9)) ^ 8
		add(p, "neck", V3(-0.1 - 0.06 * cuddle, 0, -0.08 * cuddle))
		add(p, "head", V3(-0.06 * cuddle, 0, 0.16 * cuddle * sin((m.now % 600) * 5)))
		p.brow = { -0.9, -0.9 }
	end
	local away = 1 - ease((u - 2.55) / 0.45)
	if away <= 0 then
		return p
	end
	-- Заспанно нашаривает: приоткрыл глаз, потянулся, накрыл, поднял к носу, понюхал, прижал.
	local reach = bell(u, 0.45, 0.98, 1.9, 2.75)
	local groggy = bell(u, 0.3, 0.6, 2.2, 2.7)
	local sniff = bell(u, 1.75, 1.95, 2.15, 2.4)
	add(p, "p", V3(0.5 * reach, 0, -1.6 * reach))
	add(p, "r", V3(-0.4 * reach, -0.12 * reach, -0.06 * reach))
	add(p, "chest", V3(-0.14 * reach, -0.2 * reach, 0))
	add(p, "neck", V3(0.22 * groggy + 0.1 * reach - 0.18 * sniff, -0.2 * reach, 0))
	add(p, "head", V3(0.3 * groggy - 0.22 * sniff + 0.05 * sniff * sin(u * 34), -0.15 * reach, 0.16 * groggy))
	p.lid = { 1 - 0.3 * groggy, 1 - 0.55 * groggy }
	p.brow = { -0.5 + 0.3 * groggy, -0.5 + 1.1 * groggy }
	local body = Yeti.catch(from, u, m.now)
	-- Ладонь всегда со стороны гостей: на земле за спиной игрока, на груди у его живота.
	local grip = V3(body.X, body.Y + 0.1 + 0.95 * ease((u - 1) / 0.4), body.Z - 0.95) -- из кулака торчат ноги
	local over = V3(from.X + 1.2, from.Y + 5.2 - 0.8 * ease(u / 0.6), from.Z - 1.4)
	local open = palm(over, V3(-0.15, -0.5, 1), V3(-1, 0.1, -0.1))
	local shut = palm(grip, V3(-0.12, -0.05, 1), V3(-1, 0.05, -0.15))
	local k1, k2 = ease((u - 0.22) / 0.5), ease((u - 0.72) / 0.32)
	local at = (p.HR :: CFrame):Lerp(open, k1):Lerp(shut, k2)
	p.HR = at:Lerp(p.HR, 1 - away)
	p.gR = mixed(mixed(OPEN, FIST, ease((u - 0.92) / 0.16)), p.gR, 1 - away)
	-- Левая отбросила мишку и ждёт раскрытой, потом накрывает сверху.
	local toss = bell(u, 0.12, 0.42, 0.62, 1.3)
	local wait = bell(u, 0.7, 1.4, 2.1, 2.75)
	p.HL = (p.HL :: CFrame):Lerp(palm(V3(-8.6, 4.4, -7), V3(-0.4, -0.5, -0.6), V3(-0.5, 0.2, -1)), toss):Lerp(palm(V3(-5.4, 3.2, -7.6), V3(0.7, 0.2, 0.8), V3(0.6, 0, -1)), wait)
	p.gL = mixed(p.gL, OPEN, max(toss, wait))
	return p
end
-- Хохочет: лапы вразлёт, игрушка летит вверх, падает на спину, успокаивается, нашаривает мишку и прижимает.
local T = Rules.TOSS
local function laughs(m: Mood, u: number, held: boolean): Pose
	local fade = 1 - ease((u - 2.3) / 1)
	local p = asleep({ now = m.now, laugh = 0.97 * fade, L = 0.3 * fade, R = 0.3 * fade })
	local burst, squeeze = bell(u, T - 0.12, T + 0.1, T + 0.9, T + 1.8), bell(u, 0, 0.3, T - 0.15, T)
	add(p, "p", V3(0, 0.6 * burst - 0.3 * squeeze, 0.7 * burst))
	add(p, "r", V3(0.14 * burst - 0.1 * squeeze, 0, 0))
	add(p, "chest", V3(0.2 * burst - 0.16 * squeeze, 0, 0))
	add(p, "neck", V3(0.15 * burst - 0.25 * squeeze, 0, 0))
	add(p, "head", V3(0.15 * burst - 0.2 * squeeze, 0, 0))
	p.jaw = clamp(p.jaw + 0.3 * burst - 0.3 * squeeze, 0, 1)
	if held then
		cradle(p, 1 - ease((u - T + 0.1) / 0.2))
	end
	local wave = 0.8 * sin(u * 9)
	p.HL = (p.HL :: CFrame):Lerp(palm(V3(-8.8, 9.5 + wave, -5.6), V3(0.2, 0.7, -0.6), V3(-0.7, 0.9, 0)), burst)
	p.HR = (p.HR :: CFrame):Lerp(palm(V3(8.8, 9.5 - wave, -5.6), V3(-0.2, 0.7, -0.6), V3(0.7, 0.9, 0)), burst)
	p.gL, p.gR = mixed(p.gL, OPEN, burst), mixed(p.gR, OPEN, burst)
	return Yeti.fetch(p, u - 2.7)
end
-- Мишка: лежит у левой пятки, его нашаривают и прижимают. e: секунды от начала поиска, всего 1,7.
Yeti.LOST = CF(-10.6, 0.75, -6.2) * A(0, 0.7, 0) * A(-1.35, 0, 0.2)
Yeti.FETCH = 1.7
function Yeti.fetch(p: Pose, e: number): Pose
	if e <= 0 or e >= Yeti.FETCH then
		return p
	end
	local go = bell(e, 0, 0.5, 0.85, 1.6)
	local at = Yeti.bear(e, 0) :: CFrame
	add(p, "r", V3(-0.08 * go, 0.16 * go, 0.1 * go))
	add(p, "neck", V3(0, 0.15 * go, 0.05 * go))
	local pat = if e < 0.62 then abs(sin(e * 14)) * 0.9 else 0 -- похлопал по снегу: где он?
	local goal = palm(at.Position + V3(0.1, 0.6 + pat, -0.5), V3(0.2, -0.8, 0.5), V3(-0.3, 0, -1))
	p.HL = (p.HL :: CFrame):Lerp(goal, bell(e, 0, 0.45, 1.05, 1.6))
	p.gL = mixed(p.gL, OPEN, bell(e, 0, 0.3, 0.55, 0.75))
	return p
end
-- Где мишка, пока его ищут. nil: в объятиях.
function Yeti.bear(e: number, now: number): CFrame
	local nest = Yeti.nest(now, 0)
	if e < 0.68 then
		return Yeti.LOST
	end
	local w = ease((e - 0.68) / 0.8)
	local at = Yeti.LOST:Lerp(nest, w)
	return at + V3(-1.2, 2.4, -1.6) * sin(pi * w)
end
-- Мишку выкинули: дугой к левой пятке, два подскока. u от начала объятий.
function Yeti.thrown(u: number, now: number): CFrame
	local nest = Yeti.nest(now, 0)
	if u < 0.14 then
		return nest
	end
	local w = clamp((u - 0.14) / 0.75, 0, 1)
	local hop = clamp((u - 0.89) / 0.35, 0, 1)
	local p = nest.Position:Lerp(Yeti.LOST.Position + V3(0.9, 0, 0.5), w) + V3(0, 4 * 3.4 * w * (1 - w), 0)
	p = p:Lerp(Yeti.LOST.Position, hop) + V3(0, 4 * 0.7 * hop * (1 - hop), 0)
	return CF(p) * nest.Rotation:Lerp(Yeti.LOST.Rotation, ease(max(w * 0.7, hop))) * A(-2 * pi * w, 0, 0)
end
-- Разжал лапы сам: вздохнул, зевнул, лапа соскользнула.
local O = Rules.OPEN
local function drops(m: Mood, u: number): Pose
	local p = asleep({ now = m.now, laugh = 0, L = 0, R = 0 })
	cradle(p, 1 - ease((u - O) / 0.5))
	local yawn, slack = bell(u, 0.05, 0.6, 0.95, 1.5), bell(u, O - 0.15, O + 0.3, O + 0.7, O + 1.4)
	add(p, "neck", V3(0.4 * yawn, 0, 0.08 * yawn))
	add(p, "head", V3(0.45 * yawn, 0, 0.1 * yawn))
	p.jaw += 0.75 * yawn
	p.HR = (p.HR :: CFrame):Lerp(palm(V3(8, 1.2, -5.4), V3(-0.2, 1, 0), V3(0.4, 0, -1)), slack)
	p.HL = (p.HL :: CFrame):Lerp(palm(V3(-7, 3, -6), V3(0.5, 0.2, -0.6), V3(0.2, -0.4, -1)), slack)
	p.gR, p.gL = mixed(p.gR, OPEN, 0.5 * slack), mixed(p.gL, OPEN, 0.6 * slack)
	return Yeti.fetch(p, u - 1.85)
end

-- Поза на эту секунду. from: где стоял сгрёбанный, в мерках лепки (ноги на земле, середина тела на высоте from.Y).
function Yeti.pose(s: Rules.State, m: Mood, from: CFrame?): Pose
	local u = max(0, m.now - s.at)
	if s.kind == "eye" then
		return peek(m, u)
	elseif s.kind == "sneeze" then
		return sneeze(m, u)
	elseif s.kind == "kick" then
		return if Rules.side(s.spot) == "L" then mirror(kicks(m, u)) else kicks(m, u)
	elseif s.kind == "hold" and from then
		local left = Rules.side(s.spot) == "L"
		local f = if left then CF(-from.X, from.Y, from.Z) * from.Rotation else from
		local p = hug(if left then { now = m.now, laugh = m.laugh, L = m.R, R = m.L } else m, u, f)
		return if left and u < Rules.GRAB then Kit.blend(mirror(p), asleep(m), ease((u - 2.5) / 0.5)) else p
	elseif s.kind == "laugh" then
		return laughs(m, u, true)
	elseif s.kind == "drop" then
		return drops(m, u)
	end
	return asleep(m)
end
return Yeti
