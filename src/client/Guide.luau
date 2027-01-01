--!strict
-- Обучение самой игре: карточка снизу ведёт по шести шагам «что сделать», стрелка показывает где. Шаг закрывается делом, а не чтением.
-- Какие это шаги и чем закрываются, знает Novice. Здесь карточка, её переходы, стрелка на кнопке и камера, которая коротко показывает место.
-- Место в лагере даёт CampView: он спрашивает шаг, отдаёт место сюда и ставит большую стрелку, когда Guide.show это разрешил.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Novice = require(script.Parent.Novice)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Yard = require(script.Parent.Yard) :: any
local Ask = require(script.Parent.YardAsk) :: any

local Guide = {}
local C, V2, V3 = Ui.C, Vector2.new, Vector3.new
local DONE = Color3.fromHex("A6E84F") -- карточка на печати «сделано»: чернильные слова на ней читаются
local LEFT = Enum.TextXAlignment.Left
local sin, abs, exp, max, min, clamp = math.sin, math.abs, math.exp, math.max, math.min, math.clamp

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function spring(u: number, over: number): number -- от 0 к 1 с перелётом
	u = clamp(u, 0, 1) - 1
	return 1 + (over + 1) * u ^ 3 + over * u ^ 2
end

-- Что лежит на карточке. Шаг или одна фраза: фраза висит long секунд и уходит сама.
type Page = { id: string, text: string, pic: string, n: number?, step: boolean, long: number?, sign: string?, side: number?, over: boolean?, good: boolean? }
local layer: Frame, card: ImageLabel?, text: TextLabel, count: TextLabel, tag: ImageLabel, pic: ImageLabel, host: ImageLabel, skip: GuiObject, stamp: ImageLabel, size: UIScale, stampSize: UIScale
local page: Page? = nil
local queue: { Page } = {} -- фразы, которые ждут своей очереди
local mode, clock = "in", 0 -- in: выезжает, hold: стоит, stamp: печать «сделано», out: уходит, move: уходит, чтобы выехать с другого края
local high = false -- игрок в седле: карточка наверху, снизу она закрыла бы седока
local age = 0 -- сколько секунд страница на экране
local life = 0
local seenCard = false
local pointer: Frame?, aimed: GuiObject?, aimT = nil, nil, 0
local look: { t: number, from: CFrame, to: CFrame }? = nil -- камера показывает место
local LOOK = 2.8
local fresh = false -- место нового шага ещё не показано: ждём, пока экран освободится
local reached = 1 -- до какого шага дошли: назад счётчик не ходит
local ending = false -- последний шаг сделан: карточка уйдёт, и сразу выйдет окно с моментами
local hush = -1 -- на каком счёте заездов нажали «Пропустить»: окно с моментами выйдет только после следующего
local blind: { [string]: number } = {} -- с какой секунды у шага нет места в лагере
local sent: { [string]: boolean } = {} -- отметки, которые уже ушли на сервер, а ответ ещё в пути

local function mark(key: string)
	if not sent[key] then
		sent[key] = true
		task.spawn(Hud.ask, "Setting", key, true)
	end
end
local function has(data: any, key: string): boolean
	return data.settings[key] == true or sent[key] == true
end
local function learner(data: any): boolean
	return Novice.again or not has(data, "g_done") and data.rebirths == 0
end

-- Шаг, который сейчас идёт. can: можно ли его сделать прямо сейчас (все звери устали, яиц нет: шаг пропускается).
function Guide.now(data: any, can: (string) -> boolean): string?
	if not learner(data) then
		if data.rebirths > 0 and not has(data, "g_done") then
			mark("g_done") -- кто начинал заново, игру знает; без отметки у него пропали бы снежки и кнопка меню
		end
		return nil
	end
	for i, step in Novice.STEPS do
		if i < reached or step.done(data) or not Novice.can(step.id, data) then
			continue
		elseif can(step.id) then
			blind[step.id] = nil
			return step.id
		end
		-- Место пропало: может, лагерь ещё строится. Через три секунды шаг пропускается.
		blind[step.id] = blind[step.id] or os.clock()
		if os.clock() - blind[step.id] < 3 then
			return step.id
		end
	end
	ending = page ~= nil
	Novice.again = false
	mark("g_done")
	return nil
end

function Guide.active(): boolean
	return page ~= nil or #queue > 0
