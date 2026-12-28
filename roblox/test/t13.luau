local function cars() local n = 0 for o, d in INST do if type(o) ~= "number" and d.ClassName == "MeshPart" and not d.gone and d.Parent then n += 1 end end return n end
tick(60) local a = cars() C.enter()
local raw = SAY.down_ local hold = {} SAY.down_ = function(w) end
tick(12) SAY.down_ = raw tick(60) local me = C.G.me print("in", me ~= nil) local n = cars() SG.bots = false SG:roster() SG:tell(true) tick(60)
local all = cars() me.m.dispose() print("mesh parts on show before", a, "after", n, "| alone", all)
local near, spot = 0, cr({ path = "Arena" }).spawns[3] for o, d in INST do if type(o) ~= "number" and d.ClassName == "MeshPart" and not d.gone and d.Parent and d.CFrame then local p = d.CFrame.Position / 3.5 if math.abs(p.x - spot.x) < 2 and math.abs(p.z - spot.z) < 2 and p.y > spot.y and p.y < 3 + spot.y then near += 1 end end end print("left standing where the menu car was:", near)
