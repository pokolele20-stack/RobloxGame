--!strict
-- Предложение зверя за Robux. Весь экран это его мир: зверь вбегает, показывает способности, вещи набора падают к его ногам.
-- Само выходит в лагере после итога заезда, не раньше леса и не чаще раза в день. Крестик и цена работают с первого кадра.
-- Движение идёт по часам окна (update), а не по твинам: в записи и в игре оно одинаковое.
-- Что лежит в наборе, сказано в shared/Packs, сценки способностей живут в Stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local PetData = require(Shared:WaitForChild("PetData"))
local Packs = require(Shared:WaitForChild("Packs"))
local Products = require(Shared:WaitForChild("Products"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local Goods = require(script.Parent.Goods)
local Deal = require(script.Parent.Deal)
local Hatch = require(script.Parent.Hatch)

local Offer = {}
local C, V2 = Ui.C, Vector2.new
local LEFT, MID = Enum.TextXAlignment.Left, V2(0.5, 0.5)
local REST = 1.5 -- сколько зверь отдыхает между способностями
local LONGER = 5 -- и сколько после той, которую попросил сам игрок
local COUNT = { 1.25, 2.05 } -- когда растёт главное число

local layer: Frame, safe: Frame
local sheet: any = nil
local seen, today = nil :: number?, false -- на каком заезде вошёл, предлагали ли сегодня
local had: { [string]: number }? = nil -- сколько наборов куплено на прошлом кадре

---------------------------------------------------------------------------
-- Окно
---------------------------------------------------------------------------
local function build(pack: Packs.Pack, data: any): any
	local size = layer.Size
	local view = Env.view()
	local W, H = view.X * size.X.Scale, view.Y * size.Y.Scale -- в точках окна
	local top = safe.Position.Y.Offset
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "Offer", true
	local tight = W < 1240
	local left, side = if tight then 290 else 312, if tight then 384 else 420
	local edge = W - 40 - side -- где начинается правый столбик
	local things = Goods.inside(data, pack)
	local step = math.min(172, (edge - 44) / #things)
	local px = math.min(136, step - 12)
	local ground = H - px * 0.5 - 70 -- середина наклеек у ног
	local mid = (36 + left + edge) / 2 -- середина места для зверя
	local stage = Stage.new(root, UDim2.new(), UDim2.fromScale(1, 1), pack, { at = mid / W, foot = (ground - px * 0.28) / H, room = V2((edge - left - 36) * 1.22 / W, (ground - px * 0.28 - 34) / H), aspect = W / H })
	local self: any = { root = root, pack = pack, stage = stage, t = 0, parts = {}, skills = {}, turn = 0, wait = 0.35 }

	-- o появляется в секунду at. from: откуда летит. note: какой звук и какой высоты.
	local function part(o: GuiObject, at: number, scale: UIScale?, from: Vector2?, note: { any }?)
		local s = scale or Ui.scale(o)
		s.Scale = 0
		table.insert(self.parts, { o = o, s = s, at = at, from = from, to = V2(o.Position.X.Offset, o.Position.Y.Offset), note = note })
	end

	-- Слева что он умеет. Нажал на подпись: зверь показывает именно её.
	local y = math.max(top + 12, H * 0.5 - 250)
	for i, skill in pack.skills do
		local text = L.name(skill)
		local b = Ui.button(root, text, UDim2.fromOffset(36, y + 44 + (i - 1) * 104), UDim2.fromOffset(left, 90), Ui.INK, function()
			Offer.ask(i)
		end, { px = Ui.fitpx(text, (left - 116) * 1.75, 28), align = LEFT, anchor = V2(0, 0.5), quiet = true, pic = "plank" })
		b.frame.Name = "Skill" .. i
		b.label.Position, b.label.Size, b.label.TextWrapped = UDim2.fromOffset(100, 0), UDim2.new(1, -110, 1, 0), true
		local pic = Ui.sticker(b.frame, skill.pic, UDim2.fromOffset(44, 40), UDim2.fromOffset(98, 98))
		pic.Rotation = -7
		self.skills[i] = { b = b, pic = pic, k = 0, act = skill.act }
		part(b.frame, 0.25 + i * 0.09, b.scale)
	end

	-- Справа кто это, во сколько раз быстрее станет команда, сколько стоит.
	local right = Ui.box(root, UDim2.fromOffset(edge, 0), UDim2.new(0, side, 1, 0))
	local rank = PetData.pets[pack.pet].rarity
	local tag = Ui.tag(right, L.name(PetData.RARITY[rank]), UDim2.fromOffset(0, 24), 24, Ui.RANK[rank], nil, -3)
	part(tag, 0.1)
	local few = Products.products[pack.key].count ~= nil -- первым покупателям дешевле: вместо редкости видно, сколько осталось
	if few then
		part(Deal.left(right, pack.key, UDim2.fromOffset(0, 24), 24, -3, tag), 0.1)
	end
	local name = L.name(pack)
	local big = Ui.fitpx(name, side - 104, 88, true)
	Ui.title(right, name, UDim2.fromOffset(0, 80), big)
	local after = 80 + big * 1.05
	if pack.key == "DomePack" then
		local only, wave = Deal.only(right, UDim2.fromOffset(side / 2, after + 40), side, -2)
		self.wave = wave
		part(only, 0.18, nil, nil, { "land", 1.5 })
	else
		part(Ui.tag(right, L.t("pack_only"), UDim2.fromOffset(0, after + 8), 23, C.violet, nil, 2), 0.18)
	end

	local boost = Goods.boost(data, pack)
	local strong = boost.times >= 1.05 -- у того, чьё ложе и так полно сильнейших, вместо «×1» стоит скорость набора
	local floor = H - 40 - 116 -- верх кнопки
	local bars = if strong then 118 else 0
	local plateHigh = 156
	local plateY = (after + (if self.wave then 74 else 60) + floor - bars) / 2
	local plate = Ui.panel(right, UDim2.fromOffset(side / 2, plateY), UDim2.fromOffset(side, plateHigh), C.red, MID, "card")
	plate.Rotation, plate.Name = -2, "Times"
	local function count(n: number): string
		return if strong then "×" .. L.dec(n, if boost.times < 10 then 1 else 0) else "+" .. L.num(n)
	end
	local last = if strong then boost.times else Goods.hour(data, pack)
	local word = if strong then L.t("pack_faster") else L.t("u_speed")
	local wide = math.min(Ui.wide(count(last), 104) + 26, side * 0.62)
	local number = Ui.text(plate, count(if strong then 1 else 0), UDim2.fromOffset(20, 0), UDim2.new(0, wide, 1, -8), Ui.fitpx(count(last), wide - 10, 104, true), { align = LEFT })
	Ui.text(plate, word, UDim2.fromOffset(20 + wide, 0), UDim2.new(1, -wide - 34, 1, -8), Ui.fitpx(word, (side - wide - 40) * 1.6, 34), { align = LEFT, wrap = true })
	part(plate, 0.95, nil, nil, { "land", 1.3 })
	if strong then
		local at = plateY + plateHigh / 2 + 12
		local sec = L.t("per_sec")
		local now = Deal.bar(right, L.t("pack_now"), L.num(boost.now) .. sec, UDim2.fromOffset(0, at), V2(side, 48), 28, math.max(0.08, 1 / boost.times), C.off)
		local with, fill = Deal.bar(right, name, L.num(boost.next) .. sec, UDim2.fromOffset(0, at + 54), V2(side, 48), 28, 1 / boost.times, C.orange)
		self.share = 1 / boost.times
		self.fill = fill
		part(now, 1.05)
		part(with, 1.15)
	end
	self.count = function(u: number)
		local k = 1 - (1 - u) ^ 3
		number.Text = count(if strong then 1 + (last - 1) * k else last * k)
		if self.fill then
			self.fill.Size = UDim2.fromScale(self.share + (1 - self.share) * k, 1)
		end
	end
	local buy = Deal.buy(right, pack.key, UDim2.fromOffset(side / 2, H - 40 - 58), UDim2.fromOffset(side, 116), 52, MID)
	self.buy = buy
	if few then
		part(Deal.later(right, pack.key, UDim2.fromOffset(side + 6, H - 40 - 116), 24), 1.35)
	end
	local cross = Deal.close(root, UDim2.new(1, -62, 0, 62), Offer.close)
	self.fixed = { buy.frame, cross.frame }

	-- Вещи летят из-под его ног на свои места, каждая со своим стуком.
	for i, row in things do
		local at = UDim2.fromOffset(36 + (i - 0.5) * step, ground)
		part(Deal.thing(root, row, at, px, if i % 2 == 0 then 6 else -6), 1.0 + i * 0.15, nil, V2(mid, ground - H * 0.3), { if row.mark == "coin" then "coin" else "tok", 0.85 + i * 0.1 })
	end
	-- Сколько ему сейчас уровней: видно только в сценке роста.
	self.level = Ui.tag(root, L.t("pack_level", pack.level), UDim2.fromOffset(mid, math.max(top + 30, 60)), 40, C.green, MID, -2)
	self.level.Visible = false

	function self.light(i: number?)
		self.now = i
		for k, s in self.skills do
			s.b.set(if k == i then C.yellow else Ui.INK)
		end
	end
	return self
end

local function step(self: any, dt: number)
	self.t += dt
	local t = self.t
	local stage = self.stage
	stage:update(dt)
	if self.out then
		self.out -= dt
		local k = math.max(0, 1 - (self.gone - self.out) / 0.16)
		for _, o in self.root:GetChildren() do
			if o ~= stage.view and o:IsA("GuiObject") then
				local s = o:FindFirstChildOfClass("UIScale") or Ui.scale(o)
				s.Scale = math.min(s.Scale, k)
			end
		end
		return
	end
	for _, p in self.parts do
		if not p.done and t >= p.at then
			local u = (t - p.at) / 0.42
			p.s.Scale = math.max(0, Stage.spring(u))
			if p.from then
				local k = math.min(1, u * 1.15)
				local at = p.from:Lerp(p.to, k)
				p.o.Position = UDim2.fromOffset(at.X, at.Y - math.sin(k * math.pi) * 130)
				p.o.Rotation = (1 - k) * -140
			end
			if p.note and u > 0.75 and not p.knock then
				p.knock = true
				Sound.play(p.note[1], p.note[2], 0.7)
			end
			p.done = u >= 1
		end
	end
	local u = math.clamp((t - COUNT[1]) / (COUNT[2] - COUNT[1]), 0, 1)
	if not self.counted then
		self.count(u)
		if u >= 1 then
			self.counted = true
			Sound.play("level", 1.1, 0.7)
		end
	end
	-- Зверь свободен: отдохнул и показывает следующую способность.
	if not stage.enter and not stage.act then
		if self.now then
			self.light(nil)
		end
		self.wait -= dt
		if self.wait <= 0 then
			self.turn = self.turn % #self.skills + 1
			self.wait = REST
			if stage:play(self.skills[self.turn].act) then
				self.light(self.turn)
			end
		end
	end
	for i, s in self.skills do
		local on = if self.now == i then 1 else 0
		s.k += (on - s.k) * (1 - math.exp(-dt * 13))
		if t > 1 then
			s.b.scale.Scale = 1 + 0.13 * s.k
			s.pic.Rotation = -7 + s.k * math.sin(t * 9) * 8
		end
	end
	local wave = self.wave
	if wave then
		(wave :: any)(t)
	end
	self.level.Visible = stage.level ~= nil
	if stage.level and stage.level ~= self.shown then
		self.shown = stage.level;
		(self.level:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = L.t("pack_level", stage.level)
	end
end

-- Показать способность, на которую нажали.
function Offer.ask(i: number)
	if sheet and sheet.stage:play(sheet.skills[i].act) then
		sheet.turn, sheet.wait = i, LONGER
		sheet.light(i)
	end
end

function Offer.close()
	if sheet then
		sheet.stage:destroy()
		sheet.root:Destroy()
		sheet = nil
		Hud.quiet(Hud.window ~= nil)
	end
end

function Offer.show(pack: Packs.Pack)
	Offer.close()
	Hud.quiet(true)
	sheet = build(pack, State.data)
	step(sheet, 0)
end

---------------------------------------------------------------------------
-- Когда выходит само
---------------------------------------------------------------------------
-- Что ещё можно предложить: продаётся и не куплено.
function Offer.pick(data: any): Packs.Pack?
	for _, pack in Packs.list do
		if Hud.sold(pack.key) and not Goods.bought(data, pack.key) then
			return pack
		end
	end
	return nil
end

-- Раз в секунду, когда игрок свободен в лагере и ничем не занят. true: окно вышло.
function Offer.tick(): boolean
	local data = State.data
	if not data or today or data.offered or data.runs <= (seen or data.runs) or not Packs.ready(data.best) then
		return false
	end
	local pack = Offer.pick(data)
	if not pack then
		return false
	end
	today = true
	task.spawn(Net.Request, "Offer.Seen") -- сервер запоминает день
	Offer.show(pack)
	return true
end

-- Набор куплен, откуда бы ни купили: зверь выходит к игроку в лагере.
local function arrive(pack: Packs.Pack)
	while Hud.training do
		task.wait(0.2)
	end
	Hatch.show({ s = pack.pet, m = "normal", x = PetData.levelXp(pack.level) + 1, new = true })
end

function Offer.update(dt: number)
	local data = State.data
	if data and data.purchases then
		if not seen then
			seen = data.runs -- сразу при входе не предлагаем: только после заезда
		end
		local now: { [string]: number }, was = {}, had
		for _, pack in Packs.list do
			now[pack.key] = data.purchases[pack.key] or 0
			if was and now[pack.key] > was[pack.key] then
				if sheet and sheet.pack == pack and not sheet.out then
					sheet.gone = sheet.stage:leap()
					sheet.out = sheet.gone
				else
					task.spawn(arrive, pack)
				end
			end
		end
		had = now
	end
	if not sheet then
		return
	end
	step(sheet, dt)
	if sheet.out and sheet.out <= 0 then
		local pack = sheet.pack
		Offer.close()
		task.spawn(arrive, pack)
	elseif not sheet.out and (Hud.window or not Hud.home()) then
		Offer.close() -- открыли другое окно или уехали
	end
end

function Offer.init()
	layer, safe = Ui.screen("Offer", 5)
	-- Нажали на набор в лагере или на афишу в магазине: то же окно.
	Hud.offer = function(key: string)
		Offer.show(Packs.byKey[key])
	end
end

return Offer
