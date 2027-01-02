--!strict
-- Аналитика Roblox: где уходит новичок и сколько едут. Смотреть в Creator Hub: Analytics, Funnels и Custom.
-- Шаги видны по самим данным, поэтому отмечать их в каждом месте игры не нужно. Пропущенный шаг Roblox считает пройденным.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage:WaitForChild("Shared").Zones)
local P = require(script.Parent.Profile)
local Trial = require(script.Parent.Trial)

local Stats = {}

Stats.ROAD = {
	{ "Joined", function()
		return true
	end },
	{ "First chase done", function(data)
		return data.Intro
	end },
	{ "First egg opened", function(data)
		return data.Hatched >= 1
	end },
	{ "First own race", function(data)
		return data.Runs >= 2
	end },
	{ "Petted a pet", function(data)
		return (data.Did.pet or 0) >= 1
	end },
	{ "Rode a pet", function(data)
		return (data.Did.ride or 0) >= 1
	end },
	{ "Built in the yard", function(data)
		return (data.Did.put or 0) >= 1
	end },
	{ "Bought an upgrade", function(data)
		return data.Tread >= 2 or next(data.Up) ~= nil or data.Sled ~= "sled_start"
	end },
	{ "Pet trained", function(data)
		return (data.Did.drill or 0) >= 1
	end },
	{ "Second egg opened", function(data)
		return data.Hatched >= 2
	end },
	{ "Third race", function(data)
		return data.Runs >= 4
	end },
	{ "Forest gate opened", function(data)
		return data.World >= 2
	end },
	{ "Reached the Forest", function(data)
		return data.Best >= Zones.list[2].start
	end },
	{ "First rebirth", function(data)
		return data.Rebirths >= 1
	end },
	{ "Reached the Crystals", function(data)
		return data.Best >= Zones.list[3].start
	end },
	{ "First balloon", function(data)
		return data.Trek.Gone >= 1
	end },
	{ "First building", function(data)
		return data.Trek.Step >= 1
	end },
} :: { { any } }

-- Событие не дошло: игре это не мешает.
local function log(method: string, player: Player, ...: any)
	if Trial.on(player) then
		return
	end
	pcall((AnalyticsService :: any)[method], AnalyticsService, player, ...)
end

-- В сохранении лежит номер шага плюс NEW. Меньше NEW: путь до обучения в шесть шагов, номера в нём были другие.
local NEW = 40
local OLD = { 1, 2, 3, 4, 10, 10, 10, 11 } -- старый номер → новый, дальше все сдвинуты на три
function Stats.look(player: Player, data: P.Data)
	local last = #Stats.ROAD
	-- Кто играл до появления отметок, новичком не считается.
	if data.Road == 0 and data.Runs > 0 then
		data.Road = NEW + last
	elseif data.Road < NEW then
		data.Road = NEW + (if data.Road == 0 then 0 else OLD[data.Road] or math.min(last, data.Road + 3))
	end
	local novice = P.novice(data)
	for i = data.Road - NEW + 1, last do
		if Stats.ROAD[i][2](data) then
			data.Road = NEW + i
			log("LogOnboardingFunnelStepEvent", player, i, Stats.ROAD[i][1])
		elseif novice and i <= 9 then
			break -- обучение идёт по порядку: сделанное раньше срока ждёт своего шага, иначе пропущенные пропали бы из воронки
		end
	end
end

function Stats.ride(player: Player, meters: number, from: number)
	log("LogCustomEvent", player, "Race distance", meters, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "World " .. from })
end

-- Шар вернулся или построена ступень: сколько и что.
function Stats.trek(player: Player, what: string, value: number, field: string)
	log("LogCustomEvent", player, what, value, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = field })
end
-- Счёт по игрокам: открыл приглашение, пришёл по нему, поехал вдвоём.
function Stats.event(player: Player, name: string)
	log("LogCustomEvent", player, name, 1)
end

return Stats
