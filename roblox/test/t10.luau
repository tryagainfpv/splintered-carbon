tick(40) C.pick("warhorse") C.enter() tick(30)
-- buttons and settings are kept
local B = cr({ path = "Binds" }) on(cn, cr, cg, function() B.set("fire", "G", false) C.save.vol = 0.3 C.menu.x.changed() end) tick(130) samgone_ = nil on(sn, sr, sg, function() for _, f in QUIT do f(PL) end end) print("saved:", STORE.p7 and STORE.p7.vol, STORE.p7 and STORE.p7.key.fire, STORE.p7 and STORE.p7.car)
