--!strict
-- Снег на трассе: ноги пойманных игроков в сугробах у дороги и снежок в лицо соседу.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Snow"))
local Balance = require(ReplicatedStorage.Shared:WaitForChild("Balance"))
local Zones = require(ReplicatedStorage.Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.SnowMan)
local Move = require(script.Parent.SnowMove)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Trail = {}
local V3, A, V2 = Vector3.new, CFrame.Angles, Vector2.new
local sin, pi = math.sin, math.pi
local AHEAD, BEHIND = 420, 40
local FLY = 1.15 -- сколько ноги летят в другой сугроб, с

type Legs = { mark: Rules.Mark, rig: Rig.Rig, board: Model, face: BasePart, at: CFrame, t: number, beat: number, fly: number?, to: CFrame }
local marks: { Rules.Mark } = {}
local here: { [number]: Legs } = {}
local at, nextUp = 1, 1 -- первая непройденная отметка и первая ещё не построенная
local on = false
local d = 0
local ready, target = 0, nil :: number?
local look = 0

function Trail.on(): boolean
	return on
end

---------------------------------------------------------------------------
-- Ноги
---------------------------------------------------------------------------
local function build(mark: Rules.Mark, i: number)
	local spin = (mark.d * 0.37 + mark.u) % 6
	local stand = Path.frame(mark.d, mark.s * Rules.SIDE, 0) * A(0, 0.5 * sin(spin * 9), 0)
	local where = Path.frame(mark.d - 1, mark.s * (Balance.TRACK_HALF + 3.5), 0) * A(0, pi + mark.s * 0.35, 0)
	local board = Rig.static("legs_sign", nil, where, nil, Rig.root)
	local face = Make.part(V3(9.2, 3.1, 0.1), where * CFrame.new(0, 6.6, -0.75), Color3.new(1, 1, 1), Rig.root)
	face.Transparency = 1
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 40, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, face)
	local name = Ui.text(g, mark.n, UDim2.fromScale(0.06, 0.08), UDim2.fromScale(0.88, 0.5), 60, { over = true })
	name.TextScaled, name.AutoLocalize = true, false
	Ui.text(g, L.t("caught_at", L.num(mark.d)), UDim2.fromScale(0.06, 0.56), UDim2.fromScale(0.88, 0.36), 44, { over = true, color = Ui.C.yellow }).TextScaled = true
	here[i] = { mark = mark, rig = Rig.new("snow_legs"), board = board, face = face, at = stand, t = spin, beat = spin, fly = nil, to = Path.frame(mark.d + 24, mark.s * (Balance.TRACK_HALF + 9), 0) * A(0, spin, 0) }
end
local function drop(i: number)
	local l = here[i]
	here[i] = nil
	l.rig:destroy()
	l.board:Destroy()
	l.face:Destroy()
end
-- Сани откопали: снег в стороны, ноги летят кувырком и втыкаются в сугроб у обочины.
local function dig(mark: Rules.Mark, i: number)
	Hud.dug += Rules.DUG * Zones.list[Zones.indexAt(mark.d)].coin
	local l = here[i]
	if not l then
		return
	end
	l.fly = 0
	local p = l.at.Position
	Man.puff(p + V3(0, 1.5, 0), 2.2)
	Man.chunks(p + V3(0, 1, 0), 10, 30, 1.5, p.Y)
	Fx.coin(l.at * CFrame.new(0, 4, 0))
	Fx.shake(0.8)
	Sound.play("snow_out")
	Sound.play("coin", 1.2)
	Hud.pop(L.t("snow_dug", mark.n), true, "snow_legs")
