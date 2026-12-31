--!strict
-- Счастливое яйцо на дороге с вопросом. Стоит за тучей, замечает упряжку, подпрыгивает и удирает вразвалку с полосы на полосу, оглядывается,
-- выдыхается и на обгоне прыгает вбок, прямо каюру в руку. Тот поднимает его за макушку, оно брыкается, и летит на корму к другу.
-- Само яйцо выдаёт Sim (событие lucky) в ту же секунду, когда рука его схватила. Походка и ноги: LuckyEgg, поза каюра: Sway, друга: PairView.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ask = require(Shared:WaitForChild("Ask"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Fork = require(Shared:WaitForChild("Fork"))
local Sim = require(Shared:WaitForChild("Sim"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local LuckyEgg = require(script.Parent.LuckyEgg)
local Make = require(script.Parent.Make)
local Move = require(script.Parent.SnowMove)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local TrackView = require(script.Parent.TrackView)

local AskEgg = {}
AskEgg.__index = AskEgg
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, exp, min, max, clamp = math.sin, math.pi, math.exp, math.min, math.max, math.clamp
local WHITE, SHADE, GOLD, AMBER = Color3.fromHex("F6FAFF"), Color3.fromHex("C2DCF8"), Color3.fromHex("FFD23F"), Color3.fromHex("FFF3B0")

-- Во сколько раз больше лепки: вдали крупное, чтобы читалось поверх упряжки, к руке подлетает уже по руке. TOP: за что держат, макушка.
local BIG, HAND = 1.42, 0.82
local TOP = 7.6 * HAND
-- Секунды до руки: заметило, прыгнуло, побежало.
local SEE, HOP, RUN = 3.3, 2.86, 2.3
-- После руки: подняло над собой, бросил назад, село на корму, нырнуло в сани (DIVE: сколько ныряет).
local UP, THROW, LAND, GONE, DIVE = 0.55, 1.75, 2.15, 4.4, 0.62

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Кривая через две точки с заданными скоростями. T убывает от a до b.
local function curve(T: number, a: number, b: number, xa: number, xb: number, va: number, vb: number): number
	local h = a - b
	local u = clamp((a - T) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	return xa * (2 * u3 - 3 * u2 + 1) - va * h * (u3 - 2 * u2 + u) + xb * (3 * u2 - 2 * u3) - vb * h * (u3 - u2)
end

-- Насколько яйцо впереди каюра, studs, за T секунд до руки. pace: ход саней, near: где рука.
local function gap(T: number, pace: number, front: number, near: number): number
	local far = front + 68 -- тут прыгнуло
	if T >= HOP then
		return far + (T - HOP) * pace
	elseif T >= RUN then
		return curve(T, HOP, RUN, far, front + 44, pace, 14)
	elseif T >= 1.25 then
		return curve(T, RUN, 1.25, front + 44, front + 36, 14, 12)
	end
	return curve(T, 1.25, 0, front + 36, near, 12, 0.6 * pace)
end

export type Egg = typeof(setmetatable({} :: {
	f: Fork.Fork, rig: Rig.Rig, egg: LuckyEgg.Egg, beam: BasePart, side: number, u: number, got: boolean, ghost: Vector3, yaw: number, last: Vector3?, slack: Vector3?, x: number, puff: number, at: CFrame, from: CFrame?, sat: boolean, glow: number, size: number, out: number,
}, AskEgg))

function AskEgg.new(f: Fork.Fork): Egg
	local id = Eggs.lucky(f.zone)
	local rig = Rig.new(id, Rig.tall(id) * BIG)
	rig.model.Parent = Rig.root
	local beam = Make.part(V3(70, 2.6, 2.6), CF(0, -900, 0), Color3.fromHex(Eggs.eggs[id].spot), Rig.root, Enum.Material.Neon, Enum.PartType.Cylinder)
	beam.Transparency, beam.CastShadow = 0.72, false
	return setmetatable({
		f = f, rig = rig, egg = LuckyEgg.from(rig), beam = beam, side = 1, u = -9, got = false, ghost = V3(), yaw = 0, last = nil :: Vector3?, slack = nil :: Vector3?, x = 0, puff = 0,
		at = CFrame.identity, from = nil :: CFrame?, sat = false, glow = 1, size = BIG, out = 0,
	}, AskEgg)
end
function AskEgg.destroy(self: Egg, party: any?)
	self.rig:destroy()
	self.beam:Destroy()
	if party then
		party.grab = nil
	end
end

-- Ставит модель. at: точка земли под яйцом. move: на сколько оно сдвинулось само (бег земли под ним при такой скорости не виден, и шаг считается от спокойной).
function AskEgg.put(self: Egg, dt: number, at: CFrame, move: Vector3)
	self.ghost += move / self.size
	self.egg:step(dt, CF(self.ghost) * A(0, self.yaw, 0))
	self.egg:apply(self.rig)
	self.at = at
	self.rig:place(at * A(0, self.yaw, 0))
end

-- Само оно садится полсекунды: на столько его ещё опустить, чтобы днище легло на корму сразу.
local function low(self: Egg): number
	return clamp(LuckyEgg.LIFT + self.egg.y.x, 0, LuckyEgg.LIFT) * HAND
end

-- Каюр только что принял позу: рука на своём месте, яйцо висит на ней.
local function held(self: Egg, dt: number, party: any, who: Model)
	local u = self.u
	local hand = Move.hand(who, if self.side < 0 then "Left" else "Right")
	if not hand or not self.got or self.sat then
		return
	end
	local face = party.frame.Rotation
	local spot = CF(hand - face.UpVector * TOP) * face
	if u > THROW then
		-- Перелетает через каюра на корму.
		local from = self.from or party.frame:ToObjectSpace(spot)
		self.from = from
		local q = clamp((u - THROW) / (LAND - THROW), 0, 1)
		local to = AskEgg.seat(party)
		spot = party.frame * CF(from.Position:Lerp(to.Position, q) + V3(0, 9 * q * (1 - q) - low(self) * q, 0))
		if q >= 1 then
			self.sat = true
			party.dipV -= 5
			Sound.play("land", 1.5, 0.5)
			Fx.burst(party.frame * CF(to.Position), 10, { color = GOLD, color2 = AMBER, size = 1.4, life = 0.5, speed = 18, gravity = 30, glow = 0.4 })
		elseif q > 0.05 then
			self.egg:act("sit")
		end
	end
	-- Рука сомкнулась не точно там, где оно пробегало: остаток тает за десятую секунды.
	local slack = self.slack or party.frame:PointToObjectSpace(self.at.Position) - party.frame:PointToObjectSpace(spot.Position)
	self.slack = slack * exp(-dt * 16)
	spot += party.frame:VectorToWorldSpace(slack)
	local rel = party.frame:PointToObjectSpace(spot.Position)
	local move = if self.last then rel - self.last else V3()
	self.last = rel
	self:put(dt, spot, move)
end
function AskEgg.seat(party: any): CFrame
	return CF(party.hind + V3(0, -2.2, 2.3))
end

function AskEgg.caught(self: Egg, party: any)
	self.got, self.u = true, 0
	self.last = nil
	self.egg:act("caught")
	self.egg.pitch.v += 5 -- его дёрнуло вслед за санями
	Sound.play("egg")
	Sound.play("sparkle")
	Fx.shake(1.2)
	Fx.burst(CF((self.at * CF(0, TOP * 0.6, 0)).Position) + party.frame.LookVector * 2, 24, { color = GOLD, color2 = AMBER, size = 2.2, life = 0.7, speed = 34, glow = 0.5 })
end

-- Сколько места занимает упряжка от середины саней в сторону w, считая хвосты и само яйцо.
local function wide(party: any, s: Sim.State, w: number): number
	local out = 0
	for _, pet in party.pets do
		out = max(out, w * (pet.x + pet.lane - s.x) + (pet.rig.full or pet.rig.size).X / 2)
	end
	return out + 2.6 * BIG + 2
end

-- Возвращает false, когда всё кончилось.
function AskEgg.step(self: Egg, dt: number, s: Sim.State, party: any): boolean
	local a = (s :: any).ask
	if self.got then
		self.u += dt
	elseif a then
		self.u = -(Ask.nest(a) - s.d) / a.pace
	else
		return false
	end
	local u = self.u
	party.grab = { u = u, side = self.side, hand = function(who: Model, now: number)
		held(self, now, party, who)
	end }
	self.glow = clamp((-u - 0.75) / 0.5, 0, 1) -- столб гаснет раньше, чем яйцо поравняется со зверями
	if self.got then
		if self.sat then
			local k = clamp((u - GONE) / DIVE, 0, 1)
			local seat = AskEgg.seat(party)
			-- Сидит между друзьями, на кочках подпрыгивает вместе с санями. Потом приседает, подскакивает и ныряет в сани вниз макушкой.
			local spot = party.frame * seat * CF(0, -low(self), 0)
			if k > 0 then
				local q = max(0, (k - 0.2) / 0.8)
				local size = HAND * (1 - 0.75 * ease((k - 0.62) / 0.38))
				self.rig:resize(size / self.size)
				self.size = size
				local mid = TOP / 2 * size / HAND
				self.egg:act(if q > 0 then "caught" else "sit")
				spot *= CF(0, 17 * q - 18.5 * q * q - 0.7 * sin(pi * min(1, k / 0.2)) + mid, -2.4 * q) * A(-pi * ease((k - 0.25) / 0.45), 0, 0) * CF(0, -mid, 0)
			end
			self:put(dt, spot, V3())
			if k >= 1 then
				party.dipV -= 4
				Sound.play("pop", 1.3)
				Fx.burst(party.frame * seat * CF(0, 1.5, 0), 16, { color = GOLD, color2 = AMBER, size = 1.8, life = 0.6, speed = 24, glow = 0.5 })
				return false
			end
		end
	else
		local T = -u
		local front = party.front or 40
		local hand = party.seat.Z
		local d = s.d + gap(T, a.pace, front, -hand)
		-- Полосы: середина, рывок в одну сторону, рывок через всю дорогу в другую, мимо упряжки туда, где его ждёт рука.
		if T > HOP then -- с какой стороны упряжка уже и дороги хватает
			local room = function(way: number): number
				local out = wide(party, s, way)
				return -out - 50 * max(0, out - 25 + way * s.lane * 18)
			end
			self.side = if room(1) >= room(-1) then 1 else -1
		end
		local w = self.side
		local reach = s.x + w * (party.sled.size.X / 2 + 3)
		-- Обгоняет мимо самых широких зверей, а не сквозь них.
		if T > 1.3 then
			self.out = wide(party, s, w)
		end
		local pass = s.x + w * self.out
		local x = 0
		if T < HOP then
			x = -w * 15 * ease((HOP - 0.1 - T) / 0.5)
			x += (pass + w * 15) * ease((1.95 - T) / 0.6)
			x += w * 1.6 * sin(9 * (T - 1.35)) * ease((1.35 - T) / 0.1) * ease((T - 0.35) / 0.2)
			x += (reach - pass) * ease((0.34 - T) / 0.34)
		end
		x = clamp(x, -25, 25)
		local vx = if dt > 0 and self.last then (x - self.x) / dt else 0
		self.x = x
		self.last = V3(x, 0, 0)
		-- Поворачивается туда, куда бежит, и дважды оглядывается через плечо.
		local peek = sin(pi * clamp((2.3 - T) / 0.4, 0, 1)) - sin(pi * clamp((1.52 - T) / 0.36, 0, 1))
		local want = clamp(-vx / 60, -0.8, 0.8) + 1.9 * w * peek
		self.yaw += (want - self.yaw) * (1 - exp(-dt * 16))
		self.egg:act(if T > SEE then "stand" elseif T > RUN + 0.08 then "notice" else "run")
		-- На обгоне прыгает от упряжки вбок и попадает в руку.
		local y = 3.4 * sin(pi * clamp((0.36 - T) / 0.36, 0, 1))
		-- Ближе к камере оно и так кажется больше: пока летит к руке, становится ей по размеру.
		local size = BIG + (HAND - BIG) * ease((0.95 - T) / 0.9)
		self.rig:resize(size / self.size)
		self.size = size
		local at = Path.frame(d, x, y + (if s.y > 0.5 then s.y * ease(1 - T / 0.4) else 0), nil, self.f.ask)
		local speed = if T > HOP then 0 elseif T > RUN then 7 * (HOP - T) / (HOP - RUN) else 7.5
		self:put(dt, at, V3(vx * 0.12 * dt, 0, -speed * dt))
		self.puff -= dt
		if T < RUN and T > 0.3 and self.puff <= 0 then
			self.puff = if TrackView.small then 0.2 else 0.11
			Fx.burst(at * CF(0, 0.6, 1.5), 4, { color = WHITE, color2 = SHADE, size = 2, life = 0.5, speed = 15, smoke = true, gravity = 22 })
		end
	end
	local high = 35 * self.glow
	self.beam.Transparency = 1 - 0.28 * self.glow
	table.insert(Rig.moveParts, self.beam)
	table.insert(Rig.moveFrames, if self.glow > 0 then CF(self.at.Position + V3(0, high + 5, 0)) * A(0, 0, pi / 2) else CF(0, -900, 0))
	return true
end

-- Поза каюра. u: секунды от того, как рука схватила. Возвращает: рука (сколько вперёд, вбок, в локте), насколько она занята, взгляд, наклон спины, крен.
function AskEgg.driver(u: number, side: number): ({ number }, number, number, number, number, number)
	local reach = ease((u + 0.75) / 0.35)
	if u < 0 then -- тянется вбок к бегущему яйцу
		local go = ease((u + 0.16) / 0.16)
		return { 0.55 + 0.35 * go, 1.25, 0.25 - 0.15 * go }, reach, 0.9, 0.3, 0.32 * reach, 0
	elseif u < THROW then -- дёрнуло назад, потом держит за бортом на вытянутой руке и любуется, рука ходит в такт брыканию
		local up = ease((u - 0.1) / (UP - 0.1))
		return { 0.8 - 1.3 * sin(min(1, u / 0.26) * pi) - 0.55 * up, 1.25 + 0.5 * up + 0.07 * sin(u * 15) * up, 0.1 }, 1, 0.9, 0.3 - 0.1 * up, 0.32 - 0.1 * up, 0.7 * up
	end
	local out = 1 - ease((u - LAND) / 0.4)
	local go = ease((u - THROW + 0.12) / 0.25)
	return { 0.85 + 2.2 * go, 1.75 - 1.2 * go, 0.1 }, out, 0.9 * (1 - go) + 1.3 * go * out, -0.15 * out, 0.22 * out, 0.7 * out
end
AskEgg.THROW, AskEgg.LAND, AskEgg.GONE = THROW, LAND, GONE + DIVE
return AskEgg
