--!native
--!optimize 2
-- Smoke, fire, sparks and shards. The recipes and numbers are the original's; the lumps of smoke are real meshes, drawn in steps of shade.
-- Everything is reckoned in metres and only turned into studs when it is placed.
local Loader = require(script.Parent.Loader) :: any
local Look = require(script.Parent.Look) :: any
local Arena = require(script.Parent.Arena) :: any
local S = Loader.S
local vec, mag = vector.create, vector.magnitude
local exp, sin, cos, clamp, random, max, min, floor = math.exp, math.sin, math.cos, math.clamp, math.random, math.max, math.min, math.floor
local ground = Arena.ground

local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local function anyway(): vector
	local y, a = rand(-1, 1), rand(0, 6.2832)
	local r = math.sqrt(1 - y * y)
	return vec(cos(a) * r, y, sin(a) * r)
end
local AWAY = CFrame.new(0, -4000, 0)

local VEIL = { 0.20, 0.14, 0.34 }
local SOOT, SMOKE, DUST, PALE, CARBON, EMBER = { 0.075, 0.062, 0.078 }, { 0.21, 0.18, 0.21 }, { 0.60, 0.40, 0.36 }, { 0.55, 0.49, 0.50 }, { 0.03, 0.03, 0.036 }, { 0.9, 0.3, 0.08 }
local HOT, WHITE, EMB, TRACE = Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 245, 210), Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 215, 120)

type Puff = { p: vector, v: vector, r: number, g: number, L: number, t: number, h: number, k: number, c: { number }, up: number, d: number, s: number, part: any, stage: number, kind: number, tr: number, z: number, hole: number }
type Spark = { p: vector, v: vector, L: number, t: number, g: number, len: number, w: number, bounce: boolean, part: any }
type Shard = { p: vector, v: vector, q: CFrame, w: Vector3, ws: number, t: number, L: number, part: any, trail: boolean, tt: number, s: number }

local Fx = {}
Fx.__index = Fx

function Fx.new(folder: any, pack: any): any
	local self: any = setmetatable({ folder = folder, P = {} :: { Puff }, Sp = {} :: { Spark }, B = {} :: { Shard }, G = {}, T = {}, shake = 0, flash = 0, eye = vec(0, 0, 0), cam = CFrame.new(), pack = pack, later = {} }, Fx)
	-- the lumps: four shapes in two sizes, each as smoke, as dying fire and as full fire. pool[stage + 1][shape]
	self.pool = { {}, {}, {} }
	self.size = {}
	self.keep = {}
	for _, it in pack.meta.items do
		if it.group == "puff" then
			local m = pack.build(it)
			self.pool[it.stage + 1][it.v + 1] = { m.part }
			self.keep[m.part] = m
		elseif it.group == "fx" and it.name ~= "shadow" then
			local m = pack.build(it)
			self[it.name] = m
			self.keep[m.part] = m
		end
	end
	local function many(part: any, n: number): { any }
		local m, L = self.keep[part], { part }
		for i = 2, n do
			L[i] = Loader.copy(m)
		end
		for _, q in L do
			q.CFrame = AWAY
			q.Parent = folder
		end
		return L
	end
	for stage = 1, 3 do
		for v = 1, 8 do
			local first = self.pool[stage][v][1]
			local size = first.Size
			local L = many(first, if v > 4 then (if stage == 1 then 14 else 8) elseif stage == 1 then 24 else 14)
			for _, q in L do
				self.size[q] = size
				q.Transparency = 1
			end
			self.pool[stage][v] = L
		end
	end
	local function neon(shape: string, n: number, size: Vector3): { any }
		local L = {}
		for i = 1, n do
			local q: any = Instance.new(shape :: any)
			Loader.flat(q)
			q.Material = Enum.Material.Neon
			q.Size = size
			q.CFrame = AWAY
			q.Parent = folder
			L[i] = q
		end
		return L
	end
	self.embers = neon("Part", 320, Vector3.new(0.1, 0.1, 1))
	self.shards = neon("WedgePart", 70, Vector3.new(0.3, 0.1, 0.5))
	for _, q in self.shards do
		q.Material = Enum.Material.SmoothPlastic
	end
	self.starSize, self.ringSize = self.star.part.Size, self.ring.part.Size
	-- beams of light, and skid marks
	self.beams, self.skids, self.si = neon("Part", 6, Vector3.new(0.1, 0.1, 1)), neon("Part", 90, Vector3.new(0.26 * S, 0.05, 0.75 * S)), 0
	for _, q in self.skids do
		q.Material = Enum.Material.SmoothPlastic
		q.Color = Look.dim(Color3.fromRGB(38, 28, 40))
		q.Transparency = 0.45
	end
	self.domes = neon("Part", 2, Vector3.new(1, 1, 1))
	for _, q in self.domes do
		q.Shape = Enum.PartType.Ball
	end
	self.star.part.Material = Enum.Material.Neon
	self.ring.part.Material = Enum.Material.Neon
	self.stars, self.rings = many(self.star.part, 20), many(self.ring.part, 16)
	self.scorch.part.Color = Look.dim(Color3.fromRGB(38, 28, 40))
	self.scorchSize = self.scorch.part.Size
	self.marks, self.mi = many(self.scorch.part, 22), 0
	-- firelight on the ground: a patch of glow. Roblox's own lights would have to work the whole arena out again
	self.flares = many(self.scorch.part, 6)
	for _, q in self.flares do
		q.Material = Enum.Material.Neon
	end
	self.tint = {}
	self.ringPart = self.ring.part
	return self
end

-- how much of everything there is, 0 to 1: the video quality
Fx.k = 1
function Fx.puff(self: any, p: vector, v: vector, o: any)
	if self.k < 1 and random() > self.k then
		return
	end
	if #self.P >= 170 then
		self:lose(1)
	end
	table.insert(self.P, { p = p, v = v, r = o.r, g = o.grow or 1.8, L = o.life, t = -(o.delay or 0), h = o.heat or 0, k = o.cool or 3, c = o.col or SMOKE, up = o.rise or 1.4, d = o.drag or 2.2, s = random(), part = nil, stage = -1, kind = random(1, 4) + (if o.r * (1 + (o.grow or 1.8)) < 1 then 4 else 0), tr = -1, z = 0, hole = o.hole or 0.45 })
