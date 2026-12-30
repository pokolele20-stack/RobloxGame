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
local Face = require(script.Parent.Face)
local Flee = require(script.Parent.IntroFlee)
local Screen = require(script.Parent.IntroScreen)

local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)

local Intro = { active = false }
local V2, V3, CF, A = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local ease = Kit.ease
local TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"

local cast: any = nil
local party: any = nil
local gui: any = {}
local clock, now, t = 0, 1, 0
Intro.q = 0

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
	{ t = 0, p = V3(-12, 2.1, -18.5), l = V3(1.5, 6, 6), f = 65, r = 0.04 },
	{ t = 0.45, p = V3(-10, 1.9, -13), l = V3(2, 6.6, 10), f = 66, r = 0.06 },
	{ t = 1.15, p = V3(-19, 2.6, -14), l = V3(3, 12.5, 5), f = 70, r = -0.05 },
	{ t = 1.7, p = V3(-6.4, 3.6, 0.6), l = V3(0, 1.2, 0), f = 52, r = -0.04, on = "hero" },
	{ t = 2.1, p = V3(-5.6, 2.4, 0.3), l = V3(0.1, 1.2, -0.3), f = 46, r = -0.03, on = "hero" },
	{ t = 2.55, p = V3(-6.2, 1.4, -0.4), l = V3(0.1, 1.4, -0.2), f = 48, r = -0.02, on = "hero" },
	{ t = 3.3, p = V3(-12.3, 6.5, -16.3), l = V3(-0.7, 11.7, 2), f = 58, r = 0 },
	{ t = 4.6, p = V3(-11.3, 6.8, -14.9), l = V3(-0.5, 11.7, 1.8), f = 58, r = 0 },
}
local GRAB_CUES: { Cue } = {
	{ 0.02, "ride", 1, 0.7 }, { 0.02, "bo_gallop", 1.1, 0.8, 0.6 }, { 0.4, "bo_gallop", 1.05, 1, 0.9 }, { 0.85, "yeti_king.roar", 0.9, 1, 0.6 },
	{ 0.95, "bo_fly", 0.8, 1 }, { 1.65, "crash", 0.55, 0.7, 0.8 }, { 1.9, "peep", 0.75, 0.8 }, { 2.2, "bo.breath", 0.6, 1 }, { 2.95, "yeti_king.effort", 0.6, 0.5 },
}
local BACK_CUES: { Cue } = { { 0.05, "rewind", 1, 1 } }
-- 2. Отмотка. Та же история назад, до спящего йети.
local BACK = { { 0, 0, 0 }, { 0.3, -0.2, -1.5 }, { 0.8, -2.3, -6 }, { 1.45, -6.9, -7.8 }, { 2.15, -13, -9 }, { 2.8, Story.FROM, 0 } }
local L0 = Den.LAIR
local BACK_CAM: { Key } = {
	{ t = 0, p = Story.base(0) * V3(-11.3, 6.8, -14.9), l = Story.base(0) * V3(-0.5, 11.7, 1.8), f = 58, on = "world" },
	{ t = 0.35, p = Story.base(0) * V3(-26, 11, -18), l = Story.base(0) * V3(3, 9, 12), f = 61, on = "world" },
	{ t = 0.8, p = V3(-24, 17, -258), l = V3(6, 8, -190), f = 68, r = -0.06, on = "world" },
	{ t = 1.05, p = V3(-14, 30, -214), l = V3(34, 8, -178), f = 70, r = -0.06, on = "world" },
	{ t = 1.35, p = V3(16, 22, -180), l = V3(60, 7, -172), f = 70, r = -0.05, on = "world" },
	{ t = 1.75, p = L0 * V3(2, 13, -46), l = L0 * V3(0, 10, 10), f = 68, on = "world" },
	{ t = 2.2, p = L0 * V3(2, 8.6, -18), l = L0 * V3(-3, 8.4, 26), f = 64, on = "world" },
	{ t = 2.8, p = L0 * V3(1.5, 7, -6), l = L0 * V3(-5, 7.6, 30), f = 62, on = "world" },
}
local function shown(root: CFrame, keys: { Key }, at: number, hand: number)
	film(keys, at, Story.base(Intro.q), root, hand)
	local cam = Env.camera()
	Den.light(ease((L0:PointToObjectSpace(cam.CFrame.Position).Z + 16) / 14) * (if (L0:PointToObjectSpace(cam.CFrame.Position) * V3(1, 1, 0)).Magnitude < 40 then 1 else 0))
