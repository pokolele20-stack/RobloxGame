--!strict
-- Зоны трассы. start — расстояние в studs, с которого зона начинается.
-- Цвета: snow = полотно трассы, side = обочина, prop = главный цвет декора.

export type Zone = {
	id: string,
	start: number,
	coin: number, -- монет за каждые 10 studs пути и за одну монетку
	ground: Color3,
	side: Color3,
	edge: Color3,
	sky: Color3,
	fog: Color3,
	clock: number,
	obstacle: { string },
	scenery: { string },
}

local c = Color3.fromHex

local Zones: { Zone } = {
	{ id = "snow", start = 0, coin = 1, ground = c("EAF6FF"), side = c("BFE4FF"), edge = c("5FB8FF"), sky = c("8FD3FF"), fog = c("CFEBFF"), clock = 13,
		obstacle = { "snowball_rock", "ice_spikes" }, scenery = { "pine_snow", "ice_block", "pine_snow", "rock" } },
	{ id = "pine", start = 1200, coin = 5, ground = c("9BE36A"), side = c("4FB84A"), edge = c("2E8B3D"), sky = c("7CC8FF"), fog = c("BDEBC8"), clock = 14,
		obstacle = { "log", "rock_big" }, scenery = { "pine", "bush", "pine", "rock" } },
	{ id = "crystal", start = 2700, coin = 25, ground = c("CDB8FF"), side = c("8F6BFF"), edge = c("5A36D6"), sky = c("A78BFF"), fog = c("D8C6FF"), clock = 17.3,
		obstacle = { "crystal", "ice_spikes" }, scenery = { "crystal_cluster", "rock", "crystal_cluster" } },
	{ id = "desert", start = 4400, coin = 130, ground = c("FFD98A"), side = c("F2B04E"), edge = c("D9822B"), sky = c("FFC98A"), fog = c("FFE6BF"), clock = 15,
		obstacle = { "cactus", "rock_big" }, scenery = { "palm", "cactus", "rock" } },
	{ id = "candy", start = 6300, coin = 700, ground = c("FFC4E6"), side = c("FF8AC9"), edge = c("E0489D"), sky = c("FFB3E1"), fog = c("FFE0F3"), clock = 12,
		obstacle = { "gumdrop", "candy_cane" }, scenery = { "lollipop", "candy_cane", "gumdrop" } },
	{ id = "lava", start = 8400, coin = 3800, ground = c("6B4A4A"), side = c("3A2529"), edge = c("FF5A1F"), sky = c("FF8A5C"), fog = c("8A3B2C"), clock = 18.1,
		obstacle = { "lava_rock", "obsidian_spire" }, scenery = { "volcano_rock", "obsidian_spire", "lava_rock" } },
	{ id = "shroom", start = 10700, coin = 21000, ground = c("4E8C86"), side = c("27545C"), edge = c("36F2C0"), sky = c("2B3A7A"), fog = c("31507A"), clock = 20,
		obstacle = { "log", "crystal" }, scenery = { "mushroom", "mushroom", "bush" } },
	{ id = "space", start = 13200, coin = 120000, ground = c("4B4F9E"), side = c("2A2C66"), edge = c("FF6BF2"), sky = c("1A1640"), fog = c("2B2260"), clock = 0,
		obstacle = { "satellite", "crystal" }, scenery = { "planet_ring", "crystal_cluster", "satellite" } },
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

function M.byId(id: string): (Zone?, number)
	for i, z in Zones do
		if z.id == id then
			return z, i
		end
	end
	return nil, 0
end

return M
