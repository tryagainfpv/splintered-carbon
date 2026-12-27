-- The firing range: one lesson at a time. Each waits until the driver has actually done the thing.
local Maps = require(script.Parent.Maps) :: any
local R = Maps.range
local X = 420
local HIDE = 1e9
local function rand(a: number, b: number): number
	return a + math.random() * (b - a)
end
local Tut: any = {}
Tut.__index = Tut
-- keys: an action, and what it is called. The screen turns the action into the right button
Tut.LESSONS = {
	{ t = "Drive", s = "Go through the three gates.", c = { { "gas", "Gas" }, { "steer", "Steer" } }, n = 3 },
	{ t = "Brake", s = "Stop inside the yellow box. Keep holding the brake to reverse.", c = { { "brake", "Brake and reverse" } } },
	{ t = "Handbrake", s = "Get some speed, then steer and hold the handbrake to swing the tail around. The cone is good practice.", c = { { "steer", "Steer" }, { "hand", "Handbrake" } }, bar = true },
	{ t = "Pick up a weapon", s = "Drive over the glowing pickup. Every weapon in the plant is collected like this.", c = {} },
	{ t = "Machine guns", s = "Point your car at the target and hold the trigger. The guns never run out, but they overheat if you hold it too long.", c = { { "gun", "Machine guns" } } },
	{ t = "Special weapons", s = "You picked up heat seekers. Face the next target until the crosshair turns yellow, then fire.", c = { { "fire", "Fire weapon" } } },
	{ t = "Switch weapons", s = "You now carry three weapons. Switch until the Rail gun is showing.", c = { { "next", "Switch weapon" } }, s2 = "It takes a moment to charge, so line up the target and fire.", c2 = { { "fire", "Fire the Rail gun" } } },
	{ t = "Boost", s = "Drive and hold boost. The blue bar is how much you have left, and it refills by itself.", c = { { "gas", "Gas" }, { "turbo", "Boost" } }, bar = true },
	{ t = "Special attack", s = "", c = { { "sp", "Special attack" } } },
}
function Tut.new(G: any, hooks: any): any
	local self: any = setmetatable({ G = G, h = hooks, home = { X, -78, 0 }, i = 0, done = false, wait = 0, pads = {}, n = 0, sub = false, acc = 0, mark = nil }, Tut)
	for i, p in R.pads do
		self.pads[i] = { i = i, k = p[1], x = p[2], z = p[3], y = 0, back = HIDE, s = 1, ns = 0, nk = "", ch = -9 }
	end
	return self
end
function Tut.start(self: any)
	local G = self.G
	G:put(G.me, X, -78, 0)
	G.me.am.seek = 0
	self:go(1)
end
function Tut.target(self: any, id: number, x: number, z: number, hp: number, car: string): any
	return self.G:target(id, "Target", car, X + x, z, rand(0.4, 2.6), hp)
end
function Tut.go(self: any, i: number)
	local m = self.G.me
	self.i, self.n, self.sub, self.acc, self.wait = i, 0, false, 0, 0
	if i > #Tut.LESSONS then
		self:free(true)
		return
	end
	self.pads[1].back = if i == 4 then 0 else HIDE
	if i == 5 then
		self.aim = self:target(11, 0, 44, 34, "warhorse")
	elseif i == 6 then
		self.aim = self:target(12, 9, 60, 10, "tensile")
		m.am.seek = math.max(3, m.am.seek)
		m.sel = "seek"
	elseif i == 7 then
		self.aim = self:target(13, -8, 68, 30, "frostbite")
		m.am.seek, m.am.fire, m.am.rail, m.sel = 3, 5, 3, "seek"
	elseif i == 8 then
		m.tb = 1
	elseif i == 9 then
		m.sp = 1
		self:target(11, -6, 40, 40, "warhorse")
		self:target(12, 7, 48, 40, "tensile")
		self:target(13, 0, 60, 40, "lastfare")
	end
	self.h.show(self)
end
function Tut.lesson(self: any): any
	local L = Tut.LESSONS[self.i]
	if not L then
		return nil
	end
	local o = table.clone(L)
	if self.sub and L.s2 then
		o.s, o.c = L.s2, L.c2
	end
	if self.i == 9 then
		local c = self.G.me.spec
		o.s = "Your " .. c.name .. " has " .. c.special .. ". " .. c.tell .. " The yellow-green bar shows when it is ready."
	end
	return o
