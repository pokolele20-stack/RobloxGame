--!strict
-- Данные игрока этой игры: один slice "Game", множители, рассылка состояния клиенту.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local PetData = require(Shared.PetData)
local Packs = require(Shared.Packs)
local Weather = require(Shared.Weather)
local Zones = require(Shared.Zones)
local Lesson = require(Shared.Lesson)
local Yard = require(Shared.Yard)
local Decor = require(Shared.Decor)
local Trek = require(Shared.Trek)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Inventory = require(LF.Inventory)
local Currency = require(LF.Currency)
local Shop = require(LF.Shop)
local Policy = require(LF.Policy)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Signal = require(ReplicatedStorage.LihFolk.Signal)
local Push = require(script.Parent.Push)

export type PetRow = { s: string, m: string, x: number, t: number?, b: number?, g: string? } -- вид, окрас, опыт, окно последней тренировки, рекорд тяги, ступень
export type Data = {
	Speed: number, Best: number, Tread: number, Up: { [string]: number }, Rebirths: number,
	World: number, -- последний открытый мир. Перерождение его не закрывает
	Pets: { [string]: PetRow }, Team: { string }, Index: { [string]: boolean },
	Nests: { { egg: string, at: number } }, Boosts: { [string]: number }, LastSeen: number,
	Quests: { Day: number, List: { { id: string, goal: number, have: number, claimed: boolean } } },
	Sleds: { [string]: boolean }, Sled: string, Pity: { number }, -- сколько яиц подряд без зверя такой редкости (по B.PITY)
	Journey: { Step: number, Have: number }, Album: number, -- шаг «Пути каюра», сколько призов альбома выдано
	Wild: { Window: number, Got: { number } }, Trade: { Window: number, Sold: { number } },
	Intro: boolean, Runs: number, Hatched: number, FreeRevive: number, Calls: number, YetiEvent: number, Settings: { [string]: boolean },
	Gifts: { Day: number, Sec: number, Got: { number } }, -- посылки за сегодня: сколько секунд сыграно, какие взяты
	HotEgg: { Day: number, Got: number }, -- сколько горячих яиц довёз за сегодня
	Pals: { Day: number, Got: number, List: { [string]: number } }, -- с кем ехал вдвоём: 1 ехали, 2 подарок получен. Got: сколько новых за сутки (Together)
	Post: { F: { [string]: { n: number, t: number } }, No: number, Got: number, Day: number }, -- событие моржа: поездки с друзьями, номер яйца (-1 кончились), 1 сияющее взято, 2 яйцо йети, день, когда показали дорогу (Post)
	Wins: number, Duels: { [string]: { number } }, -- кубки гонки вдвоём и когда за какого соперника платили
	Learned: { [string]: number }, -- уроки препятствий: сколько раз показаны (Lesson)
	Did: { [string]: number }, -- сколько раз делал: цели «Пути каюра» (Journey.EVER) и шаги обучения (pet, ride, put, up, crate, aid: docs/first.md)
	Road: number, -- докуда дошёл путь новичка в аналитике (Stats)
	Met: { [string]: boolean }, -- кого из зверей уже гладил: полная сцена бывает один раз (Yard)
	Help: string?, -- кого тренировали последним: ему достанется помощь, оплата которой дошла после перезахода
	Packs: { [string]: number }, -- какой состав набора уже выдан (Shared/Packs.VERSION)
	Offered: number, -- в какой день предложение выходило само
	Early: number, -- подарок первым новичкам: 0 не положен, -1 ждёт, -2 кончились, больше нуля номер (Welcome)
	Tag: { Text: string, Color: string }?, -- плашка над головой, даёт админ
	Trek: Trek.Data, -- шар и стройка
	Yard: { V: number, L: string, Own: { [string]: number }, Box: number, Track: number, Gift: boolean }, -- двор: расстановка (Decor.pack), сколько чего куплено, ящики в кошельке, за какую трассу ящик уже дан, подарена ли первая вещь
	Unknown: any, -- звери и предметы, которых этот сервер не знает (Save)
}

