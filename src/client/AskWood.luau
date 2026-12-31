--!strict
-- Малинник: неприятность дороги с вопросом в лесу (Ask.BUSH). Дорога заросла, по бокам стоят кусты с ягодами, и звери трижды тянут к ним сани, вожаки первыми.
-- Крайний в паре рвёт куст мордой, дальний ловит на лету то, что оттуда летит. Каюр откинулся и держит вожжи, друг ест, что долетело до него.
-- Оттащили: головы дёрнуло назад, в зубах ветка, её дожёвывают на бегу. За кустами все по очереди икают, а морды остаются лиловыми до конца леса.
local Players = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ask = require(Players:WaitForChild("Ask"))
local Fork = require(Players:WaitForChild("Fork"))
local Sim = require(Players:WaitForChild("Sim"))
local Fx = require(script.Parent.Fx)
local Man = require(script.Parent.SnowMan)
local Muzzle = require(script.Parent.Muzzle)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local TrackView = require(script.Parent.TrackView)

local AskWood = {}
AskWood.__index = AskWood
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, exp, min, max, abs, clamp = math.sin, math.pi, math.exp, math.min, math.max, math.abs, math.clamp
local LIME, LEAF, JUICE, JUICE2 = Color3.fromHex("BCE64A"), Color3.fromHex("46A84A"), Color3.fromHex("A92AD2"), Color3.fromHex("D77BF5")
local HEDGE = 28.5 -- где стоят кусты
local FACE = 23.5 -- где у них ягоды
local BRIM = 21.7 -- дальше бок зверя не заходит: в кусте только морда
local TURN = 6.5 -- быстрее голова не поворачивается, радиан в секунду
local BITE = 0.36 -- один укус, с
local SOON = 0.4 -- за столько секунд до рывка звери поворачивают головы

local function back(u: number): number -- с перелётом в конце
	u = clamp(u, 0, 1) - 1
	return 1 + 2.7 * u * u * u + 1.7 * u * u
end

-- Предмет из одной детали.
type Bit = { part: BasePart, rest: CFrame, size: Vector3 }
local function bit(id: string, shade: boolean?): Bit
	local part = Rig.static(id, nil, CFrame.identity, nil, Rig.root):FindFirstChildWhichIsA("BasePart") :: BasePart
	part.CastShadow = shade == true
	return { part = part, rest = part.CFrame, size = part.Size }
end
local function put(b: Bit, at: CFrame, k: number)
	b.part.Size = b.size * max(k, 0.02)
	table.insert(Rig.moveParts, b.part)
	table.insert(Rig.moveFrames, at * CF(b.rest.Position * k) * b.rest.Rotation)
end
local function drop(b: Bit)
	if b.part.Parent then
		(b.part.Parent :: Instance):Destroy()
	end
end

type Bush = { b: Bit, d: number, side: number, at: CFrame, k: number, bend: number, bendV: number, want: number }
type Pet = { mouth: any, tall: number, eat: number, pull: number, pullV: number, t: number, bites: number, sprig: { b: Bit, t: number, k: number }?, hic: number?, side: number, look: Vector3? }
type Snack = { b: Bit, from: Vector3, t: number, to: number } -- to: какому зверю, 0: другу
export type Wood = typeof(setmetatable({} :: { f: Fork.Fork, hedge: { Bush }, pets: { Pet }, snacks: { Snack }, heave: number, heaveV: number, side: number, since: number, out: number?, belch: number, fed: boolean, sway: number, t: number, lens: number }, AskWood))

-- Пятна живут дольше самой дороги, поэтому лежат отдельно. at: куда и как лечь в осях кости или головы человека.
type Blot = { b: Bit, rig: any, bone: string, who: Model?, at: CFrame, r: number, t: number, gone: number? }
local blots: { Blot } = {}
local left = 0 -- сколько ещё держатся после дороги

local function road(f: Fork.Fork, d: number, x: number, y: number): CFrame
	return Path.frame(d, x, y, nil, f.ask)
end
local function mouthAt(p: any, m: any): CFrame -- губы зверя в мире, -Z вперёд
	local at = m.at
	return p.rig:node(m.bone) * CF(V3(at[1], at[2], at[3]) * p.rig.scale)
end

