-- Самые большие звери у своих дорожек не выталкивают игрока с его дорожки, из прохода и от гнёзд. Настоящий лагерь. shove:1
local Bodies, Plots, DT = mod("Bodies"), require(Shared.Plots), 1 / 60
World.init() Hud.init() Windows.init() Camp.build() World.zone(1)
root.Anchored = false
-- Где стоят звери, узнаём по самим вызовам: внутри каждого игрока обязано сдвинуть, иначе проверка ничего не проверяет.
local seen, put = {}, Bodies.put
Bodies.put = function(rig, at) seen[rig] = at put(rig, at) end
local BIG = {
	"astral_leviathan:rainbow:20,inferno_dragon:rainbow:20,toxic_hydra:rainbow:20,nebula_quetzal:rainbow:20,sun_lion:rainbow:20,night_panther:rainbow:20",
	"void_tarasque:rainbow:9999,yeti_king:rainbow:9999,crystal_dragon:rainbow:9999,sand_moloch:rainbow:9999,grove_tortoise:rainbow:9999,frost_narwhal:rainbow:9999",
	"void_tarasque:rainbow:9999", "yeti_king:rainbow:9999,void_tarasque:rainbow:9999",
}
for n, list in BIG do
	for plot = 1, 2 do
		local attrs = { Plot = plot, Team = list, Nests = "", NestSlots = 6, Tread = 4, Sled = "sled_start", Rebirths = 0, Running = false, Home = "" }
		for k, v in attrs do me.attrs[k] = v end
		root.CFrame = Plots.spawn(plot)
		for _ = 1, 60 do Camp.update(DT, true) Bodies.step(DT, false) end
		local worst, where = 0, ""
		local function stand(name, cf)
			root.CFrame = cf * CFrame.new(0, 3, 0)
			local from = root.Position
			for _ = 1, 30 do Camp.update(DT, true) Bodies.step(DT, true) end
			local d = (root.Position - from).Magnitude
			if d > worst then worst, where = d, name end
		end
		for z = -5, 9, 2 do stand("дорожка " .. z, Plots.mill(plot) * CFrame.new(0, 0, z)) end
		for z = -30, 66, 8 do stand("проход " .. z, Plots.frame(plot) * CFrame.new(-Plots.side(plot) * Plots.AISLE, 0, z)) end
		for i = 1, 6 do stand("гнездо " .. i, Plots.nest(plot, i) * CFrame.new(0, 0, -6)) end
		local calm, still, count = worst, 0, 0
		table.clear(seen) root.CFrame = Plots.deck(plot) * CFrame.new(0, 3, 0) Camp.update(DT, true) Bodies.step(DT, false)
		for _, at in table.clone(seen) do
			worst = 0 stand("", CFrame.new(at.Position)) count += 1
			if worst < 0.5 then still += 1 end
		end
		worst = calm
		print(`{if count > 0 and still == 0 then "ok  " else "FAIL"} зверей {count}, внутри которых игрока не сдвинуло: {still}`)
		print(`{if worst < 0.01 then "ok  " else "FAIL"} упряжка {n}, участок {plot}: сдвинуло на {math.floor(worst * 100) / 100} {where}`)
	end
end
return "[]"
