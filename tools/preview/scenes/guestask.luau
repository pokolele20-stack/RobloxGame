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
