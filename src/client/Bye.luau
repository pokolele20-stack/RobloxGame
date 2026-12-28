--!strict
-- Прыжок из чужих саней глазами соседа: человечек летит дугой, втыкается в ком у дороги, пустые сани уезжают.
-- Своей сцены (Hop) сосед не видит: сервер ему ничего не шлёт, всё берётся из атрибутов игрока (CampView).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Path = require(script.Parent.Path)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Man = require(script.Parent.SnowMan)
local Soil = require(script.Parent.BailSoil)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.DiveKit)

local Bye = {}
local V3, A = Vector3.new, CFrame.Angles
local ease = Kit.ease
local G, UP = 110, 58 -- тяжесть и толчок вверх
local LIE, ROLL = 1.7, 2.4 -- сколько торчит из кома, сколько ещё видно пустые сани
local SUNK = Kit.flat({ hip = { 0.2, 0.1 }, knee = { 0.3, 0.3 }, arm = { 2.7, 2.6 }, folds = { 0.3, 0.3 }, wide = { 0.8, 0.8 }, neck = 0.2 })

type Jump = { who: Double.Double, d: number, x: number, y: number, x2: number, v: number, t: number, fly: number, zone: number, face: CFrame, heap: BasePart?, size: Vector3, mid: Vector3 }
type Sled = { party: any, d: number, x: number, v: number, t: number }
local jumps: { Jump }, sleds: { Sled } = {}, {}

local function heard(name: string, at: Vector3)
	if (at - Env.camera().CFrame.Position).Magnitude < 200 then
		Sound.play(name, 1, 0.5)
	end
end
-- Дублёр прыгает с этого места в сторону side, скорость саней v.
function Bye.throw(who: Double.Double, at: CFrame, v: number, side: number)
	local d = Path.START_Z - at.Position.Z
	local p = Path.frame(d, 0):PointToObjectSpace(at.Position)
	table.insert(jumps, {
		who = who, d = d, x = p.X, y = p.Y, x2 = side * (Balance.TRACK_HALF + 5), v = 0.55 * v, t = 0,
		fly = (UP + math.sqrt(UP * UP + 2 * G * math.max(p.Y - 1, 0))) / G, zone = Zones.indexAt(d), face = at.Rotation, size = Vector3.zero, mid = Vector3.zero,
	} :: Jump)
	Soil.puff(Zones.indexAt(d), at.Position - V3(0, 2, 0), 1)
	heard("jump", at.Position)
end
function Bye.roll(party: any, d: number, x: number, v: number)
	table.insert(sleds, { party = party, d = d, x = x, v = v, t = 0 })
end

local function fly(j: Jump): boolean
	local u, q = math.min(j.t / j.fly, 1), j.t - j.fly
	local land = Path.frame(j.d + j.v * j.fly, j.x2)
	if q < 0 then
		local road = Path.frame(j.d + j.v * j.t, j.x + (j.x2 - j.x) * u)
		Film.put(j.who, Kit.flail(j.t, 1), nil, CFrame.new(road * V3(0, j.y + UP * j.t - G / 2 * j.t * j.t, 0)) * j.face:Lerp(land.Rotation, u) * A(-2 * math.pi * u, 0, 0))
		return true
	end
	if not j.heap then
		local heap = Man.lump(1.28, CFrame.identity, `hp{j.zone}_heap`)
		j.heap, j.size, j.mid = heap, heap.Size, heap.Position * 1.28
		Soil.puff(j.zone, land.Position + V3(0, 2, 0), 2)
		Soil.spray(j.zone, land.Position + V3(0, 1.5, 0), 14, 1.2, 30, 60, V3(0, 1, 0))
		heard("snow_hit", land.Position)
	end
	local heap = j.heap :: BasePart
	local k = ease(q / 0.08) * (1 - ease((q - LIE + 0.3) / 0.3)) -- ком вырастает под ним и оседает вместе с ним
	heap.Size, heap.CFrame = j.size * math.max(k, 0.02), land * CFrame.new(j.mid * k)
	local out = ease((q - 0.35) / 0.2)
	local pose = Kit.mix(Kit.flail(q, 0.5), SUNK, ease(q / 0.15))
	pose[5] += 0.5 * out * math.sin(q * 14) -- машет
	Film.put(j.who, pose, nil, land * CFrame.new(0, (0.6 + 1.1 * out + 0.3 * Kit.shock(q, 0, 7, 16)) * k - 4 * (1 - k), 0.3) * A(0, math.pi, 0))
	return q < LIE
end

function Bye.update(dt: number)
	for i = #jumps, 1, -1 do
		local j = jumps[i]
		j.t += dt
		if not fly(j) then
			Double.destroy(j.who)
			if j.heap then
				Man.gone(j.heap)
			end
			table.remove(jumps, i)
		end
	end
	for i = #sleds, 1, -1 do
		local s = sleds[i]
		s.t += dt
		s.d += s.v * dt
		if s.t < ROLL then
			s.party:update(dt, s.d, s.x, 0, s.v, 0, "run")
		else
			Soil.puff(Zones.indexAt(s.d), Path.frame(s.d, s.x).Position + V3(0, 2, 0), 3) -- уехали в облаке
			s.party:destroy()
			table.remove(sleds, i)
		end
	end
end

return Bye
