--!strict
-- Сладкий слизень, морской ангел глаукус. Характер: желейный добряк, всему рад и сам себе батут. Главный миг: перевернулся брюхом вверх, как делает настоящий глаукус, а седок перебирает по нему ногами, как по бревну.
-- Как плывёт на самом деле: три пары рук-плавников гребут по очереди сзади вперёд (задние, средние, передние), волна бежит к голове. Гребок быстрый: рука раскрыта и отводит воду назад; возврат медленный: кисть сложена и волочится следом.
-- Тело разгоняется ровно пока гребут передние, самые большие; потом скользит, нос опускается. По телу и хвосту в это время бежит вниз и назад плавная волна. За рога-антенны держатся, как за руль.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local flip = Sea.flip
local LONG = 4.1 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.1, life = 0.5, speed = 14, smoke = true, glow = 0, spread = 24, drag = 1.5, gravity = 28 }
local JELLY: Make.Burst = { color = Color3.fromHex("F06BB2"), color2 = Color3.fromHex("59D6A8"), size = 0.5, life = 0.8, speed = 17, smoke = true, glow = 0, spread = 50, gravity = 46 }

local Glaucus: any = {
	height = 9.8, run = 36, soak = 0.5, nose = 6, zoom = 21.5, bounce = 12, bow = 0.55, stoop = 0.1, turn = 1.05, room = 11, spring = 1.15, loft = 0.16, settle = 0.24, off = 7.2, print = 0, fidget = true, bye = true, close = 0.92, touch = 0.9,
	seat = V3(0, 1.46, 0.2), grip = { V3(0.73, 3.2, -2.4) }, wide = 2.6, hang = V3(1.7, -0.62, -1.35), legs = {},
	pad = { { 0, 1.48, 0.18, 0.5 }, { 0, 1.42, 0, 0.6 }, { 0, 1.40, 0.38, 0.3 }, { 0, 1.46, 0.56, 0 }, { 0.25, 1.36, 0, 0.6 }, { -0.25, 1.36, 0, 0.6 }, { 0.25, 1.33, 0.3, 0.4 }, { -0.25, 1.33, 0.3, 0.4 } },
	gaits = { -- шаг это гребок всех трёх пар
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.6 + 0.04 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 13, rate = function(v) return 1.08 + 0.016 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {},
	poses = {},
}
local P = Glaucus.poses

---------------------------------------------------------------------------
-- Плавники, хвост, рога
---------------------------------------------------------------------------
-- A C D: плечо пары (назад, вниз, ребром), a c d: кисть. AL AR и так далее: добавка одному боку. t1..t4: суставы хвоста вниз, ty: весь хвост влево. turned: крен переворота.
local PAIRS = { "A", "C", "D" }
local DEFAULT: { [string]: any } = { A = V3(-0.1, 0, 0), C = V3(0.1, 0, 0), D = V3(0.2, 0, 0), a = V3(0.1, 0, 0), c = V3(0.1, 0, 0), d = V3(0.1, 0, 0), t1 = 0, t2 = 0.8, t3 = 0.9, t4 = -0.5, ty = 0, curl = 0, rein = 0, perk = 0, turned = 0 }
local TIPS: { [string]: { Vector3 } } = { A = { V3(1.35, 0.62, -1.05), V3(2.5, 0.65, -0.95), V3(2.64, 1.35, -0.7) }, C = { V3(1.7, 0.24, 0.12), V3(1.95, 0.95, 0.5), V3(1.6, 0.6, 1.15) }, D = { V3(1.1, 0.52, 1.3), V3(1.2, 0.8, 1.75) } }
local UPTO = { A = -0.3, C = -0.3, D = -0.5 }
local REACH = { A = 2.1, C = 1.4, D = 0.9 }
local CURL = { 0.3, 0.95, 1.75, 2.65 }
function Glaucus.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		if o[k] == nil then
			o[k] = v
		end
	end
	local own = b.own
	local most = 0.17 / (1.17 * b.s) -- грудь раздувается, но от тела не отходит
	o.swell = most * math.tanh((o.swell or 0) / most)
	-- Переворот: угол помнится; трюк оборвали, докрутится до целого, а не отмотается.
	if b.state == "trick" then
		own.spin = near(own.turned or 0)
	else
		own.turned = 0
		own.spin = (own.spin or 0) * exp(-dt * 8)
	end
	local spin = own.spin
	o.roll = (o.roll or 0) + spin
	o.twist, o.tilt = (o.twist or 0) + spin * 0.25, (o.tilt or 0) + spin * 0.6
	o.y = (o.y or 0) + Glaucus.lift(spin)
	local fold = max(sin(spin) ^ 2, 0.85 * (own.tuck or 0)) -- на боку плавники прижаты, иначе упрутся в снег
	local tail = b.tail or Sea.chain(b, { { "Tail", 4.4, 0.6 }, { "Tail2", 3.6, 0.55 }, { "Tail3", 3, 0.5 }, { "Tail4", 2.4, 0.42 } })
	b.tail = tail
	local wag = clamp(b.spin[4] * 0.1, -0.3, 0.3)
	-- Свёрнут он по земле: каждая кость поворачивает вокруг отвеса, а не вокруг соседки, иначе калачик встал бы дыбом.
	local curve = own.curve or 1
	own.ring = (own.ring or o.curl) + clamp(o.curl - (own.ring or o.curl), -2.4 * dt, 2.4 * dt) -- длинный хвост сворачивается не спеша
	local past, pitch = CFrame.identity, 0
	for n, l in tail do
		pitch += o["t" .. n]
		local now = A(0, (o.ty - wag) * 0.3 * n + curve * own.ring * CURL[n], 0) * A(pitch, 0, 0)
		local x, y, z = (past:Inverse() * now):ToEulerAnglesYXZ()
		Sea.bend(b, l, V3(x, y, z), dt)
		past = now
	end
	local bank = clamp(b.spin[2] * 0.12, -0.4, 0.4)
	b.limbs = b.limbs or {}
	for _, kind in PAIRS do
		for _, side in { -1, 1 } do
			local x = if side < 0 then "L" else "R"
			local key = kind .. x
			local q = b.limbs[key]
			if not q then
				q = { arm = Sea.chain(b, { { "Fin" .. key .. "1", 5.2, 0.62 } })[1], hand = Sea.chain(b, { { "Fin" .. key .. "2", 4, 0.5 } })[1] }
				b.limbs[key] = q
			end
			local arm = o[kind] + (o[key] or Vector3.zero)
			local hand = o[string.lower(kind)] + (o[string.lower(kind) .. x] or Vector3.zero)
			arm += V3(-0.5 * side * bank, -side * bank, 0) -- внутренний плавник тормозит и вниз, наружный вверх
			local front = kind == "A" and b.state == "trick" -- бревном: передние к морде, сзади по боку бежит игрок
			arm = arm:Lerp(if front then V3(-0.85, 0.15, 0) else V3(0.75, 0.1, 0), fold)
			hand = hand:Lerp(if front then V3(-0.55, 0.1, 0) else V3(0.6, 0, 0), fold)
			if b.state ~= "trick" then
				arm = V3(arm.X, max(arm.Y, UPTO[kind]), arm.Z) -- выше плавник прошёл бы сквозь седока
			end
			if side == own.over and (kind == "A" or kind == "C" and not own.aside) then -- игрок проходит под ним к спине
				local up = own.raise or 0
				arm, hand = arm:Lerp(V3(0.1, -1.25, 0), up), hand:Lerp(V3(0, -0.3, 0), up)
			end
			Sea.bend(b, q.arm, V3(arm.Z, -side * arm.X, -side * arm.Y), dt)
			Sea.bend(b, q.hand, V3(hand.Z, -side * hand.X, -side * hand.Y), dt)
		end
	end
	-- Рога: без седока торчат вперёд и слушают, под седоком откинуты к нему рулём.
	own.rein = own.rein or 0
	own.size = b.s
	local ants = b.ants or Sea.chain(b, { { "AntL", 3.6, 0.42 }, { "AntR", 3.6, 0.42 } })
	b.ants = ants
	for n, l in ants do
		local side = n * 2 - 3
		local free = 1 - own.rein
		Sea.bend(b, l, V3(1.95 * own.rein + free * (0.16 * sin(b.t * 1.9 + n) - 0.5 * o.perk), -side * 0.1 * own.rein + 0.14 * free * sin(b.t * 1.3 + 2 * n), 0), dt)
	end
	-- Ход: кисти передней пары на гребке задевают снег.
	local p, was = b.phase, b.was0 or 0
	b.was0 = p
	if b.base and dt > 0 and (b.state == "gallop" or b.state == "walk") then
		local function passed(at: number): boolean
			return (p - at) % 1 < 0.5 and (was - at) % 1 >= 0.5
		end
		for n, kind in PAIRS do
			if passed(0.37 - 0.1 * (n - 1)) then
				for _, side in { -1, 1 } do
					local tip = Glaucus.tip(b, kind, side, 2)
					if tip.Y < 0.9 then
						Fx.burst((b.base :: CFrame) * CF(tip.X, 0.15, tip.Z) * A(-2.2, 0, 0), if b.state == "gallop" then 6 - n else 2, SPRAY)
					end
				end
			end
		end
	end
end
-- На сколько поднять тело, перевёрнутое на такой угол: самая нижняя точка лежит на снегу. Ось на высоте 0,96.
local RIM = { V3(1.02, 1.3, 0), V3(0.7, 1.78, 0), V3(0, 1.84, 0), V3(0.5, 0, 0), V3(0.3, -0.5, 0) }
function Glaucus.lift(turned: number): number
	local low = 0
	for _, q in RIM do
		for _, x in { -1, 1 } do
			low = min(low, q.X * x * sin(turned) + q.Y * cos(turned))
		end
	end
	return math.log(1 + exp(9 * (-0.66 - low))) / 9 - 0.023 -- мягко, без излома
end
function Glaucus.tip(b: any, kind: string, side: number, n: number): Vector3
	local name = "Fin" .. kind .. (if side < 0 then "L2" else "R2")
	local p = TIPS[kind][n]
	return Kit.bone(b, name) * (V3(p.X * side, p.Y, p.Z) * b.s - b.homes[name])
end
-- Кончики ложатся на снег, а не уходят под него.
local LIE = { { "Tail", "Tail2", 0.9 }, { "Tail2", "Tail3", 0.7 }, { "Tail3", "Tail4", 0.5 }, { "Tail4" } }
for _, name in { "FinAL", "FinAR", "FinCL", "FinCR", "FinDL", "FinDR" } do
	table.insert(LIE, { name .. "2" })
end
function Glaucus.plant(b: any, full: CFrame?)
	if not b.limbs then
		return
	end
	for _, kind in PAIRS do
		for _, side in { -1, 1 } do
			local low = 9
			for n in TIPS[kind] do
				low = min(low, Glaucus.tip(b, kind, side, n).Y)
			end
			if low < 0.08 then
				local node = b.rig.nodes[b.limbs[kind .. (if side < 0 then "L" else "R")].arm.i]
				local up = if Kit.bone(b, "Body").UpVector.Y > 0 then 1 else -1
				node.rot = A(0, 0, side * up * min(0.9, (0.08 - low) / (REACH[kind] * b.s))) * node.rot
			end
		end
	end
	if full then
		Sea.lie(b, LIE)
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.8)
	o.y, o.pitch, o.roll = -0.12 + 0.03 * air, 0.02 + 0.015 * sin(t * 1.8 - 0.8), 0.02 * sin(t * 0.9)
	o.swell = 0.05 * air -- желе дышит
	o.look, o.nose, o.tilt = 0.25 * sin(t * 0.6), 0.06 * sin(t * 1.1), 0.1 * sin(t * 0.8)
	o.jaw = 0.06 + 0.05 * air
	-- Руки по очереди перебирают пальцами.
	o.A, o.a = V3(-0.35 + 0.08 * sin(t * 1.4), 0.45 + 0.06 * air, -0.35), V3(0.1 * sin(t * 1.4 - 0.7), 0.3, -0.25 + 0.1 * sin(t * 1.4))
	o.C, o.c = V3(0.1 + 0.08 * sin(t * 1.4 - 0.9), 0.05 * air, 0), V3(0.1 * sin(t * 1.4 - 1.6), 0, 0)
	o.D, o.d = V3(0.2 + 0.1 * sin(t * 1.4 - 1.8), 0, 0), V3(0.12 * sin(t * 1.4 - 2.5), 0, 0)
	o.t1, o.t2 = 0.04, 0.97 + 0.02 * sin(t * 1.2 - 0.7)
	o.t3, o.t4 = 0.92 + 0.02 * sin(t * 1.2 - 1.4), -0.66 + 0.06 * sin(t * 1.2 - 2.1)
	o.ty = 0.16 * sin(t * 0.7)
	o.curl = 1 + 0.06 * sin(t * 0.9) -- стоит: хвост свёрнут калачиком сбоку, как у спящей кошки. Вытянутый он длиной 27 studs и закрыл бы камеру
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
end
-- Гребок одной пары: 0 рука впереди и раскрыта, 0..0,32 гребёт, дальше складывается и возвращается. back: насколько назад, fore: насколько вперёд.
local YAW = { { -0.1, -0.97 }, { 0, -1 }, { 0.16, 0.05 }, { 0.32, 1 }, { 0.42, 1.04 }, { 0.62, 0.45 }, { 0.84, -0.72 }, { 0.9, -0.97 }, { 1, -1 }, { 1.16, 0.05 } }
local HAND = { { -0.1, 0.1 }, { 0, -0.35 }, { 0.14, -0.5 }, { 0.3, 0.1 }, { 0.42, 0.75 }, { 0.62, 0.95 }, { 0.82, 0.6 }, { 0.9, 0.1 }, { 1, -0.35 }, { 1.14, -0.5 } }
local DOWN = { { -0.1, -0.1 }, { 0, 0.1 }, { 0.16, 0.5 }, { 0.32, 0.3 }, { 0.5, -0.1 }, { 0.72, -0.35 }, { 0.9, -0.1 }, { 1, 0.1 }, { 1.16, 0.5 } }
local RANGE: { [string]: { number } } = { A = { 0.85, -0.02, 0, 0.42, 0.42 }, C = { 0.28, 0.72, 0.1, 1, 0.05 }, D = { 0.15, 0.75, 0.2, 1, 0 } } -- вперёд, назад, на сколько раньше передней, сколько хлещет кисть, насколько опущена: передние держит низко, чтобы не закрыть седока
local function row(o: any, p: number, on: number)
	for kind, r in RANGE do
		local q = (p + r[3] - 0.1) % 1
		local y = keys(YAW, q)
		o[kind] = V3(if y < 0 then r[1] * y * on else r[2] * y * on, r[5] + keys(DOWN, q) * (0.5 + 0.5 * on), if kind == "A" then -0.35 else 0)
		o[string.lower(kind)] = V3(keys(HAND, q) * (0.4 + 0.6 * on) * r[4], 0.6 * r[5] + 0.25 * keys(DOWN, q), if kind == "A" then -0.25 else 0)
	end
