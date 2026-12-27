-- A stand-in for the parts of Roblox the prototype uses. It is strict: an unknown property or method is an error
local MESHES, INST = {}, {}
local function V2(x, y) return { X = x, Y = y } end
local Vector3 = { new = function(x, y, z) return vector.create(x or 0, y or 0, z or 0) end, zero = vector.create(0, 0, 0) }
local Vector2 = { new = V2, zero = V2(0, 0) }
local Color3mt = {} Color3mt.__index = Color3mt
local Color3 = { new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3mt) end }
Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
function Color3mt:Lerp(o, t) return Color3.new(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end
-- frames: position p and three columns
local CF = {} 
local function cf(p, x, y, z) assert(type(p) == "vector" and p.x == p.x, "bad CFrame position") return setmetatable({ Position = p, x = x, y = y, z = z }, CF) end
CF.__index = function(s, k) if k == "Rotation" then return cf(Vector3.zero, s.x, s.y, s.z) end error("CFrame." .. tostring(k)) end
local I3 = { Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1) }
local function tr(c, v) return c.x * v.x + c.y * v.y + c.z * v.z end
CF.__mul = function(a, b) if type(b) == "vector" then return a.Position + tr(a, b) end return cf(a.Position + tr(a, b.Position), tr(a, b.x), tr(a, b.y), tr(a, b.z)) end
CF.__add = function(a, v) return cf(a.Position + v, a.x, a.y, a.z) end
local function rx(a) local c, s = math.cos(a), math.sin(a) return cf(Vector3.zero, I3[1], Vector3.new(0, c, s), Vector3.new(0, -s, c)) end
local function ry(a) local c, s = math.cos(a), math.sin(a) return cf(Vector3.zero, Vector3.new(c, 0, -s), I3[2], Vector3.new(s, 0, c)) end
local function rz(a) local c, s = math.cos(a), math.sin(a) return cf(Vector3.zero, Vector3.new(c, s, 0), Vector3.new(-s, c, 0), I3[3]) end
local CFrame = {}
CFrame.new = function(x, y, z) return cf(if type(x) == "vector" then x else Vector3.new(x, y, z), I3[1], I3[2], I3[3]) end
CFrame.Angles = function(a, b, c) return rx(a) * ry(b) * rz(c) end
CFrame.fromMatrix = function(p, x, y, z) z = z or vector.cross(x, y) for _, q in { x, y, z } do assert(math.abs(vector.magnitude(q) - 1) < 0.02, "fromMatrix: not unit") end assert(vector.dot(vector.cross(x, y), z) > 0.95, "fromMatrix: left-handed or skewed") return cf(p, x, y, z) end
local function look(p, d) d = vector.normalize(d) local z = -d local x = vector.cross(Vector3.new(0, 1, 0), z) if vector.magnitude(x) < 1e-4 then x = I3[1] end x = vector.normalize(x) return cf(p, x, vector.cross(z, x), z) end
CFrame.lookAt = function(a, b) return look(a, b - a) end
CFrame.lookAlong = function(a, d) return look(a, d) end
CFrame.fromAxisAngle = function(ax, a) local c, s = math.cos(a), math.sin(a) local function t(v) return v * c + vector.cross(ax, v) * s + ax * (vector.dot(ax, v) * (1 - c)) end return cf(Vector3.zero, t(I3[1]), t(I3[2]), t(I3[3])) end
local UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromScale = function(a, c) return { a, 0, c, 0 } end, fromOffset = function(b, d) return { 0, b, 0, d } end }
local Font = { new = function(f, w, s) return { f, w, s } end }
local Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(q, n) local v = { Name = n, Value = 200, E = k } q[n] = v return v end }) t[k] = e return e end })
local Content = { fromObject = function(o) return { Object = o, SourceType = Enum.ContentSourceType.Object } end }
-- instances. what each class may have
local BASE = { "Name", "Parent" }
local PART = { "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow", "Material", "Color", "Transparency", "Size", "CFrame" }
local GUI = { "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "Visible", "ZIndex" }
local CLASS = { Part = PART, WedgePart = PART, MeshPart = { "TextureContent", "MeshContent" }, Folder = {}, PointLight = { "Range", "Brightness", "Color", "Shadows" }, BloomEffect = { "Intensity", "Size", "Threshold" }, ColorCorrectionEffect = { "Brightness", "TintColor" }, ColorGradingEffect = { "TonemapperPreset" }, ScreenGui = { "IgnoreGuiInset", "ResetOnSpawn", "DisplayOrder" }, Frame = GUI, TextLabel = { "FontFace", "TextSize", "TextColor3", "TextXAlignment", "Text", "TextStrokeColor3", "TextStrokeTransparency", "TextWrapped", "TextYAlignment" }, Camera = { "CameraType", "CFrame", "FieldOfView" }, Lighting = { "Ambient", "OutdoorAmbient", "Brightness", "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "FogEnd" } }
for _, k in PART do table.insert(CLASS.MeshPart, k) end for _, k in GUI do table.insert(CLASS.TextLabel, k) end
local M = {}
local function make(cls)
	assert(CLASS[cls], "no class " .. tostring(cls)) local ok = {} for _, k in CLASS[cls] do ok[k] = true end for _, k in BASE do ok[k] = true end
	local d = { ClassName = cls, Transparency = 0, Visible = true, Size = Vector3.new(4, 1, 2), CFrame = CFrame.new(0, 0, 0), Color = Color3.new(0.64, 0.64, 0.65), kids = {} }
	local o o = setmetatable({}, { __index = function(_, k) if M[k] then return M[k] end if ok[k] or k == "ClassName" or k == "kids" or k == "item" then return d[k] end error(cls .. " has no " .. tostring(k)) end,
		__newindex = function(_, k, v) assert(ok[k], cls .. " has no " .. tostring(k)) assert(v ~= nil or k == "Parent", "nil for " .. k) if k == "Size" and type(v) == "vector" then assert(v.x == v.x and v.x >= 0 and v.y >= 0 and v.z >= 0, "bad size") assert(math.max(v.x, v.y, v.z) <= 2048, cls .. " too large " .. tostring(v)) end if k == "Parent" and v then table.insert(v.kids, o) end d[k] = v end })
	INST[o] = d table.insert(INST, o) return o
end
function M:Destroy() INST[self].Parent = nil end function M:GetChildren() return self.kids end function M:IsA(c) return self.ClassName == c end
function M:Clone() local o = make(self.ClassName) for k, v in INST[self] do if k ~= "Parent" and k ~= "kids" then INST[o][k] = v end end if LOSE then INST[o].MeshContent = { SourceType = Enum.ContentSourceType.None } INST[o].item = nil end return o end
local shot = { X = 1200, Y = 675 }
function M:WorldToViewportPoint(p) local c = INST[self].CFrame local v = p - c.Position local x, y, z = vector.dot(v, c.x), vector.dot(v, c.y), -vector.dot(v, c.z) local f = shot.Y / 2 / math.tan(math.rad(INST[self].FieldOfView) / 2) return { X = shot.X / 2 + x / z * f, Y = shot.Y / 2 - y / z * f, Z = z }, z > 0 end
local Instance = { new = make }
-- meshes and pictures
-- like a Play Solo client: only so many editable things alive at once
local ALIVE, PIX, MOSTM, MOSTP = 0, 0, MAXM or 8, MAXP or 16 * 1048576
local EM = {} EM.__index = EM
function EM:Destroy() assert(not self.dead) self.dead = true ALIVE -= 1 end local count = { calls = 0, set = 0 }
function EM:AddVertex(p) assert(not self.dead) assert(type(p) == "vector") count.calls += 1 table.insert(self.v, p) assert(#self.v <= 60000, "too many vertices") return #self.v end
function EM:AddUV(p) count.calls += 1 assert(p.X >= -0.01 and p.X <= 1.01 and p.Y >= -0.01 and p.Y <= 1.01, "uv out of range") table.insert(self.u, p) return #self.u end
function EM:AddColor(c, a) assert(a == 1) count.calls += 1 table.insert(self.c, c) return #self.c end
function EM:SetColor(i, c) assert(not self.dead, 'painted a dead mesh') assert(self.c[i] and c) count.set += 1 self.c[i] = c end
function EM:AddTriangle(a, b, c) count.calls += 1 assert(self.v[a] and self.v[b] and self.v[c], "no such vertex") assert(a ~= b and b ~= c and a ~= c, "flat triangle") table.insert(self.t, { a, b, c }) assert(#self.t <= 20000, "too many triangles") return #self.t end
function EM:SetFaceUVs(f, q) assert(#q == 3 and self.u[q[1]] and self.u[q[2]] and self.u[q[3]]) self.t[f].uv = q end
function EM:SetFaceColors(f, q) assert(#q == 3 and self.c[q[1]]) self.t[f].col = q[1] end
local Asset = {}
function Asset:CreateEditableMesh() if ALIVE >= MOSTM then return nil end ALIVE += 1 PEAK = math.max(PEAK or 0, ALIVE) local m = setmetatable({ v = {}, u = {}, c = {}, t = {} }, EM) table.insert(MESHES, m) m.id = #MESHES return m end
function Asset:CreateDataModelContentAsync(c) assert(not c.Object.dead) return Enum.CreateContentResult.Success, { SourceType = Enum.ContentSourceType.Opaque, was = c.Object } end
function Asset:CreateMeshPartAsync(c, o) if c.Object then assert(not c.Object.dead) end local m = c.Object or c.was local lo, hi = m.v[1], m.v[1] for _, v in m.v do lo = vector.min(lo, v) hi = vector.max(hi, v) end local p = make("MeshPart") p.Size = hi - lo m.size = hi - lo m.mid = (lo + hi) * 0.5 assert(vector.magnitude(m.mid) < 0.03 * math.max(1, vector.magnitude(m.size) * 0.01), "mesh not centred " .. tostring(m.mid)) INST[p].item = m INST[p].MeshContent = c return p end
local IMG = 0
function Asset:CreateEditableImage(o) local by = o.Size.X * o.Size.Y * 4 if PIX + by > MOSTP then return nil end PIX += by return { id = IMG + 1, size = o.Size, Destroy = function(s) PIX -= by IMG += 1 end, WritePixelsBuffer = function(s, p, z, b) assert(buffer.len(b) == z.X * z.Y * 4) end } end
local Enc = {}
function Enc:Base64Decode(b) return buffer.create(PACK_LEN) end
local nth = 0
local B64 = {} for i = 1, 64 do B64[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end
function Enc:DecompressBuffer(b, a) nth += 1 local r = RAW[nth] if type(r) == "number" then return buffer.create(r) end local n = #r // 4 * 3 local out = buffer.create(n) local j = 0 for i = 1, #r, 4 do local x, y, z, w = string.byte(r, i, i + 3) local q = B64[x] * 262144 + B64[y] * 4096 + (B64[z] or 0) * 64 + (B64[w] or 0) buffer.writeu8(out, j, q // 65536) buffer.writeu8(out, j + 1, q // 256 % 256) buffer.writeu8(out, j + 2, q % 256) j += 3 end local want = RAWLEN[nth] local cut = buffer.create(want) buffer.copy(cut, 0, out, 0, want) return cut end
local keys, pads = {}, {}
local UIS = { InputBegan = { Connect = function() end } }
function UIS:IsKeyDown(k) return keys[k.Name] or false end function UIS:IsMouseButtonPressed() return keys.Mouse or false end function UIS:GetConnectedGamepads() return pads end function UIS:GetGamepadState() return {} end
local STEP local Run = {} function Run:BindToRenderStep(n, p, f) STEP = f end
local Light = make("Lighting") local Work = make("Folder") INST[Work].cam = make("Camera") local cam = INST[Work].cam
local workspace = { CurrentCamera = cam, kids = Work.kids, BulkMoveTo = function(_, p, c, m) assert(#p == #c) for i, q in p do q.CFrame = c[i] end end }
local pg = make("Folder")
local later = {}
local task = { wait = function() return 0 end, delay = function(t, f) table.insert(later, { t, f }) end }
local mods = {}
local function node(path) return setmetatable({}, { __index = function(_, k) if k == "Parent" then return node("") elseif k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return node(n) end elseif k == "path" then return path end return node(k) end }) end
local function require(n) local p = n.path if mods[p] == nil then assert(MOD[p], "no module " .. tostring(p)) mods[p] = MOD[p](node(p)) end return mods[p] end
local game = {}
function game:GetService(n) return ({ Players = { LocalPlayer = { WaitForChild = function() return pg end } }, RunService = Run, UserInputService = UIS, Lighting = Light, StarterGui = { SetCoreGuiEnabled = function() end }, ReplicatedStorage = { WaitForChild = function() return node("") end }, AssetService = Asset, EncodingService = Enc, Stats = { RenderCPUFrameTime = 0.004, RenderGPUFrameTime = 0.006, SceneDrawcallCount = 300, SceneTriangleCount = 200000 } })[n] or error("service " .. n) end
local warn = function(...) print("WARN", ...) end
local script = node("Game")