-- Очередное пятно на морде: сок ложится по одному, с каждым укусом.
local function stain(p: any, w: Pet)
	w.bites += 1
	for _, head in w.mouth do
		local spot = head[w.bites]
		if spot and w.bites <= (if TrackView.small then 3 else 6) then
			local at, n = V3(spot[2], spot[3], spot[4]) * p.rig.scale, V3(spot[5], spot[6], spot[7]).Unit
			local down = V3(0, -1, 0) - n * -n.Y
			down = if down.Magnitude > 0.05 then down.Unit else (V3(0, 0, 1) - n * n.Z).Unit
			table.insert(blots, { b = bit("ask2_blot"), rig = p.rig, bone = spot[1], who = nil, at = CFrame.lookAt(at, at + down, n), r = clamp(1.1 * spot[8] * p.rig.scale, 0.18, 1.8), t = 0, gone = nil })
		end
	end
end
-- Просмотр: измазать морду целиком.
function AskWood.paint(rig: any)
	local w: any = { mouth = (Muzzle :: any)[rig.id], bites = 0 }
	for _ = 1, 6 do
		stain({ rig = rig }, w)
	end
	for _, q in blots do
		q.t = 1
	end
end
local function smear(who: Model)
	local head = who:FindFirstChild("Head") :: BasePart?
	if head then
		local z = -min(0.62, head.Size.Z / 2) - 0.01
		for i, v in { V3(0.02, -0.3, 0.34), V3(-0.3, -0.12, 0.2), V3(0.34, -0.22, 0.17) } do
			local at = V3(v.X, v.Y, z)
			table.insert(blots, { b = bit("ask2_blot"), rig = nil, bone = "", who = who, at = CFrame.lookAt(at, at - Vector3.yAxis, V3(0, 0, -1)), r = v.Z, t = -0.12 * i, gone = nil })
		end
	end
end
-- Каждый кадр, есть дорога или нет.
function AskWood.blots(dt: number, s: Sim.State, on: boolean)
	if #blots == 0 then
		return
	end
	left = if on then 40 else left - dt
	local wipe = s.zone ~= 2 or left < 0
	for i = #blots, 1, -1 do
		local q = blots[i]
		q.t += dt
		local head = q.who and q.who:FindFirstChild("Head") :: BasePart?
		if wipe then
			q.gone = (q.gone or 0) + dt
		end
		local model: Model = q.who or q.rig.model
		if (q.gone or 0) > 0.5 or not model.Parent or q.who and not head then
			drop(q.b)
			table.remove(blots, i)
			continue
		end
		put(q.b, (if head then head.CFrame else q.rig:node(q.bone)) * q.at, q.r * back(q.t / 0.22) * (1 - clamp((q.gone or 0) / 0.5, 0, 1)))
	end
end
function AskWood.wash()
	for _, q in blots do
		drop(q.b)
	end
	table.clear(blots)
end

function AskWood.new(f: Fork.Fork, a: Ask.Ask, party: any): Wood
	local small = TrackView.small
	local self: Wood = setmetatable({ f = f, hedge = {}, pets = {}, snacks = {}, heave = 0, heaveV = 0, side = a.side, since = 9, out = nil, belch = 0, fed = false, sway = 0, t = 0, lens = 0 }, AskWood)
	local step, k = if small then 17 else 10.5, if small then 1.28 else 1
	local n = math.ceil((a.bed + 6 - a.out) / step)
	for i = 0, n do
		for side = -1, 1, 2 do
			local q = (sin(i * 12.9 + side * 4.1) * 437.5) % 1
			local d = a.out + (i + 0.25 * side) * step + 2 * (q - 0.5)
			local size = k * (0.92 + 0.22 * q)
			local b: Bush = { b = bit(if (i + (if side > 0 then 1 else 0)) % 2 == 0 then "ask2_bush_a" else "ask2_bush_b", not small), d = d, side = side, at = road(f, d, side * (HEDGE + 1.5 * (q - 0.5) + 5 * (k - 1)), -0.4), k = size, bend = 0, bendV = 0, want = 0 }
			table.insert(self.hedge, b)
			put(b.b, b.at * A(0, side * pi / 2, 0), size)
		end
	end
	for _, p in party.pets do
		local mouth = (Muzzle :: any)[p.rig.id] or { { bone = "Head", at = { 0, 0, -1 }, wide = 1 } }
		table.insert(self.pets, { mouth = mouth, tall = 5, eat = 0, pull = 0, pullV = 0, t = 0, bites = 0, sprig = nil, hic = nil, side = 0, look = nil })
	end
	return self
end