end
-- Разгон пока гребут: o.z это где тело относительно ровного хода (минус вперёд).
local SURGE = { { -0.14, 0.75 }, { 0.1, 1 }, { 0.44, -0.85 }, { 0.56, -1 }, { 0.86, 0.75 }, { 1.1, 1 } }
local function swim(o: any, p: number, on: number)
	row(o, p, on)
	o.z = 0.34 * on * keys(SURGE, p)
	o.y = 0.3 + 0.2 * on * (1 + wave(p, 0.5))
	o.pitch = 0.02 + 0.13 * on * wave(p, 0.27)
	o.arch = -0.13 * on * wave(p, 0.42)
	o.swell = 0.07 * on * wave(p, 0.95) -- сжался на гребке, раздулся на скольжении
	o.nose = 0.1 * on * wave(p, 0.34)
	o.jaw = 0.08 + 0.12 * on * hill(p, 0.4, 0.55, 0.8, 1)
	o.t1 = 0.02 + 0.12 * on * wave(p, 0.5)
	o.t2 = 0.86 + 0.2 * on * wave(p, 0.64)
	o.t3 = 1.02 + 0.3 * on * wave(p, 0.8)
	o.t4 = -0.66 + 0.42 * on * wave(p, 0.97)
end
function P.walk(o: any, p: number, i: Kit.Info)
	swim(o, p, 0.55)
	o.look, o.tilt = 0.14 * sin(i.t * 0.9), 0.06 * sin(i.t * 1.2)
	o.ty = 0.2 * sin(i.t * 1.1)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	swim(o, p, 0.85 + 0.15 * clamp((i.speed - 20) / 16, 0, 1))
	o.ty = 0.15 * sin(i.t * 1.7)
