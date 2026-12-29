--!strict
-- Морж-гора, второй удар. Просыпается как всегда, но вместо того чтобы падать, припадает к земле, виляет задом, как кот перед прыжком,
-- и на пузе проносится поперёк дороги, вытянувшись, как пингвин. Снег из-под него ложится валом: его перепрыгивают.
-- На той стороне он с разгона уходит головой в сугроб, снаружи остаются зад и хвост.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local one = (require(script.Parent:WaitForChild("snow")) :: any) :: Giants.Look
local kin = one.kin

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local FLAT: Giants.Pose, STAND: Giants.Pose = kin.flat, kin.stand

local LEAP, LAND, STOP = -1.42, -1.06, -0.26 -- оттолкнулся, лёг на пузо, врезался
local HOME, FAR = 80, -80 -- откуда и докуда едет
local ACROSS = -26 -- поворот тела: ровно поперёк дороги
local AHEAD = 34 -- на столько его уносит вперёд за обочиной
local BITS, LONG = 8, 58 -- вал: сколько кусков и какой длины

local poses: { [string]: Giants.Pose } = table.clone(kin.poses)
-- Припал: грудь у земли, зад кверху, глаза прищурены.
poses.crouch = over(STAND, {
	Root = { -7, 0, 0, 0, -3 }, Body = { -9, 0, 0, 0, -0.5 }, Hip = { 4 }, Tail = { -16 }, Tail2 = { -20 }, Chest = { -16 }, Chest2 = { -14 }, Neck = { 12 }, Head = { 22 },
	LidL = { -40 }, BrowL = { 0, 0, 20, 0, -0.16, -0.05 }, PadL = { 10 }, CheekL = { 0, 0, 0, -0.15 }, FlipL1 = { 14, 0, -20 }, FlipL2 = { 16 },
})
-- Откинулся назад перед толчком.
poses.wind = over(poses.crouch, {
	Root = { -3, 0, 0, 0, -4.2 }, Body = { -4, 0, 0, 0, -0.9, 0.5 }, Hip = { 2 }, Chest = { -22 }, Chest2 = { -18 }, Neck = { 4 }, Head = { 40 }, LidL = { -10 },
	Tail = { -8 }, Tail2 = { -14 }, BellyC = { 0, 0, 0, 0, 0.3, -0.5 }, FlankL = { 0, 0, 0, -0.7, 0.1 },
})
-- Летит рыбкой: вытянут в струну, ласты вразлёт.
poses.leap = {
	Root = { 12, 0, 0, 0, 0 }, Gaze = { 0.2 }, Body = { 4 }, Hip = { -8 }, Tail = { -14 }, Tail2 = { -16 }, Chest = { 6 }, Chest2 = { 4 }, Neck = { 4 }, Head = { 6 }, Jaw = { -26 },
	FlipL1 = { 16, 0, -58 }, FlipL2 = { 0, 0, -18 }, FlipL3 = { 0, 0, -26 }, BrowL = { 0, 0, -12, 0, 0.22 }, LidL = { 10 }, PadL = { 10 }, BellyC = { 0, 0, 0, 0, 0.2, 0.3 },
}
-- Клюнул вниз: пузо вперёд, глаза на дорогу.
poses.drop = over(poses.leap, { Root = { -4, 0, 0, 0, 0 }, Body = { -2 }, Hip = { -2 }, Chest = { -10 }, Chest2 = { -8 }, Neck = { 4 }, Head = { 30 }, FlipL1 = { 4, 0, -70 }, Tail = { -22 }, Tail2 = { -24 } })
-- Плюхнулся: пузо в стороны, зажмурился.
poses.plop = over(FLAT, {
	Root = { 0, 0, 0, 0, -1 }, Body = { -4, 0, 0, 0, -0.3 }, Chest = { -20 }, Chest2 = { -14 }, Neck = { 0 }, Head = { 40 }, LidL = { -78 }, Tail = { -14 }, Tail2 = { -30 }, Jaw = { -8 }, Gaze = { 0 }, PlantL = { 0 },
	BellyC = { 0, 0, 0, 0, 0.5, -0.4 }, FlankL = { 0, 0, 0, -1.1, 0.2 }, CheekL = { 0, 0, 0, -0.5, -0.2 }, FlipL1 = { 8, 0, -64 }, FlipL2 = { 0, 0, -30 }, FlipL3 = { 0, 0, -30 },
})
-- Едет: подбородок вперёд, ласты прижаты назад, щёки сдувает, рот до ушей.
poses.ride = over(FLAT, {
	Root = { 1, 0, 0, 0, 0 }, Body = { -6 }, Chest = { -22 }, Chest2 = { -14 }, Neck = { 14 }, Head = { 50 }, Jaw = { -28 }, LidL = { 6 }, BrowL = { 0, 0, -14, 0, 0.24 }, Gaze = { 0.5 }, PlantL = { 0 },
	FlipL1 = { -20, 0, -76 }, FlipL2 = { -10, 0, -14 }, FlipL3 = { 0, 0, -10 }, CheekL = { 0, 0, 0, -0.3, 0.12, 0.3 }, PadL = { 16 }, Hip = { 0 }, Tail = { -8 }, Tail2 = { -12 }, FlukeL = { 0, 30, 0 }, FlankL = { 0, 0, 0, -0.5 },
})
-- Увидел сугроб: глаза на лоб, тормозит ластами.
poses.brake = over(poses.ride, {
	Root = { 6, 0, 0, 0, 0 }, Neck = { 20 }, Head = { 46 }, Jaw = { -12 }, LidL = { 14 }, BrowL = { 0, 0, -20, 0, 0.32 }, FlipL1 = { 30, 0, -30 }, FlipL2 = { 20, 0, 0 }, FlipL3 = { 20 }, Tail = { -20 }, Tail2 = { -26 }, Gaze = { 0 },
})
-- По плечи в сугробе, зад на весу.
poses.stuck = over(FLAT, {
	Root = { -26, 0, 0, 0, 3 }, Body = { -10, 0, 0, 0, 0.2 }, Hip = { -4 }, Tail = { -26 }, Tail2 = { -32 }, Chest = { -30 }, Chest2 = { -24 }, Neck = { -16 }, Head = { -4 }, LidL = { -78 }, Gaze = { 0 }, PlantL = { 0 },
	FlipL1 = { 20, 0, -50 }, FlipL2 = { 10, 0, -10 }, FlipL3 = { 0, 0, -20 }, FlankL = { 0, 0, 0, -0.9, 0.2 }, FlukeL = { 0, 40, 0 },
})
poses.settle = over(poses.stuck, { Root = { -20, 0, 0, 0, 0 }, Tail = { -14 }, Tail2 = { -18 }, FlankL = { 0, 0, 0, 0 } })
-- Выдернул голову: на макушке снег, моргает вслед саням.
poses.pop = over(STAND, { Root = { 6, 60, 0, 0, -1 }, Body = { 12 }, Hip = { -8 }, Chest = { 8 }, Neck = { 12 }, Head = { 0, 0, 16 }, Jaw = { -10 }, BrowL = { 0, 0, -14, 0, 0.26 }, LidL = { 8 }, PlantL = { 0 }, FlipL1 = { 20, 0, -30 } })
poses.look = over(STAND, { Root = { 0, 66, 0, 0, 0 }, Head = { 2, 0, 14 }, PadL = { -10 }, BrowL = { 0, 0, -10, 0, 0.2 }, PlantL = { 0 } })
-- Доволен: грудь колесом, хлопает ластами.
poses.cheer = over(STAND, { Root = { 4, 66, 0, 0, 0 }, Body = { 30 }, Hip = { -26 }, Chest = { 12 }, Neck = { -6 }, Head = { -14 }, Jaw = { -28 }, PlantL = { 0 }, FlipL1 = { 40, 0, -34 }, FlipL2 = { 24, 0, 20 }, FlipL3 = { 0, 0, 20 }, LidL = { -46 }, CheekL = { 0, 0, 0, -0.2, 0.15 }, PadL = { 14 } })
poses.under = over(kin.poses.gone, { Root = { -4, 66, 0, 0, -39 } })

