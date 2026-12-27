--!strict
-- По чему каюр едет после прыжка (Bail). Краски и борозда общие с колеёй саней (Soil, Trace), здесь только то, чего у саней нет:
-- bits: чем сверкнёт удар о землю, pull: как быстро падают комья, threads: за телом тянутся нити.
local Debris = game:GetService("Debris")
local Fx = require(script.Parent.Fx)
local Art = require(script.Parent.Art)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Common = require(script.Parent.Soil)

local Soil = {}
local hex = Color3.fromHex

type Bits = { tex: string, a: string, b: string, size: number, life: number, fall: number, glow: number }
export type Soil = { bits: Bits?, pull: number?, threads: Color3? }

Soil.list = {
	{},
	{ bits = { tex = "leaf", a = "FFC53D", b = "E8702A", size = 1.1, life = 1, fall = 22, glow = 0 } },
	{ bits = { tex = "shard", a = "FFFFFF", b = "8FF4FF", size = 0.8, life = 0.7, fall = 60, glow = 0.7 } },
	{ pull = 70 },
	{ bits = { tex = "sprinkle", a = "FFFFFF", b = "7CE0FF", size = 0.7, life = 0.8, fall = 60, glow = 0 }, pull = 60, threads = hex("FF6DB8") },
	{ bits = { tex = "ember", a = "FFE07A", b = "FF5A1F", size = 0.6, life = 0.9, fall = -14, glow = 1 } },
	{ bits = { tex = "glow", a = "C8FFF0", b = "36F2C0", size = 0.8, life = 1.3, fall = -9, glow = 0.9 }, pull = 55 },
	{ bits = { tex = "star", a = "FFFFFF", b = "FF9CF3", size = 0.7, life = 1.4, fall = -3, glow = 0.9 }, pull = 14 },
} :: { Soil }

local function burst(at: CFrame, count: number, size: number, speed: number, spread: number, zone: number)
	local s = Soil.list[zone]
	local a = Make.anchor(at, Rig.root)
	local e = Make.emitter(a, { color = Color3.new(1, 1, 1), size = size, life = 0.5, speed = speed, spread = spread, smoke = true, gravity = if s.pull and s.pull < 30 then 4 else 40 })
	Common.paint(e, zone, size)
	e:Emit(count)
	Debris:AddItem(a, 0.8)
	local b = s.bits
	if b and count > 3 then
		Fx.burst(at, math.ceil(count * 0.6), { tex = Art[b.tex], color = hex(b.a), color2 = hex(b.b), size = b.size, life = b.life, speed = speed * 1.1, spread = math.max(spread, 26), gravity = b.fall, glow = b.glow, drag = 1.5 })
	end
end
-- Струя вдоль way.
function Soil.spray(zone: number, at: Vector3, count: number, size: number, speed: number, spread: number, way: Vector3)
	burst(CFrame.new(at, at + way) * CFrame.Angles(-math.pi / 2, 0, 0), count, size, speed, spread, zone)
end
-- Облачко во все стороны.
function Soil.puff(zone: number, at: Vector3, big: number)
	burst(CFrame.new(at), 8 + math.floor(6 * big), 1.5 * big, 12 + 8 * big, 180, zone)
end

return Soil
