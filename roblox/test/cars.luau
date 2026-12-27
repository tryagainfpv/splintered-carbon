GAME()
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

local a, b = _LIST[1], _LIST[2]
for i = 3, 4 do _LIST[i].dead = true _LIST[i].back = 1e9 _LIST[i].m.show(false) end
b.safe = 9 a.safe = 9
for i = 1, 30 do STEP(1/60) a.b:place(52,-40,0.9) b.b:place(56.5,-38,2.4) b.dead = false end
local function eye(n, p, t, f) cam.CFrame = CFrame.lookAt(p * 3.5, t * 3.5) cam.FieldOfView = f look(n) end
eye("c1", vector.create(48.5, 1.9, -33.5), vector.create(54, .7, -39), 40)
eye("c2", vector.create(50, 1.7, -46), vector.create(54, .7, -39.4), 40)
for _, lod in { "near", "far" } do
	for i = 1, 3 do STEP(1/60) _LIST[2].b:place(62, 6, 2.2) end
	local e = if lod == "far" then vector.create(58, 2.5, -48) else vector.create(59, 2.4, -34) _LIST[1].b:place(e.x, e.z, 0) camS = nil for i = 1, 40 do STEP(1 / 60) _LIST[1].b:place(e.x, e.z, 0.08) _LIST[2].b:place(62, 6, 2.2) end print(lod, _LIST[2].m.far) look("d" .. lod)
end
