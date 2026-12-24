--!strict
-- Игра на беговой дорожке, картинка: длинная лента с тремя рядами, по ней бежит дублёр игрока, рядом его звери, вокруг мир.
-- Миры меняются через ворота: они приезжают по ленте, за ними всё уже новое. Правила в Shared.Mill, экран в MillHud.
-- Сцена стоит отдельно, высоко в стороне. Бегут к -Z, камера сзади-сверху. way: сколько ленты прошло.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))
local Track = require(Shared:WaitForChild("Track"))
local Rules = require(Shared:WaitForChild("Mill"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Art = require(script.Parent.Art)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Double = require(script.Parent.Double)
local HatchWorld = require(script.Parent.HatchWorld)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)

local STAGE = CFrame.new(0, 2600, -9000)
local HIDE = CFrame.new(0, 2100, -9000)
local LANE = 5 -- ширина ряда
local HALF = LANE * 1.5
local FAR, BACK = 104, 13 -- лента впереди игрока и позади
local SLAT = 4 -- длина планки
local HOP = 5.4 -- высота прыжка
local HIGH, LOW = 6.4, 2.1 -- на какой высоте середина лапки: над комом и над лентой
local BALL = 3.6 -- рост кома
local TOUCH = 1.7 -- на столько перед бегуном вещь хватают: иначе она проходила бы сквозь него
local MISSED = 1.2 -- дальше этого за спиной лапку уже не взять
local SKY, PANELS = 176, 14 -- нарисованное небо: радиус и сколько плит по 15 градусов
local SPAN, AHEAD = 172, 158 -- круг, по которому едут деревья, и сколько из него впереди
local GATE = 0.66 -- размер ворот мира: в заезде они шире дороги
local V2, V3, CF, A, rnd = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles, math.random
local sin, cos, pi, abs, min, max, clamp, exp = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.clamp, math.exp
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local function hex(c: string): Color3
	return Color3.fromHex(c)
end
local PAW, PAD = hex("38B6FF"), hex("E8F8FF")
local GOLD, SHINE = hex("FFB81F"), hex("FFF6C9")
-- Цвет ленты и следа по множителю.
local HEAT: { [number]: Color3 } = { [1] = hex("7FE3FF"), [1.5] = hex("3FDC5A"), [2] = hex("FFB02E"), [3] = hex("FF4FA0") }

local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end
local function near(rate: number, dt: number): number
	return 1 - exp(-rate * dt)
end
-- Выскочил выше места и осел.
local function pop(u: number): number
	u = clamp(u, 0, 1) - 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
end

local function laneX(lane: number): number
	return (lane - 2) * LANE
end

local Scene = {}
Scene.__index = Scene

-- Всё подвижное уходит одним вызовом в конце кадра вместе со зверями.
local function move(p: BasePart, at: CFrame)
	table.insert(Rig.moveParts, p)
	table.insert(Rig.moveFrames, at)
end

---------------------------------------------------------------------------
-- Лапки: пухлая подушечка и четыре пальца
---------------------------------------------------------------------------
type Lump = { at: Vector3, size: Vector3 }
local LUMPS: { Lump } = {
	{ at = V3(0, -0.5, 0), size = V3(2, 1.65, 0.95) },
	{ at = V3(-1.12, 0.42, 0), size = V3(0.74, 0.98, 0.75) },
	{ at = V3(-0.42, 0.98, 0), size = V3(0.78, 1.08, 0.8) },
	{ at = V3(0.42, 0.98, 0), size = V3(0.78, 1.08, 0.8) },
	{ at = V3(1.12, 0.42, 0), size = V3(0.74, 0.98, 0.75) },
}
local function lump(size: Vector3, color: Color3, parent: Instance): Part
	local p = Make.part(size, HIDE, color, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
-- Белый ободок сзади чуть больше самой лапки: её видно на любой ленте.
local function paw(gold: boolean, parent: Instance): any
	local out = { parts = {}, rel = {}, size = {}, gold = gold }
	local k = if gold then 1.55 else 1
	for _, l in LUMPS do
		for layer = 0, 1 do
			local wide = if layer == 0 then V3(0.34, 0.34, -0.3) else Vector3.zero
			local p = lump((l.size + wide) * k, if layer == 0 then (if gold then SHINE else PAD) elseif gold then GOLD else PAW, parent)
			p.CastShadow = layer == 1
			table.insert(out.parts, p)
			table.insert(out.rel, (l.at + V3(0, 0, if layer == 0 then -0.16 else 0.1)) * k)
			table.insert(out.size, p.Size)
		end
	end
	return out
end
local function placePaw(o: any, at: CFrame, size: number)
	for i, p in o.parts do
		p.Size = o.size[i] * max(size, 0.02)
		move(p, at * CF(o.rel[i] * size))
	end
end
local function hidePaw(o: any)
	for _, p in o.parts do
		move(p, HIDE)
	end
end

---------------------------------------------------------------------------
-- Перекладина на два ряда: полосатый брус на двух стойках, под ногами его видно издалека
---------------------------------------------------------------------------
local RED, BLUE = hex("F2413A"), hex("2F6BE0")
local TALL = 1.75 -- на какой высоте середина бруса
local function beam(parent: Instance): any
	local out = { parts = {}, rel = {} }
	local function put(size: Vector3, color: Color3, at: CFrame, shape: Enum.PartType?)
		table.insert(out.parts, Make.part(size, HIDE, color, parent, nil, shape))
		table.insert(out.rel, at)
	end
	local wide = LANE * 2 - 0.9
	for i = 0, 4 do
		put(V3(wide / 5, 1.15, 1.15), if i % 2 == 0 then RED else WHITE, CF((i - 2) * wide / 5, TALL, 0), Enum.PartType.Cylinder)
	end
	for side = -1, 1, 2 do
		put(V3(0.8, TALL + 0.9, 1.5), BLUE, CF(side * wide / 2, (TALL + 0.9) / 2, 0))
		put(V3(1.5, 0.45, 2.6), BLUE:Lerp(BLACK, 0.2), CF(side * wide / 2, 0.22, 0))
		put(V3(1.05, 0.4, 1.75), GOLD, CF(side * wide / 2, TALL + 1, 0))
	end
	return out
end
local function placeBeam(o: any, at: CFrame)
	for i, p in o.parts do
		move(p, at * o.rel[i])
	end
end

---------------------------------------------------------------------------
-- Мир вокруг
---------------------------------------------------------------------------
type Row = { from: number, to: number, count: number, tall: number, ids: { string } }
local ROWS: { Row } = {
	{ from = 20, to = 26, count = 7, tall = 0.75, ids = { "bit1", "bit2" } },
	{ from = 25, to = 38, count = 8, tall = 0.85, ids = { "a", "b", "c" } },
	{ from = 44, to = 72, count = 6, tall = 1.5, ids = { "a", "b", "c" } },
}
local function layout(seed: number): { any }
	local rand = Track.rng(seed)
	local out = {}
	for _, row in ROWS do
		for side = -1, 1, 2 do
			for i = 1, row.count do
				table.insert(out, {
					s = (i - 0.5 + (rand() - 0.5) * 0.7) * SPAN / row.count, x = side * (row.from + rand() * (row.to - row.from)), turn = rand() * 6.28,
					id = row.ids[1 + math.floor(rand() * #row.ids)], tall = row.tall * (0.85 + rand() * 0.4), model = nil, nextModel = nil, lap = 0,
				})
			end
		end
	end
	return out
end

local function grow(e: any, slot: any, zone: any): any
	local id = zone.id .. "_" .. slot.id
	local tall = Rig.tall(id) * slot.tall
	return { model = Rig.static(id, tall, HIDE, nil, e.folder), tall = tall, zone = zone.id }
end

local function paintSky(e: any, zone: any, first: boolean)
	local fresh = {}
	for i, panel in e.panels do
		-- Плита 15 градусов: четверть листа в 60. Третий и четвёртый лист зеркальные, края сходятся.
		local n = (i + 3) % 16
		local flip = n >= 8
		local m = if flip then 15 - n else n
		local q = HatchWorld.pic(panel.gui, Art[`{zone.id}_{if m < 4 then 1 else 2}`])
		q.ImageRectOffset, q.ImageRectSize = V2((m % 4 + (if flip then 1 else 0)) * 256, 0), V2(if flip then -256 else 256, 1024)
		q.ImageTransparency = if first then 0 else 1
		fresh[i] = q
	end
	e.oldSky, e.sky, e.dawn = e.sky, fresh, if first then 1 else 0
	local look = HatchWorld.LOOK[zone.id]
	e.topFrom, e.topTo = e.top or hex(look.top), hex(look.top)
	for _, d in e.drifts do
		d.Enabled = false
	end
	local air = {}
	for _, d in look.near do
		if d.tex ~= "smoke" then
			local p = HatchWorld.drift(e, d, CF(0, 15, -34), V3(64, 24, 60), e.folder)
			p.Rate *= 0.6
			table.insert(air, p)
		end
	end
	e.driftsOld, e.drifts = e.drifts, air
end

-- Небо, земля и то, что летает: новые, как только ворота миновали игрока.
local function sky(e: any, dt: number)
	if e.dawn < 1 then
		e.dawn = min(1, e.dawn + dt / 0.55)
		local u = soft(e.dawn)
		for i, q in e.sky do
			q.ImageTransparency = 1 - u
			if e.oldSky and e.dawn == 1 then
				e.oldSky[i]:Destroy()
			end
		end
		e.top = e.topFrom:Lerp(e.topTo, u)
		for _, panel in e.panels do
			panel.back.Color = e.top
		end
		if e.dawn == 1 then
			e.oldSky = nil
			for _, d in e.driftsOld do
				d.Parent:Destroy()
			end
			e.driftsOld = {}
		end
	end
end

local function floorOf(zone: any): Color3
	return zone.ground
end

local function buildWorld(e: any, zone: any)
	e.panels = {}
	local wide = 2 * SKY * math.tan(pi / 24) + 0.7
	local tall = SKY * 1.047
	for i = 1, PANELS do
		local a = (i - (PANELS + 1) / 2) / 24 * 2 * pi
		local p, g = HatchWorld.plane(V2(wide, tall), e.folder)
		p.CFrame = STAGE * A(0, -a, 0) * CF(0, tall / 2 - SKY * 0.12, -SKY) * A(0, pi, 0)
		local back = Make.part(V3(wide + 2, 420, 1), STAGE * A(0, -a, 0) * CF(0, 90, -SKY - 2), hex(HatchWorld.LOOK[zone.id].top), e.folder, Enum.Material.Neon)
		back.CastShadow = false
		e.panels[i] = { gui = g, back = back }
	end
	e.drifts, e.driftsOld = {}, {}
	paintSky(e, zone, true)
	-- Земля из двух кусков: за воротами уже новая.
	e.floors = {}
	for i = 1, 2 do
		local p = Make.part(V3(420, 2, 260), STAGE * CF(0, -2.2, 0), floorOf(zone), e.folder)
		p.CastShadow = false
		e.floors[i] = p
	end
	e.slots = layout(7)
	for _, slot in e.slots do
		slot.now = grow(e, slot, zone)
	end
end

local function scenery(e: any)
	local cut: number? = if e.gate then e.gate.z else nil
	for _, slot in e.slots do
		local at = e.way + slot.s
		local lap = at // SPAN
		local z = at - lap * SPAN - AHEAD
		if lap ~= slot.lap then
			-- Ушло за спину и появляется вдали: уже из нового мира, если ворота на подходе.
			slot.lap = lap
			if slot.next and e.gate then
				slot.now.model:Destroy()
				slot.now, slot.next = slot.next, nil
			end
		end
		local up = soft((z + AHEAD) / 20)
		slot.now.model:PivotTo(STAGE * CF(slot.x, -1.2 - slot.now.tall * 1.05 * (1 - up), z) * A(0, slot.turn, 0))
	end
	local edge = if cut then clamp(cut, -240, 40) else 60
	move(e.floors[1], STAGE * CF(0, -2.2, edge + 130))
	move(e.floors[2], STAGE * CF(0, -2.2, edge - 130))
end

---------------------------------------------------------------------------
-- Лента
---------------------------------------------------------------------------
local function buildBelt(e: any, tier: any)
	local shell, glow = hex(tier.color), hex(tier.glow)
	e.slats = {}
	local dark = hex("5F6F96") -- не темнее: на чёрной ленте пропадали тёмные ноги
	for i = 1, math.ceil((FAR + BACK) / SLAT) + 1 do
		local p = Make.part(V3(HALF * 2, 0.7, SLAT - 0.12), HIDE, if i % 2 == 0 then dark else hex("6B7CA4"), e.folder)
		p.CastShadow = false
		e.slats[i] = p
	end
	local long, mid = FAR + BACK, (BACK - FAR) / 2
	Make.part(V3(HALF * 2 - 0.3, 0.6, long - 1), STAGE * CF(0, -0.95, mid), hex("3A4668"), e.folder).CastShadow = false
	for side = -1, 1, 2 do
		-- Тонкая черта между рядами.
		local line = Make.part(V3(0.22, 0.1, long), STAGE * CF(side * LANE / 2, 0.02, mid), hex("A9B9DE"), e.folder)
		line.CastShadow = false
		Make.part(V3(1.7, 2, long + 2), STAGE * CF(side * (HALF + 0.85), -0.5, mid), shell, e.folder)
		local strip = Make.part(V3(0.5, 0.24, long + 2), STAGE * CF(side * (HALF + 0.7), 0.55, mid), glow, e.folder, Enum.Material.Neon)
		strip.CastShadow = false
		table.insert(e.strips, strip)
		-- Поручни: по ним видно, что это беговая дорожка.
		for _, z in { -7.5, -1.5 } do
			Make.part(V3(0.45, 3.4, 0.45), STAGE * CF(side * (HALF + 1), 1.7, z), shell:Lerp(BLACK, 0.12), e.folder).CastShadow = false
		end
		Make.part(V3(7.6, 0.6, 0.6), STAGE * CF(side * (HALF + 1), 3.4, -4.5) * A(0, pi / 2, 0), WHITE, e.folder, nil, Enum.PartType.Cylinder).CastShadow = false
		for i = 0, 6 do
			Make.part(V3(2.6, 2.6, 2.6), STAGE * CF(side * (HALF + 0.9), -1.9, BACK - 4 - i * 17), shell:Lerp(BLACK, 0.25), e.folder)
		end
	end
	for _, z in { BACK, -FAR } do
		Make.part(V3(HALF * 2, 1.9, 1.9), STAGE * CF(0, -0.72, z), hex("8FA3C4"), e.folder, nil, Enum.PartType.Cylinder)
	end
end
local function belt(e: any)
	-- Планки двух тонов: круг это пара, поэтому повтора не видно.
	local shift = e.way % (SLAT * 2)
	for i, p in e.slats do
		move(p, STAGE * CF(0, -0.35, -FAR + (i - 1.5) * SLAT - SLAT + shift))
	end
	local want = HEAT[e.mult] or HEAT[1]
	e.heat = e.heat:Lerp(if e.mult == 1 then e.glow else want, near(6, e.dt))
	local flash = max(0, 1 - (e.clock - e.upAt) / 0.5)
	for _, p in e.strips do
		p.Color = e.heat:Lerp(WHITE, flash * 0.7)
	end
end

---------------------------------------------------------------------------
-- Начало
---------------------------------------------------------------------------
type Info = { tier: number, team: { Party.Member }, worlds: { number } }
local kept: any = nil

function Scene.begin(info: Info): any
	local tier = Balance.treadmills[info.tier] or Balance.treadmills[1]
	local first = Zones.list[info.worlds[1] or 1]
	local e: any = setmetatable({
		stage = STAGE, info = info, clock = 0, dt = 0, t = 0, way = 0, x = 0, vx = 0, y = 0, stride = 0, lean = 0, mult = 1, upAt = -9, hitAt = -9, cheerAt = -9, landAt = -9, jumps = 0, trick = "",
		strips = {}, glow = hex(tier.glow), heat = hex(tier.glow), shown = {}, free = { paw = {}, gold = {}, snow = {}, beam = {} }, flies = {}, bits = {}, nextBit = 0, pets = {}, zone = first, air = false, gone = setmetatable({}, { __mode = "k" }),
	}, Scene)
	e.onArrive = function(_fly: any) end -- лапка долетела до счётчика, ставит экран
	e.onWorld = function(_zone: any) end
	e.folder = Instance.new("Folder")
	e.folder.Name = "Mill"
	e.folder.Parent = Rig.root
	local cam = Env.camera()
	kept = { kind = cam.CameraType, fov = cam.FieldOfView, at = cam.CFrame, indoors = World.indoors }
	local ids = {}
	for _, i in info.worlds do
		table.insert(ids, Zones.list[i].id)
	end
	HatchWorld.warm(ids)
	World.indoors, World.gloom = true, 0
	buildBelt(e, tier)
	buildWorld(e, first)
	for _ = 1, 22 do
		table.insert(e.free.paw, paw(false, e.folder))
	end
	table.insert(e.free.gold, paw(true, e.folder))
	table.insert(e.free.beam, beam(e.folder))
	for i = 1, 26 do
		e.bits[i] = { p = lump(Vector3.one, WHITE, e.folder), at = HIDE, v = Vector3.zero, live = false, size = 1 }
	end
	e.hero = Double.cast()
	-- След от ног: чем дороже серия, тем ярче.
	local heel = Make.anchor(STAGE, e.folder)
	e.dust = Make.emitter(heel, { color = hex("C9D8F2"), size = 0.7, life = 0.4, speed = 5, spread = 40, rate = 14, smoke = true })
	e.fire = Make.emitter(heel, { color = HEAT[2], color2 = WHITE, size = 1.1, life = 0.5, speed = 6, spread = 50, rate = 1, glow = 1 })
	e.fire.Enabled = false
	e.heel = heel

	-- Свои звери бегут по обе стороны ленты. Рост поровнен: великан закрыл бы дорогу, мелкий потерялся бы.
	for i, pet in info.team do
		if i > 4 then
			break
		end
		local rig = Party.petRig(pet.s, pet.m, clamp(Party.reach(pet, 5, 0.45), 4.2, 8), 9, pet.g)
		local side = if i % 2 == 1 then 1 else -1
		local row = (i - 1) // 2
		table.insert(e.pets, { rig = rig, x = side * (HALF + 3.6 + rig.size.X / 2 + row * 0.6), z = -5.5 - row * 13 - rig.size.Z * 0.1, hopAt = -9, power = 0, wait = 0, mood = "run", moodTo = 0 })
	end
	Sound.music("run")
	return e
end

---------------------------------------------------------------------------
-- События игры
---------------------------------------------------------------------------
function Scene.jump(e: any)
	e.jumps += 1
	e.trick = if e.mult >= 3 then "flip" elseif e.mult >= 2 then "spin" else ""
	e.air = true
	Sound.play("jump", 1.15, 0.8)
	Fx.burst(STAGE * CF(e.x, 0.3, 0.6), 8, { color = hex("C9D8F2"), size = 1.1, life = 0.4, speed = 12, spread = 70, smoke = true })
end

function Scene.turn(_: any, _way: number)
	Sound.play("step", 1.5, 0.7)
end

local function chips(e: any, at: Vector3, color: Color3, count: number)
	for i = 1, count do
		e.nextBit = e.nextBit % #e.bits + 1
		local b = e.bits[e.nextBit]
		b.size = 0.5 + rnd() * 0.9
		b.p.Color = if i % 3 == 0 then color:Lerp(WHITE, 0.5) else color
		b.at, b.live = CF(at), true
		b.v = V3((rnd() - 0.5) * 22, 6 + rnd() * 16, -4 + rnd() * 20)
	end
end

-- Вещь больше не нужна: убрать и оставить для следующей такой же.
local function stow(e: any, it: any)
	if it.kind == "snow" then
		it.o:place(HIDE)
	elseif it.kind == "beam" then
		placeBeam(it.o, HIDE)
	else
		hidePaw(it.o)
	end
	table.insert(e.free[it.kind], it.o)
end

-- Собрано: лапка подскакивает и летит к счётчику скорости. Куда лететь, знает экран: Scene.aim.
function Scene.take(e: any, event: any)
	local held = e.shown[event.item]
	if held then
		e.shown[event.item] = nil
		table.insert(e.flies, { o = held.o, kind = held.kind, from = held.at.Position, turn = held.turn, t = 0, time = if event.kind == "gold" then 0.62 else 0.42, gain = event.gain, mult = event.mult })
	end
	e.mult = event.mult
	local at = STAGE * CF(e.x, (if event.item.high then HIGH else LOW), -1)
	if event.kind == "gold" then
		Sound.play("win", 1.35, 0.8)
		Fx.burst(at, 26, { color = GOLD, color2 = WHITE, size = 1.8, life = 0.7, speed = 28, gravity = 20 })
		Scene.cheer(e, 1)
	else
		Fx.burst(at, 5, { color = PAW, color2 = WHITE, size = 1.2, life = 0.35, speed = 14 })
	end
	if event.up then
		Scene.cheer(e, event.mult)
	end
end

-- Радость на новой ступени: руки вверх, звери подпрыгивают один за другим.
function Scene.cheer(e: any, mult: number)
	e.cheerAt, e.upAt = e.clock, e.clock
	for i, p in e.pets do
		p.wait, p.power = e.clock + 0.05 + i * 0.09, 1
	end
	if mult > 1 then
		Sound.play("level", 0.9 + mult * 0.1)
		for side = -1, 1, 2 do
			Fx.burst(STAGE * CF(side * (HALF + 1), 1.5, -4), 16, { color = HEAT[mult] or GOLD, color2 = WHITE, size = 1.6, life = 0.8, speed = 34, spread = 28, gravity = 40 })
		end
	end
end

function Scene.hit(e: any, event: any)
	e.hitAt, e.mult = e.clock, 1
	local item = event.item
	if item.beam then -- рисуется только левый из двух
		for other, it in e.shown do
			if other.beam and other.at == item.at then
				item = other
			end
		end
	end
	local held = e.shown[item]
	local color = if item.beam then RED elseif e.zone.id == "snow" then hex("EAF4FF") else e.zone.ground:Lerp(WHITE, 0.35)
	if held then
		e.shown[item] = nil
		stow(e, held)
	end
	local at = STAGE * CF(e.x, 2, -1.6)
	if item.beam then
		for i = 0, 2 do
			chips(e, (STAGE * CF(laneX(item.lane) + i * LANE / 2, TALL, -1.6)).Position, if i == 1 then WHITE else color, 8)
		end
	else
		chips(e, at.Position, color, 16)
	end
	Fx.burst(at, 18, { color = color, size = 2.6, life = 0.55, speed = 22, smoke = true })
	Sound.play("crash", 1.2, 0.8)
	Fx.shake(0.55)
	for i, p in e.pets do
		p.mood, p.moodTo = "panic", e.clock + 0.7 + i * 0.05
	end
end

---------------------------------------------------------------------------
-- Бег
---------------------------------------------------------------------------
local FIELDS = { "fold", "lean", "neck", "hop", "splay", "fall", "twist", "turn", "side", "back" }
local PAIRS = { "hip", "knee", "arm" }
local function blend(a: any, b: any, u: number): any
	if u <= 0 then
		return a
	end
	local out: any = {}
	for _, k in FIELDS do
		out[k] = mix(a[k] or 0, b[k] or 0, u)
	end
	for _, k in PAIRS do
		out[k] = { mix(a[k][1], b[k][1], u), mix(a[k][2], b[k][2], u) }
	end
	return out
end

local function flying(e: any, u: number): any
	local tuck = sin(pi * clamp(u * 1.08, 0, 1))
	if e.trick == "flip" then
		return { hip = { 1.7 * tuck, 1.6 * tuck }, knee = { 0.3 + 2 * tuck, 0.3 + 2 * tuck }, arm = { 1.2 + 0.4 * tuck, 1.2 + 0.4 * tuck }, fold = 0.5 + 0.9 * tuck, lean = 0.1 + 0.45 * tuck, neck = 0.3 * tuck, hop = 0, splay = 0.1 }
	elseif e.trick == "spin" then
		return { hip = { 0.15 + 0.5 * tuck, -0.1 }, knee = { 0.3 + 1.3 * tuck, 0.3 + 0.5 * tuck }, arm = { 2.7, 2.7 }, fold = 0.25, lean = -0.05, neck = 0, hop = 0, splay = 0.5 * tuck }
	end
	local land = soft((u - 0.66) / 0.34)
	return { hip = { mix(1.15, 0.45, land), mix(-0.65, 0.15, land) }, knee = { mix(1.35, 0.25, land), mix(0.95, 0.4, land) }, arm = { mix(1.0, 1.9, tuck), mix(2.2, 1.7, land) }, fold = 0.55, lean = 0.12, neck = 0.1, hop = 0, splay = 0.45 * tuck, fall = 0.06 }
end
local function stumbling(e: any, t: number): any
	local wild = 1 - soft((t - 0.45) / 0.35)
	local s = t * 21
	return {
		hip = { 0.5 + 0.7 * sin(s), 0.5 - 0.7 * sin(s) }, knee = { 0.9 + 0.6 * cos(s), 0.9 - 0.6 * cos(s) }, arm = { 1.9 + 1.2 * sin(s * 0.8), 1.9 - 1.2 * sin(s * 0.8 + 0.7) }, fold = 0.35,
		lean = 0.5 * wild + 0.1, neck = 0.45 * wild, fall = 0.5 * wild, twist = 0.35 * sin(s * 0.5), splay = 0.6 * wild, hop = -0.35 * wild, side = 0.16 * sin(s * 0.5) * wild, turn = 0.3 * sin(s * 0.4), back = 1.7 * soft(t / 0.16) * (1 - soft((t - 0.35) / 0.4)),
	}
end

local function hero(e: any, dt: number, jumped: number)
	local d = e.hero
	local u = (e.t - jumped) / Rules.AIR
	local air = u >= 0 and u < 1
	e.y = if air then 4 * HOP * u * (1 - u) else 0
	if e.air and not air then
		e.air, e.landAt = false, e.clock
		Sound.play("land", 1.3, 0.6)
		Fx.burst(STAGE * CF(e.x, 0.3, 0.4), 10, { color = hex("C9D8F2"), size = 1.2, life = 0.45, speed = 15, spread = 80, smoke = true })
	end
	-- Частота шага растёт с лентой: ноги не скользят и не семенят.
	e.stride += dt * (1.25 + e.speed * 0.052) * (if air then 0.35 else 1)
	e.heel.CFrame = STAGE * CF(e.x, 0.2, 0.9)
	e.dust.Enabled = not air
	e.fire.Enabled = e.mult > 1
	e.fire.Rate = if e.mult >= 3 then 46 elseif e.mult >= 2 then 26 else 12
	e.fire.Color = ColorSequence.new(e.heat, WHITE)
	if not d then
		return
	end
	local pose = Double.run(e.stride)
	-- Ступень взята: кулаки вверх, но ноги бегут.
	local c = e.clock - e.cheerAt
	if c < 1 then
		local pump = 0.25 * sin(c * 19)
		local glad = table.clone(pose)
		glad.arm, glad.fold, glad.splay, glad.lean, glad.neck = { 2.75 + pump, 2.75 - pump }, 0.35 + pump, 0.28, -0.06, 0.12
		glad.hop += 0.5 * abs(sin(c * 9))
		pose = blend(pose, glad, soft(c / 0.14) * (1 - soft((c - 0.65) / 0.35)))
	end
	-- Приземлился: чуть присел и толкнулся дальше.
	local after = e.clock - e.landAt
	if after < 0.22 then
		local k = sin(pi * after / 0.22)
		pose.lean += 0.22 * k
		pose.knee = { pose.knee[1] + 0.5 * k, pose.knee[2] + 0.5 * k }
		pose.hip = { pose.hip[1] + 0.25 * k, pose.hip[2] + 0.25 * k }
		pose.hop -= 0.22 * k
	end
	if air then
		pose = blend(pose, flying(e, u), soft(u / 0.14) * (1 - soft((u - 0.86) / 0.14)))
	end
	local h = e.clock - e.hitAt
	if h < 0.85 then
		pose = blend(pose, stumbling(e, h), soft(h / 0.07) * (1 - soft((h - 0.5) / 0.35)))
	end
	pose.run = true
	Double.mode(d, "run", dt)
	local at = STAGE * CF(e.x, e.y + 0.02, pose.back or 0) * A(0, -e.lean * 0.55, -e.lean * 0.42 + (pose.side or 0))
	if air and e.trick ~= "" then
		local turn = -2 * pi * soft(clamp((u - 0.06) / 0.86, 0, 1))
		local mid = CF(0, d.stand * 0.95, 0)
		at = if e.trick == "flip" then at * mid * A(turn, 0, 0) * mid:Inverse() else at * A(0, turn, 0)
	end
	Double.act(d, at, pose)
end

local function pets(e: any, dt: number)
	for i, p in e.pets do
		if p.wait > 0 and e.clock >= p.wait then
			p.wait, p.hopAt = 0, e.clock
		end
		local time = 0.5 + p.rig.height * 0.02
		local u = (e.clock - p.hopAt) / time
		local up = if u < 1 then 4 * u * (1 - u) * (2.4 + 0.2 * p.rig.height) * p.power else 0
		local mood = if u < 1 then "air" elseif e.clock < p.moodTo then p.mood else "run"
		-- Бегут вровень, но каждый то чуть обгонит, то отстанет.
		local z = p.z + 0.9 * sin(e.clock * 0.7 + i * 2.1)
		local anim: any = p.rig.anim
		anim.tau, anim.up = if u < 1 then u else nil, up
		Animator.step(p.rig, dt, STAGE * CF(p.x, -1.2 + up, z) * A(0, 0.05 * sin(e.clock * 0.9 + i), 0), mood :: any, e.speed)
	end
end

---------------------------------------------------------------------------
-- Что едет навстречу
---------------------------------------------------------------------------
local function borrow(e: any, kind: string): any
	local o = table.remove(e.free[kind])
	if o then
		return o
	end
	if kind == "snow" then
		return Rig.new(e.zone.id .. "_r", BALL)
	elseif kind == "beam" then
		return beam(e.folder)
	end
	return paw(kind == "gold", e.folder)
end

local function items(e: any, play: any)
	local function show(list: { any })
		for _, item in list do
			local dist = Rules.way(item.at) - e.way
			if dist > FAR - 1 then
				break
			end
			if dist > -BACK + 3 and not e.shown[item] and item.at > e.t - 0.2 and not e.gone[item] and item.beam ~= 2 then
				local kind = if item.beam then "beam" else item.kind
				e.shown[item] = { o = borrow(e, kind), kind = kind, item = item, turn = 0, at = CF(), way = Rules.way(item.at), seed = item.at * 3 }
				e.gone[item] = true
			end
		end
	end
	show(play.items)
	show(play.soon)
	for item, it in e.shown do
		local z = e.way - it.way - TOUCH
		-- Лапку, которую уже не схватить, сжимаем: у самой камеры она закрыла бы бегуна.
		local paws = it.kind == "paw" or it.kind == "gold"
		if paws and z > MISSED then
			it.shrink = (it.shrink or 1) - e.dt / 0.13
		end
		if z > BACK - 1 or it.shrink and it.shrink <= 0 then
			e.shown[item] = nil
			stow(e, it)
			continue
		end
		local rise = pop((z + FAR) / 12)
		local x = laneX(item.lane)
		if it.kind == "snow" then
			local roll = z / (BALL / 2)
			it.at = STAGE * CF(x, BALL / 2 * rise, z)
			it.o:place(it.at * A(roll, 0, 0) * CF(0, -BALL / 2, 0))
		elseif it.kind == "beam" then
			it.at = STAGE * CF(x + LANE / 2, (rise - 1) * 3, z)
			placeBeam(it.o, it.at)
		else
			local wave = sin(e.clock * 3.2 + it.seed)
			it.turn = (if it.kind == "gold" then 0.95 else 0.5) * wave
			local lift = if item.high then HIGH else LOW
			it.at = STAGE * CF(x, (if it.kind == "gold" then lift + 0.5 else lift) + 0.22 * sin(e.clock * 4 + it.seed), z)
			placePaw(it.o, it.at * A(-0.12, it.turn, 0), rise * soft(it.shrink or 1))
		end
	end
end

-- Собранные лапки летят в счётчик: точка экрана задана долями, глубина своя.
local function soar(e: any, dt: number)
	local cam = Env.camera()
	local view = Env.view()
	local tall = math.tan(math.rad(cam.FieldOfView / 2))
	local aim = e.aim or V2(0.12, 0.1)
	local goal = (cam.CFrame * CF((aim.X * 2 - 1) * tall * view.X / view.Y * 12, (1 - aim.Y * 2) * tall * 12, -12)).Position
	for i = #e.flies, 1, -1 do
		local f = e.flies[i]
		f.t += dt
		local u = f.t / f.time
		if u >= 1 then
			hidePaw(f.o)
			table.insert(e.free[f.kind], f.o)
			table.remove(e.flies, i)
			e.onArrive(f)
			continue
		end
		local q = u * u * (1.6 - 0.6 * u)
		local peak = f.from + V3(0, 3.4, 0)
		local at = f.from:Lerp(peak, min(1, u * 1.8)):Lerp(goal, q)
		placePaw(f.o, CF(at) * cam.CFrame.Rotation * A(0, 0, -5 * u), mix(1, if f.kind == "gold" then 0.3 else 0.24, 1 - (1 - u) ^ 3) * (1 + 0.3 * max(0, sin(pi * u * 5)) * (1 - min(1, u * 5))))
	end
	for _, b in e.bits do
		if b.live then
			b.v -= V3(0, 60 * dt, 0)
			b.at += b.v * dt
			if b.at.Y < STAGE.Y - 0.2 then
				b.live, b.at = false, HIDE
			end
			b.p.Size = Vector3.one * b.size
			move(b.p, b.at)
		end
	end
end

---------------------------------------------------------------------------
-- Ворота в следующий мир
---------------------------------------------------------------------------
-- Мир n-й полуминуты: открытые по кругу.
local function worldAt(e: any, phase: number): any
	return Zones.list[e.info.worlds[phase % #e.info.worlds + 1]]
end
local function gates(e: any)
	local phase = math.floor(e.t / Rules.PHASE) + 1
	local at = phase * Rules.PHASE + 0.5
	local goal = worldAt(e, phase)
	if not e.gate and (goal ~= e.zone or #e.info.worlds == 1) then
		-- Заранее, по одному за кадр, растим деревья нового мира.
		if at - e.t < 11 and goal ~= e.zone then
			for _, slot in e.slots do
				if not slot.next then
					slot.next = grow(e, slot, goal)
					break
				end
			end
		end
		local z = e.way - Rules.way(at)
		if z > -AHEAD then
			local model = Rig.static(goal.id .. "_gate", Rig.tall(goal.id .. "_gate") * GATE, HIDE, nil, e.folder)
			e.gate = { model = model, tall = Rig.tall(goal.id .. "_gate") * GATE, way = Rules.way(at), zone = goal, z = z, passed = false }
			e.floors[2].Color = floorOf(goal)
		end
	end
	local g = e.gate
	if not g then
		return
	end
	g.z = e.way - g.way
	g.model:PivotTo(STAGE * CF(0, -1.5 - g.tall * (1 - soft((g.z + AHEAD) / 26)), g.z))
	if g.z > -3 and not g.passed then
		g.passed, e.zone = true, g.zone
		paintSky(e, g.zone, false)
		Sound.play("zone", 1.2, 0.6)
		Fx.burst(STAGE * CF(0, 6, -10), 40, { color = g.zone.edge, color2 = WHITE, size = 2.2, life = 0.8, speed = 46 })
		for i, p in e.pets do
			p.wait, p.power = e.clock + i * 0.07, 0.7
		end
		-- Комья теперь здешние.
		for _, o in e.free.snow do
			o:destroy()
		end
		e.free.snow = {}
		for item, it in e.shown do
			if it.kind == "snow" then
				it.o:destroy()
				it.o = Rig.new(g.zone.id .. "_r", BALL)
			end
		end
		e.onWorld(g.zone)
	end
	if g.z > 34 then
		g.model:Destroy()
		e.gate = nil
		e.floors[1].Color = floorOf(e.zone)
		for _, slot in e.slots do -- кто не успел смениться по дороге
			if slot.next then
				slot.now.model:Destroy()
				slot.now, slot.next = slot.next, nil
			end
		end
	end
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
-- t: время игры, play: счёт правил. Собранное и удары приходят отдельно, через take и hit.
function Scene.step(e: any, dt: number, t: number, play: any)
	e.dt = dt
	e.clock += dt
	e.t = t
	local was = e.way
	e.way = Rules.way(max(0, t))
	e.speed = if dt > 0 then (e.way - was) / dt else 25
	e.speed = clamp(e.speed, 0, 60)
	local want = laneX(play.lane)
	local before = e.x
	e.x += (want - e.x) * near(17, dt)
	e.vx = if dt > 0 then (e.x - before) / dt else 0
	e.lean += (clamp(e.vx / 34, -1, 1) - e.lean) * near(16, dt)
	gates(e)
	scenery(e)
	sky(e, dt)
	belt(e)
	items(e, play)
	hero(e, dt, play.jumped)
	pets(e, dt)

	-- Сзади-сверху: игрок целиком, под ним три ряда, впереди видно на две секунды.
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	local rush = clamp((e.speed - 25) / 15, 0, 1)
	e.fov = (e.fov or 52) + (52 + 5 * rush + (if e.mult >= 3 then 3 else 0) - (e.fov or 52)) * near(3, dt)
	cam.FieldOfView = e.fov
	e.camX = (e.camX or 0) + (e.x * 0.62 - (e.camX or 0)) * near(9, dt)
	e.camY = (e.camY or 0) + (e.y * 0.16 - (e.camY or 0)) * near(12, dt)
	local intro = 1 - soft(e.clock / 1.5) -- в начале камера облетает бегуна сбоку: видно, кто бежит
	local eye = V3(e.camX, 11.4 + e.camY, 17):Lerp(V3(e.camX + 11, 5, 5), intro)
	local look = V3(e.camX * 0.9, 3.4 + e.camY, -13):Lerp(V3(e.camX, 3.2, -2), intro)
	cam.CFrame = STAGE * CFrame.lookAt(eye, look) * A(0, 0, -e.lean * 0.018) * Fx.shakeOffset(dt)
	soar(e, dt)
end

function Scene.destroy(e: any)
	for _, p in e.pets do
		p.rig:destroy()
	end
	for _, it in e.shown do
		if it.kind == "snow" then
			it.o:destroy()
		end
	end
	for _, o in e.free.snow do
		o:destroy()
	end
	if e.hero then
		Double.destroy(e.hero)
	end
	e.folder:Destroy()
	World.indoors = kept.indoors
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView, cam.CFrame = kept.kind, kept.fov, kept.at
	Sound.music("camp")
end

return Scene
