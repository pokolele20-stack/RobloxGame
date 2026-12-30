--!strict
-- Вещь с характером: куст, снежный щенок, кактус. Поворачивается к зверю, прыгает, сжимается, наклоняется, ездит по снегу и на звере.
local Bits = require(script.Parent.Bits)
local Kit = require(script.Parent.Kit)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, max, min, exp, sin, cos, clamp = math.pi, math.max, math.min, math.exp, math.sin, math.cos, math.clamp
local ease = Kit.ease
local hill = Kit.hill
local G = 60
local Doll = {}

export type Life = {
	from: number,
	turn: number?, -- повернулся к зверю
	away: number?, -- и обратно
	hits: { { any } }?, -- { секунда, сила, куда? }: закачался
	hops: { { number } }?, -- { толчок, высота, оборотов? }
	squash: ((number) -> number)?, -- сжат: 0 обычный, 0.3 плоский, минус значит вытянулся
	grow: ((number) -> number)?, -- раздулся весь
	slide: ((number) -> (Vector3, number))?, -- сдвиг по снегу (оси сцены) и поворот
	lean: ((number) -> (Vector3, number))?, -- куда и насколько наклонён
	hold: ((number, CFrame) -> CFrame?)?, -- не на снегу: где его ступни (оси сцены)
	voice: string?, -- чем шуршит, когда поворачивается и приземляется
	arms: ((number) -> (CFrame, CFrame))?, -- кактусу: правая и левая рука
}
-- Живая. Возвращает, где сейчас её точка (оси вещи -> сцена) и рама тела (оси вещи).
function Doll.new(k: any, b: any, o: Life): ((number, Vector3) -> Vector3, (number) -> CFrame)
	local away = (k:at(0, 0, 0) * V3(1, 0, 1)).Unit
	local d = k.thing:VectorToObjectSpace(-away)
	local face = math.atan2(-d.X, -d.Z)
	local back = o.away or k.long - 0.8
	local function frame(t: number): (CFrame, number, number)
		local v, y, flat, yaw = Vector3.zero, 0, 0, 0
		for _, q in o.hits or {} do
			local u = t - q[1]
			if u > 0 and u < 3 then
				v += (q[3] or away) * (0.16 * q[2] * exp(-3.4 * u) * sin(13 * u))
				flat += 0.07 * q[2] * exp(-4 * u) * sin(17 * u)
			end
		end
		for _, q in o.hops or {} do
			local long = math.sqrt(8 * q[2] / G)
			local u = (t - q[1]) / long
			if u > 0 and u < 1 then
				y += 4 * q[2] * u * (1 - u)
				flat -= 0.12 * sin(pi * u)
				yaw += 2 * pi * (q[3] or 0) * u
			end
			flat += 0.2 * hill(t, q[1] - 0.14, q[1] - 0.04, q[1] - 0.02, q[1] + 0.05) -- присел
			local s = t - q[1] - long
			if s > 0 and s < 1 then
				flat += 0.24 * exp(-7 * s) * cos(17 * s) -- плюх
			end
		end
		if o.lean then
			local w, f = o.lean(t)
			v += w * f
		end
		if o.squash then
			flat += o.squash(t)
		end
		if o.turn then
			yaw += face * (ease((t - o.turn) / 0.3) - ease((t - back) / 0.4))
			y += 0.7 * sin(pi * clamp((t - o.turn) / 0.3, 0, 1)) + 0.7 * sin(pi * clamp((t - back) / 0.4, 0, 1))
		end
		local at = CF(0, y, 0)
		if o.slide then
			local p, turn = o.slide(t)
			at = CF(k.thing:VectorToObjectSpace(p)) * at
			yaw += turn
		end
		local far = v.Magnitude
		at *= (if far < 0.0005 then CFrame.identity else Bits.tilt(k, v.Unit, min(far, 0.8), 1.4)) * A(0, yaw, 0)
		if o.hold then
			local w = o.hold(t, k.thing * at)
			if w then
				at = k.thing:ToObjectSpace(w)
			end
		end
		return at, clamp(flat, -0.35, 0.55), if o.grow then o.grow(t) else 1
	end
	local function size(flat: number, grow: number): Vector3
		return V3(1 + 0.55 * flat, 1 - flat, 1 + 0.55 * flat) * grow
	end
	k:toy("Body", function(t: number): (CFrame, Vector3?)
		if t < o.from then
			return CFrame.identity, nil
		end
		local at, flat, grow = frame(t)
		return at, size(flat, grow)
	end)
	if o.arms then
		local arms = o.arms
		for i = 1, 2 do
			k:toy("Arm" .. i, function(t: number): (CFrame, Vector3?)
				if t < o.from then
					return CFrame.identity, nil
				end
				local one, two = arms(t)
				return if i == 1 then one else two, nil
			end)
		end
	end
	local voice = o.voice or "leaves"
	for _, q in o.hops or {} do
		local land = q[1] + math.sqrt(8 * q[2] / G)
		k:cue(q[1], "gust", 0.25)
		k:cue(land, voice, 0.5 + 0.1 * q[2])
		b:burst(land, k:at(0, 0, 0) + V3(0, 0.3, 0), 6, "snow", { spread = 120 })
	end
	k:cue(o.from, "gust", 0.2) -- ожила: шорох слышен раньше, чем она двинулась
	for _, q in o.hits or {} do
		k:cue(q[1] - 0.2, "gust", 0.2)
	end
	if o.turn then
		k:cue(o.turn, voice, 0.7)
		k:cue(o.turn, "gust", 0.25)
		k:cue(back, "gust", 0.2)
	end
	return function(t: number, p: Vector3): Vector3
		if t < o.from then
			return k.thing * p
		end
		local at, flat, grow = frame(t)
		return k.thing * (at * (p * size(flat, grow)))
	end, function(t: number): CFrame
		if t < o.from then
			return CFrame.identity
		end
		return (frame(t))
	end
end
return Doll
