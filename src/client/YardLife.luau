--!strict
-- Жизнь питомцев во дворе: где зверь и чем занят, говорит план сервера (Shared/Walk), здесь то, что он при этом делает телом.
-- Всё считается от часов двора, поэтому у всех игроков звери делают одно и то же. Пока одного гладят, остальные замирают и смотрят.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Decor = require(Shared:WaitForChild("Decor"))
local Rules = require(Shared:WaitForChild("Yard"))
local Walk = require(Shared:WaitForChild("Walk"))
local Reach = require(Shared:WaitForChild("Reach"))
local Acting = require(script.Parent.Acting)
local Animator = require(script.Parent.Animator)
local Beast = require(script.Parent.Beast)
local Party = require(script.Parent.Party)
local Play = require(script.Parent.Play)
local Rig = require(script.Parent.Rig)
local YardDecor = require(script.Parent.YardDecor)
local Tops = require(script.Parent.Tops)
local Brow = require(script.Parent.play.Brow)

local Life = {}
local V3, CF = Vector3.new, CFrame.new
local sin, cos, pi, abs, clamp, exp, max, min = math.sin, math.cos, math.pi, math.abs, math.clamp, math.exp, math.max, math.min
local sqrt = math.sqrt

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(u: number, a: number, b: number, c: number, d: number): number
	return ease((u - a) / (b - a)) * (1 - ease((u - c) / (d - c)))
end

---------------------------------------------------------------------------
-- Движения двора вдобавок к общим (Acting.MOVE)
---------------------------------------------------------------------------
type Pose = { [string]: number }
local MOVE = Acting.MOVE :: any
-- Лежит, нос к хвосту. Сон отдельно: гость разбудит, а поза останется.
MOVE.yard_lie = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local down, chin = hill(u, 0, 0.1, 0.87, 0.97) * k, hill(u, 0.07, 0.16, 0.82, 0.93) * k
	p.lift -= 0.66 * leg * down
	p.pitch -= 0.04 * hill(u, 0, 0.05, 0.06, 0.12) * k
	p.neck -= 0.5 * chin
	p.head -= 0.06 * chin
	p.look += 0.5 * chin * dir
	p.whip += 0.55 * chin * dir
	p.curl += 0.5 * chin * dir
	p.tail -= 0.25 * down
end }
-- Сел: таз вниз на скакательные, плечи на месте, спина под углом, хвост лёг.
MOVE.yard_sit = { run = function(p: Pose, u: number, k: number, _: number, leg: number)
	local on = hill(u, 0, 0.03, 0.965, 1) * k
	p.hinge += on
	p.pitch += 0.3 * on
	p.lift -= 0.05 * leg * on
	p.neck -= 0.1 * on
	p.head -= 0.14 * on
	p.tail -= 0.3 * on
	p.ears += 0.2 * on
end }
MOVE.yard_doze = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.08, 0.93, 1) * k
	local breath = sin(u * 26)
	p.shut += on
	p.lift += 0.012 * breath * on
	p.chest += 0.03 * breath * on
	p.neck += 0.02 * sin(u * 26 - 0.6) * on
	p.ears += (0.5 * hill(u, 0.4, 0.41, 0.42, 0.44) - 0.4 * hill(u, 0.7, 0.71, 0.72, 0.74)) * k -- во сне дёрнул ухом
	p.whip += 0.12 * hill(u, 0.55, 0.6, 0.63, 0.7) * k * dir
end }
-- Потянулся: грудь к земле, зад вверх, потом задними.
MOVE.yard_stretch = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local bow, back = hill(u, 0, 0.3, 0.52, 0.66) * k, hill(u, 0.58, 0.74, 0.84, 1) * k
	p.hinge -= bow - back
	p.lift -= 0.3 * leg * bow + 0.06 * leg * back
	p.slide += 0.07 * bow - 0.07 * back
	p.pitch += -0.24 * bow + 0.1 * back
	p.neck += 0.34 * bow + 0.2 * back
	p.head += 0.2 * bow
	p.jaw -= 0.75 * hill(u, 0.24, 0.36, 0.46, 0.56) * k -- зевнул
	p.ears -= 0.6 * hill(u, 0.24, 0.36, 0.46, 0.56) * k
	p.tail += 0.5 * bow - 0.2 * back
	p.shut += hill(u, 0.22, 0.32, 0.46, 0.55)
	p.whip += 0.3 * sin(u * 30) * hill(u, 0.8, 0.9, 0.92, 1) * k * dir
end }
MOVE.yard_wag = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.12, 0.8, 1) * k
	p.whip += 0.6 * sin(u * 34) * on * dir
	p.roll += 0.035 * sin(u * 34 - 0.9) * on * dir
	p.chestY += 0.05 * sin(u * 34 - 1.6) * on * dir
	p.ears -= 0.25 * on
end }
MOVE.yard_eat = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local on = hill(u, 0, 0.12, 0.86, 1) * k
	local up = hill(u, 0.5, 0.56, 0.66, 0.72) -- поднял голову, облизнулся
	p.lift -= 0.16 * leg * on
	p.pitch -= 0.1 * on
	p.neck -= (0.82 - 0.6 * up) * on
	p.head += (0.1 + 0.05 * sin(u * 40)) * on
	p.jaw -= max(0, sin(u * 40 + 0.6)) * 0.34 * on
	p.look += 0.5 * up * on * dir
	p.ears += 0.2 * on
	p.whip += 0.3 * sin(u * 21) * on
end }
-- Стыдно: прижался, уши назад, смотрит исподлобья.
MOVE.yard_shame = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local on = hill(u, 0, 0.1, 0.72, 1) * k
	p.lift -= (0.4 + 0.02 * sin(u * 22)) * leg * on
	p.slide += 0.05 * on
	p.neck -= 0.42 * on
	p.head += 0.2 * on
	p.ears -= 0.95 * on
	p.tail -= 0.55 * on
	p.look += (0.35 * hill(u, 0.3, 0.38, 0.55, 0.62) - 0.2 * hill(u, 0.12, 0.18, 0.24, 0.3)) * k * dir
	p.whip += 0.25 * sin(u * 36) * hill(u, 0.55, 0.62, 0.8, 0.95) * k
end }
MOVE.yard_sniff = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.18, 0.84, 1) * k
	p.pitch -= 0.12 * on
	p.neck -= 0.3 * on
	p.head += (0.16 + 0.07 * sin(u * 44)) * on
	p.look += 0.22 * sin(u * 7) * on * dir
	p.ears += 0.35 * on
	p.tail += 0.25 * on
end }
MOVE.yard_dig = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local on = hill(u, 0, 0.12, 0.88, 1) * k
	p.hinge -= on
	p.lift -= 0.2 * leg * on
	p.pitch -= (0.42 + 0.03 * sin(u * 60)) * on
	p.head += 0.12 * on
	p.chestY += 0.1 * sin(u * 30) * on * dir
	p.roll += 0.06 * sin(u * 30 + 0.7) * on * dir
	p.tail += 0.35 * on
	p.whip += 0.3 * sin(u * 30 - 0.8) * on * dir
	p.ears -= 0.35 * on
end }
-- Отпустили из постромок: отряхнулся от носа до хвоста всем телом, шкура ходит волной, глаза зажмурены. Размашистее обычного, видно с дороги.
MOVE.yard_rattle = { run = function(p: Pose, u: number, k: number, dir: number, leg: number, _, rate: number)
	local head, body, tail = hill(u, 0, 0.1, 0.5, 0.7) * k, hill(u, 0.1, 0.24, 0.66, 0.86) * k, hill(u, 0.3, 0.45, 0.84, 1) * k
	local w = u * rate * dir
	p.lift -= 0.13 * leg * body
	p.tilt += 0.85 * head * sin(w)
	p.look += 0.42 * head * sin(w + 0.8)
	p.neck -= 0.3 * head
	p.chestY += 0.27 * body * sin(w - 0.7)
	p.roll += 0.24 * body * sin(w - 1.3)
	p.shift += 0.02 * body * sin(w - 1.3)
	p.whip += 1.1 * tail * sin(w - 2.2)
	p.curl += 0.6 * body * sin(w - 1.6)
	p.ears += 0.5 * head * sin(w * 1.1)
	p.beat += 0.3 * body * sin(w - 1)
	p.shut += head
end }
-- Фыркнул: вдох, голова вверх, резкий кивок вниз и мотнул мордой.
MOVE.yard_snort = { hit = 0.42, run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local draw, go, toss = hill(u, 0, 0.24, 0.3, 0.42) * k, hill(u, 0.34, 0.46, 0.54, 0.74) * k, hill(u, 0.6, 0.7, 0.84, 1) * k
	p.neck += 0.26 * draw - 0.34 * go + 0.1 * toss
	p.head += 0.24 * draw - 0.34 * go
	p.chest += 0.06 * draw
	p.pitch += 0.03 * draw - 0.05 * go
	p.lift -= 0.1 * leg * go
	p.jaw -= 0.12 * draw + 0.22 * go
	p.ears += 0.2 * draw - 0.6 * go
	p.look += 0.34 * toss * sin(u * 40) * dir
	p.tilt += 0.3 * toss * sin(u * 40 + 0.8) * dir
	p.whip += 0.5 * (go - toss) * dir
end }
-- Столбиком: вытянулся, уши врозь, голова рывками.
MOVE.yard_listen = { run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local on = hill(u, 0, 0.07, 0.9, 1) * k
	p.lift += 0.07 * leg * on
	p.pitch += 0.3 * on
	p.head -= 0.2 * on
	p.ears += 0.5 * on
	p.look += (0.55 * hill(u, 0.18, 0.27, 0.4, 0.5) - 0.6 * hill(u, 0.46, 0.57, 0.72, 0.82)) * k * dir
	p.tilt += 0.3 * hill(u, 0.5, 0.61, 0.7, 0.82) * k * dir
	p.tail -= 0.1 * on
	p.arms -= 0.2 * on
end }
MOVE.yard_groom = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.12, 0.86, 1) * k
	local turn = sin(u * 9)
	p.pitch += 0.16 * on
	p.head -= 0.34 * on
	p.tilt += 0.4 * turn * on * dir
	p.look += 0.26 * turn * on * dir
	p.ears -= 0.3 * on
	p.shut += hill(u, 0.2, 0.26, 0.4, 0.46) + hill(u, 0.6, 0.66, 0.78, 0.84)
end }
-- «Стоять»: набрал, распахнул крылья во весь размах, держит, грозно хлопнул.
MOVE.yard_stop = { hit = 0.2, run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local pack, open = hill(u, 0, 0.09, 0.1, 0.17) * k, hill(u, 0.1, 0.2, 0.8, 1) * k
	local clap = hill(u, 0.52, 0.57, 0.58, 0.68) * k
	p.fold += 0.6 * pack
	p.lift += -0.32 * leg * pack + 0.07 * leg * open
	p.pitch += -0.14 * pack + 0.2 * open
	p.beat -= 0.4 * pack
	p.neck += -0.34 * pack + 0.26 * open - 0.4 * clap
	p.head += 0.1 * pack - 0.22 * open
	p.jaw -= (0.3 + 0.3 * max(0, sin(u * 105))) * hill(u, 0.2, 0.26, 0.42, 0.48) * k
	p.look += 0.3 * hill(u, 0.6, 0.66, 0.76, 0.82) * k * dir
	p.tail += 0.2 * open
end }
-- Трещит клювом, запрокинув голову.
MOVE.yard_clap = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.2, 0.75, 1) * k
	p.neck += 0.24 * on
	p.head += 0.42 * on
	p.jaw -= 0.34 * max(0, sin(u * 88)) * on
	p.chest += 0.06 * on
	p.look += 0.25 * sin(u * 6) * on * dir
	p.tail += 0.15 * on
end }
MOVE.yard_preen = { run = function(p: Pose, u: number, k: number, dir: number)
	local on = hill(u, 0, 0.2, 0.82, 1) * k
	p.look += 1.15 * on * dir
	p.chestY += 0.2 * on * dir
	p.neck -= (0.28 + 0.03 * sin(u * 50)) * on
	p.head -= (0.3 + 0.08 * sin(u * 50 + 0.8)) * on
	p.tilt += 0.3 * on * dir
	p.beat += 0.2 * on
	p.jaw -= 0.1 * max(0, sin(u * 50)) * on
	p.shut += hill(u, 0.3, 0.35, 0.7, 0.75)
end }
-- Высмотрел в снегу, ударил клювом, проглотил.
MOVE.yard_strike = { hit = 0.56, run = function(p: Pose, u: number, k: number, dir: number, leg: number)
	local aim, hit, gulp = hill(u, 0, 0.16, 0.46, 0.54) * k, hill(u, 0.51, 0.56, 0.62, 0.7) * k, hill(u, 0.66, 0.76, 0.9, 1) * k
	p.neck += 0.12 * aim - 1.05 * hit + 0.3 * gulp
	p.head += -0.75 * aim - 0.35 * hit + 0.6 * gulp
	p.pitch += 0.05 * aim - 0.38 * hit + 0.06 * gulp
	p.lift -= 0.22 * leg * hit
	p.tilt += 0.28 * hill(u, 0.1, 0.18, 0.3, 0.38) * k * dir
	p.beat += 0.3 * hit
	p.jaw -= 0.4 * hill(u, 0.5, 0.54, 0.56, 0.58) * k + 0.3 * max(0, sin(u * 75)) * gulp
	p.tail += 0.35 * hit
end }
MOVE.yard_wings = { run = function(p: Pose, u: number, k: number, _: number, leg: number) -- лениво расправил и сложил
	local on = hill(u, 0, 0.4, 0.62, 1) * k
	p.chest += 0.08 * on
	p.neck -= 0.12 * on
	p.lift += 0.03 * leg * on
	p.shut += hill(u, 0.35, 0.42, 0.6, 0.68)
end }

---------------------------------------------------------------------------
-- Чем занят: { движение, секунда, длится, сила, сторона }. Секунды дня в 50 с, кусок на остановку выбирает WIN.
---------------------------------------------------------------------------
type Do = { any }
-- rolls: перевороты парящего, всем телом вокруг середины и над снегом { с, по } полный оборот, { с, по, обратно с, по } на спину и обратно. Секунды дня.
export type Part = { moves: { Do }, raw: ((t: number, w: number, out: { [string]: Vector3 }) -> ())?, hello: { Do }, watch: { Do }, cues: { { any } }, rolls: { { number } }? }
local WING = { V3(-1.32, -0.8), V3(-0.5, -0.34), V3(-0.3, -0.3) }
local PART: { [string]: Part } = {
	chief = {
		moves = {
			{ "yard_lie", 47.4, 9.4, 1, 1 }, { "yard_doze", 48.4, 7.4, 1, 1 }, { "tilt", 6.1, 0.9, 0.5, -1 }, { "yard_stretch", 6.9, 2, 1, 1 }, { "shake", 8.5, 1.2, 0.8 },
			{ "crouch", 12.9, 1.1, 0.7 }, { "look", 14.9, 1.1, 0.6, 1 }, { "howl", 16.1, 3.4, 1.15, 1 }, { "crouch", 19.3, 1.4, 1 }, { "yard_wag", 19.3, 1.2, 0.6 },
			{ "yard_shame", 29, 3.6, 1, -1 }, { "yard_wag", 32, 2, 0.7 }, { "yard_eat", 37.1, 4.1, 1, -1 }, { "shake", 41.3, 1.1, 0.5, -1 }, { "yard_sniff", 45.4, 1.5, 0.8 },
		},
		hello = { { "yard_wag", 0.5, 4.6, 1.3, 1 }, { "bow", 0.9, 1.3, 1, 1 }, { "tilt", 2.4, 1, 0.8, -1 }, { "howl", 3, 1.8, 0.45, 1 } },
		watch = { { "tilt", 2.4, 1.3, 0.8, 1 }, { "yard_wag", 4.2, 2.4, 0.7, 1 }, { "yard_sniff", 7, 1.4, 0.6, -1 }, { "yard_wag", 8.6, 2.6, 0.8, 1 } },
		cues = { { 17, "howl" }, { 14.4, "thud", 1.3 }, { 21.15, "thud", 1.2 }, { 28.25, "skid" }, { 38, "chomp" }, { 40, "chomp" } },
	},
	guard = {
		moves = {
			{ "yard_preen", 1.6, 3, 1, 1 }, { "yard_strike", 5.4, 2.6, 1, -1 }, { "bow", 8.2, 1.2, 0.5 }, { "yard_stop", 17.2, 1.9, 0.55, -1 }, { "yard_clap", 18.5, 1.9, 1 },
			{ "tilt", 21.4, 1.2, 0.8, 1 }, { "yard_stop", 27.3, 4, 1.25, 1 }, { "shake", 32.1, 1.3, 0.9 }, { "bow", 33.2, 1.1, 0.4 },
			{ "yard_wings", 42.3, 3, 1 }, { "yard_strike", 45.5, 2.6, 1, 1 }, { "tilt", 48.4, 1.2, 0.7, -1 },
		},
		-- Крылья во весь размах: общий взмах у этой птицы короткий, поэтому гнётся каждое звено, кисть догоняет плечо.
		raw = function(t: number, w: number, out: { [string]: Vector3 })
			for side, s in { L = 1, R = -1 } :: { [string]: number } do
				for seg = 1, 3 do
					local late = 0.05 * (seg - 1) + (if s < 0 then 0.04 else 0)
					local open, clap = 0, 0
					for _, x in { { 27.3, 4, 1.15 }, { 17.2, 1.9, 0.75 } } do
						local u = (t - late - x[1]) / x[2]
						open += hill(u, 0.09, 0.2, 0.78, 1) * x[3]
						clap += hill(u, 0.5, 0.56, 0.57, 0.68) * x[3]
					end
					open += 0.85 * hill((t - 3 * late - 42.3) / 3, 0, 0.4, 0.6, 1)
					open *= w
					if open > 0.001 then
						local r = WING[seg]
						local shiver = 0.03 * sin(t * 19 + seg) * open
						out[`Wing{side}{seg}`] = V3(0, r.X * open * s * (1 - 0.75 * clap), (r.Y * open + shiver + 0.35 * clap * w) * s)
					end
				end
			end
		end,
		hello = { { "bow", 0.9, 1.7, 1.2 }, { "yard_clap", 2.5, 2, 1 } },
		watch = { { "tilt", 2, 1.4, 1, 1 }, { "yard_clap", 5, 1.6, 0.6 }, { "tilt", 7.6, 1.6, 0.9, -1 }, { "bow", 10, 1.2, 0.6 } },
		cues = { { 17.2 + 1.9 * 0.56, "gust", 0.7 }, { 28.1, "gust", 1.6 }, { 28.1, "thud", 1 }, { 27.3 + 4 * 0.56, "gust", 1 }, { 5.4 + 2.6 * 0.56, "peck" }, { 45.5 + 2.6 * 0.56, "peck" } },
	},
	imp = {
		moves = {
			{ "yard_dig", 0.3, 1.7, 1 }, { "yard_listen", 1.9, 0.8, 0.8, -1 }, { "yard_dig", 2.5, 1.3, 1, -1 }, { "yard_sniff", 5.7, 1, 1 }, { "yard_listen", 7.4, 1.3, 1 },
			{ "sneeze", 10.9, 1.3, 1 }, { "yard_listen", 14.2, 2.4, 1, -1 }, { "howl", 17, 1.9, 0.8, -1 }, { "yard_listen", 18.6, 1.5, 0.7 },
			{ "crouch", 26.2, 3.4, 0.7 }, { "tilt", 30.4, 1.2, 0.8, 1 }, { "yard_listen", 31.4, 1.8, 0.8, -1 }, { "yard_sniff", 36.2, 1, 0.8 }, { "yard_eat", 37, 3.2, 0.8, 1 },
			{ "yard_groom", 43.1, 2.6, 1 }, { "yard_listen", 45.5, 1.2, 0.8 }, { "yard_groom", 46.5, 1.5, 0.8, -1 }, { "yard_dig", 49, 1, 1, -1 },
		},
		raw = function(t: number, w: number, out: { [string]: Vector3 })
			-- Передние лапки: роют по очереди, умывают уши.
			local dig = (hill(t, 0.4, 0.6, 1.8, 2) + hill(t, 2.6, 2.8, 3.6, 3.8) + hill(t, 49.1, 49.3, 49.8, 50)) * w
			local wash = (hill(t, 43.3, 43.6, 45.3, 45.6) + hill(t, 46.7, 47, 47.6, 47.9)) * w
			if dig + wash > 0.001 then
				local a, b = sin(t * 31), sin(t * 31 + 2.7)
				out.ArmL1, out.ArmR1 = V3(dig * (0.2 + 0.75 * a) + wash * (1.7 + 0.35 * sin(t * 15)), wash * 0.2, 0), V3(dig * (0.2 + 0.75 * b) + wash * (1.7 + 0.35 * sin(t * 15 + 0.9)), -wash * 0.2, 0)
				out.ArmL2, out.ArmR2 = V3(dig * (0.3 + 0.5 * sin(t * 31 - 0.9)) + wash * 0.8, 0, 0), V3(dig * (0.3 + 0.5 * sin(t * 31 + 1.8)) + wash * 0.8, 0, 0)
			end
		end,
		hello = { { "yard_listen", 0.3, 1, 1 }, { "yard_wag", 1.2, 3, 0.8 }, { "tilt", 3.6, 1, 1, 1 } },
		watch = { { "yard_listen", 1.6, 2, 1 }, { "tilt", 4.4, 1.2, 1, -1 }, { "yard_groom", 6.4, 1.8, 0.8 }, { "yard_listen", 9.4, 2, 0.8, -1 } },
		cues = { { 0.5, "dig", 1.4 }, { 2.7, "dig", 1 }, { 49.2, "dig", 0.8 }, { 7.2, "thud", 0.4 }, { 11.7, "sneeze" }, { 17.9, "yip" }, { 20.1, "thud", 0.3 } },
	},
}

-- Те же пути, но своё занятие: у каждого вида свой характер.
-- Козёл: гордец. На горке встаёт на дыбы, провинившись, не стыдится, а топает, и задирает нос.
PART.snow_markhor = {
	moves = {
		{ "yard_lie", 47.4, 9.4, 1, 1 }, { "yard_doze", 48.8, 5.8, 1, 1 }, { "tilt", 5.6, 1, 0.5, -1 }, { "yard_stretch", 6.9, 2, 0.8, 1 }, { "shake", 8.5, 1.2, 1 },
		{ "stomp", 11.2, 1.2, 0.6, 1 }, { "look", 14.9, 1.1, 0.7, -1 }, { "rear", 16.0, 3.1, 1.1, 1 }, { "crouch", 19.3, 1.4, 1 },
		{ "stomp", 29.2, 1.3, 1, 1 }, { "stomp", 30.4, 1.2, 1, -1 }, { "howl", 31.6, 2.2, 0.35, 1 }, { "yard_eat", 37.1, 4.1, 1, -1 }, { "shake", 41.3, 1.1, 0.6, -1 }, { "stomp", 45.4, 1.2, 0.6, 1 },
	},
	hello = { { "stomp", 0.4, 1.2, 0.8, 1 }, { "howl", 1.6, 2, 0.35, 1 }, { "yard_wag", 3.4, 2, 0.7, 1 } },
	watch = { { "howl", 1.6, 2.4, 0.3, -1 }, { "stomp", 4.6, 1.3, 0.7, 1 }, { "tilt", 7, 1.2, 0.7, 1 }, { "stomp", 9.4, 1.2, 0.5, -1 } },
	cues = { { 14.4, "thud", 1.1 }, { 16 + 3.1 * 0.79, "thud", 1.4 }, { 21.15, "thud", 1.1 }, { 28.25, "skid" }, { 29.2 + 1.3 * 0.58, "thud", 0.6 }, { 30.4 + 1.2 * 0.58, "thud", 0.6 }, { 38, "chomp" }, { 40, "chomp" } },
}

-- Поза цепи костей по времени: { секунда, угол каждого звена }. Дальние звенья отстают.
local function chain(out: { [string]: Vector3 }, name: string, list: { any }, t: number, w: number)
	for seg = 1, #list[1][2] do
		local at = t - 0.05 * (seg - 1)
		local v = list[1][2][seg]
		for i = 2, #list do
			v += (list[i][2][seg] - v) * ease((at - list[i][1]) / list[i][3])
		end
		out[name .. seg] = V3(v * w + 0.04 * sin(t * 1.7 - seg * 0.8), 0, 0.05 * sin(t * 1.1 - seg * 0.7))
	end
end

