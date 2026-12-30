-- Идёт ли гость к зверю ногами: guestwalk:storm_wolf_8. Подход двора, Lake.move и Walk.step настоящие, без подмен.
-- Подставлена только физика: скорость корня равна WalkSpeed по направлению Humanoid:Move, как у обычного бега.
local s, n = string.match("--ARG", "^(%a+_?%a-)_(%d)") n = tonumber(n)
local Yard, Double = mod("Yard"), mod("Double")
local Rules = require(Shared.Yard)
local now, got, left = 14.3, nil, 0
Yard.now = function() return now end
me.attrs.Decor = require(Shared.Decor).pack(require(Shared.Decor).START[2]) walkPlan(Yard, function() return now end)
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } elseif name == "Yard.Leave" then left += 1 end end
local pets, t = team({ "sun_lion:normal:600" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
local role = Rules.ROLE[s]
local HOME = s .. ":normal:10"
me.attrs.Home = HOME
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local look = Instance.new("HumanoidDescription")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
real.Name, real.Parent, me.Character, char.Parent = "Me", WS, real, nil

local shown = true
local was = Hud.show
Hud.show = function(on) shown = on was(on) end
local steer, held = false, 0
Yard.steer = function() return steer end
local D = 1 / 30
local function step() now += D Camp.update(D, true) Yard.tick(D) Rig.flush() end
for _ = 1, 60 do step() end

local Walk, Cuddle = mod("Walk"), mod("Cuddle")
local V3, Env = Vector3.new, mod("Env")
local root, hum = real.HumanoidRootPart, real:FindFirstChildOfClass("Humanoid")
root.Anchored = false
local joints = {}
for name, j in assert(Walk.measure(real)).d.joints do local m = j.motor joints[m.Part1.Name] = m end
local function at(name) -- где часть встанет по суставам
	if name == "HumanoidRootPart" then return root.CFrame end
	local m = joints[name]
	if not m then return root.CFrame end
	return at(m.Part0.Name) * m.C0 * m.Transform * m.C1:Inverse()
end
local y = Yard.all[me]
local pet = y.by[role]
local Gait = mod("Gait")
local g
local gait = Gait.step
Gait.step = function(a, ...) g = a return gait(a, ...) end
local toe = 0.45 * real.LeftFoot.Size.Z
local legs, seen
local function count(o) -- по кадру: шагнули ли ноги и лежит ли опорная стопа
	seen += 1
	local all = {}
	local moved = 0
	for i, side in { "Left", "Right" } do
		local foot = at(side .. "Foot") * V3(0, -real.LeftFoot.Size.Y / 2, -toe)
		local thigh, shin = joints[side .. "UpperLeg"].Transform, joints[side .. "LowerLeg"].Transform
		local f = g.feet[i]
		local l = legs[i]
		if l then
			moved = math.max(moved, (thigh.LookVector - l.thigh.LookVector).Magnitude, (shin.LookVector - l.shin.LookVector).Magnitude)
			if f.down and l.down and l.spot == f.spot then o.slide = math.max(o.slide, ((foot - l.foot) * V3(1, 0, 1)).Magnitude) o.on += 1 end
		end
		all[i] = { foot = foot, thigh = thigh, shin = shin, down = f.down, spot = f.spot }
	end
	if legs[1] and moved < 0.01 then o.stiff += 1 end
	o.frames += 1
	o.swing = math.max(o.swing, ((all[1].foot - all[2].foot) * V3(1, 0, 1)).Magnitude)
	legs = all
end
local function new() return { slide = 0, stiff = 0, frames = 0, swing = 0, on = 0 } end
local function say(name, o) print(string.format("%s: кадров хода %d, без движения ног %d, шаг до %.2f, опор %d, опорная стопа едет до %.3f", name, o.frames, o.stiff, o.swing, o.on, o.slide)) end
local silent, runs, guest, plain = 0, 0, new(), new()
local go = V3() -- MoveDirection без физики не обновляется: направление слышим у самого Lake.move
local Lake = mod("Lake")
local lake = Lake.move
Lake.input = function() return V3() end
Lake.move = function(o, vx, vz, yaw) lake(o, vx, vz, yaw) go = V3(vx, 0, vz) end
for try = 0, 11 do
	for _ = 1, 40 do step() end
	y = Yard.all[me] pet = y.by[role]
	got = nil
	local a = try * 2.4
	local p = pet.at.Position + V3(math.sin(a), 0, math.cos(a)) * (9 + try % 3 * 3)
	root.CFrame = CFrame.new(p.X, 3 + y.base.Y, p.Z) * CFrame.Angles(0, a, 0)
	hum.WalkSpeed = 16
	Yard.pet(me, role, n)
	if not got then continue end
	me.attrs.Yard = Yard.all[me].stop.mark
	runs += 1
	legs, seen = {}, 0
	for _ = 1, 90 do
		step()
		if y.scene then break end
		local v = go
		go = V3()
		root.AssemblyLinearVelocity = v
		if (root.AssemblyLinearVelocity - v).Magnitude > 0.1 then silent += 1 end
		Walk.step(D)
		root.CFrame += v * D
		if v.Magnitude > 1 then count(guest) end
	end
	Yard.drop(me)
end
-- Для сравнения: обычный бег игрока по дуге с той же мерой.
for _ = 1, 30 do step() end
legs, seen = {}, 0
local a = 0
for _ = 1, 90 do
	a += 0.05
	local v = CFrame.Angles(0, a, 0).LookVector * 16
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, a, 0)
	root.AssemblyLinearVelocity = v
	Walk.step(D)
	root.CFrame += v * D
	count(plain)
end
print(string.format("подходов %d, скорость не встала %d", runs, silent))
say("обычный бег", plain)
say("гость к зверю --ARG", guest)

