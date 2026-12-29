--!strict
-- Игра на экране загрузки: варежка кидает снежок туда, куда ткнули. Йети просыпается на миг, на каждом восьмом снежке чихает.
-- Всё, кроме варежки, считается от времени броска: кадр зависит только от t, и долгий кадр загрузки ничего не рвёт.
-- Загрузку не держит и ничего в ней не меняет.
local Toy = {}

local V2 = Vector2.new
local hex = Color3.fromHex
local px = UDim2.fromOffset
local WHITE, INK, SHADE = hex("FFFFFF"), hex("22194A"), hex("B9DDF7")
local AWAY, FLY = 0.09, 0.34 -- варежка замахивается, снежок летит
local LIFE = 1.7 -- столько живёт след попадания
local GAP = 0.13 -- чаще не кидает
local MANY = 8 -- на каком попадании чихает
local DRAW, BLOW, CALM = 0.75, 1.0, 1.9 -- чих от попадания: набрал воздуха, чихнул, успокоился
local NOSE = V2(0, 120)

type Shot = { from: number, to: Vector2, start: Vector2, on: string, number: number, letter: number, turn: number,
	ball: Frame, blob: Frame, bits: { Frame }, label: TextLabel, line: UIStroke }

local shots: { Shot } = {}
local parts: any
local layer: Frame
local bits: { Frame } = {} -- комья чиха
local ring: Frame
local hand: Frame
local held: Frame
local turn, count, last, sneeze, tried, demo, before = 0, 0, -9, -9, false, 0, 0
local pose = { x = 0, y = 0, r = 0, ball = 1 }
Toy.heard = nil :: ((string) -> ())? -- звук попадания: ставит Main, когда известно, что игрок его не выключил
local rung: { [string]: boolean } = {}

local function clamp(x: number): number
	return math.clamp(x, 0, 1)
end
local function out(x: number): number
	return 1 - (1 - clamp(x)) ^ 3
end
local function smooth(x: number): number
	local u = clamp(x)
	return u * u * (3 - 2 * u)
end
-- Выскочил с перелётом и сел.
local function pop(x: number): number
	local u = clamp(x) - 1
	return 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end
local function at(x: number, y: number): UDim2
	return UDim2.new(0.5, x, 0.5, y)
end

-- box и text: чем рисует сам экран загрузки.
function Toy.build(all: any, back: Frame, box: any, text: any)
	parts, shots, bits = all, {}, {}
	turn, count, last, sneeze, tried, demo, before = 0, 0, -9, -9, false, 1.3, 0
	pose = { x = 0, y = 0, r = 0, ball = 1 }
	table.clear(rung)
	layer = box(back, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), WHITE, { BackgroundTransparency = 1 })
	local scale = Instance.new("UIScale")
	scale.Parent = layer
	parts.toyScale = scale
	ring = box(layer, at(0, 0), px(10, 10), WHITE, { round = 200, Visible = false })
	for _ = 1, 7 do
		local one: any = { from = -99, to = V2(0, 0), start = V2(0, 0), on = "", number = 0, letter = 0, turn = 0, bits = {} }
		-- След: клякса из кругов с чернильной кромкой, как всё на этом экране.
		one.blob = box(layer, at(0, 0), px(10, 10), WHITE, { BackgroundTransparency = 1, Visible = false })
		for _, coat in { { 12, INK }, { 0, WHITE } } :: { { any } } do
			for _, c in { { 0, 0, 58 }, { -27, 9, 32 }, { 25, -11, 36 }, { 12, 24, 28 }, { -14, -23, 26 } } do
				box(one.blob, UDim2.fromScale(0.5 + c[1] / 10, 0.5 + c[2] / 10), UDim2.fromScale((c[3] + coat[1]) / 10, (c[3] + coat[1]) / 10), coat[2], { round = 60 })
			end
		end
		for i = 1, 7 do
			one.bits[i] = box(layer, at(0, 0), px(16, 16), if i % 2 == 0 then WHITE else SHADE, { round = 5, Visible = false })
		end
		one.ball = box(layer, at(0, 0), px(74, 74), INK, { round = 100, Visible = false })
		box(one.ball, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.84, 0.84), SHADE, { round = 100 })
		box(one.ball, UDim2.fromScale(0.46, 0.44), UDim2.fromScale(0.68, 0.68), WHITE, { round = 100 })
		one.label = text(layer, "1", at(0, 0), px(140, 90), 64, hex("FFE23D"))
		one.label.Visible = false
		one.line = one.label:FindFirstChildOfClass("UIStroke")
		table.insert(shots, one)
	end
	for i = 1, 22 do
		bits[i] = box(layer, at(0, 0), px(40, 40), INK, { round = 12, Visible = false })
		box(bits[i], UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), if i % 3 == 0 then SHADE else WHITE, { round = 10 })
	end
	-- Варежка: рукав уходит за нижний край, большой палец держит снежок.
	hand = box(layer, at(0, 0), px(10, 10), WHITE, { BackgroundTransparency = 1 })
	held = box(hand, at(-4, -96), px(74, 74), INK, { round = 100 })
	box(held, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.84, 0.84), SHADE, { round = 100 })
	box(held, UDim2.fromScale(0.46, 0.44), UDim2.fromScale(0.68, 0.68), WHITE, { round = 100 })
	for _, coat in { { 38, 10, INK }, { 28, 0, WHITE }, { 0, 0 } } :: { { any } } do
		for _, p in { { 0, 190, 78, 220, 0, 14, "2C7FE0" }, { 2, -8, 112, 116, 0, 48, "FF4D5E" }, { -62, -14, 42, 76, -28, 21, "FF4D5E" }, { 0, 62, 122, 40, 0, 16, "E4F1FF" } } :: { { any } } do
			box(hand, at(p[1], p[2] + coat[2]), px(p[3] + coat[1], p[4] + coat[1]), coat[3] or hex(p[7]), { Rotation = p[5], round = p[6] + coat[1] / 2 })
		end
	end
	box(hand, at(6, -20), px(34, 34), hex("FFE23D"), { Rotation = 45, round = 4 })
