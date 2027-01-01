--!strict
-- Лунный мотылёк. Характер: пушистый мечтатель, который теряет голову от любого огонька. Главный миг: седок махнул фонариком на удочке, мотылёк прыгнул за ним, раскинув крылья, и поймал свет.
-- Как летит настоящая сатурния: машет редко и глубоко, передние крылья ведут, задние отстают на долю взмаха, концы крыльев и ленты хвостов отстают ещё сильнее и гнутся.
-- Вниз крыло идёт плашмя, передним краем чуть вниз, и толкает воздух назад и вниз: ровно в это время тело разгоняется вверх и вперёд. Вверх крыло идёт ребром и не толкает. Брюшко качается навстречу крыльям.
-- Стоя не висит: сидит на снегу, крылья домиком, и греет мышцы мелкой дрожью. Сложенных за спиной крыльев у него не бывает.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли, у взрослого зверя.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local hill, keys, ease = Kit.hill, Kit.keys, Kit.ease
local flipX, step_ = Sea.flip, Sea.step
local TAU = 2 * pi

local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1, life = 0.5, speed = 11, spread = 24, smoke = true, glow = 0, gravity = 6, drag = 1.5 }
local DUST: Make.Burst = { color = Color3.fromHex("FFF0A0"), color2 = Color3.fromHex("C9B4FF"), size = 0.36, life = 1.2, speed = 7, spread = 180, glow = 1, gravity = 3, drag = 1 }