end
-- Прыжок: хлопнул всеми руками вниз, взлетел, растопырился и планирует, приземлился блином.
local BACK, BACK2 = V3(0.85, 0.05, 0), V3(0.45, 0, 0) -- средний плавник отведён к хвосту: рядом игрок
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local clap, glide = 1 - ease(u / 0.28), ease((u - 0.2) / 0.3)
	o.y = 0.25
	o.pitch = keys({ { 0, 0.26 }, { 0.25, 0.3 }, { 0.6, 0 }, { 0.88, -0.18 }, { 1, -0.16 } }, u)
	o.arch = keys({ { 0, -0.1 }, { 0.4, 0.12 }, { 1, 0 } }, u)
	o.swell = 0.14 * glide
	local flap = 0.12 * sin(i.t * 15) * glide
	o.A, o.a = V3(0.1 - 0.42 * glide, 0.85 * clap + 0.1 * glide + flap, 0), V3(0.3 * clap - 0.2 * glide, 0.5 * clap + 0.1 * glide + flap, 0) -- вперёд и в стороны: над седоком пусто
	o.C, o.c = V3(0.2 - 0.1 * glide, 0.7 * clap - 0.3 * glide + flap, 0), V3(0.3 * clap, 0.4 * clap - 0.2 * glide, 0)
	o.D, o.d = V3(0.3, 0.6 * clap - 0.3 * glide, 0), V3(0.2, 0, 0)
	o.t1, o.t2, o.t3, o.t4 = 0.25 - 0.3 * u, 1.0 - 0.3 * u, 1.2 - 0.5 * u, -0.3 - 0.5 * u
	o.jaw = 0.1 + 0.2 * glide
	local x = i.own.aside
	if x then -- вылетает рядом с игроком
		o["C" .. x], o["c" .. x] = BACK, BACK2
	end
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y, o.swell, o.pitch = -0.26, -0.08, -0.02
	o.A, o.C, o.D = V3(-0.3, 0.25, 0), V3(0.1, 0.1, 0), V3(0.2, 0.1, 0)
end
P.lie = P.land
local KEYS = { "y", "x", "z", "pitch", "roll", "yaw", "look", "nose", "tilt", "jaw", "swell", "arch", "bend", "t1", "t2", "t3", "t4", "ty", "curl", "perk", "A", "C", "D", "a", "c", "d", "AL", "AR", "CL", "CR", "DL", "DR", "aL", "aR", "cL", "cR", "dL", "dR" }
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer

---------------------------------------------------------------------------
-- Седок: верхом, держится за шарики рогов
---------------------------------------------------------------------------
local KNOB = V3(0.73, 3.3, -2.5)
function Glaucus.rest(b: any, side: number): Vector3
	local name = if side < 0 then "AntL" else "AntR"
	return Kit.bone(b, name) * (V3(KNOB.X * side, KNOB.Y, KNOB.Z) * b.s - b.homes[name])
end
local KNEE = -0.55
function Glaucus.sit(one: any, _: any, _: number): Stance.Spec
	one.body.own.rein, one.body.own.aside, one.body.own.tuck, one.body.own.over = 1, nil, nil, nil
	local s = Saddle.sit(one)
	s.lt += V3(0, 0, KNEE) -- колени вверх: ступни на плечах зверя, бёдра над спиной и средними веерами
	s.rt += V3(0, 0, KNEE)
	local high = 0.7 * max(0, one.doll.k - 1) -- рослому ступни выше, иначе лягут на веер
	s.lf += V3(0, high, 0)
	s.rf += V3(0, high, 0)
	if not one.doll.d.knees then -- у R6 нога палкой: лежит на плече выше, мимо среднего веера
		s.lf += V3(0.1, 0.55, -0.25)
		s.rf += V3(0.1, 0.55, -0.25)
	end
	return s
end

---------------------------------------------------------------------------
-- Приход и посадка: игрок с разбега шлёпается животом поперёк желейной спины, та прогибается и подбрасывает его в седло
---------------------------------------------------------------------------
local X, Z, FACE, COME = -4.3, 0.35, -pi / 2, -1.2
function Glaucus.berth(one: any): CFrame
	return (CF(-X * one.side, 0, Z) * A(0, -one.side * COME, 0)):Inverse()
end
local function open(side: number, w: number): any -- руки со стороны игрока разъехались: проход к спине
	local x = if side < 0 then "L" else "R"
	return {
		y = -0.12 - 0.16 * w, pitch = 0.02, roll = side * 0.06 * w, look = -side * 0.85 * w, tilt = side * 0.2 * w, jaw = 0.08 + 0.18 * w, perk = 0.5 * w,
		["A" .. x] = V3(-0.95, 0.15, 0) * w, ["a" .. x] = V3(-0.35, 0.1, 0) * w, ["C" .. x] = V3(0.75, 0.05, 0) * w, ["c" .. x] = V3(0.4, 0, 0) * w, ["D" .. x] = V3(0.5, 0, 0) * w,
	}
