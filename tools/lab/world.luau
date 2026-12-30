-- Кусок Roblox, которого хватает зверю двора: Instance, Enum, game, require. Модули игры из src читаются как есть, звук и искры заглушены.
-- Возвращает { mod, shared, source, models }: mod("Play") берёт src/client/Play.luau.
local World = {}
local V3 = Vector3.new
local E: any = setmetatable({}, { __index = function(_, kind) return setmetatable({}, { __index = function(_, name) return if kind == "RotationOrder" then name else kind .. "." .. name end }) end })
local function hsv(h, s, v) local i = math.floor(h * 6) local f = h * 6 - i local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s) i %= 6
	if i == 0 then return v, t, p elseif i == 1 then return q, v, p elseif i == 2 then return p, v, t elseif i == 3 then return p, q, v elseif i == 4 then return t, p, v end return v, p, q end
local C3 = {} C3.__index = C3
function C3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3) end
function C3.fromRGB(r, g, b) return C3.new(r / 255, g / 255, b / 255) end
function C3.fromHex(x) x = string.gsub(x, "#", "") local n = tonumber(x, 16) return C3.fromRGB(n // 65536, n // 256 % 256, n % 256) end
function C3.fromHSV(h, s, v) return C3.new(hsv(h, s, v)) end
function C3:Lerp(o, k) return C3.new(self.R + (o.R - self.R) * k, self.G + (o.G - self.G) * k, self.B + (o.B - self.B) * k) end
function C3:ToHSV() local M, m = math.max(self.R, self.G, self.B), math.min(self.R, self.G, self.B) return 0, if M > 0 then (M - m) / M else 0, M end
local PART = { MeshPart = true, Part = true }
local I = {}
local function world(o: any): CFrame local p = rawget(o, "Parent") return (if p and p.ClassName == "Bone" then world(p) elseif p and PART[p.ClassName] then p.CFrame else CFrame.identity) * o.CFrame end
local meta = { __index = function(o, k) if I[k] then return I[k] elseif k == "WorldCFrame" then return world(o) elseif k == "Position" and rawget(o, "CFrame") then return o.CFrame.Position end
	for _, c in rawget(o, "_k") do if c.Name == k then return c end end return nil end,
	__newindex = function(o, k, v) if k == "Parent" then local was = rawget(o, "_p") if was then table.remove(was._k, table.find(was._k, o)) end rawset(o, "_p", v) if v then table.insert(v._k, o) end else rawset(o, k, v) end end }
local function new(class: string): any local o = { ClassName = class, Name = class, _k = {}, _a = {}, _p = false } if PART[class] then o.CFrame, o.Size, o.Color = CFrame.identity, Vector3.one, C3.new(1, 1, 1) elseif class == "Bone" then o.CFrame, o.Transform = CFrame.identity, CFrame.identity elseif class == "Model" then o._s = 1 end return setmetatable(o, meta) end
local getParent = meta.__index
meta.__index = function(o, k) if k == "Parent" then return rawget(o, "_p") or nil end return getParent(o, k) end
world = function(o) local p = o.Parent return (if p and p.ClassName == "Bone" then world(p) elseif p and PART[p.ClassName] then p.CFrame else CFrame.identity) * o.CFrame end
function I:GetChildren() return table.clone(self._k) end
function I:GetDescendants() local out = {} local function go(o) for _, c in o._k do table.insert(out, c) go(c) end end go(self) return out end
function I:FindFirstChild(n) for _, c in self._k do if c.Name == n then return c end end return nil end
I.WaitForChild = I.FindFirstChild
function I:FindFirstChildOfClass(n) for _, c in self._k do if c.ClassName == n then return c end end return nil end
function I:IsA(c) return self.ClassName == c or c == "BasePart" and PART[self.ClassName] == true or c == "Instance" end
function I:GetAttribute(n) return self._a[n] end
function I:SetAttribute(n, v) self._a[n] = v end
function I:GetAttributes() return self._a end
function I:Destroy() self.Parent = nil end
function I:Clone() local map = {} local function go(o) local c = new(o.ClassName) for k, v in next, o do if k ~= "_k" and k ~= "_p" and k ~= "_a" then rawset(c, k, v) end end c._a = table.clone(o._a) map[o] = c for _, x in o._k do go(x).Parent = c end return c end local c = go(self) if c.PrimaryPart then c.PrimaryPart = map[c.PrimaryPart] end return c end
function I:GetScale() return self._s end
function I:ScaleTo(k) local r = k / self._s self._s = k for _, o in self:GetDescendants() do if o.CFrame then o.CFrame = CFrame.new(o.CFrame.Position * r) * o.CFrame.Rotation end if o.Size then o.Size *= r end end end
local function build(d: any): any local o = new(d.c) o.Name = d.n if d.cf then o.CFrame = d.cf end if d.size then o.Size = d.size end for k, v in d.a or {} do o._a[k] = v end for i, k in d.k or {} do local c = build(k) c.Parent = o if d.main == i then o.PrimaryPart = c end end return o end

local root = new("Folder")
local Models, Workspace = new("Folder"), new("Workspace")
Models.Name, Workspace.Name = "Models", "Workspace"
Workspace.CurrentCamera = { CFrame = CFrame.new(0, 12, 60), FieldOfView = 70, ViewportSize = V3(844, 390, 0) }
function Workspace:BulkMoveTo(parts, frames) for i, p in parts do p.CFrame = frames[i] end end
World.camera = Workspace.CurrentCamera
World.player = { _a = { Plot = 1 }, GetAttribute = function(o, k) return o._a[k] end, UserId = 1, Name = "lab" }
local none: any = setmetatable({}, { __index = function() return function() return nil end end })
local real: any = table.clone(math) real.random = function(a, b) World.seed = (World.seed * 16807) % 2147483647 local u = World.seed / 2147483647 return if not a then u elseif b then a + math.floor(u * (b - a + 1)) else 1 + math.floor(u * a) end
real.noise = math.noise
World.seed = 7
World.sparks = {} :: { any }
local dice = 1
local function Random2() dice = (dice * 48271) % 2147483647 return dice / 2147483647 end
local SHIM: { [string]: any } = {
	Env = { player = World.player, test = true, camera = function() return Workspace.CurrentCamera end, players = function() return { World.player } end, safe = function(f, ...) f(...) end },
	Fx = setmetatable({ burst = function(at, count, o) -- брызги сцен видны на лентах
		local r = Random2
		for _ = 1, count do
			local tilt, turn = (r() ^ 0.5) * math.rad(math.min(o.spread or 180, 180)), r() * 2 * math.pi
			local dir = at:VectorToWorldSpace(V3(math.sin(tilt) * math.cos(turn), math.cos(tilt), math.sin(tilt) * math.sin(turn)))
			table.insert(World.sparks, { p = at.Position, v = dir * o.speed * (0.5 + 0.5 * r()), g = o.gravity or 0, life = o.life * (0.6 + 0.4 * r()), age = 0, size = o.size, smoke = o.smoke, tex = o.tex, drag = o.drag or 0, color = if r() < 0.5 then o.color else o.color2 or o.color })
		end
	end }, getmetatable(none)), Sound = none, Solids = {}, Plots = { yard = function() return CFrame.identity end }, Palettes = {},
	Make = { support = function() end, part = function(size, at, color, parent, material, shape) local p = new("Part") p.Size, p.CFrame, p.Color, p.Material, p.Shape, p.Parent = size, at, color, material, shape, parent return p end },
}
local loaded: { [string]: any } = {}
local get
local function path(dir: string): any return setmetatable({ _dir = dir }, { __index = function(o, k) if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return o[n] end elseif k == "Parent" then return path((string.gsub(dir, "/[^/]+$", ""))) end return path(dir .. "/" .. k) end }) end
local ReplicatedStorage: any = setmetatable({ Shared = path("src/shared"), Models = Models }, { __index = function(o, k) if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return rawget(o, n) end end return nil end })
local game = { GetService = function(_, n) return if n == "ReplicatedStorage" then ReplicatedStorage elseif n == "Workspace" then Workspace else none end }
local ENV: any = ({ game = game, workspace = Workspace, Enum = E, Color3 = C3, Instance = { new = function(c, p) local o = new(c) if p then o.Parent = p end return o end }, math = real,
	task = { spawn = function(f, ...) f(...) end, delay = function() end, wait = function() end, defer = function(f, ...) f(...) end, cancel = function() end }, warn = function(...) OOPS = OOPS or {} table.insert(OOPS, table.concat({ ... }, " ")) print(...) end, tick = os.clock, require = function(p) return get(p._dir) end })
for _, name in { "Vector3", "CFrame", "table", "string", "os", "coroutine", "bit32", "buffer", "vector", "utf8", "debug", "print", "error", "assert", "type", "typeof", "next", "pairs", "ipairs", "select", "unpack", "rawget", "rawset", "rawequal", "rawlen", "setmetatable", "getmetatable", "tonumber", "tostring", "pcall", "xpcall", "lab" } do ENV[name] = (getfenv() :: any)[name] end
ENV._G = {}
ENV.RaycastParams = { new = function() return {} end }
ENV.NumberRange, ENV.NumberSequence, ENV.ColorSequence, ENV.UDim2, ENV.TweenInfo = none, none, none, none, none
ENV.Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, { __index = function(o, k) return if k == "Magnitude" then math.sqrt(o.X * o.X + o.Y * o.Y) else nil end }) end }
get = function(file: string): any
	local name = string.match(file, "[^/]+$") :: string
	if loaded[file] ~= nil then return loaded[file] end
	if SHIM[name] then loaded[file] = SHIM[name] return SHIM[name] end
	if name == "Party" then -- одна сборка зверя, без упряжки
		local Rig, Pets = get("src/client/Rig"), get("src/shared/PetData")
		loaded[file] = { reach = function(p, base, share) return (base + (Pets.pets[p.s].size - 6) * share) * Pets.grown(p.level) end, petRig = function(s, m, reach, wide) return Rig.new(s, Rig.heightFor(s, reach, wide), nil, m, s) end }
		return loaded[file]
	end
	local text = lab.read(file .. ".luau") or lab.read(file .. "/init.luau")
	if not text then error("нет модуля " .. file) end
	ENV.script = nil
	local f, why = lab.load("local script = ... ; " .. text, "=" .. string.gsub(file, "^src/", ""))
	if not f then error(why) end
	setfenv(f, ENV :: any)
	loaded[file] = f(path(file))
	return loaded[file]
end
local made = lab.load(lab.read("out/lab/models.luau"), "=models")
for name, d in made() do build(d).Parent = Models end
function World.mod(name: string): any return get("src/client/" .. name) end
function World.shared(name: string): any return get("src/shared/" .. name) end
function World.server(name: string): any return get("src/server/Game/" .. name) end
World.Models, World.new = Models, new
return World
