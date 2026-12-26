-- Гонка вдвоём для кадров (scenes/duel) и записи (clips/versus): два ездока, сеть с задержкой 0,12 с и общие часы. Встаёт на место строки --DUO.
-- Перед вставкой заданы mineW и hisW: миры двоих.
local Rules, Sim, Tape = require(Shared.Duel), require(Shared.Sim), require(Shared.Tape)
local Controls, DuelView, DuelHud = mod("Controls"), mod("DuelView"), mod("DuelHud")
Hud.init() Windows.init() Camp.build() DuelHud.init()
-- Затемнение: обычно мгновенное, а с slowFade идёт по часам сцены, как в игре. dark: насколько экран сейчас чёрный.
local slowFade, fades, dark = false, {}, 0
Hud.fade = function(act) if slowFade then table.insert(fades, { t = 0, act = act }) else act() end end
DuelView.show = function(r, his) DuelHud.result(r, his, function() end, function() end) end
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
-- Ездоки: реакция 0,25 с, ошибаются редко.
--RACER
Racer = Racer(Sim)
local bots, rand = {}, require(Shared.Track).rng(5)
local STILL = { steer = 0, jump = false, duck = false, nitro = false }
local function drive(s, dead)
	if dead then return table.clone(STILL) end
	bots[s] = bots[s] or Racer.new(0.25, 0.02, rand)
	return Racer.input(bots[s], s)
end
local FPS = 30
local each = nil -- что делать после каждого шага
local reel = nil
local hisDead, myDead = false, false
local beats = 0
local function tick()
	now += 1 / FPS
	-- Лента соперника со своей задержкой сети.
	local clock = now - (DuelView.at or 1e9)
	if his and clock > 0 and not his.caught and not his.done then
		local dt, input = Tape.write(reel, 1 / FPS, 1 / FPS, drive(his, hisDead))
		Tape.ride(his, dt, input)
		if reel.age >= Rules.PIECE or his.caught or his.done then local part, b = Tape.cut(reel, his) table.insert(line, { now + 0.12, part, b }) end
	end
	while line[1] and line[1][1] <= now do DuelView.push(line[1][2], line[1][3]) table.remove(line, 1) end
	Controls.read = function() if not mySim then return table.clone(STILL) end return drive(mySim, myDead) end
	dark = 0
	for i = #fades, 1, -1 do local f = fades[i] f.t += 1 / FPS
		if f.t >= 0.25 and f.act then local act = f.act f.act = nil task.spawn(act) end
		dark = math.max(dark, if f.act then math.min(1, f.t / 0.22) else math.max(0, 1 - (f.t - 0.25) / 0.35) ^ 2)
		if f.t > 0.6 then table.remove(fades, i) end
	end
	World.update(1 / FPS) DuelView.update(1 / FPS) mod("Aura").update(1 / FPS) mod("Fx").update(1 / FPS) Rig.flush()
	beats += 1 if beats % 30 == 0 then task.wait() end -- без передышки облако обрывает длинную сцену
	if each then each() end
end
local function run(sec) for _ = 1, math.floor(sec * FPS + 0.5) do tick() end end
-- Итог, как его посчитал бы сервер: гонка кончается, как только едущий прошёл мимо пойманного.
local function settled() return mySim.caught and his.d >= Rules.goal(mySim.d) or his.caught and mySim.d >= Rules.goal(his.d) end
local function finish(how) local a, b = math.floor(mySim.d), math.floor(his.d) local won = if how then how == "won" else a > b
	local one, two = Rules.score(mySim), Rules.score(his)
	DuelView.finish({ ran = one, hisRan = two, worst = if one.worst == "ramp" then nil else one.worst, result = how or (if won then "won" else "lost"), mine = a, his = b, coins = if won then 5000 else 1250, cup = won, wins = 5, paid = true, real = true, left = false, caught = mySim.caught, hisCaught = his.caught })
end
local function begin(seed)
	mySim = nil his = nil line = {}
	DuelView.begin({ seed = seed, world = mineW, his = hisW, id = 77, name = "NordicFox", team = "night_panther:normal:12,frost_narwhal:normal:12:celestial,leaf_pangolin:gold:9" })
	his, reel = Rules.new(seed, hisW), Tape.new()
	DuelView.at = now + Rules.LEAD_IN
	DuelView.go(DuelView.at)
end
