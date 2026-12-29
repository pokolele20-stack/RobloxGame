--!strict
-- Магмовый бегемот, второй удар: струя. Сует морду в озеро, в три глотка набирает лавы за щёки, закидывает голову и бьёт толстой струёй через всю дорогу.
-- Струя: цепочка светящихся шаров на одной кривой, по ней бегут утолщения, блики и корка. Над дорогой её низ не ниже занавеса, под ней проезжают пригнувшись.
-- Потом он всплывает впереди саней. Увернулись: остатки струи иссякают, икает кольцом дыма, смотрит в озеро и чешет щёку. Попал: полощет горло и пускает фонтанчик.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Goo = require(script.Parent.Parent.Goo)
local Make = require(script.Parent.Parent.Make)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local Thread = require(script.Parent.Parent.Thread)
local one = require(script.Parent:WaitForChild("lava")) :: Giants.Look
local kin = one.kin

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local RAD, UP, AWAY = math.pi / 180, Vector3.yAxis, CFrame.new(0, -300, 0)
local YAW = 20
local GULPS = { -1.68, -1.46, -1.24 } -- глотки: каждый раздувает щёки ещё на треть
local BLAST, OVER, DRY = -0.46, -0.2, 1.12 -- струя вырвалась, легла за дорогой, кончилась
local PLACE = 84 -- где всплывает впереди саней
local HOT, DEEP, SKIN = Color3.fromHex("FFC048"), Color3.fromHex("FF6A0A"), Color3.fromHex("E8559B")

