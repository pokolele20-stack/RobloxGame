--!strict
-- Остановка: хранитель хватает сани сзади и тормозит их собой. Свой приём у каждого, пока записан не каждый: у кого нет, тот ловит по-старому (Guard.catch).
-- Время t идёт от поимки. Место саней в конце не меняется: за всю сцену они проезжают Sim.skid. Скорость на экране одна кривая без ступеней: до хватки её съедает замедление, после хватки хранитель.
-- Мерки тела в единицах модели, от середины саней: x вправо, y вверх, z назад. Всё, что касается саней, в studs.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local Hunt = require(script.Parent.Hunt)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local TrackView = require(script.Parent.TrackView)
local Alive = require(script.Parent.Alive)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Man = require(script.Parent.SnowMan)
local Puppet = require(script.Parent.Puppet)
local Env = require(script.Parent.Env)

local Halt = { take = nil :: number? } -- take: каким концовку хочет снять проверка
Halt.__index = Halt

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp, pi, abs, clamp, max, min, noise = math.sin, math.exp, math.pi, math.abs, math.clamp, math.max, math.min, math.noise
local at = Puppet.at -- дорожка ключей { секунда, x, y, z }

local TOUCH, DRAG = 0.46, 0.85 -- когда рука легла на сани и сколько хранитель едет за ними на пятках
local STOP = TOUCH + DRAG
-- Где запястье, чтобы ладонь прижалась к борту и не вошла в него: измерено по сеткам саней, studs от середины.
local SPREAD: { [string]: number } = { sled_start = 6.16, sled_husky = 6.99, sled_moss = 7.45, sled_crystal = 7.05, sled_sun = 7.44, sled_candy = 7.39, sled_lava = 7.61, sled_shroom = 7.23, sled_comet = 6.87, sled_yeti = 7.54, sled_aurora = 6.83, sled_drakkar = 6.61 }
Halt.CALM = 9 -- это время передаёт сцена спасения (Rescue)
Halt.OPEN = 2.35 -- через сколько открывается окно спасения

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Холм: подъём от a до b, стоит, спад от c до d.
local function hill(u: number, a: number, b: number, c: number, d: number): number
	return ease((u - a) / (b - a)) * (1 - ease((u - c) / (d - c)))
end
local function v3(keys: any, t: number): Vector3
	return V3(at(keys, t))
end
-- Удар и затухающая качка после него.
local function ring(t: number, rate: number, calm: number): number
	return if t <= 0 then 0 else exp(-calm * t) * sin(rate * t)
end

-- Что творится в этот миг. Тело, лицо, сани, люди: одно на всех, считается один раз за кадр.
type Now = {
	p: Vector3, r: Vector3, chest: Vector3, -- таз, его поворот, изгиб груди
	neck: number, head: number, look: number, tilt: number, jaw: number, ears: number, gaze: number,
	pitch: number, yaw: number, roll: number, hop: number, -- сани
	lens: number, -- 0..1: смотрит не на каюра, а в камеру
	free: CFrame?, k: number, -- свободная рука: куда и насколько ушла с борта
	sit: { [string]: number }, squash: number, -- каюр
	tap: number?, -- удар свободной руки, 0..1
	up: number, -- сани подбросило
	team: number, -- звери: рывок верёвкой назад, studs
}
local WAY: { [string]: any } = {}

function Halt.has(rig: any): boolean
	return rig ~= nil and WAY[rig.id] ~= nil
end

local last: { [string]: number } = {} -- чем кончилось в прошлый раз: подряд не повторяется
-- side: где камера. Рука с этой стороны хватает первой, она же потом свободная: её видно.
function Halt.new(rig: any, side: number): any
	local way = WAY[rig.id]
	local take = (last[rig.id] or math.random(way.takes)) % way.takes + 1
	last[rig.id] = take
	return setmetatable({ rig = rig, m = side, way = way, take = Halt.take or take, K = rig.scale, t = 0, was = -1, live = 0, seed = math.random() * 99, parts = {}, ground = Color3.new(1, 1, 1) }, Halt) :: any
end
function Halt.destroy(h: any)
	for _, p in h.parts do
		p:Destroy()
	end
	for _, p in h.plough or {} do
		for _, lump in p.heap do
			Man.gone(lump)
		end
	end
	for _, c in h.clods or {} do
		Man.gone(c.part)
	end
	h.parts, h.plough, h.clods = {}, nil, nil
end

---------------------------------------------------------------------------
-- Ход саней
---------------------------------------------------------------------------
-- Доля скорости на экране: до хватки кадр замедляется, после хватки сани тормозит хранитель.
local function share(h: any, t: number): number
	if t < TOUCH then
		return h.low + (1 - h.low) * (1 - t / TOUCH) ^ 4
	end
	return h.low * (1 - clamp((t - TOUCH) / DRAG, 0, 1) ^ 1.5)
end
local function travel(h: any, t: number): number
	local u, w = clamp(t / TOUCH, 0, 1), clamp((t - TOUCH) / DRAG, 0, 1)
	return h.v * (h.low * u * TOUCH + (1 - h.low) * TOUCH / 5 * (1 - (1 - u) ^ 5) + h.low * DRAG * (w - w ^ 2.5 / 2.5))
end
-- Во сколько раз замедлен мир. Самое медленное место: рука ложится на сани.
function Halt.rate(h: any, t: number): number
	return if not h.v then 1 elseif t < TOUCH then share(h, t) else h.low + (1 - h.low) * ease((t - TOUCH - 0.04) / 0.34)
end

-- Едут сани. d: где поймали, dt уже замедлен. Возвращает, где хранитель должен считать сани.
function Halt.ride(h: any, dt: number, t: number, s: any, d: number, x: number, v: number, skid: number, party: any): number
	if not h.v then
		-- За сцену нужно проехать ровно skid: отсюда скорость в миг хватки.
		h.v = max(v, 8)
		h.low = clamp((skid / h.v - TOUCH / 5) / (0.8 * TOUCH + 0.6 * DRAG), 0.02, 1)
		h.v = skid / ((travel({ v = 1, low = h.low }, 9)))
		h.x, h.size, h.seat, h.two = x, party.sled.size, party.seat, party.pal ~= nil
		h.drop = s and s.y or 0
		local was = Path.frame(Path.START_Z - party.frame.Position.Z - Path.fore, x, 0) -- прошлый кадр: оттуда хранитель и начинает
		h.from = was:ToObjectSpace(h.rig.at)
		h.pelvis = was:PointToObjectSpace(h.rig:node("Body").Position) / h.K
		h.limbs, h.hang = {}, {}
		for _, l in h.rig.anim.b.legs do
			if l.down or l.arm then
				h.limbs[l.name] = was:ToObjectSpace(h.rig:node(l.bones[3]))
				h.hang[l.name] = h.rig:node("Body"):ToObjectSpace(h.rig:node(l.bones[3]))
			end
		end
		h.ground = TrackView.ground(d)
	end
	h.t = t
	local n = h:think(t)
	local way = d + travel(h, t)
	party.pitch, party.yaw, party.bank, party.heel = n.pitch, n.yaw, n.roll, party.sled.size.Z * 0.36
	party.cower = max(party.cower * (1 - ease(t / 0.2)), ease((t - STOP - 0.1) / 0.55))
	h.crowd = 0
	for _, p in party.pets do
		h.crowd = max(h.crowd, p.rig.height)
	end
	local pace = v * share(h, t) / h:rate(t)
	party.wasV = pace -- нос саней ведёт хранитель, а не пружина торможения
	for _, p in party.pets do
		-- Верёвка дёргает по очереди: сначала ближних, вожака последним.
		local q = t - TOUCH - 0.03 - p.row * 0.045
		p.push = -n.team * hill(q, 0, 0.1, 0.16, 0.6) + 0.35 * n.team * hill(q, 0.35, 0.6, 0.7, 0.95)
		local up, pull = hill(q, 0, 0.09, 0.12, 0.34), hill(q, 0.25, 0.4, DRAG - 0.1, DRAG + 0.15)
		local shy = ease((t - STOP - 0.2) / 0.5)
		p.rig.anim.tweak = if q > 0 then function(o: any)
			o.pitch += 0.3 * up - 0.12 * pull
			o.neck += 0.35 * up - 0.2 * pull
			o.head -= 0.1 * up
			o.jaw -= 0.5 * up + 0.25 * pull
			o.ears -= 0.7 * max(up, pull, shy)
			o.lift -= (0.05 * pull + 0.012 * shy * sin(t * 38 + p.row * 2)) -- дрожит
		end else nil
	end
	party:setFire(false)
	party:update(dt, way + n.hop, x, h.drop * (1 - ease(t / 0.22)) + n.up, pace, 0, if t > STOP then "idle" else "panic")
	return way