end
local white, skipping, fast = 0, false, false -- пропуск: насколько закрыто облаком, fast: мотает до погони
-- Звуки и удары сцены: { когда, имя, тон, громкость, тряска }. Играют, когда часы сцены проходят через них.
type Cue = { any }
local heard: { [any]: number } = {}
local function cues(list: { Cue }, at: number)
	local was = heard[list] or -1e9
	heard[list] = at
	if fast then
		return
	end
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
local say = Screen.words

-- 3. Кража. Крадётся сам: на шорохи замирает, один раз не успевает и притворяется снеговиком.
local STIRS, PACE, SNOWED = { 2.2, 5.2 }, 5.4, 2 -- SNOWED: на каком шорохе его засыпает
local h: any = nil -- состояние кражи для IntroHeist
local v, seen, caught, wait, leave = 0, 0, 0, 0, 0
local SWAP_CUES: { Cue } = {
	{ 0.75, "creak", 1.5, 0.35 }, { 1.15, "creak", 1.2, 0.45 }, { Heist.POP, "boing", 1.2, 0.6 }, { 1.7, "peep", 1.1, 0.35 }, { 1.9, "sniff", 0.8, 0.5 }, { 2.45, "snow_hit", 0.7, 0.5, 0.1 }, { 2.9, "snow_kick", 0.95, 0.7 },
	{ Heist.CATCH, "snow_hit", 0.8, 0.7, 0.15 }, { 3.9, "bo.hum", 1.1, 0.7 },
}
local LEAVE_CUES: { Cue } = { { 0.15, "bo.breath", 0.7, 0.8 }, { 1.4, "peep", 1, 0.7 }, { 1.05, "creak", 1.7, 0.4 }, { 1.05 + 0.92, "ice", 1.1, 0.8, 0.35 } }
local snored, stepped, slapped = 0, 0, false
local HUSH, FALLS = 2.8, 1.05 -- уходит, оборачивается, палец к губам; FALLS: срывается сосулька
local function sneak(at: number, dt: number): boolean
	h.b += dt
	if h.calm > 0.5 and h.b > snored and not h.stir then -- храпит в такт груди
		snored = h.b + 3.4
		Sound.play("doze.snore", 1, 0.55)
	end
	if math.floor(h.s / 1.3) ~= stepped then
		stepped = math.floor(h.s / 1.3)
		Sound.play("step", 1.5, 0.3)
	end
	h.stir, h.frost, h.thaw, h.fell, h.still = nil, 0, 0, 0, math.max(0, (h.still or 0) - dt * 3)
	if h.w <= 0 and h.s < Heist.NEAR - 0.02 then
		local go = at > 0.5
		if seen > 0 and wait < Heist.STIR then
			-- Йети шевелится.
			wait += dt
			h.stir = { kind = seen, e = wait }
			if wait > Heist.TELL and not slapped then
				slapped = true
				if seen == 1 then
					Sound.play("bo.breath", 1.15, 1)
					Fx.burst(Kit.on(cast.yeti, "Head", Story.NOSE + V3(0, -3.2, -2.4)) * CFrame.Angles(-1.8, 0, 0), 14, { color = Color3.new(1, 1, 1), size = 1.6, life = 0.9, speed = 13, spread = 24, smoke = true, drag = 2 })
				else -- повернул голову: с гривы сыплется иней
					Sound.play("snow_shake", 0.8, 0.6)
					local head = cast.yeti:node("Head").Position
					for i = 1, 3 do
						Fx.burst(CFrame.new(head + V3(-3 * i + 4, 4, -2)), 7, { color = Color3.new(1, 1, 1), size = 0.6, life = 1, speed = 7, spread = 180, gravity = 30 })
					end
				end
			end
			if seen ~= SNOWED and wait > 0.35 and wait < Heist.CALM + 0.2 then
				go = false
			end
			if caught == 0 and go and wait > Heist.TELL + 0.22 and wait < Heist.CALM then
				caught = 0.001
				Sound.play("snow_man", 1, 0.8)
			end
			if caught > 0 then
				local was = caught
				caught += dt
				go = false
				h.fell, h.frost = caught, ease((caught - 0.42) / 0.16)
				if was < 0.56 and caught >= 0.56 or was < 0.74 and caught >= 0.74 then
					Sound.play("snow_hit", if was < 0.56 then 0.8 else 1.1, 0.8)
					Fx.shake(0.4)
				end
				if wait > Heist.CALM - 0.05 and caught < 1.3 then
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
				Sound.play(if seen == 2 then "bo.hum" else "sniff", 0.9, 0.8)
			end
		end
		v += math.clamp((if go then math.min(if h.stir and caught == 0 then PACE * 0.45 else PACE, 0.5 + 4 * (Heist.NEAR - h.s)) else 0) - v, -dt * 16, dt * 9)
		h.s = math.min(h.s + v * dt, Heist.NEAR)
		h.still = 1 - math.clamp(v / 1.5, 0, 1)
		if h.s >= Heist.NEAR - 0.02 then
			h.s, v, wait = Heist.NEAR, 0, 0
		end
	elseif h.w < Heist.OUT then
		if h.w <= 0 then
			wait += dt
			h.ready = wait
		end
		if h.w > 0 or wait > 0.45 then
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
		h.hush = math.clamp((leave - 1.7) / 0.38, 0, 1) - math.clamp((leave - HUSH + 0.7) / 0.36, 0, 1)
		h.calm = 1 - ease((leave - HUSH + 1) / 1)
	end
	return leave >= HUSH
