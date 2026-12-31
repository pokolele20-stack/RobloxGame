-- Подсечка (docs/third.md): верёвка, ватрушка и лапа. python3 tools/test/bundle.py tools/test/snare.luau && luau out/test.luau
-- 30 и 60 кадров в секунду дают одно и то же, верёвка только тянет и не растягивается, рывков скорости нет, хранитель отстаёт и догоняет.
local Snare, Skid = require("Snare"), require("Skid")
local bad, worst = 0, { long = 0, fps = 0, back = 0, aim = 0 }
local function fail(...) bad += 1 print("НЕ ПРОШЛО", ...) end
local function ride(fps, v, x, z, gx, gz, side, hit, wave)
	local s = Snare.new(side, hit, { x = 15, z = 21 }, x, z, 0, 0, gx, gz)
	local path, ready = {}, nil
	for i = 1, 4 * fps do
		local t = i / fps
		local sx, svx = wave * math.sin(3 * t), wave * 3 * math.cos(3 * t)
		Snare.step(s, 1 / fps, sx, svx, v)
		local px, pz = if s.held and not s.slip then s.px else s.hx, if s.held and not s.slip then s.pz else Snare.HOOK
		local long = math.sqrt((s.x - px) ^ 2 + (s.z - pz) ^ 2) + (if s.held and not s.slip then math.sqrt((s.px - s.hx) ^ 2 + (s.pz - Snare.HOOK) ^ 2) else 0)
		if t > 0.3 then if long - Skid.LONG > worst.long then worst.long = long - Skid.LONG worst.who = string.format("v %d x %.0f z %.0f t %.2f wave %d held %s slip %s", v, x, z, t, wave, tostring(s.held), tostring(s.slip)) end end
		if s.x ~= s.x or s.z ~= s.z or s.gz ~= s.gz then fail("не число", v, side) break end
		if math.abs(s.x - sx) < 8.5 and s.z < 9 and t > 0.4 then fail("ватрушка у саней", v, side, t, s.z) break end
		if t > Snare.HIT + (if hit then Snare.LIE else Snare.HOP) and Snare.back(s, 1 / fps, gz + 14, v) and not ready then ready = t end
		if i % (fps // 30) == 0 then table.insert(path, { s.x, s.z, s.gx, s.gz, hit and s.held or 0 }) end
	end
	if hit and not s.held then fail("лапа не попала", v) end
	return path, ready, s
end
local n = 0
for _, v in { 45, 64, 110, 160, 220, 300 } do
	for _, side in { -1, 1 } do
		for _, from in { { 13, 6 }, { 5, 20 }, { 0, 21 }, { 13, 14 } } do
			for _, gap in { 10, 24, 38, 50 } do
				for _, wave in { 0, 3 } do
					for _, hit in { true, false } do
						n += 1
						local a, ready = ride(60, v, side * from[1], from[2], -30 * side, gap + 6, side, hit, wave)
						local b = ride(30, v, side * from[1], from[2], -30 * side, gap + 6, side, hit, wave)
						for i, p in a do for k = 1, 4 do if math.abs(p[k] - b[i][k]) > worst.fps then worst.fps = math.abs(p[k] - b[i][k]) worst.where = string.format("v %d k %d t %.2f wave %d hit %s", v, k, i / 30, wave, tostring(hit)) end end end
						if not ready then fail("не догнал", v, side, gap, hit) else worst.back = math.max(worst.back, ready) end
						local at = a[math.floor(Snare.HIT * 30)]
						worst.aim = math.max(worst.aim, math.abs(at[1] + 13 * side))
					end
				end
			end
		end
	end
end
print(string.format("случаев %d, не прошло %d; верёвка длиннее на %.2f, 30 и 60 к/с расходятся на %.2f, догнал к %.2f с, ватрушка мимо середины на %.1f", n, bad, worst.long, worst.fps, worst.back, worst.aim))
print(worst.who, worst.where)
