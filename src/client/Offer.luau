--!strict
-- Предложение зверя за Robux: в лагере после итога заезда. Первый раз после третьего заезда,
-- дальше не чаще раза в десять минут и не больше двух раз за вход. Цена настоящая, из Roblox.
-- Само окно рисует вид из looks: A, B или C. Что лежит в наборе, сказано в shared/Packs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared:WaitForChild("Products"))
local Packs = require(Shared:WaitForChild("Packs"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local LOOKS: { [string]: any } = { A = require(script.Parent.looks.A), B = require(script.Parent.looks.B), C = require(script.Parent.looks.C) }

local Offer = { look = "A" }
local GAP, TIMES, RUNS = 600, 2, 3

local layer: Frame
local sheet: any = nil
local wares = "" -- что показано
local times, last, seen = 0, -math.huge, nil :: number?

function Offer.close()
	if sheet then
		sheet.destroy()
		sheet = nil
		Hud.quiet(Hud.window ~= nil)
	end
end

function Offer.show(pack: any)
	Offer.close()
	Hud.quiet(true)
	wares = pack.key
	sheet = LOOKS[Offer.look].offer(layer, pack, State.data, Offer.close)
	if not Env.test then
		Sound.play("win")
	end
end

-- Что ещё можно предложить: продаётся, не куплено, игроку разрешено.
function Offer.pick(data: any): any
	for _, pack in Packs.list do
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
	if data.runs <= (seen or data.runs) or data.runs < RUNS or times >= TIMES or os.clock() - last < GAP then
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
	if sheet then
		sheet.update(dt)
	end
end

function Offer.init()
	layer = Ui.screen("Offer", 5)
	-- Нажали на набор в лагере: то же окно, со зверем и всем, что внутри.
	Hud.offer = function(key: string)
		for _, pack in Packs.list do
			if pack.key == key then
				Offer.show(pack)
			end
		end
	end
end

return Offer
