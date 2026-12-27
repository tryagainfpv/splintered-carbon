--!native
--!optimize 2
-- The arenas as you see them. One is up at a time; the next can be built quietly while the scores are showing.
local Lighting = game:GetService("Lighting")
local Loader = require(script.Parent.Loader) :: any
local Look = require(script.Parent.Look) :: any
local Arena = require(script.Parent.Arena) :: any
local View = require(script.Parent.View) :: any
local S = Loader.S
local AWAY = CFrame.new(0, -4000, 0)
local Stage: any = { now = nil, ready = {}, busy = nil }
local arenas: any, world: any = nil, nil

function Stage.setup(folder: any, w: any)
	arenas, world = folder, w
	Stage.pads = {}
end
-- builds an arena, or waits for it if somebody else is already at it
function Stage.build(key: string, progress: ((number, string) -> ())?): any
	while Stage.busy do
		task.wait(0.1)
	end
	if Stage.ready[key] then
		return Stage.ready[key]
	end
	Stage.busy = key
	local ok, out = pcall(function()
		if progress then
			progress(0.02, "Fetching the arena")
		end
		local pack = Loader.open(arenas:WaitForChild(key, 120))
		local meta = pack.meta
		local T: any = { key = key, meta = meta, folder = Instance.new("Folder"), sky = {} }
		T.folder.Name = key
		local list = {}
		for _, it in meta.items do
			if it.kind ~= "tex" then
				table.insert(list, it)
			end
		end
		Loader.all(list, function(it)
			local m = pack.build(it)
			local part = m.part
			if it.group == "sky" then
				part.Size *= 285
				table.insert(T.sky, { part = part, at = m.c * S * 285 })
				part.Parent = T.folder
			elseif it.group == "pine" then
				for k, q in meta.pines do
					local t = if k == 1 then part else Loader.copy(m)
					t.Size = part.Size
					T.pine = T.pine or part.Size
					t.Size = T.pine * Vector3.new(q[4], q[5], q[6])
					t.CFrame = CFrame.new(Vector3.new(q[1], q[2], q[3]) * S + m.c * S * Vector3.new(q[4], q[5], q[6]))
					t.Parent = T.folder
					if k % 40 == 0 then
						pack.breathe()
					end
				end
			elseif it.group == "parked" then
				T.car = (T.car or 0)
				local list = meta.parked[(tonumber(string.sub(it.name, 4)) or 0) + 1]
				for k, q in list do
					local t = if k == 1 then part else Loader.copy(m)
					t.CFrame = CFrame.new(Vector3.new(q[1], q[2], q[3]) * S + m.c * S)
					t.Parent = T.folder
				end
			elseif it.group == "heli" then
				local name, piece = table.unpack(string.split(it.name, "_"))
				T.heli = T.heli or {}
				T.heli[name] = T.heli[name] or {}
				table.insert(T.heli[name], { part = part, c = m.c, spin = piece == "rotor" })
				part.Parent = T.folder
			else
				part.CFrame = CFrame.new(m.c * S)
				if it.group == "grass" then
					part.DoubleSided = true
				elseif it.group == "lamp" then
					part.Material = Enum.Material.Neon
				end
				part.Parent = T.folder
			end
		end, function(k)
			if progress then
				progress(0.04 + 0.94 * k, "Building " .. (Arena.Maps[key].name or "the range"))
			end
		end)
		T.chart = if key ~= "range" then pack.sheet("chart", 28) else nil
		return T
	end)
	Stage.busy = nil
	if not ok then
		error(out, 0)
	end
	Stage.ready[key] = out
	return out
