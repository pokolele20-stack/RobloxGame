-- Дальний план сцены вылупления: предметы мира слоями вокруг точки взгляда. Рисует tools/ui/pano.mjs, в игру идут готовые картинки.
local LAYERS = { -- предметы, сколько, расстояние, рост от и до
	snow = { { "mount_a mount_b", 9, 420, 90, 190 }, { "snow_big snow_a", 13, 230, 34, 62 }, { "snow_a snow_b snow_a snow_c", 26, 130, 18, 34 }, { "snow_b snow_c snow_s", 15, 74, 7, 14 } },
	pine = { { "mount_a mount_b", 8, 440, 80, 160 }, { "pine_a pine_big", 22, 220, 44, 80 }, { "pine_a pine_b pine_a", 28, 130, 26, 46 }, { "pine_b pine_c pine_s", 15, 74, 7, 15 } },
	crystal = { { "mount_b mount_a", 7, 430, 80, 150 }, { "crystal_big crystal_a", 13, 230, 50, 110 }, { "crystal_a crystal_b", 20, 130, 20, 48 }, { "crystal_b crystal_c crystal_s", 14, 74, 8, 16 } },
	desert = { { "desert_big mount_b", 7, 430, 80, 150 }, { "desert_big desert_a", 10, 230, 36, 84 }, { "desert_a desert_b", 17, 130, 16, 34 }, { "desert_b desert_c desert_s", 12, 74, 7, 14 } },
	candy = { { "candy_big mount_a", 8, 420, 80, 150 }, { "candy_big candy_a", 13, 230, 44, 88 }, { "candy_a candy_b", 21, 130, 20, 40 }, { "candy_b candy_c candy_s", 14, 74, 8, 15 } },
	lava = { { "lava_big mount_a mount_b", 8, 420, 90, 180 }, { "lava_big lava_a", 12, 230, 40, 84 }, { "lava_a lava_b", 20, 130, 18, 40 }, { "lava_b lava_c lava_s", 14, 74, 8, 15 } },
	shroom = { { "mount_a mount_b", 7, 430, 80, 140 }, { "shroom_big shroom_a", 14, 230, 54, 110 }, { "shroom_a shroom_b", 22, 130, 22, 50 }, { "shroom_b shroom_c shroom_s", 15, 74, 8, 16 } },
	space = { { "mount_b space_big", 8, 420, 70, 150 }, { "space_big space_a", 12, 230, 40, 90 }, { "space_a space_b", 19, 130, 18, 40 }, { "space_b space_c space_s", 13, 74, 7, 14 } },
}
local Zones = require(Shared.Zones)
for k, zone in Zones.list do
	if "--ARG" ~= "" and not string.find("--ARG", zone.id, 1, true) then continue end
	local box, dice = Instance.new("Folder"), Random.new(k * 7 + 3)
	box.Parent = Rig.root
	for row, l in LAYERS[zone.id] do
		local ids = string.split(l[1], " ")
		for i = 1, l[2] do
			local a = math.rad(-72 + 144 * (i - 0.5 + dice:NextNumber(-0.35, 0.35)) / l[2])
			local far, tall = l[3] * dice:NextNumber(0.9, 1.15), dice:NextNumber(l[4], l[5])
			-- За спиной зверя ниже: силуэт читается на небе.
			tall *= 0.62 + 0.38 * math.min(1, math.abs(a) / 0.45)
			Rig.static(ids[dice:NextInteger(1, #ids)], tall, CFrame.new(math.sin(a) * far, -1 - tall * 0.03, -math.cos(a) * far) * CFrame.Angles(0, dice:NextNumber(0, 6.28), 0), nil, box)
		end
	end
	WS.CurrentCamera.CFrame = CFrame.new(0, 8, 0)
	Rig.flush()
	shot("pano_" .. zone.id, "3d")
	box:Destroy()
end
return done()
