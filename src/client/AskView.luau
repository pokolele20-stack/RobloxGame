--!strict
-- Дорога с вопросом (Ask): ворота с тремя досками над развилкой, туча поперёк дороги и то, что за ней.
-- Что там, экран узнаёт от сервера после въезда, и до ответа ничего не строит: сквозь тучу и сверху подсмотреть нечего.
-- Мир snow. Повезло: гора монет во всю дорогу. Не повезло: дорогу завалило пухом, сани вязнут, звери скачут сквозь него, а люди выезжают снеговиками.
-- Мир pine. Гора монет та же, сундук из пня. Не повезло: малинник (AskWood).
local Players = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ask = require(Players:WaitForChild("Ask"))
local Balance = require(Players:WaitForChild("Balance"))
local Fork = require(Players:WaitForChild("Fork"))
local Sim = require(Players:WaitForChild("Sim"))
local Track = require(Players:WaitForChild("Track"))
local AskEgg = require(script.Parent.AskEgg)
local AskWood = require(script.Parent.AskWood)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.SnowMan)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local TrackView = require(script.Parent.TrackView)

local AskView = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, exp, min, max, abs, clamp = math.sin, math.cos, math.pi, math.exp, math.min, math.max, math.abs, math.clamp
local WHITE, SHADE, GOLD, AMBER = Color3.fromHex("F6FAFF"), Color3.fromHex("C2DCF8"), Color3.fromHex("FFD23F"), Color3.fromHex("FFF3B0")
-- Чем дорога одета в каждом мире. puff: два цвета тумана и пыли из него.
type Look = { gate: string, way: string, coin: string, what: string, cloud: { string }, chest: { string }, tuft: { string }, puff: { Color3 } }
local LOOKS: { Look } = {
	{ gate = "ask_gate", way = "ask_way", coin = "ask_coin", what = "ask_what", cloud = { "ask1_cloud_a", "ask1_cloud_b" }, chest = { "ask1_chest", "ask1_lid", "ask1_fill" }, tuft = { "ask1_tuft_a", "ask1_tuft_b", "ask1_tuft_c" }, puff = { WHITE, SHADE } },
	{ gate = "ask2_gate", way = "ask2_way", coin = "ask2_coin", what = "ask2_what", cloud = { "ask2_cloud_a", "ask2_cloud_b" }, chest = { "ask2_chest", "ask2_lid", "ask2_fill" }, tuft = { "ask2_low_a", "ask2_low_b", "ask2_low_c" }, puff = { Color3.fromHex("F4FFF0"), Color3.fromHex("A9DDB9") } },
}
local SEEN = 620 -- за сколько до развилки строить ворота и тучу
local SHAKE = 3.2 -- через столько секунд снеговики отряхнутся сами

local function noise(a: number, b: number): number -- одно и то же для всех экранов, 0..1
	local v = sin(a * 127.1 + b * 311.7) * 43758.5453
	return v - math.floor(v)
end
local function back(u: number): number -- с перелётом в конце
	u = clamp(u, 0, 1) - 1
	return 1 + 2.7 * u * u * u + 1.7 * u * u
end

-- Предмет из одной детали: размер и место меняются каждый кадр.
type Bit = { part: BasePart, rest: CFrame, size: Vector3 }
local function bit(id: string, k: number?, shade: boolean?): Bit
	local model = Rig.static(id, nil, CFrame.identity, nil, Rig.root)
	local part = model:FindFirstChildWhichIsA("BasePart") :: BasePart
	part.CastShadow = shade == true
	part.Size *= k or 1
	return { part = part, rest = CF(part.Position * (k or 1)) * part.CFrame.Rotation, size = part.Size }
end
local function put(b: Bit, at: CFrame, k: number?)
	local s = k or 1
	if s ~= 1 then
		b.part.Size = b.size * max(s, 0.02)
	end
	table.insert(Rig.moveParts, b.part)
	table.insert(Rig.moveFrames, if s == 1 then at * b.rest else at * CF(b.rest.Position * s) * b.rest.Rotation)
end
local function drop(b: Bit)
	if b.part.Parent then
		(b.part.Parent :: Instance):Destroy()
	end
end

type Puff = { b: Bit, d: number, x: number, y: number, turn: CFrame, seed: number, t: number?, way: Vector3, at: CFrame, set: boolean }
type Tuft = { b: Bit, d: number, x: number, at: CFrame, top: number, y: number, v: number, side: number, rest: number, gone: number?, gold: boolean }
type Coin = { b: Bit, at: Vector3, v: Vector3, spin: number, t: number, floor: number, take: number }
type Man3 = { head: Bit, body: Bit, nose: Bit, who: Model, on: number, nosed: number?, look: number }
-- turn: кувырок вокруг своей ширины, lid и lidV: крышка на петле, full: сколько золота ещё внутри.
type Chest = { box: Bit, lid: Bit, fill: Bit, d: number, t: number?, at: Vector3, go: Vector3, spin: number, turn: number, tilt: number, hit: boolean, lie: CFrame, lidA: number, lidV: number, full: number }
type Scene = {
	look: Look, wood: AskWood.Wood?, chest: Chest?, egg: AskEgg.Egg?, haze: { BasePart },
	f: Fork.Fork, gate: number, sign: { Model }, dim: number, puffs: { Puff }, tufts: { Tuft }, men: { Man3 },
	pile: Bit?, heap: number, heapV: number, bonus: number, left: number, what: number?, t: number, bed: number?, out: number?, shook: boolean, hop: number, air: boolean, spray: number, bound: number,
}
local scene: Scene? = nil
local clock = 0
local coins: { Coin } = {}
local spare: { Bit } = {}
local answer: { id: number?, what: number }? = nil

