--!strict
-- Спасение: Большой Бо отбивает сани у хранителя. Пока заглушка с настоящим устройством: прибегает, сшибает хранителя, толкает сани через 6,6 с.
-- warm готовит модели, play начинает, update ведёт хранителя, упряжку и камеру и один раз отдаёт true: это кадр толчка.
-- После толчка update зовут ещё немного: сцена за спиной доигрывает, а сани и камеру уже ведёт заезд. Кончается всё вызовом clear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Rescue = {}
export type Options = { s: Sim.State, party: any, zone: number, skid: number, skip: boolean }

local PUSH = 6.6 -- кадр толчка, на него приходится первая доля музыки заезда
local LEAP, HIT = 2.26, 3.05
-- Звуки стоят на долях музыки: до толчка ровно четыре такта, такт 1,579 с.
local CUES: { { any } } = {
	{ 0.284, "bo_far" }, { 0.679, "bo_far" }, { 1.074, "bo_gallop" }, { 1.468, "bo_gallop" }, { 1.863, "bo_gallop" },
	{ LEAP, "bo_fly" }, { HIT, "bo_hit" }, { 3.837, "bo_fall" }, { 4.232, "bo_fall" }, { 4.63, "bo_growl" }, { 5.42, "bo_hum" }, { 5.82, "bo_breath" }, { PUSH, "bo_push" },
}
local LAST = 6.1 -- пропуск переводит сюда: толчок виден всегда
local now: Options? = nil
local t = 0
local bo: Rig.Rig? = nil
local glow: Part? = nil
local tap: RBXScriptConnection? = nil
local skipped = false
local far = 0 -- докуда по дороге Бо уже расчистил

function Rescue.warm(_zone: number)
	if not bo then
		local rig = Rig.new(if Rig.exists("big_bo") then "big_bo" else "yeti_king", 48)
		rig:place(CFrame.new(0, -400, 0))
		bo = rig
	end
end

-- Пока игрок решает: впереди тёплый свет, на каждый далёкий шаг снег у саней подпрыгивает.
function Rescue.tease(dt: number, time: number)
	local rig = Guard.rig
	if not rig then
		return
	end
	local d = Path.START_Z - rig:node("Body").Position.Z
	local g = glow
	if not g then
		g = Make.anchor(CFrame.identity, Rig.root)
		glow = g
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Shadows = Color3.fromHex("FFB45A"), 60, false
		light.Parent = g
	end
	local beat = time % 1.6;
	(g :: Part).CFrame = Path.frame(d + 60, 0, 14);
	((g :: Part):FindFirstChildOfClass("PointLight") :: PointLight).Brightness = math.min(1, time / 2) * (3 + 2 * math.exp(-beat * 5))
	if beat < dt then
		Sound.play("bo_far", 1)
		Fx.shake(0.5)
		Fx.burst(Path.frame(d + 16, 0, 0.5), 10, { color = Color3.new(1, 1, 1), size = 3, life = 0.6, speed = 12, smoke = true })
	end
end

function Rescue.play(o: Options)
	Rescue.warm(o.zone)
	now, t, skipped, far = o, 0, false, o.s.d + o.skid + 240
	if o.skip then
		tap = UserInputService.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
				skipped = true
			end
		end)
	end
end

function Rescue.clear()
	if bo then
		bo:destroy()
	end
	if glow then
		glow:Destroy()
	end
	if tap then
		tap:Disconnect()
	end
	now, bo, glow, tap = nil, nil, nil, nil
end

local function look(d: number, from: Vector3, to: Vector3, fov: number, dt: number)
	local cam = Env.camera()
	cam.CFrame = CFrame.lookAt(Path.frame(d + from.Z, from.X, from.Y).Position, Path.frame(d + to.Z, to.X, to.Y).Position) * Fx.shakeOffset(dt)
	cam.FieldOfView = fov
end

