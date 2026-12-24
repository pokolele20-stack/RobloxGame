--!strict
-- Анимации питомцев и йети. Состояние -> углы узлов, переход между состояниями сглажен.
-- Бег: у каждого вида своя походка. Хвосты, уши и крылья живут отдельно от ног.
local Rig = require(script.Parent.Rig)
local Beast = require(script.Parent.Beast)

export type Mood = "idle" | "run" | "panic" | "air" | "joy" | "sleep" | "trip" | "grab" | "roar" | "pin"
type Pose = { [string]: { number } }

local Animator = {}

local sin, cos, abs, max = math.sin, math.cos, math.abs, math.max
local TAILS = { "TailA", "TailB", "TailC", "TailD", "TailE", "TailF", "TailG", "TailH", "TailI" }

-- Вид походки по модели.
local GAIT: { [string]: string } = {
	bunny = "hop", axolotl = "waddle", capybara = "waddle", penguin = "biped", yeti = "biped",
	bear = "lumber", mammoth = "lumber", dragon = "lumber",
}

local function legs(pose: Pose, fl: number, fr: number, bl: number, br: number)
	pose.LegFL, pose.LegFR, pose.LegBL, pose.LegBR = { fl }, { fr }, { bl }, { br }
end

-- Возвращает позу и смещение корпуса: подъём в долях роста, наклон, крен.
local function compute(rig: Rig.Rig, mood: Mood, t: number, phase: number, seed: number, mode: number): (Pose, number, number, number)
	local pose: Pose = {}
	local lift, pitch, roll = 0, 0, 0
	local gait = GAIT[rig.id] or "gallop"
	local s, c = sin(phase), cos(phase)
	local swayT = t * 1.7 + seed

	if mood == "run" or mood == "panic" then
		local k = if mood == "panic" then 1.18 else 1
		if gait == "hop" then
			local up = abs(sin(phase * 0.5))
			lift = up * 0.34
			pitch = cos(phase * 0.5) * (if sin(phase * 0.5) > 0 then 1 else -1) * 0.22
			local swing = cos(phase * 0.5) * (if sin(phase * 0.5) > 0 then 1 else -1)
			legs(pose, 0.7 * swing, 0.7 * swing, -0.9 * swing, -0.9 * swing)
			pose.EarL, pose.EarR = { -0.5 - up * 0.5, 0, 0.1 }, { -0.5 - up * 0.5, 0, -0.1 }
		elseif gait == "biped" then
			lift = abs(s) * 0.07
			roll = s * 0.13
			pitch = -0.1
			pose.LegFL, pose.LegFR = { s * 1.0 * k }, { -s * 1.0 * k }
			pose.LegBL, pose.LegBR = { s * 1.0 * k }, { -s * 1.0 * k }
			pose.ArmL, pose.ArmR = { -s * 0.9, 0, -0.25 }, { s * 0.9, 0, 0.25 }
			pose.WingL, pose.WingR = { 0, 0, -0.5 - abs(s) * 0.5 }, { 0, 0, 0.5 + abs(s) * 0.5 }
		elseif gait == "waddle" then
			lift = abs(s) * 0.06
			roll = s * 0.11
			legs(pose, s * 0.8 * k, -s * 0.8 * k, -s * 0.8 * k, s * 0.8 * k)
		elseif gait == "lumber" then
			lift = abs(s) * 0.06
			pitch = c * 0.06
			roll = s * 0.05
			legs(pose, s * 0.65 * k, sin(phase + 2.6) * 0.65 * k, sin(phase + 3.8) * 0.65 * k, sin(phase + 0.9) * 0.65 * k)
		else
			-- Галоп: перед и зад в противофазе, фаза полёта.
			lift = max(0, sin(phase + 0.6)) * 0.13
			pitch = c * 0.13
			legs(pose, 1.0 * s * k, 1.0 * sin(phase + 0.45) * k, -0.95 * sin(phase + 0.3) * k, -0.95 * sin(phase + 0.75) * k)
		end
		pose.Head = { -pitch * 0.8 + sin(phase + 0.8) * 0.06, sin(swayT) * 0.08, 0 }
		pose.Jaw = { -0.22 - 0.08 * s }
		pose.EarL = pose.EarL or { -0.35 + s * 0.16, 0, 0.12 }
		pose.EarR = pose.EarR or { -0.35 + sin(phase + 0.5) * 0.16, 0, -0.12 }
		pose.Tail = { 0.3 + sin(phase + 1) * 0.16, sin(phase * 0.5) * 0.3, 0 }
		pose.Tail2 = { 0.2 + sin(phase + 0.2) * 0.2, sin(phase * 0.5 - 0.9) * 0.3, 0 }
		if mood == "panic" then
			-- Оглядывается на йети: голова назад, уши прижаты.
			pose.Head = { 0.12, (if mode % 2 == 0 then 1 else -1) * (1.15 + 0.12 * sin(t * 9)), 0 }
			pose.EarL, pose.EarR = { -0.9, 0, 0.3 }, { -0.9, 0, -0.3 }
			pose.Jaw = { -0.5 }
		end
	elseif mood == "air" then
		lift, pitch = 0.05, 0.16
		legs(pose, 1.1, 0.95, -1.0, -1.15)
		pose.Head = { 0.2 }
		pose.EarL, pose.EarR = { 0.5, 0, 0.35 }, { 0.5, 0, -0.35 }
		pose.Tail, pose.Tail2 = { -0.6 + 0.2 * sin(t * 14) }, { -0.4 }
		pose.ArmL, pose.ArmR = { 2.6, 0, -0.4 }, { 2.6, 0, 0.4 }
		pose.Jaw = { -0.5 }
	elseif mood == "joy" then
		local hop = abs(sin(t * 6 + seed))
		lift = hop * 0.3
		roll = sin(t * 6 + seed) * 0.12
		legs(pose, 0.5 * hop, 0.5 * hop, -0.4 * hop, -0.4 * hop)
		pose.Head = { 0.25 + 0.15 * sin(t * 12), sin(t * 6) * 0.25, 0 }
		pose.ArmL, pose.ArmR = { 2.7 + 0.3 * sin(t * 12), 0, -0.3 }, { 2.7 - 0.3 * sin(t * 12), 0, 0.3 }
		pose.Tail, pose.Tail2 = { -0.3, sin(t * 16) * 0.6, 0 }, { 0, sin(t * 16 - 1) * 0.6, 0 }
		pose.EarL, pose.EarR = { 0.2 * sin(t * 12) }, { -0.2 * sin(t * 12) }
		pose.Jaw = { -0.4 }
	elseif mood == "sleep" then
		local breath = sin(t * 1.6 + seed)
		lift = -0.2
		legs(pose, 1.35, 1.35, 1.35, 1.35)
		pose.Head = { -0.35 + breath * 0.03, 0.25, 0.1 }
		pose.EarL, pose.EarR = { -0.3 }, { -0.3 }
		pose.Tail, pose.Tail2 = { 0.3, 0.7, 0 }, { 0.1, 0.7, 0 }
	elseif mood == "trip" then
		pitch, roll = -0.35, sin(t * 22) * 0.18
		legs(pose, 1.3 * sin(t * 24), -1.3 * sin(t * 24), 0.8, -0.8)
		pose.Head = { -0.5, 0, 0.3 * sin(t * 20) }
		pose.EarL, pose.EarR = { 0.8, 0, 0.4 }, { 0.8, 0, -0.4 }
		pose.Tail = { -0.9 }
	elseif mood == "grab" then
		pitch = -0.28
		pose.ArmL, pose.ArmR = { 1.9 + 0.25 * sin(t * 9), 0, 0.35 }, { 1.9 - 0.25 * sin(t * 9), 0, -0.35 }
		pose.LegFL, pose.LegFR = { s }, { -s }
		pose.LegBL, pose.LegBR = { s }, { -s }
		pose.Head, pose.Jaw = { 0.2, 0.1 * sin(t * 7), 0 }, { -0.6 }
		lift = abs(s) * 0.06
	elseif mood == "roar" then
		pitch = 0.2
		pose.ArmL, pose.ArmR = { 2.4 + 0.12 * sin(t * 30), 0, -0.7 }, { 2.4 - 0.12 * sin(t * 30), 0, 0.7 }
		pose.Head, pose.Jaw = { 0.35, 0.06 * sin(t * 40), 0 }, { -0.85 }
	else
		-- Покой: дыхание, взгляд по сторонам, редкое подёргивание ушей.
		local breath = sin(t * 2.1 + seed)
		lift = breath * 0.012
		local look = sin(t * 0.45 + seed * 2)
		pose.Head = { breath * 0.035, (if abs(look) > 0.55 then look * 0.7 else 0), 0 }
		local twitch = if (t * 0.7 + seed) % 3 < 0.16 then 0.4 else 0
		pose.EarL, pose.EarR = { breath * 0.05 - twitch, 0, 0 }, { breath * 0.05, 0, twitch * 0.5 }
		pose.Tail = { breath * 0.06, sin(t * 2.6 + seed) * 0.35, 0 }
		pose.Tail2 = { 0, sin(t * 2.6 + seed - 0.9) * 0.35, 0 }
		pose.ArmL, pose.ArmR = { 0.05 * breath, 0, -0.08 }, { -0.05 * breath, 0, 0.08 }
	end

	-- Веер хвостов: волна идёт от центра к краям.
	local fast = mood == "run" or mood == "panic" or mood == "joy"
	local speed, wide = if fast then 9 else 2.2, if fast then 0.17 else 0.12
	for i, name in TAILS do
		if rig:has(name) then
			local w = sin(t * speed * 0.6 + i * 0.7 + seed)
			pose[name] = { w * wide + (if fast then 0.22 else 0), cos(t * speed * 0.5 + i * 0.9) * wide, w * 0.05 }
		end
	end
	-- Крылья.
	if rig:has("WingL") and gait ~= "biped" then
		local flap = if fast or mood == "air" then sin(t * (if mood == "air" then 16 else 10)) * 0.65 else 0.12 * sin(t * 1.8 + seed)
		pose.WingL, pose.WingR = { 0, 0, -flap }, { 0, 0, flap }
	end
	return pose, lift, pitch, roll
