--!strict
-- Двор игрока у дороги: что где стоит и где в какую секунду чей питомец. По этим числам клиент рисует,
-- а сервер проверяет, дотянется ли гость. Точки в системе двора (Plots.yard): -Z смотрит на дорогу, z от 0 у дороги до 98 у настила.
local Yard = {}

Yard.HALF, Yard.TO = 31.5, 98
Yard.FLOOR = 0.45 -- верх утоптанного снега
Yard.LONG = 50 -- секунд в одном дне двора, потом всё сначала с того же места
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
	inferno_dragon = { 10.4, 6, 5.6 }, toxic_hydra = { 10.2, 5.4, 5.6 }, toxic_angler = { 10.1, 5.5, 5.7 }, moon_moth = { 10, 5.8, 5.9 }, crystal_nautilus = { 10.2, 5.7, 6.5 }, prism_mantis = { 10.1, 5.7, 6 }, candy_glaucus = { 10.1, 5.7, 5.6 }, candy_hippocampus = { 10.1, 6.3, 5.9 }, candy_kraken = { 10.4, 6.3, 6 }, crystal_dragon = { 10.4, 5.9, 6.5 }, astral_leviathan = { 10.5, 5.9, 6 }, star_anomalocaris = { 10.3, 6.5, 6.1 },
} :: { [string]: { number } }
-- Чем ещё заняться со зверем: номер сцены 8 угощение, 9 мяч. Кого здесь нет, у того нет и кнопки.
Yard.TREAT, Yard.BALL = 8, 9
Yard.PLAY = {
	frost_jerboa = { [8] = 7.64 }, snow_markhor = { [8] = 7.32 }, leaf_pangolin = { [8] = 7.34 },
	night_panther = { [8] = 7.77 }, phoenix = { [8] = 7.42 }, storm_wolf = { [8] = 7.11, [9] = 7.66 },
} :: { [string]: { [number]: number } }
function Yard.time(s: string, n: number): number?
	local list = if n >= Yard.TREAT then Yard.PLAY[s] else Yard.TIME[s]
	return list and list[n]
end
Yard.RISE = 1.5 -- гость ушёл посреди сцены: столько зверь ещё встаёт
Yard.TURN = 2.6 -- до него зверь поворачивается к гостю, а гость подходит
Yard.HILL = { x = 19, z = 82, r = 11.5, flat = 5, h = 0 } -- горки больше нет, двор ровный: на её месте стоят вещи игрока

-- Ступень двора: новичок, обжитой, богатый. Растёт от открытых миров и перерождений.
function Yard.level(worlds: number, stars: number): number
	return if worlds >= 6 or stars >= 3 then 3 elseif worlds >= 3 or stars >= 1 then 2 else 1
end

export type Stop = { [any]: any } -- { секунда, x, z, как пришёл, yaw = куда смотрит (0 на дорогу) }, см. Acting.path
export type Role = { stops: { Stop }, still: { { number } } } -- still: когда стоит на месте и его можно погладить

-- Кто чьим путём ходит по двору. Живут там только те, у кого есть своё поглаживание.
Yard.ROLE = {
	storm_wolf = "chief", moss_shoebill = "guard", frost_jerboa = "imp",
	snow_markhor = "chief", frost_narwhal = "chief", frost_mammoth = "guard",
	leaf_pangolin = "imp", grove_tortoise = "guard", spirit_stag = "chief",
	lava_babirusa = "imp", candy_baku = "guard",
	sun_lion = "chief", ember_tarsier = "imp", night_panther = "chief",
	dune_ammit = "guard", celestial_qilin = "chief", yeti_king = "guard",
	sand_moloch = "imp", crystal_dimetrodon = "guard", void_tarasque = "guard",
	magma_therizino = "guard", dune_secretary = "chief",
	shroom_armadillo = "imp", phoenix = "chief", nebula_quetzal = "guard", inferno_dragon = "chief", toxic_hydra = "guard", toxic_angler = "imp", moon_moth = "imp", crystal_nautilus = "imp", prism_mantis = "guard", candy_glaucus = "imp", candy_hippocampus = "guard", candy_kraken = "chief", crystal_dragon = "chief", astral_leviathan = "chief", star_anomalocaris = "imp",
} :: { [string]: string }

