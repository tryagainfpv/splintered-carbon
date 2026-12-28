tick(60) snap("ph1") on(cn, cr, cg, function() C.menu:show("options") end) tick(5) snap("ph2") on(cn, cr, cg, function() C.menu:show("front") end)
C.enter() tick(90) C.G.me.am.fire = 5 C.G.me.sel = "fire" tick(60) snap("ph3")
on(sn, sr, sg, function() SG.left = 0.01 end) tick(120) snap("ph4") print("done", C.mode(), SG.over)
