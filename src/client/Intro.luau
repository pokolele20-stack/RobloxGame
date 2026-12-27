--!strict
-- Начало игры: режиссёр. Ведёт часы истории (IntroStory), камеру, свет и подписи. Сцены идут одна за другой без затемнения:
-- последний кадр каждой это первый кадр следующей.
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Double = require(script.Parent.Double)
local Camp = require(script.Parent.CampView)
local TrackView = require(script.Parent.TrackView)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Kit = require(script.Parent.IntroKit)
local Den = require(script.Parent.IntroDen)
local Reel = require(script.Parent.IntroReel)
local Story = require(script.Parent.IntroStory)
local Heist = require(script.Parent.IntroHeist)

local Controls = require(script.Parent.Controls)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local LANE = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Balance")).LANE
local Input = game:GetService("UserInputService")

local Intro = { active = false }
local V2, V3, CF, A = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local ease = Kit.ease
local TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"

local cast: any = nil
local party: any = nil
local gui: any = {}
local clock, now, t = 0, 1, 0
Intro.q, Intro.auto = 0, false

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Ключ: секунда, место, куда смотрит, угол, крен. on: от чего меряется: nil от саней, "hero" от игрока, "world" от мира.
type Key = { t: number, p: Vector3, l: Vector3, f: number, r: number?, on: string? }
local function film(keys: { Key }, at: number, base: CFrame, hero: CFrame, hand: number)
	local p, l, f, r = {}, {}, {}, {}
	for i, k in keys do
		local from = if k.on == "world" then CFrame.identity elseif k.on == "hero" then base.Rotation + hero.Position else base
		-- Всё сводится к саням: камера едет с ними, и на ходу 62 studs в секунду кадр не дрожит.
		p[i], l[i], f[i], r[i] = { k.t, base:PointToObjectSpace(from * k.p) }, { k.t, base:PointToObjectSpace(from * k.l) }, { k.t, k.f }, { k.t, k.r or 0 }
	end
	Kit.camera(base * Kit.track(p, at), base * Kit.track(l, at), Kit.track(f, at), clock, hand, Kit.track(r, at))
end

---------------------------------------------------------------------------
-- Сцены
---------------------------------------------------------------------------
-- play возвращает true, когда сцена кончилась; time: сколько она идёт, если длина у неё одна.
type Scene = { time: number?, enter: (() -> ())?, play: (t: number, dt: number) -> boolean }

-- 1. Хватка. Полный ход, прыжок, время вязнет и встаёт.
local GRAB = { { 0, -1.5, 1 }, { 0.6, -0.9, 1 }, { 1.2, -0.42, 0.55 }, { 1.9, -0.2, 0.2 }, { 2.8, -0.035, 0.13 }, { 3.25, -0.012, 0.01 }, { 4.6, 0, 0.007 } }
local GRAB_CAM: { Key } = {
	{ t = 0, p = V3(-14.6, 2.3, -30), l = V3(1, 5, 0), f = 64, r = 0.03 },
	{ t = 0.45, p = V3(-10, 1.9, -13), l = V3(2, 6.6, 10), f = 66, r = 0.06 },
	{ t = 1.15, p = V3(-19, 2.6, -14), l = V3(3, 12.5, 5), f = 70, r = -0.05 },
	{ t = 1.7, p = V3(-6.4, 3.6, 0.6), l = V3(0, 1.2, 0), f = 52, r = -0.04, on = "hero" },
	{ t = 2.1, p = V3(-4.2, 0.7, -1.7), l = V3(0.2, 1.8, 0.1), f = 44, r = -0.03, on = "hero" },
	{ t = 2.55, p = V3(-4.2, 0.3, -1.2), l = V3(0.2, 1.9, 0.1), f = 46, r = -0.02, on = "hero" },
	{ t = 3.3, p = V3(-12.3, 6.5, -16.3), l = V3(-0.7, 11.7, 2), f = 58, r = 0 },
	{ t = 4.6, p = V3(-11.3, 6.8, -14.9), l = V3(-0.5, 11.7, 1.8), f = 58, r = 0 },
}
local GRAB_CUES: { Cue } = {
	{ 0.02, "ride", 1, 0.7 }, { 0.02, "bo_gallop", 1.1, 0.8, 0.6 }, { 0.4, "bo_gallop", 1.05, 1, 0.9 }, { 0.85, "roar", 0.9, 1, 0.6 },
	{ 0.95, "bo_fly", 0.8, 1 }, { 1.65, "crash", 0.55, 0.7, 0.8 }, { 1.9, "peep", 0.75, 0.8 }, { 2.2, "bo_breath", 0.6, 1 }, { 2.95, "bo_growl", 0.6, 0.5 },
}
local BACK_CUES: { Cue } = { { 0.05, "rewind", 1, 1 } }
-- 2. Отмотка. Та же история назад, до спящего йети.
local BACK = { { 0, 0, 0 }, { 0.3, -0.2, -1.5 }, { 0.8, -2.2, -5.5 }, { 1.4, -6, -7 }, { 2.1, -12, -8.5 }, { 2.7, Story.FROM, 0 } }
local L0 = Den.LAIR
local BACK_CAM: { Key } = {
	{ t = 0, p = Story.base(0) * V3(-11.3, 6.8, -14.9), l = Story.base(0) * V3(-0.5, 11.7, 1.8), f = 58, on = "world" },
	{ t = 0.35, p = Story.base(0) * V3(-26, 11, -18), l = Story.base(0) * V3(3, 9, 12), f = 61, on = "world" },
	{ t = 0.8, p = V3(-24, 17, -258), l = V3(6, 8, -190), f = 68, r = -0.06, on = "world" },
	{ t = 1.05, p = V3(-14, 30, -214), l = V3(34, 8, -178), f = 70, r = -0.06, on = "world" },
	{ t = 1.35, p = V3(16, 22, -180), l = V3(60, 7, -172), f = 70, r = -0.05, on = "world" },
	{ t = 1.75, p = L0 * V3(2, 13, -46), l = L0 * V3(0, 10, 10), f = 68, on = "world" },
	{ t = 2.2, p = L0 * V3(2, 8.6, -18), l = L0 * V3(-3, 8.4, 26), f = 64, on = "world" },
	{ t = 2.75, p = L0 * V3(1.5, 7, -6), l = L0 * V3(-5, 7.6, 30), f = 62, on = "world" },
}
local function shown(root: CFrame, keys: { Key }, at: number, hand: number)
	film(keys, at, Story.base(Intro.q), root, hand)
	local cam = Env.camera()
	Den.light(ease((L0:PointToObjectSpace(cam.CFrame.Position).Z + 16) / 14) * (if (L0:PointToObjectSpace(cam.CFrame.Position) * V3(1, 1, 0)).Magnitude < 40 then 1 else 0))
