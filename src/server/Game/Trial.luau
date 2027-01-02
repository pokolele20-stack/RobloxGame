--!strict
-- Админ проходит игру как новичок. Вся его игра лежит внутри того же сохранения, в разделе Trial, и пишется вместе с ним:
-- упал сервер или порвалась связь, она на месте. Проба длится один вход: следующий возвращает свою игру.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Products = require(ReplicatedStorage:WaitForChild("Shared").Products)
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Shop = require(LF.Shop)

local Trial = {}

-- Последний шаг перед записью при выходе: своя игра уходит в Trial, остальные разделы при входе заведутся пустыми.
function Trial.start(all: { [string]: any })
	local mine = PlayerData.deepCopy(all)
	table.clear(all)
	all.Trial = { Go = true, Schema = Config.PlayerData.schemaVersion, Data = mine }
end

function Trial.on(player: Player): boolean
	return player:GetAttribute("Trial") == true
end

-- Зовётся до Watch.Init: метка игрока стоит раньше всех остальных обработчиков загрузки.
function Trial.Init()
	local prepare = PlayerData.prepare
	PlayerData.prepare = function(raw: any, ...: any): (any, string?)
		local held = if type(raw) == "table" and type(raw.Data) == "table" then raw.Data.Trial else nil
		if type(held) == "table" and type(held.Data) == "table" then
			if held.Go == true then
				held.Go = false
			else
				raw.Data, raw.Schema = held.Data, held.Schema
			end
		end
		return (prepare :: any)(raw, ...)
	end
	-- Покупка ждёт своей игры: Roblox повторит чек при следующем входе.
	local buy = PlayerData.ProcessPurchaseAsync
	PlayerData.ProcessPurchaseAsync = function(player: Player, ...: any): any
		return if Trial.on(player) then "failed" else (buy :: any)(player, ...)
	end
	-- У новичка пропусков нет.
	local function bare(player: Player)
		if Trial.on(player) then
			for key in Products.passes do
				player:SetAttribute("Pass_" .. key, false)
			end
		end
	end
	local owns = Shop.OwnsPass
	Shop.OwnsPass = function(player: Player, key: string): boolean
		return not Trial.on(player) and owns(player, key)
	end
	Shop.PassChanged:Connect(bare)
	PlayerData.Loaded:Connect(function(player: Player, profile: any)
		if profile.Data.Trial then
			player:SetAttribute("Trial", true)
			bare(player)
		end
	end)
end

return Trial
