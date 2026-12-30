--!strict
-- Чем крутой поворот отдаётся в санях, в седоках и в ватрушке на верёвке. Чистый Luau, без Roblox: проверка в tools/test/skid.luau.
-- Всё идёт от крутизны дороги (Path.steep, 1 круче всего направо): она растёт и спадает плавно, поэтому рывков неоткуда взяться.
local Skid = {}
local RATE = 240 -- шагов в секунду: на любой частоте кадров выходит одно и то же

-- Догоняет цель без перелёта. rate: чем больше, тем быстрее, отстаёт на 2 / rate секунд.
export type Chase = { x: number, v: number }
function Skid.chase(c: Chase, to: number, rate: number, dt: number): number
	local off, push = c.x - to, c.v + rate * (c.x - to)
	local e = math.exp(-rate * dt)
	c.x, c.v = to + (off + push * dt) * e, (c.v - rate * push * dt) * e
	return c.x
end

-- Сани. slide: насколько идут юзом, amp: во сколько силы.
export type Sled = { slide: Chase, amp: Chase }
Skid.YAW, Skid.ROLL, Skid.SLIP = 0.25, 0.19, 1.6 -- на самой крутизне: задок 14 градусов, крен 11, сами сани наружу
local QUICK = 9
Skid.AHEAD = 2 / QUICK -- на столько секунд вперёд смотреть на дорогу, чтобы не отставать от неё
function Skid.sled(): Sled
	return { slide = { x = 0, v = 0 }, amp = { x = 0.6, v = 0 } }
end
function Skid.step(s: Sled, steep: number, amp: number, dt: number): number
	return Skid.chase(s.slide, steep * Skid.chase(s.amp, amp, 5, dt), QUICK, dt)
end

-- Груз на верёвке. У него своя скорость, он скользит по снегу; верёвка только тянет, короче своей длины она провисает и ни на что не действует.
export type Load = { x: number, z: number, vx: number, vz: number }
Skid.LONG, Skid.CLOSE = 14.5, 7 -- от крюка саней до середины ватрушки; ближе не подъезжает
-- Снег тормозит вдоль верёвки слабо, поперёк сильнее. Это доля скорости за секунду, поэтому на любой скорости саней ватрушку выносит одинаково.
Skid.ALONG, Skid.ACROSS = 1.1, 2.7
local STIFF, CALM = 700, 46 -- тянется не больше чем на 3 %
function Skid.count(dt: number): number
	return math.max(1, math.floor(dt * RATE + 0.5))
end
-- Ускорение груза. hx, hz и hvx, hvz: где крюк и куда едет.
function Skid.pull(r: Load, hx: number, hz: number, hvx: number, hvz: number): (number, number)
	local dx, dz = hx - r.x, hz - r.z
	local far = math.sqrt(dx * dx + dz * dz)
	if far < 0.01 then
		return 0, 0
	end
	local ux, uz = dx / far, dz / far
	local along, side = r.vx * ux + r.vz * uz, r.vx * -uz + r.vz * ux
	local ax = -Skid.ALONG * along * ux + Skid.ACROSS * side * uz
	local az = -Skid.ALONG * along * uz - Skid.ACROSS * side * ux
	if far > Skid.LONG then
		local pull = STIFF * (far - Skid.LONG) + CALM * ((hvx - r.vx) * ux + (hvz - r.vz) * uz)
		if pull > 0 then
			ax += pull * ux
			az += pull * uz
		end
	elseif far < Skid.CLOSE then -- сани встали: упирается в них, а не въезжает
		local push = 60 * (Skid.CLOSE - far) + 9 * math.max(0, (r.vx - hvx) * ux + (r.vz - hvz) * uz)
		ax -= push * ux
		az -= push * uz
	end
	return ax, az
end
return Skid
