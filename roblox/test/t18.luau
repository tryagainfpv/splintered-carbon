-- one car at the very place the browser's own was photographed, from the same four sides
local V = vector local LASTONE
C.enter() tick(60)
local G = C.G
local function client(f) return on(cn, cr, cg, f) end
for n, k in { @@ } do
	local f
	client(function() if LASTONE then LASTONE.m.dispose() end for _, q in G:list() do q.m.show(false) G:kick(q) end f = G:fighter(20 + n, "", k, {}) end)
	LASTONE = f
	local yaw = -0.5
	local fw, u = V.create(math.sin(yaw), 0, math.cos(yaw)), V.create(0, 1, 0)
	local l = V.cross(u, fw)
	local p = V.create(60, cr({ path = "Arena" }).ground(60, -66, 5) + 0.0, -66)
	client(function() f.b:place(60, -66, yaw, p.y + 0.02) C.View.eye, C.View.fov = p, 50 f.m.show(true) for _ = 1, 40 do f.m.pose(f, 1 / 60, false, false) end end)
	local c = cr({ path = "CarSpecs" })[k]
	local z = if c.zF - c.zR > 5.4 or c.roof > 1.9 then 1.35 else 1
	local b = f.b
	local function w(x, y, zz) return b.p + b.l * x + b.u * y + b.f * zz end
	for name, v in { front = { 3.1, 1.55, 4.6 }, rear = { -2.6, 2.1, -5.0 }, side = { 5.4, 1.2, 0 }, top = { -1.8, 4.2, 3.4 } } do
		C.cam.CFrame = CFrame.lookAt(w(v[1] * z, v[2] * z, v[3] * z) * 3.5, w(0, 0.62 * z, 0) * 3.5) C.cam.FieldOfView = 50 client(function() C.Stage.step(C.cam.CFrame, 1) f.m.pose(f, 0, false, false) C.View.flush() for _, q in C.fx.P do if q.part then q.part.Transparency = 1 end end end) look(k .. "_" .. name)
	end
end
print("done")
