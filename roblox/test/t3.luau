local cars = cr({ path = "Rules" }).ORDER local W = cr({ path = "Rules" }).WK
local vec, mag = vector.create, vector.magnitude
-- two people
C.enter() tick(60) sam() on(dn, dr, dg, function() C2.save.car = "marrow" C2.pick("marrow") C2.enter() end) tick(120)
local me, sm = C.G.me, C2.G.me
print("two in:", me.name, me.id, sm.name, sm.id, "| server has", #SG:list(), "| cars", me.car, sm.car, "| Sam seen here as", C.G.f[sm.id].name, C.G.f[sm.id].car)
-- where do they see each other?
local function put(a, b) for _, G in { C.G } do me.b:place(a.x, a.z, 0) end sm.b:place(b.x, b.z, math.pi) end
local worst = 0
for i, n in { "w" } do keys.W = true tick(200) keys.W = false end
tick(60) print("speed", mag(me.b.v), "stopped lag") tick(120) print("I am at", me.b.p, "Sam sees", C2.G.f[me.id].b.p, "| Sam at", sm.b.p, "I see", C.G.f[sm.id].b.p)
-- every weapon at Sam, 14 m off, bots sent away
C.save.bots = false on(cn, cr, cg, function() SAY:FireServer("set", { bots = false }) end) tick(30) print("bots off:", #SG:list(), #C.G:list(), #C2.G:list())
local A = cr({ path = "Arena" })
for _, k in W do
	sm.hp, sm.ar, sm.safe, me.hp, me.safe = sm.max, 0, 0, me.max, 0 sm.dead = false
	put(vec(52, 0, -40), vec(53, 0, -24)) me.am[k] = 9 me.sel = k tick(20) sm.safe = 0 for _, G in { C.G, SG, C2.G } do G.f[sm.id].safe = 0 G.f[me.id].safe = 0 end
	local h, best, k0 = sm.hp, sm.hp, SG:score(sm.id)[2]
	tick(260, function(i) best = math.min(best, if sm.dead then 0 else sm.hp) me.want.fire = true KF = i < 200 me.sel = k if i % 5 == 0 then sm.b:place(53, -24, math.pi) end if k == "bash" or k == "mine" then keys.W = i < 80 and k == "bash" end keys.K = i % 60 < 20 or k == "fire" or k == "acid" end) keys.K, keys.W = false, false
	print("weapon", k, "Sam lost", math.floor(h - best), "losses", SG:score(sm.id)[2] - k0, "emp", sm.emp > 0, "left", me.am[k]) if sm.dead or me.dead then tick(300) end
end
print("score", me.name, SG:score(me.id)[1], SG:score(me.id)[2], sm.name, SG:score(sm.id)[1], SG:score(sm.id)[2], "| mine", C.G:score(me.id)[1], "| Sam's", C2.G:score(me.id)[1])
-- every car's special
for _, c in cars do
	on(cn, cr, cg, function() C.save.car = c C.enter() end) tick(30) me = C.G.me sm = C2.G.me if sm.dead then tick(280) end
	sm.hp, sm.ar = sm.max, 0 put(vec(52, 0, -40), vec(53, 0, -27)) for _, G in { C.G, SG, C2.G } do G.f[sm.id].safe = 0 end me.sp = 1 tick(10) local h, best = sm.hp, sm.hp
	tick(240, function(i) best = math.min(best, if sm.dead then 0 else sm.hp) if i == 5 then keys.F = true me.want.sp = true end if i % 4 == 0 then sm.b:place(53, -27, math.pi) end keys.W = me.spec.id == "x" end)
	print("special", c, me.car, me.spec.special, "Sam lost", math.floor(h - best), "spent", me.sp < 1, "seen by Sam as", C2.G.f[me.id].car)
end
-- teams, all bots back
on(cn, cr, cg, function() SAY:FireServer("set", { bots = true, md = 1, lv = 4 }) end) tick(200)
local n = { [0] = 0, 0 } for _, f in SG:list() do n[f.team] += 1 end print("teams", n[0], n[1], "server mode", SG.mode, "client", C.G.mode, "sam", C2.G.mode)
COST, FRAMES = 0, 0 BYTES.up, BYTES.down = 0, 0 local moved = {}
tick(60 * 90, function(i) keys.W = i % 400 < 330 keys.S = i % 400 >= 330 keys.A = i % 170 < 40 keys.J = i % 200 < 60 end) keys.W, keys.S, keys.A, keys.J = nil
print(string.format("90 s of a full fight: %.2f ms a frame here; each second %.1f KB sent up by both, %.1f KB sent down to both", COST / FRAMES * 1000, BYTES.up / 90 / 1000, BYTES.down / 90 / 1000))
for _, f in SG:list() do local a, b = C.G.f[f.id], C2.G.f[f.id] print(f.id, f.name, f.car, "sc", SG:score(f.id)[1], SG:score(f.id)[2], "off here", math.floor(mag(a.b.p - f.b.p) * 10) / 10, "at Sam's", math.floor(mag(b.b.p - f.b.p) * 10) / 10, "hp", math.floor(f.hp), math.floor(a.hp), math.floor(b.hp)) end
-- Sam leaves, then I do
samgone() tick(60) print("Sam left:", #SG:list(), #C.G:list()) on(cn, cr, cg, function() C.quit() end) tick(60) print("I left:", #SG:list(), "me", C.G.me, C.mode())
