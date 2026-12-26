--!strict
-- Тренировка вдвоём: игрок и один зверь тянут груз в мире этого зверя. Правила и счёт общие для сервера и клиента.
-- Один рывок это 1 метр и опыт в половину уровня, поэтому 200 рывков это примерно один уровень.
-- Таблички по бокам: пойманная умножает один рывок. Поймал подряд, следующая дороже; пропустил, лесенка с начала.
local PetData = require(script.Parent.PetData)
local Track = require(script.Parent.Track)

local D = {}

D.TIME = 35 -- секунд тяги
D.RATE = 3 -- рывков в секунду: чаще зверь не успевает упереться
D.LADDER = { 1.5, 1.7, 2, 2.5, 3, 4, 5 }
D.FLAG = 100 -- метров до флага: за него один раз на зверя дают лакомство
-- Помощь за Robux: табличка появляется один раз за тренировку и ждёт stay секунд. x100 это не меньше уровня.
D.HELP = { { key = "Pull50", mult = 50, at = 11, stay = 6 }, { key = "Pull100", mult = 100, at = 22, stay = 6 } }

export type Board = { at: number, stay: number, side: number, row: number } -- side -1 слева, 1 справа; row 1..3 сверху вниз

-- Опыт за один рывок.
function D.xp(level: number): number
	return math.max(3, math.ceil(level / 2))
end

-- Опыт помощи за Robux. Малышу рывок даёт мало: ×100 не должно быть слабее бесплатного лакомства (900).
function D.helpXp(level: number, mult: number): number
	return mult * math.max(9, level) -- ×100 всегда не меньше уровня
end

-- Когда и где появятся таблички. Сервер по тем же числам проверяет, что пойманная табличка уже была на экране.
function D.boards(seed: number): { Board }
	local rand = Track.rng(seed)
	local out: { Board } = {}
	local at, side = 2.6, if rand() < 0.5 then -1 else 1
	while at < D.TIME - 2 do
		local stay = math.max(1.35, 2.2 - #out * 0.07)
		-- Справа висит платная: обычные в это время только слева.
		local free = true
		for _, help in D.HELP do
			free = free and (at + stay < help.at or at > help.at + help.stay)
		end
		side = if not free then -1 elseif rand() < 0.7 then -side else side
		table.insert(out, { at = at, stay = stay, side = side, row = 1 + math.floor(rand() * 3) })
		at += stay + 0.25 + rand() * 0.5
	end
	return out
end

-- Во сколько раз умножит табличка, если перед ней поймано подряд streak штук.
function D.mult(streak: number): number
	return D.LADDER[math.clamp(streak + 1, 1, #D.LADDER)]
end

-- Отдохнул ли зверь: одна тренировка на каждую трассу (окно меняется раз в 5 минут для всего сервера).
function D.rested(pet: { t: number? }, window: number): boolean
	return (pet.t or -1) < window -- меньше бывает на сервере, где трассу не меняли: это те же пять минут
end

-- Поместится ли в зверя ещё mult рывков. Перед самым взрослением помощь за Robux пропала бы почти целиком.
function D.room(pet: { x: number }, mult: number): boolean
	return pet.x + D.helpXp(PetData.level(pet.x), mult) <= PetData.levelXp(PetData.MAX_LEVEL)
end

function D.grown(pet: { x: number }): boolean
	return PetData.level(pet.x) >= PetData.MAX_LEVEL
end

return D