end
function Guide.on(id: string): boolean
	return page ~= nil and page.id == id
end
-- Окно «Вдвоём» ждёт: пропустивший увидит его после заезда.
function Guide.hushed(): boolean
	return State.data ~= nil and State.data.runs == hush
end

local function stopLook()
	if look then
		look = nil
		Env.camera().CameraType = Enum.CameraType.Custom
	end
end

local function drop()
	page, ending = nil, false
	table.clear(queue)
	stopLook()
	Hud.guide(false)
	if card then
		card.Visible = false
	end
end
function Guide.skip()
	Novice.again = false
	mark("g_done")
	hush = if State.data then State.data.runs else -1
	table.clear(queue)
	ending = false
	if page then
		mode, clock = "out", 0
		page = table.clone(page)
		page.id, page.step = "", false
	end
end

-- Ещё раз с начала: сделанное раньше не считается. На сервере обучение остаётся пройденным: вышел посреди повтора, второй раз он не начнётся.
function Guide.again()
	local data = State.data
	Windows.close()
	drop()
	Novice.restart(data)
	reached, hush = 1, -1
	sent.duo = nil
	if data.settings.duo then -- окно с моментами выйдет и после повтора
		data.settings.duo = false
		task.spawn(Hud.ask, "Setting", "duo", false)
	end
end

---------------------------------------------------------------------------
-- Карточка
---------------------------------------------------------------------------
local function stepPage(id: string): Page
	local step = Novice.of(id)
	return { id = id, text = L.t(Novice.text(id)), pic = step.pic, n = step.n, step = true, sign = step.sign, side = step.side }
end
-- Фразы после дела: откуда берутся ящики и что дала покупка.
local function after(id: string): Page?
	if id == "g_build" then
		return { id = "g_crates", text = L.t("g_crates"), pic = "crate_1", n = 4, step = false, long = 4.2 }
	elseif id == "g_up" and Hud.bought then
		local what = Hud.bought :: string
		return { id = "g_bought", text = L.t("bought_" .. what), pic = if what == "magnet" then "Magnet" elseif what == "nitro" then "s_nitro" elseif what == "tread" then "mill_2" else State.data.sled, n = 5, step = false, long = 2.9, over = true, good = true }
	end
	return nil
end
-- Слова крупно и в одну строку, карточка по их длине: пустого места справа нет. Не влезли, тогда в две.
local PX, LONG = 42, 540
local function dress(f: ImageLabel, p: Page)
	local px = Ui.fitpx(p.text, LONG, PX, true)
	local one = px >= 32
	px = if one then px else 32
	local wide = if one then math.ceil(Ui.wide(p.text, px) * 1.04) + 8 else LONG
	text.TextSize, text.TextWrapped = px, not one
	text.Size = UDim2.fromOffset(wide, 88)
	f.Size = UDim2.fromOffset(max(470, 122 + wide + 138), 108)
end
local function put(p: Page)
	local f = card :: ImageLabel
	page, mode, clock, age, life, seenCard = p, "in", 0, 0, 0, false
	fresh = p.step
	text.Text = p.text
	dress(f, p)
	tag.Visible, skip.Visible = p.n ~= nil, p.step
	if p.n then
		count.Text = L.t("of", p.n, Novice.LAST)
	end
	pic:Destroy()
	pic = Ui.sticker(f, p.pic, UDim2.new(1, -62, 0, 44), UDim2.fromOffset(138, 138))
	pic.Rotation = 6
	stamp.Visible = false
	Ui.paint(f, C.yellow)
	Hud.guide(true)
end

