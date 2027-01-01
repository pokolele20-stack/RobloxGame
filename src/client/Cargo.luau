--!strict
-- Первый ящик новичка (docs/first.md). В заезде его роняет на корму саней пролетающий шар-йети, во дворе он ждёт на санках, а с первой постройкой раскрывается.
-- Ящик выдаёт сервер: здесь только вид. Можно ли уронить сейчас, решает RunView: дорога впереди должна быть свободна.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Land = require(Shared:WaitForChild("Yard"))
local Plots = require(Shared:WaitForChild("Plots"))
local BalloonRig = require(script.Parent.BalloonRig)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local Cargo = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp, math.clamp
local WHITE, SHADE, ROPE, DARK, FAR = Color3.new(1, 1, 1), Color3.fromHex("BFD6EE"), Color3.fromHex("C9945A"), Color3.fromHex("8A5A32"), CF(0, -600, 0)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function osc(t: number, amp: number, w: number, d: number): number
	return if t < 0 then 0 else amp * exp(-d * t) * sin(w * t)
end
local function hop(t: number, from: number, long: number, up: number): number
	local u = (t - from) / long
	return if u > 0 and u < 1 then up * 4 * u * (1 - u) else 0
end

---------------------------------------------------------------------------
-- Ящик с двумя ремнями: мнётся вокруг своего дна
---------------------------------------------------------------------------
type Crate = { part: BasePart, rest: CFrame, size: Vector3, was: Vector3, tall: number, wide: number, strap: { Part } }
local function crate(tall: number, parent: Instance): Crate
	local model = Rig.static("crate_1", tall, CF(), nil, parent)
	local part = model:FindFirstChildWhichIsA("BasePart") :: BasePart
	local size = model:GetAttribute("Size") :: Vector3
	return { part = part, rest = part.CFrame, size = part.Size, was = part.Size, tall = tall, wide = size.X * tall / size.Y, strap = {} }
end
local function put(c: Crate, at: CFrame, squash: number)
	local z = V3(1 + 0.55 * squash, 1 - squash, 1 + 0.55 * squash)
	local size = c.size * z
	if (size - c.was).Magnitude > 0.003 then
		c.part.Size, c.was = size, size
	end
	table.insert(Rig.moveParts, c.part)
	table.insert(Rig.moveFrames, at * CF(c.rest.Position * z) * c.rest.Rotation)