-- Круг погони вокруг китоглава.
local C, RX, RZ = { -4.5, 40 }, 18, 21.5
local function ring(from: number, to: number, a: number, b: number, n: number): { Stop }
	local out = {}
	for i = 0, n do
		local u = i / n
		local w = a + (b - a) * u
		table.insert(out, { from + (to - from) * u, C[1] + RX * math.cos(w), C[2] + RZ * math.sin(w), "run", yaw = math.atan2(RX * math.sin(w) * (b - a), -RZ * math.cos(w) * (b - a)) })
	end
	return out
end
local function join(...: { Stop }): { Stop }
	local out = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #out + 1, out)
	end
	return out
end

local H = Yard.HILL.h
Yard.LIFE = {
	-- Вожак: спит у огня, выходит на горку, воет, гоняет мелкого, ест и ложится, покрутившись на месте.
	chief = {
		stops = join({
			{ 0, 8, 38.5, yaw = -1.57 }, { 9.5, 8, 38.5, yaw = -1.57 }, { 13.3, 9.5, 60.5, "walk", yaw = -2.5 }, { 13.7, 9.5, 60.5, yaw = -2.5 },
			{ 14.4, 19, 82, "leap", y = H, high = 3.6, yaw = -2.6, sink = 0.4 }, { 14.9, 19, 82, y = H, yaw = -2.6 }, { 16.2, 19, 82, y = H, yaw = 1.15 }, { 20.5, 19, 82, y = H, yaw = 1.05 },
			{ 21.15, 9, 61.5, "leap", high = 2.6, yaw = 0.95, sink = 0.45, set = 0.3 },
		}, ring(21.75, 28.2, 1.2, 11.48, 22), {
			{ 28.95, 12.8, 24, "slide", yaw = -2.05 }, { 30.2, 12.8, 24.5, yaw = 2.2 }, { 33, 12.8, 24.5, yaw = 2.2 }, { 35.2, -3, 22.5, "walk", yaw = 1.6 }, { 37, -15, 37.5, "walk", yaw = 1.57 }, { 41.4, -15, 37.5, yaw = 1.57 },
			{ 43, -11.5, 42, "walk", yaw = -2.1 }, { 44.8, 3.5, 42.5, "walk", yaw = -1.4 }, { 45.7, 8, 38.5, "walk", yaw = 0.4 }, { 46.5, 8, 38.5, yaw = 2.2 }, { 47.3, 8, 38.5, yaw = -1.57 }, { 50, 8, 38.5, yaw = -1.57 },
		}),
		still = { { 0, 9 }, { 30.4, 32.8 }, { 39.2, 41 }, { 49.6, 50 } },
	},
	-- Сторож: стоит столбом у двери, выходит на середину и крыльями останавливает погоню.
	guard = {
		stops = {
			{ 0, -8.5, 60.5, yaw = 0.15 }, { 9.6, -8.5, 60.5, yaw = 0.15 }, { 14, -4, 40, "walk", yaw = -0.3 }, { 21, -4, 40, yaw = -0.3 }, { 22.6, -4, 40, yaw = 1.1 }, { 24, -4, 40, yaw = 0.6 }, { 25.6, -4, 40, yaw = -0.4 }, { 27.35, -4, 40, yaw = -0.94 }, { 28.1, -3, 38.5, "leap", high = 3.4, yaw = -0.94, sink = 0.55, set = 0.4 }, { 34.4, -3, 38.5, yaw = -0.94 },
			{ 35.6, -3.6, 42.5, "walk", yaw = -2.4 }, { 39.6, -8.5, 60.5, "walk", yaw = -2.9 }, { 41, -8.5, 60.5, yaw = -1.4 }, { 42.2, -8.5, 60.5, yaw = 0.15 }, { 50, -8.5, 60.5, yaw = 0.15 },
		},
		still = { { 0, 9.4 }, { 14.4, 20.8 }, { 32.2, 34.2 }, { 44.6, 50 } },
	},
	-- Непоседа: копает, лезет к спящему, гоняет мяч, подвывает, удирает и прячется за сторожа.
	imp = {
		stops = join({
			{ 0, -13, 19, yaw = 2.5 }, { 3.9, -13, 19, yaw = 2.5 }, { 4.5, -8, 21.5, "run", yaw = -1.6 }, { 5.6, 13.5, 26, "run", yaw = -2.2 }, { 6, 13.8, 27, yaw = 3.05 }, { 6.75, 13.8, 27, yaw = 3.05 },
			{ 7.2, 10, 18.5, "leap", high = 2.6, yaw = -2.6, sink = 0.14 }, { 8.6, 10, 18.5, yaw = -2.9 }, { 9.1, 6, 20.5, "run", yaw = 1.7 }, { 9.65, -3.4, 25.5, "run", yaw = 1.9 }, { 10.6, -5, 26.5, "walk", yaw = 1.9 },
			{ 12.4, -5, 26.5, yaw = 1.9 }, { 13.4, -17, 32, "run", yaw = 1.7 }, { 14.3, -18, 33, yaw = -2.0 }, { 19.7, -18, 33, yaw = -2.25 },
			{ 20.1, -18, 33, "leap", high = 2.4, yaw = -2.0, sink = 0.12 }, { 20.6, -17.5, 36, "run", yaw = -2.6 },
		}, ring(21.2, 25.3, 2.05, 8.4, 13), {
			{ 26.1, -12.2, 50.5, "run", yaw = 0.2 }, { 26.9, -12.2, 50.5, yaw = -1.1 }, { 28, -12.2, 50.5, yaw = -1.1 }, { 28.9, -14.8, 54.5, "walk", yaw = -1 }, { 33.2, -14.8, 54.5, yaw = -1 }, { 34, -15, 41, "run", yaw = 0.6 }, { 35.4, -24.5, 26, "run", yaw = 1.5 }, { 36, -24.8, 27, yaw = 2.3 },
			{ 40.4, -24.8, 27, yaw = 2.3 }, { 41.4, -16, 19, "run", yaw = -1.0 }, { 42, -13, 19, "run", yaw = -1.5 }, { 43, -13, 19, yaw = 0 }, { 47.8, -13, 19, yaw = 0 }, { 49, -13, 19, yaw = 2.5 }, { 50, -13, 19, yaw = 2.5 },
		}),
		still = { { 0, 3.7 }, { 10.8, 12.2 }, { 14.6, 19.4 }, { 31.8, 33 }, { 38.4, 40.2 }, { 45.2, 50 } },
	},
} :: { [string]: Role }
for _, role in Yard.LIFE do
	for _, s in role.stops do
		s.how = s[4] -- так его ждёт Acting.path
	end