local P = {
	check = nil :: ((Player, Data) -> ())?, -- «Путь каюра» смотрит цели после каждого изменения
	post = nil :: ((Data) -> any)?, -- событие моржа добавляет своё в состояние игрока (Post)
	Away = Signal.new(), -- игрок занялся другим делом (заезд, тренировка зверя, перерождение): снеговик тает
	trail = {} :: { [Player]: number }, -- кто сейчас в заезде и в каком окне выехал: монеты считаются по той погоде (Runs)
}
local statePush: any = nil
local pending: { [Player]: boolean } = {}
local FRIENDS = 3 -- больше друзей монет не прибавляет: иначе выгодно держать рядом свои же аккаунты
local pals: { [Player]: { [Player]: boolean } } = {} -- кто из присутствующих с кем дружит

-- Настройки и отметки «это обучение уже было».
local again: { [Player]: number } = {} -- когда игрок в последний раз просил показать подсказки снова
local SETTINGS = { "music", "sound", "ru", "en", "t_aim", "t_mark", "t_tow", "t_egg", "t_swap", "t_pan", "t_fork", "t_turn", "t_pull", "l_steer", "l_jump", "l_mush", "l_roller", "l_swing", "l_pulse", "l_drop", "l_mud", "l_bounce", "l_ramp", "l_egg", "l_power", "l_wild", "l_giant", "l_duck", "l_ball", "l_thin", "l_slab", "l_fall", "l_crack", "l_pit", "l_column", "l_jelly", "l_wheel", "l_flame", "l_cap", "l_vine", "l_portal", "l_float", "l_drill",
	"g_done", "g_team", "g_sled", "g_trail", "g_fuse", "g_rebirth", "g_world", "g_trade", "g_potion",
	"f_menu", "f_step", "f_who", "f_tip", "duel_off", "duel_hint", "tight_hint", "build_done", "snow_off", "duo", "n_ride", "g_ask" } -- g_ask: согласился пройти обучение, f_: панель лагеря свёрнута, duel_hint: подсказка про гонку показана, tight_hint: стройка уже сказала, что питомцам тесно, build_done: первую вещь во двор поставил или обучение стройке пропустил, duo: окно «Вдвоём» показано, snow_off: снежки в него не летят

function P.default(): Data
	-- Первый зверь выдаётся в P.starter: всё, что лежит здесь, дописывается в каждое сохранение при каждом входе.
	return {
		Speed = 0, Best = 0, Tread = 1, Up = {}, Rebirths = 0, World = 1,
		Pets = {}, Team = {}, Index = {},
		Sleds = { sled_start = true }, Sled = "sled_start", Pity = { 0, 0, 0 }, Journey = { Step = 1, Have = 0 }, Album = 0,
		Wild = { Window = 0, Got = {} }, Trade = { Window = 0, Sold = {} },
		Nests = {}, Boosts = {}, LastSeen = 0, Early = 0, Quests = { Day = -1, List = {} },
		Intro = false, Runs = 0, Hatched = 0, FreeRevive = -1, Calls = 0, YetiEvent = 0, Settings = {},
		Gifts = { Day = -1, Sec = 0, Got = {} }, HotEgg = { Day = -1, Got = 0 }, Pals = { Day = -1, Got = 0, List = {} }, Post = { F = {}, No = 0, Got = 0, Day = -1 }, Wins = 0, Duels = {}, Learned = {}, Met = {}, Did = {}, Road = 0, Packs = {}, Offered = -1, Trek = Trek.default(),
		Yard = { V = 1, L = "", Own = {}, Box = 0, Track = -1, Gift = false },
	} :: any
end

function P.get(player: Player): (Data?, any)
	local profile = PlayerData.Get(player)
	if not profile then
		return nil, nil
	end
	return profile.Data.Game :: Data, profile
end

-- Дело сделано: по этому счёту закрываются шаги обучения (Guide) и идёт воронка (Stats).
function P.did(player: Player, key: string)
	local data = P.get(player)
	if data then
		data.Did[key] = math.min(1e6, (data.Did[key] or 0) + 1)
		P.changed(player)
	end
