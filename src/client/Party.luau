--!strict
-- Упряжка: сани и питомцы впереди. Одинаково рисует свои сани и сани других игроков.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Animator = require(script.Parent.Animator)
local Fx = require(script.Parent.Fx)

local Party = {}
Party.__index = Party
local MAX_SHOWN = 6

type Puller = { rig: Rig.Rig, ahead: number, lane: number, x: number, rope: Part }
export type Party = {
	sled: Rig.Rig, pets: { Puller }, seat: Vector3, frame: CFrame, tilt: number, bounce: number,
	snow: ParticleEmitter, fire: ParticleEmitter, holder: Part, trails: { Trail },
	update: (Party, number, number, number, number, number, number, Animator.Mood) -> (),
	destroy: (Party) -> (),
}

-- "вид:мутация,вид:мутация" -> список.
function Party.parse(text: string?): { { s: string, m: string } }
	local out = {}
	for species: any, mutation: any in string.gmatch(text or "", "([%w_]+):(%w+)") do
		if PetData.pets[species] then
			table.insert(out, { s = species, m = mutation })
		end
	end
	return out
end

function Party.sledFor(runners: number): string
	return if runners >= 18 then "sled_rocket" elseif runners >= 8 then "sled_steel" else "sled_wood"
end

function Party.petRig(species: string, mutation: string, height: number): Rig.Rig
	local pet = PetData.pets[species]
	local rig = Rig.new(pet.model, height, pet.colors, mutation, pet.id)
	Fx.aura(rig, pet.rarity, mutation, pet.colors.Glow or pet.colors.Accent)
	return rig
end

function Party.new(team: { { s: string, m: string } }, runners: number): Party
	local self: any = setmetatable({ pets = {}, tilt = 0, bounce = 0, frame = CFrame.identity }, Party)
	self.sled = Rig.new(Party.sledFor(runners))
	self.seat = (self.sled.model:GetAttribute("seat") :: Vector3?) or Vector3.new(0, 2.4, 0.6)

	table.sort(team, function(a, b)
		return PetData.pets[a.s].size > PetData.pets[b.s].size
	end)
	local ahead = self.sled.size.Z / 2 + 3
	for i = 1, math.min(#team, MAX_SHOWN), 2 do
		local pair = { team[i], team[i + 1] }
		local length = 0
		for k, row in pair do
			local size = PetData.pets[row.s].size
			local rig = Party.petRig(row.s, row.m, 5.8 + (size - 5) * 0.5)
			local lane = if #pair == 1 then 0 else (if k == 1 then -1 else 1) * (rig.size.X * 0.5 + 0.9)
			length = math.max(length, rig.size.Z)
			local rope = Make.part(Vector3.new(0.28, 0.28, 1), CFrame.identity, Color3.fromHex("FF4D5E"), Rig.root)
			rope.CastShadow = false
			table.insert(self.pets, { rig = rig, ahead = ahead + rig.size.Z / 2, lane = lane, x = 0, rope = rope })
		end
		ahead += length + 1.4
	end
	self.length = ahead

	self.holder = Make.anchor(CFrame.identity, Rig.root)
	self.snow = Make.emitter(self.holder, { color = Color3.new(1, 1, 1), size = 2.2, life = 0.7, speed = 14, spread = 40, rate = 40, smoke = true, gravity = -6 })
	self.fire = Make.emitter(self.holder, { color = Color3.fromHex("5CF0FF"), color2 = Color3.fromHex("FF6BF2"), size = 4.5, life = 0.4, speed = 30, spread = 18, rate = 90, glow = 1 })
	self.fire.Enabled = false
	self.trails = {}
	for side = -1, 1, 2 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(side * 2.4 - 0.5, 0.2, 0), Vector3.new(side * 2.4 + 0.5, 0.2, 0)
		a.Parent, b.Parent = self.holder, self.holder
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.45, 1)
		trail.Lifetime = 0.8
		trail.Parent = self.holder
		table.insert(self.trails, trail)
	end
	return self
end

function Party.setFire(self: any, on: boolean)
	self.fire.Enabled = on
end

-- d, x, y — положение саней на трассе; v — скорость; vx — боковая скорость.
function Party.update(self: any, dt: number, d: number, x: number, y: number, v: number, vx: number, mood: Animator.Mood)
	local k = 1 - math.exp(-dt * 10)
	self.tilt += (vx / 60 - self.tilt) * k
	local air = y > 0.4
	self.bounce = if air then 0.12 else 0.05 * math.sin(os.clock() * 19)
	local at = Path.frame(d, x, y + 0.1 + self.bounce * 0.8)
	self.frame = at * CFrame.Angles(if air then 0.1 else 0, -self.tilt * 0.35, -self.tilt * 0.3)
	self.sled:place(self.frame)
	self.holder.CFrame = self.frame * CFrame.new(0, 0.4, self.sled.size.Z / 2)
	self.snow.Enabled = not air and v > 20
	for _, trail in self.trails do
		trail.Enabled = not air
	end
	local hitch = (self.frame * CFrame.new(0, 1.6, -self.sled.size.Z / 2)).Position
	for _, p in self.pets do
		-- Передние поворачивают первыми, задние тянутся следом.
		local lead = math.clamp(p.ahead / 30, 0.3, 1.2)
		p.x += (x + vx * 0.09 * lead - p.x) * (1 - math.exp(-dt * (15 - 2 * lead)))
		local petAt = Path.frame(d + p.ahead, math.clamp(p.x + p.lane, -29, 29), y) * CFrame.Angles(0, -vx / 95, 0)
		Animator.step(p.rig, dt, petAt, if air and mood ~= "trip" then "air" else mood, v)
		local neck = (petAt * CFrame.new(0, p.rig.height * 0.33, p.rig.size.Z * 0.2)).Position
		local gap = neck - hitch
		p.rope.Size = Vector3.new(0.28, 0.28, gap.Magnitude)
		p.rope.CFrame = CFrame.lookAt(hitch + gap / 2, neck)
	end
end

function Party.seatFrame(self: any): CFrame
	return self.frame * CFrame.new(self.seat)
end

function Party.destroy(self: any)
	self.sled:destroy()
	for _, p in self.pets do
		p.rig:destroy()
		p.rope:Destroy()
	end
	self.holder:Destroy()
end

return Party
