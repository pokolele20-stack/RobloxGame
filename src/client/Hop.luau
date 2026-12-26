--!strict
-- С саней на ходу. leap: друг сам прыгает на хранителя, висит у него на морде, тот спотыкается и стряхивает его в сугроб, а каюр едет дальше.
-- drop: каюр бросает поводья и нарочно спрыгивает вбок, упряжка уезжает без него, хранитель тормозит рядом.
-- Сани и хранителя ведёт заезд (RunView, Guard). Здесь тот, кто прыгает, поправка к позе хранителя и камера.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Zones = require(Shared:WaitForChild("Zones"))
local Hills = require(Shared:WaitForChild("Hills"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Man = require(script.Parent.SnowMan)
local Sway = require(script.Parent.Sway)
local Kit = require(script.Parent.DiveKit)
local Ways = require(script.Parent.DiveWays)

local Hop = {}
-- who: кто прыгает, pose: как он сидел, watch: смотрит ли камера за ним, hit: друг врезался в хранителя.
export type Options = { kind: string, who: Double.Double, pose: Film.Flat, s: Sim.State, party: any, watch: boolean, hit: (() -> ())? }

local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp
local ease, gate, mix, flat = Kit.ease, Kit.gate, Kit.mix, Kit.flat

local now: Options? = nil
local t = 0
local did: { [string]: boolean } = {}
local rig: Rig.Rig = nil :: any -- на кого прыгнул
local from, last = CFrame.identity, CFrame.identity -- откуда прыгает и где он сейчас
local pose: Film.Flat = Kit.STAND
local view: { rel: CFrame, fov: number } = { rel = CFrame.identity, fov = 70 } -- с какого кадра камера ушла в сцену
local nose = Vector3.zero -- морда, сглаженная для камеры
local hit, throw = 0, 0 -- когда врезался и когда его стряхнули
local swing, dip = Sway.body(), Sway.body() -- тело на вытянутых руках: вбок и вверх-вниз
local was = Vector3.zero
local land = CFrame.identity
local pile: { BasePart } = {}
local soil, tint = Color3.new(1, 1, 1), nil :: ((BasePart) -> ())?
local off = 1 -- в какую сторону уходит и с какой стоит камера
local start = { d = 0, x = 0, y = 0, far = 0, to = 0 } -- откуда каюр оттолкнулся, сколько пролетит вперёд и куда вбок
local finished = false

local function once(name: string, at: number): boolean
	if did[name] or t < at then
		return false
	end
	did[name] = true
	return true
end
local function ground(at: CFrame): number -- расстояние по дороге
	return Path.START_Z - at.Position.Z
end
local function heap(at: CFrame)
	land = at
	pile, soil, tint = Kit.heap(at, Zones.indexAt(ground(at)))
end
local function plop(loud: number)
	Fx.burst(land * CFrame.new(0, 3, 0), 22, { color = soil, size = 3.6, life = 0.6, speed = 30, smoke = true, gravity = 14 })
	Man.chunks(land.Position + V3(0, 3, 0), 12, 34, 1.5, land.Position.Y, tint)
	Sound.play("bo_fall", 1.3, loud)
	Fx.shake(4 * loud)
end

---------------------------------------------------------------------------
-- Друг летит на хранителя
---------------------------------------------------------------------------
local LEAP = 0.84 -- оттолкнулся
local HANG = 1.25 -- столько висит на морде
local TOSS = 1.35 -- столько летит в сугроб
local CUT = 0.62 -- доля этого полёта, после которой камера уже у сугроба
local LIE = 1.6 -- столько видит себя в нём
-- Летит грудью вперёд, руки тянутся к морде, ноги сзади.
local REACH = flat({ hip = { -0.25, -0.6 }, knee = { 0.45, 0.95 }, arm = { 2.75, 2.45 }, folds = { 0.15, 0.3 }, wide = { 0.55, 0.6 }, lean = -0.35, neck = 0.5 })
-- Обхватил морду руками и ногами.
local HUG = flat({ hip = { 1.05, 0.8 }, knee = { 0.95, 1.2 }, arm = { 1.75, 1.95 }, folds = { 0.3, 0.2 }, wide = { 0.85, 0.8 }, lean = 0.12, neck = 0.35, turn = 0.5 })

-- Место на морде, одно с большой сценой (DiveWays). Рост хранителя другой, мерка та же.
local function grip(): CFrame
	return Ways.of(rig.id).land({ rig = rig, K = rig.height / 30 } :: any)
end
local function seat(): CFrame
	return (now :: Options).party:hindFrame() * A(0, pi, 0)
end
local function rise(o: Options): (Film.Flat, CFrame)
	-- Встал на ходу, сани мотает: ловит равновесие руками, потом приседает до упора и выстреливает.
	local up, down = ease(t / 0.3), ease((t - 0.52) / 0.18)
	local go = clamp((t - LEAP + 0.1) / 0.1, 0, 1) ^ 2
	local wave = sin(t * 17) * up * (1 - down)
	local out = mix(mix(mix(o.pose, Kit.STAND, up), Kit.CROUCH, down), Kit.PUSH, go)
	out[5] += 0.7 * wave
	out[6] -= 0.7 * wave
	out[11] += 0.1 * wave
	local low = down * (1 - go)
	local stand = CFrame.new(0, 1.15 * up - 1.35 * low + 0.5 * go, 0.1 + 0.35 * low - 0.4 * go) * A(-0.22 * go, 0, 0.13 * wave - o.s.vx / 260 * up)
	return out, seat() * from:Lerp(stand, ease(t / 0.24))
end
local function fly(): (Film.Flat, CFrame)
	local u = clamp((t - LEAP) / (hit - LEAP), 0, 1)
	local a, goal = seat() * V3(0, 1.65, -0.3), grip()
	local b = goal.Position
	local p = Kit.arc(a, b, u, math.max(4, 0.09 * (b - a).Magnitude + 2))
	local kick = 0.22 * sin(t * 21) * gate(u, 0.15, 0.75, 0.15)
	local out = if u < 0.35 then mix(Kit.PUSH, REACH, ease(u / 0.35)) else mix(REACH, HUG, ease((u - 0.72) / 0.28))
	out[1] += kick
	out[2] -= kick
	local aim = CFrame.lookAt(p, V3(b.X, p.Y, b.Z)) * A(-0.25 - 0.95 * ease(u / 0.45) + 1.0 * ease((u - 0.7) / 0.3), 0, 0.14 * sin(pi * u))
	return out, aim:Lerp(CFrame.new(p) * goal.Rotation, ease((u - 0.8) / 0.2))
end
local function hang(dt: number): (Film.Flat, CFrame)
	local q = t - hit
	local at = grip()
	-- Морда дёргается, а тело на вытянутых руках отстаёт от неё.
	local p = Path.frame(Guard.d, Guard.x):PointToObjectSpace(at.Position)
	local v = if did.hung and dt > 0 then (p - was) / dt else Vector3.zero
	was, did.hung = p, true
	local side = clamp(Sway.step(swing, dt, v.X, 0.035, 9, 0.2), -0.9, 0.9)
	local up = clamp(Sway.step(dip, dt, v.Y, 0.03, 9, 0.2), -0.7, 0.7)
	local loose = ease((q - 0.12) / 0.2)
	local w = t * 15
	local out = table.clone(HUG)
	-- Ноги сорвались и болтаются, руки держат.
	out[1] += loose * (-0.55 + 0.6 * sin(w))
	out[2] += loose * (-0.35 - 0.6 * sin(w))
	out[5] += 0.5 * loose
	out[6] += 0.35 * loose
	out[12] += 0.15 * sin(w * 0.7) * loose
	local press = exp(-11 * q) * cos(22 * q)
	local slip = 0.9 * rig.height / 30 * ease((q - 0.5) / 0.3) -- съезжает по морде
	return out, at * CFrame.new(0, 1.7 - slip, -0.6 * press) * A(up - 0.12 * loose, 0, side) * CFrame.new(0, -1.7, 0)
end
local function toss(): (Film.Flat, CFrame)
	local w = t - throw
	local u = clamp(w / TOSS, 0, 1)
	local a, b = from.Position, land.Position + V3(0, 2.4, 0)
	-- Взлетел над головой, и хранитель пробегает под ним.
	local far = 1 - (1 - u) ^ 1.6
	local p = V3(a.X + (b.X - a.X) * far, a.Y + (b.Y - a.Y) * u + 4 * math.max(14, 0.9 * rig.height) * u * (1 - u), a.Z + (b.Z - a.Z) * far)
	return mix(pose, Kit.flail(t, 1), ease(w / 0.15)), CFrame.new(p) * from.Rotation * A(8.6 * u, 0.7 * sin(5 * u), 0.5 * sin(7 * u))
end
local function release(o: Options)
	throw, from = t, last
	-- Скорость гаснет, поэтому падает он далеко позади хранителя, посреди дороги.
	local d = ground(from) + 0.15 * o.s.v * TOSS
	local hill = Hills.at(d)
	if hill and d > hill.lip - 8 and d < hill.land + 8 then
		d = hill.land + 10 -- над обрывом дороги нет
	end
	off = if Guard.x > 6 then -1 else 1
	heap(Path.frame(d, clamp(Guard.x + 7 * off, -22, 22)))
	if o.watch then
		TrackView.open(d - 40, d + 60)
		TrackView.fill(d - 40, d + 60)
	end
	Sound.play("bo_fly", 1.25, if o.watch then 1 else 0.6)
	Sound.play("near", 0.7)
end

local function leap(o: Options, dt: number)
	if throw == math.huge and Guard.rig ~= rig then
		release(o) -- на границе мира хранитель сменился: держаться больше не за что
	end
	if once("up", 0.06) then
		Sound.play("snow_out", 1.1, 0.8)
	end
	if once("leap", LEAP) then
		hit = LEAP + clamp((grip().Position - last.Position).Magnitude / 90, 0.62, 1.15)
		Man.puff(last.Position - V3(0, 2.5, 0), 1.4)
		Fx.shake(1.4)
		Sound.play("jump", 0.75)
		Sound.play("bo_growl", 1.12, 1.2)
	end
	if t < LEAP then
		pose, last = rise(o)
	elseif throw < math.huge then
		local q = t - throw - TOSS
		if q < 0 then
			local p, at = toss()
			last = at
			Film.put(o.who, p, nil, at)
			if once("puff" .. math.floor((t - throw) / 0.08), 0) then
				Man.puff(at.Position, 0.7)
			end
			return
		end
		pose, last = Kit.stuck(land, q)
		if once("down", 0) then
			plop(if o.watch then 1 else 0)
		end
	elseif t < hit then
		pose, last = fly()
	else
		if once("hit", hit) then
			Fx.burst(CFrame.new(last.Position), 30, { color = Color3.new(1, 1, 1), size = 3 * rig.height / 30, life = 0.6, speed = 44, smoke = true })
			Fx.shake(if o.watch then 5 else 1.6)
			Sound.play("bo_hit", 1.25, if o.watch then 1 else 0.7)
			Sound.play("roar", 1.45, 0.9)
			if o.hit then
				o.hit()
			end
		end
		pose, last = hang(dt)
		if t >= hit + HANG then
			release(o)
		end
	end
	Film.put(o.who, pose, nil, last)
end

-- Поправка к позе хранителя: увидел летящего, трясёт мордой, кивает вниз и вскидывает голову.
function Hop.pose(who: Rig.Rig, o: any)
	if not now or now.kind ~= "leap" or who ~= rig or t < LEAP then
		return
	end
	local q = t - hit
	local see = gate(q, -0.45, 0, 0.18, 0.07)
	local shake = gate(q, 0.42, 0.92, 0.1)
	local wind = gate(q, 0.88, HANG - 0.1, 0.16, 0.08)
	local out = gate(q, HANG - 0.09, HANG + 0.2, 0.08, 0.4)
	o.head += 0.25 * see - 0.35 * wind + 0.75 * out
	o.neck += 0.1 * see - 0.3 * wind + 0.45 * out
	o.pitch += -0.08 * wind + 0.12 * out
	o.look += 0.5 * sin(q * 23) * shake
	o.tilt += 0.3 * sin(q * 23 + 0.8) * shake
	o.jaw -= 0.5 * see + 0.6 * out
	o.ears -= 0.5 * shake
end

-- Глазами друга: от плеча вслед за ним к морде, вокруг неё, а потом у сугроба, откуда видно, как все уезжают.
local function chase(): (CFrame, number)
	local o = now :: Options
	local K = rig.height / 30
	local d = ground(last)
	if throw < math.huge and t - throw > CUT * TOSS then
		local eye = land * V3(6.5 * off, 3.6, 13)
		local down = ease((t - throw - (CUT + 0.12) * TOSS) / (0.3 * TOSS))
		local far = land * V3(-1.5 * off, 5, 0)
		return CFrame.lookAt(eye, last.Position:Lerp(far, down)), 60
	end
	local base = Path.frame(o.s.d, o.s.x, o.s.y * 0.7)
	local back = base * CFrame.new(0, o.party.hind.Y, o.party.hind.Z)
	local go = ease((t - LEAP + 0.12) / 0.5)
	local body = back.Position:Lerp(last.Position, go)
	local axis = Path.frame(d).Rotation
	local eye = body + axis * V3(-4.4 + 1.2 * go, 4.6 - 1.8 * go, -8.5 - 1.5 * go)
	local aim = body:Lerp(nose, 0.45) + V3(0, 1 - go, 0)
	local fov = 66
	if t > hit then
		local k = ease((t - hit) / 0.4)
		local round = nose + axis * V3(-10 * K, 1.5 * K, -(17 - 2 * ease((t - hit) / HANG)) * K)
		eye, aim, fov = eye:Lerp(round, k), aim:Lerp(nose - V3(0, 1.5 * K, 0), k), fov - 6 * k
		if throw < math.huge then
			aim = aim:Lerp(last.Position, 0.55 * ease((t - throw) / 0.25))
		end
	end
	local want = CFrame.lookAt(eye, aim)
	local k = ease(t / 0.55)
	return (base * view.rel):Lerp(want, k), view.fov + (fov - view.fov) * k
end

---------------------------------------------------------------------------
-- Каюр спрыгивает
---------------------------------------------------------------------------
local JUMP = 0.78 -- оттолкнулся от борта
local AIR = 0.5 -- летит до первого касания
local FLOP = 1.95 -- упал в сугроб
local OVER = 2.55 -- столько всего: сервер считает, что после конца ленты сцена идёт не меньше Runs.SCENES.catch
Hop.OVER = OVER
local LOOK = flat({ hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = { 1.2, 0.9 }, folds = { 0.5, 0.6 }, wide = { 0.1, 0.1 }, lean = -0.08, neck = 0.1 })
local FLING = flat({ hip = { 1.45, 1.4 }, knee = { 1.5, 1.4 }, arm = { 2.7, 2.5 }, folds = { 0.15, 0.25 }, wide = { 0.6, 0.65 }, lean = -0.2, neck = 0.15 })

local function driver(o: Options): (Film.Flat, CFrame)
	local home = o.party:seatFrame()
	if t < JUMP then
		-- Оглянулся через плечо, швырнул поводья, встал ногой на борт и присел.
		local look, fling, edge = ease((t - 0.03) / 0.2), ease((t - 0.3) / 0.1), ease((t - 0.42) / 0.2)
		local go = clamp((t - JUMP + 0.09) / 0.09, 0, 1) ^ 2
		local a = table.clone(LOOK)
		a[13], a[14] = -1.35 * off, -0.5 * off
		local out = mix(mix(mix(mix(o.pose, a, look), FLING, fling), Kit.CROUCH, edge), Kit.PUSH, go)
		out[13] += 0.5 * off * edge * (1 - go)
		local low = edge * (1 - go)
		local stand = CFrame.new(1.7 * off, 2.2 - 0.9 * low + 0.4 * go, 0) * A(0, -1.05 * off, 0) * A(-0.1 * low - 0.35 * go, 0, 0)
		return out, home * from:Lerp(stand, edge)
	end
	local w = t - JUMP
	local yaw = A(0, -0.85 * off, 0)
	if t < FLOP then
		-- Летит грудью вниз, приходит на плечо и катится кувырком, всё медленнее.
		local u = w / (FLOP - JUMP)
		local d = start.d + start.far * (1 - (1 - u) ^ 1.9)
		local x = start.x + (start.to - start.x) * (1 - (1 - u) ^ 1.5)
		local a = clamp(w / AIR, 0, 1)
		local r = clamp((w - AIR) / (FLOP - JUMP - AIR), 0, 1)
		local y = if a < 1 then start.y + (2 - start.y) * a + 4 * 3 * a * (1 - a) elseif r < 0.5 then 2 + 4 * 1 * (r * 2) * (1 - r * 2) else 2 + 4 * 1.7 * (r * 2 - 1) * (2 - r * 2)
		local spin = if a < 1 then 0.35 + 2.1 * a ^ 1.6 else 2.45 + 8.25 * (1 - (1 - r) ^ 1.25)
		local wide = mix(Kit.PUSH, Kit.STAR, ease(a / 0.4))
		local out = mix(wide, Kit.TUCK, ease((a - 0.55) / 0.4))
		out = mix(out, Kit.STAR, ease((r - 0.72) / 0.28))
		return out, Path.frame(d, x, y) * yaw * A(-spin, 0, 0.25 * sin(pi * r))
	end
	-- На спине в сугробе: ноги подлетели и упали, потом поднял руку, жив.
	local q = t - FLOP
	local bob = exp(-8 * q) * cos(19 * q)
	local wave = ease((q - 0.28) / 0.18)
	local out = table.clone(Kit.STAR)
	out[1] += 1.5 * exp(-5 * q) + 0.35
	out[2] += 1.2 * exp(-5.5 * q) + 0.15
	out[3] += 0.5
	out[6] += (1.65 - out[6]) * wave
	out[8] += (0.35 + 0.3 * sin(q * 16)) * wave
	out[10] += (0.15 - out[10]) * wave
	out[11] += 0.45 + 0.2 * wave
	out[12] += 0.25
	return out, land * CFrame.new(0, 2.1 - 0.8 * bob, 0) * yaw * A(-(2 * pi + 4.42), 0, 0)
end

local function drop(o: Options)
	if once("fling", 0.3) then
		Sound.play("snow_throw", 0.8, 0.9)
	end
	if once("jump", JUMP) then
		local at = Path.frame(o.s.d, 0)
		local p = at:PointToObjectSpace(last.Position)
		start.d, start.x, start.y = ground(last), p.X, p.Y
		Man.puff(last.Position - V3(0, 2.5, 0), 1.4)
		Sound.play("jump", 0.8)
		Sound.play("bo_fly", 1.3, 0.8)
	end
	pose, last = driver(o)
	Film.put(o.who, pose, nil, last)
	for i, at in { AIR, AIR + (FLOP - JUMP - AIR) / 2 } do
		if once("roll" .. i, JUMP + at) then
			local p = Path.frame(ground(last), 0)
			local floor = p.Position.Y
			Fx.burst(CFrame.new(last.X, floor + 0.6, last.Z), 14, { color = soil, size = 3, life = 0.5, speed = 24, smoke = true, gravity = 14 })
			Man.chunks(V3(last.X, floor + 0.8, last.Z), 6, 20, 0.9, floor, tint)
			Sound.play("snow_kick", 0.95 + 0.1 * i, 1.1)
			Fx.shake(1.6)
		end
	end
	if once("down", FLOP) then
		plop(1)
	end
	if once("roar", FLOP + 0.15) then
		Sound.play("roar", 1.1, 0.9)
	end
	Guard.prey = land.Position + V3(0, 3, 0)
end

-- Одним движением: сбоку и чуть впереди саней, потом вместе с ним вниз, к сугробу. Сани уходят мимо, хранитель вырастает сзади.
local function follow(): (CFrame, number)
	local o = now :: Options
	local a = ease((t - 0.6) / 0.7)
	local sled = Path.frame(o.s.d, o.s.x, 0)
	local d = if t < JUMP then o.s.d else ground(last)
	local road = Path.frame(d, 0)
	local x = if t < JUMP then o.s.x + 0.6 * off else road:PointToObjectSpace(last.Position).X
	local eye = Path.frame(d + 8 + 4 * a, x + off * (11 - 1.5 * a), 5.6 - 2 * a)
	local aim = Path.frame(d - 2, x, 5 - 2.2 * a).Position:Lerp(sled * V3(0, 5, 2), 0.3 * (1 - ease((t - 0.5) / 0.3)))
	aim = aim:Lerp(nose, 0.22 * ease((t - FLOP + 0.35) / 0.5))
	return CFrame.lookAt(eye.Position, aim), 60 - 6 * ease((t - FLOP) / 0.6)
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
function Hop.on(): boolean
	return now ~= nil
end
-- Каюр уже не в санях. Друг при этом остался один.
function Hop.empty(): boolean
	return now ~= nil and now.kind == "drop"
end
-- Каюр оглядывается вслед другу: 0..1.
function Hop.glance(): number
	return if now and now.kind == "leap" then gate(t, 0.7, 1.7, 0.15, 0.3) else 0
end
-- Где хранитель остановится, пока каюр лежит.
function Hop.hold(): number
	return ground(land) - Guard.reach() - 15
end

function Hop.play(o: Options)
	Hop.clear()
	now, t, finished = o, 0, false
	table.clear(did)
	rig = Guard.rig :: Rig.Rig
	pose, last = o.pose, o.who.root.CFrame
	swing, dip = Sway.body(), Sway.body()
	hit, throw = math.huge, math.huge
	nose = Kit.nose(rig).Position
	local cam, s = Env.camera(), o.s
	view = { rel = Path.frame(s.d, s.x, s.y * 0.7):ToObjectSpace(cam.CFrame), fov = cam.FieldOfView }
	if o.kind == "leap" then
		from = seat():ToObjectSpace(last)
		return
	end
	from = o.party:seatFrame():ToObjectSpace(last)
	off = -Guard.side -- прочь от хранителя
	start.far, start.to = clamp(0.35 * s.v + 10, 24, 90), clamp(s.x + 13 * off, -28, 28)
	local d = s.d + s.v * JUMP + start.far
	heap(Path.frame(d, start.to))
	TrackView.open(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.fill(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.sweep(s.d - 40, d + 40, off * 42, 20)
end

-- Каждый кадр, когда сани и хранитель уже стоят на своих местах. Один раз отдаёт true: сцена кончилась.
function Hop.update(dt: number): boolean
	local o = now
	if not o then
		return false
	end
	t += dt
	if rig == Guard.rig then
		nose = nose:Lerp(Kit.nose(rig).Position, if t < 0.1 then 1 else 1 - exp(-dt * 14))
	end
	local till = OVER
	if o.kind == "leap" then
		leap(o, dt)
		till = throw + TOSS + (if o.watch then LIE else 0)
	else
		drop(o)
	end
	if t >= till and not finished then
		finished = true
		return true
	end
	return false
end
-- Кадр сцены. nil: камера у того, кто едет.
function Hop.view(): (CFrame?, number)
	if not now or not now.watch then
		return nil, 0
	elseif now.kind == "leap" then
		return chase()
	end
	return follow()
end

function Hop.clear()
	now = nil
	Guard.prey = nil
	for _, part in pile do
		Man.gone(part)
	end
	table.clear(pile)
end

return Hop