-- Где стоит карточка в эту секунду: выезд снизу с перелётом, печать, уход вниз.
local function pose()
	local f = card :: ImageLabel
	local y, turn, k = 0, 0, 1
	local over = page ~= nil and page.over == true
	local top = over or high -- над окном: строки и заголовок под ней не закрыты, выезжает сверху и уходит вверх
	if mode == "in" then
		local u = clock / 0.46
		y = 190 * (1 - spring(u, 1.5))
		turn = -3.2 * exp(-4 * u) * sin(u * 7 + 1.4)
		k = 1 + 0.05 * exp(-5 * u) * sin(u * 9)
	elseif mode == "out" or mode == "move" then
		local u = clock / 0.24
		y, turn = -14 * sin(min(1, u * 2.2) * math.pi) + 210 * u * u * u, 3 * u * u
	elseif mode == "stamp" then
		k = 1 + 0.07 * exp(-7 * max(0, clock - 0.13)) * sin(max(0, clock - 0.13) * 26) -- печать ударила, карточка вздрогнула
		turn = -1.6 * exp(-7 * max(0, clock - 0.13)) * sin(max(0, clock - 0.13) * 21)
	end
	if top then
		-- Над окном правее его заголовка. На большом экране окно ниже и уже: карточка прижата к кресту и мельче.
		local small = if over and not Ui.phone() then min(0.7, 494 / f.Size.X.Offset) else 0.8
		f.Position, k = UDim2.new(0.5, if not over then 0 elseif Ui.phone() then 196 else 474 - f.Size.X.Offset * small / 2, 0, 118 - y), k * small
	else
		f.Position = UDim2.new(0.5, 0, 1, -122 + y)
	end
	f.Rotation, size.Scale = turn, k
	local nod = if mode == "stamp" then 9 * exp(-4 * clock) * sin(clock * 15) elseif mode == "in" then -10 * exp(-3.5 * clock) * sin(clock * 12) else 0
	host.Rotation = -6 + nod + 1.2 * sin(life * 2.1)
	pic.Rotation = 6 + 2.2 * sin(life * 1.7 + 1)
	if mode == "stamp" then
		local u = clock / 0.16 -- падает крупной и впечатывается
		stamp.Visible = true
		stampSize.Scale = if u < 1 then 2.6 - 1.75 * u * u else 1 - 0.15 * exp(-9 * (clock - 0.16)) * math.cos((clock - 0.16) * 24)
		stamp.Rotation = -8 + 16 * (1 - min(1, u))
		Ui.paint(f, C.yellow:Lerp(DONE, ease((clock - 0.13) / 0.12)))
	end
end

-- Стрелка с чернильным кантом у кнопки. Тычет: медленно отходит, быстро бьёт, отскакивает.
local function arrow(): Frame
	local f = Ui.box(nil, UDim2.new(), UDim2.fromOffset(84, 84), V2(0.5, 0.5))
	f.Name, f.ZIndex = "Pointer", 20
	for i = 0, 8 do
		local a = i * math.pi / 4
		local o = if i == 8 then V2() else V2(math.cos(a), sin(a)) * 4
		Ui.pic(f, "arrow", UDim2.new(0.5, o.X, 0.5, o.Y), UDim2.fromScale(1, 1), if i == 8 then C.yellow else Ui.INK, V2(0.5, 0.5)).ZIndex = if i == 8 then 2 else 1
	end
	Ui.scale(f, 0)
	return f
end
local function point(at: GuiObject?, side: number, dt: number)
	if at ~= aimed or at and (not pointer or not pointer.Parent) then
		if pointer then
			pointer:Destroy()
		end
		pointer, aimed, aimT = nil, at, 0
		if at then
			local f = arrow()
			f.Parent = at
			pointer = f
		end
	end
	local f = pointer
	if not f then
		return
	end
	aimT += dt
	local u = aimT % 0.95 / 0.95
	local back = if u < 0.5 then ease(u / 0.5) elseif u < 0.64 then 1 - ((u - 0.5) / 0.14) ^ 2 else 0.22 * sin((u - 0.64) / 0.36 * math.pi)
	local far = 46 + 24 * back
	f.Position = UDim2.new(if side < 0 then 0 else 1, side * far, 0.5, -3)
	f.Rotation = if side < 0 then 0 else 180;
	(f:FindFirstChildOfClass("UIScale") :: UIScale).Scale = spring(aimT / 0.34, 2.4) * (1 + 0.08 * (1 - back))
end
-- Кнопка над зверем: «Погладить» или «Верхом».
local function onPet(name: string): GuiObject?
	local screen = Env.gui:FindFirstChild("YardAsk")
	local sheet = screen and screen:FindFirstChildOfClass("Frame")
	local b = if sheet and sheet.Visible then sheet:FindFirstChild(name, true) else nil
	return if b and b:IsA("GuiObject") and b.Visible then b else nil
end

