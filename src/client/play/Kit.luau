--!nonstrict
-- Общий набор сцен у вещей: тело зверя в мерах, время кусками, путь, касания точкой тела, ответ вещи.
-- Как писать сцену. Файл в src/client/play возвращает { вещь = function(k) ... return k:done() end }, имя файла дописать в список в Play.luau. Образец: Drum.luau.
--   local t = k:notice()                     нрав: заметил и решился, t: с какой секунды начинать дело
--   t = k:go(t, x, z, yaw)                   подошёл шагом; k:stand("nose", цель) говорит, где встать, чтобы нос достал
--   t = k:leap(t, x, z, y, up)               прыжок одной дугой, время даёт тяжесть; k:bounce({ высоты }, прогиб) отскоки; k:climb(...) влезает по ноге; k:skid юзом; k:glide полёт парящего
--   k:touch("nose", начал, коснулся, держит до, отпустил, место)      точка тела ложится на место ровно в срок. Точки: Points.luau (nose brow chin trunk tail armL finR hornL tentAL belly back rump sideL)
--   k:press(1, удар, держит до, место)       правая передняя лапа, -1 левая
--   k:toy("Top", function(t) return CFrame, растяжение end)          узел вещи отвечает; из покоя выходит не раньше касания
--   k:pose(a, b, c, d, { neck = .2 })        поза держится с b до c, входит с a, выходит к d; k:move("shake", с, длина); k:look; k:cue(с, "thud", сила)
--   t = k:descend(t, up)                     спрыгнул с вещи туда, куда смотрит (повернуться к снегу: k:bounce(..., k:away())), развернётся уже на снегу
--   k:rear(с, наверху, удар, угол)           встал на дыбы и опустил передние; k:snow(с, середина, радиус, сила) снег из-под краёв
--   k:finish(t)                              отдача до секунды, взгляд на хозяина, шагом на место. После него стоять нечему: лишнее время Play сам отдаёт началу (lead)
--   k.full всё время дела: по нему считать, сколько раз повторить; k.long меньше на сдвиг начала
-- Меры только от тела: k.h рост, k.len нога, k.foot, k.body.nose, k:tip("nose"). k.kind тело (hop paw hoof heavy low hand bird fly tent), k.temper нрав, k.fan любимая вещь, k.joke редкая шутка, k.big выросший.
-- Мерить: tools/lab/run.sh check drum. Смотреть: tools/lab/run.sh play:drum:storm_wolf; рядами: tools/lab/rows.sh drum small "storm_wolf phoenix".
-- Всё, что собирает набор, считается от t и ничего не помнит: кто зашёл посреди сцены, видит то же.
-- Оси сцены как в Play: x вправо от зверя, z назад, 0 его место у вещи, y от снега. Оси вещи: лицо к -z.
local Acting = require(script.Parent.Parent.Acting)
local Decor = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Decor"))
local Fx = require(script.Parent.Parent.Fx)
local Tops = require(script.Parent.Parent.Tops)
local Walk = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Walk"))
local Reach = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Reach"))
local YardDecor = require(script.Parent.Parent.YardDecor)
local Points = require(script.Parent.Points)
local Hover = require(script.Parent.Hover)

local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local sin, cos, max, min, abs, exp, sqrt, clamp = math.sin, math.cos, math.max, math.min, math.abs, math.exp, math.sqrt, math.clamp
local G = 85 -- тяжесть двора

local Kit = { G = G }

-- Девять тел и семь нравов: docs/build/things.md, 3.3 и 3.4.
local KIND: { [string]: { string } } = {
	hop = { "frost_jerboa", "ember_tarsier" }, paw = { "storm_wolf", "night_panther", "sun_lion", "dune_ammit" },
	hoof = { "snow_markhor", "spirit_stag", "celestial_qilin", "lava_babirusa", "shatter_bull" }, heavy = { "frost_mammoth", "candy_baku", "grove_tortoise", "toxic_hydra", "void_tarasque", "walrus_pup", "prism_ceratops" },
	low = { "sand_moloch", "shroom_armadillo", "crystal_dimetrodon", "leaf_pangolin" }, hand = { "magma_therizino", "yeti_king", "prism_mantis" },
	bird = { "moss_shoebill", "dune_secretary", "nebula_quetzal", "phoenix", "inferno_dragon" },
	fly = { "frost_narwhal", "candy_glaucus", "toxic_angler", "star_anomalocaris", "astral_leviathan", "candy_hippocampus", "moon_moth", "crystal_dragon" },
	tent = { "candy_kraken", "crystal_nautilus" },
}
local TEMPER: { [string]: { string } } = {
	brave = { "storm_wolf", "lava_babirusa", "prism_mantis", "inferno_dragon", "shatter_bull" }, naughty = { "frost_jerboa", "shroom_armadillo", "moon_moth", "night_panther", "candy_kraken", "toxic_hydra", "crystal_nautilus", "walrus_pup" },
	shy = { "leaf_pangolin", "toxic_angler", "ember_tarsier", "spirit_stag", "star_anomalocaris" }, sleepy = { "candy_baku", "void_tarasque", "grove_tortoise", "crystal_dimetrodon", "candy_glaucus", "yeti_king" },
	proud = { "snow_markhor", "sun_lion", "frost_narwhal", "nebula_quetzal", "crystal_dragon", "phoenix", "hoop_cobra" }, kind = { "celestial_qilin", "candy_hippocampus", "frost_mammoth", "magma_therizino", "astral_leviathan", "prism_ceratops" },
	stern = { "dune_ammit", "dune_secretary", "moss_shoebill", "sand_moloch" },
}
local function flip(t: { [string]: { string } }): { [string]: string }
	local out = {}
	for name, list in t do
		for _, s in list do
			out[s] = name
		end
	end
	return out
end
Kit.KIND, Kit.TEMPER = flip(KIND), flip(TEMPER)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Подъём от a до b, держится, спад от c до d.
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / max(1e-4, b - a)) * (1 - ease((t - c) / max(1e-4, d - c)))
end
Kit.ease, Kit.hill = ease, hill
-- Качнулось в миг at и затухает: начинает из нуля со скоростью amp * w.
function Kit.ring(t: number, at: number, amp: number, w: number, damp: number): number
	local s = t - at
	return if s <= 0 then 0 else amp * sin(w * s) * exp(-damp * s)
end
-- Отклонилось сразу на amp и вернулось с качанием.
function Kit.sway(t: number, at: number, amp: number, w: number, damp: number): number
	local s = t - at
	return if s <= 0 then 0 else amp * cos(w * s) * exp(-damp * s)
end

export type Where = Vector3 | ((t: number) -> Vector3)
type Hill = { number | { [string]: any } }
export type K = {
	info: any, s: string, kind: string, temper: string, big: boolean, h: number, body: any, long: number, seed: number, rig: any, fan: boolean, air: boolean, two: boolean,
	thing: CFrame, item: any, dir: number, legs: { any }, len: number, foot: { front: number, back: number, mid: number, half: number, wide: number, r: number, toe: number },
	stops: { any }, hills: { any }, moves: { any }, looks: { any }, cuelist: { any }, touches: { any }, paws: { [string]: { any } }, toys: { any }, closes: { any }, hops: { any }, raws: { any }, curves: { any }, climbs: { any }, snows: { any }, lead: number, full: number, ended: number?, -- full: всё время дела; сколько раз что-то сделать, считать по нему, а не по long, иначе со сдвигом начала счёт другой
	
	dip: ((number, number, number) -> number)?, floor: ((x: number, z: number) -> number)?, draw: number?, [string]: any,
}
-- Сцену строят по кусочкам, пока зверь идёт к вещи (Play.work): здесь стройка отдаёт кадр, если её время в нём вышло. Во всех длинных местах сборки.
local due: number? = nil
function Kit.breathe()
	if due and os.clock() > due then
		due = nil
		coroutine.yield()
	end
