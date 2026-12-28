--!strict
-- Вышка: кто лезет, кто в гирлянде, когда поехали. На площадке первый берётся за ручку и ждёт, следующие пристраиваются сзади. Правила в Shared/Tower.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared").Tower)
local Places = require(script.Parent.Places)

local Tower = {}
local line: { Player } = {} -- стоят у края, по порядку
local first, last, sent = 0, 0, -math.huge

local function dice(): number
	return math.floor(Places.roll() * 1000) / 1000
end
local function use(player: Player, kind: string, _: number)
	local now = Places.now()
	if kind == "climb" then
		local at = (Rules.AT * Rules.FOOT).Position
		if not Places.near(player, at + Vector3.new(0, 3, 0), Rules.REACH) then
			return
		end
		-- Двое на одной лестнице: второй ждёт, пока первый отойдёт на пару ступеней
		for _, b in Places.busy do
			if b.place == "tower" and b.kind == "climb" and now - b.at < Rules.SPACE then
				return
			end
		end
		local walk = Rules.walk(Places.far(player, at))
		local roll = dice()
		-- a: сколько идёт до лестницы в сотых, b: бросок
		Places.set(player, "tower", "climb", math.floor(walk * 100 + 0.5), roll, (Rules.climb(roll, walk)))
	elseif kind == "hang" then
		if #line >= Rules.MEN or not Places.near(player, Rules.AT * (Rules.spot(#line + 1).Position + Vector3.new(0, 3, 0)), Rules.REACH) then
			return
		end
		table.insert(line, player)
		if #line == 1 then
			first = now
		end
		local walk = Rules.walk(Places.far(player, Rules.AT * Rules.spot(#line).Position))
		last = math.max(last, now + walk - Rules.WALK) -- ждём того, кому идти дольше
		Places.set(player, "tower", "hang", #line, -walk)
	elseif kind == "drop" then
		local b = Places.busy[player]
		if b and b.place == "tower" and b.kind == "zip" then
			local n, i, t = b.a % 10, b.a // 10, now - b.at
			if t > Rules.JUMP + 0.6 and t < Rules.stop(n) - 0.5 then
				-- Кто держался за ноги отпустившего, летит вместе с ним
				for other, o in Places.busy do
					if o.place == "tower" and o.kind == "zip" and o.at == b.at and o.a // 10 >= i then
						Places.set(other, "tower", "drop", o.a, t, Rules.DROP, true)
					end
				end
			end
		end
	end
end
local function when(): number
	local ready = last + Rules.WALK + Rules.HANG
	local at = math.min(math.max(first + Rules.WAIT, last + Rules.JOIN), first + Rules.MOST)
	return math.max(if #line >= Rules.MEN then ready + 0.6 else at, ready + 0.3, sent + Rules.NEXT)
end
local function tick(now: number)
	if #line == 0 or now < when() then
		return
	end
	local n = #line
	sent = now
	local roll = dice() -- один бросок на гирлянду: по нему и колокол
	for i, p in line do
		Places.set(p, "tower", "zip", i * 10 + n, roll, Rules.long(n), false, now)
	end
	table.clear(line)
end
local function gone(player: Player, b: Places.Busy)
	local i = b.kind == "hang" and table.find(line, player)
	if not i then
		return
	end
	table.remove(line, i)
	for k = i, #line do
		local p = line[k]
		local was = Places.busy[p]
		local way = was and was.b < 0 and Places.now() - was.at < -was.b
		local walk = Rules.walk(Places.far(p, Rules.AT * Rules.spot(k).Position))
		if way then
			last = math.max(last, Places.now() + walk - Rules.WALK)
		end
		Places.set(p, "tower", "hang", k, if way then -walk else k + 1)
	end
end
local function leave(_: Player, b: Places.Busy): boolean?
	if b.kind ~= "zip" then
		return nil
	end
	local t, n = Places.now() - b.at, b.a % 10
	return if t < Rules.JUMP * 0.5 or t > Rules.hit(n) + Rules.FREE then nil else true
end
function Tower.Init()
	Places.add("tower", { use = use, leave = leave, tick = tick, gone = gone })
end
return Tower