-- Root: { наклон, поворот, завал, вбок, вверх, вдоль } в studs.
local STAND: Giants.Pose = one.poses.stand
local poses: { [string]: Giants.Pose } = table.clone(one.poses)
-- Морда в лаве по ноздри, зад кверху, косится на сани.
poses.dip = over(STAND, {
	Root = { -13, 0, 0, 9, -11 }, Chest = { -6 }, Hip = { 5 }, Head = { -12 }, Jaw = { -30 }, Gaze = { 0 }, EyeL = { 6, 20 }, EyeR = { 6, 20 }, LidL = { -34 }, BrowL = { 0, 0, 14, 0, -0.12 }, EarL = { 0, 0, 26 }, LegFL1 = { 16, 0, -8 }, LegFL2 = { -18 },
})
-- Полная пасть: губы сжаты, глаза на лоб.
poses.full = over(STAND, {
	Root = { 3, 0, 0, 6, -8 }, Head = { 6 }, Jaw = { 5 }, Gaze = { 0.8 }, LidL = { 14 }, BrowL = { 0, 0, -14, 0, 0.26 }, CheekL = { 0, 0, 0, -0.5, 0.1 }, EarL = { 0, 0, -18 }, BellyC = { 0, 0, 0, 0, -0.3 }, FlankL = { 0, 0, 0, -0.5 }, NoseL = { 0, 0, 0, -0.1, 0.12 },
})
-- Закинул голову, пузо вперёд, дрожит.
poses.rear = over(STAND, {
	Root = { 15, -6, 0, 15, -5 }, Chest = { 11 }, Hip = { -4 }, Head = { 32 }, Jaw = { 5 }, Gaze = { 0 }, EyeL = { -14, 16 }, EyeR = { -14, 16 }, LidL = { 6 }, BrowL = { 0, 0, 10, 0, 0.1 }, CheekL = { 0, 0, 0, -0.55, 0.1 }, EarL = { 0, 0, 40 }, BellyC = { 0, 0, 0, 0, -0.45 }, FlankL = { 0, 0, 0, -0.75 },
	LegFL1 = { -14 }, LegFL2 = { 6 },
})
-- Бьёт: всем телом вперёд, пасть настежь, зажмурился, уши сдуло назад.
poses.blast = over(STAND, {
	Root = { -5, -10, 0, 0, -9 }, Chest = { -4 }, Head = { 14 }, Jaw = { -46 }, Gaze = { 0 }, EyeL = { 0, 18 }, EyeR = { 0, 18 }, LidL = { -92 }, LidR = { -72 }, BrowL = { 0, 0, 24, 0, -0.26 }, CheekL = { 0, 0, 0, -0.2, 0.1 }, EarL = { 0, 0, 64 }, BellyC = { 0, 0, 0, 0, 0.3 }, FlankL = { 0, 0, 0, 0.3 },
	LegFL1 = { 16, 0, -10 }, LegFL2 = { -18 }, LegBL1 = { -12, 0, -8 }, LegBL2 = { 12 },
})
poses.push = over(poses.blast, { Root = { -2, -10, 0, 7, -8 }, Head = { 12 } })
-- Кончилось: пасть открыта, а оттуда ничего.
poses.dry = over(STAND, { Root = { 0, 0, 0, 5, -8 }, Head = { 2, 0, 10 }, Jaw = { -30 }, Gaze = { 0.6 }, LidL = { 12 }, BrowL = { 0, 0, -16, 0, 0.22 }, EarL = { 0, 0, 46 } })
-- ---------- впереди ----------
poses.under = over(STAND, { Root = { 6, 0, 0, 0, -62 }, Head = { 30 }, Jaw = { -30 }, Gaze = { 0 }, LidL = { -114 }, EarL = { 0, 0, 40 } })
-- Всплыл мордой вверх, как кит.
poses.spout = over(STAND, { Root = { 20, 0, 0, 0, -17 }, Chest = { 12 }, Head = { 40 }, Jaw = { -34 }, Gaze = { 0 }, LidL = { -70 }, BrowL = { 0, 0, 14, 0, -0.1 }, EarL = { 0, 0, 44 }, BellyC = { 0, 0, 0, 0, 0.2 } })
poses.hic = over(STAND, { Root = { 6, 0, 0, 0, -1 }, Head = { 18 }, Jaw = { -20 }, Gaze = { 0.3 }, LidL = { 16 }, BrowL = { 0, 0, -18, 0, 0.3 }, EarL = { 0, 0, -30 }, CheekL = { 0, 0, 0, -0.3, 0.2 } })
-- Заглянул в озеро: куда делось?
poses.look = over(STAND, { Root = { -8, 8, 0, 0, -10 }, Chest = { -6 }, Head = { -20, 14, -8 }, Jaw = { -14 }, Gaze = { 0 }, EyeL = { -14 }, EyeR = { -14 }, LidL = { -20 }, BrowL = { 0, 0, -16, 0, 0.2 }, EarL = { 0, 0, 20 } })
-- Чешет щёку лапой, морда навалилась на неё, глаз с той стороны прикрыт.
poses.scratch = over(STAND, {
	Root = { 5, -8, 3, 0, -8 }, Chest = { 4, 0, 4 }, Head = { -2, -6, 13 }, Jaw = { -8 }, Gaze = { 0.4 }, LidL = { -78 }, LidR = { -24 }, BrowL = { 0, 0, 10, 0, -0.1 }, BrowR = { 0, 0, 18, 0, 0.26 }, EarL = { 0, 0, 40 }, EarR = { 0, 0, 14 }, CheekL = { 0, 0, 0, 0.1, 0.25 },
	LegFL1 = { 124, 0, -10, -0.9, 0.7, -0.8 }, LegFL2 = { 4 }, LegFR1 = { 0 }, LegFR2 = { 0 },
})
-- Полощет горло: голова назад, пасть приоткрыта, глаза зажмурены от удовольствия.
poses.gargle = over(STAND, { Root = { 8, 0, 0, 0, -7 }, Chest = { 5 }, Head = { 21 }, Jaw = { -24 }, Gaze = { 0 }, LidL = { -96 }, BrowL = { 0, 0, -12, 0, 0.24 }, CheekL = { 0, 0, 0, -0.3, 0.2 }, EarL = { 0, 0, 10 }, BellyC = { 0, 0, 0, 0, -0.3 } })
poses.purse = over(STAND, { Root = { 6, 0, 0, 0, -6 }, Chest = { 3 }, Head = { 15 }, Jaw = { -14 }, Gaze = { 0.5 }, LidL = { -40 }, BrowL = { 0, 0, -14, 0, 0.26 }, EarL = { 0, 0, -20 } })
poses.proud = over(STAND, { Root = { 5, 0, 0, 0, -7 }, Head = { 8, 0, 8 }, Jaw = { -16 }, Gaze = { 1 }, LidL = { -52 }, BrowL = { 0, 0, -12, 0, 0.24 }, CheekL = { 0, 0, 0, -0.12, 0.4 }, EarL = { 0, 0, -16 } })

