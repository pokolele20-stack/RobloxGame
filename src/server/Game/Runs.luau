--!strict
-- Заезд: сервер выдаёт зерно трассы, проигрывает присланную ленту (Tape) и сам считает итог. Чисел об успехах клиент не присылает.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ask = require(Shared.Ask)
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local Track = require(Shared.Track)
local Eggs = require(Shared.Eggs)
local PetData = require(Shared.PetData)
local Weather = require(Shared.Weather)
local Zones = require(Shared.Zones)
local Sim = require(Shared.Sim)
local Lesson = require(Shared.Lesson)
local Tape = require(Shared.Tape)
local Snow = require(Shared.Snow)
local Pair = require(Shared.Pair)
local Egg3 = require(Shared.Egg3)
local Foe = require(Shared.Foe)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Inventory = require(LF.Inventory)
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local Leaderboard = require(LF.Leaderboard)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.DailyQuests)
local First = require(script.Parent.First)
local Stats = require(script.Parent.Stats)
local Fallen = require(script.Parent.Fallen)
local Watch = require(script.Parent.Watch)

local T = Net.T
local Runs = {
	now = os.clock, -- проверки подставляют свои часы
	-- Подозрительное в ленте: (игрок, вид, подробность), каждый вид не чаще раза за заезд. Очки за них считает сторож (Watch).
	-- revive: спасение, которого сервер не выдавал, bad: кадр невозможной длины или с чужой меткой, fast: лента обогнала часы,
	-- rate: кадров больше, чем бывает, gift: подарок урока не положен, help: помощь пассажира, которой не было, drift: у клиента другой заезд, late: лента сильно отстала от часов.
	Suspect = Signal.new(),
	host = {} :: { [Player]: Player }, -- в чьих санях едет пассажир (Pairs) или третий (Tows)
	held = {} :: { [Player]: boolean }, -- кто едет гонку вдвоём (Duels) или пассажиром (Pairs): обычный заезд и тренировка ждут
	Closed = Signal.new(), -- заезд кончился, чем бы ни кончился: (игрок, заезд)
	Called = Signal.new(), -- Большой Бо идёт на помощь: (игрок)
}

type Run = {
	seed: number, started: number, stats: Balance.RunStats, intro: boolean, event: number, freeUsed: boolean, revives: number, window: number,
	sim: Sim.State, gift: boolean, -- заезд на сервере; положена ли ещё полная шкала из урока рывка
	next: number, later: { [number]: buffer }, -- какой кусок ленты ждём и те, что пришли раньше него
	time: number, steps: number, heard: number, halted: boolean, ending: boolean, told: { [string]: boolean }, -- время ленты, запас шагов, когда пришёл кусок, лента остановлена, ждём последние куски, о чём уже сообщено
	help: { number }, aid: number, -- сколько попаданий пассажира ещё не сыграно, по видам, и на сколько всего они отбросят хранителя
	marks: { Snow.Mark }, mark: number, dug: { Snow.Mark }, -- ноги у дороги (Fallen): какие есть, какая следующая, какие откопаны
	swap: number, -- сколько меток смены мест (Sim.Input.swap) можно вписать в ленту
	away: Player?, good: number, own: Count, base: Count, -- кто рулит вместо хозяина и сколько кадров его последнего куска годится; что хозяин набрал сам до последней смены и сколько было в этот миг
	road: { id: number, what: number }?, -- дорога с вопросом, которую проехали последней: развилка и что на ней выпало
	crate: boolean?, -- первый свой заезд новичка: ящик привозит всегда
	loan: ((Sim.State) -> ())?, -- сани чужие, их хозяин вышел раньше: за дорогу платит Pairs
	asked: boolean, called: { [number]: number }, -- открывал ли игрок покупку зова; какой по счёту зов был бесплатным и каким до него был день бесплатного
}
-- Мастерство и дорога того, кто рулит. far: самое дальнее место, где рулил хозяин.
type Count = { near: number, smash: number, coins: number, combo: number, trip: number, far: number }
local active: { [Player]: Run } = {}
local MAX_RUN = 900
local FRIEND = -2 -- метка в called: спас друг
local AHEAD = 1 -- на столько секунд лента может обогнать часы сервера. Честная всегда позади: она начинается после выхода хранителя
-- Сцены из RunView, в которых лента стоит, а часы идут: выход хранителя, поимка, замедление на границе мира. Кто их пропускает, делает больше заездов в час.
-- Сделал сцену короче, уменьши и здесь, иначе честные ленты остановятся. Сверяет tools/test/ride.luau.
Runs.SCENES = { out = 2.35, catch = 2.1, border = 0.8 }
local OUT, CATCH, BORDER = Runs.SCENES.out, Runs.SCENES.catch, Runs.SCENES.border
local FLIGHT = 3 -- смена мест: весь полёт с горки уходит в ленту сразу, на обрыве
local LATE = 60 -- на столько секунд честная лента отстаёт, только если игру свернули
local STEPS, SPARE = 1000, 10000 -- шагов физики в секунду (хватает и экрану без ограничения кадров) и сколько их копится, пока сеть молчит
local HOLD = 40 -- сколько кусков ждут пропавший и сколько их может прийти разом после обрыва связи
local LOST = 2 -- сколько секунд ждать пропавшие в конце
local BOX = 600 -- проехал столько: ящик на вещи для двора, один за трассу
local SHORT = 100 -- короче этого заезда не было: сани ещё не разогнались
local random = Random.new()
-- Зверь, который ушёл в последнем заезде: на него действует «Лассо».
local escaped: { [Player]: string } = {}
local rest: { [Player]: number } = {} -- раньше этого времени следующий заезд не начинается: сцены прошлого ещё идут
local paid: { [Player]: { [string]: boolean } } = {} -- чьи ноги уже откопал: трасса та же пять минут, а монеты за них один раз
local shift = 0

