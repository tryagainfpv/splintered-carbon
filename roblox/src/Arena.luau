--!native
--!optimize 2
-- What is solid in the arena, how high the ground is, and what stops a bullet. Line for line the same rules as arena.js. Metres.
-- Nothing here touches Roblox, so it can be tested on its own.
local Map = require(script.Parent.KilnMap) :: any

local EDGE, PIT, DEEP, SLAG = 118, 34, 7, 8.5
local abs, sqrt, floor_, cos, sin, max, min, pi = math.abs, math.sqrt, math.floor, math.cos, math.sin, math.max, math.min, math.pi
local clamp = math.clamp
local HUGE = 1e9

export type Solid = { k: string, x: number, z: number, hx: number, hz: number, y0: number, a: number, b: number, yaw: number, thick: number?, c: number, s: number, r: number }
export type Barrel = { i: number, x: number, z: number, y: number, r: number, gone: number, hp: number }
export type Obstacle = { box: boolean, x: number, z: number, yaw: number, hx: number, hz: number, r: number, y0: number, y1: number, rail: boolean, brk: number?, loss: number, kind: string, barrel: Barrel?, s: Solid?, ax: number, az: number, ad: number }

local Arena = { EDGE = EDGE, SLAG = SLAG }
local walls: { { number } } = Map.walls
local corners: { { number } } = Map.corners
local rounds: { { x: number, z: number, r: number, y0: number, y1: number } } = Map.rounds
local solids: { Solid } = {}
for _, q in Map.solids do
	table.insert(solids, { k = q.k, x = q.x, z = q.z, hx = q.hx, hz = q.hz, y0 = q.y0, a = q.a, b = q.b, yaw = q.yaw, thick = q.thick, c = cos(q.yaw), s = sin(q.yaw), r = sqrt(q.hx * q.hx + q.hz * q.hz) })
end
local barrels: { Barrel } = {}
for i, b in Map.barrels do
	barrels[i] = { i = i, x = b[1], z = b[2], y = b[3], r = 0.62, gone = 0, hp = 5 }
end
Arena.barrels = barrels
Arena.solids = solids
Arena.walls = walls
Arena.corners = corners
Arena.spots = Map.spots :: { { number } }
Arena.spawns = Map.spawns :: { { x: number, z: number, yaw: number } }

local function edge(x: number, z: number): number
	local m = -HUGE
	for _, a in walls do
		local d = x * a[1] + z * a[2] - a[3]
		if d > m then
			m = d
		end
	end
	return m + EDGE
end
Arena.edge = edge

-- bare ground: a bowl in the middle, a bank up to the walls
local function bare(x: number, z: number): number
	local r = sqrt(x * x + z * z)
	local y = 0
	if r < PIT then
		y -= DEEP / 2 * (1 + cos(pi * max(0, r - 5) / (PIT - 5)))
	end
	local b = edge(x, z) - (EDGE - 13)
	if b > 0 then
		y += b * b / 169 * 6
	end
	return y
end
Arena.floor = bare

-- the solids near each 6 m square
local GC, GN = 6, 48
local grid: { { Solid } } = {}
local NONE: { Solid } = {}
for i = 0, GN - 1 do
	for j = 0, GN - 1 do
		local cx, cz = (i - GN / 2 + 0.5) * GC, (j - GN / 2 + 0.5) * GC
		local list = {}
		for _, s in solids do
			if sqrt((s.x - cx) ^ 2 + (s.z - cz) ^ 2) < s.r + GC * 0.71 then
				table.insert(list, s)
			end
		end
		grid[i * GN + j + 1] = list
	end
end
local function here(x: number, z: number): { Solid }
	local i, j = floor_(x / GC) + GN / 2, floor_(z / GC) + GN / 2
	if i < 0 or j < 0 or i >= GN or j >= GN then
		return NONE
	end
	return grid[i * GN + j + 1]
end

-- the ground under a point: the highest surface that is not above y
local function ground(x: number, z: number, y: number): number
	local h = bare(x, z)
	for _, s in here(x, z) do
		if s.a > y and s.b > y then
			continue
		end
		local dx, dz = x - s.x, z - s.z
		local lx, lz = dx * s.c - dz * s.s, dx * s.s + dz * s.c
		if abs(lx) > s.hx or abs(lz) > s.hz then
			continue
		end
		local t = s.a + (s.b - s.a) * (lz + s.hz) / (2 * s.hz)
		if t <= y and t > h then
			h = t
		end
	end
	return h
