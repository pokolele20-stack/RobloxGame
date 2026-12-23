-- Феникс получает вечную ступень: лучи радуги сходятся в звезду, она гаснет и вспыхивает.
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
e = Hatch.begin({ s = "phoenix", m = "normal", x = 0, wild = true, g = "eternal" })
for _ = 1, 600 do if e.up_ then break end step(1 / FPS) end
assert(e.up_, "сцена ступени не началась")
local gone, hit = 0, e.up_.time - 1.3
while gone < hit - 30 / FPS do step(1 / FPS) gone += 1 / FPS end
for _ = 1, 75 do step(1 / FPS) snap() end -- вспышка на тридцатом кадре
e:destroy()
return tapeOut()
