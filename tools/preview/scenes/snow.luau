-- Раскадровка снежков, идёт настоящий код Snow: SCENE=snow strip.sh toss|hit|man|kick|bo|legs. Кадров 30 в секунду.
local arg = "--ARG"
local Snow, Move, Double, Man, Trail, CampBo = mod("Snow"), mod("SnowMove"), mod("Double"), mod("SnowMan"), mod("SnowTrail"), mod("CampBo")
local V3, A = Vector3.new, CFrame.Angles
local cam = WS.CurrentCamera
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
real.Parent = nil
-- Куклы: шарниры настоящих тел, поза ставится прямо в C0.
local dolls = {}
local function doll(shirt, skin, legs, id, name, at)
	local d = Double.cast(human(shirt, skin, legs))
	d.root.CFrame = at
	local p = person(name, {}, d.model) p.UserId = id
	dolls[d.model] = d
	return p, d
end
local home = V3(0, 3, 60)
local me2, a = doll("1D74D8", "F5CD30", "2B2B4A", 11, "Me", CFrame.new(home))
local pal, b = doll("E0489D", "FFD8A8", "3A2B5A", 22, "Olaf", CFrame.new(home + V3(0, 0, -26)) * A(0, math.pi, 0))
char.Parent = nil
me.Character, me.UserId, me.DisplayName = a.model, 11, "Me"
env.players = { me, pal }
root = a.root
Double.of = function(c) return dolls[c] end
Hud.init() Windows.init() Camp.build() World.zone(1)
State.set(state({ speed = 4000, runs = 9, settings = { g_done = true } }))
me.attrs.Plot = nil
Hud.home = function() return true end
local rests = {}
for _, d in dolls do for name, j in d.joints do rests[j] = j.motor.C0 end end
-- Покой с дыханием вместо стандартных анимаций, у бегущего бег.
local runs = {}
local function idle(t)
	for c, d in dolls do
		for name, j in d.joints do j.motor.C0 = j.base end
		if runs[d] then
			local at = d.root.CFrame
			Double.act(d, at, Double.run(t * 2.2)) d.root.CFrame = at
		else
			Double.mix(d, "Waist", 0.02 * math.sin(t * 2), 0, 0, 1)
			Double.mix(d, "LeftShoulder", 0, 0, -0.07, 1) Double.mix(d, "RightShoulder", 0, 0, 0.07, 1)
		end
	end
end
-- Часы записи вместо часов облака.
local clockOf = function(f) setfenv(f, setmetatable({ os = setmetatable({ clock = function() return tapeClock end }, { __index = os }) }, { __index = getfenv(f) })) end
clockOf(Snow.act)
local view = function() end
local t = 0
local later = {}
local function after(s, f) table.insert(later, { t + s, f }) end
-- Облако пишет быстрее часов: остаток считается по времени записи.
local ends = {}
local function freeze(p, sec) ends[p] = t + sec p.attrs.Snowman = WS:GetServerTimeNow() + sec end
local function step(rec)
	local dt = 1 / FPS
	t += dt tapeClock += dt
	for i = #later, 1, -1 do if later[i][1] <= t then table.remove(later, i)[2]() end end
	for p, at in ends do p.attrs.Snowman = if t < at then WS:GetServerTimeNow() + at - t else nil end
	idle(t)
	Move.step(dt)
	for _, d in dolls do d.root.CFrame = d.root.CFrame end
	cam.CFrame = CFrame.lookAt((a.root.CFrame * CFrame.new(0, 5, 14)).Position, (a.root.CFrame * CFrame.new(0, 1, -20)).Position) -- цель выбирается по камере игрока
	Camp.update(dt, true) FxRec.update(dt) Snow.update(dt) Trail.update(dt * 0) Rig.flush()
	view()
	if rec then snap() end
end
local function go(sec, rec) for i = 1, math.floor(sec * FPS + 0.5) do step(rec) if i % 20 == 0 then task.wait() end end end
local function eye(from, to, fov) view = function() cam.CFrame = CFrame.lookAt(from, to) cam.FieldOfView = fov or 50 end end
cam.CFrame = CFrame.lookAt(home + V3(0, 6, 15), home + V3(0, 2, -20))
go(0.5)
cut("go")
if arg == "toss" then
	eye(home + V3(-9, 1.5, -5.5), home + V3(0, 0.4, -1.5), 46) go(0.3) Snow.act() go(1.1, true)
elseif arg == "front" then -- тот же бросок спереди
	eye(home + V3(4, 1.5, -10), home + V3(0, 0.4, 0), 46) go(0.3) Snow.act() go(0.9, true)
elseif arg == "run" then
	runs[a] = true local z = 0
	eye(home + V3(-12, 2, -8), home + V3(0, 0.4, -4), 50) go(0.3)
	Snow.act()
	for _ = 1, 30 do a.root.CFrame += V3(0, 0, -0.25) a.root.AssemblyLinearVelocity = V3(0, 0, -20) for _, x in { 1 } do step(true) end end
