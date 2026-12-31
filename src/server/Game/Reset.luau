--!strict
-- Полный сброс прогресса и возврат из копии. Здесь только работа с самим сохранением, без ожиданий: зовёт её Admin, когда игрок уже выходит.
-- Счёт покупок, чеки (они в Meta), пропуска, отметки сторожа и коды лежат в других разделах, их сброс не трогает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetData = require(ReplicatedStorage:WaitForChild("Shared").PetData)
local P = require(script.Parent.Profile)

local Reset = {}
Reset.PARTS = { "speed", "coins", "pets", "rebirths", "all" }

-- Остаётся и при полном сбросе. Post: иначе морж отдал бы второе яйцо. Packs: иначе набор выдался бы заново (Store.top). Calls: оплаченные зовы.
local KEEP = { "Post", "Early", "Packs", "Calls", "FreeRevive", "YetiEvent", "Offered", "Road", "Tag" }
local SETTINGS = { "music", "sound", "ru", "en", "duel_off", "snow_off" }

-- Сколько питомцев ушло. Упряжка остаётся из тех, кто не ушёл.
function Reset.pets(data: P.Data): number
	local gone = 0
	for uid, pet in data.Pets do
		if not PetData.dear(pet) then
			data.Pets[uid] = nil
			gone += 1
		end
	end
	Reset.crew(data)
	return gone
end
-- Кого больше нет, тот не в упряжке.
function Reset.crew(data: P.Data)
	for i = #data.Team, 1, -1 do
		if not data.Pets[data.Team[i]] then
			table.remove(data.Team, i)
		end
	end
end

function Reset.wipe(all: { [string]: any })
	local was, now = all.Game :: P.Data, P.default()
	for _, name in KEEP do
		(now :: any)[name] = (was :: any)[name]
	end
	for _, name in SETTINGS do
		now.Settings[name] = was.Settings[name]
	end
	Reset.pets(was)
	now.Pets, now.Team = was.Pets, was.Team
	for _, pet in now.Pets do
		now.Index[`{pet.s}:{pet.m}`] = true
	end
	now.Unknown = if was.Unknown and was.Unknown.Pets then { Pets = was.Unknown.Pets } else nil -- среди них может быть купленный, которого этот сервер не знает
	all.Game = now
	table.clear(all.Currency.Balances)
	table.clear(all.Inventory.Stacks)
	all.Daily.Streak = 0 -- LastDay остаётся: сегодняшний подарок второй раз не взять
end

-- copy: прежние разделы сохранения. Что получено за Robux и на ивенте уже после сброса, остаётся.
function Reset.back(all: { [string]: any }, copy: { [string]: any })
	local now, old = all.Game :: P.Data, copy.Game :: P.Data
	for _, name in KEEP do
		(old :: any)[name] = (now :: any)[name]
	end
	for uid, pet in now.Pets do
		if PetData.dear(pet) and not old.Pets[uid] then
			old.Pets[uid] = pet
		end
	end
	for _, name in { "Game", "Currency", "Inventory", "Leaderboards" } do
		all[name] = copy[name]
	end
	all.Daily.Streak = copy.Daily.Streak
	-- Разовые переводы старых сохранений (Watch.loaded), которых копия не видела, пройдут при следующем входе.
	for name, done in all.Watch do
		if done == true and copy.Watch[name] ~= true then
			all.Watch[name] = nil
		end
	end
end

return Reset
