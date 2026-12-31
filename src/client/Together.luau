--!strict
-- Друзья со стороны игрока: кого позвать одним нажатием, что показать, пока друг думает или едет, встреча того, кто вошёл по приглашению.
-- Карточки рисует DuelHud, кнопки Hud, решает сервер (Game/Together).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local DuelHud = require(script.Parent.DuelHud)
local Duo = require(script.Parent.Duo)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Windows = require(script.Parent.Windows)

local Together = {}
local busy = false -- ответ сервера ещё в пути
local waiting = false -- на экране полоска «ждём ответа»: зов можно отозвать
local going = 1 -- в какой мир зовём
local called: { [number]: boolean } = {} -- кого зовём сейчас: в сани влезают двое, один сзади, другой на ватрушке
local picking = false -- открыт выбор попутчика
local calling: { () -> () } = {} -- что показать, когда игрок вернётся в лагерь: в заезде поверх дороги ничего не пишем

-- Кто на сервере: друзья первыми. Без тех, кого уже зовём.
local function mates(): ({ Player }, number)
	local near = State.data and State.data.pals or {}
	local out: { Player } = {}
	for _, player in Env.players() do
		if player ~= Env.player and table.find(near, player.Name) and not (waiting and called[player.UserId]) then
			table.insert(out, player)
		end
	end
	local pals = #out
	for _, player in Env.players() do
		if player ~= Env.player and not table.find(near, player.Name) and not (waiting and called[player.UserId]) then
			table.insert(out, player)
		end
	end
	return out, pals
end

local function stop()
	waiting = false
	table.clear(called)
	DuelHud.closeStrip()
	task.spawn(Net.Request, "Duel.Cancel")
end
local function ask(id: number, name: string, wait: number, world: number, also: DuelHud.Mate?)
	if not waiting then
		table.clear(called)
	end
	waiting, called[id], going = true, true, world
	if also then
		called[also.id] = true
	end
	local n = 0
	for _ in called do
		n += 1
	end
	-- Пока он думает, можно позвать и третьего.
	DuelHud.strip(id, name, "to_ask", wait, stop, if n < 2 and #mates() > 0 then function()
		Together.press()
	end else nil, also, world)
end

-- Второй зовётся тем же нажатием: кто согласился первым, ждёт его ответа, и сани не уезжают без него.
function Together.call(player: Player, second: Player?)
	if busy then
		return
	end
	busy, picking = true, false
	DuelHud.closeCard()
	Windows.close()
	Hud.closeResult()
	local asked: { DuelHud.Mate }, wait = {}, 0
	local world = if waiting then going else DuelHud.world(true)
	for _, who in { player, second :: any } :: { Player } do
		local r = Net.Request("Together.Call", who.UserId, world)
		if not r.ok then
			local word = "duel_" .. r.code
			Hud.toast(`{who.DisplayName}: {L.t(if L.t(word) ~= word then word else "duel_failed")}`, nil, Ui.C.red, true)
		elseif r.data and r.data.later then
			Hud.toast(L.t("to_later", who.DisplayName), nil, nil, true)
		elseif r.data and r.data.wait and r.data.wait > 0 then
			wait = r.data.wait
			table.insert(asked, { id = who.UserId, name = who.DisplayName, busy = false, pal = false })
		else
			break -- он сам уже звал меня: едем, второго звать поздно
		end
	end
	busy = false
	local one = asked[1]
	if one and Hud.home() then
		ask(one.id, one.name, wait, world, asked[2])
	end
end

-- Одна кнопка на всё: друг здесь один, здесь есть кто-то ещё, никого нет. who: этот отмечен сразу.
function Together.press(who: Player?)
	local list, pals = mates()
	if #list == 0 then
		if Hud.invite then
			Hud.invite()
		end
		return
	elseif #list == 1 and pals == 1 and (waiting or DuelHud.most(true) == 1) then
		Together.call(list[1]) -- мир выбирать не из чего
		return
	end
	local at = who and table.find(list, who)
	if at then
		table.insert(list, 1, table.remove(list, at) :: Player)
		pals += if at > pals then 1 else 0
	end
	local mark = if at or #list == 1 then 1 else nil
	list = table.move(list, 1, math.min(#list, 7), 1, {}) :: { Player }
	local rows: { DuelHud.Mate } = {}
	for i, player in list do
		table.insert(rows, { id = player.UserId, name = player.DisplayName, busy = player:GetAttribute("Running") == true, pal = i <= pals })
	end
	Windows.close()
	Hud.closeResult()
	picking = true
	DuelHud.pick(rows, if waiting then 1 else 2, function(picked: { number })
		Together.call(list[picked[1]], list[picked[2]])
	end, if Hud.invite then function()
		DuelHud.closeCard();
		(Hud.invite :: any)()
	end else nil, DuelHud.closeCard, function()
		DuelHud.closeCard()
		Duo.show(nil, true)
	end, mark, if waiting then going else nil)
end

local function mate(): (string?, Player?)
	local list, pals = mates()
	if #list == 1 and pals == 1 then
		return "one", list[1]
	end
	return if #list > 0 then "many" elseif Hud.invite then "out" else nil, nil
end

-- Показать сейчас или когда вернётся в лагерь и закроет окна.
local function later(show: () -> ())
	if Hud.free() then
		show()
	else
		table.insert(calling, show)
		if #calling > 3 then
			table.remove(calling, 1)
		end
	end
end

function Together.init()
	Hud.mate, Hud.friend_ = mate, Together.press :: any
	DuelHud.off = function()
		waiting = false
		table.clear(called)
	end
	-- Я согласился, а каюр зовёт ещё и третьего.
	Net.On("Together.Wait", function(info: any)
		if Hud.home() then
			DuelHud.strip(info.id, info.name, "to_third", info.wait)
		end
	end)
	-- Зов, который ждал: карточка у друга уже на экране.
	Net.On("Together.Now", function(info: any)
		if Hud.home() then
			Hud.closeResult()
			ask(info.id, info.name, info.wait, info.world)
		end
	end)
	Net.On("Together.Off", function(info: any)
		later(function()
			Hud.toast(L.t(if info.kind == "left" then "to_left" else "to_late", info.name), nil, nil, true)
		end)
	end)
	-- Ко мне пришёл друг. Новичок сперва смотрит начало игры.
	Net.On("Together.Came", function(info: any)
		later(function()
			DuelHud.strip(info.id, info.name, if info.new then "to_learn" else "to_here")
		end)
	end)
	-- Я пришёл к другу: встаю рядом с ним. Он сам в заезде: карточка подождёт.
	Net.On("Together.Here", function(info: any)
		State.near = info.plot
		later(function()
			-- Ещё не поставлен (вход, первая погоня): туда его поставит тот, кто ставит.
			local char = Env.player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if State.near and root then
				Hud.fade(function()
					root.CFrame = State.landing()
				end)
			end
		end)
		if info.busy and State.data and State.data.intro then
			later(function()
				DuelHud.strip(info.id, info.name, "to_on_ride")
			end)
		end
	end)
	Net.On("Together.Lost", function()
		later(function()
			Hud.toast(L.t("to_lost"))
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			Hud.friends()
			if Hud.home() then
				local show = calling[1]
				if show and Hud.free() then
					table.remove(calling, 1)
					show()
				end
			else
				if waiting then
					stop() -- поехал, не дождавшись: друга зря не держим
				end
				if picking then
					picking = false
					DuelHud.closeCard()
				end
			end
		end
	end)
end

return Together