-- Кость на своём месте по позе этого кадра: root ещё не посчитан, поэтому считаем сами.
local function head(g: G): CFrame
	local o, k = g.now, g.rig.scale
	local i = g.slot.Root
	local at = Path.frame(g.at + o[i + 6], (g.data.placeX or g.look.x) + o[i + 4], o[i + 5]) * CFrame.Angles(0, ((g.data.placeYaw or 90 + g.look.yaw) + o[i + 2]) * RAD, 0) * CFrame.Angles(o[i + 1] * RAD, 0, o[i + 3] * RAD)
	for _, name in { "Body", "Chest", "Head" } do
		i = g.slot[name]
		at *= g.rig.nodes[g.rig.index[name]].offset * CFrame.new(o[i + 4] * k, o[i + 5] * k, o[i + 6] * k) * CFrame.fromEulerAnglesYXZ(o[i + 1] * RAD, o[i + 2] * RAD, o[i + 3] * RAD)
	end
	return at
end

-- ---------- струя ----------
local BALLS, SHINES, CRUSTS = 40, 7, 6
local function ball(p: BasePart, at: Vector3, r: number)
	p.Size, p.CFrame = Vector3.one * 2 * math.max(r, 0.05), CFrame.new(at)
end
local function hide(list: { BasePart }, from: number)
	for i = from, #list do
		if list[i].CFrame.Y > -250 then
			list[i].CFrame = AWAY
		end
	end
end
-- Видна часть кривой от a до b (доли длины). thick: толщина на этой доле.
local function jet(g: G, points: { Vector3 }, a: number, b: number, thick: (number) -> number)
	local data, t = g.data, g.data.clock
	if b <= a then
		hide(data.balls, 1)
		hide(data.shines, 1)
		hide(data.crusts, 1)
		return
	end
	local c = Thread.curve(points, data.curve)
	data.curve = c
	-- Утолщения бегут от пасти к концу, поперёк струя ходит змейкой.
	local function radius(q: number): number
		local s = q * c.long
		local tip = math.clamp((b - q) * c.long / 5, 0, 1) * math.clamp((q - a) * c.long / 9 + (if a <= 0 then 1 else 0), 0, 1)
		return thick(q) * (1 + 0.13 * math.sin(s * 0.24 - t * 27) + 0.06 * math.sin(s * 0.53 - t * 41)) * (0.55 + 0.45 * math.sqrt(tip))
	end
	local function place(q: number): (Vector3, Vector3)
		local at, way = Thread.at(c, q * c.long)
		return at + UP * (0.3 * math.sin(q * c.long * 0.16 - t * 19) * math.min(1, q * 8)), way
	end
	for i, p in data.balls do
		local q = a + (b - a) * (i - 1) / (BALLS - 1)
		ball(p, (place(q)), radius(q))
		p.Color = DEEP:Lerp(HOT, 0.32 + 0.32 * math.sin(q * c.long * 0.24 - t * 27))
	end
	-- Блики и корка едут по струе: видно, как быстро она течёт.
	for i, p in data.shines do
		local q = ((i - 1) / SHINES + t * 2.1) % 1
		if q > a and q < b then
			local at, way = place(q)
			local r = radius(q)
			p.Size = Vector3.new(r * (2 + i % 3), r * 0.55, r * 0.55)
			p.CFrame = Thread.frame(at + UP * r * 0.78 + way:Cross(UP) * r * 0.25 * (i % 3 - 1), way, UP) * CFrame.Angles(0, math.pi / 2, 0)
		else
			p.CFrame = AWAY
		end
	end
	for i, p in data.crusts do
		local q = ((i - 0.4) / CRUSTS + t * 2.1) % 1
		if q > a + 0.03 and q < b then
			local at, way = place(q)
			local r = radius(q)
			local side = (i % 3 - 1) * 0.75
			p.Size = Vector3.new(0.85, 0.4, 1.2) * r
			p.CFrame = Thread.frame(at + UP * r * 0.62 + way:Cross(UP) * r * side, way, UP) * CFrame.Angles(0.3 * math.sin(t * 9 + i), i * 1.3, side * 0.7)
		else
			p.CFrame = AWAY
		end
	end
end

