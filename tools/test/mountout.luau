-- Выезд верхом из своего двора на дорогу, поза на быстрых мониторах и шаг после схода. Настоящие Mount, Lake.move и лагерь. bash tools/test/mountout.sh [вид]
-- Суставы перед каждым кадром сбрасываются, как это делает Roblox: пропущенный кадр виден сразу.
local ONLY, LEVEL = string.match("--ARG", "^([%w_,]*):?l?(%d*)") LEVEL = tonumber(LEVEL) or 10 -- вид:l20, зверь двадцатого уровня
local V3, CF = Vector3.new, CFrame.new
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " — " .. tostring(extra) else ""))
end
local Mount, Marks, Rig, Plots, Camp = mod("Mount"), require(Shared.Mounts), mod("Rig"), require(Shared.Plots), mod("CampView")
local now = 1000
Mount.now = function() return now end
mod("Lake").now = Mount.now
local ready = os.time() - 10
State.set(state({ speed = 9e6, best = 40000, runs = 20, hatched = 20, nestSlots = 6, nests = { { egg = "snow_egg", at = ready }, { egg = "snow_egg", at = ready }, { egg = "snow_egg", at = ready }, { egg = "snow_egg", at = ready }, { egg = "snow_egg", at = ready }, { egg = "snow_egg", at = ready } } }))
me.attrs.Decor = (require(Shared.Decor) :: any).pack((require(Shared.Decor) :: any).START[3])
me.attrs.Yard = nil
World.init() Hud.init() Windows.init() World.zone(1)
char:Destroy()
Camp.build() for _ = 1, 20 do Camp.update(0.1, true) task.wait() end
local yard = Plots.yard(1)
local hum, r, high
local function born(at)
	if me.Character then me.Character:Destroy() end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	for _, o in m:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local j = Instance.new("Motor6D")
			j.Name, j.C0, j.C1, j.Part0, j.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			j.Parent = o.Parent o:Destroy()
		end
	end
	m.HumanoidRootPart.Anchored = true
	m.Parent = WS
	me.Character, me.Parent = m, true
	hum, r = m:FindFirstChildOfClass("Humanoid"), m.HumanoidRootPart
	high = hum.HipHeight + r.Size.Y / 2
	hum.WalkSpeed = 28
	r.CFrame = at + V3(0, high + 0.5, 0)
end
local HZ, stick = 60, Vector3.zero
local real = Mount.move
local bump = RaycastParams.new() bump.RespectCanCollide = true bump.CollisionGroup = "Players"
Mount.move = function(one, vx, vz, yaw) -- тот же Lake.move, а едет и упирается за него проверка
	real(one, vx, vz, yaw)
	local v = V3(vx, 0, vz) / HZ
	bump.FilterDescendantsInstances = { me.Character }
	if v.Magnitude > 0 and WS:Raycast(one.root.Position, v + v.Unit, bump) then v = Vector3.zero end
	one.root.CFrame += v
end
Mount.input = function() return stick end
Net.Send = function(name) if name == "Mount.Off" then me.attrs.Mount = nil end end
local cam = WS.CurrentCamera
local lost, still, worstJump, last
local function step(frame)
	local dt = 1 / HZ
	now += dt
	Mount.drive(dt)
	local y = Mount.ground(V3(r.Position.X, 3, r.Position.Z), 2, 8) or 0.5
	r.CFrame = CF(r.Position.X, y + high, r.Position.Z) * r.CFrame.Rotation
	for _, m in me.Character:GetDescendants() do if m:IsA("Motor6D") then m.Transform = CFrame.identity end end
	Mount.pose(dt)
	local one = Mount.all[me]
	if one and (one.phase == "up" and one.t > 0.1 or one.phase == "ride" or one.phase == "down") then
		local moved = 0
		for _, m in me.Character:GetDescendants() do if m:IsA("Motor6D") and m.Transform ~= CFrame.identity then moved += 1 end end
		if moved == 0 then lost += 1 end
	end
	if frame % math.ceil(HZ / 20) == 0 then Camp.update(0.05, true) end
	Mount.update(dt) Rig.flush()
	cam.CFrame = CFrame.lookAt(r.Position + V3(10, 12, 18), r.Position)
	if frame % 60 == 0 then task.wait() end
