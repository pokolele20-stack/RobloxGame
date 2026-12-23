-- Начало из фильма (Film.luau): глаз йети открывается, йети встаёт над игроком, рычит и бьёт кулаками по снегу.
-- Движение из фильма, камера своя. Планы меняются по звукам фильма, поэтому его время можно править.
local Film = mod("Film")
local LAIR = CFrame.new(96, 0, -150) * CFrame.Angles(0, 2.5, 0) -- то же место, что в Film.luau
local yeti
do local old = Rig.new Rig.new = function(id, ...) local r = old(id, ...) yeti = yeti or id == "yeti_king" and r return r end end
Hud.init() Windows.init() Camp.build()
State.set(state({ intro = false, runs = 0 }))
Hud.show(false)
World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Film.play(function() return { ok = true } end, function() end)
local cam, V = WS.CurrentCamera, Vector3.new
local function shoot(base, a, la, b, lb, u, f0, f1)
	u = math.clamp(u, 0, 1)
	cam.CFrame = CFrame.lookAt((base * CFrame.new(a:Lerp(b, u))).Position, (base * CFrame.new(la:Lerp(lb, u))).Position) * FxRec.shakeOffset(0)
	cam.CFrame += V(0, math.max(0, 1.2 - cam.CFrame.Y), 0) -- удар трясёт камеру, под снег ей нельзя
	cam.FieldOfView = f0 + (f1 - f0) * u
end
local part, since, t = "", 0, 0
while t < 20 do
	Film.update(1 / FPS) frame(1 / FPS, true)
	t += 1 / FPS since += 1 / FPS
	local was = part
	if part == "wait" and yeti.anim.awake then part = "eye" elseif part == "rise" and since > 1.08 then part = "roar" elseif part == "slam" and since > 0.45 then break end
	for _, h in heard do
		if h[1] == "crack" then part = "wait" elseif h[1] == "roar" and h[3] > 1 and part == "eye" then part = "rise" elseif h[1] == "smash" then part = "slam" end
	end
	if part ~= was then since = 0 if part ~= "slam" and part ~= "wait" then cut(part) end end
	if part == "eye" then
		local eye = LAIR.Rotation + (yeti:node("Head") * CFrame.new(-1.84, -0.43, -5.6)).Position
		shoot(eye, V(-3.2, -1.3, -7.6), V(0.4, 0.1, 0), V(-1.9, -0.6, -4.9), V(0.3, 0, 0), since / 1.6, 40, 38)
		bursts = {} -- пар из ноздрей закрывает глаз
	elseif part == "rise" then
		shoot(LAIR, V(-28, 1.8, -31), V(0, 11, -11), V(-22, 1.5, -26), V(-1, 13, -10), since / 1.2, 58, 66)
	elseif part == "roar" or part == "slam" then
		local u = math.clamp((since - 1.45) / 0.35, 0, 1) -- взгляд падает вместе с кулаками
		shoot(LAIR, V(-25, 34, -46), V(-1, 21.5, -14), V(-19, 27, -45), V(0, 14.5, -18), u * u * (3 - 2 * u), 44, 47) -- сверху сбоку: видно пасть, глаза и корону
	end
	if part ~= "" and part ~= "wait" then snap() else heard, bursts = {}, {} end
end
return tapeOut()
