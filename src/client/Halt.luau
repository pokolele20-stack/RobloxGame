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
-- Задний край саней и верх бортов у него: измерено по тем же сеткам, studs.
local EDGE: { [string]: { number } } = { sled_start = { 5.4, 4.8 }, sled_husky = { 7.3, 7 }, sled_moss = { 6.4, 7.4 }, sled_crystal = { 6.1, 8 }, sled_sun = { 6.2, 5.6 }, sled_candy = { 6.2, 7 }, sled_lava = { 6.4, 6.5 }, sled_shroom = { 6.5, 7 }, sled_comet = { 6, 5.8 }, sled_yeti = { 6.4, 7.4 }, sled_aurora = { 6.2, 6.6 }, sled_drakkar = { 6.5, 5.6 } }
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
	room: number, -- кадру нужно больше места, доля
	lens: number, -- 0..1: смотрит не на каюра, а в камеру
	free: CFrame?, k: number, -- свободная рука: куда и насколько ушла с борта
	sit: { [string]: number }, squash: number, seat: Vector3, spin: number, -- каюр: поза, вдавило или подбросило, сдвиг с сиденья (к камере, вверх, вперёд) и поворот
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
	h.parts, h.plough, h.clods, h.ruts, h.cracks, h.berms, h.wall = {}, nil, nil, nil, nil, nil, nil
end

---------------------------------------------------------------------------
-- Борьба: упряжка трижды рвёт сани вперёд и волочит хранителя, он перехватывает и осаживает
---------------------------------------------------------------------------
local TUG = { 0.68, 0.9, 1.12 }
local SWAY = { { 0.6, 0 }, { 0.74, 1 }, { 0.95, -0.9 }, { 1.17, 0.75 }, { STOP + 0.06, -0.25 }, { STOP + 0.26, 0 } }
-- out: проволокло, back: осадил, side: куда повело корму, от -1 до 1.
local function fight(t: number): (number, number, number)
	local out, back = 0, 0
	for _, a in TUG do
		out += hill(t, a - 0.08, a + 0.03, a + 0.04, a + 0.13)
		back += hill(t, a + 0.04, a + 0.13, a + 0.14, a + 0.22)
	end
	return out, back, (at(SWAY, t))
end

---------------------------------------------------------------------------
-- Люди
---------------------------------------------------------------------------
function Halt.driver(h: any): { [string]: number }?
	return if h and h.now then h.now.sit else nil
end
-- Каюра срывает с сиденья: он весь виден над бортом. В миг рывка летит сразу, дальше догоняет плавно.
function Halt.seat(h: any): CFrame?
	return if h then h.chair else nil
end
local function chair(h: any, dt: number, n: Now)
	local k = 1 - exp(-dt * (if h.t < STOP + 0.2 then 26 else 13))
	local to = V3(n.seat.X * h.m, n.seat.Y - 0.9 * n.squash, -n.seat.Z)
	h.shove, h.spin = ((h.shove or Vector3.zero) :: Vector3):Lerp(to, k), (h.spin or 0) + (n.spin * h.m - (h.spin or 0)) * k
	h.chair = CF(h.shove) * A(0, h.spin, 0)
end
-- Двое пойманы: миг тишины, каюр смотрит на друга, друг на него, потом друг на морду. Секунды от остановки.
local TALK, HUSH = STOP + 0.42, 1.25
function Halt.talk(h: any): number? -- сколько секунд идёт немой разговор
	local t = if h then h.t - TALK else -1
	return if h and h.pair and t >= 0 and t < HUSH then t else nil
end
local ASK = { lean = 0.22, arm = 0.55, fold = 0.9, splay = 0.12, neck = 0.02, turn = -0.75, twist = -0.25, hip = 1.45, knee = 1.35 } -- лицом к другу, вожжи у груди
local function ask(h: any, t: number, n: Now)
	local u, m = t - TALK, h.m
	if not h.pair or h.calm or u < 0 or u >= HUSH then
		return
	end
	-- Руки опустил, разворачивается к другу всем телом, кивает и показывает на морду.
	local nod = hill(u, 0.62, 0.74, 0.8, 0.95)
	n.sit = table.clone(ASK)
	n.sit.turn, n.sit.twist = ASK.turn * m * ease(u / 0.3), ASK.twist * m
	n.sit.neck = 0.02 + 0.05 * sin(u * 5) + 0.34 * nod
	n.sit.lean += 0.03 * sin(u * 7) - 0.12 * nod
	n.sit.arm += 0.35 * nod
	n.seat, n.squash = V3(0.9, 0.9, 0.7), 0
	n.spin = -0.75 - 0.6 * ease(u / 0.25) * (1 - ease((u - 1.05) / 0.2))
	n.look += 0.3 * m * (hill(u, 0.05, 0.3, 0.5, 0.7) - 0.7 * hill(u, 0.55, 0.8, 1.05, 1.2)) -- хранитель слушает: косится на одного, на другого
end
local rider: (any, number, Now) -> ()
do
	-- Каюр
	local LOOK = { lean = -0.12, arm = 1.45, neck = 0.1, turn = 1.15, twist = 0.3 }
	local THROWN = { lean = 1.15, arm = 2.6, fold = 0.1, neck = 0.5, splay = 0.5, hip = 0.5, knee = 0.6 } -- летит через передок, руки вперёд
	local BACK = { lean = -0.45, arm = 2.4, fold = 0.3, neck = 0.4, splay = 0.6, hip = 1.2, knee = 0.9 }
	local GRIP = { lean = 0.35, arm = 1.7, fold = 0.5, neck = 0.1, splay = 0.35, turn = -0.9, twist = -0.3 }
	local COWER = { lean = 0.05, arm = 1.7, fold = 0.7, splay = 0.35, neck = 0.3, turn = -1.1, twist = -0.4, hip = 0.7, knee = 1.3 } -- вжался в передок на коленях и глядит вверх, на морду
	local HIDE = { lean = 0.15, arm = 2.5, fold = 1.15, splay = 0.05, neck = -0.15, turn = -0.6, twist = -0.3, hip = 0.7, knee = 1.4 } -- закрылся руками
	-- Куда его сдвинуло с сиденья: к камере, вверх, вперёд.
	local FLY, SLAP, HOLD, SHRINK = V3(0.5, 2.3, 2.6), V3(0, 0.7, -0.6), V3(0.7, 1, 0.3), V3(1.1, 1.7, 1.1)

	function rider(h: any, t: number, n: Now)
		local m, live = h.m, if h.calm then h.live else t
		-- Каюр: оглянулся, бросило вперёд, назад, вцепился, сжался.
		n.sit = if t < TOUCH - 0.02 then LOOK elseif t < TOUCH + 0.15 then THROWN elseif t < TOUCH + 0.38 then BACK elseif t < STOP - 0.02 then GRIP elseif t < STOP + 0.2 then THROWN elseif t < STOP + 0.36 then BACK else COWER
		n.seat = if n.sit == THROWN then FLY elseif n.sit == BACK then SLAP elseif n.sit == GRIP then HOLD elseif n.sit == COWER then SHRINK else V3(0, 0.5, 0)
		n.spin = if n.sit == GRIP then -0.4 elseif n.sit == COWER then -0.75 else 0 -- лицом вполоборота к зрителю
		if t < TOUCH - 0.02 then
			n.sit = table.clone(LOOK)
			n.sit.turn *= -m
		elseif t < STOP - 0.02 and n.sit == GRIP then
			n.sit = table.clone(GRIP)
			local out, back, side = fight(t)
			n.sit.lean += 0.75 * back - 0.6 * out -- сани рвануло: откинуло, осадили: клюнул
			n.sit.arm += 0.5 * (out + back)
			n.sit.neck += 0.3 * out - 0.3 * back
			n.sit.tip = 0.3 * side
			n.sit.knee, n.sit.hip = 0.5 + 0.5 * back, 0.6 + 0.4 * out
			n.seat += V3(0.5 * side * m, 0.7 * back, 0.9 * back - 0.8 * out)
		elseif n.sit == COWER then
			n.sit = table.clone(if live % 5.7 > 4.1 or t < STOP + 0.62 then HIDE else COWER)
			n.sit.tip = 0.1 * m + 0.04 * sin(live * 37) -- дрожит
			n.sit.lean += 0.05 * sin(live * 2.3)
			n.sit.turn *= m
			n.sit.twist = (n.sit.twist or 0) * m
		end
	end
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
		h.x, h.size, h.seat = x, party.sled.size, party.seat
		h.drop = s and s.y or 0
		local was = Path.frame(Path.near(party.frame.Position) - Path.fore, x, 0) -- прошлый кадр: оттуда хранитель и начинает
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
	h.crowd, h.pets = 0, party.pets
	chair(h, dt, n)
	for _, p in party.pets do
		h.crowd = max(h.crowd, p.rig.height)
	end
	local pace = v * share(h, t) / h:rate(t)
	party.wasV = pace -- нос саней ведёт хранитель, а не пружина торможения
	for _, p in party.pets do
		-- Верёвка дёргает по очереди: сначала ближних, вожака последним.
		local q = t - TOUCH - 0.03 - p.row * 0.045
		-- Второй рывок, когда сани встали: зверь ещё бежал, его осадило на задние лапы и протащило назад.
		local e = t - STOP + 0.02 - p.row * 0.045
		local lunge, held = fight(t - p.row * 0.03)
		p.push = (if h.way.fight then 1.7 * lunge - 1.1 * held else 0) - n.team * hill(q, 0, 0.1, 0.16, 0.6) + 0.5 * n.team * hill(q, 0.3, 0.6, DRAG - 0.02, DRAG + 0.1) - 1.3 * n.team * hill(e, 0, 0.13, 0.3, 0.95)
		local sit = hill(e, 0.02, 0.14, 0.34, 0.8)
		local up, pull = max(hill(q, 0, 0.09, 0.12, 0.34), sit), hill(q, 0.25, 0.4, DRAG - 0.1, DRAG + 0.05)
		if h.way.fight then
			up, pull = max(up, 0.7 * held), pull * (0.5 + 1.1 * lunge)
		end
		local scare = (n :: any).scare or 0 -- над головой огонь: пригнулись
		local shy = ease((t - STOP - 0.2) / 0.5)
		p.rig.anim.tweak = if q > 0 then function(o: any)
			o.pitch += 0.3 * up + 0.16 * sit - 0.12 * pull
			o.neck += 0.35 * up - 0.2 * pull - 0.45 * scare
			o.head -= 0.1 * up
			o.jaw -= 0.5 * up + 0.25 * pull
			o.ears -= 0.7 * max(up, pull, shy)
			o.lift -= (0.14 * scare + 0.05 * pull + 0.07 * sit + 0.012 * shy * sin(t * 38 + p.row * 2)) -- дрожит
		end else nil
	end
	-- Верёвка: провисла, когда зверей отбросило, и звенит от рывка.
	local snap = t - STOP
	party.twang = if t > TOUCH and snap < 1.1 then 1.1 * ring(t - TOUCH, 47, 7) + 1.5 * ring(snap, 52, 5) - 1.6 * hill(snap, 0.15, 0.4, 0.6, 1.05) else nil
	if h.way.fight and party.twang then
		for _, a in TUG do
			party.twang += 1.2 * ring(t - a, 58, 9)
		end
	end
	party.mid = h.rope -- верёвка в зубах
	party:setFire(false)
	local high = h.drop * (1 - ease(t / 0.22)) + n.up
	party.nod = 0 -- обычно сани в воздухе разом задирают нос; здесь плавно
	party.pitch += 0.1 * ease(high / 1.6)
	party:update(dt, way + n.hop, x, high, pace, 0, if t > STOP then "idle" else "panic")
	return way