end
-- puts an arena up and clears the old one away
function Stage.show(key: string, fx: any)
	local T = Stage.ready[key]
	if Stage.now == T then
		return
	end
	if Stage.now then
		local old = Stage.now
		if old.key ~= "range" and key ~= "range" then
			Stage.ready[old.key] = nil
			old.folder:Destroy()
		else
			old.folder.Parent = nil
		end
	end
	Stage.now = T
	T.folder.Parent = world
	Look.setLight(T.meta.sun, T.meta.light)
	fx:settle(T.meta.dust)
	for _, q in Stage.barrels or {} do
		for _, p in ipairs(q) do
			p:Destroy()
		end
	end
	Stage.barrels = {}
	local made: any = {}
	for i, b in Arena.barrels do
		Stage.barrels[i] = {}
		for _, n in { "barrel", "barrel_lit" } do
			if View.things[n] then
				local first = made[n]
				if not first then
					first = View.pack.build(View.things[n])
					made[n] = first
				end
				local part = if first.used then Loader.copy(first) else first.part
				first.used = true
				local m = { part = part, c = first.c }
				m.part.CFrame = CFrame.new(b.x * S, b.y * S, b.z * S) * CFrame.Angles(0, i, 0) * CFrame.new(m.c * S)
				m.part.Parent = world
				table.insert(Stage.barrels[i], m.part)
			end
		end
	end
	Stage.effects(key)
end
-- weather and the like, each made the way Roblox does it best
local snow: any, beam: any = nil, nil
function Stage.effects(key: string)
	if key == "whiteout" and not snow then
		snow = Instance.new("Part")
		Loader.flat(snow)
		snow.Size, snow.Transparency, snow.Parent = Vector3.new(120, 1, 120), 1, world
		local e: any = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate, e.Lifetime, e.Speed = 260, NumberRange.new(3.5, 5), NumberRange.new(9, 15)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(14, 14)
		e.Size = NumberSequence.new(0.42)
		e.Transparency = NumberSequence.new(0.05)
		e.LightInfluence, e.LightEmission = 0, 0.4
		e.Color = ColorSequence.new(Color3.fromRGB(236, 246, 255))
		e.Parent = snow
		beam = Instance.new("Part")
		Loader.flat(beam)
		beam.Shape, beam.Material, beam.Color, beam.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, Color3.fromRGB(110, 255, 225), 1
		beam.Size, beam.CFrame, beam.Parent = Vector3.new(30 * S, 2.4 * S, 2.4 * S), CFrame.new(0, 5.4 * S, 0) * CFrame.Angles(0, 0, math.pi / 2), world
	elseif key ~= "whiteout" and snow then
		snow:Destroy()
		beam:Destroy()
		snow, beam = nil, nil
	end
end
local NAMES: any = {}
local function icon(k: string): { any }
	local L = NAMES[k]
	if L and #L > 0 then
		return table.remove(L) :: any
	end
	local out: any = { k = k }
	for _, n in { "icon_" .. k, "icon_" .. k .. "_lit" } do
		if View.things[n] then
			local m = View.pack.build(View.things[n])
			m.part.Material = if string.find(n, "_lit") then Enum.Material.Neon else m.part.Material
			m.part.Parent = world
			table.insert(out, { m.part, CFrame.new(m.c * S) })
		end
	end
	return out
end
-- the pickups: a plate, a ring of light and the thing itself, turning in the air
function Stage.pickups(pads: { any }, fx: any, time: number, eye: vector)
	local put = View.put
	for i, p in pads do
		local q = Stage.pads[i]
		if not q then
			local base = View.pack.build(View.things.pad)
			base.part.Parent = world
			local ring = Loader.copy(fx.ring)
			ring.Parent = world
			ring.Size = fx.ringSize * Vector3.new(1.15, 1, 1.15)
			q = { base = base.part, c = CFrame.new(base.c * S), ring = ring, up = nil }
			Stage.pads[i] = q
		end
		local up = p.back <= 0 and p.s ~= 0
		if up ~= q.up or p.x ~= q.x or p.z ~= q.z or p.k ~= q.k then
			if q.icon and (not up or p.k ~= q.k) then
				for _, a in q.icon do
					if type(a) == "table" then
						put(a[1], AWAY)
					end
				end
				NAMES[q.icon.k] = NAMES[q.icon.k] or {}
				table.insert(NAMES[q.icon.k], q.icon)
				q.icon = nil
			end
			q.up, q.x, q.z, q.k = up, p.x, p.z, p.k
			local c = CFrame.new(p.x * S, (p.y + 0.02) * S, p.z * S)
			put(q.base, if up then c * q.c else AWAY)
			put(q.ring, if up then c * CFrame.new(0, 0.2 * S, 0) else AWAY)
			if up then
				q.icon = icon(p.k)
				q.ring.Color = fx:colour(p.k)
			end
		end
		if q.icon and vector.magnitude(vector.create(p.x, p.y, p.z) - eye) < 130 then
			local c = CFrame.new(p.x * S, (p.y + 1.4 + math.sin(time * 2 + i) * 0.14) * S, p.z * S) * CFrame.Angles(0, time * 1.6 + i, 0)
			for _, a in q.icon do
				if type(a) == "table" then
					put(a[1], c * a[2])
				end
			end
		end
	end
	-- the range has fewer than an arena
	for i = #pads + 1, #Stage.pads do
		local q = Stage.pads[i]
		if q.up then
			q.up = false
			put(q.base, AWAY)
			put(q.ring, AWAY)
			if q.icon then
				for _, a in q.icon do
					if type(a) == "table" then
						put(a[1], AWAY)
					end
				end
				NAMES[q.icon.k] = NAMES[q.icon.k] or {}
				table.insert(NAMES[q.icon.k], q.icon)
				q.icon = nil
			end
		end
	end
