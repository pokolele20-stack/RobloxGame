--!strict
-- Общее у окна предложения и магазина: кнопка с ценой, крестик, вещь с числом, полосы «сейчас» и «станет».
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Products = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Products"))
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Hud = require(script.Parent.Hud)
local Goods = require(script.Parent.Goods)

local Deal = {}
local C, V2 = Ui.C, Vector2.new
local LEFT, RIGHT, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, V2(0.5, 0.5)

-- Набор, который первым покупателям дешевле. Возвращает товар, который продаётся сейчас, и сколько мест осталось по первой цене (nil: неизвестно).
local function offered(key: string): (string, number?)
	local def = Products.products[key]
	local left: number? = if def.count then Workspace:GetAttribute("Left" .. key) :: any else nil
	return if left == 0 then def.late else key, left
end
-- draw зовётся сразу и каждый раз, когда счёт меняется, пока o на экране.
local function follow(o: GuiObject, key: string, draw: () -> ())
	draw()
	if Products.products[key].count then
		local link = Workspace:GetAttributeChangedSignal("Left" .. key):Connect(draw)
		o.Destroying:Once(function()
			link:Disconnect()
		end)
	end
end

-- «Осталось 17 из 20». Счёт неизвестен или места кончились: бирки нет, вместо неё видно other.
function Deal.left(parent: Instance, key: string, pos: UDim2, px: number, tilt: number, other: GuiObject?): Frame
	local count = Products.products[key].count
	local tag: any = Ui.tag(parent, L.t("deal_left", count, count), pos, px, C.red, nil, tilt)
	tag.Name = "Left"
	follow(tag, key, function()
		local _, left = offered(key)
		tag.Visible = left ~= nil and left > 0
		if left then
			tag:FindFirstChildOfClass("TextLabel").Text = L.t("deal_left", left, count)
		end
		if other then
			other.Visible = not tag.Visible
		end
	end)
	return tag
end
-- «Потом 2999» на углу кнопки, пока действует первая цена.
function Deal.later(parent: Instance, key: string, pos: UDim2, px: number): Frame
	local word = L.t("deal_then")
	local wide = Ui.wide(word, px)
	local tag: any = Ui.panel(parent, pos, UDim2.fromOffset(wide + px * 4.4, px * 1.5 + 10), Ui.INK, V2(1, 0.5), "chip")
	tag.Name, tag.Rotation = "Later", 3
	Ui.text(tag, word, UDim2.fromOffset(px * 0.7, 0), UDim2.new(0, wide + 6, 1, -5), px, { align = LEFT })
	Hud.price(Products.products[key].late, Ui.text(tag, "", UDim2.new(), UDim2.new(1, -px * 0.7, 1, -5), px, { align = RIGHT }))
	follow(tag, key, function()
		local _, left = offered(key)
		tag.Visible = left ~= nil and left > 0
	end)
	return tag
end

-- Жёлтая кнопка набора: слово слева, цена справа. Не помещаются вдвоём: одна цена посередине.
function Deal.buy(parent: Instance, key: string, pos: UDim2, size: UDim2, px: number, anchor: Vector2?): Ui.Button
	local both = Ui.wide(L.t("buy"), px) + px * 4 < size.X.Offset
	local b = Ui.button(parent, if both then L.t("buy") else "", pos, size, C.yellow, function()
		Hud.buy((offered(key)))
	end, { pic = "card", px = px, align = if both then LEFT else nil, anchor = anchor })
	b.frame.Name = "Buy"
	if not both then
		follow(b.frame, key, function()
			Hud.price((offered(key)), b.label)
		end)
		return b
	end
	b.label.Position, b.right.Position = UDim2.fromOffset(px * 0.5, 0), UDim2.fromOffset(-4, 0)
	follow(b.frame, key, function()
		Hud.price((offered(key)), b.right)
	end)
	return b
end

function Deal.close(parent: Instance, pos: UDim2, act: () -> ()): Ui.Button
	local b = Ui.button(parent, "", pos, UDim2.fromOffset(84, 90), C.yellow, act, { anchor = MID, pic = "octo" })
	Ui.pic(b.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(40, 40), Ui.INK, MID)
	b.frame.Name, b.frame.Rotation = "Close", 6
	return b
end

