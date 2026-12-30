-- Числа: сосед видит ту же сцену, что и тот, кто угощает, и двое нажали разом. guestseen:storm_wolf_9.
local s, n = string.match("--ARG", "^(.+)_(%d)$") n = tonumber(n)
local Yard = mod("Yard")
local Rules = require(Shared.Yard)
local now, got, on = 14.3, nil, {}
Yard.now = function() return now end
me.attrs.Decor = require(Shared.Decor).pack(require(Shared.Decor).START[2]) walkPlan(Yard, function() return now end)
Net.Send = function(name, ...) if name == "Yard.Pet" then got = { ... } end end
Net.On = function(name, f) on[name] = f end
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
local role = Rules.ROLE[s]
local HOME = s .. ":normal:10"
me.attrs.Home = HOME
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local function body(name)
	local b = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	b.Name, b.Parent = name, WS
	b.HumanoidRootPart.Anchored = true
	return b
end
local mine, his = body("Me"), body("Friend")
me.Character, char.Parent = mine, nil
local pal = person("Друг", {}, his)
pal.UserId = 2
table.insert(env.players, pal)
local toast = {}
Hud.toast = function(text) table.insert(toast, text) end
Yard.steer = function() return false end
local D = 1 / 30
local function step() now += D Camp.update(D, true) Yard.tick(D) Rig.flush() end
for _ = 1, 60 do step() end
local fails = 0
local function check(name, ok, extra) if not ok then fails += 1 end print((if ok then "ok   " else "FAIL ") .. name .. (if extra then " | " .. tostring(extra) else "")) end
local way = require(Client.cuddles[({ storm_wolf = "Wolf", night_panther = "Panther", phoenix = "Phoenix", frost_jerboa = "Jerboa", snow_markhor = "Markhor", leaf_pangolin = "Pangolin" })[s] .. (if n == 9 then "Ball" else "Treat")])
local function call(body) -- я жму кнопку, body стоит у зверя
	local y = Yard.all[me]
	local pet = y.by[role]
	got = nil
	mine:PivotTo(CFrame.new(pet.at.Position * Vector3.new(1, 0, 1) + Vector3.new(6, 3, 0)))
	Yard.pet(me, role, n)
	me.attrs.Yard = Yard.all[me].stop.mark
	local base = y.base * CFrame.new(got[4], 0, got[5]) * CFrame.Angles(0, got[6], 0)
	body:PivotTo(base * CFrame.new(way.spot.X, 3, way.spot.Y))
	return y, pet, base
end
local function watch(y, pet, base) -- где зверь, гость и вещи по времени сцены
	local list = {}
	for _ = 1, 160 do step() task.wait() if y.scene then break end end
	local c = y.scene and y.scene.cuddle
	while y.scene do
		local item = 0
		for _, o in c.props or {} do item += #o.list end
		if not c.wait then table.insert(list, { c.t, base:PointToObjectSpace(pet.rig:node("Head").Position), y.scene.double ~= nil, item }) end
		step()
	end
	return list
end
local y, pet, base = call(mine)
local spot = { got[4], got[5], got[6] }
local own = watch(y, pet, base)
me.attrs.Yard = Rules.go(Rules.clock(me.attrs.Yard, now).stop, now) Yard.all[me].stop = nil
for _ = 1, 150 do step() end
-- То же самое глазами соседа: гость не я, сервер прислал, где и как.
local function friend()
	local c = Rules.clock(me.attrs.Yard, now)
	me.attrs.Yard = Rules.hold(me.attrs.Yard, c.stop or require(Shared.Walk).calm(Yard.all[me].tracks, c.t + 0.5), "")
	his:PivotTo(base * CFrame.new(way.spot.X, 3, way.spot.Y))
	on["Yard.Petted"]({ owner = 1, by = 2, role = role, s = s, n = n, x = spot[1], z = spot[2], yaw = spot[3] })
end
friend()
local seen = watch(y, pet, base)
local worst, guest = 0, true
for _, a in own do
	local near, gap = nil, 1
	for _, b in seen do if math.abs(a[1] - b[1]) < gap then near, gap = b, math.abs(a[1] - b[1]) end end
	if near and a[1] > 0.5 and gap < 0.002 then worst = math.max(worst, (a[2] - near[2]).Magnitude) end
end
for _, b in seen do guest = guest and b[3] end
check("сосед видит сцену целиком", #seen > 100 and math.abs(#own - #seen) < 12 and guest, string.format("кадров %d и %d", #own, #seen))
check("голова зверя там же", worst < 0.3, string.format("расходится не больше %.2f", worst))
check("камера соседа не тронута", not Yard.busy() and WS.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable)
check("хозяину пришло слово", #toast == 1, table.concat(toast, " / "))
me.attrs.Yard = Rules.go(Rules.clock(me.attrs.Yard, now).stop, now) Yard.all[me].stop = nil
for _ = 1, 150 do step() end
-- Нажали вдвоём: я уже иду, а сервер взял друга.
call(mine)
for _ = 1, 8 do step() end
friend()
local wait = 0
while Yard.busy() and wait < 200 do step() wait += 1 end
check("нажали вдвоём: моё отпущено", wait < 36, string.format("камера вернулась за %.1f с", wait * D))
local two = watch(y, pet, base)
check("нажали вдвоём: идёт сцена друга", #two > 60 and not Yard.busy() and WS.CurrentCamera.CameraType == Enum.CameraType.Custom, #two)
-- Друг ушёл посреди.
me.attrs.Yard = Rules.go(Rules.clock(me.attrs.Yard, now).stop, now) Yard.all[me].stop = nil
for _ = 1, 150 do step() end
friend()
for _ = 1, 160 do step() task.wait() if y.scene then break end end
for _ = 1, 90 do step() end
on["Yard.Left"]({ owner = 1, by = 2 })
local k = 0
while y.scene and k < 300 do step() k += 1 end
check("друг ушёл посреди: доиграно", not y.scene and k < 130, string.format("%.1f с", k * D))
print("провалов", fails)
return done()
