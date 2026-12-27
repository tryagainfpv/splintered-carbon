--!native
--!optimize 2
-- The server: one fight for up to eight, bots in the empty seats. It moves the bots, keeps score, lays out pickups, runs the clock,
-- and passes on what the players' machines tell each other, after checking that they speak only for themselves.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Store = game:GetService("ServerStorage")
local SC = game:GetService("ReplicatedStorage"):WaitForChild("SplinteredCarbon")
local Rules = require(SC:WaitForChild("Rules") :: any) :: any
local Arena = require(SC:WaitForChild("Arena") :: any) :: any
local Wire = require(SC:WaitForChild("Wire") :: any) :: any
local Specs = require(SC:WaitForChild("CarSpecs") :: any) :: any
local Garage = require(script.Parent:WaitForChild("Garage") :: any) :: any
local Say: RemoteEvent, Move: UnreliableRemoteEvent = SC:WaitForChild("Say") :: any, SC:WaitForChild("Move") :: any
Players.CharacterAutoLoads = false

-- an arena is only sent to the players once it is needed
local shelf, ready = Store:WaitForChild("Arenas"), SC:WaitForChild("Arenas")
local function serve(key: string)
	if not ready:FindFirstChild(key) then
		local a = shelf:FindFirstChild(key)
		if a then
			a:Clone().Parent = ready
		end
	end
end
serve("range")

type Seat = { player: Player, f: any, jav: any, n: number, hurt: number, at: number, ready: boolean? }
local seats: { [Player]: Seat } = {}
local order: { Player } = {}
local out: { any } = {}
local G: any
-- to everybody whose game is up and listening
local function tell(...: any)
	for p, s in seats do
		if s.ready then
			Say:FireClient(p, ...)
		end
	end
end
local function captain(): Player?
	for _, p in order do
		if seats[p] and seats[p].f then
			return p
		end
	end
	return nil
end
G = Rules.new({
	host = true,
	online = true,
	send = function(k: string, ...: any)
		if k == "m" then
			local m = (...) :: any
			local c = captain()
			m.cap = if c then c.UserId else 0
			serve(m.mp)
			if m.nx then
				serve(m.nx)
			end
			tell("m", m)
		elseif k == "h" then
			-- a bot hit somebody: only that player needs to hear it
			for _, h in (...) :: any do
				for p, s in seats do
					if s.f and s.f.id == h[1] then
						Say:FireClient(p, "E", { { "h", { h } } })
					end
				end
			end
		else
			table.insert(out, { k, ... })
		end
	end,
})
G.mp = 1
G:begin()

local function leave(p: Player)
	local s = seats[p]
	if s and s.f then
		G:kick(s.f)
		s.f = nil
		G:roster()
		G:tell(true)
	end
end
local function sit(p: Player, car: string)
	local s = seats[p]
	if not s or not Specs[car] or not Garage.owns(p, car) then
		return
	end
	if s.f then
		G:kick(s.f)
		s.f = nil
	end
	local n, id = 0, 0
	for _, q in seats do
		if q.f then
			n += 1
		end
	end
	for i = 1, Rules.MAX do
		if not G.f[i] then
			id = i
			break
		end
	end
	if id == 0 then
		for _, f in G:list() do
			if f.bot then
				id = f.id
				G:kick(f)
				break
			end
		end
	end
	if id == 0 then
		return
	end
	s.f = G:fighter(id, string.sub(p.DisplayName, 1, 16), car, { user = p.UserId })
	G.sc[id], G.tm[id] = nil, nil
	Say:FireClient(p, "you", id)
	G:roster()
	G:tell(true)
end
local function setting(o: any)
	if type(o) ~= "table" then
		return
	end
	if type(o.at) == "number" and o.at >= 0 and o.at <= #Arena.KEYS then
		G.mp = math.floor(o.at)
	end
	if o.md == 0 or o.md == 1 then
		G.mode = o.md
	end
	if type(o.lv) == "number" and Rules.LEVELS[o.lv] then
		G.lv = o.lv
	end
	if type(o.bots) == "boolean" then
		G.bots = o.bots
	end
end

