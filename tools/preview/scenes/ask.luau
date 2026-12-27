-- Кнопка «Погладить» рядом со всеми кнопками экрана: ask:phone, ask:wide. Обе строки, три зверя.
local small = "--ARG" == "phone"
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
for _, lang in { "ru", "en" } do
	L10n.choose(lang == "ru", if lang == "ru" then "ru-ru" else "en-us")
	for role, back in { chief = Vector3.new(0.3, 0, -1), guard = Vector3.new(-1, 0, -0.4), imp = Vector3.new(0.8, 0, -1) } do
		go(role, `ask{if small then "p" else "w"}_{lang}_{role}`, back)
	end
end
return done()