end
local function kick(l: Legs, dt: number, gap: number)
	-- Дрыгают рывками: то замрут, то снова. Сани близко или уже летят, тогда изо всех сил.
	l.t += dt
	local hard = if l.fly and l.fly < FLY then 1 else math.clamp(1 - (gap - 60) / 160, 0, 1)
	local burst = math.max(hard, math.clamp(sin(l.t * 1.7) * 1.6 - 0.2, 0, 1))
	l.beat += dt * (5 + 11 * burst)
	local b, big = l.beat, 0.12 + 0.5 * burst
	local rig = l.rig
	rig:set("LegL", big * sin(b), 0, 0.1 * sin(b * 0.6))
	rig:set("LegR", big * sin(b + pi * 0.94), 0, -0.1 * sin(b * 0.6 + 1))
	-- Голень отстаёт от бедра, как у плети.
	rig:set("ShinL", 0.25 + big * (0.7 + 0.8 * sin(b - 1.1)), 0, 0)
	rig:set("ShinR", 0.25 + big * (0.7 + 0.8 * sin(b + pi * 0.94 - 1.1)), 0, 0)
	rig:set("Hat", 0, 0.1 * burst * sin(b * 0.5), 0.12 * burst * sin(b * 0.7))
	local stand = l.at
	if l.fly then
		local before = l.fly
		l.fly += dt
		local u = math.min(1, l.fly / FLY)
		local mid = V3(0, 2.6, 0)
		local rock = if u < 1 then 0 else 0.35 * math.exp(-(l.fly - FLY) * 4) * sin((l.fly - FLY) * 16)
		local p = l.at.Position:Lerp(l.to.Position, u) + V3(0, 17 * 4 * u * (1 - u), 0)
		stand = CFrame.new(p) * l.to.Rotation * CFrame.new(mid) * A(-4 * pi * u + rock, 0, rock * 0.6) * CFrame.new(-mid)
		if before < FLY and l.fly >= FLY then
			Man.puff(p + V3(0, 1, 0), 1.8)
			Man.chunks(p + V3(0, 0.6, 0), 7, 20, 1.1, p.Y)
			Sound.play("snow_hit", 0.8, 0.7)
		end
	end
	rig:place(stand)
end

function Trail.begin(list: { Rules.Mark }?)
	Trail.finish()
	marks, on = list or {}, true
	at, nextUp, d = 1, 1, 0
end
-- Сани проехали кусок: тот же счёт, что у сервера.
function Trail.pass(s: { d: number, x: number })
	d = s.d
	at = Rules.pass(marks, at, s.d, s.x, dig)
end
function Trail.finish()
	on = false
	for i in here do
		drop(i)
	end
	marks, Hud.dug = {}, 0
	Hud.snow(nil, true)
end

---------------------------------------------------------------------------
-- Снежок в лицо
---------------------------------------------------------------------------
type Lump = { f: Frame, x: number, y: number, r: number, slide: number, thin: number }
local sheet: Frame? = nil
local lumps: { Lump } = {}
local blind = -1 -- сколько прошло с начала, меньше нуля: чисто
local shots: { { part: BasePart, from: Vector3, who: number, t: number } } = {}

