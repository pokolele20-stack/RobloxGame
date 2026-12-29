--!strict
-- Что зверь делает с вещью двора. YardLife зовёт Play.act один раз, когда дело началось; время, место и поворот уже решил план (Shared/Walk).
-- nil: простая сцена YardLife (понюхал, свой номер, посмотрел на хозяина).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Decor = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Decor"))

local Play = {}

export type Move = { name: string, at: number, time: number, k: number, dir: number } -- движение из Acting.MOVE, at в секундах от начала дела
export type Info = {
	yard: any, pet: any, -- двор (Yard.Item) и зверь (YardLife.Pet: rig, act, at, track.body)
	act: string, -- look, meet, push, climb, enter, pass, step, eat, warm, lie, sniff, peek, sit, listen, scratch (Walk.act)
	thing: Decor.Thing?, item: CFrame?, -- вещь и её место в мире: середина низа, лицом к -Z. nil: дело не у вещи
	from: number, to: number, seed: number, -- с какой по какую секунду двора; seed у всех экранов один
	point: Vector3, -- куда смотрит (мир)
	fan: boolean, -- любимая вещь
}
export type Scene = {
	moves: { Move },
	look: { { any } }?, -- { с секунды, "thing" | "owner" | "", доля }: на кого смотрит голова
	cues: { { any } }?, -- { секунда, звук двора, сила }, см. cue в Yard
	day: { from: number, at: number, long: number, rate: number }?, -- номер вида: с секунды from играет кусок его дня (PART) с секунды at
	raw: ((t: number, w: number, out: { [string]: Vector3 }) -> ())?, -- свои углы костей
	step: ((t: number, dt: number) -> ())?, stop: (() -> ())?, -- каждый кадр и когда дело кончилось или оборвалось: вещь отвечает
}

function Play.act(_: Info): Scene?
	return nil
end

return Play
