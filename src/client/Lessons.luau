--!strict
-- Обучение на ходу. Первая встреча с препятствием: время замедляется, на карточке одна строка и клавиша, нужное действие возвращает скорость.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Strike = require(Shared:WaitForChild("Strike"))
local LANE = require(Shared:WaitForChild("Balance")).LANE
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)

local Lessons = {}
-- Действия, которым учим руками: с какого расстояния замедлять и где время почти стоит, пока игрок не нажмёт.
local DO: { [string]: { from: number, wait: number } } = { steer = { from = 78, wait = 40 }, jump = { from = 47, wait = 27 }, mush = { from = 64, wait = 22 }, duck = { from = 47, wait = 24 } }
-- Остальное только показываем: чуть замедлить и сказать, что это.
local SHOW = { roller = "roller", swing = "swing", pulse = "pulse", drop = "drop", mud = "mud", bounce = "bounce", ramp = "ramp", egg = "egg", power = "power", ball = "ball", thin = "thin", fall = "fall", crack = "crack", pit = "pit", column = "column", wheel = "wheel", flame = "flame", cap = "cap", vine = "vine", portal = "portal" }
local BY_MODEL = { slab = "slab", jelly = "jelly", float = "float" } :: { [string]: string }
local SHOW_TIME, PATIENCE = 1.7, 9

type Lesson = { id: string, item: Track.Item?, real: number, done: boolean }
local now: Lesson? = nil
local known: { [string]: boolean } = {}
local scale = 1
local card: GuiObject? = nil
local keys: { GuiObject } = {}
local mark: Folder? = nil
local top = 0 -- где висит карточка: в обычном заезде под полосой погони, в первом ей места уступать нечему

local function device(): string
	local last = UserInputService:GetLastInputType()
	if string.find(last.Name, "Gamepad") then
		return "pad"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
end

local CAPS: { [string]: { [string]: { string } } } = {
	keys = { steer = { "A", "D" }, giant = { "A", "D" }, jump = { "Space" }, duck = { "S" }, mush = { "Shift" } },
	pad = { steer = { "L" }, giant = { "L" }, jump = { "A" }, duck = { "B" }, mush = { "X" } },
}

local function hide()
	if card then
		card:Destroy()
		card = nil
	end
	keys = {}
	if mark then
		mark:Destroy()
		mark = nil
	end
end

-- Крест на красной плашке над каждым камнем ряда: сами камни закрывает упряжка, а голый крест терялся на крыльях.
local function point(s: Sim.State, item: Track.Item)
	local folder = Instance.new("Folder")
	folder.Parent = Rig.root
	mark = folder
	for _, other in Sim.chunk(s, math.floor(item.d / Track.CHUNK)) do
		if other.kind == "block" and math.abs(other.d - item.d) < 6 then
			local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(9, 9), AlwaysOnTop = true, LightInfluence = 0 }, Make.anchor(Path.frame(other.d, other.x, 9), folder))
			Ui.panel(g, UDim2.new(), UDim2.fromScale(1, 1), Ui.C.red, nil, "octo")
			Ui.pic(g, "cross", UDim2.fromScale(0.5, 0.465), UDim2.fromScale(0.62, 0.62), nil, Vector2.new(0.5, 0.5))
		end
	end
end

