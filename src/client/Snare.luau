--!strict
-- Счёт подсечки (docs/third.md): ватрушка на верёвке, хранитель и лапа, которая в неё попала. Чистый Luau, без Roblox: проверка в tools/test/snare.luau.
-- Места от саней: x вбок по дороге, z назад. Ватрушку никто не ведёт в точку: снег тянет её назад, третий правит вбок, верёвка только держит.
local Skid = require(script.Parent.Skid)

local Snare = {}
local max, min, clamp, exp, sqrt = math.max, math.min, math.clamp, math.exp, math.sqrt
Snare.HOOK = 6.5 -- крюк саней
Snare.HIT = 0.85 -- верёвка натянулась под лапой
Snare.FACE, Snare.LIE, Snare.RISE, Snare.DONE = 0.27, 0.72, 1.0, 1.4 -- после неё: морда в снегу, проехал, поднял голову, снова бежит
Snare.HOP = 0.55 -- если не попал: столько перепрыгивает верёвку
local ALONG = 5.5 -- на таком месте верёвки лапа
local AIM, RUSH = 13, 26 -- где должна быть ватрушка в этот миг и как быстро идти вбок
local CARVE, RIM = 260, 5 -- сильнее третий вбок не свернёт; ближе к лапе ватрушка не подойдёт, верёвка уже соскочила
local SPOT = { x = 4.3, z = 10.2 } -- там верёвка в миг зацепа: туда он и прыгает
local SLIDE = 62 -- лёжа на животе едет по снегу и отстаёт не быстрее этого, а то на большой скорости пропал бы из вида
local PLANT = 300 -- лапа упёрлась в снег: сани уезжают от неё

export type Arm = { x: number, z: number } -- где лапа от середины тела: вбок и вперёд
export type Snare = {
	t: number, side: number, hit: boolean, arm: Arm,
	x: number, z: number, vx: number, vz: number, -- ватрушка
	gx: number, gz: number, gvx: number, gvz: number, -- хранитель
	px: number, pz: number, pvx: number, pvz: number, held: number?, slip: number?, -- лапа на верёвке, когда зацепилась и когда соскочила
	hx: number, tight: number, spun: boolean, -- где крюк, натянута ли, закрутило ли третьего
}
-- side: с какого бока саней ватрушка. gx, gz: где хранитель.
function Snare.new(side: number, hit: boolean, arm: Arm, x: number, z: number, vx: number, vz: number, gx: number, gz: number): Snare
	return { t = 0, side = side, hit = hit, arm = arm, x = x, z = z, vx = vx, vz = vz, gx = gx, gz = gz, gvx = 0, gvz = 0, px = 0, pz = 0, pvx = 0, pvz = 0, held = nil, slip = nil, hx = 0, tight = 0, spun = false }
end
-- Точка на верёвке, куда ляжет лапа.
function Snare.spot(s: Snare): (number, number)
	local dx, dz = s.x - s.hx, s.z - Snare.HOOK
	local far = max(0.01, sqrt(dx * dx + dz * dz))
	local k = min(ALONG, 0.6 * far) / far
	return s.hx + dx * k, Snare.HOOK + dz * k
end
-- Ускорение, с которым через left секунд окажешься в to со скоростью v.
local function reach(x: number, vx: number, to: number, v: number, left: number): number
	left = max(left, 0.05)
	return (6 * (to - x) - 2 * left * (2 * vx + v)) / (left * left)
end
-- Одна ниточка тянет груз: сила вдоль неё. long: сколько её осталось.
local function pull(s: Snare, ax: number, az: number, avx: number, avz: number, long: number): (number, number)
	local dx, dz = ax - s.x, az - s.z
	local far = max(0.01, sqrt(dx * dx + dz * dz))
	if far <= long then
		return 0, 0
	end
	local ux, uz = dx / far, dz / far
	local f = max(0, 1500 * (far - long) + 70 * ((avx - s.vx) * ux + (avz - s.vz) * uz))
	s.tight = max(s.tight, min(1, f / 400))
	return f * ux, f * uz
