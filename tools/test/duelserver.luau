-- Гонка вдвоём на сервере: два поддельных игрока, вызов, ленты, награда, выходы. bash tools/roblox/run_luau.sh tools/test/duelserver.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, inbox = {}, {}
local made = {} -- имя канала одно на всю игру, как и в настоящей Net
Net.Handle = function(name, spec) assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true calls[name] = spec end
Net.Listen = Net.Handle
Net.Push = function(name)
	assert(not made[name], "канал " .. name .. " создан дважды") made[name] = true
	return { Fire = function(_, p, ...) inbox[p] = inbox[p] or {} table.insert(inbox[p], { name, ... }) end, FireAll = function() end }
end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData, Leaderboard, Watch = require(LF.PlayerData), require(LF.Leaderboard), require(G.Watch)
local slices, board, clock = {}, {}, 0
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
Leaderboard.Add = function(p, id, n) board[id] = board[id] or {} board[id][p] = (board[id][p] or 0) + n end
Watch.now, Watch.log, Watch.kick, Watch.ban = function() return clock end, function() end, function() end, function() end
Watch.Init()
require(LF.Currency).Init(Config.Currency)
require(LF.Inventory).Init(Config.Inventory)
local Receipts = require(LF.Receipts) Receipts.SetCustomGrant = function() end Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
require(LF.Shop).OwnsPass = function() return false end
Config.Leaderboard.boards.Best.source, Config.Leaderboard.boards.Rebirths.source = function() return 0 end, function() return 0 end
Leaderboard.Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
require(LF.DailyRewards).Init(Config.Daily)
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Drill", "Duels", "Snow", "Events", "Store", "Journey", "Merchant", "Admin" } do require(G[n]).Init() end

local P, Runs, Duels, Drill, Pets = require(G.Profile), require(G.Runs), require(G.Duels), require(G.Drill), require(G.Pets)
local Rules, Sim, Tape, Save, Cur = require(RS.Shared.Duel), require(RS.Shared.Sim), require(RS.Shared.Tape), require(G.Save), require(LF.Currency)
local Track = require(RS.Shared.Track)
--RACER
Racer = Racer(Sim)
local people, ids = {}, {}
PlayerData.Get = function(p) return people[p] end
PlayerData.MarkDirty = function() end
local function newbie(name, id, speed)
	local p = Instance.new("Folder") p.Name = name
	local shown = Instance.new("StringValue") shown.Name = "DisplayName" shown.Parent = p
	for _, part in { "UserId", "GetNetworkPing" } do local v = Instance.new("StringValue") v.Name = part v.Parent = p end
	local profile = { Data = {}, State = "active" }
	for n, f in slices do profile.Data[n] = f() end
	people[p], ids[p] = profile, id
	local d = profile.Data.Game
	d.Intro, d.Speed = true, speed
	P.starter(p, d)
	return p, d
end
local a, da = newbie("А", 1, 1e6) -- доехал до третьего мира
da.Best = require(RS.Shared.Zones).list[3].start + 10
local b, db = newbie("Б", 2, 100)
local c, dc = newbie("В", 3, 100)
Duels.id = function(p) return ids[p] end
Duels.find = function(id) for p, i in ids do if i == id and people[p] then return p end end return nil end
local now, signals = 0, {}
Runs.now = function() return now end
Runs.Suspect:Connect(function(_, kind) signals[kind] = (signals[kind] or 0) + 1 end)
-- Настоящий лимит частоты для кусков ленты: им меряется обрыв связи.
local limit = { burst = calls["Duel.Tape"].rate.burst, per = calls["Duel.Tape"].rate.perSecond, left = {}, at = {} }
local function tape(p, part, b)
	local left = math.min(limit.burst, (limit.left[p] or limit.burst) + (now - (limit.at[p] or now)) * limit.per)
	limit.at[p], limit.left[p] = now, left
	if left < 1 then limit.lost = (limit.lost or 0) + 1 return end
	limit.left[p] = left - 1
	calls["Duel.Tape"].handler(p, part, b)
