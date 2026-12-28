--!strict
-- Спящий король йети: где стоят щекотуны, как копится смех, чем он кончается. Только числа: по ним рисует клиент и проверяет сервер.
-- Состояние йети одно на всех, лежит строкой у Workspace ("Doze"). Смех считается от секунды и скорости, по сети идёт только смена.
local Doze = {}
local CF, A = CFrame.new, CFrame.Angles

Doze.AT = CF(96, 0, -150) * A(0, math.pi / 2, 0) -- пещера: мордой к дороге, между забором и крайней площадкой. Логово вступления (IntroDen) стоит здесь же, но повёрнуто по-своему
Doze.K = 1.6414 -- мерка лепки йети в studs
Doze.SPOTS = 4 -- по двое на пятку
Doze.REACH = 17 -- с какого расстояния зовёт кнопка
-- Стопы сидящего в осях места, в мерках лепки: щиколотка и куда глядит подошва.
Doze.FOOT = { L = CF(-5.4, 1.75, -7) * A(0, 0.42, 0), R = CF(5.4, 1.75, -7) * A(0, -0.42, 0) }
local function spot(foot: CFrame, x: number, turn: number): CFrame -- turn: развёрнут от подошвы наружу, к зрителю
	local at = foot * CF(x, 0, -3.9)
	return Doze.AT * CF(at.X * Doze.K, 0, at.Z * Doze.K) * at.Rotation * A(0, math.pi + turn, 0)
end
local SPOT = { spot(Doze.FOOT.L, 1.1, -0.75), spot(Doze.FOOT.R, -1.1, 0.75), spot(Doze.FOOT.L, -2.3, -0.45), spot(Doze.FOOT.R, 2.3, 0.45) }
-- Где стоит щекотун: вполоборота к подошве. Нечётные у левой, чётные у правой; сначала занимают внутренние: зритель сбоку, подошву видно.
function Doze.spot(i: number): CFrame
	return SPOT[i]
end
-- Корзина с перьями: к ней подходят, вынимают своё перо и с ним крадутся к пятке. pick: где у неё стоит щекотун, лицом к ней. Внутренние сбоку, ближе к королю, наружные у дороги: уходя к пяткам, никто не проходит сквозь соседа.
Doze.BASKET = Doze.AT * CF(-0.4, 0, -25)
function Doze.pick(i: number): CFrame
	local a = ({ -2.2, 2.2, -0.68, 0.68 })[i] or 0
	local at = Doze.BASKET * CF(2.8 * math.sin(a), 0, -2.8 * math.cos(a))
	return CFrame.lookAt(at.Position, Doze.BASKET.Position)
end
Doze.PICK = 0.95 -- нагнулся, вынул, полюбовался
Doze.WALK = 1.9 -- короче не бывает
function Doze.creep(i: number): number -- от корзины до пятки
	return math.clamp((Doze.spot(i).Position - Doze.pick(i).Position).Magnitude / 3.5, 1.8, 3.3)
end
function Doze.walk(i: number, far: number): number -- far: сколько идти до корзины. Издалека дольше: ноги должны успеть
	return math.clamp(far / 4.2, 0.8, 3.8) + Doze.PICK + Doze.creep(i)
end
function Doze.side(i: number): string
	return if i % 2 == 1 then "L" else "R"
end

---------------------------------------------------------------------------
-- Смех: 0 спит, 1 не выдержал
---------------------------------------------------------------------------
-- kind: calm спит, eye приоткрыл глаз, sneeze чихнул, hold сгрёб игрока, laugh хохочет и подбрасывает его, drop разжал лапы сам.
-- at: с какой секунды это дело. level и rate: смех на секунду from и сколько прибывает. who: чей UserId, spot: у какой пятки его взяли.
export type State = { kind: string, at: number, from: number, level: number, rate: number, who: number, spot: number }
Doze.LONG = { eye = 2.4, sneeze = 4.2, laugh = 4.6, drop = 3.6 } :: { [string]: number }
Doze.HOLD = 17 -- столько держит, если никто не вызволяет
Doze.GRAB = 3 -- столько сгребает и устраивает
Doze.BLAST = 1.35 -- секунда чиха
Doze.TOSS = 0.75 -- секунда хохота, когда игрушка летит вверх
Doze.OPEN = 0.9 -- секунда, когда лапы разжались сами
Doze.WRIGGLE = 0.085 -- столько смеха даёт один рывок того, кого держат
Doze.BLOWN, Doze.FLUNG, Doze.SLID = 4.4, 3.4, 4.3 -- столько после этого занят игрок, от начала дела

function Doze.rate(kind: string, n: number): number
	if kind == "hold" then
		return if n == 0 then 0 else 0.05 + 0.065 * n
	elseif kind == "calm" then
		return if n == 0 then -0.16 else 0.045 + 0.065 * n -- одному 9 секунд, вчетвером 3
	end
	return 0
end
function Doze.level(s: State, now: number): number
	return math.clamp(s.level + s.rate * math.max(0, now - s.from), 0, 1)
end
function Doze.write(s: State): string
	return string.format("%s:%.3f:%.3f:%.3f:%.3f:%d:%d", s.kind, s.at, s.from, s.level, s.rate, s.who, s.spot)
end
function Doze.read(text: string?): State
	local kind, at, from, level, rate, who, i = string.match(text or "", "^(%w+):([%d%.]+):([%d%.]+):([%d%.]+):(%-?[%d%.]+):(%-?%d+):(%d+)$")
	return { kind = kind or "calm", at = tonumber(at) or 0, from = tonumber(from) or 0, level = tonumber(level) or 0, rate = tonumber(rate) or 0, who = tonumber(who) or 0, spot = tonumber(i) or 1 }
end

-- Куда сдувает от чиха и куда падает подброшенный: веером перед пещерой. Вполоборота к йети, чтобы видеть и его, и лицо.
function Doze.land(i: number, far: number): CFrame
	local x = ({ -5.5, 5.5, -13, 14 })[i] or 0
	return Doze.AT * CF(x * far / 34, 0, -far) * A(0, math.pi + 0.7, 0)
end
Doze.FAR = 38 -- так далеко сдувает
Doze.NEAR = 27 -- сюда падает подброшенный
return Doze
