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
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Kit = require(script.Parent.IntroKit)
local Den = require(script.Parent.IntroDen)
local Reel = require(script.Parent.IntroReel)
local Story = require(script.Parent.IntroStory)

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
type Scene = { time: number, enter: (() -> ())?, play: (t: number, dt: number) -> () }

-- 1. Хватка. Полный ход, прыжок, время вязнет и встаёт.
local GRAB = { { 0, -2.6, 1 }, { 1.7, -0.9, 1 }, { 2.3, -0.42, 0.55 }, { 3, -0.2, 0.2 }, { 3.9, -0.03, 0.14 }, { 4.3, 0, 0 } }
local GRAB_CAM: { Key } = {
	{ t = 0, p = V3(-17, 3, -62), l = V3(0, 5, -20), f = 62, r = 0 },
	{ t = 0.75, p = V3(-15, 2.4, -30), l = V3(1, 5, 0), f = 64, r = 0.03 },
	{ t = 1.45, p = V3(-10, 1.9, -13), l = V3(2, 6.6, 10), f = 66, r = 0.06 },
	{ t = 2.3, p = V3(-19, 2.6, -14), l = V3(3, 12.5, 5), f = 70, r = -0.05 },
	{ t = 3.1, p = V3(-4.6, 1.3, -4.4), l = V3(0, 1.3, 0), f = 44, r = -0.03, on = "hero" },
	{ t = 3.65, p = V3(-4.3, 1.4, -4.5), l = V3(-0.1, 1.6, 0), f = 46, r = -0.02, on = "hero" },
	{ t = 4.4, p = V3(-14, 5.4, -12.4), l = V3(0.6, 9.4, 2.4), f = 58, r = 0 },
	{ t = 5.7, p = V3(-15.2, 5.6, -13.5), l = V3(0.6, 9.4, 2.4), f = 58, r = 0 },
}
-- 2. Отмотка. Та же история назад, до спящего йети.
local BACK = { { 0, 0, 0 }, { 0.3, -0.2, -1.5 }, { 0.8, -2.2, -5.5 }, { 1.4, -6, -7 }, { 2.1, -12, -8.5 }, { 2.7, Story.FROM, 0 } }
local L0 = Den.LAIR
local BACK_CAM: { Key } = {
	{ t = 0, p = Story.base(0) * V3(-15.2, 5.6, -13.5), l = Story.base(0) * V3(0.6, 9.4, 2.4), f = 58, on = "world" },
	{ t = 0.35, p = Story.base(0) * V3(-25, 9, -14), l = Story.base(0) * V3(3, 9, 12), f = 58, on = "world" },
	{ t = 0.85, p = V3(-20, 15, -262), l = V3(8, 8, -190), f = 68, r = -0.06, on = "world" },
	{ t = 1.3, p = V3(16, 18, -178), l = V3(60, 7, -172), f = 70, r = -0.05, on = "world" },
	{ t = 1.75, p = L0 * V3(2, 13, -46), l = L0 * V3(0, 10, 10), f = 68, on = "world" },
	{ t = 2.2, p = L0 * V3(5, 8.6, -16), l = L0 * V3(-1, 8.6, 26), f = 64, on = "world" },
	{ t = 2.75, p = L0 * V3(5.5, 7, -3), l = L0 * V3(-1.5, 8.4, 30), f = 62, on = "world" },
}
local function shown(root: CFrame, keys: { Key }, at: number, hand: number)
	film(keys, at, Story.base(Intro.q), root, hand)
	local cam = Env.camera()
	Den.light(ease((L0:PointToObjectSpace(cam.CFrame.Position).Z + 16) / 14) * (if (L0:PointToObjectSpace(cam.CFrame.Position) * V3(1, 1, 0)).Magnitude < 40 then 1 else 0))
end
local function say(text: string?)
	gui.words.Text = text or ""
end

local SCENES: { Scene } = {
	{
		time = 5.7,
		play = function(at)
			Intro.q = Kit.clock(GRAB, at)
			shown(Story.show(cast, Intro.q), GRAB_CAM, at, if at < 4.3 then 1 else 0.4)
			say(if at > 4.45 then L.t("intro_explain") else nil)
		end,
	},
	{
		time = 2.75,
		play = function(at)
			Intro.q = Kit.clock(BACK, at)
			shown(Story.show(cast, Intro.q), BACK_CAM, at, 0.4)
			say(nil)
		end,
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
	local reel = Reel.new(party, -4.4, Story.drive, { { Story.JOLT, function(p: any)
		p:bump(0.3, 0.8)
	end } })
	cast = Story.cast(party, reel, hero)
	reel:reach(-2)
	Story.warm(cast)
	screen()
	clock, now, t = 0, 1, 0
	Intro.active = true
end
function Intro.skip()
	t = 0
	now = #SCENES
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
	while now < #SCENES and t >= SCENES[now].time do
		t -= SCENES[now].time
		now += 1
	end
	local s = SCENES[now]
	s.play(math.min(t, s.time), dt)
	TrackView.update(math.max(0, Story.d(Intro.q)), clock, dt)
end
function Intro.at(): (number, number, any)
	return now, t, cast
end

return Intro
