--!strict
-- Двор игрока у дороги: кто в нём живёт, сколько длится поглаживание и который час. Где в эту секунду чей питомец, знает Walk.
-- Точки в системе двора (Plots.yard): -Z смотрит на дорогу, z от 0 у дороги до 133 у настила. Земля ровная.
local PetData = require(script.Parent.PetData)
local Yard = {}

Yard.HALF, Yard.TO = 31.5, 133
Yard.FLOOR = 0.45 -- верх утоптанного снега
Yard.REACH = 13 -- с какого расстояния от середины зверя можно погладить
-- Сколько длится поглаживание, как warp в cuddles. Первое число: полная сцена первой встречи, дальше короткие.
Yard.TIME = {
	storm_wolf = { 11.16, 4.07, 4.26 }, moss_shoebill = { 10.32, 4.55, 4.4 }, frost_jerboa = { 12.02, 3.81, 4.4 },
	snow_markhor = { 10.68, 4, 4.1 }, frost_narwhal = { 9.8, 4.3, 4.4 }, frost_mammoth = { 9.93, 4.5, 4.4 },
	leaf_pangolin = { 9.6, 4.8, 4.4 }, grove_tortoise = { 10.6, 4.6, 4.7 }, spirit_stag = { 9.5, 4.4, 4.6 },
	lava_babirusa = { 10.31, 4.7, 4.7 }, candy_baku = { 9.7, 5, 4.8 },
	sun_lion = { 9.7, 4.8, 4.8 }, ember_tarsier = { 9.6, 4.9, 5.1 }, night_panther = { 9.3, 4.9, 4.9 },
	dune_ammit = { 9.3, 4.9, 4.9 }, celestial_qilin = { 9.7, 5.6, 4.9 }, yeti_king = { 9.7, 4.8, 4.95 },
	sand_moloch = { 9.7, 5.3, 6 }, crystal_dimetrodon = { 10, 4.9, 4.9 }, void_tarasque = { 10.1, 6.65, 5.6 },
	magma_therizino = { 10.04, 5, 5 }, dune_secretary = { 9.9, 5.2, 5.3 },
	shroom_armadillo = { 9.9, 5.1, 5.6 }, phoenix = { 10.3, 5.7, 5.6 }, nebula_quetzal = { 10.2, 5.3, 5.4 },
	inferno_dragon = { 10.4, 6, 5.6 }, toxic_hydra = { 10.2, 5.4, 5.6 }, toxic_angler = { 10.1, 5.5, 5.7 }, moon_moth = { 10, 5.8, 5.9 }, crystal_nautilus = { 10.2, 5.7, 6.5 }, prism_mantis = { 10.1, 5.7, 6 }, candy_glaucus = { 10.1, 5.7, 5.6 }, candy_hippocampus = { 10.1, 6.3, 5.9 }, candy_kraken = { 10.4, 6.3, 6 }, crystal_dragon = { 10.4, 5.9, 6.5 }, astral_leviathan = { 10.5, 5.9, 6 }, star_anomalocaris = { 10.3, 6.5, 6.1 }, walrus_pup = { 10.2, 5.4, 5.6 },
	prism_ceratops = {}, hoop_cobra = {}, shatter_bull = {}, -- своих сцен пока нет: радуются на месте (Yard.CLOSE)
} :: { [string]: { number } }
-- Чем ещё заняться со зверем: номер сцены 8 угощение, 9 мяч. Кого здесь нет, у того нет и кнопки.
Yard.TREAT, Yard.BALL = 8, 9
Yard.PLAY = {
	frost_jerboa = { [8] = 7.64 }, snow_markhor = { [8] = 7.32 }, leaf_pangolin = { [8] = 7.34 },
	night_panther = { [8] = 7.77 }, phoenix = { [8] = 7.42 }, storm_wolf = { [8] = 7.11, [9] = 7.66 },
} :: { [string]: { [number]: number } }
Yard.CLOSE = 0 -- номер сцены для тесноты: зверь радуется там, где стоит, гость остаётся на месте
function Yard.time(s: string, n: number): number?
	if n == Yard.CLOSE then
		return if Yard.TIME[s] then 2.4 else nil
	end
	local list = if n >= Yard.TREAT then Yard.PLAY[s] else Yard.TIME[s]
	return list and list[n]
end
Yard.RISE = 1.5 -- гость ушёл посреди сцены: столько зверь ещё встаёт
Yard.TURN = 2.6 -- до него зверь поворачивается к гостю, а гость подходит

-- Место под сани с ящиком: круг в шесть шагов закрыт для зверей и стройки, пока у хозяина есть атрибут "Crate" (true или своё место, Decor.crate).
Yard.CRATE = Vector3.new(10.5, 0, 73.5)
function Yard.crate(mark: any): Vector3?
	return if typeof(mark) == "Vector3" then mark elseif mark then Yard.CRATE else nil
end
Yard.WAIT = 25 -- столько зверь сидит перед хозяином и ждёт ласки

-- Миска и мяч у входа, в полосе, которую стройка не занимает. Из миски звери едят сами, к обеим хозяин зовёт зверя одной кнопкой.
Yard.BOWL, Yard.TOY = Vector3.new(-5.4, 0, 5.8), Vector3.new(5.4, 0, 4.4)
Yard.HAND = 7 -- с такого расстояния до них достаёт рука

