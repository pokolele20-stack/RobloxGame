--!strict
-- Ледяное озеро: берег, скольжение, хоровод за руки, лунка и рыба подо льдом. Только числа и чистые функции:
-- клиент по ним рисует, сервер проверяет место и время. Точки озера: x и z от середины, y = 0 земля.
local Lake = {}

Lake.AT = Vector3.new(-238, 0, 222)
Lake.ICE = 0.5 -- верх льда
Lake.HOLE = { x = -21, z = 28, r = 3.1, room = 10 } -- room: ближе не подъехать, там чурбаки
Lake.SEATS = 2 -- два чурбака у одной лунки, друг напротив друга
Lake.MOST = 4 -- столько держатся за руки
Lake.REACH = 16 -- с какого расстояния дают руку
Lake.HAND = 6 -- столько рука протянута
Lake.TOP = 37 -- шаг в лагере 28: на льду быстрее, но не сразу
local sin, cos, pi, exp, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.exp, math.min, math.max, math.abs, math.sqrt
local clamp = math.clamp

-- Берег неровный. a: угол от +x к +z.
function Lake.edge(a: number): number
	return 52 + 3.5 * sin(2 * a + 0.5) + 2.5 * sin(3 * a + 2.1)
end
-- Входы без сугроба: к площади и к дворам. Угол и половина ширины.
Lake.GATES = { { 0, 9 }, { -1.05, 7 } }
function Lake.open(a: number): boolean
	for _, g in Lake.GATES do
		local d = (a - g[1] + pi) % (2 * pi) - pi
		if abs(d) * 50 < g[2] then
			return true
		end
	end
	return false
end
-- Точка мира в озере. room: запас наружу.
function Lake.on(p: Vector3, room: number?): boolean
	local x, z = p.X - Lake.AT.X, p.Z - Lake.AT.Z
	return sqrt(x * x + z * z) < Lake.edge(math.atan2(z, x)) + (room or 0)
end

---------------------------------------------------------------------------
-- Скольжение. Тело смотрит, куда просят, а едет ещё туда, куда ехало: занос. Конёк держит лишь часть, остальное летит крошкой.
---------------------------------------------------------------------------
export type Skate = { x: number, z: number, vx: number, vz: number, yaw: number, beat: number, slip: number, turn: number, brake: boolean, push: number, hit: number }
function Lake.skate(x: number, z: number, vx: number, vz: number, yaw: number): Skate
	return { x = x, z = z, vx = vx, vz = vz, yaw = yaw, beat = 0, slip = 0, turn = 0, brake = false, push = 0, hit = 0 }
end
local function near(a: number, b: number): number -- поворот от a к b кратчайшим путём
	return (b - a + pi) % (2 * pi) - pi
