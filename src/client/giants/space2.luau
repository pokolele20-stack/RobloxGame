--!strict
-- Звёздный кит, второй удар. Влетает сбоку впереди упряжки, делает мёртвую петлю и ложится у дороги калачиком,
-- а стебель хвоста с размаху падает поперёк всей ширины. Вдох, и он выдувает перед хвостом пузырь невесомости:
-- кто въехал в пузырь, того он переносит через хвост, остальные прыгают сами. Лежит он мордой к дороге и провожает сани огромным глазом.
-- Тело идёт цепочкой: у каждой кости свой поворот, хвост повторяет петлю с опозданием, на дороге стебель вытягивается.
-- Всё написано для правой стороны: вбок от дороги плюс, x зеркалится в самом конце.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strike = require(Shared:WaitForChild("Strike"))
local Alive = require(script.Parent.Parent.Alive)
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Make = require(script.Parent.Parent.Make)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local TrackView = require(script.Parent.Parent.TrackView)
local one = (require(script.Parent:WaitForChild("space")) :: any) :: Giants.Look
local kin = one.kin

type G = Giants.Giant
type Pose = Giants.Pose
local add, puff, over, step, bar = Giants.add, Giants.puff, Giants.over, Giants.step, Giants.bar
local V3, CF = Vector3.new, CFrame.new
local RAD = math.pi / 180

local LOOP, OUT = -3.05, -1.5 -- петля: вошёл, вышел
local FALL, SLAM = -1.18, -0.9 -- хвост пошёл вниз и лёг
local BLOW, FULL = -0.62, -0.34 -- пузырь надувается и готов
local AT = 0.34 -- преграда дальше общего места на столько секунд
local REST = V3(70, 18, 22) -- где лежит середина тела: вбок, вверх, вперёд от преграды
local HIGH = 64 -- на какой высоте проплывает над упряжкой, как в первой атаке

local SAFE, STAR, LILAC, WHITE = Color3.fromHex("16D9C4"), Color3.fromHex("FFE066"), Color3.fromHex("E9B8FF"), Color3.new(1, 1, 1)

-- ---------- лицо и плавники: тело ведёт frame ----------
local LIE: Pose = {
	Head = { -6, 0, 8 }, LidL = { -8 }, Gaze = { 1 }, Pouch = { 0 }, FinL1 = { 0, 62, 5 }, FinL2 = { 0, 20, -2 }, FinL3 = { 0, 14, -6 }, FlukeL1 = { 4 }, FlukeL2 = { 8 },
}
local poses: { [string]: Pose } = {
	swim = one.poses.swim,
	-- Петля: ласты вразлёт, жмурится от удовольствия.
	loop = { Head = { 12 }, LidL = { -70 }, Gaze = { 0 }, FinL1 = { 0, 26, 12 }, FinL2 = { 0, 14, 10 }, FinL3 = { 0, 12, 10 }, FlukeL1 = { 12 }, FlukeL2 = { 10 } },
	-- Хвост завис над дорогой: глаза круглые, плавники вскинуты.
	hang = over(LIE, { Head = { 6, 0, 10 }, LidL = { 12 }, BrowL = { 0, 0, -12, 0, 0, 0.4 }, Jaw = { -10 }, FinL1 = { 0, 14, -28 }, FinL2 = { 0, 8, -14 }, FinL3 = { 0, 6, -10 }, FlukeL1 = { -26 }, FlukeL2 = { -16 } }),
	slam = over(LIE, { Head = { -16, 0, 4 }, LidL = { -74 }, BrowL = { 0, 0, 14, 0, 0, -0.1 }, FinL1 = { 0, 50, -8 }, FlukeL1 = { 34 }, FlukeL2 = { 22 } }),
	-- Вдох: горло мешком, щёки, брови вверх.
	inhale = over(LIE, { Head = { 14, 0, 12 }, LidL = { 6 }, BrowL = { 0, 0, -10, 0, 0, 0.35 }, Jaw = { -14 }, Pouch = { 0, 0, 0, 0, -1.3, -0.6 }, BellyC = { 0, 0, 0, 0, -0.45, 0 }, FinL1 = { 0, 40, -14 }, FinL2 = { 0, 16, -10 } }),
	-- Дует: горло пустеет, губы трубочкой, глаза прищурены.
	blow = over(LIE, { Head = { -12, 0, 6 }, LidL = { -34 }, BrowL = { 0, 0, 10, 0, 0, 0 }, Jaw = { -7 }, Pouch = { 0, 0, 0, 0, 0.25, 0.1 }, FinL1 = { 0, 54, 4 } }),
	-- Смотрит на сани: глаз нараспашку, рот буквой «о».
	wow = over(LIE, { Head = { -2, 0, 14 }, LidL = { 16 }, BrowL = { 0, 0, -16, 0, 0, 0.5 }, Jaw = { -12 }, FinL1 = { 0, 48, -6 }, FinL2 = { 0, 16, -8 } }),
	-- Перелетели: насупился, щёки надул.
	sulk = over(LIE, { Head = { -14, 0, -4 }, LidL = { -36 }, BrowL = { 0, 0, 20, 0, 0, -0.2 }, Pouch = { 0, 0, 0, 0, -0.9, -0.5 }, FinL1 = { 0, 34, -10 }, Gaze = { 1 } }),
	-- Пыхтит на ходу, потом рыбкой вниз.
	huff = { Head = { 16 }, LidL = { -40 }, BrowL = { 0, 0, 20, 0, 0, -0.2 }, Pouch = { 0, 0, 0, 0, -1.2, -0.6 }, Gaze = { 0 }, FinL1 = { 0, -10, 20 }, FinL2 = { 0, -4, 14 }, FinL3 = { 0, -4, 8 }, FlukeL1 = { -10 } },
	dive = { Head = { -14 }, LidL = { -50 }, BrowL = { 0, 0, 16, 0, 0, -0.1 }, Gaze = { 0 }, FinL1 = { 0, 52, -10 }, FinL2 = { 0, 20, -8 }, FinL3 = { 0, 14, -6 }, FlukeL1 = { -18 }, FlukeL2 = { -14 } },
	-- Попал: рот до ушей, плавники над спиной.
	joy = { Head = { 12, 0, 8 }, LidL = { -60 }, BrowL = { 0, 0, -14, 0, 0, 0.4 }, Jaw = { -24 }, Gaze = { 0.4 }, FinL1 = { 0, 6, -54 }, FinL2 = { 0, 0, -16 }, FinL3 = { 0, 0, -12 }, FlukeL1 = { -12 }, FlukeL2 = { -10 } },
	roll = { Head = { 4 }, LidL = { -74 }, Jaw = { -20 }, Gaze = { 0 }, FinL1 = { 0, -4, 0 }, FinL2 = { 0, -4, 0 }, FinL3 = { 0, -4, 0 }, FlukeL1 = { 6 } },
}