-- Занят ли игрок заездом. Заезд, который хранитель давно бы закончил, ничего больше не держит.
-- 20 секунд запаса: выход хранителя, поимка и окно спасения. Ещё столько же на каждую сцену с Большим Бо.
function Runs.isRunning(player: Player): boolean
	local run = active[player]
	if Runs.held[player] then
		return true
	end
	if not run then
		return false
	end
	local _, last = Balance.maxDistance(run.stats, MAX_RUN, run.revives, run.sim.from, run.aid)
	return Runs.now() - run.started < last + 20 * (1 + run.revives)
end
-- Едет ли на самом деле: лента идёт, и тренировка вчетверо быстрее. Минута тишины это поимка, окно покупки спасения или свёрнутая игра.
-- Молчать можно не дольше, чем уже проехал: старт раз в минуту без езды тренировал бы как погоня.
function Runs.isRiding(player: Player): boolean
	local run = active[player]
	return run ~= nil and (if run.intro then Runs.isRunning(player) else Runs.now() - run.heard < math.min(60, 5 + run.time))
end

-- Где на трассе едет игрок. nil: в лагере, пойман, у закрытых ворот или в первой погоне.
function Runs.where(player: Player): number?
	local run = active[player]
	return if run and not run.intro and not run.ending and not run.halted and not run.sim.caught and not run.sim.done and not run.sim.quit and Runs.isRunning(player) then run.sim.d else nil
end

-- Заезд закрыт: игрок в лагере.
local function close(player: Player)
	local run = active[player]
	active[player], P.trail[player] = nil, nil
	player:SetAttribute("Running", false)
	if run then
		if run.sim.quit then -- по этому счёту и он, и друг в санях знают, как он спрыгнет в следующий раз (RunView)
			player:SetAttribute("Bails", ((player:GetAttribute("Bails") :: number?) or 0) + 1)
		end
		Runs.Closed:Fire(player, run)
	end
end

local function allowRevive(player: Player, run: Run, was: number?)
	run.revives += 1
	if was then
		run.called[run.revives] = was
	end
	Push("Run.Revive"):Fire(player)
	Runs.Called:Fire(player)
end
function Runs.sim(player: Player): Sim.State?
	local run = active[player]
	return if run then run.sim else nil
end
-- Пассажир прыгнул на хранителя: каюр едет дальше без Бо. Возвращает, было ли от кого спасать.
function Runs.save(player: Player): boolean
	local run = active[player]
	if not run or run.halted or run.ending or not run.sim.caught then
		return false
	end
	run.revives += 1
	run.called[run.revives] = FRIEND
	return true
