--!strict
-- Предложение зверя за Robux: в лагере после итога заезда. Первый раз, когда игрок доехал до леса,
-- дальше не чаще раза в десять минут и не больше двух раз за вход. Цена настоящая, из Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Products = require(Shared:WaitForChild("Products"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Sound = require(script.Parent.Sound)

local Offer = {}
local C, V2 = Ui.C, Vector2.new
local LEFT = Enum.TextXAlignment.Left
local GAP, TIMES = 600, 2
-- Сначала топовый.
local PACKS = {
	{ key = "PhoenixPack", pet = "phoenix", color = C.blue, extra = { { "treat", 20 }, { "potion_luck", 3 } } },
	{ key = "StarterPack", pet = "storm_wolf", color = C.orange, extra = { { "potion_speed", 3 }, { "potion_coins", 3 } } },
}

local layer: Frame
local sheet: ImageLabel? = nil
local wares = "" -- что показано
local rig: Rig.Rig? = nil
local spin: ImageLabel? = nil
local clock, times, last, seen = 0, 0, -math.huge, nil :: number?

function Offer.close()
	if rig then
		rig:destroy()
		rig = nil
	end
	if sheet then
		sheet:Destroy()
		sheet, spin = nil, nil
		Hud.quiet(Hud.window ~= nil)
	end
end

function Offer.show(pack: any)
	Offer.close()
	Hud.quiet(true)
	local f = Ui.sheet(layer, if Ui.phone() then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 74, 0.52, 0), UDim2.fromOffset(860, 500), nil, pack.color, Ui.fill(872, 540))
	f.Name = "Offer"
	sheet, wares = f, pack.key
	clock = 0
	-- Свои лучи: крупнее и медленно идут по кругу.
	spin = Ui.rays(f, UDim2.fromOffset(250, 250), 0.34)
	local r = Party.petRig(pack.pet, "normal", 10)
	r.direct = true
	r:place(CFrame.identity)
	for _ = 1, 20 do
		Animator.step(r, 1 / 30, CFrame.identity, "idle", 0)
	end
	rig = r
	local view = Ui.model(f, r, UDim2.fromOffset(238, 226), UDim2.fromOffset(600, 540))
	view.ZIndex = 2
	local pop = Ui.scale(view, if Env.test then 1 else 0.2)
	Ui.tween(pop, 0.6, { Scale = 1 })
	local x = 494
	local pet = PetData.pets[pack.pet]
	local name = L.name(pet)
	Ui.tag(f, L.name(PetData.RARITY[pet.rarity]), UDim2.fromOffset(x, 40), 22, Ui.RANK[pet.rarity], nil, -3)
	Ui.title(f, name, UDim2.fromOffset(x, 88), Ui.fitpx(name, 330, 66, true)).ZIndex = 3
	Ui.text(f, L.t("pack_bond"), UDim2.fromOffset(x, 164), UDim2.fromOffset(330, 66), 26, { align = LEFT, wrap = true, top = true })
	-- Что ещё лежит в наборе.
	for i, row in pack.extra do
		local c = Ui.panel(f, UDim2.fromOffset(x + (i - 1) * 160, 244), UDim2.fromOffset(150, 118), C.ink)
		Ui.sticker(c, row[1], UDim2.new(0.5, -14, 0.5, -8), UDim2.fromOffset(124, 124)).Rotation = -5
		Ui.text(c, "×" .. row[2], UDim2.new(1, -72, 1, -50), UDim2.fromOffset(62, 36), 30)
	end
	local buy = Ui.button(f, L.t("buy"), UDim2.fromOffset(x, 378), UDim2.fromOffset(310, 88), C.yellow, function()
		Hud.buy(pack.key)
	end, { pic = "card", px = 38, align = LEFT })
	buy.frame.Name = "Buy"
	buy.label.Position, buy.right.Position = UDim2.fromOffset(26, 0), UDim2.fromOffset(2, 0)
	Hud.price(pack.key, buy.right)
	Ui.text(f, L.t("offer_once"), UDim2.fromOffset(50, 446), UDim2.fromOffset(400, 32), 26).ZIndex = 3
	local close = Ui.button(f, "", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(74, 79), C.yellow, Offer.close, { anchor = V2(0.5, 0.5), pic = "octo" })
	Ui.pic(close.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(36, 36), Ui.INK, V2(0.5, 0.5))
	close.frame.Name, close.frame.Rotation = "Close", 6
	if not Env.test then
		Sound.play("win")
	end
end

-- Что ещё можно предложить: продаётся, не куплено, игроку разрешено.
function Offer.pick(data: any): any
	for _, pack in PACKS do
		local def = Products.products[pack.key]
		if Hud.sold(pack.key) and (data.purchases[pack.key] or 0) == 0 and (not def.paidRandom or Env.player:GetAttribute("PaidRandomAllowed")) then
			return pack
		end
	end
	return nil
end

-- Раз в секунду, когда игрок свободен в лагере и ничем не занят. true: окно вышло.
function Offer.tick(): boolean
	local data = State.data
	if not data then
		return false
	end
	if data.runs <= (seen or data.runs) or data.best < Zones.list[2].start or times >= TIMES or os.clock() - last < GAP then
		return false
	end
	local pack = Offer.pick(data)
	if not pack then
		return false
	end
	seen, times, last = data.runs, times + 1, os.clock()
	Offer.show(pack)
	return true
end

function Offer.update(dt: number)
	if not seen and State.data then
		seen = State.data.runs -- сразу при входе не предлагаем: только после заезда
	end
	if sheet and (Hud.window or not Hud.home() or (State.data.purchases[wares] or 0) > 0) then
		Offer.close() -- открыли окно, уехали или купили
	end
	if rig then
		clock += dt
		Animator.step(rig, dt, CFrame.Angles(0, math.sin(clock * 0.7) * 0.35, 0), "idle", 0);
		(spin :: ImageLabel).Rotation = clock * 9
	end
end

function Offer.init()
	layer = Ui.screen("Offer", 5)
	-- Нажали на набор в лагере: то же окно, со зверем и всем, что внутри.
	Hud.offer = function(key: string)
		for _, pack in PACKS do
			if pack.key == key then
				Offer.show(pack)
			end
		end
	end
end

return Offer