end
-- what goes on in an arena by itself: fires, chimney smoke, blown snow, sparks, helicopters
local FIRES = { vector.create(-26, 0.4, -91), vector.create(92, 0.6, 27.5), vector.create(31.5, 8.5, -27), vector.create(-60.5, 1.6, -22) }
local FIRE_SIZE = { 1.1, 1.2, 0.7, 0.6 }
local HELI: any = { gunship = { r = 74, y = 33, w = 0.21, dir = 1, x = -6, z = 0, a = 0, mast = 0.5 }, lifter = { r = 112, y = 44, w = 0.115, dir = -1, x = 10, z = 10, a = 2, mast = 0.8 } }
local SOOT, GREY, SNOW = { 0.065, 0.06, 0.065 }, { 0.84, 0.85, 0.86 }, { 0.78, 0.87, 1 }
local CUTS = { vector.create(-12.4, 6.4, 9), vector.create(12.4, 6.2, -9.5), vector.create(-12.3, 3.4, 12.6), vector.create(12.3, 4.4, 12.4), vector.create(-26, 9.9, 74) }
local random, sin, cos = math.random, math.sin, math.cos
local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local flash: any = { left = 0, p = vector.zero }
function Stage.life(fx: any, dt: number, t: number, eye: vector)
	local T = Stage.now
	if not T then
		return
	end
	local v = vector.create
	if T.key == "deadstick" then
		for i, p in FIRES do
			local s, far = FIRE_SIZE[i], vector.magnitude(FIRES[i] - eye)
			if far < 150 then
				if random() < dt * 6 * s then
					fx:puff(p + v(rand(-0.9, 0.9) * s, 0, rand(-0.9, 0.9) * s), vector.zero, { r = 0.3 * s, grow = 2.2, life = rand(0.6, 1), heat = 1.15, cool = 2.2, rise = 3.4, col = SOOT })
				end
				if random() < dt * 3.8 * s then
					fx:puff(p + v(rand(-0.5, 0.5), 1.6, rand(-0.5, 0.5)), v(1.4, 1.5, 0.5), { r = 0.8 * s, grow = 4, life = rand(3, 4.4), rise = 3.6, col = SOOT })
				end
				if far < 70 and random() < dt * 2.5 then
					fx:spark(p + v(0, 0.6, 0), v(rand(-1, 1), rand(2, 6), rand(-1, 1)), { life = rand(0.8, 1.8), w = 0.035, g = 1, len = 0.02 })
				end
			end
		end
		for name, L in T.heli or {} do
			local h = HELI[name]
			local a, r = h.a + t * h.w * h.dir, h.r + sin(t * 0.13 + h.a) * 9
			local cf = CFrame.new((h.x + cos(a) * r) * S, (h.y + sin(t * 0.31 + h.a) * 3) * S, (h.z + sin(a) * r * 0.86) * S) * CFrame.fromEulerAnglesYXZ(0.13 + sin(t * 0.7) * 0.02, math.atan2(-sin(a) * h.dir, cos(a) * 0.86 * h.dir), h.dir * 0.17 + sin(t * 0.9 + h.a) * 0.03)
			local at = (cf.Position / S) :: any
			if not Stage.rotor or name == "gunship" or vector.magnitude(at - eye) < vector.magnitude(Stage.rotor - eye) then
				Stage.rotor = at
			end
			for _, q in L do
				View.put(q.part, if q.spin then cf * CFrame.new(0, 0, h.mast * S) * CFrame.Angles(0, t * 19, 0) * CFrame.new((q.c - v(0, 0, h.mast)) * S) else cf * CFrame.new(q.c * S))
			end
		end
	elseif T.key == "kiln" then
		if random() < dt * 5 then
			local a, r = rand(0, 6.283), rand(0, 7)
			fx:spark(v(cos(a) * r, -6.3, sin(a) * r), v(rand(-1, 1), rand(3, 9), rand(-1, 1)), { life = rand(1.5, 3.4), w = 0.05, g = 0.6, len = 0.02 })
		end
		if random() < dt * 1.4 then
			local a, r = rand(0, 6.283), rand(2, 6)
			fx:puff(v(cos(a) * r, -6.3, sin(a) * r), vector.zero, { r = 0.35, grow = 2.6, life = 2.4, heat = 0.9, cool = 1.6, rise = 2.6, col = SOOT })
		end
	elseif T.key == "whiteout" then
		if random() < dt * 4 then
			local a, r = rand(0, 6.283), rand(44, 48)
			local x, z = cos(a) * r, sin(a) * r
			fx:puff(v(x, Arena.floor(x, z) + 0.2, z), v(rand(2, 5), rand(0.3, 1), rand(0.5, 2)), { r = 0.22, grow = 4, life = rand(1, 1.8), rise = 0.1, drag = 0.6, col = SNOW })
		end
	elseif T.key == "foundry" then
		if random() < dt * 2 then
			fx:puff(v(({ -20, 12, 24 })[random(1, 3)] + rand(-2, 2), 0.2, 34 + rand(-3, 3)), vector.zero, { r = 0.22, grow = 4, life = 1.7, rise = 2.2, col = GREY })
		end
		if vector.magnitude(eye - v(80, 0, 8)) < 70 and random() < dt * 12 then
			fx:spark(v(80 + rand(-9, 9), rand(1.4, 2.6), 10.2), v(rand(-2, 2), rand(1, 5), rand(-7, -2)), { life = rand(0.5, 1.2), w = 0.03 })
		end
	elseif T.key == "breaker" then
		-- somebody is cutting a hull up
		flash.left -= dt
		if flash.left < 0 then
			flash.left = rand(2.5, 5)
			flash.p = CUTS[random(1, #CUTS)]
		end
		if flash.left < 2.4 and vector.magnitude(flash.p - eye) < 110 and random() < dt * 36 then
			fx:spark(flash.p, v(rand(-3, 3), rand(-1, 4), rand(-3, 3)), { life = rand(0.6, 1.4), w = 0.035 })
		end
	end
end
function Stage.step(cam: CFrame, time: number)
	local T = Stage.now
	if not T then
		return
	end
	for _, q in (if #T.sky > 0 then T.sky else Stage.oldSky or {}) do
		View.put(q.part, CFrame.new(cam.Position + q.at))
	end
	for i, q in Stage.barrels or {} do
		local b = Arena.barrels[i]
		local up = b ~= nil and b.gone <= 0
		if q.up ~= up then
			q.up = up
			for _, p in q do
				if type(p) ~= "boolean" then
					p.Transparency = if up then 0 else 1
				end
			end
		end
	end
	if snow then
		snow.CFrame = CFrame.new(cam.Position + cam.LookVector * 40 + Vector3.new(0, 45, 0))
		local p = time % 7
		beam.Transparency = if p > 1.35 and p < 2.1 then 1 - 0.55 * math.sin((p - 1.35) / 0.75 * math.pi) else 1
	end
end
return Stage
