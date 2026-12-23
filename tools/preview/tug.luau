-- Тренировка целиком глазами игрока: робот проходит её на настоящих клиенте и сервере, кадр с экраном каждые 0,25 с.
-- Вид:опыт+вид:опыт: первый проходит урок за 10 с, второй по «Дальше» и в полную длину, с помощью за Robux. Последний кадр: лагерь после. Собирает и рисует tug.sh.
local Enc = game:GetService("EncodingService")
local STEP = 0.25
if "--VIEW" == "phone" then env.view = Vector2.new(844, 390) end
local list = {}
for id, x in string.gmatch("--ARG", "([%w_]+):(%d+)") do table.insert(list, { s = id, x = tonumber(x) }) end
for uid in data.Pets do data.Pets[uid] = nil end
data.Team = {}
for i, k in list do ids[i] = H:GenerateGUID(false) data.Pets[ids[i]] = { s = k.s, m = "normal", x = k.x } data.Team[i] = ids[i] end
P.changed(player) task.wait(0.3)
for _ = 1, 10 do frame(1 / 30, true) end
real:Destroy()
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
real.Parent, me.Character, char.Parent = WS, real, nil
real.HumanoidRootPart.Anchored = false
rested()
local tape, names = {}, 0
local function keep()
	drawSigns()
	shot(string.format("tug_%03d", names))
	names += 1
	table.insert(tape, H:JSONEncode(shots[#shots]))
	table.clear(shots)
end
local full, over, t0 = Rules.TIME, false, os.clock()
Rules.TIME = 10
task.spawn(function() Drill.start(ids[1]) over = true end)
local tap, soon, taps, results, seen, wait = 0, 0, 0, 0, nil, nil
while not over and os.clock() - t0 < 150 do
	task.wait()
	World.update(1 / 60) Rig.flush()
	if hud and hud.root.Parent then
		local scale = hud.root.Parent:FindFirstChildOfClass("UIScale")
		local s, t = scale and scale.Scale or 1, scene.clock
		-- Сначала неспешно, потом часто, передышка и снова.
		local pace = if t < 4 then 0.9 elseif t < 14 then 0.42 elseif t < 24 then 0.16 elseif t < 26.5 then 9 else 0.3
		local paid = if hud.paid and hud.paid.state == "hang" then hud.paid else nil
		if t > 3.6 and os.clock() - tap > (if paid then 0.9 else pace) and not hud.sheet and not (paid and paid.age < 1.05) then tap = os.clock() taps += 1 Drill.touch(if paid then paid.at * s else env.view * 0.5) end
		if paid then buy = if paid.help == "Pull50" then "yes" else "no" end -- ×50 покупает, от ×100 отказывается
		for _, b in hud.boards do
			if b.state == "hang" and not paid and b.age > 0.65 and not b.help and b.index ~= 4 and b.index ~= 9 then -- две таблички упускает
				Drill.touch(b.at * s)
			end
		end
		if t < soon - STEP - 0.1 then soon = 0 end -- началась следующая сцена
		if t >= soon then keep() soon = t + STEP end
		if hud.sheet and seen ~= hud then
			seen, wait = hud, os.clock() + 2
			results += 1
			task.delay(0.05, function() Rules.TIME = full end)
		end
		if wait and os.clock() > wait then wait = nil hud.choice = if results == 1 and hud.nextUid then "next" else "camp" end
	end
end
for _ = 1, 20 do task.wait() frame(1 / 60, true) end
keep()
print("кадров", #tape, "дошёл до лагеря", over, "рывков", taps, table.concat(log, "\n"))
return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring("[" .. table.concat(tape, ",") .. "]"), Enum.CompressionAlgorithm.Zstd, 9)))
