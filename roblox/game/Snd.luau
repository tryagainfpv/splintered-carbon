--!native
--!optimize 2
-- Plays the sounds listed in Sounds. Places are in metres; the ear is the camera. How loud something is at a distance is worked out here,
-- and Roblox is only told where it is, so that it comes from the right side
local Data = require(script.Parent.Sounds) :: any
local Specs = require(script.Parent.CarSpecs) :: any
local mag, dot, clamp, sqrt, max, min, abs = vector.magnitude, vector.dot, math.clamp, math.sqrt, math.max, math.min, math.abs
local S = 3.5
local FILE, LIST = Data.FILE, Data.LIST
local Snd: any = { ear = vector.create(0, 0, 0), vol = 0.8, eng = 1, fx = 1 }
Snd.__index = Snd

-- a group of sounds with effects on it. effects: { class, { property = value } }
local function group(name: string, up: any, effects: { any }): (any, any)
	local g: any = Instance.new("SoundGroup")
	g.Name, g.Volume = name, 1
	local first: any = nil
	for i, q in effects do
		local e: any = Instance.new(q[1])
		for k, v in q[2] do
			e[k] = v
		end
		e.Priority, e.Parent = i, g
		first = first or e
	end
	g.Parent = up
	return g, first
end
local function dull(low: number, mid: number, high: number): any
	return { "EqualizerSoundEffect", { LowGain = low, MidGain = mid, HighGain = high } }
end
local function room(wet: number): any
	return { "ReverbSoundEffect", { DecayTime = 0.9, Density = 1, Diffusion = 1, DryLevel = 0, WetLevel = wet } }
end
function Snd.new(parent: any): any
	-- The mix: everything through one compressor, so that a blast pushes the engines down for a moment. What is far off is duller
	local all = group("Splintered Carbon", game:GetService("SoundService"), { { "CompressorSoundEffect", { Threshold = -14, Ratio = 5, Attack = 0.004, Release = 0.18, GainMakeup = 2 } } })
	local near = group("Near", all, { room(-26) })
	local mid = group("Middle", all, { dull(0, -2, -9), room(-20) })
	local far = group("Far", all, { dull(2, -8, -26), room(-15) })
	local engine = group("Engine", all, { room(-22) })
	local others = {}
	for i = 2, 3 do
		local g, e = group("Engine " .. i, all, { dull(0, 0, 0), room(-20) })
		others[i] = { g = g, e = e }
	end
	-- everything with a place hangs on one part that cannot be seen
	local post: any = Instance.new("Part")
	post.Name, post.Anchored, post.CanCollide, post.CanQuery, post.CanTouch, post.Transparency, post.Size, post.CFrame, post.Parent = "Sound", true, false, false, false, 1, Vector3.new(1, 1, 1), CFrame.new(), parent
	-- fetch the files while the game loads, so that the first shot is heard
	task.spawn(function()
		local ids = {}
		for _, id in FILE do
			if id ~= "" then
				-- (it has to be given sounds: a bare number is taken for a picture)
				local q: any = Instance.new("Sound")
				q.SoundId = "rbxassetid://" .. id
				table.insert(ids, q)
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(ids, function(id, how)
				if how ~= Enum.AssetFetchStatus.Success then
					warn("Sound not available:", id, how.Name)
				end
			end)
		end)
	end)
	return setmetatable({ near = near, mid = mid, far = far, engine = engine, others = others, post = post, flat = parent, idle = {}, live = {}, cars = {}, loops = {}, last = {}, t = 0 }, Snd)
end
-- a sound of its own on a file. at: it has a place in the world
local function make(self: any, name: string, loop: boolean, at: boolean): any
	local q = LIST[name]
	local id = q and FILE[q[1]]
	if not id or id == "" then
		return nil
	end
	local s: any = Instance.new("Sound")
	s.SoundGroup = self.near
	s.SoundId, s.Volume, s.Looped = "rbxassetid://" .. id, 0, loop
	if loop then
		s.PlaybackRegionsEnabled = true
		s.LoopRegion = NumberRange.new(q[2], q[2] + q[3])
		s.PlaybackRegion = NumberRange.new(q[2], q[2] + q[3])
	end
	local a: any = nil
	if at then
		a = Instance.new("Attachment")
		a.Parent = self.post
		s.RollOffMinDistance, s.RollOffMaxDistance = 90000, 100000
		s.Parent = a
	else
		s.Parent = self.flat
	end
	return { s = s, a = a, q = q, name = name }