local function round(parent: Instance, color: Color3, z: number): Frame
	local f = Ui.new("Frame", { AnchorPoint = V2(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, parent) :: Frame
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	return f
end
local WHITE, SHADE = Color3.fromHex("F8FBFF"), Color3.fromHex("BFD9F6")
local function cover()
	if not sheet then
		local g = Ui.new("ScreenGui", { Name = "SnowFace", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Env.gui)
		sheet = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, g) :: Frame
	end
	local s = sheet :: Frame
	s:ClearAllChildren()
	table.clear(lumps)
	blind = 0
	-- Сначала весь тёмный слой, потом белый: получается один ком с толщиной.
	local rows = { { 0, 0, 1.0 } }
	for i = 1, 13 do
		local a = i / 13 * 2 * pi + math.random() * 0.3
		local far = 0.86 + math.random() * 0.75
		table.insert(rows, { math.cos(a) * far, sin(a) * far * 0.8, 0.3 + math.random() * 0.34 })
	end
	for i = 1, 7 do -- брызги
		local a = i / 7 * 2 * pi + math.random()
		local far = 1.75 + math.random() * 0.7
		table.insert(rows, { math.cos(a) * far * 1.2, sin(a) * far * 0.75, 0.07 + math.random() * 0.1 })
	end
	-- Складки: у крупных комков снизу видна тень соседнего.
	local folds = {}
	for _, i in { 1, 3, 6, 8, 11, 13 } do
		local row = rows[i]
		table.insert(folds, { row[1] * 0.8 + 0.05, row[2] * 0.8, row[3] * (if i == 1 then 0.5 else 0.72) })
	end
	for layer = 1, 4 do
		for i, row in if layer <= 2 then rows else folds do
			table.insert(lumps, { f = round(s, if layer % 2 == 1 then SHADE else WHITE, layer), x = row[1] - (if layer == 4 then 0.02 else 0), y = row[2] + (if layer == 1 then 0.055 elseif layer == 4 then -0.05 else 0), r = row[3], slide = 0.35 + (i * 0.618 % 1) * 0.9, thin = 0.5 + (i * 0.382 % 1) * 0.5 })
		end
	end
end
-- Ком летит в экран, расплющивается с отдачей, потом сползает, каждый кусок со своей скоростью.
local COME = 0.14
local function melt(dt: number)
	local s = sheet
	if blind < 0 or not s then
		return
	end
	local before = blind
	blind += dt
	if before < COME and blind >= COME then
		Sound.play("snow_hit", 0.8)
		Fx.shake(2)
	end
	local view = Env.view()
	local size = view.Y * 0.2
	local t = blind - COME
	if t > Rules.BLIND then
		blind = -1
		s:ClearAllChildren()
		table.clear(lumps)
		return
	end
	local flat = if t < 0 then 0 else 1 - math.exp(-t * 26) * math.cos(t * 30)
	local come = math.clamp(blind / COME, 0, 1)
	local slip = math.max(0, t - 0.4) / (Rules.BLIND - 0.4)
	for i, l in lumps do
		local r = l.r * size
		local x, y, w, h
		if t < 0 then
			-- Ком растёт в центре, остальное спрятано за ним.
			w = size * 1.5 * come * come * (if l.r == 1 then 1 else 0.2 * l.r)
			x, y, h = 0, 0, w
		else
			local gone = math.clamp((slip - (1 - l.thin) * 0.4) / 0.6, 0, 1)
			local run = l.slide * slip * slip * view.Y * 0.85
			w = 2 * r * (0.75 + 0.25 * flat) * (1 - gone * gone)
			h = 2 * r * (0.75 + 0.25 * flat) * (1 + 0.9 * slip * l.slide) * (1 - gone ^ 4)
			x, y = l.x * size * flat, l.y * size * flat + run
		end
		l.f.Position = UDim2.new(0.5, x, 0.44, y)
		l.f.Size = UDim2.fromOffset(math.max(0, w), math.max(0, h))
	end
end

local function place(id: number): (Vector3?, number)
	for _, player in Env.players() do
		if player.UserId == id then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			return if root then root.Position else nil, if root then Path.START_Z - root.Position.Z else 0
		end
	end
	return nil, 0
end
local function choose(): number?
	local best, who = Rules.TRAIL, nil
	for _, player in Env.players() do
		if player ~= Env.player and player:GetAttribute("Running") == true and not player:GetAttribute("Rides") then
			local p, his = place(player.UserId)
			if p and p.Magnitude < 1e5 and math.abs(his - d) < best then
				best, who = math.abs(his - d), player.UserId
			end
		end
	end
	return who
end
function Trail.throw()
	local now = os.clock()
	if target and now >= ready then
		ready = now + Rules.TRAIL_COOL
		Move.play(Env.player.Character, "toss")
		Net.Send("Snow.Throw", target)
		Hud.snow(nil, true)
	end
end
local function face(e: any)
	if e.to == Env.player.UserId then
		if on then
			task.delay(math.max(0, e.t - COME), function()
				if on then
					cover()
					Hud.pop(L.t("snow_face", e.by), true, "snow_mitt")
				end
			end)
		end
	elseif on then
		local from = Move.hand(Env.player.Character :: Model)
		if from then
			table.insert(shots, { part = Man.ball(1.5), from = from, who = e.to, t = 0 })
			Sound.play("snow_throw")
			task.delay(e.t, function()
				if on then
					Hud.pop(L.t("snow_got", e.name), true, "snow_mitt")
				end
			end)
		end
	end
end

function Trail.update(dt: number)
	melt(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		s.t += dt
		local u = s.t / Rules.TRAIL_FLY
		local to = place(s.who)
		if u >= 1 or not to or not on then
			if u >= 1 and to then
				Man.puff(to, 1.4)
			end
			Man.gone(s.part)
			table.remove(shots, i)
		else
			(s.part:FindFirstChildOfClass("Trail") :: Trail).Enabled = true
			s.part.CFrame = CFrame.new(s.from:Lerp(to, u) + V3(0, 60 * u * (1 - u), 0)) * A(s.t * 12, 0, s.t * 7)
		end
	end
	if not on then
		return
	end
	while marks[nextUp] and marks[nextUp].d < d + AHEAD do
		if marks[nextUp].d > d - BEHIND and nextUp >= at then
			build(marks[nextUp], nextUp)
		end
		nextUp += 1
	end
	for i, l in here do
		if l.mark.d < d - (if l.fly then BEHIND * 3 else BEHIND) then
			drop(i)
		else
			kick(l, dt, l.mark.d - d)
		end
	end
	look -= dt
	if look <= 0 then
		look = 0.2
		target = if State.data.settings.snow_off or State.data.settings.g_done ~= true then nil else choose()
		Hud.snow(if target and os.clock() >= ready then "throw" else nil, true)
	end
end

function Trail.init()
	Net.On("Snow.Face", face)
	Net.On("Snow.Dug", function(e: any)
		if Hud.home() then
			Hud.toast(L.t("snow_saved", e.by, L.num(e.coins)), true, nil, true)
		end
	end)
end
Trail.face, Trail.cover = face, cover -- для проверок и кадров

return Trail
