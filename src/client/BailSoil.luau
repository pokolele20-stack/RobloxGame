--!strict
-- По чему каюр едет после прыжка (Bail): у каждого мира свои комки, дно борозды, пыль и то, что летит вместе с ней.
local Fx = require(script.Parent.Fx)
local Art = require(script.Parent.Art)

local Soil = {}
local V3 = Vector3.new
local hex = Color3.fromHex

-- lump: комки, floor: дно борозды (glow: светится), dust: пыль, bits: чем сыплет, pull: как быстро падают комки, threads: за телом тянутся нити.
type Bits = { tex: string, a: string, b: string, size: number, life: number, fall: number, glow: number }
export type Soil = { lump: Color3?, floor: Color3, glow: boolean?, dust: Color3, shade: Color3, bits: Bits?, pull: number?, threads: Color3? }

Soil.list = {
	{ floor = hex("6E9FDA"), dust = hex("FFFFFF"), shade = hex("D7E6F7") },
	{ lump = hex("57B94A"), floor = hex("8A5A34"), dust = hex("C9A06B"), shade = hex("8A6A45"), bits = { tex = "leaf", a = "FFC53D", b = "E8702A", size = 1.1, life = 1, fall = 22, glow = 0 } },
	{ lump = hex("B49BFF"), floor = hex("6A48DC"), dust = hex("E9DEFF"), shade = hex("B9A2FF"), bits = { tex = "shard", a = "FFFFFF", b = "8FF4FF", size = 0.8, life = 0.7, fall = 60, glow = 0.7 } },
	{ lump = hex("F6C468"), floor = hex("CF8A35"), dust = hex("FFE3A6"), shade = hex("E9B35E"), pull = 70 },
	{ lump = hex("FF9FD2"), floor = hex("E558A6"), dust = hex("FFE3F2"), shade = hex("FFB4DB"), bits = { tex = "sprinkle", a = "FFFFFF", b = "7CE0FF", size = 0.7, life = 0.8, fall = 60, glow = 0 }, pull = 60, threads = hex("FF6DB8") },
	{ lump = hex("6B5557"), floor = hex("FF7A2A"), glow = true, dust = hex("8D7B7B"), shade = hex("4A3A3D"), bits = { tex = "ember", a = "FFE07A", b = "FF5A1F", size = 0.6, life = 0.9, fall = -14, glow = 1 } },
	{ lump = hex("4FB3A5"), floor = hex("2BE0B4"), glow = true, dust = hex("8FF5DC"), shade = hex("3F9C93"), bits = { tex = "glow", a = "C8FFF0", b = "36F2C0", size = 0.8, life = 1.3, fall = -9, glow = 0.9 }, pull = 55 },
	{ lump = hex("8C86E6"), floor = hex("2A2670"), dust = hex("B9B2FF"), shade = hex("6A5FCB"), bits = { tex = "star", a = "FFFFFF", b = "FF9CF3", size = 0.7, life = 1.4, fall = -3, glow = 0.9 }, pull = 14 },
} :: { Soil }

local function burst(at: CFrame, count: number, size: number, speed: number, spread: number, s: Soil)
	Fx.burst(at, count, { color = s.dust, color2 = s.shade, size = size, life = 0.5, speed = speed, spread = spread, smoke = true, gravity = if s.pull and s.pull < 30 then 4 else 40 })
	local b = s.bits
	if b and count > 3 then
		Fx.burst(at, math.ceil(count * 0.6), { tex = Art[b.tex], color = hex(b.a), color2 = hex(b.b), size = b.size, life = b.life, speed = speed * 1.1, spread = math.max(spread, 26), gravity = b.fall, glow = b.glow, drag = 1.5 })
	end
end
-- Струя вдоль way.
function Soil.spray(s: Soil, at: Vector3, count: number, size: number, speed: number, spread: number, way: Vector3)
	burst(CFrame.new(at, at + way) * CFrame.Angles(-math.pi / 2, 0, 0), count, size, speed, spread, s)
end
-- Облачко во все стороны.
function Soil.puff(s: Soil, at: Vector3, big: number)
	burst(CFrame.new(at), 8 + math.floor(6 * big), 1.5 * big, 12 + 8 * big, 180, s)
end

return Soil
