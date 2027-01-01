-- Как ломают езду верхом: настоящий Mount, тело игрока и стены. Запуск: bash tools/test/mountride.sh prism_ceratops [r6|tall|small]
-- Уходит посреди посадки, гибнет, зверя продают на бегу, стена у носа и сбоку, чужой всадник рядом, 10, 30 и 60 кадров в секунду. После каждого случая лишних деталей в мире нет и прыжок прежний.
local KIND, BODY = string.match("--ARG", "^([%w_]+):?(%w*)")
local LEVEL = tonumber(string.match(BODY, "^l(%d+)")) or 10 -- вид:l20, зверь двадцатого уровня
local V3, CF = Vector3.new, CFrame.new
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " — " .. tostring(extra) else ""))
end
local Mount, Marks, Rig = mod("Mount"), require(Shared.Mounts), mod("Rig")
local look = Mount.lookOf(KIND, LEVEL)
local now, HZ = 1000, 30
Mount.now = function() return now end
mod("Lake").now = Mount.now
State.set(state({ speed = 9e6, best = 40000, runs = 20, hatched = 20 }))
World.init() Hud.init() Windows.init() World.zone(1)
char:Destroy()
local AT = V3(4000, 0, 4000)
local p = Instance.new("Part") p.Anchored = true p.Size = V3(900, 2, 900) p.CFrame = CF(4000, -0.5, 4000) p.Parent = WS
local ICE = 0.5
local walls = Instance.new("Folder") walls.Parent = WS
local function wall(size, at) local w = Instance.new("Part") w.Anchored = true w.Size = size w.CFrame = CF(AT) * at w.Parent = walls return w end
local function body()
	local kind = if BODY == "r6" then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), kind)
	for _, o in m:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local j = Instance.new("Motor6D")
			j.Name, j.C0, j.C1, j.Part0, j.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			j.Parent = o.Parent o:Destroy()
		end
	end
	if BODY == "tall" then m:ScaleTo(1.3) elseif BODY == "small" then m:ScaleTo(0.7) end
	m.HumanoidRootPart.Anchored = true
	m.Parent = WS
	return m
end
local hum, r, high, vy, hop, top0
local function born()
	if me.Character then me.Character:Destroy() end
	local m = body()
	me.Character, me.Parent = m, true
	hum, r = m:FindFirstChildOfClass("Humanoid"), m.HumanoidRootPart
	high = if m:FindFirstChild("LeftFoot") then hum.HipHeight + r.Size.Y / 2 else 3
	vy, hop = 0, 0
	r.CFrame = CF(AT + V3(0, ICE + high, 0))
	hum.JumpPower, hum.JumpHeight = 50, 7.2
end
Mount.move = function(one, vx, vz, yaw)
	local q = one.root.Position
	one.root.CFrame = CF(q.X + vx / HZ, q.Y, q.Z + vz / HZ) * CFrame.Angles(0, yaw, 0)
end
local stick = Vector3.zero
Mount.input = function() return stick end
Net.Send = function(name) if name == "Mount.Off" then me.attrs.Mount = nil end end
local cam = WS.CurrentCamera
local worst = { bad = 0, head = 0, low = 9 }
local wasHead
local function step(keep)
	local dt = 1 / HZ
	now += dt
	Mount.drive(dt)
	if hop > 0 or vy > 0 then
		vy -= 196.2 * dt vy = Mount.fall(vy, dt) or vy hop = math.max(0, hop + vy * dt) if hop == 0 then vy = 0 end
	end
	if BODY == "camp" then ICE = Mount.ground(V3(r.Position.X, 3, r.Position.Z), 2, 8) or ICE end
	if r and r.Parent then r.CFrame = CF(r.Position.X, ICE + high + hop, r.Position.Z) * r.CFrame.Rotation end
	Mount.pose(dt) World.update(dt) Mount.update(dt) Rig.flush()
	if r and r.Parent then cam.CFrame = CFrame.lookAt(r.Position + V3(10, 12, 18), r.Position) end
	local one = Mount.all[me]
	if one and one.body.base then
		for _, node in one.body.rig.nodes do local w = node.world if w and w.X ~= w.X then worst.bad += 1 end end
		local hip = one.doll.spec and one.doll.spec.hip
		if hip and hip.X ~= hip.X then worst.bad += 1 end
		if keep then keep(one) end
	end
end
local function run(sec, keep) for _ = 1, math.ceil(sec * HZ) do step(keep) end end
local names = {} -- что насчитал в последний раз: видно в строке проверки
local function count() -- звери, сугробы, попона и светящиеся полоски. Отпечатки лап живут в общем запасе, сияние неба принадлежит миру: не считаются
	local n = 0
	table.clear(names)
	for _, o in Rig.root:GetChildren() do
		if o:IsA("Model") and not string.find(o.Name, "^print_") or o.Name == "cloth" or o:IsA("Part") and o.Position.Y > -300 and o.Size.X < 100 and (o.Shape == Enum.PartType.Ball or o.Material == Enum.Material.Neon) then
			n += 1
			names[o.Name] = (names[o.Name] or 0) + 1
		end
	end
	return n
end
local function on() me.attrs.Mount = Marks.write(`{KIND}:normal:{LEVEL}`, now) end
local function sit() stick = Vector3.zero on() run(look.board.long + 3.4) end -- ручка отпущена: иначе посадку оборвёт и зверь уедет раньше проверки
local empty = count()
local function clean(name) -- всё убрано: зверя нет, лишних деталей нет, прыжок прежний, игрок на земле
	run(8)
	local one = Mount.all[me]
	local rest = count()
	local what = ""
	for name2, many in names do what ..= name2 .. " " .. many .. " " end
	local still = 0
	for _, m in if me.Character then me.Character:GetDescendants() else {} do if m:IsA("Motor6D") then local x, y, z = m.Transform:ToOrientation() still = math.max(still, math.abs(x) + math.abs(y) + math.abs(z)) end end
	check(name, one == nil and rest <= empty and hum.JumpPower == 50 and math.abs(hum.JumpHeight - 7.2) < 0.01 and hum.AutoRotate, string.format("зверь %s, деталей лишних %d, прыжок %.0f%s", tostring(one and one.phase), rest - empty, hum.JumpPower, if rest > empty then ", " .. what else ""))
	stick = Vector3.zero
