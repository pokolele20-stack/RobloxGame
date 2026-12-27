-- Начало игры в движении, дописывается после tools/promo/trailer/rec.luau. introrec:0-8.4 секунды записи; s5: с пятой сцены; old: тело R6, ru, phone.
local Intro, Story, Double, L = mod("Intro"), mod("IntroStory"), mod("Double"), mod("L10n")
local arg = "--ARG"
local from, to = string.match(arg, "([%d%.]+)%-([%d%.]+)")
from, to = tonumber(from), tonumber(to)
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
real:Destroy()
real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
if string.find(arg, "ru") then L.ru = true end
_G.Near = 420
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1) World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Intro.build()
Intro.auto = not string.find(arg, "hold")
if string.find(arg, "hold") then mod("IntroScreen").hold = true end
local n = 0
local scene = string.match(arg, "s(%d)") if scene then Intro.jump(tonumber(scene)) end
for i = 0, math.floor(to * FPS + 0.5) do
	local dt = if i == 0 then 0 else 1 / FPS
	tapeClock += dt
	if string.find(arg, "right") and i / FPS > 2.6 then Intro.press(1) end
	Intro.update(dt)
	if not Intro.active then break end
	FxRec.update(dt) World.update(dt) Rig.flush()
	if i / FPS >= from then snap() end
	n += 1
	if n % 10 == 0 then task.wait() end
end
return tapeOut()
