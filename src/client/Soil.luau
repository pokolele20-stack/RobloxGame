--!strict
-- Пыль из-под полозьев и лап из того же, что дорога мира: снег, хвоя с землёй, лиловая крошка, песок, пудра, пепел, взвесь, звёздная пыль.
-- Держится низко и просвечивает: свежая колея за полозом должна читаться с места игрока.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))
local Art = require(script.Parent.Art)

local hex = Color3.fromHex
-- a и b: цвет в начале и в конце жизни, clear: прозрачность, bit: картинка крошки из-под лап вместо пыли, spark: первые мгновения пепел ещё тлеет.
type Kind = { a: Color3, b: Color3, clear: number, bit: string?, spark: Color3? }
local KIND: { Kind } = {
	{ a = hex("FFFFFF"), b = hex("FFFFFF"), clear = 0.5 },
	{ a = hex("7A5A3C"), b = hex("5E8A45"), clear = 0.55, bit = "leaf" },
	{ a = hex("B79CF2"), b = hex("8F6BFF"), clear = 0.6, bit = "shard" },
	{ a = hex("F0C070"), b = hex("FFE0A0"), clear = 0.5 },
	{ a = hex("FF9CD0"), b = hex("FFC4E6"), clear = 0.5 },
	{ a = hex("3A2A2C"), b = hex("221A1E"), clear = 0.55, spark = hex("FF7A2A") },
	{ a = hex("7FBF86"), b = hex("4E8C86"), clear = 0.62 },
	{ a = hex("4A3F86"), b = hex("2A2C66"), clear = 0.55 },
}
local Soil = {}

function Soil.zone(d: number): number
	return Zones.indexAt(d)
end
function Soil.color(d: number): Color3
	return KIND[Zones.indexAt(d)].a
end
-- Перекрашивает источник. size: сколько в начале, к концу жизни вдвое больше. crumb: из-под лап, летит крошкой.
function Soil.paint(e: ParticleEmitter, zone: number, size: number, crumb: boolean?)
	local k = KIND[zone]
	local bit = crumb and k.bit
	e.Color = if k.spark
		then ColorSequence.new({ ColorSequenceKeypoint.new(0, k.spark), ColorSequenceKeypoint.new(0.16, k.a), ColorSequenceKeypoint.new(1, k.b) })
		else ColorSequence.new(k.a, k.b)
	e.Texture = if bit then Art[bit] else "rbxasset://textures/particles/smoke_main.dds"
	e.Size = if bit then NumberSequence.new(size * 0.45, size * 0.2) else NumberSequence.new(size, size * 2)
	e.Transparency = NumberSequence.new(if bit then 0.05 else k.clear, 1)
	e.LightEmission = 0
end

return Soil
