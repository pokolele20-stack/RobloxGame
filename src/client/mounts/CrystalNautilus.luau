--!strict
-- Кристальный наутилус. Характер: старый ворчливый буксир; седок стоит на капюшоне, как на водном мотоцикле, и держится за кристаллы. Главный миг: подобрал щупальца и раскрутился волчком, как фигурист.
-- Как плавают наутилусы на самом деле: раковиной вперёд. Толчок: голова рывком уходит в раковину и выдавливает воду через воронку под ней, щупальца схлопываются пучком по струе.
-- Скольжение: голова медленно выходит, набирает воду, щупальца распускаются. Струя бьёт ниже середины тела, поэтому раковина на каждом толчке кивает, как маятник.
-- В воде он поплавок: нагрузили, осел; отпустили, выскочил и закачался. Отсюда посадка, сход и прыжок.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли. Ось −Z это ход, морда смотрит назад: модель повёрнута на пол-оборота в finish.
local Env = require(script.Parent.Parent.Env)
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local TAU = pi * 2
local LONG = 4.7 -- трюк, секунды
local HOVER, BACK = 0.46, -2.4 -- висит над снегом; раковина впереди седока

local DROPS: Make.Burst = { color = Color3.fromHex("58BCE8"), color2 = Color3.fromHex("A5E2F8"), size = 0.4, life = 0.4, speed = 17, spread = 30, drag = 1, gravity = 46, smoke = true, glow = 0 }
local RING: Make.Burst = { color = Color3.fromHex("93C8E9"), color2 = Color3.fromHex("CFE9F8"), size = 2, life = 0.6, speed = 40, smoke = true, glow = 0, spread = 9, drag = 2.4, gravity = 4 }
local WHIRL: Make.Burst = { color = Color3.fromHex("9CCDEB"), color2 = Color3.fromHex("D9EEFA"), size = 0.9, life = 0.5, speed = 9, smoke = true, glow = 0, spread = 30, gravity = 10 }
local CLOD: Make.Burst = { color = Color3.fromHex("7DBCE2"), color2 = Color3.fromHex("B9DDF2"), size = 0.5, life = 0.6, speed = 30, smoke = true, glow = 0, spread = 15, gravity = 55 }
local SNOW: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 1, life = 0.5, speed = 11, smoke = true, spread = 42, gravity = 20 }