end
local function count(p, name, kind) local n = 0 for _, m in inbox[p] or {} do if m[1] == name and (not kind or m[2] and m[2].kind == kind) then n += 1 end end return n end
local function call(p, name, ...)
	local spec = calls[name] clock += 1
	for i, v in spec.args do if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end end
	local ok, r = pcall(spec.handler, p, ...)
	return if ok then r or { ok = true } else { ok = false, code = "ERROR " .. tostring(r) }
end
local function last(p, name) for i = #(inbox[p] or {}), 1, -1 do if inbox[p][i][1] == name then return inbox[p][i][2], i end end return nil end
local function wipe() table.clear(inbox) table.clear(signals) end
local function pass(secs) now += secs Duels.tick() end

-- Гонка целиком. Что делает каждый: { stop = с какой секунды молчит, still = не рулит, cheat = свой кадр, cut = { с, по }: связь пропала и всё пришло разом,
-- freeze = { раз в сколько секунд, на сколько }: телефон замирает и потом нагоняет, как DuelView }
local function race(pa, pb, oa, ob)
	call(pa, "Duel.Ready") call(pb, "Duel.Ready") Duels.tick()
	local start = { [pa] = last(pa, "Duel.Start"), [pb] = last(pb, "Duel.Start") }
	now += Rules.LEAD_IN
	local lanes = {}
	for p, o in { [pa] = oa or {}, [pb] = ob or {} } do lanes[p] = { s = Rules.new(start[p].seed, start[p].world), reel = Tape.new(), o = o, bot = Racer.new(0.2, 0.01, Track.rng((o.like or ids[p]) + 40)), sent = 0, held = {}, nap = 0 } end
	local t = 0
	while t < Rules.TIME + Rules.GRACE + 1 do
		t += 1 / 60 now += 1 / 60
		for p, l in lanes do
			local s = l.s
			if not s.caught and not s.done and t < (l.o.stop or 1e9) then
				local input = if l.o.still then { steer = 0, jump = false, duck = false, nitro = false } else Racer.input(l.bot, s)
				if l.o.nitro == false then input.nitro = false end
				if l.o.cheat then l.o.cheat(input, s) end
				if l.o.freeze then
					-- Кадра нет, пока телефон висит. Потом один длинный, и остаток нагоняется.
					l.nap += 1 / 60
					local every, long = l.o.freeze[1], l.o.freeze[2]
					if t % every < long and t > every then continue end
					local real = l.nap l.nap = 0
					for _, piece in Rules.pieces(real, t - s.t) do
						if s.caught or s.done then break end
						local dt, eaten = Tape.write(l.reel, piece, piece, { steer = input.steer, jump = input.jump, duck = input.duck, nitro = input.nitro })
						Tape.ride(s, dt, eaten) input.steer, input.jump, input.duck, input.nitro = 0, false, false, false
					end
				else
					local dt, eaten = Tape.write(l.reel, 1 / 60, l.o.dt or 1 / 60, input)
					Tape.ride(s, dt, eaten)
				end
				if l.reel.age >= Rules.PIECE or s.caught or s.done then
					local part, piece = Tape.cut(l.reel, s) l.sent += 1
					local gap = l.o.cut
					if gap and t > gap[1] and t < gap[2] then table.insert(l.held, { part, piece }) else
						for _, old in l.held do tape(p, old[1], old[2]) end table.clear(l.held)
						tape(p, part, piece)
					end
				end
			end
		end
		if math.floor(t * 4) ~= math.floor((t - 1 / 60) * 4) then Duels.tick() end
		if last(pa, "Duel.End") or last(pb, "Duel.End") then break end
	end
	return last(pa, "Duel.End"), last(pb, "Duel.End"), lanes, t
end