-- Раз в кадр из лагеря: какой шаг и где он. fix: место не двигается, его можно показать камерой. Вернёт, ставить ли большую стрелку над местом.
function Guide.show(id: string?, at: Vector3?, dt: number, fix: boolean?): boolean
	local f = card
	if not f then
		return true -- сцена проверки строит лагерь без обучения
	end
	local free = Hud.free() and not World.indoors and not Yard.busy()
	local now = page
	local visible = now ~= nil and (free or now.over == true and Hud.window == "upgrades")
	local saddle = Env.player:GetAttribute("Mount") ~= nil
	if visible and not seenCard and now then
		high = saddle
		mode, clock, seenCard = "in", 0, true -- вернулась на экран: выезжает заново
		Sound.play(if now.good then "level" else "snow_throw", if now.good then 1 else 1.5, if now.good then 0.8 else 0.35)
	elseif not visible and seenCard then
		seenCard = false
		if mode == "out" then
			clock = 9
		end
	end
	f.Visible = visible
	clock += dt
	life += dt
	local step = if now and now.step then Novice.of(now.id) else nil
	local done = step ~= nil and step.done(State.data)
	if now and (visible or mode == "out" or not now.step) then
		age += if visible then dt else 0
		if mode == "hold" and high ~= saddle and not now.over and visible then
			mode, clock = "move", 0 -- сел или слез: сперва уходит за свой край
		elseif mode == "move" and clock >= 0.24 then
			mode, clock, high = "in", 0, saddle
			Sound.play("snow_throw", 1.5, 0.35)
		elseif mode == "in" and clock >= 0.46 and visible then
			mode, clock = if now.good then "stamp" else "hold", 0
			if now.good then
				Sound.play("land", 1.5, 0.6)
			end
		elseif mode == "stamp" and not now.good and clock >= 0.92 or mode == "hold" and now.step and not done and id ~= now.id or mode ~= "out" and mode ~= "move" and not now.step and (age > (now.long or 0) or now.id == "") then
			mode, clock = "out", 0
			if now.good and Hud.window == "upgrades" then
				Windows.close()
			end
		elseif mode == "hold" and done then
			mode, clock = "stamp", 0
			Sound.play("level")
			local word = after(now.id)
			if word then
				table.insert(queue, word)
			end
		elseif mode == "out" and clock >= 0.24 then
			page = nil
			now = nil
		end
	elseif now and now.id == "g_up" and done and Hud.window == "upgrades" then
		-- Купил в открытом окне: карточка выходит поверх окна сразу с ответом, что это дало.
		now = nil
		page = nil
		local word = after("g_up")
		if word then
			table.insert(queue, word)
		end
	end
	if not now then
		local first = queue[1]
		if first and (free or first.over) then
			put(table.remove(queue, 1) :: Page)
		elseif id and not first then
			put(stepPage(id))
		elseif ending then
			ending = false
			f.Visible = false
			Hud.guide(false)
			if free then
				Hud.duo() -- сразу после шестого шага, между ними ничего
			end
		elseif f.Visible or #queue == 0 then
			f.Visible = false
			Hud.guide(false)
		end
		now = page
		if now then
			f.Visible = false -- первый кадр новой страницы покажет следующий проход, уже из-под края
		end
	end
	if now and f.Visible then
		pose()
	end
	-- Картинка и слова зависят от зверя и ящика, а они могут появиться позже самого шага.
	if now and now.step and not done then -- сделанное остаётся на карточке теми же словами
		if age > 1 then
			for i, one in Novice.STEPS do
				reached = if one.id == now.id then max(reached, i) else reached
			end
		end
		local words = L.t(Novice.text(now.id))
		if text.Text ~= words then
			text.Text = words
		end
	end
	local ready = now ~= nil and (mode == "hold" or mode == "in" and clock > 0.3) and not done
	-- Нужная кнопка.
	local button: GuiObject?, side = nil, 1
	if now and ready then
		if now.id == "g_up" and Hud.window == "upgrades" then
			button, side = Hud.leadButton, -1
		elseif free and now.id == "g_pet" then
			-- ждёт ласки: большая. Гуляет: большая «Верхом», рядом маленькая «Погладить»
			button, side = onPet("pet"), 1
			if not button then
				button, side = onPet("PetHim"), -1
			end
		elseif free and now.id == "g_mount" and Env.player:GetAttribute("Mount") == nil then
			button, side = onPet("PetHim"), -1
		elseif free and now.sign then
			button, side = Hud.sign(now.sign), now.side or 1
		end
	end
	Hud.roof(if now and visible and (high or saddle) and not now.over then 124 else 0)
	point(if button and button.Visible then button else nil, side, dt)
	Hud.aim = if now and ready and now.id == "g_up" then "upgrades" else nil
	local body = Env.player.Character and Env.player.Character:FindFirstChildOfClass("Humanoid")
	local walking = body ~= nil and body.MoveDirection.Magnitude > 0.1
	-- Коротко показать, где это. Кто уже идёт сам, тому не мешаем.
	if fresh and free and ready and age > 0.5 then
		fresh = false
		local root = body and body.RootPart
		if at and fix and root and (root.Position - at).Magnitude > 26 and not walking and not Env.test then
			local eye = at + V3(if at.X < 0 then 34 else -34, 16, 26)
			look = { t = 0, from = Env.camera().CFrame, to = CFrame.lookAt(eye, at - V3(0, 5, 0)) }
		end
	end
	local view = look
	if view then
		view.t += dt
		-- Пошёл сам или открыл окно: камеру не держим.
		if not free or view.t > LOOK or view.t > 0.5 and walking then
			stopLook()
		else
			local cam = Env.camera()
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = view.from:Lerp(view.to, ease(min(view.t, LOOK - view.t) / 0.85))
		end
	end
	return if id then now ~= nil and now.id == id and ready and free else #queue == 0 and now == nil
