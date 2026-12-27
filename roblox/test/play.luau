GAME()
local st = os.clock()
print("most alive at once", PEAK, "still alive", ALIVE) print("built: meshes", #MESHES, "calls", count.calls)
local function secs(n, f) for i = 1, n do if f then f(i) end for j = #later, 1, -1 do local q = later[j] q[1] -= 1 / 60 if q[1] <= 0 then table.remove(later, j) q[2]() end end STEP(1 / 60) end end
local done = {}
local function c3(c) return string.format("%d,%d,%d", c.R * 255, c.G * 255, c.B * 255) end
local function look(name)
	-- what is in the picture
	for _, o in ipairs(INST) do if (o.ClassName == "MeshPart" or o.ClassName == "Part" or o.ClassName == "WedgePart") and INST[o].Parent and o.Transparency < 0.99 and o.CFrame.Position.y > -900 then
		local m = INST[o].item local C = o.CFrame
		if m then local body = #m.c > 0 local id = m.id .. (if m.live then name else "")
			if not done[m.id] then done[m.id] = true local a = { "G " .. m.id .. " " .. #m.v } for _, v in m.v do table.insert(a, string.format("%.3f,%.3f,%.3f", v.x, v.y, v.z)) end table.insert(a, "T") for _, t in m.t do table.insert(a, string.format("%d,%d,%d,%d", t[1], t[2], t[3], t.col or 0) .. (if t.uv then string.format(",%.5f,%.5f,%.5f,%.5f,%.5f,%.5f", m.u[t.uv[1]].X, m.u[t.uv[1]].Y, m.u[t.uv[2]].X, m.u[t.uv[2]].Y, m.u[t.uv[3]].X, m.u[t.uv[3]].Y) else "")) end print(table.concat(a, " ")) end
			local cc = "" if #m.c > 0 then local a = {} for _, c in m.c do table.insert(a, c3(c)) end cc = table.concat(a, ";") end
			print(string.format("M %s %d %d %s %.3f %s %.4f,%.4f,%.4f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %s", name, m.id, if INST[o].TextureContent then INST[o].TextureContent.was.id else 0, o.Material.Name, o.Transparency, c3(o.Color), o.Size.x / math.max(m.size.x, 1e-6), o.Size.y / math.max(m.size.y, 1e-6), o.Size.z / math.max(m.size.z, 1e-6), C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z, cc))
		else print(string.format("M %s 0 %s %s %.3f %s %.4f,%.4f,%.4f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f ", name, o.ClassName, o.Material.Name, o.Transparency, c3(o.Color), o.Size.x, o.Size.y, o.Size.z, C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z)) end
	end end
	local C = cam.CFrame print(string.format("S %s %.3f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f", name, cam.FieldOfView, C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z))
end
local you = _LIST[1]
you.b:place(60, -66, -0.5) secs(20) look("start")
keys.W = true secs(70) keys.A = true secs(35) look("corner") keys.A = false
you.b:place(-10, 34, 2.6) you.b.v = you.b.f * 14 secs(24) look("bowl")
-- a bot in front, held there and shot
keys.W = false local t = _LIST[2] you.b:place(52, -40, 0) for i = 3, 4 do _LIST[i].dead = true _LIST[i].back = 1e9 _LIST[i].m.show(false) end
if t.dead then secs(260) end t.safe = 0 t.back = 0
secs(10, function() t.b:place(53, -22, 2.2) t.dead = false t.b.ctl.throttle = 0 end) keys.J = true secs(16, function() t.b:place(53, -22, 2.2) end) look("guns") t.hp = 3 secs(8, function() if not t.dead then t.b:place(53, -22, 2.2) end end) look("boom1") secs(16) look("boom2") secs(30) look("boom3") keys.J = false
local mv = {} for i = 1, 4 do mv[i] = { 0, 0 } end
print("wrecks", you.wrecks, "hp", you.hp)
-- two minutes with everybody about
for i = 2, 4 do _LIST[i].back = 0 end you.hp = 1e9 local t0 = os.clock() count.set = 0 local worst = 0
secs(60 * 120, function(i) local a = os.clock() keys.W = i % 400 < 330 keys.S = i % 400 >= 330 keys.A = i % 170 < 40 keys.J = i % 200 < 60 you.b.ctl.x = nil for j, f in _LIST do if not f.dead then mv[j][1] += vector.magnitude(f.b.v) / 60 if vector.magnitude(f.b.v) < 1 then mv[j][2] += 1 / 60 end end end end)
print(string.format("two minutes of play in %.1f s, so %.2f ms a frame. colours changed a frame: %d", os.clock() - t0, (os.clock() - t0) / 7200 * 1000, count.set / 7200))
local far = 0 for _, f in _LIST do print(f.name, "metres", math.floor(mv[_][1]), "still s", math.floor(mv[_][2]), "wrecks", f.wrecks, "hp", math.floor(f.hp), "at", f.b.p) end