end
local RING = { { -9, 4.2 }, { -6, 4.6 }, { -3.5, 4.2 }, { -1, 4.4 }, { 3, 3.6 }, { 7, 3 }, { 11, 2 } } -- морда, передняя пара, середина, задняя, хвост
local RISE, OUT = 1.5, 0.38
function Glaucus.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local function flop(b: any, base: CFrame, power: number, tools: any, soft: boolean?)
	if not soft then
		Kit.hit(b, 5 * b.s * power)
	end
	for n = 0, 7 do
		Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.2, -2.2) * A(-0.85, 0, 0), math.ceil(5 * power), SPRAY)
	end
	tools.hear(base.Position, "splat", 0.9, 0.5 * power)
end
function Glaucus.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	b.own.rein = 0
	b.own.curve = -one.side
	b.own.put = open(one.side, ease(1 - left / 0.45))
	if not one.hits.dig then
		base = Sea.skirt(one, base, RING)
		b.own.tuck = hill(t, 0, 0.25, one.gap - 0.75, one.gap - 0.3) -- обходит игрока: плавники прижаты
		b.own.over, b.own.raise = one.side, hill(t, one.gap - 0.75, one.gap - 0.45, one.gap - 0.15, one.gap + 0.05)
		return base, if left < 0.45 then "offer" else nil, 0.25
	end
	base = one.goal
	local y, u = Sea.rise(one, t, tools, OUT, 13.5, 2.4, 1.1, 5.1)
	local tip = if u > 0 then keys({ { 0, 0.7 }, { 0.24, 0.3 }, { 0.44, -0.12 }, { 0.56, 0 }, { 0.8, 0 } }, u) else 0.7
	if u > 0.5 and not one.hits.flop then
		one.hits.flop = true
		flop(b, base, 1, tools)
	end
	local _ = dt
	local x = if one.side < 0 then "L" else "R"
	b.own.put["C" .. x], b.own.put["c" .. x] = BACK, BACK2 -- игрок уже рядом
	b.own.aside = x
	b.own.over, b.own.raise = one.side, 1 - ease((u - 0.5) / 0.35) -- вынырнул рядом: ближний плавник поднят над игроком
	return base * CF(0, y, 0) * A(tip, 0, 0), if u > 0.48 then "offer" else "air", if u > 0.48 then 0.22 else 0.05
end

local JUMP, FLOP, DEEP, LET, SAT = 0.34, 0.58, 0.7, 0.84, 1.26 -- оттолкнулся; шлёпнулся; продавил; подбросило; сел
local function ring(t: number, from: number, rate: number, fade: number): number -- желе после удара
	local u = t - from
	return if u > 0 then exp(-fade * u) * sin(rate * u) else 0
end
Glaucus.board = { long = 1.66, root = 0.36, free = 1.28, sat = SAT, weight = 4, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local w = open(side, 1 - ease((t - 0.9) / 0.4))
	local sink = hill(t, FLOP - 0.02, DEEP, DEEP + 0.02, LET)
	w.y += -0.2 * sink + 0.2 * ring(t, LET, 16, 5) - 0.16 * ring(t, SAT, 15, 4.5)
	w.roll += side * 0.1 * hill(t, FLOP, DEEP, DEEP + 0.04, LET + 0.1)
	w.swell = -0.1 * sink + 0.16 * ring(t, LET - 0.02, 16, 4.5) - 0.12 * ring(t, SAT, 15, 4)
	w.arch = 0.16 * sink - 0.12 * ring(t, LET, 16, 5) + 0.06 * ring(t, SAT, 15, 4.5) -- прогнулся посередине: нос и хвост вверх
	w.t2, w.t4 = 0.97 - 0.14 * sink + 0.04 * ring(t, LET, 13, 4), -0.66 - 0.1 * sink
	w.nose = 0.1 * sink + 0.15 * hill(t, SAT - 0.04, SAT + 0.06, SAT + 0.16, SAT + 0.4)
	w.jaw = 0.1 + 0.35 * sink + 0.2 * hill(t, LET, LET + 0.1, SAT, SAT + 0.2)
	w.A = V3(-0.15, 0.2 - 0.5 * sink + 0.3 * ring(t, LET, 14, 4), 0)
	w.C = V3(0.1, -0.4 * sink, 0)
	one.body.own.put = w
	one.body.own.rein = ease((t - 0.98) / 0.24)
	one.body.own.tuck = nil
	one.body.own.raise = (one.body.own.raise or 0) * (1 - ease(t / 0.12))
	return "offer", 0.1
end }
function Glaucus.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	local stand = one.doll.d.stand
	local seat = flip((b.body * CF(Glaucus.seat * b.s)).Position, side)
	local A0, A1 = V3(X, 0, Z), V3(X + 0.5, 0, Z)
	local lie = V3(seat.X - 0.85 * k, seat.Y + 0.72 * k - stand, Z) -- живот на спине зверя: едет вместе с ней вниз и вверх
	local hip: Vector3
	local v1 = V3(11, 12.5, 0)
	if t < JUMP then
		-- Присел и выпрямился уже со скоростью прыжка: без остановки перед отрывом.
		local deep = V3(0, -0.72 * k, 0)
		if t < 0.2 then
			hip = A0:Lerp(A1, 0.7 * ease(t / 0.2)) + deep * ease((t - 0.04) / 0.16)
		else
			local long = JUMP - 0.2
			local u = (t - 0.2) / long
			local u2, u3 = u * u, u * u * u
			hip = (A0:Lerp(A1, 0.7) + deep) * (2 * u3 - 3 * u2 + 1) + A1 * (3 * u2 - 2 * u3) + v1 * long * (u3 - u2)
		end
	elseif t < FLOP then
		local long = FLOP - JUMP
		local u = (t - JUMP) / long
		local u2, u3 = u * u, u * u * u
		hip = A1 * (2 * u3 - 3 * u2 + 1) + v1 * long * (u3 - 2 * u2 + u) + lie * (3 * u2 - 2 * u3) + V3(8, -6.5, 0) * long * (u3 - u2)
	elseif t < LET then
		hip = lie + V3(0.35 * ease((t - FLOP) / 0.14), -0.1 * hill(t, FLOP, DEEP, DEEP + 0.02, LET), 0)
		one.fly = hip
	else
		local from: Vector3 = one.fly or lie
		local long = SAT - LET
		local u = clamp((t - LET) / long, 0, 1)
		local u2, u3 = u * u, u * u * u
		hip = from * (2 * u3 - 3 * u2 + 1) + V3(0.4, 15, 0) * long * (u3 - 2 * u2 + u) + H * (3 * u2 - 2 * u3) + V3(0, -9, 0) * long * (u3 - u2)
	end
	local s = Stance.of({})
	s.hip = hip / k
	local prone = ease((t - JUMP - 0.02) / 0.2) * (1 - ease((t - LET + 0.02) / 0.26))
	local turn = (FACE + (COME - FACE) * (1 - ease((t + 0.02) / 0.26))) * (1 - ease((t - LET - 0.02) / 0.28))
	local sink = hill(t, FLOP, DEEP, DEEP + 0.02, LET)
	s.lean = V3(0.2 * hill(t, 0.08, 0.24, 0.3, 0.4) + 1.35 * prone, turn, 0)
	s.back = V3(0.3 * hill(t, 0.08, 0.24, 0.3, 0.42) - 0.28 * prone + 0.3 * sink, 0, 0) -- летит ласточкой, на желе обмяк
	s.look = V3(0, 0.5 * prone - 0.3 * sink, 0)
	-- Ноги: присел, оттолкнулся, вытянулись следом; в полёте развёл.
	local function floor(x: number, from: Vector3, yaw: number): Vector3
		return from + A(0, yaw, 0) * V3(0.5 * k * x, 0, 0)
	end
	local rf = Sea.step(t, floor(1, A0, COME), floor(1, A1, FACE), 0, 0.15, 0.3)
	local lf = Sea.step(t, floor(-1, A0, COME), floor(-1, A1, FACE), 0.1, 0.25, 0.3)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, turn, 0) * A(-1.4 * prone, 0, 0)
	local kick = 0.5 * sink
	local off = ease((t - JUMP + 0.03) / 0.09)
	local wide = ease((t - LET - 0.06) / 0.2)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local done = ease((t - SAT + 0.22) / 0.22)
	local function air(x: number, goal: Vector3): Vector3
		local trail = pel + spin * (V3(0.45 * x * (1 + 1.5 * wide), -2.1 + 0.35 * wide, 0.5 * kick + (if x < 0 then 0.1 else -0.1) - 0.3 * wide) * k * (stand / 3 / k))
		return trail:Lerp(goal, done)
	end
	rf = rf:Lerp(air(1, r0), off)
	lf = lf:Lerp(air(-1, l0), off)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.9 * prone + 0.3 * hill(t, LET, LET + 0.1, SAT - 0.1, SAT)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	-- Руки: мах, вперёд ласточкой, на желе раскинул, в полёте вверх, потом к рогам.
	local swing, dive, splay, up = hill(t, 0.06, 0.24, 0.28, 0.4), hill(t, JUMP - 0.02, JUMP + 0.12, FLOP, DEEP), hill(t, FLOP - 0.02, DEEP, DEEP + 0.03, LET + 0.06), hill(t, LET, LET + 0.14, SAT - 0.22, SAT - 0.04)
	for _, x in { "lh", "rh" } do
		(s :: any)[x] = V3(0.35, -1.7, -0.2):Lerp(V3(0.5, -1.4, 0.9), swing):Lerp(V3(0.45, 1.6, -0.6), dive):Lerp(V3(1.5, 0.35, -0.7), splay):Lerp(V3(1.0, 1.4, -0.1), up)
	end
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.14))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.38)
	s.back += V3(0.3 * give, 0, 0)
	s.look += V3(0, -0.2 * give, 0)
	local o: any = { step = t < 0.3 }
	local hold = ease((t - SAT + 0.06) / 0.14)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: перекинул ногу, слизень присел и желейным боком сдул его вбок; на прощание машет рукой
