--!strict
-- Стройка во дворе: поставить, купить, сдвинуть, убрать, вернуть расстановку. Место проверяет та же Decor.free, что и на экране.
-- Каждый меняет только свой двор: чужого в запросе нет. Соседи видят расстановку в атрибуте Decor (Profile.publish).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Decor)
local Land = require(Shared.Yard)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local RateLimit = require(ReplicatedStorage.LihFolk.RateLimit)
local PlayerData = require(ServerScriptService:WaitForChild("LihFolk").PlayerData)
local P = require(script.Parent.Profile)
local Runs = require(script.Parent.Runs)

local T = Net.T
local Decor = {
	now = os.clock, -- проверки подставляют свои часы
}
local revs: { [Player]: number } = {} -- номер последней правки. Повтор запроса приходит со старым номером и ничего не меняет

-- Кто строит впервые, получает готовый двор своей ступени. Вещи не пропадают, поэтому пустого Own потом не бывает.
function Decor.start(data: P.Data): boolean
	local yard = data.Yard
	if next(yard.Own) ~= nil then
		return false
	end
	local list = Rules.START[Land.level(Zones.indexAt(data.Best), data.Rebirths)]
	for _, t in list do
		yard.Own[t.id] = (yard.Own[t.id] or 0) + 1
	end
	yard.L = Rules.pack(list)
	return true
end

type Query = { op: string, rev: number, i: number?, id: string?, cx: number?, cz: number?, r: number?, L: string? }
local FIELDS: { [string]: Net.Validator } = {
	op = T.oneOf({ "put", "buy", "move", "take", "load", "gift" }), rev = T.integer(-1, 1e9),
	i = T.optional(T.integer(1, Rules.MAX)), id = T.optional(T.key(Rules.items)),
	cx = T.optional(T.integer(-99, 99)), cz = T.optional(T.integer(-99, 99)), r = T.optional(T.integer(0, 3)),
	L = T.optional(T.string(Rules.MAX * 4)),
}
local function valid(q: any): boolean
	if type(q) ~= "table" then
		return false
	end
	for name, check in FIELDS do
		if not check(q[name]) then
			return false
		end
	end
	return true
end

-- Меняет двор или говорит, почему нельзя.
local function apply(data: P.Data, q: Query, crate: Vector3?): string? -- crate: здесь сани с ящиком
	local yard = data.Yard
	local own, list = yard.Own, Rules.unpack(yard.L)
	local id = q.id
	local spot: Rules.Thing? = if q.cx and q.cz then { id = id or "", cx = q.cx, cz = q.cz, r = q.r or 0 } else nil
	if q.op == "put" then
		if not id or not spot then
			return "NoPlace"
		elseif Rules.count(list, id) >= (own[id] or 0) then
			return "NoItem"
		elseif #list >= Rules.MAX then
			return "Full"
		elseif Rules.count(list, id) >= Rules.many(id) then
			return "Many"
		elseif not Rules.free(list, spot, nil, crate) then
			return "NoPlace"
		end
		table.insert(list, spot)
	elseif q.op == "buy" then
		if not id then
			return "NoItem"
		end
		local it = Rules.items[id]
		if it.world > P.world(data) then
			return "Closed"
		elseif (own[id] or 0) >= Rules.many(id) then
			return "Many"
		elseif yard.Box < it.cost then
			return "NotEnough"
		end
		yard.Box -= it.cost
		own[id] = (own[id] or 0) + 1
		local at = if spot and #list < Rules.MAX then Rules.near(list, spot, nil, crate) else nil
		if at then
			table.insert(list, at)
		end
	elseif q.op == "gift" then -- первая вещь даром: один раз, кто двор ещё не трогал и у кого ни одного ящика. Остальным молча ничего
		if not yard.Gift and yard.Box < 1 and Rules.novice(list, own) then
			yard.Gift = true
			own[Rules.GIFT] = (own[Rules.GIFT] or 0) + 1
		end
	elseif q.op == "load" then
		list = Rules.owned(Rules.unpack(q.L), own)
		for i = #list, 1, -1 do
			if Rules.blocks(list[i], crate) then
				table.remove(list, i)
			end
		end
	else
		local was = list[q.i or 0]
		if not was then
			return "NoItem"
		elseif q.op == "take" then
			table.remove(list, q.i)
		elseif not spot then
			return "NoPlace"
		else
			spot.id = was.id
			if not Rules.free(list, spot, q.i, crate) then
				return "NoPlace"
			end
			list[q.i :: number] = spot
		end
	end
	yard.L = Rules.pack(list)
	return nil
end

function Decor.Init()
	local limit = RateLimit.new(8, 4, function(): number
		return Decor.now()
	end)
	-- Предел у самого запроса широкий: за частые нажатия в стройке сторож не наказывает, отказ даёт limit.
	Net.Handle("Yard.Edit", {
		rate = { burst = 40, perSecond = 20 },
		args = { valid },
		handler = function(player: Player, q: Query): Net.Result
			local data = P.get(player)
			if not data or not data.Intro then
				return Net.fail("NotReady")
			end
			local function state(): any
				return { rev = revs[player] or 0, L = data.Yard.L, own = data.Yard.Own, box = data.Yard.Box }
			end
			if not limit:Allow(player) then
				return Net.fail("TooFast", state())
			elseif Runs.isRunning(player) then
				return Net.fail("Busy", state())
			elseif q.rev ~= (revs[player] or 0) then
				return Net.ok(state())
			end
			local why = apply(data, q, Land.crate(player:GetAttribute("Crate")))
			if why then
				return Net.fail(why, state())
			end
			revs[player] = q.rev + 1
			if q.op == "put" or q.op == "buy" and q.cx then
				P.did(player, "put")
			else
				P.changed(player)
			end
			return Net.ok(state())
		end,
	})
	PlayerData.Loaded:Connect(function(player: Player, profile: any)
		if Decor.start(profile.Data.Game) then
			P.changed(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		revs[player] = nil
	end)
end

return Decor