end
Arena.ground = ground

-- which way the ground faces
function Arena.normal(x: number, z: number, y: number): (number, number, number)
	local e, Y = 0.35, y + 0.3
	local g = ground(x, z, Y)
	local function d(a: number, b: number): number
		local p, q = a - g, g - b
		if abs(p) > 0.5 and abs(q) > 0.5 then
			return 0
		end
		return if abs(p) > 0.5 then 2 * q elseif abs(q) > 0.5 then 2 * p else p + q
	end
	local a = d(ground(x + e, z, Y), ground(x - e, z, Y))
	local b = d(ground(x, z + e, Y), ground(x, z - e, Y))
	local l = 1 / sqrt(a * a + 4 * e * e + b * b)
	return -a * l, 2 * e * l, -b * l
end

-- Push a circle standing at height y out of every wall. Calls hit(nx, nz, depth) for each
function Arena.push(x: number, y: number, z: number, r: number, step: number, tall: number, hit: (number, number, number) -> ())
	if edge(x, z) + r - EDGE > 0 then
		for _, a in walls do
			local d = x * a[1] + z * a[2] + r - a[3]
			if d > 0 then
				hit(-a[1], -a[2], d)
			end
		end
	end
	for _, s in solids do
		local dx, dz = x - s.x, z - s.z
		if abs(dx) > s.r + r or abs(dz) > s.r + r then
			continue
		end
		local lx, lz = dx * s.c - dz * s.s, dx * s.s + dz * s.c
		local qx, qz = clamp(lx, -s.hx, s.hx), clamp(lz, -s.hz, s.hz)
		local t = s.a + (s.b - s.a) * (qz + s.hz) / (2 * s.hz)
		local under = if s.thick then t - s.thick else s.y0
		if t <= y + step or under >= y + tall then
			continue
		end
		local nx, nz, d
		if abs(lx) > s.hx or abs(lz) > s.hz then
			nx, nz = lx - qx, lz - qz
			local l = sqrt(nx * nx + nz * nz)
			if l >= r then
				continue
			end
			nx /= l
			nz /= l
			d = r - l
		else
			local ax, az = s.hx - abs(lx), s.hz - abs(lz)
			if ax < az then
				nx, nz, d = if lx < 0 then -1 else 1, 0, ax + r
			else
				nx, nz, d = 0, if lz < 0 then -1 else 1, az + r
			end
		end
		hit(nx * s.c + nz * s.s, -nx * s.s + nz * s.c, d)
	end
	for _, o in rounds do
		if y > o.y1 or y + tall < o.y0 then
			continue
		end
		local dx, dz = x - o.x, z - o.z
		local l = sqrt(dx * dx + dz * dz)
		if l < 1e-6 then
			l = 1
		end
		if l < o.r + r then
			hit(dx / l, dz / l, o.r + r - l)
		end
	end
end

