--!native
--!optimize 2
-- Splintered Carbon, the Roblox prototype: one car, the Kiln, machine guns, explosions, three easy bots.
-- Everything runs on the player's own machine for now. The driving and the arena rules are the original's, number for number.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local SC = game:GetService("ReplicatedStorage"):WaitForChild("SplinteredCarbon")
local me = Players.LocalPlayer
local screen = me:WaitForChild("PlayerGui")

local vec, mag, dot = vector.create, vector.magnitude, vector.dot
local clamp, max, min, abs, exp, random, floor, pi, atan2, sin, cos, sqrt = math.clamp, math.max, math.min, math.abs, math.exp, math.random, math.floor, math.pi, math.atan2, math.sin, math.cos, math.sqrt
local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local function wrap(a: number): number
	while a > pi do
		a -= 2 * pi
	end
	while a < -pi do
		a += 2 * pi
	end
	return a
end
local function damp(a: number, b: number, k: number, dt: number): number
	return a + (b - a) * (1 - exp(-k * dt))
end

-- ------------------------------------------------------------------ the screen
local BONE, INK, RED, CYAN, ACID = Color3.fromRGB(241, 232, 218), Color3.fromRGB(13, 9, 15), Color3.fromRGB(255, 75, 43), Color3.fromRGB(65, 217, 255), Color3.fromRGB(232, 255, 74)
local FACE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
local gui = Instance.new("ScreenGui")
gui.Name = "SplinteredCarbon"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = screen
local function box(parent: any, x: UDim2, size: UDim2, anchor: Vector2, col: Color3, tr: number): any
	local f = Instance.new("Frame")
	f.Position, f.Size, f.AnchorPoint, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = x, size, anchor, col, tr, 0
	f.Parent = parent
	return f
end
local function text(parent: any, s: string, x: UDim2, size: UDim2, anchor: Vector2, px: number, col: Color3, align: Enum.TextXAlignment): any
	local t = Instance.new("TextLabel")
	t.Position, t.Size, t.AnchorPoint, t.BackgroundTransparency = x, size, anchor, 1
	t.FontFace, t.TextSize, t.TextColor3, t.TextXAlignment, t.Text = FACE, px, col, align, s
	t.TextStrokeColor3, t.TextStrokeTransparency = INK, 0.4
	t.Parent = parent
	return t
end
local LEFT, RIGHT, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local cover = box(gui, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, INK, 0)
cover.ZIndex = 50
local function onCover(t: any): any
	t.ZIndex = 51
	return t
end
onCover(text(cover, "SPLINTERED CARBON", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.9, 0.12), Vector2.new(0.5, 0.5), 72, BONE, MID))
local note = onCover(text(cover, "Starting", UDim2.fromScale(0.5, 0.54), UDim2.fromScale(0.86, 0.06), Vector2.new(0.5, 0.5), 24, Color3.fromRGB(183, 167, 172), MID))
note.TextWrapped = true
local track = onCover(box(cover, UDim2.fromScale(0.5, 0.6), UDim2.new(0.36, 0, 0, 8), Vector2.new(0.5, 0.5), Color3.fromRGB(42, 26, 44), 0))
local fill = onCover(box(track, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, RED, 0))
local function progress(k: number, s: string)
	fill.Size = UDim2.fromScale(clamp(k, 0, 1), 1)
	note.Text = s
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

