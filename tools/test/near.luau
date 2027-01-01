-- Чужие сани на моём экране: настоящий Camp.update, сосед пишет о себе что угодно. Загородить мне дорогу и тормозить игру он не должен.
-- RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh tools/test/near.luau
local RS, WS = game:GetService("ReplicatedStorage"), game:GetService("Workspace")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " — " .. tostring(extra) else ""))
end
local Net = require(RS.LihFolk.Net)
Net.Request = function() return { ok = false, code = "Stub" } end
Net.On, Net.Send = function() end, function() end
local function person(name, attrs)
	local char = Instance.new("Model") char.Name = name
	local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Anchored = true root.Parent = char
	Instance.new("Humanoid", char)
	char.Parent = WS
	return { Name = name, DisplayName = name, UserId = 1, LocaleId = "en-us", Character = char, attrs = attrs, GetAttribute = function(self, k) return self.attrs[k] end, FindFirstChild = function() return nil end }, root
end
local function about(plot, team) return { Plot = plot, Team = team, Nests = "", NestSlots = 3, Tread = 1, Sled = "sled_comet", Rebirths = 0, Running = false } end
local BIG = "astral_leviathan:rainbow:20,inferno_dragon:rainbow:20,toxic_hydra:rainbow:20,nebula_quetzal:rainbow:20,sun_lion:rainbow:20,night_panther:rainbow:20"
local me, mine = person("Я", about(1, "leaf_pangolin:normal:1"))
local foe, his = person("Сосед", about(2, BIG))
local gui = Instance.new("Folder") gui.Parent = WS
_G.TestEnv = { player = me, gui = gui, players = { me, foe }, view = Vector2.new(1280, 720) }
WS:SetAttribute("Window", 9) WS:SetAttribute("WindowEnds", os.time() + 432) WS:SetAttribute("TrackSeed", 76)
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local function mod(n) return require(Client[n]) end
local Camp, Party, Path, Rig, Balance = mod("CampView"), mod("Party"), mod("Path"), mod("Rig"), require(RS.Shared.Balance)
local made, new = {}, Party.new
Party.new = function(...) local party = new(...) table.insert(made, party) return party end
Camp.build()
-- Где сейчас сани и звери соседа по трассе, вбок и вверх: d, x, y каждого.
local function spots()
	local list, party = {}, made[#made]
	if not party or not party.sled.model.Parent then return list end
	table.insert(list, party.frame.Position)
	for _, p in party.pets do table.insert(list, p.rig:node("Body").Position) end
	return list
end
local function frames(n, riding) for _ = 1, n do Camp.update(1 / 60, not riding) Rig.flush() end end
local function stand(d, x, y) return Path.frame(d, x, y + 5.5) end
local Track = require(RS.Shared.Track)
local function ahead(at) return Path.START_Z - at.Z end
local function shown(at) local _, y = Track.curve(ahead(at)) return at.Y - y > -20 end -- над снегом

me.attrs.Running, foe.attrs.Running = true, true
WS.CurrentCamera.CFrame = CFrame.lookAt(Path.frame(960, 0, 20).Position, Path.frame(1060, 0, 0).Position) -- вдали и за кадром чужие двигаются реже, до шести кадров
mine.CFrame, his.CFrame = stand(1000, 0, 0), stand(1500, 5, 0)
frames(6, true)
local list = spots()
check("соседа вдали видно на его месте", #list == 7 and math.abs(ahead(list[1]) - 1500) < 3 and shown(list[1]), list[1] and `{#list} мест, {ahead(list[1])} вперёд, {list[1].Y - select(2, Track.curve(1500))} над дорогой`)
local length = made[1].length

-- Стоит во мне, перед камерой, сзади, над головой: ни одна его деталь не ближе 60 studs и не над снегом.
local worst = math.huge
for _, at in { { 0, 0, 0 }, { -44, 0, 10 }, { 30, 0, 0 }, { -length, 0, 0 }, { 0, 0, 25 }, { 59 + length, 0, 0 }, { -59 - length, 0, 0 }, { 0, 0, 0 / 0 } } do
	his.CFrame = stand(1000 + at[1], at[2], at[3])
	frames(6, true)
	for _, p in spots() do if shown(p) then worst = math.min(worst, math.abs(ahead(p) - 1000)) end end
end
check("рядом с моими санями чужих нет, где бы сосед ни стоял", worst >= 60, worst)
frames(1, false) his.CFrame = stand(1000, 0, 0) frames(6, false)
check("из лагеря саней не видно", not shown(spots()[1]), spots()[1])
me.attrs.Running = false frames(16, false)
check("и его самого тоже", his.LocalTransparencyModifier > 0.9 or his.Transparency > 0.9, his.LocalTransparencyModifier)
me.attrs.Running = true frames(16, true) his.CFrame = stand(1500, 5, 0) frames(6, true)
check("выехал сам: сосед снова на трассе", shown(spots()[1]), spots()[1])
check("и тело его на месте", his.LocalTransparencyModifier < 0.1 and his.Transparency < 0.1, his.LocalTransparencyModifier)

-- Далеко, но сбоку и в небе: сани не выходят за дорогу и не взлетают.
his.CFrame = stand(1500, 90, 300) frames(6, true)
local cx, cy = Track.curve(1500)
local at = spots()[1]
check("чужие сани не дальше края дороги и не выше прыжка", at and math.abs(at.X - cx) <= Balance.TRACK_HALF + 0.01 and at.Y - cy <= 32, at and `{at.X - cx}, {at.Y - cy}`)

-- Прыгает между возможным и невозможным местом, потом начинает и кончает заезды каждый кадр: упряжка не собирается заново.
local before = #made
for i = 1, 120 do his.CFrame = if i % 2 == 0 then stand(1500, 0, 0) else CFrame.new(0, 10, Path.START_Z + 60) frames(1, true) end
check("прыжки туда и обратно не собирают упряжку заново", #made == before, #made - before)
his.CFrame = CFrame.new(0, 10, Path.START_Z + 60) frames(6, true)
check("на невозможном месте его не видно", #spots() == 0 or not shown(spots()[1]))
his.CFrame = stand(1500, 0, 0)
before = #made
local clock = os.clock()
for i = 1, 60 do foe.attrs.Running = i % 2 == 0 frames(1, true) end
check("заезд каждый кадр: не больше упряжки за две секунды", #made - before <= 1 + (os.clock() - clock) // 2, #made - before)
-- Поменялись местами, я спрыгнул, а он едет дальше на моих санях. Пока я лечу, вторых таких же саней рядом нет.
foe.attrs.Running = false frames(1, true) task.wait(2.1)
foe.UserId = 2 foe.attrs.Running, foe.attrs.Ride = true, "1|leaf_pangolin:normal:1|sled_comet|" frames(6, true)
check("без метки они бы двоились", #spots() > 0 and shown(spots()[1]))
me.attrs.Rides = 2 frames(6, true) check("лечу из саней, которые теперь ведёт он: вторых саней нет", #spots() == 0 or not shown(spots()[1]))
me.attrs.Rides = nil
foe.attrs.Ride = nil
foe.attrs.Running = false frames(1, true)
check("доехал: сани убраны", #spots() == 0)
table.insert(log, 1, if fails == 0 then "ВСЁ ПРОШЛО" else "ОШИБОК: " .. fails)
return table.concat(log, "\n")
