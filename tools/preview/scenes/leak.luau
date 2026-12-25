-- Утечки и рывки сцен: по десять раз вылупление, перерождение, заезд, окна. Сколько экземпляров и памяти осталось, самые дорогие кадры постройки, игры и уборки. --ARG: hatch, reborn, ride, wins, drill, mill.
local ARG = "--ARG"
local pets, t = team({ "frost_mammoth:normal:3000:celestial", "crystal_dragon:gold:1200", "sun_lion:normal:600", "moss_shoebill:ice:300", "prism_mantis:normal:80" })
State.set(state({ speed = 9e6, rate = 900, coins = 5e5, pets = pets, team = t, slots = 5, best = 9000, runs = 9, hatched = 9, sled = "sled_husky", tread = 4, sleds = { sled_husky = true }, settings = { g_done = true, mill = true, l_mill = true } }))
Camp.build() Hud.init() Windows.init() mod("Guide").init() mod("Offer").init() mod("Snow").init()
root.CFrame = State.campSpawn()
local Fx, Aura = mod("Fx"), mod("Aura")
for _ = 1, 60 do frame(1 / 60, true) end
local out = {}
local function count() local n = #WS:GetDescendants() + #RS:GetDescendants() + #game:GetService("SoundService"):GetDescendants() return n end
-- Что осталось: путь без номеров и сколько.
local function kinds() local t = {} for _, top in { WS, RS, game:GetService("SoundService") } do for _, d in top:GetDescendants() do local p = d.Parent local k = `{p and p.Parent and p.Parent.Name}/{p and p.Name}/{d.ClassName} {d.Name}` t[k] = (t[k] or 0) + 1 end end return t end
local function clean() for _ = 1, 40 do Fx.update(0.1) Aura.update(0.1) task.wait() end end
-- Память: после ожидания сборщик успевает пройти круг.
local function heap() for _ = 1, 60 do task.wait() end return gcinfo() end
local function loop(name, begin, step, sec, stop)
	clean() local n0, m0, k0 = count(), heap(), kinds()
	local born, worst, mean, gone, laps = {}, {}, {}, {}, {}
	for lap = 1, 10 do
		local a = os.clock() local e = begin(lap) born[lap] = (os.clock() - a) * 1000 task.wait()
		local top, sum, n = {}, 0, 0
		for i = 1, sec * 60 do local b = os.clock() step(e, 1 / 60) local ms = (os.clock() - b) * 1000 top[i] = ms sum += ms n += 1 if i % 30 == 0 then task.wait() end end
		table.sort(top) worst[lap], mean[lap] = top[#top], sum / n
		local b = os.clock() stop(e) gone[lap] = (os.clock() - b) * 1000
		if lap == 1 or lap == 5 or lap == 10 then clean() laps[#laps + 1] = `{count() - n0} шт, {math.floor(heap() - m0)} КБ` end
	end
	local more = {} for k, n in kinds() do local up = n - (k0[k] or 0) if up > 0 then more[#more + 1] = { k, up } end end
	table.sort(more, function(a, b) return a[2] > b[2] end)
	for i = 1, math.min(14, #more) do out[#out + 1] = `  +{more[i][2]} {more[i][1]}` end
	local first = born[1] table.sort(born) table.sort(worst) table.sort(mean) table.sort(gone)
	out[#out + 1] = string.format("%-9s постройка первая %.1f, обычная %.1f | кадр %.2f, худший %.1f (макс %.1f) | уборка %.1f | осталось после 1, 5, 10: %s", name, first, born[5], mean[5], worst[5], worst[10], gone[5], table.concat(laps, "; "))
end
if ARG == "hatch" then
	local Hatch = mod("Hatch")
	World.indoors = true
	local ids = { "frost_jerboa", "storm_wolf", "void_tarasque", "sun_lion", "phoenix" }
	loop("hatch", function(lap) return Hatch.begin({ s = ids[lap % 5 + 1], m = "normal", x = 0, new = true, egg = "egg_snow", g = if lap % 5 == 0 then "mythic" else nil }) end,
		function(e, dt) if math.random() < 0.05 then e:tap() end e:step(dt) Fx.update(dt) World.update(dt) Aura.update(dt) Rig.flush() end, 14, function(e) e:destroy() end)
elseif ARG == "reborn" then
	local Reborn = mod("Reborn") World.indoors = true
	loop("reborn", function() return Reborn.begin({ was = 1, will = 1.3, slot = true }) end, function(e, dt) e:step(dt) Fx.update(dt) World.update(dt) Aura.update(dt) Rig.flush() end, 9, function(e) e:destroy() end)
elseif ARG == "ride" then
	loop("ride", function(lap) RunView.begin(false, 900 + lap, State.data.stats) end, function(_, dt) frame(dt, false) end, 12, function() RunView.stop() Camp.far(true) for _ = 1, 5 do frame(1 / 60, true) end end)
elseif ARG == "wins" then
	loop("окна", function(lap) Windows.open(({ "pets", "index", "shop", "garage", "tracks" })[lap % 5 + 1]) end, function() Windows.update() end, 1, function() Windows.close() end)
elseif ARG == "mill" then
	local MillScene, MillHud, Rules = mod("MillScene"), mod("MillHud"), require(Shared.Mill)
	loop("mill", function() local d = { play = Rules.new(5) } d.hud = MillHud.begin(1000, 0) d.scene = MillScene.begin({ tier = 4, worlds = { 1, 2, 3 }, team = mod("Party").parse(me.attrs.Team) }) d.scene.aim = d.hud.aim return d end,
		function(d, dt) d.t = (d.t or 0) + dt local ev = {} Rules.step(d.play, d.t, ev) for _, e in ev do if e.kind == "hit" then d.scene:hit(e) else d.scene:take(e) end end d.scene:step(dt, d.t, d.play) d.hud:step(dt) Aura.update(dt) Rig.flush() end, 6, function(d) d.scene:destroy() d.hud:destroy() end)
end
print(table.concat(out, "\n")) return "[]"
