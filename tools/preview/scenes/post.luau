-- Морж-почтальон (SCENE=post). Дела: postgive вручение, postidle живёт сам, postjoy радуется, postlook с дороги. Виды: film камера игры, side, face, near, guest, wide.
local Rules = require(Shared.Post)
local X = Rules.AT
base = X
VIEW = { side = { V3(34, 9, -14), V3(0, 7, -12), 45 }, face = { V3(6, 9, -52), V3(0, 9, 0), 40 }, near = { V3(13, 15, -26), V3(0, 13, -6), 45 }, guest = { V3(13, 4.6, -27), V3(0, 3.6, -17.5), 42 }, back = { V3(-9, 6, -36), V3(0, 7, -12), 50 },
	wide = { V3(24, 14, -58), V3(-4, 8, 0), 55 }, spawn = { X:PointToObjectSpace(V3(-8, 9, 186)), X:PointToObjectSpace(V3(-40, 8, 188)), 70 } }
VIEW.prof = { V3(-15, 4.6, -19), V3(0, 3.8, -18), 38 }
table.insert(tickers, mod("SnowMan").update)
yaw0 = nil
stand(real, Rules.SPOT * CF(1.2, 0, 4) * A(0, 0.2, 0))
warmup()
if view ~= "film" and view ~= "spawn" then clearFar(X.Position, 60) end
KEEP = {}
extra = function() return nil end
local list = { me }
if has("two") then local p, m = guest(1, 1) stand(m, X * CF(9, 0, -24)) list[2] = p end
if what == "postgive" then
	set(me, "post", "take", if has("last") then 0 else 17, 0) run(Rules.SCENE) me.attrs.Place = nil run(if has("fetch") then 5 else 0.6)
elseif what == "postidle" then run(14)
elseif what == "postlook" then run(0.2) end
return tapeOut()
