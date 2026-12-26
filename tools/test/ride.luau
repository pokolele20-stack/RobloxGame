-- Клиент и сервер вместе: настоящий RunView пишет ленту, настоящие обработчики Runs её проигрывают. Заезды на сервере и на экране должны совпасть до последнего бита,
-- монеты на табло с начисленными, а сцены клиента не короче тех, что ждёт сервер.
local RS, SSS, WS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("Workspace")
local Net, Sim, Track = require(RS.LihFolk.Net), require(RS.Shared.Sim), require(RS.Shared.Track)
local log, fails = {}, 0
local ONLY = _G.ONLY -- какие заезды проверять: все сразу облако не успевает, частями их гоняет tools/test/ride.sh
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra then " — " .. tostring(extra) else ""))
end

-- Вместо сети прямые вызовы, вместо игрока таблица: у обеих сторон она одна.
local calls, client, sent = {}, {}, { bytes = 0, parts = 0, last = nil }
Net.Handle = function(name, spec) calls[name] = spec end
Net.Listen = Net.Handle
Net.Push = function(name)
	local function fire(d) if client[name] then client[name](d) end end
	return { Fire = function(_, _, d) fire(d) end, FireAll = function(_, d) fire(d) end }
end
Net.On = function(name, f) client[name] = f end
local char = Instance.new("Model")
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Anchored = true root.Parent = char
Instance.new("Humanoid", char)
char.Parent = WS
local me = { Name = "Тест", DisplayName = "Тест", UserId = 1, LocaleId = "en-us", Character = char, Parent = game:GetService("Players"), attrs = {},
	GetAttribute = function(self, k) return self.attrs[k] end, SetAttribute = function(self, k, v) self.attrs[k] = v end }
local function call(name, ...)
	local spec = calls[name]
	if not spec then return { ok = false, code = "Stub" } end
	for i, v in spec.args do if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end end
	return spec.handler(me, ...)
end
Net.Send = function(name, part, b) sent.bytes += buffer.len(b) sent.parts += 1 call(name, part, b) end
Net.Request = function(name, ...) local r = call(name, ...) if name == "Run.Finish" then sent.last = r end return r end

-- Сервер.
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, PlayerData, slices = require(RS.LihFolkConfig), require(LF.PlayerData), {}
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
require(LF.Currency).Init(Config.Currency) require(LF.Inventory).Init(Config.Inventory) require(LF.Receipts).Init(Config.Receipts) require(LF.Shop).Init(Config.Shop)
require(LF.Leaderboard).Add = function() end
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Journey" } do require(G[n]).Init() end
local P, Runs = require(G.Profile), require(G.Runs)
local profile = { Data = {}, State = "active" }
for n, f in slices do profile.Data[n] = f() end
PlayerData.Get = function() return profile end
PlayerData.MarkDirty = function() end
local data = profile.Data.Game
data.Intro = true
P.publish(me, data)
local now, signals = 0, {}
Runs.now = function() return now end
Runs.Suspect:Connect(function(_, kind, detail) table.insert(signals, kind .. " " .. detail) end)

-- Клиент.
local gui = Instance.new("Folder") gui.Parent = WS
_G.TestEnv = { player = me, gui = gui, players = { me }, view = Vector2.new(1280, 720) }
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Zones = require(game.ReplicatedStorage.Shared.Zones)
local function mod(n) return require(Client[n]) end
local Rig, World, Hud, State, RunView, Controls = mod("Rig"), mod("World"), mod("Hud"), mod("State"), mod("RunView"), mod("Controls")
State.set(P.view(me, data))
World.init() Hud.init()
client["Run.Revive"] = RunView.revive
client.State = State.set
local sims = {}
local new = Sim.new
Sim.new = function(...) local s = new(...) table.insert(sims, s) return s end