---------------------------------------------------------------------------
local OFF, LAND = 0.34, 0.72
local GO, TURN = V3(-7.3, 0, 0.3), 1.0
Glaucus.leave = { long = 1.16, off = OFF, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local w = open(side, ease(t / 0.2) * (1 - ease((t - 0.7) / 0.35)))
	local load = hill(t, 0.06, 0.22, 0.25, OFF)
	local x = if side < 0 then "L" else "R"
	w["C" .. x], w["c" .. x] = BACK * ease(t / 0.2), BACK2 * ease(t / 0.2) -- здесь встанет игрок: средний плавник отведён и держится так до самого ухода
	local past = ease((t - 0.45) / 0.3) -- передняя рука уже тянется вперёд: рядом приземляется игрок
	w["A" .. x], w["a" .. x] = ((w["A" .. x] or Vector3.zero) :: Vector3) + V3(-0.45, -0.35, 0) * past, ((w["a" .. x] or Vector3.zero) :: Vector3) + V3(-0.25, -0.1, 0) * past
	w.y += -0.16 * load + 0.24 * ring(t, 0.28, 12, 4)
	w.swell = -0.12 * load + 0.16 * ring(t, 0.28, 13, 4)
	w.roll = -side * (0.16 * load - 0.16 * hill(t, 0.27, OFF + 0.04, OFF + 0.1, 0.8)) -- поддал боком
	w.t2 = 0.97 - 0.12 * hill(t, 0.27, 0.42, 0.5, 0.9)
	w.jaw = 0.1 + 0.25 * hill(t, 0.3, 0.45, 0.9, 1.1)
	one.body.own.put, one.body.own.part = w, side
	one.body.own.rein = 1 - ease((t - 0.2) / 0.2)
	return "offer", 0.12
end }
function Glaucus.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * TURN, 0)
end
function Glaucus.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	if t < 0.26 then
		one.fly = H
	end
	H = one.fly or H
	local knees = one.doll.d.knees
	local P0 = H + V3(-0.45, 0.35, 0) * ease((t - 0.02) / 0.24)
	local hip: Vector3
	local down = V3(GO.X + 0.9, 0, GO.Z)
	if t < 0.26 then
		hip = P0
	else
		local long = LAND - 0.26
		local u = clamp((t - 0.26) / long, 0, 1)
		local u2, u3 = u * u, u * u * u
		hip = P0 * (2 * u3 - 3 * u2 + 1) + V3(-7, 15, 0) * long * (u3 - 2 * u2 + u) + down * (3 * u2 - 2 * u3) + V3(-6, if knees then -17 else -5, 0) * long * (u3 - u2)
		if t > LAND then
			local w = t - LAND
			hip = down + V3(-0.9 * (1 - exp(-6.6 * w)) / (1 - exp(-6.6 * (1.16 - LAND))), if knees then -17 * k * w * exp(-11 * w) * (1 - ease((w - 0.2) / 0.2)) else 0, 0)
		end
	end
	local turn = keys({ { 0, 0 }, { 0.1, 0.1 }, { 0.3, 1.2 }, { 0.6, 1.35 }, { 1.0, TURN } }, t)
	local s = Stance.of({})
	s.hip = hip / k
	local fly, dip = hill(t, 0.26, 0.4, 0.5, LAND - 0.02), hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.12, LAND + 0.34)
	s.lean = V3(-0.25 * fly + 0.2 * dip + 0.1 * hill(t, 0.05, 0.2, 0.24, 0.34), turn, 0)
	s.back = V3(-0.15 * fly + 0.28 * dip, 0, 0)
	s.look = V3(0.25 * hill(t, 0.05, 0.2, 0.4, 0.6), 0.2 * fly - 0.3 * hill(t, 0.5, 0.6, 0.7, 0.85), 0)
	local pel = hip + V3(0, one.doll.d.stand, 0)
	local spin = A(0, turn, 0)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function leg(x: number, from: Vector3, a: number, c: number, over: number, late: number): Vector3
		local tuck = pel + spin * (V3(0.42 * x, -1.55 - 0.35 * ease((t - 0.45) / 0.2), -1.0 + 0.9 * ease((t - 0.45) / 0.22)) * k)
		local out = from:Lerp(tuck, ease((t - a) / (c - a))) + V3(0, over * sin(pi * clamp((t - a) / (c - a), 0, 1)), 0)
		local first = down + A(0, 1.2, 0) * V3(0.5 * k * x, 0, 0)
		out = out:Lerp(first, ease((t - LAND + 0.13) / 0.13))
		out = Sea.step(t, out, V3(GO.X, 0, GO.Z) + A(0, TURN, 0) * V3(0.5 * k * x, 0, 0), late, late + 0.17, 0.3)
		return V3(out.X * x, max(0, out.Y), out.Z) / k
	end
	s.lf, s.rf = leg(-1, l0, 0.14, 0.36, 0, LAND + 0.1), leg(1, r0, 0.02, 0.28, 1.25, LAND + 0.22) -- правая идёт над холкой
	local toe = 0.35 * hill(t, 0.28, 0.4, 0.56, LAND)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local joy, calm = hill(t, 0.26, 0.4, 0.56, LAND + 0.06), ease((t - LAND - 0.12) / 0.26)
	s.lh = V3(0.6, -1.3, 0.4):Lerp(V3(1.15, 1.2, -0.1), joy):Lerp(V3(0.9, -0.7, -0.8), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s.rh = V3(0.6, -1.3, 0.4):Lerp(V3(1.05, 1.35, 0), joy):Lerp(V3(0.95, -0.6, -0.7), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s = Stance.mix(ride, s, ease(t / 0.14))
	local o: any = { step = t > 0.5 }
	local hold = 1 - ease((t - 0.14) / 0.1)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	end
	return s, o
end
-- Машет передней рукой, как ладонью, потом загребает прочь и ныряет.
function Glaucus.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	local x = if side < 0 then "L" else "R"
	local up = hill(t, 0.04, 0.3, 1.0, 1.22)
	local at, w, gone = Sea.leave(q, dt, 1.15, 24, 1.8, 0.75)
	local go = ease((t - 1.15) / 0.2)
	local put: any = {}
	swim(put, ((t - 1.15) * 1.35) % 1, go)
	local by = 1 - ease((t - 1.55) / 0.35)
	put["C" .. x], put["c" .. x] = (BACK - (put.C or Vector3.zero) * go) * by, (BACK2 - (put.c or Vector3.zero) * go) * by
	put.y = -0.12 * (1 - go) + 0.35 * go
	put.look, put.tilt, put.nose = -side * 0.8 * (1 - go), side * 0.2 * up, 0.1 * up
	put.roll = -side * 0.14 * up
	put.jaw = 0.1 + 0.25 * up
	-- Машет игроку; потом эта рука гребёт не сразу: держит её кверху, пока не отплыл.
	local clear = ease((t - 0.95) / 0.2) * (1 - ease((t - 1.5) / 0.3))
	put["A" .. x] = V3(-0.55, -0.9 + 0.16 * sin(t * 13), 0) * up + V3(-0.55 - ((put.A or Vector3.zero) :: Vector3).X * go, -0.75, 0) * clear * (1 - up)
	put["a" .. x] = V3(-0.2, -0.35 + 0.4 * sin(t * 13 - 0.9), 0) * up
	put.pitch = (put.pitch or 0) * go - 0.95 * ease((w - 0.12) / 0.45)
	b.own.put = put
	b.own.rein = 0
	if w > 0.24 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -3.4)).Position, 1.4)
		tools.hear(q.at.Position, "splat", 1.05, 0.5)
	end
	return at * CF(0, 1.8 * sin(pi * min(1, w * 2)) - 12 * ease((w - 0.25) / 0.75), 0), "away", 0.15, gone
