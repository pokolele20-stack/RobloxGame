--!strict
-- С саней на ходу. leap: друг сам прыгает на хранителя, тот стряхивает его, а каюр едет дальше один (Fling).
-- drop: каюр бросает поводья и нарочно спрыгивает вбок, упряжка уезжает без него (Bail). Сани и хранителя ведёт заезд (RunView, Guard).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Bail = require(script.Parent.Bail)
local Fling = require(script.Parent.Fling)

local Hop = {}
-- who: кто прыгает, pose: как он сидел, watch: смотрит ли камера за ним, hit: друг врезался в хранителя.
export type Options = { kind: string, who: Double.Double, pose: Film.Flat, s: Sim.State, party: any, watch: boolean, turn: number?, hit: (() -> ())? }

local now: Options? = nil
local finished = false

-- Поправка к позе хранителя.
function Hop.pose(who: Rig.Rig, o: any)
	Bail.pose(who, o)
	Fling.pose(who, o)
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
function Hop.on(): boolean
	return now ~= nil
end
-- Сцена ещё не доиграна.
function Hop.busy(): boolean
	return now ~= nil and not finished
end
-- Каюр уже не в санях. Друг при этом остался один.
function Hop.empty(): boolean
	return now ~= nil and now.kind == "drop"
end
-- Насколько хранитель сейчас подпущен к саням каюра сценой (Fling): 0..1.
function Hop.near(): number
	return Fling.near()
end
function Hop.focus(): (number, Vector3)
	return Fling.focus()
end
-- Лицо друга в этот миг (Face).
function Hop.mood(): string?
	return if now and now.kind == "leap" then Fling.mood() else nil
end
-- Каюр оглядывается вслед другу: 0..1.
function Hop.glance(): number
	return Fling.glance()
end
-- Во сколько раз замедлена картинка: главный миг у каюра.
function Hop.rate(): number
	return if Hop.empty() then Bail.rate() else 1
end

function Hop.play(o: Options)
	Hop.clear()
	now, finished = o, false
	if o.kind == "leap" then
		Fling.play(o)
		return
	end
	local off = -Guard.side -- прочь от хранителя
	if o.s.x * off > 9 and Guard.lead > 45 then
		off = -off -- там уже край дороги, а хранитель ещё далеко
	end
	Bail.play(o, off, o.turn or 0)
end

-- Каждый кадр, когда сани и хранитель уже стоят на своих местах. Один раз отдаёт true: сцена кончилась.
function Hop.update(dt: number): boolean
	local o = now
	if o and (if o.kind == "drop" then Bail.update(dt) else Fling.update(dt)) and not finished then
		finished = true
		return true
	end
	return false
end
-- Кадр сцены. nil: камера у того, кто едет.
function Hop.view(): (CFrame?, number)
	if not now or not now.watch then
		return nil, 0
	elseif now.kind == "leap" then
		return Fling.view()
	end
	return Bail.view()
end

function Hop.clear()
	now = nil
	Bail.clear()
	Fling.clear()
	Guard.prey = nil
end

return Hop
