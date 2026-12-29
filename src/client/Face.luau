--!strict
-- Живые лица дублёров: у голов с FaceControls (обычная голова нового игрока) лицо меняется по сцене. У старых голов делать нечего, они ничего не стоят.
-- Сцена называет настроение (Face.set), остальное здесь: плавный переход, моргание, взгляд. Мелкой дрожи нет: каждое лицо читается с расстояния саней.
local Double = require(script.Parent.Double)

local Face = {}
local exp, clamp = math.exp, math.clamp

-- jaw рот, smile улыбка, down уголки вниз, wide рот растянут, round рот трубочкой, brow брови вверх, inner их внутренние края, frown хмурый, open глаза шире, shut закрыты, cheek щёки подняты.
type Look = { [string]: number }
local MOODS: { [string]: Look } = {
	calm = { smile = 0.35 },
	grin = { smile = 0.95, jaw = 0.22, cheek = 0.4, brow = 0.3 },
	cheer = { smile = 1, jaw = 0.75, cheek = 0.6, brow = 0.7 },
	firm = { smile = 0.25, frown = 0.75, open = 0.1 },
	effort = { wide = 0.9, jaw = 0.18, frown = 1, cheek = 0.7 },
	worry = { down = 0.55, inner = 0.9, open = 0.5, jaw = 0.08 },
	scared = { jaw = 0.4, wide = 0.6, down = 0.9, inner = 1, brow = 0.8, open = 1 },
	scream = { jaw = 1, wide = 0.45, inner = 0.9, brow = 1, open = 1 },
	shock = { jaw = 0.42, round = 1, brow = 1, open = 1 },
	oof = { shut = 1, wide = 1, jaw = 0.2, frown = 0.9 },
	dizzy = { shut = 0.45, jaw = 0.3, round = 0.4, inner = 0.6, down = 0.3 },
	smug = { smile = 0.55, side = 0.5, shut = 0.25, brow = 0.5 },
}
Face.MOODS = MOODS
local PARTS: { [string]: { string } } = {
	jaw = { "JawDrop" }, smile = { "LeftLipCornerPuller", "RightLipCornerPuller" }, down = { "LeftLipCornerDown", "RightLipCornerDown" }, wide = { "LeftLipStretcher", "RightLipStretcher" },
	round = { "Funneler" }, brow = { "LeftOuterBrowRaiser", "RightOuterBrowRaiser" }, inner = { "LeftInnerBrowRaiser", "RightInnerBrowRaiser" }, frown = { "Corrugator" },
	open = { "LeftEyeUpperLidRaiser", "RightEyeUpperLidRaiser" }, shut = { "LeftEyeClosed", "RightEyeClosed" }, cheek = { "LeftCheekRaiser", "RightCheekRaiser" },
}

type One = { d: Double.Double, face: any, now: Look, mood: string, x: number, y: number, ex: number, ey: number, blink: number, quick: number, sent: { [string]: number } }
local all: { [Double.Double]: One } = setmetatable({}, { __mode = "k" }) :: any

local function one(d: Double.Double): One?
	local o = all[d]
	if o then
		return o
	end
	local head = d.model:FindFirstChild("Head")
	local face = head and head:FindFirstChildOfClass("FaceControls" :: any)
	if not face then
		return nil
	end
	local new: One = { d = d, face = face, now = table.clone(MOODS.calm), mood = "calm", x = 0, y = 0, ex = 0, ey = 0, blink = 1.2, quick = 9, sent = {} }
	all[d] = new
	return new
end

-- mood: имя из MOODS. x, y: куда глаза, -1..1: x вправо от него самого, y вверх.
function Face.set(d: Double.Double?, mood: string, x: number?, y: number?)
	local o = d and one(d)
	if not o then
		return
	end
	if o.mood ~= mood and (MOODS[mood].shut or 0) < 0.4 then
		o.blink = math.min(o.blink, 0.02) -- перемена лица начинается с моргания
	end
	o.mood, o.x, o.y = mood, x or 0, y or 0
end

local function send(o: One, name: string, value: number)
	value = math.floor(clamp(value, 0, 1) * 50 + 0.5) / 50
	if o.sent[name] ~= value then
		o.sent[name] = value
		o.face[name] = value
	end
end
-- Каждый кадр, один раз на всех.
function Face.update(dt: number)
	for d, o in all do
		if d.gone or not o.face.Parent then
			all[d] = nil
			continue
		end
		local want, k = MOODS[o.mood], 1 - exp(-dt * 16)
		for key in PARTS do
			local now = o.now[key] or 0
			o.now[key] = now + ((want[key] or 0) - now) * k
		end
		o.now.side = (o.now.side or 0) + ((want.side or 0) - (o.now.side or 0)) * k
		-- Глаза перескакивают быстрее, чем меняется лицо.
		local e = 1 - exp(-dt * 26)
		o.ex += (o.x - o.ex) * e
		o.ey += (o.y - o.ey) * e
		o.blink -= dt
		local lid = 0
		if o.blink < 0 then
			lid = 1 - math.abs(o.blink + 0.07) / 0.07
			if o.blink < -0.14 then
				o.blink, lid = 1.6 + 2.2 * math.random(), 0
			end
		end
		for key, names in PARTS do
			for i, name in names do
				local v = o.now[key]
				if key == "smile" then
					v += (if i == 1 then -0.5 else 0.5) * (o.now.side or 0)
				elseif key == "shut" then
					v = math.max(v, lid)
				end
				send(o, name, v)
			end
		end
		send(o, "EyesLookRight", o.ex)
		send(o, "EyesLookLeft", -o.ex)
		send(o, "EyesLookUp", o.ey)
		send(o, "EyesLookDown", -o.ey)
	end
end

return Face