-- Ответ сервера и то, что с ним уходит в ленту.
function AskView.told(id: number?, what: number)
	answer = { id = id, what = what }
end
function AskView.cue(s: Sim.State): number?
	local a = (s :: any).ask
	if answer and a and not a.what then
		local got = answer
		answer = nil
		if not got.id or got.id == a.id then -- ответ мог опоздать с прошлой развилки
			return Ask.MARK + got.what
		end
	end
	return nil
end

local function road(f: Fork.Fork, d: number, x: number, y: number): CFrame
	return Path.frame(d, x, y, nil, f.ask)
end

-- Ворота стоят перед тем местом, где дороги расходятся: доска висит над той полосой, с которой на неё едут.
local function gates(o: Scene)
	local base = Path.frame(o.gate, 0, 0, true, 0)
	table.insert(o.sign, Rig.static(o.look.gate, nil, base, nil, Rig.root))
	for side = -1, 1 do
		local id = if side == 0 then o.look.way elseif side == o.f.ask then o.look.what else o.look.coin
		table.insert(o.sign, Rig.static(id, nil, base * CF(side * 31, 20.4, 0), nil, Rig.root))
	end
end
-- Туча: два слоя вразбежку, выше камеры. На телефоне клубов меньше, зато они крупнее.
local function storm(o: Scene)
	local f, small = o.f, TrackView.small
	local pace = Balance.paceAt(f.from)
	local from, deep = f.at + pace * Ask.VEIL, pace * (Ask.OUT - Ask.VEIL)
	local wide, tall, k = if small then 17 else 13.5, if small then 9.5 else 8, if small then 1.3 else 1
	local span = math.floor(28 / wide + 0.5)
	for layer = 0, 1 do
		local d = from + deep * (0.3 + 0.36 * layer)
		for row = 0, if small then 2 else 3 do
			local odd = (row + layer) % 2 == 1
			for i = -span, if odd then span - 1 else span do
				local a, b = noise(layer * 9 + row, i + 4), noise(i, layer * 5 + row * 3 + 2)
				local x = (if odd then i + 0.5 else i) * wide * (1 - 0.07 * row) + (a - 0.5) * 3
				local y = 4.5 + row * tall + (b - 0.5) * 2.5 - 0.004 * x * x * row
				table.insert(o.puffs, {
					b = bit(o.look.cloud[1 + (i + row) % 2], k * (0.95 + 0.2 * b)), d = d, x = x, y = y, at = road(f, d + (a - 0.5) * 6, x, y),
					turn = A((a - 0.5) * 0.3, (b - 0.5) * 1.1 + (if a > 0.5 then pi else 0), (b - 0.5) * 0.35), seed = a * 6.3, t = nil, way = V3(), set = false,
				})
			end
		end
		-- Мягкая дымка по краям клубов: без неё они похожи на камни.
		local haze = Make.anchor(road(f, d - 7, 0, 12), Rig.root)
		haze.Size = V3(56, 22, 5)
		Make.emitter(haze, { color = o.look.puff[1], color2 = o.look.puff[2], size = 5, life = 1.1, speed = 3, rate = if small then 8 else 24, smoke = true, gravity = 0.5 })
		table.insert(o.haze, haze)
	end
end

local function build(f: Fork.Fork): Scene
	local o: Scene = { f = f, look = LOOKS[f.zone] or LOOKS[1], wood = nil, chest = nil, egg = nil, haze = {}, pile = nil, heap = 0, heapV = 0, bonus = 0, left = 0, gate = f.at + Balance.paceAt(f.from) * 0.2, sign = {}, dim = 0, puffs = {}, tufts = {}, men = {}, what = nil, t = 0, bed = nil, out = nil, shook = false, hop = 9, air = false, spray = 0, bound = 0 }
	gates(o)
	storm(o)
	return o
end
local function shed(m: Man3)
	drop(m.head)
	drop(m.body)
	drop(m.nose)
end
local function lose(o: Scene)
	local c = o.chest
	if c then
		drop(c.box)
		drop(c.lid)
		drop(c.fill)
		o.chest = nil
	end