end

---------------------------------------------------------------------------
-- Первый раз доступно новое: одна карточка с объяснением
---------------------------------------------------------------------------
type News = { id: string, pic: string, color: Color3, window: string, ready: (any) -> boolean }
local known = 0 -- сколько миров было открыто, когда об этом сказали в последний раз.
local start = 1 -- из какого мира можно было начинать, когда об этом сказали в последний раз
local NEWS: { News } = {
	-- Доехал до мира сам: теперь можно начинать оттуда. После перерождения снова, когда «Скорости» хватит.
	{ id = "g_start", pic = "leaf_pangolin.normal", color = C.leaf, window = "tracks", ready = function(data)
		local from = Zones.from(data.speed, data.best)
		start = math.min(start, from)
		return from > start
	end },
	-- Хватило «Скорости»: ворота открыты, но доехать до них надо самому.
	{ id = "g_world", pic = "leaf_pangolin.normal", color = C.leaf, window = "tracks", ready = function(data)
		return data.world > math.max(known, Zones.indexAt(data.best))
	end },
	{ id = "g_potion", pic = "potion_speed", color = C.violet, window = "potions", ready = function(data)
		return (data.items.potion_speed or 0) + (data.items.potion_coins or 0) + (data.items.potion_luck or 0) > 0
	end },
	{ id = "g_fuse", pic = "moss_shoebill.gold", color = C.violet, window = "pets", ready = function(data)
		local have: { [string]: number } = {}
		for _, pet in data.pets do
			local key = `{pet.s}:{pet.m}`
			have[key] = (have[key] or 0) + 1
			if have[key] >= 4 and PetData.after(pet.m) then
				return true
			end
		end
		return false
	end },
	{ id = "g_rebirth", pic = "tuft", color = C.red, window = "rebirth", ready = function(data)
		return Balance.canRebirth(data.speed, data.best, data.rebirths)
	end },
	{ id = "g_trade", pic = "stall", color = C.orange, window = "trade", ready = function(data)
		return data.runs >= 5
	end },
}
local box: ImageLabel? = nil
local offered = -1 -- на каком счёте перерождений карточка уже выходила в этот вход
local rest = 0 -- раньше этого времени следующая карточка не выходит

function Guide.closeNews()
	if box then
		box:Destroy()
		box = nil
		Hud.quiet(Hud.window ~= nil)
	end
end

