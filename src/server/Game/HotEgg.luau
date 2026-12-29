--!strict
-- Горячее яйцо на сервере: кому и где покатится, верить ли ловле, кто вылупился. Правила пути в shared/Egg3, сани проигрывает Runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Egg3 = require(Shared.Egg3)
local Eggs = require(Shared.Eggs)
local Sim = require(Shared.Sim)
local Zones = require(Shared.Zones)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Push = require(script.Parent.Push)
local Runs = require(script.Parent.Runs)

local Hot = {
	sure = nil :: ((Player, Player) -> boolean)?, -- этим двоим яйцо покатится наверняка: первая поездка вдвоём (Together)
	done = nil :: ((Player, Player) -> ())?, -- довезли
}
Hot.CHANCE, Hot.DAY = 0.5, 2 -- вероятность на заезд вдвоём и сколько таких питомцев в сутки может получить игрок, кем бы он ни ехал
Hot.random = Random.new()
Hot.HOLD = 0.6 -- раньше этого после толчка друг поймать не мог: он ещё не видел, что яйцо подлетело

-- wheel: кто рулит сейчас, ему и вписывать ответ в ленту. Держит яйцо другой.
type Side = { driver: Player, guest: Player, wheel: Player, egg: Egg3.Spec?, caught: number, given: boolean }

local function today(): number
	return math.floor(os.time() / 86400)
end
local function left(player: Player): number
	local data = P.get(player)
	return if not data then 0 elseif data.HotEgg.Day == today() then Hot.DAY - data.HotEgg.Got else Hot.DAY
end

-- Решает, будет ли яйцо в этом заезде. Из яйца не вылупится никто дальше мира, до которого доехали оба: сильный друг не подарит чужой мир.
function Hot.offer(side: Side, run: any): Egg3.Spec?
	local s = Runs.sim(side.driver)
	local mine, his = P.get(side.driver), P.get(side.guest)
	if not s or not mine or not his then
		return nil
	end
	local sure = Hot.sure ~= nil and Hot.sure(side.driver, side.guest)
	if not sure and (left(side.driver) < 1 or left(side.guest) < 1 or Hot.random:NextNumber() >= Hot.CHANCE) then
		return nil
	end
	-- Обещанному яйцу место ищут настойчивее: с одного раза на иной дороге место находится реже, чем в четверти случаев. Все попытки до 6 мс, один раз за заезд.
	local egg: Egg3.Spec? = nil
	for _ = 1, if sure then 40 else 1 do
		egg = Egg3.place(run.seed, run.home, run.open, run.stats.cruise, function()
			return Hot.random:NextNumber()
		end)
		if egg then
			break
		end
	end
	if egg then
		egg.zone = math.min(egg.zone, Zones.indexAt(mine.Best), Zones.indexAt(his.Best))
		side.egg = egg
		Egg3.begin(s, egg, Sim.clear)
	end
	return egg
end

-- Друг говорит, поймал или нет. Яйцо должно быть в воздухе у самого сервера, и на каждый полёт верим один раз.
function Hot.hand(side: Side, ok: boolean)
	local s = Runs.sim(side.driver)
	local egg = s and s.egg3
	if not egg or egg.mode ~= "air" or egg.outs == side.caught or egg.t < Hot.HOLD then
		return
	end
	side.caught = egg.outs
	local kind = if ok then Egg3.CATCH else Egg3.DROP
	if Runs.help(side.driver, kind) then
		Push("Pair.Help"):Fire(side.wheel, kind)
	end
end

-- Сани на сервере доехали с яйцом до места: питомец сразу у обоих, даже если дальше связь пропадёт.
-- Каждому своя запись, место в сумке освобождает Pets.give.
function Hot.check(side: Side)
	local s = Runs.sim(side.driver)
	if not s or not s.hatched or side.given then
		return
	end
	side.given = true
	if Hot.done then
		Hot.done(side.driver, side.guest)
	end
	local egg = Eggs.eggs[Eggs.forZone(s.hatched.zone)]
	local species = Eggs.species(egg, 1, Hot.random:NextNumber())
	local mutation = Eggs.mutation(Hot.random:NextNumber(), 1)
	local tier = Eggs.tier(Hot.random:NextNumber(), 1)
	for _, player in { side.driver, side.guest } do
		local data = P.get(player)
		if data then
			local _, isNew = Pets.give(player, data, species, mutation, nil, tier)
			data.HotEgg = { Day = today(), Got = Hot.DAY - left(player) + 1 }
			P.changed(player)
			Push("Pair.Pet"):Fire(player, { s = species, m = mutation, g = tier, new = isNew })
		end
	end
end

return Hot
