--!strict
-- Общее для сцен въезда: плавности, разовые события, свечение хранителя, частые всплески.
local Fx = require(script.Parent.Parent.Fx)
local clamp = math.clamp

local Stage = {}

function Stage.ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local ease = Stage.ease
-- Поднялось от a к b, держится, опустилось от c к d.
function Stage.hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
-- Кадр, в котором время прошло a.
function Stage.now(t: number, was: number, a: number): boolean
	return was < a and t >= a
end

-- Светящиеся части хранителя, кроме глаз: глазами моргает сам Beast. dim: 1 погашены, 0 горят.
function Stage.dim(c: any, dim: number)
	if not c.rig then -- сцену убрали раньше, чем в неё вошёл хранитель
		return
	end
	if not c.glow then
		c.glow = {}
		for _, p in c.rig.model:GetDescendants() do
			if p:IsA("BasePart") and string.find(p.Name, "Glow") and not table.find(c.rig.anim.b.eyes, p) then
				table.insert(c.glow, p)
			end
		end
	end
	if c.dim ~= dim then
		c.dim = dim
		for _, p in c.glow do
			p.Transparency = dim
		end
	end
end

-- Струйка: раз в every секунд, пока t между a и b.
function Stage.drip(t: number, was: number, a: number, b: number, every: number): boolean
	return t >= a and t < b and math.floor((t - a) / every) ~= math.floor((math.max(was, a - 1e-3) - a) / every)
end

function Stage.spark(at: Vector3, count: number, color: Color3, size: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = color, color2 = Color3.new(1, 1, 1), size = size, life = 0.7, speed = speed, spread = 180, gravity = 10 })
end

-- Предмет растёт и сплющивается от своего начала координат. Свой размер ему вернёт запас, когда выдаст снова.
function Stage.grow(prop: any, x: number, y: number, z: number)
	if not prop.full then
		prop.full = {}
		for _, node in prop.nodes do
			for i, rel in node.rel do
				table.insert(prop.full, { node, i, rel, node.parts[i].Size })
			end
		end
	end
	local k = Vector3.new(math.max(x, 0.01), math.max(y, 0.01), math.max(z, 0.01))
	for _, f in prop.full do
		f[1].rel[f[2]] = CFrame.new(f[3].Position * k) * f[3].Rotation
		f[1].parts[f[2]].Size = f[4] * k
	end
end
Stage.AWAY = CFrame.new(0, -500, 0)

return Stage