end
function Snd.play(self: any, name: string, p: vector?, vol: number, rate: number, len: number?)
	local q = LIST[name]
	if not q or FILE[q[1]] == "" then
		return
	end
	local v = vol * Snd.vol * Snd.fx * q[4]
	local where = self.near
	if p then
		local D = mag(p - Snd.ear)
		v /= 1 + D * 0.045 + D * D * 0.0006
		where = if D < 22 then self.near elseif D < 60 then self.mid else self.far
	end
	-- not what can hardly be heard, nor the same thing five times at once
	if v < 0.01 or #self.live > 44 or self.t - (self.last[name] or -1) < 0.018 then
		return
	end
	self.last[name] = self.t
	local key = if p then name .. "@" else name
	local L = self.idle[key]
	if not L then
		L = {}
		self.idle[key] = L
	end
	local o = table.remove(L) or make(self, name, false, p ~= nil)
	if not o then
		return
	end
	local k = rate * (if name == "beep" or name == "tone" then 1 else 0.94 + math.random() * 0.12)
	if p then
		o.a.WorldPosition = p * S
	end
	o.s.SoundGroup, o.s.Volume, o.s.PlaybackSpeed, o.s.TimePosition = where, v, k, q[2]
	o.s:Play()
	o.key, o.ends = key, self.t + min(q[3] / k + 0.03, len or 99)
	table.insert(self.live, o)
end
-- a sound that goes on and on: made at first need, and only turned up and down after that
-- While the file of loops is missing (sc_loops), fire, acid and turbos are made of short sounds that run into one another:
-- which sound, how loud, how fast, how often and how long
local GRAIN: any = { flame = { "lift", 0.17, 0.8, 0.22, 0.95 }, jet = { "lift", 0.2, 1.35, 0.16, 0.7 }, spray = { "whoosh", 0.24, 1.35, 0.15, 0.6 }, wind = { "whoosh", 0.33, 0.35, 1.1, 4.5 }, rotor = { "pop", 0.5, 0.85, 0.118, 0.3 } }
local function hum(self: any, name: string, v: number, rate: number?, p: vector?)
	local o = self.loops[name]
	local g = GRAIN[name]
	if g and o == false then
		if v > 0.05 and self.t >= (g.at or 0) then
			g.at = self.t + g[4] * (if name == "rotor" then 1 else 0.8 + math.random() * 0.4)
			self:play(g[1], nil, g[2] * v, g[3] * (if name == "rotor" then 1 else 0.93 + math.random() * 0.14), g[5])
		end
		return
	end
	if o == nil then
		if v < 0.005 then
			return
		end
		o = make(self, name, true, p ~= nil) or false
		self.loops[name] = o
		if o then
			o.v = 0
		end
	end
	if not o then
		return
	end
	o.v += (v - o.v) * 0.25
	if o.v < 0.004 then
		if o.on then
			o.on = false
			o.s:Stop()
		end
		return
	end
	if not o.on then
		o.on = true
		o.s.TimePosition = o.q[2]
		o.s:Play()
	end
	o.s.Volume, o.s.PlaybackSpeed = o.v * o.q[4] * Snd.vol * Snd.fx, rate or 1
	if p then
		o.a.WorldPosition = p * S
	end
