--!strict
-- Упряжка тоже ходит во двор: раз в минуту один зверь спрыгивает с дорожки на площадку у калитки, гуляет и запрыгивает обратно.
-- Прогулку, как и жильцам, считает сервер (Walk.guest), здесь только прыжок туда и обратно. Гуляет тот же зверь, второго не строят, поэтому кадр не дорожает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Yard"))
local Walk = require(Shared:WaitForChild("Walk"))
local Acting = require(script.Parent.Acting)
local Life = require(script.Parent.YardLife)

local Visit = {}
local CF = CFrame.new

type Runner = any -- CampView.Runner
export type Out = { p: Runner, rig: any, deck: any, pet: Life.Pet, over: number? } -- over: на какой секунде он снова на дорожке

-- С какой секунды он уходит.
local function gone(track: Walk.Track): number?
	local last = track.acts[#track.acts]
	return if last and last.act == "gone" then last.a else nil
end
-- Пора ли: до начала прогулки остался прыжок, до конца есть что показать.
function Visit.due(track: Walk.Track, t: number): boolean
	return t >= track.from - Walk.JUMP and t < (gone(track) or math.huge) - 3
end

function Visit.go(y: any, p: Runner, all: { Runner }, track: Walk.Track): Out
	local base = y.base * CF(0, Rules.FLOOR, 0)
	local at: CFrame = base:ToObjectSpace(p.at)
	local look = at.LookVector
	local x0, y0, z0, yaw0 = at.X, at.Y, at.Z, math.atan2(-look.X, -look.Z)
	local tall = p.rig.height
	local high = 6 -- через забор и через спины тех, кто ближе ко двору
	for _, q in all do
		if q ~= p and base:PointToObjectSpace(q.at.Position).Z < z0 - 4 then
			high = math.max(high, q.rig.height)
		end
	end
	local function leap(x: number, z: number): (number, number) -- длится, высота
		local far = math.sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
		return math.clamp(far / 40, 0.85, 1.3), math.max(high + 2, 5 + tall * 0.3)
	end
	-- Отрыв и посадка не за один кадр: разгоняется и тормозит за soft секунд. Парящему не от чего оттолкнуться, у него это весь путь.
	local soft = if track.body.leg == 0 then 9 else 0.08
	local function smooth(way: (number) -> Acting.Place, a: number, b: number): (number) -> Acting.Place
		local r = math.min(0.5, soft / (b - a))
		return function(t: number): Acting.Place
			local u = (t - a) / (b - a)
			if u <= 0 or u >= 1 then
				return way(t)
			end
			local v = if u < r then u * u / (2 * r) elseif u > 1 - r then 1 - r - (1 - u) ^ 2 / (2 * r) else u - r / 2
			local place = way(a + v / (1 - r) * (b - a))
			place.tau = u
			return place
		end
	end
	local long, up = leap(track.x, track.z)
	local from = track.from
	local come = smooth(Acting.path({
		{ from - 9, x0, z0, y = y0, yaw = yaw0 }, { from - long - 1, x0, z0, y = y0, yaw = yaw0 }, { from - long - 0.36, x0, z0, y = y0, yaw = 0 }, { from - long, x0, z0, y = y0, yaw = 0 },
		{ from, track.x, track.z, "leap", how = "leap", high = up, yaw = track.w, sink = 0.34, set = 0.32 }, { from + 9, track.x, track.z, yaw = track.w },
	}), from - long, from)
	local pet = Life.wrap(y, p.rig, track)
	pet.at = p.at
	local out: Out = { p = p, rig = p.rig, deck = p.rig.deck, pet = pet, over = nil }
	local back: ((number) -> Acting.Place)?, leaves = nil :: any, 0
	pet.extra = function(t: number): Acting.Place?
		if t < from + 0.32 then -- с посадкой вместе
			return come(t)
		end
		local last = gone(pet.track)
		if not last or t < last then
			return nil
		end
		if not back or leaves ~= last then
			local x, z, w = Walk.place(pet.track, last)
			local time, arc = leap(x, z)
			local a = last + 0.4 + 0.34 * math.abs(Walk.wrap(math.pi - w))
			leaves, out.over = last, a + time + 0.85
			back = smooth(Acting.path({
				{ last, x, z, yaw = w }, { a, x, z, yaw = math.atan2(x - x0, z - z0) }, { a + 0.36, x, z, yaw = math.atan2(x - x0, z - z0) },
				{ a + 0.36 + time, x0, z0, "leap", how = "leap", high = arc, y = y0, yaw = yaw0, sink = 0.34, set = 0.32 }, { a + 99, x0, z0, y = y0, yaw = yaw0 },
			}), a + 0.36, a + 0.36 + time)
			return (back :: any)(t)
		end
		return (back :: any)(t)
	end
	p.rig.deck = nil
	p.out = out
	return out
end

-- Вернулся, или его место перестроили: дальше им опять занимается площадка.
function Visit.over(out: Out): boolean
	return out.p.rig ~= out.rig or out.over ~= nil and out.pet.c > out.over
end
function Visit.back(out: Out)
	out.p.out = nil
	Life.over(out.pet)
	if out.p.rig == out.rig then
		local anim = out.rig.anim
		out.rig.deck = out.deck
		anim.act, anim.tau, anim.up, anim.gaze = nil, nil, 0, nil
	end
end

return Visit
