--!strict
-- Общее для сцен поглаживания: снег, шаг и прыжок четвероногого, шея одним списком, уши парой. Характер и движения у каждого вида свои.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)

local Kit = {}
local V3, CF = Vector3.new, CFrame.new
export type Legs = { [string]: { Cuddle.Key } }
type Bones = { [string]: { Cuddle.Key } }

function Kit.snow(c: Cuddle.Scene, x: number, z: number, count: number, size: number, speed: number)
	Fx.burst(c.base * CF(x, 0.4, z), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("E3F0FF"), size = size, life = 0.75, speed = speed, smoke = true, gravity = 17, spread = 75 })
end
-- Струя из точки на звере: пар, чих, снег из-под носа.
function Kit.puff(c: Cuddle.Scene, bone: string, from: Vector3, to: Vector3, count: number, size: number, speed: number, spread: number?)
	local at = Cuddle.on(c, bone, from)
	Fx.burst(CFrame.lookAt(at, (c.base * CF(to)).Position) * CFrame.Angles(-math.pi / 2, 0, 0), count, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DDEBFF"), size = size, life = 0.55, speed = speed, smoke = true, gravity = 4, spread = spread or 26 })
end
function Kit.legs(hold: number?): Legs
	local out: Legs = {}
	for _, name in { "LegFL", "LegFR", "LegBL", "LegBR" } do
		out[name] = { { 0, "s", 0, 0, 0, hold = hold } }
	end
	return out
end
-- Стоит до этой секунды там же.
function Kit.stand(legs: Legs, t: number)
	for _, keys in legs do
		local k = keys[#keys]
		table.insert(keys, { t, "s", k[3], k[4], k[5] })
	end
end
function Kit.step(legs: Legs, t: number, x: number, z: number, yaw: number, lift: number?)
	for name, late in { LegFL = 0, LegBR = 0.05, LegFR = 0.2, LegBL = 0.25 } :: { [string]: number } do
		table.insert(legs[name], { t + late, "s", x, z, yaw, lift = lift or 0.6 })
	end
end
-- Прыжок: отрыв, лапы под телом (front, back: где лапа в мерках модели, для правой), приземление.
function Kit.leap(legs: Legs, t0: number, t1: number, x: number, z: number, yaw: number, front: Vector3, back: Vector3)
	for name, keys in legs do
		local s, fore = if string.sub(name, -1) == "L" then -1 else 1, string.sub(name, 4, 4) == "F"
		local late = (if s > 0 then 0.02 else 0) + (if fore then 0 else 0.04)
		local k, p, d = keys[#keys], if fore then front else back, t1 - t0
		table.insert(keys, { t0 + late, "s", k[3], k[4], k[5] })
		table.insert(keys, { t0 + 0.4 * d + late, "Body", p.X * s, p.Y, p.Z, pitch = -0.6 })
		table.insert(keys, { t0 + 0.74 * d + late, "Body", p.X * s, p.Y - 0.5, p.Z, pitch = -0.2 })
		table.insert(keys, { t1 + late, "s", x, z, yaw })
	end
end
-- Кости друг за другом: { секунда, поза { по одному числу на кость }, добавка последней кости }, каждая следующая отстаёт.
function Kit.chain(names: { string }, late: number, list: { any }): Bones
	local out: Bones = {}
	for i, name in names do
		local keys: { Cuddle.Key } = {}
		for _, k in list do
			local more: Vector3 = if k[3] and i == #names then k[3] else Vector3.zero
			table.insert(keys, { if k[1] > 0 then k[1] + late * (i - 1) else 0, k[2][i] + more.X, more.Y, more.Z, snap = k.snap } :: any)
		end
		out[name] = keys
	end
	return out
end
-- Уши: { секунда, наклон, наружу, вверх, отставание правого }.
function Kit.ears(bones: Bones, left: string, right: string, list: { any })
	local l: { Cuddle.Key }, r: { Cuddle.Key } = {}, {}
	for _, k in list do
		table.insert(l, { k[1], k[2], -k[3], -k[4] })
		table.insert(r, { if k[1] > 0 then k[1] + (k[5] or 0.04) else 0, k[2], k[3], k[4] })
	end
	bones[left], bones[right] = l, r
end
return Kit
