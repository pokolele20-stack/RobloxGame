-- Ледяное озеро, настоящий код Lake внутри лагеря: SCENE=lake strip.sh solo_film. Вид: film (камера игры за спиной), side, top, near, wide.
-- hold2..4: за руки как по сети: настоящий сервер озера, связь 0,06 с туда и 0,06–0,14 обратно, друг виден на 0,15 с позже и рывками. _mine: руку протянул я, _tall: рост 0.8 и 1.15.
-- solo: въехал через ворота, разгон, вираж, стоп. swallow, leap, spin: ласточка, прыжок, вращение на звезде. fall1..3, ring2..4, fish1..3 (_two: у лунки двое, _quit: спрыгнул, _quit_at90: на девятой секунде), _r6, _small, _hz24, _hz60, _phone.
local arg = "--ARG"
local what, view = string.match(arg, "^(%w+)_(%a+)")
local hz = tonumber(string.match(arg, "hz(%d+)") or "") or 30
local Lake, Rules, Fish, Skate, Walk = mod("Lake"), require(Shared.Lake), mod("LakeFish"), mod("LakeSkate"), mod("Walk")
local V3 = Vector3.new
_G.Near = 150
local every_ = string.find(arg, "_x%d")
env.view = if string.find(arg, "phone") then Vector2.new(844, 390) else Vector2.new(1500, 700)
local now = 1000
Lake.now = function() return now end
State.set(state({ speed = 9e6, best = 40000, runs = 20, hatched = 20, settings = { mill = true } }))
World.init() Hud.init() Windows.init() Camp.build()
World.zone(1)
char:Destroy()
local AT = Rules.AT
-- Тела: шарниры меняются на Motor6D, поза из Transform переносится в C0, физики в облаке нет.
local bodies = {}
local function ready(model)
	local joints = {}
	for _, o in model:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local m = Instance.new("Motor6D")
			m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			m.Parent = o.Parent o:Destroy()
		end
	end
	for _, o in model:GetDescendants() do
		if o:IsA("Motor6D") then joints[o] = o.C0 elseif o:IsA("BasePart") then o.Anchored = o.Name == "HumanoidRootPart" end
	end
	table.insert(bodies, { model = model, joints = joints })
	return model
end
local function human(hexes, r6)
	local look = Instance.new("HumanoidDescription")
	for part, hex in hexes do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if r6 then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	m.HumanoidRootPart.Transparency = 1
	return m