end
function Fx.free(self: any, q: Puff)
	if q.part then
		q.part.CFrame = AWAY
		q.part.Transparency = 1
		table.insert(self.pool[q.stage + 1][q.kind], q.part)
		q.part = nil
	end
end
function Fx.lose(self: any, i: number)
	self:free(self.P[i])
	table.remove(self.P, i)
end
function Fx.spark(self: any, p: vector, v: vector, o: any)
	if self.k < 1 and random() > self.k then
		return
	end
	local n = #self.embers
	if n == 0 then
		return
	end
	local q = self.embers[n]
	self.embers[n] = nil
	local w = max(0.03, o.w or 0.035)
	local sp = mag(v)
	q.Size = Vector3.new(w * S, w * S, (o.fix or clamp(sp * (o.len or 0.035) * 0.8, w, o.max or 9)) * S)
	q.Color = Look.neon(o.col or HOT)
	table.insert(self.Sp, { p = p, v = v, L = o.life or 0.6, t = 0, g = o.g or 16, len = 0, w = w, bounce = o.g ~= 0, part = q })
end
function Fx.shard(self: any, p: vector, v: vector, o: any)
	local n = #self.shards
	if n == 0 then
		return
	end
	local q = self.shards[n]
	self.shards[n] = nil
	local s = o.s or rand(0.08, 0.3)
	q.Size = Vector3.new(1.6 * s * S, 0.5 * s * S, 1.9 * s * S)
	local c = o.col or CARBON
	q.Color = Look.dim(Look.finish(c[1] * 1.2, c[2] * 1.2, c[3] * 1.2))
	table.insert(self.B, { p = p, v = v, q = CFrame.Angles(rand(0, 6), rand(0, 6), 0), w = anyway() :: any, ws = rand(4, 18), t = 0, L = o.life or rand(1.6, 3.4), part = q, trail = o.trail or false, tt = 0, s = s })
end
function Fx.glow(self: any, list: { any }, life: number, f: (any, number) -> ())
	local n = #list
	if n == 0 then
		return
	end
	local q = list[n]
	list[n] = nil
	table.insert(self.G, { q = q, list = list, L = life, t = 0, f = f })
	f(q, 0)
end
function Fx.starburst(self: any, p: vector, r: number, life: number, col: Color3)
	local roll = rand(0, 6)
	self:glow(self.stars, life, function(q: any, t: number)
		q.Color = Look.neon(col)
		local z = r * (1 - 0.4 * t)
		q.Size = Vector3.new(self.starSize.X * z, self.starSize.Y * z, 0.05)
		q.CFrame = self.cam.Rotation * CFrame.Angles(0, 0, roll) + (p :: any) * S
	end)
end
function Fx.ringOut(self: any, p: vector, r: number, life: number, col: Color3)
	self:glow(self.rings, life, function(q: any, t: number)
		local e = 1 - (1 - t) ^ 3
		q.Color = Look.neon(col)
		q.Transparency = floor((1 - (1 - t) ^ 1.5) * 5) / 5
		q.Size = Vector3.new(self.ringSize.X * (r * e + 0.1), 0.05, self.ringSize.Z * (r * e + 0.1))
		q.CFrame = CFrame.new((p + vec(0, 0.12, 0)) * S :: any)
	end)
end
function Fx.flare(self: any, p: vector, r: number, life: number, col: Color3)
	local nx, ny, nz = Arena.normal(p.x, p.z, p.y + 0.1)
	if ny < 0.6 then
		return
	end
	local up = vec(nx, ny, nz)
	local side = vector.normalize(vector.cross(up, vec(0, 0, 1)))
	local at = CFrame.fromMatrix((p + up * 0.05) * S :: any, side :: any, up :: any) * CFrame.Angles(0, rand(0, 6), 0)
	self:glow(self.flares, life, function(q: any, t: number)
		q.Color = Look.neon(col)
		q.Transparency = 0.45 + 0.5 * floor(t * 5) / 5
		if t == 0 then
			q.Size = Vector3.new(self.scorchSize.X * r, 0.05, self.scorchSize.Z * r)
		end
		q.CFrame = at
	end)
end
function Fx.mark(self: any, p: vector, r: number, col: Color3?)
	self.mi = self.mi % #self.marks + 1
	local q = self.marks[self.mi]
	local g = ground(p.x, p.z, p.y + 0.5)
	local nx, ny, nz = Arena.normal(p.x, p.z, g + 0.1)
	if ny < 0.6 then
		return
	end
	local up = vec(nx, ny, nz)
	local side = vector.normalize(vector.cross(up, vec(0, 0, 1)))
	q.Transparency = 0.25
	q.Color = Look.dim(col or Color3.fromRGB(38, 28, 40))
	q.Size = Vector3.new(self.scorchSize.X * r, 0.05, self.scorchSize.Z * r)
	q.CFrame = CFrame.fromMatrix((vec(p.x, g, p.z) + up * 0.03) * S :: any, side :: any, up :: any) * CFrame.Angles(0, rand(0, 6), 0)
end
function Fx.jolt(self: any, p: vector, k: number)
	self.shake = min(1.4, self.shake + k * clamp(1 - mag(self.eye - p) / 75, 0, 1) ^ 1.5)
end

