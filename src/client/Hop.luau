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
local Ammo = require(script.Parent.Ammo)
local Sway = require(script.Parent.Sway)
local Kit = require(script.Parent.DiveKit)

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
local was, mark = Vector3.zero, Vector3.zero
local land = CFrame.identity
local pile: { BasePart } = {}
local soil = Color3.new(1, 1, 1) -- её цвет: снег, песок, пепел мира
local off = 1 -- в какую сторону уходит и с какой стоит камера
local start = { d = 0, x = 0, y = 0, far = 0, to = 0 } -- откуда каюр оттолкнулся, сколько пролетит и прокатится вперёд и куда вбок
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
local function tint(part: BasePart)
	if soil ~= Color3.new(1, 1, 1) then -- у снега своя картинка
		Ammo.paint(part, soil:Lerp(Color3.new(1, 1, 1), 0.12 * math.random()))
	end
end
-- Сугроб, в который падают. k: во сколько раз он больше обычного.
local function heap(at: CFrame, k: number)
	land = at
	local zone = Zones.indexAt(ground(at))
	soil = if zone > 1 then Zones.list[zone].side:Lerp(Color3.new(1, 1, 1), if zone > 6 then 0.3 else 0) else Color3.new(1, 1, 1) -- на тёмной дороге тёмная куча не видна
	for _, p in { { 0, 0, 9, 4.4 }, { -4.6, 1.5, 6.5, 2.8 }, { 4.4, 2.4, 7, 2.6 }, { 1.4, -4.4, 7.5, 2.6 }, { -2.6, 5, 5.5, 2 } } do
		local part = Man.lump(p[3], at)
		part.Size = V3(p[3], p[4], p[3] * 0.9) * k
		part.CFrame = at * CFrame.new(p[1] * k, p[4] * 0.2 * k, p[2] * k) * A(0, p[1] * 2, 0)
		tint(part)
		table.insert(pile, part)
	end
end
-- Полёт одинаковой тяжести: на сколько дуга выше прямой, если лететь T секунд.
local G = 110
local function high(T: number): number
	return G * T * T / 8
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
local toss = 1.35 -- столько летит в сугроб: чем выше хранитель, тем дольше
local CUT = 0.3 -- через столько после броска, когда он уже над головой, камера сбоку от дороги: видно, как хранитель пробегает под ним
local LIE = 2.1 -- столько видит себя в нём
local OUT = 0.75 -- через столько выбирается из него
-- Летит грудью вперёд, руки тянутся к морде, ноги сзади.
local REACH = flat({ hip = { -0.25, -0.6 }, knee = { 0.45, 0.95 }, arm = { 2.75, 2.45 }, folds = { 0.15, 0.3 }, wide = { 0.55, 0.6 }, lean = -0.35, neck = 0.5 })
-- Обхватил морду руками и ногами.
local HUG = flat({ hip = { 1.05, 0.8 }, knee = { 0.95, 1.2 }, arm = { 1.75, 1.95 }, folds = { 0.3, 0.2 }, wide = { 0.85, 0.8 }, lean = 0.12, neck = 0.35, turn = 0.5 })

-- Где на морде висит, от носа (Ammo.of): вправо, вверх, вперёд к саням, как широко разведены руки и насколько опущены. Мерки для роста 30, подобраны по замеру касания (touch.js).
local GRIP: { [string]: { number } } = {
	yeti_king = { -1.2, 1, -1.25, 0.85, 0 }, forest_leshy = { 0, 0.9, -3.1, 0.4, 0 }, crystal_dimetrodon = { 0, 2.6, -2.1, -0.4, 0.3 }, dune_ammit = { 0, 1.4, -4.1, 0.05, 0 },
	candy_kraken = { 0, 1.1, 0.4, 0.8, 0 }, inferno_dragon = { 0, 2.4, -1.9, 0.35, 0.1 }, toxic_hydra = { 0, 2, -3, 0, 0.3 }, void_tarasque = { 0, 5.6, -3.6, 0.1, 0.1 },
}
local function grip(): CFrame
	local g, K = GRIP[rig.id] or GRIP.yeti_king, rig.height / 30
	local at = Kit.nose(rig) * CFrame.new(g[1] * K, g[2] * K, -g[3] * K) * A(0, pi, 0)
	-- Голова крутится как хочет, а он висит на руках: тянет его вниз.
	local look = at.LookVector
	return at:Lerp(CFrame.lookAt(at.Position, at.Position + V3(look.X, 0, look.Z)), 0.55)
