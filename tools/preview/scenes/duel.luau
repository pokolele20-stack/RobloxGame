-- Гонка вдвоём кадрами. duel:<мой мир>:<его мир>[:ru][:phone][:<часть>], часть: line выезд и отсчёт, ride езда рядом, catch поимка, end награждение, cost цена кадра числами. Без части все.
local arg = string.split("--ARG", ":")
local mineW, hisW = tonumber(arg[1]) or 1, tonumber(arg[2]) or 3
local has = function(w) return table.find(arg, w) ~= nil end
local all = not (has("line") or has("ride") or has("catch") or has("end") or has("cost"))
mod("L10n").ru = has("ru")
if has("phone") then env.view = Vector2.new(844, 390) end
local tail = `{mineW}{hisW}` .. (if has("ru") then "_ru" else "") .. (if has("phone") then "_phone" else "")
--DUO
local SEED = 777
if all or has("line") then
	begin(SEED)
	local at = 0
	for i, x in { 0.5, 1.5, 2.6, 3.2, 3.7, 4.3, 5.0, 6.7 } do run(x - at) at = x shot(`d{tail}_a{i}`) end
end
if all or has("ride") then
	begin(SEED)
	run(Rules.LEAD_IN)
	local at = 0
	for i, x in { 2, 4, 6.5, 9, 12, 16 } do run(x - at) at = x shot(`d{tail}_r{i}`) end
	local cam = WS.CurrentCamera
	local Path = mod("Path")
	cam.CFrame = CFrame.lookAt(Path.frame(1600 + mySim.d - 90, 40, 95).Position, Path.frame(1600 + mySim.d + 60, 40, 0).Position) cam.FieldOfView = 70
	shot(`d{tail}_top`, "3d")
end
if all or has("catch") then
	begin(SEED)
	run(Rules.LEAD_IN + 5)
	hisDead = true
	for _ = 1, 40 * FPS do if his.caught then break end tick() end
	local at = 0
	for i, x in { 0.6, 1.4, 2.4 } do run(x - at) at = x shot(`d{tail}_h{i}`) end
	begin(SEED) hisDead = false
	run(Rules.LEAD_IN + 4)
	myDead = true
	for _ = 1, 40 * FPS do if mySim.caught then break end tick() end
	at = 0
	for i, x in { 0.6, 1.5, 2.9, 4.5 } do run(x - at) at = x shot(`d{tail}_k{i}`) end
	myDead = false
end
if all or has("end") then
	local wait = task.wait
	for i, how in { "won", "lost", "draw" } do
		begin(SEED) run(Rules.LEAD_IN + 3)
		mySim.t = 59.9 his.t = 59.9
		run(1.2)
		DuelView.finish({ result = how, mine = 7421, his = if how == "won" then 7388 elseif how == "draw" then 7421 else 7502, coins = if how == "won" then 5000 elseif how == "draw" then 100 else 50, cup = how == "won", wins = 5, paid = true, real = true, left = false })
		run(3.5) wait(0.1)
		local at = 0
		for k, x in { 0.5, 1.2, 2.4, 4 } do run(x - at) at = x if i == 1 or k > 2 then shot(`d{tail}_{how}{k}`) end end
		DuelView.stop()
	end
end
return done()
