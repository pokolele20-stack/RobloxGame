-- Скорость на полном сервере числами, без картинок: лагерь и заезд, восемь игроков. Миллисекунды кадра и сколько зверей за кадр посчитано по костям.
local Sim, Path, Plots = require(Shared.Sim), mod("Path"), require(Shared.Plots)
local Animator, Party = mod("Animator"), mod("Party")
local out = {}
local function say(...) local t = {} for _, x in { ... } do t[#t+1] = if type(x) == "number" then string.format("%.2f", x) else tostring(x) end out[#out+1] = table.concat(t, " ") end
local steps = 0
do local old = Animator.step Animator.step = function(...) steps += 1 return old(...) end end
mod("Fx").smash = function() end -- осколки гаснут по настоящим часам, а кадры здесь идут быстрее: они копились бы и портили счёт
Hud.init() Windows.init() Camp.build()
local HOME = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10" -- кто живёт во дворах
local yards = Client:FindFirstChild("Yard") and mod("Yard") if yards then yards.init() end
me.attrs.Home = HOME
local big = "void_tarasque:normal:25,crystal_dragon:normal:25,yeti_king:normal:25,celestial_qilin:normal:25,astral_leviathan:normal:25"
local mid = "storm_wolf:normal:10,snow_markhor:normal:10,sun_lion:normal:10"
local list = {} for w in string.gmatch(big, "([%w_]+):normal") do list[#list+1] = w .. ":normal:9000" end
local pets, t = team(list)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
local SEEN = { mill = true, l_steer = true, l_jump = true, l_mush = true, l_roller = true, l_swing = true, l_pulse = true, l_drop = true, l_mud = true, l_bounce = true, l_ramp = true, l_egg = true, l_power = true, l_wild = true }
State.set(state({ speed = 9000, pets = pets, team = t, sled = "sled_husky", best = 3000, settings = SEEN }))
me.attrs.Home = HOME
local DT = 1 / 60
-- prep: перестановка соседей, в счёт не идёт.
local function meter(label, n, act, prep)
	local rows, sum = {}, 0
	steps = 0
	for i = 1, n do if prep then prep(i) end local a = os.clock() act(i) rows[i] = (os.clock() - a) * 1000 sum += rows[i] if i % 60 == 0 then task.wait() end end
	table.sort(rows)
	say(label, "| средн", sum / n, "p95", rows[math.ceil(n * 0.95)], "макс", rows[n], "зверей за кадр", steps / n)
end
local function camera(i) WS.CurrentCamera.CFrame = CFrame.lookAt((State.campSpawn() * CFrame.new(0, 7, 15)).Position, (State.campSpawn() * CFrame.Angles(0, i or 0, 0) * CFrame.new(0, 0, -20)).Position) end
local function camp() Camp.update(DT, true) if yards then yards.tick(DT) end Rig.flush() end
root.CFrame = State.campSpawn() for _ = 1, 60 do frame(DT, true) end camera()
meter("лагерь, один", 300, camp)
for i = 2, 8 do
	local c = Instance.new("Model") local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Anchored = true r.Parent = c Instance.new("Humanoid", c) c.Parent = WS
	r.CFrame = Plots.frame(i) * CFrame.new(0, 4, -48)
	table.insert(env.players, person("P" .. i, { Plot = i, Team = big, Home = HOME, Nests = "", NestSlots = 3, Tread = 3, Sled = "sled_husky", Rebirths = 0, Speed = 100, Coins = 0, Rate = 1, Best = 0, Running = false }, c))
end
for _ = 1, 400 do frame(DT, true) end camera()
local n, tm = {}, {} local function wrap(tab, name, label) if not tab or not tab[name] then return end local old = tab[name] tab[name] = function(...) local a = os.clock() local r = table.pack(old(...)) tm[label] = (tm[label] or 0) + os.clock() - a n[label] = (n[label] or 0) + 1 return table.unpack(r, 1, r.n) end end
wrap(Animator, "step", "beast") wrap(yards and mod("YardLife"), "step", "life") wrap(yards, "update", "yard.update") wrap(yards, "tick", "yard.tick") wrap(Rig, "flush", "flush") wrap(mod("Alive"), "update", "alive") wrap(mod("Alive"), "nest", "nest") wrap(mod("Fx"), "update", "fx") wrap(Camp, "update", "camp") wrap(mod("CampBo"), "update", "bo") wrap(Rig, "place", "place") wrap(yards and mod("YardLife"), "glide", "glide") wrap(mod("Alive"), "add", "add") for _, k in { "Trail", "Pit", "Pan", "Goo", "Breeze", "Sway", "SnowMove" } do local ok, m = pcall(mod, k) if ok and type(m) == "table" then for f, v in m do if type(v) == "function" and (f == "update" or f == "step") then wrap(m, f, k .. "." .. f) end end end end
local function view(name) camp() table.clear(n) table.clear(tm) local parts = 0
local all = os.clock() for _ = 1, 400 do camp() end all = (os.clock() - all) / 0.4 local t = {} for k, c in n do t[#t+1] = k .. " x" .. string.format("%.2f", c / 400) .. string.format(" %.3f", tm[k] / 0.4) end table.sort(t) say(name, all, table.concat(t, "; ")) end
local function at(k, e, l) local b = Plots.frame(k) WS.CurrentCamera.CFrame = CFrame.lookAt((b * CFrame.new(e)).Position, (b * CFrame.new(l)).Position) end
for _ = 1, 3 do camera() view("своя") at(1, Vector3.new(6, 11, 42), Vector3.new(0, 3, 72)) view("двор") at(3, Vector3.new(0, 30, 30), Vector3.new(0, 0, 90)) view("три") camera(math.pi) view("дорога") WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 34, 170), Vector3.new(0, 4, 20)) view("сверху") end
print(table.concat(out, "\n")) if true then return "[]" end
meter("лагерь, восемь игроков по 5 крупных, взгляд на свою площадку", 600, camp)
camera(math.pi)
meter("то же, взгляд через дорогу", 300, camp)
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 34, 170), Vector3.new(0, 4, 20))
meter("то же, сверху на все площадки", 300, camp)
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 14, -50), Vector3.new(-20, 12, -170))
meter("то же, взгляд на ворота, пещеру и Бо", 300, camp)
for _, v in { { "из своего двора", 1, Vector3.new(6, 11, 42), Vector3.new(0, 3, 72) }, { "сверху на три двора", 3, Vector3.new(0, 30, 30), Vector3.new(0, 0, 90) } } do
	local b = Plots.frame(v[2]) WS.CurrentCamera.CFrame = CFrame.lookAt((b * CFrame.new(v[3])).Position, (b * CFrame.new(v[4])).Position)
	root.CFrame = b * CFrame.new(0, 3, 46)
	meter("то же, " .. v[1], 900, camp)
