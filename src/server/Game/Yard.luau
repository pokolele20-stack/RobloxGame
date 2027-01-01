--!strict
-- Дворы: кого и где гладят. Сервер сам знает, где питомец в эту секунду (Paths, Walk.place), и пускает только того, кто рядом.
-- Пока гладят, часы двора стоят: отметка "Yard" у хозяина. Награды за это нет.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Yard)
local Plots = require(Shared.Plots)
local Walk = require(Shared.Walk)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Duels = require(script.Parent.Duels)
local Runs = require(script.Parent.Runs)
local Drill = require(script.Parent.Drill)
local Paths = require(script.Parent.Paths)
local Push = require(script.Parent.Push)

local T = Net.T
local Yard = {
	-- Проверки подставляют своё.
	now = function(): number
		return Workspace:GetServerTimeNow()
	end,
	delay = task.delay,
	place = function(player: Player): Vector3?
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.Position else nil
	end,
	-- Сцена «упряжка вернулась к двору» (YardSled) выключена 02.01.2027: соседи принимали пустые сани и зверей на дороге за баг.
	sled = false,
}
local HELLO = 6 -- столько двор встречает хозяина после заезда
local hands: { [Player]: number } = {} -- до какого времени рука занята
type Touch = { owner: Player, clock: number, from: number, time: number, s: string, hand: boolean, met: boolean } -- clock: секунда, на которой стоит двор, met: поглаживание, а не игра
local touches: { [Player]: Touch } = {} -- кто кого сейчас гладит
local turns: { [Player]: number } = {} -- номер остановки двора: старая не должна отпустить новую

local function plotOf(owner: Player): number
	return (owner:GetAttribute("Plot") :: number?) or 0
end
local function mark(owner: Player): string?
	return owner:GetAttribute("Yard") :: string?
end
-- Двор замирает на секунде clock, через time сцена кончается, звери расходятся по местам, и часы идут дальше с той же секунды.
local function stop(owner: Player, clock: number, time: number, hello: boolean?, far: boolean?)
	local turn = (turns[owner] or 0) + 1
	turns[owner] = turn
	owner:SetAttribute("Yard", Rules.hold(mark(owner), clock, if hello then "h" else ""))
	Yard.delay(time, function()
		if turns[owner] == turn and owner.Parent then
			owner:SetAttribute("Yard", Rules.hold(mark(owner), clock, if far then "r" else "o"))
			Yard.delay(if far then Rules.FAR else Rules.BACK, function()
				if turns[owner] == turn and owner.Parent then
					owner:SetAttribute("Yard", Rules.go(clock, Yard.now()))
				end
			end)
		end
	end)
end

local function free(player: Player): boolean
	local data = P.get(player)
	return data ~= nil and data.Intro and not Runs.where(player) and not Duels.busy(player) and not Drill.busy(player) and player:GetAttribute("Running") ~= true and player:GetAttribute("Snowman") == nil and player:GetAttribute("Mount") == nil
end

-- Встреча засчитана, если посмотрел хотя бы половину: следующая сцена будет короткой.
local function met(player: Player, s: string)
	local data = P.get(player)
	if data and not data.Met[s] then
		data.Met[s] = true
		P.changed(player)
	end
end

local NEAR = 6 -- настолько зверь на экране гостя может расходиться с планом
-- stop: на какой секунде плана гость остановил двор, x z yaw: где и как встанет сцена.
local function pet(player: Player, id: number, role: string, n: number, x: number, z: number, yaw: number, want: number)
	local owner = Duels.find(id)
	local at = Yard.place(player)
	local now = Yard.now()
	if not owner or not at or plotOf(owner) == 0 or not free(player) or now < (hands[player] or 0) then
		return
	end
	local tracks = Paths.tracks(owner)
	local c = Rules.clock(mark(owner), now)
	-- Занят другим гостем. Встреча хозяина после заезда не мешает.
	if c.held and c.flag ~= "h" then
		return
	end
	local clock = if c.held then c.stop :: number elseif want > c.t - 0.3 and want < c.t + 4 and math.abs(Walk.calm(tracks, want) - want) < 0.01 then want else Walk.calm(tracks, c.t + 0.5)
	local who: string?, px, pz = nil, 0, 0
	for _, one in tracks do
		if one.role == role and role ~= "visit" and Walk.here(one, math.max(clock, one.from)) then -- поселился, пока двор стоял: на экранах он уже есть
			who = one.s
			px, pz = Walk.place(one, clock)
		end
	end
	local long = who and Rules.time(who, n)
	if not who or not long then
		return
	end
	local me = Plots.yard(plotOf(owner)):PointToObjectSpace(at)
	if (Vector3.new(me.X - x, 0, me.Z - z)).Magnitude > Rules.REACH + 20 or (Vector3.new(x - px, 0, z - pz)).Magnitude > NEAR then
		return
	end
	local time = (if n == Rules.CLOSE then 0 else Rules.TURN) + long + math.max(0, clock - c.t)
	hands[player] = now + time
	stop(owner, clock, time + 0.4, false, n >= Rules.TREAT)
	local touch: Touch = { owner = owner, clock = clock, from = now, time = time, s = who, hand = n > 0 and n < Rules.TREAT, met = n == 1 } -- met: полная сцена, она бывает один раз
	touches[player] = touch
	Paths.heard(owner, role)
	Yard.delay(time, function()
		if touches[player] == touch then
			touches[player] = nil
			if touch.met then
				met(player, touch.s)
			end
		end
	end)
	Push("Yard.Petted"):FireAll({ by = player.UserId, owner = id, role = role, n = n, s = who, x = x, z = z, yaw = yaw % (2 * math.pi) })
