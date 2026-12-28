-- Из чего складывается кадр лагеря и откуда рывки: 40 секунд в лагере, --ARG игроков. Числа, без картинок.
-- Соседи бегают на дорожках, обгоняют друг друга по скорости, у них растут звери, меняются гнёзда, один перерождается, один выходит и входит.
local COUNT = tonumber("--ARG") or 1
local Plots = require(Shared.Plots)
local out, names, cost, worst = {}, {}, {}, {}
local function wrap(m, name, key)
	if type(m) ~= "table" or type(m[key]) ~= "function" then return end
	local old = m[key] local label = name .. "." .. key
	table.insert(names, label) cost[label] = { 0 }
	m[key] = function(...) local a = os.clock() local r = table.pack(old(...)) local t = cost[label] t[#t] += (os.clock() - a) * 1000 return table.unpack(r, 1, r.n) end
end
local parts = { World = "update", CampView = "update", CampBo = "update", Hud = "campUpdate", Windows = "update", Snow = "update", Aura = "update", Offer = "update", Yard = "update", Guide = "update", Beast = "step", Alive = "nest", Party = "petRig", Bo = "step", Fx = "update" }
-- Места лагеря: озеро, холм, уступ с шаром и остальные
local lake, place = Client:FindFirstChild("Lake") and mod("Lake"), Client:FindFirstChild("Place") and mod("Place")
local bluff = Client:FindFirstChild("Bluff") and mod("Bluff")
parts.Lake, parts.Place, parts.Bluff = "update", "update", "tick"
for name, key in parts do if Client:FindFirstChild(name) then wrap(mod(name), name, key) end end
wrap(Rig, "Rig", "flush") wrap(Rig, "Rig", "new") wrap(Rig, "Rig", "static") wrap(Rig, "Rig", "place")
table.sort(names)
local TEAMS = { "void_tarasque:normal:25,crystal_dragon:normal:25,yeti_king:normal:25,celestial_qilin:normal:25:mythic,astral_leviathan:normal:25", "storm_wolf:gold:10,snow_markhor:rainbow:10,sun_lion:normal:10", "frost_mammoth:normal:20:lucky,prism_mantis:normal:8,candy_kraken:ice:14,frost_jerboa:normal:3" }
local pets, t = team({ "void_tarasque:normal:9000", "crystal_dragon:normal:9000", "yeti_king:normal:900", "celestial_qilin:normal:900:mythic", "storm_wolf:normal:100" })
local now = os.time()
local mine = state({ speed = 9e6, rate = 900, coins = 5e5, pets = pets, team = t, best = 9000, runs = 9, hatched = 9, sled = "sled_husky", tread = 4, sleds = { sled_start = true, sled_husky = true }, settings = { g_done = true, mill = true }, nests = { { egg = "egg_crystal", at = now - 5 }, { egg = "egg_desert", at = now + 240 }, { egg = "egg_candy", at = now + 1200 } } })
State.set(mine)
Camp.build() Hud.init() Windows.init() mod("Guide").init() mod("Offer").init() mod("Snow").init()
local HOME = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10" -- кто живёт во дворах
local yards = Client:FindFirstChild("Yard") and mod("Yard") if yards then yards.init() end
me.attrs.Home, me.attrs.Camp = HOME, "13:0:12"
if lake and place then lake.init() for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end place.init() end
State.changed:Fire(mine)
local function join(i)
	local c = char:Clone() c.Name = "P" .. i c.Parent = WS
	c.HumanoidRootPart.CFrame = Plots.mill(i) * CFrame.new(0, 4, 0)
	return person("P" .. i, { Plot = i, Home = HOME, Camp = "13:0:12", Team = TEAMS[i % 3 + 1], Nests = "egg_lava@" .. (now + 90) .. ",egg_snow@" .. (now - 9), NestSlots = 3, Tread = i % 8 + 1, Sled = "sled_husky", Rebirths = i % 4, Speed = 1000 * i, Coins = 0, Rate = 1, Best = 700 * i, Running = false, Training = true }, c)
end
for i = 2, math.min(COUNT, 8) do env.players[i] = join(i) env.players[i].UserId = i end
root.CFrame = State.campSpawn()
local slowTick = 0
local function step(dt)
	World.update(dt) RunView.update(dt) mod("DuelView").update(dt) Camp.update(dt, true) if yards then yards.tick(dt) end Hud.campUpdate(dt) Windows.update() mod("Snow").update(dt) mod("Aura").update(dt) if lake and place then lake.update(dt) place.update(dt) end if bluff then bluff.tick(dt) end Rig.flush()
	slowTick -= dt if slowTick <= 0 then slowTick = 1 Hud.dot("gifts", Windows.giftReady()) Ui.fit() if Hud.free() then local _ = mod("Guide").tick() or mod("Duel").tick() or mod("Offer").tick() end end
	mod("Offer").update(dt) mod("Guide").update()
end
for _ = 1, 900 do step(1 / 60) end
task.wait()
local made, killed, who, late = 0, 0, {}, true
game.DescendantAdded:Connect(function(o) made += 1 local k = o.ClassName .. " " .. o.Name .. " в " .. (if o.Parent then o.Parent.Name else "?") who[k] = (who[k] or 0) + 1 end)
WS.DescendantRemoving:Connect(function() killed += 1 end)
local rows, adds, dels, heap, at = {}, {}, {}, {}, {}
for i = 1, 60 * 40 do
	local sec = i / 60
	-- Игрок обходит лагерь, камера крутится вокруг него.
	local a = sec * 0.35
	root.CFrame = CFrame.new(math.sin(sec * 0.16) * 60, 3.5, 60 + math.cos(sec * 0.16) * 110) * CFrame.Angles(0, a, 0)
	WS.CurrentCamera.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, 7, 15)).Position, root.Position)
	if i % 60 == 0 then
		for k = 1, #env.players do local p = env.players[k] p.attrs.Speed = 1000 * k + (sec * 731 * k) % 5000 end -- места в списке меняются
	end
	local other = env.players[2]
	if other then
		if i == 300 then other.attrs.Team = string.gsub(other.attrs.Team, ":(%d+)", function(n) return ":" .. (tonumber(n) + 1) end) end
		if i == 600 then other.attrs.Nests = "egg_pine@" .. (now + 300) end
		if i == 900 then other.attrs.Rebirths += 1 end
		if i == 1200 then env.players[2] = table.remove(env.players) end -- вышел (последний встал на его место в списке)
		if i == 1500 then table.insert(env.players, other) end
	end
	if i == 1800 then State.set(table.clone(mine)) end
	for _, n in names do local c = cost[n] c[#c + 1] = 0 end
	made, killed = 0, 0
	local mem = gcinfo()
	local b = os.clock() step(1 / 60) rows[i] = (os.clock() - b) * 1000
	heap[i] = math.max(0, gcinfo() - mem) adds[i], dels[i] = made, killed at[i] = i
	if i % 30 == 0 then task.wait() end
end
local function line(label, r) local q, sum = table.clone(r), 0 if #q > 2400 then table.remove(q, 1) end for _, x in q do sum += x end table.sort(q) out[#out + 1] = string.format("%-20s средн %7.3f  p95 %7.3f  p99 %7.3f  макс %7.2f", label, sum / #q, q[math.ceil(#q * .95)], q[math.ceil(#q * .99)], q[#q]) end
line("весь кадр", rows) for _, n in names do line(n, cost[n]) end line("создано", adds) line("убрано", dels) line("память, КБ", heap)
table.sort(at, function(a, b) return rows[a] > rows[b] end)
for k = 1, 10 do local i = at[k] local best = {} for _, n in names do if cost[n][i + 1] > 0.3 then best[#best + 1] = string.format("%s %.1f", n, cost[n][i + 1]) end end out[#out + 1] = string.format("рывок: кадр %d, %.1f мс, создано %d: %s", i, rows[i], adds[i], table.concat(best, ", ")) end
local by = {} for k, n in who do by[#by + 1] = { k, n } end table.sort(by, function(a, b) return a[2] > b[2] end) local text = {} for i = 1, math.min(#by, 12) do text[i] = by[i][1] .. " " .. by[i][2] end out[#out + 1] = "создано: " .. table.concat(text, ", ")
print(table.concat(out, "\n")) return "[]"
