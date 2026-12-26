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
local Act = require(script.Parent.SwapAct)
local Moves = require(script.Parent.SwapMoves)
local Move = require(script.Parent.SnowMove)
local Man = require(script.Parent.SnowMan)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Swap = { eye = nil :: { at: CFrame, v: Vector3, t: number }? }
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp
local ease = Kit.ease

-- old: кто рулил, new: кто сядет за руль. lead: я тот, кто рулил. skel: мерки тела, from и rel: с какой позы и с какого места в санях начал, off: насколько это не сошлось с началом сцены.
-- q: время сцены в секундах SwapAct, 0 край обрыва, 1.3 полозья на земле. far: за сколько до края она началась, late: с какого мига (договорились у самого края).
type Body = { d: Double.Double?, pose: Film.Flat, rel: CFrame, c: any, keys: { any }, root: CFrame, role: Act.Role?, skel: Act.Skel?, from: { [string]: CFrame }, off: { [string]: CFrame } }
type Scene = { old: Body?, new: Body, move: any, s: Sim.State, party: any, lead: boolean, t: number, q: number, far: number, pull: number, late: number, after: number, hill: Hills.Hill?, did: { [string]: boolean }, a: Vector3, b: Vector3, cam: CFrame, fov: number }
local now: Scene? = nil
local flying = false -- лента полёта уже целиком здесь
local LAND = Act.FLY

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
	local last, way = from, Vector3.zero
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
			-- Хвост продолжает ремень и загибается понемногу, а не ломается углом.
			way = way:Lerp(back:VectorToWorldSpace(droop:Lerp(fling, free)), 0.3)
			p = last + way.Unit * 0.27
		end
		local d = p - last
		way = d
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
local LET = 0.02 -- отпустил
local GRIP = 1.1 -- поймал правой оба, левая перехватывает свой чуть позже
local PASS = 1.34
-- Где вьются свободные концы, в осях саней: подлетели над козлами, повисли и пошли вниз, к рукам нового каюра.
local function fly(o: Scene, i: number): Vector3
	local side = if i == 1 then -1 else 1
	local from = o.party.frame:PointToObjectSpace(if loose then loose.from else reins[i].tip)
	return Film.track({
		{ LET, from }, { 0.3, V3(1.7 + 0.7 * side, 8.6, -2.4) }, { 0.62, V3(1.9 + 0.6 * side, 9.4, -3.6) }, { 0.92, V3(1.3 + 0.4 * side, 7.8, -3.2) }, { 1.16, V3(0.8 + 0.2 * side, 6.2, -2.4) },
	}, o.q)
end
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
		if o and o.move and o.q > -0.95 then
			free = ease((o.q - LET) / 0.2) * (1 - ease((o.q - GRIP + 0.05) / 0.2))
			local old, new = o.old :: Body, o.new
			if o.q <= LET then
				-- Правая ушла на спинку: оба ремня в левой.
				local left, right = old.d and Move.hand(old.d.model, "Left"), old.d and Move.hand(old.d.model, "Right")
				if left and right then
					tip = if i == 1 then left else right:Lerp(left, ease((o.q + 0.95) / 0.2))
				end
			else
				tip = party.frame * fly(o, i)
				local palm, left = new.d and Move.hand(new.d.model, "Right"), new.d and Move.hand(new.d.model, "Left")
				if palm and left then
					tip = tip:Lerp(palm, ease((o.q - GRIP + 0.22) / 0.22))
					if i == 1 then
						tip = tip:Lerp(left, ease((o.q - PASS) / 0.16))
					end
				end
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
-- Для замера: время сцены, сани, оба тела (первым прежний каюр), концы поводьев.
function Swap.clock(): number?
	return if now and now.old then now.q else nil
end
function Swap.sled(): CFrame
	return (now :: Scene).party.frame
end
function Swap.cast(): { Model }
	local o = now :: Scene
	return { ((o.old :: Body).d :: Double.Double).model, (o.new.d :: Double.Double).model }
end
function Swap.tips(): { Vector3 }
	return if #reins == 2 then { reins[1].tip, reins[2].tip } else {}
end
function Swap.flying(): boolean
	return flying
end
local function body(d: Double.Double, pose: Film.Flat, keys: { any }, party: any): Body
	return { d = d, pose = pose, rel = party.frame:ToObjectSpace(d.root.CFrame), c = { pal = d, dt = 0, mark = {}, t = 0, at = d.root.CFrame }, keys = keys, root = d.root.CFrame, from = {}, off = {} }
