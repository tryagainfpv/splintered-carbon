--!native
--!optimize 2
-- What is solid in the arena, how high the ground is, and what stops a bullet. Line for line the same rules as arena.js. Metres.
-- Nothing here touches Roblox, so it can be tested on its own.
local Maps = require(script.Parent.Maps) :: any

local EDGE = 118
local abs, sqrt, floor_, cos, sin, max, min, pi = math.abs, math.sqrt, math.floor, math.cos, math.sin, math.max, math.min, math.pi
local clamp, atan2 = math.clamp, math.atan2
local HUGE, TAU, E = 1e9, math.pi * 2, math.pi / 2

export type Solid = { k: string, x: number, z: number, hx: number, hz: number, y0: number, a: number, b: number, yaw: number, thick: number?, c: number, s: number, r: number }
export type Barrel = { i: number, x: number, z: number, y: number, r: number, gone: number, hp: number }
export type Obstacle = { box: boolean, x: number, z: number, yaw: number, hx: number, hz: number, r: number, y0: number, y1: number, rail: boolean, brk: number?, loss: number, kind: string, barrel: Barrel?, s: Solid?, ax: number, az: number, ad: number }

local Arena: any = { EDGE = EDGE, KEYS = Maps.order, Maps = Maps, WATER = -0.42, DISH = 42, RANGE = { x = 420, w = 42, z = 90 }, map = "", ver = 0 }
local walls: { { number } }, corners: { { number } } = {}, {}
local rounds: { { x: number, z: number, r: number, y0: number, y1: number } } = {}
local solids: { Solid } = {}
local barrels: { Barrel } = {}
local spirals: { any } = {}
local PIT, SLAG = 0, 0
local M: any = nil
local yard = false

