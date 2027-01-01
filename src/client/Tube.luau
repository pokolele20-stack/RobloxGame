--!strict
-- Третий едет на ватрушке, привязанной к саням верёвкой. Картинка одна на трёх экранах: по сети приходит только, куда он правит, остальное каждый экран считает сам.
-- Верёвка упругая: ватрушку заносит на поворотах, дёргает на рывках, подбрасывает на препятствиях. Подробно в docs/dive.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Hills = require(Shared:WaitForChild("Hills"))
local Rules = require(Shared:WaitForChild("Tow"))
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Double = require(script.Parent.Double)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local HillMan = require(script.Parent.HillMan)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Skid = require(script.Parent.Skid)
local SnowMan = require(script.Parent.SnowMan)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local Start = require(script.Parent.TowStart)
local Snare = require(script.Parent.Snare)
local TrackView = require(script.Parent.TrackView)
local Trip = require(script.Parent.Trip)

local Tube = { count = 0, charge = 0, egg = nil :: any } -- сколько монет поймал сам игрок, charge: и сколько из них накоплено на подсечку, egg: третий занят горячим яйцом (EggTow.State)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp, pi, max, min, abs, clamp = math.sin, math.exp, math.pi, math.max, math.min, math.abs, math.clamp
local LINKS, HOOK, TIED = 10, V3(0, 2.2, 6.5), V3(0, 1.4, -2.2) -- звенья верёвки, где она привязана к саням и к ватрушке
local LONG = Skid.LONG + TIED.Z -- от крюка до узла
local EDGE = Balance.TRACK_HALF - 3
local BUMP = { block = true, log = true, bar = true, roller = true, swing = true }

type Tow = {
	mine: boolean, model: Model, d: Double.Double?, doll: Stance.Doll?, rope: { Part },
	at: number, x: number, h: number, v: number, vx: number, vh: number, -- место на дороге, высота отскока и скорости
	lane: number?, was: number, sx: number, sv: number, -- куда правит; где были сани
	turn: number, turnV: number, goal: number, yaw: number, roll: number, pitch: number, -- кружится, смотрит на сани, крен, нос вверх
	near: number, side: number, tight: boolean, close: number, -- 0..1: прижата к саням, и с какого бока. tight: у края дороги места нет, жмётся со стороны хранителя. close: сани остановили, она вплотную к ним и чуть впереди
	past: { { d: number, y: number } }, -- на какой высоте шли сани: ватрушка повторяет их путь
	load: Skid.Load?, hook: Vector3?, loose: Skid.Chase, course: number, arc: Skid.Chase, -- крутой поворот: она груз на верёвке; где был крюк саней, насколько она груз, куда едет в мире и как быстро её заворачивает
	pull: HillMan.Pull, jerk: number, want: { duck: number, joy: number, reel: number }, start: Start.Start?, hit: { [number]: boolean }, got: { [number]: boolean }, go: boolean, bob: number, spray: number, aside: number, asideV: number, tip: number, sag: number, sagV: number, held: boolean, mix: number, old: Shape?, last: Shape?, snared: boolean, -- сейчас проносит верёвку перед хранителем
	-- aside: насколько повёрнута к яйцу, tip: наклонилась под ним, sag: просела. held: позу ведёт EggRide, mix, old, last: переход от прежнего хозяина позы.
}
type Shape = { root: CFrame, joints: { [string]: CFrame } }
local now: Tow? = nil

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function Tube.on(): boolean
	return now ~= nil
end
-- Насколько камере отойти назад, и куда ватрушка ушла вбок от саней.
function Tube.room(): (number, number)
	local w = now
	return if w then 1 - w.near else 0, if w then w.x - w.sx else 0
end
-- puff: третий сошёл на ходу, на его месте облачко.
function Tube.finish(puff: boolean?)
	local w = now
	now, Start.on, Tube.egg = nil, nil, nil
	Trip.leave()
	if w then
		if puff then
			SnowMan.puff(w.model:GetPivot().Position, 2)
		end
		w.model:Destroy()
		for _, link in w.rope do
			link:Destroy()
		end
		if w.d then
			Double.destroy(w.d)
		end
	end