end
local SNEAK_CAM: { Key } = { -- по пройденному пути
	{ t = 0, p = L0 * V3(1.5, 7, -6), l = L0 * V3(-5, 7.6, 30), f = 62, on = "world" },
	{ t = 7, p = L0 * V3(0.6, 6, 2.6), l = L0 * V3(-7, 6, 26), f = 60, on = "world" },
	{ t = Heist.NEAR, p = L0 * V3(-1.4, 6.6, 11.2), l = L0 * V3(-10, 3.9, 23), f = 57, on = "world" },
}
local SWAP_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-1.4, 6.6, 11.2), l = L0 * V3(-10, 3.9, 23), f = 57, on = "world" },
	{ t = 0.9, p = L0 * V3(-3.8, 8.4, 14.8), l = L0 * V3(-11.8, 2.7, 21.6), f = 49, on = "world" },
	{ t = 1.6, p = L0 * V3(-3.4, 8.2, 14), l = L0 * V3(-11.2, 2.8, 21), f = 52, on = "world" },
	{ t = 2.6, p = L0 * V3(-3, 6.4, 13.2), l = L0 * V3(-10.6, 3, 21.4), f = 55, on = "world" },
	{ t = Heist.OUT, p = L0 * V3(-3.4, 5.6, 12), l = L0 * V3(-10, 3.8, 22), f = 55, on = "world" },
}
local LEAVE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-3.4, 5.6, 12), l = L0 * V3(-10, 3.8, 22), f = 55, on = "world" },
	{ t = 1.3, p = L0 * V3(-6.4, 4.4, 1), l = L0 * V3(-10.2, 4.4, 16), f = 52, on = "world" },
	{ t = HUSH, p = L0 * V3(-7.2, 4.2, 2), l = L0 * V3(-10.4, 4.4, 16), f = 48, on = "world" },
}
-- 4. Проснулся. История идёт вперёд от q = -13.6 своим ходом.
local WAKE = { { 0, -13.6, 1 }, { 4.85, Flee.START, 1 } }
local WAKE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-7.2, 4.2, 2), l = L0 * V3(-10.4, 4.4, 16), f = 48, on = "world" },
	{ t = 0.6, p = L0 * V3(-6.4, 5, 12), l = L0 * V3(-6.4, 5.6, 25), f = 46, on = "world" },
	{ t = 1.6, p = L0 * V3(-5.6, 5.4, 11.4), l = L0 * V3(-6, 7, 25), f = 47, on = "world" },
	{ t = 2.4, p = L0 * V3(-15.6, 4.8, 2.6), l = L0 * V3(-5.6, 7, 24), f = 56, on = "world" },
	{ t = 3.3, p = L0 * V3(-15.6, 4.2, 1), l = L0 * V3(-5.4, 7.6, 24), f = 58, on = "world" },
	-- Рёв гонит камеру назад вместе с игроком: он едет на неё спиной.
	{ t = 4, p = L0 * V3(-12.6, 3, -6), l = L0 * V3(-6, 7, 20), f = 63, on = "world" },
	{ t = 4.85, p = L0 * V3(-6.4, 1.9, -16.5), l = L0 * V3(-6.4, 5, 8), f = 62, on = "world" },
}
local WAKE_CUES: { Cue } = {
	{ 0.05, "drip", 0.8, 0.4 }, { 0.62, "drip", 1, 1 }, { 1.45, "bo.hum", 1.3, 0.7 }, { 1.95, "splat", 1.1, 0.5 }, { 3.02, "bo.breath", 0.8, 0.8 }, { 3.42, "yeti_king.roar", 0.8, 1, 2.6 }, { 3.5, "bo_hit", 0.8, 0.7 }, { 4, "yeti_king.roar", 0.62, 0.8, 1.6 },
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
-- Прыжок в сани чуть вязнет: это главный миг.
local FLEE = { { 0, Flee.START, 1 }, { 4.2, -4.55, 1 }, { 4.42, -4.38, 0.55 }, { 4.88, -4.08, 0.72 }, { 5.12, -3.87, 1 }, { 5.99, -3, 1 } }
local FLEE_CAM: { Key } = {
	{ t = 0, p = L0 * V3(-6.4, 1.9, -16.5), l = L0 * V3(-6.4, 5, 8), f = 62, on = "world" },
	{ t = 0.7, p = V3(-9.5, 0.2, 7.5), l = V3(4, 1.6, -3), f = 60, r = 0.03, on = "hero" },
	{ t = 1.4, p = V3(-9.5, -0.6, 6), l = V3(4, 1.2, -1.5), f = 60, r = 0.04, on = "hero" },
	{ t = 2.2, p = V3(-9.5, -0.8, 5.5), l = V3(5, 2.2, -1), f = 63, r = -0.02, on = "hero" },
	{ t = 2.9, p = V3(-9.5, -0.6, 4.5), l = V3(5, 2, -0.5), f = 64, r = -0.04, on = "hero" },
	{ t = 3.5, p = V3(-11.5, -0.4, 1), l = V3(5, 1.6, 0.5), f = 62, on = "hero" },
	{ t = 3.9, p = V3(-14.5, 0.2, -2.5), l = V3(5, 1.4, 0.5), f = 60, on = "hero" },
	-- Камера успевает к саням раньше него: летит на неё, лапа бьёт у него за спиной, сани ждут слева.
	{ t = 4.25, p = V3(0.6, 3.2, -177.4), l = V3(15.6, 5, -176.8), f = 57, r = -0.03, on = "world" },
	{ t = 4.55, p = V3(-0.4, 2.7, -177), l = V3(13.6, 6.4, -181.4), f = 51, r = -0.05, on = "world" },
	{ t = 4.8, p = V3(-3, 3.3, -178.8), l = V3(11, 6.4, -185), f = 52, r = -0.03, on = "world" },
	{ t = 5.04, p = V3(-7.6, 4.9, -184.4), l = V3(7.8, 5.4, -187.8), f = 56, on = "world" },
	{ t = 5.3, p = V3(-11, 6, -192), l = V3(4.6, 4.8, -189), f = 60, on = "world" },
	{ t = 5.99, p = Story.base(-3) * V3(-15.5, 3.4, -22), l = Story.base(-3) * V3(3, 6, 2), f = 64, on = "world" }, -- первый ключ AGAIN_CAM
	{ t = 6.34, p = Story.base(-2.65) * V3(-14.8, 3.2, -21), l = Story.base(-2.65) * V3(2.8, 6.1, 3.6), f = 64.4, on = "world" }, -- за концом сцены: камера не тормозит на стыке
}
local FLEE_CUES: { Cue } = {
	{ 0.12, "snow_kick", 1.4, 0.5 }, { 1.13, "snow_throw", 1.3, 0.5 }, { 1.3, "bo_gallop", 1, 0.7, 0.5 }, { 2.04, "bo_hit", 0.7, 1, 1.4 }, { 2.3, "yeti_king.roar", 1.05, 0.9, 0.8 }, { 2.5, "creak", 0.7, 0.8 },
	{ 2.9, "smash", 0.6, 1, 2.2 }, { 2.92, "snow_hit", 1.2, 0.7 }, { 3.35, "bo_gallop", 1.05, 0.8, 0.6 }, { 3.8, "bo_gallop", 1.05, 1, 0.9 }, { 4.28, "boing", 0.9, 0.5 }, { 4.4, "bo_hit", 0.8, 0.9, 1.4 }, { 4.42, "bo_fly", 0.9, 0.7 }, { 5.09, "land", 0.9, 1, 1 }, { 5.12, "crash", 1.1, 0.5 }, { 5.42, "boost", 0.9, 0.9 }, { 5.6, "yeti_king.roar", 0.95, 0.7 },
}
for i, step in Flee.steps do -- каждый шаг слышно
	local at = step.a - Flee.START
	if at > 0.05 and i < #Flee.steps then
		table.insert(FLEE_CUES, { at, "step", 1.5 - 0.15 * math.clamp(at, 0, 2) + 0.06 * step.side, if step.slip > 0.4 then 0.45 else 0.75 })
	end
end
local AGAIN_CUES: { Cue } = { { 0.1, "bo_gallop", 1.1, 0.7, 0.5 }, { 0.55, "bo_gallop", 1.1, 0.9, 0.6 }, { 1, "bo_gallop", 1.05, 1, 0.8 }, { 1.45, "bo_gallop", 1, 1, 1 }, { 2.1, "yeti_king.roar", 0.9, 1, 0.6 }, { 2.3, "bo_fly", 0.8, 1 }, { 3.02, "crash", 0.55, 0.7, 0.6 }, { 3.4, "bo.breath", 0.6, 0.9 } }
local DODGE_CUES: { Cue } = { { 0.03, "creak", 1.4, 0.7 }, { 0.17, "boing", 0.8, 0.7 }, { 0.24, "peep", 1.1, 0.8 }, { Story.HIT, "land", 0.8, 1, 1.6 }, { Story.HIT + 0.01, "crash", 0.9, 0.6 }, { 0.43, "lane", 1, 1 }, { 0.45, "nitro", 1, 0.8 }, { 0.56, "bo_hit", 0.9, 1, 2.6 }, { 0.6, "snow_out", 0.8, 1 }, { Story.SLAM, "land", 1.1, 0.9, 0.8 }, { 1.1, "snow_shake", 0.7, 0.9 }, { 1.45, "yeti_king.roar", 0.95, 0.8 } }
-- 6. Снова хватка, теперь до конца: время вязнет, он висит на когте, и сани уходят из-под лапы.
local AGAIN = { { 0, -3, 1 }, { 0.6, -2.3, 1.2 }, { 1.2, -1.6, 1.1 }, { 2.2, -0.45, 0.75 }, { 2.8, -0.12, 0.12 }, { 5.3, -0.01, 0.02 } }
local SLIP = 3.3 -- шарф поехал с когтя
local AGAIN_CAM: { Key } = {
	{ t = 0, p = V3(-15.5, 3.4, -22), l = V3(3, 6, 2), f = 64 },
	{ t = 1.1, p = V3(-12, 2.4, -17), l = V3(2, 6.6, 9), f = 66, r = 0.05 },
	{ t = 2.1, p = V3(-19, 3.4, -15), l = V3(3, 11, 5), f = 68, r = -0.04 },
	{ t = 2.9, p = V3(-12, 6.8, -16.4), l = V3(-0.7, 10.8, 2), f = 61 },
	{ t = 5.3, p = V3(-11.4, 6.7, -15.6), l = V3(-0.7, 11, 2), f = 61 },
}
local dodge: { at: number, q: number, from: CFrame, f: number }? = nil
local DODGE = 1.9 -- столько истории после мига хватки, потом ведёт игрок
-- Камера заезда за санями: сюда приходит последний кадр, поэтому руль перенимается без склейки.
local function chase(q: number): (Vector3, Vector3)
	local tall, away = Party.view(party)
	local x = Story.x(q)
	return V3(x * 0.62, 24 + tall, 29 + away), V3(x * 0.5, 1, -45 + tall * 0.35)
end
local function again(at: number, dt: number): boolean
	local d = dodge
	-- Время стоит, а он нет: качается на когте и дрыгает ногами.
	local dangle = cast.dangle
	dangle.t += dt
	dangle.a = if d then math.max(0, dangle.a - dt * 3) else 0.9 * ease((at - 2.5) / 0.5)
	if not d then
		Intro.q = Kit.clock(AGAIN, at)
		cues(AGAIN_CUES, at)
		if at > SLIP then
			local cam = Env.camera()
			d = { at = at, q = Intro.q, from = Story.base(Intro.q):ToObjectSpace(cam.CFrame), f = cam.FieldOfView }
			dodge = d
		end
		local root = Story.show(cast, Intro.q)
		shown(root, AGAIN_CAM, at, if at > 3 then 0.4 else 1)
		return false
	end
	-- Вязнет только отрыв: шарф натянулся и размотался. Падает и бьётся о борт уже в полную скорость.
	Intro.q = Kit.clock({ { 0, d.q, 0.1 }, { 0.35, 0.02, 0.25 }, { 0.95, 0.19, 0.4 }, { 1.2, Story.HIT - 0.03, 1 }, { 1.23 + DODGE - Story.HIT, DODGE, 1 } }, at - d.at)
	Story.show(cast, Intro.q)
	local q = Intro.q
	cues(DODGE_CUES, q)
	local side = Story.side
	local p1, l1 = chase(q)
	local eye, aim = d.from.Position, d.from.Position + d.from.LookVector * 20
	-- Сани ушли к камере: она отступает дальше вбок, чтобы упряжка не прошла сквозь неё.
	-- До удара камера смотрит на него самого, потом сани уходят на неё, и она отступает.
	local hit = Story.HIT - d.q
	local keysP = { { 0, eye }, { hit * 0.6, V3(-12, 6.4, -14) }, { hit, V3(-14, 6.5, -13) }, { hit + 0.15, V3(-22, 6.8, -11) }, { hit + 0.35, V3(-33, 7.5, -8) }, { hit + 0.65, V3(-35, 10, -4) }, { hit + 1.05, V3(-31, 20, 11) }, { DODGE - d.q, p1 } }
	local keysL = { { 0, aim }, { hit * 0.6, V3(0.8, 7.5, -0.4) }, { hit, V3(side * 1.6, 4.8, -0.6) }, { hit + 0.15, V3(side * 6.5, 4.6, -0.4) }, { hit + 0.35, V3(side * 15, 4.4, 0) }, { hit + 0.8, V3(side * 17.5, 3.6, 0) }, { DODGE - d.q, l1 } }
	local u = q - d.q
	local base = Story.base(q)
	Kit.camera(base * Kit.track(keysP, u), base * Kit.track(keysL, u), Kit.track({ { 0, d.f }, { hit, 50 }, { hit + 0.35, 64 }, { DODGE - d.q, 60 } }, u), clock, 1 - ease(u / DODGE))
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
		time = 2.8,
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
			v, seen, caught, wait, leave = 0, 0, 0, 100, 0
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
		time = 5.99,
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
			dodge = nil
		end,
		play = again,
	},
}
Intro.scenes = SCENES
local VIEWS: { { any } } = { { BACK, BACK_CAM, 0.8 }, { BACK, BACK_CAM, 1.35 }, { BACK, BACK_CAM, 2.2 }, { WAKE, WAKE_CAM, 1.6 }, { WAKE, WAKE_CAM, 4 }, { FLEE, FLEE_CAM, 0.7 }, { FLEE, FLEE_CAM, 2.2 }, { FLEE, FLEE_CAM, 3.5 }, { FLEE, FLEE_CAM, 4.5 }, { FLEE, FLEE_CAM, 5.3 }, { GRAB, GRAB_CAM, 1.9 }, { GRAB, GRAB_CAM, 3.3 }, { GRAB, GRAB_CAM, 0 } }
local view, held, waiting = 1, 0, false
local function rehearse()
	local one = VIEWS[view]
	if one then
		Intro.q = Kit.clock(one[1], one[3])
		shown(Story.show(cast, Intro.q), one[2], one[3], 0)
		held += 1
		if held >= 4 then
			view, held = view + 1, 0
		end
	end