end
-- Настоящий лагерь: mountride.sh <вид>:camp. Верхом на полном ходу во всё, что больше человека, с двух сторон, и поворот у стены.
if BODY == "camp" then
	local Camp = mod("CampView")
	me.attrs.Decor = me.attrs.Decor Camp.build() for _ = 1, 20 do Camp.update(0.1, true) end
	AT = V3(0, 0, 0)
	local solids = {}
	for _, o in WS:GetDescendants() do
		if o:IsA("BasePart") and o.CanCollide and o.Size.Y > 0 and o ~= p then
			local _, size = o.CFrame, o.ExtentsSize
			if o.Position.Y + size.Y / 2 > 3 and o.Position.Z < 420 and math.abs(o.Position.X) < 420 then table.insert(solids, o) end
		end
	end
	local wide = OverlapParams.new() wide.RespectCanCollide = true wide.FilterDescendantsInstances = {}
	born()
	wide:AddToFilter(me.Character) wide:AddToFilter(p)
	sit()
	local one = Mount.all[me]
	local long, tall = look.nose * one.body.s, look.height * 0.8
	local probe = Instance.new("Part") probe.Anchored = true probe.CanCollide = false probe.CanQuery = false probe.Transparency = 1 probe.Parent = WS
	local function within(at, size) probe.Size = size probe.CFrame = at return WS:GetPartsInPart(probe, wide) end -- по самой форме, а не по коробке вокруг неё: у стволов углы пустые
	local function home(at) local q = require(Shared.Plots).yard(me.attrs.Plot or 1):PointToObjectSpace(at.Position) return math.abs(q.X) < 48 and q.Z > -14 and q.Z < require(Shared.Plots).LONG + 2 end -- в своём дворе краями задевать можно (Mount.drive)
	local function hits(at, cut) -- что внутри короба зверя, ужатого на cut. Дорожка не преграда: на неё заходят по скату
		local out = {}
		for _, o in within(at * CF(0, 1.9 + (tall - 1.9) / 2, -(long - cut) / 2), V3(math.max(0.4, ((if home(at) then math.min(look.wide, 2.3) else look.wide) - cut) * 2), tall - 1.9, long - cut)) do if o.CanCollide and (o.Parent :: any).Name ~= "Mill" and o.Position.Y + o.ExtentsSize.Y / 2 > 3 then table.insert(out, o) end end
		return out
	end
	-- что видно, а преграды нет
	local seen, open = {}, {}
	for _, m in WS:GetDescendants() do
		if m:IsA("Model") and m ~= me.Character then
			local at, size = m:GetBoundingBox()
			if m.Name ~= "bo_finch" and not require(Shared.Mounts).KIND[m.Name] and size.Y > 6 and size.Y < 120 and at.Y - size.Y / 2 < 3 and mod("CampLand").clear(at.X, at.Z, -40) and #WS:GetPartBoundsInBox(at, size * V3(0.8, 1, 0.8), wide) == 0 then
				local key = m.Name if not seen[key] then seen[key] = true table.insert(open, string.format("%s %.0f,%.0f (%.0fx%.0fx%.0f)", key, at.X, at.Z, size.X, size.Y, size.Z)) end
			end
		end
	end
	check("у всего, что выше 6 studs, есть преграда", #open == 0, table.concat(open, "; "))
	table.sort(solids, function(a, b) return a.ExtentsSize.Magnitude > b.ExtentsSize.Magnitude end)
	local tried, through, deep, spun, names = 0, 0, 0, 0, {}
	local cams, camin = 0, 0
	local ends = os.clock() + 110
	for i, o in solids do
		task.wait() if os.clock() > ends then break end
		local size = o.ExtentsSize
		for n = 0, 3 do
			local dir = CFrame.Angles(0, n * math.pi / 2 + 0.35, 0).LookVector
			local aim = o.Position * V3(1, 0, 1)
			local back = math.min(60, (math.abs(dir.X) * size.X + math.abs(dir.Z) * size.Z) / 2) + long + 16
			local start = aim - dir * back
			local face = CFrame.lookAlong(start, dir)
			if #hits(face, -1.5) == 0 and mod("CampLand").clear(start.X, start.Z, 6) and #WS:GetPartBoundsInBox(face * CF(0, 6, 4), V3(8, 8, 14), wide) == 0 then
				tried += 1
				r.CFrame = CF(start.X, ICE + high, start.Z) * face.Rotation
				Mount.shift(select(2, face:ToEulerAnglesYXZ()))
				stick = dir
				local inside, turned = 0, 0
				local function look2(from) for _, c in { 0.25, 0.6, 1.1 } do if #hits(CF(r.Position.X, 0, r.Position.Z) * r.CFrame.Rotation, c) > 0 then if from == 1 then inside = math.max(inside, c) else turned = math.max(turned, c) end end end end
				local function eye() -- камера игрока: за спиной, 17 studs, наклон как в игре
					cam.CFrame = CFrame.lookAt(r.Position + V3(0, 4, 0) - dir * 16 + V3(0, 5, 0), r.Position + V3(0, 4, 0))
					Mount.eye(1 / HZ) cams += 1
					if #within(cam.CFrame, V3(0.2, 0.2, 0.2)) > 0 then camin += 1 end
				end
				run(1.3, function() look2(1) eye() end)
				stick = CFrame.Angles(0, if n % 2 == 0 then 1.6 else -1.6, 0) * dir
				run(0.7, function() look2(2) eye() end)
				stick = Vector3.zero run(0.1)
				if inside >= 0.6 or turned >= 1.1 then through += 1 if #names < 14 then table.insert(names, string.format("%s %.0f,%.0f %.0fx%.0fx%.0f путь %d: прямо %.1f, в повороте %.1f", o.Name .. "/" .. (o.Parent :: any).Name, aim.X, aim.Z, size.X, size.Y, size.Z, n, inside, turned)) end end
				deep, spun = math.max(deep, inside), math.max(spun, turned)
			end
		end
	end
	check(string.format("лагерь: %d подъездов к %d преградам, зверь в них не входит", tried, #solids), through == 0 and tried > 30, string.format("вошёл %d раз, прямо до %.1f, в повороте до %.1f; %s", through, deep, spun, table.concat(names, "; ")))
	check("камера не внутри преград", camin == 0, string.format("%d кадров из %d", camin, cams))
	if look.glide then -- крылатый: двенадцать сторон, прыгает со взмахом без передышки: за край лагеря и на крыши не попал
		local out, roof, seen2 = 0, 0, {}
		local function inside(x, z)
			local yes, list = false, mod("CampLand").EDGE
			for i, a in list do local b = list[i % #list + 1] if (a[2] > z) ~= (b[2] > z) and x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1] then yes = not yes end end
			return yes
		end
		local under = RaycastParams.new() under.RespectCanCollide = true under.FilterDescendantsInstances = { me.Character, p }
		for n = 0, 11 do
			task.wait()
			local way = CFrame.Angles(0, n * math.pi / 6 + 0.13, 0).LookVector
			hop, vy = 0, 0
			r.CFrame = CFrame.lookAlong(V3(0, ICE + high, 60), way)
			Mount.shift(select(2, r.CFrame:ToEulerAnglesYXZ())) stick = way
			for i = 1, 12 * HZ do
				if hop == 0 and i % 9 == 0 then vy = 50 * look.spring elseif i % 4 == 0 then Mount.jump() end
				step()
				if i % 60 == 0 then stick = CFrame.Angles(0, 0.35 * math.sin(i), 0) * way end
				local at = r.Position
				if not inside(at.X, at.Z) then out += 1 end
				if hop > 1 then
					local hit = WS:Raycast(at, V3(0, -hop - high, 0), under)
					if hit and hit.Position.Y > ICE + 5.3 then roof += 1 seen2[hit.Instance:GetFullName()] = (seen2[hit.Instance:GetFullName()] or 0) + 1 end
				end
			end
		end
		local names2 = {} for k, v in seen2 do table.insert(names2, k .. " " .. v) end
		check("полёт по лагерю в 12 сторон: за край не вылетает", out == 0, out .. " кадров")
		check("полёт по лагерю: над высоким не оказывается", roof == 0, roof .. " кадров; " .. table.concat(names2, "; "))
	end
	print(table.concat(log, "\n") .. "\nошибок " .. fails .. " из " .. #log)
	return "x"
end
born()
-- Между частями отдаём ход: Roblox обрывает скрипт, который не отпускал его около 10 с, а вся проверка на медленной машине идёт дольше.
-- 0. Сколько ждёт игрок: от просьбы до первого своего шага, от слезания до свободы.
task.wait()
do
	on()
	local t, went = 0, nil
	while t < 6 and not went do
		t += 1 / HZ
		local one = Mount.all[me]
		if one and one.phase ~= "come" then stick = V3(0, 0, -1) end
		local was = r.Position
		step()
		if one and one.phase ~= "come" and (one.phase == "ride" or one.t > look.board.free) and ((r.Position - was) * V3(1, 0, 1)).Magnitude * HZ > 1.5 then went = t end
	end
	check("от нажатия до своего шага не дольше 3,5 с", went and went <= 3.5, tostring(went))
	stick = Vector3.zero run(3)
	me.attrs.Mount = nil
	local gone = 0
	while Mount.all[me] and gone < 6 do gone += 1 / HZ step() end
	check("сход отдаёт управление за 1,2 с", look.leave.long <= 1.2 and gone < 1.5, string.format("%.2f", gone))
	clean("  сел, проехал, слез")
end
-- Зверь стоял рядом и подходит боком: шея и морда не идут сквозь голову игрока, с какой бы стороны он ни стоял.
do
	local least, said = 99, ""
	for _, f in { { 0, -5, 0 }, { 0, -6, math.pi }, { -5, 0, 0 }, { 5, 0, 0 }, { 4, -4, 1.57 }, { -4, -4, -1.57 }, { -6, -6, 2.6 }, { 8, -14, 1 } } do
		Mount.source = function() return CF(r.Position) * CFrame.Angles(0, select(2, r.CFrame:ToEulerAnglesYXZ()), 0) * CF(f[1], 0, f[2]) * CFrame.Angles(0, f[3], 0) end
		on()
		run(4, function(one)
			if one.phase ~= "come" or one.t < 0.1 then return end -- до 0,1 с он там, куда его поставила проверка
			local head = r.Position + V3(0, 1.5, 0) -- сама деталь Head здесь за корнем не ходит
			local p, q = one.body.rig:node("Chest").Position, one.body.rig:node("Head").Position
			local way = q - p
			local far = (p + way * math.clamp((head - p):Dot(way) / math.max(way:Dot(way), 0.01), 0, 1) - head).Magnitude
			if far < least then least, said = far, string.format("из %.0f %.0f, %.2f с", f[1], f[2], one.t) end
		end)
		me.attrs.Mount = nil
		run(3)
	end
	Mount.source = nil
	check("подходит к игроку, не проходя сквозь него", least > 0.75 and least < 20, string.format("от хребта до головы %.2f, %s", least, said))
	clean("  подошёл с восьми сторон")
end
-- 1. Уходит посреди посадки: сервер снял с седла.
task.wait()
for _, t in { 0.1, 0.5, 1.1, 1.7, 2.1, 2.5, 2.9, 3.3, 3.8 } do
	born() on() run(t)
	local phase = Mount.all[me] and Mount.all[me].phase
	me.attrs.Mount = nil
	clean(string.format("ушёл через %.1f с после просьбы (%s)", t, tostring(phase)))
end
-- 2. Персонаж исчез или погиб: на зове, на посадке, на бегу, на трюке.
task.wait()
for _, t in { 0.8, 2.3, 4.8, 12 } do
	born() on() run(4, nil) if t < 4 then me.attrs.Mount = nil run(6) born() on() run(t) elseif t < 9 then stick = V3(0, 0, -1) run(1) else run(8) end
	local one = Mount.all[me]
	local what = one and (one.phase .. (if one.trick then ", трюк" else ""))
	hum.Health = 0 me.attrs.Mount = nil step() 
	local gone = Mount.all[me] == nil
	born()
	clean(string.format("погиб (%s)", tostring(what)))
	check("  в тот же кадр снят", gone)
end
do
	born() sit() stick = V3(0, 0, -1) run(0.6)
	me.Character:Destroy() me.Character = nil step() step()
	check("персонаж пропал на бегу: не падает", Mount.all[me] == nil)
	me.attrs.Mount = nil born() clean("  и всё убрано")
end
-- 3. Зверя продали на бегу и в прыжке.
task.wait()
born() sit() stick = V3(0, 0, -1) run(1.5) me.attrs.Mount = nil
clean("продан на бегу")
born() sit() stick = V3(0, 0, -1) run(1) vy = 50 * (look.spring or 1) run(0.2) me.attrs.Mount = nil
clean("продан в прыжке")
born() sit() run(7) check("трюк сам начался", Mount.all[me] and Mount.all[me].trick ~= nil) me.attrs.Mount = nil clean("продан на трюке")
-- 4. Стены.
task.wait()
do
	born() sit()
	wall(V3(400, 30, 4), CF(0, 15, -40)) -- шире, чем успеет обежать
	local deep, back, was, s = -9, 0, 0, nil
	local x0 = r.Position.X -- зверь мог лечь сбоку от игрока: едет оттуда
	stick = V3(0, 0, -1)
	run(4, function(one) s = one.body.s deep = math.max(deep, look.nose * s - (38 - (AT.Z - one.root.Position.Z))) end)
	check("морда в стену не входит", deep < 0.7, string.format("%.2f", deep))
	check("  и вдоль неё не едет: игрок жмёт прямо", math.abs(r.Position.X - x0) < 3, string.format("%.1f", r.Position.X - x0))
	-- крутой поворот вдоль стены и обратно
	local jump, last = 0, r.Position
	for _, way in { V3(1, 0, 0), V3(-1, 0, 0), V3(0.7, 0, -0.7), V3(-0.7, 0, -0.7), V3(0, 0, 1), V3(0, 0, -1) } do
		stick = way
		run(1.1, function(one) jump = math.max(jump, (one.root.Position - last).Magnitude) last = one.root.Position back = math.max(back, 2 - (38 - (AT.Z - one.root.Position.Z))) end)
	end
	check("крутой поворот у стены: корень не в стене и без скачка", back < 1.2 and jump < look.run * 1.25 / HZ + 0.15, string.format("%.2f, шаг %.2f", back, jump))
	me.attrs.Mount = nil clean("  слез у стены")
	-- Столб точно на пути и чуть сбоку: игрок жмёт только вперёд, зверь обходит его сам (выезд трицератопса из двора, 01.01.2027).
	for _, off in { 0, 1.5, -2.5 } do
		walls:ClearAllChildren() wall(V3(2, 30, 2), CF(off, 15, -45))
		born() sit() stick = V3(0, 0, -1)
		local took = nil
		run(6, function() if not took and AT.Z - r.Position.Z > 60 + look.nose then took = true end end)
		check(string.format("столб на %.1f обходит сам", off), took, string.format("проехал %.1f", AT.Z - r.Position.Z))
		me.attrs.Mount = nil run(6)
	end
	walls:ClearAllChildren()
	-- дом с углом: проход шире корня, уже зверя
	born() sit() local z0 = math.max(0, AT.Z - r.Position.Z - 7) wall(V3(20, 20, 20), CF(-14, 10, -30 - z0)) wall(V3(20, 20, 20), CF(14, 10, -30 - z0)) -- король ссаживает игрока на 20 studs вперёд
	stick = V3(0, 0, -1) local far = 0
	run(3, function(one) far = math.max(far, AT.Z - z0 - one.root.Position.Z) end)
	check("в щель уже себя не лезет", look.wide <= 3.4 or far < 24, string.format("прошёл %.1f", far))
	me.attrs.Mount = nil stick = Vector3.zero clean("  слез в щели")
	walls:ClearAllChildren()
	-- сел в тесном углу
	born() wall(V3(40, 20, 2), CF(0, 10, -5)) wall(V3(2, 20, 40), CF(-6, 10, 0))
	on() local inside = 0
	run(look.board.long + 3.2, function(one) if one.phase == "up" and one.t > one.look.board.free then local q = CF(AT):PointToObjectSpace(one.root.Position) inside = math.max(inside, 1 - (q.Z + 4), 1 - (q.X + 5)) end end)
	check("в углу садится там, где есть место", Mount.all[me] and Mount.all[me].phase == "ride" and inside < 0.6, string.format("%.2f", inside))
	me.attrs.Mount = nil clean("  слез в углу")
	walls:ClearAllChildren()
end
-- 5. Рядом едет чужой, потом выходит из игры.
task.wait()
do
	born()
	local him = body()
	local friend = person("Друг", { Plot = 5 }, him) friend.UserId, friend.Parent = 77, true
	table.insert(env.players, friend)
	him.HumanoidRootPart.CFrame = CF(AT + V3(9, ICE + high, 0))
	friend.attrs.Mount = Marks.write(KIND .. ":gold:40", now) on() run(6)
	local both = Mount.all[me] and Mount.all[friend] and Mount.all[me].phase == "ride" and Mount.all[friend].phase == "ride"
	check("чужой рядом: сели оба", both)
	run(6)
	table.remove(env.players) Mount.all[friend].player.Parent = nil
	friend.attrs.Mount = nil env.players = { me } him:Destroy()
	local ok, why = pcall(run, 1)
	check("чужой вышел: не падает", ok, why)
	me.attrs.Mount = nil
	-- чужого без кода выхода убирает проверка player.Parent, в облаке она молчит
	local left = Mount.all[friend]
	if left then
		for _, p2 in left.props do (if p2.Parent and p2.Parent ~= Rig.root then p2.Parent else p2):Destroy() end -- игра снимает их сама вместе со зверем
		left.body.rig:destroy() Mount.all[friend] = nil
	end
	clean("  свой слез")
end
-- 6. Кадры: голова не дёргается, числа целы.
task.wait()
for _, hz in { 10, 30, 60 } do
	local most = if hz == 10 then 24 else 15 -- при 10 кадрах на один удар шага приходится два кадра: ровная раскачка в полстуда сама даёт до 20 -- мера в studs/с, а не в studs за кадр: толчок прыжка это скачок скорости, он не должен зависеть от частоты кадров
	HZ = hz born() on()
	local top, last, v, when, clock = 0, nil, nil, "", 0
	run(5)
	run(1, nil) stick = V3(0, 0, -1) run(2)
	vy = 50 * (look.spring or 1)
	run(1.6, function(one)
		local h = one.char:FindFirstChild("Head")
		local q = one.body.o and one.doll.spec and one.doll.spec.hip.Y * one.doll.k or 0 -- таз в studs: в позе он в долях роста, у маленького тела число было бы больше самого рывка
		if last then local d = q - last if v and math.abs(d - v) * hz > top then top = math.abs(d - v) * hz when = string.format("на %.2f с, прыжок %.2f, приземлён %.2f", clock, one.leap, one.landed) end v = d end clock += 1 / hz
		last = q
		local _ = h
	end)
	check(string.format("%d кадров в секунду: едет, прыгает, скорость таза меняется за кадр не больше чем на %d", hz, most), Mount.all[me] and Mount.all[me].phase == "ride" and top < most, string.format("%.1f %s", top, when))
	me.attrs.Mount = nil stick = Vector3.zero clean("  слез")
end
HZ = 30
-- 7. Кисть хвоста не закрывает седока: взгляд игрока из-за спины, как в игре. Прыжок с оборотом не в счёт, там зверь повернулся весь.
task.wait()
if look.brush then
	born() sit()
	local Kit = require(Client.mounts.Kit)
	local name, mid, thick = table.unpack(look.brush)
	local eye = select(2, r.CFrame:ToEulerAnglesYXZ())
	local hid, seen, when = {}, 0, {}
	local function look3(what)
		return function(one)
			local b = one.body
			local _, yaw = r.CFrame:ToEulerAnglesYXZ()
			eye += math.clamp((yaw - eye + math.pi) % (2 * math.pi) - math.pi, -2.2 / HZ, 2.2 / HZ)
			cam.CFrame = CF(r.Position + V3(0, 1.5, 0) + hum.CameraOffset) * CFrame.Angles(0, eye, 0) * CFrame.Angles(-0.3, 0, 0) * CF(0, 0, look.zoom + 2.5)
			Mount.eye(1 / HZ)
			if one.trick and (b.own.soar or 0) > 0.15 then return end
			local from = cam.CFrame.Position
			local ball = (one.at * (Kit.bone(b, name) * CF((mid - b.homes[name] / b.s) * b.s))).Position
			local seat = one.at * Kit.seat(b)
			seen += 1
			for _, up in { 0.9, 1.7, 2.6 } do -- пояс, грудь, голова
				local to = seat * V3(0, up * one.doll.k, 0) - from
				local along = (ball - from):Dot(to.Unit)
				if along > 0 and along < to.Magnitude and (ball - from - to.Unit * along).Magnitude < thick * b.s then
					hid[what] = (hid[what] or 0) + 1 when[what] = when[what] or string.format("%.2f", one.trick or -1) break
				end
			end
		end
	end
	local worst2 = 0
	local function part(what, sec) run(sec, look3(what)) worst2 = math.max(worst2, (hid[what] or 0) / (sec * HZ)) end
	part("стоит", 5) stick = V3(0, 0, -0.35) part("шаг", 3) stick = V3(0, 0, -1) part("бег", 4)
	stick = V3(1, 0, -0.4).Unit part("вправо", 1.5) stick = V3(-1, 0, 0.4).Unit part("влево", 1.5) stick = Vector3.zero part("встал", 2)
	run(12, look3("трюк")) worst2 = math.max(worst2, (hid["трюк"] or 0) / (12 * HZ))
	local said = {} for k, v in hid do table.insert(said, k .. " " .. v .. " с " .. when[k]) end
	check("кисть хвоста не закрывает седока", worst2 < 0.03 and seen > 300, string.format("кадров %d; %s", seen, table.concat(said, ", ")))
	me.attrs.Mount = nil stick = Vector3.zero clean("  слез")
end
-- Живые ноги: каждый сустав каждого кадра при 60 к/с во всех состояниях. Пятка не выше таза, нога толкает позади таза и достаёт до своей стопы, сустав за кадр не больше 25 градусов, бедро не лезет в тело.
task.wait()
do
	HZ = 60 born()
	local mark, bad, seen = "", {}, {}
	local old, modes, backs, far, back, pole = {}, {}, {}, {}, {}, false
	local function note(what, v, limit, over)
		if mark == "" then return end
		local key = mark .. ": " .. what
		if seen[key] == nil or (if over then v > seen[key] else v < seen[key]) then seen[key] = v end
		if (if over then v > limit else v < limit) then bad[key] = (bad[key] or 0) + 1 end
	end
	local function legs(one)
		local b = one.body
		if one.phase == "come" and not b.base then return end
		local nodes = b.rig.nodes
		if b.rig:node("Body").Y < 1 then old, modes, far = {}, {}, {} return end -- весь под снегом: не видно
		if b.own.open then old, modes, far = {}, {}, {} return end -- рассыпался на куски: сустав и стопу считать не от чего
		for _, l in b.legs do
			local n1, n2, n3 = nodes[l.b[1]], nodes[l.b[2]], l.b[3] and nodes[l.b[3]]
			local hip, knee = n1.world.Position, n2.world.Position
			local foot = (n2.world * l.v2)
			pole = n3 == nil
			if one.at.UpVector.Y > 0.9 and not l.front then note("пятка ниже таза, доля ноги", (hip.Y - foot.Y) / l.full, 0.02, false) end
			if l.mode == "on" and (foot - l.ankle).Magnitude > 0.12 * b.s then far[l.name] = (far[l.name] or 0) + 1 else far[l.name] = 0 end
			if b.base and b.near and one.at.UpVector.Y > 0.9 and not (b.o and b.o.dug) then -- подошва не под снегом; dug: зверь сам вылетает из снега
				local m = (n3 or n2).world * (if l.palm then l.palm:Inverse() else CFrame.identity) -- palm: кисть руки уложена на снег
				local low = math.min((m * (if n3 then V3(0, -l.a.Y, -l.tip) else l.v2 - V3(0, l.a.Y, 0))).Y, (m * (if n3 then V3(0, -l.a.Y, l.heel) else l.v2 - V3(0, l.a.Y, 0))).Y)
				note("подошва под снегом, studs", one.at.Y - b.info.up - low, 0.4 * b.s, true)
				if mark ~= "" and one.at.Y - b.info.up - low > 0.4 * b.s then seen["@" .. mark .. " " .. l.name] = string.format("%s u%.2f q%.2f roll%.2f way%s t%.2f st %s", l.mode, l.u, l.q, l.roll, tostring(l.way ~= nil), one.t, b.state) end
			end
			if far[l.name] > 2 then note("не дотянулась, studs", (foot - l.ankle).Magnitude, 0, true) end
			local was = old[l.name]
			for k, n in { n1, n2, n3 or nil } do
				local r = n.rot.Rotation
				if was and was[k] then
					local _, a = (was[k]:Inverse() * r):ToAxisAngle()
					note("сустав за кадр, градусы", math.deg(math.abs(a)), 25, true)
					if math.deg(math.abs(a)) > (seen["#" .. mark] or 25) then seen["#" .. mark] = math.deg(math.abs(a)) seen["@" .. mark] = string.format("%s%d %s u%.2f q%.2f ph%.2f t%.2f", l.name, k, l.mode, l.u, l.q, b.phase, one.t) end
				end
				was = was or {} was[k] = r
			end
			old[l.name] = was
			-- бедро в осях корпуса: колено не выше 20 градусов над горизонталью, если в покое было ниже
			local up = (if look.upright then one.at else one.at * b.body).Rotation:Inverse() * (knee - hip) -- на двух ногах корпус сам наклонён, поэтому от земли
			local calm = l.v1
			local high, free = math.deg(math.asin(math.clamp(math.min(up.Y, (knee - hip).Y) / up.Magnitude, -1, 1))), math.deg(math.asin(math.clamp(calm.Y / calm.Magnitude, -1, 1)))
			if not l.ball then note("бедро над горизонталью, градусы", high, math.max(if look.upright then 25 else 20, free + 20) + (if hip.Y - one.at.Y < 0.75 * l.h.Y or b.info.speed < 1 and not look.upright then 30 else 0), true) end -- лёг: колено у рёбер
			if modes[l.name] == "on" and l.mode ~= "on" and not l.front and b.info.speed > 0.85 * look.run and (mark == "бег" or mark == "прыжок с бега") then
				table.insert(backs, { mark, (CFrame.lookAlong(Vector3.zero, one.at.LookVector):Inverse() * (back[l.name] - hip)).Z / (l.full + l.tip) })
			end
			if l.mode == "on" then back[l.name] = l.p + CFrame.Angles(0, l.yaw, 0) * V3(0, 0, -l.tip) end
			modes[l.name] = l.mode
		end
	end
	local function part(name, sec) mark = name run(sec, legs) end
	on() part("посадка", look.board.long + 3.4)
	part("стоит", 3) stick = V3(0, 0, -0.18) part("шаг", 3) stick = V3(0, 0, -0.45) part("рысь", 3) stick = V3(0, 0, -1) part("бег", 3)
	stick = V3(1, 0, 0) part("поворот", 0.7) stick = V3(0, 0, 1) part("поворот", 0.7) stick = Vector3.zero part("встал", 1)
	vy = 50 * (look.spring or 1) part("прыжок", 1.6)
	stick = V3(0, 0, -1) part("", 1.5) vy = 50 * (look.spring or 1) part("прыжок с бега", 1.6) stick = Vector3.zero part("", 1)
	local one = Mount.all[me]
	if one then one.tired = 20 end
	mark = "" for _ = 1, 9 * HZ do step(legs) if one and one.trick then break end end
	part("трюк", 6)
	me.attrs.Mount = nil part("сход", 1.3)
	for k, v in seen do if string.sub(k, 1, 1) ~= "#" and string.sub(k, 1, 1) ~= "@" and bad[k] then table.insert(log, string.format("     %s %.2f, кадров %d", k, v, bad[k])) end end
	for k, v in seen do if string.sub(k, 1, 1) == "@" then table.insert(log, "     " .. k .. " " .. v) end end
	check("ноги живые во всех состояниях", next(bad) == nil)
	local least, count2 = 9, 0
	local each = {}
	local early = 0 -- первые два отрыва бега ещё разгонные, короче
	for _, q in backs do if q[1] == "бег" and early < 2 then early += 1 elseif q[1] == "бег" then least = math.min(least, q[2]) count2 += 1 table.insert(each, string.format("%.2f", q[2])) end end
	local need = if not look.legs.LegFL then 0.5 elseif pole then 0.28 else 0.4 -- нога-столб шагает коротко, как у слона
	need *= 0.95 * math.min(1, look.k) ^ 0.5 -- мелкий бежит медленнее (Mount.lookOf), шаг короче
	check("на отрыве стопа позади таза", look.legs.LegBL == nil or look.upright or count2 > 0 and least >= need, string.format("%.2f длины ноги, отрывов %d: %s", least, count2, table.concat(each, " ")))
	stick = Vector3.zero clean("  слез")
	HZ = 30
end
-- 8. На крыльях: высота и спуск ограничены, выше дома не взлететь, через низкое можно.
task.wait()
if look.glide then
	for _, hz in { 10, 30, 60 } do
		HZ = hz born() sit() stick = V3(0, 0, -1) run(1)
		vy = 50 * (look.spring or 1)
		local top, quick, long, leap, back = 0, 0, 0, 0, 0
		for i = 1, 5 * hz do
			if i % 3 == 0 then Mount.jump() end -- жмёт прыжок без остановки
			step(function(one) if one.air > 0 then long += 1 / hz back = math.max(back, leap - one.leap) leap = one.leap end end)
			top, quick = math.max(top, hop), math.max(quick, -vy)
			if hop == 0 and i > 3 then break end
		end
		check(string.format("%d кадров: полёт не выше %d, спуск не быстрее 14, доля полёта назад не идёт", hz, look.glide.over), top < look.glide.over + 0.6 and top > 9 and quick <= 14 and long > 1 and long < 3 and back <= 0, string.format("высота %.1f, спуск %.1f, %.1f с", top, quick, long))
		me.attrs.Mount = nil clean("  слез после полёта")
	end
	HZ = 30
	local over, near = 0, 99
	for from = 8, 44, 4 do -- с любого расстояния до стены высотой с низкий дом
		for _, side in { 0, 0.5 } do
			born() sit() wall(V3(160, 8, 60), CF(0, 4, -90)) stick = CFrame.Angles(0, side, 0) * V3(0, 0, -1)
			local up = false
			run(5, function(one)
				local gap = 60 - (AT.Z - one.root.Position.Z)
				if not up and gap < from + look.nose * one.body.s then up = true vy = 50 * look.spring end
				if up and one.air > 0.3 then Mount.jump() end
				near = math.min(near, gap) if gap < 1 then over += 1 end
			end)
			walls:ClearAllChildren()
		end
	end
	check("на крышу в 8 studs не залетает ни с какого разбега", over == 0, string.format("ближе всего %.1f", near))
	born() sit() wall(V3(160, 3.4, 2), CF(0, 1.7, -60)) stick = V3(0, 0, -1)
	local up, far = false, 0
	run(3.4, function(one) far = AT.Z - one.root.Position.Z if not up and far > 60 - 17 - look.nose * one.body.s then up = true vy = 50 * look.spring end end)
	check("через забор в 3,4 перелетает", far > 64, string.format("%.1f", far))
	walls:ClearAllChildren() me.attrs.Mount = nil clean("  слез за забором")
	-- Трюк: сняли посреди него, всё, что он выпустил, убрано. У дракона это пламя: лужа и уголь.
	born() sit() run(9.6) local lit = Mount.all[me] and Mount.all[me].body.own.burn ~= nil me.attrs.Mount = nil
	if KIND == "inferno_dragon" then check("огонь пошёл", lit) end
	clean("  слез посреди трюка")
	born() sit() run(9.6) me.attrs.Mount = nil me.Character:Destroy() me.Character = nil step() step()
	born() clean("  погиб посреди трюка")
end
-- 8. Змея: виток и колесо переходят друг в друга, ног нет.
task.wait()
if KIND == "hoop_cobra" then
	local function low(one) local y = 99 for _, node in one.body.rig.nodes do if node.world and not string.find(node.name, "^[HV][oe][oi][dl]") then y = math.min(y, node.world.Y) end end return y - ICE end
	local function man(one) return one.root.Position.Y - high + one.doll.spec.hip.Y * one.doll.k end
	for _, hz in { 10, 30, 60 } do -- трогается и встаёт без передышки
		HZ = hz born() sit()
		local v, last, top, deep, turns, goal = nil, nil, 0, 9, 0, 0
		for i = 1, 6 * hz do
			stick = if (i / hz) % 0.9 < 0.5 then CFrame.Angles(0, i / hz, 0) * V3(0, 0, -1) else Vector3.zero
			step(function(one)
				local q = man(one) if last then local d = q - last if v then top = math.max(top, math.abs(d - v) * hz) end v = d end last = q
				deep = math.min(deep, low(one))
				if one.body.snake.goal ~= goal then turns += 1 goal = one.body.snake.goal end
			end)
		end
		check(string.format("%d кадров: трогается и встаёт каждые 0,45 с, таз без рывка, кости не под снегом", hz), top < 15 and deep > -0.2 and turns >= 1, string.format("рывок %.1f, ниже всего %.2f, переходов %d", top, deep, turns))
		me.attrs.Mount = nil clean("  слез")
	end
	HZ = 30
	-- Прыжок и продажа посреди перехода, в обе стороны. 14: верх колеса кобры 10 уровня (рост 11,7), у взрослой колесо выше на столько же, на сколько больше она сама.
	for _, w in { 0.15, 0.5, 0.85 } do for _, out in { false, true } do
		for _, act in { "прыгнул", "продан" } do
			born() sit() stick = V3(0, 0, -1)
			if out then run(1.5) stick = Vector3.zero end
			local got, i = nil, 0
			while i < 90 and not got do i += 1 step(function(one) local x = one.body.own.w if (out and x < 1 and x <= 1 - w) or (not out and x >= w) then got = x end end) end
			local name = string.format("%s, пока %s (%.2f)", act, if out then "раскрывается" else "сворачивается", got or -1)
			if act == "прыгнул" then
				vy = 50 * (look.spring or 1)
				local under, over = 9, 0
				run(2, function(one) under = math.min(under, man(one) - ICE) over = math.max(over, man(one) - ICE - hop) end)
				local one = Mount.all[me]
				check(name, got ~= nil and one and one.phase == "ride" and one.body.own.w == (if out then 0 else 1) and under > 3 and over < 14 * math.max(1, look.height / 11.7), string.format("таз над снегом от %.1f, над змеёй до %.1f", under, over))
				me.attrs.Mount = nil stick = Vector3.zero run(8)
			else me.attrs.Mount = nil stick = Vector3.zero clean(name) end
		end
	end end
	do -- две кобры: одна катится, другая стоит, тела не путаются
		born()
		local him = body()
		local friend = person("Друг", { Plot = 5 }, him) friend.UserId, friend.Parent = 78, true
		table.insert(env.players, friend)
		him.HumanoidRootPart.CFrame = CF(AT + V3(14, ICE + high, 0))
		friend.attrs.Mount = Marks.write(KIND .. ":gold:40", now) on() run(7)
		stick = V3(0, 0, -1) run(1.2)
		local a, b = Mount.all[me], Mount.all[friend]
		check("две кобры: своя колесом, чужая витком", a and b and a.body.own.w == 1 and b.body.own.w == 0, a and b and string.format("%.2f и %.2f", a.body.own.w, b.body.own.w))
		table.remove(env.players) friend.Parent = nil friend.attrs.Mount = nil him:Destroy()
		run(0.5) if Mount.all[friend] then Mount.all[friend].body.rig:destroy() Mount.all[friend] = nil end
		me.attrs.Mount = nil stick = Vector3.zero clean("  слез")
	end
	do -- слезает на ходу, прямо с колеса: оно ждёт под ним, пока он не оттолкнётся
		born() sit() stick = V3(0, 0, -1) run(1.5)
		local function high_(one) return one.root.Position.Y - high + one.doll.spec.hip.Y * one.doll.k end
		local from, low, wheel = high_(Mount.all[me]), 99, 1
		stick = Vector3.zero me.attrs.Mount = nil
		run(0.38, function(one) low, wheel = math.min(low, high_(one)), math.min(wheel, one.body.own.w) end)
		check("слезает с колеса: не проваливается сквозь него", from - low < 1.4 and wheel == 1, string.format("ниже на %.2f, колесо %.2f", from - low, wheel))
		clean("  слез с колеса")
	end
	do -- дудка: поехал посреди трюка, дудки нет; погиб посреди трюка, деталей нет
		born() sit() run(3) local n = 0
		while n < 300 and not (Mount.all[me].trick and next(Mount.all[me].props)) do n += 1 step() end
		run(0.6) local had = next(Mount.all[me].props) ~= nil
		stick = V3(0, 0, -1) run(1)
		local one = Mount.all[me]
		check("поехал посреди трюка: дудка убрана, едет колесом", had and next(one.props) == nil and one.body.own.w == 1, string.format("была %s", tostring(had)))
		stick = Vector3.zero run(1) n = 0
		while n < 600 and not (Mount.all[me].trick and next(Mount.all[me].props)) do n += 1 step() end
		run(1) me.attrs.Mount = nil me.Character:Destroy() me.Character = nil step() step() born() clean("  погиб с дудкой")
	end
	do -- медленно: чуть толкают ручку, не мигает между видами
		born() sit() local turns, goal = 0, 0
		for i = 1, 4 * HZ do stick = V3(0, 0, -0.12 - 0.04 * math.sin(i * 0.9)) step(function(one) if one.body.snake.goal ~= goal then turns += 1 goal = one.body.snake.goal end end) end
		check("ползёт еле-еле: не мигает между витком и колесом", turns <= 1, turns .. " переходов")
		me.attrs.Mount = nil clean("  слез")
	end
	do -- колесо в крутом повороте не проваливается и подошвы над снегом
		born() sit() local deep = 9
		stick = V3(0, 0, -1) run(1.2)
		for i = 1, 3 * HZ do stick = CFrame.Angles(0, i / HZ * 2.6, 0) * V3(0, 0, -1) step(function(one) deep = math.min(deep, low(one)) end) end
		check("крутой поворот: колесо не в снегу", deep > -0.2, string.format("%.2f", deep))
		me.attrs.Mount = nil clean("  слез")
	end
end
-- 9. Сколько ждать управления: от нажатия до хода не дольше 3,5 с, от схода 1,25 с. Ручку держат с самого начала, хвост сцены обрывается без щелчка позы.
task.wait()
do
	local last = {}
	local function snap() -- наибольший поворот сустава за кадр и сдвиг тела против земли
		local most, name = 0, ""
		for _, m in me.Character:GetDescendants() do
			if m:IsA("Motor6D") then
				local was = last[m]
				if was then local _, a = (was:Inverse() * m.Transform):ToAxisAngle() if math.abs(a) > most then most, name = math.abs(a), m.Name end end
				last[m] = m.Transform
			end
		end
		return most, name
	end
	for _, hold in { false, true } do
		born() on() if hold then stick = V3(0.3, 0, -1).Unit end
		local t, sat, most, where = 0, nil, 0, ""
		table.clear(last)
		for _ = 1, 6 * HZ do
			step() t += 1 / HZ
			local one = Mount.all[me]
			local a, n = snap()
			if sat and t < sat + 0.5 and a > most then most, where = a, n end
			if one and one.phase == "ride" and not sat then sat = t end
		end
		check(string.format("от нажатия до управления, ручка %s", if hold then "зажата" else "отпущена"), sat ~= nil and sat <= (if hold then 3.5 else 4), string.format("%.2f с", sat or -1))
		check("  поза на обрыве без щелчка", most < 1.3, string.format("%.2f рад за кадр, %s", most, where))
		stick = Vector3.zero run(1.5)
		me.attrs.Mount = nil
		if hold then stick = V3(0.3, 0, -1).Unit end
		t = 0 local off
		most, where = 0, "" table.clear(last) snap()
		-- Зверя после схода ведёт уже не Mount, а depart: на стыке кости не прыгают.
		local beast, spot, pace, hitch, bone = Mount.all[me].body, {}, {}, 0, ""
		for _ = 1, 3 * HZ do
			step() t += 1 / HZ
			for _, n in beast.rig.nodes do
				local p = n.world.Position
				local v = if spot[n] then p - spot[n] else nil
				if off and t < off + 0.06 and v and pace[n] and (v - pace[n]).Magnitude > hitch then hitch, bone = (v - pace[n]).Magnitude, n.name end
				spot[n], pace[n] = p, v
			end
			local a, n = snap()
			if off and t < off + 0.4 and a > most then most, where = a, n end
			if not Mount.all[me] and not off then off = t end
		end
		check(string.format("от схода до управления, ручка %s", if hold then "зажата" else "отпущена"), off ~= nil and off <= 1.3, string.format("%.2f с", off or -1))
		check("  поза на обрыве без щелчка", most < 1.3, string.format("%.2f рад за кадр, %s", most, where))
		check("  зверь на прощании без скачка", hitch < 0.35 * math.max(1, look.height / 10), string.format("%.2f stud за кадр, %s", hitch, bone))
		clean("  и всё убрано")
	end
end
-- 10. Сход переходит в прощание: морда смотрела на игрока и на следующем кадре не смотрит в другую сторону. Угол каждой кости в мире за кадр, от начала схода до секунды после него.
do
	local was = HZ
	HZ = 60
	born() sit()
	local one = Mount.all[me]
	local rig = one.body.rig
	me.attrs.Mount = nil
	local last, head, all2 = {}, { 0, 0, "" }, { 0, 0, "" }
	local off, n, twist = nil, 0, 999
	while n < 140 do
		step() n += 1
		if not Mount.all[me] and not off then off = n end
		if not off and one.doll.spec then -- куда нарисован седок и куда смотрит его корень: в конце схода это одно и то же, иначе он перевернётся за несколько кадров
			local _, a = (one.goal.Rotation * CFrame.Angles(0, one.doll.spec.lean.Y * (if one.side < 0 then 1 else -1), 0)):ToObjectSpace(one.root.CFrame.Rotation):ToEulerAnglesYXZ()
			twist = math.deg(math.abs(a))
		end
		if off and n > off + 50 then break end
		for _, node in rig.nodes do
			local w = node.world
			if w then
				local old = last[node.name]
				if old then
					local _, a = (old:Inverse() * w.Rotation):ToAxisAngle()
					a = math.deg(math.abs(a))
					local to = if string.find(node.name, "^Head") or string.find(node.name, "^Neck") or string.find(node.name, "^Jaw") then head else all2
					if a > to[1] then to[1], to[2], to[3] = a, n, node.name end
				end
				last[node.name] = w.Rotation
			end
		end
	end
	local function say(q) return string.format("%.0f° за кадр, %s, кадр %d от начала схода (прощание с кадра %s)", q[1], q[3], q[2], tostring(off)) end
	check("сход и прощание: голова без щелчка", head[1] <= 14, say(head))
	check("сход и прощание: остальные кости без щелчка", all2[1] <= 32, say(all2))
	check("сошёл лицом туда, куда смотрит корень: не перевернётся рывком", twist <= 20, string.format("%.0f°", twist))
	clean("  простился и ушёл")
	HZ = was
end
-- 11. Зверь стоял между камерой и игроком: просвечивает, игрок виден, потом возвращается целиком. Обрывы на полупрозрачном: запрет, смерть, своя отмена.
do
	local was, eye = HZ, 0
	HZ = 60
	local rig
	local function pale() -- самая прозрачная деталь зверя
		local k = 0
		if rig and rig.model.Parent then for _, o in rig.model:GetDescendants() do if o:IsA("BasePart") or o:IsA("ParticleEmitter") or o:IsA("Trail") then k = math.max(k, (o :: any).LocalTransparencyModifier) end end end
		return k
	end
	local function look3()
		step()
		if not r.Parent then return end
		local lens = Mount.lens()
		cam.CFrame = CF(r.Position + V3(0, 1.5, 0)) * CFrame.Angles(0, eye, 0) * CFrame.Angles(-0.3, 0, 0) * CF(0, 0, if lens then lens.dist else 12.5)
		Mount.eye(1 / HZ)
		local one = Mount.all[me]
		if one then rig = one.body.rig end
	end
	local source = Mount.source
	Mount.source = function() return CF(r.Position - V3(0, high, 0)) * CFrame.Angles(0, eye, 0) * CF(0.5, 0, 7) * CFrame.Angles(0, 0.4, 0) end
	local function start() born() stick = Vector3.zero rig = nil eye = select(2, r.CFrame:ToEulerAnglesYXZ()) on() end
	start()
	local clear, after, hid = nil, 0, nil
	for n = 1, math.ceil((look.board.long + 4) * HZ) do
		look3()
		if Mount.veil.hold > 0 and not hid then hid = n end
		if rig and not clear and pale() > 0.6 then clear = n end
		local one = Mount.all[me]
		if one and one.phase == "ride" and one.t > 0.4 then after = math.max(after, pale()) end
	end
	check("зверь перед камерой просвечивает", hid == nil or clear ~= nil and clear - hid <= 12, if hid then string.format("через %.2f с после того, как закрыл", if clear then (clear - hid) / HZ else -1) else "низкий, игрока не закрывает")
	check("  в седле снова целый", after == 0 and pale() == 0, string.format("%.2f", after))
	me.attrs.Mount = nil
	for _ = 1, 5 * HZ do look3() end
	check("  после схода целый", pale() == 0 and Mount.veil.now == 0, string.format("%.2f", pale()))
	for _, how in { "запрет", "смерть", "отмена" } do
		start()
		-- Обрывается там, где зверь просветлел в этом заходе: сторону и миг он каждый раз выбирает сам, а может и не закрыть.
		local most, held, when = 0, nil, 0
		for n = 1, math.ceil((look.board.long + 4) * HZ) do
			look3()
			most, when = math.max(most, pale()), n
			if Mount.veil.hold > 0 and not held then held = n end
			if most > 0.2 or held and n > held + 12 then break end
		end
		if how == "запрет" then me.attrs.Mount = nil elseif how == "смерть" then hum.Health = 0 me.attrs.Mount = nil else Mount.quit() end
		for _ = 1, 4 * HZ do look3() end
		check("  обрыв на просвечивании: " .. how, (most > 0.2 or not held) and pale() == 0 and Mount.veil.now == 0, string.format("было %.2f, стало %.2f, закрыл на кадре %s (в первом заходе %s), обрыв на %d", most, pale(), tostring(held), tostring(hid), when))
		clean("    и всё убрано")
	end
	Mount.source = source
	HZ = was
end
check("ни одного сломанного числа", worst.bad == 0, worst.bad)
print(table.concat(log, "\n") .. "\nошибок " .. fails .. " из " .. #log)
return "x"