end
local function bar(p: BasePart, a: Vector3, b: Vector3, thick: number)
	local long = (b - a).Magnitude
	table.insert(Rig.moveParts, p)
	if long < 0.02 then
		table.insert(Rig.moveFrames, FAR)
		return
	end
	p.Size = V3(thick, thick, long + thick * 0.7)
	table.insert(Rig.moveFrames, CFrame.lookAt((a + b) / 2, b, if abs((b - a).Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis))
end
-- Ремень перелетает через ящик с борта на борт. u: 0 ещё нет, 1 затянут. sag: дно ящика качнулось, концы держатся за сани.
local function strap(c: Crate, at: CFrame, u: number, deck: CFrame, low: number)
	if u <= 0 and not c.strap[1] then
		return
	end
	for i = 1, 6 do
		c.strap[i] = c.strap[i] or Make.part(V3(0.2, 0.2, 0.2), FAR, DARK, c.part.Parent :: Instance)
		c.strap[i].CastShadow = false
	end
	local w, h = c.wide / 2 + 0.1, c.tall + 0.08
	local over = 1.5 * sin(pi * clamp(u, 0, 1)) -- пока летит, петля выше ящика
	local long = 2 * (h - low) + 2 * w
	for k = 0, 1 do
		local z = (k * 2 - 1) * c.wide * 0.27
		local points = { deck * V3(-w, low, z), at * V3(-w, h + over * 0.4, z), at * V3(w, h + over, z), deck * V3(w, low, z) }
		local left = long * ease(u * 1.25 - 0.25 * k)
		for i = 1, 3 do
			local a, b = points[i], points[i + 1]
			local far = (b - a).Magnitude
			local part = clamp(left / far, 0, 1)
			left = max(0, left - far)
			bar(c.strap[k * 3 + i], a, a:Lerp(b, part), 0.24)
		end
	end
end

---------------------------------------------------------------------------
-- В заезде. t: секунды до удара о корму (минус) и после
---------------------------------------------------------------------------
local TALL = 2.9
local FROM, SEES, BLOWS, DROP = -4.4, -2.3, -1.6, -0.95 -- шар показался, заметил сани, надул щёки, верёвка отпущена
type Fall = { t: number, head: any, box: Crate, rope: Part, side: number, pen: Vector3, penV: Vector3, was: Vector3?, off: CFrame?, done: { [string]: boolean }, roll: number, rollV: number, lift: number, liftV: number, lean: number }
local fall: Fall? = nil
local folder: Folder? = nil

function Cargo.on(): boolean -- сцена идёт: ничего другого рядом не начинать
	return fall ~= nil and fall.t < 1.6
end
function Cargo.loaded(): boolean
	return fall ~= nil and fall.t >= 0
end
function Cargo.clear()
	if fall and fall.head then
		fall.head.destroy()
	end
	if folder then
		folder:Destroy()
	end
	fall, folder = nil, nil
end
-- side: с какой стороны дороги выплывает шар.
function Cargo.start(side: number)
	Cargo.clear()
	local f = Instance.new("Folder")
	f.Name, f.Parent = "Cargo", Rig.root
	folder = f
	local head = BalloonRig.new(FAR)
	local s = head.s
	s.air, s.pitch, s.shut, s.lid, s.horn, s.slack, s.rise, s.pull, s.look = 1, 0, 0, 0.1, 1, 0, 3.9, 1, V3(-0.3, 0, 0)
	for j = 0, 3 do -- колышки висят на верёвках под корзиной
		local a = pi / 4 + j * pi / 2
		s.peg[j] = CF(V3(-sin(a) * 7.9, -5.6, -cos(a) * 6.1)) * A(0.2 * j - 0.3, j, 0.2)
	end
	head.pose(0)
	local rope = Make.part(V3(0.3, 0.3, 1), FAR, ROPE, f)
	rope.CastShadow = false
	fall = { t = FROM, head = head, box = crate(TALL, f), rope = rope, side = side, pen = V3(), penV = V3(), was = nil, off = nil, done = {}, roll = 0, rollV = 0, lift = 0, liftV = 0, lean = 0 }
	Sound.play("balloon.hum", nil, 0.9)
end
-- Место шара перед санями: вперёд, вбок, высота корзины над дорогой.
local function flies(t: number): (number, number, number)
	local near = ease((t - FROM) / 2.6)
	local up = max(0, t - DROP)
	return 225 - 116 * near - 6 * clamp((t + 1.7) / 1, 0, 1) + 52 * up * up + 20 * up, 54 * (1 - near) ^ 1.6 + 8 * up * up, 36 - 23 * ease((t - FROM) / 2.9) + 0.9 * sin(t * 2.1) + 3 * up + 22 * up * up
end
local function once(o: Fall, name: string, at: number): boolean
	if o.t >= at and not o.done[name] then
		o.done[name] = true
		return true
	end
	return false
end
local ROPE_LONG = 5.2

-- s: заезд, party: упряжка. Зовётся каждый кадр, пока ящик на экране, и в сценах тоже.
function Cargo.update(dt: number, s: any, party: any)
	local o = fall
	if not o then
		return
	end
	local t = o.t + dt
	o.t = t
	local ride = party.frame :: CFrame
	local deck = ride * CF(0, party.hind.Y - 2.95, party.hind.Z - 0.9) -- место на корме: ящик садится на подушку и накрывает собой спинку
	local box, head = o.box, o.head
	if head then
		local d, x, y = flies(t)
		local at = Path.frame(s.d + d, x * o.side + 1.4 * sin(t * 0.9), y)
		local up = max(0, t - DROP)
		local face = CFrame.lookAt(at.Position, V3(ride.X, at.Y, ride.Z)) -- лицом к саням: у шара оно спереди, в минус Z
		local body = face * A(0.05 * sin(t * 1.7) - 0.16 * ease(up / 0.5), 0, 0.05 * sin(t * 1.3 + 1) + osc(up, 0.09, 9, 2.4))
		local h = head.s
		h.puff = ease((t - BLOWS) / 0.45) * (1 - ease((t - DROP) / 0.16))
		h.o = ease((t - DROP + 0.1) / 0.12) * (1 - ease((t - DROP - 0.5) / 0.3))
		h.shut = 0.9 * ease((t - BLOWS) / 0.2) * (1 - ease((t - DROP + 0.12) / 0.1))
		h.brow = 1.1 * ease((t - SEES) / 0.18) * (1 - 0.6 * ease((t - BLOWS) / 0.3))
		h.squash = osc(t - SEES, -0.05, 12, 4) + 0.06 * h.puff + osc(up, -0.11, 11, 3)
		h.hornz = osc(t - SEES, 0.09, 13, 3) + osc(up, 0.13, 12, 2.6)
		h.basket = CF(0, osc(up, 0.9, 10, 3), 0) * A(osc(up, 0.08, 8, 2.5), 0, 0.03 * sin(t * 2))
		h.swing = V3(0.12 * sin(t * 1.9) + osc(up, 0.4, 7, 1.6), 0, 0.1 * sin(t * 1.5))
		local wide = ease((t - SEES) / 0.12)
		h.lid = 0.12 * (1 - wide) - 0.5 * wide + (if t > SEES - 0.5 and t < SEES - 0.32 then 0.9 else 0)
		h.look = V3(-0.1, 0.45 * sin(t * 1.4), 0):Lerp(V3(-0.36, 0, 0), ease((t - SEES + 0.35) / 0.2))
		if t > SEES - 0.55 and t < DROP + 1.2 then
			head.pose(t)
		end
		head.place(body)
		if once(o, "sees", SEES) then
			Sound.play("boing", 0.7, 0.5)
		end
		if once(o, "blows", BLOWS) then
			Sound.play("balloon.breath", nil, 0.9)
		end
		-- Ящик под корзиной качается сам: точка подвеса дёргает его за собой.
		local hook = (body * h.basket * CF(0, 0.2, 0)).Position
		local move = if o.was then (hook - o.was) / max(dt, 1 / 240) else V3()
		o.was = hook
		if t < DROP then
			o.penV += (V3(sin(t * 2.3), 0, cos(t * 1.9)) * 0.5 - o.pen * 9 - o.penV * 1.4) * dt
			o.pen += o.penV * dt
			local way = V3(o.pen.X, -ROPE_LONG, o.pen.Z).Unit
			local top = hook + way * ROPE_LONG
			local hang = CFrame.fromMatrix(top, way:Cross(ride.LookVector).Unit, -way) * A(0, 0.35 * sin(t * 0.8), 0)
			local at2 = hang * CF(0, -box.tall, 0)
			put(box, at2, 0)
			bar(o.rope, hook, top, 0.32)
			o.off = Path.frame(s.d, 0, 0):ToObjectSpace(at2)
		elseif o.rope.Parent then
			-- Верёвка отцепилась и болтается под корзиной.
			local lash = hook + V3(sin(up * 17) * 1.6 * exp(-2 * up), -ROPE_LONG * (1 - 0.5 * exp(-6 * up) * abs(sin(up * 11))), 1.2 * sin(up * 12) * exp(-2 * up))
			bar(o.rope, hook, lash, 0.32)
		end
		if move.Magnitude > 1e5 then
			o.was = nil
		end
		if t > 2.4 then
			head.destroy()
			o.rope:Destroy()
			o.head = nil
		end
	end
	if once(o, "drop", DROP) then
		Sound.play("snap", 1.1, 0.9)
		Sound.play("balloon.puff", nil, 0.8)
		local at = (head :: any).mouth()
		Fx.burst(CFrame.lookAt(at, ride.Position), 14, { color = WHITE, color2 = SHADE, size = 2.4, life = 0.6, speed = 26, spread = 24, smoke = true, gravity = 0 })
	end
	if t < DROP then
		return
	elseif t < 0 then
		-- Летит дугой к корме и делает оборот назад. Место считается от саней: они доезжают ровно под него.
		local u = (t - DROP) / -DROP
		local from, to = Path.frame(s.d, 0, 0) * (o.off :: CFrame), deck
		local near = 1 - (1 - min(1, u / 0.84)) ^ 1.7 -- над кормой оказывается раньше, чем упадёт: мимо головы каюра проходит сверху
		local flat = from.Position:Lerp(to.Position, near)
		local top = to.Y + 7.4
		local at = V3(flat.X, if u < 0.72 then from.Y + (top - from.Y) * (1 - (1 - u / 0.72) ^ 2) else top - (top - to.Y) * ((u - 0.72) / 0.28) ^ 2, flat.Z)
		local tip = CF(0, box.tall / 2, 0)
		local turn = from.Rotation:Lerp(ride.Rotation, ease(u))
		put(box, CF(at) * turn * tip * A(-2 * pi * u ^ 0.9, 0, 0.35 * sin(pi * u)) * tip:Inverse(), -0.12 * sin(pi * u))
		party.load = t
		return
	end
	if once(o, "hit", 0) then
		party.dipV, party.noseV = -19, party.noseV + 2.2
		Fx.shake(3)
		Sound.play("crash", 0.8, 0.55)
		Sound.play("land", 0.8, 1)
		local at = ride * CF(0, 0.5, party.sled.size.Z / 2)
		Fx.burst(at, 22, { color = WHITE, color2 = SHADE, size = 3, life = 0.6, speed = 30, smoke = true, gravity = 24 })
		for side = -1, 1, 2 do
			Fx.burst(ride * CF(side * party.sled.size.X * 0.5, 0.4, 1) * A(0, 0, -side * 1), 10, { color = WHITE, color2 = SHADE, size = 2.2, life = 0.55, speed = 34, spread = 28, smoke = true, gravity = 34 })
		end
	end
	if once(o, "again", 0.36) then
		party.dipV -= 6
		Sound.play("land", 1.3, 0.5)
		Fx.burst(deck, 6, { color = WHITE, color2 = SHADE, size = 1.4, life = 0.4, speed = 12, smoke = true, gravity = 20 })
	end
	if once(o, "strap", 0.72) then
		Sound.play("snap", 0.8, 0.6)
	end
	if once(o, "tight", 0.98) then
		Sound.play("creak", 1.2, 0.6)
	end
	-- Подскочил, качнулся с угла на угол и сел. Дальше запаздывает за санями: ремни держат, но доски живые.
	local free = 1 - 0.75 * ease((t - 0.75) / 0.25)
	local h = min(dt, 0.05) / 2
	for _ = 1, 2 do
		o.rollV += ((party.tilt - o.roll) * 210 - o.rollV * 13) * h
		o.roll += o.rollV * h
		o.liftV += ((party.dip - o.lift) * 300 - o.liftV * 12) * h
		o.lift += o.liftV * h
	end
	local lean = clamp((o.roll - party.tilt) * 0.55, -0.09, 0.09)
	local rise = hop(t, 0, 0.36, 1.35) + hop(t, 0.36, 0.2, 0.3) + clamp((o.lift - party.dip) * 0.35, 0, 0.35) * (1 - free * 0.9)
	local rock = osc(t - 0.04, 0.3, 13, 5.2) * free + osc(t - 0.98, 0.05, 20, 7)
	local side = if rock + lean > 0 then 1 else -1
	-- Качается через ребро, а не сквозь доски саней.
	local foot = CF(-side * box.wide / 2, 0, 0)
	local at = deck * CF(0, rise, 0) * A(0, 0.14 * exp(-3 * t) - 0.05, 0) * foot * A(osc(t, 0.12, 11, 6), 0, rock + lean) * foot:Inverse()
	local flat = 0.3 * exp(-13 * t) * cos(24 * t) + 0.12 * exp(-14 * max(0, t - 0.36)) * (if t > 0.36 then 1 else 0) + 0.07 * exp(-10 * abs(t - 0.98))
	put(box, at, clamp(flat, -0.12, 0.32))
	strap(box, at, clamp((t - 0.7) / 0.26, 0, 1), deck, -0.3)
	if party.load then
		party.load = if t < 2.8 then t else nil
	end
end

---------------------------------------------------------------------------
-- Во дворе: санки с ящиком стоят у каждого, кто ещё не открыл его (атрибут Crate)
---------------------------------------------------------------------------
type Stand = { folder: Folder, box: Crate, base: CFrame, deck: CFrame, t: number, near: number, jump: number, burst: number?, sled: { { part: BasePart, rest: CFrame, size: Vector3 } }, laid: boolean, planks: { any }?, solid: BasePart }
local stands: { [Player]: Stand } = {}
-- Где стоят санки, в осях двора.
Cargo.SPOT = CF(Land.CRATE) * A(0, if Land.CRATE.X > 0 then -0.5 else 0.5, 0) -- круг под них закрыт для зверей и стройки (Shared/Yard)
function Cargo.spot(plot: number): CFrame
	return Plots.yard(plot) * Cargo.SPOT
end

local SEAT, BIG = 1.75, 3.7
local function build(player: Player, plot: number)
	local f = Instance.new("Folder")
	f.Name, f.Parent = "Crate", Rig.root
	local base = Cargo.spot(plot)
	local sled = {}
	local model = Rig.static("sled_start", nil, CF(), nil, f)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(sled, { part = p, rest = p.CFrame, size = p.Size })
			p.CFrame = base * p.CFrame
		end
	end
	-- Сквозь санки не проходят ни игрок, ни зверь под ним.
	local solid = Make.part(V3(6.4, 7, 13.6), base * CF(0, 3.5, 0), WHITE, f)
	solid.Transparency, solid.CanCollide, solid.CanQuery, solid.CastShadow = 1, true, true, false
	stands[player] = { folder = f, box = crate(BIG, f), base = base, deck = base * CF(0, SEAT, 0.6), t = 0, near = 0, jump = 9, burst = nil, sled = sled, laid = false, solid = solid }
end
local function drop(player: Player)
	local o = stands[player]
	if o then
		o.folder:Destroy()
		stands[player] = nil
	end
end

-- Доски разлетаются, из ящика вылетает снег и искры, санки тают в этом же облаке.
local function opens(o: Stand, dt: number)
	local t = (o.burst :: number) + dt
	o.burst = t
	local at = o.deck
	if t < 0.42 then -- пыжится: дрожит всё сильнее и раздувается
		local k = t / 0.42
		put(o.box, at * A(0, 0.05 * sin(t * 60) * k, 0.07 * sin(t * 47) * k), 0.14 * sin(pi * k) - 0.2 * k * k)
		return
	end
	if o.box.part.Parent then
		o.solid.CanCollide, o.solid.CanQuery = false, false
		Sound.play("smash", 0.9, 0.9)
		Sound.play("sparkle", 1.1, 0.8)
		local mid = at * CF(0, o.box.tall / 2, 0)
		Fx.burst(mid, 24, { color = WHITE, color2 = SHADE, size = 3.2, life = 0.7, speed = 22, smoke = true, gravity = 10 })
		Fx.burst(mid, 18, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FFB52E"), size = 1.5, life = 0.9, speed = 34, gravity = 40, glow = 0.6 })
		local planks: { any } = {}
		o.planks = planks
		for i = 1, 14 do
			local a = i / 14 * 2 * pi
			local p = Make.part(if i % 3 == 0 then V3(0.5, 0.5, 2.6) else V3(0.7, 0.22, 2.1), mid, if i % 2 == 0 then ROPE else DARK, o.folder)
			p.CastShadow = false
			table.insert(planks, { part = p, at = mid.Position + V3(cos(a), (i % 4 - 1.5) * 0.7, sin(a)) * 1.2, v = V3(cos(a) * (13 + i % 5 * 2), 17 + i * 5 % 11, sin(a) * (13 + i % 4 * 3)), spin = V3(i % 3 - 1, 1, i % 2 * 2 - 1) * (7 + i % 4 * 2), turn = A(a, a * 2, 0) })
		end
		o.box.part.Parent = nil
		for _, p in o.box.strap do
			p.Parent = nil
		end
	end
	local since = t - 0.42
	local floor = o.base.Position.Y + 0.15
	for _, p in o.planks or {} do
		p.v -= V3(0, 62 * dt, 0)
		p.at += p.v * dt
		if p.at.Y < floor then -- легла на снег, чуть подскочив
			p.at = V3(p.at.X, floor, p.at.Z)
			p.v = V3(p.v.X * 0.45, abs(p.v.Y) * 0.32, p.v.Z * 0.45)
			p.spin *= 0.4
			if p.v.Y < 3 then
				p.v, p.spin = V3(), V3()
			end
		end
		p.turn = A(p.spin.X * dt, p.spin.Y * dt, p.spin.Z * dt) * p.turn
		local k = 1 - ease((since - 1.5) / 0.4)
		p.part.Size = (p.size or p.part.Size) * max(k, 0.02)
		p.size = p.size or p.part.Size
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, CF(p.at) * p.turn)
	end
	-- Санки подскочили от толчка, постояли и ушли вслед за досками.
	local k = 1 - ease((since - 1.35) / 0.35)
	local up = hop(since, 0, 0.3, 0.7)
	for _, p in o.sled do
		p.part.Size = p.size * max(k, 0.02)
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, o.base * CF(0, up, 0) * CF(p.rest.Position * k) * p.rest.Rotation)
	end
