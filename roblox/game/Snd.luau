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

function Snd.new(parent: any): any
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
	return setmetatable({ post = post, flat = parent, idle = {}, live = {}, cars = {}, loops = {}, last = {}, t = 0 }, Snd)
end
-- a sound of its own on a file. at: it has a place in the world
local function make(self: any, name: string, loop: boolean, at: boolean): any
	local q = LIST[name]
	local id = q and FILE[q[1]]
	if not id or id == "" then
		return nil
	end
	local s: any = Instance.new("Sound")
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
	if p then
		local D = mag(p - Snd.ear)
		v /= 1 + D * 0.045 + D * D * 0.0006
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
	o.s.Volume, o.s.PlaybackSpeed, o.s.TimePosition = v, k, q[2]
	o.s:Play()
	o.key, o.ends = key, self.t + min(q[3] / k + 0.03, len or 99)
	table.insert(self.live, o)
end
-- a sound that goes on and on: made at first need, and only turned up and down after that
-- While the file of loops is missing (sc_loops), fire, acid and turbos are made of short sounds that run into one another:
-- which sound, how loud, how fast, how often and how long
local GRAIN: any = { flame = { "lift", 0.17, 0.8, 0.22, 0.95 }, jet = { "lift", 0.2, 1.35, 0.16, 0.7 }, spray = { "whoosh", 0.24, 1.35, 0.15, 0.6 } }
local function hum(self: any, name: string, v: number, rate: number?, p: vector?)
	local o = self.loops[name]
	local g = GRAIN[name]
	if g and o == false then
		if v > 0.05 and self.t >= (g.at or 0) then
			g.at = self.t + g[4] * (0.8 + math.random() * 0.4)
			self:play(g[1], nil, g[2] * v, g[3] * (0.93 + math.random() * 0.14), g[5])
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
			w = sqrt(w) * sqrt(if o.w == "on" then E.load else 1 - E.load) * near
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
	hum(self, "skid", sq, sr)
	hum(self, "wind", wind, 1)
	hum(self, "rotor", if rotor then 1 / (1 + (mag(rotor - Snd.ear) / 42) ^ 2) else 0, 1, rotor or Snd.ear)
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