-- Щёки: шары за губами, сквозь кожу светит лава. full: насколько полны, tilt: в какой больше.
local function cheeks(g: G, at: CFrame, full: number, tilt: number)
	local k = g.rig.scale
	for i, side in { -1, 1 } do
		local f = math.max(0, full + tilt * side)
		local skin, core = g.data.skin[i], g.data.core[i]
		if f < 0.06 then
			skin.CFrame, core.CFrame = AWAY, AWAY
		else
			local r = (0.75 + 0.95 * f) * k
			local spot = (at * CFrame.new(Vector3.new(side * (2.15 + 0.75 * f), -0.75, -2.7) * k)).Position
			ball(skin, spot, r)
			ball(core, spot, r * 0.86)
			skin.Color = SKIN:Lerp(DEEP, 0.25 * f)
			core.Color = DEEP:Lerp(HOT, math.clamp(f - 0.4, 0, 1) * (0.6 + 0.4 * math.sin(g.data.clock * 23)))
		end
	end
end

-- Кольцо дыма: age секунд назад вылетело из пасти.
local function ring(g: G, from: CFrame, age: number)
	local list = g.data.ring
	if age < 0 or age > 1.3 then
		hide(list, 1)
		return
	end
	local out = 1 - (1 - age / 1.3) ^ 2.4
	for i, p in list do
		local a = i / #list * 2 * math.pi + age
		ball(p, (from * CFrame.new(math.cos(a) * (3 + 12 * out), math.sin(a) * (3 + 12 * out), -26 * out)).Position + UP * 10 * age, 1.9 + 2.2 * out + 0.4 * math.sin(i * 2 + age * 9))
		p.Transparency = 0.15 + 0.85 * step(age, 0.6, 1.3)
	end
end

-- Капли срываются с низа струи. Над дорогой гаснут, не долетев до проёма.
local function drips(g: G, points: Thread.Curve, on: boolean)
	for i, p in g.data.drips do
		local clock = g.data.clock * 2.6 + i * 0.37
		local u = clock % 1
		local at = Thread.at(points, (0.2 + 0.6 * ((i * 0.41 + math.floor(clock) * 0.23) % 1)) * points.long)
		local low = Path.frame(g.spot.d):PointToObjectSpace(at).Y - 2.6
		local fall = math.min(low - 0.9 - 7.6, 1.6)
		if on and fall > 0 then
			ball(p, at - UP * (2.6 + fall * u * u), 0.9 * (1 - u) ^ 0.5)
		else
			p.CFrame = AWAY
		end
	end
end

-- Низ струи над дорогой держит середина кривой: 11,6 минус толщина.
local function across(g: G, mouth: Vector3): { Vector3 }
	local road = Path.frame(g.spot.d + 5)
	local function at(x: number, y: number): Vector3
		return road * Vector3.new(x, y, 0)
	end
	return { mouth, at(33, 12.6), at(12, 12.2), at(-12, 11.7), at(-29, 10.9), at(-39, 6), at(-45, -3) }
end

local FALL = -45 -- вбок от середины дороги: куда льётся
local function pool(g: G, t: number)
	-- Лужа за дальним краем растёт, пока льётся, потом темнеет и оседает.
	local p = g.data.pool
	local size = 11 * (1 - math.exp(-5 * math.max(0, t - OVER))) * (1 - step(t, 1.5, 2.4))
	if size < 0.2 or g.data.moved then
		p.CFrame = AWAY
	else
		p.Size = Vector3.new(1.4, size * 2, size * 2)
		p.CFrame = Path.frame(g.spot.d + 5, FALL, -2.1) * CFrame.Angles(0, 0, math.pi / 2)
		p.Color = DEEP:Lerp(HOT, 0.3 + 0.2 * math.sin(t * 20)):Lerp(Color3.fromHex("5A2430"), step(t, DRY, 1.9))
	end
	for n, at in { { FALL, 3 }, { FALL + 5, 14 }, { FALL - 4, -5 } } do
		local x = t - OVER - (n - 1) * 0.12
		if x < 0 or g.data.moved then
			Goo.hide(g.data.goo[n])
		else
			Goo.land(g.data.goo[n], Path.frame(g.spot.d + at[2], at[1], -2.2) * CFrame.Angles(0, n * 2.1, 0), x, 7)
		end
	end
