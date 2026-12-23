-- Вылупления: яйцо трескается от ударов по долям, из кристалла вырывается дракон; следом из пепла встаёт феникс.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch = mod("Hatch")
World.indoors = true
local e
local function step(dt)
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
	local cam = WS.CurrentCamera -- в игре под зверем висит имя, здесь его нет: берём зверя крупнее
	cam.FieldOfView = if e.phase == "egg" then 47 else 34 -- яйцо подпрыгивает от удара, ему нужен запас сверху
	cam.CFrame *= CFrame.Angles(if e.phase == "egg" then 0.05 else 0.035, 0, 0)
end
e = Hatch.begin({ s = "crystal_dragon", m = "normal", x = 0, egg = "egg_crystal" })
step(1 / FPS)
cut("egg")
for i = 0, 160 do
	if i == 13 or i == 25 or i == 37 or i == 48 then e:tap() end
	-- четвёртый удар на последней доле, скорлупа лопается ровно через долю; кристаллы растут быстрее, чем в игре, дракон
	-- движется медленнее: иначе за ним до склейки вырастает медаль с наградой
	step(if e.phase == "egg" and e.hits >= 4 then 0.29 / 12 elseif e.phase ~= "act" then 1 / FPS elseif e.t < 2.2 then 2.2 / 23.7 else 0.78 / FPS)
	snap()
end
e:destroy()
e = Hatch.begin({ s = "phoenix", m = "normal", x = 0 })
while e.t < 1.05 do step(1 / FPS) end
cut("phoenix")
for _ = 1, 118 do step(0.88 / FPS) snap() end
return tapeOut()
