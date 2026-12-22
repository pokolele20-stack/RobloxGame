--!strict
-- Все формулы игры в одном месте. Чистый Luau: тот же файл гоняет симулятор темпа в tools/test.
local Zones = require(script.Parent.Zones)
local PetData = require(script.Parent.PetData)

local B = {}

-- Скорость ------------------------------------------------------------------
B.LEAD_START = 110 -- на сколько studs йети позади на старте
B.LEAD_MAX = 150
B.TRACK_HALF = 27 -- половина ширины трассы
B.RUN_TRAIN = 4 -- в заезде тренировка идёт в 4 раза быстрее
B.PASSIVE = 1
B.OFFLINE_CAP = 8 * 3600
B.OFFLINE_RATE = 0.5
B.MAX_STAT = 1e15

-- Крейсерская скорость саней (studs/с) от накопленной «Скорости».
function B.cruise(speed: number, runners: number): number
	return (64 + 12.2 * math.log10(1 + speed / 40)) * (1 + 0.006 * runners)
end

-- Скорость йети на расстоянии d.
function B.yetiPace(d: number): number
	return 60 + d * 0.0125
end

-- Дорожки: множитель тренировки и цена.
B.treadmills = {
	{ id = 1, mult = 1, cost = 0, color = "9FB4CC", glow = "7FE3FF" },
	{ id = 2, mult = 2, cost = 500, color = "5FC96B", glow = "C8FF5C" },
	{ id = 3, mult = 4, cost = 15000, color = "4A9BFF", glow = "5CF0FF" },
	{ id = 4, mult = 8, cost = 300000, color = "9A5CFF", glow = "FF8AF0" },
	{ id = 5, mult = 16, cost = 4e6, color = "FF7A2B", glow = "FFE04A" },
	{ id = 6, mult = 32, cost = 6e7, color = "E8364F", glow = "FFB347" },
	{ id = 7, mult = 64, cost = 1e9, color = "FFC928", glow = "FFFFFF" },
	{ id = 8, mult = 128, cost = 2e10, color = "2A2466", glow = "FF6BF2" },
}

-- Улучшения саней за монеты.
B.upgrades = {
	runners = { max = 25, base = 60, growth = 1.9 },
	bumper = { max = 4, base = 500, growth = 14 },
	magnet = { max = 10, base = 120, growth = 3.2 },
	nitro = { max = 10, base = 150, growth = 3.4 },
	basket = { max = 4, base = 900, growth = 16 },
} :: { [string]: { max: number, base: number, growth: number } }
B.UPGRADE_ORDER = { "runners", "bumper", "magnet", "nitro", "basket" }

function B.upgradeCost(id: string, level: number): number
	local u = B.upgrades[id]
	return math.floor(u.base * u.growth ^ level)
end

-- Перерождение.
function B.rebirthNeed(rebirths: number): number
	return math.floor(4000 * 7 ^ rebirths)
end
function B.rebirthMult(rebirths: number): number
	return 1 + 0.3 * rebirths
end
function B.teamSlots(rebirths: number, packLeader: boolean): number
	local slots = 3
	for _, need in { 1, 3, 6, 10, 15 } do
		if rebirths >= need then
			slots += 1
		end
	end
	return if packLeader then slots + 2 else slots
end

B.NEST_SLOTS = 3
B.NEST_SLOTS_PASS = 6
B.PET_CAP = 150
B.PET_CAP_PASS = 400
B.FUSE_COUNT = 4

function B.teamPower(team: { { s: string, m: string } }): number
	local sum = 0
	for _, pet in team do
		sum += PetData.power(pet.s, pet.m)
	end
	return math.max(1, sum)
end

-- Прирост «Скорости» в секунду без ускорителей.
function B.trainRate(teamPower: number, treadmill: number, rebirths: number): number
	return teamPower * B.treadmills[treadmill].mult * B.rebirthMult(rebirths)
end

-- Монеты за путь от 0 до d (без множителей).
function B.distanceCoins(d: number): number
	local total = 0
	for i, z in Zones.list do
		local stop = if Zones.list[i + 1] then Zones.list[i + 1].start else math.huge
		if d <= z.start then
			break
		end
		total += (math.min(d, stop) - z.start) / 10 * z.coin
	end
	return math.floor(total)
end

-- Параметры саней в заезде.
export type RunStats = { speed: number, cruise: number, shields: number, magnet: number, nitro: number, basket: number }
function B.runStats(speed: number, up: { [string]: number }): RunStats
	return {
		speed = speed,
		cruise = B.cruise(speed, up.runners or 0),
		shields = up.bumper or 0,
		magnet = 5 + 1.6 * (up.magnet or 0),
		nitro = 1.6 + 0.12 * (up.nitro or 0),
		basket = 1 + (up.basket or 0),
	}
end

-- Наибольшее честное расстояние за t секунд (для проверки на сервере).
function B.maxDistance(stats: RunStats, t: number): number
	return stats.cruise * 1.6 * t + 160
end

-- Подарки за время в игре: секунды с начала сессии.
B.gifts = {
	{ at = 120, kind = "coins", amount = 1 },
	{ at = 300, kind = "egg", amount = 1 },
	{ at = 600, kind = "potion_speed", amount = 1 },
	{ at = 900, kind = "coins", amount = 3 },
	{ at = 1500, kind = "egg", amount = 2 },
	{ at = 2100, kind = "potion_coins", amount = 1 },
	{ at = 3000, kind = "potion_luck", amount = 1 },
	{ at = 3900, kind = "egg", amount = 3 },
}

B.POTION_SECONDS = 900

return B
