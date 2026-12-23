-- Вылупления: яйцо трескается от ударов по долям, из кристалла вырывается дракон.
setup({ "storm_wolf:normal:300" }, "sled_husky")
local Hatch = mod("Hatch")
World.indoors = true
local e, made = nil :: any, 0
local function step(dt)
	made += 1
	if made % 40 == 0 then task.wait() end -- облако обрывает долгую работу без передышки
	tapeClock += dt
	e:step(dt) FxRec.update(dt) World.update(dt) Rig.flush()
	local cam = WS.CurrentCamera -- в игре под зверем висит имя, здесь его нет: берём зверя крупнее
	cam.FieldOfView = if e.phase == "act" then 35 else 44 -- яйцо подпрыгивает от удара, ему нужен запас сверху
	cam.CFrame *= CFrame.Angles(if e.phase == "act" then 0.035 else 0.03, 0, 0)
end
e = Hatch.begin({ s = "crystal_dragon", m = "normal", x = 0, egg = "egg_crystal" })
step(1 / FPS)
cut("egg")
-- Удары через полдоли, накал сжат до двух долей: вспышка ровно на тридцатом кадре после последнего удара.
local HITS = { [2] = true, [8] = true, [14] = true, [20] = true, [26] = true, [31] = true }
for i = 0, 168 do
	if HITS[i] then e:tap() end
	step(if e.phase == "egg" and e.hits >= e.need then 0.3 / 5 elseif e.phase == "charge" then 1.7 / 24 elseif e.phase == "act" and e.t < 2.2 then 2.2 / 24 else 1 / FPS)
	snap()
end
e:destroy()
return tapeOut()
