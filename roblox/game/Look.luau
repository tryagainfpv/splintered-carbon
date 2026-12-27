--!native
--!optimize 2
-- The light on the cars. Roblox's own light is off (the arena has its light painted in), so a car's colours are worked out here, in the
-- same four hard steps as in the original: every triangle knows its paint and one of 162 directions, and only what changes is updated.
local Look: any = {}
local SUN = vector.create(0, 1, 0)
local L: any = { sunC = { 1, 1, 1 }, sunI = 3, sky = { 1, 1, 1 }, earth = { 0.1, 0.1, 0.1 }, hemi = 1 }
local RAMP = { 70 / 255, 118 / 255, 205 / 255, 1 }
local DIRS: { vector } = {}
local max, min, clamp, floor = math.max, math.min, math.clamp, math.floor

-- the finish that lies over the whole picture in the original: brightness rolled off, colours a little stronger, shadows toward blue
local function finish(r: number, g: number, b: number): Color3
	r *= 1.12
	g *= 1.12
	b *= 1.12
	local m = 1 / (1 + max(r, g, b) * 0.22)
	r *= m
	g *= m
	b *= m
	local l = r * 0.3 + g * 0.59 + b * 0.11
	r, g, b = l + (r - l) * 1.18, l + (g - l) * 1.18, l + (b - l) * 1.18
	local t = clamp(l / 0.35, 0, 1)
	local k = (1 - t * t * (3 - 2 * t)) * 0.55
	r *= 1 - k * 0.2
	g *= 1 - k * 0.14
	b *= 1 + k * 0.16
	return Color3.new(clamp(r, 0, 1) ^ (1 / 2.2), clamp(g, 0, 1) ^ (1 / 2.2), clamp(b, 0, 1) ^ (1 / 2.2))
end
Look.finish = finish

-- paint in the light. step: 0 in shadow, 1 to 4 toward the sun. up: which way it faces, -1 to 1
local function lit(p: { number }, step: number, up: number): Color3
	local s = (if step == 0 then 0 else RAMP[step] * L.sunI) / math.pi
	local h = up * 0.5 + 0.5
	local e = L.hemi / math.pi
	local function c(i: number): number
		return (p[i] / 255) ^ 2.2 * (s * L.sunC[i] + e * (L.earth[i] * (1 - h) + L.sky[i] * h))
	end
	return finish(c(1), c(2), c(3))
end
local UPS = 7
local tables: { [any]: { { Color3 } } } = {}
-- every arena has its own sun and sky
Look.ver = 0
function Look.setLight(sun: any, light: any)
	SUN, L = vector.create(sun[1], sun[2], sun[3]), light
	Look.SUN = SUN
	Look.ver += 1
	table.clear(tables)
end
function Look.setDirs(dirs: any)
	for i, d in dirs do
		DIRS[i] = vector.create(d[1], d[2], d[3])
	end
end
local function ready(pal: any): { { Color3 } }
	local t = tables[pal]
	if not t then
		t = {}
		for i, p in pal do
			local row = table.create(5 * UPS)
			for step = 0, 4 do
				for u = 0, UPS - 1 do
					row[step * UPS + u + 1] = lit(p, step, u / (UPS - 1) * 2 - 1)
				end
			end
			t[i] = row
		end
		tables[pal] = t
	end
	return t
end

-- a paint as it is put on the mesh: in a strong white light. What an arena's own light makes of it is a tint over that
local bases: { [any]: { Color3 } } = {}
function Look.full(pal: any, q: number): Color3
	local B = bases[pal]
	if not B then
		B = {}
		for i, p in pal do
			B[i] = finish((p[1] / 255) ^ 2.2 * 1.45, (p[2] / 255) ^ 2.2 * 1.45, (p[3] / 255) ^ 2.2 * 1.45)
		end
		bases[pal] = B
	end
	return B[q + 1]
end
-- what to tint a piece with at each step of light, so that its paints come out right. count: how much of it is which paint
function Look.tints(pal: any, count: { [number]: number }): { Color3 }
	local T, out = ready(pal), {}
	for at = 1, 5 * UPS do
		local r, g, b, wr, wg, wb = 0, 0, 0, 0, 0, 0
		for q, n in count do
			local c, f = T[q + 1][at], Look.full(pal, q)
			r, g, b = r + c.R * n, g + c.G * n, b + c.B * n
			wr, wg, wb = wr + f.R * n, wg + f.G * n, wb + f.B * n
		end
		out[at] = Color3.new(min(1, r / max(wr, 1e-6)), min(1, g / max(wg, 1e-6)), min(1, b / max(wb, 1e-6)))
	end
	return out
end

-- A painter for one car. pieces: { part, dir, tint }
function Look.painter(pieces: { any })
	local was = table.create(#pieces, -1)
	-- left, roof, nose: the car's own directions. shade: something stands between it and the sun. hurt: scorched. ghost: hardly there
	return function(l: vector, u: vector, f: vector, shade: boolean, hurt: number, again: boolean)
		local k = 1 - 0.55 * hurt
		for i, q in pieces do
			local d = DIRS[q.dir]
			local n = l * d.x + u * d.y + f * d.z
			local step = if shade then 0 else min(3, floor((vector.dot(n, SUN) * 0.5 + 0.5) * 4)) + 1
			local at = step * UPS + clamp(floor((n.y * 0.5 + 0.5) * (UPS - 1) + 0.5), 0, UPS - 1) + 1
			if at ~= was[i] or again then
				was[i] = at
				local c = q.tint[at]
				q.part.Color = if hurt > 0 then Color3.new(c.R * k, c.G * k * 0.97, c.B * k * 0.95) else c
			end
		end
	end
end
-- wheels turn too fast for that: their sides are lit, their treads are not, and an arena's light is one tint over them
function Look.wheel(pal: any, key: { number }): Color3
	local c, d = Look.full(pal, key[1]), DIRS[key[2] + 1]
	local k = if math.abs(d.x) > 0.55 then 1 else 0.5
	return Color3.new(c.R * k, c.G * k, c.B * k)
end
local grey = { { 90, 90, 90 } }
function Look.wheelTint(): Color3
	return Look.tints(grey, { [0] = 1 })[3 * UPS + 4]
end
-- Roblox's Neon shines about half as bright again, which turns a warm yellow lime. This is the colour to ask for to get the one that is meant
function Look.neon(c: Color3): Color3
	if c.R >= c.G and c.G > c.R * 0.4 and c.B < c.G * 0.72 then
		return Color3.new(c.R, c.G * 0.66, c.B * 0.7)
	end
	return c
end
return Look