-- Вызов
local r = call(a, "Duel.Ask", 2, 3) check("вызов ушёл", r.ok and r.data.wait == 15, r.code)
check("карточка пришла: кто и какой мир", last(b, "Duel.Invite") and last(b, "Duel.Invite").id == 1 and last(b, "Duel.Invite").world == 3)
r = call(c, "Duel.Can", 2) check("того, кого уже зовут, не позвать", r.code == "Asked", r.code)
r = call(b, "Duel.Answer", false, 1) check("отказ", r.ok and last(a, "Duel.Off").kind == "no")
r = call(a, "Duel.Can", 2) check("снова сразу не позвать", r.code == "Cooldown", r.code)
r = call(c, "Duel.Can", 2) check("другой позвать может", r.ok, r.code)
pass(61) r = call(a, "Duel.Can", 2) check("через минуту можно", r.ok, r.code)
call(a, "Duel.Ask", 2, 1) wipe() pass(14) check("ждём 15 секунд", last(a, "Duel.Off") == nil)
pass(1.1) check("ответа нет: оба знают", last(a, "Duel.Off").kind == "late" and last(b, "Duel.Off").kind == "gone")
r = call(b, "Duel.Answer", true, 1) check("поздно соглашаться", r.code == "Late", r.code)
pass(70) r = call(a, "Duel.Can", 2) check("второе молчание: ждать дольше", r.code == "Cooldown", r.code) pass(120)
db.Settings.duel_off = true r = call(a, "Duel.Can", 2) check("вызовы выключены", r.code == "DuelsOff", r.code) db.Settings.duel_off = nil
r = call(a, "Duel.Can", 1) check("себя не позвать", r.code == "Gone", r.code)
r = call(a, "Duel.Can", 99) check("ушедшего не позвать", r.code == "Gone", r.code)
r = call(b, "Run.Start") r = call(a, "Duel.Can", 2) check("он в заезде", r.code == "Racing", r.code)
r = call(b, "Duel.Ask", 1, 1) check("сам в заезде: никого не зову", r.code == "Busy", r.code)
now += 200 call(b, "Run.Finish", 1, buffer.create(8))
for _, row in { { Drill, "busy", "Training" }, { Pets, "hatching", "Hatching" } } do
	local real = row[1][row[2]] row[1][row[2]] = function(p) return p == b end
	r = call(a, "Duel.Can", 2) check("занят: " .. row[3], r.code == row[3], r.code)
	row[1][row[2]] = real
end
db.Intro = false r = call(a, "Duel.Can", 2) check("новичка в фильме не трогаем", r.code == "New", r.code) db.Intro = true
call(a, "Duel.Ask", 2, 1) wipe() call(a, "Run.Start") Duels.tick() check("позвал и уехал: карточка снята, вины нет", last(b, "Duel.Off").kind == "gone")
now += 200 call(a, "Run.Finish", 1, buffer.create(8))
r = call(a, "Duel.Can", 2) check("и ждать после этого не надо", r.ok, r.code)
call(a, "Duel.Ask", 2, 1) wipe() call(a, "Duel.Cancel") check("вызов отозван", last(b, "Duel.Off").kind == "gone" and call(b, "Duel.Answer", true, 1).code == "Late")

