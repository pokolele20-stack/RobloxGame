--!strict
-- Что зверь делает с вещью двора. YardLife зовёт Play.act один раз, когда дело началось; время, место и поворот уже решил план (Shared/Walk).
-- nil: простая сцена YardLife (понюхал, свой номер, посмотрел на хозяина).
--
-- Оси сцены: x вправо от зверя, z назад, 0 там, где план его поставил (мордой к вещи), высота от снега. t: секунды от начала дела.
-- Кто зашёл посреди дела, начинает с середины, поэтому всё, кроме step, считается от t и ничего не помнит.
-- Дело обрывается в любой миг: гладят, хозяин вернулся, вещь взяли, пришла правка. YardLife сразу зовёт stop, сам спускает зверя прыжком или возвращает шагом
-- на место плана и переливает позу. Второй раз то же дело не начинается. То же случится в конце, если path не вернул зверя к нулю.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Decor = require(Shared:WaitForChild("Decor"))
local Walk = require(Shared:WaitForChild("Walk"))
local Acting = require(script.Parent.Acting)
local Tops = require(script.Parent.Tops)
local Kit = require(script.Parent.play.Kit)

local Play = {}

export type Move = { name: string, at: number, time: number, k: number, dir: number } -- движение из Acting.MOVE, at в секундах от начала дела
export type Info = {
	yard: any, pet: any, -- двор (Yard.Item) и зверь (YardLife.Pet: rig, act, at)
	act: string, -- look, meet, push, climb, enter, pass, step, eat, warm, lie, sniff, peek, sit, listen, scratch (Walk.act)
	thing: Decor.Thing?, item: CFrame?, -- вещь и её место в мире: середина низа, лицом к -Z. nil: дело не у вещи
	from: number, to: number, long: number, seed: number, -- с какой по какую секунду двора, сколько длится; seed у всех экранов один
	point: Vector3, -- куда смотрит (мир)
	fan: boolean, alone: boolean, -- любимая вещь; за время дела у этой вещи больше никого
	body: Walk.Body, spot: CFrame, -- размеры зверя (front, back, tail, w, tall, leg) и место плана в осях двора
}
export type Scene = {
	moves: { Move },
	keys: { Acting.Key }?, -- поза по ключам { t, каналы Acting.Pose }: крен, высота корпуса, лапы, хвост. Первый и последний ключ пустые
	raw: ((t: number, w: number, out: { [string]: Vector3 }) -> ())?, -- свои углы костей
	path: ((t: number) -> Acting.Place)?, -- корпус целиком в осях сцены, обычно Acting.path: шаг, прыжок на вещь (y высота верха), юз
	ground: ((x: number, z: number, t: number) -> number)?, -- высота опоры под лапой в осях двора, обычно Play.ground(info). Без неё лапы на снегу
	look: { { any } }?, -- { с секунды, "thing" | "owner" | "" | Vector3 мира, доля }: на кого смотрит голова
	cues: { { any } }?, -- { секунда, звук двора, сила }, см. cue в Yard
	day: { from: number, at: number, long: number, rate: number }?, -- номер вида: с секунды from играет кусок его дня (PART) с секунды at
	step: ((t: number, dt: number) -> ())?, stop: (() -> ())?, -- step каждый кадр после расчёта места, до расчёта костей; stop ровно один раз, когда дело кончилось или оборвалось: вещь возвращается в покой
}

-- Высота верха вещи под точкой сцены.
function Play.top(info: Info, x: number, z: number): number
	local p = info.spot * Vector3.new(x, 0, z)
	return if info.thing then Tops.yard(info.thing, p.X, p.Z) else 0
end
-- Опора для Scene.ground: верх вещи. dip: насколько он сейчас прогнулся (барабан, пуф) в точке осей двора.
function Play.ground(info: Info, dip: ((x: number, z: number, t: number) -> number)?): (number, number, number) -> number
	local thing = info.thing
	return function(x: number, z: number, t: number): number
		local up = if thing then Tops.yard(thing, x, z) else 0
		return if dip and up > 0 then math.max(0, up - dip(x, z, t)) else up
	end
end
-- Поместится ли тело в точке сцены (yaw влево от взгляда), не задев других вещей и зверей за всё дело. Своя вещь не считается.
function Play.free(info: Info, x: number, z: number, yaw: number?): boolean
	local at = info.spot * CFrame.new(x, 0, z) * CFrame.Angles(0, yaw or 0, 0)
	local look, others = at.LookVector, {}
	local w = math.atan2(-look.X, -look.Z)
	for _, t in info.yard.list do
		if t ~= info.thing then
			table.insert(others, t)
		end
	end
	if not Walk.fits(Walk.field(Walk.boxes(others)), info.body, at.X, at.Z, w, 0.1) then
		return false
	end
	for _, k in info.yard.tracks or {} do
		if k.role ~= info.pet.role then
			for t = info.from, info.to, 0.25 do
				local a, b, c = Walk.place(k, t)
				if Walk.here(k, t) and Walk.touch(info.body, at.X, at.Z, w, k.body, a, b, c, 0.1) then
					return false
				end
			end
		end
	end
	return true
end

-- Сцены вещей: src/client/play, по файлу на вещь или группу. Файл возвращает { вещь = function(k) }, k собирает Kit.
-- Функция возвращает k:done() или nil, если этому зверю тут нечего играть.
local SCENES: { [string]: (any) -> Scene? } = {}
for _, file in { script.Parent.play.Drum } :: { any } do
	for id, build in require(file) :: any do
		SCENES[id] = build
	end
end
Play.SCENES = SCENES
function Play.act(info: Info): Scene?
	local build = if info.thing then SCENES[info.thing.id] else nil
	if not build or info.long < 3.4 then -- за три секунды сцену не сыграть
		return nil
	end
	local ok, scene = pcall(build, Kit.new(info))
	if not ok then
		warn(`Play {(info.thing :: any).id} {info.pet.s}: {scene}`)
	end
	return if ok then scene else nil
end

return Play