end
-- Сцена кончилась: упряжка снова своя. heel остаётся, пока сцена спасения держит нос саней задранным.
function Halt.free(party: any)
	party.yaw, party.bank = 0, 0
	for _, p in party.pets do
		p.push, p.rig.anim.tweak = nil, nil
	end
end

function Halt.think(h: any, t: number): Now
	local n: Now = { p = Vector3.zero, r = Vector3.zero, chest = Vector3.zero, neck = 0, head = 0, look = 0, tilt = 0, jaw = 0, ears = -0.6, gaze = 0, pitch = 0, yaw = 0, roll = 0, hop = 0, lens = 0, free = nil, k = 0, sit = {}, squash = 0, up = 0, team = 0 }
	h.way.think(h, t, n)
	h.now = n
	return n
end

---------------------------------------------------------------------------
-- Хранитель
---------------------------------------------------------------------------
-- d: где сани. Возвращает место, на котором стоит: с него начинаются прыжок друга и удар Бо.
function Halt.hold(h: any, dt: number, t: number, d: number, x: number, party: any): CFrame
	local rig, K = h.rig, h.K
	h.calm = t == Halt.CALM -- сцена спасения: стоит и держит, без своих затей
	h.live = if h.calm then h.live + dt else t
	local sled = party.frame
	h.size, h.sled = party.sled.size, sled
	h.wrist = 8.6 / K
	h.rail = {}
	for side = -1, 1, 2 do -- ладони сжимают задок с боков
		h.rail[side] = CF(side * (SPREAD[party.sled.id] or 7.2), 4.48, 8.6) * A(0, 0, -1.5 * side)
	end
	local n = if h.now and h.t == t and not h.calm then h.now else h:think(t)
	h.t = t
	if h.pelvis then -- прыжок начинается там, где бежал: часто сбоку и отстав
		h.off, h.start = h.pelvis - n.p, h.pelvis * K
		h.pelvis = nil
	end
	n.p += (h.off or Vector3.zero) * (1 - ease(t / 0.42))
	local base = Path.frame(d, x, 0)
	local home = CF(0, -0.2, (h.wrist + 7.25) * K) -- здесь стоит и прежняя хватка
	local stand = base * (if h.from then h.from:Lerp(home, ease(t / STOP)) else home)
	h.base = base
	local anim, height = rig.anim :: any, rig.height
	local pelvis = rig.nodes[rig.index.Body].home
	local own = anim.tweak
	local turn = A(n.r.X, n.r.Y, n.r.Z)
	local bend = CFrame.fromEulerAnglesYXZ(n.chest.X, n.chest.Y, n.chest.Z)
	-- Руки не хватает: сани тянут всё тело за собой, а не ладонь съезжает с борта.
	local grab = clamp((t - TOUCH + 0.12) / 0.19, 0, 1)
	h.pull = h.pull or { [-1] = 0, [1] = 0 }
	if grab > 0 then
		local near = 11.45 - 0.8 * hill(t, TOUCH, 0.53, 0.68, 0.85) -- рывок сильнее всего
		local function home(name: string): Vector3
			return rig.nodes[rig.index[name]].home
		end
		local feet = if t > STOP + 0.4 then h.way.legs(h, t, n, base) else {}
		for _ = 1, 6 do
			for side = -1, 1, 2 do
				if side == -h.m or n.k < 0.02 then
					local shoulder = base * CF(n.p * K) * turn * CF(rig.nodes[rig.index.Chest].home - pelvis) * bend * (rig.nodes[rig.index[if side < 0 then "ArmL1" else "ArmR1"]].home - rig.nodes[rig.index.Chest].home)
					local gap = (sled * h.rail[side]).Position - shoulder
					n.p += base:VectorToObjectSpace(gap.Unit) * max(0, gap.Magnitude / K - near + h.pull[side]) * 0.8 * grab
				end
			end
			for i, foot in feet do -- и не выше, чем достают ноги
				local leg = if i == 1 then "LegL" else "LegR"
				local a, b, c = home(leg .. "1"), home(leg .. "2"), home(leg .. "3")
				local gap = foot.Position - base * CF(n.p * K) * turn * (a - pelvis)
				n.p += base:VectorToObjectSpace(gap.Unit) * max(0, gap.Magnitude - 0.93 * ((b - a).Magnitude + (c - b).Magnitude)) / K
			end
		end
	end
	-- Тело: где таз и как повёрнут. Остальное считает Beast, у него же мягкий вход из бега.
	local spot = stand:ToObjectSpace(base * CF(n.p * K)).Position - turn * pelvis
	anim.tweak = function(o: any, foot: any): number?
		for name, value in o do
			if type(value) == "number" then
				o[name] = 0
			end
		end
		o.lift, o.slide, o.shift = spot.Y / height, spot.Z / height, spot.X / height
		o.pitch, o.yaw, o.roll = n.r.X, n.r.Y, n.r.Z
		o.chest, o.chestY, o.chestZ = n.chest.X, n.chest.Y, n.chest.Z
		o.neck, o.head, o.look, o.tilt, o.jaw, o.ears = n.neck, n.head, n.look, n.tilt, n.jaw, n.ears
		o.flash = clamp(-n.jaw - 0.3, 0, 1)
		return if type(own) == "function" then (own :: any)(o, foot) else nil
	end
	local body = base * CF(n.p * K) * turn
	local chest = body * CF(rig.nodes[rig.index.Chest].home - pelvis) * bend
	local arms, legs = h.way.arms(h, t, n, chest), h.way.legs(h, t, n, body)
	anim.clasp = {
		[-1] = { at = arms[1], k = 1, fist = 0, free = true, firm = true }, [1] = { at = arms[2], k = 1, fist = 0, free = true, firm = true },
		LegL = { at = legs[1], k = 1, fist = 0, free = true, firm = true }, LegR = { at = legs[2], k = 1, fist = 0, free = true, firm = true },
	}
	anim.strike, anim.hit, anim.L, anim.R, anim.pin, anim.crouch = true, 0, 0, 0, nil, 0
	anim.tau, anim.up, anim.vault, anim.floor, anim.fall, anim.climb = nil, 0, false, 0, false, 0
	anim.road, anim.sunk, anim.next, anim.ease = x, 0.2, anim.t + 1, 13 + 22 * hill(t, TOUCH - 0.06, TOUCH + 0.04, STOP, STOP + 0.4) -- пока тянет, тело не отстаёт от ладоней
	anim.gaze = if n.gaze > 0 then { at = (sled * CF(h.eye or V3(0, 7, -1))).Position:Lerp(h.lens or base.Position, if h.lens then n.lens else 0), k = n.gaze } else nil
	local plain = anim.plain
	anim.plain = nil -- сцена спасения выключает лапы погони, а руки держат сани ими
	Animator.step(rig, dt, stand, "pin", 0)
	anim.plain = plain
	-- Тело всё же отстало, и рука не дотянулась: дальше держит его ближе. Плавно, иначе плечи дрожат через кадр.
	for side = -1, 1, 2 do
		local held = grab > 0.6 and (side == -h.m or n.k < 0.02)
		local far = ((sled * h.rail[side]).Position - rig:node(if side < 0 then "ArmL1" else "ArmR1").Position).Magnitude / K
		h.pull[side] = clamp(h.pull[side] + (if held then far - 11.9 else -1) * (1 - exp(-dt * 9)), 0, 1.6)
	end
	-- Дальше хранителя может вести другая сцена: ничего своего на нём не оставляет.
	anim.strike, anim.clasp, anim.ease, anim.tweak = nil, nil, nil, own
	if h.v and h.was < t then
		h.way.fx(h, t, h.was, n)
	end
	h.was = t
	return stand
