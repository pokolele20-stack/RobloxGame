--!strict
-- Трицератопс-купол. Выламывается из сугроба перед игроком, последним раскрывает воротник, отряхивается, подставляет рога и кивком забрасывает его к себе на спину.
-- Бег носорожий, тяжёлый: шея опущена, морда и рога смотрят вперёд, воротник всегда стоит над шеей веером и отклонён назад. На бегу его сдувает сильнее, у стоящего он круче.
-- Характер верхом: живая скала с радугой вместо щита. Каждый шаг слышно телом: плечо проседает под опорой, голова кивает следом, лучи воротника догоняют.
-- Прыжок: присел, оттолкнулся задними, сел на передние, потом на задние. Главный миг трюка: встал во весь рост, ударил передними, и от ног по снегу расходится купол света. Седок всё время в седле: держится, подскочил, плюхнулся обратно и вскинул руку.
-- Числа в мерках модели (assets/models/prism_ceratops.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Heave = require(script.Parent.Heave)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local TALL = 14.6 -- самый большой из верховых: холка выше мамонта, корпус шире и длиннее
local BIG = TALL / 9.1 -- числа в studs подобраны на высоте 9,1
local Cera: any = {
	height = TALL, run = 34, nose = 15.5, zoom = 29, close = 0.9, bounce = 12, start = 0, turn = 0.66, spring = 0.82, room = 28, back = true, bye = true, fidget = true, print = 1.2, tread = 0.3, off = 9.9, early = 1.5,
	seat = V3(0, 13.65, -0.5), grip = { V3(1.16, 15.5, -2.3), V3(1.12, 15.25, -2.2) }, wide = 2.5 * BIG, hang = V3(2.45, -1.15, 0.15),
	pad = { { -0.5, 14.52, -2.10, 1.00 }, { -0.17, 14.52, -2.10, 1.00 }, { 0.17, 14.52, -2.10, 1.00 }, { 0.5, 14.52, -2.10, 1.00 }, { -0.5, 13.32, -1.83, 1.00 }, { -0.17, 13.32, -1.83, 1.00 }, { 0.17, 13.32, -1.83, 1.00 }, { 0.5, 13.32, -1.83, 1.00 }, { -0.5, 13.86, -1.56, 1.00 }, { -0.17, 13.86, -1.56, 1.00 }, { 0.17, 13.86, -1.56, 1.00 }, { 0.5, 13.86, -1.56, 1.00 }, { -0.5, 13.86, -1.29, 1.00 }, { -0.17, 13.86, -1.29, 1.00 }, { 0.17, 13.86, -1.29, 1.00 }, { 0.5, 13.86, -1.29, 1.00 }, { -0.5, 13.86, -1.02, 1.00 }, { -0.17, 13.86, -1.02, 1.00 }, { 0.17, 13.86, -1.02, 1.00 }, { 0.5, 13.86, -1.02, 1.00 }, { -0.5, 13.86, -0.75, 1.00 }, { -0.17, 13.86, -0.75, 1.00 }, { 0.17, 13.86, -0.75, 1.00 }, { 0.5, 13.86, -0.75, 1.00 }, { -0.5, 13.86, -0.48, 1.00 }, { -0.17, 13.86, -0.48, 1.00 }, { 0.17, 13.86, -0.48, 1.00 }, { 0.5, 13.86, -0.48, 1.00 }, { -0.5, 13.86, -0.21, 1.00 }, { -0.17, 13.86, -0.21, 1.00 }, { 0.17, 13.86, -0.21, 1.00 }, { 0.5, 13.86, -0.21, 1.00 }, { -0.5, 13.86, 0.06, 1.00 }, { -0.17, 13.86, 0.06, 1.00 }, { 0.17, 13.86, 0.06, 1.00 }, { 0.5, 13.86, 0.06, 1.00 }, { -0.5, 13.86, 0.33, 1.00 }, { -0.17, 13.86, 0.33, 1.00 }, { 0.17, 13.86, 0.33, 1.00 }, { 0.5, 13.86, 0.33, 1.00 }, { -0.5, 12.80, 0.60, 0.00 }, { -0.17, 12.80, 0.60, 0.00 }, { 0.17, 12.80, 0.60, 0.00 }, { 0.5, 12.80, 0.60, 0.00 }, { -0.5, 12.84, 0.87, 0.00 }, { -0.17, 12.84, 0.87, 0.00 }, { 0.17, 12.84, 0.87, 0.00 }, { 0.5, 12.84, 0.87, 0.00 }, { -0.5, 12.87, 1.14, 0.00 }, { -0.17, 13.05, 1.14, 0.00 }, { 0.17, 13.05, 1.14, 0.00 }, { 0.5, 12.87, 1.14, 0.00 }, { -0.5, 12.90, 1.41, 0.00 }, { -0.17, 13.08, 1.41, 0.00 }, { 0.17, 13.08, 1.41, 0.00 }, { 0.5, 12.90, 1.41, 0.00 }, { -0.5, 12.93, 1.68, 0.00 }, { -0.17, 12.96, 1.68, 0.00 }, { 0.17, 12.96, 1.68, 0.00 }, { 0.5, 12.93, 1.68, 0.00 }, { -0.5, 12.97, 1.95, 0.00 }, { -0.17, 12.97, 1.95, 0.00 }, { 0.17, 12.97, 1.95, 0.00 }, { 0.5, 12.97, 1.95, 0.00 }, { -0.5, 12.92, 2.22, 0.00 }, { -0.17, 12.92, 2.22, 0.00 }, { 0.17, 12.92, 2.22, 0.00 }, { 0.5, 12.92, 2.22, 0.00 } },
	push = 3, loft = 0.28, near = 0.94, firm = true, touch = 0.55, settle = 0.16,
	legs = { LegFL = { tip = 1.7, heel = 1.2 }, LegFR = { tip = 1.7, heel = 1.2 }, LegBL = { tip = 2.1, heel = 0.7 }, LegBR = { tip = 2.1, heel = 0.7 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.28 + 0.07 * v end, duty = 0.66, high = { F = 1.3, B = 1.0 }, curl = { F = 0.7, B = 0.45 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.5 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 0.66 + 0.0195 * v end, duty = 0.44, high = { F = 1.7, B = 1.3 }, curl = { F = 0.95, B = 0.6 }, off = { LegFL = 0, LegBR = 0.05, LegFR = 0.5, LegBL = 0.55 }, hit = 0.7 } },
		{ name = "gallop", gait = { from = 27, rate = function(v) return 0.9 + 0.011 * v end, duty = 0.32, high = { F = 2.0, B = 1.7 }, curl = { F = 1.2, B = 0.7 }, off = { LegBL = 0, LegBR = 0.13, LegFL = 0.4, LegFR = 0.54 }, hit = 1 } },
	},
	-- Живой шаг: опора, толчок и вынос подобраны к пути таза и плеч (tools/preview/gait.py)
	stride = {
		walk = { B = { roll0 = 0.0664, flat = 0.487, from = 0.348, sl = 0.185, ext = 0.951, swing = { { -0.1, V3(0.936, -3.08, 4.21) }, { 0, V3(0.616, -4.15, 4.38) }, { 0.337, V3(1.33, -3.14, 4.17) }, { 0.712, V3(0.492, -4.14, 1.43) }, { 0.819, V3(0.246, -4.16, 1.07) }, { 0.91, V3(-0.135, -4.09, 0.739) }, { 1, V3(0.0664, -4.98, -0.00407) }, { 1.1, V3(-0.136, -4.01, 1.4) } } }, F = { roll0 = 0.315, flat = 0.6, from = 0.169, sl = -0.0295, ext = 0.906, swing = { { -0.1, V3(1.44, -3.63, 3.08) }, { 0, V3(1.11, -5.28, 2.57) }, { 0.242, V3(1.54, -3.93, 3.87) }, { 0.519, V3(1.13, -3.8, 2.51) }, { 0.786, V3(0.521, -5.01, 1.33) }, { 0.91, V3(-0.342, -4.68, -0.327) }, { 1, V3(0.315, -5.31, -1.79) }, { 1.1, V3(-0.344, -4.32, 0.27) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.529, from = 0.286, sl = 0.0562, ext = 0.954, swing = { { -0.1, V3(0.665, -2.54, 4.67) }, { 0, V3(0.804, -4.6, 3.94) }, { 0.208, V3(1.7, -3.03, 4.19) }, { 0.451, V3(1.52, -2.84, 2.63) }, { 0.662, V3(0.701, -3.84, 1.23) }, { 0.91, V3(-0.341, -4.71, 1.06) }, { 1, V3(0.02, -5.03, -1.62) }, { 1.1, V3(-0.341, -3.91, 3.04) } } }, F = { roll0 = 0.0798, flat = 0.597, from = 0.239, sl = -0.464, ext = 0.904, swing = { { -0.1, V3(1.3, -3.1, 0.337) }, { 0, V3(1.17, -5.19, 2.89) }, { 0.297, V3(1.73, -3.55, 3.48) }, { 0.433, V3(1.42, -3.51, 2.8) }, { 0.721, V3(0.385, -4.8, 0.731) }, { 0.91, V3(-0.621, -4.04, -0.196) }, { 1, V3(0.0798, -5.1, -2.54) }, { 1.1, V3(-0.622, -3.33, 1.69) } } } },
		gallop = { B = { roll0 = 0.02, flat = 0.564, from = 0.29, sl = 0.0466, ext = 0.953, swing = { { -0.1, V3(-0.778, -0.597, 5.81) }, { 0, V3(0.643, -3.12, 5.17) }, { 0.231, V3(1.27, -2.61, 4.54) }, { 0.494, V3(0.848, -2.64, 3.05) }, { 0.734, V3(-0.394, -4.1, 1.3) }, { 0.91, V3(-0.974, -2.71, 1.39) }, { 1, V3(0.02, -4.24, -2.02) }, { 1.1, V3(-0.975, -1.84, 5.35) } } }, F = { roll0 = 0.02, flat = 0.506, from = 0.497, sl = 0.29, ext = 0.969, swing = { { -0.1, V3(-0.976, -2.41, 4.91) }, { 0, V3(0.594, -3.48, 4.86) }, { 0.267, V3(1.57, -3.09, 4.76) }, { 0.526, V3(1.12, -3.3, 2.22) }, { 0.756, V3(0.152, -3.94, -0.0369) }, { 0.91, V3(-0.451, -4.19, -0.889) }, { 1, V3(0.02, -4.84, -2.13) }, { 1.1, V3(-0.452, -3.46, 2.62) } } } },
	},
	soft = { Tail = { 1.1, 0.4, 0.25 }, Tail2 = { 1.3, 0.35, 0.35 }, Tail3 = { 1.6, 0.3, 0.45 } },
	poses = {},
}
local P = Cera.poses

-- Воротник: тринадцать лучей. back: на сколько он отклонён назад от вертикали мира, куда бы ни кивнула голова; cone: сколько из этого каждый луч берёт сам, как чаша; press: прижат к шее, 1 лежит на ней; ripple пускает волну от верхнего луча к нижним.
local RAY: { { name: string, axis: Vector3, i: number, side: number } } = {}
for i, letter in { "A", "B", "C", "D", "E", "F", "G" } do
	for _, side in if i == 1 then { 0 } else { -1, 1 } do
		local a = math.rad(18.5) * (i - 1)
		table.insert(RAY, { name = "Frill" .. letter .. (if side == 0 then "" elseif side < 0 then "L" else "R"), axis = V3(-cos(a), side * sin(a), 0), i = i - 1, side = side })
		Cera.soft[RAY[#RAY].name] = { 3.2, 0.38, 0.12 }
	end
end
local REST, BACK, CONE = 0.096, 0.42, 0.2 -- верхний луч в покое модели отклонён на столько, обычный наклон и доля чаши, радианы
local TIP = { V3(0, 10.36, 0.99), V3(3.31, 9.54, 0.79), V3(6.06, 7.75, 0.24), V3(7.95, 5.27, -0.57), V3(8.83, 2.41, -1.51), V3(8.64, -0.48, -2.46), V3(7.46, -3.05, -3.3) } -- кончик луча от его кости
local HUES = { "FF3B55", "FF8A1F", "FFD21F", "4FD63A", "16C9B0", "2F8DFF", "8A3DFF" }
local lights: any, skid: any = nil, nil
local function press(t: number): number -- нога приняла вес: быстро просело, медленнее отпустило
	local x = max(0, t) / 0.07
	return (x * exp(1 - x)) ^ 2
end
-- Всё, что копится от кадра к кадру: сколько секунд назад ударила каждая нога, где каждый луч, когда приземлился и когда встал.
local function live(b: any): any
	local e = b.cera
	if not e then
		e = { hit = {}, ray = {}, aim = {}, v = {}, land = 9, pow = 0, fan = 9, top = 0 }
		b.cera = e
	end
	return e
end
function Cera.finish(o: any, b: any, dt: number)
	local e, own = live(b), b.own
	local sat = own.sat or 0 -- седок упал в седло: спина проседает с его скоростью, а не останавливает его
	if sat > 0 then
		o.y = (o.y or 0) - 31 / b.s * sat * exp(-sat / 0.088)
	end
	local speed: number = b.info.speed
	local heavy = 0.45 + 0.55 * clamp(speed / Cera.run, 0, 1)
	local function add(key: string, x: number)
		o[key] = (o[key] or 0) + x
	end
	-- Вес: плечо над опорой проседает, тело кренится к ней, голова кивает чуть позже.
	for name, since in e.hit do
		since += dt
		e.hit[name] = since
		if since < 0.6 then
			local side = if string.sub(name, 5, 5) == "L" then -1 else 1
			local w, late = press(since) * heavy, press(since - 0.06) * heavy
			if string.sub(name, 4, 4) == "F" then
				add("y", -0.3 * w)
				add("pitch", -0.016 * w)
				add("roll", -0.02 * side * w)
				add("twist", -0.035 * side * w)
				add("neck", -0.07 * late)
				add("nose", -0.03 * late)
				add("tilt", -0.03 * side * late)
			else
				add("y", -0.2 * w)
				add("pitch", 0.012 * w)
				add("roll", -0.014 * side * w)
			end
		end
	end
	-- Приземлился: сначала приняли передние, потом сел зад, голова кивнула последней.
	local was: number = e.land
	e.land += dt
	local l: number, pow: number = e.land, e.pow
	if l < 1.2 then
		local fore, hind, nod = hill(l, 0, 0.09, 0.12, 0.5), hill(l, 0.08, 0.2, 0.23, 0.7), hill(l, 0.05, 0.17, 0.2, 0.62)
		add("y", -(0.75 * fore + 0.85 * hind) * pow)
		add("pitch", (-0.075 * fore + 0.06 * hind) * pow)
		add("neck", -0.2 * nod * pow)
		o.back = (o.back or BACK) + (0.28 * hill(l, 0, 0.06, 0.08, 0.24) - 0.2 * hill(l, 0.1, 0.24, 0.3, 0.8)) * pow -- лучи доезжают вниз позже головы, потом их выбрасывает вверх
		if was < 0.11 and l >= 0.11 and e.heavy then
			local heavy: any = e.heavy
			heavy()
		end
	end
	-- Встал после бега: воротник раскрывается веером, и по лучам бежит свет.
	e.top = max(speed, e.top - 9 * dt)
	if speed < 5 and e.top > 15 then
		e.top, e.fan = 0, 0
		if not own.flash then
			own.flash, own.shine = -0.12, 0.55
		end
	end
	e.fan += dt
	o.back = (o.back or BACK) - 0.24 * hill(e.fan, 0, 0.3, 0.75, 1.6)
	-- Кивнула голова, и воротник отклоняется назад на столько же: вперёд он не ложится никогда.
	local arch = o.arch or 0
	local bx = b.tilt + (o.pitch or 0) - arch / 2 + (o.chest or 0)
	local nod = (o.nose or 0) + 0.15 * (0.65 * bx + (o.neck or 0))
	local turn = nod - (e.nod or nod) -- сам кивок лучи отдают сразу, пружине достаётся только хвостик: иначе на рывке головы они отстали бы на полкруга
	e.nod = nod
	local cone, press = o.cone or CONE, max(o.press or 0, own.press or 0)
	local lay = clamp((o.back or BACK) - REST - nod - cone, -0.25, 1.5)
	local swing = clamp(b.spin[1] * 0.2, -0.42, 0.42)
	local t = b.t
	for k, q in RAY do
		local bow = sin(math.rad(18.5) * q.i)
		local hug = lay * cos(math.rad(18.5) * q.i) + cone
		local goal = -(hug + (1.25 - hug) * press) + (o.ripple or 0) * sin(o.flow - 0.75 * q.i) - q.side * swing * bow
		if (own.duck or 0) ~= 0 then
			goal -= (own.duck or 0) * max(0, 1 - q.i / 3)
		end
		-- Верхний луч идёт первым, нижние по очереди за ним, каждый с отмашкой.
		local aim = (e.aim[k] or goal) + (goal - (e.aim[k] or goal)) * (1 - exp(-dt / (0.015 + 0.03 * q.i)))
		aim += 0.9 * turn * cos(math.rad(18.5) * q.i) * (1 - press)
		e.aim[k] = aim
		e.ray[k] = (e.ray[k] or aim) + 0.85 * turn * cos(math.rad(18.5) * q.i) * (1 - press)
		local x: number, v: number, w = e.ray[k] or aim, e.v[k] or 0, 24 - 1.7 * q.i
		local n = max(1, math.ceil(dt / 0.012))
		for _ = 1, n do
			v += ((aim - x) * w * w - v * 1.25 * w) * dt / n
			x += v * dt / n
		end
		e.ray[k], e.v[k] = x, v
		local rx, ry, rz = CFrame.fromAxisAngle(q.axis, x + 0.03 * sin(t * 1.3 - 0.5 * q.i + q.side)):ToEulerAnglesXYZ()
		o[q.name] = V3(rx, ry, rz)
	end
	lights(b, dt)
	if e.skid then
		skid(b, e, dt)
	end
end

-- Хвост: lift поднимает, sway качает, волна идёт от корня к кончику.
local function tail(o: Kit.Pose, lift: number, sway: number, t: number)
	o.Tail = V3(-lift + 0.03 * sin(t * 1.7), sway * sin(t), 0)
	o.Tail2 = V3(-lift * 0.6 + 0.04 * sin(t * 1.7 - 0.8), sway * 1.1 * sin(t - 0.8), 0)
	o.Tail3 = V3(-lift * 0.5 + 0.05 * sin(t * 1.7 - 1.6), sway * 1.3 * sin(t - 1.6), 0)
end
-- Наклон вокруг таза, а не груди: зад остаётся, где стоит. dy, dz: куда при этом сдвинут таз.
local HIP, HINGE = V3(0, 8.2, 6), V3(0, 9, 1)
local function rear(o: Kit.Pose, a: number, dy: number, dz: number)
	local p = HIP - HINGE
	o.pitch = (o.pitch or 0) + a
	o.y = (o.y or 0) + p.Y - (p.Y * cos(a) - p.Z * sin(a)) + dy
	o.z = (o.z or 0) + p.Z - (p.Y * sin(a) + p.Z * cos(a)) + dz
end

-- Стоит: глубокий вдох, переминается, голова тяжело ходит, по воротнику изредка пробегает волна.
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.45), sin(t * 0.57)
	o.x, o.y, o.roll = 0.24 * lean, -0.3 + 0.07 * breath, -0.02 * lean
	o.arch, o.pitch = 0.012 * breath, 0.01 * sin(t * 0.7)
	o.swell = 0.05 * (1 + breath)
	local glance = sin(t * 0.49) + 0.55 * sin(t * 1.13 + 2)
	local aside = clamp(1.6 * sin(t * 0.31 + 0.6), -1, 1) -- подолгу держит голову вбок: виден профиль, рога и веер
	o.neck = -0.2 + 0.04 * breath + 0.06 * sin(t * 0.41)
	o.nose, o.look, o.tilt = -0.05 + 0.05 * sin(t * 0.63 + 1), 0.36 * aside + 0.1 * glance, 0.1 * aside + 0.05 * sin(t * 0.8)
	o.jaw = 0.05 + 0.05 * max(0, sin(t * 0.9)) ^ 4
	o.back, o.cone = 0.4 + 0.035 * sin(t * 1.45 - 0.6), 0.16 + 0.03 * breath -- дышит вместе с грудью, чуть позже неё
	o.ripple, o.flow = 0.12 * max(0, sin(t * 0.52)) ^ 6, t * 7
	tail(o, 0.03, 0.2, t * 0.95)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.25 + 0.12 * wave(p, 0.1, 2)
	o.pitch, o.roll = 0.02 * wave(p, 0.2, 2), -0.04 * wave(p, 0.97)
	o.BL, o.BR, o.FL, o.FR = V3(0.4, 0, 2.38), V3(0.4, 0, 2.38), V3(0, 0, 2.45), V3(0, 0, 2.45)
	o.x, o.bend = 0.2 * wave(p, 0.94), 0.07 * wave(p, 0.28) -- тело переходит над той стороной, что держит
	o.neck, o.nose = -0.26 + 0.07 * wave(p, 0.36, 2), -0.06 + 0.035 * wave(p, 0.42, 2)
	o.look, o.tilt = -0.06 * wave(p, 0.3), 0.04 * wave(p, 0.1)
	o.jaw, o.ripple, o.flow = 0.05, 0.03, TAU * p * 2
	o.back, o.cone = 0.44 + 0.05 * wave(p, 0.5, 2), 0.18 -- лучи опаздывают за кивком
	tail(o, 0.08, 0.2, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.6 + 0.24 * wave(p, 0.45, 2)
	o.pitch, o.roll = -0.03 + 0.055 * wave(p, 0.28, 2), 0.05 * wave(p, 0.2)
	o.BL, o.BR, o.FL, o.FR = V3(0.4, 0, 1.65), V3(0.4, 0, 1.65), V3(0, 0, 2.07), V3(0, 0, 2.07)
	o.bend = 0.05 * wave(p, 0.25)
	o.neck, o.nose = -0.38 + 0.09 * wave(p, 0.52, 2), -0.09 + 0.05 * wave(p, 0.6, 2)
	o.tilt = 0.04 * wave(p, 0.3)
	o.jaw, o.ripple, o.flow = 0.08, 0.04, TAU * p * 2
	o.back, o.cone = 0.53 + 0.06 * wave(p, 0.72, 2), 0.24 + 0.05 * wave(p, 0.8, 2)
	tail(o, 0.16, 0.16, TAU * p)
	local _ = i
end
-- Таран: задние толкают вдвоём, перёд взлетает; потом падает на обе передние, плечи ниже таза, голова с воротником ныряет, зад подбирается под брюхо.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 18) / 16, 0, 1)
	o.y = -0.75 + on * (0.34 * wave(p, 0.92) + 0.06 * wave(p, 0.98, 2))
	o.z = -0.2 * wave(p, 0.35)
	o.pitch = on * (0.17 * wave(p, 0.16) - 0.05)
	o.arch = 0.02 + on * 0.1 * wave(p, 0.88)
	o.roll = 0.035 * wave(p, 0.06)
	o.BL, o.BR, o.FL, o.FR = V3(0.85, 0, 1.62), V3(0.85, 0, 1.62), V3(-0.3, 0, 2.46), V3(-0.3, 0, 2.46) -- задняя проходит снаружи передней
	o.neck = -0.46 + on * 0.17 * wave(p, 0.16)
	o.nose = -0.12 + on * 0.11 * wave(p, 0.22)
	o.tilt = 0.035 * wave(p, 0.12)
	o.jaw, o.ripple, o.flow = 0.12, 0.05, TAU * p
	o.back, o.cone = 0.64 + 0.08 * on * wave(p, 0.42), 0.34 + 0.06 * on * wave(p, 0.5) -- ветер сдувает назад, на взлёте груди лучи ложатся, на ударе передних встают
	tail(o, 0.24 + 0.16 * wave(p, 0.6), 0.09, TAU * p)
end

-- Прыжок: не летит, а подбрасывает себя. Ноги поджаты все разом, к земле выпрямляются столбами.
local TUCK = { { 0, V3(0, 0.5, 0.6) }, { 0.14, V3(0, 2.3, 1.2) }, { 0.45, V3(0, 2.6, -0.1) }, { 0.76, V3(0, 0.7, -2.5) }, { 1, V3(0, 0.35, -2.2) } } -- передние: поджал под грудь, вынес вперёд к земле
local KICK = { { 0, V3(0, 0, 0.9) }, { 0.2, V3(0, 0.3, 2.2) }, { 0.45, V3(0, 2.4, 0.8) }, { 0.74, V3(0, 2.3, -0.8) }, { 1, V3(0, 0.7, -0.7) } } -- задние: дотолкнули, подобрались под брюхо, к земле опаздывают
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local hold = (1 - ease(u / 0.24)) * min(2.4, i.up * 17.47 / TALL) -- задние ещё давят в снег, когда тело уже пошло вверх
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(TUCK, u + 0.03), keys(TUCK, u - 0.02)
	o.BL, o.BR = keys(KICK, u) - V3(0, hold, 0), keys(KICK, u - 0.04) - V3(0, hold, 0)
	local curl = keys({ { 0, 0.9 }, { 0.2, 1.6 }, { 0.5, 1.2 }, { 0.78, 0.2 }, { 1, 0 } }, u)
	local toe = keys({ { 0, 0.5 }, { 0.2, 1.1 }, { 0.45, 0.9 }, { 0.8, 0.5 }, { 1, 0.15 } }, u)
	o.cFL, o.cFR, o.cBL, o.cBR = curl, curl * 0.9, toe, toe
	o.pitch = keys({ { 0, 0.03 }, { 0.28, 0.24 }, { 0.46, 0.1 }, { 0.8, -0.08 }, { 1, -0.07 } }, u)
	o.z = keys({ { 0, 0 }, { 0.3, -0.85 }, { 0.75, 0 }, { 1, 0 } }, u) -- подаётся вперёд, иначе от наклона седока откидывало бы назад
	o.arch = keys({ { 0, 0.1 }, { 0.2, -0.05 }, { 0.5, 0.09 }, { 1, 0.02 } }, u)
	o.y = keys({ { 0, -1 }, { 0.2, -1.4 }, { 0.55, -0.1 }, { 1, 0 } }, u)
	o.neck, o.nose = keys({ { 0, -0.45 }, { 0.2, -0.05 }, { 0.5, -0.22 }, { 1, -0.42 } }, u), keys({ { 0, -0.12 }, { 0.2, 0.08 }, { 0.5, -0.04 }, { 1, -0.16 } }, u)
	-- Хвост и воротник опаздывают: на взлёте тянутся вниз, наверху ещё догоняют, к земле их вздувает.
	o.jaw, o.ripple, o.flow = 0.2, 0.05, i.t * 9
	o.back, o.cone = keys({ { 0, 0.55 }, { 0.3, 0.72 }, { 0.6, 0.5 }, { 1, 0.36 } }, u), keys({ { 0, 0.3 }, { 0.3, 0.42 }, { 0.7, 0.1 }, { 1, 0.02 } }, u) -- на взлёте прижало, к земле раскрыло парашютом
	tail(o, keys({ { 0, 0.1 }, { 0.3, -0.24 }, { 0.75, 0.42 }, { 1, 0.6 } }, u), 0.05, i.t * 4)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.FL, o.FR, o.BL, o.BR = V3(0.3, 0, -0.7), V3(0.3, 0, -0.7), V3(0.3, 0, 0), V3(0.3, 0, 0)
	o.neck -= 0.2
	o.back = 0.36
	tail(o, -0.1, 0.1, i.t)
end
-- Под снегом: сжался в ком, воротник прижат к шее. own.rise: 0 лежит, 1 стоит; выходит грудью и рогами вверх, зад вытягивает последним.
function P.swim(o: Kit.Pose, p: number, i: Kit.Info)
	P.air(o, p, i)
	local up = i.own.rise or 0
	local out = hill(up, 0.05, 0.4, 0.5, 1)
	local tuck = 1 - ease((up - 0.45) / 0.5)
	o.FL, o.FR, o.BL, o.BR = V3(0, 2.4 * tuck, -0.8 * out), V3(0, 2.4 * tuck, -0.8 * out), V3(0, 1.6 * tuck, 0.6 * tuck), V3(0, 1.6 * tuck, 0.6 * tuck)
	o.y, o.z, o.arch, o.pitch = 0, 0, 0, 0.5 * out
	o.neck, o.nose, o.look = -0.75 + 0.95 * out, -0.55 + 0.6 * out, 0
	o.press, o.ripple, o.flow = 1, 0, 0
	o.jaw = 0.45 * out
	o.fFL, o.fFR, o.fBL, o.fBR = 0.58, 0.58, 0.58, 0.58 -- встают на снег раньше, чем тело осядет
	local curl = 0.8 * (1 - ease((up - 0.6) / 0.35))
	o.cFL, o.cFR, o.cBL, o.cBR = curl, curl, curl, curl
	o.dug = if up < 1 then 1 else nil -- ноги ещё в снегу, выталкивают
	tail(o, 0.62 - 0.3 * ease((up - 0.5) / 0.5), 0.05, i.t * 4) -- хвост подвёрнут на спину, иначе резал бы снег за бугром
end
-- Наклонился: рога лежат у груди игрока. own.nod: 1 ниже и туже, own.toss: 1 вскинул. Два числа, а не одно со знаком: иначе на переходе через ноль рога срываются с места за один кадр.
function P.bow(o: Kit.Pose, _: number, i: Kit.Info)
	local down, up = i.own.nod or 0, i.own.toss or 0
	local breath = sin(i.t * 1.6)
	o.y, o.pitch = -2.85 - 0.4 * down + 2.5 * up + 0.05 * breath, -0.22 - 0.04 * down + 0.3 * up -- припал на передние: до рогов дотянуться, а морда всё равно вперёд
	o.roll = i.own.shake or 0
	o.z = 0.5 * down - 0.6 * up
	o.FL, o.FR, o.BL, o.BR = V3(0.6, 0, -1.6), V3(0.6, 0, -1.6), V3(0.3, 0, 0), V3(0.3, 0, 0)
	o.neck = -0.8 - 0.1 * down + 1.1 * up + 0.02 * breath
	o.nose = -0.6 - 0.05 * down + 1.1 * up
	o.twist = -0.6 * (i.own.shake or 0)
	o.jaw, o.ripple, o.flow = 0.05 + 0.3 * up, 0.03, i.t * 5
	o.back, o.cone = 0.66, 0.12
	tail(o, 0.1 + 0.25 * down - 0.1 * up, 0.12, i.t * 1.4)
end
-- Припал на передние и подставил бок: можно съехать по пластинам плеча.
function P.kneel(o: Kit.Pose, _: number, i: Kit.Info)
	local breath = sin(i.t * 1.6)
	local side = i.own.side or -1
	o.y, o.pitch, o.roll, o.x = -2.9 + 0.05 * breath, -0.12, -0.15 * side, 0.3 * side
	o.FL, o.FR, o.BL, o.BR = V3(0.6, 0, -1.7), V3(0.6, 0, -1.7), V3(0.5, 0, 0.3), V3(0.5, 0, 0.3)
	o.neck, o.nose, o.look = -0.25, -0.12, i.own.glance or 0
	o.back, o.ripple, o.flow = 0.4, 0.04, i.t * 5
	tail(o, 0.14, 0.12, i.t * 1.4)
end
-- Прощается: смотрит на игрока, медленно кланяется рогами, воротник раскрыт.
function P.bid(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local nod = i.own.nod or 0
	o.y -= 0.9 * nod
	o.pitch = -0.05 * nod
	o.neck, o.nose, o.look, o.tilt = -0.25 - 0.45 * nod, -0.08 - 0.5 * nod, i.own.glance or 0, 0.1 * nod
	o.back, o.ripple = 0.4, 0.03
end

-- Седло: подушка на ровной пластине за шеей, сзади золотая лука.
local SADDLE = {
	{ size = V3(1.75, 0.5, 2), at = V3(0, 13.62, -0.6), color = Color3.fromHex("5A2E9E") },
	{ size = V3(1.95, 0.16, 2.2), at = V3(0, 13.42, -0.58), color = Color3.fromHex("FFC53D") },
	{ size = V3(1.6, 0.62, 0.34), at = V3(0, 13.86, 0.46), color = Color3.fromHex("FFC53D") },
}
-- За что держится: два аметиста растут из пластины перед седлом, наклонены к седоку, кисти обхватывают их посередине.
local KNOB = { size = V3(1.8, 3, 1.8), at = V3(1.02, 15.5, -2.62) }
function Cera.dress(b: any, chest: CFrame)
	local worn = b.worn
	if not worn then
		worn = {}
		b.worn = worn
		for n = 1, 2 do
			local p = Rig.static("res_crystal", nil, CF(0, -500, 0), nil, Rig.root):FindFirstChildWhichIsA("BasePart", true) :: BasePart
			p.Size, p.CastShadow = KNOB.size * b.s, false
			worn[n] = p
		end
		for n, q in SADDLE do
			worn[n + 2] = Make.part(q.size * b.s, CF(0, -500, 0), q.color, Rig.root)
		end
		b.rig.model.Destroying:Once(function()
			for _, p in worn do
				(if p.Parent and p.Parent:IsA("Model") then p.Parent else p):Destroy()
			end
		end)
	end
	local home = CF(-b.homes.Chest)
	for n, q in SADDLE do
		worn[n + 2].CFrame = chest * home * CF(q.at * b.s)
	end
	for n = 1, 2 do
		local side = if n == 1 then -1 else 1
		worn[n].CFrame = chest * home * CF(V3(KNOB.at.X * side, KNOB.at.Y, KNOB.at.Z) * b.s) * A(0.28, 0, -0.16 * side) * A(0, if n == 1 then 2.2 else -2.2, 0)
	end
end

---------------------------------------------------------------------------
-- Трюк
---------------------------------------------------------------------------
local LONG = 4.6
local UP, SLAM = 0.62, 2.02 -- уже на дыбах, удар передними
local REAR = { { 0, 0 }, { 0.12, -0.05 }, { UP, 0.84 }, { 0.76, 0.95 }, { 1.1, 0.8 }, { 1.36, 0.98 }, { 1.48, 0.95 }, { SLAM, -0.13 }, { SLAM + 0.28, 0.03 }, { SLAM + 0.64, 0 } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local t = (own.trick or 0) * LONG
	P.idle(o, p, i)
	local wind = hill(t, 0, 0.13, 0.15, 0.34)
	local high = hill(t, 0.16, UP, 1.64, SLAM)
	local hit = hill(t, SLAM - 0.05, SLAM + 0.04, SLAM + 0.12, SLAM + 0.65)
	local calm = 1 - hill(t, 0, 0.2, 4.0, 4.55)
	local proud = hill(t, SLAM + 0.5, SLAM + 0.95, 3.8, 4.3) -- постоял гордо, пока свет расходится
	local turn = t * 5.2 -- на дыбах поворачивается всем телом, показывает воротник
	o.x, o.roll, o.look = o.x * calm, o.roll * calm, o.look * calm
	o.y -= 0.9 * wind + 1.0 * hit
	o.look += 0.34 * proud * sin((t - SLAM) * 3.4) -- обводит взглядом свой круг
	o.tilt = (o.tilt or 0) * calm + 0.1 * proud * sin((t - SLAM) * 3.4 - 0.7)
	o.neck = o.neck - 0.15 * wind + 0.5 * high - 0.45 * hit + 0.24 * proud
	o.nose = o.nose - 0.1 * wind + 0.42 * high + 0.1 * high * sin(t * 9) - 0.35 * hit + 0.2 * proud
	rear(o, keys(REAR, t), -0.9 * high - 0.2 * wind, 0.6 * wind - 0.5 * high)
	o.yaw, o.look = 0.13 * high * sin(turn), o.look + 0.3 * high * sin(turn - 0.7)
	o.roll += 0.07 * high * sin(turn + 1)
	o.BL, o.BR = V3(0.6, 0, -0.9) * max(wind, high), V3(0.6, 0, -0.9) * max(wind, high)
	-- Передние на дыбах месят воздух и летят вниз вместе, вытянутыми.
	if t > 0.17 and t < SLAM - 0.02 then
		o.fFL, o.fFR = 1, 1
		local kick = (t - 0.3) * TAU * 1.5
		local up = hill(t, 0.17, 0.46, 1.64, SLAM - 0.02)
		o.FL = V3(0.3, 2.5 + 1.4 * sin(kick), -0.8 - 1.3 * cos(kick)) * up
		o.FR = V3(0.3, 2.5 - 1.4 * sin(kick), -0.8 + 1.3 * cos(kick)) * up
		o.cFL, o.cFR = (1 + 0.4 * sin(kick)) * up, (1 - 0.4 * sin(kick)) * up
	end
	o.jaw = 0.06 + 0.5 * hill(t, 0.3, 0.46, 1.5, 1.72) + 0.06 * high * sin(t * 31)
	local slap = hill(t, SLAM - 0.04, SLAM + 0.05, SLAM + 0.07, SLAM + 0.3) -- удар: веер хлещет вперёд и тут же отскакивает
	o.back = 0.4 + 0.35 * wind + 0.12 * high - 0.62 * slap - 0.16 * proud
	o.cone = 0.16 - 0.1 * proud + 0.06 * high
	-- На дыбах по воротнику ходит волна, после удара лучи отбрасывает по очереди сверху вниз.
	o.ripple = 0.1 * high + 0.2 * hill(t, SLAM, SLAM + 0.08, SLAM + 0.5, SLAM + 1.4)
	o.flow = if t < SLAM then t * 11 else (t - SLAM) * 13 + pi / 2
	o.swell = 0.4 * wind + 0.15 * high
	own.charge = if t < SLAM then clamp((t - 0.34) / 1.2, 0, 1) * (1 - ease((t - SLAM + 0.1) / 0.1)) else 0 -- лучи разгораются снизу вверх, пока он стоит
	own.soar = 1.8 * hill(t, 0.2, 0.7, 1.7, 2.4)
	tail(o, 0.35 * wind + 0.62 * high + 0.3 * hit, 0.2 * calm + 0.12, i.t * 1.6)
	o.Tail = (o.Tail :: any) + V3(-0.45 * high, 0, 0) -- корень задран, иначе хвост ушёл бы в снег
end
Cera.trick = { long = LONG, sound = 0.3 / LONG, event = "big" }

-- Свет на лучах: полоски вдоль каждого, загораются от верхнего к нижним. own.flash: сколько секунд назад ударил.
local SPARK: Make.Burst = { color = Color3.new(1, 1, 1), size = 0.9, life = 0.55, speed = 15, spread = 24, gravity = 14 }
local function ray0(i: number): Color3
	return Color3.fromHex(HUES[i + 1])
end
lights = function(b: any, dt: number)
	local own = b.own
	if not own.trick or own.trick <= 0 or own.trick >= 1 or b.state ~= "trick" then
		own.charge = 0
	end
	local charge: number = own.charge or 0
	if not own.flash and charge <= 0 and not b.rays then
		return
	end
	local since: number = (own.flash or 9) + dt
	if own.flash then
		own.flash = since
	end
	local shine: number = own.shine or 1
	if not b.rays then
		b.rays = {}
		for k, q in RAY do
			local color = ray0(q.i):Lerp(Color3.new(1, 1, 1), 0.35)
			local ray = Make.part(V3(0.46, 6.2, 2.75) * b.s, CF(0, -500, 0), color, Rig.root, Enum.Material.Neon)
			ray.CastShadow, ray.Transparency = false, 1
			b.rig.model.Destroying:Once(function()
				ray:Destroy()
			end)
			b.rays[k] = ray
		end
	end
	local done = since > 1.9 and charge <= 0
	for k, q in RAY do
		local t = since - 0.075 * q.i
		local on = shine * (hill(t, 0, 0.07, 0.2, 0.6) + 0.75 * hill(t, 0.62, 0.7, 0.8, 1.25))
		if charge > 0 then
			on = max(on, ease(charge * 7.5 - (6 - q.i)) * (0.5 + 0.2 * sin(b.t * 17 - q.i)))
		end
		local far = TIP[q.i + 1]
		local out = V3(far.X * (if q.side == 0 then 1 else q.side), far.Y, far.Z).Unit
		local bone = b.base * Kit.bone(b, q.name)
		if shine > 0.9 and t >= 0.04 and t - dt < 0.04 then -- с кончика срываются искры того же цвета
			local tip = bone * CF(out * 9.4 * b.s)
			local spark = table.clone(SPARK)
			spark.color2 = ray0(q.i)
			Fx.burst(CFrame.lookAt(tip.Position, tip.Position + bone:VectorToWorldSpace(out)) * A(-pi / 2, 0, 0), 7, spark)
		end
		local ray: BasePart = b.rays[k]
		local clear = 1 - 0.95 * min(1, on)
		if abs(clear - ray.Transparency) > 0.02 or done then
			ray.Transparency = if done then 1 else clear
		end
		local side = out:Cross(V3(0, 0, 1)).Unit -- пластина стоит ребром сквозь луч: светится и спереди, и со спины
		local at = bone * CFrame.fromMatrix((out * 5.4 + V3(0, 0, 0.55)) * b.s, side, out)
		table.insert(Rig.moveParts, ray)
		table.insert(Rig.moveFrames, if done then CF(0, -500, 0) else at)
	end
	if done then
		own.flash, own.shine = nil, nil
		for _, ray in b.rays do
			ray:Destroy()
		end
		b.rays = nil
	end
end

local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3.2, life = 0.8, speed = 16, smoke = true, spread = 60, gravity = 16 }
local CHUNK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.95, life = 0.85, speed = 30, spread = 40, gravity = 75 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.45, speed = 11, spread = 16, gravity = 60 }
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.7, life = 0.7, speed = 26, spread = 20, gravity = 70 }
local STEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E8F2FF"), size = 1.1, life = 0.6, speed = 11, smoke = true, spread = 14, gravity = -3 }
local function ring(base: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(base * CF(sin(way) * far, 0.1, cos(way) * far * 1.15), each, o)
	end
end
-- Земля отвечает: снег летит из-под ноги тем дальше, чем сильнее удар, а кто рядом верхом, того подбрасывает.
function Cera.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	local fast = clamp(b.info.speed / Cera.run, 0, 1)
	live(b).hit[name] = 0
	local front = string.sub(name, 4, 4) == "F"
	local side = if string.sub(name, 5, 5) == "R" then 1 else -1
	local from = CF(at) * A(0, b.yaw, 0)
	if fast < 0.3 then
		Fx.burst(from * CF(0.5 * side, 0.15, 0) * A(0, 0, -1.2 * side), 2, HOP)
		tools.puff(at + V3(0, 0.15, 0), 0.35)
		tools.hear(at, "land", 0.55, 0.1)
		return
	end
	if front then -- комья вбок и вперёд из-под передней
		Fx.burst(from * CF(1.1 * side, 0.15, -0.4) * A(-0.45, 0, -0.95 * side), math.ceil(4 + 6 * fast), CLOD)
		Fx.burst(from * CF(0.8 * side, 0.15, 0) * A(0, 0, -1.1 * side), 2, HOP)
		if side > 0 and power > 0.6 then
			ring(CF(at), 3 + 1.8 * fast, 6, 2, HOP)
		end
	else -- задняя толкает: веер назад
		Fx.burst(from * CF(0.4 * side, 0.15, 1) * A(0.9, 0, -0.2 * side), math.ceil(3 + 6 * fast), CLOD)
	end
	tools.hear(at, "bo_push", 1.15, 0.16 + 0.3 * fast)
	if front then
		Kit.quake(b, 26, 2.2 * fast)
	end
end
-- Сел с прыжка: передние бьют первыми, через десятую секунды садится зад. С ходу едет, вспахивая снег.
function Cera.thud(one: any, power: number, tools: any)
	local base: CFrame, b = one.at, one.body
	local e = live(b)
	e.land, e.pow = 0, power
	local front = base * CF(0, 0, -4 * b.s)
	ring(front, 3.2, 8, 4, CLOD)
	for side = -1, 1, 2 do
		Fx.burst(front * CF(3 * b.s * side, 0.2, -1) * A(-0.6, 0, -0.8 * side), 9, CHUNK)
	end
	tools.hear(base.Position, "bo_fall", 1, 0.5 * power)
	if one.own then
		Fx.shake(0.45 * power)
	end
	Kit.quake(b, 34, 7 * power)
	local speed = b.info.speed
	e.heavy = function()
		local now = (b.base :: CFrame) * CF(0, 0, 6 * b.s)
		ring(now, 4, 9, 3, CLOD)
		ring(now, 5.5, 7, 2, CLOUD)
		tools.hear(now.Position, "bo_fall", 0.75, 0.6 * power)
		if speed > 10 then
			for side = -1, 1, 2 do
				Fx.burst(now * CF(2.7 * b.s * side, 0.2, 0) * A(1.05, 0, -0.3 * side), 12, CLOD)
			end
		end
		if one.own then
			Fx.shake(0.35 * power)
		end
	end
	if speed > 8 then
		e.skid = { t = 0, from = base.Position, turn = base.Rotation, parts = {} }
		for n = 1, 2 do
			local p = Make.part(V3(1, 0.1, 1), CF(0, -500, 0), Color3.fromHex("B9D0E8"), Rig.root)
			p.CastShadow = false
			b.rig.model.Destroying:Once(function()
				p:Destroy()
			end)
			e.skid.parts[n] = p
		end
	end
end
-- Тормозной след: две борозды от места касания до ног, снег из-под них летит вперёд.
skid = function(b: any, e: any, dt: number)
	local k = e.skid
	local was = k.t
	k.t += dt
	local base: CFrame = b.base
	if k.t < 0.34 then
		k.to = base.Position
		if math.floor(k.t / 0.05) ~= math.floor(was / 0.05) then
			for side = -1, 1, 2 do
				Fx.burst(base * CF(3.2 * b.s * side, 0.2, -5 * b.s) * A(-0.9, 0, -0.35 * side), 4, CLOD)
			end
		end
	end
	local fade = ease((k.t - 1.1) / 1.2)
	local way = (k.to or k.from) - k.from
	local long = way.Magnitude
	for n, p in k.parts do
		if fade >= 1 then
			p:Destroy()
		elseif long > 0.5 then
			local mid = CF(k.from + way / 2) * k.turn * CF(3.2 * b.s * (if n == 1 then -1 else 1), 0.04, -3.6 * b.s)
			p.Size, p.CFrame, p.Transparency = V3(2.2 * b.s, 0.1, long + 2), mid, 0.25 + 0.75 * fade
		end
	end
	if fade >= 1 then
		e.skid = nil
	end
end

-- Купол света: по снегу от ног расходится кольцо цветами лучей, за ним второе, а над ними раскрываются дуги. Макушка открыта: седока видно всё время. age: секунд после удара.
local WEDGE, TIERS = 14, { { 0, 24 }, { 26, 46 } }
local BLOOM = 1.2
local function dome(one: any, at: CFrame, age: number, tools: any)
	local props = one.props
	local all = WEDGE * (2 + #TIERS)
	if age >= BLOOM then
		if props.dome1 then
			for n = 1, all do
				tools.bare(one, `dome{n}`)
			end
		end
		return
	end
	local n = 0
	local function piece(size: Vector3, cf: CFrame, hue: Color3, show: number)
		n += 1
		local key = `dome{n}`
		local p = props[key]
		if not p then
			p = Make.part(size, cf, hue, Rig.root, Enum.Material.Neon)
			p.CastShadow = false
			props[key] = p
		end
		p.Size, p.CFrame, p.Transparency = size, cf, show
	end
	local function spread(late: number): number
		return 3.5 + 27 * (1 - (1 - clamp((age - late) / (BLOOM - late), 0, 1)) ^ 2.4)
	end
	local R, R2 = spread(0), spread(0.16)
	local u = age / BLOOM
	local clear = ease((u - 0.3) / 0.7)
	local arc = 2 * math.tan(pi / WEDGE) * 1.02
	for w = 0, WEDGE - 1 do
		local a = (w + 0.5) / WEDGE * TAU
		local k = min(w, WEDGE - 1 - w) -- спереди красный, сзади фиолетовый, как на воротнике
		local hue = Color3.fromHex(HUES[clamp(k, 0, 6) + 1]):Lerp(Color3.new(1, 1, 1), 0.18)
		local out = V3(-sin(a), 0, -cos(a))
		local face = CFrame.lookAt(Vector3.zero, out)
		local deep = 1 + 2.6 * (1 - u)
		piece(V3(arc * R, 0.16, deep), at * CF(out * (R - deep / 2) + V3(0, 0.12, 0)) * face, hue, 0.05 + 0.95 * clear)
		piece(V3(arc * R2, 0.16, 0.6 * deep), at * CF(out * (R2 - 0.8) * 0.72 + V3(0, 0.1, 0)) * face, hue, max(0.35 + 0.65 * clear, 1 - ease((age - 0.16) / 0.1)))
		for j, band in TIERS do
			local late = clamp(u * 1.7 - 0.14 * (j - 1), 0, 1) -- дуга растёт от снега вверх
			local function on(e: number): Vector3
				return out * (R * cos(e)) + V3(0, R * 0.55 * sin(e), 0)
			end
			local p1, p2 = on(math.rad(band[1])), on(math.rad(band[2]))
			local thin = (0.25 + 0.022 * R) * (if j == 1 then 1 else 0.6)
			piece(V3(thin, 0.18, (p2 - p1).Magnitude * ease(late * 2.2)), at * CFrame.lookAt((p1 + p2) / 2, p2, out), hue, max(0.15 * j + (1 - 0.15 * j) * ease((u - 0.2) / 0.65), 1 - ease(late * 3)))
		end
	end
end

local LANDS = SLAM + 0.5 -- упал обратно в седло
function Cera.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b = u * LONG, one.body
	local k = one.doll.k
	local base: CFrame = one.at
	local q = Kit.seat(b)
	local wind, high = hill(t, 0, 0.12, 0.14, 0.3), hill(t, 0.18, UP, SLAM - 0.3, SLAM - 0.02)
	-- На дыбах: прижался к шее, висит на руках, ноги сползают к хвосту.
	local slip = high * (0.8 + 0.2 * sin(t * 5.2 - 0.9))
	s.back += V3(0.35 * wind + 0.3 * high, 0, 0.1 * high * sin(t * 5.2 - 0.5))
	s.lean += V3(0.1 * wind + 0.26 * high, 0, 0)
	s.look += V3(0.25 * high * sin(t * 3.1), 0.15 * high - 0.15 * wind, 0)
	s.hip += q:VectorToWorldSpace(V3(0, 0.05 * slip, 0.45 * slip))
	for side = -1, 1, 2 do
		local w, key = s :: any, if side < 0 then "lf" else "rf"
		w[key] += V3(-0.15 * high, -0.25 * high, 1.15 * high + 0.25 * high * sin(t * 9 + side))
	end
	-- Зверь рухнул, седок на миг завис; от удара подскочил, не разжимая рук, плюхнулся в седло, просел, выпрямился и вскинул кулак сидя.
	local float = hill(t, SLAM - 0.4, SLAM - 0.06, SLAM - 0.02, SLAM + 0.24)
	local pop = hill(t, SLAM + 0.12, SLAM + 0.27, SLAM + 0.3, LANDS)
	local squat = hill(t, LANDS - 0.02, LANDS + 0.1, LANDS + 0.14, LANDS + 0.5)
	local proud = hill(t, LANDS + 0.4, LANDS + 0.75, 3.85, 4.3)
	local fist = hill(t, LANDS + 0.5, LANDS + 0.72, 3.75, 4.1)
	local air = 0.84 * float + 0.85 * pop
	s.hip += V3(0, (air - 0.12 * squat) / k, 0)
	s.lean += V3(-0.1 * float + 0.12 * pop + 0.08 * squat, 0, 0)
	s.back += V3(0.18 * pop + 0.3 * squat - 0.14 * proud, -0.16 * fist, 0.05 * proud * sin(t * 6.3))
	s.look += V3(0.22 * proud * sin(t * 3.1), -0.3 * pop - 0.2 * squat + 0.26 * proud, 0)
	for side = -1, 1, 2 do -- колени разлетаются и снова сжимают бока
		local w, key = s :: any, if side < 0 then "lf" else "rf"
		w[key] += V3(0.35 * pop + 0.1 * float, (-0.55 * air + 0.5 * pop) / k, 0.35 * pop + 0.2 * float)
	end
	hands.rh = { free = fist }
	s.rh = s.rh:Lerp(V3(0.45 + 0.1 * sin(t * 8.5), 1.75 + 0.14 * sin(t * 17), -0.25), fist)
	local list = b.own
	if u < 0.02 then
		list.lit, one.dome = 0, nil
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and list.lit == n - 1 then
			list.lit = n
			run()
		end
	end
	on(0.1, function()
		local nose = base * Kit.bone(b, "Head") * CF(V3(0, -1.2, -7.6) * b.s)
		Fx.burst(nose * A(-pi / 2, 0, 0.5), 6, STEAM)
		Fx.burst(nose * A(-pi / 2, 0, -0.5), 6, STEAM)
	end)
	on(0.24, function() -- толкнулся передними: снег взлетел за ними
		for side = -1, 1, 2 do
			Fx.burst(base * CF(3.2 * b.s * side, 0.2, -4 * b.s) * A(-0.2, 0, -0.4 * side), 12, CHUNK)
		end
		tools.hear(base.Position, "snow_out", 0.7, 0.7)
	end)
	on(SLAM, function()
		Kit.hit(b, 9 * b.s)
		local front = base * CF(0, 0.2, -4.4 * b.s)
		one.dome = base * CF(0, 0, -4.4 * b.s)
		ring(front, 3.2, 10, 5, CHUNK)
		ring(front, 5, 10, 3, CLOUD)
		tools.hear(base.Position, "bo_fall", 0.62, 1)
		tools.hear(base.Position, "whip", 0.7, 0.7)
		list.flash, list.shine = 0, 1
		Kit.quake(b, 60, 12)
		if one.own then
			Fx.shake(1)
		end
	end)
	for i = 1, 3 do -- снег подпрыгивает, кольцо уходит следом за светом
		on(SLAM + 0.1 * i, function()
			ring(one.dome or base, 5 + 5 * i, 12 + 2 * i, 2, HOP)
		end)
	end
	if one.dome and t >= SLAM then
		dome(one, one.dome, t - SLAM, tools)
	end
	local _ = dt
end
---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local HEAP = 6.5 -- бугор позади места, где он встанет: морда и рога помещаются под ним
local FRONT = 9.9 * BIG -- от середины зверя до игрока, который держится за рога
function Cera.berth(_: any): CFrame
	return CF(0, 0, -FRONT) * A(0, pi, 0)
end
local BURST, STOP = 0.72, 1.1 -- бугор лопнул, встал на ноги
function Cera.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = 1.86
		local list = {}
		for i, q in { V3(1.5, 12.9, 0.2), V3(-1.7, 12.6, 1.4), V3(0.5, 13.1, 3), V3(-0.6, 12.6, 5), V3(2.1, 12.2, 3.6), V3(-2.3, 12, 4.4) } do
			list[i] = { bone = "Chest", at = q - one.body.homes.Chest / one.body.s, big = 1.7 - 0.13 * i, off = 1.24 + 0.055 * i }
		end
		Heave.coat(one, list)
	else
		one.gap = max(one.gap, 1.5)
	end
end
function Cera.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local own = b.own
	own.nod, own.toss = 0, 0
	if not one.hits.dig then -- пришёл своим ходом
		local left = one.gap - t
		if left < 0.3 and not one.hits.skid and b.info.speed > 5 then
			one.hits.skid = true
			Fx.burst(base * CF(0, 0.2, -4) * A(-1, 0, 0), 14, CLOD)
			tools.puff((base * CF(0, 0.3, -3)).Position, 0.8)
			tools.hear(base.Position, "snow_kick", 0.6, 0.7)
		end
		return base, if left < 0.12 then "bow" else nil, 0.3
	end
	-- Одним рывком: лежал под бугром, бугор лопнул, зверь вышел грудью вверх, пролетел вперёд и ударил в снег всеми ногами.
	local g: CFrame = one.goal
	if not one.hits.heap then
		one.hits.heap = true
		Heave.start(one, g * CF(0, 0, HEAP * b.s), V3(8.6, 4.6, 13.5) * BIG * b.s, BURST, 0.6)
	elseif one.heave and t < BURST then -- игрок ещё поворачивается: бугор там же, где встанет зверь
		one.heave.at = g * CF(0, 0, HEAP * b.s)
	end
	local up = clamp((t - BURST + 0.02) / (STOP - BURST + 0.02), 0, 1)
	own.rise = up
	local e = 1 - (1 - up) ^ 2.6
	local hop = 2.6 * sin(pi * clamp((up - 0.25) / 0.75, 0, 1)) * b.s
	local deep = (-25 + 6.5 * ease(t / BURST)) * b.s + (if t < BURST then 0.09 * sin(t * 61) else 0)
	local at = g * CF(0, deep * (1 - e) + hop * (1 - 0.3 * up), HEAP * b.s * (1 - up * up * (3 - 2 * up)))
	if up > 0.3 and not one.hits.out then
		one.hits.out = true
		Sound.voice(b.rig.id, "call", at.Position, 0.95)
	end
	if t > STOP + 0.03 and not one.hits.down then
		one.hits.down = true
		Kit.hit(b, 9 * b.s)
		ring(g, 5, 9, 3, CLOD)
		ring(g * CF(0, 0, -4 * b.s), 3, 6, 3, CLOUD)
		tools.hear(g.Position, "bo_fall", 0.8, 0.9)
		if one.own then
			Fx.shake(0.5)
		end
	end
	-- Главный миг: воротник раскрылся веером, по лучам пробежал свет. Потом отряхнулся.
	own.press = 1 - ease((t - STOP + 0.08) / 0.16)
	if t > STOP and not one.hits.fan then
		one.hits.fan = true
		own.flash, own.shine = 0, 0.9
		tools.hear(g.Position, "whip", 0.8, 0.8)
	end
	own.shake = 0.13 * hill(t, 1.22, 1.32, 1.5, 1.74) * sin((t - 1.22) * 34)
	return at, if up < 1 then "swim" elseif t < 1.42 then "idle" else "bow", if up < 1 then 0.05 elseif t < 1.42 then 0.2 else 0.34
end
-- Место хвата на роге: 0,62 его длины.
local function horn(b: any, side: number): Vector3
	return Kit.bone(b, "Head") * (V3(3.15 * side, 20.1, -13.1) * b.s - b.homes.Head)
end
-- Свистнул, снег впереди вспух: попятился, на разлёте закрылся рукой и отвернул лицо, потом поднял голову на раскрытый воротник и протянул обе руки к рогам.
function Cera.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, min(t, 0.7), 9, at)
	local reach = ease(1 - left / 0.34)
	if one.hits.dig then
		local wary, hide = hill(t, 0.5, 0.66, 0.72, 0.9), hill(t, BURST - 0.03, BURST + 0.1, 1.06, 1.3)
		local awe = hill(t, 1.1, 1.3, 1.5, 1.8)
		local k = one.doll.k
		s.back += V3(-0.1 * wary - 0.26 * hide - 0.12 * awe + 0.22 * reach, 0.3 * hide, 0.1 * hide)
		s.lean += V3(-0.1 * hide, 0, 0)
		s.look += V3(-0.45 * hide, -0.12 * wary - 0.3 * hide + 0.45 * awe, 0.12 * hide)
		-- Отшатнулся: таз ушёл назад, правая нога отступила и вернулась.
		s.hip += V3(0, -0.16 * hide, 0.5 * hide + 0.12 * wary) / k
		local step = ease((t - BURST) / 0.16) - ease((t - 1.3) / 0.2)
		s.rf += V3(0.1 * step, 0.35 * (hill(t, BURST, BURST + 0.07, BURST + 0.09, BURST + 0.16) + hill(t, 1.3, 1.39, 1.41, 1.5)), 1.05 * step) / k
		s.rh = s.rh:Lerp(V3(-0.15, 0.42, -0.78), hide):Lerp(V3(0.75, -0.7, -0.6), awe) -- предплечьем закрыл лицо
		s.lh = s.lh:Lerp(V3(0.95, -0.35, -0.55), hide):Lerp(V3(0.75, -0.7, -0.6), awe)
	else
		local awe = hill(t, 0.75, 0.95, 1.3, 1.6)
		s.back += V3(-0.22 * awe + 0.22 * reach, 0, 0)
		s.look += V3(0, 0.2 * awe, 0)
		s.lh, s.rh = s.lh:Lerp(V3(0.75, -0.7, -0.75), awe), s.rh:Lerp(V3(0.75, -0.7, -0.75), awe)
	end
	how.reach = 0.75 * reach
	how.at, how.at2 = horn(one.body, -one.side), horn(one.body, one.side)
	return s, how
end

-- Держится за рога, приседает вместе с кивком, рывок выносит его дугой над воротником, в воздухе разворот, сел за шеей.
local THROW, FREE, SAT = 0.44, 0.97, 1.64
Cera.board = { view = 2.1, long = 2.2, root = 0.52, free = 1.58, sat = SAT, weight = 11, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.nod = hill(t, 0.12, 0.32, THROW, THROW + 0.34)
	own.press, own.shake = 0, 0
	own.duck = -0.16 * hill(t, 1.1, 1.36, 1.5, 1.72) -- он летит над воротником: верхние лучи пригнулись
	own.sat = if t < 2 then max(0, t - SAT) else 0
	own.toss = keys({ { 0, 0 }, { THROW, 0, hold = true }, { 0.62, 0.09 }, { FREE, 0.62 }, { 1.03, 0.69 }, { 1.11, 0.4 }, { 1.22, 0.08 }, { 1.35, 0 } }, t)
	return if t < 1.52 then "bow" else nil, if t < 1.52 then 0.2 else 0.5
end }
local function way(one: any): number -- через какое плечо разворачивается: с той же стороны, с какой подошёл
	if one.t < 0.1 and not one.hits.way then
		one.hits.way = true
		local was = one.doll.spec
		one.hits.back = was ~= nil and was.lean.Y < 0
	end
	return if one.hits.back then -1 else 1
end
function Cera.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local w = way(one)
	local ride = Saddle.sit(one)
	local l, r = horn(b, 1), horn(b, -1) -- он лицом к зверю: левая рука на правом роге зверя
	local mid = (l + r) / 2
	local s = table.clone(ride)
	local o: any = { step = true }
	-- Таз: у земли на своём месте, на рывке вынесен вверх вместе с рогами, дальше летит камнем.
	local stand0 = V3(0, st, -FRONT)
	local hang = ease((t - THROW + 0.08) / 0.33)
	local neck = Kit.bone(b, "Neck").Position
	local out = ((mid - neck) * V3(0, 1, 1)).Unit
	local held = mid + out * 1.15 + V3(0, 0.35, 0)
	local crouch = hill(t, 0.14, 0.38, THROW - 0.02, THROW + 0.2)
	if t > 0.13 and not one.hits.snort then -- зверь фыркнул и просел: сейчас бросит
		one.hits.snort = true
		local nose = one.goal * Kit.bone(b, "Head") * CF(V3(0, -1.2, -7.6) * b.s)
		Fx.burst(nose * A(-pi / 2, 0, 0.7), 5, STEAM)
		Fx.burst(nose * A(-pi / 2, 0, -0.7), 5, STEAM)
		Sound.voice(b.rig.id, "puff", one.goal.Position, 0.8)
	end
	local hip = (stand0 + V3(0, (if one.doll.d.knees then -0.85 else -0.35) * crouch, -0.25 * crouch)):Lerp(held, hang)
	local sit = ride.hip * k + V3(0, st, 0)
	if t < FREE then -- с какой скоростью рога его несут, с такой он и сорвётся
		if one.loose and t > one.looseAt then
			one.fling = (hip - one.loose) / (t - one.looseAt)
		end
		one.loose, one.looseAt = hip, t
	elseif t < SAT then
		local p: Vector3, v0: Vector3 = one.loose or hip, one.fling or V3(0, 40, 6)
		local long, u = SAT - one.looseAt, t - one.looseAt
		local vy = clamp(v0.Y, 31, 36)
		local g = 2 * (vy * long - (sit.Y - p.Y)) / (long * long)
		local v = u / long
		one.drop = max(0, g * long - vy)
		local go = (sit - p) * V3(1, 0, 1)
		hip = p + go * (1.1 * v - 0.1 * v ^ 8) + V3(0, vy * u - g * u * u / 2, (clamp(v0.Z, -14, 18) - 1.1 * go.Z / long) * long * v * (1 - v) ^ 2)
	else
		hip = sit - V3(0, max(0, (one.drop or 28) - 26) * (t - SAT) * exp(-(t - SAT) / 0.075), 0)
	end
	local fly = hill(t, FREE - 0.08, FREE + 0.08, SAT - 0.16, SAT + 0.02)
	local spin = ease((t - FREE - 0.1) / 0.5)
	local yaw = pi * w * (1 - spin)
	local settle = ease((t - SAT + 0.06) / 0.3)
	s.hip = (hip - V3(0, st, 0)) / k
	local dive = 0.25 * hill(t, 0.14, 0.38, THROW + 0.06, THROW + 0.36) + 0.75 * hill(t, THROW - 0.04, FREE - 0.02, FREE + 0.02, FREE + 0.26)
	s.lean = V3(dive * (1 - spin) + 0.16 * fly, yaw, 0.3 * w * sin(pi * spin)):Lerp(ride.lean, settle)
	s.back = V3(0.1 + 0.3 * crouch - 0.22 * fly + 0.3 * hill(t, SAT - 0.03, SAT + 0.09, SAT + 0.11, SAT + 0.4), 0, 0):Lerp(ride.back, ease((t - SAT - 0.12) / 0.35))
	local gulp = hill(t, 0.13, 0.24, THROW, THROW + 0.1) -- понял: вжал голову в плечи, замотал ею
	s.look = V3(yaw + 0.16 * gulp * sin(t * 34), 0.1 - 0.3 * crouch - 0.4 * gulp - 0.35 * fly * spin, 0):Lerp(ride.look, settle)
	-- Ноги: стоят, пружинят, болтаются позади, поджаты над воротником, раскрываются к седлу.
	local c, q = cos(yaw), sin(yaw)
	local function foot(side: number, from: Vector3, to: Vector3): Vector3 -- в осях, которыми он повёрнут, от таза
		local lag, tuck = hill(t, THROW + 0.02, FREE - 0.06, FREE, FREE + 0.2), hill(t, FREE + 0.02, FREE + 0.24, SAT - 0.19, SAT)
		local f = V3((0.5 + 0.55 * tuck) * side, -2.05 + 0.25 * lag + 0.75 * tuck, 1.1 * lag - 0.35 * tuck) * k
		local p = hip + V3(f.X * c + f.Z * q, f.Y, -f.X * q + f.Z * c)
		p = from:Lerp(p, ease((t - THROW + 0.02) / 0.17))
		p = p:Lerp(to, ease((t - SAT + 0.13) / 0.18))
		return V3(p.X * side, p.Y, p.Z) / k
	end
	local stepIn = hill(t, 0.05, 0.2, 9, 10) -- шагнул в упор
	local lift = hill(t, 0.05, 0.12, 0.13, 0.22)
	s.lf = foot(-1, V3(0.55 * k, 0, -FRONT - 0.35 * stepIn), V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k)
	s.rf = foot(1, V3(-0.55 * k, 0.4 * lift, -FRONT + 0.75 * stepIn), ride.rf * k)
	s.lt = V3(yaw, 0.15 * crouch + 0.7 * hill(t, THROW, THROW + 0.12, SAT - 0.3, SAT), 0):Lerp(ride.lt, settle)
	s.rt = V3(-yaw, 0.35 * stepIn * (1 - settle) + 0.5 * hill(t, THROW, THROW + 0.12, SAT - 0.3, SAT), 0):Lerp(ride.rt, settle)
	-- Руки: на рогах до самого рывка, потом в стороны, потом за шею.
	local wing = hill(t, FREE + 0.02, FREE + 0.2, SAT - 0.12, SAT + 0.1)
	local free = V3(0.95, 0.35 + 0.25 * sin(t * 15) * wing, -0.1)
	s.lh, s.rh = s.lh:Lerp(free, wing), s.rh:Lerp(free, wing)
	local on = (0.75 + 0.25 * ease(t / 0.12)) * (1 - ease((t - FREE) / 0.07))
	if on > 0 then
		local again = hill(t, 0.02, 0.1, 0.12, 0.22) -- перехватил рог повыше, поудобнее
		o.lh, o.rh = { at = l, n = V3(-0.3, 0.9, 0.2), w = on }, { at = r + V3(0.35, 0.45, -0.1) * again, n = V3(0.3, 0.9, 0.2), w = on }
	else
		local grab = ease((t - SAT + 0.05) / 0.22)
		if grab > 0 then
			o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
		end
	end
	return s, o
end

-- Сход: правая нога через шею, сел боком, оттолкнулся от плеча и спрыгнул в двух шагах от зверя; тот оглядывается на него.
Cera.leave = { long = 1.2, off = 0.5, feet = 0.84, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.glance = -0.75 * one.side * ease((t - 0.4) / 0.45)
	own.nod = 0
	return if t < 1.0 then "kneel" else "bid", if t < 1.0 then 0.24 else 0.4
end }
local SPOT = V3(8.9, 0, -0.2) -- где встаёт
local function aside(one: any): number -- у стены ближе
	return clamp((one.free or 99) - 1, 6, SPOT.X)
end
function Cera.spot(one: any): CFrame
	return CF(aside(one) * one.side, 0, SPOT.Z) * A(0, -one.side * pi / 2, 0)
end
function Cera.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X = -aside(one)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local yaw = pi / 2
	-- Бок зверя под ним опускается: сел боком, съехал по пластинам плеча на спине, руками придерживаясь, и встал на снег.
	local wall = -4.2 -- бок у плеча
	local more = 0.77 * (TALL - 13.6) -- спина выше той, на которой подобраны числа ниже
	local S: { [string]: { any } } = {
		hip = { { 0, ride.hip }, { 0.16, v(-0.3, y + 0.05, z + 0.15) }, { 0.32, v(-1.9, y - 0.35, z + 0.15) }, { 0.46, v(wall + 0.3, y - 1.9 - 0.2 * more, z + 0.1) }, { 0.66, v(wall - 0.75, y - 5.0 - 0.5 * more, z + 0.05) }, { 0.84, v(wall - 1.9, 0.0, SPOT.Z) }, { 0.95, v(wall - 2.6, -0.7, SPOT.Z) }, { 1.1, v(X + 0.3, -0.05, SPOT.Z) }, { 1.24, v(X, 0, SPOT.Z) } },
		lean = { { 0, ride.lean }, { 0.16, V3(-0.1, 0.5, 0) }, { 0.32, V3(-0.35, yaw, 0) }, { 0.5, V3(-0.5, yaw, 0) }, { 0.7, V3(-0.35, yaw, 0) }, { 0.84, V3(-0.05, yaw, 0) }, { 0.95, V3(0.34, yaw, 0) }, { 1.12, V3(0.06, yaw, 0) }, { 1.24, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.2, V3(0.1, 0.2, 0) }, { 0.45, V3(0.3, 0, 0) }, { 0.7, V3(0.22, 0, 0) }, { 0.84, V3(0.1, 0, 0) }, { 0.95, V3(0.36, 0, 0) }, { 1.12, V3(-0.04, 0, 0) }, { 1.24, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.9, -0.35, 0) }, { 0.7, V3(yaw, -0.5, 0) }, { 0.92, V3(yaw, -0.25, 0) }, { 1.24, V3(yaw - 0.9, 0.3, 0) } },
		lf = { { 0, ride.lf }, { 0.18, v(2.6, h - 1.3 * k, z + 0.2) }, { 0.32, v(3.7, h - 1.9 * k, z + 0.6) }, { 0.46, v(-wall + 1.1, h - 3.6 * k - 0.2 * more, z + 0.5) }, { 0.66, v(-wall + 1.5, h - 6.2 * k - 0.5 * more, z + 0.45) }, { 0.8, v(-wall + 2.5, 0.05, SPOT.Z + 0.45) }, { 0.84, v(-wall + 2.5, 0, SPOT.Z + 0.45), hold = true }, { 1.0, v(-wall + 2.5, 0, SPOT.Z + 0.45) }, { 1.09, v((-wall + 2.5 - X) / 2, 0.4, SPOT.Z + 0.45) }, { 1.18, v(-X, 0, SPOT.Z + 0.45) }, { 1.24, v(-X, 0, SPOT.Z + 0.45) } },
		rf = { { 0, ride.rf }, { 0.1, v(1.5, h - 0.5 * k, z - 1.1) }, { 0.19, v(0.1, h + 0.7, z - 1.55) }, { 0.3, v(-2.2, h - 0.3 * k, z - 1.1) }, { 0.44, v(wall - 1.0, h - 2.9 * k - 0.2 * more, z - 0.45) }, { 0.64, v(wall - 1.5, h - 5.9 * k - 0.5 * more, z - 0.45) }, { 0.82, v(wall - 2.3, 0.05, SPOT.Z - 0.45) }, { 0.86, v(wall - 2.3, 0, SPOT.Z - 0.45), hold = true }, { 0.93, v(wall - 2.3, 0, SPOT.Z - 0.45) }, { 1.0, v((wall - 2.3 + X) / 2, 0.4, SPOT.Z - 0.45) }, { 1.09, v(X, 0, SPOT.Z - 0.45) }, { 1.24, v(X, 0, SPOT.Z - 0.45) } },
		lt = { { 0, ride.lt }, { 0.35, V3(yaw, 0.5, 0) }, { 0.78, V3(yaw, 0.2, 0) }, { 1.24, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(-0.5, 0.9, 0) }, { 0.38, V3(-yaw, 0.5, 0) }, { 0.78, V3(-yaw, 0.2, 0) }, { 1.24, V3(-yaw, 0, 0) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	-- Левая опёрлась позади, правая, пропустив ногу, взялась за плечо; съезжая, обе скользят ладонями по боку.
	local let = ease((t - 0.3) / 0.12)
	o.lh = { at = Kit.grip(b, -1):Lerp(q * V3(-0.8, -0.05, 0.75), ease((t - 0.04) / 0.16)), n = V3(-0.3, 0.9, 0), w = 1 - let }
	o.rh = { at = Kit.grip(b, 1):Lerp(q * V3(-0.75, 0.1, -0.85), ease((t - 0.16) / 0.14)), n = V3(-0.3, 0.9, 0), w = 1 - ease((t - 0.33) / 0.12) }
	local slide, dip = hill(t, 0.32, 0.46, 0.76, 0.9), hill(t, 0.82, 0.95, 0.97, 1.15)
	s.lh = s.lh:Lerp(V3(0.75, -0.35 + 0.08 * sin(t * 21), 0.62), slide):Lerp(V3(0.7, -0.6, -0.9), dip)
	s.rh = s.rh:Lerp(V3(0.75, -0.35 - 0.08 * sin(t * 21), 0.62), slide):Lerp(V3(0.7, -0.6, -0.9), dip)
	return s, o
end

-- Уходит: отвернулся, разбежался и нырнул в снег, последним под ним прячется воротник.
function Cera.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local go = q.t - 1.0
	b.own.nod = hill(q.t, 0.05, 0.42, 0.55, 0.95)
	if q.t > 0.4 and not q.bow then -- поклонился: по воротнику пробежал свет
		q.bow = true
		b.own.flash, b.own.shine = 0, 0.6
		Sound.voice(b.rig.id, "puff", q.at.Position, 0.8)
	end
	b.own.glance = (b.own.glance or 0) * (1 - ease((go + 0.1) / 0.3))
	if go > 0 and go < 1.7 then
		q.v = min(24, q.v + 26 * dt)
		local curve = Kit.veer(q, dt, 2.6, go / 0.3)
		q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt)
	elseif go >= 1.7 then
		q.at = q.at * CF(0, 0, -q.v * dt)
	end
	local dive = clamp((go - 1.35) / 0.55, 0, 1)
	b.own.leap = 0.3 + 0.7 * dive
	if dive > 0.2 and not q.dug then
		q.dug = true
		Fx.burst(q.at * CF(0, 0.5, -6), 18, CLOUD)
		Fx.burst(q.at * CF(0, 0.5, -6), 18, CHUNK)
		tools.hear(q.at.Position, "snow_hit", 0.6, 0.7)
	end
	if dive >= 1 then
		q.fin = (q.fin or 0) + dt
		if q.fin % 0.08 < dt then
			Fx.burst(q.at * CF(0, 0.1, -3), 4, CLOD)
		end
	end
	local sink = -10.4 * BIG * ease(dive) - 7 * ease(((q.fin or 0) - 0.15) / 0.6)
	b.own.rise = 0
	local at = q.at * CF(0, sink + 2 * sin(pi * min(1, dive * 1.5)), 0) * A(-0.5 * sin(pi * clamp(dive * 0.9 + 0.1, 0, 1)) * (if dive > 0 then 1 else 0), 0, 0)
	return at, if dive > 0.55 then "swim" elseif dive > 0 then "air" elseif go < 0 then "bid" else nil, if dive > 0 then 0.15 else 0.4, (q.fin or 0) > 0.8
end

return Cera :: Kit.Look