end
-- Зов оплачен, а спасать уже некого: он остаётся за игроком до следующей поимки.
local function keepCall(player: Player, data: P.Data)
	data.Calls += 1
	P.changed(player)
	Push("Run.Revive"):Fire(player, true)
end
-- Платный зов. Покупка доходит не сразу: игрок мог сдаться и даже уехать в новый заезд, где его ещё не поймали.
function Runs.grantRevive(player: Player): boolean
	local data = P.get(player)
	local run = active[player]
	if not data then
		return false
	end
	if run and run.asked then
		run.asked = false
		allowRevive(player, run)
	else
		keepCall(player, data)
	end
	return true
end
function Runs.canRevive(player: Player): (boolean, string?)
	local run = active[player]
	if not run or run.intro or run.ending then
		return false, "Late"
	end
	run.asked = true
	return true, nil
end

function Runs.grantLasso(player: Player): boolean
	local data = P.get(player)
	local species = escaped[player]
	if not data or not species then
		return false
	end
	escaped[player] = nil
	local _, isNew = Pets.give(player, data, species, "normal")
	P.changed(player)
	Push("Hatched"):Fire(player, { s = species, m = "normal", new = isNew, wild = true })
	return true
end
function Runs.canLasso(player: Player): (boolean, string?)
	return escaped[player] ~= nil, "Late"
end

-- Номер окна трассы. shift сдвигает её раньше срока (покупка «Сменить трассу»).
local function turn()
	local window = math.floor(os.time() / Balance.WINDOW) * 10 + shift
	Workspace:SetAttribute("Window", window)
	Workspace:SetAttribute("WindowEnds", (math.floor(os.time() / Balance.WINDOW) + 1) * Balance.WINDOW)
	Workspace:SetAttribute("TrackSeed", window * 7 + 13)
end
function Runs.reroll(name: string): boolean
	shift = (shift + 1) % 10
	turn()
	Push("Announce"):FireAll({ kind = "track", name = name })
	return true
end

-- Свежий счёт хозяина. Рулил друг: его впритирку, серии и метры хозяину не идут, иначе заданий и рекорда добивался бы кто-то другой.
local function zero(from: number): Count
	return { near = 0, smash = 0, coins = 0, combo = 0, trip = 0, far = from }
end
local function count(run: Run)
	local s, own, was = run.sim, run.own, run.base
	local now = { near = s.nearCount, smash = s.smashCount, coins = s.coinCount, combo = s.topCombo, trip = s.d - s.from, far = s.d }
	if not run.away then
		for _, key in { "near", "smash", "coins", "trip" } do
			(own :: any)[key] += (now :: any)[key] - (was :: any)[key]
		end
		own.combo = if now.combo > was.combo then now.combo else own.combo
		own.far = s.d
	end
	run.base = now
end
-- Дорога с вопросом: что на ней, решается здесь, когда сани на неё уже свернули, и сразу уходит тому, кто рулит.
-- В ленту исход можно вписать один раз и только этот. Скрыл ответ: Sim сам поставит неприятность, хуже неё ничего нет.
local function reveal(player: Player, run: Run)
	local a = run.sim.ask
	if not a or a.what or run.road and run.road.id == a.id then
		return
	end
	local what = Ask.roll(random:NextNumber())
	run.road = { id = a.id, what = what }
	for i = 1, 3 do
		run.help[Ask.MARK + i] = if i == what then 1 else 0
	end
	Push("Run.Ask"):Fire(run.away or player, a.id, what)
end
-- Руль сменился, пока ответ был в пути: новому каюру он тоже нужен.
local function retell(player: Player, run: Run)
	local a, road = run.sim.ask, run.road
	if a and road and not a.what and road.id == a.id then
		Push("Run.Ask"):Fire(run.away or player, road.id, road.what)
	end
end

-- Руль перешёл к другу (other) или вернулся к хозяину.
function Runs.turn(player: Player, other: Player?)
	local run = active[player]
	if run then
		count(run)
		run.away = other
		retell(player, run)
	end
end
-- Разрешает вписать в ленту одну метку смены мест. fresh: писать будет другой, с куска, который отдаёт функция.
function Runs.swap(player: Player, fresh: boolean?): number
	local run = active[player]
	if not run then
		return 1
	end
	run.swap = 1
	if fresh then
		table.clear(run.later)
	end
	return run.next
