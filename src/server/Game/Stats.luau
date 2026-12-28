--!strict
-- Аналитика Roblox: где уходит новичок и сколько едут. Смотреть в Creator Hub: Analytics, Funnels и Custom.
-- Шаги видны по самим данным, поэтому отмечать их в каждом месте игры не нужно. Пропущенный шаг Roblox считает пройденным.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zones = require(ReplicatedStorage:WaitForChild("Shared").Zones)
local P = require(script.Parent.Profile)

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
	{ "Treadmill", function(data)
		return data.Settings.mill == true
	end },
	{ "Pet trained", function(data)
		return (data.Did.drill or 0) >= 1
	end },
	{ "Bought an upgrade", function(data)
		return data.Tread >= 2 or next(data.Up) ~= nil or data.Sled ~= "sled_start"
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
	pcall((AnalyticsService :: any)[method], AnalyticsService, player, ...)
end

function Stats.look(player: Player, data: P.Data)
	-- Кто играл до появления отметок, новичком не считается.
	if data.Road == 0 and data.Runs > 0 then
		data.Road = #Stats.ROAD
	end
	for i = data.Road + 1, #Stats.ROAD do
		if Stats.ROAD[i][2](data) then
			data.Road = i
			log("LogOnboardingFunnelStepEvent", player, i, Stats.ROAD[i][1])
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