-- How far along a line (0 to 1) it first meets something solid; 2 if it never does
local function ray(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
	local best = 2
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local len = sqrt(dx * dx + dy * dy + dz * dz)
	local flat = dx * dx + dz * dz + 1e-9
	for _, s in solids do
		local px, pz = ax - s.x, az - s.z
		local t = clamp(-(px * dx + pz * dz) / flat, 0, 1)
		local cx, cz = px + dx * t, pz + dz * t
		if cx * cx + cz * cz > s.r * s.r then
			continue
		end
		local ox, oz = px * s.c - pz * s.s, px * s.s + pz * s.c
		local ux, uz = dx * s.c - dz * s.s, dx * s.s + dz * s.c
		local m = (s.b - s.a) / (2 * s.hz)
		local lo, hi = 0, 1
		-- inside means f + g*t <= 0 for all six faces
		local function cut(f: number, g: number)
			if abs(g) < 1e-9 then
				if f > 0 then
					hi = -1
				end
			else
				local q = -f / g
				if g > 0 then
					if q < hi then
						hi = q
					end
				elseif q > lo then
					lo = q
				end
			end
		end
		cut(ox - s.hx, ux)
		cut(-ox - s.hx, -ux)
		cut(oz - s.hz, uz)
		cut(-oz - s.hz, -uz)
		cut(ay - s.a - m * (oz + s.hz), dy - m * uz)
		if s.thick then
			cut(s.a - s.thick + m * (oz + s.hz) - ay, m * uz - dy)
		else
			cut(s.y0 - ay, -dy)
		end
		if lo <= hi and lo < best then
			best = lo
		end
	end
	for _, o in rounds do
		local px, pz = ax - o.x, az - o.z
		local A, B, C = dx * dx + dz * dz, px * dx + pz * dz, px * px + pz * pz - o.r * o.r
		local D = B * B - A * C
		if D < 0 or A < 1e-9 then
			continue
		end
		local t = (-B - sqrt(D)) / A
		local y = ay + dy * t
		if t >= 0 and t < best and y < o.y1 and y > o.y0 then
			best = t
		end
	end
	local n = math.ceil(len / 3)
	for i = 1, n do
		local t = i / n
		if t >= best then
			break
		end
		local x, z = ax + dx * t, az + dz * t
		if ay + dy * t < bare(x, z) - 0.05 or edge(x, z) > EDGE then
			best = t
			break
		end
	end
	return best
end
Arena.ray = ray
function Arena.clear(a: vector, b: vector, h: number): boolean
	return ray(a.x, a.y + h, a.z, b.x, b.y + h, b.z) >= 1
end

-- ---- what a car near (x, z) could run into
local function obstacle(o: any): Obstacle
	return { box = o.box or false, x = o.x, z = o.z, yaw = o.yaw or 0, hx = o.hx or 0, hz = o.hz or 0, r = o.r or 0, y0 = o.y0, y1 = o.y1, rail = o.rail or false, brk = o.brk, loss = o.loss or 0, kind = o.kind or "wall", barrel = o.barrel, s = o.s, ax = o.ax or 0, az = o.az or 0, ad = o.ad or 0 }
end
local wallObs: { Obstacle }, boxObs: { Obstacle }, roundObs: { Obstacle }, barrelObs: { Obstacle } = {}, {}, {}, {}
for i, a in walls do
	local p, q = corners[(i + 6) % 8 + 1], corners[i]
	local x, z = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2
	wallObs[i] = obstacle({ box = true, rail = true, x = x + a[1] * 3, z = z + a[2] * 3, yaw = math.atan2(-a[2], a[1]), hx = 3, hz = sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) / 2 + 2, y0 = -20, y1 = 90, ax = a[1], az = a[2], ad = a[3] })
end
for i, s in solids do
	boxObs[i] = obstacle({ box = true, x = s.x, z = s.z, yaw = s.yaw, hx = s.hx, hz = s.hz, y0 = 0, y1 = 0, s = s, rail = s.k == "rail" })
end
for i, o in rounds do
	roundObs[i] = obstacle({ x = o.x, z = o.z, r = o.r, y0 = o.y0, y1 = o.y1, kind = "pole" })
end
for i, b in barrels do
	barrelObs[i] = obstacle({ x = b.x, z = b.z, r = b.r, y0 = b.y, y1 = b.y + 1.3, brk = 3, loss = 0.25, kind = "barrel", barrel = b })
end
function Arena.obstaclesNear(x: number, z: number, r: number, out: { Obstacle })
	table.clear(out)
	for _, o in wallObs do
		if x * o.ax + z * o.az > o.ad - r then
			table.insert(out, o)
		end
	end
	for _, o in boxObs do
		local s = o.s :: Solid
		local dx, dz, m = x - s.x, z - s.z, s.r + r
		if dx * dx + dz * dz > m * m then
			continue
		end
		local lx, lz = dx * s.c - dz * s.s, dx * s.s + dz * s.c
		if abs(lx) > s.hx + r or abs(lz) > s.hz + r then
			continue
		end
		-- a ramp is only a wall where it stands taller than the car beside it
		local qx, qz = clamp(lx, -s.hx, s.hx), clamp(lz, -s.hz, s.hz)
		local t = s.a + (s.b - s.a) * (qz + s.hz) / (2 * s.hz)
		o.y1 = t - 0.22
		-- where a ramp or another deck meets this edge, it is not a wall for a car that is nearly up
		local ex, ez = lx - qx, lz - qz
		local el = sqrt(ex * ex + ez * ez)
		if el > 0.01 then
			local px, pz = qx + ex / el * 0.5, qz + ez / el * 0.5
			local g = ground(s.x + px * s.c + pz * s.s, s.z - px * s.s + pz * s.c, t + 0.4)
			if g > t - 0.55 then
				o.y1 = t - 1.9
			end
		end
		o.y0 = if s.thick then t - s.thick else s.y0
		table.insert(out, o)
	end
	for _, o in roundObs do
		if abs(x - o.x) < o.r + r and abs(z - o.z) < o.r + r then
			table.insert(out, o)
		end
	end
	for _, o in barrelObs do
		if (o.barrel :: Barrel).gone <= 0 and abs(x - o.x) < r and abs(z - o.z) < r then
			table.insert(out, o)
		end
	end
