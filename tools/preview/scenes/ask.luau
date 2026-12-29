-- Кнопка «Погладить» рядом со всеми кнопками экрана: ask:phone, ask:wide. Обе строки, три зверя. ask:lakephone, ask:lake: кнопки мест.
local small = string.find("--ARG", "phone") ~= nil
local lake = string.find("--ARG", "lake") ~= nil
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, Plots, L10n, Ask = mod("Yard"), require(Shared.Plots), mod("L10n"), mod("YardAsk")
local now = 14
Yard.now = function() return now end
local pets, t = team({ "sun_lion:normal:600", "snow_markhor:normal:80" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, nests = { { egg = "egg_crystal", at = os.time() - 5 } }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false } }, settings = { mill = true } }))
me.attrs.Best, me.attrs.Rebirths, me.attrs.Home, me.UserId = 4e6, 4, "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10", 1
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local cam = WS.CurrentCamera
local function go(role, name, back)
	now = ({ chief = 31.3, guard = 1.3, imp = 44.3 })[role] - 17 -- в эти секунды он стоит
	for i = 1, 60 do
		local y = Yard.all[me]
		local pet = y and y.by[role]
		if pet then
			local at = pet.at.Position
			local stand = Vector3.new(at.X, 3, at.Z) + back.Unit * 7
			char:PivotTo(CFrame.lookAt(stand, Vector3.new(at.X, 3, at.Z)))
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
			cam.CFrame = CFrame.lookAt(stand + back.Unit * 11 + Vector3.new(0, 6.5, 0), stand + Vector3.new(0, 1.5, 0))
		end
		now += 1 / 60
		World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) Yard.tick(1 / 60) Rig.flush()
	end
	local on, p, s = Ask.rect()
	print("ask", name, on, p, s)
	shot(name)
end
if lake then
	local Lake, Rules = mod("Lake"), require(Shared.Lake)
	local t = 1000
	Lake.now = function() return t end
	Lake.input = function() return Vector3.zero end
	Lake.move = function() end
	local function human(hex)
		local look = Instance.new("HumanoidDescription")
		for _, part in { "Torso", "LeftArm", "RightArm" } do look[part .. "Color"] = Color3.fromHex(hex) end
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.HumanoidRootPart.Transparency, m.HumanoidRootPart.Anchored = 1, true
		local c0 = {}
		for _, o in m:GetDescendants() do if o:IsA("AnimationConstraint") then
			local j = Instance.new("Motor6D")
			j.Name, j.C0, j.C1, j.Part0, j.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			j.Parent = o.Parent o:Destroy() c0[j] = j.C0
		end end
		m.Parent = WS
		return m, c0
	end
	char:Destroy()
	local mine, a0 = human("1D74D8")
	local his, b0 = human("E0453A")
	me.Character, me.Parent = mine, true
	local friend = person("Friend", { Plot = 2 }, his)
	friend.Parent = true
	table.insert(env.players, friend)
	Lake.init()
	local function run(name, spot, look, other)
		for i = 1, 260 do
			t += 1 / 30
			mine.HumanoidRootPart.CFrame = CFrame.lookAt(spot, Vector3.new(look.X, spot.Y, look.Z))
			his.HumanoidRootPart.CFrame = CFrame.lookAt(other, Vector3.new(spot.X, other.Y, spot.Z))
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
			local back = (spot - look) * Vector3.new(1, 0, 1)
			cam.CFrame = CFrame.lookAt(spot + back.Unit * 11 + Vector3.new(0, 6.5, 0), spot + Vector3.new(0, 1.5, 0))
			friend.attrs.Lake = `hand:{t - 1}`
			World.update(1 / 30) Camp.update(1 / 30, true) Hud.campUpdate(1 / 30) Lake.update(1 / 30) Rig.flush() Lake.pose(1 / 30)
		end
		for _, set in { a0, b0 } do for j, c in set do j.C0 = c * j.Transform end end
		local on, p, s = Ask.rect() print("ask", name, on, p, s)
		shot(name)
	end
	local AT = Rules.AT + Vector3.new(0, 3.7, 0)
	for _, lang in { "ru", "en" } do
		L10n.locale = if lang == "ru" then "ru-ru" else "en-us" L10n.pick({})
		run(`ask{if small then "p" else "w"}_{lang}_hand`, AT + Vector3.new(8, 0, -14), AT + Vector3.new(0, 0, -16), AT + Vector3.new(0, 0, -16))
		local seat = Rules.seat(1)
		run(`ask{if small then "p" else "w"}_{lang}_fish`, seat * Vector3.new(4.5, 3.2, 3.5), seat.Position, AT + Vector3.new(0, 0, -40))
	end
	return done()
end
for _, lang in { "ru", "en" } do
	L10n.locale = if lang == "ru" then "ru-ru" else "en-us" L10n.pick({})
	for role, back in { chief = Vector3.new(0.3, 0, -1), guard = Vector3.new(-1, 0, -0.4), imp = Vector3.new(0.8, 0, -1) } do
		go(role, `ask{if small then "p" else "w"}_{lang}_{role}`, back)
	end
end
return done()
