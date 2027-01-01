--!strict
-- Обучение новичка на сервере: первый ящик, который он привозит всегда, доплата на первое улучшение и отметка «погладил».
-- Ящик и доплата выдаются один раз, отметки лежат в сохранении (Did.crate, Did.aid). Остальные дела считают те, кто их делает (P.did).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Balance = require(ReplicatedStorage:WaitForChild("Shared").Balance)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Currency = require(ServerScriptService:WaitForChild("LihFolk").Currency)
local P = require(script.Parent.Profile)

local First = {}

-- Положен ли ящик за этот заезд. Кто уже получил вещь в подарок (Decor, op = gift), второго не получает.
function First.crate(data: P.Data): boolean
	return data.Intro and P.novice(data) and data.Did.crate == nil and not data.Yard.Gift
end
function First.brought(data: P.Data)
	data.Did.crate, data.Yard.Gift = 1, true
end

-- Самое дешёвое улучшение, которое ещё можно купить.
local function cheapest(data: P.Data): number?
	local tread = Balance.treadmills[data.Tread + 1]
	local low: number? = if tread then tread.cost else nil
	for id, up in Balance.upgrades do
		local n = data.Up[id] or 0
		if n < up.max then
			low = math.min(low or math.huge, Balance.upgradeCost(id, n))
		end
	end
	return low
end
-- Шаг «прокачка» закрывает покупка, поэтому на неё должно хватать.
local function aid(player: Player)
	local data = P.get(player)
	local low = data and cheapest(data)
	if not data or not low or not P.novice(data) or data.Did.aid or data.Did.up or data.Runs < 2 then
		return
	end
	local short = low - (Currency.Get(player, "Coins") or 0)
	if short > 0 then
		data.Did.aid = 1
		Currency.Add(player, "Coins", math.ceil(short), "first")
		P.changed(player)
	end
end

function First.Init()
	Net.Listen("First.Aid", { rate = { burst = 3, perSecond = 0.5 }, args = {}, handler = aid })
	-- Поглаживание видно только на экране игрока. Отметка силы и монет не даёт, она лишь закрывает шаг.
	Net.Listen("First.Pet", { rate = { burst = 3, perSecond = 0.5 }, args = {}, handler = function(player: Player)
		local data = P.get(player)
		if data and data.Intro then
			P.did(player, "pet")
		end
	end })
end

return First