function Rescue.update(dt: number): boolean
	local o, rig = now, bo
	if not o or not rig then
		return true -- сцены нет: сани не должны застрять
	end
	local was = t
	t += dt
	if skipped and t > 1.5 and t < LAST then
		t = LAST
	end
	local s = o.s
	local pushed = was >= PUSH
	local d = if pushed then far else s.d + o.skid -- после толчка сани уезжают, а Бо и хранитель остаются на месте
	local function at(second: number, sound: string)
		if was < second and t >= second then
			Sound.play(sound, if second == 4.232 then 1.15 else 1)
			Fx.shake(if sound == "bo_hit" then 6 else 1.5)
		end
	end
	for _, cue in CUES do
		at(cue[1], cue[2])
	end

	-- Бо: бежит навстречу, перелетает сани, встаёт за ними, оборачивается.
	local run = math.clamp((t - 0.7) / (LEAP - 0.7), 0, 1)
	local fly = math.clamp((t - LEAP) / (HIT - LEAP), 0, 1)
	local ahead = 240 - 206 * run - 52 * fly
	local turn = math.pi * (1 - math.clamp((t - 5.4) / 0.5, 0, 1))
	Animator.step(rig, dt, Path.frame(d + ahead, s.x, 30 * 4 * fly * (1 - fly)) * CFrame.Angles(0, turn, 0), if fly > 0 and fly < 1 then "air" elseif t < LEAP then "run" else "idle", if t < LEAP then 130 else 0)
	if t < LEAP then
		for index = math.floor((d + ahead) / Track.CHUNK), math.floor(far / Track.CHUNK) do
			for _, item in Sim.chunk(s, index) do
				local there = if item.d > d + ahead and item.d <= far and item.kind ~= "coin" and item.kind ~= "egg" then TrackView.take(item.id) else nil
				if there then
					Fx.smash(there, Zones.list[item.zone].edge, Vector3.new(0, 0, 60))
				end
			end
		end
		far = d + ahead
	end

	-- Хранитель: держит сани, потом летит назад и встаёт поодаль.
	local guard = Guard.rig
	if guard then
		if t < HIT then
			Guard.catch(dt, 9, s, d, o.party.frame, o.party.sled.size.Y * 0.34, o.party.seat.Z + 1.6)
		else
			local u = math.clamp((t - HIT) / 1.1, 0, 1)
			Guard.lead = 20 + 75 * (1 - (1 - u) ^ 2)
			Animator.step(guard, dt, Path.frame(d - Guard.lead, s.x, 22 * 4 * u * (1 - u)), if u < 1 then "air" else "idle", 0)
		end
	end
	if pushed then
		return false
	end

	-- Упряжка и камера.
	local held = math.clamp((HIT + 0.3 - t) / 0.3, 0, 1)
	o.party.pitch, o.party.cower = 0.2 * held, held
	o.party:setFire(false)
	o.party:update(dt, d, s.x, 0, 0, 0, "idle")
	local side = Guard.side
	if t > 0.8 and t < 2.2 then
		look(d, Vector3.new(s.x + side * 13, 13, -12), Vector3.new(s.x, 12, 90), 46, dt)
	elseif t < 3 and t >= 2.2 then
		look(d, Vector3.new(s.x + side * 15, 3, -16), Vector3.new(s.x, 22, 6), 78, dt)
	elseif t >= 3 and t < 4.5 then
		look(d, Vector3.new(s.x + side * 46, 14, 14), Vector3.new(s.x, 15, -26), 66, dt)
	elseif t >= 4.5 and t < 5.6 then
		look(d, Vector3.new(s.x + side * 34, 8, 14), Vector3.new(s.x, 22, -34), 74, dt)
	elseif t >= 5.6 then
		look(d, Vector3.new(s.x + side * 44, 14, 14), Vector3.new(s.x, 12, 4), 70, dt)
	end
	if t >= PUSH then
		far = d
		return true
	end
	return false
end

return Rescue
