--!strict
-- Событие «Сияющее яйцо»: морж-почтальон у спавна отдаёт сто яиц тем, кто трижды съездил с пятью друзьями. Подробно в docs/event.md.
-- Числа и разбор отметок, общие для клиента, сервера и проверок.
local Eggs = require(script.Parent.Eggs)
local Zones = require(script.Parent.Zones)
local M = {
	ON = false, -- выключатель: true включает событие при следующем выпуске
	EGG = "egg_radiant",
	EGGS = 100,
	FRIENDS = 5, RIDES = 3,
	FAR = 1000, LONG = 45, LEAST = 600, -- поездка в зачёт: столько studs вдвоём, или столько секунд и не меньше LEAST
	AGE = 7, -- аккаунту друга столько дней: свежие вторые аккаунты не считаются
	WAIT = 90, -- между отметками одной пары столько секунд
	KEEP = 12, -- столько друзей помнит сохранение
	PULL = 60, -- раз в столько секунд сервер сверяет остаток
	DONE = 600, -- а когда кончились, реже: новых номеров уже не будет
	-- Морж стоит у выхода с дороги на площадь, лицом к местам появления. Гость стоит перед помостом, круг на снегу вокруг него.
	AT = CFrame.lookAt(Vector3.new(-85, 0, 191), Vector3.new(-18, 0, 168)),
	NEAR = 40, -- с такого расстояния морж отдаёт яйцо
	WALK = 1.5, SCENE = 8.7, -- столько гость идёт к моржу, столько длится всё вручение
}
M.SPOT = M.AT * CFrame.new(0, 0, -19.1) * CFrame.Angles(0, math.pi, 0)

-- Кто закончил, когда сияющие кончились, получает счастливое яйцо мира, до которого доехал: сильнее нельзя, это прыжок через миры.
function M.late(best: number): string
	return Eggs.lucky(Zones.indexAt(best))
end

export type Mark = { n: number, t: number }
export type Marks = { [string]: Mark }

function M.real(far: number, secs: number): boolean
	return far >= M.FAR or secs >= M.LONG and far >= M.LEAST
end

-- Почему поездка не в зачёт, или nil, если засчитана. was: прежняя отметка этого друга.
function M.why(far: number, secs: number, age: number, was: Mark?, now: number): string?
	if not M.real(far, secs) then
		return "far"
	elseif age < M.AGE then
		return "new"
	elseif was and was.n >= M.RIDES then
		return "full"
	elseif was and now - was.t < M.WAIT then
		return "soon"
	end
	return nil
end

-- Записывает поездку. Лишних друзей вытесняет самый слабый: собранного не теряют.
function M.add(marks: Marks, id: string, now: number): number
	local mark = marks[id]
	if not mark then
		local n, worst, low = 0, nil, math.huge
		for key, row in marks do
			n += 1
			local w = row.n * 1e11 + row.t
			if row.n < M.RIDES and w < low then
				worst, low = key, w
			end
		end
		if n >= M.KEEP and worst then
			marks[worst] = nil
		end
		mark = { n = 0, t = now }
		marks[id] = mark
	end
	mark.n, mark.t = math.min(M.RIDES, mark.n + 1), now
	return mark.n
end

-- Пять мест окна: сначала те, с кем накатано больше, при равенстве кто раньше.
function M.top(marks: Marks): { { id: string, n: number } }
	local list: { { id: string, n: number, t: number } } = {}
	for id, mark in marks do
		table.insert(list, { id = id, n = mark.n, t = mark.t })
	end
	table.sort(list, function(a: any, b: any): boolean
		return if a.n ~= b.n then a.n > b.n elseif a.t ~= b.t then a.t < b.t else a.id < b.id
	end)
	local out = {}
	for i = 1, math.min(M.FRIENDS, #list) do
		out[i] = { id = list[i].id, n = list[i].n }
	end
	return out
end

function M.full(marks: Marks): boolean
	local n = 0
	for _, mark in marks do
		n += if mark.n >= M.RIDES then 1 else 0
	end
	return n >= M.FRIENDS
end

return M