end
-- Построить ещё кусочек, до секунды till (os.clock).
function Kit.slice(co: thread, till: number)
	due = till
	local ok, why = coroutine.resume(co)
	due = nil
	if not ok then
		warn(`Play: {why}`)
	end
end
Walk.rest = Kit.breathe
-- Карта двора без своей вещи и где в это время ходят остальные: считаются один раз на дело.
type Clear = { field: any, walks: { { any } }, pose: any, own: any, near: { { any } } } -- pose: размах стоя, own: своя земля, near: у кого рядом своё дело: { с, по, земля, путь }
local function clear(info: any): Clear
	local others = {}
	for _, t in info.yard.list do
		if t ~= info.thing then
			table.insert(others, t)
		end
	end
	local s, size, look = info.pet.s, info.pet.track.k, info.spot.LookVector
	local out: Clear = {
		field = Walk.field(Walk.boxes(others)), walks = {}, pose = Reach.of(s, "stand", size), near = {},
		own = Walk.turf(s, size, info.spot.X, info.spot.Z, math.atan2(-look.X, -look.Z), info.thing),
	}
	for _, k in info.yard.tracks or {} do
		if k.role ~= info.pet.role then
			local still = Reach.of(k.s, "stand", k.k)
			for _, act in k.acts do
				for _, t in if act.cx >= 0 and act.a < info.to and act.b > info.from then info.yard.list else {} do
					if t.cx == act.cx and t.cz == act.cz then
						local a, b, c = Walk.place(k, act.a)
						table.insert(out.near, { act.a, act.b, Walk.turf(k.s, k.k, a, b, c, t), k })
					end
				end
			end
			local was: { any }? = nil
			for t = info.from, info.to, 0.25 do
				if Walk.here(k, t) then
					local a, b, c = Walk.place(k, t)
					if not was or was[2] ~= a or was[3] ~= b or was[4] ~= c then -- стоит: второй раз мерить нечего
						was = { k.body, a, b, c, still }
						table.insert(out.walks, was :: { any })
					end
				end
			end
			Kit.breathe()
		end
	end
	return out
end
-- Не заденет ли тело вещи и ограду. Walk знает расстояния не дальше 14 (Walk.CAP: выше дорого всем), а полуширина выросшего йети 17,6, и он отвечал «занято» даже там, где зверь стоит.
-- Круги пошире меряем здесь точно, по самим вещам и ограде; таких зверей единицы, остальные платят одну проверку.
local MOST = 13.5
type Wide = { slim: any, discs: { { number } } }
local slims: { [any]: Wide | boolean } = setmetatable({}, { __mode = "k" }) :: any
local function broad(body: any): Wide | boolean
	local wide = {}
	for _, d in body.discs do
		if d[2] > MOST then
			table.insert(wide, d)
		end
	end
	if #wide == 0 then
		return false
	end
	local slim = table.clone(body)
	slim.R = min(body.R, MOST)
	slim.discs = {}
	for i, d in body.discs do
		slim.discs[i] = { d[1], min(d[2], MOST) }
	end
	return { slim = slim, discs = wide }
end
function Kit.fits(field: any, body: any, x: number, z: number, w: number, gap: number): boolean
	local own = slims[body]
	if own == nil then
		own = broad(body)
		slims[body] = own
	end
	if not own then
		return Walk.fits(field, body, x, z, w, gap)
	elseif not Walk.fits(field, (own :: Wide).slim, x, z, w, gap) then
		return false
	end
	for _, d in (own :: Wide).discs do
		local px, pz, r = x + sin(w) * d[1], z + cos(w) * d[1], d[2] + gap
		local side, back = Walk.GATE - abs(px), Walk.TO - pz -- посередине заднего забора калитка
		if min(Walk.SIDE - abs(px), pz - Walk.FROM, if side <= 0 then back elseif back > 0 then sqrt(side * side + back * back) else side) < r then
			return false
		end
		for _, o in field.boxes do
			local a, b = max(0, abs(px - o.x) - o.hx), max(0, abs(pz - o.z) - o.hz)
			if a * a + b * b < r * r then
				return false
			end
		end
	end
	return true
end
-- Поместится ли тело в точке сцены (yaw влево от взгляда), не задев других вещей и зверей за всё дело. Своя вещь не считается.
function Kit.free(info: any, x: number, z: number, yaw: number?): boolean
	Kit.breathe()
	if info.shut then
		return false
	end
	local at = info.spot * CF(x, 0, z) * A(0, yaw or 0, 0)
	local look = at.LookVector
	local w = math.atan2(-look.X, -look.Z)
	local own: Clear = info.clear or clear(info)
	info.clear = own
	if not Kit.fits(own.field, info.body, at.X, at.Z, w, 0.1) then
		return false
	end
	for _, q in own.walks do
		if Walk.touch(info.body, at.X, at.Z, w, q[1], q[2], q[3], q[4], 0.1) or Walk.clash(own.pose, at.X, at.Z, w, q[5], q[2], q[3], q[4]) then
			return false
		end
	end
	for _, q in own.near do -- сосед занят своей вещью: каждый на своей половине
		if not Walk.mine(own.pose, at.X, at.Z, w, own.own, q[3]) then
			return false
		end
	end
	return true
end
-- Готовая сцена целиком: не заходит ли зверь на своём пути в чужую вещь, за забор или в соседа. Размах берёт замеренный (Shared/Reach).
-- Смотрит только на план двора и расстановку, поэтому у всех экранов ответ один.
local STEP = 0.2
function Kit.safe(info: any, scene: any): boolean
	local own: Clear = info.clear or clear(info)
	info.clear = own
	local pose = own.pose
	local was: { number }? = nil
	for t = 0, info.long, STEP do
		Kit.breathe()
		local at = info.spot * (if scene.path then scene.path(t).at else CFrame.identity)
		local look, y = at.LookVector, at.Y - info.spot.Y
		local w = math.atan2(-look.X, -look.Z)
		if not was or abs(was[1] - at.X) + abs(was[2] - at.Z) + abs(was[3] - w) > 0.02 or was[4] > y + 0.02 then
			was = { at.X, at.Z, w, y }
			if not Walk.roomy(own.field, pose, at.X, at.Z, w, nil, y, 0.6) then
				return false
			end
			for _, q in own.near do
				if not Walk.mine(pose, at.X, at.Z, w, own.own, q[3]) then
					return false
				end
			end
		end
		for _, k in if #own.walks > 0 then info.yard.tracks else {} do
			local now = info.from + t
			if k.role ~= info.pet.role and Walk.here(k, now) then
				local x, z, c, _, _, leg = Walk.place(k, now)
				local busy = false
				for _, q in own.near do
					busy = busy or q[4] == k and now >= q[1] and now < q[2]
				end
				if not busy and Walk.clash(pose, at.X, at.Z, w, Reach.of(k.s, if leg then "walk" else "stand", k.k), x, z, c) then
					return false
				end
			end
		end
	end
	return true
end
local K = {}
K.__index = K
Kit.K = K

