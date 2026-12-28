-- Уступ со стройкой. Дела: sitN вход на карусель ступени N и катание (_two, _four), eat, blow, peer, land новая ступень падает на место, still просто вид.
-- _pK участок K. Виды: film камера игрока, side, near, top, road с дороги, deck с настила.
local Rules, Site, Trek_ = require(Shared.Bluff), mod("Bluff"), require(Shared.Trek)
Site.init()
local plot = tonumber(string.match(arg, "_p(%d)") or "") or 3
local num = tonumber(string.match(arg, "^%a+(%d)") or "") or 3
what = string.match(what, "^%a+")
local G = Rules.frame(plot)
local n = if has("four") then 4 elseif has("two") then 2 else 1
me.attrs.Plot, me.attrs.Best, me.attrs.NestSlots, me.attrs.Tread = plot, 4e4, 4, 3
me.attrs.Team = "storm_wolf:normal:80,leaf_pangolin:normal:40,moss_shoebill:normal:40,sun_lion:normal:9"
me.attrs.Nests, me.attrs.Home, me.attrs.Rebirths = `egg_lava@{os.time() + 90}`, "storm_wolf:normal:3", 0
me.attrs.Camp = if has("bare") then "10000000" elseif what == "land" then "21111111" else string.format("3%d%d%d%d%d%d%d", num, num, num, num, num, num, num)
me.attrs.Stove, me.attrs.Soup = `egg_snow@{os.time() - 5},egg_lava@{os.time() + 900},egg_pine@{os.time() - 5},egg_space@{os.time() + 900}`, `{num}:{os.time() + 500}`
local W = Rules.at(plot, "wheel")
base = if what == "eat" then Rules.at(plot, "kettle") elseif what == "blow" then Rules.at(plot, "horn") elseif what == "peer" then Rules.at(plot, "scope") elseif what == "sit" or what == "land" then W else G
VIEW = { side = { V3(20, 13, -30), V3(0, 6, 0), 55 }, near = { V3(6, 5, -10), V3(0, 3.5, -4), 50 }, top = { V3(0, 95, -30), V3(0, 0, 5), 60 }, road = { V3(18, 4, -205), V3(0, 2, 0), 60 }, deck = { V3(4, 3, -62), V3(0, 6, 0), 70 }, back = { V3(-30, 40, 95), V3(0, 0, -10), 60 }, all = { V3(30, 34, -52), V3(-2, 4, 6), 65 } }
if has("side2") then VIEW.near = { V3(-8, 5, -6), V3(0, 3.5, -4), 50 } end
if view == "ride" then follow = function() local one = Place.all[me] return if one then one.shown else W * CF(0, 0, -14) end VIEW.ride = { V3(-7, 5, -10), V3(0, 3, 0), 55 } end
stand(real, if what == "sit" then W * CF(6, 0, -22) else base * CF(5, 0, -13))
local list = { me }
for i = 2, n do local p, m = guest(i - 1, ({ 1.12, 0.84, 0.95 })[i - 1]) stand(m, W * CF(8 - i * 5, 0, -22)) list[i] = p end
if view == "film" then yaw0 = math.atan2(-G.LookVector.X, -G.LookVector.Z) + math.pi + 0.3 end
warmup()
table.insert(tickers, function(dt) Site.tick(dt) end)
for _ = 1, 40 do step(1 / 30) end
if view == "ride" or view == "near" then clearFar(G.Position, 90) end
if what == "sit" then
	run(0.2)
	me.attrs.Spin = Rules.writeSpin({ at = now, turn = 0.3, from = 0, to = Rules.SPEED })
	for i, p in list do set(p, "wheel", "sit", Rules.pack(plot, i), 1.2 + 0.4 * i) end
	run(9) for _, p in list do p.attrs.Place = nil end
	run(1)
elseif what == "eat" then run(0.2) set(me, "kettle", "eat", plot, 1.2) run(1.2 + Rules.EAT) me.attrs.Place = nil run(0.6)
elseif what == "blow" then run(0.2) set(me, "horn", "blow", plot, 1.2) run(1.2 + Rules.BLOW) me.attrs.Place = nil run(0.6)
elseif what == "peer" then run(0.2) set(me, "scope", "look", plot, 1.2) run(6) me.attrs.Place = nil run(0.5)
elseif what == "land" then run(0.3) me.attrs.Camp = "22222222" run(4)
else run(0.4) end
return tapeOut()
