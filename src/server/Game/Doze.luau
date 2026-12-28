--!strict
-- Спящий король йети: кто у какой пятки, сколько накопилось смеха, чем он кончился. Правила в Shared/Doze, занятость в Places.
-- Чем больше щекочут, тем быстрее. Досмеялся: чихнул и всех сдуло или сгрёб одного, как игрушку. Того вызволяют щекоткой, сам он вертится прыжком.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Doze)
local Places = require(script.Parent.Places)

local Doze = {
	tell = function(text: string)
		Workspace:SetAttribute("Doze", text)
	end,
	awake = function(now: number): boolean -- король бродит, спящего на месте нет
		return ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > now
	end,
}
local state: Rules.State = { kind = "calm", at = 0, from = 0, level = 0, rate = 0, who = 0, spot = 1 }
local spots: { [number]: Player } = {}
local held: Player? = nil
local peeked = false

local function go(kind: string, now: number, level: number, rate: number, who: number, spot: number)
	state = { kind = kind, at = now, from = now, level = math.clamp(level, 0, 1), rate = rate, who = who, spot = spot }
	Doze.tell(Rules.write(state))
end
local function level(now: number, more: number, rate: number)
	state.level, state.from, state.rate = math.clamp(Rules.level(state, now) + more, 0, 1), now, rate
	Doze.tell(Rules.write(state))
end
-- Щекочет тот, кто уже дошёл до пятки.
local function tickling(now: number): number
	local n = 0
	for _, player in spots do
		local b = Places.busy[player]
		if b and b.kind == "tickle" and now - b.at > b.b then
			n += 1
		end
	end
	return n
end

local function use(player: Player, kind: string, a: number)
	local now = Places.now()
	if kind == "tickle" then
		if a < 1 or a > Rules.SPOTS or spots[a] or Doze.awake(now) or state.kind ~= "calm" and state.kind ~= "hold" and state.kind ~= "eye" or not Places.near(player, Rules.spot(a).Position, Rules.REACH + 8) then
			return
		end
		spots[a] = player
		Places.set(player, "doze", "tickle", a, Rules.walk(a, Places.place(player) or Rules.spot(a).Position))
	elseif kind == "wriggle" and held == player and state.kind == "hold" and now - state.at > Rules.GRAB then
		level(now, Rules.WRIGGLE, state.rate)
	end
end
-- Из лап просто так не уйти: прыжок считается рывком.
local function leave(player: Player): boolean
	if held == player then
		use(player, "wriggle", 0)
		return true
	end
	return false
end
local function gone(player: Player)
	for i, one in spots do
		if one == player then
			spots[i] = nil
		end
	end
	if held == player then
		held = nil
	end
end

local function climax(now: number)
	if state.kind == "hold" then
		local player, spot, who = held, state.spot, state.who
		go("laugh", now, 1, 0, who, spot)
		if player then
			held = nil
			Places.set(player, "doze", "flung", spot, 0, Rules.FLUNG, true, now)
		end
		return
	end
	local list = {}
	for i, player in spots do
		if Places.busy[player] and Places.busy[player].kind == "tickle" and now - Places.busy[player].at > Places.busy[player].b then
			table.insert(list, i)
		end
	end
	local luck = Places.roll()
	if #list > 0 and luck < 0.65 then
		local spot = list[math.clamp(math.floor(Places.roll() * #list) + 1, 1, #list)]
		local player = spots[spot]
		if luck > 0.25 then
			-- Лягнул: достаётся всем у этой пятки
			go("kick", now, 1, 0, player.UserId, spot)
			for _, i in list do
				if Rules.side(i) == Rules.side(spot) then
					local who = spots[i]
					spots[i] = nil
					Places.set(who, "doze", "kicked", i, 0, Rules.KICKED, true, now)
				end
			end
			return
		end
		spots[spot] = nil
		held = player
		Places.set(player, "doze", "held", spot, 0, nil, nil, now)
		go("hold", now, 0, 0, player.UserId, spot)
	else
		go("sneeze", now, 1, 0, 0, 1)
		for i, player in table.clone(spots) do
			spots[i] = nil
			Places.set(player, "doze", "blown", i, 0, Rules.BLOWN, true, now)
		end
	end
end
local function tick(now: number)
	local n = tickling(now)
	local kind = state.kind
	if Doze.awake(now) then
		for _, player in table.clone(spots) do
			Places.clear(player)
		end
		if held then
			Places.clear(held)
		end
		if kind ~= "calm" or state.level > 0 or state.rate ~= 0 then
			go("calm", now, 0, 0, 0, 1)
		end
		return
	end
	local long = Rules.LONG[kind]
	if long then
		if now - state.at >= long then
			go("calm", now, if kind == "eye" then state.level else 0, Rules.rate("calm", n), 0, 1)
		end
		return
	end
	local rate = if kind == "hold" and now - state.at < Rules.GRAB then 0 else Rules.rate(kind, n)
	local much = Rules.level(state, now)
	if kind == "calm" and much <= 0 and rate < 0 then
		rate, peeked = 0, false
	end
	if much >= 1 then
		peeked = false
		climax(now)
	elseif kind == "hold" and (not held or now - state.at > Rules.HOLD) then
		local player, spot = held, state.spot
		go("drop", now, 0, 0, state.who, spot)
		if player then
			held = nil
			Places.set(player, "doze", "slid", spot, 0, Rules.SLID, true, now)
		end
	elseif kind == "calm" and not peeked and much > 0.5 and n > 1 then -- одному ждать, пока он оглядится, скучно
		peeked = true
		if Places.roll() < 0.4 then
			go("eye", now, much, 0, 0, 1)
		end
	elseif math.abs(rate - state.rate) > 1e-4 then
		level(now, 0, rate)
	end
end

Doze.tick = tick
function Doze.Init()
	Places.add("doze", { use = use, leave = leave, tick = tick, gone = gone })
end
return Doze