local function sstep(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function edge(x: number, z: number): number
	if yard then
		return EDGE + max(abs(x - 420) - 42, abs(z) - 90)
	end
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

-- ---- bare ground, before anything is built on it, with a bank up to the walls
local function bank(b: number): number
	return if b > 0 then b * b / 169 * 6 else 0
end
local function mound(x: number, z: number, cx: number, cz: number, r: number, h: number): number
	local d = sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
	return if d < r then h / 2 * (1 + cos(pi * d / r)) else 0
end
local FLOOR: { [string]: (number, number, number) -> number } = {
	range = function()
		return 0
	end,
	kiln = function(x, z, out)
		local r = sqrt(x * x + z * z)
		return bank(out) - (if r < 34 then 3.5 * (1 + cos(pi * max(0, r - 5) / 29)) else 0)
	end,
	breaker = function(x, z, out)
		local shore = sin(x * 0.047) * 2.6 + sin(x * 0.113 + 1) * 1.3
		return -0.95 * sstep(-53, -67, z + shore) + mound(x, z, -94, -34, 20, 2.6) + mound(x, z, 92, 44, 20, 2.6) + mound(x, z, -66, 56, 17, 1.9) + bank(out) * (if z < -60 then 0.35 else 1)
	end,
	deadstick = function(x, z, out)
		return mound(x, z, -108, 66, 22, 4.2) + mound(x, z, 114, -84, 20, 3) + mound(x, z, -76, -94, 15, 1.8) + bank(out)
	end,
	whiteout = function(x, z, out)
		local r, y = sqrt(x * x + z * z), 0
		if r < 47 then
			local p = 9.5 * (r * r / 1764 - 1)
			y = if r < 38 then p else p * (1 - sstep(38, 43, r)) + 0.9 * sstep(38, 42.5, r) * (1 - sstep(42.5, 47, r))
		end
		return y + mound(x, z, -74, 64, 36, 9) + mound(x, z, 84, -72, 28, 5.5) + mound(x, z, 30, 96, 18, 2.6) + bank(out)
	end,
	tangle = function(x, z, out)
		local u, v = abs(abs(z) - 88), abs(x)
		return -5.2 * (1 - sstep(0, 1, (u - 5) / 13)) * (1 - sstep(0, 1, (v - 58) / 30)) + bank(out)
	end,
	foundry = function(x, z, out)
		return bank(out) * 0.12 + mound(x, z, -101, 84, 9, 1.5)
	end,
}
local under_ = FLOOR.kiln
local function bare(x: number, z: number): number
	return under_(x, z, edge(x, z) - (EDGE - 13))
end
Arena.floor = bare

-- a spiral ramp round a tower
local function onCoil(o: any, x: number, z: number, f: (number) -> ())
	local dx, dz = x - o.x, z - o.z
	local r = sqrt(dx * dx + dz * dz)
	if r < o.r0 or r > o.r1 then
		return
	end
	local q = (atan2(dz, dx) - o.a0) % TAU
	while q <= o["end"] do
		f(min(q, o.climb) * o.k)
		q += TAU
	end
end

-- the solids near each 6 m square
local GC, GN = 6, 48
local grid: { { Solid } } = {}
local NONE: { Solid } = {}
local function here(x: number, z: number): { Solid }
	if yard then
		return solids
	end
	local i, j = floor_(x / GC) + GN / 2, floor_(z / GC) + GN / 2
	if i < 0 or j < 0 or i >= GN or j >= GN then
		return NONE
	end
	local k = i * GN + j + 1
	local list = grid[k]
	if not list then
		list = {}
		local cx, cz = (i - GN / 2 + 0.5) * GC, (j - GN / 2 + 0.5) * GC
		for _, s in solids do
			if sqrt((s.x - cx) ^ 2 + (s.z - cz) ^ 2) < s.r + GC * 0.71 then
				table.insert(list, s)
			end
		end
		grid[k] = list
	end
	return list
end

-- the ground under a point: the highest surface that is not above y
local function ground(x: number, z: number, y_: number?): number
	local y = y_ or 99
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
	for _, o in spirals do
		onCoil(o, x, z, function(t)
			if t <= y and t > h then
				h = t
			end
		end)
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
	for _, o in spirals do
		local t0 = clamp(-((ax - o.x) * dx + (az - o.z) * dz) / flat, 0, 1)
		if sqrt((ax + dx * t0 - o.x) ^ 2 + (az + dz * t0 - o.z) ^ 2) > o.r1 or min(ay, by) > o.top + 0.1 then
			continue
		end
		local n, p = math.ceil(len / 0.8), ay
		for i = 1, n do
			local t = i / n
			if t >= best then
				break
			end
			local y, hit = ay + dy * t, false
			onCoil(o, ax + dx * t, az + dz * t, function(h)
				local lo = h - o.th
				if (p >= h and y < h) or (p <= lo and y > lo) or (y > lo and y < h) then
					hit = true
				end
			end)
			if hit then
				best = t
				break
			end
			p = y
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
local function learn()
	wallObs, boxObs, roundObs, barrelObs = {}, {}, {}, {}
	for i, a in walls do
		local p, q = corners[(i + 6) % 8 + 1], corners[i]
		local x, z = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2
		wallObs[i] = obstacle({ box = true, rail = true, x = x + a[1] * 3, z = z + a[2] * 3, yaw = atan2(-a[2], a[1]), hx = 3, hz = sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) / 2 + 2, y0 = -20, y1 = 90, ax = a[1], az = a[2], ad = a[3] })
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
local function survey()
	cost = table.create(N * N, 1)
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
			if PIT > 0 then
				local r = sqrt(x * x + z * z)
				if r < PIT + 3 then
					c = HUGE
				elseif r < 34 then
					c += 1
				end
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
function Arena.open(x: number, z: number): boolean
	return cost[cell(x) * N + cell(z) + 1] < 1e6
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


-- ---- the roads above. An arena may bring a web: places { x, z, y }, and which of them join (a third number: one way only).
-- way() is route() for someone who may be up there, or wants to be
local function lofty(x: number, z: number, y: number): boolean
	return M.web ~= nil and y > bare(x, z) + 2.2