end

-- Куда смотрит точка экрана: по кому попадёт. Размеры те же, что у рисунка (высота 720).
local function target(p: Vector2, half: Vector2): string
	local d = p - V2(0, 104)
	if p.Y < -half.Y + 190 and math.abs(p.X) < 330 then
		return "sign"
	elseif p.Y > half.Y - 140 and math.abs(p.X) < 340 then
		return "rail"
	elseif (d.X / 215) ^ 2 + (d.Y / 200) ^ 2 < 1 or math.abs(p.X) < 340 and math.abs(p.Y - 60) < 110 then
		return "yeti"
	end
	return "far"
end

local function home(half: Vector2): Vector2
	return V2(math.min(half.X - 120, 490), half.Y - 96)
end

-- Бросок в точку p (от середины экрана, в размерах рисунка). mine: ткнул сам игрок, а не показ.
function Toy.toss(p: Vector2, t: number, half: Vector2, mine: boolean)
	if mine then
		tried = true
	end
	if t - last < GAP then
		return
	end
	last = t
	turn = turn % #shots + 1
	local one = shots[turn]
	one.from, one.to, one.start, one.on, one.turn = t, p, home(half) + V2(-40, -150), target(p, half), t * 97 % 90
	one.number = 0
	one.letter = math.clamp(math.floor((p.X + 255) / 510 * 11) + 1, 1, 11)
	if one.on == "yeti" and mine then
		count += 1
		one.number = count
		if count % MANY == 0 and t > sneeze + CALM then
			sneeze = t + AWAY + FLY
		end
	end
	-- Клякса на йети качается вместе с ним.
	one.blob.Parent = if one.on == "yeti" then parts.beast else layer
	rung[tostring(turn)] = nil
end

