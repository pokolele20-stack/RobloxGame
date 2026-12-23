--!strict
-- Прыжок зверя через пропасть и препятствие. Начинается заранее: присел, оттолкнулся, пролетел, приземлился.
-- Время полёта одинаковое на любой скорости. Начатый прыжок всегда доводится до конца, даже если сани уже свернули.
local Sim = require(script.Parent.Sim)
local Track = require(script.Parent.Track)

-- Откуда, докуда и какой высоты. Без to прыжка нет.
export type Hop = { from: number, to: number?, tall: number }

local Leap = {}
local AIR, READY, LATE, SHORT = 0.33, 0.17, 0.09, 0.52 -- половина полёта, присед, самый короткий присед, самый короткий полёт; секунды
local HURDLE = { block = true, roller = true, drop = true, bounce = true }

function Leap.new(): Hop
	return { from = 0, tall = 0 }
end

-- Высота зверя на расстоянии d и насколько он присел перед толчком. small: прыгать и через препятствия.
function Leap.at(hop: Hop, s: Sim.State, d: number, x: number, half: number, small: boolean): (number, number)
	local v = math.max(s.v, 40)
	if hop.to and d < hop.from - 150 then
		hop.to = nil
	end
	if not hop.to then
		local near = math.huge
		for index = math.max(0, math.floor(d / Track.CHUNK)), math.floor((d + v * (AIR + READY) + 10) / Track.CHUNK) do
			for _, item in Sim.chunk(s, index) do
				local from, to, tall = 0, 0, 0
				if item.kind == "gap" then
					local extra = math.max(5, (v * AIR * 2 - (item.move :: number)) / 2)
					from, to, tall = item.d - extra, item.d + (item.move :: number) + extra, 16
				elseif small and HURDLE[item.kind] and not s.taken[item.id] then
					-- Где окажется зверь, когда добежит: сани сейчас поворачивают.
					local wait = (item.d - d) / v
					if math.abs(Sim.itemX(item, s.t + wait) - x - s.vx * math.min(wait, 0.4)) >= item.r + half then
						continue
					end
					from, to, tall = item.d - v * AIR, item.d + v * AIR, 11.5
				end
				-- Поздно свернули: приседает короче, а если препятствие уже под носом, бежит мимо. Мгновенных прыжков нет.
				if tall > 0 and item.d > d + v * LATE * 1.6 and item.d < near and from - v * READY <= d then
					near = item.d
					hop.from, hop.tall = math.max(from, d + v * LATE), tall
					hop.to = math.max(to, hop.from + v * SHORT)
				end
			end
		end
	end
	local to = hop.to
	if not to then
		return 0, 0
	elseif d < hop.from then
		return 0, math.clamp(1.15 - (hop.from - d) / (v * READY), 0, 1)
	end
	local u = (d - hop.from) / (to - hop.from)
	if u >= 1 then
		hop.to = nil
		return 0, 0
	end
	return hop.tall * 4 * u * (1 - u), 0
end

return Leap