end
-- Проходит ли игрок обучение: не закончил, не пропустил и не начинал игру заново.
function P.novice(data: Data): boolean
	return data.Settings.g_done ~= true and data.Rebirths == 0
end

function P.today(): number
	return math.floor(os.time() / 86400)
end

-- Окно трассы и его погода.
function P.window(): number
	return (Workspace:GetAttribute("Window") :: number?) or 0
end
function P.weather(): Weather.Weather
	return Weather.of(P.window())
end

-- До какого мира открыты ворота: хватило «Скорости» или когда-то уже доезжал.
function P.world(data: Data): number
	data.World = math.max(data.World, Zones.ready(data.Speed), Zones.indexAt(data.Best))
	return data.World
end

-- Множители ------------------------------------------------------------------
function P.boosted(data: Data, name: string): boolean
	return (data.Boosts[name] or 0) > os.time()
end

function P.indexCount(data: Data): number
	local n = 0
	for _ in data.Index do
		n += 1
	end
	return n
end
-- Сколько разных видов собрано. Купленные за Robux не в счёт: альбом собирается без них.
function P.species(data: Data): number
	local n = 0
	for id, pet in PetData.pets do
		if pet.paid or pet.event then
			continue
		end
		for _, kind in PetData.MUTATION_ORDER do -- сияющие события в счёт альбома не идут
			if data.Index[`{id}:{kind}`] then
				n += 1
				break
			end
		end
	end
	return n
end

-- Сколько друзей рядом, не больше FRIENDS.
local function around(player: Player): number
	local n = 0
	for _ in pals[player] or {} do
		n += 1
	end
	return math.min(FRIENDS, n)
end

-- Имена друзей на этом сервере и дружат ли двое.
function P.near(player: Player): { string }
	local out = {}
	for other in pals[player] or {} do
		table.insert(out, other.Name)
	end
	return out
end
function P.friends(a: Player, b: Player): boolean
	return pals[a] ~= nil and pals[a][b] == true
end

-- Бонус двора в процентах: считается по тому, что стоит, и только здесь входит в множители. Счёт повторяется, лишь когда двор сменился.
local yards: { [any]: { L: string, bonus: Decor.Bonus } } = setmetatable({}, { __mode = "k" }) :: any
function P.yard(data: Data): Decor.Bonus
	local was = yards[data]
	if not was or was.L ~= data.Yard.L then
		was = { L = data.Yard.L, bonus = Decor.bonus(Decor.unpack(data.Yard.L)) }
		yards[data] = was
	end
	return was.bonus
end

function P.trainMult(player: Player, data: Data): number
	local mult = (1 + Balance.ALBUM * P.indexCount(data)) * P.weather().train * (1 + P.yard(data).speed / 100)
	if Shop.OwnsPass(player, "SpeedX2") then
		mult *= 2
	end
	if Shop.OwnsPass(player, "Vip") then
		mult *= 1.2
	end
	if P.boosted(data, "speed") then
		mult *= 2
	end
	return mult
end

function P.coinMult(player: Player): number
	local data = P.get(player)
	if not data then
		return 1
	end
	local mult = Balance.rebirthMult(data.Rebirths) * P.weather().coins * (1 + 0.1 * around(player)) * (1 + P.yard(data).coins / 100)
	if Shop.OwnsPass(player, "CoinsX2") then
		mult *= 2
	end
	if Shop.OwnsPass(player, "Vip") then
		mult *= 1.2
	end
	if P.boosted(data, "coins") then
		mult *= 2
	end
	return mult
end

-- sky: погода, если нужна не нынешняя.
function P.luck(player: Player, data: Data, sky: Weather.Weather?): number
	local luck = 1
	if Shop.OwnsPass(player, "Lucky") and Policy.CanBuyPaidRandom(player) then
		luck += 0.5
	end
	if P.boosted(data, "luck") then
		luck += 1
	end
	return luck * (sky or P.weather()).luck * (1 + P.yard(data).luck / 100)
end

