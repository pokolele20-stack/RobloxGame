--!strict
-- Озеро: кто держит руку, кто в хороводе, кто у лунки и что вытащит. Сервер сам смотрит, где игрок, часы тоже его.
-- Всё, что видят другие, лежит в одной строке у игрока ("Lake", читает Shared/Lake). Награды нет.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Lake)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Duels = require(script.Parent.Duels)
local Runs = require(script.Parent.Runs)
local Drill = require(script.Parent.Drill)

local T = Net.T
local Lake = {
	-- Проверки подставляют своё.
	now = function(): number
		return Workspace:GetServerTimeNow()
	end,
	roll = function(): number
		return math.random()
	end,
	place = function(player: Player): Vector3?
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.Position else nil
	end,
	first = nil :: ((Player, () -> ()) -> boolean)?, -- игрок верхом: сперва слезет (Mounts)
	pace = function(player: Player): Vector3
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.AssemblyLinearVelocity else Vector3.zero
	end,
}
type Ring = { ring: Rules.Ring, who: { Player }, by: { [Player]: number } }
type Busy = { kind: string, till: number, ring: Ring?, seat: number? }
local busy: { [Player]: Busy } = {}
local seats: { [number]: Player } = {}
local count = 0

local function free(player: Player): boolean
	local data = P.get(player)
	return data ~= nil and data.Intro and not Runs.where(player) and not Duels.busy(player) and not Drill.busy(player) and player:GetAttribute("Running") ~= true and player:GetAttribute("Snowman") == nil and player:GetAttribute("Place") == nil and player:GetAttribute("Mount") == nil
end
local function on(player: Player, room: number): Vector3?
	local at = Lake.place(player)
	return if at and at.Y < 30 and Rules.on(at, room) then at else nil
end

local function set(player: Player, kind: string, till: number, text: string): Busy
	local b: Busy = { kind = kind, till = till }
	busy[player] = b
	player:SetAttribute("Lake", text)
	return b
end
local function clear(player: Player)
	local b = busy[player]
	if b then
		busy[player] = nil
		if b.seat and seats[b.seat] == player then
			seats[b.seat] = nil
		end
		if player.Parent then
			player:SetAttribute("Lake", nil)
		end
	end
end

-- Хоровод пошёл дальше с этого мига: угол и скорость посчитаны заново, рывка нет.
local function tell(r: Ring, w: number?)
	local now = Lake.now()
	local phi, speed = Rules.spin(r.ring, now)
	r.ring.phi, r.ring.w, r.ring.at, r.ring.n = phi, w or speed, now, #r.who
	for k, player in r.who do
		player:SetAttribute("Lake", Rules.write(r.ring, k))
	end
end
-- Рука разжалась: летит по касательной. down: ещё и упадёт.
local function fly(player: Player, r: Ring, k: number)
	local now = Lake.now()
	clear(player)
	if player.Parent then
		local _, v = Rules.fling(r.ring, k, now)
		set(player, "fling", now + 1.2, string.format("fling:%.3f:%.2f:%.2f", now, v.X, v.Z))
	end
end
local function leave(player: Player)
	local b = busy[player]
	local r = b and b.ring
	if not r then
		clear(player)
		return
	end
	local k = table.find(r.who, player) :: number
	if #r.who <= 2 then
		for i, one in table.clone(r.who) do
			fly(one, r, i)
		end
		table.clear(r.who)
	else
		fly(player, r, k)
		table.remove(r.who, k)
		-- Остальные смыкаются: место каждого чуть меняется, клиент переводит плавно.
		tell(r)
	end
end

local function join(player: Player, other: Player)
	local b = busy[other]
	local r = b.ring
	if not r then
		local p, q = Lake.place(player), Lake.place(other)
		if not p or not q then
			return
		end
		-- Середина там, куда оба докатятся: иначе тот, кто ехал, вставал бы как вкопанный.
		local mid = (p + q) / 2 - Rules.AT + (Lake.pace(player) + Lake.pace(other)) * 0.15
		local a = math.atan2(mid.Z, mid.X)
		local far = math.min(math.sqrt(mid.X ^ 2 + mid.Z ^ 2), Rules.edge(a) - 9)
		local x, z = math.cos(a) * far, math.sin(a) * far
		local hx, hz = x - Rules.HOLE.x, z - Rules.HOLE.z -- и не на лунке
		local gap = math.sqrt(hx * hx + hz * hz)
		if gap < 15 then
			local k = 15 / math.max(gap, 0.01)
			x, z = Rules.HOLE.x + hx * k, Rules.HOLE.z + hz * k
			if gap < 0.5 or math.sqrt(x * x + z * z) > Rules.edge(math.atan2(z, x)) - 9 then
				x, z = Rules.HOLE.x * 0.55, Rules.HOLE.z * 0.55
			end
		end
		count = count % 1e6 + 1
		local to = q - p
		r = { ring = { id = count, n = 2, x = x, z = z, phi = math.atan2(to.Z, to.X), w = Rules.CALM, at = Lake.now() }, who = { other }, by = {} }
		busy[other] = { kind = "ring", till = math.huge, ring = r }
	end
	local ring = r :: Ring
	table.insert(ring.who, player)
	busy[player] = { kind = "ring", till = math.huge, ring = ring }
	-- Третьему за быстрым кругом не угнаться: взяли его и сами притормозили.
	local _, w = Rules.spin(ring.ring, Lake.now())
	tell(ring, Rules.CALM + (w - Rules.CALM) * 0.4)
