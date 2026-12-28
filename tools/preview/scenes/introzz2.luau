-- Конец первой погони в движении, после tools/promo/trailer/rec.luau. fallrec:0-12; old: тело R6.
local Fall, Party, Double, Kit, TrackView, Sim, Path = mod("IntroFall"), mod("Party"), mod("Double"), mod("IntroKit"), mod("TrackView"), require(Shared.Sim), mod("Path")
local arg = "--ARG"
local from, to = 0, 20
from, to = tonumber(from), tonumber(to)
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
real:Destroy()
real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
_G.Near = 420
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0, pets = { a = { s = "frost_jerboa", m = "normal", x = 0 }, b = { s = "ember_tarsier", m = "normal", x = 0 } }, team = { "a", "b" } })) Hud.show(false) World.zone(1) World.weather("clear")
Camp.film = true Camp.far(false) TrackView.start(1, true)
local party = Party.new(Party.parse("inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"), "sled_husky")
party.loot = Rig.new("egg_snow", mod("IntroStory").EGG)
local hero = Double.cast()
real.HumanoidRootPart.CFrame = CFrame.new(0, -60, 120)
local dress = Kit.dress(Rig.root)
local shut = 0
local function shoot(at, dt)
	FxRec.update(dt) World.update(dt) Rig.flush()
	if at >= from then snap() end
	shut += 1
	if shut % 10 == 0 then task.wait() end
end
do
local s = Sim.new(1, State.data.stats, true)
s.d, s.v, s.x = Fall.FROM, 64, tonumber(string.match(arg, "x(-?%d+)") or "9")
for i = 0, 40 do TrackView.update(s.d - 400 + i * 10, i / 30, 1 / 30, s) World.update(1 / 30) end
for _ = 1, 40 do party:update(1 / 30, s.d, s.x, 0, s.v, 0, "run", s) end
local tall, away = party:view()
Kit.camera((Path.frame(s.d, s.x * 0.62) * CFrame.new(0, 24 + tall, 29 + away)).Position, Path.frame(s.d + 45, s.x * 0.5, 1).Position, 60, 0)
local fall = Fall.new({ party = party, who = hero, dress = dress, s = s })


local n = 0
local function cam(p, l, f) Kit.camera(p, l, f or 50, 0) end
local function shot() tapeClock += 1/30 FxRec.update(1/30) World.update(1/30) Rig.flush() snap() n += 1 if n % 10 == 0 then task.wait() end end
local function run(k) for _ = 1, k do Fall.step(fall, 1/30) TrackView.update(s.d, 0, 1/30, s, party.front) end end
--BODY
end
return tapeOut()
