--!strict
-- Вид B, «В деле»: зверь уже тянет твои сани, рядом две полосы: сейчас и с ним. В магазине у каждого товара такие же полосы.
local Ui = require(script.Parent.Parent.Ui)
local Env = require(script.Parent.Parent.Env)
local L = require(script.Parent.Parent.L10n)
local Stage = require(script.Parent.Parent.Stage)
local Goods = require(script.Parent.Parent.Goods)
local Kit = require(script.Parent.Kit)

local B = {}
local C, V2 = Ui.C, Vector2.new
local HIGH, HEAD, BAND = 664, 82, 330

function B.offer(layer: Frame, pack: any, data: any, shut: () -> ()): any
	local WIDE = math.clamp(HIGH * Env.view().X / Env.view().Y * 0.97, 1100, 1380) -- на вытянутом телефоне окно шире
	-- Лагерь за окном гаснет: видно только набор.
	local dim = Ui.new("Frame", { Active = true, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, layer)
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(WIDE, HIGH), nil, Color3.fromHex(pack.card), if Ui.phone() then Ui.fill(WIDE + 20, HIGH + 20) else 1)
	f.Name = "Offer"
	local name = L.name(pack)
	local _, wide = Ui.title(f, name, UDim2.fromOffset(38, 14), Ui.fitpx(name, 700, 64, true))
	local tag, color = Kit.rarity(pack)
	Ui.tag(f, tag, UDim2.fromOffset(58 + wide, 24), 26, color, nil, -3)
	Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(6, HEAD), Size = UDim2.new(1, -12, 0, BAND + 12) }, f)
	local stage = Stage.new(f, UDim2.fromOffset(6, HEAD + 6), UDim2.new(1, -12, 0, BAND), pack, { shot = "pull", at = 0.7, aspect = (WIDE - 12) / BAND, near = 1.2, sled = data.sled })
	-- Полосы стоят на сцене слева: что сейчас и что станет.
	local times, now, after, share = Kit.boost(data, pack)
	local board = Ui.panel(f, UDim2.fromOffset(30, HEAD + 26), UDim2.fromOffset(412, 214), Ui.INK, nil, "card")
	Ui.text(board, L.t("speed"), UDim2.fromOffset(22, 12), UDim2.fromOffset(200, 40), 32, { align = Kit.LEFT })
	Ui.tag(board, times, UDim2.new(1, 14, 0, -16), 46, C.red, V2(1, 0), 5)
	Kit.bars(board, 18, 62, 372, 58, { L.t("pack_now"), now }, { name, after }, share, 27)
	Kit.pop(board, 0.25)
	-- Что умеет, что в наборе, сколько стоит.
	for i, s in pack.skills do
		local x = 34 + (i - 1) * (WIDE - 50) / 3
		Ui.sticker(f, s.pic, UDim2.fromOffset(x + 26, HEAD + BAND + 44), UDim2.fromOffset(68, 68)).Rotation = -6
		Ui.text(f, L.name(s), UDim2.fromOffset(x + 64, HEAD + BAND + 18), UDim2.fromOffset(306, 52), 24, { align = Kit.LEFT, wrap = true })
	end
	local rows = Goods.inside(data, pack)
	for i, row in rows do
		Kit.pop(Kit.ware(f, row, UDim2.fromOffset(88 + (i - 1) * (WIDE - 480) / #rows, 572), 120, nil, 24), 0.35 + i * 0.06)
	end
	Kit.pop(Kit.buy(f, pack, UDim2.fromOffset(WIDE - 34 - 190, 574), UDim2.fromOffset(384, 110), 46, Kit.MID).frame, 0.5)
	Kit.close(f, UDim2.new(1, -16, 0, 16), shut)
	return { frame = f, update = function(dt: number)
		stage:update(dt)
	end, destroy = function()
		stage:destroy()
		f:Destroy()
		dim:Destroy()
	end }
end

function B.shop(ctx: any, data: any)
	local b, inner = ctx.list, ctx.inner
	local y = 0
	for _, pack in ctx.packs do
		local top = y
		ctx.row(y, 206, function()
			local f = Ui.panel(b, UDim2.fromOffset(0, top), UDim2.fromOffset(inner, 206), Color3.fromHex(pack.card), nil, "card")
			local vw = math.floor(inner * 0.5)
			Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(vw + 10, 167) }, f)
			table.insert(ctx.stages, Stage.new(f, UDim2.fromOffset(21, 21), UDim2.fromOffset(vw, 157), pack, { shot = "pull", at = 0.5, aspect = vw / 157, near = 1.05, sled = data.sled }))
			local x = vw + 46
			local room = inner - x - 20
			local name = L.name(pack)
			local times, now, after, share = Kit.boost(data, pack)
			Ui.title(f, name, UDim2.fromOffset(x, 14), Ui.fitpx(name, room - 100, 40, true))
			Ui.tag(f, times, UDim2.new(1, -14, 0, 8), 32, C.red, V2(1, 0), 4)
			Kit.bars(f, x, 62, room, 31, { L.t("pack_now"), now }, { L.t("pack_with", name), after }, share, 21)
			local buy = Kit.buy(f, pack, UDim2.fromOffset(x, 138), UDim2.fromOffset(room, 56), 28)
			buy.label.Text = L.t("buy")
		end)
		y += 218
	end
	for _, part in ctx.parts do
		local top = y
		ctx.row(y, 40, function()
			Ui.title(b, part.title, UDim2.fromOffset(8, top + 2), 34)
		end)
		y += 50
		local w = math.floor((inner - 12) / 2)
		for first = 1, #part.rows, 2 do
			local at = y
			ctx.row(y, 172, function()
				for i = first, math.min(first + 1, #part.rows) do
					local item = part.rows[i]
					local f = ctx.card(b, UDim2.fromOffset((i - first) * (w + 12), at), UDim2.fromOffset(w, 172), item)
					Ui.sticker(f, item.key, UDim2.fromOffset(80, 80), UDim2.fromOffset(168, 168)).Rotation = -3
					local room = w - 170 - 18
					Ui.text(f, item.name, UDim2.fromOffset(170, 8), UDim2.fromOffset(room, 34), Ui.fitpx(item.name, room, 28, true), { align = Kit.LEFT })
					if item.gain and item.gain.now then
						Kit.bars(f, 170, 44, room, 28, { "", item.gain.now }, { "", item.gain.next }, item.gain.share, 21)
					elseif item.gain then
						Ui.text(f, item.gain.next, UDim2.fromOffset(170, 44), UDim2.fromOffset(room, 58), 50, { align = Kit.LEFT, color = C.yellow })
					else
						Ui.text(f, item.what, UDim2.fromOffset(170, 46), UDim2.fromOffset(room, 56), 21, { align = Kit.LEFT, wrap = true, top = true })
					end
					ctx.buy(f, item, UDim2.new(1, -16, 1, -16), UDim2.fromOffset(room, 48), 26, V2(1, 1))
				end
			end)
			y += 184
		end
		y += 6
	end
end

return B