function Guide.news(id: string)
	for _, news in NEWS do
		if news.id == id then
			Guide.closeNews()
			local f = Ui.sheet(layer, if Ui.phone() then UDim2.fromScale(0.5, 0.54) else UDim2.new(0.5, 74, 0.5, 0), UDim2.fromOffset(720, 360), nil, news.color, math.min(1.5, Ui.fill(780, 460)))
			f.Name = "News"
			box = f
			Hud.quiet(true)
			local data = State.data
			local world = if id == "g_world" then Zones.list[data.world] elseif id == "g_start" then Zones.list[Zones.from(data.speed, data.best)] else nil
			Ui.sticker(f, if world then "w_" .. world.id else news.pic, UDim2.fromOffset(170, 160), UDim2.fromOffset(360, 360)).Rotation = -5
			-- У нового мира в заголовке его имя.
			local title = if world then L.t("z_" .. world.id) else L.t(id)
			local info = if id == "g_rebirth" then L.t("g_rebirth_d", L.num(Balance.rebirthMult(State.data.rebirths + 1))) else L.t(id .. "_d")
			Ui.title(f, title, UDim2.fromOffset(326, 44), Ui.fitpx(title, 350, 52, true))
			Ui.text(f, info, UDim2.fromOffset(326, 108), UDim2.fromOffset(364, 132), if Ui.wide(info, 31) > 364 * 3.4 then 24 elseif Ui.wide(info, 38) > 364 * 2.5 then 31 else 38, { align = LEFT, wrap = true, top = true })
			Ui.button(f, L.t(if id == "g_start" then "world_go" elseif world then "go" else "g_look"), UDim2.new(1, -36, 1, -36), UDim2.fromOffset(354, 78), C.green, function()
				Guide.closeNews()
				if world and Hud.run_ then
					Hud.run_()
				else
					Windows.open(news.window)
				end
			end, { anchor = V2(1, 1), px = 34 })
			local close = Ui.button(f, "", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(70, 75), C.yellow, Guide.closeNews, { anchor = V2(0.5, 0.5), pic = "octo" })
			Ui.pic(close.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(34, 34), Ui.INK, V2(0.5, 0.5))
			close.frame.Name, close.frame.Rotation = "Close", 6
		end
	end
end

-- Каждый кадр, и в заезде тоже. Поверх карточки нового открыли окно или уехали: она уходит.
local stage = 0
function Guide.update(dt: number)
	local data = State.data
	if data then
		local now = page
		local on = learner(data) or now ~= nil and now.n ~= nil
		Hud.learn(on)
		Yard.brief = on -- первое поглаживание короткой сценой
		stage = if not on then 0 elseif now and now.n then max(stage, now.n) else stage
		if Hud.step ~= stage then
			Hud.step = stage
			Hud.friends()
		end
		Novice.update(if now and now.step then now.id else nil, Hud.free() and not World.indoors, dt)
		-- Подсказка об упряжке: послушался, строка уходит.
		if now and now.id == "g_team" and Hud.window == "pets" then
			now.long = 0
		end
	end
	if box and (Hud.window or not Hud.home()) then
		Guide.closeNews()
	end
	-- Внизу карточка лежит под кнопками лагеря (1): уходя, она ныряет за «Старт». Над окном и с новостью лист выше окон (4).
	Ask.low = if card and card.Visible and not high and not (page and page.over) then 250 else 162 -- кнопка у зверя не ложится на карточку
	local screen = layer.Parent :: ScreenGui
	screen.DisplayOrder = if box or page and page.over then 5 else 0
end

-- Упряжка: пустое место при свободном звере или свободный сильнее того, кто в ней.
local function team(data: any): string?
	local spare, weak = 0, math.huge
	for uid, pet in data.pets do
		local power = PetData.power(pet.s, pet.m, pet.x, pet.g)
		if table.find(data.team, uid) then
			weak = min(weak, power)
		else
			spare = max(spare, power)
		end
	end
	return if spare == 0 then nil elseif #data.team < data.slots then "tip_room" elseif spare > weak then "tip_team" else nil
end

