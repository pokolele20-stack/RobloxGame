-- Сколько деталей в лагере: пустой, со мной, с восемью игроками. campcount:1
local Plots = require(Shared.Plots)
Hud.init() Windows.init() Camp.build()
local HOME = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10" -- кто живёт во дворах
local yards = Client:FindFirstChild("Yard") and mod("Yard") if yards then yards.init() end
-- Места лагеря достраиваются первыми, иначе в счёт не попадут
local lake, place = Client:FindFirstChild("Lake") and mod("Lake"), Client:FindFirstChild("Place") and mod("Place") if lake then lake.init() for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end place.init() end
local bluff = Client:FindFirstChild("Bluff") and mod("Bluff")
local function raise() for _ = 1, 600 do if lake then lake.update(1 / 60) place.update(1 / 60) if bluff then bluff.tick(1 / 60) end end end end
local function count()
	local n, by = 0, {}
	for _, p in Rig.root:GetDescendants() do if p:IsA("BasePart") then n += 1 local top = p while top.Parent ~= Rig.root do top = top.Parent end by[top.Name] = (by[top.Name] or 0) + 1 end end
	local list = {} for k, v in by do list[#list + 1] = { k, v } end table.sort(list, function(a, b) return a[2] > b[2] end)
	local s = {} for i = 1, math.min(6, #list) do s[i] = list[i][1] .. " " .. list[i][2] end
	local yards, sets = 0, 0
	for _, f in WS:GetDescendants() do if f.Name:sub(1, 5) == "Yard_" then sets += 1 for _, q in f:GetDescendants() do if q:IsA("BasePart") then yards += 1 end end end end
	return n .. " | дворов " .. sets .. ", в них " .. yards .. " | " .. table.concat(s, ", ")
end
local out = { "пустой лагерь " .. count() }
local pets, t = team({ "sun_lion:normal:600", "snow_markhor:normal:80", "storm_wolf:normal:10" })
State.set(state({ speed = 9e6, best = 40000, pets = pets, team = t, tread = 3 }))
me.attrs.Best, me.attrs.Home, me.attrs.Camp = 40000, HOME, "13:0:12" -- построено всё
root.CFrame = State.campSpawn()
for _ = 1, 60 do frame(1 / 60, true) end raise()
out[2] = "я один " .. count()
for i = 2, 8 do
	local c = Instance.new("Model") local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Anchored = true r.Parent = c Instance.new("Humanoid", c) c.Parent = WS
	r.CFrame = Plots.spawn(i)
	table.insert(env.players, person("P" .. i, { Plot = i, Team = me.attrs.Team, Home = HOME, Camp = "13:0:12", Nests = "", NestSlots = 3, Tread = 3, Sled = "sled_husky", Rebirths = 0, Speed = 100, Coins = 0, Rate = 1, Best = 40000, Running = false }, c))
end
for _ = 1, 400 do frame(1 / 60, true) end raise()
out[3] = "восемь игроков " .. count()
print(table.concat(out, "\n"))
return "[]"