end
-- Тело сцены: мерки и с какой позы начал.
local function actor(d: Double.Double, role: Act.Role, party: any): Body
	local b = body(d, Ways.FRONT, {}, party)
	local parts: { [string]: any } = {}
	for name, j in d.joints do
		local part = j.motor.Part1
		if part then
			parts[name] = { base = j.base, low = j.motor.C1:Inverse(), size = part.Size }
			local at = CFrame.new(j.base.Position)
			b.from[name] = (at:Inverse() * j.motor.C0 * j.base:Inverse() * at).Rotation
		end
	end
	b.role, b.skel = role, Act.skel(parts)
	return b
end
local function seats(party: any): (Vector3, Vector3)
	return party.seat + V3(0, 1.2, -1.5), party.hind
end
-- Сколько секунд осталось до края: на гребне сани разгоняются вдвое, и по пути этого не сосчитать. pull: ход саней без горки.
local function ahead(s: Sim.State, lip: number, pull: number): number
	local d, v, t = s.d, s.v, 0
	while d < lip and t < 4 do
		local want = pull * Hills.pace(d)
		v += (want - v) * (if v > want then 3.2 else 1.9) / 60 -- как в Sim
		d += math.max(v, 10) / 60
		t += 1 / 60
	end
	return t - math.max(0, d - lip) / math.max(v, 10)
end
local PACE = PairTape.pace(0, true)
function Swap.play(o: { front: DuelRider.Rider, back: Double.Double, s: Sim.State, party: any, lead: boolean, sit: Film.Flat })
	local hill = Hills.at(o.s.d)
	if not hill then
		return
	end
	local a, b = seats(o.party)
	local move = Moves.over
	local pull = o.s.v / Hills.pace(o.s.d)
	local far = math.max(0.05, ahead(o.s, hill.lip, pull))
	now = {
		old = actor(o.front.d, move.old, o.party), new = actor(o.back, move.new, o.party), move = move, s = o.s, party = o.party, lead = o.lead, t = 0, q = -9, far = far, pull = pull, late = -math.min(-move.from, 0.1 + PACE * far), after = 0, hill = hill, did = {}, a = a, b = b,
		cam = CFrame.identity, fov = Env.camera().FieldOfView,
	}
	loose = nil
	TrackView.open(o.s.d, hill.land + 4) -- монеты полёта лезли бы в объектив, проедет их и всё равно получит
	TrackView.sweep(hill.crest - 30, hill.land + 70, -17, 13) -- камера идёт вдоль левого борта
end
-- Пора начинать: до края осталось столько, сколько длится подготовка.
function Swap.due(s: Sim.State): boolean
	local hill = Hills.at(s.d)
	return hill ~= nil and s.d > hill.a and ahead(s, hill.lip, s.v / Hills.pace(s.d)) < -Moves.over.from / PACE
end
-- Второй вышел: оставшийся перелезает на козлы сам.
function Swap.climb(rider: DuelRider.Rider?, party: any, s: Sim.State)
	flying, now = false, nil
	if rider then
		local a, b = seats(party)
		now = { old = nil, new = body(rider.d, Ways.BACK, Ways.CLIMB, party), move = nil, s = s, party = party, lead = false, t = 0, q = 0, far = 1, pull = 0, late = 0, after = 0, hill = nil, did = {}, a = a, b = b, cam = CFrame.identity, fov = 70 }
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
	local hill = o and o.hill
	return if flying and o and hill then PairTape.tempo((s.d - hill.lip) / (hill.land - hill.lip), o.lead, left, hill.land - hill.lip, s.v) else 1
end

-- Дорога под санями, но ровно стоймя.
function Swap.level(f: CFrame): CFrame
	local look = f.LookVector
	return CFrame.lookAt(f.Position, f.Position + V3(look.X, 0, look.Z))
