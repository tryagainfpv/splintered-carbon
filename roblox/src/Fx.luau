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

local SOOT, SMOKE, DUST, PALE, CARBON, EMBER = { 0.075, 0.062, 0.078 }, { 0.21, 0.18, 0.21 }, { 0.60, 0.40, 0.36 }, { 0.55, 0.49, 0.50 }, { 0.03, 0.03, 0.036 }, { 0.9, 0.3, 0.08 }
local HOT, WHITE, EMB, TRACE = Color3.fromRGB(255, 190, 80), Color3.fromRGB(255, 245, 210), Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 215, 120)

type Puff = { p: vector, v: vector, r: number, g: number, L: number, t: number, h: number, k: number, c: { number }, up: number, d: number, s: number, part: any, stage: number, kind: number, tr: number, z: number, hole: number }
type Spark = { p: vector, v: vector, L: number, t: number, g: number, len: number, w: number, bounce: boolean, part: any }
type Shard = { p: vector, v: vector, q: CFrame, w: Vector3, ws: number, t: number, L: number, part: any, trail: boolean, tt: number, s: number }

local Fx = {}
Fx.__index = Fx

function Fx.new(folder: any, made: { any }): any
	local self: any = setmetatable({ folder = folder, P = {} :: { Puff }, Sp = {} :: { Spark }, B = {} :: { Shard }, G = {}, shake = 0, flash = 0, eye = vec(0, 0, 0), cam = CFrame.new() }, Fx)
	-- the lumps: four shapes, each as smoke, as dying fire and as full fire. pool[stage + 1][shape]
	self.pool = { {}, {}, {} }
	self.size = {}
	self.keep = {}
	for _, m in made do
		if m.group == "puff" then
			local it = m.item
			self.pool[it.stage + 1][it.v + 1] = { m.part }
			self.size[m.part] = m.part.Size
			self.keep[m.part] = m
		elseif m.group == "fx" then
			self[m.name] = m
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
	self.sparks = neon("Part", 260, Vector3.new(0.1, 0.1, 1))
	self.shards = neon("WedgePart", 60, Vector3.new(0.3, 0.1, 0.5))
	for _, q in self.shards do
		q.Material = Enum.Material.SmoothPlastic
	end
	self.starSize, self.ringSize = self.star.part.Size, self.ring.part.Size
	self.star.part.Material = Enum.Material.Neon
	self.ring.part.Material = Enum.Material.Neon
	self.stars, self.rings = many(self.star.part, 14), many(self.ring.part, 8)
	self.scorch.part.Color = Color3.fromRGB(38, 28, 40)
	self.scorchSize = self.scorch.part.Size
	self.marks, self.mi = many(self.scorch.part, 14), 0
	-- firelight on the ground: a patch of glow. Roblox's own lights would have to work the whole arena out again
	self.flares = many(self.scorch.part, 6)
	for _, q in self.flares do
		q.Material = Enum.Material.Neon
	end
	self.tint = {}
	return self
end

function Fx.puff(self: any, p: vector, v: vector, o: any)
	if #self.P >= 130 then
		self:drop(1)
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
function Fx.drop(self: any, i: number)
	self:free(self.P[i])
	table.remove(self.P, i)
end
function Fx.spark(self: any, p: vector, v: vector, o: any)
	local n = #self.sparks
	if n == 0 then
		return
	end
	local q = self.sparks[n]
	self.sparks[n] = nil
	local w = max(0.05, (o.w or 0.035) * 1.5)
	local sp = mag(v)
	q.Size = Vector3.new(w * S, w * S, clamp(sp * (o.len or 0.035), w, o.max or 9) * S)
	q.Color = o.col or HOT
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
	q.Color = Look.finish(c[1] * 1.2, c[2] * 1.2, c[3] * 1.2)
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
		q.Color = col
		local z = r * (1 - 0.4 * t)
		q.Size = Vector3.new(self.starSize.X * z, self.starSize.Y * z, 0.05)
		q.CFrame = self.cam.Rotation * CFrame.Angles(0, 0, roll) + (p :: any) * S
	end)