end
-- Торчит ногами вверх, вываливается из сугроба, садится и машет вслед саням.
local SIT = flat({ hip = { 1.35, 1.6 }, knee = { 0.9, 1.35 }, arm = { -0.35, 0.2 }, folds = { 0.2, 0.3 }, wide = { 0.5, 0.3 }, lean = -0.05, neck = 0.1 })
local function stuck(q: number): CFrame
	return land * CFrame.new(0, 2.8 - 0.7 * exp(-9 * q) * sin(17 * q), 0) * A(0.1 * sin(q * 8.5), 0.6, pi)
end
-- s: секунд с тех пор, как начал садиться.
local function sitting(s: number): Film.Flat
	local wave = ease((s - 0.3) / 0.2)
	local up = table.clone(SIT)
	up[1] += 0.12 * sin(s * 6)
	up[6] += 2.55 * wave
	up[8] += 0.35 * sin(s * 15) * wave
	up[10] += 0.45 * sin(s * 15) * wave
	up[12] += 0.25 * exp(-2 * s) * sin(s * 13) -- голова ещё кругом
	up[13] = 0.45 * exp(-1.6 * s) * sin(s * 11)
	up[14] = 0.12 * sin(s * 7.5) * wave
	return up
end
local function sit(q: number): (Film.Flat, CFrame)
	local w, flop = q * 17, exp(-7 * q)
	local kick = sin(w)
	local legs = flat({
		hip = { 0.2 + 0.8 * kick + 0.9 * flop, 0.15 - 0.8 * kick + 0.9 * flop }, knee = { 0.8 + 0.55 * sin(w + 0.9), 0.8 - 0.55 * sin(w + 0.9) },
		arm = { 2, 2 }, folds = { 0.9, 0.9 }, wide = { 0.95, 0.95 }, lean = 0.2 * flop, neck = -0.3,
	})
	local s = q - OUT
	local k = clamp(s / 0.42, 0, 1)
	if k == 0 then
		return legs, stuck(q)
	end
	local rest = math.max(0, s - 0.42)
	local seat = land * CFrame.new(-0.3 * off, 3.1 - 0.4 * exp(-9 * rest) * sin(17 * rest), -0.8) * A(-0.05, 0.25 * off, 0)
	return mix(legs, sitting(s), ease(k)), CFrame.new(Kit.arc(stuck(q).Position, seat.Position, k, high(0.42))) * (seat.Rotation * A(0, 0, pi * (1 - ease(k))))
end
local function hug(): Film.Flat
	local out = table.clone(HUG)
	local g = GRIP[rig.id] or GRIP.yeti_king
	out[9], out[10] = g[4], g[4]
	out[5] -= g[5]
	out[6] -= g[5]
	return out
end
local function seat(): CFrame
	return (now :: Options).party:hindFrame() * A(0, pi, 0)
end
local function rise(o: Options): (Film.Flat, CFrame)
	-- Встал на ходу, сани мотает: ловит равновесие руками, потом приседает до упора и выстреливает.
	local up, down = ease(t / 0.3), ease((t - 0.52) / 0.18)
	local go = clamp((t - LEAP + 0.15) / 0.15, 0, 1) ^ 1.6
	local wave = sin(t * 17) * up * (1 - down)
	local out = mix(mix(mix(o.pose, Kit.STAND, up), Kit.CROUCH, down), Kit.PUSH, go)
	out[5] += 0.7 * wave
	out[6] -= 0.7 * wave
	out[11] += 0.1 * wave
	local low = down * (1 - go)
	local stand = CFrame.new(0, 1.15 * up - 1.35 * low + 0.5 * go, 0.1 + 0.35 * low - 0.4 * go) * A(-0.22 * go, 0, 0.13 * wave - o.s.vx / 260 * up)
	return out, seat() * from:Lerp(stand, ease(t / 0.24))
end
local function fly(o: Options, dt: number): (Film.Flat, CFrame)
	local u = clamp((t - LEAP) / (hit - LEAP), 0, 1)
	-- Оттолкнулся: сани под ним рулят, а он летит, откуда прыгнул.
	local a, goal = Path.frame(o.s.d) * was, grip()
	-- Морда на бегу скачет вверх-вниз, а полёт ровный: целится в её среднее место, точно ложится под конец.
	local run = Path.frame(Guard.d, Guard.x)
	local head = run:PointToObjectSpace(goal.Position)
	mark = if u == 0 or not did.aim then head else mark:Lerp(head, 1 - exp(-dt * 4))
	did.aim = true
	local b = run * mark:Lerp(head, ease((u - 0.3) / 0.7))
	local p = Kit.arc(a, b, u, high(hit - LEAP))
	local kick = 0.22 * sin(t * 21) * gate(u, 0.15, 0.75, 0.15)
	local out = if u < 0.35 then mix(Kit.PUSH, REACH, ease(u / 0.35)) else mix(REACH, hug(), ease((u - 0.72) / 0.28))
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
	local out = hug()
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
local function toss_(): (Film.Flat, CFrame)
	local w = t - throw
	local u = clamp(w / toss, 0, 1)
	local b = stuck(0)
	-- Взлетел над головой, и хранитель пробегает под ним.
	local turn = from.Rotation * A(8.6 * u, 0.7 * sin(5 * u), 0.5 * sin(7 * u))
	return mix(pose, Kit.flail(t, 1), ease(w / 0.15)), CFrame.new(Kit.arc(from.Position, b.Position, u, high(toss))) * turn:Lerp(b.Rotation, ease((u - 0.75) / 0.25))
