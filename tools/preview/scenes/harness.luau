-- Упряжной зверь сбоку, каждый кадр: бег заезда и прыжок. SCENE=harness strip.sh <зверь>_<скорость>. Кадров 30 в секунду, как на слабом телефоне: рывки видны тут.
local s, speed = string.match("--ARG", "^(.-)_(%d+)$")
local v = tonumber(speed) or 60
local V3, CF = Vector3.new, CFrame.new
local Animator, Party = mod("Animator"), mod("Party")
env.view = Vector2.new(640, 480)
char:Destroy() for _, o in WS:GetChildren() do if o:IsA("BasePart") and o.ClassName ~= "Terrain" then o:Destroy() end end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local function slab(size, at, hex) local p = Instance.new("Part") p.Size, p.CFrame, p.Anchored, p.Color = size, at, true, Color3.fromHex(hex) p.Parent = WS end
slab(V3(60, 1, 400), CF(0, -0.5, -150), "DCE8F2")
for i = 0, 80 do slab(V3(60, 0.04, 0.3), CF(0, 0, 30 - i * 4), if i % 5 == 0 then "7C93B5" else "B8C8DC") end
local rig = Party.petRig(s, "normal", 7)
local a, z, t, cam = rig.anim, 0, 0, WS.CurrentCamera
Animator.step(rig, 1 / 30, CF(), "run", v)
a.phase, a.seed, a.t, a.mode = 0, 1, 1, 1
local function step()
	t += 1 / 30 z -= v / 30
	local q = (t - 1.4) * 3 - 0.9 -- присед, полёт, посадка
	a.tau = if t > 1.4 and q < 2 then q else nil
	a.up = if q > 0 and q < 1 then 4 * q * (1 - q) * rig.height * 0.8 else 0
	a.floor = 0
	Animator.step(rig, 1 / 30, CF(0, 0, z), "run", v)
	Rig.flush()
	local o = V3(0, rig.height * 0.55, z)
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 24
	cam.CFrame = CFrame.lookAt(o + V3(math.max(rig.height, rig.size.Z) * 2.9, rig.height * 0.25, 0), o)
end
local was, top, list = {}, 0, {}
for k = 1, 75 do
	step()
	for i, node in rig.nodes do
		if string.find(node.name, "^Leg") then
			if was[i] and k > 20 then
				local _, r = (was[i]:Inverse() * node.rot):ToAxisAngle()
				r = math.deg(math.abs(r)) top = math.max(top, r)
				if r > 50 then table.insert(list, string.format("%.2f %s %.0f", t, node.name, r)) end
			end
			was[i] = node.rot
		end
	end
	if t > 1.1 and type(snap) == "function" then snap() end
end
print(string.format("%s: сустав ноги за кадр до %.0f°", s, top), table.concat(list, ", "))
if type(snap) == "function" then return tapeOut() end
return "[]"