local function differ(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" then return if a == b then nil else `{path}: {a} и {b}` end
	for k, v in a do if k ~= "chunks" then local bad = differ(v, b[k], `{path}.{k}`) if bad then return bad end end end
	for k in b do if a[k] == nil and k ~= "chunks" then return `{path}.{k} лишнее` end end
	return nil
end

local rand = Track.rng(20261223)
local mine: any
Controls.read = function()
	if not mine then return { steer = 0, jump = false, nitro = false } end
	local s, best = mine, nil
	for i = math.floor(s.d / 200), math.floor((s.d + 130) / 200) do for _, it in Sim.chunk(s, i) do
		if it.d > s.d + 4 and it.d < s.d + 130 and (it.kind == "block" or it.kind == "roller") and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
	end end
	local want = if s.wild then s.wild.x elseif best then (if best.x > -4 then best.x - 18 else best.x + 18) else 0
	return { steer = Sim.toward(s, want), jump = rand() < 0.01, nitro = s.energy > 0.8 and rand() < 0.1 }
end

local SCENES = Runs.SCENES or { out = 2.35, catch = 2.1, border = 0.8 }
local L, board = mod("L10n"), nil
for _, label in gui:GetDescendants() do if label:IsA("TextLabel") and label.Size == UDim2.fromOffset(240, 48) and label.Position == UDim2.new(1, -84, 0, -4) then board = label end end
-- Числа под надписями: на табло тысячи округлены, и разница в несколько монет то видна, то нет.
local exact, num = {}, L.num
L.num = function(n) local text = num(n) exact[text] = n return text end
local clock = os.clock()
-- Окно поимки открыто, пока заезд не закончен. Передышка нужна облаку: без неё длинная проверка обрывается.
local over, breath = true, os.clock()
Hud.askRevive = function() while not over do task.wait() end end
Hud.fade = function(f) f() end -- затемнение идёт по настоящим часам и закрыло бы уже следующий заезд
local function rest() if os.clock() - breath > 2 then task.wait() breath = os.clock() end end
for i, o in { { 30, 60, 0 }, { 60, 60, 3e3 }, { 144, 40, 3e4 }, { 24, 90, 1e6 }, { 75, 90, 1e9 }, { 240, 40, 1e8 }, { 60, 120, 8e11 }, { 30, 120, 1e14 } } do
	if ONLY and not table.find(ONLY, i) then continue end
	local began = os.clock()
	local fps, secs = o[1], o[2]
	data.Speed, data.FreeRevive, data.Calls = o[3], 0, 0
	if i > 2 then data.Sleds.sled_comet = true end -- с санями, от которых монет больше
	if i > 1 then for _, id in { "steer", "jump", "roller", "swing", "pulse", "drop", "mud", "bounce", "ramp", "egg", "power", "wild" } do data.Settings["l_" .. id] = true end end -- в первом заезде идут уроки
	State.set(P.view(me, data))
	table.clear(sims) table.clear(signals)
	sent.bytes, sent.parts, sent.last = 0, 0, nil
	now += 60
	local start, from = call("Run.Start").data, now
	RunView.begin(false, start.seed, start.stats, start.done, nil, start.home, start.open, start.calm, start.marks, nil, start.learn)
	mine = sims[2]
	local rode, caught, saves, frames = 0, 0, 0, 0
	-- Пойман посреди выхода нового хранителя: замедление оборвалось, и лента отстала меньше.
	local zone, entered, cuts = mine.zone, -math.huge, 0
	local function border()
		if mine.zone ~= zone then zone, entered = mine.zone, now end
		if mine.caught and now - entered < 1.6 then entered, cuts = -math.huge, cuts + 1 end
	end
	over = false
	while rode < secs and not mine.done do
		rest()
		local real = (0.7 + rand() * 0.6) / fps
		now += real
		RunView.update(real)
		border()
		Rig.flush()
		rode += real
		frames += 1
		if mine.caught and mine.revives == saves then -- позванный Бо ещё 6,6 с бежит, отбивает и толкает
			caught += real
			if caught > 2.2 then
				caught = 0
				if saves == 2 then break end
				saves += 1
				if saves == 1 then call("Run.FreeRevive") else Runs.canRevive(me) Runs.grantRevive(me) end
			end
		end
	end
	-- Время вышло: сразу после очередного куска, пока обе стороны в одном месте, хранитель ставится вплотную.
	local parts = sent.parts
	local late = now + 60
	while not mine.done and (not mine.caught or mine.revives < saves) do
		rest()
		if now > late then check("хранитель догоняет", false, `d {mine.d // 1} v {mine.v // 1} lead {mine.lead} пойман {mine.caught} спасён {mine.revives} из {saves}, кусков {sent.parts}, время {mine.t}`) break end
		now += 0.017 RunView.update(0.017) border()
		if sent.parts > parts and not mine.caught then parts = sent.parts for _, s in sims do s.lead, s.ghost, s.slow, s.v = 0.1, 0, 3, 20 end end
	end
	local shown, lag = exact[board.Text], now - from - mine.t
	-- Закрытые ворота: сани докатываются, итог приходит сам.
	local count = 0
	while mine.done and not sent.last and count < 900 do
		count += 1 now += 1 / 60 RunView.update(1 / 60) task.wait()
	end
	if mine.done then
		-- У ворот сани едут уже без записи: сверяем по тому, где заезд кончился.
		check("докатились до ворот", mine.v < 6 and Zones.list[mine.zone + 1].start - mine.d < 200, `{mine.v} и {mine.d}`)
		for _, k in { "d", "x", "v", "vx", "y", "t", "lead", "nitro", "boost", "ghost" } do mine[k] = sims[1][k] end
	end
	over = true
	local waited = os.clock()
	while not sent.last and os.clock() - waited < 5 do task.wait() end
	local bad = differ(mine, sims[1], "заезд")
	local r = sent.last
	check(`{fps} к/с, скорость {o[3]}: на экране и на сервере одно и то же`, not bad and r and r.ok and r.data.distance == math.floor(mine.d) and #signals == 0, bad or (if r and r.ok then `{r.data.distance} studs, из мира {mine.home} в {mine.zone}{if mine.done then ', ворота' else ''}, яиц {#mine.eggs}, звери {#mine.got}, спасений {mine.revives}, кадров {frames}, {sent.bytes // rode} байт/с, монет {r.data.coins}` else tostring(r and r.code)) .. " " .. table.concat(signals, "; "))
	check("на табло столько же монет, сколько начислено", r and r.ok and shown == r.data.coins, `{shown} и {r and r.ok and r.data.coins}, разница {r and r.ok and shown and shown - r.data.coins}`)
	local least = SCENES.out + (mine.zone - mine.home - cuts) * SCENES.border + mine.revives * SCENES.catch
	check("сцены не короче, чем ждёт сервер", lag > least - 0.01, string.format("лента отстала на %.2f с, сервер ждёт не меньше %.2f", lag, least))
	RunView.stop()
	table.insert(log, string.format("заезд %d занял %.0f с", i, os.clock() - began))
	task.wait(1.5) -- занавес итога закрывает заезд с опозданием: без паузы он гасил следующий, и проверка крутилась вечно
end
-- Каюр спрыгнул сам: лента кончается там же на обеих сторонах, сцена не короче той, что сервер ждёт после конца ленты.
if not ONLY or table.find(ONLY, 1) then
	data.Speed = 1e6
	State.set(P.view(me, data))
	table.clear(sims) table.clear(signals)
	sent.last = nil
	now += 60
	local start = call("Run.Start").data
	RunView.begin(false, start.seed, start.stats, start.done, nil, start.home, start.open, start.calm, start.marks, nil, start.learn)
	mine = sims[2]
	local count, at = 0, 0
	while not mine.quit and not mine.caught and count < 3000 do
		count += 1 now += 1 / 60
		if mine.d - mine.from > 700 then Hud.bail_() end
		RunView.update(1 / 60) Rig.flush() rest()
	end
	check("спрыгнул", mine.quit, `d {mine.d // 1}`)
	local d, shown = mine.d, exact[board.Text]
	while not sent.last and at < 5 do at += 1 / 60 now += 1 / 60 RunView.update(1 / 60) task.wait() end
	local r = sent.last
	check("спрыгнул: метры и монеты те же, сторож молчит", r and r.ok and r.data.distance == math.floor(d) and sims[1].quit and r.data.coins == shown and #signals == 0, `{r and r.ok and r.data.distance} и {d}, монет {r and r.ok and r.data.coins} и {shown} {table.concat(signals, "; ")}`)
	check("спрыгнул: сцена не короче, чем ждёт сервер", at >= SCENES.catch, at)
	RunView.stop()
	task.wait(1.5)
end
-- Сцена поимки идёт по настоящим часам: от поимки до окна спасения.
task.wait(2.5) table.clear(sims)
now += 60
local asked: number? = nil
Hud.askRevive = function() asked = os.clock() return true end
local start = call("Run.Start").data
RunView.begin(false, start.seed, start.stats, start.done, nil, start.home, start.open, start.calm, start.marks, nil, start.learn)
mine = sims[2]
while not mine.caught do now += 0.017 RunView.update(0.017) if mine.t > 3 then for _, s in sims do s.lead, s.ghost, s.slow, s.v = 0.1, 0, 3, 20 end end end
local at = os.clock()
while not asked and os.clock() - at < 5 do task.wait() end
check("поимка не короче, чем ждёт сервер", asked and asked - at >= SCENES.catch - 0.02, asked and asked - at)
RunView.stop()
table.insert(log, 1, (if fails == 0 then "ВСЁ ПРОШЛО" else "ОШИБОК: " .. fails) .. string.format(", %.0f с", os.clock() - clock))
return table.concat(log, "\n")
