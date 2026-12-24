-- Ступени: tiers:<ступень>[,зверь] — семь моментов её сцены. tiers:egg — яйцо по нажатиям, заряд, взрыв. tiers:team — упряжка со ступенями в лагере и в заезде.
Hud.init()
local Hatch, Fx, Aura = mod("Hatch"), mod("Fx"), mod("Aura")
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = g.Name == "Hatch" end end
local arg = "--ARG"
local e
local function run(sec)
	for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do e:step(1 / 30) Fx.update(1 / 30) World.update(1 / 30) Aura.update(1 / 30) Rig.flush() end
end
local tier = string.match(arg, "^%a+")
if PetData.TIER[tier] then
	local id = string.match(arg, ",([%a_]+)") or ({ lucky = "frost_jerboa", mythic = "snow_markhor", haunted = "spirit_stag", cosmic = "leaf_pangolin", shadow = "storm_wolf", apocalyptic = "lava_babirusa", celestial = "spirit_stag", eternal = "crystal_dragon" })[tier]
	e = Hatch.begin({ s = id, m = "normal", x = 0, new = true, wild = true, g = tier })
	run(e.time + 0.05)
	if not e.up_ then run(0.65) end -- новые появления начинаются с кометы
	assert(e.up_ and not e.named, "сцена ступени не началась")
	local T, at = e.up_.time, 0
	for i, want in { 0.7, T * 0.3, T * 0.45, T * 0.6, T - 1.22, T - 0.8, T + 1.4 } do
		run(want - at) at = want shot(`t_{tier}_{i}`)
	end
	assert(e.named and not e.done and e.more.Visible, "имя не вышло или сцена закрылась сама")
	e:tap() assert(e.done, "не закрылась нажатием")
	e:destroy()
elseif tier == "egg" then
	e = Hatch.begin({ s = "frost_mammoth", m = "normal", x = 0, new = true, egg = "egg_snow", g = "apocalyptic" })
	run(8) assert(e.phase == "egg" and e.hits == 0, "яйцо треснуло само") shot("t_egg_1")
	for i = 1, e.need do e:tap() run(0.15) if i == 3 then shot("t_egg_2") end end
	shot("t_egg_3") run(0.6) shot("t_egg_4") run(0.75) shot("t_egg_5") run(0.35) shot("t_egg_6")
	for _ = 1, 9 do e:tap() end run(0.8) assert(e.phase == "act" and e.t < e.time - 1, "нажатие оборвало появление") assert(e.skip.frame.Visible, "нет кнопки «Пропустить»")
	e:hurry() run(0.1) assert(e.named and e.lit == nil and not e.rise, "пропуск не довёл до имени") shot("t_egg_7") e:destroy()
end
return done()