end
-- who: настоящий персонаж третьего. film: сцена второго, под неё третий ждёт и бежит (TowStart).
function Tube.begin(who: Model?, mine: boolean, s: Sim.State, film: any)
	Tube.finish()
	Tube.count, Tube.charge = 0, 0
	local d = Double.cast(who)
	local rope = {}
	for i = 1, 2 * LINKS do -- бухта из мелких звеньев, на ходу хватает половины
		rope[i] = Make.part(V3(0.35, 0.35, 1), CF(0, -300, 0), Color3.fromHex("E9C46A"), Rig.root)
	end
	now = {
		mine = mine, model = Rig.static("hill_tube2", Rig.tall("hill_tube2"), CF(0, -300, 0), nil, Rig.root), d = d, doll = d and Stance.doll(d), rope = rope,
		at = s.d - 12, x = s.x + 11, h = 0, v = 0, vx = 0, vh = 0, lane = nil, was = s.d, sx = s.x, sv = 0,
		turn = 0, turnV = 0, goal = 0, yaw = 0, roll = 0, pitch = 0, near = 0, side = 1, tight = false, close = 0, past = {},
		pull = { side = 0, back = 0, air = 0, duck = 0, joy = 0, reel = 0, fear = 0, way = 1, t = 0, arc = 0, turn = 0 }, jerk = 0, want = { duck = 0, joy = 0, reel = 0 }, start = Start.new(s.d, s.x, film, if d then d.stand else 3, rope), hit = {}, got = {}, go = false, bob = 0, spray = 0, aside = 0, asideV = 0, tip = 0, sag = 0, sagV = 0, held = false, mix = 1, snared = false, loose = { x = 0, v = 0 }, course = 0, arc = { x = 0, v = 0 },
	}
	Start.on = if mine then (now :: Tow).start else nil
end

-- Второй видит рывок третьего: камера сдвигается вбок, чтобы не смотреть на него через собственную спину.
local shown, aimed = 0, 0
function Tube.show(dt: number, view: CFrame, sled: CFrame): CFrame
	local b = if now then (now :: Tow).start else nil
	local on = b ~= nil and (b.mode == "fly" and b.since < 0.32 or b.mode == "run" and -b.hv.Z > 1)
	shown += ((if on then 1 else 0) - shown) * (1 - exp(-dt * (if on then 5 else 3.5)))
	if shown < 0.01 then
		return view
	end
	view += (sled.RightVector * 8.5 + V3(0, 1.6, 0)) * shown
	if now then -- вышел посреди сцены: камера возвращается так же плавно
		local at = view:PointToObjectSpace((now :: Tow).model:GetPivot().Position)
		aimed = clamp(math.atan2(-at.X, -at.Z), -0.7, 0.7)
	end
	return view * A(0, aimed * 0.6 * shown, 0) * A(-0.09 * shown, 0, 0)
end

-- Правит третий: одна полоса за нажатие, от той, где он сейчас.
function Tube.steer(way: number)
	local w = now
	if w and w.mine and way ~= 0 and w.near < 0.5 and not w.start then
		w.lane = clamp((w.lane or math.round(w.x / Balance.LANE)) + way, -1, 1)
		Sound.play("lane", 1.15 + math.random() * 0.1, 0.7)
		Net.Send("Tow.Lane", w.lane)
	end
end
function Tube.aim(lane: number)
	if now then
		now.lane = lane
	end
end

-- Подсечка: третий бросает сани и проносит верёвку перед хранителем (Trip). Возвращает, началась ли.
function Tube.trip(hit: boolean): boolean
	local w = now
	if not w or w.start or not Trip.can() then
		return false
	end
	local off = w.x - w.sx
	local side = if abs(off) > 2 then math.sign(off) else -Guard.side
	Trip.begin(Snare.new(side, hit, { x = 0, z = 0 }, w.x, w.was - w.at, w.vx, w.sv - w.v, Guard.x, w.was - Guard.d), w.mine)
	w.lane = nil
	return true
end