end
local function release(o: Options)
	throw, from = t, last
	toss = math.sqrt(8 * math.max(32, rig.height) / G)
	-- В воздухе отстаёт понемногу: хранитель успевает пробежать под ним, а не сквозь него.
	local d = ground(from) + math.max(0.12 * o.s.v * toss, o.s.v * toss - 2.5 * rig.height)
	local hill = Hills.at(d)
	if hill and d > hill.lip - 8 and d < hill.land + 8 then
		d = hill.land + 10 -- над обрывом дороги нет
	end
	off = if Guard.x > 6 then -1 else 1
	land = Path.frame(d, clamp(Guard.x + 15 * off, -22, 22))
	if o.watch then
		local back = ground(from) - 40
		TrackView.open(back, d + 60)
		TrackView.fill(back, d + 60)
		TrackView.sweep(back, d + 40, clamp(Guard.x + 15 * off, -22, 22) + 30 * off, 16)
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
		was = Path.frame(o.s.d):PointToObjectSpace(last.Position)
		Man.puff(last.Position - V3(0, 2.5, 0), 1.4)
		Fx.shake(1.4)
		Sound.play("jump", 0.75)
		Sound.play("bo_growl", 1.12, 1.2)
	end
	if t < LEAP then
		pose, last = rise(o)
	elseif throw < math.huge then
		local q = t - throw - toss
		if #pile == 0 and (o.s.d > ground(land) + 25 or q > -0.2) then
			heap(land, 1) -- сани это место уже проехали
		end
		if q < 0 then
			local p, at = toss_()
			last = at
			Film.put(o.who, p, nil, at)
			if once("puff" .. math.floor((t - throw) / 0.08), 0) then
				Man.puff(at.Position, 0.7)
			end
			return
		end
		pose, last = sit(q)
		if once("down", 0) then
			plop(if o.watch then 1 else 0)
		end
	elseif t < hit then
		pose, last = fly(o, dt)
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
	local out = gate(q, HANG - 0.13, HANG + 0.2, 0.1, 0.4) -- отрывается, когда голова уже наверху: дальше летит сам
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
	if t - throw > CUT then
		-- Со стороны, пока летит, потом вплотную к сугробу: он машет вслед, а хранитель убегает за санями.
		local near = ease((t - throw - toss + 0.12) / 0.7)
		local rest = ease((t - throw - toss) / LIE)
		local eye = land * V3(rig.height * off, (1.15 - 0.5 * math.min(1, (t - throw) / toss)) * rig.height, 9 + ground(land) - d):Lerp(V3((8 - rest) * off, 4.6, 8.5 - rest), near)
		local aim = last.Position:Lerp(land * V3(0, 5, 0), 0.25 * (1 - near) * clamp((t - throw) / toss, 0, 1)):Lerp(land * V3(-1.5 * off, 4, -4), near)
		return CFrame.lookAt(eye, aim), 54 + 4 * near
	end
	local base = Path.frame(o.s.d, o.s.x, o.s.y * 0.7)
	local back = base * CFrame.new(0, o.party.hind.Y, o.party.hind.Z)
	local go = ease((t - LEAP + 0.12) / 0.5)
	local body = back.Position:Lerp(last.Position, go)
	local axis = Path.frame(d).Rotation
	local eye = body + axis * V3(-4.4 + 1.2 * go, 4.6 - 1.8 * go, -8.5 - 1.5 * go)
	-- Хранитель может как раз прыгать через ворота: за ним в небо камера не смотрит.
	local aim = body:Lerp(V3(nose.X, math.min(nose.Y, body.Y + 0.6 * rig.height), nose.Z), 0.45) + V3(0, 1 - go, 0)
	local fov = 66
	if t > hit then
		local k = ease((t - hit) / 0.4)
		-- Сбоку и спереди от морды, но не впереди саней: иначе кадр закроет упряжка.
		local far = math.min((16 - 2 * ease((t - hit) / HANG)) * K, o.s.d - ground(CFrame.new(nose)) - 9)
		local round = nose + axis * V3(-(11 + 0.5 * math.max(0, 15 - far / K)) * K, 2.5 * K, -far)
		eye, aim, fov = eye:Lerp(round, k), aim:Lerp(nose:Lerp(last.Position, 0.4) - V3(0, K, 0), k), fov - 6 * k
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
local JUMP = 0.68 -- оттолкнулся от борта
local AIR = 0.5 -- летит до первого касания
local ROLL = 0.67 -- катится: два подскока
local FLOP = JUMP + AIR + ROLL -- упал в сугроб
local OVER = 2.55 -- столько всего: сервер считает, что после конца ленты сцена идёт не меньше Runs.SCENES.catch
Hop.OVER = OVER
local LOOK = flat({ hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = { 1.2, 0.9 }, folds = { 0.5, 0.6 }, wide = { 0.1, 0.1 }, lean = -0.08, neck = 0.1 })
local FLING = flat({ hip = { 1.45, 1.4 }, knee = { 1.5, 1.4 }, arm = { 2.7, 2.5 }, folds = { 0.15, 0.25 }, wide = { 0.6, 0.65 }, lean = -0.2, neck = 0.15 })

