-- Вылупление целиком: egg:sun_lion, egg:inferno_dragon. Удары стоят по часам, камеры и скорость задаёт shots.mjs.
-- Метки дубля (cut): hit1…hit6 удары, brace тишина, act взрыв и появление. Имени зверя в записи нет: сцена кончается раньше.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch, Eye = mod("Hatch"), mod("HatchEye")
World.indoors = true
math.randomseed(7)
local EGG = { sun_lion = "egg_desert", inferno_dragon = "egg_lava" }
local WAY = { sun_lion = 2, inferno_dragon = 1 } -- рисунок трещин: у льва глаз справа, лапа слева
local TAPS = { 0.4, 0.8, 2.6, 3.4, 5, 5.3 } -- пробный, скол и глаз, свет, лапа, качка, последний
local e = Hatch.begin({ s = ARG, m = "normal", x = 0, egg = EGG[ARG], way = WAY[ARG] })
local made, t, hits = 0, 0, 0
local function tick(dt)
	made += 1
	if made % 30 == 0 then task.wait() end
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
end
tick(1 / HZ)
cut("egg")
local was = ""
local KEEP = ARG == "sun_lion" -- у дракона в ролик идёт только появление
for _ = 1, HZ * 13 do
	if TAPS[hits + 1] and t >= TAPS[hits + 1] - 1e-4 then hits += 1 cut("hit" .. hits) e:tap() end
	Eye.point(Vector2.new(if t < 1.85 then 1100 else 60, 330)) -- палец: зверь косится вправо, потом прямо в камеру плана egg2
	tick(1 / HZ) t += 1 / HZ
	if e.phase ~= was then was = e.phase cut(was) print(was, t) end
	if e.phase == "act" and e.t > e.time - 0.15 then break end
	if KEEP or e.phase == "act" then snap() end
end
e:destroy()
return tapeOut()
