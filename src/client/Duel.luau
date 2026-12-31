--!strict
-- Гонка вдвоём со стороны игрока: кого позвать, что ответить, реванш. Едет и рисует DuelView, карточки рисует DuelHud.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Duel"))
local Friends = require(ReplicatedStorage.Shared:WaitForChild("Together"))
local DuelHud = require(script.Parent.DuelHud)
local DuelView = require(script.Parent.DuelView)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Windows = require(script.Parent.Windows)

local Duel = {}
local target: Player? = nil -- чья карточка открыта
local since = 0 -- с какого времени ждём ответа
local state = "" -- что на её кнопке: ask, wait, load или причина отказа
local rival = "" -- имя соперника на листе итога
local busy = false -- ответ сервера ещё в пути
local NEAR = 20 -- с какого расстояния над игроком видна табличка

local function set(new: string, left: number?)
	local word = "duel_" .. new
	state = if L.t(word) ~= word or new == "wait" or new == "load" then new else "failed"
	since = if state == "wait" then os.clock() + (left or Rules.ANSWER) - Rules.ANSWER else 0
	DuelHud.cardState(state, left)
end
local function close()
	-- Закрыл карточку, пока ждал ответа: вызов отменён, иначе гонка началась бы без спроса.
	if target and state == "wait" then
		task.spawn(Net.Request, "Duel.Cancel")
	end
	target = nil
	DuelHud.closeCard()
end

-- Уже знает, что игроков зовут нажатием: подсказка больше не нужна.
local function known()
	DuelHud.closeHint()
	if State.data and not State.data.settings.duel_hint then
		State.data.settings.duel_hint = true
		task.spawn(Hud.ask, "Setting", "duel_hint", true)
	end
end
-- Раз в секунду, когда игрок свободен в лагере. Один раз за всю игру: стрелка на список и как позвать.
function Duel.tick(): boolean
	local data = State.data
	if not data or data.settings.duel_hint or data.settings.g_done ~= true and data.rebirths == 0 or data.runs < 3 or Env.player:GetAttribute("Admin") then
		return false
	end
	local row = Hud.other()
	if not row then
		return false -- один на сервере или список свёрнут
	end
	known()
	DuelHud.hint(row)
	return true
end

-- Свободен ли он сейчас.
local function look(player: Player)
	local r = Net.Request("Duel.Can", player.UserId)
	if target == player and state ~= "wait" and not busy and r.code ~= "TooFast" then
		set(if r.ok then "ask" else r.code)
	end
end
local function press(ride: boolean)
	local player = target
	if not player or busy then
		return
	end
	busy = true
	if state == "wait" then
		set("load")
		Net.Request("Duel.Cancel")
		task.delay(0.6, look, player) -- отзывал уже не раз: звать снова можно не сразу
	elseif state == "ask" and ride and Hud.friend_ and DuelHud.world() > DuelHud.most(true) then
		-- До этого мира он доезжал, а «Скорости» после перерождения ещё не хватает: пусть выберет из тех, куда сани поедут.
		close();
		(Hud.friend_ :: any)(player)
	elseif state == "ask" then
		set("wait")
		local r = Net.Request("Duel.Ask", player.UserId, DuelHud.world(), ride)
		if target == player and not r.ok then
			set(if r.code == "TooFast" then "ask" else r.code)
		elseif target == player and state == "wait" and r.data and r.data.wait < Rules.ANSWER - 1 then
			set("wait", r.data.wait) -- его уже звали: осталось меньше
		end
	end
	busy = false
end

-- Карточка игрока: лицо, кубки, мир моей дорожки и кнопка.
function Duel.open(player: Player)
	if player == Env.player or not Hud.home() then
		return
	end
	close()
	Windows.close()
	known()
	target = player
	DuelHud.card(player, player.UserId, press, close)
	set("load")
	task.spawn(look, player)
end

local function answer(yes: boolean)
	local r = Net.Request("Duel.Answer", yes, DuelHud.world())
	if yes and not r.ok then
		Hud.fail("Duel.Answer", r.code)
	end
end

local function result(r: any, his: { id: number, name: string })
	rival = his.name
	local asked = false
	DuelHud.result(r, his, function()
		if asked then
			return
		end
		asked = true
		DuelHud.again("wait")
		if not Net.Request("Duel.Again", true).ok then
			DuelHud.again("gone")
		end
	end, function()
		task.spawn(Net.Request, "Duel.Again", false)
		DuelView.leave()
	end)