-- the big one: a core that swells, a crown that boils upward, a skirt that hugs the ground, jets of fire, shards and sparks
function Fx.explode(self: any, p: vector, s: number)
	local far = if mag(self.eye - p) > 95 then 0.5 else 1
	local function n(k: number): number
		return floor(k * far + 0.5)
	end
	local g = ground(p.x, p.z, p.y + 1)
	local low = p.y - g < 2.5 * s
	self:starburst(p + vec(0, 0.4 * s, 0), 4.2 * s, 0.10, Color3.fromRGB(255, 244, 214))
	self:starburst(p + vec(0, 0.4 * s, 0), 2.4 * s, 0.17, Color3.fromRGB(255, 176, 74))
	if low then
		self:flare(vec(p.x, g, p.z), 8 * s, 0.4, Color3.fromRGB(255, 138, 58))
	end
	self:jolt(p, 0.55 * s)
	if mag(self.eye - p) < 16 then
		self.flash = max(self.flash, 0.16 * s)
	end
	for _ = 1, n(7) do
		local a = anyway()
		self:puff(p + vec(a.x * 0.5, 0.5 + a.y * 0.4, a.z * 0.5) * s, a * (rand(3, 7) * s), { r = rand(0.6, 0.95) * s, grow = rand(1.9, 2.6), life = rand(0.9, 1.5), heat = 1.05, cool = rand(1.5, 2.3), rise = rand(2.5, 5) * s, drag = 4.2, col = SOOT })
	end
	for i = 0, n(9) - 1 do
		local a = anyway()
		a = vec(a.x, math.abs(a.y) * 1.3, a.z)
		self:puff(p + vec(a.x * 0.7, 0.7, a.z * 0.7) * s, a * (rand(5, 12) * s), { r = rand(0.35, 0.7) * s, grow = rand(2, 3), life = rand(1.5, 2.9), heat = rand(0.7, 1), cool = rand(1.6, 3), rise = rand(2, 4.6) * s, drag = 3.4, col = if i % 3 > 0 then SOOT else SMOKE, delay = rand(0, 0.07) })
	end
	if low then
		local k = n(18)
		for i = 0, k - 1 do
			local A, v = i / k * 6.283 + rand(-0.2, 0.2), rand(11, 17) * s
			self:puff(vec(p.x + cos(A) * 0.6 * s, g + 0.3 * s, p.z + sin(A) * 0.6 * s), vec(cos(A) * v, rand(0.2, 1.2), sin(A) * v), { r = rand(0.32, 0.55) * s, grow = rand(2.2, 3.4), life = rand(0.6, 1.15), heat = if i % 4 > 0 then 0 else 0.5, cool = 4, rise = 0.9, drag = 4.2, col = DUST, hole = 0.22 })
		end
	end
	for _ = 1, n(3 + 2 * s) do
		local a = anyway()
		a = vector.normalize(vec(a.x, math.abs(a.y) + 0.35, a.z)) * (rand(9, 19) * math.sqrt(s))
		self:shard(p + vec(0, 0.5, 0), a, { trail = true, s = rand(0.10, 0.2) * s, col = EMBER, life = rand(0.7, 1.25) })
	end
	for _ = 1, n(12 * s) do
		local a = anyway()
		self:shard(p + vec(0, 0.5, 0), vec(a.x, math.abs(a.y) + 0.15, a.z) * (rand(6, 20) * math.sqrt(s)), { s = rand(0.06, 0.3) * math.sqrt(s) })
	end
	for i = 1, n(40 * s) do
		local a = anyway()
		self:spark(p + vec(0, 0.5, 0), vec(a.x, a.y * 0.8 + 0.3, a.z) * (rand(9, 38) * math.sqrt(s)), { life = rand(0.35, 1.25), w = rand(0.022, 0.05), len = 0.045, col = if i % 5 > 0 then HOT else WHITE })
	end
	for _ = 1, n(12 * s) do
		self:spark(p + vec(rand(-2, 2), rand(0.5, 2), rand(-2, 2)) * s, vec(rand(-2, 2), rand(3, 8), rand(-2, 2)), { life = rand(1.4, 3), w = 0.03, len = 0.02, g = -0.8, col = EMB })
	end
	if low then
		self:ringOut(vec(p.x, g, p.z), 9 * s, 0.42, Color3.fromRGB(255, 176, 112))
		self:mark(p, 6.4 * s)
	end
end
function Fx.hit(self: any, p: vector, n: vector, metal: boolean, big: boolean?)
	self:starburst(p, if big then 1.1 else 0.5, 0.05, Color3.fromRGB(255, 224, 160))
	for _ = 1, if metal then 5 else 3 do
		self:spark(p, vec(n.x * rand(3, 9) + rand(-5, 5), n.y * 4 + rand(1, 8), n.z * rand(3, 9) + rand(-5, 5)), { life = rand(0.15, 0.45), w = 0.022, len = 0.04 })
	end
	if big then
		for _ = 1, 2 do
			self:puff(p, vec(rand(-2, 2) + n.x * 2, rand(1, 3), rand(-2, 2) + n.z * 2), { r = rand(0.14, 0.26), grow = 2.6, life = rand(0.35, 0.6), heat = 1, cool = 3.4, col = SOOT })
		end
	elseif not metal and random() < 0.5 then
		self:puff(p, vec(n.x * 2, 1.2, n.z * 2), { r = 0.1, grow = 3.4, life = 0.45, col = DUST })
	end
end
function Fx.tracer(self: any, A: vector, B: vector, hot: boolean?)
	local d = B - A
	local L = mag(d)
	if L < 2 then
		return
	end
	d /= L
	local s = min(3, L * 0.3)
	self:spark(A + d * s, d * 190, { life = (L - s) / 190, w = if hot then 0.055 else 0.032, len = 0.0125, max = 2.6, g = 0, col = if hot then Color3.fromRGB(255, 96, 40) else TRACE })
end
function Fx.muzzle(self: any, p: vector, d: vector, hot: boolean?)
	self:starburst(p + d * 0.15, rand(0.34, 0.6), 0.045, if hot then Color3.fromRGB(255, 122, 64) else Color3.fromRGB(255, 214, 138))
	if random() < 0.25 then
		self:puff(p, d * 3, { r = 0.07, grow = 3, life = 0.32, col = DUST, rise = 1.6 })
	end
end
function Fx.dust(self: any, p: vector, v: vector, k: number)
	self:puff(p, v * 0.2, { r = 0.1 * k, grow = 2.2, life = rand(0.35, 0.6), rise = 0.9, col = DUST, drag = 2 })
end
function Fx.wound(self: any, p: vector, v: vector, k: number)
	self:puff(p, vec(v.x * 0.6, 1.5, v.z * 0.6), { r = 0.06 + 0.05 * k, grow = 2.2, life = rand(0.45, 0.8), heat = if k > 0.75 then 0.95 else 0, cool = 3, rise = 4.5, col = if k > 0.5 then SOOT else SMOKE, drag = 1.6 })
end
function Fx.thrust(self: any, p: vector, d: vector, r: number, v: vector, dt: number, n: number)
	local k = min(1, 3 / n)
	if random() < dt * 40 * k then
		self:puff(p + d * 0.06, d * 9 + v, { r = clamp(r * 1.45, 0.05, 0.15), grow = 1.3, life = 0.26, heat = 1.2, cool = 4.5, rise = 0.6, col = SMOKE })
	end
	if random() < dt * 30 * k then
		self:spark(p, v + d * 17 + vec(rand(-1.6, 1.6), rand(-1, 1.6), rand(-1.6, 1.6)), { life = 0.32, w = 0.03 })
	end