end
-- Звуки и удары сцены: { когда, имя, тон, громкость, тряска }. Играют, когда часы сцены проходят через них.
type Cue = { any }
local heard: { [any]: number } = {}
local function cues(list: { Cue }, at: number)
	local was = heard[list] or -1e9
	heard[list] = at
	if at - was > 0.5 and was > -1e8 or was > at then
		return -- перескочили при пропуске
	end
	for _, c in list do
		if c[1] > was and c[1] <= at and at - c[1] < 0.3 then
			Sound.play(c[2], c[3], c[4])
			if c[5] then
				Fx.shake(c[5])
			end
		end
	end
end
local function say(text: string?)
	gui.words.Text = text or ""
end

---------------------------------------------------------------------------
-- Кнопки
---------------------------------------------------------------------------
Intro.hold = false
local pressed, turned = false, 0
-- Что нажать: на сенсоре сама кнопка, на клавиатуре и геймпаде клавиша. kind: hold, tap, steer.
local hint: { kind: string, frame: Frame, scale: UIScale, caps: { GuiObject }, since: number }? = nil
local function ask(kind: string?, text: string?)
	local old = hint
	if old and old.kind == kind then
		return
	elseif old then
		old.frame:Destroy()
		hint = nil
	end
	if not kind then
		return
	end
	local how = Controls.device()
	local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui.frame)
	local caps: { GuiObject } = {}
	local scale
	if kind == "steer" and how == "touch" then
		for side = -1, 1, 2 do
			local b = Ui.button(f, if side < 0 then "<" else ">", UDim2.new(0.5 + side * 0.4, 0, 1, -28), UDim2.fromOffset(120, 120), Ui.C.yellow, function()
				turned = side
			end, { anchor = V2(0.5, 1), px = 64 })
			table.insert(caps, b.frame)
		end
		scale = Ui.scale(f)
	else
		local names = if kind == "still" then {} elseif kind == "steer" then (if how == "pad" then { "L" } else { "A", "D" }) elseif how == "touch" then {} elseif how == "pad" then { "A" } else { "Space" }
		local wide = 0
		for _, name in names do
			wide += math.max(56, Ui.wide(name, 26) + 34) + 8
		end
		local w = Ui.wide(text or "", 30) + 68 + wide
		local board = Ui.panel(f, UDim2.new(0.5, 0, 1, -34), UDim2.fromOffset(w, 84), Ui.C.yellow, V2(0.5, 1))
		scale = Ui.scale(board, 0.8)
		Ui.tween(scale, 0.16, { Scale = 1 })
		local x = 28
		for _, name in names do
			local size = math.max(56, Ui.wide(name, 26) + 34)
			local key = Ui.panel(board, UDim2.fromOffset(x, 11), UDim2.fromOffset(size, 54), Ui.WHITE)
			Ui.text(key, name, UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })
			table.insert(caps, key)
			x += size + 8
		end
		Ui.text(board, text or "", UDim2.fromOffset(x + 6, 0), UDim2.new(0, w, 1, -8), 30, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	end
	hint = { kind = kind, frame = f, scale = scale, caps = caps, since = clock }
end
-- call: игрок не понял, подсказка качается.
local function nudge(call: boolean)
	local n = hint
	if not n then
		return
	end
	local t = clock - n.since
	if t > 0.2 then
		n.scale.Scale = if call then 1 + 0.09 * math.abs(math.sin(clock * 5)) else 1
	end
	if n.kind ~= "hold" or not Intro.hold then
		for i, key in n.caps do
			if key.Size.Y.Offset < 60 then
				key.Position = UDim2.fromOffset(key.Position.X.Offset, if math.sin(clock * 6 + i * math.pi) > 0.2 then 15 else 10)
			end
		end
	end
end
local KEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.A] = -1, [Enum.KeyCode.Left] = -1, [Enum.KeyCode.DPadLeft] = -1, [Enum.KeyCode.D] = 1, [Enum.KeyCode.Right] = 1, [Enum.KeyCode.DPadRight] = 1,
	[Enum.KeyCode.Space] = 0, [Enum.KeyCode.W] = 0, [Enum.KeyCode.Up] = 0, [Enum.KeyCode.ButtonA] = 0, [Enum.KeyCode.E] = 0,
}
local links: { RBXScriptConnection } = {}
local function listen()
	table.insert(links, Input.InputBegan:Connect(function(input: InputObject, used: boolean)
		local touch = input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
		if used or not touch and not KEYS[input.KeyCode] then
			return
		end
		Intro.hold, pressed = true, true
		if touch then
			turned = if input.Position.X < Env.camera().ViewportSize.X / 2 then -1 else 1
		elseif KEYS[input.KeyCode] ~= 0 then
			turned = KEYS[input.KeyCode]
		end
	end))
	table.insert(links, Input.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or KEYS[input.KeyCode] then
			Intro.hold = false
		end
	end))
	table.insert(links, Input.InputChanged:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.5 then
			turned = math.sign(input.Position.X)
		end
	end))
