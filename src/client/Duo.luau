--!strict
-- «С другом веселее»: пять моментов настоящей игры, где друг помогает, во весь экран. Каждый идёт 4–6 секунд живыми моделями в самом мире (DuoFilm),
-- рядом с лагерем его нет: сцены стоят далеко. Видно один момент, следующий достраивается, пока идёт этот, поэтому смена без ожидания.
-- Внизу пять картинок: какой идёт сейчас, по нажатию любой. Закрыть можно сразу после первого момента.
-- Само выходит один раз после первого заезда. Пока окно открыто, персонаж стоит, кнопок лагеря нет.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Workspace = game:GetService("Workspace")
local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Loading"))
local Build = require(script.Parent.Build)
local Deal = require(script.Parent.Deal)
local DrillHud = require(script.Parent.DrillHud)
local DuoFilm = require(script.Parent.DuoFilm)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

local Duo = {}
local C, V2, MID = Ui.C, Vector2.new, Vector2.new(0.5, 0.5)
local CLIPS = { { "invite", C.blue, "sled_husky" }, { "throw", C.cyan, "yeti_king.normal" }, { "bat", C.green, "forest_leshy.normal" }, { "swap", C.violet, "crystal_dimetrodon.normal" }, { "save", C.red, "inferno_dragon.normal" } } :: { any }
local FAR = Vector3.new(20000, 0, 20000) -- сцены стоят здесь, через GAP друг от друга
local GAP = 3000
local LEAST, MOST = 0.0015, 0.006 -- сколько секунд кадра можно тратить на сборку: десятая часть кадра, на медленном телефоне больше, иначе строилось бы полминуты
local DOWN, UP = 0.16, 0.26 -- смена момента: экран закрывается и открывается
local HIT = 0.55 -- рукавица жмёт «Позвать друга», и друг появляется

local layer: Frame
local sheet: any = nil
local after: (() -> ())? = nil
local films: { [number]: any } = {}
local loading, failed = false, false

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Сборка заранее
---------------------------------------------------------------------------
local function make(i: number, breathe: (() -> ())?)
	films[i] = DuoFilm.new(CLIPS[i][1], Workspace, CFrame.new(FAR + Vector3.new(GAP * (i - 1), 0, 0)), breathe)
end
-- Моменты один за другим: скачать и собрать по кусочкам. Первый до окна, остальные, пока оно идёт.
local function prepare(all: boolean)
	if loading then
		return
	end
	loading, failed = true, false
	task.spawn(function()
		local since, budget = os.clock(), LEAST
		local function breathe()
			if os.clock() - since > budget then
				budget = math.clamp(task.wait() * 0.1, LEAST, MOST)
				since = os.clock()
			end
		end
		for i = 1, if all then #CLIPS else 1 do
			if films[i] then
				continue
			elseif all and not sheet then
				break -- окно уже закрыли
			end
			local art = DuoFilm.art(CLIPS[i][1])
			Loading.now(art, 60)
			if not Loading.has(art) then
				failed = true
				break -- не скачалось: до этого места и покажем
			end
			since = os.clock()
			make(i, breathe)
		end
		loading = false
		if sheet and not all then
			prepare(true)
		elseif not sheet and (State.data.settings.duo == true or films[2]) then
			Duo.drop() -- окно успели закрыть
		end
	end)
end
-- Качаем и собираем заранее, пока игрок едет.
function Duo.load()
	if not Env.test and not films[1] and State.data.settings.duo ~= true and State.data.runs >= 1 then
		prepare(false)
	end
end
function Duo.drop()
	if loading then
		return -- достроит и уберёт сам
	end
	for _, film in films do
		film:destroy()
	end
	table.clear(films)
end

---------------------------------------------------------------------------
-- Окно
---------------------------------------------------------------------------
-- Камера, свет и кнопки лагеря на место. quick: игрок уже занят другим, камерой и кнопками распоряжаются там.
local function finish(quick: boolean)
	sheet.root:Destroy()
	sheet = nil
	World.stage, Env.stage = nil, false
	Build.steer(true)
	if not quick then
		local cam = Env.camera()
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		Hud.show(true)
	elseif not Hud.training then -- заезд поставит свою камеру сам, а если его не будет, она вернётся к игроку
		Env.camera().CameraType = Enum.CameraType.Custom
	end
	Duo.drop()
end
function Duo.close()
	if sheet then
		finish(false)
	end
end
function Duo.open(): boolean
	return sheet ~= nil
end
local function leave()
	if sheet and not sheet.out then
		sheet.out = 0
	end
end
-- Перейти к моменту i: сперва экран закрывается.
local function go(i: number)
	if sheet and not sheet.to and not sheet.out then
		sheet.to, sheet.cover = i, 0
	end
end
-- Какой следующий. Ещё не достроен: этот идёт ещё раз, а не белый экран. Не скачался: снова первый.
local function following(i: number): number
	local n = i % #CLIPS + 1
	return if films[n] then n elseif failed then 1 else i
