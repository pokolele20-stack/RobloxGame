-- Цена гонки вдвоём против обычного заезда, числами: та же упряжка, та же дорога в секундах. duelcost[:<мой мир>:<его мир>] [:phone]
-- Детали считаются в конусе камеры до 1300 studs: то, что рисует телефон. Миллисекунды: весь код кадра.
local arg = string.split("--ARG", ":")
local mineW, hisW = tonumber(arg[1]) or 1, tonumber(arg[2]) or 3
env.view = Vector2.new(844, 390)
--DUO
mod("Fx").smash = function() end -- осколки гаснут по настоящим часам, а кадры здесь идут быстрее
local out = {}
-- Из чего состоит кадр: по имени модели, крупное сверху.
local kinds = {}
local function count()
	local cam = WS.CurrentCamera
	local all, seen, casts, clear = 0, 0, 0, 0
	local ty = math.tan(math.rad(cam.FieldOfView / 2)) local tx = ty * env.view.X / env.view.Y
	for _, p in WS.Live:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then
		all += 1
		local q, r = cam.CFrame:PointToObjectSpace(p.Position), p.Size.Magnitude / 2
		if q.Z < r and -q.Z < 1300 + r and math.abs(q.X) < -q.Z * tx + r * 1.5 and math.abs(q.Y) < -q.Z * ty + r * 1.5 then
			local up = p:FindFirstAncestorWhichIsA("Model") local key = if up then string.gsub(up.Name, "%d+$", "") else p.Name kinds[key] = (kinds[key] or 0) + 1
			seen += 1 if p.CastShadow then casts += 1 end if p.Transparency > 0.02 then clear += 1 end
		end
	end end
	return { all, seen, casts, clear }
end
local function measure(name, step)
	local rows, sum, n = {}, 0, 0
	local mean, times = { 0, 0, 0, 0 }, 0
	kinds = {}
	for i = 1, 25 * 60 do
		local a = os.clock() step(1 / 60) rows[i] = (os.clock() - a) * 1000 sum += rows[i] n = i
		if i % 150 == 0 then times += 1 for k, x in count() do mean[k] += x end end
		if i % 30 == 0 then task.wait() end
	end
	table.sort(rows)
	for k in mean do mean[k] = math.floor(mean[k] / times + 0.5) end
	table.insert(out, string.format("%s | кадр средн %.2f p95 %.2f макс %.1f мс | деталей %d, в кадре %d, с тенью %d, прозрачных %d", name, sum / n, rows[math.ceil(n * 0.95)], rows[n], mean[1], mean[2], mean[3], mean[4]))
	local top = {} for k, v in kinds do table.insert(top, { k, math.floor(v / times + 0.5) }) end table.sort(top, function(x, y) return x[2] > y[2] end)
	local text = {} for i = 1, math.min(#top, 34) do text[i] = top[i][1] .. " " .. top[i][2] end table.insert(out, table.concat(text, ", "))
	return { sum / n, rows[math.ceil(n * 0.95)], table.unpack(mean) }
end
-- Обычный заезд: сервер отдаёт числа гонки, хранитель держится там же.
local Zones = require(Shared.Zones)
local function normal()
	local s
	local old = Sim.new Sim.new = function(...) s = old(...) return s end
	mod("Controls").read = function() return { steer = if s then wheel(s, nil) else 0, jump = false, nitro = s ~= nil and s.energy > 0.9 } end
	local stats = table.clone(State.data.stats) stats.cruise = 122
	RunView.begin(false, 977, stats, nil, nil, nil, 8)
	Sim.new = old
	for _ = 1, 480 do frame(1 / 60, false) end
	local r = measure("обычный заезд, мир 1", function(dt) s.lead, s.ghost = math.max(s.lead, 45), 9 frame(dt, false) mod("Fx").update(dt) end)
	RunView.stop()
	return r
end
local a = normal()
FPS = 60
begin(777)
run(Rules.LEAD_IN + 2)
local b = measure(`гонка, миры {mineW} и {hisW}`, function() mySim.lead, mySim.ghost = math.max(mySim.lead, 45), 9 his.ghost = 9 tick() end)
table.insert(out, string.format("разница: кадр %+.0f %%, p95 %+.0f %%, деталей в кадре %+.0f %%, с тенью %+.0f %%", (b[1] / a[1] - 1) * 100, (b[2] / a[2] - 1) * 100, (b[4] / a[4] - 1) * 100, (b[5] / a[5] - 1) * 100))
print(table.concat(out, "\n"))
return "[]"
