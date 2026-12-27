C.enter() tick(100) local me = C.G.me me.hp = 60 keys.W = true tick(150) snap("hurt") keys.W = nil
on(cn, cr, cg, function() C.quit() end) tick(20) on(cn, cr, cg, function() C.lessons() end) tick(60) local g = C.tut() me = g.me me.am.jav = 9 me.sel = "jav" keys.K = true tick(2) keys.K = nil tick(130) snap("over1") tick(60) snap("over2")
