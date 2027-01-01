--!strict
-- Свет, небо, туман и погода. Каждая зона плавно перекрашивает мир.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))

local Art = require(script.Parent.Art)
local Make = require(script.Parent.Make)
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)

export type Look = { clock: number, sky: Color3, fog: Color3, density: number, dark: number? } -- dark: 0 день, 1 ночь
local World = { indoors = false, gloom = 0, hush = 0, stage = nil :: Look? } -- indoors: сцена вылупления, ровный дневной свет без дымки, gloom: насколько в ней темно, 0..1; hush: насколько погас свет под открытым небом, stage: свет сцены тренировки
local atmosphere: any, color: any, bloom: any, blur: any
local cur = { clock = 13, sky = Color3.fromHex("8FD3FF"), fog = Color3.fromHex("CFEBFF"), haze = 0.6, density = 0.26 }
local want = table.clone(cur)
local event = false
local weather = "clear"
local cloud: BasePart
local flakes: { [string]: ParticleEmitter } = {}
local ribbons: { BasePart } = {}

local function get(class: string, name: string): any
	local found = Lighting:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Lighting
	return found
end

function World.init()
	atmosphere = get("Atmosphere", "Air")
	color = get("ColorCorrectionEffect", "Grade")
	bloom = get("BloomEffect", "Glow")
	blur = get("BlurEffect", "Blur")
	local sky = get("Sky", "Sky")
	sky.StarCount = 5000
	sky.SunAngularSize = 14
	color.Saturation = 0.12
	color.Contrast = 0.05
	-- Светится только неон. Порог ниже 1,5 размывал снег по всему экрану.
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.3, 18, 1.8
	blur.Size = 0
	-- Облако частиц летит вместе с камерой.
	cloud = Make.part(Vector3.new(170, 1, 170), CFrame.identity, Color3.new(), Rig.root)
	cloud.Transparency = 1
	flakes.snow = Make.emitter(cloud, { color = Color3.new(1, 1, 1), size = 1.3, life = 1.6, speed = 46, spread = 12, rate = 170 })
	flakes.gold = Make.emitter(cloud, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FFFBD6"), size = 1.1, life = 2.2, speed = 30, spread = 6, rate = 70, glow = 1 })
	for _, e in flakes do
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Enabled = false
	end
end

-- Занавес сияния: цепь плит далеко над горами, спереди и сзади. Плита сама не видна, на ней складки света: снизу зелёные, выше уходят в бирюзу и сирень.
-- У соседних плит на общем крае один цвет и одна сила, поэтому стыков нет, а к концам цепи свет сходит на нет.
local LINKS, LINK, HIGH = 14, 118, 330
local function aurora()
	for side = 1, 2 do
		local hue, force = {}, {}
		for j = 1, LINKS + 1 do
			hue[j] = 0.4 + 0.07 * math.sin(j * 0.9 + side * 2)
			force[j] = math.clamp(math.min(j - 1, LINKS + 1 - j) / 3, 0, 1) * (0.72 + 0.28 * math.sin(j * 1.7 + side))
		end
		for i = 1, LINKS do
			local part = Make.part(Vector3.new(LINK, HIGH, 0.1), CFrame.identity, Color3.new(1, 1, 1), Rig.root)
			part.Transparency, part.CastShadow = 1, false
			local g = Instance.new("SurfaceGui")
			g.Name, g.Face, g.LightInfluence, g.Brightness, g.MaxDistance = "Art", Enum.NormalId.Front, 0, 1.5, 4000
			g.SizingMode, g.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(128, 256)
			for layer, shift in { 0.34, 0 } do
				local image = Instance.new("ImageLabel")
				image.BackgroundTransparency, image.Image, image.ImageTransparency = 1, Art.aurora, if layer == 1 then 0.45 else 0
				-- Сиреневый слой выше и на весь рост, зелёный ниже и ярче. Картинка по ширине склеивается: плите достаётся половина.
				image.Position, image.Size = UDim2.fromScale(0, if layer == 1 then 0 else 0.38), UDim2.fromScale(1, if layer == 1 then 0.94 else 0.62)
				image.ImageRectOffset, image.ImageRectSize = Vector2.new(((i + layer) % 2) * 128, 0), Vector2.new(128, 256)
				local tint = Instance.new("UIGradient")
				tint.Color = ColorSequence.new(Color3.fromHSV(hue[i] + shift, 0.62, 1), Color3.fromHSV(hue[i + 1] + shift, 0.62, 1))
				tint.Transparency = NumberSequence.new(1 - force[i], 1 - force[i + 1])
				tint.Parent = image
				image.Parent = g
			end
			g.Parent = part
			ribbons[(side - 1) * LINKS + i] = part
		end
	end
end
-- Каждая плита продолжает прежнюю, поворот бежит по цепи волной: занавес колышется и собирается в складки.
local function wave(eye: Vector3)
	local t = os.clock()
	for side = 1, 2 do
		local spots = { Vector3.zero }
		local sum = Vector3.zero
		for i = 1, LINKS do
			local a = (i - (LINKS + 1) / 2) * LINK / 820 + 0.5 * math.sin(i * 0.62 - t * 0.21 + side) + 0.24 * math.sin(i * 1.37 + t * 0.33)
			spots[i + 1] = spots[i] + Vector3.new(math.cos(a), 0, math.sin(a)) * LINK
			sum += spots[i + 1]
		end
		local turn = CFrame.new(eye) * CFrame.Angles(0, (side - 1) * math.pi, 0) * CFrame.new(0, 130 + HIGH / 2, -820)
		local mid = sum / LINKS
		for i = 1, LINKS do
			local a, b = spots[i] - mid, spots[i + 1] - mid
			ribbons[(side - 1) * LINKS + i].CFrame = turn * CFrame.fromMatrix((a + b) / 2, (a - b).Unit, Vector3.yAxis)
		end
	end
end

-- Погода трассы: метель, золотой дождь, полная луна, сияние, парад планет.
function World.weather(id: string)
	weather = id
	flakes.snow.Enabled = id == "blizzard"
	flakes.gold.Enabled = id == "goldrain" or id == "parade"
	local lit = id == "aurora" or id == "parade"
	if lit and #ribbons == 0 then
		aurora()
	end
	for _, part in ribbons do
		(part :: any).Art.Enabled = lit
	end
end

function World.sky(): string
	return weather
end

function World.zone(index: number)
	local z = Zones.list[index]
	want = { clock = z.clock, sky = z.sky, fog = z.fog, haze = 0.6, density = if z.clock > 18.5 or z.clock < 5 then 0.2 else 0.27 }
end

-- Во время события йети небо краснеет.
function World.setEvent(on: boolean)
	event = on
end

function World.blur(size: number)
	blur.Size = size
end

-- Свет, который стоит сейчас: сцена тренировки начинается с него.
function World.now(): Look
	return { clock = cur.clock, sky = cur.sky, fog = cur.fog, density = cur.density }
end

function World.update(dt: number)
	local k = 1 - math.exp(-dt * 1.6)
	-- Полная луна, сияние и парад планет приносят ночь.
	local target = if weather == "fullmoon" or weather == "aurora" or weather == "parade" then 22 else want.clock
	-- Кратчайший путь по циферблату.
	local diff = (target - cur.clock + 12) % 24 - 12
	cur.clock = (cur.clock + diff * k) % 24
	cur.sky = cur.sky:Lerp(if event then Color3.fromHex("FF6A5C") else want.sky, k)
	cur.fog = cur.fog:Lerp(if event then Color3.fromHex("FFB49A") else want.fog, k)
	cur.density += (want.density - cur.density) * k
	local at = if World.stage then Vector3.zero else Env.camera().CFrame.Position -- погода лагеря в сцену не летит
	cloud.CFrame = CFrame.new(at + Vector3.new(0, 42, -30))
	if weather == "aurora" or weather == "parade" then
		wave(at)
	end
	local look: Look = World.stage or World.now()
	Lighting.ClockTime = look.clock
	atmosphere.Color = look.fog
	atmosphere.Decay = look.sky
	atmosphere.Density = look.density
	atmosphere.Haze = want.haze
	atmosphere.Offset = 0.05
	atmosphere.Glare = 0
	local dark = look.dark or (if look.clock > 18.5 or look.clock < 5 then 1 else 0)
	Lighting.Ambient = Color3.fromHex("9498A6"):Lerp(look.sky, 0.25 + dark * 0.35)
	Lighting.OutdoorAmbient = Color3.fromHex("A3A8B8"):Lerp(look.fog, 0.3)
	-- Замер по снимку игры: при 2,6 освещённая сторона выходила в 3,3 раза ярче своего цвета, и белое сливалось. Днём нужно около 1,3.
	Lighting.Brightness = 1.05 + dark * 1.1
	bloom.Intensity = 0.3
	if World.hush > 0 then -- свет гаснет на несколько мгновений (въезд к грибам)
		local g, night = World.hush, Color3.fromHex("0B1020")
		Lighting.Brightness *= 1 - 0.92 * g
		Lighting.Ambient, Lighting.OutdoorAmbient = Lighting.Ambient:Lerp(night, g), Lighting.OutdoorAmbient:Lerp(night, g)
		atmosphere.Color, atmosphere.Decay = look.fog:Lerp(night, 0.9 * g), look.sky:Lerp(night, 0.9 * g)
	end
	if World.indoors then
		local g = World.gloom
		Lighting.ClockTime, Lighting.Brightness, atmosphere.Density = 13, 1.05 * (1 - 0.92 * g), 0
		bloom.Intensity = 0.1 -- светящийся круг стоит сразу за зверем
		local dark = Color3.fromHex("20222E")
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("9498A6"):Lerp(dark, g), Color3.fromHex("A3A8B8"):Lerp(dark, g)
	end
end

return World
