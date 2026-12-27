tick(40) snap("front")
C.go("setup") C.pick("lastfare") tick(30) snap("setup") C.go("options") tick(2) snap("options")
C.save.at = table.find(cr({ path = "Arena" }).KEYS, MAPS[1])
C.go("setup") C.enter() tick(100)
local me = _CL().G.me
local A = cr({ path = "Arena" })
for i = 1, 3 do local s = A.spawns[i * 2] me.b:place(s.x, s.z, s.yaw) me.hp = 250 tick(50) snap("play" .. i) end
print("map", A.map, "tris in world", (function() local n, p = 0, 0 for _, o in ipairs(INST) do if o.ClassName == "MeshPart" and inworld(o) and o.CFrame.Position.y > -900 and INST[o].item then n += #INST[o].item.t p += 1 end end return n .. " in " .. p .. " parts" end)())
