-- Живые сцены окна «Вдвоём» раскадровкой: duofilm:<сцена>:<с кадра>:<через сколько>:<сколько>:<столбцов>[:<камера>...]
-- Камера это числа через запятую (глаз, точка, угол): для примерки, каждая строкой кадров. shake: сцена, сколько замерить кадров.
local arg = string.split("--ARG", ":")
local Film = mod("DuoFilm")
if arg[1] == "cost" then -- сколько стоит сборка и кадр каждой сцены, мс
	local out, all = {}, 0
	for _, name in { "invite", "throw", "bat", "swap", "save" } do
		local view = Instance.new("ViewportFrame") view.Parent = env.gui
		local a, longest, last = os.clock(), 0, os.clock()
		local film = Film.new(name, view, function() local now = os.clock() longest = math.max(longest, now - last) last = now end)
		local built = os.clock() - a
		local t0 = os.clock()
		for i = 1, 600 do film:step(i / 60) end
		local each = (os.clock() - t0) / 600 * 1000
		all += each
		local parts, tris = 0, 0
		for _, p in view:GetDescendants() do if p:IsA("BasePart") then parts += 1 end end
		local bones = 0 for _, b in film.beasts do bones += #b.bones end
		table.insert(out, string.format("%s сборка %.1f, самый долгий кусок %.1f, кадр %.3f, деталей %d, костей %d", name, built * 1000, longest * 1000, each, parts, bones))
	end
	local rig = mod("Rig").new("yeti_king") rig.direct = true
	local Animator = mod("Animator")
	local t0 = os.clock()
	for i = 1, 300 do Animator.step(rig, 1 / 60, CFrame.new(0, 0, -i), "run", 60) end
	error("COST " .. table.concat(out, " | ") .. string.format(" | все пять %.3f | живой хранитель %.3f", all, (os.clock() - t0) / 300 * 1000))
end
-- tape: весь круг сцены по кадру в 1/30 с, как его ставит окно. Первая строка полная, дальше только то, что сдвинулось. С третьим словом first: начало первого показа, без волны. Рисует и меряет tools/ui/duofilm.mjs.
if arg[1] == "tape" then
	local view, last, tape = Instance.new("ViewportFrame"), {}, {}
	view.Parent = env.gui
	local film = Film.new(arg[2], view)
	local first = arg[3] == "first"
	for i = 0, if first then 9 else film.long - 1 do
		film:step((if first then i else i + film.long) / 30 + 1e-6)
		local list, row = {}, { n = i, d = {} :: { [string]: any } }
		dumpParts(view, list)
		for k, p in list do
			local text = H:JSONEncode({ p[2], p[3] })
			if last[k] ~= text then
				last[k], row.d[tostring(k)] = text, p
			end
		end
		local c = { film.camera.CFrame:GetComponents() }
		row.cam = { c, film.camera.FieldOfView }
		row.count = #list
		if i == 0 then
			row.sky, row.amb = view.BackgroundColor3:ToHex(), view.Ambient:ToHex()
		end
		table.insert(tape, H:JSONEncode(row))
		if i % 10 == 9 then
			task.wait()
		end
	end
	local Enc = game:GetService("EncodingService")
	return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring(table.concat(tape, "\n")), Enum.CompressionAlgorithm.Zstd, 12)))
end
local from, by, count, cols = tonumber(arg[2]) or 0, tonumber(arg[3]) or 12, tonumber(arg[4]) or 10, tonumber(arg[5]) or 5
local W, H = 340, 189
local cams = {}
for i = 6, #arg do
	local key = { 0 }
	for _, n in string.split(arg[i], ",") do table.insert(key, tonumber(n)) end
	table.insert(cams, key)
end
-- Вместо сцены список через +: каждая своей строкой, кадры поровну на весь круг.
local names = string.split(arg[1], "+")
local rows = if #names > 1 then #names else math.ceil(count / cols) * math.max(1, #cams)
env.view = Vector2.new(cols * (W + 4), rows * (H + 4))
local gui = Instance.new("ScreenGui")
gui.Parent = env.gui
local n = 0
local function cell()
	local view = Instance.new("ViewportFrame")
	view.Position, view.Size, view.BorderSizePixel = UDim2.fromOffset(n % cols * (W + 4), n // cols * (H + 4)), UDim2.fromOffset(W, H), 0
	view.Parent = gui
	n += 1
	return view
end
if #names > 1 then
	for _, name in names do
		for i = 0, cols - 1 do
			local film = Film.new(name, cell())
			film:step((i + 0.5) / cols * film.long / 30)
		end
		task.wait()
	end
	shot("duofilm_all", "gui")
	return done()
end
for c = 1, math.max(1, #cams) do
	if cams[c] then Film.SETS[arg[1]].cam = { cams[c] } end
	for i = 0, count - 1 do
		Film.new(arg[1], cell()):step((from + i * by) / 30)
	end
end
shot("duofilm_" .. arg[1], "gui")
return done()
