--!strict
-- Свет, небо и туман. Каждая зона плавно перекрашивает мир.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))

local World = {}
local atmosphere: any, color: any, bloom: any, blur: any
local cur = { clock = 13, sky = Color3.fromHex("8FD3FF"), fog = Color3.fromHex("CFEBFF"), haze = 1.2, density = 0.26 }
local want = table.clone(cur)
local event = false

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
	color.Saturation = 0.16
	color.Contrast = 0.07
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.55, 28, 1.25
	blur.Size = 0
end

function World.zone(index: number)
	local z = Zones.list[index]
	want = { clock = z.clock, sky = z.sky, fog = z.fog, haze = 1.4, density = if z.clock > 18.5 or z.clock < 5 then 0.2 else 0.27 }
end

-- Во время события йети небо краснеет.
function World.setEvent(on: boolean)
	event = on
end

function World.blur(size: number)
	blur.Size = size
end

function World.update(dt: number)
	local k = 1 - math.exp(-dt * 1.6)
	local target = want.clock
	-- Кратчайший путь по циферблату.
	local diff = (target - cur.clock + 12) % 24 - 12
	cur.clock = (cur.clock + diff * k) % 24
	cur.sky = cur.sky:Lerp(if event then Color3.fromHex("FF6A5C") else want.sky, k)
	cur.fog = cur.fog:Lerp(if event then Color3.fromHex("FFB49A") else want.fog, k)
	cur.density += (want.density - cur.density) * k
	Lighting.ClockTime = cur.clock
	atmosphere.Color = cur.fog
	atmosphere.Decay = cur.sky
	atmosphere.Density = cur.density
	atmosphere.Haze = want.haze
	atmosphere.Offset = 0.15
	atmosphere.Glare = 0.2
	local dark = if cur.clock > 18.5 or cur.clock < 5 then 1 else 0
	Lighting.Ambient = Color3.fromHex("8A8FA8"):Lerp(cur.sky, 0.35 + dark * 0.25)
	Lighting.OutdoorAmbient = Color3.fromHex("9EA6BE"):Lerp(cur.fog, 0.35)
	Lighting.Brightness = 2.6
end

return World