end
local function clear(o: Scene, party: any?)
	for _, model in o.sign do
		model:Destroy()
	end
	for _, p in o.puffs do
		drop(p.b)
	end
	for _, p in o.tufts do
		drop(p.b)
	end
	for _, m in o.men do
		shed(m)
	end
	for _, h in o.haze do
		h:Destroy()
	end
	if o.pile then
		drop(o.pile)
	end
	if o.chest then
		lose(o)
	end
	if o.egg then
		o.egg:destroy(party)
		o.egg = nil
	end
	if o.wood then
		o.wood:destroy(party)
		o.wood = nil
	end
	if party then
		party.prize = nil
		party.pitch, party.bank, party.yaw, party.wade = 0, 0, 0, nil
		for _, p in party.pets do
			p.lift, p.nod, p.speed = nil, nil, nil
		end
	end
end
function AskView.clear()
	AskWood.wash()
	if scene then
		clear(scene)
		scene = nil
	end
	for _, c in coins do
		drop(c.b)
	end
	for _, b in spare do
		drop(b)
	end
	table.clear(coins)
	table.clear(spare)
	answer = nil
end

-- Сундук целиком. at: его середина.
local CHEST = 1.18
local function hold(c: Chest, at: CFrame)
	local base = at * CF(0, -2.6 * CHEST, 0)
	put(c.box, base)
	put(c.lid, base * CF(0, 3.42 * CHEST, 2.3 * CHEST) * A(c.lidA, 0, 0))
	put(c.fill, base * CF(0, 3.05 * CHEST, 0), max(0.02, c.full))
end

-- За тучей. Клоки и кучи стоят сеткой, крайние заходят под вал.
local function fill(o: Scene, a: Ask.Ask)
	local f, gold = o.f, a.what == Ask.HEAP
	local wood = o.wood ~= nil -- в малиннике по бокам стоят высокие кусты, низкие только посередине
	local from = if gold then Ask.row(a, 1) - 4 else a.out - 6
	local to = if gold then Ask.row(a, Ask.PILE.rows) + 8 else a.bed - 2
	local small = TrackView.small
	local side, step, big = if small or wood then 1 else 2, if small then 15.5 else 11, if small then 1.32 else 1
	local rows = math.ceil((to - from) / step)
	for i = 0, rows do
		local u = i / rows
		for k = -side, side do
			local q, w = noise(i * 3 + 1, k + 5), noise(k * 7, i + 2)
			local d, x = from + (to - from) * u + (q - 0.5) * 3, k * ((if wood then 14 else 23.5) / side) + (w - 0.5) * 2.5 + (if i % 2 == 0 then 1.6 else -1.6)
			-- Гора выше к середине, край у пуха пологий.
			local out = abs(k) / side
			local top = if gold then 14 * sin(pi * clamp(u * 0.92 + 0.05, 0, 1)) ^ 1.15 * (1 - 0.72 * out) - 1 else -2.6 * max(0, 1 - i / 1.4) - 3.4 * max(0, 1 - (rows - i) / 1.6) + (q - 0.5) * 1.5
			local id = if gold then (if (i + k) % 2 == 0 then "ask1_gold_a" else "ask1_gold_b") else o.look.tuft[1 + (i * 2 + k + 2) % 3]
			table.insert(o.tufts, { b = bit(id, big * (if gold then 1.02 else 1), gold and not small), d = d, x = x, at = road(f, d, x, 0) * A(0, w * 6.3, 0), top = top, y = top, v = 0, side = 0, rest = top, gone = nil, gold = gold })
		end
	end
	if gold then -- на вершине сундук
		local d = from + (to - from) * 0.47
		local at = road(f, d, 0, 16.2) * A(0.12, pi + 0.35, 0.1)
		local c: Chest = { box = bit(o.look.chest[1], CHEST, true), lid = bit(o.look.chest[2], CHEST, true), fill = bit(o.look.chest[3], CHEST), d = d, t = nil, at = at.Position, go = V3(), spin = 0, turn = 0, tilt = 0, hit = false, lie = at.Rotation, lidA = 0.33, lidV = 0, full = 1 }
		o.chest = c
		hold(c, at)
	end
	for _, p in o.tufts do
		put(p.b, p.at * CF(0, p.y, 0))
	end
end

-- Монеты: вылетели из кучи, повисели и собрались в сани.
local function toss(at: Vector3, v: Vector3, floor: number)
	if #coins > 70 then
		return
	end
	local b = table.remove(spare) or bit("coin", 0.62)
	table.insert(coins, { b = b, at = at, v = v, spin = math.random() * 6, t = 0, floor = floor, take = 0.42 + math.random() * 0.35 })
end
local function fly(dt: number, party: any, v: number)
	local go = party.frame.LookVector * v * dt
	local seat = (party.frame * CF(0, 3.4, 1)).Position
	for i = #coins, 1, -1 do
		local c = coins[i]
		c.t += dt
		c.spin += dt * 13
		local k = 1
		if c.t < c.take then
			c.v -= V3(0, 95 * dt, 0)
			c.at += c.v * dt
			if c.at.Y < c.floor then
				c.at, c.v = V3(c.at.X, c.floor, c.at.Z), V3(c.v.X, abs(c.v.Y) * 0.5, c.v.Z)
			end
		else
			local u = clamp((c.t - c.take) / 0.34, 0, 1)
			c.at = (c.at + go):Lerp(seat, 1 - (1 - u) ^ (dt * 30))
			k = 1 - 0.55 * u * u
			if u >= 1 then
				c.b.part.CFrame = CF(0, -900, 0)
				table.insert(spare, c.b)
				table.remove(coins, i)
				continue
			end
		end
		put(c.b, CF(c.at) * A(0, c.spin, 0.5), k)
	end
