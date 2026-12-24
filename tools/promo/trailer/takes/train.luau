-- Тренировка в лагере: звери бегут на дорожках, рядом бежит игрок.
local Plots = require(Shared.Plots)
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "sun_lion:normal:300", "storm_wolf:normal:300", "snow_markhor:normal:300", "crystal_dragon:normal:300", "night_panther:normal:100" })
State.set(state({ settings = SEEN, speed = 9e4, rate = 900, coins = 3e4, pets = pets, team = t, best = 3000, tread = 4, runs = 30, hatched = 20, slots = 5 }))
World.zone(1)
-- Бег тела R15 по фазе: тазобедренные и плечи накрест.
local joints = {}
for _, o in real:GetDescendants() do
	if not o:IsA("AnimationConstraint") then continue end
	local m = Instance.new("Motor6D")
	local at = CFrame.new(o.Attachment0.CFrame.Position)
	m.Part0, m.Part1, m.C0, m.C1 = o.Attachment0.Parent, o.Attachment1.Parent, o.Attachment0.CFrame, o.Attachment1.CFrame
	m.Parent = o.Parent
	table.insert(joints, { m = m, at = at, rest = o.Attachment0.CFrame, name = o.Name, side = if string.find(o.Name, "Left") then 1 else -1 })
	o:Destroy()
end
for _, p in real:GetDescendants() do if p:IsA("BasePart") then p.Anchored = p == root end end
local function pose(ph)
	for _, j in joints do
		local q, a = ph + (if j.side > 0 then 0 else math.pi), 0
		if string.find(j.name, "Hip") then a = 0.25 + 0.85 * math.sin(q) elseif string.find(j.name, "Knee") then a = -0.75 + 0.65 * math.sin(q - 1.7) elseif string.find(j.name, "Shoulder") then a = 0.1 - 0.95 * math.sin(q) elseif string.find(j.name, "Elbow") then a = 1.35 elseif string.find(j.name, "Waist") then a = -0.16 end
		j.m.C0 = j.at * CFrame.Angles(a, 0, 0) * j.at:Inverse() * j.rest
	end
end
local spot = Plots.mill(1) * CFrame.new(0, 3.6, 0)
root.CFrame = spot
for _ = 1, 40 do frame(1 / 30, true) end
me.attrs.Training, me.attrs.Rate = true, 900
local clockT = 0
for i = 1, 60 + 3 * HZ do
	clockT += 1 / HZ
	root.CFrame = spot * CFrame.new(0, 0.22 * math.abs(math.sin(clockT * 11)), 0)
	pose(clockT * 11)
	frame(1 / HZ, true)
	if i > 60 then snap() end
	if i % 20 == 0 then task.wait() end
end
return tapeOut()
