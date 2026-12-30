-- Плавно ли двигаются звери в лагере: 12 секунд, --ARG игроков, 60 кадров в секунду. Числа, без картинок.
-- Для каждого зверя в кадре: сколько раз в секунду меняется поза, в какой доле кадров бегущее тело замирало, насколько его шаг отличается от соседних.
local COUNT = tonumber(string.match("--ARG", "%d+")) or 4 -- smooth:4x: для сравнения, поза каждый кадр у всех; smooth:4p: телефон, поза стоит в 6 раз дороже
if string.find("--ARG", "x") then mod("Turn").due = function() return true end end
local Plots = require(Shared.Plots)
local TEAMS = { "void_tarasque:normal:25,crystal_dragon:normal:25,yeti_king:normal:25,celestial_qilin:normal:25:mythic,astral_leviathan:normal:25", "storm_wolf:gold:10,snow_markhor:rainbow:10,sun_lion:normal:10", "frost_mammoth:normal:20:lucky,prism_mantis:normal:8,candy_kraken:ice:14,frost_jerboa:normal:3" }
if string.find("--ARG", "p") then local turn = mod("Turn") local done = turn.done turn.done = function(since) done(os.clock() - (os.clock() - since) * 6) end end
local pets, t = team({ "void_tarasque:normal:9000", "crystal_dragon:normal:9000", "yeti_king:normal:900", "celestial_qilin:normal:900:mythic", "storm_wolf:normal:100" })
local now = os.time()
State.set(state({ speed = 9e6, pets = pets, team = t, best = 9000, runs = 9, hatched = 9, tread = 4, settings = { g_done = true } }))
Camp.build() Hud.init() Windows.init() mod("Guide").init() mod("Offer").init() mod("Snow").init()
local Yard = mod("Yard") Yard.init()
local clock = now
Yard.now = function() return clock end
walkPlan(Yard, function() return clock end) local THINGS = require(Shared.Decor).pack(require(Shared.Decor).START[2])
local HOME = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10"
me.attrs.Home, me.attrs.Camp, me.attrs.Decor = HOME, "13:0:12", THINGS
State.changed:Fire(State.data)
for i = 2, COUNT do
	local c = char:Clone() c.Name = "P" .. i c.Parent = WS
	c.HumanoidRootPart.CFrame = Plots.spawn(i)
	env.players[i] = person("P" .. i, { Plot = i, Home = HOME, Decor = THINGS, Camp = "13:0:12", Team = TEAMS[i % 3 + 1], Nests = "", NestSlots = 3, Tread = i, Sled = "sled_husky", Rebirths = 1, Speed = 1000, Coins = 0, Rate = 1, Best = 9000, Running = false, Training = true }, c)
	env.players[i].UserId = i
end
root.CFrame = State.campSpawn()
local poses, bodies = {}, {}
local Animator = mod("Animator") local old = Animator.step
Animator.step = function(rig, ...) poses[rig] = (poses[rig] or 0) + 1 return old(rig, ...) end
local place = {}
local flush = Rig.flush
local function step()
	clock += 1 / 60
	World.update(1 / 60) Camp.update(1 / 60, true) Yard.tick(1 / 60)
	for i, part in Rig.moveParts do place[part] = Rig.moveFrames[i] end
	flush()
end
local out = {}
local function look(name, from, to)
	WS.CurrentCamera.CFrame = CFrame.lookAt(from, to)
	for _ = 1, 240 do step() end
	table.clear(poses)
	local was, last, seen = {}, {}, {}
	local rigs = {}
	local cost = {}
	for i = 1, 60 * 12 do
		local a = os.clock() step() cost[i] = (os.clock() - a) * 1000
		for rig in poses do rigs[rig] = true end
		for rig in rigs do
			local skin = rig.skin
			local at = skin and place[skin]
			if at then
				local s = seen[rig] or { n = 0, stop = 0, diff = 0, sum = 0, far = 0 } seen[rig] = s
				local go = if was[rig] then ((at.Position - was[rig]) * Vector3.new(1, 0, 1)).Magnitude else 0
				s.far = (at.Position - from).Magnitude
				local h = last[rig] or {} last[rig] = h
				table.insert(h, 1, go) h[8] = nil
				-- Бежит: и до, и после середины окна тело сдвигалось.
				if #h == 7 and math.max(h[1], h[2], h[3]) > 0.03 and math.max(h[5], h[6], h[7]) > 0.03 then
					local mean = 0 for _, x in h do mean += x / 7 end
					if mean < 2 then s.n += 1 s.diff += math.abs(h[4] - mean) s.sum += mean if h[4] < 0.004 then s.stop += 1 end end
				end
				was[rig] = at.Position
			end
		end
		if i % 60 == 0 then task.wait() end
	end
	table.sort(cost)
	out[#out + 1] = string.format("%s: кадр средн %.2f мс, p95 %.2f, p99 %.2f", name, (function() local q = 0 for _, x in cost do q += x end return q / #cost end)(), cost[math.ceil(#cost * .95)], cost[math.ceil(#cost * .99)])
	local rows = {}
	for rig, s in seen do rows[#rows + 1] = { s.far, string.format("   %3.0f studs %-18s поз/с %4.0f  %s", s.far, rig.id, poses[rig] / 12, if s.n > 60 then string.format("замер %3.0f%% кадров, разброс шага %3.0f%%", s.stop / s.n * 100, s.diff / s.sum * 100) else "на месте") } end
	table.sort(rows, function(a, b) return a[1] < b[1] end)
	for _, r in rows do out[#out + 1] = r[2] end
end
local home = Plots.spawn(1)
local yard = Plots.yard(1)
look("свой двор", (yard * CFrame.new(0, 26, -22)).Position, (yard * CFrame.new(0, 2, 40)).Position)
local two = Plots.yard(2)
look("двор соседа из своего", (yard * CFrame.new(0, 22, 10)).Position, (two * CFrame.new(0, 2, 40)).Position)
print(table.concat(out, "\n")) return "[]"