end

local function people(): { Model }
	local out: { Model } = {}
	for _, player in Env.players() do
		local char = player.Character
		local head = char and char:FindFirstChild("Head") :: BasePart?
		if char and head and head.Position.Y > -60 then
			table.insert(out, char)
		end
	end
	return out
end
-- Кто сейчас в санях: тела тех, чья голова у саней. Дублёры подставляются снаружи (AskView.riders).
AskView.riders = people :: () -> { Model }

local function spot(m: Man3): (CFrame?, CFrame?)
	local head = m.who:FindFirstChild("Head") :: BasePart?
	local chest = (m.who:FindFirstChild("UpperTorso") or m.who:FindFirstChild("Torso")) :: BasePart?
	return head and head.CFrame, chest and chest.CFrame
end

-- Снег с людей: комья во все стороны, морковка отдельно.
local function shake(o: Scene, party: any, v: number)
	o.shook = true
	local forward = party.frame.LookVector * v
	for _, m in o.men do
		local head, chest = spot(m)
		if head and chest then
			Man.puff(chest.Position, 1.7)
			Man.puff(head.Position, 1.2)
			Man.chunks(head.Position, 6, 20, 1.1, party.frame.Position.Y)
			Man.chunks(chest.Position, 9, 24, 1.5, party.frame.Position.Y)
			local nose = Man.lump(1, CF(head.Position), "ask1_nose")
			nose.CFrame = head * A(0, m.look, 0) * CF(0, 0, -1.2)
			Fx.burst(CF(head.Position) + forward * 0.05, 10, { color = WHITE, color2 = SHADE, size = 1.4, life = 0.7, speed = 24, smoke = true, gravity = 20 })
			task.delay(0.9, Man.gone, nose)
		end
		shed(m)
	end
	table.clear(o.men)
	Sound.play("snow_out")
	Sound.play("snow_shake")
end

function AskView.react(e: any, s: Sim.State, party: any)
	local o = scene
	if not o then
		return
	end
	if e.kind == "answer" then
		o.what = e.value
		if e.value == Ask.EGG then
			o.egg = AskEgg.new(o.f)
		else
			if e.value == Ask.WOE and o.f.zone == 2 then
				o.wood = AskWood.new(o.f, (s :: any).ask, party)
			end
			fill(o, (s :: any).ask)
		end
	elseif e.kind == "lucky" and o.egg then
		o.egg:caught(party)
	elseif o.wood and e.kind ~= "hoard" then
		o.wood:react(e, s, party)
	elseif e.kind == "bed" then
		o.bed = 0
		Sound.play("land", 0.6)
		Fx.shake(2.4)
		local at = party.frame * CF(0, 1, -party.length * 0.5)
		for side = -1, 1 do
			Fx.burst(at * CF(side * 7, 0, 0), 22, { color = WHITE, color2 = SHADE, size = 3.4, life = 0.9, speed = 38, smoke = true, gravity = 30 })
		end
		Man.chunks(at.Position, if TrackView.small then 5 else 10, 30, 1.8, party.frame.Position.Y)
		for _, who in AskView.riders() do
			table.insert(o.men, { head = bit("ask1_head", 1, true), body = bit("ask1_body", 1, true), nose = bit("ask1_nose", 1), who = who, on = 0, nosed = nil, look = 0 })
		end
	elseif e.kind == "bed_hop" then
		o.hop = 0
		local at = party.frame.Position
		Man.chunks(at + V3(0, 2, 0), 8, 30, 1.6, at.Y)
		for side = -1, 1, 2 do
			Fx.burst(party.frame * CF(side * 4, 1, 0), 18, { color = WHITE, color2 = SHADE, size = 3, life = 0.8, speed = 36, smoke = true, gravity = 26 })
		end
	elseif e.kind == "bed_out" then
		o.out = 0
		Sound.play("land", 0.9)
		local at = party.frame
		Man.chunks(at.Position + V3(0, 2, 0), 9, 32, 1.6, at.Position.Y)
		Fx.burst(at * CF(0, 1, -4), 30, { color = WHITE, color2 = SHADE, size = 3, life = 0.8, speed = 40, smoke = true, gravity = 26 })
	elseif e.kind == "hoard" and (s :: any).ask.what == Ask.HEAP then
		Sound.play("coin", 1.1 + 0.07 * (s :: any).ask.row)
		o.pile = o.pile or bit("ask1_haul")
		Fx.shake(0.7)
	end
end