end

-- Табличка над ближайшим игроком в лагере.
local plate: BillboardGui? = nil
local over: Player? = nil
local function nearest(): (Player?, BasePart?)
	local me = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best, who, head = NEAR, nil :: Player?, nil :: BasePart?
	for _, player in if me then Env.players() else {} do
		local char = player ~= Env.player and player.Character
		local part = char and char:FindFirstChild("Head") :: BasePart?
		if part and me and not player:GetAttribute("Running") then
			local far = (part.Position - me.Position).Magnitude
			if far < best then
				best, who, head = far, player, part
			end
		end
	end
	return who, head
end
local function sign()
	local who, head: any = nil :: Player?, nil
	if Hud.free() and not target and not Hud.training then
		who, head = nearest()
	end
	local g = plate
	if not g then
		g = Ui.new("BillboardGui", { Name = "DuelPlate", Size = UDim2.fromOffset(120, 52), StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0), AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Active = true }, Env.gui) :: BillboardGui
		plate = g
		Ui.button(g :: BillboardGui, L.t("duel_ask"), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(112, 46), Ui.C.green, function()
			if over then
				Duel.open(over)
			end
		end, { anchor = Vector2.new(0.5, 0.5), px = 23 }).frame.Name = "RaceHim"
	end
	over = who
	local board = g :: BillboardGui
	board.Enabled, board.Adornee = who ~= nil, head
end

-- Договорились: карточек на экране больше нет.
function Duel.clear()
	target = nil
	DuelHud.closeCard()
	DuelHud.closeInvite()
	DuelHud.closeStrip()
	Windows.close()
	Hud.closeResult()
end

function Duel.leave() end -- закрывает дела лагеря, ставит Main

function Duel.init()
	DuelHud.init()
	DuelView.show = result
	Net.On("Duel.Invite", function(info: any)
		DuelHud.invite(info, answer)
	end)
	Net.On("Duel.Start", function(info: any)
		Duel.clear()
		Duel.leave()
		DuelView.begin(info)
	end)
	Net.On("Duel.Go", DuelView.go)
	Net.On("Duel.His", DuelView.push)
	Net.On("Duel.End", DuelView.finish)
	Net.On("Duel.Rematch", function()
		DuelHud.again("call")
	end)
	Net.On("Duel.Off", function(info: any)
		DuelHud.closeStrip()
		if DuelHud.off then
			DuelHud.off()
		end
		if info.kind == "bye" then
			DuelHud.again("gone")
		elseif info.kind == "broken" then
			DuelView.leave()
			Hud.toast(L.t("duel_broken"), nil, Ui.C.red)
		elseif info.kind == "gone" then
			DuelHud.closeInvite()
		else -- мой вызов не принят
			if target and state == "wait" then
				set(if info.kind == "busy" then "Busy" else "Cooldown")
			end
			if not Hud.home() then
				return -- уехал сам, не дождавшись: в заезде об этом не напоминаем
			end
			Hud.toast(L.t(if info.kind == "late" then "duel_late" else "duel_refused", info.name), nil, nil, true)
		end
	end)
	-- Друга на сервере нет: приглашение самого Roblox. С ним едет номер того, кто звал: войдя, друг попадёт к нему и в его сани (Together).
	local options = Instance.new("ExperienceInviteOptions")
	options.LaunchData, options.PromptMessage = Friends.pack(Env.player.UserId), L.t("to_prompt")
	task.spawn(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(Env.player)
		end)
		if ok and can then
			Hud.invite = function()
				Net.Send("Together.Open", DuelHud.world(true))
				pcall(function()
					SocialService:PromptGameInvite(Env.player, options)
				end)
			end
			Hud.who()
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		if player == target then
			close()
		end
	end)
	task.spawn(function()
		local n = 0
		while true do
			task.wait(0.25)
			n += 1
			sign()
			if not Hud.free() then
				DuelHud.closeHint()
			end
			-- Открыл окно или поехал: карточка не висит поверх.
			if target and not Hud.free() then
				close()
			elseif target and state == "wait" and os.clock() - since > Rules.ANSWER + 2 then
				set("load") -- ответ потерялся: карточка не ждёт вечно
				task.spawn(look, target :: Player)
			elseif target and n % 16 == 0 and state ~= "wait" then
				task.spawn(look, target :: Player)
			end
		end
	end)
end

return Duel
