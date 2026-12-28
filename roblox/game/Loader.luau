--!native
--!optimize 2
-- Builds every mesh and picture from the packed data. Nothing has to be uploaded
local AssetService = game:GetService("AssetService")
local Look = require(script.Parent.Look) :: any
local S = 3.5 -- studs to the metre

local Loader = { S = S }

-- Roblox lets a player's machine hold only a few editable meshes and pictures at a time. So each one is built, turned into
-- fixed content, and thrown away before the next. A slot can take a moment to come free
local function slot(make: () -> any, tries: number): any
	for i = 1, tries do
		local o = make()
		if o then
			return o
		end
		if i < tries then
			task.wait(0.05)
		end
	end
	return nil
end
local function freeze(o: any, what: string): any
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(o))
	if result ~= Enum.CreateContentResult.Success then
		error("Roblox would not keep " .. what .. ": " .. tostring(result))
	end
	o:Destroy()
	return content
end
local OPTIONS = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }

-- Making a mesh takes Roblox a few frames, most of it waiting. Several are made side by side, and this returns when all are done
function Loader.all(list: { any }, make: (any) -> (), progress: ((number) -> ())?)
	local at, open, done, wrong = 0, 0, 0, nil :: any
	for _ = 1, 5 do
		open += 1
		task.spawn(function()
			while at < #list and not wrong do
				at += 1
				local ok, e = pcall(make, list[at])
				if not ok then
					wrong = wrong or e
				end
				done += 1
				if progress then
					progress(done / #list)
				end
			end
			open -= 1
		end)
	end
	while open > 0 do
		task.wait()
	end
	if wrong then
		error(wrong, 0)
	end
end

local function flat(part: any)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
end
Loader.flat = flat

-- another part with the same mesh. A copy that lost its mesh is made again from the mesh itself
function Loader.copy(m: any): any
	local q = m.part:Clone()
	local ok, has = pcall(function()
		return q.MeshContent.SourceType ~= Enum.ContentSourceType.None
	end)
	if ok and has then
		return q
	end
	q:Destroy()
	q = AssetService:CreateMeshPartAsync(m.content, OPTIONS)
	flat(q)
	for _, c in m.part:GetChildren() do
		c:Clone().Parent = q
	end
	q.Name, q.Color, q.Transparency, q.Material, q.Size = m.part.Name, m.part.Color, m.part.Transparency, m.part.Material, m.part.Size
	return q
end

local function unsqueeze(b: buffer, size: number): buffer
	local ok, out = pcall(function()
		return (game:GetService("EncodingService") :: any):DecompressBuffer(b, Enum.CompressionAlgorithm.Zstd)
	end)
	if ok and out and buffer.len(out) == size then
		return out
	end
	error("could not unpack: " .. tostring(out))
end

-- pictures that must stay as they are drawn, because a tinted surface looks at them for as long as it is there
Loader.held = {}

export type Made = { name: string, group: string, part: any, mesh: any, c: vector, item: any, content: any }

-- One pack of pieces: a folder with a list of what is in it and the data, cut into modules. Pieces are built when they are asked for
local largest = 1024
function Loader.open(folder: any): any
	local Meta = require(folder:WaitForChild("Pack")) :: any
	local last = os.clock()
	local function breathe()
		if os.clock() - last > Loader.slice then
			task.wait()
			last = os.clock()
		end
	end
	local text = {}
	for i = 1, Meta.modules do
		text[i] = require(folder:WaitForChild(string.format("D%02d", i))) :: any
	end
	breathe()
	local bytes: buffer = (game:GetService("EncodingService") :: any):Base64Decode(buffer.fromstring(table.concat(text)))
	table.clear(text)
	breathe()
	local function read(it: any): buffer
		local z = buffer.create(it.len)
		buffer.copy(z, 0, bytes, it.off, it.len)
		return unsqueeze(z, it.raw)
	end
	local textures: { [string]: any } = {}
	local names: { [string]: any } = {}
	for _, it in Meta.items do
		if it.kind == "tex" then
			names[it.name] = it
		end
	end
	local drawing: { [string]: boolean } = {}
	local function picture(name: string, live: boolean?): any
		while drawing[name] do
			task.wait()
		end
		if textures[name] then
			return textures[name]
		end
		drawing[name] = true
		local it = names[name]
		local raw = read(it)
		-- 256 colours, then one byte for each dot
		local pal = table.create(256, 0)
		for c = 0, 255 do
			pal[c + 1] = bit32.bor(buffer.readu8(raw, c * 3), bit32.lshift(buffer.readu8(raw, c * 3 + 1), 8), bit32.lshift(buffer.readu8(raw, c * 3 + 2), 16), 0xff000000)
		end
		local n = it.w * it.h
		local px = buffer.create(n * 4)
		for k = 0, n - 1 do
			buffer.writeu32(px, k * 4, pal[buffer.readu8(raw, 768 + k) + 1])
		end
		if it.clear then
			for k = 0, n - 1 do
				buffer.writeu8(px, k * 4 + 3, buffer.readu8(raw, 768 + n + k))
			end
		end
		-- as large as Roblox allows: if there is never room for one this size, halve it
		local w, h = it.w, it.h
		while true do
			if w <= largest then
				local im = slot(function()
					return AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
				end, 20)
				if im then
					im:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px)
					if live then
						table.insert(Loader.held, im)
						textures[it.name] = Content.fromObject(im)
					else
						textures[it.name] = freeze(im, "a picture")
					end
					break
				end
				largest = w // 2
				if largest < 128 then
					error("Roblox had no room for a picture (" .. it.name .. ")")
				end
				warn("Splintered Carbon: no room for a picture of " .. w .. ", trying " .. largest)
			end
			local W, H = w // 2, h // 2
			local small = buffer.create(W * H * 4)
			for y = 0, H - 1 do
				for x = 0, W - 1 do
					for c = 0, 3 do
						local a = (y * 2 * w + x * 2) * 4 + c
						buffer.writeu8(small, (y * W + x) * 4 + c, (buffer.readu8(px, a) + buffer.readu8(px, a + 4) + buffer.readu8(px, a + w * 4) + buffer.readu8(px, a + w * 4 + 4)) // 4)
					end
				end
			end
			w, h, px = W, H, small
			breathe()
		end
		drawing[name] = nil
		breathe()
		return textures[name]
	end
	-- a car's paint: its sheet, how much each part of it shines, and a tint that can change at any time
	local paints: { [string]: any } = {}
	local mixing: { [string]: boolean } = {}
	local function paint(car: string): any
		while mixing[car] do
			task.wait()
		end
		if not paints[car] then
			mixing[car] = true
			local ok, e = pcall(function()
				paints[car] = (AssetService :: any):CreateSurfaceAppearanceAsync({ ColorMap = picture("skin_" .. car, true), RoughnessMap = picture("shine_" .. car, true) })
			end)
			mixing[car] = nil
			if not ok then
				error(e, 0)
			end
		end
		return paints[car]
	end
	-- arenas have their light painted in. A face that is side-on to the sun gets nothing from it, so that is how all of theirs are turned
	local sun = Meta.sun
	local aside: Vector3? = nil
	if sun then
		local l = math.sqrt(sun[1] * sun[1] + sun[3] * sun[3])
		aside = Vector3.new(-sun[3] / l, 0, sun[1] / l)
	end
	local kept: { [any]: any } = {}
	local stock = false
	local function place(it: any, content: any): any
		local part: any = AssetService:CreateMeshPartAsync(content, OPTIONS)
		flat(part)
		part.Name = it.name
		if it.rgb then
			local c = Color3.fromRGB(it.rgb[1], it.rgb[2], it.rgb[3])
			local shines = it.group == "lamp" or it.name == "glow" or string.sub(it.name, -4) == "_lit"
			part.Color = if shines then Look.neon(c) else c
		end
		if it.kind == "skin" then
			paint(it.group):Clone().Parent = part
		elseif it.kind == "col" and (it.group == "thing" or it.group == "puff" or it.group == "heli") then
			part.Color = Look.dim(part.Color)
		end
		if it.tex then
			part.TextureContent = picture(it.tex)
		end
		return part
	end
	local function build(it: any): Made
		if kept[it] then
			-- one that is in stock is there at once: nothing here may wait, because fights call it
			local m = table.clone(kept[it])
			m.part = Loader.copy(m)
			return m
		end
		local raw, k = read(it), S / it.scale
		local m = slot(function()
			return AssetService:CreateEditableMesh()
		end, 60)
		if not m then
			error("Roblox had no room for a mesh (" .. it.group .. " " .. it.name .. ")")
		end
		local V, nv = table.create(it.nv), it.nv
		for v = 0, nv - 1 do
			V[v + 1] = m:AddVertex(Vector3.new(buffer.readi16(raw, v * 6) * k, buffer.readi16(raw, v * 6 + 2) * k, buffer.readi16(raw, v * 6 + 4) * k))
		end
		breathe()
		local o = nv * 6
		local still = if aside and it.group ~= "heli" then m:AddNormal(aside) else nil
		if it.kind == "skin" then
			local U, N = table.create(it.nu), table.create(it.nn)
			for u = 0, it.nu - 1 do
				U[u + 1] = m:AddUV(Vector2.new(buffer.readu16(raw, o + u * 4) / 16384, buffer.readu16(raw, o + u * 4 + 2) / 16384))
			end
			o += it.nu * 4
			for u = 0, it.nn - 1 do
				N[u + 1] = m:AddNormal(vector.normalize(vector.create(buffer.readi8(raw, o + u * 3), buffer.readi8(raw, o + u * 3 + 1), buffer.readi8(raw, o + u * 3 + 2))) :: any)
			end
			o += it.nn * 3
			o += o % 2
			breathe()
			for t = 0, it.nt - 1 do
				local a = o + t * 18
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				m:SetFaceUVs(f, { U[buffer.readu16(raw, a + 6) + 1], U[buffer.readu16(raw, a + 8) + 1], U[buffer.readu16(raw, a + 10) + 1] })
				m:SetFaceNormals(f, { N[buffer.readu16(raw, a + 12) + 1], N[buffer.readu16(raw, a + 14) + 1], N[buffer.readu16(raw, a + 16) + 1] })
				if t % 512 == 0 then
					breathe()
				end
			end
		elseif it.kind == "uv" then
			local U = table.create(it.nu)
			for u = 0, it.nu - 1 do
				U[u + 1] = m:AddUV(Vector2.new(buffer.readu16(raw, o + u * 4) / 16384, buffer.readu16(raw, o + u * 4 + 2) / 16384))
			end
			o += it.nu * 4
			for t = 0, it.nt - 1 do
				local a = o + t * 12
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				m:SetFaceUVs(f, { U[buffer.readu16(raw, a + 6) + 1], U[buffer.readu16(raw, a + 8) + 1], U[buffer.readu16(raw, a + 10) + 1] })
				if still then
					m:SetFaceNormals(f, { still, still, still })
				end
				if t % 512 == 0 then
					breathe()
				end
			end
		elseif it.kind == "one" then
			for t = 0, it.nt - 1 do
				local a = o + t * 6
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				if still then
					m:SetFaceNormals(f, { still, still, still })
				end
			end
		else
			local ids: { number } = {}
			-- a colour of its own for each face
			for c = 0, it.nc - 1 do
				local a = o + c * 3
				ids[c + 1] = m:AddColor(Color3.fromRGB(buffer.readu8(raw, a), buffer.readu8(raw, a + 1), buffer.readu8(raw, a + 2)), 1)
			end
			o += it.nc * 3
			o += o % 2
			for t = 0, it.nt - 1 do
				local a = o + t * 8
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				local c = ids[buffer.readu16(raw, a + 6) + 1]
				m:SetFaceColors(f, { c, c, c })
				if still then
					m:SetFaceNormals(f, { still, still, still })
				end
				if t % 512 == 0 then
					breathe()
				end
			end
		end
		local content = freeze(m, "a mesh")
		local part = place(it, content)
		last = os.clock() - 1
		breathe()
		local out: Made = { content = content, name = it.name, group = it.group, part = part, mesh = m, c = Vector3.new(it.c[1], it.c[2], it.c[3]) :: any, item = it }
		if stock then
			local first = table.clone(out)
			first.part = part:Clone()
			kept[it] = first
		end
		return out
	end
	-- makes every piece now, so that anything can be put on the field later without a wait
	local function fill(progress: (number) -> ())
		stock = true
		local list = {}
		for _, it in Meta.items do
			if it.kind ~= "tex" and not kept[it] then
				table.insert(list, it)
			end
		end
		Loader.all(list, function(it)
			build(it).part:Destroy()
		end, progress)
	end
	-- a flat sheet with a picture on it, w studs across, lying on the ground
	local function sheet(name: string, w: number): any
		local m = slot(function()
			return AssetService:CreateEditableMesh()
		end, 60)
		local V, U = {}, {}
		for i, q in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
			V[i] = m:AddVertex(Vector3.new(q[1] * w / 2, 0, q[2] * w / 2))
			U[i] = m:AddUV(Vector2.new((1 - q[1]) / 2, (1 - q[2]) / 2))
		end
		for _, t in { { 1, 2, 3 }, { 1, 3, 4 } } do
			m:SetFaceUVs(m:AddTriangle(V[t[1]], V[t[2]], V[t[3]]), { U[t[1]], U[t[2]], U[t[3]] })
		end
		local part: any = AssetService:CreateMeshPartAsync(freeze(m, "a sheet"), OPTIONS)
		flat(part)
		part.DoubleSided = true
		part.TextureContent = picture(name)
		return part
	end

	return { meta = Meta, build = build, breathe = breathe, picture = picture, fill = fill, sheet = sheet }
end
Loader.slice = 0.02

return Loader
