local Arena, Rules = req("Arena"), req("Rules")
for _, key in MAPLIST do math.randomseed(9) Arena.setMap("range") Arena.setMap(key)
local G = Rules.new({ host = true, online = true, send = function() end }) G.lv, G.bots, G.mp = LV, true, table.find(Arena.KEYS, key) G:begin()
local H, N = {}, 0
for i = 1, 3600 * MINS do NOW += 1/60 G:step(1/60) G.over, G.left = 0, 300
 if i % 30 == 0 then for _, f in G:list() do if not f.dead and vector.magnitude(f.b.v) < 1.5 then N += 1 local k = string.format("%4d %4d y%2d", math.round(f.b.p.x / 6) * 6, math.round(f.b.p.z / 6) * 6, math.round(f.b.p.y / 3) * 3) H[k] = H[k] or { 0, {}, {} } H[k][1] += 1 H[k][2][f.car] = true H[k][3][f.ai and f.ai.m or "?"] = true end end end end
local L = {} for k, v in H do local c, m = {}, {} for q in v[2] do table.insert(c, string.sub(q, 1, 4)) end for q in v[3] do table.insert(m, q) end table.insert(L, { v[1], k .. " " .. table.concat(c, ",") .. " " .. table.concat(m, ",") }) end table.sort(L, function(a, b) return a[1] > b[1] end)
print(key, "stopped", N) for i = 1, 9 do if L[i] then print("  ", L[i][1], L[i][2]) end end end