-- Забросать карточками нельзя
wipe() pass(2000) for _ = 1, 60 do call(a, "Duel.Ask", 2, 1) pass(2) call(a, "Duel.Cancel") pass(2) end
check("звать и отзывать: карточек единицы", count(b, "Duel.Invite") <= 5, count(b, "Duel.Invite"))
wipe() pass(2000) for _ = 1, 3 do r = call(a, "Duel.Ask", 2, 1) pass(4) end
check("повтор вызова: карточка одна, срок прежний", count(b, "Duel.Invite") == 1 and r.ok and r.data.wait < 8, r.ok and r.data.wait)
pass(4) check("повторы срок не продлили", last(a, "Duel.Off") and last(a, "Duel.Off").kind == "late")
pass(2000) wipe() for _ = 1, 3 do call(a, "Duel.Ask", 2, 1) pass(1) call(a, "Duel.Ask", 3, 1) pass(1) end
check("менять того, кого зовёшь, без конца нельзя", count(b, "Duel.Invite") <= 2 and count(c, "Duel.Invite") <= 3, `{count(b, "Duel.Invite")} {count(c, "Duel.Invite")}`)
call(a, "Duel.Cancel") pass(2000)
-- Встречный вызов
wipe() call(a, "Duel.Ask", 2, 2) r = call(b, "Duel.Can", 1) check("он зовёт меня: и я его могу", r.ok, r.code)
r = call(b, "Duel.Ask", 1, 1) check("позвали друг друга: едем", r.ok and last(a, "Duel.Start") ~= nil and last(b, "Duel.Start") ~= nil and last(a, "Duel.Start").world == 2, r.code)
call(a, "Duel.Leave") wipe()
-- Позвал того, кто сам зовёт третьего
pass(2000) call(a, "Duel.Ask", 2, 1) local d = newbie("Г", 4, 100) call(d, "Duel.Ask", 3, 1)
r = call(a, "Duel.Can", 4) check("зовёт третьего: занят", r.code == "Asked", r.code)
wipe() call(c, "Duel.Ask", 4, 1) check("встречный вызов снимает карточку у остальных", last(d, "Duel.Start") ~= nil and last(c, "Duel.Start") ~= nil) call(d, "Duel.Leave") wipe()
call(d, "Duel.Ask", 1, 1) r = call(d, "Duel.Cancel") wipe()
-- a всё ещё зовёт б, а б едет с в
pass(70) call(a, "Duel.Cancel") pass(2000) call(a, "Duel.Ask", 2, 1) wipe()
r = call(b, "Duel.Ask", 3, 1) check("меня зовут, а я зову другого: можно", r.ok, r.code)
r = call(c, "Duel.Answer", true, 1) check("тот, кто ждал ответа, узнал сразу", r.ok and last(a, "Duel.Off") and last(a, "Duel.Off").kind == "busy", r.code)
call(b, "Duel.Leave") wipe() pass(2000)

-- Гонка
wipe() call(a, "Duel.Ask", 2, 8) r = call(b, "Duel.Answer", true, 8)
local sa, sb = last(a, "Duel.Start"), last(b, "Duel.Start")
check("оба едут одну трассу", r.ok and sa and sb and sa.seed == sb.seed and sa.id == 2 and sb.id == 1, r.code)
check("мир только из открытых", sa.world == 3 and sa.his == 1 and sb.world == 1 and sb.his == 3, `{sa.world} {sb.world}`)
r = call(a, "Run.Start") check("обычный заезд посреди гонки не начать", r.code == "Busy", r.code)
r = call(b, "Run.FreeRevive") check("спасения в гонке нет", r.code == "Late", r.code)
check("покупка спасения в гонке не примется", (Runs.canRevive(b)) == false)
r = call(c, "Duel.Can", 2) check("гонщика не позвать", r.code == "Dueling", r.code)
local cash, best, runs, quests = { Cur.Get(a, "Coins"), Cur.Get(b, "Coins") }, { da.Best, db.Best }, da.Runs, #da.Quests.List
local ea, eb, lanes, took = race(a, b, {}, { nitro = false, still = false })
check("итог пришёл обоим", ea ~= nil and eb ~= nil)
check("метры те же, что у клиентов", ea.mine == math.floor(lanes[a].s.d) and ea.his == math.floor(lanes[b].s.d) and eb.mine == ea.his, `{ea.mine} и {ea.his} за {math.floor(took)} с`)
check("победил тот, кто дальше", (ea.result == "won") == (ea.mine > ea.his) and (eb.result == "won") == (eb.mine > eb.his), `{ea.result} {eb.result}`)
local w, l, wd = if ea.result == "won" then a else b, if ea.result == "won" then b else a, if ea.result == "won" then da else db
local prize = { [a] = { 5000, 1250 }, [b] = { 200, 50 } }
check("монеты победителю и четверть проигравшему", Cur.Get(w, "Coins") - cash[if w == a then 1 else 2] == prize[w][1] and Cur.Get(l, "Coins") - cash[if l == a then 1 else 2] == prize[l][2], `{ea.coins} {eb.coins}`)
check("кубок один, у победителя", wd.Wins == 1 and da.Wins + db.Wins == 1 and board.Wins[w] == 1 and board.Wins[l] == nil and w:GetAttribute("Wins") == 1)
check("рекорд, заезды, неделя и ворота не тронуты", da.Best == best[1] and db.Best == best[2] and da.Runs == runs and (board.Week == nil or board.Week[a] == nil) and da.World <= 3)
check("сторож молчит", next(signals) == nil, next(signals))
check("после гонки оба свободны", a:GetAttribute("Running") == false and not Runs.isRunning(a) and not Runs.isRunning(b))
local relayed = 0 for _, m in inbox[a] do if m[1] == "Duel.His" then relayed += 1 end end
check("лента соперника доходит до экрана", relayed == lanes[b].sent, `{relayed} из {lanes[b].sent}`)

