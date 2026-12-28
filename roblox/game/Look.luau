--!native
--!optimize 2
-- The light. Arenas have theirs painted in, and are turned side-on to Roblox's sun so that it leaves them alone (see Loader). The cars are
-- lit by that sun: each has a painted sheet, and one tint a car brings in the colours of the arena, the shade and the scorch marks.
local Lighting = game:GetService("Lighting")
local Look: any = {}
local max, clamp, asin, sqrt = math.max, math.clamp, math.asin, math.sqrt
Look.BRIGHT = 2.6
-- what that adds to a face turned right at the sun, and to one turned right away from it
local SUNNY, BEHIND = 0.56 * Look.BRIGHT, 0.23 * Look.BRIGHT
-- things that were painted for no light at all, and now get a little of the sun
Look.DIM = (1 / (1 + SUNNY * 0.55)) ^ (1 / 2.2)
function Look.dim(c: Color3): Color3
	return Color3.new(c.R * Look.DIM, c.G * Look.DIM, c.B * Look.DIM)
end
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

local function straight(c: Color3): { number }
	return { c.R ^ 2.2, c.G ^ 2.2, c.B ^ 2.2 }
end
Look.ver, Look.SUN, Look.open, Look.shade = 0, vector.create(0, 1, 0), Color3.new(1, 1, 1), Color3.new(0.5, 0.5, 0.5)
-- every arena has its own sun and sky
function Look.setLight(sun: any, light: any)
	Look.SUN = vector.create(sun[1], sun[2], sun[3])
	Look.ver += 1
	-- the hour and the place on earth where the sun stands like that
	local up = asin(clamp(sun[3], -0.9, 0.9))
	Lighting.GeographicLatitude = math.deg(up) + 23.5
	Lighting.ClockTime = 12 + math.deg(asin(clamp(-sun[1] / sqrt(1 - sun[3] * sun[3]), -0.99, 0.99))) / 15
	Lighting.Brightness = Look.BRIGHT
	-- a mid grey as the original draws it here, against the same grey on the sheet
	local grey = 0.3
	local sheet = straight(finish(grey * 1.35, grey * 1.35, grey * 1.35))
	local function tint(s: number, h: number, sunny: number): Color3
		local e = {}
		for i = 1, 3 do
			e[i] = grey * (s * light.sunI * light.sunC[i] + light.hemi * (light.earth[i] * (1 - h) + light.sky[i] * h)) / math.pi
		end
		local c = straight(finish(e[1], e[2], e[3]))
		return Color3.new((c[1] / sheet[1] / (1 + sunny)) ^ (1 / 2.2), (c[2] / sheet[2] / (1 + sunny)) ^ (1 / 2.2), (c[3] / sheet[3] / (1 + sunny)) ^ (1 / 2.2))
	end
	Look.open, Look.shade = tint(1, 0.8, SUNNY * 0.42), tint(0.06, 0.8, SUNNY * 0.5)
end
-- the tint for a car. shade: 0 in the sun, 1 out of it. hurt: how scorched it is
function Look.car(shade: number, hurt: number): Color3
	local c: Color3 = if shade <= 0 then Look.open elseif shade >= 1 then Look.shade else Look.open:Lerp(Look.shade, shade)
	local k = 1 - 0.55 * hurt
	return if hurt > 0 then Color3.new(c.R * k, c.G * k * 0.97, c.B * k * 0.95) else c
end
-- Roblox's Neon shines about half as bright again, which turns a warm yellow lime. This is the colour to ask for to get the one that is meant
function Look.neon(c: Color3): Color3
	if c.R >= c.G and c.G > c.R * 0.4 and c.B < c.G * 0.72 then
		return Color3.new(c.R, c.G * 0.66, c.B * 0.7)
	end
	return c
end
return Look
