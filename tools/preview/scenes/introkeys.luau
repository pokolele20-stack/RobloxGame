-- Черновые ключевые кадры начала игры. introkeys:1a,1b ... Слова в запросе: old тело R6, phone, ru.
local Kit, Fx, Make, Path, Party, Double, TrackView, L = mod("IntroKit"), mod("Fx"), mod("Make"), mod("Path"), mod("Party"), mod("Double"), mod("TrackView"), mod("L10n")
local V3, CF, A, V2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
local arg = "--ARG"
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
if string.find(arg, "phone") then env.view = V2(844, 390) end
if string.find(arg, "ru") then L.ru = true end
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1) World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Camp.film = true Camp.far(false) TrackView.start(1, true)
local folder = Instance.new("Folder") folder.Parent = WS
local TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"
local yeti = Rig.new("yeti_king", 30, nil, "normal", "yeti_king")
local egg = Rig.new("egg_snow", 3.5)
local hero = Double.cast()
real.HumanoidRootPart.CFrame = CF(0, -60, 120)
local dress = Kit.dress(folder)
local party
local function ride(d, mood, v, n)
	party = Party.new(Party.parse(TEAM), "sled_husky")
	for i = 1, n or 40 do party:update(1 / 30, d - (n or 40 - i) * v / 30, 0, 0, v, 0, mood) TrackView.update(d, i / 30, 1 / 30) end
end
local frame_ = Ui.screen("Intro", 40)
local function say(text, y, px) Ui.text(frame_, text, UDim2.fromScale(0.5, y or 0.88), UDim2.fromScale(0.8, 0.09), px or 44, { over = true, anchor = V2(0.5, 1) }) end
local function clods(at, spread, list) -- комья и крошка висят в воздухе
	math.randomseed(5)
	for i = 1, list do
		local s = 0.25 + math.random() ^ 3 * 2.1
		Make.part(V3(s, s * 0.8, s * 0.9), at * CF((math.random() - 0.5) * spread.X, (math.random() - 0.35) * spread.Y, (math.random() - 0.5) * spread.Z) * A(math.random() * 6, math.random() * 6, 0), if i % 3 == 0 then Color3.fromHex("D3E6FA") else Color3.fromHex("F6FBFF"), folder)
	end
end
local cam = Kit.camera
local flat, palm = Kit.flat, Kit.palm
local SHOTS = {}
local function snap(name, at, to, fov) cam(at, to, fov, 1) Rig.flush() shot(name) end -- лишний ракурс того же кадра
--KEYS
for name in string.gmatch(arg, "%d%a") do -- один прогон на много кадров: между ними сцена убирается
	SHOTS[name]()
	Rig.flush()
	for _ = 1, 3 do World.update(1 / 30) end
	shot(name)
	folder:ClearAllChildren()
	dress.hat:destroy()
	dress = Kit.dress(folder)
	if party then party:destroy() party = nil end
	frame_:ClearAllChildren()
	World.indoors = false
end
return done()