-- Туча лопается от упряжки кругами: ближние клубы первыми, дальние вслед. Камера проезжает, когда воздух уже чист.
local function part(o: Scene, dt: number, front: number, body: Vector3, eye: number)
	for i = #o.puffs, 1, -1 do
		local p = o.puffs[i]
		local home = p.at.Position
		if not p.t and front > p.d - 13 then
			local way = (home - body + V3(0, 2, 0)) * V3(1, 1, 0)
			local far = way.Magnitude
			p.t = -min(0.34, far / 105)
			p.way = (if far > 0.1 then way.Unit else V3(0, 1, 0)) * (30 + 8 * p.seed / 6) + V3(0, 6, 0)
		end
		local t = p.t
		if not t then
			if p.d - eye > 330 and p.set then
				continue -- издали не видно, что он дышит
			end
			p.set = true
		else
			if t < 0 and t + dt >= 0 and i % (if TrackView.small then 3 else 2) == 0 then
				Fx.burst(CF(home), 8, { color = o.look.puff[1], color2 = o.look.puff[2], size = 3.6, life = 0.6, speed = 26, smoke = true, gravity = 5 })
			end
			t += dt
			p.t = t
		end
		home += V3(0.6 * sin(clock * 0.9 + p.seed), 0.7 * sin(clock * 1.2 + 2 * p.seed), 0)
		local size, turn = 1 + 0.03 * sin(clock * 1.6 + p.seed), p.turn
		if t and t > 0 then
			home += p.way * (1 - exp(-3.4 * t))
			turn *= A(0, 0, t * 1.7 * (if p.x > 0 then -1 else 1))
			size = (size + 0.12 * sin(pi * clamp(t / 0.25, 0, 1))) * (1 - clamp((t - 0.12) / 0.62, 0, 1) ^ 1.7)
			if t > 0.74 then
				drop(p.b)
				table.remove(o.puffs, i)
				continue
			end
		end
		put(p.b, CF(home) * p.at.Rotation * turn, size)
	end
	for _, h in o.haze do
		local e = h:FindFirstChildOfClass("ParticleEmitter")
		if e and front > Path.near(h.Position) - 8 then
			e.Enabled = false
		end
	end
end

-- Сундук с вершины: вожак сбил его с горы, он летит кувырком над санями, хлопает крышкой и сыплет монеты,
-- бьёт в корму и, крутясь обратно, отскакивает на обочину. Полёт до удара FLY секунд, дальше обычное падение.
local FLY, DROP, TURNS = 0.74, 150, 1.12
local function treasure(o: Scene, dt: number, s: Sim.State, party: any, front: number)
	local c = o.chest
	if not c then
		return
	end
	local run = party.frame.LookVector * s.v
	local back4 = party.frame.Rotation * A(0, pi, 0) -- замком к камере
	-- Куда бьёт: задняя доска саней, за спиной у друга.
	local stern = (party.frame * CF(0, party.hind.Y + 2.6 + 2.6 * CHEST, party.sled.size.Z / 2 + 2.2 * CHEST)).Position
	if not c.t then
		if front < c.d - 8 then
			return
		end
		c.t = 0
		-- Начальная скорость такая, чтобы через FLY секунд оказаться точно у кормы.
		local gap = stern + run * FLY - c.at
		c.go = V3(gap.X / FLY, gap.Y / FLY + DROP * FLY / 2, gap.Z / FLY)
		c.lidV = 16
		Sound.play("win", 1.2)
		Sound.play("crash", 1.5, 0.35)
		Fx.shake(1.6)
	end
	local t = (c.t :: number) + dt
	c.t = t
	local small = TrackView.small
	if not c.hit then
		local left = FLY - t
		if left > 0.1 then -- сани чуть сменили ход: полёт поправляется, пока до удара далеко
			local gap = stern + run * left - c.at
			local need = V3(gap.X / left, gap.Y / left + DROP * left / 2, gap.Z / left)
			c.go = c.go:Lerp(need, 1 - exp(-dt * 12))
		end
		c.go -= V3(0, DROP * dt, 0)
		c.at += c.go * dt
		c.turn = 2 * pi * TURNS * clamp(t / FLY, 0, 1)
		c.tilt = 0.32 * sin(t * 7)
	else
		-- Отскочил: крутится в другую сторону, медленнее саней, поэтому уходит из кадра назад и вбок.
		c.turn -= c.spin * dt
		c.tilt += c.spin * 0.45 * dt
		c.go -= V3(0, 110 * dt, 0)
		c.at += c.go * dt
		local floor = party.frame.Position.Y + 3
		if c.at.Y < floor and c.go.Y < 0 then
			c.at = V3(c.at.X, floor, c.at.Z)
			local hard = c.go.Y < -14 -- слабее уже лежит: иначе облачко вылетало бы каждый кадр
			c.go = V3(c.go.X * 0.7, if hard then -c.go.Y * 0.42 else 0, c.go.Z * 0.7)
			c.spin *= 0.7
			if hard then
				c.lidV += 9
				Fx.burst(CF(c.at - V3(0, 2.5, 0)), 6, { color = o.look.puff[1], color2 = o.look.puff[2], size = 3, life = 0.5, speed = 14, smoke = true, gravity = 5 })
			end
		end
		if t > 3 then
			lose(o)
			return
		end
	end
	-- Крышка: тяжёлая, на петле. Доходит до упора и хлопает назад.
	for _ = 1, 2 do
		c.lidV += (-70 * (c.lidA - 0.9 * (if c.hit then 0.6 else 1)) - 3 * c.lidV) * dt / 2
		c.lidA += c.lidV * dt / 2
		if c.lidA < 0 or c.lidA > 1.9 then
			c.lidA = clamp(c.lidA, 0, 1.9)
			c.lidV *= -0.75
		end
	end
	local pose = back4 * A(c.turn, 0, 0) * A(0, 0, c.tilt)
	hold(c, CF(c.at) * c.lie:Lerp(pose, clamp(t / 0.12, 0, 1)))
	-- Монеты летят туда, куда сейчас смотрит раскрытый сундук: выходит дуга.
	if not c.hit then
		c.full = max(0.35, 1 - 0.65 * t / FLY)
		o.spray -= dt
		while t > 0.06 and o.spray <= 0 do
			o.spray += if small then 0.07 else 0.034
			toss(c.at + pose.UpVector * 3, c.go * 0.75 + pose.UpVector * (17 + math.random() * 9) + V3((math.random() - 0.5) * 14, 6, 0), party.frame.Position.Y + 1)
		end
		if t >= FLY then
			c.hit = true
			c.go = run * 0.66 + party.frame.RightVector * ((if s.x > 0 then -1 else 1) * 23) + V3(0, 36, 0)
			c.spin, c.lidV, c.full = 8.5, 18, 0
			party.dipV, party.noseV = -17, party.noseV + 2.4 -- корму вбило в снег, нос подбросило
			o.heapV += 9
			o.bonus = 0.18
			Fx.shake(3)
			Sound.play("crash", 1.3, 0.5)
			Sound.play("sparkle")
			local at = c.at - V3(0, 2.5, 0)
			Fx.burst(CF(at) + run * 0.12, 14, { color = GOLD, color2 = AMBER, size = 1.8, life = 0.6, speed = 40, gravity = 30, glow = 0.4 })
			Fx.burst(party.frame * CF(0, 0.6, party.sled.size.Z / 2), 10, { color = o.look.puff[1], color2 = o.look.puff[2], size = 2.6, life = 0.5, speed = 26, smoke = true, gravity = 20 })
			for _ = 1, if small then 6 else 12 do
				toss(at, run + V3((math.random() - 0.5) * 40, 14 + math.random() * 22, (math.random() - 0.5) * 24), party.frame.Position.Y + 1)
			end
		end
	end
	if not party.prize or not c.hit then
		party.prize = t - FLY
	end
