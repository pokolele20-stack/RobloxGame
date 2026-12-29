-- на что уходит время крупных в спокойном дворе
local Walk, Decor, Yard = require("Walk"), require("Decor"), require("Yard")
for _, s in { "astral_leviathan", "frost_mammoth", "void_tarasque", "storm_wolf", "frost_jerboa" } do
	local T = {}
	local n, turnT = 0, 0
	for y = 1, 3 do for seed = 1, 6 do
		local S = Walk.new(Decor.START[y], seed * 31, 0)
		for _, o in { s, "lava_babirusa", "storm_wolf", "frost_jerboa", "celestial_qilin" } do if #S.pets < 3 then local free = true for _, a in S.pets do free = free and a.role ~= Yard.ROLE[o] end if free then Walk.add(S, { role = Yard.ROLE[o], s = o, m = "normal" }) end end end
		while Walk.step(S, 300) do end
		local a for _, p in S.pets do if p.s == s then a = p end end
		if not a then continue end
		for _, l in a.legs do local d, w = 0, 0 for i = 2, #l.x do d += math.sqrt((l.x[i] - l.x[i-1])^2 + (l.z[i] - l.z[i-1])^2) w += math.abs(l.w[i] - l.w[i-1]) end T[l.how] = (T[l.how] or 0) + l.b - l.a T["путь " .. l.how] = (T["путь " .. l.how] or 0) + d if l.how ~= "leap" then for i = 2, #l.x do if (l.x[i] - l.x[i-1])^2 + (l.z[i] - l.z[i-1])^2 < 1e-4 then turnT += 0.15 end end end end
		for _, e in a.acts do local k = if e.cx >= 0 then "у вещи" else e.act T[k] = (T[k] or 0) + math.min(300, e.b) - e.a if e.cx >= 0 then n += 1 end end
		for k, v in S.stat do T["# " .. k] = (T["# " .. k] or 0) + v end
	end end
	local line = {} for k, v in T do table.insert(line, string.format("%s %.0f", k, v)) end table.sort(line)
	print(s, "вещей на 50 с", string.format("%.2f", n / (18 * 6)), "поворот на месте", math.round(turnT), table.concat(line, ", "))
end
