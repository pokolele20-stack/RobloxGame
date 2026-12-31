--!strict
-- Обучение самой игре: в лагере зверь ведёт по шагам «где, что нажать, зачем». Шаг закрывается делом, а не чтением.
-- Пройденное помнит сервер: дела видны по самим данным, открытые окна и конец обучения лежат в настройках.
-- Куда показывать в лагере, знает CampView: он спрашивает шаг, ставит стрелку и отдаёт место сюда, для камеры и карточки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)

local Guide = {}
local C, V2 = Ui.C, Vector2.new
local LEFT = Enum.TextXAlignment.Left

-- window: шаг закрывается, когда игрок открыл это окно; sign: какая кнопка меню туда ведёт.
type Step = { id: string, pic: string, window: string?, sign: string?, done: ((any, any) -> boolean)? }
-- Окно трассы, в которое тренировали последнего зверя.
local function drilled(data: any): number
	local n = 0
	for _, pet in data.pets do
		n = math.max(n, pet.t or 0)
	end
	return n
end
-- Второй аргумент: что было, когда обучение запустили заново. В первый раз это нули.
local STEPS: { Step } = {
	{ id = "g_nest", pic = "nest", done = function(data, was)
		return data.hatched > was.hatched
	end },
	{ id = "g_ride", pic = "sled_start", sign = "go", done = function(data, was)
		return data.runs > was.runs + 1
	end },
	{ id = "g_drill", pic = "treat", done = function(data, was)
		return drilled(data) > was.drills
	end },
	{ id = "g_team", pic = "storm_wolf.normal", window = "pets", sign = "m_pets" },
	{ id = "g_sled", pic = "sled_husky", window = "upgrades", sign = "m_up" },
	{ id = "g_trail", pic = "sign", window = "tracks", sign = "go" },
	{ id = "g_again", pic = "flag_gold", sign = "go", done = function(data, was)
		return data.runs > was.runs + 2
	end },
}
local ZERO = { hatched = 0, runs = 0, drills = 0 }
local was: any = ZERO

local layer: Frame, card: ImageLabel?, text: TextLabel, count: TextLabel, pic: ImageLabel, pointer: ImageLabel
local shown: string? = nil
local clock = 0
local look: { t: number, from: CFrame, to: CFrame }? = nil -- камера показывает место
local LOOK = 2.6
local fresh = false -- место нового шага ещё не показано: ждём, пока экран освободится
local seen = 0 -- сколько секунд карточка шага на экране
local reached = 1 -- до какого шага дошли: назад счётчик не ходит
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