-- Нарвал: хвастун и артист. На горке крутит бочку и пускает фонтан, у огня показывает живот, еду мешает бивнем.
PART.frost_narwhal = {
	moves = {
		{ "yard_doze", 48.8, 6.4, 1, 1 }, { "tilt", 5.6, 1, 0.7, -1 }, { "shake", 8.1, 1.1, 0.8 }, { "look", 14.6, 1, 0.7, -1 }, { "howl", 18.5, 1.6, 0.5, 1 },
		{ "yard_shame", 28.9, 1.6, 0.7, -1 }, { "yard_eat", 37.1, 4.1, 0.6, -1 }, { "shake", 41.4, 1, 0.6, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local function turn(a: number, b: number): number
			return ease((t - a) / (b - a))
		end
		-- На спине болтает плавниками. Сами перевороты в rolls: углом кости Body он уходил рогом под снег.
		local belly = turn(30.6, 31.3) * (1 - turn(33.2, 33.9)) + turn(1.2, 1.9) * (1 - turn(4.4, 5.1))
		out.Body = V3(0.05 * sin(t * 1.6), 0, 0)
		local wave, row1 = sin(t * 2.6), sin(t * 9) * belly
		for side, s in { L = -1, R = 1 } :: { [string]: number } do
			local fold = 0.9 * hill(t, 15.4, 15.8, 16.8, 17.2)
			out[`Fin{side}1`] = V3(0, -s * fold * w, s * (0.2 * wave + 0.4 * row1 * w))
			out[`Fin{side}2`] = V3(0, -s * 0.4 * fold * w, s * (0.16 * sin(t * 2.6 - 0.8) + 0.3 * sin(t * 9 - 0.7) * belly * w))
		end
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.1 * sin(t * 2.6 - 0.7 * i) + 0.12 * sin(t * 9 - i) * belly * w, 0, 0)
		end
		local stir = hill(t, 37.4, 38, 40.4, 41) * w -- мешает бивнем
		out.Head = V3(0.09 * stir * sin(t * 5), 0.12 * stir * math.cos(t * 5), 0.15 * belly * sin(t * 3) * w)
	end,
	hello = { { "tilt", 0.3, 1, 1, 1 }, { "howl", 1.4, 1.8, 0.5, 1 } },
	watch = { { "tilt", 1.8, 1.2, 0.9, 1 }, { "howl", 4.4, 1.8, 0.4, -1 }, { "tilt", 8, 1.2, 0.8, -1 } },
	cues = { { 14.4, "thud", 0.8 }, { 17.6, "spout" }, { 19.2, "spout" }, { 21.15, "thud", 0.8 }, { 31.6, "spout" }, { 38, "chomp" } },
	rolls = { { 15.6, 17 }, { 30.6, 31.3, 33.2, 33.9 }, { 51.2, 51.9, 54.4, 55.1 } },
}

-- Мамонт: добрый дед. Обсыпается снегом из хобота, трубит, когда малышня расшумелась, и дотягивается до них хоботом.
local FREE, DRINK, TOSS = { 0, 0, 0, 0 }, { 0.5, -0.45, -0.6, -0.3 }, { 1.3, 0.8, 0.75, 0.5 }
local SKY, REACH = { 0.1, 1.2, 0.68, -0.6 }, { 0.75, -0.3, -0.25, 0.3 }
local TRUNK = {
	{ 0, FREE }, { 1.2, DRINK, 0.6 }, { 2.3, TOSS, 0.4 }, { 3.1, DRINK, 0.7 }, { 4.3, TOSS, 0.4 }, { 5.1, FREE, 0.9 }, { 7, REACH, 0.7 }, { 8.4, FREE, 0.8 },
	{ 15, REACH, 0.8 }, { 16.3, FREE, 0.7 }, { 17.2, SKY, 0.5 }, { 19.6, FREE, 0.9 }, { 24.6, REACH, 0.6 }, { 26.4, SKY, 0.6 }, { 28, FREE, 0.3 }, { 29.2, REACH, 0.7 }, { 33.4, FREE, 0.9 },
	{ 42.6, DRINK, 0.6 }, { 43.9, TOSS, 0.4 }, { 44.9, FREE, 0.8 }, { 46.4, REACH, 0.8 }, { 48.4, FREE, 0.9 },
}
PART.frost_mammoth = {
	moves = {
		{ "crouch", 1.1, 1.3, 0.35 }, { "howl", 2.2, 1.2, 0.35, 1 }, { "shake", 5.3, 1.4, 0.7 }, { "tilt", 7.1, 1.2, 0.5, 1 }, { "stomp", 9, 1.2, 0.5, 1 }, { "howl", 17.1, 2.6, 0.7, 1 }, { "tilt", 21.4, 1.2, 0.6, 1 },
		{ "howl", 26.4, 1.6, 0.5, 1 }, { "bow", 29.4, 1.4, 0.4 }, { "shake", 32, 1.3, 0.6 }, { "crouch", 42.6, 1.2, 0.35 }, { "shake", 44.8, 1.3, 0.6 }, { "tilt", 47, 1.2, 0.5, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		chain(out, "Trunk", TRUNK, t, w)
		local suck = (hill(t, 1.6, 1.7, 2.2, 2.3) + hill(t, 3.6, 3.7, 4.2, 4.3) + hill(t, 43, 43.1, 43.8, 43.9)) * w
		local pat = hill(t, 29.7, 30, 33.2, 33.5) * w -- треплет непоседу по голове
		out.Trunk4 += V3(0.1 * suck * sin(t * 26) + 0.16 * pat * sin(t * 7), 0.12 * pat * sin(t * 3.4), 0)
		out.Trunk1 += V3(-0.1 * pat * max(0, sin(t * 7)), 0, 0)
		local wide = (hill(t, 17.2, 17.5, 19.2, 19.8) + hill(t, 26.3, 26.7, 28, 28.6)) * w
		local flap = 0.12 * sin(t * 1.9) + 0.35 * max(0, sin(t * 0.7)) ^ 6 * sin(t * 11)
		out.EarL, out.EarR = V3(0, 0.8 * wide + flap, 0), V3(0, -0.8 * wide - flap, 0)
	end,
	hello = { { "howl", 0.4, 1.8, 0.5, 1 }, { "tilt", 2.6, 1.2, 0.6, 1 } },
	watch = { { "tilt", 2, 1.4, 0.7, 1 }, { "stomp", 5, 1.3, 0.4, 1 }, { "shake", 8, 1.3, 0.5 } },
	cues = { { 1.7, "dig", 0.5 }, { 2.5, "toss" }, { 4.5, "toss" }, { 9.7, "thud", 0.8 }, { 17.5, "trumpet" }, { 28.1, "thud", 2 }, { 28.1, "gust", 1.4 }, { 44.1, "toss" } },
}

-- Панголин: стеснительный. От воя и от погони сворачивается за дверцу из листьев и выглядывает то слева, то справа. Ест языком.
local BALL = { { 16.5, 19.3 }, { 26.9, 31.6 } }
PART.leaf_pangolin = {
	moves = {
		{ "yard_dig", 0.3, 1.7, 1 }, { "yard_listen", 1.9, 0.8, 0.8, -1 }, { "yard_dig", 2.5, 1.3, 1, -1 }, { "yard_sniff", 5.7, 1, 1 }, { "yard_wag", 7.4, 1.3, 1 },
		{ "sneeze", 10.9, 1.3, 1 }, { "yard_listen", 14.4, 1.9, 1, -1 }, { "yard_sniff", 32, 1, 0.8 }, { "yard_sniff", 36.2, 1, 0.8 }, { "yard_wag", 37.4, 2.6, 0.8 }, { "yard_eat", 37, 3.2, 0.6, 1 }, { "shake", 43.2, 1.3, 0.8 }, { "tilt", 45.2, 1.2, 1, 1 }, { "yard_dig", 49, 1, 1, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local c: { [string]: number } = { Tail3 = 0, Tail2 = 0, Tail = 0, Head = 0, Neck = 0, Chest = 0 }
		local shiver = 0
		for _, b in BALL do
			for i, name in { "Tail3", "Tail2", "Tail", "Head", "Neck", "Chest" } do -- сворачивается с кончика хвоста, раскрывается с него же последним
				local late = 0.05 * (i - 1)
				c[name] += ease((t - b[1] - late) / 0.32) * (1 - ease((t - b[2] - 0.3 + late) / 0.36))
			end
			shiver += 0.03 * hill(t, b[1] + 0.4, b[1] + 0.6, b[1] + 1.2, b[1] + 1.6) * sin(t * 44)
		end
		-- Выглянул: шея выпрямляется, морда выходит из-за края веера.
		local peek, side = 0, 0
		for _, p in { { 18.2, 0.9, 1 }, { 28.5, 0.9, 1 }, { 30, 1.1, -1 } } do
			local k = hill(t, p[1], p[1] + 0.22, p[1] + p[2] - 0.2, p[1] + p[2])
			peek, side = peek + k, side + k * p[3]
		end
		local sniff = 0.08 * peek * sin(t * 22)
		out.Chest = V3(-0.7 * c.Chest + 0.25 * peek, 0.3 * side, shiver) * w
		out.Neck = V3(-0.9 * c.Neck + 0.85 * peek, 0.55 * side, 0.15 * side) * w
		out.Head = V3(-1.3 * c.Head + 1.45 * peek + sniff, 0, 0) * w
		local wag = 0.12 * sin(t * 2.2) + 0.3 * hill(t, 37.4, 37.8, 39.6, 40) * sin(t * 13)
		out.Tail = V3(2.0 * c.Tail, 1.1 * sin(pi * c.Tail) + wag, shiver) * w
		out.Tail2 = V3(2.1 * c.Tail2, 0.8 * wag, 0) * w
		out.Tail3 = V3(2.3 * c.Tail3 + 0.06 * sin(t * 3.1), 0.6 * wag, 0) * w
		-- Роет передними; у миски и за умыванием работает языком.
		local dig = (hill(t, 0.4, 0.6, 1.8, 2) + hill(t, 2.6, 2.8, 3.6, 3.8) + hill(t, 49.1, 49.3, 49.8, 50)) * w
		for s, name in { ArmL = 0, ArmR = 2.7 } :: any do
			out[s .. "1"], out[s .. "2"] = V3(dig * (0.2 + 0.75 * sin(t * 31 + name)) - 0.6 * c.Chest * w, 0, 0), V3(dig * (0.3 + 0.5 * sin(t * 31 + name - 0.9)), 0, 0)
		end
		local lick = (hill(t, 37.3, 37.6, 40, 40.3) + 0.6 * peek + hill(t, 46, 46.4, 47.6, 48)) * w
		out.Jaw = V3(-0.16 * lick * max(0, sin(t * 16)), 0, 0)
	end,
	hello = { { "yard_listen", 0.3, 1, 1 }, { "yard_wag", 1.2, 3, 1 }, { "tilt", 3.6, 1, 1, 1 } },
	watch = { { "yard_listen", 1.6, 2, 1 }, { "tilt", 4.4, 1.2, 1, -1 }, { "yard_wag", 6.4, 1.8, 0.8 }, { "yard_sniff", 9.4, 1.2, 0.8, -1 } },
	cues = { { 0.5, "dig", 1.4 }, { 2.7, "dig", 1 }, { 49.2, "dig", 0.8 }, { 7.2, "thud", 0.5 }, { 11.7, "sneeze" }, { 16.8, "leaves", 0.6 }, { 27.2, "leaves", 0.6 }, { 20.1, "thud", 0.3 } },
}

-- Черепаха-роща: пока другие носятся, она додумывает одну мысль. Жуёт, зевает во всю пасть, отряхивает крону.
local LONGNECK = { { 0, { 0, 0, 0 } }, { 1.4, { -0.5, -0.35, 0.75 }, 1.6 }, { 5.2, { 0, 0, 0 }, 1.8 }, { 16.2, { 0.2, 0.15, -0.25 }, 1.2 }, { 17.6, { -0.15, -0.2, 0.55 }, 0.6 }, { 19.4, { 0, 0, 0 }, 1.4 }, { 28.6, { -0.35, -0.3, 0.6 }, 1.6 }, { 33.2, { 0, 0, 0 }, 1.5 }, { 42, { 0.1, 0.1, -0.35 }, 1.6 }, { 46.6, { 0, 0, 0 }, 1.8 } }
PART.grove_tortoise = {
	moves = {
		{ "yard_doze", 42.6, 4, 0.8, 1 }, { "tilt", 7.6, 1.6, 0.6, 1 }, { "shake", 9.8, 1.9, 0.7 }, { "crouch", 17.4, 1.8, 0.5 }, { "tilt", 21.4, 1.4, 0.6, 1 }, { "stomp", 27.2, 1.6, 1.1, 1 }, { "shake", 34, 1.9, 0.8 }, { "tilt", 47.6, 1.6, 0.6, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		for i, name in { "Neck", "Neck2", "Head" } do
			local at, v = t - 0.12 * (i - 1), 0
			for n = 2, #LONGNECK do
				local k: any = LONGNECK[n]
				v += (k[2][i] - v) * ease((at - k[1]) / k[3])
			end
			out[name] = V3(v * w, 0.05 * sin(t * 0.7 - i * 0.5), 0.03 * sin(t * 0.9 - i))
		end
		local yawn = hill(t, 17.6, 18.2, 18.9, 19.5) * w
		local chew = (hill(t, 2.6, 3, 5, 5.4) + hill(t, 12, 12.4, 15, 15.4) + hill(t, 30, 30.4, 32.6, 33)) * w
		out.Jaw = V3(-0.75 * yawn - 0.1 * chew * max(0, sin(t * 6)), 0.09 * chew * sin(t * 3), 0)
		local shake = (hill(t, 10, 10.4, 11.2, 11.9) + hill(t, 34.2, 34.6, 35.4, 36.1)) * w
		out.Crown = V3(0.03 * sin(t * 1.3) + 0.05 * shake * sin(t * 19), 0, 0.03 * sin(t * 1.7) + 0.13 * shake * sin(t * 15))
		out.Tail = V3(0, 0.15 * sin(t * 1.4) + 0.4 * shake * sin(t * 15), 0)
	end,
	hello = { { "tilt", 0.6, 1.8, 0.8, 1 }, { "crouch", 2.6, 1.8, 0.5 } },
	watch = { { "tilt", 2, 2, 0.8, 1 }, { "shake", 6, 1.8, 0.5 } },
	cues = { { 10.6, "leaves", 1.4 }, { 11.2, "leaves", 1 }, { 18, "gust", 0.7 }, { 28.1, "thud", 2 }, { 28.2, "leaves", 1.4 }, { 34.8, "leaves", 1.4 }, { 3.4, "chomp" }, { 13, "chomp" }, { 31, "chomp" } },
}

-- Олень-дух: всё слышит первым. Чуть что вскидывает голову, на горке встаёт свечкой, и с рогов летят лепестки.
PART.spirit_stag = {
	moves = {
		{ "yard_lie", 47.4, 9.4, 1, 1 }, { "yard_doze", 49.2, 4.6, 1, 1 }, { "tilt", 5.4, 1, 0.7, -1 }, { "yard_stretch", 6.9, 2, 0.7, 1 }, { "shake", 8.5, 1.2, 0.7 }, { "look", 11, 1.2, 0.8, 1 }, { "look", 14.9, 1, 0.7, 1 },
		{ "rear", 16.0, 3.1, 1.1, 1 }, { "bow", 19.2, 1.3, 1 }, { "look", 29, 1.4, 0.9, -1 }, { "tilt", 31.4, 1.2, 0.8, 1 }, { "yard_eat", 37.1, 4.1, 0.8, -1 }, { "shake", 41.3, 1.1, 0.6, -1 }, { "yard_sniff", 45.4, 1.5, 0.8 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		-- Уши ходят порознь и встают торчком от каждого шума; хвост-плащ плывёт.
		local alarm = (hill(t, 5.2, 5.3, 6, 6.4) + hill(t, 14.5, 14.7, 15.6, 16) + hill(t, 28.2, 28.3, 29.6, 30) + hill(t, 41.6, 41.8, 43, 43.4)) * w
		local a, b = max(0, sin(t * 0.9)) ^ 8 * sin(t * 9), max(0, sin(t * 0.9 + 2)) ^ 8 * sin(t * 9)
		out.EarL, out.EarR = V3(0, 0.5 * a, -0.45 * alarm), V3(0, -0.5 * b, 0.45 * alarm)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			local wave = 0.09 * sin(t * 1.6 - 0.8 * i)
			out[name] = V3(wave, 0.12 * sin(t * 1.1 - 0.7 * i), 0)
			for s, side in { TailBL = -1, TailBR = 1 } :: { [string]: number } do
				out[if i == 1 then s else s .. i] = V3(wave, 0.1 * sin(t * 1.1 - 0.7 * i + side), 0.06 * side * sin(t * 1.4 - i))
			end
		end
	end,
	hello = { { "look", 0.3, 1, 1, 1 }, { "bow", 1.6, 1.5, 1 }, { "tilt", 3.4, 1, 0.8, -1 } },
	watch = { { "look", 1.6, 1.2, 0.8, 1 }, { "tilt", 4, 1.2, 0.9, 1 }, { "bow", 8, 1.2, 0.6 } },
	cues = { { 14.4, "thud", 0.8 }, { 17.2, "leaves", 1.4 }, { 18, "leaves", 1 }, { 16 + 3.1 * 0.79, "thud", 1.1 }, { 21.15, "thud", 0.8 }, { 28.25, "skid" }, { 38, "chomp" }, { 40, "chomp" }, { 41.7, "leaves", 0.7 } },
}

-- Бабируса: работяга. Роет пятаком, чешет бока о воздух, с грохотом чихает и всё время хрюкает.
PART.lava_babirusa = {
	moves = {
		{ "yard_dig", 0.3, 1.7, 1.2 }, { "shake", 2, 0.9, 0.9 }, { "yard_dig", 2.5, 1.3, 1.2, -1 }, { "yard_sniff", 5.7, 1, 1 }, { "yard_wag", 7.4, 1.3, 1 }, { "sneeze", 10.9, 1.3, 1.3 }, { "yard_dig", 14.5, 2.2, 0.8, -1 }, { "howl", 17.2, 1.6, 0.6, -1 },
		{ "crouch", 26.2, 3.4, 0.6 }, { "stomp", 30.2, 1.2, 0.8, 1 }, { "yard_sniff", 36.2, 1, 0.8 }, { "yard_eat", 37, 3.2, 1.2, 1 }, { "yard_dig", 43, 2.2, 1, 1 }, { "shake", 45.3, 1.2, 1 }, { "yard_wag", 46.6, 1.6, 1 }, { "yard_dig", 49, 1, 1.2, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local dig = (hill(t, 0.4, 0.6, 1.8, 2) + hill(t, 2.6, 2.8, 3.6, 3.8) + hill(t, 14.7, 15, 16.4, 16.7) + hill(t, 43.2, 43.4, 44.9, 45.1) + hill(t, 49.1, 49.3, 49.8, 50)) * w
		local toss = (hill(t, 1.2, 1.26, 1.34, 1.6) + hill(t, 3.2, 3.26, 3.34, 3.6) + hill(t, 44.2, 44.26, 44.34, 44.6)) * w -- поддел снег и подбросил
		out.Neck, out.Head = V3(-0.25 * dig + 0.35 * toss, 0.12 * dig * sin(t * 8), 0), V3(-0.3 * dig + 0.12 * dig * sin(t * 19) + 0.6 * toss, 0.1 * dig * sin(t * 8 - 0.6), 0.08 * sin(t * 1.7))
		local flap = max(0, sin(t * 0.8)) ^ 8 * sin(t * 13)
		out.EarL, out.EarR = V3(0, 0.4 * flap, -0.4 * dig), V3(0, -0.4 * flap, 0.4 * dig)
		out.Mane = V3(0.06 * sin(t * 2.3) + 0.08 * dig * sin(t * 23), 0, 0)
		out.Tail = V3(0.3 * dig, 0.2 * sin(t * 2.6) + 0.45 * hill(t, 37.2, 37.6, 39.8, 40.2) * w * sin(t * 15), 0)
	end,
	hello = { { "yard_wag", 0.4, 3, 1.1 }, { "yard_sniff", 1.6, 1.2, 1 }, { "stomp", 3, 1, 0.7 } },
	watch = { { "yard_sniff", 2, 1.2, 0.9 }, { "yard_dig", 5, 1.8, 0.8 }, { "yard_wag", 8, 2, 0.8 } },
	cues = { { 0.6, "dig", 1.6 }, { 1.3, "toss" }, { 3.3, "toss" }, { 11.7, "sneeze" }, { 15.2, "dig", 1.2 }, { 38, "chomp" }, { 39.4, "chomp" }, { 43.5, "dig", 1.6 }, { 44.3, "toss" }, { 49.3, "dig", 1 } },
}

-- Баку: соня. Клюёт носом стоя, вздрагивает и делает вид, что сторожит. Во сне хобот надувается, на погоню просыпается последним.
local ASLEEP = { { 1.2, 5.2 }, { 15, 20.4 }, { 43.4, 49 } }
PART.candy_baku = {
	moves = {
		{ "yard_doze", 1, 4.6, 1, 1 }, { "shake", 5.7, 1.3, 0.8 }, { "tilt", 7.8, 1.4, 0.6, 1 }, { "yard_doze", 14.8, 6, 1, -1 }, { "crouch", 20.6, 0.9, 0.7 }, { "tilt", 21.8, 1.2, 0.8, 1 }, { "stomp", 27.2, 1.6, 1, 1 },
		{ "yard_stretch", 30, 2.4, 0.8 }, { "tilt", 32.6, 1.2, 0.6, 1 }, { "yard_doze", 43.2, 6.2, 1, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap, start = 0, 0
		for _, a in ASLEEP do
			nap += ease((t - a[1]) / 1.8) * (1 - ease((t - a[2]) / 0.22)) -- голова клонится медленно, вскидывается разом
			start += hill(t, a[2], a[2] + 0.14, a[2] + 0.3, a[2] + 1.1)
		end
		local breath = sin(t * 2 * pi / 1.5)
		local bob = max(0, sin(t * 1.1)) ^ 10 -- клюнул и поймал себя
		out.Neck, out.Head = V3((-0.4 * nap - 0.12 * nap * bob + 0.2 * start) * w, 0, 0.05 * sin(t * 0.8)), V3((-0.28 * nap + 0.05 * nap * breath + 0.2 * start) * w, 0, 0.06 * nap * sin(t * 0.7) * w)
		local yawn = (hill(t, 9.6, 10.2, 10.9, 11.5) + hill(t, 30.2, 30.8, 31.4, 32)) * w
		out.Jaw = V3(-0.65 * yawn - 0.1 * nap * w * (1 + breath), 0, 0)
		local sky = { 0.5, 0.5, 0.4, -0.6, -0.8 }
		for i, name in { "Trunk", "Trunk2", "Trunk3", "Trunk4", "Trunk5" } do
			local late = t - 0.12 * (i - 1)
			out[name] = V3(sky[i] * (yawn + 0.7 * start * w) + 0.09 * nap * w * (1 + sin(late * 2 * pi / 1.5)) + 0.05 * sin(late * 1.6), 0, (0.08 - 0.05 * nap) * sin(late * 1.1))
		end
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.05 * sin(t * 1.3 - 0.6 * i) + 0.25 * start * w, 0.12 * sin(t * 0.9 - 0.7 * i), 0)
		end
		out.EarL, out.EarR = V3(0, 0, (-0.25 * nap + 0.5 * start) * w), V3(0, 0, (0.25 * nap - 0.5 * start) * w)
		out.Mane = V3(0.05 * breath, 0, 0.1 * start * sin(t * 24) * w)
	end,
	hello = { { "tilt", 0.6, 1.5, 0.8, 1 }, { "yard_wag", 1.8, 2, 0.6 } },
	watch = { { "yard_doze", 1.6, 5, 1, 1 }, { "tilt", 7, 1.4, 0.7, 1 } },
	cues = { { 6, "leaves", 0.4 }, { 28.1, "thud", 1.8 }, { 28.1, "gust", 0.8 } },
}

-- Лев: царь. Проверяет солнце, рычит с горки на всё своё, провинность не признаёт и гривой встряхивает так, что летят искры.
PART.sun_lion = {
	moves = {
		{ "yard_lie", 47.4, 9.4, 1, 1 }, { "yard_doze", 48.8, 5.6, 1, 1 }, { "yard_stretch", 6.6, 2.3, 1.1, 1 }, { "shake", 8.6, 1.2, 1.1 }, { "look", 11, 1.4, 0.7, -1 }, { "look", 14.9, 1.1, 0.7, 1 }, { "roar", 16.2, 2.6, 0.9, 1 }, { "crouch", 19.3, 1.4, 0.9 },
		{ "look", 29.2, 1.3, 1, 1 }, { "howl", 30.6, 2, 0.3, -1 }, { "yard_eat", 37.1, 4.1, 0.9, -1 }, { "shake", 41.3, 1.2, 1 }, { "yard_sniff", 45.4, 1.5, 0.7 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local proud = (hill(t, 9.6, 11, 13, 13.6) + hill(t, 29, 29.4, 33, 34) + hill(t, 41.4, 42, 45, 45.6)) * w -- нос выше всех
		local mane = (hill(t, 8.7, 8.8, 9.4, 9.7) + hill(t, 41.4, 41.5, 42.1, 42.4)) * w
		out.Neck, out.Head = V3(0.1 * proud, 0, 0.12 * mane * sin(t * 24)), V3(0.12 * proud + 0.02 * sin(t * 1.9), 0, 0.2 * mane * sin(t * 24 - 0.8))
		local flick = max(0, sin(t * 0.7)) ^ 10 * sin(t * 11)
		out.EarL, out.EarR = V3(0, 0.35 * flick, 0), V3(0, -0.35 * flick, 0)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.08 * sin(t * 1.3 - 0.7 * i), 0.16 * sin(t * 0.9 - 0.8 * i), 0) -- хвост метёт лениво, кисточка последней
		end
	end,
	hello = { { "look", 0.3, 1, 1, 1 }, { "howl", 1.6, 2, 0.3, 1 }, { "yard_wag", 3.4, 2, 0.4, 1 } },
	watch = { { "look", 1.6, 1.4, 0.9, -1 }, { "howl", 4.6, 2, 0.3, 1 }, { "look", 8, 1.2, 0.8, 1 } },
	cues = { { 14.4, "thud", 1.4 }, { 17.4, "roar", 1.4 }, { 21.15, "thud", 1.3 }, { 28.25, "skid" }, { 38, "chomp" }, { 40, "chomp" } },
}

-- Пантера: крадётся ко всему, что шевелится, в засаде виляет задом, хвосты живут сами по себе.
PART.night_panther = {
	moves = {
		{ "yard_lie", 47.4, 9.4, 1, -1 }, { "yard_doze", 49, 5, 0.8, 1 }, { "yard_stretch", 6.9, 2, 1.2, 1 }, { "crouch", 10, 3.8, 1 }, { "look", 14.9, 1, 0.8, -1 }, { "crouch", 16.2, 4.4, 1.2 }, { "yard_wag", 18.2, 2.2, 1.1 },
		{ "look", 29.2, 1.2, 0.8, -1 }, { "yard_groom", 30.4, 2.6, 0.8, 1 }, { "crouch", 33.2, 3.4, 0.8 }, { "yard_eat", 37.1, 4.1, 0.7, -1 }, { "tilt", 41.4, 1, 0.7, 1 }, { "yard_sniff", 45.4, 1.5, 0.8 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local hunt = (hill(t, 10, 10.8, 13.2, 14) + hill(t, 16.2, 17, 20.2, 20.7) + hill(t, 33.2, 33.8, 36.2, 37)) * w
		local walk = (hill(t, 9.6, 10, 13, 13.3) + hill(t, 33, 33.4, 36.6, 37)) * w
		out.Neck, out.Head = V3(-0.28 * hunt, 0.05 * walk * sin(t * 7), 0), V3(0.26 * hunt, -0.05 * walk * sin(t * 7), 0)
		out.Chest = V3(0, 0.05 * walk * sin(t * 7 + 0.6), 0.06 * walk * sin(t * 7)) -- лопатки ходят
		out.EarL, out.EarR = V3(0, 0.3 * hunt, 0), V3(0, -0.3 * hunt, 0)
		for s, side in { TailL = 1, TailR = -1 } :: { [string]: number } do
			for i = 1, 3 do
				local late = t - 0.35 * i + 0.8 * side
				out[s .. i] = V3(0.3 * hunt * (if i < 3 then 1 else -1) + 0.1 * sin(late * 1.4), 0.14 * sin(late * 1.1) + (if i == 3 then 0.3 * hunt * sin(t * 5 + side) else 0), 0)
			end
		end
	end,
	hello = { { "crouch", 0.3, 1.4, 0.8 }, { "yard_wag", 1.4, 2.4, 0.8, 1 }, { "tilt", 3.6, 1, 0.8, 1 } },
	watch = { { "tilt", 1.8, 1.3, 0.8, 1 }, { "crouch", 4.4, 2.4, 0.7 }, { "yard_groom", 7.4, 2.4, 0.7, 1 } },
	cues = { { 14.4, "thud", 0.6 }, { 21.15, "thud", 0.6 }, { 28.25, "skid" }, { 38, "chomp" }, { 40, "chomp" } },
}

-- Долгопят: глаза по плошке. Замирает столбиком, крутит головой почти кругом, на каждый звук подпрыгивает.
PART.ember_tarsier = {
	moves = {
		{ "yard_dig", 0.3, 1.7, 0.8 }, { "tilt", 2.2, 0.8, 1.2, -1 }, { "yard_dig", 3, 0.9, 0.8, -1 }, { "yard_sniff", 5.7, 1, 0.8 }, { "tilt", 7.3, 1.2, 1.2, 1 }, { "tilt", 10.9, 1.3, 1.2, -1 }, { "yard_listen", 14.4, 2.2, 1, -1 }, { "howl", 17, 1.9, 0.5, -1 }, { "tilt", 18.8, 0.9, 1, 1 },
		{ "crouch", 26.2, 3.4, 0.7 }, { "tilt", 30.4, 1.2, 1.2, 1 }, { "yard_listen", 31.8, 1.4, 1, -1 }, { "yard_sniff", 36.2, 1, 0.8 }, { "yard_eat", 37, 3.2, 0.7, 1 }, { "yard_groom", 43.1, 2.6, 0.9 }, { "tilt", 45.8, 1, 1.2, -1 }, { "yard_groom", 46.9, 1.3, 0.7, -1 }, { "yard_dig", 49, 1, 0.8, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		-- Голова совой: рывком в сторону, замер, рывком обратно.
		local owl = 0
		for _, k in { { 11, 1.1 }, { 15, -1.2 }, { 27.4, 1.2 }, { 31.6, -1.1 }, { 45.8, 1.2 } } do
			owl += k[2] * hill(t, k[1], k[1] + 0.16, k[1] + 0.9, k[1] + 1.08)
		end
		out.Head = V3(0.05 * sin(t * 2.1), 1.1 * owl * w, 0)
		local alert = (hill(t, 1.95, 2.05, 2.9, 3.1) + hill(t, 14.4, 14.5, 16.4, 16.8) + hill(t, 28.1, 28.2, 29.6, 30) + hill(t, 31.8, 31.9, 33, 33.3)) * w
		out.EarL, out.EarR = V3(0.2 * alert, 0.12 * sin(t * 3.3), -0.2 * alert), V3(0.2 * alert, -0.12 * sin(t * 2.9), 0.2 * alert)
		local dig = (hill(t, 0.4, 0.6, 1.8, 2) + hill(t, 3.1, 3.2, 3.7, 3.9) + hill(t, 49.1, 49.3, 49.8, 50)) * w
		out.ArmL1, out.ArmR1 = V3(dig * (0.2 + 0.7 * sin(t * 31)), 0, 0), V3(dig * (0.2 + 0.7 * sin(t * 31 + 2.7)), 0, 0)
		for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
			out[name] = V3(0.1 * sin(t * 2 - 0.7 * i) + 0.12 * alert, 0.14 * sin(t * 1.5 - 0.6 * i), 0)
		end
	end,
	hello = { { "tilt", 0.3, 0.9, 1.3, 1 }, { "tilt", 1.3, 0.9, 1.3, -1 }, { "yard_wag", 2.4, 2, 0.7 } },
	watch = { { "tilt", 1.6, 1.2, 1.2, -1 }, { "yard_listen", 3.6, 2, 1 }, { "tilt", 6.6, 1.2, 1.2, 1 }, { "yard_groom", 8.6, 1.8, 0.8 } },
	cues = { { 0.5, "dig", 1 }, { 3.1, "dig", 0.7 }, { 49.2, "dig", 0.6 }, { 7.2, "thud", 0.3 }, { 17.9, "yip" }, { 20.1, "thud", 0.3 } },
}

-- Аммит: сторож с пастью. Щёлкает на всё, что движется, поправляет сползшую корону и делает вид, что так и было.
PART.dune_ammit = {
	moves = {
		{ "yard_doze", 0.6, 3.6, 0.8, 1 }, { "shake", 4.4, 1.2, 0.8 }, { "yard_sniff", 6.2, 1.6, 0.9 }, { "yard_stretch", 7.6, 1.9, 0.9, 1 }, { "crouch", 14.6, 2, 0.8 }, { "tilt", 17.2, 1.2, 0.9, 1 }, { "yard_wag", 19, 1.8, 0.8, 1 }, { "tilt", 21.4, 1.2, 0.8, -1 },
		{ "roar", 27.1, 2.4, 1, 1 }, { "yard_wag", 30.2, 2, 0.8, -1 }, { "shake", 32.4, 1.2, 0.9 }, { "yard_eat", 42.6, 2.8, 0.8, 1 }, { "tilt", 46, 1.2, 0.9, -1 }, { "yard_doze", 47.6, 2.4, 0.6, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local snap = 0
		for _, at in { 5.7, 5.98, 15.6, 15.9, 16.2, 23.2, 23.5, 25.4, 34.6, 45.6 } do -- щёлк
			snap += hill(t, at - 0.2, at - 0.06, at - 0.05, at)
		end
		out.Jaw = V3(-0.55 * snap * w - 0.04 * (1 + sin(t * 1.7)), 0, 0)
		out.Head = V3(0.14 * snap * w, 0, 0.03 * sin(t * 1.1))
		-- Корона съезжает на глаза, вскинул голову и вернул.
		local slip = 0
		for _, k in { { 11, 13.4 }, { 28.4, 32.5 }, { 43, 45.2 } } do
			slip += ease((t - k[1]) / 1.4) * (1 - ease((t - k[2]) / 0.16))
		end
		out.Crown = V3(-0.32 * slip * w, 0, 0.16 * slip * w)
		out.ManeL, out.ManeR = V3(0, 0, 0.05 * sin(t * 1.6) + 0.1 * snap), V3(0, 0, -0.05 * sin(t * 1.6 + 0.5) - 0.1 * snap)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.05 * sin(t * 1.5 - 0.7 * i), (0.14 + 0.05 * i) * sin(t * 1.05 - 0.75 * i), 0)
		end
	end,
	hello = { { "yard_wag", 0.3, 2.6, 1, 1 }, { "roar", 2.6, 1.5, 0.4, 1 } },
	watch = { { "tilt", 1.6, 1.2, 0.9, 1 }, { "yard_wag", 4, 2.2, 0.8, 1 }, { "yard_sniff", 7.4, 1.6, 0.8 } },
	cues = { { 5.7, "chomp" }, { 15.6, "chomp" }, { 16.2, "chomp" }, { 23.2, "chomp" }, { 27.8, "roar", 1.1 }, { 28.1, "thud", 1.2 }, { 43.4, "chomp" } },
}

-- Цилинь: вежливый. Раскланивается со всеми и с горкой тоже, а потом чихает так, что сам приседает.
local BOW = { 7.6, 15.2, 30.6, 42 }
PART.celestial_qilin = {
	moves = {
		{ "yard_lie", 47.4, 9.4, 0.9, 1 }, { "yard_doze", 48.8, 5, 0.8, 1 }, { "bow", BOW[1], 1.5, 1, 1 }, { "bow", BOW[2], 1.6, 1, 1 }, { "rear", 17, 2.4, 0.9, 1 }, { "crouch", 19.6, 1.1, 0.7 }, { "bow", BOW[3], 1.8, 1.1, 1 },
		{ "yard_eat", 37.1, 3.4, 0.6, -1 }, { "bow", BOW[4] - 0.6, 1.4, 0.7, 1 }, { "sneeze", 44.9, 1.5, 1, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nod = 0
		for _, at in BOW do
			nod += hill(t, at, at + 0.4, at + 0.8, at + 1.4)
		end
		out.Neck2, out.Head = V3(-0.14 * nod * w, 0, 0.03 * sin(t * 1.2)), V3(-0.2 * nod * w + 0.03 * sin(t * 1.7), 0, 0.05 * sin(t * 0.9))
		for s, side in { L = 1, R = -1 } :: { [string]: number } do
			out["Ear" .. s] = V3(0, side * (0.3 * nod * w + 0.4 * max(0, sin(t * 0.9 + side)) ^ 12 * sin(t * 12)), 0)
			-- Усы плывут, как в воде: кончик отстаёт.
			out["Whisk" .. s] = V3(0.16 * sin(t * 1.6 + side), 0.14 * side * sin(t * 1.2), 0)
			out["Whisk" .. s .. "2"] = V3(0.3 * sin(t * 1.6 + side - 0.9), 0.2 * side * sin(t * 1.2 - 0.9), 0)
		end
		for i, name in { "ManeA", "ManeB", "ManeC" } do
			out[name] = V3(0.06 * sin(t * 1.8 - 0.6 * i) + 0.1 * nod * w, 0, 0.05 * sin(t * 1.3 - 0.6 * i))
		end
	end,
	hello = { { "bow", 0.4, 1.6, 1.1, 1 }, { "bow", 2.6, 1.3, 0.6, 1 } },
	watch = { { "bow", 1.8, 1.4, 0.7, 1 }, { "tilt", 4.6, 1.3, 0.6, 1 }, { "bow", 7.8, 1.5, 0.8, 1 } },
	cues = { { 14.4, "thud", 0.8 }, { 18.7, "thud", 0.8 }, { 21.15, "thud", 0.8 }, { 28.25, "skid" }, { 38, "chomp" }, { 45.8, "sneeze", 0.8 } },
}

-- Король йети: спит сидя и храпит в бороду, грозно ревёт на погоню, а на непоседу потом глядит виновато.
PART.yeti_king = {
	moves = {
		{ "yard_doze", 1, 4.8, 1, 1 }, { "yard_stretch", 6, 2.2, 0.6, 1 }, { "shake", 8.2, 1.2, 0.7 }, { "yard_sniff", 14.8, 1.8, 0.7 }, { "roar", 16.8, 2.4, 0.7, 1 }, { "tilt", 21.4, 1.2, 0.8, 1 }, { "stomp", 26.7, 2.2, 1, 1 },
		{ "tilt", 29.6, 1.4, 0.9, 1 }, { "bow", 31.4, 1.6, 0.5 }, { "tilt", 33.2, 1, 0.8, -1 }, { "yard_wag", 42.4, 1.6, 0.4 }, { "yard_doze", 44.4, 5.2, 1, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap = hill(t, 1, 2, 5.5, 5.7) + hill(t, 44.4, 45.4, 49.3, 49.6)
		local snore = max(0, sin(t * 2 * pi / 2.2)) * nap * w
		out.Head = V3(-0.22 * nap * w + 0.1 * snore, 0, 0.12 * nap * w * sin(t * 0.6))
		out.Jaw = V3(-0.28 * snore, 0, 0)
		out.Beard = V3(0.05 * sin(t * 1.4) - 0.22 * max(0, sin(t * 2 * pi / 2.2 - 0.5)) * nap * w, 0, 0.06 * sin(t * 1.1)) -- борода отлетает на выдохе
		out.CapeL, out.CapeR = V3(0.06 * sin(t * 1.2), 0, 0.05 * sin(t * 0.9)), V3(0.06 * sin(t * 1.2 - 0.5), 0, 0.05 * sin(t * 0.9 - 0.6))
	end,
	hello = { { "roar", 0.3, 1.8, 0.6, 1 }, { "tilt", 2.4, 1.3, 0.9, 1 } },
	watch = { { "tilt", 1.8, 1.3, 0.9, -1 }, { "yard_sniff", 4.4, 1.6, 0.7 }, { "tilt", 7.6, 1.3, 0.9, 1 } },
	cues = { { 17.6, "roar", 1.8 }, { 27.9, "thud", 2.2 }, { 28.1, "thud", 2 }, { 28.1, "gust", 1.4 } },
}

-- Молох: играет в статую. Заметил движение, застыл с поднятым хвостом, а ложная голова на загривке тем временем вертится и всё выдаёт.
PART.sand_moloch = {
	moves = {
		{ "yard_dig", 0.2, 2.2, 0.9 }, { "yard_sniff", 2.7, 1.1, 0.8 }, { "yard_eat", 6, 0.9, 0.5 }, { "crouch", 7.6, 1.1, 0.8 }, { "tilt", 10.9, 1.2, 0.8, -1 }, { "yard_dig", 14.6, 2.4, 1, 1 }, { "yard_sniff", 17.4, 1.6, 0.8 },
		{ "crouch", 26.8, 3, 0.9 }, { "shake", 30.6, 1.2, 1 }, { "yard_eat", 36.4, 3.2, 0.8, 1 }, { "tilt", 43.2, 1.1, 0.8, -1 }, { "yard_lie", 44.4, 4.4, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local statue = (hill(t, 4.02, 4.1, 5.0, 5.2) + hill(t, 11, 11.08, 12.2, 12.4) + hill(t, 18.9, 19, 19.6, 19.8) + hill(t, 27, 27.1, 30.2, 30.5)) * w
		local live = 1 - statue
		out.Neck, out.Head = V3(0.06 * sin(t * 1.4) * live + 0.12 * statue, 0.1 * sin(t * 0.9) * live, 0), V3(0.05 * sin(t * 1.9) * live - 0.06 * statue, 0.12 * sin(t * 1.1 - 0.6) * live, 0)
		-- Ложной голове игры не объяснили.
		local peek = 0.45 * sin(t * 1.7) * live + 0.7 * statue * sin(t * 6.5)
		out.Hump = V3(0.16 * sin(t * 2.3) * live - 0.2 * statue * max(0, sin(t * 4)), 0.5 * peek, 0.25 * peek)
		local wag = (hill(t, 0.4, 0.6, 2.2, 2.4) + hill(t, 14.8, 15, 16.8, 17)) * w
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.06 * sin(t * 1.5 - 0.6 * i) * live - 0.16 * statue, (0.14 * sin(t * 1.2 - 0.7 * i) + 0.25 * wag * sin(t * 13 - 0.8 * i)) * live, 0)
		end
		out.Tail3 += V3(0, 0.35 * statue * max(0, sin(t * 2.2)) ^ 8 * sin(t * 30), 0) -- кончик не утерпел
	end,
	hello = { { "crouch", 0.3, 1.2, 0.7 }, { "yard_wag", 1.6, 2, 0.9 }, { "tilt", 3.8, 1, 0.8, 1 } },
	watch = { { "tilt", 1.6, 1.2, 0.8, -1 }, { "yard_dig", 4, 1.6, 0.6 }, { "tilt", 7, 1.2, 0.8, 1 } },
	cues = { { 0.4, "dig", 1 }, { 14.8, "dig", 1 }, { 7.2, "thud", 0.3 }, { 20.1, "thud", 0.3 }, { 37.2, "chomp" }, { 38.8, "chomp" } },
}

-- Диметродон: греет парус. Поворачивает его к солнцу, наливается теплом, потом трясёт им от головы к хвосту, и парус звенит.
PART.crystal_dimetrodon = {
	moves = {
		{ "yard_lie", 0.4, 6.6, 0.8, 1 }, { "yard_stretch", 7.4, 2, 1, 1 }, { "yard_sniff", 11.4, 1.5, 0.7 }, { "tilt", 16.6, 1.4, 0.8, 1 }, { "yard_wag", 18.8, 2, 0.8, 1 }, { "roar", 27.1, 2.2, 0.9, 1 },
		{ "tilt", 31, 1.2, 0.8, -1 }, { "yard_eat", 32, 2.4, 0.7, 1 }, { "crouch", 40.6, 1.2, 0.5 }, { "yard_lie", 43.4, 6.2, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local sun = (hill(t, 1.2, 2.2, 6, 7.2) + hill(t, 44, 45.2, 48.8, 49.8)) * w -- подставил солнцу бок
		local ring = (hill(t, 9.4, 9.6, 10.6, 11.2) + hill(t, 15, 15.2, 16, 16.6) + hill(t, 28.1, 28.2, 29.2, 30) + hill(t, 34.6, 34.8, 35.6, 36.2)) * w
		for i, name in { "SailA", "SailB", "SailC" } do
			local late = t - 0.14 * i
			out[name] = V3(0, 0, 0.05 * sin(late * 1.3) - 0.16 * sun + 0.13 * ring * sin(late * 21))
		end
		out.Neck, out.Head = V3(0.1 * sun, 0.06 * sin(t * 0.8), 0), V3(0.08 * sun + 0.03 * sin(t * 1.5), 0, 0.1 * ring * sin(t * 21))
		out.Jaw = V3(-0.08 * sun * (1 + sin(t * 2.1)), 0, 0)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.05 * sin(t * 1.2 - 0.6 * i), 0.14 * sin(t * 0.8 - 0.8 * i) + 0.12 * ring * sin((t - 0.12 * i) * 21), 0)
		end
	end,
	hello = { { "yard_wag", 0.4, 2, 0.8, 1 }, { "tilt", 2.8, 1.2, 0.9, 1 } },
	watch = { { "tilt", 1.6, 1.4, 0.8, 1 }, { "look", 5, 1.4, 0.7, -1 } },
	cues = { { 9.6, "gust", 0.5 }, { 15.2, "gust", 0.5 }, { 28.1, "thud", 1.6 }, { 28.2, "roar", 1.2 }, { 34.8, "gust", 0.5 }, { 33, "chomp" } },
}

-- Тараска: спит и мурлычет на весь двор. Дышит боками, солнце на спине разгорается на вдохе, ухо гоняет невидимую муху, кончик хвоста живёт сам по себе.
PART.void_tarasque = {
	moves = {
		{ "yard_lie", 0.4, 7, 0.8, 1 }, { "yard_stretch", 7.8, 2.2, 1, 1 }, { "yard_sniff", 11.4, 1.5, 0.8 }, { "yard_lie", 16.2, 4.2, 0.8, -1 }, { "roar", 27.1, 2.2, 0.8, 1 },
		{ "yard_eat", 31.6, 2.8, 0.8, 1 }, { "crouch", 40.6, 1.2, 0.5 }, { "yard_lie", 43.4, 6.2, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap = (hill(t, 1.4, 2.4, 6.4, 7.4) + hill(t, 17, 17.8, 19.4, 20.2) + hill(t, 44.2, 45.2, 48.6, 49.6)) * w
		local air = sin(t * 2.1) -- вдох
		local fly = (hill(t, 3.6, 3.65, 4.1, 4.2) + hill(t, 18.2, 18.25, 18.7, 18.8) + hill(t, 46.6, 46.65, 47.2, 47.3)) * w
		out.Chest, out.Neck = V3(0.03 * nap * air, 0, 0), V3(-0.12 * nap - 0.03 * nap * air, 0.05 * sin(t * 0.7), 0)
		out.Head = V3(0.1 * nap + 0.02 * nap * sin(t * 40), 0, 0.12 * nap * sin(t * 0.5) + 0.1 * fly * sin(t * 24))
		out.Jaw = V3(-0.1 * nap * max(0, -air), 0, 0)
		out.Sun = V3(0, 0, 0.12 * sin(t * 0.9) + 0.06 * nap * sin(t * 30))
		out.EarL, out.EarR = V3(0, 0, -0.2 * nap - 0.5 * fly * abs(sin(t * 24))), V3(0, 0, 0.2 * nap)
		for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
			local late = t - 0.35 * i
			out[name] = V3((0.03 + 0.015 * i) * sin(late * 1.7), (0.05 + 0.03 * i) * sin(late * 1.1), 0.08 * i * hill((late * 0.2) % 1, 0.7, 0.75, 0.8, 0.92))
		end
	end,
	hello = { { "yard_sniff", 0.4, 1.4, 0.8, 1 }, { "tilt", 2.4, 1.4, 0.9, 1 } },
	watch = { { "tilt", 1.6, 1.4, 0.8, 1 }, { "look", 5, 1.4, 0.7, -1 } },
	cues = { { 2.6, "gust", 1.2 }, { 5.6, "gust", 1.2 }, { 28.1, "thud", 2.2 }, { 28.2, "roar", 0.8 }, { 33, "chomp" }, { 46, "gust", 1.2 } },
}

-- Теризинозавр: садовник. Аккуратно чешет снег когтями в ровные грядки, любуется, а если кто-то подошёл близко, прячет когти за спину.
PART.magma_therizino = {
	moves = {
		{ "yard_doze", 0.8, 5.6, 0.8, 1 }, { "yard_stretch", 6.8, 2.2, 0.8, 1 }, { "bow", 14.4, 3.2, 0.8, 1 }, { "tilt", 18.2, 1.5, 1, 1 }, { "bow", 21.2, 1.2, 0.5 }, { "stomp", 26.8, 2.2, 0.9, 1 }, { "yard_shame", 29.4, 2.4, 0.7, 1 },
		{ "tilt", 32.6, 1.3, 0.8, -1 }, { "yard_sniff", 40.4, 1.3, 0.6 }, { "yard_doze", 44, 5.4, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local rake = hill(t, 14.8, 15.2, 17.2, 17.6) * w
		local hide = (hill(t, 20.8, 21.2, 24, 24.6) + hill(t, 29.2, 29.4, 31.6, 32.2)) * w -- смотрят: руки за спину
		local comb = (hill(t, 7.2, 7.8, 8.2, 8.8) + hill(t, 40.6, 41, 42.4, 43)) * w
		for side, s in { L = -1, R = 1 } :: { [string]: number } do
			local pull = sin(t * 5.2 + (if s > 0 then 0 else pi))
			local hang = 0.05 * sin(t * 1.5 + s)
			out[`Arm{side}1`] = V3(hang + rake * (0.35 + 0.3 * pull) + 0.23 * comb, s * (-1.15 * hide + 0.25 * comb), 0)
			out[`Arm{side}2`] = V3(0.05 * sin(t * 1.5 + s - 0.6) + rake * (0.1 + 0.15 * sin(t * 5.2 + (if s > 0 then 0 else pi) - 0.7)) + 0.4 * comb, s * (-0.2 * hide + 0.25 * comb), 0)
			out[`Arm{side}3`] = V3(0.06 * sin(t * 1.5 + s - 1.2) - 0.7 * hide + 0.3 * comb + 0.12 * comb * sin(t * 14), 0, -0.2 * s * comb)
		end
		out.Crest = V3(0.05 * sin(t * 2.2) - 0.3 * hide + 0.2 * hill(t, 17.8, 18.2, 19.6, 20.2) * w, 0, 0.05 * sin(t * 1.7))
		out.Neck, out.Neck2 = V3(-0.1 * hide, 0.05 * sin(t * 0.8), 0), V3(-0.08 * hide, 0, 0.04 * sin(t * 1.1))
		out.Tail2 = V3(0.05 * sin(t * 1.3), 0.14 * sin(t * 1.1) + 0.2 * hill(t, 18, 18.4, 19.6, 20) * w * sin(t * 11), 0)
	end,
	hello = { { "yard_shame", 0.3, 1.5, 0.6, 1 }, { "tilt", 2.2, 1.4, 0.9, 1 } },
	watch = { { "tilt", 1.6, 1.4, 0.9, 1 }, { "bow", 5, 1.4, 0.5, -1 } },
	cues = { { 14.9, "dig", 0.9 }, { 16.1, "dig", 0.9 }, { 28.1, "thud", 1.4 }, { 7.6, "peck", 0.5 }, { 41.2, "peck", 0.5 } },
}

-- Птица-секретарь: старшина двора. Осматривает построение с горки, топчет воображаемую змею, на «смирно» раскрывает хохолок.
-- Броненосец: роет, от каждого шороха голову в сугроб, а грибы на спине от испуга пылят.
PART.shroom_armadillo = {
	moves = {
		{ "yard_dig", 0.3, 2.6, 1 }, { "yard_sniff", 6, 1.2, 0.9 }, { "yard_dig", 10.9, 1.3, 0.8, -1 }, { "yard_dig", 14.6, 1.8, 1, 1 }, { "shake", 30.6, 1.2, 1 }, { "yard_eat", 36.4, 3.2, 0.9, 1 }, { "yard_sniff", 43.2, 1.1, 0.8 }, { "yard_lie", 44.4, 4.4, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		-- Спрятался: морда в снегу, хвост торчит и дрожит.
		local hide = (hill(t, 16.7, 16.95, 19.2, 19.5) + hill(t, 27, 27.2, 30.2, 30.5)) * w
		local live = 1 - hide
		out.Chest = V3(0.04 * sin(t * 1.7) * live - 0.22 * hide, 0.06 * sin(t * 0.8) * live, 0)
		out.Head = V3(0.07 * sin(t * 1.9) * live - 0.95 * hide, 0.12 * sin(t * 1.1) * live, 0.05 * hide * sin(t * 30))
		out.Tail1 = V3(0.06 * sin(t * 1.6) + 0.5 * hide, 0.18 * sin(t * 1.4) * live + 0.3 * hide * sin(t * 15), 0)
		out.Tail2 = V3(0.05 * sin(t * 1.6 - 0.7) + 0.25 * hide, 0.2 * sin(t * 1.4 - 0.8) * live + 0.25 * hide * sin(t * 15 - 0.8), 0)
		local ear = 0.12 * sin(t * 2.2) + 0.5 * hide
		out.EarL, out.EarR = V3(ear + 0.3 * max(0, sin(t * 0.9)) ^ 12, 0, 0), V3(ear + 0.3 * max(0, sin(t * 1.1 + 2)) ^ 12, 0, 0)
		out.Jaw = V3(-0.12 * max(0, sin(t * 1.3)) ^ 6 * live, 0, 0)
	end,
	hello = { { "crouch", 0.3, 1.2, 0.8 }, { "yard_sniff", 1.7, 1.4, 1 }, { "yard_wag", 3.4, 1.6, 0.8 } },
	watch = { { "yard_sniff", 1.6, 1.2, 0.8 }, { "yard_dig", 4, 1.6, 0.7 }, { "crouch", 7, 1.2, 0.7 } },
	cues = { { 0.5, "dig", 1 }, { 1.7, "dig", 0.8 }, { 11, "dig", 0.7 }, { 14.8, "dig", 1 }, { 16.95, "thud", 0.4 }, { 20.1, "thud", 0.4 }, { 27.2, "thud", 0.4 }, { 37.2, "chomp" }, { 38.8, "chomp" } },
}
PART.dune_secretary = {
	moves = {
		{ "yard_doze", 47.6, 8, 0.8, 1 }, { "yard_preen", 6.4, 2.6, 1, 1 }, { "look", 14.9, 1.2, 0.9, 1 }, { "look", 16.4, 1.2, 0.9, -1 }, { "howl", 17.8, 1.8, 0.7, 1 }, { "bow", 30.6, 1.2, 0.7, 1 },
		{ "yard_strike", 36.9, 2, 1, 1 }, { "yard_strike", 39, 2, 1, -1 }, { "shake", 41.3, 1.1, 0.7 }, { "yard_preen", 45, 2.2, 0.8, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		-- «Смирно»: хохолок веером и крылья по швам, потом «вольно».
		local fan = (hill(t, 15, 15.1, 15.9, 16.5) + hill(t, 18.2, 18.3, 19.4, 20.2) + hill(t, 31, 31.1, 32.2, 32.9) + 0.7 * hill(t, 37.8, 37.9, 40.8, 41.4)) * w
		local wild = 0.06 * sin(t * 1.9)
		out.Crest, out.CrestL, out.CrestR = V3(wild + 0.35 * fan, 0, 0), V3(wild + 0.2 * fan, 0, 0.55 * fan + 0.05 * sin(t * 1.5)), V3(wild + 0.2 * fan, 0, -0.55 * fan - 0.05 * sin(t * 1.5 - 0.5))
		local open = (hill(t, 18.2, 18.5, 19.2, 19.9) + 0.6 * hill(t, 37.6, 37.8, 38.6, 39) + 0.6 * hill(t, 39.8, 40, 40.7, 41.2)) * w
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			out[`Wing{side}1`] = V3(-0.41 * open, -0.63 * open * s, (-0.3 * open + 0.03 * sin(t * 2)) * s)
			out[`Wing{side}2`] = V3(-0.3 * open, -0.5 * open * s, (-0.19 + 0.1 * sin(t * 17)) * open * s)
			out[`Wing{side}3`] = V3(-0.12 * open, -0.25 * open * s, (-0.12 + 0.14 * sin(t * 17 - 0.7)) * open * s)
		end
		out.Head = V3(0.04 * fan, 0, 0.03 * sin(t * 1.1))
	end,
	hello = { { "bow", 0.4, 1, 0.5, 1 }, { "tilt", 1.8, 1.4, 1, 1 } },
	watch = { { "look", 1.8, 1.2, 0.8, 1 }, { "tilt", 4.4, 1.2, 0.9, -1 }, { "yard_preen", 7, 2, 0.7 } },
	cues = { { 14.4, "thud", 0.6 }, { 21.15, "thud", 0.6 }, { 28.25, "skid" }, { 38, "peck" }, { 40.1, "peck" }, { 18.3, "gust", 0.6 } },
}

-- Кетцаль: стоит у двери, как у входа на показ. Меняет позу за позой, погоню останавливает развёрнутыми крыльями, на вой отвечает поклоном.
PART.nebula_quetzal = {
	moves = {
		{ "yard_preen", 1.2, 2.4, 0.9, 1 }, { "look", 7.4, 1.2, 0.8, -1 }, { "bow", 20.4, 1.2, 0.8, 1 }, { "yard_shame", 31.6, 2.2, 0.5, 1 }, { "shake", 33.8, 1.1, 0.8 }, { "yard_preen", 40.4, 2.2, 0.9, -1 }, { "look", 48.2, 1.2, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local left = hill(t, 4.2, 4.5, 6.4, 6.8) + hill(t, 43.4, 43.7, 45.2, 45.6)
		local right = hill(t, 15, 15.3, 16.8, 17.2) + hill(t, 45.4, 45.7, 47.2, 47.6)
		local both = hill(t, 18.2, 18.5, 19.8, 20.2) + 1.2 * hill(t, 27.2, 27.5, 30.6, 31.4)
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			local lift = (if s > 0 then left else right) * w
			local open = both * w
			local k = min(1, lift + open)
			local flap = open * 0.12 * sin(t * 6)
			out[`Wing{side}1`] = V3(0, -0.25 * open * s, (0.4 * (1 - k) - 0.6 * lift + 0.1 * open + 0.02 * sin(t * 2) + flap) * s)
			out[`Wing{side}2`] = V3(0, (0.5 * (1 - k) - 0.3 * open) * s, (0.8 * (1 - k) - 0.4 * lift + 0.1 * open + 0.03 * sin(t * 2 - 0.5) + 0.8 * flap) * s)
			out[`Wing{side}3`] = V3(0, (0.6 * (1 - k) - 0.3 * open) * s, (1.2 * (1 - k) + 0.1 * open + 0.03 * sin(t * 2 - 1) + 0.6 * flap) * s)
			for i = 1, 3 do
				out[`Tail{side}{i}`] = V3(0.07 * sin(t * 1.9 - 0.6 * i) - 0.12 * k, s * 0.14 * k + 0.08 * sin(t * 1.3 - 0.6 * i), 0)
			end
		end
		local pose = min(1, left + right + both) * w
		local side = (left - right) * w
		out.Crest = V3(0.05 * sin(t * 2.1) + 0.5 * pose, 0, 0)
		out.Neck = V3(0.05 * sin(t * 1.1) + 0.2 * pose, 0.06 * sin(t * 0.7), 0)
		out.Neck2 = V3(0.1 * pose, 0.2 * side, 0.04 * sin(t * 0.9))
		out.Head = V3(-0.3 * pose, 0.35 * side + 0.05 * sin(t * 1.3), 0.1 * side)
	end,
	hello = { { "tilt", 0.4, 1.2, 1, 1 }, { "bow", 2, 1.3, 0.8, -1 } },
	watch = { { "tilt", 1.5, 1.4, 0.9, 1 }, { "yard_preen", 4.6, 2, 0.7 }, { "look", 7.6, 1.2, 0.6, -1 } },
	cues = { { 4.4, "gust", 0.4 }, { 18.4, "gust", 0.6 }, { 27.4, "gust", 1 }, { 43.6, "gust", 0.4 }, { 45.6, "gust", 0.4 } },
}
-- Дракон инферно: спит, свернув крылья, и дымит во сне; с горки ревёт в полный размах, а после погони чихает и стесняется.
PART.inferno_dragon = {
	moves = {
		{ "yard_doze", 47.2, 8.4, 0.8, 1 }, { "yard_stretch", 6.4, 2.2, 0.9, 1 }, { "look", 14.9, 1.1, 0.7, 1 }, { "stomp", 20.9, 1.6, 0.5, 1 }, { "yard_shame", 30.8, 2, 0.6, -1 }, { "yard_eat", 37.2, 3.8, 0.8, -1 }, { "shake", 41.3, 1.2, 0.6 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local leap = hill(t, 13.9, 14.1, 14.7, 15.3) + hill(t, 20.6, 20.8, 21.2, 21.8)
		local roar = hill(t, 16.8, 17.2, 18.6, 19.2)
		local sneeze = hill(t, 29.2, 29.7, 29.85, 29.95)
		local open = clamp(leap + roar + 0.5 * hill(t, 6.6, 7, 8, 8.6) + 0.6 * sneeze, 0, 1) * w
		local shut = 1 - open
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			local beat = 0.35 * leap * w
			out[`Wing{side}1`] = V3(0, (0.65 * shut - 0.1 * open) * s, (0.2 * shut - 0.15 * roar * w + 0.02 * sin(t * 2) + beat * sin(t * 13)) * s)
			out[`Wing{side}2`] = V3(0, (0.5 * shut - 0.1 * open) * s, (0.4 * shut + 0.2 * open + 0.02 * sin(t * 2 - 0.5) + beat * sin(t * 13 - 0.6)) * s)
			out[`Wing{side}3`] = V3(0, (0.6 * shut - 0.1 * open) * s, (0.4 * shut + 0.3 * open + 0.03 * sin(t * 2 - 1) + beat * sin(t * 13 - 1.2)) * s)
		end
		local puff = hill(t, 29.9, 29.98, 30.1, 30.5)
		out.Neck = V3((0.1 * roar + 0.2 * sneeze - 0.5 * puff) * w + 0.03 * sin(t * 1.2), 0.06 * sin(t * 0.8), 0)
		out.Neck2 = V3((0.1 * roar + 0.25 * sneeze - 0.35 * puff) * w, 0, 0.04 * sin(t * 1.1))
		out.Head = V3((0.45 * roar + 0.2 * sneeze - 0.2 * puff + 0.04 * roar * sin(t * 45)) * w, 0, 0)
		out.Jaw = V3((-0.7 * hill(t, 16.95, 17.15, 18.5, 18.9) - 0.4 * sneeze - 0.6 * puff) * w - 0.05 * max(0, sin(t * 1.4)), 0, 0)
		for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
			out[name] = V3(0.04 * sin(t * 1.3 - 0.6 * i), (0.09 + 0.12 * roar * w) * sin(t * 1.5 - 0.7 * i), 0)
		end
	end,
	hello = { { "bow", 0.4, 1.2, 0.7, 1 }, { "yard_wag", 1.8, 2, 0.7, 1 } },
	watch = { { "tilt", 1.8, 1.4, 0.9, 1 }, { "yard_wag", 4.2, 2.2, 0.6, 1 }, { "bow", 7, 1.2, 0.5, -1 } },
	cues = { { 14.1, "gust", 1 }, { 14.9, "thud", 1.4 }, { 17, "roar", 1 }, { 20.8, "gust", 1 }, { 21.15, "thud", 1.3 }, { 21.6, "thud", 0.8 }, { 29.95, "gust", 0.7 }, { 38, "chomp" }, { 40, "chomp" } },
}
-- Удильщик: прячется, погасив огонёк, и забывает, что хвост видно. Остальное время удит всё подряд.
PART.toxic_angler = {
	moves = {
		{ "look", 0.6, 1.2, 0.8, 1 }, { "tilt", 6, 1.2, 0.9, 1 }, { "bow", 11, 1.2, 0.8, -1 }, { "shake", 30.6, 1.2, 1 }, { "yard_eat", 36.4, 3.2, 0.7, 1 }, { "look", 43.2, 1.1, 0.8, -1 }, { "yard_doze", 45.2, 4, 0.7, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local hide = (hill(t, 16.7, 16.95, 19.2, 19.5) + hill(t, 27, 27.2, 30.2, 30.5)) * w
		local fish = (hill(t, 1.6, 2, 3.2, 3.6) + hill(t, 10.9, 11.2, 12, 12.4) + hill(t, 39.8, 40, 40.4, 40.8)) * w -- закинул и подёргивает
		local nap = hill(t, 45.6, 46.4, 48.6, 49.2) * w
		local swim = 5
		for i, name in { "Tail1", "Tail2", "TailFan" } do
			out[name] = V3(0, (0.08 + 0.05 * i) * (1 - 0.6 * nap) * sin(t * swim - 0.7 * i) + (if hide > 0 then 0.06 * i * hide * sin(t * 21 - 0.8 * i) else 0), 0)
		end
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			out[`FinA{side}1`] = V3(0.1 * sin(t * 5), -0.35 * s * hide + 0.28 * s * sin(t * 5 + 0.6), 0.22 * s * sin(t * 5))
		end
		out.FinB, out.FinC = V3(-0.3 * hide, 0.1 * sin(t * 4.6), 0), V3(0, 0.1 * sin(t * 4.6 - 0.5), 0)
		out.Rod1 = V3(0.05 * sin(t * 2.2) - 0.45 * fish - 0.5 * nap - 0.95 * hide, 0.1 * sin(t * 1.5), 0)
		out.Rod2 = V3(0.07 * sin(t * 2.2 - 0.7) + 0.35 * fish + 0.1 * fish * sin(t * 13) + 0.1 * nap - 0.35 * hide, 0.1 * sin(t * 1.5 - 0.7), 0)
		out.Jaw = V3(0.18 + 0.1 * hide - 0.14 * nap * (0.5 + 0.5 * sin(t * 2)) - 0.1 * max(0, sin(t * 1.3)) ^ 6, 0, 0)
	end,
	hello = { { "crouch", 0.3, 1.2, 0.8 }, { "tilt", 1.7, 1.2, 0.9, 1 }, { "bow", 3.4, 1.2, 0.8, 1 } },
	watch = { { "tilt", 1.6, 1.2, 0.9, 1 }, { "bow", 4, 1.2, 0.7, -1 }, { "crouch", 7, 1.2, 0.7 } },
	cues = { { 16.95, "thud", 0.3 }, { 37.2, "chomp" }, { 38.8, "chomp" } },
}
-- Лунный мотылёк: порхает, спит, сложив крылья, и притворяется листом, когда его ищут.
PART.moon_moth = {
	moves = {
		{ "look", 0.6, 1.2, 0.8, 1 }, { "tilt", 2.2, 1.2, 0.9, -1 }, { "bow", 6, 1.2, 0.9, 1 }, { "tilt", 11, 1.2, 0.8, 1 }, { "shake", 30.6, 1.2, 0.8 }, { "yard_eat", 36.4, 3.2, 0.6, 1 }, { "look", 43.2, 1.1, 0.8, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local hide = (hill(t, 16.7, 16.95, 19.2, 19.5) + hill(t, 27, 27.2, 30.2, 30.5)) * w
		local shut = clamp(hide + hill(t, 45.6, 46.4, 48.6, 49.2) * w, 0, 1)
		local rush = (hill(t, 7, 7.2, 8.6, 9) + hill(t, 13, 13.4, 14, 14.4) + hill(t, 20, 20.2, 26.6, 27) + hill(t, 33.2, 33.6, 35.6, 36)) * w
		local live = 1 - shut
		local rate = 9
		local beat = t * rate
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			out[`WingF{side}1`] = V3(0, s * (1.2 * shut + live * (0.25 + (0.4 + 0.25 * rush) * sin(beat)) + 0.05 * hide * sin(t * 30)), -0.06 * s * live * cos(beat))
			out[`WingF{side}2`] = V3(0, s * (0.15 * shut + live * (0.3 + 0.2 * rush) * sin(beat - 0.9)), 0)
			out[`WingH{side}1`] = V3(0, s * (1.0 * shut + live * (0.2 + 0.32 * sin(beat - 0.3))), 0.03 * s * cos(beat))
			out[`Tail{side}1`] = V3(0.1 * sin(beat * 0.5 - 0.6), 0, 0)
			out[`Feel{side}1`] = V3(0.1 * sin(t * 2.3 + s) - 0.5 * hide, 0.12 * s * sin(t * 1.7), 0)
		end
		out.Abdo1 = V3(0.08 * live * sin(beat - 0.5), 0, 0)
		out.Abdo2 = V3(0.12 * live * sin(beat - 1), 0, 0)
	end,
	hello = { { "tilt", 0.3, 1.2, 1, 1 }, { "bow", 1.7, 1.2, 0.9, 1 }, { "tilt", 3.4, 1.4, 1, -1 } },
	watch = { { "tilt", 1.6, 1.2, 0.9, 1 }, { "bow", 4, 1.2, 0.8, -1 }, { "tilt", 7, 1.2, 0.9, -1 } },
	cues = { { 7.1, "gust", 0.3 }, { 20.2, "gust", 0.4 }, { 33.4, "gust", 0.3 }, { 37.2, "chomp", 0.5 } },
}
-- Наутилус: при любом шорохе прячет глаза за щупальца, на радостях раскручивается волчком, спит, свернув всё под себя.
PART.crystal_nautilus = {
	moves = { { "look", 0.6, 1.2, 0.7, 1 }, { "tilt", 2.4, 1.2, 0.9, -1 }, { "bow", 6, 1.2, 0.8, 1 }, { "tilt", 11, 1.2, 0.9, 1 }, { "bow", 36.4, 3, 0.7, 1 }, { "shake", 43.2, 1.2, 0.6 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local hide = (hill(t, 14.8, 15.1, 15.9, 16.6) + hill(t, 16.7, 16.95, 19.2, 19.6) + hill(t, 27, 27.2, 30.2, 30.8)) * w
		local peek = (hill(t, 17.6, 17.9, 18.4, 18.7) + hill(t, 28.4, 28.7, 29.2, 29.5)) * w -- выглянул одним глазом
		local nap = hill(t, 45.6, 46.4, 48.6, 49.2) * w
		local rush = (hill(t, 7, 7.2, 8.6, 9) + hill(t, 13, 13.4, 14, 14.4) + hill(t, 20, 20.2, 26.6, 27) + hill(t, 33.2, 33.6, 35.6, 36)) * w
		local eat = hill(t, 36.8, 37.2, 39.8, 40.2) * w
		for i, a in { "A", "B", "C", "D" } do
			for side, s in { L = 1, R = -1 } :: { [string]: number } do
				local late = i * 1.4 + (if s < 0 then 0.8 else 0)
				local up = if a == "A" then 1.7 elseif a == "B" then 0.9 else 0.2
				local shut = hide * (if s > 0 then 1 - 0.6 * peek else 1)
				local lift = up * shut - 0.5 * rush - 0.35 * nap + 0.16 * (1 - shut) * sin(t * 3.1 + late) + 0.35 * eat * sin(t * 9 + late)
				local inn = s * ((if a == "A" then 0.6 elseif a == "B" then 0.4 else 0) * shut + 0.25 * rush + 0.1 * sin(t * 2.3 + i))
				out[`Tent{a}{side}`] = V3(lift, inn, 0)
				out[`Tent{a}{side}2`] = V3(0.5 * lift + 0.14 * (1 - shut) * sin(t * 3.1 + late - 0.8), 0.5 * inn, 0)
			end
		end
		out.Crest = V3(0.03 * sin(t * 1.9), 0.04 * hide * sin(t * 34), 0)
	end,
	hello = { { "tilt", 0.3, 1.2, 1, 1 }, { "bow", 1.7, 1.2, 0.9, 1 }, { "tilt", 3.4, 1.4, 1, -1 } },
	watch = { { "tilt", 1.6, 1.2, 0.9, 1 }, { "bow", 4, 1.2, 0.8, -1 }, { "tilt", 7, 1.2, 0.9, -1 } },
	cues = { { 7.1, "gust", 0.3 }, { 20.2, "gust", 0.3 }, { 37.2, "chomp", 0.4 }, { 38.8, "chomp", 0.4 } },
}
-- Голубой слизень: всё липкое. Прячется, но усики торчат, на бегу хлопает плавниками, как бабочка, спит кляксой.
PART.candy_glaucus = {
	moves = { { "look", 0.6, 1.2, 0.8, -1 }, { "tilt", 2.6, 1.2, 0.9, 1 }, { "bow", 6, 1.2, 0.8, -1 }, { "tilt", 11, 1.2, 0.9, -1 }, { "bow", 36.4, 3, 0.7, -1 }, { "shake", 43.2, 1.2, 0.8 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local hide = (hill(t, 14.8, 15.1, 15.9, 16.6) + hill(t, 16.7, 16.95, 19.2, 19.6) + hill(t, 27, 27.2, 30.2, 30.8)) * w
		local rush = (hill(t, 4, 4.4, 5.4, 5.8) + hill(t, 7, 7.2, 9.6, 10) + hill(t, 13, 13.4, 14, 14.4) + hill(t, 20, 20.2, 26.6, 27) + hill(t, 33.2, 33.6, 35.6, 36)) * w
		local nap = hill(t, 45.6, 46.4, 48.6, 49.2) * w
		local glue = hill(t, 38.6, 39, 40, 40.2) * w -- прилип к еде и тянется
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			for i, name in { "A", "B", "C" } do
				local p = t * (3 + 8 * rush) - 0.7 * i + (if s < 0 then 0.5 * (1 - rush) else 0)
				local up = (0.12 + 0.4 * rush) * sin(p) - 0.3 * nap + 0.35 * hide
				out[`Fin{name}{side}`] = V3(0, 0.12 * s * cos(p) * (1 - nap), s * up)
				out[`Fin{name}{side}2`] = V3(0, 0, s * (0.7 * up + 0.12 * sin(p - 0.8)))
			end
			-- Спрятался, а усики торчат и водят по сторонам.
			out[`Ant{side}`] = V3(0.1 * sin(t * 2.7 + s) - 0.5 * rush - 0.6 * nap + 0.35 * hide, 0, s * (0.12 * sin(t * 2.1) + 0.3 * hide * sin(t * 5)))
		end
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.06 * sin(t * 1.7 - 0.6 * i), (0.1 + 0.14 * rush) * sin(t * (2 + 6 * rush) - 0.7 * i), 0)
		end
		out.Chest = V3(0.25 * glue + 0.04 * sin(t * 2), 0, 0)
		out.Jaw = V3(-0.25 * hill(t, 37, 37.2, 39.8, 40.1) * w * (0.5 + 0.5 * sin(t * 9)), 0, 0)
	end,
	hello = { { "tilt", 0.3, 1.2, 1, -1 }, { "bow", 1.7, 1.2, 0.9, -1 }, { "tilt", 3.4, 1.4, 1, 1 } },
	watch = { { "tilt", 1.6, 1.2, 0.9, -1 }, { "bow", 4, 1.2, 0.8, 1 }, { "tilt", 7, 1.2, 0.9, 1 } },
	cues = { { 7.1, "gust", 0.3 }, { 20.2, "gust", 0.3 }, { 37.2, "chomp", 0.4 }, { 38.8, "chomp", 0.4 } },
}
-- Морской конёк: сторож с хорошими манерами. Репетирует вальс на месте, погоню останавливает поклоном и поднятым копытцем.
PART.candy_hippocampus = {
	moves = { { "look", 8.2, 1.2, 0.8, 1 }, { "bow", 21.2, 1.2, 0.7, 1 }, { "yard_shame", 31.8, 2, 0.5, 1 }, { "shake", 34, 1.1, 0.6 }, { "look", 41.2, 1.2, 0.8, -1 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local waltz = (hill(t, 1.2, 1.8, 7.2, 7.8) + hill(t, 14.8, 15.3, 20, 20.6) + hill(t, 43.2, 43.8, 46.8, 47.4)) * w
		local stop = hill(t, 27.3, 27.5, 30.6, 31.4) * w
		local beat = t * 2 * math.pi / 1.05
		out.Chest = V3(-0.12 * stop, 0, 0.08 * waltz * sin(beat * 0.5))
		out.Neck = V3(0.05 * sin(t * 1.9) - 0.12 * stop, 0.14 * waltz * sin(beat * 0.5), 0.12 * waltz * sin(beat * 0.5 - 0.4))
		out.Head = V3(-0.1 * waltz + 0.15 * stop, 0.1 * waltz * sin(beat * 0.5 - 0.6), 0.14 * waltz * sin(beat * 0.5 - 0.8))
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			local step = max(0, sin(beat * 0.5 + (if s > 0 then 0 else math.pi)))
			local halt = if s < 0 then stop else 0
			out[`LegF{side}1`] = V3(0.55 * waltz * step + 0.9 * halt, 0, 0)
			out[`LegF{side}2`] = V3(-0.8 * waltz * step - 0.2 * halt, 0, 0)
			out[`LegF{side}3`] = V3(0.4 * waltz * step + 1.1 * halt, 0, 0)
			out[`Wing{side}1`] = V3(0, 0, s * (0.1 * sin(t * 6.5) + 0.5 * stop + 0.15 * waltz * step))
			out[`Wing{side}2`] = V3(0, 0, s * (0.14 * sin(t * 6.5 - 0.7) + 0.3 * stop))
			out[`Ear{side}`] = V3(0, 0, 0.12 * s * sin(t * 3.1 + s))
		end
		for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
			out[name] = V3(0.06 * sin(t * 2 - 0.6 * i), (0.05 + 0.08 * waltz) * sin(beat * 0.5 - 0.6 * i), 0)
		end
	end,
	hello = { { "bow", 0.4, 1.6, 1, 1 }, { "tilt", 2.4, 1.2, 0.8, -1 } },
	watch = { { "tilt", 2, 1.4, 0.9, 1 }, { "bow", 5, 1.4, 0.8, 1 }, { "tilt", 7.8, 1.4, 0.9, -1 } },
	cues = { { 27.5, "gust", 0.6 }, { 27.6, "trumpet", 0.5 } },
}
-- Кракен: восемь рук, и ни одной нечем заняться. Чешет корону, путает щупальца узлом и распутывает, еду передаёт по цепочке.
PART.candy_kraken = {
	moves = { { "look", 9.4, 1.2, 0.7, 1 }, { "stomp", 15, 1.6, 0.6, 1 }, { "stomp", 21.2, 1.4, 0.5, 1 }, { "yard_shame", 30.8, 2, 0.5, -1 }, { "shake", 41.4, 1.2, 0.6 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local knot = hill(t, 2, 3, 4.6, 5) * w
		local pull = hill(t, 3.6, 4.4, 4.7, 4.78) * w -- дёргает, узел лопается
		local pop = hill(t, 4.74, 4.84, 5, 5.8) * w
		local king = hill(t, 16.4, 17, 19.4, 20.2) * w -- на горке: все руки короной
		local rush = (hill(t, 13.9, 14.1, 14.8, 15.2) + hill(t, 20.6, 20.8, 28.6, 29.2)) * w
		local eat = hill(t, 37.2, 37.6, 40.8, 41.3) * w
		local nap = hill(t, 47, 48, 49.4, 50) * w
		for n, name in { "A", "B", "C", "D" } do
			for side, s in { L = 1, R = -1 } :: { [string]: number } do
				local p = t * 1.9 + n * 1.3 + (if s < 0 then 0.9 else 0)
				local live = (1 - 0.7 * nap) * (1 + 0.8 * rush)
				local pass = eat * max(0, sin(t * 4 - n * 1.1 + (if s < 0 then 0.5 else 0))) -- еда идёт из рук в руки
				local up = 0.55 * king + 0.35 * pop - 0.2 * nap
				local front = if name == "A" then 1 else 0
				out[`Tent{name}{side}`] = V3(0.07 * live * sin(p) + 0.3 * pass, s * (0.1 * live * sin(p * 0.8) - 0.55 * front * knot + 0.05 * front * pull * sin(t * 24)), -s * (0.05 * live * sin(p + 0.6) + up * (if name == "B" then 0.15 else 1)))
				out[`Tent{name}{side}2`] = V3(0.09 * live * sin(p - 0.9) + 0.25 * pass, s * (0.1 * live * sin(p * 0.8 - 0.8) - 0.35 * front * knot), -s * (0.09 * live * sin(p - 0.4) + 0.4 * up))
				out[`Tent{name}{side}3`] = V3(0.14 * live * sin(p - 1.8) - 0.3 * pass, 0, -s * (0.12 * live * sin(p - 1.4) - 0.3 * up))
			end
		end
		local itch = hill(t, 7, 7.5, 8.8, 9.3) * w
		out.TentBL3 = V3(0, 0, 0.5 * itch + 0.18 * itch * sin(t * 17))
		out.Head = V3(0.06 * sin(t * 1.3) + 0.12 * king, 0.08 * sin(t * 0.9), 0.12 * itch)
		out.Mantle = V3(-0.08 * rush, 0, 0.05 * sin(t * 1.3 - 0.6))
		out.Crown = V3(0.06 * sin(t * 1.3 - 1.1) + 0.12 * pop, 0, 0.05 * sin(t * 1.3 - 1.3) + 0.05 * itch * sin(t * 17))
		out.Jaw = V3(-0.3 * king - 0.25 * eat * max(0, sin(t * 8)) - 0.06 * max(0, sin(t * 1.6)), 0, 0)
	end,
	hello = { { "bow", 0.4, 1.2, 0.8, 1 }, { "tilt", 2, 1.4, 0.7, 1 } },
	watch = { { "tilt", 1.8, 1.4, 0.8, 1 }, { "bow", 4.6, 1.2, 0.5, 1 }, { "tilt", 7, 1.4, 0.8, -1 } },
	cues = { { 4.76, "thud", 0.6 }, { 14.1, "gust", 0.8 }, { 14.9, "thud", 1.4 }, { 17, "roar", 0.8 }, { 21.15, "thud", 1.3 }, { 38, "chomp" }, { 39.6, "chomp" } },
}
-- Кристальный дракон: переливается кольцами, любуется собой, на горке расправляется во всю длину, спит, свернув усы.
PART.crystal_dragon = {
	moves = { { "look", 6, 1.2, 0.7, 1 }, { "look", 15.2, 1.1, 0.8, -1 }, { "stomp", 21.2, 1.4, 0.5, 1 }, { "yard_shame", 30.8, 2, 0.5, -1 }, { "shake", 41.4, 1.2, 0.6 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local vain = (hill(t, 1, 1.6, 4.6, 5.2) + hill(t, 7.4, 7.9, 8.8, 9.3)) * w -- смотрит на свои когти то слева, то справа
		local roar = hill(t, 16.8, 17.2, 18.8, 19.4) * w
		local rush = (hill(t, 13.9, 14.1, 14.8, 15.2) + hill(t, 20.6, 20.8, 28.6, 29.2)) * w
		local eat = hill(t, 37.2, 37.6, 40.6, 41.1) * w
		local nap = hill(t, 47, 48, 49.4, 50) * w
		local side = sin(t * 1.5)
		for i = 2, 9 do
			local p = t * (1.5 + 3 * rush) - 0.62 * i
			local k = (1 + 1.6 * rush + 0.8 * roar) * (1 - 0.6 * nap)
			out[`Spine{i}`] = V3(0.02 * k * sin(p), (0.02 + 0.006 * i) * k * sin(p), 0.02 * k * cos(p))
		end
		out.Neck = V3(0.12 * roar - 0.2 * vain - 0.45 * eat - 0.5 * nap + 0.03 * sin(t * 1.2), 0.2 * vain * side, 0)
		out.Neck2 = V3(0.15 * roar - 0.3 * eat - 0.4 * nap, 0.15 * vain * side, 0.04 * sin(t * 1.1))
		out.Head = V3(0.3 * roar - 0.35 * vain + 0.5 * eat + 0.7 * nap + 0.03 * roar * sin(t * 43), 0.15 * vain * side, 0.12 * vain * sin(t * 1.5 - 0.7))
		out.Jaw = V3(-0.6 * hill(t, 16.95, 17.15, 18.7, 19.1) * w - 0.3 * eat * max(0, sin(t * 7)), 0, 0)
		out.Mane = V3(0.05 * sin(t * 2.6) - 0.15 * rush, 0.05 * sin(t * 2.1), 0)
		for s, k in { L = 1, R = -1 } :: { [string]: number } do
			local back = 0.5 * rush + 0.3 * nap
			out[`Whisk{s}1`] = V3(0.1 * sin(t * 2.6 + k), k * (0.12 * sin(t * 2.1) - back), 0.2 * k * roar)
			out[`Whisk{s}2`] = V3(0.16 * sin(t * 2.6 + k - 0.9), k * (0.18 * sin(t * 2.1 - 0.9) - back), 0)
			out[`Ear{s}`] = V3(-0.2 * rush, 0, k * (0.08 * sin(t * 3.3 + k) - 0.2 * back))
			local show = vain * (0.5 + 0.5 * k * side)
			out[`LegF{s}1`] = V3(0.45 * show + 0.3 * roar, -0.3 * k * show, -0.3 * k * roar)
			out[`LegF{s}3`] = V3(-0.3 * show, 0, -0.3 * k * roar)
		end
	end,
	hello = { { "bow", 0.4, 1.2, 0.7, 1 }, { "tilt", 2, 1.4, 0.6, 1 } },
	watch = { { "tilt", 1.8, 1.4, 0.7, 1 }, { "bow", 4.6, 1.2, 0.5, 1 }, { "tilt", 7, 1.4, 0.7, -1 } },
	cues = { { 14.1, "gust", 0.8 }, { 14.9, "thud", 1.4 }, { 17, "roar", 1 }, { 21.15, "thud", 1.3 }, { 38, "chomp" }, { 39.8, "chomp" } },
}
-- Астральный левиафан: огромный и медленный. Плавает на месте, на горке поёт, в погоне старается никого не задеть и виновато поджимает плавники.
PART.astral_leviathan = {
	moves = { { "bow", 6, 1.8, 0.5, 1 }, { "yard_shame", 30.8, 2, 0.4, -1 }, { "look", 34, 1.4, 0.5, 1 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local song = (hill(t, 16.4, 17, 19.4, 20.2) + 0.5 * hill(t, 2, 2.6, 4.4, 5)) * w
		local rush = (hill(t, 13.9, 14.1, 14.8, 15.2) + hill(t, 20.6, 20.8, 28.6, 29.2)) * w
		local sorry = hill(t, 30.6, 31, 32.8, 33.4) * w
		local eat = hill(t, 37.2, 37.6, 40.6, 41.1) * w
		local nap = hill(t, 47, 48, 49.4, 50) * w
		local p = t * 1.6 -- медленнее всех во дворе: масса
		local k = (1 + 0.7 * rush) * (1 - 0.5 * nap)
		out.Chest = V3(0.03 * sin(p + 0.4) + 0.08 * song, 0, 0)
		out.Head = V3(0.03 * sin(p + 0.8) + 0.16 * song - 0.1 * eat, 0.05 * sin(t * 0.7), 0.05 * song * sin(t * 2))
		out.Jaw = V3(-0.35 * song * (0.7 + 0.3 * sin(t * 5)) - 0.2 * eat * max(0, sin(t * 5)), 0, 0)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3((0.05 + 0.05 * i) * k * sin(p - 0.7 * i), 0, 0)
		end
		for s, q in { L = 1, R = -1 } :: { [string]: number } do
			out[`Fluke{s}`] = V3(0.22 * k * sin(p - 2.9), 0, 0.08 * q * k * sin(p - 2.9))
			out[`FinA{s}1`] = V3(-0.5 * sorry, -0.5 * q * sorry, q * (0.12 * k * sin(p - 0.6) - 0.3 * song))
			out[`FinA{s}2`] = V3(-0.5 * sorry, -0.5 * q * sorry, q * (0.17 * k * sin(p - 1.4) - 0.2 * song))
			out[`FinB{s}1`] = V3(0, 0, 0.14 * q * k * sin(p - 1.2))
			out[`FinB{s}2`] = V3(0, 0, 0.16 * q * k * sin(p - 2))
			out[`FinC{s}1`] = V3(0, 0, 0.12 * q * k * sin(p - 1.8))
		end
		out.Planet = V3(0, t * 0.5 % (2 * pi), 0)
		out.Ring = V3(0.08 * sin(t * 1.1), 0, 0.08 * cos(t * 1.1))
	end,
	hello = { { "bow", 0.4, 1.8, 0.6, 1 }, { "tilt", 2.6, 1.8, 0.5, 1 } },
	watch = { { "tilt", 1.8, 1.8, 0.5, 1 }, { "bow", 5, 1.8, 0.4, 1 } },
	cues = { { 14.1, "gust", 1.2 }, { 17, "trumpet", 0.6 }, { 20.8, "gust", 1.2 }, { 38, "chomp" }, { 39.8, "chomp" } },
}
-- Звёздный аномалокарис: глаза на стебельках смотрят в разные стороны, плавники бегут волной, в прятках торчат одни глаза.
PART.star_anomalocaris = {
	moves = { { "look", 5, 1, 0.6, 1 }, { "yard_wag", 9, 1.2, 0.7 }, { "tilt", 20.2, 1, 0.8, 1 }, { "shake", 31.2, 1, 0.6 }, { "look", 34, 1, 0.6, -1 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local rush = (hill(t, 3.9, 4.2, 10.2, 10.7) + hill(t, 12.4, 12.7, 14, 14.5) + hill(t, 19.6, 19.9, 26.2, 26.8)) * w
		local hide = hill(t, 27, 27.5, 30.2, 30.7) * w
		local eat = hill(t, 36.6, 37, 39.4, 40) * w
		local nap = hill(t, 45.4, 46.2, 49.2, 50) * w
		local play = hill(t, 15, 15.4, 18.4, 19) * w -- перебирает лапами, будто играет на пианино
		for i, name in { "A", "B", "C", "D", "E", "F", "G", "H", "I" } do
			local a = (0.2 + 0.12 * rush) * (1 - 0.7 * nap) * sin(t * (5.2 + 3 * rush) - i * 0.62) + 0.25 * hide
			out[`Fin{name}L`], out[`Fin{name}R`] = V3(0, 0, -a), V3(0, 0, a)
		end
		for i, name in { "Spine1", "Spine2", "Tail" } do
			out[name] = V3((0.03 + 0.02 * i) * sin(t * 2.2 - 0.6 * i), 0.08 * rush * sin(t * 9 - 0.8 * i), 0)
		end
		out.Head = V3(0.03 * sin(t * 1.7) - 0.15 * nap - 0.1 * eat, 0, 0.08 * play * sin(t * 4))
		out.Jaw = V3(-0.25 * eat * max(0, sin(t * 9)), 0, 0)
		for s, k in { L = 1, R = -1 } :: { [string]: number } do
			-- Глаза живут сами по себе: у каждого свой ритм.
			local p = t * 1.3 + (if k > 0 then 0 else 2.1)
			out[`Eye{s}`] = V3(0.35 * sin(p) * (1 - nap) - 0.7 * nap + 0.3 * rush, 0.4 * sin(p * 0.7) * (1 - nap), k * (0.25 * sin(p * 1.3) * (1 - nap) - 0.3 * hide))
			local tap = play * max(0, sin(t * 8 + (if k > 0 then 0 else pi)))
			out[`Arm{s}1`] = V3(0.05 * sin(t * 2 + k) + 0.25 * tap - 0.1 * eat, k * (0.05 + 0.1 * eat), 0)
			out[`Arm{s}2`] = V3(0.06 * sin(t * 2 + k - 0.6) - 0.35 * tap - 0.25 * eat * (0.5 + 0.5 * sin(t * 9)), 0, 0)
			out[`Arm{s}3`] = V3(0.08 * sin(t * 2 + k - 1.2) - 0.4 * tap - 0.45 * eat * (0.5 + 0.5 * sin(t * 9 - 0.6)), 0, 0)
			out[`Tail{s}1`] = V3(0, 0, 0.1 * k * sin(t * 2.2 - 2.3))
		end
	end,
	hello = { { "yard_wag", 0.4, 1.2, 0.8 }, { "tilt", 1.9, 1.2, 0.8, 1 } },
	watch = { { "tilt", 1.4, 1.2, 0.8, 1 }, { "yard_wag", 3.4, 1.2, 0.6 }, { "tilt", 6, 1.2, 0.8, -1 } },
	cues = { { 6.2, "thud", 0.4 }, { 37.4, "chomp" }, { 38.6, "chomp" } },
}
-- Рак-богомол: бой с тенью, глаза каждый по своим делам, погоню останавливает ударом по снегу.
PART.prism_mantis = {
	moves = { { "stomp", 27, 1.8, 0.9, 1 }, { "bow", 8.2, 1.2, 0.5 }, { "tilt", 21.4, 1.2, 0.8, 1 }, { "shake", 34, 1.2, 0.8 }, { "tilt", 48.4, 1.2, 0.7, -1 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local box = (hill(t, 1.4, 1.9, 5.8, 6.4) + hill(t, 14.8, 15.2, 20.2, 20.8) + hill(t, 43, 43.4, 45, 45.6)) * w
		local fold = hill(t, 25.8, 26.6, 27.9, 28) * w
		local stop = hill(t, 28, 28.06, 30.8, 31.6) * w
		local nap = hill(t, 45.8, 46.6, 48, 48.4) * w
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			-- Двойка: левой, правой, пауза.
			local u = (t * 0.9 + (if s < 0 then 0.17 else 0)) % 1
			local jab = box * (hill(u, 0.1, 0.14, 0.17, 0.32) + hill(u, 0.44, 0.48, 0.5, 0.64))
			local load = box * (hill(u, 0, 0.06, 0.08, 0.12) + hill(u, 0.34, 0.4, 0.42, 0.46))
			out[`Claw{side}1`] = V3(0.5 * box + 0.9 * jab - 0.6 * load - 0.5 * fold + 1.3 * stop - 0.3 * nap, 0.15 * s * (box + stop), 0)
			out[`Claw{side}2`] = V3(0.75 * box - 1.9 * jab + 0.6 * load + 1.9 * fold - 0.6 * stop + 0.6 * nap, 0, 0)
			out[`Eye{side}`] = V3(0.3 * sin(t * (if s > 0 then 1.9 else 1.4)) * (1 - stop) - 0.25 * stop - 0.4 * nap, 0.4 * sin(t * (if s > 0 then 1.3 else 1.7)) * (1 - stop), 0.35 * s * sin(t * 1.1 + s) * (1 - stop))
			out[`Tail{side}`] = V3(-0.1 * stop, 0, s * (0.35 * stop + 0.08 * sin(t * 1.3) + 0.03 * stop * sin(t * 30)))
			out[`Whisk{side}1`] = V3(0.1 * sin(t * 2.1 + s), 0.12 * sin(t * 1.6 + s), 0)
			out[`Ear{side}`] = V3(0, 0.15 * s * sin(t * 3.7), 0)
		end
	end,
	hello = { { "crouch", 0.4, 1.2, 0.7 }, { "tilt", 2, 1.2, 0.9, 1 } },
	watch = { { "tilt", 2, 1.2, 0.8, 1 }, { "crouch", 5, 1.2, 0.5 }, { "tilt", 7.6, 1.6, 0.9, -1 } },
	cues = { { 2.2, "gust", 0.2 }, { 3.3, "gust", 0.2 }, { 4.4, "gust", 0.2 }, { 28.02, "thud", 1.5 }, { 28.1, "gust", 1.2 } },
}
-- Гидра: спят по очереди, две дежурят. Боковые вечно цапаются, средняя их рассаживает; погоню останавливают хором.
PART.toxic_hydra = {
	moves = { { "stomp", 27, 1.8, 0.8, 1 }, { "yard_stretch", 6.6, 2, 0.7, 1 }, { "shake", 34, 1.2, 0.8 } },
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap = {
			BL = hill(t, 0.4, 1.2, 3, 3.8) + hill(t, 43.8, 44.8, 47.4, 48.2),
			A = hill(t, 2.6, 3.6, 5.8, 6.6) + hill(t, 46.4, 47.4, 49.2, 49.9),
			BR = hill(t, 4.6, 5.6, 8.4, 9.2) + hill(t, 41.8, 42.8, 45, 45.8),
		} :: { [string]: number }
		local fight = hill(t, 14.6, 15, 16.6, 16.9) * w
		local bark = hill(t, 16.7, 16.95, 17.7, 18.2) * w
		local stop = hill(t, 27.1, 27.4, 30.6, 31.4) * w
		local gossip = hill(t, 31.8, 32.3, 33.4, 33.9) * w -- шепчутся, глядя на мелкого
		for i, name in { "A", "BL", "BR" } do
			local s = if name == "BL" then 1 elseif name == "BR" then -1 else 0
			local z = nap[name] * w
			local wake = 1 - z
			local snap = fight * abs(s) * (0.5 + 0.5 * sin(t * 9 + (if s > 0 then 0 else pi)))
			out[`Neck{name}`] = V3(-0.45 * z + 0.05 * sin(t * 1.3 + 2 * i) * wake + 0.15 * stop - (if s == 0 then 0.35 * bark else -0.1 * bark), s * (-0.15 * fight - 0.35 * snap + 0.25 * bark + 0.15 * stop - 0.25 * gossip) + 0.08 * sin(t * 0.7 + 2 * i) * wake, 0)
			out[`Neck{name}2`] = V3(-0.35 * z + 0.05 * sin(t * 1.3 + 2 * i - 0.6) * wake + 0.15 * stop - (if s == 0 then 0.25 * bark else -0.2 * bark), s * (-0.2 * snap + 0.2 * bark - 0.2 * gossip), 0.05 * sin(t * 0.9 + i) * wake)
			out[`Head{name}`] = V3(0.35 * z + 0.07 * sin(t * 1.7 + i) * wake + 0.1 * stop + 0.04 * (stop + bark) * sin(t * 40 + i), s * (-0.7 * fight - 0.5 * gossip) + 0.16 * sin(t * 0.8 + 2 * i) * wake, 0.1 * sin(t * 0.6 + i) * wake + 0.12 * z)
			out[`Jaw{name}`] = V3(-0.5 * snap - (if s == 0 then 0.6 * bark else 0) - 0.55 * stop - 0.06 * z * (1 + sin(t * 2 + i)) - 0.12 * gossip * abs(sin(t * 8 + i)), 0, 0)
			out[`Tail{name}`] = V3(0.05 * sin(t * 1.6 + i), 0.12 * sin(t * 1.2 + 2 * i), 0)
			out[`Tail{name}2`] = V3(0.06 * sin(t * 1.6 + i - 0.7), 0.16 * sin(t * 1.2 + 2 * i - 0.7), 0)
			out[`Tail{name}3`] = V3(0.06 * sin(t * 1.6 + i - 1.4), 0.18 * sin(t * 1.2 + 2 * i - 1.4), 0)
		end
	end,
	hello = { { "crouch", 0.4, 1.2, 0.7 }, { "stomp", 2, 1.6, 0.5 } },
	watch = { { "crouch", 2, 1.2, 0.5 }, { "stomp", 5, 1.6, 0.4 } },
	cues = { { 15.2, "chomp", 0.8 }, { 15.9, "chomp", 0.8 }, { 16.95, "roar", 0.7 }, { 27.4, "roar", 0.8 }, { 28.2, "thud", 1.3 } },
}
-- Детёныш моржа: играет в почтальона. Честь отдаёт, поклажу нюхает, а отцовская фуражка всё время съезжает на глаза.
PART.walrus_pup = {
	moves = {
		{ "yard_sniff", 1.6, 1.4, 0.7 }, { "yard_eat", 2.8, 3.2, 0.6, 1 }, { "shake", 8.1, 1.1, 0.9 }, { "howl", 17.5, 2.2, 0.45, 1 }, { "stomp", 27.3, 1.4, 0.9, 1 }, { "stomp", 28.7, 1.2, 0.7, -1 },
		{ "tilt", 31.8, 1.2, 0.8, 1 }, { "yard_lie", 42.2, 7.2, 0.5, 1 }, { "yard_doze", 43.4, 4.8, 1, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap = hill(t, 43.2, 44, 47.8, 48.4) * w
		local air = sin(t * 2.4) -- вдох
		-- Фуражка сползла, вскинул голову, села как надо.
		local slip = (hill(t, 5.4, 6.6, 7.0, 7.12) + hill(t, 29.4, 30.4, 31, 31.12)) * w
		local toss = (hill(t, 6.82, 6.98, 7.04, 7.3) + hill(t, 30.82, 30.98, 31.04, 31.3)) * w
		local settle = 0
		for _, at in { 7.12, 31.12, 9.0, 28.12, 29.4 } do
			if t > at and t < at + 1 then
				settle += 0.16 * sin((t - at) * 21) * math.exp(-5 * (t - at)) * w
			end
		end
		out.Cap = V3(-0.3 * slip + 0.2 * toss + settle + 0.03 * nap * air, 0, 0.05 * sin(t * 0.8) + 0.12 * slip)
		out.Head = V3(0.34 * toss - 0.1 * slip + 0.02 * sin(t * 1.5), 0.05 * sin(t * 0.8), 0.05 * sin(t * 1.0 - 0.6) + 0.12 * nap)
		out.Neck = V3(0.14 * toss + 0.03 * sin(t * 1.2) + 0.03 * nap * air, 0, 0)
		local chew = hill(t, 3.2, 3.5, 5.6, 6) * w
		out.Jaw = V3(-0.42 * (hill(t, 17.9, 18.1, 18.35, 18.5) + hill(t, 18.6, 18.75, 19.1, 19.3)) * w - 0.1 * chew * max(0, sin(t * 9)) - 0.1 * nap * max(0, -air), 0, 0)
		-- Пухлые щёки дрожат: принюхался, жуёт, выдохнул во сне.
		local puff = (hill(t, 1.8, 1.95, 2.7, 2.9) + 0.7 * chew) * sin(t * 23) * w + nap * max(0, -air) * sin(t * 31)
		out.PadL, out.PadR = V3(0.1 * puff, 0.06 * nap * max(0, air), 0), V3(-0.08 * puff, -0.06 * nap * max(0, air), 0)
		out.Tail = V3(0.05 * sin(t * 1.6), 0.18 * sin(t * 1.3) + 0.3 * hill(t, 18, 18.3, 19.6, 20) * w * sin(t * 13), 0)
	end,
	hello = { { "howl", 0.4, 1.5, 0.45, 1 }, { "stomp", 2, 1.2, 0.6, 1 } },
	watch = { { "tilt", 1.6, 1.3, 0.9, 1 }, { "yard_sniff", 4.4, 1.5, 0.7 }, { "stomp", 8, 1.2, 0.5, -1 } },
	cues = { { 3.6, "chomp" }, { 5.2, "chomp", 0.7 }, { 7.1, "thud", 0.2 }, { 18, "yip" }, { 28.1, "thud", 1 }, { 29.4, "thud", 0.7 }, { 45.6, "gust", 0.3 } },
}
-- Трицератопс-купол: сторож с веером. Воротник дышит волной, на чужого раскрывается и клонит рога, отдыхает лёжа, сложив лучи.
local RAYS: { { name: string, a: number, side: number, i: number } } = {}
for i, letter in { "A", "B", "C", "D", "E", "F", "G" } do
	for _, side in if i == 1 then { 0 } else { -1, 1 } do
		table.insert(RAYS, { name = `Frill{letter}{if side == 0 then "" elseif side < 0 then "L" else "R"}`, a = math.rad(18.5) * (i - 1), side = side, i = i - 1 })
	end
end
PART.prism_ceratops = {
	moves = {
		{ "yard_sniff", 2, 1.5, 0.7 }, { "look", 4, 1.3, 0.6, 1 }, { "tilt", 7.2, 1.3, 0.7, -1 }, { "shake", 17.4, 1.3, 0.7 }, { "bow", 19, 1.4, 0.5 }, { "stomp", 27.4, 1.5, 0.8, 1 }, { "roar", 29.2, 2, 0.6, 1 }, { "tilt", 31.8, 1.2, 0.7, 1 },
		{ "yard_lie", 42.6, 6.8, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local nap = hill(t, 43.4, 44.4, 48.2, 49.2) * w
		local flare = (0.7 * hill(t, 17.3, 17.7, 19, 19.8) + hill(t, 28.9, 29.4, 31.2, 32)) * w -- раскрылся во всю ширь
		for _, q in RAYS do
			local a = 0.3 * nap - 0.26 * flare + (0.035 + 0.05 * flare) * sin(t * (1.5 + 2.2 * flare) - 0.6 * q.i) -- волна от верхнего луча к нижним
			out[q.name] = V3(-cos(q.a) * a, q.side * sin(q.a) * a, 0)
		end
		out.Jaw = V3(-0.3 * hill(t, 29.6, 29.9, 30.6, 31) * w - 0.05 * nap * max(0, sin(t * 2)), 0, 0)
		for i, name in { "Tail", "Tail2", "Tail3" } do
			out[name] = V3(0.03 * sin(t * 1.3 - 0.6 * i), (0.07 + 0.03 * i) * sin(t * 0.9 - 0.7 * i) * (1 - 0.6 * nap), 0)
		end
	end,
	hello = { { "bow", 0.4, 1.4, 0.7, 1 }, { "tilt", 2.4, 1.3, 0.9, 1 } },
	watch = { { "tilt", 1.6, 1.3, 0.8, 1 }, { "yard_sniff", 4.4, 1.5, 0.7 }, { "bow", 7.8, 1.4, 0.5 } },
	cues = { { 28.1, "thud", 1.6 }, { 29.7, "roar", 1 } },
}

-- Бык-осколок: нюхает снег, роет копытом, трубит; лёжа жуёт жвачку. Черепки над спиной медленно плавают.
PART.shatter_bull = {
	moves = {
		{ "stomp", 15, 1.3, 0.8, 1 }, { "roar", 16.9, 2.2, 0.8, 1 }, { "shake", 19.4, 1.1, 0.8 }, { "tilt", 29.2, 1.3, 0.7, -1 }, { "yard_sniff", 31, 1.5, 0.7 }, { "shake", 32.8, 1, 0.6 }, { "yard_eat", 37.1, 4.1, 0.9, -1 },
		{ "yard_sniff", 45.4, 1.5, 0.8 }, { "yard_lie", 47.4, 9.3, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		t = if t < 10 then t + 50 else t -- сон кончается уже на следующем круге дня
		local rest = hill(t, 48.4, 49.4, 55, 56) * w
		for i, name in { "FloatAL", "FloatAR", "FloatBL", "FloatBR" } do
			out[name] = V3(0.07 * sin(t * 1.3 - 1.4 * i), 0.05 * sin(t * 0.9 - 1.1 * i), 0.08 * sin(t * 1.1 - 1.7 * i))
		end
		for i, name in { "ManeA", "ManeB", "ManeC" } do
			out[name] = V3(0.04 * sin(t * 1.4 - 0.7 * i), 0, 0.03 * sin(t - 0.6 * i))
		end
		local chew = rest * max(0, sin(t * 5.5)) -- жвачка: челюсть ходит вниз и вбок
		out.Jaw = V3(-0.16 * chew - 0.4 * hill(t, 17.4, 17.7, 18.5, 18.9) * w, 0.1 * rest * cos(t * 5.5), 0)
		local flick = max(0, sin(t * 0.7)) ^ 8
		out.Tail = V3(0.05 * sin(t * 1.2), 0.1 * sin(t * 1.1) + 0.3 * flick * sin(t * 7), 0) -- отмахнулся
		for i, name in { "TailA", "TailBL", "TailBR", "TailCL", "TailCR" } do
			out[name] = V3(0.05 * sin(t * 1.5 - 0.5 * i), 0.1 * sin(t * 1.1 - 0.8) + 0.2 * flick * sin(t * 7 - 0.9), 0)
		end
	end,
	hello = { { "yard_wag", 0.4, 2.2, 0.8, 1 }, { "stomp", 1.8, 1.2, 0.6, 1 } },
	watch = { { "tilt", 1.6, 1.3, 0.8, 1 }, { "yard_sniff", 4.4, 1.5, 0.7 }, { "stomp", 7.8, 1.2, 0.5, -1 } },
	cues = { { 15.7, "thud", 1.2 }, { 17.5, "roar", 1 }, { 38, "chomp" }, { 40, "chomp" } },
}

-- Кобра-колесо: стоит на витке и покачивается. Капюшон дышит, язык пробует воздух, погремушка дрожит, когда любопытно.
PART.hoop_cobra = {
	moves = {
		{ "look", 15, 1.3, 0.7, 1 }, { "tilt", 17, 1.3, 0.8, 1 }, { "look", 19, 1.3, 0.7, -1 }, { "bow", 29.4, 1.5, 0.5 }, { "tilt", 32, 1.2, 0.7, -1 }, { "bow", 37.4, 3.2, 0.7 }, { "yard_sniff", 45.4, 1.5, 0.6 }, { "yard_doze", 47.6, 9, 0.8, 1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		t = if t < 10 then t + 50 else t -- сон кончается уже на следующем круге дня
		local nap = hill(t, 48.4, 49.6, 55.2, 56.4) * w
		local keen = (hill(t, 15, 15.5, 18.4, 19.2) + hill(t, 45.4, 45.7, 46.6, 46.9)) * w
		for i, name in { "Neck", "Neck2", "Neck3" } do -- качается, как перед дудочкой: голова остаётся почти на месте
			out[name] = V3(0.03 * sin(t * 1.1 - 0.7 * i) + 0.05 * nap, 0, 0.06 * sin(t * 0.9 - 0.9 * i) * (1 - 0.7 * nap))
		end
		out.Head = V3(0.02 * sin(t * 1.1 - 2.4) + 0.12 * nap, 0, 0.09 * sin(t * 0.9 - 1.1) * (1 - 0.7 * nap))
		for i, letter in { "A", "B", "C", "D", "E" } do
			for side, s in { L = -1, R = 1 } :: { [string]: number } do
				local a = (0.05 + 0.04 * keen) * sin(t * (1.6 + 2 * keen) - 0.5 * i) + 0.25 * nap
				out[`Hood{letter}{side}`], out[`Veil{letter}{side}`] = V3(0, s * a, 0), V3(0, s * (a * 1.2 - 0.03), 0)
			end
		end
		out.Tongue = V3(0.25 * max(0, sin(t * 1.7)) ^ 6 * sin(t * 30), 0, 0)
		out.Spine10 = V3(0.04 * sin(t * 1.3), (0.05 + 0.09 * keen) * sin(t * (1.5 + 24 * (if keen > 0.3 then 1 else 0))), 0)
	end,
	hello = { { "bow", 0.4, 1.5, 0.6, 1 }, { "tilt", 2.3, 1.3, 0.9, 1 } },
	watch = { { "tilt", 1.6, 1.3, 0.8, 1 }, { "look", 4.6, 1.4, 0.7, -1 }, { "tilt", 7.6, 1.3, 0.8, -1 } },
	cues = {},
}

-- Феникс: спит углём у костра, на горке раскрывается на весь двор, а погоню кончает взмахом.
PART.phoenix = {
	moves = {
		{ "yard_doze", 47.6, 8, 0.8, 1 }, { "yard_preen", 6.4, 2.6, 1, 1 }, { "look", 14.9, 1.2, 0.9, 1 }, { "howl", 17.4, 2.2, 0.9, 1 }, { "bow", 30.6, 1.4, 0.8, 1 }, { "yard_preen", 36.9, 2.6, 1, -1 }, { "shake", 40, 1.2, 0.9 }, { "yard_preen", 45, 2.2, 0.8, -1 },
	},
	raw = function(t: number, w: number, out: { [string]: Vector3 })
		local leap = hill(t, 13.9, 14.1, 14.7, 15.3) + hill(t, 20.6, 20.8, 21.2, 21.8)
		local glory = hill(t, 17.5, 17.9, 19.4, 20.2) + 0.8 * hill(t, 28.4, 28.7, 29.4, 30.1)
		local open = clamp(leap + glory, 0, 1) * w
		local shut = 1 - open + 0.45 * hill(t, 21.6, 22, 28.2, 28.6) * w -- в погоне крылья прижаты: рядом сторож
		for side, s in { L = 1, R = -1 } :: { [string]: number } do
			out[`Wing{side}1`] = V3(0, -0.3 * glory * w * s, (0.5 * shut + 0.03 * sin(t * 2) + 0.35 * leap * w * sin(t * 15)) * s)
			out[`Wing{side}2`] = V3(0, (0.6 * shut - 0.25 * glory * w) * s, (0.7 * shut + 0.03 * sin(t * 2 - 0.5) + 0.3 * leap * w * sin(t * 15 - 0.6)) * s)
			out[`Wing{side}3`] = V3(0, (0.5 * shut - 0.15 * glory * w) * s, (1.0 * shut + 0.03 * sin(t * 2 - 1) + 0.25 * leap * w * sin(t * 15 - 1.2)) * s)
		end
		-- Хвост: пять языков пламени, каждый со своим запаздыванием.
		for i, name in { "A", "B", "C" } do
			local lick = 0.07 * sin(t * 1.9 - 0.5 * i)
			out[`Tail{name}L1`] = V3(lick - 0.15 * open, 0.14 * open, 0.04 * sin(t * 1.3 - i))
			out[`Tail{name}R1`] = V3(0.07 * sin(t * 1.9 - 0.5 * i - 0.9) - 0.15 * open, -0.14 * open, -0.04 * sin(t * 1.3 - i))
		end
		out.Tail = V3(0.05 * sin(t * 1.9) - 0.2 * open, 0.06 * sin(t * 1.1), 0)
		out.Head = V3(0.12 * glory * w, 0, 0.03 * sin(t * 1.1))
		out.Jaw = V3(-0.45 * hill(t, 17.7, 17.9, 18.8, 19.1) * w, 0, 0)
	end,
	hello = { { "bow", 0.4, 1, 0.5, 1 }, { "tilt", 1.8, 1.4, 1, 1 } },
	watch = { { "look", 1.8, 1.2, 0.8, 1 }, { "tilt", 4.4, 1.2, 0.9, -1 }, { "yard_preen", 7, 2, 0.7 } },
	cues = { { 14.1, "gust", 0.8 }, { 14.9, "thud", 0.6 }, { 17.9, "gust", 0.8 }, { 20.8, "gust", 0.8 }, { 21.15, "thud", 0.6 }, { 28.5, "gust", 0.8 } },
}

---------------------------------------------------------------------------
-- Что делает на остановке: кусок своего дня { секунда, длится }. Ходил он раньше по часам, движения PART стоят на тех же секундах.
---------------------------------------------------------------------------
local WIN: { [string]: { [string]: { number } } } = {
	chief = { lie = { 47.3, 9.6 }, howl = { 14.8, 6 }, eat = { 37, 4.4 }, sniff = { 45.3, 1.7 }, shy = { 28.9, 5.2 } },
	guard = { post = { 1.5, 8 }, show = { 17, 3.6 }, stop = { 27.2, 6.2 }, wings = { 42.2, 7.4 } },
	imp = { dig = { 0.2, 3.7 }, listen = { 7.3, 1.5 }, sneeze = { 10.8, 1.5 }, howl = { 14.1, 6 }, hide = { 30.3, 3 }, eat = { 36.1, 4.2 }, groom = { 43, 5 } },
}
local FOR: { [string]: { [string]: { string } } } = { -- какие куски подходят к делу
	chief = { eat = { "eat" }, lie = { "lie" }, warm = { "lie", "howl" }, sniff = { "sniff", "eat" }, listen = { "howl" }, any = { "howl", "shy", "sniff" } },
	guard = { eat = { "post" }, lie = { "wings" }, warm = { "wings" }, listen = { "show" }, any = { "post", "show", "stop", "wings" } },
	imp = { eat = { "eat" }, lie = { "groom" }, warm = { "groom" }, sniff = { "dig", "sneeze" }, listen = { "listen", "howl" }, scratch = { "dig" }, sit = { "groom" }, any = { "dig", "groom", "listen", "howl", "hide" } },
}
local CALM: { [string]: { number } } = { chief = { 21.9, 28.1 }, guard = { 35, 41 }, imp = { 21, 26 } } -- здесь день пуст: кости вида просто дышат
local function idle(role: string, t: number): number -- туда и обратно по пустому куску
	local a = CALM[role]
	local long = a[2] - a[1]
	local u = t % (2 * long)
	return a[1] + (if u < long then u else 2 * long - u)
end

---------------------------------------------------------------------------
-- Зверь двора
---------------------------------------------------------------------------
type Ahead = { a: number, b: number, act: string, cx: number, cz: number, L: string?, tracks: { Walk.Track }, job: Play.Job } -- сцена следующего дела строится заранее
type Doing = { act: Walk.Act, scene: Play.Scene, point: Vector3, thing: Decor.Thing?, yard: any, job: Play.Job?, join: number? } -- point: место вещи в мире
local G = 85 -- тяжесть двора, как у прыжков плана
local REST = 0.4 -- за сколько гаснет поза оборванной сцены
type Fly = { t: number, way: ((number) -> Acting.Place)?, spot: CFrame, vel: Vector3, set: number? } -- оборван в полёте: way: вещь на месте, летит дальше путём сцены; нет: дугой на снег. set: сел
type Spin = { mid: Vector3, x: number, a: number, w: number, to: number, time: number } -- mid: вокруг чего, x: наклон, a: крен в миг обрыва, w: его скорость, to: ровно, time: за сколько
type Drop = { here: boolean?, on: Doing?, t: number, from: CFrame, fall: number, sink: number, time: number, g: number, fly: Fly?, walk: Vector3?, rise: number?, go: number?, spin: Spin?, land: boolean?, flat: number? } -- on: с какого дела сходит (вещь могут убрать), spin: докручивает оборванную бочку, rise: насколько вещь, распрямляясь, поднимет его за присед, go: скорость вверх в миг обрыва, walk: по снегу, шагом, с этой скоростью начал. Иначе спуск с вещи: откуда (оси двора), скорость вверх, сколько приседает и летит. land: только что прилетел на снег. flat: как поставлены лапы в прыжке (Beast), от сцены: иначе поза менялась за кадр
type Tuck = { x: number, v: number, goal: number, chains: { { number } } } -- x: насколько хвост поднят (меньше нуля) или поджат под себя, v: скорость, goal: куда ведут, chains: кости хвостов от корня
export type Pet = {
	role: string, kind: string, s: string, m: string, g: string, part: Part, rig: Rig.Rig, act: Acting.State, track: Walk.Track, c: number, at: CFrame, busy: boolean, -- kind: чей день, c: секунда двора, до которой он дожил
	extra: ((number) -> Acting.Place?)?, land: ((x: number, z: number) -> number)?, ride: any, due: Walk.Track?, -- дорога во двор и из него, на дорожку и обратно (YardDoor). land: где там какая земля, ride: весь этот бег, due: его место уже известно, а постромки ещё держат
	belt: ((number) -> Vector3)?, jog: any, see: Vector3?, -- бежит на общей дорожке (YardDoor.jog): насколько полотно уехало под ним к секунде c, подробности бега и лакомство, на которое смотрит
	size: number, parked: boolean?, gone: boolean?, shift: number?, look: number?, show: { any }?, since: number?, till: number?, -- size: во сколько раз крупнее мерок двора построен. parked: стоит в упряжке у двора, gone: убегает в заезд (оба живут по своим часам: shift). look: как крепко смотрит на хозяина, show: что делает в пути, off от since. till: когда добежит
	folds: { [string]: Vector3 }?, off: Vector3, turn: number, last: Vector3?, runs: boolean, age: number, doing: Doing?, done: number?, drop: Drop?, floor: ((x: number, z: number) -> number)?, rise: number, pull: number, air: boolean, -- done: начало дела, которое уже не играть. drop: спрыгивает с вещи, floor: пока опора под ним она. rise: скорость вверх. off, turn: насколько он ещё не догнал исправленный план
	rest: { t: number, raw: { [string]: Vector3 }?, aims: { any }, grip: { [string]: { any } }?, close: number }?, go: Vector3, -- rest: что осталось от оборванной сцены, гаснет за REST секунд. go: скорость тела
	tuck: Tuck?, ahead: Ahead?, slip: { v: Vector3, t: number, drag: boolean, jump: boolean }?, -- slip: погладили на бегу или на скольжении, докатывается
	hold: { t: number, path: (number) -> Acting.Place, moves: { any }, out: number?, keep: boolean, long: number, mood: string }?,
	gaze: Vector3?, owed: number, from: { [string]: CFrame }?, low: CFrame?, melt: number, soft: number, limb: { any }, bent: { CFrame }, lite: boolean?, warm: boolean?, -- warm: сцену проживает молча до первого показа, lite: вдали, рывка лапы не видно. from: прежняя поза, из неё перетекает за soft секунд
}
export type Yard = { base: CFrame, plot: number, player: any, pets: { Pet }, by: { [string]: Pet }, cue: (string, Pet, number) -> (), foot: ((CFrame, string, number) -> ())?, L: string?, list: { Decor.Thing }, F: Walk.Field?, crate: Vector3?, tracks: { Walk.Track } }

-- Вещи двора: расстановка и где они твёрдые. Считается, когда понадобилось.
function Life.field(yard: Yard): Walk.Field
	local L, crate = yard.player:GetAttribute("Decor") :: string?, Rules.crate(yard.player:GetAttribute("Crate"))
	if not yard.F or yard.L ~= L or yard.crate ~= crate then
		yard.L, yard.list, yard.crate = L, Decor.unpack(L), crate
		yard.F = Walk.land(yard.list, crate)
	end
	return yard.F :: Walk.Field
end

local BOUND: { [string]: { [string]: number } } = {
	chief = { step = 1.15 },
	imp = { duty = 0.34 },
}
function Life.new(yard: Yard, track: Walk.Track): Pet
	local rig, ribbon = Party.petRig(track.s, track.m, Party.home(track.s) * track.k, nil, if track.g ~= "" then track.g else nil)
	if ribbon then -- на бегу по двору лента висит клином
		ribbon:Destroy()
	end
	local pet = Life.wrap(yard, rig, track)
	-- Двор тесный, бегут не во всю силу: волк перебирает чаще, мелкий дольше висит в прыжке.
	local body: any = rig.anim.b or Beast.ready(rig)
	local bound = BOUND[pet.kind]
	if body.gait and bound then
		body.gait = table.clone(body.gait)
		for key, v in bound do
			body.gait[key] = v
		end
	end
	return pet
end

-- На земле крылья лежат вдоль тела, у феникса сходится и веер хвоста, у парящих плавники отведены назад: двор тесный. Углы правой стороны, левая зеркальна.
local SHUT: { [string]: { [string]: Vector3 } } = {
	phoenix = {
		Wing1 = V3(0.23, -0.9, -0.03), Wing2 = V3(0.08, -0.46, 0.1), Wing3 = V3(0.05, -0.17, -1.27),
		TailA1 = V3(0, -0.22, 0), TailB1 = V3(0, -0.5, 0), TailC1 = V3(0, -0.66, 0),
	},
	inferno_dragon = { Wing1 = V3(-0.55, -0.93, 0.16), Wing2 = V3(0.97, 0.72, 0.48), Wing3 = V3(0.2, -0.94, -0.64) },
	astral_leviathan = { FinA1 = V3(0.2, -1.2, 0), FinA2 = V3(0.08, 0.08, -0.25), FinB1 = V3(0.3, -1.2, 0.9), FinB2 = V3(0.05, 0.1, -0.14) },
	frost_narwhal = { Fin1 = V3(0.3, -0.65, 0.7), Fin2 = V3(0.14, -0.45, -0.44) },
}
local function shut(s: string): { [string]: { turn: Vector3, live: number, depth: number } }?
	if not SHUT[s] then
		return nil
	end
	local out = {}
	for name, v in SHUT[s] do
		local head, tail = string.match(name, "^(%u%l+%u?)(%d)$")
		local live = if string.sub(name, 1, 4) == "Wing" then 0.07 elseif string.sub(name, 1, 3) == "Fin" then 0.45 else 0.6
		out[`{head}R{tail}`] = { turn = v, live = live, depth = tonumber(tail) :: number }
		out[`{head}L{tail}`] = { turn = V3(v.X, -v.Y, -v.Z), live = live, depth = tonumber(tail) :: number }
	end
	return out
end

-- На сколько ему здесь можно раскрыть крылья: у забора, возле соседа и возле высокой чужой вещи держит сложенными.
local WING: { [string]: number } = { phoenix = 15, inferno_dragon = 13.5 } -- от середины до конца раскрытого крыла
local function expanse(yard: any, pet: any): number
	local reach = (WING[pet.s] or 0) * pet.track.k
	if reach == 0 then
		return 1
	end
	local at = yard.base:ToObjectSpace(pet.at)
	local over = 0
	local own = pet.doing and pet.doing.thing
	for i = -2, 2 do
		local p = at.Position + at.RightVector * reach * i / 2
		over = max(over, abs(p.X) - Walk.SIDE, Walk.FROM - p.Z, if abs(p.X) < Walk.GATE then 0 else p.Z - Walk.TO)
		for _, o in yard.pets do
			if o ~= pet then
				local d = (yard.base:PointToObjectSpace(o.at.Position) - p) * V3(1, 0, 1)
				over = max(over, o.track.body.R + 1 - d.Magnitude)
			end
		end
		for _, o in if yard.F then yard.F.boxes else {} do
			if o.t ~= own and o.h > p.Y + 0.3 * pet.track.body.tall then -- крыло растёт от плеча: низкое под ним проходит
				local dx, dz = max(0, abs(p.X - o.x) - o.hx), max(0, abs(p.Z - o.z) - o.hz)
				over = max(over, 1.5 - sqrt(dx * dx + dz * dz))
			end
		end
	end
	for side = -1, 1, 2 do -- раскрываясь, крыло идёт назад и вбок: у забора за спиной места на это нет
		local p = at.Position - at.LookVector * reach * 0.85 + at.RightVector * reach * 0.7 * side
		over = max(over, abs(p.X) - Walk.SIDE, Walk.FROM - 2 - p.Z, if abs(p.X) < Walk.GATE then 0 else p.Z - Walk.TO)
	end
	return 1 - ease(clamp(over / 3, 0, 1))
end

-- Любой зверь, которому дали путь во дворе.
function Life.wrap(yard: Yard, rig: Rig.Rig, track: Walk.Track): Pet
	local act = Acting.new(yard.base * CF(0, Rules.FLOOR, 0))
	act.soft, act.s = true, track.s
	act.shut = shut(track.s)
	local muzzle: { any } = {}
	for bone, text in Brow[track.s] or {} do
		if rig.index[bone] and bone ~= "Beard" then
			local n: { number } = {}
			for q in string.gmatch(text, "%S+") do
				table.insert(n, (tonumber(q) or 0) / 10)
			end
			for i = 1, #n, 3 do
				table.insert(muzzle, { rig.index[bone], V3(n[i], n[i + 1], n[i + 2]) * rig.scale })
			end
		end
	end
	act.muzzle = muzzle
	local limb = {}
	for _, node in rig.nodes :: any do
		if string.sub(node.name, 1, 3) == "Leg" or string.sub(node.name, 1, 4) == "Wing" or string.find(node.name, "^Arm%a3$") then -- у того, кто ходит на руках, ладонь ставится как стопа
			table.insert(limb, node)
		end
	end
	local kind = Rules.ROLE[track.s] or "chief"
	local pet: Pet = {
		role = track.role, kind = kind, s = track.s, m = track.m, g = track.g, part = PART[track.s] or PART[kind], rig = rig, act = act, size = track.k, track = track, c = -math.huge, at = CFrame.identity, busy = false,
		extra = nil, off = Vector3.zero, turn = 0, last = nil, runs = false, age = 0, doing = nil, done = nil, drop = nil, floor = nil, rise = 0, pull = G, air = false, hold = nil, gaze = nil, rest = nil, go = Vector3.zero, owed = 0, from = nil, low = nil, melt = 0, soft = 0.45, limb = limb, bent = {}, lite = nil, ahead = nil,
	}
	local print = if track.role ~= "visit" then kind elseif rig.gait == "biped" or rig.gait == "bird" then "guard" elseif rig.gait == "hop" then "imp" else "chief" -- чей след
	act.onFoot = function(name: string, p: Vector3)
		if pet.warm or p.Z < 0 or p.Z > Rules.TO then -- на дороге и на настиле следы не дворовые
			return
		end
		if yard.foot and not (name == "LegFL" or name == "LegFR") then -- задняя ступает в след передней
			local look = pet.at.LookVector
			yard.foot(act.base * CF(p.X, 0, p.Z) * CFrame.lookAt(Vector3.zero, (act.base:VectorToObjectSpace(look * V3(1, 0, 1)))), print, pet.rig.height)
		end
	end
	return pet
end

-- Где он по плану в эту секунду. Скорость и бег решает Life.step.
local function planned(pet: Pet, c: number): Acting.Place
	local extra = pet.extra and pet.extra(c)
	if extra then
		return extra
	end
	local x, z, w, y, tau, leg = Walk.place(pet.track, c)
	if tau and leg and leg.how == "leap" and tau > 0 and tau < 1 and pet.track.body.leg == 0 then -- парящему не от чего отскакивать и не обо что ударяться: та же дуга, но с разгоном и торможением
		x, z, w = Walk.place(pet.track, leg.a + ease(tau) * (leg.b - leg.a))
		y *= 4 * tau * (1 - tau)
	end
	return { at = CF(x + pet.off.X, y, z + pet.off.Z) * CFrame.Angles(0, w + pet.turn, 0), mood = if leg and leg.how == "run" then "run" else "idle", speed = 0, tau = tau, up = y, drag = false }
end
-- То же вместе со сценой у вещи: она может поднять его на вещь или подвинуть.
local function where(pet: Pet, c: number): Acting.Place
	local place, doing = planned(pet, c), pet.doing
	local path = doing and doing.scene.path
	if doing and path and not place.tau then
		local own = path(c - doing.act.a)
		own.at = place.at * own.at
		return own
	end
	return place
end
-- Пришёл новый план. Он совпадает со старым до секунды правки; если опоздал, зверь догоняет его плавно.
function Life.plan(pet: Pet, track: Walk.Track)
	if pet.c > -1e8 then
		local x, z, w = Walk.place(pet.track, pet.c)
		local x2, z2, w2 = Walk.place(track, pet.c)
		pet.off += V3(x - x2, 0, z - z2)
		pet.turn = Walk.wrap(pet.turn + w - w2)
		if pet.off.Magnitude > 12 then
			pet.off, pet.turn = Vector3.zero, 0
		end
	end
	pet.track = track
end

local function yawOf(at: CFrame): number
	local look = at.LookVector
	return math.atan2(-look.X, -look.Z)
end
-- Насколько он может повернуться на месте влево и вправо, не задев ни вещей, ни соседей.
function Life.swing(yard: Yard, pet: Pet, x: number, z: number, yaw: number): (number, number)
	local b = pet.track.body
	local lo, hi = Walk.swing(Life.field(yard), b, x, z, yaw)
	for _, other in yard.pets do
		if other ~= pet and other.c > -1e8 then
			local o = yard.base:ToObjectSpace(other.at)
			for d = 0, hi, 0.12 do
				if Walk.touch(b, x, z, yaw + d, other.track.body, o.X, o.Z, yawOf(o), 0.1) then
					hi = max(0, d - 0.12)
					break
				end
			end
			for d = 0, lo, -0.12 do
				if Walk.touch(b, x, z, yaw + d, other.track.body, o.X, o.Z, yawOf(o), 0.1) then
					lo = min(0, d + 0.12)
					break
				end
			end
		end
	end
	return lo, hi
end

-- Встал и повернулся к тому, на кого смотрят. Лежит и дальше лежит, только открыл глаза.
local function stay(yard: Yard, pet: Pet, at: CFrame, to: Vector3, moves: { Do }, mood: string)
	local p = at.Position
	local yaw = yawOf(at)
	local far = Walk.wrap(math.atan2(p.X - to.X, p.Z - to.Z) - yaw)
	local lo, hi = Life.swing(yard, pet, p.X, p.Z, yaw)
	if (far > hi or far < lo) and mood == "me" then -- прямо не повернуться: кругом
		local round = far - (if far > 0 then 2 else -2) * pi
		far = if round >= lo and round <= hi then round else far
	end
	local doing = pet.doing
	local lying = mood == "watch" and doing ~= nil and doing.act.act == "lie" and pet.kind == "chief"
	if lying then
		far = 0
	elseif mood == "watch" then
		far *= max(0, 1 - 0.7 / max(0.7, abs(far))) -- сторонний доворачивает голову, а не всё тело
	end
	far = clamp(far, lo, hi)
	local want = yaw + far
	local spin = if abs(far) < 0.02 then 0.1 else 0.35 + max(0.34, 1.3 / pet.track.body.whirl) * abs(far)
	spin = if mood == "watch" then spin else min(spin, Rules.TURN - 0.1) -- столько сервер отвёл на поворот к гостю
	local stops: { Acting.Stop } = { { 0, p.X, p.Z, yaw = yaw }, { spin / 2, p.X, p.Z, yaw = yaw + far / 2 }, { spin, p.X, p.Z, yaw = want } }
	local t = spin
	if mood == "hello" and pet.kind == "imp" and lo < -0.4 and hi > 0.4 then -- прыгает от радости
		for i = 1, 3 do
			t += if i == 1 then 0.5 else 0.3
			table.insert(stops, { t, p.X, p.Z, yaw = want })
			t += 0.42
			table.insert(stops, { t, p.X, p.Z, "leap", how = "leap", high = 1.6 + 0.5 * i, yaw = want + (if i == 2 then 0.35 else 0), sink = 0.2, set = 0.22 })
		end
	end
	table.insert(stops, { t + 600, p.X, p.Z, yaw = want })
	local path, down = Acting.path(stops), if pet.drop then pet.drop.sink + pet.drop.time + (if pet.drop.fly then 1.2 else 0.3) else 0 -- сперва слезет с вещи
	pet.hold = { t = 0, path = function(now: number): Acting.Place
		return path(max(0, now - down))
	end, moves = moves, out = nil, keep = lying, long = spin + down, mood = mood }
end

-- Запомнить позу и перелить из неё. Корпус перетекает до расчёта ног (Beast.settle), стоячие ноги ведёт Acting: влитые углами, они проваливаются сквозь опору.
-- all: зверя вернули из чужой сцены, ноги тоже были не свои.
local function keep(pet: Pet, soft: number, all: boolean)
	local from, own = {}, {}
	local anim = pet.rig.anim
	for _, l in if all or not anim.b then {} else anim.b.legs do
		for _, name in if l.down then l.bones else {} do
			own[name] = true
		end
	end
	for _, node in pet.rig.nodes :: any do
		if not own[node.name] then
			from[node.name] = node.rot
		end
	end
	anim.fade, anim.fresh = 1, true
	pet.from, pet.melt, pet.soft, pet.low = from, 0, soft, nil
end

-- Где он будет стоять, если двор замрёт на секунде stop: место и поворот в осях двора.
function Life.spot(pet: Pet, stop: number): (Vector3, number)
	if pet.hold then
		local at = pet.act.base:ToObjectSpace(pet.at)
		return at.Position, yawOf(at)
	end
	local at = planned(pet, stop).at
	return at.Position * V3(1, 0, 1), yawOf(at)
end
-- Позвали. Уже замер лицом к другому: поворачивается заново, отсюда.
function Life.call(pet: Pet)
	if pet.hold and not pet.busy then
		keep(pet, 0.4, false)
		local at = pet.act.base:ToObjectSpace(pet.at)
		local x, z, w = Walk.place(pet.track, pet.c)
		pet.off, pet.turn = V3(at.X - x, 0, at.Z - z), Walk.wrap(yawOf(at) - w)
		pet.hold = nil
	end
end

-- Сколько ещё поворачивается и бросает своё занятие, прежде чем сцена его возьмёт. nil: ещё не остановился.
function Life.left(pet: Pet): number?
	local hold = pet.hold
	return if hold and not hold.out then max(0, max(hold.long, 0.55) + 0.05 - hold.t) else nil
end
function Life.ready(pet: Pet): boolean
	return Life.left(pet) == 0
end

-- Перевороты куска дня: сперва всплывает на свою высоту, крутится вокруг середины, ровный опускается. Не успевает вернуться до конца дела: в этот раз без переворота.
-- Путём, а не углом кости: оборвут на спине, и его докрутит тот же спуск, что и сцены (rolled).
local ROLL = { mid = 0.42, up = 0.72, time = 0.75, early = 0.45, head = -0.3, tail = 0.52 } -- mid, up: доли роста; time: переворот на спину; early: за сколько до него всплывает; head, tail: на спине бивень и хвост прижаты к телу, а не свисают
local function rolls(pet: Pet, day: any, long: number): (((number) -> Acting.Place)?, ((t: number, w: number, out: { [string]: Vector3 }) -> ())?)
	local list = {}
	for _, q in pet.part.rolls or {} do
		local a = day.from + (q[1] - day.at) / day.rate
		if a - ROLL.early < day.from or a > day.from + day.long then
			continue
		end
		local last = long - 0.35 - ROLL.early
		if q[3] then
			local b = a + ROLL.time
			local c = min(day.from + (q[3] - day.at) / day.rate, last - ROLL.time)
			if c > b + 0.4 then
				table.insert(list, { a, b, c, c + ROLL.time })
			end
		else
			local b = a + (q[2] - q[1]) / day.rate
			if b <= last then
				table.insert(list, { a, b })
			end
		end
	end
	if #list == 0 then
		return nil, nil
	end
	local h = pet.rig.height
	local mid = V3(0, ROLL.mid * h, 0)
	local function turned(t: number): number
		for _, q in list do
			if t > q[1] and t < (q[4] or q[2]) then
				return if q[4] then 0.86 * pi * ease((t - q[1]) / (q[2] - q[1])) * (1 - ease((t - q[3]) / (q[4] - q[3]))) else 2 * pi * ease((t - q[1]) / (q[2] - q[1]))
			end
		end
		return 0
	end
	return function(t: number): Acting.Place
		local out: Acting.Place = { at = CFrame.identity, mood = "idle", speed = 0, up = 0, drag = false }
		for _, q in list do
			local on, off = q[1], q[4] or q[2]
			if t > on - ROLL.early and t < off + ROLL.early then
				local up = ease((t - on + ROLL.early) / (2 * ROLL.early)) * ease((off + ROLL.early - t) / (2 * ROLL.early))
				out.at = CF(0, ROLL.up * h * up, 0)
				if t > on and t < off then
					out.at *= CF(mid) * CFrame.Angles(0, 0, turned(t)) * CF(-mid)
					out.mid = mid
				end
			end
		end
		return out
	end, function(t: number, w: number, out: { [string]: Vector3 })
		local k = (0.5 - 0.5 * math.cos(turned(t))) * w
		for _, name in { "Head", "Tail", "Tail2", "Tail3" } do
			out[name] = (out[name] or Vector3.zero) + V3((if name == "Head" then ROLL.head else ROLL.tail) * k, 0, 0)
		end
	end
end
-- Простая сцена у вещи: понюхал, свой номер, посмотрел на хозяина.
local function plain(pet: Pet, info: Play.Info): Play.Scene
	local long, seed, act = info.to - info.from, info.seed, info.act
	local dir = if seed % 2 == 0 then 1 else -1
	if act == "meet" then -- нос к носу
		local moves = {}
		for _, m in pet.part.hello do
			table.insert(moves, { name = m[1], at = m[2] + 0.2 * (seed % 4), time = m[3], k = 0.8 * (m[4] or 1), dir = m[5] or dir })
		end
		return { moves = moves, look = { { 0, "thing", 0.9 } } }
	elseif act == "bowl" then
		return { moves = { { name = "yard_sniff", at = 0.1, time = 1.1, k = 0.8, dir = dir }, { name = "yard_eat", at = 1.1, time = long - 2.6, k = 1, dir = dir }, { name = "yard_wag", at = long - 2, time = 1.6, k = 0.7, dir = dir } }, look = { { 0, "thing", 0.9 }, { long - 1.4, "owner", 0.9 } } }
	elseif act == "wait" then -- прибежал на зов: сидит, глядит на хозяина, раз в несколько секунд зовёт по-своему
		local moves = { { name = "yard_sit", at = 0.25, time = long - 0.5, k = 1, dir = dir } }
		local at = 1.6
		while at < long - 3 do
			for _, m in pet.part.hello do
				if at + m[2] + m[3] < long - 1 and m[1] ~= "yard_listen" and m[1] ~= "crouch" then
					table.insert(moves, { name = m[1], at = at + m[2], time = m[3], k = 0.7 * (m[4] or 1), dir = m[5] or dir })
				end
			end
			at += 6.5
		end
		return { moves = moves, look = { { 0, "owner", 0.95 } } }
	elseif long < 3.4 or not info.thing and act == "look" then -- просто осматривается; остальные дела и без вещи играет: лёг, чистится
		local n = math.floor(info.from / 2) % 4 -- по часам: два осмотра подряд разные и у всех одинаковые
		if n == 2 then -- в тесном углу нагнётся и заденет забор или вещь
			local yard, at = info.yard :: any, info.spot
			local face = at.LookVector
			n = if yard.F and Walk.roomy(yard.F, Reach.of(pet.s, "stand", pet.track.k), at.X, at.Z, math.atan2(-face.X, -face.Z), nil, 0, -1.6) then 2 else 1
		end
		local name = if n == 0 then "tilt" elseif n == 1 then "look" elseif n == 2 then "yard_sniff" else "stomp" -- последний: переступает с ноги на ногу
		return { moves = { { name = name, at = 0.3, time = min(1.6, long - 0.4), k = 0.8, dir = dir } }, look = { { 0, if n == 0 then "owner" else "", 0.8 } } }
	end
	local list = FOR[pet.kind][act] or FOR[pet.kind].any
	local win = WIN[pet.kind][list[seed % #list + 1]]
	local from = 1.9
	local room = long - from - 0.9
	local rate = clamp(win[2] / max(0.5, room), 1, 1.3)
	local day = { from = from, at = win[1], long = min(room, win[2] / rate), rate = rate }
	local moves: { Play.Move } = { { name = "yard_sniff", at = 0.15, time = 1.8, k = 1, dir = dir } }
	for _, m in pet.part.moves do
		for _, back in { 0, 50 } do -- день был кольцом
			local at = (m[2] + back - day.at) / rate
			if at + m[3] / rate > 0 and at < day.long then
				table.insert(moves, { name = m[1], at = from + at, time = m[3] / rate, k = m[4] or 1, dir = m[5] or 1 })
			end
		end
	end
	local cues = {}
	for _, q in pet.part.cues do
		local at = (((q[1] :: number) - day.at) % 50) / rate
		if at < day.long then
			table.insert(cues, { from + at, q[2], q[3] or 1 })
		end
	end
	local path, raw = rolls(pet, day, long)
	return { moves = moves, cues = cues, day = day, path = path, raw = raw, look = { { 0, "thing", 0.9 }, { from, "", 0 }, { long - 1.3, "owner", 0.95 } } }
end
-- Стоит ли вещь на экране на своём месте: её могли взять пальцем раньше, чем об этом узнал сервер.
local function stands(yard: Yard, thing: Decor.Thing): boolean
	local y = YardDecor.all[yard.player]
	for _, it in if y then y.items else {} do
		local t = it.t
		if t.cx == thing.cx and t.cz == thing.cz and t.id == thing.id and t.r == thing.r then
			return not it.hold and not it.gone
		end
	end
	return y == nil
end
-- Щупальца шире места, которое зверь занимает: пока он ждёт или уходит, то, что зашло в вещь, отгибается от неё (от низкой вверх). В самом деле их ведёт сцена.
local SHY: { [string]: boolean } = { candy_kraken = true, crystal_nautilus = true }
local function shy(yard: Yard, pet: Pet, raw: { [string]: Vector3 }, busy: boolean, dt: number)
	if not SHY[pet.s] then
		return
	end
	local rig = pet.rig
	local folds: { [string]: Vector3 } = pet.folds or {}
	pet.folds = folds
	local base = pet.act.base:Inverse()
	local at = base * pet.at
	local near: { { thing: Decor.Thing, x: number, z: number, wide: number, up: number, off: Vector3 } } = {}
	if not busy then
		Life.field(yard)
		for _, thing in yard.list do
			local mid = Decor.at(thing).Position
			local off = V3(at.X - mid.X, 0, at.Z - mid.Z)
			if off.Magnitude < 1.3 * pet.track.body.tall + 9 then
				local it = Decor.items[thing.id]
				local wide = 1.75 * sqrt(it.w * it.w + it.d * it.d) + 0.1 * pet.track.body.tall + 0.5 -- дальше от середины вещь его не достанет
				table.insert(near, { thing = thing, x = mid.X, z = mid.Z, wide = wide * wide, up = Tops.peak(thing.id) + 1.4, off = if off.Magnitude > 0.1 then off.Unit else V3(0, 0, 1) })
			end
		end
	end
	for _, a in { "A", "B", "C", "D" } do
		for _, side in { "L", "R" } do
			local name = `Tent{a}{side}`
			local one, two, three = rig.index[name], rig.index[name .. 2], rig.index[name .. 3]
			local now = folds[name] or Vector3.zero
			local deep, turn = -9, Vector3.zero
			if two and #near > 0 then
				local root = base * rig.nodes[one].world.Position
				local p = base * rig.nodes[two].world.Position
				local tip = if three then base * rig.nodes[three].world.Position else p + (p - root)
				for u = 0, 1.75, 0.25 do
					local q = p:Lerp(tip, u)
					for _, w in near do
						if q.Y > w.up or (q.X - w.x) ^ 2 + (q.Z - w.z) ^ 2 > w.wide then
							continue
						end
						local thing, off = w.thing, w.off
						for _, gap in { 0, 0.5, 0.1 * pet.track.body.tall } do -- запас до стенки: щупальце толстое
							local top = Tops.yard(thing, q.X - off.X * gap, q.Z - off.Z * gap)
							local d = if top > 0.1 then top - q.Y - gap else -9
							if d > deep then
								deep = d
								local r = q - root
								turn = r:Cross(if d < 1.6 then V3(0, 1, 0) + 0.8 * off else off + V3(0, 0.3, 0)) / max(1, r.Magnitude)
							end
						end
					end
				end
			end
			if busy then
				now *= max(0, 1 - 6 * dt)
			elseif deep > -0.3 then
				now += at:VectorToObjectSpace(turn) * 6 * dt
			elseif deep < -1.4 then
				now -= if now.Magnitude > 0.01 then now.Unit * min(now.Magnitude, 0.8 * dt) else now
			end
			if now.Magnitude > 1.25 then
				now = 1.25 * now.Unit
			end
			folds[name] = now
			if now.Magnitude > 0.001 then
				raw[name] = (raw[name] or Vector3.zero) + now
				raw[name .. 2] = (raw[name .. 2] or Vector3.zero) + 0.6 * now
			end
		end
	end
end
-- Пока гладят, зверь повёрнут к хозяину, и сцена про хвост уже не знает: он поднимается над низкой вещью или поджимается под себя перед высокой. Заранее, по тому, куда тело поворачивается, и одним движением туда и обратно.
local TUCK, LEAD = { -0.35, 0.35, -0.6, 0.6, -0.85, -1.1 }, { 0, 0.15, 0.32, 0.5, 0.7 }
local function tuck(yard: Yard, pet: Pet, raw: { [string]: Vector3 }, dt: number)
	if SHY[pet.s] or not pet.hold and not pet.tuck then
		return
	end
	local nodes: { any } = pet.rig.nodes :: any
	local state: Tuck = pet.tuck or { x = 0, v = 0, goal = 0, chains = {} }
	if not pet.tuck then
		pet.tuck = state
		local at: { [number]: { number } } = {}
		for i, node in nodes do
			if string.sub(node.name, 1, 4) == "Tail" then
				local up = node.parent and at[node.parent]
				local chain = up or {}
				if not up then
					table.insert(state.chains, chain)
				elseif chain[#chain] ~= node.parent then -- развилка: ветка гнётся вместе со стволом
					chain = table.clone(chain)
				end
				table.insert(chain, i)
				at[i] = chain
			end
		end
	end
	if #state.chains == 0 then
		return
	end
	local tall = pet.track.body.tall
	local base = pet.act.base:Inverse()
	local at = base * pet.at
	local near: { { thing: Decor.Thing, x: number, z: number, wide: number, up: number } } = {}
	Life.field(yard)
	for _, thing in yard.list do
		local mid = Decor.at(thing).Position
		if (V3(at.X - mid.X, 0, at.Z - mid.Z)).Magnitude < 1.3 * tall + 9 then
			local it = Decor.items[thing.id]
			local wide = 1.75 * sqrt(it.w * it.w + it.d * it.d) + 0.5
			table.insert(near, { thing = thing, x = mid.X, z = mid.Z, wide = wide * wide, up = Tops.peak(thing.id) + 0.12 * tall })
		end
	end
	local spin = clamp(pet.rig.anim.turn or 0, -4, 4)
	local function clear(a: number): boolean -- пройдёт ли хвост, поднятый на a, мимо всех вещей
		for _, lead in LEAD do
			local later = at * CFrame.Angles(0, spin * lead, 0)
			for _, chain in state.chains do
				local root = nodes[chain[1]].world.Position
				local under: Vector3 = pet.at:PointToObjectSpace(root)
				local lift = later * CFrame.new(under) * CFrame.Angles(a - state.x, 0, 0) * pet.at.Rotation:Inverse()
				local last, step = root, Vector3.zero
				for n = 2, #chain + 1 do
					local p = if chain[n] then nodes[chain[n]].world.Position else last + 1.2 * step
					step = p - last
					for u = 0.5, 1, 0.5 do
						local q = lift * (last + u * step - root)
						for _, w in near do
							if q.Y < w.up and (q.X - w.x) ^ 2 + (q.Z - w.z) ^ 2 < w.wide then
								local top = Tops.yard(w.thing, q.X, q.Z)
								if top > 0.1 and top + 0.12 * tall > q.Y then
									return false
								end
							end
						end
					end
					last = p
				end
			end
		end
		return true
	end
	if #near == 0 or spin == 0 and state.x == 0 then
		state.goal = if pet.hold then state.goal else 0
	elseif not clear(state.goal) then
		for _, a in TUCK do
			if (state.goal == 0 or a * state.goal > 0) and abs(a) > abs(state.goal) and clear(a) then
				state.goal = a
				break
			end
		end
	elseif not pet.hold and abs(spin) < 1.2 and clear(0) then
		state.goal = 0
	end
	local w = if state.goal == 0 then 6 else 13
	state.v += ((state.goal - state.x) * w * w - 2 * w * state.v) * min(dt, 1 / 30)
	state.x += state.v * min(dt, 1 / 30)
	if not pet.hold and state.goal == 0 and abs(state.x) < 0.004 then
		pet.tuck = nil
		return
	end
	for _, chain in state.chains do
		for n, i in chain do
			local name = nodes[i].name
			raw[name] = (raw[name] or Vector3.zero) + V3(if n == 1 then state.x else 0.12 * state.x, 0, 0)
		end
	end
end
local function facts(yard: Yard, pet: Pet, act: Walk.Act): Play.Info
	local thing: Decor.Thing? = nil
	if act.cx >= 0 then
		Life.field(yard)
		for _, t in yard.list do
			if t.cx == act.cx and t.cz == act.cz then
				thing = t
			end
		end
	end
	local it = if thing then Decor.items[thing.id] else nil
	local point = yard.base * V3(act.x, Rules.FLOOR + (if it then min(it.h * 0.5, 3) elseif act.act == "meet" then 2 else 1.5), act.z)
	local alone = true
	for _, k in yard.tracks do
		for _, o in if k.role ~= pet.role then k.acts else {} do
			alone = alone and not (o.cx == act.cx and o.cz == act.cz and o.a < act.b and o.b > act.a)
		end
	end
	return {
		yard = yard, pet = pet, act = act.act, thing = thing, item = if thing then yard.base * Decor.at(thing) else nil, from = act.a, to = act.b, seed = math.floor(act.a * 20) % 9973 // 3 + #pet.role,
		point = point, fan = it ~= nil and it.fan == pet.s, long = act.b - act.a, alone = alone, body = pet.track.body, spot = planned(pet, act.a).at,
	}
end
local AHEAD, WAIT = 10, 0.35 -- за сколько секунд до дела начинает строить сцену; сколько зверь просто смотрит на вещь, если строить начали с опозданием
-- Сцены нет, а дело уже идёт: план переписали или зверя позвали. Пока достраивается, смотрит на вещь.
local LOOK: Play.Scene = { moves = {}, look = { { 0, "thing", 0.7 } } :: any }
local function fits(yard: Yard, pet: Pet, act: Walk.Act): Ahead?
	local q = pet.ahead
	return if q and q.a == act.a and q.b == act.b and q.act == act.act and q.cx == act.cx and q.cz == act.cz and q.L == yard.L then q else nil
end
local function plan(yard: Yard, pet: Pet, act: Walk.Act, info: Play.Info): Ahead
	if pet.ahead then
		Play.drop(pet.ahead.job)
	end
	local q: Ahead = { a = act.a, b = act.b, act = act.act, cx = act.cx, cz = act.cz, L = yard.L, tracks = yard.tracks, job = Play.plan(info) }
	pet.ahead = q
	return q
end
-- Следующее дело у вещи видно из плана: строит заранее, по кусочкам.
local function ahead(yard: Yard, pet: Pet) -- и гостю: иначе его сцена у всех началась бы позже, чем у вошедшего посередине
	for _, act in pet.track.acts do
		if act.a > pet.c and act.a < pet.c + AHEAD then
			if act.cx < 0 then
				return
			end
			Life.field(yard)
			local own = fits(yard, pet, act)
			if not own or own.tracks ~= yard.tracks and act.a - pet.c > 1 then -- пришёл новый план: соседи могли пойти иначе
				local info = facts(yard, pet, act)
				if info.thing and Rig.exists("decor_" .. (info.thing :: Decor.Thing).id) then
					local x, z, w, y = Walk.place(pet.track, act.a)
					info.spot = CF(x, y, z) * CFrame.Angles(0, w, 0)
					own = plan(yard, pet, act, info)
				end
			end
			if own then
				own.job.rush = act.a - pet.c < 2
			end
			return
		end
	end
end
local function begin(yard: Yard, pet: Pet, act: Walk.Act, late: boolean, new: boolean)
	Life.field(yard)
	local own = if late then nil else fits(yard, pet, act)
	local info = if own then own.job.info else facts(yard, pet, act)
	local thing, point = info.thing, info.point
	local job: Play.Job? = nil
	local scene: Play.Scene? = nil
	if late then -- в начало не попал: просто стоит рядом и смотрит
		scene = { moves = {}, look = { { 0, "thing", 0.7 } } :: any }
	elseif thing and Rig.exists("decor_" .. thing.id) and stands(yard, thing) then
		local wait = pet.c - act.a
		if own and (not own.job.co or wait > WAIT) then
			scene = Play.finish(own.job)
		elseif new or wait > WAIT then
			scene = Play.act(info)
		else
			if not own then
				info.wait = WAIT
				own = plan(yard, pet, act, info)
			end
			;(own :: Ahead).job.rush = true
			job, scene = (own :: Ahead).job, LOOK
		end
	elseif act.act == "bowl" then
		scene = Play.dish(info)
	end
	if pet.ahead and not job then
		Play.drop(pet.ahead.job)
		pet.ahead = nil
	end
	pet.doing = { act = act, scene = if scene then scene else plain(pet, info), point = point, thing = if late then nil else thing, yard = yard, job = job, join = nil }
end
-- Достроили: зверь ещё стоит на месте, поза сцены входит плавно. Не успели к сроку: в этот раз простая реакция, а не замерший кадр.
local function join(pet: Pet, doing: Doing, t: number)
	local job = doing.job :: Play.Job
	local wait = job.info.wait or 0
	if not job.co or t >= wait - 0.02 then
		doing.job, pet.ahead = nil, nil
		if job.co then
			Play.drop(job)
		end
		doing.scene = job.scene or plain(pet, job.info)
		doing.join = t
	end
end
-- Сцена увела его с места плана: спрыгивает обратно, а если недалеко и по снегу, доходит. must: место занято стойкой у хозяина, только прыжком.
-- sprung: насколько вещь под ним была прогнута.
local function down(pet: Pet, must: boolean?, sprung: number?, spin: Spin?, go: Vector3?)
	local from = pet.act.base:ToObjectSpace(pet.at)
	if spin then -- вверх ногами точка at уходит на две высоты середины: спуск считается от ровного тела с той же серединой
		local level = CFrame.Angles(0, yawOf(from), 0)
		from = level + from * spin.mid - level * spin.mid
	end
	local home = planned(pet, pet.c).at
	local d = from.Position - home.Position
	local far = (d * V3(1, 0, 1)).Magnitude
	local body = pet.track.body
	if body.leg == 0 or from.Y < 0.25 then -- по снегу шагом, парящий плывёт
		local roll = go or pet.go
		local land = body.leg > 0 and roll.Y < -6 and from.Y > -0.05 -- только что прилетел: встаёт на лапы и приседает, дальше не едет; кто падал на бок и уже ниже снега, поднимается плавно
		roll = if land then Vector3.zero elseif body.leg > 0 then roll * V3(1, 0, 1) else roll
		local turn = abs(Walk.wrap(yawOf(from) - yawOf(home)))
		if far > 0.05 or turn > 0.05 or abs(d.Y) > 0.05 or pet.go.Magnitude > 0.5 then
			pet.drop = { t = 0, from = from, fall = 0, sink = 0.15, time = max(0.6, if spin then spin.time else 0, (if body.leg == 0 then min(2.4, d.Magnitude / (body.speed * 0.6) * 1.5) else min(3.2, (far + abs(d.Y)) / (body.speed * 0.6) * 1.5)), turn * max(0.36, 0.9 / body.whirl) * 1.5), g = G, walk = roll, go = (go or pet.go).Y, spin = spin, land = land, flat = pet.rig.anim.flat }
			pet.off, pet.turn = Vector3.zero, 0
		end
	elseif from.Y > 0.25 or must then
		local up = sqrt(2 * G * (0.8 + far * 0.12))
		local rise = (sprung or 0) * (1 - YardDecor.back(0.34))
		pet.drop = { t = 0, from = from, fall = up, sink = 0.34, time = (up + sqrt(up * up + 2 * G * max(0, d.Y + rise))) / G, g = G, rise = rise, go = clamp(pet.go.Y, -8, 12) }
		pet.off, pet.turn = Vector3.zero, 0
	end
end
-- Бочку оборвали: в какую сторону и как быстро он крутился, чтобы докрутить до ровного, и скорость середины тела.
local function rolled(pet: Pet, doing: Doing): (Spin?, Vector3?)
	local path, t = doing.scene.path :: any, pet.c - doing.act.a
	local one: Acting.Place = path(t)
	local mid = one.mid
	if not mid then
		return nil, nil
	end
	local x, _, a = pet.act.base:ToObjectSpace(pet.at):ToEulerAnglesYXZ()
	local p1, r1 = one.at * mid, one.at.Rotation
	local two: Acting.Place = path(t - 0.02) -- тот же кадр, но чуть раньше
	local _, _, turn = (two.at.Rotation:Inverse() * r1):ToEulerAnglesYXZ()
	local w = turn / 0.02
	-- Почти ровный и ещё не разогнался: возвращается. Иначе крутит дальше до ровного.
	local to = if abs(w) < 1.5 or a * w > 0 and abs(a) < 0.35 or a * w < 0 then 0 else 2 * math.pi * math.sign(a)
	local time = clamp(1.8 * abs(to - a) / max(abs(w), 1), if pet.track.body.leg == 0 and abs(w) > 1.5 then 0.45 else 0.3, if abs(to - a) > 2.5 then 0.9 else 0.5) -- почти целый оборот докручивает с той же скоростью, а не быстрее
	if a * w > 0 and to == 0 then
		w = 0
	end
	local most = (3 * abs(to - a) + (if pet.track.body.leg == 0 and abs(w) > 1.5 then 2.5 else 0)) / time -- парящий крутился быстро, а докрутить осталось мало: чуть проскакивает ровное и возвращается, а не встаёт за кадр
	w = clamp(w, -most, most)
	local go: Vector3 = planned(pet, pet.c).at:VectorToWorldSpace((p1 - two.at * mid) / 0.02)
	return { mid = mid, x = x, a = a, w = w, to = to, time = time }, go
end
local function snow(_: number, _: number): number
	return 0
end
-- held: его тут же гладят. Стоит на снегу: остаётся, где был, на место вернётся потом.
local function over(pet: Pet, held: boolean?)
	local doing = pet.doing
	if not doing then
		return
	end
	pet.doing, pet.done = nil, doing.act.a -- оборванное второй раз не начинают
	-- Опора после обрыва: прогнутая вещь распрямляется вместе с ним, а не сквозь него.
	local sprung = 0
	local ground = doing.scene.ground
	if ground and pet.floor and doing.thing and stands(doing.yard, doing.thing) then
		local t0, since = pet.c - doing.act.a, pet.age
		pet.floor = function(x: number, z: number): number
			local calm = ground(x, z, -1)
			return calm + (ground(x, z, t0) - calm) * YardDecor.back(pet.age - since)
		end
		local here, n = pet.act.base:ToObjectSpace(pet.at), 0
		for _, l in pet.rig.anim.b.legs do
			if l.down then
				local q = here * V3(l.a.X, 0, l.a.Z)
				sprung += ground(q.X, q.Z, -1) - ground(q.X, q.Z, t0)
				n += 1
			end
		end
		sprung = if n > 0 then clamp(sprung / n, -2, 2) else 0
	end
	if doing.scene.path then
		local act: any = pet.act
		pet.rest = { t = 0, raw = pet.act.raw, aims = act.aims or {}, grip = act.grip, close = act.close or 1 }
		pet.act.fade = { p = act.mine or {}, free = act.held or {}, k = 1 }
	end
	if doing.scene.stop then
		doing.scene.stop()
	end
	if doing.scene.path and pet.last then
		if pet.air then -- в полёте не разворачиваются: сперва долетает
			local path, t0 = doing.scene.path :: any, pet.c - doing.act.a
			local on: boolean = doing.thing ~= nil and stands(doing.yard, doing.thing :: Decor.Thing)
			pet.drop = { t = 0, from = pet.act.base:ToObjectSpace(pet.at), fall = pet.rise, sink = 0, time = 0, g = pet.pull, flat = pet.rig.anim.flat, fly = {
				t = 0, way = if on then function(t: number): Acting.Place
					return path(t0 + t)
				end else nil :: any, spot = planned(pet, pet.c).at, vel = pet.act.vel, set = nil,
			}, on = doing }
			pet.floor = if on then pet.floor else nil
			return
		end
		if held and pet.at.Position.Y - pet.act.base.Y < -0.1 and pet.track.body.leg > 0 then -- гладят лежачего: встаёт, где лежал
			pet.drop = { t = 0, from = pet.act.base:ToObjectSpace(pet.at), fall = 0, sink = 0.05, time = 0.45, g = G, walk = Vector3.zero, here = true, go = pet.go.Y }
			pet.off, pet.turn = Vector3.zero, 0
		elseif not (held and pet.at.Position.Y - pet.act.base.Y < 0.25 and pet.track.body.leg > 0) then
			local spin, go = rolled(pet, doing)
			down(pet, false, sprung, spin, go)
		end
		local v = pet.go * V3(1, 0, 1)
		if held and v.Magnitude > 3 and not (pet.drop and pet.drop.walk and not pet.drop.here) then
			pet.slip = { v = v, t = 0, drag = pet.act.drag == true, jump = false }
		end
	end
	pet.floor = if pet.drop then pet.floor else nil
	if pet.drop then
		pet.drop.on = doing
	end
end
-- Долёт после обрыва. nil: сел, дальше решает down.
local function soar(d: Drop, fly: Fly, dt: number): Acting.Place?
	if fly.way then -- часы сцены в миг обрыва уже стоят на этом кадре
		local place = fly.way(fly.t)
		if fly.t == 0 and dt > 0 and (fly.spot * place.at.Position - d.from.Position).Magnitude < 1e-3 then -- гладят: часы двора встали на прошлом кадре
			fly.t = dt
			place = fly.way(dt)
		end
		fly.t += dt
		place.at = fly.spot * place.at
		return if place.tau and place.tau > 0 and place.tau < 1 then place else nil
	end
	fly.t += dt
	local p = d.from.Position + fly.vel * min(fly.t, fly.set or fly.t)
	local y = d.from.Y + d.fall * fly.t - d.g / 2 * fly.t * fly.t
	if y <= 0 then
		fly.set = fly.set or fly.t
	end
	local tau = if fly.set then 1 + (fly.t - fly.set) / 0.35 else 0.6
	return if tau < 2 then { at = CF(p.X, max(0, y), p.Z) * d.from.Rotation, mood = "idle", speed = 0, tau = tau, up = max(0, y), drag = false, flat = d.flat } else nil
end
local function fall(pet: Pet, home: CFrame): Acting.Place?
	local d = pet.drop :: Drop
	local t = d.t - d.sink
	if d.walk then
		if t >= d.time then
			return nil
		end
		local a, u = yawOf(d.from), ease(t / d.time)
		local p = (d.from.Position + d.walk * 0.12 * (1 - math.exp(-d.t / 0.12))):Lerp(home.Position, u) -- докатывается, а не встаёт колом
		if d.from.Y < -0.05 then -- парящий висел низко: сперва всплывает, лапы не остаются в снегу
			local time, up = min(d.sink + d.time, 0.5), home.Y - d.from.Y
			local v = min(1, d.t / time)
			p = V3(p.X, d.from.Y + up * ease(v) + clamp(d.go or 0, 0, 3 * up / time) * time * v * (1 - v) ^ 2 + min(0, d.go or 0) * d.t * math.exp(-d.t / 0.05), p.Z) -- уже вставал: с той же скоростью и встаёт, а не замирает на кадр
		end
		if d.land then -- последние вершки до снега долетает, а не сползает весь путь
			p = V3(p.X, home.Y + max(0, d.from.Y - home.Y - 14 * d.t), p.Z)
		end
		local place = CF(p) * CFrame.Angles(0, a + Walk.wrap(yawOf(home) - a) * u, 0)
		local s = d.spin
		if s and d.t < s.time then
			local v = d.t / s.time
			local far = s.to - s.a
			local r = s.a + s.w * s.time * v * (1 - v) * (1 - v) + far * v * v * (3 - 2 * v)
			place *= CF(s.mid) * CFrame.Angles(s.x * (1 - ease(v)), 0, 0) * CFrame.Angles(0, 0, r) * CF(-s.mid)
		end
		return { at = place, mood = "idle", speed = 0, tau = if d.land and d.t < 0.35 then 1 + d.t / 0.35 else nil, up = 0, drag = false, flat = d.flat }
	end
	if t > d.time + 0.35 then
		return nil
	elseif t < 0 then
		local u = d.t / d.sink
		local y = u * u * (3 - 2 * u) * (d.rise or 0) + u * (1 - u) ^ 2 * d.sink * (d.go or 0)
		return { at = d.from + V3(0, y, 0), mood = "idle", speed = 0, tau = t / d.sink, up = 0, drag = false, flat = 1 }
	elseif t >= d.time then
		return { at = home, mood = "idle", speed = 0, tau = 1 + (t - d.time) / 0.35, up = 0, drag = false }
	end
	local u, a = t / d.time, yawOf(d.from)
	local p = (d.from.Position + V3(0, d.rise or 0, 0)):Lerp(home.Position, u)
	local y = max(home.Y, d.from.Y + (d.rise or 0) + d.fall * t - d.g / 2 * t * t)
	return { at = CF(p.X, y, p.Z) * CFrame.Angles(0, a + Walk.wrap(yawOf(home) - a) * ease(u), 0), mood = "idle", speed = 0, tau = max(u, 0.001), up = max(0, y - p.Y), drag = false, flat = 1 - u }
end
-- Насколько дело сейчас в силе: входит и выходит плавно.
local function force(act: Walk.Act, t: number): number
	return ease(t / 0.35) * (1 - ease((t - (act.b - act.a) + 0.45) / 0.45))
end

-- clock: часы двора. eye: на кого смотреть, когда зверь замер (мир). mood: "watch" гладят другого, "hello" хозяин вернулся, "me" гладят этого, "glad" то же в тесноте.
function Life.step(yard: Yard, pet: Pet, dt: number, clock: Rules.Clock, eye: Vector3?, mood: string)
	if pet.busy then
		return
	end
	pet.age += dt
	local act, part = pet.act, pet.part
	local new = pet.c < -1e8
	local before = pet.c
	if new then
		pet.c = clock.t
		before = pet.c
		pet.at = act.base * planned(pet, pet.c).at -- двор замер, пока зверя строили: здоровается на своём месте, а не в начале координат
	end
	-- Свои секунды идут от кадра к кадру ровно и лишь подтягиваются к часам: часы сервера дрожат, а тело не должно.
	local gap = clock.t - pet.c
	local hold = pet.hold
	if abs(gap) > 4 then
		pet.c, before = clock.t, clock.t
		pet.off, pet.turn, pet.last = Vector3.zero, 0, nil
		if not hold then -- домой после ласки идёт своей дорогой, лапы там, где стоят
			table.clear(act.legs)
		end
	elseif not hold then
		pet.c += dt * clamp(clock.rate + gap * (if clock.stop then 4 else 0.6), 0, clock.rate + 0.5)
	end
	if pet.belt then -- стоит на полотне, а оно едет: земля под лапами сдвигается вместе с ним
		act.base = yard.base * CF(0, Rules.FLOOR, 0) * CF(-pet.belt(pet.c))
	end
	-- Догоняет исправленный план не быстрее шага.
	local off = pet.off.Magnitude
	if off > 0 and not hold then
		pet.off *= max(0, 1 - min(off * 5, 9) * dt / off)
	end
	if pet.turn ~= 0 and not hold then
		pet.turn -= math.sign(pet.turn) * min(abs(pet.turn), min(abs(pet.turn) * 6 + 0.1, 3) * dt)
	end

	if clock.stop and clock.held and clock.flag ~= "o" and clock.flag ~= "r" then
		if not hold and clock.rate < 0.02 and clock.stop - pet.c < 0.02 and eye then
			local list: { any } = {}
			for _, m: any in if mood == "hello" or mood == "glad" then part.hello elseif mood == "me" then {} else part.watch do
				table.insert(list, { name = m[1], at = m[2], time = m[3], k = m[4] or 1, dir = m[5] or 1 })
			end
			local doing = pet.doing
			if doing and not (mood == "watch" and doing.act.act == "lie" and pet.kind == "chief" and not doing.scene.path) then
				if not doing.scene.path then
					keep(pet, 0.35, false)
				end
				over(pet, true)
			end
			stay(yard, pet, if pet.drop and not pet.drop.here then planned(pet, pet.c).at else act.base:ToObjectSpace(pet.at), act.base:PointToObjectSpace(eye), list, mood)
			hold = pet.hold
		end
	elseif hold then
		if pet.drop and not pet.drop.walk then
			hold.t = min(hold.t, hold.long) -- ещё спрыгивает: сперва сядет
		elseif not hold.out then
			-- Отпустили: возвращается на своё место в плане и живёт дальше с той же секунды.
			pet.drop, pet.slip = nil, nil
			pet.off, pet.turn = Vector3.zero, 0
			local here, home = act.base:ToObjectSpace(pet.at), planned(pet, pet.c)
			local p, q = here.Position, home.at.Position
			local a = yawOf(here)
			local b = Walk.wrap(yawOf(home.at) - a)
			local lo, hi = Life.swing(yard, pet, p.X, p.Z, a)
			b = if b > hi and b - 2 * pi >= lo then b - 2 * pi elseif b < lo and b + 2 * pi <= hi then b + 2 * pi else b
			local t, gap, most = hold.t, (p - q).Magnitude, (if clock.flag == "r" then Rules.FAR else Rules.BACK) - 0.1
			local spin = if clock.flag == "" then max(0.2, 0.85 / pet.track.body.whirl) else 0.2 -- погладили и отпустили: часы его ждут, великан не крутится волчком
			if spin > 0.2 then
				most += 1.7
			end
			local size = pet.track.body.nose + pet.track.body.back
			if gap > max(4, 0.6 * size) then -- дальше полутуловища: поворачивается, бежит лицом вперёд и там доворачивает
				local d = a + Walk.wrap(math.atan2(p.X - q.X, p.Z - q.Z) - a)
				local e = d + Walk.wrap(yawOf(home.at) - d)
				local one, two, run = 0.2 + spin * abs(d - a), 0.2 + spin * abs(e - d), 0.3 + gap / 16
				local tight = min(1, most / (one + two + run)) -- не успевает: спешит всю дорогу поровну, а не одним рывком через полдвора
				one, two, run = one * tight, two * tight, run * tight
				hold.out = t + one + run + two
				hold.path = Acting.path({ { t, p.X, p.Z, y = p.Y, yaw = a }, { t + one, p.X, p.Z, yaw = d }, { t + one + run, q.X, q.Z, yaw = d }, { hold.out, q.X, q.Z, yaw = e }, { t + 900, q.X, q.Z, yaw = e } })
			else
				local time = min(most, 0.3 + max(0.42, spin) * abs(b) + gap / max(7, 0.45 * size)) -- рядом: переступает боком или пятится, а не крутится на месте ради трёх шагов
				hold.out = t + time
				hold.path = Acting.path({ { t, p.X, p.Z, y = p.Y, yaw = a }, { t + time / 2, (p.X + q.X) / 2, (p.Z + q.Z) / 2, y = p.Y / 2, yaw = a + b / 2 }, { t + time, q.X, q.Z, yaw = a + b }, { t + 900, q.X, q.Z, yaw = a + b } })
			end
		elseif hold.t >= (hold.out :: number) then
			pet.hold, hold = nil, nil
			act.moves, act.free = {}, false
			-- Пока шёл, план мог уйти дальше: догоняет его, а не перескакивает.
			local x, z, w = Walk.place(pet.track, pet.c)
			local on = act.base:ToObjectSpace(pet.at)
			local far = V3(on.X - x, 0, on.Z - z)
			if far.Magnitude < 12 then
				pet.off, pet.turn = far, Walk.wrap(yawOf(on) - w)
			end
		end
	end

	-- Дело началось, кончилось или исчезло из плана.
	local now = if pet.extra and pet.extra(pet.c) then nil else Walk.doing(pet.track, pet.c)
	now = if now and now.act == "gone" then nil else now
	local doing = pet.doing
	if doing and not (now and now.a == doing.act.a and now.act == doing.act.act and now.cx == doing.act.cx and (not doing.thing or stands(yard, doing.thing))) then
		if pet.c < doing.act.b - 0.1 and not doing.scene.path then
			keep(pet, 0.35, false)
		end
		over(pet)
	end
	if now and not pet.doing and not hold and not pet.drop then
		begin(yard, pet, now, now.a == pet.done or not new and pet.c - now.a > 0.6, new)
		local late: Doing = pet.doing :: any
		if new and not late.job and late.scene.path and pet.c - now.a > 0.3 and not pet.warm then -- вошёл посреди дела: клубок, хвост и мягкие кости ведутся от прошлого кадра, а его нет. Прожить последние 0,4 с молча и показать уже сложившуюся позу
			local to, from = pet.c, max(now.a + 0.02, pet.c - 0.4)
			local quick: Rules.Clock = table.clone(clock)
			quick.rate, quick.stop = 1, nil
			local age = pet.age
			pet.warm, pet.c = true, from
			for i = 1, 10 do -- сперва крупно, под конец по кадру: мягкое отстаёт на шаг, и шаг должен быть как в игре
				local step = if i > 5 then 1 / 60 else max(0, to - from - 5 / 60) / 5
				quick.t = pet.c + step
				Life.step(yard, pet, step, quick, eye, mood)
			end
			pet.warm, pet.c, pet.age = nil, to, age
			before = to
		end
	elseif now and pet.doing then
		pet.doing.act = now -- конец мог сдвинуться
	end
	doing = pet.doing
	if doing and doing.job then
		join(pet, doing, pet.c - doing.act.a)
	elseif not hold then
		ahead(yard, pet)
	end

	local place: Acting.Place
	local raw: { [string]: Vector3 } = {}
	local t, w = 0, 0
	local moves: { any } = {}
	local scene = if doing then doing.scene else nil
	if doing then
		t = pet.c - doing.act.a
		w = force(doing.act, t) * (if doing.join then ease((t - doing.join) / 0.3) else 1)
	end
	if hold then
		hold.t += dt
		w *= if hold.out then ease(1 - (hold.out - hold.t) / 0.5) else 1 - ease(hold.t / 0.55)
		act.t = hold.t
		act.free = hold.t > hold.long + 0.4 and not hold.keep and not hold.out
		place = hold.path(hold.t)
		if not hold.out then
			table.move(hold.moves, 1, #hold.moves, 1, moves)
		end
	else
		act.t = pet.c
		act.free = false
		place = where(pet, pet.c)
	end
	if pet.show and not hold then
		pet.since = pet.since or pet.c
		for _, m in pet.show do
			table.insert(moves, { name = m.name, at = pet.since + m.off, time = m.time, k = m.k, dir = m.dir })
		end
	end
	if pet.drop then
		local fly = pet.drop.fly
		local on = pet.drop.on
		if on and pet.floor and on.thing and not stands(on.yard, on.thing) then -- вещь убрали, пока он с неё сходит: под лапами её больше нет, там снег
			pet.floor, pet.drop.on = snow, nil
			if fly then
				fly.way = nil
			end
		end
		local still = if fly then soar(pet.drop, fly, dt) else nil
		if still then
			place = still
		elseif fly then
			pet.drop = nil
			down(pet, hold ~= nil)
			place = if hold then place else where(pet, pet.c)
		end
	end
	if pet.drop and not pet.drop.fly then
		pet.drop.t += dt
		local down = fall(pet, if hold then hold.path(0).at else place.at)
		place = down or place
		pet.drop = if down then pet.drop else nil
	end
	local slip = pet.slip
	if slip and slip.jump and not pet.drop then -- спрыгнул на своё место: докатился ещё в полёте
		slip, pet.slip = nil, nil
	end
	if slip then -- скорость гаснет за десятую секунды, а не за кадр
		slip.t += dt
		local left = if pet.drop and not pet.drop.walk then 1 - ease(clamp((pet.drop.t - pet.drop.sink) / pet.drop.time, 0, 1)) else 1
		slip.jump = pet.drop ~= nil and pet.drop.walk == nil
		place.at += slip.v * 0.12 * (1 - math.exp(-slip.t / 0.12)) * left
		place.drag = place.drag or slip.drag and slip.t < 0.35
		pet.slip = if hold or pet.drop then slip else nil
	end
	act.keys, act.since = {}, 0
	if scene then
		if not hold and scene.keys then
			act.keys, act.since = scene.keys :: any, act.t - t
		end
		for _, m in scene.moves do
			local u = (t - m.at) / m.time
			local k = if hold and hold.keep and m.name == "yard_lie" then m.k else m.k * w
			if u > 0 and u < 1 and k > 0.001 then
				table.insert(moves, { name = m.name, at = act.t - u * m.time, time = m.time, k = k, dir = m.dir })
			end
		end
		for _, q in if hold then {} else scene.cues or {} do
			local at = (doing :: Doing).act.a + q[1]
			if before < at and pet.c >= at and pet.c - at < 0.4 and not pet.warm then
				yard.cue(q[2], pet, q[3] or 1)
			end
		end
		if scene.raw then
			scene.raw(t, w, raw)
		end
	end
	if act.shut then
		local far = 0
		for name, v in raw do -- сцена сама машет крылом
			if string.sub(name, 1, 4) == "Wing" then
				far = max(far, ease((v.Magnitude - 0.1) / 0.3))
			end
		end
		act.fling, act.wide = far, if scene and not hold then w * expanse(yard, pet) else 0
	end
	act.moves = moves
	if part.raw then
		local calm: { [string]: Vector3 } = {}
		part.raw(idle(pet.kind, pet.age), 1, calm)
		local day = if scene then scene.day else nil
		local k = if day then w * ease((t - day.from) / 0.4) * (1 - ease((t - day.from - day.long + 0.4) / 0.4)) else 0
		if day and k > 0.001 then
			local show: { [string]: Vector3 } = {}
			part.raw((day.at + (t - day.from) * day.rate) % 50, 1, show)
			for name, v in show do
				calm[name] = (calm[name] or Vector3.zero):Lerp(v, k)
			end
			for name, v in calm do
				if not show[name] then
					calm[name] = v * (1 - k)
				end
			end
		end
		for name, v in calm do
			raw[name] = (raw[name] or Vector3.zero) + v
		end
	end
	local rest = pet.rest
	if rest then
		rest.t += dt
		local k = 1 - ease(rest.t / REST)
		local a: any = act
		a.fade.k = k
		-- Одна поза перетекает в другую: в оборванной уже есть покой этого вида, вторым слоем он ложиться не должен.
		for name, v in raw do
			raw[name] = v * (1 - k)
		end
		for name, v in rest.raw or {} do
			raw[name] = (raw[name] or Vector3.zero) + v * k
		end
		local aims = {}
		for _, q in rest.aims do
			local one = table.clone(q)
			one.k *= k
			table.insert(aims, one)
		end
		a.aims = if #aims > 0 and k > 0 then aims else nil
		a.grip = if rest.grip and k > 0.35 then rest.grip else nil
		a.close = if rest.close < 0.999 and k > 0 then 1 + (rest.close - 1) * k else nil
		if k <= 0 then
			pet.rest, a.fade, a.grip = nil, nil, nil
		end
	end
	shy(yard, pet, raw, scene ~= nil and scene.path ~= nil and not hold and t > 0.1 and t < (doing :: Doing).act.b - (doing :: Doing).act.a - 0.9, dt)
	tuck(yard, pet, raw, dt)
	act.raw = if next(raw) then raw else nil

	-- Взгляд ведут плавно: с одного на другого голова переходит, а не прыгает.
	local goal, k = nil :: Vector3?, 0
	if hold and not hold.out then
		goal, k = eye, 0.95
	elseif pet.see and not hold then
		goal, k = pet.see, 0.8
	elseif pet.look and not hold then
		goal, k = eye, pet.look
	elseif not hold and doing then
		local see
		for _, l in doing.scene.look or {} do
			if t >= l[1] then
				see = l
			end
		end
		if see and see[2] ~= "" then
			goal, k = if see[2] == "owner" then eye elseif see[2] == "thing" then doing.point else see[2], see[3] * w
		end
	end
	local at = Acting.follow(act, pet.rig.anim, place)
	if dt > 0 then
		local v = (at.Position - act.base:PointToObjectSpace(pet.at.Position)) / dt
		pet.go = if v.Magnitude < 60 then v elseif v.Magnitude < 90 then v.Unit * 60 else Vector3.zero
	end
	-- Скорость по тому, что вышло на самом деле: под неё подбирается шаг.
	local spot = at.Position * V3(1, 0, 1)
	local speed = if pet.last and dt > 0 then min((spot - pet.last).Magnitude / dt, 40) else 0
	pet.last = spot
	if dt > 0 then
		local was, air = pet.rise, place.tau ~= nil and place.tau > 0 and place.tau < 1
		pet.rise = if air then (at.Y - act.base:ToObjectSpace(pet.at).Y) / dt else 0
		pet.pull = if air and pet.air then clamp((was - pet.rise) / dt, 40, 120) else G
		pet.air = air
	end
	-- Опора: верх вещи, пока он на ней и пока с неё не слетел.
	local ground = scene and not hold and scene.ground
	if ground then
		pet.floor = function(x: number, z: number): number
			return ground(x, z, t)
		end
	elseif not pet.drop or pet.drop.t > pet.drop.sink + pet.drop.time * 0.6 then
		pet.floor = pet.land
	end
	act.ground, act.peak, act.zone = pet.floor, if ground then (scene :: any).peak else nil, if ground then (scene :: any).zone else nil
	pet.runs = place.mood == "run" and speed > (if pet.runs then 5.5 else 7)
	local mood2 = if pet.runs then "run" else "idle"
	at = act.base * at
	pet.at = at
	if scene and scene.step then
		scene.step(t, if hold then 0 else dt)
	end
	if goal then
		local was = pet.gaze or at * V3(0, pet.rig.height * 0.4, -12)
		local seen = was:Lerp(goal, 1 - exp(-dt * 6))
		pet.gaze = seen
		-- За спину не смотрит: голова не перекидывается с плеча на плечо.
		local front = at:PointToObjectSpace(seen) * V3(1, 0, 1)
		pet.rig.anim.gaze = { at = seen, k = k * ease((0.75 - front.Unit.Z) / 0.7) }
	else
		pet.gaze = nil
	end
	Animator.step(pet.rig, dt, at, mood2 :: any, speed)
	-- После сцены поза перетекает, а не прыгает.
	local moved = false
	if pet.from then
		pet.melt += dt
		local w = ease(pet.melt / pet.soft)
		for _, node in pet.rig.nodes :: any do
			local from = (pet.from :: any)[node.name]
			if from and node.parent then
				node.rot = from:Lerp(node.rot, w)
			end
		end
		local low = pet.low
		if low then -- сидел или лежал: таз тоже поднимается, а не прыгает
			pet.rig:place(pet.rig.root :: CFrame)
			local now = pet.rig:node("Body")
			pet.rig.root = low:Lerp(now, w) * now:Inverse() * (pet.rig.root :: CFrame)
		end
		if w >= 1 then
			pet.from, pet.low = nil, nil
		end
		moved = true
	end
	-- Сустав лапы и крыла не проворачивается быстрее тридцати радиан в секунду: отпущенная лапа доходит за два-три кадра.
	-- Двуногий в ровном ходу машет короткими костями быстро: отставшее бедро закидывало бы голень назад. Остальным хватает общего предела.
	local cap = 30 * dt
	if pet.lite then
		table.clear(pet.bent)
	end
	for i, node in if pet.lite then {} else pet.limb do
		local last = pet.bent[i]
		if last then
			local _, turn = (last:Inverse() * node.rot):ToAxisAngle()
			if abs(turn) > cap then
				node.rot, moved = last:Lerp(node.rot, cap / abs(turn)), true
			end
		end
		pet.bent[i] = node.rot
	end
	if moved then
		pet.rig:place(pet.rig.root :: CFrame)
	end
end

-- Кадр между позами у зверя вдали: лапы те же, тело едет дальше по своему пути.
function Life.glide(pet: Pet, clock: Rules.Clock)
	local rig: any = pet.rig
	if pet.busy or pet.hold or pet.drop or not rig.skin or not rig.root or pet.c < -1e8 then
		return
	end
	if pet.act.vel.Magnitude < 0.05 and pet.owed < 0.12 then -- стоит: ехать некуда
		return
	end
	local from, to = where(pet, pet.c).at, where(pet, pet.c + pet.owed * clock.rate).at
	if pet.belt then
		to = CF(pet.belt(pet.c) - pet.belt(pet.c + pet.owed * clock.rate)) * to
	end
	if (to.Position - from.Position).Magnitude > 0.004 then
		local base = pet.act.base
		table.insert(Rig.moveParts, rig.skin)
		table.insert(Rig.moveFrames, base * to * from:Inverse() * base:Inverse() * rig.root * rig.rest)
	end
end

-- Полотно встало: дальше зверь снова живёт в осях двора.
function Life.rebase(pet: Pet, base: CFrame)
	local act = pet.act
	local to = base * CF(0, Rules.FLOOR, 0)
	local by = to:PointToObjectSpace(act.base.Position)
	Acting.shift(act, by)
	if pet.last then
		pet.last += by
	end
	act.base = to
end

-- Зверя забирает сцена поглаживания и возвращает.
function Life.take(pet: Pet)
	over(pet)
	pet.busy, pet.drop, pet.floor, pet.act.ground, pet.act.keys, pet.act.since = true, nil, nil, nil, {}, 0
end
function Life.give(pet: Pet, at: CFrame)
	pet.busy = false
	keep(pet, 0.45, true)
	pet.low = pet.rig:node("Body")
	table.clear(pet.bent)
	pet.at, pet.last = at, nil
	table.clear(pet.act.legs)
	pet.act.pos = nil
	local p = pet.act.base:ToObjectSpace(at)
	local yaw = yawOf(p)
	if pet.hold then
		pet.hold.out = nil
		pet.hold.path = Acting.path({ { 0, p.X, p.Z, y = p.Y, yaw = yaw }, { 900, p.X, p.Z, y = p.Y, yaw = yaw } })
	end
end
Life.ease, Life.hill, Life.planned, Life.over = ease, hill, planned, over
return Life
