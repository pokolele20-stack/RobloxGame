-- Гонка вдвоём кадрами. duel:<мой мир>:<его мир>[:ru][:phone]:<часть>, часть: line выезд и отсчёт, ride езда рядом, catch поимка, early поимка до решённого исхода, back соперник отстаёт, late трудная вторая половина, mine поймали меня, end награждение, near каюры крупно, side:<jump|duck|move|ramp>[:eyes] ряд этого вида по мигам: сбоку или глазами игрока. Все сразу в один ответ облака не влезают.
local arg = string.split("--ARG", ":")
local mineW, hisW = tonumber(arg[1]) or 1, tonumber(arg[2]) or 3
local has = function(w) return table.find(arg, w) ~= nil end
mod("L10n").ru = has("ru")
if has("phone") then env.view = Vector2.new(844, 390) end
local tail = `{mineW}{hisW}` .. (if has("ru") then "_ru" else "") .. (if has("phone") then "_phone" else "")
--DUO
local SEED = 777
if has("line") then
	begin(SEED)
	local at = 0
	for i, x in { 0.5, 1.5, 2.6, 3.2, 3.7, 4.3, 5.0, 6.7 } do run(x - at) at = x shot(`d{tail}_a{i}`) end
end
if has("ride") then
	begin(SEED)
	run(Rules.LEAD_IN)
	local at = 0
	for i, x in { 2, 4, 6.5, 9, 12, 16 } do run(x - at) at = x shot(`d{tail}_r{i}`) end
	local cam = WS.CurrentCamera
	local Path = mod("Path")
	cam.CFrame = CFrame.lookAt(Path.frame(1600 + mySim.d - 90, 40, 95).Position, Path.frame(1600 + mySim.d + 60, 40, 0).Position) cam.FieldOfView = 70
	shot(`d{tail}_top`, "3d")
end
-- Трудные участки глазами игрока: связки, катки, конец.
if has("late") then
	begin(SEED)
	local at = 0
	for i, x in { 30, 41, 50, 54 } do run(Rules.LEAD_IN * (if i == 1 then 1 else 0) + x - at) at = x shot(`d{tail}_l{i}`) end
end
if has("side") then
	local kind = if has("jump") then "jump" elseif has("duck") then "duck" elseif has("ramp") then "ramp" else "move"
	begin(SEED)
	run(Rules.LEAD_IN + 0.1)
	local cam, Path = WS.CurrentCamera, mod("Path")
	-- Первый ряд нужного вида. Мигов пять: от замаха до посадки. Больше в один ответ облака не влезает.
	local row
	for _, r in mySim.craft.rows do if r.kind == kind and r.d > mySim.d + 60 then row = r break end end
	local far = if kind == "ramp" then { -8, 14, 50, 90, 125 } else { -30, -12, 0, 12, 30 }
	for _ = 1, 60 * FPS do if mySim.d > row.d - 60 or mySim.caught then break end tick() end
	if has("eyes") then shot(`d{tail}_{kind}_game`) end
	for i, at in far do
		for _ = 1, 8 * FPS do if mySim.d >= row.d + at or mySim.caught then break end tick() end
		if has("eyes") then if i < 4 then shot(`d{tail}_{kind}_game{i + 1}`) end continue end
		cam.CFrame = CFrame.lookAt(Path.frame(1600 + mySim.d + 8, if mySim.x < 0 then mySim.x + 34 else mySim.x - 34, 8).Position, Path.frame(1600 + mySim.d + 8, mySim.x, 5 + mySim.y * 0.5).Position) cam.FieldOfView = 60
		shot(`d{tail}_{kind}_{i}`, "3d")
	end
end
if has("near") then
	begin(SEED)
	local cam, Path = WS.CurrentCamera, mod("Path")
	run(Rules.LEAD_IN - 3.6)
	local at = Rules.LEAD_IN - 3.6
	for i, x in { Rules.LEAD_IN - 3.6, Rules.LEAD_IN + 3, Rules.LEAD_IN + 6 } do
		run(x - at) at = x
		for k = 1, 2 do
			local d, side = 1600 + (if k == 1 then mySim.d else his.d + 10), if k == 1 then mySim.x else 80 + his.x
			if x < Rules.LEAD_IN then d, side = 1600 - 6, if k == 1 then 0 else 80 end
			cam.CFrame = CFrame.lookAt(Path.frame(d + 16, side - 22, 13).Position, Path.frame(d + 2, side, 5).Position) cam.FieldOfView = 60
			shot(`d{tail}_n{i}{k}`, "3d")
		end
	end
end
-- Соперник отстаёт: камера, потом метка у края.
if has("back") then
	begin(SEED)
	run(Rules.LEAD_IN + 5)
	-- Он врезается, пока не отстанет насколько надо, потом едет наравне. Разрыв тот, что на экране: лента приходит с задержкой.
	for i, want in { 30, 60, 85, 130, 260 } do
		for _ = 1, 20 * FPS do
			local gap = DuelView.lead()
			if gap > want or his.caught or mySim.caught then break end
			hisDead = mySim.d - his.d < want + 20
			tick()
		end
		shot(`d{tail}_b{i}`)
	end
	hisDead = false
end
if has("catch") then
	begin(SEED)
	run(Rules.LEAD_IN + 5)
	hisDead = true
	for _ = 1, 40 * FPS do if his.caught then break end tick() end
	local at = 0
	for i, x in { 0.55, 0.8, 1.2, 2 } do run(x - at) at = x shot(`d{tail}_h{i}`) end
	for _ = 1, 40 * FPS do if settled() then break end tick() end
	finish() at = 0
	for i, x in { 0.6, 2.4, 3.1 } do run(x - at) at = x shot(`d{tail}_w{i}`) end
end
-- Соперника поймали рано: исход ещё не решён, на полосе метры до победы.
if has("early") then
	begin(SEED) hisDead = true
	for _ = 1, 40 * FPS do if his.caught then break end if mySim then mySim.lead = math.max(mySim.lead, 60) end tick() end
	run(1) shot(`d{tail}_e1`)
	hisDead = false
end
if has("mine") then
	begin(SEED) hisDead = false
	run(Rules.LEAD_IN + 4)
	myDead = true
	for _ = 1, 40 * FPS do if mySim.caught then break end tick() end
	local at = 0
	for i, x in { 0.3, 1.5, 2.9, 4.5 } do run(x - at) at = x shot(`d{tail}_k{i}`) end
	for _ = 1, 40 * FPS do if settled() then break end tick() end
	finish() run(1.4) shot(`d{tail}_k5`)
	myDead = false
end
if has("end") then
	local wait = task.wait
	for i, how in { "won", "lost", "draw" } do
		begin(SEED) run(Rules.LEAD_IN + 3)
		mySim.t = 59.9 his.t = 59.9
		run(1.2)
		DuelView.finish({ ran = { hits = 2, top = 61 }, hisRan = { hits = 3, top = 48 }, worst = if how == "won" then nil elseif how == "lost" then "duck" else "move", result = how, mine = 7421, his = if how == "won" then 7388 elseif how == "draw" then 7421 else 7502, coins = if how == "won" then 5000 elseif how == "draw" then 100 else 50, cup = how == "won", wins = 5, paid = true, real = true, left = false })
		run(3.5) wait(0.1)
		local at = 0
		for k, x in { 0.5, 1.2, 2.4, 4 } do run(x - at) at = x if i == 1 or k > 2 then shot(`d{tail}_{how}{k}`) end end
		DuelView.stop()
	end
end
return done()
