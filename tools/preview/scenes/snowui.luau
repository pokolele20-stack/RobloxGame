-- Экран снежков: кнопка в лагере, «вылезти», настройки, снег на экране, табличка у ног. snowui:phone_ru то же на телефоне.
local arg = "--ARG"
local tail = if string.find(arg, "phone") then "_phone" else ""
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
if string.find(arg, "ru") then mod("L10n").ru = true end
local Snow, Trail, Sim, Path = mod("Snow"), mod("SnowTrail"), require(Shared.Sim), mod("Path")
local cam = WS.CurrentCamera
Hud.init() Windows.init() Camp.build() World.zone(1)
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = 4000, coins = 12400, pets = pets, team = t, runs = 9, best = 3000, settings = { g_done = true } }))
local Double = mod("Double")
local function human(hex, at)
	local look = Instance.new("HumanoidDescription")
	for _, part in { "LeftArm", "RightArm", "Torso", "LeftLeg", "RightLeg" } do look[part .. "Color"] = Color3.fromHex(hex) end
	look.HeadColor = Color3.fromHex("FFD8A8")
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15) m.Parent = WS
	local d = Double.cast(m) m.Parent = nil d.root.Transparency = 1 d.root.CFrame = at
	return d.model
end
local home = Vector3.new(0, 3, 60)
root.CFrame = CFrame.new(home)
local pal = person("Olaf", { Plot = 2 }, human("E0489D", CFrame.new(home + Vector3.new(3, 0, -30)))) pal.UserId = 22
me.UserId = 11
env.players = { me, pal }
cam.CFrame = CFrame.lookAt(home + Vector3.new(0, 7, 16), home + Vector3.new(0, 2, -20))
local function go(n) for _ = 1, n do frame(1 / 30, true) Snow.update(1 / 30) Rig.flush() end end
go(20)
shot("su_throw" .. tail)
me.attrs.Snowman = WS:GetServerTimeNow() + 60
Snow.hit({ to = 11, from = 22, by = "Olaf", name = "Me", n = 3, frozen = true })
go(24) shot("su_out" .. tail)
me.attrs.Snowman = nil go(1)
Windows.open("settings") shot("su_set" .. tail) Windows.close()
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
mod("Controls").read = function() return { steer = math.clamp((14 - s.x) / 5, -1, 1), jump = false, nitro = false } end
Hud.show(false)
RunView.begin(false, 5, State.data.stats, nil, nil, nil, nil, nil, { { n = "NordicFox_2010", u = 22, d = 505, s = 1 } })
pal.attrs.Running = true
local function ride(n) for _ = 1, n do s.ghost = 9 s.lead = 90 frame(1 / 30, false) Snow.update(1 / 30) Rig.flush() end end
ride(150) s.d = 440 pal.Character:PivotTo(CFrame.new(0, 3, Path.START_Z - 560))
ride(16) drawSigns() shot("su_legs" .. tail)
Trail.cover()
local at = 0
for _, n in { 3, 6, 14, 24, 34, 46 } do ride(n - at) at = n shot("su_face" .. n .. tail) end
return done()
