--!strict
-- Дорога с вопросом (Ask): ворота с тремя досками над развилкой, туча поперёк дороги и то, что за ней.
-- Что там, экран узнаёт от сервера после въезда, и до ответа ничего не строит: сквозь тучу и сверху подсмотреть нечего.
-- Мир snow. Повезло: гора монет во всю дорогу. Не повезло: дорогу завалило пухом, сани вязнут, звери скачут сквозь него, а люди выезжают снеговиками.
local Players = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ask = require(Players:WaitForChild("Ask"))
local Balance = require(Players:WaitForChild("Balance"))
local Fork = require(Players:WaitForChild("Fork"))
local Sim = require(Players:WaitForChild("Sim"))
local Track = require(Players:WaitForChild("Track"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Man = require(script.Parent.SnowMan)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local AskView = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, exp, min, max, abs, clamp = math.sin, math.cos, math.pi, math.exp, math.min, math.max, math.abs, math.clamp
local WHITE, SHADE, GOLD, AMBER = Color3.fromHex("F6FAFF"), Color3.fromHex("C2DCF8"), Color3.fromHex("FFD23F"), Color3.fromHex("FFF3B0")
local SEEN = 620 -- за сколько до развилки строить ворота и тучу
local CELL = 13 -- клок пуха и куча монет одного размера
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
		b.part.CFrame = at * CF(b.rest.Position * s) * b.rest.Rotation
	else
		b.part.CFrame = at * b.rest
	end
end
local function drop(b: Bit)
	if b.part.Parent then
		(b.part.Parent :: Instance):Destroy()
	end
end

type Puff = { b: Bit, d: number, x: number, y: number, turn: CFrame, seed: number, t: number?, way: Vector3, at: CFrame }
type Tuft = { b: Bit, d: number, x: number, at: CFrame, top: number, y: number, v: number, side: number, rest: number, gone: number?, gold: boolean }
type Coin = { b: Bit, at: Vector3, v: Vector3, spin: number, t: number, floor: number, take: number }
type Man3 = { head: Bit, body: Bit, nose: Bit, who: Model, on: number, nosed: number?, look: number }
type Scene = {
	f: Fork.Fork, gate: number, sign: { Model }, dim: number, puffs: { Puff }, tufts: { Tuft }, men: { Man3 },
	what: number?, t: number, bed: number?, out: number?, shook: boolean, hop: number, air: boolean, spray: number, bound: number,
}
local scene: Scene? = nil
local coins: { Coin } = {}
local spare: { Bit } = {}
local answer: number? = nil

-- Ответ сервера и то, что с ним уходит в ленту.
function AskView.told(what: number)
	answer = what
end
function AskView.cue(s: Sim.State): number?
	local a = (s :: any).ask
	if answer and a and not a.what then
		local out = Ask.MARK + answer
		answer = nil
		return out
	end
	return nil
end

local function road(f: Fork.Fork, d: number, x: number, y: number): CFrame
	return Path.frame(d, x, y, nil, f.ask)
end

-- Ворота стоят перед тем местом, где дороги расходятся: доска висит над той полосой, с которой на неё едут.
local function gates(o: Scene)
	local base = Path.frame(o.gate, 0, 0, true, 0)
	table.insert(o.sign, Rig.static("ask_gate", nil, base, nil, Rig.root))
	for side = -1, 1 do
		local id = if side == 0 then "ask_way" elseif side == o.f.ask then "ask_what" else "ask_coin"
		table.insert(o.sign, Rig.static(id, nil, base * CF(side * 31, 20.4, 0), nil, Rig.root))
	end
end
-- Туча: три слоя вразбежку, выше камеры. Стоит только на дороге с вопросом.
local function storm(o: Scene)
	local f = o.f
	local pace = Balance.paceAt(f.from)
	local from = f.at + pace * Ask.VEIL
	local deep = pace * (Ask.OUT - Ask.VEIL)
	for layer = 0, 2 do
		local d = from + deep * (0.28 + 0.2 * layer)
		for row = 0, 3 do
			for i = -3, 3 do
				local a, b = noise(layer * 9 + row, i + 4), noise(i, layer * 5 + row * 3 + 2)
				local x, y = (i + (if (row + layer) % 2 == 0 then 0 else 0.5)) * 10.5 + (a - 0.5) * 3, 3 + row * 9 + (b - 0.5) * 3 - 0.35 * abs(i) * row
				if abs(x) > 36 then
					continue
				end
				local at = road(f, d + (a - 0.5) * 8, x, y)
				table.insert(o.puffs, {
					b = bit(if (i + row) % 2 == 0 then "ask1_cloud_a" else "ask1_cloud_b", 0.92 + 0.25 * b), d = d, x = x, y = y, at = at,
					turn = A((a - 0.5) * 0.5, b * 6.3, (b - 0.5) * 0.5), seed = a * 6.3, t = nil, way = V3(),
				})
			end
		end
	end
end

local function build(f: Fork.Fork): Scene
	local o: Scene = { f = f, gate = f.at + Balance.paceAt(f.from) * 0.2, sign = {}, dim = 0, puffs = {}, tufts = {}, men = {}, what = nil, t = 0, bed = nil, out = nil, shook = false, hop = 9, air = false, spray = 0, bound = 0 }
	gates(o)
	storm(o)
	return o
end
local function shed(m: Man3)
	drop(m.head)
	drop(m.body)
	drop(m.nose)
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
	if party then
		party.pitch, party.bank = 0, 0
		for _, p in party.pets do
			p.lift, p.nod, p.speed = nil, nil, nil
		end
	end
end
function AskView.clear()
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

-- За тучей. Клоки и кучи стоят сеткой, крайние заходят под вал.
local function fill(o: Scene, a: Ask.Ask)
	local f, gold = o.f, a.what == Ask.HEAP
	local from = if gold then Ask.row(a, 1) - 4 else a.out - 6
	local to = if gold then Ask.row(a, Ask.PILE.rows) + 8 else a.bed - 2
	local rows = math.ceil((to - from) / (CELL * 0.86))
	for i = 0, rows do
		local u = i / rows
		for k = -2, 2 do
			local q, w = noise(i * 3 + 1, k + 5), noise(k * 7, i + 2)
			local d, x = from + (to - from) * u + (q - 0.5) * 4, k * 11.6 + (w - 0.5) * 3 + (if i % 2 == 0 then 1.6 else -1.6)
			-- Гора выше к середине, край у пуха пологий.
			local top = if gold then 7.6 * sin(pi * clamp(u * 0.86 + 0.1, 0, 1)) * (1 - 0.18 * k * k) - 0.8 else -2.6 * max(0, 1 - i / 1.4) - 3.4 * max(0, 1 - (rows - i) / 1.6) + (q - 0.5) * 1.5
			local id = if gold then (if (i + k) % 2 == 0 then "ask1_gold_a" else "ask1_gold_b") else ({ "ask1_tuft_a", "ask1_tuft_b", "ask1_tuft_c" })[1 + (i * 2 + k + 2) % 3]
			table.insert(o.tufts, { b = bit(id, if gold then 1.06 else 1.08, gold), d = d, x = x, at = road(f, d, x, 0) * A(0, w * 6.3, 0), top = top, y = top, v = 0, side = 0, rest = top, gone = nil, gold = gold })
		end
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
local function fly(dt: number, party: any)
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
			c.at = c.at:Lerp(seat, 1 - (1 - u) ^ (dt * 30))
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
		fill(o, (s :: any).ask)
	elseif e.kind == "bed" then
		o.bed = 0
		Sound.play("land", 0.6)
		Fx.shake(2.4)
		local at = party.frame * CF(0, 1, -party.length * 0.5)
		for side = -1, 1 do
			Fx.burst(at * CF(side * 7, 0, 0), 22, { color = WHITE, color2 = SHADE, size = 3.4, life = 0.9, speed = 38, smoke = true, gravity = 30 })
		end
		Man.chunks(at.Position, 10, 30, 1.8, party.frame.Position.Y)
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
		Fx.shake(0.7)
	end
end

-- Туча расступается перед упряжкой, а рядом с камерой редеет сама.
local function part(o: Scene, dt: number, clock: number, front: number, body: Vector3, eye: Vector3)
	for i = #o.puffs, 1, -1 do
		local p = o.puffs[i]
		local home = p.at.Position + V3(0.7 * sin(clock * 0.9 + p.seed), 0.8 * sin(clock * 1.2 + 2 * p.seed), 0)
		if not p.t then
			local near = front > p.d - 5 and (home - body) * V3(1, 1, 0)
			if near and near.Magnitude < 19 or (home - eye).Magnitude < 24 then
				p.t = 0
				local from = if near and near.Magnitude < 19 then body - V3(0, 4, 0) else eye - V3(0, 6, 0)
				local way = (home - from) * V3(1, 1, 0.15)
				p.way = (if way.Magnitude > 0.1 then way.Unit else V3(0, 1, 0)) * (30 + 14 * p.seed / 6)
				if i % 3 == 0 then
					Fx.burst(CF(home), 7, { color = WHITE, color2 = SHADE, size = 3.4, life = 0.7, speed = 20, smoke = true, gravity = 4 })
				end
			end
		end
		local size, turn = 1 + 0.03 * sin(clock * 1.6 + p.seed), p.turn
		if p.t then
			local t = p.t + dt
			p.t = t
			home += p.way * (1 - exp(-3.2 * t)) / 2.2 * 1.5
			turn *= A(t * 2, 0, t * 1.6 * (if p.x > 0 then -1 else 1))
			size *= 1 - clamp(t / 0.62, 0, 1) ^ 2.2
			if t > 0.62 then
				drop(p.b)
				table.remove(o.puffs, i)
				continue
			end
		end
		put(p.b, CF(home) * p.at.Rotation * turn, size)
	end
end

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
				local many = if far < 16 then 4 elseif far < 28 then 2 else 0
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
				local want = -9.5 + 8.5 * far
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
		for k, foot in feet do
			local far = ((foot - at) * V3(1, 0, 1)).Magnitude
			if far < 13 then
				press = max(press, clamp((13 - far) / 7, 0, 1) * clamp(1 - party.pets[k].lift / 5, 0, 1) * 0.72)
			end
		end
		if p.d < d - half and abs(p.x - s.x) < 13 then
			p.rest = min(p.rest, p.top - 3.4 * clamp((13 - abs(p.x - s.x)) / 6, 0, 1)) -- борозда
		end
		local want = p.rest - 4.3 * press + 1.3 * swell
		for _ = 1, 2 do
			p.v += ((want - p.y) * 150 - p.v * 15) * dt / 2
			p.y += p.v * dt / 2
		end
		p.side += (math.sign(p.x - s.x) * 1.6 * press - p.side) * (1 - exp(-dt * 7))
		put(p.b, p.at * A(0.05 * p.v / 10, 0, 0) + p.at.RightVector * 0 + V3(p.side, p.y, 0))
	end
end

-- Звери скачут сквозь пух дугами: вынырнул, показался весь, нырнул по грудь. Ряды вразнобой.
local function wade(o: Scene, dt: number, s: Sim.State, party: any, a: any): { Vector3 }
	local feet: { Vector3 } = {}
	o.bound += dt * 8.6
	o.spray -= dt
	local spray = o.spray <= 0
	if spray then
		o.spray = 0.09
	end
	for i, p in party.pets do
		local ahead = s.d + p.ahead
		local k = clamp((ahead - a.out + 6) / 14, 0, 1) * clamp((a.bed + 4 - ahead) / 16, 0, 1)
		local ph = o.bound + p.row * 1.9 + (if p.lane > 0 then 2.4 else 0)
		local u = sin(ph)
		p.lift = k * (0.4 + 4.6 * max(0, u) ^ 1.2)
		p.nod = k * 0.3 * cos(ph)
		p.speed = if k > 0.05 then max(s.v, 95) else nil
		local at = road(o.f, ahead, p.x, 0).Position
		table.insert(feet, at)
		-- Нырнул: снег фонтаном.
		local was = sin(ph - dt * 8.6)
		if k > 0.4 and was > 0.05 and u <= 0.05 then
			Fx.burst(CF(at + V3(0, 3, 0)), 9, { color = WHITE, color2 = SHADE, size = 2.6, life = 0.7, speed = 30, smoke = true, gravity = 34 })
		end
	end
	-- Сани переваливаются, как лодка, и толкают перед собой вал.
	local k = clamp((s.d - a.out + 4) / 10, 0, 1) * clamp((a.bed - s.d) / 12, 0, 1)
	party.pitch = k * (0.075 * sin(o.bound * 0.62) + 0.03)
	party.bank = k * 0.075 * sin(o.bound * 0.41 + 1)
	if spray and k > 0.3 and s.y < 1.5 then
		for side = -1, 1, 2 do
			Fx.burst(party.frame * CF(side * 4.6, 1.6, -party.sled.size.Z * 0.35) * A(-0.5, 0, -side * 0.9), 3, { color = WHITE, color2 = SHADE, size = 2.2, life = 0.55, speed = 22, spread = 28, smoke = true, gravity = 24 })
		end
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
			m.look = 2.5 * (clamp((after - 0.1) / 0.28, 0, 1) - clamp((after - 1.7) / 0.35, 0, 1)) * (if i % 2 == 0 then -1 else 1)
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

local clock = 0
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
	fly(dt, party)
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
		part(o, dt, clock, if a then s.d + (party.front or 40) else -1, at + V3(0, 6, 0), cam)
	end
	if a and #o.tufts > 0 then
		sink(o, dt, s, party, if a.what == Ask.WOE then wade(o, dt, s, party, a) else {})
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