-- Реванш
wipe() r = call(a, "Duel.Again", true) check("хочу реванш: соперник видит", r.ok and #inbox[b] == 1 and inbox[b][1][1] == "Duel.Rematch", r.code)
r = call(b, "Duel.Again", true) check("оба хотят: поехали", r.ok and last(a, "Duel.Start") ~= nil and last(a, "Duel.Start").world == 3)
-- Пойманный ждёт, победа за тем, кто дальше. Если второй к поимке уже проехал сколько надо, гонка кончается в миг поимки.
local took2 ea, eb, lanes, took2 = race(a, b, { still = true }, {})
check("не рулил: пойман, второй доехал", ea.caught and not eb.caught and ea.result == "lost" and eb.result == "won", `{ea.mine} и {ea.his}`)
check("исход решён: минуту не дотягиваем", took2 < 40 and (math.abs(ea.his - math.max(Rules.REAL, ea.mine + Rules.PASS)) < 40 or took2 - lanes[a].s.t < 0.5), `за {math.floor(took2)} с, {ea.mine} и {ea.his}`)
-- Третья за час ещё платная, четвёртая нет
wipe() call(a, "Duel.Again", true) call(b, "Duel.Again", true) ea, eb = race(a, b, { stop = 20 }, { stop = 30 })
check("оба замолчали: считается, сколько проехали", ea and ea.result == "lost" and eb.result == "won" and eb.paid, ea and `{ea.mine} {ea.his}`)
local wins = db.Wins
wipe() call(a, "Duel.Again", true) call(b, "Duel.Again", true) ea, eb = race(a, b, { stop = 20 }, { stop = 30 })
check("четвёртая за час без награды", eb.result == "won" and not eb.paid and eb.coins == 0 and not eb.cup and db.Wins == wins)
-- Он ещё смотрит пьедестал и лист итога: в эту минуту его никуда не увозят
wipe() check("лист итога открыт: не свободен, звать рано", not Duels.idle(b) and call(c, "Duel.Can", 2).code == "Dueling" and call(c, "Duel.Ask", 2, 1, true).code == "Dueling" and count(b, "Duel.Invite") == 0)
call(b, "Duel.Again", false) check("закрыл лист: снова свободен", Duels.idle(b) and not Duels.idle(a)) call(a, "Duel.Again", false)
-- Один зовёт в сани, второй его же на гонку: это не согласие ехать
call(c, "Duel.Ask", 2, 1, true) check("в сани позван", last(b, "Duel.Invite").ride == true) call(b, "Duel.Ask", 3, 1) check("ответил своим зовом на гонку: никто не уехал, зов теперь его", not Runs.isRunning(b) and not Runs.isRunning(c) and last(c, "Duel.Invite") and last(c, "Duel.Invite").ride == false and count(b, "Duel.Off", "gone") == 1)
call(b, "Duel.Cancel") pass(700)
wipe() r = call(c, "Duel.Ask", 2, 1) call(b, "Duel.Answer", true, 1) ea, eb = race(c, b, { stop = 5 }, { stop = 9 })
check("с другим соперником награда есть", eb.paid and eb.cup, eb and `{eb.result} {eb.mine} {eb.paid}`)
-- Ничья
wipe() call(c, "Duel.Again", true) call(b, "Duel.Again", true) ea, eb = race(c, b, { stop = 12, like = 1 }, { stop = 12, like = 1 }) -- like: оба едут одинаково
check("ничья: половина каждому, кубка нет", ea.result == "draw" and eb.result == "draw" and ea.coins == 100 and not ea.cup and not eb.cup, `{ea.mine} {ea.his} {ea.coins}`)
-- Стоят на линии
wipe() pass(4000) call(c, "Duel.Ask", 2, 1) call(b, "Duel.Answer", true, 1) ea, eb = race(c, b, { stop = 0 }, { stop = 0 })
check("двое на линии ничего не получают", not ea.paid and ea.coins == 0 and not ea.real)
-- Реванша не хочет
wipe() call(c, "Duel.Again", false) check("закрыл лист: реванша не будет", last(b, "Duel.Off").kind == "bye" and call(b, "Duel.Again", true).code == "Gone")
-- Выход
local function fresh() pass(700) wipe() call(c, "Duel.Ask", 2, 1) return call(b, "Duel.Answer", true, 1).ok end
check("новая гонка", fresh()) call(c, "Duel.Leave") check("вышел до старта: гонка отменена, наград нет", last(b, "Duel.Off").kind == "broken" and last(b, "Duel.End") == nil and not Runs.isRunning(b))
check("новая гонка", fresh()) pass(Rules.READY + 1) check("второй не загрузился: отмена", last(b, "Duel.Off").kind == "broken" and last(c, "Duel.Off").kind == "broken")
check("новая гонка", fresh()) race(c, b, { cheat = function(_, s) if s.t > 5 and s.t < 5.02 then call(c, "Duel.Leave") end end }, {})
eb = last(b, "Duel.End") check("вышел на ходу: победа второму", eb and eb.result == "won" and eb.left and last(c, "Duel.End") == nil, eb and eb.mine)
r = call(b, "Duel.Again", true) check("вышедшему реванш не предложить", r.code == "Gone", r.code)
-- Пойманный ушёл раньше порога: второй доезжает до награды
-- Трасса каждый раз новая, и ловят его в разное время: ждём поимки, а если она поздняя, берём другую трассу.
local gone = false
for try = 1, 12 do
	local alive = 0
	db.Duels = {} -- неудачная попытка тоже оплачена: без этого она съедает третью награду за час
	check("новая гонка", fresh()) race(c, b, { still = true, cheat = function(_, s) alive = s.t end }, { cheat = function(_, s) if not gone and s.t > alive + 0.5 and s.t < 17 then gone = true call(c, "Duel.Leave") end end })
	if gone and last(b, "Duel.End").mine >= Rules.REAL then break end -- второго на иной трассе тоже ловят раньше награды
	if try < 12 then gone = false end
end
check("пойманный успел уйти до порога", gone)
eb = last(b, "Duel.End") check("второй доехал и получил награду", eb and eb.result == "won" and eb.paid and eb.left and eb.mine >= Rules.REAL, eb and eb.mine)
-- Друг выходит через три секунды
check("новая гонка", fresh()) local had = db.Wins race(c, b, { cheat = function(_, s) if s.t > 5 and s.t < 5.02 then call(c, "Duel.Leave") end end }, {})
eb = last(b, "Duel.End") check("друг вышел сразу: победа без награды", eb.result == "won" and not eb.real and eb.coins == 0 and db.Wins == had, eb.mine)
-- Оба не рулят. На двух трассах из ста сани и сами проезжают 1700 м, и тогда гонка по правилам настоящая: берём другую.
for _ = 1, 5 do check("новая гонка", fresh()) ea, eb = race(c, b, { still = true }, { still = true }) if ea.mine < Rules.REAL then break end end
check("оба не рулят: без награды", ea.coins == 0 and eb.coins == 0 and not ea.real, `{ea.mine} {ea.his}`)
-- Прошлый соперник ждёт реванша, а я уехал с другим
check("новая гонка", fresh()) race(c, b, { stop = 5 }, { stop = 9 }) call(b, "Duel.Again", true) wipe() call(c, "Duel.Ask", 1, 1) call(a, "Duel.Answer", true, 1)
check("уехал с другим: ждавший реванша узнал сразу", last(b, "Duel.Off") and last(b, "Duel.Off").kind == "bye") call(c, "Duel.Leave")
-- Обрыв связи и замирания телефона. Гонка может решиться посреди последнего куска: его метры не в счёт.
for _, gap in { { 20, 32 }, { 20, 41 } } do
	check("новая гонка", fresh()) limit.lost = 0 ea, eb, lanes = race(c, b, { cut = gap }, {})
	check(`обрыв {gap[2] - gap[1]} с: всё засчитано`, limit.lost == 0 and math.floor(lanes[c].s.d) - ea.mine <= lanes[c].s.v * Rules.PIECE + 1, `{ea.mine} из {math.floor(lanes[c].s.d)}, отброшено {limit.lost}`)
end
for _, nap in { { 2, 0.5 }, { 7, 1.4 } } do
	check("новая гонка", fresh()) signals = {} ea, eb, lanes = race(c, b, { freeze = nap }, { stop = 30 })
	local s = lanes[c].s
	check(`замирания {nap[2]} с раз в {nap[1]} с: время гонки не теряется`, (s.caught or s.t > 59) and next(signals) == nil and ea.mine == math.floor(s.d), string.format("%.1f с, %d м, пойман %s %s", s.t, ea.mine, tostring(s.caught), tostring(next(signals))))
end
-- Чужие номера кусков
check("новая гонка", fresh()) call(c, "Duel.Ready") call(b, "Duel.Ready") Duels.tick() now += Rules.LEAD_IN + 1 wipe()
do local s, reel = Rules.new(1, 1), Tape.new() local dt, input = Tape.write(reel, 1 / 60, 1 / 60, { steer = 0, jump = false, nitro = false }) Tape.ride(s, dt, input) local _, piece = Tape.cut(reel, s)
	for i = 1, 200 do calls["Duel.Tape"].handler(c, 90000 + i, piece) end calls["Duel.Tape"].handler(c, 1, piece) calls["Duel.Tape"].handler(c, 1, piece)
	check("далёкие номера и повторы сопернику не идут", count(b, "Duel.His") == 1, count(b, "Duel.His")) end
call(c, "Duel.Leave")
-- Перезаход остывания не снимает
check("новая гонка", fresh()) call(c, "Duel.Leave") pass(2000) call(c, "Duel.Ask", 2, 1) call(b, "Duel.Answer", false, 1) r = call(c, "Duel.Can", 2) check("отказ помнится по номеру игрока", r.code == "Cooldown", r.code)
-- Подделки
for name, o in { fast = { dt = 1 / 20 }, revive = { cheat = function(i) i.revive = true end } } do
	check("новая гонка", fresh()) ea, eb = race(c, b, o, { stop = 25 })
	check("подделка " .. name .. " видна сторожу", signals[name] ~= nil and eb ~= nil, ea and `{ea.mine} {ea.his} {next(signals)}`)
end
check("новая гонка", fresh()) call(c, "Duel.Ready") call(b, "Duel.Ready") Duels.tick() wipe()
local early = Rules.new(5, 1) local reel = Tape.new() local dt, input = Tape.write(reel, 1 / 60, 1 / 60, { steer = 0, jump = false, nitro = false }) Tape.ride(early, dt, input)
calls["Duel.Tape"].handler(c, Tape.cut(reel, early)) check("лента до старта не принимается", last(b, "Duel.His") == nil) call(c, "Duel.Leave")
r = call(a, "Duel.Ask", 0 / 0, 1) check("номер игрока только числом", r.code == "BadArg1", r.code)
r = call(a, "Duel.Ask", 2, 9) check("девятого мира нет", r.code == "BadArg2", r.code)
-- Сохранение
check("честное сохранение проверку проходит", #Save.check(people[b].Data) == 0)
db.Wins, db.Duels = -5, { x = "мусор", ["1"] = { 1, "два", 0 / 0 } } Save.check(people[b].Data)
check("испорченное чинится", db.Wins == 0 and db.Duels.x == nil and #db.Duels["1"] == 1)
db.Duels = nil Save.check(people[b].Data) check("старое сохранение получает раздел", type(db.Duels) == "table")
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
