--!strict
-- Лента магазина: наверху афиши наборов, каждая со своим живым зверем в его мире, ниже товары крупными карточками.
-- У товара одно большое число: сколько станет у этого игрока. Купленное стоит последним.
-- ctx готовит Windows: list, inner (ширина ленты), packs, parts, row (кусок ленты строится, когда до него долистали), card, buy, stages, alive.
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Hud = require(script.Parent.Hud)
local Stage = require(script.Parent.Stage)
local Goods = require(script.Parent.Goods)
local Deal = require(script.Parent.Deal)

local Market = {}
local C, V2 = Ui.C, Vector2.new
local LEFT = Enum.TextXAlignment.Left
local TALL, HIGH, GAP = 292, 226, 14 -- высота афиши и карточки
local SAY = 62 -- полоса с умением под афишей, когда рядом два зверя с похожим умением: сравнить взглядом

-- Афиша: мир зверя в белой раме, справа имя, во сколько раз быстрее, что внутри и цена. Нажал на афишу: открылось всё окно.
local function poster(ctx: any, pack: any, data: any, x: number, y: number, w: number, say: boolean?)
	local high = if say then TALL + SAY else TALL
	local f = Ui.panel(ctx.list, UDim2.fromOffset(x, y), UDim2.fromOffset(w, high), Ui.WHITE, nil, "card")
	f.Name = "Poster" .. pack.key
	local iw, ih = w - 22, high - 29
	local left = math.max(w * 0.47, w - 420)
	local room = w - left - 28
	table.insert(ctx.stages, Stage.new(f, UDim2.fromOffset(11, 11), UDim2.fromOffset(iw, ih), pack, { at = (left * 0.5) / iw, foot = if say then 0.72 else 0.88, room = V2(left * 1.05 / iw, if say then 0.66 else 0.8), aspect = iw / ih, still = true }))
	local all = Ui.new("TextButton", { Name = "Look", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false }, f)
	all.Activated:Connect(function()
		if Hud.open and Hud.offer then
			Hud.open("shop") -- открытое окно закрывается
			Hud.offer(pack.key)
		end
	end)
	local name = L.name(pack)
	local only = pack.key == "DomePack" -- сверху EXCLUSIVE во всю афишу, имя и бирка под ним ниже и мельче
	Ui.title(f, name, UDim2.fromOffset(left, if only then 64 else 22), Ui.fitpx(name, room, if only then 38 else 58, true))
	if only then
		local _, wave = Deal.only(f, UDim2.fromOffset(w / 2, 40), math.min(w - 56, 372), -1)
		ctx.wave(wave)
	end
	local boost = Goods.boost(data, pack)
	if boost.times >= 1.05 then
		local text = "×" .. L.dec(boost.times, if boost.times < 10 then 1 else 0) .. " " .. L.t("pack_short")
		Ui.tag(f, text, UDim2.fromOffset(left, if only then 104 else 84), Ui.fitpx(text, room - 44, if only then 25 else 30, true), C.red, nil, -2)
	end
	local things = Goods.inside(data, pack)
	local step = math.min(74, room / #things)
	for i, row in things do
		Ui.sticker(f, row.pic, UDim2.fromOffset(left + (i - 0.5) * step, if only then 171 else 164), UDim2.fromOffset(step * 1.12, step * 1.12)).Rotation = if i % 2 == 0 then 6 else -6
	end
	Deal.buy(f, pack.key, UDim2.fromOffset(left, TALL - 94), UDim2.fromOffset(room, 72), if room < 290 then 30 else 34)
	if only then
		Deal.left(f, pack.key, UDim2.fromOffset(20, TALL - 64), 22, -3)
	end
	if say then
		local skill = pack.skills[1]
		local text = L.name(skill)
		local line = Ui.panel(f, UDim2.fromOffset(22, TALL - 14), UDim2.fromOffset(w - 44, 54), Ui.INK, nil, "chip")
		line.Name = "Skill"
		Ui.sticker(line, skill.pic, UDim2.fromOffset(32, 24), UDim2.fromOffset(62, 62)).Rotation = -7
		Ui.text(line, text, UDim2.fromOffset(70, 0), UDim2.new(1, -86, 1, -5), Ui.fitpx(text, (w - 136) * 1.8, 25), { align = LEFT, wrap = true })
	end
end

local function ware(ctx: any, item: any, x: number, y: number, w: number)
	local f = ctx.card(UDim2.fromOffset(x, y), UDim2.fromOffset(w, HIGH), item)
	local pic = math.min(214, w * 0.46)
	ctx.alive(Ui.sticker(f, item.key, UDim2.fromOffset(pic * 0.5 + 2, HIGH * 0.47), UDim2.fromOffset(pic * 1.08, pic * 1.08)))
	local at = pic + 12
	local room = w - at - 18
	Ui.text(f, item.name, UDim2.fromOffset(at, 12), UDim2.fromOffset(room, 34), Ui.fitpx(item.name, room, 29, true), { align = LEFT })
	local gain = item.gain
	if gain then
		Ui.text(f, gain.big, UDim2.fromOffset(at, 46), UDim2.fromOffset(room, 58), Ui.fitpx(gain.big, room - 4, 54, true), { align = LEFT, color = C.yellow })
		Ui.text(f, gain.sub, UDim2.fromOffset(at, 102), UDim2.fromOffset(room, 28), Ui.fitpx(gain.sub, room - 4, 23, true), { align = LEFT })
	else
		Ui.text(f, item.what, UDim2.fromOffset(at, 50), UDim2.fromOffset(room, 80), Ui.fitpx(item.what, room * 2.6, 25), { align = LEFT, wrap = true, top = true })
	end
	ctx.buy(f, item, UDim2.fromOffset(at, HIGH - 82), UDim2.fromOffset(room, 62), 31)
end

function Market.fill(ctx: any, data: any)
	local inner, y = ctx.inner, 0
	if #ctx.packs > 0 then
		local first = if #ctx.packs > 1 then math.floor((inner - GAP) * 0.54) else inner
		local say = #ctx.packs > 1 and ctx.packs[1].key == "DomePack"
		local high = if say then TALL + SAY else TALL
		ctx.row(0, high, function()
			poster(ctx, ctx.packs[1], data, 0, 0, first, say)
			if ctx.packs[2] then
				poster(ctx, ctx.packs[2], data, first + GAP, 0, inner - first - GAP, say)
			end
		end)
		y = high + GAP
		if ctx.packs[3] then
			local at = y
			ctx.row(at, TALL, function()
				poster(ctx, ctx.packs[3], data, 0, at, inner)
			end)
			y += TALL + GAP
		end
	end
	local cols = math.max(2, inner // 420)
	local w = math.floor((inner - GAP * (cols - 1)) / cols)
	for _, part in ctx.parts do
		local top = y
		ctx.row(top, 40, function()
			Ui.title(ctx.list, part.title, UDim2.fromOffset(8, top + 2), 36)
		end)
		y += 52
		for first = 1, #part.rows, cols do
			local at = y
			ctx.row(at, HIGH, function()
				for i = first, math.min(first + cols - 1, #part.rows) do
					ware(ctx, part.rows[i], (i - first) * (w + GAP), at, w)
				end
			end)
			y += HIGH + GAP
		end
		y += 8
	end
end

return Market