-- Раз в секунду, когда игрок свободен в лагере. true: карточка вышла.
function Guide.tick(): boolean
	local data = State.data
	if page or not data or learner(data) then
		return false
	end
	if not has(data, "g_team") and team(data) then
		mark("g_team")
		table.insert(queue, { id = "g_team", text = L.t(team(data) :: string), pic = "storm_wolf.normal", step = false, long = 12, sign = "m_pets" })
		return true
	end
	for _, news in NEWS do
		-- Перерождение предлагаем каждый раз, когда оно готово: без напоминания о нём забывают.
		local again = news.id == "g_rebirth" and offered ~= data.rebirths or news.id == "g_world" or news.id == "g_start"
		-- О мире, до которого только что доехал, говорим сразу.
		if (os.clock() >= rest or news.id == "g_start") and (again or not has(data, news.id)) and news.ready(data) then
			rest = os.clock() + 90
			if news.id == "g_start" then
				start = Zones.from(data.speed, data.best)
				Sound.play("win")
			elseif news.id == "g_world" then
				known = data.world
				Sound.play("win")
			elseif again then
				offered = data.rebirths
			end
			if news.id ~= "g_start" and news.id ~= "g_world" then
				mark(news.id)
			end
			Guide.news(news.id)
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Окно «Как играть»
---------------------------------------------------------------------------
local CARDS: { { any } } = {
	{ "how_egg", "egg_snow", C.blue }, { "how_pull", "frost_mammoth.normal", C.violet }, { "how_speed", "mill_2", C.orange }, { "how_drill", "sun_lion.normal", C.red },
	{ "how_sled", "sled_husky", C.leaf }, { "how_far", "yeti_king.normal", C.slate }, { "how_fuse", "crystal_dragon.gold", C.pink }, { "how_over", "tuft", C.gold },
}
local function manual(b: Frame)
	local small = Ui.phone() -- карточка ниже, картинка меньше, чтобы не лезла под слова
	for i, row in CARDS do
		local x, y = (i - 1) % 4, (i - 1) // 4
		local f = Ui.panel(b, UDim2.new(x / 4, 4, y / 2, -38 * y), UDim2.new(0.25, -8, 0.5, -46), row[3])
		Ui.rays(f, UDim2.fromScale(0.5, 0.4), 0.2)
		Ui.sticker(f, row[2], if small then UDim2.new(0.5, 0, 0, 36) else UDim2.new(0.5, 0, 0, 62), if small then UDim2.fromOffset(108, 108) else UDim2.fromOffset(156, 156))
		Ui.text(f, L.t(row[1]), UDim2.new(0, 12, 1, -70), UDim2.new(1, -24, 0, 58), 20, { wrap = true })
	end
	Ui.button(b, L.t("how_again"), UDim2.new(0.5, 0, 1, 4), UDim2.fromOffset(360, 68), C.green, Guide.again, { anchor = V2(0.5, 1), px = 28 })
end

function Guide.init()
	layer = Ui.screen("Guide", 5) -- выше окон (4); карточка внизу сама уходит под кнопки лагеря (pose)
	known, start = State.data.world, Zones.from(State.data.speed, State.data.best)
	-- Ведущий держит карточку снизу, вплотную к кнопке заезда.
	local f = Ui.panel(layer, UDim2.new(0.5, 0, 1, -122), UDim2.fromOffset(640, 108), C.yellow, V2(0.5, 1))
	card = f
	f.Name, f.Visible = "GuideCard", false
	size = Ui.scale(f)
	host = Ui.sticker(f, "frost_jerboa.normal", UDim2.fromOffset(52, 34), UDim2.fromOffset(160, 160))
	text = Ui.text(f, "", UDim2.fromOffset(122, 8), UDim2.fromOffset(350, 84), 27, { align = LEFT, color = Ui.INK, wrap = true })
	pic = Ui.sticker(f, "nest", UDim2.new(1, -62, 0, 44), UDim2.fromOffset(138, 138))
	tag = Ui.panel(f, UDim2.fromOffset(126, -16), UDim2.fromOffset(84, 34), C.ink, nil, "chip")
	tag.Rotation = -3
	count = Ui.text(tag, "", UDim2.new(), UDim2.new(1, 0, 1, -5), 19)
	skip = Ui.button(f, L.t("skip"), UDim2.new(1, -128, 0, -18), UDim2.fromOffset(130, 42), C.slate, Guide.skip, { anchor = V2(1, 0), px = 19 }).frame
	skip.Name = "Skip"
	stamp = Ui.panel(f, UDim2.new(1, -62, 0, 46), UDim2.fromOffset(92, 94), C.green, V2(0.5, 0.5), "octo")
	stamp.Name, stamp.ZIndex, stamp.Visible = "Stamp", 6, false
	Ui.pic(stamp, "check", UDim2.new(0.5, 0, 0.5, -4), UDim2.fromOffset(58, 58), nil, V2(0.5, 0.5))
	stampSize = Ui.scale(stamp)
	Windows.add("guide", "frost_jerboa.normal", C.green, C.cyan, manual)
end

return Guide