end
-- Хозяин зовёт своего зверя. Ответ: побежал ли.
local function beckon(player: Player, uid: string, eyes: number?): boolean -- eyes: куда смотрит камера, в углах двора. Влияет только на то, где зверь сядет
	local at = Yard.place(player)
	local data = P.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not at or not data or not data.Pets[uid] or plotOf(player) == 0 or player:GetAttribute("Running") == true or Rules.clock(mark(player), Yard.now()).held then
		return false
	end
	local here = Plots.yard(plotOf(player))
	local me = here:PointToObjectSpace(at)
	if math.abs(me.X) > Rules.HALF + 30 or me.Z < -45 or me.Z > Rules.TO + 20 then
		return false -- далеко от своего двора
	end
	local look = if root then here:VectorToObjectSpace(root.CFrame.LookVector) else Vector3.new(0, 0, 1)
	return Paths.beckon(player, Rules.name(uid), me.X, me.Z, eyes or math.atan2(look.X, look.Z))
end
-- Гость пошёл дальше посреди сцены: зверь встаёт, и двор живёт снова.
local function leave(player: Player)
	local touch = touches[player]
	if not touch then
		return
	end
	local now = Yard.now()
	touches[player], hands[player] = nil, now
	if touch.met and now - touch.from > touch.time / 2 then
		met(player, touch.s)
	end
	if touch.owner.Parent then
		-- С угощением и мячом зверь может быть далеко от места: доигрывает своё и только потом свободен.
		local gone = now - touch.from
		stop(touch.owner, touch.clock, if touch.hand or gone < Rules.TURN then Rules.RISE else math.clamp(touch.time - gone, Rules.RISE, 4), false, not touch.hand)
		Push("Yard.Left"):FireAll({ by = player.UserId, owner = touch.owner.UserId })
	end
end

local function watch(player: Player)
	local own = true -- ехал на своих санях: только тогда упряжка вернулась вместе с ним
	player:GetAttributeChangedSignal("Rides"):Connect(function()
		own = own and player:GetAttribute("Rides") == nil
	end)
	player:GetAttributeChangedSignal("Running"):Connect(function()
		if player:GetAttribute("Running") == true then
			own = player:GetAttribute("Rides") == nil
			Paths.free(player)
		elseif Yard.sled and own and plotOf(player) > 0 then
			Paths.park(player)
		end
		if player:GetAttribute("Running") ~= true and plotOf(player) > 0 then
			local c = Rules.clock(mark(player), Yard.now())
			if not c.held then
				stop(player, Walk.calm(Paths.tracks(player), c.t + 0.5), HELLO, true)
			end
		end
	end)
end

function Yard.Init()
	local num = T.number(-200, 200)
	Net.Listen("Yard.Pet", { rate = { burst = 3, perSecond = 1 }, args = { T.integer(0, 2 ^ 53), T.string(12), T.integer(0, 9), num, num, num, T.number(-1e12, 1e12) }, handler = pet })
	Net.Listen("Yard.Leave", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = leave })
	Net.Listen("Yard.Free", { rate = { burst = 2, perSecond = 0.5 }, args = {}, handler = Paths.free }) -- итог заезда закрыт: упряжка бежит домой
	Net.Handle("Yard.Beckon", { rate = { burst = 4, perSecond = 1 }, args = { T.string(40), T.optional(T.number(-4, 4)) }, handler = function(player: Player, uid: string, eyes: number?)
		return Net.ok(beckon(player, uid, eyes))
	end })
	Push("Yard.Petted")
	Push("Yard.Left")
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		leave(player)
		hands[player], turns[player] = nil, nil
	end)
end

return Yard
