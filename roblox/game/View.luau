--!native
--!optimize 2
-- What a vehicle looks like: finished pieces that are only moved and tinted. Close by, every detail; far off, a simpler version.
-- Turrets swing, rotary guns spin, and the motorcycle's rider leans, looks where he is going and holds on to the bars.
local Loader = require(script.Parent.Loader) :: any
local Look = require(script.Parent.Look) :: any
local Arena = require(script.Parent.Arena) :: any
local Specs = require(script.Parent.CarSpecs) :: any
local S = Loader.S
local vec, dot, mag = vector.create, vector.dot, vector.magnitude
local clamp, pi, exp, min, max = math.clamp, math.pi, math.exp, math.min, math.max
local ground, ray = Arena.ground, Arena.ray
local AWAY = CFrame.new(0, -4000, 0)
local INK = Color3.fromRGB(13, 9, 15)
local TEAM = { [0] = Color3.fromRGB(255, 74, 94), [1] = Color3.fromRGB(53, 200, 255) }

local View: any = { parts = {}, frames = {}, TEAM = TEAM, eye = vec(0, 0, 0), fov = 70 }
local P, W = View.parts, View.frames
local function put(part: any, cf: CFrame)
	P[#P + 1] = part
	W[#W + 1] = cf
end
View.put = put
-- everything that moved this frame goes to Roblox in one call
function View.flush()
	if #P > 0 then
		workspace:BulkMoveTo(P, W, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(P)
		table.clear(W)
	end
end
local function at(a: any): CFrame
	return CFrame.new(a[1] * S, a[2] * S, a[3] * S)
end
local function V3(a: any): Vector3
	return Vector3.new(a[1], a[2], a[3])
end
-- turn about a point
local function about(p: Vector3, r: CFrame): CFrame
	return CFrame.new(p * S) * r * CFrame.new(-p * S)
end
-- the turn that takes one direction to another
local function swing(a: Vector3, b: Vector3): CFrame
	local c = vector.cross(a :: any, b :: any) :: any
	local l = mag(c)
	if l < 1e-5 then
		return CFrame.new()
	end
	return CFrame.fromAxisAngle(c / l, math.atan2(l, dot(a :: any, b :: any)))
end

-- how far off a car turns into its simple self, in metres
View.FAR = 46
function View.setup(pack: any, world: any)
	View.pack, View.world = pack, world
	View.plans, View.things = {}, {}
	for _, it in pack.meta.items do
		if pack.meta.cars[it.group] then
			View.plans[it.group] = View.plans[it.group] or {}
			table.insert(View.plans[it.group], it)
		elseif it.group == "thing" or it.group == "fx" then
			View.things[it.name] = it
		end
	end
	View.shadow = pack.build(View.things.shadow)
end

function View.new(key: string, team: number): any
	local pack, world, spec = View.pack, View.world, Specs[key]
	local M: any = { near = {}, away = {}, always = {}, wheels = {}, back = {}, all = {}, far = false, on = false, ghost = 1, scorch = 0, turn = 0, gs = 0, shT = 0, shade = false, ver = 0, blinkOn = true }
	local pieces: any = { near = {}, far = {} }
	local wheels: any = {}
	local function keep(part: any)
		part.CFrame = AWAY
		part.Parent = world
		table.insert(M.all, part)
	end
	for _, it in View.plans[key] do
		local m = pack.build(it)
		if it.dir then
			table.insert(pieces[it.name], { part = m.part, dir = it.dir + 1, it = it, tint = pack.tint(it) })
			table.insert(if it.name == "near" then M.near else M.away, { m.part, CFrame.new(m.c * S), it.part or "body" })
			keep(m.part)
		elseif it.name == "ink" then
			m.part.Color = INK
			table.insert(M.near, { m.part, CFrame.new(m.c * S), "body" })
			keep(m.part)
		elseif it.name == "glow" then
			m.part.Material = Enum.Material.Neon
			if it.back == 1 then
				table.insert(M.back, { m.part, m.part.Color })
			end
			table.insert(M.always, { m.part, CFrame.new(m.c * S), it.part or "body" })
			keep(m.part)
		else
			wheels[it.name] = m
			if string.sub(it.name, 1, 4) == "spin" then
				table.insert(M.near, { m.part, CFrame.new(m.c * S), it.name })
				table.insert(M.all, m.part)
				M.wheelParts = M.wheelParts or {}
				table.insert(M.wheelParts, m.part)
				m.part.CFrame = AWAY
				m.part.Parent = world
			end
		end
	end
	M.wheelParts = M.wheelParts or {}
	local used: any = {}
	local function wheel(i: number, z: number)
		local q: any = { i = i, z = z }
		for _, far in { "", "far" } do
			local m = wheels[(if i < 3 then "wheelF" else "wheelR") .. far]
			local part = if used[m] then Loader.copy(m) else m.part
			used[m] = true
			keep(part)
			table.insert(M.wheelParts, part)
			q[if far == "" then 1 else 2] = part
			q[if far == "" then 3 else 4] = CFrame.Angles(0, if i % 2 == 0 then pi else 0, 0) * CFrame.new(m.c * S)
		end
		table.insert(M.wheels, q)
	end
	if spec.bike then
		wheel(1, 0)
		wheel(3, 0)
	else
		for i = 1, 4 do
			wheel(i, 0)
			if i > 2 and spec.extra then
				wheel(i, spec.extra)
			end
		end
	end
	local sh = Loader.copy(View.shadow)
	sh.Color, sh.Transparency, sh.CFrame, sh.Parent = Color3.fromRGB(52, 30, 58), 0.3, AWAY, world
	M.shadow = sh
	local strip: any = Instance.new("Part")
	Loader.flat(strip)
	strip.Material, strip.Size, strip.CFrame, strip.Parent = Enum.Material.Neon, Vector3.new(1.1 * S * spec.W, 0.05 * S, 0.24 * S), AWAY, world
	M.strip, M.stripAt = strip, CFrame.new(0, (pack.meta.cars[key].strip[1] + 0.03) * S, pack.meta.cars[key].strip[2] * S)
	local near, far = Look.painter(pieces.near), Look.painter(pieces.far)

	function M.team(t: number)
		M.side = t
		if t >= 0 then
			strip.Color = TEAM[t]
		else
			strip.CFrame = AWAY
		end
	end
	M.team(team)
	-- a new arena: a new light on everything
	local function relight()
		M.ver = Look.ver
		for _, L in pieces do
			for _, q in L do
				q.tint = pack.tint(q.it)
			end
		end
		local c = Look.wheelTint()
		for _, q in M.wheelParts do
			q.Color = c
		end
		M.again = true
	end
	local function hide()
		for _, q in M.all do
			q.CFrame = AWAY
		end
		sh.CFrame, strip.CFrame = AWAY, AWAY
		if M.rm then
			M.rm[1].CFrame, M.rm[2].CFrame = AWAY, AWAY
		end
	end
	function M.show(on: boolean)
		if on ~= M.on then
			M.on = on
			if not on then
				hide()
			else
				M.far = nil
			end
		end
	end
	function M.blink(on: boolean)
		if on ~= M.blinkOn then
			M.blinkOn = on
			for _, q in M.all do
				q.Transparency = if on then 1 - M.ghost else 1
			end
		end
	end
	function M.hurt(v: number)
		M.scorch, M.again = v, true
	end
	function M.fade(a: number)
		if a ~= M.ghost then
			M.ghost = a
			for _, q in M.all do
				q.Transparency = 1 - a
			end
			sh.Transparency = if a < 1 then 1 else 0.3
			strip.Transparency = 1 - a
		end
	end
	function M.dispose()
		for _, q in M.all do
			q:Destroy()
		end
		sh:Destroy()
		strip:Destroy()
		if M.rm then
			M.rm[1]:Destroy()
			M.rm[2]:Destroy()
		end
	end

	-- the rider's arms are solved to reach the bars
	local rig, fork = spec.rig, spec.fork
	local groups: any = {}
	local arms: any = {}
	if rig then
		for _, side in { "L", "R" } do
			local q = if side == "L" then 1 else -1
			local function m(a: any): Vector3
				return Vector3.new(a[1] * q, a[2], a[3])
			end
			local s, e, w = m(rig.shoulder), m(rig.elbow), m(rig.wrist)
			local a, b = e - s, w - e
			arms[side] = { s = s, e = e, w = w, a = a, b = b, l1 = mag(a :: any), l2 = mag(b :: any), pole = vector.normalize((e - (s + w) * 0.5) :: any) :: any }
		end
	end
	local function ride(st: number, lean: number, tilt: CFrame)
		local F = Vector3.new(fork[1], fork[2], fork[3])
		local fm = about(F, CFrame.fromAxisAngle(Vector3.new(fork[4], fork[5], fork[6]), st))
		groups.fork = tilt * fm
		local T = about(V3({ 0, rig.hip[2], rig.hip[3] }), CFrame.Angles(0, st * 0.16, 0) * CFrame.Angles(0, 0, -lean * 0.22))
		groups.rider = tilt * T
		groups.head = tilt * T * about(V3(rig.head), CFrame.Angles(0, st * 0.7, 0) * CFrame.Angles(0, 0, -lean * 0.45))
		for side, A in arms do
			local s, w = (T * (A.s * S)) / S, (fm * (A.w * S)) / S
			local d = w - s
			local L = min(mag(d :: any), A.l1 + A.l2 - 0.002)
			d = vector.normalize(d :: any) :: any
			local x = (A.l1 ^ 2 - A.l2 ^ 2 + L * L) / 2 / L
			local h = math.sqrt(max(0, A.l1 ^ 2 - x * x))
			local p = vector.normalize((A.pole - d * dot(A.pole, d :: any)) :: any) :: any
			local e = s + d * x + p * h
			local function bone(from: Vector3, a: Vector3, at_: Vector3, to: Vector3): CFrame
				local q = swing(vector.normalize(a :: any) :: any, vector.normalize((to - at_) :: any) :: any)
				return tilt * CFrame.new(at_ * S) * q * CFrame.new(-from * S)
			end
			groups["armU" .. side] = bone(A.s, A.a, s, e)
			groups["armF" .. side] = bone(A.e, A.b, e, w)
		end
	end

	-- f: the fighter. firing: its guns turn. brake: its lamps burn
	function M.pose(f: any, dt: number, firing: boolean, brake: boolean)
		if not M.on then
			return
		end
		if M.ver ~= Look.ver then
			relight()
		end
		local b, s = f.b, spec
		local cf = CFrame.fromMatrix(b.p * S, b.l, b.u, b.f)
		local tilt = if f.lean ~= 0 then CFrame.Angles(0, 0, f.lean) else CFrame.new()
		groups.body = tilt
		if s.tu then
			local t = V3(s.tu)
			groups.turret = tilt * about(t, CFrame.Angles(0, f.tyaw, 0))
		end
		M.gs += ((if firing then 34 else 0) - M.gs) * min(1, dt * 7)
		M.turn += M.gs * dt
		for i, g in s.guns do
			if g.spin then
				groups["spin" .. (i - 1)] = (if g.tu and g.tu ~= 0 then groups.turret or tilt else tilt) * at(g.spin) * CFrame.Angles(0, 0, if i % 2 == 0 then -M.turn else M.turn)
			end
		end
		if rig then
			ride(b.st * 0.45, f.lean, tilt)
		end
		-- which of the two is it? What is put away stays put away and costs nothing
		local D = mag(b.p - View.eye) * (View.fov / 70)
		local isFar = D > View.FAR - (if M.far then 6 else 0)
		if isFar ~= M.far then
			M.far = isFar
			M.again = true
			for _, q in if isFar then M.near else M.away do
				put(q[1], AWAY)
			end
			for _, q in M.wheels do
				put(q[if isFar then 1 else 2], AWAY)
			end
		end
		for _, L in { M.always, if isFar then M.away else M.near } do
			for _, q in L do
				put(q[1], cf * (groups[q[3]] or tilt) * q[2])
			end
		end
		for _, q in M.wheels do
			local i = q.i
			local w, front = b.wheels[i], i < 3
			local spin = CFrame.Angles(w.rot % (2 * pi), 0, 0) * q[if isFar then 4 else 3]
			local c: CFrame
			if s.bike then
				c = if front then groups.fork * CFrame.new(0, s.R * S, s.fa * S) else tilt * CFrame.new(0, s.Rr * S, s.ra * S)
			else
				local x = (if i % 2 == 0 then -1 else 1) * (if front then s.trf else s.trr)
				c = CFrame.new(x * S, ((if front then s.R else s.Rr) + w.u) * S, (if front then s.fa else s.ra) * S)
				if front then
					c = c * CFrame.Angles(0, b.st, 0)
				elseif q.z ~= 0 then
					c = c * CFrame.new(0, 0, q.z * S)
				end
			end
			put(q[if isFar then 2 else 1], cf * c * spin)
		end
		if M.side >= 0 then
			put(strip, cf * tilt * M.stripAt)
		end
		-- its shadow, pushed away from the sun, and gone where the sun does not reach
		local SUN = Look.SUN
		M.shT -= dt
		if M.shT < 0 then
			M.shT = 0.08
			local c = b.p + b.u * (s.roof * 0.6)
			local q = c + SUN * 60
			M.shade = ray(c.x, c.y + 0.4, c.z, q.x, q.y, q.z) < 1
		end
		local g = ground(b.p.x, b.p.z, b.p.y + 0.6)
		local up = b.p.y - g
		local nx, ny, nz = Arena.normal(b.p.x, b.p.z, g + 0.1)
		local n = vec(nx, ny, nz)
		local fw = b.f - n * dot(b.f, n)
		if mag(fw) > 0.1 and up < 5 and M.ghost == 1 then
			fw = vector.normalize(fw)
			local L, B = s.zF - s.zR, s.W * 2
			local p = vec(b.p.x, g, b.p.z) + fw * ((s.zF + s.zR) / 2) - vec(SUN.x, 0, SUN.z) * (0.55 + up * 1.5) + n * 0.035
			local key_ = M.shade
			if key_ ~= M.shKey then
				M.shKey = key_
				local z = View.shadow.part.Size
				sh.Size = Vector3.new(z.X * B * (if key_ then 1 else 1.28), 0.05, z.Z * L * (if key_ then 0.98 else 1.08))
			end
			put(sh, CFrame.fromMatrix(p * S, vector.cross(n, fw), n, fw))
		else
			put(sh, AWAY)
		end
		local paint = if isFar then far else near
		paint(b.l, b.u, b.f, M.shade, M.scorch, M.again == true)
		M.again = false
		if brake ~= M.braking then
			M.braking = brake
			for _, q in M.back do
				q[1].Color = if brake then q[2]:Lerp(Color3.fromRGB(255, 236, 120), 0.6) else q[2]
			end
		end
	end
	-- the battering ram, shot out on its pistons. k: 0 away, 1 out. hot: boosting, ready to hit
	function M.ram(f: any, k: number, hot: boolean)
		if k <= 0 then
			if M.rmOut then
				M.rmOut = false
				put(M.rm[1], AWAY)
				put(M.rm[2], AWAY)
			end
			return
		end
		if not M.rm then
			local m = pack.build(View.things.ram)
			local part = Loader.copy(m)
			part.Size *= Vector3.new(spec.W / 0.9, if spec.R > 0.4 then 1.25 else 1, 1)
			part.Parent = world
			local bar: any = Instance.new("Part")
			Loader.flat(bar)
			bar.Material, bar.Size, bar.Parent = Enum.Material.Neon, Vector3.new(1.5 * S, 0.09 * S, 0.06 * S), world
			M.rm = { part, bar, CFrame.new(m.c * S) }
		end
		M.rmOut = true
		local b = f.b
		local c = CFrame.fromMatrix(b.p * S, b.l, b.u, b.f) * groups.body * CFrame.new(0, (if spec.R > 0.4 then 0.72 else 0.5) * S, (spec.box[2][3] - 0.42 + 0.55 * k) * S)
		put(M.rm[1], c * M.rm[3])
		put(M.rm[2], c * CFrame.new(0, 0, 0.66 * S))
		M.rm[2].Color = if hot then Color3.fromRGB(255, 226, 150) else Color3.fromRGB(255, 90, 28)
	end
	relight()
	return M
end
return View