elseif arg == "kickme" then
	eye(home + V3(-8, 1.2, -3), home + V3(0, 0, -2), 50)
	b.root.CFrame = CFrame.new(home + V3(0, 0, -5)) * A(0, math.pi, 0)
	freeze(pal, 8) go(1.2)
	Snow.act() go(0.8, true)
elseif arg == "hit" then
	eye(home + V3(-9, 1.5, -20), home + V3(0, 0.4, -25), 46) go(0.3)
	Snow.act() after(0.72, function() Snow.hit({ to = 22, from = 11, by = "Me", n = 1 }) end) go(1.6, true)
elseif arg == "man" then
	eye(home + V3(-7, 2.4, -16), home + V3(0, 1.2, -26), 50) go(0.3) go(0.2, true)
	freeze(pal, 2.2) go(3.4, true)
elseif arg == "roll" then
	b.root.CFrame = CFrame.new(home + V3(0, 0, -5)) * A(0, math.pi, 0)
	freeze(pal, 5) go(1.2)
	eye(home + V3(-26, 6, -14), home + V3(0, 1, -18), 58)
	Snow.act()
	local from, at = b.root.CFrame, nil
	after(0.2, function() at = t end)
	local old = view
	view = function() old() if at then b.root.CFrame = from + V3(0, 0, -29.9 * Man.done(t - at)) end end
	go(2.4, true)
elseif arg == "legs" then
	Hud.home = function() return false end
	me.Character = real real.Parent = WS root = real.HumanoidRootPart
	for c in dolls do c.Parent = nil end
	Controls.read = function() return { steer = Sim.toward(s, 14), jump = false, nitro = false } end
	RunView.begin(false, 5, State.data.stats, nil, nil, nil, nil, nil, { { n = "Olaf", u = 22, d = 520, s = 1 } })
	for _ = 1, 150 do s.ghost = 9 s.lead = 90 frame(1 / 30, false) end
	s.d = 440 s.ghost = 9
	local Path3 = mod("Path")
	for i = 1, 95 do
		s.ghost = 9 s.lead = 90 t += 1 / 30
		frame(1 / 30, false) Snow.update(1 / 30) Rig.flush()
		cam.CFrame = CFrame.lookAt(Path3.frame(505, -4, 9).Position, Path3.frame(528, 20, 5).Position) cam.FieldOfView = 58
		snap() if i % 15 == 0 then task.wait() end
	end
elseif string.match(arg, "^bo") then -- bo: большой ком, bosmall: снежок, botwo: два броска подряд. С хвостом _side сбоку, _me из-за спины игрока.
	local spot = CampBo.AT * V3(10, 3, -52) a.root.CFrame = CFrame.lookAt(spot, V3(CampBo.AT.X, 3, CampBo.AT.Z)) pal.Character = nil
	local side = string.match(arg, "_(%a+)$")
	local AT = CampBo.AT
	view = function()
		if side == "side" then cam.CFrame = CFrame.lookAt(AT * V3(78, 24, -26), AT * V3(0, 24, -4)) cam.FieldOfView = 46
		elseif side == "front" then cam.CFrame = CFrame.lookAt(AT * V3(-20, 20, -92), AT * V3(0, 25, 0)) cam.FieldOfView = 42
		elseif side == "me" then local p = a.root.Position + V3(0, 1.5, 0) cam.CFrame = CFrame.lookAt(p + (p - AT * V3(0, 4.5, 0)).Unit * 14 + V3(0, 3, 0), AT * V3(0, 17, 0)) cam.FieldOfView = 70
		else cam.CFrame = CFrame.lookAt(V3(-44, 16, -72), V3(-80, 21, -140)) cam.FieldOfView = 56 end
	end
	go(1)
	local Rules = require(Shared.Snow)
	local function toss(big)
		local wind = if big then Rules.BO_HEAVE else Rules.BO_WIND
		Snow.ball({ from = 0, to = 11, at = a.root.Position, t = 0.85, big = big })
		after(wind - Rules.BO_AIM, function() Snow.ball({ from = 0, to = 11, at = a.root.Position, t = 0.85, aim = true }) end)
		if big then after(wind + 0.85, function() me.attrs.Snowman = WS:GetServerTimeNow() + 9 end) else after(wind + 0.7, function() Snow.hit({ to = 11, from = 0, n = 1 }) end) end
	end
	if string.match(arg, "^botwo") then toss(false) after(Rules.BO_TOSS, function() toss(false) end) go(Rules.BO_TOSS * 2 + 0.3, true)
	else local big = not string.match(arg, "^bosmall") toss(big) go(if big then 4.2 else 3, true) end
end
return tapeOut()