end

local TUFT = 5 -- высота клока над его серединой
-- Пух проседает под санями и лапами, рядом вспухает, позади остаётся борозда. Кучи монет разлетаются.
local function sink(o: Scene, dt: number, s: Sim.State, party: any, feet: { Vector3 })
	local d, half = s.d, party.sled.size.Z * 0.5
	local front = d + (party.front or 40)
	for i = #o.tufts, 1, -1 do
		local p = o.tufts[i]
		local at = p.at.Position
		if p.d > front + 40 or p.d < d - 90 then
			continue
		end
		if p.gold then
			-- Гора: куча лопается, когда до неё добежал вожак. Крайние только оседают.
			if not p.gone and front > p.d - 4 then
				p.gone = 0
				local far = abs(p.x - s.x)
				local many = if far < 16 then (if TrackView.small then 3 else 4) elseif far < 28 then 2 else 0
				for _ = 1, many do
					toss(at + V3((math.random() - 0.5) * 8, p.y + 5.5, 0), V3((math.random() - 0.5) * 26, 26 + math.random() * 24, 0) + party.frame.LookVector * s.v * (0.75 + math.random() * 0.35), at.Y + 1)
				end
				if far < 28 then
					Fx.burst(CF(at + V3(0, p.y + 5, 0)), 9, { color = GOLD, color2 = AMBER, size = 1.5, life = 0.7, speed = 34, gravity = 50, glow = 0.6 })
				end
			end
			if p.gone then
				p.gone += dt
				local far = clamp((abs(p.x - s.x) - 9) / 14, 0, 1)
				local want = -9.5 + 8.5 * far + 0.35 * max(0, p.top) * far
				p.v += ((min(p.top, want) - p.y) * 95 - p.v * 13) * dt
				p.y += p.v * dt
				p.side += ((p.x - s.x) * 0.22 * (1 - far) - p.side) * (1 - exp(-dt * 8))
				put(p.b, p.at + V3(p.side, p.y, 0))
			end
			continue
		end
		-- Сани давят сильнее лап. press: насколько клок придавлен, swell: насколько вспух рядом.
		local press, swell = 0, 0
		if p.d > d - half - 3 and p.d < d + half + 6 then
			local far = abs(p.x - s.x)
			press = clamp((14 - far) / 7, 0, 1) * (if s.y > 1.5 then 0 else 1)
			swell = clamp(1 - abs(far - 15) / 7, 0, 1)
		end
		if abs(p.d - Guard.d) < 13 then -- хранитель проминает пух своей тушей
			press = max(press, clamp((16 - abs(p.x - Guard.x)) / 7, 0, 1))
		end
		for k, foot in feet do
			local far = ((foot - at) * V3(1, 0, 1)).Magnitude
			if far < 13 then
				press = max(press, clamp((13 - far) / 7, 0, 1) * clamp(1 - (party.pets[k].lift or 0) / 5, 0, 1) * 0.72)
			end
		end
		if p.d < d - half and abs(p.x - s.x) < 13 then
			p.rest = min(p.rest, p.top - 3.4 * clamp((13 - abs(p.x - s.x)) / 6, 0, 1)) -- борозда
		end
		-- Верёвка натянута над снегом: где она идёт ниже, там звери уже протоптали канавку.
		local cord: { Vector3 } = party.cord
		for i = 1, #cord, 2 do
			local a, b = cord[i], cord[i + 1]
			local run = (b - a) * V3(1, 0, 1)
			local u = clamp((at - a):Dot(run) / max(0.01, run:Dot(run)), 0, 1)
			local on = a + (b - a) * u
			local far = ((on - at) * V3(1, 0, 1)).Magnitude
			if far < 9 then
				p.rest = min(p.rest, on.Y - at.Y - 1.5 - TUFT * p.b.size.X / 17 * (1 - (far / 9) ^ 2))
			end
		end
		local want = p.rest - 4.3 * press + 1.3 * swell
		for _ = 1, 2 do
			p.v += ((want - p.y) * 150 - p.v * 15) * dt / 2
			p.y += p.v * dt / 2
		end
		p.side += (math.sign(p.x - s.x) * 1.6 * press - p.side) * (1 - exp(-dt * 7))
		put(p.b, p.at + V3(p.side, p.y, 0))
	end
