--!strict
-- Общий план: пока гость идёт к зверю, камера стоит сбоку и держит обоих целиком. Никто не проходит у самого объектива, гость не прячется за зверем.
-- Всё в осях сцены: зверь в нуле, base как у Cuddle.
local Wide = {}
local V3 = Vector3.new
local abs, min, max, sin, cos, pi = math.abs, math.min, math.max, math.sin, math.cos, math.pi
local FLAT = V3(1, 0, 1)
local NEAR = 6 -- ближе к объективу никого
local HEAD = 5.6 -- рост гостя
local FAR = { 8.5, 12, 16, 21 }

export type Shot = { eye: Vector3, see: Vector3, fov: number }

-- Насколько взгляд из a в b задевает круг: 0 чисто.
local function hits(a: Vector3, b: Vector3, x: number, z: number, r: number, high: number): number
	local d = (b - a) * FLAT
	local to = V3(x - a.X, 0, z - a.Z)
	local u = math.clamp(to:Dot(d) / max(0.01, d:Dot(d)), 0, 1)
	return if a.Y + (b.Y - a.Y) * u > high then 0 else max(0, r - (to - d * u).Magnitude)
end

-- Угол, поворот к середине и нужный раствор, чтобы все точки влезли.
local function frame(eye: Vector3, points: { Vector3 }, aspect: number): Shot
	local see = Vector3.zero
	for _, p in points do
		see += p / #points
	end
	local fov: number = 60
	for _ = 1, 3 do
		local at = CFrame.lookAt(eye, see)
		local low: Vector3, high: Vector3 = V3(9, 9, 0), V3(-9, -9, 0) -- по двум осям кадра
		for _, p in points do
			local q = at:PointToObjectSpace(p)
			local z = max(1, -q.Z)
			low, high = low:Min(q / z) :: any, high:Max(q / z) :: any
		end
		local far = (see - eye).Magnitude
		see = at * V3((low.X + high.X) / 2 * far, (low.Y + high.Y) / 2 * far, -far)
		fov = 2 * math.deg(math.atan(1.17 * max(high.Y - low.Y, (high.X - low.X) / aspect) / 2))
	end
	return { eye = eye, see = see, fov = max(fov, 40) }
end

