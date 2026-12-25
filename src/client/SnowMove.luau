--!strict
-- Движения для снежков: бросок, пинок, отдача от попадания, отряхивание. Каждое задано ключами по времени и идёт по плавной кривой
-- поверх анимаций персонажа: ноги бегущего не трогаются, корень тоже.
local Double = require(script.Parent.Double)

local Move = {}
type Keys = { { number } } -- время, x, y, z
type Clip = { time: number, legs: { [string]: Keys }?, body: { [string]: Keys } }
local sin, exp, min, max = math.sin, math.exp, math.min, math.max

-- Кривая через ключи: скорость на них не рвётся, на концах движение начинается и кончается с нуля.
local function at(keys: Keys, t: number, k: number): number
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][k]
	elseif t >= keys[n][1] then
		return keys[n][k]
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local span = b[1] - a[1]
	local function slope(j: number): number
		return if j == 1 or j == n then 0 else (keys[j + 1][k] - keys[j - 1][k]) / (keys[j + 1][1] - keys[j - 1][1])
	end
	local u = (t - a[1]) / span
	local u2, u3 = u * u, u * u * u
	return a[k] * (2 * u3 - 3 * u2 + 1) + slope(i) * span * (u3 - 2 * u2 + u) + b[k] * (3 * u2 - 2 * u3) + slope(i + 1) * span * (u3 - u2)
end
Move.at = at

