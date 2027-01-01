-- Числа: сколько за кадр стоит чужой всадник рядом, вдали и за спиной против одного зверя двора; свой: сколько стоит вести зверя вдоль стен лагеря. mountcost:1, mountcost:frost_mammoth
local SORT = if "--ARG" == "1" then "storm_wolf" else "--ARG"
local now, D = 1014.3, 1 / 60
local Yard, Mount, Marks, Plots = mod("Yard"), mod("Mount"), require(Shared.Mounts), require(Shared.Plots)
Yard.now = function() return now end
Mount.now = Yard.now mod("Lake").now = Yard.now
walkPlan(Yard, Yard.now)
State.set(state({ speed = 9e6, best = 4000, pets = {}, team = {}, runs = 20, hatched = 20 }))
World.init() Hud.init() Windows.init() Camp.build() Yard.init() Mount.init()
World.zone(1)
local base = Plots.yard(1)
local cam = WS.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt((base * CFrame.new(4, 18, 0)).Position, (base * CFrame.new(0, 2, 45)).Position)
root.CFrame = base * CFrame.new(4, 3, 10)
local him = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
for _, o in him:GetDescendants() do
	if o:IsA("AnimationConstraint") then
		local m = Instance.new("Motor6D")
		m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
		m.Parent = o.Parent o:Destroy()
	end
end
him.Parent = WS
local r = him.HumanoidRootPart r.Anchored = true
local friend = person("Friend", { Plot = 5 }, him)
friend.UserId, friend.Parent = 77, true
table.insert(env.players, friend)
local function measure(name, home, ride)
	me.attrs.Home = home
	friend.attrs.Mount = ride and Marks.write(SORT .. ":normal:10", now - 9) or nil
	local list, rider, sum, rsum = {}, 0, 0, 0
	local a0 = 0
	for i = 1, 60 * 14 do
		now += D
		a0 += D * 0.6
		if ride then r.CFrame = ride(a0) end
		local a = os.clock()
		Mount.pose(D)
		local b = os.clock()
		Camp.update(D, true) Yard.tick(D)
		local c = os.clock()
		Mount.update(D)
		local d = os.clock()
		Rig.flush()
		local e = os.clock()
		if i > 240 then table.insert(list, (e - a) * 1000) sum += (e - a) * 1000 rsum += (b - a + d - c) * 1000 end
		if i % 60 == 0 then task.wait() end
	end
	table.sort(list)
	print(string.format("%s: кадр %.3f мс, 95%% %.3f, сама езда %.3f, фаза %s", name, sum / #list, list[#list * 95 // 100], rsum / #list, tostring(Mount.all[friend] and Mount.all[friend].phase)))
	return sum / #list
end
local function ring(far, back) -- скачет по кругу вокруг точки перед камерой
	local at = cam.CFrame * CFrame.new(0, 0, if back then far else -far)
	return function(t) return CFrame.new(at.X, 3.5, at.Z) * CFrame.Angles(0, t * 2.2, 0) * CFrame.new(-16, 0, 0) end
end
local zero = measure("пусто", nil, nil)
local pet = measure("один зверь двора", "storm_wolf:normal:60", nil) - zero
local none = measure("снова пусто", nil, nil)
local near = measure("всадник рядом", nil, ring(35)) - none
local far = measure("всадник в 170", nil, ring(170)) - none
-- Трюк рядом с камерой: зверь стоит и повторяет его без передышки. Сколько стоит лишнего и сколько у него деталей.
do
	local at = cam.CFrame * CFrame.new(0, 0, -35)
	friend.attrs.Mount = Marks.write(SORT .. ":normal:10", now - 9)
	local sum, n, most = {}, 0, 0
	for i = 1, 60 * 16 do
		now += D
		r.CFrame = CFrame.new(at.X, 3.5, at.Z)
		local one = Mount.all[friend]
		if one and one.phase == "ride" and not one.trick then one.calm, one.tired = 7, 9 end
		local a = os.clock()
		Mount.pose(D) Mount.update(D) Rig.flush()
		if one and one.trick then
			table.insert(sum, (os.clock() - a) * 1000)
			local c = 0
			for _ in one.props do c += 1 end
			most = math.max(most, c)
		end
		if i % 60 == 0 then task.wait() end
	end
	local all = 0
	for _, v in sum do all += v end
	table.sort(sum)
	print(string.format("трюк %s: езда %.3f мс, 95%% %.3f, вещей трюка самое большее %d, кадров %d", SORT, all / math.max(1, #sum), sum[math.max(1, #sum * 95 // 100)] or 0, most, #sum))
end
local back = measure("всадник за спиной", nil, ring(60, true)) - none
print(string.format("ИТОГ зверь двора %.3f мс, всадник рядом %.3f (больше на %.3f), вдали %.3f, за спиной %.3f", pet, near, near - pet, far, back))
-- Свой: упоры и камера. Едет вперёд по двору, где до стен близко, и упирается.
local body = him:Clone()
body.Parent, me.Character = WS, body
local root = body.HumanoidRootPart
me.attrs.Mount = Marks.write(SORT .. ":normal:10", now - 9)
root.CFrame = base * CFrame.new(4, 3, 10)
for _ = 1, 60 * 4 do now += D Mount.drive(D) Mount.pose(D) Mount.update(D) end
local mover = Mount.all[me]
local sum, worst = 0, {}
for i = 1, 600 do
	now += D
	root.CFrame = (base * CFrame.new(20 * math.sin(i / 60), 3, 10 + 20 * math.cos(i / 47))) * CFrame.Angles(0, i / 40, 0)
	Mount.shift(i / 40)
	local a = os.clock()
	Mount.drive(D) Mount.eye(D)
	local b = os.clock()
	Mount.pose(D) Mount.update(D)
	sum += (b - a) * 1000 table.insert(worst, (b - a) * 1000)
	if i % 60 == 0 then task.wait() end
end
table.sort(worst)
print(string.format("СВОЙ %s: упоры и камера %.3f мс, 95%% %.3f, фаза %s", SORT, sum / 600, worst[570], tostring(mover and mover.phase)))
return done()
