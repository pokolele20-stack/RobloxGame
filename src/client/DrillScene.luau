--!strict
-- ВРЕМЕННАЯ ЗАГЛУШКА: договор сцены без её красоты. Зверь стоит на площадке, рывок сдвигает его и груз. Настоящую сцену делает другой исполнитель.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Rules = require(Shared:WaitForChild("Drill"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)

local STAGE = CFrame.new(0, 2000, -4000) * CFrame.Angles(0, math.pi, 0)
local V3 = Vector3.new
local Scene = {}
Scene.__index = Scene

local count = 0
function Scene.begin(info: any): any
	count += 1
	local cam = Env.camera()
	local char = Env.player.Character :: Model?
	local e: any = setmetatable({
		info = info, t = 0, ready = false, free = false, done = false, paused = false, wait = 0, d = 0, goal = 0, kick = 0, busy = 0, last = nil,
		was = { cam.CameraType, cam.FieldOfView, cam.CFrame }, char = char, intro = if info.chain then 1.2 else 2.4,
	}, Scene)
	World.indoors = true
	local zone = Zones.list[math.max(1, PetData.pets[info.s].zone)]
	e.folder = Instance.new("Folder")
	e.folder.Name = "Drill"
	e.folder.Parent = Rig.root
	Make.part(V3(400, 2, 600), STAGE * CFrame.new(0, -1, -100), zone.ground, e.folder)
	for i = -8, 8 do
		Make.part(V3(2, 6 + i % 3 * 3, 2), STAGE * CFrame.new(if i % 2 == 0 then 26 else -26, 3, i * 14 - 60), zone.side, e.folder)
	end
	e.load = Make.part(V3(9, 8, 9), CFrame.identity, zone.edge, e.folder)
	e.level = PetData.level(info.x)
	e.rig = Party.petRig(info.s, info.m, 8 * PetData.grown(e.level))
	e:step(0)
	return e
end

function Scene.step(e: any, dt: number)
	if e.paused then
		dt = 0
	end
	e.t += dt
	e.wait = math.max(0, e.wait - dt)
	e.busy = math.max(0, e.busy - dt)
	e.ready = e.t > e.intro and e.busy <= 0 and not e.last
	e.free = e.ready and e.wait <= 0
	e.kick *= math.exp(-dt * 6)
	e.d += (e.goal - e.d) * (1 - math.exp(-dt * 9))
	if e.last then
		e.last += dt
		e.done = e.last > 1.5
	end
	Animator.step(e.rig, dt, STAGE * CFrame.new(0, 0, -e.d % 28), if e.kick > 0.2 then "run" else "idle", if e.kick > 0.2 then 26 else 0)
	e.load.CFrame = STAGE * CFrame.new(0, 4, 20 - e.d % 28)
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 40
	local at = V3(0, 5, -e.d % 28)
	cam.CFrame = CFrame.lookAt(STAGE * (at + V3(14, 7, -30)), STAGE * at) * Fx.shakeOffset(dt)
end

function Scene.pull(e: any, mult: number)
	e.wait = 1 / Rules.RATE
	e.goal += mult
	e.kick = 1
	Fx.shake(0.2 + mult * 0.15)
end
function Scene.help(e: any, mult: number)
	e.busy = 3
	e.goal += mult
	e.kick = 3
end
function Scene.grow(e: any, level: number)
	e.level = level
	e.rig:destroy()
	e.rig = Party.petRig(e.info.s, e.info.m, 8 * PetData.grown(level))
end
function Scene.pause(e: any, on: boolean)
	e.paused = on
end
function Scene.meters(_e: any, _have: number) end
function Scene.finish(e: any)
	e.last = 0
	e.kick = 2
end
function Scene.spot(e: any): Vector2
	local at = Env.camera():WorldToViewportPoint(STAGE * V3(0, 4, -e.d % 28))
	return if Env.test then Env.view() * Vector2.new(0.5, 0.55) else Vector2.new(at.X, at.Y)
end
function Scene.skip(e: any)
	e.t = math.max(e.t, e.intro)
end
function Scene.destroy(e: any)
	e.folder:Destroy()
	e.rig:destroy()
	count -= 1
	if count > 0 then
		return -- следующая тренировка уже началась
	end
	World.indoors = false
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView, cam.CFrame = e.was[1], e.was[2], e.was[3]
end

return Scene
