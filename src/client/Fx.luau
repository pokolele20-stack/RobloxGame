--!strict
-- Эффекты в мире: всплески, осколки, ауры редких питомцев, тряска камеры.
local Debris = game:GetService("Debris")
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Alive = require(script.Parent.Alive)
local Aura = require(script.Parent.Aura)

local Fx = {}
Alive.fx = Fx
local shake = 0

function Fx.shake(power: number)
	shake = math.max(shake, power)
end

function Fx.shakeOffset(dt: number): CFrame
	shake *= math.exp(-dt * 5)
	if shake < 0.02 then
		return CFrame.identity
	end
	-- Плавный шум: случайное число каждый кадр выглядело как рывки.
	local t = os.clock() * 11
	local function r(row: number): number
		return math.noise(t, row * 7.3) * 2 * shake
	end
	return CFrame.new(r(1) * 0.7, r(2) * 0.7, 0) * CFrame.Angles(r(3) * 0.012, r(4) * 0.012, r(5) * 0.02)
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

-- Удар: крошка здешнего мира и облако. Целый предмет на свои куски разбирает TrackView.smash.
function Fx.smash(at: CFrame, forward: Vector3)
	Alive.chips(at, forward, 14)
	Fx.puff(at)
end

function Fx.puff(at: CFrame)
	Fx.burst(at * CFrame.new(0, 3, 0), 14, { color = Color3.new(1, 1, 1), size = 4, life = 0.6, speed = 26, smoke = true })
end

function Fx.update(dt: number)
	Alive.update(dt)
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
		light.Color, light.Range, light.Brightness, light.Shadows = c, rig.height * 1.6, 0.3, false -- при 1,4 лампа заливала самого зверя и пол одним цветом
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

-- Свечение ступени: ореол за спиной, кольцо у лап и свои частицы. Размеры в ростах зверя.
local GROUND, BACK = true, -2.5
local TIER: { [string]: { any } } = {
	mythic = {
		{ tex = "glow", colors = { "C24DFF" }, size = 1.7, rate = 2, life = 1.6, speed = 0, glow = 1, lock = true, z = BACK, alpha = 0.5, grow = 0.9 },
		{ tex = "ring", colors = { "FF8CF0", "C24DFF" }, size = 1.3, rate = 1, life = 1.8, speed = 0, glow = 1, lock = true, flat = GROUND, alpha = 0.2, grow = 1.5 },
		{ tex = "star", colors = { "FFFFFF", "FF8CF0", "C24DFF" }, size = 0.24, rate = 12, life = 1.6, speed = 0.12, up = 0.3, glow = 1, spin = 40 },
	},
	apocalyptic = {
		{ tex = "glow", colors = { "FF3B1F", "FF7A2E" }, size = 1.8, rate = 2, life = 1.5, speed = 0, glow = 1, lock = true, z = BACK, alpha = 0.6, grow = 0.9 },
		{ tex = "ring", colors = { "FFB347", "FF3B1F" }, size = 1.4, rate = 1.2, life = 1.6, speed = 0, glow = 1, lock = true, flat = GROUND, alpha = 0.1, grow = 1.6 },
		{ tex = "ember", colors = { "FFF0A0", "FF6A1F", "C81F10" }, size = 0.11, rate = 26, life = 1.7, speed = 0.3, up = 0.9, glow = 1, spin = 200 },
		{ tex = "smoke", colors = { "2A1016", "1A0A10" }, size = 0.55, rate = 3, life = 2, speed = 0.15, up = 0.5, z = BACK, alpha = 0.6, grow = 1.3 },
	},
	celestial = {
		{ tex = "glow", colors = { "FFF0A8", "5CC8FF" }, size = 1.9, rate = 2, life = 1.8, speed = 0, glow = 0.8, lock = true, z = BACK, alpha = 0.72, grow = 0.9 },
		{ tex = "ring", colors = { "FFF0A8", "5CC8FF" }, size = 1.5, rate = 1, life = 2, speed = 0, glow = 1, lock = true, flat = GROUND, alpha = 0.1, grow = 1.4 },
		{ tex = "star", colors = { "FFFFFF", "FFF0A8", "5CC8FF" }, size = 0.32, rate = 12, life = 1.8, speed = 0.15, up = 0.1, glow = 1 },
		{ tex = "petal", colors = { "FFFFFF", "FFF6D0" }, size = 0.12, rate = 7, life = 2.4, speed = 0.2, up = -0.35, glow = 0.6, spin = 90 },
	},
	eternal = {
		{ tex = "glow", colors = { "FF6B8A", "FFE06B", "6BFFB0", "6BC8FF", "D08CFF" }, size = 2.2, rate = 3, life = 2, speed = 0, glow = 0.7, lock = true, z = BACK, alpha = 0.78, grow = 1 },
		{ tex = "ring", colors = { "FF8CC8", "FFE06B", "6BE8FF" }, size = 1.7, rate = 2, life = 1.8, speed = 0, glow = 1, lock = true, flat = GROUND, alpha = 0, grow = 1.6 },
		{ tex = "star", colors = { "FFFFFF", "FFB0E0", "A0F0FF" }, size = 0.3, rate = 14, life = 1.8, speed = 0.2, up = 0.2, glow = 1, spin = 30 },
		{ tex = "shard", colors = { "FF8CC8", "FFE06B", "6BE8FF" }, size = 0.13, rate = 14, life = 1.8, speed = 0.35, up = 0.5, glow = 0.8, spin = 120 },
	},
}
function Fx.tier(rig: Rig.Rig, id: string)
	local body = rig:part("Body")
	if not body then
		return
	end
	local kind = Aura.PICK[id]
	if kind then
		Aura.new(rig, id, kind)
		return
	end
	local h = rig.height
	local foot = Instance.new("Attachment")
	-- Земля под лапами в мерках тела: верно и для нового зверя, и для того, который уже бежит.
	local skin, rest = rig.skin or body, rig.rest or CFrame.new(0, body.Size.Y / 2, 0)
	foot.Position = body.CFrame:PointToObjectSpace(skin.CFrame * rest:PointToObjectSpace(Vector3.new(0, 0.25, 0)))
	foot.Parent = body
	for _, row in TIER[id] do
		local d = table.clone(row)
		d.size *= h
		d.speed *= h
		d.up, d.side = (d.up or 0) * h, 0
		if d.z then
			d.z *= h * 0.2
		end
		Make.soft(if d.flat then foot else body, d)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex(TIER[id][1].colors[1]), h * 1.8, 0.35, false
	light.Parent = body
end

return Fx
