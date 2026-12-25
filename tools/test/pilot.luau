-- Игрок для проверок: знает все препятствия. Каждое замечает с вероятностью skill, замеченное проходит как человек.
local Balance, Sim, Track, Pieces = require("Balance"), require("Sim"), require("Track"), require("Pieces")
local LANE, SLED = Balance.LANE, 3.2
local Pilot = {}
local SOLID = { block = true, roller = true, swing = true, pulse = true, drop = true, ball = true, column = true, vine = true, pit = true, wheel = true, flame = true, portal = true, fall = true }
-- Мешает ли предмет полосе x к приезду саней. eta: через сколько секунд они там.
local function shut(s, it, x, eta)
	local kind = it.kind
	if kind == "flame" and it.phase > 90 or kind == "portal" and it.model == "good" then return false end
	if kind == "fall" then return x * it.phase < -9 end
	local at = if kind == "ball" or kind == "column" then it.x else Sim.itemX(it, s.t + eta)
	return math.abs(at - x) < it.r + SLED + 0.6
end
-- memory: таблица заезда. Возвращает, куда ехать, прыгать ли и пригибаться ли.
function Pilot.read(s, memory, skill)
	local cost, jump, duck, near, egg = { 0, 0, 0 }, false, false, nil, nil
	local now = math.clamp(math.floor(s.x / LANE + 0.5), -1, 1) + 2
	for index = math.max(0, math.floor((s.d - 260) / Track.CHUNK)), math.floor((s.d + s.v * 1.5) / Track.CHUNK) do
		for _, it in Sim.chunk(s, index) do
			if s.taken[it.id] then continue end
			local d = Pieces.d(it, s.t)
			local eta = (d - s.d) / (s.v + if it.kind == "column" then Pieces.ROLL else 0)
			if it.kind == "egg" and eta > 0 and eta < 1.1 then egg = it.x end
			if eta > 1.5 then continue end
			local key = math.floor(it.d / 8)
			if memory[key] == nil then memory[key] = math.random() < skill end
			if not memory[key] then continue end
			if it.kind == "thin" and s.d > it.d - s.v * 0.3 and s.d < it.d + it.move then
				local lane = it.x // LANE + 2
				near = near or it.x
				cost[lane] += if (it.on or 0) > 0.22 then 6 elseif it.on then 0.4 else 0.6
			elseif it.kind == "wheel" and math.abs(d - s.d) < Pieces.ARM + s.v * 0.3 and not s.air then
				for soon = 0.1, 0.22, 0.06 do
					if Pieces.arm(it, s.t + soon, s.x - it.x, s.d + s.v * soon - d, 4.5) then jump = true end
				end
			end
			if eta < 0.03 then continue end
			if it.kind == "bar" then duck = duck or eta < 0.24
			elseif it.kind == "log" and it.h < 9 or it.kind == "fall" then jump = jump or eta < 0.24 end
			for lane = 1, 3 do
				local x = (lane - 2) * LANE
				if it.kind == "bounce" and it.model == "jelly" then
					near = near or it.x
					if math.abs(x - it.x) > 6 then cost[lane] += 3 end
				elseif SOLID[it.kind] then
					near = near or it.x
					if shut(s, it, x, eta) then cost[lane] += 10 / (0.5 + eta) end
				end
			end
		end
	end
	if not near then return egg or s.x, jump, duck, egg == nil end
	local best, to = 1e9, now
	for lane = 1, 3 do
		local all = cost[lane] + math.abs(lane - now) * 0.35 + if math.abs(lane - now) == 2 then cost[2] * 0.4 else 0
		if all < best then best, to = all, lane end
	end
	return (to - 2) * LANE, jump, duck, false
end
return Pilot