end

-- Подал руку: ближайший, кто уже держит свою или кружится, берёт её. Никого нет: рука ждёт.
local function hand(player: Player)
	local me = on(player, 2)
	if not me or not free(player) or busy[player] and busy[player].kind ~= "hand" then
		return
	end
	local best, who = Rules.REACH + 4, nil :: Player?
	for other, b in busy do
		local r = b.ring
		-- Хоровод там, где его середина: сами игроки для сервера остались, где взялись за руки.
		local at = other ~= player and (if r then #r.who < Rules.MOST and Rules.AT + Vector3.new(r.ring.x, me.Y - Rules.AT.Y, r.ring.z) else b.kind == "hand" and Lake.now() < b.till and on(other, 6))
		if at and (at - me).Magnitude < best then
			best, who = (at - me).Magnitude, other
		end
	end
	if who then
		join(player, who)
	else
		local now = Lake.now()
		set(player, "hand", now + Rules.HAND, string.format("hand:%.3f", now))
	end
end
local function push(player: Player)
	local b = busy[player]
	local r = b and b.ring
	local now = Lake.now()
	if not r or now - (r.by[player] or 0) < 0.4 then
		return
	end
	r.by[player] = now
	local _, w = Rules.spin(r.ring, now)
	if w > Rules.FAST - 1.2 and Lake.roll() < 0.3 then
		for i, one in table.clone(r.who) do -- раскрутились так, что руки не удержать
			fly(one, r, i)
		end
		table.clear(r.who)
	else
		tell(r, math.min(Rules.FAST, w + Rules.PUSH))
	end
end

-- Падение, вращение, прыжок: ничего не дают, сервер только ставит время и не пускает лишнее.
local TRICK = { fall = true, spin = true }
local function trick(player: Player, kind: string, x: number)
	local b = busy[player]
	local now = Lake.now()
	if not TRICK[kind] or not on(player, 4) or not free(player) or b and now < b.till and (b.kind ~= "hand" and b.kind ~= "fling" and b.kind ~= "spin" or b.kind == kind) then
		return
	end
	clear(player)
	if kind == "fall" then
		-- x: 1 на спину, иначе на живот. Тогда подо льдом может оказаться рыбина: она у всех одна, поэтому решает сервер.
		local n = if x == 1 then 1 elseif Lake.roll() < 0.4 then 3 else 2
		set(player, kind, now + Rules.FALL[n], string.format("fall:%.3f:%d:0", now, n))
	else
		set(player, kind, now + Rules.SPIN, string.format("spin:%.3f", now))
	end
end

local function fish(player: Player, seat: number)
	local at = Lake.place(player)
	if not at or seats[seat] or seat < 1 or seat > Rules.SEATS or not free(player) or busy[player] and busy[player].kind ~= "hand" then
		return
	elseif (at - Rules.seat(seat).Position).Magnitude > 16 then
		return
	end
	clear(player)
	local now = Lake.now()
	-- Вдвоём рыбина приходит чаще.
	local roll = Lake.roll()
	local big = if seats[3 - seat] then 0.4 else 0.25
	local kind = if roll < big then 3 elseif roll < big + 0.3 then 2 else 1
	local wait = 1.4 + 2.2 * Lake.roll()
	seats[seat] = player
	set(player, "fish", now + Rules.fishing(kind, wait), string.format("fish:%.3f:%d:%.2f", now, seat * 10 + kind, wait)).seat = seat
end

local function tick()
	local now = Lake.now()
	for player, b in table.clone(busy) do
		if busy[player] ~= b then
			continue
		elseif not player.Parent or not free(player) or b.kind ~= "fish" and not on(player, 14) then
			leave(player)
			clear(player) -- занят другим делом: лететь ему некуда
		elseif now > b.till then
			clear(player)
		end
	end
end
Lake.tick, Lake.hand, Lake.push, Lake.leave, Lake.trick, Lake.fish, Lake.busy = tick, hand, push, leave, trick, fish, busy

function Lake.Init()
	-- Верхом: сперва слезает, потом рука или лунка (Mounts).
	local function afoot(player: Player, act: () -> ())
		if not (Lake.first and Lake.first(player, act)) then
			act()
		end
	end
	Net.Listen("Lake.Hand", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = function(player: Player)
		afoot(player, function()
			hand(player)
		end)
	end })
	Net.Listen("Lake.Push", { rate = { burst = 4, perSecond = 3 }, args = {}, handler = push })
	Net.Listen("Lake.Leave", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = leave })
	Net.Listen("Lake.Trick", { rate = { burst = 4, perSecond = 1.5 }, args = { T.string(8), T.integer(0, 3) }, handler = trick })
	Net.Listen("Lake.Fish", { rate = { burst = 3, perSecond = 1 }, args = { T.integer(1, Rules.SEATS) }, handler = function(player: Player, seat: number)
		afoot(player, function()
			fish(player, seat)
		end)
	end })
	Players.PlayerRemoving:Connect(function(player: Player)
		leave(player)
		clear(player)
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if next(busy) then
				tick()
			end
		end
	end)
end

return Lake
