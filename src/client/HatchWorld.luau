--!strict
-- Мир вокруг сцены вылупления: нарисованное небо с дальним планом по кругу, погода, лучи и то, что загорается вместе с именем зверя.
-- Чем реже зверь, тем больше: свет с неба, искры по кругу, сияние во всё небо, кометы, у секретных радуга.
local Loading = require(game:GetService("ReplicatedFirst"):WaitForChild("First"):WaitForChild("Loading"))
local Env = require(script.Parent.Env)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Art = require(script.Parent.Art)
local World = require(script.Parent.World)

local HatchWorld = {}
local V2, V3, CF, A, rnd = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles, math.random
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2
local SKY, PANELS = 165, 24 -- радиус неба и сколько плит в круге: картинка на 120 градусов, соседняя зеркальная
local TOP = 299 -- выше картинки небо одного цвета, на этой высоте свод: камера может смотреть хоть в зенит
local FLOOR = -0.75 -- земля вокруг помоста чуть ниже его верха
local HIGH, LOW = SKY * 1.047, -SKY * 0.12

type Drift = Make.Soft
type Look = { fog: string, top: string, ray: string, near: { Drift } }
-- fog: дымка у земли, та же, что внизу картинки. top: цвет верхнего края картинки, им же залито небо выше неё. near: что летает вокруг, up вверх, side вбок.
local LOOK: { [string]: Look } = {
	snow = { fog = "a9d8fb", top = "3141a0", ray = "dff4ff", near = {
		{ tex = "flake", colors = { "ffffff", "cfeaff" }, size = 0.9, rate = 26, life = 7, speed = 3, up = -1.2, side = 1, spin = 60 },
		{ tex = "glow", colors = { "ffffff", "9fe8ff" }, size = 0.5, rate = 22, life = 6, speed = 2, up = -0.8, side = 1.4, glow = 0.6 },
	} },
	pine = { fog = "cdf2c0", top = "2679b8", ray = "fff3b0", near = {
		{ tex = "leaf", colors = { "7fd04a", "e9d24c" }, size = 1.1, rate = 12, life = 7, speed = 3, up = -1, side = 2, spin = 140 },
		{ tex = "glow", colors = { "fff7b0", "d8ff8a" }, size = 0.7, rate = 20, life = 6, speed = 1.5, up = 0.5, glow = 1 },
	} },
	crystal = { fog = "d9a4ff", top = "3a2c82", ray = "ffd2ff", near = {
		{ tex = "star", colors = { "ffffff", "ff9df2" }, size = 2.6, rate = 14, life = 2.4, speed = 0.6, up = 0.2, glow = 1 },
		{ tex = "shard", colors = { "ff9df2", "8ff0ff" }, size = 0.9, rate = 10, life = 7, speed = 1.5, up = 0.7, glow = 0.4, spin = 50 },
	} },
	desert = { fog = "ffb865", top = "5f2e75", ray = "ffe9a0", near = {
		{ tex = "glow", colors = { "ffe9a8", "ff9d4d" }, size = 0.5, rate = 34, life = 5, speed = 5, up = 0.3, side = 5, glow = 0.8 },
		{ tex = "star", colors = { "fff2b0", "ffcf5c" }, size = 1.8, rate = 8, life = 2.2, speed = 1, side = 2, glow = 1 },
	} },
	candy = { fog = "ffd3e6", top = "9d7cf5", ray = "ffffff", near = {
		{ tex = "sprinkle", colors = { "ff6fb5", "6fe0ff", "ffe05c" }, size = 0.8, rate = 14, life = 7, speed = 3, up = -1.3, side = 0.6, spin = 200 },
		{ tex = "bubble", colors = { "ffffff", "ffc6ec" }, size = 1.5, rate = 7, life = 7, speed = 1.5, up = 0.8, glow = 0.3 },
	} },
	lava = { fog = "d84a22", top = "271022", ray = "ffb45c", near = {
		{ tex = "ember", colors = { "fff0a0", "ff5a1f" }, size = 0.6, rate = 38, life = 5, speed = 6, up = 3.2, side = 1, glow = 1, spin = 200 },
		{ tex = "smoke", colors = { "3a1a22", "1d0a1e" }, size = 7, rate = 2, life = 8, speed = 2, up = 0.8 },
	} },
	shroom = { fog = "3fb6b4", top = "232c67", ray = "b8fff0", near = {
		{ tex = "glow", colors = { "9dffe6", "36f2c0" }, size = 0.9, rate = 26, life = 7, speed = 2, up = 0.7, glow = 1 },
		{ tex = "bubble", colors = { "c8fff4", "9d8bff" }, size = 1.1, rate = 6, life = 6, speed = 1.5, up = 0.9, glow = 0.6 },
	} },
	space = { fog = "7d4fe0", top = "44298c", ray = "f0c8ff", near = {
		{ tex = "star", colors = { "ffffff", "ff9df2" }, size = 2.2, rate = 18, life = 2.6, speed = 0.5, glow = 1 },
		{ tex = "glow", colors = { "8ad8ff", "ff8af4" }, size = 0.8, rate = 22, life = 7, speed = 1.5, up = 0.5, glow = 1 },
	} },
}