end
-- everything is open: all the weapons, and targets that come back
function Tut.free(self: any, first: boolean)
	self.done, self.i, self.mark = true, #Tut.LESSONS + 1, nil
	for _, p in self.pads do
		p.back = 0
	end
	self:target(11, -10, 42, 90, "warhorse")
	self:target(12, 9, 56, 90, "tensile")
	self:target(13, 0, 70, 90, "lastfare")
	self.G.me.sp = 1
	self.h.show(self)
	if first then
		self.h.done()
	end
end
function Tut.pass(self: any)
	if self.wait <= 0 then
		self.wait, self.mark = 1.1, nil
		self.h.pass()
	end
end
function Tut.step(self: any, dt: number)
	local G = self.G
	local m = G.me
	local b = m.b
	local p, am = b.p, m.am
	m.hp = m.max
	if m.dead then
		return
	end
	if self.done then
		for _, f in G:list() do
			if f.dummy and f.dead then
				f.tt = (f.tt or 0) + dt
				if f.tt > 3 then
					f.tt = 0
					G:put(f, X + rand(-16, 16), rand(36, 74), rand(0, 6))
					f.hp = f.max
				end
			end
		end
		m.sp = math.min(1, m.sp + dt / 6)
		return
	end
	if self.wait > 0 then
		self.wait -= dt
		if self.wait <= 0 then
			self:go(self.i + 1)
		end
		return
	end
	local i, h = self.i, self.h
	if i < 9 then
		m.sp = 0
	end
	if i < 4 then
		for k in am do
			am[k] = 0
		end
	end
	local function at(x: number, z: number, y: number)
		self.mark = vector.create(x, y, z)
	end
	if i == 1 then
		local g = R.gates[self.n + 1]
		at(g[1], g[2], 7.4)
		if math.abs(p.z - g[2]) < 2.2 and math.abs(p.x - g[1]) < 4.4 then
			self.n += 1
			h.tick(self)
			if self.n >= 3 then
				self:pass()
			end
		end
	elseif i == 2 then
		at(R.box[1], R.box[2], 6)
		self.acc = if math.abs(p.x - R.box[1]) < 5 and math.abs(p.z - R.box[2]) < 4.6 and math.abs(b:vf()) < 0.7 then self.acc + dt else 0
		if self.acc > 0.35 then
			self:pass()
		end
	elseif i == 3 then
		self.mark = nil
		if b.ctl.hand > 0.5 and b:grounded() and (math.abs(vector.dot(b.l, b.v)) > 2.2 or math.abs(b.w.y) > 1.1) and vector.magnitude(b.v) > 3.5 then
			self.acc += dt
		end
		h.bar(self.acc / 0.6)
		if self.acc > 0.6 then
			self:pass()
		end
	elseif i == 4 then
		at(self.pads[1].x, self.pads[1].z, 5.4)
		if am.seek > 0 then
			self:pass()
		end
	elseif i == 5 or i == 6 then
		at(self.aim.b.p.x, self.aim.b.p.z, 5.4)
		if i == 6 and am.seek < 1 and m.cool <= 0 then
			am.seek = 2
		end
		if self.aim.dead then
			self:pass()
		end
	elseif i == 7 then
		at(self.aim.b.p.x, self.aim.b.p.z, 5.4)
		if not self.sub and m.sel == "rail" then
			self.sub = true
			h.tick(self)
			h.show(self)
		end
		if am.rail < 1 then
			am.rail = 2
		end
		if self.aim.dead then
			if self.sub then
				self:pass()
			else
				self.aim = self:target(13, -8, 68, 30, "frostbite")
			end
		end
	elseif i == 8 then
		self.mark = nil
		if b.turbo and b:vf() > 6 then
			self.acc += dt
		end
		h.bar(self.acc / 1.2)
		if self.acc > 1.2 then
			self:pass()
		end
	elseif i == 9 then
		self.mark = nil
		if m.sp < 0.5 then
			self:pass()
		else
			m.sp = 1
		end
	end
end
return Tut