-- Вещь из набора: наклейка, под ней бирка с числом и имя. at: середина наклейки.
function Deal.thing(parent: Instance, row: Goods.Thing, at: UDim2, px: number, tilt: number): Frame
	local box = Ui.box(parent, at, UDim2.fromOffset(px, px), MID)
	Ui.sticker(box, row.pic, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.08, 1.08)).Rotation = tilt
	local size = 27
	local mark = if row.mark then size * 1.1 else 0
	local wide = Ui.wide(row.count, size)
	local tag = Ui.panel(box, UDim2.new(0.5, 0, 1, -2), UDim2.fromOffset(wide + mark + size * 1.1, 48), Ui.INK, MID, "chip")
	tag.Rotation = 3
	if row.mark then
		Ui.sticker(tag, row.mark, UDim2.new(0, size * 0.9, 0.5, -3), UDim2.fromOffset(size * 1.5, size * 1.5))
	end
	Ui.text(tag, row.count, UDim2.fromOffset(mark, 0), UDim2.new(1, -mark, 1, -5), size)
	local name = Ui.text(box, row.name, UDim2.new(0.5, 0, 1, 25), UDim2.fromOffset(px + 34, 28), Ui.fitpx(row.name, px + 30, 23, true), { anchor = V2(0.5, 0) })
	name.Name = "Name"
	return box
end

-- EXCLUSIVE: каждая буква на своей плашке, цвета как у гребня трицератопса. Стоит у зверя, которого не выбить из яиц.
-- at: середина надписи, width: сколько места. Возвращает и покачивание: t в секундах, по буквам пробегает волна.
local FAN = { Color3.fromHex("FF4D5E"), Color3.fromHex("FF9A1F"), Color3.fromHex("FFD21F"), Color3.fromHex("3FDC5A"), Color3.fromHex("18C8C0"), Color3.fromHex("2C8DFF"), Color3.fromHex("8A4DFF"), Color3.fromHex("C23BFF"), Color3.fromHex("FF62B0") }
local LEAN = { -5, 3, -2, 5, -4, 2, -3, 4, -5 }
function Deal.only(parent: Instance, at: UDim2, width: number, tilt: number): (Frame, (number) -> ())
	local word = L.t("exclusive")
	local count = utf8.len(word) :: number
	local step = width / (count + 0.16)
	local size = step * 1.16
	local box = Ui.box(parent, at, UDim2.fromOffset(width, size * 1.1), MID)
	box.Name, box.Rotation = "Only", tilt
	local tiles: { any } = {}
	for _, code in utf8.codes(word) do
		local i = #tiles + 1
		local color = FAN[(i - 1) % #FAN + 1]
		local tile = Ui.panel(box, UDim2.new(0, step * (i - 0.5) + step * 0.08, 0.5, 0), UDim2.fromOffset(size, size * 1.1), color, MID, "chip")
		tile.ZIndex, tile.Rotation = i, LEAN[(i - 1) % #LEAN + 1]
		Ui.text(tile, utf8.char(code), UDim2.new(), UDim2.new(1, 0, 1, -4), step * 0.86).AutoLocalize = false
		tiles[i] = tile
	end
	return box, function(t: number)
		for i, tile in tiles do
			local u = (t - i * 0.07) % 2.6 / 0.42
			local hop = if u < 1 then math.sin(u * math.pi) else 0
			tile.Position = UDim2.new(0, step * (i - 0.5) + step * 0.08, 0.5, -hop * size * 0.24)
			tile.Rotation = LEAN[(i - 1) % #LEAN + 1] * (1 - hop)
		end
	end
end

-- Полоса с подписью и числом. share: какая доля от самой длинной.
function Deal.bar(parent: Instance, name: string, count: string, pos: UDim2, size: Vector2, px: number, share: number, color: Color3): (Frame, Frame)
	local bed, fill = Ui.bar(parent, pos, UDim2.fromOffset(size.X, size.Y), color)
	fill.Size = UDim2.fromScale(share, 1)
	local wide = Ui.wide(count, px)
	Ui.text(bed, name, UDim2.fromOffset(14, 0), UDim2.new(1, -wide - 34, 1, 0), Ui.fitpx(name, size.X - wide - 40, px, true), { align = LEFT })
	Ui.text(bed, count, UDim2.new(), UDim2.new(1, -14, 1, 0), px, { align = RIGHT })
	return bed, fill
end

return Deal
