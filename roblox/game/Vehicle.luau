--!native
--!optimize 2
-- The driving model, line for line from physics.js and drive.js: a body with six degrees of freedom on four sprung wheels, tyres that
-- slip both ways, clutch, gearbox and differentials, at 300 steps a second. The easy handling is in EASY.
-- Metres, kilograms, seconds. y is up, a car points along its own +z, and its left side is +x.
local Arena = require(script.Parent.Arena) :: any

local G, SUB, DT = 9.81, 5, 1 / 60
local h = DT / SUB
-- grip: how much harder the tyres hold. lean: how much cornering tips the car. hold: how firmly a slide is gathered up
local EASY = { grip = 1.42, lean = 0.35, hold = 3.4, spin = 2.6 }
local ASPHALT = { 1.08, 0.12, 0.145, 0.86, 0.012, 0, 31 }
local TUNE = { pf = 28, pr = 28, spring = 1.15, damp = 1.25, arbF = 1, arbR = 1, bias = 0.58, gear = 1, tc = 0.85 }
local BRK = 0.30

local abs, sqrt, sin, cos, atan, exp, max, min, pi = math.abs, math.sqrt, math.sin, math.cos, math.atan, math.exp, math.max, math.min, math.pi
local clamp, atan2, sign = math.clamp, math.atan2, math.sign
local vec, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
local ground, normal = Arena.ground, Arena.normal
local UP = vec(0, 1, 0)

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function sstep(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function unit(v: vector): vector
	local l = mag(v)
	return if l > 0 then v / l else v
end
local function turn(v: vector, axis: vector, a: number): vector
	local c, s = cos(a), sin(a)
	return v * c + cross(axis, v) * s + axis * (dot(axis, v) * (1 - c))
end
-- Pacejka's Magic Formula, scaled so the peak sits at slip 1. k is what is left of the peak in a full slide
local function slipCurve(s: number, k: number): number
	local C = 2 - math.asin(k) * 0.63662
	local B, z = 1.95 / C, math.tan(1.5708 / C)
	local E = (B - z) / (B - atan(B))
	local x = B * s
	return sin(C * atan(x - E * (x - atan(x))))
end
local function pressureGrip(psi: number, opt: number): number
	return 1 - 0.13 * min(2.2, ((psi - opt) / 11) ^ 2)
end

export type Wheel = { i: number, front: boolean, lx: number, lz: number, u: number, du: number, om: number, rot: number, sx: number, sy: number, Fz: number, st: number, slip: number, on: boolean, sl: number, F0: number, vx: number, vy: number }
export type Event = { type: string, p: vector, n: vector, dv: number, o: any }

local Vehicle = {}
Vehicle.__index = Vehicle
Vehicle.DT = DT
Vehicle.EASY = EASY

local PAIR = { 2, 1, 4, 3 }

function Vehicle.new(spec: any, human: boolean): any
	local s = spec
	local m, L, B = s.mass, s.zF - s.zR, s.W * 2
	local zc = s.ra + (s.fa - s.ra) * s.wd
	local self: any = setmetatable({
		spec = s, human = human, zc = zc, align = if human then 0 else 0.5,
		pos = vec(0, 0, 0), v = vec(0, 0, 0), w = vec(0, 0, 0), -- centre of mass, speed, spin
		l = vec(1, 0, 0), u = UP, f = vec(0, 0, 1), -- which way its left, its roof and its nose point
		p = vec(0, 0, 0), -- where the model stands: on the ground, between the axles
		ctl = { throttle = 0, brake = 0, steer = 0, hand = 0 }, events = {} :: { Event }, obs = {},
		I = vec(m * (L * L + 1.2) / 12 * 0.92, m * (L * L + B * B) / 12, m * (B * B + 1.3) / 12 * 1.12),
		st = 0, turbo = false, left = 0, held = 0, pin = 0, tip = 0, holdT = 0, holdV = 0, tcv = 1,
	}, Vehicle)
	self.wheels = {}
	for i = 1, 4 do
		local front = i < 3
		self.wheels[i] = { i = i, front = front, lx = (if i % 2 == 0 then -1 else 1) * s.tr, lz = (if front then s.fa else s.ra) - zc, u = 0, du = 0, om = 0, rot = 0, sx = 0, sy = 0, Fz = 0, st = 0, slip = 0, on = false, sl = 0, F0 = m * G / 2 * (if front then s.wd else 1 - s.wd), vx = 0, vy = 0 }
	end
	local y0, y1, ym = s.sill - s.hcg, s.roof - s.hcg, 0.72 * s.roof - s.hcg
	local F1, R1 = max(s.zF, -0.04) - zc, min(s.zR, 0.04) - zc
	self.hull = {}
	for _, sx in { 1, -1 } do
		for _, q in { { s.W * 0.85, y0, F1 * 0.96 }, { s.W * 0.85, y0, R1 * 0.96 }, { s.W * 0.95, y0, 0 }, { s.rw, y1, s.at - zc }, { s.rw, y1, s.ct - zc }, { s.W * 0.9, ym, F1 * 0.93 }, { s.W * 0.9, ym, R1 * 0.93 } } do
			table.insert(self.hull, vec(sx * q[1], q[2], q[3]))
		end
	end
	self.hz, self.hc = (F1 - R1) / 2, (F1 + R1) / 2
	self:place(0, 0, 0, 0)
	return self
end

function Vehicle.out(self: any, v: vector): vector -- from the car's own directions to the world's
	return self.l * v.x + self.u * v.y + self.f * v.z
end
function Vehicle.into(self: any, v: vector): vector -- and back
	return vec(dot(self.l, v), dot(self.u, v), dot(self.f, v))
end

function Vehicle.place(self: any, x: number, z: number, yaw: number, y: number?)
	local Y = y or 3
	self.pos = vec(x, ground(x, z, Y + 0.3) + self.spec.hcg + 0.06, z)
	local nx, ny, nz = normal(x, z, Y)
	local n = vec(nx, ny, nz)
	self.l, self.u, self.f = vec(cos(yaw), 0, -sin(yaw)), UP, vec(sin(yaw), 0, cos(yaw))
	local ax = cross(UP, n)
	local sn = mag(ax)
	if sn > 1e-6 then
		local a = atan2(sn, ny)
		ax /= sn
		self.l, self.u, self.f = turn(self.l, ax, a), turn(self.u, ax, a), turn(self.f, ax, a)
	end
	self.v, self.w = vec(0, 0, 0), vec(0, 0, 0)
	self.eng, self.gear, self.shiftT, self.boost, self.rpm, self.thr, self.brk = 100, 1, 0, 0, 1000, 0, 0
	for _, w in self.wheels do
		w.u, w.du, w.om, w.sx, w.sy = 0, 0, 0, 0, 0
	end
	table.clear(self.events)
	self.tip, self.held, self.pin = 0, 0, 0
	self.keep, self.was = nil, nil
	self:sync()
end
function Vehicle.sync(self: any)
	self.p = self.pos - self:out(vec(0, self.spec.hcg, self.zc))
end
function Vehicle.yaw(self: any): number
	return atan2(self.f.x, self.f.z)
end
function Vehicle.vf(self: any): number
	return dot(self.f, self.v)
end
function Vehicle.grounded(self: any): boolean
	for _, w in self.wheels do
		if w.on then
			return true
		end
	end
	return false
end

-- Backing out with the wheels turned swings the nose into whatever it is leaning on, and the car sits there pinned. When the pedal is
-- down and nothing moves, straighten the wheels for a moment and give it a nudge the way it wants to go
function Vehicle.free(self: any)
	local c = self.ctl
	local g = if c.brake > 0.4 and self.gear < 1 then -1 elseif c.throttle > 0.4 then 1 else 0
	if self.pin > 0 then
		self.pin -= DT
	end
	local v = sqrt(self.v.x ^ 2 + self.v.z ^ 2)
	if g ~= 0 and v < 0.7 and self:grounded() and c.hand <= 0.5 then
		self.held += DT
		if self.held > 0.22 then
			self.pin, self.held = 0.7, 0
		end
	else
		self.held = max(0, self.held - DT * 2)
	end
	if self.pin > 0 and g ~= 0 and v < 3 then
		self.v += self.f * (g * 5 * DT)
	end
end

-- fixed steps of a sixtieth, whatever the frame rate
function Vehicle.run(self: any, dt: number)
	-- (put back what was changed for the eye, below)
	local K = self.keep
	if K then
		self.l, self.u, self.f = K.l, K.u, K.f
	end
	self.left = min(self.left + dt, 0.1)
	while self.left >= DT - 1e-6 do
		self.left -= DT
		self:sync()
		self.was = { p = self.p, u = self.u, f = self.f }
		if self.pos.y > 17 and self.v.y > 0 then
			self.v = vec(self.v.x, self.v.y * 0.8, self.v.z)
		end
		self:free()
		local st = self.ctl.steer
		if self.pin > 0 then
			self.ctl.steer = st * 0.12
		end
		self:step()
		self.ctl.steer = st
		if self.tip > 1.6 or self.pos.y < -15 then
			self:place(self.pos.x, self.pos.z, self:yaw(), self.pos.y + 1)
		end
	end
	self:sync()
	-- A screen rarely draws sixty times a second exactly. Shown is where the car was between the last two steps, or it would stutter.
	-- What the physics goes on with is kept aside
	local W = self.was
	if W and mag(self.p - W.p) < 3 then
		local a = clamp(self.left / DT, 0, 1)
		self.keep = { l = self.l, u = self.u, f = self.f }
		self.p = W.p + (self.p - W.p) * a
		local f, u = vector.normalize(W.f + (self.f - W.f) * a), W.u + (self.u - W.u) * a
		local l = vector.normalize(cross(u, f))
		self.l, self.u, self.f = l, cross(f, l), f
	else
		self.keep = nil
	end
end

function Vehicle.step(self: any)
	local s, c = self.spec, self.ctl
	Arena.obstaclesNear(self.pos.x, self.pos.z, 4.5, self.obs)
	local f, l = self.f, self.l
	local vf, spd, yr = dot(f, self.v), mag(self.v), self.w.y
	-- steering: caster pulls a bot's wheels toward the direction of travel. The player gets exactly what they ask for
	local beta = if vf > 3 then atan2(dot(l, self.v) + yr * (s.fa - self.zc), max(vf, 1)) else 0
	local al = self.align * sstep(3, 12, vf)
	local lim = if self.human then lerp(0.62, 0.27, sstep(5, 36, spd)) else lerp(0.62, 0.3, sstep(5, 30, spd))
	local tgt = clamp(beta * al + c.steer * lim, -0.68, 0.68)
	self.st += clamp(tgt - self.st, -4.5 * DT, 4.5 * DT)
	-- reverse and gears
	local th, br = c.throttle, c.brake
	if self.gear == -1 then
		if th > 0.1 and vf > -1 then
			self.gear = 1
		end
		th, br = br, th
	elseif br > 0.1 and vf < 0.6 and th < 0.1 then
		self.gear = -1
		th, br = br, 0
	end
	-- traction control trims the throttle once the driven tyres pass their peak
	local ws = self.wheels
	local sl = 0
	for i = 1, 4 do
		sl = max(sl, if ws[i].on then ws[i].sl else 0)
	end
	local cutTo = if c.hand > 0.5 or vf < 2 then 1 else 1 - TUNE.tc * clamp((sl - 1.2) * 1.3, 0, 0.9)
	self.tcv = lerp(self.tcv, cutTo, if cutTo < self.tcv then 0.6 else 0.12)
	th *= if self.gear > 0 then self.tcv else 1
	self.thr, self.brk = th, br
	local gr = (if self.gear == -1 then -3.3 else s.gears[self.gear]) * s.fin * TUNE.gear
	self.shiftT = max(0, self.shiftT - DT)
	local red = s.red / 9.549
	if self.gear > 0 and self.shiftT == 0 then
		local ew = abs(vf) / s.R * gr
		local on, spin = false, -math.huge
		for i = 1, 4 do
			on = on or ws[i].on
			spin = max(spin, ws[i].om)
		end
		local slipping = spin * gr
		self.holdT = max(0, self.holdT - DT)
		if (ew > red * 0.93 or slipping > red * 0.97 and ew > red * 0.55) and self.gear < #s.gears and on then
			self:shift(1)
			self.holdT, self.holdV = 1.4, vf
		elseif self.gear > 1 and (self.holdT == 0 or vf < self.holdV * 0.8) then
			local e2 = ew * s.gears[self.gear - 1] / s.gears[self.gear]
			if e2 < red * (0.52 + 0.3 * th) then
				self:shift(-1)
			end
		end
	end
	if self.boost < th then
		self.boost += DT * (if s.lag > 0 then 0.9 / s.lag * 0.9 else 4) * clamp(self.eng / red * 1.6 - 0.3, if self.gear == 1 then 0.8 else 0.05, 1)
	else
		self.boost = max(th * 0.5, self.boost - DT * 2.5)
	end
	self.boost = clamp(self.boost, 0, 1)
	self:steady(vf)
	for _ = 1, SUB do
		self:sub(th, br, gr, red)
	end
	self.rpm = self.eng * 9.549
	if self.pos.x ~= self.pos.x or self.v.x ~= self.v.x or self.f.x ~= self.f.x then
		self:place(0, 0, 0, 5)
	end
end

function Vehicle.shift(self: any, d: number)
	local g = self.gear + d
	if self.shiftT > 0 or g < 1 or g > #self.spec.gears then
		return
	end
	self.gear, self.shiftT = g, 0.16
end

-- Catches a slide you did not ask for: sideways speed is turned back into forward speed, and a spin is slowed. Off with the handbrake on
function Vehicle.steady(self: any, vf: number)
	local on = 0
	for _, w in self.wheels do
		on += if w.on then 1 else 0
	end
	local l, u, f, c = self.l, self.u, self.f, self.ctl
	if on > 1 and u.y > 0.5 then
		if c.hand < 0.5 then
			local vs = dot(l, self.v)
			local lose = vs * (1 - exp(-EASY.hold * DT * sstep(1, 6, abs(vs))))
			self.v -= l * lose
			if vf > 4 then
				self.v += f * (abs(lose) * 0.5)
			end
			local want = self.st * clamp(vf * 0.30, -2.1, 2.1)
			local over = self.w.y - want
			if abs(self.w.y) > abs(want) or over * want < 0 then
				self.w -= vec(0, over * (1 - exp(-EASY.spin * DT)), 0)
			end
		end
		self.tip = 0
	else
		-- in the air, or on its side: roll back onto the wheels
		local k = if on > 0 then 0 else 1
		self.w += cross(u, UP) * ((3.2 * k + (if u.y < 0.35 then 9 else 0)) * DT)
		self.w *= 1 - 1.1 * DT
		self.w += vec(0, c.steer * 1.5 * k * DT, 0)
		self.tip = if u.y < 0.35 then self.tip + DT else 0
	end
	-- hills: the engine carries most of the climb, so nothing stalls half way up a ramp
	if on > 1 and f.y > 0.05 and c.throttle > 0.15 and c.brake < 0.1 then
		self.v += f * (G * f.y * 0.8 * min(1, c.throttle * 2) * DT)
	end
	if self.turbo and vf > -2 and on > 0 then
		self.v += f * (15 * DT * clamp(1.35 - vf / (self.spec.vmax + 14), 0, 1))
	end
end

function Vehicle.sub(self: any, th: number, br: number, gr: number, red: number)
	local s, ws, m = self.spec, self.wheels, self.spec.mass
	local up, l0, f0 = self.u, self.l, self.f
	local F, TQ = vec(0, -m * G, 0), vec(0, 0, 0)
	local v = mag(self.v)
	-- air
	F -= self.v * (0.6 * s.Cd * v) + up * (0.6 * s.Cl * 2 * v * v)
	-- engine and clutch
	local rr = clamp(self.eng / red, 0, 1.1)
	local turbo = if s.lag > 0 then lerp(0.38, 1, self.boost) else 1
	local cut = if self.eng > red * 0.995 or self.shiftT > 0 then 0 else 1
	local Te = th * cut * s.T * turbo * (1 - 0.55 * ((rr - 0.62) / 0.62) ^ 2)
	Te -= (1 - th * cut) * (14 + s.T * 0.13 * rr)
	if self.eng < 95 then
		Te += (95 - self.eng) * 8
	end
	local Ie = 0.16
	self.eng += Te / Ie * h
	local fs = s.fs
	local af, ar = (ws[1].om + ws[2].om) / 2, (ws[3].om + ws[4].om) / 2
	local wd = fs * af + (1 - fs) * ar
	local Iw = if m < 800 then 0.85 else 1.25
	local Ng, nd = wd * gr, 4
	-- off the line the clutch slips and holds the engine up in its power band
	local cap = s.T * 1.9 * (if self.shiftT > 0 then 0 else 1) * (if s.lag > 0 and th > 0.5 and gr > 0 and self.gear == 1 and Ng < 0.44 * red then clamp((self.eng - 0.36 * red) / (0.12 * red), 0, 1) else clamp((self.eng - (if th > 0.05 then 88 else 104)) / 90, 0, 1))
	local hand = self.ctl.hand
	if hand > 0.5 and fs < 1 then
		cap *= 0.12
	end
	local Tc = clamp((self.eng - Ng) / ((1 / Ie + gr * gr / (Iw * nd)) * h) * 0.6, -cap, cap)
	self.eng = max(self.eng - Tc / Ie * h, 60)
	local Td, lk = Tc * gr * 0.92, s.lock
	local d1, d2, d3, d4 = Td * fs / 2, Td * fs / 2, Td * (1 - fs) / 2, Td * (1 - fs) / 2
	local kv = 70 * min(1, Iw)
	if fs > 0 then
		local q = clamp((ws[1].om - ws[2].om) * kv, -lk * 900, lk * 900)
		d1 -= q
		d2 += q
	end
	if fs < 1 then
		local q = clamp((ws[3].om - ws[4].om) * kv, -lk * 1300, lk * 1300)
		d3 -= q
		d4 += q
	end
	if fs > 0 and fs < 1 and hand < 0.5 then
		-- the centre differential opens under braking so the car can turn in
		local open = 1 - 0.75 * clamp(br * 2.5, 0, 1) * (if th < 0.1 then 1 else 0.3)
		local q = clamp((af - ar) * kv * open, -lk * 1400 * open, lk * 1400 * open)
		d1 -= q / 2
		d2 -= q / 2
		d3 += q / 2
		d4 += q / 2
	end
	local R = s.R
	for i = 1, 4 do
		local w = ws[i]
		local a = if w.front then 1 else 2
		local psi = if w.front then TUNE.pf else TUNE.pr
		local t1 = l0 * w.lx + up * (R - s.hcg + w.u) + f0 * w.lz -- to the hub
		local cp = self.pos + t1
		local st = if w.front then self.st else 0
		w.st = st
		local t2 = l0 * sin(st) + f0 * cos(st)
		local nx, ny, nz = normal(cp.x, cp.z, cp.y)
		local n = vec(nx, ny, nz)
		-- the tyre envelopes bumps: take the highest of three samples along the tread
		local Y = cp.y + 0.3
		local gy = ground(cp.x, cp.z, Y)
		local e = 0.16
		local dy = R - sqrt(R * R - e * e)
		gy = max(gy, ground(cp.x + t2.x * e, cp.z + t2.z * e, Y) - dy, ground(cp.x - t2.x * e, cp.z - t2.z * e, Y) - dy)
		local pen = (gy - cp.y) * ny + R
		local Fz = 0
		local r = t1 - n * (R - clamp(pen, 0, 0.1))
		local vc = cross(self.w, r) + self.v
		if pen > 0 and up.y > -0.2 then
			local kt = 1e5 + psi * 4600
			local rate = -(dot(vc, n) + w.du * dot(up, n))
			Fz = clamp(kt * min(pen, 0.09) + (if pen > 0.09 then (pen - 0.09) * 7e5 else 0) + 1300 * rate, 0, w.F0 * 7)
		end
		-- spring, damper, bump stop, anti-roll bar
		local o, K, tr = ws[PAIR[i]], s.k[a] * TUNE.spring, s.trav[a]
		local Fs = w.F0 + K * w.u + (if w.du > 0 then 0.75 else 1.15) * s.c[a] * TUNE.damp * w.du + s.arb[a] * (w.u - o.u)
		local hi = tr * 0.62
		if w.u > hi then
			Fs += (w.u - hi) * 2.4e5 + max(0, w.du) * 2500
		end
		Fs = clamp(Fs, 0, w.F0 * 8)
		w.du += (Fz - Fs) / (if m < 800 then 24 else 36) * h
		w.u += w.du * h
		if w.u < -tr then
			w.u = -tr
			w.du = max(w.du, 0)
		end
		if w.u > tr then
			w.u = tr
			w.du = min(w.du, 0)
		end
		if Fz > 0 or w.u > -tr then
			F += up * Fs
			TQ += cross(t1, up) * Fs
		end
		w.Fz = Fz
		w.on = Fz > 0
		local Fx, Fy = 0, 0
		if w.on then
			local S1, S2, S3, S4, S5, S7 = ASPHALT[1], ASPHALT[2], ASPHALT[3], ASPHALT[4], ASPHALT[5], ASPHALT[7]
			S1 *= 1.24 * (if w.front then 1 else 1.10)
			S3 *= 0.88
			S4 = lerp(S4, 1, 0.8)
			S5 *= 0.8
			local loose = not w.front and hand > 0.5
			S1 *= if loose then 0.82 else EASY.grip * (if w.front then 1 else 1.10)
			S4 = max(S4, 0.97)
			t2 = unit(t2 - n * dot(t2, n))
			local side = cross(n, t2)
			local vx, vy = dot(vc, t2), dot(vc, side)
			local soft = 1 + (28 - psi) * 0.018
			local sig = 0.28 * soft
			w.sx = clamp((w.sx + h * (w.om * R - vx) / sig) / (1 + h * abs(vx) / sig), -3, 3)
			w.sy = clamp((w.sy - h * vy / sig) / (1 + h * abs(vx) / sig), -2, 2)
			local kx, ky = w.sx / (S2 * sqrt(soft)), w.sy / (S3 * soft)
			local sl = sqrt(kx * kx + ky * ky) + 1e-6
			local load = 1 - 0.12 * (Fz / w.F0 - 1)
			local grip = S1 * pressureGrip(psi, S7) * clamp(load, 0.6, 1.12) * (if gy < -0.05 then 0.8 else 1)
			local Fm = grip * Fz * slipCurve(sl, S4)
			Fx, Fy = Fm * kx / sl, Fm * ky / sl
			if br > 0.05 and Fx * vx < 0 then
				Fx *= 1 + br * BRK
			end
			w.sl = sl
			w.slip = sqrt((w.om * R - vx) ^ 2 + vy * vy)
			w.vx, w.vy = vx, vy
			local low = 1 - sstep(0.3, 2.5, abs(vx) + abs(vy))
			Fy -= low * clamp(vy * 4000, -Fz * 0.4, Fz * 0.4)
			if low > 0 and th < 0.05 and abs(w.om * R) < 1 then
				Fx -= low * clamp(vx * 2500, -Fz * 0.12, Fz * 0.12)
			end
			local drag = S5 * (1 + (24 - min(psi, 24)) * 0.02) * Fz * clamp(vx, -1, 1)
			F += t2 * (Fx - drag) + side * Fy
			-- sideways load enters a little above the contact patch
			local at = r + up * 0.1
			TQ += cross(at, t2) * (Fx - drag)
			at += up * max(0.2, (s.hcg - 0.1) * (1 - EASY.lean))
			TQ += cross(at, side) * Fy
			if gy < 0 then
				F -= vc * (min(-gy, 0.9) * m * 0.022 * (1 + mag(vc) * 0.35))
			end
		else
			w.sx *= 0.98
			w.sy *= 0.98
			w.sl, w.slip = 0, 0
		end
		-- wheel spin
		local dT = if i == 1 then d1 elseif i == 2 then d2 elseif i == 3 then d3 else d4
		w.om += (dT - Fx * R) / Iw * h
		local Tb = br * (if w.front then TUNE.bias else 1 - TUNE.bias) * m * G * R * 4.2 / 2
		if w.on and abs(w.vx) > 2.5 then
			-- holds each tyre right at its peak
			local over = -w.sx * sign(w.vx) / ASPHALT[2]
			Tb *= clamp(1 - (over - 0.8) * 2.6, 0.04, 1)
		end
		if not w.front then
			Tb += hand * m * G * R * 0.55
		end
		local dw = Tb / Iw * h
		w.om = if abs(w.om) < dw then 0 else w.om - sign(w.om) * dw
		w.rot += w.om * h
	end
	-- move
	self.v += F * (h / m)
	local t = self:into(TQ)
	self.w += self:out(vec(t.x * h / self.I.x, t.y * h / self.I.y, t.z * h / self.I.z))
	self.w *= 1 - 0.05 * h
	local wl = mag(self.w)
	if wl > 12 then
		self.w *= 12 / wl
		wl = 12
	end
	self.pos += self.v * h
	if wl > 1e-6 then
		local ax = self.w / wl
		local fw = unit(turn(self.f, ax, wl * h))
		local uu = turn(self.u, ax, wl * h)
		local le = unit(cross(uu, fw))
		self.f, self.l, self.u = fw, le, cross(fw, le)
	end
	self:contacts()
end

local function invMass(B: any, rr: vector, d: vector): number
	local c = B:into(cross(rr, d))
	return 1 / B.spec.mass + c.x * c.x / B.I.x + c.y * c.y / B.I.y + c.z * c.z / B.I.z
end
-- p: a point in the world. nn: which way out, toward this car. Returns how fast they closed
function Vehicle.impulse(self: any, p: vector, nn: vector, e: number, mu: number, other: any?): number
	local r = p - self.pos
	local vc = cross(self.w, r) + self.v
	local ro = vec(0, 0, 0)
	if other then
		ro = p - other.pos
		vc -= cross(other.w, ro) + other.v
	end
	local vn = dot(vc, nn)
	if vn >= 0 then
		return 0
	end
	local k = invMass(self, r, nn)
	if other then
		k += invMass(other, ro, nn)
	end
	local j = -(1 + e) * vn / k
	self:kick(r, nn, j)
	if other then
		other:kick(ro, nn, -j)
	end
	local tan = vc - nn * vn
	local tl = mag(tan)
	if tl > 0.01 then
		tan /= -tl
		local kt = invMass(self, r, tan)
		if other then
			kt += invMass(other, ro, tan)
		end
		local jt = min(mu * j, tl / kt)
		self:kick(r, tan, jt)
		if other then
			other:kick(ro, tan, -jt)
		end
	end
	return -vn
end
function Vehicle.kick(self: any, rr: vector, d: vector, j: number)
	self.v += d * (j / self.spec.mass)
	local t = self:into(cross(rr, d) * j)
	self.w += self:out(vec(t.x / self.I.x, t.y / self.I.y, t.z / self.I.z))
end
function Vehicle.hit(self: any, p: vector, nn: vector, dv: number, kind: string, o: any)
	if dv >= 1.2 then
		table.insert(self.events, { type = kind, p = p, n = nn, dv = dv, o = o })
	end
end

type Rect = { x: number, z: number, yaw: number, hx: number, hz: number }
-- two turned rectangles. Returns depth, the way out of B toward A, and the middle of where they touch
local function sat(A: Rect, B: Rect): (number?, number, number, number, number)
	local ca, sa, cb, sb = cos(A.yaw), sin(A.yaw), cos(B.yaw), sin(B.yaw)
	local dx, dz = A.x - B.x, A.z - B.z
	local best, bx, bz = 1e9, 0, 0
	for i = 1, 4 do
		local x, z
		if i == 1 then
			x, z = ca, -sa
		elseif i == 2 then
			x, z = sa, ca
		elseif i == 3 then
			x, z = cb, -sb
		else
			x, z = sb, cb
		end
		local D = dx * x + dz * z
		local o = abs(ca * x - sa * z) * A.hx + abs(sa * x + ca * z) * A.hz + abs(cb * x - sb * z) * B.hx + abs(sb * x + cb * z) * B.hz - abs(D)
		if o <= 0 then
			return nil, 0, 0, 0, 0
		end
		if o < best then
			local g = if D < 0 then -1 else 1
			best, bx, bz = o, x * g, z * g
		end
	end
	local px, pz, k = 0, 0, 0
	local function inside(P: Rect, cp: number, sp: number, Q: Rect, cq: number, sq: number)
		for u = -1, 1, 2 do
			for v = -1, 1, 2 do
				local x, z = P.x + cp * u * P.hx + sp * v * P.hz, P.z - sp * u * P.hx + cp * v * P.hz
				local ex, ez = x - Q.x, z - Q.z
				if abs(ex * cq - ez * sq) <= Q.hx + 0.02 and abs(ex * sq + ez * cq) <= Q.hz + 0.02 then
					px += x
					pz += z
					k += 1
				end
			end
		end
	end
	inside(A, ca, sa, B, cb, sb)
	inside(B, cb, sb, A, ca, sa)
	if k == 0 then
		px, pz, k = (A.x + B.x) / 2, (A.z + B.z) / 2, 1
	end
	return best, bx, bz, px / k, pz / k
end

function Vehicle.smash(self: any, o: any, p: vector, nn: vector): boolean
	local a = p - self.pos
	local vn = -dot(cross(self.w, a) + self.v, nn)
	if vn < o.brk then
		return false
	end
	o.barrel.gone = 24
	self:kick(a, nn, 1100 * o.loss * 0.6)
	self:hit(p, nn, max(1.2, o.loss * 1.7), "barrel", o)
	return true
end

function Vehicle.contacts(self: any)
	-- body against ground
	for _, hp in self.hull do
		local q = self:out(hp) + self.pos
		local g = ground(q.x, q.z, q.y + 0.25)
		if q.y < g then
			local nx, ny, nz = normal(q.x, q.z, q.y)
			local nn = vec(nx, ny, nz)
			local dv = self:impulse(q, nn, 0.08, 0.42)
			self.pos += nn * min((g - q.y) * 0.25, 0.04)
			self:hit(q, nn, if dv > 1.2 then dv * 0.7 else 0, "ground")
		end
	end
	if #self.obs == 0 then
		return
	end
	local yaw = self:yaw()
	local c, s, sp = cos(yaw), sin(yaw), self.spec
	local y0 = self.pos.y - sp.hcg + 0.2
	local y1 = y0 + sp.roof - 0.3
	for _, o in self.obs do
		if o.y0 > y1 or o.y1 < y0 or (o.barrel and o.barrel.gone > 0) then
			continue
		end
		if o.box then
			local ax_, az_ = self.pos.x + s * self.hc, self.pos.z + c * self.hc
			local d, nx, nz, px, pz = sat({ x = ax_, z = az_, yaw = yaw, hx = sp.W, hz = self.hz }, o)
			if not d then
				continue
			end
			if o.rail then
				-- slide along rails, never snag on a joint
				local ax, az = cos(o.yaw), -sin(o.yaw)
				local D = (ax_ - o.x) * ax + (az_ - o.z) * az
				local cs, sn = abs(cos(yaw - o.yaw)), abs(sin(yaw - o.yaw))
				d = min(0.5, cs * sp.W + sn * self.hz + o.hx - abs(D))
				if d <= 0 then
					continue
				end
				local g = if D < 0 then -1 else 1
				nx, nz = ax * g, az * g
			end
			local p, nn = vec(px, self.pos.y - 0.05, pz), vec(nx, 0, nz)
			self.pos += nn * (d * 0.6)
			self:hit(p, nn, self:impulse(p, nn, 0.12, if o.rail then 0.12 else 0.4) * (if o.rail then 0.6 else 1), "wall", o)
		else
			local dx, dz = o.x - self.pos.x, o.z - self.pos.z
			local lx, lz = c * dx - s * dz, s * dx + c * dz - self.hc
			local qx, qz = clamp(lx, -sp.W, sp.W), clamp(lz, -self.hz, self.hz)
			local ex, ez = qx - lx, qz - lz
			local d, pen = sqrt(ex * ex + ez * ez), 0
			if d >= o.r then
				continue
			end
			if d < 1e-4 then
				local a, b = sp.W - abs(lx), self.hz - abs(lz)
				if a < b then
					ex, ez, pen = -sign(lx), 0, a + o.r
				else
					ex, ez, pen = 0, -sign(lz), b + o.r
				end
			else
				ex /= d
				ez /= d
				pen = o.r - d
			end
			local nn = vec(c * ex + s * ez, 0, -s * ex + c * ez)
			local wz = qz + self.hc
			local p = vec(self.pos.x + c * qx + s * wz, self.pos.y - 0.08, self.pos.z - s * qx + c * wz)
			if o.brk and self:smash(o, p, nn) then
				continue
			end
			self.pos += nn * (pen * 0.6)
			self:hit(p, nn, self:impulse(p, nn, 0.1, 0.3), "pole", o)
		end
	end
end

-- two cars. Returns how hard they met
function Vehicle.bump(a: any, b: any): number
	local function rect(q: any): Rect
		local y = q:yaw()
		return { x = q.pos.x + sin(y) * q.hc, z = q.pos.z + cos(y) * q.hc, yaw = y, hx = q.spec.W, hz = q.hz }
	end
	local A, B = rect(a), rect(b)
	if (A.x - B.x) ^ 2 + (A.z - B.z) ^ 2 > 30 or abs(a.pos.y - b.pos.y) > 1.3 then
		return 0
	end
	local d, nx, nz, px, pz = sat(A, B)
	if not d then
		return 0
	end
	local p, nn = vec(px, (a.pos.y + b.pos.y) / 2, pz), vec(nx, 0, nz)
	a.pos += nn * (d * 0.45)
	b.pos -= nn * (d * 0.45)
	local dv = a:impulse(p, nn, 0.15, 0.3, b)
	a:hit(p, nn, dv * 0.6, "car")
	b:hit(p, -nn, dv * 0.6, "car")
	return dv
end

return Vehicle
