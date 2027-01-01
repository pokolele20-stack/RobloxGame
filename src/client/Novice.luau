--!strict
-- Шесть шагов новичка (docs/first.md): что сделать, чем шаг закрывается, где это в лагере. Карточку, стрелку и переходы рисует Guide.
-- Дело считает сервер (data.did, hatched, runs): сделал раньше сам, шаг не показывается. Зверя для третьего шага выбирает и зовёт этот файл.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mounts = require(Shared:WaitForChild("Mounts"))
local Plots = require(Shared:WaitForChild("Plots"))
local Land = require(Shared:WaitForChild("Yard"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Advice = require(script.Parent.Advice)
local Cargo = require(script.Parent.Cargo)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud) :: any
local State = require(script.Parent.State)
local Yard = require(script.Parent.Yard) :: any

local Novice = {}
local V3 = Vector3.new
local ZERO = { hatched = 0, runs = 0, drills = 0, did = {} :: { [string]: number } }
Novice.was = ZERO :: any -- что было, когда обучение запустили заново. В первый раз это нули.
Novice.again = false

-- n: какой это шаг из шести. sign: кнопка на экране лагеря, side: с какой стороны от неё стрелка.
export type Step = { id: string, n: number, pic: string, sign: string?, side: number?, done: (any) -> boolean }
local function riding(): boolean -- сам Mount сюда нельзя: он зовёт лагерь, а лагерь этот файл
	return Env.player:GetAttribute("Mount") ~= nil
end
local function more(data: any, key: string): boolean
	return ((data.did and data.did[key]) or 0) > (Novice.was.did[key] or 0)
end
local function drilled(data: any): number -- окно трассы, в которое тренировали последнего зверя
	local n = 0
	for _, pet in data.pets do
		n = math.max(n, pet.t or 0)
	end
	return n
end
local glance = 0 -- сколько секунд смотрел «Прокачку», когда купить нечего (только «Ещё раз»)
local rode = 0
Novice.STEPS = {
	{ id = "g_nest", n = 1, pic = "nest", done = function(data)
		return data.hatched > Novice.was.hatched
	end },
	{ id = "g_ride", n = 2, pic = "sled_start", sign = "go", done = function(data)
		return data.runs > Novice.was.runs + 1
	end },
	{ id = "g_pet", n = 3, pic = "snow_mitt", done = function(data)
		return more(data, "pet") or more(data, "ride")
	end },
	{ id = "g_mount", n = 3, pic = "ride", done = function(data)
		return more(data, "ride") and (not riding() or rode > 12 and not Novice.crated())
	end },
	{ id = "g_build", n = 4, pic = "crate_1", sign = "build", side = -1, done = function(data)
		return more(data, "put") or Hud.taught == true and not Novice.fresh()
	end },
	{ id = "g_up", n = 5, pic = "sled_husky", sign = "m_up", done = function(data)
		return more(data, "up") or glance > 2.5
	end },
	{ id = "g_drill", n = 6, pic = "treat", done = function(data)
		return more(data, "drill") or drilled(data) > Novice.was.drills
	end },
} :: { Step }
Novice.LAST = 6
function Novice.of(id: string): Step
	for _, step in Novice.STEPS do
		if step.id == id then
			return step
		end
	end
	error(id)
end

-- Ящик стоит во дворе на санках.
function Novice.crated(): boolean
	return Env.player:GetAttribute("Crate") == true
end
-- Во дворе ещё ничего не поставлено: «Пропустить» в обучении стройке шаг не закрывает, пока ящик цел.
function Novice.fresh(): boolean
	return Novice.crated() and not Novice.again
end

---------------------------------------------------------------------------
-- Третий шаг: какой зверь, где он, как его позвать
---------------------------------------------------------------------------
local buddy: string? = nil
local lonely, called = 0, -99 -- сколько секунд ждём зверя; когда звали в последний раз
-- Зверь игрока во дворе: где стоит и какой высоты.
local function spot(uid: string): (Vector3?, number)
	local at, high = Yard.spot(uid)
	return if at then at.Position else nil, high
end
local function ridden(data: any, uid: string): boolean
	local pet = data.pets[uid]
	return pet ~= nil and Mounts.KIND[pet.s] ~= nil
end
-- Сначала зайчик, потом любой, на ком ездят, потом просто любой. Сначала из тех, кто уже на виду.
local function choose(data: any): string?
	local best, score = nil :: string?, -1
	for uid, pet in data.pets do
		local n = (if spot(uid) then 4 else 0) + (if ridden(data, uid) then 2 else 0) + (if pet.s == "frost_jerboa" then 1 else 0)
		if n > score or n == score and best and uid < best then
			best, score = uid, n
		end
	end
	return best
end
function Novice.buddy(data: any): string?
	if not buddy or not data.pets[buddy] or lonely > 3 then
		local now = choose(data)
		if now ~= buddy then
			buddy, called = now, -99
		end
	end
	return buddy
end
-- Игрок уже во дворе. У гнёзд и на дороге тесно: зверя туда не зовут, стрелка ведёт в калитку.
local DOOR = V3(3, 0, 15)
local function within(): boolean
	local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plot = Env.player:GetAttribute("Plot") :: number?
	if not root or not plot then
		return false
	end
	local at = Plots.yard(plot):PointToObjectSpace(root.Position)
	return math.abs(at.X) < Land.HALF - 3 and at.Z > 6 and at.Z < Land.TO - 4
end
local asked = false
local was, still, inside = V3(), 0, 0 -- где игрок стоял кадр назад, сколько стоит и сколько он уже во дворе
local function call(uid: string, n: number, dt: number) -- зверь бросает игру, бежит к хозяину, садится и ждёт 25 секунд
	local at, root = spot(uid), Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- На ходу не зовёт: зверь сел бы там, откуда игрок уже ушёл. Не останавливается три секунды: зовёт и так.
	local here = if root then root.Position * V3(1, 0, 1) else was
	still = if (here - was).Magnitude > 3 * dt then 0 else still + dt
	was, inside = here, if within() then inside + dt else 0
	if still < 0.25 and inside < 3 then
		return
	end
	-- Погладил: зовёт снова, зверь рядом и садится сразу, теперь под седока.
	if asked or not at or not root or os.clock() - called < n or Yard.busy() or riding() or not within() then
		return
	end
	asked = true
	task.spawn(function() -- ответа сервера ждёт до четырёх секунд
		called = if Yard.beckon(uid) then os.clock() else os.clock() - n + 2 -- пока не может: спросим через две секунды
		asked = false
	end)
end

---------------------------------------------------------------------------
-- Можно ли сделать шаг сейчас и где его место
---------------------------------------------------------------------------
function Novice.can(id: string, data: any): boolean
	if id == "g_pet" then
		return Novice.buddy(data) ~= nil and lonely < 14
	elseif id == "g_mount" then
		local uid = Novice.buddy(data)
		return riding() or uid ~= nil and ridden(data, uid) and lonely < 14
	elseif id == "g_up" then
		return Novice.deal(data) ~= nil
	elseif id == "g_drill" then
		return Advice.pupil(data) ~= nil
	elseif id == "g_nest" then
		local now = Workspace:GetServerTimeNow()
		for _, nest in data.nests do
			if nest.at <= now + 2 or data.hatched == 0 then
				return true
			end
		end
		return false
	end
	return true
end
-- Место шага над землёй, по нему встаёт стрелка. fix: цель стоит на месте, её можно показать камерой.
function Novice.place(id: string, data: any): (Vector3?, boolean)
	if id == "g_pet" or id == "g_mount" and not riding() then
		local uid = Novice.buddy(data)
		if uid and not Yard.busy() then
			if id == "g_pet" and not within() then
				local plot = Env.player:GetAttribute("Plot") :: number?
				return plot and Plots.yard(plot) * (DOOR + V3(0, 6, 0)), true
			end
			local at, high = spot(uid)
			return at and at + V3(0, high + 2.5, 0), false
		end
	elseif id == "g_mount" or id == "g_build" then
		local plot = Env.player:GetAttribute("Plot") :: number?
		if plot and Novice.crated() then
			return Cargo.spot(plot).Position + V3(0, 7.5, 0), true
		end
	end
	return nil, false
end
-- Какими словами: зависит от того, есть ли ящик.
function Novice.text(id: string): string
	return if id == "g_mount" and not Novice.crated() then "g_mount2" else id
end
-- Что выгоднее купить сейчас: на это показывает стрелка в «Прокачке».
function Novice.deal(data: any): any
	return Advice.pick(data, { "tread", "runners", "sled", "magnet", "nitro" })
end

---------------------------------------------------------------------------
-- Раз в кадр. id: шаг на карточке, free: игрок свободен в лагере
---------------------------------------------------------------------------
local stroked = 0 -- сколько секунд идёт поглаживание
local helped, unpaid = 0, 9 -- сколько раз просил доплату и секунд с последней просьбы
local parked = false
function Novice.update(id: string?, free: boolean, dt: number)
	-- Погладил: сцена дошла хотя бы до середины и кончилась.
	if Yard.busy() then
		stroked += dt
	elseif stroked > 0 then
		if stroked > 1.5 and Hud.learning then
			Net.Send("First.Pet")
		end
		stroked = 0
	end
	local data = State.data
	if not data then
		return
	end
	local seat = id == "g_mount" -- тот, кого позвали, ждёт уже не ласки, а седока
	if seat and not Yard.saddle then
		called = -99
	end
	Yard.saddle = seat
	if id == "g_pet" or id == "g_mount" then
		local uid = Novice.buddy(data)
		if free and uid and not Yard.busy() and not riding() then
			if spot(uid) then
				lonely = 0
			else
				lonely += dt
			end
			if lonely == 0 or lonely > 1 then
				call(uid, 25.5, dt)
			end
		end
	else
		lonely = 0
	end
	if id == "g_mount" and riding() then
		rode += dt
		-- Доехал до ящика: зверь останавливается сам, игрок слезает.
		local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local plot = Env.player:GetAttribute("Plot") :: number?
		if root and plot and Novice.crated() and not parked and ((root.Position - Cargo.spot(plot).Position) * V3(1, 0, 1)).Magnitude < 17 then
			parked = true
			Hud.unride()
		end
	else
		parked = false
	end
	if id == "g_build" then
		Hud.teach = true
	elseif Hud.teach then
		Hud.teach = false
	end
	if id == "g_up" then
		local deal = Novice.deal(data)
		-- Монет может не хватать, в том числе потратил их уже на этом шаге: сервер один раз доплачивает.
		unpaid += dt
		if helped < 4 and unpaid > 3 and not (deal and deal.can) then
			helped += 1
			unpaid = 0
			Net.Send("First.Aid")
		end
		Hud.lead = deal and deal.id
		glance = if Novice.again and Hud.window == "upgrades" and deal and not deal.can then glance + dt else 0
	elseif Hud.lead then
		Hud.lead = nil
	end
end

-- Ещё раз с начала: сделанное раньше не считается.
function Novice.restart(data: any)
	Novice.was = { hatched = data.hatched, runs = data.runs - 1, drills = drilled(data), did = table.clone(data.did or {}) }
	Novice.again, glance, rode, buddy, helped, unpaid = true, 0, 0, nil, 0, 9
	Hud.taught = false
end

return Novice