-- Где он поперёк дороги: 0 справа у своего холма, меньше влево.
local function across(t: number): number
	if t < LEAP then
		return HOME + 6 * step(t, -1.72, -1.5) - 6 * math.clamp((t + 1.46) / 0.06, 0, 1)
	elseif t < LAND then
		return HOME - 52 * (t - LEAP) / (LAND - LEAP)
	elseif t < STOP then
		local u = (t - LAND) / (STOP - LAND)
		return HOME - 52 + (FAR - HOME + 52) * (1 - (1 - u) ^ 1.35)
	end
	local w = t - STOP
	return FAR + 5 * math.sin(math.min(w * 9, math.pi)) * math.exp(-w * 2) -- сугроб отпихнул
end

-- Уйдя с дороги, забирает вперёд: так его видно из саней дольше.
local function along(t: number): number
	local u = math.clamp((-30 - across(t)) / (-30 - FAR), 0, 1)
	return AHEAD * u * u
end

local look: Giants.Look = table.clone(one)
look.poses, look.x, look.d, look.reach, look.turn, look.pure = poses, HOME, 34, 0, 0.42, true
look.prop, look.main = "ob_snow_bank", {}
for _, key in one.main do
	if key.at < -2.1 then
		table.insert(look.main, key)
	end
end
for _, key in {
	{ at = -2.1, pose = "notice", ease = "rise" }, { at = -1.84, pose = "crouch" }, { at = -1.62, pose = "crouch" }, { at = -1.47, pose = "wind" }, { at = -1.26, pose = "leap", ease = "rise" }, { at = LAND, pose = "drop" },
	{ at = LAND + 0.09, pose = "plop", ease = "rise" }, { at = LAND + 0.22, pose = "ride", ease = "back" }, { at = -0.42, pose = "ride" }, { at = STOP - 0.03, pose = "brake", ease = "rise" }, { at = STOP + 0.09, pose = "stuck", ease = "rise" }, { at = 0, pose = "settle", ease = "back" }, { at = 0.28, pose = "pop", ease = "back" },
} :: { Giants.Key } do
	table.insert(look.main, key)