local function finite(v: any, most: number?): boolean
	local top = most or 2000
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < top and math.abs(v.Y) < top and math.abs(v.Z) < top
end
-- what each kind of news must look like: n a number, v a place or direction, s a word
local SHAPE = { k = "nnsn", s = "nnvvv", n = "nsv", q = "s", x = "n", g = "nn", sl = "vv", c = "n", r = "nvv", o = "nnvv", jl = "n", jx = "nv", u = "nnnn" }
local function proper(e: any): boolean
	if type(e) ~= "table" or type(e[1]) ~= "string" then
		return false
	end
	local want = SHAPE[e[1]]
	if not want then
		return false
	end
	for i = 1, #want do
		local v, c = e[i + 1], string.sub(want, i, i)
		if c == "n" and (type(v) ~= "number" or v ~= v or math.abs(v) > 1e5) or c == "v" and not finite(v) or c == "s" and (type(v) ~= "string" or #v > 12) then
			return false
		end
	end
	return true
end
local function news(p: Player, s: Seat, list: any)
	if type(list) ~= "table" or not s.f then
		return
	end
	local mine = s.f
	local pass = {}
	local function own(f: any): boolean
		return f == mine
	end
	for i, e in list do
		s.n += 1
		if s.n > 90 or type(i) ~= "number" then
			break
		end
		if type(e) == "table" and e[1] == "h" and type(e[2]) == "table" then
			for _, h in e[2] do
				if type(h) ~= "table" or type(h[1]) ~= "number" or h[2] ~= mine.id or type(h[3]) ~= "string" or #h[3] > 10 or type(h[4]) ~= "number" or h[4] ~= h[4] or not finite(h[5], 1e6) then
					continue
				end
				-- no weapon does more than this in a second
				local d = math.clamp(h[4], 0, 130)
				s.hurt += d
				if s.hurt > 420 then
					continue
				end
				local t = G.f[h[1]]
				if t and t ~= mine and t.bot then
					G:hear(own, "h", { { h[1], h[2], h[3], d, h[5] } })
				elseif t and t ~= mine then
					for q, x in seats do
						if x.f == t then
							Say:FireClient(q, "E", { { "h", { { h[1], h[2], h[3], d, h[5] } } } })
						end
					end
				end
			end
		elseif proper(e) then
			local k = e[1]
			if k == "g" then
				local pad = Arena.pads[e[2]]
				if pad and e[3] == mine.id and pad.back <= 0 and vector.magnitude(vector.create(pad.x, pad.y, pad.z) - mine.b.p) < 14 then
					local nk, ns = G:draw(pad)
					G:take(pad, mine, nk, ns)
					table.insert(out, { "g", pad.i, mine.id, nk, ns })
				end
			elseif k == "q" or k == "x" or k == "sl" or e[2] == mine.id then
				G:hear(own, table.unpack(e))
				table.insert(pass, e)
			end
		end
	end
	if #pass > 0 then
		for q in seats do
			if q ~= p then
				Say:FireClient(q, "E", pass)
			end
		end
	end
end
Say.OnServerEvent:Connect(function(p: Player, k: any, a: any, b: any)
	local s = seats[p]
	if not s then
		return
	end
	if k == "E" then
		news(p, s, a)
	elseif k == "hello" then
		s.ready = true
		Say:FireClient(p, "garage", Garage.list(p, Rules.ORDER))
		G:tell(true)
	elseif k == "enter" and type(a) == "string" then
		local first = captain() == nil
		if first then
			setting(b)
		end
		sit(p, a)
		if first then
			G:begin()
		end
	elseif k == "leave" then
		leave(p)
	elseif k == "set" and captain() == p then
		local mp, md = G.mp, G.mode
		setting(a)
		if G.mode ~= md or (G.mp ~= mp and G.mp ~= 0 and Arena.KEYS[G.mp] ~= Arena.map) then
			G:begin()
		else
			G:roster()
			G:tell(true)
		end
	end
end)
Move.OnServerEvent:Connect(function(p: Player, b: any, jav: any)
	local s = seats[p]
	if s and s.f then
		Wire.read(b, function(id: number, x: any, t: number)
			if id == s.f.id then
				x.hp = math.min(x.hp, s.f.max)
				G:state(s.f, x, t)
			end
		end)
		s.jav = if type(jav) == "table" and finite(jav[1]) and finite(jav[2]) then { s.f.id, jav[1], jav[2] } else nil
	end
end)
local function join(p: Player)
	if not seats[p] then
		seats[p] = { player = p, f = nil, jav = nil, n = 0, hurt = 0, at = 0 }
		table.insert(order, p)
	end
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	join(p)
end
Players.PlayerRemoving:Connect(function(p: Player)
	leave(p)
	seats[p] = nil
	local i = table.find(order, p)
	if i then
		table.remove(order, i)
	end
end)
Garage.start(function(p: Player)
	Say:FireClient(p, "garage", Garage.list(p, Rules.ORDER))
end)

local move, sec = 0, 0
Run.Heartbeat:Connect(function(dt: number)
	if #order == 0 then
		return
	end
	-- a slow moment is taken in small steps, so nobody drives through a wall
	local left = math.min(dt, 0.2)
	while left > 1e-4 do
		local d = math.min(left, 1 / 30)
		G:step(d)
		left -= d
	end
	sec += dt
	if sec > 1 then
		sec = 0
		for _, s in seats do
			s.n, s.hurt = 0, 0
		end
	end
	if #out > 0 then
		tell("E", out)
		out = {}
	end
	move += dt
	if move > 0.05 then
		move = 0
		local jav, L = {}, {}
		for _, f in G:list() do
			if f.bot or f.states then
				table.insert(L, f)
			end
		end
		for _, s in seats do
			if s.jav then
				table.insert(jav, s.jav)
			end
		end
		for _, j in G.javs do
			table.insert(jav, { j.f.id, j.p, j.d })
		end
		local b = Wire.pack(L)
		for p, s in seats do
			if s.ready then
				Move:FireClient(p, b, jav)
			end
		end
	end
end)