end

---------------------------------------------------------------------------
-- Вход и ход
---------------------------------------------------------------------------
-- Строит всё: зовётся под загрузочным экраном. under: часы стоят, пока экран не открылся.
function Intro.build(under: boolean?)
	Camp.film = true
	local hero = Double.cast()
	Camp.far(false)
	TrackView.start(1, true)
	Den.build()
	party = Party.new(Party.parse(TEAM), "sled_husky")
	local function drive(q: number)
		party.yaw, party.pitch, party.bank = Story.sway(q)
		return Story.drive(q)
	end
	for _, p in party.pets do
		p.x = Story.x(-9)
	end
	-- Удар бежит от саней по постромкам: звери приседают и дёргаются.
	local function jerk(dip: number, cower: number): (any) -> ()
		return function(p)
			p.dipV, p.cower, p.tug = dip, cower, 0
		end
	end
	local reel = Reel.new(party, -6.4, drive, { { Story.TO, jerk(-16, 0.5) }, { Story.GO, function(p: any)
		p.cower, p.tug = 0, 0
	end }, { Story.JOLT, function(p: any)
		p:bump(0.3, 0.8)
	end }, { Story.HIT, jerk(-15, 0.45) }, { Story.HIT + 0.3, function(p: any)
		p.cower = 0
	end }, { Story.SLAM, jerk(-10, 0) } })
	cast = Story.cast(party, reel, hero)
	reel:reach(-1 / 30) -- вся хватка записана под загрузкой: в самой дорогой сцене упряжка только читается
	Story.warm(cast)
	gui.frame = Screen.open(function()
		Intro.skip()
	end)
	clock, now, t, dodge = 0, 1, 0, nil
	white, skipping, fast = 0, false, false
	Story.side = -1
	view, waiting = 1, under == true
	Intro.active = true