local function show(id: string)
	hide()
	local how = device()
	local caps: { string } = CAPS[how] and CAPS[how][id] or {}
	local text = L.t("l_" .. id)
	local px = 30
	local wide = 0
	for _, cap in caps do
		wide += math.max(56, Ui.wide(cap, 26) + 34) + 8
	end
	local slide = how == "touch" and (id == "steer" or id == "giant")
	if slide then
		wide = 150
	end
	local w = Ui.wide(text, px) + 64 + wide + (if wide > 0 then 14 else 0)
	-- Великан и метка стоят у середины и справа: его плашка уходит влево и ничего не закрывает.
	local side = id == "giant"
	local f = Ui.panel(Hud.top(), if side then UDim2.new(0, 14, 0, Hud.under(top)) else UDim2.new(0.5, 0, 0, Hud.under(top)), UDim2.fromOffset(w, 84), Ui.C.yellow, Vector2.new(if side then 0 else 0.5, 0))
	local x = 28
	for _, cap in caps do
		local size = math.max(56, Ui.wide(cap, 26) + 34)
		local key = Ui.panel(f, UDim2.fromOffset(x, 11), UDim2.fromOffset(size, 54), Ui.WHITE)
		Ui.text(key, cap, UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })
		table.insert(keys, key)
		x += size + 8
	end
	if slide then
		-- Палец ездит по дорожке.
		Ui.new("Frame", { BackgroundColor3 = Ui.INK, Position = UDim2.fromOffset(x + 10, 34), Size = UDim2.fromOffset(130, 8), BorderSizePixel = 0 }, f)
		local dot = Ui.panel(f, UDim2.fromOffset(x + 75, 38), UDim2.fromOffset(46, 49), Ui.C.red, Vector2.new(0.5, 0.5), "octo")
		table.insert(keys, dot)
		x += 150
	end
	Ui.text(f, text, UDim2.fromOffset(x + (if wide > 0 then 14 else 4), 0), UDim2.new(0, w, 1, -8), px, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	local grow = Ui.scale(f, 0.8)
	Ui.tween(grow, 0.16, { Scale = 1 })
	card = f
end

function Lessons.busy(): boolean
	return now ~= nil and (DO[(now :: Lesson).id] ~= nil or (now :: Lesson).id == "giant")
end

function Lessons.reset()
	now, scale = nil, 1
	hide()
	Sound.bend(1)
end

local function start(s: Sim.State, id: string, item: Track.Item?)
	now = { id = id, item = item, real = 0, done = false }
	show(id)
	if DO[id] or id == "giant" then
		if id == "steer" then
			point(s, item :: Track.Item)
		end
		Sound.bend(0.6)
	end
end

local function finish()
	local l = now :: Lesson
	known[l.id] = true
	now = nil
	hide()
	Sound.bend(1)
	if not Env.test then
		task.spawn(Net.Request, "Setting", "l_" .. l.id, true)
	end
end

-- Прыжок длится 0,84 с: на малом ходу сани, прыгнув за 47, садились бы прямо на препятствие. Числа в DO верны для 78 studs/с.
local function pace(id: string, s: Sim.State): number
	return if id == "jump" then math.min(1, s.v / 78) else 1
end

local function fresh(id: string): boolean
	return not known[id] and not (State.data and State.data.settings["l_" .. id])
end

-- Пройдут ли сани мимо всех камней этого ряда, если поедут по x.
local function clear(s: Sim.State, item: Track.Item, x: number): boolean
	for _, other in Sim.chunk(s, math.floor(item.d / Track.CHUNK)) do
		if other.kind == "block" and math.abs(other.d - item.d) < 6 and math.abs(other.x - x) < other.r + 2.4 then
			return false
		end
	end
	return true
end

-- Что впереди, чего игрок ещё не видел.
local function look(s: Sim.State, input: Sim.Input)
	if s.air or s.nitro > 0 or s.ghost > 0 then
		return
	end
	-- Первый великан: метку на дороге уже видно, а до удара ещё далеко. Волну не объехать, её урок это прыжок.
	if s.giant and s.giant.t > 0.12 and s.giant.shape ~= "wave" and fresh("giant") then
		start(s, "giant", nil)
		return
	end
	if s.wild and s.wild.gap < 60 and fresh("wild") then
		start(s, "wild", nil)
		return
	end
	for index = math.max(0, math.floor(s.d / Track.CHUNK)), math.floor((s.d + 170) / Track.CHUNK) do
		local items = Sim.chunk(s, index)
		for _, item in items do
			local far = item.d - s.d
			if far < 12 or far > 170 or s.taken[item.id] then
				continue
			end
			if item.kind == "block" then
				if far > DO.steer.from then
					continue
				end
				local way = false -- есть ли в ряду проезд
				for lane = -1, 1 do
					way = way or clear(s, item, lane * LANE)
				end
				local id = if way then "steer" elseif fresh("jump") then "jump" else "mush"
				if fresh(id) and far < DO[id].from * pace(id, s) and far > DO[id].wait * pace(id, s) and math.abs(item.x - s.x) < item.r + 5 then
					if id == "mush" then
						input.gift = true -- полная шкала один раз: сервер запомнит, что урок был
						known.mush = true
					end
					start(s, id, item)
					return
				end
			elseif item.kind == "bar" then
				if fresh("duck") and far < DO.duck.from and far > DO.duck.wait then
					start(s, "duck", item)
					return
				end
			else
				local id = BY_MODEL[item.model or ""] or SHOW[item.kind]
				if id and fresh(id) and far < 40 + s.v * 0.55 then
					start(s, id, item)
					return
				end
			end
		end
	end
end

-- Вызывается каждый кадр заезда. real: настоящее время кадра. Возвращает, во сколько раз замедлить игру.
function Lessons.update(real: number, s: Sim.State, input: Sim.Input): number
	top = if s.intro then 0 else 102
	if not now then
		look(s, input)
	end
	local want = 1
	local l = now
	if l then
		l.real += real
		local far = if l.item then l.item.d - s.d else 0
		local need = DO[l.id]
		if need then
			local item = l.item :: Track.Item
			local acted = if l.id == "steer" then clear(s, item, s.lane * LANE) and math.abs(s.x - s.lane * LANE) < 7 elseif l.id == "jump" then s.air elseif l.id == "duck" then s.duck > 0 else s.nitro > 0
			want = if far > need.wait * pace(l.id, s) then 0.16 else 0.02
			if l.id == "steer" and math.abs(s.vx) > 6 then
				want = 0.6
			elseif (l.id == "jump" and input.jump) or (l.id == "duck" and input.duck) or (l.id == "mush" and input.nitro) then
				want, scale = 1, 1
			elseif l.id == "steer" and input.steer ~= 0 then
				want, scale = 0.6, 0.6 -- нажал: сани уходят сразу, а не ждут, пока время разгонится
			end
			if acted or far < 4 or l.real > PATIENCE then
				finish()
				want = 1
			end
		elseif l.id == "giant" then
			-- Время еле идёт, пока сани на метке. Ушёл: дальше почти как обычно, чтобы увидеть сам удар.
			local g = s.giant
			local safe = g ~= nil and Strike.clear(g, s.lane * LANE, 0.5)
			want = if safe then 0.7 elseif math.abs(s.vx) > 6 then 0.5 else 0.2
			if not g or safe and l.real > 1.4 or l.real > PATIENCE or g.t > Strike.WARN - 0.25 then
				finish()
				want = 1
			end
		else
			want = 0.38
			if l.real > SHOW_TIME or (l.item and far < 0) then
				finish()
				want = 1
			end
		end
	end
	scale += (want - scale) * (1 - math.exp(-real * 11))
	-- Клавиши на карточке нажимаются по очереди, палец ездит.
	local t = os.clock()
	for i, key in keys do
		if #keys == 1 and device() == "touch" then
			key.Position = UDim2.fromOffset(103 + math.sin(t * 4) * 48, 38)
		else
			local down = math.sin(t * 7 + i * math.pi) > 0.2
			key.Position = UDim2.fromOffset(key.Position.X.Offset, if down then 15 else 10)
		end
	end
	if l and (l.id == "jump" or l.id == "mush") then
		Hud.press(l.id, 1 + 0.12 * math.abs(math.sin(t * 6)))
	end
	return scale
end

return Lessons