HatchWorld.LOOK = LOOK

local function hex(c: string): Color3
	return Color3.fromHex(c)
end
local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Картинка на плоскости: сама плита не видна, свет на неё не действует.
local function plane(size: Vector2, parent: Instance, over: number?): (Part, SurfaceGui)
	local p = Make.part(V3(size.X, size.Y, 0.05), CF(), WHITE, parent)
	p.Transparency, p.CastShadow = 1, false
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.LightInfluence, g.Brightness = "Art", Enum.NormalId.Front, 0, 1
	g.SizingMode, g.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, V2(256, 256 * size.Y / size.X)
	g.ZOffset = over or 0
	g.Parent = p
	return p, g
end
local function pic(g: Instance, art: string, color: Color3?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Size, i.Image, i.ImageColor3 = 1, UDim2.fromScale(1, 1), art, color or WHITE
	i.Parent = g
	return i
end
HatchWorld.plane, HatchWorld.pic = plane, pic

-- Мягкий источник частиц из коробки size.
local function drift(e: any, d: Drift, at: CFrame, size: Vector3, parent: Instance): ParticleEmitter
	local box = Make.part(size, e.stage * at, WHITE, parent)
	box.Transparency, box.CastShadow = 1, false
	local p = Make.soft(box, d)
	p.Acceleration = e.stage:VectorToWorldSpace(p.Acceleration)
	return p
end

-- Луч света сверху вниз: мягкие края даёт круглое пятно, вытянутое по длине.
local function shaft(e: any, color: Color3, parent: Instance): any
	local top, foot = Make.anchor(CF(), parent), Make.anchor(CF(), parent)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = top, foot
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture, beam.TextureMode, beam.TextureLength = Art.glow, Enum.TextureMode.Stretch, 1
	beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(color), 0.8, 0
	beam.FaceCamera, beam.Segments = true, 1
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = top
	return { top = top, foot = foot, beam = beam }
end

HatchWorld.drift, HatchWorld.shaft = drift, shaft

-- e: сцена (Hatch), e.stage: её система координат, e.R радиус помоста, e.back: куда смотрит последний кадр.
function HatchWorld.new(e: any, id: string, parent: Instance): any
	local look = LOOK[id]
	local w: any = { e = e, look = look, sky = {}, dome = {}, veil = {}, rays = {}, orbit = {}, comets = {}, clock = 0, light = 0.42, want = 0.42, open = 0, folder = parent, wash = WHITE, washed = 0, washTo = 0 }
	local R = e.R
	local yaw = e.yawTo
	-- Середина картинки там, куда смотрит последний кадр.
	local face = A(0, -yaw, 0)
	for i = 0, PANELS - 1 do
		local k = i - PANELS / 2 + 0.5
		local a = k / PANELS * TAU
		local p, g = plane(V2(2 * SKY * math.tan(math.pi / PANELS) + 0.7, HIGH), parent)
		p.CFrame = e.stage * face * A(0, -a, 0) * CF(0, LOW + HIGH / 2, SKY)
		-- Плита 15 градусов: четверть листа в 60. Третий и четвёртый лист зеркальные, края сходятся.
		local n = (i - 8 + 48) % 16
		local flip = n >= 8
		local m = if flip then 15 - n else n
		local q = pic(g, Art[`{id}_{if m < 4 then 1 else 2}`])
		q.ImageRectOffset, q.ImageRectSize = V2((m % 4 + (if flip then 1 else 0)) * 256, 0), V2(if flip then -256 else 256, 1024)
		w.sky[i + 1] = q
		-- Верх картинки растворяется в небе за ней: края не видно.
		local fade = Instance.new("UIGradient")
		fade.Rotation, fade.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0), NumberSequenceKeypoint.new(1, 0) })
		fade.Parent = q
		-- За плитой цвет неба: выше и ниже картинки дырок нет. Он темнеет вместе с картинкой (paint).
		local back = Make.part(V3(48, TOP + 121, 1), e.stage * face * A(0, -a, 0) * CF(0, (TOP - 121) / 2, SKY + 2), hex(look.top), parent, Enum.Material.Neon)
		back.CastShadow = false
		w.dome[i + 1] = back
	end
	local lid = Make.part(V3(SKY * 2.2, 1, SKY * 2.2), e.stage * CF(0, TOP, 0), hex(look.top), parent, Enum.Material.Neon)
	lid.CastShadow = false
	table.insert(w.dome, lid)
	-- Пол: дымка, как внизу картинки, и свет земли вокруг помоста.
	local p, g = plane(V2(SKY * 2.1, SKY * 2.1), parent)
	p.CFrame = e.stage * CF(0, FLOOR, 0) * A(math.pi / 2, 0, 0)
	w.floor = Instance.new("Frame")
	w.floor.Size, w.floor.BorderSizePixel = UDim2.fromScale(1, 1), 0
	w.floor.Parent = g
	w.ground = pic(w.floor, Art.glow, e.zone.ground)
	-- Лист под землёй закрывает пустоту, если картинка ещё грузится.
	Make.part(V3(SKY * 2.2, 1, SKY * 2.2), e.stage * CF(0, FLOOR - 0.7, 0), hex(look.fog), parent, Enum.Material.Neon).CastShadow = false

	local high = math.max(26, e.tall * 1.5)
	for _, d in look.near do
		local up = d.up or 0
		-- Перед зрителем погоды нет: снежинка или искра у самого объектива закрыла бы морду.
		drift(e, d, face * CF(0, if up < 0 then high * 0.75 else high * 0.4, R * 0.25 + 10), V3(R * 2 + 40, high * (if up < 0 then 0.6 else 0.9), R * 1.5 + 22), parent)
	end
	-- Туман стелется за помостом и зверя не закрывает.
	local back = face
	drift(e, { tex = "smoke", colors = { look.fog, look.fog }, size = R * 0.9, rate = 5, life = 7, speed = 2, side = 0.6 }, back * CF(0, 0.5, R + 14), V3(R * 5, 1, 14), parent)
	-- Камешки и трава мира по краю помоста вместо голого обода.
	local count = 13
	for i = 1, count do
		local a = i / count * TAU + rnd() * 0.25
		local kind = `{id}_bit{i % 2 + 1}`
		local front = math.cos(a + yaw)
		if front < -0.62 then
			continue -- перед камерой пусто: там имя и лапы
		end
		local bush = e:prop(kind, Rig.tall(kind) * (if front < 0 then 0.6 else 0.75 + rnd() * 0.45), CF(math.sin(a) * (R + 0.8 + rnd() * 1.6), FLOOR, math.cos(a) * (R + 0.8 + rnd() * 1.6)) * A(0, rnd() * 6, 0))
		table.insert(e.plants, { p = bush })
	end

	local beams = e.pet.rarity + 2
	local rarity = e.show
	for i = 1, beams do
		local s = shaft(e, hex(look.ray):Lerp(e.rare, if e.pet.rarity >= 3 then 0.45 else 0.15), parent)
		s.at, s.seed = (i - (beams + 1) / 2) / beams * 2, rnd() * 9 -- от -1 слева до 1 справа
		w.rays[i] = s
	end
	-- Сияние цвета редкости поверх нарисованного неба.
	if rarity >= 4 then
		for i, q in w.sky do
			local v = pic(q.Parent, Art.aurora, e.tint)
			v.Size, v.ImageTransparency = UDim2.fromScale(1, 0.5), 1
			table.insert(w.veil, { v = v, i = i })
		end
	end
	-- Искры с хвостами по кругу.
	local ring = ({ 0, 0, 4, 6, 8 })[rarity]
	for i = 1, ring do
		local b = Make.anchor(e.stage * CF(0, -400, 0), parent)
		local color = if e.rainbow then Color3.fromHSV(i / 8, 0.55, 1) else e.tint:Lerp(WHITE, i % 2 * 0.5)
		local glow = HatchWorld.sprite(b, "star", color, 4.5)
		local top, low = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, low.Position = V3(0, 0.45, 0), V3(0, -0.45, 0)
		top.Parent, low.Parent = b, b
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1, trail.Color = top, low, ColorSequence.new(color)
		trail.Transparency, trail.WidthScale = NumberSequence.new(0.1, 1), NumberSequence.new(1, 0)
		trail.Lifetime, trail.LightEmission, trail.LightInfluence, trail.FaceCamera, trail.Enabled = 0.9, 1, 0, true, false
		trail.Parent = b
		w.orbit[i] = { part = b, trail = trail, glow = glow, a = i / ring * TAU }
	end
	-- Кометы на небе.
	for i = 1, if rarity >= 5 then 5 elseif rarity == 4 then 3 else 0 do
		local b = Make.anchor(e.stage * CF(0, -400, 0), parent)
		HatchWorld.sprite(b, "glow", WHITE, 5)
		local top, low = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, low.Position = V3(0, 0.9, 0), V3(0, -0.9, 0)
		top.Parent, low.Parent = b, b
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1, trail.Color = top, low, ColorSequence.new(WHITE, e.tint)
		trail.Transparency, trail.WidthScale = NumberSequence.new(0, 1), NumberSequence.new(1, 0)
		trail.Lifetime, trail.LightEmission, trail.LightInfluence, trail.FaceCamera, trail.Enabled = 0.7, 1, 0, true, false
		trail.Parent = b
		w.comets[i] = { part = b, trail = trail, wait = 0.2 + i * 0.7 }
	end
	HatchWorld.paint(w)
	return w
