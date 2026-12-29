-- Не висит ли друг там, где садился на горке, пока сам уже в сугробе. Числа, без картинок. Перед ней идут head, rec и places.
-- По сети тело друга до конца дела стоит на месте старта, а каждый кадр анимация Roblox возвращает его суставы.
local Rules = require(Shared.Hill)
local Y = Rules.AT
local out = {}
local seat = Y * Rules.seat(1)
stand(real, Y * CF(8, Rules.TOP, 9))
warmup()
local p, m = guest(1)
stand(m, seat)
VIEW, view, base = { me = { V3(0, Rules.TOP + 5, -20), V3(0, Rules.TOP, 0), 70 } }, "me", Y -- смотрю на верх горки, сугроб за спиной
local n, i, roll = 1, 1, 0.05
local start = now
local jump, was, hung, frames = 0, nil, 0, 0
local function watch(sec, label)
	for _ = 1, math.max(1, math.floor(sec * 60)) do
		for _, b in bodies do if b.model == m then for j in b.joints do j.Transform = CFrame.identity end end end
		cam.CameraType = Enum.CameraType.Custom
		step(1 / 60)
		local torso = (m:FindFirstChild("LowerTorso") or m.Torso).Position
		frames += 1
		jump = math.max(jump, (torso - (was or torso)).Magnitude) was = torso
		if (torso - seat.Position).Magnitude < 7 then hung += 1 end
	end
	out[#out + 1] = `{label}: кадров {frames}, из них тело наверху {hung}, самый большой скачок {jump // 0.1 / 10} studs` frames, hung, jump = 0, 0, 0
end
set(p, "hill", "ride", i * 10 + n, roll)
watch(Rules.PUSH + 1, "толчок (наверху ему ещё место)")
frames, hung = 0, 0
watch(Rules.hit(n, i) - now + start, "спуск и полёт")
watch(Rules.long(n, i, roll) - (now - start), "в сугробе")
p.attrs.Place = nil
watch(0.35, "отпустили, по сети ещё наверху")
local there = Place.all[p].shown
for k = 1, 3 do -- едет по сети в три кадра
	stand(m, CF(seat.Position:Lerp(there.Position, k / 3)))
	watch(1 / 60, "кадр в пути")
end
watch(1, "доехал")
out[#out + 1] = `кончил в {((m:FindFirstChild("LowerTorso")).Position - there.Position).Magnitude // 0.1 / 10} studs от места, суставы свои: {Place.all[p] == nil}`
print(table.concat(out, "\n")) return "[]"
