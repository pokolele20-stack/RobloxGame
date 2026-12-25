--!strict
-- Горки: по две на мир, на постоянных местах. Подъём, гребень, полёт с обрыва и посадка на скат. Чистый Luau.
-- Высота горки это высота самой дороги (Track.curve), поэтому по ней сами едут и сани, и звери, и хранитель, и сервер.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)

-- a: начало подъёма, crest: гребень, lip: край обрыва, land: место посадки, foot: конец ската. high: высота гребня, drop: сколько падают.
export type Hill = { id: number, zone: number, a: number, crest: number, lip: number, land: number, foot: number, high: number, drop: number, from: number, to: number }

local M = {}
M.AT = { 0.4, 0.78 } -- доля длины мира
M.FLY = 1.3 -- секунд полёта
M.UP, M.DOWN = 0.7, 1.4 -- ход на подъёме и после гребня
local LAST = 14000 -- длина последнего мира

M.list = {} :: { Hill }
local near: { [number]: Hill } = {} -- по километрам
for zone, z in Zones.list do
	local stop = if Zones.list[zone + 1] then Zones.list[zone + 1].start else z.start + LAST
	for _, part in M.AT do
		local function even(d: number): number -- точки горки лежат на стыках плит дороги
			return math.round(d / 20) * 20
		end
		local a = even(z.start + (stop - z.start) * part)
		local v = Balance.paceAt(a)
		local crest = even(a + v * 1.45)
		local lip = crest + 20
		local land = even(lip + v * 1.2 * M.FLY)
		local foot = even(land + v * 0.4)
		-- Падают с тем же ускорением, что и в прыжке; скат продолжает их путь и выпрямляется.
		local high = math.min(90, v * 0.85)
		local drop = high * (land - lip) / (foot - lip)
		local h: Hill = { id = #M.list + 1, zone = zone, a = a, crest = crest, lip = lip, land = land, foot = foot, high = high, drop = drop, from = a - v * 1.3, to = foot + v * 1.3 }
		table.insert(M.list, h)
		for k = math.floor(h.from / 1000), math.floor(h.to / 1000) do
			near[k] = h
		end
	end
end

-- Горка, чьё место (вместе с разгоном и отдыхом после) занимает d.
function M.at(d: number): Hill?
	local h = near[d // 1000]
	return if h and d >= h.from and d <= h.to then h else nil
end
-- Горка, чьё место задевает отрезок от d до stop.
function M.over(d: number, stop: number): Hill?
	for _, h in M.list do
		if h.to > d then
			return if h.from < stop then h else nil
		end
	end
	return nil
end
-- Дороги под санями нет.
function M.flying(d: number): boolean
	local h = near[d // 1000]
	return h ~= nil and d > h.lip and d < h.land
end

-- Фаза полёта для позы: -1..0 разбег у края, 0..1 в воздухе, 1..2 посадка. Вне горки nil.
function M.tau(d: number): number?
	local h = near[d // 1000]
	if not h then
		return nil
	end
	local fly = h.land - h.lip
	if d < h.lip then
		local tau = (d - h.lip) / (fly * 0.22)
		return if tau > -1 then tau else nil
	elseif d <= h.land then
		return (d - h.lip) / fly
	end
	local tau = 1 + (d - h.land) / (fly * 0.3)
	return if tau < 2 then tau else nil
end
-- Насколько зверь или сани сейчас лезут вверх: 0..1, плавно с обоих концов.
function M.climb(d: number): number
	local h = near[d // 1000]
	if not h or d <= h.a or d >= h.crest then
		return 0
	end
	local u = (d - h.a) / (h.crest - h.a)
	return math.min(1, u / 0.25, (1 - u) / 0.2)
end

-- Размеры, под которые вылеплены модели горок мира: первая горка мира. up: от подножия до обрыва, high: высота обрыва,
-- fly: длина полёта, low и down: высота и длина ската после посадки.
function M.size(zone: number): { up: number, high: number, fly: number, low: number, down: number }
	local h = M.list[zone * 2 - 1]
	return { up = h.lip - h.a, high = h.high, fly = h.land - h.lip, low = h.high - h.drop, down = h.foot - h.land }
end

-- Насколько дорога поднята горкой.
function M.height(d: number): number
	local h = near[d // 1000]
	if not h or d <= h.a or d >= h.foot then
		return 0
	elseif d < h.crest then
		local u = (d - h.a) / (h.crest - h.a)
		-- Первая треть загибается вверх, последняя выпрямляется, между ними ровный наклон.
		local top = 1 - 0.3 / 2 - 0.3 / 2
		local y = if u < 0.3 then u * u / 0.6 elseif u < 0.7 then u - 0.15 else 0.55 + (u - 0.7) - (u - 0.7) ^ 2 / 0.6
		return h.high * y / top
	elseif d <= h.lip then
		return h.high
	elseif d < h.land then
		local u = (d - h.lip) / (h.land - h.lip)
		return h.high - h.drop * u * u
	end
	local u = (h.foot - d) / (h.foot - h.land)
	return (h.high - h.drop) * u * u
end

-- Во сколько раз горка меняет ход саней.
function M.pace(d: number): number
	local h = near[d // 1000]
	if not h or d < h.a or d > h.foot then
		return 1
	end
	return if d < h.crest then M.UP else M.DOWN
end

return M
