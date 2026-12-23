-- Вылупление целиком: egg:sun_lion и другие. Камеры и скорость задаёт shots.mjs, поэтому после переделки сцен достаточно переснять дубль.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch = mod("Hatch")
World.indoors = true
local EGG = { sun_lion = "egg_desert", inferno_dragon = "egg_lava", crystal_dragon = "egg_crystal", phoenix = "egg_lava", storm_wolf = "egg_snow" }
local e = Hatch.begin({ s = ARG, m = "normal", x = 0, egg = EGG[ARG] or "egg_snow" })
local made, act = 0, 0
local function tick(dt)
	made += 1
	if made % 30 == 0 then task.wait() end
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
end
tick(1 / FPS)
cut("egg")
local hits, was = 0, ""
for i = 1, 400 do
	if e.phase == "egg" and i % 12 == 6 and hits < e.need then hits += 1 cut("hit" .. hits) e:tap() end -- удар раз в 0,4 с, на долю
	tick(1 / FPS)
	if e.phase ~= was then was = e.phase cut(was) end
	if e.phase == "act" then act += 1 / FPS if act > 5.2 then break end end
	snap()
end
e:destroy()
return tapeOut()