-- lead: сколько секунд он ещё присматривается до начала. Сцена короче своего времени стоит в конце дела, а не застывает после него (Play.act).
function Kit.new(info: any, lead: number?): K
	local pet, thing = info.pet, info.thing :: any
	local rig = pet.rig
	local b = rig.anim.b or require(script.Parent.Parent.Beast).ready(rig)
	local legs = {}
	local f = { front = 99, back = -99, wide = 0, toe = 0 }
	for _, l in b.legs do
		if l.down then
			table.insert(legs, l)
			f.front, f.back, f.wide, f.toe = min(f.front, l.a.Z - l.toe * 0.5), max(f.back, l.a.Z + l.heel * 0.5), max(f.wide, abs(l.a.X)), min(f.toe, l.a.Z - l.toe)
		end
	end
	local own = if thing then Decor.at(thing) else info.dish -- миска у входа не вещь двора: место даёт Dish
	local self: any = setmetatable({
		info = info, s = pet.s, kind = Kit.KIND[pet.s] or "paw", temper = Kit.TEMPER[pet.s] or "brave", big = pet.track.k > 1.4, h = rig.height, body = table.clone(info.body), long = info.long - (lead or 0), lead = lead or 0, full = info.long, seed = info.seed, rig = rig,
		fan = info.fan, air = info.body.leg == 0, two = b.jump == "hop", thing = info.spot:Inverse() * CF(own.X, 0, own.Z) * own.Rotation, item = if thing then Decor.items[thing.id] else nil, dir = if info.seed % 2 == 0 then 1 else -1, legs = legs,
		len = if legs[1] then legs[1].len else rig.height * 0.35, foot = f :: any, stops = { { 0, 0, 0, y = 0, yaw = 0 } }, hills = {}, moves = {}, looks = {}, cuelist = {}, touches = {}, paws = {}, toys = {}, closes = {}, lies = {}, hops = {}, raws = {}, curves = {}, climbs = {}, snows = {},
	}, K)
	self.into = (CF(own.X, 0, own.Z) * own.Rotation):Inverse() -- из осей двора в оси вещи
	if #legs == 0 or self.air then
		f.front, f.back, f.wide = -0.2 * rig.height, 0.2 * rig.height, 0.1 * rig.height
	end
	local foot = self.foot
	foot.mid, foot.half = (f.front + f.back) / 2, (f.back - f.front) / 2
	foot.r = sqrt(foot.half ^ 2 + f.wide ^ 2)
	self.joke = not info.fan and self:dice(3) < 0.09
	return self
end

---------------------------------------------------------------------------
-- Мера
---------------------------------------------------------------------------
-- Свой счётчик случайных: у всех экранов один. n: какой бросок.
function K.flat(): number -- опоры нет нигде: k.floor = k.flat
	return 0
end
function K:dice(n: number): number
	return (self.seed * 7919 + n * 104729) % 9973 / 9973
end
-- Присматривается не дольше most: лишнее время уходит в дело. Не раньше, чем сцену достроят (info.wait).
function K:early(most: number)
	self.lead = min(self.lead, max(most, self.info.wait or 0))
	self.long = self.full - self.lead
end
-- Точка вещи (её оси) в осях сцены.
function K:at(x: number, y: number, z: number): Vector3
	return self.thing * V3(x, y, z)
end
-- Точка сцены в осях двора: в них Scene.ground спрашивает опору.
function K:yard(p: Vector3): Vector3
	return self.info.spot * p