end
function Intro.press(side: number) -- проверки нажимают без клавиатуры
	pressed, turned = true, side
end

-- 3. Кража. Держишь кнопку, крадёшься; йети шевелится, замри. Проиграть нельзя.
local STIRS, PACE = { 3.2, 7, 11 }, 4.8
local h: any = nil -- состояние кражи для IntroHeist
local v, idle, seen, caught, wait, leave = 0, 0, 0, 0, 0, 0
local SWAP_CUES: { Cue } = {
	{ 0.75, "creak", 1.5, 0.35 }, { 1.2, "creak", 1.2, 0.4 }, { 1.55, "creak", 1.35, 0.45 }, { Heist.POP, "boing", 1.2, 0.6 }, { 2.15, "peep", 1.1, 0.35 }, { 2.35, "sniff", 0.8, 0.5 }, { 2.95, "step", 0.8, 0.4 }, { 3.2, "step", 0.9, 0.4 },
	{ Heist.KICK, "snow_kick", 1, 0.6 }, { Heist.CATCH, "snow_hit", 0.8, 0.7, 0.15 }, { 4.35, "bo_hum", 1.1, 0.7 },
}
local LEAVE_CUES: { Cue } = { { 0.15, "bo_breath", 0.7, 0.8 }, { 1.4, "peep", 1, 0.7 }, { 1.05 + 0.92, "ice", 1.1, 0.7, 0.1 }, { 1.05 + 1.25, "ice", 1.4, 0.35 } }
local snored, stepped, slapped = 0, 0, false
local HUSH, FALLS = 2.8, 1.05 -- уходит, оборачивается, палец к губам; FALLS: срывается сосулька
local function sneak(at: number, dt: number): boolean
	h.b += dt
	if h.calm > 0.5 and h.b > snored and not h.stir then -- храпит в такт груди
		snored = h.b + 3.4
		Sound.play("snore", 1, 0.55)
	end
	if math.floor(h.s / 1.3) ~= stepped then
		stepped = math.floor(h.s / 1.3)
		Sound.play("step", 1.5, 0.3)
	end
	h.stir, h.frost, h.thaw, h.still = nil, 0, 0, math.max(0, (h.still or 0) - dt * 3)
	if h.w <= 0 and h.s < Heist.NEAR - 0.02 then
		idle = if Intro.hold then 0 else idle + dt
		local auto = idle > 10 or idle > 0.6 and Intro.auto
		local go = Intro.hold or auto
		if seen > 0 and wait < Heist.STIR then
			-- Йети шевелится. Не отпустил: стал снеговиком.
			wait += dt
			h.stir = { kind = seen, e = wait }
			if wait > Heist.TELL and not slapped then
				slapped = true
				if seen == 1 then
					Sound.play("sneeze", 0.6, 1)
				elseif seen == 2 then -- отряхнулся: иней летит с гривы на игрока
					Sound.play("snow_shake", 0.7, 1)
					local head = cast.yeti:node("Head").Position
					for i = 1, 4 do
						Fx.burst(CFrame.new(head + V3(-3 * i + 4, 4, -2)), 16, { color = Color3.new(1, 1, 1), size = 0.9, life = 1.1, speed = 22, spread = 180, gravity = 34 })
					end
				end
			end
			if auto and wait > 0.35 then
				go = false
			end
			if caught == 0 and go and wait > Heist.TELL + 0.22 and wait < Heist.CALM then
				caught = 0.001
				Sound.play("snow_man", 1, 0.8)
			end
			if caught > 0 then
				caught += dt
				go = false
				h.frost = math.min(1, caught / 0.24)
				if wait > Heist.CALM - 0.05 and caught < 1.5 then
					wait = Heist.CALM - 0.05 -- присматривается
				end
			end
		else
			if caught > 0 then
				if caught < 1.9 then
					Sound.play("snow_shake", 1, 0.8)
				end
				caught = math.max(caught, 1.9) + dt
				h.thaw = caught - 1.9
				h.frost = 1 - ease((caught - 1.9) / 0.25)
				go = go and caught > 2.25
				if caught > 2.6 then
					caught = 0
				end
			end
			if seen < #STIRS and h.s > STIRS[seen + 1] then
				seen += 1
				wait = 0
				slapped = false
				Sound.play(if seen == 3 then "creak" elseif seen == 2 then "bo_hum" else "sniff", 0.9, 0.8)
			end
		end
		v += math.clamp((if go then math.min(PACE, 0.5 + 4 * (Heist.NEAR - h.s)) else 0) - v, -dt * 16, dt * 9)
		h.s = math.min(h.s + v * dt, Heist.NEAR)
		h.still = 1 - math.clamp(v / 1.5, 0, 1)
		pressed = false
		if h.s >= Heist.NEAR - 0.02 then
			h.s, v, wait = Heist.NEAR, 0, 0
		end
	elseif h.w < Heist.OUT then
		if h.w <= 0 then
			wait += dt
			h.ready = wait
		end
		if h.w > 0 or pressed or wait > 2.6 or Intro.auto and wait > 0.8 then
			h.w = math.min(h.w + dt, Heist.SWAP)
			cues(SWAP_CUES, h.w)
			h.s = if h.w < Heist.POP then Heist.NEAR else Heist.POPPED
		end
	else
		leave += dt
		h.w, h.out = math.min(h.w + dt, Heist.SWAP), true
		cues(LEAVE_CUES, leave)
		h.s = Heist.POPPED + (Heist.STEAL - Heist.POPPED) * ease(leave / 2.2)
		h.face = math.clamp((leave - 0.9) / 0.95, 0, 1) - math.clamp((leave - HUSH + 0.9) / 0.88, 0, 1)
		h.l = h.face
		h.hush = math.clamp((leave - 1.75) / 0.3, 0, 1) - math.clamp((leave - HUSH + 0.7) / 0.25, 0, 1)
		h.calm = 1 - ease((leave - HUSH + 1) / 1)
	end
	return leave >= HUSH
