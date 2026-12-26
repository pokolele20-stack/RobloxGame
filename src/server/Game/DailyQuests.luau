--!strict
-- Три задания на сутки (UTC). Набор одинаков для всех, меняется в полночь.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestPool = require(Shared.QuestPool)
local Eggs = require(Shared.Eggs)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Inventory = require(ServerScriptService:WaitForChild("LihFolk").Inventory)
local P = require(script.Parent.Profile)
local Journey = require(script.Parent.Journey)

local Q = {}

function Q.refresh(data: P.Data): boolean
	local day = math.floor(os.time() / 86400)
	if data.Quests.Day == day then
		return false
	end
	local list = {}
	for _, quest in QuestPool.forDay(day) do
		table.insert(list, { id = quest.id, goal = quest.goal, have = 0, claimed = false })
	end
	data.Quests = { Day = day, List = list }
	return true
end

function Q.report(player: Player, kind: string, amount: number)
	local data = P.get(player)
	if not data then
		return
	end
	Journey.report(player, kind, amount)
	Q.refresh(data)
	for _, row in data.Quests.List do
		if QuestPool.byId[row.id].kind == kind and row.have < row.goal then
			row.have = if QuestPool.byId[row.id].best then math.max(row.have, amount) else row.have + amount
			row.have = math.min(row.goal, math.floor(row.have))
		end
	end
	P.changed(player)
end

function Q.Init()
	Net.Handle("Quest.Claim", {
		rate = { burst = 4, perSecond = 2 },
		args = { Net.T.integer(1, 3) },
		handler = function(player: Player, slot: number)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			if Q.refresh(data) then
				P.changed(player)
				return Net.fail("NotComplete")
			end
			local row = data.Quests.List[slot]
			if not row or row.have < row.goal then
				return Net.fail("NotComplete")
			end
			if row.claimed then
				return Net.fail("AlreadyClaimed")
			end
			local reward = QuestPool.byId[row.id].reward
			row.claimed = true
			local item = Eggs.fit(reward.item, Zones.indexAt(data.Best))
			Inventory.Add(player, item, reward.count, { force = true })
			P.changed(player)
			return Net.ok({ item = item, count = reward.count })
		end,
	})
end

return Q