end
look.miss = { { at = 0.25, pose = "look" }, { at = 1.4, pose = "look" }, { at = 2, pose = "under", ease = "fall" } }
look.hit = { { at = 0.18, pose = "cheer", ease = "back" }, { at = 1.7, pose = "cheer" }, { at = 2.4, pose = "under", ease = "fall" } }
look.pass = one.pass
look.build = function(g: G)
	(one.build :: any)(g)
	Giants.cloud(g, "plume", Vector3.new(14, 6, 40), { tex = "smoke", colors = { "FFFFFF", "DCEEFF" }, size = 15, rate = 110, life = 0.8, speed = 34, up = -30, spin = 60, alpha = 0.1, grow = 1.3 })
	local bank = Rig.new("ob_snow_bank")
	bank.model.Parent = g.folder
	g.data.bank, g.data.rise = bank, {}
end
look.frame = function(g: G, dt: number)
	local t, clock = g.t, kin.alive(g, dt)
	local data = g.data
	local main = g.track == "main"
	-- Виляет задом, прицеливается.
	local wag = if main then step(t, -1.95, -1.82) * (1 - step(t, -1.6, -1.5)) else 0
	if wag > 0 then
		local a = math.sin((t + 1.95) * 27)
		add(g, "Hip", 0, 13 * a * wag, 9 * a * wag)
		add(g, "Tail", 0, 16 * math.sin((t + 1.95) * 27 - 0.7) * wag)
		add(g, "Tail2", 0, 20 * math.sin((t + 1.95) * 27 - 1.4) * wag)
		add(g, "Head", -2 * a * wag)
	end
	-- Место на дороге одно на весь путь. Высота: дуга прыжка, потом то, по чему едет.
	local x, on = across(t), along(t)
	if g.track ~= "pass" then
		data.start = data.start or g.at
		g.at, data.placeX, data.placeYaw = data.start + on, x, 90 + look.yaw + ACROSS * step(t, -1.6, LEAP) + 30 * on / AHEAD
	end
	if g.track ~= "pass" then
		local fly = if t > LEAP and t < LAND then (t - LEAP) / (LAND - LEAP) else 0
		data.floor = if t < LAND then 0 else data.floor + (Giants.floor(x) - data.floor) * (1 - math.exp(-dt * 30))
		add(g, "Root", 0, 0, 0, 0, 4 * 13 * fly * (1 - fly) + data.floor)
	end
	-- Пузо скользит: корпус переваливается, хвост рулит, дрожит на неровностях.
	local ride = if main then step(t, LAND, LAND + 0.15) * (1 - step(t, STOP - 0.05, STOP)) else 0
	if ride > 0 then
		local u = (t - LAND) * 9
		add(g, "Root", 1.5 * math.sin(clock * 34), 7 * math.sin(u) * ride, 6 * math.sin(u + 0.6) * ride, 0, 0.5 * math.abs(math.sin(clock * 21)) * ride)
		add(g, "Tail", 0, -16 * math.sin(u - 0.8) * ride)
		add(g, "Tail2", 0, -20 * math.sin(u - 1.5) * ride)
		add(g, "CheekL", 0, 0, 0, 0.12 * math.sin(clock * 47) * ride)
		add(g, "CheekR", 0, 0, 0, 0.12 * math.sin(clock * 47 + 1) * ride)
		puff(g, "plume", Path.frame(g.at, x - 16, Giants.floor(x) + 4), 0.05)
	end
	-- Застрял: зад дёргается, хвост хлопает.
	local kick = if t > STOP + 0.1 then 1 - step(t, 0, 0.1) else 0
	if kick > 0 then
		add(g, "Hip", 0, 12 * math.sin(clock * 19), 6 * math.sin(clock * 19))
		add(g, "Tail", 9 * math.sin(clock * 31), 12 * math.sin(clock * 19 - 0.8))
		add(g, "Tail2", 16 * math.sin(clock * 31 - 1))
	end
	if g.track == "hit" and g.since > 0.18 and g.since < 1.8 then
		local clap = math.sin(g.since * 24)
		add(g, "Root", 0, 0, 5 * math.sin(g.since * 12), 0, 1.2 * math.abs(math.sin(g.since * 12)))
		add(g, "FlipL1", 0, 0, 30 * clap)
		add(g, "FlipR1", 0, 0, -30 * clap)
		add(g, "Head", 4 * math.sin(g.since * 24 - 0.8))
		add(g, "BellyC", 0, 0, 0, 0, 0.16 * clap)
	end
	local shake = step(t, 0.18, 0.26) * (1 - step(t, 0.5, 0.75)) -- стряхивает снег с головы
	add(g, "Head", 0, 24 * math.sin(t * 34) * shake, 12 * math.sin(t * 34) * shake)
	-- Вал встаёт по кусочку следом за ним и чуть проседает.
	local bank, rise = data.bank, data.rise
	for i = 1, BITS do
		local at = LONG / 2 - LONG / BITS * (i - 0.5)
		if not rise[i] and t > LEAP and x < at - 4 then
			rise[i] = t
		end
		local w = if rise[i] then t - rise[i] else -1
		local up = if w < 0 then 0 else 1 - math.exp(-w * 13) * math.cos(w * 17)
		if data.gap and math.abs(at - data.gap) < 9 then
			up *= 1 - step(t, data.when, data.when + 0.1)
		end
		bank:shift(`Bit{i}`, CFrame.new(0, -6 * (1 - up), 0) * CFrame.Angles(0, 0, 0.25 * (1 - up)))
	end
	if g.hit and not data.gap then -- сани пробили в нём дыру
		data.gap, data.when = g.ride.x, t
	end
	bank:place(Path.frame(g.spot.d + 5, 0, 0))
	-- Перед грудью бежит снежный бурун. В конце он накрывает голову горкой.
	local plough = step(t, LAND, LAND + 0.12)
	local pile = step(t, STOP - 0.04, STOP + 0.08)
	local sink = if main then 0 else step(g.since, 1.2, 2.2)
	local nose = across(math.min(t, STOP))
	local bow = Path.frame(g.at, nose - 12, Giants.floor(nose)) * CFrame.Angles(0, math.pi / 2 + math.rad(30 * on / AHEAD), 0)
	for name, side in { WaveL = -1, WaveR = 1 } :: { [string]: number } do
		g.fixed[name] = bow * CFrame.new(side * (5 - 7 * pile), -16 + 12 * plough + 1.2 * math.sin(clock * 37 + side) * (1 - pile) + 7 * pile - 16 * sink, -6 * pile) * CFrame.Angles(0, side * 0.25 * (1 - pile), side * -0.2)
	end
