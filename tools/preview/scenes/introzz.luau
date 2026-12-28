local Intro, Story, Den, Kit, Heist, Double = mod("Intro"), mod("IntroStory"), mod("IntroDen"), mod("IntroKit"), mod("IntroHeist"), mod("Double")
local arg = "--ARG"
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
real:Destroy()
real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
_G.Near = 420
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1) World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Intro.build()
local _, _, c = Intro.at()
local K, L = c.yeti.scale, Den.LAIR
local n = 0
local function cam(p, l, f) Kit.camera(p, l, f or 50, 0) end
local function shot() tapeClock += 1/30 FxRec.update(1/30) World.update(1/30) Rig.flush() snap() n += 1 if n % 10 == 0 then task.wait() end end
--BODY
return tapeOut()