end

-- Раз в кадр в лагере.
function Cargo.camp(dt: number)
	for player in stands do
		if not player.Parent then
			drop(player)
		end
	end
	local me = Env.player.Character
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, player in Env.players() do
		local plot = player:GetAttribute("Plot") :: number?
		local on = plot ~= nil and player:GetAttribute("Crate") == true
		local o = stands[player]
		if on and not o then
			build(player, plot :: number)
			o = stands[player]
		elseif o and not on and not o.burst then
			if plot and (o.base.Position - Env.camera().CFrame.Position).Magnitude < 170 then
				o.burst = 0
			else
				drop(player)
				continue
			end
		end
		if not o then
			continue
		end
		if o.burst then
			opens(o, dt)
			if o.burst > 2.5 then
				drop(player)
			end
			continue
		end
		-- Стоит тихо. Хозяин подошёл: ящик подпрыгивает на досках, будто внутри кому-то не терпится.
		local far = if root and player == Env.player then (root.Position - o.base.Position).Magnitude else 99
		o.t += dt
		o.jump += dt
		if far < 26 and o.jump > (if o.near == 0 then 0 else 2.3) then
			o.jump, o.near = 0, 1
			Sound.play("creak", 1.3, 0.5)
		elseif far > 34 then
			o.near = 0
		end
		local j = o.jump
		if j < 1.4 or not o.laid then
			o.laid = j >= 1.4
			local sit = 0.16 * ease(j / 0.14) * (1 - ease((j - 0.14) / 0.08)) -- присел перед прыжком
			local up = hop(j, 0.18, 0.34, 1.15) + hop(j, 0.52, 0.18, 0.25)
			local tip = osc(j - 0.18, 0.2, 13, 4.4)
			local foot = CF((if tip > 0 then -1 else 1) * o.box.wide / 2, 0, 0)
			local at = o.deck * CF(0, up, 0) * foot * A(0, 0, tip) * foot:Inverse()
			local flat = sit + 0.16 * exp(-13 * max(0, j - 0.52)) * (if j > 0.52 then cos(22 * (j - 0.52)) else 0)
			put(o.box, at, flat)
			strap(o.box, at, 1, o.deck, 0.03)
			if j - dt < 0.52 and j >= 0.52 then
				Sound.play("land", 1.4, 0.45)
				Fx.burst(o.deck, 6, { color = WHITE, color2 = SHADE, size = 1.2, life = 0.4, speed = 9, smoke = true, gravity = 14 })
			end
		end
	end
end
-- Лагерь спрятан: заезд.
function Cargo.away()
	for player in table.clone(stands) do
		drop(player)
	end
end

return Cargo
