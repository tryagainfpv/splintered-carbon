local function inworld(o) while o do if o == workspace then return true end o = INST[o] and INST[o].Parent end return false end
local done = {}
local function c3(c) return string.format("%d,%d,%d", c.R * 255, c.G * 255, c.B * 255) end
local function skinof(o) for _, k in INST[o].kids or {} do if k.ClassName == "SurfaceAppearance" then return k end end return nil end
local function skinned(o) local k = skinof(o) return if k then INST[k].map.id else nil end
local function coat(o) local k = skinof(o) return c3(if k then k.Color else o.Color) end
local function look(name)
	local lk = cr({ path = "Look" }) print(string.format("L %s %.4f,%.4f,%.4f %.3f", name, lk.SUN.x, lk.SUN.y, lk.SUN.z, lk.BRIGHT))
	-- what is in the picture
	for _, o in ipairs(INST) do if (o.ClassName == "MeshPart" or o.ClassName == "Part" or o.ClassName == "WedgePart") and inworld(o) and o.Transparency < 0.99 and o.CFrame.Position.y > -900 then
		local m = INST[o].item local C = o.CFrame
		if m then local body = #m.c > 0 local id = m.id .. ("")
			if not done[m.id] then done[m.id] = true local a = { "G " .. m.id .. " " .. #m.v } for _, v in m.v do table.insert(a, string.format("%.3f,%.3f,%.3f", v.x, v.y, v.z)) end table.insert(a, "T") for _, t in m.t do table.insert(a, string.format("%d,%d,%d,%d", t[1], t[2], t[3], t.col or 0) .. (if t.uv then string.format(",%.5f,%.5f,%.5f,%.5f,%.5f,%.5f", m.u[t.uv[1]].X, m.u[t.uv[1]].Y, m.u[t.uv[2]].X, m.u[t.uv[2]].Y, m.u[t.uv[3]].X, m.u[t.uv[3]].Y) else "")) end print(table.concat(a, " ")) end
			local cc = "" if #m.c > 0 then local a = {} for _, c in m.c do table.insert(a, c3(c)) end cc = table.concat(a, ";") end
			print(string.format("M %s %d %s %s %.3f %s %.4f,%.4f,%.4f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %s", name, m.id, skinned(o) or (if INST[o].TextureContent then INST[o].TextureContent.was.id else "0"), o.Material.Name, o.Transparency, coat(o), o.Size.x / math.max(m.size.x, 1e-6), o.Size.y / math.max(m.size.y, 1e-6), o.Size.z / math.max(m.size.z, 1e-6), C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z, cc))
		else print(string.format("M %s 0 %s %s %.3f %s %.4f,%.4f,%.4f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f ", name, o.ClassName, o.Material.Name, o.Transparency, c3(o.Color), o.Size.x, o.Size.y, o.Size.z, C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z)) end
	end end
	local C = cam.CFrame print(string.format("S %s %.3f %.3f,%.3f,%.3f %.4f,%.4f,%.4f %.4f,%.4f,%.4f %.4f,%.4f,%.4f", name, cam.FieldOfView, C.Position.x, C.Position.y, C.Position.z, C.x.x, C.x.y, C.x.z, C.y.x, C.y.y, C.y.z, C.z.x, C.z.y, C.z.z))
end
local SCREEN, USC = cam.ViewportSize, 675 / 720
local function glass(name)
	local n = 0
	local function esc(s) return (string.gsub(string.gsub(s, "\\", "\\\\"), '"', '\\"')) end
	local function walk(o, X, Y, W, H, z, rot)
		local d = INST[o] if d.Visible == false then return end
		if o.ClassName == "ScreenGui" or o.ClassName == "Folder" then local s = 1 for _, k in d.kids do if k.ClassName == "UIScale" then s = INST[k].Scale USC = s end end for _, k in d.kids do walk(k, 0, 0, SCREEN.X, SCREEN.Y, 0, 0) end return end
		if not d.Size or type(d.Size) ~= "table" then return end
		local s = USC local p, q, a = d.Position or { 0, 0, 0, 0 }, d.Size, d.AnchorPoint or { X = 0, Y = 0 }
		local w, h = q[1] * W + q[2] * s, q[3] * H + q[4] * s local x, y = X + p[1] * W + p[2] * s - a.X * w, Y + p[3] * H + p[4] * s - a.Y * h
		z = math.max(z, d.ZIndex or 1) local st, r for _, k in d.kids do if k.ClassName == "UIStroke" and INST[k].Enabled ~= false then st = c3(INST[k].Color) elseif k.ClassName == "UICorner" then r = 999 end end
		local t = o.ClassName == "TextLabel" or o.ClassName == "TextButton" local img = o.ClassName == "ImageLabel" and d.ImageContent and (d.ImageContent.was or d.ImageContent.Object) n += 1
		print(string.format('H %s {"x":%.1f,"y":%.1f,"w":%.1f,"h":%.1f,"c":"%s","a":%.2f,"z":%d,"r":%.1f%s%s%s%s}', name, x, y, w, h, c3(d.BackgroundColor3 or Color3.new(0, 0, 0)), if img then 1 else d.BackgroundTransparency or 0, z * 1000 + n, d.Rotation or 0, if st then ',"st":"' .. st .. '"' else "", if r then ',"o":999' else "", if img then ',"img":"' .. tostring(img.id) .. '"' else "", if t and d.Text ~= "" then string.format(',"t":"%s","p":%d,"tc":"%s","al":"%s","wr":%s,"top":%s,"b":%s', esc(string.gsub(string.gsub(d.Text, "\n", "<br>"), "size=\"13\"", "style='font-size:9px'")), math.round(d.TextSize * USC / (675 / 720)), c3(d.TextColor3), if o.ClassName == "TextButton" then "center" else string.lower((d.TextXAlignment or { Name = "Center" }).Name), if d.TextWrapped then "true" else "false", if d.TextYAlignment and d.TextYAlignment.Name == "Top" then "true" else "false", if d.TextWrapped and o.ClassName ~= "TextButton" then "true" else "false") else ""))
		for _, k in d.kids do walk(k, x, y, w, h, z, 0) end
	end
	walk(pg, 0, 0, SCREEN.X, SCREEN.Y, 0, 0)
end
local function snap(name) look(name) glass(name) end