-- Высота, на которой сани прошли это место.
local function height(w: Tow, d: number): number
	local p = w.past
	for i = #p, 1, -1 do
		if p[i].d <= d then
			local b = p[i + 1]
			return if b then p[i].y + (b.y - p[i].y) * (d - p[i].d) / max(0.01, b.d - p[i].d) else p[i].y
		end
	end
	return if p[1] then p[1].y else 0
end

-- Для EggRide: тело третьего и где он едет. high: над дорогой, turn: куда повёрнут вместе с ватрушкой от хода саней.
function Tube.rider(): (Double.Double?, { at: number, x: number, high: number, turn: number, tube: CFrame, d: any }?)
	local w = now
	if not w or w.start or not w.d then
		return nil, nil
	end
	return w.d, { at = w.at, x = w.x, high = height(w, w.at) + w.h, turn = w.yaw + w.turn + w.aside, tube = w.model:GetPivot(), d = w.d }
end
-- На ватрушку свалился вес: просела, снег из-под края. drag: какую долю хода потеряла, верёвка её догонит рывком.
function Tube.thud(v: number, drag: number?)
	local w = now
	if w then
		w.sagV -= v
		w.v *= 1 - (drag or 0)
		Fx.burst(Path.frame(w.at, w.x, 0.4), 4 + math.floor(v), { color = Color3.new(1, 1, 1), size = 2, life = 0.5, speed = 9 + 1.5 * v, smoke = true })
	end
end
-- Позу ведёт другой (held: EggRide, иначе он едет сам): суставы переходят от прежней к новой, а не прыгают. Зовётся, когда поза кадра уже стоит.
function Tube.settle(dt: number, held: boolean)
	local w = now
	local d = w and w.d
	if not w or not d or w.start then
		return
	end
	if held ~= w.held then
		w.held, w.old, w.mix = held, w.last, 0
	end
	w.mix = min(1, w.mix + dt / 0.35)
	local tube, old = w.model:GetPivot(), w.old
	if old and w.mix < 1 then
		local k = ease(w.mix)
		d.root.CFrame = tube * old.root:Lerp(tube:ToObjectSpace(d.root.CFrame), k)
		for name, j in d.joints do
			j.motor.C0 = old.joints[name]:Lerp(j.motor.C0, k)
		end
	end
	local joints = {}
	for name, j in d.joints do
		joints[name] = j.motor.C0
	end
	w.last = { root = tube:ToObjectSpace(d.root.CFrame), joints = joints }
end

local function bump(w: Tow, s: Sim.State, item: Track.Item, x: number)
	w.hit[item.id] = true
	local wide = item.r > 1.2 * Balance.LANE
	if wide and item.kind == "bar" then
		w.want.duck = 0.55
		return
	elseif wide then
		w.vh = 25 -- перескакивает следом за санями
		Sound.play("jump", 1.3, if w.mine then 0.7 else 0.35)
		return
	end
	local side = if x > w.x then -1 else 1
	if w.snared or Tube.egg and Tube.egg.busy then
		w.vh = 14 -- разгон держит верёвка: ящик разлетелся, а он только подскочил. С яйцом в руках тоже
	else
		w.vh, w.vx, w.v = 24, w.vx * 0.3 + 34 * side, w.v * 0.72
		w.goal += 2 * pi * side
		w.want.reel = 1
		w.load = nil -- толчок дошёл и до груза на верёвке
	end
	local at = Path.frame(item.d, x, 0)
	TrackView.smash(item.id, at.LookVector * max(w.v, 40))
	Fx.burst(at * CF(0, 2, 0), 14, { color = Color3.new(1, 1, 1), size = 3.2, life = 0.5, speed = 26, smoke = true })
	Sound.play("smash", 1.15, if w.mine then 1 else 0.45)
	if w.mine then
		Fx.shake(2)
	end
