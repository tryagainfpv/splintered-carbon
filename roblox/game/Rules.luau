--!native
--!optimize 2
-- The fight: who is in it, what they carry, what hits whom, and how the bots think. The same rules as the browser game's game.js.
-- It runs on the server, which moves the bots, keeps score, lays out pickups and runs the clock; and on every player's own machine,
-- which moves that player's car. Whoever fires decides what was hit; whoever moves the target takes the damage.
local Arena = require(script.Parent.Arena) :: any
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
local GOAL = { [0] = 12, [1] = 25 }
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
		table.insert(used, G:fighter(id, name, Rules.ORDER[(id * 3 + G.round) % #Rules.ORDER + 1], { loc = true, bot = true }))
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
function Rules.mapFor(G: any): string
	local K = Arena.KEYS
	if G.mp ~= 0 then
		return K[G.mp] or K[1]
	end
	return K[(table.find(K, Arena.map) or 0) % #K + 1]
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
	G.sc, G.tm, G.left, G.over = {}, {}, ROUND, 0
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
	G.over = 12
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
	G.send("m", { r = G.round, md = G.mode, lv = G.lv, l = floor(G.left), o = floor(G.over * 10) / 10, sc = sc, tm = tm, mp = Arena.map, nx = if G.over > 0 then G:mapFor() else nil, pk = pk, w = who, at = G.mp, bots = G.bots })
end
-- and what a player's machine makes of it. mine: my slot
function Rules.hearMatch(G: any, m: any, mine: number?)
	local first = G.synced == nil
	G.synced = true
	if m.mp ~= Arena.map then
		G:goTo(m.mp)
	end
	G.mode, G.lv, G.mp, G.bots = m.md, m.lv, m.at, m.bots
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
		if att.bot and not t.bot then
			dmg *= G:D().dmg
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
	local s = if f.bot then G:D().miss else 0.013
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
			G:deal(f, hit, if hot then 2.7 else 0.95, "gun", dir, if hot then 900 else 120)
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
				G:blast(s.f, P, 4.5, 14, "emp", s.real)
			else
				G:boom(P, if s.small then 0.6 else 1)
				G:blast(s.f, P, if s.small then 3.4 else 5, if s.small then 10 else 21, "seek", s.real)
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
		G:blast(m.f, m.p, 6.5, 30, "mine", true)
	end
end
function Rules.railgun(G: any, f: any, A: vector, B: vector, real: boolean)
	G.fx:rail(A, B)
	G.snd:play("rail", A, 1.2, 1)
	if real then
		for _, t in G:list() do
			if foe(f, t) and box(t, A, B) <= 1 then
				G:deal(f, t, 46, "rail", unit(B - A) + vec(0, 0.35, 0), t.spec.mass * 7)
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
			G:blast(f, P, 10, 125, "jav", true)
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
				G:blast(f, vec(X, y, Z), 7, 19, "artillery", real)
			end, { x = X, z = Z })
		end
		G.fx:ringOut(vec(x, ground(x, z, 9), z), 8, 1.6, Color3.fromRGB(255, 90, 58))
	elseif A == "scream" then
		G.fx:scream(p + vec(0, 0.8, 0), 22)
		G.snd:play("scream", p, 1.7, 1)
		G:blast(f, p, 22, 38, "scream", real)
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
		G:blast(f, p, 20, 16, "freeze", real)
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
				G:deal(f, t, 46, "hook", unit(unit(A - B) + vec(0, 0.30, 0)), t.spec.mass * clamp(L * 0.75, 7, 14))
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
			G:deal(s, t, 48, "ram", D + vec(0, 0.7, 0), t.spec.mass * 13)
			G:boom(p, 1)
		elseif s.bite > 0 and v > 4 and (s.hitB[t.id] or 0) <= G.t then
			s.hitB[t.id] = G.t + 1
			G:deal(s, t, 36, "bite", D + vec(0, 0.35, 0), t.spec.mass * 7)
			s.hp = min(s.max, s.hp + 55)
			G.snd:play("heal", p, 0.8, 1)
			G.fx:ringOut(p, 4, 0.3, Color3.fromRGB(255, 48, 32))
			G.fx:sparks(p, 18, Color3.fromRGB(255, 60, 40))
		elseif s.bash > 0 and s.b.turbo and v > 4 and (s.hitB[t.id] or 0) <= G.t then
			s.hitB[t.id] = G.t + 1.1
			local e = clamp(v / 26, 0.55, 1.2)
			G:deal(s, t, 52 * e, "bash", D + vec(0, 1.05, 0), t.spec.mass * 12.5 * e)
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
				G:hurt(f, 2.2, G.f[f.acidBy or 0], "burn", nil, 0)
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
							G:deal(f, t, (if ac then 1.5 else 3.1) * r, q)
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

-- is it road all the way from one to the other, or is there an edge between them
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
	return n < 14
end
-- ---- bots: find someone, drive at them, break off, stock up, and now and then show off
function Rules.think(G: any, f: any, dt: number)
	if f.dead then
		return
	end
	local B, w, D_ = f.b, f.want, G:D()
	local k, p = B.ctl, B.p
	local webbed, lofty, pads = Arena.webbed(), Arena.lofty, Arena.pads
	local A = f.ai
	if not A then
		A = { t = 0, m = "hunt", i = 1, stuck = 0, rev = 0, nerve = rand(0.3, 1), re = 0, off = 0, jam = 0, gd = 0, gb = 0, rest = 0, st = false }
		f.ai = A
	end
	A.t -= dt
	A.re -= dt
	local e = A.foe
	if not e or G.f[e.id] ~= e or not foe(f, e) or e.hide > 0 or A.re <= 0 then
		A.re, A.foe = rand(2, 4), nil
		local s = 1e9
		for _, t in G:list() do
			if foe(f, t) and t.hide <= 0 then
				local D = mag(t.b.p - p) * (0.7 + 0.6 * (t.hp / t.max)) * (if f.last == t.id then 0.6 else 1) * (if t.bot then 1 else D_.shy) * rand(0.8, 1.25)
				if D < s then
					s, A.foe = D, t
				end
			end
		end
	end
	local arms = 0
	for _, x in WK do
		if f.am[x] > 0 then
			arms += 1
		end
	end
	if A.t <= 0 then
		A.t = rand(1.1, 1.9)
		local goal = nil :: any
		if A.m ~= "stunt" or A.i > #(A.p or {}) then
			A.m = if f.hp < f.max * 0.38 then "heal" elseif arms == 0 and random() < 0.75 then "arm" elseif random() < 0.04 and #Arena.stunts > 0 then "stunt" else "hunt"
		end
		if A.m == "stunt" then
			if not A.st then
				A.st = true
				local S = pick(Arena.stunts)
				A.p = if webbed then Arena.way(p.x, p.z, p.y, S[1][1], S[1][2], 0) else Arena.route(p.x, p.z, S[1][1], S[1][2])
				for _, q in S do
					table.insert(A.p, q)
				end
				A.i, A.t = 2, 22
			else
				A.st, A.m = false, "hunt"
			end
		end
		if A.m == "heal" or A.m == "arm" then
			local s = 1e9
			for _, x in pads do
				if x.back <= 0 and (webbed or x.y < 1.6) and (if A.m == "heal" then x.k == "heal" else x.k ~= "heal" and x.k ~= "turbo") then
					local D = (sqrt((x.x - p.x) ^ 2 + (x.z - p.z) ^ 2) + (if webbed then abs(x.y - p.y) * 5 else 0)) * rand(0.85, 1.2)
					if D < s then
						s, goal = D, { x.x, x.z, x.y }
					end
				end
			end
		end
		if A.m == "hunt" and A.foe then
			local t = A.foe.b
			goal = if webbed then { t.p.x, t.p.z, t.p.y } else { t.p.x + t.v.x * 0.5, t.p.z + t.v.z * 0.5, 0 }
		end
		if goal then
			A.p = if webbed then Arena.way(p.x, p.z, p.y, goal[1], goal[2], goal[3]) else Arena.route(p.x, p.z, goal[1], goal[2])
			table.insert(A.p, goal)
			A.i = 2
		end
	end
	local P = A.p or { { 0, 40 } }
	while A.i < #P and sqrt((P[A.i][1] - p.x) ^ 2 + (P[A.i][2] - p.z) ^ 2) < (if (P[A.i][3] or 0) > 2 then 5 else 6.5) do
		A.i += 1
	end
	local g = P[min(A.i, #P)]
	local gx, gz = g[1], g[2]
	local t_ = A.foe
	local D = if t_ then mag(t_.b.p - p) else 1e9
	local see = t_ ~= nil and D < 75 and abs(t_.b.p.y - p.y) < 9 and Arena.clear(p, t_.b.p, 1.1)
	local up = webbed and (lofty(p.x, p.z, p.y) or (t_ and lofty(t_.b.p.x, t_.b.p.z, t_.b.p.y)))
	if see and A.m == "hunt" and (not up or level(p, t_.b.p)) then
		local t, q = t_.b, clamp(D / 60, 0, 0.8)
		gx, gz = t.p.x + t.v.x * q, t.p.z + t.v.z * q
		if D < 9 and A.nerve < 0.7 and A.off <= 0 and not up then
			A.off = 1.3
		end
	end
	local yaw = B:yaw()
	if A.off > 0 then
		A.off -= dt
		local a = yaw + 0.7 * (if A.nerve > 0.5 then 1 else -1)
		gx, gz = p.x + sin(a) * 20, p.z + cos(a) * 20
	end
	local er, v = wrap(atan2(gx - p.x, gz - p.z) - yaw), B:vf()
	local st, th, br, hb, ab = clamp(er * 2.1, -1, 1), 1, 0, 0, abs(er)
	if ab > 0.7 and v > 13 then
		th, br = 0.2, 0.5
	end
	if ab > 1.3 and v > 7 and v < 24 then
		hb = 1
	end
	if ab > 2.2 and v < 5 and A.rev <= 0 and random() < dt * 2 then
		A.rev = 0.8
	end
	-- feel for walls ahead
	if v > 6 and hb == 0 then
		local y, L, a = p.y + 0.9, 5 + v * 0.45, B.f.y
		local function feel(an: number): number
			return ray(p.x, y, p.z, p.x + sin(yaw + an) * L, y + a * L + 0.3, p.z + cos(yaw + an) * L)
		end
		local m = feel(0)
		if m < 1 and not (see and D < L * m + 3) then
			st = if feel(0.45) > feel(-0.45) then max(st, 0.8) else min(st, -0.8)
			if m < 0.45 and v > 12 then
				br, th = 0.8, 0
			end
		end
	end
	-- keep out of the resin
	if Arena.pit > 0 and p.y < -1.5 and sqrt(p.x * p.x + p.z * p.z) < 15 then
		st, th, br = clamp(wrap(atan2(p.x, p.z) - yaw) * 2, -1, 1), 1, 0
	end
	A.stuck = if abs(v) < 1.6 and th > 0.3 then A.stuck + dt else max(0, A.stuck - dt * 2)
	if A.stuck > 1 then
		A.stuck, A.rev, A.t = 0, rand(0.8, 1.4) + min(1.4, A.jam * 0.45), 0
		A.jam += 1
		if A.jam > 5 then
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
	else
		k.throttle, k.brake, k.hand = th * (if v > 9 then D_.pace else 1), br, hb
		k.steer += clamp(st - k.steer, -7 * dt, 7 * dt)
	end
	w.turbo = (f.bash > 0 and see and ab < 0.35 and D < 40) or (D_.turbo and ((D > 34 and ab < 0.25 and f.tb > 0.4 and A.m ~= "arm") or (w.turbo and f.tb > 0.05 and ab < 0.4))) or false
	-- trigger work
	local an = if see then abs(wrap(atan2(t_.b.p.x - p.x, t_.b.p.z - p.z) - yaw)) else 9
	A.gd -= dt
	local ready = see and t_.safe <= 0 and not t_.jav
	w.gun = (ready and an < D_.cone and D < D_.range and f.heat < 0.9 and A.rest <= 0) or false
	A.gb = if w.gun then A.gb + dt else 0
	if f.heat > 0.82 or A.gb > D_.burst then
		A.rest, A.gb = D_.rest * rand(0.7, 1.3), 0
	end
	A.rest -= dt
	w.fire = false
	local am = f.am
	if ready and A.gd <= 0 then
		if am.fire > 0 and D < 30 and an < 0.4 - D * 0.008 and (G.lv > 1 or sin(G.t * 2 + p.x) > 0.2) then
			f.sel, w.fire = "fire", true
		elseif am.acid > 0 and D < 36 and an < 0.35 - D * 0.006 then
			f.sel, w.fire = "acid", true
		elseif f.cool <= 0 and random() < dt * D_.rate then
			local o = {}
			if am.seek > 0 and an < 0.45 and D > 12 then
				table.insert(o, "seek")
			end
			if am.rail > 0 and an < 0.07 and D > 14 then
				table.insert(o, "rail")
			end
			if am.emp > 0 and an < 0.3 and D > 9 and D < 50 and t_.emp <= 0 then
				table.insert(o, "emp")
				table.insert(o, "emp")
			end
			if am.jav > 0 and D > 38 and p.y < 5 and Arena.open(p.x, p.z) then
				table.insert(o, "jav")
			end
			if am.bash > 0 and an < 0.3 and D < 34 and D > 9 and f.bash <= 0 then
				table.insert(o, "bash")
				table.insert(o, "bash")
			end
			if am.ammo > 0 and an < 0.2 and D < 45 and f.hot <= 0 then
				table.insert(o, "ammo")
			end
			if #o > 0 then
				f.sel, w.fire, A.gd = pick(o), true, rand(1.2, 2.8) / min(1, D_.rate + 0.25)
			end
		end
	end
	if am.mine > 0 and f.cool <= 0 and random() < dt * 0.35 then
		for _, t in G:list() do
			if foe(f, t) and mag(t.b.p - p) < 26 and abs(wrap(atan2(t.b.p.x - p.x, t.b.p.z - p.z) - yaw)) > 2.4 then
				f.sel, w.fire = "mine", true
				break
			end
		end
	end
	if f.sp >= 1 and ready then
		local a = f.spec.act
		local S = (a == "scream" and D < 16) or (a == "ram" and an < 0.12 and D < 34 and D > 9) or (a == "artillery" and an < 0.5 and D > 16) or (a == "vanish" and (D < 40 or f.hp < f.max * 0.5)) or (a == "swarm" and an < 0.8 and D < 60 and D > 8) or (a == "bite" and an < 0.16 and D < 30 and D > 6) or (a == "oil" and ((D < 30 and an > 2) or D < 18)) or (a == "over" and an < 0.3 and D < 45) or (a == "freeze" and D < 14) or (a == "hook" and an < 0.3 and D < 40 and D > 11)
		if S and random() < dt * D_.rate * 1.6 then
			w.sp = true
		end
	end
end

return Rules