-- Ступень двора: новичок, обжитой, богатый. Растёт от открытых миров и перерождений.
function Yard.level(worlds: number, stars: number): number
	return if worlds >= 6 or stars >= 3 then 3 elseif worlds >= 3 or stars >= 1 then 2 else 1
end

-- Вожак, сторож или непоседа: по одному на двор. Живут там только те, у кого есть своё поглаживание.
Yard.ROLE = {
	storm_wolf = "chief", moss_shoebill = "guard", frost_jerboa = "imp",
	snow_markhor = "chief", frost_narwhal = "chief", frost_mammoth = "guard",
	leaf_pangolin = "imp", grove_tortoise = "guard", spirit_stag = "chief",
	lava_babirusa = "imp", candy_baku = "guard",
	sun_lion = "chief", ember_tarsier = "imp", night_panther = "chief",
	dune_ammit = "guard", celestial_qilin = "chief", yeti_king = "guard",
	sand_moloch = "imp", crystal_dimetrodon = "guard", void_tarasque = "guard",
	magma_therizino = "guard", dune_secretary = "chief",
	shroom_armadillo = "imp", phoenix = "chief", nebula_quetzal = "guard", inferno_dragon = "chief", toxic_hydra = "guard", toxic_angler = "imp", moon_moth = "imp", crystal_nautilus = "imp", prism_mantis = "guard", candy_glaucus = "imp", candy_hippocampus = "guard", candy_kraken = "chief", crystal_dragon = "chief", astral_leviathan = "chief", star_anomalocaris = "imp", walrus_pup = "guard",
	prism_ceratops = "guard", hoop_cobra = "chief", shatter_bull = "chief",
} :: { [string]: string }

-- Часы двора: секунда плана (Walk) отстаёт от времени сервера на столько, сколько двор всего простоял.
-- Отметка "Yard" у хозяина: "S" идут, S сколько простояли; "S:H" плавно встают на секунде H; "S~H" плавно пошли с H.
-- Буква после H: h хозяин вернулся с заезда, o сцена кончилась и звери расходятся по местам, r то же, но бежать далеко (мяч, угощение).
Yard.EASE = 0.35 -- за столько до H часы начинают вставать, за столько же после пускаются
Yard.BACK, Yard.FAR = 1.8, 3.4 -- столько зверям на дорогу к своим местам, прежде чем часы пойдут: после o и после r
export type Clock = { t: number, rate: number, held: boolean, flag: string, stop: number? } -- rate: ход часов сейчас, stop: H
function Yard.clock(mark: string?, now: number): Clock
	local shift, kind, at, flag = string.match(mark or "0", "^([%-%d%.]+)([:~]?)([%-%d%.]*)(%a?)$")
	local raw, stop, e = now - (tonumber(shift) or 0), tonumber(at), Yard.EASE
	if not stop then
		return { t = raw, rate = 1, held = false, flag = "", stop = nil }
	end
	local u = math.clamp((raw - stop + e) / (2 * e), 0, 1) -- доля остановки или разгона
	if kind == ":" then
		return { t = if u <= 0 then raw else stop - e * (1 - u) ^ 2, rate = 1 - u, held = true, flag = flag :: string, stop = stop }
	end
	return { t = if u >= 1 then raw else stop + e * u ^ 2, rate = u, held = u < 1, flag = "", stop = if u < 1 then stop else nil }
end
function Yard.hold(mark: string?, stop: number, flag: string): string
	return string.format("%s:%.3f%s", string.match(mark or "0", "^[%-%d%.]+") or "0", stop, flag)
end
function Yard.go(stop: number, now: number): string
	return string.format("%.3f~%.3f", now - stop + Yard.EASE, stop)
end

-- Кто живёт во дворе (атрибут Home): "вид:мутация:уровень:ступень:имя" через запятую, сильные первыми.
-- role: имя зверя во дворе, до 12 букв и цифр, у каждого своё (Yard.name). Без имени он зовётся по характеру: chief, chief2...
export type One = { role: string, s: string, m: string, g: string?, k: number? } -- k: во сколько раз крупнее мерок двора (PetData.bulk)
Yard.LEAST = 6 -- а столько, когда сервер загружен
Yard.MANY, Yard.SAME = 8, 2 -- сколько живёт сразу, если влезут (Walk.room), и сколько из них одного вида
Yard.ROSTER = 14 -- сколько записано в Home: кому места не хватило, выходит на смену
Yard.SEEN = 3 -- сколько видно у соседа
function Yard.home(text: string?): { One }
	local out: { One }, taken: { [string]: boolean } = {}, {}
	for row in string.gmatch(text or "", "[^,]+") do
		local s, m, level, g, id = string.match(row, "^([%w_]+):(%w+):(%d+):?(%a*):?(%w*)$")
		local kind = Yard.ROLE[(s or "") :: string]
		if not kind then
			continue
		end
		local role = if id ~= "" then id :: string else kind
		local n = 1
		while taken[role] do
			n += 1
			role = `{kind}{n}`
		end
		taken[role] = true
		table.insert(out, { role = role, s = s :: string, m = m :: string, g = if g ~= "" then g :: string else nil, k = PetData.bulk(s :: string, tonumber(level) or 1) })
	end
	return out
end
-- Имя зверя во дворе по его номеру в сохранении.
function Yard.name(uid: string): string
	return "p" .. string.sub(string.gsub(uid, "%W", ""), 1, 9)
end

return Yard
