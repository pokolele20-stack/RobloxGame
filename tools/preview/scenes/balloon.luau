-- Шар и стройка на экране телефона, 844 на 390: balloon:rest на снегу, sky в небе, near у полосы следующей постройки, all весь уступ, wide то же на компьютере. _en английский.
local arg = "--ARG"
local what = string.match(arg, "^%a+")
env.view = if string.find(arg, "wide") then Vector2.new(1280, 720) else Vector2.new(844, 390)
local Site, Rules, Trek_, Place, L10n, Plots = mod("Bluff"), require(Shared.Bluff), require(Shared.Trek), mod("Place"), mod("L10n"), require(Shared.Plots)
local V3, CF, now, plot = Vector3.new, CFrame.new, 1e5, 3
Place.now = function() return now end
local list, t = team({ "storm_wolf:normal:300", "sun_lion:normal:600", "snow_markhor:normal:80" })
State.set(state({ speed = 9e6, best = 4e6, coins = 3.1e6, rebirths = 1, pets = list, team = t, tread = 1, runs = 20, hatched = 20, settings = { mill = true, g_done = true } }))
me.attrs.Plot, me.attrs.Best, me.attrs.NestSlots, me.UserId, me.Parent = plot, 4e6, 4, 1, true
local built = tonumber(string.match(arg, "_s(%d+)") or "") or 1
me.attrs.Camp, me.attrs.Curios = `{built}:7:{if built > 12 then 5 else 0}`, "123"
me.attrs.Stove, me.attrs.Soup = `egg_snow@{os.time() - 5}`, ""
if what == "sky" or string.find(arg, "_fly") then me.attrs.Fly = Trek_.writeFly(now - 14000, 1, false, { { s = "frost_jerboa", m = "normal" }, { s = "leaf_pangolin", m = "normal" }, { s = "moss_shoebill", m = "normal" } }) end
World.init() Hud.init() Windows.init() Camp.build() Site.init()
L10n.choose(string.find(arg, "_en") == nil, if string.find(arg, "_en") then "en-us" else "ru-ru")
World.zone(1)
local cam, G = WS.CurrentCamera, Rules.frame(plot)
local face = Rules.at(plot, "balloon").Position
local spot = if what == "near" then G * V3(4, 3, -2) elseif what == "all" then G * V3(4, 3, -12) else G * V3(13, 3, -4)
local goal = if what == "near" then Rules.at(plot, Trek_.next(built).id).Position elseif what == "all" then G * V3(0, 0, 14) else face
local back = ((spot - goal) * V3(1, 0, 1)).Unit
local low = what == "sky"
if what == "side" then spot = Rules.at(plot, "balloon") * V3(-30, 4, 34) end
if what == "stairs" then spot = G * V3(3, -6, -62) goal = G * V3(0, 4, 0) end
if what == "side" or what == "stairs" then back = ((spot - goal) * V3(1, 0, 1)).Unit end
char:PivotTo(CFrame.lookAt(spot, V3(goal.X, spot.Y, goal.Z)))
cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
cam.CFrame = if low then CFrame.lookAt(spot + back * 15 + V3(0, 1.5, 0), spot + V3(0, 7.5, 0)) else CFrame.lookAt(spot + back * 12 + V3(0, 6, 0), spot + V3(0, 1.5, 0))
for _ = 1, 260 do
	now += 1 / 30
	World.update(1 / 30) Camp.update(1 / 30, true) Hud.campUpdate(1 / 30) Place.update(1 / 30) Site.tick(1 / 30) Rig.flush()
end
drawSigns()
local on, p, size = mod("YardAsk").rect()
print("кнопка", on, p, size)
shot("balloon_" .. arg)
return done()
