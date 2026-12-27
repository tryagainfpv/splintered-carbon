--!native
--!optimize 2
-- Builds every mesh and picture from the packed data. Nothing has to be uploaded
local AssetService = game:GetService("AssetService")
local Pack = require(script.Parent.Pack) :: any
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

export type Made = { name: string, group: string, part: any, mesh: any, c: vector, item: any, ids: { number }, keys: { { number } }, content: any }

function Loader.load(progress: (number, string) -> ()): (any, any)
	local last = os.clock()
	local function breathe()
		if os.clock() - last > 0.02 then
			task.wait()
			last = os.clock()
		end
	end
	-- the data, one long run of bytes cut into modules
	progress(0, "Unpacking")
	local text = {}
	for i = 1, Pack.modules do
		text[i] = require((script.Parent :: any).Data:FindFirstChild(string.format("D%02d", i))) :: any
	end
	local bytes: buffer = (game:GetService("EncodingService") :: any):Base64Decode(buffer.fromstring(table.concat(text)))
	table.clear(text)
	breathe()

	local textures: { [string]: any } = {}
	local largest = 1024
	local made: { Made } = {}
	local raws: { [any]: buffer } = {}
	for i, it in Pack.items do
		local z = buffer.create(it.len)
		buffer.copy(z, 0, bytes, it.off, it.len)
		local raw = unsqueeze(z, it.raw)
		if it.kind == "tex" then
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
			-- as large as Roblox allows: if there is never room for one this size, halve it
			local w, h = it.w, it.h
			while true do
				if w <= largest then
					local im = slot(function()
						return AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
					end, 20)
					if im then
						im:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px)
						textures[it.name] = freeze(im, "a picture")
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
		else
			raws[it] = raw
		end
		progress(0.45 * i / #Pack.items, "Painting the plant")
		breathe()
	end

	local kept: { [any]: any } = {}
	local function place(it: any, content: any): any
		local part: any = AssetService:CreateMeshPartAsync(content, OPTIONS)
		flat(part)
		part.Name = it.name
		if it.rgb then
			part.Color = Color3.fromRGB(it.rgb[1], it.rgb[2], it.rgb[3])
		end
		if it.tex then
			part.TextureContent = textures[it.tex]
		end
		return part
	end
	local function build(it: any): Made
		if kept[it] then
			local m = table.clone(kept[it])
			m.part = place(it, m.content)
			return m
		end
		local raw, k = raws[it], S / it.scale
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
		local ids: { number }, keys: { { number } } = {}, {}
		if it.kind == "uv" then
			local U = table.create(it.nu)
			for u = 0, it.nu - 1 do
				U[u + 1] = m:AddUV(Vector2.new(buffer.readu16(raw, o + u * 4) / 16384, buffer.readu16(raw, o + u * 4 + 2) / 16384))
			end
			o += it.nu * 4
			for t = 0, it.nt - 1 do
				local a = o + t * 12
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				m:SetFaceUVs(f, { U[buffer.readu16(raw, a + 6) + 1], U[buffer.readu16(raw, a + 8) + 1], U[buffer.readu16(raw, a + 10) + 1] })
				if t % 512 == 0 then
					breathe()
				end
			end
		elseif it.kind == "one" then
			for t = 0, it.nt - 1 do
				local a = o + t * 6
				m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
			end
		else
			-- a colour of its own for each face: plain ones, or a paint and a direction to be lit
			local wide = if it.kind == "col" then 3 else 2
			for c = 0, it.nc - 1 do
				local a = o + c * wide
				if wide == 3 then
					ids[c + 1] = m:AddColor(Color3.fromRGB(buffer.readu8(raw, a), buffer.readu8(raw, a + 1), buffer.readu8(raw, a + 2)), 1)
				else
					local key = { buffer.readu8(raw, a), buffer.readu8(raw, a + 1) }
					keys[c + 1] = key
					ids[c + 1] = m:AddColor(if it.dir then Look.full(Pack.cars[it.group].pal, key[1]) else Look.wheel(Pack.cars[it.group].pal, key), 1)
				end
			end
			o += it.nc * wide
			o += o % 2
			for t = 0, it.nt - 1 do
				local a = o + t * 8
				local f = m:AddTriangle(V[buffer.readu16(raw, a) + 1], V[buffer.readu16(raw, a + 2) + 1], V[buffer.readu16(raw, a + 4) + 1])
				local c = ids[buffer.readu16(raw, a + 6) + 1]
				m:SetFaceColors(f, { c, c, c })
				if t % 512 == 0 then
					breathe()
				end
			end
		end
		local content = freeze(m, "a mesh")
		local part = place(it, content)
		last = os.clock() - 1
		breathe()
		local out: Made = { content = content, name = it.name, group = it.group, part = part, mesh = m, c = Vector3.new(it.c[1], it.c[2], it.c[3]) :: any, item = it, ids = ids, keys = keys }
		kept[it] = out
		return out
	end
	Loader.build = build

	-- one piece of a car's body: every face in it looks nearly the same way, so the light on it is one tint
	local tints: { [any]: { Color3 } } = {}
	function Loader.piece(it: any): any
		local m = build(it)
		if not tints[it] then
			local raw = raws[it]
			local ko = it.nv * 6
			local to = ko + it.nc * 2
			to += to % 2
			local count: { [number]: number } = {}
			for t = 0, it.nt - 1 do
				local q = buffer.readu8(raw, ko + buffer.readu16(raw, to + t * 8 + 6) * 2)
				count[q] = (count[q] or 0) + 1
			end
			tints[it] = Look.tints(Pack.cars[it.group].pal, count)
		end
		return { part = m.part, c = m.c, dir = it.dir + 1, tint = tints[it] }
	end
	-- the arena and everything there is one of. Cars are built when they are wanted
	local plans: { [string]: { any } } = {}
	local jobs = {}
	for _, it in Pack.items do
		if it.kind == "tex" then
			continue
		end
		if Pack.cars[it.group] then
			plans[it.group] = plans[it.group] or {}
			table.insert(plans[it.group], it)
		else
			table.insert(jobs, it)
		end
	end
	for i, it in jobs do
		table.insert(made, build(it))
		progress(0.45 + 0.4 * i / #jobs, "Building the plant")
	end
	return made, plans
end

return Loader