end
local function run(sec, stop) for n = 1, math.ceil(sec * HZ) do step(n) if stop and stop() then return n / HZ end end return nil end
local FLAT = V3(1, 0, 1)
local list = {}
for kind in Marks.KIND do if ONLY == "" or string.find(ONLY, kind, 1, true) then table.insert(list, kind) end end
table.sort(list)
for i, kind in list do
	local look = Mount.lookOf(kind, LEVEL)
	for _, hz in { 60, 240 } do
		HZ, lost, stick = hz, 0, Vector3.zero
		local from = yard * CF(0, 0, 40)
		born(from) -- лицом к дороге
		me.attrs.Mount = Marks.write(`{kind}:normal:{LEVEL}`, now)
		run(look.board.long + 3.4)
		local one = Mount.all[me]
		check(kind .. " " .. hz .. ": в седле", one ~= nil and one.phase == "ride")
		local start = r.Position
		stick = (yard.LookVector * FLAT).Unit
		local took = run(6, function() return ((r.Position - start) * FLAT):Dot(stick) > 52 end)
		check(kind .. " " .. hz .. ": со двора прямо на дорогу", took ~= nil, if took then string.format("%.1f с", took) else string.format("проехал %.0f", ((r.Position - start) * FLAT):Dot(stick)))
		-- Открыл яйцо из седла: зверь стоит под ним, клавиши его не трогают, после сцены едет дальше.
		run(0.5)
		Camp.leave(Mount.quit) World.indoors = true
		stick = Vector3.zero run(1.5)
		local before = r.Position
		stick = (yard.LookVector * FLAT).Unit Mount.press() Mount.jump() run(1.5)
		local held = ((r.Position - before) * FLAT).Magnitude
		World.indoors = false run(1)
		check(kind .. " " .. hz .. ": яйцо из седла", Mount.on() and me.attrs.Mount ~= nil and held < 0.5 and ((r.Position - before) * FLAT).Magnitude > 4, string.format("за сцену %.2f, потом %.1f", held, ((r.Position - before) * FLAT).Magnitude))
		-- Стройка из седла: зверь ждёт, как над яйцом.
		mod("Env").build = true
		stick = Vector3.zero run(1.5)
		local stood = r.Position
		stick = (yard.LookVector * FLAT).Unit Mount.jump() run(1)
		check(kind .. " " .. hz .. ": стройка из седла", Mount.on() and ((r.Position - stood) * FLAT).Magnitude < 0.5)
		mod("Env").build = false
		stick = Vector3.zero
		run(1)
		me.attrs.Mount = nil
		run(6)
		check(kind .. " " .. hz .. ": ни кадра без позы", lost == 0, lost)
		check(kind .. " " .. hz .. ": слез и может идти", Mount.all[me] == nil and hum.WalkSpeed == 28 and hum.AutoRotate, string.format("шаг %.1f", hum.WalkSpeed))
		-- Слепили снеговика, пока садился: стоит, а не бегает снеговиком (замечание 01.01.2027).
		for _, when in { 0.5, look.board.long * 0.5 + 0.9 } do
			me.attrs.Mount = Marks.write(`{kind}:normal:{LEVEL}`, now)
			run(when)
			me.attrs.Snowman = now + 3
			run(0.2)
			me.attrs.Mount = nil
			stick = (yard.LookVector * FLAT).Unit
			local was, ran = r.Position, 0
			run(2, function() ran = math.max(ran, hum.WalkSpeed) return false end)
			check(string.format("%s %d: снеговик на %.1f с посадки стоит", kind, hz, when), Mount.all[me] == nil and hum.WalkSpeed == 0 and ran == 0 and ((r.Position - was) * FLAT).Magnitude < 0.5, string.format("шаг %.1f", ran))
			stick = Vector3.zero
			me.attrs.Snowman = nil hum.WalkSpeed, hum.JumpPower, hum.AutoRotate = 28, 50, true
			run(2)
		end
	end