end
Lake.near = near
local ACC, EDGE, STOP = 27, 62, 44
-- yaw как у CFrame.Angles: 0 смотрит в -z. ix, iz: куда просит игрок, длина до 1. free: ноги не держат (падение, полёт).
function Lake.slide(s: Skate, ix: number, iz: number, dt: number, free: boolean?)
	local speed = sqrt(s.vx * s.vx + s.vz * s.vz)
	local ask = min(1, sqrt(ix * ix + iz * iz))
	s.hit = 0
	local was = s.yaw
	if free then
		local k = max(0, 1 - (2.4 + 0.55 * speed) * dt / max(speed, 0.01))
		s.vx, s.vz, s.push, s.slip, s.brake = s.vx * k, s.vz * k, 0, 0, false
	else
		local go = if speed > 0.1 then math.atan2(-s.vx, -s.vz) else s.yaw
		local want = if ask > 0.1 then math.atan2(-ix, -iz) else go
		local against = abs(near(go, want))
		-- Просят назад на ходу: встаёт боком и режет лёд, потом поворачивает.
		s.brake = ask > 0.1 and (against > 2 and speed > 9 or s.brake and against > 1.7 and speed > 4)
		if s.brake then
			local side = if near(go, s.yaw) >= 0 then 1 else -1
			s.yaw += clamp(near(s.yaw, go + side * pi / 2), -11 * dt, 11 * dt)
			local k = max(0, 1 - STOP * dt / speed)
			s.vx, s.vz, s.push = s.vx * k, s.vz * k, 0
		else
			if ask > 0.1 or speed > 2 then
				local rate = (if ask > 0.1 then 8.5 - 4.2 * min(1, speed / 32) else 2.5) * dt
				s.yaw += clamp(near(s.yaw, want), -rate, rate)
			end
			-- Толчок: сила идёт волной, по одной на ногу.
			if ask > 0.1 then
				s.beat += dt * (1.05 + 0.75 * max(0, 1 - speed / 24))
				local wave = sin(pi * (s.beat % 1)) ^ 2
				local dx, dz = -sin(s.yaw), -cos(s.yaw)
				local along = s.vx * dx + s.vz * dz
				local a = ACC * ask * (0.45 + 1.1 * wave) * max(0, 1 - along / Lake.TOP)
				s.vx += dx * a * dt
				s.vz += dz * a * dt
				s.push = wave
			else
				s.push = 0
				local k = max(0, 1 - (1.4 + 0.2 * speed) * dt / max(speed, 0.01))
				s.vx, s.vz = s.vx * k, s.vz * k
			end
			-- Лезвие заворачивает скорость туда, куда смотрит тело.
			speed = sqrt(s.vx * s.vx + s.vz * s.vz)
			if speed > 0.5 then
				go = math.atan2(-s.vx, -s.vz)
				local off = near(go, s.yaw)
				local bend = clamp(off, -EDGE / speed * dt, EDGE / speed * dt)
				local lost = max(0, 1 - max(0, abs(off) - 0.35) * 0.9 * dt)
				speed *= lost
				go += bend
				s.vx, s.vz = -sin(go) * speed, -cos(go) * speed
				s.slip = near(go, s.yaw)
			else
				s.slip = 0
			end
		end
	end
	s.turn += (near(was, s.yaw) / max(dt, 1e-3) - s.turn) * (1 - exp(-dt * 9))
	s.x += s.vx * dt
	s.z += s.vz * dt
	-- Сугроб по краю и чурбаки у лунки отбрасывают.
	local a, r = math.atan2(s.z, s.x), sqrt(s.x * s.x + s.z * s.z)
	local wall = Lake.edge(a) - 1.7
	if r > wall and not Lake.open(a) and r < wall + 5 then
		local nx, nz = cos(a), sin(a)
		local out = s.vx * nx + s.vz * nz
		s.x, s.z = nx * wall, nz * wall
		if out > 0 then
			s.vx -= nx * out * 1.35
			s.vz -= nz * out * 1.35
			s.hit = out
		end
	end
	local hx, hz = s.x - Lake.HOLE.x, s.z - Lake.HOLE.z
	local far = sqrt(hx * hx + hz * hz)
	local room = Lake.HOLE.room
	if far < room and far > 0.01 then
		local nx, nz = hx / far, hz / far
		local in_ = -(s.vx * nx + s.vz * nz)
		far = min(room, far + max(12 * dt, if far > room - 1 then 1 else 0)) -- встал с чурбака: выезжает, а не выскакивает
		s.x, s.z = Lake.HOLE.x + nx * far, Lake.HOLE.z + nz * far
		if in_ > 0 then
			s.vx += nx * in_ * 1.35
			s.vz += nz * in_ * 1.35
			s.hit = max(s.hit, in_)
		end
	end
end

---------------------------------------------------------------------------
-- За руки. Все стоят лицом к середине, скорость спадает к спокойной, каждый толчок её поднимает.
---------------------------------------------------------------------------
Lake.CALM, Lake.FAST, Lake.PUSH = 2.6, 11, 1.5
local FADE = 0.28
export type Ring = { id: number, n: number, x: number, z: number, phi: number, w: number, at: number }
function Lake.spin(r: Ring, now: number): (number, number) -- угол и скорость
	local t = max(0, now - r.at)
	local k = exp(-FADE * t)
	return r.phi + Lake.CALM * t + (r.w - Lake.CALM) * (1 - k) / FADE, Lake.CALM + (r.w - Lake.CALM) * k
