-- Размеры и места частей каждой глыбы при росте 1: нужны tools/preview/panreach.py.
local Ammo = mod("Ammo")
for _, id in { "ob_ammo_ice", "mate_stump", "crystal_o2", "ob_column", "candy_r", "lava_r", "shroom_o2", "space_s", "mate_pan" } do
	local t = Ammo.make(id, 1)
	for _, p in t.parts do
		local c = { p.rest:GetComponents() }
		for i, v in c do c[i] = string.format("%.4f", v) end
		print("ЧАСТЬ", id, p.part.Name, string.format("%.4f,%.4f,%.4f", p.size.X, p.size.Y, p.size.Z), table.concat(c, ","))
	end
end
