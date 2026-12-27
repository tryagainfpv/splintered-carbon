-- Plays whatever has a number in Sounds. Places are in metres; the ear is the camera
local Ids = require(script.Parent.Sounds) :: any
local Specs = require(script.Parent.CarSpecs) :: any
local mag, clamp, sqrt = vector.magnitude, math.clamp, math.sqrt
local Snd: any = { ear = vector.create(0, 0, 0), vol = 0.8, eng = 1, fx = 1, live = 0 }
Snd.__index = Snd
local ENG = { 1000, 2400, 4300, 6600 }
function Snd.new(parent: any): any
	return setmetatable({ parent = parent, pool = {}, cars = {} }, Snd)
end
local function make(self: any, name: string, loop: boolean): any
	local id = Ids[name]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = if string.find(id, "rbx") then id else "rbxassetid://" .. id
	s.Looped, s.Volume, s.Parent = loop, 0, self.parent
	return s
end
function Snd.play(self: any, name: string, p: vector?, vol: number, rate: number)
	if not Ids[name] or Ids[name] == "" then
		return
	end
	local v = vol * Snd.vol * Snd.fx
	if p then
		local D = mag(p - Snd.ear)
		v /= 1 + D * 0.045 + D * D * 0.0006
	end
	if v < 0.012 or Snd.live > 40 then
		return
	end
	local L = self.pool[name] or {}
	self.pool[name] = L
	local s = table.remove(L)
	if not s then
		s = make(self, name, false)
		s.Ended:Connect(function()
			Snd.live -= 1
			table.insert(L, s)
		end)
	end
	Snd.live += 1
	s.Volume = v
	s.PlaybackSpeed = rate * (0.94 + math.random() * 0.12)
	s:Play()
end
-- the engines of the player and the two nearest: four recordings each, blended by the revs
function Snd.engines(self: any, list: { any })
	for i = 1, 3 do
		local q = list[i]
		local E = self.cars[i] or { v = "", s = {} }
		self.cars[i] = E
		local voice = if q then Specs[q.car].voice else E.v
		if voice ~= E.v then
			for _, s in E.s do
				s:Destroy()
			end
			E.v, E.s = voice, {}
			for k = 1, 4 do
				local s = make(self, "eng_" .. voice .. "_" .. k, true)
				if s then
					E.s[k] = s
					s:Play()
				end
			end
		end
		for k, s in E.s do
			if not q then
				s.Volume = 0
				continue
			end
			local rpm = q.b.rpm
			local lo, hi = ENG[k - 1], ENG[k + 1]
			local w = if rpm <= ENG[k] then (if lo then clamp((rpm - lo) / (ENG[k] - lo), 0, 1) else 1) else (if hi then clamp((hi - rpm) / (hi - ENG[k]), 0, 1) else 1)
			local D = if i == 1 then 0 else mag(q.b.p - Snd.ear)
			s.Volume = sqrt(w) * (0.22 + 0.45 * (q.b.thr or 0.5)) / (1 + D * 0.1 + D * D * 0.0009) * Snd.vol * Snd.eng
			s.PlaybackSpeed = clamp(rpm / ENG[k], 0.5, 1.9)
		end
	end
end
return Snd