end

---------------------------------------------------------------------------
-- Трюк: бревно
---------------------------------------------------------------------------
Glaucus.trick = { long = LONG, sound = 0.3, event = "big" }
-- OFF, DOWN: зверь перевернулся в прыжке, как блин, и шлёпнулся уже с седоком.
-- Вскочил на ноги; бревно перевернулось; три прыжка на пузе: отрыв и касание; от щекотки перевернулся обратно; шлёпнулся в седло.
local UP, R1, R2, HOP1, LAND1, HOP2, LAND2, BACK1, HOP3, OFF, BACK2, DROP, DOWN = 0.42, 0.5, 1.3, 1.4, 1.74, 1.95, 2.39, 2.5, 2.6, 2.76, 3.04, 3.08, 3.15
local function angle(t: number): number
	local function smooth(u: number): number
		u = clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end
	return -pi * (smooth((t - R1) / (R2 - R1)) + smooth((t - BACK1) / (BACK2 - BACK1)))
end
-- Пузо батут: прогнулось под ногами и в миг толчка отдаёт. 1: прогнулось до конца.
local function dent(t: number): number
	local function one(land: number, hop: number, power: number): number
		return power * (if t < hop then ease((t - land + 0.01) / 0.09) else max(0, 1 - ((t - hop) / 0.05)) ^ 2) -- вниз вместе с ним, вверх хлопком
	end
	if t < LAND1 - 0.01 then
		return 0.55 * hill(t, HOP1 - 0.16, HOP1 - 0.07, HOP1 - 0.06, HOP1 + 0.01)
	elseif t < LAND2 - 0.01 then
		return one(LAND1, HOP2 - 0.05, 0.8)
	end
	return one(LAND2, HOP3 - 0.05, 1)
end
local function pancake(t: number): number -- высота зверя в studs: подпрыгнул, пока переворачивался, поймал седока в воздухе, шлёпнулся и отыграл
	local G, L = workspace.Gravity, 0.085
	local v = G * (DOWN - OFF) / 2
	local y = 0
	if t < OFF then
		local u = clamp((t - OFF + 0.1) / 0.1, 0, 1)
		y = v * 0.1 * (u ^ 3 - u * u)
	elseif t < DOWN then
		y = G / 2 * (t - OFF) * (DOWN - t)
	else
		local q = t - DOWN
		y = if q < L then -v * q + v * q * q / (2 * L) else -v * L / 2 * exp(-5 * (q - L)) * cos(9 * (q - L))
	end
	local p = t - DROP -- поймал: спина подалась под ним
	if p > 0 then
		y -= if p < 0.05 then 31 * p - 310 * p * p else 0.775 * (1 - ease((p - 0.05) / 0.3))
	end
	return y
