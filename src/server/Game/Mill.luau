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

-- now: проверки подставляют свои часы.
local Mill = { now = os.clock }

type Game = { play: Rules.Play, started: number }
local active: { [Player]: Game } = {}
local random = Random.new()
local AHEAD = 0.5 -- на столько часы игрока могут спешить

-- Стоит ли игрок на дорожке и не занят ли другим делом.
local function free(player: Player): boolean
	return Progress.onMill(player) and not Runs.isRunning(player) and not Drill.busy(player)
end

function Mill.busy(player: Player): boolean
	return active[player] ~= nil
end

function Mill.Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
	end)
	Net.Handle("Mill.Start", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			if not P.get(player) then
				return Net.fail("NotReady")
			end
			if not free(player) then
				return Net.fail("Busy")
			end
			local seed = random:NextInteger(1, 1e6)
			active[player] = { play = Rules.new(seed), started = Mill.now() }
			return Net.ok({ seed = seed })
		end,
	})
	-- Раз в полторы секунды: докуда доиграно и что нажато. Ответ: сколько «Скорости» прибавилось.
	Net.Handle("Mill.Play", {
		rate = { burst = 6, perSecond = 2 },
		args = { Rules.valid },
		handler = function(player: Player, b: buffer)
			local game, data, profile = active[player], P.get(player)
			if not game or not data or not free(player) then
				active[player] = nil
				return Net.fail("Late")
			end
			local seconds = Rules.replay(game.play, b, Mill.now() - game.started + AHEAD)
			if not seconds then
				active[player] = nil
				Watch.report(player, "bad", "игра на дорожке")
				return Net.fail("Late")
			end
			local gain = seconds * P.rate(player, data)
			if gain > 0 then
				Progress.addSpeed(data, gain)
				PlayerData.MarkDirty(profile)
				player:SetAttribute("Speed", data.Speed)
			end
			return Net.ok({ gain = gain, speed = data.Speed, streak = game.play.streak })
		end,
	})
	Net.Handle("Mill.Stop", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			active[player] = nil
			return Net.ok()
		end,
	})
end

return Mill
