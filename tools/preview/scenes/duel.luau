-- Гонка вдвоём кадрами. duel:<мой мир>:<его мир>[:ru][:phone][:<часть>], часть: line выезд и отсчёт, ride езда рядом, catch поимка, end награждение, cost цена кадра числами. Без части все.
local arg = string.split("--ARG", ":")
local mineW, hisW = tonumber(arg[1]) or 1, tonumber(arg[2]) or 3
local has = function(w) return table.find(arg, w) ~= nil end
local all = not (has("line") or has("ride") or has("catch") or has("end") or has("cost"))
mod("L10n").ru = has("ru")
if has("phone") then env.view = Vector2.new(844, 390) end
local Rules, Sim, Tape, Track = require(Shared.Duel), require(Shared.Sim), require(Shared.Tape), require(Shared.Track)
local Controls, DuelView, DuelHud = mod("Controls"), mod("DuelView"), mod("DuelHud")
Hud.init() Windows.init() Camp.build() DuelHud.init()
Hud.fade = function(act) act() end
local tail = `{mineW}{hisW}` .. (if has("ru") then "_ru" else "") .. (if has("phone") then "_phone" else "")
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120", "sun_lion:gold:60" })
State.set(state({ speed = 1e13, pets = pets, team = t, best = 3000, runs = 9, sled = "sled_husky", world = 8, wins = 4, settings = { g_done = true } }))
-- Соперник: свой персонаж и своя упряжка.
local function human(shirt, skin)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = skin, RightArm = skin, Torso = shirt, LeftLeg = "2B2B4A", RightLeg = "2B2B4A" } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1
	return m
end
char.Parent = nil
local mine = human("1D74D8", "F5CD30") me.Character = mine root = mine.HumanoidRootPart
local other = human("E0489D", "C68642") other.HumanoidRootPart.Anchored = true
table.insert(env.players, setmetatable({ DisplayName = "NordicFox", Name = "NordicFox", UserId = 77, Character = other, attrs = { Team = "night_panther:normal:12,frost_narwhal:normal:12:celestial,leaf_pangolin:gold:9", Wins = 7, Speed = 5e5, Best = 9000 } }, { __index = me }))
root.CFrame = State.campSpawn()
local now, his, line = 1000, nil, {}
DuelView.now = function() return now end
local mySim
do local old = Rules.new Rules.new = function(...) local s = old(...) mySim = mySim or s return s end end
-- Ездок: см. ride в duelserver. slip: каждое которое препятствие он проглядит.
local function wheel(s, slip)
	local want, best = s.x, nil
	for i = math.floor(s.d / 200), math.floor((s.d + 110) / 200) do for _, it in Sim.chunk(s, i) do
		if (it.kind == "block" or it.kind == "roller") and it.d > s.d + 3 and it.d < s.d + 100 and (not best or it.d < best.d) then best = it end
	end end
	if best and not (slip and best.id % slip == 0) then local top = -1e9 for x = -21, 21, 3 do local open = 11
		for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if (it.kind == "block" or it.kind == "roller") and math.abs(it.d - best.d) < 7 then open = math.min(open, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / math.max(s.v, 60)) - x)) end end
		if open * 10 - math.abs(x - s.x) * 0.6 > top then want, top = x, open * 10 - math.abs(x - s.x) * 0.6 end end end
	return math.clamp((want - s.x) / 6, -1, 1)
end
local FPS = 30
local slipMine, slipHis, reel, hisPart = nil, nil, nil, 0
local hisDead, myDead = false, false
local function tick()
	now += 1 / FPS
	-- Лента соперника со своей задержкой сети.
	local clock = now - (DuelView.at or 1e9)
	if his and clock > 0 and not his.caught and not his.done then
		local dt, input = Tape.write(reel, 1 / FPS, 1 / FPS, { steer = if hisDead then 0 else wheel(his, slipHis), jump = false, nitro = his.energy > 0.85 and not hisDead })
		Tape.ride(his, dt, input)
		if reel.age >= Rules.PIECE or his.caught or his.done then local part, b = Tape.cut(reel, his) table.insert(line, { now + 0.12, part, b }) end
	end
	while line[1] and line[1][1] <= now do DuelView.push(line[1][2], line[1][3]) table.remove(line, 1) end
	Controls.read = function() return { steer = if mySim and not myDead then wheel(mySim, slipMine) else 0, jump = false, nitro = mySim ~= nil and mySim.energy > 0.9 and not myDead } end
	World.update(1 / FPS) DuelView.update(1 / FPS) mod("Aura").update(1 / FPS) mod("Fx").update(1 / FPS) Rig.flush()
end
local function run(sec) for _ = 1, math.floor(sec * FPS + 0.5) do tick() end end
local function begin(seed)
	mySim = nil his = nil line = {}
	DuelView.begin({ seed = seed, world = mineW, his = hisW, id = 77, name = "NordicFox", team = "night_panther:normal:12,frost_narwhal:normal:12:celestial,leaf_pangolin:gold:9" })
	his, reel = Rules.new(seed, hisW), Tape.new()
	DuelView.at = now + Rules.LEAD_IN
	DuelView.go(DuelView.at)
end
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
