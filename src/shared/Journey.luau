--!strict
-- «Путь каюра»: одна ближайшая цель всегда на экране, награда приходит сразу.
-- kind: far — рекорд заезда, wild — диких зверей поймано, tread / sled / rebirth / level / index — достигнутый уровень, остальное — счётчики.
local PetData = require(script.Parent.PetData)

export type Step = { kind: string, goal: number, item: string?, count: number?, runs: number? } -- runs: монет как за столько лучших заездов

local function item(kind: string, goal: number, id: string, count: number?): Step
	return { kind = kind, goal = goal, item = id, count = count or 1 }
end
local function coins(kind: string, goal: number, runs: number): Step
	return { kind = kind, goal = goal, runs = runs }
end

local J = {}
-- Эти дела считаются с первого дня, а не с той минуты, когда до них дошла цель: пойманного раньше зверя второй раз ловить не просим.
J.EVER = { drill = true, wild = true, fuse = true, event = true } :: { [string]: boolean }
J.steps = {
	coins("hatch", 1, 1), item("drill", 1, "treat"), coins("far", 2500, 1), item("sled", 2, "treat"), item("wild", 1, "egg_snow"), coins("tread", 2, 2),
	item("near", 10, "potion_coins"), item("far", 9000, "egg_pine"), item("hatch", 4, "treat", 2), coins("up", 3, 3), item("level", 5, "egg_pine"),
	item("rebirth", 1, "egg_pine", 2), coins("far", 13500, 4), item("combo", 8, "potion_speed"), item("tread", 3, "treat", 2), item("sled", 3, "potion_luck"),
	item("far", 19000, "egg_crystal", 2), item("wild", 4, "treat", 3), coins("smash", 25, 5), item("index", 8, "egg_crystal", 2), item("fuse", 1, "potion_luck"),
	item("rebirth", 2, "egg_crystal", 2), item("event", 1, "tuft"), coins("far", 24000, 6), item("trade", 3, "potion_coins", 2), item("sled", 4, "treat", 4),
	item("far", 30000, "egg_desert", 2), coins("tread", 4, 8), item("level", 12, "egg_desert", 2), item("wild", 10, "potion_luck", 2), item("rebirth", 4, "egg_yeti"),
	item("index", 14, "treat", 5), coins("sled", 5, 10), item("far", 42000, "egg_candy", 3), item("combo", 20, "potion_coins", 3), item("hatch", 60, "egg_yeti", 2),
	coins("tread", 5, 12), item("sled", 6, "treat", 6), item("far", 55000, "egg_lava", 3), item("rebirth", 8, "tuft", 2), item("wild", 30, "egg_lava", 3),
	item("index", 24, "egg_yeti", 3), item("far", 69000, "egg_shroom", 3), item("sled", 8, "potion_luck", 5), item("far", 84000, "egg_space", 3), item("level", 20, "egg_space", 3),
	item("index", PetData.FREE, "egg_yeti", 10),
} :: { Step }

-- Призы альбома за число видов.
J.album = { { at = 10, item = "egg_yeti", count = 1 }, { at = 20, item = "egg_yeti", count = 3 }, { at = 30, item = "potion_luck", count = 10 }, { at = PetData.FREE, item = "egg_space", count = 10 } }

return J
