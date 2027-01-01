-- Посадка прямо со двора: зверь гуляет по своему плану, игрок подошёл и нажал. SCENE=saddle strip.sh bull_side, cobra_side, bull_film (камера игры).
local who, side = string.match("--ARG", "^(%a+)_(%a+)")
local small, ru = false, false
_G.Near, _G.Warm = 110, true
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, L10n, Mount, Marks, Place = mod("Yard"), mod("L10n"), mod("Mount"), require(Shared.Mounts), mod("Place")
local V3 = Vector3.new
local now = 64.3
local Sky = require(Shared.Weather) Sky.of = function() return Sky.list[1] end
Yard.now = function() return now end
walkPlan(Yard, function() return now end)
Mount.now = function() return now end
mod("Lake").now = Mount.now
local pets, t = team({ ({ bull = "shatter_bull", cobra = "hoop_cobra" })[who] .. ":normal:400" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, settings = { g_done = true } }))
State.data.intro = true
me.attrs.Best, me.attrs.Rebirths = 4000, 0
do -- весь набор во дворе
	local rows = {}
	for _, uid in { t[1] } do local p = pets[uid] table.insert(rows, `{p.s}:{p.m}:10:{p.g or ""}:{require(Shared.Yard).name(uid)}`) end
	me.attrs.Home, me.UserId = table.concat(rows, ","), 1
end
L10n.locale = if ru then "ru-ru" else "en-us" L10n.pick({})
World.init() Hud.init() Windows.init() Camp.build() Yard.init() Mount.init()
World.zone(1)
local look = Instance.new("HumanoidDescription")
for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[part .. "Color"] = Color3.fromHex(hex) end
local mine = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
local joints = {}
for _, o in mine:GetDescendants() do
	if o:IsA("AnimationConstraint") then
		local m = Instance.new("Motor6D")
		m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
		m.Parent = o.Parent o:Destroy()
	end
end
for _, o in mine:GetDescendants() do if o:IsA("Motor6D") then joints[o] = o.C0 elseif o:IsA("BasePart") then o.Anchored = o.Name == "HumanoidRootPart" end end
local r, hum = mine.HumanoidRootPart, mine:FindFirstChildOfClass("Humanoid")
r.Transparency = 1 mine.Name = "Me" mine.Parent = WS
for _, p in body do p.Transparency = 1 end
char.Parent = nil me.Character = mine me.Parent = true
local high = hum.HipHeight + r.Size.Y / 2
local cam = WS.CurrentCamera
Mount.move = function(_, vx, vz, yaw) r.CFrame = CFrame.new(r.Position + V3(vx, 0, vz) / 60) * CFrame.Angles(0, yaw, 0) end
Mount.input = function() return Vector3.zero end
Net.Send = function() end
local function eye(back) -- камера игры: за спиной и выше
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
	local see = r.Position + V3(0, 1.5, 0) + hum.CameraOffset
	cam.CFrame = CFrame.lookAt(see + back + V3(0, 5, 0), see)
end
local function step(back, stand)
	now += 1 / 60
	if stand then r.CFrame = stand end
	Mount.drive(1 / 60)
	for m in joints do m.Transform = CFrame.identity end
	Mount.pose(1 / 60)
	World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) Yard.tick(1 / 60) Mount.update(1 / 60) Rig.flush()
	for m, c0 in joints do m.C0 = c0 * m.Transform end
	eye(back)
end
local Ask, Rules, Plots, WalkS = mod("YardAsk"), require(Shared.Yard), require(Shared.Plots), require(Shared.Walk)
Yard.pet = function() end
local base = Plots.yard(me.attrs.Plot or 1)
local function wolf() local y = Yard.all[me] return y and y.by[Rules.name(t[1])] end
-- встаёт в семи шагах от зверя, лицом к нему, камера игры за спиной
local function by(pet, far, time)
	for _ = 1, 60 * time do
		local p = pet()
		local at = if p then p.at.Position else (base * CFrame.new(0, 0, 45)).Position
		local way = base:VectorToWorldSpace(V3(0.6, 0, -0.8))
		local spot = V3(at.X, 0.45 + high, at.Z) + way * far
		step(way * 14, CFrame.lookAt(spot, V3(at.X, spot.Y, at.Z)))
	end
end
local deep = 0
for i = 1, 900 do -- ждёт, пока волк уйдёт от входа
	local p = wolf()
	deep = if p and base:PointToObjectSpace(p.at.Position).Z > 26 then deep + 1 else 0
	if deep > 20 then break end
	now += 0.1 - 1 / 60 step(base:VectorToWorldSpace(V3(0.6, 0, -0.8)) * 14, base * CFrame.new(0, 0.45 + high, 20))
end
by(wolf, 9, 1)
local one = pets[t[1]]
do
	local p = wolf()
	local at = p.at.Position
	local across = (p.at.LookVector * V3(1, 0, 1)).Unit -- зверь разворачивается к свободному месту, сбоку он виден отсюда
	if ((base:PointToObjectSpace(at + across * 26)) * V3(1, 0, 0)).Magnitude > 30 then across = -across end
	print("место", base:PointToObjectSpace(at), p.at.LookVector)
	me.attrs.Mount = Marks.write(Marks.key(one.s, one.m, 30, one.g), now, Rules.name(t[1]))
	for i = 1, 60 * 4 do
		step(r.CFrame.LookVector * -15)
		if side == "side" then
			cam.CFrame, cam.FieldOfView = CFrame.lookAt(at + across * 21 + V3(0, 7, 0), V3(at.X, 6, at.Z)), 48
		end
		if i % 2 == 0 then snap("--ARG") end
	end
	print("в седле", Mount.all[me] and Mount.all[me].phase, "во дворе ещё стоит", wolf() ~= nil)
end
return tapeOut()
