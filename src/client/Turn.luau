--!strict
-- Чья очередь менять позу. Зверей в лагере до сорока, и поза каждого считается по костям, поэтому время на них за кадр ограничено.
-- Пока его хватает, все, кто рядом, шевелятся каждый кадр. Не хватает (слабый телефон, полный сервер): все реже понемногу и по очереди.
local Turn = {}

local LIMIT = 0.003 -- секунд на позы за кадр
local price, need, load, spent = 0.0002, 0, 1, 0 -- цена одной позы, сколько поз просят за кадр, во сколько раз реже они выходят, сколько потрачено в этом кадре

function Turn.frame()
	load += (math.clamp(need * price / LIMIT, 1, 6) - load) * 0.1
	need, spent = 0, 0
end

-- owed: сколько секунд поза не менялась. far: далеко ли от камеры. calm: стоит на месте.
function Turn.due(owed: number, far: number, calm: boolean): boolean
	local rare = if far < 150 then 1 elseif far < 230 then 2 elseif far < 330 then 3 else 5
	if calm and far > 80 then
		rare = math.max(rare, 2)
	end
	need += 1 / rare
	local wait = rare * (1 + (load - 1) * math.clamp((far - 20) / 60, 0.3, 1)) -- ближние уступают последними
	return owed > (wait - 0.5) / 60 and (spent < LIMIT or owed > (wait * 2 + 1) / 60)
end

-- Поза посчитана: since это os.clock() перед ней.
function Turn.done(since: number)
	local took = os.clock() - since
	spent += took
	price += (math.min(took, 0.004) - price) * 0.05
end

return Turn