local Moth: any = {
	height = 7, run = 35, soak = 0.35, nose = 4.5, zoom = 19, bounce = 11, bow = 0.4, stoop = -0.03, turn = 1, room = 9, spring = 1.1, loft = 0.1, settle = 0.3, off = 5.5, print = 0, fidget = true, bye = true, close = 0.8, touch = 0.1,
	glide = { fall = 10, flap = 40, over = 14 },
	seat = V3(0, 3.92, -0.22), wide = 2.4, hang = V3(1.9, -1.3, -0.55), legs = {}, grip = { V3(0.47, 4.53, -1.76), V3(0.3, 4.28, -1.52) },
	pad = { { -0.3, 3.77, -0.80, 0 }, { 0, 3.88, -0.80, 0 }, { 0.3, 3.77, -0.80, 0 }, { -0.3, 3.91, -0.5, 0 }, { 0, 3.99, -0.5, 0 }, { 0.3, 3.91, -0.5, 0 }, { -0.3, 3.86, -0.2, 0 }, { 0, 3.96, -0.2, 0 }, { 0.3, 3.86, -0.2, 0 }, { -0.3, 3.74, 0.1, 0 }, { 0, 3.65, 0.1, 0 }, { 0.3, 3.74, 0.1, 0 } },
	gaits = { -- шаг это один взмах; сам взмах считает finish, здесь только чтобы седок знал его частоту
		{ name = "walk", gait = { from = 0, rate = function(_) return 2.3 end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 12, rate = function(v) return 1.9 + 0.006 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {},
	poses = {},
}
local P = Moth.poses

---------------------------------------------------------------------------
-- Крылья, брюшко, ленты
---------------------------------------------------------------------------
-- f: передние крылья вверх от горизонта, h: задние; s hs: назад; p hp: плашмя (1,57) или торцом к ветру. fL fR hL hR sL sR: добавка одному боку. zeal: размах взмаха, fly: насколько поднялся над снегом, rate: взмахов в секунду.
-- a1 a2: брюшко вытянуто назад, t1 t2: ленты вниз, lead: усики назад, tuck: лапки поджаты.
local DEFAULT: { [string]: number } = { f = -0.3, h = -0.3, s = 0.5, hs = 0.05, p = 1.35, hp = 1.3, fL = 0, fR = 0, hL = 0, hR = 0, sL = 0, sR = 0, pL = 0, pR = 0, zeal = 0, fly = 0, rate = 2, a1 = -0.55, a2 = -0.75, t1 = 0.55, t2 = 0.75, lead = 0, perk = 0, tuck = 0, quiver = 0, still = 0 }
Moth.DEFAULT = DEFAULT
local PERCH, CRUISE = -1.2, 0.55 -- тело над меркой модели: сидит на снегу и летит
local DOWN = 0.45 -- столько взмаха крыло идёт вниз: вниз оно быстрее, чем вверх
local CHORD = V3(-0.57, 0.82, 0) -- правое крыло в покое: поперёк переднего края
local function stroke(p: number): number -- 1 вверху, −1 внизу
	p %= 1
	return cos(TAU * (if p < DOWN then p / DOWN * 0.5 else 0.5 + (p - DOWN) / (1 - DOWN) * 0.5))
end
local function wash(at: CFrame, far: number, count: number, each: number)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(at * CF(sin(way) * far, 0.3, cos(way) * far) * A(0, way, 0) * A(1.25, 0, 0), each, PUFF)
	end
end
function Moth.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		o[k] = o[k] or v
	end
	local own = b.own
	local w = b.wings
	if not w then
		w = {}
		for n, x in { "L", "R" } do
			w[n] = { side = n * 2 - 3, x = x, root = Sea.chain(b, { { `WingF{x}1`, 7.5, 0.8 } })[1], tip = Sea.chain(b, { { `WingF{x}2`, 3.4, 0.55 } })[1], hind = Sea.chain(b, { { `WingH{x}1`, 5.6, 0.75 } })[1], tail = Sea.chain(b, { { `Tail{x}1`, 2.3, 0.4 }, { `Tail{x}2`, 1.7, 0.32 } }), feel = Sea.chain(b, { { `Feel{x}1`, 3.2, 0.35 } })[1] }
		end
		b.wings = w
		b.belly = Sea.chain(b, { { "Abdo1", 4, 0.6 }, { "Abdo2", 3, 0.5 } })
		own.beat, own.lift, own.liftV = 0, o.fly, 0
	end
	if not w[1].warm then -- первый кадр: пружины уже стоят по позе
		for _, q in w do
			q.warm = true
			q.root.x = V3(o.f + o["f" .. q.x], o.s, o.p)
			q.tip.x = V3(q.root.x.X, 0, 0)
			q.hind.x = V3(o.h + o["h" .. q.x], o.hs, o.hp)
			q.tail[1].x, q.tail[2].x = V3(o.t1, -0.1 * q.side, 0), V3(o.t2, 0, 0)
		end
		b.belly[1].x, b.belly[2].x = V3(o.a1, 0, 0), V3(o.a2, 0, 0)
	end
	-- Высота: сел или взлетел не быстрее, чем крылья могут удержать.
	local n = max(1, math.ceil(dt / 0.01))
	for _ = 1, n do
		own.liftV += ((o.fly - own.lift) * 130 - own.liftV * 21) * dt / n
		own.lift += own.liftV * dt / n
	end
	local fly = clamp(own.lift, 0, 1.3)
	own.push = (own.push or 0) + (b.info.accel - (own.push or 0)) * (1 - exp(-dt * 7))
	-- Пока не сел, машет: в воздухе держат только крылья.
	local zeal: number = max(o.zeal, 0.55 * clamp(1.6 * fly, 0, 1) * (1 - o.still))
	local was: number = own.beat
	local boost: number = own.boost or 0
	local soft = 1 -- частый взмах качает тело меньше: за короткий удар оно не успевает сдвинуться
	if zeal < 0.04 then
		own.beat = 0
	else
		local quick = if boost > 0.5 and was % 1 > DOWN then 7 else o.rate / (b.s / 1.594) ^ 0.5 + 0.9 * boost -- позвали взмахнуть посреди подъёма: крыло добирает верх сразу
		own.beat = was + quick * dt
		soft = min(1, (o.rate / quick) ^ 2)
	end
	own.boost = boost * exp(-dt * 4.5)
	own.bob = (own.bob or 1) + (soft - (own.bob or 1)) * (1 - exp(-dt * (if soft < (own.bob or 1) then 30 else 5)))
	local bob: number = zeal * own.bob
	local p: number = own.beat % 1
	b.phase = p
	local amp = zeal * (0.72 + 0.3 * boost)
	local s = stroke(p)
	local push = cos(TAU * (p - 0.25)) -- 1 посреди удара вниз: там тело разгоняется сильнее всего, поэтому там же оно ниже всего
	o.y = (o.y or 0) + PERCH + (CRUISE - PERCH) * fly - 0.36 * bob * push
	o.z = (o.z or 0) + 0.15 * bob * push
	o.pitch = (o.pitch or 0) + 0.055 * bob * cos(TAU * (p - 0.5))
	o.nose = (o.nose or 0) - 0.05 * bob * cos(TAU * (p - 0.55))
	local feather = 0.24 * zeal * sin(TAU * p) -- вниз передним краем вниз, вверх торцом
	local shiver = o.quiver * sin(b.t * 41)
	for _, q in w do
		local side: number, x: string = q.side, q.x
		local now = V3(o.f + o["f" .. x] + amp * s + shiver, o.s + o["s" .. x] + 0.1 * zeal * s, o.p + o["p" .. x] + feather)
		Sea.bend(b, q.root, now, dt)
		local r = q.root.x
		-- Конец крыла догоняет корень: вниз отстаёт кверху, вверх отстаёт книзу.
		Sea.bend(b, q.tip, V3(r.X, 0, 0), dt)
		q.flex = clamp(1.15 * (q.tip.x.X - r.X), -0.75, 0.75) + 0.06 * (1 - fly)
		local late = o.h + o["h" .. x] + 0.78 * amp * stroke(p - 0.07) + 0.7 * shiver
		Sea.bend(b, q.hind, V3(late, o.hs + 0.6 * o["s" .. x], o.hp + 0.6 * feather), dt)
		Moth.set(b, q)
		local drag = 0.3 * math.tanh(-q.hind.v.X * 0.11)
		Sea.bend(b, q.tail[1], V3(o.t1 - drag, -0.1 * side + clamp(b.spin[4] * 0.09, -0.3, 0.3), 0), dt)
		Sea.bend(b, q.tail[2], V3(o.t2 - 0.9 * drag + 0.5 * (q.tail[1].x.X - o.t1) + 0.05 * sin(b.t * 1.9 + side), clamp(b.spin[4] * 0.12, -0.35, 0.35), 0), dt)
		Sea.bend(b, q.feel, V3(o.lead - 0.45 * o.perk + 0.05 * sin(b.t * 2.3 + side), side * 0.06 * sin(b.t * 1.7), side * 0.12 * o.perk), dt)
		for _, leg in { "F", "M", "B" } do
			local rest = if leg == "F" then 0.35 elseif leg == "M" then 0.1 else -0.2
			o[`Leg{leg}{x}`] = V3(o.tuck * (if leg == "F" then 0.7 else -0.9) + rest * (1 - o.tuck) * 0.4 + 0.04 * sin(b.t * 3 + side), 0, side * 0.35 * (1 - o.tuck))
		end
	end
	Sea.bend(b, b.belly[1], V3(o.a1 + 0.14 * zeal * cos(TAU * (p - 0.1)), 0, 0), dt)
	Sea.bend(b, b.belly[2], V3(o.a2 + 0.2 * zeal * cos(TAU * (p - 0.2)), 0, 0), dt)
	-- Над самым снегом каждый удар крыльев гонит его в стороны.
	if b.base and dt > 0 and zeal > 0.3 and (was % 1) < 0.26 and p >= 0.26 then
		local base = b.base :: CFrame
		local high: number = (b.info.up or 0)
		if high < 5 then
			local on = (1 - high / 5) * zeal
			for _, q in w do
				Fx.burst(base * CF(q.side * 3.6 * b.s, 0.3 - high, 0.8) * A(0, -q.side * 1.3, 0) * A(1.2, 0, 0), math.ceil(3 * on), PUFF)
			end
		end
		Sea.hear(base.Position, "bo_fly", 1.5 + 0.1 * sin(b.t * 31), 0.16 * zeal)
	end
end
-- Углы крыла становятся поворотом костей. Сколько раз ни позови, итог один.
function Moth.set(b: any, q: any, more: number?, back: number?)
	local side: number, x: string = q.side, q.x
	local nodes, index = b.rig.nodes, b.index
	local r, h = q.root.x, q.hind.x
	nodes[index[`WingF{x}1`]].rot = A(0, 0, side * (r.X + (more or 0))) * A(0, -side * r.Y, 0) * A(-r.Z, 0, 0)
	nodes[index[`WingF{x}2`]].rot = CFrame.fromAxisAngle(V3(CHORD.X * side, CHORD.Y, 0), -side * q.flex)
	nodes[index[`WingH{x}1`]].rot = A(0, 0, side * (h.X + (back or 0))) * A(0, -side * h.Y, 0) * A(-h.Z, 0, 0)
end
-- Крыло и ленты ложатся на снег, а не уходят под него.
local RIMF, RIMH = { V3(4.45, 6.2, 0.3), V3(3.1, 3.7, 0.55), V3(2.1, 4.2, 0) }, { V3(2.95, 2.2, 0.83), V3(1.5, 1, 1.28), V3(0.6, 1.1, 1.1) }
local function low(b: any, side: number, name: string, list: { Vector3 }, sure: number): number
	local x = if side < 0 then "L" else "R"
	local bone = Kit.bone(b, name)
	local home = b.homes[name]
	local need = 0
	for _, v in list do
		local at = bone * (V3(v.X * side, v.Y, v.Z) * b.s - home)
		if at.Y < sure then
			need = max(need, (sure - at.Y) / max(1, abs(at.X)))
		end
	end
	local _ = x
	return need
end
function Moth.plant(b: any, _: CFrame?)
	if (b.info.up or 0) > 2 then
		return
	end
	for _, q in b.wings or {} do
		local x: string, side: number = q.x, q.side
		local f, h = 0, 0
		for _ = 1, 3 do
			local a = low(b, side, `WingF{x}2`, RIMF, 0.1)
			local c = low(b, side, `WingH{x}1`, RIMH, 0.12)
			if a + c < 0.004 then
				break
			end
			f += a
			h += c
			Moth.set(b, q, f, h)
		end
		-- Лента: сперва первый сустав, потом второй.
		for i, rim in { { V3(1.9, 0.6, 2.4) }, { V3(1.9, 0.5, 4.2), V3(1.9, 2.1, 4.85) } } do
			local node = b.rig.nodes[b.index[`Tail{x}{i}`]]
			local raw = A(0, q.tail[i].x.Y, 0) * A(q.tail[i].x.X, 0, q.tail[i].x.Z)
			node.rot = raw
			for _ = 1, 3 do
				local bone, home = Kit.bone(b, `Tail{x}{i}`), b.homes[`Tail{x}{i}`]
				local need = 0
				for _, v in rim do
					local at = bone * (V3(v.X * side, v.Y, v.Z) * b.s - home)
					need = max(need, (0.1 - at.Y) / (if i == 1 then 1.4 * b.s else 2 * b.s))
				end
				if need < 0.01 then
					break
				end
				node.rot = A(-min(0.5, need), 0, 0) * node.rot
			end
		end
	end
end
-- Руки держат усики, как руль: у маленького тела и R6 ближе к голове.
function Moth.rest(b: any, side: number): Vector3
	local g = Moth.grip[1]:Lerp(Moth.grip[2], b.own.short or 0) * b.s
	local name = if side < 0 then "FeelL1" else "FeelR1"
	return Kit.bone(b, name) * (V3(g.X * side, g.Y, g.Z) - b.homes[name])
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
-- Гость рядом, пока мотылёк подлетает: крыло с его стороны отведено назад и вверх, в последний миг ложится трапом (own.greet, считает Moth.call).
local RAMP = { f = -0.52, h = -0.5, s = 0.8, hs = 0.3, p = 1.5 }
local HIGH = { f = 0.95, h = 0.5, s = 0.6 }
local function greet(o: any, i: Kit.Info)
	local g: any = (i.own :: any).greet
	if not g then
		return
	end
	for _, x in { "L", "R" } do
		local w, high = g[x], g["up" .. x]
		for _, k in { "f", "h", "s", "p" } do
			local key = k .. x
			o[key] = (o[key] or 0) + ((RAMP :: any)[k] - o[k]) * w + ((HIGH :: any)[k] or 0) * high
		end
	end
	o.look = (o.look or 0) * (1 - g.see) - g.side * 0.75 * g.see
end
-- Сидит на снегу: дышит, медленно поводит крыльями, раз в несколько секунд греет мышцы дрожью.
function P.idle(o: any, _: number, i: Kit.Info)
	local t = i.t
	local breath = sin(t * 1.6)
	local warm = max(0, sin(t * 0.8)) ^ 10
	o.y, o.pitch, o.roll = 0.035 * breath, 0.03 + 0.012 * sin(t * 1.6 - 0.6), 0.015 * sin(t * 0.7)
	o.swell = 0.03 * (1 + breath)
	o.look, o.nose, o.tilt = 0.22 * sin(t * 0.5), 0.04 * sin(t * 0.83), 0.09 * sin(t * 0.62)
	local fan = 0.07 * sin(t * 1.15)
	o.f, o.h = -0.3 + fan + 0.16 * warm, -0.34 + 0.8 * 0.07 * sin(t * 1.15 - 0.5) + 0.1 * warm
	o.s, o.hs, o.p, o.hp = 0.72, 0.14, 1.32, 1.3
	o.quiver = 0.022 * warm
	o.fly, o.zeal, o.rate, o.tuck = 0, 0, 2.3, 0
	o.a1, o.a2 = -0.62 + 0.03 * breath, -0.72 + 0.05 * sin(t * 1.6 - 0.9)
	o.t1, o.t2 = 0.5, 0.8
	greet(o, i)
end
-- Шаг: порхает над самым снегом, взмахи короткие и частые.
function P.walk(o: any, _: number, i: Kit.Info)
	o.fly, o.zeal, o.rate = 0.62, 0.6, 2.35
	o.pitch = -0.02
	o.f, o.h, o.s, o.hs, o.p, o.hp = 0.14, 0.08, 0.52, 0.08, 1.4, 1.35
	o.look, o.tilt = 0.1 * sin(i.t * 0.8), 0.04 * sin(i.t * 1.3)
	o.tuck, o.lead = 0.6, 0.05
	o.a1, o.a2, o.t1, o.t2 = -0.5, -0.7, 0.6, 0.95
	greet(o, i)
end
-- Бег: летит вперёд, глубокие редкие удары. Разгоняется: корпус ниже, размах шире. Тормозит: встаёт на дыбы и ловит воздух крыльями.
function P.gallop(o: any, _: number, i: Kit.Info)
	local on = clamp((i.speed - 12) / 20, 0, 1)
	local push: number = (i.own :: any).push or 0 -- сглаженный разгон: у чужого всадника он дрожит от пакетов
	local dash, brake = clamp(push / 40, 0, 1), clamp(-push / 40, 0, 1)
	o.fly = 0.8 + 0.2 * on
	o.zeal = 0.85 + 0.15 * on + 0.15 * dash
	o.rate = 1.95 + 0.15 * on
	o.pitch = -0.06 - 0.08 * on - 0.08 * dash + 0.22 * brake
	o.f, o.h = 0.1 + 0.1 * brake, 0.04
	o.s, o.hs, o.p, o.hp = 0.56 + 0.12 * on - 0.25 * brake, 0.1, 1.3 - 0.3 * brake, 1.28 - 0.2 * brake
	o.nose = 0.03
	o.tuck, o.lead = 1, 0.05 + 0.14 * on
	o.a1, o.a2, o.t1, o.t2 = -0.5, -0.72, 0.62, 1.05
	greet(o, i)
end
-- Прыжок: взмыл на ударе, дальше порхает вниз; перед снегом задирает корпус и раскрывает крылья.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local flare = ease((u - 0.72) / 0.25)
	o.fly, o.zeal, o.rate = 1 - 0.3 * flare, 0.85, 2.05
	o.pitch = keys({ { 0, 0.16 }, { 0.25, 0.2 }, { 0.6, -0.02 }, { 0.8, 0.02 }, { 1, 0.12 } }, u)
	o.f, o.h, o.s, o.hs, o.p, o.hp = 0.18, 0.1, 0.46, 0.05, 1.42, 1.38
	o.tuck = 1 - flare
	o.a1, o.a2, o.t1, o.t2 = -0.35, -0.55, 0.65, 1
	o.lead = 0.08
	greet(o, i)
end
function P.land(o: any, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.pitch += 0.05
	o.f, o.h = -0.12, -0.16
	o.quiver = 0
end
P.lie = P.land
-- Посадка, сход, прощание: числа хранит own.put.
local KEYS = { "f", "h", "s", "hs", "p", "hp", "fL", "fR", "hL", "hR", "sL", "sR", "pL", "pR", "zeal", "fly", "rate", "a1", "a2", "t1", "t2", "lead", "perk", "tuck", "quiver", "pitch", "roll", "y", "look", "nose", "tilt", "yaw" }
function P.offer(o: any, p: number, i: Kit.Info)
	local g = (i.own :: any).greet
	;(i.own :: any).greet = nil -- трап уже в own.put
	P.idle(o, p, i)
	;(i.own :: any).greet = g
	o.quiver = 0
	for _, k in KEYS do
		if o[k] == nil then
			o[k] = DEFAULT[k] or 0
		end
	end
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer
---------------------------------------------------------------------------
-- Посадка: мотылёк стелет крыло трапом, игрок взбегает по нему и перекидывает ногу
---------------------------------------------------------------------------
local X, Z = -4.5, -1.2 -- где стоит игрок, в мерках модели: у самого конца крыла, чуть впереди
local TREAD = { V3(2.95, 5.05, 0), V3(1.62, 3.95, -0.05), V3(1.7, 4.3, -0.05), V3(1.7, 3.72, 0.05) } -- куда ставит ноги: ближе к концу крыла и у плеча; на сходе левая и правая
function Moth.berth(one: any): CFrame
	local s = one.body.s
	return (CF(-X * s * one.side, 0, Z * s) * A(0, one.side * pi / 2, 0)):Inverse()
end
local function tread(b: any, side: number, n: number): Vector3 -- точка верха крыла в осях земли под зверем
	local v = TREAD[n]
	local name = `WingF{if side < 0 then "L" else "R"}{if n == 1 then 2 else 1}`
	return Kit.bone(b, name) * (V3(v.X * side, v.Y, v.Z + 0.06) * b.s - b.homes[name])
end
local function ramp(side: number, w: number): any -- w: крыло у игрока лежит трапом
	local x = if side < 0 then "L" else "R"
	local o: any = { f = -0.3, h = -0.34, s = 0.72, hs = 0.14, p = 1.32, look = -side * 0.75 * w, nose = -0.04 * w, roll = side * 0.05 * w, tilt = -side * 0.12 * w, perk = 0.5 * w }
	for _, k in { "f", "h", "s", "p" } do
		o[k .. x] = ((RAMP :: any)[k] - o[k]) * w
	end
	return o
end
local STEP1, STEP2, PUSH, SAT = 0.24, 0.46, 0.64, 1.02 -- правая на конце крыла, левая у плеча, оттолкнулся, сел
Moth.board = { long = 1.5, root = 0.3, free = 0.98, sat = SAT, weight = 3.4, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local on = 1 - ease((t - PUSH - 0.04) / 0.3)
	local w = ramp(side, on)
	if t > 0.3 then
		one.body.own.greet = nil
	end
	local x = if side < 0 then "L" else "R"
	local d1, d2 = hill(t, STEP1 - 0.03, STEP1 + 0.06, STEP1 + 0.1, STEP1 + 0.26), hill(t, STEP2 - 0.03, STEP2 + 0.07, PUSH - 0.04, PUSH + 0.08)
	w["f" .. x] += -0.04 * d1 - 0.07 * d2 + 0.12 * hill(t, PUSH, PUSH + 0.14, PUSH + 0.2, PUSH + 0.5)
	w.roll += side * 0.05 * d2 - side * 0.05 * hill(t, PUSH, PUSH + 0.1, PUSH + 0.16, PUSH + 0.5)
	local sit = hill(t, SAT - 0.03, SAT + 0.1, SAT + 0.13, SAT + 0.42)
	w.y = -0.1 * sit - 0.05 * d2
	w.pitch = 0.03 + 0.05 * sit
	w.look = -side * 0.75 * (1 - ease((t - 0.3) / 0.45))
	w.perk = 0.5 * (1 - ease((t - 0.4) / 0.3)) + 0.7 * sit
	w.f += 0.16 * sit
	w.h += 0.1 * sit
	one.body.own.put = w
	return "offer", 0.16
end }
function Moth.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local b = one.body
	local g = b.own.greet
	if not g then
		g = { L = 0, R = 0, upL = 0, upR = 0, see = 0, t = t, side = one.side }
		b.own.greet = g
	end
	local dt = clamp(t - g.t, 0, 0.1)
	g.t = t
	local guest: Vector3 = b.own.guest or V3(9 * one.side, 0, 0)
	local give = ease((0.74 - left) / 0.34) -- пора стелить
	local close = ease((13 * b.s / 1.6 - (guest * V3(1, 0, 1)).Magnitude) / 3)
	for n, x in { "L", "R" } do
		local mine = ease((guest.X * (n * 2 - 3) + 1.5) / 3)
		local w = if n * 2 - 3 == one.side then give else 0
		g[x] += (w - g[x]) * (1 - exp(-dt * 26))
		g["up" .. x] += (close * mine * (1 - w) - g["up" .. x]) * (1 - exp(-dt * 12))
	end
	g.side, g.see = one.side, close
	return Saddle.call(one, t, max(left, 0.5), at), { reach = 0 } -- до спины далеко: к ней ведёт крыло
end
function Moth.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Moth.plant(b)
	local H = ride.hip * k
	local p1: Vector3, p2: any = flipX(tread(b, side, 1), side), flipX(tread(b, side, 2), side)
	if t < PUSH then
		one.p2 = p2
	else
		p2 = one.p2 or p2 -- крыло уже уходит из-под ноги
	end
	local step2: Vector3 = p2
	local from = V3(X * b.s, 0, Z * b.s)
	local top = max(H.Y, step2.Y) + 0.75 + 0.35 * k
	local hip: Vector3 = Kit.herm({
		{ 0, from, V3(1.5, 0, 0) }, { STEP1, from:Lerp(p1, 0.72) * V3(1, 0, 1) + V3(0, p1.Y * 0.55, 0), (step2 - from) * V3(2.1, 1.6, 2.1) },
		{ STEP2, p1:Lerp(step2, 0.72) + V3(0, -0.06, 0), (step2 - p1) * V3(1.9, 1.2, 1.9) }, { PUSH, step2:Lerp(H, 0.22) * V3(1, 0, 1) + V3(0, step2.Y - 0.1 * k, 0), V3((H.X - step2.X) * 1.9, 3.2, (H.Z - step2.Z) * 1.6) },
		{ 0.83, V3(step2.X * 0.28, top, H.Z * 0.9 + step2.Z * 0.1), V3(-step2.X * 1.7, 0, 0) }, { SAT, H, V3(0, -4.5, 0) }, { 2, H, Vector3.zero },
	}, min(t, SAT))
	local s = Stance.of({})
	s.hip = hip / k
	local turn: number = -pi / 2 * (1 - ease((t - 0.44) / 0.42))
	local dip = hill(t, STEP2 - 0.04, STEP2 + 0.07, PUSH - 0.06, PUSH + 0.04)
	local air = hill(t, PUSH, 0.78, 0.9, SAT)
	s.lean = V3(0.16 * hill(t, 0, 0.16, 0.5, 0.7) + 0.16 * dip + 0.12 * air, turn, -0.08 * air)
	s.back = V3(0.1 + 0.2 * dip + 0.14 * air, -0.15 * sin(TAU * clamp(t / 0.5, 0, 1)), 0)
	s.look = V3(turn * 0.2, -0.22 * hill(t, 0, 0.1, 0.42, 0.66), 0)
	-- Ноги: правая, левая, потом правая проходит позади над спиной на другую сторону.
	local aside = V3(0, 0, 0.5 * k)
	local rf = step_(t, from + aside, p1 + V3(0, 0, 0.12), 0.01, STEP1, 1.15)
	local lf = step_(t, from - aside, step2 + V3(0, 0, -0.1), STEP1 - 0.06, STEP2, 0.7)
	local sr, sl = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local seat = Kit.seat(b).Position
	local over: any = { { STEP2 + 0.04, p1 + V3(0, 0, 0.12) }, { PUSH, hip + V3(-1.3, 0.7, 1.15) * k }, { 0.8, V3(-0.2, seat.Y + 0.35, seat.Z + 1.9 * k) }, { 0.94, V3(sr.X + 0.35, seat.Y - 0.3, seat.Z + 0.9 * k) }, { SAT + 0.04, sr } }
	if t > STEP2 + 0.04 then
		rf = keys(over, t)
	end
	local hang = hip + V3(-0.35 * k, 0.25 * k, 0.25 * k)
	if t > PUSH + 0.02 then
		lf = (keys({ { PUSH + 0.02, step2 + V3(0, 0, -0.1) }, { 0.8, hang }, { SAT + 0.02, sl } }, t) :: Vector3)
	end
	s.lf, s.rf = V3(-lf.X, lf.Y, lf.Z) / k, rf / k
	local toe = 0.6 * hill(t, PUSH - 0.02, PUSH + 0.06, 0.84, 1)
	s.lt, s.rt = V3(turn, toe + 0.4 * hill(t, STEP1 - 0.08, STEP1, STEP1 + 0.08, STEP2 - 0.02), 0), V3(-turn, 0.4 * hill(t, 0, 0.06, 0.12, STEP1) + 0.7 * hill(t, STEP2, STEP2 + 0.08, 0.88, 1.02), 0)
	-- Руки: разбег, потом левая и правая берут усики.
	local run = sin(TAU * clamp(t / (2 * (STEP2 - 0.02)), 0, 1))
	s.lh = V3(0.5, -1.55, 0.55 * run):Lerp(V3(0.5, -0.4, -1.35), ease((t - 0.46) / 0.16))
	s.rh = V3(0.55, -1.5, -0.55 * run):Lerp(V3(1.05, -0.5, -0.5), hill(t, 0.48, 0.66, 0.8, 0.95)):Lerp(V3(0.45, -0.5, -1.4), ease((t - 0.84) / 0.14))
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.18))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.42)
	s.back += V3(0.28 * give, 0, 0)
	s.look += V3(0, -0.2 * give, 0)
	local o: any = { step = t < 0.66 }
	local function hand(x: number, w: number): any
		return if w > 0 then { at = flipX(Kit.grip(b, x), side), n = V3(-0.45 * x * side, 0.85, 0.1), w = w } else nil
	end
	o.lh = hand(if side < 0 then -1 else 1, ease((t - 0.66) / 0.16))
	o.rh = hand(if side < 0 then 1 else -1, ease((t - 0.92) / 0.14))
	return s, o
end

---------------------------------------------------------------------------
-- Сход: перекинул ногу назад, встал на крыло и спрыгнул к морде
---------------------------------------------------------------------------
local OFF, HOP, LAND = 0.38, 0.47, 0.73 -- стоит на крыле, оттолкнулся, на снегу
local GO, TURN = V3(-3.4, 0, -2.3), -1.05
Moth.leave = { long = 1.12, off = OFF, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local x = if side < 0 then "L" else "R"
	local w = ramp(side, ease(t / 0.24) * (1 - ease((t - HOP) / 0.3)))
	local press, free = hill(t, OFF - 0.05, OFF + 0.05, HOP - 0.02, HOP + 0.08), hill(t, HOP, HOP + 0.13, HOP + 0.18, HOP + 0.5)
	w["f" .. x] += -0.07 * press + 0.34 * free
	w["h" .. x] += 0.2 * free
	w["s" .. x] += 0.4 * ease((t - HOP) / 0.3) -- игрок стоит рядом: крыло отведено назад
	w.roll += side * 0.05 * press - side * 0.05 * free
	w.look = -side * 0.8 * ease((t - 0.3) / 0.35)
	w.y = 0.05 * free
	w.perk = 0.3 + 0.5 * free
	one.body.own.put, one.body.own.part = w, side
	return "offer", 0.12
end }
function Moth.spot(one: any): CFrame
	local s = one.body.s
	return CF(-GO.X * s * one.side, 0, GO.Z * s) * A(0, -one.side * TURN, 0)
end
function Moth.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Moth.plant(b)
	local H = ride.hip * k
	if t < 0.1 then
		one.fly = H
	end
	H = one.fly or H
	if t < HOP then
		one.p2 = { flipX(tread(b, side, 3), side), flipX(tread(b, side, 4), side) }
	end
	local l1: Vector3, r1: Vector3 = one.p2[1], one.p2[2]
	local p2 = (l1 + r1) / 2
	local go = V3(GO.X, 0, GO.Z) * b.s
	local seat = Kit.seat(b).Position
	local stand = p2
	local air = LAND - HOP
	local vy = -stand.Y / air - workspace.Gravity * 0.36 * air / 2 -- с такой скоростью приходит на снег
	local hip: Vector3
	if t < HOP then
		hip = Kit.herm({
			{ 0, H, Vector3.zero }, { 0.2, H:Lerp(stand, 0.35) * V3(1, 0, 1) + V3(0, max(H.Y, p2.Y) + 0.55, 0), V3((stand.X - H.X) * 3, 0, (stand.Z - H.Z) * 3) },
			{ OFF, stand + V3(0, -0.1, 0), V3(0, -2, 0) }, { HOP, stand + V3(-0.12, -0.16, -0.12), V3((go.X - stand.X) * 3, 1, (go.Z - stand.Z) * 3) },
		}, t)
	else
		local u = clamp(t - HOP, 0, air)
		local start = stand + V3(-0.12, -0.16, -0.12)
		-- Ноги приземляются впереди таза, разгон гаснет в приседе.
		local w = t - HOP - air
		local way_ = 0.75 * u / air + (if w > 0 then Kit.herm({ { 0, 0, 0.75 / air }, { 0.174, 0.25, 0 }, { 1, 0.25, 0 } }, w) else 0)
		local over = start:Lerp(go, way_)
		hip = V3(over.X, start.Y + (go.Y - start.Y) * u / air, over.Z) + V3(0, workspace.Gravity * 0.36 / 2 * u * (air - u), 0)
		if t > LAND then
			hip = V3(hip.X, 0, hip.Z) + V3(0, go.Y + Kit.herm({ { 0, 0, vy }, { 0.11, 0.055 * vy, 0 }, { 0.36, 0, 0 }, { 1, 0, 0 } }, t - LAND), 0)
		end
	end
	local s = Stance.of({})
	s.hip = hip / k
	local turn: number = keys({ { 0, 0 }, { 0.08, -0.05 }, { 0.36, -1.15 }, { HOP, -1.25 }, { 0.95, TURN } }, t)
	local swing = hill(t, 0.04, 0.16, 0.26, 0.4)
	local dip = hill(t, LAND - 0.03, LAND + 0.1, LAND + 0.13, 1.1)
	s.lean = V3(0.3 * swing + 0.12 * hill(t, OFF - 0.05, OFF + 0.03, HOP - 0.02, HOP + 0.1) + 0.2 * dip, turn, 0)
	s.back = V3(0.25 * swing + 0.3 * dip - 0.1 * hill(t, HOP, HOP + 0.08, LAND - 0.05, LAND), 0, 0)
	s.look = V3(turn * 0.15, -0.3 * hill(t, 0.3, 0.42, 0.6, LAND) + 0.1 * ease((t - LAND) / 0.2), 0)
	local sl, sr = V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, ride.rf * k
	local way = A(0, turn, 0)
	local lf: Vector3 = (keys :: any)({ { 0.02, sl }, { 0.22, l1 + V3(0, 0.5, 0) }, { 0.3, l1 } }, t)
	local rf: Vector3 = (keys :: any)({ { 0.02, sr }, { 0.13, V3(sr.X + 0.1, seat.Y - 0.1, seat.Z + 1.2 * k) }, { 0.24, V3(0, seat.Y + 0.45, seat.Z + 1.7 * k) }, { 0.34, r1 + V3(0.1, 0.9, 0.5) }, { OFF + 0.02, r1 } }, t)
	local function land(x: number, foot: Vector3, a: number): Vector3
		local home = go + A(0, TURN, 0) * V3(0.5 * k * x, 0, 0)
		if t < HOP + 0.02 then
			return foot
		end
		local u = ease((t - HOP - 0.02) / (LAND + a - HOP - 0.02))
		local flying = hip + way * V3(0.4 * k * x, 0, 0) + V3(0, 0.28 * k * hill(t, HOP, HOP + 0.1, HOP + 0.12, LAND), 0)
		return foot:Lerp(flying, ease((t - HOP - 0.02) / 0.07)):Lerp(home, u)
	end
	local fl: any, fr: any = land(-1, lf, 0), land(1, rf, 0.02)
	s.lf, s.rf = V3(-fl.X, max(0, fl.Y), fl.Z) / k, V3(fr.X, max(0, fr.Y), fr.Z) / k
	local toe = 0.55 * hill(t, HOP - 0.05, HOP + 0.05, LAND - 0.08, LAND)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe + 0.6 * swing, 0)
	local up, calm = hill(t, HOP - 0.02, HOP + 0.1, LAND, LAND + 0.2), ease((t - LAND) / 0.3)
	s.lh = V3(0.7, -1.0, -0.9):Lerp(V3(1.35, -0.1, -0.1), up):Lerp(V3(0.35, -1.95, 0), calm * (1 - up))
	s.rh = V3(0.7, -1.0, -0.9):Lerp(V3(1.35, 0.05, 0), up):Lerp(V3(0.35, -1.95, 0), calm * (1 - up))
	s = Stance.mix(ride, s, ease(t / 0.16))
	local o: any = { step = t > 0.34 }
	local function hand(x: number, w: number): any
		return if w > 0 then { at = flipX(Kit.grip(b, x), side), n = V3(-0.45 * x * side, 0.85, 0.1), w = w } else nil
	end
	o.lh = hand(if side < 0 then -1 else 1, 1 - ease((t - 0.3) / 0.12))
	o.rh = hand(if side < 0 then 1 else -1, 1 - ease((t - 0.1) / 0.12))
	return s, o