-- Кто тянет. Место от пропуска могло пропасть (вернули деньги, кончилась проба): лишние звери ждут в сохранении, но не считаются.
function P.teamUids(player: Player, data: Data): { string }
	return table.move(data.Team, 1, math.min(#data.Team, P.teamSlots(player, data)), 1, {})
end
function P.team(player: Player, data: Data): { PetRow }
	local out = {}
	for _, uid in P.teamUids(player, data) do
		if data.Pets[uid] then
			table.insert(out, data.Pets[uid])
		end
	end
	return out
end

-- По кому в упряжке меряется сила неразлучных зверей (Balance.pull).
function P.edge(data: Data): (number, number)
	local team = {}
	for _, uid in data.Team do
		table.insert(team, data.Pets[uid])
	end
	return Balance.edge(team :: any)
end

function P.teamSlots(player: Player, data: Data): number
	return Balance.teamSlots(data.Rebirths, Shop.OwnsPass(player, "PackLeader"))
end
function P.nestSlots(player: Player): number
	return if Shop.OwnsPass(player, "Nests") then Balance.NEST_SLOTS_PASS else Balance.NEST_SLOTS
end

-- «Скорость» в секунду на базе со всеми множителями.
function P.rate(player: Player, data: Data): number
	return Balance.trainRate(Balance.teamPower(P.team(player, data) :: any), data.Tread, data.Rebirths) * P.trainMult(player, data)
end

function P.runStats(player: Player, data: Data): Balance.RunStats
	local stats = Balance.runStats(data.Speed, data.Up, Balance.bestSled(data.Sleds))
	if Shop.OwnsPass(player, "Magnet") then
		stats.magnet += 14
	end
	Balance.perks(stats, P.team(player, data) :: { any })
	return stats
end

-- Какие сани видны. Сани от пропуска держатся на пропуске: в сохранении они остаются, даже когда деньги вернули или покупку подделали.
function P.sled(player: Player, data: Data): string
	local pass = Balance.sleds[data.Sled].pass
	return if pass and not Shop.OwnsPass(player, pass) then Balance.bestSled(data.Sleds).id else data.Sled
end

-- Питомцы ---------------------------------------------------------------------
function P.addPet(data: Data, species: string, mutation: string, x: number?, tier: string?): (string, boolean)
	local uid = HttpService:GenerateGUID(false)
	local xp: number = if x then x else 0
	data.Pets[uid] = { s = species, m = mutation, x = xp, g = tier } :: PetRow
	local key = `{species}:{mutation}`
	local isNew = data.Index[key] == nil
	data.Index[key] = true
	return uid, isNew
end

function P.petCount(data: Data): number
	local n = 0
	for _ in data.Pets do
		n += 1
	end
	return n
end

-- Сильнейшие питомцы на все места упряжки.
function P.equipBest(player: Player, data: Data)
	local uids = {}
	for uid in data.Pets do
		table.insert(uids, uid)
	end
	table.sort(uids)
	local pets = {}
	for i, uid in uids do
		pets[i] = data.Pets[uid]
	end
	local team = {}
	for i, at in Balance.best(pets :: any, P.teamSlots(player, data)) do
		team[i] = uids[at]
	end
	data.Team = team
end

-- Без зверей и без упряжки игрок не остаётся.
function P.starter(player: Player, data: Data)
	if next(data.Pets) == nil then
		P.addPet(data, "frost_jerboa", "normal")
	end
	if #data.Team == 0 then
		P.equipBest(player, data)
	end
end

-- Кто живёт во дворе (Shared/Yard.home): сперва упряжка, потом сильнейшие из остальных, одинаковых не больше двух, пока есть другие.
-- Вторым: чьё это имя во дворе.
function P.home(data: Data): (string, { [string]: string })
	local all: { { uid: string, pet: any, power: number } } = {}
	local top, low = P.edge(data)
	for uid, pet in data.Pets do
		if Yard.ROLE[pet.s] and not Trek.flying(data.Trek, uid) then
			table.insert(all, { uid = uid, pet = pet, power = Balance.pull(pet :: any, top, low) + (if table.find(data.Team, uid) then 1e30 else 0) })
		end
	end
	table.sort(all, function(a: any, b: any)
		return if a.power == b.power then a.uid < b.uid else a.power > b.power
	end)
	local out: { string }, names: { [string]: string }, same: { [string]: number }, taken: { [string]: boolean } = {}, {}, {}, {}
	for pass = 1, 2 do
		for _, one in all do
			local pet = one.pet
			if #out < Yard.ROSTER and not taken[one.uid] and (pass == 2 or (same[pet.s] or 0) < Yard.SAME) then
				local name = Yard.name(one.uid)
				taken[one.uid], names[name], same[pet.s] = true, one.uid, (same[pet.s] or 0) + 1
				table.insert(out, `{pet.s}:{pet.m}:{PetData.level(pet.x)}:{pet.g or ""}:{name}`)
			end
		end
	end
	return table.concat(out, ","), names
end

-- Показ: атрибуты видят все игроки, полное состояние только владелец -----------
-- Чей след тянется за санями: набор, который стоит в списке выше. nil: обычный снег.
function P.flair(data: Data): string?
	for _, pack in Packs.list do
		if (data.Packs[pack.key] or 0) > 0 then
			return pack.key
		end
	end
	return nil
end

function P.publish(player: Player, data: Data)
	local team = {}
	for _, pet in P.team(player, data) do
		table.insert(team, `{pet.s}:{pet.m}:{PetData.level(pet.x)}` .. (if pet.g then ":" .. pet.g else ""))
	end
	player:SetAttribute("Home", (P.home(data)))
	local nests = {}
	for _, nest in data.Nests do
		table.insert(nests, `{nest.egg}@{nest.at}`)
	end
	player:SetAttribute("Team", table.concat(team, ","))
	player:SetAttribute("Nests", table.concat(nests, ","))
	player:SetAttribute("NestSlots", P.nestSlots(player))
	player:SetAttribute("Tread", data.Tread)
	local fly, who, stove = data.Trek.Fly, {}, {}
	for i, uid in if fly then fly.who else {} do
		who[i] = data.Pets[uid]
	end
	for _, nest in data.Trek.Eggs do
		table.insert(stove, `{nest.egg}@{nest.at}`)
	end
	player:SetAttribute("Camp", Trek.write(data.Trek))
	player:SetAttribute("Fly", if fly then Trek.writeFly(fly.from, fly.w, fly.quick, who) else nil)
	player:SetAttribute("Stove", table.concat(stove, ","))
	player:SetAttribute("Curios", Trek.writeCurios(data.Trek))
	player:SetAttribute("Decor", data.Yard.L)
	player:SetAttribute("Box", data.Yard.Box)
	player:SetAttribute("Crate", data.Did.crate ~= nil and data.Did.put == nil and data.Yard.Box > 0) -- первый ящик стоит во дворе на санях, пока его не открыли стройкой
	player:SetAttribute("Sled", P.sled(player, data))
	player:SetAttribute("Flair", P.flair(data))
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("Speed", data.Speed)
	player:SetAttribute("Best", data.Best)
	player:SetAttribute("Intro", data.Intro) -- экран загрузки: новичку сначала фильм, остальным лагерь
	player:SetAttribute("Wins", data.Wins)
	player:SetAttribute("Tag", if data.Tag then data.Tag.Color .. data.Tag.Text else nil)
end

function P.view(player: Player, data: Data): any
	local profile = PlayerData.Get(player)
	return {
		speed = data.Speed, rate = P.rate(player, data), best = data.Best, world = P.world(data), tread = data.Tread, up = data.Up,
		rebirths = data.Rebirths, pets = data.Pets, team = P.teamUids(player, data), slots = P.teamSlots(player, data),
		index = data.Index, nests = data.Nests, nestSlots = P.nestSlots(player), boosts = data.Boosts,
		quests = data.Quests.List, intro = data.Intro, runs = data.Runs, hatched = data.Hatched,
		items = if profile then profile.Data.Inventory.Stacks else {}, coins = Currency.Get(player, "Coins") or 0,
		coinMult = P.coinMult(player) * Weather.of(P.trail[player] or P.window()).coins / P.weather().coins, luck = P.luck(player, data), stats = P.runStats(player, data),
		freeRevive = data.FreeRevive ~= P.today() or Shop.OwnsPass(player, "Vip") or Products.products.Revive.id == 0, -- пока спасение не продаётся, оно бесплатное раз за заезд
		calls = data.Calls, -- оплаченные зовы Большого Бо, которые ещё не пригодились
		sleds = data.Sleds, sled = P.sled(player, data), pity = data.Pity, journey = data.Journey, species = P.species(data),
		wild = if data.Wild.Window >= P.window() then data.Wild.Got else {}, sold = if data.Trade.Window >= P.window() then data.Trade.Sold else {},
		friends = around(player), pals = P.near(player), settings = data.Settings, gifts = data.Gifts.Got,
		offered = data.Offered == P.today(), wins = data.Wins, met = data.Met, did = data.Did, trek = data.Trek, post = if P.post then P.post(data) else nil, purchases = if profile then profile.Data.Purchases else {},
	}
end

-- Вызывать после каждого изменения.
function P.changed(player: Player)
	local data, profile = P.get(player)
	if not data then
		return
	end
	PlayerData.MarkDirty(profile)
	Trek.recall(data.Trek, data.Pets, data.Team)
	if P.check then
		P.check(player, data)
	end
	P.publish(player, data)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(0.1, function()
		pending[player] = nil
		local now = P.get(player)
		if now then
			statePush:Fire(player, P.view(player, now))
		end
	end)
end

-- Вошедший знакомится с каждым, кто уже познакомился: один вопрос Roblox на пару, при выходе ни одного.
P.isFriend = function(player: Player, other: Player): boolean
	return player:IsFriendsWithAsync(other.UserId)
end
function P.meet(player: Player, everyone: { Player })
	pals[player] = {}
	for _, other in everyone do
		if other ~= player and pals[other] then
			local ok, yes = pcall(P.isFriend, player, other)
			if ok and yes and pals[player] and pals[other] then
				pals[player][other], pals[other][player] = true, true
				P.changed(other)
			end
		end
	end
	P.changed(player)
end
function P.part(player: Player)
	pals[player] = nil
	for other, list in pals do
		if list[player] then
			list[player] = nil
			P.changed(other)
		end
	end
end

function P.Init()
	PlayerData.RegisterSlice("Game", P.default)
	statePush = Push("State")
	Net.Handle("State.Get", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			return if data then Net.ok(P.view(player, data)) else Net.fail("NotReady")
		end,
	})
	Net.Handle("Setting", {
		rate = { burst = 6, perSecond = 2 },
		args = { Net.T.oneOf(SETTINGS), Net.T.boolean },
		handler = function(player: Player, key: string, off: boolean)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			data.Settings[key] = off
			P.changed(player)
			return Net.ok()
		end,
	})
	-- «Подсказки снова»: всё ещё раз покажут, но без прощённого удара. Не чаще раза в десять минут: у урока дорога пустая.
	Net.Handle("Teach.Again", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			if os.clock() - (again[player] or -1e9) > 600 then
				again[player] = os.clock()
				for _, id in Lesson.IDS do
					data.Learned[id] = Lesson.SHOWS - 1
				end
				for _, id in Lesson.TIPS do
					data.Settings["t_" .. id] = nil
				end
				data.Settings.duo = nil
				P.changed(player)
			end
			return Net.ok()
		end,
	})
	Currency.AddMultiplier("Coins", P.coinMult)
	Inventory.Changed:Connect(P.changed)
	Shop.PassChanged:Connect(P.changed)
	PlayerData.Releasing:Connect(function(_player: Player, profile: any)
		profile.Data.Game.LastSeen = os.time()
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		task.wait(3)
		if player.Parent then
			P.meet(player, Players:GetPlayers())
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		again[player] = nil
		pending[player] = nil
		P.part(player)
	end)
end

return P
