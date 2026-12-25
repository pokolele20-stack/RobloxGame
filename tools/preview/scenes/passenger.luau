-- Варианты саней на двоих: passenger:view что видит пассажир, passenger:jump как друг попадает в сани. passenger:prank снеговик и ноги.
local arg = "--ARG"
local Sim, Double, Guard, Path, Party, Fx = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party"), mod("Fx")
local Controls = mod("Controls")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
Hud.init() Windows.init() Camp.build()
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
local mine = human("1D74D8", "F5CD30", "2B2B4A") me.Character = mine root = mine.HumanoidRootPart
local pal = human("E0489D", "FFD8A8", "3A2B5A")
local driver, friend = Double.cast(mine), Double.cast(pal)
pal.Parent = nil
for _, p in mine:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1 end end
-- Веером: шляпа и шарф, чтобы было видно, где чья голова.
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() return { steer = math.clamp(-s.x / 6, -1, 1), jump = false, nitro = false } end
local lead = 60
local function go(sec) for _ = 1, math.floor(sec * 30 + 0.5) do s.lead = lead s.ghost = 9 frame(1 / 30, false) end end
local function pose(d, at, p) d.soft = 1 Double.act(d, CFrame.identity, p) d.root.CFrame = at end
-- Шапки: у пассажира красная с помпоном, у водителя синяя. Вне Roblox голова персонажа рисуется кубом, под шапкой его не видно.
local hats = {}
local function hat(d, hex)
	local function part(shape, size, y, c) local p = Instance.new("Part") p.Shape = shape p.Size = size p.Anchored = true p.Color = Color3.fromHex(c) p.Material = "SmoothPlastic" p.Parent = Rig.root return { p, y } end
	hats[d] = { part("Ball", V3(1.75, 1.75, 1.75), 0.42, hex), part("Cylinder", V3(0.5, 1.95, 1.95), 0.3, "FFF6E6"), part("Ball", V3(0.75, 0.75, 0.75), 1.35, "FFF6E6") }
end
hat(friend, "EE3B4C") hat(driver, "2C8DFF")
local function wear(off)
	for d, h in hats do for i, p in h do
		p[1].CFrame = d.model.Head.CFrame * CFrame.new(0, p[2], 0) * (if i == 2 then A(0, 0, math.pi / 2) else CFrame.identity)
		p[1].Transparency = if off == d then 1 else 0
	end end
end
local function sit(d, at, p)
	p = p or {}
	pose(d, at * A(p.lean or 0, 0, 0), { hip = p.hip or { 1.45, 1.35 }, knee = p.knee or { 1.2, 1.05 }, arm = p.arm or { 0.8, 0.8 }, folds = p.folds or { 0.7, 0.7 }, fold = 0.7, lean = 0, neck = p.neck or 0, turn = p.turn, twist = p.twist, wide = p.wide, splay = 0.15 })
end
-- Места: водитель у носа, пассажир на задке спиной к нему.
local function front() return party.frame * CFrame.new(party.seat) * CFrame.new(0, 1.2, -1.5) end
local function back() return party.frame * CFrame.new(party.seat) * CFrame.new(0, 3, 3) * A(0, math.pi, 0) end
local balls = {}
local function ball(at, k) local m = Rig.static("snowball", k, CFrame.new(at) * A(1, 2, 0), nil, Rig.root) table.insert(balls, m) end
local function clean() for _, b in balls do b:Destroy() end table.clear(balls) end
local throw = { arm = { 0.7, 2.6 }, folds = { 0.5, 1.1 }, twist = -0.35, neck = 0.12 }
local function look(eye, at, fov) wear() cam.CFrame = CFrame.lookAt(eye, at) cam.FieldOfView = fov end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g ~= signs then g.Enabled = false end end
-- Экран пассажира: прицел, бросок, расстояние до зверя.
local sheet = Instance.new("ScreenGui") sheet.Parent = gui
local function ring(at, r)
	local p = cam.CFrame:PointToObjectSpace(at) local f = env.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -p.Z
	local x, y = env.view.X / 2 + p.X * f, env.view.Y / 2 - p.Y * f
	for _, w in { { Ui.INK, 11, 26 }, { Color3.new(1, 1, 1), 6, 21 } } do for i = 0, 47 do
		if i % 12 < 2 or i % 12 > 9 then continue end
		local a = i / 48 * math.pi * 2 + math.pi / 4 + math.rad(3.75)
		local o = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + math.cos(a) * r, y + math.sin(a) * r), Size = UDim2.fromOffset(w[2], w[2]), BackgroundColor3 = w[1], BorderSizePixel = 0 }, sheet)
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
	end end
	local dot = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Ui.C.red, BorderSizePixel = 0 }, sheet)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
