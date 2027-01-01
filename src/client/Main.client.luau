--!strict
-- Запуск клиента: состояние, экран, лагерь, цикл кадра. Всё строится под экраном загрузки; новичку фильм и первая погоня.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local LocalizationService = game:GetService("LocalizationService")
local LogService = game:GetService("LogService")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Products = require(Shared:WaitForChild("Products"))
local Weather = require(Shared:WaitForChild("Weather"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Loading"))
local Toy = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Toy"))
local Aura = require(script.Parent.Aura)
local Bodies = require(script.Parent.Bodies)
local HatchWorld = require(script.Parent.HatchWorld)
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local AdminPanel = require(script.Parent.AdminPanel)
local Guide = require(script.Parent.Guide)
local Offer = require(script.Parent.Offer)
local World = require(script.Parent.World)
local Camp = require(script.Parent.CampView)
local AskView = require(script.Parent.AskView)
local RunView = require(script.Parent.RunView)
local Duel = require(script.Parent.Duel)
local Hatch = require(script.Parent.Hatch)
local DuelHud = require(script.Parent.DuelHud)
local DuelView = require(script.Parent.DuelView)
local Duo = require(script.Parent.Duo)
local Together = require(script.Parent.Together)
local Intro = require(script.Parent.Intro)
local Kit = require(script.Parent.IntroKit)
local PairView = require(script.Parent.PairView)
local Hop = require(script.Parent.Hop)
local Drill = require(script.Parent.Drill)
local Controls = require(script.Parent.Controls)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Snow = require(script.Parent.Snow)
local Yard = require(script.Parent.Yard)
local YardDecor = require(script.Parent.YardDecor)
local Build = require(script.Parent.Build)
local Doze = require(script.Parent.Doze)
local Hill = require(script.Parent.Hill)
local Tower = require(script.Parent.Tower)
local Drums = require(script.Parent.Drums)
local Spring = require(script.Parent.Spring)
local Bluff = require(script.Parent.Bluff)
local PostView = require(script.Parent.PostView)
local PostNote = require(script.Parent.PostNote)
local Place = require(script.Parent.Place)
local Mount = require(script.Parent.Mount)
local News = require(script.Parent.News)
local Lake = require(script.Parent.Lake)
local L = require(script.Parent.L10n)

local player = Env.player
-- Ошибки на телефоне игрока отсюда не видны: первые несколько уходят на сервер без имён (Faults).
do
	local sent: { [string]: boolean }, many = {}, 0
	LogService.MessageOut:Connect(function(text: string, kind: Enum.MessageType)
		local scene = kind == Enum.MessageType.MessageWarning and string.sub(text, 1, 5) == "Play " -- сцена двора сломалась (Play.tell)
		if kind ~= Enum.MessageType.MessageError and not scene or many >= 6 then
			return
		end
		for _, one in Env.players() do
			text = string.gsub(text, one.Name, "player")
		end
		text = string.sub(text, 1, 400)
		if not sent[text] then
			sent[text], many = true, many + 1
			Net.Send("Fault", text)
		end
	end)
end
-- Язык и настройки известны до постройки экрана.
State.load()
L.locale = Env.player.LocaleId
Ui.auto = L.pick(State.data.settings)
World.init()
-- Фильм и первая погоня идут при ясном небе: ночь или метель снаружи меняли бы свет на стыке.
if State.data.intro then
	World.weather(Weather.of((Workspace:GetAttribute("Window") :: number?) or 0).id)
end
Controls.init()
Camp.build()
Hud.init()
Windows.init()
Guide.init()
Offer.init()
Duo.init()
News.init()
Duel.init()
Together.init()
Snow.init()
Yard.init()
YardDecor.init()
Build.init()
table.insert(Camp.places, Build.quit)
Lake.init()
table.insert(Camp.places, Lake.quit)
Doze.init()
Hill.init()
Tower.init()
Drums.init()
Spring.init()
Bluff.init()
PostView.init()
PostNote.init()
Place.init()
table.insert(Camp.places, Place.quit)
Mount.init() -- после мест: поза в седле ложится поверх
table.insert(Camp.places, Mount.quit)
Build.stays = Mount.quit
PairView.init()
Hatch.leave, Duel.leave = function(ride: boolean?)
	Camp.leave(if ride then Mount.quit else nil)
end, function()
	Camp.leave()
	Snow.leave()
end
Hud.show(false)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

-- Язык игры в меню Roblox меняют на ходу, и экран меняется следом. Знает о нём только переводчик, сигнал у него срабатывает не всегда, поэтому раз в секунду.
task.spawn(function()
	local ok, turner = pcall(LocalizationService.GetTranslatorForPlayerAsync, LocalizationService, Env.player)
	local first = true
	while ok do
		local now = turner.LocaleId
		if now ~= "" and now ~= L.locale then
			L.locale = now
			local mine = State.data.settings
			local en, ru = mine.en, mine.ru
			if not first then -- новый выбор в меню важнее прежнего в наших настройках
				mine.en, mine.ru = false, false
			end
			Ui.speak(L.pick(mine), L.turner())
			State.changed:Fire(State.data)
			if not first and en then
				Net.Request("Setting", "en", false)
			end
			if not first and ru then
				Net.Request("Setting", "ru", false)
			end
		end
		first = false
		task.wait(1)
	end
end)

local starting = false
-- Игрок остаётся в лагере: трасса и упряжка фильма убраны, камера снова за ним.
local function stay(launch: any)
	if launch then
		launch.crew:destroy()
		Kit.undress(launch.dress)
	end
	RunView.stop()
	Camp.far(true)
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
end
-- launch: чем кончилось начало игры (Intro): упряжка, место и скорость. Она же едет дальше.
local function begin(r: any, launch: any)
	if DuelView.active or PairView.active then
		return -- пока сервер отвечал, друг согласился на гонку или на общие сани: их не трогаем
	elseif r.ok then
		if not r.data.intro then
			Hud.show(false) -- уже не в лагере: сцена вылупления не начнётся посреди затемнения
			Hud.fade(function()
				-- Окно могли открыть, пока сервер отвечал.
				Windows.close()
				Hud.closeResult()
				Camp.far(false)
				if Yard.parked() then
					RunView.ready()
				end
				RunView.begin(false, r.data.seed, r.data.stats, r.data.done, nil, r.data.home, r.data.open, r.data.calm, r.data.marks, nil, r.data.learn, r.data.crate)
			end)
		else
			Camp.far(false)
			RunView.begin(true, r.data.seed, r.data.stats, nil, launch.crew)
			RunView.join(launch)
		end
	else
		stay(launch) -- сервер не ответил
		Yard.dash(false)
		Hud.toast(L.t("failed"))
	end
end
-- world: из какого мира. Без него сервер берёт самый дальний, на который хватает «Скорости».
local function startRun(world: number?)
	if starting or Hud.training or RunView.active or Intro.active or World.indoors then
		return
	end
	starting = true
	Hud.world = world
	Camp.leave()
	Snow.leave()
	Yard.dash(true)
	local r = Net.Request("Run.Start", world)
	while World.indoors do
		task.wait() -- яйцо открыли перед самым стартом: сначала досмотреть
	end
	begin(r)
	Duo.load()
	starting = false
end
Hud.run_ = startRun
-- Сани на двоих. Сервер ждёт, пока оба построят дорогу, и называет время, с которого сцена идёт у обоих.
Net.On("Pair.Start", function(info: any)
	starting = true
	Duel.clear()
	Camp.leave()
	Snow.leave()
	Yard.dash(true)
	Hud.show(false)
	local r = info.run
	if info.drive then
		Hud.world = math.floor(r.home) -- «Ещё раз» после поездки вдвоём ведёт туда же
	end
	Hud.fade(function()
		-- На экране мог остаться пьедестал гонки или конец прошлой поездки: две сцены разом делили бы камеру и игрока.
		DuelView.stop()
		RunView.clear()
		Hud.show(false)
		Camp.far(false)
		RunView.begin(false, r.seed, r.stats, r.done, nil, r.home, r.open, r.calm, r.marks, info, r.learn)
	end)
	starting = false
	Net.Send("Pair.Ready")
end)
Net.On("Pair.Go", PairView.go)
Net.On("Pair.Wheel", RunView.wheel)
Net.On("Pair.Called", function()
	RunView.revive()
end)
-- Пассажир сошёл. До старта это отмена, в пути каюр едет дальше. leap: друг напоследок прыгает на хранителя.
Net.On("Pair.Off", function(leap: boolean?)
	if not PairView.active then
		return
	elseif leap and RunView.hop() then
		Hud.toast(L.t("pair_leap", PairView.who()), nil, nil, true)
	elseif PairView.began() then
		Hud.toast(L.t("pair_left", PairView.who()), nil, nil, true)
		PairView.gone()
	else
		RunView.leave()
		Hud.toast(L.t("duel_broken"), nil, Ui.C.red)
	end
end)
-- Друг прыгнул на хранителя: итог ждёт, пока он долетит.
local fell: any = nil
Net.On("Pair.Save", RunView.dive)
-- wait: итог ещё может прийти, экран до него не закрывать.
local function landed(wait: boolean?)
	if wait and not fell then
		return
	end
	local r, id = fell, PairView.id()
	fell = nil
	RunView.leave()
	Net.Request("Pair.Leave")
	if r and id then
		r.id = id
		DuelHud.rode(r)
	end
end
RunView.landed = landed
Net.On("Pair.End", function(r: any)
	if RunView.active and (r.gone or Hop.busy() and not PairView.mine or PairView.loan) then
		fell = r
		return
	end
	local id = PairView.id()
	RunView.leave()
	if r.distance > 0 and id then
		r.id = id
		DuelHud.rode(r)
	else
		Hud.toast(L.t("duel_broken"), nil, Ui.C.red)
	end
end)
PairView.quit = function()
	local r = Net.Request("Pair.Leave")
	if r.ok and not (r.data and RunView.hop()) then
		RunView.out()
	end
end
Hud.person = function(who: Player)
	if player:GetAttribute("Admin") then
		AdminPanel.open(who)
	else
		Duel.open(who)
	end
end
AdminPanel.race = Duel.open
-- Админ пересматривает фильм первого входа: заезда после него нет.
AdminPanel.film = function()
	if starting or Hud.training or RunView.active or Intro.active or World.indoors then
		return
	end
	Windows.close()
	Camp.leave()
	Hud.show(false)
	Intro.play(function(launch: any)
		stay(launch)
		Hud.show(true)
	end)
end
Hud.choose = function(uid: string) -- у дорожки: кого тренировать, выбирают в окне питомцев
	if Snow.frozen() or starting or Hud.training or RunView.active or Intro.active or World.indoors then
		return
	end
	Hud.closeResult()
	Windows.pick(uid)
end
Hud.train_ = function(uid: string)
	if Snow.frozen() or starting or Hud.training or RunView.active or Intro.active or World.indoors then
		return
	end
	Windows.close()
	Hud.closeResult()
	Camp.leave()
	Drill.start(uid)
end
Hud.ride = function(uid: string) -- из окна питомцев: зверь прибежит сам, где бы он ни был
	if Snow.frozen() or starting or Hud.training or RunView.active or Intro.active or World.indoors then
		return
	end
	Windows.close()
	Hud.closeResult()
	Mount.press(uid)
end
-- Новости не ложатся поверх фильма, тренировки, приборов заезда и доски урока.
-- raw: в строке имя игрока, Roblox её не переводит.
local function news(text: string, raw: boolean?)
	if not RunView.active and not Intro.active and not Hud.training then
		Hud.toast(text, true, nil, raw)
	end
end

Net.On("Run.Revive", RunView.revive)
Net.On("Run.Ask", AskView.told)
Net.On("Announce", function(info: any)
	if info.kind == "yeti" then
		news(if info.name then L.t("event_by", info.name) else L.t("event_on"), info.name ~= nil)
		if not Intro.active then
			Sound.voice("yeti_king", "roar")
		end
	elseif info.kind == "hatch" or info.kind == "tame" then
		local pet = PetData.pets[info.s]
		local name = (if info.m ~= "normal" then L.name(PetData.MUTATION[info.m]) .. " " else "") .. L.name(pet)
		if info.g then
			local tier = PetData.TIER[info.g]
			news(L.t("hatched_tier", info.name, name, L.name(tier), L.far(1 / tier.chance + 0.5)), true)
		else
			news(L.t("hatched_by", info.name, name), true)
		end
	elseif info.kind == "track" then
		news(L.t("track_by", info.name), true)
	elseif info.kind == "pack" then
		Hud.toast(L.t("pack_better"))
	elseif info.kind == "pass" then
		Hud.toast(L.t("pass_wait"))
	end
end)
-- «Путь каюра» и альбом: награда приходит сразу.
Net.On("Journey", function(info: any)
	local title = if info.album then L.t("album_done", info.album) else L.t(if info.help then "late_help" else "step_done")
	Hud.prize(title, info.item or "coins", if info.item then L.item(info.item) .. (if info.count > 1 then ` ×{info.count}` else "") else "+" .. L.num(info.coins))
end)
Net.On("Level", function(info: any)
	if info.level % 5 == 0 then
		news(L.t("level_up", L.name(PetData.pets[info.s]), info.level))
	end
end)
Workspace:GetAttributeChangedSignal("Window"):Connect(function()
	local weather = Weather.of((Workspace:GetAttribute("Window") :: number?) or 0)
	-- Обычная погода не новость.
	if weather.id ~= "clear" then
		news(L.t("track_new", L.name(weather), if L.ru then weather.dru else weather.den))
	end
	if State.data.intro then
		World.weather(weather.id)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, bought: boolean)
	if userId == player.UserId and productId == Products.products.Revive.id then
		Hud.promptDone(bought)
	end
end)

local wasActive = false
local slowTick = 0
local calm = 0
local lost = 0 -- сколько секунд камера не у игрока, хотя он свободен
local spoke, hush = -1, 0 -- на каком счёте заездов само вышло большое окно и до какой секунды молчат остальные
local safe = Env.safe -- ошибка в одном куске кадра не останавливает остальные
RunService.RenderStepped:Connect(function(real: number)
	local dt = math.min(real, 0.1)
	safe(World.update, dt)
	safe(Intro.update, dt)
	safe(RunView.update, dt)
	safe(DuelView.update, real)
	if wasActive ~= RunView.active then
		wasActive = RunView.active
		if not wasActive then
			safe(Camp.far, true)
			local cam = Env.camera()
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject, hum.CameraOffset = hum, Vector3.zero
			end
		end
	end
	local away = RunView.active or Hud.training and not Hud.coming
	safe(Camp.update, dt, not away)
	safe(Yard.tick, dt)
	safe(Build.update, dt) -- раньше вещей: иначе вещь в руке отстаёт от своего следа на кадр
	safe(YardDecor.update, dt, not RunView.active)
	safe(Lake.update, dt)
	safe(Place.update, dt)
	safe(Mount.update, dt)
	safe(Bluff.tick, dt)
	safe(Bodies.step, dt, not away and not Yard.busy())
	if not RunView.active and not Intro.active and not Hud.training then
		safe(Hud.campUpdate, dt)
		safe(Windows.update)
	end
	safe(Snow.update, dt)
	safe(Aura.update, dt)
	safe(Rig.flush)
	slowTick -= dt
	if slowTick <= 0 then
		slowTick = 1
		Hud.dot("gifts", Windows.giftReady())
		Ui.fit()
		-- Свободен в лагере третью секунду подряд: новое объяснение или предложение, но не то и другое разом.
		calm = if Hud.free() and not DuelHud.open() and not Guide.active() and not Hud.training and not Intro.active and not RunView.active and not World.indoors and not Camp.leading and player:GetAttribute("Running") ~= true then calm + 1 else 0
		-- Игрок свободен в лагере, а камера четвёртую секунду стоит чужая или далеко от него: её забыли отпустить.
		local cam, body = Env.camera(), player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local far = body ~= nil and player:GetAttribute("Mount") == nil and body.CameraOffset.Magnitude > 6
		local free = Hud.free() and not RunView.active and not Intro.active and not Hud.training and not World.indoors and not Env.stage and not Yard.busy()
		lost = if free and (far or cam.CameraType == Enum.CameraType.Scriptable) then lost + 1 else 0
		if lost >= 4 then
			lost, cam.CameraType, cam.FieldOfView = 0, Enum.CameraType.Custom, 70
			if body then
				cam.CameraSubject, body.CameraOffset = body, Vector3.zero
			end
		end
		-- Обучение пройдено или пропущено: сразу окно «Вдвоём». Ролики качаются, пока оно идёт.
		if Hud.step >= 4 or not Hud.learning and (Guide.active() or calm == 1) then
			Duo.load()
		end
		if calm >= 1 and not Hud.learning and not Guide.hushed() and spoke ~= State.data.runs then
			local out, wait = News.tick()
			if out or wait then -- что нового: зашёл снова и ещё не ездил верхом. Пока ролик качается, остальные окна ждут
				calm, spoke, hush = 0, if out then State.data.runs else spoke, if out then os.clock() + 60 else hush
			end
		end
		if calm >= 1 and not Hud.learning and not Guide.hushed() and spoke ~= State.data.runs and Hud.duo() then
			calm, spoke = 0, State.data.runs
		end
		-- Окна не идут очередью: после «Вдвоём» или события следующее само выйдет только после заезда.
		if calm >= 1 and not Hud.learning and spoke ~= State.data.runs and PostNote.tick() then
			calm, spoke, hush = 0, State.data.runs, os.clock() + 60
		end
		if calm >= 3 and not Hud.learning and not Guide.hushed() and os.clock() > hush and (Guide.tick() or Duel.tick() or spoke ~= State.data.runs and Offer.tick()) then
			calm, spoke = 0, State.data.runs
		end
	end
	Offer.update(dt)
	safe(PostNote.update, dt)
	Duo.update(dt)
	safe(News.update, dt)
	safe(Guide.update, dt)
end)

State.changed:Connect(function(data: any)
	Sound.mute(data.settings.sound == true, data.settings.music == true)
end)
State.changed:Fire(State.data)
-- С этого места игра снежками на экране загрузки звучит: выключен ли звук, уже известно.
Toy.heard = function(kind: string)
	if kind == "sneeze" then
		Sound.play("doze.sneeze", nil, 1.2)
	end
	Sound.play("snow_hit", if kind == "sneeze" then 0.6 else nil, 0.8)
end
task.spawn(Windows.loadDaily)

-- Персонаж берётся заново каждый раз: за время загрузки он мог погибнуть и родиться другим.
local function body(): BasePart
	local char = player.Character or player.CharacterAdded:Wait()
	char:WaitForChild("Humanoid")
	return char:WaitForChild("HumanoidRootPart") :: BasePart
end
body()
if State.data.intro then
	-- Вернувшийся игрок появляется у своей площадки. Ставим до конца загрузки: камера смотрит туда, куда посмотрит он сам.
	while not player:GetAttribute("Plot") do
		task.wait()
	end
	task.wait(0.2)
	body().CFrame = State.landing(true)
	-- Озеро и места на карте тоже строятся под экраном загрузки, по восемь миллисекунд за кадр: полоса не замирает.
	local since = os.clock()
	local function rest()
		if os.clock() - since > 0.008 then
			task.wait()
			since = os.clock()
		end
	end
	Lake.raise(rest)
	Place.raise(rest)
end
if not State.data.intro and not Env.test then
	-- Фильм строится под экраном загрузки: копия персонажа снимается, когда на нём уже есть одежда, и всё, что в кадре, скачивается до первой секунды.
	Loading.dressed()
	body() -- пока ждали одежду, персонаж мог погибнуть
	Intro.build(true)
end
if not Env.test then
	Loading.ready(Env.gui, State.data.intro, if State.data.intro then nil else Intro.rehearse)
end
if State.data.intro then
	body().CFrame = State.landing()
	Hud.show(true)
	Sound.music("camp")
	if ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > Workspace:GetServerTimeNow() and State.data.settings.g_done then -- новичку рано
		Hud.toast(L.t("event_on"))
	end
else
	-- Заезд просится заранее: к концу начала игры ответ уже здесь.
	local reply: any = nil
	task.spawn(function()
		reply = Net.Request("Run.Start")
	end)
	Intro.play(function(launch: any)
		while not reply do
			task.wait()
		end
		begin(reply, launch)
	end)
end
if not Env.test then
	Loading.close()
	HatchWorld.warm({ "snow" })
end
AdminPanel.init()
-- Погиб в лагере: рождается у своей площадки, а не посреди дороги. В фильме и в заезде его ставят на место они.
player.CharacterAdded:Connect(function()
	local root = body()
	task.wait(0.2)
	if not Intro.active and not RunView.active then
		root.CFrame = State.campSpawn()
	end
end)
