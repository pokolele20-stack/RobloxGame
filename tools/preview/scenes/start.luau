-- Вход в игру: сколько занимает каждый шаг постройки под экраном загрузки и первые кадры лагеря. Числа, без картинок. --ARG: сколько игроков уже в лагере, new без зверей, full с полным зверинцем.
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
if "--ARG" == "new" then pets, t = {}, {} end
if "--ARG" == "full" then -- 400 зверей: семь видов по кругу
	local kinds = { "void_tarasque", "crystal_dragon", "yeti_king", "storm_wolf", "sun_lion", "snow_markhor", "frost_jerboa" }
	local many = {}
	for i = 1, 400 do many[i] = `{kinds[i % #kinds + 1]}:normal:{i * 20}` end
	pets, t = team(many)
	t = { t[1], t[2], t[3], t[4], t[5] }
end
State.set(state({ speed = 9e6, rate = 900, coins = 5e5, pets = pets, team = t, best = 9000, runs = 9, hatched = 9, sled = "sled_husky", tread = 4, sleds = { sled_husky = true }, settings = { g_done = true, mill = true } }))
do -- то же, что сервер повесил бы на игрока: команда и кто живёт во дворе
	local list, home = {}, {}
	for _, u in t do local x = pets[u] list[#list + 1] = `{x.s}:{x.m}:{x.x}` end
	for u, x in pets do if not table.find(t, u) and #home < 3 then home[#home + 1] = `{x.s}:{x.m}:{x.x}` end end
	me.attrs.Team, me.attrs.Home = table.concat(list, ","), table.concat(home, ",")
	if "--ARG" == "full" then me.attrs.Best = 40000 end
end
step("Camp.build", Camp.build) step("Hud.init", Hud.init) step("Windows.init", Windows.init)
for _, name in { "Guide", "Offer", "Duel", "Snow", "PairView", "Yard" } do local m = Client:FindFirstChild(name) and mod(name) if m then step(name .. ".init", m.init) end end
step("State.changed", function() State.changed:Fire(State.data) end)
local Plots = require(Shared.Plots)
for i = 2, COUNT do
	local c = char:Clone() c.Name = "P" .. i c.Parent = WS c.HumanoidRootPart.CFrame = Plots.mill(i) * CFrame.new(0, 4, 0)
	env.players[i] = person("P" .. i, { Plot = i, Team = "storm_wolf:gold:10,snow_markhor:rainbow:10,sun_lion:normal:10,crystal_dragon:normal:25,yeti_king:normal:25", Nests = "", NestSlots = 3, Tread = i, Sled = "sled_husky", Rebirths = 1, Speed = 1000 * i, Coins = 0, Rate = 1, Best = 700 * i, Running = false, Training = true }, c) env.players[i].UserId = i
end
root.CFrame = State.campSpawn()
local top, yard = {}, Client:FindFirstChild("Yard") and mod("Yard")
for i = 1, 180 do local a = os.clock() World.update(1 / 60) Camp.update(1 / 60, true) Hud.campUpdate(1 / 60) if yard then yard.tick(1 / 60) end mod("Aura").update(1 / 60) Rig.flush() top[i] = { (os.clock() - a) * 1000, i } task.wait() end
out[#out + 1] = string.format("первые кадры: %.1f, %.1f, %.1f, %.1f", top[1][1], top[2][1], top[3][1], top[4][1])
table.sort(top, function(a, b) return a[1] > b[1] end)
out[#out + 1] = string.format("худшие из 180: %.1f (№%d), %.1f (№%d), %.1f (№%d), %.1f (№%d)", top[1][1], top[1][2], top[2][1], top[2][2], top[3][1], top[3][2], top[4][1], top[4][2])
print(table.concat(out, "\n")) return "[]"
