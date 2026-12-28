-- Походка: настоящая Gait на прикидке персонажа. Стопа в опоре не скользит и не уходит под землю, колено гнётся в одну сторону,
-- движения без скачков на всех переходах, левая и правая сторона одинаковы.
require("Cf")
local Gait = require("Gait")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi

-- Тело: обычное, коренастое, высокое. Числа шарниров как у R15.
local function rig(high, wide)
	local h = high
	local j = {
		Root = { V3(0, -1, 0), V3(0, -0.2, 0) }, Waist = { V3(0, 0.2, 0), V3(0, -0.8, 0) }, Neck = { V3(0, 0.8, 0), V3(0, -0.5, 0) },
	}
	for i, side in { "Left", "Right" } do
		local x = i * 2 - 3
		j[side .. "Hip"] = { V3(x * 0.5 * wide, -0.2, 0), V3(0, 0.421 * h, 0) }
		j[side .. "Knee"] = { V3(0, -0.401 * h, 0), V3(0, 0.413 * h, 0) }
		j[side .. "Ankle"] = { V3(0, -0.547 * h, 0), V3(0, 0.101, 0) }
		j[side .. "Shoulder"] = { V3(x * wide, 0.563, 0), V3(-x * 0.5 * wide, 0.394, 0) }
		j[side .. "Elbow"] = { V3(0, -0.334, 0), V3(0, 0.259, 0) }
		j[side .. "Wrist"] = { V3(0, -0.501, 0), V3(0, 0.125, 0) }
	end
	local thigh, shin, sole = 0.822 * h, 0.96 * h, 0.218
	local stand = 1 + thigh + shin + sole
	return { joints = j, high = h, wide = wide, body = { stand = stand, base = V3(0, -1, 0), hips = { V3(-0.5 * wide, -1, 0), V3(0.5 * wide, -1, 0) }, thigh = thigh, shin = shin, sole = sole, toe = 0.45 } }
end
local CHAIN = { { "LowerTorso", "Root" }, { "UpperTorso", "Waist", "LowerTorso" }, { "Head", "Neck", "UpperTorso" } }
for _, s in { "Left", "Right" } do
	for _, c in { { "UpperLeg", "Hip", "LowerTorso" }, { "LowerLeg", "Knee", "UpperLeg" }, { "Foot", "Ankle", "LowerLeg" }, { "UpperArm", "Shoulder", "UpperTorso" }, { "LowerArm", "Elbow", "UpperArm" }, { "Hand", "Wrist", "LowerArm" } } do
		table.insert(CHAIN, { s .. c[1], s .. c[2], if c[3] == "LowerTorso" or c[3] == "UpperTorso" then c[3] else s .. c[3] })
	end
end
local function parts(r, root, out)
	local at = {}
	for _, c in CHAIN do
		local j = r.joints[c[2]]
		at[c[1]] = (if c[3] then at[c[3]] else root) * CF(j[1]) * out[c[2]] * CF(-j[2])
	end
	return at
end

-- Прикидка Humanoid: разгон за десятую секунды, поворот по ходу, прыжок. keys: { с какой секунды, скорость вправо, вперёд (в осях мира), взгляд или nil, прыжок }
local function play(r, keys, time, fps, each)
	local dt = 1 / fps
	local g = Gait.new(r.body, 0)
	local pos, vel, yaw, vy, up = V3(), V3(), 0, 0, 0
	local jumped = {}
	for n = 1, math.floor(time * fps) do
		local t = n * dt
		local key, index = keys[1], 1
		for i, one in keys do if t >= one[1] then key, index = one, i end end
		local want = V3(key[2], 0, -key[3])
		vel = vel:Lerp(want, 1 - math.exp(-dt * 16))
		if vel.Magnitude < 0.02 then vel = V3() end
		local face = key[4] or (if want.Magnitude > 0.1 then math.atan2(-want.X, -want.Z) else yaw)
		yaw += ((face - yaw + pi) % (2 * pi) - pi) * (1 - math.exp(-dt * 14))
		if key[5] and not jumped[index] and up == 0 then jumped[index] = true vy = 53 end
		if up > 0 or vy > 0 then
			vy -= 196.2 * dt up += vy * dt
			if up <= 0 then up, vy = 0, 0 end
		end
		pos += vel * dt
		local root = CF(V3(pos.X, r.body.stand + up, pos.Z)) * A(0, yaw, 0)
		local out = Gait.step(g, dt, root, V3(vel.X, vy, vel.Z), if up > 0 then nil else 0)
		each(t, g, root, out, dt)
	end