function AskWood.destroy(self: Wood, party: any?)
	for _, b in self.hedge do
		drop(b.b)
	end
	for _, q in self.snacks do
		drop(q.b)
	end
	for _, w in self.pets do
		if w.sprig then
			drop(w.sprig.b)
		end
	end
	if party then
		party.heave, party.nibble, party.lens, party.calm, party.brim = nil, nil, nil, nil, nil
		for _, p in party.pets do
			p.pull, p.veer, p.mid = nil, nil, nil
			p.rig.anim.munch = nil
		end
	end
end

local function bits(at: CFrame, leaves: number, berries: number, power: number, floor: number)
	if leaves > 0 then
		Man.chunks(at.Position, leaves, power, 1.5, floor, nil, 40, { "ask2_leaf" })
	end
	if berries > 0 then
		Man.chunks(at.Position, berries, power, 1, floor, nil, 80, { "ask2_berry" })
	end
end

function AskWood.react(self: Wood, e: any, s: Sim.State, party: any)
	local small = TrackView.small
	if e.kind == "bed" then
		self.t = 1
		Sound.play("splat", 0.8)
		Sound.play("snow_shake", 0.8)
		Fx.shake(1.8)
		local at = party.frame * CF(0, 1, -party.length * 0.5)
		bits(at, if small then 5 else 10, 0, 24, party.frame.Position.Y)
		for side = -1, 1, 2 do
			Fx.burst(at * CF(side * 6, 0, 0), if small then 5 else 9, { color = LIME, color2 = LEAF, size = 2.6, life = 0.7, speed = 30, smoke = true, gravity = 26 })
		end
	elseif e.kind == "tug" then
		self.side, self.since = e.value, 0
		self.heaveV += 5
		party.tug = 0
		Sound.play("creak")
	elseif e.kind == "yank" then
		-- Рывок вожжами: кусты отпустило, у кого морда была в кусте, у того в зубах осталась ветка.
		self.since = 0
		self.heaveV -= 7
		party.tug, party.yank = 0, 0
		party.noseV += 1.2
		Sound.play("snap")
		Fx.shake(1.2)
		for i, p in party.pets do
			local w = self.pets[i]
			if w and w.eat > 0.3 and not w.sprig then
				w.sprig = { b = bit("ask2_cane", true), t = 0, k = 1 }
				w.pullV = -34
				while w.bites < 2 do
					stain(p, w)
				end
				bits(mouthAt(p, w.mouth[1]), if small then 2 else 4, if small then 0 else 1, 17, party.frame.Position.Y)
			end
		end
	elseif e.kind == "chew" then
		self.since = 0
		Sound.play("feed")
	elseif e.kind == "bed_out" then
		self.out = 0
		party.tug = 0
		Sound.play("snow_shake", 1.1)
		bits(party.frame * CF(0, 2, -4), if small then 4 else 8, 0, 26, party.frame.Position.Y)
		Fx.burst(party.frame * CF(0, 1, -4), if small then 7 else 12, { color = LIME, color2 = LEAF, size = 2.6, life = 0.7, speed = 32, smoke = true, gravity = 26 })
	end
end

-- Лиловый пузырь икоты.
local function hiccup(at: CFrame, k: number, high: number, run: Vector3) -- run: облачко чуть летит следом
	Fx.burst(at + run * 0.12, if TrackView.small then 6 else 11, { color = JUICE2, color2 = JUICE, size = 2.3 * k, life = 0.75, speed = 14, smoke = true, gravity = -6 })
	Sound.play("hic", high)
end

