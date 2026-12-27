tick(30) C.save.at = 1 C.enter() tick(100) local G = C.G print("in", G.me and G.me.name, C.Stage.now.key) local me = G.me
-- a kill, with somebody else finishing the job
local t = SG:list()[3] t = SG.f[t.id] t.safe = 0 local ct = G.f[t.id] ct.b.p = me.b.p + me.b.f * 12
on(sn, sr, sg, function() SG:hurt(t, t.hp + t.ar - 5, SG.f[me.id], "seek", nil, 0) SG:hurt(t, 50, SG:list()[4], "gun", nil, 0) end) print("wrecks", SG:score(me.id)[1], "finisher", SG:score(SG:list()[4].id)[1]) tick(12) snap("kill") tick(100)

keys.W = true for i = 1, 3 do local o = G:list()[4] me.b:place(20 + i * 8, -50, 0.4) tick(30) for _, k in { "seek", "jav", "fire" } do me.am[k] = 5 end me.sel = ({ "fire", "jav", "acid" })[i] me.am.acid = 9 keys.K = true tick(if i == 2 then 1 else 30) if i == 2 then keys.K = nil tick(150) end snap("w" .. i) keys.K = nil if i == 2 then keys.J = true tick(400) keys.J = nil end end
