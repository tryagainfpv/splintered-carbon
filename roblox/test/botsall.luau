--!native
--!optimize 2
local MOD={}
local Vector3={new=function(x,y,z) return vector.create(x or 0,y or 0,z or 0) end}
local Color3={fromRGB=function() return {} end,new=function() return {} end}
local NOW=100
local realclock=os.clock
local os={clock=function() return NOW end}
local function req(n) if type(MOD[n])=="function" then MOD[n]=MOD[n]({Parent=setmetatable({},{__index=function(_,k) return k end})}) end return MOD[n] end
local require=req

MOD.Arena=function(script)
--!native
--!optimize 2
-- What is solid in the arena, how high the ground is, and what stops a bullet. Line for line the same rules as arena.js. Metres.
-- Nothing here touches Roblox, so it can be tested on its own.
local Maps = require(script.Parent.Maps) :: any

local EDGE = 118
local abs, sqrt, floor_, cos, sin, max, min, pi = math.abs, math.sqrt, math.floor, math.cos, math.sin, math.max, math.min, math.pi
local clamp, atan2 = math.clamp, math.atan2
local HUGE, TAU, E = 1e9, math.pi * 2, math.pi / 2

type Solid = { k: string, x: number, z: number, hx: number, hz: number, y0: number, a: number, b: number, yaw: number, thick: number?, c: number, s: number, r: number }
type Barrel = { i: number, x: number, z: number, y: number, r: number, gone: number, hp: number }
type Obstacle = { box: boolean, x: number, z: number, yaw: number, hx: number, hz: number, r: number, y0: number, y1: number, rail: boolean, brk: number?, loss: number, kind: string, barrel: Barrel?, s: Solid?, ax: number, az: number, ad: number }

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

end

