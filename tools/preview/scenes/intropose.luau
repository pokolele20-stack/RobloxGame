-- Тела начала игры для замера проникновения (tools/preview/introdeep.py). intropose:swap подмена, run бегство и хватка, fall пальцы; old: тело R6, right: уворот вправо.
local Intro, Story, Heist, Double, Kit, Path = mod("Intro"), mod("IntroStory"), mod("IntroHeist"), mod("Double"), mod("IntroKit"), mod("Path")
local arg = "--ARG"
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0 })) Hud.show(false) World.zone(1)
local out = {}
local function cf(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1000) / 1000 end return t end
local function shot(q, yeti, hero, sled, more)
	Rig.flush()
	local row = { q = q, k = yeti.scale, bones = {}, parts = {}, sled = sled and cf(sled), more = more }
	for _, n in yeti.nodes do row.bones[n.name] = cf(yeti:node(n.name)) end
	for _, p in hero.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then row.parts[p.Name] = { cf(p.CFrame), { p.Size.X, p.Size.Y, p.Size.Z } } end
	end
	table.insert(out, row)
	if #out % 10 == 0 then task.wait() end
end
if string.find(arg, "fall") then
	local Fall, Party, TrackView, Sim = mod("IntroFall"), mod("Party"), mod("TrackView"), require(Shared.Sim)
	local party = Party.new(Party.parse("inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"), "sled_husky")
	local hero = Double.cast()
	local s = Sim.new(1, State.data.stats, true)
	s.d, s.v, s.x = Fall.FROM, 64, 9
	local fall = Fall.new({ party = party, who = hero, dress = Kit.dress(Rig.root), s = s })
	fall.auto = true
	local t, n = 0, 0
	repeat
		local over = Fall.step(fall, 1 / 60) t += 1 / 60 n += 1
		if n % 3 == 0 and fall.t > fall.run then shot(math.round((fall.t - fall.run) * 100) / 100, fall.yeti, hero, party.frame) end
	until over
else
	Intro.build()
	local _, _, c = Intro.at()
	if string.find(arg, "right") then Story.side = 1 end
	if string.find(arg, "swap") then
		for w = 0, 5.7, 0.05 do
			local h = { s = if w < Heist.POP then Heist.NEAR else Heist.POPPED, w = w, l = 0, b = w, calm = 1 }
			Story.show(c, Story.FROM, h) shot(math.round(w * 100) / 100, c.yeti, c.hero)
		end
	else
		for q = -7.1, 1.9, 0.05 do
			Story.show(c, q) shot(math.round(q * 100) / 100, c.yeti, c.hero, Story.party and Story.party.frame or c.reel.party and c.reel.party.frame)
		end
	end
end
return game:GetService("HttpService"):JSONEncode(out)
