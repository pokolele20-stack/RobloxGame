--!strict
-- Зоны трассы. start — расстояние в studs, с которого зона начинается.
-- Цвета: snow = полотно трассы, side = обочина, prop = главный цвет декора.

export type Zone = {
	id: string,
	start: number,
	need: number, -- с какой накопленной «Скоростью» мир открывается
	coin: number, -- монет за каждые 25 studs пути и за одну монетку
	ground: Color3,
	side: Color3,
	edge: Color3,
	sky: Color3,
	fog: Color3,
	clock: number,
	special: string, -- pulse | drop | mud | bounce | swing: пятое препятствие мира, модель <мир>_s
	guard: string, -- кто гонится за санями
	guardSize: number, -- его рост
}

local c = Color3.fromHex

local Zones: { Zone } = {
	{ id = "snow", start = 0, need = 0, coin = 1, ground = c("D3E3F1"), side = c("A9D0EE"), edge = c("5FB8FF"), sky = c("8FD3FF"), fog = c("CFEBFF"), clock = 13,
		special = "drop", guard = "yeti_king", guardSize = 30 },
	{ id = "pine", start = 9000, need = 10000, coin = 5, ground = c("9BE36A"), side = c("4FB84A"), edge = c("2E8B3D"), sky = c("7CC8FF"), fog = c("BDEBC8"), clock = 14,
		special = "swing", guard = "forest_leshy", guardSize = 30 },
	{ id = "crystal", start = 19000, need = 1.5e6, coin = 25, ground = c("CDB8FF"), side = c("8F6BFF"), edge = c("5A36D6"), sky = c("A78BFF"), fog = c("D8C6FF"), clock = 17.3,
		special = "pulse", guard = "crystal_dimetrodon", guardSize = 30 },
	{ id = "desert", start = 30000, need = 3e7, coin = 130, ground = c("FFD98A"), side = c("F2B04E"), edge = c("D9822B"), sky = c("FFC98A"), fog = c("FFE6BF"), clock = 15,
		special = "mud", guard = "dune_ammit", guardSize = 30 },
	{ id = "candy", start = 42000, need = 5e8, coin = 700, ground = c("FFC4E6"), side = c("FF8AC9"), edge = c("E0489D"), sky = c("FFB3E1"), fog = c("FFE0F3"), clock = 12,
		special = "bounce", guard = "candy_kraken", guardSize = 34 },
	{ id = "lava", start = 55000, need = 6e9, coin = 3800, ground = c("6B4A4A"), side = c("3A2529"), edge = c("FF5A1F"), sky = c("FF8A5C"), fog = c("8A3B2C"), clock = 18.1,
		special = "pulse", guard = "inferno_dragon", guardSize = 36 },
	{ id = "shroom", start = 69000, need = 5e10, coin = 21000, ground = c("4E8C86"), side = c("27545C"), edge = c("36F2C0"), sky = c("2B3A7A"), fog = c("31507A"), clock = 20,
		special = "bounce", guard = "toxic_hydra", guardSize = 34 },
	{ id = "space", start = 84000, need = 5e11, coin = 120000, ground = c("4B4F9E"), side = c("2A2C66"), edge = c("FF6BF2"), sky = c("1A1640"), fog = c("2B2260"), clock = 0,
		special = "drop", guard = "void_tarasque", guardSize = 36 },
}

local M = {}
M.list = Zones

function M.indexAt(d: number): number
	local best = 1
	for i, z in Zones do
		if d >= z.start then
			best = i
		end
	end
	return best
end

-- До 25.12.2026 миры были короче. Старое расстояние переводится в новое: та же доля того же мира.
local OLD = { 0, 5000, 11500, 19500, 29000, 40000, 52000, 65500 }
function M.moved(d: number): number
	for i = #OLD, 1, -1 do
		if d >= OLD[i] then
			local long = if OLD[i + 1] then (Zones[i + 1].start - Zones[i].start) / (OLD[i + 1] - OLD[i]) else 1.1
			return math.floor(Zones[i].start + (d - OLD[i]) * long)
		end
	end
	return d
end

-- До 26.12.2026 пороги были ниже. Кто уже набрал на мир, получает «Скорость» до нового порога: начинать оттуда можно по-прежнему.
local NEEDS = { 0, 10000, 600000, 1.5e7, 3e8, 5.5e9, 6.5e10, 8e11 }
function M.lifted(speed: number): number
	local best = 1
	for i, need in NEEDS do
		if speed >= need then
			best = i
		end
	end
	return math.max(speed, Zones[best].need)
end

-- До какого мира хватает «Скорости»: его ворота откроются.
function M.ready(speed: number): number
	local best = 1
	for i, z in Zones do
		if speed >= z.need then
			best = i
		end
	end
	return best
end

-- Из какого мира можно начинать заезд: до него игрок уже доезжал сам, и «Скорости» на него хватает.
function M.from(speed: number, best: number): number
	return math.min(M.ready(speed), M.indexAt(best))
end

-- Откуда на самом деле едем. На лес уже хватает, а доехать ещё не вышло: половина значит «перед воротами следующего мира» (Balance.startAt).
-- Только для леса: первый новый мир должен быть у игрока до десятой минуты.
function M.launch(speed: number, best: number): number
	return if best < Zones[2].start and M.ready(speed) >= 2 then 1.5 else M.from(speed, best)
end

function M.byId(id: string): (Zone?, number)
	for i, z in Zones do
		if z.id == id then
			return z, i
		end
	end
	return nil, 0
end

return M