end
-- Сцены: разгон, шаг, трусца, бег, остановка, стороны, прыжки, повороты.
local SCENES = {
	idle = { 3, { { 0, 0, 0 } } },
	walk = { 3, { { 0, 0, 5 } } },
	jog = { 3, { { 0, 0, 14 } } },
	run = { 3, { { 0, 0, 28 } } },
	gears = { 6, { { 0, 0, 0 }, { 0.5, 0, 5 }, { 2, 0, 14 }, { 3.5, 0, 28 }, { 5, 0, 0 } } },
	stop = { 3, { { 0, 0, 28 }, { 1.2, 0, 0 } } },
	stop2 = { 3, { { 0, 0, 28 }, { 1.33, 0, 0 } } },
	taps = { 4, { { 0, 0, 0 }, { 0.5, 0, 28 }, { 0.65, 0, 0 }, { 1.0, 28, 0 }, { 1.3, 0, 0 }, { 1.45, 0, 28 }, { 2.2, 0, -28 }, { 3, 0, 0 } } },
	turn = { 4, { { 0, 0, 28 }, { 1, 28, 0 }, { 2, -20, 20 }, { 3, 0, -28 } } },
	right = { 3, { { 0, 28, 0, 0 } } },
	left = { 3, { { 0, -28, 0, 0 } } },
	diag = { 3, { { 0, 20, 20, 0 } } },
	back = { 3, { { 0, 0, -28, 0 } } },
	backdiag = { 3, { { 0, 20, -20, 0 } } },
	around = { 6, { { 0, 0, 28, 0 }, { 0.75, 20, 20, 0 }, { 1.5, 28, 0, 0 }, { 2.25, 20, -20, 0 }, { 3, 0, -28, 0 }, { 3.75, -20, -20, 0 }, { 4.5, -28, 0, 0 }, { 5.25, -20, 20, 0 } } },
	leap = { 3, { { 0, 0, 28 }, { 1, 0, 28, nil, true } } },
	leap2 = { 3, { { 0, 0, 28 }, { 1.12, 0, 28, nil, true } } },
	hop = { 3, { { 0, 0, 0 }, { 0.8, 0, 0, nil, true } } },
	land = { 3, { { 0, 0, 28 }, { 1, 0, 28, nil, true }, { 1.3, 0, 0 } } },
	spin = { 3, { { 0, 0, 0, 0 }, { 0.5, 0, 0, 1.5 }, { 1.6, 0, 0, -1.6 } } },
}
-- Проверки.
local SOLES = { V3(0.4, 0, -0.45), V3(-0.4, 0, -0.45), V3(0.4, 0, 0.45), V3(-0.4, 0, 0.45) }
local BODIES = { { "обычный", rig(1, 1) }, { "коренастый", rig(0.6, 1.15) }, { "высокий", rig(1.45, 0.9) } }
local function angle(a, b)
	local m = (a:Inverse() * b).m
	return math.acos(math.clamp((m[1] + m[5] + m[9] - 1) / 2, -1, 1))