end
-- Хозяин вышел, а друг едет на его санях дальше: у друга своя копия заезда, итог хозяина на этом месте. Возвращает, с какого куска друг пишет ленту.
function Runs.lend(host: Player, run: Run?, guest: Player, loan: (Sim.State) -> ()): number?
	run = run or active[host]
	if not run or run.halted or run.sim.done or run.sim.quit then
		return nil
	end
	local new = table.clone(run)
	new.sim, new.loan, new.away, new.gift, new.freeUsed, new.asked, new.marks, new.mark, new.dug, new.told = Sim.copy(run.sim), loan, nil, false, false, false, {}, 1, {}, {}
	new.help, new.later, new.called, new.revives = table.clone(run.help), {}, {}, run.revives
	-- Спасение выдано, но в ленту ещё не вписано: впишет друг. Зов не его, возвращать ему нечего.
	for i = run.sim.revives + 1, run.revives do
		new.called[i] = FRIEND
	end
	new.swap = 1
	run.halted = true
	Runs.held[guest], Runs.host[guest] = nil, nil
	active[guest], P.trail[guest] = new, run.window
	guest:SetAttribute("Running", true)
	retell(guest, new)
	return new.next
end

local function suspect(player: Player, run: Run, kind: string, detail: string)
	if not run.told[kind] then
		run.told[kind] = true
		Runs.Suspect:Fire(run.away or player, kind, detail) -- в ответе тот, кто рулит
	end
end

-- Проигрывает кусок. Чего настоящая игра не пишет, то останавливает ленту: засчитано всё, что было до этого места.
local function play(player: Player, run: Run, b: buffer)
	local s, now = run.sim, Runs.now()
	local hands = s.hands
	run.steps = math.min(SPARE, run.steps + (now - run.heard) * STEPS)
	run.heard = now
	run.good = Tape.frames(b)
	local function halt(i: number, kind: string, detail: string)
		run.halted, run.good = true, i
		suspect(player, run, kind, detail)
	end
	for i = 0, Tape.frames(b) - 1 do
		local dt, input = Tape.read(b, i)
		if not dt then
			return halt(i, "bad", `кадр {i}`)
		end
		run.time += dt
		if run.time + OUT + s.revives * CATCH > now - run.started + AHEAD + (if s.swap then FLIGHT else 0) then
			run.time -= dt
			return halt(i, "fast", `{math.floor(run.time)} с ленты за {math.floor(now - run.started)} с`)
		end
		if input.revive and s.revives >= run.revives then
			input.revive = false
			suspect(player, run, "revive", `выдано {run.revives}`)
		end
		if input.help then
			local left = run.help[input.help]
			run.help[input.help] = math.max(0, left - 1)
			if left < 1 then
				input.help = nil
				suspect(player, run, "help", "никто не кидал")
			end
		end
		if input.swap then
			if run.swap < 1 then
				input.swap = nil
				suspect(player, run, "help", "местами не менялись")
			end
			run.swap = 0
		end
		if input.gift then
			local data = P.get(player)
			input.gift = run.gift and data ~= nil
			run.gift = false
			if input.gift and data then
				data.Settings.l_mush, data.Settings.gift = true, true -- урок засчитан. Метку урока игрок может снять запросом, gift ставит только сервер
				P.changed(player)
			else
				suspect(player, run, "gift", "урок уже был")
			end
		end
		run.steps -= Tape.ride(s, dt, input)
		reveal(player, run)
		run.mark = Snow.pass(run.marks, run.mark, s.d, s.x, function(mark)
			table.insert(run.dug, mark)
		end)
		if run.steps < 0 then
			return halt(i + 1, "rate", `кадров в куске {Tape.frames(b)}`)
		end
		if s.hands ~= hands then -- дальше ленту пишет другой
			break
		end
	end
	-- Готовую ленту можно подобрать перебором и сдать потом. Свёрнутая игра выглядит так же, поэтому это только строка в журнал.
	if s.revives == 0 and not s.caught and not s.done and not s.quit and now - run.started - run.time > LATE then
		suspect(player, run, "late", `{math.floor(run.time)} с ленты за {math.floor(now - run.started)} с`)
	end
	local d, x = Tape.place(b)
	-- После закрытых ворот и без каюра сани у клиента ещё докатываются, это уже не заезд.
	if next(run.told) == nil and not s.done and not s.quit and not (math.abs(d - s.d) < 1 and math.abs(x - s.x) < 1) then
		suspect(player, run, "drift", `у клиента {d} и {x}, у сервера {s.d} и {s.x}`)
	end
