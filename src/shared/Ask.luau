--!strict
-- Дорога с вопросом: одна из трёх на большой развилке (Fork.ASK). Что на ней, решает сервер, когда лента довезла сани до въезда, и присылает ответ.
-- Ответ клиент пишет в ленту (Sim.Input.help, 10 + исход), поэтому повтор заезда сходится. Не пришёл до тумана или его скрыли: неприятность.
-- Чистый Luau: по нему едут Sim и сервер. Как всё это выглядит, рисует src/client/AskView.luau.
local Balance = require(script.Parent.Balance)
local Fork = require(script.Parent.Fork)
local Zones = require(script.Parent.Zones)

local M = {}
M.HEAP, M.EGG, M.WOE = 1, 2, 3
M.MARK = 10 -- в ленте исход записан числом от 11 до 13
-- Гора монет, счастливое яйцо. Всё остальное неприятность.
M.ODDS = { 0.3, 0.1 }
-- Секунды езды от начала дороги: где туман и последний миг для ответа, где кончается туман и начинается то, что за ним.
M.VEIL, M.OUT = 2.1, 2.9
-- Обычный сбор на жёлтой дороге 18 монет. Гора: ряды во всю ширину, в каждом pay монет. Яйцо удирает и даётся в руку через NEST секунд после тумана (AskEgg).
M.PILE = { at = 0.7, rows = 9, gap = 0.16, pay = 6 }
M.NEST = 3.1
-- Неприятность. Сани вязнут: long секунд дороги едут в slow от своего хода, каждый прыжок (не больше three) прибавляет up. crumbs: монетки после неё.
-- share: какую долю отрыва хранитель отыгрывает за всю дорогу. Поймать он на ней не может.
M.BED = { long = 2.85, slow = 0.31, up = 0.026, three = 3, fly = 0.035, crumbs = 0, share = 0.5, floor = 14 }

export type Ask = { id: number, what: number?, d: number, lead: number, hops: number, row: number, veil: number, out: number, stop: number, bed: number, pace: number }

function M.roll(a: number): number
	return if a < M.ODDS[1] then M.HEAP elseif a < M.ODDS[1] + M.ODDS[2] then M.EGG else M.WOE
end

function M.new(f: Fork.Fork, d: number, lead: number): Ask
	local pace = Balance.paceAt(f.from)
	local out = f.at + pace * M.OUT
	return { id = f.id, what = nil, d = d, lead = lead, hops = 0, row = 0, veil = f.at + pace * M.VEIL, out = out, stop = f.back, bed = out + pace * M.BED.long, pace = pace }
end

-- Где ряд горы или монетка после неприятности.
function M.row(a: Ask, i: number): number
	if a.what == M.HEAP then
		return a.out + a.pace * (M.PILE.at + M.PILE.gap * (i - 1))
	end
	return a.bed + a.pace * (0.35 + 0.22 * i)
end
function M.nest(a: Ask): number
	return a.out + a.pace * M.NEST
end

-- Во сколько раз сани сейчас медленнее обычного.
function M.drag(a: Ask, d: number, air: boolean): number?
	if a.what ~= M.WOE or d < a.out or d > a.bed then
		return nil
	end
	return M.BED.slow + M.BED.up * a.hops + (if air then M.BED.fly else 0)
end

-- Отрыв на дороге с неприятностью: тает ровно, к выезду остаётся своя доля.
function M.lead(a: Ask, d: number): number?
	if a.what ~= M.WOE or d < a.out then
		return nil
	end
	local u = math.clamp((d - a.out) / (a.stop - a.out), 0, 1)
	return math.max(M.BED.floor, a.lead * (1 - M.BED.share * u))
end

-- Счастливое яйцо в списке собранных: такой номер в куске не занят обычными предметами.
local MARK = 999
function M.egg(a: Ask): number
	return math.floor(M.nest(a) / 200) * 1000 + MARK
end
function M.lucky(id: number): boolean
	return id % 1000 == MARK
end

function M.step(s: any, before: number, jumped: boolean, events: { any })
	local a: Ask = s.ask
	if s.d > a.stop then
		if a.what == M.WOE then
			s.grace = math.max(s.grace, 1.2)
		end
		s.ask = nil
		table.insert(events, { kind = "ask_end", value = a.what })
		return
	end
	if not a.what and s.d > a.veil then
		M.answer(s, M.WOE, events)
	end
	if a.what == M.HEAP or a.what == M.WOE then
		local rows = if a.what == M.HEAP then M.PILE.rows else M.BED.crumbs
		while a.row < rows and s.d > M.row(a, a.row + 1) do
			a.row += 1
			local pay = if a.what == M.HEAP then M.PILE.pay else 1
			s.coins += Zones.list[s.zone].coin * Balance.comboMult(s.combo) * pay
			s.coinCount += pay
			table.insert(events, { kind = "hoard", value = pay })
		end
	elseif a.what == M.EGG and before <= M.nest(a) and s.d > M.nest(a) then
		table.insert(s.eggs, M.egg(a))
		table.insert(events, { kind = "lucky" })
	end
	if a.what == M.WOE then
		if before < a.out and s.d >= a.out then
			table.insert(events, { kind = "bed" })
		elseif before < a.bed and s.d >= a.bed then
			table.insert(events, { kind = "bed_out", value = a.hops })
		end
		if jumped and s.d > a.out and s.d < a.bed and a.hops < M.BED.three then
			a.hops += 1
			table.insert(events, { kind = "bed_hop", value = a.hops })
		end
	end
end
-- Исход известен. Позже тумана он уже ничего не меняет.
function M.answer(s: any, what: number, events: { any })
	local a: Ask? = s.ask
	if a and not a.what then
		a.what = what
		table.insert(events, { kind = "answer", value = what })
	end
end
return M
