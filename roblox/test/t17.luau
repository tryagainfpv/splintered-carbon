-- a staged moment of a fight in each arena. Only the player's machine is running, and it is told where the cars are
local V, AR, TO = vector, cr({ path = "Arena" }), "@@"
if TO ~= "kiln" then SG.next = TO SG:begin() for _ = 1, 600 do tick(1) if AR.map == TO then break end end tick(100) end
local SET = {
	kiln = { "sharkbite", "deadweight", "marrow", "ironwake", "crusher" },
	whiteout = { "scorpion", "crusher", "marrow", "tensile", "frostbite" },
	breaker = { "warhorse", "crusher", "marrow", "scorpion", "sharkbite" },
	deadstick = { "ironwake", "deadweight", "marrow", "scorpion", "lastfare" },
}
C.enter() tick(60)
local G, L = C.G, {}
local function client(f) return on(cn, cr, cg, f) end
client(function()
	for _, f in G:list() do G:kick(f) end
	for i, k in SET[TO] do L[i] = G:fighter(9 + i, "", k, {}) end
end)
local function frame(n)
	for i = 1, n do
		NOW += 1 / 60
		client(function()
			for _, f in L do
				local g = f.go
				g.p += g.v / 60
				G:state(f, { p = g.p, l = g.l, u = g.u, f = g.f, v = g.v, st = g.st, hp = f.max, fl = g.fl, sel = "seek", ar = 60 }, NOW)
			end
			STEPS[PL](1 / 60)
		end)
	end
end
local A = { { -6, 6.2, -0.12 }, { -11.5, -5.5, 0.15 }, { -4.5, -4.6, 0.1 }, { -15, 3.5, -0.05 }, { -2.5, 0, 0.16 } }
for n, s in AR.spawns do
	if n > 8 or ONLY and n ~= ONLY then continue end
	local sun = cr({ path = "Look" }).SUN
	local yaw = math.atan2(sun.x, sun.z) + (n % 3 - 1) * 0.45
	local F = V.create(math.sin(yaw), 0, math.cos(yaw))
	local R = V.create(F.z, 0, -F.x)
	local O0 = V.create(s.x, 0, s.z) + F * 6
	local top = (s.y or AR.ground(s.x, s.z, 4)) + 3
	local function at(a, b, h) local p = O0 + F * a + R * b return V.create(p.x, AR.ground(p.x, p.z, top) + h, p.z) end
	local function stage()
		for i, f in L do
			local q = A[i]
			local p, t = at(q[1], q[2], 0), q[3]
			client(function() f.b:place(p.x, p.z, yaw + t, p.y + 0.02) end)
			local sp = if i == 5 then 9 elseif i == 3 then 8.5 else 6
			f.go = { p = f.b.p, l = f.b.l, u = f.b.u, f = f.b.f, v = f.b.f * sp, st = t * 1.5, fl = if i == 5 or i == 3 then 1 else 0 }
		end
	end
	stage() frame(50) stage() frame(3)
	client(function() C.fx:explode(at(-22, -9, 1.5), 1.5) C.fx:explode(at(-11, 10, 1), 1) end) frame(10)
	client(function() C.fx:explode(at(-10.5, 1.5, 0.8), 1.1) end) frame(6)
	local b = L[5].b
	local c = b.p + F * 6.2 + R * 2.9
	c = V.create(c.x, AR.ground(c.x, c.z, top) + 0.8, c.z)
	C.cam.CFrame = CFrame.lookAt(c * 3.5, (b.p - F * 3 + R * 0.75 + V.create(0, 1.3, 0)) * 3.5)
	C.cam.FieldOfView = 56
	client(function() C.View.eye, C.View.fov = c, 56 C.Stage.step(C.cam.CFrame, 1) for _, f in L do f.m.pose(f, 0, false, false) end C.View.flush() end)
	look("act" .. n) frame(60)
end
print("ready", TO, #AR.spawns, L[5].dead, L[5].b.p)