end

-- Звери скачут сквозь пух дугами: вынырнул, показался весь, нырнул по грудь. Ряды вразнобой.
local function wade(o: Scene, dt: number, s: Sim.State, party: any, a: any): { Vector3 }
	local feet: { Vector3 } = {}
	o.bound += dt * 8.6
	o.spray -= dt
	local spray = o.spray <= 0
	if spray then
		o.spray = if TrackView.small then 0.2 else 0.09
	end
	for i, p in party.pets do
		local ahead = s.d + p.ahead
		local k = clamp((ahead - a.out + 6) / 14, 0, 1) * clamp((a.bed + 4 - ahead) / 16, 0, 1)
		local ph = o.bound + p.row * 1.9 + (if p.lane > 0 then 2.4 else 0)
		local u = sin(ph)
		p.lift = k * (0.4 + 4.6 * max(0, u) ^ 1.2)
		p.nod = k * 0.3 * cos(ph)
		p.speed = if k > 0.05 then max(s.v, 95) else nil
		local at = road(o.f, ahead, p.x + p.lane, 0).Position
		table.insert(feet, at)
		-- Нырнул: снег фонтаном.
		local was = sin(ph - dt * 8.6)
		if k > 0.4 and was > 0.05 and u <= 0.05 and (not TrackView.small or i % 2 == 1) then -- на телефоне фонтан из-под каждого второго
			Fx.burst(CF(at + V3(0, 3, 0)), 9, { color = WHITE, color2 = SHADE, size = 2.6, life = 0.7, speed = 30, smoke = true, gravity = 34 })
		end
	end
	-- Сани переваливаются, как лодка, и толкают перед собой вал.
	local k = clamp((s.d - a.out + 4) / 10, 0, 1) * clamp((a.bed - s.d) / 12, 0, 1)
	party.wade = 0.8 * k
	party.pitch = k * (0.075 * sin(o.bound * 0.62) + 0.03)
	party.bank = k * 0.075 * sin(o.bound * 0.41 + 1)
	if spray and k > 0.3 and s.y < 1.5 then
		for side = -1, 1, 2 do
			Fx.burst(party.frame * CF(side * 4.6, 1.6, -party.sled.size.Z * 0.35) * A(-0.5, 0, -side * 0.9), 3, { color = WHITE, color2 = SHADE, size = 2.2, life = 0.55, speed = 22, spread = 28, smoke = true, gravity = 24 })
		end
	end
	return feet
end

-- В малиннике звери не скачут, а бредут: где лапы, там ветки примяты.
local function trample(o: Scene, s: Sim.State, party: any): { Vector3 }
	local feet: { Vector3 } = {}
	for _, p in party.pets do
		table.insert(feet, road(o.f, s.d + p.ahead, p.x + p.lane + p.side, 0).Position)
	end
	return feet
end