end

-- ---------- впереди саней ----------
local RISE = 0.3
local HIC = 1.5
local AFTER: { [string]: { { any } } } = {
	miss = {
		{ 0.22, function(g: G)
			puff(g, "steam", CFrame.new(g.home.Position), 0.3)
			Sound.play("ride", 0.7, 1.2)
			Fx.shake(1.2)
		end },
		{ 1.12, function()
			Sound.play("land", 1.5, 0.7)
		end },
		{ HIC, function(g: G)
			Sound.voice("giant_hippo", "pain", nil, 1.3)
			Sound.play("jump", 1.4, 0.8)
			puff(g, "bubble", CFrame.new(g.home.Position), 0.2)
		end },
		{ 2.3, function()
			Sound.play("ride", 1.6, 0.4)
		end },
	},
	hit = {
		{ 0.22, function(g: G)
			puff(g, "steam", CFrame.new(g.home.Position), 0.3)
			Sound.play("land", 0.5, 1.4)
			Fx.shake(1.2)
		end },
		{ 0.6, function()
			Sound.voice("giant_hippo", "win", nil, 0.7)
		end },
		{ 1.62, function()
			Sound.play("feed", 0.8, 1)
		end },
		{ 1.7, function()
			Sound.play("ride", 1, 0.9)
		end },
	},
}

local function ahead(g: G)
	local u, data, k = g.since, g.data, g.rig.scale
	local clock = data.clock
	if not data.moved then
		data.moved = true
		g.was, g.speed = Vector3.zero, Vector3.zero
		Giants.move(g, Giants.far(g, g.t + (if g.track == "hit" then 3.1 else 3.3) - 0.5 * step(g.pace, 95, 200)), PLACE, 90 + 52)
		Giants.crush(g, PLACE, 52, 60)
	end
	for _, goo in data.goo do
		Goo.hide(goo)
	end
	pool(g, 9)
	local list = AFTER[g.track]
	while list[data.next] and u >= list[data.next][1] do
		list[data.next][2](g)
		data.next += 1
	end
	if g.track == "miss" then
		-- Икнул: подскочил всем телом. Чешется: лапа дрожит, щека ходит за ней.
		local x = u - HIC
		if x > 0 and x < 0.5 then
			add(g, "Root", 0, 0, 0, 0, 9 * math.sin(math.clamp(x / 0.26, 0, 1) * math.pi))
		end
		local itch = step(u, 2.28, 2.4) * (1 - step(u, 3.3, 3.45))
		local a = math.sin(u * 31) * itch
		add(g, "LegFL1", 11 * a, 0, 4 * a)
		add(g, "LegFL2", 22 * a)
		add(g, "CheekL", 0, 0, 0, 0.12 * a, 0.22 * a)
		add(g, "Head", 0, 0, 2.5 * a)
		local at = head(g)
		-- Из озера бьёт остаток струи: слабеет, кашляет и гаснет.
		local power = step(u, 0.14, 0.3) * (1 - 0.8 * step(u, 0.55, 1.35)) * (1 - step(u, 1.3, 1.42))
		local cough = if u > 0.8 then 0.55 + 0.45 * math.abs(math.sin((u - 0.8) * 13)) else 1
		local high = 50 * power * cough
		local mouth = (at * CFrame.new(Vector3.new(0, -1, -4.6) * k)).Position
		if u < 0.45 then
			mouth = mouth:Lerp(Vector3.new(mouth.X, g.home.Y, mouth.Z), 1 - step(u, 0.3, 0.45))
		end
		local out = (g.home.LookVector * -0.4 - g.home.RightVector).Unit -- вбок от дороги: морду не заслоняет
		jet(g, { mouth, mouth + UP * high * 0.6 + out * 3, mouth + UP * high + out * 11, mouth + UP * high * 0.55 + out * 22, Vector3.new(mouth.X, g.home.Y, mouth.Z) + out * 29 }, 0, if high > 1 then step(u, 0.12, 0.5) else 0, function(q)
			return (0.9 + 2.3 * power) * (1 - 0.35 * q)
		end)
		if not data.smoke and x > 0.02 then
			data.smoke = at * CFrame.new(Vector3.new(0, -0.7, -5.6) * k)
		end
		ring(g, data.smoke or AWAY, if data.smoke then x else -1)
		cheeks(g, at, 0.5 * math.max(0, math.sin(math.clamp((x + 0.16) / 0.2, 0, 1) * math.pi)), 0)
	else
		-- Полощет: щёки раздуваются по очереди, в пасти пляшут пузыри.
		local wash = step(u, 0.5, 0.62) * (1 - step(u, 1.5, 1.6))
		local a = math.sin(u * 17)
		add(g, "Head", 3 * math.sin(u * 34) * wash, 0, 9 * a * wash)
		add(g, "Jaw", 6 * math.sin(u * 41) * wash)
		add(g, "BellyC", 0, 0, 0, 0, 0.2 * math.sin(u * 34) * wash)
		local at = head(g)
		local full = step(u, 0.2, 0.4) * (1 - step(u, 1.7, 2.2))
		cheeks(g, at, 0.72 * full, 0.3 * a * wash)
		local lips = (at * CFrame.new(Vector3.new(0, -0.7, -5.2) * k)).Position
		-- Фонтанчик: вверх, перегиб и обратно в озеро.
		local spit = step(u, 1.68, 1.8) * (1 - step(u, 2.35, 2.6))
		local out = (g.home.LookVector * -0.4 - g.home.RightVector).Unit -- вбок от дороги: морду не заслоняет
		if u > 1.66 then
			local high = 30 * spit
			jet(g, { lips, lips + UP * high * 0.7 + out * 4, lips + UP * high + out * 12, lips + UP * high * 0.55 + out * 21, Vector3.new(lips.X, g.home.Y, lips.Z) + out * 28 }, step(u, 2.35, 2.75), step(u, 1.66, 1.95), function(q)
				return 2.5 - 0.8 * q
			end)
		else
			jet(g, {}, 0, 0, math.abs)
			for i = 1, 7 do
				local v = (clock * (2.4 + 0.3 * (i % 3)) + i * 0.37) % 1
				local r = (1.4 + 0.6 * (i % 3)) * math.min(1, (1 - v) * 7) * wash
				if r > 0.05 then
					ball(data.balls[i], lips + g.home.RightVector * ((i - 4) * 2.4) + UP * (56 * v * (1 - v) + 1), r)
				end
			end
		end
	end
