--!strict
-- Поза прыжка по фазам. tau: -1..0 присел и толкается, 0..1 летит, 1..2 приземлился и гасит удар.
-- Ключи: общая поза и лапы (передние F, задние H). Каждая лапа: подъём, вынос назад, наклон стопы, опора (1 стоит на земле, 0 висит с телом).
-- hinge: вокруг чего наклоняется тело. -1 таз (толчок), 1 плечи (посадка), 0 середина.
local Jump = {}

type Key = { t: number, pitch: number, hinge: number, lift: number, chest: number, neck: number, head: number, tail: number, beat: number, F: { number }, H: { number } }
type Leg = { name: string, front: boolean, side: number }

local function key(t: number, pitch: number, hinge: number, lift: number, chest: number, neck: number, head: number, tail: number, beat: number, F: { number }, H: { number }): Key
	return { t = t, pitch = pitch, hinge = hinge, lift = lift, chest = chest, neck = neck, head = head, tail = tail, beat = beat, F = F, H = H }
end

-- Бросок хищника: припал, выстрелил задними, вытянулся в струну, сел на передние.
local LEAP: { Key } = {
	key(-0.45, -0.12, 0, -0.17, -0.1, 0.12, 0.12, 0.25, 0.7, { 0, -0.25, 0, 1 }, { 0, -0.55, 0, 1 }),
	key(-0.12, 0.3, -1, -0.12, 0.1, 0.2, 0.05, 0.1, 0.2, { 0.4, -0.3, -0.9, 0 }, { 0, 0.15, -0.3, 1 }),
	key(0.08, 0.52, -1, 0, 0.12, 0.05, -0.1, -0.3, -0.7, { 0.4, -0.85, -0.2, 0 }, { 0, 1.0, -1.1, 1 }),
	key(0.34, 0.24, 0, 0.02, 0.1, -0.1, -0.05, -0.25, -0.1, { 0.38, -1.15, 0.2, 0 }, { 0.15, 1.2, -1.4, 0 }),
	key(0.62, -0.1, 0, 0.02, -0.06, -0.05, 0.1, 0.05, 0.35, { 0.2, -1.0, 0.3, 0 }, { 0.45, 0.6, -1.2, 0 }),
	key(0.88, -0.38, 0.6, 0, -0.1, 0.2, 0.2, 0.4, 0.6, { 0.02, -0.75, 0.3, 0.4 }, { 0.55, 0.1, -0.9, 0 }),
	key(1.05, -0.36, 1, -0.05, -0.08, 0.3, 0.2, 0.55, 0.3, { 0, -0.4, 0.1, 1 }, { 0.5, -0.25, -0.5, 0 }),
	key(1.4, -0.16, 1, -0.17, -0.22, 0.25, 0.1, 0.3, 0, { 0, 0.3, 0, 1 }, { 0.12, -0.65, 0.1, 0.6 }),
	key(1.72, 0.1, -0.6, -0.12, 0.05, 0.05, 0, 0, 0, { 0.35, 0.3, -0.9, 0 }, { 0, -0.25, 0, 1 }),
}
-- Препятствие выше зверя: вскочил на него передними, подобрал задние, оттолкнулся от верха и спрыгнул.
local VAULT: { Key } = {
	key(-0.45, -0.04, 0, -0.15, 0, 0.2, 0.1, 0.2, 0.7, { 0, -0.3, 0, 1 }, { 0, -0.5, 0, 1 }),
	key(-0.05, 0.42, -1, -0.03, 0.1, 0.15, 0, 0, -0.5, { 0.6, -0.55, -0.4, 0 }, { 0, 0.6, -0.8, 1 }),
	key(0.18, 0.34, 0, 0, 0.05, 0, 0, -0.1, -0.2, { 0.25, -0.8, 0.2, 0.3 }, { 0.3, 0.9, -1.3, 0 }),
	key(0.34, 0.12, 1, -0.05, -0.1, 0.1, 0.1, 0.2, 0.5, { 0, -0.3, 0.1, 1 }, { 0.5, 0.3, -1.0, 0 }),
	key(0.48, 0.04, 0, -0.15, -0.2, 0.2, 0.1, 0.3, 0.6, { 0, 0.25, 0, 1 }, { 0.1, -0.5, 0.1, 0.7 }),
	key(0.6, 0.2, -1, -0.05, 0.1, 0.1, 0, 0, -0.5, { 0.5, -0.4, -0.6, 0 }, { 0, 0.1, -0.2, 1 }),
	key(0.72, 0.05, -0.5, 0.02, 0.1, -0.1, 0, -0.3, -0.4, { 0.35, -1.0, 0.2, 0 }, { 0, 0.95, -1.2, 0.8 }),
	key(0.88, -0.4, 0.4, 0, -0.08, 0.2, 0.2, 0.4, 0.5, { 0.05, -0.8, 0.3, 0 }, { 0.45, 0.7, -1.3, 0 }),
	key(1.05, -0.42, 1, -0.05, -0.05, 0.3, 0.2, 0.6, 0.3, { 0, -0.4, 0.1, 1 }, { 0.5, 0.1, -0.8, 0 }),
	key(1.4, -0.18, 1, -0.18, -0.22, 0.25, 0.1, 0.3, 0, { 0, 0.3, 0, 1 }, { 0.12, -0.65, 0.1, 0.6 }),
	key(1.72, 0.1, -0.6, -0.12, 0.05, 0.05, 0, 0, 0, { 0.35, 0.3, -0.9, 0 }, { 0, -0.25, 0, 1 }),
}

local FIELDS = { "pitch", "hinge", "lift", "chest", "neck", "head", "tail", "beat" }

-- Гладкая кривая через ключи: скорость в ключе берётся по соседям.
local function curve(keys: { Key }, t: number, read: (Key) -> number): number
	local n = #keys
	if t <= keys[1].t then
		return read(keys[1])
	elseif t >= keys[n].t then
		return read(keys[n])
	end
	local i = 1
	while keys[i + 1].t < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local before, after = keys[math.max(1, i - 1)], keys[math.min(n, i + 2)]
	local w = b.t - a.t
	local va, vb = read(a), read(b)
	local ma = (vb - read(before)) / (b.t - before.t) * w
	local mb = (read(after) - va) / (after.t - a.t) * w
	local u = (t - a.t) / w
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * va + (u3 - 2 * u2 + u) * ma + (3 * u2 - 2 * u3) * vb + (u3 - u2) * mb
end

-- Вся поза одной таблицей: общие величины по имени, лапы как «имя и номер», w — насколько прыжок заменяет бег.
function Jump.pose(vault: boolean, tau: number, legs: { Leg }): { [string]: number }
	local keys = if vault then VAULT else LEAP
	local out: { [string]: number } = {}
	for _, name in FIELDS do
		out[name] = curve(keys, tau, function(k: any): number
			return k[name]
		end)
	end
	for _, l in legs do
		-- Ведущая лапа чуть раньше своей пары.
		local t = tau + l.side * (if l.front then 0.05 else 0.025)
		for i = 1, 4 do
			local v = curve(keys, t, function(k: any): number
				return (if l.front then k.F else k.H)[i]
			end)
			out[l.name .. i] = if i == 1 then math.max(0, v) elseif i == 4 then math.clamp(v, 0, 1) else v
		end
	end
	local w = math.min(math.clamp((tau + 1) / 0.4, 0, 1), math.clamp((2 - tau) / 0.35, 0, 1))
	out.w = w * w * (3 - 2 * w)
	return out
end

return Jump
