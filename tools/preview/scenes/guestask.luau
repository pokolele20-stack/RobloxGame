-- Кнопки под зверем во дворе: «Погладить», угощение, мяч. guestask:phone_ru, guestask:wide_en.
local small = string.find("--ARG", "phone") ~= nil
env.view = if small then Vector2.new(844, 390) else Vector2.new(1280, 720)
local Yard, L10n, Ask, Ui, DH = mod("Yard"), mod("L10n"), mod("YardAsk"), mod("Ui"), mod("DuelHud")
local now = 14.3
local Sky = require(Shared.Weather) Sky.of = function() return Sky.list[1] end
Yard.now = function() return now end
local pets, t = team({ "sun_lion:normal:600", "snow_markhor:normal:80", "moss_shoebill:normal:80" })
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = pets, team = t, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.attrs.Home, me.UserId = 4e6, 4, "storm_wolf:normal:10,phoenix:normal:10,frost_jerboa:normal:10", 1
L10n.choose(string.find("--ARG", "ru") ~= nil, if string.find("--ARG", "ru") then "ru-ru" else "en-us")
World.init() Hud.init() Windows.init() Camp.build() Yard.init() DH.init()
World.zone(1)
local cam = WS.CurrentCamera
if string.find("--ARG", "blink") then -- числа: игрок день ходит за зверем, сколько раз гасла и загоралась каждая кнопка
	for _, role in { "chief", "imp" } do
		local seen, flips, shortest, since = {}, {}, {}, {}
		for f = 1, 1500 do
			local pet = Yard.all[me] and Yard.all[me].by[role]
			if pet then
				local at = pet.at.Position
				local stand = Vector3.new(at.X + 6, 3, at.Z - 4)
				char:PivotTo(CFrame.lookAt(stand, Vector3.new(at.X, 3, at.Z)))
				cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
				cam.CFrame = CFrame.lookAt(stand + Vector3.new(9, 8, -9), stand + Vector3.new(0, 3, 0))
			end
			now += 1 / 30
			World.update(1 / 30) Camp.update(1 / 30, true) Hud.campUpdate(1 / 30) Yard.tick(1 / 30) Rig.flush()
			local layer = gui:FindFirstChild("YardAsk", true)
			for _, id in { "PetHim", "treat", "ball" } do
				local o = layer and layer:FindFirstChild(id, true)
				local on = o ~= nil and layer:FindFirstChildWhichIsA("Frame").Visible and o.Visible
				if seen[id] ~= on then
					if seen[id] ~= nil then flips[id] = (flips[id] or 0) + 1 shortest[id] = math.min(shortest[id] or 99, now - (since[id] or 0)) end
					seen[id], since[id] = on, now
				end
			end
		end
		for id, n in flips do print("мигание", role, id, n, "короче всего", shortest[id]) end
		print("мигание", role, "всё")
	end
	return done()
end
if string.find("--ARG", "crates") then -- шар сел, волк носит ящики: во дворе его нет, кнопок тоже, потом приходит домой
	local function look(secs)
		local on, there = false, false
		for _ = 1, secs * 30 do
			now += 1 / 30
			local pet = Yard.all[me] and Yard.all[me].by.chief
			there = pet ~= nil
			local stand = if pet then Vector3.new(pet.at.Position.X + 6, 3, pet.at.Position.Z - 4) else char:GetPivot().Position
			char:PivotTo(CFrame.lookAt(stand, if pet then pet.at.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 3, 0) else stand + Vector3.zAxis))
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
			cam.CFrame = CFrame.lookAt(stand + Vector3.new(9, 8, -9), stand + Vector3.new(0, 3, 0))
			World.update(1 / 30) Camp.update(1 / 30, true) Hud.campUpdate(1 / 30) Yard.tick(1 / 30) Rig.flush()
			local layer = gui:FindFirstChild("YardAsk", true)
			on = layer ~= nil and layer:FindFirstChildWhichIsA("Frame").Visible
		end
		return there, on and Yard.all[me].by[Yard.all[me].near].s
	end
	local all = "storm_wolf:normal:10,frost_jerboa:normal:10"
	me.attrs.Home = all
	print("до шара: волк во дворе, кнопки у", look(3))
	me.attrs.Home = "frost_jerboa:normal:10"
	print("в корзине: волк во дворе, кнопки у", look(2))
	me.attrs.Down = string.format("%.2f:4:0:0:0:1::storm_wolf.normal.|", now) me.attrs.Home = all
	print("носит ящики: волк во дворе, кнопки у", look(8)) print("ещё носит: волк во дворе, кнопки у", look(5)) print("донёс: волк во дворе, кнопки у", look(5))
	return done()
end
for i, role in { "chief", "imp" } do
	local pet = Yard.all[me] and Yard.all[me].by[role]
	for _ = 1, 60 do
		pet = Yard.all[me] and Yard.all[me].by[role]
		if pet then
			local at = pet.at.Position
			local back = Vector3.new(0.3, 0, -1).Unit
			local stand = Vector3.new(at.X, 3, at.Z) + back * 7
			char:PivotTo(CFrame.lookAt(stand, Vector3.new(at.X, 3, at.Z)))
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70
			cam.CFrame = CFrame.lookAt(stand + back * 17 + Vector3.new(0, 6.5, 0), stand + Vector3.new(0, 3.5, 0))
		end
		now += 1 / 60
		World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) Yard.tick(1 / 60) Rig.flush()
	end
	print("ask", role, pet and pet.s, Ask.rect())
	if pet then shot(`ask_--ARG_{i}`) end
end
return done()