end
local SNEAK_CAM: { Key } = { -- по пройденному пути
	{ t = 0, p = L0 * V3(1.5, 7, -6), l = L0 * V3(-5, 7.6, 30), f = 62, on = "world" },
	{ t = 7, p = L0 * V3(0.6, 6, 2.6), l = L0 * V3(-7, 6, 26), f = 60, on = "world" },
	{ t = Heist.NEAR, p = L0 * V3(-1.2, 5, 11.4), l = L0 * V3(-9.8, 4.6, 23), f = 57, on = "world" },
}
local SWAP_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-1.2, 5, 11.4), l = L0 * V3(-9.8, 4.6, 23), f = 57, on = "world" },
	{ t = 0.9, p = L0 * V3(-4.4, 3.7, 17.2), l = L0 * V3(-11.8, 3.5, 22.2), f = 50, on = "world" },
	{ t = 1.9, p = L0 * V3(-4, 3.9, 16.4), l = L0 * V3(-11.8, 3.6, 21.6), f = 50, on = "world" },
	{ t = 2.7, p = L0 * V3(-4.8, 4.7, 15.6), l = L0 * V3(-12, 4.7, 19.8), f = 49, on = "world" },
	{ t = 3.3, p = L0 * V3(-6, 4.6, 11.4), l = L0 * V3(-13, 3.4, 20.4), f = 52, on = "world" },
	{ t = 4.05, p = L0 * V3(-5.6, 4.6, 11), l = L0 * V3(-12, 3.6, 21.6), f = 52, on = "world" },
	{ t = Heist.OUT, p = L0 * V3(-3, 5, 9.5), l = L0 * V3(-8.6, 4.6, 24), f = 52, on = "world" },
}
local LEAVE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-3, 5, 9.5), l = L0 * V3(-8.6, 4.6, 24), f = 52, on = "world" },
	{ t = 1.3, p = L0 * V3(-6.4, 4.4, 1), l = L0 * V3(-10.2, 4.4, 16), f = 52, on = "world" },
	{ t = HUSH, p = L0 * V3(-7.2, 4.2, 2), l = L0 * V3(-10.4, 4.4, 16), f = 48, on = "world" },
}
-- 4. Проснулся. История идёт вперёд от q = -12 своим ходом.
local WAKE = { { 0, -12, 1 }, { 4.85, -7.15, 1 } }
local WAKE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-7.2, 4.2, 2), l = L0 * V3(-10.4, 4.4, 16), f = 48, on = "world" },
	{ t = 0.6, p = L0 * V3(-6.4, 5, 12), l = L0 * V3(-6.4, 5.6, 25), f = 46, on = "world" },
	{ t = 1.6, p = L0 * V3(-5.6, 5.4, 11.4), l = L0 * V3(-6, 7, 25), f = 47, on = "world" },
	{ t = 2.4, p = L0 * V3(-15.6, 4.8, 2.6), l = L0 * V3(-5.6, 7, 24), f = 56, on = "world" },
	{ t = 3.3, p = L0 * V3(-15.8, 4.4, 1.6), l = L0 * V3(-5.4, 7.6, 24), f = 57, on = "world" },
	{ t = 4, p = L0 * V3(-17, 4.2, 1), l = L0 * V3(-4.4, 9, 24), f = 64, on = "world" },
	{ t = 4.85, p = L0 * V3(-16.6, 4, -1.6), l = L0 * V3(-4, 9, 24), f = 64, on = "world" },
}
local WAKE_CUES: { Cue } = {
	{ 0.05, "drip", 0.8, 0.4 }, { 0.62, "drip", 1, 1 }, { 1.45, "bo_hum", 1.3, 0.7 }, { 1.95, "splat", 1.1, 0.5 }, { 3.02, "bo_breath", 0.8, 0.8 }, { 3.42, "roar", 0.8, 1, 2.6 }, { 3.5, "bo_hit", 0.8, 0.7 }, { 4, "roar", 0.62, 0.8, 1.6 },
}
-- Название вбивает рёвом: буквы летят на экран и дрожат, пока он ревёт.
local TITLE, HIT = "Race a Yeti", 3.46
local function title(at: number) -- at: секунды от начала пробуждения
	local on = at > HIT and at < HIT + 2.1
	if on and not gui.title then
		gui.title = Ui.title(gui.frame, TITLE, UDim2.fromScale(0.5, 0.8), 94, V2(0.5, 0.5))
		for i, letter in gui.title:GetChildren() do
			if letter:IsA("TextLabel") then
				letter.TextColor3 = if i > 7 then Ui.C.yellow else Ui.WHITE
			end
		end
		gui.big = Ui.scale(gui.title)
	elseif not on and gui.title then
		gui.title:Destroy()
		gui.title = nil
	end
	if on then
		local u, off = math.min((at - HIT) / 0.16, 1), ease((at - HIT - 1.75) / 0.3)
		local fit = math.min(1.5, gui.frame.AbsoluteSize.X / Ui.wide(TITLE, 94) * 0.8)
		gui.big.Scale = fit * (3.4 - 2.4 * u * u + 0.12 * math.sin(math.min((at - HIT - 0.16) * 22, 9.4)) * math.exp(-(at - HIT) * 5) * (if u < 1 then 0 else 1)) * (1 - 0.999 * off)
		local shiver = math.exp(-(at - HIT) * 1.4) * 7
		gui.title.Position = UDim2.new(0.5, math.sin(at * 83) * shiver, 0.8, math.sin(at * 97 + 2) * shiver)
		gui.title.Rotation = math.sin(at * 71) * shiver * 0.18
	end
