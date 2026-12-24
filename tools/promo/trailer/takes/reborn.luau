-- Забеги для «He gave it all away»: reborn:a упряжка с разгона упирается в закрытые ворота леса, reborn:p те же ворота распахиваются на ходу, reborn:n упирается в следующие, кристальные.
-- Удар играет сцена (reborn.mjs): в записи сани просто встают у створок.
_G.Near = 1500
setup({ "inferno_dragon:normal:300", "sun_lion:normal:300" }, "sled_husky")
local GateT = mod("Gate")
local world = if ARG == "n" then 2 else 1
RunView.begin(false, 1, State.data.stats, nil, nil, world, world)
roll(2.6)
s.stop = nil
local gate = Zones.list[world + 1].start
local nose = crew.length + 3 -- где морда вожака относительно саней
local stop = gate - nose
hold.v, hold.lead, hold.side = if ARG == "p" then 96 else 78, 130, 1
local WARM, RUN = 2.5, 1.6
place(world, stop - hold.v * (WARM + RUN))
wipe(stop - 900, stop + 900)
local clock, hit = -WARM, false
local function each()
	clock += 1 / HZ
	local g = GateT.get(world + 1)
	if not g then return end
	if ARG == "p" then
		if s.d > stop - 24 and not hit then hit = true g:burst() g:play("glad") end
	elseif s.d >= stop then
		hold.v, s.d = 0, stop
		if not hit then hit = true print("УДАР", clock, s.d) g:bump(2.6) g:play("no") end
	end
	bare()
end
run(WARM, HZ, false, each)
print("ворота", gate, "нос", nose, "есть", GateT.get(world + 1) ~= nil)
run(({ a = 5.5, p = 4.2, n = 6 })[ARG], HZ, true, each)
print("конец", s.d)
return tapeOut()
