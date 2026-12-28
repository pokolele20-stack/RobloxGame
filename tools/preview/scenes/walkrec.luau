-- Походка на настоящем теле в лагере: Gait ставит позу, корень ведёт прикидка Humanoid. Дела: turn (в сторону и назад), circle (бег по кругу), zig (влево-вправо), run, jog, walk, stop, side (боком), back.
-- Камеры: behind как в игре, side, front, top едут за игроком и не крутятся.
local Gait = mod("Gait")
VIEW = { behind = { V3(0, 5, 8), V3(0, 2.4, 0), 45 }, side = { V3(9, 3, 0), V3(0, 2.4, 0), 50 }, front = { V3(3, 3, -9), V3(0, 2.4, 0), 50 } }
local START = CF(0, 0, -30)
base = START
stand(real, START)
warmup()
follow = function() return CF(real.HumanoidRootPart.Position * V3(1, 0, 1)) end
local CLIPS = {
	run = { { 0, 0, 28 } }, jog = { { 0, 0, 14 } }, walk = { { 0, 0, 6 } }, stop = { { 0, 0, 28 }, { 0.8, 0, 0 } }, side = { { 0, 28, 0, 0 } }, back = { { 0, 0, -28, 0 } },
	turn = { { 0, 0, 28 }, { 0.6, 28, 0 }, { 1.3, 0, -28 }, { 2, 0, 28 }, { 2.7, -20, 20 } }, zig = { { 0, 0, 28 }, { 0.5, 28, 0 }, { 0.9, -28, 0 }, { 1.3, 28, 0 }, { 1.7, 20, 20 }, { 2.1, -20, 20 }, { 2.5, 20, 20 } },
	circle = { { 0, 0, 28, turn = 2.4 } },
}
local keys = CLIPS[what]
local one = assert(Walk.measure(real), "тело без колен")
print(string.format("мерки: стойка %.2f, бедро %.2f, голень %.2f, щиколотка %.2f, носок %.2f", one.body.stand, one.body.thigh, one.body.shin, one.body.sole, one.body.toe))
local pos, vel, yaw, t = START.Position, V3(), 0, 0
table.insert(tickers, function(dt)
	t += dt
	local key = keys[1]
	for _, k in keys do if t >= k[1] then key = k end end
	local want = V3(key[2], 0, -key[3])
	if key.turn then want = A(0, key.turn * t, 0) * want end
	for _ = 1, 2 do -- походка в игре шагает 60 раз в секунду
		local h = dt / 2
		vel = vel:Lerp(want, 1 - math.exp(-h * 16))
		local face = key[4] or (if want.Magnitude > 0.1 then math.atan2(-want.X, -want.Z) else yaw)
		yaw += ((face - yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-h * 14))
		pos += vel * h
		local at = CF(pos + V3(0, one.body.stand, 0)) * A(0, yaw, 0)
		real.HumanoidRootPart.CFrame = at
		Walk.put(one.parts, Gait.step(one.g, h, at, vel, 0, nil), 1)
	end
end)
run(if what == "circle" then 2.6 else 3.4)
return tapeOut()