function AskWood.step(self: Wood, dt: number, s: Sim.State, party: any, a: Ask.Ask?, riders: { Model })
	local small = TrackView.small
	local ground = party.frame.Position.Y
	self.since += dt
	self.sway += dt
	local tugging = if a and not self.out then a.pull else nil
	-- Следующий рывок уже близко: морды и вожжи поворачиваются раньше саней.
	local soon = false
	if a and not tugging and not self.out and a.tug < #Ask.BUSH.tugs then
		soon = Ask.tug(a, a.tug + 1) - s.d < SOON * s.v
	end
	local turned = if soon and a then (if a.tug % 2 == 0 then a.side else -a.side) else self.side
	-- Сани: корму заносит, их валит к кустам, на рывке вожжами перекидывает обратно.
	for _ = 1, 2 do
		self.heaveV += (((if tugging then self.side else 0) - self.heave) * 60 - self.heaveV * 8) * dt / 2
		self.heave += self.heaveV * dt / 2
	end
	local h = self.heave
	local k = if a then clamp((s.d - a.out + 4) / 10, 0, 1) * clamp((a.bed - s.d) / 12, 0, 1) else 0
	party.wade = 0.45 * k
	-- Упряжка входит в кусты раньше саней.
	local thick = if a then clamp((s.d + (party.front or 30) - a.out + 14) / 14, 0, 1) * clamp((a.bed + 6 - s.d) / 12, 0, 1) else 0
	party.brim = if thick > 0 then BRIM + 9 * (1 - thick) else nil
	party.yaw = -0.17 * h
	party.calm = self.lens
	party.bank = -0.13 * h + 0.03 * k * sin(self.sway * 7)
	party.pitch = 0.025 * k * sin(self.sway * 9)
	party.heave = if tugging or soon or self.since < 0.55 and not self.out then { side = turned, pull = if tugging then clamp(self.since / 0.15, 0, 1) else 0, after = if tugging or soon then nil else self.since } else nil
	-- Камера ближе к зверям, пока они в кустах и пока икают.
	local close = if self.out then (if self.out < 1.7 then 1 else 0) elseif self.t > 0 then 1 else 0
	self.lens += (close - self.lens) * (1 - exp(-dt * 2.6))
	party.lens = if self.lens > 0.004 then { k = self.lens, side = clamp(h, -1, 1) } else nil
	if party.yank then
		party.yank = if party.yank < 0.7 then party.yank + dt else nil
	end

	local rows = #party.lines
	for i, p in party.pets do
		local w = self.pets[i]
		if not w then
			continue
		end
		local rig, anim = p.rig, p.rig.anim
		local mouth = mouthAt(p, w.mouth[1])
		local at = road(self.f, s.d + p.ahead, 0, 0)
		-- К другому кусту зверь идёт, только когда вернулся от первого: иначе тело перекинуло бы за один кадр.
		if w.side ~= turned and w.eat < 0.04 and abs(w.pull) < 0.3 then
			w.side = turned
		end
		local side: number = w.side
		local here = at:PointToObjectSpace(mouth.Position)
		local near = abs(p.lane) < 0.1 or p.lane * side > 0
		local late = (rows - p.row) * 0.06 -- вожаки первыми
		local on = tugging ~= nil and near and self.since > late and side == turned
		if w.eat < 0.05 and not on then
			w.tall += (clamp(here.Y, 1.5, 13) - w.tall) * min(1, dt * 6)
		end
		w.eat += ((if on then 1 else 0) - w.eat) * (1 - exp(-dt * (if on then 9 else 6)))
		-- Тянется, пока губы не дойдут до ягод: длинному и высокому хватает шеи, короткий отходит от верёвки сам.
		local want = 0
		if on then
			want = clamp(w.pull + FACE + (if w.tall > 8 then 1.6 else 0) - here.X * side - (p.stuck or 0), 0, 6 + 4 * min(2, p.row)) -- stuck: упёрся в куст боком, дальше тянется одной шеей
		elseif tugging and self.since > late + 0.1 and side == turned then -- дальний в паре подтягивается следом
			local pal = if p.lane > 0 then self.pets[i - 1] else self.pets[i + 1]
			want = if pal then 0.6 * pal.pull else 0
		end
		for _ = 1, 2 do
			w.pullV += ((want - w.pull) * (if tugging then 110 else 90) - w.pullV * (if tugging then 17 else 11)) * dt / 2
			w.pull += w.pullV * dt / 2
		end
		w.t += dt
		local bite = (w.t + i * 0.13) % BITE / BITE -- укус: ткнулся, рванул на себя
		local dig = w.eat * (if bite < 0.35 then sin(pi * bite / 0.35) else -0.45 * sin(pi * (bite - 0.35) / 0.65))
		p.mid = Path.frame(s.d + p.ahead, 0, 0):PointToObjectSpace(at.Position).X -- дорога с вопросом отходит от трассы вбок
		p.pull = side * (w.pull + 0.9 * dig * min(1.6, rig.scale))
		p.veer = -side * 0.4 * w.eat * clamp(11 / rig.size.Z, 0.35, 1)
		local open = 0
		-- Взгляд. Крайний смотрит в куст, дальний на то, что летит к нему, остальные на ягоды рядом.
		local ahead = rig.size.Z * 0.35
		if on or soon or w.eat > 0.25 then
			local high = clamp(w.tall, 2.5, 11.5) + 1.3 * dig + 0.5 * sin(self.sway * 5 + i)
			anim.gaze = { at = (at * CF(side * (FACE + 6), high, -ahead)).Position, k = if on then 1 elseif soon then 0.55 else w.eat }
		end
		-- На выезде каждый виновато оглядывается на каюра лиловой мордой и икает.
		local sorry = if self.out then self.out - 0.45 - 0.24 * (rows - p.row) - (if p.lane > 0 then 0.12 else 0) else -9
		if sorry > -0.3 and sorry < 1.1 then
			anim.gaze = { at = (party.frame * CF(0, 5, -1)).Position, k = 1 }
		end
		if on then
			open = 0.15 + 0.55 * max(0, sin(2 * pi * bite))
			local touch = here.X * side > FACE - 3.4
			local was = (w.t - dt + i * 0.13) % BITE / BITE
			if touch and was < 0.35 and bite >= 0.35 then -- оторвал
				stain(p, w)
				if not small or (w.bites + i) % 2 == 0 then
					bits(mouth, if small then 1 else 2, 1, 13, ground)
					Fx.burst(mouth, 5, { color = JUICE2, color2 = JUICE, size = 1, life = 0.4, speed = 15, smoke = true, gravity = 40 })
				end
				Sound.play("chomp", (if w.bites % 2 == 0 then 1.25 else 1.1) - 0.02 * min(20, rig.height))
				-- Что оторвалось, летит дальнему в паре, а от последней пары другу.
				local to = if p.lane > 0 and party.pets[i - 1] and party.pets[i - 1].row == p.row then i - 1 elseif p.lane < 0 and party.pets[i + 1] and party.pets[i + 1].row == p.row then i + 1 else nil
				if p.row == 1 and riders[2] and not self.fed then
					self.fed = true
					to = 0
				end
				if to and #self.snacks < 5 then
					table.insert(self.snacks, { b = bit("ask2_berry", true), from = mouth.Position, t = 0, to = to })
				end
			end
		end
		-- Ветка в зубах: три укуса, и её нет.
		local g = w.sprig
		if g then
			g.t += dt
			local full = if g.t < 0.5 then 1 elseif g.t < 0.85 then 0.72 elseif g.t < 1.15 then 0.42 else 0
			g.k += (full - g.k) * (1 - exp(-dt * 26))
			open = 0.12 + 0.3 * max(0, sin(g.t * 17))
			for _, when in { 0.5, 0.85, 1.15 } do
				if g.t - dt < when and g.t >= when then
					Sound.play("chomp", 1.3)
					bits(mouth, if small then 1 else 2, 0, 9, ground)
					if when > 0.8 then
						stain(p, w)
					end
				end
			end
			if g.t > 1.3 then
				drop(g.b)
				w.sprig = nil
			else
				local size = clamp(0.095 * rig.height, 0.5, 1.5)
				put(g.b, mouth * CF(0, 0, 0.12 * size) * A(0, 0.12 * sin(g.t * 17), 0.1 * sin(g.t * 13)), size * g.k)
			end
		end
		-- Икота на выезде: подпрыгнул, рот открылся, пузырь.
		if self.out then
			if sorry >= 0 and sorry - dt < 0 and w.bites > 0 then
				hiccup(mouth, clamp(w.mouth[1].wide * rig.scale, 1.2, 3), 1.35 - 0.03 * min(18, rig.height), party.frame.LookVector * s.v)
				bits(mouth, 1, 1, 16, ground)
				w.hic = 0
			end
		end
		if w.hic then
			w.hic += dt
			local u = w.hic / 0.34
			p.lift = if u < 1 then (2 + 0.15 * min(10, rig.height)) * sin(pi * u) else nil
			p.nod = if u < 1 then 0.26 * sin(pi * u) else nil
			open = max(open, 0.7 * max(0, 1 - w.hic / 0.3))
			if u >= 1 then
				w.hic = nil
			end
		end
		anim.munch = if open > 0.01 then open else nil
	end

	-- Ягоды на лету. Дальний зверь поймал ртом, друг руками.
	for i = #self.snacks, 1, -1 do
		local q = self.snacks[i]
		q.t += dt / (if q.to == 0 then 0.62 else 0.42)
		local p, w = party.pets[q.to], self.pets[q.to]
		local goal: Vector3
		local friend = riders[2]
		local hand = friend and (friend:FindFirstChild("RightHand") or friend:FindFirstChild("Right Arm")) :: BasePart?
		if q.to == 0 then
			goal = if hand then hand.Position else (party:hindFrame() * CF(0, 3, 0)).Position
			party.nibble = party.nibble or { t = -0.62, side = self.side }
		else
			goal = mouthAt(p, w.mouth[1]).Position
			p.rig.anim.munch = 0.75
		end
		local u = min(q.t, 1)
		local now = q.from:Lerp(goal, u) + V3(0, (if q.to == 0 then 9 else 6) * 4 * u * (1 - u), 0)
		if q.to > 0 then
			p.rig.anim.gaze = { at = now, k = 0.9 }
		end
		if q.t >= 1 then
			drop(q.b)
			table.remove(self.snacks, i)
			Sound.play(if q.to == 0 then "pop" else "chomp", 1.4)
			if q.to > 0 then
				stain(p, w)
				Fx.burst(CF(goal), 4, { color = JUICE2, color2 = JUICE, size = 0.9, life = 0.35, speed = 12, smoke = true, gravity = 40 })
			end
		else
			put(q.b, CF(now) * A(q.t * 9, i, 0), 1.15)
		end
	end
	-- Взгляд переводит, а не щёлкает с куста на куст.
	for i, p in party.pets do
		local w, gaze = self.pets[i], p.rig.anim.gaze
		if w and gaze then
			local at = road(self.f, s.d + p.ahead, 0, 0)
			-- Взгляд ведёт по кругу через дорогу впереди: по прямой точка прошла бы сквозь самого зверя, и голова щёлкнула бы за кадр. look: угол, высота, даль.
			local own = at:PointToObjectSpace(p.rig.root.Position) * V3(1, 0, 1)
			local rel = at:PointToObjectSpace(gaze.at) - own
			local yaw = clamp(math.atan2(rel.X, -rel.Z), -2.3, 2.3)
			if w.look and abs(yaw) > 2 and abs(w.look.X) > 1 and yaw * w.look.X < 0 then
				yaw = -yaw -- на каюра за спиной смотрит через то же плечо
			end
			local goal = V3(yaw, rel.Y, max(6, (rel * V3(1, 0, 1)).Magnitude))
			local look = goal
			if w.look then
				local d = (goal - w.look) * (1 - exp(-dt * 11))
				look = w.look + V3(clamp(d.X, -TURN * dt, TURN * dt), d.Y, d.Z)
			end
			w.look = look
			gaze.at = (at * CF(own + V3(look.Z * sin(look.X), look.Y, -look.Z * math.cos(look.X)))).Position
		elseif w then
			w.look = nil
		end
	end
	-- Друг: поймал, съел, сок на щеках, в конце икнул последним и так, что подпрыгнули сани.
	local n = party.nibble
	if n then
		local was: number = n.t
		n.t += dt
		if was < 0.75 and n.t >= 0.75 and riders[2] then
			smear(riders[2])
			Sound.play("chomp", 1.5)
		end
		local last = if self.out then self.out - 0.9 - 0.24 * rows else -1
		if last >= 0 and not n.hic then
			n.hic = 0
			local head = riders[2] and riders[2]:FindFirstChild("Head") :: BasePart?
			if head then
				hiccup(head.CFrame * CF(0, -0.2, -1), 1, 0.95, party.frame.LookVector * s.v)
			end
			party.dipV -= 9
		elseif n.hic then
			n.hic += dt
		end
	end

	-- Кусты: их тянут зубами, потом они распрямляются и дрожат. Дальние стоят.
	for _, b in self.hedge do
		local want, close = 0, false
		if b.d > s.d - 40 and b.d < s.d + (party.front or 40) + 20 then
			for i, p in party.pets do
				local w = self.pets[i]
				local far = abs(s.d + p.ahead + p.rig.size.Z * 0.35 - b.d)
				if w and far < 10 and b.side == w.side and w.eat > 0.2 then
					local bite = (w.t + i * 0.13) % BITE / BITE
					want = max(want, w.eat * (1 - far / 10) * (0.1 + 0.16 * sin(pi * bite)))
				end
			end
			-- Борт саней раздвигает ветки.
			local rub = clamp((s.x * b.side - 12) / 6, 0, 1) * clamp(1 - abs(s.d - b.d) / 11, 0, 1)
			want -= 0.2 * rub
			close = true
		end
		if close or abs(b.bend) > 0.002 or abs(b.bendV) > 0.01 then
			for _ = 1, 2 do
				b.bendV += ((want - b.bend) * 190 - b.bendV * 7) * dt / 2
				b.bend += b.bendV * dt / 2
			end
			put(b.b, b.at * A(0, 0, b.side * b.bend) * A(0, b.side * pi / 2, 0), b.k)
		end
	end
	if self.out then
		self.out += dt
	end
end

return AskWood
