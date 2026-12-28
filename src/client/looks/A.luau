--!strict
-- Вид A, «Свой мир»: предложение на весь экран, зверь стоит в своём мире, справа столбик с выгодой. Магазин с афишей наверху.
local Ui = require(script.Parent.Parent.Ui)
local Env = require(script.Parent.Parent.Env)
local L = require(script.Parent.Parent.L10n)
local Stage = require(script.Parent.Parent.Stage)
local Goods = require(script.Parent.Parent.Goods)
local Kit = require(script.Parent.Kit)

local A = {}
local C, V2 = Ui.C, Vector2.new

function A.offer(layer: Frame, pack: any, data: any, shut: () -> ()): any
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "Offer", true
	local view = Env.view()
	local wide = view.X / view.Y
	local stage = Stage.new(root, UDim2.new(), UDim2.fromScale(1, 1), pack, { shot = "hero", at = if wide > 1.5 then 0.285 else 0.27, aspect = wide, near = if wide > 1.5 then 0.98 else 0.8 })
	-- Во сколько раз быстрее: бирка у лап.
	local times = Kit.boost(data, pack)
	local splash = Ui.panel(root, UDim2.new(if wide > 1.5 then 0.1 else 0.13, 0, 1, -48), UDim2.fromOffset(250, 138), C.red, V2(0.5, 1), "card")
	splash.Rotation = -6
	Ui.text(splash, times, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 76), 76)
	Ui.text(splash, L.t("pack_faster"), UDim2.fromOffset(8, 84), UDim2.new(1, -16, 0, 34), Ui.fitpx(L.t("pack_faster"), 220, 27, true))
	Kit.pop(splash, 0.75)
	local side = Ui.box(root, UDim2.new(1, -52, 0.5, 0), UDim2.fromOffset(560, 660), V2(1, 0.5))
	local tag, color = Kit.rarity(pack)
	Kit.pop(Ui.tag(side, tag, UDim2.fromOffset(4, 6), 26, color, nil, -3), 0.15)
	local name = L.name(pack)
	Ui.title(side, name, UDim2.fromOffset(0, 62), Ui.fitpx(name, 540, 104, true))
	for i, s in pack.skills do
		local row = Ui.box(side, UDim2.fromOffset(0, 186 + (i - 1) * 66), UDim2.fromOffset(560, 60))
		Ui.sticker(row, s.pic, UDim2.fromOffset(34, 30), UDim2.fromOffset(74, 74)).Rotation = -6
		Ui.text(row, L.name(s), UDim2.fromOffset(82, 0), UDim2.fromOffset(474, 60), Ui.fitpx(L.name(s), 470, 32, true), { align = Kit.LEFT })
		Kit.pop(row, 0.25 + i * 0.07)
	end
	local rows = Goods.inside(data, pack)
	local step = 560 / #rows
	for i, row in rows do
		Kit.pop(Kit.ware(side, row, UDim2.fromOffset((i - 0.5) * step, 460), math.min(118, step + 12), nil, 25), 0.5 + i * 0.06)
	end
	Kit.pop(Kit.buy(side, pack, UDim2.fromOffset(280, 598), UDim2.fromOffset(560, 112), 50, Kit.MID).frame, 0.6)
	Kit.close(root, UDim2.new(1, -62, 0, 62), shut)
	return { frame = root, update = function(dt: number)
		stage:update(dt)
	end, destroy = function()
		stage:destroy()
		root:Destroy()
	end }
end

-- Афиша набора: сцена в белой раме, имя и цена поверх.
local function poster(b: Instance, pack: any, data: any, x: number, y: number, w: number, h: number, ctx: any)
	local f = Ui.panel(b, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), Ui.WHITE, nil, "card")
	local iw, ih = w - 22, h - 29
	local wideOne = w > 500
	table.insert(ctx.stages, Stage.new(f, UDim2.fromOffset(11, 11), UDim2.fromOffset(iw, ih), pack, { shot = "hero", at = if wideOne then 0.26 else 0.3, aspect = iw / ih, near = if wideOne then 1.16 else 1.05 }))
	local left = if wideOne then w * 0.5 else w * 0.53
	local room = w - left - 26
	local name = L.name(pack)
	Ui.title(f, name, UDim2.fromOffset(left, if wideOne then 16 else 24), Ui.fitpx(name, room, if wideOne then 52 else 40, true))
	local times = Kit.boost(data, pack)
	local rows = Goods.inside(data, pack)
	if wideOne then
		Ui.tag(f, times .. " " .. L.t("pack_faster"), UDim2.fromOffset(22, h - 34), 26, C.red, V2(0, 1), -3)
		local n = math.min(#rows, math.max(3, room // 62))
		for i = 1, n do
			Kit.ware(f, rows[i], UDim2.fromOffset(left + (i - 0.5) * room / n, 114), math.min(92, room / n + 8), nil, 21)
		end
	else
		Ui.tag(f, times, UDim2.fromOffset(left, 74), 36, C.red, nil, -3)
	end
	local buy = Kit.buy(f, pack, UDim2.fromOffset(left, h - 88), UDim2.fromOffset(room, 66), if wideOne then 32 else 28)
	if not wideOne then
		buy.label.Text = ""
		buy.right.TextXAlignment = Enum.TextXAlignment.Center
	end
end

function A.shop(ctx: any, data: any)
	local b, inner = ctx.list, ctx.inner
	local y = 0
	local tall = 250
	if #ctx.packs > 0 then
		local first = if #ctx.packs > 1 then math.floor(inner * 0.62) else inner
		ctx.row(y, tall, function()
			poster(b, ctx.packs[1], data, 0, 0, first, tall, ctx)
			if ctx.packs[2] then
				poster(b, ctx.packs[2], data, first + 12, 0, inner - first - 12, tall, ctx)
			end
		end)
		y += tall + 12
	end
	for _, part in ctx.parts do
		local top = y
		ctx.row(y, 40, function()
			Ui.title(b, part.title, UDim2.fromOffset(8, top + 2), 34)
		end)
		y += 50
		local cols, w = 4, math.floor((inner - 36) / 4)
		for first = 1, #part.rows, cols do
			local at = y
			ctx.row(y, 256, function()
				for i = first, math.min(first + cols - 1, #part.rows) do
					local item = part.rows[i]
					local f = ctx.card(b, UDim2.fromOffset((i - first) * (w + 12), at), UDim2.fromOffset(w, 256), item)
					Ui.sticker(f, item.key, UDim2.new(0.5, 0, 0, 62), UDim2.fromOffset(166, 166)).Rotation = -3
					if item.gain then
						Ui.tag(f, item.gain.short or item.gain.next, UDim2.new(0.5, 0, 0, 118), 30, Ui.INK, Kit.MID, -3)
					end
					Ui.text(f, item.name, UDim2.fromOffset(8, 146), UDim2.new(1, -16, 0, 34), Ui.fitpx(item.name, w - 24, 25, true))
					ctx.buy(f, item, UDim2.new(0.5, 0, 1, -16), UDim2.new(1, -28, 0, 56), 28, V2(0.5, 1))
				end
			end)
			y += 268
		end
		y += 6
	end
end

return A