end
if string.find(arg, "_r6") then real:Destroy() real = human({ Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" }, true) end
if string.find(arg, "_small") or string.find(arg, "_tall") then real:ScaleTo(0.8) end
real.Name = "Me" real.Parent = WS me.Character = real
ready(real)
local COATS = { { "E0453A", "3A3F63", "F1C6A0" }, { "7A3FD0", "2B2B4A", "9A6A44" }, { "FFB02E", "2E6E4E", "FFD8A8" } }
local function guest(i, scale)
	local c = COATS[i]
	local m = human({ Head = c[3], LeftArm = c[3], RightArm = c[3], Torso = c[1], LeftLeg = c[2], RightLeg = c[2] }, false)
	m.Name = "Друг" .. i
	if scale then m:ScaleTo(scale) end
	m.Parent = WS
	local p = person("Друг" .. i, { Plot = i + 1 }, m)
	p.UserId = i + 1 p.Parent = true
	table.insert(env.players, p)
	return p, ready(m)
end
me.Parent = true
local function stand(model, x, z, yaw)
	local hum, r = model:FindFirstChildOfClass("Humanoid"), model.HumanoidRootPart
	local high = if model:FindFirstChild("LeftFoot") then hum.HipHeight + r.Size.Y / 2 else 3
	r.CFrame = CFrame.new(AT.X + x, Rules.ICE + high, AT.Z + z) * CFrame.Angles(0, yaw, 0)
	return high
end
-- Едет без физики: положение считает сцена.
local hop, vy = 0, 0
Lake.move = function(one, vx, vz, yaw)
	local p = one.root.Position
	if hop > 0 or vy > 0 then vy -= 196 / hz hop = math.max(0, hop + vy / hz) if hop == 0 then vy = 0 end end
	one.root.CFrame = CFrame.new(p.X + vx / hz, Rules.ICE + one.doll.d.stand + hop, p.Z + vz / hz) * CFrame.Angles(0, yaw, 0)
end
local stick = Vector3.zero
Lake.input = function() return stick end
-- Сервер в двух словах: чем занят, решает сцена.
local fallKind = tonumber(string.match(what, "fall(%d)") or "") or 2
Net.Send = function(name, kind)
	if name == "Lake.Trick" then me.attrs.Lake = if kind == "fall" then `fall:{now}:{fallKind}:0` else `spin:{now}` elseif name == "Lake.Leave" then me.attrs.Lake = nil end
end
local cam = WS.CurrentCamera
local eye, see = nil, nil
local VIEW = { side = { V3(-3, 5, 15), V3(0, 2.4, 0), 40 }, near = { V3(-8.5, 4, 7), V3(0, 2.4, 0), 40 }, top = { V3(2, 15, 11), V3(-1, 0, 0), 48 }, front = { V3(2, 5, -14), V3(0, 2.4, 0), 46 }, wide = { V3(30, 20, 34), V3(0, 1, 0), 60 }, back = { V3(1.5, 4.2, 10), V3(0, 2.2, 0), 40 }, left = { V3(-11, 4.6, -4), V3(0, 2.4, 0), 46 } }
local fixed = nil -- точка озера, на которую смотрит камера сцены
local function lens(dt)
	if cam.CameraType == Enum.CameraType.Scriptable and view == "film" then return end
	local r = real.HumanoidRootPart
	if view == "film" then
		local at = r.CFrame * CFrame.new(real.Humanoid.CameraOffset) + V3(0, 1.5, 0)
		local _, yaw = r.CFrame:ToEulerAnglesYXZ()
		eye = eye or yaw
		eye += math.clamp((yaw - eye + math.pi) % (2 * math.pi) - math.pi, -2.2 * dt, 2.2 * dt)
		cam.CFrame = CFrame.new(at.Position) * CFrame.Angles(0, eye, 0) * CFrame.Angles(-0.32, 0, 0) * CFrame.new(0, 0, 12.5)
		return
	end
	if view == "tail" then -- вплотную за спиной, чуть сбоку: видно, как стоят ноги
		local _, yaw = r.CFrame:ToEulerAnglesYXZ()
		eye = eye or yaw
		eye += math.clamp((yaw - eye + math.pi) % (2 * math.pi) - math.pi, -4 * dt, 4 * dt)
		local mid = V3(r.Position.X, Rules.ICE + 2.3, r.Position.Z)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame, cam.FieldOfView = CFrame.new(mid) * CFrame.Angles(0, eye + 0.3, 0) * CFrame.Angles(-0.2, 0, 0) * CFrame.new(0, 0, 9), 45
		return
	end
	local v = VIEW[view]
	local p = if fixed then AT + fixed else (if Lake.all[me] then Lake.all[me].shown.Position else r.Position)
	p = V3(p.X, Rules.ICE, p.Z)
	see = if see then see:Lerp(p, 1 - math.exp(-dt * 12)) else p
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(see + v[1], see + v[2]), v[3]
end
local tracks, tn = {}, 0
local marksOn = not string.find(arg, "_bare")
local wasAt = {}
local function step(dt)
	now += dt tapeClock += dt
	Lake.drive(dt)
	lens(dt)
	World.update(dt) Camp.update(dt, true) Lake.update(dt) FxRec.update(dt) Rig.flush()
	Lake.pose(dt)
	for _, b in bodies do for m, c0 in b.joints do m.C0 = c0 * m.Transform end end
	-- Следы лезвий в игре рисует Trail, запись его не видит: те же полоски деталями.
	for _, one in Lake.all do
		for i, t in one.trails do
			local key = one.player.Name .. i
			local at = t.Enabled and (t.Attachment0.WorldPosition + t.Attachment1.WorldPosition) / 2 or nil
			local was = wasAt[key]
			if at and was and (at - was).Magnitude > 0.25 and (at - was).Magnitude < 4 then
				local p = Instance.new("Part") p.Anchored = true p.Color = Color3.new(1, 1, 1) p.Transparency = 0.35 p.Size = V3(0.13, 0.02, (at - was).Magnitude + 0.02)
				p.CFrame = CFrame.lookAt((V3(at.X, Rules.ICE + 0.03, at.Z) + V3(was.X, Rules.ICE + 0.03, was.Z)) / 2, V3(at.X, Rules.ICE + 0.03, at.Z)) p.Parent = WS
				tn += 1 if tracks[tn % 260] then tracks[tn % 260]:Destroy() end tracks[tn % 260] = p
				wasAt[key] = at
			elseif not at or not was then wasAt[key] = at end
		end
	end
	lens(0)
end
stand(real, 74, 0, math.pi / 2)
lens(0)
for _ = 1, 100 do step(1 / 30) end
if not Lake.ready then error("озеро не построилось") end
do -- дальнего в кадре не видно
	for _, p in Rig.root:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored and ((p.Position - AT) * V3(1, 0, 1)).Magnitude - math.max(p.Size.X, p.Size.Z) / 2 > (if view == "film" then 190 else 75) and p.Size.X < 300 and not p:FindFirstAncestor("Lake") and not string.find(p.Parent.Name, "lake_") then p.Transparency = 1 end
	end
end
if view == "film" then _G.Near = if every_ then 220 else 420 end
local pack = {}
_G.Mark = function(f)
	f.p = { t = now, men = {} }
	for _, b in bodies do
		local parts = {}
		for _, o in b.model:GetChildren() do if o:IsA("BasePart") then local w = { o.CFrame:GetComponents() } for i = 1, 12 do w[i] = math.floor(w[i] * 1e4 + 0.5) / 1e4 end parts[o.Name] = { w, { o.Size.X, o.Size.Y, o.Size.Z } } end end
		table.insert(f.p.men, parts)
	end
	for _, one in Lake.all do if one.player == me then f.p.at = { one.shown:GetComponents() } f.p.kind = one.doll.name end end
	f.p.extra = pack
	for _, m in Rig.root:GetDescendants() do
		if m:IsA("BasePart") and (string.find(m.Name, "Pout") or string.find(m.Name, "Jaw")) and m.Position.Y > -20 then f.p.lips = f.p.lips or {} f.p.lips[string.sub(m.Name, 1, 3)] = { { m.CFrame:GetComponents() }, { m.Size.X, m.Size.Y, m.Size.Z } } end
	end
end
local STEP = 1 / hz
local every, tick_ = tonumber(string.match(arg, "_x(%d)") or "") or 1, 0 -- _x3: пишется каждый третий кадр
local function run(sec) for _ = 1, math.floor(sec * hz + 0.5) do step(STEP) tick_ += 1 if tick_ % every == 0 then snap() end end end
local function warm(sec) for _ = 1, math.floor(sec * hz + 0.5) do step(STEP) end end
local function dir(a) return V3(math.cos(a), 0, math.sin(a)) end -- куда просит стик: угол от +x к +z
if what == "solo" then
	stand(real, 62, 0, math.pi / 2)
	stick = V3(-1, 0, 0)
	real.HumanoidRootPart.CFrame -= V3(8, 0, 0)
	run(2.1) stick = dir(math.pi + 1.4) run(0.9) stick = dir(math.pi * 0.35) run(0.9)
elseif what == "enter" then
	stand(real, 58, 0, math.pi / 2) real.HumanoidRootPart.CFrame -= V3(4, 0, 0)
	stick = V3(-1, 0, 0) run(2.4) stick = dir(math.pi + 1.3) run(1) stick = dir(math.pi * 0.6) run(0.9)
elseif what == "stop" then
	stand(real, 40, 10, math.pi / 2) stick = V3(-1, 0, 0) warm(1.8) run(0.3) stick = V3(1, 0, 0) run(1.9)
elseif what == "carve" then
	stand(real, 30, 0, 0) for i = 1, 60 do stick = dir(-math.pi / 2 - i * 0.03) warm(1 / 30) end for i = 1, 20 do stick = dir(-math.pi / 2 - 1.8 - i * 0.16) run(0.1) end
elseif what == "swallow" then
	stand(real, 46, 12, math.pi / 2) stick = V3(-1, 0, 0) warm(1.7) stick = V3() run(2.6)
elseif what == "leap" then
	stand(real, 44, 8, math.pi / 2) stick = V3(-1, 0, 0) warm(1.5) run(0.2) vy = 53 hop = 0.01 run(1.5)
elseif what == "idle" then
	stand(real, 12, 8, 0.4) warm(0.6) run(2)
elseif what == "spin" then
	stand(real, 3, 2, 0.4) warm(0.1) run(4.2)
elseif string.sub(what, 1, 4) == "fall" then
	local k = fallKind
	stand(real, 40, 4, math.pi / 2) stick = V3(-1, 0, 0) warm(1.2) run(0.2) stick = V3()
	local one = Lake.all[me]
	Lake.fall(if k == 1 then 1 else 2)
	run(Rules.FALL[k] + 0.5)
elseif string.sub(what, 1, 4) == "ring" then
	local n = tonumber(string.sub(what, 5)) or 2
	local list = { me }
	for i = 2, n do local p, m = guest(i - 1, ({ 0.86, 1.1, 0.95 })[i - 1]) stand(m, -4 + i * 5, 14 + i * 2, if i == 2 then 2.4 else 0.6) table.insert(list, p) end
	stand(real, -2, 12, -1.9)
	fixed = V3(2, 0, 14)
	warm(1.2) env.players[2].attrs.Lake = `hand:{now}` run(1.1)
	local r = { id = 1, n = n, x = 2, z = 14, phi = 3.4, w = Rules.CALM, at = now }
	local function tell() for i, p in list do p.attrs.Lake = Rules.write(r, i) end end
	local function push(w) r.phi, r.w = Rules.spin(r, now) r.w = math.min(Rules.FAST, r.w + w) r.at = now tell() end
	tell() run(1.6)
	for _ = 1, 5 do push(1.7) run(0.45) end
	run(1)
	for i, p in list do local _, v = Rules.fling(r, i, now) p.attrs.Lake = string.format("fling:%.3f:%.2f:%.2f", now, v.X, v.Z) end
	-- чужих в игре ведёт сеть
	local go = {} for i, p in list do if p ~= me then local a, v = Rules.fling(r, i, now) go[p] = { a, v } end end
	for _ = 1, math.floor(1.5 * hz) do for p, q in go do local rt = p.Character.HumanoidRootPart q[1] += q[2] / hz rt.CFrame = CFrame.new(AT.X + q[1].X, rt.Position.Y, AT.Z + q[1].Z) * rt.CFrame.Rotation end step(STEP) snap() end
elseif string.sub(what, 1, 4) == "hold" then
	local n = tonumber(string.sub(what, 5)) or 2
	local G = game:GetService("ServerScriptService").Server.Game
	local Srv, P, Runs, Duels, Drill = require(G.Lake), require(G.Profile), require(G.Runs), require(G.Duels), require(G.Drill)
	local rnd, wire, seenAt, truth = Random.new(5), {}, {}, {}
	local function later(sec, f) table.insert(wire, { now + sec, f }) end
	P.get = function() return { Intro = true, Settings = {} } end
	Runs.where, Duels.busy, Drill.busy, Srv.now, Srv.roll = function() end, function() return false end, function() return false end, function() return now end, function() return 0.9 end
	Srv.place = function(p) return if truth[p] then AT + V3(truth[p].x, 3.5, truth[p].z) else p.Character.HumanoidRootPart.Position end
	Srv.pace = function(p) return if truth[p] then V3(truth[p].vx, 0, truth[p].vz) else Lake.all[p].go end
	local last = 0
	-- Все строки одного мига приходят вместе и по порядку, но с дрожью.
	local pack_ = {}
	local function sent(p, k, v) if #pack_ == 0 then last = math.max(last, now + 0.06 + 0.08 * rnd:NextNumber() ^ 2) local list, at = pack_, last table.insert(wire, { at, function() for _, q in list do q[1].attrs[q[2]] = q[3] end end }) end table.insert(pack_, { p, k, v }) end
	local list = { me }
	local start = { { 9, 15, 2.2 }, { -5, 25, 0.5 }, { 16, 24, -0.6 } }
	for i = 2, n do
		local p, m = guest(i - 1, if string.find(arg, "_tall") then 1.15 else ({ 0.86, 1.1, 0.95 })[i - 1])
		local q = start[i - 1] stand(m, q[1], q[2], q[3]) table.insert(list, p)
		truth[p] = Rules.skate(q[1], q[2], if i == 2 then -3 else 0, 0, q[3]) seenAt[p] = {}
	end
	for _, p in list do p.SetAttribute = function(_, k, v) sent(p, k, v) end end
	local real_ = Net.Send
	Net.Send = function(name) later(0.06, function() if name == "Lake.Hand" then Srv.hand(me) elseif name == "Lake.Push" then Srv.push(me) elseif name == "Lake.Leave" then Srv.leave(me) end end) end
	local want = {}
	local flew = {}
	local function net()
		pack_ = {}
		for i = #wire, 1, -1 do if wire[i][1] <= now then table.sort(wire, function(a, b) return a[1] > b[1] end) break end end
		while #wire > 0 and wire[#wire][1] <= now do table.remove(wire)[2]() end
		Srv.tick()
		for p, s in truth do
			local m = Rules.read(p.attrs.Lake)
			local tied = m and m.kind == "ring"
			if m and m.kind == "fling" and flew[p] ~= m.at then
				flew[p] = m.at
				local at = Lake.all[p] and Lake.all[p].shown.Position - AT or V3(s.x, 0, s.z)
				truth[p] = Rules.skate(at.X, at.Z, m.a, m.b, s.yaw) s = truth[p]
			end
			if not tied then local w = want[p] or V3() Rules.slide(s, w.X, w.Z, STEP) end
			-- пакет раз в 0,05 с, показ на 0,15 позже, каждый пятый пропал: между соседними Roblox ведёт ровно
			if math.floor(now * hz + 0.5) % 2 == 0 and rnd:NextNumber() > 0.2 then table.insert(seenAt[p], { now, s.x, s.z, s.yaw }) end
			local was, new = nil, nil
			for _, h in seenAt[p] do if h[1] <= now - 0.15 then was = h elseif not new then new = h end end
			if was and not tied then
				new = new or was
				local r, u = p.Character.HumanoidRootPart, if new == was then 0 else (now - 0.15 - was[1]) / (new[1] - was[1])
				r.CFrame = CFrame.new(AT.X + was[2] + (new[2] - was[2]) * u, r.Position.Y, AT.Z + was[3] + (new[3] - was[3]) * u) * CFrame.Angles(0, was[4] + Rules.near(was[4], new[4]) * u, 0)
			end
			if #seenAt[p] > 20 then table.remove(seenAt[p], 1) end
		end
	end
	local base = step
	step = function(dt) net() base(dt) end
	local friend = list[2]
	stand(real, -20, 11, -math.pi / 2)
	fixed = V3(2, 0, 14)
	stick = V3(1, 0, 0.1)
	warm(0.2)
	Srv.hand(if string.find(arg, "_mine") then me else friend)
	local function gap() return ((Lake.all[me].shown.Position - Lake.all[friend].shown.Position) * V3(1, 0, 1)).Magnitude end
	for _ = 1, 60 do run(STEP) if gap() < 11 then break end end
	if string.find(arg, "_mine") then Srv.hand(friend) else Net.Send("Lake.Hand") end
	run(0.3)
	local m = Srv.busy[me] and Srv.busy[me].ring if m then fixed = V3(m.ring.x, 0, m.ring.z) end
	run(0.9)
	for i = 1, 8 do run(0.25) Srv.push(friend) run(0.25) if n > 2 and i == 3 then Srv.hand(list[3]) end if n > 3 and i == 4 then Srv.hand(list[4]) end if n > 2 and i == 6 then Srv.leave(list[3]) end end
	stick = V3() run(0.3) Lake.jump() run(1.4)
elseif string.sub(what, 1, 4) == "fish" then
	local kind = tonumber(string.sub(what, 5)) or 1
	local place = if string.find(arg, "_right") then 2 else 1
	local seat = Rules.seat(place)
	local p = seat * V3(5, 0, 2) - AT
	stand(real, p.X, p.Z, 0.5) warm(0.8)
	fixed = (seat * V3(0, 0, -2.4)) - AT
	if view ~= "film" then
		local v = VIEW[view]
		VIEW[view] = { seat:VectorToWorldSpace(v[1]), seat:VectorToWorldSpace(v[2]), v[3] }
	end
	if string.find(arg, "_two") then
		local g, m = guest(1, 0.86) local q = Rules.seat(2) * V3(4, 0, 1) - AT stand(m, q.X, q.Z, 0) warm(0.4) g.attrs.Lake = `fish:{now - 1.6}:21:3.4`
	end
	run(0.3)
	local wait = if string.find(arg, "_late") then 0.4 else 2
	me.attrs.Lake = `fish:{now}:{place * 10 + kind}:{wait}`
	if string.find(arg, "_late") then warm(Rules.CAST + wait - 0.4) end
	if string.find(arg, "_quit") then local at = tonumber(string.match(arg, "_at(%d+)") or "") if at then warm(at / 10 - 0.4) run(0.4) else run(Rules.CAST + 0.6) end me.attrs.Lake = nil run(1.2) return tapeOut() end
	run(Rules.fishing(kind, wait) - (if string.find(arg, "_late") then Rules.CAST + wait - 0.4 else 0))
	me.attrs.Lake = nil run(1)
end
return tapeOut()
