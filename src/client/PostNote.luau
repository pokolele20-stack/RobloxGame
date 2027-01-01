--!strict
-- «Ивент начался»: камера сама летит от игрока к моржу, он вылезает из-под снега и машет, рядом встают яйцо, питомцы и остаток.
-- Само выходит в лагере раз в день, пока яйца есть и своё не забрано. «К моржу» включает стрелки (PostView.go), крестик просто возвращает камеру.
-- Всё идёт по часам окна (update). Пока оно открыто, персонаж стоит, кнопок лагеря нет.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Rules = require(Shared:WaitForChild("Post"))
local Build = require(script.Parent.Build)
local Deal = require(script.Parent.Deal)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local PostView = require(script.Parent.PostView)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

local Note = {}
local V2, V3, CF = Vector2.new, Vector3.new, CFrame.new
local C, LEFT, MID = Ui.C, Enum.TextXAlignment.Left, V2(0.5, 0.5)
local tan, rad = math.tan, math.rad
local AT = Rules.AT
local FOV, SPOT = 43, 0.3 -- где морж стоит по ширине экрана, справа от него слова
local EYE, FACE = AT * V3(-28, 6, -36), AT * V3(0, 10.2, 0)
local WAKE = 0.72 -- на какой доле полёта морж просыпается
local BURST = 1.06 -- через столько после этого он вылетает из сугроба, тогда же падает печать
local BACK = 0.75

local layer: Frame
local sheet: any = nil

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end
-- Полёт между камерой игрока и моржом: сразу вверх, над воротами лагеря, и вниз. w: доля пути.
function Note.path(a: CFrame, b: CFrame, w: number, arc: number): CFrame
	return CF(V3(0, arc * math.sin(math.pi * w ^ 0.6), 0)) * a:Lerp(b, w)
end
-- Кадр у моржа: он слева на любом экране.
local function shot(): CFrame
	local view = Env.view()
	return CFrame.lookAt(EYE, FACE) * CFrame.Angles(0, -math.atan((0.5 - SPOT) * 2 * tan(rad(FOV / 2)) * view.X / view.Y), 0)
end

