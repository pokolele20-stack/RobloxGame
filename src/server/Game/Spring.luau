--!strict
-- Источник: кто на каком месте, насколько закипела вода, кого подбросило, кто кого обрызгал. Правила в Shared/Spring.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Spring)
local Places = require(script.Parent.Places)

local Spring = {
	tell = function(text: string)
		Workspace:SetAttribute("Spring", text)
	end,
}
local seats: { [number]: Player } = {}
local wet: { [Player]: number } = {} -- когда плеснул в последний раз
local state: Rules.State = { level = 0, from = 0, rate = 0, boom = -1e6, roll = 0 }

local function soaked(player: Player, now: number): boolean
	local b = Places.busy[player]
	return b ~= nil and b.place == "spring" and b.kind == "sit" and (b.b < 0 or now - b.at > b.b + Rules.ENTER)
end
local function use(player: Player, kind: string, _: number)
	local now = Places.now()
	if kind == "sit" then
		local foot = (Rules.AT * Rules.FOOT).Position
		if not Places.near(player, foot + Vector3.new(0, 3, 0), Rules.REACH) then
			return
		end
		for i = 1, Rules.SEATS do
			if not seats[i] then
				seats[i] = player
				Places.set(player, "spring", "sit", i, Rules.walk(Places.far(player, foot)))
				return
			end
		end
	elseif kind == "splash" and soaked(player, now) and now - (wet[player] or 0) > Rules.AGAIN then
		wet[player] = now
		-- В кого: случайный сосед, один на один с капибарой достаётся ей
		local list = {}
		for i, other in seats do
			if other ~= player and soaked(other, now) then
				table.insert(list, i)
			end
		end
		local roll = Places.roll()
		local to = 0
		if #list > 0 and roll > 0.2 then
			to = list[math.clamp(math.floor(Places.roll() * #list) + 1, 1, #list)]
		end
		-- время, цель (0 капибара), ответит ли она
		player:SetAttribute("Splash", string.format("%.2f:%d:%d", now, to, if to == 0 and Places.roll() < 0.45 then 1 else 0))
	end
end
local function gone(player: Player)
	for i, one in seats do
		if one == player then
			seats[i] = nil
		end
	end
	wet[player] = nil
	if player.Parent then
		player:SetAttribute("Splash", nil)
	end
end
local function tick(now: number)
	local n = 0
	for i, player in seats do
		local b = Places.busy[player]
		if b and b.kind == "fly" and now - b.at >= Rules.FLY then
			Places.set(player, "spring", "sit", i, -1)
		end
		if soaked(player, now) then
			n += 1
		end
	end
	if now - state.boom < Rules.FLY then
		return
	end
	local level = Rules.level(state, now)
	local rate = if n == 0 and level <= 0 then 0 else Rules.rate(n)
	if level >= 1 and n > 0 then
		state = { level = 0, from = now + Rules.FLY, rate = 0, boom = now, roll = math.floor(Places.roll() * 1000) / 1000 }
		Spring.tell(Rules.write(state))
		for i, player in table.clone(seats) do
			if soaked(player, now) then
				Places.set(player, "spring", "fly", i, state.roll, nil, true, now)
			end
		end
	elseif math.abs(rate - state.rate) > 1e-4 then
		state.level, state.from, state.rate = level, now, rate
		Spring.tell(Rules.write(state))
	end
end
Spring.tick = tick
function Spring.Init()
	Places.add("spring", { use = use, tick = tick, gone = gone })
end
return Spring
