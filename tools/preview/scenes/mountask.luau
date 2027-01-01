-- Одна большая кнопка у зверя, пять случаев: свой, ждёт ласки, чужой, миска, в седле. shoot.sh нет, номер: mountask:wide_en, mountask:phone_ru.
local small, ru = string.find("--ARG", "phone") ~= nil, string.find("--ARG", "ru") ~= nil
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, L10n, Mount, Marks, Place = mod("Yard"), mod("L10n"), mod("Mount"), require(Shared.Mounts), mod("Place")
local V3 = Vector3.new
local now = 64.3
local Sky = require(Shared.Weather) Sky.of = function() return Sky.list[1] end
Yard.now = function() return now end
walkPlan(Yard, function() return now end)
Mount.now = function() return now end
mod("Lake").now = Mount.now
local pets, t = team({ "storm_wolf:normal:400", "snow_markhor:normal:80", "sun_lion:normal:600" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, settings = { g_done = true } }))
State.data.intro = true
me.attrs.Best, me.attrs.Rebirths = 4000, 0
do -- весь набор во дворе
	local rows = {}
	for _, uid in { t[1], t[2] } do local p = pets[uid] table.insert(rows, `{p.s}:{p.m}:10:{p.g or ""}:{require(Shared.Yard).name(uid)}`) end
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
by(wolf, 9, 3) print("свой", Ask.rect()) shot("ask_--ARG_1own")
-- Камера за спиной зверя: он почти гаснет и возвращается
do
	local p = wolf()
	local function skin() local m = 0 for _, o in p.rig.model:GetDescendants() do if o:IsA("BasePart") then m = math.max(m, o.LocalTransparencyModifier) end end return m end
	local was = skin()
	local at, way = p.at.Position, base:VectorToWorldSpace(V3(0.6, 0, -0.8))
	for _ = 1, 30 do step(way * -18, CFrame.lookAt(V3(at.X, 0.45 + high, at.Z) + way * 8, V3(at.X, 0.45 + high, at.Z))) at = p.at.Position end
	local now_ = skin()
	for _ = 1, 60 do step(way * 14) end
	print(if was == 0 and now_ > 0.8 and skin() == 0 then "ok  " else "FAIL", "гаснет у камеры", was, now_, skin())
end
-- Ждёт ласки
local act = { act = "wait", a = now - 2, b = now + 30, cx = -1, cz = -1, x = 0, z = 0 }
local real = WalkS.doing
WalkS.doing = function(k, c) return if k.role == Rules.name(t[1]) then act else real(k, c) end
do local p = base:ToObjectSpace(r.CFrame).Position act.x, act.z = p.X, p.Z end
by(wolf, 9, 3) print("ждёт", Ask.rect()) shot("ask_--ARG_2wait")
WalkS.doing = real
-- Чужой: хозяин двора другой
local ride = Yard.ride Yard.ride = nil
by(wolf, 9, 1) print("чужой", Ask.rect()) shot("ask_--ARG_3other")
Yard.ride = ride
-- Миска
for _ = 1, 60 do local p = base * (Rules.BOWL + V3(1.5, 0.45 + high, -3.6)) step(base:VectorToWorldSpace(V3(0.25, 0, -0.97)) * 13, CFrame.lookAt(p, (base * (Rules.BOWL + V3(0, 0.45 + high, 0))))) end
print("миска", Ask.rect()) shot("ask_--ARG_4bowl")
-- В седле
by(wolf, 9, 1)
local one = pets[t[1]]
me.attrs.Mount = Marks.write(Marks.key(one.s, one.m, 30, one.g), now, Rules.name(t[1]))
for _ = 1, 60 * 5 do step(r.CFrame.LookVector * -15) end
print("седло", Mount.all[me] and Mount.all[me].phase, Ask.rect()) shot("ask_--ARG_5ride")
return done()