end
local level = Swap.level
-- Оба тела на своём миге сцены.
local function stage(o: Scene, s: Sim.State)
	local hill, old, new, party, q = o.hill :: Hills.Hill, o.old :: Body, o.new, o.party, o.q
	if not (old.d and new.d) or old.d.gone or new.d.gone then
		return
	end
	local long = hill.land - hill.lip
	-- Где были и будут сани в любой миг сцены: в полёте точно, до края и после земли по их нынешнему ходу.
	local function tilt(t: number): CFrame
		local d = hill.lip + t / LAND * long
		if t < 0 and q < 0 then
			d = s.d + (t - q) * (hill.lip - s.d) / -q
		elseif t > LAND and q > LAND then
			d = s.d + (t - q) * long / LAND
		end
		local f = Path.frame(d, 0, 0)
		local fly = clamp((d - hill.lip) / long, 0, 1)
		return level(f):Inverse() * f * CFrame.new(0, 0.1, 0) * A(0.1 * clamp(fly / 0.04, 0, 1) * clamp((1 - fly) / 0.04, 0, 1) + 0.34 * sin(pi * clamp(fly / 0.42, 0, 1)) + 0.2 * sin(pi * clamp((fly - 0.6) / 0.4, 0, 1)), 0, 0)
	end
	local base = level(Path.frame(s.d, s.x, s.y))
	local real = base:ToObjectSpace(party.frame)
	local rig = Guard.rig
	local w: Act.World = {
		tilt = tilt, real = real, palms = o.move.palms,
		sight = { road = real * V3(0, 6, -40), guard = if rig then base:PointToObjectSpace(Kit.nose(rig).Position) else real * V3(0, 12, 60), hind = real * V3(0, 5, 5.5), rein = real * V3(0.4, 7, -4), mate = V3() },
	}
	local function eyes(b: Body): Vector3
		local role = b.role :: Act.Role
		return Act.mass(role, q, w) + V3(0, 1.4 * cos(Act.track(role.pitch, q)), 0)
	end
	local seen = { eyes(new), eyes(old) }
	if reins[2] then
		-- Следит за летящим поводом, но не крутит головой, когда тот у самого лица.
		local tip = base:PointToObjectSpace(reins[2].tip)
		w.sight.rein = w.sight.rein:Lerp(tip, ease(((tip - seen[1]).Magnitude - 1.8) / 2.5))
	end
	local k = ease(o.t / 0.5)
	for i, b in { old, new } do
		w.sight.mate = seen[i]
		local f = Act.pose(b.role :: Act.Role, b.skel :: Act.Skel, q, w)
		local d = b.d :: Double.Double
		b.root = base * f.root
		if k < 1 then
			local off = b.off.all or b.root:ToObjectSpace(party.frame * b.rel)
			b.off.all = off
			b.root *= off:Lerp(CFrame.identity, k)
		end
		for name, turn in f.turn do
			local j = d.joints[name]
			local at = CFrame.new(j.base.Position)
			-- Разница с позой обычной езды тает, а не тянет назад: рука идёт одним путём с первого кадра.
			local was = b.from[name]
			if was then
				b.off[name], b.from[name] = turn:Inverse() * was, nil
			end
			local off = b.off[name]
			if k < 1 and off then
				turn *= off:Lerp(CFrame.identity, k)
			end
			j.motor.C0 = at * turn * at:Inverse() * j.base
		end
		d.root.CFrame = b.root
		d.waist = d.root.CFrame * d.chest
	end
end

local function move(o: Scene, b: Body)
	local d = b.d
	if not d or d.gone then
		return
	end
	local pose, at = Ways.at(b.keys, o.q, o.a, o.b)
	local k = ease(o.t / 0.28)
	if k < 1 then
		pose, at = Film.mix(b.pose, pose, k), b.rel:Lerp(at, k)
	end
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
	if once(o, "up", -0.9) then
		Sound.play("snow_shake", 1.15, 0.5)
	end
	if once(o, "go", 0.03) then
		loose = { from = reins[1] and reins[1].tip or old.root.Position, t = 0 }
		for _, b in { old, new } do
			Man.puff(b.root.Position - V3(0, 2.6, 0), 1.1)
		end
		o.party.dipV -= 5 -- оттолкнулся от саней
		Sound.play("jump", 0.8, 0.9)
		Sound.play("near", 0.85, 0.9)
	end
	if once(o, "wow", 0.36) then
		o.after = 0
		Sound.play("bo_growl", 1.3, 0.8)
	end
	if once(o, "meet", 0.28) then
		Sound.play("snow_hit", 1.35, 0.7) -- ладони в ладони
	end
	if once(o, "off", 0.64) then
		Sound.play("near", 1.35, 0.8)
	end
	if once(o, "catch", GRIP) then
		Sound.play("snow_throw", 1.35, 0.9) -- ремни хлестнули по ладони
	end
	if once(o, "seat", 1.12) then
		o.party.dipV -= 5 -- шлёпнулся на задок
		Sound.play("land", 1.1, 0.6)
	end
	if once(o, "sit", LAND) then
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

-- Сцена кончилась: обычная посадка перетекает из последней позы, а не щёлкает.
type Tail = { d: Double.Double, rel: CFrame, joints: { [string]: CFrame }, t: number }
local tails: { Tail } = {}
local MELT = 0.45
local function leave(party: any, list: { Body })
	for _, b in list do
		local d = b.d
		if d and not d.gone then
			local t: Tail = { d = d, rel = party.frame:ToObjectSpace(d.root.CFrame), joints = {}, t = 0 }
			for name, j in d.joints do
				t.joints[name] = j.motor.C0
			end
			table.insert(tails, t)
		end
	end
end
function Swap.melt(dt: number, party: any)
	for i = #tails, 1, -1 do
		local a = tails[i]
		a.t += dt
		if a.t >= MELT or a.d.gone then
			table.remove(tails, i)
			continue
		end
		local k = Act.smooth(a.t / MELT)
		a.d.root.CFrame = (party.frame * a.rel):Lerp(a.d.root.CFrame, k)
		for name, j in a.d.joints do
			if a.joints[name] then
				j.motor.C0 = a.joints[name]:Lerp(j.motor.C0, k)
			end
		end
	end
