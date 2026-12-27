-- Цена следов и снега на телах в погоне: один и тот же заезд со следами и без них по очереди, в одном прогоне облака. Числа, без картинок.
-- tracejank:<solo|duo>_<с какого метра>[_fast]. Упряжка: волк, козёл, птица, сани новичка; fast: ход опытного игрока.
local arg = string.split("--ARG", "_")
local duo, from, fast = arg[1] == "duo", tonumber(arg[2]) or 300, arg[3] == "fast"
local Sim = require(Shared.Sim)
local out = {}
local function human(shirt)
	local look = Instance.new("HumanoidDescription")
	for _, part in { "Torso", "LeftArm", "RightArm" } do look[part .. "Color"] = Color3.fromHex(shirt) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
me.Character = human("1D74D8") me.UserId = 11
local pal = person("Olaf", {}, human("E0489D")) pal.UserId = 22
if duo then env.players = { me, pal } end
Hud.init() Windows.init()
if duo then mod("PairView").init() end
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120", "dune_secretary:normal:100" })
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
State.set(state({ speed = if fast then 9e5 else 60, pets = pets, team = t, best = 9e5, runs = 9, sled = "sled_start", sleds = { sled_start = true } }))
local extra = { Client:FindFirstChild("Trace") and mod("Trace"), Client:FindFirstChild("Frost") and mod("Frost") }
local real = {}
for i, m in extra do real[i] = { begin = m.begin, update = m.update } end
local own, trash, all = { 0, 0 }, { 0, 0 }, 0 -- trash: мусора за кадр, КБ
local made = 0
WS.DescendantAdded:Connect(function() made += 1 end)
-- Сдвиг деталей: сколько их уходит за кадр и сколько он стоит.
local Rig = mod("Rig")
local shift = { 0, 0 }
do local old = Rig.flush Rig.flush = function() shift[1] += #Rig.moveParts local a = os.clock() old() shift[2] += os.clock() - a end end
local rows = { [true] = {}, [false] = {} }
local info, steps = {}, {}
local low = { [true] = {}, [false] = {} } -- лучшее время каждого кадра из всех заездов: чужая нагрузка машины сюда не попадает
local function ride(on, keep)
	for i, m in extra do
		local on = on and not table.find(arg, if i == 1 then "body" else "road") -- только тела или только дорога
		m.begin = if on then real[i].begin else function() end
		m.update = if on then function(...) local g, a = gcinfo(), os.clock() real[i].update(...) own[i] += os.clock() - a trash[i] += math.max(0, gcinfo() - g) end else function() end
	end
	math.randomseed(7)
	RunView.begin(false, 977, State.data.stats, nil, nil, 1, nil, nil, nil, if duo then { drive = true, id = 22, name = "Olaf", team = me.attrs.Team, sled = "sled_start" } else nil)
	if duo then mod("PairView").go(1) end
	s.d = from
	own[1], own[2], made = 0, 0, 0
	local n, sum, list = 0, 0, {}
	for i = 1, 60 * 11 do
		s.lead, s.ghost = 46, 9
		if fast then s.stats.cruise = 190 end
		local g, a = gcinfo(), os.clock() frame(1 / 60, false) local c = (os.clock() - a) * 1000 all += math.max(0, gcinfo() - g)
		if i > 180 then n += 1 sum += c list[n] = c if keep then low[on][n] = math.min(low[on][n] or c, c) end end
		if i == 180 then own[1], own[2], made, shift[1], shift[2], trash[1], trash[2], all = 0, 0, 0, 0, 0, 0, 0, 0 end
		if i % 30 == 0 then task.wait() end
	end
	local live, parts = 0, 0
	for _, p in WS:GetDescendants() do if p:IsA("BasePart") then parts += 1 local f = p:FindFirstAncestor("Trace") or p:FindFirstAncestor("Frost") if f and p.Position.Y > -1000 then live += 1 end end end
	table.sort(list)
	if keep then table.insert(rows[on], { sum / n, list[n // 2], list[math.ceil(n * 0.99)], made / n }) info[on] = { parts, live, own[1] / n * 1000, own[2] / n * 1000, shift[1] / n, shift[2] / n * 1000, trash[1] / n, trash[2] / n, all / n } end
	RunView.stop()
	task.wait()
	if keep then table.insert(steps, string.format("%s%.2f/%d", if on then "+" else "-", sum / n, #WS:GetDescendants())) end
end
ride(true, false) ride(false, false)
for i = 1, 8 do ride(i % 2 == 1, true) ride(i % 2 == 0, true) end -- пары, порядок в паре меняется
for _, on in { false, true } do
	local r = rows[on]
	local function best(k) local a = {} for _, x in r do a[#a + 1] = x[k] end table.sort(a) return (a[4] + a[5]) / 2 end
	out[#out + 1] = string.format("%s: кадр средн %.3f мс, медиана %.3f, p99 %.2f, создано за кадр %.2f; деталей %d, следов и снега в кадре %d; Trace %.3f мс, Frost %.3f мс; двигается %.0f деталей, %.3f мс; мусор КБ: Trace %.2f, Frost %.2f, весь кадр %.1f", if on then "со следами" else "без следов", best(1), best(2), best(3), best(4), info[on][1], info[on][2], info[on][3], info[on][4], info[on][5], info[on][6], info[on][7], info[on][8], info[on][9])
end
out[#out + 1] = "по порядку: " .. table.concat(steps, " ") -- среднее и сколько объектов осталось в мире после заезда
local pair = {}
for i = 1, 8 do pair[i] = (rows[true][i][1] / rows[false][i][1] - 1) * 100 end
table.sort(pair)
out[#out + 1] = string.format("дороже в паре: медиана %+.1f%%, от %+.1f%% до %+.1f%%", (pair[4] + pair[5]) / 2, pair[1], pair[8])
local a, b = 0, 0
for i, c in low[true] do a += c b += low[false][i] end
out[#out + 1] = string.format("лучшее по кадрам: без %.3f мс, со следами %.3f мс, %+.1f%%", b / #low[false], a / #low[true], (a / b - 1) * 100)
print(table.concat(out, "\n")) return "[]"
