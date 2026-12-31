-- Уступ со стройкой. Дела: sitN вход на карусель ступени N и катание (_two, _four), eat, blow, peer, still просто вид,
-- send отправление шара, home возвращение, sky шар в небе. _sK сколько построено, _hK ящиков уже лежит, _nK ящиков в мешке, _cK находка мира K, _mK зверей в корзине, _wK мир.
-- _pK участок K. Виды: film камера игрока, side, near, top, road с дороги, deck с настила.
local Rules, Site, Trek_ = require(Shared.Bluff), mod("Bluff"), require(Shared.Trek)
Site.init()
now = 1e5
if view == "road" or view == "next" then _G.Near = 420 end
local plot = tonumber(string.match(arg, "_p(%d)") or "") or 3
local num = tonumber(string.match(arg, "^%a+(%d)") or "") or 3
what = string.match(what, "^%a+")
local G = Rules.frame(plot)
local n = if has("four") then 4 elseif has("two") then 2 else 1
me.attrs.Plot, me.attrs.Best, me.attrs.NestSlots, me.attrs.Tread = plot, 4e4, 4, 3
me.attrs.Team = "storm_wolf:normal:80,leaf_pangolin:normal:40,moss_shoebill:normal:40,sun_lion:normal:9"
me.attrs.Nests, me.attrs.Home, me.attrs.Rebirths = `egg_lava@{os.time() + 90}`, "storm_wolf:normal:3", 0
local function flag(k, was) return tonumber(string.match(arg, "_" .. k .. "(%d+)") or "") or was end
local done = flag("s", if what == "send" or what == "home" or what == "sky" or has("bare") then 0 else ({ 7, 10, 13 })[num])
me.attrs.Camp, me.attrs.Curios = `{done}:{flag("h", 0)}:{flag("k", 0)}`, if has("finds") then "12345678" else ""
me.attrs.Stove, me.attrs.Soup = `egg_snow@{os.time() - 5},egg_lava@{os.time() + 900},egg_pine@{os.time() - 5},egg_space@{os.time() + 900}`, `{num}:{os.time() + 500}`
local W = Rules.at(plot, "wheel")
base = if what == "eat" then Rules.at(plot, "kettle") elseif what == "blow" then Rules.at(plot, "horn") elseif what == "peer" then Rules.at(plot, "scope") elseif what == "sit" then W else G
VIEW = { next = { V3(96, 1, -110), V3(10, 14, 0), 62 }, side = { V3(20, 13, -30), V3(0, 6, 0), 55 }, near = { V3(6, 5, -10), V3(0, 3.5, -4), 50 }, top = { V3(0, 95, -30), V3(0, 0, 5), 60 }, road = { V3(18, 4, -205), V3(0, 2, 0), 60 }, deck = { V3(4, 3, -62), V3(0, 6, 0), 70 }, back = { V3(-30, 40, 95), V3(0, 0, -10), 60 }, lane = { V3(-13, 7, -3), V3(0, 1.5, 4.5), 55 }, haul = { V3(13, 9, -15), V3(-1, 2.5, 5), 62 }, all = { V3(30, 34, -52), V3(-2, 4, 6), 65 } }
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
elseif what == "send" or what == "home" or what == "sky" then
	local who, list = {}, { { s = "frost_jerboa", m = "normal" }, { s = "leaf_pangolin", m = "normal" }, { s = "moss_shoebill", m = "normal" }, { s = "snow_markhor", m = "normal" } }
	local crew = ({ { "frost_jerboa", "shroom_armadillo", "storm_wolf", "frost_mammoth" }, { "candy_glaucus", "lava_babirusa", "snow_markhor", "forest_leshy" }, { "moon_moth", "sand_moloch", "night_panther", "sun_lion" }, { "candy_kraken", "frost_narwhal", "dune_ammit", "shatter_bull" }, { "hoop_cobra", "prism_ceratops", "shatter_bull", "prism_ceratops" } })[flag("b", 0)] -- _bK другая четвёрка
	if crew then for i, name in crew do list[i] = { s = name, m = "normal" } end end
	for i = 5 - flag("m", 4), 4 do table.insert(who, list[i]) end
	local w, ago = flag("w", 1), flag("a", 60)
	local spot = Rules.spot(plot, "balloon")
	if view == "film" then stand(real, CFrame.lookAt(spot + V3(3, 0, -4), Rules.at(plot, "balloon").Position * V3(1, 0, 1) + V3(0, spot.Y, 0))) end
	if what == "send" then
		run(0.3)
		me.attrs.Fly = Trek_.writeFly(now, w, true, who)
		set(me, "balloon", "send", plot, 0.35)
		run(flag("t", 11))
	else
		me.attrs.Fly = Trek_.writeFly(now - ago, w, done == 0, who)
		warm(1.5) run(if what == "sky" then flag("t", 2) else 0.2)
		if what == "home" then
			local step, have, stones = Trek_.read(me.attrs.Camp)
			local n = flag("n", 10)
			me.attrs.Down = Trek_.writeDown(now, { n = n, step = step, have = have, stones = stones, w = w, curio = if has("c") and flag("c", 0) > 0 then `{flag("c", 1)}:1` else nil }, string.match(me.attrs.Fly, "^[^:]*:[^:]*:[^:]*:(.*)$"))
			me.attrs.Fly = nil
			have += n
			while have >= Trek_.next(step).cost do have -= Trek_.next(step).cost if Trek_.ORDER[step + 1] then step += 1 else stones += 1 end end
			me.attrs.Camp = `{step}:{have}:{stones}`
			set(me, "balloon", "call", plot, 0.35)
			run(flag("t", 14))
		end
	end
else run(0.4) end
return tapeOut()