end
Arena.lofty = lofty
function Arena.webbed(): boolean
	return M.web ~= nil
end
local links: { [any]: any } = {}
local function linked(): any
	local L = links[M]
	if L then
		return L
	end
	local W, J = M.web.N, M.web.J
	L = {}
	for i = 1, #W do
		L[i] = {}
	end
	local function d(a: number, b: number): number
		return sqrt((W[a][1] - W[b][1]) ^ 2 + (W[a][2] - W[b][2]) ^ 2 + ((W[a][3] - W[b][3]) * 1.5) ^ 2)
	end
	for _, q in J do
		local a, b = q[1] + 1, q[2] + 1
		table.insert(L[a], { b, d(a, b) })
		if not q[3] then
			table.insert(L[b], { a, d(a, b) })
		end
	end
	for a = 1, #W do
		for b = 1, #W do
			if a ~= b and W[a][3] == 0 and W[b][3] == 0 then
				table.insert(L[a], { b, d(a, b) * 1.25 + 6 })
			end
		end
	end
	links[M] = L
	return L
end
-- the stretches of road someone at p could be on: which ends they lead to, and how far those are
local function onto(x: number, z: number, y: number, leave: boolean): { { number } }
	local W, best, out = M.web.N, HUGE, {}
	for _, q in M.web.J do
		local a, b, one = q[1] + 1, q[2] + 1, q[3] ~= nil
		local A, B = W[a], W[b]
		local dx, dz = B[1] - A[1], B[2] - A[2]
		local t = clamp(((x - A[1]) * dx + (z - A[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local D = sqrt((x - A[1] - dx * t) ^ 2 + (z - A[2] - dz * t) ^ 2) + abs(y - (A[3] + (B[3] - A[3]) * t)) * 4 + (if one then 30 else 0)
		if D < best then
			best = D
			local function e(k: number): { number }
				return { k, sqrt((W[k][1] - x) ^ 2 + (W[k][2] - z) ^ 2) }
			end
			out = if one and not leave then { e(a) } else { e(a), e(b) }
		end
	end
	return out
end
function Arena.way(ax: number, az: number, ay: number, bx: number, bz: number, by: number): { { number } }
	local U, W_ = lofty(ax, az, ay), lofty(bx, bz, by)
	if not U and not W_ then
		return Arena.route(ax, az, bx, bz)
	end
	local W, L = M.web.N, linked()
	local function feet(x: number, z: number): { { number } }
		local o = {}
		for i, n in W do
			if n[3] == 0 then
				table.insert(o, { i, sqrt((n[1] - x) ^ 2 + (n[2] - z) ^ 2) * 1.25 })
			end
		end
		return o
	end
	local S, T = if U then onto(ax, az, ay, true) else feet(ax, az), {}
	for _, q in if W_ then onto(bx, bz, by, false) else feet(bx, bz) do
		T[q[1]] = q[2]
	end
	local g, fr, done = table.create(#W, HUGE), {}, {}
	for _, q in S do
		g[q[1]] = q[2]
	end
	local fin, eb = 0, HUGE
	while true do
		local k = 0
		for i = 1, #W do
			if not done[i] and g[i] < HUGE and (k == 0 or g[i] < g[k]) then
				k = i
			end
		end
		if k == 0 or g[k] >= eb then
			break
		end
		done[k] = true
		if T[k] and g[k] + T[k] < eb then
			eb, fin = g[k] + T[k], k
		end
		for _, q in L[k] do
			if g[k] + q[2] < g[q[1]] then
				g[q[1]] = g[k] + q[2]
				fr[q[1]] = k
			end
		end
	end
	if fin == 0 then
		return Arena.route(ax, az, bx, bz)
	end
	local I, k = {}, fin
	while k do
		table.insert(I, 1, k)
		k = fr[k]
	end
	-- on the same stretch already: straight there
	if U and W_ and #I == 1 and sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) < g[I[1]] + T[I[1]] then
		return { { ax, az, ay }, { bx, bz, by } }
	end
	local out, p, low = { { ax, az, ay } }, { ax, az, ay }, not U
	for _, q in I do
		local n = W[q]
		if low and n[3] == 0 then
			for i, c in Arena.route(p[1], p[2], n[1], n[2]) do
				if i > 1 then
					table.insert(out, { c[1], c[2], 0 })
				end
			end
		end
		table.insert(out, n)
		p, low = n, n[3] == 0
	end
	if not W_ then
		for i, c in Arena.route(p[1], p[2], bx, bz) do
			if i > 1 then
				table.insert(out, { c[1], c[2], 0 })
			end
		end
	end
	table.insert(out, { bx, bz, by })
	return out
end

-- keeps a flying thing inside whichever yard it is in
function Arena.inside(p: vector, m: number): vector
	if yard then
		return vector.create(clamp(p.x, 378 + m, 462 - m), p.y, clamp(p.z, -90 + m, 90 - m))
	end
	local e = edge(p.x, p.z)
	if e > EDGE - m then
		local k = (EDGE - m) / e
		return vector.create(p.x * k, p.y, p.z * k)
	end
	return p
end

-- ---- pickups. There are always this many in play. What each one is, and which of the arena's spots it lies on, is drawn at random
Arena.pads = {}
for i = 1, 26 do
	Arena.pads[i] = { i = i, k = "seek", s = 0, x = 0, y = -50, z = 0, back = 1, nk = "", ns = 0, ch = -9 }
end
function Arena.lay(p: any, k: string, s: number)
	local q = Arena.spots[s]
	if q then
		p.k, p.s, p.x, p.z, p.y, p.back, p.nk, p.ns = k, s, q[1], q[2], q[3], 0, "", 0
	end
end

-- ---- changing arenas. Each is worked out once and kept
local kept: { [string]: any } = {}
function Arena.setMap(key: string)
	if key == Arena.map or not Maps[key] then
		return
	end
	M = Maps[key]
	yard = key == "range"
	under_ = FLOOR[key]
	walls, corners = M.walls or {}, M.corners or {}
	SLAG, PIT = M.pit or 0, M.pit or 0
	local K = kept[key]
	if not K then
		K = { solids = {}, barrels = {}, spirals = M.spirals or {}, rounds = M.rounds, grid = {} }
		for i, q in M.solids do
			K.solids[i] = { k = q.k, x = q.x, z = q.z, hx = q.hx, hz = q.hz, y0 = q.y0, a = q.a, b = q.b, yaw = q.yaw, thick = q.thick, c = cos(q.yaw), s = sin(q.yaw), r = sqrt(q.hx * q.hx + q.hz * q.hz) }
		end
		for i, b in M.barrels or {} do
			K.barrels[i] = { i = i, x = b[1], z = b[2], y = b[3], r = 0.62, gone = 0, hp = 5 }
		end
		kept[key] = K
		solids, rounds, spirals, grid = K.solids, K.rounds, K.spirals, K.grid
		if not yard then
			survey()
			K.cost = cost
		end
	end
	solids, rounds, spirals, barrels, grid, cost = K.solids, K.rounds, K.spirals, K.barrels, K.grid, K.cost or cost
	for _, b in barrels do
		b.gone, b.hp = 0, 5
	end
	Arena.map, Arena.ver, Arena.SLAG, Arena.pit = key, Arena.ver + 1, SLAG, M.pit or 0
	Arena.barrels, Arena.solids, Arena.walls, Arena.corners, Arena.spots, Arena.spawns, Arena.stunts, Arena.rounds, Arena.spirals = barrels, solids, walls, corners, M.spots or {}, M.spawns or {}, M.stunts or {}, rounds, spirals
	learn()
	for _, p in Arena.pads do
		p.s, p.y, p.back, p.ns, p.nk = 0, -50, 1, 0, ""
	end
end
Arena.setMap("kiln")

return Arena
