--!strict
-- Походы и стройка лагеря: отправить, встретить, построить, сварить суп, протрубить, сесть на чужую карусель. Правила в Shared/Trek и Shared/Bluff.
-- Время серверное. Повторный запрос ничего не удваивает: поход, ступень и яйцо называются номером, занятое или уже взятое отвечает отказом.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bluff = require(Shared.Bluff)
local Rules = require(Shared.Trek)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Places = require(script.Parent.Places)
local Stats = require(script.Parent.Stats)

local T = Net.T
local Trek = {
	-- Проверки подставляют своё.
	now = function(): number
		return os.time()
	end,
	roll = function(): number
		return math.random()
	end,
	players = function(): { Player }
		return Players:GetPlayers()
	end,
}
local blown: { [number]: number } = {} -- когда трубили в рог участка
local seats: { [number]: Player } = {} -- кто на каком месте какой карусели
local eyes: { [number]: Player } = {} -- кто у чьей трубы

local function owner(plot: number): (Player?, { [string]: number })
	for _, player in Trek.players() do
		if player:GetAttribute("Plot") == plot then
			return player, Rules.read(player:GetAttribute("Camp") :: string?)
		end
	end
	return nil, {}
end
local function near(player: Player, plot: number, id: string): boolean
	return Places.near(player, (Bluff.at(plot, id) * CFrame.new(0, 3, 0)).Position, Bluff.REACH[id])
end
local function walk(player: Player, plot: number, id: string): number
	return math.clamp(Places.far(player, Bluff.at(plot, id) * Bluff.STAND[id]) / Bluff.WALK, 0.35, 2.4)
end

---------------------------------------------------------------------------
-- Карусель: садится любой, крутится, пока кто-то сидит
---------------------------------------------------------------------------
local function spin(plot: number)
	local host = owner(plot)
	if not host then
		return
	end
	local on = false
	for a in seats do
		on = on or Bluff.unpack(a) == plot
	end
	local now = Places.now()
	local s = Bluff.readSpin(host:GetAttribute("Spin") :: string?)
	local to = if on then Bluff.SPEED else 0
	if s.to ~= to then
		local turn, speed = Bluff.turn(s, now)
		host:SetAttribute("Spin", Bluff.writeSpin({ at = now, turn = turn, from = speed, to = to }))
	end
end
local function sit(player: Player, kind: string, plot: number)
	local host, camp = owner(plot)
	local stage = camp.wheel or 0
	if kind ~= "sit" or not host or stage == 0 or not near(player, plot, "wheel") then
		return
	end
	-- Ближнее из свободных: к дальнему пришлось бы идти сквозь середину.
	local at, spun = Bluff.at(plot, "wheel"), Bluff.readSpin(host:GetAttribute("Spin") :: string?)
	local best, close = nil :: number?, math.huge
	for i = 1, Rules.SEATS[stage] do
		local far = Places.far(player, at * Bluff.ride(stage, i, (Bluff.turn(spun, Places.now() + 1))).Position)
		if not seats[Bluff.pack(plot, i)] and far < close then
			best, close = i, far
		end
	end
	if best then
		local a = Bluff.pack(plot, best)
		seats[a] = player
		Places.set(player, "wheel", "sit", a, math.clamp((close - 3) / Bluff.WALK, 0.35, 2.4))
		spin(plot)
	end
end
local function off(list: { [number]: Player }): (Player, Places.Busy) -> ()
	return function(player: Player, b: Places.Busy)
		if list[b.a] == player then
			list[b.a] = nil
		end
		if list == seats then
			spin((Bluff.unpack(b.a)))
		end
	end
end
-- Хозяин ушёл или место снесли: с пустого не свисают.
local function check()
	for a, player in table.clone(seats) do
		if not owner((Bluff.unpack(a))) then
			Places.clear(player)
		end
	end
	for plot, player in table.clone(eyes) do
		if not owner(plot) then
			Places.clear(player)
		end
	end
end

---------------------------------------------------------------------------
-- Котёл, рог, труба
---------------------------------------------------------------------------
-- Миска из сваренного супа: у хозяина "вид:до какой секунды", у того, кто съел, то же самое в "Ate".
local function pot(host: Player?): (number, number)
	local kind, till = string.match(host and host:GetAttribute("Soup") :: string? or "", "^(%d):(%d+)$")
	return tonumber(kind) or 0, tonumber(till) or 0
end
local function eat(player: Player, kind: string, plot: number)
	local soup, till = pot((owner(plot)))
	if kind ~= "eat" or till <= Trek.now() or not near(player, plot, "kettle") then
		return
	end
	local way = walk(player, plot, "kettle")
	Places.set(player, "kettle", "eat", plot, way, way + Bluff.EAT, true)
	player:SetAttribute("Ate", `{soup}:{Trek.now() + Bluff.ATE}`)