end

local function frame(g: G, dt: number)
	local t, data, k = g.t, g.data, g.rig.scale
	local clock = (data.clock or 0) + dt
	data.clock = clock
	kin.alive(g, clock, false)
	local x, power = -1, 0 -- всплеск озера
	local drunk = 0
	if g.track == "main" then
		kin.shed(g, t)
		if t > -2.72 and t < -2.3 then
			add(g, "Jaw", math.sin(clock * 38) * 1.6)
		end
		-- Глотает: челюсть захлопывается, по шее идёт ком, озеро проседает.
		local full = 0
		for i, at in GULPS do
			local u = t - at
			local bump = if u > 0 and u < 0.2 then math.sin(u / 0.2 * math.pi) else 0
			add(g, "Jaw", 30 * bump)
			add(g, "Head", 17 * bump)
			add(g, "Chest", 6 * bump)
			add(g, "Root", 3 * bump, 0, 0, 0, 2 * bump)
			add(g, "EarL", 0, 0, -30 * bump)
			add(g, "EarR", 0, 0, 30 * bump)
			add(g, "BellyC", 0, 0, 0, 0, -0.3 * bump)
			local v = math.clamp(u / 0.2, 0, 1)
			full += (1 + 2.7 * (v - 1) ^ 3 + 1.7 * (v - 1) ^ 2) / 3
			if u > 0 then
				x, power = u, 0.3
			end
			drunk += step(u, 0, 0.2) * 1.6
		end
		if t < -2 then
			x, power = t + 4.12, 0.55
		end
		-- Держит из последних сил: дрожь растёт к выстрелу.
		local tense = step(t, -1.0, BLAST) * (1 - step(t, BLAST, BLAST + 0.05))
		add(g, "Head", 1.8 * math.sin(clock * 61) * tense, 0, 2.6 * math.sin(clock * 53) * tense)
		add(g, "Root", 0, 0, 1.2 * math.sin(clock * 57) * tense)
		full += 0.12 * math.sin(clock * 30) * step(t, -1.1, -0.9) * (1 - step(t, BLAST, BLAST + 0.05))
		-- Бьёт: отдача трясёт всего, щёки сдуваются, уши и пузо полощет.
		local fire = step(t, BLAST, BLAST + 0.06) * (1 - step(t, DRY - 0.1, DRY + 0.05))
		add(g, "Head", 1.5 * math.sin(clock * 47) * fire)
		add(g, "Root", 0, 0, 1.1 * math.sin(clock * 39) * fire, 1.2 * math.sin(clock * 43) * fire)
		add(g, "EarL", 0, 0, 14 * math.sin(clock * 44) * fire)
		add(g, "EarR", 0, 0, 14 * math.sin(clock * 44 + 1) * fire)
		add(g, "BellyC", 0, 0, 0, 0, 0.18 * math.sin(clock * 36) * fire)
		full *= 1 - 0.6 * step(t, BLAST, 0) - 0.4 * step(t, 0.6, DRY)
		local at = head(g)
		cheeks(g, at, full, 0)
		if t > BLAST and t < DRY + 0.4 then
			local points = across(g, (at * CFrame.new(Vector3.new(0, -1.15, -4) * k)).Position)
			local b = math.clamp((t - BLAST) / (OVER - BLAST), 0, 1)
			local a = math.clamp((t - DRY) / 0.26, 0, 1)
			-- К концу иссякает: тоньше и рвётся.
			local weak = 1 - 0.3 * step(t, 0.75, DRY + 0.1)
			jet(g, points, a, b, function(q)
				return (if q < 0.16 then 2.4 + 3.1 * q else 2.9) * weak + 1.2 * step(q, 0.82, 1)
			end)
			drips(g, data.curve, b >= 1 and a <= 0)
			if fire > 0.5 then
				puff(g, "wade", CFrame.new((at * CFrame.new(Vector3.new(0, -1, -6) * k)).Position), 0.05)
			end
			if b >= 1 and a < 1 then
				puff(g, "fall", Path.frame(g.spot.d + 5, FALL, 0), 0.06)
			end
		else
			jet(g, {}, 0, 0, math.abs)
			hide(data.drips, 1)
		end
		pool(g, t)
	elseif g.track == "hit" or g.track == "miss" then
		hide(data.drips, 1)
		ahead(g)
		x, power = g.since - RISE, 0.4
	end
	-- Озеро: пока он пьёт, оно мелеет. На новом месте поднимается вместе с ним.
	local lake = g.home * CFrame.new(0, -drunk * 0.15, k)
	if data.moved then
		local u = g.since
		lake = g.home * CFrame.new(0, -9 + 9 * step(u, 0, 0.24) + math.sin(clock * 44) * 0.4 * (1 - step(u, 0.2, 0.45)), k)
	end
	g.fixed.Lake = lake
	kin.waves(g, clock, lake, x, power)