end
-- 5. Бегство. От пещеры до саней.
local FLEE = { { 0, -7.15, 1 }, { 4.15, -3, 1 } }
local FLEE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-16.6, 4, -1.6), l = L0 * V3(-4, 9, 24), f = 64, on = "world" },
	{ t = 0.4, p = L0 * V3(-6, 3.4, -15), l = L0 * V3(-4, 6, 8), f = 64, on = "world" },
	{ t = 1, p = V3(-9.5, 1.6, 4.5), l = V3(5, 2.6, -2.4), f = 62, r = 0.04, on = "hero" },
	{ t = 1.75, p = V3(-9.5, 1.8, 8), l = V3(6, 5.4, -8.6), f = 66, r = -0.03, on = "hero" },
	{ t = 2.4, p = V3(-10, 2.4, 9.5), l = V3(4, 4, -6), f = 66, on = "hero" },
	{ t = 2.85, p = V3(-12, 0.5, 9), l = V3(3, 1, -4), f = 64, on = "hero" },
	{ t = 3.1, p = V3(-13, 6, -199), l = V3(0, 4.4, -187.4), f = 58, on = "world" },
	{ t = 3.55, p = V3(-14, 5, -204), l = V3(1, 5, -188.4), f = 60, on = "world" },
	{ t = 3.85, p = V3(-15.4, 4, -211), l = V3(4, 7, -190), f = 64, on = "world" },
	{ t = 4.15, p = V3(-15.5, 3.4, -222), l = V3(3, 6, -194), f = 64, on = "world" },
}
local FLEE_CUES: { Cue } = {
	{ 0.15, "step", 1.4, 0.7 }, { 0.32, "step", 1.4, 0.7 }, { 0.48, "step", 1.4, 0.7 }, { 0.62, "snow_throw", 0.9, 0.7 }, { 0.92, "snow_kick", 0.9, 0.8 }, { 1.0, "ride", 1.3, 0.8 }, { 1.5, "bo_gallop", 1, 0.8, 0.6 }, { 1.78, "smash", 0.6, 1, 2.4 }, { 1.84, "bo_hit", 1, 0.8 },
	{ 2.4, "snow_kick", 1, 0.8 }, { 2.42, "boing", 0.9, 0.6 }, { 2.95, "roar", 0.95, 0.8, 0.8 }, { 3.25, "land", 1, 0.9, 0.5 }, { 3.55, "boost", 0.9, 0.9 },
}
local AGAIN_CUES: { Cue } = { { 0.1, "bo_gallop", 1.1, 0.7, 0.5 }, { 0.55, "bo_gallop", 1.1, 0.9, 0.6 }, { 1, "bo_gallop", 1.05, 1, 0.8 }, { 1.45, "bo_gallop", 1, 1, 1 }, { 2.1, "roar", 0.9, 1, 0.6 }, { 2.3, "bo_fly", 0.8, 1 }, { 3.02, "crash", 0.55, 0.7, 0.6 }, { 3.4, "bo_breath", 0.6, 0.9 } }
local DODGE_CUES: { Cue } = { { 0, "lane", 1, 1 }, { 0.02, "nitro", 1, 0.9, 0.4 }, { 0.12, "peep", 1.1, 0.8 }, { 0.4, "bo_hit", 0.9, 1, 2.6 }, { 0.44, "snow_out", 0.8, 1 }, { 0.9, "snow_shake", 0.7, 0.9 }, { 1.45, "roar", 0.95, 0.8 } }
-- 6. Снова хватка. Время вязнет и ждёт, куда свернёт игрок; не нажал, сани уходят сами.
local AGAIN = { { 0, -3, 1 }, { 0.6, -2.3, 1.2 }, { 1.2, -1.6, 1.1 }, { 2.2, -0.45, 0.75 }, { 2.8, -0.12, 0.12 }, { 5.3, -0.01, 0.02 } }
local WAITS = 5.1
local AGAIN_CAM: { Key } = {
	{ t = 0, p = V3(-15.5, 3.4, -22), l = V3(3, 6, 2), f = 64 },
	{ t = 1.1, p = V3(-12, 2.4, -17), l = V3(2, 6.6, 9), f = 66, r = 0.05 },
	{ t = 2.1, p = V3(-19, 3.4, -15), l = V3(3, 11, 5), f = 68, r = -0.04 },
	{ t = 2.9, p = V3(-12, 6.8, -16.4), l = V3(-0.7, 10.8, 2), f = 61 },
	{ t = 5.3, p = V3(-11.4, 6.7, -15.6), l = V3(-0.7, 11, 2), f = 61 },
}
local dodge: { at: number, q: number, from: CFrame, f: number }? = nil
local arrows: Folder? = nil
local DODGE = 1.9 -- столько истории после мига хватки, потом ведёт игрок
-- Стрелки на снегу по обе стороны от саней.
local function mark(on: boolean)
	if on and not arrows then
		local f = Instance.new("Folder")
		f.Parent = cast.folder
		for way = -1, 1, 2 do
			for i = 0, 3 do
				for s = -1, 1, 2 do
					local at = Path.frame(Story.d(0) + 6 + i * 5.4, way * (6 + i * 3.8), 0.25) * A(0, -way * 0.6, 0)
					local bar = Make.part(V3(1.5, 0.12, 5.6), at * CF(s * 1.7, 0, 0) * A(0, s * 0.75, 0), Color3.fromHex("FFC53A"), f)
					bar.CastShadow = false
				end
			end
		end
		arrows = f
	elseif not on and arrows then
		arrows:Destroy()
		arrows = nil
	end