end

-- Кусок ленты. Повторы и далёкие номера отброшены, пришедший раньше времени ждёт своей очереди. Возвращает, принят ли кусок.
local function take(player: Player, run: Run, part: number, b: buffer): boolean
	if run.halted or part < run.next or part > run.next + HOLD or run.later[part] then
		return false
	end
	run.later[part] = b
	while run.later[run.next] and not run.halted do
		local now = run.later[run.next]
		run.later[run.next] = nil
		run.next += 1
		play(player, run, now)
	end
	return true
end

-- Гонка вдвоём ведёт свои ленты этой же проверкой. Спасений и подарка урока там нет.
Runs.take = take
function Runs.lane(sim: Sim.State): Run
	return {
		seed = sim.seed, started = 0, stats = sim.stats, intro = false, event = 0, freeUsed = true, revives = 0, window = 0, asked = false, called = {},
		sim = sim, gift = false, next = 1, later = {}, time = 0, steps = STEPS, heard = Runs.now(), halted = false, ending = false, told = {}, marks = {}, mark = 1, dug = {}, help = table.create(Sim.TRIP, 0), aid = 0, swap = 0, away = nil, good = 0, own = zero(0), base = zero(0), road = nil, loan = nil,
	}
end

-- Пассажир попал: 1 в хранителя, 2 ему в морду, 3 в дикого зверя, 4: прыгнул на хранителя сам, 5 и 6: поймал или упустил горячее яйцо, 7 и 8: отбил глыбу, 9: его в санях больше нет. Каюр впишет это в свою ленту. Возвращает, засчитано ли.
function Runs.help(player: Player, kind: number): boolean
	local run = active[player]
	if not run or run.halted or run.ending or run.sim.caught and kind ~= Foe.ALONE and kind ~= Egg3.DROP or run.sim.done or run.sim.quit then
		return false
	end
	run.help[kind] += 1
	-- Три мишени подряд сбивают хранителя с шага, а на его броске валят с ног: для предела расстояния эти прибавки разложены на все три.
	run.aid += (Sim.AID[kind] or 0) + (if kind == 2 then Sim.STAGGER / Sim.DAZE + Foe.WIN / Foe.MARKS else 0)
	return true
end
-- Оба загрузились: часы заезда идут отсюда.
function Runs.go(player: Player)
	local run = active[player]
	if run then
		run.started, run.heard = Runs.now(), Runs.now()
	end
end
-- Кусок ленты заезда вдвоём. Возвращает, пошёл ли он в счёт. Чужой за рулём прислал негодное: в счёт идёт начало куска, лента не остановлена, а руль у него пора забрать (второе значение).
function Runs.feed(player: Player, part: number, b: buffer): (buffer?, boolean)
	local run = active[player]
	if not run or run.intro or not take(player, run, part, b) then
		return nil, false
	elseif run.halted and run.away then
		run.halted, run.steps = false, STEPS
		return Tape.clip(b, run.good), true
	end
	return if run.halted then nil else b, false
end

-- Откопал чьи-то ноги: монеты себе, а если их хозяин на этом сервере, то и ему.
local function digs(player: Player, run: Run): number
	local sum = 0
	local mine = paid[player] or {}
	paid[player] = mine
	for _, mark in run.dug do
		local coins = Snow.DUG * Zones.list[Zones.indexAt(mark.d)].coin
		mine[`{run.seed}:{mark.d}`] = true
		sum += coins
		local owner = if mark.u ~= player.UserId then Players:GetPlayerByUserId(mark.u) else nil
		if owner and P.get(owner) then
			local _, got = Currency.Earn(owner, "Coins", coins, "dug")
			Push("Snow.Dug"):Fire(owner, { by = player.DisplayName, coins = got })
		end
	end
	return sum
end

