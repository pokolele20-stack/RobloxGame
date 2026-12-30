-- Числа: гость бросил сцену в любую секунду, хозяин ушёл, зверя забрали, нажали двое. guestquit:storm_wolf_9.
-- Зверь не прыгает по кадрам, вещей на снегу не остаётся, камера и кнопки вернулись, сервер держит двор не меньше, чем зверь доигрывает.
local s, n = string.match("--ARG", "^(.+)_(%d)$") n = tonumber(n)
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
real.HumanoidRootPart.Anchored = true
local shown = true
local was = Hud.show
Hud.show = function(on) shown = on was(on) end
local steer, held = false, 0
Yard.steer = function() return steer end
local D = 1 / 30
local function step() now += D Camp.update(D, true) Yard.tick(D) Rig.flush() end
for _ = 1, 60 do step() end
local fails = 0
local function check(name, ok, extra) if not ok then fails += 1 end print((if ok then "ok   " else "FAIL ") .. name .. (if extra then " | " .. tostring(extra) else "")) end
local function begin()
	local y = Yard.all[me]
	local pet = y.by[role]
	steer, got = false, nil
	real:PivotTo(CFrame.new(pet.at.Position * Vector3.new(1, 0, 1) + Vector3.new(6, 3, 0)))
	me.attrs.Yard = me.attrs.Yard or nil
	Yard.pet(me, role, n)
	if not got then return nil end
	me.attrs.Yard = Yard.all[me].stop.mark held = Rules.clock(me.attrs.Yard, now).stop
	local base = y.base * CFrame.new(got[4], 0, got[5]) * CFrame.Angles(0, got[6], 0)
	for _ = 1, 160 do
		local way = require(Client.cuddles[({ storm_wolf = "Wolf", night_panther = "Panther", phoenix = "Phoenix", frost_jerboa = "Jerboa", snow_markhor = "Markhor", leaf_pangolin = "Pangolin" })[s] .. (if n == 9 then "Ball" elseif n == 8 then "Treat" else "")])
		real:PivotTo(base * CFrame.new(way.spot.X, 3, way.spot.Y))
		step()
		if y.scene then break end
	end
	return y, pet
end
local function litter() -- вещи сцен, оставшиеся на виду
	local list = {}
	for _, o in Rig.root:GetDescendants() do
		if o:IsA("BasePart") and o.Position.Y > -100 and o.Parent then
			for _, k in { "treat_", "hp1_" } do if string.find(o:GetFullName(), k, 1, true) then table.insert(list, o.Name) end end
		end
	end
	return #list
end
local function play(at) -- сцена до секунды at, дальше гость уходит. Наибольший прыжок таза и головы за кадр.
	local y, pet = begin()
	if not y or not y.scene then return nil end
	local body, head, worst, when, since, gone = nil, nil, 0, 0, 0, nil
	local cut = 0
	for _ = 1, 460 do
		if not y.scene then break end
		local c = y.scene.cuddle
		since += D
		if at and since >= at and not gone then steer, gone = true, since end
		step()
		local a, b = pet.rig:node("Body").Position, pet.rig:node("Head") and pet.rig:node("Head").Position or Vector3.zero
		if body then
			local d = math.max((a - body).Magnitude, (b - head).Magnitude * 0.6)
			if d > worst then worst, when = d, since end
			if gone and since - gone < 0.4 then cut = math.max(cut, d) end
		end
		body, head = a, b
		if gone and since - gone > 0.1 then steer = false end
	end
	local stay = if gone then since - gone else 0
	-- Сцена отпустила зверя. Двор пойдёт чуть позже, когда скажет сервер.
	y.stop = nil
	local over, was, prev = 0, body, ""
	local far = n >= Rules.TREAT -- отметки те же и тогда же, что у сервера
	for i = 1, 170 do
		if i == 4 then me.attrs.Yard = Rules.hold(me.attrs.Yard, held, if far then "r" else "o") end
		if i == 4 + 30 * (if far then Rules.FAR else Rules.BACK) then me.attrs.Yard = Rules.go(held, now) end
		step()
		-- Кто за спиной у камеры, тот считается через кадр: его рывка никто не видит.
		local a: Vector3? = if pet.owed > 0 or y.owed > 0 then nil else pet.rig:node("Body").Position
		if was and a then local d = (a - was).Magnitude if d > 1.4 then print("рывок", i, d, prev, pet.c, held, pet.hold and pet.hold.t, pet.hold and pet.hold.out, tostring(pet.push), tostring(y.base:PointToObjectSpace(was)), tostring(y.base:PointToObjectSpace(a))) end over = math.max(over, d) end
		was = a
		prev = string.format("c %.2f owed %.2f y %.2f sleep %s hold %s %s far %.0f", pet.c, pet.owed, y.owed, tostring(y.sleep), tostring(pet.hold and pet.hold.t), tostring(pet.hold and pet.hold.out), (WS.CurrentCamera.CFrame.Position - pet.at.Position).Magnitude)
	end
	return worst, when, stay, over, y, pet, cut
end
local most, full = 0, Rules.time(s, n)
local worst, when, _, over, y = play(nil)
check("доиграна до конца", worst and not y.scene and not Yard.busy() and shown and WS.CurrentCamera.CameraType == Enum.CameraType.Custom, worst and string.format("прыжок %.2f на %.2f, стык %.2f, вещей %d", worst, when, over, litter()))
check("вещей на снегу нет", litter() == 0, litter())
local base = worst or 0
local at = 0.3
if string.find("--ARG", "_1$") then full = 3 end
while at < full do
	left = 0
	local w, wh, stay, o, yy, _, cut = play(at)
	if not w then check("не началась " .. at, false) break end
	local hold = math.clamp(full - at, Rules.RISE, 4)
	most = math.max(most, stay)
	if o > 1.4 then print("смотри", o, yy.sleep, _.owed) end
	check(string.format("ушёл на %.1f", at), left == 1 and not yy.scene and not Yard.busy() and shown and litter() == 0 and w < base * 1.35 + 0.15 and o < 1.4 and stay < hold + 0.5, string.format("прыжок %.2f на %.2f, после ухода %.2f, стык %.2f, доигрывал %.1f (сервер держит %.1f), вещей %d", w, wh, cut, o, stay, hold, litter()))
	at += 0.6
end
-- Зверя забрали в упряжку: сцена доиграна, потом его нет.
local y2 = begin()
for _ = 1, 60 do step() end
me.attrs.Home = "" for _ = 1, 30 do step() end
check("забрали зверя: сцена ещё идёт", y2 and y2.scene ~= nil)
for _ = 1, 260 do step() end
check("забрали зверя: доиграно, двор пуст, вещей нет", Yard.all[me].by[role] == nil and not Yard.all[me].scene and litter() == 0 and not Yard.busy(), litter())
me.attrs.Home = HOME for _ = 1, 60 do step() end
-- Хозяин вышел из игры, двор пропал посреди сцены.
begin()
for _ = 1, 70 do step() end
Yard.drop(me) for _ = 1, 45 do step() end
check("хозяин вышел: всё убрано", litter() == 0 and not Yard.busy() and shown and WS.CurrentCamera.CameraType == Enum.CameraType.Custom, litter())
-- Заезд начался посреди сцены.
begin()
for _ = 1, 70 do step() end
Yard.quit() for _ = 1, 260 do step() end
check("заезд посреди сцены: всё убрано", litter() == 0 and not Yard.busy() and not Yard.all[me].scene, litter())
print("дольше всего доигрывал", most, "провалов", fails)
return done()