end

---------------------------------------------------------------------------
-- Прощание: потянулся усиками, взмахнул и улетел вверх
---------------------------------------------------------------------------
local UP = 1.05
function Moth.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local own = b.own
	local side: number = own.part or -1
	own.bye = t
	local nod = hill(t, 0.1, 0.35, 0.55, 0.8)
	local go = t - UP
	local off = ease((go + 0.12) / 0.3)
	own.put = { look = -side * 0.8 * (1 - ease((go + 0.1) / 0.4)), nose = -0.16 * nod, perk = 0.3 + 0.5 * nod, pitch = 0.03 + 0.24 * off, fly = off, zeal = 1.1 * off, rate = 2.3, f = -0.3 + 0.5 * off + 0.5 * hill(go, -0.22, -0.04, 0, 0.12), h = -0.34 + 0.45 * off, s = 0.56, p = 1.32 + 0.1 * off, tuck = off, a1 = -0.62 + 0.3 * off, a2 = -0.72 + 0.2 * off }
	local x = if side < 0 then "L" else "R"
	local aside = 1 - ease((go - 0.55) / 0.4) -- рядом игрок: крыло с его стороны отведено назад
	own.put["s" .. x], own.put["f" .. x] = 0.5 * aside, 0.1 * aside
	if go < 0 then
		own.beat = 0
		return q.at, "away", 0.2, false
	end
	if not q.flew then
		q.flew = true
		own.boost = 1
		wash(q.at, 2.6, 10, 3)
		tools.hear(q.at.Position, "bo_fly", 1.4, 0.7)
		Sound.voice(b.rig.id, "call", q.at.Position, 0.6)
	end
	q.v = min(22, q.v + 24 * ease(go / 0.5) * dt) -- сперва вверх, потом вперёд
	q.rise = min(20, (q.rise or 3) + 19 * dt)
	local curve = Kit.veer(q, dt, 2, go / 0.5) + 0.9 * sin(go * 2.6) * ease(go / 0.6)
	q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt) + V3(0, q.rise * dt, 0)
	local gone = go > 2
	if gone then
		Fx.burst(q.at * CF(0, 4, 0), 24, DUST)
	end
	return q.at, "away", 0.2, gone