local function driver(o: Options): (Film.Flat, CFrame)
	local home = o.party:seatFrame()
	if t < JUMP then
		-- Оглянулся через плечо, швырнул поводья, встал ногой на борт и присел.
		local look, fling, edge = ease((t - 0.02) / 0.18), ease((t - 0.25) / 0.1), ease((t - 0.35) / 0.18)
		local go = clamp((t - JUMP + 0.13) / 0.13, 0, 1) ^ 1.6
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
		local a = clamp(w / AIR, 0, 1)
		local r = clamp((w - AIR) / ROLL, 0, 1)
		-- В воздухе скорость та же, тормозит его только снег.
		local u = (AIR * a + ROLL / 2 * (1 - (1 - r) ^ 2)) / (AIR + ROLL / 2)
		local d, x = start.d + start.far * u, start.x + (start.to - start.x) * u
		local h = (r * 2) % 1
		local y = if a < 1 then start.y + (2 - start.y) * a + 4 * high(AIR) * a * (1 - a) else 2 + 0.7 * math.max(0, r * 2 - 1) + 4 * high(ROLL / 2) * h * (1 - h)
		local spin = if a < 1 then 0.35 + 2.1 * a ^ 1.6 else 2.45 + 8.25 * (1 - (1 - r) ^ 1.25)
		local wide = mix(Kit.PUSH, Kit.STAR, ease(a / 0.4))
		local out = mix(wide, Kit.TUCK, ease((a - 0.55) / 0.4))
		out = mix(out, Kit.STAR, ease((r - 0.72) / 0.28))
		return out, Path.frame(d, x, y) * yaw * A(-spin, 0, 0.25 * sin(pi * r))
	end
	-- Шлёпнулся на спину, ноги подлетели. Сел, мотает головой и машет: жив.
	local q = t - FLOP
	local out = table.clone(Kit.STAR)
	local fling = math.min(1, q / 0.06) * exp(-5 * q)
	out[1] += 1.7 * fling
	out[2] += 1.4 * fling
	out[3] += 0.5
	out[11] += 0.45
	local k = ease((q - 0.2) / 0.26)
	local sunk = 0.8 * exp(-3 * q) * sin(15 * q)
	return mix(out, sitting(q - 0.2), k), land * CFrame.new(0, 2.7 + 0.4 * k - sunk, 0) * yaw * A(-(2 * pi + 4.42) - 1.92 * k, 0, 0)
end

local function drop(o: Options)
	if once("fling", 0.25) then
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
	for i, at in { AIR, AIR + ROLL / 2 } do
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
	local near = ease((t - FLOP + 0.2) / 0.7)
	local eye = Path.frame(d + 8 + 3 * a - 2.5 * near, x + off * (11 - 1.5 * a - 2 * near), 5.8 - 0.4 * a)
	local aim = Path.frame(d - 2, x, 5 - 2.2 * a).Position:Lerp(sled * V3(0, 5, 2), 0.3 * (1 - ease((t - 0.5) / 0.3)))
	aim = aim:Lerp(nose, 0.22 * ease((t - FLOP + 0.35) / 0.5))
	return CFrame.lookAt(eye.Position, aim), 60 - 4 * near
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
function Hop.on(): boolean
	return now ~= nil
end
-- Сцена ещё не доиграна.
function Hop.busy(): boolean
	return now ~= nil and not finished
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
function Hop.hold(): number?
	return if not Hop.empty() then nil else ground(land) - Guard.reach() - 19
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
	if s.x * off > 9 and Guard.lead > 45 then
		off = -off -- там уже край дороги, а хранитель ещё далеко
	end
	start.far, start.to = clamp((AIR + ROLL / 2) * s.v, 24, 110), clamp(s.x + 13 * off, -22, 22)
	local d = s.d + s.v * JUMP + start.far
	heap(Path.frame(d, start.to), 0.7)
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
		till = throw + toss + (if o.watch then LIE else 0)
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
