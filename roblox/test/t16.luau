-- each car on its own, for the passes and the icon
local T = 0 local function go(n) for i = 1, n do tick(1) T += 1 / 60 end end
go(60) on(sn, sr, sg, function() SG.bots = false SG:roster() SG:tell(true) end) go(120)
local s = cr({ path = "Arena" }).spawns[3] local Sp = cr({ path = "CarSpecs" })
for _, k in { "sharkbite", "lastfare", "scorpion", "frostbite", "crusher", "deadweight", "marrow", "ironwake" } do
	on(cn, cr, cg, function() C.pick(k) end) go(3)
	repeat go(1) local d = (0.2 + T * 0.3 - math.sin(T * 0.11) * 0.25) % (2 * math.pi) until d > 0.62 and d < 0.7
	go(1)
	local c = Sp[k] local P = C.cam.CFrame.Position / 3.5 local gy = cr({ path = "Arena" }).ground and cr({ path = "Arena" }).ground(s.x, s.z, 3) or 0
	local L = c.zF - c.zR local M = vector.create(s.x, gy + c.roof * 0.46, s.z)
	local d = vector.create(P.x - s.x, 0, P.z - s.z) d = vector.normalize(d)
	local D = math.max(L, c.roof * 1.5) * 1.62 + 0.8
	C.cam.CFrame = CFrame.lookAt((M + d * D + vector.create(0, 0.45 + c.roof * 0.12, 0)) * 3.5, M * 3.5) C.cam.FieldOfView = 42 C.View.flush() look("car_" .. k)
end
print("done")
