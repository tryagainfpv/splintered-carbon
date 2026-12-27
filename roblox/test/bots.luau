GAME()
local you = _LIST[1]
local function secs(n, f) for i = 1, n do if f then f(i) end for j = #later, 1, -1 do local q = later[j] q[1] -= 1 / 60 if q[1] <= 0 then table.remove(later, j) q[2]() end end STEP(1 / 60) end end
local r, m, still, deaths, was, dmg = {}, {}, {}, {}, {}, 0
for i = 1, 4 do r[i], m[i], still[i], deaths[i] = 0, 0, 0, 0 end
local last = you.hp
-- you sit still at the edge of the bowl and take what comes, ten minutes
secs(60 * 600, function(i) if you.dead then else dmg += math.max(0, last - you.hp) last = you.hp end if you.dead then last = you.max end
 for j, f in _LIST do local p = f.b.p if f.dead ~= was[j] then was[j] = f.dead if f.dead then deaths[j] += 1 end end if not f.dead then local v = vector.magnitude(f.b.v) m[j] += v / 60 if v < 1 then still[j] += 1 / 60 end if math.sqrt(p.x ^ 2 + p.z ^ 2) < 9.5 and p.y < -5.4 then r[j] += 1 / 60 end end end end)
for j, f in _LIST do print(f.name, string.format("resin %.1f s, %.0f m a second on average, still %.0f s, wrecked %d times, wrecks %d", r[j], m[j] / 600, still[j], deaths[j], f.wrecks)) end print("damage to a parked player a minute", dmg / 10)