-- Снеговики поверх людей: в пуху налипает рывками, на выезде выскакивает морковка, и голова оглядывается.
local function dress(o: Scene, dt: number, bed: number)
	for i, m in o.men do
		local head, chest = spot(m)
		if not head or not chest then
			continue
		end
		local t = bed - 0.12 * i
		local grow = 0.62 * back((t - 0.15) / 0.3) + 0.2 * back((t - 1.3) / 0.25) + 0.18 * back((t - 2.5) / 0.25)
		grow = max(0, grow)
		if m.on < 1 and t > 1.3 or m.on < 2 and t > 2.5 then
			m.on += 1
			Man.puff(chest.Position, 0.9)
		end
		if o.out then
			local after = o.out - 0.18 * i
			if i == 1 then -- друг и так сидит лицом к камере
				m.look = 2.6 * (clamp((after - 0.1) / 0.28, 0, 1) - clamp((after - 1.7) / 0.35, 0, 1))
			end
			if after > 0.3 and not m.nosed then
				m.nosed = 0
				Sound.play("pop", 1.2 + 0.2 * i)
			end
		end
		if m.nosed then
			m.nosed += dt
		end
		local k = 1.02 * grow
		local wob = 0.05 * sin(bed * 9 + i * 2)
		put(m.body, chest * CF(0, -0.15, 0) * A(wob, 0, wob), k)
		local at = head * A(0, m.look, wob * 1.4)
		put(m.head, at, k)
		put(m.nose, at * CF(0, -0.02, -1.12), if m.nosed then back(m.nosed / 0.22) else 0.02)
		m.nose.part.Transparency = if m.nosed then 0 else 1
	end
end

-- Каждый кадр после упряжки. Развилка с вопросом ищется впереди сама.
function AskView.update(dt: number, s: Sim.State, party: any)
	clock += dt
	local o = scene
	if o and (s.d > o.f.to or s.d < o.f.from - SEEN - 50) then
		clear(o, party)
		scene, o = nil, nil
	end
	if not o and Fork.ASK and not s.race then
		local f = Track.forkOver(s.seed, s.d, s.d + SEEN)
		if f and f.ask then
			o = build(f)
			scene = o
		end
	end
	fly(dt, party, s.v)
	AskWood.blots(dt, s, o ~= nil)
	if not o then
		return
	end
	local a = (s :: any).ask
	local cam = Env.camera().CFrame.Position
	-- Ворота у самой камеры гаснут.
	local gap = o.gate - Path.near(cam)
	local dim = clamp((26 - gap) / 10, 0, 1)
	if dim ~= o.dim then
		o.dim = dim
		for _, model in o.sign do
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = dim
				end
			end
		end
	end
	if #o.puffs > 0 then
		local at = party.frame.Position
		part(o, dt, if a then s.d + (party.front or 40) else -1, at + V3(0, 4, 0), s.d)
	end
	if o.wood then
		o.wood:step(dt, s, party, a, AskView.riders())
	end
	if a and #o.tufts > 0 then
		sink(o, dt, s, party, if o.wood then trample(o, s, party) elseif a.what == Ask.WOE then wade(o, dt, s, party, a) else {})
	end
	-- Собранное золото горкой растёт на корме перед другом, там его видно. После дороги ещё пару секунд едет.
	if o.pile then
		if not a then
			o.left += dt
		end
		local full = if a then (a.row / Ask.PILE.rows + o.bonus) elseif o.left < 2.6 then 1 + o.bonus else 0
		local step = min(dt, 1 / 30)
		o.heapV += ((full - o.heap) * 150 - o.heapV * 13) * step
		o.heap = max(0, o.heap + o.heapV * step)
		if o.left > 2.6 and o.heap < 0.05 then
			drop(o.pile)
			o.pile = nil
		else
			local k = max(0.02, 0.35 + 0.65 * o.heap) * min(1, o.heap * 6)
			put(o.pile, party:hindFrame() * CF(0, -1.7, 1.1), k)
		end
	end
	if party.prize then
		-- Друг дважды подбрасывает пригоршню (позы: Sway.driver и PairView). Монеты вылетают вместе с руками.
		local was: number = party.prize
		party.prize = if was < 2.7 then was + dt else nil
		for i = 0, 1 do
			local when = 1.04 + 0.95 * i
			if was < when and was + dt >= when then
				for _ = 1, 5 do
					toss((party:hindFrame() * CF(0, 3.4, 0.6)).Position, party.frame.LookVector * s.v + V3((math.random() - 0.5) * 15, 27 + math.random() * 9, (math.random() - 0.5) * 7), party.frame.Position.Y + 1)
				end
				o.heapV -= 2.5
				Sound.play("coin", 1.5)
			end
		end
	end
	if o.egg and not o.egg:step(dt, s, party) then
		o.egg:destroy(party)
		o.egg = nil
	end
	if a or o.chest and o.chest.t then
		treasure(o, dt, s, party, s.d + (party.front or 40))
	end
	if o.bed then
		o.bed += dt
		if o.out then
			o.out += dt
			if not o.shook and (o.out > 0.9 and s.y > 0.6 or o.out > SHAKE) then
				shake(o, party, s.v)
			end
		end
		dress(o, dt, o.bed)
	end
end
return AskView