-- ---------- тело цепочкой ----------
-- Кости хвоста: длина звена до предыдущей в единицах лепки, насколько отстаёт от тела в секундах.
local TAIL = { { "Tail1", 2.0, 0.05 }, { "Tail2", 2.6, 0.12 }, { "Tail3", 2.6, 0.19 }, { "Tail4", 2.4, 0.26 }, { "Fluke", 2.2, 0.32 } }
-- Звено в покое: от тела к лопасти, x в сторону от дороги, y вверх, z вперёд. Стебель утоплен в дорогу: над ней не выше 7.
local LINK = { V3(-3, -4, -10), V3(-20, -12, -9), V3(-24, -7.9, -3), V3(-29, 6, 0), V3(-29, 1.8, 0) }
-- Поворот по направлению «куда смотрит кость» и верху.
local function aim(side: number, way: Vector3, up: Vector3): CFrame
	return CFrame.lookAt(Vector3.zero, V3(side * way.X, way.Y, -way.Z), V3(side * up.X, up.Y, -up.Z)).Rotation
end
-- Плавная кривая по точкам { секунда, значение }.
local function glide(u: number, list: { { number } }): number
	local n = #list
	if u <= list[1][1] then
		return list[1][2]
	elseif u >= list[n][1] then
		return list[n][2]
	end
	for i = 1, n - 1 do
		local a, b = list[i], list[i + 1]
		if u < b[1] then
			local long = b[1] - a[1]
			local before, after = list[i - 1], list[i + 2]
			local m1 = if before then (b[2] - before[2]) / (b[1] - before[1]) * long else 0
			local m2 = if after then (after[2] - a[2]) / (after[1] - a[1]) * long else 0
			local q = (u - a[1]) / long
			local q2, q3 = q * q, q * q * q
			return (2 * q3 - 3 * q2 + 1) * a[2] + (q3 - 2 * q2 + q) * m1 + (3 * q2 - 2 * q3) * b[2] + (q3 - q2) * m2
		end
	end
	return list[n][2]
end
-- Уход: вбок, вверх, на сколько впереди саней, крен.
local WAY: { [string]: { { { number } } } } = {
	miss = { { { 0, 70 }, { 0.5, 48 }, { 0.95, 14 }, { 1.3, 0 }, { 2, 0 } }, { { 0, 19 }, { 0.35, 40 }, { 0.8, 62 }, { 1.15, 58 }, { 1.5, 6 }, { 1.85, -90 }, { 2.4, -260 } }, { { 0, 60 }, { 0.6, 130 }, { 1.2, 190 }, { 1.85, 230 } }, { { 0, 0 }, { 0.6, -16 }, { 1.1, 0 } } },
	hit = { { { 0, 70 }, { 0.5, 46 }, { 1, 24 }, { 1.7, 26 }, { 2.6, 90 } }, { { 0, 19 }, { 0.4, 34 }, { 0.9, 44 }, { 1.7, 50 }, { 2.6, 130 } }, { { 0, 60 }, { 0.6, 120 }, { 1.2, 150 }, { 1.7, 160 }, { 2.6, 260 } }, { { 0, 0 }, { 0.75, -20 }, { 1.4, 360 }, { 2, 360 } } },
	pass = { { { 0, 70 }, { 1, 70 }, { 3, 90 } }, { { 0, 40 }, { 1, 60 }, { 3, 150 } }, { { 0, 200 }, { 1, 260 }, { 3, 500 } }, { { 0, 0 }, { 1, 0 } } },
}
local function bank(track: string, u: number, side: number): CFrame
	local w = WAY[track]
	local a, b = math.max(0, u - 0.03), math.max(0, u - 0.03) + 0.06
	local rise, slip = (glide(b, w[2]) - glide(a, w[2])) / 0.06, (glide(b, w[1]) - glide(a, w[1])) / 0.06
	return CFrame.Angles(0, -math.atan2(side * slip, 200), 0) * CFrame.Angles(math.atan2(rise, 150), 0, 0) * CFrame.Angles(0, 0, side * glide(u, w[4]) * RAD)