end
-- Сцена кончилась: упряжка снова своя. heel остаётся, пока сцена спасения держит нос саней задранным.
function Halt.free(party: any)
	party.yaw, party.bank, party.twang, party.mid = 0, 0, nil, nil
	for _, p in party.pets do
		p.push, p.rig.anim.tweak = nil, nil
	end
end

-- Камера уходит склейкой за корму: что стояло там, где она встанет, убрать.
function Halt.leave(h: any)
	for _, c in if h then h.wall or {} else {} do
		c.part.Transparency = 1
	end
	local own = if h then h.way.leave else nil
	if own then
		(own :: any)(h)
	end
end

function Halt.think(h: any, t: number): Now
	local n: Now = { p = Vector3.zero, r = Vector3.zero, chest = Vector3.zero, neck = 0, head = 0, look = 0, tilt = 0, jaw = 0, ears = -0.6, gaze = 0, pitch = 0, yaw = 0, roll = 0, hop = 0, room = 0, lens = 0, free = nil, k = 0, sit = {}, squash = 0, seat = Vector3.zero, spin = 0, up = 0, team = 0 }
	h.way.think(h, t, n)
	ask(h, t, n)
	local g: any = h.way.fight -- доли: насколько волочит, садится, задирает и разворачивает тело, как водит сани
	if g and not h.calm then
		local out, back, side = fight(t)
		local m = h.m
		n.p += V3(-0.9 * g.turn * side * m, g.sit * (0.5 * out - back), g.drag * (0.7 * back - out))
		n.r += V3(g.nose * (back - out), 0.22 * g.turn * side * m, 0.16 * g.turn * side * m)
		n.hop += 0.95 * out - 0.35 * back
		n.yaw += 0.17 * g.sled * side * m
		n.roll -= 0.1 * g.sled * side * m
		n.pitch += 0.09 * back - 0.05 * out
	end
	h.now = n
	return n
end

---------------------------------------------------------------------------
-- Следы и комья: одни на всех, у мира свой цвет и своя форма
---------------------------------------------------------------------------
-- Высота дороги под точкой, что в x сбоку и z позади саней: рядом холм, дорога не плоская.
-- Высоту помнит сеткой через 4 studs: за кадр её спрашивают до ста раз.
local function post(h: any, i: number): CFrame
	local p = h.posts[i]
	if not p then
		p = Path.frame(4 * i, 0, 0)
		h.posts[i] = p
	end
	return p
end
local function floor(h: any, x: number, z: number): number
	if h.lane ~= Path.lane or h.fore ~= Path.fore then -- у гонки вдвоём своя дорожка
		h.posts, h.lane, h.fore = {}, Path.lane, Path.fore
	end
	local s = (h.d - z) / 4
	local i = math.floor(s)
	local a, b, u = post(h, i), post(h, i + 1), s - i
	local at_ = a.Position:Lerp(b.Position, u) + a.RightVector:Lerp(b.RightVector, u) * (h.x + x)
	return (at_ - h.base.Position):Dot(h.base.UpVector)
end
-- Лапа в воздухе держится за тело, а оно летит низко: подошва не опускается под дорогу. pad: полширины, носок вперёд и пятка назад от щиколотки, в единицах модели.
-- Поджатая распрямляется плавно, а не за кадр.
local function above(h: any, name: string, spot: CFrame, pad: { number }, dt: number): CFrame
	local K, ankle, low = h.K, h.rig.nodes[h.rig.index[name .. "3"]].home.Y, -(h.tuck[name] or 0) * exp(-14 * dt)
	for side = -1, 1, 2 do
		for _, z in { -pad[2], pad[3] } do
			local q = h.base:PointToObjectSpace((spot * CF(side * pad[1] * K, -ankle, z * K)).Position)
			low = min(low, q.Y - floor(h, q.X, q.Z))
		end
	end
	h.tuck[name] = -low
	return spot - h.base.UpVector * low
end
local function lay(h: any, x: number, y: number, z: number): CFrame
	return CF((h.base * CF(x, 0, z)).Position) * h.base.Rotation + V3(0, floor(h, x, z) + y + 0.14, 0) -- плиты дороги плоские, на выпуклом месте торчат
end
local function slab(h: any, color: Color3): any
	local p = Make.part(V3(1, 0.1, 1), h.base, color, Rig.root)
	p.CastShadow = false
	table.insert(h.parts, p)
	return p
end
-- Борозда: тёмное дно и светлые отвалы по краям, тянется за тем, кто пашет. x, z: где он сейчас, wide в studs.
local function rut(h: any, t: number, key: string, start: number, x: number, z: number, wide: number)
	if t < start then
		return
	end
	h.ruts = h.ruts or {}
	local r = h.ruts[key]
	if not r then
		r = { bank = slab(h, h.ground:Lerp(Color3.new(1, 1, 1), 0.3)), bed = slab(h, h.ground:Lerp(h.way.deep or Color3.new(0, 0, 0), 0.34)) }
		h.ruts[key] = r
		if h.way.glow then -- в лаве борозда светится
			r.bed.Color, r.bed.Material = h.way.glow, Enum.Material.Neon
		end
	end
	local long = max(0.1, travel(h, t) - travel(h, start))
	local mid = lay(h, x, 0, z + long / 2)
	r.bank.Size, r.bank.CFrame = V3(wide * 1.55, 0.36, long + 0.6), mid * CF(0, 0.06, 0)
	r.bed.Size, r.bed.CFrame = V3(wide, 0.37, long), mid * CF(0, 0.08, 0)
