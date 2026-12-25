-- Вход в игру: сколько занимает каждый шаг постройки под экраном загрузки и первые кадры лагеря. Числа, без картинок. --ARG: сколько игроков уже в лагере.
local COUNT = tonumber("--ARG") or 1
local out = {}
-- Шаг бывает разложен по кадрам, поэтому отдельно самый длинный непрерывный кусок: task.wait внутри шага подменён.
local function step(name, f)
	local n, sum, top, last = #WS:GetDescendants(), 0, 0, 0
	local function cut() local ms = (os.clock() - last) * 1000 sum += ms top = math.max(top, ms) end
	setfenv(f, setmetatable({ task = setmetatable({ wait = function() cut() task.wait() last = os.clock() end }, { __index = task }) }, { __index = getfenv(f) }))
	last = os.clock() f() cut()
	out[#out + 1] = string.format("%-14s всего %5.1f мс, самый длинный кусок %5.1f, деталей +%d", name, sum, top, #WS:GetDescendants() - n) task.wait()
end
local pets, t = team({ "void_tarasque:normal:9000", "crystal_dragon:normal:9000", "yeti_king:normal:900", "storm_wolf:normal:100" })
State.set(state({ speed = 9e6, rate = 900, coins = 5e5, pets = pets, team = t, best = 9000, runs = 9, hatched = 9, sled = "sled_husky", tread = 4, sleds = { sled_husky = true }, settings = { g_done = true, mill = true } }))
step("Camp.build", Camp.build) step("Hud.init", Hud.init) step("Windows.init", Windows.init)
for _, name in { "Guide", "Offer", "Duel", "Snow", "PairView" } do local m = mod(name) step(name .. ".init", m.init) end
step("State.changed", function() State.changed:Fire(State.data) end)
local Plots = require(Shared.Plots)
for i = 2, COUNT do
	local c = char:Clone() c.Name = "P" .. i c.Parent = WS c.HumanoidRootPart.CFrame = Plots.mill(i) * CFrame.new(0, 4, 0)
	env.players[i] = person("P" .. i, { Plot = i, Team = "storm_wolf:gold:10,snow_markhor:rainbow:10,sun_lion:normal:10,crystal_dragon:normal:25,yeti_king:normal:25", Nests = "", NestSlots = 3, Tread = i, Sled = "sled_husky", Rebirths = 1, Speed = 1000 * i, Coins = 0, Rate = 1, Best = 700 * i, Running = false, Training = true }, c) env.players[i].UserId = i
end
root.CFrame = State.campSpawn()
local top = {}
for i = 1, 180 do local a = os.clock() World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) mod("Aura").update(1 / 60) Rig.flush() top[i] = { (os.clock() - a) * 1000, i } task.wait() end
out[#out + 1] = string.format("первые кадры: %.1f, %.1f, %.1f, %.1f", top[1][1], top[2][1], top[3][1], top[4][1])
table.sort(top, function(a, b) return a[1] > b[1] end)
out[#out + 1] = string.format("худшие из 180: %.1f (№%d), %.1f (№%d), %.1f (№%d), %.1f (№%d)", top[1][1], top[1][2], top[2][1], top[2][2], top[3][1], top[3][2], top[4][1], top[4][2])
print(table.concat(out, "\n")) return "[]"