end
function Fx.ringOut(self: any, p: vector, r: number, life: number, col: Color3)
	self:glow(self.rings, life, function(q: any, t: number)
		local e = 1 - (1 - t) ^ 3
		q.Color = col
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
		q.Color = col
		q.Transparency = 0.45 + 0.5 * floor(t * 5) / 5
		if t == 0 then
			q.Size = Vector3.new(self.scorchSize.X * r, 0.05, self.scorchSize.Z * r)
		end
		q.CFrame = at
	end)
end
function Fx.mark(self: any, p: vector, r: number)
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
function Fx.hit(self: any, p: vector, n: vector, metal: boolean)
	self:starburst(p, 0.5, 0.05, Color3.fromRGB(255, 224, 160))
	for _ = 1, if metal then 6 else 3 do
		self:spark(p, vec(n.x * rand(3, 9) + rand(-5, 5), n.y * 4 + rand(1, 8), n.z * rand(3, 9) + rand(-5, 5)), { life = rand(0.15, 0.45), w = 0.022, len = 0.04 })
	end
	if not metal and random() < 0.5 then
		self:puff(p, vec(n.x * 2, 1.2, n.z * 2), { r = 0.1, grow = 3.4, life = 0.45, col = DUST })
	end
end
function Fx.tracer(self: any, A: vector, B: vector)
	local d = B - A
	local L = mag(d)
	if L < 2 then
		return
	end
	d /= L
	local s = min(3, L * 0.3)
	self:spark(A + d * s, d * 190, { life = (L - s) / 190, w = 0.032, len = 0.0125, max = 2.6, g = 0, col = TRACE })
end
function Fx.muzzle(self: any, p: vector, d: vector)
	self:starburst(p + d * 0.15, rand(0.34, 0.6), 0.045, Color3.fromRGB(255, 214, 138))
	if random() < 0.35 then
		self:puff(p, d * 3, { r = 0.07, grow = 3, life = 0.32, col = DUST, rise = 1.6 })
	end
end
function Fx.dust(self: any, p: vector, v: vector, k: number)
	self:puff(p, v * 0.2, { r = 0.16 * k, grow = 3.4, life = rand(0.45, 0.8), rise = 1.1, col = DUST, drag = 2 })
end
function Fx.wound(self: any, p: vector, v: vector, k: number)
	self:puff(p, v * 0.35, { r = 0.16 + 0.12 * k, grow = 3.4, life = rand(0.7, 1.2), heat = if k > 0.75 then 0.95 else 0, cool = 3, rise = 3.2, col = if k > 0.5 then SOOT else SMOKE, drag = 1.6 })
end
function Fx.thrust(self: any, p: vector, d: vector, v: vector, dt: number)
	if random() < dt * 40 then
		self:puff(p, d * 9 + v, { r = 0.11, grow = 1.3, life = 0.26, heat = 1.2, cool = 3.2, rise = 0.6, col = SMOKE })
	end
	if random() < dt * 30 then
		self:spark(p, v + d * 17 + vec(rand(-1.6, 1.6), rand(-1, 1.6), rand(-1.6, 1.6)), { life = 0.32, w = 0.03 })
	end
end

function Fx.step(self: any, dt: number)
	local parts, frames = {}, {}
	local function place(q: any, c: CFrame)
		table.insert(parts, q)
		table.insert(frames, c)
	end
	for i = #self.P, 1, -1 do
		local q: Puff = self.P[i]
		q.t += dt
		if q.t >= q.L then
			self:drop(i)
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
						c = Look.finish(q.c[1] * 1.22, q.c[2] * 1.22, q.c[3] * 1.22)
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
			local tr = if stage > 0 then 0 else (if q.c == DUST then 0.35 + (if gone > 0.55 then 0.35 else 0) elseif gone > 0.7 then 0.5 else 0)
			if tr ~= q.tr then
				q.tr = tr
				q.part.Transparency = tr
			end
			-- giving a part a new size is dear in Roblox, moving it is cheap: so it grows in small steps
			local z = r * (1 - (if q.c == DUST then 0.35 else 0.85) * gone * gone)
			if math.abs(z - q.z) > q.z * 0.05 then
				q.z = z
				q.part.Size = self.size[q.part] * z
			end
			place(q.part, CFrame.new(q.p * S :: any))
		end
	end
	for i = #self.Sp, 1, -1 do
		local q: Spark = self.Sp[i]
		q.t += dt
		if q.t >= q.L then
			q.part.CFrame = AWAY
			table.insert(self.sparks, q.part)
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