end

-- ---- the rest of the arsenal
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local VIO, ELEC, ACID, ICE = rgb(176, 140, 255), rgb(120, 220, 255), rgb(150, 255, 70), rgb(190, 240, 255)
local GOO, GOO2, SNOW, SPRAY = { 0.20, 0.62, 0.05 }, { 0.42, 0.86, 0.10 }, { 0.72, 0.90, 1 }, { 0.78, 0.92, 0.90 }
local KIND: { [string]: Color3 } = { heal = rgb(255, 95, 109), armor = rgb(111, 168, 255), ammo = rgb(255, 177, 59), fire = rgb(255, 106, 33), seek = rgb(255, 59, 87), mine = rgb(213, 255, 74), rail = rgb(164, 139, 255), emp = rgb(223, 244, 255), acid = rgb(125, 255, 42), jav = rgb(255, 95, 207), bash = rgb(232, 176, 74), turbo = rgb(65, 217, 255) }
function Fx.colour(self: any, k: string): Color3
	return KIND[k] or HOT
end
-- something that happens a moment later
function Fx.after(self: any, t: number, f: () -> ())
	table.insert(self.later, { t = t, f = f })
end
-- things that fly or lie about: missiles, mines, javelins, oil, cables
function Fx.thing(self: any, name: string, scale: number): any
	local store = self.T[name] or {}
	self.T[name] = store
	local o = table.remove(store)
	if not o then
		o = { name = name, parts = {} }
		local function add(part: any, c: CFrame)
			part.Parent = self.folder
			table.insert(o.parts, { part, c, part.Size })
		end
		if name == "orb" or name == "rope" then
			local q: any = Instance.new("Part")
			Loader.flat(q)
			if name == "orb" then
				q.Shape, q.Material, q.Color, q.Size = Enum.PartType.Ball, Enum.Material.Neon, rgb(200, 240, 255), Vector3.new(0.6 * S, 0.6 * S, 0.6 * S)
			else
				q.Color, q.Size = Look.dim(rgb(23, 22, 26)), Vector3.new(0.1 * S, 0.1 * S, 1)
			end
			add(q, CFrame.new())
		elseif name == "oil" then
			local q = Loader.copy(self.oil)
			q.Color, q.Transparency, q.Material = Look.dim(rgb(26, 20, 36)), 0, Enum.Material.SmoothPlastic
			add(q, CFrame.new())
		else
			for _, n in { name, name .. "_lit" } do
				for _, it in self.pack.meta.items do
					if it.group == "thing" and it.name == n then
						local m = self.pack.build(it)
						local q = Loader.copy(m)
						if n ~= name then
							q.Material = Enum.Material.Neon
						end
						add(q, CFrame.new(m.c * S))
					end
				end
			end
		end
	end
	o.k = scale
	for _, q in o.parts do
		if scale ~= 1 or q[1].Size ~= q[3] then
			q[1].Size = q[3] * scale
		end
	end
	self.live_ = self.live_ or {}
	self.live_[o] = true
	return o
end
function Fx.set(self: any, o: any, p: vector, d: vector, roll: number?)
	if o then
		local c = (if math.abs(d.y) > 0.999 then CFrame.lookAlong(p * S :: any, -d :: any, Vector3.new(1, 0, 0)) else CFrame.lookAlong(p * S :: any, -d :: any)) * CFrame.Angles(0, 0, roll or 0)
		for _, q in o.parts do
			q[1].CFrame = c * (if o.k == 1 then q[2] else CFrame.new(q[2].Position * o.k))
		end
	end
end
function Fx.drop(self: any, o: any)
	if o and self.live_ and self.live_[o] then
		self.live_[o] = nil
		for _, q in o.parts do
			q[1].CFrame = AWAY
		end
		table.insert(self.T[o.name], o)
	end
end
function Fx.clearThings(self: any)
	for o in self.live_ or {} do
		self:drop(o)
	end
end
function Fx.launch(self: any, p: vector, dir: vector, small: boolean)
	self:starburst(p, if small then 0.7 else 1.2, 0.08, rgb(255, 176, 96))
	for i = 1, if small then 1 else 4 do
		self:puff(p, dir * -rand(3, 8), { r = if small then 0.08 else 0.12, grow = if small then 2 else 3, life = if small then 0.35 else 0.55, heat = if i < 3 then 0.8 else 0, col = PALE })
	end
end
function Fx.flying(self: any, s: any, dt: number, t: number)
	self:set(s.m, s.p, s.d, t * 7)
	if s.k == "emp" then
		for _ = 1, 2 do
			self:arc(s.p, s.p + anyway() * rand(0.7, 1.5), 0.035, 0.3)
		end
		if random() < dt * 30 then
			self:starburst(s.p, rand(0.9, 1.5), 0.05, rgb(143, 220, 255))
		end
		return
	end
	s.tr += s.s * dt
	while s.tr > 1 do
		s.tr -= 1
		self:puff(s.p - s.d * (0.5 + s.tr), s.d * -0.06, { r = 0.15, grow = 3.2, life = rand(0.45, 0.75), heat = 0.95, cool = 5.5, rise = 0.6, drag = 3, col = PALE })
	end
	if random() < 0.5 then
		self:spark(s.p - s.d * 0.6, s.d * -9 + vec(rand(-2, 2), rand(-1, 2), rand(-2, 2)), { life = 0.3, w = 0.03 })
	end
end
function Fx.sparks(self: any, p: vector, n: number, col: Color3?)
	for _ = 1, n do
		self:spark(p, vec(rand(-9, 9), rand(1, 8), rand(-9, 9)), { life = 0.5, col = col })
	end
end
function Fx.scrape(self: any, p: vector, v: vector, onGround: boolean, dv: number)
	if onGround then
		for _ = 1, 5 do
			self:dust(p + vec(0, 0.1, 0), v, 2)
		end
	else
		for _ = 1, min(18, dv) do
			self:spark(p, vec(rand(-7, 7) + v.x * 0.4, rand(1, 7), rand(-7, 7) + v.z * 0.4), { life = 0.5 })
		end
	end