-- walk: путь гостя от того места, где он сейчас. r, tall: сколько места занимает зверь вокруг себя и его рост. next: камера сцены, когда к ней подъедут.
-- wing: где крылья, пока зверь поворачивается, и где в это время гость, web: полширины крыла. block: что закрывает вид { x, полширины, z, высота }. bad: насколько плох взгляд для двора (забор, фон).
function Wide.pick(walk: { Vector3 }, r: number, tall: number, aspect: number, next: Vector3, wing: { { at: Vector3, list: { Vector3 } } }, web: number, block: { { number } }, bad: (Vector3, Vector3, number) -> number): Shot
	local last = walk[#walk]
	local best: Shot, least = { eye = next, see = V3(0, 3, 0), fov = 60 }, math.huge
	local home = math.atan2(next.X, next.Z)
	for i = 0, 35 do
		local a = home + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * pi / 18 -- от ближних к сцене углов: дальние отпадают сразу
		local side = V3(sin(a), 0, cos(a))
		for j = 0, 11 do -- четыре удаления, с каждого обычный взгляд и два повыше, поверх костра и поленниц
			local more, lift = FAR[j // 3 + 1], j % 3
			local out = r + more
			local eye = side * out + V3(0, 4.5 + 0.12 * out + lift * (3 + 0.2 * out), 0)
			local turn = (home - a + pi) % (2 * pi) - pi
			-- Сбоку: гость не перед зверем и не за ним, и не спиной к камере: видно, что у него в руках. Подъезд к сцене короткий.
			local by = side:Dot((last * FLAT).Unit)
			local cost = 5 * lift + 45 * by ^ 2 + 60 * max(0, by) + 36 * abs(turn)
			local function clear(from: Vector3, p: Vector3) -- между камерой и гостем ни зверя, ни вещей
				cost += 90 * max(0, NEAR + 2.5 - ((from - p) * FLAT).Magnitude) + 60 * min(1, hits(from, p, 0, 0, min(r, (p * FLAT).Magnitude - 0.5) * 0.95, 99))
				for _, b in if cost < least then block else {} do
					cost += 45 * min(1.5, hits(from, p, b[1], b[3], b[2], b[4]))
				end
			end
			for _, b in if cost < least then block else {} do
				cost += 25 * min(2, hits(eye, Vector3.zero, b[1], b[3], b[2], b[4])) + 40 * max(0, b[2] + 1.5 - V3(eye.X - b[1], 0, eye.Z - b[3]).Magnitude)
			end
			for _, p in walk do
				if cost < least then
					cost += 12 * min(1, hits(eye, Vector3.zero, p.X, p.Z, 1.3, 99)) -- и сам гость не проходит перед зверем
					clear(eye, p)
				end
			end
			for _, one in wing do
				if cost > least then
					break
				end
				local to = one.at + V3(0, 3, 0) - eye
				local shut = 0
				for _, w in one.list do
					local v = w - eye
					local u = v:Dot(to) / to:Dot(to)
					if u > 0 and u < 1 then
						shut = max(shut, web + 1 - (v - to * u).Magnitude)
					end
				end
				cost += 90 * min(1.5, shut)
			end
			for u = 0.25, 1, 0.25 do
				if cost < least then
					local q, far = a + turn * u, out + ((next * FLAT).Magnitude - out) * u
					clear(V3(sin(q) * far, eye.Y + (next.Y - eye.Y) * u, cos(q) * far), last)
				end
			end
			if cost > least then
				continue
			end
			local across = V3(side.Z, 0, -side.X) * r * 0.9
			local front, up = side * r * 0.6, V3(0, tall, 0)
			local points = { across, -across, across + up, up - across, front, front + up }
			for _, p in walk do
				for w = -1.8, 1.8, 3.6 do -- с руками
					table.insert(points, p + side:Cross(Vector3.yAxis) * w)
					table.insert(points, p + side:Cross(Vector3.yAxis) * w + V3(0, HEAD, 0))
				end
			end
			local shot = frame(eye, points, aspect)
			cost += 2.5 * max(0, shot.fov - 58) + 0.35 * more + bad(eye, shot.see, shot.fov)
			if cost < least then
				best, least = shot, cost
			end
		end
	end
	return best
end

-- Кто-то выходит за край: камера не двигается, раствор шире.
function Wide.hold(shot: Shot, base: CFrame, points: { Vector3 }, aspect: number, dt: number)
	local at = base * CFrame.lookAt(shot.eye, shot.see)
	local need = 0
	for _, p in points do
		local q = at:PointToObjectSpace(p)
		need = max(need, abs(q.X) / aspect / max(1, -q.Z), abs(q.Y) / max(1, -q.Z))
	end
	local fov = min(76, 2 * math.deg(math.atan(1.12 * need)))
	if fov > shot.fov then
		shot.fov += (fov - shot.fov) * (1 - math.exp(-22 * dt))
	end
end

-- Подъезд от общего плана к камере сцены, u от 0 до 1: вокруг зверя, а не сквозь него.
function Wide.ride(base: CFrame, shot: Shot, at: CFrame, fov: number, u: number): (CFrame, number)
	local to = base:ToObjectSpace(at)
	local a, b = shot.eye, to.Position
	local from, turn = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
	local q = from + ((turn - from + pi) % (2 * pi) - pi) * u
	local ra, rb = (a * FLAT).Magnitude, (b * FLAT).Magnitude
	local far = ra + (rb - ra) * u
	local eye = V3(sin(q) * far, a.Y + (b.Y - a.Y) * u, cos(q) * far)
	local ahead = max(4, (shot.see - to.Position):Dot(to.LookVector)) -- точка, на которую смотрят, едет по прямой
	return base * CFrame.lookAt(eye, shot.see:Lerp(to.Position + to.LookVector * ahead, u)), shot.fov + (fov - shot.fov) * u
end

return Wide
