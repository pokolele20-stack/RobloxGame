-- heroes:1 … heroes:4: последний кадр вылупления у всех зверей, около десяти за раз. heroes:sun_lion,phoenix только эти.
Hud.init()
local Hatch, Fx = mod("Hatch"), mod("Fx")
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local ids, part = {}, tonumber("--ARG")
for id, p in PetData.pets do if part or string.find("," .. "--ARG" .. ",", "," .. id .. ",", 1, true) then table.insert(ids, { id, p.zone * 10 + p.rarity }) end end
table.sort(ids, function(a, b) return a[2] < b[2] or a[2] == b[2] and a[1] < b[1] end)
for i, row in ids do
	if part and (i - 1) % 4 + 1 ~= part then continue end
	local e = Hatch.begin({ s = row[1], m = "normal", x = 0, new = true })
	local left = e.time + 2.6
	while left > 0 do e:step(1 / 20) Fx.update(1 / 20) World.update(1 / 20) Rig.flush() left -= 1 / 20 end
	shot(string.format("hero_%02d_%s", i, row[1]))
	e:destroy()
end
return done()