end
-- pieces of a wrecked car, in its own paint
function Fx.scrap(self: any, p: vector, spec: any)
	for i = 1, 12 do
		local h = Color3.fromHex(spec.paint[i % 2 + 1])
		self:shard(p + vec(rand(-1, 1), 0.6, rand(-2, 2)), vec(rand(-8, 8), rand(6, 15), rand(-8, 8)), { s = rand(0.2, 0.42), col = { h.R ^ 2.2, h.G ^ 2.2, h.B ^ 2.2 } })
	end
end
function Fx.blink(self: any, p: vector)
	self:spark(p + vec(0, 0.4, 0), vec(0, 2.2, 0), { life = 0.3, w = 0.04, g = 0, col = ACID })
end
function Fx.shell(self: any, p: vector)
	self:spark(p, vec(-9, -62, 0), { life = 0.05, w = 0.09, len = 0.05, g = 0, max = 3, col = HOT })
end
function Fx.mortar(self: any, p: vector)
	self:starburst(p, 1.8, 0.08, rgb(255, 240, 200))
	for j = 0, 3 do
		self:puff(p, vec(rand(-1, 1), rand(7, 12), rand(-1, 1)), { r = 0.2, grow = 3, life = 0.7, heat = if j > 0 then 0 else 0.9, col = PALE })
	end
end
function Fx.vanish(self: any, p: vector)
	for _ = 1, 16 do
		self:puff(p + vec(rand(-1, 1), rand(0.2, 1.2), rand(-1.6, 1.6)), vec(rand(-4, 4), rand(0, 2), rand(-4, 4)), { r = 0.2, grow = 2.2, life = rand(0.35, 0.7), col = VEIL })
	end
	self:ringOut(p, 6, 0.4, rgb(155, 123, 255))
end
function Fx.poof(self: any, p: vector)
	for _ = 1, 8 do
		self:puff(p + vec(rand(-1, 1), rand(0.3, 1.5), rand(-1.5, 1.5)), vec(0, 0, 0), { r = 0.4, grow = 2.6, life = 0.7, col = DUST })
	end
end
function Fx.dome(self: any, p: vector, R: number, life: number, col: Color3)
	self:glow(self.domes, life, function(q: any, t: number)
		q.Color = Look.neon(col)
		q.Transparency = 0.72 + 0.27 * floor(t * 6) / 6
		local r = (R * (1 - (1 - t) ^ 3) + 0.1) * 2 * S
		q.Size = Vector3.new(r, r, r)
		q.CFrame = CFrame.new(p * S :: any)
	end)
end
-- lightning from A to B: a crooked run of short bright pieces, with a fork or two
function Fx.arc(self: any, A: vector, B: vector, w: number, j: number, fork: boolean?)
	local d = B - A
	local L = mag(d)
	local n = clamp(math.ceil(L / 0.7), 2, 12)
	local p = A
	for i = 1, n do
		local e = A + d * (i / n)
		if i < n then
			e += anyway() * (j * min(1, L * 0.35))
		end
		local s = e - p
		self:spark((p + e) * 0.5, s * 0.01, { life = 0.055, w = w * rand(0.6, 1.3), len = 0, fix = mag(s) * 1.2, g = 0, col = if random() < 0.3 then WHITE else ELEC })
		if fork and random() < 0.16 then
			self:arc(e, e + anyway() * rand(0.4, 1.3), w * 0.6, j * 0.6)
		end
		p = e
	end
end
function Fx.emp(self: any, p: vector)
	local R, g = 6, ground(p.x, p.z, p.y + 1)
	self:starburst(p, 5, 0.10, rgb(216, 244, 255))
	self:starburst(p, 3, 0.2, rgb(88, 184, 255))
	for i = 0, 2 do
		self:after(i * 0.055, function()
			self:ringOut(vec(p.x, g + 0.2 + i * 0.7, p.z), R * (1.25 - i * 0.25), 0.45, if i > 0 then rgb(228, 248, 255) else rgb(79, 192, 255))
		end)
	end
	self:dome(p, R, 0.45, rgb(120, 210, 255))
	for i = 0, 8 do
		local a = i / 9 * 6.283
		local q = vec(p.x + cos(a) * R * rand(0.6, 1.1), g + 0.1, p.z + sin(a) * R * rand(0.6, 1.1))
		for k = 0, 2 do
			self:after(k * 0.055, function()
				self:arc(p, q, 0.055, 0.8, true)
			end)
		end
	end
	for i = 1, 34 do
		local a, v = anyway(), rand(5, 22)
		self:spark(p, vec(a.x * v, math.abs(a.y) * v, a.z * v), { life = rand(0.3, 0.9), w = 0.03, col = if i % 3 > 0 then ELEC else WHITE })
	end
	self:jolt(p, 0.5)
end
-- rail gun: a white core, a violet sheath, a corkscrew of light, rings along the way
function Fx.rail(self: any, A: vector, B: vector)
	local L = mag(B - A)
	if L < 0.5 then
		return
	end
	local d = (B - A) / L
	local c = CFrame.lookAlong((A + B) * 0.5 * S :: any, d :: any)
	for _, q in { { 0.09, WHITE, 0.16, 0 }, { 0.26, rgb(155, 123, 255), 0.32, 0.35 }, { 0.6, rgb(90, 60, 255), 0.5, 0.75 } } do
		self:glow(self.beams, q[3], function(b: any, t: number)
			b.Color = Look.neon(q[2])
			b.Transparency = q[4] + (1 - q[4]) * floor(t * 6) / 6
			local e = q[1] * 2 * (1 - t) ^ 1.4 * S
			b.Size = Vector3.new(e, e, L * S)
			b.CFrame = c
		end)
	end
	local side, up = c.RightVector :: any, c.UpVector :: any
	for i = 0, min(70, L) do
		local s = i / min(70, L) * L
		local r = side * cos(s * 1.5) + up * sin(s * 1.5)
		self:spark(A + d * s + r * 0.32, r * 2.4, { life = rand(0.35, 0.8), w = 0.035, len = 0.05, g = 0, col = VIO, max = 0.25 })
	end
	self:starburst(A, 2.2, 0.10, rgb(214, 202, 255))
	self:starburst(B, 3, 0.12, rgb(214, 202, 255))
	for i = 1, 26 do
		self:spark(B, anyway() * rand(6, 24) - d * 8 + vec(0, 4, 0), { life = rand(0.3, 0.8), w = 0.03, col = if i % 2 > 0 then VIO else WHITE })
	end
	self:jolt(A, 0.4)
