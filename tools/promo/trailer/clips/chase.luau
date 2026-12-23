-- Погоня: вид игрока из-за саней, йети бежит сбоку и сносит препятствия; потом спереди, длинным объективом.
setup({ "sun_lion:normal:300", "storm_wolf:normal:300" }, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
s.wildNext = 999 -- дикие звери не отвлекают
local function go(d, v, lead) s.d, s.v, s.lead, s.x, s.vx, s.y, s.air, s.ghost, s.slow = d, v, lead, 0, 0, 0, false, 0, 0 end
go(560, 95, 40)
for i = 1, 45 do frame(1 / FPS) s.lead = 90 end
cut("ride")
for i = 1, 90 do
	frame(1 / FPS) s.lead = 90
	local cam = WS.CurrentCamera -- у зверей трёхсотого уровня игра отводит камеру далеко, ролику нужны крупные звери
	cam.CFrame += (root.Position - cam.CFrame.Position) * 0.3
	snap()
end
go(1000, 100, 24)
for i = 1, 30 do frame(1 / FPS) s.lead = 24 end
cut("front")
for i = 1, 60 do frame(1 / FPS) s.lead = 24 look(88 - i * 0.12, 11, 3.6, 0, 0, 10, 40) snap() end
return tapeOut()
