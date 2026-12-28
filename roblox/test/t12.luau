-- a real connection: 60 ms each way, up to 50 ms late, one in thirty lost, and a screen that draws 144 times a second
local WAY = 0.06 local rnd = math.random
local function late(r, up) local q = {} local put = if up then "FireServer" else "FireClient" local raw = r[put]
	r[put] = function(self, ...) if r == MOVE and rnd() < 0.033 then return end local box = if up then r.up else r.down local n = #box raw(self, ...) for i = #box, n + 1, -1 do table.insert(q, { NOW + WAY + rnd() ^ 3 * 0.05, table.remove(box, i) }) end end
	return function() local keep = {} for _, e in q do if e[1] <= NOW then table.insert(if up then r.up else r.down, e[2]) else table.insert(keep, e) end end q = keep end end
C.enter() tick(30) assert(C.G.me)
local P = { late(MOVE, true), late(MOVE, false), late(SAY, true), late(SAY, false) }
local HZ = 144 local acc = 0
local function run(n, each) for i = 1, n do local dt = 1 / HZ * (0.85 + rnd() * 0.3) NOW += dt acc += dt for _, f in P do f() end if acc >= 1 / 60 then acc -= 1 / 60 serve(1 / 60) end if each then each(i, dt) end on(cn, cr, cg, function() SAY.down_(PL) MOVE.down_(PL) INFRAME = true STEPS[PL](dt) INFRAME = false end) end end
run(300)
local me = C.G.me local last, was = {}, {} local sum, n, worst = { mine = 0, them = 0 }, { mine = 0, them = 0 }, { mine = 0, them = 0 } local still, frames = 0, 0
run(1500, function(i, dt) keys.W = i % 700 < 560 keys.A = i % 300 < 50
	for _, f in C.G:list() do local b = f.b local k = if f == me then "mine" else "them" local p = b.p
		if last[f] and not f.dead and was[f] and vector.magnitude(b.v) > 6 then local sp = vector.magnitude(p - last[f]) / was[f].dt local d = math.abs(sp - vector.magnitude(b.v)) / vector.magnitude(b.v) if sp < 90 then sum[k] += d n[k] += 1 worst[k] = math.max(worst[k], d) if d > 0.35 then sum[k .. "bad"] = (sum[k .. "bad"] or 0) + 1 end end end
		last[f] = if f.dead then nil else p was[f] = { dt = dt } end end)
for _, k in { "mine", "them" } do print(k, string.format("speed on screen is off by %.1f%% on average, frames more than a third off: %.1f%%", 100 * sum[k] / n[k], 100 * (sum[k .. "bad"] or 0) / n[k])) end
for _, f in C.G:list() do if f ~= me then print("waits", string.format("%.3f", f.wait or -1), "late by at most", string.format("%.3f", f.jit or -1)) break end end