end

---------------------------------------------------------------------------
-- Трюк
---------------------------------------------------------------------------
local LONG = 4.6
local SIT, JUMP, TOP, CATCH, SNOW, GULP = 1.72, 2.08, 2.62, 2.66, 3.78, 4.16 -- фонарик ушёл вверх, прыгнул, наверху, поймал, сел, проглотил свет
Moth.trick = { long = LONG, sound = CATCH / LONG, event = "big" }
-- Конец удочки: покачал влево, вправо, влево и дёрнул вверх. В studs от середины зверя.
local SWAY = { { 0.46, 0.6 }, { 0.82, -3.6 }, { 1.2, 4 }, { 1.52, -3 }, { SIT + 0.02, 0.4 } } -- шире и выше головы седока: с камеры игры он не закрывает огонёк
local function bait(t: number): number
	return keys(SWAY, t)
end
-- Высота полёта, studs: присел, выстрелил на ударе крыльев, повис, два раза подгрёб и сел.
local SOAR = { { JUMP - 0.09, 0, 0 }, { JUMP + 0.07, 1.35, 20 }, { TOP, 6, 0.6 }, { 2.86, 5.2, -3.5 }, { 3.04, 5.1, 1.2 }, { 3.26, 4.1, -8 }, { 3.44, 3, -4 }, { SNOW, 0, -7 } }
local BEAT = { -- передние крылья: замах, удар, раскинул, подгребает
	{ SIT - 0.1, 0.1 }, { JUMP - 0.04, 1.02 }, { JUMP + 0.2, -0.72 }, { JUMP + 0.42, 0.32 }, { 2.76, 0.34 }, { 2.84, 0.5 }, { 3.0, -0.5 }, { 3.18, 0.62 }, { 3.34, -0.45 }, { 3.52, 0.6 }, { 3.68, -0.28 }, { 3.84, 0.12 }, { 4.1, -0.28 }, { LONG, -0.3 },
}
function P.trick(o: any, p: number, i: Kit.Info)
	P.idle(o, p, i)
	local t = (i.own.trick or 0) * LONG
	local calm = 1 - hill(t, 0, 0.35, LONG - 0.5, LONG - 0.05)
	o.look, o.tilt, o.nose = o.look * calm, o.tilt * calm, o.nose * calm
	-- Глаз не сводит с огонька: сперва усики, потом голова, за ней корпус.
	local see = hill(t, 0.3, 0.55, 1.78, 1.95)
	local head, body = bait(t - 0.09), bait(t - 0.2)
	o.look += -0.21 * head * see
	o.yaw = -0.033 * body * see
	o.roll += -0.036 * body * see
	o.x = 0.07 * body * see
	o.tilt += 0.05 * body * see
	o.nose += 0.16 * see
	local itch = hill(t, 0.7, 1.5, SIT, SIT + 0.1)
	o.quiver = 0.05 * itch
	o.perk = hill(t, 0.25, 0.45, 2.7, 3.1) + 0.5 * hill(t, GULP, GULP + 0.14, GULP + 0.2, LONG)
	local crouch = hill(t, SIT - 0.02, SIT + 0.22, JUMP - 0.02, JUMP + 0.06)
	local up = hill(t, SIT, SIT + 0.16, JUMP + 0.16, TOP + 0.1)
	local fly = ease((t - JUMP) / 0.14) * (1 - ease((t - SNOW + 0.08) / 0.1))
	local pose = hill(t, JUMP + 0.24, TOP, 2.78, 3.0) -- раскинулся против луны
	local land = hill(t, SNOW - 0.02, SNOW + 0.1, SNOW + 0.14, SNOW + 0.45)
	local hug = hill(t, CATCH - 0.14, CATCH, GULP, GULP + 0.2)
	local gulp = hill(t, GULP - 0.12, GULP, GULP + 0.02, GULP + 0.12)
	local soar: number = if t > JUMP - 0.09 and t < SNOW then Kit.herm(SOAR, t) else 0
	i.own.soar = soar * 0.8
	o.y += soar / 1.594 - 0.3 * crouch - 0.2 * land - 0.05 * gulp
	o.pitch += -0.13 * crouch + 0.5 * hill(t, JUMP, JUMP + 0.24, 2.74, 3.1) - 0.04 * hill(t, 3.1, 3.3, 3.5, 3.7) + 0.14 * hill(t, 3.5, 3.66, SNOW, SNOW + 0.2) - 0.06 * land
	o.nose += 0.55 * up - 0.2 * pose - 0.34 * hug * (1 - fly * 0.4) + 0.3 * hill(t, GULP - 0.02, GULP + 0.1, GULP + 0.16, LONG)
	o.still, o.fly, o.zeal = 1, 0, 0
	local w = hill(t, SIT - 0.1, SIT + 0.02, 4.1, LONG - 0.1)
	local f = keys(BEAT, t)
	o.f += (f - o.f) * w
	o.h += (0.75 * keys(BEAT, t - 0.045) - 0.05 - o.h) * w
	local down = clamp((keys(BEAT, t - 0.04) - keys(BEAT, t + 0.04)) * 1.2, -1, 1) -- удар: передний край вниз; подъём: торцом
	o.p += (0.05 + 0.25 * down) * fly - 0.16 * pose
	o.s += 0.08 * fly
	o.hs += 0.12 * pose
	o.tuck = fly
	o.a1 += 0.35 * pose - 0.25 * crouch + 0.1 * fly
	o.a2 += 0.35 * pose - 0.1 * gulp
	o.t1 += 0.15 * fly
	o.swell += 0.1 * gulp