local function build(post: any): any
	local size, view = layer.Size, Env.view()
	local W, H = view.X * size.X.Scale, view.Y * size.Y.Scale -- в точках окна
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "PostNote", true
	local x = W * 0.56
	local w = math.min(600, W - x - 44)
	local high = w / 4 -- плита с питомцами
	local y = H / 2 - (398 + high) / 2
	local self: any = { root = root, t = 0, parts = {}, pets = {} }
	local function part(o: GuiObject, at: number, from: Vector2?, note: { any }?, scale: UIScale?)
		local s = scale or Ui.scale(o)
		s.Scale = 0
		table.insert(self.parts, { o = o, s = s, at = at, from = from, to = o.Position, note = note })
	end
	local tag = Ui.tag(root, L.t(if post.seen then "post_on" else "post_new"), UDim2.fromOffset(x, y + 28), 34, C.yellow, V2(0, 0.5), -3)
	tag.Name = "Tag"
	self.tag, self.tagScale = tag, Ui.scale(tag)
	self.tagScale.Scale = 0
	local name = L.t("post_big")
	local big = Ui.fitpx(name, w, 90, true)
	part((Ui.title(root, name, UDim2.fromOffset(x, y + 74), big)), 0.1, V2(120, 0))
	local plate = Ui.panel(root, UDim2.fromOffset(x + w / 2, y + 178 + high / 2), UDim2.fromOffset(w, high), C.violet, MID, "card")
	part(plate, 0.24, nil, { "land", 1.25 })
	local egg = Eggs.eggs[Rules.EGG]
	for i, row in egg.tiers do
		local pic = Ui.sticker(plate, `{row.items[1].id}.{egg.coat or "normal"}`, UDim2.new((i - 0.5) / #egg.tiers, 0, 0.5, -6), UDim2.fromOffset(high, high), MID)
		part(pic, 0.4 + i * 0.11, nil, { "tok", 0.85 + i * 0.12 })
		self.pets[i] = pic
	end
	-- Сначала что сделать, потом сколько уже сделано или сколько осталось.
	local ready = 0
	for _, one in post.list do
		ready += if one.n >= Rules.RIDES then 1 else 0
	end
	local how = if post.full then L.t("post_full") else L.t("post_rides", Rules.RIDES, Rules.FRIENDS)
	local below = y + 178 + high + 14
	local line = Ui.text(root, how, UDim2.fromOffset(x, below), UDim2.fromOffset(w, 50), Ui.fitpx(how, w, 44, true), { align = LEFT })
	part(line, 0.95)
	local rest = if ready > 0 and not post.full then L.t("post_ready", ready, Rules.FRIENDS) else L.t("post_left", PostView.left() or Rules.EGGS, Rules.EGGS)
	part(Ui.text(root, rest, UDim2.fromOffset(x, below + 52), UDim2.fromOffset(w, 44), Ui.fitpx(rest, w, 38, true), { align = LEFT, color = C.yellow }), 1.03)
	local go = Ui.button(root, L.t("post_go"), UDim2.fromOffset(x + w / 2, below + 158), UDim2.fromOffset(w, 92), C.green, function()
		PostView.go()
		Note.close()
	end, { px = Ui.fitpx(L.t("post_go"), w - 60, 42, true), anchor = MID })
	go.frame.Name = "Go"
	self.go = go
	part(go.frame, 1.15, nil, { "pop", 1 }, go.scale)
	Deal.close(root, UDim2.new(1, -62, 0, 62), Note.close)
	return self
end

-- Открыть. false: сейчас нельзя.
function Note.show(): boolean
	local data = State.data
	local char = Env.player.Character
	local body = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if sheet or not body or not data or not data.post then
		return false
	end
	local cam = Env.camera()
	local far = (cam.CFrame.Position - EYE).Magnitude
	sheet = build(data.post)
	sheet.from, sheet.fov = cam.CFrame, cam.FieldOfView
	sheet.long = math.clamp(0.95 + far / 260, 1.1, 1.8)
	sheet.arc = math.min(18, far * 0.24)
	cam.CameraType = Enum.CameraType.Scriptable
	Env.stage = true
	Hud.show(false)
	Build.steer(false)
	Sound.play("whoosh", 0.8, 0.6)
	return true
end
function Note.close()
	if sheet and not sheet.out then
		sheet.out = 0
		sheet.last, sheet.wide = Env.camera().CFrame, Env.camera().FieldOfView
		PostView.film(nil)
	end
end
-- Всё убрать. quick: игрок уже занят другим (заезд), камерой и кнопками лагеря распоряжаются там.
local function finish(quick: boolean)
	sheet.root:Destroy()
	sheet = nil
	PostView.film(nil)
	Env.stage = false
	Build.steer(true)
	if not quick then
		local cam = Env.camera()
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		Hud.show(true)
	elseif not Hud.training then -- заезд поставит свою камеру сам, а если его не будет, она вернётся к игроку
		Env.camera().CameraType = Enum.CameraType.Custom
	end
end
function Note.open(): boolean
	return sheet ~= nil
end

-- Окно этому игроку ещё покажем: морж ждёт под снегом, чтобы вылезти в кадре.
local function due(): boolean
	local data = State.data
	local post = data and data.post
	return post ~= nil and post.way == true and post.got == 0 and (PostView.left() or 0) > 0 and (data.settings.g_done == true or data.rebirths > 0)
end
-- Раз в секунду, когда игрок свободен в лагере. true: окно вышло.
function Note.tick(): boolean
	if not PostView.live or not due() or World.indoors then
		return false
	end
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.Sit or hum.MoveDirection.Magnitude > 0.1 or not Note.show() then -- идёт сам: не останавливаем
		return false
	end
	State.data.post.way = false
	task.spawn(Net.Request, "Post.Way") -- сервер запоминает день
	return true
end

function Note.update(dt: number)
	local self = sheet
	if not self then
		return
	end
	if Env.player:GetAttribute("Running") == true or Hud.training then
		finish(true)
		return
	end
	local cam = Env.camera()
	if self.out then
		self.out += dt
		local u = self.out / BACK
		local k = math.max(0, 1 - self.out / 0.14)
		for _, o in self.root:GetChildren() do
			if o:IsA("GuiObject") then
				local s = o:FindFirstChildOfClass("UIScale") or Ui.scale(o)
				s.Scale = math.min(s.Scale, k)
			end
		end
		local w = smooth(u)
		cam.CFrame = Note.path(self.from, self.last, 1 - w, self.arc)
		cam.FieldOfView = self.wide + (self.fov - self.wide) * w
		if u >= 1 then
			finish(false)
		end
		return
	end
	self.t += dt
	local t = self.t
	local w = smooth(t / self.long)
	local drift = CFrame.Angles(0, rad(0.9) * math.sin(t * 0.35) * w, 0) -- камера живая, но едва
	cam.CFrame = Note.path(self.from, shot() * drift, w, self.arc) * Fx.shakeOffset(dt)
	cam.FieldOfView = self.fov + (FOV - self.fov) * w
	if not self.stamp then
		if t >= self.long * WAKE then
			self.stamp = t + (if PostView.film(EYE) then BURST else 0.3)
		end
		return
	end
	local on = t - self.stamp
	-- Печать падает на экран: летит крупной, бьёт, качнулась.
	if on >= 0 then
		local fall = math.min(1, on / 0.15)
		local after = math.max(0, on - 0.15)
		self.tagScale.Scale = if fall < 1 then 2.6 - 1.6 * fall * fall else 1 - 0.13 * math.exp(-after * 11) * math.cos(after * 34)
		self.tag.Rotation = -3 - 13 * (1 - fall) + 4 * math.exp(-after * 9) * math.sin(after * 30)
		if fall >= 1 and not self.hit then
			self.hit = true
			Sound.play("land", 0.9, 0.9)
			Fx.shake(0.35)
		end
	end
	for _, p in self.parts do
		local u = (on - 0.15 - p.at) / 0.42
		if u >= 0 and not p.done then
			p.s.Scale = math.max(0, Stage.spring(u))
			if p.from then
				local k = 1 - (1 - math.min(1, u)) ^ 3
				p.o.Position = p.to + UDim2.fromOffset(p.from.X * (1 - k), p.from.Y * (1 - k))
			end
			if p.note and u > 0.55 and not p.knock then
				p.knock = true
				Sound.play(p.note[1], p.note[2], 0.6)
			end
			p.done = u >= 1
		end
	end
	for i, pic in self.pets do -- по очереди покачиваются
		local a = (on * 0.9 - i * 0.55) % 4
		pic.Rotation = if on > 1.5 and a < 1 then 6 * math.sin(a * math.pi * 4) * (1 - a) else 0
	end
	if on > 2.2 then
		local a = (on - 2.2) % 1.7
		self.go.scale.Scale = 1 + 0.045 * math.sin(math.min(1, a / 0.5) * math.pi)
	end
end

function Note.init()
	layer = Ui.screen("PostNote", 6)
	PostView.due = due
end
return Note
