tick(40) C.save.at = 1 local A = cr({ path = "Arena" })
on(sn, sr, sg, function() SG.next = MAPS[1] SG:begin() end) tick(60)
local V = { kiln = { { 62, 13, 58, 0, -2, 0 }, { -70, 10, 30, 20, 0, 0 } }, breaker = { { 60, 14, 50, -10, 3, 0 }, { -75, 12, -20, 10, 4, 10 } }, deadstick = { { 70, 16, 20, -20, 6, 60 }, { -20, 13, -30, 20, 7, 50 } }, whiteout = { { 75, 16, 60, 0, 6, 0 }, { -60, 12, 75, 10, 8, 0 } }, tangle = { { 85, 22, 70, 0, 5, 0 }, { -80, 14, 20, 10, 6, 0 } }, foundry = { { 70, 24, 80, -10, 4, 0 }, { -62, 9, -95, 0, 8, 20 } } }
print("at", A.map, C.Stage.now.key)
for i, q in V[MAPS[1]] do C.cam.CFrame = CFrame.lookAt(vector.create(q[1], q[2], q[3]) * 3.5, vector.create(q[4], q[5], q[6]) * 3.5) C.cam.FieldOfView = 60 C.Stage.step(C.cam.CFrame, 1) C.View.flush() look("pic" .. i) end