end

-- Светящееся пятно лицом к камере, размер в studs.
function HatchWorld.sprite(part: BasePart, art: string, color: Color3, size: number): BillboardGui
	local b = Instance.new("BillboardGui")
	b.Name, b.Size, b.LightInfluence, b.Brightness = "Art", UDim2.fromScale(size, size), 0, 1.4
	pic(b, Art[art], color)
	b.Parent = part
	return b
end

function HatchWorld.size(part: BasePart, size: number)
	(part:FindFirstChildOfClass("BillboardGui") :: BillboardGui).Size = UDim2.fromScale(size, size)
end

-- wash: в какой цвет уходит весь мир, washed: насколько.
function HatchWorld.paint(w: any)
	local dim = Color3.new(w.light, w.light, w.light * 0.94 + 0.06)
	if w.washed > 0 then
		dim = dim:Lerp(Color3.new(w.wash.R * w.light, w.wash.G * w.light, w.wash.B * w.light), w.washed)
	end
	for _, q in w.sky do
		q.ImageColor3 = dim
	end
	local top = hex(w.look.top)
	for _, p in w.dome do
		p.Color = Color3.new(top.R * dim.R, top.G * dim.G, top.B * dim.B)
	end
	local fog = hex(w.look.fog)
	-- Помост остаётся своего цвета, поэтому и земля берёт от перекраски почти одну яркость: иначе зелёный луг под фиолетовым небом сереет и помост висит блином.
	local v = math.max(dim.R, dim.G, dim.B)
	dim = Color3.new(v, v, v):Lerp(dim, 0.25)
	w.floor.BackgroundColor3 = Color3.new(fog.R * dim.R, fog.G * dim.G, fog.B * dim.B)
	-- Ближние предметы темнеют вместе с небом; в сцене ступени зверь остаётся виден.
	World.gloom = math.clamp((0.36 - w.light) / 0.3, 0, 1) * (if w.e.up_ then 0.4 else 1)
	local g = w.e.zone.ground
	w.ground.ImageColor3 = Color3.new(g.R * dim.R, g.G * dim.G, g.B * dim.B)