end
local bad = {}
for _, body in BODIES do
	local r = body[2]
	local slipAll, deepAll, fastAll, jerkAll, kneeAll = 0, 0, 0, 0, 0
	for name, scene in SCENES do
		local slip, deep, fast, jerk, knees, where, quick, dug = 0, 0, 0, 0, 0, "", "", ""
		local was, speed = {}, {}
		play(r, scene[2], scene[1], 60, function(t, g, root, out, dt)
			local at = parts(r, root, out)
			for i, side in { "Left", "Right" } do
				local foot = at[side .. "Foot"] * CF(0, 0.101, 0) -- щиколотка
				local f = g.feet[i]
				if f.down and f.since > 0.02 and not g.air then
					local ball = foot * V3(0, -r.body.sole, -r.body.toe) - f.spot
					local miss = V3(ball.X, 0, ball.Z).Magnitude
					if miss > slip then slip, where = miss, string.format("%.2f", t) end
				end
				for _, p in SOLES do
					local y = -(foot * V3(p.X, -r.body.sole, p.Z)).Y
					if y > deep then deep, dug = y, string.format("%.2f", t) end
				end
				local m = out[side .. "Knee"].m
				knees = math.max(knees, math.atan2(m[8], m[5])) -- вперёд колено не гнётся
			end
			for joint, c in out do
				local w = if was[joint] then angle(was[joint], c) else 0
				if t > 0.1 then
					if w > fast then fast, quick = w, joint .. string.format(" %.2f", t) end
					local change = math.abs(w - (speed[joint] or w))
					if change > jerk then jerk = change bad[name] = joint .. string.format(" %.2f", t) end
				end
				was[joint], speed[joint] = c, w
			end
		end)
		print(string.format("%s %-9s скольжение %.3f (%s)  под землёй %.3f (%s)  быстрее всего %.2f (%s)  рывок %.2f %s  колено %.2f", body[1], name, slip, where, deep, dug, fast, quick, jerk, bad[name] or "", knees))
		slipAll, deepAll, fastAll, jerkAll, kneeAll = math.max(slipAll, slip), math.max(deepAll, deep), math.max(fastAll, fast), math.max(jerkAll, jerk), math.max(kneeAll, knees)
	end
	local text = string.format("%s, всего: скольжение %.3f, под землёй %.3f, быстрее всего %.2f, рывок %.2f, колено вперёд %.2f", body[1], slipAll, deepAll, fastAll, jerkAll, kneeAll)
	print(text)
	-- Стопа лежит, где встала; в землю не уходит; колено не выворачивается; ни одно звено не прыгает между кадрами.
	assert(slipAll < 0.1 and deepAll < 0.16 and kneeAll < 0.01 and fastAll < 1.4 and jerkAll < 1.2, text)
end
-- Симметрия: через полцикла левая сторона стоит ровно как правая; ход влево зеркален ходу вправо.
local FLIP = { 1, -1, -1, -1, 1, 1, -1, 1, 1 }
local function apart(a, b)
	local sum = 0
	for i, s in FLIP do sum += s * a.m[i] * b.m[i] end
	return math.acos(math.clamp((sum - 1) / 2, -1, 1))
end
local PAIRS = { "Hip", "Knee", "Ankle", "Shoulder", "Elbow" }
for _, name in { "walk", "jog", "run" } do
	local past, odd = {}, 0
	play(BODIES[1][2], SCENES[name][2], 4, 240, function(t, g, root, out)
		if t < 2.5 then return end
		for n, was in past do
			local gap = (g.phase - was.phase) % 1
			if math.abs(gap - 0.5) < 0.002 then
				for _, joint in PAIRS do odd = math.max(odd, apart(was["Left" .. joint], out["Right" .. joint])) end
				past[n] = nil
			end
		end
		if #past < 60 and t < 3 then
			local copy = { phase = g.phase }
			for joint, c in out do copy[joint] = c end
			table.insert(past, copy)
		end
	end)
	print(string.format("симметрия %s: %.3f рад", name, odd))
	assert(odd < 0.12, name .. ": левая и правая ноги идут по-разному")
end
-- Сцена переставила игрока, и луч к земле на четверть секунды попал в чужое тело (дублёр после сцены): стопы не остаются на высоте пояса.
do
	local r = BODIES[1][2]
	local g = Gait.new(r.body, 0)
	local high
	for n = 1, 90 do
		Gait.step(g, 1 / 60, CF(if n > 20 then 9 else 0, r.body.stand, 0), V3(), if n > 20 and n <= 35 then 2.2 else 0, V3(0, 1, 0))
	end
	high = math.max(g.feet[1].pos.Y, g.feet[2].pos.Y) + r.body.stand
	print(string.format("после чужого тела под лучом стопа на высоте %.2f", high))
	assert(high < r.body.sole + 0.1, "ноги остались поджаты")
end
print("походка в порядке")
