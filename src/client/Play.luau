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
local Dish = require(script.Parent.play.Dish)

local Play = {}

export type Move = { name: string, at: number, time: number, k: number, dir: number } -- движение из Acting.MOVE, at в секундах от начала дела
export type Info = {
	yard: any, pet: any, -- двор (Yard.Item) и зверь (YardLife.Pet: rig, act, at)
	act: string, -- look, meet, push, climb, enter, pass, step, eat, warm, lie, sniff, peek, sit, listen, scratch (Walk.act)
	thing: Decor.Thing?, item: CFrame?, -- вещь и её место в мире: середина низа, лицом к -Z. nil: дело не у вещи
	from: number, to: number, long: number, seed: number, -- с какой по какую секунду двора, сколько длится; seed у всех экранов один
	point: Vector3, -- куда смотрит (мир)
	fan: boolean, alone: boolean, -- любимая вещь; за время дела у этой вещи больше никого
	wait: number?, -- столько секунд от начала дела сцена ещё строится: зверь стоит на месте и смотрит на вещь
	body: Walk.Body, spot: CFrame, -- размеры зверя (front, back, tail, w, tall, leg) и место плана в осях двора
}
export type Scene = {
	moves: { Move },
	keys: { Acting.Key }?, -- поза по ключам { t, каналы Acting.Pose }: крен, высота корпуса, лапы, хвост. Первый и последний ключ пустые
	raw: ((t: number, w: number, out: { [string]: Vector3 }) -> ())?, -- свои углы костей
	path: ((t: number) -> Acting.Place)?, -- корпус целиком в осях сцены, обычно Acting.path: шаг, прыжок на вещь (y высота верха), юз
	ground: ((x: number, z: number, t: number) -> number)?, -- высота опоры под лапой в осях двора, обычно Play.ground(info). Без неё лапы на снегу
	zone: Vector3?, -- вне этого круга (оси двора, Y: квадрат радиуса) опоры нет
	peak: number?, -- выше этого опоры нет нигде: части тела над ней по высоте вещи не проверяются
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
	return Kit.free(info, x, z, yaw)
end

-- Сцены вещей: src/client/play, по файлу на вещь или группу. Файл возвращает { вещь = function(k) }, k собирает Kit.
-- Функция возвращает k:done() или nil, если этому зверю тут нечего играть.
local SCENES: { [string]: (any) -> Scene? } = {}
for _, file in { script.Parent.play.Drum, script.Parent.play.Slide, script.Parent.play.Nest, script.Parent.play.Puff, script.Parent.play.Piano, script.Parent.play.Post, script.Parent.play.Box, script.Parent.play.Roll, script.Parent.play.Gong, script.Parent.play.Puffer, script.Parent.play.Slip, script.Parent.play.Carpet, script.Parent.play.Tile, script.Parent.play.Bench, script.Parent.play.Drift, script.Parent.play.Leaves, script.Parent.play.Snail, script.Parent.play.Tunnel, script.Parent.play.Tent, script.Parent.play.Hoop, script.Parent.play.Fence, script.Parent.play.Arch, script.Parent.play.Bowl, script.Parent.play.Shower, script.Parent.play.Stove, script.Parent.play.Pond, script.Parent.play.Lantern, script.Parent.play.Fire, script.Parent.play.Fir, script.Parent.play.Fish, script.Parent.play.Fountain, script.Parent.play.Bush, script.Parent.play.Pup, script.Parent.play.Cactus } :: { any } do
	for id, build in require(file) :: any do
		SCENES[id] = build
	end
end
Play.SCENES = SCENES
-- Ошибка в сцене не ломает двор и не проходит молча: один раз за сессию warn со зверем и вещью, Main шлёт его в журнал (Faults).
local told: { [string]: boolean } = {}
local function tell(info: Info, what: any)
	local pet: any = info.pet
	local key = `Play {if info.thing then info.thing.id else "dish"} {pet.s} {if pet.track and pet.track.k > 1.4 then "grown" else "small"}`
	if not told[key] then
		told[key] = true
		warn(`{key}: {what}`)
	end
end
-- Сломалась на ходу: зверь остаётся, где был, до конца дела, вещь и лапы больше не трогает; обратно его ведёт YardLife.
local function guard(info: Info, scene: any)
	local broken = false
	local last: any = { at = CFrame.identity, mood = "idle", speed = 0, up = 0, drag = false }
	for _, name in { "path", "ground", "raw", "step", "stop" } do
		local f = scene[name]
		if f then
			scene[name] = function(a: any, b: any, c: any): any
				local ok, value = true, nil
				if not broken or name == "stop" then
					ok, value = pcall(f, a, b, c)
					if not ok then
						broken = true
						tell(info, `{name} {value}`)
					end
				end
				if name == "path" then
					if ok and value then
						last = table.clone(value) -- двор переставляет место прямо в таблице
						return value
					end
					return table.clone(last)
				elseif name == "ground" then
					return if ok and value then value else 0
				end
				return nil
			end
		end
	end
end
-- 1 полная сцена, 2 тесная, 3 простая: сколько каких вышло, для tools/lab.
Play.count = { 0, 0, 0 }
Play.KNOWN = { chief = 671, guard = 671, imp = 669 } -- с этим зерном tools/lab мерил ход сцен для плана
-- Миска у входа: сцена одна на всех. nil: не дотянуться, тогда простая.
function Play.dish(info: Info): Scene?
	local ok, scene = pcall(Dish :: any, info)
	if not ok then
		tell(info, scene)
		return nil
	end
	return scene
end
function Play.act(info: Info): Scene?
	local build = if info.thing and (info.pet :: any).s ~= "hoop_cobra" then SCENES[info.thing.id] else nil -- кобре своих игр у вещей пока нет: подползает и рассматривает
	if not build or info.long < 3.4 then -- за три секунды сцену не сыграть
		return nil
	end
	local wait = info.wait or 0
	local function make(): Scene?
		local k = Kit.new(info, wait)
		local ok, scene = pcall(build, k)
		local spare = info.long - (k.ended or info.long) - 0.15
		if ok and scene and spare > 0.3 then -- сцена короче дела: начинает позже, а не стоит после конца
			ok, scene = pcall(build, Kit.new(info, math.min(wait + spare, 0.8)))
		end
		if not ok then
			tell(info, scene)
			return nil
		end
		if wait > 0 and (k.ended or 0) > info.long + 0.1 then -- начали позже, и домой он уже не успеет: в этот раз просто посмотрит
			return nil
		end
		return scene
	end
	local scene, kind = make(), 1
	for try = 1, 3 do -- кого-то задел бы: играет ту, чей ход знает план (Trips), потом её же тесной, а не влезла ни одна, просто посмотрит
		if scene and Kit.safe(info, scene) then
			break
		end
		scene = nil
		if try == 3 then
			break
		end
		kind = try
		info.seed = Play.KNOWN[(info.pet :: any).kind] or 671
		;(info :: any).shut = try == 2
		scene = make()
	end
	Play.count[if scene then kind else 3] += 1
	if scene then
		guard(info, scene)
	end
	return scene
end

-- Стройка сцены по кусочкам: дело известно из плана за секунды, и целиком в один кадр она видна рывком.
-- plan ставит в очередь, work каждый кадр строит не дольше budget секунд, finish достраивает сразу, drop: дело отменили.
export type Job = { info: Info, co: thread?, scene: Scene?, start: number, rush: boolean? } -- co: ещё строится; start: секунда двора, к которой нужна
local queue: { Job } = {}
function Play.plan(info: Info): Job
	local job: Job = { info = info, co = nil, scene = nil, start = info.from }
	job.co = coroutine.create(function()
		job.scene = Play.act(info)
	end)
	table.insert(queue, job)
	return job
end
function Play.drop(job: Job)
	job.co = nil
	local i = table.find(queue, job)
	if i then
		table.remove(queue, i)
	end
end
local function push(job: Job, till: number)
	local co = job.co :: thread
	Kit.slice(co, till)
	if coroutine.status(co) == "dead" then
		Play.drop(job)
	end
end
-- dt: длина кадра. На слабом телефоне кадр длиннее и в него помещается больше, а срочная сцена (job.rush: зверь уже у вещи) берёт вчетверо, иначе не успеет.
local SLICE = 0.0008 -- за кадр 0,8 мс, в спешке на слабом телефоне до 1,8 (предел 2)
function Play.work(dt: number, most: number?) -- most: сколько секунд можно занять (прибор)
	if not queue[1] then
		return
	end
	local rush = false
	for _, job in queue do
		rush = rush or job.rush == true
	end
	local slow = math.max(1, 60 * dt)
	local till = os.clock() + (if most then most elseif rush then SLICE * math.min(2.2, slow * slow) else SLICE * math.min(2, slow))
	while queue[1] and os.clock() < till do
		local first = queue[1]
		for _, job in queue do
			first = if job.start < first.start then job else first
		end
		push(first, till)
	end
end
function Play.finish(job: Job): Scene?
	while job.co do
		push(job, math.huge)
	end
	return job.scene
end

return Play