local Nautilus: any = {
	height = 9, run = 36, soak = 0.45, nose = 5.6, zoom = 22, bounce = 9, bow = 1, turn = 1.05, room = 11, spring = 1.1, loft = 0.2, settle = 0.3, off = 7.6, print = 0, fidget = true, bye = true, close = 0.78,
	seat = V3(0, 3.1, 1), grip = { V3(0.4, 4, -0.7) }, wide = 2.1, hang = V3(1, -2, 0), legs = {},
	glide = { fall = 13, flap = 47, over = 13 },
	gaits = { -- шаг это один толчок струёй
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.55 + 0.045 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 14, rate = function(v) return 1.05 + 0.014 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = { Crest = { 3.6, 0.26, 0.05 } },
	poses = {},
}
local P = Nautilus.poses

---------------------------------------------------------------------------
-- Голова и щупальца
---------------------------------------------------------------------------
-- Концы вторых звеньев, по ним меряется длина.
local TIP: { [string]: Vector3 } = { A = V3(1.9, 1.75, -3.03), B = V3(1.3, 1.07, -3.6), C = V3(0.43, 1.84, -3.84), D = V3(1.33, 0.06, -2.53) }
type Arm = {
	name: string, kind: string, side: number, i: number, i2: number, j: Vector3, v1: Vector3, v2: Vector3, l1: number, l2: number, r1: Vector3, r2: Vector3, out: Vector3, seed: number,
	d1: Vector3, d2: Vector3, s1: Vector3, s2: Vector3, k: Vector3, e: Vector3,
}
local function build(b: any)
	local list: { Arm } = {}
	for n, kind in { "A", "B", "C", "D" } do
		for _, side in { -1, 1 } do
			local name = kind .. (if side < 0 then "L" else "R")
			local j, k = b.homes["Tent" .. name], b.homes["Tent" .. name .. "2"]
			local tip = TIP[kind] * V3(side, 1, 1) * b.s
			local v1, v2 = k - j, tip - k
			table.insert(list, {
				name = name, kind = kind, side = side, i = b.index["Tent" .. name], i2 = b.index["Tent" .. name .. "2"], j = j, v1 = v1, v2 = v2, l1 = v1.Magnitude, l2 = v2.Magnitude, r1 = v1.Unit, r2 = v2.Unit,
				out = (v1 * V3(1, 1, 0)).Unit, seed = n * 1.7 + side * 0.9, d1 = v1.Unit, d2 = v2.Unit, s1 = Vector3.zero, s2 = Vector3.zero, k = k, e = tip,
			})
		end
	end
	b.fan = list
	local bones: { number } = {}
	for _, a in list do
		table.insert(bones, a.i)
		table.insert(bones, a.i2)
	end
	b.fanBones = bones
end
local function turnTo(from: Vector3, to: Vector3): CFrame -- кратчайший поворот одного направления в другое
	local x = from:Cross(to)
	local m = x.Magnitude
	return if m < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(x / m, math.atan2(m, from:Dot(to)))
end
-- Голова в осях земли под зверем. Насколько она ушла в раковину, дописывается один раз за кадр, поверх того, что решил Kit.
local function head(b: any): CFrame
	if b.fresh then
		b.fresh = false
		local node = b.rig.nodes[b.index.Head]
		node.rot = CF(0, 0, (b.o.ret or 0) * b.s) * node.rot
	end
	return Kit.bone(b, "Head")
end
local function onHood(b: any, p: Vector3): Vector3
	return head(b) * (p * b.s - b.homes.Head)
end
local FUNNEL, SPOUT = V3(0, 0.74, -2.05), V3(0, -0.34, -1).Unit
local function hear(at: Vector3, name: string, pitch: number, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 80 then
		Sound.play(name, pitch, loud * (1 - far / 80))
	end
end
-- Струя из воронки: одна труба воды, у дула толстая, к концу сужается и рвётся на брызги; снег, по которому она прошла, вспухает.
local WET, GOBS, EACH, LIFE, SHOT = Color3.fromHex("96E1FA"), 32, 1 / 50, 0.27, 0.19 -- LIFE: сколько летит капля, SHOT: сколько бьёт воронка
type Gob = { part: BasePart, p: Vector3, v: Vector3, t: number, shot: number, k: number, prev: Gob? }
local function spray(b: any, k: number, dt: number)
	local base = b.base :: CFrame
	local h: CFrame = base * head(b)
	local at, way = h * (FUNNEL * b.s - b.homes.Head), h:VectorToWorldSpace(b.aim or SPOUT)
	if (Env.camera().CFrame.Position - at).Magnitude > 90 then
		return
	end
	if not b.gobs then
		b.gobs, b.gobAt = {}, 0
		local water = Instance.new("Model")
		water.Name, water.Parent = "Water", b.rig.model
		for _ = 1, GOBS do
			local part = Make.part(V3(0.1, 0.1, 0.1), CF(at), WET, water, Enum.Material.SmoothPlastic)
			local round = Instance.new("SpecialMesh")
			round.MeshType, round.Parent = Enum.MeshType.Sphere, part
			part.CastShadow, part.Transparency = false, 1
			table.insert(b.gobs, { part = part, p = at, v = way, t = 9, shot = 0, k = 1, prev = nil })
		end
	end
	local fly = b.vel * 0.45 + way * (24 + 8 * k)
	local owe = (b.gobOwe or 0) + dt
	while owe > EACH do
		owe -= EACH
		local last: Gob = b.gobs[max(1, b.gobAt)]
		b.gobAt = b.gobAt % GOBS + 1
		local g: Gob = b.gobs[b.gobAt]
		g.prev = if last ~= g and last.shot == b.shot and last.t < 9 then last else nil
		g.v, g.shot = fly, b.shot
		g.k = (0.35 + 0.65 * hill(b.jet or 9, 0, 0.05, b.shotFor - 0.09, b.shotFor)) * (1 + 0.12 * sin(b.gobAt * 2.3)) -- открыл воронку, дал, закрыл: концы тонкие
		g.p, g.t = at + (fly - b.vel) * owe, owe -- родилась owe назад: вода идёт ровно при любой частоте кадров
	end
	b.gobOwe = owe
end
local function gobs(b: any, dt: number)
	local floor = (b.base :: CFrame).Y
	for _, g in b.gobs or {} :: { Gob } do
		if g.t < 9 then
			g.t += dt
			g.v -= V3(0, (if b.aim then 58 else 26) * dt, 0) -- фонтан загибается дугой
			g.p += g.v * dt
			if g.t >= b.wetFor or g.p.Y < floor then -- конец струи рассыпался
				local wet = g.p.Y < floor + 0.5
				g.t = 9
				if b.t >= (b.mistAt or 0) then
					b.mistAt = b.t + 0.028
					Fx.burst(CFrame.lookAlong(V3(g.p.X, max(g.p.Y, floor + 0.2), g.p.Z), g.v.Unit * V3(1, if wet then -0.5 else 1, 1)) * A(-pi / 2, 0, 0), 5, DROPS)
				end
			end
		end
	end
	for _, g in b.gobs or {} :: { Gob } do
		local q = g.prev
		if g.t < 9 and q and q.t < 9 then
			local run = q.p - g.p
			local torn = clamp((q.t / b.wetFor - 0.55) / 0.35, 0, 1) -- к концу рвётся: круглые капли врозь
			local d = max(0.34, g.k * (b.jetK or 0.5) ^ 0.5 * 1.25 * (1 - q.t / b.wetFor) ^ 0.75)
			local off = V3(sin(g.k * 90 + g.shot), cos(g.k * 70 + g.shot), 0) * 0.5 * torn
			g.part.Size = V3(d, d, max(d, (1 - torn) * 2.1 * run.Magnitude))
			g.part.CFrame, g.part.Transparency = CFrame.lookAlong((g.p + q.p) / 2, run.Unit) * CF(off), 0
		elseif g.part.Transparency < 1 then
			g.part.Transparency, g.prev = 1, nil
		end
	end
end
-- Толчок отдаётся в снег: кольцо пыли разлетается в обе стороны и идёт вместе с ним, пока не осядет.
local function ring(b: any, k: number)
	local base = b.base :: CFrame
	if (Env.camera().CFrame.Position - base.Position).Magnitude > 90 then
		return
	end
	for n = -3, 3 do
		if n ~= 0 then
			local a = -(n + 0.6 * n / abs(n)) * 0.5
			local out = base:VectorToWorldSpace(V3(-sin(a), 0, -cos(a)))
			Fx.burst(CFrame.lookAlong(base.Position + b.vel * 0.04 + out * 3.4 + V3(0, 0.4, 0), (out * 30 + b.vel * 0.7 + V3(0, 2, 0)).Unit) * A(-pi / 2, 0, 0), math.ceil(6 * k), RING)
			Fx.burst(CFrame.lookAlong(base.Position + out * 2.2 + V3(0, 0.2, 0), (out * 20 + b.vel * 0.6 + V3(0, 15, 0)).Unit) * A(-pi / 2, 0, 0), math.ceil(4 * k), CLOD)
		end
	end
end
local function jet(b: any, power: number, long: number?, aim: Vector3?) -- long: во сколько раз дольше обычного; aim: воронка у них поворотная
	b.aim = aim
	b.shotFor, b.wetFor = SHOT * (long or 1), LIFE * (long or 1)
	b.jet, b.jetK, b.shot = 0, power, (b.shot or 0) + 1
	if b.state == b.gait or b.state == "trick" then
		ring(b, power)
	end
	hear((b.base :: CFrame).Position, "steam", 1.25 - 0.25 * power + 0.08 * sin(b.t * 31), 0.1 + 0.22 * power)
end

local DEFAULT: { [string]: number } = { ret = 0, bun = 0, fan = 0, droop = 0, limp = 0, stir = 1, rolls = 0 } -- голова в раковину; щупальца пучком, веером, вниз, безвольно; сколько сами шевелятся; крен в осях хода
function Nautilus.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		o[k] = o[k] or v
	end
	if not b.fan then
		build(b)
	end
	b.ndt, b.fresh = dt, true
	local own, i = b.own, b.info
	-- Волчок: угол помнится, и если трюк оборвали, он докручивается до целого оборота, а не отматывается.
	if b.state == "trick" then
		own.spin = near(own.turned or 0)
	else
		own.turned = 0
		own.spin = (own.spin or 0) * exp(-dt * 7)
	end
	local fast = clamp(i.speed / Nautilus.run, 0, 1)
	local drift = clamp(b.spin[3] * 0.07, -0.25, 0.25) * fast -- корму заносит наружу
	o.yaw = (o.yaw or 0) + pi + own.spin + drift
	-- Kit кренит по осям модели, а она задом наперёд: крен пересчитан в ход, внутрь поворота.
	local lean = clamp(b.spin[3] * 0.085 * fast, -0.24, 0.24)
	o.roll = -((o.roll or 0) + 1.35 * lean) - lean
	o.z = (o.z or 0) + BACK
	local swirl = A(0, own.spin, 0) -- в волчке середина между раковиной и седоком
	local off = V3(0, 0, 1.35)
	local moved = off - swirl * off
	o.x, o.z = (o.x or 0) + moved.X, o.z + moved.Z
	-- Толчки на ходу.
	local going = b.gait ~= "" and b.state == b.gait
	if going and (b.phase < (b.was0 or 1) - 0.5 or not b.went) then
		jet(b, if b.gait == "gallop" then 0.7 + 0.3 * fast else 0.35)
	end
	b.went, b.was0 = going, b.phase
	if b.jet then
		b.jet += dt
		b.spurt = b.base ~= nil
		if b.jet > b.shotFor then
			b.jet = nil
		end
	end
	-- Щупальца: куда смотрит каждое звено, в осях головы. Второе опаздывает за первым.
	local axis = V3(0, -0.1, -1).Unit
	local n = max(1, math.ceil(dt / 0.012))
	for _, a in b.fan :: { Arm } do
		local t = b.t
		local stir = o.stir * 0.16
		local d1 = a.r1:Lerp(axis + a.out * 0.16, clamp(o.bun, 0, 1)) + a.out * (o.fan * 0.8) + V3(0, -o.droop, 0.35 * o.droop)
		d1 += V3(sin(t * 1.3 + a.seed), cos(t * 1.1 + a.seed * 2), 0) * stir
		local d2 = (a.r2:Lerp(axis + a.out * 0.02, clamp(o.bun, 0, 1) * 0.9) + a.out * (o.fan * 1.1) + V3(0, -1.2 * o.droop, 0.2 * o.droop)):Lerp(V3(a.side * 0.3, -0.9, -0.3), o.limp)
		d2 += V3(sin(t * 1.3 + a.seed - 1.1), cos(t * 1.1 + a.seed * 2 - 1.1), 0) * stir * 2
		d2 += a.out * (o.whip or 0) * (b.phase_ or 0)
		d1, d2 = d1.Unit, d2.Unit
		for _ = 1, n do
			local h = dt / n
			a.s1 += ((d1 - a.d1) * 300 - a.s1 * 21) * h
			a.d1 += a.s1 * h
			a.s2 += ((d2 - a.d2) * 130 - a.s2 * 11) * h
			a.d2 += a.s2 * h
		end
	end
end
-- Где локоть: тянется к to, дуга к pole.
local function bow(a: Arm, to: Vector3, pole: Vector3): (Vector3, Vector3)
	local d = to - a.j
	local far = clamp(d.Magnitude, abs(a.l1 - a.l2) + 0.25 * a.l1, (a.l1 + a.l2) * 0.99)
	local dir = d.Unit
	local perp = pole - dir * pole:Dot(dir)
	perp = if perp.Magnitude > 1e-3 then perp.Unit else V3(0, 1, 0)
	local along = (a.l1 ^ 2 - a.l2 ^ 2 + far * far) / (2 * far)
	return a.j + dir * along + perp * sqrt(max(0, a.l1 ^ 2 - along * along)), a.j + dir * far
end
function Nautilus.plant(b: any, _: CFrame)
	local nodes, own = b.rig.nodes, b.own
	local h: CFrame = head(b) * CF(-b.homes.Head) -- точки покоя головы в осях земли
	local back = h:Inverse()
	for _, a in b.fan :: { Arm } do
		local d1, d2 = a.d1.Unit, a.d2.Unit
		local at: Vector3? = own["at" .. a.name]
		local w: number = own["w" .. a.name] or 0
		if at and w > 0 then -- подставляет щупальце
			local k, e = bow(a, back * at, back:VectorToObjectSpace(own.pole or V3(0, 1, 0)))
			d1, d2 = d1:Lerp((k - a.j).Unit, w).Unit, d2:Lerp((e - k).Unit, w).Unit
		end
		-- В снег не уходит: ложится на него.
		local k = h * (a.j + d1 * a.l1)
		local low = 0.24 * b.s
		if k.Y < low then
			d1 = (back * V3(k.X, low, k.Z) - a.j).Unit
			k = h * (a.j + d1 * a.l1)
		end
		local e = k + h:VectorToWorldSpace(d2) * a.l2
		if e.Y < 0.5 * low then
			d2 = (back:VectorToObjectSpace(V3(e.X, 0.5 * low, e.Z) - k)).Unit
			e = k + h:VectorToWorldSpace(d2) * a.l2
		end
		a.k, a.e = k, e
		local r1 = turnTo(a.r1, d1)
		nodes[a.i].rot = r1
		nodes[a.i2].rot = r1:Inverse() * turnTo(r1 * a.r2, d2) * r1
	end
	Sea.calm(b, b.fanBones, 17)
	if b.spurt then
		b.spurt = false
		spray(b, b.jetK or 0.5, b.ndt)
	end
	gobs(b, b.ndt)
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function rest(o: any, i: Kit.Info)
	local t = i.t
	o.y, o.pitch, o.rolls = HOVER + 0.07 * sin(t * 1.7), 0.03 * sin(t * 1.7 - 0.9), 0
	o.roll = 0.025 * sin(t * 1.1)
	o.ret = 0.07 + 0.07 * sin(t * 2.3) -- дышит
	o.look = 0.22 * sin(t * 0.47) + 0.1 * sin(t * 1.13)
	o.bun, o.fan, o.stir = 0.1, 0.12 * sin(t * 2.3 + 2.4), 1
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
end
local NOD = { { -0.25, 0.03 }, { 0, -0.03 }, { 0.2, 0.24 }, { 0.47, -0.13 }, { 0.75, 0.04 }, { 1, -0.03 }, { 1.2, 0.24 } }
local SURGE = { { -0.12, 0.72 }, { 0, 0.8 }, { 0.32, -0.74 }, { 0.47, -0.84 }, { 0.88, 0.72 }, { 1, 0.8 } }
local SNAP = 0.95
-- Толчок: on во сколько раз сильнее. 0 это миг, когда голова пошла в раковину.
local function pulse(o: any, p: number, on: number)
	local draw = ease(p / 0.17) * (1 - ease((p - 0.24) / 0.6)) -- рывком внутрь, медленно наружу
	o.ret = 0.36 * on * draw
	o.z = on * keys(SURGE, p) -- струя ударила: рывок раковиной вперёд, дальше вода медленно съедает ход
	-- Струя бьёт ниже середины: раковину задрало, потом маятник кивнул вперёд и успокоился.
	o.pitch = -0.1 - 0.12 * on + on * keys(NOD, p)
	o.y = HOVER + 0.08 + on * 0.1 * wave(p, 0.32)
	-- Щупальца: раскрылись зонтом, пока набирает воду; схлопнулись пучком вместе со струёй; скользит вытянутым.
	local open = (1 - ease((p - SNAP + 1) / 0.14)) + ease((p - 0.46) / 0.36) * (1 - ease((p - SNAP) / 0.14))
	o.bun = 1 - (0.35 + 0.4 * on) * open
	o.fan = -0.05 + on * 0.95 * open
	o.stir = 0.4
end
function P.walk(o: any, p: number, i: Kit.Info)
	pulse(o, p, 0.6)
	o.roll = 0.03 * wave(p, 0.3)
	o.look = 0.12 * sin(i.t * 0.9)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	pulse(o, p, 0.85 + 0.15 * clamp((i.speed - 20) / 16, 0, 1))
	o.look = 0.05 * sin(i.t * 1.3)
end
-- Прыжок: струя вниз, раковина задралась; наверху раскрыл щупальца зонтом и опускается, качаясь, как лист.
function P.air(o: any, _: number, i: Kit.Info)
	local f = i.own.flap or 0.8
	local shot = 1 - ease((f - 0.12) / 0.42)
	local calm = ease((f - 0.3) / 0.5)
	o.y = HOVER
	o.pitch = 0.46 * shot + calm * 0.1 * sin((f - 0.3) * 4.2)
	o.roll = calm * 0.11 * sin((f - 0.3) * 2.9)
	o.ret = 0.4 * ease(f / 0.1) * (1 - ease((f - 0.2) / 0.5))
	o.bun, o.droop = 1 - calm, 0.25 * shot + 0.1 * calm
	o.fan = 0.75 * calm
	o.stir = 0.5
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.fan, o.y = 0.35, HOVER - 0.1
end
P.lie = P.land
-- Посадка и сход. own.low: лёг на снег; own.list: накренило к игроку; own.face: глядит на него; own.dip: просел под весом.
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local own = i.own
	local side = own.side or -1
	local low = own.low or 0
	o.y += (-0.5 - HOVER) * low - 0.32 * (own.dip or 0) * (1 - 0.8 * clamp(low, 0, 1)) -- лежит на снегу: дальше проседать некуда
	o.roll = o.roll * (1 - 0.5 * low) - side * (own.list or 0)
	o.pitch = o.pitch * (1 - 0.5 * low) + (own.heel or 0)
	o.look = o.look * (1 - abs(own.face or 0)) + side * (own.face or 0)
	o.nose = own.nod or 0
	o.ret = o.ret * (1 - low) + (own.gulp or 0)
	o.fan, o.stir = 0.15 * low + (own.glad or 0), 0.6
end

---------------------------------------------------------------------------
-- Седок: стоит на капюшоне боком к волне, левая нога впереди
---------------------------------------------------------------------------
local LEFT, RIGHT = V3(0.42, 2.66, -1.32), V3(-0.38, 2.5, -1.62)
local SOLE = { { V3(0.36, 2.45, -1.5), V3(0.36, 2.65, -1.05) }, { V3(-0.36, 2.27, -1.8), V3(-0.36, 2.57, -1.35) } } -- пятка и носок: ступня лежит по капюшону, как бы он ни наклонился
local HORN = V3(0.44, 4.0, -0.67)
function Nautilus.rest(b: any, side: number): Vector3
	return Kit.bone(b, "Crest") * (V3(-HORN.X * side, HORN.Y, HORN.Z) * b.s - b.homes.Crest)
end
function Nautilus.chair(b: any): CFrame -- платформа под ногами
	return CF((onHood(b, LEFT) + onHood(b, RIGHT)) / 2) * b.body.Rotation * A(0, pi, 0)
end
function Nautilus.tall(one: any): number
	return (3.15 + 0.3) * one.body.s + 2.2
end
local SQUAT = { { -0.2, 0.05 }, { 0, 0.1 }, { 0.2, 1 }, { 0.5, 0.3 }, { 0.8, 0.05 }, { 1, 0.1 }, { 1.2, 1 } }
local function toes(b: any, n: number): number -- носок вниз
	local f = onHood(b, SOLE[n][2]) - onHood(b, SOLE[n][1])
	return -math.atan2(f.Y, V3(f.X, 0, f.Z).Magnitude)
end
local EDGE = { V3(0, 3.2, -0.94), V3(0, 3.8, -1.2), V3(0, 4.4, -1.02), V3(0, 5, -0.42), V3(0, 5.6, -0.42) } -- передний край гребня
local function clear(one: any, s: Stance.Spec, spin: number, key: string) -- грудь не входит в кристаллы: таз и плечи отходят назад ровно на столько
	local b, k = one.body, one.doll.k
	local bone, home = Kit.bone(b, "Crest"), b.homes.Crest
	local p = s.hip * k + V3(0, one.doll.d.stand, 0)
	local turn = A(0, spin, 0)
	local face = turn:Inverse()
	p = face * p
	local deep, over = 0.6 * k, 0
	for _, q in EDGE do
		local c = face * (bone * (q * b.s - home))
		local h = (c.Y - p.Y) / k
		if h > -0.5 and h < 3 then
			over = max(over, c.Z + deep - p.Z + h * k * sin(s.lean.X) + max(0, h - 0.4) * k * sin(s.back.X))
		end
	end
	over = math.log(1 + math.exp(9 * over)) / 9
	over = Sea.soft(one, key, b.t, V3(over, 0, 0), 48).X
	local back = turn * V3(0, 0, over / k)
	s.hip += back
	s.lean -= V3(0.14 * min(over, 1.4) / k, 0, 0)
	local slip = turn * V3(0, 0, 0.8 * max(0, over - 0.9) / k) -- голова ушла в раковину: край раковины сдвигает и ступни
	s.lf += V3(-slip.X, 0, slip.Z)
	s.rf += slip
end
local function stand(one: any): Stance.Spec
	local b, k = one.body, one.doll.k
	local i, p = b.info, b.phase
	local fast = ease(clamp(i.speed / Nautilus.run, 0, 1))
	local l, r = onHood(b, LEFT), onHood(b, RIGHT)
	local spin = b.own.spin or 0
	local face = A(0, spin, 0)
	local stiff = not one.doll.man.limbs.LF or not one.doll.man.limbs.LF.b -- R6: колен нет
	local air = one.air > 0
	-- Рывок струи: руки натянулись, тело отстало; присел на толчке, выпрямился на скольжении. В прыжке и на месте гаснет, а не пропадает за кадр.
	local go = Sea.soft(one, "jet", b.t, if i.speed > 2 and not air then V3(fast * wave(p, 0.14), (0.35 + 0.65 * fast) * keys(SQUAT, p), 0) else Vector3.zero, if air then 10 else 20)
	local shock, squat = go.X, go.Y
	local toss = if air then 0.45 * hill(one.leap, 0.1, 0.3, 0.55, 0.95) else 0 -- на взлёте подошвы отрываются, держится руками
	local bend = (0.16 + 0.04 * fast + 0.5 * squat + 1.1 * max(0, one.crouch) + 0.5 * one.rush - 0.25 * toss) * k
	if stiff then
		bend = 0.12 * k
		squat *= 0.3
	end
	local hip = (l + r) / 2 + face * V3(0.35 * one.lean.Z, 0, 0.1 - 0.02 * fast + 0.16 * shock + 0.78 * squat * k + 0.3 * one.rush) + V3(0, toss - bend, 0)
	local _, _, rz = Kit.seat(b):ToEulerAnglesYXZ()
	local s: Stance.Spec = {
		hip = hip / k,
		lean = V3(0.02 + 0.06 * fast + 0.06 * squat - 0.08 * shock + one.lean.X * 0.5 + 0.2 * one.rush, spin, one.lean.Z * 1.1 - rz * 0.35),
		back = V3(0.03 + 0.07 * fast - 0.02 * squat - 0.1 * fast * wave(p, 0.22) + one.drag.X * 0.8 + 0.6 * one.crouch, one.drag.Y, one.drag.Z * 0.7),
		look = V3(one.gaze + spin, 0.05 + 0.12 * fast + 0.2 * one.rush, -one.drag.Z * 0.5),
		lh = V3(0.45, -1.2, -0.9), rh = V3(0.45, -1.2, -0.9), lf = Vector3.zero, rf = Vector3.zero, lt = V3(spin + 0.15, toes(b, 1), 0), rt = V3(-spin + 0.45, toes(b, 2), 0), tilt = Vector3.zero,
	}
	local up = V3(0, toss * 0.7, 0)
	s.lf, s.rf = V3(-(l + up).X, (l + up).Y, (l + up).Z) / k, (r + up) / k
	clear(one, s, spin, "room")
	return s
end
function Nautilus.sit(one: any, _: any, _: number): Stance.Spec
	return stand(one)
end

---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local X, Z = -5, 2.1 -- где стоит игрок: сбоку от головы
function Nautilus.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * -X, 0, -Z)
end
local RISE, OUT = 1.5, 0.36
function Nautilus.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local function arm(b: any, side: number, kind: string, at: Vector3?, w: number) -- щупальце kind с бока side тянется к at
	local name = kind .. (if side < 0 then "R" else "L") -- модель задом наперёд: слева по ходу её правые
	b.own["at" .. name], b.own["w" .. name] = at, w
end
-- Поплавок: из-под снега вылетает выше своей воды и качается, пока не успокоится.
function Nautilus.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t, side = one.body, one.t, one.side
	local own = b.own
	own.side = side
	local left = one.gap - t
	local w = ease(1 - left / 0.42)
	own.pole = V3(0, -0.3, 1)
	own.low, own.face, own.list, own.dip, own.nod, own.heel, own.gulp, own.glad = w, 0.85 * ease(1 - left / 0.6), 0.1 * w, 0, 0, 0, 0, 0
	arm(b, side, "A", V3(side * 2.1, 0.6, Z + 1.2), ease(1 - left / 0.5)) -- поджато: игрок ещё проходит мимо
	arm(b, side, "D", V3(side * 2.3, 0.4, Z + 2.6), ease(1 - left / 0.5)) -- нижнее убрал назад, чтобы не под ногами
	if not one.hits.dig then
		return base, if left < 0.5 then "offer" else nil, 0.3
	end
	base = one.goal
	local at = base.Position
	local m = if t < OUT then ease(t / OUT) else 1 - ease((t - OUT) / 0.3)
	tools.mound(one, at, m, if t < OUT then m * sin(t * 46) else 0, 1.15)
	local u = t - OUT
	if u > 0 and not one.hits.out then
		one.hits.out = true
		tools.blast(at)
		tools.hear(at, "geyser", 1.2, 0.5)
	end
	local y, turn = -10 + Sea.hidden(t, OUT, 3.9), 0
	if u > 0 then
		y = if u < 0.2 then -10 + 12.6 * (1 - (1 - u / 0.2) ^ 2) else 2.6 * exp(-3.4 * (u - 0.2)) * cos(10.5 * (u - 0.2)) * (1 - w) -- вылетел, плюхнулся, закачался
		turn = -2.4 * side * (1 - ease(u / 0.75))
	end
	local _ = dt
	return base * CF(0, y * Sea.small(one), 0) * A(0, turn, 0), if left < 0.5 then "offer" else "pop", if left < 0.5 then 0.35 else 0.05
end
function P.pop(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.pitch, o.fan, o.bun, o.droop = 0.12 * sin(i.t * 9), 0.5, 0, 0.15
end

local STEP = V3(0, -0.3, 1) -- подставленное щупальце выгибается назад и вниз, а не под колено
local SIT = 0.62 -- вес встал на капюшон
Nautilus.board = { long = 1.45, root = 0.3, free = 1.0, sat = SIT, weight = 1.1, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	local u = max(0, t - 0.92)
	own.pole = STEP
	own.low = if u > 0 then exp(-5.2 * u) * cos(6.5 * u) else 1 -- всплыл с грузом и качнулся
	own.face = 0.85 * (1 - ease((t - 0.25) / 0.4))
	own.list = 0.1 * (1 - ease((t - 0.55) / 0.4)) + 0.1 * hill(t, 0.28, 0.5, 0.56, 0.74) -- его кренит туда, где вес
	own.heel = 0.1 * hill(t, SIT - 0.04, SIT + 0.12, SIT + 0.2, 1.1)
	own.dip = hill(t, SIT - 0.03, SIT + 0.09, SIT + 0.12, SIT + 0.4)
	own.gulp = 0.25 * hill(t, 0.86, 0.95, 1.0, 1.35)
	if t > 0.9 and not one.hits.lift then
		one.hits.lift = true
		jet(one.body, 0.7)
	end
	return "offer", 0.2
end }
local function flipX(v: Vector3, side: number): Vector3
	return if side > 0 then V3(-v.X, v.Y, v.Z) else v
end
local BROW = V3(1.0, 2.5, -1.28)
-- Правая нога на щупальце, оно поднимает; левая шагает на капюшон, за ней правая; повернулся по ходу и взялся за кристаллы.
function Nautilus.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = stand(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	local yaw = -pi / 2
	local turn = yaw * (1 - ease((t - 0.42) / 0.5))
	local L1, R1 = V3(ride.lf.X * -k, ride.lf.Y * k, ride.lf.Z * k), ride.rf * k
	local path = {
		{ 0, V3(X, 0, Z) }, { 0.14, V3(X + 0.1, -0.22 * k, Z + 0.05), hold = true }, { 0.3, V3(X + 0.7, 0, Z + 0.1) }, { 0.48, V3(-2.95, 1.6, Z) }, { SIT, V3(-1.35, L1.Y + 0.05, 0.5 * (Z + H.Z)) }, { 0.8, V3(-0.4, H.Y - 0.12, H.Z) }, { 0.95, H },
	}
	local hip: Vector3 = keys(path, t)
	-- Щупальце-ступенька: лежит у ног, принимает ступню, поднимает и уходит из-под неё.
	local tread: Vector3 = keys({ { 0, V3(-2.1, 0.9, Z + 1.2) }, { 0.18, V3(-3.7, 0.95, Z + 0.25) }, { 0.24, V3(-3.75, 0.95, Z + 0.2) }, { 0.34, V3(-3.7, 0.95, Z + 0.2) }, { 0.6, V3(-2.95, 2.25, Z + 0.25) }, { 0.7, V3(-2.9, 2.3, Z + 0.25) } }, t)
	local leave_ = ease((t - 0.7) / 0.28)
	arm(b, side, "A", flipX(tread + V3(0.15, -0.28 - 1.1 * leave_, 0.5 * leave_), side), 1 - ease((t - 0.76) / 0.3))
	arm(b, side, "D", flipX(V3(-2.3, 0.4, Z + 2.6), side), 1 - ease((t - 0.7) / 0.3))
	local floor = CF(X, 0, Z) * A(0, yaw, 0)
	local function step_(from: Vector3, to: Vector3, a: number, c: number, high: number): Vector3
		local u = clamp((t - a) / (c - a), 0, 1)
		return from:Lerp(to, ease(u)) + V3(0, high * sin(pi * u), 0)
	end
	local lf = step_(floor * V3(-0.5 * k, 0, 0), L1, 0.28, SIT, 1.0)
	local rf = if t < 0.66 then step_(floor * V3(0.5 * k, 0, 0), tread, 0.1, 0.26, 0.35) else step_(tread, R1, 0.66, 0.88, 0.45)
	local s = Stance.of({})
	s.hip = hip / k
	local push = hill(t, 0.26, 0.42, 0.5, 0.66)
	s.lean = V3(0.16 * hill(t, 0.04, 0.2, 0.4, 0.62) + 0.1 * push, turn, 0.12 * push)
	s.back = V3(0.3 * hill(t, 0.05, 0.2, 0.36, 0.6) + 0.1 * push, 0, 0)
	s.look = V3(turn * (1 - 0.35 * hill(t, 0.3, 0.42, 0.6, 0.8)), -0.42 * hill(t, 0.04, 0.16, 0.5, 0.72), 0)
	s.lf, s.rf = V3(-lf.X, lf.Y, lf.Z) / k, rf / k
	s.lt, s.rt = V3(turn, 0.35 * hill(t, 0.3, 0.38, 0.5, 0.62), 0), V3(-turn, 0.3 * hill(t, 0.1, 0.16, 0.2, 0.26) + 0.4 * hill(t, 0.64, 0.7, 0.76, 0.86), 0)
	s.lh = V3(0.4, -1.3, -0.8)
	s.rh = V3(0.4, -1.5, -0.3):Lerp(V3(1.25, 0.1, -0.15), hill(t, 0.22, 0.44, 0.62, 0.84)) -- правая балансирует
	s = Stance.mix(s, ride, ease((t - 0.82) / 0.18))
	local brow = hill(t, 0.04, 0.2, 0.52, 0.64)
	local o: any = { step = t < 0.3 }
	local horn1, horn2 = ease((t - 0.66) / 0.16), ease((t - 0.8) / 0.16)
	if horn1 > 0 then
		o.lh = { at = flipX(Nautilus.rest(b, side * 1 < 0 and -1 or 1), side), n = V3(-0.45, 0.85, 0.1), w = horn1 }
	elseif brow > 0 then
		o.lh = { at = flipX(onHood(b, BROW * V3(-side, 1, 1)), side) + V3(0, 0.1, 0), n = V3(-0.5, 0.85, 0), w = brow }
	end
	o.rh = if horn2 > 0 then { at = flipX(Nautilus.rest(b, side < 0 and 1 or -1), side), n = V3(0.45, 0.85, 0.1), w = horn2 } else nil
	-- Вес пришёл: колени сыграли, потом его качнуло вместе с поплавком.
	local give = hill(t, SIT, SIT + 0.1, SIT + 0.13, SIT + 0.34) + 0.8 * hill(t, 0.96, 1.08, 1.12, 1.4)
	s.hip -= V3(0, 0.34 * give, 0)
	s.back += V3(0.2 * give, 0, 0)
	s.look += V3(0, -0.1 * give, 0)
	return s, o
end

local JUMP, LAND = 0.27, 0.7
local GO = V3(-7, 0, 0.5)
Nautilus.leave = { long = 1.14, off = JUMP, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	local u = max(0, t - JUMP)
	own.low = 0.24 * ease(t / 0.16) * (if u > 0 then exp(-3.2 * u) * cos(9.5 * u) else 1) -- присел под толчок, облегчённый выскочил и качается
	own.list = 0.12 * ease(t / 0.18) * (if u > 0 then exp(-4 * u) * cos(8 * u) else 1)
	own.face = 0.85 * ease((t - 0.35) / 0.3)
	own.dip, own.heel = 0, 0.05 * hill(t, 0, 0.16, 0.26, 0.5)
	own.nod, own.gulp, own.glad = 0, 0.12 * hill(t, 0.1, 0.24, 0.3, 0.6), 0.3 * hill(t, JUMP, 0.45, 0.6, 1.0)
	-- Щупальца со стороны игрока подобрал к себе: он их не задевает и виден весь.
	local w = ease(t / 0.3)
	own.pole = V3(0, 1, 0)
	arm(one.body, one.side, "A", V3(one.side * 1.5, 1.7, 5.6), w)
	arm(one.body, one.side, "C", V3(one.side * 0.8, 0.9, 6.2), w)
	arm(one.body, one.side, "B", V3(one.side * 1.2, 1.1, 6), w)
	arm(one.body, one.side, "D", V3(one.side * 1, 0.5, 4.8), w)
	return "offer", 0.16
end }
function Nautilus.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * 0.5, 0)
end
-- Присел, оттолкнулся от капюшона и соскочил вбок, как с доски; приземлился на обе.
function Nautilus.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = stand(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	if t > 0.24 then -- капюшон ушёл из-под ног: дальше он сам
		one.fly = one.fly or H
		H = one.fly
	else
		one.fly = nil
	end
	local knees = one.doll.d.knees -- у R6 нога палкой: гасит не коленом, а раньше
	local turn = 0.5 * ease((t - 0.14) / 0.42)
	local crouch = hill(t, 0, 0.15, 0.17, 0.28)
	local path = {
		{ 0, H }, { 0.15, H + V3(-0.25, -0.33 * k, 0.35), hold = true }, { JUMP, H + V3(-0.95, 0.35, 0.25) }, { 0.4, V3(GO.X * 0.52, H.Y + 0.85, (H.Z + GO.Z) / 2) }, { 0.54, V3(GO.X * 0.8, 0.62 * H.Y + 0.3, GO.Z) }, { LAND, V3(GO.X, 0.05, GO.Z), hold = not knees }, { LAND + 0.1, V3(GO.X, if knees then -0.85 * k else 0, GO.Z) }, { LAND + 0.36, V3(GO.X, 0, GO.Z) },
	}
	local hip: Vector3 = keys(path, t)
	local fly = hill(t, 0.2, 0.3, 0.5, LAND)
	local dip = hill(t, LAND - 0.03, LAND + 0.1, LAND + 0.12, LAND + 0.36)
	local s = Stance.of({})
	s.hip = hip / k
	s.lean = V3(0.2 * crouch - 0.12 * fly + 0.26 * dip, turn, -0.2 * hill(t, 0.06, 0.2, 0.3, 0.5))
	s.back = V3(0.25 * crouch - 0.1 * fly + 0.32 * dip, 0, 0)
	s.look = V3(turn + 0.5 * hill(t, 0, 0.12, 0.3, 0.5), -0.35 * hill(t, 0.02, 0.14, 0.5, 0.75), 0)
	local st = one.doll.d.stand
	local spin = A(0, turn, 0)
	local function foot(x: number, from: Vector3, a: number): Vector3
		local tuck = hip + V3(0, st, 0) + spin * (V3(0.5 * x, -1.95, if x < 0 then -0.55 else 0.35) * k * (st / 3 / k)) -- поджаты в полёте, левая впереди
		local down = V3(GO.X, 0, GO.Z) + A(0, 0.5, 0) * V3(0.55 * k * x, 0, if x < 0 then -0.25 else 0.2)
		local f = from:Lerp(tuck, ease((t - a) / 0.12)):Lerp(down, ease((t - 0.5) / (LAND - 0.5)))
		return V3(f.X * x, max(0, f.Y), f.Z) / k
	end
	s.lf, s.rf = foot(-1, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, 0.2), foot(1, ride.rf * k, 0.25)
	local toe = 0.45 * hill(t, 0.2, 0.3, 0.46, LAND)
	s.lt, s.rt = V3(turn + 0.1, toe, 0), V3(-turn + 0.15, toe, 0)
	-- Руки взлетают с толчком, на снегу ловят равновесие.
	local wing, calm = hill(t, 0.16, 0.36, 0.5, LAND + 0.12), ease((t - LAND - 0.1) / 0.24)
	s.lh = V3(0.4, -1.2, -0.8):Lerp(V3(1.35, 0.55, -0.2), wing):Lerp(V3(0.75, -0.7, -0.95), dip):Lerp(V3(0.4, -1.75, -0.1), calm)
	s.rh = V3(0.4, -1.2, -0.8):Lerp(V3(1.3, 0.75, 0.1), wing):Lerp(V3(0.85, -0.6, -0.8), dip):Lerp(V3(0.4, -1.75, -0.1), calm)
	s = Stance.mix(ride, s, ease((t - 0.02) / 0.14))
	local o: any = { step = t > 0.3 }
	local hold1, hold2 = 1 - ease((t - 0.1) / 0.12), 1 - ease((t - 0.16) / 0.12)
	o.lh = if hold1 > 0 then { at = flipX(Nautilus.rest(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold1 } else nil
	o.rh = if hold2 > 0 then { at = flipX(Nautilus.rest(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold2 } else nil
	return s, o
end

-- Уходит: качается, машет щупальцем, втягивает голову и двумя толчками уносится раковиной вперёд; третьим ныряет в снег.
function P.away(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = i.own.gone or 0
	local side = i.own.side or -1
	o.look = side * 0.85 * (1 - ease((t - 0.95) / 0.3))
	local tuck = hill(t, 1.05, 1.2, 1.35, 1.6) + hill(t, 1.62, 1.74, 2.3, 2.6)
	o.ret, o.bun, o.fan = o.ret + 0.36 * tuck, clamp(tuck, 0.1, 1), 0
	o.y = HOVER * (1 + 0.5 * exp(-2.4 * t) * sin(9 * t))
	o.pitch = 0.16 * hill(t, 1.05, 1.2, 1.3, 1.6)
end
function Nautilus.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local own = b.own
	local side = own.side or -1
	own.gone = t
	own.bye = own.bye or { pole = own.pole or V3(0, 1, 0), A = own["atA" .. (if side < 0 then "R" else "L")] or V3(side * 1.5, 1.7, 5.6) }
	local free = ease(t / 0.4) -- щупальца отходят оттуда, куда были подобраны на сходе
	own.pole = if free < 1 then own.bye.pole:Lerp(V3(0, 1, 0), free) else nil
	for _, kind in { "B", "C", "D" } do
		local at = own["at" .. kind .. (if side < 0 then "R" else "L")]
		arm(b, side, kind, if free < 1 then at else nil, 1 - free)
	end
	local hi = hill(t, 0.05, 0.3, 0.85, 1.05)
	arm(b, side, "A", (own.bye.A :: Vector3):Lerp(V3(side * (3.1 + 0.9 * sin(t * 12)), 6.4, 3.4), free), 1 - free * (1 - hi))
	for n, at in { 1.06, 1.63 } do
		if t > at and not q["j" .. n] then
			q["j" .. n] = true
			jet(b, 1)
		end
	end
	if t > 1.06 then
		local kick = (if t < 1.2 or t > 1.63 and t < 1.77 then 150 else 0) - 1.6 * q.v
		q.v = max(0, q.v + kick * dt)
		local curve = clamp(q.turn * 5, -3.6, 3.6) * min(1, (t - 1.06) / 0.2) * dt
		q.turn -= curve
		q.at = q.at * A(0, curve, 0) * CF(0, 0, -q.v * dt)
	end
	local dive = clamp((t - 1.85) / 0.55, 0, 1)
	if dive > 0.34 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -4)).Position, 1.4)
		tools.hear(q.at.Position, "snow_hit", 0.9, 0.5)
	end
	return q.at * CF(0, 1.7 * sin(pi * min(1, dive * 1.5)) - 11 * dive * dive, 0) * A(-0.95 * ease(dive * 1.3), 0, 0), "away", 0.25, dive >= 1
end

---------------------------------------------------------------------------
-- Трюк: волчок
---------------------------------------------------------------------------
Nautilus.trick = { long = LONG, sound = 3.62 / LONG, event = "big" }
local GOES, TUCK, OPEN, STOP, GULP, GUSH = 0.42, 0.9, 1.95, 2.6, 3.3, 3.62 -- толчок, подобрался, раскрылся, встал, набрал воды, фонтан
-- Скорость вращения: толкнулся струёй, подобрал щупальца и ускорился сам, раскрыл и встал. Сумма ровно три оборота.
local SPEED = { { GOES, 0 }, { 0.62, 0.34 }, { TUCK, 0.42 }, { 1.2, 1 }, { OPEN - 0.1, 1 }, { STOP, 0 } }
local TURNS: { number } = {}
do
	local sum = 0
	for n = 0, 200 do
		TURNS[n + 1] = sum
		sum += max(0, keys(SPEED, n / 200 * LONG))
	end
	for n, v in TURNS do
		TURNS[n] = v / sum * 3 * TAU
	end
end
local function turned(t: number): number
	local x = clamp(t / LONG, 0, 1) * 200
	local n = min(199, math.floor(x))
	return TURNS[n + 1] + (TURNS[n + 2] - TURNS[n + 1]) * (x - n) - 0.5 * hill(t, 0, 0.34, 0.38, 0.72) + 0.2 * hill(t, STOP - 0.3, STOP - 0.02, STOP, STOP + 0.45)
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local wind = hill(t, 0, 0.32, 0.4, 0.66) -- замахнулся в другую сторону, раскрылся
	local tuck = hill(t, TUCK - 0.05, TUCK + 0.22, OPEN - 0.05, OPEN + 0.14)
	local brake = hill(t, OPEN, OPEN + 0.16, STOP - 0.15, STOP + 0.25)
	local w = max(0, t - STOP)
	local reel = (if w > 0 then exp(-1.15 * w) * sin(5.6 * w) else 0) * (1 - ease((t - GULP) / 0.3)) -- голова кругом: валится набок и обратно, как неваляшка
	local reel2 = (if w > 0 then exp(-1.15 * w) * sin(5.6 * w - 0.9) * ease(w / 0.16) else 0) * (1 - ease((t - GULP) / 0.3))
	local daze = hill(t, STOP, STOP + 0.25, GULP - 0.1, GULP + 0.2)
	local gulp = hill(t, GULP, GULP + 0.2, GUSH, GUSH + 0.16)
	local gush = hill(t, GUSH - 0.04, GUSH + 0.16, GUSH + 0.45, GUSH + 0.95)
	o.y = HOVER - 0.4 * wind + 1.25 * hill(t, 0.48, 1.35, 1.9, 2.65) - 0.3 * daze * abs(reel) - 0.25 * gulp + 0.3 * gush
	o.fan = 0.7 * wind + 0.5 * hill(t, 0.44, 0.56, 0.8, TUCK + 0.05) + 0.95 * brake + 0.35 * gush
	o.bun, o.ret = max(tuck, 0.9 * gulp), o.ret + 0.5 * tuck + 0.34 * hill(t, GUSH - 0.03, GUSH + 0.06, GUSH + 0.3, GUSH + 0.6) - 0.1 * gulp
	o.stir = 1 - tuck
	o.pitch = 0.1 * hill(t, 0.45, 0.6, 1.8, 2.3) + 0.12 * reel2 + 0.16 * gulp - 0.6 * gush -- задрал морду: фонтан бьёт вверх, как у кита
	o.roll = 0.62 * reel
	o.limp = 0.9 * daze
	o.look = o.look * (1 - max(tuck, gulp, gush)) + 0.5 * reel2
	o.tilt = 0.5 * reel2
end
function Nautilus.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local b, t = one.body, u * LONG
	b.own.turned = turned(t)
	local spin = near(b.own.turned)
	local hits = one.hits
	if t < 0.3 then
		hits.whirl, hits.brake, hits.gush, b.vortex = false, false, false, 0
	end
	if t > GOES and not hits.whirl then
		hits.whirl = true
		jet(b, 1)
		tools.hear(one.at.Position, "whoosh", 0.8, 0.5)
	end
	if t > TUCK + 0.1 and not hits.brake then
		hits.brake = true
		tools.hear(one.at.Position, "whoosh", 1.3, 0.55)
	end
	if t > GUSH and not hits.gush then
		hits.gush = true
		jet(b, 1.5, 2.2, V3(0.95, 2.3, -0.5).Unit)
		tools.hear(one.at.Position, "geyser", 1.3, 0.45)
	end
	-- Снег поднимается за ним спиралью.
	b.vortex = (b.vortex or 0) + dt
	if t > 0.65 and t < 2.2 and b.vortex > 0.045 then
		b.vortex = 0
		local w = (t - 0.65) / 1.55
		for n = 0, 1 do
			local a = b.own.turned * 1.1 + n * pi
			Fx.burst(one.at * A(0, a, 0) * CF(6.4 - 1.8 * w, 0.4 + 6 * w * (0.6 + 0.4 * n), 0) * A(-1.15, 0, 0), 4, WHIRL)
		end
	end
	local look = hill(t, 0.02, 0.2, 0.3, 0.5)
	local tuck = hill(t, 0.48, TUCK + 0.2, OPEN - 0.05, OPEN + 0.25)
	local daze = hill(t, STOP - 0.1, STOP + 0.2, GULP, GULP + 0.25)
	local joy = hill(t, GUSH - 0.05, GUSH + 0.2, 4.25, 4.6)
	local w = max(0, t - STOP)
	local sway = 5.6 * w - 0.5 -- качает вслед за раковиной
	local amp = daze * exp(-0.9 * w)
	s.hip -= V3(0.35 * amp * sin(sway), 0.5 * tuck + 0.2 * look + 0.3 * daze + 0.35 * hill(t, GULP, GULP + 0.22, GUSH, GUSH + 0.14) - 0.1 * joy * abs(sin((t - GUSH) * 9)), 0)
	s.lean += V3(-0.1 * tuck - 0.1 * amp * cos(sway), 0, -0.34 * amp * sin(sway))
	s.back += V3(0.08 * tuck + 0.16 * daze - 0.16 * joy, 0.3 * look, 0.34 * amp * sin(sway - 0.7))
	s.look += V3(0.55 * look + 0.5 * amp * sin(sway - 1.2), -0.25 * tuck - 0.14 * daze + 0.25 * joy, 0.45 * amp * sin(sway - 1))
	-- Остановился: одной рукой держится, другой ловит равновесие; ударил фонтан, и он вскидывает кулак.
	local free = max(daze, joy)
	hands.rh = { free = free }
	local pump = abs(sin((t - GUSH) * 9))
	s.rh = s.rh:Lerp(V3(1.35, 0.25 + 0.55 * sin(sway), -0.35 * cos(sway)), daze):Lerp(V3(0.6, 1.5 + 0.35 * pump, -0.15), joy)
	clear(one, s, spin, "room2")
end
function Nautilus.flap(one: any, tools: any) -- струя вниз: зовёт Mount на толчке и на втором нажатии
	jet(one.body, 1.5)
	local base: CFrame = one.at
	local floor = V3(base.X, base.Y - one.up, base.Z)
	if one.up < 7 then
		for n = 0, 4 do
			Fx.burst(CF(floor) * A(0, n * TAU / 5, 0) * CF(0, 0.2, -1.6) * A(-1.2, 0, 0), 3, SNOW)
		end
	end
	tools.hear(floor, "geyser", 1.35, 0.4)
end
function Nautilus.thud(one: any, power: number, tools: any)
	for n = 0, 5 do
		Fx.burst(one.at * A(0, n * pi / 3, 0) * CF(0, 0.2, -2.4) * A(-1, 0, 0), math.ceil(3 * power), SNOW)
	end
	tools.hear(one.at.Position, "drip", 0.7, 0.4 * power)
end

return Nautilus :: Kit.Look
