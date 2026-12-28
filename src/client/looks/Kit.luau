--!strict
-- Общие куски трёх видов предложения и магазина: кнопка с ценой, вещь с числом, появление пружиной.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Packs = require(Shared:WaitForChild("Packs"))
local Env = require(script.Parent.Parent.Env)
local Ui = require(script.Parent.Parent.Ui)
local L = require(script.Parent.Parent.L10n)
local Hud = require(script.Parent.Parent.Hud)
local Goods = require(script.Parent.Parent.Goods)

local Kit = {}
local C, V2 = Ui.C, Vector2.new
Kit.LEFT, Kit.RIGHT, Kit.MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, V2(0.5, 0.5)

-- Появляется пружиной через wait секунд.
function Kit.pop(o: GuiObject, wait: number, from: number?)
	if Env.test then
		return
	end
	local scale = o:FindFirstChildOfClass("UIScale") or Ui.scale(o)
	scale.Scale = from or 0
	task.delay(wait, function()
		if o.Parent then
			Ui.tween(scale, 0.42, { Scale = 1 })
		end
	end)
end

-- Жёлтая кнопка набора: слово слева, цена справа.
function Kit.buy(parent: Instance, pack: Packs.Pack, pos: UDim2, size: UDim2, px: number, anchor: Vector2?): Ui.Button
	local b = Ui.button(parent, L.t("buy"), pos, size, C.yellow, function()
		Hud.buy(pack.key)
	end, { pic = "card", px = px, align = Kit.LEFT, anchor = anchor })
	b.frame.Name = "Buy"
	b.label.Position, b.right.Position = UDim2.fromOffset(28, 0), UDim2.fromOffset(-2, 0)
	Hud.price(pack.key, b.right)
	return b
end

function Kit.close(parent: Instance, pos: UDim2, act: () -> ())
	local b = Ui.button(parent, "", pos, UDim2.fromOffset(84, 90), C.yellow, act, { anchor = Kit.MID, pic = "octo" })
	Ui.pic(b.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(40, 40), Ui.INK, Kit.MID)
	b.frame.Name, b.frame.Rotation = "Close", 6
end

-- Наклейка вещи с числом на бирке под ней.
function Kit.ware(parent: Instance, row: { string }, at: UDim2, px: number, color: Color3?, text: number?): Frame
	local box = Ui.box(parent, at, UDim2.fromOffset(px, px), Kit.MID)
	Ui.sticker(box, row[1], UDim2.fromScale(0.5, 0.42), UDim2.fromScale(1.02, 1.02)).Rotation = -5
	local word = if row[2] ~= "" then row[2] else row[3]
	Ui.tag(box, word, UDim2.fromScale(0.5, 0.92), Ui.fitpx(word, px * 0.72, text or 24, true), color or Ui.INK, Kit.MID, 3)
	return box
end

function Kit.rarity(pack: Packs.Pack): (string, Color3)
	local r = PetData.pets[pack.pet].rarity
	return L.name(PetData.RARITY[r]), Ui.RANK[r]
end

-- Во сколько раз быстрее пойдёт тренировка и сами числа.
function Kit.boost(data: any, pack: Packs.Pack): (string, string, string, number)
	local after = Goods.withPet(data, pack.pet, pack.level)
	return "×" .. L.dec(after / data.rate, if after / data.rate < 10 then 1 else 0), L.num(data.rate) .. L.t("per_sec"), L.num(after) .. L.t("per_sec"), data.rate / after
end

-- Две полосы: сейчас и станет. Длины честные, в доле share.
function Kit.bars(parent: Instance, x: number, y: number, wide: number, high: number, now: { string }, next: { string }, share: number, px: number)
	for i, row in { { now[1], now[2], math.max(share, 0.16), C.off }, { next[1], next[2], 1, C.yellow } } :: { { any } } do
		local top = y + (i - 1) * (high + 6)
		local bed, fill = Ui.bar(parent, UDim2.fromOffset(x, top), UDim2.fromOffset(wide, high), row[4])
		fill.Size = UDim2.fromScale(row[3], 1)
		if row[1] ~= "" then
			Ui.text(bed, row[1], UDim2.fromOffset(12, 0), UDim2.new(1, -20, 1, 0), px, { align = Kit.LEFT })
		end
		Ui.text(bed, row[2], UDim2.fromOffset(0, 0), UDim2.new(1, -12, 1, 0), px, { align = Kit.RIGHT })
	end
end

return Kit
