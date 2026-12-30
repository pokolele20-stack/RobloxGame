-- Живые сцены окна «Вдвоём» раскадровкой: duofilm:<сцена>:<с кадра>:<через сколько>:<сколько>:<столбцов>[:<камера>...]
-- Камера это числа через запятую (глаз, точка, угол): для примерки, каждая строкой кадров. shake: сцена, сколько замерить кадров.
local arg = string.split("--ARG", ":")
local Film = mod("DuoFilm")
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