end
local function hud()
	local b = Ui.button(sheet, "", UDim2.new(1, -30, 1, -30), UDim2.fromOffset(168, 168), Ui.C.cyan, function() end, { anchor = Vector2.new(1, 1) })
	Ui.sticker(b.frame or b.root or b, "snow_mitt", UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(150, 150), Vector2.new(0.5, 0.5))
	local _, fill = Ui.bar(sheet, UDim2.new(0.5, 0, 0, 34), UDim2.fromOffset(420, 34), Ui.C.red, Vector2.new(0.5, 0))
	fill.Size = UDim2.fromScale(0.62, 1)
end
if arg == "prank" then
	-- Снеговик в лагере: своя голова торчит из снега, другой игрок его пинает.
	local spot = CFrame.new(0, 0, 60) * A(0, 0.3, 0)
	local floor = 0
	root.CFrame = spot * CFrame.new(0, 3, 14) me.attrs.Running = nil
	for _ = 1, 30 do frame(1 / 30, true) end
	local function snowman(d, at, k, arms)
		local m = Rig.new("snowman")
		pose(d, at * CFrame.new(0, 3.2, 0), { hip = { 0, 0 }, knee = { 0, 0 }, arm = { 0, 0 }, fold = 0, lean = 0, neck = 0 })
		for _, p in d.model:GetDescendants() do if p:IsA("BasePart") and p.Name ~= "Head" then p.Transparency = 1 end end
		local h = at:ToObjectSpace(d.model.Head.CFrame).Position
		m:place(at) m:set("ArmL", 0, 0, arms) m:set("ArmR", 0, 0, -arms)
		m:shift("Nose", CFrame.new(h + V3(0, 0, -0.55))) m:shift("Cap", CFrame.new(h + V3(0, 0.5, 0) - V3(0, 5.1, 0)) * A(-0.1, 0, 0.14))
		m:place(at) Rig.flush()
		return m
	end
	look((spot * CFrame.new(-4, 5, -13)).Position, (spot * CFrame.new(2.3, 3.9, 1)).Position, 46)
	wear() for _, p in hats[friend] do p[1].Transparency = 1 end
	local m = snowman(friend, spot, 1, 0.25)
	pose(driver, spot * CFrame.new(6.2, 3, 1.5) * A(0, 1.45, 0), { hip = { -0.3, 1.25 }, knee = { 0.25, 0.15 }, arm = { 1.3, -0.9 }, folds = { 0.8, 0.8 }, wide = { 0.5, 0.5 }, fold = 0.8, lean = -0.2, neck = 0.1 })
	wear() for _, p in hats[friend] do p[1].Transparency = 1 end
	shot("p_snowman", "3d") m:destroy()
	for _, p in friend.model:GetDescendants() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Transparency = 0 end end
	RunView.begin(false, 5, State.data.stats)
	lead = 90 go(5) s.d = 420 go(1.5)
	sit(driver, front(), { turn = -0.6 }) sit(friend, CFrame.new(0, -500, 0))
	local at = Path.frame(s.d + 60, 16, 0)
	local legs = Rig.new("snow_legs") legs:place(at) legs:set("LegL", 0.35, 0, 0) legs:set("LegR", -0.25, 0, 0) legs:set("ShinL", -0.2, 0, 0) legs:set("ShinR", 0.8, 0, 0) legs:place(at)
	local where = at * CFrame.new(7.5, 0, 1) * A(0, math.pi - 0.35, 0)
	local board = Rig.static("legs_sign", nil, where, nil, Rig.root)
	Rig.flush()
	local face = Instance.new("Part") face.Size = V3(9.2, 3.1, 0.1) face.Transparency = 1 face.Anchored = true face.CFrame = where * CFrame.new(0, 6.6, -0.75) face.Parent = WS.Live
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 40, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	Ui.text(g, "NordicFox", UDim2.fromScale(0.06, 0.08), UDim2.fromScale(0.88, 0.5), 60, { over = true }).TextScaled = true
	Ui.text(g, "440 m", UDim2.fromScale(0.06, 0.56), UDim2.fromScale(0.88, 0.36), 44, { over = true }).TextScaled = true
	look((at * CFrame.new(-13, 7, 24)).Position, (at * CFrame.new(1.5, 5, 0)).Position, 56) sheet:ClearAllChildren()
	-- Щиты в мире дорисовываются поверх кадра.
	drawSigns() shot("p_legs")
	return done()