end
Lake.WIDE = { 0, 2, 3.1, 3.75 } -- плечи от середины, когда держатся вдвоём, втроём, вчетвером
local OUT = { 0, 0.25, 0.5, 0.62 }
-- Куда улетает тот, кто отпустил: вперёд по кругу и наружу.
function Lake.fling(r: Ring, k: number, now: number): (Vector3, Vector3)
	local phi, w = Lake.spin(r, now)
	local a = phi + 2 * pi * (k - 1) / r.n
	local far = Lake.WIDE[r.n]
	local v = clamp(w * far * 2.1, 15, 46)
	-- Вчетвером по касательной тесно: отлетают ещё и наружу, иначе ноги задевают соседа.
	local out = OUT[r.n]
	local side = sqrt(1 - out * out)
	return Vector3.new(r.x + cos(a) * far, 0, r.z + sin(a) * far), Vector3.new(cos(a) * out - sin(a) * side, 0, sin(a) * out + cos(a) * side) * v
end
function Lake.write(r: Ring, k: number): string
	return string.format("ring:%d:%d:%d:%.2f:%.2f:%.4f:%.3f:%.3f", r.id, r.n, k, r.x, r.z, r.phi % (2 * pi), r.w, r.at)
end

---------------------------------------------------------------------------
-- Чем занят на льду: одна строка у игрока, её видят все. Хоровод сверху, остальное "вид:когда:число:число".
---------------------------------------------------------------------------
-- Сколько длится. fall: 1 на спину, 2 пингвином на животе, 3 пингвином нос к носу с рыбиной.
Lake.FALL = { 3.1, 3.3, 5.6 }
Lake.SPIN = 3.4
export type Mark = { kind: string, at: number, a: number, b: number, ring: Ring?, k: number }
function Lake.read(text: string?): Mark?
	if not text then
		return nil
	end
	local n: { number } = {}
	for w in string.gmatch(text, ":([%-%d%.]+)") do
		table.insert(n, tonumber(w) or 0)
	end
	local kind = string.match(text, "^%a+") or ""
	if kind == "ring" then
		if #n < 8 then
			return nil
		end
		return { kind = kind, at = n[8], a = 0, b = 0, k = n[3], ring = { id = n[1], n = n[2], x = n[4], z = n[5], phi = n[6], w = n[7], at = n[8] } }
	end
	return { kind = kind, at = n[1] or 0, a = n[2] or 0, b = n[3] or 0, k = 0 }
end

---------------------------------------------------------------------------
-- Рыбалка: сел, закинул, ждёт клёва, тянет. Что вытащит, решает сервер.
---------------------------------------------------------------------------
Lake.CAST, Lake.PULL = 3.1, 1.5 -- до поклёвки не меньше CAST + wait; столько тянет
Lake.CATCH = { 6.2, 7.4, 9.6 } -- развязка: рыбёшка, валенок, рыбина
function Lake.fishing(kind: number, wait: number): number
	return Lake.CAST + wait + Lake.PULL + (Lake.CATCH[kind] or 6)
end
-- Место у лунки: чурбак и куда лицом. y = верх льда.
function Lake.seat(i: number): CFrame
	local h = Lake.HOLE
	local a = if i == 1 then 0.35 else 0.35 + pi
	local x, z = h.x + 7.4 * cos(a), h.z + 7.4 * sin(a)
	return CFrame.lookAt(Lake.AT + Vector3.new(x, Lake.ICE, z), Lake.AT + Vector3.new(h.x, Lake.ICE, h.z))
end

---------------------------------------------------------------------------
-- Рыбина подо льдом: ходит кругами по одним часам у всех.
---------------------------------------------------------------------------
function Lake.fish(t: number): Vector3
	local a, b = t * 0.21, t * 0.137
	local r = 27 + 9 * sin(b * 2 + 1)
	return Vector3.new(cos(a + 0.6 * sin(b)) * r + 5, 0, sin(a + 0.6 * sin(b)) * r - 4)
end

return Lake
