-- camp:1 снимает то же по-русски, кадры r_...
local ru = "--ARG" == "1"
if ru then
	mod("L10n").ru = true mod("Ui").russian()
	local en = shot
	shot = function(name, what) if what ~= "3d" then en("r_" .. name, what) end end
end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600", "moss_shoebill:ice:300", "prism_mantis:normal:80", "frost_jerboa:rainbow:40", "leaf_pangolin:normal:40", "candy_baku:normal", "crystal_nautilus:normal", "frost_jerboa:normal", "frost_jerboa:normal", "frost_jerboa:normal", "candy_kraken:normal" })
local index = {} for _, p in pets do index[p.s .. ":" .. p.m] = true end
local now = os.time()
State.set(state({ speed = 8.4e5, rate = 5200, coins = 3.1e5, pets = pets, team = t, best = 5230, tread = 4, rebirths = 2, slots = 5, runs = 30, hatched = 40, coinMult = 1.6, index = index,
	up = { runners = 9, magnet = 3, nitro = 2 }, sleds = { sled_start = true, sled_husky = true, sled_moss = true, sled_crystal = true }, sled = "sled_crystal", pity = { 6, 21, 40 }, journey = { Step = 18, Have = 11 }, nests = { { egg = "egg_crystal", at = now - 5 }, { egg = "egg_desert", at = now + 240 }, { egg = "egg_candy", at = now + 1200 } },
	boosts = { speed = now + 600 }, items = { potion_speed = 2, potion_luck = 1, egg_pine = 3 },
	quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "dist20k", goal = 20000, have = 8300, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
me.attrs.Coins = 3.1e5
local other = person("Mia", { Plot = 2, Team = "inferno_dragon:normal:12,storm_wolf:normal:8,void_tarasque:normal:5", Sled = "sled_comet", Nests = "egg_lava@" .. (now + 90), NestSlots = 3, Tread = 6, Rebirths = 7, Best = 21000 })
table.insert(env.players, other)
World.zone(1)
for _ = 1, 40 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(30, 26, 158), Vector3.new(-50, 4, 108))
WS.CurrentCamera.FieldOfView = 70
shot("camp")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 34, 170), Vector3.new(0, 4, 20))
shot("camp2", "3d")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(6, 16, 186), Vector3.new(0, 10, 262))
shot("plaza", "3d")
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-10, 12, -70), Vector3.new(-6, 12, -170))
shot("gate", "3d")
for _, w in { "pets", "nests", "garage", "trade", "tracks", "upgrades", "shop", "quests", "gifts", "index", "rebirth", "settings" } do Windows.open(w) shot("w_" .. w, "gui") Windows.close() end
answers["Daily.Status"] = { canClaim = true, rewardIndex = 3, nextStreak = 3 }
Windows.loadDaily() Windows.open("daily") shot("w_daily", "gui") Windows.close()
Hud.result({ coins = 12840, eggs = { "egg_candy", "egg_desert" }, lost = 3, distance = 5230, best = true, wild = { { s = "dune_secretary", m = "normal" } } }, { d = 5230 })
shot("w_result", "gui")
return done()
