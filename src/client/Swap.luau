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
local Chase = require(script.Parent.SwapGuard)
local Rope = require(script.Parent.SwapRope)
local Move = require(script.Parent.SnowMove)
local Man = require(script.Parent.SnowMan)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Controls = require(script.Parent.Controls)

local Swap = { eye = nil :: { at: CFrame, aim: Vector3, lens: number, v: Vector3, t: number }? }
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp
local ease = Kit.ease

-- old: кто рулил, new: кто сядет за руль. lead: я тот, кто рулил. skel: мерки тела, from и rel: с какой позы и с какого места в санях начал, off: насколько это не сошлось с началом сцены.
-- q: время сцены в секундах SwapAct, 0 край обрыва, 1.3 полозья на земле. late: с какого мига (договорились у самого края), rate: ход её часов до края, slip: насколько они ошиблись к краю.
type Body = { d: Double.Double?, pose: Film.Flat, rel: CFrame, c: any, keys: { any }, root: CFrame, role: Act.Role?, skel: Act.Skel?, from: { [string]: CFrame }, off: { [string]: CFrame } }
type Scene = { old: Body?, new: Body, move: any, s: Sim.State, party: any, lead: boolean, t: number, q: number, late: number, rate: number, slip: number, mid: number, pull: number, after: number, lift: { { any } }?, hill: Hills.Hill?, did: { [string]: boolean }, a: Vector3, b: Vector3, cam: CFrame, fov: number }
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
local reins: { Rope.Rope } = {}
local shown = 0 -- 0..1: насколько они в руках
local clock = 0
local thrown, wasQ = false, 0
local function cut()
	for _, r in reins do
		r:cut()
	end
	table.clear(reins)
	shown = 0
end
local GRIP = 0.96 -- поймал правой оба на лету, левая перехватывает свой чуть позже
local PASS = 1.2
-- Верх саней в их осях: передок, спинка, остальное. Сквозь них ремень не проваливается.
local function top(at: Vector3): number
	if math.abs(at.X) > 2 or at.Z < -4.4 or at.Z > 4.4 then
		return -60
	end
	return if at.Z < -2.9 then 5.6 elseif at.Z > 2.5 then 5.9 else 3.2
end
-- Тела в полёте: ремень летит справа от них и огибает, а не идёт насквозь. Зазор вдоль ремня в пол-звена, иначе он срежет угол между узлами.
local function bodies(base: CFrame, o: Scene): (Vector3) -> number
	local list: { { at: Vector3, half: Vector3 } } = {}
	local front = 60 -- впереди людей ремню мешать некому: почти все узлы там
	for _, d in { (o.old :: Body).d, o.new.d } do
		for _, part in if d.gone then {} else d.model:GetChildren() do
			if part:IsA("BasePart") and part.Transparency < 1 and not part.Name:find("Hand") then
				local at, h = base:ToObjectSpace(part.CFrame), part.Size / 2
				local x, y, z = at.XVector * h.X, at.YVector * h.Y, at.ZVector * h.Z
				local half = x:Abs() + y:Abs() + z:Abs()
				table.insert(list, { at = at.Position, half = half })
				front = math.min(front, at.Z - half.Z - 1.7)
			end
		end
	end
	return function(at: Vector3): number
		local least = -60
		for _, b in if at.Z < front then {} else list do
			local off = (at - b.at):Abs() - b.half
			local far = math.max(off.Y, off.Z) - 0.7
			if far < 1 then
				least = math.max(least, b.at.X + b.half.X + 0.3 - 3 * math.max(far, 0) ^ 2)
			end
		end
		return least
	end
