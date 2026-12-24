-- Игрок на своей дорожке в лагере: belt, belt:ru, belt:phone. belt:side двенадцать кадров бега сбоку через 1/30 с, belt:side:old тело R6.
local arg = string.split("--ARG", ":")
local ru, small, side = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil, table.find(arg, "side") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) mod("Controls").device = function() return "touch" end end
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if table.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil
real.Parent = WS
real.HumanoidRootPart.Anchored = true
me.Character = real
Hud.init() Windows.init() Camp.build()
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
local pets, t = team({ "storm_wolf:normal:600", "frost_jerboa:normal:10", "snow_markhor:normal" })
State.set(state({ speed = 640, rate = 28, coins = 320, pets = pets, team = t, hatched = 4, runs = 4, best = 1900, settings = { g_done = true, mill = true }, tread = 2, journey = { Step = 3, Have = 0 }, nests = { { egg = "egg_snow", at = os.time() + 90 } } }))
mod("Guide").init()
me.attrs.Training = true
local Plots = require(Shared.Plots)
local spot = Plots.mill(1)
real.HumanoidRootPart.CFrame = spot * CFrame.new(0, 5, 3)
for _ = 1, 30 do frame(1 / 30, true) Camp.pose(1 / 30) end
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "") .. (if table.find(arg, "old") then "_old" else "")
WS.CurrentCamera.FieldOfView = if side then 34 else 70
WS.CurrentCamera.CFrame = if side then CFrame.lookAt((spot * CFrame.new(-15, 6, -5)).Position, (spot * CFrame.new(0, 5, 1)).Position) else CFrame.lookAt((spot * CFrame.new(4, 10, 15)).Position, (spot * CFrame.new(0, 5, 0)).Position)
for i = 0, if side then 11 else 0 do
	if i > 0 then frame(1 / 30, true) Camp.pose(1 / 30) end
	-- В облаке физика не считает повороты анимаций: на время кадра переносим их в сами шарниры.
	local kept = {}
	for _, m in real:GetDescendants() do if m:IsA("Motor6D") then kept[m] = m.C0 m.C0 *= m.Transform end end
	local copies = {}
	for _, j in real:GetDescendants() do
		if j:IsA("AnimationConstraint") then
			local m = Instance.new("Motor6D")
			m.C0, m.C1, m.Part0, m.Part1 = j.Attachment0.CFrame * j.Transform, j.Attachment1.CFrame, j.Attachment0.Parent, j.Attachment1.Parent
			j.Enabled = false
			copies[j] = m
		end
	end
	for j, m in copies do m.Parent = j.Parent end
	shot("belt" .. (if side then string.format("_side_%02d", i) else "") .. tail, if side then "3d" else nil)
	for m, c0 in kept do m.C0 = c0 end
	for j, m in copies do m:Destroy() j.Enabled = true end
end
return done()