-- Итог заезда по серверной копии. Внутри нет ожиданий, поэтому один заезд нельзя закрыть дважды.
local function settle(player: Player, run: Run): Net.Result
	close(player)
	local data = P.get(player)
	local s = run.sim
	local distance = math.floor(math.min(s.d, (Balance.maxDistance(run.stats, math.min(MAX_RUN, Runs.now() - run.started), run.revives, s.from, run.aid))))
	local trip = distance - math.floor(s.from) -- сколько проехано: рекорд считается от начала трассы, остальное от старта
	if not data then
		return Net.fail("NoRun")
	end
	-- Показанный урок засчитан и в самом коротком заезде: иначе прощённый удар можно было бы получать снова и снова.
	for id, n in if run.loan then {} else s.learned do -- взаймы ехал друг: уроки не его
		data.Learned[id] = n
		P.changed(player)
	end
	-- Друг прыгал сам, возвращать нечего.
	-- Зов возвращается, если в ленте его нет (игрок сдался или вышел, пока Бо был в пути) или закрытые ворота съели больше половины его времени.
	local wasted = s.done and s.revives > 0 and s.held > Balance.HELD / 2
	for i = s.revives + (if wasted then 0 else 1), run.revives do
		if run.called[i] == FRIEND then
			continue
		elseif run.called[i] then
			data.FreeRevive = run.called[i]
			P.changed(player)
		else
			keepCall(player, data)
		end
	end
	if run.loan then
		run.loan(s) -- не свои сани: ни рекорда, ни яиц, ни заданий
		return Net.fail("Loan")
	end
	-- Новичка поймали в самом начале: заезд всё равно засчитан, ящик его.
	if trip < SHORT and not (run.crate and (s.caught or trip >= 20)) then
		return Net.fail("NoRun")
	end
	rest[player] = run.started + run.time + OUT + (s.zone - s.home) * BORDER + (s.revives + 1) * CATCH
	-- Погода та, при которой выехали: иначе финиш выгодно придержать до золотого дождя, а честный, выехав под дождём, теряет половину.
	local sky = Weather.of(run.window)

	-- Яйца: в корзину идут лучшие, счастливое впереди всех. lucky: прибавка к номеру мира, только чтобы их различить и поставить первыми.
	local found: { number } = {}
	local lucky = #Zones.list
	for _, id in s.eggs do
		table.insert(found, Zones.indexAt((math.floor(id / 1000) + 0.5) * Track.CHUNK) + (if Ask.lucky(id) then lucky else 0))
	end
	table.sort(found, function(a: number, b: number)
		return a > b
	end)
	local kept = {}
	for i = 1, math.min(#found, run.stats.basket) do
		local egg = if found[i] > lucky then Eggs.lucky(found[i] - lucky) else Eggs.forZone(found[i])
		if Inventory.Add(player, egg, 1) then
			table.insert(kept, egg)
		end
	end
	local lost = #found - #kept
	-- Дикие звери: каждый один раз за окно трассы.
	if data.Wild.Window < run.window then -- меньше бывает на сервере, где трассу не меняли: это те же пять минут
		data.Wild = { Window = run.window, Got = {} }
	end
	local wild = Track.wild(run.seed)
	local caught = {}
	for _, zone in s.got do
		if not table.find(data.Wild.Got, zone) then
			table.insert(data.Wild.Got, zone)
			local species = wild[zone].pet
			local mutation = Eggs.mutation(random:NextNumber(), math.max(P.luck(player, data, sky), sky.mutation))
			local tier = Eggs.tier(random:NextNumber(), P.luck(player, data, sky))
			local _, isNew = Pets.give(player, data, species, mutation, nil, tier)
			table.insert(caught, { s = species, m = mutation, g = tier, new = isNew })
			Quests.report(player, "wild", 1)
			if PetData.pets[species].rarity >= 4 or PetData.loud(tier) then
				Push("Announce"):FireAll({ kind = "tame", name = player.DisplayName, s = species, m = mutation, g = tier })
			end
		end
	end
	escaped[player] = if s.lost then wild[s.lost].pet else nil :: any
	-- Событие йети: проехал 800 во время события — яйцо йети, один раз за событие.
	if run.event > 0 and trip >= Balance.YETI_RIDE and data.YetiEvent ~= run.event then
		data.YetiEvent = run.event
		local egg = Eggs.fit("egg_yeti", Zones.indexAt(data.Best))
		Inventory.Add(player, egg, 1)
		Inventory.Add(player, "tuft", 1, { force = true })
		table.insert(kept, egg)
		Quests.report(player, "event", 1)
	end

	local first = run.crate == true and First.crate(data)
	local far = trip >= BOX and data.Yard.Track < run.window
	local box = first or far
	if first then
		First.brought(data)
	end
	if far then
		data.Yard.Track = run.window
	end
	if box then
		data.Yard.Box += 1
	end

	if s.caught then
		Fallen.add(player.DisplayName, player.UserId, distance, s.x)
	end
	local _, earned = Currency.Earn(player, "Coins", (Sim.road(s, distance) + s.coins * (1 + run.stats.coins) + digs(player, run)) * sky.coins / P.weather().coins, "run")
	count(run)
	local own = run.own
	local mine = math.min(distance, math.floor(own.far)) -- рекорд: докуда рулил сам
	local best = mine > data.Best
	data.Best = math.max(data.Best, mine)
	data.Runs += 1
	Stats.ride(player, trip, s.home)
	Leaderboard.Add(player, "Week", math.min(trip, math.floor(own.trip)))
	if s.caught or s.done then -- настоящий заезд кончается только поимкой или закрытыми воротами: сто метров и прыжок с саней дела не закрывают
		Quests.report(player, "run", 1)
	end
	Quests.report(player, "distance", math.min(trip, math.floor(own.trip)))
	Quests.report(player, "pickup", own.coins)
	Quests.report(player, "near", own.near)
	Quests.report(player, "smash", own.smash)
	Quests.report(player, "combo", own.combo)
	Pets.fillNests(player)
	return Net.ok({ coins = earned, eggs = kept, lost = lost, distance = distance, trip = trip, best = best, gate = if s.done then s.zone + 1 else nil, wild = caught, lost_pet = escaped[player], box = if box then 1 else nil })
end

-- Заезд оборвался: игрок вышел или начал новый. Засчитано всё, что сервер успел проиграть; первая погоня просто начнётся заново.
function Runs.leave(player: Player)
	local run = active[player]
	if run and not run.intro then
		settle(player, run)
	end
	active[player], P.trail[player] = nil, nil
end

-- pal: друг на задке саней. home: из какого мира. Куда игрок ещё не доезжал или не хватает «Скорости», то заменяется самым дальним из доступных.
local function start(player: Player, home: number?, pal: Player?): Net.Result
	if Runs.held[player] then
		return Net.fail("Busy")
	end
	Runs.leave(player)
	local data = P.get(player)
	if not data then
		return Net.fail("NotReady")
	end
	local intro = not data.Intro
	local stats = P.runStats(player, data)
	if pal then
		stats.coins += Pair.BONUS
	end
	local event = (Workspace:GetAttribute("YetiEvent") :: number?) or 0
	home = if intro then 1 elseif home then math.min(home, Zones.from(data.Speed, data.Best)) else Zones.launch(data.Speed, data.Best)
	local open = P.world(data)
	local seed = if intro then 1 else Workspace:GetAttribute("TrackSeed") :: number
	local done = if data.Wild.Window >= P.window() then data.Wild.Got else {}
	-- Погоня из фильма засчитана первым заездом. В следующем великаны ещё спят, со второго настоящего просыпаются.
	local calm = data.Runs < 2
	local learn = Lesson.left(data.Learned, data.Settings)
	local marks, mine = {}, paid[player] or {}
	for _, mark in if intro then {} else Fallen.marks(seed) do
		if mark.d > Balance.startAt(home :: number) + 60 and not mine[`{seed}:{mark.d}`] then
			table.insert(marks, mark)
		end
	end
	active[player] = {
		seed = seed, started = math.max(Runs.now(), rest[player] or 0), stats = stats, intro = intro,
		event = if event > os.time() then event else 0, freeUsed = false, revives = 0, window = P.window(), asked = false, called = {},
		sim = Sim.new(seed, stats, intro, done, home, open, calm, learn), gift = not (data.Settings.l_mush or data.Settings.gift),
		next = 1, later = {}, time = 0, steps = STEPS, heard = Runs.now(), halted = false, ending = false, told = {}, marks = marks, mark = 1, dug = {}, help = table.create(Sim.TRIP, 0), aid = 0,
		swap = 0, away = nil, good = 0, own = zero(Balance.startAt(home :: number)), base = zero(0), road = nil, loan = nil, crate = First.crate(data),
	}
	if pal and not intro then
		Foe.begin(active[player].sim)
	end
	P.trail[player] = P.window()
	P.Away:Fire(player)
	player:SetAttribute("Running", true)
	return Net.ok({ seed = seed, stats = stats, intro = intro, done = done, home = home, open = open, calm = calm, learn = learn, marks = marks, crate = active[player].crate })
end

Runs.start = start

-- Конец заезда: последний кусок ленты и его номер.
local function finish(player: Player, part: number, b: buffer): Net.Result
	local run = active[player]
	local data = P.get(player)
	if not run or not data then
		return Net.fail("NoRun")
	end
	if run.intro then
		-- Первая погоня: награда постоянная, результат не проверяется.
		close(player)
		data.Intro = true
		data.Early = if data.Early == 0 then -1 else data.Early -- подарок первым двумстам новичкам (Welcome)
		data.Runs += 1
		Currency.Add(player, "Coins", 100, "intro")
		Inventory.Add(player, "egg_snow", 1)
		Pets.fillNests(player)
		return Net.ok({ intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false })
	end
	run.ending = true
	if not run.away then -- за рулём друг: всё, что он написал, уже здесь
		take(player, run, part, b)
	end
	local wait = os.clock() + LOST
	while run.next <= part and not run.halted and not run.away and os.clock() < wait do
		task.wait()
	end
	-- Пока ждали, заезд мог закрыться выходом или новым стартом.
	return if active[player] == run then settle(player, run) else Net.fail("NoRun")
end

function Runs.Init()
	Runs.Suspect:Connect(Watch.report)
	Push("Run.Revive")
	Push("Run.Ask")
	turn()
	task.spawn(function()
		while true do
			task.wait(1)
			if os.time() >= (Workspace:GetAttribute("WindowEnds") :: number) then
				shift = 0
				turn()
				-- Погода меняет множители у всех сразу.
				for _, player in Players:GetPlayers() do
					P.changed(player)
				end
			end
		end
	end)
	Net.Handle("Run.Start", { rate = { burst = 3, perSecond = 0.5 }, args = { T.optional(T.integer(1, #Zones.list)) }, handler = function(player: Player, home: number?)
		return start(player, home)
	end })
	-- Лента идёт кусками раз в секунду.
	Net.Listen("Run.Tape", {
		rate = { burst = HOLD, perSecond = 3 },
		args = { T.integer(1, 1e5), Tape.valid },
		handler = function(player: Player, part: number, b: buffer)
			local run = active[player]
			if run and not run.intro and not run.away then
				take(player, run, part, b)
			end
		end,
	})
	Net.Handle("Run.Finish", {
		rate = { burst = 3, perSecond = 0.5 },
		args = { T.integer(1, 1e5), Tape.valid },
		handler = finish,
	})
	-- Бесплатный зов: раз в сутки, у VIP и пока он не продаётся раз за заезд. Затем оплаченные раньше и не пригодившиеся.
	Net.Handle("Run.FreeRevive", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			local run = active[player]
			if not data or not run or run.intro or run.ending then
				return Net.fail("Late")
			end
			local day = math.floor(os.time() / 86400)
			local was = data.FreeRevive
			local always = Shop.OwnsPass(player, "Vip") or Products.products.Revive.id == 0
			if not run.freeUsed and (always or was ~= day) then
				run.freeUsed = true
				if not always then
					data.FreeRevive = day
				end
				allowRevive(player, run, was)
			elseif data.Calls > 0 then
				data.Calls -= 1
				allowRevive(player, run)
			else
				return Net.fail("Unavailable")
			end
			P.changed(player)
			return Net.ok()
		end,
	})
	-- Итог пишется, пока PlayerData не отпустил сохранение. Roblox зовёт обработчики с последнего подключённого, а PlayerData подключается позже нас,
	-- поэтому слушаем дважды: сейчас и после первой загрузки игрока. Закрыть один заезд два раза нельзя.
	local function listen()
		Players.PlayerRemoving:Connect(function(player: Player)
			Runs.leave(player)
			escaped[player], rest[player], paid[player] = nil, nil, nil
		end)
		game:BindToClose(function()
			for player in table.clone(active) do
				Runs.leave(player)
			end
		end)
	end
	listen()
	PlayerData.Loaded:Once(listen)
end

return Runs