end

-- sx: где сани, svx: как идут вбок, v: их скорость.
function Snare.step(s: Snare, dt: number, sx: number, svx: number, v: number)
	local n = Skid.count(dt)
	local h = dt / n
	s.tight *= exp(-dt * 9)
	for i = 1, n do
		s.t += h
		s.hx = sx - svx * (dt - i * h)
		local left = Snare.HIT - s.t
		-- Ватрушка
		local ax, az = -0.5 * Skid.ACROSS * s.vx, Skid.ALONG * max(0, v - s.vz)
		if left > 0 then
			ax += clamp(reach(s.x, s.vx, s.hx - AIM * s.side, svx - RUSH * s.side, left), -CARVE, CARVE)
		end
		local fx, fz
		if s.held and not s.slip then
			local far = sqrt((s.px - s.hx) ^ 2 + (s.pz - Snare.HOOK) ^ 2)
			fx, fz = pull(s, s.px, s.pz, s.pvx, s.pvz, Skid.LONG - far)
			s.pvz = min(s.pvz + PLANT * h, 0.6 * v)
			s.pvx *= exp(-h * 4)
			s.px += s.pvx * h
			s.pz += s.pvz * h
			if Skid.LONG - far < RIM or s.t - s.held > 0.13 then
				s.slip = s.t
			end
		else
			fx, fz = pull(s, s.hx, Snare.HOOK, svx, 0, Skid.LONG)
		end
		if left < 0 and s.z < 13 and math.abs(s.x - s.hx) < 11 then -- бок саней твёрдый
			ax += (400 * (11 - math.abs(s.x - s.hx)) * (if s.x < s.hx then -1 else 1) - 25 * (s.vx - svx)) * min(1, (13 - s.z) / 3)
		end
		s.vx += (ax + fx) * h
		s.vz += (az + fz) * h
		s.x += s.vx * h
		s.z += s.vz * h
		-- Хранитель
		local px, pz = Snare.spot(s)
		if left > 0 then
			s.gvx += clamp(reach(s.gx, s.gvx, s.hx + (s.arm.x - SPOT.x) * s.side, 32 * s.side, left), -420, 420) * h
			s.gvz += clamp(reach(s.gz, s.gvz, SPOT.z + s.arm.z, -12, left), -420, 420) * h
			s.gvz = max(s.gvz, -0.9 * v)
		elseif s.hit then
			if not s.held then
				s.held, s.px, s.pz, s.pvx, s.pvz = s.t, px, pz, 0.3 * s.vx, 0
			end
			local q = s.t - (s.held :: number)
			s.gvx += ((if q < 0.2 then 30 * s.side else 0) - s.gvx) * (1 - exp(-h * (if q < 0.2 then 14 else 5)))
			if q < Snare.FACE then
				s.gvz += 170 * h
			elseif q < Snare.LIE then
				s.gvz += (min(0.55 * v, SLIDE) - s.gvz) * (1 - exp(-9 * h))
			end
		else -- перепрыгнул и бежит дальше
			s.gvx *= exp(-h * 5)
			if s.t < Snare.HIT + Snare.HOP then
				s.gvz += (12 - s.gvz) * (1 - exp(-5 * h))
			end
		end
		s.gx += s.gvx * h
		s.gz += s.gvz * h
	end
end
-- Догоняет: gap это место, куда его зовёт погоня. Возвращает, встал ли он на него.
function Snare.back(s: Snare, dt: number, gap: number, v: number): boolean
	local n = Skid.count(dt)
	local h = dt / n
	for i = 1, n do
		local k = clamp((s.t - dt + i * h - Snare.HIT - (if s.hit then Snare.LIE else Snare.HOP)) / 0.5, 0, 1)
		local was = s.gvz
		s.gvz = clamp(was + ((gap - s.gz) * 16 - 8 * was) * h * k, -0.9 * v, max(was, SLIDE))
		s.gz += (s.gvz - was) * h
	end
	return math.abs(gap - s.gz) < 2 and math.abs(s.gvz) < 12
end
return Snare
