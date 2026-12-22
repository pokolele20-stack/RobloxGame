env.view = Vector2.new(844, 390)
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "snow_markhor:normal:200", "frost_jerboa:gold:60", "leaf_pangolin:normal:20" })
State.set(state({ speed = 8.4e3, rate = 52, coins = 3100, pets = pets, team = t, best = 1230, tread = 2, nests = { { egg = "egg_crystal", at = os.time() - 5 } }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false } } }))
for _ = 1, 20 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
shot("p_camp")
for _, w in { "pets", "nests", "shop" } do Windows.open(w) shot("p_" .. w, "gui") Windows.close() end
Hud.show(false)
RunView.begin(false, 977, State.data.stats)
for _ = 1, 120 do frame(1 / 30) end
shot("p_ride")
return done()
