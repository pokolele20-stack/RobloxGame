-- Числа начала игры: касание кистей, стопы йети, рывки суставов, проникновение, камера. intronum:60 шагов в секунду; old: тело R6. Лист чисел печатается строками.
local Intro, Story, Den, Kit, Double = mod("Intro"), mod("IntroStory"), mod("IntroDen"), mod("IntroKit"), mod("Double")
local arg = "--ARG"
local N = tonumber(string.match(arg, "%d+"))
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1)
Intro.build()
local _, _, c = Intro.at()
local best = {}
local function note(kind, name, v, at)
	local k = `{kind} {name}`
	if not best[k] or v > best[k][1] then best[k] = { v, at } end
end
local function reach(part, p) -- до поверхности детали
	local q = part.CFrame:PointToObjectSpace(p)
	local s = part.Size / 2
	return (q - Vector3.new(math.clamp(q.X, -s.X, s.X), math.clamp(q.Y, -s.Y, s.Y), math.clamp(q.Z, -s.Z, s.Z))).Magnitude
end
local m = c.hero.model
local hands = { m:FindFirstChild("LeftHand") or m:FindFirstChild("Left Arm"), m:FindFirstChild("RightHand") or m:FindFirstChild("Right Arm") }
local was, spin = {}, {}
local function joints(tag, q, list)
	for name, r in list do
		local o = was[name]
		if o then
			local _, a = (o:Inverse() * r):ToAxisAngle()
			a = math.abs(a) * N / 60 -- за один кадр из шестидесяти
			note("сустав", tag .. name, a, q)
			if spin[name] then note("рывок", tag .. name, math.abs(a - spin[name]), q) end
			spin[name] = a
		end
		was[name] = r
	end
end
local K = c.yeti.scale
local steps = 0
local function measure(q)
	local stand, p = Story.yetiPose(q, K)
	for limb, bone in { HL = "ArmL3", HR = "ArmR3", FL = "LegL3", FR = "LegR3" } do
		if q > -13.7 and q < 50 and p[limb] then note("не достал", limb, (c.yeti:node(bone).Position - stand * (p[limb].Position * K)).Magnitude, q) end
	end
	if q > -2.4 and q < Story.LEAP then
		for limb, at in Story.planted(q, K) do
			if string.sub(limb, 1, 1) == "F" or q < -1.1 then note("след", limb, (c.yeti:node(({ HL = "ArmL3", HR = "ArmR3", FL = "LegL3", FR = "LegR3" })[limb]).Position - at.Position).Magnitude, q) end
		end
	end
	local rots = {}
	for _, n in c.yeti.nodes do rots["Y." .. n.name] = n.rot end
	for name, j in c.hero.joints do rots["H." .. name] = j.motor.C0.Rotation end
	rots["Y.root"], rots["H.root"] = c.yeti.root.Rotation, c.hero.root.CFrame.Rotation
	joints("", q, rots)
	for _, part in m:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local s = part.Size / 2
			local r, u, l = part.CFrame.RightVector.Y, part.CFrame.UpVector.Y, part.CFrame.LookVector.Y
			note("под снегом", part.Name, -(part.Position.Y - math.abs(r) * s.X - math.abs(u) * s.Y - math.abs(l) * s.Z), q)
		end
	end
	for _, s in { "L", "R" } do for _, b in { "Arm", "Leg" } do note("лапа ниже", b .. s, 1.05 - c.yeti:node(b .. s .. "3").Position.Y / K, q) end end
	steps += 1
	if steps % 40 == 0 then task.wait() end
end
Intro.auto = true
Intro.jump(3)
local t = 0
while select(1, Intro.at()) == 3 do
	Intro.update(1 / N) Rig.flush()
	local h = Intro.state()
	measure(if h.w <= 0 then -100 + h.s elseif h.l > 0 then -200 else 100 + h.w) -- -100: путь, 100: секунды подмены
	t += 1 / N
end
table.clear(was) table.clear(spin)
-- Побег и хватка по часам фильма: рывки такие, какие видит игрок.
Intro.press(if string.find(arg, "right") then 1 else -1)
Intro.jump(4)
local late, eye = 0, nil
while late < 24 and Intro.q < 1.88 do
	Intro.update(1 / N) Rig.flush()
	measure(Intro.q)
	local r = WS.CurrentCamera.CFrame.Rotation
	if eye then local _, a = (eye:Inverse() * r):ToAxisAngle() note("камера", "поворот 3", math.abs(a) * N / 60, Intro.q) end
	eye = r
	late += 1 / N
	if Intro.at() == 6 and Intro.q > -0.05 then Intro.press(if string.find(arg, "right") then 1 else -1) end
end
Intro.jump(1)
-- Камера: рывок скорости между кадрами, в studs за кадр относительно саней, и поворот.
local pc, pv, pr
for i = 0, math.floor(8.4 * N) do
	Intro.update(if i == 0 then 0 else 1 / N)
	local cam = WS.CurrentCamera.CFrame
	local base = Story.base(Intro.q)
	local at = base:PointToObjectSpace(cam.Position)
	if pc then
		local v = at - pc
		local _, a = (pr:Inverse() * cam.Rotation):ToAxisAngle()
		note("камера", if i / N < 5.7 then "поворот 1" else "поворот 2", math.abs(a), i / N)
		if pv then note("камера", if i / N < 5.7 then "рывок 1" else "рывок 2", (v - pv).Magnitude, i / N) end
		pv = v
	end
	pc, pr = at, cam.Rotation
	note("камера", "низ", 1 - cam.Position.Y, i / N)
	if i % 40 == 0 then task.wait() end
end
local out = {}
for k, v in best do if not string.find(k, "Fingers") and (v[1] > 0.1 or string.find(k, "касание")) and not string.find(k, "под снегом %a+Arm") then table.insert(out, string.format("%-26s %6.2f  на %6.2f", k, v[1], v[2])) end end
table.sort(out)
return table.concat(out, "\n")