end
-- Столб чуть сбоку от носа на пустом месте: человек просто держит вперёд, зверь обходит с той стороны, где ближе.
local field = Instance.new("Part")
field.Anchored, field.Size, field.Position = true, V3(200, 1, 200), V3(4000, 0, 0)
field.Parent = WS
HZ = 60
for _, kind in list do
	local look = Mount.lookOf(kind, LEVEL)
	for _, side in { -1, 1 } do
		born(CF(4000, 0.5, 60))
		stick = Vector3.zero
		me.attrs.Mount = Marks.write(`{kind}:normal:{LEVEL}`, now)
		run(look.board.long + 3.4)
		local from = CF(r.Position) * r.CFrame.Rotation
		local post = Instance.new("Part")
		post.Anchored, post.Size = true, V3(1.2, 14, 1.2)
		post.CFrame = from * CF(side * 0.4 * look.wide, 0, -look.nose * look.k - 9)
		post.Parent = WS
		stick = from.LookVector
		local wide = 0
		local took = run(6, function()
			local p = from:PointToObjectSpace(r.Position)
			if math.abs(p.X) > math.abs(wide) then wide = p.X end
			return -p.Z > look.nose * look.k + 24
		end)
		check(string.format("%s: столб %s от носа", kind, if side < 0 then "слева" else "справа"), took ~= nil and wide * side < 0, string.format("%s, ушёл вбок на %.1f", if took then string.format("%.1f с", took) else "застрял", wide))
		stick = Vector3.zero
		post:Destroy()
		Mount.quit() run(0.3)
	end
end
field:Destroy()
for _ = 1, 200 do mod("YardDecor").update(0.05, true) end
local blocksN = 0
for _, o in WS:GetDescendants() do if o:IsA("Part") and o.CanCollide and o.Transparency == 1 then blocksN += 1 end end
check("двор обставлен", blocksN > 20, blocksN)
-- Обставленный двор: из десяти мест на дорогу, на ручке человек: упёрся, берёт в сторону.
HZ = 60
for _, kind in list do
	local look, out, slow, where = Mount.lookOf(kind, LEVEL), 0, 0, {}
	local spots = { { 0, 50 }, { 20, 80 }, { -20, 80 }, { 12, 30 }, { -12, 30 }, { 24, 50 }, { -24, 50 }, { 0, 88 }, { 8, 66 }, { -8, 66 } }
	for n, at in spots do
		born(yard * CF(at[1], 0, at[2]) * CFrame.Angles(0, n * 1.3, 0))
		stick = Vector3.zero
		me.attrs.Mount = Marks.write(`{kind}:normal:{LEVEL}`, now)
		run(look.board.long + 3.4)
		local go, was, side, turn, took = (yard.LookVector * FLAT).Unit, r.Position, 1, 0, nil
		for s = 1, 60 do
			stick = if turn > 0 then CFrame.Angles(0, side * 1.2, 0):VectorToWorldSpace(go) else go
			run(0.25)
			if yard:PointToObjectSpace(r.Position).Z < -12 then took = s / 4 break end
			if (r.Position - was).Magnitude < 1.2 and turn <= 0 then turn, side = 4, -side end
			turn -= 1
			was = r.Position
		end
		if took then out += 1 slow = math.max(slow, took) else local p2 = yard:PointToObjectSpace(r.Position) table.insert(where, string.format("%d,%d встал у %.0f,%.0f", at[1], at[2], p2.X, -p2.Z)) end
		stick = Vector3.zero
		Mount.quit() run(0.3)
	end
	check(kind .. ": из обставленного двора", out == #spots and slow <= 10.5, string.format("%d из %d, дольше всего %.1f с. %s", out, #spots, slow, table.concat(where, "; ")))
end
-- слез у гнезда: оно снова держит
local hard, all = 0, 0
for _ = 1, 3 do Camp.update(0.1, true) end
r.CFrame = yard * CF(0, 5, 60) Camp.update(0.1, true)
for _, o in WS:GetDescendants() do if o.Name == "Nests" then for _, p2 in o:GetChildren() do if p2:IsA("Part") and p2.Shape == Enum.PartType.Cylinder then all += 1 if p2.CanCollide then hard += 1 end end end end end
check("слез и отошёл: гнёзда снова твёрдые", all > 0 and hard == all, hard .. " из " .. all)
print(table.concat(log, "\n") .. "\nошибок " .. fails .. " из " .. #log)
return "x"
