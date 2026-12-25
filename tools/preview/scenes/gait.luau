-- Раскадровка походки: настоящие Gait и Walk на теле R15. gait:<сцена>:<камера>:<с секунды>:<кадров>:<шаг в кадрах 1/60>:<рост>:<ширина>:<имя>
-- Сцены: idle walk jog run gears stop turn side left diag back leap hop land throw. Камеры: side back front three.
local arg = string.split("--ARG", ":")
local V3, A = Vector3.new, CFrame.Angles
local Walk, Gait, Double, Move = mod("Walk"), mod("Gait"), mod("Double"), mod("SnowMove")
local cam = WS.CurrentCamera
char.Parent = nil
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
env.view = Vector2.new(640, 560)
local look = Instance.new("HumanoidDescription")
for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "4C5590", RightLeg = "4C5590" } do look[part .. "Color"] = Color3.fromHex(hex) end
look.HeightScale, look.WidthScale = tonumber(arg[6]) or 1, tonumber(arg[7]) or 1
look.DepthScale = look.WidthScale
local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
m.Name = "Walker" m.Parent = WS
local d = Double.cast(m)
m:Destroy()
local root = d.root
-- Мерки берутся как у живого, поза пишется в C0: в облаке нет шага физики.
d.model.HumanoidRootPart.Transparency = 1
local one = assert(Walk.measure(d.model), "тело без колен")
local base = {}
for name, p in one.parts do base[name] = p.motor.C0 end
local CLIPS = {
	idle = { { 0, 0, 0 } }, walk = { { 0, 0, 5 } }, jog = { { 0, 0, 14 } }, run = { { 0, 0, 28 } }, gears = { { 0, 0, 0 }, { 0.5, 0, 5 }, { 2, 0, 14 }, { 3.5, 0, 28 }, { 5, 0, 0 } },
	start = { { 0, 0, 0 }, { 1, 0, 28 } }, stop = { { 0, 0, 28 }, { 1.2, 0, 0 } }, turn = { { 0, 0, 28 }, { 1, 28, 0 }, { 2, -20, 20 }, { 3, 0, -28 } }, side = { { 0, 28, 0, 0 } }, left = { { 0, -28, 0, 0 } },
	diag = { { 0, 20, 20, 0 } }, back = { { 0, 0, -28, 0 } }, leap = { { 0, 0, 28 }, { 1, 0, 28, nil, true } }, hop = { { 0, 0, 0 }, { 0.8, 0, 0, nil, true } }, land = { { 0, 0, 28 }, { 1, 0, 28, nil, true }, { 1.3, 0, 0 } }, throw = { { 0, 0, 28 } },
}
local keys, eye, from, count, every = assert(CLIPS[arg[1]], "нет сцены"), arg[2] or "side", tonumber(arg[3]) or 1, tonumber(arg[4]) or 9, tonumber(arg[5]) or 3
local EYES = { side = V3(8.5, 0.6, 0), back = V3(0, 1.6, 8.5), front = V3(4.5, 1, -7.2), three = V3(6, 1.4, 6.4) }
local floor = Instance.new("Part") floor.Anchored = true floor.Size = V3(400, 1, 400) floor.CFrame = CFrame.new(0, 499.5, 0) floor.Color = Color3.fromHex("5A678C") floor.Parent = WS
for i = -40, 40 do for _, way in { 0, 1 } do
	local line = Instance.new("Part") line.Anchored = true line.Color = Color3.fromHex("49547A") line.Size = if way == 0 then V3(300, 0.04, 0.12) else V3(0.12, 0.04, 300)
	line.CFrame = CFrame.new(if way == 0 then V3(0, 500, i * 4) else V3(i * 4, 500, 0)) line.Parent = WS
end end
env.far = 320
Lighting.Air.Color, Lighting.Air.Decay = Color3.fromHex("BFE3F7"), Color3.fromHex("8CC4EC")
local g, dt = one.g, 1 / 60
local pos, vel, yaw, vy, up = V3(0, 500, 60), V3(), 0, 0, 0
local shots_, spent, steps, jumped = 0, 0, 0, {}
for n = 1, 60 * 12 do
	local t = n * dt
	local key, index = keys[1], 1
	for i, k in keys do if t >= k[1] then key, index = k, i end end
	local want = V3(key[2], 0, -key[3])
	vel = vel:Lerp(want, 1 - math.exp(-dt * 16))
	local face = key[4] or (if want.Magnitude > 0.1 then math.atan2(-want.X, -want.Z) else yaw)
	yaw += ((face - yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-dt * 14))
	if key[5] and not jumped[index] and up == 0 then jumped[index] = true vy = 53 end
	if up > 0 or vy > 0 then vy -= 196.2 * dt up += vy * dt if up <= 0 then up, vy = 0, 0 end end
	pos += vel * dt
	local at = CFrame.new(pos + V3(0, one.body.stand + up, 0)) * A(0, yaw, 0)
	local t0 = os.clock()
	local pose = Gait.step(g, dt, at, V3(vel.X, vy, vel.Z), if up > 0 then nil else 500, nil)
	spent += os.clock() - t0 steps += 1
	root.CFrame = at
	for name, turn in pose do
		local p = one.parts[name]
		if p then p.motor.C0 = CFrame.new(base[name].Position) * turn * CFrame.new(-base[name].Position) * base[name] end
	end
	if arg[1] == "throw" and t > from then Move.pose(d, "toss", t - from, 0) end
	if t >= from - 1e-4 and (n - math.floor(from * 60 + 0.5)) % every == 0 then
		root.CFrame = at
		local c = V3(pos.X, 502.7 + math.max(0, up - 0.6), pos.Z)
		cam.CFrame = CFrame.lookAt(c + EYES[eye], c) cam.FieldOfView = 48
		shots_ += 1
		shot(string.format("%s_%02d", arg[8] or arg[1], shots_), "3d")
		if shots_ >= count then break end
	end
end
print(string.format("мерки: стойка %.2f, бедро %.2f, голень %.2f, щиколотка %.2f, носок %.2f; счёт позы %.1f мкс", one.body.stand, one.body.thigh, one.body.shin, one.body.sole, one.body.toe, spent / steps * 1e6))
return done()