end
local WOOD, CORD, LAMP, CAP = Color3.fromHex("8A5A3C"), Color3.fromHex("F4EFE6"), Color3.fromHex("FFE38A"), Color3.fromHex("6B4A8A")
local function rod(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt((from + to) / 2, to)
end
function Moth.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local b, t, hits = one.body, u * LONG, one.hits
	local base: CFrame = one.at
	local big = b.s / 1.594
	if t < 0.1 then
		hits.draw, hits.jump, hits.catch, hits.snow, hits.gulp, one.lamp, one.lampV = false, false, false, false, false, nil, nil
	end
	local function once(key: string, at: number): boolean
		if t >= at and not hits[key] then
			hits[key] = true
			return true
		end
		return false
	end
	local rise = Kit.seat(b).Position.Y - (3.92 + PERCH) * b.s -- насколько седло сейчас выше, чем когда мотылёк сидит
	-- Удочка: достал из-за спины, качает, вскинул, после броска убрал за спину.
	local out, away = ease((t - 0.1) / 0.3), ease((t - 2.95) / 0.35)
	local show = out * (1 - ease((t - 3.2) / 0.16))
	local yank, drop = ease((t - SIT) / 0.28), ease((t - JUMP - 0.1) / 0.4)
	local x = bait(t)
	local k: number = one.doll.k
	local seat = Kit.seat(b).Position
	local shoulder = seat + V3(0, 2.3 * k, 0)
	local hand = shoulder + V3(1.15 + 0.09 * x, 0.15, -1.3) * k
	hand = hand:Lerp(shoulder + V3(0.95, 1.25, -0.75) * k, yank):Lerp(shoulder + V3(1.15, 0.35, -1.3) * k, drop)
	hand = (shoulder + V3(1.1, 0.5, 0.75) * k):Lerp(hand, out):Lerp(shoulder + V3(1.1, 0.5, 0.75) * k, away)
	local aim = V3(x * 1.1, 10.4 * big, -6.4 * big) + V3(0, rise, 0)
	aim = aim:Lerp(V3(0.5, 14 * big + rise, -3.4 * big), yank):Lerp(V3(0.3, 6.6 * big + rise, -5.6 * big), drop)
	local dir = (aim - hand).Unit
	dir = V3(0.25, 0.9, 0.5).Unit:Lerp(dir, ease((t - 0.16) / 0.34)):Lerp(V3(0.25, 0.9, 0.5).Unit, away).Unit
	local long = 6.2 * big * show
	local tip = hand + dir * long
	-- Фонарик висит на нитке и догоняет её конец.
	local string_ = 1.25 * big
	local goal = tip - V3(0, string_, 0)
	local lamp: Vector3 = one.lamp or goal
	local v: Vector3 = one.lampV or Vector3.zero
	local n = max(1, math.ceil(dt / 0.01))
	for _ = 1, n do
		v += ((goal - lamp) * 150 - v * 11) * dt / n
		lamp += v * dt / n
	end
	local mouth = Kit.bone(b, "Head") * (V3(0, 2.95, -2.35) * b.s - b.homes.Head)
	local held = ease((t - CATCH + 0.16) / 0.16)
	if t < CATCH then
		local hang = lamp - tip
		lamp = tip + hang.Unit * clamp(hang.Magnitude, 0.01, string_ * 1.15)
		lamp = V3(lamp.X, min(lamp.Y, tip.Y - 0.45 * string_ * show), lamp.Z) -- над концом удочки не взлетает
	end
	one.lamp, one.lampV = lamp, v
	lamp = lamp:Lerp(mouth, held)
	local glow = show * (1 + 0.05 * sin(t * 9))
	if t > CATCH then
		glow = 1 + 0.35 * exp(-(t - CATCH) * 7) * sin((t - CATCH) * 30)
	end
	glow *= 1 - ease((t - GULP + 0.1) / 0.12)
	if show > 0.02 then
		tools.prop(one, "rod", V3(0.2, 0.2, max(0.1, long * 1.06)), base * rod(hand - dir * 0.25, tip), WOOD)
		if t < CATCH then
			tools.prop(one, "cord", V3(0.07, 0.07, max(0.05, (tip - lamp).Magnitude)), base * rod(lamp, tip), CORD)
		end
	elseif t > 1 then
		tools.bare(one, "rod")
	end
	if t >= CATCH and one.props.cord then
		tools.bare(one, "cord")
	end
	if glow > 0.02 and t > 0.12 then
		local size = 1.15 * big * glow
		local at = base * CF(lamp)
		local ball: BasePart = tools.prop(one, "lamp", V3(size, size * 1.1, size), at, LAMP)
		if not hits.lit or hits.lit ~= ball then
			(hits :: any).lit = ball
			ball.Material = Enum.Material.Neon
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = LAMP, 14, 1.6, false
			light.Parent = ball
		end
		tools.prop(one, "cap", V3(size * 0.6, size * 0.3, size * 0.6), at * CF(0, size * 0.52, 0), CAP)
		tools.prop(one, "foot", V3(size * 0.5, size * 0.24, size * 0.5), at * CF(0, -size * 0.52, 0), CAP)
	elseif t > GULP then
		tools.bare(one)
	end
	if once("draw", 0.34) then
		tools.hear(base.Position, "tok", 1.5, 0.4)
	end
	if once("jump", JUMP + 0.05) then
		wash(base, 2.6, 10, 4)
		tools.hear(base.Position, "bo_fly", 1.25, 0.9)
		tools.hear(base.Position, "jump", 0.9, 0.5)
	end
	if once("catch", CATCH) then
		Fx.burst(base * CF(mouth), 30, DUST)
		tools.hear(base.Position, "near", 1.6, 0.6)
	end
	if once("snow", SNOW) then
		wash(base, 2.2, 9, 3)
		tools.hear(base.Position, "snow_hit", 1.2, 0.4)
	end
	if once("gulp", GULP) then
		Fx.burst(base * CF(mouth), 14, DUST)
		tools.hear(base.Position, "tok", 0.7, 0.5)
		Sound.voice(b.rig.id, "soft", base.Position, 0.7)
	end
	-- Седок: левой держится за усик, правой водит удочкой; в прыжке прижался, наверху откинулся, потом хлопает себя по бедру от смеха.
	local hold = hill(t, 0.06, 0.24, 3.2, 3.5)
	local jolt = hill(t, JUMP, JUMP + 0.08, JUMP + 0.16, TOP - 0.1)
	local wow = hill(t, TOP - 0.1, TOP + 0.06, 2.9, 3.15)
	local sit = hill(t, SNOW - 0.03, SNOW + 0.09, SNOW + 0.12, SNOW + 0.45)
	local fun = hill(t, 3.92, 4.08, 4.3, LONG - 0.05)
	local tease = hill(t, 0.4, 0.6, SIT, SIT + 0.15)
	s.back += V3(0.12 * tease - 0.22 * yank * (1 - drop) + 0.3 * jolt - 0.3 * hill(t, JUMP + 0.24, TOP, 2.74, 3.1) + 0.3 * sit - 0.12 * fun, -0.05 * x * tease, 0.035 * x * tease)
	s.look += V3(-0.09 * x * tease, 0.12 * tease + 0.55 * yank * (1 - drop) + 0.15 * wow - 0.2 * sit + 0.1 * fun * sin(t * 15), 0)
	s.hip += V3(0, 0.12 * hill(t, TOP - 0.08, TOP + 0.1, TOP + 0.18, 2.95), 0)
	local pat = abs(sin((t - 3.92) * 11)) * fun
	hands.rh = if hold > 0 then { p = hand, on = hold } else { free = fun }
	s.rh = s.rh:Lerp(V3(0.55, -1.35 + 0.3 * pat, -0.55), fun)
	local _ = flipX
end
function Moth.flap(one: any, tools: any)
	one.body.own.boost = 1
	local base: CFrame = one.at
	wash(CF(base.X, base.Y - one.up, base.Z) * base.Rotation, 2.4, 8, math.ceil(3 * clamp(1.2 - one.up / 12, 0.25, 1)))
	tools.hear(base.Position, "bo_fly", 1.45, 0.6)
end
function Moth.thud(one: any, power: number, tools: any)
	wash(one.at, 2, 8, 2)
	tools.hear(one.at.Position, "snow_hit", 1.4, 0.25 * power)
end
local _, _ = DUST, exp

return Moth :: Kit.Look