MOD.Maps=function(script)
-- The arenas: everything solid in them, and where things start. Made from maps.js. Metres
return {order={"kiln","breaker","deadstick","whiteout","tangle","foundry"},kiln={name="The Kiln",line="A dead carbon-fibre plant around a pit of molten resin",city=false,pit=8.5,solids={{k="deck",x=0,z=0,hx=10,hz=10,y0=3,a=3.6,b=3.6,yaw=0},{k="deck",x=22.9,z=0,hx=6.5,hz=13,y0=0,a=0,b=3.6,yaw=-1.5708,thick=0.6},{k="deck",x=-22.9,z=0,hx=6.5,hz=13,y0=0,a=0,b=3.6,yaw=1.5708,thick=0.6},{k="kick",x=14,z=40.6,hx=6,hz=6,y0=0,a=0,b=3,yaw=3.14159},{k="kick",x=-14,z=-40.6,hx=6,hz=6,y0=0,a=0,b=3,yaw=0},{k="wall",x=-27,z=53,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=-9,z=53,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=9,z=53,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=27,z=53,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=-18,z=53,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=0,z=53,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=18,z=53,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=-27,z=79,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=-9,z=79,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=9,z=79,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=27,z=79,hx=1,hz=0.6,y0=0,a=8.6,b=8.6,yaw=0},{k="wall",x=-18,z=79,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=0,z=79,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=18,z=79,hx=8,hz=0.6,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=-27.4,z=66,hx=0.6,hz=12.4,y0=6,a=8.6,b=8.6,yaw=0},{k="wall",x=27.4,z=66,hx=0.6,hz=12.4,y0=6,a=8.6,b=8.6,yaw=0},{k="roof",x=0,z=66,hx=28,hz=13.6,y0=8.6,a=9.2,b=9.2,yaw=0},{k="press",x=0,z=66,hx=2.2,hz=2.2,y0=0,a=8.6,b=8.6,yaw=0},{k="deck",x=-46,z=66,hx=6.5,hz=18,y0=0,a=0,b=9.2,yaw=1.5708,thick=0.7},{k="kick",x=25,z=66,hx=5,hz=3,y0=9.2,a=9.2,b=10.2,yaw=1.5708},{k="deck",x=62,z=63,hx=17,hz=9,y0=6,a=6.6,b=6.6,yaw=0},{k="deck",x=72,z=10,hx=7,hz=45,y0=6,a=6.6,b=6.6,yaw=0},{k="deck",x=72,z=-54,hx=7,hz=19,y0=0,a=0,b=6.6,yaw=0,thick=0.7},{k="steel",x=66.2,z=32,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=77.8,z=32,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=66.2,z=4,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=77.8,z=4,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=66.2,z=-24,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=77.8,z=-24,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=48,z=56,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=70,z=56,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=48,z=70,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="steel",x=70,z=70,hx=0.7,hz=0.7,y0=0,a=6,b=6,yaw=0},{k="rail",x=78.6,z=10,hx=0.4,hz=45,y0=6.6,a=7.6,b=7.6,yaw=0},{k="deck",x=52,z=-8,hx=5.5,hz=13,y0=0,a=0,b=6.6,yaw=1.5708,thick=0.7},{k="box0",x=-48,z=-68,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0},{k="box1",x=-45.4,z=-68,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0},{k="box3",x=-25,z=-76,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=1.5708},{k="box1",x=-4,z=-68,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0},{k="box2",x=18,z=-78,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=1.5708},{k="box1",x=20,z=-75.4,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.5708},{k="box3",x=40,z=-64,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0},{k="box2",x=0,z=-97,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=1.5708},{k="box0",x=48,z=-90,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=-0.5},{k="kick",x=-4,z=-56.2,hx=3.4,hz=5.6,y0=0,a=0,b=2.7,yaw=3.14159},{k="dock",x=-82,z=-6,hx=10,hz=19,y0=0,a=2.4,b=2.4,yaw=0},{k="kick",x=-82,z=-32,hx=10,hz=7,y0=0,a=0,b=2.4,yaw=0},{k="kick",x=-82,z=20,hx=10,hz=7,y0=0,a=0,b=2.4,yaw=3.14159},{k="crate",x=-89.6,z=-14,hx=2,hz=2,y0=2.4,a=4.6,b=4.6,yaw=0},{k="kick",x=-54,z=-24,hx=5,hz=6,y0=0,a=0,b=2.6,yaw=0.5},{k="kick",x=-52,z=26,hx=5,hz=6,y0=0,a=0,b=2.6,yaw=2.6},{k="block",x=-38,z=-44,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=-0.4},{k="block",x=46,z=34,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.7},{k="block",x=16,z=-52,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.5708},{k="block",x=-22,z=42,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.7708}},rounds={{k="silo",x=-90,z=43,r=5,y0=-1,y1=17},{k="silo",x=-90,z=53.4,r=5,y0=-1,y1=17},{k="silo",x=-90,z=63.8,r=5,y0=-0.766534,y1=17},{k="stack",x=-60,z=-2,r=1.7,y0=0,y1=9}},walls={{0.92388,0.382683,118},{0.382683,0.92388,118},{-0.382683,0.92388,118},{-0.92388,0.382683,118},{-0.92388,-0.382683,118},{-0.382683,-0.92388,118},{0.382683,-0.92388,118},{0.92388,-0.382683,118}},corners={{90.3133,90.3133},{0,127.722},{-90.3133,90.3133},{-127.722,0},{-90.3133,-90.3133},{-2.00972e-14,-127.722},{90.3133,-90.3133},{127.722,-4.01944e-14}},barrels={{-50.5,-74,0},{-51,-62,0},{-17,-77,0},{-33,-75,0},{27,-79,0},{10,-77,0},{42,-57,0},{42,-71,0},{43,-93,0},{-93,-20,0},{-93,8,0},{-83,43,0},{-84,66,0},{4,69,0},{-4,63,0},{49.5,36,0},{13.5,-54,0},{-58,-4.5,0}},spots={{0,0,3.6},{0,24,-1.86057},{-27,20,-0.00327567},{27,-20,-0.00327567},{0,-27,-0.959016},{46,-44,0},{-60,-52,0},{-35,-60,0},{8,-62,0},{-14,-88,0},{31,-68,0},{60,-76,0},{72,-20,6.6},{72,24,6.6},{64,63,6.6},{58,44,0},{14,58,0},{-16,74,0},{18,72,0},{-6,72,9.2},{14,62,9.2},{-62,48,0},{-82,-6,2.4},{-84,10,2.4},{-68,-10,0},{-68,34,0},{34,8,0},{26,47,0},{-10,-50,0},{94,-8,0},{92,24,0},{86,-62,0},{-90,-48,0},{-34,-30,0},{48,12,0},{-42,84,0},{92,-38,0},{0,-6,-6.97948},{-46,-6,0},{36,58,0},{-98,24,0},{30,92,0},{-10,96,0},{34,-32,0},{-30,-94,0},{74,-88,0.75778},{84,78,0.21401},{-74,82,0}},spawns={{x=91.1462,z=18.4762,yaw=-1.7708},{x=66.3549,z=44.6881,yaw=-2.1635},{x=53.043,z=80.0152,yaw=-2.55619},{x=16.4697,z=84.4082,yaw=-2.94889},{x=-18.4762,z=91.1462,yaw=2.94159},{x=-44.6881,z=66.3549,yaw=2.54889},{x=-80.0152,z=53.043,yaw=2.15619},{x=-83.2008,z=26.8397,yaw=1.88285},{x=-97.2206,z=-17.7308,yaw=1.3904},{x=-66.3549,z=-44.6881,yaw=0.978097},{x=-53.043,z=-80.0152,yaw=0.585398},{x=-16.4697,z=-84.4082,yaw=0.192699},{x=18.4762,z=-91.1462,yaw=-0.2},{x=46.2119,z=-66.6891,yaw=-0.605976},{x=79.0483,z=-51.6692,yaw=-0.991866},{x=84.4082,z=-16.4697,yaw=-1.3781}},stunts={{{-72,66},{-46,66},{-20,66},{20,66},{52,64},{72,50},{72,0},{72,-40},{72,-80}},{{-42,0},{-20,0},{0,0},{20,0},{42,0}},{{42,0},{20,0},{0,0},{-20,0},{-42,0}},{{14,56},{14,48},{14,30},{14,-30},{14,-48}},{{-82,-44},{-82,-30},{-82,10},{-82,32}},{{34,-8},{52,-8},{72,-8},{72,-40},{72,-80}}},spirals={}},breaker={name="Breaker Bay",line="A ship-breaking beach, and a freighter cut in half",city=false,pit=0,solids={{k="shipdeck",x=-43,z=0,hx=31,hz=13,y0=6.6,a=7.2,b=7.2,yaw=0},{k="hull",x=-72,z=-12.4,hx=2,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=-45,z=-12.4,hx=5,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=-16,z=-12.4,hx=4,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=-72,z=12.4,hx=2,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=-45,z=12.4,hx=5,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=-16,z=12.4,hx=4,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="bulkhead",x=-73.5,z=0,hx=0.5,hz=12,y0=0,a=6.6,b=6.6,yaw=0},{k="deck",x=-45,z=-30,hx=6.5,hz=17,y0=0,a=0,b=7.2,yaw=0,thick=0.7},{k="kick",x=-16.5,z=6.5,hx=5,hz=4.5,y0=7.2,a=7.2,b=9,yaw=1.5708},{k="shipdeck",x=43,z=0,hx=31,hz=13,y0=6.6,a=7.2,b=7.2,yaw=0},{k="hull",x=72,z=-12.4,hx=2,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=45,z=-12.4,hx=5,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=16,z=-12.4,hx=4,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=72,z=12.4,hx=2,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=45,z=12.4,hx=5,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="hull",x=16,z=12.4,hx=4,hz=0.6,y0=0,a=6.6,b=6.6,yaw=0},{k="bulkhead",x=73.5,z=0,hx=0.5,hz=12,y0=0,a=6.6,b=6.6,yaw=0},{k="deck",x=45,z=30,hx=6.5,hz=17,y0=0,a=7.2,b=0,yaw=0,thick=0.7},{k="kick",x=16.5,z=-6.5,hx=5,hz=4.5,y0=7.2,a=7.2,b=9,yaw=-1.5708},{k="bow",x=85.12,z=-3.83,hx=3,hz=12.589,y0=0,a=7.2,b=7.2,yaw=1.09128},{k="bow",x=85.12,z=3.83,hx=3,hz=12.589,y0=0,a=7.2,b=7.2,yaw=2.05032},{k="bow",x=75.6,z=0,hx=1.6,hz=12,y0=0,a=7.2,b=7.2,yaw=0},{k="bow",x=81,z=0,hx=5,hz=7,y0=0,a=7.2,b=7.2,yaw=0},{k="bow",x=-81,z=0,hx=7,hz=10.6,y0=0,a=7.2,b=7.2,yaw=0},{k="tower",x=-66,z=0,hx=6,hz=9.4,y0=7.2,a=17,b=17,yaw=0},{k="slip",x=0,z=74,hx=19,hz=9,y0=0,a=3.6,b=3.6,yaw=0},{k="deck",x=-31,z=74,hx=9,hz=12,y0=0,a=0,b=3.6,yaw=1.5708},{k="deck",x=31,z=74,hx=9,hz=12,y0=0,a=0,b=3.6,yaw=-1.5708},{k="deck",x=0,z=-78,hx=48,hz=6.5,y0=4.2,a=4.8,b=4.8,yaw=0},{k="deck",x=-62,z=-78,hx=6.5,hz=14,y0=-1,a=-1,b=4.8,yaw=1.5708,thick=0.7},{k="deck",x=62,z=-78,hx=6.5,hz=14,y0=-1,a=-1,b=4.8,yaw=-1.5708,thick=0.7},{k="kick",x=-105,z=14,hx=6,hz=7,y0=0,a=0,b=2.6,yaw=0},{k="kick",x=102,z=-24,hx=6,hz=7,y0=0,a=0,b=2.6,yaw=3.14159},{k="box1",x=-104,z=64,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0.5},{k="box0",x=86,z=-46,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0.3},{k="box2",x=88.5,z=-46.8,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0.3},{k="box3",x=-84,z=84,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.5708},{k="plates",x=14,z=-36,hx=2,hz=3,y0=0,a=1.5,b=1.5,yaw=0.3},{k="plates",x=-84,z=-58,hx=2,hz=3,y0=0,a=1.5,b=1.5,yaw=-0.5},{k="plates",x=70,z=78,hx=2,hz=3,y0=0,a=1.5,b=1.5,yaw=1.1}},rounds={{k="leg",x=-54,z=54,r=1.3,y0=-1,y1=24},{k="leg",x=-54,z=94,r=1.3,y0=-1,y1=24},{k="leg",x=54,z=54,r=1.3,y0=-1,y1=24},{k="leg",x=54,z=94,r=1.3,y0=-1,y1=24},{k="screw",x=0,z=44,r=2.6,y0=0,y1=5},{k="pile",x=-42,z=-83.4,r=0.55,y0=-2,y1=4.2},{k="pile",x=-42,z=-72.6,r=0.55,y0=-2,y1=4.2},{k="pile",x=-14,z=-83.4,r=0.55,y0=-2,y1=4.2},{k="pile",x=-14,z=-72.6,r=0.55,y0=-2,y1=4.2},{k="pile",x=14,z=-83.4,r=0.55,y0=-2,y1=4.2},{k="pile",x=14,z=-72.6,r=0.55,y0=-2,y1=4.2},{k="pile",x=42,z=-83.4,r=0.55,y0=-2,y1=4.2},{k="pile",x=42,z=-72.6,r=0.55,y0=-2,y1=4.2},{k="tank",x=102,z=72,r=5.5,y0=0,y1=11},{k="tank",x=102,z=83.4,r=5.5,y0=0,y1=11}},walls={{1,0,124},{0.707107,0.707107,142},{0,1,102},{-0.707107,0.707107,142},{-1,0,124},{-0.707107,-0.707107,142},{0,-1,100},{0.707107,-0.707107,142}},corners={{124,76.8183},{98.8183,102},{-98.8183,102},{-124,76.8183},{-124,-76.8183},{-100.818,-100},{100.818,-100},{124,-76.8183}},barrels={{17,-31,0},{17.5,-32.5,0},{-80,-55,-0.0417267},{74,80,0},{73,81.5,0},{-70,9,0},{-70,7,0},{70,-9,0},{90,-39,0},{-99,67,0},{-91,82,0},{93,70,0},{-45,8,0},{45,-8,0},{-52,91,0.142012},{52,57,0},{5,44,0},{-40,-60,-0.672698}},spots={{0,0,0},{0,14,0},{0,-15,0},{-32,0,0},{32,0,0},{-60,4,0},{60,-4,0},{-30,-7,7.2},{-30,7,7.2},{32,7,7.2},{58,0,7.2},{78,0,7.2},{-50,2,7.2},{0,74,3.6},{-14,74,3.6},{14,74,3.6},{0,58,0},{0,92,0.319527},{-34,44,0},{30,46,0},{-28,-30,0},{34,-32,0},{64,-34,0},{64,26,0},{-66,-26,0},{-68,30,0},{-94,-34,2.6},{92,44,2.6},{-66,56,1.9},{-112,-6,0.035503},{112,10,0.035503},{-108,34,0},{106,-46,0},{0,-60,-0.364562},{-34,-64,-0.949996},{34,-64,-0.735331},{0,-78,4.8},{-30,-78,4.8},{30,-78,4.8},{0,-91,-0.751183},{-80,-80,-0.95},{82,-78,-0.95},{76,60,0},{-40,90,0.035503},{40,90,0.035503},{-98,-66,-0.729992},{20,28,0},{-18,-44,0}},spawns={{x=97.0266,z=19.6683,yaw=-1.7708},{x=84.6025,z=56.9774,yaw=-2.1635},{x=51.9379,z=78.3483,yaw=-2.55619},{x=12.7745,z=60.3281,yaw=-2.93293},{x=-15.5387,z=88.4229,yaw=2.96764},{x=-41.8951,z=62.2077,yaw=2.54889},{x=-95.9526,z=65.972,yaw=2.17312},{x=-90.2972,z=17.6188,yaw=1.7635},{x=-97.0266,z=-19.6683,yaw=1.3708},{x=-91.4987,z=-58.58,yaw=1.00132},{x=-50.8329,z=-76.6813,yaw=0.585398},{x=-13.0226,z=-66.7414,yaw=0.192699},{x=18.9667,z=-73.8368,yaw=-0.251437},{x=40.7779,z=-60.5488,yaw=-0.592699},{x=100.019,z=-66.3038,yaw=-0.985398},{x=90.2972,z=-17.6188,yaw=-1.3781}},stunts={{{45,54},{45,44},{45,20},{40,-4},{28,-6.5},{14,-6.5},{-24,-6.5},{-44,-10},{-45,-28},{-45,-52}},{{-45,-54},{-45,-44},{-45,-20},{-40,4},{-28,6.5},{-14,6.5},{24,6.5},{44,10},{45,28},{45,52}},{{-52,74},{-30,74},{0,74},{30,74},{52,74}},{{-88,-78},{-62,-78},{0,-78},{62,-78},{88,-78}},{{-86,0},{-60,0},{-30,0},{30,0},{60,0}}},spirals={}},deadstick={name="Deadstick Field",line="A dead airbase. The aircraft were never told",city=false,pit=0,solids={{k="skirt",x=1.21481,z=-2.78178,hx=5.3,hz=1.5225,y0=-1,a=-0.5,b=-0.199305,yaw=1.4586},{k="skirt",x=3.58353,z=-2.24113,hx=5.3,hz=1.5225,y0=-1,a=-0.199305,b=0.101391,yaw=1.2342},{k="rail",x=8.80513,z=-6.01329,hx=0.25,hz=1.98474,y0=0,a=1.65139,b=1.95209,yaw=1.0098,thick=1.2,coil=1},{k="skirt",x=5.77255,z=-1.18696,hx=5.3,hz=1.5225,y0=-1,a=0.101391,b=0.402086,yaw=1.0098},{k="rail",x=11.7026,z=-3.70262,hx=0.25,hz=1.98474,y0=0,a=1.95209,b=2.25278,yaw=0.785398,thick=1.2,coil=1},{k="skirt",x=7.67211,z=0.327891,hx=5.3,hz=1.5225,y0=-1,a=0.402086,b=0.702781,yaw=0.785398},{k="rail",x=14.0133,z=-0.805131,hx=0.25,hz=1.98474,y0=0,a=2.25278,b=2.55348,yaw=0.560999,thick=1.2,coil=1},{k="skirt",x=9.18696,z=2.22745,hx=5.3,hz=1.5225,y0=-1,a=0.702781,b=1.00348,yaw=0.560999},{k="rail",x=15.6213,z=2.53388,hx=0.25,hz=1.98474,y0=0,a=2.55348,b=2.85417,yaw=0.336599,thick=1.2,coil=1},{k="skirt",x=10.2411,z=4.41647,hx=5.3,hz=1.5225,y0=-1,a=1.00348,b=1.30417,yaw=0.336599},{k="rail",x=16.4459,z=6.14699,hx=0.25,hz=1.98474,y0=0,a=2.85417,b=3.15487,yaw=0.1122,thick=1.2,coil=1},{k="skirt",x=10.7818,z=6.78519,hx=5.3,hz=1.5225,y0=-1,a=1.30417,b=1.60487,yaw=0.1122},{k="rail",x=16.4459,z=9.85301,hx=0.25,hz=1.98474,y0=0,a=3.15487,b=3.45556,yaw=-0.1122,thick=1.2,coil=1},{k="skirt",x=10.7818,z=9.21481,hx=5.3,hz=1.5225,y0=-1,a=1.60487,b=1.90556,yaw=-0.1122},{k="rail",x=15.6213,z=13.4661,hx=0.25,hz=1.98474,y0=0,a=3.45556,b=3.75626,yaw=-0.336599,thick=1.2,coil=1},{k="skirt",x=10.2411,z=11.5835,hx=5.3,hz=1.5225,y0=-1,a=1.90556,b=2.20626,yaw=-0.336599},{k="rail",x=14.0133,z=16.8051,hx=0.25,hz=1.98474,y0=0,a=3.75626,b=4.05695,yaw=-0.560999,thick=1.2,coil=1},{k="skirt",x=9.18696,z=13.7725,hx=5.3,hz=1.5225,y0=-1,a=2.20626,b=2.50695,yaw=-0.560999},{k="rail",x=11.7026,z=19.7026,hx=0.25,hz=1.98474,y0=0,a=4.05695,b=4.35765,yaw=-0.785398,thick=1.2,coil=1},{k="skirt",x=7.67211,z=15.6721,hx=5.3,hz=1.5225,y0=-1,a=2.50695,b=2.80765,yaw=-0.785398},{k="rail",x=8.80513,z=22.0133,hx=0.25,hz=1.98474,y0=0,a=4.35765,b=4.65834,yaw=-1.0098,thick=1.2,coil=1},{k="skirt",x=5.77255,z=17.187,hx=5.3,hz=1.5225,y0=-1,a=2.80765,b=3.10834,yaw=-1.0098},{k="rail",x=5.46612,z=23.6213,hx=0.25,hz=1.98474,y0=0,a=4.65834,b=4.95904,yaw=-1.2342,thick=1.2,coil=1},{k="skirt",x=3.58353,z=18.2411,hx=5.3,hz=1.5225,y0=-1,a=3.10834,b=3.40904,yaw=-1.2342},{k="rail",x=1.85301,z=24.4459,hx=0.25,hz=1.98474,y0=0,a=4.95904,b=5.25973,yaw=-1.4586,thick=1.2,coil=1},{k="skirt",x=1.21481,z=18.7818,hx=5.3,hz=1.5225,y0=-1,a=3.40904,b=3.70973,yaw=-1.4586},{k="rail",x=-1.85301,z=24.4459,hx=0.25,hz=1.98474,y0=0,a=5.25973,b=5.56043,yaw=-1.683,thick=1.2,coil=1},{k="skirt",x=-1.21481,z=18.7818,hx=5.3,hz=1.5225,y0=-1,a=3.70973,b=4.01043,yaw=-1.683},{k="rail",x=-5.46612,z=23.6213,hx=0.25,hz=1.98474,y0=0,a=5.56043,b=5.86112,yaw=-1.9074,thick=1.2,coil=1},{k="rail",x=-8.80513,z=22.0133,hx=0.25,hz=1.98474,y0=0,a=5.86112,b=6.16182,yaw=-2.1318,thick=1.2,coil=1},{k="rail",x=-11.7026,z=19.7026,hx=0.25,hz=1.98474,y0=0,a=6.16182,b=6.46252,yaw=-2.35619,thick=1.2,coil=1},{k="rail",x=-14.0133,z=16.8051,hx=0.25,hz=1.98474,y0=0,a=6.46252,b=6.76321,yaw=-2.58059,thick=1.2,coil=1},{k="rail",x=-15.6213,z=13.4661,hx=0.25,hz=1.98474,y0=0,a=6.76321,b=7.06391,yaw=-2.80499,thick=1.2,coil=1},{k="rail",x=-16.4459,z=9.85301,hx=0.25,hz=1.98474,y0=0,a=7.06391,b=7.3646,yaw=-3.02939,thick=1.2,coil=1},{k="rail",x=-16.4459,z=6.14699,hx=0.25,hz=1.98474,y0=0,a=7.3646,b=7.6653,yaw=-3.25379,thick=1.2,coil=1},{k="rail",x=-15.6213,z=2.53388,hx=0.25,hz=1.98474,y0=0,a=7.6653,b=7.96599,yaw=-3.47819,thick=1.2,coil=1},{k="rail",x=-14.0133,z=-0.805131,hx=0.25,hz=1.98474,y0=0,a=7.96599,b=8.26669,yaw=-3.70259,thick=1.2,coil=1},{k="rail",x=-11.7026,z=-3.70262,hx=0.25,hz=1.98474,y0=0,a=8.26669,b=8.56738,yaw=-3.92699,thick=1.2,coil=1},{k="rail",x=-8.80513,z=-6.01329,hx=0.25,hz=1.98474,y0=0,a=8.56738,b=8.86808,yaw=-4.15139,thick=1.2,coil=1},{k="rail",x=-5.46612,z=-7.62127,hx=0.25,hz=1.98474,y0=0,a=8.86808,b=9.16877,yaw=-4.37579,thick=1.2,coil=1},{k="rail",x=-1.85301,z=-8.44594,hx=0.25,hz=1.98474,y0=0,a=9.16877,b=9.46947,yaw=-4.60019,thick=1.2,coil=1},{k="rail",x=1.85301,z=-8.44594,hx=0.25,hz=1.98474,y0=0,a=9.46947,b=9.77016,yaw=-4.82459,thick=1.2,coil=1},{k="rail",x=5.46612,z=-7.62127,hx=0.25,hz=1.98474,y0=0,a=9.77016,b=10.0709,yaw=-5.04899,thick=1.2,coil=1},{k="rail",x=8.80513,z=-6.01329,hx=0.25,hz=1.98474,y0=0,a=10.0709,b=10.3716,yaw=-5.27339,thick=1.2,coil=1},{k="rail",x=11.7026,z=-3.70262,hx=0.25,hz=1.98474,y0=0,a=10.3716,b=10.6722,yaw=-5.49779,thick=1.2,coil=1},{k="rail",x=14.0133,z=-0.805131,hx=0.25,hz=1.98474,y0=0,a=10.6722,b=10.9729,yaw=-5.72219,thick=1.2,coil=1},{k="rail",x=15.6213,z=2.53388,hx=0.25,hz=1.98474,y0=0,a=10.9729,b=11.2736,yaw=-5.94659,thick=1.2,coil=1},{k="rail",x=16.4459,z=6.14699,hx=0.25,hz=1.98474,y0=0,a=11.2736,b=11.5743,yaw=-6.17099,thick=1.2,coil=1},{k="rail",x=16.4459,z=9.85301,hx=0.25,hz=1.98474,y0=0,a=11.5743,b=11.875,yaw=-6.39539,thick=1.2,coil=1},{k="rail",x=15.6213,z=13.4661,hx=0.25,hz=1.98474,y0=0,a=11.875,b=12.1757,yaw=-6.61978,thick=1.2,coil=1},{k="rail",x=14.0133,z=16.8051,hx=0.25,hz=1.98474,y0=0,a=12.1757,b=12.4764,yaw=-6.84418,thick=1.2,coil=1},{k="rail",x=11.7026,z=19.7026,hx=0.25,hz=1.98474,y0=0,a=12.4764,b=12.7771,yaw=-7.06858,thick=1.2,coil=1},{k="rail",x=8.80513,z=22.0133,hx=0.25,hz=1.98474,y0=0,a=12.7771,b=13.0778,yaw=-7.29298,thick=1.2,coil=1},{k="rail",x=5.46612,z=23.6213,hx=0.25,hz=1.98474,y0=0,a=13.0778,b=13.3785,yaw=-7.51738,thick=1.2,coil=1},{k="rail",x=1.85301,z=24.4459,hx=0.25,hz=1.98474,y0=0,a=13.3785,b=13.6792,yaw=-7.74178,thick=1.2,coil=1},{k="rail",x=-1.85301,z=24.4459,hx=0.25,hz=1.98474,y0=0,a=13.6792,b=13.9799,yaw=-7.96618,thick=1.2,coil=1},{k="rail",x=-5.46612,z=23.6213,hx=0.25,hz=1.98474,y0=0,a=13.9799,b=14.2806,yaw=-8.19058,thick=1.2,coil=1},{k="rail",x=-8.80513,z=22.0133,hx=0.25,hz=1.98474,y0=0,a=14.2806,b=14.5813,yaw=-8.41498,thick=1.2,coil=1},{k="rail",x=-11.7026,z=19.7026,hx=0.25,hz=1.98474,y0=0,a=14.5813,b=14.882,yaw=-8.63938,thick=1.2,coil=1},{k="rail",x=-14.0133,z=16.8051,hx=0.25,hz=1.98474,y0=0,a=14.882,b=15.1827,yaw=-8.86378,thick=1.2,coil=1},{k="rail",x=-15.6213,z=13.4661,hx=0.25,hz=1.98474,y0=0,a=15.1827,b=15.4834,yaw=-9.08818,thick=1.2,coil=1},{k="rail",x=-16.4459,z=9.85301,hx=0.25,hz=1.98474,y0=0,a=15.4834,b=15.7841,yaw=-9.31258,thick=1.2,coil=1},{k="rail",x=-16.4459,z=6.14699,hx=0.25,hz=1.98474,y0=0,a=15.7841,b=15.79,yaw=-9.53698,thick=1.2,coil=1},{k="rail",x=-15.6213,z=2.53388,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-9.76138,thick=1.2,coil=1},{k="rail",x=-14.0133,z=-0.805131,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-9.98578,thick=1.2,coil=1},{k="rail",x=-11.7026,z=-3.70262,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-10.2102,thick=1.2,coil=1},{k="rail",x=-8.80513,z=-6.01329,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-10.4346,thick=1.2,coil=1},{k="rail",x=-5.46612,z=-7.62127,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-10.659,thick=1.2,coil=1},{k="rail",x=-1.85301,z=-8.44594,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-10.8834,thick=1.2,coil=1},{k="rail",x=1.85301,z=-8.44594,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-11.1078,thick=1.2,coil=1},{k="rail",x=5.46612,z=-7.62127,hx=0.25,hz=1.98474,y0=0,a=15.79,b=15.79,yaw=-11.3322,thick=1.2,coil=1},{k="rail",x=8.16893,z=-6.39344,hx=0.25,hz=1.23742,y0=0,a=15.79,b=15.79,yaw=-11.5118,thick=1.2,coil=1},{k="dome",x=-57.8,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=-55.4012,z=72,hx=19,hz=1.90463,y0=0,a=6.14355,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=-50.87,z=72,hx=19,hz=2.8265,y0=0,a=11.5966,b=15.2058,yaw=1.5708,thick=1},{k="dome",x=-45.0718,z=72,hx=19,hz=3.17177,y0=0,a=15.2058,b=16.4,yaw=1.5708,thick=1},{k="door",x=-54.6,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=-54.6,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="dome",x=-26.2,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=-28.5988,z=72,hx=19,hz=1.90463,y0=0,a=11.5966,b=6.14355,yaw=1.5708,thick=1},{k="dome",x=-33.13,z=72,hx=19,hz=2.8265,y0=0,a=15.2058,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=-38.9282,z=72,hx=19,hz=3.17177,y0=0,a=16.4,b=15.2058,yaw=1.5708,thick=1},{k="door",x=-29.4,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=-29.4,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="dome",x=-15.8,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=-13.4012,z=72,hx=19,hz=1.90463,y0=0,a=6.14355,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=-8.87005,z=72,hx=19,hz=2.8265,y0=0,a=11.5966,b=15.2058,yaw=1.5708,thick=1},{k="dome",x=-3.07177,z=72,hx=19,hz=3.17177,y0=0,a=15.2058,b=16.4,yaw=1.5708,thick=1},{k="door",x=-12.6,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=-12.6,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="dome",x=15.8,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=13.4012,z=72,hx=19,hz=1.90463,y0=0,a=11.5966,b=6.14355,yaw=1.5708,thick=1},{k="dome",x=8.87005,z=72,hx=19,hz=2.8265,y0=0,a=15.2058,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=3.07177,z=72,hx=19,hz=3.17177,y0=0,a=16.4,b=15.2058,yaw=1.5708,thick=1},{k="door",x=12.6,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=12.6,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="dome",x=26.2,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=28.5988,z=72,hx=19,hz=1.90463,y0=0,a=6.14355,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=33.13,z=72,hx=19,hz=2.8265,y0=0,a=11.5966,b=15.2058,yaw=1.5708,thick=1},{k="dome",x=38.9282,z=72,hx=19,hz=3.17177,y0=0,a=15.2058,b=16.4,yaw=1.5708,thick=1},{k="door",x=29.4,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=29.4,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="dome",x=57.8,z=72,hx=1,hz=19,y0=-1,a=6.3,b=6.3,yaw=0},{k="dome",x=55.4012,z=72,hx=19,hz=1.90463,y0=0,a=11.5966,b=6.14355,yaw=1.5708,thick=1},{k="dome",x=50.87,z=72,hx=19,hz=2.8265,y0=0,a=15.2058,b=11.5966,yaw=1.5708,thick=1},{k="dome",x=45.0718,z=72,hx=19,hz=3.17177,y0=0,a=16.4,b=15.2058,yaw=1.5708,thick=1},{k="door",x=54.6,z=52.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="door",x=54.6,z=91.5,hx=2.6,hz=0.45,y0=-1,a=9.6,b=9.6,yaw=0},{k="craft",x=-51.3,z=72,hx=5.4,hz=7.8,y0=0,a=2.4,b=2.4,yaw=0},{k="craft",x=11.4,z=75,hx=3.2,hz=7.2,y0=0,a=3.4,b=3.4,yaw=0},{k="craft",x=79,z=10,hx=0.6,hz=14,y0=0,a=8.6,b=8.6,yaw=0},{k="craft",x=89,z=10,hx=0.6,hz=14,y0=0,a=8.6,b=8.6,yaw=0},{k="craft",x=84,z=10,hx=5.6,hz=14,y0=8.2,a=9.2,b=9.2,yaw=0},{k="craft",x=92.9,z=-30,hx=5,hz=11,y0=0,a=9.4,b=9.4,yaw=3.59159},{k="craft",x=110,z=12,hx=4.4,hz=13.5,y0=0,a=3.2,b=3.2,yaw=0},{k="craft",x=-94,z=24,hx=2.3,hz=7.4,y0=0,a=4.6,b=4.6,yaw=0.7},{k="craft",x=-114,z=6,hx=1.4,hz=4.2,y0=0,a=3,b=3,yaw=2.2},{k="craft",x=-92,z=-20,hx=2.6,hz=6.6,y0=0,a=3.4,b=3.4,yaw=1.9},{k="craft",x=-62,z=-20,hx=3,hz=6.6,y0=0,a=3.4,b=3.4,yaw=2.5},{k="craft",x=-14,z=-90,hx=2,hz=4.4,y0=0,a=2.2,b=2.2,yaw=1.2},{k="craft",x=-37,z=-92,hx=4.6,hz=4.4,y0=0,a=2,b=2,yaw=1},{k="craft",x=66,z=-91,hx=1.9,hz=7.6,y0=0,a=2.2,b=2.2,yaw=1.25},{k="craft",x=63.5,z=-91.8,hx=5,hz=2.6,y0=0,a=1.5,b=1.5,yaw=1.25},{k="kick",x=-52,z=-58,hx=7,hz=7,y0=0,a=0,b=2.8,yaw=1.5708},{k="kick",x=44,z=-58,hx=7,hz=7,y0=0,a=0,b=2.8,yaw=-1.5708},{k="box1",x=-116,z=-58,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0},{k="box0",x=-113.4,z=-58,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0},{k="box2",x=72,z=58,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0.2},{k="box3",x=-76,z=58,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=-0.3},{k="block",x=-34,z=30,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.5708},{k="block",x=34,z=34,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.8708},{k="block",x=62,z=-12,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.5},{k="block",x=-34,z=-34,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.2}},rounds={{k="shaft",x=0,z=8,r=5.2,y0=-1,y1=27},{k="cab",x=0,z=8,r=8.3,y0=21,y1=27},{k="craft",x=32,z=-27,r=2.6,y0=-1,y1=12},{k="tank",x=114,z=60,r=5.5,y0=0,y1=11},{k="tank",x=114,z=71.4,r=5.5,y0=0,y1=11}},walls={{1,0,134},{0.707107,0.707107,154},{0,1,110},{-0.707107,0.707107,154},{-1,0,134},{-0.707107,-0.707107,154},{0,-1,110},{0.707107,-0.707107,154}},corners={{134,83.7889},{107.789,110},{-107.789,110},{-134,83.7889},{-134,-83.7889},{-107.789,-110},{107.789,-110},{134,-83.7889}},barrels={{-111,-62,0},{-111,-53,0},{69.4,49.6,0},{107,54,0},{107,77,0},{-74,51,0},{33,32,0},{-33,27,0},{23.6,85,0},{23.4,86.7,0},{-20,60,0},{-19.5,61.5,0},{104,-20,0},{-86,33,0},{-5,-88,0},{74,-84,0},{-54,-33,0},{60.4,88,0}},spots={{-0.913983,-2.96196,8.308},{-9.10609,14.1708,13.936},{-1.82165,-2.84812,14.74},{-4.86772,17.8643,4.824},{-42,72,0},{-42,60,0},{0,72,0},{-4,84,0},{42,72,0},{42,86,0},{36,60,0},{84,10,0},{84,0,0},{84,30,0},{-26,-3,0},{0,-58,0},{-24,-62,0},{20,-54,0},{-84,-58,0},{84,-60,0},{112,-54,0},{-108,66,4.2},{114,-84,3},{-76,-94,1.8},{-21,34,0},{21,38,0},{58,14,0},{62,-6,0},{-46,8,0},{-66,14,0},{-78,2,0},{-116,-14,0},{-60,36,0},{-20,99,0.142012},{24,99,0.142012},{-70,92,0},{72,90,0},{122,34,0.035503},{122,-8,0.035503},{42,-90,0},{14,-88,0},{-56,-84,0},{-100,-82,0},{-66,-40,0},{56,-40,0},{12,-34,0},{-10,-36,0},{96,40,0},{-122,34,0.035503},{-96,46,0}},spawns={{x=100.911,z=20.2511,yaw=-1.76885},{x=94.5557,z=63.6806,yaw=-2.1635},{x=64.0539,z=87.0335,yaw=-2.50713},{x=8.11274,z=86.8611,yaw=-3.04846},{x=-10.2962,z=83.656,yaw=3.01913},{x=-40.8905,z=70.8524,yaw=2.61817},{x=-110.021,z=72.9341,yaw=2.15619},{x=-102.726,z=15.3658,yaw=1.71928},{x=-107.807,z=-21.8536,yaw=1.3708},{x=-94.5557,z=-63.6806,yaw=0.978097},{x=-57.4633,z=-86.6832,yaw=0.585398},{x=-14.9377,z=-76.5563,yaw=0.192699},{x=16.8869,z=-83.3057,yaw=-0.2},{x=47.4812,z=-70.5021,yaw=-0.592699},{x=110.021,z=-72.9341,yaw=-0.985398},{x=100.758,z=-15.7486,yaw=-1.41575}},stunts={{{-44,-3},{-22,-3},{3.63472,-1.95735},{9.29833,2.91068},{10.3464,10.305},{6.25857,16.5551},{-0.935898,18.5586},{-7.66579,15.3209},{-10.5905,8.44919},{-8.25817,1.3545},{-1.8266,-2.44143},{5.51167,-1.05436},{10.114,4.82719},{9.69588,12.2837},{4.46482,17.6138},{-2.98253,18.1718},{-8.94938,13.6805},{-10.4739,6.36959},{-6.79924,-0.132058},{0.250448,-2.59704},{7.17581,0.198226},{30,20}},{{-80,-58},{-60,-58},{-40,-58},{0,-58},{60,-58}},{{84,-14},{84,0},{84,20},{84,36}},{{-42,46},{-42,72},{-42,98}},{{42,46},{42,72},{42,98}},{{0,98},{0,72},{0,46}}},spirals={{x=0,z=8,r0=5.4,r1=16.5,a0=-1.5708,k=1.34,climb=11,flat=2.15,top=14.74,["end"]=13.15,th=0.5}}},whiteout={name="Whiteout Array",line="A dead radio telescope under the northern lights",city=false,pit=0,solids={{k="station",x=-78,z=-34,hx=8,hz=15,y0=0,a=4.8,b=4.8,yaw=0},{k="deck",x=-78,z=-62,hx=7,hz=13,y0=0,a=0,b=4.8,yaw=0},{k="deck",x=-78,z=-6,hx=7,hz=13,y0=0,a=4.8,b=0,yaw=0},{k="deck",x=8,z=-88,hx=30,hz=6.5,y0=5,a=5.6,b=5.6,yaw=0},{k="deck",x=-36,z=-88,hx=6.5,hz=14,y0=0,a=0,b=5.6,yaw=1.5708,thick=0.7},{k="deck",x=52,z=-88,hx=6.5,hz=14,y0=0,a=0,b=5.6,yaw=-1.5708,thick=0.7},{k="steel",x=-14,z=-93.2,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="steel",x=-14,z=-82.8,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="steel",x=8,z=-93.2,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="steel",x=8,z=-82.8,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="steel",x=30,z=-93.2,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="steel",x=30,z=-82.8,hx=0.6,hz=0.6,y0=-1,a=5,b=5,yaw=0},{k="kick",x=30,z=49,hx=6,hz=6,y0=0,a=0,b=2.8,yaw=3.69159},{k="kick",x=58,z=8,hx=6,hz=6,y0=0,a=0,b=2.8,yaw=-1.7108},{k="kick",x=-52,z=-24,hx=6,hz=6,y0=0,a=0,b=2.8,yaw=1.1708},{k="box1",x=-108,z=-20,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0.1},{k="box2",x=-105.4,z=-20.2,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=0.1},{k="box0",x=20,z=-64,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.2},{k="box3",x=-30,z=-58,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=0.4},{k="block",x=46,z=-46,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.6},{k="block",x=-48,z=32,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=-0.5},{k="block",x=-104,z=40,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.3},{k="block",x=40,z=-106,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.5708}},rounds={{k="mast",x=50.2295,z=29,r=2,y0=-1,y1=44},{k="mast",x=-50.2295,z=29,r=2,y0=-1,y1=44},{k="mast",x=-1.06544e-14,z=-58,r=2,y0=-1,y1=44},{k="radome",x=80,z=46,r=8,y0=-1,y1=15},{k="radome",x=104,z=20,r=6.5,y0=-1,y1=12},{k="radome",x=58,z=74,r=6.5,y0=-1,y1=12},{k="dish",x=66,z=-24,r=2.3,y0=-1,y1=8},{k="dish",x=92,z=-34,r=2.3,y0=-1,y1=8},{k="dish",x=-30,z=82,r=2.3,y0=-1,y1=8},{k="dish",x=-6,z=96,r=2.3,y0=-1,y1=8},{k="dish",x=-104,z=14,r=2.3,y0=-1,y1=8}},walls={{0.92388,0.382683,124},{0.382683,0.92388,124},{-0.382683,0.92388,124},{-0.92388,0.382683,124},{-0.92388,-0.382683,124},{-0.382683,-0.92388,124},{0.382683,-0.92388,124},{0.92388,-0.382683,124}},corners={{94.9055,94.9055},{0,134.217},{-94.9055,94.9055},{-134.217,2.00972e-14},{-94.9055,-94.9055},{-2.00972e-14,-134.217},{94.9055,-94.9055},{134.217,-4.01944e-14}},barrels={{-111,-14,0},{-102,-26,0},{24,-60,0},{15,-68,0},{-34,-54,0},{-26,-51,0},{70,40,0},{96,14,0},{52,68,0},{-66,-40,0},{-66,-28,0},{-46,28,0},{48,-50,0},{-20,86,0},{98,-28,0},{60,-30,0},{-90,-52,0},{66,14,0}},spots={{0,0,-9.5},{18,12,-6.97959},{-18,14,-6.69955},{2,-22,-6.87188},{-78,-34,4.8},{-78,-24,4.8},{-78,-44,4.8},{8,-88,5.6},{-12,-88,5.6},{28,-88,5.6},{-74,64,9},{-58,74,4.15948},{84,-72,5.5},{30,96,2.6},{52,-4,0},{0,50,0},{-50,6,0},{0,-52,0},{38,-30,0},{-38,-36,0},{-36,46,0},{60,40,0},{78,-6,0},{94,-8,0},{108,-4,0},{98,64,0.577154},{78,72,0},{40,72,0},{8,74,0},{-14,64,0},{-52,96,0},{-98,64,2.82715},{-112,36,1.38733},{-96,-2,0},{-98,-46,0},{-104,-62,2.7555},{-56,-76,0},{-34,-96,0},{46,-68,0},{8,-72,0},{64,-50,0},{110,-44,1.97835},{74,-92,0.722705},{-56,-52,0},{70,22,0},{-90,90,2.0454},{60,98,0.222107},{84,-22,0},{-62,20,0}},spawns={{x=92.4866,z=19.2411,yaw=-1.77591},{x=67.8494,z=48.9535,yaw=-2.19581},{x=56.3582,z=85.0162,yaw=-2.55619},{x=17.6188,z=90.2972,yaw=-2.94889},{x=-19.6683,z=97.0266,yaw=2.94159},{x=-48.0398,z=71.3315,yaw=2.54889},{x=-85.0162,z=56.3582,yaw=2.15619},{x=-90.2972,z=17.6188,yaw=1.7635},{x=-97.0266,z=-19.6683,yaw=1.3708},{x=-64.7408,z=-47.6894,yaw=0.935913},{x=-56.3582,z=-85.0162,yaw=0.585398},{x=-18.6172,z=-89.8854,yaw=0.204234},{x=19.6683,z=-97.0266,yaw=-0.2},{x=48.0398,z=-71.3315,yaw=-0.592699},{x=85.0162,z=-56.3582,yaw=-0.985398},{x=90.2972,z=-17.6188,yaw=-1.3781}},stunts={{{-78,-88},{-78,-74},{-78,-34},{-78,6},{-78,18}},{{-78,18},{-78,4},{-78,-34},{-78,-74},{-78,-88}},{{-50,-88},{-36,-88},{8,-88},{52,-88},{66,-88}},{{38,62},{30,50},{18,30},{0,0},{-30,-34}},{{74,10},{58,8},{30,4},{0,0},{-48,-4}},{{-66,-30},{-52,-24},{-30,-14},{0,0},{34,34}}},spirals={}},tangle={name="The Tangle",line="Two storeys of overpass, and a car park nobody ever left",city=false,pit=0,solids={{k="road",x=0,z=0,hx=14,hz=14,y0=0,a=13.2,b=13.2,yaw=1.5708,thick=0.7},{k="hw",x=-10.2,z=13.5,hx=3.8,hz=0.5,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=0,z=13.5,hx=6.4,hz=0.5,y0=18.8,a=19.6,b=19.6,yaw=0},{k="hw",x=10.2,z=13.5,hx=3.8,hz=0.5,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=-10.2,z=-13.5,hx=3.8,hz=0.5,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=0,z=-13.5,hx=6.4,hz=0.5,y0=18.8,a=19.6,b=19.6,yaw=0},{k="hw",x=10.2,z=-13.5,hx=3.8,hz=0.5,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=13.5,z=-10.2,hx=0.5,hz=3.8,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=13.5,z=0,hx=0.5,hz=6.4,y0=18.8,a=19.6,b=19.6,yaw=0},{k="hw",x=13.5,z=10.2,hx=0.5,hz=3.8,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=-13.5,z=-10.2,hx=0.5,hz=3.8,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hw",x=-13.5,z=0,hx=0.5,hz=6.4,y0=18.8,a=19.6,b=19.6,yaw=0},{k="hw",x=-13.5,z=10.2,hx=0.5,hz=3.8,y0=13.2,a=19.6,b=19.6,yaw=0},{k="hroof",x=0,z=0,hx=14,hz=14,y0=19.6,a=20.2,b=20.2,yaw=0},{k="road",x=24,z=0,hx=6,hz=10,y0=0,a=13.2,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=49,z=0,hx=6,hz=15,y0=0,a=13.2,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=0,z=17.5,hx=6,hz=3.5,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="road",x=0,z=34,hx=10,hz=13,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="hw",x=-8.2,z=46.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=0,z=46.5,hx=6.4,hz=0.5,y0=18.8,a=19.2,b=19.2,yaw=0},{k="hw",x=8.2,z=46.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=-8.2,z=21.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=0,z=21.5,hx=6.4,hz=0.5,y0=18.8,a=19.2,b=19.2,yaw=0},{k="hw",x=8.2,z=21.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=9.5,z=34,hx=0.5,hz=13,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=-9.5,z=34,hx=0.5,hz=13,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hroof",x=0,z=34,hx=10,hz=13,y0=19.2,a=19.8,b=19.8,yaw=0},{k="road",x=0,z=55.5,hx=6,hz=8.5,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="road",x=0,z=70,hx=6,hz=6,y0=0,a=13.2,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=-22,z=70,hx=6,hz=16,y0=0,a=6.6,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=-49,z=70,hx=6,hz=11,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=-54,z=57,hx=6,hz=7,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=-60.5,z=44,hx=6,hz=15.5,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=-32,z=44,hx=10,hz=13,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="hw",x=-32,z=53.5,hx=13,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-32,z=34.5,hx=13,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-19.5,z=35.8,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-19.5,z=44,hx=0.5,hz=6.4,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=-19.5,z=52.2,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-44.5,z=35.8,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-44.5,z=44,hx=0.5,hz=6.4,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=-44.5,z=52.2,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hroof",x=-32,z=44,hx=13,hz=10,y0=12.6,a=13.2,b=13.2,yaw=0},{k="road",x=28.5,z=44,hx=6,hz=47.5,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=70,z=-14.5,hx=6,hz=23.5,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=70,z=22,hx=10,hz=13,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="hw",x=61.8,z=34.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=70,z=34.5,hx=6.4,hz=0.5,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=78.2,z=34.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=61.8,z=9.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=70,z=9.5,hx=6.4,hz=0.5,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=78.2,z=9.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=79.5,z=22,hx=0.5,hz=13,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=60.5,z=22,hx=0.5,hz=13,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hroof",x=70,z=22,hx=10,hz=13,y0=12.6,a=13.2,b=13.2,yaw=0},{k="road",x=70,z=36.5,hx=6,hz=1.5,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=94,z=44,hx=6,hz=18,y0=0,a=6.6,b=0,yaw=1.5708,thick=0.7},{k="road",x=94,z=-22,hx=6,hz=18,y0=0,a=6.6,b=0,yaw=1.5708,thick=0.7},{k="road",x=37,z=20,hx=6,hz=18,y0=0,a=0,b=6.6,yaw=0,thick=0.7},{k="road",x=30,z=88,hx=8,hz=19,y0=-0.7,a=0.04,b=0.04,yaw=0},{k="road",x=-30,z=88,hx=8,hz=19,y0=-0.7,a=0.04,b=0.04,yaw=0},{k="kick",x=98,z=72,hx=6,hz=6,y0=0,a=0,b=2.6,yaw=3.92699},{k="car",x=-37,z=16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-34,z=16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-31,z=16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=54.5,z=18,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=57.5,z=18,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=100,z=-49,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=100,z=-52,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=100,z=-55,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-96,z=57.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-96,z=54.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-107,z=-14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-104,z=-14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-101,z=-14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=18,z=-22.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=18,z=-25.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="block",x=-18,z=60,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.5708},{k="block",x=84,z=8,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.3},{k="road",x=-24,z=0,hx=6,hz=10,y0=0,a=13.2,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=-49,z=0,hx=6,hz=15,y0=0,a=6.6,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=0,z=-17.5,hx=6,hz=3.5,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="road",x=0,z=-34,hx=10,hz=13,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="hw",x=-8.2,z=-21.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=0,z=-21.5,hx=6.4,hz=0.5,y0=18.8,a=19.2,b=19.2,yaw=0},{k="hw",x=8.2,z=-21.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=-8.2,z=-46.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=0,z=-46.5,hx=6.4,hz=0.5,y0=18.8,a=19.2,b=19.2,yaw=0},{k="hw",x=8.2,z=-46.5,hx=1.8,hz=0.5,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=9.5,z=-34,hx=0.5,hz=13,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hw",x=-9.5,z=-34,hx=0.5,hz=13,y0=13.2,a=19.2,b=19.2,yaw=0},{k="hroof",x=0,z=-34,hx=10,hz=13,y0=19.2,a=19.8,b=19.8,yaw=0},{k="road",x=0,z=-55.5,hx=6,hz=8.5,y0=0,a=13.2,b=13.2,yaw=0,thick=0.7},{k="road",x=0,z=-70,hx=6,hz=6,y0=0,a=13.2,b=13.2,yaw=1.5708,thick=0.7},{k="road",x=22,z=-70,hx=6,hz=16,y0=0,a=13.2,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=49,z=-70,hx=6,hz=11,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=54,z=-57,hx=6,hz=7,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=60.5,z=-44,hx=6,hz=15.5,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=32,z=-44,hx=10,hz=13,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="hw",x=32,z=-34.5,hx=13,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=32,z=-53.5,hx=13,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=44.5,z=-52.2,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=44.5,z=-44,hx=0.5,hz=6.4,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=44.5,z=-35.8,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=19.5,z=-52.2,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=19.5,z=-44,hx=0.5,hz=6.4,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=19.5,z=-35.8,hx=0.5,hz=1.8,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hroof",x=32,z=-44,hx=13,hz=10,y0=12.6,a=13.2,b=13.2,yaw=0},{k="road",x=-28.5,z=-44,hx=6,hz=47.5,y0=0,a=6.6,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=-70,z=14.5,hx=6,hz=23.5,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=-70,z=-22,hx=10,hz=13,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="hw",x=-78.2,z=-9.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-70,z=-9.5,hx=6.4,hz=0.5,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=-61.8,z=-9.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-78.2,z=-34.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-70,z=-34.5,hx=6.4,hz=0.5,y0=12.2,a=12.6,b=12.6,yaw=0},{k="hw",x=-61.8,z=-34.5,hx=1.8,hz=0.5,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-60.5,z=-22,hx=0.5,hz=13,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hw",x=-79.5,z=-22,hx=0.5,hz=13,y0=6.6,a=12.6,b=12.6,yaw=0},{k="hroof",x=-70,z=-22,hx=10,hz=13,y0=12.6,a=13.2,b=13.2,yaw=0},{k="road",x=-70,z=-36.5,hx=6,hz=1.5,y0=0,a=6.6,b=6.6,yaw=0,thick=0.7},{k="road",x=-94,z=-44,hx=6,hz=18,y0=0,a=0,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=-94,z=22,hx=6,hz=18,y0=0,a=0,b=6.6,yaw=1.5708,thick=0.7},{k="road",x=-37,z=-20,hx=6,hz=18,y0=0,a=6.6,b=0,yaw=0,thick=0.7},{k="road",x=-30,z=-88,hx=8,hz=19,y0=-0.7,a=0.04,b=0.04,yaw=0},{k="road",x=30,z=-88,hx=8,hz=19,y0=-0.7,a=0.04,b=0.04,yaw=0},{k="kick",x=-98,z=-72,hx=6,hz=6,y0=0,a=0,b=2.6,yaw=0.785398},{k="car",x=31,z=-16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=34,z=-16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=37,z=-16,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-57.5,z=-18,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-54.5,z=-18,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-100,z=55,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-100,z=52,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-100,z=49,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=96,z=-54.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=96,z=-57.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=101,z=14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=104,z=14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=107,z=14,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-18,z=25.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-18,z=22.5,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="block",x=18,z=-60,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=1.5708},{k="block",x=-84,z=-8,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0.3},{k="rail",x=24,z=-5.78,hx=0.22,hz=10,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=24,z=5.78,hx=0.22,hz=10,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=49,z=-5.78,hx=0.22,hz=15,y0=0,a=14.15,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=49,z=5.78,hx=0.22,hz=15,y0=0,a=14.15,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-5.78,z=17.5,hx=0.22,hz=3.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=5.78,z=17.5,hx=0.22,hz=3.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-5.78,z=55.5,hx=0.22,hz=8.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=5.78,z=55.5,hx=0.22,hz=8.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=0,z=75.78,hx=0.22,hz=6,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=5.78,z=70,hx=0.22,hz=6,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-22,z=64.22,hx=0.22,hz=16,y0=0,a=7.55,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-22,z=75.78,hx=0.22,hz=16,y0=0,a=7.55,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-43,z=64.22,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-49,z=75.78,hx=0.22,hz=11,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-59.78,z=57,hx=0.22,hz=7,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-48.22,z=57,hx=0.22,hz=7,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-54.5,z=38.22,hx=0.22,hz=9.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-75.78,z=44,hx=0.22,hz=6,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-68,z=49.78,hx=0.22,hz=8,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-46.5,z=49.78,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=6,z=38.22,hx=0.22,hz=25,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=53.5,z=38.22,hx=0.22,hz=10.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-1,z=49.78,hx=0.22,hz=18,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=53.5,z=49.78,hx=0.22,hz=22.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=64.22,z=-22,hx=0.22,hz=16,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=64.22,z=7.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=75.78,z=-33,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=75.78,z=-11,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=75.78,z=7.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=64.22,z=36.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=75.78,z=36.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=91.5,z=38.22,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=91.5,z=49.78,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=91.5,z=-27.78,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=91.5,z=-16.22,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=31.22,z=22.5,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=42.78,z=22.5,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-24,z=-5.78,hx=0.22,hz=10,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-24,z=5.78,hx=0.22,hz=10,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-49,z=-5.78,hx=0.22,hz=15,y0=0,a=7.55,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-49,z=5.78,hx=0.22,hz=15,y0=0,a=7.55,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-5.78,z=-17.5,hx=0.22,hz=3.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=5.78,z=-17.5,hx=0.22,hz=3.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-5.78,z=-55.5,hx=0.22,hz=8.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=5.78,z=-55.5,hx=0.22,hz=8.5,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=0,z=-75.78,hx=0.22,hz=6,y0=0,a=14.15,b=14.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-5.78,z=-70,hx=0.22,hz=6,y0=0,a=14.15,b=14.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=22,z=-75.78,hx=0.22,hz=16,y0=0,a=14.15,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=22,z=-64.22,hx=0.22,hz=16,y0=0,a=14.15,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=49,z=-75.78,hx=0.22,hz=11,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=43,z=-64.22,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=48.22,z=-57,hx=0.22,hz=7,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=59.78,z=-57,hx=0.22,hz=7,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=46.5,z=-49.78,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=68,z=-49.78,hx=0.22,hz=8,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=54.5,z=-38.22,hx=0.22,hz=9.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=75.78,z=-44,hx=0.22,hz=6,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-53.5,z=-49.78,hx=0.22,hz=22.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=1,z=-49.78,hx=0.22,hz=18,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-53.5,z=-38.22,hx=0.22,hz=10.5,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-6,z=-38.22,hx=0.22,hz=25,y0=0,a=7.55,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-75.78,z=-7.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-75.78,z=11,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-75.78,z=33,hx=0.22,hz=5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-64.22,z=-7.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-64.22,z=22,hx=0.22,hz=16,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-75.78,z=-36.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-64.22,z=-36.5,hx=0.22,hz=1.5,y0=0,a=7.55,b=7.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-91.5,z=-49.78,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-91.5,z=-38.22,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-91.5,z=16.22,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-91.5,z=27.78,hx=0.22,hz=15.5,y0=0,a=1.86667,b=7.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-42.78,z=-22.5,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-31.22,z=-22.5,hx=0.22,hz=15.5,y0=0,a=7.55,b=1.86667,yaw=0,thick=1.25,coil=1,para=1}},rounds={{k="pier",x=-70,z=44,r=1.15,y0=-7,y1=5.9},{k="pier",x=-52,z=44,r=1.15,y0=-7,y1=5.9},{k="pier",x=-22,z=44,r=1.15,y0=-7,y1=5.9},{k="pier",x=15,z=44,r=1.15,y0=-7,y1=5.9},{k="pier",x=56,z=44,r=1.15,y0=-7,y1=5.9},{k="pier",x=70,z=-9,r=1.15,y0=-7,y1=5.9},{k="pier",x=70,z=22,r=1.15,y0=-7,y1=5.9},{k="pier",x=0,z=31,r=1.15,y0=-7,y1=12.5},{k="pier",x=0,z=57,r=1.15,y0=-7,y1=12.5},{k="pier",x=20.8,z=0,r=1.15,y0=-7,y1=12.5},{k="pier",x=52,z=0,r=1.15,y0=-7,y1=8.5},{k="pier",x=-22,z=70,r=1.15,y0=-7,y1=9.2},{k="pier",x=-54,z=70,r=1.15,y0=-7,y1=5.9},{k="pier",x=9.5,z=9.5,r=1.15,y0=-7,y1=12.5},{k="pier",x=-9.5,z=9.5,r=1.15,y0=-7,y1=12.5},{k="pier",x=88,z=-22,r=1.15,y0=-7,y1=3.7},{k="pier",x=88,z=44,r=1.15,y0=-7,y1=3.7},{k="pier",x=70,z=-44,r=1.15,y0=-7,y1=5.9},{k="pier",x=52,z=-44,r=1.15,y0=-7,y1=5.9},{k="pier",x=22,z=-44,r=1.15,y0=-7,y1=5.9},{k="pier",x=-15,z=-44,r=1.15,y0=-7,y1=5.9},{k="pier",x=-56,z=-44,r=1.15,y0=-7,y1=5.9},{k="pier",x=-70,z=9,r=1.15,y0=-7,y1=5.9},{k="pier",x=-70,z=-22,r=1.15,y0=-7,y1=5.9},{k="pier",x=0,z=-31,r=1.15,y0=-7,y1=12.5},{k="pier",x=0,z=-57,r=1.15,y0=-7,y1=12.5},{k="pier",x=-20.8,z=0,r=1.15,y0=-7,y1=12.5},{k="pier",x=-52,z=0,r=1.15,y0=-7,y1=8.5},{k="pier",x=22,z=-70,r=1.15,y0=-7,y1=9.2},{k="pier",x=54,z=-70,r=1.15,y0=-7,y1=5.9},{k="pier",x=-9.5,z=-9.5,r=1.15,y0=-7,y1=12.5},{k="pier",x=9.5,z=-9.5,r=1.15,y0=-7,y1=12.5},{k="pier",x=-88,z=22,r=1.15,y0=-7,y1=3.7},{k="pier",x=-88,z=-44,r=1.15,y0=-7,y1=3.7}},walls={{1,0,134},{0.707107,0.707107,162},{0,1,116},{-0.707107,0.707107,162},{-1,0,134},{-0.707107,-0.707107,162},{0,-1,116},{0.707107,-0.707107,162}},corners={{134,95.1026},{113.103,116},{-113.103,116},{-134,95.1026},{-134,-95.1026},{-113.103,-116},{113.103,-116},{134,-95.1026}},barrels={{-30,24,0},{30,-24,0},{62,24,0},{-62,-24,0},{96,-44,0},{-96,44,0},{-94,-6,0},{94,6,0},{10,-30,0},{-10,30,0},{44,62,0},{-44,-62,0},{20,60,0},{-20,-60,0},{108,70,0},{-108,-70,0},{84,-74,-0.057046},{-84,74,-0.057046}},spots={{0,0,13.2},{-9,0,13.2},{9,0,13.2},{0,30,13.2},{0,38,13.2},{0,-30,13.2},{0,-38,13.2},{24,0,13.2},{-24,0,13.2},{0,70,13.2},{0,-70,13.2},{-37,44,6.6},{-27,44,6.6},{37,-44,6.6},{27,-44,6.6},{70,18,6.6},{70,26,6.6},{-70,-18,6.6},{-70,-26,6.6},{70,44,6.6},{-70,-44,6.6},{-70,44,6.6},{70,-44,6.6},{-54,64,6.6},{54,-64,6.6},{10,44,6.6},{-10,-44,6.6},{70,-12,6.6},{-70,12,6.6},{50,44,6.6},{-50,-44,6.6},{0,88,-5.2},{-44,88,-5.2},{44,88,-5.2},{0,-88,-5.2},{44,-88,-5.2},{-44,-88,-5.2},{30,88,0.04},{-30,-88,0.04},{18,20,0},{-18,-20,0},{48,-14,0},{-48,14,0},{100,20,0},{-100,-20,0},{100,-90,0},{-100,90,0},{96,-6,0},{-96,10,0},{-30,62,0},{30,-62,0}},spawns={{x=107.807,z=21.8536,yaw=-1.7708},{x=93.0194,z=61.8368,yaw=-2.15749},{x=61.331,z=92.5176,yaw=-2.55619},{x=16.0867,z=82.4452,yaw=-2.94889},{x=-18.0789,z=89.1861,yaw=2.94159},{x=-51.3914,z=76.3081,yaw=2.54889},{x=-110.021,z=72.9341,yaw=2.15619},{x=-100.743,z=11.1576,yaw=1.6811},{x=-107.807,z=-21.8536,yaw=1.3708},{x=-93.126,z=-61.1805,yaw=0.989541},{x=-61.331,z=-92.5176,yaw=0.585398},{x=-16.0867,z=-82.4452,yaw=0.192699},{x=18.0789,z=-89.1861,yaw=-0.2},{x=51.3914,z=-76.3081,yaw=-0.592699},{x=110.021,z=-72.9341,yaw=-0.985398},{x=99.2254,z=-10.6983,yaw=-1.46339}},stunts={{{32,-4},{37,14},{37,36},{30,44},{24,54},{20,64}},{{-32,4},{-37,-14},{-37,-36},{-30,-44},{-24,-54},{-20,-64}},{{-90,88},{-60,88},{0,88},{60,88},{92,88}},{{90,-88},{60,-88},{0,-88},{-60,-88},{-92,-88}}},spirals={},web={N={{0,0,13.2},{18,0,13.2},{34,0,13.2},{64,0,6.6},{70,0,6.6},{0,18,13.2},{0,50,13.2},{0,70,13.2},{-22,70,9.9},{-40,70,6.6},{-54,70,6.6},{-54,44,6.6},{-46,44,6.6},{-18,44,6.6},{10,44,6.6},{37,44,6.6},{54,44,6.6},{70,44,6.6},{70,36,6.6},{70,8,6.6},{70,-22,6.6},{70,-44,6.6},{54,-44,6.6},{-70,44,6.6},{94,44,3.3},{116,44,0},{94,-22,3.3},{116,-22,0},{37,20,3.3},{37,-3,0},{86,0,0},{24,44,6.6},{24,58,0},{-18,0,13.2},{-34,0,13.2},{-64,0,6.6},{-70,0,6.6},{0,-18,13.2},{0,-50,13.2},{0,-70,13.2},{22,-70,9.9},{40,-70,6.6},{54,-70,6.6},{46,-44,6.6},{18,-44,6.6},{-10,-44,6.6},{-37,-44,6.6},{-54,-44,6.6},{-70,-44,6.6},{-70,-36,6.6},{-70,-8,6.6},{-70,22,6.6},{-94,-44,3.3},{-116,-44,0},{-94,22,3.3},{-116,22,0},{-37,-20,3.3},{-37,3,0},{-86,0,0},{-24,-44,6.6},{-24,-58,0}},J={{0,1},{1,2},{2,3},{3,4},{0,5},{5,6},{6,7},{7,8},{8,9},{9,10},{10,11},{11,12},{12,13},{13,14},{14,15},{15,16},{16,17},{17,18},{18,19},{19,4},{4,20},{20,21},{21,22},{11,23},{17,24},{24,25},{20,26},{26,27},{15,28},{28,29},{4,30,1},{31,32,1},{14,31},{31,15},{0,33},{33,34},{34,35},{35,36},{0,37},{37,38},{38,39},{39,40},{40,41},{41,42},{42,22},{22,43},{43,44},{44,45},{45,46},{46,47},{47,48},{48,49},{49,50},{50,36},{36,51},{51,23},{23,11},{22,21},{48,52},{52,53},{51,54},{54,55},{46,56},{56,57},{36,58,1},{59,60,1},{45,59},{59,46}}}},foundry={name="Foundry Row",line="Eight blocks of warehouses, and nobody clocking in",city=true,pit=0,solids={{k="hw",x=-107.5,z=-43.5,hx=3.5,hz=0.5,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-98,z=-43.5,hx=6,hz=0.5,y0=5.6,a=9,b=9,yaw=0},{k="hw",x=-88.5,z=-43.5,hx=3.5,hz=0.5,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-107.5,z=-92.5,hx=3.5,hz=0.5,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-98,z=-92.5,hx=6,hz=0.5,y0=5.6,a=9,b=9,yaw=0},{k="hw",x=-88.5,z=-92.5,hx=3.5,hz=0.5,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-85.5,z=-79,hx=0.5,hz=14,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-85.5,z=-60,hx=0.5,hz=5,y0=5.6,a=9,b=9,yaw=0},{k="hw",x=-85.5,z=-49,hx=0.5,hz=6,y0=-1,a=9,b=9,yaw=0},{k="hw",x=-110.5,z=-68,hx=0.5,hz=25,y0=-1,a=9,b=9,yaw=0},{k="hroof",x=-98,z=-68,hx=13,hz=25,y0=9,a=9.6,b=9.6,yaw=0},{k="bld",x=-62,z=-68,hx=13,hz=25,y0=-1,a=12,b=12,yaw=0},{k="bld",x=0,z=-83,hx=31,hz=10,y0=-1,a=10,b=10,yaw=0},{k="hw",x=-12.5,z=-43.5,hx=18.5,hz=0.5,y0=-1,a=8,b=8,yaw=0},{k="hw",x=12,z=-43.5,hx=6,hz=0.5,y0=5.6,a=8,b=8,yaw=0},{k="hw",x=24.5,z=-43.5,hx=6.5,hz=0.5,y0=-1,a=8,b=8,yaw=0},{k="hw",x=-25,z=-62.5,hx=6,hz=0.5,y0=-1,a=8,b=8,yaw=0},{k="hw",x=-14,z=-62.5,hx=5,hz=0.5,y0=5.6,a=8,b=8,yaw=0},{k="hw",x=11,z=-62.5,hx=20,hz=0.5,y0=-1,a=8,b=8,yaw=0},{k="hw",x=30.5,z=-61,hx=0.5,hz=2,y0=-1,a=8,b=8,yaw=0},{k="hw",x=30.5,z=-53,hx=0.5,hz=6,y0=5.6,a=8,b=8,yaw=0},{k="hw",x=30.5,z=-45,hx=0.5,hz=2,y0=-1,a=8,b=8,yaw=0},{k="hw",x=-30.5,z=-61,hx=0.5,hz=2,y0=-1,a=8,b=8,yaw=0},{k="hw",x=-30.5,z=-53,hx=0.5,hz=6,y0=5.6,a=8,b=8,yaw=0},{k="hw",x=-30.5,z=-45,hx=0.5,hz=2,y0=-1,a=8,b=8,yaw=0},{k="hroof",x=0,z=-53,hx=31,hz=10,y0=8,a=8.6,b=8.6,yaw=0},{k="bld",x=80,z=-84,hx=31,hz=9,y0=-1,a=9,b=9,yaw=0},{k="quay",x=80,z=-70.5,hx=23,hz=4.5,y0=-1,a=1.35,b=1.35,yaw=0},{k="quay",x=53,z=-70.5,hx=4.5,hz=4,y0=-1,a=0,b=1.35,yaw=1.5708},{k="quay",x=107,z=-70.5,hx=4.5,hz=4,y0=-1,a=1.35,b=0,yaw=1.5708},{k="trl",x=64,z=-59.4,hx=1.35,hz=6.4,y0=-0.5,a=3.9,b=3.9,yaw=0},{k="trl",x=80,z=-59.4,hx=1.35,hz=6.4,y0=-0.5,a=3.9,b=3.9,yaw=0},{k="trl",x=96,z=-59.4,hx=1.35,hz=6.4,y0=-0.5,a=3.9,b=3.9,yaw=0},{k="hw",x=-99,z=24.5,hx=12,hz=0.5,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-80,z=24.5,hx=7,hz=0.5,y0=5.6,a=8.4,b=8.4,yaw=0},{k="hw",x=-61,z=24.5,hx=12,hz=0.5,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-99,z=-24.5,hx=12,hz=0.5,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-80,z=-24.5,hx=7,hz=0.5,y0=5.6,a=8.4,b=8.4,yaw=0},{k="hw",x=-61,z=-24.5,hx=12,hz=0.5,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-49.5,z=-16,hx=0.5,hz=9,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-49.5,z=0,hx=0.5,hz=7,y0=5.6,a=8.4,b=8.4,yaw=0},{k="hw",x=-49.5,z=16,hx=0.5,hz=9,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-110.5,z=-16,hx=0.5,hz=9,y0=-1,a=8.4,b=8.4,yaw=0},{k="hw",x=-110.5,z=0,hx=0.5,hz=7,y0=5.6,a=8.4,b=8.4,yaw=0},{k="hw",x=-110.5,z=16,hx=0.5,hz=9,y0=-1,a=8.4,b=8.4,yaw=0},{k="hroof",x=-80,z=0,hx=31,hz=25,y0=8.4,a=9,b=9,yaw=0},{k="road",x=-116,z=9,hx=5,hz=21,y0=0,a=9,b=0,yaw=0,thick=0.7},{k="road",x=-116,z=-18,hx=5,hz=6,y0=0,a=9,b=9,yaw=0,thick=0.7},{k="road",x=-80,z=0,hx=25,hz=31,y0=0,a=9,b=9,yaw=1.5708,thick=0.7},{k="slab",x=-17.5,z=19,hx=6,hz=13.5,y0=0,a=0,b=5.6,yaw=1.5708,thick=0.7},{k="slab",x=8,z=19,hx=6,hz=12,y0=0,a=5.6,b=5.6,yaw=1.5708,thick=0.7},{k="slab",x=1.5,z=-6,hx=19,hz=29.5,y0=0,a=5.6,b=5.6,yaw=1.5708,thick=0.7},{k="slab",x=9,z=-19,hx=6,hz=13,y0=0,a=11.2,b=5.6,yaw=1.5708,thick=0.7},{k="slab",x=-16,z=-6,hx=19,hz=12,y0=0,a=11.2,b=11.2,yaw=1.5708,thick=0.7},{k="kick",x=-24,z=-2,hx=6,hz=4,y0=11.2,a=11.2,b=12.5,yaw=-1.5708},{k="hoard",x=-19.5,z=-24.75,hx=11.5,hz=0.2,y0=-0.5,a=2.3,b=2.3,yaw=0},{k="hoard",x=19.5,z=-24.75,hx=11.5,hz=0.2,y0=-0.5,a=2.3,b=2.3,yaw=0},{k="hw",x=80,z=24.5,hx=31,hz=0.5,y0=-1,a=10,b=10,yaw=0},{k="hw",x=61,z=-8.5,hx=12,hz=0.5,y0=-1,a=10,b=10,yaw=0},{k="hw",x=80,z=-8.5,hx=7,hz=0.5,y0=6,a=10,b=10,yaw=0},{k="hw",x=99,z=-8.5,hx=12,hz=0.5,y0=-1,a=10,b=10,yaw=0},{k="hw",x=110.5,z=-7,hx=0.5,hz=2,y0=-1,a=10,b=10,yaw=0},{k="hw",x=110.5,z=2,hx=0.5,hz=7,y0=6,a=10,b=10,yaw=0},{k="hw",x=110.5,z=17,hx=0.5,hz=8,y0=-1,a=10,b=10,yaw=0},{k="hw",x=49.5,z=-7,hx=0.5,hz=2,y0=-1,a=10,b=10,yaw=0},{k="hw",x=49.5,z=2,hx=0.5,hz=7,y0=6,a=10,b=10,yaw=0},{k="hw",x=49.5,z=17,hx=0.5,hz=8,y0=-1,a=10,b=10,yaw=0},{k="hroof",x=80,z=8,hx=31,hz=17,y0=10,a=10.6,b=10.6,yaw=0},{k="furn",x=80,z=17.5,hx=12,hz=7,y0=-1,a=7,b=7,yaw=0},{k="wagon",x=-101,z=62,hx=1.5,hz=7.3,y0=-0.5,a=3.9,b=3.9,yaw=1.5708},{k="wagon",x=-85.2,z=62,hx=1.5,hz=7.3,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="wagon",x=-61,z=78,hx=1.5,hz=7.3,y0=-0.5,a=3.9,b=3.9,yaw=1.5708},{k="wagon",x=-76.8,z=78,hx=1.5,hz=7.3,y0=-0.5,a=3.9,b=3.9,yaw=1.5708},{k="box0",x=-58,z=92,hx=1.3,hz=6.1,y0=0,a=5.4,b=5.4,yaw=1.5708},{k="box2",x=-100,z=88,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.5708},{k="kick",x=-72.3,z=62,hx=5,hz=5.6,y0=0,a=0,b=1.6,yaw=-1.5708},{k="bld",x=-18,z=68,hx=13,hz=25,y0=-1,a=12.5,b=12.5,yaw=0},{k="hw",x=8.5,z=92.5,hx=3.5,hz=0.5,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=18,z=92.5,hx=6,hz=0.5,y0=5.6,a=8.6,b=8.6,yaw=0},{k="hw",x=27.5,z=92.5,hx=3.5,hz=0.5,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=8.5,z=43.5,hx=3.5,hz=0.5,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=18,z=43.5,hx=6,hz=0.5,y0=5.6,a=8.6,b=8.6,yaw=0},{k="hw",x=27.5,z=43.5,hx=3.5,hz=0.5,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=30.5,z=68,hx=0.5,hz=25,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=5.5,z=50,hx=0.5,hz=7,y0=-1,a=8.6,b=8.6,yaw=0},{k="hw",x=5.5,z=62,hx=0.5,hz=5,y0=5.6,a=8.6,b=8.6,yaw=0},{k="hw",x=5.5,z=80,hx=0.5,hz=13,y0=-1,a=8.6,b=8.6,yaw=0},{k="hroof",x=18,z=68,hx=13,hz=25,y0=8.6,a=9.2,b=9.2,yaw=0},{k="bld",x=98,z=68,hx=13,hz=25,y0=-1,a=10,b=10,yaw=0},{k="quay",x=81,z=68,hx=4,hz=16,y0=-1,a=1.35,b=1.35,yaw=0},{k="quay",x=81,z=47.5,hx=4,hz=4.5,y0=-1,a=0,b=1.35,yaw=0},{k="quay",x=81,z=88.5,hx=4,hz=4.5,y0=-1,a=1.35,b=0,yaw=0},{k="trl",x=70.4,z=68,hx=1.35,hz=6.4,y0=-0.5,a=3.9,b=3.9,yaw=1.5708},{k="car",x=47.6,z=-84,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-32.6,z=60,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=32.6,z=82,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-47.5,z=-86,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0},{k="car",x=-90,z=-41.4,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-6,z=-41.4,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=-10,z=95,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=1.5708},{k="car",x=66.5299,z=-19.702,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0.2},{k="car",x=69.4701,z=-20.298,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=0.2},{k="car",x=98.5168,z=-22.2242,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=-0.15},{k="car",x=101.483,z=-21.7758,hx=1,hz=2.35,y0=-0.5,a=1.25,b=1.25,yaw=-0.15},{k="rail",x=-120.78,z=6.75,hx=0.22,hz=18.75,y0=0,a=9.95,b=1.91429,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-111.22,z=8.5,hx=0.22,hz=17,y0=0,a=9.2,b=1.91429,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-120.78,z=-18,hx=0.22,hz=6,y0=0,a=9.95,b=9.95,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-116,z=-23.78,hx=0.22,hz=5,y0=0,a=9.95,b=9.95,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-99.5,z=-24.78,hx=0.22,hz=11.5,y0=0,a=9.95,b=9.95,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-60.5,z=-24.78,hx=0.22,hz=11.5,y0=0,a=9.95,b=9.95,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-110.78,z=8.25,hx=0.22,hz=16.75,y0=0,a=9.95,b=9.95,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-80,z=24.78,hx=0.22,hz=31,y0=0,a=9.95,b=9.95,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-49.22,z=-19.5,hx=0.22,hz=5.5,y0=0,a=9.95,b=9.95,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-49.22,z=19.5,hx=0.22,hz=5.5,y0=0,a=9.95,b=9.95,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-17.25,z=13.22,hx=0.22,hz=9.25,y0=0,a=1.88333,b=5.72037,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-15.25,z=24.78,hx=0.22,hz=11.25,y0=0,a=1.88333,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=8,z=24.78,hx=0.22,hz=12,y0=0,a=6.55,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=19.78,z=19,hx=0.22,hz=6,y0=0,a=6.55,b=6.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=1.5,z=-24.78,hx=0.22,hz=29.5,y0=0,a=6.55,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-27.78,z=-6,hx=0.22,hz=19,y0=0,a=6.55,b=6.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-18,z=12.78,hx=0.22,hz=10,y0=0,a=6.55,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=25.5,z=12.78,hx=0.22,hz=5.5,y0=0,a=6.55,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=30.78,z=-17,hx=0.22,hz=8,y0=0,a=6.55,b=6.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=30.78,z=9,hx=0.22,hz=4,y0=0,a=6.55,b=6.55,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=9,z=-24.78,hx=0.22,hz=13,y0=0,a=12.15,b=6.55,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=7.25,z=-13.22,hx=0.22,hz=11.25,y0=0,a=12.15,b=7.30385,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-16,z=-24.78,hx=0.22,hz=12,y0=0,a=12.15,b=12.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-27.78,z=-16.75,hx=0.22,hz=8.25,y0=0,a=12.15,b=12.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-27.78,z=8.75,hx=0.22,hz=4.25,y0=0,a=12.15,b=12.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-16,z=12.78,hx=0.22,hz=12,y0=0,a=12.15,b=12.15,yaw=1.5708,thick=1.25,coil=1,para=1},{k="rail",x=-4.22,z=-12,hx=0.22,hz=1,y0=0,a=12.15,b=12.15,yaw=0,thick=1.25,coil=1,para=1},{k="rail",x=-4.22,z=6,hx=0.22,hz=7,y0=0,a=12.15,b=12.15,yaw=0,thick=1.25,coil=1,para=1}},rounds={{k="col",x=-95,z=-12,r=0.55,y0=-1,y1=8.4},{k="col",x=-95,z=12,r=0.55,y0=-1,y1=8.4},{k="col",x=-65,z=-12,r=0.55,y0=-1,y1=8.4},{k="col",x=-65,z=12,r=0.55,y0=-1,y1=8.4},{k="col",x=-27,z=-23.6,r=0.55,y0=-1,y1=4.9},{k="col",x=-27,z=-6,r=0.55,y0=-1,y1=4.9},{k="col",x=-27,z=11.4,r=0.55,y0=-1,y1=4.9},{k="col",x=-14,z=-23.6,r=0.55,y0=-1,y1=4.9},{k="col",x=-14,z=-6,r=0.55,y0=-1,y1=4.9},{k="col",x=0,z=-6,r=0.55,y0=-1,y1=4.9},{k="col",x=0,z=11.4,r=0.55,y0=-1,y1=4.9},{k="col",x=14,z=-23.6,r=0.55,y0=-1,y1=4.9},{k="col",x=14,z=-6,r=0.55,y0=-1,y1=4.9},{k="col",x=14,z=11.4,r=0.55,y0=-1,y1=4.9},{k="col",x=29.6,z=-23.6,r=0.55,y0=-1,y1=4.9},{k="col",x=29.6,z=-6,r=0.55,y0=-1,y1=4.9},{k="col",x=-27,z=11.4,r=0.5,y0=5.6,y1=10.5},{k="col",x=-5,z=11.4,r=0.5,y0=5.6,y1=10.5},{k="col",x=-27,z=-6,r=0.5,y0=5.6,y1=10.5},{k="col",x=-5,z=-6,r=0.5,y0=5.6,y1=10.5},{k="col",x=-27,z=-23.6,r=0.5,y0=5.6,y1=10.5},{k="col",x=14,z=23.6,r=0.55,y0=-1,y1=4.9},{k="crane",x=27,z=20,r=1.6,y0=-1,y1=40},{k="tank",x=57,z=86,r=5.5,y0=-1,y1=9}},walls={{1,0,132},{0.707107,0.707107,166},{0,1,114},{-0.707107,0.707107,166},{-1,0,132},{-0.707107,-0.707107,166},{0,-1,114},{0.707107,-0.707107,166}},corners={{132,102.759},{120.759,114},{-120.759,114},{-132,102.759},{-132,-102.759},{-120.759,-114},{120.759,-114},{132,-102.759}},barrels={{-79,-56,0},{-81,-80,0},{-12,-66,0},{18,-70,0},{53,-50,0},{107,-50,0},{-60,8,0},{-100,-14,0},{4,-14,0},{20,6,0},{56,-16,0},{106,14,0},{-90,70,0},{-70,86,0},{-2,80,0},{2,54,0},{66,50,0},{74,90,0}},spots={{-40,0,0},{-40,-34,0},{40,-34,0},{40,0,0},{40,34,0},{-40,34,0},{0,34,0},{0,-34,0},{80,-34,0},{80,34,0},{-80,34,0},{-80,-34,0},{-40,-68,0},{40,-68,0},{40,68,0},{-40,68,0},{120,0,0.00426036},{120,-68,0.00426036},{120,68,0.00426036},{120,34,0.00426036},{120,-34,0.00426036},{-120,-68,0.00426036},{-120,68,0.00426036},{-120,-40,0.00426036},{0,102,0.00426036},{-80,102,0.00426036},{80,102,0.00426036},{40,102,0.00426036},{-40,102,0.00426036},{0,-102,0.00426036},{-80,-102,0.00426036},{80,-102,0.00426036},{40,-102,0.00426036},{-40,-102,0.00426036},{-80,-68,0},{0,-68,0},{0,68,0},{-98,-68,0},{18,-53,0},{-80,0,0},{80,2,0},{18,68,0},{-60,0,9},{-100,0,9},{-80,14,9},{22,-4,5.6},{10,4,5.6},{-16,-16,11.2},{-14,6,11.2},{80,-70.5,1.35},{81,68,1.35}},spawns={{x=104.713,z=18.2934,yaw=3.14159},{x=70.3809,z=59.4202,yaw=4.71239},{x=61.7011,z=95.022,yaw=4.71239},{x=15.7037,z=80.4823,yaw=3.14159},{x=-20.3308,z=98.3138,yaw=1.5708},{x=-49.3725,z=74.9788,yaw=4.71239},{x=-108.354,z=71.8291,yaw=1.5708},{x=-98.1491,z=19.1509,yaw=1.5708},{x=-104.418,z=-18.9562,yaw=1.5708},{x=-92.0674,z=-62.0048,yaw=3.14159},{x=-60.3045,z=-98.3934,yaw=1.5708},{x=-15.9448,z=-67.5245,yaw=1.5708},{x=18.3289,z=-98.1267,yaw=1.5708},{x=49.4081,z=-69.928,yaw=4.71239},{x=111.433,z=-70.2068,yaw=0},{x=97.283,z=-14.4297,yaw=4.71239}},stunts={{{-40,19},{-28,19},{-6,19},{10,18},{24,4},{27,-14},{18,-19},{-6,-19},{-12,-8},{-20,-2},{-34,-2},{-60,-2},{-80,0}},{{-116,42},{-116,28},{-116,-18},{-98,-18},{-80,0},{-50,0},{-38,0}},{{-98,-34},{-98,-68},{-98,-102}},{{18,34},{18,68},{18,102}},{{34,-53},{0,-53},{-36,-53}}},spirals={},web={N={{-38,19,0},{-4,19,5.6},{8,17,5.6},{22,2,5.6},{27,-15,5.6},{20,-19,6},{-7,-19,11.2},{-12,-4,11.2},{-116,38,0},{-116,28,0},{-116,-18,9},{-100,-18,9},{-80,0,9},{-60,0,9},{-40,0,0},{38,-2,0}},J={{0,1},{1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{8,9},{9,10},{10,11},{11,12},{12,13},{13,14,1},{3,15,1}}}},range={solids={{k="wall",x=377.4,z=0,hx=0.6,hz=91.2,y0=0,a=5.4,b=5.4,yaw=0},{k="wall",x=420,z=-90.6,hx=42,hz=0.6,y0=0,a=5.4,b=5.4,yaw=0},{k="wall",x=462.6,z=0,hx=0.6,hz=91.2,y0=0,a=5.4,b=5.4,yaw=0},{k="wall",x=420,z=90.6,hx=42,hz=0.6,y0=0,a=8,b=8,yaw=0},{k="block",x=390,z=20,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=390,z=38,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=390,z=56,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=390,z=74,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=450,z=20,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=450,z=38,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=450,z=56,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="block",x=450,z=74,hx=0.7,hz=2.6,y0=0,a=1.3,b=1.3,yaw=0},{k="box2",x=400,z=70,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.5708},{k="box1",x=440,z=70,hx=1.3,hz=6.1,y0=0,a=2.7,b=2.7,yaw=1.5708}},rounds={{x=410.9,z=-58,r=0.35,y0=0,y1=5},{x=420.1,z=-58,r=0.35,y0=0,y1=5},{x=419.9,z=-43,r=0.35,y0=0,y1=5},{x=429.1,z=-43,r=0.35,y0=0,y1=5},{x=411.4,z=-28,r=0.35,y0=0,y1=5},{x=420.6,z=-28,r=0.35,y0=0,y1=5},{x=420,z=4,r=0.9,y0=0,y1=3}},pads={{"seek",420,22},{"heal",386,-60},{"armor",454,-60},{"fire",386,-42},{"ammo",454,-42},{"rail",386,-24},{"mine",454,-24},{"emp",386,-6},{"acid",454,-6},{"jav",386,12},{"bash",454,12},{"turbo",454,-76}},gates={{415.5,-58},{424.5,-43},{416,-28}},box={420,-13},pylon={420,4}}}

end

MOD.Vehicle=function(script)
--!native
--!optimize 2
-- The driving model, line for line from physics.js and drive.js: a body with six degrees of freedom on four sprung wheels, tyres that
-- slip both ways, clutch, gearbox and differentials, at 300 steps a second. The easy handling is in EASY.
-- Metres, kilograms, seconds. y is up, a car points along its own +z, and its left side is +x.
local Arena = require(script.Parent.Arena) :: any

local G, SUB, DT = 9.81, 5, 1 / 60
local h = DT / SUB
-- grip: how much harder the tyres hold. lean: how much cornering tips the car. hold: how firmly a slide is gathered up
local EASY = { grip = 1.42, lean = 0.35, hold = 3.4, spin = 2.6 }
local ASPHALT = { 1.08, 0.12, 0.145, 0.86, 0.012, 0, 31 }
local TUNE = { pf = 28, pr = 28, spring = 1.15, damp = 1.25, arbF = 1, arbR = 1, bias = 0.58, gear = 1, tc = 0.85 }
local BRK = 0.30

local abs, sqrt, sin, cos, atan, exp, max, min, pi = math.abs, math.sqrt, math.sin, math.cos, math.atan, math.exp, math.max, math.min, math.pi
local clamp, atan2, sign = math.clamp, math.atan2, math.sign
local vec, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local ground, normal = Arena.ground, Arena.normal
local UP = vec(0, 1, 0)

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function sstep(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function unit(v: vector): vector
	local l = mag(v)
	return if l > 0 then v / l else v
end
local function turn(v: vector, axis: vector, a: number): vector
	local c, s = cos(a), sin(a)
	return v * c + cross(axis, v) * s + axis * (dot(axis, v) * (1 - c))
end
-- Pacejka's Magic Formula, scaled so the peak sits at slip 1. k is what is left of the peak in a full slide
local function slipCurve(s: number, k: number): number
	local C = 2 - math.asin(k) * 0.63662
	local B, z = 1.95 / C, math.tan(1.5708 / C)
	local E = (B - z) / (B - atan(B))
	local x = B * s
	return sin(C * atan(x - E * (x - atan(x))))
end
local function pressureGrip(psi: number, opt: number): number
	return 1 - 0.13 * min(2.2, ((psi - opt) / 11) ^ 2)
end

type Wheel = { i: number, front: boolean, lx: number, lz: number, u: number, du: number, om: number, rot: number, sx: number, sy: number, Fz: number, st: number, slip: number, on: boolean, sl: number, F0: number, vx: number, vy: number }
type Event = { type: string, p: vector, n: vector, dv: number, o: any }

local Vehicle = {}
Vehicle.__index = Vehicle
Vehicle.DT = DT
Vehicle.EASY = EASY

local PAIR = { 2, 1, 4, 3 }

function Vehicle.new(spec: any, human: boolean): any
	local s = spec
	local m, L, B = s.mass, s.zF - s.zR, s.W * 2
	local zc = s.ra + (s.fa - s.ra) * s.wd
	local self: any = setmetatable({
		spec = s, human = human, zc = zc, align = if human then 0 else 0.5,
		pos = vec(0, 0, 0), v = vec(0, 0, 0), w = vec(0, 0, 0), -- centre of mass, speed, spin
		l = vec(1, 0, 0), u = UP, f = vec(0, 0, 1), -- which way its left, its roof and its nose point
		p = vec(0, 0, 0), -- where the model stands: on the ground, between the axles
		ctl = { throttle = 0, brake = 0, steer = 0, hand = 0 }, events = {} :: { Event }, obs = {},
		I = vec(m * (L * L + 1.2) / 12 * 0.92, m * (L * L + B * B) / 12, m * (B * B + 1.3) / 12 * 1.12),
		st = 0, turbo = false, left = 0, held = 0, pin = 0, tip = 0, holdT = 0, holdV = 0, tcv = 1,
	}, Vehicle)
	self.wheels = {}
	for i = 1, 4 do
		local front = i < 3
		self.wheels[i] = { i = i, front = front, lx = (if i % 2 == 0 then -1 else 1) * s.tr, lz = (if front then s.fa else s.ra) - zc, u = 0, du = 0, om = 0, rot = 0, sx = 0, sy = 0, Fz = 0, st = 0, slip = 0, on = false, sl = 0, F0 = m * G / 2 * (if front then s.wd else 1 - s.wd), vx = 0, vy = 0 }
	end
	local y0, y1, ym = s.sill - s.hcg, s.roof - s.hcg, 0.72 * s.roof - s.hcg
	local F1, R1 = max(s.zF, -0.04) - zc, min(s.zR, 0.04) - zc
	self.hull = {}
	for _, sx in { 1, -1 } do
		for _, q in { { s.W * 0.85, y0, F1 * 0.96 }, { s.W * 0.85, y0, R1 * 0.96 }, { s.W * 0.95, y0, 0 }, { s.rw, y1, s.at - zc }, { s.rw, y1, s.ct - zc }, { s.W * 0.9, ym, F1 * 0.93 }, { s.W * 0.9, ym, R1 * 0.93 } } do
			table.insert(self.hull, vec(sx * q[1], q[2], q[3]))
		end
	end
	self.hz, self.hc = (F1 - R1) / 2, (F1 + R1) / 2
	self:place(0, 0, 0, 0)
	return self
end

function Vehicle.out(self: any, v: vector): vector -- from the car's own directions to the world's
	return self.l * v.x + self.u * v.y + self.f * v.z
end
function Vehicle.into(self: any, v: vector): vector -- and back
	return vec(dot(self.l, v), dot(self.u, v), dot(self.f, v))
end

function Vehicle.place(self: any, x: number, z: number, yaw: number, y: number?)
	local Y = y or 3
	self.pos = vec(x, ground(x, z, Y + 0.3) + self.spec.hcg + 0.06, z)
	local nx, ny, nz = normal(x, z, Y)
	local n = vec(nx, ny, nz)
	self.l, self.u, self.f = vec(cos(yaw), 0, -sin(yaw)), UP, vec(sin(yaw), 0, cos(yaw))
	local ax = cross(UP, n)
	local sn = mag(ax)
	if sn > 1e-6 then
		local a = atan2(sn, ny)
		ax /= sn
		self.l, self.u, self.f = turn(self.l, ax, a), turn(self.u, ax, a), turn(self.f, ax, a)
	end
	self.v, self.w = vec(0, 0, 0), vec(0, 0, 0)
	self.eng, self.gear, self.shiftT, self.boost, self.rpm, self.thr, self.brk = 100, 1, 0, 0, 1000, 0, 0
	for _, w in self.wheels do
		w.u, w.du, w.om, w.sx, w.sy = 0, 0, 0, 0, 0
	end
	table.clear(self.events)
	self.tip, self.held, self.pin = 0, 0, 0
	self:sync()
end
function Vehicle.sync(self: any)
	self.p = self.pos - self:out(vec(0, self.spec.hcg, self.zc))
end
function Vehicle.yaw(self: any): number
	return atan2(self.f.x, self.f.z)
end
function Vehicle.vf(self: any): number
	return dot(self.f, self.v)
end
function Vehicle.grounded(self: any): boolean
	for _, w in self.wheels do
		if w.on then
			return true
		end
	end
	return false
end

-- Backing out with the wheels turned swings the nose into whatever it is leaning on, and the car sits there pinned. When the pedal is
-- down and nothing moves, straighten the wheels for a moment and give it a nudge the way it wants to go
function Vehicle.free(self: any)
	local c = self.ctl
	local g = if c.brake > 0.4 and self.gear < 1 then -1 elseif c.throttle > 0.4 then 1 else 0
	if self.pin > 0 then
		self.pin -= DT
	end
	local v = sqrt(self.v.x ^ 2 + self.v.z ^ 2)
	if g ~= 0 and v < 0.7 and self:grounded() and c.hand <= 0.5 then
		self.held += DT
		if self.held > 0.22 then
			self.pin, self.held = 0.7, 0
		end
	else
		self.held = max(0, self.held - DT * 2)
	end
	if self.pin > 0 and g ~= 0 and v < 3 then
		self.v += self.f * (g * 5 * DT)
	end
end

-- fixed steps of a sixtieth, whatever the frame rate
function Vehicle.run(self: any, dt: number)
	self.left = min(self.left + dt, 0.1)
	while self.left >= DT - 1e-6 do
		self.left -= DT
		if self.pos.y > 17 and self.v.y > 0 then
			self.v = vec(self.v.x, self.v.y * 0.8, self.v.z)
		end
		self:free()
		local st = self.ctl.steer
		if self.pin > 0 then
			self.ctl.steer = st * 0.12
		end
		self:step()
		self.ctl.steer = st
		if self.tip > 1.6 or self.pos.y < -15 then
			self:place(self.pos.x, self.pos.z, self:yaw(), self.pos.y + 1)
		end
	end
	self:sync()
end

function Vehicle.step(self: any)
	local s, c = self.spec, self.ctl
	Arena.obstaclesNear(self.pos.x, self.pos.z, 4.5, self.obs)
	local f, l = self.f, self.l
	local vf, spd, yr = dot(f, self.v), mag(self.v), self.w.y
	-- steering: caster pulls a bot's wheels toward the direction of travel. The player gets exactly what they ask for
	local beta = if vf > 3 then atan2(dot(l, self.v) + yr * (s.fa - self.zc), max(vf, 1)) else 0
	local al = self.align * sstep(3, 12, vf)
	local lim = if self.human then lerp(0.62, 0.27, sstep(5, 36, spd)) else lerp(0.62, 0.3, sstep(5, 30, spd))
	local tgt = clamp(beta * al + c.steer * lim, -0.68, 0.68)
	self.st += clamp(tgt - self.st, -4.5 * DT, 4.5 * DT)
	-- reverse and gears
	local th, br = c.throttle, c.brake
	if self.gear == -1 then
		if th > 0.1 and vf > -1 then
			self.gear = 1
		end
		th, br = br, th
	elseif br > 0.1 and vf < 0.6 and th < 0.1 then
		self.gear = -1
		th, br = br, 0
	end
	-- traction control trims the throttle once the driven tyres pass their peak
	local ws = self.wheels
	local sl = 0
	for i = 1, 4 do
		sl = max(sl, if ws[i].on then ws[i].sl else 0)
	end
	local cutTo = if c.hand > 0.5 or vf < 2 then 1 else 1 - TUNE.tc * clamp((sl - 1.2) * 1.3, 0, 0.9)
	self.tcv = lerp(self.tcv, cutTo, if cutTo < self.tcv then 0.6 else 0.12)
	th *= if self.gear > 0 then self.tcv else 1
	self.thr, self.brk = th, br
	local gr = (if self.gear == -1 then -3.3 else s.gears[self.gear]) * s.fin * TUNE.gear
	self.shiftT = max(0, self.shiftT - DT)
	local red = s.red / 9.549
	if self.gear > 0 and self.shiftT == 0 then
		local ew = abs(vf) / s.R * gr
		local on, spin = false, -math.huge
		for i = 1, 4 do
			on = on or ws[i].on
			spin = max(spin, ws[i].om)
		end
		local slipping = spin * gr
		self.holdT = max(0, self.holdT - DT)
		if (ew > red * 0.93 or slipping > red * 0.97 and ew > red * 0.55) and self.gear < #s.gears and on then
			self:shift(1)
			self.holdT, self.holdV = 1.4, vf
		elseif self.gear > 1 and (self.holdT == 0 or vf < self.holdV * 0.8) then
			local e2 = ew * s.gears[self.gear - 1] / s.gears[self.gear]
			if e2 < red * (0.52 + 0.3 * th) then
				self:shift(-1)
			end
		end
	end
	if self.boost < th then
		self.boost += DT * (if s.lag > 0 then 0.9 / s.lag * 0.9 else 4) * clamp(self.eng / red * 1.6 - 0.3, if self.gear == 1 then 0.8 else 0.05, 1)
	else
		self.boost = max(th * 0.5, self.boost - DT * 2.5)
	end
	self.boost = clamp(self.boost, 0, 1)
	self:steady(vf)
	for _ = 1, SUB do
		self:sub(th, br, gr, red)
	end
	self.rpm = self.eng * 9.549
	if self.pos.x ~= self.pos.x or self.v.x ~= self.v.x or self.f.x ~= self.f.x then
		self:place(0, 0, 0, 5)
	end
end

function Vehicle.shift(self: any, d: number)
	local g = self.gear + d
	if self.shiftT > 0 or g < 1 or g > #self.spec.gears then
		return
	end
	self.gear, self.shiftT = g, 0.16
end

-- Catches a slide you did not ask for: sideways speed is turned back into forward speed, and a spin is slowed. Off with the handbrake on
function Vehicle.steady(self: any, vf: number)
	local on = 0
	for _, w in self.wheels do
		on += if w.on then 1 else 0
	end
	local l, u, f, c = self.l, self.u, self.f, self.ctl
	if on > 1 and u.y > 0.5 then
		if c.hand < 0.5 then
			local vs = dot(l, self.v)
			local lose = vs * (1 - exp(-EASY.hold * DT * sstep(1, 6, abs(vs))))
			self.v -= l * lose
			if vf > 4 then
				self.v += f * (abs(lose) * 0.5)
			end
			local want = self.st * clamp(vf * 0.30, -2.1, 2.1)
			local over = self.w.y - want
			if abs(self.w.y) > abs(want) or over * want < 0 then
				self.w -= vec(0, over * (1 - exp(-EASY.spin * DT)), 0)
			end
		end
		self.tip = 0
	else
		-- in the air, or on its side: roll back onto the wheels
		local k = if on > 0 then 0 else 1
		self.w += cross(u, UP) * ((3.2 * k + (if u.y < 0.35 then 9 else 0)) * DT)
		self.w *= 1 - 1.1 * DT
		self.w += vec(0, c.steer * 1.5 * k * DT, 0)
		self.tip = if u.y < 0.35 then self.tip + DT else 0
	end
	-- hills: the engine carries most of the climb, so nothing stalls half way up a ramp
	if on > 1 and f.y > 0.05 and c.throttle > 0.15 and c.brake < 0.1 then
		self.v += f * (G * f.y * 0.8 * min(1, c.throttle * 2) * DT)
	end
	if self.turbo and vf > -2 and on > 0 then
		self.v += f * (15 * DT * clamp(1.35 - vf / (self.spec.vmax + 14), 0, 1))
	end
end

function Vehicle.sub(self: any, th: number, br: number, gr: number, red: number)
	local s, ws, m = self.spec, self.wheels, self.spec.mass
	local up, l0, f0 = self.u, self.l, self.f
	local F, TQ = vec(0, -m * G, 0), vec(0, 0, 0)
	local v = mag(self.v)
	-- air
	F -= self.v * (0.6 * s.Cd * v) + up * (0.6 * s.Cl * 2 * v * v)
	-- engine and clutch
	local rr = clamp(self.eng / red, 0, 1.1)
	local turbo = if s.lag > 0 then lerp(0.38, 1, self.boost) else 1
	local cut = if self.eng > red * 0.995 or self.shiftT > 0 then 0 else 1
	local Te = th * cut * s.T * turbo * (1 - 0.55 * ((rr - 0.62) / 0.62) ^ 2)
	Te -= (1 - th * cut) * (14 + s.T * 0.13 * rr)
	if self.eng < 95 then
		Te += (95 - self.eng) * 8
	end
	local Ie = 0.16
	self.eng += Te / Ie * h
	local fs = s.fs
	local af, ar = (ws[1].om + ws[2].om) / 2, (ws[3].om + ws[4].om) / 2
	local wd = fs * af + (1 - fs) * ar
	local Iw = if m < 800 then 0.85 else 1.25
	local Ng, nd = wd * gr, 4
	-- off the line the clutch slips and holds the engine up in its power band
	local cap = s.T * 1.9 * (if self.shiftT > 0 then 0 else 1) * (if s.lag > 0 and th > 0.5 and gr > 0 and self.gear == 1 and Ng < 0.44 * red then clamp((self.eng - 0.36 * red) / (0.12 * red), 0, 1) else clamp((self.eng - (if th > 0.05 then 88 else 104)) / 90, 0, 1))
	local hand = self.ctl.hand
	if hand > 0.5 and fs < 1 then
		cap *= 0.12
	end
	local Tc = clamp((self.eng - Ng) / ((1 / Ie + gr * gr / (Iw * nd)) * h) * 0.6, -cap, cap)
	self.eng = max(self.eng - Tc / Ie * h, 60)
	local Td, lk = Tc * gr * 0.92, s.lock
	local d1, d2, d3, d4 = Td * fs / 2, Td * fs / 2, Td * (1 - fs) / 2, Td * (1 - fs) / 2
	local kv = 70 * min(1, Iw)
	if fs > 0 then
		local q = clamp((ws[1].om - ws[2].om) * kv, -lk * 900, lk * 900)
		d1 -= q
		d2 += q
	end
	if fs < 1 then
		local q = clamp((ws[3].om - ws[4].om) * kv, -lk * 1300, lk * 1300)
		d3 -= q
		d4 += q
	end
	if fs > 0 and fs < 1 and hand < 0.5 then
		-- the centre differential opens under braking so the car can turn in
		local open = 1 - 0.75 * clamp(br * 2.5, 0, 1) * (if th < 0.1 then 1 else 0.3)
		local q = clamp((af - ar) * kv * open, -lk * 1400 * open, lk * 1400 * open)
		d1 -= q / 2
		d2 -= q / 2
		d3 += q / 2
		d4 += q / 2
	end
	local R = s.R
	for i = 1, 4 do
		local w = ws[i]
		local a = if w.front then 1 else 2
		local psi = if w.front then TUNE.pf else TUNE.pr
		local t1 = l0 * w.lx + up * (R - s.hcg + w.u) + f0 * w.lz -- to the hub
		local cp = self.pos + t1
		local st = if w.front then self.st else 0
		w.st = st
		local t2 = l0 * sin(st) + f0 * cos(st)
		local nx, ny, nz = normal(cp.x, cp.z, cp.y)
		local n = vec(nx, ny, nz)
		-- the tyre envelopes bumps: take the highest of three samples along the tread
		local Y = cp.y + 0.3
		local gy = ground(cp.x, cp.z, Y)
		local e = 0.16
		local dy = R - sqrt(R * R - e * e)
		gy = max(gy, ground(cp.x + t2.x * e, cp.z + t2.z * e, Y) - dy, ground(cp.x - t2.x * e, cp.z - t2.z * e, Y) - dy)
		local pen = (gy - cp.y) * ny + R
		local Fz = 0
		local r = t1 - n * (R - clamp(pen, 0, 0.1))
		local vc = cross(self.w, r) + self.v
		if pen > 0 and up.y > -0.2 then
			local kt = 1e5 + psi * 4600
			local rate = -(dot(vc, n) + w.du * dot(up, n))
			Fz = clamp(kt * min(pen, 0.09) + (if pen > 0.09 then (pen - 0.09) * 7e5 else 0) + 1300 * rate, 0, w.F0 * 7)
		end
		-- spring, damper, bump stop, anti-roll bar
		local o, K, tr = ws[PAIR[i]], s.k[a] * TUNE.spring, s.trav[a]
		local Fs = w.F0 + K * w.u + (if w.du > 0 then 0.75 else 1.15) * s.c[a] * TUNE.damp * w.du + s.arb[a] * (w.u - o.u)
		local hi = tr * 0.62
		if w.u > hi then
			Fs += (w.u - hi) * 2.4e5 + max(0, w.du) * 2500
		end
		Fs = clamp(Fs, 0, w.F0 * 8)
		w.du += (Fz - Fs) / (if m < 800 then 24 else 36) * h
		w.u += w.du * h
		if w.u < -tr then
			w.u = -tr
			w.du = max(w.du, 0)
		end
		if w.u > tr then
			w.u = tr
			w.du = min(w.du, 0)
		end
		if Fz > 0 or w.u > -tr then
			F += up * Fs
			TQ += cross(t1, up) * Fs
		end
		w.Fz = Fz
		w.on = Fz > 0
		local Fx, Fy = 0, 0
		if w.on then
			local S1, S2, S3, S4, S5, S7 = ASPHALT[1], ASPHALT[2], ASPHALT[3], ASPHALT[4], ASPHALT[5], ASPHALT[7]
			S1 *= 1.24 * (if w.front then 1 else 1.10)
			S3 *= 0.88
			S4 = lerp(S4, 1, 0.8)
			S5 *= 0.8
			local loose = not w.front and hand > 0.5
			S1 *= if loose then 0.82 else EASY.grip * (if w.front then 1 else 1.10)
			S4 = max(S4, 0.97)
			t2 = unit(t2 - n * dot(t2, n))
			local side = cross(n, t2)
			local vx, vy = dot(vc, t2), dot(vc, side)
			local soft = 1 + (28 - psi) * 0.018
			local sig = 0.28 * soft
			w.sx = clamp((w.sx + h * (w.om * R - vx) / sig) / (1 + h * abs(vx) / sig), -3, 3)
			w.sy = clamp((w.sy - h * vy / sig) / (1 + h * abs(vx) / sig), -2, 2)
			local kx, ky = w.sx / (S2 * sqrt(soft)), w.sy / (S3 * soft)
			local sl = sqrt(kx * kx + ky * ky) + 1e-6
			local load = 1 - 0.12 * (Fz / w.F0 - 1)
			local grip = S1 * pressureGrip(psi, S7) * clamp(load, 0.6, 1.12) * (if gy < -0.05 then 0.8 else 1)
			local Fm = grip * Fz * slipCurve(sl, S4)
			Fx, Fy = Fm * kx / sl, Fm * ky / sl
			if br > 0.05 and Fx * vx < 0 then
				Fx *= 1 + br * BRK
			end
			w.sl = sl
			w.slip = sqrt((w.om * R - vx) ^ 2 + vy * vy)
			w.vx, w.vy = vx, vy
			local low = 1 - sstep(0.3, 2.5, abs(vx) + abs(vy))
			Fy -= low * clamp(vy * 4000, -Fz * 0.4, Fz * 0.4)
			if low > 0 and th < 0.05 and abs(w.om * R) < 1 then
				Fx -= low * clamp(vx * 2500, -Fz * 0.12, Fz * 0.12)
			end
			local drag = S5 * (1 + (24 - min(psi, 24)) * 0.02) * Fz * clamp(vx, -1, 1)
			F += t2 * (Fx - drag) + side * Fy
			-- sideways load enters a little above the contact patch
			local at = r + up * 0.1
			TQ += cross(at, t2) * (Fx - drag)
			at += up * max(0.2, (s.hcg - 0.1) * (1 - EASY.lean))
			TQ += cross(at, side) * Fy
			if gy < 0 then
				F -= vc * (min(-gy, 0.9) * m * 0.022 * (1 + mag(vc) * 0.35))
			end
		else
			w.sx *= 0.98
			w.sy *= 0.98
			w.sl, w.slip = 0, 0
		end
		-- wheel spin
		local dT = if i == 1 then d1 elseif i == 2 then d2 elseif i == 3 then d3 else d4
		w.om += (dT - Fx * R) / Iw * h
		local Tb = br * (if w.front then TUNE.bias else 1 - TUNE.bias) * m * G * R * 4.2 / 2
		if w.on and abs(w.vx) > 2.5 then
			-- holds each tyre right at its peak
			local over = -w.sx * sign(w.vx) / ASPHALT[2]
			Tb *= clamp(1 - (over - 0.8) * 2.6, 0.04, 1)
		end
		if not w.front then
			Tb += hand * m * G * R * 0.55
		end
		local dw = Tb / Iw * h
		w.om = if abs(w.om) < dw then 0 else w.om - sign(w.om) * dw
		w.rot += w.om * h
	end
	-- move
	self.v += F * (h / m)
	local t = self:into(TQ)
	self.w += self:out(vec(t.x * h / self.I.x, t.y * h / self.I.y, t.z * h / self.I.z))
	self.w *= 1 - 0.05 * h
	local wl = mag(self.w)
	if wl > 12 then
		self.w *= 12 / wl
		wl = 12
	end
	self.pos += self.v * h
	if wl > 1e-6 then
		local ax = self.w / wl
		local fw = unit(turn(self.f, ax, wl * h))
		local uu = turn(self.u, ax, wl * h)
		local le = unit(cross(uu, fw))
		self.f, self.l, self.u = fw, le, cross(fw, le)
	end
	self:contacts()
end

local function invMass(B: any, rr: vector, d: vector): number
	local c = B:into(cross(rr, d))
	return 1 / B.spec.mass + c.x * c.x / B.I.x + c.y * c.y / B.I.y + c.z * c.z / B.I.z
end
-- p: a point in the world. nn: which way out, toward this car. Returns how fast they closed
function Vehicle.impulse(self: any, p: vector, nn: vector, e: number, mu: number, other: any?): number
	local r = p - self.pos
	local vc = cross(self.w, r) + self.v
	local ro = vec(0, 0, 0)
	if other then
		ro = p - other.pos
		vc -= cross(other.w, ro) + other.v
	end
	local vn = dot(vc, nn)
	if vn >= 0 then
		return 0
	end
	local k = invMass(self, r, nn)
	if other then
		k += invMass(other, ro, nn)
	end
	local j = -(1 + e) * vn / k
	self:kick(r, nn, j)
	if other then
		other:kick(ro, nn, -j)
	end
	local tan = vc - nn * vn
	local tl = mag(tan)
	if tl > 0.01 then
		tan /= -tl
		local kt = invMass(self, r, tan)
		if other then
			kt += invMass(other, ro, tan)
		end
		local jt = min(mu * j, tl / kt)
		self:kick(r, tan, jt)
		if other then
			other:kick(ro, tan, -jt)
		end
	end
	return -vn
end
function Vehicle.kick(self: any, rr: vector, d: vector, j: number)
	self.v += d * (j / self.spec.mass)
	local t = self:into(cross(rr, d) * j)
	self.w += self:out(vec(t.x / self.I.x, t.y / self.I.y, t.z / self.I.z))
end
function Vehicle.hit(self: any, p: vector, nn: vector, dv: number, kind: string, o: any)
	if dv >= 1.2 then
		table.insert(self.events, { type = kind, p = p, n = nn, dv = dv, o = o })
	end
end

type Rect = { x: number, z: number, yaw: number, hx: number, hz: number }
-- two turned rectangles. Returns depth, the way out of B toward A, and the middle of where they touch
local function sat(A: Rect, B: Rect): (number?, number, number, number, number)
	local ca, sa, cb, sb = cos(A.yaw), sin(A.yaw), cos(B.yaw), sin(B.yaw)
	local dx, dz = A.x - B.x, A.z - B.z
	local best, bx, bz = 1e9, 0, 0
	for i = 1, 4 do
		local x, z
		if i == 1 then
			x, z = ca, -sa
		elseif i == 2 then
			x, z = sa, ca
		elseif i == 3 then
			x, z = cb, -sb
		else
			x, z = sb, cb
		end
		local D = dx * x + dz * z
		local o = abs(ca * x - sa * z) * A.hx + abs(sa * x + ca * z) * A.hz + abs(cb * x - sb * z) * B.hx + abs(sb * x + cb * z) * B.hz - abs(D)
		if o <= 0 then
			return nil, 0, 0, 0, 0
		end
		if o < best then
			local g = if D < 0 then -1 else 1
			best, bx, bz = o, x * g, z * g
		end
	end
	local px, pz, k = 0, 0, 0
	local function inside(P: Rect, cp: number, sp: number, Q: Rect, cq: number, sq: number)
		for u = -1, 1, 2 do
			for v = -1, 1, 2 do
				local x, z = P.x + cp * u * P.hx + sp * v * P.hz, P.z - sp * u * P.hx + cp * v * P.hz
				local ex, ez = x - Q.x, z - Q.z
				if abs(ex * cq - ez * sq) <= Q.hx + 0.02 and abs(ex * sq + ez * cq) <= Q.hz + 0.02 then
					px += x
					pz += z
					k += 1
				end
			end
		end
	end
	inside(A, ca, sa, B, cb, sb)
	inside(B, cb, sb, A, ca, sa)
	if k == 0 then
		px, pz, k = (A.x + B.x) / 2, (A.z + B.z) / 2, 1
	end
	return best, bx, bz, px / k, pz / k
end

function Vehicle.smash(self: any, o: any, p: vector, nn: vector): boolean
	local a = p - self.pos
	local vn = -dot(cross(self.w, a) + self.v, nn)
	if vn < o.brk then
		return false
	end
	o.barrel.gone = 24
	self:kick(a, nn, 1100 * o.loss * 0.6)
	self:hit(p, nn, max(1.2, o.loss * 1.7), "barrel", o)
	return true
end

function Vehicle.contacts(self: any)
	-- body against ground
	for _, hp in self.hull do
		local q = self:out(hp) + self.pos
		local g = ground(q.x, q.z, q.y + 0.25)
		if q.y < g then
			local nx, ny, nz = normal(q.x, q.z, q.y)
			local nn = vec(nx, ny, nz)
			local dv = self:impulse(q, nn, 0.08, 0.42)
			self.pos += nn * min((g - q.y) * 0.25, 0.04)
			self:hit(q, nn, if dv > 1.2 then dv * 0.7 else 0, "ground")
		end
	end
	if #self.obs == 0 then
		return
	end
	local yaw = self:yaw()
	local c, s, sp = cos(yaw), sin(yaw), self.spec
	local y0 = self.pos.y - sp.hcg + 0.2
	local y1 = y0 + sp.roof - 0.3
	for _, o in self.obs do
		if o.y0 > y1 or o.y1 < y0 or (o.barrel and o.barrel.gone > 0) then
			continue
		end
		if o.box then
			local ax_, az_ = self.pos.x + s * self.hc, self.pos.z + c * self.hc
			local d, nx, nz, px, pz = sat({ x = ax_, z = az_, yaw = yaw, hx = sp.W, hz = self.hz }, o)
			if not d then
				continue
			end
			if o.rail then
				-- slide along rails, never snag on a joint
				local ax, az = cos(o.yaw), -sin(o.yaw)
				local D = (ax_ - o.x) * ax + (az_ - o.z) * az
				local cs, sn = abs(cos(yaw - o.yaw)), abs(sin(yaw - o.yaw))
				d = min(0.5, cs * sp.W + sn * self.hz + o.hx - abs(D))
				if d <= 0 then
					continue
				end
				local g = if D < 0 then -1 else 1
				nx, nz = ax * g, az * g
			end
			local p, nn = vec(px, self.pos.y - 0.05, pz), vec(nx, 0, nz)
			self.pos += nn * (d * 0.6)
			self:hit(p, nn, self:impulse(p, nn, 0.12, if o.rail then 0.12 else 0.4) * (if o.rail then 0.6 else 1), "wall", o)
		else
			local dx, dz = o.x - self.pos.x, o.z - self.pos.z
			local lx, lz = c * dx - s * dz, s * dx + c * dz - self.hc
			local qx, qz = clamp(lx, -sp.W, sp.W), clamp(lz, -self.hz, self.hz)
			local ex, ez = qx - lx, qz - lz
			local d, pen = sqrt(ex * ex + ez * ez), 0
			if d >= o.r then
				continue
			end
			if d < 1e-4 then
				local a, b = sp.W - abs(lx), self.hz - abs(lz)
				if a < b then
					ex, ez, pen = -sign(lx), 0, a + o.r
				else
					ex, ez, pen = 0, -sign(lz), b + o.r
				end
			else
				ex /= d
				ez /= d
				pen = o.r - d
			end
			local nn = vec(c * ex + s * ez, 0, -s * ex + c * ez)
			local wz = qz + self.hc
			local p = vec(self.pos.x + c * qx + s * wz, self.pos.y - 0.08, self.pos.z - s * qx + c * wz)
			if o.brk and self:smash(o, p, nn) then
				continue
			end
			self.pos += nn * (pen * 0.6)
			self:hit(p, nn, self:impulse(p, nn, 0.1, 0.3), "pole", o)
		end
	end
end

-- two cars. Returns how hard they met
function Vehicle.bump(a: any, b: any): number
	local function rect(q: any): Rect
		local y = q:yaw()
		return { x = q.pos.x + sin(y) * q.hc, z = q.pos.z + cos(y) * q.hc, yaw = y, hx = q.spec.W, hz = q.hz }
	end
	local A, B = rect(a), rect(b)
	if (A.x - B.x) ^ 2 + (A.z - B.z) ^ 2 > 30 or abs(a.pos.y - b.pos.y) > 1.3 then
		return 0
	end
	local d, nx, nz, px, pz = sat(A, B)
	if not d then
		return 0
	end
	local p, nn = vec(px, (a.pos.y + b.pos.y) / 2, pz), vec(nx, 0, nz)
	a.pos += nn * (d * 0.45)
	b.pos -= nn * (d * 0.45)
	local dv = a:impulse(p, nn, 0.15, 0.3, b)
	a:hit(p, nn, dv * 0.6, "car")
	b:hit(p, -nn, dv * 0.6, "car")
	return dv
end

return Vehicle

end

MOD.CarSpecs=function(script)
-- The vehicles: weights, springs, gears, sizes, and where guns, pods and pipes are. Made from cars.js
return {order={"ironwake","tensile","sharkbite","lastfare","scorpion","warhorse","frostbite","crusher","deadweight","marrow"},ironwake={name="Ironwake",driver="Cass Verrill",kind="Muscle",line="Built for one straight road. Still looking for it.",voice="corvo",special="Rocket ram",tell="Two seconds of rocket thrust. Hit someone with it.",act="ram",hp=330,red=7200,arb={16000,13000},trav={0.15,0.16},wd=0.55,Cl=0.7,k={39000,37000},c={3600,3400},mass=1650,hcg=0.46,T=820,gears={2.9,2.05,1.55,1.2,1},fin=4.3,fs=0.38,lock=0.8,lag=0.3,Cd=0.95,vmax=43,W=0.97,tr=0.84,fa=1.42,ra=-1.42,R=0.375,Rr=0.395,rw=0.13,roof=1.36,zF=2.42,zR=-2.44,sill=0.26,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#2b2a2f","#a92c1b","#6f6c69"},trr=0.83,trf=0.84,guns={{at={0.46,1.062,2.1},tu=0},{at={-0.46,1.062,2.1},tu=0}},exhaust={{1.015,0.235,-0.78,0.129,0.043,-0.991,0.053},{-1.015,0.235,-0.78,-0.129,0.043,-0.991,0.053}},pods={{0.36,1.475,-0.03,0,0,0,1},{-0.36,1.475,-0.03,0,0,0,1}},box={{-1.069,0.121,-2.538},{1.069,1.751,2.9}}},tensile={name="Tensile",driver="Ito Marsh",kind="Tuner",line="Everything bolted on. Nothing left out.",voice="hakone",special="Rocket swarm",tell="Eight small rockets that split up and hunt.",act="swarm",hp=308,red=8200,arb={16000,13000},trav={0.15,0.16},wd=0.55,Cl=0.7,k={39000,37000},c={3600,3400},mass=1400,hcg=0.45,T=680,gears={2.9,2,1.48,1.16,0.94,0.78},fin=4.1,fs=0.36,lock=0.85,lag=0.3,Cd=0.84,vmax=45,W=0.95,tr=0.83,fa=1.3,ra=-1.3,R=0.345,Rr=0.35,rw=0.13,roof=1.29,zF=2.1,zR=-2.1,sill=0.2,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#1f86a8","#2c2e35","#e8762a"},trr=0.83,trf=0.83,guns={{at={0.985,0.86,1.54},tu=0,spin={0.985,0.86,1.14}},{at={-0.985,0.86,1.54},tu=0,spin={-0.985,0.86,1.14}}},exhaust={{0.53,0.325,-2.17,0.045,0.068,-0.997,0.062},{-0.53,0.325,-2.17,-0.045,0.068,-0.997,0.062}},pods={{-0.15,1.378,0.16,0,0,0,1},{-0.05,1.378,0.16,0,0,0,1},{0.05,1.378,0.16,0,0,0,1},{0.15,1.378,0.16,0,0,0,1}},box={{-1.058,0.133,-2.221},{1.058,1.692,2.26}}},sharkbite={name="Sharkbite",driver="Lena Quill",kind="Supercar",line="If you can hear it, it already passed.",voice="hakone",special="Bite",tell="A burst of speed. Whatever you hit is torn up, and you are patched up.",act="bite",hp=288,red=8600,arb={16000,13000},trav={0.15,0.16},wd=0.55,Cl=0.7,k={39000,37000},c={3600,3400},mass=1350,hcg=0.4,T=740,gears={2.9,2,1.5,1.18,0.96,0.8},fin=3.9,fs=0.32,lock=0.8,lag=0.25,Cd=0.78,vmax=48,W=1,tr=0.86,fa=1.32,ra=-1.24,R=0.335,Rr=0.36,rw=0.13,roof=1.12,zF=2.26,zR=-2.12,sill=0.17,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#868b95","#2c2d34","#d6281f"},trr=0.86,trf=0.86,guns={{at={0.385,0.545,2.06},tu=0,spin={0.385,0.545,1.72}},{at={-0.385,0.545,2.06},tu=0,spin={-0.385,0.545,1.72}}},exhaust={{0.1,0.425,-2.17,0,0.029,-1,0.054},{-0.1,0.425,-2.17,0,0.029,-1,0.054},{0.235,0.425,-2.17,0,0.029,-1,0.054},{-0.235,0.425,-2.17,0,0.029,-1,0.054}},pods={{0.52,1.145,-0.36,0,0,0.04,0.999},{-0.52,1.145,-0.36,0,0,0.04,0.999}},box={{-1.03,0.13,-2.242},{1.03,1.332,2.44}}},lastfare={name="Last Fare",driver="Moe Pasternak",kind="Taxi",line="The meter is running. You should be too.",voice="corvo",special="Oil slick",tell="Four seconds of oil out of the back. Anyone who follows you spins.",act="oil",hp=368,red=6400,arb={16000,13000},trav={0.15,0.16},wd=0.55,Cl=0.7,k={39000,37000},c={3600,3400},mass=1850,hcg=0.5,T=800,gears={3,2.05,1.5,1.18,0.96},fin=4.3,fs=0.4,lock=0.9,lag=0.25,Cd=1,vmax=41,W=0.96,tr=0.82,fa=1.46,ra=-1.46,R=0.36,Rr=0.36,rw=0.13,roof=1.44,zF=2.56,zR=-2.62,sill=0.27,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#e6a319","#1d1c1f","#ece7da"},trr=0.82,trf=0.82,guns={{at={0.44,1.086,2.238},tu=0},{at={-0.44,1.086,2.238},tu=0},{at={0,1.635,0.62},tu=1,spin={0,1.635,0.2}}},exhaust={{1,0.22,-0.84,0.113,0.045,-0.993,0.054},{-1,0.22,-0.84,-0.113,0.045,-0.993,0.054}},pods={},tu={0,1.48,-0.18},box={{-1.07,0.162,-2.738},{1.07,1.741,2.929}}},scorpion={name="Scorpion",driver="Sgt. Abara",kind="Recon",line="Seen you for the last six minutes.",voice="trophy",special="Artillery",tell="Six shells on whoever is in front of you.",act="artillery",hp=378,red=6200,arb={26000,13000},trav={0.26,0.28},wd=0.55,Cl=0.2,k={46000,44000},c={6000,5800},mass=2500,hcg=0.72,T=1350,gears={3.3,2.2,1.6,1.22,0.98,0.8},fin=4.6,fs=0.48,lock=0.95,lag=0.2,Cd=1.4,vmax=40,W=1.04,tr=0.88,fa=1.55,ra=-1.55,R=0.5,Rr=0.5,rw=0.13,roof=1.96,zF=2.42,zR=-2.46,sill=0.55,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#b08d5f","#6d5638","#4b4538"},trr=0.88,trf=0.88,guns={{at={0,2.25,1},tu=1}},exhaust={{0.8,0.45,-2.6,0.225,-0.037,-0.974,0.059},{-0.8,0.45,-2.6,-0.225,-0.037,-0.974,0.059}},pods={{-0.3,2.24,0.13,1,0,0,1}},tu={0,2,-0.24},box={{-1.212,0.23,-2.646},{1.212,2.341,2.646}}},warhorse={name="Warhorse",driver="June Halloran",kind="Pickup",line="Hauls feed on weekdays.",voice="trophy",special="Overdrive",tell="Six seconds of blast rounds, and the guns cannot overheat.",act="over",hp=388,red=6000,arb={26000,13000},trav={0.26,0.28},wd=0.55,Cl=0.2,k={46000,44000},c={6000,5800},mass=2700,hcg=0.74,T=1450,gears={3.3,2.2,1.6,1.22,0.98,0.8},fin=4.6,fs=0.45,lock=0.95,lag=0.2,Cd=1.5,vmax=39,W=1,tr=0.86,fa=1.78,ra=-1.66,R=0.47,Rr=0.47,rw=0.13,roof=1.98,zF=2.62,zR=-2.78,sill=0.55,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#6a6f42","#97845a","#3c4030"},trr=0.86,trf=0.86,guns={{at={0.115,2.214,-0.696},tu=1},{at={-0.115,2.214,-0.696},tu=1}},exhaust={{0.86,0.47,-2.82,0.406,-0.034,-0.913,0.065},{-0.86,0.47,-2.82,-0.406,-0.034,-0.913,0.065}},pods={},tu={0,1.92,-1.86},box={{-1.204,0.131,-3.036},{1.204,2.801,3.325}}},frostbite={name="Frostbite Express",driver="Walt Imber",kind="Delivery",line="Keep frozen. No refunds.",voice="trophy",special="Cold front",tell="Freezes everyone close to you. They crawl for a few seconds.",act="freeze",hp=405,red=5200,arb={66000,24000},trav={0.22,0.24},wd=0.55,Cl=0.2,k={88000,86000},c={10800,10600},mass=3300,hcg=0.8,T=2600,gears={3.1,2,1.4,1.05,0.85},fin=4.3,fs=0.45,lock=0.95,lag=0.1,Cd=1.8,vmax=36,W=1.06,tr=0.86,fa=1.62,ra=-1.52,R=0.44,Rr=0.44,rw=0.13,roof=2.62,zF=2.54,zR=-2.6,sill=0.5,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#ded4bd","#3f8f93","#b8392a"},trr=0.88,trf=0.86,guns={{at={0.13,2.86,1.325},tu=1},{at={-0.13,2.86,1.325},tu=1}},exhaust={{-1.15,2.76,0.52,-0.128,0.899,-0.418,0.065},{1.15,2.76,0.52,0.128,0.899,-0.418,0.065}},pods={{0.5,2.94,0.55,1,0,0,1},{-0.5,2.94,0.55,1,0,0,1},{0.5,2.8,0.55,1,0,0,1},{-0.5,2.8,0.55,1,0,0,1}},tu={0,2.68,0.18},box={{-1.306,0.23,-2.866},{1.306,3.571,2.96}}},crusher={name="Crusher 88",driver="Big Teodor",kind="Wrecker",line="You called for a tow.",voice="titan",special="Tow hook",tell="Hooks the car in front of you, yanks it in and wrecks its week.",act="hook",hp=388,red=4000,arb={66000,24000},trav={0.22,0.24},wd=0.55,Cl=0.2,k={88000,86000},c={10800,10600},mass=3800,hcg=0.84,T=4600,gears={3.1,2,1.4,1.05,0.85},fin=3.9,fs=0.5,lock=0.95,lag=0,Cd=1.9,vmax=35,W=1.1,tr=0.88,fa=1.98,ra=-1.82,R=0.52,Rr=0.52,rw=0.13,roof=2.42,zF=2.98,zR=-2.9,sill=0.6,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#d9921b","#35332f","#1c1b1d"},trr=0.9,trf=0.88,guns={{at={0.52,2.573,0.2},tu=0},{at={-0.52,2.573,0.2},tu=0}},exhaust={{1.02,2.86,-0.76,0,0.905,-0.424,0.066},{-1.02,2.86,-0.76,0,0.905,-0.424,0.066}},pods={},box={{-1.311,0.239,-3.223},{1.311,3.471,3.247}}},deadweight={name="Deadweight",driver="Mother Kessler",kind="Semi",line="Does not stop. Has not been asked twice.",voice="titan",special="Air horn",tell="A shockwave that throws everything near you.",act="scream",hp=408,red=3800,arb={66000,24000},trav={0.22,0.24},wd=0.55,Cl=0.2,k={88000,86000},c={10800,10600},mass=4800,hcg=0.88,T=6200,gears={3.1,2,1.4,1.05,0.85},fin=3.9,fs=0.45,lock=1,lag=0,Cd=2.2,vmax=33,W=1.14,tr=0.9,fa=2.1,ra=-1.62,R=0.53,Rr=0.53,rw=0.13,roof=3,zF=3.12,zR=-3.24,sill=0.65,at=0.2,ct=-0.6,ext=0.05,bike=false,paint={"#7a3325","#6b6a6c","#3b2018"},trr=0.86,trf=0.9,guns={{at={0.88,1.8,2.4},tu=0,spin={0.88,1.8,1.78}},{at={-0.88,1.8,2.4},tu=0,spin={-0.88,1.8,1.78}}},exhaust={{1.17,3.34,-0.1,0.05,0.903,-0.426,0.078},{-1.17,3.34,-0.1,-0.05,0.903,-0.426,0.078}},pods={{0,3.319,-0.214,0,0,0.159,0.987}},extra=-1.1,box={{-1.401,0.175,-3.452},{1.401,3.501,3.79}}},marrow={name="Marrow",driver="The Undersigned",kind="Motorcycle",line="One seat. No passengers. No witnesses.",voice="kestrel",special="Vanish",tell="Disappear for six seconds. Your first hits from hiding do double damage.",act="vanish",hp=254,red=7600,arb={16000,13000},trav={0.15,0.16},wd=0.55,Cl=0.7,k={39000,37000},c={3600,3400},mass=620,hcg=0.34,T=330,gears={2.9,2,1.48,1.16,0.94,0.78},fin=4.2,fs=0.45,lock=0.8,lag=0.1,Cd=0.55,vmax=49,W=0.44,tr=0.24,fa=0.88,ra=-0.8,R=0.35,Rr=0.35,rw=0.13,roof=1.6,zF=1.24,zR=-1.2,sill=0.24,at=0.2,ct=-0.6,ext=0.05,bike=true,paint={"#d9cdb4","#3a3a3f","#d9701f"},trr=0.24,trf=0.24,guns={{at={0.258,0.585,1.12},tu=0,spin={0.258,0.585,0.76}},{at={-0.258,0.585,1.12},tu=0,spin={-0.258,0.585,0.76}}},exhaust={{0.186,0.335,-1.1,0.013,0.164,-0.986,0.042},{-0.186,0.335,-1.1,-0.013,0.164,-0.986,0.042}},pods={{0.321,0.708,-0.606,0,0.431,0.238,0.87},{-0.321,0.708,-0.606,0,-0.431,0.238,0.87}},fork={0,0.86,0.585,0,0.8682,-0.4961},rig={hip={0,0.833,-0.35},shoulder={0.1845,1.336,-0.2126},elbow={0.3741,1.1476,-0.0109},wrist={0.3638,1.0999,0.2473},head={0,1.418,-0.2126}},box={{-0.474,0.191,-1.211},{0.474,1.527,1.013}}}}

end

MOD.Wire=function(script)
--!native
--!optimize 2
-- How cars travel between machines: 30 bytes each, twenty times a second. Small enough for eight cars in one packet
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
function Wire.pack(cars: { any }): buffer
	local b = buffer.create(8 + ONE * #cars)
	buffer.writef64(b, 0, os.clock())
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

end

MOD.Bots=function(script)
--!native
--!optimize 2
-- How the bots think. Each picks somebody and hunts them down, makes attack runs instead of parking on their bumper, breaks off to
-- stock up or patch up, takes pickups that lie on the way, dodges, and keeps out of a crowd
local Arena = require(script.Parent.Arena) :: any
local vec, mag, dot = vector.create, vector.magnitude, vector.dot
local clamp, min, max, abs, sin, cos, atan2, exp, sqrt, pi, random, ceil = math.clamp, math.min, math.max, math.abs, math.sin, math.cos, math.atan2, math.exp, math.sqrt, math.pi, math.random, math.ceil
local ray, ground = Arena.ray, Arena.ground
local Bots: any = {}
local WK = { "seek", "fire", "ammo", "rail", "mine", "emp", "acid", "jav", "bash" }

local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
local function flat(a: vector, b: vector): number
	return sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
local function foe(f: any, t: any): boolean
	return t ~= f and not t.dead and (f.team < 0 or t.team ~= f.team)
end
-- is it road all the way from one to the other: no drop, no wall for something as wide as a car, no slag
local function level(p: vector, q: vector): boolean
	if abs(p.y - q.y) > 2.5 then
		return false
	end
	local n = ceil(flat(p, q) / 3)
	for i = 1, n - 1 do
		local t = i / n
		local y = p.y + (q.y - p.y) * t
		if abs(ground(p.x + (q.x - p.x) * t, p.z + (q.z - p.z) * t, y + 1.2) - y) > 1.3 then
			return false
		end
	end
	return n < 16
end
local function free(p: vector, q: vector): boolean
	local dx, dz = q.x - p.x, q.z - p.z
	local L = sqrt(dx * dx + dz * dz)
	if L < 0.5 then
		return true
	end
	if Arena.pit > 0 then
		local t = clamp(-(p.x * dx + p.z * dz) / (L * L), 0, 1)
		if sqrt((p.x + dx * t) ^ 2 + (p.z + dz * t) ^ 2) < Arena.pit + 4 then
			return false
		end
	end
	local nx, nz = -dz / L * 1.3, dx / L * 1.3
	return ray(p.x + nx, p.y + 0.8, p.z + nz, q.x + nx, q.y + 0.8, q.z + nz) >= 1 and ray(p.x - nx, p.y + 0.8, p.z - nz, q.x - nx, q.y + 0.8, q.z - nz) >= 1 and level(p, q)
end

local function arms(f: any): number
	local n = 0
	for _, k in WK do
		if f.am[k] > 0 then
			n += 1
		end
	end
	return n
end
-- how much it wants what lies there, 0 to 2
local function need(f: any, k: string, n: number): number
	local h = f.hp / f.max
	if k == "heal" then
		return if h > 0.88 then 0 else (1 - h) ^ 1.1 * 1.9
	elseif k == "armor" then
		return (1 - f.ar / 150) * 0.62
	elseif k == "turbo" then
		return (1 - f.tb) * 0.4
	end
	return (if n == 0 then 1 elseif n == 1 then 0.66 elseif n == 2 then 0.42 else 0.24) * (if f.am[k] > 0 then 0.6 else 1)
end

-- ---- who. It sticks with one for a good while, and no more than two go after the same car unless there is nobody else
local function choose(G: any, f: any, A: any, D_: any)
	local p, s, best = f.b.p, 1e9, nil :: any
	for _, t in G:list() do
		if foe(f, t) and t.hide <= 0 then
			local on = 0
			for _, g in G:list() do
				if g ~= f and g.bot and g.ai and g.ai.foe == t and not g.dead then
					on += 1
				end
			end
			local D = (mag(t.b.p - p) + 14) * (0.55 + 0.75 * (t.hp + t.ar) / t.max) * (if f.last == t.id and G.t - (f.lastT or -99) < 12 then 0.5 else 1) * (1 + on * (if on > 1 then 1.6 else 0.7)) * (if t == A.was then 1.5 else 1) * rand(0.8, 1.25)
			if D < s then
				s, best = D, t
			end
		end
	end
	A.was, A.foe, A.til = A.foe, best, G.t + rand(16, 30)
end

local function plan(G: any, f: any, A: any, x: number, z: number, y: number)
	local p = f.b.p
	A.p = if Arena.webbed() then Arena.way(p.x, p.z, p.y, x, z, y) else Arena.route(p.x, p.z, x, z)
	table.insert(A.p, { x, z, y })
	A.i, A.gx, A.gz, A.pt = 2, x, z, G.t
end

-- ---- what to do next, about twice a second
local function decide(G: any, f: any, A: any, D_: any)
	local b, p, n = f.b, f.b.p, arms(f)
	local h = f.hp / f.max
	local t = A.foe
	if not t or G.f[t.id] ~= t or not foe(f, t) or t.hide > 0 or G.t > A.til then
		choose(G, f, A, D_)
		t = A.foe
	end
	-- its quarry is out of sight and somebody else drives right into view: that will do nicely
	local m = A.mark
	if m and m ~= t and not A.see and mag(m.b.p - p) < 50 and foe(f, m) then
		A.foe, A.was, A.til, t = m, t, G.t + rand(9, 16), m
		A.p = nil
	end
	if A.m == "stunt" then
		if A.p and A.i < #A.p and G.t < A.show then
			return
		end
		A.m = "hunt"
	end
	local webbed = Arena.webbed()
	-- the best pickup, by how much it is wanted and how far off it is. What another bot is closer to is left to it
	local bs, bp = 0, nil :: any
	for _, x in Arena.pads do
		if x.back <= 0 and (webbed or x.y < 1.6) and not ((A.no[x.i] or 0) > G.t) then
			local w = need(f, x.k, n)
			if w > 0.05 then
				local D = sqrt((x.x - p.x) ^ 2 + (x.z - p.z) ^ 2) + (if webbed then abs(x.y - p.y) * 4 else 0)
				local v = w * exp(-D / 75) * (if x == A.pad then 1.35 else 1)
				if v > bs then
					for _, g in G:list() do
						if g ~= f and g.ai and g.ai.pad == x and not g.dead and flat(g.b.p, vec(x.x, 0, x.z)) < D then
							v *= 0.25
						end
					end
					if v > bs then
						bs, bp = v, x
					end
				end
			end
		end
	end
	local hunt = if t then ((if A.see then 0.36 else 0.15) + 0.15 * min(n, 3) + (if f.sp >= 1 then 0.1 else 0)) * (0.35 + 0.65 * h) * A.fury * (if A.m == "hunt" then 1.15 else 1) else 0
	if bp and (bs > hunt or h < 0.3 and bp.k == "heal") then
		A.m = "fetch"
		if A.pad ~= bp or not A.p then
			A.pad = bp
			A.pad0 = G.t
			plan(G, f, A, bp.x, bp.z, bp.y)
		elseif G.t - A.pad0 > 16 then
			-- it cannot get there. Something else, then
			A.no[bp.i], A.pad, A.m = G.t + 20, nil, "hunt"
		elseif G.t - A.pt > 3 then
			plan(G, f, A, bp.x, bp.z, bp.y)
		end
		return
	end
	A.pad = nil
	if t then
		if A.m ~= "hunt" and random() < 0.02 and #Arena.stunts > 0 then
			-- once in a while, for the crowd
			local L = Arena.stunts[random(1, #Arena.stunts)]
			plan(G, f, A, L[1][1], L[1][2], 0)
			for _, q in L do
				table.insert(A.p, q)
			end
			A.m, A.show = "stunt", G.t + 16
			return
		end
		A.m = "hunt"
		local q = t.b.p + t.b.v * 0.5
		if not A.p or G.t - A.pt > 1.6 and (flat(vec(A.gx, 0, A.gz), q) > 9 or G.t - A.pt > 5) then
			plan(G, f, A, q.x, q.z, t.b.p.y)
		end
	end
end

-- after a pass: a clear way out, away from the crowd, and past something useful if there is any
local function breakOff(G: any, f: any, A: any, t: any)
	local p, yaw = f.b.p, f.b:yaw()
	local best, bs = yaw, -1e9
	for i = -4, 4 do
		local a = yaw + i * 0.42
		local dx, dz = sin(a), cos(a)
		local far = 38 * min(1, ray(p.x, p.y + 0.9, p.z, p.x + dx * 38, p.y + 0.9 + max(-4, min(4, f.b.f.y * 38)), p.z + dz * 38))
		local s = far - abs(i) * 2.2
		if Arena.pit > 0 and sqrt((p.x + dx * 22) ^ 2 + (p.z + dz * 22) ^ 2) < Arena.pit + 6 then
			s -= 30
		end
		for _, g in G:list() do
			if g ~= f and not g.dead then
				local v = g.b.p - p
				local D = mag(v)
				if D < 45 then
					s -= max(0, (v.x * dx + v.z * dz) / max(D, 1)) * (45 - D) * 0.45
				end
			end
		end
		if s > bs then
			best, bs = a, s
		end
	end
	A.off, A.oa = rand(1.2, 2.2), best
end

function Bots.think(G: any, f: any, dt: number)
	if f.dead then
		return
	end
	local B, w = f.b, f.want
	local k, p = B.ctl, B.p
	local A = f.ai
	if not A then
		A = { t = 0, m = "hunt", i = 1, stuck = 0, rev = 0, off = 0, oa = 0, jam = 0, gd = rand(0.5, 2), gb = 0, rest = 0, no = {}, til = 0, look = 0, dodge = 0, ds = 1, near = 0, fury = rand(0.8, 1.35), nerve = random(), feel = 0, feelS = 0, feelB = 0, cut = 0 }
		f.ai = A
	end
	local D_ = f.skill or G:D()
	A.t -= dt
	if A.t <= 0 then
		A.t = rand(0.4, 0.65)
		decide(G, f, A, D_)
	end
	local yaw, v, sp = B:yaw(), B:vf(), mag(B.v)
	local t = A.foe
	if t and (t.dead or t.hide > 0) then
		t = nil
		A.t = min(A.t, 0.15)
	end
	-- ---- eyes, eight times a second: is the quarry in sight, and who else is in front of the guns
	A.look -= dt
	if A.look <= 0 then
		A.look = 0.12
		A.see = t ~= nil and mag(t.b.p - p) < 80 and abs(t.b.p.y - p.y) < 9 and Arena.clear(p, t.b.p, 1.1)
		A.go = A.see and free(p, t.b.p)
		local s, m = 1e9, nil :: any
		for _, g in G:list() do
			if foe(f, g) and g.hide <= 0 and g.safe <= 0 and not g.jav then
				local d = g.b.p - p
				local D = mag(d)
				local a = abs(wrap(atan2(d.x, d.z) - yaw))
				if D < 75 and a < 0.7 and abs(d.y) < 9 then
					local q = D * (0.4 + a * 2.2) * (if g == t then 0.6 else 1)
					if q < s and (if g == t then A.see else Arena.clear(p, g.b.p, 1.1)) then
						s, m = q, g
					end
				end
			end
		end
		A.mark = m
		-- cut the corners of the way ahead
		local P = A.p
		if P and A.i < #P and not Arena.webbed() then
			for j = min(#P, A.i + 5), A.i + 1, -1 do
				local q = vec(P[j][1], ground(P[j][1], P[j][2], p.y + 1.5), P[j][2])
				if flat(p, q) < 45 and free(p, q) then
					A.i = j
					break
				end
			end
		end
		-- a pickup that lies nearly on the way is worth a wiggle
		A.snack = nil
		if A.m ~= "stunt" then
			local n, bs = arms(f), 0.12
			for _, x in Arena.pads do
				if x.back <= 0 and abs(x.y - p.y) < 2 then
					local dx, dz = x.x - p.x, x.z - p.z
					local D = sqrt(dx * dx + dz * dz)
					if D < 17 and D > 1 then
						local a = abs(wrap(atan2(dx, dz) - yaw))
						if a < 0.75 then
							local q = need(f, x.k, n) * (1 - D / 22) * (1 - a * 0.7)
							if q > bs and Arena.clear(p, vec(x.x, x.y, x.z), 0.9) then
								bs, A.snack = q, x
							end
						end
					end
				end
			end
		end
		-- something is coming
		if A.dodge <= 0 then
			for _, q in G.shots do
				if q.t == f and mag(q.p - p) < 42 and random() < 0.10 + 0.5 * D_.pace * (D_.rate / 2) then
					A.dodge, A.ds = rand(0.5, 0.9), if random() < 0.5 then -1 else 1
				end
			end
			for _, j in G.javs do
				if foe(f, j.f) and j.t > 1 and mag(j.p - p) < 60 then
					A.dodge, A.ds = 1, if random() < 0.5 then -1 else 1
				end
			end
		end
	end
	-- ---- where to
	local P = A.p or { { 0, 40 } }
	while A.i < #P and sqrt((P[A.i][1] - p.x) ^ 2 + (P[A.i][2] - p.z) ^ 2) < (if (P[A.i][3] or 0) > 2 then 5 else 7) do
		A.i += 1
	end
	local g = P[min(A.i, #P)]
	local gx, gz = g[1], g[2]
	local D = if t then mag(t.b.p - p) else 1e9
	local see = t ~= nil and A.see
	local ram = f.bash > 0 or f.ram > 0 or f.bite > 0
	local final = A.i >= #P
	local slow = 1
	if A.off > 0 then
		-- between two passes
		A.off -= dt
		gx, gz = p.x + sin(A.oa) * 20, p.z + cos(A.oa) * 20
		if ray(p.x, p.y + 0.9, p.z, p.x + sin(A.oa) * 9, p.y + 0.9 + B.f.y * 9, p.z + cos(A.oa) * 9) < 1 or D > 40 then
			A.off = 0
		end
	elseif A.m == "hunt" and t and see and A.go then
		local q = clamp(D / 62, 0, 0.8)
		gx, gz = t.b.p.x + t.b.v.x * q, t.b.p.z + t.b.v.z * q
		final = true
		local close = sp + 0
		if D < (if ram then 0 else 8 + close * 0.22) and (A.nerve < 0.8 or D < 6) then
			breakOff(G, f, A, t)
		end
	end
	if A.snack and not ram and (A.m ~= "hunt" or D > 14) then
		gx, gz = A.snack.x, A.snack.z
	end
	local er = wrap(atan2(gx - p.x, gz - p.z) - yaw)
	-- ---- room: steer round the others instead of joining the queue behind them
	local push, crowd = 0, 0
	for _, o in G:list() do
		if o ~= f and not o.dead then
			local d = o.b.p - p
			local X = mag(d)
			if X < 14 and abs(d.y) < 3 then
				crowd += 1
				if not (o == t and (ram or X > 8)) then
					local a = wrap(atan2(d.x, d.z) - yaw)
					if abs(a) < 1.35 then
						push -= (if a >= 0 then 1 else -1) * (1 - X / 14) * (1.35 - abs(a)) * 0.95
					end
				end
			end
		end
	end
	-- stuck in a scrum: out of it
	A.near = if crowd >= 2 and A.off <= 0 then A.near + dt else max(0, A.near - dt * 2)
	if A.near > 1.1 and not ram then
		A.near = 0
		breakOff(G, f, A, t)
	end
	local st, th, br, hb, ab = clamp(er * 2.2 + push, -1, 1), 1, 0, 0, abs(er)
	-- how far the point it steers for is. Up to there, a wall behind it is no worry
	local togo = sqrt((gx - p.x) ^ 2 + (gz - p.z) ^ 2)
	local picking = A.off <= 0 and (A.snack ~= nil or (A.m == "fetch" and final))
	if picking and togo < 18 and ab > 0.3 then
		-- too fast to turn onto a pickup means going round and round it
		local top = 5 + togo * 0.5
		if v > top + 3 then
			th, br = 0, 0.6
		elseif v > top then
			th = 0.1
		end
	end
	-- the bend after this one
	if not final and A.off <= 0 and v > 15 then
		local n = P[min(A.i + 1, #P)]
		local bend = abs(wrap(atan2(n[1] - g[1], n[2] - g[2]) - atan2(g[1] - p.x, g[2] - p.z)))
		local room = sqrt((g[1] - p.x) ^ 2 + (g[2] - p.z) ^ 2)
		if bend > 0.7 and room < v * 0.9 then
			slow = clamp(1.25 - bend * 0.5, 0.2, 1)
			if v > 24 and room < v * 0.6 then
				br = 0.6
			end
		end
	end
	if ab > 0.7 and v > 14 then
		th, br = 0.25, max(br, 0.45)
	end
	if ab > 1.25 and v > 7 and v < 25 then
		hb = 1
	end
	if ab > 2.3 and v < 4 and A.rev <= 0 and random() < dt * 2.5 then
		A.rev = 0.8
	end
	-- ---- feel for walls ahead
	if v > 5 and hb == 0 then
		local y, L, a = p.y + 0.9, 5 + v * 0.5, B.f.y
		local function feel(an: number, k_: number): number
			return ray(p.x, y, p.z, p.x + sin(yaw + an) * L * k_, y + a * L * k_ + 0.3, p.z + cos(yaw + an) * L * k_)
		end
		A.feel -= dt
		if A.feel <= 0 then
			A.feel, A.feelS, A.feelB = 0.05, 0, 0
			local m = feel(0, 1)
			local l, r = feel(0.22, 0.8), feel(-0.22, 0.8)
			if min(m, l, r) < 1 and not (see and A.go and D < L * m + 3) and not (picking and ab < 0.5 and togo < L * m + 1) then
				local gl, gr = feel(0.7, 0.8) + l, feel(-0.7, 0.8) + r
				A.feelS = if gl > gr then 1 else -1
				if m < 0.45 and v > 12 then
					A.feelB = 0.85
				end
			end
		end
		if A.feelS ~= 0 then
			st = if A.feelS > 0 then max(st, 0.85) else min(st, -0.85)
			if A.feelB > 0 then
				br, th = A.feelB, 0
			end
		end
	end
	if A.dodge > 0 then
		A.dodge -= dt
		st = clamp(st + A.ds * 0.9, -1, 1)
	end
	-- keep out of the slag
	local rr = sqrt(p.x * p.x + p.z * p.z)
	if Arena.pit > 0 and p.y < -1.5 and rr < 15 then
		st, th, br, hb = clamp(wrap(atan2(p.x, p.z) - yaw) * 2, -1, 1), 1, 0, 0
	end
	-- ---- stuck
	A.stuck = if abs(v) < 1.8 and th > 0.2 and A.rev <= 0 then A.stuck + dt else max(0, A.stuck - dt * 2)
	if A.stuck > 0.75 then
		A.stuck, A.rev, A.t, A.p, A.off = 0, rand(0.7, 1.2) + min(1.3, A.jam * 0.4), 0, nil, 0
		A.jam += 1
		if A.jam > 6 then
			A.jam = 0
			G.fx:poof(p)
			local hp = f.hp
			G:spawn(f)
			f.hp, f.safe = hp, 1
			return
		end
	end
	A.jam = if v > 9 then 0 else max(0, A.jam - dt * 0.12)
	if A.rev > 0 then
		A.rev -= dt
		k.throttle, k.brake, k.hand, k.steer = 0, 1, 0, clamp(-st, -1, 1)
		if A.rev < 0.3 and -v > 5 then
			A.rev = 0
		end
	else
		k.throttle, k.brake, k.hand = min(th, slow) * (if v > 11 then D_.pace else 1), br, hb
		k.steer += clamp(st - k.steer, -8 * dt, 8 * dt)
	end
	-- ---- boost: to close in, to get away, to reach a pickup, and through a ram
	local away = A.off > 0 or (f.hp < f.max * 0.35 and A.m == "fetch")
	w.turbo = A.rev <= 0 and ((ram and see and ab < 0.35 and D < 45) or (D_.turbo and ab < 0.4 and A.feelS == 0 and f.tb > (if w.turbo then 0.05 else 0.35) and (A.dodge > 0 or away or (D > 36 and ab < 0.25)))) or false

	-- ---- trigger work. The guns go to whoever is in front, not only to the one it is after
	local m = A.mark
	if m and (m.dead or m.hide > 0 or m.safe > 0) then
		m = nil
	end
	local mv = if m then m.b.p - p else vec(0, 0, 0)
	local mD = mag(mv)
	local an = if m then abs(wrap(atan2(mv.x, mv.z) - yaw)) else 9
	A.gd -= dt
	A.rest -= dt
	w.gun = (m ~= nil and an < D_.cone and mD < D_.range and f.heat < 0.9 and A.rest <= 0) or false
	A.gb = if w.gun then A.gb + dt else 0
	if f.heat > 0.82 or A.gb > D_.burst then
		A.rest, A.gb = D_.rest * rand(0.7, 1.3), 0
	end
	w.fire = false
	local am = f.am
	if m and A.gd <= 0 then
		if am.fire > 0 and mD < 30 and an < 0.42 - mD * 0.008 then
			f.sel, w.fire = "fire", true
		elseif am.acid > 0 and mD < 36 and an < 0.36 - mD * 0.006 and m.acid <= 0.5 then
			f.sel, w.fire = "acid", true
		elseif f.cool <= 0 and random() < dt * D_.rate * 1.5 then
			local o = {}
			if am.seek > 0 and an < 0.5 and mD > 11 then
				table.insert(o, "seek")
			end
			if am.rail > 0 and an < 0.08 and mD > 12 then
				table.insert(o, "rail")
			end
			if am.emp > 0 and an < 0.35 and mD > 8 and mD < 50 and m.emp <= 0 then
				table.insert(o, "emp")
				table.insert(o, "emp")
			end
			if am.bash > 0 and m == t and an < 0.3 and mD < 36 and mD > 10 and f.bash <= 0 and f.tb > 0.2 then
				table.insert(o, "bash")
				table.insert(o, "bash")
			end
			if am.ammo > 0 and an < 0.2 and mD < 45 and f.hot <= 0 then
				table.insert(o, "ammo")
			end
			if #o > 0 then
				f.sel, w.fire, A.gd = o[random(1, #o)], true, rand(0.9, 2.2) / min(1, D_.rate + 0.25)
			end
		end
	end
	-- the javelin is for somebody far off, sight or no sight
	if not w.fire and am.jav > 0 and f.cool <= 0 and A.gd <= 0 and t and D > 34 and D < 130 and p.y < 5 and random() < dt * D_.rate * 0.8 and Arena.open(p.x, p.z) then
		f.sel, w.fire, A.gd = "jav", true, rand(2, 4)
	end
	-- whoever sits on its tail
	A.cut -= dt
	if A.cut <= 0 then
		A.cut = 0.25
		A.tail = nil
		for _, o in G:list() do
			if foe(f, o) then
				local d = o.b.p - p
				if mag(d) < 28 and abs(wrap(atan2(d.x, d.z) - yaw)) > 2.3 then
					A.tail = o
				end
			end
		end
	end
	if A.tail and am.mine > 0 and f.cool <= 0 and random() < dt * 0.9 then
		f.sel, w.fire = "mine", true
	end
	if f.sp >= 1 and random() < dt * (0.6 + D_.rate * 2) then
		local a = f.spec.act
		local S = m
			and (
				(a == "ram" and an < 0.12 and mD < 34 and mD > 9)
				or (a == "artillery" and an < 0.5 and mD > 14)
				or (a == "swarm" and an < 0.8 and mD < 60 and mD > 8)
				or (a == "bite" and an < 0.16 and mD < 32 and mD > 6)
				or (a == "over" and an < 0.3 and mD < 45)
				or (a == "hook" and an < 0.3 and mD < 40 and mD > 11)
			)
		if not S then
			if a == "vanish" then
				S = (t and D < 45) or f.hp < f.max * 0.45
			elseif a == "oil" then
				S = A.tail ~= nil
			elseif a == "scream" or a == "freeze" then
				for _, o in G:list() do
					if foe(f, o) and mag(o.b.p - p) < (if a == "scream" then 16 else 14) then
						S = true
					end
				end
			end
		end
		if S then
			w.sp = true
		end
	end
end
return Bots

end

MOD.Rules=function(script)
--!native
--!optimize 2
-- The fight: who is in it, what they carry, what hits whom, and how the bots think. The same rules as the browser game's game.js.
-- It runs on the server, which moves the bots, keeps score, lays out pickups and runs the clock; and on every player's own machine,
-- which moves that player's car. Whoever fires decides what was hit; whoever moves the target takes the damage.
local Arena = require(script.Parent.Arena) :: any
local Bots = require(script.Parent.Bots) :: any
local Vehicle = require(script.Parent.Vehicle) :: any
local Specs = require(script.Parent.CarSpecs) :: any
local vec, mag, dot, unit_, cross = vector.create, vector.magnitude, vector.dot, vector.normalize, vector.cross
local clamp, max, min, abs, exp, random, floor, ceil, pi, atan2, sin, cos, sqrt, acos = math.clamp, math.max, math.min, math.abs, math.exp, math.random, math.floor, math.ceil, math.pi, math.atan2, math.sin, math.cos, math.sqrt, math.acos
local ground, ray = Arena.ground, Arena.ray
local EDGE = Arena.EDGE

local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local function pick(L: { any }): any
	return L[random(1, #L)]
end
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function unit(v: vector): vector
	local l = mag(v)
	return if l > 1e-6 then v / l else vec(0, 0, 1)
end
local function flat(a: vector, b: vector): number
	return sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
local function angle(a: vector, b: vector): number
	return acos(clamp(dot(a, b), -1, 1))
end
local function anyway(): vector
	local y, a = rand(-1, 1), rand(0, 2 * pi)
	local r = sqrt(1 - y * y)
	return vec(cos(a) * r, y, sin(a) * r)
end

local Rules: any = {}
Rules.__index = Rules
Rules.ORDER = Specs.order
Rules.WEAPONS = { seek = { name = "Heat seekers", give = 3, max = 9, short = "Seek" }, fire = { name = "Flamethrower", give = 5, max = 12, short = "Fire" }, ammo = { name = "Blast rounds", give = 1, max = 3, short = "Blast" }, rail = { name = "Rail gun", give = 2, max = 6, short = "Rail" }, mine = { name = "Mines", give = 3, max = 9, short = "Mine" }, emp = { name = "EMP", give = 2, max = 4, short = "EMP" }, acid = { name = "Acid spray", give = 5, max = 12, short = "Acid" }, jav = { name = "Javelin", give = 1, max = 3, short = "Javelin" }, bash = { name = "Battering ram", give = 1, max = 3, short = "Ram" } }
local WEAPONS = Rules.WEAPONS
local WK = { "seek", "fire", "ammo", "rail", "mine", "emp", "acid", "jav", "bash" }
Rules.WK = WK
local SPRAY = { fire = true, acid = true }
local WI = {}
for i, k in WK do
	WI[k] = i
end
-- what a pickup can turn into each time it comes back, so no spot is ever the same for long
local MIX = { "seek", "seek", "seek", "fire", "fire", "ammo", "ammo", "mine", "emp", "emp", "acid", "acid", "bash", "bash", "rail", "jav" }
local DOWN, FRESH, BASH, COLD, STICK = 8, 10, 7, 3.4, 3.5
local F = { gun = 1, flame = 2, turbo = 4, hide = 8, ram = 16, dead = 32, hand = 64, hot = 128, charge = 256, new = 512, bash = 1024, acid = 2048, emp = 4096, goo = 8192, brk = 16384, bite = 32768, cold = 65536, slip = 131072, tut = 262144 }
Rules.F = F
local function has(fl: number, b: number): boolean
	return bit32.band(fl, b) ~= 0
end
Rules.has = has
local BOTS = { "Mags", "Tin Preacher", "Ottoline", "Skid Row", "Grudge", "Little Vera", "Knox", "Halfpenny", "Buzzkill", "Moth" }
local ROUND, ARMOR, MAX = 300, 150, 8
local GOAL = { [0] = 10, [1] = 25 }
-- after a match: this long to look at the scores, vote and change cars. The vote closes with LOCK seconds left, so that the arena can be got ready
Rules.BREAK, Rules.LOCK = 26, 11
-- what everything does to whoever it hits. All the balancing between weapons and cars is here and in the cars' health
local HIT = { gun = 0.95, hot = 2.0, seek = 21, small = 11.5, fire = 2.7, acid = 1.5, burn = 1.8, rail = 50, mine = 34, emp = 14, jav = 110, bash = 70, ram = 48, bite = 40, artillery = 19, scream = 30, freeze = 24, hook = 37 }
Rules.HIT = HIT
Rules.ROUND, Rules.GOAL, Rules.ARMOR, Rules.MAX, Rules.TURNS = ROUND, GOAL, ARMOR, MAX, 0
-- How good the bots are. miss: spread of their shots. dmg: how much they hurt people. range, cone: when they pull the trigger. rate:
-- missiles and specials. burst, rest: seconds of gun, then none. pace: top throttle. shy: above 1 they would rather chase each other
Rules.LEVELS = {
	{ name = "Easy", miss = 0.085, dmg = 0.35, range = 38, cone = 0.13, rate = 0.22, burst = 0.7, rest = 1.7, pace = 0.72, shy = 1.9, turbo = false },
	{ name = "Normal", miss = 0.05, dmg = 0.6, range = 50, cone = 0.17, rate = 0.55, burst = 1.2, rest = 1.2, pace = 0.88, shy = 1.35, turbo = true },
	{ name = "Hard", miss = 0.026, dmg = 0.9, range = 62, cone = 0.2, rate = 1.2, burst = 2.4, rest = 0.8, pace = 1, shy = 1, turbo = true },
	{ name = "Brutal", miss = 0.012, dmg = 1.15, range = 74, cone = 0.22, rate = 2.2, burst = 4, rest = 0.4, pace = 1, shy = 0.8, turbo = true },
}
-- something that answers every call and does nothing: the eyes and ears of a server
local NOTHING: any = setmetatable({}, {
	__index = function()
		return function() end
	end,
})

-- o: host (keeps score and moves bots), online, fx, snd, ui, look (makes models), send(kind, ...)
function Rules.new(o: any): any
	return setmetatable({
		f = {}, me = nil, shots = {}, mines = {}, jobs = {}, javs = {}, rj = {}, oils = {}, ropes = {}, hq = {}, mode = 0, lv = 1, bots = true, sc = {}, tm = {}, left = ROUND, over = 0, round = 0, t = 0, mp = 0, sent = 0, mk = 0,
		host = o.host, online = o.online, fx = o.fx or NOTHING, snd = o.snd or NOTHING, ui = o.ui or NOTHING, look = o.look, send = o.send or function() end, people = {}, tut = nil,
	}, Rules)
end
local function empty(): any
	local am = {}
	for _, k in WK do
		am[k] = 0
	end
	return am
end
function Rules.fighter(G: any, id: number, name: string, car: string, o: any): any
	local s = Specs[car]
	local f: any = { id = id, name = name, car = car, spec = s, loc = false, bot = false, dummy = false, user = 0, team = -1, hp = s.hp, max = s.hp, dead = true, back = 0.01, fl = 0, tyaw = 0, ty = 0, lean = 0, yr = 0, hk = 0 }
	for k, v in o do
		f[k] = v
	end
	f.b = Vehicle.new(s, not f.bot)
	f.b.kin = not f.loc
	G:reset(f)
	G.f[id] = f
	if G.look then
		f.m = G.look(car, f.team)
		f.m.show(false)
	end
	return f
end
function Rules.kick(G: any, f: any)
	if f.m then
		f.m.dispose()
	end
	G.f[f.id] = nil
end
function Rules.reset(G: any, f: any)
	f.am = empty()
	f.am.seek = 2
	f.sel, f.heat, f.jam, f.tb, f.sp, f.hot, f.hide, f.ram, f.chg, f.cool, f.gt, f.gi, f.safe = "seek", 0, false, 1, 0.35, 0, 0, 0, 0, 0, 0, 0, 2.5
	f.want, f.burn, f.ambush, f.ar, f.emp, f.acid, f.at, f.bash, f.hitB, f.jav, f.bite, f.oil, f.over, f.cold, f.slip, f.dm, f.let, f.dry, f.rammed = {}, 0, 0, 0, 0, 0, 0, 0, {}, nil, 0, 0, 0, 0, 0, {}, false, false, {}
end
function Rules.list(G: any): { any }
	local L = {}
	for id = 1, 16 do
		if G.f[id] then
			table.insert(L, G.f[id])
		end
	end
	return L
end
local function mid(f: any): vector
	return f.b.p + vec(0, f.spec.roof * 0.5, 0)
end
Rules.mid = mid
local function foe(f: any, t: any): boolean
	return t ~= f and not t.dead and (f.team < 0 or t.team ~= f.team)
end
Rules.foe = foe
function Rules.D(G: any): any
	return Rules.LEVELS[G.lv] or Rules.LEVELS[1]
end

-- ---- where things on a car are, out in the world. on: it sits on the turret
local function turned(f: any, v: vector, on: boolean, point: boolean): vector
	local x, y, z = v.x, v.y, v.z
	local t = f.spec.tu
	if on and t then
		local c, s = cos(f.tyaw), sin(f.tyaw)
		if point then
			x -= t[1]
			z -= t[3]
		end
		x, z = x * c + z * s, -x * s + z * c
		if point then
			x += t[1]
			z += t[3]
		end
	end
	if f.lean ~= 0 then
		local c, s = cos(f.lean), sin(f.lean)
		x, y = x * c - y * s, x * s + y * c
	end
	return f.b:out(vec(x, y, z))
end
function Rules.muzzle(G: any, f: any, i: number): vector
	local L = f.spec.guns
	local g = L[(i - 1) % #L + 1]
	return f.b.p + turned(f, vec(g.at[1], g.at[2], g.at[3]), g.tu ~= nil and g.tu ~= 0 and g.tu ~= false, true)
end
function Rules.pod(G: any, f: any, i: number): (vector, vector)
	local P = f.spec.pods
	if #P == 0 then
		return G:muzzle(f, i), f.b.f
	end
	local q = P[i % #P + 1]
	local on = q[4] ~= 0 and q[4] ~= false
	return f.b.p + turned(f, vec(q[1], q[2], q[3]), on, true), turned(f, vec(q[5], q[6], q[7]), on, false)
end

-- ---- who is here
function Rules.enter(G: any, id: number, name: string, car: string): any
	if G.me then
		G:kick(G.me)
	end
	G.me = G:fighter(id, name, car, { loc = true })
	return G.me
end
function Rules.clear(G: any)
	for _, f in G:list() do
		G:kick(f)
	end
	G.me = nil
	G:wipe()
end
-- everything in the air or on the floor, gone
function Rules.wipe(G: any)
	for _, f in G:list() do
		f.jav = nil
	end
	G.fx:clearThings()
	G.javs, G.rj, G.shots, G.mines, G.oils, G.ropes, G.jobs = {}, {}, {}, {}, {}, {}, {}
end
-- the server's part: people first, then bots until there are eight
function Rules.roster(G: any)
	if not G.host or G.tut then
		return
	end
	local n, used = 0, {}
	for _, f in G:list() do
		if f.bot then
			table.insert(used, f)
		else
			n += 1
		end
	end
	local want = if G.bots then max(0, MAX - n) else 0
	while #used > want do
		G:kick(table.remove(used))
	end
	while #used < want do
		local id = 1
		while G.f[id] do
			id += 1
		end
		local taken = {}
		for _, g in G:list() do
			taken[g.name] = true
		end
		local name = "Bot"
		for _, x in BOTS do
			if not taken[x] then
				name = x
				break
			end
		end
		-- every bot in a car nobody else has
		local cars, free = {}, {}
		for _, g in G:list() do
			cars[g.car] = true
		end
		for _, c in Rules.ORDER do
			if not cars[c] then
				table.insert(free, c)
			end
		end
		local f = G:fighter(id, name, if #free > 0 then pick(free) else pick(Rules.ORDER), { loc = true, bot = true })
		-- and each as good as it is: most are fair, one or two are soft, one or two are mean
		local r = random()
		f.skill = Rules.LEVELS[if r < 0.25 then 1 elseif r < 0.8 then 2 else 3]
		table.insert(used, f)
	end
	G:teams()
end
function Rules.teams(G: any)
	local L = G:list()
	if G.mode == 1 then
		local n = { [0] = 0, [1] = 0 }
		for _, f in L do
			local t = G.tm[f.id]
			if t then
				n[t] += 1
			end
		end
		for _, f in L do
			if not G.tm[f.id] then
				local t = if n[0] <= n[1] then 0 else 1
				G.tm[f.id] = t
				n[t] += 1
			end
		end
		for _, f in L do
			local t = G.tm[f.id]
			if f.bot and n[t] > n[1 - t] + 1 then
				G.tm[f.id] = 1 - t
				n[t] -= 1
				n[1 - t] += 1
			end
		end
	else
		G.tm = {}
	end
	for _, f in L do
		G:side(f, if G.mode == 1 then G.tm[f.id] or 0 else -1)
	end
end
function Rules.side(G: any, f: any, t: number)
	if f.team ~= t then
		f.team = t
		if f.m then
			f.m.team(t)
		end
	end
end

-- ---- matches
-- which arena: a place in KEYS, or 0 for the next one each round
-- three arenas to choose from, never the one just played
function Rules.ballot(G: any)
	local L = {}
	for _, k in Arena.KEYS do
		if k ~= Arena.map then
			table.insert(L, k)
		end
	end
	while #L > 3 do
		table.remove(L, random(1, #L))
	end
	G.vote, G.votes, G.next = L, {}, nil
end
function Rules.count(G: any): { number }
	local n = { 0, 0, 0 }
	for _, i in G.votes or {} do
		n[i] += 1
	end
	return n
end
-- the most votes. If two are level, or nobody voted, the draw decides
function Rules.settle(G: any)
	local n, top, L = G:count(), 0, {}
	for _, x in n do
		top = max(top, x)
	end
	for i, k in G.vote do
		if n[i] == top then
			table.insert(L, k)
		end
	end
	G.next = pick(L)
	G:tell(true)
end
function Rules.mapFor(G: any): string
	return G.next or Arena.map
end
function Rules.goTo(G: any, k: string)
	if k == Arena.map then
		return
	end
	G:wipe()
	Arena.setMap(k)
	for _, f in G:list() do
		f.ai = nil
		if f.loc then
			f.dead, f.back = true, 0.4
			if f.m then
				f.m.show(false)
			end
		end
	end
	G.ui:arena()
end
-- pickups: what comes next, and where. Drawn at random, except that there is always some repair and some armor about
function Rules.draw(G: any, p: any): (string, number)
	local pads, heal, armor, used = Arena.pads, 0, 0, {}
	for _, q in pads do
		if q ~= p then
			local k = if q.back > 0 then q.nk else q.k
			if k == "heal" then
				heal += 1
			elseif k == "armor" then
				armor += 1
			end
		end
		used[if q == p then p.s elseif q.ns > 0 then q.ns else q.s] = true
	end
	local r = random()
	local k = if heal < 3 then "heal" elseif armor < 2 then "armor" elseif r < 0.13 then "heal" elseif r < 0.24 then "armor" elseif r < 0.38 then "turbo" else pick(MIX)
	local free = {}
	for i = 1, #Arena.spots do
		if not used[i] then
			table.insert(free, i)
		end
	end
	return k, pick(free)
end
function Rules.dealOut(G: any)
	for _, p in Arena.pads do
		p.s, p.ns, p.back, p.nk = 0, 0, 1, ""
	end
	for _, p in Arena.pads do
		Arena.lay(p, G:draw(p))
		p.ch = G.t
	end
end
function Rules.begin(G: any)
	G:goTo(G:mapFor())
	G.round += 1
	G.sc, G.tm, G.left, G.over, G.next, G.vote = {}, {}, ROUND, 0, nil, nil
	-- other bots, in other cars
	for _, f in G:list() do
		if f.bot then
			G:kick(f)
		end
	end
	G:fresh()
	G:dealOut()
	G:roster()
	G:tell(true)
end
function Rules.fresh(G: any)
	for _, f in G:list() do
		if f.loc then
			f.dead, f.back = true, 0.1
			if f.m then
				f.m.show(false)
			end
		end
	end
	G.ui:round()
end
function Rules.finish(G: any)
	G.over = Rules.BREAK
	G:ballot()
	G.ui:results()
	G:tell(true)
end
-- the server's word on everything: sent when it changes, and once a second
function Rules.tell(G: any, now: boolean?)
	if not G.host or not G.online or (not now and G.t - G.sent < 1) then
		return
	end
	G.sent = G.t
	local pk, who = {}, {}
	for i, p in Arena.pads do
		pk[i] = if p.back > 0 then p.nk .. "." .. p.ns .. "." .. ceil(p.back) else p.k .. "." .. p.s
	end
	for _, f in G:list() do
		table.insert(who, { f.id, f.name, f.car, f.bot, f.user })
	end
	local sc = {}
	for id, s in G.sc do
		table.insert(sc, { id, s[1], s[2], G.tm[id] or -1 })
	end
	local tm = {}
	for id, t in G.tm do
		table.insert(tm, { id, t })
	end
	G.send("m", { r = G.round, md = G.mode, lv = G.lv, l = floor(G.left), o = floor(G.over * 10) / 10, sc = sc, tm = tm, mp = Arena.map, nx = G.next, vt = if G.over > 0 then G.vote else nil, vn = if G.over > 0 then G:count() else nil, pk = pk, w = who })
end
-- and what a player's machine makes of it. mine: my slot
function Rules.hearMatch(G: any, m: any, mine: number?)
	local first = G.synced == nil
	G.synced = true
	if m.mp ~= Arena.map then
		G:goTo(m.mp)
	end
	G.mode, G.lv, G.vote, G.votesNow, G.next = m.md, m.lv, m.vt, m.vn, m.nx
	G.sc, G.tm = {}, {}
	for _, s in m.sc do
		G.sc[s[1]] = { s[2], s[3] }
	end
	for _, t in m.tm do
		G.tm[t[1]] = t[2]
	end
	G.left = m.l
	local was = G.over
	G.over = m.o
	if m.r ~= G.round then
		G.round = m.r
		G:fresh()
		G:wipe()
	end
	local seen = {}
	for _, w in m.w do
		local id, name, car, bot, user = w[1], w[2], w[3], w[4], w[5]
		seen[id] = true
		if id ~= mine then
			local f = G.f[id]
			if f and (f.car ~= car or f.bot ~= bot or f.user ~= user) then
				G:kick(f)
				f = nil
			end
			if not f then
				G:fighter(id, name, car, { bot = bot, user = user })
				if not bot and not first then
					G.ui:toast(name .. " joined the fight")
				end
			end
		end
	end
	for _, f in G:list() do
		if f ~= G.me and not seen[f.id] then
			if not f.bot then
				G.ui:toast(f.name .. " left")
			end
			G:kick(f)
		end
	end
	for _, f in G:list() do
		G:side(f, if G.mode == 1 then G.tm[f.id] or 0 else -1)
	end
	if G.over > 0 and was <= 0 then
		G.ui:results()
	end
	for i, p in Arena.pads do
		local q = string.split(m.pk[i], ".")
		local n = tonumber(q[2]) or 0
		if n > 0 and G.t - p.ch > 1.6 then
			if q[3] then
				if p.back <= 0 or p.nk ~= q[1] or p.ns ~= n then
					p.back, p.nk, p.ns, p.ch = tonumber(q[3]), q[1], n, G.t
				end
			elseif p.back > 0 or p.k ~= q[1] or p.s ~= n then
				Arena.lay(p, q[1], n)
				p.ch = G.t
			end
		end
	end
end
function Rules.score(G: any, id: number): { number }
	return G.sc[id] or { 0, 0 }
end
function Rules.totals(G: any): { [number]: number }
	local t = { [0] = 0, [1] = 0 }
	for _, f in G:list() do
		if f.team >= 0 then
			t[f.team] += G:score(f.id)[1]
		end
	end
	return t
end
function Rules.tally(G: any, v: number, k: number?)
	if not G.host or G.over > 0 or G.tut then
		return
	end
	local function s(i: number): { number }
		G.sc[i] = G.sc[i] or { 0, 0 }
		return G.sc[i]
	end
	s(v)[2] += 1
	if k and k ~= v then
		s(k)[1] += 1
	else
		s(v)[1] -= 1
	end
	G:tell(true)
	local top = 0
	if G.mode == 1 then
		local t = G:totals()
		top = max(t[0], t[1])
	else
		for _, x in G.sc do
			top = max(top, x[1])
		end
	end
	if top >= GOAL[G.mode] then
		G:finish()
	end
end
-- stand a car somewhere, ready to go
function Rules.put(G: any, f: any, x: number, z: number, yaw: number)
	f.b:place(x, z, yaw)
	f.hp, f.dead, f.wk = f.max, false, false
	G:reset(f)
	f.safe, f.hk = 0, 0
	if f.m then
		f.m.show(true)
		f.m.hurt(0)
	end
end
function Rules.target(G: any, id: number, name: string, car: string, x: number, z: number, yaw: number, hp: number): any
	local f = G.f[id]
	if f and f.car ~= car then
		G:kick(f)
		f = nil
	end
	f = f or G:fighter(id, name, car, { loc = true, bot = true, dummy = true })
	G:put(f, x, z, yaw)
	f.hp, f.max = hp, hp
	return f
end
function Rules.spawn(G: any, f: any)
	if G.tut and f == G.me then
		G:put(f, G.tut.home[1], G.tut.home[2], G.tut.home[3])
		G.ui:spawned()
		return
	end
	local best, bs = nil :: any, -1e9
	for _, s in Arena.spawns do
		local m, at = 90, vec(s.x, 0, s.z)
		for _, g in G:list() do
			if g ~= f and not g.dead then
				local D = flat(g.b.p, at)
				m = min(m, if f.team < 0 or g.team ~= f.team then D elseif D < 9 then 0 else 90)
			end
		end
		m += rand(0, 26)
		if m > bs then
			bs, best = m, s
		end
	end
	if not best then
		return
	end
	f.b:place(best.x, best.z, best.yaw)
	f.hp, f.dead, f.wk, f.hk = f.max, false, false, 0
	G:reset(f)
	if f.m then
		f.m.show(true)
		f.m.hurt(0)
	end
	if f == G.me then
		G.ui:spawned()
	end
end

-- ---- damage. att hits t. k: weapon. dir: which way it shoves
function Rules.deal(G: any, att: any?, t: any, dmg: number, k: string, dir: vector?, push: number?)
	if t.dead or (t.safe > 0 and k ~= "slag") or G.over > 0 then
		return
	end
	if att and att ~= t and att.team >= 0 and att.team == t.team then
		return
	end
	if att then
		if att.bot then
			-- they are kinder to people than to each other, and what they do to each other settles things
			dmg *= if t.bot then 1.6 else (att.skill or G:D()).dmg
		end
		if att.ambush > 0 then
			dmg *= 2
			att.hide = min(att.hide, 0.01)
		end
		if att.loc and att ~= t then
			att.sp = min(1, att.sp + dmg * 0.0028)
			if att == G.me then
				G.ui:hit(dmg, k)
			end
		end
	end
	if t.loc then
		G:hurt(t, dmg, att, k, dir, push or 0)
		return
	end
	local key = t.id .. "." .. (if att then att.id else 0) .. k
	local h = G.hq[key]
	if not h then
		h = { t.id, if att then att.id else 0, k, 0, vec(0, 0, 0) }
		G.hq[key] = h
	end
	h[4] += dmg
	if dir then
		h[5] += dir * (push or 0)
	end
end
function Rules.hurt(G: any, t: any, dmg: number, att: any?, k: string, dir: vector?, push: number)
	if t.dead or (t.safe > 0 and k ~= "slag") or (G.tut and t == G.me) or (t.jav and not t.jav.free and k ~= "stuck") then
		return -- nobody can touch you while you fly a javelin
	end
	if att and att ~= t then
		t.dm[att.id] = (t.dm[att.id] or 0) + min(dmg, max(0, t.hp) + t.ar)
	end
	if k == "emp" then
		t.ar *= 0.5
		t.emp = DOWN
		t.hide, t.ram, t.chg, t.bash, t.bite, t.oil, t.over = 0, 0, 0, 0, 0, 0, 0
		if t == G.me then
			G.ui:emp()
		end
	elseif k == "freeze" then
		t.cold = COLD
	elseif k == "acid" then
		t.acid = STICK
		t.acidBy = if att then att.id else nil
	end
	local soak = if k == "stuck" then 0 else min(t.ar, dmg)
	t.ar -= soak
	t.hp -= dmg - soak
	if att then
		t.last = att.id
	end
	t.lastT = G.t
	if dir and push > 0 then
		t.b.v += dir * (push / t.spec.mass)
		if push > 5000 then
			t.b.w += vec(rand(-1, 1), 0, rand(-1, 1)) * (push / t.spec.mass * 0.16)
		end
	end
	if t == G.me then
		G.ui:hurt(dmg, att)
	end
	if t.hp <= 0 then
		G:die(t, att or (if G.t - t.lastT < 8 then G.f[t.last] else nil), k)
	end
end
-- the wreck belongs to whoever did the most damage. If someone or something else struck the last blow, that is told too
function Rules.die(G: any, t: any, att: any?, k: string)
	if t.dead then
		return
	end
	local top, m = nil :: any, 0
	for id, d in t.dm do
		local f = G.f[id]
		if f and f ~= t and (d > m or (d == m and f == att)) then
			m, top = d, f
		end
	end
	top = top or att
	local fin = if top == att or top == t then 0 elseif att then att.id else -1
	G:wreck(t, top, k, fin)
	G.send("k", t.id, if top then top.id else 0, k, fin)
	G:tally(t.id, if top then top.id else nil)
end
function Rules.wreck(G: any, t: any, att: any?, k: string, fin: number)
	local fb = if fin == -1 then { name = if k == "slag" then "The resin" else "The arena" } elseif fin > 0 then G.f[fin] else nil
	t.dead, t.wk = true, true
	if t.jav then
		t.jav.free = true
	end
	t.wt, t.hp, t.back, t.fl = G.t, 0, if t.dummy then 1e9 else 4, F.dead
	local p = t.b.p
	G:boom(p + vec(0, 0.5, 0), 1.75, true)
	G.fx:scrap(p, t.spec)
	G:job(0.22, function()
		G:boom(p + vec(rand(-1.5, 1.5), 1, rand(-1.5, 1.5)), 1, false)
	end)
	if t.m then
		t.m.show(false)
	end
	G.ui:feed(att, t, k, fb)
	if t == G.me then
		G.ui:died(att, k, fb)
	end
end
function Rules.job(G: any, t: number, f: () -> (), s: any?)
	table.insert(G.jobs, { t = t, f = f, s = s })
end
function Rules.boom(G: any, p: vector, s: number, big: boolean?)
	G.fx:explode(p, s)
	G.snd:play(if big then "big" else "boom", p, if big then 1.5 else 1.15, 1 / sqrt(s * 0.8))
end
-- everything within r of a blast. Only the machine that caused it deals the damage
function Rules.blast(G: any, att: any?, p: vector, r: number, dmg: number, k: string, real: boolean)
	if not real then
		return
	end
	for _, t in G:list() do
		if t.dead or t == att or (att and att.team >= 0 and t.team == att.team) then
			continue
		end
		local d = mid(t) - p
		local D = max(0, mag(d) - t.spec.W)
		if D > r then
			continue
		end
		local e, n = 1 - D / r, unit(d)
		G:deal(att, t, dmg * (0.35 + 0.65 * e), k, vec(n.x, abs(n.y) * 0.4 + 0.55, n.z), t.spec.mass * (3 + 6 * e) * (if k == "emp" then 0.15 else 1))
	end
	for _, w in Arena.barrels do
		if w.gone <= 0 and sqrt((w.x - p.x) ^ 2 + (w.z - p.z) ^ 2) < r * 0.9 and abs(w.y - p.y) < 4 then
			G:job(0.12 + random() * 0.15, function()
				G:barrel(w, att, true)
			end)
		end
	end
end
function Rules.barrel(G: any, w: any, att: any?, real: boolean)
	if w.gone > 0 then
		return
	end
	w.gone, w.hp = 24, 5
	local p = vec(w.x, w.y + 0.7, w.z)
	G:boom(p, 1.35)
	if real then
		G.send("x", w.i)
		G:blast(att, p, 8, 34, "barrel", true)
	end
end

-- ---- guns. The nearest foe close to the line of fire gets a little help from the gunner
function Rules.aim(G: any, f: any, cone: number, range: number): (any?, vector)
	local best, bs = nil :: any, 1e9
	local m, d = mid(f), f.b.f
	for _, t in G:list() do
		if not foe(f, t) or t.hide > 0 then
			continue
		end
		local p = mid(t)
		local v = p - m
		local D = mag(v)
		if D > range or D < 0.05 then
			continue
		end
		local an = angle(v / D, d)
		if an > cone + 1.2 / D then
			continue
		end
		local s = an * 40 + D * 0.12
		if s < bs and ray(m.x, m.y + 0.4, m.z, p.x, p.y + 0.3, p.z) >= 1 then
			bs, best = s, t
		end
	end
	return best, d
end
-- a line against one car's box. How far along, or 2
local function box(t: any, A: vector, B: vector): number
	local s, b = t.spec, t.b
	local a = b:into(A - b.p)
	local d = b:into(B - b.p) - a
	local lo, hi = 0, 1
	local function slab(p: number, v: number, m: number, M: number): boolean
		if abs(v) < 1e-6 then
			return p >= m and p <= M
		end
		local u, w = (m - p) / v, (M - p) / v
		if u > w then
			u, w = w, u
		end
		lo, hi = max(lo, u), min(hi, w)
		return true
	end
	if slab(a.x, d.x, -s.W - 0.1, s.W + 0.1) and slab(a.y, d.y, 0.05, s.roof + 0.1) and slab(a.z, d.z, s.zR - 0.1, s.zF + 0.1) and lo <= hi then
		return lo
	end
	return 2
end
function Rules.shoot(G: any, f: any, real: boolean)
	f.gi = f.gi % #f.spec.guns + 1
	local hot = f.hot > 0
	local A = G:muzzle(f, f.gi)
	local t, dir = G:aim(f, 0.15, 85)
	if t then
		local d = mid(t) - A
		dir = unit(d + t.b.v * clamp(mag(d) / 400, 0, 0.2))
	end
	local s = if f.bot then (f.skill or G:D()).miss else 0.013
	dir = unit(dir + vec(rand(-s, s), rand(-s, s) * 0.6, rand(-s, s)))
	local B = A + dir * 95
	local u, hit, br = ray(A.x, A.y, A.z, B.x, B.y, B.z), nil :: any, nil :: any
	for _, e in G:list() do
		if e ~= f and not e.dead then
			local k = box(e, A, B)
			if k < u then
				u, hit = k, e
			end
		end
	end
	for _, w in Arena.barrels do
		if w.gone <= 0 then
			local px, pz = w.x - A.x, w.z - A.z
			local L = px * dir.x + pz * dir.z
			if L > 0 and L < 95 and sqrt((px - dir.x * L) ^ 2 + (pz - dir.z * L) ^ 2) < w.r and abs(A.y + dir.y * L - w.y - 0.6) < 0.8 and L / 95 < u then
				u, br, hit = L / 95, w, nil
			end
		end
	end
	local P = A + dir * (95 * min(1, u))
	G.fx:muzzle(A, dir, hot)
	f.tn = (f.tn or 0) + 1
	if f.tn % 2 == 1 or hot then
		G.fx:tracer(A, P, hot)
	end
	G.snd:play("gun", A, if f == G.me then 0.42 else 0.5, if hot then 0.8 else 1.05)
	if u <= 1 then
		G.fx:hit(P, vec(-dir.x, 0.3, -dir.z), hit ~= nil or br ~= nil, hot)
		if hit then
			G.snd:play("tick", P, 0.5, rand(0.7, 1.3))
		end
	end
	if real then
		if hit then
			G:deal(f, hit, if hot then HIT.hot else HIT.gun, "gun", dir, if hot then 900 else 120)
		end
		if br then
			br.hp -= if hot then 5 else 1
			if br.hp <= 0 then
				G:barrel(br, f, true)
			end
		end
	end
end

-- ---- the rest of the arsenal
function Rules.launch(G: any, f: any, t: any?, p: vector, to: vector, real: boolean, small: boolean, out: vector?)
	local dir = out or to
	table.insert(G.shots, { k = "seek", f = f, t = t, p = p, d = dir, l = 4.2, real = real, tr = 0, lost = 0, s = 26, small = small, to = to, bend = if out then 0.4 else 0, m = G.fx:thing("missile", if small then 0.62 else 1) })
	G.snd:play("whoosh", p, if small then 0.5 else 0.9, if small then 1.5 else 1)
	G.fx:launch(p, dir, small)
end
-- a ball of lightning. It bends toward its target a little and bursts on the first thing it meets
function Rules.orb(G: any, f: any, t: any?, p: vector, dir: vector, real: boolean)
	table.insert(G.shots, { k = "emp", f = f, t = t, p = p, d = dir, l = 2.4, real = real, tr = 0, lost = 0, s = 52, bend = 0, m = G.fx:thing("orb", 1) })
	G.snd:play("zap", p, 0.8, 1.3)
end
function Rules.fly(G: any, dt: number)
	for i = #G.shots, 1, -1 do
		local s = G.shots[i]
		local E_ = s.k == "emp"
		s.l -= dt
		if not E_ then
			s.s = min(58, s.s + 46 * dt)
		end
		local t = s.t
		-- out of the tube first, whichever way it points, and then onto the line it was aimed along
		if s.bend > 0 then
			s.bend -= dt
			s.d = unit(s.d + (s.to - s.d) * (1 - exp(-9 * dt)))
		end
		if t and not t.dead then
			local m = mid(t)
			local d = unit(m - s.p)
			local seen = t.hide <= 0 and ray(s.p.x, s.p.y, s.p.z, m.x, m.y, m.z) >= 1
			s.lost = if seen then max(0, s.lost - dt * 2) else s.lost + dt
			if s.lost > 0.5 then
				s.t = nil
			end
			-- a hard slide shakes them off
			local turn = (if E_ then 1.3 elseif seen then 2.5 else 0.4) * (if abs(dot(t.b.l, t.b.v)) > 5 then 0.28 else 1) * dt
			local an = angle(s.d, d)
			if an > 1e-3 then
				s.d = unit(s.d + (d - s.d) * min(1, turn / an))
			end
		end
		local A = s.p
		s.p += s.d * (s.s * dt)
		local g = ground(s.p.x, s.p.z, s.p.y + 0.6)
		if s.p.y < g + 0.45 and s.l < 4 then
			s.p = vec(s.p.x, lerp(s.p.y, g + 0.5, 0.3), s.p.z)
			s.d = vec(s.d.x, max(s.d.y, 0.02), s.d.z)
		end
		local u = ray(A.x, A.y, A.z, s.p.x, s.p.y, s.p.z)
		for _, e in G:list() do
			if e ~= s.f and not e.dead and not (s.f.team >= 0 and e.team == s.f.team) then
				u = min(u, box(e, A, s.p + s.d * 0.6))
			end
		end
		G.fx:flying(s, dt, G.t)
		if u <= 1 or s.l <= 0 then
			local P = A + (s.p - A) * min(1, u)
			G.fx:drop(s.m)
			table.remove(G.shots, i)
			if E_ then
				G.fx:emp(P)
				G.snd:play("zap", P, 1.5, 0.8)
				G.snd:play("pop", P, 0.8, 0.7)
				G:blast(s.f, P, 4.5, HIT.emp, "emp", s.real)
			else
				G:boom(P, if s.small then 0.6 else 1)
				G:blast(s.f, P, if s.small then 3.4 else 5, if s.small then HIT.small else HIT.seek, "seek", s.real)
			end
		end
	end
	for id, m in G.mines do
		m.l -= dt
		m.arm -= dt
		if m.l <= 0 and m.real then
			G:pop(id, true)
		elseif m.l < -5 then
			G.fx:drop(m.m)
			G.mines[id] = nil
		else
			if m.arm < 0 and random() < dt * 6 then
				G.fx:blink(m.p)
			end
			if m.real and m.arm < 0 then
				for _, t in G:list() do
					if foe(m.f, t) and t.safe <= 0 and mag(t.b.p - m.p) < 3.2 then
						G:pop(id, true)
						break
					end
				end
			end
		end
	end
end
function Rules.mine(G: any, f: any, id: string, p: vector, real: boolean)
	local m = G.fx:thing("icon_mine", 1)
	G.fx:set(m, p + vec(0, 0.14, 0), vec(0, 0, 1))
	G.mines[id] = { id = id, f = f, p = p, m = m, arm = 0.9, l = 45, real = real }
	G.snd:play("clang", p, 0.5, 1.5)
end
function Rules.pop(G: any, id: string, real: boolean)
	local m = G.mines[id]
	if not m then
		return
	end
	G.mines[id] = nil
	G.fx:drop(m.m)
	G:boom(m.p + vec(0, 0.3, 0), 1.15)
	if real then
		G.send("q", id)
		G:blast(m.f, m.p, 6.5, HIT.mine, "mine", true)
	end
end
function Rules.railgun(G: any, f: any, A: vector, B: vector, real: boolean)
	G.fx:rail(A, B)
	G.snd:play("rail", A, 1.2, 1)
	if real then
		for _, t in G:list() do
			if foe(f, t) and box(t, A, B) <= 1 then
				G:deal(f, t, HIT.rail, "rail", unit(B - A) + vec(0, 0.35, 0), t.spec.mass * 7)
				G.fx:explode(mid(t), 0.6)
			end
		end
	end
end

-- ---- the javelin: straight up, over the top, then its owner flies it down
function Rules.javUp(G: any, f: any)
	local p = f.b.p + vec(0, f.spec.roof + 0.6, 0)
	local j = { f = f, p = p, yaw = f.b:yaw(), pit = pi / 2, t = 0, l = 10.5, x = 0, y = 0, d = vec(0, 1, 0), s = 16, free = false, b = false, lk = 0, lt = nil, lo = 0, bp = 0, tr = 0, m = G.fx:thing("javelin", 1.5) }
	table.insert(G.javs, j)
	f.jav = j
	G.fx:lift(p)
	G.snd:play("lift", p, 1.5, 1)
	G.send("jl", f.id)
end
local function heading(yaw: number, pit: number): vector
	return vec(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit))
end
function Rules.javFly(G: any, dt: number)
	for i = #G.javs, 1, -1 do
		local j = G.javs[i]
		local f = j.f
		j.t += dt
		j.l -= dt
		if j.t < 0.95 then
			j.s = min(52, j.s + 62 * dt)
			if not f.dead then
				j.yaw = f.b:yaw()
			end
		elseif j.t < 1.5 then
			j.pit = lerp(j.pit, -0.42, 1 - exp(-7 * dt))
			j.s = lerp(j.s, 34, 1 - exp(-4 * dt))
		else
			local go = j.b and not f.bot and not j.free
			j.s = lerp(j.s, if go then 84 elseif j.p.y > 18 then 36 else 42, 1 - exp(-(if go then 3.2 else 2) * dt))
			local t, bs = nil :: any, if f.bot then 2.2 else 0.42
			j.d = heading(j.yaw, j.pit)
			if not j.free then
				for _, e in G:list() do
					if foe(f, e) and e.hide <= 0 then
						local an = angle(j.d, unit(mid(e) - j.p))
						if an < bs then
							bs, t = an, e
						end
					end
				end
			end
			if not f.bot and not j.free then
				G:javLock(j, dt)
			end
			local home = go and j.lk >= 1 and j.lt ~= nil
			local own = if f.bot then 0 elseif home then 0.12 else 1
			j.yaw -= j.x * 2.1 * own * dt
			j.pit = clamp(j.pit + j.y * 1.7 * own * dt, -1.45, 0.4)
			-- it leans toward whoever is nearly in front of it. A bot's javelin steers only this way, and not very well
			local function toward(T: any, lead: number, k: number, lo: number)
				local b = mid(T) + T.b.v * lead - j.p
				j.yaw += clamp(wrap(atan2(b.x, b.z) - j.yaw), -k, k)
				j.pit = clamp(j.pit + clamp(atan2(b.y, sqrt(b.x * b.x + b.z * b.z)) - j.pit, -k, k), lo, 0.6)
			end
			if home then
				local L = mag(mid(j.lt) - j.p)
				toward(j.lt, min(0.8, L / max(30, j.s)), (if L < 30 then 9 else 5) * dt, -1.5)
			elseif t then
				toward(t, 0.15, (if f.bot then 0.5 + 0.25 * (G.lv - 1) else 0.75) * dt, -1.5)
			end
			if j.free then
				j.pit = max(-1.4, j.pit - 1.2 * dt)
			end
			if j.p.y > 46 then
				j.pit = min(j.pit, -0.1)
			end
		end
		j.d = unit(heading(j.yaw, j.pit))
		local A = j.p
		j.p += j.d * (j.s * dt)
		local B = j.p + j.d * 0.9
		local e = Arena.edge(j.p.x, j.p.z)
		if e > EDGE - 3 and j.p.y > 13 then
			j.p = Arena.inside(j.p, 3)
		end
		local u = if j.t < 0.5 or (j.t < 1.2 and j.p.y > 14) or (e > EDGE - 3.5 and j.p.y > 13) then 2 else ray(A.x, A.y, A.z, B.x, B.y, B.z)
		for _, t in G:list() do
			if t ~= f and not t.dead and not (f.team >= 0 and t.team == f.team) then
				u = min(u, box(t, A, B))
			end
		end
		G.fx:set(j.m, j.p, j.d)
		j.tr += j.s * dt
		while j.tr > 0.9 do
			j.tr -= 0.9
			G.fx:jet(j.p, j.d)
		end
		if u <= 1 or j.l <= 0 or j.stop then
			local P = if u <= 1 then A + (B - A) * u else A
			table.remove(G.javs, i)
			G.fx:drop(j.m)
			if f.jav == j then
				f.jav, f.cool, f.let, f.safe = nil, 0.7, true, max(f.safe, 0.8)
			end
			G:javHit(P)
			G.send("jx", f.id, P)
			G:blast(f, P, 10, HIT.jav, "jav", true)
			if f == G.me then
				G.ui:javDone(P)
			end
		end
	end
end
-- looking at someone long enough locks on: the box closes in, the beeps run together, and then it is one steady tone
function Rules.javLock(G: any, j: any, dt: number)
	local f = j.f
	local function see(e: any): (boolean, number)
		local b = mid(e) - j.p
		local L = mag(b)
		local an = angle(j.d, unit(b))
		return foe(f, e) and e.hide <= 0 and L < 120 and an < 0.30 and ray(j.p.x, j.p.y, j.p.z, mid(e).x, mid(e).y + 0.4, mid(e).z) >= 1, an
	end
	if j.lt and see(j.lt) then
		j.lo = 0
	elseif j.lt then
		j.lo += dt
		if j.lo > 0.4 then
			j.lt, j.lk = nil, 0
		end
	end
	if not j.lt then
		local n, s = nil, 9
		for _, e in G:list() do
			local ok, an = see(e)
			if ok and an < s then
				s, n = an, e
			end
		end
		if n then
			j.lt, j.lk, j.lo, j.bp = n, 0, 0, 0
		end
	end
	if not j.lt then
		return
	end
	if j.lo <= 0 then
		j.lk = min(1, j.lk + dt / 1.05)
	elseif j.lk < 1 then
		j.lk = max(0, j.lk - dt)
	end
	if f == G.me then
		j.bp -= dt
		if j.bp <= 0 then
			if j.lk >= 1 then
				j.bp = 0.24
				G.snd:play("tone", nil, 0.42, 1)
			else
				j.bp = lerp(0.30, 0.07, j.lk)
				G.snd:play("beep", nil, 0.42, 1)
			end
		end
	end
end
function Rules.javHit(G: any, P: vector)
	G:boom(P + vec(0, 0.3, 0), 2.1, true)
	G.fx:ringOut(P + vec(0, 0.2, 0), 16, 0.5, Color3.fromRGB(255, 154, 224))
end
-- javelins other people are flying
function Rules.javSee(G: any, L: { any }?, dt: number)
	if L then
		local seen = {}
		for _, x in L do
			local f = G.f[x[1]]
			if f and f ~= G.me and not (f.loc and f.bot) then
				seen[x[1]] = true
				local m = G.rj[x[1]]
				if not m then
					m = { p = x[2], m = G.fx:thing("javelin", 1.5), tr = 0 }
					G.rj[x[1]] = m
				end
				m.to, m.d = x[2], unit(x[3])
			end
		end
		for id, m in G.rj do
			if not seen[id] then
				G.fx:drop(m.m)
				G.rj[id] = nil
			end
		end
	end
	for _, m in G.rj do
		m.to += m.d * (36 * dt)
		m.p += (m.to - m.p) * (1 - exp(-14 * dt))
		G.fx:set(m.m, m.p, m.d)
		m.tr += 36 * dt
		while m.tr > 0.9 do
			m.tr -= 0.9
			G.fx:jet(m.p, m.d)
		end
	end
end

function Rules.use(G: any, f: any)
	local k = f.sel
	if f.jav then
		return
	end
	local mine = f == G.me
	if f.emp > 0 or f.cool > 0 or f.am[k] <= 0 then
		if mine and not f.dry and (f.emp > 0 or f.cool <= 0) then
			f.dry = true
			G.snd:play("empty", nil, 0.7, 1)
		end
		return
	end
	f.am[k] -= 1
	if k == "seek" then
		f.cool = 0.45
		local t, dir = G:aim(f, 0.5, 120)
		if t then
			dir = f.b.f
		end
		local p, out = G:pod(f, f.am.seek)
		dir = unit(dir + vec(0, 0.06, 0))
		G:launch(f, t, p, dir, true, false, out)
		G.send("s", f.id, if t then t.id else 0, p, dir, out)
	elseif k == "ammo" then
		f.cool, f.hot = 0.5, 8
		G.snd:play("clang", f.b.p, 0.7, 0.8)
	elseif k == "rail" then
		f.cool, f.chg = 1.5, 0.65
		G.snd:play("charge", f.b.p, 0.7, 1)
		G.send("c", f.id)
	elseif k == "mine" then
		f.cool = 0.45
		local p = f.b.p + f.b.f * (f.spec.zR - 0.8)
		p = vec(p.x, ground(p.x, p.z, p.y + 0.8), p.z)
		G.mk += 1
		local id = f.id .. "-" .. G.mk % 99
		G:mine(f, id, p, true)
		G.send("n", f.id, id, p)
	elseif k == "emp" then
		f.cool = 0.9
		local t, dir = G:aim(f, 0.32, 90)
		local p = G:muzzle(f, f.gi)
		if t then
			dir = unit(mid(t) - p)
		end
		G:orb(f, t, p, dir, true)
		G.send("o", f.id, if t then t.id else 0, p, dir)
	elseif k == "jav" then
		f.cool = 1
		G:javUp(f)
	elseif k == "bash" then
		f.cool, f.bash, f.tb = 0.6, BASH, 1
		table.clear(f.hitB)
		G.snd:play("clang", f.b.p, 1.1, 0.55)
		G.snd:play("crash", f.b.p, 0.5, 1.5)
	end
end
function Rules.cycle(G: any, f: any, n: number)
	local i = WI[f.sel] - 1
	for _ = 1, #WK do
		i = (i + n) % #WK
		if f.am[WK[i + 1]] > 0 then
			f.sel = WK[i + 1]
			return
		end
	end
end
-- is Q in the stream from A along D? 0 if not, else how hard it is hit: a little less far away. It widens, but not like a cone
local function doused(A: vector, D: vector, Q: vector, R: number): number
	local v = Q - A
	local L, u = mag(v), dot(v, D)
	if L > R or u <= 0 or sqrt(max(0, L * L - u * u)) > min(1 + u * 0.48, 3.4 + u * 0.085) then
		return 0
	end
	return 1 - 0.35 * L / R
end
-- which way the stream points: ahead, bent a little toward whoever is in it
function Rules.hose(G: any, f: any, p: vector, R: number): vector
	local t, d = G:aim(f, 0.12, R)
	return if t then unit(mid(t) - p + vec(0, 0.3, 0)) else d
end

-- ---- specials: one to a vehicle
function Rules.special(G: any, f: any)
	if f.sp < 1 or f.dead or f.jav then
		return
	end
	if f.emp > 0 then
		if f == G.me then
			G.snd:play("empty", nil, 0.8, 1)
		end
		return
	end
	local k, x, z, id = f.spec.act, 0, 0, 0
	if k == "artillery" then
		local t, v = G:aim(f, 0.6, 110)
		local p = if t then t.b.p + t.b.v * 0.8 else f.b.p + v * 32
		x, z = p.x, p.z
	elseif k == "hook" then
		local t = G:aim(f, 0.4, 48)
		if not t then
			if f == G.me then
				G.snd:play("empty", nil, 0.8, 1)
				G.ui:toast("Nobody in front to hook")
			end
			return
		end
		id = t.id
	end
	f.sp = 0
	G.send("u", f.id, x, z, id)
	G:act(f, x, z, true, id)
end
function Rules.act(G: any, f: any, x: number, z: number, real: boolean, id: number)
	local p, A = f.b.p, f.spec.act
	if A == "vanish" then
		f.hide, f.ambush = 6, 6
		G.snd:play("hide", p, 1, 1)
		G.fx:vanish(p)
	elseif A == "ram" then
		f.ram, f.rammed = 2, {}
		G.snd:play("whoosh", p, 1.4, 0.7)
		G.fx:ringOut(p, 5, 0.35, Color3.fromRGB(255, 176, 112))
	elseif A == "artillery" then
		local seed = x * 13.7 + z * 7.1
		for i = 0, 5 do
			local a, r = i * 2.4 + seed, if i > 0 then 2 + ((i * 37 + abs(seed) * 3) % 4.5) else 0
			local X, Z = x + cos(a) * r, z + sin(a) * r
			G:job(i * 0.16, function()
				local m = mid(f)
				G.fx:mortar(m + vec(0, 1.6, 0))
				G.snd:play("pop", m, 0.8, 1.3)
			end)
			G:job(0.75 + i * 0.24, function()
				local y = ground(X, Z, 30)
				G:boom(vec(X, y + 0.4, Z), 1.25)
				G:blast(f, vec(X, y, Z), 7, HIT.artillery, "artillery", real)
			end, { x = X, z = Z })
		end
		G.fx:ringOut(vec(x, ground(x, z, 9), z), 8, 1.6, Color3.fromRGB(255, 90, 58))
	elseif A == "scream" then
		G.fx:scream(p + vec(0, 0.8, 0), 22)
		G.snd:play("scream", p, 1.7, 1)
		G:blast(f, p, 22, HIT.scream, "scream", real)
	elseif A == "swarm" then
		-- eight small rockets, shared out between whoever is near
		local L = {}
		for _, t in G:list() do
			if foe(f, t) and t.hide <= 0 and mag(t.b.p - p) < 85 then
				table.insert(L, t)
			end
		end
		table.sort(L, function(a, b)
			return mag(a.b.p - p) < mag(b.b.p - p)
		end)
		local n = min(4, #L)
		for i = 0, 7 do
			G:job(0.02 + i * 0.085, function()
				if f.dead then
					return
				end
				local D, y = f.b.f, (i - 3.5) * 0.11
				local P, out = G:pod(f, i)
				G:launch(f, if n > 0 then L[i % n + 1] else nil, P, unit(vec(D.x * cos(y) + D.z * sin(y), D.y + 0.16, D.z * cos(y) - D.x * sin(y))), real, true, out)
			end)
		end
	elseif A == "bite" then
		f.bite = 3.2
		table.clear(f.hitB)
		G.snd:play("whoosh", p, 1.4, 1.25)
		G.fx:ringOut(p, 5, 0.35, Color3.fromRGB(255, 64, 48))
	elseif A == "oil" then
		f.oil, f.od = 4, 0
		G.snd:play("clang", p, 0.8, 0.6)
	elseif A == "over" then
		f.hot, f.over, f.heat, f.jam = 6, 6, 0, false
		G.snd:play("clang", p, 1.1, 0.7)
		G.fx:ringOut(p, 4.5, 0.35, Color3.fromRGB(255, 176, 64))
	elseif A == "freeze" then
		G.snd:play("hide", p, 1.5, 1.5)
		G.fx:freeze(p)
		G:blast(f, p, 20, HIT.freeze, "freeze", real)
	elseif A == "hook" then
		local t = G.f[id]
		if t and not t.dead then
			table.insert(G.ropes, { f = f, t = t, a = 0, real = real, on = false, m = G.fx:thing("rope", 1) })
			G.snd:play("whoosh", p, 1.1, 0.8)
		end
	end
end
-- the tow cable: out in a fifth of a second, a clang, then the winch
function Rules.rope(G: any, dt: number)
	for i = #G.ropes, 1, -1 do
		local r = G.ropes[i]
		local f, t = r.f, r.t
		r.a += dt
		local A = f.b.p + f.b:out(vec(0, f.spec.sill + 0.5, f.spec.zF))
		local k = min(1, r.a / 0.2)
		local B = A + (mid(t) - A) * k
		G.fx:cable(r.m, A, B)
		if k >= 1 and not r.on then
			r.on = true
			G.snd:play("clang", B, 1.3, 0.7)
			G.snd:play("crash", B, 0.9, 1)
			G.fx:sparks(B, 16)
			if r.real then
				local L = mag(A - B)
				G:deal(f, t, HIT.hook, "hook", unit(unit(A - B) + vec(0, 0.30, 0)), t.spec.mass * clamp(L * 0.75, 7, 14))
			end
		end
		if r.a > 0.75 or f.dead or t.dead then
			G.fx:drop(r.m)
			table.remove(G.ropes, i)
		end
	end
end
-- oil on the floor. Everyone sees the same patches, and whoever moves a car decides whether it slid
function Rules.slick(G: any, dt: number)
	for _, f in G:list() do
		if f.oil > 0 and not f.dead then
			f.oil -= dt
			f.od -= mag(f.b.v) * dt + dt * 2
			if f.od <= 0 then
				f.od = 1.5
				local p = f.b.p + f.b:out(vec(rand(-0.5, 0.5), 0.3, f.spec.zR - 0.3))
				local y = ground(p.x, p.z, p.y + 0.6)
				if p.y - y < 2 then
					table.insert(G.oils, { p = vec(p.x, y, p.z), f = f, l = 11, r = rand(1.5, 2.1), k = 0, m = G.fx:thing("oil", 1), yaw = rand(0, 6) })
					if #G.oils > 90 then
						G.fx:drop(table.remove(G.oils, 1).m)
					end
				end
			end
		end
	end
	for i = #G.oils, 1, -1 do
		local o = G.oils[i]
		o.l -= dt
		o.k = min(1, o.k + dt * 5)
		if o.l <= 0 then
			G.fx:drop(o.m)
			table.remove(G.oils, i)
			continue
		end
		G.fx:patch(o)
		for _, t in G:list() do
			if t.loc and not t.dead and t.slip <= 0 and t.safe <= 0 and foe(o.f, t) and t.b:grounded() and mag(t.b.v) > 5 and flat(t.b.p, o.p) < o.r + 0.5 and abs(t.b.p.y - o.p.y) < 1 then
				t.slip, t.sd = 1.3, if random() < 0.5 then -1 else 1
				G:hurt(t, 8, o.f, "oil", nil, 0)
				G.snd:play("tick", t.b.p, 1, 0.5)
			end
		end
	end
end
function Rules.take(G: any, p: any, f: any, nk: string?, ns: number?)
	local k = p.k
	p.back, p.ch = FRESH, G.t
	if nk and ns and Arena.spots[ns] then
		p.nk, p.ns = nk, ns
	end
	if f.loc then
		if k == "heal" then
			f.hp = min(f.max, f.hp + f.max * 0.4)
		elseif k == "armor" then
			f.ar = ARMOR
		elseif k == "turbo" then
			f.tb = 1
		else
			local none = f.am[f.sel] <= 0
			f.am[k] = min(WEAPONS[k].max, f.am[k] + WEAPONS[k].give)
			if none then
				f.sel = k
			end
		end
	end
	local at = vec(p.x, p.y, p.z)
	G.snd:play(if k == "heal" or k == "armor" then "heal" else "get", at, 0.8, 1)
	G.fx:taken(at, k)
	if f == G.me then
		G.ui:got(k)
	end
end

-- ---- what other machines tell us. own: whether the sender may speak for that fighter
function Rules.hear(G: any, own: (any) -> boolean, k: string, ...: any)
	local x = { ... }
	local function mover(i: number): any?
		local f = G.f[x[i]]
		return if f and own(f) then f else nil
	end
	if k == "h" then
		for _, h in x[1] do
			local t, s = G.f[h[1]], G.f[h[2]]
			if t and t.loc and not t.dead then
				local P = mag(h[5])
				G:hurt(t, clamp(h[4], 0, 110), s, h[3], if P > 0 then h[5] / P else nil, min(P, t.spec.mass * 14))
			end
		end
	elseif k == "k" then
		local t = mover(1)
		if t and not t.wk then
			G:wreck(t, G.f[x[2]], x[3], x[4])
			G:tally(t.id, if G.f[x[2]] then x[2] else nil)
		end
	elseif k == "s" then
		local f = mover(1)
		if f then
			G:launch(f, G.f[x[2]], x[3], unit(x[4]), false, false, unit(x[5]))
		end
	elseif k == "n" then
		local f = mover(1)
		if f then
			G:mine(f, x[2], x[3], false)
		end
	elseif k == "q" then
		G:pop(x[1], false)
	elseif k == "x" then
		local w = Arena.barrels[x[1]]
		if w then
			G:barrel(w, nil, false)
		end
	elseif k == "g" then
		local p, f = Arena.pads[x[1]], G.f[x[2]]
		if p and f then
			if f.loc and not f.bot then
				p.nk, p.ns, p.ch = x[3], x[4], G.t
			else
				G:take(p, f, x[3], x[4])
			end
		end
	elseif k == "sl" then
		G.fx:slam(x[1], x[2])
		G.snd:play("big", x[1], 1.1, 1.5)
	elseif k == "c" then
		local f = mover(1)
		if f then
			G.snd:play("charge", f.b.p, 0.7, 1)
		end
	elseif k == "r" then
		local f = mover(1)
		if f then
			G:railgun(f, x[2], x[3], false)
		end
	elseif k == "o" then
		local f = mover(1)
		if f then
			G:orb(f, G.f[x[2]], x[3], unit(x[4]), false)
		end
	elseif k == "jl" then
		local f = mover(1)
		if f then
			G.fx:lift(f.b.p + vec(0, f.spec.roof, 0))
			G.snd:play("lift", f.b.p, 1.5, 1)
		end
	elseif k == "jx" then
		if mover(1) then
			G:javHit(x[2])
		end
	elseif k == "u" then
		local f = mover(1)
		if f then
			G:act(f, x[2], x[3], false, x[4])
		end
	end
end

-- ---- a moment of the game
function Rules.step(G: any, dt: number)
	G.t += dt
	if G.over > 0 then
		G.over -= dt
		if G.host and not G.next and G.vote and G.over <= Rules.LOCK then
			G:settle()
		end
		if G.over <= 0 then
			if G.host then
				G:begin()
			else
				G.over = 0.01
			end
		end
	elseif not G.tut then
		G.left = max(0, G.left - dt)
		if G.host and G.left <= 0 then
			G:finish()
		end
	end
	for _, p in if G.tut then G.tut.pads else Arena.pads do
		if p.back > 0 and p.s ~= 0 then
			p.back = max(0, p.back - dt)
			if p.back <= 0 then
				if p.ns > 0 then
					Arena.lay(p, p.nk, p.ns)
				end
				G.fx:ringOut(vec(p.x, p.y + 0.1, p.z), 2.6, 0.4, G.fx:colour(p.k))
			end
		end
	end
	for _, w in Arena.barrels do
		if w.gone > 0 then
			w.gone -= dt
			if w.gone <= 0 then
				w.gone, w.hp = 0, 5
			end
		end
	end
	for i = #G.jobs, 1, -1 do
		local j = G.jobs[i]
		if j.s and j.t < 0.75 and j.t > 0 then
			G.fx:shell(vec(j.s.x + j.t * 9, ground(j.s.x, j.s.z, 30) + j.t * 62, j.s.z))
		end
		j.t -= dt
		if j.t <= 0 then
			table.remove(G.jobs, i)
			j.f()
		end
	end
	local L = G:list()
	for _, f in L do
		if f.loc and f.bot then
			if f.dummy then
				f.b.ctl.hand = 1
			else
				G:think(f, dt)
			end
		end
	end
	for _, f in L do
		G:live(f, dt)
	end
	for i = 1, #L do
		for j = i + 1, #L do
			local A, B = L[i], L[j]
			if A.dead or B.dead or (not A.loc and not B.loc) then
				continue
			end
			local x, y = if A.loc then A else B, if A.loc then B else A
			if mag(x.b.pos - y.b.pos) > 8 then
				continue
			end
			local va, vb = x.b.v, y.b.v
			local pp, vv, ww = y.b.pos, y.b.v, y.b.w
			local dv = Vehicle.bump(x.b, y.b)
			if not y.loc then
				y.b.pos, y.b.v, y.b.w = pp, vv, ww
			end
			if dv > 3 then
				G:clash(x, y, dv, va, vb)
			end
		end
	end
	G:fly(dt)
	G:javFly(dt)
	G:rope(dt)
	G:slick(dt)
	G:javSee(nil, dt)
	if G.online then
		if next(G.hq) and G.t - (G.ht or 0) > 0.07 then
			G.ht = G.t
			local o = {}
			for _, h in G.hq do
				table.insert(o, h)
			end
			table.clear(G.hq)
			G.send("h", o)
		end
		G:tell()
	else
		table.clear(G.hq)
	end
end
function Rules.clash(G: any, x: any, y: any, dv: number, va: vector, vb: vector)
	local p = (x.b.p + y.b.p) * 0.5 + vec(0, 0.7, 0)
	G.fx:hit(p, vec(rand(-1, 1), 1, rand(-1, 1)), true, false)
	G.fx:sparks(p, min(16, dv))
	G.fx:jolt(p, min(0.5, dv * 0.02))
	G.snd:play("crash", p, min(1.3, dv / 14), 1)
	local d = y.b.p - x.b.p
	local dir = unit(vec(d.x, 0, d.z))
	local ax, bx = dot(va, dir), -dot(vb, dir)
	for _, q in { { x, y, ax, bx, dir }, { y, x, bx, ax, -dir } } do
		local s, t, v, u, D = q[1] :: any, q[2] :: any, q[3] :: number, q[4] :: number, q[5] :: vector
		if not s.loc or not foe(s, t) then
			continue
		end
		if s.ram > 0 and not s.rammed[t.id] then
			s.rammed[t.id] = true
			G:deal(s, t, HIT.ram, "ram", D + vec(0, 0.7, 0), t.spec.mass * 13)
			G:boom(p, 1)
		elseif s.bite > 0 and v > 4 and (s.hitB[t.id] or 0) <= G.t then
			s.hitB[t.id] = G.t + 1
			G:deal(s, t, HIT.bite, "bite", D + vec(0, 0.35, 0), t.spec.mass * 7)
			s.hp = min(s.max, s.hp + 55)
			G.snd:play("heal", p, 0.8, 1)
			G.fx:ringOut(p, 4, 0.3, Color3.fromRGB(255, 48, 32))
			G.fx:sparks(p, 18, Color3.fromRGB(255, 60, 40))
		elseif s.bash > 0 and s.b.turbo and v > 4 and (s.hitB[t.id] or 0) <= G.t then
			s.hitB[t.id] = G.t + 1.1
			local e = clamp(v / 26, 0.55, 1.2)
			G:deal(s, t, HIT.bash * e, "bash", D + vec(0, 1.05, 0), t.spec.mass * 12.5 * e)
			G.fx:slam(p, D)
			G.snd:play("big", p, 1.1, 1.5)
			G.snd:play("crash", p, 1.4, 0.7)
			G.send("sl", p, D)
		elseif v > 9 and v > u then
			G:deal(s, t, (v - 7) * 0.55 * clamp(sqrt(s.spec.mass / t.spec.mass), 0.6, 1.7), "ram", D, 0)
		end
	end
end

-- ---- a car somebody else moves: where it was a moment ago, smoothly. States: { t, p, l, u, f, v, st, hp, fl, sel, ar }
function Rules.sample(G: any, f: any): any
	local S = f.states
	if not S or #S == 0 then
		return nil
	end
	local t = os.clock() - f.off - 0.11
	local i = #S
	while i > 1 and S[i].t > t do
		i -= 1
	end
	local A, B = S[i], S[i + 1]
	if B then
		if flat(A.p, B.p) > 14 then
			return B
		end
		local u = clamp((t - A.t) / max(1e-3, B.t - A.t), 0, 1)
		local n, w = unit(A.f + (B.f - A.f) * u), unit(A.u + (B.u - A.u) * u)
		local l = unit(cross(w, n))
		return { p = A.p + (B.p - A.p) * u, f = n, l = l, u = cross(n, l), v = A.v + (B.v - A.v) * u, st = A.st + (B.st - A.st) * u, hp = B.hp, fl = B.fl, sel = B.sel, ar = B.ar }
	end
	local dt = clamp(t - A.t, 0, 0.25)
	local r = table.clone(A)
	r.p = A.p + vec(A.v.x * dt, A.v.y * dt * 0.5, A.v.z * dt)
	return r
end
function Rules.state(G: any, f: any, s: any, sent: number)
	local now = os.clock()
	f.states = f.states or {}
	f.off = if f.off and sent >= (f.lastS or 0) then min(f.off + 0.0002, now - sent) else now - sent
	f.lastS, s.t = sent, sent
	table.insert(f.states, s)
	if #f.states > 20 then
		table.remove(f.states, 1)
	end
end
local function follow(f: any, s: any, dt: number)
	local b, c = f.b, f.spec
	b.p, b.l, b.u, b.f, b.v, b.st = s.p, s.l, s.u, s.f, s.v, s.st
	b.pos = b.p + b:out(vec(0, c.hcg, b.zc))
	local vf = b:vf()
	for i, w in b.wheels do
		local at = b.p + b:out(vec(w.lx, 0, w.lz + b.zc))
		local g = ground(at.x, at.z, at.y + 0.7)
		w.on = at.y - g < 0.25
		w.u += (clamp(g - at.y, -0.12, 0.12) - w.u) * min(1, dt * 12)
		w.rot += vf / (if i < 3 then c.R else c.Rr) * dt
	end
	b.rpm = 1000 + (c.red - 1000) * clamp((abs(vf) % 13) / 13 * 0.7 + abs(vf) / c.vmax * 0.3, 0, 1)
	b.thr = 0.7
end

function Rules.live(G: any, f: any, dt: number)
	local b, me = f.b, f == G.me
	local fx, snd = G.fx, G.snd
	if f.loc then
		if f.dead then
			f.back -= dt
			f.fl = F.dead
			if f.back <= 0 and G.over <= 0 and not f.hold then
				G:spawn(f)
			end
			return
		end
		local w, k = f.want, b.ctl
		if G.over > 0 then
			k.throttle, k.brake, k.hand = 0, 0, 1
			w.gun, w.fire, w.turbo = false, false, false
		end
		if f.jav then
			f.sh = (f.sh or 0) - dt
			if f.sh < 0 then
				f.sh = 0.7
				fx:ringOut(b.p + vec(0, 0.3, 0), 4.4, 0.7, Color3.fromRGB(127, 216, 255))
				fx:ringOut(b.p + vec(0, 1.5, 0), 3.4, 0.7, Color3.fromRGB(127, 216, 255))
			end
			k.throttle, k.brake, k.steer, k.hand = 0, 0, 0, if abs(b:vf()) > 1 then 0 else 1
			w.gun, w.turbo, w.sp = false, false, false
			if not w.fire then
				f.jav.arm = true
			elseif f.jav.arm and f.jav.t > 1.5 and not f.bot then
				f.jav.stop = true
			end
			w.fire = false
		end
		if not w.fire then
			f.let = false
		elseif f.let then
			w.fire = false -- the button has to come up after a javelin before it fires again
		end
		local tb = w.turbo and f.tb > 0 and k.throttle > 0.2
		f.tb = clamp(f.tb + (if tb then -dt * 0.30 else dt * 0.055), 0, 1)
		if f.tb <= 0 then
			w.turbo = false
		end
		b.turbo = tb or f.ram > 0 or f.bite > 0
		if f.bite > 0 then
			k.throttle = max(k.throttle, 0.7)
			b.v += b.f * (13 * dt)
		end
		if f.cold > 0 then
			k.throttle *= 0.4
			b.turbo = false
			b.v *= 1 - 1.5 * dt
		end
		if f.slip > 0 then
			b.w += vec(0, (f.sd * 5.2 - b.w.y) * min(1, 8 * dt), 0)
			k.steer, b.turbo = 0, false
		end
		if f.ram > 0 then
			k.throttle, k.brake = 1, 0
			b.v += b.f * (26 * dt)
		end
		b:run(dt)
		for _, e in b.events do
			if e.type == "barrel" then
				G:barrel(e.o.barrel, f, true)
				G:deal(nil, f, 8, "barrel")
			elseif e.dv > 5 and e.type ~= "car" then
				fx:jolt(e.p, min(0.45, e.dv * 0.018))
				snd:play("crash", e.p, min(1, e.dv / 18), if e.type == "ground" then 0.7 else 1)
				fx:scrape(e.p, b.v, e.type == "ground", e.dv)
			end
		end
		table.clear(b.events)
		if f.dead then
			return
		end
		for _, q in { "safe", "cool", "hot", "hide", "ram", "bite", "over", "cold", "slip", "emp", "bash", "acid" } do
			f[q] -= dt
		end
		f.ambush = if f.hide > 0 then 1 elseif f.ambush > 0 then f.ambush - dt * 12 else 0
		if f.acid > 0 then
			f.at -= dt
			if f.at <= 0 then
				f.at = 0.25
				G:hurt(f, HIT.burn, G.f[f.acidBy or 0], "burn", nil, 0)
				if f.dead then
					return
				end
			end
		end
		if f.emp <= 0 then
			f.sp = min(1, f.sp + dt / 24)
		end
		if Arena.pit > 0 and sqrt(b.p.x ^ 2 + b.p.z ^ 2) < Arena.pit + 1 and b.p.y < -5.4 then
			f.burn -= dt
			if f.burn <= 0 then
				f.burn = 0.25
				G:hurt(f, 4, nil, "slag", nil, 0)
				if f.dead then
					return
				end
			end
		end
		-- guns run hot rather than dry
		local gun = (w.gun and not f.jam) or false
		f.heat = clamp(f.heat + (if gun and f.over <= 0 then dt * 0.19 else -dt * 0.42), 0, 1)
		if f.heat >= 1 then
			f.jam = true
			if me then
				snd:play("clang", nil, 0.4, 0.6)
			end
		elseif f.heat < 0.25 then
			f.jam = false
		end
		local ac = w.fire and f.sel == "acid" and f.am.acid > 0 and f.emp <= 0
		local fl = w.fire and f.sel == "fire" and f.am.fire > 0 and f.emp <= 0
		if ac or fl then
			local q = if ac then "acid" else "fire"
			f.am[q] = max(0, f.am[q] - dt)
			f.ft = (f.ft or 0) - dt
			if f.ft <= 0 then
				f.ft = 0.1
				local A, D = mid(f), b.f
				for _, t in G:list() do
					if foe(f, t) then
						local r = doused(A, D, mid(t), if ac then 54 else 45)
						if r > 0 and Arena.clear(b.p, t.b.p, 1) then
							G:deal(f, t, (if ac then HIT.acid else HIT.fire) * r, q)
						end
					end
				end
				if fl then
					for _, u in Arena.barrels do
						local at = vec(u.x, u.y + 0.7, u.z)
						if u.gone <= 0 and doused(A, D, at, 40) > 0 and Arena.clear(b.p, vec(u.x, u.y, u.z), 0.8) then
							G:barrel(u, f, true)
						end
					end
				end
			end
		elseif w.fire and (not SPRAY[f.sel] or f.emp > 0) then
			G:use(f)
		end
		if not w.fire then
			f.dry = false
		end
		if f.chg > 0 then
			f.chg -= dt
			if f.chg <= 0 then
				local t, D = G:aim(f, 0.09, 160)
				local A = G:muzzle(f, f.gi)
				if t then
					D = unit(mid(t) - A)
				end
				local B = A + D * 170
				B = A + D * (170 * min(1, ray(A.x, A.y, A.z, B.x, B.y, B.z)))
				G:railgun(f, A, B, true)
				b.v -= D * 4
				G.send("r", f.id, A, B)
			end
		end
		if w.sp then
			w.sp = false
			G:special(f)
		end
		if G.over <= 0 and not f.dummy then
			for _, p in if G.tut then G.tut.pads else Arena.pads do
				if p.back <= 0 and abs(p.y - b.p.y) < 2 and sqrt((p.x - b.p.x) ^ 2 + (p.z - b.p.z) ^ 2) < 2.7 then
					if (p.k == "heal" and f.hp >= f.max) or (p.k == "armor" and f.ar >= ARMOR) or (p.k == "turbo" and f.tb > 0.98) then
						continue
					end
					if G.tut then
						G:take(p, f)
					elseif G.host then
						local nk, ns = G:draw(p)
						G:take(p, f, nk, ns)
						G.send("g", p.i, f.id, nk, ns)
					else
						G:take(p, f)
						G.send("g", p.i, f.id)
					end
				end
			end
		end
		local n = 0
		if gun then n += F.gun end
		if fl then n += F.flame end
		if ac then n += F.acid end
		if b.turbo then n += F.turbo end
		if f.hide > 0 then n += F.hide end
		if f.ram > 0 then n += F.ram end
		if k.hand > 0.5 then n += F.hand end
		if f.hot > 0 then n += F.hot end
		if f.chg > 0 then n += F.charge end
		if f.safe > 0 or (f.jav and not f.jav.free) then n += F.new end
		if f.bash > 0 then n += F.bash end
		if f.emp > 0 then n += F.emp end
		if f.acid > 0 then n += F.goo end
		if (k.brake > 0.12 and b:vf() > -0.5) or k.hand > 0.5 then n += F.brk end
		if f.bite > 0 then n += F.bite end
		if f.cold > 0 then n += F.cold end
		if f.slip > 0 then n += F.slip end
		f.fl = n
	else
		local s = G:sample(f)
		if not s then
			if f.m then
				f.m.show(false)
			end
			f.dead = true
			return
		end
		f.fl, f.hp, f.ar, f.sel = s.fl, clamp(s.hp, 0, f.max), clamp(s.ar, 0, ARMOR), s.sel
		if has(f.fl, F.dead) then
			f.dead = true
			if f.m then
				f.m.show(false)
			end
			return
		end
		if f.dead then
			if G.t - (f.wt or -9) < 0.5 then
				return
			end
			f.dead, f.wk = false, false
			if f.m then
				f.m.show(true)
				f.m.hurt(0)
			end
		end
		b.ctl.hand = if has(f.fl, F.hand) then 1 else 0
		follow(f, s, dt)
		b.turbo = has(f.fl, F.turbo)
		for q, bit in { hide = F.hide, ram = F.ram, hot = F.hot, emp = F.emp, bash = F.bash, bite = F.bite, cold = F.cold, slip = F.slip, safe = F.new } do
			f[q] = if has(f.fl, bit) then 1 else 0
		end
	end
	-- ---- what everyone sees
	local fl = f.fl
	local yn = b:yaw()
	local yr = wrap(yn - (f.yo or yn)) / max(dt, 1e-3)
	f.yo = yn
	f.yr += (clamp(yr, -3, 3) - f.yr) * min(1, dt * 9)
	-- a gun on a turret follows whoever it would hit
	if f.spec.tu then
		f.ta = (f.ta or 0) - dt
		if f.ta < 0 then
			f.ta = 0.08
			local t = G:aim(f, 0.15, 85)
			f.ty = if t then wrap(atan2(t.b.p.x - b.p.x, t.b.p.z - b.p.z) - yn) else 0
		end
		f.tyaw += (f.ty - f.tyaw) * min(1, dt * 9)
	end
	if f.spec.bike then
		f.lean += (-math.atan(b:vf() * f.yr / 9.8) * 0.72 - f.lean) * min(1, dt * 7)
	end
	if has(fl, F.gun) then
		f.gt -= dt
		while f.gt <= 0 do
			f.gt += 0.055
			G:shoot(f, f.loc)
			if f.dead then
				return
			end
		end
	else
		f.gt = 0
	end
	if f.m then
		G:show(f, dt)
	end
end
-- a player's machine only: fire, smoke, dust and the rest
function Rules.show(G: any, f: any, dt: number)
	local b, fx, fl, me = f.b, G.fx, f.fl, f == G.me
	f.m.pose(f, dt, has(fl, F.gun), has(fl, F.brk))
	f.m.fade(if f.hide > 0 then (if me or (G.me and f.team >= 0 and f.team == G.me.team) then 0.22 else 0.035) else 1)
	local hpk = 1 - f.hp / f.max
	if abs(hpk - f.hk) > 0.03 or (hpk <= 0 and f.hk > 0) then
		f.hk = hpk
		f.m.hurt(hpk)
	end
	if has(fl, F.flame) then
		local D = G:hose(f, mid(f), 45)
		f.fr = (f.fr or 0) + dt * 30
		while f.fr > 1 do
			f.fr -= 1
			f.sg = (f.sg or 0) + 1
			fx:flame(G:muzzle(f, f.sg), D, b.v)
		end
	end
	if has(fl, F.acid) then
		local D = G:hose(f, mid(f), 54)
		f.fr = (f.fr or 0) + dt * 40
		while f.fr > 1 do
			f.fr -= 1
			f.sg = (f.sg or 0) + 1
			fx:acid(G:muzzle(f, f.sg), D, b.v)
		end
	end
	f.bk = clamp((f.bk or 0) + (if f.bash > 0 then dt * 7 else -dt * 5), 0, 1)
	f.m.ram(f, f.bk, has(fl, F.turbo))
	if f.hide <= 0 then
		if has(fl, F.emp) then
			fx:fried(f, dt)
		end
		if has(fl, F.goo) then
			fx:goo(f, dt)
		end
		if b.turbo or bit32.band(fl, F.turbo + F.ram + F.bite) ~= 0 then
			local big = if f.ram > 0 or f.bite > 0 then 1.7 else 1
			for _, q in f.spec.exhaust do
				fx:thrust(b.p + turned(f, vec(q[1], q[2], q[3]), false, true), turned(f, vec(q[4], q[5], q[6]), false, false), (q[7] or 0.08) * big, b.v, dt, #f.spec.exhaust)
			end
		end
		if f.cold > 0 then
			fx:frost(mid(f), b.v, dt)
		end
		if hpk > 0.45 and random() < dt * (5 + 16 * hpk) then
			fx:wound(b.p + b:out(vec(rand(-0.3, 0.3) * f.spec.W, f.spec.sill + 0.45, f.spec.zF - 0.8)), b.v, hpk)
		end
		fx:wheels(f, dt)
	end
	if has(fl, F.charge) then
		fx:charge(G:muzzle(f, f.gi))
	end
	if f.safe > 0 and not me then
		f.m.blink(sin(G.t * 30) > -0.4)
	else
		f.m.blink(true)
	end
end

function Rules.think(G: any, f: any, dt: number)
	Bots.think(G, f, dt)
end

return Rules

end

local Arena, Rules = req("Arena"), req("Rules")
local mag = vector.magnitude
for _, key in {"kiln","tangle"} do
	math.randomseed(5)
	Arena.setMap("range") Arena.setMap(key)
	local st = { n = 0, bunch = 0, sp = 0, near = 0, still = 0, take = 0, kills = 0, dead = 0, dist = 0, far = 0, shots = 0, respawn = 0, armed = 0, used = {} }
	local W, WV = {}, {}
	local G = Rules.new({ host = true, online = true, send = function(k, ...) if k == "g" then st.take += 1 end end })
	G.lv, G.bots, G.mp = 2, true, table.find(Arena.KEYS, key)
	G:begin()
	local tally = Rules.tally G.tally = function(g, v, k) if k then st.kills += 1 else st.dead += 1 end return tally(g, v, k) end
	local use = Rules.use G.use = function(g, f) local a = f.am[f.sel] local r = use(g, f) if f.am[f.sel] < a then st.used[f.sel] = (st.used[f.sel] or 0) + 1 end return r end
	local sp0 = Rules.special G.special = function(g, f) st.used.special = (st.used.special or 0) + 1 return sp0(g, f) end
	local poof = 0
	local spawn = Rules.spawn G.spawn = function(g, f) if not f.dead then st.respawn += 1 end return spawn(g, f) end
	local still, c0 = {}, realclock()
	for i = 1, 60 * 60 * 3 do
		NOW += 1 / 60
		G:step(1 / 60) G.over, G.left = 0, 300
		if i % 15 == 0 then
			local L = G:list()
			for _, f in L do if not f.dead then
				st.n += 1 local v = mag(f.b.v) st.sp += v
				if v < 1.5 then st.still += 1 end
				local m, c = 1e9, 0
				for _, g in L do if g ~= f and not g.dead then local D = mag(g.b.p - f.b.p) m = math.min(m, D) if D < 13 then c += 1 end end end
				st.near += m if c >= 2 then st.bunch += 1 end
				if f.ai then local A = f.ai local q = if A.rev > 0 then 'rev' elseif A.off > 0 then 'off' elseif A.m == 'hunt' and A.see and A.go then 'attack' else A.m W[q] = (W[q] or 0) + 1 WV[q] = (WV[q] or 0) + v if f.want.gun then W.gun = (W.gun or 0) + 1 end if f.b.ctl.brake > 0.1 then W.brake = (W.brake or 0) + 1 end if A.feelS ~= 0 then W.wall = (W.wall or 0) + 1 end if A.mark then W.mark = (W.mark or 0) + 1 end if v < 1.5 then local z = 'still_' .. q W[z] = (W[z] or 0) + 1 end end
				local a = 0 for _, w in Rules.WK do if f.am[w] > 0 then a += 1 end end if a > 0 then st.armed += 1 end
			end end
		end
	end
	local n, mm = st.n, 3
	local u = {} for k, v in st.used do table.insert(u, k .. " " .. math.floor(v / mm * 10) / 10) end table.sort(u) local z = {} for k, v in W do table.insert(z, string.format("%s %.0f%%%s", k, v / n * 100, if WV[k] then string.format("@%.0f", WV[k] / v) else "")) end table.sort(z) print("   " .. table.concat(z, ", "))
	print(string.format("%-9s bunched %4.1f%%  nearest %4.1f m  speed %4.1f m/s  still %4.1f%%  armed %3.0f%%  pickups/min %4.1f  wrecks/min %4.2f  own goals %4.2f  reset/min %.2f  cost %.2f ms", key, st.bunch / n * 100, st.near / n, st.sp / n, st.still / n * 100, st.armed / n * 100, st.take / mm, st.kills / mm, st.dead / mm, st.respawn / mm, (realclock() - c0) / (3600 * 3) * 1000)) print("   used/min: " .. table.concat(u, ", "))
end