end

---------------------------------------------------------------------------
-- Люди
---------------------------------------------------------------------------
function Halt.driver(h: any): { [string]: number }?
	return if h and h.now then h.now.sit else nil
end
-- Друг сидит спиной вперёд, морда хранителя прямо перед ним. Порядок чисел как у PairFilm.flat.
function Halt.pal(h: any, clock: number): { [string]: any }
	local t = h.t
	if t < TOUCH then
		return { hip = { 1.3, 1.2 }, knee = { 0.7, 0.6 }, arm = { 1.5, 1.75 }, folds = { 0.4, 0.2 }, wide = { 0.5, 0.6 }, lean = -0.35, neck = 0.2 } -- вжался в спину каюра, руки перед собой
	elseif t < TOUCH + 0.16 then
		return { hip = { 1.1, 0.9 }, knee = { 0.3, 0.4 }, arm = { 1.9, 2.3 }, folds = { 0.2, 0.2 }, wide = { 0.8, 0.9 }, lean = -0.6, neck = 0.5 } -- рывок бросил на спину каюру
	elseif t < TOUCH + 0.44 then
		return { hip = { 1.9, 1.7 }, knee = { 1.3, 1.1 }, arm = { 1.2, 0.9 }, folds = { 0.5, 0.6 }, wide = { 0.7, 0.5 }, lean = 0.7, neck = -0.4 }
	elseif t < STOP then
		return { hip = { 1.5, 1.35 }, knee = { 0.8, 0.6 }, arm = { -0.45, -0.35 }, folds = { 0.3, 0.3 }, wide = { 0.4, 0.4 }, lean = -0.2, neck = 0.35 } -- вцепился в борта и упёрся ногами
	end
	-- Закрылся руками. Раз в несколько секунд выглядывает и отпихивает нос ногой.
	local shake = 0.05 * sin(clock * 34)
	local peek = hill((t + 1.2) % 6.7, 4.2, 4.5, 5.3, 5.6)
	local kick = peek * max(0, sin((t + 1.2) % 6.7 * 14))
	return { hip = { 1.9 - 0.2 * kick, 1.8 }, knee = { 2.1 - 1.7 * kick, 2.0 }, arm = { 2.35 + shake - 1.2 * peek, 2.35 - shake - 1.5 * peek }, folds = { 1.5 - 0.6 * peek, 1.5 - 0.9 * peek }, wide = { -0.25 + 0.5 * peek, -0.25 + 0.6 * peek }, lean = 0.75 - 0.85 * peek, neck = -0.4 + 0.6 * peek }
end

---------------------------------------------------------------------------
-- Камера: один план без склейки. Сбоку едет вровень с санями, после остановки обходит вперёд, к лицам.
---------------------------------------------------------------------------
local EYE = { { 0, 32, 7, 5 }, { TOUCH, 34, 7.6, 1 }, { STOP - 0.25, 33, 8, 3 }, { STOP + 0.05, 32, 8.3, 6 }, { STOP + 0.6, 25.5, 11, 17 }, { STOP + 1, 21, 14, 22 } } -- вбок, вверх, вперёд от саней
local AIM = { { 0, 0, 13, -10 }, { TOUCH, 0, 12.5, -14 }, { STOP - 0.25, 0, 12.8, -14 }, { STOP + 0.05, 0, 14, -12 }, { STOP + 0.6, 0, 14.6, -7 }, { STOP + 1, 0, 13, -4.5 } }
local WIDE = { { 0, 38 }, { TOUCH, 41 }, { STOP - 0.25, 39 }, { STOP + 0.05, 38 }, { STOP + 0.6, 34 }, { STOP + 1, 29 } } -- полуширина кадра у цели
function Halt.camera(h: any, t: number, x: number): (any, any, number)
	local m, big = h.m, h.K / 1.894
	local e, a = v3(EYE, t), v3(AIM, t)
	local push = 1 - 0.08 * ease((t - STOP - 0.9) / 7)
	-- Хранитель бежал с той же стороны: камера ждёт впереди, чтобы он прыгнул на неё, а не сквозь.
	local near = clamp((if h.off then h.off.X * h.K * m else 0) / 20, 0, 1) * (1 - ease((t - 0.1) / 0.5))
	-- Крупная упряжка закрыла бы сани: камера остаётся сбоку.
	local crowd = clamp(((h.crowd or 0) - 9) / 8, 0, 1) * ease((t - STOP) / 0.7)
	e += V3(-4, 1, 24) * near + V3(8, 1, -17) * crowd
	a += V3(0, 0, 6) * near
	-- Живая рука: мелко и без повторов.
	local hand = V3(noise(t * 0.5, h.seed), noise(t * 0.43, h.seed, 7), noise(t * 0.37, 3, h.seed)) * 0.9
	local go = if h.v then travel(h, t) else 0
	local pos = { d = go + e.Z * push + hand.Z, x = x + m * e.X * push + hand.X, y = e.Y + hand.Y * 0.6 }
	local look = { d = go + a.Z * big + 0.4 * hand.X, x = x, y = a.Y * big + 0.3 * hand.Z }
	h.lens = if h.base then (h.base * CF(pos.x - x, pos.y, go - pos.d)).Position else nil
	local far = V3(pos.x - look.x, pos.y - look.y, pos.d - look.d).Magnitude
	local view = Env.view()
	local wide = at(WIDE, t) * big * push
	return pos, look, clamp(math.deg(2 * math.atan(wide / far / clamp(view.X / max(1, view.Y), 1, 1.8))), 42, 84)
end

