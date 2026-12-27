tick(40) print("garage says", C.menu.garage.ironwake, C.menu.garage.crusher) C.pick("crusher") tick(5) print("button:", INST[C.menu.go_].Text) snap("lock") C.enter() tick(20) print("in with a locked car?", C.G.me ~= nil, C.mode())
on(cn, cr, cg, function() SAY:FireServer("car", "crusher") SAY:FireServer("car", "order") SAY:FireServer("car", 5) SAY:FireServer("vote", 1) end) tick(20) print("cheating the server:", C.G.me ~= nil)
C.pick("warhorse") C.enter() tick(30) print("free car:", C.G.me and C.G.me.car) local me = C.G.me
on(cn, cr, cg, function() SAY:FireServer("car", "marrow") end) tick(5) on(sn, sr, sg, function() SG:finish() end) tick(30) print("vote", table.concat(SG.vote, " ")) tick(60 * 27) print("next match", SG.round, "still in", C.G.me and C.G.me.car, "arena", SG.next, "screen [" .. C.menu.screen .. "]")
-- buttons and settings are kept
local B = cr({ path = "Binds" }) on(cn, cr, cg, function() B.set("fire", "G", false) C.save.vol = 0.3 C.menu.x.changed() end) tick(130) samgone_ = nil on(sn, sr, sg, function() for _, f in QUIT do f(PL) end end) print("saved:", STORE.p7 and STORE.p7.vol, STORE.p7 and STORE.p7.key.fire, STORE.p7 and STORE.p7.car)
