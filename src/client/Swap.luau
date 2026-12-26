--!strict
-- Смена мест на горке: кнопка у обоих, сцена в полёте, поводья и камера. Кто и как прыгает, лежит в SwapWays, ход времени в PairTape.tempo, правила в Sim и Pairs.
-- Поза считается от места саней на горке, поэтому каюр и друг видят одно и то же, а частота экрана ничего не меняет. Замедляется только показ ленты.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Hills = require(Shared:WaitForChild("Hills"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Guard = require(script.Parent.Guard)
local TrackView = require(script.Parent.TrackView)
local Path = require(script.Parent.Path)
local Double = require(script.Parent.Double)
local DuelRider = require(script.Parent.DuelRider)
local Film = require(script.Parent.PairFilm)
local PairTape = require(script.Parent.PairTape)
local Kit = require(script.Parent.DiveKit)
local Ways = require(script.Parent.SwapWays)
local Move = require(script.Parent.SnowMove)
local Man = require(script.Parent.SnowMan)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Swap = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp
local ease = Kit.ease

-- old: кто рулил, new: кто сядет за руль. lead: я тот, кто рулил. pose, rel: с чего каждый начал, в осях саней.
type Body = { d: Double.Double?, pose: Film.Flat, rel: CFrame, c: any, keys: { any }, root: CFrame }
type Scene = { old: Body?, new: Body, way: Ways.Way?, s: Sim.State, party: any, lead: boolean, t: number, q: number, after: number, hill: Hills.Hill?, did: { [string]: boolean }, a: Vector3, b: Vector3, cam: CFrame, fov: number }
local now: Scene? = nil
local flying = false -- лента полёта уже целиком здесь
local OVER = 2.5 -- на этом q оба сидят
local LAND = 0.36 -- столько секунд в единице q после посадки

local function once(o: Scene, name: string, at: number): boolean
	if o.did[name] or o.q < at then
		return false
	end
	o.did[name] = true
	return true
end

---------------------------------------------------------------------------
-- Поводья: два ремня от рук каюра к первому ряду упряжки
---------------------------------------------------------------------------
local LINKS, TAIL = 26, 6
local LEATHER = Color3.fromHex("5E2F17")
type Rein = { parts: { BasePart }, tip: Vector3, k: number }
local reins: { Rein } = {}
local shown = 0 -- 0..1: насколько они в руках
local clock = 0
local loose: { from: Vector3, t: number }? = nil
local function cut()
	for _, r in reins do
		for _, part in r.parts do
			part:Destroy()
		end
	end
	table.clear(reins)
	shown = 0
end
local function build()
	for i = 1, 2 do
		local r: Rein = { parts = {}, tip = Vector3.zero, k = 0 }
		for k = 1, LINKS + TAIL do
			local part = Make.part(V3(0.2, 0.2, 1), CFrame.identity, LEATHER, Rig.root)
			part.CastShadow = false
			r.parts[k] = part
		end
		reins[i] = r
	end
end
-- free: 0 натянуты в руках, 1 летят сами и вьются. За точкой to висит свободный хвост ремня.
local function lay(r: Rein, from: Vector3, to: Vector3, free: number, phase: number, back: CFrame)
	local gap = to - from
	local sag = 0.05 * gap.Magnitude + 0.25
	local last = from
	for k = 1, LINKS + TAIL do
		local u = math.min(1, k / LINKS)
		-- Волна бежит по ремню от упряжки к свободному концу и к концу растёт.
		local w = clock * 12 - k * 0.34 + phase
		local wave = free * u * u
		local p = from:Lerp(to, u) - V3(0, sag * 4 * u * (1 - u), 0) + back:VectorToWorldSpace(V3(0.45 * sin(w * 0.8 + 1), 0.7 * sin(w), 0)) * wave
		local tail = k - LINKS
		if tail > 0 then
			local droop = V3(0.05 * sin(w), -0.21, 0.05)
			local fling = V3(0.13 * sin(w * 0.8), 0.07 + 0.2 * sin(w), 0.27)
			p = last + back:VectorToWorldSpace(droop:Lerp(fling, free))
		end
		local d = p - last
		local long = math.max(0.05, d.Magnitude + 0.06)
		local thick = 0.11 * math.max(0.05, shown)
		local part = r.parts[k]
		if math.abs(part.Size.Z - long) > 0.02 or math.abs(part.Size.X - thick) > 0.005 then
			part.Size = V3(thick, thick, long)
		end
		part.CFrame = CFrame.lookAt(last + d / 2, p + Vector3.zAxis * 1e-4)
		last = p
	end
	r.tip = to
end
-- Где вьются свободные концы, в осях саней: подлетели над козлами, повисли и пошли вниз, к рукам нового каюра.
local function fly(o: Scene, i: number): Vector3
	local side = if i == 1 then -1 else 1
	local from = o.party.frame:PointToObjectSpace(if loose then loose.from else reins[i].tip)
	local a = o.a
	return Film.track({
		{ 0, from }, { 0.22, a + V3(1.8 + 0.8 * side, 3.4, -1.2) }, { 0.5, a + V3(2.3 + 0.7 * side, 4.6, -2.6) }, { 0.76, a + V3(1.6 + 0.5 * side, 3.6, -2.4) }, { 0.95, a + V3(0.5 + 0.3 * side, 1.6, -1.9) },
	}, o.q)
end
local LET = 0.03 -- отпустил
local GRIP = 0.9 -- поймал
-- driver: у кого они сейчас в руках.
local function rope(dt: number, driver: Double.Double?, party: any, on: boolean)
	local pull = party.pets[1]
	if not on or not pull then
		if #reins > 0 then
			shown -= dt / 0.35
			if shown <= 0 then
				cut()
				return
			end
		else
			return
		end
	else
		shown = math.min(1, shown + dt / 0.35)
	end
	if #reins == 0 then
		build()
	end
	local o = now
	local pair = party.pets[2]
	for i, r in reins do
		local side = if i == 1 then -1 else 1
		local near = if pair and pair.row == pull.row and (pair.lane > 0) == (side > 0) then pair else pull
		local to = (near.neck or party.frame.Position) + party.frame.RightVector * 0.5 * side
		local d = driver
		local tip: Vector3, free = r.tip, 0
		local hand = d and not d.gone and Move.hand(d.model, if i == 1 then "Left" else "Right")
		if o and o.old and o.q > LET and o.q < 1.25 then
			free = ease((o.q - LET) / 0.12) * (1 - ease((o.q - GRIP) / 0.1))
			local get = if i == 2 then GRIP else GRIP + 0.14 -- правая ловит оба, левая перехватывает
			local palm = o.new.d and Move.hand(o.new.d.model, if i == 1 and o.q > get then "Left" else "Right")
			tip = party.frame * fly(o, i)
			if palm then
				tip = tip:Lerp(palm, ease((o.q - GRIP + 0.13) / 0.13) * (if i == 1 and o.q > get then ease((o.q - get) / 0.1) else 1))
			end
		elseif hand then
			tip = hand
		end
		lay(r, to, tip, free, i * 1.9, party.frame)
	end
end

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
function Swap.on(): boolean
	return now ~= nil
end
function Swap.busy(): boolean
	return now ~= nil
end
function Swap.flying(): boolean
	return flying
end
local function body(d: Double.Double, pose: Film.Flat, keys: { any }, party: any): Body
	return { d = d, pose = pose, rel = party.frame:ToObjectSpace(d.root.CFrame), c = { pal = d, dt = 0, mark = {}, t = 0, at = d.root.CFrame }, keys = keys, root = d.root.CFrame }
end
local function seats(party: any): (Vector3, Vector3)
	return party.seat + V3(0, 1.2, -1.5), party.hind
end
function Swap.play(o: { front: DuelRider.Rider, back: Double.Double, s: Sim.State, party: any, lead: boolean, sit: Film.Flat })
	local hill = Hills.at(o.s.d)
	if not hill then
		return
	end
	local way = Ways.of(hill.id, o.party.sled.id)
	local a, b = seats(o.party)
	local cam, r = Env.camera(), o.front.at
	local sit = Film.flat({ hip = { r.hip, r.hip }, knee = { r.knee, r.knee }, arm = { r.arm + r.skew, r.arm - r.skew }, fold = r.fold, splay = r.splay, lean = r.lean, neck = r.neck, turn = r.turn, twist = r.twist })
	now = {
		old = body(o.front.d, sit, way.old, o.party), new = body(o.back, o.sit, way.new, o.party), way = way, s = o.s, party = o.party, lead = o.lead, t = 0, q = -9, after = 0, hill = hill, did = {}, a = a, b = b,
		cam = CFrame.identity, fov = cam.FieldOfView,
	}
	loose = nil
	TrackView.sweep(hill.crest - 30, hill.land + 70, -17, 13) -- камера идёт вдоль левого борта
end
-- Второй вышел: оставшийся перелезает на козлы сам.
function Swap.climb(rider: DuelRider.Rider?, party: any, s: Sim.State)
	flying, now = false, nil
	if rider then
		local a, b = seats(party)
		now = { old = nil, new = body(rider.d, Ways.BACK, Ways.CLIMB, party), way = nil, s = s, party = party, lead = false, t = 0, q = 0, after = 0, hill = nil, did = {}, a = a, b = b, cam = CFrame.identity, fov = 70 }
	end
end
-- Лента полёта целиком на руках: с этого кадра ход времени ведёт сцена.
function Swap.fly(_s: Sim.State)
	flying = true
end
function Swap.landed()
	flying = false
end
function Swap.rate(s: Sim.State, left: number): number
	local o = now
	local tau = Hills.tau(s.d)
	return if flying and o and o.hill then PairTape.tempo(tau or 0, o.lead, left) else 1
end

-- Точка, которую держат, и куда смотрит опора.
local function spot(o: Scene, h: Ways.Hold): Vector3?
	local old, new = o.old, o.new
	if not old or not old.d or not new.d or old.d.gone or new.d.gone then
		return nil
	end
	local side = if h.limb == "LH" then -1 else 1
	local me = if h.who == 1 then old.root else new.root
	if h.to == "rail" then
		local x, y = Ways.rail(o.party.sled.id, h.z or 0.5)
		return o.party.frame * V3(if h.who == 1 then x else -x, (o.a.Y + o.b.Y) / 2 + y, o.a.Z + (o.b.Z - o.a.Z) * (h.z or 0.5))
	elseif h.to == "palms" then
		return old.root.Position:Lerp(new.root.Position, 0.5) + me.RightVector * 0.45 * side
	elseif h.to == "hands" then
		return old.root.Position:Lerp(new.root.Position, 0.5) + V3(0, 0.55, 0) + me.RightVector * 0.42 * side
	end
	return old.root.Position:Lerp(new.root.Position, 0.52) + me.RightVector * (if h.who == 1 then -0.35 else -0.35)
end

local function move(o: Scene, b: Body, who: number, dt: number)
	local d = b.d
	if not d or d.gone then
		return
	end
	local pose, at = Ways.at(b.keys, o.q, o.a, o.b)
	if o.way == Ways.SIDES then
		local _, y = Ways.rail(o.party.sled.id, 0.5)
		at += V3(0, (y - 1.2) * Kit.gate(o.q, -0.1, 0.62, 0.2, 0.25), 0)
	end
	-- Договорились у самого края: из сидячей позы догоняет сцену.
	local k = ease(o.t / 0.28)
	if k < 1 then
		pose, at = Film.mix(b.pose, pose, k), b.rel:Lerp(at, k)
	end
	-- Ветер в полёте и дрожь мышц: ноги и руки не застывают.
	local air = Kit.gate(o.q, 0.05, 0.85, 0.15)
	local w = o.t * 9 + who * 2
	for i, g in { 0.1, -0.1, 0.12, -0.12, 0.05, -0.05, 0, 0, 0.05, 0.05, 0.03, 0.04 } do
		pose[i] += g * air * sin(w + i)
	end
	-- Встретились глазами.
	b.root = o.party.frame * at
	pose = Kit.live(b.c, pose)
	b.pose = pose
end

-- Поправка к позе хранителя.
function Swap.pose(rig: Rig.Rig, o: any)
	local n = now
	if n and n.old and rig == Guard.rig then
		if n.did.wow then
			Ways.wow(rig, o, n.after)
		end
	end
end
local function calm()
	local rig = Guard.rig
	if rig then
		rig.anim.extra, rig.anim.clasp = nil, nil
	end
end

local function sounds(o: Scene)
	local old, new = o.old, o.new
	if not old then
		if once(o, "sit", 1) then
			o.party.dipV -= 9
			Sound.play("land", 1.1, 0.6)
		end
		return
	end
	if once(o, "up", -0.85) then
		Sound.play("snow_shake", 1.15, 0.5)
	end
	if once(o, "go", 0) then
		loose = { from = reins[1] and reins[1].tip or old.root.Position, t = 0 }
		for _, b in { old, new } do
			Man.puff(b.root.Position - V3(0, 2.6, 0), 1.1)
		end
		o.party.dipV -= 8 -- оттолкнулись от саней
		Sound.play("jump", 0.8, 0.9)
		Sound.play("near", 0.85, 0.9)
	end
	if once(o, "wow", 0.3) then
		o.after = 0
		Sound.play("bo_growl", 1.3, 0.8)
	end
	local way = o.way
	if way and once(o, "meet", way.meet) then
		Sound.play(if way == Ways.LIST[4] then "snow_hit" else "near", 1.35, 0.8)
		if way == Ways.LIST[4] then
			local p = old.root.Position:Lerp(new.root.Position, 0.5)
			Fx.burst(CFrame.new(p), 12, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("FFD23D"), size = 0.8, life = 0.4, speed = 16 })
		end
	end
	if once(o, "catch", GRIP) then
		Sound.play("snow_throw", 1.35, 0.9) -- ремни хлестнули по ладони
	end
	if once(o, "sit", 1.04) then
		for _, b in { old, new } do
			if b.d and not b.d.gone then
				Man.puff(b.root.Position - V3(0, 1.6, 0), 1.3)
			end
		end
		o.party.dipV -= 12
		Sound.play("snow_hit", 0.75, 1)
		Fx.shake(2.4)
	end
end

-- Каждый кадр, когда сани уже стоят. Когда оба сели, один раз отдаёт их позы: спереди и сзади.
function Swap.update(dt: number, s: Sim.State, party: any): (Film.Flat?, Film.Flat?)
	local o = now
	if not o then
		return nil, nil
	end
	o.t += dt
	local hill = o.hill
	if not hill then
		o.q += dt / (if o.q < 1 then 0.62 else LAND)
	elseif o.did.land then
		o.q += dt / LAND
	elseif s.d < hill.lip then
		o.q = math.max(-1, (s.d - hill.lip) / math.max(40, 0.55 * s.v))
		if not s.swap then -- передумали: второй вышел ещё до края
			local old, new = o.old, o.new
			Swap.clear()
			return if old then old.pose else nil, new.pose
		end
	else
		o.q = math.min(1, Hills.tau(s.d) or 1)
		if o.q >= 1 or not flying and s.d > hill.land - 1 then
			o.did.land = true
			o.q = 1
		end
	end
	if o.did.wow then
		o.after += dt
	end
	sounds(o)
	for i, b in { o.new, o.old :: Body } do
		b.c.dt, b.c.t = dt, o.t
		move(o, b, i, dt)
	end
	for i, b in { o.new, o.old :: Body } do
		if b.d and not b.d.gone then
			Film.put(b.d, b.pose, nil, b.root)
			b.c.at = b.root
			for _, h in if o.way then o.way.holds else {} do
				if h.who == 3 - i and o.q > h.a and o.q < h.b then
					local at = spot(o, h)
					if at then
						Kit.hold(b.c, h.limb, h, at, { soft = h.soft or 0.12, lift = 0.5 })
					end
				end
			end
			b.root = Kit.limbs(b.c, b.root)
		end
	end
	if o.q >= OVER then
		local old, new = o.old, o.new
		calm()
		now = nil
		return new.pose, if old then old.pose else nil
	end
	return nil, nil
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- { q, сторона (0 сзади, минус слева), даль, выше, обзор }. Прежний каюр уходит назад: облёт от спины вперёд, к месту пассажира. Новый навстречу.
local OLD = { { -1, -0.45, 19, 5, 66 }, { 0, -1.15, 16, 1.2, 62 }, { 0.22, -2.2, 15, -0.6, 59 }, { 0.48, -2.78, 14, -0.4, 58 }, { 0.75, -2.84, 13.5, 1.2, 59 }, { 1, -2.75, 13.5, 3, 62 } }
local NEW = { { -1, -2.65, 15, 4, 66 }, { 0, -2.35, 15.5, 1, 62 }, { 0.25, -2.66, 13.5, -0.8, 55 }, { 0.48, -2.5, 12.5, -0.2, 52 }, { 0.76, -1.5, 13.5, 2, 56 }, { 1, -0.6, 16, 4.5, 62 } }
local function keyed(keys: { { number } }, q: number, i: number): number
	local one = {} :: { { any } }
	for j, k in keys do
		one[j] = { k[1], k[i] :: any }
	end
	return Film.track(one, q)
end
-- Кадр сцены. nil: обычная камера своего места.
function Swap.view(s: Sim.State, party: any): (CFrame?, number)
	local o = now
	local old = o and o.old
	if not o or not old or o.did.free then
		return nil, 0
	end
	if o.did.land and not flying then
		o.did.free = true -- дальше к новому месту подводит PairView.join
		return nil, 0
	end
	local road = Path.frame(s.d, s.x, s.y)
	local look = road.LookVector
	local base = CFrame.lookAt(road.Position, road.Position + V3(look.X, 0, look.Z)) * CFrame.new(0, (o.a.Y + o.b.Y) / 2 + 0.6, (o.a.Z + o.b.Z) / 2)
	local cam = Env.camera()
	if not o.did.cam then
		o.did.cam = true
		o.cam, o.fov = base:ToObjectSpace(cam.CFrame), cam.FieldOfView
	end
	local keys = if o.lead then OLD else NEW
	local az, r, up, fov = keyed(keys, o.q, 2), keyed(keys, o.q, 3), keyed(keys, o.q, 4), keyed(keys, o.q, 5)
	if o.way then
		local wide = Kit.gate(o.q, 0, 0.75, 0.3)
		up, r = up + o.way.high * wide, r + o.way.far * wide
	end
	local k = ease(o.t / 0.8)
	local from = o.cam.Position
	local az0 = math.atan2(from.X, from.Z)
	if az0 > 0.6 then
		az0 -= 2 * pi -- облёт всегда вдоль левого борта
	end
	az, r, up = az0 + (az - az0) * k, V3(from.X, 0, from.Z).Magnitude * (1 - k) + r * k, from.Y + (up - from.Y) * k
	local eye = base * V3(sin(az) * r, up, cos(az) * r)
	-- Держит середину между ними.
	local mid = o.new.root.Position
	if old.d and not old.d.gone then
		mid = if o.new.d and not o.new.d.gone then mid:Lerp(old.root.Position, 0.5) else old.root.Position
	end
	local aim = base.Position:Lerp(mid, 0.9)
	if Guard.rig then
		local far = Kit.nose(Guard.rig).Position - aim
		aim += far.Unit * math.min(1, far.Magnitude * 0.04) * Kit.gate(o.q, 0.2, 0.7, 0.25) -- удивлённый хранитель попадает в кадр
	end
	local to = CFrame.lookAt(eye, aim)
	local start = CFrame.new(eye) * (base * o.cam).Rotation
	return start:Lerp(to, ease(k * 1.2)) * A(0, 0, 0.05 * sin(o.t * 2.1) * k), o.fov + (fov - o.fov) * k
end

---------------------------------------------------------------------------
-- Кнопка
---------------------------------------------------------------------------
local panel: Frame, press: Ui.Button, note: TextLabel = nil :: any, nil :: any, nil :: any
local deal = false -- согласны оба: каюр может вписать обмен в ленту
local called, asked = false, false -- зовёт второй, позвал сам
local face = ""
local pop = 0
local function ask()
	if panel.Visible and not asked then
		asked, face = true, ""
		Sound.play("near", 1.3, 0.6)
		Net.Send("Pair.Ask")
	end
end
function Swap.mark(s: Sim.State): boolean
	return deal and Sim.canSwap(s)
end
-- Каждый кадр: видна ли кнопка и у кого поводья. free: других сцен нет, drive: я за рулём, front: кто на козлах, name: второй.
function Swap.ask(dt: number, s: Sim.State, party: any, free: boolean, drive: boolean, front: Double.Double?, name: string)
	clock += dt
	local hill = Hills.at(s.d)
	rope(dt, front, party, hill ~= nil and front ~= nil and s.d < hill.foot and (free or now ~= nil))
	if not hill then
		deal, called, asked = false, false, false
	end
	-- Экран пассажира отстаёт от каюра на полсекунды: у него кнопка гаснет раньше.
	local late = if drive then 0 else 0.6 * s.v
	local on = hill ~= nil and free and not deal and not now and Sim.canSwap(s) and Hills.over(s.d, s.d + 0.5 * s.v) ~= nil and s.d + late < hill.crest
	if on ~= panel.Visible then
		panel.Visible, pop, face = on, 0, ""
	end
	if not on then
		return
	end
	pop += dt
	local want = if asked then "wait" elseif called then "call" else "go"
	if want ~= face then
		face, pop = want, 0
		press.label.Text = if want == "wait" then L.t("swap_wait") else L.t("swap_go")
		press.set(if want == "wait" then Ui.C.slate elseif want == "call" then Ui.C.yellow else Ui.C.green)
		local text = if want == "wait" then L.t("swap_ask", name) elseif want == "call" then L.t("swap_call", name) else ""
		note.Text, note.TextSize = text, Ui.fitpx(text, 300, 24, true)
	end
	-- Выпрыгивает один раз; когда зовёт друг, дышит, пока не ответишь.
	local spring = 1 + 0.35 * exp(-7 * pop) * cos(16 * pop)
	press.scale.Scale = (if pop < 0.8 then spring else 1) + (if want == "call" then 0.05 * sin(clock * 8) else 0)
end

function Swap.clear()
	if now then
		calm()
	end
	now, flying, deal, called, asked, loose = nil, false, false, false, false, nil
	cut()
	if panel then
		panel.Visible = false
	end
end
function Swap.init()
	local _, safe = Ui.screen("Swap", 3)
	panel = Ui.box(safe, UDim2.new(0, 22, 0.5, 0), UDim2.fromOffset(300, 140), Vector2.new(0, 0.5))
	panel.Name, panel.Visible = "Swap", false
	press = Ui.button(panel, "", UDim2.fromOffset(0, 0), UDim2.fromOffset(250, 92), Ui.C.green, ask, { px = 32 })
	press.frame.Name = "Swap"
	note = Ui.text(panel, "", UDim2.fromOffset(2, 98), UDim2.fromOffset(300, 30), 24, { over = true, raw = true, align = Enum.TextXAlignment.Left })
	Net.On("Pair.Swap", function(ok: boolean)
		if ok then
			deal = true
			Sound.play("near", 1.6, 0.7)
		else
			called = true
			Sound.play("snow_out", 1.3, 0.8)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY) and not UserInputService:GetFocusedTextBox() then
			ask()
		end
	end)
end

return Swap