end

-- Высота снега во дворе.
function Yard.high(x: number, z: number): number
	local hill = Yard.HILL
	local r = math.sqrt((x - hill.x) ^ 2 + (z - hill.z) ^ 2)
	local u = math.clamp((hill.r - r) / (hill.r - hill.flat), 0, 1)
	return Yard.FLOOR + hill.h * (0.5 - 0.5 * math.cos(math.pi * u))
end

-- Часы двора. mark: "сдвиг" или "сдвиг:где стоят", пока кого-то гладят.
function Yard.clock(plot: number, mark: string?, now: number): (number, boolean)
	local shift: any, held: any = string.match(mark or "0", "^([%-%d%.]+):?([%d%.]*)h?$")
	local stop = tonumber(held)
	if stop then
		return stop, true
	end
	return (now - (tonumber(shift) or 0) + plot * 17) % Yard.LONG, false
end
-- Отметка, с которой часы после паузы пойдут дальше с того же места.
function Yard.go(plot: number, held: number, now: number): string
	return string.format("%.3f", (now + plot * 17 - held) % Yard.LONG)
end

-- Ближайший миг, когда этот зверь спокойно стоит: до него он доигрывает своё.
function Yard.rest(role: string, t: number): number
	for _, w in Yard.LIFE[role].still do
		if t <= w[2] then
			return math.max(t, w[1])
		end
	end
	return Yard.LONG
end

-- Где он в эту секунду, грубо: для проверки расстояния.
function Yard.place(role: string, t: number): (number, number)
	local stops = Yard.LIFE[role].stops
	local i = 1
	while i < #stops - 1 and stops[i + 1][1] <= t do
		i += 1
	end
	local a, b = stops[i], stops[i + 1]
	local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	return a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
end

-- "вид:мутация:уровень:ступень" -> { роль, вид... }, не больше одного на роль.
function Yard.home(text: string?): { { role: string, s: string, m: string, g: string? } }
	local out, taken = {}, {}
	for s, m, g in string.gmatch(text or "", "([%w_]+):(%w+):%d+:?(%a*)") do
		local role = Yard.ROLE[s :: string]
		if role and not taken[role] then
			taken[role] = true
			table.insert(out, { role = role, s = s :: string, m = m :: string, g = if g ~= "" then g :: string else nil })
		end
	end
	return out
end

return Yard