end
-- driver: у кого они сейчас в руках
local function rope(dt: number, driver: Double.Double?, party: any, on: boolean)
	local pull = party.pets[1]
	if not on or not pull then
		if #reins == 0 then
			return
		end
		shown -= dt / 0.35
		if shown <= 0 then
			cut()
			return
		end
	else
		shown = math.min(1, shown + dt / 0.35)
	end
	if #reins == 0 then
		reins, thrown = { Rope.new(1.9), Rope.new(3.8) }, false
	end
	local o = now
	local span = if o and o.hill then clamp(math.max(o.q - wasQ, 0.6 * dt), 0, 0.1) else dt -- в замедлении верёвка живее людей, иначе она стоит
	wasQ = if o then o.q else 0
	local pair = party.pets[2]
	local base = Swap.level(party.frame)
	local tilt = party.frame:Inverse() * base
	local function floor(at: Vector3): number
		local here = tilt * at
		return at.Y + top(here) - here.Y
	end
	local wall = if o and o.move and o.old and o.q > o.move.let then bodies(base, o) else nil
	for i, r in reins do
		local side = if i == 1 then -1 else 1
		local near = if pair and pair.row == pull.row and (pair.lane > 0) == (side > 0) then pair else pull
		local from = (near.neck or party.frame.Position) + party.frame.RightVector * 0.5 * side
		local d = driver
		local tip: Vector3, hold, air = r.tip, 1, 0
		local hand = d and not d.gone and Move.hand(d.model, if i == 1 then "Left" else "Right")
		if o and o.move and o.q > -0.95 then
			air = ease((o.q - o.move.let) / 0.1) * (1 - ease((o.q - LAND) / 0.05))
			local old, new = o.old :: Body, o.new
			local left, right = old.d and Move.hand(old.d.model, "Left"), old.d and Move.hand(old.d.model, "Right")
			local palm, other = new.d and Move.hand(new.d.model, "Right"), new.d and Move.hand(new.d.model, "Left")
			if o.q <= o.move.let and left and right then
				-- Правая ушла на спинку: оба ремня в левой.
				local u = ease((o.q + 0.95) / 0.2)
				tip = if i == 1 then left else right:Lerp(left, u) + party.frame.LookVector * 1.3 * sin(pi * u ^ 1.6) -- перекладывает перед собой, не сквозь руку
			elseif palm and other then
				-- Летят сами, у самой ладони их уже ведёт рука.
				hold = ease((o.q - GRIP + 0.04) / 0.04)
				tip = if i == 1 then palm:Lerp(other, ease((o.q - PASS) / 0.14)) else palm
				-- В ладонь входит с её конца, вдоль руки: сбоку он прошёл бы сквозь предплечье.
				local arm = (new.d :: Double.Double).model:FindFirstChild("RightLowerArm") :: BasePart?
				if arm then
					tip -= arm.CFrame.UpVector * 0.9 * (1 - hold)
				end
			end
		elseif hand then
			tip = hand
		end
		r:step(span, base, {
			from = from, hand = tip, hold = hold, air = air, floor = floor, wall = wall, goal = party.frame * V3(1.1 + 0.25 * side, 7 + 0.5 * ease(((if o then o.q else 0) - 0.8) / 0.1), -2.3), lure = if o then 14 * ease(o.q / 0.2) + 380 * ease((o.q - 0.5) / 0.35) else 0,
			toss = if o and o.did.go and not thrown then V3(0.4 + side, 1, 0) else nil,
		}, 0.11 * math.max(0.05, shown))
	end
	thrown = o ~= nil and o.did.go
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
-- Дорога под санями, но ровно стоймя.
function Swap.level(f: CFrame): CFrame
	local look = f.LookVector
	return CFrame.lookAt(f.Position, f.Position + V3(look.X, 0, look.Z))
end
local level = Swap.level
-- Тело сцены: мерки и с какой позы начал.
local function actor(d: Double.Double, role: Act.Role, skel: Act.Skel, party: any, was: CFrame): Body
	local b = body(d, Ways.FRONT, {}, party)
	b.rel = was:ToObjectSpace(d.root.CFrame)
	for name, j in d.joints do
		local at = CFrame.new(j.base.Position)
		b.from[if name == "RootJoint" then "Root" else name] = (at:Inverse() * j.motor.C0 * j.base:Inverse() * at).Rotation
	end
	b.role, b.skel = role, skel
	return b
end
local function measure(d: Double.Double): Act.Skel
	local parts: { [string]: any } = {}
	for name, j in d.joints do
		local part = j.motor.Part1
		if part then
			parts[name] = { base = j.base, low = j.motor.C1:Inverse(), size = part.Size }
		end
	end
	return Act.skel(parts)