end
-- Взгляд ведёт его справа налево и возвращается к дороге.
look.camera = function(g: G, pos: any, look: any)
	local k = step(g.t, -1.3, -0.5) * (1 - step(g.t, 0.1, 0.7))
	look.x -= 15 * k
end
look.cues = {}
for _, cue in one.cues do
	if cue.at < -2 then
		table.insert(look.cues, cue)
	end
end
for _, cue in {
	{ at = -1.9, act = function()
		Sound.play("near", 0.6, 0.7)
	end },
	{ at = LEAP - 0.02, act = function(g: G)
		puff(g, "burst", g.root * CFrame.new(0, 2, 16), 0.18)
		Sound.voice("giant_walrus", "roar", nil, 0.9)
		Sound.play("boost", 0.6, 1.2)
	end },
	{ at = LAND, act = function(g: G)
		puff(g, "wave", Path.frame(g.at, 28, 2), 0.18)
		Fx.smash(Path.frame(g.at, 30, 3), Vector3.new(-40, 0, 0))
		Giants.crush(g, 40, 16, 26)
		Sound.play("land", 0.45, 1.6)
		Fx.shake(3)
	end },
	{ at = LAND + 0.1, act = function()
		Sound.play("ice", 0.6, 1.2)
	end },
	{ at = -0.72, act = function(g: G)
		Giants.crush(g, -58, 26, 26)
	end },
	{ at = -0.46, act = function(g: G)
		Giants.crush(g, FAR - 14, 26, 40)
	end },
	{ at = STOP, act = function(g: G)
		puff(g, "burst", Path.frame(g.at, FAR - 14, 4), 0.35)
		puff(g, "flakes", Path.frame(g.at, FAR - 10, 16), 0.5)
		Fx.smash(Path.frame(g.at, FAR - 14, 8), Vector3.zero)
		Sound.play("crash", 0.6, 1.3)
		Fx.shake(3.5)
	end },
	{ at = 1.05, act = function(g: G)
		puff(g, "flakes", g.root * CFrame.new(0, 30, -14), 0.3)
		Sound.voice("giant_walrus", if g.hit then "win" else "pain", nil, 0.7)
	end },
} do
	table.insert(look.cues, cue)
end
return look
