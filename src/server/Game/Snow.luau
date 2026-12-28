--!strict
-- Снежки. В лагере: три попадания превращают игрока в снеговика, снеговика можно пнуть. На трассе: снег в лицо соседу.
-- Попал или нет, решает сервер по своим местам игроков. Наград за это нет, поэтому и накручивать нечего.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Snow)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Duels = require(script.Parent.Duels)
local Progress = require(script.Parent.Progress)
local Runs = require(script.Parent.Runs)
local Push = require(script.Parent.Push)

local T = Net.T
local Snow = {
	-- Проверки подставляют своё.
	now = os.clock,
	delay = task.delay,
	place = function(player: Player): (Vector3?, Vector3)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.Position else nil, if root then root.AssemblyLinearVelocity else Vector3.zero
	end,
}
Snow.BO = Vector3.new(-82, 26, -146) -- грудь Большого Бо (CampBo.AT)

type Body = { next: number, count: number, till: number, safe: number, frozen: number, kicked: number, bo: number }
local bodies: { [Player]: Body } = {}
local function body(player: Player): Body
	local b = bodies[player]
	if not b then
		b = { next = 0, count = 0, till = 0, safe = 0, frozen = 0, kicked = 0, bo = 0 }
		bodies[player] = b
	end
	return b
end

-- Где игрок для снежков: лагерь, трасса или нигде (учится, вылупляет, в гонке вдвоём, выключил снежки).
local function where(player: Player): (string?, number)
	local data = P.get(player)
	if not data or not data.Intro or data.Settings.snow_off then
		return nil, 0
	end
	local d = Runs.where(player)
	if d then
		return "trail", d
	end
	return if Duels.busy(player) then nil else "camp", 0
end
Snow.where = where

local function thaw(player: Player)
	local b = body(player)
	if b.frozen > 0 then
		b.frozen, b.count, b.safe = 0, 0, Snow.now() + Rules.SAFE
		player:SetAttribute("Snowman", nil)
	end
end
-- Снеговик тает сам. Время могло сдвинуться: вырывался или его пнули.
local function wait(player: Player)
	local b = body(player)
	local left = b.frozen - Snow.now()
	if b.frozen <= 0 then
		return
	elseif left <= 0 then
		thaw(player)
	else
		player:SetAttribute("Snowman", Workspace:GetServerTimeNow() + left)
		Snow.delay(left, wait, player)
	end
end
local function freeze(player: Player, by: string?)
	local b = body(player)
	b.frozen = Snow.now() + Rules.FROZEN
	Push("Snow.Hit"):FireAll({ to = player.UserId, by = by, name = player.DisplayName, n = Rules.COUNT, frozen = true })
	wait(player)
end

-- Снежок долетел. whole: ком Большого Бо, хватает одного.
local function land(player: Player, aim: Vector3, by: string?, from: number, whole: boolean?)
	local at = Snow.place(player)
	local now, b = Snow.now(), body(player)
	if not at or where(player) ~= "camp" or b.frozen > 0 or now < b.safe or ((at - aim) * Vector3.new(1, 0.4, 1)).Magnitude > Rules.HIT then
		return
	end
	b.count = if now > b.till then 1 else b.count + 1
	b.till = now + Rules.MEMORY
	-- Кто бежит на своей дорожке, того не останавливают: он просто весь в снегу.
	if (whole or b.count >= Rules.COUNT) and not Progress.onMill(player) then
		freeze(player, by)
	else
		Push("Snow.Hit"):FireAll({ to = player.UserId, from = from, by = by, n = math.min(b.count, Rules.COUNT - 1) })
	end
end

local function fly(from: number, to: number, aim: Vector3, t: number): number
	Push("Snow.Ball"):FireAll({ from = from, to = to, at = aim, t = t })
	return t + Rules.WIND
end

-- Большой Бо отвечает по одному: пока не докинул и не отсмеялся, следующий ждёт. Кто попал в него третий раз, тому большой ком.
local line: { Player }, busy = {}, false
local function answer()
	while line[1] do
		local player = table.remove(line, 1) :: Player
		local at = Snow.place(player)
		if not at or where(player) ~= "camp" or body(player).frozen > 0 then
			continue
		end
		local b = body(player)
		local big = b.bo >= Rules.COUNT
		b.bo = if big then 0 else b.bo
		local function back(to: Vector3): number
			return Rules.flight((Snow.BO - to).Magnitude) + (if big then 0.25 else 0)
		end
		Push("Snow.Ball"):FireAll({ from = Rules.BO, to = player.UserId, at = at, t = back(at), big = big })
		Snow.delay((if big then Rules.BO_HEAVE else Rules.BO_WIND) - Rules.BO_AIM, function()
			local now, way = Snow.place(player)
			if not now or where(player) ~= "camp" then
				return
			end
			local t = back(now)
			local aim = now + way * Vector3.new(1, 0, 1) * (t + Rules.BO_AIM)
			Push("Snow.Ball"):FireAll({ from = Rules.BO, to = player.UserId, at = aim, t = t, aim = true })
			Snow.delay(t + Rules.BO_AIM, land, player, aim, nil, Rules.BO, big)
		end)
		Snow.delay(if big then Rules.BO_LAUGH else Rules.BO_TOSS, answer)
		return
	end
	busy = false