end
-- Сани в осях дороги в миг t сцены: в полёте точно, до края и после земли по пути d.
local function tilted(hill: Hills.Hill, t: number, d: number?): CFrame
	local long = hill.land - hill.lip
	local at = d or hill.lip + t / LAND * long
	local f = Path.frame(at, 0, 0)
	local fly = clamp((at - hill.lip) / long, 0, 1)
	return level(f):Inverse() * f * CFrame.new(0, 0.1, 0) * A(0.1 * clamp(fly / 0.04, 0, 1) * clamp((1 - fly) / 0.04, 0, 1) + 0.34 * sin(pi * clamp(fly / 0.42, 0, 1)) + 0.2 * sin(pi * clamp((fly - 0.6) / 0.4, 0, 1)), 0, 0)
end
-- Подгоняет сцену под рост и сложение обоих: сначала тот, кто держит, потом тот, кто стоит у него на ладонях. Счёта на десятую секунды, поэтому понемногу, пока едут к горке.
type Fit = { front: Double.Double, back: Double.Double, hill: Hills.Hill, old: Act.Skel, new: Act.Skel, lift: { { any } }?, mid: number, run: thread? }
local fitted: Fit? = nil
local function fit(front: Double.Double, back: Double.Double, hill: Hills.Hill, move: any): Fit
	local f = fitted
	if f and f.front == front and f.back == back and f.hill == hill then
		return f
	end
	local function world(t: number): Act.World
		local at = tilted(hill, t)
		return { tilt = function(q: number): CFrame
			return tilted(hill, q)
		end, real = at, palms = move.palms, sight = { road = at * V3(0, 6, -40), guard = at * V3(0, 12, 60), hind = at * V3(0, 5, 5.5), rein = at * V3(0.4, 7, -4), mate = at * V3(0, 7, 0) } }
	end
	local new: Fit = { front = front, back = back, hill = hill, old = measure(front), new = measure(back), mid = 0 }
	new.run = coroutine.create(function()
		new.lift = Act.fit(move.new, new.new, move.from, move.over, world, nil, coroutine.yield)
		if move.back then -- чехарда: ладони на спине, посередине толчка они по бокам от середины саней
			local t = (move.back[1] + move.back[2]) / 2
			local c = world(t).tilt(t):Inverse() * Act.spine(move.new, new.new, t, world(t), 0)
			new.mid = clamp(-c.X / c.RightVector.X, -0.45, 0.45)
			new.lift = { { 0, V3() } }
		end
		Act.fit(move.old, new.old, move.from, move.over, function(t: number): Act.World
			local w = world(t)
			w.spine = if move.back then Act.spine(move.new, new.new, t, w, new.mid) else nil
			return w
		end, new.lift, coroutine.yield)
		if move.out then
			Act.hop(move.new, new.new, V3(0, 0.35, -0.3) * clamp((math.max(new.old.Left.leg, new.new.Left.leg) - 1) / 0.1, 0, 1))
		end
	end)
	fitted = new
	return new
end
-- spare: сколько секунд кадра можно занять, без него до конца.
local function work(f: Fit, spare: number?)
	local t0 = os.clock()
	while f.run and not (spare and os.clock() - t0 > spare) do
		local ok, why = coroutine.resume(f.run)
		if not ok then
			warn(why)
		end
		if coroutine.status(f.run) == "dead" then
			f.run = nil
		end
	end
end
-- Сани в этом кадре уже уехали вперёд, а тела ещё стоят на прошлом: место тела считается от прошлого.
local gone, here = CFrame.identity, CFrame.identity
function Swap.ready(front: Double.Double, back: Double.Double, s: Sim.State, party: any)
	local hill = Hills.at(s.d)
	gone, here = here, party.frame
	if hill and not now then
		work(fit(front, back, hill, Moves.on(party.sled.id, hill.zone)), 0.001)
	end
