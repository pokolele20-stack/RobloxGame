--!strict
-- Вид C, «Всё сразу»: зверь смотрит на тебя, вокруг него по кругу всё, что лежит в наборе. Магазин листается вбок плитками.
local Ui = require(script.Parent.Parent.Ui)
local Env = require(script.Parent.Parent.Env)
local L = require(script.Parent.Parent.L10n)
local Stage = require(script.Parent.Parent.Stage)
local Goods = require(script.Parent.Parent.Goods)
local Kit = require(script.Parent.Kit)

local M = {}
local C, V2 = Ui.C, Vector2.new
local TINT: { [string]: Color3 } = { TrainHour = C.blue, CoinsS = C.orange, CoinsM = C.orange, potion_speed = C.cyan, potion_coins = C.red, treat = C.pink }

function M.offer(layer: Frame, pack: any, data: any, shut: () -> ()): any
	local root = Ui.new("Frame", { Name = "Offer", Active = true, BackgroundColor3 = Color3.fromHex(pack.sky), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, layer)
	local rays = Ui.rays(root, UDim2.fromScale(0.5, 0.52), 0.2, 5)
	local clip = rays.Parent :: Frame
	clip.Position, clip.Size = UDim2.new(), UDim2.fromScale(1, 1)
	rays.Size = UDim2.fromOffset(2300, 2300)
	-- Круг солнца за зверем, зверь по пояс.
	local sun = Ui.new("Frame", { BackgroundColor3 = Color3.fromHex(pack.sun), BorderSizePixel = 0, AnchorPoint = Kit.MID, Position = UDim2.new(0.5, 0, 0.5, -96), Size = UDim2.fromOffset(470, 470) }, root)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sun)
	Ui.new("UIStroke", { Color = Ui.WHITE, Thickness = 9 }, sun)
	Kit.pop(sun, 0, 0.6)
	local stage = Stage.new(root, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), pack, { shot = "face", aspect = Env.view().X / Env.view().Y, near = 1, bare = true, sink = -0.17 })
	stage.view.AnchorPoint = Kit.MID
	local name = L.name(pack)
	Ui.title(root, name, UDim2.new(0.5, 0, 1, -198), Ui.fitpx(name, 700, 96, true), Kit.MID)
	-- Призы: слева и справа по дуге.
	local rows = Goods.inside(data, pack)
	local half = math.ceil(#rows / 2)
	local reach = math.min(600, Env.view().X / Env.view().Y * 360 - 110)
	for i, row in rows do
		local left = i <= half
		local k = if left then i else i - half
		local n = if left then half else #rows - half
		local a = (k - (n + 1) / 2) * 0.62
		local x, y = (if left then -1 else 1) * reach * math.cos(a), 308 * math.sin(a) - 16
		local plate = Ui.panel(root, UDim2.new(0.5, x, 0.5, y - 48), UDim2.fromOffset(170, 176), TINT[row[1]] or C.violet, Kit.MID, "octo")
		Ui.sticker(plate, row[1], UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(176, 176)).Rotation = if left then -6 else 6
		Ui.tag(plate, if row[2] ~= "" then row[2] else row[3], UDim2.fromScale(0.5, 0.92), if row[2] ~= "" then 36 else 25, Ui.INK, Kit.MID, if left then -3 else 3)
		Kit.pop(plate, 0.3 + i * 0.08)
	end
	-- Что умеет зверь: по бокам от кнопки.
	local tag, color = Kit.rarity(pack)
	local wing = Env.view().X / Env.view().Y * 360 - 250 - 30
	wing = math.min(wing, 440)
	for i, s in pack.skills do
		local row = Ui.box(root, UDim2.new(0.5, if i <= 2 then -256 - wing else 262, 1, if i == 2 then -72 else -122), UDim2.fromOffset(wing, 50))
		Ui.sticker(row, s.pic, UDim2.fromOffset(26, 25), UDim2.fromOffset(58, 58)).Rotation = -6
		Ui.text(row, L.name(s), UDim2.fromOffset(60, 0), UDim2.fromOffset(wing - 62, 50), Ui.fitpx(L.name(s), wing - 66, 26, true), { align = Kit.LEFT })
	end
	Ui.tag(root, tag, UDim2.new(0.5, 268, 1, -78), 24, color, nil, -2)
	local times = Kit.boost(data, pack)
	local text = times .. " " .. L.t("pack_faster")
	Kit.pop(Ui.tag(root, text, UDim2.new(0.5, 0, 0, 44), 36, C.red, Kit.MID, -2), 0.7)
	Kit.pop(Kit.buy(root, pack, UDim2.new(0.5, 0, 1, -82), UDim2.fromOffset(480, 112), 50, Kit.MID).frame, 0.8)
	Kit.close(root, UDim2.new(1, -62, 0, 62), shut)
	local t = 0
	return { frame = root, update = function(dt: number)
		t += dt
		rays.Rotation = t * 7
		stage:update(dt)
	end, destroy = function()
		stage:destroy()
		root:Destroy()
	end }
end

function M.shop(ctx: any, data: any)
	local b, H = ctx.list, ctx.high
	local x = 0
	for i, pack in ctx.packs do
		local at, w = x, if i == 1 then 390 else 290
		ctx.row(x, w, function()
			local f = Ui.panel(b, UDim2.fromOffset(at, 0), UDim2.fromOffset(w, H), Color3.fromHex(pack.card), nil, "card")
			Ui.rays(f, UDim2.fromScale(0.5, 0.45), 0.24)
			table.insert(ctx.stages, Stage.new(f, UDim2.fromOffset(10, 40), UDim2.fromOffset(w - 20, H - 56), pack, { shot = "face", aspect = (w - 20) / (H - 56), near = if i == 1 then 0.92 else 0.84, bare = true, sink = 0.07 }))
			local name = L.name(pack)
			Ui.title(f, name, UDim2.new(0.5, 0, 0, 14), Ui.fitpx(name, w - 60, 50, true), V2(0.5, 0))
			local times = Kit.boost(data, pack)
			Ui.tag(f, times, UDim2.fromOffset(12, H - 104), 40, C.red, V2(0, 1), -5)
			Kit.buy(f, pack, UDim2.new(0.5, 0, 1, -16), UDim2.new(1, -36, 0, 70), 34, V2(0.5, 1))
		end)
		x += w + 12
	end
	local cell = math.floor((H - 50 - 12) / 2)
	for _, part in ctx.parts do
		x += 6
		local start = x
		ctx.row(x, 200, function()
			Ui.title(b, part.title, UDim2.fromOffset(start + 6, 4), 34)
		end)
		for first = 1, #part.rows, 2 do
			local at = x
			ctx.row(x, 212, function()
				for i = first, math.min(first + 1, #part.rows) do
					local item = part.rows[i]
					local f = ctx.card(b, UDim2.fromOffset(at, 50 + (i - first) * (cell + 12)), UDim2.fromOffset(212, cell), item)
					-- Плитка низкая: предмет слева, число справа. Высокая: предмет сверху, число под ним.
					local low = cell < 170
					local px = if low then cell - 52 else cell - 74
					local word = if item.gain then item.gain.short or item.gain.next else item.name
					Ui.sticker(f, item.key, if low then UDim2.fromOffset(px * 0.56, px * 0.5) else UDim2.new(0.5, 0, 0, px * 0.46), UDim2.fromOffset(px * 1.1, px * 1.1)).Rotation = -3
					if low then
						Ui.text(f, word, UDim2.fromOffset(px * 1.1, 10), UDim2.fromOffset(212 - px * 1.1 - 14, cell - 78), Ui.fitpx(word, 212 - px * 1.1 - 26, if item.gain then 36 else 25, true), { wrap = true })
					else
						Ui.tag(f, word, UDim2.new(0.5, 0, 1, -84), if item.gain then 30 else 22, Ui.INK, Kit.MID, -2)
					end
					ctx.buy(f, item, UDim2.new(0.5, 0, 1, -13), UDim2.new(1, -24, 0, 44), 25, V2(0.5, 1))
				end
			end)
			x += 224
		end
	end
end

M.side = true -- листается вбок
return M
