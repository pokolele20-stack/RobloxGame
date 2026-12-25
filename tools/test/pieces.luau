-- Большие препятствия миров: каждое проходится без единого удара, если знать, что делать. Проверяет перебором: на каждой развилке пробует все действия.
local Balance, Sim, Track, Zones, Pieces = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Pieces")
local ACTS = { {}, { steer = -1 }, { steer = 1 }, { jump = true }, { duck = true } }
local function copy(v) if type(v) ~= "table" then return v end local out = {} for k, one in v do out[k] = copy(one) end return out end
-- Кусок пути длиной 0,2 с с одним нажатием в начале. Возвращает новое состояние или nil после удара.
local function leg(s, act)
	local n = table.clone(s)
	n.live, n.cue, n.taken, n.near, n.chunks, n.eggs = {}, table.clone(s.cue), table.clone(s.taken), table.clone(s.near), table.clone(s.chunks), {}
	for i, item in s.live do n.live[i] = table.clone(item) end
	for i = 0, 5 do
		n.lead = 90
		for _, e in Sim.step(n, 1 / 30, { steer = if i == 0 then act.steer or 0 else 0, jump = i == 0 and act.jump or false, duck = i == 0 and act.duck, nitro = false }) do
			if e.kind == "crash" or e.kind == "vine" then return nil end
		end
		if n.y <= 0 then
			for index = math.floor((n.d - 260) / Track.CHUNK), math.floor(n.d / Track.CHUNK) do
				for _, it in Sim.chunk(n, index) do assert(it.kind ~= "gap" or n.taken[it.id] or n.d < it.d + 1 or n.d > it.d + it.move - 1, "сани упали в пропасть") end
			end
		end
	end
	return n
end
local ONLY = nil
local total, bad, count, first = 0, 0, {}, {}
for zone, z in Zones.list do
	for seed = 1, 3 do
		local seedN = seed * 7717 + zone
		local stats = Balance.runStats(1, {}, Balance.sledList[1])
		stats.cruise, stats.shields = Balance.paceAt(z.start + 3000), 0
		local done = 0
		for index = math.ceil((z.start + 1000) / Track.CHUNK), math.floor((z.start + 7500) / Track.CHUNK) do
			local piece = Track.piece(seedN, index)
			if piece and done < 8 then
				done += 1
				total += 1
				count[piece.which] = (count[piece.which] or 0) + 1
				local s = Sim.new(seedN, stats, false, nil, 1, nil, true)
				s.d, s.v, s.zone, s.giantNext, s.wildNext, s.energy = piece.from - stats.cruise * 2.4, stats.cruise, zone, 0, 99, 0
				-- Рядовые препятствия рядом проверяет track, здесь только большое.
				for i = index - 3, index + 3 do for _, item in Sim.chunk(s, i) do if item.d < piece.from - 5 or item.d > piece.to + 5 then s.taken[item.id] = true end end end
				local front = { s }
				while front[1] and front[1].d < piece.to + 20 do
					local next, seen = {}, {}
					for _, one in front do
						for _, act in ACTS do
							local n = leg(one, act)
							if n then
								local key = n.lane .. "/" .. math.round(n.x / 4) .. "/" .. math.round(n.y / 3) .. "/" .. math.sign(n.vy) .. "/" .. math.round(n.duck * 4)
								for _, item in n.live do if item.on then key ..= item.id .. ":" .. math.round(item.on * 8) end end
								if not seen[key] then seen[key] = true table.insert(next, n) end
							end
						end
					end
					front = next
				end
				if not front[1] then bad += 1 first[piece.which] = first[piece.which] or `зерно {seedN} кусок {index} мир {zone}` end
			end
		end
	end
end
print("больших препятствий", total, "непроходимых", bad)
for which, n in count do print(which, n, first[which] or "") end
assert(bad == 0, "есть непроходимое")
