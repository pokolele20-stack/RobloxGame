--!strict
-- Журнал ошибок с экранов игроков: текст и сколько раз, по версии места. Имён и номеров игроков в нём нет. Читать: tools/roblox/faults.sh.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)

local MOST = 60 -- разных ошибок на версию
local Faults = {}
local fresh: { [string]: number } = {}

function Faults.note(text: string)
	fresh[text] = (fresh[text] or 0) + 1
end
function Faults.merge(old: { [string]: number }?, new: { [string]: number }): { [string]: number }
	local out, many = old or {}, 0
	for _ in out do
		many += 1
	end
	for text, times in new do
		if out[text] or many < MOST then
			many += if out[text] then 0 else 1
			out[text] = (out[text] or 0) + times
		end
	end
	return out
end
local function flush()
	if next(fresh) == nil then
		return
	end
	local new = fresh
	fresh = {}
	pcall(function() -- не записалось: игре это не мешает
		DataStoreService:GetDataStore("Faults_1"):UpdateAsync(tostring(game.PlaceVersion), function(old: any)
			return Faults.merge(old, new)
		end)
	end)
end
function Faults.Init()
	Net.Listen("Fault", { rate = { burst = 6, perSecond = 0.1 }, args = { Net.T.string(400) }, handler = function(_: Player, text: string)
		Faults.note(text)
	end })
	task.spawn(function()
		while true do
			task.wait(60)
			flush()
		end
	end)
	game:BindToClose(flush)
end
return Faults
