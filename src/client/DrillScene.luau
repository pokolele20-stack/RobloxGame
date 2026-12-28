--!strict
-- Тренировка вдвоём: зверь бьёт о землю, лагерь уходит под снег, вокруг вырастает мир зверя, и вдвоём с игроком
-- они тянут на полозьях главную постройку этого мира. Правила в Shared.Drill, интерфейс в DrillHud: здесь только картинка.
-- Сцена стоит отдельно, высоко в стороне. Дорога идёт вдоль -Z, s это расстояние по ней.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Rules = require(Shared:WaitForChild("Drill"))
local Track = require(Shared:WaitForChild("Track"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Haul = require(script.Parent.Haul)
local Double = require(script.Parent.Double)
local Harness = require(script.Parent.Harness)
local Stretch = require(script.Parent.Stretch)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local World = require(script.Parent.World)
local TrackView = require(script.Parent.TrackView)

local STAGE = CFrame.new(0, 2000, 8000) * CFrame.Angles(0, math.pi, 0) -- -Z сцены смотрит на солнце: там стоит камера
local HIDE = CFrame.new(0, -400, 0)
local REACH = { 7.5, 9.5, 12.5, 16, 21 } -- рост взрослого зверя по редкости, как при вылуплении
local THEME: { [string]: number } = { storm_wolf = 2, phoenix = 6, shatter_bull = 6, hoop_cobra = 4, yeti_king = 1, celestial_qilin = 8, void_tarasque = 8 } -- мир зверей не из обычных яиц
local V2, V3, A, rnd = Vector2.new, Vector3.new, CFrame.Angles, math.random
local sin, cos, pi, min, max, clamp, exp, abs = math.sin, math.cos, math.pi, math.min, math.max, math.clamp, math.exp, math.abs
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local WOOD, BARK, ROPE = Color3.fromHex("9A6436"), Color3.fromHex("5F3D26"), Color3.fromHex("D8402F")

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end
-- Доля пути до цели за кадр, одинаковая на любой частоте экрана.
local function near(rate: number, dt: number): number
	return 1 - exp(-rate * dt)
end
-- Выскочил выше места и осел.
local function pop(u: number): number
	u = clamp(u, 0, 1) - 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
end

---------------------------------------------------------------------------
-- Миры
---------------------------------------------------------------------------
type Land = { id: string, ground: Color3, dark: Color3, side: Color3, edge: Color3, line: Color3, look: World.Look, night: boolean }
local function land(index: number): Land
	if index == 0 then
		return { id = "camp", ground = c("CFDDEA"), dark = c("BFD0E1"), side = c("DCE9F4"), edge = c("C8423C"), line = c("E9EEF3"), look = World.now(), night = false }
	end
	local z = Zones.list[index]
	if index == 1 then -- снежному зверю другой мир это полярная ночь
		return { id = "snow", ground = c("A9C6E8"), dark = c("97B7DE"), side = c("7FA3D3"), edge = c("5FE8FF"), line = c("E4F1FF"), look = { clock = 22, sky = c("16245C"), fog = c("3C5FA8"), density = 0.24, dark = 1 }, night = true }
	end
	local night = z.clock > 18.5 or z.clock < 5
	return {
		id = z.id, ground = z.ground, dark = z.ground:Lerp(BLACK, 0.055), side = z.side, edge = z.edge, line = WHITE, night = night,
		look = { clock = z.clock, sky = z.sky, fog = z.fog, density = if night then 0.2 else 0.27, dark = if night then 1 else 0 },
	}
end
-- Как постройка стоит на полозьях: поворот, дым, поправка роста для низких и широких.
type Own = { turn: number, smoke: Color3?, grow: number? }
local LOAD: { [string]: Own } = { space = { turn = pi / 2, grow = 1.25 }, lava = { turn = 0, smoke = c("4A3A40") } }

-- Ряды вдоль дальнего края дороги: от и до какого x, шаг, рост, предметы. С ближнего края стоит камера, там пусто.
-- near: мелочь у самой камеры, живёт на коротком круге: мимо неё видно, как быстро идёт упряжка.
type Row = { from: number, to: number, step: number, tall: number, ids: { string }, near: boolean? }
local ROWS: { Row } = {
	{ from = 9.5, to = 9.5, step = 20.4, tall = 1, ids = { "side" } },
	{ from = 22, to = 42, step = 25, tall = 1, ids = { "a", "b", "c", "a", "b" } },
	{ from = 66, to = 120, step = 40, tall = 2.1, ids = { "a", "b" } },
	{ from = 175, to = 240, step = 110, tall = 3.8, ids = { "a", "b" } },
	{ from = 15, to = 24, step = 19, tall = 1.2, ids = { "bit1", "bit2" } },
	{ from = 3.5, to = 12, step = 9, tall = 0.55, ids = { "bit1", "bit2" }, near = true },
}
local CAMP: { Row } = {
	{ from = 3.6, to = 3.6, step = 50, tall = 1, ids = { "lantern" } },
	{ from = 24, to = 44, step = 27, tall = 0.95, ids = { "snow_a", "pine_a", "cabin", "snow_a", "stall", "snow_b", "pine_b" } },
	{ from = 66, to = 110, step = 34, tall = 1.2, ids = { "snow_a", "pine_a", "lodge", "snow_a", "pine_b" } },
	{ from = 240, to = 290, step = 130, tall = 0.95, ids = { "mount_a", "mount_b" } },
	{ from = 12, to = 20, step = 30, tall = 1, ids = { "snow_bit1", "snow_bit2" } },
}
local HOUSE = { cabin = true, lodge = true, stall = true } -- дверью к дороге
local SPAN = 440 -- такой кусок дороги обставлен предметами; что ушло далеко назад, переезжает вперёд за камеру
local BACK = 340 -- столько из него позади зверя
local TILE = 20
local NEAR = 120 -- насколько полотно тянется к камере
local STRIP = 4 -- ширина полос, которыми за волной стелется новая земля
local TICKS = 25 -- столько метров вокруг зверя расчерчено поперёк

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
local Scene = {}
Scene.__index = Scene

local function road(s: number, x: number?, y: number?): CFrame
	return STAGE * CFrame.new(x or 0, y or 0, -s)
end

function Scene.part(e: any, size: Vector3, color: Color3, neon: boolean?, shape: Enum.PartType?): Part
	local p = Make.part(size, STAGE * HIDE, color, e.folder, if neon then Enum.Material.Neon else nil, shape)
	p.CastShadow = not neon
	return p
end

-- Ком снега или земли: гранёный камень одного цвета. Кубик летел бы деталью конструктора.
function Scene.clod(e: any): BasePart
	local rock = Rig.static("crystal_bit1", 1, STAGE * HIDE, nil, e.folder)
	local p = rock:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
	p.TextureID, p.CastShadow = "", false
	return p
end

-- Всё, что двигается, копится и уходит одним вызовом в конце кадра.
function Scene.move(e: any, p: BasePart, at: CFrame)
	local n = #e.moved + 1
	e.moved[n], e.frames[n] = p, at
end

-- Отрезок от a до b: верёвка, ремень, брус.
function Scene.beam(e: any, p: BasePart, a: Vector3, b: Vector3, up: Vector3?)
	local way = b - a
	local long = way.Magnitude
	if long < 0.01 then
		return
	end
	p.Size = V3(p.Size.X, p.Size.Y, long + p.Size.X * 0.3)
	e:move(p, CFrame.lookAt(a + way / 2, b, up or Vector3.yAxis))
end

-- То же для круглой верёвки: у цилиндра ось вдоль X.
function Scene.cord(e: any, p: BasePart, a: Vector3, b: Vector3)
	local way = b - a
	local long = way.Magnitude
	if long > 0.01 then
		p.Size = V3(long + p.Size.Y * 0.4, p.Size.Y, p.Size.Y)
		e:move(p, CFrame.lookAt(a + way / 2, b, if abs(way.Y) > 0.98 * long then Vector3.xAxis else Vector3.yAxis) * A(0, pi / 2, 0))
	end
end

-- Выброс из заранее созданного источника.
function Scene.puff(e: any, at: Vector3, count: number, what: string?)
	local source = e.puffs[what or "dust"]
	source.Parent.CFrame = CFrame.new(at)
	source:Emit(count)
end

-- Ком летит, падает и уходит под землю. Комья берутся по кругу из одного запаса.
function Scene.toss(e: any, at: Vector3, v: Vector3, size: number, color: Color3)
	e.nextBit = e.nextBit % #e.bits + 1
	local b = e.bits[e.nextBit]
	b.p.Size = V3(size * (0.8 + rnd() * 0.5), size * (0.75 + rnd() * 0.3), size)
	b.p.Color = color
	b.at, b.v, b.live = CFrame.new(at) * A(rnd() * 6, rnd() * 6, 0), v, true
	b.spin = V3(rnd() * 14 - 7, rnd() * 14 - 7, 0)
end

-- Комья из-под лапы, полозьев или кулака: летят назад и в стороны.
function Scene.spray(e: any, at: Vector3, count: number, power: number)
	local size = e.unit * 0.5
	for i = 1, count do
		local v = V3((rnd() - 0.5) * 1.6, 0.5 + rnd() * 0.9, 0.2 + rnd() * 0.9) * power
		e:toss(at + V3((rnd() - 0.5) * size, 0.2, 0), STAGE:VectorToWorldSpace(v), size * (0.5 + rnd() * 0.9), if i % 4 == 0 then e.land.edge else e.land.ground:Lerp(if i % 2 == 0 then WHITE else BLACK, 0.12))
	end
end

-- Салют цвета мира с двух сторон дороги.
function Scene.salute(e: any, s: number)
	for side = -1, 1, 2 do
		local at = road(s, side * (e.half + 1), e.tall * 0.5).Position
		for i = 1, 14 do
			local v = V3(-side * (4 + rnd() * 14), 20 + rnd() * 18, (rnd() - 0.5) * 16) * e.unit ^ 0.3
			e:toss(at, STAGE:VectorToWorldSpace(v), 0.7 * e.unit ^ 0.5, if i % 3 == 0 then WHITE elseif i % 3 == 1 then e.land.edge else e.tint)
		end
		Fx.burst(CFrame.new(at), 26, { color = e.land.edge, color2 = WHITE, size = 1.6 * e.unit ^ 0.5, life = 1.1, speed = 40, gravity = 26 })
	end
	Sound.play("win", 1.1)
end

---------------------------------------------------------------------------
-- Обстановка: предметы у дороги и плиты самой дороги
---------------------------------------------------------------------------
type Item = { model: Model, s: number, x: number, y: number, turn: number, tall: number, back: number, span: number, state: string, t: number }

local function dress(e: any, one: Land, rows: { Row }, seed: number): { Item }
	local out: { Item } = {}
	local rand = Track.rng(seed)
	for _, row in rows do
		local first = if one.id == "camp" then row.ids[1] else one.id .. "_" .. row.ids[1]
		local pieces = 0 -- у лавы и космоса предмет из четырёх сеток: их ставим реже
		for _, p in (ReplicatedStorage :: any).Models[first]:GetDescendants() do
			pieces += if p:IsA("MeshPart") then 1 else 0
		end
		local back, span = if row.near then 100 else BACK, if row.near then 160 else SPAN
		local count = math.ceil(span / row.step / (if row.ids[1] == "side" then 1 else pieces ^ 0.85))
		for i = 1, count do
			local id = row.ids[1 + (i * 7 + math.floor(rand() * 2)) % #row.ids]
			local name = if one.id == "camp" then id else one.id .. "_" .. id
			local wall = id == "side"
			local tall = Rig.tall(name) * row.tall * (if wall or id == "lantern" then 1 else 0.8 + rand() * 0.45)
			local s = -back + (i - (if wall then 0 else rand() * 0.6)) * span / count
			local x = row.from + rand() * (row.to - row.from)
			if row.near then -- у маленького зверя камера низко и рядом: мелочь ниже неё и дальше от неё
				tall = min(tall, 0.1 * e.rig.height + 0.6)
				x *= clamp(e.rig.height / 13, 0.5, 1)
			end
			x = if row.near then x + max(e.side, e.rig.size.X / 2) else -e.half - x
			if one.id == "camp" and s < -230 and tall < 60 then
				continue -- лагерь виден полторы секунды, его даль закрыта туманом
			end
			local model = Rig.static(name, tall, STAGE * HIDE, nil, e.folder)
			table.insert(out, {
				model = model, s = s, x = x, y = if wall then -1.6 elseif row.near then -0.1 else -0.9, tall = tall, back = back, span = span, state = "hid", t = 0,
				turn = if wall then 0 elseif id == "lantern" then pi / 2 elseif HOUSE[id] then pi * 1.5 + (rand() - 0.5) * 0.9 else rand() * 6.28,
			})
		end
	end
	return out
end

-- lean: наклон прочь от волны.
local function stand(e: any, it: Item, deep: number, lean: number)
	local at = CFrame.new(it.x, it.y - it.tall * 1.12 * deep, -it.s)
	if lean ~= 0 then
		local way = V3(it.x, 0, -(it.s - e.from))
		at *= CFrame.fromAxisAngle(if way.Magnitude > 0.1 then V3(way.Z, 0, -way.X).Unit else Vector3.xAxis, lean)
	end
	it.model:PivotTo(STAGE * at * A(0, it.turn, 0))
end

-- Плиты дороги: полотно и бордюр с дальней стороны. С ближней полотно уходит за камеру.
local function pave(e: any, one: Land): { any }
	local out = {}
	for i = 1, 15 do
		local even = i % 2 == 0
		local tile: any = { s = -210 + i * TILE, state = "hid", t = 0, far = 0, parts = {}, dip = if even then 0 else -0.05 }
		local tint = if even then one.ground else one.dark
		tile.parts[1] = e:part(V3(e.half + NEAR, 3, TILE + 1), tint)
		TrackView.studs(tile.parts[1], tint)
		tile.parts[2] = e:part(V3(2.4, 3.6, TILE + 0.8), if even then one.edge else one.line)
		out[i] = tile
	end
	return out
end
local function lay(e: any, tile: any, y: number)
	local mid = road(tile.s, 0, y + tile.dip)
	e:move(tile.parts[1], mid * CFrame.new((NEAR - e.half) / 2, -1.5, 0))
	e:move(tile.parts[2], mid * CFrame.new(-e.half - 1.1, -1.2, 0))
end

---------------------------------------------------------------------------
-- Груз: постройка мира на полозьях из брёвен
---------------------------------------------------------------------------
local function buildLoad(e: any)
	local id = e.land.id
	local own: Own = LOAD[id] or { turn = 0 }
	local tall = (11 + 1.15 * e.rig.height) * (own.grow or 1)
	local size = ((ReplicatedStorage :: any).Models[id .. "_big"]):GetAttribute("Size") * (tall / Rig.tall(id .. "_big"))
	local fx, fz = if own.turn == 0 then size.X else size.Z, if own.turn == 0 then size.Z else size.X
	local q: any = { parts = {}, rel = {}, tall = tall, fx = fx, fz = fz, lift = 0, liftV = 0, tip = 0, tipV = 0, roll = 0, rollV = 0 }
	local h, w = 0.075 * tall + 0.6, max(0.9, 0.05 * tall) -- высота полозьев и толщина бруса
	local function add(p: BasePart, at: CFrame)
		table.insert(q.parts, p)
		table.insert(q.rel, at)
	end
	local deck = h + w * 1.5
	local model = Rig.static(id .. "_big", tall, CFrame.identity, nil, e.folder)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			add(p, CFrame.new(0, deck - 0.2, 0) * A(0, own.turn, 0) * p.CFrame)
		end
	end
	local x, long = fx * 0.36, fz * 0.5
	q.runner, q.width = x, w
	for side = -1, 1, 2 do
		-- Полоз: лежачее бревно и нос, загнутый вверх.
		add(e:part(V3(w * 1.3, w, long * 2 + w), BARK), CFrame.new(side * x, w / 2, 0))
		local from = V3(side * x, w / 2, -long)
		for i = 1, 3 do
			local a = i * 0.42
			local to = from + V3(0, sin(a), -cos(a)) * w * 1.7
			add(e:part(V3(w * 1.3, w, w * 2.1), BARK), CFrame.lookAt((from + to) / 2, to))
			from = to
		end
		q.nose = V3(x, from.Y, from.Z)
		for i = -1, 1 do
			add(e:part(V3(w * 0.9, h, w * 0.9), BARK), CFrame.new(side * x, h / 2 + w / 2, i * long * 0.72))
		end
	end
	for i = -2, 2 do
		add(e:part(V3(fx * 0.94, w, w * 1.1), WOOD), CFrame.new(0, h + w / 2, i * long * 0.44))
	end
	add(e:part(V3(fx * 0.88, w * 0.6, fz * 0.98), WOOD:Lerp(BARK, 0.25)), CFrame.new(0, h + w * 1.25, 0))
	-- Поперечина на носах полозьев, к ней вяжут верёвку.
	add(e:part(V3(x * 2 + w * 2.4, w * 0.9, w * 0.9), WOOD), CFrame.new(0, q.nose.Y, q.nose.Z + w * 0.3))
	-- Снег перед полозьями сгребается в валик.
	q.heap = {}
	for i = 1, 6 do
		q.heap[i] = e:clod()
		q.heap[i].Color = e.land.ground:Lerp(WHITE, 0.2)
	end
	local smoke = own.smoke
	if smoke then
		local anchor = Make.anchor(STAGE * HIDE, e.folder)
		Make.emitter(anchor, { color = smoke, size = tall * 0.12, life = 2.6, speed = 7, spread = 18, rate = 7, smoke = true, gravity = -5 })
		add(anchor, CFrame.new(0, deck + tall * 0.95, 0))
	end
	-- Тёплый свет от окон: ночью груз виден издалека.
	if e.land.night then
		local anchor = Make.anchor(STAGE * HIDE, e.folder)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = e.land.edge, tall * 1.6, 1.6, false
		light.Parent = anchor
		add(anchor, CFrame.new(0, tall * 0.4, -fz * 0.7))
	end
	-- Борозды: две тёмные колеи с валиками по краям.
	q.ruts = {}
	for side = -1, 1, 2 do
		table.insert(q.ruts, { x = side * x, p = e:part(V3(w * 1.5, 0.1, 1), e.land.ground:Lerp(BLACK, 0.3)), y = 0.03 })
		for edge = -1, 1, 2 do
			table.insert(q.ruts, { x = side * x + edge * w * 1.05, p = e:part(V3(w * 0.7, w * 0.7, 1), e.land.ground:Lerp(WHITE, 0.3)), y = 0, turn = pi / 4 })
		end
	end
	e.load = q
end

---------------------------------------------------------------------------
-- Упряжь
---------------------------------------------------------------------------
-- Ремень на груди. Отдаёт левую и правую точки, куда вяжут постромки.
local function strap(e: any, rig: any, pet: string): any
	local row = Harness[pet]
	local wide = clamp(0.055 * rig.height, 0.3, 1.1)
	local g: any = { bone = row[1], points = {}, parts = {}, rig = rig }
	for i = 2, #row do
		g.points[i - 1] = V3(row[i][1], row[i][2], row[i][3])
		g.parts[i - 1] = e:part(V3(wide, wide * 0.35, 1), ROPE)
	end
	return g
end
local function wear(e: any, g: any): (Vector3, Vector3)
	local at = g.rig:node(g.bone)
	local n, k = #g.points, g.rig.scale
	local first = at * (g.points[1] * k)
	local mid = (first + at * (g.points[n // 2 + 1] * k)) / 2
	local a = first
	local left, right = first, first
	for i = 1, n do
		local b = at * (g.points[i % n + 1] * k)
		e:beam(g.parts[i], a, b, (a + b) / 2 - mid)
		a = b
		if i == n // 4 then
			right = b
		elseif i == n - n // 4 then
			left = b
		end
	end
	return left, right
end

-- Верёвка из нескольких кусков: провисает дугой, но не глубже земли, натянутая дрожит.
local function rope(e: any, parts: { BasePart }, a: Vector3, b: Vector3, sag: number, shiver: number)
	local n, floor = #parts, STAGE.Y + 0.15
	local from = a
	for i = 1, n do
		local u = i / n
		local to = a:Lerp(b, u) + V3(0, 4 * u * (1 - u) * -sag + sin(u * pi * 2) * shiver, 0)
		to = if to.Y < floor and i < n then V3(to.X, floor, to.Z) else to
		e:cord(parts[i], from, to)
		from = to
	end
end

---------------------------------------------------------------------------
-- Начало
---------------------------------------------------------------------------
local kept: any = nil -- камера и персонаж до сцены: возвращаются, когда закрыта последняя
local lastWorld = 0

local function flags(e: any)
	e.flags = {}
	for _, f in { { m = Rules.FLAG, id = "flag", out = 0 }, { m = e.info.best, id = "flag_gold", out = 5 } } do
		if f.m >= 3 then
			-- Стоит только на дальней стороне: ближний закрывал бы зверя. Через дорогу от него черта.
			local gold = if f.id == "flag_gold" then c("FFC94A") else nil
			local model = Rig.static(f.id, Rig.tall(f.id) * e.unit ^ 0.45, STAGE * HIDE, nil, e.folder)
			local anchor = Make.anchor(STAGE * HIDE, model)
			anchor.CFrame = model.WorldPivot * CFrame.new(0, 15 * e.unit ^ 0.45, 0)
			local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(12, 3.2), LightInfluence = 0, MaxDistance = 300 }, anchor)
			local label = Ui.text(g, L.t("far", L.far(f.m)), UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true, color = gold })
			label.TextScaled = true
			local line = e:part(V3(e.half * 2, 0.1, 0.9 * e.unit ^ 0.4), gold or WHITE)
			table.insert(e.flags, { m = f.m, out = f.out, model = model, line = line, passed = false })
		end
	end
end

local Drill = {}
type Info = { s: string, m: string, g: string?, x: number, best: number, chain: boolean? }

function Drill.begin(info: Info): any
	local pet = PetData.pets[info.s]
	local level = PetData.level(info.x)
	local index = if pet.zone > 0 then pet.zone else THEME[info.s] or 1
	local e: any = setmetatable({
		info = info, pet = pet, level = level, land = land(index), tint = c(PetData.RARITY[pet.rarity].color),
		clock = 0, t = 0, phase = "intro", ready = false, free = false, done = false, paused = false, moved = {}, frames = {}, bits = {}, nextBit = 0, puffs = {},
		s = 0, x = 0, v = 0, crawl = 0, aimFor = 0, panned = 0, from = 0, wave = 0, have = 0, zero = 0, strokes = {}, last = -9, heat = 0, hot = 0, hotFor = 0, tight = 0, shiver = 0, kick = 0, kickV = 0, pups = {},
		punch = 0, slow = 0, closer = 1, tail2 = 0, tailV = 0,
	}, Scene)
	e.folder = Instance.new("Folder")
	e.folder.Name = "Drill"
	e.folder.Parent = Rig.root
	if not kept then
		local cam = Env.camera()
		local char = Env.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		kept = { count = 0, kind = cam.CameraType, fov = cam.FieldOfView, at = cam.CFrame, root = root, home = root and root.CFrame, fixed = root and root.Anchored }
	end
	kept.count += 1

	local rig = Party.petRig(info.s, info.m, REACH[pet.rarity] * PetData.grown(level), nil, info.g)
	e.rig = rig
	e:measure(1)
	e.meter = 1.5 + 0.09 * rig.height -- сколько studs в одном метре: крупный шагает шире. На росте не меняется, иначе флаг уедет
	e.haul = Haul.new(0)
	rig.anim.haul, rig.anim.dir = e.haul, 1
	e.old = land(if info.chain then lastWorld else 0)
	lastWorld = index
	World.stage = table.clone(e.old.look)
	World.indoors = false

	-- Мир, который уйдёт, и мир, который вырастет.
	e.half = max(16, 0.5 * (11 + 1.15 * rig.height) + 4)
	e.oldItems = dress(e, e.old, if e.old.id == "camp" then CAMP else ROWS, 5)
	e.items = dress(e, e.land, ROWS, 11 + index)
	e.oldTiles, e.tiles = pave(e, e.old), pave(e, e.land)
	for _, it in e.oldItems do
		it.state = "up"
		stand(e, it, 0, 0)
	end
	for _, tile in e.oldTiles do
		tile.state = "up"
		lay(e, tile, 0)
	end
	e.floor = e:part(V3(1400, 2, 1400), e.old.side)
	e.floor.CFrame = STAGE * CFrame.new(0, -1.9, 0)
	-- Гребень волны: вздыбленные глыбы новой земли, каждая четвёртая светится. За гребнем сразу стелется новая земля.
	e.crest, e.carpet = {}, {}
	for i = 1, 36 do
		local rock = e:clod()
		rock.Color = e.land.ground:Lerp(if i % 2 == 0 then WHITE else BLACK, 0.14)
		if i % 4 == 0 then
			rock.Color, rock.Material = e.land.edge, Enum.Material.Neon
		end
		e.crest[i] = { rock = rock, wide = 0.8 + rnd() * 0.7, tall = 0.5 + rnd() * 1.1, turn = rnd() * 6.28, lean = rnd() - 0.5, off = rnd() - 0.5 }
	end
	for i = 1, 14 do
		e.carpet[i] = { x = -e.half + (i - 0.5) * STRIP, p = e:part(V3(STRIP, 0.1, 1), e.land.ground) }
	end
	e.ticks = {}
	for i = 1, TICKS do
		local five = i % 5 == 0
		local p = e:part(V3(e.half + NEAR, 0.04, e.meter * (if five then 0.16 else 0.06)), if five then e.land.line:Lerp(e.land.ground, 0.35) else e.land.ground:Lerp(BLACK, 0.13))
		p.CastShadow = false
		e.ticks[i] = { p = p }
	end
	e.disc = e:part(V3(0.1, 1, 1), e.land.side, false, Enum.PartType.Cylinder)

	for i = 1, 56 do
		e.bits[i] = { p = e:clod(), at = STAGE * HIDE, v = Vector3.zero, spin = Vector3.zero, live = false }
	end
	local pale = e.land.ground:Lerp(WHITE, 0.45)
	e.puffs.dust = Make.emitter(Make.anchor(STAGE * HIDE, e.folder), { color = pale, color2 = e.land.ground, size = 1.1 * e.unit ^ 0.7, life = 0.7, speed = 9 * e.unit ^ 0.5, spread = 60, smoke = true, gravity = 4 })
	e.puffs.spark = Make.emitter(Make.anchor(STAGE * HIDE, e.folder), { color = e.land.edge, color2 = WHITE, size = 0.7 * e.unit ^ 0.6, life = 0.6, speed = 22 * e.unit ^ 0.5, spread = 60, gravity = 40 })
	buildLoad(e)
	e.trail = {}
	for side = -1, 1, 2 do
		local anchor = Make.anchor(STAGE * HIDE, e.folder)
		local spray = Make.emitter(anchor, { color = pale, color2 = e.land.ground, size = 1.2 * e.unit ^ 0.7, life = 0.8, speed = 8 * e.unit ^ 0.5, spread = 45, rate = 1, smoke = true, gravity = 3 })
		spray.Enabled = false
		table.insert(e.trail, { anchor = anchor, spray = spray, side = side })
	end

	-- Упряжь: грудной ремень, вага поперёк, от неё верёвка к саням и вторая игроку.
	e.strap = strap(e, rig, info.s)
	local thick = 0.22 + 0.022 * rig.height
	e.thick = thick
	local function line(count: number, k: number?): { BasePart }
		local out = {}
		for i = 1, count do
			out[i] = e:part(V3(1, thick * (k or 1), thick * (k or 1)), ROPE, false, Enum.PartType.Cylinder)
		end
		return out
	end
	e.main, e.left, e.right, e.bridle = line(7, 1.3), line(3), line(3), line(2, 1.15)
	e.hand = line(10, 0.13 / thick) -- верёвка игрока по его руке, а не по росту зверя
	e.bar = e:part(V3(1, thick * 2.6, thick * 2.6), WOOD, false, Enum.PartType.Cylinder)
	e.ring = e:part(V3(thick * 2.2, thick * 4, thick * 4), c("E3B34A"), false, Enum.PartType.Cylinder)

	e.hero = Double.cast()
	if e.hero then
		local len = e.hero.leg
		e.steps = {}
		for i = 1, 2 do
			e.steps[i] = { max = 0.8, high = 0.34, bias = 0, tilt = 0, len = len, rest = if i == 1 then -0.12 else 0.12, work = if i == 1 then 0.2 else 0.3, group = i, from = 0, to = 0, time = 0.2, rel = 0, up = 0, roll = 0 }
		end
	end
	flags(e)

	-- Сияние над полярной ночью: занавес из лучей, каждый гаснет кверху.
	e.veil = {}
	if index == 1 then
		local sky = Make.anchor(STAGE, e.folder)
		for i = 1, 30 do
			local low, high = Instance.new("Attachment"), Instance.new("Attachment")
			local ray = Instance.new("Beam")
			ray.Attachment0, ray.Attachment1, ray.FaceCamera, ray.Segments = low, high, true, 1
			ray.LightEmission, ray.LightInfluence = 0.7, 0
			ray.Width0, ray.Width1 = 42, 50
			low.Parent, high.Parent, ray.Parent = sky, sky, sky
			e.veil[i] = { low = low, high = high, ray = ray }
		end
		e.sky = sky
	end
	e.haul.onStep = function(name: string, len: number)
		for _, l in rig.anim.b.legs do
			if l.name == name then
				local at = rig:node(if l.bones[3] ~= "" then l.bones[3] else l.bones[2]).Position
				at = V3(at.X, STAGE.Y + 0.1, at.Z)
				e:puff(at, clamp(math.floor(len), 2, 6))
				if len > 3 then
					Sound.step(clamp(rig.height / 8, 0.7, 2))
				end
			end
		end
	end
	Sound.music("run")
	e.view = { yaw = 0.12, high = 1, far = 5, look = V3(0, 1, 0), s = 0, pace = 0, fov = 40, pan = 0 }
	e:step(0)
	return e
end

-- Мерки тела: от них зависят место игрока, длина упряжи и расстояние камеры. k: поправка, пока зверь раздут на росте.
function Scene.measure(e: any, k: number)
	local rig = e.rig
	local size, tall = rig.size * k, rig.height * k
	e.unit = tall / 6
	e.tall = (rig.full or rig.size).Y * k
	local ends = Stretch[e.info.s]
	e.nose = max(size.Z / 2, ends[1] * size.Y)
	e.tail = max(size.Z / 2, ends[2] * size.Y * 0.8) + 1.2
	-- Игрок стоит дальше взмаха крыла и щупалец. Мелкого зверя он закрыл бы собой, поэтому у такого идёт с дальней стороны
	-- и чуть впереди морды: сзади его закрыл бы сам зверь.
	local wide = max(size.X / 2, 0.42 * (rig.full or rig.size).X * k) + 2.3 + 0.05 * tall
	e.small = e.small or not e.side and rig.height < 8
	e.side = if e.small then -wide else wide
	e.mate = 0.16 * size.Z + 1.2 -- чуть позади плеча зверя: никто никого не закрывает
	if e.small then
		e.mate = min(e.mate, 0.75 * wide - e.nose - 4)
	end
end

---------------------------------------------------------------------------
-- Движение
---------------------------------------------------------------------------
-- Рывок: груз срывается с места через 0,16 с, когда верёвка стала струной, и доезжает с трением.
local SNAP = 0.16
local function slide(t: number, tau: number): number
	t -= SNAP
	return if t <= 0 then 0 else (1 - exp(-t / tau)) * (1 - 0.6 * exp(-t / 0.05))
end

function Scene.pull(e: any, mult: number)
	if not e.free then
		return
	end
	e.free = false
	local k = (mult - 1) / 4
	e.last = e.clock
	e.have += mult
	table.insert(e.strokes, { t = 0, dist = mult * e.meter, tau = mix(0.2, 0.32, max(e.heat, k)), power = 1 + 1.5 * k ^ 0.7, hit = false })
	e.heat = min(1, e.heat + 0.4)
	Haul.pull(e.haul, 1 + 0.45 * k ^ 0.7, mult * e.meter)
	e.tailV += 7
	if mult > 1 then
		e.hot, e.hotFor, e.punch = min(1, 0.35 + k), 3.4, 1
	end
end

-- Верёвка натянулась: удар по саням, комья, толчок камеры.
local function snap(e: any, p: any)
	local q, power = e.load, p.power
	q.tipV += 0.5 * power
	q.rollV += (rnd() - 0.5) * 0.35 * power
	q.liftV += 1.5 * power
	e.shiver = power
	e.kickV -= 2.2 * power
	Fx.shake(0.12 + 0.35 * (power - 1))
	for side = -1, 1, 2 do
		local at = road(e.x, side * q.runner, 0.3).Position + STAGE:VectorToWorldSpace(V3(0, 0, -q.fz / 2))
		e:puff(at, math.floor(5 * power))
		e:spray(at, math.floor(1 + 2 * (power - 1)), (7 + 5 * power) * e.unit ^ 0.4)
	end
	-- Из-под задних лап летит земля.
	local rig = e.rig
	for _, l in rig.anim.b.legs do
		if l.down and (not l.front or power > 1.6) then
			local at = rig:node(if l.bones[3] ~= "" then l.bones[3] else l.bones[2]).Position
			e:spray(V3(at.X, STAGE.Y + 0.2, at.Z), math.floor(1 + 2 * (power - 1)), (6 + 6 * power) * e.unit ^ 0.35)
		end
	end
	if power > 1 then
		e:puff(road(e.x + q.fz / 2, 0, 1).Position, math.floor(14 * (power - 1)), "spark")
	end
	Sound.play("land", 0.55 + 0.1 * rnd() - 0.08 * (power - 1), 0.35 + 0.3 * (power - 1))
	if power > 2 then
		Sound.play("roar", clamp(1.5 - rig.height * 0.03, 0.7, 1.4), 0.6)
	end
end

-- Путь за кадр от всех рывков, которые ещё не доехали.
local function travel(e: any, dt: number): number
	local go = 0
	for i = #e.strokes, 1, -1 do
		local p = e.strokes[i]
		local was = slide(p.t, p.tau)
		p.t += dt
		if not p.hit and p.t >= SNAP then
			p.hit = true
			snap(e, p)
		end
		if p.t > SNAP + p.tau * 6 then
			go += p.dist * (1 - was)
			table.remove(e.strokes, i)
		else
			go += p.dist * (slide(p.t, p.tau) - was)
		end
	end
	return go
end

function Scene.meters(e: any, have: number)
	e.have = have
end

function Scene.grow(e: any, level: number)
	if level <= e.level then
		return
	end
	local rig = e.rig
	e.grown = { t = 0, from = rig.height, to = rig.height * PetData.grown(level) / PetData.grown(e.level) }
	e.level = level
end

function Scene.pause(e: any, on: boolean)
	e.paused = on
end

function Scene.skip(e: any)
	if e.phase == "intro" then
		e.t = 9
	end
end

---------------------------------------------------------------------------
-- Вступление: удар и волна
---------------------------------------------------------------------------
local POUND = 1.3 -- сколько длится удар
local HIT = 0.12 + POUND * Haul.HIT -- когда лапы коснулись земли
local WAVE = 1.5 -- за сколько волна уходит к горам
local READY = 3
local TAKE = 2.05 -- игрок берёт верёвку
local FAR = 360

local function crash(e: any)
	local rig = e.rig
	e.from = e.s + rig.size.Z * 0.4
	local at = road(e.from, 0, 0.3).Position
	Fx.shake(2.2)
	Sound.play("smash", 0.6, 1.2)
	Sound.play("zone")
	e:puff(at, 24)
	for i = 1, 16 do
		local a = i / 16 * 2 * pi
		local v = V3(cos(a) * 16, 14 + rnd() * 14, sin(a) * 16) * e.unit ^ 0.4
		e:toss(at, STAGE:VectorToWorldSpace(v), (0.5 + rnd() * 0.7) * e.unit ^ 0.7, if i % 3 == 0 then e.land.edge else e.old.ground)
	end
end

local function ripple(e: any, dt: number)
	local was = e.wave
	local u = clamp((e.t - HIT) / WAVE, 0, 1)
	e.wave = if u <= 0 then 0 else 3 + FAR * u ^ 1.9
	local r = e.wave
	if r <= 0 then
		return
	end
	-- Свет, небо и туман меняются вместе с тем, сколько мира уже позади волны.
	local k, look = soft(u * 1.15), World.stage :: World.Look
	local a, b = e.old.look, e.land.look
	look.clock = (a.clock + ((b.clock - a.clock + 12) % 24 - 12) * k) % 24
	look.sky, look.fog, look.density = a.sky:Lerp(b.sky, k), a.fog:Lerp(b.fog, k), mix(a.density, b.density, k)
	look.dark = mix(if a.dark then a.dark elseif a.clock > 18.5 or a.clock < 5 then 1 else 0, b.dark or 0, k)
	local at = road(e.from) * A(0, 0, pi / 2)
	e.disc.Size = V3(0.12, r * 2, r * 2)
	e:move(e.disc, STAGE * CFrame.new(0, -0.8, 0) * STAGE:Inverse() * at)
	for i, g in e.crest do
		local at = if u < 1 then road(e.from) * A(0, (i + 0.5 * g.off) / 36 * 2 * pi, 0) else STAGE * HIDE
		local long = 2 * pi * r / 36
		local high = (0.7 + r * 0.035) * g.tall * min(1, r / 6)
		g.rock.Size = V3(long * g.wide, high * 1.6, high * 1.5 + long * 0.15)
		e:move(g.rock, at * CFrame.new(0, high * 0.35, -r - g.off * long * 0.2) * A(-0.5 + 0.4 * g.lean, g.turn, 0.3 * g.lean))
	end
	for _, strip in e.carpet do
		local half = max(0, r * r - strip.x * strip.x) ^ 0.5
		strip.p.Size = V3(STRIP, 0.1, min(2 * half, 420) + 0.1)
		e:move(strip.p, if half > 0 and u < 1 then road(e.from, strip.x, 0) else STAGE * HIDE)
	end
	-- По кромке катятся комья.
	if u < 1 then
		local eye = Env.camera().CFrame.Position
		for i = 1, 40 do
			local bit = e.bits[i]
			if i > 16 or u > 0.22 then
				local turn = (i + 0.4 * sin(i * 7)) / 40 * 2 * pi
				local spot = road(e.from) * A(0, turn, 0) * CFrame.new(0, 0, r)
				-- Ком, летящий мимо камеры, закрыл бы зверя: вблизи он мельче.
				local size = min((0.5 + (i * 13 % 7) / 9) * (0.8 + r * 0.03) * e.unit ^ 0.35, 0.05 * (spot.Position - eye).Magnitude)
				bit.live = false
				bit.p.Size = V3(size, size * 0.85, size * 1.1)
				bit.p.Color = if i % 4 == 0 then e.land.edge elseif i % 2 == 0 then e.old.ground else e.land.ground
				local hop = abs(sin(e.t * 13 + i * 2.3)) * (1 + r * 0.02)
				e:move(bit.p, spot * CFrame.new(0, size * 0.3 + hop, size * 0.3) * A(e.t * 9 + i, i, 0))
			end
		end
		Fx.shake(0.5 * (1 - u))
	elseif was < FAR then
		for i = 1, 40 do
			e:move(e.bits[i].p, STAGE * HIDE)
		end
	end
	-- Старое проваливается, новое выскакивает.
	for _, it in e.oldItems do
		if it.state == "up" and (u >= 1 or r * (if it.tall > 60 then 2 else 1.1) > V2(it.x, it.s - e.from).Magnitude) then
			it.state, it.t = "down", 0
		end
	end
	for _, it in e.items do
		if it.state == "hid" and (u >= 1 or r > V2(it.x, it.s - e.from).Magnitude) then
			it.state, it.t = "rise", 0
			if abs(it.s - e.from) < 90 and it.tall > 8 and abs(it.x) < 90 then
				e:puff(road(it.s, it.x, 0.5).Position, 8)
			end
		end
	end
	for _, tile in e.oldTiles do
		if tile.state == "up" and r > abs(tile.s - e.from) + TILE / 2 then
			tile.state, tile.t = "down", 0
		end
	end
	for _, tile in e.tiles do
		if tile.state == "hid" and r > abs(tile.s - e.from) + TILE / 2 then
			tile.state, tile.t = "rise", 0
		end
	end
	local q = e.load
	if q.state ~= "up" and r > e.s - e.x then
		q.state, q.t = "up", 0
		q.tipV, q.rollV = 0.9, 0.5
		Sound.play("smash", 0.5, 1)
		Fx.shake(1.8)
		for i = 1, 12 do
			e:spray(road(e.x, (rnd() - 0.5) * q.fx, 0).Position + STAGE:VectorToWorldSpace(V3(0, 0, -q.fz / 2)), 1, 22 * e.unit ^ 0.4)
		end
		e:puff(road(e.x + q.fz / 2, 0, 1).Position, 26)
	end
end

-- Предметы и плиты: доигрывают своё появление, потом едут по кругу следом за зверем.
local function scenery(e: any, dt: number)
	for i = #e.oldItems, 1, -1 do
		local it = e.oldItems[i]
		if it.state == "down" then
			it.t += dt / (0.32 + it.tall * 0.004)
			if it.t >= 1 then
				it.model:Destroy()
				table.remove(e.oldItems, i)
			else
				stand(e, it, it.t * it.t, -0.3 * it.t + 0.05 * sin(it.t * 40))
			end
		end
	end
	for i = #e.oldTiles, 1, -1 do
		local tile = e.oldTiles[i]
		if tile.state == "down" then
			tile.t += dt / 0.22
			if tile.t >= 1 then
				for _, p in tile.parts do
					p:Destroy()
				end
				table.remove(e.oldTiles, i)
			else
				lay(e, tile, -3.2 * tile.t ^ 2)
			end
		end
	end
	for _, it in e.items do
		if it.state == "rise" then
			it.t += dt / (0.42 + it.tall * 0.006)
			local u = min(1, it.t)
			stand(e, it, 1 - pop(u), 0.35 * (1 - u) ^ 2 * cos(u * 9))
			if it.t >= 1 then
				it.state = "up"
			end
		elseif it.state == "up" then
			local behind = e.s - it.s
			if behind > it.back then
				it.s += it.span
				stand(e, it, 0, 0)
			elseif behind > it.back - 50 then -- вдали тихо садится под землю, иначе исчезал бы на глазах
				stand(e, it, soft((behind - it.back + 50) / 48), 0)
			end
		end
	end
	for _, tile in e.tiles do
		if tile.state == "rise" then
			tile.t += dt / 0.4
			lay(e, tile, -3 * (1 - pop(min(1, tile.t))))
			if tile.t >= 1 then
				tile.state = "up"
			end
		elseif tile.state == "up" and e.s - tile.s > 215 then
			tile.s += 15 * TILE
			lay(e, tile, 0)
		end
	end
	if e.wave >= FAR and not e.settled and #e.oldItems == 0 then
		e.settled = true
		e.floor.Color = e.land.side
		e.floor.CFrame = road(e.s, 0, -1.8)
		e.disc:Destroy()
		for _, g in e.crest do
			g.rock:Destroy()
		end
		for _, strip in e.carpet do
			strip.p:Destroy()
		end
	elseif e.settled and abs((e.floorAt or 0) - e.s) > 200 then
		e.floorAt = e.s
		e.floor.CFrame = road(e.s, 0, -1.8)
	end
end

---------------------------------------------------------------------------
-- Помощь: стая и йети
---------------------------------------------------------------------------
local PACK, PUSH = 3.4, 4.1
local SLAM = 1.35 -- первый удар йети
local LEAVE = SLAM + (Haul.BLOWS - 1) * Haul.BLOW + 0.5 -- ударил последний раз, рыкнул и ушёл
local SHARE = { 0.27, 0.21, 0.23, 0.29 } -- доля пути от каждого удара

function Scene.help(e: any, mult: number)
	if e.phase ~= "pull" then
		return
	end
	e.phase, e.t, e.ready, e.free = if mult >= 100 then "push" else "pack", 0, false, false
	-- Метры от помощи не растут, поэтому путь здесь такой, какой хорошо смотрится, а флаги уезжают вперёд на него же.
	e.helpAt = { s = e.s, dist = (if mult >= 100 then 60 else 40) * e.meter }
	e.zero += e.helpAt.dist
	e.heat = 1
	if e.phase == "push" then
		local tall = max(20, e.load.tall * 1.3)
		local yeti = Rig.new("yeti_king", tall, nil, "normal", "yeti_king")
		yeti.anim.onStep = function(at: Vector3, heavy: number)
			Fx.shake(0.5)
			e:puff(at, 8)
			Sound.step(2)
		end
		e.yeti = yeti
		e.shoveWork = Haul.new(0)
		e.shoveWork.work, e.blows = 1, 0
		return
	end
	-- Остальная упряжка; если её не набралось и двоих, прибегают тени самого зверя.
	local data, mine, list = State.data, false, {}
	for _, uid in if data then data.team else {} do
		local p = data.pets[uid]
		if p then
			if not mine and p.s == e.info.s and p.m == e.info.m then
				mine = true
			else
				local reach = REACH[PetData.pets[p.s].rarity] * PetData.grown(PetData.level(p.x))
				table.insert(list, { s = p.s, m = p.m, reach = min(reach, 15, 0.85 * e.rig.height) }) -- главный в кадре тот, кого тренируют
			end
		end
	end
	while #list < 2 do
		table.insert(list, { s = e.info.s, m = "normal", reach = min(0.9 * REACH[e.pet.rarity] * PetData.grown(e.level), 15), shade = true })
	end
	-- Все встают с дальней стороны уступом: никто не заслонит ни зверя, ни игрока и не пробежит у самой камеры.
	local out = if e.small then 1.5 - e.side else e.rig.size.X / 2 + 1.2
	for i = 1, min(3, #list) do
		local one = list[i]
		local rig = Party.petRig(one.s, one.m, one.reach)
		if one.shade then
			for _, p in rig.model:GetDescendants() do
				if p:IsA("MeshPart") and p.Name == "Skin" then
					p.TextureID, p.Color, p.Transparency = "", c("2A2F55"), 0.12
				end
			end
			rig.model:SetAttribute("Look", one.s .. ":shade")
		end
		local half = max(rig.size.X / 2, 0.36 * (rig.full or rig.size).X) + 0.6
		local x = -(out + half)
		out += half * 2
		rig.anim.onStep = function(at: Vector3, heavy: number)
			e:puff(at, 3)
			Sound.step(heavy)
		end
		-- Рядом с грузом места нет: хвостом не в сани, а кто дальше края саней, встаёт чуть позади соседа.
		local room = e.s - e.x - e.load.fz / 2 - 2
		-- Огромный зверь закрыл бы собой мелкого помощника: тот встаёт впереди его морды.
		local back = (i - 1) * 0.35 * rig.size.Z - max(0, e.nose - 0.25 * rig.size.Z)
		local line = e:part(V3(1, e.thick, e.thick), ROPE, false, Enum.PartType.Cylinder)
		table.insert(e.pups, {
			rig = rig, x = x, back = if -x - half > e.load.fx / 2 then back else min(back, room - rig.size.Z / 2 - 1), strap = strap(e, rig, one.s), line = line, late = i * 0.09,
			wide = min(x, -e.load.fx / 2 - half - 1), -- мимо груза пробегает сбоку, а не насквозь
		})
	end
end

local function pack(e: any, dt: number): number
	local t = e.t
	local grab, go = 0.95, 2.55
	local h = e.helpAt
	for _, p in e.pups do
		-- Догоняют сзади, хватают верёвку, в конце отпускают и убегают вперёд, за дальнюю обочину: у камеры никто не проскочит.
		local run = soft((t - p.late) / (grab - 0.1))
		local s = e.s - p.back - (e.nose + 95) * (1 - run) ^ 1.3
		local free = max(0, t - go - p.late)
		local lead = (34 * free * free + 16 * free) * max(1, e.unit * 0.6)
		s += lead
		local x = mix(p.wide, p.x, soft((s - e.x) / max(1, e.s - p.back - e.x)))
		x = mix(x, -e.half - 14, soft((lead - 4) / (e.nose * 2 + 12)))
		local turn = if p.was then math.atan2((p.px or x) - x, max(0.05, s - p.was)) else 0
		p.px = x
		local at = road(s, x) * A(0, turn, 0)
		local v = if p.was then clamp((s - p.was) / max(dt, 0.001), 0, 120) else 60
		p.was = s
		Animator.step(p.rig, dt, at, if v > 6 then "run" else "idle", v)
		local _, right = wear(e, p.strap)
		if t > grab and free == 0 then
			local q = e.load
			e:cord(p.line, road(e.x, -q.runner, q.nose.Y).Position + STAGE:VectorToWorldSpace(V3(0, 0, q.nose.Z)), right)
			if not p.held then
				p.held = true
				e.load.tipV += 0.35
				e.shiver = 1.5
				Sound.play("land", 0.8, 0.5)
				Fx.shake(0.5)
			end
		elseif p.held and free > 0 then
			e:move(p.line, STAGE * HIDE)
		end
	end
	return h.dist * soft((t - grab) / (PACK - grab)) ^ 0.9
end

local function shove(e: any, dt: number): number
	local t = e.t
	local rig, q, work = e.yeti, e.load, e.shoveWork
	local tall = rig.height
	local rise = pop((t - 0.35) / 0.55)
	-- Каждый удар двигает груз на свою долю пути. Груз отскакивает от кулака, йети шагом догоняет его к следующему.
	local go, since = 0, 9
	for n = 0, Haul.BLOWS - 1 do
		local u = t - SLAM - n * Haul.BLOW
		if u < 0 then
			break
		end
		go, since = go + SHARE[n + 1] * (1 - (1 - min(1, u / 1.05)) ^ 2.6), u
		if n >= e.blows then
			e.blows = n + 1
			local hard = if n == 0 or n == Haul.BLOWS - 1 then 1 else 0.55
			q.tipV -= 9 * hard
			q.liftV += 11 * hard
			q.rollV += (if n % 2 == 0 then 4 else -4) * (1 - hard)
			e.kickV -= 9 * hard
			Fx.shake(4 * hard)
			Sound.play("smash", 0.7 - 0.15 * hard, 0.7 + 0.6 * hard)
			e:puff(road(e.x - q.fz / 2, 0, q.tall * 0.4).Position, math.floor(24 * hard))
			for side = -1, 1, 2 do
				e:spray(road(e.x + q.fz / 2, side * q.runner, 0.4).Position, math.floor(7 * hard), 26 * hard * e.unit ^ 0.3)
			end
		end
	end
	local reach = 0
	for _, l in if rig.anim.b then rig.anim.b.legs else {} do
		if l.front then
			reach = 0.95 * l.len - l.a.Z
		end
	end
	local behind = e.x - q.fz * 0.3 - reach -- стены стоят дальше края саней: кулаки проходят над краем
	local away = max(0, t - LEAVE)
	local lag = 0.16 * tall * (if since < 0.1 then since / 0.1 else 1 - soft((since - 0.1) / 0.3))
	local s = behind - lag - 6 * (1 - soft((t - 0.75) / 0.4)) - 30 * away * away
	local deep = tall * 1.2 * (1 - rise) + tall * 1.3 * soft((away - 0.15) / 0.4)
	local mood = "roar"
	if t > SLAM - 0.4 then
		mood, rig.anim.haul = "idle", work
		work.s, work.v, work.shove, work.wide = s, max(1, e.v), t - SLAM, q.fx * 0.34
	end
	if t < 0.35 then
		Fx.shake(0.9)
		if rnd() < dt * 30 then
			e:spray(road(behind + rnd() * 8, (rnd() - 0.5) * tall, 0).Position, 1, 18)
		end
	elseif not e.risen then
		e.risen = true
		Fx.shake(3)
		Sound.play("roar", 0.75, 1.3)
		for _ = 1, 14 do
			e:spray(road(behind + rnd() * 10, (rnd() - 0.5) * tall, 1).Position, 1, 34)
		end
		e:puff(road(behind, 0, 2).Position, 30)
	end
	Animator.step(rig, dt, road(s, 0, -deep), mood :: any, 0)
	return e.helpAt.dist * go
end

local function helped(e: any)
	for _, p in e.pups do
		p.rig:destroy()
		p.line:Destroy()
		for _, part in p.strap.parts do
			part:Destroy()
		end
	end
	e.pups = {}
	if e.yeti then
		e.yeti:destroy()
		e.yeti, e.risen = nil, false
	end
	e.phase, e.t, e.last = "pull", 0, e.clock
end

---------------------------------------------------------------------------
-- Финиш: бросок хищника через линию
---------------------------------------------------------------------------
local LEAP = { squat = 0.4, fly = 1.15, land = 0.75 }
local REST = LEAP.squat + LEAP.fly + LEAP.land -- отдышались: камера отходит вправо, слева повиснет доска с итогом
-- Замедлена только вершина: срывается и падает зверь в полную силу, иначе он всплывал бы.
local function hang(u: number): number
	return u + 0.12 * sin(2 * pi * u) / (2 * pi)
end
-- Приземлился и проехал ещё чуть: с разгона не встают как вкопанные.
local function skid(t: number): number
	return if t <= 0 then 0 else 0.08 * (1 - exp(-t / 0.09))
end

function Scene.finish(e: any)
	if e.phase == "finish" then
		return
	end
	e.phase, e.t, e.ready, e.free = "finish", 0, false, false
	local go = 0
	for _, p in e.strokes do
		go += p.dist * (1 - slide(p.t, p.tau))
	end
	e.strokes = {}
	e.jump = { s = e.s, x = e.x, rest = go, long = e.rig.size.Z * 1.3 + 9, high = 0.42 * e.rig.height + 2.5 }
	-- Линия и флаги выскакивают впереди.
	e.line = {}
	for i = 1, 12 do
		for k = 0, 1 do
			local p = e:part(V3(e.half / 6, 0.1, 1.6 * e.unit ^ 0.4), if (i + k) % 2 == 0 then WHITE else c("23263A"))
			table.insert(e.line, { p = p, x = -e.half + (i - 0.5) * e.half / 6, z = (k - 0.5) * p.Size.Z })
		end
	end
	e.jump.line = e.s + go + e.nose + e.jump.long * 0.42
	Sound.bend(0.55)
	Sound.play("jump", 0.6)
end

-- Подъём над дорогой и фаза прыжка по времени сцены.
local function leap(e: any): (number, number?, number, number)
	local t, j = e.t, e.jump
	local go = soft(t / 0.5) * j.rest
	if t < LEAP.squat then
		return j.s + go, t / LEAP.squat - 1, 0, j.x + go
	end
	local u = (t - LEAP.squat) / LEAP.fly
	local way = hang(clamp(u, 0, 1))
	-- Груз срывается следом и падает позже зверя.
	local w = hang(clamp((t - LEAP.squat - 0.2) / (LEAP.fly + 0.05), 0, 1))
	local x = j.x + j.rest + j.long * (w + skid(t - LEAP.squat - LEAP.fly - 0.25))
	j.lift = 4 * w * (1 - w) * min(e.load.tall * 0.24, e.rig.height * 0.6) -- за мелким зверем груз не взлетает: в кадр лезло бы одно днище
	j.tip = (0.2 * sin(w * pi) - 0.14 * sin(w * 2 * pi)) * (if e.small then 0.5 else 1)
	if w >= 1 and not j.fell then
		j.fell = true
		Fx.shake(5)
		Sound.play("smash", 0.5, 1.4)
		Sound.bend(1)
		e.load.liftV, e.load.tipV, e.load.rollV = 6, 0.8, 0.5
		for side = -1, 1, 2 do
			local at = road(x, side * e.load.runner, 0.5).Position
			e:puff(at, 22)
			e:spray(at, 10, 24 * e.unit ^ 0.4)
		end
	end
	if u >= 1 and not j.landed then
		j.landed = true
		Fx.shake(1.5)
		Sound.play("land", 0.6, 1.2)
		e:puff(road(j.s + go + j.long + e.rig.size.Z * 0.3, 0, 0.3).Position, 16)
		e:salute(j.line)
	end
	local tau: number? = if u < 1 then way else 1 + (t - LEAP.squat - LEAP.fly) / LEAP.land
	if tau and tau >= 2 then
		tau = nil
	end
	return j.s + go + j.long * (way + skid(t - LEAP.squat - LEAP.fly)), tau, j.high * 4 * way * (1 - way), x
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Ближайшее расстояние, с которого все точки попадают в отведённую часть экрана.
local function fit(points: { { p: Vector3, x: number } }, yaw: number, high: number, look: Vector3, fov: number, top: number, low: number): number
	local view = Env.view()
	local tall = math.tan(math.rad(fov / 2))
	local wide = tall * view.X / view.Y
	local dir = V3(sin(yaw), 0, -cos(yaw))
	local near0, far0 = 3, 260
	for _ = 1, 12 do
		local d = (near0 + far0) / 2
		local cam = CFrame.lookAt(V3(look.X, 0, look.Z) + dir * d + V3(0, high, 0), look)
		local ok = true
		for _, q in points do
			local p = cam:PointToObjectSpace(q.p)
			local deep = -p.Z
			if deep < 1 or abs(p.X) > wide * q.x * deep or p.Y > tall * top * deep or p.Y < -tall * low * deep then
				ok = false
				break
			end
		end
		if ok then
			far0 = d
		else
			near0 = d
		end
	end
	return far0
end

local function boxOf(out: { any }, half: Vector3, mid: Vector3, x: number)
	for i = 0, 7 do
		table.insert(out, { p = mid + half * V3(if i % 2 == 0 then -1 else 1, if i % 4 < 2 then -1 else 1, if i < 4 then -1 else 1), x = x })
	end
end

-- Каждые 25 метров другой ракурс, поворот и высота: полминуты одной картинки утомляют.
local VIEWS = { { 0, 1 }, { 0.14, 1.6 }, { -0.12, 0.7 }, { 0.06, 2.1 } }

-- Какой сейчас план.
local function plan(e: any): string
	if e.phase == "finish" and e.t > REST - 0.2 then
		return "rest"
	elseif e.phase == "pull" then
		if not e.grown and e.slow <= 0 then -- пока зверь растёт, ракурс не меняется: иначе не видно, что он стал крупнее
			e.angle = e.have // 25 % #VIEWS + 1
		end
		return "pull" .. e.angle
	end
	return e.phase
end

local function aim(e: any, name: string): any
	local rig, q = e.rig, e.load
	local size, full = rig.size, rig.full or rig.size
	local points = {}
	local pull = e.phase == "pull" or e.phase == "intro"
	-- Тело зверя и игрок стоят между табличками, крылья и рога могут заходить под них.
	boxOf(points, V3(size.X / 2, full.Y / 2, 0.42 * size.Z), V3(0, full.Y / 2, 0), if pull then 0.56 else 0.8)
	boxOf(points, V3(full.X * 0.42, full.Y * (if e.small then 0.5 else 0.3), 0.3 * size.Z), V3(0, full.Y * 0.5, 0), if pull then 0.86 else 0.92)
	-- Кончик морды: хобот и щупальца на рывке вытягиваются дальше, чем в покое.
	local lead, here = 0, road(e.s):Inverse()
	for _, node in rig.nodes do
		lead = max(lead, -(here * node.world.Position).Z)
	end
	e.muzzle = e.muzzle or e.nose - lead
	e.snout = max(e.snout or e.nose, lead + e.muzzle)
	table.insert(points, { p = V3(0, 0.45 * e.tall, -e.snout), x = if pull then 0.76 elseif e.phase == "push" then 0.78 else 0.9 })
	for _, y in { 0, 6 } do
		table.insert(points, { p = V3(e.side + 1.2, y, e.mate), x = 0.72 })
	end
	local yaw, high, top, low, fov, pan = 0.74, 0.2 * e.tall + 1.3, if e.small then 0.88 else 0.92, 0.68, 40, 0
	local look: Vector3 = V3(0, 0.44 * e.tall, 0)
	if e.phase == "pull" then
		local own = VIEWS[e.angle]
		yaw += own[1] + 0.2 * sin(e.clock * 0.31) - (if e.small then 0.12 else 0)
		high *= own[2] * (1 + 0.12 * sin(e.clock * 0.23 + 1))
	end
	if e.phase == "pack" then
		yaw, high, top, low = 0.5, 0.34 * e.tall + 3, 0.86, 0.86
		for _, p in e.pups do
			boxOf(points, V3(p.rig.size.X / 2, p.rig.size.Y * 0.6, p.rig.size.Z * 0.4), V3(p.x, p.rig.size.Y * 0.6, p.back), 0.94)
		end
	elseif e.phase == "push" then
		local back = e.s - e.x
		yaw, high = 0.72, 0.22 * q.tall + 1.5
		look = V3(0, 0.7 * q.tall, back * 0.6)
		boxOf(points, V3(q.fx * 0.4, q.tall / 2, q.fz * 0.4), V3(0, q.tall / 2, back), 0.92)
		local far = back + q.fz / 2 + 4
		table.insert(points, { p = V3(0, e.yeti.height * (if e.t < SLAM - 0.2 then 1.75 else 1.1), far), x = 0.9 }) -- на рёве кулаки над головой
		table.insert(points, { p = V3(e.yeti.height * 0.5, e.yeti.height * 0.6, far + 0.3 * e.yeti.height), x = 0.96 })
		top, low = 0.94, 0.84
	elseif name == "rest" then
		-- Победители справа и крупно, груз пусть уходит под доску.
		points, yaw, high, pan, top, low = {}, 0.5, 0.14 * e.tall + 1.5, 0.56, 0.86, 0.8
		boxOf(points, V3(size.X / 2, full.Y / 2, 0.42 * size.Z), V3(0, full.Y / 2, 0), 0.4)
		boxOf(points, V3(2.4, 4, 1), V3(e.side, 4, e.mate), 0.4) -- руки держат верёвку в стороны
	elseif e.phase == "finish" then
		yaw, high = 1.12, 0.16 * e.tall + 1.2
		look = V3(0, 0.5 * e.tall + 0.4 * e.jump.high, 0.25 * (e.s - e.x))
		boxOf(points, V3(1, 1, 1), V3(0, full.Y + e.jump.high, 0), 0.9)
		if not e.small then
			boxOf(points, V3(q.fx * 0.2, q.tall * 0.5, q.fz * 0.3), V3(0, q.tall * 0.55, e.s - e.x), 0.97)
		end
		low = 0.84
	end
	local far = fit(points, yaw, high, look, fov, top, low)
	if pull and e.small then -- груз втрое выше зверя: камера отходит, чтобы была видна ближняя его часть, но зверь остаётся крупным
		boxOf(points, V3(q.fx * 0.3, q.tall * 0.3, q.fz * 0.3), V3(0, q.tall * 0.3, e.s - e.x), 0.97)
		far = min(far * 1.2, fit(points, yaw, high, look, fov, top, low))
	end
	return { yaw = yaw, high = high, look = look, fov = fov, pan = pan, far = far }
end

local function camera(e: any, dt: number)
	local v = e.view
	e.aimFor -= dt
	e.panned += dt
	local name = plan(e)
	if e.aimFor <= 0 and not e.grown or e.aimed ~= name then -- пока зверь растёт, камера стоит: он прибавляет прямо в кадре
		if e.aimed ~= name then
			e.panned = 0
		end
		e.goal, e.aimFor, e.aimed = aim(e, name), 0.25, name
	end
	local g = e.goal
	local yaw, high, far, look, fov = g.yaw, g.high, g.far, g.look, g.fov
	local rate = if e.slow > 0 then 1.2 elseif e.phase == "pull" then 3.5 elseif e.phase == "push" then 9 elseif name == "rest" then 3 else 5 -- йети встаёт за полсекунды: отъехать надо раньше
	if e.phase == "intro" then
		-- Зверь целиком, наезд на лапу, пока она поднимается, удар, и камера отлетает за волной.
		local rig = e.rig
		local up = soft(e.t / (HIT - 0.1))
		local u = soft((e.t - HIT - 0.05) / 1.65)
		local fly = if rig.gait == "hop" or rig.gait == "fly" then 0.45 else 0 -- эти перед ударом взлетают целиком: камера выше и дальше
		local paw = V3(rig.size.X * 0.2, (mix(0.42, 0.3, up) + fly * 0.7 * up) * e.tall, -rig.size.Z * mix(0.1, 0.34, up))
		yaw = mix(mix(0.98, 0.8, up), yaw, u)
		high = mix(mix(0.16, 0.08, up) * rig.height + 0.6, high, u)
		far = mix(far * mix(0.82, 0.56 + 0.6 * fly, up), far, u)
		look = paw:Lerp(look, soft(u * 1.2))
		fov = mix(50, fov, u)
		rate = 60
		if rig.full and rig.full.Y > 1.25 * rig.height then -- рога и усы выше роста
			far *= 1.12
			look += V3(0, 0.05 * e.tall, 0)
		end
	elseif name ~= "rest" then
		-- Серия пойманных табличек: ниже и ближе. С каждым новым уровнем зверь в кадре чуть крупнее.
		far *= (1 - 0.07 * e.hot) * e.closer
		high *= 1 - 0.4 * e.hot
		yaw -= 0.08 * e.hot
		rate *= soft(e.panned / 0.45) -- к новому месту камера разгоняется, а не срывается
	end
	local k = if dt == 0 then 1 else near(rate, dt)
	v.yaw, v.high, v.far, v.fov, v.look = mix(v.yaw, yaw, k), mix(v.high, high, k), mix(v.far, far, k), mix(v.fov, fov, k), v.look:Lerp(look, k)
	-- За зверем камера едет с запозданием: на рывке он наезжает на неё.
	-- Средний ход учтён заранее, иначе на долгой серии зверь уехал бы под таблички.
	v.pace += (e.v - v.pace) * near(3, dt)
	v.s += (e.s + 0.34 * v.pace - v.s) * near(2.5, dt)
	v.s = clamp(v.s, e.s - 0.12 * v.far, e.s + 0.04 * v.far)
	v.pan = mix(v.pan, g.pan, k)
	e.kickV += (-90 * e.kick - 13 * e.kickV) * dt
	e.kick += e.kickV * dt
	e.punch *= exp(-dt * 3)
	e.slow -= dt
	local d = v.far * (1 + e.kick * 0.045 - 0.09 * soft(e.punch))
	local to = road(v.s) * v.look
	local from = road(v.s) * (V3(v.look.X, 0, v.look.Z) + V3(sin(v.yaw) * d, max(0.7, v.high), -cos(v.yaw) * d))
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = v.fov
	local at = CFrame.lookAt(from, to)
	at = (at - at.RightVector * (v.pan * d * math.tan(math.rad(v.fov / 2)) * Env.view().X / Env.view().Y)) * A(0, 0, e.kick * 0.012) * Fx.shakeOffset(dt)
	cam.CFrame = at + V3(0, max(0, STAGE.Y + 0.6 - at.Y), 0) -- тряска не загоняет камеру под снег
end

local function onScreen(at: Vector3): Vector2
	local cam, view = Env.camera(), Env.view()
	local p = cam.CFrame:PointToObjectSpace(at)
	local k = view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / max(1, -p.Z)
	return V2(view.X / 2 + p.X * k, view.Y / 2 - p.Y * k)
end
-- Где на экране грудь зверя и место над его головой.
function Scene.spot(e: any): Vector2
	return onScreen((wear(e, e.strap) + e.rig:node(e.strap.bone).Position) / 2)
end
function Scene.crown(e: any): Vector2
	local head = e.rig:node("Head").Position
	return onScreen(V3(head.X, STAGE.Y + e.tall, head.Z))
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
local function growth(e: any, dt: number)
	local g = e.grown
	if not g then
		return
	end
	local was = g.t
	g.t += dt
	-- Сжался и вырос тремя толчками, каждый раз перебирая.
	local u, rig = g.t / 1.5, e.rig
	local swell = if u < 0.12 then -0.08 * sin(u / 0.12 * pi) elseif u < 1 then 0.26 * sin((u - 0.12) / 0.88 * pi) * (0.55 + 0.45 * abs(sin((u - 0.12) / 0.88 * pi * 3))) else 0
	local want = mix(g.from, g.to, soft((u - 0.12) / 0.6)) * (1 + swell)
	rig:resize(want / rig.height)
	-- Мерки растут вместе с ним. Груз стоит, где стоял: зверь переступает вперёд на то, что прибавил хвостом.
	local gap = e:gap()
	e:measure(1 / (1 + swell))
	local ahead = e:gap() - gap
	e.s += ahead
	for _, at in { e.helpAt, e.jump } do
		at.s += ahead
	end
	if was < 0.2 and g.t >= 0.2 then
		rig.anim.want, rig.anim.next = "roar", rig.anim.t
		Sound.play("level")
		Sound.play("roar", clamp(1.4 - rig.height * 0.025, 0.7, 1.4), 0.9)
		Fx.shake(1.2)
		e:salute(e.s)
	end
	if u >= 1 then
		e.grown = nil
		e.muzzle, e.snout, e.aimFor, e.panned = nil, nil, 0, 0
		e.slow, e.closer = 2.5, max(0.88, e.closer * 0.955)
	end
end

local function placeLoad(e: any, dt: number)
	local q = e.load
	-- Груз тяжёлый: от рывка клюёт назад и долго успокаивается.
	for _ = 1, 2 do
		local h = dt / 2
		q.tipV += (-52 * q.tip - 5 * q.tipV) * h
		q.tip += q.tipV * h
		q.rollV += (-40 * q.roll - 4 * q.rollV) * h
		q.roll += q.rollV * h
		q.liftV -= 60 * h
		q.lift += q.liftV * h
		if q.lift < 0 then
			q.lift, q.liftV = 0, max(0, -q.liftV * 0.25)
		end
	end
	local y = q.lift * 0.06 * e.unit
	if q.state ~= "up" then
		y = -q.tall * 1.3
	elseif q.t < 1 then
		q.t = min(1, q.t + dt / 0.8)
		y -= q.tall * 1.25 * (1 - pop(q.t))
	end
	local tip = q.tip * 0.09
	if e.phase == "finish" and e.jump.lift then
		y += e.jump.lift
		tip += e.jump.tip
	end
	-- Качается на задней или передней кромке полозьев, в землю не уходит.
	local edge = CFrame.new(0, 0, if tip > 0 then q.fz * 0.45 else -q.fz * 0.45)
	local at = road(e.x, 0, y) * edge * A(tip, 0, q.roll * 0.05) * edge:Inverse()
	q.at = at
	for i, p in q.parts do
		e:move(p, at * q.rel[i])
	end
	local shown = q.state == "up" and y > -2 and y < 0.5
	for i, p in q.heap do
		local side = if i % 2 == 0 then 1 else -1
		local size = q.width * (2 + 0.5 * (i % 3)) * (0.75 + 0.5 * min(1, e.v / (6 * e.meter)))
		p.Size = V3(size * 1.3, size, size)
		e:move(p, if shown then road(e.x, side * q.runner + ((i % 3) - 1) * q.width * 0.8, size * 0.12 - 0.1) * CFrame.new(0, 0, -q.fz / 2 - q.width * (1.4 + 0.3 * (i % 3))) else STAGE * HIDE)
	end
	-- Борозда тянется от места, где груз сорвался.
	local tail = e.x + q.fz * 0.42
	local start = max(e.rutFrom, e.x - 230)
	for _, r in q.ruts do
		local long = tail - start
		if long > 1 and shown then
			r.p.Size = V3(r.p.Size.X, r.p.Size.Y, long)
			e:move(r.p, road((start + tail) / 2, r.x, r.y) * A(0, 0, r.turn or 0))
		end
	end
	for _, w in e.trail do
		w.spray.Enabled = shown and e.v > 0.4
		w.spray.Rate = min(70, e.v * 5)
		w.anchor.CFrame = at * CFrame.new(w.side * q.runner, 0.4, -q.fz / 2)
	end
end

local function harness(e: any, dt: number)
	local q = e.load
	local left, right = wear(e, e.strap)
	e.shiver *= exp(-dt * 7)
	local want = if e.phase == "push" and e.t > 1.3 then 0 elseif e.phase == "pack" or e.phase == "finish" then 1 else Haul.tight(e.haul)
	want = if q.state ~= "up" or q.t < 1 then 0 else want
	e.tight += (want - e.tight) * near(if want > e.tight then 30 else 12, dt)
	local slack = 1 - e.tight
	local shake = sin(e.clock * 95) * 0.05 * e.unit * e.shiver * e.tight
	-- Вага висит между грудью зверя и санями, на провисшей верёвке опускается.
	local nose = q.at * V3(0, q.nose.Y, q.nose.Z)
	local chest = (left + right) / 2
	local floor = STAGE.Y
	if q.state ~= "up" or q.t < 0.5 then
		nose = V3(nose.X, max(nose.Y, floor + 0.2), nose.Z)
	end
	local s = e.s - e.tail
	local flat = road(s).Position
	local k = clamp((flat - chest).Magnitude / max(1, (nose - chest).Magnitude), 0, 1)
	local lift = max(floor + 0.3, mix(chest.Y, nose.Y, k) - slack * 0.32 * e.rig.height)
	local bar = V3(flat.X, lift + shake, flat.Z)
	local across = STAGE.RightVector
	local half = max(e.rig.size.X * 0.48, 1)
	-- Конец ваги тянется к игроку.
	local reach, side = clamp(abs(e.side) - 0.6, half, half + 2), if e.side < 0 then -1 else 1
	local a, b = bar - across * (if side < 0 then reach else half), bar + across * (if side > 0 then reach else half)
	e:cord(e.bar, a, b)
	e:move(e.ring, CFrame.lookAt(bar, bar + across) * CFrame.new(0, 0, 0) * A(0, pi / 2, 0))
	rope(e, e.left, bar - across * half * 0.92, left, slack * 0.12 * e.rig.height, shake)
	rope(e, e.right, bar + across * half * 0.92, right, slack * 0.12 * e.rig.height, -shake)
	local apex = nose + STAGE:VectorToWorldSpace(V3(0, 0, -0.55 * q.runner))
	apex = V3(apex.X, mix(apex.Y, bar.Y, 0.15) - slack * 0.1 * e.rig.height, apex.Z)
	apex = V3(apex.X, max(apex.Y, floor + 0.25), apex.Z)
	for i, p in e.bridle do
		local from = q.at * V3((i * 2 - 3) * q.runner, q.nose.Y, q.nose.Z)
		e:cord(p, V3(from.X, max(from.Y, floor + 0.2), from.Z), apex)
	end
	rope(e, e.main, apex, bar, slack * (0.1 * (apex - bar).Magnitude + 0.06 * e.rig.height), shake * 1.6)
	local hero = e.hero
	if hero then
		local shoulder, hands = Double.grip(hero)
		-- Десять звеньев: до плеча, через плечо в руки и хвостик, который на рывке отлетает назад.
		-- До волны всё это лежит на снегу вдоль дороги.
		e.tailV += (-70 * e.tail2 - 5 * e.tailV) * dt
		e.tail2 += e.tailV * dt
		local held = if e.phase == "intro" then soft((e.t - TAKE) / 0.3) else 1
		local from = bar + across * side * (reach - 0.3)
		local rest = road(e.s - e.mate, e.side + 1, 0.1).Position
		local last, tip = from, shoulder
		for i, p in e.hand do
			local u, at = i / 6, hands
			if i <= 6 then
				at = from:Lerp(shoulder, u) - V3(0, 4 * u * (1 - u) * slack * 0.7 - sin(u * 6.28) * shake * 0.6, 0)
			elseif i > 7 then
				local swing = 0.15 + e.tail2 * (0.6 + 0.35 * (i - 7))
				at = tip + STAGE:VectorToWorldSpace(V3(0, -cos(swing), sin(swing))) * 0.2
			end
			tip = at
			if held < 1 then
				local lie = V3(from.X, floor + 0.1, from.Z):Lerp(rest, i / 10) + across * (0.6 * sin(i * 1.1))
				at = lie:Lerp(at, held)
			end
			at = V3(at.X, max(at.Y, floor + 0.08), at.Z)
			e:cord(p, last, at)
			last = at
		end
	end
end

-- Игрок: тянет, бежит от груза или летит за зверем через линию.
local function person(e: any, dt: number, tau: number?, up: number)
	local hero = e.hero
	if not hero then
		return
	end
	local s = e.s - e.mate
	if e.phase == "finish" and not e.small then
		s -= 2.6 * clamp((12 - e.tall) / 4, 0, 1) * soft(e.t / 0.6) -- камера сбоку: зверя среднего роста он бы закрыл
	end
	local at = road(s, e.side)
	if e.phase == "intro" and e.t < TAKE then
		-- Стоит рядом, от удара подлетает и вертит головой: где это мы.
		Double.mode(hero, "watch", dt)
		local t = e.t
		local w = clamp((t - HIT - 0.03) / 0.55, 0, 1)
		local fly, land = 4 * w * (1 - w), sin(clamp((t - HIT - 0.5) / 0.4, 0, 1) * pi)
		local fear = soft((t - 0.35) / 0.4) * (1 - soft((t - HIT - 0.6) / 0.4))
		local around = soft((t - HIT - 0.7) / 0.2)
		Double.act(hero, at, {
			hip = { 0.04 + 0.7 * fly + 0.75 * land, -0.04 + 0.3 * fly + 0.75 * land }, knee = { 0.06 + 1.3 * fly + 1.4 * land, 0.06 + 0.8 * fly + 1.4 * land },
			arm = { 0.1 + 1.1 * fear + 1.2 * fly, 0.1 + 0.9 * fear + 1.4 * fly }, fold = 0.25 + 0.7 * fear * (1 - fly), lean = -0.12 * fear + 0.3 * land, neck = 0.2 * fear,
			hop = 2.1 * fly, turn = 0.45 * (1 - around) + 1.1 * around * sin((t - HIT - 0.7) * 7), splay = 0.12 + 0.6 * fly,
		})
		return
	end
	if e.phase == "push" and e.t > 1.3 or e.phase == "pack" and e.v > 14 then
		-- Груз догоняет: руки в стороны, бежит со всех ног.
		Double.mode(hero, "run", dt)
		e.stride = (e.stride or 0) + dt * clamp(e.v / 9, 2.2, 4.2)
		local u = e.stride
		local l, lk = Double.step(u, 1, 1.7)
		local r, rk = Double.step(u + 0.5, 1, 1.7)
		local wild = e.phase == "push"
		local wave = sin(u * 2 * pi)
		Double.act(hero, at, {
			fall = 0.16,
			hip = { l, r }, knee = { lk, rk }, arm = if wild then { 2.6 + 0.4 * wave, 2.6 - 0.4 * wave } else { 0.9 + 0.2 * wave, 0.9 - 0.2 * wave },
			fold = if wild then 0.3 else 1.5, lean = 0.2, neck = 0.1, hop = 0.3 * abs(cos(u * 2 * pi)), run = true, turn = if wild then 0.9 * sin(u * 0.9) else 0, splay = if wild then 0.5 else 0,
		})
		for _, f in e.steps do
			f.p, f.u = nil, nil
		end
		return
	end
	if tau and tau > -0.2 and tau < 1.5 then
		-- Летит за верёвкой и болтает ногами, перед землёй выносит их вперёд и садится в присед.
		Double.mode(hero, "leap", dt)
		local fly = clamp((tau + 0.2) / 0.3, 0, 1) * (1 - soft((tau - 0.85) / 0.35))
		local crouch = sin(clamp((tau - 0.85) / 0.65, 0, 1) * pi)
		local ahead = soft((tau - 0.5) / 0.3) * (1 - soft((tau - 0.95) / 0.15))
		local kick = 0.5 * sin(e.clock * 12) * fly * (1 - ahead)
		Double.act(hero, at * CFrame.new(0, up * 0.75, 0) * A((-0.85 + 0.75 * ahead) * fly, 0, 0.22 * sin(e.clock * 5.5) * fly), {
			hip = { mix(0.3, -0.25, fly) + kick + 1.2 * ahead + 0.8 * crouch, mix(-0.2, -0.25, fly) - kick + 1.05 * ahead + 0.8 * crouch },
			knee = { mix(0.3, 0.75, fly) - 0.7 * kick - 0.35 * ahead + 1.2 * crouch, mix(0.4, 0.75, fly) + 0.7 * kick - 0.35 * ahead + 1.2 * crouch },
			arm = { mix(1, 2.7, fly) - 0.9 * ahead, mix(0.8, 2.5, fly) - 0.9 * ahead }, fold = mix(1.2, 0.2, fly), lean = 0.1 + 0.3 * crouch, neck = 0.5 * fly * (1 - ahead),
		})
		for _, f in e.steps do
			f.p, f.u = nil, nil
		end
		return
	end
	if e.phase == "finish" and e.t > LEAP.squat then
		-- Дотянули: три прыжка с руками вверх, потом стоит, подняв кулак.
		Double.mode(hero, "win", dt)
		local w = max(0, e.t - REST + 0.35)
		local u = w * 1.7 % 1
		local more = 1 - soft((w - 1.76) / 0.3)
		local up, squat = 4 * u * (1 - u) * more, max(0, cos(u * 2 * pi)) ^ 3 * more
		Double.act(hero, at * A(0, -0.5 * soft(w / 0.4) * (if e.side < 0 then 1 else 0.6), 0), {
			hip = { 0.05 + 0.45 * squat + 0.35 * up, 0.05 + 0.45 * squat - 0.1 * up }, knee = { 0.1 + 0.8 * squat + 0.9 * up, 0.1 + 0.8 * squat + 0.5 * up },
			arm = { mix(0.15, 2.75 - 0.6 * squat, more), 2.8 - 0.6 * squat + 0.12 * sin(w * 5) }, fold = 0.35 + 0.5 * squat, lean = -0.05 + 0.25 * squat, neck = 0.15,
			hop = 1.3 * up, splay = 0.25, turn = 0.25 * sin(w * 1.7),
		})
		return
	end
	local jerk = 0
	for _, p in e.haul.pulls do
		jerk += p.k * (if p.t < 0.1 then -0.5 * p.t / 0.1 elseif p.t < 0.24 then mix(-0.5, 1, (p.t - 0.1) / 0.14) else 1 - soft((p.t - 0.24) / 0.5))
	end
	Haul.walk(e.steps, s, e.v, e.haul.work, dt)
	Double.mode(hero, "pull", dt)
	Double.pull(hero, at, e.steps, e.haul.work, clamp(jerk, -0.6, 1.5), 0.12 * sin(e.clock * 0.8) - 0.5 * (1 - e.haul.work) * soft(1 - e.v))
end

local function marks(e: any, dt: number)
	-- Флаги стоят на своих метрах. Счёт сервера может чуть разойтись с видом: поправка идёт незаметно.
	local ahead = 0
	for _, p in e.strokes do
		ahead += p.dist * (1 - slide(p.t, p.tau))
	end
	if e.phase == "pack" or e.phase == "push" then
		ahead += e.helpAt.dist - (e.s - e.helpAt.s)
	end
	local zero = e.s + ahead - e.have * e.meter
	e.zero += (zero - e.zero) * near(1.2, dt)
	for _, f in e.flags do
		local s = e.zero + f.m * e.meter + e.nose
		local up = e.phase ~= "intro" or e.wave > s - e.from
		if up and abs(s - (f.at or 1e9)) > 0.05 and min(s, f.at or s) - e.s < 160 and e.s - s < 300 then
			f.at = s
			f.model:PivotTo(road(s, -e.half - 1.2 - f.out, 0.4) * A(0, pi, 0))
			e:move(f.line, road(s, 0, 0.02))
		end
		if not f.passed and e.phase ~= "intro" and e.s + e.nose > s then
			f.passed = true
			e:salute(s)
		end
	end
	-- Метры на дороге: черта, ушедшая назад, встаёт впереди.
	local first = math.floor(e.s / e.meter) - 14
	for i, t in e.ticks do
		local n = first + (i - first) % TICKS
		if t.n ~= n and e.phase ~= "intro" then -- на снегу лагеря, пока волна не прошла, черты были бы лишними
			t.n = n
			e:move(t.p, road(n * e.meter, (NEAR - e.half) / 2, 0.01))
		end
	end
	for _, b in e.line or {} do
		local up = pop(e.t / 0.35)
		e:move(b.p, road(e.jump.line, b.x, -0.3 + 0.36 * up) * CFrame.new(0, 0, b.z))
	end
end

function Scene.step(e: any, dt: number)
	e.clock += dt
	e.t += dt
	local rig = e.rig
	local anim = rig.anim
	local mood, tau, up = "idle", nil :: number?, 0
	local s, x = e.s, e.x
	if e.phase == "intro" then
		if e.t >= HIT and e.t - dt < HIT and dt > 0 or (e.wave == 0 and e.t > HIT) then
			crash(e)
		end
		e.haul.pound = if e.t > 0.12 and e.t < 0.12 + POUND then (e.t - 0.12) / POUND else nil
		x = s - e:gap()
		e.x = x
		ripple(e, dt)
		if e.t > 2.2 and e.t < READY then
			e.haul.work += (0.75 - e.haul.work) * near(6, dt)
		end
		e.rutFrom = x - e.load.fz * 0.5
		if e.t >= READY then
			e.phase = "pull"
			e.last = e.clock - 1
			-- Пропущенное вступление: волна уже прошла, всё стоит на местах.
			if e.wave < FAR then
				ripple(e, 0)
			end
		end
	elseif e.phase == "pull" then
		s += travel(e, dt)
	elseif e.phase == "pack" or e.phase == "push" then
		travel(e, dt)
		local go = if e.phase == "pack" then pack(e, dt) else shove(e, dt)
		s = max(e.s, e.helpAt.s + go)
		if e.phase == "push" and e.t > 1.3 then
			mood = "panic"
		elseif e.phase == "pack" and e.v > 14 then
			mood = "run"
		elseif e.phase == "push" then
			anim.want, anim.next = "look", min(anim.next or 0, anim.t) -- обернулся: что там дрожит
		end
	elseif e.phase == "finish" then
		s, tau, up, x = leap(e)
		mood = if tau and tau > 0 and tau < 1 then "air" elseif e.t > REST and e.t < REST + 2.4 then "joy" else "idle"
		e.done = e.done or e.t > REST + 0.15
	end
	if e.phase ~= "finish" then
		x = s - e:gap()
	end
	e.v += ((s - e.s) / max(dt, 1e-3) - e.v) * near(14, dt)
	e.crawl += (s - e.s) / (rig.size.X * 0.75) -- многоногий: фаза шага от пути, длина шага по размаху ног
	e.s, e.x = s, x
	growth(e, dt)

	-- Тянет не переставая или передышка.
	local since = e.clock - e.last
	e.heat = if since > 0.55 then max(0, e.heat - dt * 1.1) else e.heat
	e.hotFor -= dt
	e.hot = if e.hotFor < 0 then max(0, e.hot - dt * 0.8) else e.hot
	if e.phase ~= "intro" then
		local work = if e.phase == "finish" and e.t > LEAP.squat then 0 else 0.45 + 0.55 * e.heat
		e.haul.work += (work - e.haul.work) * near(5, dt)
	end
	local away = mood ~= "idle" or tau ~= nil
	if away and anim.haul then
		anim.haul = nil
	elseif not away and not anim.haul then
		local work, step = e.haul.work, e.haul.onStep
		e.haul = Haul.new(e.s)
		e.haul.work, e.haul.onStep = work, step
		anim.haul = e.haul
	end
	e.haul.s, e.haul.v = e.s, e.v
	if anim.b and anim.b.many then
		e.haul.crawl = e.crawl
	end
	if not anim.want or anim.want ~= "roar" and anim.want ~= "look" then
		anim.next = (anim.t or 0) + 1 -- случайные жесты мешали бы тянуть
	end
	anim.tau, anim.up, anim.floor, anim.vault = tau, up, 0, false
	anim.onStep = function(at: Vector3, heavy: number)
		e:puff(at, 4)
		Sound.step(heavy)
	end
	-- Двуногий тянется в прыжке вперёд всем телом, а перед землёй откидывается: столбом вверх летел бы шест.
	local dive = if tau and rig.anim.b and rig.anim.b.jump == "hop" then CFrame.new(0, 0.4 * rig.height, 0) * A(-0.55 * sin(pi * clamp(tau / 0.7, 0, 1)) + 0.25 * sin(pi * clamp((tau - 0.7) / 0.3, 0, 1)), 0, 0) * CFrame.new(0, -0.4 * rig.height, 0) else CFrame.identity
	Animator.step(rig, dt, road(e.s, 0, up) * dive, mood :: any, if mood == "idle" then 0 else max(e.v, 20))

	placeLoad(e, dt)
	person(e, dt, tau, up)
	harness(e, dt)
	scenery(e, dt)
	marks(e, dt)
	for _, b in e.bits do
		if b.live then
			b.v -= V3(0, 70 * dt, 0)
			b.at = (b.at + b.v * dt) * A(b.spin.X * dt, b.spin.Y * dt, 0)
			if b.at.Y < STAGE.Y - 2 then
				b.live = false
				b.at = STAGE * HIDE
			end
			e:move(b.p, b.at)
		end
	end
	local dawn = soft((e.wave - 120) / 200)
	if e.sky then
		e.sky.CFrame = road(e.s)
	end
	for i, v in e.veil do
		local t = e.clock
		local a = -0.7 + (i - 15.5) * 0.085
		local r = 430 + 40 * sin(i * 0.45 + t * 0.3)
		local y = 84 + 26 * sin(i * 0.38 + t * 0.35) + 8 * sin(i * 0.9 - t * 0.6)
		local tall = 120 + 40 * sin(i * 0.6 - t * 0.45)
		v.low.Position = V3(sin(a) * r, y, cos(a) * r)
		v.high.Position = V3(sin(a) * r * 1.05, y + tall, cos(a) * r * 1.05)
		local glow = 0.34 * dawn * (0.7 + 0.3 * sin(t * 0.8 + i * 1.1)) * soft(min(i, 31 - i) / 5)
		v.ray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 1 - glow), NumberSequenceKeypoint.new(0.45, 1 - glow * 0.45), NumberSequenceKeypoint.new(1, 1) })
		local hue = 0.42 + 0.06 * sin(i * 0.3 + t * 0.15)
		v.ray.Color = ColorSequence.new(Color3.fromHSV(hue, 0.65, 1), Color3.fromHSV(hue + 0.3, 0.6, 1))
	end
	camera(e, dt)
	Workspace:BulkMoveTo(e.moved, e.frames, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(e.moved)
	table.clear(e.frames)

	-- Настоящий персонаж ждёт под сценой и в кадр не попадает.
	if kept and kept.root and kept.root.Parent then
		kept.root.Anchored = true
		kept.root.CFrame = STAGE * CFrame.new(0, -60, 0)
	end
	if (e.phase == "pack" and e.t > PACK) or (e.phase == "push" and e.t > PUSH) then
		helped(e)
	end
	e.ready = e.phase == "pull" and not e.paused
	e.free = e.ready and e.clock - e.last >= 1 / Rules.RATE
end

-- От зверя до середины груза: хвост, верёвка, полозья.
function Scene.gap(e: any): number
	local q = e.load
	return e.tail + 1.6 + 1.8 * e.unit + 0.55 * q.runner - q.nose.Z
end

function Scene.destroy(e: any)
	e.folder:Destroy()
	e.rig:destroy()
	for _, p in e.pups do
		p.rig:destroy()
	end
	if e.yeti then
		e.yeti:destroy()
	end
	if e.hero then
		Double.destroy(e.hero)
	end
	kept.count -= 1
	if kept.count > 0 then
		return -- следующая тренировка уже началась
	end
	World.stage = nil
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView, cam.CFrame = kept.kind, kept.fov, kept.at
	if kept.root and kept.root.Parent then
		kept.root.CFrame, kept.root.Anchored = kept.home, kept.fixed
	end
	kept = nil
	Sound.bend(1)
	Sound.music("camp")
end

return Drill