end
function Fx.charge(self: any, p: vector)
	for _ = 1, 2 do
		local a = anyway() * rand(0.7, 1.5)
		self:spark(p + a, a * -6, { life = 0.15, w = 0.025, len = 0.05, g = 0, col = VIO })
	end
	if random() < 0.4 then
		self:starburst(p, 0.9, 0.05, rgb(185, 164, 255))
	end
end
-- the scream: rings of air, a glass dome, dust torn off the floor
function Fx.scream(self: any, p: vector, R: number)
	local g = ground(p.x, p.z, p.y + 1)
	for i = 0, 3 do
		self:after(i * 0.06, function()
			self:ringOut(vec(p.x, g + 0.2 + i * 0.5, p.z), R * (1 - i * 0.12), 0.6, if i % 2 > 0 then rgb(232, 255, 208) else rgb(157, 255, 90))
		end)
	end
	self:dome(p, R, 0.6, rgb(170, 255, 110))
	for i = 1, 30 do
		local a, v = i / 30 * 6.283, rand(20, 30)
		self:puff(vec(p.x + cos(a) * 2, g + 0.4, p.z + sin(a) * 2), vec(cos(a) * v, 1, sin(a) * v), { r = rand(0.4, 0.7), grow = 2.8, life = rand(0.7, 1.2), rise = 1, drag = 2.6, col = DUST, hole = 0.2 })
	end
	for _ = 1, 40 do
		local a, v = rand(0, 6.283), rand(12, 34)
		self:spark(p + vec(0, 1, 0), vec(cos(a) * v, rand(0, 9), sin(a) * v), { life = rand(0.4, 0.9), w = 0.03, col = ACID })
	end
	self:jolt(p, 1)
end
function Fx.freeze(self: any, p: vector)
	self:ringOut(p + vec(0, 0.2, 0), 20, 0.7, rgb(168, 240, 255))
	self:ringOut(p + vec(0, 0.9, 0), 15, 0.55, rgb(232, 251, 255))
	for i = 1, 34 do
		local q, s = i / 34 * 6.283 + rand(0, 0.15), rand(16, 34)
		self:puff(p + vec(cos(q) * 3, rand(0.1, 0.5), sin(q) * 3), vec(cos(q) * s, rand(0, 1), sin(q) * s), { r = rand(0.10, 0.24), grow = 2.6, life = rand(0.4, 0.8), drag = 2.2, rise = 0.3, col = SNOW })
		self:spark(p + vec(0, 1, 0), vec(cos(q) * s * 1.4, rand(1, 8), sin(q) * s * 1.4), { life = 0.7, w = 0.05, col = ICE })
	end
end
function Fx.frost(self: any, m: vector, v: vector, dt: number)
	if random() < dt * 22 then
		self:puff(m + vec(rand(-1, 1), rand(-0.4, 0.6), rand(-1.4, 1.4)), v * 0.6, { r = 0.22, grow = 2.2, life = 0.6, rise = -0.6, col = SNOW })
		self:spark(m, vec(rand(-3, 3), rand(0, 4), rand(-3, 3)), { life = 0.4, w = 0.04, col = ICE })
	end
end
function Fx.flame(self: any, p: vector, d: vector, v: vector)
	for _ = 1, 2 do
		self:puff(p, d * rand(48, 72) + vec(rand(-3, 3) + v.x, rand(-1, 2) + v.y * 0.6, rand(-3, 3) + v.z), { r = rand(0.10, 0.17), grow = rand(7, 13), life = rand(0.62, 0.98), heat = 0.95, cool = rand(0.8, 1.35), rise = 3, drag = 1.05, col = SOOT, hole = 0.5 })
	end
	if random() < 0.5 then
		self:spark(p, d * 52 + vec(rand(-6, 6) + v.x, rand(0, 7), rand(-6, 6) + v.z), { life = 0.8, w = 0.03 })
	end
end
-- acid: heavy green globs that arc over, break up and splash
function Fx.acid(self: any, p: vector, d: vector, v: vector)
	for i = 1, 2 do
		self:puff(p, d * rand(52, 70) + vec(rand(-2.4, 2.4) + v.x, rand(3, 5.4) + v.y * 0.6, rand(-2.4, 2.4) + v.z), { r = rand(0.12, 0.2), grow = rand(2.4, 5), life = rand(0.7, 1.05), rise = -9, drag = 0.55, col = if i > 1 then GOO else GOO2, hole = 0.6 })
	end
	if random() < 0.7 then
		self:spark(p, d * 55 + vec(rand(-5, 5) + v.x, rand(3, 8), rand(-5, 5) + v.z), { life = 0.9, w = 0.04, len = 0.02, col = ACID })
	end
	if random() < 0.12 then
		local q = p + d * rand(10, 50) + vec(rand(-2.5, 2.5), 0, rand(-2.5, 2.5))
		self:mark(q, rand(1, 2.1), rgb(70, 190, 40))
	end
end
function Fx.goo(self: any, f: any, dt: number)
	if random() < dt * 22 then
		local s = f.spec
		local p = f.b.p + f.b:out(vec(rand(-s.W, s.W), rand(0.4, s.roof), rand(s.zR, s.zF)))
		self:puff(p, vec(0, 0, 0), { r = rand(0.07, 0.14), grow = 1.2, life = rand(0.35, 0.6), rise = -8, drag = 1, col = if random() < 0.5 then GOO else GOO2, hole = 0.55 })
		self:spark(p, vec(rand(-1, 1), rand(0.5, 2.5), rand(-1, 1)), { life = 0.4, w = 0.025, len = 0.02, col = ACID })
	end
end
-- arcs crawling over a car whose electrics are down
function Fx.fried(self: any, f: any, dt: number)
	local s = f.spec
	local function at(): vector
		return f.b.p + f.b:out(vec(rand(-s.W, s.W), rand(0.3, s.roof), rand(s.zR, s.zF)))
	end
	if random() < dt * 26 then
		self:arc(at(), at(), 0.03, 0.3)
	end
	if random() < dt * 7 then
		self:puff(at(), vec(0, 0, 0), { r = 0.12, grow = 3, life = 0.6, col = SMOKE, rise = 2.4 })
	end