end

-- ---- finding a way around at ground level, for the bots
local C, N = 3.5, 80
local function cell(v: number): number
	return clamp(floor_(v / C + N / 2), 0, N - 1)
end
local function mid(i: number): number
	return (i - N / 2 + 0.5) * C
end
local cost: { number } = table.create(N * N, 1)
do
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local x, z, k = mid(i), mid(j), i * N + j + 1
			if edge(x, z) > EDGE - 3 then
				cost[k] = HUGE
				continue
			end
			local c, y = 1, bare(x, z)
			Arena.push(x, y, z, 1.7, 0.5, 2.2, function()
				c = HUGE
			end)
			if c < 9 and ground(x, z, y + 1.2) > y + 0.35 then
				c = HUGE
			end
			local r = sqrt(x * x + z * z)
			if r < SLAG + 3 then
				c = HUGE
			elseif r < PIT then
				c += 1
			end
			cost[k] = c
		end
	end
	local o = table.clone(cost)
	for i = 1, N - 2 do
		for j = 1, N - 2 do
			local k = i * N + j + 1
			if o[k] < 9 and (o[k - 1] > 1e6 or o[k + 1] > 1e6 or o[k - N] > 1e6 or o[k + N] > 1e6) then
				cost[k] += 2.5
			end
		end
	end
end
local function near(x: number, z: number): number
	local i, j = cell(x), cell(z)
	if cost[i * N + j + 1] < 1e6 then
		return i * N + j
	end
	for r = 1, 8 do
		for a = -r, r do
			for b = -r, r do
				local p, q = i + a, j + b
				if p >= 0 and q >= 0 and p < N and q < N and cost[p * N + q + 1] < 1e6 then
					return p * N + q
				end
			end
		end
	end
	return i * N + j
end
function Arena.route(ax: number, az: number, bx: number, bz: number): { { number } }
	local S, T = near(ax, az), near(bx, bz)
	local ti, tj = floor_(T / N), T % N
	local gs, from = table.create(N * N, HUGE), table.create(N * N, -1)
	gs[S + 1] = 0
	local heap: { { number } } = { { 0, S } }
	while #heap > 0 do
		local top = heap[1]
		local last = table.remove(heap) :: { number }
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local c = 2 * i
				if c > #heap then
					break
				end
				if c < #heap and heap[c + 1][1] < heap[c][1] then
					c += 1
				end
				if heap[i][1] <= heap[c][1] then
					break
				end
				heap[i], heap[c] = heap[c], heap[i]
				i = c
			end
		end
		local k = top[2]
		if k == T then
			break
		end
		local i, j = floor_(k / N), k % N
		for a = -1, 1 do
			for b = -1, 1 do
				if a == 0 and b == 0 then
					continue
				end
				local p, q = i + a, j + b
				if p < 0 or q < 0 or p >= N or q >= N then
					continue
				end
				local m = p * N + q
				if cost[m + 1] > 1e6 or (a ~= 0 and b ~= 0 and (cost[p * N + j + 1] > 1e6 or cost[i * N + q + 1] > 1e6)) then
					continue
				end
				local g = gs[k + 1] + cost[m + 1] * (if a ~= 0 and b ~= 0 then 1.414 else 1)
				if g < gs[m + 1] then
					gs[m + 1] = g
					from[m + 1] = k
					table.insert(heap, { g + sqrt((p - ti) ^ 2 + (q - tj) ^ 2), m })
					local h = #heap
					while h > 1 do
						local u = h // 2
						if heap[u][1] <= heap[h][1] then
							break
						end
						heap[u], heap[h] = heap[h], heap[u]
						h = u
					end
				end
			end
		end
	end
	local rev, k = {}, T
	while k >= 0 and #rev < 400 do
		table.insert(rev, { mid(floor_(k / N)), mid(k % N) })
		k = from[k + 1]
	end
	local out = table.create(#rev)
	for i = #rev, 1, -1 do
		table.insert(out, rev[i])
	end
	return out
end

return Arena
