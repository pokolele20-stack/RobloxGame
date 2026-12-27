-- Начало игры: стоп-кадры истории. introstory:-2.6,-1.2@side ... Миг истории и вид: side, front, back, top, face, hold; old: тело R6.
local Story, Reel, Den, Kit, Party, Double, TrackView = mod("IntroStory"), mod("IntroReel"), mod("IntroDen"), mod("IntroKit"), mod("Party"), mod("Double"), mod("TrackView")
local V3, CF = Vector3.new, CFrame.new
local arg = "--ARG"
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("3F7DE6"), Color3.fromHex("3F7DE6")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("3F7DE6"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1) World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Camp.film = true Camp.far(false) TrackView.start(1, true)
local party = Party.new(Party.parse("inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"), "sled_husky")
local hero = Double.cast()
real.HumanoidRootPart.CFrame = CF(0, -60, 120)
Den.build()
local reel = Reel.new(party, -4.4, Story.drive)
local c = Story.cast(party, reel, hero)
TrackView.update(0, 0, 1 / 30)
local VIEW = {
	side = { V3(-46, 12, 8), V3(0, 9, 8), 50 }, right = { V3(46, 14, 8), V3(0, 9, 8), 50 }, front = { V3(-14, 8, -34), V3(0, 9, 4), 55 }, back = { V3(8, 34, 60), V3(0, 4, -10), 55 },
	top = { V3(0, 70, 20), V3(0, 0, 0), 50 }, face = { V3(-6, 6, -9), V3(0, 4, 0), 50 }, down = { V3(-22, 9, -12), V3(0, 9, 4), 60 },
}
for q, v in string.gmatch(arg, "(%-?[%d%.]+)@(%l+)") do
	q = tonumber(q)
	local root = Story.show(c, q)
	Rig.flush()
	local k = VIEW[v]
	local base = if v == "face" then CF(root.Position) * Story.base(q).Rotation elseif q < -1.9 then Story.way(Story.yetiAt(q)) else Story.base(q)
	Kit.camera(base * k[1], base * k[2], k[3], 1)
	Rig.flush()
	for _ = 1, 2 do World.update(1 / 30) end
	shot(`{q}{v}`)
end
--VAR
return done()
