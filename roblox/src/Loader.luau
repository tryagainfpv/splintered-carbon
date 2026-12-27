--!native
--!optimize 2
-- Builds every mesh and picture from the packed data. Nothing has to be uploaded
local AssetService = game:GetService("AssetService")
local Pack = require(script.Parent.Pack) :: any
local Look = require(script.Parent.Look) :: any
local S = 3.5 -- studs to the metre

local Loader = { S = S }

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
		return q.MeshContent.Object ~= nil
	end)
	if ok and has then
		return q
	end
	q:Destroy()
	q = AssetService:CreateMeshPartAsync(Content.fromObject(m.mesh), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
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

export type Made = { name: string, group: string, part: any, mesh: any, c: vector, item: any, ids: { number }, keys: { { number } } }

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
			local im = AssetService:CreateEditableImage({ Size = Vector2.new(it.w, it.h) })
			if not im then
				error("Roblox would not make a picture (out of memory for editable images)")
			end
			im:WritePixelsBuffer(Vector2.zero, Vector2.new(it.w, it.h), px)
			textures[it.name] = im
		else
			raws[it] = raw
		end
		progress(0.45 * i / #Pack.items, "Painting the plant")
		breathe()
	end

	local function build(it: any): Made
		local raw, k = raws[it], S / it.scale
		local m = AssetService:CreateEditableMesh()
		if not m then
			error("Roblox would not make a mesh (out of memory for editable meshes)")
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
			local wheel = it.kind == "key" and string.sub(it.name, 1, 4) ~= "body"
			for c = 0, it.nc - 1 do
				local a = o + c * wide
				if wide == 3 then
					ids[c + 1] = m:AddColor(Color3.fromRGB(buffer.readu8(raw, a), buffer.readu8(raw, a + 1), buffer.readu8(raw, a + 2)), 1)
				else
					local key = { buffer.readu8(raw, a), buffer.readu8(raw, a + 1) }
					keys[c + 1] = key
					ids[c + 1] = m:AddColor(if wheel then Look.wheel(Pack.cars[it.group].pal, key) else Color3.new(0.2, 0.2, 0.2), 1)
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
		local part: any = AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		flat(part)
		part.Name = it.name
		if it.rgb then
			part.Color = Color3.fromRGB(it.rgb[1], it.rgb[2], it.rgb[3])
		end
		if it.tex then
			part.TextureContent = Content.fromObject(textures[it.tex])
		end
		last = os.clock() - 1
		breathe()
		return { name = it.name, group = it.group, part = part, mesh = m, c = Vector3.new(it.c[1], it.c[2], it.c[3]) :: any, item = it, ids = ids, keys = keys }
	end
	Loader.build = build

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
