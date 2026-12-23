-- hatch:void_tarasque,frost_jerboa — эти звери в шести моментах; слова phone и tablet меняют экран.
-- Вылупление: hatch:1 … hatch:8 — появления всех зверей по пять штук в четырёх моментах, hatch:0 — яйцо, пустое гнездо, дикий, пропуск, hatch:9 — очередь из двух яиц целиком: после неё камера, свет и интерфейс как были.
Hud.init()
local Hatch, Fx = mod("Hatch"), mod("Fx")
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local part = tonumber("--ARG") or 0
local e
if part == 9 then
	local cam, light = WS.CurrentCamera, game:GetService("Lighting")
	for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = g.Name ~= "Pops" end end
	cam.CameraType, cam.FieldOfView, cam.CFrame = Enum.CameraType.Custom, 70, CFrame.new(1, 2, 3)
	World.indoors = false World.update(1 / 30)
	local before, open = { light.ClockTime, light.Brightness, light.Ambient, light.Air.Density }, 2
	for _, r in { { s = "frost_jerboa", m = "normal", x = 0, egg = "egg_snow" }, { s = "leaf_pangolin", m = "normal", x = 0, wild = true } } do task.spawn(function() Hatch.show(r) end) end
	task.wait(1) World.update(1 / 30)
	assert(World.indoors and light.Air.Density == 0 and not gui.Camp.Enabled and cam.CameraType == Enum.CameraType.Scriptable, "сцена не началась")
	local t = os.clock()
	task.wait(4) assert(World.indoors, "сцена кончилась без нажатий")
	local touch = Hatch.tap
	while World.indoors and os.clock() - t < 60 do task.wait(0.1) touch() end
	World.update(1 / 30)
	assert(not World.indoors, "сцена не кончилась")
	assert(cam.CameraType == Enum.CameraType.Custom and cam.FieldOfView == 70 and cam.CFrame == CFrame.new(1, 2, 3), "камера не вернулась")
	assert(gui.Camp.Enabled and gui.Over.Enabled and not gui.Pops.Enabled, "интерфейс не вернулся")
	assert(light.ClockTime == before[1] and light.Brightness == before[2] and light.Ambient == before[3] and light.Air.Density == before[4], "свет не вернулся")
	assert(not Rig.root:FindFirstChild("Hatch") and #gui.Hatch:GetDescendants() < 4, "сцена не убрана")
	shot("00_flow", "gui") return done()
end
local function run(sec)
	for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do e:step(1 / 30) Fx.update(1 / 30) World.update(1 / 30) Rig.flush() end
end
local views = { phone = Vector2.new(844, 390), tablet = Vector2.new(1024, 768) }
if string.find("--ARG", "%a") then
	local tail = ""
	for word in string.gmatch("--ARG", "[%a_]+") do if views[word] then env.view, tail = views[word], "_" .. word end end
	Ui.fit()
	for id in string.gmatch("--ARG", "[%a_]+") do
		if PetData.pets[id] then
			e = Hatch.begin({ s = id, m = "normal", x = 0, new = true })
			local T, at = e.time, 0
			for i, want in { T * 0.2, T * 0.4, T * 0.6, T * 0.8, T + 0.9, T + 4 } do
				run(want - at) at = want shot(`h_{id}{tail}_{i}`)
			end
			e:destroy()
		end
	end
elseif part > 0 then
	local ids = {}
	for id, p in PetData.pets do table.insert(ids, { id, p.zone * 10 + p.rarity }) end
	table.sort(ids, function(a, b) return a[2] < b[2] or a[2] == b[2] and a[1] < b[1] end)
	for i = part * 5 - 4, math.min(part * 5, #ids) do
		local id = ids[i][1]
		e = Hatch.begin({ s = id, m = "normal", x = 0, new = i % 2 == 0 })
		local T = e.time
		run(T * 0.2) shot(string.format("%02d_%s_1", i, id), "3d")
		run(T * 0.23) shot(string.format("%02d_%s_2", i, id), "3d")
		run(T * 0.24) shot(string.format("%02d_%s_3", i, id), "3d")
		run(T * 0.33 + 0.9) shot(string.format("%02d_%s_4", i, id))
		e:destroy()
	end
else
	e = Hatch.begin({ s = "void_tarasque", m = "normal", x = 0, new = true, egg = "egg_space" })
	run(0.5) shot("00_egg_a")
	e:tap() run(0.1) e:tap() run(0.06) shot("00_egg_b") run(0.2) e:tap() e:tap() run(0.05) shot("00_egg_c")
	e:tap() run(0.35) e:tap() e:tap() run(0.6) shot("00_egg_d") run(1.4) shot("00_egg_e") e:destroy()
	for id in { egg_snow = 1, egg_pine = 1, egg_crystal = 1, egg_candy = 1, egg_lava = 1, egg_shroom = 1, egg_yeti = 1 } do
		e = Hatch.begin({ s = "storm_wolf", m = "normal", x = 0, egg = id })
		run(0.1) e:tap() e:tap() e:tap() run(0.2) shot("00_shell_" .. id, "3d") e:destroy()
	end
	e = Hatch.begin({ s = "sun_lion", m = "gold", x = 900, new = true, egg = "egg_desert" })
	run(2.6) assert(e.phase == "egg", "яйцо треснуло само") for _ = 1, 6 do e:tap() run(0.3) end shot("00_egg_f") run(9) shot("00_egg_g") e:destroy()
	e = Hatch.begin({ s = "dune_secretary", m = "normal", x = 0, wild = true, new = true })
	run(0.5) e:tap() run(0.4) shot("00_egg_h") e:destroy()
end
return done()