end
-- the javelin leaves on a column of smoke
function Fx.lift(self: any, p: vector)
	local g = ground(p.x, p.z, p.y + 1)
	self:starburst(p + vec(0, 0.6, 0), 3.4, 0.1, rgb(255, 208, 138))
	self:ringOut(vec(p.x, g, p.z), 7, 0.5, rgb(255, 176, 112))
	self:jolt(p, 0.45)
	for i = 1, 14 do
		local a, v = i / 14 * 6.283, rand(6, 12)
		self:puff(vec(p.x, g + 0.3, p.z), vec(cos(a) * v, rand(0.3, 1.5), sin(a) * v), { r = rand(0.3, 0.5), grow = 3, life = rand(0.8, 1.5), rise = 1, drag = 3, col = DUST })
	end
	for _ = 1, 9 do
		self:puff(p + vec(rand(-0.3, 0.3), rand(0, 1.4), rand(-0.3, 0.3)), vec(rand(-2, 2), rand(-3, 2), rand(-2, 2)), { r = rand(0.2, 0.4), grow = 2.6, life = rand(0.9, 1.6), heat = 1, cool = 3, col = PALE })
	end
end
function Fx.jet(self: any, p: vector, d: vector)
	self:puff(p - d * 1.1, d * -9, { r = 0.15, grow = 1.7, life = rand(0.4, 0.7), heat = 1.05, cool = 6, rise = 0.4, drag = 3, col = PALE, hole = 0.2 })
	self:spark(p - d, d * -20 + anyway() * 3, { life = 0.3, w = 0.045 })
end
-- the battering ram lands: a flat crack of light, a fan of sparks and bent metal
function Fx.slam(self: any, p: vector, d: vector)
	self:starburst(p, 4.4, 0.09, rgb(255, 242, 216))
	self:starburst(p, 2.6, 0.16, rgb(255, 176, 64))
	local g = ground(p.x, p.z, p.y + 1)
	self:ringOut(vec(p.x, g, p.z), 8, 0.35, rgb(255, 217, 160))
	self:jolt(p, 0.9)
	for i = 1, 44 do
		local v = rand(8, 30)
		self:spark(p, vec(d.x * v + rand(-9, 9), rand(1, 16), d.z * v + rand(-9, 9)), { life = rand(0.3, 1), w = 0.035, col = if i % 4 > 0 then HOT else WHITE })
	end
	for _ = 1, 14 do
		self:shard(p, vec(d.x * rand(3, 12) + rand(-6, 6), rand(4, 14), d.z * rand(3, 12) + rand(-6, 6)), { s = rand(0.08, 0.26) })
	end
	for i = 1, 10 do
		local a, v = i / 10 * 6.283, rand(8, 14)
		self:puff(vec(p.x, g + 0.3, p.z), vec(cos(a) * v, 0.6, sin(a) * v), { r = 0.4, grow = 2.6, life = rand(0.6, 1), drag = 3.6, rise = 0.8, col = DUST })
	end
end
function Fx.taken(self: any, p: vector, k: string)
	local c = self:colour(k)
	self:ringOut(p, 3.4, 0.35, c)
	for _ = 1, 14 do
		self:spark(p + vec(0, 1.2, 0), vec(rand(-6, 6), rand(2, 9), rand(-6, 6)), { life = 0.5, w = 0.03, col = c })
	end
end
function Fx.cable(self: any, o: any, A: vector, B: vector)
	if o then
		local q = o.parts[1][1]
		local L = max(0.05, mag(B - A))
		q.Size = Vector3.new(0.1 * S, 0.1 * S, L * S)
		q.CFrame = CFrame.lookAlong((A + B) * 0.5 * S :: any, (B - A) / L :: any)
	end
end
function Fx.patch(self: any, o: any)
	if not o.m then
		return
	end
	local k = floor(o.r * o.k * min(1, o.l / 0.8) * 8 + 0.5) / 8
	if k ~= o.z then
		o.z = k
		local q = o.m.parts[1]
		q[1].Size = Vector3.new(q[3].X * max(0.05, k), 0.05, q[3].Z * max(0.05, k))
		local nx, ny, nz = Arena.normal(o.p.x, o.p.z, o.p.y + 0.1)
		local up = vec(nx, ny, nz)
		q[1].CFrame = CFrame.fromMatrix((o.p + up * 0.04) * S :: any, vector.normalize(vector.cross(up, vec(0, 0, 1))) :: any, up :: any) * CFrame.Angles(0, o.yaw, 0)
	end
end
-- skid marks and dust; a wake in the shallows; powder in the snow
function Fx.wheels(self: any, f: any, dt: number)
	local b, s = f.b, f.spec
	if not b:grounded() or mag(self.eye - b.p) > 110 then
		return
	end
	local sp, side = mag(b.v), math.abs(vector.dot(b.l, b.v))
	local function wheel(i: number): vector
		local q = b.wheels[i]
		return b.p + b:out(vec(q.lx, 0.1, q.lz + b.zc))
	end
	if side > 3.4 or (b.ctl.hand > 0.5 and sp > 5) then
		f.sk = (f.sk or 0) + sp * dt
		if f.sk > 0.62 then
			f.sk = 0
			for i = 3, 4 do
				local w = wheel(i)
				self:skid(w, b.v)
				if random() < 0.4 then
					self:dust(w, b.v, 1.3)
				end
			end
		end
	end
	if Arena.map == "breaker" and b.p.y < Arena.WATER + 0.45 and sp > 5 then
		for i = 1, 4 do
			if random() < dt * sp * 0.8 then
				local w = wheel(i)
				self:puff(vec(w.x, Arena.WATER + 0.1, w.z), vec(b.v.x * 0.3 + rand(-2, 2), rand(1.5, 3.2) + sp * 0.05, b.v.z * 0.3 + rand(-2, 2)), { r = 0.10, grow = 2.2, life = rand(0.3, 0.55), rise = -7, drag = 1, col = SPRAY })
			end
		end
	elseif Arena.map == "whiteout" and sp > 6 and b.p.x ^ 2 + b.p.z ^ 2 > Arena.DISH ^ 2 and b.p.y < Arena.floor(b.p.x, b.p.z) + 0.5 then
		for i = 3, 4 do
			if random() < dt * sp * 0.7 then
				local w = wheel(i)
				self:puff(w, vec(b.v.x * 0.22 + rand(-1.4, 1.4), rand(0.8, 2.2) + sp * 0.03, b.v.z * 0.22 + rand(-1.4, 1.4)), { r = 0.09, grow = 2.6, life = rand(0.3, 0.6), rise = -3, drag = 1.6, col = SNOW })
			end
		end
	end
