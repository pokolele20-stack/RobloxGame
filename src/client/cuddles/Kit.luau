--!strict
-- Общее для сцен поглаживания: снег, шаг и прыжок четвероногого, шея одним списком, уши парой. Характер и движения у каждого вида свои.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Fx = require(script.Parent.Parent.Fx)
local Puppet = require(script.Parent.Parent.Puppet)

local Kit = {}
local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, ease = math.sin, math.cos, math.pi, Cuddle.ease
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
		table.insert(keys, { t0 + 0.64 * d + late, "Body", p.X * s, p.Y - 0.6, p.Z, pitch = -0.2 })
		table.insert(keys, { t1 + late, "s", x, z, yaw })
	end
end
-- Идёт по дорожке { секунда, x, z, поворот }: у каждой лапы своё время, ставит её туда, где тело будет через треть шага. shift: порядок лап.
local GAIT: { [string]: number } = { LegFL = 0, LegBR = 0.12, LegFR = 0.5, LegBL = 0.62 }
function Kit.walk(legs: Legs, path: { any }, t0: number, t1: number, beat: number, lift: number?, gait: { [string]: number }?)
	for name, shift in gait or GAIT do
		local keys = legs[name]
		local t = t0 + beat * (0.42 + shift)
		repeat
			local last = t >= t1
			t = math.min(t, t1 + 0.1 * shift)
			local k = keys[#keys]
			local x, z, yaw = Puppet.at(path, if last then t1 else t + 0.3 * beat)
			table.insert(keys, { t - 0.42 * beat, "s", k[3], k[4], k[5] })
			table.insert(keys, { t, "s", x, z, yaw, lift = lift or 0.6 })
			t += beat
		until last
	end
end
-- Галоп: задние толкают парой, передние ловят парой, потом все четыре в воздухе. Стопа стоит ровно там, над чем в середине касания проедет тело.
local GALLOP: { [string]: number } = { LegBL = 0, LegBR = 0.1, LegFL = 0.42, LegFR = 0.54 }
local DOWN = 0.27 -- какую долю шага лапа на снегу
function Kit.gallop(legs: Legs, path: { any }, t0: number, t1: number, beat: number, lift: number)
	for name, shift in GALLOP do
		local keys = legs[name]
		local t = t0 + shift * beat
		while t < t1 do
			local x, z, yaw = Puppet.at(path, t + 0.5 * DOWN * beat)
			table.insert(keys, { t, "s", x, z, yaw, lift = lift })
			table.insert(keys, { t + DOWN * beat, "s", x, z, yaw })
			t += beat
		end
	end
end
-- Тело на галопе: подлёт, когда лапы собраны, нос вверх на толчке, вниз на ловле, спина гнётся следом. w: насколько он сейчас в галопе.
function Kit.bound(v: any, t: number, t0: number, beat: number, w: number, k: number)
	local p = 2 * math.pi * ((t - t0) / beat)
	v.body += V3(0, 0.42 * k * w * math.cos(p - 5.8), 0)
	v.turn += V3(0.1 * k * w * math.cos(p - 1.4), 0, 0)
	v.add("Chest", -0.16 * k * w * math.cos(p - 0.7), 0, 0)
	v.add("Neck", -0.05 * k * w * math.cos(p - 1.6), 0, 0)
	v.add("Head", 0.1 * k * w * math.cos(p - 1.1), 0, 0)
end
-- Тело по той же дорожке. back: где корень по z в studs, low: высота.
function Kit.trail(body: { any }, turn: { any }, path: { any }, t0: number, t1: number, back: number, low: (t: number) -> number)
	local n = math.ceil((t1 - t0) / 0.12)
	for i = 0, n do
		local t = t0 + (t1 - t0) * i / n
		local x, z, yaw = Puppet.at(path, t)
		table.insert(body, { t, x + math.sin(yaw) * back, low(t), z + (math.cos(yaw) - 1) * back })
		table.insert(turn, { t, 0, yaw, 0 })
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
-- Гость уже на месте, а зверь ещё поворачивается: достаёт угощение и играет им в руках. how: откуда каждая рука его достаёт (в мерках ключей R и L),
-- bob и hz: как качает в руках, sway: как переминается сам. К началу сцены всё сходит на нет.
function Kit.wait(c: any, v: any, u: number, how: any)
	local own, way = c.own, c.way.man
	own.wait = own.wait or c.left
	local w = ease(u / 0.2) * ease(c.left / 0.25)
	local time = math.min(0.45, own.wait - 0.1)
	local out = if time > 0.2 then 1 - ease(u / time) else 0
	local frame = c.base.Rotation * CFrame.Angles(0, v.man.turn.Y, 0)
	for s = -1, 1, 2 do
		local side = if s < 0 then "L" else "R"
		local k, from = way[side][1], how[side]
		local move = V3(0, w * how.bob * sin(u * how.hz * 2 * pi + 0.5 * s), -0.4 * w * how.bob * cos(u * how.hz * 2 * pi + 0.5 * s))
		if from then
			move += (from - V3(k[3], k[4], k[5])) * out
		end
		v.hands[side] = frame:VectorToWorldSpace(V3(move.X * s, move.Y, move.Z))
	end
	local lean = w * how.sway * sin(u * 5.2)
	v.man.at += V3(-1.1 * lean, -0.05 * w * (1 - cos(u * 10.4)), 0)
	v.man.turn += V3(0, 0.6 * lean, 0.5 * lean)
	v.man.chest += V3(0.06 * w * sin(u * how.hz * 2 * pi), -0.9 * lean - 0.35 * out, -0.4 * lean)
	v.man.nod += V3(0, 0, 0.9 * lean)
end

return Kit