end
local function step(to: number)
	now = to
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
-- Пропуск: снежное облако закрывает экран, за ним сани оказываются уже в погоне.
function Intro.skip()
	skipping = true
end
-- Показывает по кадру из каждой сцены, пока закрыт экран загрузки: краски и сетки попадают в память раньше, чем их увидят.
function Intro.rehearse()
	while Intro.active and view <= #VIEWS do
		task.wait()
	end
end
-- Конец входа. Возвращает заезду, откуда он начинается: место, скорость, камера.
type Launch = { d: number, x: number, v: number, crew: any, dress: any, beast: { lead: number, x: number } }
local over: ((Launch) -> ())? = nil
function Intro.play(done: (Launch) -> ())
	if not Intro.active then
		Intro.build()
	end
	waiting = false
	over = done
	Intro.update(0)
end
local function finish()
	Intro.active = false
	local char = Env.player.Character
	local body = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if body then
		body.Anchored = false
	end
	local reel = cast.reel
	local q = reel:head()
	local launch: Launch = { d = Story.d(q), x = Story.x(q), v = Story.speed(q), crew = party, dress = cast.dress, beast = { lead = Story.d(q) - Story.yetiAt(q) - 4, x = 0 } }
	party.loot = cast.egg
	cast.egg, cast.dress = nil, nil
	Double.destroy(cast.hero)
	Story.clear(cast)
	Den.clear()
	Camp.film = false
	Screen.close()
	gui, cast, party, h = {}, nil, nil, nil
	local f = over
	over = nil
	if f then
		f(launch)
	end
