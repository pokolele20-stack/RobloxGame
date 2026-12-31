-- Кнопки езды: «Верхом» у зверя во дворе, у дорожки и на карточке, «Слезть» в седле. mountask:wide_en, mountask:phone_ru.
local small, ru = string.find("--ARG", "phone") ~= nil, string.find("--ARG", "ru") ~= nil
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, L10n, Mount, Marks, Place = mod("Yard"), mod("L10n"), mod("Mount"), require(Shared.Mounts), mod("Place")
local V3 = Vector3.new
local now = 14.3
local Sky = require(Shared.Weather) Sky.of = function() return Sky.list[1] end
Yard.now = function() return now end
walkPlan(Yard, function() return now end)
Mount.now = function() return now end
mod("Lake").now = Mount.now
local pets, t = team({ "storm_wolf:normal:400", "snow_markhor:normal:80", "sun_lion:normal:600" })
pets.wild = { s = "storm_wolf", m = "ice", x = 400 }
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, settings = { g_done = true } }))
State.data.intro = true
me.attrs.Best, me.attrs.Rebirths, me.attrs.UserId = 4e6, 4, 1
me.attrs.Home, me.UserId = "storm_wolf:ice:10,phoenix:normal:10,frost_jerboa:normal:10", 1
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
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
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
-- У зверя во дворе
local home = require(Shared.Plots).yard(me.attrs.Plot or 1) * CFrame.new(0, 0, 50)
local back = V3(0.3, 0, -1).Unit * 15
for _ = 1, 160 do
	local pet = Yard.all[me] and Yard.all[me].by.chief
	local at = if pet then pet.at.Position else (require(Shared.Plots).yard(me.attrs.Plot or 1) * CFrame.new(0, 0, 45)).Position
	local way = (home.Position - at) * V3(1, 0, 1) back = (require(Shared.Plots).yard(me.attrs.Plot or 1)):VectorToWorldSpace(V3(0.8, 0, 0.6)) * 15
	local spot = V3(at.X, 0.5 + high, at.Z) + back.Unit * 7
	step(back, CFrame.lookAt(spot, V3(at.X, spot.Y, at.Z)))
end
print("двор", Yard.all[me] and Yard.all[me].by.chief and Yard.all[me].by.chief.s, mod("YardAsk").rect())
shot("mask_--ARG_yard")
-- У дорожки
local run for _, k in Camp.runners(me) do run = if k.pet.s == "storm_wolf" then k else run end
local side = run.at.Position + run.at.LookVector * 6 + run.at.RightVector * 9
local stand = CFrame.lookAt(V3(side.X, 0.5 + high, side.Z), V3(run.at.X, 0.5 + high, run.at.Z))
for _ = 1, 50 do step(stand.LookVector * -13, stand) end
print("дорожка", mod("YardAsk").rect())
shot("mask_--ARG_mill")
-- В седле
me.attrs.Mount = Marks.write(Marks.key("storm_wolf", "normal", run.pet.level, run.pet.g), now)
for _ = 1, 60 * 5 do step(stand.LookVector * -15) end
print("седло", Mount.all[me] and Mount.all[me].phase, mod("YardAsk").rect())
shot("mask_--ARG_ride")
return done()
