--!strict
-- Короткие помощники для деталей и частиц.
local Art = require(script.Parent.Art)
local Solids = require(script.Parent.Solids)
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

-- Невидимые опоры крупной вещи по её форме (Solids). at: точка модели, k: во сколько раз она увеличена.
function Make.support(id: string, at: CFrame, k: number, parent: Instance)
	for _, s in Solids[id] or {} do
		local round = s[5] == nil
		local place = at * CFrame.new(Vector3.new(s[1], s[4] / 2, s[2]) * k) * (if round then CFrame.Angles(0, 0, math.pi / 2) else CFrame.Angles(0, math.rad(s[6] or 0), 0))
		local p = Make.part((if round then Vector3.new(s[4], s[3], s[3]) else Vector3.new(s[3], s[4], s[5])) * k, place, Color3.new(1, 1, 1), parent, nil, if round then Enum.PartType.Cylinder else nil)
		p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
	end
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
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency, p.CastShadow = 1, false -- до входа в мир: иначе деталь на миг попадала в отрисовку
	p.Size, p.CFrame = Vector3.one, at
	p.Parent = parent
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

-- Мягкие частицы: картинки свои (Art), появляются и гаснут плавно. up и side: снос, spin: вращение.
-- lock: летит вместе с деталью, flat: лежит на земле, z: ближе или дальше от камеры, alpha: прозрачность в середине жизни.
export type Soft = { tex: string, colors: { string }, size: number, rate: number, life: number, speed: number, up: number?, side: number?, glow: number?, spin: number?, lock: boolean?, flat: boolean?, z: number?, alpha: number?, grow: number?, jet: number? } -- jet: струёй вперёд, разброс в градусах
function Make.soft(parent: Instance, d: Soft): ParticleEmitter
	local keys = {}
	for i, c in d.colors do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #d.colors - 1), Color3.fromHex(c))
	end
	local p = Instance.new("ParticleEmitter")
	p.Texture = Art[d.tex]
	p.Color = ColorSequence.new(if #keys > 1 then keys else { keys[1], ColorSequenceKeypoint.new(1, keys[1].Value) })
	local clear = d.alpha or (if d.tex == "smoke" then 0.55 else 0.05)
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, d.size * 0.4), NumberSequenceKeypoint.new(0.25, d.size, if d.lock then 0 else d.size * 0.35), NumberSequenceKeypoint.new(1, d.size * (d.grow or 0.5)) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, clear), NumberSequenceKeypoint.new(0.75, math.min(1, clear + 0.1)), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime = NumberRange.new(d.life * 0.6, d.life)
	p.Speed, p.SpreadAngle = NumberRange.new(if d.flat then 0.02 else 0, if d.flat then 0.02 else d.speed), if d.flat then Vector2.zero else Vector2.new(180, 180)
	p.Acceleration = Vector3.new((d.side or 0) * 0.5, (d.up or 0) * 0.6, 0)
	p.Drag, p.Rate = 0.3, d.rate
	p.LightEmission, p.LightInfluence = d.glow or 0, 0
	local spin = d.spin or 0
	p.Rotation, p.RotSpeed = NumberRange.new(if spin > 0 then -180 else 0, if spin > 0 then 180 else 0), NumberRange.new(-spin, spin)
	p.LockedToPart, p.ZOffset = d.lock == true, d.z or 0
	if d.jet then
		p.EmissionDirection, p.Speed, p.SpreadAngle = Enum.NormalId.Front, NumberRange.new(d.speed * 0.75, d.speed), Vector2.new(d.jet, d.jet)
	end
	if d.flat then
		p.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	end
	p.Parent = parent
	return p
end

return Make