end
-- Камера заезда за санями: сюда приходит последний кадр, поэтому руль перенимается без склейки.
local function chase(q: number): (Vector3, Vector3)
	local tall, away = Party.view(party)
	local x = Story.x(q)
	return V3(x * 0.62, 24 + tall, 29 + away), V3(x * 0.5, 1, -45 + tall * 0.35)
end
local function again(at: number, dt: number): boolean
	local d = dodge
	if not d then
		Intro.q = Kit.clock(AGAIN, at)
		cues(AGAIN_CUES, at)
		if at < 2.3 then
			turned = 0
		end
		mark(at > 2.4)
		if at > 2.4 then
			ask("steer", L.t("l_steer"))
			nudge(at > 3.7)
		end
		if turned ~= 0 or at > WAITS or Intro.auto and at > 3.4 then
			Story.side = if turned ~= 0 then turned else -1
			ask(nil)
			mark(false)
			local cam = Env.camera()
			d = { at = at, q = Intro.q, from = Story.base(Intro.q):ToObjectSpace(cam.CFrame), f = cam.FieldOfView }
			dodge = d
		end
		local root = Story.show(cast, Intro.q)
		shown(root, AGAIN_CAM, at, if at > 3 then 0.4 else 1)
		return false
	end
	-- Время разгоняется от нажатия, камера отъезжает вбок и встаёт за сани.
	local since = at - d.at
	Intro.q = math.min(d.q + (if since < 0.4 then 0.25 * since + 0.75 * since * since / 0.8 else 0.25 * since + 0.75 * (since - 0.2)), DODGE)
	Story.show(cast, Intro.q)
	local q = Intro.q
	cues(DODGE_CUES, q)
	local side = Story.side
	local p1, l1 = chase(q)
	local eye, aim = d.from.Position, d.from.Position + d.from.LookVector * 20
	-- Сани ушли к камере: она отступает дальше вбок, чтобы упряжка не прошла сквозь неё.
	local keysP = if side < 0
		then { { 0, eye }, { 0.16, V3(-25, 11, -24) }, { 0.45, V3(-37, 16, -21) }, { 1.05, V3(-38, 23, 4) }, { DODGE - d.q, p1 } }
		else { { 0, eye }, { 0.2, V3(-20, 13, -27) }, { 0.5, V3(-17, 20, -24) }, { 1.05, V3(-13, 26, 4) }, { DODGE - d.q, p1 } }
	local keysL = { { 0, aim }, { 0.5, V3(side * 9, 4, 8) }, { 1.05, V3(side * 12, 2, 6) }, { DODGE - d.q, l1 } }
	local u = q - d.q
	local base = Story.base(q)
	Kit.camera(base * Kit.track(keysP, u), base * Kit.track(keysL, u), Kit.track({ { 0, d.f }, { 0.6, 66 }, { DODGE - d.q, 60 } }, u), clock, 1 - ease(u / DODGE))
	return q >= DODGE