end
local function jelly(t: number, late: number): number -- что на пузе не держится, опаздывает: вниз провалилось пузо, а оно ещё наверху
	local all = 0
	for _, q in { { HOP1, -0.45 }, { LAND1, 0.8 }, { HOP2, -0.5 }, { LAND2, 1 } } do
		local u = t - q[1] - late
		if u > 0 then
			all += q[2] * exp(-6.5 * u) * sin(15 * u)
		end
	end
	return all * 1.5
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	i.own.turned = angle(t)
	local load = hill(t, 0.05, 0.3, 0.36, 0.56)
	local belly = ease((t - R2 + 0.25) / 0.25) * (1 - ease((t - BACK1 + 0.04) / 0.26))
	local give = dent(t)
	local plop = ring(t, DOWN, 14, 4)
	-- На спине выгнут мостом: голова и хвост на снегу, пузо вверху. Ударили по пузу, мост распрямился, голова и хвост подскочили.
	local hump = belly * (0.22 - 0.5 * give - 0.1 * jelly(t, 0))
	o.arch = -hump
	o.pitch = 0.02 - 0.04 * load + hump
	o.y = -0.12 - 0.14 * load + belly * (0.24 - 0.32 * give) + pancake(t) / (i.own.size or 3.7)
	o.swell = -0.1 * load + 0.14 * plop - 0.1 * give * belly
	o.perk = 2.6 * belly -- на спине рога вперёд, не в снег
	local itch = hill(t, LAND2 + 0.02, LAND2 + 0.08, BACK1 + 0.06, BACK1 + 0.2) -- щекотно
	o.look = 0.22 * belly * sin((t - R2) * 5) + 0.2 * itch * sin(t * 34)
	o.nose = 0.1 * load + 0.14 * belly + 0.2 * belly * jelly(t, 0.05)
	o.tilt = (o.tilt or 0) * (1 - belly) + 0.1 * itch * sin(t * 34 + 1)
	o.jaw = 0.1 + 0.18 * belly + 0.3 * give * belly + 0.2 * itch + 0.25 * hill(t, DROP, DROP + 0.1, LONG - 0.5, LONG - 0.2)
	-- Плавники раскинуты; пузо ухнуло, они взлетают позже него: сперва плечи, потом кисти, передние раньше задних.
	local push = hill(t, 0.3, 0.5, 0.6, 0.85)
	local wag = 0.1 * sin(t * 6)
	o.A = V3(-0.15 + 0.1 * load, 0.2 + 0.5 * push + belly * (-0.3 + wag - 0.55 * jelly(t, 0.03)), 0)
	o.a = V3(0, 0.1 - 0.6 * belly * jelly(t, 0.09), 0)
	o.C = V3(0.1, 0.4 * push + belly * (-0.15 + wag - 0.5 * jelly(t, 0.05)), 0)
	o.c = V3(0.1, -0.5 * belly * jelly(t, 0.11), 0)
	o.D = V3(0.2, 0.3 * push + belly * (wag - 0.45 * jelly(t, 0.07)), 0)
	o.d = V3(0.1, -0.45 * belly * jelly(t, 0.13), 0)
	o.t1, o.t2, o.t3, o.t4 = 0.03 - 0.1 * belly * jelly(t, 0.05), 0.97 - 0.1 * belly - 0.16 * belly * jelly(t, 0.1), 0.92 - 0.2 * belly * jelly(t, 0.16), -0.66 + 0.1 * belly * sin(t * 4 - 0.8) - 0.26 * belly * jelly(t, 0.22)
	-- Переворачивается обратно с прыжка: хвост вытянут вдоль снега и на спине, и на пузе, иначе махнул бы перед самой камерой.
	local taut = math.cos(angle(t + 0.06)) * hill(t, BACK1 - 0.08, BACK1 + 0.1, DROP - 0.1, DROP + 0.3)
	o.t1, o.t2, o.t3, o.t4 = o.t1 + 0.3 * taut, o.t2 + 0.2 * taut, o.t3 + 0.2 * taut, o.t4 + 0.5 * taut
	local flank = sin(angle(t + 0.1)) ^ 2 * hill(t, BACK1 - 0.1, BACK1, BACK2, BACK2 + 0.05)
	o.t2, o.t3, o.t4 = o.t2 - 0.5 * flank, o.t3 - 0.5 * flank, o.t4 - 0.5 * flank
	o.ty = 0.2 * belly * sin(t * 4)
	o.curl *= math.cos(angle(t)) ^ 2 -- на боку калачик встал бы столбом перед камерой: на повороте хвост вытянут
end
local function far(t: number): number -- сколько шагов пробежал по бревну
	return min(abs(angle(t)), pi) * 1.85
