-- Пропасти есть в каждом мире, перед трамплином и на месте приземления чисто. Состав и сила яйца йети по мирам, первое яйцо. bash out/lt.sh gaps
require("Cf")
local Track, Zones, Balance, Hills = require("Track"), require("Zones"), require("Balance"), require("Hills")
local Eggs, PetData = require("Eggs"), require("PetData")
local bad = 0
local function check(name, v, got) if not v then bad += 1 print("FAIL", name, got) end end
local SEEDS = 40
local count, tight = {}, {}
for seed = 1, SEEDS do
	local last = Zones.list[#Zones.list].start + 12000
	for index = 1, last // Track.CHUNK do
		for _, item in Track.chunk(seed, index) do
			if item.kind == "gap" and item.model ~= "float" then
				local z = Zones.indexAt(item.d)
				count[z] = (count[z] or 0) + 1
				local to = item.d - 18 + Balance.paceAt(item.d) * 1.45
				for k = index, index + 2 do
					for _, o in Track.chunk(seed, k) do
						if o.kind ~= "coin" and o.kind ~= "egg" and o.kind ~= "power" and o.kind ~= "gap" and o.kind ~= "ramp" and o.kind ~= "boost" and not o.side and o.d > item.d - 60 and o.d < to then
							tight[z] = (tight[z] or 0) + 1
						end
					end
				end
			end
		end
	end
end
for z = 1, #Zones.list do
	print(`мир {z}: пропастей на трассу {(count[z] or 0) / SEEDS}, тесно {tight[z] or 0}`)
	check("пропасти есть", (count[z] or 0) / SEEDS >= 0.9, z) -- в снегу часть места занимает дорога с вопросом
	check("приземление чистое", (tight[z] or 0) == 0, z)
end
local function mean(egg) local s = 0 for _, o in Eggs.odds(egg, 1) do s += o.chance / 100 * math.min(PetData.pets[o.id].power, 1e9) end return s end
for z = Eggs.YETI, 8 do
	local yeti, own = Eggs.of("egg_yeti", z), Eggs.eggs[Eggs.forZone(z)]
	print(`мир {z}: яйцо йети {math.floor(mean(yeti))}, своё {math.floor(mean(own))}`)
	check("йети сильнее своего", mean(yeti) > mean(own), z)
	local king = 0
	for _ = 1, 20000 do if Eggs.species(yeti, 1, math.random()) == "yeti_king" then king += 1 end end
	check("король 1 из 100", king > 130 and king < 280, king)
end
local got = {}
for _ = 1, 50000 do local id = Eggs.first(math.random()) got[id] = (got[id] or 0) + 1 end
for id, n in got do print("первое яйцо", id, n / 500) end
print("плохо", bad)
