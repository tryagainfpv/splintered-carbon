local vec, mag = vector.create, vector.magnitude
C.enter() tick(60) sam() on(dn, dr, dg, function() C2.save.car = "ironwake" C2.pick("ironwake") C2.enter() end) tick(120) on(cn, cr, cg, function() SAY:FireServer("set", { bots = false }) end) tick(30)
local me, sm = C.G.me, C2.G.me
local old = SAY.FireServer SAY.FireServer = function(s, k, e) if k == "E" then for _, x in e do if x[1] ~= "n" and x[1] ~= "g" then print("  sent by", WHO.Name, x[1], x[2], x[3], x[4], x[5]) end end end return old(s, k, e) end
for _, k in { "seek", "rail" } do me.b:place(52, -40, 0) sm.b:place(53, -24, math.pi) me.am[k] = 9 me.sel = k tick(60) me.sel = k keys.K = true tick(3) keys.K = nil
print(k, "me", me.b.p, me.b.f, "sam here", C.G.f[sm.id].b.p, "safe", sm.safe, C.G.f[sm.id].safe, SG.f[sm.id].safe, "aim", C.G:aim(me, 0.5, 120) ~= nil)
for i = 1, 8 do tick(8) local s = C.G.shots[1] if s then print("   shot", s.p, s.t and s.t.name) end end print("hp", sm.hp) end
for _, k in { "seek" } do me.b:place(52, -40, 0) sm.b:place(53, -24, math.pi) me.am[k] = 9 me.sel = k tick(60) me.sel = k
SAY.FireServer = function(s, kk, e) if kk == "E" then for _, x in e do if x[1] == "h" then for _, h in x[2] do print("  hit", h[1], h[2], h[3], h[4], h[5], h[5].X, "ids", me.id, sm.id, "server's Sam", SG.f[sm.id].hp, SG.f[sm.id].bot) end end end end return old(s, kk, e) end
local oh = C2.G.hurt C2.G.hurt = function(G, ...) print("  Sam hurt", ...) return oh(G, ...) end
keys.K = true tick(3) keys.K = nil tick(60) end