end

local look: Giants.Look = {
	id = one.id, height = one.height, x = one.x, d = one.d, yaw = YAW, reach = 0,
	turn = function(g: G)
		return if g.ride.d > g.at + 70 then 0 else 2.4
	end,
	poses = poses,
	main = {
		{ at = -1.96, pose = "notice" }, { at = -1.74, pose = "dip", ease = "fall" }, { at = -1.1, pose = "dip" }, { at = -0.96, pose = "full", ease = "back" }, { at = -0.84, pose = "full" }, { at = -0.62, pose = "rear", ease = "rise" }, { at = BLAST - 0.02, pose = "rear" },
		{ at = BLAST + 0.07, pose = "blast", ease = "fall" }, { at = 0.1, pose = "push" }, { at = DRY, pose = "push" }, { at = DRY + 0.2, pose = "dry", ease = "back" },
	},
	miss = {
		{ at = 0, pose = "under" }, { at = 0.24, pose = "under" }, { at = 0.5, pose = "spout", ease = "rise" }, { at = 1.34, pose = "spout" }, { at = HIC - 0.02, pose = "dry" }, { at = HIC + 0.06, pose = "hic", ease = "rise" }, { at = HIC + 0.26, pose = "dry" },
		{ at = 1.94, pose = "look", ease = "back" }, { at = 2.14, pose = "look" }, { at = 2.36, pose = "scratch", ease = "back" }, { at = 3.3, pose = "scratch" }, { at = 3.6, pose = "stand" }, { at = 4.3, pose = "sleep" },
	},
	hit = {
		{ at = 0, pose = "under" }, { at = 0.24, pose = "under" }, { at = 0.5, pose = "gargle", ease = "back" }, { at = 1.5, pose = "gargle" }, { at = 1.64, pose = "full", ease = "fall" }, { at = 1.74, pose = "purse", ease = "back" }, { at = 2.45, pose = "purse" },
		{ at = 2.7, pose = "proud", ease = "back" }, { at = 3.6, pose = "proud" }, { at = 4.3, pose = "sleep" },
	},
	pass = one.pass,
	soft = one.soft, feet = one.feet, gaze = one.gaze,
	build = function(g: G)
		(one.build :: any)(g)
		local data = g.data
		data.next = 1
		data.past = g.pace * 1.5 + 200 -- на большой скорости сани уезжают раньше, чем он успеет ответить
		local function many(n: number, color: Color3, material: Enum.Material, shape: Enum.PartType, size: Vector3): { BasePart }
			local list: { BasePart } = {}
			for i = 1, n do
				list[i] = Make.part(size, AWAY, color, g.folder, material, shape)
				list[i].CastShadow = false
			end
			return list
		end
		local neon, smooth, round = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.PartType.Ball
		data.balls = many(BALLS, DEEP, neon, round, Vector3.one)
		data.shines = many(SHINES, Color3.fromHex("FFE08A"), neon, Enum.PartType.Cylinder, Vector3.one)
		data.crusts = {}
		for i = 1, CRUSTS do
			data.crusts[i] = Make.shard(Vector3.one, AWAY, Color3.fromHex("6A2A30"), g.folder)
		end
		data.drips = many(5, HOT, neon, round, Vector3.one)
		data.ring = many(12, Color3.fromHex("E9DCE4"), smooth, round, Vector3.one)
		data.core = many(2, HOT, neon, round, Vector3.one)
		data.skin = many(2, SKIN, smooth, round, Vector3.one)
		for _, p in data.skin do
			p.Transparency = 0.22
		end
		data.pool = many(1, DEEP, neon, Enum.PartType.Cylinder, Vector3.one)[1]
		Giants.cloud(g, "fall", Vector3.new(10, 3, 14), { tex = "smoke", colors = { "FF9A3A", "FF8A24" }, size = 3.6, rate = 80, life = 0.6, speed = 30, up = -70, alpha = 0.05, grow = 0.4 })
	end,
	frame = frame,
	cues = {},
}