end
local function seats(party: any): (Vector3, Vector3)
	return party.seat + V3(0, 1.2 + party.fit.rider[1], party.fit.rider[2] - 1.5), party.hind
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
	local move = Moves.on(o.party.sled.id, hill.zone)
	local pull = o.s.v / Hills.pace(o.s.d)
	local far = math.max(0.05, ahead(o.s, hill.lip, pull))
	local f = fit(o.front.d, o.back, hill, move)
	work(f)
	local late = -math.min(-move.from, 0.1 + PACE * far)
	now = {
		old = actor(o.front.d, move.old, f.old, o.party, gone), new = actor(o.back, move.new, f.new, o.party, gone), lift = f.lift, mid = f.mid, move = move, s = o.s, party = o.party, lead = o.lead, t = 0, q = late, late = late, rate = PACE, slip = 0, pull = pull, after = 0, hill = hill, did = {}, a = a, b = b,
		cam = CFrame.identity, fov = Env.camera().FieldOfView,
	}
	Chase.start(hill, o.s, o.party, not o.lead)
	TrackView.open(o.s.d, hill.land + 4) -- монеты полёта лезли бы в объектив, проедет их и всё равно получит
	TrackView.sweep(hill.crest - 30, hill.land + 70, -17, 13) -- камера идёт вдоль левого борта
end
-- Пора начинать: до края осталось столько, сколько длится подготовка.
function Swap.due(s: Sim.State): boolean
	local hill = Hills.at(s.d)
	return hill ~= nil and s.d > hill.a and ahead(s, hill.lip, s.v / Hills.pace(s.d)) < -Moves.over.from / PACE
end
-- Камера летит впереди саней, среди упряжки: зверь, который весь за ней, не виден, но хвост хлестал бы по объективу. view: нет, значит все на месте.
local veil = 0 -- сколько ещё следить: после посадки камера с полсекунды догоняет своё место
local function clearing(party: any, view: CFrame?)
	for _, p in party.pets do
		local at: CFrame? = p.rig.root
		local behind = if view and at then view:PointToObjectSpace(at.Position).Z else -60
		local hide = if behind > 3 and behind < 60 then 1 else 0
		if p.rig.skin.LocalTransparencyModifier ~= hide then
			p.rig.skin.LocalTransparencyModifier = hide
		end
	end
end
-- Второй вышел: оставшийся перелезает на козлы сам.
function Swap.climb(rider: DuelRider.Rider?, party: any, s: Sim.State)
	flying, now = false, nil
	if rider then
		local a, b = seats(party)
		now = { old = nil, new = body(rider.d, Ways.BACK, Ways.CLIMB, party), move = nil, s = s, party = party, lead = false, t = 0, q = 0, late = 0, rate = 0, slip = 0, mid = 0, pull = 0, after = 0, hill = nil, did = {}, a = a, b = b, cam = CFrame.identity, fov = 70 }
	end
end
-- Лента полёта целиком на руках: с этого кадра ход времени ведёт сцена.
function Swap.fly(_s: Sim.State)
	flying = true
end
function Swap.landed()
	flying = false
	Chase.rate = 1
end
function Swap.rate(s: Sim.State, left: number): number
	local o = now
	local hill = o and o.hill
	Chase.rate = if flying and o and hill then PairTape.tempo((s.d - hill.lip) / (hill.land - hill.lip), o.lead, left, hill.land - hill.lip, s.v) else 1
	return Chase.rate
end