end
-- Поворот сцены, при котором зверь смотрит вдоль направления d.
function Kit.face(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end
-- Высота верха вещи в точке сцены.
function K:top(x: number, z: number): number
	Kit.breathe()
	local p = self.info.spot * V3(x, 0, z)
	return if self.info.thing then Tops.yard(self.info.thing, p.X, p.Z) else 0
end
function K:has(point: string): boolean
	return (Points[self.s] or {})[point] ~= nil
end
-- Где точка тела, когда зверь стоит в покое в нуле мордой к -z.
function K:tip(point: string): Vector3
	Kit.breathe()
	local p = (Points[self.s] or {})[point]
	if not p then
		return V3(0, self.h * 0.5, -self.body.nose)
	end
	local node = self.rig.nodes[self.rig.index[p[1]]]
	return node.home + V3(p[2], p[3], p[4]) * self.rig.scale
end
-- То же у парящего, как он висит в покое (стойка модели ему не указ). У остальных то же, что tip.
function K:now(point: string): Vector3
	Kit.breathe()
	local p = (Hover[self.s] or {})[point]
	return if p then V3(p[1], p[2], p[3]) * self.rig.scale else self:tip(point)
end
-- На сколько парящий может опуститься, не чиркнув по снегу лапами и плавниками.
function K:room(): number
	local p = (Hover[self.s] or {}).low
	return if p then max(0, p[2] * self.rig.scale - 0.3) else 0
end
local function chain(rig: any, bone: string, stopAt: { [string]: boolean }, most: number): { string }
	local list, i = {}, rig.index[bone]
	while i and #list < most do
		local node = rig.nodes[i]
		if stopAt[node.name] then
			break
		end
		table.insert(list, node.name)
		i = node.parent
	end
	return list
end
-- Какие кости тянут точку: голову тянет шея и грудь, щупальце и рука тянутся сами.
function K:chain(point: string): { string }
	local p = (Points[self.s] or {})[point]
	if not p then
		return {}
	elseif string.sub(point, 1, 4) == "nose" or point == "brow" or point == "chin" then
		local list = chain(self.rig, p[1], { Body = true }, 5)
		if p[1] == "Jaw" or p[1] == "JawA" then
			table.remove(list, 1)
		end
		return list
	end
	return chain(self.rig, p[1], { Body = true, Chest = true, Head = true, Mantle = true }, 5)
end
-- Где стоять, чтобы точка тела достала до цели: место тела на прямой от нынешнего к цели. slack: какую долю вытянутой цепочки оставить в запасе.
function K:stand(point: string, goal: Vector3, yaw: number?, slack: number?): (number, number, number)
	local tip, list = self:tip(point), self:chain(point)
	local root = if #list > 0 then self.rig.nodes[self.rig.index[list[#list]]].home else V3(0, tip.Y, 0)
	local w = yaw or Kit.face(goal * V3(1, 0, 1))
	local reach = (tip - root).Magnitude * (slack or 0.94)
	local dy = goal.Y - root.Y
	local flat = sqrt(max((reach * 0.35) ^ 2, reach * reach - dy * dy))
	local look = A(0, w, 0)
	local p = goal - look * V3(0, 0, root.Z - flat)
	return p.X, p.Z, w
end

---------------------------------------------------------------------------
-- Время и путь
---------------------------------------------------------------------------
function K:last(): any
	return self.stops[#self.stops]
end
-- Стоит до секунды t.
function K:wait(t: number)
	local s = self:last()
	if t > s[1] + 0.01 then
		table.insert(self.stops, { t, s[2], s[3], y = s.y, yaw = s.yaw })
	end
end
-- Идёт шагом с секунды t. Сколько идёт, решает нога: rate долей обычного шага. Возвращает, когда пришёл.
function K:go(t: number, x: number, z: number, yaw: number?, rate: number?, y: number?): number
	Kit.breathe()
	self:wait(t)
	local s = self:last()
	local far, turn = V3(x - s[2], 0, z - s[3]).Magnitude, abs(Walk.wrap((yaw or s.yaw) - s.yaw))
	local v = self.body.speed * 0.62 * (rate or 1)
	if far > 0.3 * self.h then -- боком и задом шаг короче, чем вперёд
		local ahead = A(0, s.yaw + Walk.wrap((yaw or s.yaw) - s.yaw) / 2, 0):VectorToObjectSpace(V3(x - s[2], 0, z - s[3]) / far)
		v /= 1 + 0.9 * abs(ahead.X)
	end
	local time = max(0.3, far / v * 1.25, turn / (self.body.whirl * (rate or 1)) * 1.25)
	if far < 0.05 and turn < 0.05 then
		return s[1]
	end
	table.insert(self.stops, { s[1] + time, x, z, y = y or s.y, yaw = s.yaw + Walk.wrap((yaw or s.yaw) - s.yaw) })
	return s[1] + time
end
-- Поворачивается на месте переступая, как на зов хозяина, и подходит к точке.
function K:spin(t: number, x: number, z: number, yaw: number): number
	self:wait(t)
	local s = self:last()
	local time = max(0.35, 0.25 + abs(yaw - s.yaw) * max(0.36, 0.8 / self.body.whirl), V3(x - s[2], 0, z - s[3]).Magnitude / (self.body.speed * 0.8) * 1.25)
	table.insert(self.stops, { s[1] + time, x, z, y = s.y, yaw = yaw })
	return s[1] + time
end
-- Влезает или слезает шагом: высота и наклон тела по тому, что под передними и задними лапами. y: на какой высоте встанет.
function K:climb(t: number, x: number, z: number, y: number, yaw: number?, rate: number?): number
	Kit.breathe()
	local s = self:last()
	local from, to = max(t, s[1]), self:go(t, x, z, yaw, rate, y)
	table.insert(self.climbs, { from, to })
	local function under(at: CFrame, along: number): number
		local sum = 0
		for i = -3, 3 do -- край не ступенькой: тело поднимается, пока лапа переступает
			local p = self:yard(at * V3(0, 0, along + i * 0.13 * self.len))
			sum += (if self.slope then self.slope(p.X, p.Z) elseif self.floor then self.floor(p.X, p.Z) else Tops.yard(self.info.thing, p.X, p.Z)) / 7
		end
		return sum
	end
	self.lean2 = self.lean2 or function(at: CFrame): (number, number)
		local f = self.foot
		local half = f.half * (self.narrow or 1) -- narrow: ноги подобраны под узкую вещь
		local a, b = under(at, f.mid - half), under(at, f.mid + half)
		return (a + b) / 2, math.atan2(a - b, 2 * half)
	end
	-- По краю вещи высота идёт ступеньками: пробные точки переступают край по одной. Поэтому берётся среднее за 0,07 с в обе стороны, каждый шаг сетки считается один раз.
	local STEP = 1 / 30
	local raw: { [number]: { number } } = {}
	local function step(i: number): (number, number)
		local q = raw[i]
		if not q then
			q = { self.lean2(self.base(clamp(i * STEP, from, to)).at) }
			raw[i] = q
		end
		return q[1], q[2]
	end
	local asked, y0, tilt0 = -1e9, 0, 0
	local function level(now: number): (number, number)
		if now ~= asked then
			local i = math.floor(now / STEP)
			local u = now / STEP - i
			asked, y0, tilt0 = now, 0, 0
			for j = -2, 3 do -- треугольник 1 2 3 2 1, между шагами сетки сдвигается плавно
				local w = (max(0, 3 - abs(j)) * (1 - u) + max(0, 3 - abs(j - 1)) * u) / 9
				if w > 0 then
					local y, tilt = step(i + j)
					y0 += y * w
					tilt0 += tilt * w
				end
			end
		end
		return y0, tilt0
	end
	self.climbs[#self.climbs][3] = level
	self:curve(from - 0.1, to + 0.1, "pitch", function(now: number): number
		local _, tilt = level(now)
		return tilt
	end)
	return to
end
-- Прыжок: присел, одна дуга, сел. up: насколько дуга выше прямой между точками. Время полёта даёт тяжесть двора. Возвращает секунду касания.
function K:leap(t: number, x: number, z: number, y: number, up: number, yaw: number?): number
	Kit.breathe()
	local sink = self.body.sink
	self:wait(t + sink)
	local s = self:last()
	local time = sqrt(8 * up / G)
	local w = yaw or s.yaw
	local still = (V3(x - s[2], 0, z - s[3]):Dot(V3(-math.sin(w), 0, -math.cos(w)))) < 0.35 * self.h -- на месте или назад: козликом, всеми лапами разом
	if #self.hops > 0 and not self.off then -- с упругой вещи: она распрямляется и подталкивает
		self.off, self.shove = s[1], (4 * up + y - s.y) / time
	end
	table.insert(self.stops, { s[1] + time, x, z, how = "leap", high = up, y = y, yaw = yaw or s.yaw, sink = sink, set = self.body.set, flat = { if s.y > 0.3 or still then 1 else 0, if y > 0.3 or still then 1 else 0 } })
	if self.kind == "bird" then -- крылом о снег не бьёт: садится с поднятыми
		self:pose(s[1] + time - 0.16, s[1] + time, s[1] + time + 0.12, s[1] + time + 0.4, { beat = 0.6 })
	end
	return s[1] + time
end
-- Скорость касания после последнего прыжка: ею бьётся вещь.
function K:speed(): number
	local s = self:last()
	local w = self.stops[#self.stops - 1]
	return if s.how == "leap" then (4 * s.high - (s.y - w.y)) / (s[1] - w[1]) else 0
end
-- Летит (для парящих): гладкий путь по точкам, y любая.
function K:glide(t: number, x: number, y: number, z: number, yaw: number?)
	local s = self:last()
	table.insert(self.stops, { max(t, s[1] + 0.05), x, z, y = y, yaw = yaw or s.yaw, how = "fly" })
end
-- Едет: снег или лёд под лапами, лапы упёрты.
function K:skid(t: number, time: number, x: number, z: number, yaw: number?, y: number?): number
	self:wait(t)
	local s = self:last()
	table.insert(self.stops, { s[1] + time, x, z, y = y or s.y, yaw = yaw or s.yaw, how = "slide" })
	return s[1] + time
end
-- Отскоки на упругой вещи с секунды касания: высоты по очереди. Вещь прогибается, пока гасит удар, и бросает обратно; полёт между касаниями дуга одной тяжести.
-- deep: насколько прогибается самое большее; чем быстрее упал, тем короче касание.
-- Возвращает секунду, когда всё уже стихает. turn: сколько повернётся за все отскоки.
function K:bounce(highs: { number }, deep: number, turn: number?, set: number?): number
	local s = self:last()
	local v, t, yaw, y = self:speed(), s[1], s.yaw, s.y
	local mid = V3(s[2], 0, s[3]) + A(0, yaw, 0) * V3(0, 0, self.foot.mid) -- крутится вокруг своих лап
	local x, z = s[2], s[3]
	for i, high in highs do
		local out = sqrt(2 * G * high)
		local press = clamp(8 * deep / (v + out), 0.13, 0.4)
		table.insert(self.hops, { at = t, press = press, down = v, up = out, x = x, z = z, y = y, yaw = yaw })
		t += press
		local time = 2 * out / G
		table.insert(self.stops, { t, x, z, y = y, yaw = yaw })
		yaw += (turn or 0) / #highs
		local to = mid - A(0, yaw, 0) * V3(0, 0, self.foot.mid)
		x, z = to.X, to.Z
		table.insert(self.stops, { t + time, x, z, how = "leap", high = high, y = y, yaw = yaw, sink = 0.2, set = set or self.body.set, flat = { 1, 1 } })
		t += time
		v = out
	end
	table.insert(self.hops, { at = t, press = 9, down = v, up = 0, x = x, z = z, y = y, yaw = yaw })
	return t
end
-- Насколько вещь прогнулась под ним (вниз плюс). После отрыва мембрана дрожит сама.
local WAVE, CALM = 15, 5.5
function K:sag(t: number): number
	local hops = self.hops
	local n = #hops
	for i = n, 1, -1 do
		local q = hops[i]
		local u = t - q.at
		if u >= 0 then
			local soft = 1 / (1 + 0.012 * self.h)
			if i == n or q.stand then -- стоит: качнулась от удара и просела под весом, перед прыжком вниз распрямляется и толкает
				local free, shove = self.off, self.shove
				if q.stand then
					free, shove = q.at + q.press, q.up
				end
				if free and t >= free then
					return -Kit.ring(t, free, shove / 34, 34, 6)
				end
				local at = q.down / (WAVE * soft) * sin(WAVE * soft * u) * exp(-CALM * u) + self:lean(t) * ease(u / 0.5)
				if free and t > free - 0.3 then
					local w = (t - free + 0.3) / 0.3
					at = at * (1 - ease(w)) + 0.3 * shove * w * w * (1 - w)
				elseif self.settle and t > self.settle then -- сходит шагом
					at *= 1 - ease((t - self.settle) / 1.2)
				end
				return at
			elseif u <= q.press then
				local w = u / q.press
				return q.press * (q.down * w * (1 - w) ^ 2 + q.up * w * w * (1 - w))
			end
			return -Kit.ring(u, q.press, q.up / 34, 34, 6)
		end
	end
	return 0
end
function K:lean(_: number): number
	return self.weight or 0
end

---------------------------------------------------------------------------
-- Поза, взгляд, звук
---------------------------------------------------------------------------
-- Поза держится с a..b по c..d (подъём и спад). Каналы Acting.Pose, лапы { вверх, назад, наклон } в длинах ноги. Складываются сами.
function K:pose(a: number, b: number, c: number, d: number, channels: { [string]: any })
	Kit.breathe()
	table.insert(self.hills, { a, b, max(b, c), max(b, c, d), channels })
end
function K:move(name: string, at: number, time: number, k: number?, dir: number?): number
	table.insert(self.moves, { name = name, at = at, time = time, k = k or 1, dir = dir or self.dir })
	return at + (Acting.MOVE[name].hit or 0) * time
end
function K:look(at: number, target: any, share: number?)
	table.insert(self.looks, { at, target, share or 0.9 })
end
function K:cue(at: number, name: string, power: number?)
	Kit.breathe()
	table.insert(self.cuelist, { at, name, power or 1 })
end
-- Канал позы, который ведёт функция: от from до to. Для лап (F, B, FL) она отдаёт { вверх, назад, наклон }.
function K:curve(from: number, to: number, name: string, f: (number) -> any)
	Kit.breathe()
	table.insert(self.curves, { from, to, name, f })
end
-- Лапы в кучку: стойка в k раз короче с a..b по c..d.
function K:tuck(a: number, b: number, c: number, d: number, k: number)
	table.insert(self.closes, { a, b, c, d, k })
end
-- Лежит или сидит с b до c: тело опускается до самой опоры, хоть ноги так и не складываются (их уносит поза). Насколько ниже: k:low().
function K:lie(a: number, b: number, c: number, d: number)
	table.insert(self.lies, { a, b, c, d })
end
-- lift позы, с которым брюхо ложится на опору.
function K:low(gap: number?): number
	return self:bed(0, nil, gap or 0.12).lift
end
-- Поза корпуса, с которой он лежит на опоре: туловище касается её и грудью, и тазом. pitch задан: сидит с таким наклоном, касается самой нижней точкой.
-- Возвращает { pitch, lift, hinge }: ноги к ней каждая сцена кладёт сама. gap: на сколько выше опоры (в соломе меньше нуля).
function K:bed(pitch: number?, hinge: number?, gap: number?): { [string]: number }
	local p, list = (Points :: any)[self.s], {}
	local home = self.rig.nodes[self.rig.index.Body].home
	for i = 1, 6 do
		local q = p["bed" .. i]
		if q then
			table.insert(list, home + V3(0, q[3], q[4]) * self.rig.scale)
		end
	end
	local mid = self.foot.mid
	local tilt = pitch
	if not tilt then -- звено огибающей под серединой лап
		tilt = 0
		for i = 2, #list do
			local a, b = list[i - 1], list[i]
			if a.Z <= mid and b.Z >= mid then
				tilt = clamp(math.atan2(b.Y - a.Y, b.Z - a.Z), -0.4, 0.4)
			end
		end
	end
	local t = tilt :: number
	local ends, count = { 0, 0 }, { 0, 0 } -- ось та же, что в Acting.pose
	for _, l in self.legs do
		local i = if l.front then 1 else 2
		ends[i] += l.h.Z
		count[i] += 1
	end
	local back = ends[2] / max(1, count[2])
	local front = if count[1] > 0 then ends[1] / count[1] else back
	local axis = V3(0, if #self.legs > 0 then self.legs[1].h.Y * 0.9 else 0.35 * self.h, (front + back) / 2 + (front - back) / 2 * (hinge or 0))
	local low = 1e9
	for _, q in list do
		low = min(low, (A(t, 0, 0) * (q - axis) + axis).Y)
	end
	return { pitch = t, lift = ((gap or -0.12) - low) / self.h, hinge = hinge or 0 }
end
-- Свои углы костей: f(t, out).
function K:raw(f: (number, { [string]: Vector3 }) -> ())
	table.insert(self.raws, f)
end

---------------------------------------------------------------------------
-- Касание
---------------------------------------------------------------------------
local function place(w: Where, t: number): Vector3
	return if type(w) == "function" then (w :: any)(t) else w :: any
end
-- Точка тела ложится на место вещи ровно в секунду hit, держится до c, отпускает к d. a: начало движения. where: в осях сцены.
function K:touch(point: string, a: number, hit: number, c: number, d: number, where: Where, most: number?)
	Kit.breathe()
	local p = (Points[self.s] or {})[point]
	if p then
		table.insert(self.touches, { point = point, bone = p[1], tip = V3(p[2], p[3], p[4]) * self.rig.scale, chain = self:chain(point), most = most or 0.75, a = a, b = hit, c = max(hit, c), d = d, where = where })
	end
end
-- Рука от плеча: точка (armL, armR) идёт по местам { секунда, Where } гладкой дугой, выше и дальше вбок, чем достаёт k:paw. l: чья это нога, на это время она с земли снята.
function K:swing(point: string, l: any, from: number, to: number, keys: { { any } })
	Kit.breathe()
	local function at(t: number): Vector3
		if t <= keys[1][1] then
			return place(keys[1][2], t)
		end
		for i = 1, #keys - 1 do
			local a, b = keys[i], keys[i + 1]
			if t < b[1] then
				local u = (t - a[1]) / (b[1] - a[1])
				local p1, p2 = place(a[2], t), place(b[2], t)
				local w = b[1] - a[1]
				local function slope(j: number): Vector3
					local p, q = keys[max(1, j - 1)], keys[min(#keys, j + 1)]
					return if keys[j].hit or q == keys[j] or p == keys[j] then Vector3.zero else (place(q[2], t) - place(p[2], t)) / (q[1] - p[1])
				end
				local v1, v2 = slope(i) * w, slope(i + 1) * w
				return p1 * (2 * u ^ 3 - 3 * u * u + 1) + v1 * (u ^ 3 - 2 * u * u + u) + p2 * (3 * u * u - 2 * u ^ 3) + v2 * (u ^ 3 - u * u)
			end
		end
		return place(keys[#keys][2], t)
	end
	local up = function(t: number): Vector3
		return self:home(l, t) + V3(0, 0.3 * self.len, -0.1 * self.len)
	end
	self:paw(l, from, to, { { from + 0.2, up, 0 }, { to - 0.3, up, 0 } })
	self:touch(point, from, keys[1][1] + 0.15, keys[#keys][1], to, at, 2.8)
end
-- Передняя лапа (или нога двуногого) со стороны dir.
function K:front(dir: number): any
	local best
	for _, l in self.legs do
		if l.side == dir and (l.front or #self.legs == 2) then
			best = best or l
		end
	end
	return best or self.legs[1]
end
-- Лапа идёт по точкам сцены { { секунда, Where, наклон } }, первая и последняя сами собой: её место под телом. Вес уходит на остальные.
function K:paw(l: any, from: number, to: number, points: { { any } })
	Kit.breathe()
	local list = self.paws[l.name] or {}
	self.paws[l.name] = list
	table.insert(list, { from = from, to = to, points = points, l = l })
	local mid = min(0.22, (to - from) * 0.25)
	self:pose(from - 0.12, from + mid, to - mid, to + 0.12, { shift = -0.03 * l.side, roll = 0.03 * l.side, slide = if l.front then 0.02 else -0.02 })
end
-- Встаёт на дыбы: с секунды a поднимается, к b наверху, в hit передние лапы снова внизу. angle: насколько. busy: эту лапу ведёт уже кто-то другой.
function K:rear(a: number, b: number, hit: number, angle: number, busy: { [any]: boolean }?)
	self:pose(a - 0.12, a + 0.08, a + 0.1, a + 0.28, { pitch = -0.12 * angle, lift = -0.05, neck = -0.15 })
	self:pose(a + 0.05, b, max(b, hit - 0.16), hit, { pitch = angle, hinge = -1, tail = -0.2, arms = 1, spread = 1, beat = 0.6 })
	local back = -99
	for _, l in self.legs do
		back = max(back, l.a.Z)
	end
	for _, l in self.legs do -- у шестиногого поднимаются и средние, каждая на столько, на сколько ушёл вверх корпус над ней
		if back - l.a.Z > 0.6 * self.len and #self.legs > 2 and not (busy and busy[l]) then
			local high = (back - l.a.Z) * sin(angle) + 0.2 * self.len
			local function up(now: number): Vector3
				return self:home(l, now) + V3(0, high + 0.12 * self.len * sin(now * 9 + l.side), -0.1 * self.len)
			end
			self:paw(l, a + 0.02, hit + 0.02, { { max(a + 0.2, b - 0.05), up, -0.8 }, { max(b, hit - 0.14), up, -0.8 }, { hit, function(now: number): Vector3
				return self:home(l, now)
			end, 0 } })
		end
	end
end
function K:home(l: any, t: number): Vector3
	return self.path(t).at * V3(l.a.X, 0, l.a.Z)
end
-- Занёс и опустил лапу на вещь: удар в hit, там держит до c. high: насколько выше цели замах.
function K:press(dir: number, hit: number, c: number, where: Where, high: number?, wind: number?): any
	local l = self:front(dir)
	local up, w = high or 0.35 * self.len, wind or 0.42
	local over = function(t: number): Vector3
		return place(where, t) + V3(0, up, 0.1 * self.len)
	end
	self:paw(l, hit - w - 0.12, c + 0.42, { { hit - 0.12, over, -0.35 }, { hit, where, 0 }, { c, where, 0 }, { c + 0.14, function(t: number): Vector3
		return place(where, t) + V3(0, 0.3 * up, 0.1 * self.len)
	end, -0.3 } })
	return l
end

---------------------------------------------------------------------------
-- Вещь
---------------------------------------------------------------------------
-- Узел вещи согнут так, как скажет f(t): поворот вокруг его оси и растяжение.
function K:toy(node: string, f: (number) -> (CFrame, Vector3?))
	table.insert(self.toys, { node, f })
end

---------------------------------------------------------------------------
-- Готовые куски
---------------------------------------------------------------------------
-- Заметил и подошёл: нрав решает как. Возвращает секунду, когда можно начинать дело. short: времени мало.
function K:notice(short: boolean?): number
	local n, dir = self.temper, self.dir
	self:look(0, "thing", 0.95)
	if n == "brave" then
		self:pose(0.05, 0.3, 0.45, 0.7, { ears = 0.5, neck = 0.12, tail = 0.35 })
		return 0.35
	elseif n == "naughty" then
		self:pose(0.05, 0.35, 0.75, 1, { lift = -0.05, neck = -0.2, head = 0.16, ears = -0.3, tail = 0.25 })
		self:move("yard_wag", 0.3, 0.9, 0.6)
		return 0.75
	elseif n == "shy" then
		self:pose(0.1, 0.4, 0.5, 0.62, { neck = 0.1, slide = -0.04, head = -0.05 })
		self:pose(0.45, 0.68, 0.82, 1.15, { slide = 0.07, neck = 0.18, head = -0.1, ears = -0.8, lift = -0.03 }) -- отпрянул
		return if short then 0.95 else 1.15
	elseif n == "sleepy" then
		self:pose(0.1, 0.6, 0.9, 1.3, { neck = 0.16, jaw = -0.5, head = 0.12, shut = 0.9, lift = 0.01 }) -- зевнул
		return if short then 0.9 else 1.2
	elseif n == "proud" then
		self:look(0.15, "owner", 0.8)
		self:look(0.7, "thing", 0.95)
		self:pose(0.05, 0.4, 0.75, 1.1, { neck = 0.26, chest = 0.08, head = -0.1, tail = 0.4, spread = 0.6, lift = 0.012 })
		return 0.85
	elseif n == "kind" then
		self:pose(0.1, 0.4, 0.7, 1, { neck = -0.12, tilt = 0.28 * dir, ears = 0.3 })
		return 0.8
	end
	self:pose(0.05, 0.3, 0.55, 0.8, { neck = -0.16, head = 0.05, look = 0.35 * dir }) -- осматривает с двух сторон
	self:pose(0.6, 0.85, 1, 1.2, { neck = -0.1, look = -0.35 * dir, tilt = -0.15 * dir })
	return if short then 0.9 else 1.05
end
-- Дело сделано: отдача, взгляд на хозяина, шагом на место и мордой к вещи. from: с какой секунды свободен. Дольше секунды после главного мига не стоит: остаток времени сцена берёт себе в начало.
function K:finish(from: number, by: number?): number -- by: к какой секунде дойти, если времени с запасом (шаг спокойнее, но не вдвое)
	local s = self:last()
	local far, turn = V3(s[2], 0, s[3]).Magnitude, abs(Walk.wrap(s.yaw))
	local t = from
	if far > 0.05 or turn > 0.05 then
		self:wait(from)
		t = from + max(0.35, far / (self.body.speed * 0.6) * 1.25, 0.25 + turn * max(0.34, 0.8 / self.body.whirl)) -- поворот как у зверя, которого позвали
		if turn > 1.6 and far > 1 then -- длинный хвост: сначала поворот на месте, потом к вещи, иначе метёт сквозь неё
			local t1 = from + 0.25 + turn * max(0.34, 0.8 / self.body.whirl)
			table.insert(self.stops, { t1, s[2] * 0.9, s[3] * 0.9, y = 0, yaw = s.yaw - Walk.wrap(s.yaw) * 0.85 })
			t = t1 + max(0.35, far * 0.9 / (self.body.speed * 0.6) * 1.1)
		end
		table.insert(self.stops, { t, 0, 0, y = 0, yaw = s.yaw - Walk.wrap(s.yaw) })
	end
	if by and t < by and t > from then
		local f = min(1.5, (by - from) / (t - from))
		for i = #self.stops, 1, -1 do
			local q = self.stops[i]
			if q[1] <= from then
				break
			end
			q[1] = from + (q[1] - from) * f
		end
		t = from + (t - from) * f
	end
	local calm = max(from + 0.8, t)
	if turn < 1 then
		self:move(if self.kind == "heavy" or self.temper == "proud" or self.temper == "stern" then "tilt" else "shake", from, 0.95, 0.8)
	else -- голова поворачивается первой, хвост последним
		self:pose(from, from + 0.3, t - 0.3, t + 0.2, { ears = 0.4, tail = if self.body.tail > 0.5 * self.h then 0.8 else 0.35, neck = 0.08, fold = 0.9, beat = 0.45 }) -- крылья приподняты, чтобы не мести по вещи
		self:move("yard_wag", t - 0.45, 0.8, 0.7)
	end
	self:look(from, "owner", 0.95)
	self.ended = calm
	self:wait(max(t, self.long))
	return calm
end
-- Спрыгивает туда, куда смотрит, и разворачивается уже на снегу (finish). Стоит на вещи мордой от неё: поворот до того делает K:away. Возвращает секунду касания.
function K:descend(t: number, up: number): number
	local s = self:last()
	local away = abs(Walk.wrap(s.yaw)) > 1.6
	local z = if away then max(0, self.body.back - self.body.nose - 0.2) else 0
	local clear = max(z, self.body.tail - self.body.nose) -- хвост не остаётся лежать на вещи и на развороте её не метёт
	if away and clear > z and Kit.free(self.info, 0, clear, s.yaw) then
		z = clear
	end
	if z > 0 and not Kit.free(self.info, 0, z, s.yaw) then
		z = 0
	end
	return self:leap(t, 0, z, 0, up, s.yaw)
end
-- На сколько повернуться на вещи, чтобы спрыгнуть мордой вперёд. 0: сзади тесно, спрыгнет задом.
function K:away(): number
	return if Kit.free(self.info, 0, max(0, self.body.back - self.body.nose - 0.2), math.pi) then self.dir * math.pi * 0.97 else 0
end
-- Снег из-под краёв вещи в секунду at: middle середина, r радиус (оси сцены).
function K:snow(at: number, middle: Vector3, r: number, power: number)
	table.insert(self.snows, { at, middle, r, power })
end

---------------------------------------------------------------------------
-- Сборка
---------------------------------------------------------------------------
local PAIR = { F = { "FL", "FR" }, B = { "BL", "BR" } }
local FOOT = { FL = true, FR = true, BL = true, BR = true, F = true, B = true }
local function compile(hills: { any }, curves: { any }): { any }
	local times: { number } = {}
	for _, q in curves do
		for t = q[1], q[2] + 0.04, 0.08 do
			table.insert(times, t)
		end
	end
	for _, q in hills do
		for i = 1, 4 do
			table.insert(times, q[i])
		end
		for i = 1, 3, 2 do
			table.insert(times, (q[i] + q[i + 1]) / 2)
		end
	end
	table.sort(times)
	local keys: { any } = {}
	for _, t in times do
		Kit.breathe()
		local was = keys[#keys]
		if was and t - was[1] < 0.02 then
			continue
		end
		local p: { [string]: any } = {}
		for _, q in hills do
			local k = hill(t, q[1], q[2], q[3], q[4])
			if k > 0 then
				for name, v in q[5] do
					if FOOT[name] then
						local o = p[name] or { 0, 0, 0 }
						p[name] = { o[1] + v[1] * k, o[2] + (v[2] or 0) * k, o[3] + (v[3] or 0) * k }
					else
						p[name] = (p[name] or 0) + v * k
					end
				end
			end
		end
		for _, q in curves do
			if t >= q[1] and t <= q[2] then
				if FOOT[q[3]] then
					local o, v = p[q[3]] or { 0, 0, 0 }, (q[4] :: any)(t)
					p[q[3]] = { o[1] + v[1], o[2] + v[2], o[3] + v[3] }
				else
					p[q[3]] = (p[q[3]] or 0) + q[4](t)
				end
			end
		end
		for name, sides in PAIR do -- пара и отдельная лапа складываются: порознь одна отменяла бы другую и роняла лапу в снег
			local both = p[name]
			if both then
				p[name] = nil
				for _, own in sides do
					local o = p[own] or { 0, 0, 0 }
					p[own] = { o[1] + both[1], o[2] + both[2], o[3] + both[3] }
				end
			end
		end
		table.insert(keys, { t, p })
	end
	if #keys > 0 then
		table.insert(keys, { keys[#keys][1] + 0.05, {} })
	end
	return keys
end

-- Снег веером из-под краёв. Издали не видно, не сыплется.
local SNOW = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E3F0FF"), size = 1, life = 0.55, speed = 9, smoke = true, spread = 50, gravity = 16 }
local function burst(at: Vector3, r: number, power: number)
	if (workspace.CurrentCamera.CFrame.Position - at).Magnitude > 110 then
		return
	end
	local o = table.clone(SNOW)
	o.size, o.speed = 0.6 + 0.5 * power, 6 + 5 * power
	for i = 1, 5 do
		Fx.burst(CF(at) * A(0, i * 1.257, 0) * CF(0, 0.3, -r), math.floor(2 + 3 * power), o)
	end
end
-- Из всего собранного получается сцена для YardLife.
function K:done(): any
	local info = self.info
	local pet = info.pet
	local act = pet.act
	local lead = self.lead
	if lead > 0 then -- присматривается: вытянул шею, понюхал, отвёл голову
		local dir = self.dir
		self:pose(-lead, -lead + 0.35, -0.3, 0.15, { neck = -0.12, slide = -0.012, ears = 0.3 })
		self:pose(-lead * 0.75, -lead * 0.5, -lead * 0.45, -lead * 0.15, { tilt = 0.24 * dir, look = 0.12 * dir, tail = 0.2 })
		self:move("yard_wag", -lead + 0.1, lead + 0.2, 0.5)
	end
	-- Сцена длиннее дела: играется целиком, но живее. Время снаружи короче, внутри прежнее.
	local over = (self.ended or self.long) / max(0.1, info.long - lead - 0.05)
	local rate = math.clamp(over, 1, 1.3)
	if rate > 1 then
		self.long = max(self.long, self.ended)
	end
	local base = Acting.path(self.stops)
	self.base = base
	local hops, own = self.hops, info.spot :: CFrame
	local function trace(t: number): Acting.Place
		local p = base(t)
		for _, q in self.climbs do
			if t > q[1] and t < q[2] then
				local near = ease(min((t - q[1]) / 0.2, (q[2] - t) / 0.2, 1)) -- концы влезания точно на своих высотах, без скачка
				local y = q[3](t)
				y = p.at.Y + (y - p.at.Y) * near
				p.at = CF(p.at.X, y - (if self.dip then self:sag(t) * min(1, y / max(0.1, self:top(p.at.X, p.at.Z))) else 0), p.at.Z) * p.at.Rotation
			end
		end
		for i = #hops, 1, -1 do -- пока вещь его гасит, он едет вниз вместе с ней
			local q = hops[i]
			if t >= q.at then
				local free = self.off
				if t - q.at < q.press and (i < #hops or not free or t < free) and not (self.settle and t > self.settle) then
					p.at = CF(q.x, q.y - self:sag(t), q.z) * p.at.Rotation
					p.up = 0
					if i < #hops and not q.stand then
						local u = (t - q.at) / q.press
						p.flat = 1
						p.tau = if u < 0.5 then 1 + 0.42 * u / 0.5 else -0.45 * (1 - u) / 0.5
					end
				end
				break
			end
		end
		if self.over then
			self.over(t, p)
		end
		return p
	end
	-- За кадр о месте тела на одну и ту же секунду спрашивают и двор, и каждая лапа.
	local asked, given = -1e9, nil :: Acting.Place?
	local function path(t: number): Acting.Place
		if t ~= asked or not given then
			given = trace(t)
			asked = t
		end
		return given :: Acting.Place
	end
	self.path = path
	local floor = self.floor
	local thing = info.thing
	local function ground(x: number, z: number, t: number): number
		local line = self.line and self.line(x, z, t) -- едет: ступни на той же прямой, что и тело
		if line then
			return line
		end
		local up = if floor then floor(x, z) else Tops.yard(thing, x, z)
		return if self.dip then max(0, up - self.dip(x, z, t)) else up
	end
	local world = act.base * own
	local toy: any, tried = nil, -1
	local touches, paws, snows = self.touches, self.paws, self.snows
	local face: { any } = {}
	for i = 1, 7 do
		local p = (Points[self.s] or {})[`low{i}`]
		if p then
			table.insert(face, { self.rig.index[p[1]], V3(p[2], p[3], p[4]) * self.rig.scale })
		end
	end
	-- Прогиб вещи спрашивают в кадре десятки раз на одну и ту же секунду.
	if rawget(self :: any, "sag") == nil then
		local when, much = -1e9, 0
		self.sag = function(_: any, t: number): number
			if t ~= when then
				when, much = t, K.sag(self, t)
			end
			return much
		end
	end
	local before: number? = nil
	local function step(t: number, _: number)
		for _, q in snows do
			if before and before < q[1] and t >= q[1] and t - q[1] < 0.3 and not info.pet.warm then
				burst(world * q[2], q[3], q[4])
			end
		end
		before = t
		if #self.toys > 0 and not toy and abs(t - tried) > 0.25 then -- вошедшему вещь ещё строят: ищет, пока не встанет
			tried, toy = t, YardDecor.toy(info.yard.player, thing)
		end
		if toy then
			for _, q in self.toys do
				YardDecor.bend(toy, q[1], q[2](t))
			end
		end
		local aims = {}
		local force = ease(t / 0.35) * (1 - ease((t - self.long + 0.45) / 0.45))
		for _, q in touches do
			if t > q.a and t < q.d then
				local k = if t < q.b then ease((t - q.a) / (q.b - q.a)) else 1 - ease((t - q.c) / max(1e-3, q.d - q.c))
				table.insert(aims, { bone = q.bone, tip = q.tip, chain = q.chain, most = q.most, at = world * place(q.where, t), k = k * force, key = q })
			end
		end
		act.aims, act.face = if #aims > 0 then aims else nil, face
		local grip: { [string]: { any } }? = nil
		local stood: CFrame? = nil -- место тела в этот кадр, одно на все лапы
		for name, list in paws do
			for _, q in list do
				if t > q.from and t <= q.to then
					local here = stood or path(t).at
					stood = here
					local rest = here * V3(q.l.a.X, 0, q.l.a.Z)
					local was: { any }, next: { any }? = { q.from, rest, 0 }, nil
					for _, p in q.points do
						if p[1] <= t then
							was = p
						else
							next = next or p
						end
					end
					local to = next or { q.to, rest, 0 }
					local u = ease((t - was[1]) / max(1e-3, to[1] - was[1]))
					if to.hit then
						u = ((t - was[1]) / max(1e-3, to[1] - was[1])) ^ 2
					end
					local a, b = place(was[2], t), place(to[2], t)
					local arc = if next and was[1] ~= q.from then 0 else 4 * u * (1 - u) * 0.06 * self.len
					local p = a:Lerp(b, u) + V3(0, arc, 0)
					grip = grip or {}
					;(grip :: any)[name] = { own * p, was[3] + (to[3] - was[3]) * u, 1, if q.loose then q.loose(t) else nil }
				end
			end
		end
		act.grip = grip
		act.slope = if self.incline then self.incline(t) else nil
		local lie = 0
		for _, q in self.lies do
			lie = max(lie, hill(t, q[1], q[2], q[3], q[4]))
		end
		act.lie = if lie > 0 then lie else nil
		local close = 1
		for _, q in self.closes do
			close += (q[5] - 1) * hill(t, q[1], q[2], q[3], q[4])
		end
		act.close = if close < 0.999 then close else nil
		if self.each then
			self.each(t)
		end
	end
	local raws = self.raws
	local keys = compile(self.hills, self.curves)
	for _, q in keys do
		q[1] = q[1] / rate + lead
	end
	for _, q in self.moves do
		q.at = q.at / rate + lead
		q.time /= rate
	end
	for i, q in self.looks do
		q[1] = if i == 1 and q[1] <= 0 then 0 else q[1] / rate + lead
	end
	for _, q in self.cuelist do
		q[1] = q[1] / rate + lead
	end
	local zone: Vector3? = nil -- круг, вне которого под костями точно снег: спрашивать высоту там незачем
	if not self.line then
		if self.air and not self.stands or floor == K.flat then
			zone = V3(0, -1, 0)
		elseif thing and not floor and not self.dip then
			zone = Tops.zone(thing)
		end
	end
	return {
		zone = zone,
		peak = if thing and not floor and not self.line then Tops.peak(thing.id) + (if self.dip then 1.5 else 0) else nil,
		moves = self.moves, keys = keys, look = self.looks, cues = self.cuelist, ended = (self.ended or self.long) / rate + lead,
		path = function(t: number): Acting.Place
			return table.clone(path(max(0, t - lead) * rate)) -- двор переставляет место прямо в таблице
		end,
		ground = if self.air and not self.stands then function(): number -- парящий спустился: лапы, усы и плавники знают, где снег
			return 0
		end else function(x: number, z: number, t: number): number
			return ground(x, z, (t - lead) * rate)
		end,
		raw = if #raws > 0 then function(t: number, w: number, out: { [string]: Vector3 })
			local own2 = {}
			for _, f in raws do
				f((t - lead) * rate, own2)
			end
			for name, v in own2 do
				out[name] = (out[name] or Vector3.zero) + v * w
			end
		end else nil,
		step = function(t: number, dt: number)
			step((t - lead) * rate, dt * rate)
		end,
		stop = function()
			act.aims, act.grip, act.close, act.face, act.duck, act.slope, act.lie, act.curled = nil, nil, nil, nil, nil, nil, nil, nil
			if toy then
				YardDecor.free(toy, self.freed)
			end
			if self.leave then
				self.leave()
			end
		end,
	}
end

return Kit