end

local SCENES: { Scene } = {
	{
		time = 4.6,
		play = function(at)
			Intro.q = Kit.clock(GRAB, at)
			cues(GRAB_CUES, at)
			shown(Story.show(cast, Intro.q), GRAB_CAM, at, if at < 3.2 then 1 else 0.4)
			say(if at > 3.35 then L.t("intro_explain") else nil)
			return false
		end,
	},
	{
		time = 2.75,
		play = function(at)
			Intro.q = Kit.clock(BACK, at)
			cues(BACK_CUES, at)
			shown(Story.show(cast, Intro.q), BACK_CAM, at, 0.4)
			say(nil)
			return false
		end,
	},
	{
		enter = function()
			h = { s = 0, w = 0, l = 0, b = Story.FROM, calm = 1 }
			v, idle, seen, caught, wait, leave = 0, 0, 0, 0, 100, 0
			snored, stepped = Story.FROM, 0
		end,
		play = function(at, dt)
			local done = sneak(at, dt)
			local root = Story.show(cast, Story.FROM, h)
			Story.icicle(cast, if leave > FALLS then leave - FALLS else nil)
			if leave > 0 then
				shown(root, LEAVE_CAM, leave, 0.8)
			elseif h.w > 0 then
				shown(root, SWAP_CAM, h.w, 0.8)
			else
				shown(root, SNEAK_CAM, h.s, 0.8)
			end
			say(if at < 2.2 then L.t("intro_ago") else nil)
			if h.w > 0 then
				ask(nil)
			elseif h.s >= Heist.NEAR then
				ask("tap", L.t("intro_tap"))
			elseif h.stir and wait > 0.12 then
				ask("still", L.t("intro_still"))
			elseif at > 0.35 then
				ask("hold", L.t("intro_sneak"))
			end
			nudge(idle > 4 or h.stir ~= nil or h.s >= Heist.NEAR)
			return done
		end,
	},
	{
		time = 4.85,
		play = function(at)
			Intro.q = Kit.clock(WAKE, at)
			cues(WAKE_CUES, at)
			title(at)
			shown(Story.show(cast, Intro.q), WAKE_CAM, at, 1)
			say(nil)
			return false
		end,
	},
	{
		time = 4.15,
		play = function(at)
			Intro.q = Kit.clock(FLEE, at)
			cues(FLEE_CUES, at)
			title(at + 4.85)
			shown(Story.show(cast, Intro.q), FLEE_CAM, at, 1)
			return false
		end,
	},
	{
		enter = function()
			dodge, turned = nil, 0
		end,
		play = again,
	},
}
Intro.scenes = SCENES