end

-- Каждый кадр, когда сани уже стоят. Когда оба сели, один раз отдаёт их позы: спереди и сзади.
function Swap.update(dt: number, s: Sim.State, party: any): (Film.Flat?, Film.Flat?)
	local o = now
	if not o then
		return nil, nil
	end
	o.t += dt
	local hill, old = o.hill, o.old
	if not hill or not old then
		-- Перелезает один.
		o.q += dt / (if o.q < 1 then 0.62 else 0.36)
		sounds(o)
		local b = o.new
		b.c.dt, b.c.t = dt, o.t
		move(o, b)
		if b.d and not b.d.gone then
			Film.put(b.d, b.pose, nil, b.root)
			b.c.at = b.root
			b.root = Kit.limbs(b.c, b.root)
		end
		if o.q >= 2.5 then
			leave(party, { b })
			now = nil
			return b.pose, nil
		end
		return nil, nil
	end
	if o.did.land then
		o.q += dt * 0.85
	elseif s.d < hill.lip then
		o.q = o.late * math.min(1, ahead(s, hill.lip, o.pull) / o.far)
		if not s.swap then -- передумали: второй вышел ещё до края
			Swap.clear()
			return nil, nil
		end
	else
		o.q = math.min(1, (s.d - hill.lip) / (hill.land - hill.lip)) * LAND
		if o.q >= LAND or not flying and s.d > hill.land - 1 then
			o.did.land = true
			o.q = LAND
		end
	end
	if o.did.wow then
		o.after += dt
	end
	sounds(o)
	party.still = ease(o.t / 0.25) * (1 - ease((o.q - o.move.over + 0.3) / 0.3))
	stage(o, s)
	if o.q >= o.move.over then
		calm()
		leave(party, { old, o.new })
		now = nil
		return Ways.FRONT, Ways.BACK
	end
	return nil, nil
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- { q, сторона (0 сзади, минус слева), даль, выше, обзор }. Прежний каюр уходит назад: облёт от спины вперёд, к месту пассажира. Новый навстречу.
local OLD = { { -1, -0.45, 19, 5, 66 }, { 0, -1.15, 16, 1.2, 62 }, { 0.22, -2.2, 15, -0.6, 59 }, { 0.48, -2.78, 14, -0.4, 58 }, { 0.75, -2.84, 13.5, 1.2, 59 }, { 1, -2.75, 13.5, 3, 62 } }
local NEW = { { -1, -2.65, 15, 4, 66 }, { 0, -2.35, 15.5, 1, 62 }, { 0.25, -2.66, 13.5, -0.8, 55 }, { 0.48, -2.5, 12.5, -0.2, 52 }, { 0.76, -1.5, 14, 2.6, 56 }, { 1, -0.6, 18, 7, 62 } }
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
		Swap.eye = nil
	end
	local keys = if o.lead then OLD else NEW
	local q = if o.q < 0 then o.q / -o.late else o.q / LAND
	local az, r, up, fov = keyed(keys, q, 2), keyed(keys, q, 3), keyed(keys, q, 4), keyed(keys, q, 5)
	local wide = Kit.gate(q, 0, 0.75, 0.3)
	up, r = up + o.move.high * wide, r + o.move.far * wide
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
		aim += far.Unit * math.min(1, far.Magnitude * 0.04) * Kit.gate(q, 0.2, 0.7, 0.25) -- удивлённый хранитель попадает в кадр
	end
	local to = CFrame.lookAt(eye, aim)
	local start = CFrame.new(eye) * (base * o.cam).Rotation
	local view = start:Lerp(to, ease(k * 1.2)) * A(0.007 * k * math.noise(o.t * 1.7, 4), 0.009 * k * math.noise(o.t * 1.5, 9), 0.05 * sin(o.t * 2.1) * k)
	-- Где и с какой скоростью сцена оставляет камеру: дальше её с того же места ведёт PairView.join.
	local rel = level(road):ToObjectSpace(view)
	local was = Swap.eye
	Swap.eye = { at = rel, v = if was and o.t > was.t then (rel.Position - was.at.Position) / (o.t - was.t) else V3(), t = o.t }
	return view, o.fov + (fov - o.fov) * k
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
		now.party.still = 0
	end
	table.clear(tails)
	now, flying, deal, called, asked, loose = nil, false, false, false, false, nil
	cut()
	if panel then
		panel.Visible = false
	end
end
function Swap.init()
	local _, safe = Ui.screen("Swap", 3)
	panel = Ui.box(safe, UDim2.new(0, 22, 0.5, 0), UDim2.fromOffset(300, 140), Vector2.new(0, 0.5))
	panel.Name, panel.Visible = "SwapBox", false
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