-- half: половина экрана в размерах рисунка. busy: экран уже уходит.
function Toy.paint(t: number, half: Vector2, scale: number, done: number)
	local dt = math.clamp(t - before, 0, 0.1)
	before = t
	parts.toyScale.Scale = scale
	-- Пока игрок не попробовал сам, варежка показывает бросок.
	if not tried and t > demo and done == 0 then
		demo = t + 3.4
		Toy.toss(NOSE, t, half, false)
	end
	local knock, push, squash, wake, look, swing, hop = 0, V2(0, 0), 0, 0, V2(0, 0), 0, 0
	local jumps: { [number]: number } = {}
	local newest = -99
	local s = t - sneeze
	for i, one in shots do
		local d = t - one.from - AWAY
		local u = d / FLY
		one.ball.Visible = u >= 0 and u < 1
		if one.ball.Visible then
			local e = 1 - (1 - u) ^ 1.6 -- летит вглубь: к цели медленнее и мельче
			local p = one.start:Lerp(one.to, e) - V2(0, 150 * math.sin(e * math.pi) * (1 - 0.3 * e))
			local size = 82 - 34 * e
			one.ball.Position, one.ball.Size, one.ball.Rotation = at(p.X, p.Y), px(size, size), u * 260
		end
		local h = d - FLY -- сколько прошло от попадания
		local seen = h >= 0 and h < LIFE
		one.blob.Visible = seen
		one.label.Visible = seen and one.number > 0 and h < 0.9
		if seen then
			if not rung[tostring(i)] then
				rung[tostring(i)] = true
				if Toy.heard and tried then
					Toy.heard("hit")
				end
			end
			-- Шлёпнулся, растёкся, пополз вниз и осыпался.
			local grow = (0.55 + 0.45 * pop(h / 0.16)) * (1 - smooth((h - 1.25) / 0.4))
			local slide = 46 * smooth((h - 0.35) / 1.3) ^ 1.5
			local spot = if one.on == "yeti" then one.to - V2(0, 64) else one.to
			one.blob.Position, one.blob.Size, one.blob.Rotation = at(spot.X, spot.Y + slide), px(10 * grow, 10 * grow * (1 + slide / 130)), one.turn - 45
			if one.on == "yeti" and s > DRAW and s < CALM and h > 0.4 then
				one.blob.Visible = false -- чих сдул весь снег с морды
			end
			if one.number > 0 then
				local fade = smooth((h - 0.55) / 0.35)
				one.label.Text = tostring(one.number)
				one.label.Position = at(one.to.X, one.to.Y - 58 - 62 * out(h / 0.8))
				one.label.TextSize = 64 * (0.4 + 0.6 * pop(h / 0.18))
				one.label.Rotation = (one.turn - 45) * 0.22
				one.label.TextTransparency, one.line.Transparency = fade, fade
			end
		end
		for k, bit in one.bits do
			bit.Visible = h >= 0 and h < 0.55
			if bit.Visible then
				local a = math.rad(one.turn + k * 360 / 7)
				local r = (70 + k * 23 % 60) * out(h / 0.4)
				bit.Position = at(one.to.X + math.cos(a) * r, one.to.Y + math.sin(a) * r * 0.8 + 260 * h * h)
				local size = (12 + k * 7 % 14) * (1 - smooth((h - 0.25) / 0.3))
				bit.Size, bit.Rotation = px(size, size), one.turn + h * 500
			end
		end
		if h >= 0 and h < 2 then
			if one.on == "yeti" then
				local side = math.clamp(one.to.X / 200, -1, 1)
				local ease = math.exp(-5.5 * h)
				knock += -side * 5.5 * ease * math.cos(13 * h)
				push += V2(-side * 16, -9) * ease * math.sin(13 * h + 0.6)
				squash += -0.055 * math.exp(-8 * h) * math.cos(20 * h)
			elseif one.on == "sign" then
				swing += 3.5 * (if one.to.X > 0 then 1 else -1) * math.exp(-3.2 * h) * math.sin(11 * h)
				if h < 0.7 then
					jumps[one.letter] = math.max(jumps[one.letter] or 0, math.abs(math.sin(h * math.pi / 0.35)) * math.exp(-3 * h))
				end
			elseif one.on == "rail" and h < 0.6 then
				hop = math.max(hop, math.abs(math.sin(h * math.pi / 0.3)) * math.exp(-3 * h))
			end
		end
		if one.on == "yeti" and h >= 0 and one.from > newest then
			newest = one.from
			wake = smooth(h / 0.09) * (1 - smooth((h - 0.95) / 0.6))
			-- Ищет обидчика: сперва туда, куда попало, потом на варежку.
			look = (one.to - V2(0, 88)):Lerp(home(half) - V2(0, 88), smooth((h - 0.35) / 0.25))
		end
	end

	-- Чих: набирает воздух, зажмурился, чихнул, проморгался.
	local gulp, blast, mouth = 0, 0, 0
	if s >= 0 and s < CALM then
		gulp = smooth(s / DRAW) * (1 - smooth((s - DRAW) / 0.1))
		blast = if s > DRAW then math.exp(-4.5 * (s - DRAW)) * smooth((s - DRAW) / 0.06) else 0
		mouth = 0.35 * gulp + smooth((s - DRAW) / 0.06) * (1 - smooth((s - BLOW) / 0.2))
		wake = if s < BLOW + 0.15 then wake * (1 - smooth(s / 0.35)) else math.max(wake, smooth((s - BLOW - 0.15) / 0.12) * (1 - smooth((s - 1.6) / 0.3)))
		push += V2(3 * math.sin(s * 46) * gulp, -26 * gulp + 40 * blast)
		squash += 0.07 * gulp + 0.13 * blast
		swing += 6 * blast * math.sin((s - DRAW) * 16)
		if s > DRAW and not rung.sneeze then
			rung.sneeze = true
			if Toy.heard then
				Toy.heard("sneeze")
			end
		end
	else
		rung.sneeze = nil
	end
	for k, bit in bits do
		local f = (s - DRAW - 0.03 * (k * 5 % 7)) / (0.6 + 0.05 * (k * 3 % 8))
		bit.Visible = f > 0 and f < 1
		if bit.Visible then
			-- Комья летят на зрителя: чем ближе, тем крупнее и быстрее.
			local a = math.rad(k * 137.5 + k * 53 % 31)
			local near = f ^ 1.5
			local r = 30 + (620 + k * 211 % 560) * near
			bit.Position = at(math.cos(a) * r, 150 + math.sin(a) * r * 0.75 + 120 * near)
			local size = 22 + (110 + k * 37 % 90) * near
			bit.Size, bit.Rotation = px(size, size), k * 40 + f * (if k % 2 == 0 then 260 else -260)
		end
	end
	local shake = V2(math.sin(t * 71), math.cos(t * 83)) * 9 * blast

	-- Последний миг загрузки важнее игры: глаза открыты.
	local open = math.max(wake, done)
	parts.beast.Position = at(push.X, 64 + 7 * math.sin(t * 1.5) * (1 - wake) + push.Y)
	parts.beast.Rotation = math.clamp(knock, -9, 9)
	parts.beastScale.Scale = 1 + math.clamp(squash, -0.09, 0.2)
	parts.all.Position = UDim2.new(0.5, shake.X, 0.5, shake.Y)
	local dir = V2(math.clamp(look.X / 420, -1, 1), math.clamp(look.Y / 300, -1, 1))
	for side = -1, 1, 2 do
		-- Одним попаданием будит тот глаз, что ближе к снежку. С третьего смотрят оба.
		local eye, lid, pupil, brow = parts.eyes[side], parts.lids[side], parts.pupils[side], parts.brows[side]
		local mine = if side > 0 then done else 0
		local now = if done > 0 then mine elseif count % MANY >= 3 or s >= 0 and s < CALM or side * look.X >= 0 then open else open * 0.25
		eye.Size = px(62, 34 * now)
		eye.Visible, lid.Visible = now > 0.04, now <= 0.04
		pupil.Position = UDim2.fromScale(0.5 + 0.3 * dir.X * wake, 0.5 + 0.1 * dir.Y * wake)
		local squeeze = gulp + blast
		brow.Position = at(side * (72 - 6 * squeeze), -14 - 13 * now * (1 - squeeze) + 9 * squeeze)
		brow.Rotation = side * (-9 - 7 * now + 14 * gulp)
	end
	parts.mouth.Size, parts.mouth.Visible = px(66 + 40 * blast, 78 * clamp(mouth)), mouth > 0.03
	parts.sign.Rotation = -2 + swing
	for i, letter in parts.letters do
		local up = jumps[i] or 0
		letter.label.Position = UDim2.fromOffset(letter.x, letter.y - 34 * up)
		letter.label.Rotation = letter.r + 16 * up * (if i % 2 == 0 then 1 else -1)
	end
	parts.egg.Position += px(0, -46 * hop)

	-- Варежка: замах, бросок, новый снежок снизу.
	local d = t - last
	local x, y, r, ball = 0, 5 * math.sin(t * 2.2), 4 * math.sin(t * 1.3), 1
	if d < AWAY then
		x, y, r = 26, 26, 24
	elseif d < 0.24 then
		x, y, r, ball = -46, -74, -34, 0
	elseif d < 0.42 then
		x, y, r, ball = 0, 46, 0, 0
	end
	local k = 1 - math.exp(-dt * 26)
	pose.x += (x - pose.x) * k
	pose.y += (y + 330 * smooth(done * 2) - pose.y) * k
	pose.r += (r - pose.r) * k
	pose.ball = if ball == 0 then 0 else math.min(1, pose.ball + dt * 5)
	local h = home(half)
	hand.Position, hand.Rotation = at(h.X + pose.x, h.Y + pose.y), pose.r
	held.Visible = pose.ball > 0
	local size = 74 * pop(pose.ball)
	held.Size = px(size, size)

	-- Круг показывает, куда ткнуть.
	local u = (t * 0.75) % 1
	ring.Visible = not tried and t > 1 and done == 0
	if ring.Visible then
		ring.Position, ring.Size = at(NOSE.X, NOSE.Y), px(60 + 130 * out(u), 60 + 130 * out(u))
		ring.BackgroundTransparency = 0.4 + 0.6 * u
	end
	return if s >= 0 and s < CALM then 1 else wake -- храпа нет, пока не спит
end

return Toy