-- Оба тела на своём миге сцены.
local function stage(o: Scene, s: Sim.State)
	local hill, old, new, party, q = o.hill :: Hills.Hill, o.old :: Body, o.new, o.party, o.q
	if not (old.d and new.d) or old.d.gone or new.d.gone then
		return
	end
	local long = hill.land - hill.lip
	-- Где были и будут сани в любой миг сцены: в полёте точно, до края и после земли по их нынешнему ходу.
	local function tilt(t: number): CFrame
		if t < 0 and q < 0 and s.d < hill.lip then
			return tilted(hill, t, s.d + (t - q) * (hill.lip - s.d) / -q)
		elseif t > LAND and q > LAND then
			return tilted(hill, t, s.d + (t - q) * long / LAND)
		end
		return tilted(hill, t)
	end
	local base = level(Path.frame(s.d, s.x, s.y))
	local real = base:ToObjectSpace(party.frame)
	local rig = Guard.rig
	local w: Act.World = {
		tilt = tilt, real = real, palms = o.move.palms, lift = o.lift,
		sight = { road = real * V3(0, 6, -40), guard = if rig then base:PointToObjectSpace(Chase.heart(rig, 0.3)) else real * V3(0, 12, 60), hind = real * V3(0, 5, 5.5), rein = real * V3(0.4, 7, -4), mate = V3() },
	}
	local function eyes(b: Body): Vector3
		local role = b.role :: Act.Role
		return Act.mass(role, q, w) + V3(0, 1.4 * cos(Act.track(role.pitch, q)), 0)
	end
	local seen = { eyes(new), eyes(old) }
	local span = (-0.845 - o.late) / PACE -- к первой опоре поза обычной езды должна растаять
	if span < 0.3 or span > 0.4 then
		span = 0.4
	end
	local k, slow = ease((o.t / span) ^ 1.15), ease((o.t / (span + 0.04)) ^ 1.15) -- руки догоняют позже ног и тела
	local over = o.move.back ~= nil -- чехарда: сперва спина, потом ладони на ней
	for i, b in if over then { new, old } else { old, new } do
		w.sight.mate = if b == old then seen[1] else seen[2]
		local skel = b.skel :: Act.Skel
		local f
		if over and i == 1 then
			w.spine, f = Act.spine(b.role :: Act.Role, skel, q, w, o.mid)
		else
			f = Act.pose(b.role :: Act.Role, skel, q, w)
		end
		local d = b.d :: Double.Double
		b.root = base * f.root
		if k < 1 then
			local off = b.off.all or b.root:ToObjectSpace(party.frame * b.rel)
			b.off.all = off
			b.root *= off:Lerp(CFrame.identity, k)
		end
		for name, turn in f.turn do
			local j = d.joints[if name == "Root" and not d.joints.Root then "RootJoint" else name]
			if not j then -- у R6 нет локтей и коленей
				continue
			end
			local at = CFrame.new(j.base.Position)
			-- Разница с позой обычной езды тает, а не тянет назад: рука идёт одним путём с первого кадра.
			local was = b.from[name]
			if was then
				b.off[name], b.from[name] = turn:Inverse() * was, nil
			end
			local off = b.off[name]
			local u = if string.find(name, "Sho") or string.find(name, "Elb") or string.find(name, "Wri") then slow else k
			if u < 1 and off then
				turn *= off:Lerp(CFrame.identity, u)
				if string.find(name, "Elb") and turn.LookVector.Y < 0 then -- локоть назад не гнётся
					turn = CFrame.identity
				end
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
function Swap.pose(rig: Rig.Rig, o: any, foot: any)
	if not Chase.on() or rig ~= Guard.rig then
		return
	elseif Guard.halt then -- поймал посреди сцены: позу ведёт поимка
		Chase.stop()
		return
	end
	rig.anim.extra = {}
	local n = now
	if n and n.did.wow then
		local _, till = Chase.window()
		Ways.wow(rig, o, n.after, 1 - ease((n.q - till) / 0.07)) -- дальше не до удивления: прыгает
	end
	Chase.pose(rig, o, foot)
end
local function calm()
	local rig = Guard.rig
	if rig then
		rig.anim.clasp = nil
	end
end

