-- Путь таза и плеч за шаг у каждой походки: по нему tools/preview/gait.py подбирает живой шаг. Дописывается к началу tools/test/mountride.luau.
born() sit()
HZ = 60
local one = Mount.all[me]
local b = one.body
local out = { s = b.s, legs = {}, gaits = {} }
for _, l in b.legs do
	out.legs[l.name] = { h = { l.h.Y / b.s, l.h.Z / b.s }, v1 = { l.v1.Y / b.s, l.v1.Z / b.s }, v2 = { l.v2.Y / b.s, l.v2.Z / b.s }, a = { l.a.Y / b.s, l.a.Z / b.s }, tip = l.tip / b.s, bend = l.bend, front = l.front }
end
for _, k in { 0.18, 0.3, 0.45, 0.7, 1 } do
	stick = V3(0, 0, -k) run(1.6)
	local rows, last, from, turns = {}, b.phase, now, 0
	run(2.5, function()
		if b.phase < last - 0.5 then turns += 1 if turns == 1 then from = now end if turns > 1 then rows.long = (now - from) / (turns - 1) end end
		last = b.phase
		if turns < 1 then return end
		local row = { b.phase }
		for _, l in b.legs do
			local up = if l.front then b.chest else b.body * CF(l.up)
			local hip = up * (l.h - l.up)
			table.insert(row, math.floor(hip.Y / b.s * 1e4) / 1e4) table.insert(row, math.floor(hip.Z / b.s * 1e4) / 1e4)
		end
		table.insert(rows, row)
	end)
	local off, names = {}, {}
	for i, l in b.legs do off[l.name] = l.off names[i] = l.name end
	table.insert(out.gaits, { name = b.gait, k = k, v = b.info.speed / b.s, long = rows.long, duty = b.duty, off = off, names = names, rows = table.move(rows, 1, #rows, 1, {}) })
end
print("GAIT" .. game:GetService("HttpService"):JSONEncode(out) .. "END")
if true then return "x" end
