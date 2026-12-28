-- ninety seconds of a fight, driving about and using everything
C.enter() tick(60) local me = C.G.me assert(me) local W = { "seek", "fire", "ammo", "rail", "mine", "emp", "acid", "jav" } local t0 = os.clock()
for i = 1, 90 do local w = W[(i - 1) % #W + 1] if C.G.me and not C.G.me.dead then C.G.me.am[w] = 5 C.G.me.sel = w C.G.me.want.sp = i % 9 == 0 end tick(60, function(q) keys.W = q % 60 < 50 keys.A = i % 4 == 0 keys.D = i % 5 == 0 keys.Space = i % 7 == 0 keys.J = q % 30 < 15 keys.K = q % 20 < 8 end) end
local a, s = 0, "" for _, f in SG:list() do a += SG:score(f.id)[1] end print(C.mode(), "wrecks", a, "instances", (function() local n = 0 for o, d in INST do if type(o) ~= "number" and not d.gone then n += 1 end end return n end)())
