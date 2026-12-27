-- Числа конца первой погони: рывки суставов, кисти на пальце, стопы в лагере, камера. fallnum:60 шагов в секунду; old: тело R6, p2: номер площадки.
local Fall, Home, Party, Double, Kit, TrackView, Sim, Path, Story = mod("IntroFall"), mod("IntroHome"), mod("Party"), mod("Double"), mod("IntroKit"), mod("TrackView"), require(Shared.Sim), mod("Path"), mod("IntroStory")
local arg = "--ARG"
local N = tonumber(string.match(arg, "%d+"))
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
char.Parent = nil real.Parent = WS real.HumanoidRootPart.Anchored = true me.Character = real
Hud.init() Windows.init() Camp.build() State.set(state({ intro = false, runs = 0, pets = { a = { s = "frost_jerboa", m = "normal", x = 0 }, b = { s = "ember_tarsier", m = "normal", x = 0 } }, team = { "a", "b" } })) Hud.show(false) World.zone(1)
Camp.film = true Camp.far(false) TrackView.start(1, true)
local party = Party.new(Party.parse("inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"), "sled_husky")
party.loot = Rig.new("egg_snow", Story.EGG)
local hero = Double.cast()
real.HumanoidRootPart.CFrame = CFrame.new(0, -60, 120)
local dress = Kit.dress(Rig.root)
local best, was, jerks = {}, {}, {}
local function note(kind, name, v, at)
	local k = `{kind} {name}`
	if not best[k] or v > best[k][1] then best[k] = { v, at } end
end
local fall
local function tell() return if fall and fall.hang then string.format(" (палец %d, прошло %.2f, гнёт %.2f, падение %.2f)", fall.n, fall.since, fall.bend or -1, fall.g or -1) else "" end
local function joints(list, at)
	for name, r in list do
		if was[name] then
			local _, a = (was[name]:Inverse() * r):ToAxisAngle()
			note("сустав", name, math.abs(a) * N / 60, at)
			if math.abs(a) * N / 60 > 0.35 then table.insert(jerks, string.format("рывок %s %.2f на %.2f%s", name, math.abs(a) * N / 60, at, tell())) end
		end
		was[name] = r
	end
end
local out, cam = {}, nil
local function people(at)
	local rots = { ["H.root"] = hero.root.CFrame.Rotation }
	for name, j in hero.joints do rots["H." .. name] = j.motor.C0.Rotation end
	joints(rots, at)
	local c = WS.CurrentCamera.CFrame
	if cam then
		local _, a = (cam:Inverse() * c):ToAxisAngle()
		note("камера", if at < 100 then "поворот, падение" else "поворот, дом", math.abs(a) * N / 60, at)
	end
	cam = c.Rotation
end
local m = hero.model
local hands = { m:FindFirstChild("LeftHand") or m:FindFirstChild("Left Arm"), m:FindFirstChild("RightHand") or m:FindFirstChild("Right Arm") }
local s = Sim.new(1, State.data.stats, true)
s.d, s.v, s.x = Fall.FROM, 64, 9
for _ = 1, 40 do party:update(1 / 30, s.d, s.x, 0, s.v, 0, "run", s) end
Kit.camera((Path.frame(s.d, s.x * 0.62) * CFrame.new(0, 32, 40)).Position, Path.frame(s.d + 45, s.x * 0.5, 1).Position, 60, 0)
fall = Fall.new({ party = party, who = hero, dress = dress, s = s })
fall.auto = true
local last, t = -1, 0
repeat
	local over = Fall.step(fall, 1 / N) t += 1 / N Rig.flush()
	local rots = { ["Y.root"] = fall.yeti.root.Rotation }
	for _, n in fall.yeti.nodes do if not string.find(n.name, "Fingers") then rots["Y." .. n.name] = n.rot end end
	joints(rots, t) people(t)
	local hang = fall.hang
	if hang > 0 and not fall.g and math.floor(hang * 4) ~= last then
		last = math.floor(hang * 4)
		local f = party.frame
		local function at(p) p = f:PointToObjectSpace(p) return string.format("%.1f %.1f %.1f", p.X, p.Y, p.Z) end
		local tips = {}
		for _, id in { "A", "B", "C", "D" } do table.insert(tips, id .. " " .. at(Kit.on(fall.yeti, "Fingers" .. id .. "R2", Vector3.new(0, 0.2, -0.2)).Position)) end
		table.insert(out, string.format("%.2f палец %d %.2f | %s | ладонь %s | тело %s | кисти %s; %s | голова %s смотрит %s", hang, fall.n, fall.bend or -1, table.concat(tips, ", "), at(fall.yeti:node("ArmR3").Position), at(hero.root.Position), at(hands[1].Position), at(hands[2].Position), at(m.Head.Position), at(f.Position + m.Head.CFrame.LookVector)))
	end
	if math.floor(t * N) % 40 == 0 then task.wait() end
until over or t > 20
table.clear(was) cam = nil
TrackView.clear() Camp.film = false Camp.far(true)
me.attrs.Plot = tonumber(string.match(arg, "p(%d)") or "1")
for _, p in party.pets do p.rig.model.Parent = nil p.rope.Transparency = 1 end
local trip = Home.new({ party = party, who = hero, dress = dress, plot = me.attrs.Plot })
t = 100
repeat
	local over = Home.step(trip, 1 / N) t += 1 / N Rig.flush()
	people(t)
	for _, part in m:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and t > 104 then
			local half = part.Size / 2
			local low = part.Position.Y - math.abs(part.CFrame.RightVector.Y) * half.X - math.abs(part.CFrame.UpVector.Y) * half.Y - math.abs(part.CFrame.LookVector.Y) * half.Z
			note("под снегом", part.Name, (if math.abs(part.Position.X) > 34 then 0.8 else 0) - low, t)
			if (if math.abs(part.Position.X) > 34 then 0.8 else 0) - low > 0.15 then table.insert(jerks, string.format("тонет %s %.2f на %.2f x %.1f корень %.2f", part.Name, (if math.abs(part.Position.X) > 34 then 0.8 else 0) - low, t, part.Position.X, hero.root.Position.Y)) end
		end
	end
	if math.floor(t * N) % 40 == 0 then task.wait() end
until over or t > 120
for k, v in best do if v[1] > 0.12 then table.insert(out, string.format("%-26s %6.2f  на %6.2f", k, v[1], v[2])) end end
table.sort(out) table.move(jerks, 1, #jerks, #out + 1, out)
return table.concat(out, "\n")