end
-- Tyres that sing: five patches of tread, each a steady note near a kilohertz (a fifth of a second of the lock tone, which fits its own end
-- exactly), wandering and letting go many times a second. Under them, rubber dragging. v: how hard, k: how high
local PATCH = { { -0.035, 0.95 }, { -0.004, 1 }, { 0.055, 0.85 }, { 0.125, 0.75 }, { 0.5, 0.45 } }
local function squeal(self: any, v: number, k: number)
	local L = self.sing
	if not L then
		if v < 0.02 then
			return
		end
		L = {}
		for i, q in PATCH do
			local o = make(self, "tone", false, false)
			if o then
				local a = o.q[2] + 0.03
				o.s.PlaybackRegionsEnabled, o.s.Looped = true, true
				o.s.LoopRegion, o.s.PlaybackRegion = NumberRange.new(a, a + 0.2), NumberRange.new(a, a + 0.2)
				o.s.SoundGroup, o.s.TimePosition = self.engine, a + 0.035 * i
				o.w, o.a, o.g = 0, 0.6, 0
				table.insert(L, o)
			end
		end
		self.sing, self.singV = L, 0
	end
	self.singV += (v - self.singV) * (if v > self.singV then 0.35 else 0.16)
	local on = self.singV > 0.01
	if on ~= self.singing then
		self.singing = on
		for _, o in L do
			if on then
				o.s:Play()
			else
				o.s:Stop()
			end
		end
	end
	if not on then
		return
	end
	for i, o in L do
		o.w += -o.w * 0.1 + (math.random() + math.random() - 1) * 0.026
		o.a = if math.random() < 0.12 then 0.1 else 0.3 + math.random()
		o.g += (o.a * PATCH[i][2] - o.g) * 0.6
		o.s.Volume = 0.075 * o.g * self.singV * Snd.vol * Snd.fx
		o.s.PlaybackSpeed = 0.6 * k * (1 + PATCH[i][1] + o.w + (math.random() - 0.5) * 0.05)
	end
	if self.t >= (self.dragT or 0) then
		self.dragT = self.t + 0.11
		self:play("whoosh", nil, 0.035 * self.singV, 0.8, 0.5)
	end
end
-- the revs of a car that somebody else drives, from its speed
local function revs(f: any): (number, number)
	local b, z = f.b, f.spec
	if not b.kin then
		return b.rpm, b.thr or 0
	end
	local w = mag(b.v) / z.R * z.fin * 9.549
	local g = 1
	while g < #z.gears and w * z.gears[g] > z.red * 0.88 do
		g += 1
	end
	return max(1000, w * z.gears[g]), 0.8
