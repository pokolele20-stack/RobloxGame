--!strict
-- Эффекты в мире: всплески, осколки, ауры редких питомцев, тряска камеры.
local Debris = game:GetService("Debris")
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)

local Fx = {}
local shake = 0
local shards: { { part: BasePart, v: Vector3, spin: Vector3, die: number } } = {}

function Fx.shake(power: number)
	shake = math.max(shake, power)
end

function Fx.shakeOffset(dt: number): CFrame
	shake *= math.exp(-dt * 5)
	if shake < 0.02 then
		return CFrame.identity
	end
	local r = function()
		return (math.random() - 0.5) * 2 * shake
	end
	return CFrame.new(r() * 0.7, r() * 0.7, 0) * CFrame.Angles(r() * 0.012, r() * 0.012, r() * 0.02)
end

function Fx.burst(at: CFrame, count: number, o: Make.Burst)
	local a = Make.anchor(at, Rig.root)
	local e = Make.emitter(a, o)
	e:Emit(count)
	Debris:AddItem(a, o.life + 0.3)
end

function Fx.coin(at: CFrame)
	Fx.burst(at, 7, { color = Color3.fromHex("FFD93D"), color2 = Color3.fromHex("FFFFFF"), size = 1.5, life = 0.45, speed = 16 })
end

-- Разлёт кусков препятствия.
function Fx.smash(at: CFrame, color: Color3, forward: Vector3)
	for _ = 1, 12 do
		local s = 1.2 + math.random() * 2.4
		local part = Make.part(Vector3.new(s, s, s), at * CFrame.new((math.random() - 0.5) * 7, math.random() * 6, (math.random() - 0.5) * 5), color:Lerp(Color3.new(1, 1, 1), math.random() * 0.4), Rig.root)
		part.CastShadow = false
		table.insert(shards, {
			part = part, die = os.clock() + 1.1,
			v = forward * (0.5 + math.random() * 0.8) + Vector3.new((math.random() - 0.5) * 70, 30 + math.random() * 50, 0),
			spin = Vector3.new(math.random() * 12, math.random() * 12, 0),
		})
	end
	Fx.burst(at * CFrame.new(0, 3, 0), 14, { color = Color3.new(1, 1, 1), size = 4, life = 0.6, speed = 26, smoke = true })
end

function Fx.update(dt: number)
	local now = os.clock()
	for i = #shards, 1, -1 do
		local s = shards[i]
		if now > s.die then
			s.part:Destroy()
			table.remove(shards, i)
		else
			s.v -= Vector3.new(0, 150 * dt, 0)
			s.part.CFrame = (s.part.CFrame + s.v * dt) * CFrame.Angles(s.spin.X * dt, s.spin.Y * dt, 0)
		end
	end
end

local AURA = {
	gold = { "FFE27A", "FFB81F" }, rainbow = { "FF5CE1", "5CF0FF" }, ice = { "DFFBFF", "7FE3FF" },
}

-- Сияние вокруг редких питомцев. glow — цвет из палитры вида.
function Fx.aura(rig: Rig.Rig, rarity: number, mutation: string, glow: string?)
	local body = rig:part("Body")
	if not body then
		return
	end
	local pair = AURA[mutation]
	if pair then
		Make.emitter(body, { color = Color3.fromHex(pair[1]), color2 = Color3.fromHex(pair[2]), size = 0.16 * rig.height, life = 1, speed = 2, rate = 12 })
	end
	if rarity >= 4 then
		local c = Color3.fromHex(glow or "FFD93D")
		Make.emitter(body, { color = c, color2 = Color3.new(1, 1, 1), size = 0.12 * rig.height, life = 1.3, speed = 5, rate = 16 })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = c, rig.height * 1.6, 1.4, false
		light.Parent = body
		-- Лента за хвостом или спиной.
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, body.Size.Y * 0.4, 0), Vector3.new(0, -body.Size.Y * 0.4, 0)
		a0.Parent, a1.Parent = body, body
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(c, Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.Lifetime = 0.45
		trail.LightEmission = 0.7
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = body
	end
end

return Fx