end
function Fx.skid(self: any, p: vector, v: vector)
	local nx, ny, nz = Arena.normal(p.x, p.z, p.y + 0.1)
	local up = vec(nx, ny, nz)
	local f = v - up * vector.dot(v, up)
	if ny < 0.6 or mag(f) < 0.5 then
		return
	end
	f = vector.normalize(f)
	self.si = self.si % #self.skids + 1
	self.skids[self.si].CFrame = CFrame.fromMatrix((vec(p.x, ground(p.x, p.z, p.y + 0.4), p.z) + up * 0.02) * S :: any, vector.cross(up, f) :: any, up :: any, f :: any)
end
-- a new arena: its own dust, and none of the old marks
function Fx.settle(self: any, dust: any)
	DUST[1], DUST[2], DUST[3] = dust[1], dust[2], dust[3]
	table.clear(self.tint)
	for _, L in { self.marks, self.skids } do
		for _, q in L do
			q.CFrame = AWAY
		end
	end
	for i = #self.P, 1, -1 do
		self:lose(i)
	end
end

function Fx.step(self: any, dt: number)
	for i = #self.later, 1, -1 do
		local q = self.later[i]
		q.t -= dt
		if q.t <= 0 then
			table.remove(self.later, i)
			q.f()
		end
	end
	local parts, frames = {}, {}
	local function place(q: any, c: CFrame)
		table.insert(parts, q)
		table.insert(frames, c)
	end
	for i = #self.P, 1, -1 do
		local q: Puff = self.P[i]
		q.t += dt
		if q.t >= q.L then
			self:lose(i)
			continue
		end
		if q.t < 0 then
			continue
		end
		local d = exp(-q.d * dt)
		q.v = vec(q.v.x * d, q.v.y * d + q.up * (1 - d) * 1.4, q.v.z * d)
		q.p += q.v * dt
		local t = q.t / q.L
		local e = 1 - (1 - t) ^ 2.4
		local r = q.r * (1 + q.g * e) * (1 - 0.25 * t * t)
		-- fire while it is hot, then smoke
		local h = q.h * exp(-q.k * q.t)
		local stage = if h > 0.66 then 2 elseif h > 0.34 then 1 else 0
		if stage ~= q.stage then
			self:free(q)
			q.stage = stage
			local L = self.pool[stage + 1][q.kind]
			local n = #L
			if n > 0 then
				q.part = L[n]
				L[n] = nil
				q.tr, q.z = -1, 0
				if stage == 0 then
					local c = self.tint[q.c]
					if not c then
						c = Look.dim(Look.finish(q.c[1] * 1.22, q.c[2] * 1.22, q.c[3] * 1.22))
						self.tint[q.c] = c
					end
					q.part.Color = c
				end
			else
				q.stage = -1
			end
		end
		if q.part then
			-- it thins out in steps, never smoothly
			local gone = clamp((t - q.hole) / (1 - q.hole), 0, 1)
			local tr = if stage > 0 then 0 else (if gone > 0.7 and q.c ~= DUST then 0.5 else 0)
			if tr ~= q.tr then
				q.tr = tr
				q.part.Transparency = tr
			end
			-- giving a part a new size is dear in Roblox, moving it is cheap: so it grows in small steps
			local z = r * (1 - 0.85 * gone * gone)
			-- nothing may fill the glass: what is close to the eye stays small, and what reaches it is gone
			local away = mag(q.p - self.eye)
			z = math.min(z, away * 0.36)
			if math.abs(z - q.z) > q.z * (if q.c == DUST then 0.14 else 0.07) then
				q.z = z
				q.part.Size = self.size[q.part] * z
			end
			place(q.part, if away < (if q.c == DUST then 4.6 else 2.4) then AWAY else CFrame.new(q.p * S :: any))
		end
	end
	for i = #self.Sp, 1, -1 do
		local q: Spark = self.Sp[i]
		q.t += dt
		if q.t >= q.L then
			q.part.CFrame = AWAY
			table.insert(self.embers, q.part)
			table.remove(self.Sp, i)
			continue
		end
		q.v -= vec(0, q.g * dt, 0)
		q.p += q.v * dt
		if q.bounce and q.v.y < 0 then
			local g = ground(q.p.x, q.p.z, q.p.y + 0.8)
			if q.p.y < g then
				q.p = vec(q.p.x, g + 0.02, q.p.z)
				q.v = vec(q.v.x * 0.6, q.v.y * -0.42, q.v.z * 0.6)
			end
		end
		place(q.part, CFrame.lookAlong(q.p * S :: any, (if mag(q.v) > 1e-3 then q.v else vec(0, 0, 1)) :: any))
	end
	for i = #self.B, 1, -1 do
		local q: Shard = self.B[i]
		q.t += dt
		if q.t >= q.L then
			q.part.CFrame = AWAY
			table.insert(self.shards, q.part)
			table.remove(self.B, i)
			continue
		end
		q.v -= vec(0, 19 * dt, 0)
		q.p += q.v * dt
		local g = ground(q.p.x, q.p.z, q.p.y + 0.8)
		if q.p.y < g + 0.05 then
			q.p = vec(q.p.x, g + 0.05, q.p.z)
			q.v = vec(q.v.x * 0.62, math.abs(q.v.y) * 0.36, q.v.z * 0.62)
			q.ws *= 0.5
		end
		q.q = CFrame.fromAxisAngle(q.w, q.ws * dt) * q.q
		if q.trail then
			q.tt -= dt
			if q.tt < 0 then
				q.tt = 0.06
				local h = 1 - q.t / q.L
				self:puff(q.p, vec(0, 0, 0), { r = (0.05 + 0.15 * h) * max(0.6, q.s * 4), grow = 1.5, life = 0.22 + 0.42 * h, heat = h, cool = 3.6, rise = 1.4, col = SOOT, hole = 0.2 })
			end
		end
		place(q.part, q.q + (q.p * S :: any))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	for i = #self.G, 1, -1 do
		local g = self.G[i]
		g.t += dt
		if g.t >= g.L then
			g.q.CFrame = AWAY
			table.insert(g.list, g.q)
			table.remove(self.G, i)
		else
			g.f(g.q, g.t / g.L)
		end
	end
	self.shake *= exp(-5 * dt)
	self.flash *= exp(-14 * dt)
end

return Fx