end
-- Лицо героя: с какого мига какое настроение.
local MOOD: { { any } } = {
	{ -99, "worry" }, { Flee.START - 1.2, "scream" }, { Flee.START + 0.3, "effort" }, { -7.1, "firm" }, { -6.85, "scream" }, { -6.02, "shock" }, { -5.7, "effort" }, { -5.2, "scream" }, { Flee.TO, "oof" }, { -3.45, "effort" },
	{ -2.6, "scared" }, { -2.15, "grin" }, { -1.6, "scream" }, { Story.HIT, "oof" }, { 0.6, "effort" }, { 1.3, "scared" }, { 1.8, "cheer" },
}
local function mood(q: number): string
	local out = MOOD[1][2]
	for _, m in MOOD do
		if q >= m[1] then
			out = m[2]
		end
	end
	return out
end
function Intro.update(dt: number)
	Kit.dt = dt
	if cast then
		Face.set(cast.hero, mood(Intro.q))
	end
	Face.update(dt)
	if not Intro.active then
		return
	end
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored, root.CFrame = true, CF(0, -60, 120)
	end
	if waiting then
		rehearse()
		return
	end
	clock += dt
	if skipping then
		white = math.min(1, white + dt / 0.3)
		Screen.white(ease(white))
		if white == 1 and not fast then
			fast = true
			if not dodge then
				h = nil
				title(0)
				step(#SCENES)
				t = SLIP + 0.01
			end
		elseif fast then
			dt = 0.1 -- за облаком погоня догоняет себя за несколько кадров
		end
	end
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