-- x вперёд и вверх, y влево, z наружу у правой руки.
local TOSS: Clip = {
	time = 0.66,
	body = {
		RightShoulder = { { 0, 0, 0, 0 }, { 0.09, 0.7, 0, 0.75 }, { 0.19, 2.6, 0, 0.5 }, { 0.25, 2.15, 0, 0.2 }, { 0.33, 1.0, 0, -0.25 }, { 0.45, 0.35, 0, -0.18 }, { 0.66, 0, 0, 0 } },
		RightElbow = { { 0, 0, 0, 0 }, { 0.09, 1.45, 0, 0 }, { 0.19, 1.75, 0, 0 }, { 0.25, 0.55, 0, 0 }, { 0.33, 0.15, 0, 0 }, { 0.45, 0.4, 0, 0 }, { 0.66, 0, 0, 0 } },
		LeftShoulder = { { 0, 0, 0, 0 }, { 0.12, 1.0, 0, -0.35 }, { 0.2, 1.35, 0, -0.3 }, { 0.27, 0.35, 0, -0.35 }, { 0.36, -0.5, 0, -0.3 }, { 0.48, -0.25, 0, -0.15 }, { 0.66, 0, 0, 0 } },
		LeftElbow = { { 0, 0, 0, 0 }, { 0.15, 0.5, 0, 0 }, { 0.3, 1.1, 0, 0 }, { 0.45, 0.6, 0, 0 }, { 0.66, 0, 0, 0 } },
		Waist = { { 0, 0, 0, 0 }, { 0.09, 0.05, -0.3, 0 }, { 0.18, 0.16, -0.58, 0 }, { 0.26, -0.18, 0.2, 0 }, { 0.35, -0.34, 0.46, 0 }, { 0.48, -0.14, 0.2, 0 }, { 0.66, 0, 0, 0 } },
		Neck = { { 0, 0, 0, 0 }, { 0.09, 0, 0.26, 0 }, { 0.18, -0.08, 0.5, 0 }, { 0.26, 0.12, -0.16, 0 }, { 0.35, 0.24, -0.36, 0 }, { 0.48, 0.1, -0.15, 0 }, { 0.66, 0, 0, 0 } },
	},
	legs = {
		LeftHip = { { 0, 0, 0, 0 }, { 0.14, 0.42, 0, 0 }, { 0.26, 0.5, 0, 0 }, { 0.42, 0.36, 0, 0 }, { 0.66, 0, 0, 0 } },
		LeftKnee = { { 0, 0, 0, 0 }, { 0.12, -0.6, 0, 0 }, { 0.26, -0.5, 0, 0 }, { 0.42, -0.36, 0, 0 }, { 0.66, 0, 0, 0 } },
		RightHip = { { 0, 0, 0, 0 }, { 0.2, -0.2, 0, 0 }, { 0.32, -0.42, 0, 0 }, { 0.46, -0.2, 0, 0 }, { 0.66, 0, 0, 0 } },
		RightKnee = { { 0, 0, 0, 0 }, { 0.2, -0.2, 0, 0 }, { 0.34, -0.5, 0, 0 }, { 0.48, -0.35, 0, 0 }, { 0.66, 0, 0, 0 } },
		RightAnkle = { { 0, 0, 0, 0 }, { 0.32, -0.5, 0, 0 }, { 0.48, -0.2, 0, 0 }, { 0.66, 0, 0, 0 } },
	},
}
local KICK: Clip = {
	time = 0.62,
	body = {
		RightShoulder = { { 0, 0, 0, 0 }, { 0.09, 0.85, 0, 0.3 }, { 0.18, -0.45, 0, 0.4 }, { 0.27, -0.9, 0, 0.45 }, { 0.42, -0.3, 0, 0.2 }, { 0.62, 0, 0, 0 } },
		LeftShoulder = { { 0, 0, 0, 0 }, { 0.09, -0.55, 0, -0.35 }, { 0.18, 0.8, 0, -0.5 }, { 0.27, 1.25, 0, -0.45 }, { 0.42, 0.5, 0, -0.2 }, { 0.62, 0, 0, 0 } },
		RightElbow = { { 0, 0, 0, 0 }, { 0.1, 0.9, 0, 0 }, { 0.27, 0.5, 0, 0 }, { 0.62, 0, 0, 0 } },
		LeftElbow = { { 0, 0, 0, 0 }, { 0.1, 0.5, 0, 0 }, { 0.27, 0.8, 0, 0 }, { 0.62, 0, 0, 0 } },
		Waist = { { 0, 0, 0, 0 }, { 0.09, -0.16, -0.25, 0 }, { 0.18, 0.08, 0.2, 0 }, { 0.27, 0.26, 0.34, 0 }, { 0.42, 0.08, 0.12, 0 }, { 0.62, 0, 0, 0 } },
		Neck = { { 0, 0, 0, 0 }, { 0.09, 0.05, 0.22, 0 }, { 0.18, -0.12, -0.16, 0 }, { 0.27, -0.24, -0.28, 0 }, { 0.42, -0.06, -0.1, 0 }, { 0.62, 0, 0, 0 } },
		RightHip = { { 0, 0, 0, 0 }, { 0.09, -0.8, 0, 0 }, { 0.17, 0.95, 0, 0 }, { 0.25, 1.5, 0, 0 }, { 0.4, 0.7, 0, 0 }, { 0.62, 0, 0, 0 } },
		RightKnee = { { 0, 0, 0, 0 }, { 0.09, -1.5, 0, 0 }, { 0.17, -0.45, 0, 0 }, { 0.25, -0.05, 0, 0 }, { 0.4, -0.7, 0, 0 }, { 0.62, 0, 0, 0 } },
		RightAnkle = { { 0, 0, 0, 0 }, { 0.09, -0.4, 0, 0 }, { 0.17, 0.25, 0, 0 }, { 0.4, 0.1, 0, 0 }, { 0.62, 0, 0, 0 } },
		LeftHip = { { 0, 0, 0, 0 }, { 0.12, 0.16, 0, 0 }, { 0.25, -0.14, 0, 0 }, { 0.62, 0, 0, 0 } },
		LeftKnee = { { 0, 0, 0, 0 }, { 0.12, -0.3, 0, 0 }, { 0.25, -0.12, 0, 0 }, { 0.62, 0, 0, 0 } },
	},
}
local CLIPS: { [string]: Clip } = { toss = TOSS, kick = KICK }
local ARMS = { "RightShoulder", "LeftShoulder" }

export type Act = { d: Double.Double, kind: string, t: number, way: Vector3?, still: number }
local acts: { [Model]: Act } = {}

-- way: откуда прилетело, в осях мира. Нужен только отдаче.
function Move.play(char: Model?, kind: string, way: Vector3?)
	local d = if char then Double.of(char) else nil
	if char and d then
		acts[char] = { d = d, kind = kind, t = 0, way = way, still = 1 }
	end