end
-- Угол петли: заходит с ходу, выходит плавно. hold: хвост дошёл до отвеса и завис.
local function turned(t: number, hold: number): number
	local u = math.clamp((t - LOOP) / (OUT - LOOP), 0, 1)
	return math.min(360 * u * (0.7 + u * (1.6 - 1.3 * u)), hold)
end

local HIDE = CF(0, -500, 0)
local function clear(g: G)
	kin.room(g)
	local at = g.spot.d + g.look.d - REST.Z
	TrackView.clearing(at - 40, at + 40, -g.side * 50, 26) -- сюда ляжет лопасть
end

-- ---------- пузырь ----------
local STARS, STONES, BREATH = 7, 7, 5
local GLASS = { { 1, 0.56, SAFE }, { 0.88, 0.76, Color3.fromHex("C8FFF6") } }
local function round(size: Vector3, color: Color3, folder: Instance, clear: number, neon: boolean?): Part
	local p = Make.part(size, HIDE, color, folder, if neon then Enum.Material.Neon else nil)
	Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
	p.Transparency, p.CastShadow = clear, false
	return p
end
-- Место внутри шара радиусом 1, своё у каждого номера.
local function inside(n: number): Vector3
	local a, r = n * 2.4, 0.3 + 0.45 * ((n * 0.618) % 1)
	return V3(math.cos(a) * r, -0.5 + 1.15 * ((n * 0.377) % 1), math.sin(a) * r)
end
local function build(g: G)
	local d: any = g.data
	d.glass, d.stars, d.stones, d.breath = {}, {}, {}, {}
	for i, k in GLASS do
		d.glass[i] = round(Vector3.one, k[3] :: any, g.folder, k[2] :: any)
	end
	d.shine = { round(V3(3, 5, 1.2), WHITE, g.folder, 0.25, true), round(V3(1.4, 2, 1), WHITE, g.folder, 0.25, true) }
	for i = 1, STARS do -- искра: две тонкие перекладины крестом
		d.stars[i] = { Make.part(Vector3.one, HIDE, if i % 3 == 0 then WHITE else STAR, g.folder, Enum.Material.Neon), Make.part(Vector3.one, HIDE, if i % 3 == 0 then WHITE else STAR, g.folder, Enum.Material.Neon) }
	end
	for i = 1, STONES do
		d.stones[i] = Make.part(V3(1.5 + i % 3 * 0.5, 1.2 + i % 2 * 0.5, 1.6), HIDE, Color3.fromHex(if i % 2 == 0 then "8C6BE0" else "B9A6FF"), g.folder)
	end
	for i = 1, BREATH do
		d.breath[i] = round(Vector3.one, Color3.fromHex("8FF5E6"), g.folder, 0.3)
	end
