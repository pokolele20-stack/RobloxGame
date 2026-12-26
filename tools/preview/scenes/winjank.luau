-- Замер окон: первое открытие, второе, перерисовка по State.changed и цена кадра при открытом окне. ARG: phone или пусто.
if string.find("--ARG", "phone") then env.view = Vector2.new(844, 390) end
local L = mod("L10n") L.ru = true
local acts = {} do local Ui = mod("Ui") local real = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end end
local function click(name) for i = #acts, 1, -1 do local b = acts[i][1] if b.frame:IsDescendantOf(gui) and (b.label.Text == name or b.frame.Name == name or b.frame.LayoutOrder == name) then acts[i][2]() return end end error("нет кнопки " .. tostring(name)) end
local pets, t = team({ "frost_mammoth:normal:3000:celestial", "crystal_dragon:gold:1200:eternal", "sun_lion:normal:600:apocalyptic", "moss_shoebill:ice:300:mythic", "prism_mantis:normal:80:shadow" })
for i = 6, if string.find("--ARG", "many") then 400 else 120 do local id = PetData.order[i % #PetData.order + 1] pets["u" .. i] = { s = id, m = PetData.MUTATION_ORDER[i % 4 + 1], x = i * 7 } end
local index = {} for i, id in PetData.order do if i % 3 > 0 then index[id .. ":normal"] = true end end
local now, nests = os.time(), {}
for i, e in { "egg_snow", "egg_desert", "egg_candy", "egg_crystal", "egg_lava", "egg_space" } do nests[i] = { egg = e, at = now + ({ -5, 123, -5, 460, 852, -5 })[i] } end
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, coinMult = 6.2, pets = pets, team = t, slots = 5, best = 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, luck = 1.5, nestSlots = 6, nests = nests,
	sleds = { sled_start = true, sled_husky = true, sled_moss = true }, sled = "sled_husky", up = { magnet = 3 }, index = index, items = { egg_snow = 3, egg_crystal = 1, potion_speed = 2, potion_luck = 1, treat = 14, tuft = 6 },
	journey = { Step = 8, Have = 1757 }, pity = { 3, 5, 26 }, gifts = { 1 }, settings = { g_done = true }, sold = { [2] = 3 }, wild = { 1 }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "hatch6", goal = 6, have = 4, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
answers["Daily.Status"] = { canClaim = true, rewardIndex = 3, nextStreak = 3 }
answers["Leaderboard.Get"] = {}
for i = 1, 50 do table.insert(answers["Leaderboard.Get"], { rank = i, userId = i, displayName = "Player" .. i, value = 41250 - i * 310 }) end
Camp.build() Hud.init() Windows.init()
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 60, true) end
local out, made = {}, 0
env.gui.DescendantAdded:Connect(function() made += 1 end)
local names = { "pets", "nests", "index", "garage", "upgrades", "rebirth", "tracks", "trade", "top", "quests", "gifts", "daily", "shop", "potions", "settings" }
-- Сколько стоит действие и худший кадр из десяти следующих: сюда попадает отложенная часть.
local function cost(act) made = 0 local a = os.clock() act() local first, worst, n = (os.clock() - a) * 1000, 0, 0
	for i = 1, 14 do local b = os.clock() Windows.update() local ms = (os.clock() - b) * 1000 worst = math.max(worst, ms) task.wait() end
	return first, worst, made end
local rows = {}
for lap = 1, 3 do for _, n in names do
	rows[n] = rows[n] or {}
	local a, aw, an = cost(function() Windows.open(n) end)
	if not State.data then error("нет данных") end
	local r, rw, rn = cost(function() State.changed:Fire(State.data) end)
	local idle = 0 for _ = 1, 30 do local b = os.clock() Windows.update() idle += os.clock() - b end
	local c = os.clock() Windows.close() local shut = (os.clock() - c) * 1000
	rows[n][lap] = { a, aw, an, r, rw, rn, idle / 30 * 1000, shut }
	task.wait()
end end
local function mid(n, k) local q = { rows[n][2][k], rows[n][3][k] } table.sort(q) return (q[1] + q[2]) / 2 end
for _, n in names do local f = rows[n][1] out[#out + 1] = string.format("%-9s первое %6.2f (хвост %5.2f, %4d шт) | снова %6.2f (%5.2f, %4d) | данные %6.2f (%5.2f, %4d) | кадр %.3f | закрыть %.2f", n, f[1], f[2], f[3], mid(n, 1), mid(n, 2), mid(n, 3), mid(n, 4), mid(n, 5), mid(n, 6), mid(n, 7), mid(n, 8)) end
-- Отпустить оптом: войти, отметить одного, набрать всех, показать кто уйдёт, выйти. ARG many: 400 зверей.
Windows.open("pets") for _ = 1, 90 do Windows.update() end
for lap = 1, 2 do for _, step in { "Bulk", 40, L.name(PetData.RARITY[3]), "Drop", L.t("back") } do local a, aw, an = cost(function() click(step) end) out[#out + 1] = string.format("%-12s %6.2f (хвост %5.2f, %4d шт)", tostring(step), a, aw, an) end end
Windows.close()
out[#out + 1] = "остаток экземпляров " .. #env.gui:GetDescendants()
print(table.concat(out, "\n")) return "[]"