end
function Move.time(char: Model?, kind: string): number?
	local a = if char then acts[char] else nil
	return if a and a.kind == kind then a.t else nil
end

-- Ставит позу дублёра d в момент t. still: насколько он стоит на месте, 0 у бегущего.
function Move.pose(d: Double.Double, kind: string, t: number, still: number, way: Vector3?): boolean
	local clip = CLIPS[kind]
	if clip then
		if t >= clip.time then
			return false
		end
		local w = min(1, t / 0.07, (clip.time - t) / 0.16)
		w = w * w * (3 - 2 * w)
		for name, keys in clip.body do
			Double.mix(d, name, at(keys, t, 2), at(keys, t, 3), at(keys, t, 4), w)
		end
		for name, keys in clip.legs or {} do
			Double.mix(d, name, at(keys, t, 2), at(keys, t, 3), at(keys, t, 4), w * still)
		end
		-- Насколько укоротилась более длинная из согнутых ног, настолько ниже таз.
		local tall = 0
		for _, side in if clip.legs then { "Left", "Right" } else {} do
			local legs = clip.legs :: { [string]: Keys }
			local hip = at(legs[side .. "Hip"], t, 2)
			tall = max(tall, (math.cos(hip) + math.cos(hip + at(legs[side .. "Knee"], t, 2))) / 2)
		end
		Double.sink(d, if clip.legs then (1 - tall) * d.leg * w * still else 0)
		return true
	elseif kind == "hit" then
		-- Толчок: корпус уходит от удара, голова отстаёт, потом всё качается обратно и затихает.
		if t >= 0.6 then
			return false
		end
		local push = d.root.CFrame:VectorToObjectSpace(way or Vector3.zAxis)
		local w = min(1, t / 0.04, (0.6 - t) / 0.2)
		local body, head = 0.62 * exp(-6 * t) * sin(13 * t), 0.7 * exp(-6 * t) * sin(13 * max(0, t - 0.035))
		Double.mix(d, "Waist", push.Z * body, 0, -push.X * body, w * 0.85)
		Double.mix(d, "Neck", push.Z * (head - body), 0, -push.X * (head - body), w * 0.85)
		for i, name in ARMS do
			local out = 1.15 * exp(-5 * t) * sin(min(math.pi, 9 * t))
			Double.mix(d, name, 0.5 * out, 0, (3 - i * 2) * out, w * min(1, out * 2))
		end
		return true
	elseif kind == "shiver" then
		-- Стряхивает снег, как собака: корпус туда-сюда, голова в противоход, руки разлетаются.
		if t >= 0.75 then
			return false
		end
		local fade = min(1, t / 0.08, (0.75 - t) / 0.4)
		local turn = sin(t * 36) * fade
		Double.mix(d, "Waist", -0.12 * fade, 0.42 * turn, 0, min(1, fade * 1.5))
		Double.mix(d, "Neck", -0.1 * fade, -0.62 * sin(t * 36 - 0.7) * fade, 0, min(1, fade * 1.5))
		for i, name in ARMS do
			local dir = 3 - i * 2
			Double.mix(d, name, 0.35 * fade, 0, dir * (0.75 + 0.3 * sin(t * 36 - 1.1) * dir) * fade, min(1, fade * 1.5))
		end
		return true
	end
	return false
end

-- Каждый шаг после анимаций персонажей (RunService.Stepped).
function Move.step(dt: number)
	for char, a in acts do
		a.t += dt
		local root = a.d.root
		if not root.Parent then
			acts[char] = nil
			continue
		end
		local want = if (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude < 3 then 1 else 0
		a.still += (want - a.still) * (1 - exp(-dt * 14))
		if not Move.pose(a.d, a.kind, a.t, a.still, a.way) then
			acts[char] = nil
		end
	end
end

-- Где ладонь: из неё вылетает снежок.
function Move.hand(char: Model, side: string?): Vector3?
	local hand = (char:FindFirstChild((side or "Right") .. "Hand") or char:FindFirstChild((side or "Right") .. " Arm")) :: BasePart?
	return if hand then hand.CFrame * Vector3.new(0, -hand.Size.Y * 0.6, 0) else nil
end

return Move