-- Упряжка слышит возню за спиной: каюр встал на лавку, поводья ослабли, и звери по одному, от задних к вожакам, оглядываются через внутреннее плечо. Рвануло поводья: снова смотрят вперёд.
local function glance(o: Scene)
	local rows = #o.party.lines
	for i, p in o.party.pets do
		local late = 0.07 * (rows - p.row) + 0.05 * (i % 2)
		local k = math.max(Kit.gate(o.q, -0.66 + late, -0.22 + late, 0.16, 0.12), Kit.gate(o.q, 0.1 + late, GRIP + 0.04 + late, 0.14, 0.08))
		if k > 0 then
			local at: CFrame = p.rig.root or o.party.frame
			local turn = if p.lane > 0 then -1 else 1
			p.rig.anim.gaze = { at = at * V3(turn * 12, p.rig.height + 1.5 * sin(o.q * 9 + i * 2), 3), k = k }
		end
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
		for _, b in { old, new } do
			Man.puff(b.root.Position - V3(0, 2.6, 0), 1.1)
		end
		o.party.dipV -= 5 -- оттолкнулся от саней
		Sound.play("jump", 0.8, 0.9)
		Sound.play("near", 0.85, 0.9)
	end
	if once(o, "wow", math.max(0.33, (Chase.window()))) then
		o.after = 0
		Sound.voice("pal", "effort", nil, 0.7)
	end
	if once(o, "meet", o.move.meet) then
		Sound.play("snow_hit", 1.35, 0.7) -- ладони в ладони, с варежек летит снег
		local hands = new.d and not new.d.gone and Move.hand(new.d.model, "Right")
		if hands then
			Man.puff(hands, 0.45)
		end
		Fx.shake(0.5)
	end
	if once(o, "off", o.move.off) then
		Sound.play("near", 1.35, 0.8)
	end
	if once(o, "catch", GRIP + 0.04) then
		o.party.tug = 0 -- ремни натянулись: вожаков дёрнуло
		Sound.play("snow_throw", 1.35, 0.9) -- ремни хлестнули по ладони
		Fx.shake(0.4)
	end
	if once(o, "seat", 1.18) then
		o.party.dipV -= 5 -- шлёпнулся на задок
		Sound.play("land", 1.1, 0.6)
	end
	if once(o, "sit", LAND) then
		for _, x in { -2.6, 2.6 } do
			Man.puff((o.party.frame * CFrame.new(x, 0.2, 2.5)).Position, 0.8) -- снег только от полозьев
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
		-- Время до края лишь оценка, у смотрящего ленту она гуляет: часы сцены подстраивают ход плавно, остаток тает, пока каюр ещё стоит на лавке.
		local want = clamp(-o.q / (math.max(ahead(s, hill.lip, o.pull), 0) + dt), 0.7 * PACE, 1.3 * PACE)
		o.rate += (want - o.rate) * (1 - exp(-6 * dt))
		if o.t > dt then
			o.q = math.min(o.q + o.rate * dt, 0.08)
		end
		if not s.swap then -- передумали: второй вышел ещё до края
			Swap.clear()
			return nil, nil
		end
	else
		local q = math.min(1, (s.d - hill.lip) / (hill.land - hill.lip)) * LAND
		if not o.did.fly then
			o.did.fly = true
			o.slip = clamp(o.q + o.rate * dt - q, -0.04, 0.04)
		end
		o.q = q + o.slip * (1 - ease(q / 0.06)) -- до отрыва: в полёте тело падает точно вместе с санями
		if o.q >= LAND or not flying and s.d > hill.land - 1 then
			o.did.land = true
			o.q = LAND
		end
	end
	if o.did.wow then
		o.after += dt
	end
	sounds(o)
	glance(o)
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
local OLD = { { -1, -0.45, 19, 5, 66 }, { 0, -1.15, 16, 1.2, 62 }, { 0.22, -2.2, 15, -0.6, 59 }, { 0.46, -2.45, 13.4, -0.6, 58 }, { 0.62, -2.2, 13.2, -0.5, 58 }, { 0.78, -2.35, 14.8, 0.9, 59 }, { 1, -2.8, 18, 5.9, 63 } }
local NEW = { { -1, -2.65, 15, 4, 66 }, { 0, -2.35, 15.5, 1, 62 }, { 0.25, -2.66, 13.5, -0.8, 55 }, { 0.48, -2.6, 12.5, -0.3, 52 }, { 0.6, -2.4, 13, 0.4, 53 }, { 0.8, -1.55, 14.5, 3, 57 }, { 1, -0.75, 18, 6.6, 62 } }
-- За бортом: каюр висит слева, поэтому смотрим спереди, иначе он закрывает друга.
local OUT = { { -1, -0.45, 19, 5, 66 }, { 0, -2.2, 15.5, 1.4, 62 }, { 0.12, -2.75, 14.5, -0.2, 59 }, { 0.46, -2.85, 13.5, -0.6, 58 }, { 0.62, -2.6, 13.5, -0.5, 58 }, { 0.78, -2.5, 15, 0.9, 59 }, { 1, -2.8, 18, 5.9, 63 } }
local OUT2 = { { -1, -2.65, 15, 4, 66 }, { 0, -2.75, 14.5, 0.8, 62 }, { 0.25, -2.85, 13, -0.8, 56 }, { 0.44, -2.7, 12.5, -0.3, 53 }, { 0.6, -2.3, 13, 0.4, 53 }, { 0.8, -1.55, 14.5, 3, 57 }, { 1, -0.75, 18, 6.6, 62 } }
local function keyed(keys: { { number } }, q: number, i: number): number
	local one = {} :: { { any } }
	for j, k in keys do
		one[j] = { k[1], k[i] :: any }
	end
	return Film.track(one, q)