end

-- Картинка нажата. Ещё не достроена: ничего.
function Duo.pick(i: number)
	if films[i] then
		go(i)
	end
end
-- Позвать прямо сейчас. Друг уже здесь: сразу зов в сани или выбор, начатый заезд отменяется, иначе он уехал бы без друга.
-- Никого нет или он вышел, пока окно открыто: приглашение Roblox. Звать нельзя совсем: кнопка просто закрывает окно.
function Duo.ask()
	local kind = Hud.mate and Hud.mate()
	if Hud.friend_ and (kind == "one" or kind == "many") then
		after = nil
		Duo.close()
		Hud.friend_()
		return
	elseif Hud.friend_ and kind then
		Hud.friend_()
	elseif Hud.invite then
		Hud.invite()
	end
	leave()
end

local function build(): any
	local size, view = layer.Size, Env.view()
	local W, H = view.X * size.X.Scale, view.Y * size.Y.Scale -- в точках окна
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "Duo", true
	local self: any = { view = view, size = size, root = root, i = 0, t = 0, cards = {}, seen = 0, hand = nil }
	local cell, edge = 92, 32
	local y = H - edge - cell / 2
	self.wide = W - 2 * edge
	self.words = Ui.box(root, UDim2.fromOffset(edge, y - cell / 2 - 74), UDim2.fromOffset(self.wide, 60))
	self.slide = self.words.Position
	for i, clip in CLIPS do
		local b = Ui.button(root, "", UDim2.fromOffset(edge + cell / 2 + (i - 1) * (cell + 12), y), UDim2.fromOffset(cell, cell), clip[2], function()
			Duo.pick(i)
		end, { anchor = MID })
		b.frame.Name = "Moment" .. i
		Ui.sticker(b.frame, clip[3], UDim2.new(0.5, 0, 0.5, -4), UDim2.fromOffset(cell * 0.82, cell * 0.82), MID)
		-- Полоска под картинкой: сколько момента прошло.
		local rail = Ui.new("Frame", { Name = "Rail", AnchorPoint = V2(0.5, 1), BackgroundColor3 = Ui.INK, BorderSizePixel = 0, Position = UDim2.new(0.5, 0, 1, 16), Size = UDim2.fromOffset(cell - 10, 9) }, b.frame)
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, rail)
		local fill = Ui.new("Frame", { BackgroundColor3 = C.yellow, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 0, 1, -4) }, rail)
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
		self.cards[i] = { frame = b.frame, scale = b.scale, rail = rail, fill = fill }
	end
	local call = Hud.mate and Hud.mate() ~= nil or Hud.invite ~= nil
	local text, wide = L.t(if call then "duo_call" else "duo_ok"), 330
	local big = Ui.button(root, text, UDim2.fromOffset(W - edge - wide / 2, y), UDim2.fromOffset(wide, 96), C.green, Duo.ask, { px = Ui.fitpx(text, wide - 50, 40, true), anchor = MID })
	big.frame.Name = "Call"
	self.call, self.calls = big, call
	if call then
		self.hand = DrillHud.mitten(root)
		self.hand.ZIndex, self.hand.Visible = 6, false
		self.palm = V2(W - edge - wide * 0.38, y + 6)
	end
	self.cross = Deal.close(root, UDim2.new(1, -62, 0, 62), leave)
	self.cross.frame.Visible = false
	self.veil = Ui.new("Frame", { Name = "Veil", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, root)
	-- Модели ещё качаются: на белом ждут сани, пустоты игрок не видит.
	self.wait = Ui.sticker(self.veil, "sled_husky", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(190, 190), MID)
	self.wait.Visible = false
	return self
end

-- Строка под моментом и какая картинка горит.
local function caption(s: any)
	s.words:ClearAllChildren()
	local text = L.t("duo_" .. CLIPS[s.i][1])
	Ui.title(s.words, text, UDim2.new(), Ui.fitpx(text, s.wide, 54, true))
	for k, card in s.cards do
		card.frame.ZIndex = if k == s.i then 3 else 2
	end
end
local function begin(i: number)
	local s = sheet
	if films[s.i] and s.i ~= i then
		films[s.i]:show(false)
	end
	films[i]:show(true)
	s.i, s.t, s.spray, s.to, s.pop = i, 0, true, nil, 0
	World.stage = films[i]:light()
	caption(s)
end
-- Телефон повернули или растянули окно: кнопки встают заново, момент идёт дальше с того же места.
local function relay()
	local old = sheet
	local s = build()
	for _, k in { "i", "t", "pop", "seen", "to", "cover", "lift", "out", "spray" } do
		s[k] = old[k]
	end
	s.cross.frame.Visible = old.cross.frame.Visible
	s.veil.BackgroundTransparency = old.veil.BackgroundTransparency
	old.root:Destroy()
	sheet = s
	if s.i > 0 then
		caption(s)
	end
end

-- done: что начать, когда окно закроют. again: игрок открыл его сам, закрыть можно сразу.
function Duo.show(done: (() -> ())?, again: boolean?)
	if sheet then
		return
	end
	after = done
	if Env.test then
		for i = 1, #CLIPS do
			if not films[i] then
				make(i)
			end
		end
	end
	Env.stage = true
	Hud.hush()
	Hud.show(false)
	Build.steer(false)
	sheet = build()
	sheet.cross.frame.Visible = again == true
	sheet.to, sheet.cover = 1, DOWN
	if not Env.test then
		prepare(true)
		Sound.play("whoosh", 0.9, 0.5)
	end
end

-- Окно на dt вперёд.
function Duo.step(dt: number)
	if not sheet then
		return
	elseif sheet.view ~= Env.view() or sheet.size ~= layer.Size then
		relay()
	end
	local s = sheet
	local cam = Env.camera()
	if s.out then
		s.out += dt
		s.veil.BackgroundTransparency = 1 - smooth(s.out / DOWN)
		if s.out >= DOWN then
			local run = after
			after = nil
			finish(false)
			if run then
				run()
			end
			return
		end
	elseif s.to then
		s.cover += dt
		s.veil.BackgroundTransparency = 1 - smooth(s.cover / DOWN)
		s.wait.Visible = s.cover > 0.5
		s.wait.Rotation = 7 * math.sin(s.cover * 4.5)
		if s.cover >= DOWN and films[s.to] then
			s.wait.Visible = false
			begin(s.to)
			s.lift = -0.08 -- под белым: модели момента встают на свои места
		elseif s.cover >= DOWN and failed and not films[s.to] then
			s.to = if films[1] then 1 else nil
			if not s.to then
				s.out = 0 -- не скачалось ничего
			end
		end
	elseif s.lift then
		s.lift += dt
		s.veil.BackgroundTransparency = smooth(s.lift / UP)
		if s.lift >= UP then
			s.lift = nil
		end
	end
	local film = films[s.i]
	if not film then
		return
	end
	s.t += dt
	local eye, fov = film:step(s.t)
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable -- персонаж появился заново: Roblox вернул камеру ему
	end
	cam.CFrame, cam.FieldOfView = eye, fov
	film:spray(s.t, s.spray)
	s.spray = false
	for _, one in film:heard(s.t) do
		Sound.play(one[1], one[2], one[3] * 0.55)
	end
	if s.t >= film.long - DOWN and not s.to and not s.out then
		s.seen += 1
		s.cross.frame.Visible = true
		go(following(s.i))
	end
	-- Слова въезжают слева и встают.
	s.pop += dt
	local u = math.min(1, s.pop / 0.34)
	s.words.Position = s.slide + UDim2.fromOffset(-60 * (1 - u) ^ 3, 0)
	for k, card in s.cards do
		local on = k == s.i
		card.fill.Size = UDim2.new(if on then math.clamp(s.t / film.long, 0, 1) else 0, if on then -4 else 0, 1, -4)
		card.rail.Visible = on
		local want = if on then 1.1 else 0.9
		card.scale.Scale += (want - card.scale.Scale) * (1 - math.exp(-dt * 14))
	end
	-- Первый момент начинается с этой самой кнопки: рукавица подходит снизу и жмёт, друг появляется.
	if s.hand then
		local first = s.i == 1 and s.seen == 0
		local at = s.t
		s.hand.Visible = first and at < 1.15
		if first then
			local push = math.max(0, 1 - math.abs(at - HIT) / 0.13)
			local come = (1 - math.min(1, at / (HIT - 0.12))) ^ 2
			local go_ = math.max(0, at - 0.8) / 0.35
			s.hand.Position = UDim2.fromOffset(s.palm.X + come * 40, s.palm.Y + come * 110 - push * 10 + go_ * go_ * 120)
			s.call.scale.Scale = 1 - push * 0.09
		end
	end
end

-- Пора ли: обучение пройдено, свои заезды уже были, окна ещё не видел.
function Duo.due(): boolean
	local data = State.data
	return data ~= nil and Env.player:GetAttribute("Running") ~= true and (films[1] ~= nil and not loading or Env.test) and data.settings.duo ~= true and data.runs >= 1 and (data.settings.g_done == true or data.rebirths > 0)
end

function Duo.update(dt: number)
	if not sheet then
		return
	elseif Env.player:GetAttribute("Running") == true or Hud.training then
		after = nil
		finish(true) -- уже едем
	else
		Duo.step(math.min(dt, 0.1))
	end
end

function Duo.init()
	layer = Ui.screen("Duo", 6)
	-- Итог закрыт. true: окно вышло, начатое (новый заезд) продолжится после него.
	Hud.duo = function(done: any?): boolean
		if not Duo.due() then
			return false
		end
		State.data.settings.duo = true
		task.spawn(Hud.ask, "Setting", "duo", true)
		Duo.show(done)
		return true
	end
end

return Duo