end
RunView.begin(false, 5, State.data.stats)
lead = 26 go(5) s.d = 420 go(0.6)
Guard.ASIDE = 0
local function chase(far, sec) lead = far go(sec) Guard.roar(9) go(0.5) end
local function face() return (Guard.rig:node("Head")).Position end
if arg == "view" then
	chase(44, 3)
	local f = back()
	-- 1: из-за плеча, видно себя, сани и всего зверя.
	sit(driver, front()) sit(friend, f, throw)
	look((f * CFrame.new(4.2, 5.4, 9.5)).Position, (f * CFrame.new(0, 9, -30)).Position, 72)
	ball((f * CFrame.new(1.5, 2.6, 0.4)).Position, 1.3)
	ring(face(), 46) hud()
	shot("p_view1") clean() sheet:ClearAllChildren()
	-- 2: от первого лица, своя варежка со снежком.
	local eye = f * CFrame.new(2.4, 3.6, -1.6)
	sit(friend, f * CFrame.new(0, -30, 0))
	look(eye.Position, (f * CFrame.new(0, 10, -30)).Position, 74)
	wear()
	local mitt = Rig.static("snow_mitt", 2.6, cam.CFrame * CFrame.new(1.9, -2.6, -3.8) * A(0.25, 0.35 + math.pi, 0.12), nil, Rig.root)
	ring(face(), 46) hud()
	shot("p_view2") sheet:ClearAllChildren()
	mitt:Destroy()
	-- 3: сбоку, видно всех троих.
	sit(friend, f, throw)
	ball((f * CFrame.new(1.5, 2.6, 0.4)).Position, 1.3)
	look((party.frame * CFrame.new(-19, 10, -13)).Position, (party.frame * CFrame.new(5, 11, 18)).Position, 74)
	ring(face(), 46) hud()
	shot("p_view3")
