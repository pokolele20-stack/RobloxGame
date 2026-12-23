--!strict
-- Прыжок зверя через пропасть и препятствие. Начинается заранее: присел, оттолкнулся, пролетел, приземлился.
-- Время полёта одинаковое на любой скорости. Начатый прыжок всегда доводится до конца, даже если сани уже свернули.
local Sim = require(script.Parent.Sim)
local Track = require(script.Parent.Track)

-- Откуда, докуда и какой высоты. Без to прыжка нет.
export type Hop = { from: number, to: number?, tall: number, tau: number?, land: number?, vault: boolean? } -- tau: фаза для позы (Jump), land: где приземлился

local Leap = {}
local AIR, READY, LATE, SHORT = 0.33, 0.17, 0.09, 0.52 -- половина полёта, присед, самый короткий присед, самый короткий полёт; секунды
local TOP = 7 -- верх препятствия, куда наступает зверь
local HURDLE = { block = true, roller = true, drop = true, bounce = true }

function Leap.new(): Hop
	return { from = 0, tall = 0 }
end

-- Подъём 45 % времени, спуск быстрее: иначе зверь висит в воздухе. С опорой: вскочил, пробежал по верху, спрыгнул.
local function arc(hop: Hop, u: number): number
	if hop.vault then
		if u < 0.34 then
			return TOP * (1 - (1 - u / 0.34) ^ 2)
		elseif u < 0.6 then
			return TOP
		end
		local q = (u - 0.6) / 0.4
		return TOP * (1 - q ^ 2.2) + 15 * q * (1 - q) ^ 2
	end
	return hop.tall * (if u < 0.45 then 1 - (1 - u / 0.45) ^ 2 else 1 - ((u - 0.45) / 0.55) ^ 2)
end

Leap.style = 0
Leap.LOAD, Leap.LAND, Leap.HIGH = { 0.2, 0.22, 0.16 }, 0.24, { 1, 1.3, 1 }
Leap.TOP = TOP

-- Высота зверя на расстоянии d и насколько он присел перед толчком. small: прыгать и через препятствия.
function Leap.at(hop: Hop, s: Sim.State, d: number, x: number, half: number, small: boolean): (number, number)
	local v = math.max(s.v, 40)
	local style = Leap.style
	local READY = if style > 0 then Leap.LOAD[style] else READY
	hop.tau = nil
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
					hop.vault = style == 3 and item.kind == "block"
					if style > 0 then
						hop.tall *= Leap.HIGH[style]
					end
				end
			end
		end
	end
	local to = hop.to
	if not to then
		if hop.land and style > 0 then
			local after = (d - hop.land) / (v * Leap.LAND)
			hop.tau = if after >= 0 and after < 1 then 1 + after else nil
		end
		return 0, 0
	elseif d < hop.from then
		if style > 0 then
			hop.tau = math.clamp((d - hop.from) / (v * READY), -1, 0)
			return 0, 0
		end
		return 0, math.clamp(1.15 - (hop.from - d) / (v * READY), 0, 1)
	end
	local u = (d - hop.from) / (to - hop.from)
	if u >= 1 then
		hop.to, hop.land = nil, to
		hop.tau = if style > 0 then 1 else nil
		return 0, 0
	end
	if style > 0 then
		hop.tau = u
		return arc(hop, u), 0
	end
	return hop.tall * 4 * u * (1 - u), 0
end

return Leap
