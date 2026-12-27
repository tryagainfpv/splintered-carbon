--!native
--!optimize 2
-- The light on the cars. Roblox's own light is off (the arena has its light painted in), so a car's colours are worked out here, in the
-- same four hard steps as in the original: every triangle knows its paint and one of 162 directions, and only what changes is updated.
local Pack = require(script.Parent.Pack) :: any

local Look = {}
local SUN = vector.create(Pack.sun[1], Pack.sun[2], Pack.sun[3])
Look.SUN = SUN
local L = Pack.light
local RAMP = { 70 / 255, 118 / 255, 205 / 255, 1 }
local DIRS: { vector } = {}
for i, d in Pack.dirs do
	DIRS[i] = vector.create(d[1], d[2], d[3])
end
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

-- A painter for one car. meshes: { mesh, ids, keys } with keys[i] = { paint, direction }
function Look.painter(pal: any, meshes: { { mesh: any, ids: { number }, keys: { { number } } } })
	local T = ready(pal)
	local per: { { { any } } } = table.create(#DIRS)
	for i = 1, #DIRS do
		per[i] = {}
	end
	for _, m in meshes do
		for i, k in m.keys do
			table.insert(per[k[2] + 1], { m.mesh, m.ids[i], T[k[1] + 1] })
		end
	end
	local was = table.create(#DIRS, -1)
	-- left, roof, nose: the car's own directions. shade: true when something stands between it and the sun
	return function(l: vector, u: vector, f: vector, shade: boolean)
		for i, d in DIRS do
			local list = per[i]
			if #list == 0 then
				continue
			end
			local n = l * d.x + u * d.y + f * d.z
			local step = if shade then 0 else min(3, floor((vector.dot(n, SUN) * 0.5 + 0.5) * 4)) + 1
			local at = step * UPS + clamp(floor((n.y * 0.5 + 0.5) * (UPS - 1) + 0.5), 0, UPS - 1) + 1
			if at ~= was[i] then
				was[i] = at
				for _, q in list do
					q[1]:SetColor(q[2], q[3][at])
				end
			end
		end
	end
end
-- wheels turn too fast for that: their sides are lit, their treads are not
function Look.wheel(pal: any, key: { number }): Color3
	local d = DIRS[key[2] + 1]
	return ready(pal)[key[1] + 1][(if math.abs(d.x) > 0.55 then 3 else 1) * UPS + 4]
end

-- a body that cannot be repainted as it turns: roof in the sun, sides half in it, the underneath dark
function Look.still(pal: any, key: { number }): Color3
	local d = DIRS[key[2] + 1]
	return ready(pal)[key[1] + 1][(if d.y > 0.5 then 4 elseif d.y > -0.4 then 3 else 1) * UPS + clamp(floor((d.y * 0.5 + 0.5) * (UPS - 1) + 0.5), 0, UPS - 1) + 1]
end

return Look