end
-- Монеты и препятствия на пройденном отрезке.
local function touch(w: Tow, s: Sim.State, from: number)
	for index = math.max(0, (from - 4) // Track.CHUNK), math.max(0, (w.at + 4) // Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.d < from - 2 or item.d > w.at + 3 or s.taken[item.id] then
				continue
			end
			local x = Sim.itemX(item, s.t)
			if item.kind == "coin" then
				if not w.got[item.id] and w.want.reel < 0.5 and abs(x - w.x) < Rules.GRAB and abs(item.y - 2 - w.h - height(w, item.d)) < 9 then
					w.got[item.id] = true
					w.want.joy = 0.3
					local at = TrackView.take(item.id, true)
					if at then
						Fx.coin(at)
					end
					if w.mine then
						Tube.count += 1
						Tube.charge = min(Rules.NEED * Rules.SPARE, Tube.charge + 1)
						Sound.play("coin", 1.4 + min(0.6, (Tube.count % Rules.PUSH) * 0.06))
						Net.Send("Tow.Coin", item.id)
					end
				end
			elseif BUMP[item.kind] and not w.hit[item.id] and abs(x - w.x) < item.r + 2.2 and w.h < item.h then
				bump(w, s, item, x)
			end
		end
	end
end

-- Сила вдоль дороги на верёвке длиной goal.
local function tow(w: Tow, gap: number, v: number, sv: number, goal: number): number
	local e = gap - goal
	local push = -22 * clamp(v / 6, 0, 1) -- снег тормозит
	if e > 0 or w.near > 0.05 then
		local k = if e > 0 then clamp(e / 0.6, 0, 1) else w.near
		push += (if e > 0 then min(e, 14) * 60 else e * 26 * w.near) + 9 * (sv - v) * k
	elseif gap < 9 then
		push += (sv - v) * 6 - (9 - gap) * 30 -- не въезжает в сани
	end
	return push
end
-- Сила вбок: к своей полосе, а когда прижата к саням, то сбоку от них.
local function steer(w: Tow, x: number, vx: number, sx: number): number
	local egg = Tube.egg
	-- С яйцом держится левее саней: там его видит второй, а не смотрит на него сквозь себя.
	local free = clamp(if egg and egg.busy and (egg.pin or not w.lane) then sx + Rules.EGG elseif w.lane then w.lane * Balance.LANE else sx, sx - Rules.ROPE, sx + Rules.ROPE)
	local to = clamp(free + (sx + w.side * (if w.tight then 9 else Rules.SIDE - 3.5 * w.close) - free) * w.near, -EDGE, EDGE)
	return (to - x) * 30 - vx * 5.6
end
-- Один шаг: сани в sd со скоростью sv, ватрушка на верёвке.
local function swing(w: Tow, dt: number, sd: number, sv: number, sx: number, ride: boolean)
	local push = tow(w, sd - w.at, w.v, sv, Rules.GAP + (3 - 6 * w.close - Rules.GAP) * w.near)
	w.jerk += (clamp(push / 260, 0, 1) - w.jerk) * (1 - exp(-dt * 14))
	w.v = max(0, w.v + push * dt)
	w.at += w.v * dt
	if ride then
		w.vx += steer(w, w.x, w.vx, sx) * dt
	else
		w.vx *= exp(-dt * 5)
	end
	w.x += w.vx * dt
	if abs(w.x) > EDGE then
		w.x, w.vx = clamp(w.x, -EDGE, EDGE), -0.4 * w.vx
	end
end
-- Подскок и вращение, одинаковые везде.
local function hop(w: Tow, dt: number)
	w.vh -= 95 * dt
	w.h += w.vh * dt
	if w.h <= 0 then
		if w.vh < -15 then
			Fx.burst(Path.frame(w.at, w.x, 0.4), 6, { color = Color3.new(1, 1, 1), size = 2, life = 0.4, speed = 16, smoke = true })
			w.vh *= -0.34
		else
			w.vh = 0
		end
		w.h = 0
	end
	w.turnV += ((w.goal - w.turn) * 34 - w.turnV * 8.2) * dt
	w.turn += w.turnV * dt
end

-- Крутой поворот: здесь ватрушка настоящий груз на верёвке, в координатах мира (Skid.pull), а не точка сбоку от саней.
-- Где она на дороге: от прошлого места, поэтому без скачков.
local function locate(w: Tow, r: Skid.Load)
	local p = V3(r.x, 0, r.z)
	for _ = 1, 3 do
		local road = Path.frame(w.at, 0, 0)
		local look, right = road.LookVector * V3(1, 0, 1), road.RightVector * V3(1, 0, 1)
		local off = p - road.Position * V3(1, 0, 1)
		w.at += off:Dot(look.Unit)
		w.x = off:Dot(right.Unit)
	end
	local road = Path.frame(w.at, 0, 0)
	local look, right = (road.LookVector * V3(1, 0, 1)).Unit, (road.RightVector * V3(1, 0, 1)).Unit
	local v = V3(r.vx, 0, r.vz)
	w.v, w.vx = max(0, v:Dot(look)), v:Dot(right)
	return look, right
end
-- mix: насколько она уже груз (0..1). Вход и выход плавные: на прямой складываются оба счёта.
local function haul(w: Tow, dt: number, n: number, mix: number, sd: number, step: number, sv: number, sx: number, hook: Vector3, bent: boolean)
	local was = w.hook or hook
	local r: Skid.Load = w.load or { x = 0, z = 0, vx = 0, vz = 0 }
	if not w.load then
		local road = Path.frame(w.at, w.x, 0)
		local v = (road.LookVector * V3(1, 0, 1)).Unit * w.v + (road.RightVector * V3(1, 0, 1)).Unit * w.vx
		r.x, r.z, r.vx, r.vz = road.Position.X, road.Position.Z, v.X, v.Z
		w.load, w.course = r, math.atan2(-v.X, -v.Z)
	end
	local go = (hook - was) / dt
	local look, right = locate(w, r)
	local h = dt / n
	local at, x, along, side = w.at, w.x, w.v, w.vx
	for i = 1, n do
		local p = was:Lerp(hook, (i - 1) / n)
		local ax, az = Skid.pull(r, p.X, p.Z, go.X, go.Z)
		local gap = sd - step * (1 - i / n) - at
		local ov, ox = tow(w, gap, along, sv, Rules.GAP + (3 - Rules.GAP) * w.near * (1 - mix)), steer(w, x, side, sx)
		-- Тот, кто на ней едет, правит и здесь, но слабее верёвки. У бровки снег глубже и сам выталкивает обратно.
		local push = if w.lane then clamp((w.lane * Balance.LANE - x) * 1.5, -12, 12) else 0
		push -= math.sign(x) * 70 * max(0, abs(x) - EDGE + 1.5)
		local slow = if bent or gap - HOOK.Z > Start.CLOSE then 0 else -Start.DRAG * max(0, along - sv) -- сани дёрнули вбок и она разогналась: вровень с ними не выезжает
		local fx = (1 - mix) * (look.X * ov + right.X * ox) + mix * (ax + right.X * push + look.X * slow)
		local fz = (1 - mix) * (look.Z * ov + right.Z * ox) + mix * (az + right.Z * push + look.Z * slow)
		r.vx += fx * h
		r.vz += fz * h
		r.x += r.vx * h
		r.z += r.vz * h
		along, side = r.vx * look.X + r.vz * look.Z, r.vx * right.X + r.vz * right.Z
		at += along * h
		x += side * h
		if i == n then
			w.jerk += (clamp((fx * look.X + fz * look.Z) / 260, 0, 1) - w.jerk) * (1 - exp(-dt * 14))
		end
	end
	locate(w, r)
end

local function links(w: Tow, sled: CFrame, tube: CFrame, snare: Snare.Snare?)
	local a, b = sled * HOOK, tube * TIED
	local far, floor = (b - a).Magnitude, Path.frame(w.at, w.x, 0).Position.Y + 0.25
	if snare then
		-- Длина та же, лишнее провисает. Зацепилась за лапу: ломаная через неё.
		local via = if snare.held and not snare.slip then Path.frame(w.was - snare.pz, snare.px, 1.3).Position else nil
		local one = if via then clamp(math.round(LINKS * (via - a).Magnitude / ((via - a).Magnitude + (b - via).Magnitude)), 1, LINKS - 1) else LINKS
		local last = a
		for i, link in w.rope do
			local from, to = if via and i > one then via else a, if via and i <= one then via else b
			local u = if i <= one then i / one else (i - one) / (LINKS - one)
			local long = (to - from).Magnitude
			local p = from:Lerp(to, u) - V3(0, if via then 0 else 4 * u * (1 - u) * math.sqrt(0.375 * long * max(0.05, LONG - long)), 0)
			p = V3(p.X, max(p.Y, floor), p.Z)
			link.Size = V3(0.35, 0.35, (p - last).Magnitude + 0.12)
			link.CFrame = CFrame.lookAt((last + p) / 2, p)
			last = p
		end
		return
	end
	local slack = 0.35 - 0.25 * w.loose.x + 0.42 * clamp(Rules.GAP - 8.3 - 0.5 * w.loose.x - far, 0, 12) -- провисает, когда ватрушка близко
	local last = a
	for i, link in w.rope do
		local u = i / LINKS
		local p = a:Lerp(b, u) - V3(0, 4 * slack * u * (1 - u), 0)
		if p.Y < floor then
			p = V3(p.X, floor, p.Z)
		end
		link.Size = V3(0.35, 0.35, (p - last).Magnitude + 0.12)
		link.CFrame = CFrame.lookAt((last + p) / 2, p)
		last = p
	end
end

-- gaze: на что смотрит третий, пока ждёт.
-- Каждый кадр, когда сани уже на месте. ride: дорога идёт, иначе сцена и ватрушка ждёт рядом с санями.
function Tube.step(dt: number, s: Sim.State, party: any, phase: string, busy: boolean, gaze: Vector3?)
	local w = now
	if not w or dt <= 0 and not w.start then
		return
	end
	local road = Path.frame(s.d)
	local off = road:PointToObjectSpace(party.frame.Position)
	local sd, sx = s.d - off.Z, off.X
	local step = sd - w.was
	if abs(step) > 45 then -- склейка: сани переставили, ватрушка с ними
		w.at += step
		w.load, w.hook, w.loose.x, w.loose.v = nil, nil, 0, 0
		table.clear(w.past)
		step = 0
	end
	local sv = if dt > 0 then max(0, step / dt) else 0
	w.was, w.sx, w.sv = sd, sx, sv
	local lift = Path.frame(sd, sx, 0):PointToObjectSpace(party.frame.Position).Y
	local p = w.past
	if #p == 0 or sd > p[#p].d + 1.2 then
		table.insert(p, { d = sd, y = lift })
		if #p > 60 then
			table.remove(p, 1)
		end
	else
		p[#p].y = lift
	end
	w.go = w.go or phase ~= "start"
	local start = w.start
	if start then
		local tube, sat = Start.step(start, dt, s, party, party.frame * HOOK, w.d, w.doll, gaze, w.pull, w.mine)
		w.model:PivotTo(tube)
		w.hook = party.frame * HOOK
		local from = w.at
		w.at, w.x, w.h = start.d0 - start.tube.Z, start.tube.X, start.tube.Y
		if start.mode == "fly" and phase == "ride" then
			touch(w, s, from) -- монеты и ящики по дороге
		end
		if sat then
			w.start, w.goal, w.turn = nil, 0, 0
			w.loose.x = 1 -- ещё груз на верёвке, к обычной езде отпускается плавно
			w.v, w.vx, w.vh = -start.tv.Z, start.tv.X, start.tv.Y
			w.pitch, w.yaw, w.roll = start.turn.X, start.turn.Y, start.turn.Z
			for i = 2 * LINKS, LINKS + 1, -1 do
				w.rope[i]:Destroy()
				w.rope[i] = nil
			end
		end
		return
	end
	local ride = phase == "ride"
	-- Хранитель догоняет или впереди обрыв: верёвка подбирается, ватрушка едет сбоку от саней, с другой от него стороны.
	local hill = if s.race then nil else Hills.at(s.d)
	local fly = hill ~= nil and s.d > hill.a + 0.35 * (hill.crest - hill.a) and s.d < hill.foot + 10
	local tripped = Trip.tube() ~= nil
	local egg = Tube.egg
	local hide = w.go and not tripped and (not ride or busy or fly or Guard.lead < (if w.near > 0.5 then 70 else 58) - (if egg and egg.busy then 14 else 0)) -- с яйцом прижимается позже: за санями его видно всем
	if egg and not egg.busy and hide and w.side ~= egg.side then
		hide = w.near < 0.1 -- яйцо прикатится с другого бока: сперва отходит назад, потом прижимается с этой стороны
	end
	if hide and w.near < 0.1 then
		w.side = if egg then egg.side elseif sx > 9 then -1 elseif sx < -9 then 1 else -Guard.side
	end
	w.tight = w.side == Guard.side and Guard.lead < 70
	if not tripped then
		w.near = clamp(w.near + (if hide then 1.5 else -1.1) * dt, 0, 1)
	end
	w.close += ((if phase == "caught" or phase == "waiting" then 1 else 0) - w.close) * (1 - exp(-dt * 3))
	local near = w.near
	w.near = ease(near)
	local from = w.at
	-- Крутой поворот: чуть раньше дуги и ещё пока ватрушка качнётся после неё.
	local bent = ride and not s.race and near < 0.05 and sv > 20 and Track.turnOver(s.seed, sd - 1.6 * sv, sd + 0.6 * sv) ~= nil
	local loose = Skid.chase(w.loose, if bent then 1 else 0, 6, dt)
	if not bent and loose < 0.02 then
		w.loose.x, w.loose.v, loose = 0, 0, 0
	end
	local hook = party.frame * HOOK
	local snare = if ride then Trip.tube() else nil
	if snare then
		w.snared = true
		if snare.slip and not snare.spun then -- верёвка сорвалась с лапы: его закрутило
			snare.spun = true
			w.goal += 2 * pi * snare.side
			w.want.reel = 1
			Sound.play("jump", 1.5, if w.mine then 0.8 else 0.4)
		end
		w.at, w.x, w.v, w.vx, w.load, loose = sd - snare.z, snare.x, max(0, sv - snare.vz), snare.vx, nil, 0
		w.loose.x, w.loose.v = 0, 0
		w.jerk += (snare.tight - w.jerk) * (1 - exp(-dt * 14))
	elseif w.snared then
		w.snared, w.want.joy = false, 0.6
		w.side = if w.x < sx then -1 else 1 -- у саней едет с того бока, где оказалась
		w.loose.x, w.loose.v, loose = 1, 0, 1 -- дальше такой же груз на верёвке, к обычной езде отпускается плавно
	end
	if loose > 0 then
		haul(w, dt, Skid.count(dt), clamp(loose, 0, 1), sd, step, sv, sx, hook, bent)
	else
		w.load = nil
	end
	w.hook = hook
	local n = math.ceil(dt * 120)
	for i = 1, n do
		if loose == 0 and not snare then
			swing(w, dt / n, sd - step * (1 - i / n), sv, sx, w.go and sv > 1 or w.near > 0)
		end
		hop(w, dt / n)
	end
	w.near = near
	local want = w.want
	want.duck, want.joy, want.reel = max(0, want.duck - dt), max(0, want.joy - dt), max(0, want.reel - 1.1 * dt)
	if ride and w.near < 0.6 and sv > 20 then
		touch(w, s, from)
	end
	-- Поза ватрушки
	local gap = max(4, sd - w.at)
	local k = 1 - exp(-dt * 10)
	local slope = (height(w, w.at + 2.5) - height(w, w.at - 2.5)) / 5
	local r = w.load
	local base = Path.frame(w.at, w.x, height(w, w.at) * (1 - loose) + w.h) -- на крутом повороте сани приподняты креном, ей это ни к чему
	local slip, face = w.vx, math.atan2(w.x - sx, gap) * (1 - ease(w.near))
	if snare then
		local held = snare.held and not snare.slip
		face = math.atan2(w.x - (if held then snare.px else sx), max(1.5, snare.z - (if held then snare.pz else Snare.HOOK))) * ease(snare.t / 0.5)
	elseif r then
		-- Смотрит туда, куда её тянет верёвка. slip: насколько едет боком к этому направлению.
		base = base.Rotation + V3(r.x, base.Position.Y, r.z)
		local to = base:PointToObjectSpace(hook)
		face += (math.atan2(-to.X, -to.Z) - face) * loose
		slip += (w.vx * math.cos(face) + w.v * sin(face) - slip) * loose
		local course = math.atan2(-r.vx, -r.vz)
		local spin = (w.course - course + pi) % (2 * pi) - pi
		w.course = course
		Skid.chase(w.arc, clamp(spin / dt / 0.75, -1.2, 1.2) * loose, 9, dt)
	else
		Skid.chase(w.arc, 0, 9, dt)
	end
	w.yaw += (face - w.yaw) * k
	w.roll += (clamp(-slip * (0.0085 - 0.0025 * loose), -0.32, 0.32) - w.roll) * k
	w.pitch += (clamp(math.atan(slope) + w.vh * 0.012, -0.5, 0.5) + 0.12 * w.jerk - w.pitch) * k
	w.bob += dt * clamp(w.v / 14, 0, 9)
	local rough = 0.16 * clamp(w.v / 90, 0, 1) * abs(sin(w.bob))
	base *= CF(0, 0.3 - 0.25 * loose + 2.4 * loose * abs(sin(w.roll)) + rough, 0) -- кренится через край, а не сквозь снег
	-- Горячее яйцо: разворачивается к нему, клонится и проседает под тем, кто свесился.
	local h = dt / n
	for _ = 1, n do
		w.asideV += (((if egg then egg.aside else 0) - w.aside) * 42 - w.asideV * 12) * h
		w.aside += w.asideV * h
		w.sagV += (-240 * w.sag - 15 * w.sagV) * h
		w.sag = max(-0.4, w.sag + w.sagV * h)
	end
	w.tip += ((if egg then egg.tip else 0) - w.tip) * k
	local tube = base * CF(0, w.sag + 1.2 * abs(w.tip), 0) * A(w.pitch, w.yaw + w.turn, w.roll + 0.03 * sin(w.bob * 1.7) * clamp(w.v / 90, 0, 1)) * A(0, w.aside, 0) * A(-w.tip, 0, 0)
	w.model:PivotTo(tube)
	local seen = Start.on
	if seen then -- камера сцены ещё едет за ним
		seen.c, seen.v = V3(w.x, 1.9, seen.d0 - w.at), V3(w.vx, 0, -w.v)
	end
	links(w, party.frame, tube * A(0, -w.turn - w.aside, 0), snare)
	-- Снег из-под края на виражах
	w.spray -= dt
	if w.spray <= 0 and w.h < 0.2 and abs(slip) > (if r then 13 else 22) and w.v > 30 then
		w.spray = 0.06
		Fx.burst(base * CF(2.6 * math.sign(slip), 0.2, 1), 3, { color = Color3.new(1, 1, 1), size = 2.2, life = 0.42, speed = 15, smoke = true })
	end
	-- Человек
	local d, doll = w.d, w.doll
	if d and doll then
		local q = w.pull
		local function to(key: string, value: number, rate: number)
			(q :: any)[key] += (value - (q :: any)[key]) * (1 - exp(-dt * rate))
		end
		q.t += dt
		to("side", clamp(w.vx / 42, -1, 1) * (1 - loose), 9)
		q.arc, q.turn = w.arc.x, loose
		to("back", w.jerk, 12)
		to("air", clamp((w.h + max(0, height(w, w.at) - 1)) / 3.5, 0, 1), 12)
		to("duck", if w.want.duck > 0 then 1 else 0, 12)
		to("joy", if w.want.joy > 0 then 1 else 0, 14)
		to("reel", clamp(w.want.reel * 1.6, 0, 1), 8)
		local scared = if phase == "caught" then 0.85 + 0.15 * sin(q.t * 9) -- замер вполоборота и дрожит
			elseif snare then 0.7 * ease((snare.t - 0.1) / 0.2)
			elseif ride and w.near > 0.4 and w.go and Guard.lead < 70 then 0.5 + 0.5 * clamp(sin(q.t * 1.6) * 3, -1, 1)
			else 0
		to("fear", scared, 7)
		q.way = if w.side > 0 then -1 else 1
		if not w.held then
			local o = HillMan.tow({ k = d.stand / 3, stand = d.stand }, tube, q)
			d.root.CFrame = o.at * CF(0, d.stand, 0)
			Stance.put(doll, o.at, Stance.turnTo(doll, o.name, o.s, dt, o.soft), dt, o.o)
		end
	end
end
return Tube
