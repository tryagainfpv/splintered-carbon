tick(20) on(cn, cr, cg, function() C.lessons() end) tick(90) snap("tut1") local T = C.tut() local n = #cr({ path = "Tutorial" }).LESSONS
for i = 1, n do local a = T.tut.i tick(150, function(q) keys.W = q % 100 < 60 keys.A = q % 90 < 30 keys.J = q % 60 < 30 keys.K = q % 50 < 10 end) if i == 5 then snap("tut2") end keys.W, keys.A, keys.J, keys.K = nil if T.tut.i == a and T.tut:lesson() then on(cn, cr, cg, function() T.tut:go(a + 1) end) end end
tick(200) print("lessons", n, "at", T.tut.i, "mode", C.mode()) snap("tut3")
on(cn, cr, cg, function() C.quit() end) tick(60) print("back:", C.mode(), C.Stage.now.key, #C.G:list())
C.save.at = 0 C.enter() tick(100) local G = C.G print("in", G.me and G.me.name, C.Stage.now.key) local me = G.me
-- a kill, with somebody else finishing the job
local t = SG:list()[3] t = SG.f[t.id] local ct = G.f[t.id] ct.b.p = me.b.p + me.b.f * 12
on(sn, sr, sg, function() SG:hurt(t, t.hp + t.ar - 5, SG.f[me.id], "seek", nil, 0) SG:hurt(t, 50, SG:list()[4], "gun", nil, 0) end) tick(12) snap("kill") tick(100)
on(sn, sr, sg, function() SG.left = 0.5 end) keys.Tab = true tick(5) keys.Tab = nil tick(60) snap("over") print("over", SG.over, G.over) tick(60 * 11) print("now", C.Stage.now.key, "server", sr(sn("Arena")).map, "round", SG.round) snap("next")
tick(200) print("fine, hp", G.me.hp)
