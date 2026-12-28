local TOUCHY, LOCKED = false, false
-- A stand-in for the parts of Roblox the prototype uses. It is strict: an unknown property or method is an error
local MESHES, INST = {}, {}
local function V2(x, y) return { X = x, Y = y } end
local Vector3 = { new = function(x, y, z) return vector.create(x or 0, y or 0, z or 0) end, zero = vector.create(0, 0, 0) }
local Vector2 = { new = V2, zero = V2(0, 0) }
local Color3mt = {} Color3mt.__index = Color3mt
local Color3 = { new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3mt) end }
Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
Color3.fromHex = function(h) h = string.gsub(h, '#', '') return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16)) end
function Color3mt:ToHex() return string.format('%02X%02X%02X', self.R * 255, self.G * 255, self.B * 255) end
function Color3mt:Lerp(o, t) return Color3.new(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end
-- frames: position p and three columns
local CF = {} 
local function cf(p, x, y, z) assert(type(p) == "vector" and p.x == p.x, "bad CFrame position") return setmetatable({ Position = p, x = x, y = y, z = z }, CF) end
CF.__index = function(s, k) if k == "Rotation" then return cf(Vector3.zero, s.x, s.y, s.z) elseif k == "RightVector" then return s.x elseif k == "UpVector" then return s.y elseif k == "LookVector" then return -s.z end error("CFrame." .. tostring(k)) end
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
CFrame.lookAt = function(a, b, up) return CFrame.lookAlong(a, b - a, up) end
CFrame.fromEulerAnglesYXZ = function(x, y, z) return CFrame.Angles(0, y, 0) * CFrame.Angles(x, 0, 0) * CFrame.Angles(0, 0, z) end
CFrame.lookAlong = function(a, d, up) return if up then (function() d = vector.normalize(d) local z = -d local x = vector.normalize(vector.cross(up, z)) return cf(a, x, vector.cross(z, x), z) end)() else look(a, d) end
CFrame.fromAxisAngle = function(ax, a) local c, s = math.cos(a), math.sin(a) local function t(v) return v * c + vector.cross(ax, v) * s + ax * (vector.dot(ax, v) * (1 - c)) end return cf(Vector3.zero, t(I3[1]), t(I3[2]), t(I3[3])) end
local UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end, fromScale = function(a, c) return { a, 0, c, 0 } end, fromOffset = function(b, d) return { 0, b, 0, d } end }
local UDim = { new = function(a, b) return { a, b } end }
local NumberRange, NumberSequence, ColorSequence = { new = function(...) return { ... } end }, { new = function(...) return { ... } end }, { new = function(...) return { ... } end }
local Font = { new = function(f, w, s) return { f, w, s } end }
local Enum = setmetatable({}, { __index = function(t, k) local e = setmetatable({}, { __index = function(q, n) local v = { Name = n, Value = 200, E = k } q[n] = v return v end }) t[k] = e return e end })
local Content = { fromObject = function(o) return { Object = o, SourceType = Enum.ContentSourceType.Object } end }
-- instances. what each class may have
local BASE = { "Name", "Parent" }
local PART = { "Shape", "DoubleSided", "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow", "Material", "Color", "Transparency", "Size", "CFrame" }
local GUI = { "Rotation", "Active", "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "Visible", "ZIndex" }
local CLASS = { SurfaceAppearance = { "Color" }, SoundGroup = { "Volume" }, CompressorSoundEffect = { "Threshold", "Ratio", "Attack", "Release", "GainMakeup", "Priority" }, EqualizerSoundEffect = { "LowGain", "MidGain", "HighGain", "Priority" }, ReverbSoundEffect = { "DecayTime", "Density", "Diffusion", "DryLevel", "WetLevel", "Priority" }, Attachment = { "WorldPosition" },  ViewportFrame = { "Ambient", "LightColor", "CurrentCamera" },  UICorner = { "CornerRadius" }, UIStroke = { "Enabled", "ApplyStrokeMode", "Color", "Thickness" }, UIScale = { "Scale" }, ParticleEmitter = { "Texture", "Rate", "Lifetime", "Speed", "EmissionDirection", "SpreadAngle", "Size", "Transparency", "LightInfluence", "LightEmission", "Color" }, Sound = { "SoundGroup", "PlaybackRegionsEnabled", "LoopRegion", "PlaybackRegion", "TimePosition", "RollOffMinDistance", "RollOffMaxDistance", "SoundId", "Looped", "Volume", "PlaybackSpeed" }, ImageLabel = { "ImageContent" }, CanvasGroup = {}, TextButton = { "RichText", "FontFace", "TextSize", "TextColor3", "Text", "AutoButtonColor", "Selectable", "Active", "TextWrapped", "TextTransparency", "Activated" }, Part = PART, WedgePart = PART, MeshPart = { "TextureContent", "MeshContent" }, Folder = {}, PointLight = { "Range", "Brightness", "Color", "Shadows" }, BloomEffect = { "Enabled", "Intensity", "Size", "Threshold" }, ColorCorrectionEffect = { "Brightness", "TintColor", "Saturation", "Contrast" }, ColorGradingEffect = { "TonemapperPreset" }, ScreenGui = { "ZIndexBehavior", "IgnoreGuiInset", "ResetOnSpawn", "DisplayOrder" }, Frame = GUI, TextLabel = { "FontFace", "TextSize", "TextColor3", "TextXAlignment", "Text", "TextStrokeColor3", "TextStrokeTransparency", "TextWrapped", "TextYAlignment", "RichText" }, Camera = { "CameraType", "CFrame", "FieldOfView", "ViewportSize" }, Lighting = { "Ambient", "OutdoorAmbient", "Brightness", "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "FogEnd", "ClockTime", "GeographicLatitude" } }
for _, k in PART do table.insert(CLASS.MeshPart, k) end for _, k in GUI do for _, c in { "TextLabel", "ImageLabel", "CanvasGroup", "TextButton", "ViewportFrame" } do table.insert(CLASS[c], k) end end CLASS.TextLabel[#CLASS.TextLabel + 1] = "TextTransparency"
local M = {}
local function make(cls)
	assert(CLASS[cls], "no class " .. tostring(cls)) local ok = {} for _, k in CLASS[cls] do ok[k] = true end for _, k in BASE do ok[k] = true end
	local d = { ClassName = cls, Transparency = 0, Visible = true, Size = Vector3.new(4, 1, 2), CFrame = CFrame.new(0, 0, 0), Color = Color3.new(0.64, 0.64, 0.65), kids = {}, attr = {}, Text = '', Activated = { Connect = function(_, f) end } }
	if cls == 'TextButton' then d.Activated = { Connect = function(_, f) d.press = f end } end
	local o o = setmetatable({}, { __index = function(_, k) if M[k] then return M[k] end if k == "InputBegan" or k == "InputEnded" or k == "Ended" then return { Connect = function() end, Once = function() end } end if ok[k] or k == "press" or k == "attr" or k == "ClassName" or k == "kids" or k == "item" then return d[k] end error(cls .. " has no " .. tostring(k)) end,
		__newindex = function(_, k, v) assert(ok[k], cls .. " has no " .. tostring(k)) assert(v ~= nil or k == "Parent", "nil for " .. k) if k == "CFrame" then assert(getmetatable(v) == CF, "not a CFrame") end if k == "Size" and type(v) == "vector" then assert(v.x == v.x and v.x >= 0 and v.y >= 0 and v.z >= 0, "bad size") assert(math.max(v.x, v.y, v.z) <= 2048, cls .. " too large " .. tostring(v)) end if k == "Parent" and v then table.insert(v.kids, o) end d[k] = v end })
	INST[o] = d table.insert(INST, o) return o
end
function M:Destroy() INST[self].Parent = nil INST[self].gone = true end function M:SetAttribute(k, v) self.attr[k] = v end function M:GetAttribute(k) return self.attr[k] end function M:FindFirstChild(n) for _, q in self.kids do if INST[q].Name == n then return q end end return nil end function M:GetPropertyChangedSignal() return { Connect = function() end } end function M:GetChildren() return self.kids end function M:IsA(c) return self.ClassName == c end
function M:FindFirstChildOfClass(c) for _, k in INST[self].kids or {} do if k.ClassName == c then return k end end return nil end
function M:Clone() assert(not INST[self].gone, 'copying a destroyed part') local o = make(self.ClassName) for k, v in INST[self] do if k ~= "Parent" and k ~= "kids" then INST[o][k] = v end end for _, k in (INST[self].kids or {}) do k:Clone().Parent = o end if LOSE then INST[o].MeshContent = { SourceType = Enum.ContentSourceType.None } INST[o].item = nil end return o end
function M:Play() INST[self].playing = true end function M:Stop() INST[self].playing = false end
local shot = { X = 1200, Y = 675 }
local task_ = 0
function M:WorldToViewportPoint(p) local c = INST[self].CFrame local v = p - c.Position local x, y, z = vector.dot(v, c.x), vector.dot(v, c.y), -vector.dot(v, c.z) local f = shot.Y / 2 / math.tan(math.rad(INST[self].FieldOfView) / 2) return { X = shot.X / 2 + x / z * f, Y = shot.Y / 2 - y / z * f, Z = z }, z > 0 end
local Instance = { new = make }
-- meshes and pictures
-- like a Play Solo client: only so many editable things alive at once
local INFRAME = false
local function mayWait(n) if INFRAME then error('would wait inside a frame: ' .. n, 0) end end
local STEP, LASTTEX
local ALIVE, PIX, MOSTM, MOSTP = 0, 0, MAXM or 8, MAXP or 76 * 1048576
local EM = {} EM.__index = EM
function EM:Destroy() assert(not self.dead) self.dead = true ALIVE -= 1 end local count = { calls = 0, set = 0 }
function EM:AddVertex(p) assert(not self.dead) assert(type(p) == "vector") count.calls += 1 table.insert(self.v, p) assert(#self.v <= 60000, "too many vertices") return #self.v end
function EM:AddUV(p) count.calls += 1 assert(p.X >= -0.01 and p.X <= 1.01 and p.Y >= -0.01 and p.Y <= 1.01, "uv out of range") table.insert(self.u, p) return #self.u end
function EM:AddColor(c, a) assert(a == 1) count.calls += 1 table.insert(self.c, c) return #self.c end
function EM:SetColor(i, c) assert(not self.dead, 'painted a dead mesh') assert(self.c[i] and c) count.set += 1 self.c[i] = c end
function EM:AddTriangle(a, b, c) count.calls += 1 assert(self.v[a] and self.v[b] and self.v[c], "no such vertex") assert(a ~= b and b ~= c and a ~= c, "flat triangle") table.insert(self.t, { a, b, c }) assert(#self.t <= 20000, "too many triangles") return #self.t end
function EM:AddNormal(p) count.calls += 1 assert(math.abs(vector.magnitude(p) - 1) < 0.01, "normal") self.n = self.n or {} table.insert(self.n, p) return #self.n end
function EM:SetFaceNormals(f, q) assert(#q == 3 and self.n[q[1]] and self.n[q[2]] and self.n[q[3]]) self.t[f].nor = q end
function EM:SetFaceUVs(f, q) assert(#q == 3 and self.u[q[1]] and self.u[q[2]] and self.u[q[3]]) self.t[f].uv = q end
function EM:SetFaceColors(f, q) assert(#q == 3 and self.c[q[1]]) self.t[f].col = q[1] end
local Asset = {}
function Asset:CreateEditableMesh() mayWait('CreateEditableMesh') if ALIVE >= MOSTM then return nil end ALIVE += 1 PEAK = math.max(PEAK or 0, ALIVE) local m = setmetatable({ v = {}, u = {}, c = {}, t = {} }, EM) table.insert(MESHES, m) m.id = #MESHES return m end
function Asset:CreateDataModelContentAsync(c) mayWait('CreateDataModelContentAsync') assert(not c.Object.dead) return Enum.CreateContentResult.Success, { SourceType = Enum.ContentSourceType.Opaque, was = c.Object } end
function Asset:CreateMeshPartAsync(c, o) mayWait('CreateMeshPartAsync') if c.Object then assert(not c.Object.dead) end local m = c.Object or c.was local lo, hi = m.v[1], m.v[1] for _, v in m.v do lo = vector.min(lo, v) hi = vector.max(hi, v) end local p = make("MeshPart") p.Size = hi - lo m.size = hi - lo m.mid = (lo + hi) * 0.5 assert(vector.magnitude(m.mid) < 0.03 * math.max(1, vector.magnitude(m.size) * 0.01), "mesh not centred " .. tostring(m.mid)) INST[p].item = m INST[p].MeshContent = c return p end
local IMG = 0
function Asset:CreateSurfaceAppearanceAsync(o) mayWait("CreateSurfaceAppearanceAsync") assert(o.ColorMap.Object and not o.ColorMap.Object.dead) local p = make("SurfaceAppearance") p.Color = Color3.new(1, 1, 1) INST[p].map = o.ColorMap.Object return p end
function Asset:CreateEditableImage(o) mayWait('CreateEditableImage') local by = o.Size.X * o.Size.Y * 4 if PIX + by > MOSTP then return nil end PIX += by return { id = LASTTEX, size = o.Size, Destroy = function(s) s.dead = true PIX -= by IMG += 1 end, WritePixelsBuffer = function(s, p, z, b) assert(buffer.len(b) == z.X * z.Y * 4) end } end
local Enc = {}
function Enc:Base64Decode(b) local n = buffer.tostring(b) local R = RAW[n] assert(R, "no pack " .. n) local o = buffer.create(R.len) R.name = n PACKS = PACKS or {} if not R.id then table.insert(PACKS, R) R.id = #PACKS end for i, off in R.off do buffer.writeu32(o, off, R.id * 65536 + i) end return o end
local B64 = {} for i = 1, 64 do B64[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end
function Enc:DecompressBuffer(b, a) local w = buffer.readu32(b, 0) local q = PACKS[w // 65536][w % 65536] if q[2] then LASTTEX = q[2] return buffer.create(q[1]) end local r = q[3] local n = #r // 4 * 3 local out = buffer.create(n) local j = 0 for i = 1, #r, 4 do local x, y, z, w = string.byte(r, i, i + 3) local v = B64[x] * 262144 + B64[y] * 4096 + (B64[z] or 0) * 64 + (B64[w] or 0) buffer.writeu8(out, j, v // 65536) buffer.writeu8(out, j + 1, v // 256 % 256) buffer.writeu8(out, j + 2, v % 256) j += 3 end local cut = buffer.create(q[1]) buffer.copy(cut, 0, out, 0, q[1]) return cut end
local keys, pads = {}, {}
local UIS = { InputBegan = { Connect = function() end } }
function UIS:IsKeyDown(k) return keys[k.Name] or false end function UIS:IsMouseButtonPressed() return keys.Mouse or false end function UIS:GetConnectedGamepads() return pads end function UIS:GetGamepadState() return {} end UIS.InputChanged = UIS.InputBegan UIS.InputEnded = UIS.InputBegan UIS.TouchEnabled = TOUCHY UIS.KeyboardEnabled = not TOUCHY UIS.GamepadEnabled = false
local Run = {} function Run:BindToRenderStep(n, p, f) STEP = f end
local Light = make("Lighting") local Work = make("Folder") INST[Work].cam = make("Camera") local cam = INST[Work].cam
cam.ViewportSize = shot cam.FieldOfView = 70
local BIG = 0
local workspace = { CurrentCamera = cam, kids = Work.kids, BulkMoveTo = function(_, p, c, m) assert(#p == #c) BIG = #p for i, q in p do q.CFrame = c[i] end end }
local ATT, ATTF = {}, {} function workspace:SetAttribute(k, v) if ATT[k] ~= v then ATT[k] = v if ATTF[k] then ATTF[k]() end end end function workspace:GetAttribute(k) return ATT[k] end function workspace:GetAttributeChangedSignal(k) return { Connect = function(_, f) ATTF[k] = f end } end
local pg = make("Folder")
local typeof = function(v) local t = typeof(v) return if t == "vector" then "Vector3" else t end
local realos = os
local os = { clock = function() return NOW end }

local SAY_PUMP = function() end
local WHO
local later = {}
local task = { wait = function() mayWait('task.wait') SAY_PUMP() return 0 end, delay = function(t, f) local w = WHO table.insert(later, { t, function() local v = WHO WHO = w f() WHO = v end }) end, spawn = function(f, ...) local w = INFRAME INFRAME = false f(...) INFRAME = w end }
local warn = function(...) print("WARN", ...) end
-- remotes: what is said on one side is heard on the other a moment later
local function copy(v) if type(v) == "table" then local o = {} for k, x in v do assert(type(k) == "number" or type(k) == "string") o[k] = copy(x) end return o end assert(type(v) ~= "function" and type(v) ~= "userdata", "cannot be sent") return v end
local function person(id, n) local p = { UserId = id, DisplayName = n, Name = n, box = id } function p:WaitForChild() return pg end return p end
local PL, PL2 = person(7, "David"), person(8, "Sam") WHO = PL local HERE = { PL } local JOIN, QUIT = {}, {} local STEPS = {}
local BYTES = { up = 0, down = 0 }
local function size(v) local t = type(v) if t == "table" then local n = 2 for k, x in v do n += 1 + size(x) end return n elseif t == "string" then return #v + 2 elseif t == "buffer" then return buffer.len(v) elseif t == "number" then return 9 elseif t == "vector" then return 13 else return 1 end end
local function remote() local r = { s = {}, c = {}, up = {}, down = {} }
	r.OnServerEvent = { Connect = function(_, f) table.insert(r.s, f) end } r.OnClientEvent = { Connect = function(_, f) r.c[WHO] = f end }
	function r:FireServer(...) local a = copy({ ... }) BYTES.up += size(a) table.insert(r.up, { n = select("#", ...), a = a, who = WHO }) end
	function r:FireClient(p, ...) local a = copy({ ... }) BYTES.down += size(a) table.insert(r.down, { n = select("#", ...), a = a, who = p }) end
	function r:FireAllClients(...) for _, p in HERE do r:FireClient(p, ...) end end
	function r.up_() local u = r.up r.up = {} for _, q in u do for _, f in r.s do f(q.who, unpack(q.a, 1, q.n)) end end end
	function r.down_(who) local keep = {} local d = r.down r.down = keep for _, q in d do if q.who == who then if r.c[who] then r.c[who](unpack(q.a, 1, q.n)) end elseif table.find(HERE, q.who) then table.insert(keep, q) end end end
	return r end
local SAY, MOVE = remote(), remote()
local BEAT = {} local STORE = {} local UNLOCK = LOCKED ~= true
local function side(server, me)
	local mods, node = {}, nil
	function node(path) return setmetatable({}, { __index = function(_, k) if k == "Parent" then return node("") elseif k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) if n == "Say" then return SAY elseif n == "Move" then return MOVE end return node(if path == "" or path == "Game" then n elseif path == "Arenas" then n else path .. "/" .. n) end elseif k == "path" then return path end return node(k) end }) end
	local function require(n) local p = n.path if mods[p] == nil then assert(MOD[p], "no module " .. tostring(p)) mods[p] = MOD[p](node(p)) end return mods[p] end
	local sig = function() return { Connect = function(_, f) end } end
	local P = { LocalPlayer = me, PlayerAdded = { Connect = function(_, f) table.insert(JOIN, f) end }, PlayerRemoving = { Connect = function(_, f) table.insert(QUIT, f) end }, CharacterAutoLoads = true } function P:GetPlayers() return table.clone(HERE) end
	local R = { Heartbeat = { Connect = function(_, f) table.insert(BEAT, f) end } } function R:IsStudio() return UNLOCK end function R:BindToRenderStep(n, p, f) STEPS[me] = f end
	local MK = { PromptGamePassPurchaseFinished = sig() } function MK:UserOwnsGamePassAsync() return false end
	local game = { CreatorType = 1, CreatorId = 99 }
	local SSV = make("SoundGroup")
	function game:BindToClose() end
	function game:GetService(n) return ({ SoundService = SSV, Players = P, RunService = R, UserInputService = UIS, Lighting = Light, StarterGui = { SetCoreGuiEnabled = function() end }, ReplicatedStorage = { WaitForChild = function() return node("") end }, ServerStorage = { WaitForChild = function() return node("Arenas") end }, AssetService = Asset, EncodingService = Enc, MarketplaceService = MK, DataStoreService = { GetDataStore = function() return { GetAsync = function(_, k) return STORE[k] end, SetAsync = function(_, k, v) STORE[k] = v end } end }, GuiService = {}, Stats = { RenderCPUFrameTime = 0.004, RenderGPUFrameTime = 0.006, SceneDrawcallCount = 300, SceneTriangleCount = 200000 } })[n] or error("service " .. n) end
	return node, require, game
end
local script, require, game