local okay, failure = xpcall(function()
	-- ------------------------------------------------------------------ light: none of Roblox's, all of it is painted in
	Lighting.Ambient = Color3.new(1, 1, 1)
	Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
	Lighting.Brightness = 0
	Lighting.GlobalShadows = false
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.ExposureCompensation = 0
	Lighting.FogEnd = 1e6
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") or c:IsA("Clouds") then
			c:Destroy()
		end
	end
	pcall(function()
		-- the older tone curve leaves the painted colours nearly as they are
		local g: any = Instance.new("ColorGradingEffect")
		g.TonemapperPreset = (Enum :: any).TonemapperPreset.Retro
		g.Parent = Lighting
	end)
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.45, 26, 1.15
	bloom.Parent = Lighting
	local wash = Instance.new("ColorCorrectionEffect")
	wash.Parent = Lighting

	local Arena = require(SC:WaitForChild("Arena") :: any) :: any
	local Vehicle = require(SC:WaitForChild("Vehicle") :: any) :: any
	local Specs = require(SC:WaitForChild("CarSpecs") :: any) :: any
	local Pack = require(SC:WaitForChild("Pack") :: any) :: any
	local Look = require(SC:WaitForChild("Look") :: any) :: any
	local Loader = require(SC:WaitForChild("Loader") :: any) :: any
	local Fx = require(SC:WaitForChild("Fx") :: any) :: any
	local Sounds = require(SC:WaitForChild("Sounds") :: any) :: any
	local S = Loader.S
	local ground, ray = Arena.ground, Arena.ray

	local world = Instance.new("Folder")
	world.Name = "SplinteredCarbon"
	world.Parent = workspace
	local made, plans = Loader.load(progress)
	local skies, barrelModel = {}, nil
	for _, m in made do
		if m.group == "map" or m.group == "lamp" then
			m.part.CFrame = CFrame.new(m.c * S)
			if m.group == "lamp" then
				m.part.Material = Enum.Material.Neon
			end
			m.part.Parent = world
		elseif m.group == "slag" then
			m.part.CFrame = CFrame.new(m.c * S + Vector3.new(0, -6.62 * S, 0))
			m.part.Parent = world
		elseif m.group == "sky" then
			local far = 285
			m.part.Size *= far
			table.insert(skies, { part = m.part, at = m.c * S * far })
			m.part.Parent = world
		elseif m.group == "barrel" then
			barrelModel = m
		end
	end
	local barrelParts = {}
	for i, b in Arena.barrels do
		local q = Loader.copy(barrelModel)
		q.CFrame = CFrame.new(b.x * S, b.y * S, b.z * S) * CFrame.Angles(0, i, 0) * CFrame.new(barrelModel.c * S)
		q.Parent = world
		barrelParts[i] = q
	end
	local fx = Fx.new(world, made)

	-- ------------------------------------------------------------------ sound, once there is something to play
	local function sound(id: string, loop: boolean, vol: number): any
		if id == "" then
			return nil
		end
		local s = Instance.new("Sound")
		s.SoundId = if string.find(id, "rbxassetid") then id else "rbxassetid://" .. id
		s.Looped, s.Volume, s.Parent = loop, vol, world
		return s
	end
	local engines, ENG = {}, { 1000, 2400, 4300, 6600 }
	for i = 1, 4 do
		engines[i] = sound(Sounds["engine" .. i], true, 0)
		if engines[i] then
			engines[i]:Play()
		end
	end
	local ear = vec(0, 0, 0)
	local function play(name: string, p: vector?, vol: number, rate: number)
		if Sounds[name] == "" then
			return
		end
		local v = vol
		if p then
			local D = mag(p - ear)
			v /= 1 + D * 0.045 + D * D * 0.0006
		end
		if v < 0.012 then
			return
		end
		local s = sound(Sounds[name], false, v)
		s.PlaybackSpeed = rate * rand(0.94, 1.06)
		s.PlayOnRemove = false
		s.Ended:Once(function()
			s:Destroy()
		end)
		s:Play()
	end

	-- ------------------------------------------------------------------ a car you can see
	local shadowSize = fx.shadow.part.Size
	local function model(key: string): any
		local plan, info = plans[key], Pack.cars[key]
		local M: any = { body = {}, wheels = {}, back = {}, all = {}, info = info, spin = {}, turn = 0, far = false }
		-- close by: every detail. Far off, where a car covers a few dots: six pieces and simple wheels
		local pieces: { [string]: { any } } = { near = {}, far = {} }
		M.near, M.away = {}, {}
		local wheelParts = {}
		for _, it in plan do
			if it.dir then
				local q = Loader.piece(it)
				table.insert(pieces[it.name], q)
				table.insert(M.all, q.part)
				table.insert(if it.name == "near" then M.near else M.away, { q.part, CFrame.new(q.c * S) })
				q.part.Parent = world
				continue
			end
			local m = Loader.build(it)
			if it.name == "ink" then
				m.part.Color = Color3.fromRGB(11, 7, 13)
				table.insert(M.near, { m.part, CFrame.new(m.c * S) })
			elseif it.name == "glow" then
				m.part.Material = Enum.Material.Neon
				if it.back == 1 then
					table.insert(M.back, { m.part, m.part.Color })
				end
				table.insert(M.body, { m.part, CFrame.new(m.c * S) })
			elseif string.sub(it.name, 1, 4) == "spin" then
				local at = info.spins[tonumber(string.sub(it.name, 5)) + 1]
				table.insert(M.spin, { m.part, CFrame.new(at[1] * S, at[2] * S, at[3] * S), CFrame.new(m.c * S) })
			else
				wheelParts[it.name] = m
				continue
			end
			table.insert(M.all, m.part)
			m.part.Parent = world
		end
		for i = 1, 4 do
			local W: { any } = { nil, info.wheels[i], nil, nil, nil }
			for k, n in { "", "far" } do
				local m = wheelParts[(if i < 3 then "wheelF" else "wheelR") .. n]
				local q = if i % 2 == 1 then m.part else Loader.copy(m)
				q.CFrame = CFrame.new(0, -4000, 0)
				q.Parent = world
				table.insert(M.all, q)
				W[if k == 1 then 1 else 4] = q
				W[if k == 1 then 3 else 5] = CFrame.Angles(0, info.turn[i], 0) * CFrame.new(m.c * S)
			end
			M.wheels[i] = W
		end
		local sh = Loader.copy(fx.shadow)
		sh.Color, sh.Transparency, sh.Parent = Color3.fromRGB(52, 30, 58), 0.3, world
		M.shadow = sh
		M.paint, M.paintFar = Look.painter(pieces.near), Look.painter(pieces.far)
		for _, L in { M.near, M.away } do
			for _, q in L do
				q[1].CFrame = CFrame.new(0, -4000, 0)
			end
		end
		function M.show(on: boolean)
			for _, q in M.all do
				q.Transparency = if on then 0 else 1
			end
			sh.Transparency = if on then 0.3 else 1
			if not on then
				sh.CFrame = CFrame.new(0, -4000, 0)
			end
		end
		return M
	end
	local dark = 0
	local cam: any = workspace.CurrentCamera
	local function pose(f: any, dt: number, parts: { any }, frames: { CFrame })
		local M, b, s = f.m, f.b, f.spec
		local cf = CFrame.fromMatrix(b.p * S, b.l, b.u, b.f)
		f.cf = cf
		-- which of the two is it? What is put away stays put away and costs nothing
		local D = mag(b.p - fx.eye) * (cam.FieldOfView / 70)
		local far = D > (if M.far then 40 else 46)
		if far ~= M.far then
			M.far = far
			local off = CFrame.new(0, -4000, 0)
			for _, q in if far then M.near else M.away do
				table.insert(parts, q[1])
				table.insert(frames, off)
			end
			for _, q in M.wheels do
				table.insert(parts, q[if far then 1 else 4])
				table.insert(frames, off)
			end
		end
		for _, L in { M.body, if far then M.away else M.near } do
			for _, q in L do
				table.insert(parts, q[1])
				table.insert(frames, cf * q[2])
			end
		end
		for i, q in M.wheels do
			local w, at = b.wheels[i], q[2]
			table.insert(parts, q[if far then 4 else 1])
			table.insert(frames, cf * CFrame.new(at[1] * S, ((if i > 2 then s.Rr else s.R) + w.u) * S, at[3] * S) * CFrame.Angles(0, if i < 3 then b.st else 0, 0) * CFrame.Angles(w.rot % (2 * pi), 0, 0) * q[if far then 5 else 3])
		end
		M.turn += (if f.gun then 34 else 0) * dt
		for _, q in M.spin do
			table.insert(parts, q[1])
			table.insert(frames, cf * q[2] * CFrame.Angles(0, 0, M.turn) * q[3])
		end
		-- its shadow, pushed away from the sun, and gone where the sun does not reach
		local c = b.p + b.u * (s.roof * 0.6)
		local far = c + Look.SUN * 60
		f.shT = (f.shT or 0) - dt
		if f.shT < 0 then
			f.shT = 0.06
			f.shade = ray(c.x, c.y + 0.4, c.z, far.x, far.y, far.z) < 1
		end
		local g = ground(b.p.x, b.p.z, b.p.y + 0.6)
		local up = b.p.y - g
		local L, W = s.zF - s.zR, s.W * 2
		local nx, ny, nz = Arena.normal(b.p.x, b.p.z, g + 0.1)
		local n = vec(nx, ny, nz)
		local fw = b.f - n * dot(b.f, n)
		if mag(fw) > 0.1 and up < 5 then
			fw = vector.normalize(fw)
			local push = 0.55 + up * 1.5
			local at = vec(b.p.x, g, b.p.z) + fw * ((s.zF + s.zR) / 2) - vec(Look.SUN.x, 0, Look.SUN.z) * push + n * 0.035
			M.shadow.Size = Vector3.new(shadowSize.X * W * (if f.shade then 1.0 else 1.28), 0.05, shadowSize.Z * L * (if f.shade then 0.98 else 1.08))
			table.insert(parts, M.shadow)
			table.insert(frames, CFrame.fromMatrix(at * S, vector.cross(n, fw), n, fw))
		else
			table.insert(parts, M.shadow)
			table.insert(frames, CFrame.new(0, -4000, 0))
		end
		(if far then M.paintFar else M.paint)(b.l, b.u, b.f, f.shade == true)
		local brake = b.brk > 0.12 and b:vf() > -0.5 or b.ctl.hand > 0.5
		if brake ~= f.wasBrake then
			f.wasBrake = brake
			for _, q in M.back do
				q[1].Color = if brake then q[2]:Lerp(Color3.fromRGB(255, 236, 120), 0.6) else q[2]
			end
		end
	end

	-- ------------------------------------------------------------------ who is in it
	local EASY = { miss = 0.085, dmg = 0.35, range = 38, cone = 0.13, burst = 0.7, rest = 1.7, pace = 0.72, shy = 0.8 }
	local list = {}
	local function driver(name: string, key: string, bot: boolean): any
		local s = Specs[key]
		local f: any = { name = name, spec = s, bot = bot, b = Vehicle.new(s, not bot), m = model(key), hp = s.hp, max = s.hp, dead = true, back = 0, wrecks = 0, heat = 0, jam = false, gt = 0, gi = 0, tb = 1, safe = 2, want = { gun = false, turbo = false }, dm = {}, sk = 0 }
		table.insert(list, f)
		return f
	end
	progress(0.86, "Rolling out the cars")
	local player = driver("You", "ironwake", false)
	for i, n in { "Mags", "Tin Preacher", "Skid Row" } do
		progress(0.86 + 0.045 * i, "Rolling out the cars")
		driver(n, "lastfare", true)
	end
	local function mid(f: any): vector
		return f.b.p + vec(0, f.spec.roof * 0.5, 0)
	end
	local camS = { yaw = 0, h = 0, fov = 64, snap = true }
	local msg, sub, msgT, hitT, deathAt = "", "", 0, 0, nil :: vector?
	local function say(a: string, b: string, t: number)
		msg, sub, msgT = a, b, t
	end
	local function spawn(f: any)
		local best, bs = nil :: any, -1e9
		for _, s in Arena.spawns do
			local m = 90
			for _, g in list do
				if g ~= f and not g.dead then
					m = min(m, sqrt((g.b.p.x - s.x) ^ 2 + (g.b.p.z - s.z) ^ 2))
				end
			end
			m += rand(0, 26)
			if m > bs then
				bs, best = m, s
			end
		end
		f.b:place(best.x, best.z, best.yaw)
		f.hp, f.dead, f.heat, f.jam, f.tb, f.safe, f.ai = f.max, false, 0, false, 1, 2, nil
		table.clear(f.dm)
		f.m.show(true)
		if f == player then
			camS.snap, deathAt = true, nil
			msgT = min(msgT, 1)
		end
	end

	-- ------------------------------------------------------------------ damage
	local deal
	local function boom(p: vector, s: number, big: boolean)
		fx:explode(p, s)
		play("boom", p, if big then 1.5 else 1.15, 1 / sqrt(s * 0.8))
	end
	local function wreck(t: any, by: any?, fin: any?)
		t.dead, t.hp, t.back = true, 0, 4
		local p = t.b.p
		boom(p + vec(0, 0.5, 0), 1.75, true)
		for _ = 1, 10 do
			fx:shard(p + vec(rand(-1, 1), 0.6, rand(-2, 2)), vec(rand(-8, 8), rand(6, 15), rand(-8, 8)), { s = rand(0.2, 0.42), col = if random() < 0.5 then { 0.45, 0.08, 0.04 } else { 0.05, 0.05, 0.06 } })
		end
		task.delay(0.22, function()
			boom(p + vec(rand(-1.5, 1.5), 1, rand(-1.5, 1.5)), 1, false)
		end)
		t.m.show(false)
		if by and by ~= t then
			by.wrecks += 1
		end
		if t == player then
			deathAt = p
			say(if by and by ~= t then by.name .. (if fin then " knocked you out" else " got you") else "You wrecked yourself", if fin then fin.name .. " finished the job" else "Back in 4 seconds", 3.6)
		elseif by == player then
			say("You knocked out " .. t.name, if fin then fin.name .. " finished the job" else "", if fin then 2.4 else 1.5)
		elseif fin == player and by then
			say(by.name .. " knocked out " .. t.name, "You finished the job", 2.2)
		end
	end
	-- the wreck belongs to whoever did the most damage
	function deal(att: any?, t: any, dmg: number, dir: vector?, push: number)
		if t.dead or t.safe > 0 then
			return
		end
		if att and att.bot and not t.bot then
			dmg *= EASY.dmg
		end
		if att and att ~= t then
			t.dm[att] = (t.dm[att] or 0) + min(dmg, t.hp)
		end
		t.hp -= dmg
		if dir and push > 0 then
			t.b.v += dir * (push / t.spec.mass)
			if push > 5000 then
				t.b.w += vec(rand(-1, 1), 0, rand(-1, 1)) * (push / t.spec.mass * 0.16)
			end
		end
		if att == player and t ~= player then
			hitT = 0.12
		end
		if t == player then
			dark = min(1, dark + dmg * 0.03)
		end
		if t.hp <= 0 then
			local top, m = nil :: any, 0
			for f, d in t.dm do
				if d > m or d == m and f == att then
					top, m = f, d
				end
			end
			top = top or att
			wreck(t, top, if top ~= att and top ~= t and att then att else nil)
		end
	end
	local function blast(att: any?, p: vector, r: number, dmg: number)
		for _, t in list do
			if t.dead or t == att then
				continue
			end
			local d = mid(t) - p
			local D = max(0, mag(d) - t.spec.W)
			if D > r then
				continue
			end
			local e = 1 - D / r
			local n = if mag(d) > 0.01 then vector.normalize(d) else vec(0, 1, 0)
			deal(att, t, dmg * (0.35 + 0.65 * e), vec(n.x, abs(n.y) * 0.4 + 0.55, n.z), t.spec.mass * (3 + 6 * e))
		end
	end
	local function barrel(w: any, att: any?)
		w.gone = 24
		w.hp = 5
		barrelParts[w.i].Transparency = 1
		local p = vec(w.x, w.y + 0.7, w.z)
		boom(p, 1.35, false)
		blast(att, p, 8, 34)
		for _, o in Arena.barrels do
			if o.gone <= 0 and sqrt((o.x - w.x) ^ 2 + (o.z - w.z) ^ 2) < 7.2 and abs(o.y - w.y) < 4 then
				task.delay(0.12 + random() * 0.15, function()
					if o.gone <= 0 then
						barrel(o, att)
					end
				end)
			end
		end
	end

	-- ------------------------------------------------------------------ guns
	-- the nearest foe close to the line of fire gets a little help from the gunner
	local function aim(f: any, cone: number, range: number): any?
		local best, bs = nil, 1e9
		local m, d = mid(f), f.b.f
		for _, t in list do
			if t == f or t.dead then
				continue
			end
			local p = mid(t)
			local v = p - m
			local D = mag(v)
			if D > range or D < 0.1 then
				continue
			end
			local an = math.acos(clamp(dot(v, d) / D, -1, 1))
			if an > cone + 1.2 / D then
				continue
			end
			local s = an * 40 + D * 0.12
			if s < bs and ray(m.x, m.y + 0.4, m.z, p.x, p.y + 0.3, p.z) >= 1 then
				bs, best = s, t
			end
		end
		return best
	end
	-- a line against one car's box: how far along, or 2
	local function through(t: any, A: vector, B: vector): number
		local s, b = t.spec, t.b
		local a = b:into(A - b.p)
		local d = b:into(B - b.p) - a
		local lo, hi = 0, 1
		local function slab(p: number, v: number, m: number, M: number): boolean
			if abs(v) < 1e-6 then
				return p >= m and p <= M
			end
			local u, w = (m - p) / v, (M - p) / v
			if u > w then
				u, w = w, u
			end
			lo, hi = max(lo, u), min(hi, w)
			return true
		end
		if slab(a.x, d.x, -s.W - 0.1, s.W + 0.1) and slab(a.y, d.y, 0.05, s.roof + 0.1) and slab(a.z, d.z, s.zR - 0.1, s.zF + 0.1) and lo <= hi then
			return lo
		end
		return 2
	end
	local function shoot(f: any)
		f.gi = f.gi % #f.spec.guns + 1
		local g = f.spec.guns[f.gi].at
		local A = f.b.p + f.b:out(vec(g[1], g[2], g[3]))
		local dir, t = f.b.f, aim(f, 0.15, 85)
		if t then
			local d = mid(t) - A
			dir = vector.normalize(d + t.b.v * clamp(mag(d) / 400, 0, 0.2))
		end
		local s = if f.bot then EASY.miss else 0.013
		dir = vector.normalize(dir + vec(rand(-s, s), rand(-s, s) * 0.6, rand(-s, s)))
		local B = A + dir * 95
		local u, hit, br = ray(A.x, A.y, A.z, B.x, B.y, B.z), nil :: any, nil :: any
		for _, e in list do
			if e ~= f and not e.dead then
				local k = through(e, A, B)
				if k < u then
					u, hit = k, e
				end
			end
		end
		for _, w in Arena.barrels do
			if w.gone <= 0 then
				local px, pz = w.x - A.x, w.z - A.z
				local L = px * dir.x + pz * dir.z
				if L > 0 and L < 95 and sqrt((px - dir.x * L) ^ 2 + (pz - dir.z * L) ^ 2) < w.r and abs(A.y + dir.y * L - w.y - 0.6) < 0.8 and L / 95 < u then
					u, br, hit = L / 95, w, nil
				end
			end
		end
		local P = A + dir * (95 * min(1, u))
		fx:muzzle(A, dir)
		f.tn = (f.tn or 0) + 1
		if f.tn % 2 == 1 then
			fx:tracer(A, P)
		end
		play("gun", A, if f == player then 0.42 else 0.5, 1.05)
		if u <= 1 then
			fx:hit(P, vec(-dir.x, 0.3, -dir.z), hit ~= nil or br ~= nil)
		end
		if hit then
			deal(f, hit, 0.95, dir, 120)
		end
		if br then
			br.hp -= 1
			if br.hp <= 0 then
				barrel(br, f)
			end
		end
	end

	-- ------------------------------------------------------------------ repairs: red crosses lying about
	local crosses = {}
	for _, i in { 2, 5, 7, 11, 14, 24 } do
		local q = Arena.spots[i]
		if q then
			local parts = {}
			for k, size in { Vector3.new(0.9, 0.9, 0.34), Vector3.new(0.62, 0.2, 0.42), Vector3.new(0.2, 0.62, 0.42) } do
				local a: any = Instance.new("Part")
				Loader.flat(a)
				a.Size = size * 1.25 * S
				a.Color = if k == 1 then BONE else Color3.fromRGB(255, 95, 109)
				if k > 1 then
					a.Material = Enum.Material.Neon
				end
				a.Parent = world
				parts[k] = a
			end
			table.insert(crosses, { p = vec(q[1], q[3], q[2]), parts = parts, back = 0, i = i })
		end
	end

	-- ------------------------------------------------------------------ bots: find someone, drive at them, break off, repair when they must
	local function think(f: any, dt: number)
		local B, w = f.b, f.want
		local k, p = B.ctl, B.p
		local A = f.ai
		if not A then
			A = { t = 0, re = 0, i = 1, stuck = 0, rev = 0, nerve = rand(0.3, 1), off = 0, rest = 0, burst = 0, jam = 0, close = 0, away = 0 }
			f.ai = A
		end
		A.t -= dt
		A.re -= dt
		if not A.foe or A.foe.dead or A.re <= 0 then
			A.re = rand(2, 4)
			A.foe = nil
			local s = 1e9
			for _, t in list do
				if t ~= f and not t.dead then
					local D = mag(t.b.p - p) * (0.7 + 0.6 * (t.hp / t.max)) * (if t.bot then 1 else EASY.shy) * rand(0.8, 1.25)
					if D < s then
						s, A.foe = D, t
					end
				end
			end
		end
		if A.t <= 0 then
			A.t = rand(1.1, 1.9)
			local gx, gz = nil :: number?, 0
			if f.hp < f.max * 0.38 then
				local s = 1e9
				for _, c in crosses do
					if c.back <= 0 and c.p.y < 1.6 then
						local D = mag(c.p - p)
						if D < s then
							s, gx, gz = D, c.p.x, c.p.z
						end
					end
				end
			end
			if not gx and A.foe then
				local t = A.foe.b
				gx, gz = t.p.x + t.v.x * 0.5, t.p.z + t.v.z * 0.5
			end
			if gx then
				A.p = Arena.route(p.x, p.z, gx, gz)
				table.insert(A.p, { gx, gz })
				A.i = 2
			end
		end
		local P = A.p or { { 0, 40 } }
		while A.i < #P and sqrt((P[A.i][1] - p.x) ^ 2 + (P[A.i][2] - p.z) ^ 2) < 6.5 do
			A.i += 1
		end
		local g = P[min(A.i, #P)]
		local gx, gz = g[1], g[2]
		local foe = A.foe
		local D = if foe then mag(foe.b.p - p) else 1e9
		-- the original's bots have mines and missiles to break up a scrum. These drive off and come round again
		A.away -= dt
		A.close = if D < 10 then A.close + dt else max(0, A.close - dt)
		if A.close > 2.2 and A.away <= 0 then
			A.close, A.away, A.off = 0, rand(3, 5), 0
			local best, bs = nil :: any, 1e9
			for _, q in Arena.spawns do
				local d = sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2)
				local s = abs(d - 45) + rand(0, 40)
				if s < bs then
					bs, best = s, q
				end
			end
			A.p, A.i, A.t = Arena.route(p.x, p.z, best.x, best.z), 2, A.away
			gx, gz = A.p[min(2, #A.p)][1], A.p[min(2, #A.p)][2]
		end
		local see = foe and D < 75 and abs(foe.b.p.y - p.y) < 9 and Arena.clear(p, foe.b.p, 1.1)
		if see and A.away <= 0 and f.hp >= f.max * 0.38 then
			local t = foe.b
			gx, gz = t.p.x + t.v.x * clamp(D / 60, 0, 0.8), t.p.z + t.v.z * clamp(D / 60, 0, 0.8)
			if D < 9 and A.nerve < 0.7 and A.off <= 0 then
				A.off = 1.3
			end
		end
		local yaw = B:yaw()
		if A.off > 0 then
			A.off -= dt
			local a = yaw + 0.7 * (if A.nerve > 0.5 then 1 else -1)
			gx, gz = p.x + sin(a) * 20, p.z + cos(a) * 20
		end
		local er, v = wrap(atan2(gx - p.x, gz - p.z) - yaw), B:vf()
		local st, th, br, hb = clamp(er * 2.1, -1, 1), 1, 0, 0
		local ab = abs(er)
		if ab > 0.7 and v > 13 then
			th, br = 0.2, 0.5
		end
		if ab > 1.3 and v > 7 and v < 24 then
			hb = 1
		end
		if ab > 2.2 and v < 5 and A.rev <= 0 and random() < dt * 2 then
			A.rev = 0.8
		end
		-- feel for walls ahead
		if v > 6 and hb == 0 then
			local y, L, up = p.y + 0.9, 5 + v * 0.45, B.f.y
			local function feel(an: number, l: number): number
				return ray(p.x, y, p.z, p.x + sin(yaw + an) * l, y + up * l + 0.3, p.z + cos(yaw + an) * l)
			end
			local m = feel(0, L)
			if m < 1 and not (see and D < L * m + 3) then
				st = if feel(0.45, L) > feel(-0.45, L) then max(st, 0.8) else min(st, -0.8)
				if m < 0.45 and v > 12 then
					br, th = 0.8, 0
				end
			end
		end
		-- keep out of the resin
		local rr = sqrt(p.x * p.x + p.z * p.z)
		if rr < 15 and p.y < -1.5 then
			st, th, br = clamp(wrap(atan2(p.x, p.z) - yaw) * 2, -1, 1), 1, 0
		end
		if abs(v) < 1.6 and th > 0.3 then
			A.stuck += dt
		else
			A.stuck = max(0, A.stuck - dt * 2)
		end
		if A.stuck > 1 then
			A.stuck, A.rev, A.t = 0, rand(0.8, 1.4) + min(1.4, A.jam * 0.45), 0
			A.jam += 1
			if A.jam > 5 then
				local hp = f.hp
				spawn(f)
				f.hp = hp
				return
			end
		end
		A.jam = if v > 9 then 0 else max(0, A.jam - dt * 0.12)
		if A.rev > 0 then
			A.rev -= dt
			k.throttle, k.brake, k.hand, k.steer = 0, 1, 0, clamp(-st, -1, 1)
		else
			k.throttle, k.brake, k.hand = th * (if v > 9 then EASY.pace else 1), br, hb
			k.steer += clamp(st - k.steer, -7 * dt, 7 * dt)
		end
		local an = if see then abs(wrap(atan2(foe.b.p.x - p.x, foe.b.p.z - p.z) - yaw)) else 9
		w.gun = see and foe.safe <= 0 and an < EASY.cone and D < EASY.range and f.heat < 0.9 and A.rest <= 0 or false
		A.burst = if w.gun then A.burst + dt else 0
		A.rest -= dt
		if f.heat > 0.82 or A.burst > EASY.burst then
			A.rest, A.burst = EASY.rest * rand(0.7, 1.3), 0
		end
	end

	-- ------------------------------------------------------------------ one step for one car
	local function live(f: any, dt: number)
		if f.dead then
			f.back -= dt
			if f.back <= 0 then
				spawn(f)
			end
			return
		end
		local b, w, k = f.b, f.want, f.b.ctl
		if f.bot then
			think(f, dt)
			if f.dead then
				return
			end
		end
		local boost = w.turbo and f.tb > 0 and k.throttle > 0.2
		f.tb = clamp(f.tb + (if boost then -dt * 0.30 else dt * 0.055), 0, 1)
		b.turbo = boost
		b:run(dt)
		for _, e in b.events do
			if e.type == "barrel" then
				barrel(e.o.barrel, f)
				deal(nil, f, 8, nil, 0)
			elseif e.dv > 5 and e.type ~= "car" then
				fx:jolt(e.p, min(0.45, e.dv * 0.018))
				play("crash", e.p, min(1, e.dv / 18), if e.type == "ground" then 0.7 else 1)
				if e.type == "ground" then
					for _ = 1, 5 do
						fx:dust(e.p + vec(0, 0.1, 0), b.v, 2)
					end
				else
					for _ = 1, min(18, e.dv) do
						fx:spark(e.p, vec(rand(-7, 7) + b.v.x * 0.4, rand(1, 7), rand(-7, 7) + b.v.z * 0.4), { life = 0.5 })
					end
				end
			end
		end
		table.clear(b.events)
		if f.dead then
			return
		end
		f.safe -= dt
		-- the resin
		if sqrt(b.p.x ^ 2 + b.p.z ^ 2) < Arena.SLAG + 1 and b.p.y < -5.4 then
			f.burn = (f.burn or 0) - dt
			if f.burn <= 0 then
				f.burn = 0.25
				deal(nil, f, 4, nil, 0)
				if f.dead then
					return
				end
			end
		end
		-- guns
		local gun = w.gun and not f.jam
		f.gun = gun
		f.heat = clamp(f.heat + (if gun then dt * 0.19 else -dt * 0.42), 0, 1)
		if f.heat >= 1 then
			f.jam = true
		elseif f.heat < 0.25 then
			f.jam = false
		end
		if gun then
			f.gt -= dt
			while f.gt <= 0 do
				f.gt += 0.055
				shoot(f)
			end
		else
			f.gt = 0
		end
		for _, c in crosses do
			if c.back <= 0 and f.hp < f.max and abs(c.p.y - b.p.y) < 2 and mag(c.p - b.p) < 2.9 then
				c.back = 10
				f.hp = min(f.max, f.hp + f.max * 0.4)
				fx:ringOut(c.p, 3.4, 0.35, Color3.fromRGB(255, 95, 109))
				if f == player then
					say("Repaired", "", 1)
				end
			end
		end
		-- fire from the pipes, dust off the tyres, smoke from the wounds
		if b.turbo then
			for _, q in f.spec.exhaust do
				fx:thrust(b.p + b:out(vec(q[1], q[2], q[3])), b:out(vec(q[4], q[5], q[6])), b.v, dt)
			end
		end
		local sp, side = mag(b.v), abs(dot(b.l, b.v))
		if b:grounded() and (side > 3.4 or k.hand > 0.5 and sp > 5) then
			f.sk += sp * dt
			if f.sk > 0.7 then
				f.sk = 0
				for i = 3, 4 do
					local q = b.wheels[i]
					fx:dust(b.p + b:out(vec(q.lx, 0.15, q.lz + b.zc)), b.v, 1.3)
				end
			end
		end
		local hurt = 1 - f.hp / f.max
		if hurt > 0.45 and random() < dt * 14 * hurt then
			fx:wound(b.p + b:out(vec(rand(-0.4, 0.4), f.spec.roof * 0.7, f.spec.zF * 0.55)), b.v, hurt)
		end
	end
	local function clash(x: any, y: any, dv: number, va: vector, vb: vector)
		local p = (x.b.p + y.b.p) * 0.5 + vec(0, 0.7, 0)
		fx:hit(p, vec(rand(-1, 1), 1, rand(-1, 1)), true)
		for _ = 1, min(16, dv) do
			fx:spark(p, vec(rand(-9, 9), rand(1, 8), rand(-9, 9)), { life = 0.5 })
		end
		fx:jolt(p, min(0.5, dv * 0.02))
		play("crash", p, min(1.3, dv / 14), 1)
		local d = y.b.p - x.b.p
		d = vector.normalize(vec(d.x, 0, d.z) + vec(1e-4, 0, 0))
		local a, b = dot(va, d), -dot(vb, d)
		if a > 9 and a > b then
			deal(x, y, (a - 7) * 0.55 * clamp(sqrt(x.spec.mass / y.spec.mass), 0.6, 1.7), nil, 0)
		end
		if b > 9 and b > a then
			deal(y, x, (b - 7) * 0.55 * clamp(sqrt(y.spec.mass / x.spec.mass), 0.6, 1.7), nil, 0)
		end
	end

	-- ------------------------------------------------------------------ hands
	local view, lookBack = 0, 0
	local usingPad = false
	Input.InputBegan:Connect(function(i: InputObject)
		if i.KeyCode == Enum.KeyCode.C or i.KeyCode == Enum.KeyCode.ButtonSelect then
			view = (view + 1) % 2
		elseif i.KeyCode == Enum.KeyCode.R and not player.dead then
			player.b:place(player.b.p.x, player.b.p.z, player.b:yaw(), player.b.p.y + 0.5)
		end
	end)
	local function hands(dt: number)
		local c, w = player.b.ctl, player.want
		local function key(...: Enum.KeyCode): boolean
			for _, k in { ... } do
				if Input:IsKeyDown(k) then
					return true
				end
			end
			return false
		end
		local K = Enum.KeyCode
		local s = (if key(K.A, K.Left) then 1 else 0) - (if key(K.D, K.Right) then 1 else 0)
		local g, b = if key(K.W, K.Up) then 1 else 0, if key(K.S, K.Down) then 1 else 0
		local h = if key(K.Space) then 1 else 0
		local gun = key(K.J) or Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		local tu, analog, back = key(K.LeftShift, K.RightShift), false, key(K.V)
		local pads = Input:GetConnectedGamepads()
		usingPad = #pads > 0
		if usingPad then
			local rx = 0
			for _, i in Input:GetGamepadState(pads[1]) do
				local q = i.KeyCode
				local down = i.UserInputState == Enum.UserInputState.Begin
				if q == K.Thumbstick1 then
					local a = i.Position.X
					if abs(a) > 0.09 then
						s = -math.sign(a) * ((abs(a) - 0.09) / 0.91) ^ 1.4
						analog = true
					end
				elseif q == K.Thumbstick2 then
					rx = i.Position.X
				elseif q == K.ButtonR2 then
					g = max(g, i.Position.Z)
				elseif q == K.ButtonL2 then
					b = max(b, i.Position.Z)
				elseif q == K.ButtonR1 and down then
					h = 1
				elseif q == K.ButtonA and down then
					gun = true
				elseif q == K.ButtonX and down then
					tu = true
				elseif q == K.ButtonR3 and down then
					back = true
				end
			end
			lookBack = if back then pi elseif abs(rx) > 0.25 then -rx * 2.2 else 0
		else
			lookBack = if back then pi else 0
		end
		if tu then
			g = max(g, if b > 0 then 0 else 1)
		end
		if analog then
			c.steer = s
		else
			local r = (if s == 0 then 5.5 elseif math.sign(s) ~= math.sign(c.steer) and c.steer ~= 0 then 9 else 4.2) * dt
			c.steer += clamp(s - c.steer, -r, r)
		end
		c.throttle += clamp(g - c.throttle, -9 * dt, (if usingPad then 20 else 7) * dt)
		c.brake += clamp(b - c.brake, -14 * dt, (if usingPad then 24 else 13) * dt)
		c.hand, w.gun, w.turbo = h, gun, tu
	end

	-- ------------------------------------------------------------------ the camera, as in the original
	local shakeT, spin = 0, 0
	local function camera(dt: number)
		cam.CameraType = Enum.CameraType.Scriptable
		local b, s = player.b, player.spec
		local at: vector, to: vector
		if deathAt and player.dead then
			spin += dt * 0.4
			at = deathAt + vec(sin(spin) * 11, 5.5, cos(spin) * 11)
			local d = deathAt + vec(0, 2, 0)
			local u = ray(d.x, d.y, d.z, at.x, at.y, at.z)
			if u < 1 then
				at = d + (at - d) * (u * 0.9)
			end
			at = fx.eye + (at - fx.eye) * (1 - exp(-3 * dt))
			to = deathAt + vec(0, 1, 0)
		else
			local v, yaw = mag(b.v), b:yaw()
			local mv = if v > 5 and b:vf() > 2 then atan2(b.v.x, b.v.z) else yaw
			local want = yaw + clamp(wrap(mv - yaw), -0.5, 0.5) * 0.45
			local on = b:grounded()
			if camS.snap then
				camS.yaw, camS.h = want, b.p.y
			end
			camS.yaw = wrap(camS.yaw + wrap(want - camS.yaw) * (1 - exp(-(if on then 7.5 else 3) * dt)))
			camS.h = damp(camS.h, b.p.y, if on then 14 else 9, dt)
			local L, H = s.zF - s.zR, s.roof
			local far, up = if view == 0 then L * 1.32 + 1.9 else L * 1.9 + 3, if view == 0 then H + 0.95 else H + 2.1
			local y = camS.yaw + lookBack
			local ty, k = camS.h + H * 0.62 + 0.5, 1 + v * 0.004
			at = vec(b.p.x - sin(y) * far * k, camS.h + up, b.p.z - cos(y) * far * k)
			local u = ray(b.p.x, ty, b.p.z, at.x, at.y, at.z)
			if u < 1 then
				local o = vec(b.p.x, ty, b.p.z)
				at = o + (at - o) * max(0.12, u - 0.08)
			end
			at = vec(at.x, max(at.y, ground(at.x, at.z, at.y + 0.5) + 0.5), at.z)
			to = vec(b.p.x + sin(y) * 7, ty + 0.15, b.p.z + cos(y) * 7)
			local q = clamp((v - 12) / 36, 0, 1)
			camS.fov = damp(camS.fov, 66 + q * q * (3 - 2 * q) * 12 + (if b.turbo then 9 else 0), 5, dt)
			camS.snap = false
		end
		fx.eye = at
		ear = at
		local cf = CFrame.lookAt(at * S, to * S)
		shakeT += dt
		local k = fx.shake * fx.shake
		if k > 0.0004 then
			cf = cf * CFrame.new(sin(shakeT * 61) * k * 0.35 * S, sin(shakeT * 73 + 1) * k * 0.35 * S, 0) * CFrame.Angles(sin(shakeT * 67) * k * 0.022, 0, sin(shakeT * 53 + 2) * k * 0.05)
		end
		cam.CFrame = cf
		cam.FieldOfView = camS.fov
		fx.cam = cf
		for _, q in skies do
			q.part.CFrame = CFrame.new(cf.Position + q.at)
		end
	end

	-- ------------------------------------------------------------------ the glass
	local hud = box(gui, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, INK, 1)
	local function bar(parent: any, y: number, h: number, col: Color3): any
		local t = box(parent, UDim2.new(0, 16, 0, y), UDim2.new(1, -32, 0, h), Vector2.zero, Color3.fromRGB(42, 26, 44), 0)
		return box(t, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, col, 0)
	end
	local pl = box(hud, UDim2.new(0, 28, 1, -26), UDim2.fromOffset(330, 124), Vector2.new(0, 1), INK, 0.12)
	local hpN = text(pl, "320", UDim2.fromOffset(16, 6), UDim2.fromOffset(120, 42), Vector2.zero, 42, BONE, LEFT)
	text(pl, "Ironwake", UDim2.new(1, -16, 0, 14), UDim2.fromOffset(170, 28), Vector2.new(1, 0), 22, BONE, RIGHT)
	local hpB = bar(pl, 54, 14, RED)
	local tbB = bar(pl, 76, 9, CYAN)
	text(pl, "Turbo", UDim2.fromOffset(16, 90), UDim2.fromOffset(120, 26), Vector2.zero, 19, Color3.fromRGB(183, 167, 172), LEFT)
	local mph = text(pl, "0 mph", UDim2.new(1, -16, 0, 90), UDim2.fromOffset(170, 26), Vector2.new(1, 0), 19, BONE, RIGHT)
	local pr = box(hud, UDim2.new(1, -28, 1, -26), UDim2.fromOffset(300, 76), Vector2.new(1, 1), INK, 0.12)
	local gunN = text(pr, "Machine guns", UDim2.new(1, -16, 0, 6), UDim2.fromOffset(260, 34), Vector2.new(1, 0), 27, BONE, RIGHT)
	local htB = bar(pr, 48, 10, ACID)
	local top = box(hud, UDim2.new(0.5, 0, 0, 20), UDim2.fromOffset(300, 42), Vector2.new(0.5, 0), INK, 0.12)
	local score = text(top, "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), 25, BONE, MID)
	local big = text(hud, "", UDim2.fromScale(0.5, 0.28), UDim2.fromScale(0.9, 0.08), Vector2.new(0.5, 0.5), 50, BONE, MID)
	local small = text(hud, "", UDim2.fromScale(0.5, 0.335), UDim2.fromScale(0.9, 0.04), Vector2.new(0.5, 0.5), 23, Color3.fromRGB(255, 90, 72), MID)
	local help = text(hud, "", UDim2.new(0.5, 0, 0, 68), UDim2.new(0.8, 0, 0, 46), Vector2.new(0.5, 0), 17, Color3.fromRGB(210, 196, 200), MID)
	help.TextWrapped = true
	local cross = {}
	for i, q in { { -18, 0, 12, 3 }, { 18, 0, 12, 3 }, { 0, -15, 3, 12 }, { 0, 15, 3, 12 } } do
		cross[i] = { box(hud, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(q[3], q[4]), Vector2.new(0.5, 0.5), BONE, 0), q }
	end
	local tags = {}
	for _, f in list do
		if f.bot then
			local t = text(hud, f.name, UDim2.fromScale(0, 0), UDim2.fromOffset(160, 20), Vector2.new(0.5, 1), 17, BONE, MID)
			local r = box(t, UDim2.new(0.5, 0, 1, 1), UDim2.fromOffset(56, 5), Vector2.new(0.5, 0), INK, 0.2)
			tags[f] = { t, box(r, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Vector2.zero, RED, 0) }
		end
	end
	-- how it runs, by Roblox's own count. P hides it
	local meter = text(hud, "", UDim2.fromOffset(28, 60), UDim2.fromOffset(420, 110), Vector2.zero, 16, BONE, LEFT)
	meter.TextYAlignment = Enum.TextYAlignment.Top
	local stats: any = game:GetService("Stats")
	local mt, mn, worst, work = 0, 0, 0, 0
	local function measure(dt: number, mine: number)
		mt, mn, worst, work = mt + dt, mn + 1, max(worst, dt), work + mine
		if mt < 0.5 then
			return
		end
		local function ms(k: string): string
			local ok, v = pcall(function()
				return stats[k]
			end)
			return if ok and type(v) == "number" then string.format("%.1f", v * 1000) else "?"
		end
		local function n(k: string): string
			local ok, v = pcall(function()
				return stats[k]
			end)
			return if ok then tostring(v) else "?"
		end
		meter.Text = string.format("%.0f fps, slowest frame %.0f ms\ngame code %.1f ms\ndrawing: processor %s ms, graphics card %s ms\n%s draw calls, %s triangles\nP hides this", mn / mt, worst * 1000, work / mn * 1000, ms("RenderCPUFrameTime"), ms("RenderGPUFrameTime"), n("SceneDrawcallCount"), n("SceneTriangleCount"))
		mt, mn, worst, work = 0, 0, 0, 0
	end
	Input.InputBegan:Connect(function(i: InputObject)
		if i.KeyCode == Enum.KeyCode.P then
			meter.Visible = not meter.Visible
		end
	end)
	local helpT = 14
	local function glass(dt: number)
		local b = player.b
		hpN.Text = tostring(max(0, math.ceil(player.hp)))
		hpB.Size = UDim2.fromScale(clamp(player.hp / player.max, 0, 1), 1)
		tbB.Size = UDim2.fromScale(player.tb, 1)
		htB.Size = UDim2.fromScale(player.heat, 1)
		htB.BackgroundColor3 = if player.jam then RED else ACID
		gunN.Text = if player.jam then "Overheated" else "Machine guns"
		mph.Text = floor(abs(b:vf()) * 2.237 + 0.5) .. " mph"
		local best = 0
		for _, f in list do
			if f.bot then
				best = max(best, f.wrecks)
			end
		end
		score.Text = "You " .. player.wrecks .. "      Best bot " .. best
		msgT -= dt
		big.Text = if msgT > 0 then msg else ""
		small.Text = if msgT > 0 then sub else ""
		helpT -= dt
		help.Text = if helpT <= 0 then "" elseif usingPad then "RT gas   LT brake   A guns   X turbo   RB handbrake   right stick looks around" else "W A S D drive   Left mouse or J guns   Shift turbo   Space handbrake   V look back   C camera   R set the car straight"
		hitT -= dt
		local t = if player.dead then nil else aim(player, 0.15, 85)
		local p = mid(player) + (if t then vector.normalize(mid(t) - mid(player)) * mag(mid(t) - mid(player)) else b.f * 40)
		local at, on = cam:WorldToViewportPoint(p * S)
		for _, q in cross do
			q[1].Visible = on and not player.dead and lookBack == 0
			q[1].Position = UDim2.fromOffset(at.X + q[2][1], at.Y + q[2][2])
			q[1].BackgroundColor3 = if hitT > 0 then RED elseif t then ACID else BONE
		end
		for f, q in tags do
			local a = f.b.p + vec(0, f.spec.roof + 1.1, 0)
			local s, seen = cam:WorldToViewportPoint(a * S)
			local far = mag(a - ear)
			f.vt = (f.vt or 0) - dt
			if f.vt < 0 then
				f.vt = 0.2
				f.vis = ray(ear.x, ear.y, ear.z, f.b.p.x, f.b.p.y + 1, f.b.p.z) >= 1
			end
			q[1].Visible = seen and not f.dead and far < 90 and f.vis or false
			q[1].Position = UDim2.fromOffset(s.X, s.Y)
			q[2].Size = UDim2.fromScale(clamp(f.hp / f.max, 0, 1), 1)
		end
		dark *= exp(-2.6 * dt)
		wash.Brightness = clamp(fx.flash, 0, 0.35)
		wash.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(1, 0.42, 0.36), clamp(dark, 0, 0.7))
	end

	-- ------------------------------------------------------------------ go
	for _, f in list do
		spawn(f)
	end
	local time = 0
	local function frame(dt: number)
		local began, real = os.clock(), dt
		dt = min(dt, 0.05)
		time += dt
		hands(dt)
		for _, f in list do
			live(f, dt)
		end
		for i = 1, #list do
			for j = i + 1, #list do
				local x, y = list[i], list[j]
				if not x.dead and not y.dead then
					local va, vb = x.b.v, y.b.v
					local dv = Vehicle.bump(x.b, y.b)
					if dv > 2 then
						clash(x, y, dv, va, vb)
					end
				end
			end
		end
		for _, w in Arena.barrels do
			if w.gone > 0 then
				w.gone -= dt
				if w.gone <= 0 then
					barrelParts[w.i].Transparency = 0
				end
			end
		end
		camera(dt)
		local parts, frames = {}, {}
		for _, f in list do
			if not f.dead then
				pose(f, dt, parts, frames)
			end
		end
		for _, c in crosses do
			c.back -= dt
			local up = if c.back > 0 then CFrame.new(0, -4000, 0) else CFrame.new((c.p + vec(0, 1.35 + sin(time * 2 + c.i) * 0.14, 0)) * S) * CFrame.Angles(0, time * 1.6 + c.i, 0)
			for _, q in c.parts do
				table.insert(parts, q)
				table.insert(frames, up)
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		fx:step(dt)
		-- embers off the resin
		if random() < dt * 7 then
			local a, r = rand(0, 6.283), rand(0, 7)
			fx:spark(vec(cos(a) * r, -6.3, sin(a) * r), vec(rand(-1, 1), rand(3, 9), rand(-1, 1)), { life = rand(1.5, 3.4), w = 0.05, len = 0.02, g = 0.6, col = Color3.fromRGB(255, 130, 40) })
		end
		-- the engine: four recordings, the two nearest the revs blended, their speed following the crank
		if engines[1] then
			local rpm, load = player.b.rpm, player.b.thr
			for i, e in engines do
				if e then
					local k = 0
					if not player.dead then
						local lo, hi = ENG[i - 1], ENG[i + 1]
						if rpm <= ENG[i] then
							k = if lo then clamp((rpm - lo) / (ENG[i] - lo), 0, 1) else 1
						else
							k = if hi then clamp((hi - rpm) / (hi - ENG[i]), 0, 1) else 1
						end
					end
					e.Volume = sqrt(k) * (0.25 + 0.45 * load)
					e.PlaybackSpeed = clamp(rpm / ENG[i], 0.5, 1.9)
				end
			end
		end
		glass(dt)
		measure(real, os.clock() - began)
	end
	progress(1, "Ready")
	frame(1 / 60)
	Run:BindToRenderStep("SplinteredCarbon", Enum.RenderPriority.Camera.Value + 1, frame)
	cover.Visible = false
	say("The Kiln", "Wreck the bots", 2.6)
end, function(e)
	return tostring(e) .. "\n" .. debug.traceback()
end)

if not okay then
	warn("Splintered Carbon: " .. tostring(failure))
	cover.Visible = true
	cover.BackgroundTransparency = 0
	track.Visible = false
	note.Size = UDim2.fromScale(0.86, 0.4)
	note.Position = UDim2.fromScale(0.5, 0.7)
	local s = tostring(failure)
	local low = string.lower(string.split(s, "\n")[1])
	if string.find(low, "permission") or string.find(low, "enable") or string.find(low, "not allowed") then
		note.Text = "Roblox stopped this place from building its meshes.\nIn Studio, open File, Experience Settings, Security, and turn on Allow Mesh / Image APIs. Then press Play again. If it is on already, please send me this:\n\n" .. string.sub(s, 1, 400)
	else
		note.Text = "Something went wrong. Please send me this:\n\n" .. string.sub(s, 1, 500)
	end
end
