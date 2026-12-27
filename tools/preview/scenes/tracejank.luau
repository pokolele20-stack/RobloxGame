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
local own = { 0, 0 }
local made = 0
WS.DescendantAdded:Connect(function() made += 1 end)
local rows = { [true] = {}, [false] = {} }
local info = {}
local function ride(on, keep)
	for i, m in extra do
		m.begin = if on then real[i].begin else function() end
		m.update = if on then function(...) local a = os.clock() real[i].update(...) own[i] += os.clock() - a end else function() end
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
		local a = os.clock() frame(1 / 60, false) local c = (os.clock() - a) * 1000
		if i > 180 then n += 1 sum += c list[n] = c end
		if i == 180 then own[1], own[2], made = 0, 0, 0 end
		if i % 30 == 0 then task.wait() end
	end
	local live, parts = 0, 0
	for _, p in WS:GetDescendants() do if p:IsA("BasePart") then parts += 1 local f = p:FindFirstAncestor("Trace") or p:FindFirstAncestor("Frost") if f and p.Position.Y > -1000 then live += 1 end end end
	table.sort(list)
	if keep then table.insert(rows[on], { sum / n, list[n // 2], list[math.ceil(n * 0.99)], made / n }) info[on] = { parts, live, own[1] / n * 1000, own[2] / n * 1000 } end
	RunView.stop()
	task.wait()
end
ride(true, false) ride(false, false)
for _ = 1, 4 do ride(true, true) ride(false, true) end
for _, on in { false, true } do
	local r = rows[on]
	local function best(k) local a = {} for _, x in r do a[#a + 1] = x[k] end table.sort(a) return (a[2] + a[3]) / 2 end
	out[#out + 1] = string.format("%s: кадр средн %.3f мс, медиана %.3f, p99 %.2f, создано за кадр %.2f; деталей %d, следов и снега в кадре %d; Trace %.3f мс, Frost %.3f мс", if on then "со следами" else "без следов", best(1), best(2), best(3), best(4), info[on][1], info[on][2], info[on][3], info[on][4])
end
print(table.concat(out, "\n")) return "[]"
