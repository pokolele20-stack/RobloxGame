--!strict
-- Лента ветра: широкая, прозрачная, с мягкими краями, гнётся по любой кривой. Сложена из нескольких Beam встык, у соседей общая касательная, поэтому излома нет.
-- Рисунок breeze (tools/ui/fx.py) это пряди воздуха вдоль ленты, края и концы тают.
local Art = require(script.Parent.Art)

local Breeze = {}
export type Ribbon = { part: BasePart, at: { Attachment }, beams: { Beam }, shown: boolean, run: number }

function Breeze.new(parent: Instance, links: number, from: Color3, to: Color3): Ribbon
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = "Breeze", true, false, false, false
	part.Transparency, part.Size, part.CFrame, part.CastShadow = 1, Vector3.one, CFrame.identity, false
	local at, beams = {}, {}
	for i = 1, links + 1 do
		at[i] = Instance.new("Attachment")
		at[i].Parent = part
	end
	for i = 1, links do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = at[i], at[i + 1]
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = Art.breeze, Enum.TextureMode.Stretch, 1, 0
		b.Color = ColorSequence.new(from:Lerp(to, (i - 1) / links), from:Lerp(to, i / links))
		b.FaceCamera, b.Segments, b.LightInfluence, b.LightEmission, b.Enabled = true, 10, 0, 0.25, false
		b.Parent = part
		beams[i] = b
	end
	part.Parent = parent
	return { part = part, at = at, beams = beams, shown = false, run = 0 }
end

function Breeze.hide(r: Ribbon)
	if r.shown then
		r.shown = false
		for _, b in r.beams do
			b.Enabled = false
		end
	end
end

-- path(q): кривая от 0 до 1. Видна часть от a до b, концы сходят на нет. wide(q): ширина, alpha: плотность посередине.
function Breeze.set(r: Ribbon, path: (number) -> Vector3, a: number, b: number, wide: (number) -> number, alpha: number)
	if b - a < 0.02 or alpha < 0.01 then
		Breeze.hide(r)
		return
	end
	local links = #r.beams
	local step = (b - a) / links
	local seen, width = {}, {}
	local reach = {}
	for i, at in r.at do
		local u = (i - 1) / links
		local q = a + (b - a) * u
		local e = step * 0.1
		local slope = (path(q + e) - path(q - e)) / (2 * e)
		local side = slope:Cross(Vector3.yAxis)
		side = if side.Magnitude > 1e-3 then side.Unit else Vector3.zAxis
		local along = slope.Unit
		at.CFrame = CFrame.fromMatrix(path(q), along, along:Cross(side).Unit)
		reach[i] = slope.Magnitude * step / 3
		local fade = math.clamp(u / 0.3, 0, 1) * math.clamp((1 - u) / 0.4, 0, 1)
		seen[i] = 1 - alpha * fade * (2 - fade)
		width[i] = wide(q) * (0.35 + 0.65 * fade)
	end
	for i, beam in r.beams do
		beam.CurveSize0, beam.CurveSize1 = reach[i], reach[i + 1]
		beam.Width0, beam.Width1 = width[i], width[i + 1]
		beam.Transparency = NumberSequence.new(seen[i], seen[i + 1])
		beam.Enabled = true
	end
	r.shown = true
end

return Breeze
