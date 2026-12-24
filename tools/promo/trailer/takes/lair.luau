-- Начало из фильма: глаз йети открывается, йети встаёт, ревёт и бьёт кулаками по снегу. Весь дубль подряд.
local Film = mod("Film")
local yeti
do local old = Rig.new Rig.new = function(id, ...) local r = old(id, ...) yeti = yeti or id == "yeti_king" and r return r end end
Hud.init() Windows.init() Camp.build()
State.set(state({ intro = false, runs = 0 }))
Hud.show(false)
World.weather("clear")
for _ = 1, 60 do World.update(1 / 30) end
Film.play(function() return { ok = true } end, function() end)
local part, since, t = "", 0, 0
while t < 20 do
	Film.update(1 / FPS) frame(1 / FPS, true)
	t += 1 / FPS since += 1 / FPS
	local was = part
	if part == "wait" and yeti.anim.awake then part = "eye" elseif part == "rise" and since > 1.08 then part = "roar" elseif part == "slam" and since > 0.7 then break end
	for _, h in heard do
		if h[1] == "crack" then part = "wait" elseif h[1] == "roar" and h[3] > 1 and part == "eye" then part = "rise" elseif h[1] == "smash" then part = "slam" end
	end
	if part ~= was then since = 0 if part ~= "wait" then cut(part) end end
	if part ~= "" and part ~= "wait" then snap() else heard, bursts = {}, {} end
	if math.floor(t * FPS) % 15 == 0 then task.wait() end
end
return tapeOut()
