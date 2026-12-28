local function dump(tag) local n, t = 0, {} for o, d in INST do if type(o) ~= "number" and d.ClassName == "Sound" and not d.gone then n += 1 if d.playing and (d.Volume or 0) > 0.01 then table.insert(t, string.format("%s@%.1f v%.2f x%.2f", string.sub(d.SoundId, -3), d.PlaybackRegion and d.PlaybackRegion[1] or d.TimePosition or -1, d.Volume, d.PlaybackSpeed or 1)) end end end table.sort(t) print(tag, n, "sounds;", table.concat(t, " | ")) end
SG.bots = false SG:roster() SG:tell(true)
C.enter() tick(90) local me = C.G.me dump("idle " .. me.car .. " rpm " .. math.floor(me.b.rpm))
keys.W = true tick(60) dump("1s rpm " .. math.floor(me.b.rpm)) tick(120) dump("3s rpm " .. math.floor(me.b.rpm)) keys.W = false tick(8) dump("lift")
me.b:place(20, 20, 0.8) keys.W = true tick(100) keys.D = true tick(20) keys.Space = true tick(12) dump("drift") print("sing", C.G and me.b:grounded()) keys.D = false keys.Space = false keys.W = false
me.am.fire = 9 me.sel = "fire" keys.K = true tick(30) dump("fire") keys.K = false tick(120) dump("rest")
