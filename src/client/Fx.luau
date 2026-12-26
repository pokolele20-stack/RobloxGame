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
function Fx.aura(rig: Rig.Rig, rarity: number, mutation: string, glow: string?): Trail?
	local body = rig:part("Body")
	if not body then
		return nil
	end
	local pair = AURA[mutation]
	if pair then
		Make.emitter(body, { color = Color3.fromHex(pair[1]), color2 = Color3.fromHex(pair[2]), size = 0.16 * rig.height, life = 1, speed = 2, rate = 12 }).LockedToPart = true
	end
	if rarity >= 4 then
		local c = Color3.fromHex(glow or "FFD93D")
		Make.emitter(body, { color = c, color2 = Color3.new(1, 1, 1), size = 0.12 * rig.height, life = 1.3, speed = 5, rate = 16 }).LockedToPart = true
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
		return trail
	end
	return nil
end

-- Лента на бегу не длиннее зверя: сидящему в санях она закрывала полэкрана. Искры летят вместе со зверем по той же причине.
function Fx.short(trail: Trail, long: number, v: number)
	local life = math.clamp(long / math.max(v, 1), 0.02, 0.45)
	if math.abs(trail.Lifetime / life - 1) > 0.1 then
		trail.Lifetime = life
	end
end

-- Сияние ступени: своё у каждой, живёт в Aura.
function Fx.tier(rig: Rig.Rig, id: string)
	Aura.new(rig, id)
end

return Fx
