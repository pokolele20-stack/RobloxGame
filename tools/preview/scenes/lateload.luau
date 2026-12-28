-- Что появляется в мире после того, как экран загрузки решил, что всё на месте (Loading: around). lateload: вернувшийся, lateload:new: новичок.
WS:SetAttribute("Window", 9) -- снаружи ночь: полная луна
WS:SetAttribute("YetiEvent", os.time() + 600)
local function body()
	local m = Instance.new("Model") m.Name = "Me"
	local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Size = Vector3.new(2, 2, 1) r.Anchored = false r.Position = Vector3.new(0, 4, 120) r.Parent = m
	local h = Instance.new("Part") h.Name = "Head" h.Size = Vector3.new(1.2, 1.2, 1.2) h.Position = Vector3.new(0, 5.6, 120) h.Parent = m
	local w = Instance.new("WeldConstraint", h) w.Part0, w.Part1 = r, h
	Instance.new("Humanoid", m) m.PrimaryPart = r m.Parent = WS
	return m
end
local function reborn(gap)
	me.Character:Destroy() me.Character = nil
	if gap then gap() end
	me.Character = body() born:Fire(me.Character)
end
me.Character = body()
me.HasAppearanceLoaded = function() return true end
local guest = person("Сосед", { Plot = 2, Team = "storm_wolf:normal:3", Nests = "", NestSlots = 3, Tread = 1, Sled = "sled_start" }, nil)
env.players = { me, guest }
local veteran = string.find("--ARG", "new") == nil
local fresh = state(if veteran then { intro = true, runs = 5, hatched = 3 } else { intro = false, runs = 0, hatched = 0 })
answers["State.Get"] = fresh
local works = not string.find("--ARG", "fail")
answers["Run.Start"] = function() return if works then { ok = true, data = { intro = not State.data.intro, seed = if State.data.intro then 76 else 1, stats = State.data.stats, done = {} } } else { ok = false, code = "NetworkError" } end
answers["Daily.Status"] = { canClaim = true, rewardIndex = 1, nextStreak = 1 }
answers["Run.Finish"] = function() return { ok = true, data = { intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false } } end
local Sim = require(Shared.Sim)
local s, crashes = nil, 0
do
	local old, go = Sim.new, Sim.step
	Sim.new = function(...) s = old(...) return s end
	Sim.step = function(...) local e = go(...) for _, x in e do if x.kind == "crash" then crashes += 1 end end return e end
end
do
--MAIN
end
local seen, first, order = {}, {}, {}
local start = os.clock()
local function pass(f)
	local fresh = 0
	for _, o in WS:GetDescendants() do
		if o:IsA("MeshPart") then
			local key = o.MeshId .. o.TextureID
			if not seen[key] then
				seen[key] = f
				fresh += 1
				local m = o:FindFirstAncestorWhichIsA("Model")
				table.insert(order, { f, if m then m.Name else o.Name, o:GetFullName() })
			end
		end
	end
	return fresh
end
local closed = nil
local quiet = 0
print("сразу после Main сеток", pass(0))
for f = 1, 420 do
	_G.Step(1 / 60)
	task.wait()
	if f % 6 == 0 then
		local n = pass(f)
		if n == 0 and not closed then closed = f end
	end
end
print("старый around закрыл бы на кадре", closed)
local by = {}
for _, o in order do
	if o[1] > (closed or 0) then
		local k = o[1] .. " " .. o[2]
		by[k] = (by[k] or 0) + 1
	end
end
local list = {}
for k, n in by do table.insert(list, k .. " x" .. n) end
table.sort(list, function(a, b) return tonumber(string.match(a, "^%d+")) < tonumber(string.match(b, "^%d+")) end)
print("позже: " .. table.concat(list, ", "))
return "[]"