else
	local kind = tonumber(string.sub(arg, 5))
	local at = function(x, y, z) return party.frame * CFrame.new(x, y, z) end
	local function puffs(c, n, wide) for i = 1, n do ball((c * CFrame.new(math.sin(i * 7) * wide, math.abs(math.cos(i * 5)) * wide * 0.8, math.cos(i * 11) * wide)).Position, 0.5 + (i * 37 % 10) / 9) end end
	local function free(d, c, p) pose(d, c, p) end
	chase(if kind == 2 then 40 else 75, 3)
	sit(driver, front(), { turn = if kind == 1 then 0.9 else 0.5 })
	if kind == 1 then
		-- С разбега: бежит рядом, прыгает через борт, садится.
		free(friend, at(-9, 3, 5), Double.run(0.2)) friend.root.CFrame = at(-9, 3.4, 4) * A(-0.2, 0, 0)
		puffs(at(-9, 0, 7), 5, 1.4)
		look(at(-17, 3.2, -13).Position, at(-4, 6, 8).Position, 62) shot("p_jump1_1", "3d") clean()
		go(0.3) sit(driver, front(), { turn = 1.2 })
		free(friend, at(-5.2, 9.2, 2.6) * A(-0.5, 0.5, 0), { hip = { 1.5, 0.2 }, knee = { 1.5, 1.3 }, arm = { 2.6, 2.2 }, folds = { 0.2, 0.3 }, wide = { 0.7, 0.7 }, fold = 0.2, lean = 0.2, neck = 0 })
		puffs(at(-8, 1, 4), 6, 2)
		look(at(-13, 2.4, 11).Position, at(-2, 8, -1).Position, 66) shot("p_jump1_2", "3d") clean()
	elseif kind == 2 then
		-- Йети сам его подбросил: удирал от лапы, получил пинка и летит в сани.
		friend.root.CFrame = at(0, 3, 14)
		free(friend, at(-3, 3.4, 19) * A(-0.25, 0, 0), Double.run(0.45)) friend.root.CFrame = at(-3, 3.4, 19) * A(-0.25, 0, 0)
		puffs(at(-3, 0, 21), 5, 1.6)
		look(at(-7, 3, 4).Position, at(-1, 11, 28).Position, 74) shot("p_jump2_1", "3d") clean()
		go(0.3) sit(driver, front(), { turn = 0.9 })
		free(friend, at(0, 17, 12) * A(-1.9, 0.4, 0.5), { hip = { 0.9, -0.5 }, knee = { 0.6, 1.2 }, arm = { 2.9, 1.9 }, folds = { 0.1, 0.4 }, wide = { 0.9, 1.1 }, fold = 0.2, lean = -0.2, neck = 0.3 })
		puffs(at(0, 14, 16), 9, 3)
		look(at(-12, 5, -6).Position, at(0, 13, 14).Position, 72) shot("p_jump2_2", "3d") clean()
	else
		-- Торчал из сугроба: водитель хватает за ногу и выдёргивает на ходу.
		local legs = Rig.new("snow_legs") legs:place(at(-13, 0, -13) * A(0, 0.4, 0)) legs:set("LegL", 0.3, 0, 0) legs:set("ShinR", 0.6, 0, 0) legs:place(at(-13, 0, -13) * A(0, 0.4, 0)) Rig.flush()
		sit(friend, at(0, -40, 0)) sit(driver, front(), { turn = 0.5, lean = -0.2, arm = { 1.6, 0.8 }, wide = { 0.7, 0 } })
		look(at(-20, 4, -29).Position, at(-8, 6.5, -4).Position, 60) shot("p_jump3_1", "3d")
		legs:destroy() go(0.3)
		sit(driver, front(), { turn = 1.1, twist = 0.5, arm = { 1.5, 0.8 }, folds = { 0.1, 0.7 }, wide = { 1.2, 0 } })
		free(friend, at(-7.5, 7, 2.5) * A(0, 0, 1.9) * A(-0.3, 0, 0), { hip = { 0.5, -0.4 }, knee = { 0.3, 0.9 }, arm = { 2.7, 2.2 }, folds = { 0.2, 0.3 }, wide = { 0.5, 0.9 }, fold = 0.2, lean = -0.2, neck = 0.3 })
		puffs(at(-9, 2, 4), 16, 4)
		look(at(-17, 6, -11).Position, at(-3, 6, 3).Position, 60) shot("p_jump3_2", "3d") clean()
	end
	go(0.3) sit(driver, front(), { turn = 0.6 })
	sit(friend, back() * CFrame.new(0, 0.2, 0), if kind == 2 then { lean = -2.5, hip = { 0.5, -0.2 }, knee = { 0.4, 1.1 }, arm = { 0.4, 0.9 }, wide = { 1, 1 } } else { arm = { 2.4, 2.4 }, folds = { 0.2, 0.2 }, wide = { 0.4, 0.4 } })
	if kind == 2 then friend.root.CFrame = at(0, party.seat.Y + 3.6, 3.2) * A(math.pi - 0.3, 0, 0) end
	puffs(at(0, 3, 4), 10, 3.4)
	if kind == 3 then ball((friend.model.Head.CFrame * CFrame.new(0, 0.6, 0)).Position, 2) end
	look(at(-12, 7, -3).Position, at(0, 5.5, 4).Position, 58)
	if kind == 3 then for _, p in hats[friend] do p[1].Transparency = 1 end end
	shot(`p_jump{kind}_3`, "3d") clean()
	-- И камера уже за плечом: видно зверя.
	chase(44, 0.8)
	local f = back()
	sit(driver, front()) sit(friend, f, throw)
	look((f * CFrame.new(4.2, 5.4, 9.5)).Position, (f * CFrame.new(0, 9, -30)).Position, 72)
	shot(`p_jump{kind}_4`, "3d")
end
return done()
