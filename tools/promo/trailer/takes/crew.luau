-- «Размер», вторая часть: те же пять зверей в одной упряжке срываются с места. Рост в заезде считает сама игра (Party.new).
setup({ "frost_jerboa:normal:0", "lava_babirusa:normal:2000", "magma_therizino:normal:5000", "frost_mammoth:normal:7000", "yeti_king:normal:18000" }, "sled_husky")
RunView.begin(false, 2, State.data.stats)
roll(2.6)
hold.lead, hold.v = 320, 2
local BASE = Zones.list[2].start + 1500
place(2, BASE)
wipe(BASE - 60, BASE + 1100) TV.fill(BASE - 60, BASE + 1100)
if GuardT.rig then GuardT.rig:destroy() GuardT.rig = nil end
local t = 0
run(2, 60, false, bare)
for i, p in crew.pets do print(i, p.rig.id, "рост", p.rig.size.Y, "ширина", p.rig.size.X, "впереди", p.ahead, "вбок", p.lane) end
for _ = 1, math.floor(8.5 * HZ) do
	t += 1 / HZ
	local u = math.clamp((t - 0.7) / 1.3, 0, 1)
	hold.v = 2 + 72 * u * u * (3 - 2 * u)
	steady() bare() step(1 / HZ, true)
end
return tapeOut()
