--!strict
-- Короткие помощники для деталей и частиц.
local Make = {}

function Make.part(size: Vector3, at: CFrame, color: Color3, parent: Instance, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame, p.Color = size, at, color
	p.Parent = parent
	return p
end

-- Острый скол: лёд, стекло, искры, языки огня. Кубики в осколках смотрятся конструктором.
function Make.shard(size: Vector3, at: CFrame, color: Color3, parent: Instance, neon: boolean?): BasePart
	local p: any = Instance.new("CornerWedgePart")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Size, p.CFrame, p.Color = size, at, color
	p.Parent = parent
	return p
end

function Make.wedge(size: Vector3, at: CFrame, color: Color3, parent: Instance): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size, p.CFrame, p.Color = size, at, color
	p.Parent = parent
	return p
end

-- Невидимая деталь — носитель частиц и света.
function Make.anchor(at: CFrame, parent: Instance): Part
	local p = Make.part(Vector3.one, at, Color3.new(1, 1, 1), parent)
	p.Transparency = 1
	p.CastShadow = false
	return p
end

export type Burst = { color: Color3, color2: Color3?, size: number, life: number, speed: number, spread: number?, rate: number?, smoke: boolean?, glow: number?, tex: string?, gravity: number?, drag: number? }
function Make.emitter(parent: Instance, o: Burst): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = if o.tex then o.tex elseif o.smoke then "rbxasset://textures/particles/smoke_main.dds" else "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(o.color, o.color2 or o.color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size), NumberSequenceKeypoint.new(1, if o.smoke then o.size * 2 else 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if o.smoke then 0.35 else 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(o.life * 0.6, o.life)
	e.Speed = NumberRange.new(o.speed * 0.5, o.speed)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Rate = o.rate or 0
	e.Enabled = (o.rate or 0) > 0
	e.LightEmission = o.glow or (if o.smoke then 0.1 else 0.8)
	e.Acceleration = Vector3.new(0, -(o.gravity or 0), 0)
	e.Drag = o.drag or 0
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Parent = parent
	return e
end

return Make