end
function Glaucus.stunt(one: any, u: number, s: any, hands: any, _: number, tools: any)
	local b, k, t, hits = one.body, one.doll.k, u * LONG, one.hits
	if t < 0.25 then
		hits.turn1, hits.turn2, hits.bob1, hits.bob2, hits.plop = false, false, false, false, false
		one.fly, one.flyT, one.sit0 = nil, nil, s.hip * k
	end
	local on = ease((t - UP + 0.12) / 0.18) * (1 - ease((t - DROP + 0.05) / 0.06)) -- на ногах
	b.own.rein = 1 - ease((t - 0.3) / 0.16) * (1 - ease((t - DROP - 0.05) / 0.2))
	local function once(name: string, when: number): boolean
		if t > when and not hits[name] then
			hits[name] = true
			return true
		end
		return false
	end
	local base: CFrame = one.at
	if once("turn1", R1) or once("turn2", BACK1) then
		tools.hear(base.Position, "whoosh", 0.9, 0.5)
		for _, x in { -1, 1 } do
			Fx.burst(base * CF(2 * x, 0.2, -1) * A(0, -x * pi / 2, 0) * A(-0.6, 0, 0), 8, SPRAY)
		end
	end
	for n, at in { LAND1, LAND2 } do
		if once("bob" .. n, at) then
			tools.hear(base.Position, "boing", 0.85 + 0.15 * n, 0.6)
			Kit.hit(b, 0.8 * n * b.s)
			for x = 0, 3 do
				Fx.burst(base * CF(0, 4.6, 0.3) * A(0, x * pi / 2, 0) * A(0.5, 0, 0), 5, JELLY)
			end
		end
	end
	if once("plop", DOWN) then
		tools.hear(base.Position, "splat", 0.9, 0.7)
		flop(b, base, 1, tools, true)
	end
	if on <= 0 then
		local joy = hill(t, DROP + 0.15, DROP + 0.35, LONG - 0.3, LONG - 0.05)
		local pump = abs(sin((t - DROP) * 9))
		s.back += V3(0.3 * hill(t, DROP - 0.02, DROP + 0.1, DROP + 0.14, DROP + 0.4) - 0.15 * joy, 0, 0.06 * joy * sin(t * 9))
		s.look += V3(0, 0.15 * joy, 0)
		hands.rh = { free = max(joy, if t > DROP - 0.3 then 1 - ease((t - DROP - 0.05) / 0.15) else 0) }
		hands.lh = { free = if t > DROP - 0.3 then 1 - ease((t - DROP) / 0.15) else 0 }
		s.rh = s.rh:Lerp(V3(0.55, 1.45 + 0.3 * pump, -0.1), joy)
		return
	end
	-- Стоит на теле: его верх под ногами, как бы оно ни повернулось. Бежит лицом вбок: бревно уходит из-под ног назад.
	local turned = (b.own.spin or 0) :: number
	local c, n = cos(turned), sin(turned)
	local r = ((if c > 0 then 0.39 else 0.53) * c * c + 0.5 * n * n) * b.s
	local hub: Vector3 = (b.body * CF(V3(0, 0.96, 0.15) * b.s)).Position
	local floor = V3(hub.X, hub.Y + r, hub.Z)
	local squat = 0.28
	local fast = (far(t + 0.03) - far(t - 0.03)) * 8
	local run = clamp(fast, 0, 1) * (1 - ease((t - BACK1) / 0.05))
	local sway = sin(t * 7) * (0.5 + 0.5 * run) * (1 - ease((t - HOP1 + 0.2) / 0.2))
	-- Таз: на пузе от ступней, в воздухе по дуге с настоящей тяжестью.
	local G = workspace.Gravity
	local sit: Vector3 = (one.sit0 or s.hip * k) + V3(0, pancake(DROP), 0) -- где будет спина, когда зверь довернётся
	if t > BACK2 - 0.12 then
		sit = sit:Lerp(s.hip * k + V3(0, pancake(DROP) - pancake(min(t, DROP)), 0), ease((t - BACK2 + 0.12) / 0.15))
	end
	local hit1, hit2 = G * (LAND1 - HOP1) / 2, G * (LAND2 - HOP2) / 2
	local out3 = Sea.kick(floor.Y - squat * k, sit.Y, DROP - HOP3)
	local hip: Vector3
	local air, e = true, 0 -- в воздухе; какая доля полёта прошла
	local low = 0
	if t < HOP1 then
		air = false
		low = Sea.squat(9, HOP1 - t, 0, hit1) * ease((t - HOP1 + 0.26) / 0.16)
	elseif t < LAND1 then
		hip, e = Sea.arc(one.fly or floor, floor - V3(0, squat * k, 0), t - (one.flyT or HOP1), LAND1 - (one.flyT or HOP1))
	elseif t < HOP2 then
		air = false
		low = Sea.squat(t - LAND1, HOP2 - t, hit1, hit2)
	elseif t < LAND2 then
		hip, e = Sea.arc(one.fly or floor, floor - V3(0, squat * k, 0), t - (one.flyT or HOP2), LAND2 - (one.flyT or HOP2))
	elseif t < HOP3 then
		air = false
		low = Sea.squat(t - LAND2, HOP3 - t, hit2, out3)
	else
		hip, e = Sea.arc(one.fly or floor, sit, t - (one.flyT or HOP3), DROP - (one.flyT or HOP3))
	end
	if air or t < HOP1 - 0.16 then
		one.belly = hub.Y -- пузо без груза
	end
	if not air then
		-- Ноги и пузо гасят удар вместе: таз опускается на low, сколько просело пузо, столько не досталось ногам.
		hip = V3(hub.X - 0.05 * sway, (one.belly or hub.Y) + r - squat * k - low, hub.Z) + V3(0, 0.5 * hill(t, UP - 0.16, UP, UP + 0.02, UP + 0.16), 0)
		one.fly, one.flyT = hip, t
	end
	-- Лицом вбок; второй прыжок с полным оборотом; на третьем доворачивается вперёд.
	local spin2 = if t > HOP2 then ease((t - HOP2 + 0.03) / (LAND2 - HOP2 - 0.03)) else 0
	local turn3 = ease((t - HOP3) / 0.42)
	local face = pi / 2 * ease((t - UP + 0.1) / 0.2) - 2 * pi * spin2 - pi / 2 * turn3
	local first = if t > HOP1 and t < LAND1 then hill(e, 0, 0.35, 0.6, 1) else 0
	local second = if t > HOP2 and t < LAND2 then hill(e, 0, 0.25, 0.7, 1) else 0
	local third = if t > HOP3 then hill(e, 0, 0.3, 0.55, 0.95) else 0
	local deep = if air then 0 else clamp(low / 2, 0, 1)
	local st: any = Stance.of({})
	st.hip = hip / k
	st.lean = V3(0.06 + 0.1 * run + 0.16 * deep - 0.22 * third, near(face), 0.07 * sway)
	st.back = V3(0.12 + 0.08 * run + 0.42 * deep - 0.16 * first + 0.3 * third, 0, 0.1 * sway)
	st.look = V3(0, -0.35 * run + 0.12 * (1 - run) - 0.3 * deep - 0.35 * third, 0)
	local stand = one.doll.d.stand
	local pel = hip + V3(0, stand, 0)
	local way = A(0, face, 0)
	local step = far(t)
	local function foot(x: number): Vector3
		local down: Vector3
		do
			local f = (step / 2 + (if x < 0 then 0 else 0.5)) % 1
			local along, high = 0, 0
			if f < 0.5 then
				along = 0.48 - 1.9 * f * 0.5 * 1.01
			else
				local w = (f - 0.5) / 0.5
				along, high = -0.48 + 0.96 * ease(w), 0.55 * sin(pi * w)
			end
			along *= run
			local p = way * V3(0.42 * k * x, 0, -along)
			down = V3(hub.X + p.X, hub.Y + sqrt(max(0.04, r * r - min(r * r, p.X * p.X) * 0.8)) + high * run, hub.Z + p.Z)
		end
		if t < HOP1 then
			return down
		end
		-- В воздухе: первый раз звездой, второй столбиком с поджатыми ногами, третий дрыгает и раскидывает ноги под седло.
		local wild = 0.5 * third * sin(t * 24 + (if x < 0 then 0 else pi))
		local q = pel + way * A(-st.lean.X, 0, 0) * (V3((0.42 + 0.95 * first - 0.16 * second + 0.5 * third) * x, -2.72 + 0.35 * first + 0.95 * second + 0.9 * third, 0.1 * second - 0.55 * third + wild) * (stand / 3))
		local held = if air then (if t > HOP3 then 1 - ease(e / 0.14) else max(1 - ease(e / 0.14), ease((e - 0.84) / 0.16))) else 1
		q = q:Lerp(down, held)
		return if t > HOP3 then q:Lerp(if x < 0 then V3(-s.lf.X, s.lf.Y, s.lf.Z) * k else s.rf * k, ease((e - 0.55) / 0.42)) else q
	end
	local rf, lf = foot(1), foot(-1)
	st.lf, st.rf = V3(-lf.X, lf.Y, lf.Z) / k, V3(rf.X, rf.Y, rf.Z) / k
	local toe = if air then 0.55 * clamp(min(e, 1 - e) * 7, 0, 1) else 0
	st.lt, st.rt = V3(near(face), toe, 0), V3(-near(face), toe, 0)
	-- Руки: канатоходец; замах вниз и взмах вверх; в обороте прижаты к груди; от неожиданности мельница.
	local mill = t * 15
	local swing = ease((t - HOP1 + 0.3) / 0.12) -- перебирать кончил
	local lh, rh = V3(1.45, 0.1 + 0.35 * sway + 0.3 * run * sin(mill), -0.2 + 0.3 * run * cos(mill)), V3(1.45, 0.1 - 0.35 * sway + 0.3 * run * sin(mill + 2), -0.2 + 0.3 * run * cos(mill + 2))
	local function arms(x: number): Vector3
		local a = V3(0.95, -0.75, 0.55) -- отведены назад: замах
		a = a:Lerp(V3(1.15, 1.25, -0.15), max(first, if t > LAND1 and t < HOP2 - 0.07 then 0.5 * (1 - deep) else 0))
		a = a:Lerp(V3(0.35, -0.55, -0.85), second)
		if t > HOP2 - 0.02 and t < LAND2 then
			a = a:Lerp(V3(1.3, 0.9, -0.2), ease((e - 0.72) / 0.2))
		elseif t >= LAND2 and t < HOP3 then
			a = a:Lerp(V3(1.3, 0.9, -0.2), 1 - ease((t - LAND2) / 0.12))
		end
		return a:Lerp(V3(1.2, 0.75 + 0.6 * sin(t * 21 + x), -0.5 * cos(t * 21 + x)), third)
	end
	one.armL = Sea.soft(one, "armL", t, lh:Lerp(arms(-1), swing), 26)
	one.armR = Sea.soft(one, "armR", t, rh:Lerp(arms(1), swing), 26)
	st.lh, st.rh = one.armL, one.armR
	local m = Stance.mix(table.clone(s), st, on)
	for key, v in m :: any do
		s[key] = v
	end
	hands.lh, hands.rh = { free = 1 }, { free = 1 }
end
function Glaucus.thud(one: any, power: number, tools: any)
	flop(one.body, one.at, min(0.3, 0.12 * power), tools) -- прогиб от прыжка уже дал корпус, здесь только шлепок
end

return Glaucus :: Kit.Look
