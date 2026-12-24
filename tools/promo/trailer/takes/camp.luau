-- Пустой лагерь одним снимком: декорация для сцен, которые играют куклы площадки (puppet.js). ARG: который из восьми хозяев снимает, по нему видно свою площадку.
Hud.init() Windows.init() Camp.build()
State.set(state({ settings = SEEN, speed = 9e4, rate = 900, coins = 3e4, best = 3000, tread = 4, runs = 30, hatched = 20, slots = 5, nestSlots = 3 }))
me.attrs.Plot = tonumber(ARG) or 1
World.zone(1)
root.CFrame = CFrame.new(0, -300, 0)
WS.CurrentCamera.CFrame = CFrame.new(0, 30, 130)
for _ = 1, 60 do frame(1 / 30, true) end
snap()
for _, i in { 1, 2, 3, 4, 5, 6, 7, 8 } do local p = require(Shared.Plots).frame(i).Position print("площадка", i, p.X, p.Y, p.Z) end
return tapeOut()