end
local function bo(player: Player, at: Vector3)
	local far = (Snow.BO - at).Magnitude
	if far > Rules.REACH then
		return
	end
	Snow.delay(fly(player.UserId, Rules.BO, Snow.BO, Rules.flight(far)) + 0.2, function()
		if where(player) ~= "camp" then
			return
		end
		body(player).bo += 1
		if not table.find(line, player) then
			table.insert(line, player)
		end
		if not busy then
			busy = true
			answer()
		end
	end)
end

local function throw(player: Player, id: number)
	local now, b = Snow.now(), body(player)
	local mine, d = where(player)
	local at = Snow.place(player)
	if not mine or not at or b.frozen > 0 or now < b.next then
		return
	end
	if id == Rules.BO then
		if mine == "camp" then
			b.next = now + Rules.COOL
			bo(player, at)
		end
		return
	end
	local other = Duels.find(id)
	if not other or other == player then
		return
	end
	local his, far = where(other)
	if his ~= mine then
		return
	end
	local c = body(other)
	if mine == "trail" then
		if math.abs(far - d) > Rules.TRAIL + 80 or now < c.safe then
			return
		end
		b.next, c.safe = now + Rules.TRAIL_COOL, now + Rules.TRAIL_SAFE
		for _, who in { player, other } do
			Push("Snow.Face"):Fire(who, { to = id, from = player.UserId, by = player.DisplayName, name = other.DisplayName, t = Rules.TRAIL_FLY })
		end
		return
	end
	local aim, way = Snow.place(other)
	if not aim or (aim - at).Magnitude > Rules.REACH + 10 then
		return
	end
	b.next = now + Rules.COOL
	local t = Rules.flight((aim - at).Magnitude)
	way *= Vector3.new(1, 0, 1)
	aim += (if way.Magnitude > 30 then way.Unit * 30 else way) * (t + Rules.WIND)
	Snow.delay(fly(player.UserId, id, aim, t), land, other, aim, player.DisplayName, player.UserId, false)
end

local function kick(player: Player, id: number)
	local other = Duels.find(id)
	local now = Snow.now()
	local me, him = Snow.place(player), other and Snow.place(other)
	if not other or other == player or not me or not him or where(player) ~= "camp" or body(player).frozen > 0 then
		return
	end
	local b = body(other)
	local way = (him - me) * Vector3.new(1, 0, 1)
	if b.frozen <= now or now - b.kicked < Rules.KICK_COOL or way.Magnitude > Rules.KICK + 5 then
		return
	end
	b.kicked, b.frozen = now, math.max(b.frozen, now + Rules.ROLL_TIME + 0.5) -- пока катится, не растает
	Push("Snow.Roll"):FireAll({ to = id, from = player.UserId, by = player.DisplayName, way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis })
end

function Snow.Init()
	local someone = T.integer(0, 2 ^ 53)
	Net.Listen("Snow.Throw", { rate = { burst = 4, perSecond = 2 }, args = { someone }, handler = throw })
	Net.Listen("Snow.Kick", { rate = { burst = 4, perSecond = 2 }, args = { someone }, handler = kick })
	Net.Listen("Snow.Break", {
		rate = { burst = 12, perSecond = 8 },
		args = {},
		handler = function(player: Player)
			local b = body(player)
			if b.frozen > 0 and Snow.now() - b.kicked > Rules.ROLL_TIME then
				b.frozen -= Rules.MASH
				wait(player)
			end
		end,
	})
	for _, name in { "Snow.Ball", "Snow.Hit", "Snow.Roll", "Snow.Face", "Snow.Dug" } do
		Push(name)
	end
	-- Уехал или вышел.
	P.Away:Connect(thaw)
	Players.PlayerRemoving:Connect(function(player: Player)
		bodies[player] = nil
	end)
end

return Snow