-- Пробуждение то же, что перед первым ударом: какой будет, заранее не видно.
local early = {}
for _, key in one.main do
	if key.at < -2 then
		table.insert(early, key)
	end
end
table.move(look.main, 1, #look.main, #early + 1, early)
look.main = early
for _, cue in one.cues do
	if cue.at < -2 then
		table.insert(look.cues, cue)
	end
end
for i, at in GULPS do
	table.insert(look.cues, { at = at, act = function(g: G)
		puff(g, "bubble", CFrame.new(g.home.Position + g.home.LookVector * 40 + UP * 3), 0.12)
		Sound.play("feed", 0.75 - i * 0.08, 1.2)
		Fx.shake(0.6)
	end })
end
for _, cue in {
	{ at = -0.92, act = function()
		Sound.play("level", 0.5, 0.6)
	end },
	{ at = BLAST, act = function(g: G)
		Sound.play("smash", 0.55, 1.2)
		Sound.play("ride", 0.45, 1.7)
		Sound.voice("giant_hippo", "roar", nil, 0.7)
		Giants.shake(g.spot.d + 5, 50, 60, 1)
		Fx.shake(3.6)
	end },
	{ at = OVER, act = function(g: G)
		Giants.crush(g, FALL, 12, 14, g.spot.d + 5)
		puff(g, "burst", Path.frame(g.spot.d + 5, FALL - 12, 0), 0.1)
		Sound.play("crash", 0.7, 1.2)
		Fx.shake(2.2)
	end },
	{ at = 0.5, act = function()
		Sound.play("ride", 0.6, 1)
	end },
	{ at = DRY + 0.1, act = function()
		Sound.play("land", 1.3, 0.7)
	end },
} do
	table.insert(look.cues, cue)
end
return look
