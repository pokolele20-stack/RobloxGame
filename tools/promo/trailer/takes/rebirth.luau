-- Сцена перерождения целиком (reborn.mjs): звери, кольца монет, камни, столб света и волна. Самого игрока играет кукла площадки, двойник остаётся меткой места.
_G.Near = 1500
setup({ "inferno_dragon:normal:300", "sun_lion:normal:300" }, "sled_husky")
State.data.best = 3000
local Reborn = mod("Reborn")
World.indoors = true
math.randomseed(7)
local e = Reborn.begin({ was = 1, will = 1.3, slot = false })
local made = 0
local function tick(dt)
	made += 1
	if made % 30 == 0 then task.wait() end
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
end
tick(1 / HZ)
for _ = 1, HZ * 8 do tick(1 / HZ) snap() end
local p = e.here print("место", p.X, p.Y, p.Z) local w = Hatch and Hatch.STAGE or mod("Hatch").STAGE print("сцена", w.Position.X, w.Position.Y, w.Position.Z, w.LookVector.Z)
for i, q in e.pets do print("зверь", i, q.rig.id, q.x, q.z, q.h) end
e:destroy()
return tapeOut()