end
local function bubble(g: G, dt: number)
	local d: any = g.data
	local t, s, live, clock = g.t, g.s, g.live, d.clock :: number
	local lift = live and live.blows[1]
	if lift then
		d.pad = { (lift.a + lift.b) / 2, lift.x, math.max((lift.b - lift.a) / 2, 8) }
	end
	local pad = d.pad
	if not pad then
		return
	end
	-- Выдох: комочки летят изо рта и слипаются в пузырь.
	local mouth = g.rig:node("Head") * V3(0, -1.2 * g.rig.scale, -5.6 * g.rig.scale)
	local middle = Path.frame(pad[1], pad[2], 5).Position
	for i, p in d.breath do
		local u = (t - BLOW + 0.1 - i * 0.035) / 0.26
		if u > 0 and u < 1 and g.track == "main" then
			local k = 2 + 4 * u
			p.Size, p.CFrame = V3(k, k, k * 1.3), CFrame.lookAt(mouth:Lerp(middle, u) + V3(0, 26 * u * (1 - u), 0), middle)
		else
			p.CFrame = HIDE
		end
	end
	if live and live.lifted and not d.ride then
		d.ride = 0
	end
	local ride = d.ride
	if ride then
		ride += dt
		d.ride = ride
	end
	-- Лопается под севшими санями, пустой вместе с хвостом.
	if not d.pop and t > FULL and (if ride then ride > 0.25 and (not s.air or s.vy < 0 and s.y < 3) else g.track ~= "main" or s.d > pad[1] + 90) then
		d.pop = 0
		puff(g, "pop", if ride then CF(g.sled) else CF(middle), 0.16)
		Sound.play("near", 1.7, 0.8)
	end
	if d.pop then
		d.pop += dt
	end
	local gone = if d.pop then d.pop / 0.13 else 0
	local grow = math.clamp((t - BLOW) / (FULL - BLOW), 0, 1)
	grow = if grow < 1 then math.max(0, 1 + 2.7 * (grow - 1) ^ 3 + 1.7 * (grow - 1) ^ 2) else 1
	local wave = math.sin(clock * 8) * 0.03 + math.exp(-math.max(0, t - FULL) * 6) * math.sin((t - FULL) * 26) * 0.1 * (if t > FULL then 1 else 0)
	local size = V3(17.5 * (1 - wave), 26 * (1 + wave), pad[3] * 2 * (1 - wave)) * grow
	local at = Path.frame(pad[1], pad[2], 1)
	if ride then
		-- Подхватил сани: оторвался от дороги целым шаром и летит вместе с ними.
		local w = step(ride, 0, 0.16)
		local shake = math.exp(-ride * 4.5) * math.sin(ride * 24) * 0.16
		size = size:Lerp(V3(17 * (1 - shake), 18 * (1 + shake), 23 * (1 - shake)), w)
		at = at:Lerp(Path.frame(s.d + 1, s.x, s.y + 4.5), w)
	end
	size *= 1 + 0.35 * math.min(gone, 1)
	local shown = grow > 0.02 and gone < 1 and g.track ~= "pass"
	for i, p in d.glass do
		p.CFrame = if shown then at else HIDE
		if shown then
			p.Size, p.Transparency = size * (GLASS[i][1] :: any), 1 - (1 - (GLASS[i][2] :: any)) * (1 - gone)
		end
	end
	local half = size / 2
	local function place(q: Vector3): CFrame
		return at * CF(q.X * half.X, q.Y * half.Y, q.Z * half.Z)
	end
	-- Блики: пузырь выпуклый и мокрый.
	d.shine[1].CFrame = if shown then place(V3(-0.5, 0.62, 0.52)) * CFrame.Angles(-0.6, 0.6, 0.5) else HIDE
	d.shine[2].CFrame = if shown then place(V3(-0.62, 0.34, 0.6)) * CFrame.Angles(-0.4, 0.7, 0.4) else HIDE
	for i, pair in d.stars do
		local q = CFrame.Angles(0, clock * 0.5, 0) * inside(i)
		local k = (1.5 + 0.9 * math.sin(clock * 5 + i * 2.1)) * grow
		local spot = place(V3(q.X, math.abs(q.Y) * (if ride then 1 else 0.9) - (if ride then 0.3 else -0.1), q.Z)) * CFrame.Angles(0, 0, clock * 0.8 + i)
		pair[1].CFrame, pair[2].CFrame = if shown then spot else HIDE, if shown then spot else HIDE
		pair[1].Size, pair[2].Size = V3(k * 1.5, k * 0.36, 0.4), V3(k * 0.36, k * 1.5, 0.4)
	end
	-- Камушки: всплывают с дороги, у макушки замирают и тают в начало.
	for i, p in d.stones do
		local u = (clock * 0.3 + i * 0.618) % 1
		local low = if ride then -0.75 else 0.02
		local y = low + (0.82 - low) * u
		local r = math.sqrt(1 - y * y) * 0.66
		p.CFrame = if shown and grow > 0.5 then place(V3(math.cos(i * 2.4) * r, y, math.sin(i * 2.4) * r)) * CFrame.Angles(clock + i, clock * 0.7 + i, 0) else HIDE
		p.Transparency = 1 - math.clamp(u * 8, 0, 1) * math.clamp((1 - u) * 8, 0, 1)
	end
end

-- Дорога звенит: от стебля в обе стороны бежит рябь, на ней подпрыгивают звёздочки.
local function ring(at: number, u: number, power: number)
	if u <= 0 or u > 0.8 then
		return
	end
	local fade = (1 - u / 0.8) * power
	for k = 0, 1 do
		local far = 12 + (u - k * 0.09) * 210
		if far > 12 then
			for side = -1, 1, 2 do
				for i = -2, 2 do -- дужка: середина бежит впереди краёв
					local d = at + side * (far - 1.6 * i * i)
					bar(V3(11.6, 0.3, 2.4 - k), Path.frame(d, i * 11, 0.34) * CFrame.Angles(0, side * i * 0.26, 0), if k == 0 then LILAC else STAR, 1 - fade * 0.85)
				end
				if k == 1 then
					for i = -2, 2 do
						local hop = math.abs(math.sin(u * 17 + i * 0.9)) * 6 * fade
						bar(V3(1.5, 1.5, 1.5), Path.frame(at + side * (far + 7 - 1.6 * i * i), i * 11, 1 + hop) * CFrame.Angles(u * 9, 0.8, u * 7), if i % 2 == 0 then STAR else WHITE, 1 - fade)
					end
				end
			end
		end
	end
end

