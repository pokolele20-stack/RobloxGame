--!strict
-- Движение зверей со скелетом (tools/sculpt): ноги в три звена, гибкая спина, шея, волна по хвостам, крылья.
-- Углы вокруг осей модели: x > 0 поднимает морду и выносит ногу вперёд, y поворот влево, z крен.
local Rig = require(script.Parent.Rig)

type Pose = { [string]: { number } }
type Tail = { name: string, depth: number, side: number, id: number }

local Beast = {}
local sin, cos, abs, max, pi = math.sin, math.cos, math.abs, math.max, math.pi

-- walk: тяжёлый шаг, trot: рысь, gallop: галоп, bird: птица. Остальные звери скачут галопом.
local GAIT: { [string]: string } = { frost_mammoth = "walk", spirit_stag = "gallop", inferno_dragon = "trot", phoenix = "bird", night_panther = "gallop", sun_lion = "gallop" }

local function prepare(rig: Rig.Rig): { tails: { Tail }, wings: { { name: string, depth: number, side: number } }, extra: { Tail } }
	local tails, wings, extra = {}, {}, {}
	for i, node in rig.nodes do
		local depth, up = 0, node.parent
		local head = string.match(node.name, "^%a%l+") or node.name
		while up and string.sub(rig.nodes[up].name, 1, #head) == head do
			depth += 1
			up = rig.nodes[up].parent
		end
		local side = if string.match(node.name, "L%d*$") then 1 elseif string.match(node.name, "R%d*$") then -1 else 0
		if head == "Tail" then
			table.insert(tails, { name = node.name, depth = depth, side = side, id = i })
		elseif head == "Wing" then
			table.insert(wings, { name = node.name, depth = depth, side = side })
		elseif not ({ Body = 1, Chest = 1, Neck = 1, Head = 1, Jaw = 1, Ear = 1, Leg = 1 } :: any)[head] then
			table.insert(extra, { name = node.name, depth = depth, side = side, id = i })
		end
	end
	return { tails = tails, wings = wings, extra = extra }
end

-- Нога: ph фаза шага, amp размах, bend сгиб в колене при переносе.
local function leg(pose: Pose, name: string, hind: boolean, ph: number, amp: number, bend: number)
	local s, fly = sin(ph), max(0, cos(ph))
	local push = max(0, -s)
	if hind then
		pose[name .. "1"] = { amp * s + 0.12 * fly }
		pose[name .. "2"] = { -bend * fly + 0.25 * push }
		pose[name .. "3"] = { bend * 0.85 * fly - 0.45 * push }
	else
		pose[name .. "1"] = { amp * s + 0.3 * bend * fly }
		pose[name .. "2"] = { -bend * 1.15 * fly }
		pose[name .. "3"] = { -bend * 0.8 * fly + 0.4 * push }
	end
end

local function stand(pose: Pose, front: number, hind: number, bend: number)
	for _, side in { "L", "R" } do
		pose["LegF" .. side .. "1"], pose["LegF" .. side .. "2"], pose["LegF" .. side .. "3"] = { front }, { -bend }, { bend - front }
		pose["LegB" .. side .. "1"], pose["LegB" .. side .. "2"], pose["LegB" .. side .. "3"] = { hind }, { -bend }, { bend - hind }
	end
end

-- Возвращает позу и смещение корпуса: подъём в долях роста, наклон, крен.
function Beast.pose(rig: Rig.Rig, mood: string, t: number, phase: number, seed: number, mode: number): (Pose, number, number, number)
	local pose: Pose = {}
	local a = rig.anim
	if not a.kind then
		a.kind = prepare(rig)
	end
	local gait = GAIT[rig.id] or "gallop"
	local lift, pitch, roll = 0, 0, 0
	local s, c = sin(phase), cos(phase)
	local breath = sin(t * 2 + seed)
	local fast = mood == "run" or mood == "panic"
	local neck, head, look, jaw, ears = 0, 0, 0, 0, 0

	if fast then
		local k = if mood == "panic" then 1.15 else 1
		if gait == "bird" then
			lift = 0.16 + 0.07 * sin(phase * 0.5)
			pitch = -0.06
			for _, side in { "L", "R" } do
				pose["Leg" .. side .. "1"], pose["Leg" .. side .. "2"], pose["Leg" .. side .. "3"] = { -0.9 }, { 0.5 }, { -0.7 }
				pose["LegF" .. side .. "1"], pose["LegF" .. side .. "2"] = { -0.9 }, { 0.5 }
				pose["LegB" .. side .. "1"], pose["LegB" .. side .. "2"] = { -0.9 }, { 0.5 }
			end
		elseif gait == "walk" then
			lift, pitch, roll = abs(s) * 0.03, c * 0.035, s * 0.05
			leg(pose, "LegFL", false, phase, 0.5 * k, 0.55)
			leg(pose, "LegFR", false, phase + pi, 0.5 * k, 0.55)
			leg(pose, "LegBL", true, phase + pi * 0.75, 0.45 * k, 0.5)
			leg(pose, "LegBR", true, phase + pi * 1.75, 0.45 * k, 0.5)
			pose.Chest = { -c * 0.04, s * 0.05, -s * 0.05 }
			neck, head = s * 0.05, -s * 0.07
		elseif gait == "trot" then
			lift, pitch, roll = abs(s) * 0.045, c * 0.03, s * 0.03
			leg(pose, "LegFL", false, phase, 0.65 * k, 0.8)
			leg(pose, "LegFR", false, phase + pi, 0.65 * k, 0.8)
			leg(pose, "LegBL", true, phase + pi, 0.6 * k, 0.8)
			leg(pose, "LegBR", true, phase, 0.6 * k, 0.8)
			pose.Chest = { 0, s * 0.07, -s * 0.05 }
			neck, head = 0.06 * sin(phase * 2), -0.05 * sin(phase * 2 + 0.6)
		else
			-- Галоп: зад толкает, спина складывается и распрямляется, есть фаза полёта.
			lift = max(0, sin(phase + 0.5)) * 0.1
			pitch = c * 0.11
			leg(pose, "LegFL", false, phase, 0.85 * k, 1.15)
			leg(pose, "LegFR", false, phase - 0.55, 0.85 * k, 1.15)
			leg(pose, "LegBL", true, phase + pi * 0.95, 0.85 * k, 1.05)
			leg(pose, "LegBR", true, phase + pi * 0.95 - 0.4, 0.85 * k, 1.05)
			pose.Chest = { -0.17 * c }
			neck, head = -0.12 + 0.12 * c, 0.1 - 0.05 * c
		end
		jaw = -0.2 - 0.08 * s
		ears = -0.35 + 0.12 * s
		if mood == "panic" then
			look = (if mode % 2 == 0 then 1 else -1) * (0.55 + 0.08 * sin(t * 9))
			jaw, ears = -0.45, -0.7
		end
	elseif mood == "air" then
		lift, pitch = 0.05, 0.14
		for _, side in { "L", "R" } do
			pose["LegF" .. side .. "1"], pose["LegF" .. side .. "2"], pose["LegF" .. side .. "3"] = { 0.95 }, { -0.9 }, { -0.4 }
			pose["LegB" .. side .. "1"], pose["LegB" .. side .. "2"], pose["LegB" .. side .. "3"] = { -0.75 }, { 0.2 }, { -0.5 }
		end
		neck, jaw, ears = 0.12, -0.4, 0.2
	elseif mood == "joy" or mood == "roar" then
		-- Рёв: припал назад, вскинул голову, пасть открыта.
		local w = 0.5 + 0.5 * sin(t * 3.2 + seed)
		pitch, lift = 0.1 * w, -0.03 * w
		stand(pose, -0.1 * w, -0.25 * w, 0.25 * w)
		neck, head = 0.3 * w, 0.32 * w + 0.03 * sin(t * 40) * w
		jaw, ears = -0.75 * w, -0.5 * w
		look = 0.25 * sin(t * 1.3 + seed)
	elseif mood == "sleep" then
		lift = -0.22
		stand(pose, 1.2, 0.9, 1.9)
		neck, head, look, ears = -0.6 + breath * 0.02, -0.1, 0.35, -0.3
	elseif mood == "trip" then
		pitch, roll = -0.22, sin(t * 20) * 0.12
		leg(pose, "LegFL", false, t * 22, 0.9, 1)
		leg(pose, "LegFR", false, t * 22 + pi, 0.9, 1)
		leg(pose, "LegBL", true, t * 22 + pi, 0.7, 0.8)
		leg(pose, "LegBR", true, t * 22, 0.7, 0.8)
		neck, head, jaw, ears = -0.3, 0.3, -0.5, -0.6
	else
		-- Покой: дышит грудью, переносит вес, осматривается, иногда дёргает ухом.
		local weight = sin(t * 0.6 + seed)
		lift = breath * 0.006
		roll = weight * 0.015
		pose.Chest = { breath * 0.02, weight * 0.03, 0 }
		local q = sin(t * 0.42 + seed * 2)
		look = if abs(q) > 0.45 then (q - 0.45 * math.sign(q)) * 0.9 else 0
		neck, head = breath * 0.03 + 0.04 * weight, -breath * 0.02
		jaw = -0.03 - 0.03 * breath
		ears = if (t * 0.6 + seed) % 3 < 0.14 then -0.45 else 0.04 * breath
	end

	pose.Neck = { neck, look * 0.55, 0 }
	pose.Head = { head - pitch * 0.5, look * 0.6, roll * -0.6 }
	pose.Jaw = { jaw }
	pose.EarL, pose.EarR = { ears, 0, 0.1 * abs(ears) }, { ears * (if fast then 1 else 0.3), 0, -0.1 * abs(ears) }

	-- Хвосты: волна бежит от корня к кончику, соседние хвосты чуть отстают.
	local speed, wide = if fast then 8 else 2.1, if fast then 0.16 else 0.12
	for _, x in a.kind.tails :: { Tail } do
		local lag = x.depth * 0.85 + x.id * 0.37
		pose[x.name] = { sin(t * speed * 0.8 - lag + seed) * wide * 0.7 + (if fast then 0.12 else 0), sin(t * speed * 0.55 - lag) * wide * (1 + 0.4 * x.depth), 0 }
	end
	-- Крылья: взмах от плеча, концы догоняют.
	for _, x in a.kind.wings do
		local rate, amp = 1.7, 0.07
		if mood == "air" then
			rate, amp = 13, 0.55
		elseif fast then
			rate, amp = if gait == "bird" then 9 else 7, if gait == "bird" then 0.5 else 0.38
		elseif mood == "joy" or mood == "roar" then
			rate, amp = 5, 0.4
		end
		local w = sin(t * rate - x.depth * 0.8 + seed) * amp * (if x.depth == 0 then 1 else 0.6)
		pose[x.name] = { 0, 0, w * x.side }
	end
	-- Прочее (хобот, хохол, плавники): мягкое покачивание с отставанием.
	for _, x in a.kind.extra :: { Tail } do
		local lag = x.depth * 0.7
		pose[x.name] = { sin(t * (if fast then 6 else 1.8) - lag + seed) * (if fast then 0.12 else 0.07), sin(t * (if fast then 4 else 1.2) - lag) * 0.07, 0 }
	end
	return pose, lift, pitch, roll
end

return Beast