---------------------------------------------------------------------------
-- Вход и ход
---------------------------------------------------------------------------
local function screen()
	local frame = Ui.screen("Film", 40)
	gui.frame = frame
	gui.words = Ui.text(frame, "", UDim2.fromScale(0.5, 0.88), UDim2.fromScale(0.8, 0.09), 44, { over = true, anchor = V2(0.5, 1) })
	gui.skip = Ui.button(frame, L.t("skip"), UDim2.new(1, -20, 1, -5), UDim2.fromOffset(Ui.wide(L.t("skip"), 28) + 64, 58), Ui.C.slate, function()
		Intro.skip()
	end, { anchor = V2(1, 1), px = 28 })
end
-- Строит всё: зовётся под загрузочным экраном.
function Intro.build()
	Camp.film = true
	local hero = Double.cast()
	Camp.far(false)
	TrackView.start(1, true)
	Den.build()
	party = Party.new(Party.parse(TEAM), "sled_husky")
	local reel = Reel.new(party, -4.4, Story.drive, { { Story.TO, function(p: any) -- игрок плюхнулся: сани присели, звери вздрогнули
		p.dipV, p.cower = -11, 0.4
	end }, { Story.GO, function(p: any)
		p.cower = 0
	end }, { Story.JOLT, function(p: any)
		p:bump(0.3, 0.8)
	end } })
	cast = Story.cast(party, reel, hero)
	reel:reach(-2)
	Story.warm(cast)
	screen()
	listen()
	clock, now, t, dodge, turned, pressed = 0, 1, 0, nil, 0, false
	Intro.hold, Story.side = false, -1
	Intro.active = true
end
local function step(to: number)
	now = to
	ask(nil)
	say(nil)
	table.clear(heard)
	local enter = SCENES[to].enter
	if enter then
		enter()
	end
end
function Intro.jump(to: number) -- для съёмки и проверок
	title(0)
	step(to)
	t = 0
end
-- Пропуск: сразу к хватке, где ведёт уже игрок; ещё раз, и сани уворачиваются сами.
function Intro.skip()
	if now < #SCENES then
		h = h or { s = 0, w = 0, l = 0, b = 0, calm = 1 }
		title(0)
		step(#SCENES)
		t = 2.3
	elseif not dodge then
		turned, t = -1, math.max(t, 2.8)
	end
end
-- Конец входа. Возвращает заезду, откуда он начинается: место, скорость, камера.
type Launch = { d: number, x: number, v: number, crew: any, dress: any }
local over: ((Launch) -> ())? = nil
function Intro.play(done: (Launch) -> ())
	Intro.build()
	over = done
	Intro.update(0)
end
local function finish()
	Intro.active = false
	for _, l in links do
		l:Disconnect()
	end
	table.clear(links)
	local reel = cast.reel
	local q = reel:head()
	local launch = { d = Story.d(q), x = Story.x(q), v = Story.speed(q), crew = party, dress = cast.dress }
	party.loot = cast.egg
	cast.egg, cast.dress = nil, nil
	Double.destroy(cast.hero)
	Story.clear(cast)
	Den.clear()
	Camp.film = false
	gui.frame.Parent:Destroy()
	gui, cast, party, hint, arrows, h = {}, nil, nil, nil, nil, nil
	local f = over
	over = nil
	if f then
		f(launch)
	end
end
function Intro.update(dt: number)
	if not Intro.active then
		return
	end
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored, root.CFrame = true, CF(0, -60, 120)
	end
	clock += dt
	t += dt
	while now < #SCENES do
		local long = SCENES[now].time
		if not long or t < long then
			break
		end
		t -= long
		step(now + 1)
	end
	local s = SCENES[now]
	if s.play(math.min(t, s.time or t), dt) then
		if now == #SCENES then
			finish()
			return
		end
		t = 0
		step(now + 1)
	end
	local cam = Env.camera()
	cam.CFrame *= Fx.shakeOffset(dt)
	TrackView.update(math.max(0, Story.d(Intro.q)), clock, dt)
end
function Intro.at(): (number, number, any)
	return now, t, cast
end
function Intro.state(): any
	return h
end

return Intro