end
-- Держит в кадре и двоих в санях, и хранителя целиком: куда смотреть из eye и каким обзором. w: насколько важен хранитель.
function Swap.frame(eye: Vector3, crew: Vector3, fov: number, w: number): (Vector3, number)
	local rig = Guard.rig
	local a = crew - eye
	local one = a.Unit
	if not rig or w <= 0 then
		return one, fov
	end
	local high = rig.height
	local b = Chase.heart(rig, 0.36) - eye
	local two = b.Unit
	local ang = math.acos(clamp(one:Dot(two), -1, 1))
	-- Сколько места нужно от середины каждого до края кадра.
	local ours, his = math.atan(3.6 / a.Magnitude), math.atan(high * 0.64 / b.Magnitude)
	local want = math.min(math.rad(86), ang + ours + his)
	local lens = math.rad(fov)
	lens += Act.soft(want - lens, 0.05) * w
	local off = clamp(Act.soft(ang + his - lens / 2, 0.05), 0, math.max(0, lens / 2 - ours * 0.8)) * w
	return if ang > 1e-3 then one:Lerp(two, clamp(off / ang, 0, 1)).Unit else one, math.deg(lens)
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
	local keys = if o.move.out then (if o.lead then OUT else OUT2) elseif o.lead then OLD else NEW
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
	-- Прежний каюр видит хранителя до конца и после касания, новый до верхней точки броска.
	local dir, wide2 = Swap.frame(eye, aim, fov, ease((q - 0.12) / 0.25) * (if o.lead then 1 else 1 - ease((q - 0.56) / 0.2)))
	local lens = fov
	fov = wide2
	local to = CFrame.lookAt(eye, eye + dir)
	local start = CFrame.new(eye) * (base * o.cam).Rotation
	local view = start:Lerp(to, ease(k * 1.2)) * A(0.007 * k * math.noise(o.t * 1.7, 4), 0.009 * k * math.noise(o.t * 1.5, 9), 0.05 * sin(o.t * 2.1) * k)
	-- Где и с какой скоростью сцена оставляет камеру: дальше её с того же места ведёт PairView.join.
	local rel = level(road):ToObjectSpace(view)
	local was = Swap.eye
	Swap.eye = { at = rel, aim = party.frame:PointToObjectSpace(aim), lens = lens, v = if was and o.t > was.t then (rel.Position - was.at.Position) / (o.t - was.t) else V3(), t = o.t }
	return view, o.fov + (fov - o.fov) * k
end

---------------------------------------------------------------------------
-- Кнопка
---------------------------------------------------------------------------
local panel: Frame, press: Ui.Button, note: TextLabel, cap: ImageLabel = nil :: any, nil :: any, nil :: any, nil :: any
local deal = false -- согласны оба: каюр может вписать обмен в ленту
local called, asked = false, false -- зовёт второй, позвал сам
local again = false -- просьба повторена: сервер отстаёт, и первую мог получить ещё до горки
local face = ""
local pop = 0
local function ask()
	if panel.Visible and not asked then
		asked, again, face = true, false, ""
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
	if now and now.old then
		veil = 1
	end
	if veil > 0 then
		veil -= dt
		clearing(party, if veil > 0 then Env.camera().CFrame else nil)
	end
	if not hill then
		deal, called, asked = false, false, false
	end
	-- Экран пассажира отстаёт от каюра на полсекунды: у него кнопка гаснет раньше.
	local late = if drive then 0 else 0.6 * s.v
	local on = hill ~= nil and free and not deal and not now and Sim.canSwap(s) and Hills.over(s.d, s.d + 0.5 * s.v) ~= nil and s.d + late < hill.crest
	if on ~= panel.Visible then
		panel.Visible, pop, face = on, 0, ""
		local device = Controls.device()
		cap.Visible = device ~= "touch";
		(cap:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = if device == "pad" then "Y" else "F"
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
	if want == "wait" and pop > 1.1 and not again then
		again = true
		Net.Send("Pair.Ask")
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
	fitted = nil
	now, flying, deal, called, asked = nil, false, false, false, false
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
	cap = Ui.tag(press.frame, "F", UDim2.fromOffset(18, 4), 19, Ui.WHITE, Vector2.new(0.5, 0.5))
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
