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
