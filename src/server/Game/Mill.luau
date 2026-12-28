--!strict
-- Игра на беговой дорожке на сервере: выдаёт зерно и сам проигрывает присланные ряды и прыжки (Shared.Mill).
-- Больше, чем лежит на ленте, получить нельзя, а время игры не обгоняет часы сервера. Прежние ×2 за бег идут своим чередом из Progress.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Mill)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local PlayerData = require(ServerScriptService:WaitForChild("LihFolk").PlayerData)
local P = require(script.Parent.Profile)
local Runs = require(script.Parent.Runs)
local Drill = require(script.Parent.Drill)
local Progress = require(script.Parent.Progress)
local Watch = require(script.Parent.Watch)
local ID = Net.T.integer(1, 2 ^ 31)

-- now: проверки подставляют свои часы.
local Mill = { now = os.clock }

-- id: номер игры, посылки прошлой в новую не попадают. credit: сколько секунд игры ещё можно оплатить, heard: когда пришла прошлая посылка, left: когда сошёл с ленты.
type Game = { id: number, play: Rules.Play, started: number, credit: number, heard: number, left: number? }
local active: { [Player]: Game } = {}
local count = 0
local random = Random.new()
local AHEAD = 0.5 -- на столько часы игрока могут спешить
-- Дольше этого без посылок время игры не копится: иначе его набирали бы в стороне и сдавали разом по нынешнему приросту.
-- Клиент шлёт раз в полторы секунды, остальное запас на обрыв связи.
Mill.HOLD = 12

Mill.TAIL = 2 -- «Стоп» сразу уводит с ленты, а последний кусок игры ещё в пути: столько секунд он принимается

local function free(player: Player): boolean
	return not Runs.isRunning(player) and not Drill.busy(player)
end
-- Идёт ли ещё игра: игрок на ленте или только что с неё сошёл.
local function alive(player: Player, game: Game): boolean
	game.left = if Progress.onMill(player) then nil else game.left or Mill.now()
	return free(player) and (game.left == nil or Mill.now() - game.left < Mill.TAIL)
end

-- Раз в секунду: кто сошёл со своей ленты, у того игра кончилась, даже если посылок нет.
function Mill.sweep()
	for player, game in active do
		if not alive(player, game) then
			active[player] = nil
		end
	end
end

function Mill.busy(player: Player): boolean
	return active[player] ~= nil
end

function Mill.Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
	end)
	P.Away:Connect(function(player: Player)
		active[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			Mill.sweep()
		end
	end)
	Net.Handle("Mill.Start", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			if not P.get(player) then
				return Net.fail("NotReady")
			end
			-- Игра начинается сама, едва игрок встал: место персонажа доходит сюда чуть позже запроса.
			local till = os.clock() + 1.5
			while not Progress.onMill(player) and os.clock() < till do
				task.wait(0.05)
			end
			if not Progress.onMill(player) or not free(player) then
				return Net.fail("Busy")
			end
			local seed, now = random:NextInteger(1, 1e6), Mill.now()
			count += 1
			active[player] = { id = count, play = Rules.new(seed), started = now, credit = AHEAD, heard = now }
			return Net.ok({ seed = seed, id = count })
		end,
	})
	-- Раз в полторы секунды: докуда доиграно и что нажато. Ответ: сколько «Скорости» прибавилось.
	Net.Handle("Mill.Play", {
		rate = { burst = 6, perSecond = 2 },
		args = { ID, Rules.valid },
		handler = function(player: Player, id: number, b: buffer)
			local game, data, profile = active[player], P.get(player)
			if not game or not data or game.id ~= id then
				return Net.fail("Late") -- хвост прошлой игры: нынешнюю не трогает
			elseif not alive(player, game) then
				active[player] = nil
				return Net.fail("Late")
			end
			local now, from = Mill.now(), game.play.t
			local turned, jumped = game.play.turned, game.play.jumped
			local seconds = Rules.replay(game.play, b, now - game.started + AHEAD)
			if not seconds then
				active[player] = nil
				Watch.report(player, "bad", "игра на дорожке")
				return Net.fail("Late")
			end
			if game.play.turned ~= turned or game.play.jumped ~= jumped then
				Progress.wake(player)
			end
			-- Время сверх запаса проигрывается, но не оплачивается: честного с плохой сетью игра не бросает.
			game.credit = math.min(Mill.HOLD, game.credit + now - game.heard)
			game.heard = now
			local spent = game.play.t - from
			local paid = math.min(spent, game.credit)
			game.credit -= paid
			local gain = if spent > 0 and Progress.awake(player) then seconds * paid / spent * P.rate(player, data) else 0
			if gain > 0 then
				Progress.addSpeed(data, gain)
				PlayerData.MarkDirty(profile)
				player:SetAttribute("Speed", data.Speed)
			end
			data.Mill = math.max(data.Mill, game.play.best)
			return Net.ok({ gain = gain, speed = data.Speed })
		end,
	})
	Net.Handle("Mill.Stop", {
		rate = { burst = 4, perSecond = 1 },
		args = { ID },
		handler = function(player: Player, id: number)
			local game = active[player]
			if game and game.id == id then
				active[player] = nil
			end
			return Net.ok()
		end,
	})
end

return Mill
