--!native
--!optimize 2
-- How cars travel between machines: 30 bytes each, thirty times a second. Small enough for eight cars in one packet
local vec = vector.create
local Wire = {}
local ONE = 30
local WK = { "seek", "fire", "ammo", "rail", "mine", "emp", "acid", "jav", "bash" }
local function quat(l: vector, u: vector, f: vector): (number, number, number, number)
	local t = l.x + u.y + f.z
	if t > 0 then
		local s = math.sqrt(t + 1) * 2
		return (u.z - f.y) / s, (f.x - l.z) / s, (l.y - u.x) / s, s / 4
	elseif l.x > u.y and l.x > f.z then
		local s = math.sqrt(1 + l.x - u.y - f.z) * 2
		return s / 4, (u.x + l.y) / s, (f.x + l.z) / s, (u.z - f.y) / s
	elseif u.y > f.z then
		local s = math.sqrt(1 + u.y - l.x - f.z) * 2
		return (u.x + l.y) / s, s / 4, (f.y + u.z) / s, (f.x - l.z) / s
	end
	local s = math.sqrt(1 + f.z - l.x - u.y) * 2
	return (f.x + l.z) / s, (f.y + u.z) / s, s / 4, (l.y - u.x) / s
end
local function basis(x: number, y: number, z: number, w: number): (vector, vector, vector)
	local n = 1 / math.sqrt(x * x + y * y + z * z + w * w)
	x, y, z, w = x * n, y * n, z * n, w * n
	return vec(1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w)), vec(2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w)), vec(2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y))
end
local function i16(b: buffer, o: number, v: number, k: number)
	buffer.writei16(b, o, math.clamp(math.round(v * k), -32767, 32767))
end
-- t: the sender's own game time, which the cars moved by. (The clock on the wall runs unevenly against it, and that shows)
function Wire.pack(cars: { any }, t: number): buffer
	local b = buffer.create(8 + ONE * #cars)
	buffer.writef64(b, 0, t)
	for i, f in cars do
		local o, c = 8 + (i - 1) * ONE, f.b
		buffer.writeu8(b, o, f.id)
		buffer.writeu32(b, o + 1, f.fl)
		i16(b, o + 5, c.p.x, 100)
		i16(b, o + 7, c.p.y, 100)
		i16(b, o + 9, c.p.z, 100)
		local x, y, z, w = quat(c.l, c.u, c.f)
		i16(b, o + 11, x, 32000)
		i16(b, o + 13, y, 32000)
		i16(b, o + 15, z, 32000)
		i16(b, o + 17, w, 32000)
		i16(b, o + 19, c.v.x, 200)
		i16(b, o + 21, c.v.y, 200)
		i16(b, o + 23, c.v.z, 200)
		buffer.writei8(b, o + 25, math.clamp(math.round((c.st or 0) * 100), -127, 127))
		buffer.writeu16(b, o + 26, math.clamp(math.ceil(f.hp), 0, 65535))
		buffer.writeu8(b, o + 28, table.find(WK, f.sel) or 1)
		buffer.writeu8(b, o + 29, math.clamp(math.ceil(f.ar), 0, 255))
	end
	return b
end
-- calls back with each car's id and state. Anything that is not a proper packet is ignored
function Wire.read(b: any, each: (number, any, number) -> ())
	if typeof(b) ~= "buffer" then
		return
	end
	local n = (buffer.len(b) - 8) / ONE
	if n ~= math.floor(n) or n < 0 or n > 8 then
		return
	end
	local t = buffer.readf64(b, 0)
	if t ~= t or math.abs(t) > 1e9 then
		return
	end
	for i = 0, n - 1 do
		local o = 8 + i * ONE
		local function r(k: number): number
			return buffer.readi16(b, o + k)
		end
		local x, y, z, w = r(11), r(13), r(15), r(17)
		if x == 0 and y == 0 and z == 0 and w == 0 then
			w = 1
		end
		local l, u, f = basis(x, y, z, w)
		each(buffer.readu8(b, o), { p = vec(r(5) / 100, r(7) / 100, r(9) / 100), l = l, u = u, f = f, v = vec(r(19) / 200, r(21) / 200, r(23) / 200), st = buffer.readi8(b, o + 25) / 100, hp = buffer.readu16(b, o + 26), fl = buffer.readu32(b, o + 1), sel = WK[buffer.readu8(b, o + 28)] or "seek", ar = buffer.readu8(b, o + 29) }, t)
	end
end
return Wire