end
root.CFrame = State.campSpawn()
RunView.begin(false, 977, State.data.stats)
for _ = 1, 160 do s.lead = 60 frame(DT, false) end
meter("заезд, соседи в лагере: весь кадр", 300, function() s.lead = 60 frame(DT, false) end)
local function move(k, near) for i = 2, 8 do local d = if near then s.d + (i - 5) * 60 else 5000 + i * 2500 + k * 2 local r = env.players[i].Character.HumanoidRootPart r.CFrame = Path.frame(d, (i - 5) * 4, 5.5) end end
for _, kind in { mid, big } do
	for i = 2, 8 do env.players[i].attrs.Team = kind env.players[i].attrs.Running = false end
	for _ = 1, 3 do frame(DT, false) end
	for i = 2, 8 do env.players[i].attrs.Running = true end
	for k = 1, 60 do move(k) s.lead = 60 frame(DT, false) end
	local name = if kind == mid then "3 средних" else "5 крупных"
	meter(`заезд, 7 соседей едут по {name}, 5000+ studs от меня: весь кадр`, 300, function() s.lead = 60 frame(DT, false) end, move)
	for k = 1, 60 do move(k, true) s.lead = 60 frame(DT, false) end
	meter(`то же, соседи рядом (до 180 studs): весь кадр`, 300, function() s.lead = 60 frame(DT, false) end, function(k) move(k, true) end)
end
print(table.concat(out, "\n"))
return "[]"
