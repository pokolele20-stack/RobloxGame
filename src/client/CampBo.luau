--!strict
-- Большой Бо в лагере: стоит у ворот слева от дороги, напротив пещеры короля. Игрок знает его раньше, чем впервые попадётся.
-- Смотрит на того, кто подошёл ближе всех, и машет ему. Пока никого нет, поглядывает на дорогу, на площадки и на снегиря.
local Animator = require(script.Parent.Animator)
local Bo = require(script.Parent.Bo)
local Env = require(script.Parent.Env)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Ui = require(script.Parent.Ui)

local CampBo = {}

local V3 = Vector3.new
local AT = CFrame.lookAt(V3(-86, 0, -156), V3(-22, 0, 20)) -- лицом к площадкам: видно с любой точки появления
CampBo.AT = AT
local BODY = V3(56, 46, 18)
local NEAR, GREET, TALK = 110, 78, 62 -- с какого расстояния смотрит, машет и появляется подпись
local PAUSE = 20 -- машет не чаще, с

local bo: Bo.Bo? = nil
local plank: BillboardGui
local note: BillboardGui
local shownAt: Instance? = nil
local waved, glance, owed, faint = -PAUSE, 0, 0, 0
local greeted: { [Player]: boolean } = {}
local idle: Vector3? = nil
local placed = false -- пока его ни разу не ставили, он торчит в середине карты
local flung, hit = -9, 0 -- когда бросал и сколько ещё улыбается попаданию

function CampBo.build(folder: Instance)
	bo = Bo.new(48)
	shownAt = (bo :: Bo.Bo).rig.model.Parent
	-- Одна преграда на ноги и ладони: между ними игрок застревал бы.
	local wall = Make.part(BODY * V3(1, 0.6, 0.9), AT * CFrame.new(0, BODY.Y * 0.3, -1), Color3.new(1, 1, 1), folder)
	wall.Transparency, wall.CanCollide, wall.CastShadow = 1, true, false
	local spot = Make.anchor(AT * CFrame.new(0, 8, -18), folder) -- выше роста: не закрывает того, кто стоит рядом
	plank = Ui.new("BillboardGui", { Size = UDim2.fromScale(14, 3.9), LightInfluence = 0, MaxDistance = 300 }, spot) :: BillboardGui
	local plate = Ui.panel(plank, UDim2.new(), UDim2.fromScale(1, 1), Ui.C.orange, nil, "world")
	Ui.text(plate, L.t("big_bo"), UDim2.fromScale(0.1, 0.16), UDim2.fromScale(0.8, 0.58), 24).TextScaled = true
	note = Ui.new("BillboardGui", { Size = UDim2.fromScale(24, 2.4), StudsOffsetWorldSpace = V3(0, 3.4, 0), LightInfluence = 0, MaxDistance = 120, Enabled = false }, spot) :: BillboardGui
	Ui.text(note, L.t("big_bo_call"), UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true }).TextScaled = true
end

-- Бросает снежок в точку to.
function CampBo.throw(to: Vector3)
	local b = bo
	if b then
		flung, waved, b.act, b.look = b.t, b.t, "throw", to
	end
end
-- Кисть, из которой он летит.
function CampBo.hand(): Vector3
	return if bo then bo.rig:node("ArmR3") * V3(0, -4, 0) + AT.LookVector * 3.5 else AT * V3(8, 20, -8)
end
function CampBo.laugh()
	hit = 1.6
end

local function each(b: Bo.Bo, act: (Model) -> ())
	act(b.rig.model)
	act(b.tree.model)
	for _, bird in b.birds do
		act(bird.rig.model)
	end
end

-- Кто ближе всех, и как далеко он.
local function guest(): (Player?, Vector3, number)
	local best: Player?, spot, far = nil, Vector3.zero, NEAR
	for _, player in Env.players() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local way = if root then (root.Position - AT.Position).Magnitude else 1e9
		if root and way < far then
			best, spot, far = player, root.Position + V3(0, 1.8, 0), way
		elseif way > NEAR then
			greeted[player] = nil -- ушёл и вернулся: можно поздороваться снова
		end
	end
	return best, spot, far
end

-- rare: раз в сколько кадров его двигать, 0 значит не в кадре. film: идёт фильм, в нём своё место и свои звери.
function CampBo.update(dt: number, rare: number, frame: number, film: boolean)
	local b = bo
	if not b then
		return
	end
	local home = if film then nil else shownAt
	if b.rig.model.Parent ~= home then
		each(b, function(model)
			model.Parent = home
		end)
	end
	plank.Enabled = not film
	owed = math.min(owed + dt, 0.1)
	if film then
		note.Enabled = false
	end
	if film or placed and (rare == 0 or frame % rare ~= 0) then
		return
	end
	placed = true
	dt, owed = owed, 0
	local now = b.t
	local who, spot, far = guest()
	note.Enabled = who ~= nil and far < TALK
	if who then
		b.look = spot
		-- Спиной к нему не здоровается: сначала должен увидеть.
		if not greeted[who] and far < GREET and now - waved > PAUSE and AT:PointToObjectSpace(spot).Z < -8 then
			greeted[who], waved, b.act = true, now, "wave"
		end
	else
		if now > glance then
			glance = now + 4 + math.random() * 5
			local roll = math.random(4)
			idle = if roll == 1 then (AT * CFrame.new(-26, 58, -30)).Position elseif roll == 2 then V3(0, 6, 40) elseif roll == 3 then V3(60, 14, -130) else nil
		end
		b.look = idle
	end
	if b.act == "throw" and now - flung > 1.35 or b.act == "wave" and now - waved > 4.3 then
		b.act = nil
	end
	hit = math.max(0, hit - dt)
	b.happy += ((if hit > 0 then 1 elseif who then 0.7 else 0.25) - b.happy) * (1 - math.exp(-dt * 3))
	Animator.step(b.rig, dt, AT, "idle", 0)
	b.rig.anim.next = 1e9 -- звериные жесты покоя ему не идут: чешется и роет снег
	Bo.step(b, dt)

	-- Камера за спиной игрока заходит в него, когда тот стоит у ног.
	local eye = AT:PointToObjectSpace(Env.camera().CFrame.Position)
	local want = if math.abs(eye.X) < BODY.X / 2 and math.abs(eye.Z) < BODY.Z / 2 + 3 and eye.Y < BODY.Y + 4 then 1 else 0
	if faint ~= want then
		faint += math.clamp(want - faint, -dt * 7, dt * 7)
		each(b, function(model)
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = faint
				end
			end
		end)
	end
end

return CampBo
