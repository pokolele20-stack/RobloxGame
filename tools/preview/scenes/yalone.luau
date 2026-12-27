-- Скорость на полном сервере числами, без картинок: лагерь и заезд, восемь игроков. Миллисекунды кадра и сколько зверей за кадр посчитано по костям.
local Sim, Path, Plots = require(Shared.Sim), mod("Path"), require(Shared.Plots)
local Animator, Party = mod("Animator"), mod("Party")
local out = {}
local function say(...) local t = {} for _, x in { ... } do t[#t+1] = if type(x) == "number" then string.format("%.2f", x) else tostring(x) end out[#out+1] = table.concat(t, " ") end
local steps = 0
do local old = Animator.step Animator.step = function(...) steps += 1 return old(...) end end
mod("Fx").smash = function() end -- осколки гаснут по настоящим часам, а кадры здесь идут быстрее: они копились бы и портили счёт
Hud.init() Windows.init() Camp.build()
local HOME = if "--ARG" == "2" then "celestial_qilin:normal:10,candy_baku:normal:10,ember_tarsier:normal:10" else "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10" -- кто живёт во дворах, 2: самые тяжёлые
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
local T = {} local function wrap(m, k, name) local f = m[k] m[k] = function(...) local a = os.clock() local r = table.pack(f(...)) T[name] = (T[name] or 0) + (os.clock() - a) * 1000 return table.unpack(r, 1, r.n) end end
if yards then wrap(yards, "update", "Y.update") wrap(yards, "tick", "Y.tick") end wrap(Camp, "update", "Camp") wrap(Rig, "flush", "flush") wrap(Animator, "step", "anim")
if yards then local L = mod("YardLife") for k, f in L do if type(f) == "function" and (k == "step" or k == "pose" or k == "glide" or k == "tick") then wrap(L, k, "L." .. k) end end wrap(mod("YardVisit"), "step", "visit") end
local rows = {}
for i = 1, 600 do T = {} steps = 0 local a = os.clock() camp() local d = (os.clock() - a) * 1000 T.all = d T.n = steps rows[i] = T if i % 60 == 0 then task.wait() end end
local keys = {} for _, r in rows do for k in r do keys[k] = true end end
table.sort(rows, function(a, b) return a.all < b.all end)
for _, w in { { "все", 1, 600 }, { "верх 5%", 560, 595 } } do local line = w[1] for k in keys do local n = 0 for i = w[2], w[3] do n += rows[i][k] or 0 end line ..= string.format(" %s %.3f", k, n / (w[3] - w[2] + 1)) end say(line) end
print(table.concat(out, "\n"))
return "[]"