end

-- Имя вышло: вспышка искр, всё небо загорается.
function HatchWorld.reveal(w: any)
	local e = w.e
	local rarity = e.show
	local tint = e.tint:ToHex()
	w.want, w.shown = 1, 0
	local box = CF(0, e.tall * 0.45, 0)
	local size = V3(e.wide * 0.8, e.tall * 0.7, e.long * 0.6)
	local sparks = drift(e, { tex = "star", colors = { "ffffff", tint }, size = 2.2 + rarity * 0.5, rate = 4 + rarity * 5, life = 1.8, speed = 3, up = 1.5, glow = 1 }, box, size * 1.5, w.folder)
	sparks:Emit(14 + rarity * 12)
	local dust = drift(e, { tex = "glow", colors = { "ffffff", tint }, size = 1.2, rate = 3 * rarity, life = 2.4, speed = 16, up = 2, glow = 1 }, box, size * 0.5, w.folder)
	dust:Emit(20 + rarity * 14)
end

function HatchWorld.step(w: any, dt: number)
	local e = w.e
	w.clock += dt
	local t = w.clock
	local was = w.light
	w.light += (w.want - w.light) * (1 - math.exp(-dt * 4))
	local tone = w.washed
	w.washed += (w.washTo - w.washed) * (1 - math.exp(-dt * 5))
	if w.prism then
		w.wash = Color3.fromHSV(t * 0.08 % 1, 0.55, 1)
	end
	if w.prism or math.abs(w.light - was) > 1e-4 or math.abs(w.washed - tone) > 1e-4 then
		HatchWorld.paint(w)
	end
	if w.shown then
		w.shown += dt
		w.open = soft(w.shown / 0.9)
	end
	-- Лучи сверху стоят за зверем веером и чуть качаются.
	local yaw = e.yawTo
	local back = A(0, -yaw, 0)
	local dim = 0.14 + 0.86 * w.open
	for i, r in w.rays do
		local sway = math.sin(t * 0.5 + r.seed) * 0.05
		local x = r.at * (e.unit * 0.85)
		r.top.CFrame = e.stage * back * CF(x * 0.55 + sway * 40, e.tall * 2.4 + 14, e.R + 22)
		r.foot.CFrame = e.stage * back * CF(x * 1.25 - sway * 30, -8, e.R + 14)
		r.beam.Width0, r.beam.Width1 = e.unit * 0.16, e.unit * (0.3 + 0.06 * (i % 3))
		local clear = 1 - dim * (0.34 + 0.16 * math.sin(t * 0.8 + r.seed * 2))
		r.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(1, clear) })
	end
	for _, s in w.veil do
		local fold = 0.5 + 0.5 * math.sin(s.i * 0.9 + t * 0.7)
		local v: ImageLabel = s.v
		v.Position = UDim2.fromScale(0, 0.12 + 0.07 * math.sin(s.i * 0.55 + t * 0.35))
		v.ImageTransparency = 1 - w.open * (0.35 + 0.45 * fold)
		if e.rainbow then
			v.ImageColor3 = Color3.fromHSV((s.i / 9 + t * 0.06) % 1, 0.6, 1)
		end
	end
	for i, o in w.orbit do
		o.trail.Enabled = w.open > 0.05
		o.glow.Enabled = w.open > 0.05
		local a = o.a + t * (if i % 2 == 0 then 1.5 else -1.2)
		local r = math.max(e.wide, e.long) * 0.62 + 2 + math.sin(t * 0.9 + i) * 1.2
		if w.open > 0 then
			o.part.CFrame = e.stage * CF(math.sin(a) * r * w.open, e.tall * (0.5 + 0.38 * math.sin(a * 0.5 + i * 1.7)), math.cos(a) * r * w.open)
		end
	end
	for i, c in w.comets do
		if w.open <= 0 then
			break
		end
		c.wait -= dt
		if c.wait <= 0 then
			-- Новая комета: из верхнего угла наискось за спину зверя.
			c.from = V3((rnd() * 1.6 - 0.2) * e.unit, e.tall * 1.3 + e.unit * (0.35 + rnd() * 0.4), e.R + 60 + i * 6)
			c.go = V3(-1, -0.42 - rnd() * 0.2, 0) * (e.unit * 1.5)
			c.age, c.wait = 0, 1.6 + rnd() * 2.2
			c.trail:Clear()
		end
		if c.age then
			c.age += dt
			c.trail.Enabled = c.age > 0.05 and c.age < 1.1
			c.part.CFrame = e.stage * back * CF(if c.age < 1.1 then c.from + c.go * c.age else V3(0, -400, 0))
		end
	end
end

-- Картинки мира грузятся заранее: частицы сразу, небо под яйца, которые игроку доступны.
function HatchWorld.art(ids: { string }): { Instance }
	local list = {}
	for name, id in Art do
		local world = string.match(name, "^(%a+)_[12]$")
		if not world or table.find(ids, world) then
			local i = Instance.new("ImageLabel")
			i.Image = id
			table.insert(list, i)
		end
	end
	return list
end
function HatchWorld.warm(ids: { string })
	if not Env.test then
		task.spawn(Loading.now, HatchWorld.art(ids), 30)
	end
end

return HatchWorld