end

-- Один шаг анимации. at — точка на земле под питомцем, speed — studs/с для частоты шагов.
function Animator.step(rig: Rig.Rig, dt: number, at: CFrame, mood: Mood, speed: number): ()
	rig.at, rig.pace = at, if mood == "run" or mood == "panic" then speed else 0
	if rig.skin then
		return Beast.step(rig, dt, at, mood, speed)
	end
	local a = rig.anim
	if not a.cur then
		a.cur, a.phase, a.seed, a.t, a.off, a.mode = {}, math.random() * 6, math.random() * 6, math.random() * 20, { 0, 0, 0 }, math.random(0, 9)
	end
	a.t += dt
	-- Частота шагов растёт со скоростью, но у крупных медленнее.
	local rate = math.clamp(speed / (rig.height * 0.55 + 3), 5, 21)
	a.phase += dt * rate
	local pose, lift, pitch, roll = compute(rig, mood, a.t, a.phase, a.seed, a.mode)
	local k = 1 - math.exp(-dt * 18)
	for _, node in rig.nodes do
		if node.name ~= "Body" then
			local want = pose[node.name]
			local cur = a.cur[node.name]
			if not cur then
				cur = { 0, 0, 0 }
				a.cur[node.name] = cur
			end
			for i = 1, 3 do
				cur[i] += ((want and want[i] or 0) - cur[i]) * k
			end
			rig:set(node.name, cur[1], cur[2], cur[3])
		end
	end
	local off = a.off
	off[1] += (lift - off[1]) * k
	off[2] += (pitch - off[2]) * k
	off[3] += (roll - off[3]) * k
	rig:place(at * CFrame.new(0, off[1] * rig.height, 0) * CFrame.Angles(off[2], 0, off[3]))
end

return Animator
