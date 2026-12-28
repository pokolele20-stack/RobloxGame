--!strict
-- Горка: кто в поезде, когда поехали, кому какой конец. Места занимают подряд, поезд уходит сам: первый ждёт друзей несколько секунд. Правила в Shared/Hill.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Hill)
local Places = require(script.Parent.Places)

local Hill = {}
local line: { Player } = {} -- сидят наверху, по порядку
local first, last, sent = 0, 0, -math.huge

local function seated(p: Player): number?
	return table.find(line, p)
end
local function spill(player: Player) -- спрыгнул на ходу
	local b = Places.busy[player]
	if b and b.place == "hill" and b.kind == "ride" then
		local n, i, t = b.a % 10, b.a // 10, Places.now() - b.at
		if t > Rules.PUSH and t < Rules.jump(n, i).at - 0.3 then
			Places.set(player, "hill", "spill", b.a, t, Rules.SPILL, true)
		end
	end
end
local function use(player: Player, kind: string, _: number)
	if kind == "spill" then
		spill(player)
		return
	end
	if kind ~= "sit" or #line >= Rules.SEATS or not Places.near(player, Rules.AT * (Rules.seat(#line + 1).Position + Vector3.new(0, 3, 0)), Rules.REACH) then
		return
	end
	local now = Places.now()
	table.insert(line, player)
	if #line == 1 then
		first = now
	end
	local walk = Rules.walk(Places.far(player, Rules.AT * Rules.seat(#line).Position))
	last = math.max(last, now + walk - Rules.WALK) -- ждём того, кому идти дольше, а не того, кто сел последним
	Places.set(player, "hill", "sit", #line, -walk)
end
local function when(): number
	local full = #line >= Rules.SEATS
	local at = math.min(math.max(first + Rules.WAIT, last + Rules.JOIN), first + Rules.MOST)
	return math.max(if full then last + Rules.WALK + Rules.PLOP + 0.6 else at, last + Rules.WALK + Rules.PLOP + 0.3, sent + Rules.NEXT)
end
Hill.when = when
local function tick(now: number)
	if #line == 0 or now < when() then
		return
	end
	local n = #line
	sent = now
	for i, p in line do
		local roll = math.floor(Places.roll() * 1000) / 1000
		Places.set(p, "hill", "ride", i * 10 + n, roll, Rules.long(n, i, roll), false, now)
	end
	table.clear(line)
end
-- Встал: остальные подвигаются вперёд. Спрыгнул на ходу: катится по снегу сам.
local function gone(player: Player, b: Places.Busy)
	local i = b.kind == "sit" and seated(player)
	if not i then
		return
	end
	table.remove(line, i)
	for k = i, #line do
		local p = line[k]
		local was = Places.busy[p]
		local way = was and was.b < 0 and Places.now() - was.at < Rules.PLOP - was.b -- ещё идёт: просто сворачивает к новому месту
		local walk = Rules.walk(Places.far(p, Rules.AT * Rules.seat(k).Position))
		if way then
			last = math.max(last, Places.now() + walk - Rules.WALK)
		end
		Places.set(p, "hill", "sit", k, if way then -walk else k + 1)
	end
end
local function leave(_: Player, b: Places.Busy): boolean?
	if b.kind ~= "ride" then
		return nil
	end
	local t = Places.now() - b.at
	-- На ходу, в полёте и в сугробе не исчезают: сервер отпустит сам
	return if t < Rules.PUSH or t > Rules.hit(b.a % 10, b.a // 10) + Rules.SIT then nil else true
end
function Hill.Init()
	Places.add("hill", { use = use, leave = leave, tick = tick, gone = gone })
end
return Hill