end
-- once a frame. list: whose engines can be heard, mine first if I am driving. air: how near a helicopter is. wind: how hard it blows
function Snd.step(self: any, dt: number, list: { any }, me: any, all: { any }, F: any, rotor: vector?, wind: number)
	self.t += dt
	for i = #self.live, 1, -1 do
		local o = self.live[i]
		if self.t >= o.ends then
			o.s:Stop()
			self.live[i] = self.live[#self.live]
			self.live[#self.live] = nil
			table.insert(self.idle[o.key], o)
		end
	end
	for i = 1, 3 do
		local f = list[i]
		local E = self.cars[i]
		if not E then
			E = { v = "", s = {}, load = 0 }
			self.cars[i] = E
		end
		local voice = if f then Specs[f.car].voice else E.v
		local mine = f ~= nil and f == me
		if voice ~= E.v or f and mine ~= E.mine then
			for _, o in E.s do
				o.s:Destroy()
				if o.a then
					o.a:Destroy()
				end
			end
			E.v, E.mine, E.s = voice, mine, {}
			for k = 1, 4 do
				for _, w in { "on", "off" } do
					local o = make(self, "eng_" .. voice .. "_" .. k .. w, true, not mine)
					if o then
						o.k, o.w, o.v = k, w, 0
						o.s.SoundGroup = if i == 1 then self.engine else self.others[i].g
						o.s.TimePosition = o.q[2]
						o.s:Play()
						table.insert(E.s, o)
					end
				end
			end
		end
		if #E.s == 0 then
			continue
		end
		local rpm, thr, near, pitch = 1000, 0, 0, 1
		if f then
			rpm, thr = revs(f)
			local d = f.b.p - Snd.ear
			local D = mag(d)
			near = if mine then 1 else 1.1 / (1 + D * 0.1 + D * D * 0.0009)
			if not mine and D > 1 then
				-- higher as it comes, lower as it goes
				local v = f.b.v - (if me then me.b.v else vector.zero)
				pitch = clamp(343 / (343 + dot(v, d / D)), 0.8, 1.25)
			end
		end
		-- a gear change cuts the spark for a moment, and at the red line it is cut sixteen times a second
		local b = if f and not f.b.kin then f.b else nil
		local cut = 1
		if b and (b.shiftT > 0 or rpm > Specs[f.car].red * 0.985 and self.t * 16 % 1 < 0.5) then
			thr, cut = 0, 0.6
		end
		-- off the pedal at high revs, what is left of the fuel goes off in the hot pipe
		if mine and f then
			if E.load > 0.7 then
				E.hot = min((E.hot or 0) + dt, 1)
			elseif thr < 0.1 and (E.hot or 0) > 0.35 and rpm > Specs[f.car].red * 0.45 then
				E.hot, E.pops, E.popT = 0, if b and b.shiftT > 0 then 1 else math.random(2, 5), self.t + 0.05
			end
			if (E.pops or 0) > 0 and self.t >= E.popT then
				E.pops -= 1
				E.popT = self.t + 0.05 + math.random() * 0.13
				self:play("pop", nil, 0.09 + math.random() * 0.1, 1.5 + math.random() * 0.7, 0.3)
			end
		elseif f and i > 1 then
			local e, D = self.others[i].e, mag(f.b.p - Snd.ear)
			e.HighGain, e.MidGain = -min(30, D * 0.35), -min(12, D * 0.1)
		end
		E.load += (thr - E.load) * (1 - math.exp(-dt / 0.03))
		-- between the two recordings nearest to these revs, and between foot down and foot up
		for _, o in E.s do
			local r = o.q[5]
			local lo, hi
			for _, x in E.s do
				if x.w == o.w then
					if x.k == o.k - 1 then
						lo = x.q[5]
					elseif x.k == o.k + 1 then
						hi = x.q[5]
					end
				end
			end
			local w = if rpm <= r then (if lo then clamp((rpm - lo) / (r - lo), 0, 1) else 1) else (if hi then clamp((hi - rpm) / (hi - r), 0, 1) else 1)
			w = sqrt(w) * sqrt(if o.w == "on" then E.load else 1 - E.load) * near * cut
			o.v += (w - o.v) * (1 - math.exp(-dt / 0.04))
			o.s.Volume = if o.v < 0.004 then 0 else o.v * o.q[4] * Snd.vol * Snd.eng * 1.15
			o.s.PlaybackSpeed = clamp(rpm / r, 0.45, 2.1) * pitch
			if o.a and f then
				o.a.WorldPosition = f.b.p * S
			end
		end
	end
	-- fire, acid and turbos: the nearest of each
	local fire, acid, jet = 0, 0, 0
	for _, f in all do
		if not f.dead then
			local n = 1 / (1 + mag(f.b.p - Snd.ear) * 0.1)
			if bit32.btest(f.fl, F.flame) then
				fire = max(fire, n)
			end
			if bit32.btest(f.fl, F.acid) then
				acid = max(acid, n)
			end
			if f.b.turbo or bit32.btest(f.fl, F.ram) then
				jet = max(jet, n)
			end
		end
	end
	hum(self, "flame", fire)
	hum(self, "spray", acid)
	hum(self, "jet", jet)
	-- my tyres
	local sq, sr = 0, 1
	if me and not me.dead and me.b:grounded() then
		local b = me.b
		local side, sp = abs(dot(b.l, b.v)), mag(b.v)
		sq = clamp((side - 2.4) / 6, 0, 1)
		if b.ctl.hand > 0.5 and sp > 5 then
			sq = max(sq, clamp(sp / 16, 0, 0.9))
		end
		sr = 0.9 + clamp(side / 60, 0, 0.18)
	end
	squeal(self, sq, sr)
	hum(self, "wind", wind, 1)
	hum(self, "rotor", if rotor then 1 / (1 + (mag(rotor - Snd.ear) / 42) ^ 2) else 0, 1, nil)
end
-- for testing in Studio: what can be heard now, and how loud Roblox says it is
function Snd.report(self: any)
	for _, o in self.post.Parent:GetDescendants() do
		if o:IsA("Sound") and o.Playing and o.Volume > 0.005 then
			print(string.format("sound %s from %.1f volume %.2f speed %.2f loudness %d loaded %s at %.2f of %.1f", o.SoundId, o.PlaybackRegion.Min, o.Volume, o.PlaybackSpeed, o.PlaybackLoudness, tostring(o.IsLoaded), o.TimePosition, o.TimeLength))
		end
	end
end
return Snd
