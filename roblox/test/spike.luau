local Arena, Rules = req("Arena"), req("Rules")
for _, key in MAPLIST do math.randomseed(4) Arena.setMap("range") Arena.setMap(key)
local G = Rules.new({ host = true, online = true, send = function() end }) G.lv, G.bots, G.next = LV, true, key G:begin()
local rt, rn, rmax = 0, 0, 0 for _, n in { "route", "way" } do local r = Arena[n] Arena[n] = function(...) local c = realclock() local o = r(...) c = realclock() - c rt += c rn += 1 rmax = math.max(rmax, c) return o end end
local T = {} for i = 1, 3600 * MINS do NOW += 1/60 local c = realclock() G:step(1/60) table.insert(T, realclock() - c) G.over, G.left = 0, 300 end table.sort(T)
print(string.format("%-9s step: usual %.2f, 1 in 100 %.2f, 1 in 1000 %.2f, worst %.2f ms | routes %.1f a second, %.2f ms each, worst %.2f", key, T[#T // 2] * 1000, T[math.floor(#T * .99)] * 1000, T[math.floor(#T * .999)] * 1000, T[#T] * 1000, rn / 60 / MINS, rt / rn * 1000, rmax * 1000)) end