end
local function blow(player: Player, kind: string, plot: number)
	local host, camp = owner(plot)
	local now = Places.now()
	if kind ~= "blow" or not host or (camp.horn or 0) == 0 or now - (blown[plot] or -math.huge) < Rules.HORN or not near(player, plot, "horn") then
		return
	end
	blown[plot] = now
	local way = walk(player, plot, "horn")
	Places.set(player, "horn", "blow", plot, way, way + Bluff.BLOW, true)
end
local function look(player: Player, kind: string, plot: number)
	local host, camp = owner(plot)
	if kind == "look" and host and (camp.scope or 0) > 0 and not eyes[plot] and near(player, plot, "scope") then
		eyes[plot] = player
		Places.set(player, "scope", "look", plot, walk(player, plot, "scope"))
	end
end

---------------------------------------------------------------------------
-- Походы и стройка
---------------------------------------------------------------------------
local function ready(player: Player): P.Data?
	local data = P.get(player)
	return if data and data.Intro then data else nil
end
local function send(player: Player, slot: number, uid: string, world: number, long: boolean): Net.Result
	local data = ready(player)
	if not data then
		return Net.fail("NotReady")
	end
	local pet = data.Pets[uid]
	if not pet then
		return Net.fail("NotOwned")
	end
	if world > P.world(data) then
		return Net.fail("Locked")
	end
	if table.find(data.Team, uid) then
		return Net.fail("InTeam")
	end
	local why = Rules.send(data.Trek, slot, uid, pet, world, long, Trek.now())
	if why then
		return Net.fail(why)
	end
	P.changed(player)
	local out = data.Trek.Out[slot]
	return Net.ok({ at = out.at, n = out.n })
end
local function take(player: Player, slot: number): Net.Result
	local data = ready(player)
	if not data then
		return Net.fail("NotReady")
	end
	local why, got = Rules.take(data.Trek, slot, Trek.now(), Trek.roll(), Trek.roll())
	if why or not got then
		return Net.fail(why or "Empty")
	end
	Stats.trek(player, "Trek back", got.n, Zones.list[got.w].id)
	P.changed(player)
	return Net.ok(got)
end
local function build(player: Player, id: string, stage: number): Net.Result
	local data = ready(player)
	if not data then
		return Net.fail("NotReady")
	end
	local why = Rules.build(data.Trek, id, stage)
	if why then
		return Net.fail(why)
	end
	Stats.trek(player, "Built", stage, id)
	P.changed(player)
	if id == "stove" then
		Pets.fillNests(player)
	end
	return Net.ok()
end
-- Варит хозяин: вещи того мира, из которого последняя ступень котла.
local function soup(player: Player): Net.Result
	local data = ready(player)
	local stage = if data then Rules.level(data.Trek, "kettle") else 0
	if not data or stage == 0 then
		return Net.fail("Locked")
	end
	local _, till = pot(player)
	if till > Trek.now() then
		return Net.fail("Busy")
	end
	if not Rules.pay(data.Trek, Rules.byId.kettle.world[stage], Rules.SOUP.cost) then
		return Net.fail("NotEnough")
	end
	player:SetAttribute("Soup", `{stage}:{Trek.now() + Rules.SOUP.time}`)
	P.changed(player)
	return Net.ok()
end
-- Кто стоит на памятнике. Первая фигура бесплатно, пока её не выбирали, там вожак упряжки.
local function stand(player: Player, uid: string): Net.Result
	local data = ready(player)
	local pet = data and data.Pets[uid]
	if not data or not pet then
		return Net.fail("NotOwned")
	end
	local new = `{pet.s}:{pet.m}` .. (if pet.g then ":" .. pet.g else "")
	if Rules.level(data.Trek, "stand") == 0 then
		return Net.fail("Locked")
	end
	if data.Trek.Stand == new then
		return Net.fail("Done")
	end
	if data.Trek.Stand and not Rules.pay(data.Trek, 1, Rules.STATUE) then
		return Net.fail("NotEnough")
	end
	data.Trek.Stand = new
	P.changed(player)
	return Net.ok()
end

function Trek.Init()
	Net.Handle("Trek.Send", { rate = { burst = 6, perSecond = 2 }, args = { T.integer(1, Rules.SLOTS), T.guid, T.integer(1, #Rules.GOODS), T.boolean }, handler = send })
	Net.Handle("Trek.Take", { rate = { burst = 6, perSecond = 2 }, args = { T.integer(1, Rules.SLOTS) }, handler = take })
	Net.Handle("Trek.Build", { rate = { burst = 4, perSecond = 1 }, args = { T.key(Rules.byId), T.integer(1, Rules.STAGES) }, handler = build })
	Net.Handle("Trek.Soup", { rate = { burst = 3, perSecond = 0.5 }, args = {}, handler = soup })
	Net.Handle("Trek.Stand", { rate = { burst = 4, perSecond = 1 }, args = { T.guid }, handler = stand })
	Places.add("wheel", { use = sit, gone = off(seats), tick = check })
	Places.add("scope", { use = look, gone = off(eyes) })
	Places.add("kettle", { use = eat })
	Places.add("horn", { use = blow })
end
return Trek