-- Новичок в лагере первый раз: сначала открывает яйцо, потом говорим, хочет ли он обучение.
local asking = false
local function fresher(data: any): boolean
	return not has(data, "g_ask") and data.runs <= 1 and (data.hatched > 0 or #data.nests == 0)
end

-- Шаг, который сейчас идёт. can: можно ли его сделать прямо сейчас (все звери устали, яиц нет: шаг пропускается).
function Guide.now(data: any, can: (string) -> boolean): string?
	-- Кто уже начинал заново, игру знает: ему обучение только по кнопке.
	if has(data, "g_done") then
		return nil
	elseif was == ZERO and data.rebirths > 0 then
		mark("g_done") -- без отметки у него навсегда пропадали снежки и кнопка меню
		return nil
	end
	if fresher(data) then
		return nil -- сначала сам решает, проходить ли
	elseif not has(data, "g_ask") and data.runs <= 1 then
		return if can("g_nest") then "g_nest" else nil -- до вопроса ведём только к первому яйцу
	end
	for i, step in STEPS do
		local done = i < reached or if step.done then step.done(data, was) else has(data, step.id)
		if not done and can(step.id) then
			return step.id
		end
	end
	mark("g_done")
	return nil
end

function Guide.active(): boolean
	return shown ~= nil
end
function Guide.on(id: string): boolean
	return shown == id
end

local function stopLook()
	if look then
		look = nil
		Env.camera().CameraType = Enum.CameraType.Custom
	end
end

function Guide.skip()
	mark("g_done")
	Guide.show(nil, nil, 0)
end

-- Раз в секунду, когда новичок свободен в лагере. true: окно с вопросом вышло.
function Guide.ask(): boolean
	local data = State.data
	if not data or has(data, "g_done") or data.rebirths > 0 or not fresher(data) then
		return false
	end
	asking = true
	Windows.open("guide")
	return true
end

-- Ещё раз с начала: сделанное раньше не считается.
function Guide.again()
	mark("g_ask")
	if asking then
		asking = false
		Windows.close()
		return
	end
	local data = State.data
	Windows.close()
	was = { hatched = data.hatched, runs = data.runs - 1, drills = drilled(data) }
	reached = 1
	for _, key in { "g_done", "g_team", "g_sled", "g_trail", "duo" } do -- duo: окно «Вдвоём» выйдет и после повтора
		sent[key] = nil
		if data.settings[key] then
			data.settings[key] = false
			task.spawn(Hud.ask, "Setting", key, false)
			task.wait(0.4)
		end
	end
end

local function stepOf(id: string): (Step, number)
	for i, step in STEPS do
		if step.id == id then
			return step, i
		end
	end
	error(id)
end

-- Раз в кадр из лагеря: какой шаг и где он. nil: карточка прячется.
function Guide.show(id: string?, at: Vector3?, dt: number)
	if not card then
		return -- сцена проверки строит лагерь без обучения
	end
	clock += dt
	if id ~= shown then
		stopLook()
		shown, fresh, seen = id, id ~= nil, 0
		Hud.guide(id ~= nil)
		if id then
			local step, i = stepOf(id)
			text.Text, count.Text = L.t(id), L.t("of", i, #STEPS)
			text.TextSize = if Ui.wide(text.Text, 27) > 390 * 1.9 then 23 else 27
			pic:Destroy()
			pic = Ui.sticker(card, step.pic, UDim2.new(1, -62, 0, 44), UDim2.fromOffset(138, 138))
			pic.Rotation = 6
			if i > 1 then
				Sound.play("level")
			end
			if not Env.test then
				local s = card:FindFirstChildOfClass("UIScale") or Ui.scale(card)
				s.Scale = 0.7
				Ui.tween(s, 0.3, { Scale = 1 })
			end
		end
	end
	local free = Hud.free() and not World.indoors
	card.Visible = shown ~= nil and free
	local step = if shown then stepOf(shown) else nil
	-- Нужная кнопка: стрелка сбоку от неё.
	local sign = if step and step.sign and free then Hud.sign(step.sign) else nil
	pointer.Visible = sign ~= nil
	Hud.aim = if sign and step then step.window else nil
	if sign then
		pointer.Parent, pointer.Position = sign, UDim2.new(1, 12 + math.abs(math.sin(clock * 4)) * 18, 0.5, 0)
	end
	if step and step.window and Hud.window == step.window then
		mark(step.id)
	end
	local body = Env.player.Character and Env.player.Character:FindFirstChildOfClass("Humanoid")
	local walking = body ~= nil and body.MoveDirection.Magnitude > 0.1
	if shown and free then
		seen += dt
		if seen > 1 then
			reached = math.max(reached, select(2, stepOf(shown)) :: number)
		end
		-- Коротко показать, где это. Кто уже идёт сам, тому не мешаем.
		if fresh and seen > 0.4 then
			fresh = false
			if at and not walking and not Env.test then
				local eye = at + Vector3.new(if at.X < 0 then 34 else -34, 16, 26)
				look = { t = 0, from = Env.camera().CFrame, to = CFrame.lookAt(eye, at - Vector3.new(0, 5, 0)) }
			end
		end
	end
	local now = look
	if now then
		now.t += dt
		-- Пошёл сам или открыл окно: камеру не держим.
		if not free or now.t > LOOK or now.t > 0.5 and walking then
			stopLook()
		else
			local k = math.min(1, now.t / 0.7, (LOOK - now.t) / 0.7)
			local cam = Env.camera()
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = now.from:Lerp(now.to, k * k * (3 - 2 * k))
		end
	end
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

-- Поверх карточки открыли окно или уехали: она уходит.
function Guide.update()
	-- Закрыл вопрос крестом: это тоже отказ.
	if asking and Hud.window ~= "guide" then
		asking = false
		Guide.skip()
	end
	if box and (Hud.window or not Hud.home()) then
		Guide.closeNews()
	end
end

-- Раз в секунду, когда игрок свободен в лагере. true: карточка вышла.
function Guide.tick(): boolean
	local data = State.data
	if shown or not data or not has(data, "g_done") and data.rebirths == 0 then
		return false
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
-- Вопрос новичку: две картинки, читать нечего.
local function question(b: Frame)
	for i, row in { { "ask_show", "frost_jerboa.normal", C.green, Guide.again }, { "ask_self", "sled_start", C.blue, Windows.close } } do
		local f = Ui.panel(b, UDim2.new((i - 1) / 2, 6, 0, 0), UDim2.new(0.5, -12, 1, 0), row[3] :: Color3)
		Ui.rays(f, UDim2.fromScale(0.5, 0.4), 0.2)
		Ui.sticker(f, row[2] :: string, UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(230, 230))
		if i == 1 then
			local arrow = Ui.pic(f, "arrow", UDim2.new(0.5, 104, 0.36, 0), UDim2.fromOffset(84, 84), C.yellow, V2(0, 0.5))
			arrow.Rotation = 180
		end
		Ui.button(f, L.t(row[1] :: string), UDim2.new(0.5, 0, 1, -18), UDim2.new(1, -48, 0, 84), if i == 1 then C.yellow else C.slate, row[4] :: any, { anchor = V2(0.5, 1), px = 36 })
	end
end
local function manual(b: Frame)
	if asking then
		question(b)
		return
	end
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
	layer = Ui.screen("Guide", 3)
	known, start = State.data.world, Zones.from(State.data.speed, State.data.best)
	-- Ведущий держит карточку снизу, вплотную к кнопке заезда.
	card = Ui.panel(layer, UDim2.new(0.5, 0, 1, -122), UDim2.fromOffset(640, 108), C.yellow, V2(0.5, 1))
	card.Name, card.Visible = "GuideCard", false
	Ui.sticker(card, "frost_jerboa.normal", UDim2.fromOffset(52, 34), UDim2.fromOffset(160, 160)).Rotation = -6
	text = Ui.text(card, "", UDim2.fromOffset(122, 8), UDim2.fromOffset(350, 84), 27, { align = LEFT, color = Ui.INK, wrap = true })
	pic = Ui.sticker(card, "nest", UDim2.new(1, -62, 0, 44), UDim2.fromOffset(138, 138))
	local tag = Ui.panel(card, UDim2.fromOffset(126, -16), UDim2.fromOffset(84, 34), C.ink, nil, "chip")
	tag.Rotation = -3
	count = Ui.text(tag, "", UDim2.new(), UDim2.new(1, 0, 1, -5), 19)
	local skip = Ui.button(card, L.t("skip"), UDim2.new(1, -128, 0, -18), UDim2.fromOffset(130, 42), C.slate, Guide.skip, { anchor = V2(1, 0), px = 19 })
	skip.frame.Name = "Skip"
	pointer = Ui.pic(layer, "arrow", UDim2.new(), UDim2.fromOffset(84, 84), C.yellow, V2(0, 0.5))
	pointer.Name, pointer.Rotation, pointer.Visible = "Pointer", 180, false
	Windows.add("guide", "frost_jerboa.normal", C.green, C.cyan, manual)
end

return Guide