local look: Giants.Look = {
	id = "giant_whale", height = one.height, x = REST.X, d = REST.Z + 5, yaw = 0, reach = 0, ahead = { AT, 0, 1e4 },
	far = one.far, wake = one.wake, side = one.side,
	turn = function(g: G): number
		if g.hit then
			return 0
		end
		-- Хвост поднимается, когда сани его уже миновали, а камера ещё далеко позади. На большой скорости: когда и она прошла.
		local v = g.ride.v
		local sled, eye = AT + 22 / v, AT + 70 / v
		return if eye - sled > 0.4 then sled else eye + 0.03
	end,
	poses = poses,
	main = {
		{ at = -4.9, pose = "swim" }, { at = -3.2, pose = "swim" }, { at = -2.75, pose = "loop" }, { at = -1.75, pose = "loop" }, { at = -1.4, pose = "hang", ease = "back" }, { at = FALL, pose = "hang" },
		{ at = SLAM, pose = "slam", ease = "fall" }, { at = -0.84, pose = "slam" }, { at = BLOW - 0.04, pose = "inhale", ease = "rise" }, { at = BLOW + 0.08, pose = "blow", ease = "fall" }, { at = FULL, pose = "blow" }, { at = FULL + 0.16, pose = "wow", ease = "back" }, { at = 0.6, pose = "wow" },
	},
	miss = { { at = 0.12, pose = "sulk", ease = "back" }, { at = 0.4, pose = "huff" }, { at = 1.05, pose = "huff" }, { at = 1.3, pose = "dive" }, { at = 3, pose = "dive" } },
	hit = { { at = 0.18, pose = "joy", ease = "back" }, { at = 0.7, pose = "joy" }, { at = 0.85, pose = "roll" }, { at = 1.35, pose = "roll" }, { at = 1.5, pose = "joy", ease = "back" }, { at = 2, pose = "joy" }, { at = 2.4, pose = "swim" } },
	pass = { { at = 0.4, pose = "swim" }, { at = 8, pose = "swim" } },
	soft = {
		FinL2 = { 11, 0.3, 0.02 }, FinR2 = { 11, 0.3, 0.02 }, FinL3 = { 9, 0.26, 0.03 }, FinR3 = { 9, 0.26, 0.03 }, Pouch = { 19, 0.24, 0.01 }, BellyC = { 13, 0.2, 0.01 }, BrowL = { 22, 0.35 }, BrowR = { 22, 0.35 }, FlukeL2 = { 20, 0.3, 0.02 }, FlukeR2 = { 20, 0.3, 0.02 },
	},
	feet = {},
	gaze = { neck = "", head = "", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 0.5 }, -- голову поворачивает frame
	build = function(g: G)
		(one.build :: any)(g)
		Giants.cloud(g, "fount", V3(56, 2, 9), { tex = "star", colors = { "FFFFFF", "FFE066", "E9B8FF" }, size = 4.6, rate = 170, life = 1.1, speed = 16, up = 74, spin = 200, glow = 1 })
		Giants.cloud(g, "spout", V3(3, 2, 3), { tex = "star", colors = { "FFFFFF", "93F2E4", "FFE066" }, size = 4.2, rate = 150, life = 0.9, speed = 60, jet = 13, up = -70, spin = 160, glow = 1 })
		Giants.cloud(g, "pop", V3(14, 12, 18), { tex = "bubble", colors = { "C8FFF6", "FFFFFF" }, size = 2.8, rate = 160, life = 0.6, speed = 24, up = 10, glow = 1 })
		build(g)
	end,
	frame = function(g: G, dt: number)
		local d: any = g.data
		local k, side, s, o = g.rig.scale, g.side, g.s, g.now
		-- До предупреждения часы идут от расстояния: сани разогнались, и время скачет. Петля от этого дёргалась бы.
		local t = (d.time or g.t - dt) + dt
		t += (g.t - t) * 0.1
		d.time = t
		-- Ответ начинается с позы, а не с уже повёрнутой головы.
		if d.track and d.track ~= g.track then
			table.move(d.raw, 1, #o, 1, g.from)
			table.move(d.raw, 1, #o, 1, o)
			Sound.play("boost", 0.7, 0.8)
		end
		d.track, d.raw = g.track, table.move(o, 1, #o, 1, d.raw or {})
		local clock = (d.clock or 0) + dt
		d.clock = clock
		d.v = d.v or math.max(s.v, s.stats.cruise * 0.9)
		local main, u = g.track == "main", g.since
		-- Преграда: пока её нет в правилах, место по скорости саней.
		local live = g.live
		local want = if live then (live.blows[2].a + live.blows[2].b) / 2 else g.spot.d + g.look.d - REST.Z
		d.at = (d.at or want) + (want - (d.at or want)) * (1 - math.exp(-dt * 9))
		local log = d.at :: number
		-- ---------- где середина тела ----------
		local a = turned(t, 360)
		local x, nose = kin.aside(t)
		x += (REST.X - 9) * step(t, -3, -1.65)
		local bend = if a < 180 then 26 else (HIGH + 52 - REST.Y) / 2 -- вниз дуга длиннее: заходит сразу к дороге
		local y = (if a < 180 then HIGH else REST.Y) + bend * (1 - math.cos(a * RAD))
		y += 14 * step(t, -2.3, -1.95) * (1 - step(t, -1.8, -1.4)) -- на выходе из петли морда не чертит по земле
		local at = kin.along(g, t, d.v)
		at += (log + REST.Z - at) * step(t, -2.6, -1.35) + bend * math.sin(a * RAD)
		-- Удар подбрасывает тело, перед рывком оно проседает.
		local after = if g.track == "pass" then -1 else t - SLAM -- мимо: хвост не падал, дорога не звенит
		if after > 0 then
			y += 7 * math.exp(-after * 7) * math.sin(after * 17)
		end
		local leave, free = 0, 0
		if main or g.track == "pass" then
			d.last = { x, y, at }
		end
		if not main then
			local w, path = step(u, 0, if g.track == "pass" then 1.2 else 0.55), WAY[g.track]
			x += (glide(u, path[1]) - x) * w
			y = d.last[2] + (glide(u, path[2]) - d.last[2]) * step(u, 0, 0.3)
			at = d.last[3] + (g.ride.d + glide(u, path[3]) - d.last[3]) * w
			leave, free = u, step(u, 0, 0.35)
		end
		-- ---------- повороты костей ----------
		local swim = math.clamp(1 - step(t, -2.9, -2.2) + 0.45 * (1 - step(t, -1.9, -1.5)) + (if main then 0 else step(u, 0.3, 0.7)), 0, 1)
		local beat = clock * (if main then 5.2 else 9)
		local way = Path.frame(at).Rotation * CFrame.Angles(0, side * nose * RAD, 0) -- влетает сбоку
		local function flying(late: number): CFrame
			return CFrame.Angles(turned(t - late, if main and late > 0.1 then 284 else 360) * RAD, 0, 0)
		end
		local lie = step(t, -1.7, -1.3)
		local spine = -4 * math.sin(beat - 0.5) * swim
		local lean = 2 * math.sin(clock * 1.7) * lie
		local body = flying(0):Lerp(aim(side, -LINK[1], V3(-0.12, 1, 0)), lie) * CFrame.Angles(spine * RAD, 0, side * lean * RAD)
		local chest = flying(-0.06):Lerp(aim(side, V3(-0.7, 0.42, 0.6), V3(0.1, 1, 0)), lie) * CFrame.Angles((spine + 3 * math.sin(beat) * swim) * RAD, 0, side * lean * RAD)
		if free > 0 then
			body = body:Lerp(bank(g.track, leave, side) * CFrame.Angles(spine * RAD, 0, 0), free)
			chest = chest:Lerp(bank(g.track, leave + 0.06, side) * CFrame.Angles((spine + 3 * math.sin(beat) * swim) * RAD, 0, 0), free)
		end
		local center = Path.frame(at, side * x, y).Position
		body, chest = way * body, way * chest
		local bodyAt = CF(center) * body
		local chestAt = CF((bodyAt * CF(0, 0, -2.8 * k)).Position) * chest
		g.fixed.Body, g.fixed.Chest = bodyAt, chestAt
		-- Хвост: петля с опозданием, завис, упал, лежит, взлетел, снова плывёт.
		local spot, turnAt = center, bodyAt.Rotation
		local road = Path.frame(log).Rotation
		for n, link in TAIL do
			local name, long, late = link[1] :: string, link[2] :: number * k, link[3] :: number
			local rest = LINK[n]
			local down = if main then math.clamp((t - FALL - 0.02 * n) / (SLAM - FALL - 0.08 + 0.012 * n), 0, 1) ^ 2.4 else (if g.track == "pass" then 0 else 1)
			local up = if main or g.track == "pass" then 0 else step(leave, 0.03 * n - 0.03, 0.03 * n + 0.2)
			long += (rest.Magnitude - long) * down * (1 - up) * (if n == 1 then 0 else 1)
			spot = (CF(spot) * turnAt * CF(0, 0, long)).Position
			if n == #TAIL then
				break
			end
			spine += (5 + 3.5 * n) * math.sin(beat - 0.6 - n * 0.62) * swim
			local sway = if main then step(t, OUT - 0.1, OUT + 0.1) * (1 - down) else 0
			local r = flying(late):Lerp(aim(side, -LINK[n + 1], V3(0, 1, 0)), down)
			-- Перед броском стебель отклоняется назад, после удара по нему бежит дрожь.
			r = CFrame.Angles(0, 0, -side * (6 + 5 * n) * math.sin(math.clamp((t - OUT) / (FALL + 0.1 - OUT), 0, 1) * math.pi) * sway * RAD) * r
			if after > 0 and after < 0.8 then
				r = r * CFrame.Angles(-7 * math.exp(-after * 9) * math.sin(after * 34 - n * 1.1) * RAD, 0, 0)
			end
			if up > 0 then
				r = r:Lerp(aim(side, V3(-0.3 + 0.1 * n, -1, 0.15 * n), V3(1, 0, 0)), up)
			end
			local e = if g.track == "pass" then step(u, 0, 0.6) else step(leave, 0.2 + 0.05 * n, 0.6 + 0.07 * n)
			if not main and e > 0 then
				r = r:Lerp(bank(g.track, leave - late, side), e)
			end
			turnAt = (if down > 0 and up < 1 then road else way) * r * CFrame.Angles(spine * RAD, 0, 0)
			g.fixed[name] = CF(spot) * turnAt
		end
		if not main and g.track ~= "pass" and leave < 0.45 then -- стебель взлетает и сыплет звёздной пылью
			puff(g, "fount", g.fixed.Tail4 * CF(0, 0, -6) * CFrame.Angles(0, math.pi / 2, 0), 0.06)
		end
		-- Лопасть: корни там, где кончился стебель, взмах из позы. Лежит и нетерпеливо постукивает, как кошачий хвост.
		local tap = if main and t > -0.7 then 12 * math.max(0, math.sin(t * 15)) * step(t, -0.7, -0.5) else 0
		-- Лопасти подобраны к стеблю: иначе ближняя накроет вожака в дальнем ряду.
		local fold = 38 * (if main then step(t, -1.35, -1) else 1 - step(leave, 0.15, 0.5))
		for i, name in { "FlukeL1", "FlukeR1" } do
			local at0 = g.slot[name]
			g.fixed[name] = CF(spot) * turnAt * CF((if i == 1 then -0.35 else 0.35) * k, 0, 0)
				* CFrame.fromEulerAnglesYXZ((o[at0 + 1] - tap + 20 * math.sin(beat - 3.8) * swim) * RAD, (o[at0 + 2] + (if i == 1 then fold else -fold)) * RAD, o[at0 + 3] * RAD)
		end
		local i = g.slot.Root
		o[i + 1], o[i + 2], o[i + 3], o[i + 4], o[i + 5], o[i + 6] = 0, 0, 0, side * (x - g.look.x), y, at - g.at
		-- ---------- голова: глаз провожает сани ----------
		local h = g.slot.Head
		local p = chestAt:PointToObjectSpace(g.sled)
		local see = side * math.atan2(-p.X, -p.Z) / RAD
		local look = (step(t, -1.55, -1.15) - (if main then 0 else step(u, 0.15, 0.5)))
		local yaw = math.clamp((if see < -60 then see + 360 else see) - 40, 0, 88) * look
		d.yaw = (d.yaw or yaw) + (yaw - (d.yaw or yaw)) * (1 - math.exp(-dt * 12))
		o[h + 2] += side * d.yaw
		g.data.body = g.rig:node("Head")
		if main and t > -0.25 and t < 0.55 then
			g.blink = math.max(g.blink, 0.3) -- в главный миг не моргает
		end
		-- ---------- живое ----------
		if swim > 0 then
			for n = 1, 3 do
				local w = (10 + 5 * n) * math.sin(beat * 0.5 - n * 0.5) * swim * (if g.track == "hit" then 0 else 1)
				add(g, "FinL" .. n, 0, 0, w)
				add(g, "FinR" .. n, 0, 0, -w)
			end
		end
		local calm = lie * (if main then 1 else 0)
		add(g, "Pouch", 0, 0, 0, 0, -0.14 * math.sin(clock * 3.1) * calm)
		add(g, "BellyC", 0, 0, 0, 0, -0.14 * math.sin(clock * 3.1 - 0.7) * calm)
		add(g, "Head", 1.6 * math.sin(clock * 2.3) * calm, 0, 2 * math.sin(clock * 1.4) * calm)
		for n = 1, 3 do
			local w = 5 * math.sin(clock * 2.6 - n * 0.6) * calm
			add(g, "FinL" .. n, 0, 0, w)
			add(g, "FinR" .. n, 0, 0, -w)
		end
		if g.track == "hit" then
			-- Хлопает над спиной: плавники сходятся и расходятся.
			local on = step(u, 0.05, 0.2) * (1 - step(u, 0.65, 0.8)) + step(u, 1.45, 1.6) * (1 - step(u, 2, 2.3))
			local w = 26 * math.sin(u * 24) * on
			for n = 1, 3 do
				add(g, "FinL" .. n, 0, 0, w / n)
				add(g, "FinR" .. n, 0, 0, -w / n)
			end
			add(g, "Head", 4 * math.sin(u * 24) * on)
			add(g, "Jaw", 5 * math.sin(u * 24) * on)
			if u > 0.7 and u < 1.5 then
				puff(g, "trail", bodyAt, 0.1)
			end
		elseif g.track == "miss" then
			-- Фонтан с досады, потом рыбкой сквозь дорогу.
			if u > 0.42 and u < 1.05 then
				add(g, "Head", 0, 0, 5 * math.sin(u * 40))
				puff(g, "spout", CFrame.lookAt((chestAt * CF(0, 2.9 * k, -2 * k)).Position, (chestAt * CF(0, 9 * k, 1 * k)).Position), 0.06)
			end
			if y < 8 and not d.dived then
				d.dived = { at + 20, 0 }
				puff(g, "burst", Path.frame(at + 24, side * x, 2), 0.3)
				puff(g, "dust", Path.frame(at + 24, side * x, 2), 0.25)
				Sound.play("land", 0.6)
				Sound.play("nitro", 1.3, 0.5)
			end
		end
		if swim > 0.3 and main then
			puff(g, "trail", g.rig:node("Tail2"), 0.1)
		end
		-- Звёздный вал по обе стороны от стебля: вспух и рассыпался.
		for n, name in { "WaveL", "WaveR" } do
			local w = after / 0.36
			g.fixed[name] = if after > 0 and w < 1
				then Path.frame(log + (if n == 1 then 1 else -1) * (4 + 14 * (1 - (1 - w) ^ 2)), 0, -9 + 9 * math.sin(math.pi * math.min(1, w * 1.12) ^ 0.6)) * CFrame.Angles(0, math.pi / 2, 0)
				else CF(center + V3(0, -400, 0))
		end
		ring(log, after, 1)
		if d.dived then
			d.dived[2] += dt
			ring(d.dived[1], d.dived[2], 1)
		end
		bubble(g, dt)
	end,
	mark = function(g: G, live: Strike.Live)
		local lift, log = live.blows[1], live.blows[2]
		Giants.blow(g.zone, live, log)
		-- Стебель толще метки и накрывает её: красная кайма остаётся перед ним.
		local laid = math.clamp((live.t - Strike.WARN - SLAM) / 0.12, 0, 1) * math.clamp((AT + 0.1 - live.t + Strike.WARN) / 0.1, 0, 1)
		if laid > 0 then
			bar(V3(55, 0.3, 2.6), Path.frame(log.a - 6.5, 0, 0.34), (Giants.colors(g.zone)), 1 - laid * (0.8 + 0.2 * math.sin(live.t * 26)))
		end
		-- Пузырь: бирюзовый круг на дороге и стрелка вверх над ней. Гаснет, когда сани въехали.
		local wait = lift.at - live.t
		local on = math.clamp((Strike.WARN - wait) * 7, 0, 1) * math.clamp((lift.at + 0.25 - live.t) / 0.15, 0, 1) * (if live.lifted then 0 else 1)
		if on <= 0 then
			return
		end
		local clock = g.data.clock or 0
		local a, b = Strike.span(lift, live.t)
		local mid, beat = (a + b) / 2, math.sin(clock * 9)
		local r, thick = lift.r, 1.8 + 0.4 * beat
		local long = (b - a) / 2
		for i = 1, 14 do
			local q, e = (i - 1) / 7 * math.pi, i / 7 * math.pi
			local from, to = Path.frame(mid + math.sin(q) * long, lift.x + math.cos(q) * r, 0.36).Position, Path.frame(mid + math.sin(e) * long, lift.x + math.cos(e) * r, 0.36).Position
			bar(V3(thick, 0.3, (to - from).Magnitude + thick * 0.6), CFrame.lookAt((from + to) / 2, to), SAFE, 1 - on)
		end
		for i = -2, 2 do
			bar(V3((r - 2) * 2 * math.sqrt(1 - i * i / 7), 0.24, long * 0.36), Path.frame(mid + i * long * 0.36, lift.x, 0.3), SAFE, 1 - on * (0.42 + 0.15 * beat))
		end
		-- Чем быстрее сани, тем дальше место: стрелка крупнее. Над пузырём она выше его макушки.
		local big = math.clamp(live.v / 170, 1, 1.7)
		local h = 3 + 14 * step(live.t - Strike.WARN, BLOW, FULL) + 1.2 * beat
		for i = 0, 1 do
			for w = -1, 1, 2 do
				bar(V3(7.4 * big, 2.3 * big, 0.8), Path.frame(mid, lift.x + w * 2.4 * big, h + (4 + i * 5.2) * big) * CFrame.Angles(0, 0, -w * 0.75), if i == 0 then WHITE else SAFE, 1 - on)
			end
		end
		bar(V3(2.6 * big, 4.6 * big, 0.8), Path.frame(mid, lift.x, h + 1.6 * big), SAFE, 1 - on)
	end,
	cues = {
		{ at = -4.4, act = function()
			Sound.voice("giant_whale", "effort", nil, 0.5)
			Sound.play("boost", 0.4, 0.8)
		end },
		{ at = -2.9, act = function(g: G)
			clear(g)
			Sound.play("boost", 0.55, 0.9)
		end },
		{ at = -1.75, act = function(g: G)
			clear(g)
			Sound.play("near", 0.7, 0.7)
		end },
		{ at = FALL + 0.05, act = function()
			Sound.play("jump", 0.4, 1.6)
		end },
		{ at = SLAM, act = function(g: G)
			local log = g.data.at
			Sound.play("crash", 0.55, 1.2)
			Sound.play("land", 0.4, 1.6)
			Sound.play("nitro", 1.7, 0.5)
			puff(g, "burst", Path.frame(log, 0, 2), 0.25)
			puff(g, "dust", Path.frame(log, -g.side * 34, 2), 0.25)
			Giants.crush(g, -g.side * 46, 20, 30, log)
			Alive.push(log, 0, 130, 1.4)
			Fx.shake(4)
		end },
		{ at = BLOW - 0.2, act = function()
			Sound.voice("giant_whale", "breath", nil, 0.8)
		end },
		{ at = BLOW, act = function()
			Sound.play("boost", 1.5, 0.6)
		end },
		{ at = FULL, act = function(g: G)
			puff(g, "float", Path.frame(g.data.pad and g.data.pad[1] or g.data.at, g.data.pad and g.data.pad[2] or 0, 3), 0.5)
			Sound.play("near", 1.4, 0.6)
		end },
	},
}
return look
