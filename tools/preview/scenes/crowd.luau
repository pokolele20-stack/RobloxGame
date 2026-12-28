-- Скорость на полном сервере числами, без картинок: лагерь и заезд, восемь игроков. Миллисекунды кадра и сколько зверей за кадр посчитано по костям.
local Sim, Path, Plots = require(Shared.Sim), mod("Path"), require(Shared.Plots)
local Animator, Party = mod("Animator"), mod("Party")
local out = {}
local function say(...) local t = {} for _, x in { ... } do t[#t+1] = if type(x) == "number" then string.format("%.2f", x) else tostring(x) end out[#out+1] = table.concat(t, " ") end
local steps, ours = 0, 0
local each = {} -- сколько стоит каждое место, мкс за кадр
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
	steps = 0 ours = 0 for n in each do each[n] = 0 end
	for i = 1, n do if prep then prep(i) end local a = os.clock() act(i) rows[i] = (os.clock() - a) * 1000 sum += rows[i] if i % 60 == 0 then task.wait() end end
	table.sort(rows)
	say(label, "| средн", sum / n, "p95", rows[math.ceil(n * 0.95)], "макс", rows[n], "зверей за кадр", steps / n, "| озеро", string.format("%.3f", ours / n * 1000)) local parts = {} for k, v in each do table.insert(parts, string.format("%s %.0f", k, v / n * 1e6)) end say("    места:", table.concat(parts, ", "))
end
local function camera(i) WS.CurrentCamera.CFrame = CFrame.lookAt((State.campSpawn() * CFrame.new(0, 7, 15)).Position, (State.campSpawn() * CFrame.Angles(0, i or 0, 0) * CFrame.new(0, 0, -20)).Position) end
local lake = Client:FindFirstChild("Lake") and mod("Lake") if lake then lake.init() end
local place = Client:FindFirstChild("Place") and mod("Place") -- остальные места лагеря: в замере вместе с озером
if place then for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring" } do if Client:FindFirstChild(n) then mod(n).init() end end place.init() end

if place and place.defs then for n, d in place.defs do each[n] = 0 for _, f in { "step", "after" } do local old = d[f] if old then d[f] = function(...) local a = os.clock() old(...) each[n] += os.clock() - a end end end end end
local clock_ = 5000 if place then place.now = function() return clock_ end end if lake then lake.now = function() return clock_ end if place then lake.input = function() return Vector3.zero end place.input = lake.input end end
local function camp() clock_ += DT Camp.update(DT, true) if yards then yards.tick(DT) end if lake then local a = os.clock() lake.update(DT) if place then place.update(DT) end ours += os.clock() - a end Rig.flush() if lake then local a = os.clock() lake.pose(DT) if place then place.pose(DT) end ours += os.clock() - a end end
for _ = 1, 900 do camp() end -- места достраиваются по кусочку в кадр, замер после стройки
root.CFrame = State.campSpawn() for _ = 1, 60 do frame(DT, true) end camera()
meter("лагерь, один", 300, camp)
for i = 2, 8 do
	local c = Instance.new("Model") local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Anchored = true r.Parent = c Instance.new("Humanoid", c) c.Parent = WS
	r.CFrame = Plots.frame(i) * CFrame.new(0, 4, -48)
	table.insert(env.players, person("P" .. i, { Plot = i, Team = big, Home = HOME, Nests = "", NestSlots = 3, Tread = 3, Sled = "sled_husky", Rebirths = 0, Speed = 100, Coins = 0, Rate = 1, Best = 0, Running = false }, c))
end
for _ = 1, 400 do frame(DT, true) end camera()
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
RunView.active = false for i = 2, 8 do env.players[i].attrs.Running = false end
if lake then -- последним, чтобы лишние тела не портили счёт заезда: все восемь катаются, я смотрю со льда: двое кружатся, один рыбачит, остальные носятся
	local LakeR = require(Shared.Lake)
	local AT, look, hold = LakeR.AT, Instance.new("HumanoidDescription"), {}
	for i, p in env.players do
		local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
		m.Parent = WS hold[p] = p.Character p.Character = m p.Parent = p.Parent or true
		m.HumanoidRootPart.Anchored = true
	end
	local t = 0
	local function go()
		t += DT
		for i, p in env.players do
			local a, r = t * 0.9 + i * 0.8, 14 + 3.6 * i
			local q, w = AT + Vector3.new(math.cos(a) * r, 3.5, math.sin(a) * r), a + math.pi
			p.Character.HumanoidRootPart.CFrame = CFrame.new(q) * CFrame.Angles(0, -w, 0)
			if i == 2 or i == 3 then p.attrs.Lake = LakeR.write({ id = 1, n = 2, x = 6, z = -10, phi = 0, w = 8, at = 5000 }, i - 1) end
			if i == 4 then p.attrs.Lake = `fish:{clock_ - 8 - t % 8}:13:1.4` end
		end
		WS.CurrentCamera.CFrame = CFrame.lookAt(AT + Vector3.new(46, 9, 6), AT)
	end
	for i = 1, 200 do go() camp() end
	meter("озеро, все восемь на льду", 600, camp, go)
	say("  из них катающихся видно", (function() local n = 0 for _ in lake.all do n += 1 end return n end)())
	if place then
		local Marks = require(Shared.Places)
		for _, p in env.players do p.attrs.Lake = nil end
		-- Место, что заняли, кто: вид оттуда, где стоит игрок
		local function busy(label, name, from, to, set, each)
			for i, p in env.players do
				local seat = set(i)
				p.attrs.Place = seat and Marks.write({ place = name, kind = seat[1], at = clock_ - 3, a = seat[2] or 0, b = seat[3] or 0 }) or nil
				p.Character.HumanoidRootPart.CFrame = CFrame.new(from + Vector3.new(i * 2 - 8, 0, 4))
			end
			local function look() if each then each() end WS.CurrentCamera.CFrame = CFrame.lookAt(from + Vector3.new(0, 6, 8), to) end
			for i = 1, 200 do look() camp() end
			meter(label, 600, camp, look)
			for _, p in env.players do p.attrs.Place = nil end
		end
		if Client:FindFirstChild("Doze") then
			local D = require(Shared.Doze)
			busy("йети, четверо щекочут, четверо смотрят", "doze", D.AT * Vector3.new(6, 3, -40), D.AT * Vector3.new(0, 6, 0), function(i) return i <= 4 and { "tickle", i } end, function() WS:SetAttribute("Doze", D.write({ kind = "calm", at = clock_, from = clock_, level = 0.6, rate = 0, who = 0, spot = 0 })) end)
			WS:SetAttribute("Doze", nil)
			if Client:FindFirstChild("Hill") then
				local H = require(Shared.Hill)
				busy("горка, пятеро в сугробе, трое смотрят", "hill", H.AT * Vector3.new(6, 3, -150), H.AT * Vector3.new(0, 6, -120), function(i) return i <= 5 and { "ride", i * 10 + 5 } end)
			end
		end
	end
	for p, c in hold do p.attrs.Lake = nil p.Character:Destroy() p.Character = c end
	for _ = 1, 30 do camp() end
end
print(table.concat(out, "\n"))
return "[]"