end
-- Дорога лопнула: ломаные лучи от точки, растут за 0,15 с. big: длина луча в studs.
local function crack(h: any, at_: CFrame, count: number, big: number)
	h.cracks = h.cracks or {}
	local turn = noise(#h.cracks * 3.7, h.seed) * 6
	for i = 1, count do
		local long = big * (0.7 + 0.6 * abs(noise(i * 5.1, h.seed, 3)))
		local ray = at_ * A(0, turn + i / count * 2 * pi + 0.5 * noise(i * 2.3, h.seed), 0)
		local color = h.ground:Lerp(h.way.deep or Color3.new(0, 0, 0), 0.62)
		local knee = ray * CF(0, 0, -long * 0.55) * A(0, 0.9 * noise(i * 7.7, h.seed, 9), 0)
		table.insert(h.cracks, { t = h.t, at = ray, long = long * 0.55, wide = 0.075 * big, part = slab(h, color) })
		table.insert(h.cracks, { t = h.t + 0.07, at = knee, long = long * 0.5, wide = 0.045 * big, part = slab(h, color) })
	end
end
local function grow(h: any, t: number)
	for _, c in h.cracks or {} do
		local u = clamp((t - c.t) / 0.09, 0, 1)
		if c.still then
			continue
		end
		c.still = u >= 1
		c.part.Transparency = if u > 0 then 0 else 1
		c.part.Size, c.part.CFrame = V3(c.wide, 0.1, max(0.05, c.long * u)), c.at * CF(0, 0.05, -c.long * u / 2)
	end
end
-- Кусок дороги в полёте. make(i, a, b, c): откуда, с какой скоростью, какой; a, b, c от -0,5 до 0,5.
local CLODS = 40
-- Глыба: гранёная, как осколки в этой игре. Из чего дорога мира, задаёт way.grain: { форма, пропорции, цвет, светится }.
local function chunk(h: any, i: number): (any, any)
	local grain = h.way.grain[i % #h.way.grain + 1]
	local round = grain[1] == "Block" or grain[1] == "Ball" or grain[1] == "Cylinder"
	local part: any = Instance.new(if round then "Part" else grain[1] .. "Part")
	if round then
		part.Shape = (Enum.PartType :: any)[grain[1]]
	end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = if grain[4] then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color, part.CFrame, part.Parent = Color3.fromHex(grain[3]), h.base, Rig.root
	table.insert(h.parts, part)
	return part, grain[2]
end
-- Отвал: за пашущей лапой по краям борозды встают вывернутые глыбы и так и остаются. reach: до края борозды, big: рост глыбы.
local function berm(h: any, t: number, key: string, start: number, x: number, z: number, reach: number, big: number)
	h.berms = h.berms or {}
	local b = h.berms[key] or { n = 0, next = 0, list = {} }
	h.berms[key] = b
	local gone = if t > start then travel(h, t) - travel(h, start) else -1
	while gone >= b.next and b.n < 8 and t < STOP + 0.1 do
		b.n += 1
		local i = b.n
		local side = if reach < 0 then -1 else 1
		local size = big * (0.7 + 0.7 * abs(noise(i * 3.3, h.seed, #key)) + 0.35 * (i % 2))
		local part, form = chunk(h, i)
		table.insert(b.list, { part = part, t = t, size = form * V3(1, 1.3, 1) * size, at = lay(h, x + reach + side * 0.35 * size, 0.12 * size, z - 0.6) * A(0.5 * noise(i * 2.1, h.seed), noise(i * 5.7, 3) * 1.4, -side * (0.6 + 0.5 * noise(i * 1.3, h.seed, 6))) })
		b.next += 0.62 * size
	end
	for _, c in b.list do
		local u = clamp((t - c.t) / 0.16, 0, 1)
		if c.still then
			continue
		end
		c.still = u >= 1
		c.part.Size, c.part.CFrame = c.size * max(0.05, 1 - (1 - u) ^ 2 * (1 - 1.8 * u)), c.at -- вылезла с перелётом
	end
end
local function throw(h: any, t: number, from: Vector3, v: Vector3, size: number)
	h.clods = h.clods or {}
	local clod: any
	for _, c in h.clods do
		clod = if c.dead then c else clod
	end
	if not clod then
		if #h.clods >= (if h.way.bare then 18 else CLODS) then
			return
		end
		clod = {}
		clod.part, clod.form = chunk(h, #h.clods)
		table.insert(h.clods, clod)
	end
	clod.dead, clod.t, clod.from, clod.v, clod.size, clod.floor = false, t, from, v, size, lay(h, 0, 0, 20).Y - 0.4 * size
end
local function spray(h: any, t: number, was: number, rate: number, make: (number, number, number, number) -> (Vector3, Vector3, number))
	h.due = (h.due or 0) + (t - max(was, 0)) * rate
	while h.due >= 1 do
		h.due -= 1
		h.count = (h.count or 0) + 1
		local i = h.count
		throw(h, t, make(i, noise(i * 3.7, h.seed), noise(i * 5.3, h.seed, 4), noise(i * 7.9, 8, h.seed)))
	end
end
-- Кусок между камерой и санями тает: у самого кадра он голая грань во весь экран.
local function fade(h: any, p: Vector3): number
	if not h.lens then
		return 1
	end
	local way = h.sled.Position - h.lens
	return clamp(((p - h.lens):Dot(way.Unit) / way.Magnitude - 0.62) / 0.26, 0.02, 1)
end
local function soar(h: any, t: number)
	for _, c in h.clods or {} do
		if not c.dead then
			local q = t - c.t
			local p = c.from + c.v * q - V3(0, 45 * q * q, 0)
			c.dead = q > 0.05 and p.Y < c.floor
			if c.dead or not c.seen then
				c.part.Transparency = if c.dead then 1 else 0
				c.seen = not c.dead
			end
			local big = c.size * min(1, 0.4 + q * 8) * fade(h, p)
			if abs(big - (c.big or 0)) > 0.03 * big then -- размер дороже всего: только когда заметно
				c.big = big
				c.part.Size = c.form * big
			end
			c.part.CFrame = CF(p) * A(q * 7 + c.size, q * 4, c.size)
		end
	end
end
-- Сани пашут боком: борозды за полозьями, отвалы вдоль них, перед носом растёт вал и остаётся лежать.
local function plough(h: any, t: number, was: number)
	local X, Z = h.size.X, h.size.Z
	local grow_ = clamp((t - TOUCH) / DRAG, 0, 1)
	local go = share(h, t) / (h.low or 1)
	if was < STOP + 0.1 then
		for side = -1, 1, 2 do
			rut(h, t, "runner" .. side, TOUCH + 0.04, side * X * 0.36, Z * 0.3, 2.3)
		end
	end
	h.wall = h.wall or {}
	local out, back = fight(t)
	for i = 1, if was > STOP + 0.3 or h.way.bare then 0 else 15 do -- вал лёг и лежит
		local c = h.wall[i]
		if not c then
			local part = slab(h, h.ground:Lerp(if i % 3 == 0 then h.way.deep or h.ground else Color3.new(1, 1, 1), if i % 3 == 0 then 0.22 else 0.25 + 0.12 * (i % 2)))
			part.CastShadow = true
			local a, b = noise(i * 3.3, h.seed, 1), noise(i * 5.1, h.seed, 8)
			c = { part = part, x = ((i - 1) % 8 - 3.5) / 3.5 + 0.12 * a, row = if i > 8 then 1 else 0, big = 1.5 + 1.1 * abs(a) + 0.5 * b, turn = V3(1.6 * a, 5 * b, 1.4 * (a - b)) }
			h.wall[i] = c
		end
		-- Дугой перед носом: посередине дальше, краями обнимает полозья.
		local u = clamp(grow_ * 1.5 - 0.25 * c.row - 0.1 * abs(c.x), 0, 1)
		local shove = 0.5 * back + 0.25 * out
		local size = c.big * u * (1 + 0.25 * back)
		local x, z = c.x * (X * 0.5 + 1.6), -Z / 2 - 1.2 + 3.4 * c.x * c.x + 1.3 * c.row - 0.6 * shove
		local p = h.sled * V3(x, 0, z)
		local q = h.base:PointToObjectSpace(p)
		if (u > 0.02) ~= c.seen then
			c.seen = u > 0.02
			c.part.Transparency = if c.seen then 0 else 1
		end
		if u <= 0.02 then
			continue
		end
		if abs(size - (c.was or 0)) > 0.03 * size then
			c.was = size
			c.part.Size = V3(1.25, 0.95, 1.1) * max(0.05, size)
		end
		c.part.CFrame = lay(h, q.X, size * (0.22 + 0.4 * c.row) + 0.35 * abs(sin(t * 34 + i * 2)) * go * u, q.Z) * A(c.turn.X + 3 * go * sin(t * 9 + i) * 0.12, c.turn.Y, c.turn.Z)
	end
	for i, a in TUG do
		if was < a + 0.06 and t >= a + 0.06 then -- осадил
			Fx.shake(2.2 + 0.4 * i)
			Sound.play("creak", 0.95 - 0.08 * i)
			for side = -1, 1, 2 do
				Fx.burst(h.sled * CF(side * X * 0.45, 0.6, -Z * 0.3) * A(0, 0, -0.9 * side), 7, { color = h.ground:Lerp(Color3.new(1, 1, 1), 0.35), color2 = h.ground, size = 3, life = 0.45, speed = 40, spread = 28, smoke = true, gravity = 60 })
				for k = 1, 2 do
					local r = noise(i * 3.1 + k, h.seed, side)
					throw(h, t, (h.sled * CF(side * X * 0.45, 0.8, -Z * 0.3)).Position, h.base:VectorToWorldSpace(V3(side * (26 + 20 * r), 26 + 16 * k, -24)), 0.8 + 0.6 * abs(r))
				end
			end
		end
	end
	if was < STOP and t >= STOP then
		Fx.burst(h.sled * CF(0, 0.6, -Z / 2 - 1), 12, { color = h.ground:Lerp(Color3.new(1, 1, 1), 0.4), color2 = h.ground, size = 4.5, life = 0.6, speed = 34, spread = 70, smoke = true, gravity = 20 })
	end
end

---------------------------------------------------------------------------
-- Гибкое: щупальца, шеи, хвосты. Звенья ставятся точно в точки мира, Beast зовёт это сам, когда тело уже на месте (anim.shape)
---------------------------------------------------------------------------
local function between(a: Vector3, b: Vector3): CFrame -- кратчайший поворот от a к b
	local axis, d = a:Cross(b), clamp(a:Dot(b), -1, 1)
	return if axis.Magnitude < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(axis.Unit, math.acos(d))
end
local function euler(r: Vector3?): CFrame
	return if r then CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z) else CFrame.identity
end
type Bend = { p: Vector3, pole: Vector3, tip: Vector3, face: Vector3, w: number?, low: number?, hold: number?, crest: Vector3?, grip: any? } -- crest: куда темя у головы на конце шеи; low: ниже этой высоты локоть не опускается; где третий сустав, куда выгнут локоть, куда глядит кончик, куда присоски
-- names: три звена. home: лицо каждого звена в покое, last: конец последнего звена, единицы модели.
local function chain(h: any, pose: any, body: CFrame, names: { string }, home: { Vector3 }, last: Vector3, want: (Vector3) -> Bend): Vector3
	local rig, K = h.rig, h.K
	local nodes, index = rig.nodes, rig.index
	local a, two, three = nodes[index[names[1]]], nodes[index[names[2]]].home, nodes[index[names[3]]].home
	-- Где держится корень: поза предков уже стоит.
	local up = CFrame.identity
	do
		local i, list = a.parent, {}
		while i do
			table.insert(list, nodes[i])
			i = nodes[i].parent
		end
		for k = #list, 1, -1 do
			local r = pose[list[k].name] or Vector3.zero
			up *= CF(list[k].offset.Position) * CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z)
		end
		up = body * up * CF(a.offset.Position)
	end
	local root, v1, v2 = up.Position, two - a.home, three - two
	local b = want(root)
	local l1, l2 = v1.Magnitude, v2.Magnitude
	local d = b.p - root
	local dist, way = clamp(d.Magnitude, abs(l1 - l2) + 0.12 * (l1 + l2), 0.985 * (l1 + l2)), d.Unit
	local pole = b.pole - way * b.pole:Dot(way)
	pole = if pole.Magnitude < 1e-3 then Vector3.yAxis else pole.Unit
	local c = clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
	local bow = l1 * math.sqrt(1 - c * c)
	local low, up1 = b.low, Vector3.yAxis - way * way.Y
	if low and bow > 1e-3 and up1.Magnitude > 1e-3 then
		up1 = up1.Unit
		local least = clamp((low - root.Y - way.Y * l1 * c) / (bow * up1.Y), -1, 1)
		if pole:Dot(up1) < least then
			local flat = pole - up1 * pole:Dot(up1)
			flat = if flat.Magnitude < 1e-3 then way:Cross(up1) else flat.Unit
			pole = up1 * least + flat * math.sqrt(1 - least * least)
		end
	end
	local knee = way * (l1 * c) + pole * bow
	local tip = last * K - three
	local turn, w = up.Rotation, b.w or 1
	for i, seg in { { knee, v1 }, { way * dist - knee, v2 }, { b.tip, tip } } do
		-- Звено поворачивается к новому направлению кратчайшим путём от того, как стояло кадр назад: так оно не перекручивается. Лишнюю закрутку понемногу отпускает.
		local own = seg[2].Unit
		local dir, w = seg[1].Unit, if i == 3 then w ^ 1.5 else w -- кончик отстаёт
		local rest = euler(h.first[names[i]])
		if w < 1 then -- из бега в сцену
			local from = turn * rest * own
			local axis, angle = between(from, dir):ToAxisAngle()
			dir = CFrame.fromAxisAngle(axis, angle * w) * from
		end
		local last_ = turn * (h.bent[names[i]] or rest)
		local all = between(last_ * own, dir) * last_
		local calm = between(turn * own, dir) * turn
		local mine, to = all * home[i], calm * home[i]
		local soft = 1 - exp(-5 * h.dt)
		if i == 2 and (b.hold or 1) > 0 then
			to, soft = b.face, 1 - exp(-(b.hold or 1) * 24 * h.dt) -- прижался присосками
		elseif i == 3 and b.crest then
			to, soft = b.crest, 1 - exp(-16 * h.dt)
		end
		mine, to = mine - dir * mine:Dot(dir), to - dir * to:Dot(dir)
		if mine.Magnitude > 1e-3 and to.Magnitude > 1e-3 then
			all = CFrame.fromAxisAngle(dir, math.atan2(dir:Dot(mine:Cross(to)), mine:Dot(to)) * soft) * all
		end
		local r = turn:Inverse() * all
		local old = h.bent[names[i]] or rest
		do -- сустав быстрее не поворачивается: отстаёт и догоняет
			local step: any = (old :: any):Inverse() * r
			local axis: Vector3, angle: number = step:ToAxisAngle()
			r = old * CFrame.fromAxisAngle(axis, min(abs(angle), max(if b.grip then 0.55 else 0, (if i == 3 or (b.hold or 1) < 1 then 15 else 16) * h.dt)) * math.sign(angle))
		end
		h.bend[names[i]] = r
		local x, y, z = r:ToEulerAnglesYXZ()
		pose[names[i]] = V3(x, y, z)
		turn *= r
	end
	return root + way * dist
end
-- Кончик догоняет с хлестом: пружина на направлении, шаг мелкий, чтобы на 24 и 60 кадрах было одинаково.
local function whip(h: any, key: string, want: Vector3, dt: number, rate: number, calm: number): Vector3
	h.whips = h.whips or {}
	local s = h.whips[key] or { x = want, v = Vector3.zero }
	h.whips[key] = s
	for _ = 1, 4 do
		s.v += ((want - s.x) * rate * rate - s.v * 2 * calm * rate) * dt / 4
		s.x += s.v * dt / 4
	end
	return if s.x.Magnitude > 0.1 then s.x else want
end
---------------------------------------------------------------------------
-- Хранитель
---------------------------------------------------------------------------
-- d: где сани. Возвращает место, на котором стоит: с него начинаются прыжок друга и удар Бо.
function Halt.hold(h: any, dt: number, t: number, d: number, x: number, party: any): CFrame
	local rig, K = h.rig, h.K
	local kit: any = h.way
	h.calm = t == Halt.CALM -- сцена спасения: стоит и держит, без своих затей
	h.live = if h.calm then h.live + dt else t
	local sled = party.frame
	h.size, h.sled = party.sled.size, sled
	h.wrist = 8.6 / K
	h.edge = EDGE[party.sled.id] or { h.size.Z / 2, 6 }
	h.slim = max(0, 6.8 - h.edge[1] + (if h.seat then h.seat.Z else 0.5)) -- насколько от седока до задка теснее, чем на обычных санях
	h.rail = {}
	for side = -1, 1, 2 do -- ладони сжимают задок с боков
		h.rail[side] = CF(side * (SPREAD[party.sled.id] or 7.2), 4.54, 8.6) * A(0, 0, -1.5 * side)
	end
	local n = if h.now and h.t == t and not h.calm then h.now else h:think(t)
	h.t = t
	if h.pelvis then -- прыжок начинается там, где бежал: часто сбоку и отстав
		h.off, h.start = h.pelvis - n.p, h.pelvis * K
		h.pelvis = nil
	end
	n.p += (h.off or Vector3.zero) * (1 - ease(t / 0.42))
	local base = Path.frame(d, x, 0)
	local home = CF(0, -0.2, kit.back and h.size.Z / 2 + kit.back * K or (h.wrist + 7.25) * K) -- здесь стоит и прежняя хватка
	local stand = base * (if h.from then h.from:Lerp(home, ease(t / STOP)) else home)
	h.base, h.d, h.x = base, d, x
	local anim, height = rig.anim :: any, rig.height
	local pelvis = rig.nodes[rig.index.Body].home
	local own = anim.tweak
	local turn = A(n.r.X, n.r.Y, n.r.Z)
	local bend = CFrame.fromEulerAnglesYXZ(n.chest.X, n.chest.Y, n.chest.Z)
	-- Руки не хватает: сани тянут всё тело за собой, а не ладонь съезжает с борта.
	local grab = clamp((t - TOUCH + 0.12) / 0.19, 0, 1)
	h.pull = h.pull or { [-1] = 0, [1] = 0 }
	h.miss = h.miss or { [-1] = Vector3.zero, [1] = Vector3.zero } -- насколько настоящее плечо не там, где его ждал счёт
	local arm: { [number]: Vector3 } = {}
	local function shoulder(side: number): Vector3
		local chest = rig.nodes[rig.index.Chest].home
		return base * CF(n.p * K) * turn * CF(chest - pelvis) * bend * (rig.nodes[rig.index[if side < 0 then "ArmL1" else "ArmR1"]].home - chest)
	end
	if grab > 0 and kit.arms then
		local near = 11.4 - 0.95 * hill(t, TOUCH, 0.53, 0.78, 0.98) -- рывок сильнее всего
		local function home(name: string): Vector3
			return rig.nodes[rig.index[name]].home
		end
		local feet = if t > STOP + 0.4 then kit.legs(h, t, n, base) else {}
		for _ = 1, 10 do
			for side = -1, 1, 2 do
				if side == -h.m or n.k < 0.02 then
					local gap = (sled * h.rail[side]).Position - shoulder(side) - base:VectorToWorldSpace(h.miss[side])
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
	if kit.arms then
		arm = { [-1] = shoulder(-1), [1] = shoulder(1) }
	end
	if kit.limbs then -- лапы держат сани: тело идёт за ними, а не лапа отрывается
		for _ = 1, 16 do
			local before = n.p
			local _, held = (kit.limbs :: any)(h, t, n, base * CF(n.p * K) * turn)
			local bites: any, slack: any = {}, {} -- slack: зубы ещё в пути, тело подтягивается постепенно
			if kit.teeth then
				bites, slack = (kit.teeth :: any)(h, t, n)
			end
			for name, spot in bites do
				held[name] = spot
			end
			for name, spot: any in held :: any do
				local list = rig.nodes
				local way: any = (kit.spine or {})[name] or { name .. "1", name .. "2", name .. "3" } -- укусившая шея держит так же, как лапа
				local a, b, c = list[rig.index[way[1]]].home, list[rig.index[way[2]]].home, list[rig.index[way[3]]].home
				local up = list[rig.index[way[1]]].parent
				local root = if list[up].name == "Chest" then CF(list[up].home - pelvis) * bend * (a - list[up].home) else a - pelvis
				local gap = spot.Position - base * CF(n.p * K) * turn * root
				n.p += base:VectorToObjectSpace(gap.Unit) * max(0, gap.Magnitude - 0.965 * ((b - a).Magnitude + (c - b).Magnitude) - ((slack or {})[name] or 0)) / K * 0.7
				n.p = V3(n.p.X, max(n.p.Y, kit.low or -99), n.p.Z) -- брюхо не в дороге: тянется вперёд, а не вниз
			end
			if (n.p - before).Magnitude < 0.012 then
				break -- все достают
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
	local chest = if rig.index.Chest then body * CF(rig.nodes[rig.index.Chest].home - pelvis) * bend else body
	if kit.arms then
		local arms, legs = (kit.arms :: any)(h, t, n, chest), kit.legs(h, t, n, body)
		local up = base.UpVector * 4 * ease((t - TOUCH + 0.26) / 0.3)
		anim.clasp = {
			[-1] = { at = arms[1], k = 1, fist = 0, free = true, firm = true, up = up }, [1] = { at = arms[2], k = 1, fist = 0, free = true, firm = true, up = up },
			LegL = { at = legs[1], k = 1, fist = 0, free = true, firm = true }, LegR = { at = legs[2], k = 1, fist = 0, free = true, firm = true },
		}
		if h.two and rig.index.Beard then -- борода прижата к груди: под ней сидит друг
			anim.shape = function(pose: any)
				pose.Beard = (pose.Beard or Vector3.zero) - V3(0.4 * grab, 0, 0)
			end
		end
		-- На приземлении под бородой дорога, на рывках под накидкой. Не через shape: она меняет весь счёт тела, и на границе оно дёргалось.
		local hem = { -(if h.two then 0.7 else 0.45) * hill(t, 0.6, 0.78, 1.3, 1.7), 0, 0 }
		anim.extra = { Beard = { -0.8 * hill(t, 0.3, 0.42, 0.53, 0.62), 0, 0 }, CapeL = hem, CapeR = hem }
	else
		anim.clasp, h.tuck = {}, h.tuck or {}
		local limbs: { [any]: CFrame }, held: { [any]: CFrame } = {}, {}
		if kit.limbs then
			limbs, held = (kit.limbs :: any)(h, t, n, body)
		end
		for name, spot in limbs do
			if held[name] then
				h.tuck[name] = false -- встала: дальше высоту держит сама сцена
			elseif kit.pad and h.tuck[name] ~= false then
				spot = above(h, name, spot, kit.pad, dt)
			end
			anim.clasp[name] = { at = spot, k = 1, fist = 0, free = true, firm = true }
		end
		h.first = h.first or table.clone(anim.b.pose) -- как был согнут на бегу
		h.dt, h.touch = dt, {}
		h.bent, h.bend = h.bend or {}, {}
		anim.shape = function(pose: any, at_: CFrame, pass: number)
			kit.shape(h, t, n, pose, at_, if pass == 1 then dt else 0)
		end
	end
	anim.strike, anim.hit, anim.L, anim.R, anim.pin, anim.crouch = true, 0, 0, 0, nil, 0
	anim.tau, anim.up, anim.vault, anim.floor, anim.fall, anim.climb = nil, 0, false, 0, false, 0
	anim.road, anim.sunk, anim.next, anim.ease = x, 0.2, anim.t + 1, max(13 + 22 * hill(t, TOUCH - 0.06, TOUCH + 0.04, STOP, STOP + 0.4), (kit.quick or 0) * ease((t - 0.05) / 0.1) * (1 - ease((t - STOP) / 0.4))) -- пока тянет, тело не отстаёт от ладоней
	anim.gaze = if n.gaze > 0 then { at = (sled * CF(h.eye or V3(0, 7, -1))).Position:Lerp(h.lens or base.Position, if h.lens then n.lens else 0), k = n.gaze } else nil
	local plain = anim.plain
	anim.plain = nil -- сцена спасения выключает лапы погони, а руки держат сани ими
	Animator.step(rig, dt, stand, "pin", 0)
	anim.plain, anim.shape = plain, nil
	-- Тело всё же отстало, и рука не дотянулась: дальше держит его ближе. Плавно, иначе плечи дрожат через кадр.
	for side = -1, if kit.arms then 1 else -2, 2 do
		local held = grab > 0.6 and (side == -h.m or n.k < 0.02)
		local real = rig:node(if side < 0 then "ArmL1" else "ArmR1").Position
		h.miss[side] = h.miss[side]:Lerp(if grab > 0 then base:VectorToObjectSpace(real - arm[side]) else Vector3.zero, 1 - exp(-dt * 40))
		local far = ((sled * h.rail[side]).Position - real).Magnitude / K
		h.pull[side] = clamp(h.pull[side] + (if held then far - 11.9 else -1) * (1 - exp(-dt * 9)), 0, 1.6)
	end
	for _, c in h.touch or {} do -- касание меряется, когда тело уже стоит
		if c.bone then
			c.got = (rig:node(c.bone) * (c.off or CFrame.identity)).Position
			if c.road then
				local q = base:PointToObjectSpace(c.got)
				c.at = lay(h, q.X, 0, q.Z).Position
			end
		end
	end
	-- Дальше хранителя может вести другая сцена: ничего своего на нём не оставляет.
	anim.strike, anim.clasp, anim.ease, anim.tweak, anim.extra = nil, nil, nil, own, nil
	if h.v and h.was < t then
		if kit.fight then
			plough(h, t, h.was)
		end
		kit.fx(h, t, h.was, n)
	end
	h.was = t
	return stand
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
	local u = Halt.talk(h)
	if u then
		-- Почувствовал взгляд, повернулся к каюру, рука к груди: «я?», глянул на морду, сглотнул.
		local m = h.m
		local me = hill(u, 0.34, 0.5, 0.78, 0.92)
		local face = ease((u - 0.14) / 0.24) * (1 - ease((u - 0.88) / 0.18))
		return { hip = { 1.7, 1.55 }, knee = { 1.7, 1.55 }, arm = { 0.95, 0.9 + 0.3 * me }, folds = { 1.1, 0.7 + 1.35 * me }, wide = { 0.1, 0.15 - 0.45 * me }, lean = 0.12 - 0.2 * me, neck = 0.05 + 0.2 * (1 - face), turn = 1.2 * m * face, twist = 1.2 * m * face }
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
local EYE = { { 0, 32, 7, 5 }, { 0.2, 37, 7, 5 }, { TOUCH, 37, 7.6, 3 }, { 0.72, 33, 8.5, 6 }, { 0.98, 30, 9, 9 }, { STOP - 0.03, 25.5, 9.8, 12 }, { STOP + 0.35, 22, 12, 15 }, { STOP + 1, 19, 16, 19 } } -- вбок, вверх, вперёд от саней
local AIM = { { 0, 0, 13, -10 }, { 0.2, 0, 17, -13 }, { 0.38, 0, 17, -14 }, { 0.6, 0, 12.5, -10 }, { 0.98, 0, 13, -5 }, { STOP - 0.03, 0, 12.8, -5 }, { STOP + 0.35, 0, 13.6, -6 }, { STOP + 1, 0, 14, -5 } }
local WIDE = { { 0, 38 }, { 0.2, 51 }, { 0.38, 53 }, { 0.6, 42 }, { 0.98, 42 }, { STOP - 0.03, 40 }, { STOP + 0.35, 38 }, { STOP + 1, 34 } } -- полуширина кадра у цели
-- Друг уронил ношу (Halt.prize: место и радиус). Оператор держит в кадре и её, и сани, и морду: доворачивает ровно на столько, на сколько
-- не хватает, а если всё сразу не влезает, отходит. Доворот и отход идут пружиной без перелёта, на любой частоте кадров одинаково.
local RIM = 0.07 -- поле по краям кадра
local function follow(h: any, t: number, x: number, go: number, pos: any, look: any, open: number, aspect: number): (any, any)
	local eye, to = V3(pos.x - x, pos.y, go - pos.d), V3(look.x - x, look.y, go - look.d) -- от саней, вперёд это минус Z
	local size, spot = h.size, h.base:PointToObjectSpace(h.prize.at)
	local keep: { { any } } = { { spot, 1.6 * h.prize.r } }
	for i = 0, 7 do
		table.insert(keep, { V3((i % 2 - 0.5) * size.X, (i // 2 % 2) * size.Y, (i // 4 - 0.5) * size.Z), 0 })
	end
	if h.rig.index.Head then
		table.insert(keep, { h.base:PointToObjectSpace(h.rig:node("Head").Position), 2.7 * h.K })
	end
	local side: number, rise: number, back: number = 0, 0, 1
	for _ = 1, 3 do
		local from = to + (eye - to) * back
		local ahead = (to - from).Unit
		local right = ahead:Cross(Vector3.yAxis).Unit
		local up = right:Cross(ahead)
		local x0: number, x1: number, y0: number, y1: number = 9, -9, 9, -9
		for _, k in keep do
			local p = (k[1] :: Vector3) - from
			local deep = max(p:Dot(ahead), 1)
			local a, b, r = math.atan(p:Dot(right) / deep), math.atan(p:Dot(up) / deep), math.atan((k[2] :: any) / deep)
			x0, x1, y0, y1 = min(x0, a - r) :: number, max(x1, a + r) :: number, min(y0, b - r) :: number, max(y1, b + r) :: number
		end
		local high, long = math.atan(open * (1 - 2 * RIM)), math.atan(open * aspect * (1 - 2 * RIM))
		back = clamp(back * max(1, (y1 - y0) / 2 / high, (x1 - x0) / 2 / long), 1, 1.5)
		side = if x1 - x0 > 2 * long then (x0 + x1) / 2 else max(x1 - long, min(0, x0 + long))
		rise = if y1 - y0 > 2 * high then (y0 + y1) / 2 else max(y1 - high, min(0, y0 + high))
	end
	local want, now = V3(math.tan(side), math.tan(rise), back), h.pan
	if not now then
		now = { p = V3(0, 0, 1), v = Vector3.zero, t = t }
		h.pan = now
	end
	local dt = max(0, t - now.t)
	local gap, fade = now.p - want, exp(-13 * dt)
	local push = (now.v + 13 * gap) * dt
	now.p, now.v, now.t = want + (gap + push) * fade, (now.v - 13 * push) * fade, t
	local from = to + (eye - to) * now.p.Z
	local ahead = to - from
	local right = ahead:Cross(Vector3.yAxis).Unit
	to += (right * now.p.X + right:Cross(ahead).Unit * now.p.Y) * ahead.Magnitude
	return { d = go - from.Z, x = x + from.X, y = max(from.Y, 2) }, { d = go - to.Z, x = x + to.X, y = to.Y }
end
function Halt.camera(h: any, t: number, x: number): (any, any, number)
	local m, big = h.m, h.way.zoom or h.K / 1.894
	local e, a = v3(h.way.eye or EYE, t), v3(h.way.aim or AIM, t)
	local push = 1 - 0.08 * ease((t - STOP - 0.9) / 7)
	local room = 1 + (if h.now then h.now.room else 0)
	a = V3(a.X, a.Y * (0.35 + 0.65 * room), a.Z)
	-- Хранитель бежал с той же стороны: камера ждёт впереди, чтобы он прыгнул на неё, а не сквозь.
	local near = clamp((if h.off then h.off.X * h.K * m else 0) / 20, 0, 1) * (1 - ease((t - 0.1) / 0.5))
	-- Крупная упряжка закрыла бы сани: камера остаётся сбоку.
	local crowd = clamp(((h.crowd or 0) - 9) / 8, 0, 1) * ease((t - STOP) / 0.7)
	e += V3(-4, 1, 24) * near + V3(8, 1, -17) * crowd
	a += V3(0, 0, 6) * near
	-- Живая рука: мелко и без повторов.
	local hand = V3(noise(t * 0.5, h.seed), noise(t * 0.43, h.seed, 7), noise(t * 0.37, 3, h.seed)) * 0.9
	local go = if h.v then travel(h, t) else 0
	-- Сани схвачены и сани встали: камеру толкает, как всё вокруг.
	local kick = 0.5 * ring(t - TOUCH, 34, 9) + 1.1 * ring(t - STOP, 31, 6.5)
	local pos = { d = go + e.Z * push + hand.Z, x = x + m * e.X * push * (0.5 + 0.5 * room) + hand.X, y = e.Y + hand.Y * 0.6 + kick }
	local look = { d = go + a.Z * big + 0.4 * hand.X, x = x, y = a.Y * big + 0.3 * hand.Z + 1.3 * kick }
	h.lens = if h.base then (h.base * CF(pos.x - x, pos.y, go - pos.d)).Position else nil
	local far = V3(pos.x - look.x, pos.y - look.y, pos.d - look.d).Magnitude
	local view = Env.view()
	local wide = at(h.way.wide or WIDE, t) * big * push * room
	local fov = clamp(math.deg(2 * math.atan(wide / far / clamp(view.X / max(1, view.Y), 1, 1.8))), 42, 84)
	if h.prize and h.base and h.size then
		pos, look = follow(h, t, x, go, pos, look, math.tan(math.rad(fov) / 2), view.X / max(1, view.Y))
	end
	return pos, look, fov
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
		{ 0, 0, 0, 0 }, { 0.14, -0.1, 0.08, 0.05 }, { 0.25, -0.02, 0.05, 0 }, { 0.36, -0.12, -0.12, -0.06 }, { TOUCH, -0.21, -0.1, -0.08 }, { 0.58, -0.2, -0.16, 0.03 }, { 0.74, -0.14, -0.2, 0.02 },
		{ 0.88, 0.02, -0.1, -0.1 }, { 1.02, 0.2, 0.06, 0.05 }, { 1.17, 0.1, 0.12, 0.1 }, { STOP, 0.25, 0, 0 }, { STOP + 0.13, 0.27, 0, 0 }, { STOP + 0.34, 0.17, -0.06, -0.04 }, { STOP + 0.52, 0.15, -0.02, 0 }, { STOP + 0.76, -0.14, 0.04, 0.02 }, { STOP + 1, -0.08, 0.02, 0 },
	}
	-- Грудь: догоняет таз.
	local C = {
		{ 0, 0, 0, 0 }, { 0.16, -0.08, 0.14, 0 }, { 0.3, 0.12, 0.1, 0 }, { 0.42, -0.04, -0.2, 0 }, { 0.52, -0.16, -0.12, 0 }, { 0.7, 0.04, -0.16, 0 }, { 0.82, 0.06, -0.14, 0 }, { 0.95, 0.02, -0.12, 0 }, { 1.08, 0.12, 0.1, 0 }, { 1.24, 0.02, 0.14, 0 },
		{ STOP + 0.06, 0.12, 0, 0 }, { STOP + 0.38, 0.1, -0.08, 0 }, { STOP + 0.58, 0.14, 0, 0 }, { STOP + 0.82, -0.08, 0.05, 0 }, { STOP + 1.08, -0.02, 0, 0 },
	}
	-- Шея, голова, пасть.
	local F = {
		{ 0, 0.05, 0.1, -0.3 }, { 0.14, 0.4, 0.1, -0.1 }, { 0.28, 0.15, 0.2, -0.75 }, { 0.42, 0.3, 0.25, -0.95 }, { 0.53, 0.6, 0.08, -0.5 }, { 0.64, 0.3, -0.08, -0.15 }, { 0.8, 0.3, 0, -0.4 }, { 0.95, 0.24, 0, -0.08 }, { 1.1, 0.2, 0.12, -0.3 },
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
			local cry = hill(q, 0.44, 0.7, 1.15, 1.42)
			local sweep = at({ { 0.44, 0 }, { 0.7, 0.24 }, { 0.95, -0.26 }, { 1.2, 0.1 }, { 1.45, 0 } }, q)
			local smug = hill(q, 1.4, 1.65, 1.9, 2.2)
			n.jaw -= 0.85 * cry
			n.head += (0.04 + 0.03 * sin(q * 58)) * cry + 0.14 * smug -- наорался, задрал нос
			n.neck += 0.02 * sin(q * 47) * cry
			n.look += 0.7 * sweep
			n.lens = 0.75 * cry -- глаза и пасть видны зрителю
			n.p += V3(2.2 * sweep, -0.8 * cry, -0.4 * cry)
			n.r += V3(0.02 * sin(q * 51) * cry, 0.3 * sweep, -0.25 * sweep)
			n.pitch -= (0.07 + 0.012 * sin(q * 60)) * cry
			n.roll += 0.1 * sweep
			n.yaw += 0.12 * sweep
			n.gaze += 0.35 * cry
			if cry > 0.2 then
				-- Сдувает: лёг на передок, руки и голова треплются.
				n.sit = { lean = -0.55 + 0.05 * sin(q * 43), arm = 2.5 + 0.3 * sin(q * 37), fold = 0.35, splay = 0.6 + 0.15 * sin(q * 41), neck = 0.4, turn = -0.7 * h.m, twist = -0.2 * h.m, hip = 0.9, knee = 0.7 + 0.3 * sin(q * 33) }
				n.seat += V3(0.2, 0.5, 1.4) * cry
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
			n.p += V3((if h.two then 0.8 else 0.2) * h.m, if h.two then 0.35 else -0.2 * (1 - high), 0.3) * see
			n.chest += V3(0.04 + 0.06 * high, 0, 0) * see
			n.r += V3(if h.two then 0.17 else 0.03, 0, 0) * see -- друг сидит под самой бородой
			n.neck += (if h.two then 0 else 0.1) * see
			n.tilt += 0.34 * h.m * see
			n.look += 0.12 * h.m * see
			if on > 0.2 then
				n.sit = { lean = 0.1 + 0.35 * w, arm = 2.2 + 0.4 * w, fold = 0.3, splay = 0.8, neck = -0.2, tip = 0.5 * w, turn = 0.4 * w, hip = 0.8, knee = 0.8 + 0.4 * w } -- болтает, как монету
				n.seat += V3(0.5 * w, 0.5 + 0.9 * abs(w), 0)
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
				n.sit = { lean = 0.3 - 0.2 * turn, arm = 1.7, fold = 1, neck = -0.1 + 0.2 * turn, turn = -1.3 * h.m * turn, twist = -0.4 * h.m * turn, hip = 0.8, knee = 1.3 }
				n.spin *= turn
			elseif boo > 0.02 then
				n.sit = { lean = -0.1, arm = 2.8, fold = 0.1, splay = 0.8, neck = 0.3, hip = 0.6 + 0.4 * sin(q * 38), knee = 0.7, turn = -0.6 * h.m }
				n.seat += V3(0.3, 2.9, 0.6) * boo -- подскочил выше бортов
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
		grain = { { "Wedge", V3(0.9, 1, 1.25), "FFFFFF" }, { "CornerWedge", V3(1.1, 1.2, 1.1), "EAF6FF" }, { "Wedge", V3(0.8, 0.9, 1.1), "B9DCF7" }, { "CornerWedge", V3(1, 0.9, 1.2), "FFFFFF" }, { "Wedge", V3(0.45, 1.5, 0.9), "8FD0FF" } },
		deep = Color3.fromHex("2F5F9E"),
		takes = #TAKE,
		fight = { drag = 0.75, sit = 0.4, nose = 0.1, turn = 0.6, sled = 0.6 },
		-- Грива на вдохе уходит вверх: в эти мгновения кадр шире.
		aim = { { 0, 0, 13, -10 }, { 0.2, 0, 17, -13 }, { 0.38, 0, 17, -14 }, { 0.6, 0, 13.5, -10 }, { 0.94, 0, 15.5, -6 }, { STOP - 0.03, 0, 15, -5 }, { STOP + 0.3, 0, 16.5, -6 }, { STOP + 1, 0, 15, -5 } },
		wide = { { 0, 38 }, { 0.2, 51 }, { 0.38, 53 }, { 0.6, 44 }, { 0.92, 49 }, { STOP - 0.03, 44 }, { STOP + 0.3, 43 }, { STOP + 1, 36 } },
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
			local eye = hill(t, 0.57, 0.67, 0.84, 1) -- на первом рывке скалится в камеру
			n.gaze = 0.35 * ease((t - STOP) / 0.4) + 0.6 * eye
			n.lens = 0.9 * eye
			n.look -= (if h.two then 0.35 else 0) * m * hill(t, 0.62, 0.74, 0.88, 1.04) -- борода мимо друга
			n.r += V3((if h.two then 0.09 else 0) * hill(t, 0.68, 0.8, 0.9, 1.06), 0, 0)
			n.neck += (if h.two then 0.42 else 0.05) * hill(t, 0.44, 0.55, 0.64, 0.74) + (if h.two then 0.64 else 0.12) * hill(t, 0.57, 0.69, 0.84, 1.08) + (if h.two then 0.32 else 0) * hill(t, 0.85, 1, 1.24, 1.45)
			n.p += V3(0, (if h.two then 0.6 else 0.3) * hill(t, 0.42, 0.52, 0.7, 0.95), 0)
			n.team = 3.4 * clamp((h.v or 80) / 90, 0.5, 1)
			rider(h, t, n)
			local q = t - STOP
			if q > 0 then
				-- Дышит и переносит вес, это не кончается никогда.
				local on = ease(q / 0.5)
				local a, b = sin(live * 2.15), sin(live * 1.27 + 1)
				local high = clamp((h.size.Y - 7) / 2, 0, 1) * on -- над высокими санями держится выше
				n.p += V3(0, 0, 0.3 * high)
				n.neck += (if h.two then 0.33 else 0.1) * on + 0.1 * high
				n.p += V3(0.32 * b, 0.16 * a, 0.12 * sin(live * 1.27 + 2.2)) * on
				n.r += V3(0.018 * sin(live * 2.15 - 0.4), 0.02 * b, 0.02 * sin(live * 1.27 + 0.5)) * on
				n.chest += V3(0.08 + 0.045 * sin(live * 2.15 - 0.7), 0.03 * b, 0) * on -- горло над кормой, не в ней
				n.neck += 0.05 * sin(live * 2.15 - 1.1) * on
				n.look += (0.11 * sin(live * 0.83) - 0.14 * m) * on -- вполоборота к зрителю
				n.jaw -= 0.07 * (1 + sin(live * 2.15 - 1.5)) * on
				n.pitch += 0.008 * a * on
				if not h.calm then
					local a = TALK - STOP
					TAKE[h.take](h, n, if h.pair and q > a then max(a, q - HUSH) else q) -- пока друзья переглядываются, он молчит
				end
			end
			-- Затеи по кругу, каждый раз с новой: круг длиннее двадцати секунд.
			if t > FIRST + (if h.pair then HUSH else 0) and not h.calm then
				local w, count = (t - FIRST - (if h.pair then HUSH else 0)) % ROUND, #GESTURE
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
					local u = clamp((t - hit + 0.17) / 0.17, 0, 1) ^ 1.4 -- разгоняется до самого удара
					goal = air:Lerp(goal, u) * CF((if h.two then 2.6 else 0.8) * side * sin(pi * u), 0, 0) -- мимо седоков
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
					was = was:Lerp(h.base:ToObjectSpace(body * h.hang[name]), over * ease(t / 0.34)) -- летит вместе с телом
					goal = was:Lerp(spot, ease(t / 0.24) * (1 - over))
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
				goal += V3(0, floor(h, goal.X, goal.Z), 0)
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
					local e = Make.emitter(a, { color = snow, color2 = dust, size = 7, life = 0.6, speed = 56, spread = 18, rate = 55, smoke = true, gravity = 70 })
					e.Enabled = false
					local heap = {}
					for i = 1, 8 do -- комья перед пяткой, прибавляются по ходу
						heap[i] = chunk(h, i)
						heap[i].Transparency = 1
					end
					h.plough = h.plough or {}
					h.plough[side] = { a = a, e = e, heap = heap }
					table.insert(h.parts, a)
				end
			end
			for side, p in h.plough do
				local down: number = if side == m then DIG[1] else DIG[2]
				local z = (h.wrist + (if side == m then 11 else 12.1)) * K
				if t >= down and was < STOP + 0.1 then
					local gone = travel(h, t) - travel(h, down)
					local big = clamp(gone / 3, 0, 1)
					local foot = lay(h, side * 4.5 * K, 0, z)
					p.e.Enabled = t < STOP - 0.04
					p.a.CFrame = foot * CF(side * 3, 0.6, -1.5 * K) * A(-0.35, 0, -0.95 * side)
					for i, lump in p.heap do
						local up = clamp(big * 8 - i + 1.3, 0, 1)
						local size = (1.7 - 0.09 * i) * K * up
						lump.Transparency = if up > 0.05 then 0 else 1
						lump.Size = V3(size * 1.3, size * 0.75, size * 1.05) + V3(0.1, 0.1, 0.1)
						lump.CFrame = foot * CF((side * 0.4 + (i - 4.5) * 0.62) * K, size * 0.2, (-3 - 0.7 * (i % 3)) * K) * A(0.5 + 0.2 * sin(gone * 0.8 + i), i * 2, 0.4)
					end
				end
				if was < STOP + 0.1 then
					rut(h, t, "heel" .. side, down, side * 4.5 * K, z + 0.8 * K, 3.2 * K)
					berm(h, t, "out" .. side, down - 0.06, side * 4.5 * K, z, side * 2 * K, 3)
					if side == m then
						berm(h, t, "in", down - 0.06, side * 4.5 * K, z, -side * 1.9 * K, 2.2)
					end
				end
			end
			-- Снег стеной: из-под пяток вверх и вбок, из-под полозьев вперёд. На полной остановке всё, что нагребли, летит дальше без саней.
			local hard = clamp(h.v / 80, 0.55, 1.2) * share(h, t) / h.low
			if t > TOUCH and t < STOP + 0.02 then
				spray(h, t, was, 95, function(i: number, a: number, b: number, c: number)
					local side = if i % 2 == 0 then 1 else -1
					local heel = t > DIG[1] and i % 4 > 0
					local from = if heel then lay(h, side * 6 * K, 0.6, (h.wrist + 9.5) * K) else h.sled * CF(side * h.size.X * 0.42, 0.4, h.size.Z * 0.1)
					local v = if heel then V3(side * (18 + 26 * a), 44 + 40 * b, -34 + 30 * c) else V3(side * (24 + 16 * a), 20 + 18 * b, -30)
					return from.Position, h.base:VectorToWorldSpace(v * (0.45 + 0.55 * hard)), (if heel then 0.7 + 0.9 * abs(c) + 0.4 * abs(a) else 0.6 + 0.7 * abs(c)) * K * 0.55
				end)
			end
			if now(STOP) then
				for i = 1, 16 do
					local side = if i % 2 == 0 then 1 else -1
					local a, b = noise(i * 3.1, h.seed, 2), noise(i * 4.7, 5, h.seed)
					local from = if i % 4 > 1 then lay(h, side * 5.5 * K, 1, (h.wrist + 7) * K) else h.sled * CF(side * h.size.X * 0.45, 0.5, -h.size.Z * 0.35)
					throw(h, t, from.Position, h.base:VectorToWorldSpace(V3(side * (14 + 22 * abs(a)), 30 + 30 * b, -30 - 24 * abs(a))), (0.8 + 0.8 * abs(b)) * K * 0.55)
				end
				for side = -1, 1, 2 do
					crack(h, lay(h, side * 5 * K, 0, (h.wrist + 8) * K), 4, 12)
				end
				for i = 1, min(2, #h.pets) do -- лёд под лапами ближних зверей
					local at_ = h.base:PointToObjectSpace(h.pets[i].rig.root.Position)
					crack(h, lay(h, at_.X, 0, at_.Z), 3, 6)
				end
			end
			soar(h, t)
			grow(h, t)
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
				Fx.burst(stern * CF(0, -0.8, 0), 12, { color = snow, size = 2, life = 0.4, speed = 20, smoke = true, gravity = 40 }) -- ниже бортов: облако закрывало обоих
			elseif now(TOUCH + 0.07) then
				Sound.play("land", 0.8)
			elseif now(DIG[1]) then
				Fx.shake(2.4)
				Sound.play("snow_shake", 0.7)
			elseif now(DIG[2]) then
				Sound.play("creak", 0.85)
				Sound.play("snow_shake", 0.6)
			elseif now(STOP + 0.02) then
				Fx.shake(5)
				Sound.play("smash", 0.6)
				Sound.play("creak", 0.7)
				Sound.play("crack", 0.8)
				Fx.burst(h.sled * CF(0, 0.5, -h.size.Z / 2), 12, { color = snow, size = 2, life = 0.45, speed = 18, smoke = true, gravity = 40 })
			end
			if now(STOP + 0.55) and h.take == 1 or now(STOP + 1.13) and h.take == 3 then
				Sound.voice(h.rig.id, "roar")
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

-- Лапы четвероногого: толкнулся, пролетел, вцепился в дорогу и пашет её рывками, после остановки переступил к саням.
-- Возвращает, где щиколотки, и отдельно те, что стоят: за ними тянется тело.
local function paws(h: any, t: number, body: CFrame, set: any): ({ [string]: CFrame }, { [string]: CFrame })
	local K, m, stern = h.K, h.m, h.edge[1] / h.K
	local nodes, index = h.rig.nodes, h.rig.index
	local all, held = {}, {}
	local speed = min(1, (h.v or 60) * share(h, t) / 25)
	for front, o in set do
		for side = -1, 1, 2 do
			local id = if side == m then "N" else "F"
			local name = `Leg{front}{if side < 0 then "L" else "R"}`
			local land, step = o.land[id], o.step[id]
			local ankle = nodes[index[name .. "3"]].home.Y
			local far = ease((t - step) / 0.2)
			local x, z = o.x + (o.x2 - o.x) * far, o.z + (o.z2 - o.z) * far
			local ph = ((t - land) * 5.2 + (if side == m then 0 else 0.5)) % 1
			local go = hill(t, land, land + 0.06, STOP - 0.08, STOP)
			local slip = (if ph < 0.7 then ph / 0.7 else 1 - ease((ph - 0.7) / 0.3)) * go * speed
			local hop = (o.hop or 0.4) * sin(pi * clamp((ph - 0.7) / 0.3, 0, 1)) * go * speed + (o.lift or 1.2) * sin(pi * clamp((t - step) / 0.2, 0, 1))
			local px, pz = side * x * K, (stern + z + (o.slip or 0.7) * slip) * K
			local brace = o.brace * go
			local spot = h.base * CF(px, floor(h, px, pz) + ankle + (hop + 1.2 * brace) * K, pz) * A(brace, -side * 0.18, 0)
			local u = clamp((t - land) / (o.fall or 0.15) + 1, 0, 1) ^ 1.5
			if u >= 1 then
				all[name] = spot
				if hop < 0.02 then
					held[name] = spot
				end
			else
				local ax, ay, az = at(o.air, t)
				local air = body * CF(side * ax * K, ay * K, az * K) * A((at(o.tilt, t)), 0, 0)
				local was = h.hang and h.hang[name]
				if was then
					air = (body * was):Lerp(air, ease(t / 0.22))
				end
				all[name] = air:Lerp(spot, u)
			end
		end
	end
	return all, held
end

---------------------------------------------------------------------------
-- Остальные: приём каждого в своём файле, инструменты общие
---------------------------------------------------------------------------
local T = {
	TOUCH = TOUCH, STOP = STOP, ease = ease, hill = hill, v3 = v3, at = at, ring = ring, rider = rider, travel = travel, share = share,
	floor = floor, lay = lay, slab = slab, chunk = chunk, rut = rut, berm = berm, crack = crack, grow = grow, throw = throw, spray = spray, soar = soar, fade = fade, chain = chain, whip = whip, paws = paws,
}
for id, file in { forest_leshy = "Leshy", dune_ammit = "Ammit", void_tarasque = "Tarasque", candy_kraken = "Kraken", inferno_dragon = "Dragon", toxic_hydra = "Hydra", crystal_dimetrodon = "Dimetrodon" } :: { [string]: string } do
	WAY[id] = (require :: any)((script.Parent :: any).halts[file])(T)
end
Halt.WAY = WAY
return Halt