---------------------------------------------------------------------------
-- Король йети. Прыгает за уходящими санями обеими руками, едет за ними на пятках, как на водных лыжах, останавливает рывком на себя,
-- поднимается над санями и нависает над каюром. Одна рука всегда держит, вторая живёт сама.
---------------------------------------------------------------------------
do
	-- Таз: вбок к камере, вверх, назад от кисти на санях.
	local P = {
		{ 0, 0, 6.6, 7.6 }, { 0.14, -0.2, 5.3, 10.8 }, { 0.25, 0.1, 5.7, 14 }, { 0.35, 0.3, 6.3, 16 }, { TOUCH, 0.2, 5.9, 16.6 }, { 0.57, 0, 5.7, 16.2 }, { 0.72, -0.35, 5.5, 15.1 },
		{ 0.88, 0.4, 5.4, 13.4 }, { 1.02, 0.1, 4.8, 12.4 }, { 1.17, -0.45, 5.2, 12.7 }, { STOP, -0.1, 4.2, 12 }, { STOP + 0.13, 0, 4.2, 11.7 }, { STOP + 0.34, 0.45, 5.2, 11.4 }, { STOP + 0.52, 0.2, 5.8, 10.9 }, { STOP + 0.76, 0, 6.3, 11.2 }, { STOP + 1, 0, 6.6, 11.2 },
	}
	-- Наклон (плюс: грудь вверх), разворот, крен.
	local R = {
		{ 0, 0, 0, 0 }, { 0.14, -0.1, 0.08, 0.05 }, { 0.25, -0.02, 0.05, 0 }, { 0.36, -0.12, -0.12, -0.06 }, { TOUCH, -0.21, -0.1, -0.08 }, { 0.58, -0.2, 0.04, 0.05 }, { 0.74, -0.14, 0.12, 0.08 },
		{ 0.88, 0.02, -0.1, -0.1 }, { 1.02, 0.2, 0.06, 0.05 }, { 1.17, 0.1, 0.12, 0.1 }, { STOP, 0.25, 0, 0 }, { STOP + 0.13, 0.27, 0, 0 }, { STOP + 0.34, 0.17, -0.06, -0.04 }, { STOP + 0.52, 0.15, -0.02, 0 }, { STOP + 0.76, -0.14, 0.04, 0.02 }, { STOP + 1, -0.08, 0.02, 0 },
	}
	-- Грудь: догоняет таз.
	local C = {
		{ 0, 0, 0, 0 }, { 0.16, -0.08, 0.14, 0 }, { 0.3, 0.12, 0.1, 0 }, { 0.42, -0.04, -0.2, 0 }, { 0.52, -0.16, -0.12, 0 }, { 0.7, 0.04, 0.08, 0 }, { 0.82, 0.08, 0.12, 0 }, { 0.95, 0.02, -0.12, 0 }, { 1.08, 0.12, 0.1, 0 }, { 1.24, 0.02, 0.14, 0 },
		{ STOP + 0.06, 0.12, 0, 0 }, { STOP + 0.38, 0.1, -0.08, 0 }, { STOP + 0.58, 0.14, 0, 0 }, { STOP + 0.82, -0.08, 0.05, 0 }, { STOP + 1.08, -0.02, 0, 0 },
	}
	-- Шея, голова, пасть.
	local F = {
		{ 0, 0.05, 0.1, -0.3 }, { 0.14, 0.4, 0.1, -0.1 }, { 0.28, 0.15, 0.2, -0.75 }, { 0.42, 0.3, 0.25, -0.95 }, { 0.53, 0.6, 0.08, -0.5 }, { 0.64, 0.78, 0.08, -0.08 }, { 0.8, 0.48, 0.15, -0.35 }, { 0.95, 0.2, 0, -0.08 }, { 1.1, 0.05, 0.15, -0.3 },
		{ STOP, 0.42, 0.16, -0.85 }, { STOP + 0.2, 0.3, 0, -0.25 }, { STOP + 0.45, 0.3, 0.05, -0.1 }, { STOP + 0.62, 0.53, 0.1, -0.35 }, { STOP + 1, 0.68, 0.06, -0.3 },
	}
	local PITCH = { { 0, 0 }, { TOUCH, 0 }, { TOUCH + 0.08, 0.27 }, { TOUCH + 0.2, 0.17 }, { TOUCH + 0.34, 0.23 }, { TOUCH + 0.55, 0.19 }, { STOP - 0.1, 0.24 }, { STOP + 0.04, 0.32 }, { STOP + 0.2, 0.1 }, { STOP + 0.36, 0.23 }, { STOP + 0.52, 0.18 }, { STOP + 0.7, 0.21 }, { STOP + 0.9, 0.2 } }
	local YAW = { { TOUCH, 0 }, { TOUCH + 0.14, 0.09 }, { TOUCH + 0.38, -0.08 }, { TOUCH + 0.62, 0.06 }, { STOP, -0.03 }, { STOP + 0.2, 0.02 }, { STOP + 0.4, 0 } }
	local HOP = { { STOP - 0.16, 0 }, { STOP + 0.1, -0.8 }, { STOP + 0.42, 0.05 }, { STOP + 0.6, 0 } } -- последний рывок: сани отдало назад

	-- Руки в прыжке, от плеча: наружу, вверх, назад. Первая бьёт сверху, вторая догоняет низом.
	local OVER = { { 0, 2, -8, 0 }, { 0.12, 2.8, -6.5, -3.5 }, { 0.22, 3.2, -0.5, -8 }, { 0.32, 2.2, 6, -8 }, { 0.4, 0.8, 4, -10 }, { TOUCH, 0, 0, -11 } }
	local UNDER = { { 0, 2, -8, 0 }, { 0.14, 2.6, -9, -0.5 }, { 0.24, 3.2, -8.5, 2 }, { 0.36, 3, -5, -5.5 }, { 0.47, 0.8, -2, -10.5 }, { 0.6, 0, -2, -11 } }
	local PALM_OVER = { { 0.05, 0 }, { 0.18, 0.3 }, { 0.32, 1 }, { 0.42, 0.6 } }
	local PALM_UNDER = { { 0.1, 0 }, { 0.24, -0.4 }, { 0.38, 0.3 }, { 0.5, 0.2 } }

	-- Каюр
	local LOOK = { lean = -0.12, arm = 1.45, neck = 0.1, turn = 1.15, twist = 0.3 }
	local THROWN = { lean = 1.2, arm = 2, fold = 0.15, neck = -0.5, splay = 0.3, hip = 1.7 }
	local BACK = { lean = -0.45, arm = 2.2, fold = 0.3, neck = 0.4, splay = 0.45, hip = 1.2, knee = 0.9 }
	local GRIP = { lean = 0.5, arm = 1.5, fold = 0.9, neck = -0.2, splay = 0.1 }
	local COWER = { lean = 0.3, arm = 1.6, fold = 0.45, splay = 0.15, neck = 0.25, turn = -1.15, twist = -0.3 } -- вцепился и глядит через плечо вверх
	local HIDE = { lean = 0.55, arm = 2.45, fold = 1.25, splay = -0.05, neck = -0.3, turn = -0.2 } -- закрылся руками

	-- Затеи свободной руки и морды, пока держит. u от 0 до 1, k: насколько ещё в силе.
	local function shoulderPat(h: any, n: Now, u: number, time: number, k: number)
		-- Похлопал каюра по голове когтистой лапой, осторожно, как котёнка.
		local on = hill(u, 0, 0.28, 0.76, 1) * k
		local q = (u - 0.3) * time
		local pat = 0
		for i = 0, 2 do
			pat += hill(q - 0.42 * i, 0, 0.13, 0.16, 0.36)
		end
		local top = h.eye.Y - 0.6 + 2.48 * h.K
		n.free, n.k = CF(h.m * 1.2, top + 2.6 * (1 - pat), h.eye.Z + 3.2) * A(0.1 + 0.25 * (1 - pat), 0.25 * h.m, 0), on
		n.squash += 0.55 * pat * on
		n.sit = { lean = 0.2, arm = 1.3, fold = 0.9, splay = 0, neck = -0.5 + 0.3 * pat }
		n.pitch -= 0.03 * pat * on
		n.tilt += 0.3 * on * h.m
		n.head -= 0.06 * pat * on
		n.jaw = n.jaw + 0.15 * on
		n.neck += 0.2 * on
		n.p += V3(-0.5 * h.m, 0.1, 0.4) * on
	end
	local GESTURE = {
		-- Обнюхал: справа, слева, фыркнул.
		{ time = 3, run = function(h: any, n: Now, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.82, 1) * k, u * time
			local way = at({ { 0.3, 0 }, { 0.7, 1 }, { 1.25, 1 }, { 1.65, -1 }, { 2.2, -0.9 }, { 2.7, 0 } }, q)
			local sniff = max(0, sin(q * 17)) * hill(q, 0.6, 0.7, 2.1, 2.2)
			n.p += V3(0.7 * way, -0.7, -0.9) * on
			n.neck -= 0.2 * on
			n.look += 0.35 * way * on
			n.tilt += 0.22 * way * on
			n.head += (0.1 * sniff - 0.05) * on
			n.jaw += 0.2 * on * (1 - hill(q, 2.2, 2.28, 2.4, 2.6)) - 0.5 * hill(q, 2.2, 2.28, 2.4, 2.6) * k
			n.gaze *= 1 - 0.5 * on
			n.sit = { lean = 0.55, arm = 2.1, fold = 1.2, neck = -0.3, tip = 0.35 * way * on, turn = -0.4 * way * on }
		end },
		{ time = 2.9, run = shoulderPat },
		-- Дёрнул к себе: моё.
		{ time = 2.1, run = function(_: any, n: Now, u: number, time: number, k: number)
			local q = u * time
			local load, pull = hill(q, 0, 0.3, 0.42, 0.55) * k, hill(q, 0.42, 0.55, 0.8, 1.3) * k
			local ring2 = ring(q - 0.55, 19, 6) * k
			n.hop -= 0.9 * pull
			n.pitch += 0.09 * pull - 0.04 * load + 0.03 * ring2
			n.p += V3(0, 0.3 * load - 0.7 * pull, -0.4 * load + 1.1 * pull)
			n.r += V3(-0.05 * load + 0.14 * pull, 0, 0)
			n.chest += V3(0.08 * pull, 0, 0)
			n.jaw -= 0.35 * pull
			n.neck += 0.12 * pull
			n.sit = if pull > 0.3 then { lean = 1, arm = 1.9, fold = 0.5, neck = -0.4 } else n.sit
		end },
		-- Грохнул кулаком рядом с санями, раз и ещё раз: сани с каюром подскакивают.
		{ time = 2.7, run = function(h: any, n: Now, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.16, 0.84, 1) * k, u * time
			local up = hill(q, 0.02, 0.62, 0.63, 0.78) + hill(q, 0.92, 1.42, 1.43, 1.58)
			local jolt = 0
			for _, hit in { 0.78, 1.58 } do
				if q > hit then
					jolt = max(jolt, sin(pi * clamp((q - hit - 0.02) / 0.3, 0, 1)))
					n.pitch += 0.05 * ring(q - hit, 22, 7) * k
				end
			end
			local K = h.K
			n.free, n.k = CF(h.m * (7.4 - 0.6 * up) * K, 4.48 + 14.5 * K * up, (h.wrist + 1 - 2.6 * up) * K) * A(0.5 * up, 0, 0), on
			n.tap = (1 - up) * on * (if q > 0.7 and q < 1.75 then 1 else 0)
			n.up = 1.5 * jolt * k
			n.squash -= 0.5 * jolt * k
			n.p += V3(0.5 * h.m, 0.35 * up - 0.35 * (1 - up), 0.4 * up) * on
			n.r += V3(0.13 * up - 0.02, 0.1 * h.m * up, 0.07 * h.m * up) * on
			n.chest += V3(0.08 * up - 0.06 * (1 - up), 0.16 * h.m * up, 0) * on
			n.jaw -= 0.5 * hill(q, 0.45, 0.7, 1.7, 2.1) * k
			n.look -= 0.12 * h.m * on
			n.sit = if jolt > 0.05 then { lean = 0.1, arm = 2.5, fold = 0.2, splay = 0.5, neck = 0.1, hip = 1, knee = 0.6 } else { lean = 0.45, arm = 1.7, fold = 0.7, neck = -0.2, turn = -1.1 * h.m }
		end },
		-- Обернулся к зрителю: и ты смотришь? Потом снова к каюру.
		{ time = 2.6, run = function(h: any, n: Now, u: number, _: number, k: number)
			local on = hill(u, 0, 0.16, 0.66, 0.84) * k
			n.lens = on
			n.chest += V3(0, -0.12 * on * h.m, 0)
			n.tilt += 0.2 * hill(u, 0.3, 0.4, 0.6, 0.72) * k * h.m
			n.jaw -= 0.3 * hill(u, 0.24, 0.32, 0.5, 0.6) * k
			n.gaze += (0.8 - n.gaze) * on
			n.sit = if on > 0.5 then { lean = 0.3, arm = 1.7, fold = 0.8, neck = 0.1, turn = 0.9 * h.m } else n.sit -- каюр подглядывает, куда он смотрит
		end },
		-- Постучал когтями по борту: ну что, едем?
		{ time = 2.4, run = function(h: any, n: Now, u: number, time: number, k: number)
			local on, q = hill(u, 0, 0.2, 0.8, 1) * k, u * time
			local tap = 0
			for i = 0, 3 do
				tap += hill(q - 0.6 - 0.27 * i, 0, 0.07, 0.09, 0.24)
			end
			n.free, n.k = CF(1.5 * h.K * (1 - tap) * h.m, 0, 0) * h.rail[h.m], on
			n.tap = tap * on
			n.roll += 0.035 * h.m * tap * on
			n.tilt -= 0.24 * on * h.m
			n.look += 0.1 * on * h.m
			n.head += 0.05 * tap * on
		end },
	}
	-- Чем кончается остановка: ключи после того, как он поднялся.
	local TAKE = {
		-- Рявкнул в лицо.
		function(h: any, n: Now, q: number)
			local cry = hill(q, 0.5, 0.64, 1.15, 1.42)
			local sweep = at({ { 0.5, 0 }, { 0.68, 0.24 }, { 0.95, -0.26 }, { 1.2, 0.1 }, { 1.45, 0 } }, q)
			local smug = hill(q, 1.4, 1.65, 1.9, 2.2)
			n.jaw -= 0.85 * cry
			n.head += (0.04 + 0.03 * sin(q * 58)) * cry + 0.14 * smug -- наорался, задрал нос
			n.neck += 0.02 * sin(q * 47) * cry
			n.look += 0.7 * sweep
			n.lens = 0.75 * cry -- глаза и пасть видны зрителю
			n.p += V3(2.2 * sweep, -0.3 * cry, -0.7 * cry)
			n.r += V3(0.02 * sin(q * 51) * cry, 0.3 * sweep, -0.25 * sweep)
			n.pitch -= (0.07 + 0.012 * sin(q * 60)) * cry
			n.roll += 0.1 * sweep
			n.yaw += 0.12 * sweep
			n.gaze += 0.35 * cry
			if cry > 0.2 then
				n.sit = { lean = 1.15 + 0.06 * sin(q * 43), arm = 2.6, fold = 0.5, splay = 0.2, neck = -0.6, hip = 1.7 } -- сдуло на передок
			end
		end,
		-- Потряс сани, как копилку, и заглянул: кто там?
		function(h: any, n: Now, q: number)
			local on = hill(q, 0.5, 0.62, 1.25, 1.42)
			local w = sin((q - 0.5) * 17)
			n.yaw += 0.13 * w * on
			n.roll += 0.1 * sin((q - 0.5) * 17 + 0.9) * on
			n.p += V3(0.6 * sin((q - 0.5) * 17 - 0.5), 0, 0) * on
			n.r += V3(0, 0.07 * w, 0.05 * w) * on
			n.chest += V3(0, 0.12 * sin((q - 0.5) * 17 - 0.3) * on, 0)
			n.jaw -= 0.25 * on
			local see = hill(q, 1.4, 1.65, 2.5, 2.9)
			local high = clamp((h.size.Y - 7) / 2, 0, 1)
			n.p += V3(0.2 * h.m, -0.2 * (1 - high), 0.3) * see
			n.chest += V3(0.04 + 0.06 * high, 0, 0) * see
			n.neck += 0.1 * see
			n.tilt += 0.34 * h.m * see
			n.look += 0.12 * h.m * see
			if on > 0.2 then
				n.sit = { lean = 0.4 + 0.3 * w, arm = 1.8 + 0.3 * w, fold = 0.4, splay = 0.6, neck = -0.2, tip = 0.4 * w, turn = 0.4 * w }
			end
		end,
		-- Склонился к самому уху и ждёт. Каюр медленно оборачивается. Бу!
		function(h: any, n: Now, q: number)
			local lean, boo = hill(q, 0.35, 0.8, 1.9, 2.4), hill(q, 1.12, 1.18, 1.36, 1.7)
			n.p += V3(1.1 * h.m, -0.8, -1.1) * lean * (1 - 0.85 * clamp((h.size.Y - 7) / 3, 0, 1))
			n.tilt += (0.32 * lean - 0.3 * boo) * h.m
			n.look -= 0.16 * h.m * lean
			n.neck += 0.08 * lean + 0.02 * boo
			n.lens = 0.7 * max(boo, hill(q, 1.3, 1.5, 2.3, 2.7)) -- глаза видны, когда пугает и когда хохочет
			n.gaze += 0.35 * boo
			n.jaw += 0.12 * lean - 1.05 * boo
			n.head += 0.03 * boo
			n.ears += 0.5 * lean - 0.8 * boo
			local laugh = hill(q, 1.6, 1.75, 2.3, 2.7)
			n.p += V3(0, 0.22 * sin(q * 23), 0) * laugh
			n.head += 0.07 * sin(q * 23 + 0.8) * laugh
			n.jaw -= (0.35 + 0.15 * sin(q * 23)) * laugh
			if q > 0.45 and q < 1.13 then
				local turn = ease((q - 0.62) / 0.45)
				n.sit = { lean = 0.3 - 0.2 * turn, arm = 1.7, fold = 1, neck = -0.1 + 0.2 * turn, turn = -1.3 * h.m * turn, twist = -0.2 * h.m * turn }
			elseif boo > 0.02 then
				n.sit = { lean = 0.35, arm = 2.8, fold = 0.1, splay = 0.7, neck = 0.3, hip = 0.9, knee = 0.5, tip = 0.3 * h.m }
				n.squash -= 0.9 * boo -- подскочил
			end
		end,
	}
	local DIG = { 0.86, 0.96 } -- когда упёрлись пятки: до того волочится, носки пашут снег
	local FIRST = 3.2 -- с какой секунды начинаются затеи
	local REST = 0.55 -- сколько просто дышит между ними

	local ROUND = 0
	for _, g in GESTURE do
		ROUND += g.time + REST
	end

	WAY.yeti_king = {
		takes = #TAKE,
		think = function(h: any, t: number, n: Now)
			local m, live = h.m, if h.calm then h.live else t
			h.eye = V3(0, (if h.seat then h.seat.Y else 3.7) + 3.6, (if h.seat then h.seat.Z else 0.5) - 1.2) -- голова каюра
			h.wrist = h.wrist or 4.55
			-- Ключи для камеры справа, слева зеркально.
			local flip, turn = V3(m, 1, 1), V3(1, m, m)
			n.p, n.r, n.chest = v3(P, t) * flip, v3(R, t) * turn, v3(C, t) * turn
			n.neck, n.head, n.jaw = at(F, t)
			n.pitch, n.yaw, n.hop = (at(PITCH, t)), (at(YAW, t)) * m, (at(HOP, t))
			-- Едет на пятках: дрожит от натуги, сани мелко бьёт.
			local strain = hill(t, TOUCH + 0.04, TOUCH + 0.2, STOP - 0.05, STOP + 0.1)
			n.chest += V3(0.07 * hill(t, TOUCH + 0.02, 0.56, 0.68, 0.95), 0, 0)
			n.p += V3(0.12 * noise(t * 13, 1), 0.14 * noise(t * 16, 2), 0) * strain
			n.pitch += 0.05 * noise(t * 15, 3) * strain
			n.roll += (0.07 * noise(t * 11, 4) + 0.03 * sin(t * 9)) * strain
			n.tilt += 0.16 * sin(t * 13) * strain
			n.look += (0.12 * sin(t * 9 + 1) - 0.3 * m) * strain -- морда к зрителю
			n.gaze = 0.35 * ease((t - STOP) / 0.4)
			n.team = 3.2 * clamp((h.v or 80) / 90, 0.5, 1)
			-- Каюр: оглянулся, бросило вперёд, назад, вцепился, сжался.
			n.sit = if t < TOUCH - 0.02 then LOOK elseif t < TOUCH + 0.15 then THROWN elseif t < TOUCH + 0.38 then BACK elseif t < STOP - 0.02 then GRIP elseif t < STOP + 0.13 then BACK else COWER
			if t < TOUCH - 0.02 then
				n.sit = table.clone(LOOK)
				n.sit.turn *= -m
			elseif t < STOP - 0.02 and n.sit == GRIP then
				n.sit = table.clone(GRIP)
				n.sit.lean += 0.25 * sin(t * 15)
			elseif n.sit == COWER then
				n.sit = table.clone(if live % 5.7 > 4.1 or t < STOP + 0.5 then HIDE else COWER)
				n.sit.tip = 0.28 * m + 0.03 * sin(live * 37) -- выглядывает к зрителю из-за передка саней
				n.sit.lean += 0.05 * sin(live * 2.3)
				n.sit.turn *= m
				n.sit.twist = (n.sit.twist or 0) * m
			end
			local q = t - STOP
			if q > 0 then
				-- Дышит и переносит вес, это не кончается никогда.
				local on = ease(q / 0.5)
				local a, b = sin(live * 2.15), sin(live * 1.27 + 1)
				local high = clamp((h.size.Y - 7) / 2, 0, 1) * on -- над высокими санями держится выше
				n.p += V3(0, 0, 0.3 * high)
				n.neck += (if h.two then 0.17 else 0.1) * on + 0.1 * high
				n.p += V3(0.32 * b, 0.16 * a, 0.12 * sin(live * 1.27 + 2.2)) * on
				n.r += V3(0.018 * sin(live * 2.15 - 0.4), 0.02 * b, 0.02 * sin(live * 1.27 + 0.5)) * on
				n.chest += V3(0.08 + 0.045 * sin(live * 2.15 - 0.7), 0.03 * b, 0) * on -- горло над кормой, не в ней
				n.neck += 0.05 * sin(live * 2.15 - 1.1) * on
				n.look += (0.11 * sin(live * 0.83) - 0.14 * m) * on -- вполоборота к зрителю
				n.jaw -= 0.07 * (1 + sin(live * 2.15 - 1.5)) * on
				n.pitch += 0.008 * a * on
				if not h.calm then
					TAKE[h.take](h, n, q)
				end
			end
			-- Затеи по кругу, каждый раз с новой: круг длиннее двадцати секунд.
			if t > FIRST and not h.calm then
				local w, count = (t - FIRST) % ROUND, #GESTURE
				local i = math.floor(h.seed) % count
				while w > GESTURE[i + 1].time + REST do
					w -= GESTURE[i + 1].time + REST
					i = (i + 5) % count
				end
				local g = GESTURE[i + 1]
				if w < g.time then
					g.run(h, n, w / g.time, g.time, 1)
				end
			end
			-- Ключи заданы от кисти.
			n.p += V3(0, 0, h.wrist)
		end,
		-- Где кисти: левая, правая.
		arms = function(h: any, t: number, n: Now, chest: CFrame): { CFrame }
			local rig, K, m = h.rig, h.K, h.m
			local out = {}
			for i, side in { -1, 1 } do
				local lead = side == m
				local rail = h.rail[side]
				local goal = h.sled * (if lead then rail:Lerp(n.free or rail, n.k) else rail)
				local hit = if lead then TOUCH else TOUCH + 0.07
				if t < hit then
					local shoulder = h.base:ToObjectSpace(chest * CF(rig.nodes[rig.index[if side < 0 then "ArmL1" else "ArmR1"]].home - rig.nodes[rig.index.Chest].home)).Position
					local x, y, z = at(if lead then OVER else UNDER, t)
					local air = h.base * (CF(shoulder + V3(x * side, y, z) * K) * A((at(if lead then PALM_OVER else PALM_UNDER, t)), 0, 0))
					local limb = h.limbs and h.limbs[if side < 0 then "ArmL" else "ArmR"]
					if limb then
						air = (h.base * limb):Lerp(air, ease(t / 0.26))
					end
					local low = h.base:PointToObjectSpace(air.Position).Y
					air += V3(0, max(0, 4.6 - low), 0)
					goal = air:Lerp(goal, clamp((t - hit + 0.17) / 0.17, 0, 1) ^ 1.4) -- разгоняется до самого удара
				end
				out[i] = goal
			end
			return out
		end,
		legs = function(h: any, t: number, _: Now, body: CFrame): { CFrame }
			local rig, K = h.rig, h.K
			local out = {}
			for i, side in { -1, 1 } do
				local lead = side == h.m
				local name = if side < 0 then "LegL" else "LegR"
				local leg
				for _, l in rig.anim.b.legs do
					leg = if l.name == name then l else leg
				end
				local function plant(x: number, z: number, tilt: number): CFrame
					local turn = A(tilt, 0, 0)
					local up, move = Hunt.stand(leg, CFrame.identity, turn)
					return CF(V3(x, up, z) + move) * turn
				end
				local off, down, step = if lead then 0.15 else 0.2, if lead then DIG[1] else DIG[2], STOP + (if lead then 0.36 else 0.18)
				local goal: CFrame
				if t < down and h.limbs then
					local was = h.limbs[name]
					-- Оттолкнулся с места, где стоял: сани уходят, лапа остаётся.
					local spot = plant(was.X, was.Z + travel(h, min(t, off + 0.06)), -0.7 * ease((t - off + 0.16) / 0.3))
					local over = clamp((was.Y - plant(0, 0, 0).Y) / (1.2 * K), 0, 1) -- была в воздухе или тело далеко сбоку: на дорогу уже не ставит
					over = max(over, clamp((h.start.Z - was.Z) / (2 * K) + 0.5, 0, 1)) -- впереди таза: ею не оттолкнуться
					over = max(over, clamp((if h.off then abs(h.off.X) - 3 else 0) / 6, 0, 1))
					was = was:Lerp(h.base:ToObjectSpace(body * h.hang[name]), over * ease(t / 0.2)) -- летит вместе с телом
					goal = was:Lerp(spot, ease(t / 0.17) * (1 - over))
					local kick = 0.5 * sin(t * 17 + side) * hill(t, off, off + 0.1, TOUCH, TOUCH + 0.15)
					local air = h.base:ToObjectSpace(body) * CF(V3(side * 3.1, -2 + 0.5 * kick, 5.1 - 0.5 * kick) * K) * A(-1.05 + 0.2 * kick, 0, 0)
					local first = off * (1 - over)
					local go = clamp((t - first) / (off + 0.42 - first), 0, 1)
					goal = goal:Lerp(air, 0.5 * go + 0.5 * ease(go))
				else
					goal = CFrame.identity
				end
				local heel = plant(side * 4.5 * K, (h.wrist + (if lead then 11 else 12.1)) * K, 0.4 * (1 - ease((t - STOP - 0.05) / 0.13)))
				local put = clamp((t - down + 0.24) / 0.24, 0, 1)
				goal = if h.limbs then (goal :: any):Lerp(heel, ease(put)) + V3(0, 0.9 * K * sin(pi * put), 0) else heel
				local u = clamp((t - step) / 0.19, 0, 1)
				if u > 0 then
					goal = goal:Lerp(plant(side * 3.7 * K, (h.wrist + 11.55) * K, 0), ease(u)) + V3(0, 1.1 * K * sin(pi * u), 0)
				end
				if t < down then -- в полёте стопа не чиркает под дорогой
					local low = 0
					for _, q in (leg :: any).sole do
						low = min(low, (goal * q).Y)
					end
					goal += V3(0, -low, 0)
				end
				out[i] = h.base * goal
			end
			return out
		end,
		fx = function(h: any, t: number, was: number, n: Now)
			local K, m = h.K, h.m
			local function now(at_: number): boolean
				return was < at_ and t >= at_
			end
			local snow = h.ground:Lerp(Color3.new(1, 1, 1), 0.45)
			local dust = h.ground:Lerp(Color3.fromHex("9CC4F0"), 0.4) -- белое на белом не видно
			local stern = h.sled * CF(0, 1, h.size.Z / 2)
			if was < 0 then
				local under = Make.anchor(stern, Rig.root)
				h.belly = Make.emitter(under, { color = snow, color2 = dust, size = 4.2, life = 0.7, speed = 44, spread = 70, rate = 60, smoke = true, gravity = 60 })
				h.belly.Enabled = false
				table.insert(h.parts, under)
				-- Пашет пятками: веер снега из-под каждой, перед ней вал, за ней борозда.
				for side = -1, 1, 2 do
					local a = Make.anchor(stern, Rig.root)
					local e = Make.emitter(a, { color = snow, color2 = dust, size = 3.2, life = 0.6, speed = 40, spread = 24, rate = 50, smoke = true, gravity = 70 })
					e.Enabled = false
					local heap = {}
					for i = 1, 4 do -- комья перед пяткой, прибавляются по ходу
						heap[i] = Man.lump(1, stern)
						heap[i].Color, heap[i].Transparency = snow, 1
					end
					local rut = Make.part(V3(1, 0.1, 1), stern, h.ground:Lerp(Color3.new(0, 0, 0), 0.14), Rig.root)
					rut.Transparency, rut.CastShadow = 1, false
					h.plough = h.plough or {}
					h.plough[side] = { a = a, e = e, heap = heap, rut = rut }
					table.insert(h.parts, a)
					table.insert(h.parts, rut)
				end
			end
			for side, p in h.plough do
				local down = if side == m then DIG[1] else DIG[2]
				if t >= down and was < STOP + 0.1 then
					local z = (h.wrist + (if side == m then 11 else 12.1)) * K
					local gone = travel(h, t) - travel(h, down)
					local big = clamp(gone / 3.5, 0, 1)
					local foot = h.base * CF(side * 4.5 * K, 0, z)
					p.e.Enabled = t < STOP - 0.08
					p.a.CFrame = foot * CF(side * 1.5, 0.6, -1.5 * K) * A(-0.55, 0, -0.75 * side)
					for i, lump in p.heap do
						local grow = clamp(big * 4 - i + 1.3, 0, 1)
						local size = (3.7 - 0.35 * i) * K * grow
						lump.Transparency = if grow > 0.05 then 0 else 1
						lump.Size = V3(size * 1.5, size * 0.6, size * 1.1) + V3(0.1, 0.1, 0.1)
						lump.CFrame = foot * CF((i - 2.5) * 1.15 * K, size * 0.02, -3.4 * K - (i % 2) * 0.7 * K) * A(0.2 * sin(gone * 0.8 + i), i * 2, 0.15)
					end
					p.rut.Transparency = 0
					p.rut.Size = V3(3 * K, 0.12, max(0.1, gone))
					p.rut.CFrame = foot * CF(0, 0.02, 0.8 * K + gone / 2)
				end
			end
			-- Комья летят веером: из-под груди, потом из-под пяток, всё время из-под задка саней.
			h.clods = h.clods or {}
			local hard = clamp(h.v / 80, 0.5, 1.2) * share(h, t) / h.low
			h.due = (h.due or 0) + (if t > TOUCH and t < STOP + 0.04 then (t - max(was, 0)) * 80 else 0)
			while h.due >= 1 do
				h.due -= 1
				local clod: any
				for _, c in h.clods do
					clod = if c.dead then c else clod
				end
				if not clod and #h.clods < 40 then
					clod = { part = Man.lump(1, stern), dead = true }
					clod.part.Color = snow
					table.insert(h.clods, clod)
				end
				if clod then
					h.count = (h.count or 0) + 1
					local i = h.count
					local side = if i % 2 == 0 then 1 else -1
					local a, b, c = noise(i * 3.7, h.seed), noise(i * 5.3, h.seed, 4), noise(i * 7.9, 8, h.seed)
					local heel = t > DIG[1] and i % 3 > 0
					local at_ = if i % 3 == 0 then h.sled * V3(side * h.size.X * 0.4, 0, h.size.Z * 0.42) else h.base * V3(side * (if heel then 4.8 else 3) * K, 0, (h.wrist + (if heel then 10 else 11)) * K)
					clod.dead, clod.t, clod.from = false, t, V3(at_.X, h.base.Y + 0.3, at_.Z)
					clod.v = h.base:VectorToWorldSpace(V3(side * (15 + 22 * abs(a)), 20 + 26 * abs(b), -10 * c - 12) * (0.35 + 0.65 * hard))
					clod.size = (0.5 + 1.9 * abs(c)) * K * 0.55
				end
			end
			for _, c in h.clods do
				if not c.dead then
					local q = t - c.t
					local p = c.from + c.v * q - V3(0, 45 * q * q, 0)
					c.dead = q > 0.05 and p.Y < h.base.Y - 0.3 * c.size
					c.part.Transparency = if c.dead then 1 else 0
					c.part.Size = V3(c.size, c.size * 0.8, c.size) * min(1, 0.4 + q * 8)
					c.part.CFrame = CF(p) * A(q * 9, q * 5, c.size)
				end
			end
			local belly = h.belly
			if belly then -- волочится грудью: снег веером в обе стороны
				belly.Enabled = t > 0.56 and t < 0.9
				belly.Parent.CFrame = h.base * CF(0, 0.5, (h.wrist + 11) * K)
			end
			if now(0.21) then
				Fx.burst(h.base * CF(0, 1, (h.wrist + 14) * K), 12, { color = snow, size = 5, life = 0.6, speed = 30, smoke = true })
			end
			if now(TOUCH) then
				Sound.play("smash", 0.75)
				Sound.play("creak", 1.1)
				Fx.shake(5)
				Alive.chips(stern, h.base.LookVector * 20, 8)
				Fx.burst(stern, 14, { color = snow, size = 4, life = 0.5, speed = 36, smoke = true })
			elseif now(TOUCH + 0.07) then
				Sound.play("land", 0.8)
			elseif now(DIG[1]) then
				Fx.shake(2.4)
				Sound.play("snow_shake", 0.7)
			elseif now(DIG[2]) then
				Sound.play("creak", 0.85)
				Sound.play("snow_shake", 0.6)
			elseif now(STOP + 0.02) then
				Fx.shake(3)
				Sound.play("land", 0.55)
				Fx.burst(h.sled * CF(0, 0.5, -h.size.Z / 2), 14, { color = snow, size = 3.6, life = 0.6, speed = 26, smoke = true })
			end
			if now(STOP + 0.55) and h.take == 1 or now(STOP + 1.13) and h.take == 3 then
				Sound.play("roar", if h.take == 1 then 0.95 else 1.5)
				Fx.shake(if h.take == 1 then 2.6 else 1.8)
				local mouth = h.rig:node("Jaw") * CF(0, 0, -5 * K)
				Fx.burst(CFrame.lookAt(mouth.Position, (h.sled * CF(h.eye)).Position) * A(-pi / 2, 0, 0), 16, { color = Color3.fromHex("DDF3FF"), size = 1.6, life = 0.55, speed = 52, spread = 16, smoke = true })
			elseif now(STOP + 0.62) and h.take == 2 or now(STOP + 0.99) and h.take == 2 then
				Sound.play("creak", 1.2)
				Fx.shake(1.2)
			end
			local tap = n.tap or 0
			if tap > 0.85 and (h.tap or 0) <= 0.85 then
				if n.up > 0 or n.free and n.free.X * m > 7 * K then -- кулаком в снег
					Sound.play("smash", 0.6)
					Fx.shake(3)
					Fx.burst(h.base * CF(m * 7.4 * K, 0.6, (h.wrist - 1) * K), 14, { color = snow, color2 = dust, size = 3.4, life = 0.55, speed = 34, spread = 75, smoke = true })
					Alive.chips(h.base * CF(m * 7.4 * K, 0.6, (h.wrist - 1) * K), h.base.LookVector * 6, 6)
				else
					Sound.play("step", 0.8, 0.8)
				end
			end
			h.tap = tap
		end,
	}
end

Halt.WAY = WAY
return Halt
