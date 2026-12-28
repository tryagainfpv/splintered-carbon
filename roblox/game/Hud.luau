--!native
--!optimize 2
-- Everything on the glass during a fight
local Ui = require(script.Parent.Ui) :: any
local Rules = require(script.Parent.Rules) :: any
local Arena = require(script.Parent.Arena) :: any
local View = require(script.Parent.View) :: any
local S = 3.5
local vec, mag = vector.create, vector.magnitude
local clamp, floor, ceil, max, min, abs, sin, cos, pi = math.clamp, math.floor, math.ceil, math.max, math.min, math.abs, math.sin, math.cos, math.pi
local U, O = UDim2.new, UDim2.fromOffset
local COL = { heal = Color3.fromRGB(255, 95, 109), armor = Color3.fromRGB(111, 168, 255), turbo = Color3.fromRGB(65, 217, 255) }
local AMMO = Color3.fromRGB(255, 177, 59)
local WN: any = { gun = "gunned down", seek = "missiled", fire = "torched", rail = "railed", mine = "mined", ram = "rammed", artillery = "shelled", scream = "screamed apart", barrel = "blew up", slag = "melted", stuck = "scrapped", emp = "fried", acid = "dissolved", burn = "dissolved", jav = "speared", bash = "battered", bite = "bit", hook = "towed", freeze = "froze", oil = "spun out" }
local Hud: any = {}
Hud.__index = Hud

function Hud.new(gui: any): any
	local root = Ui.box(gui, U(0, 0, 0, 0), U(1, 0, 1, 0), 0, 0, Ui.INK, 1)
	root.Visible = false
	local self: any = setmetatable({ root = root, msgT = 0, toastT = 0, hitT = 0, t = 0, tick = 0, kills = {}, arrows = {}, tags = {}, blips = {}, board = false }, Hud)
	-- my car
	local p = Ui.box(root, U(0, 26, 1, -24), O(330, 142), 0, 1, Ui.INK, 0.12)
	self.hp = Ui.text(p, "", O(16, 4), O(130, 44), 0, 0, 42)
	self.name = Ui.text(p, "", U(1, -16, 0, 6), O(180, 24), 1, 0, 20, Ui.BONE, Ui.R)
	self.armor = Ui.text(p, "", U(1, -16, 0, 28), O(180, 20), 1, 0, 18, COL.armor, Ui.R)
	self.hpB = Ui.bar(p, O(16, 52), U(1, -32, 0, 13), Ui.RED)
	self.arB = Ui.bar(p, O(16, 67), U(1, -32, 0, 5), COL.armor)
	self.tbB = Ui.bar(p, O(16, 80), U(1, -32, 0, 8), Ui.CYAN)
	self.spB = Ui.bar(p, O(16, 94), U(1, -32, 0, 8), Ui.ACID)
	self.sp = Ui.text(p, "", O(16, 108), O(230, 26), 0, 0, 19, Ui.DIM)
	self.mph = Ui.text(p, "", U(1, -16, 0, 108), O(120, 26), 1, 0, 19, Ui.BONE, Ui.R)
	-- what is in its hands
	local w = Ui.box(root, U(1, -26, 1, -24), O(310, 118), 1, 1, Ui.INK, 0.12)
	self.panelL, self.panelR = p, w
	self.wn = Ui.text(w, "", O(16, 6), O(220, 36), 0, 0, 27)
	self.wc = Ui.text(w, "", U(1, -16, 0, 6), O(120, 36), 1, 0, 27, Ui.ACID, Ui.R)
	self.wl = Ui.text(w, "", O(16, 44), U(1, -32, 0, 22), 0, 0, 17, Ui.DIM)
	self.wl.RichText = true
	self.hl = Ui.text(w, "", O(16, 68), O(160, 20), 0, 0, 17, Ui.DIM)
	self.htB = Ui.bar(w, O(16, 94), U(1, -32, 0, 9), Color3.fromRGB(255, 177, 59))
	-- the clock and the score
	local c = Ui.box(root, U(0.5, 0, 0, 18), O(460, 44), 0.5, 0, Ui.INK, 0.12)
	self.s0 = Ui.text(c, "", O(16, 0), U(0.36, 0, 1, 0), 0, 0, 22)
	self.clock = Ui.text(c, "", U(0.5, 0, 0, 0), U(0.24, 0, 1, 0), 0.5, 0, 26, Ui.BONE, Ui.M)
	self.s1 = Ui.text(c, "", U(1, -16, 0, 0), U(0.36, 0, 1, 0), 1, 0, 22, Ui.BONE, Ui.R)
	-- the little map: a round window onto a chart that turns with you
	local r = Instance.new("CanvasGroup")
	r.Position, r.Size, r.AnchorPoint, r.BackgroundColor3, r.BackgroundTransparency, r.BorderSizePixel, r.Parent = U(1, -26, 0, 18), O(178, 178), Vector2.new(1, 0), Ui.INK, 0.15, 0, root
	local k = Instance.new("UICorner")
	k.CornerRadius, k.Parent = UDim.new(0.5, 0), r
	local e = Instance.new("UIStroke")
	e.Color, e.Thickness, e.Parent = Ui.BONE, 2, r
	self.radar = r
	-- the chart lies flat in a little scene of its own, looked down on by a camera that turns. (A picture that is turned is not cut off at the rim)
	local v: any = Instance.new("ViewportFrame")
	v.Size, v.BackgroundTransparency, v.Ambient, v.LightColor, v.Parent = UDim2.fromScale(1, 1), 1, Color3.new(1, 1, 1), Color3.new(0, 0, 0), r
	local c2 = Instance.new("Camera")
	c2.FieldOfView, c2.Parent = 20, v
	v.CurrentCamera = c2
	self.view, self.eye2 = v, c2
	self.me = Ui.text(r, "▲", U(0.5, 0, 0.56, 0), O(20, 20), 0.5, 0.5, 20, Ui.BONE, Ui.M)
	self.me.ZIndex = 5
	-- words
	self.big = Ui.text(root, "", U(0.5, 0, 0.27, 0), U(0.9, 0, 0, 56), 0.5, 0.5, 48, Ui.BONE, Ui.M)
	self.small = Ui.text(root, "", U(0.5, 0, 0.27, 42), U(0.9, 0, 0, 28), 0.5, 0.5, 23, Ui.BONE, Ui.M)
	self.note = Ui.text(root, "", U(0.5, 0, 0, 78), U(0.7, 0, 0, 30), 0.5, 0, 20, Ui.ACID, Ui.M)
	self.warn = Ui.text(root, "", U(0.5, 0, 0.72, 0), U(0.8, 0, 0, 34), 0.5, 0.5, 26, Ui.RED, Ui.M)
	self.feedBox = Ui.box(root, U(0, 26, 0, 96), O(380, 140), 0, 0, Ui.INK, 1)
	-- the crosshair, the javelin's box and the arrows that say where a shot came from
	self.cross = {}
	for i, q in { { -18, 0, 12, 3 }, { 18, 0, 12, 3 }, { 0, -15, 3, 12 }, { 0, 15, 3, 12 } } do
		self.cross[i] = { Ui.box(root, O(0, 0), O(q[3], q[4]), 0.5, 0.5, Ui.BONE, 0), q }
	end
	self.lock = Ui.box(root, O(0, 0), O(60, 60), 0.5, 0.5, Ui.RED, 1)
	local st = Instance.new("UIStroke")
	st.Color, st.Thickness, st.Parent = Ui.RED, 3, self.lock
	self.lockT = Ui.text(self.lock, "", U(0.5, 0, 1, 4), O(100, 20), 0.5, 0, 17, Ui.RED, Ui.M)
	-- the board
	self.res = Ui.box(root, U(0.5, 0, 0.5, 0), O(620, 420), 0.5, 0.5, Ui.INK, 0.06)
	self.res.Visible, self.res.ZIndex = false, 8
	self.rh = Ui.text(self.res, "", U(0.5, 0, 0, 14), U(0.9, 0, 0, 44), 0.5, 0, 36, Ui.BONE, Ui.M)
	self.rn = Ui.text(self.res, "", U(0.5, 0, 1, -14), U(0.9, 0, 0, 24), 0.5, 1, 19, Ui.DIM, Ui.M)
	self.rows = {}
	for i = 0, 8 do
		local y, L = 66 + i * 34, {}
		for j, q in { { 30, 210, Ui.L }, { 240, 180, Ui.L }, { 420, 80, Ui.R }, { 510, 80, Ui.R } } do
			L[j] = Ui.text(self.res, if i == 0 then ({ "Driver", "Car", "Wrecks", "Losses" })[j] else "", O(q[1], y), O(q[2], 30), 0, 0, if i == 0 then 17 else 21, if i == 0 then Ui.DIM else Ui.BONE, q[3])
		end
		self.rows[i] = L
	end
	-- how it runs. P shows it
	self.meter = Ui.text(root, "", U(0, 26, 0, 250), O(420, 90), 0, 0, 14, Ui.DIM)
	self.meter.TextYAlignment, self.meter.Visible = Enum.TextYAlignment.Top, false
	return self
end
function Hud.map(self: any, sheet: any)
	if self.sheet then
		self.sheet.Parent = nil
	end
	self.sheet = sheet
	sheet.CFrame, sheet.Parent = CFrame.new(), self.view
end
function Hud.say(self: any, a: string, b: string?, t: number, red: boolean?)
	self.big.Text, self.small.Text, self.msgT = a, b or "", t
	self.small.TextColor3 = if red then Color3.fromRGB(255, 90, 72) else Ui.BONE
end
function Hud.toast(self: any, s: string, t: number?)
	self.note.Text, self.toastT = s, t or 3.4
end
function Hud.feed(self: any, a: any, t: any, k: string, fin: any)
	local function name(f: any): string
		local c = if f.team >= 0 then (View.TEAM[f.team] :: Color3):ToHex() else "F1E8DA"
		return '<font color="#' .. c .. '">' .. string.gsub(string.gsub(f.name, "&", "&amp;"), "<", "&lt;") .. "</font>"
	end
	local w = ' <font color="#FF6A4A">' .. (if fin then "knocked out" else WN[k] or "wrecked") .. "</font> "
	local e = Ui.text(self.feedBox, if a and a ~= t then name(a) .. w .. name(t) else name(t) .. w, O(0, 0), O(380, 26), 0, 0, 21)
	e.RichText = true
	table.insert(self.kills, 1, { e = e, t = 5.2 })
	if #self.kills > 5 then
		table.remove(self.kills).e:Destroy()
	end
	for i, q in self.kills do
		q.e.Position = O(0, (i - 1) * 27)
	end
end
function Hud.arrow(self: any, a: number)
	local e = Ui.text(self.root, "▲", U(0.5, sin(a) * 150, 0.5, -cos(a) * 150), O(34, 34), 0.5, 0.5, 32, Ui.RED, Ui.M)
	e.Rotation = math.deg(a)
	table.insert(self.arrows, { e = e, t = 0.65 })
end
local function order(G: any): { any }
	local L = {}
	for _, f in G:list() do
		if not f.dummy then
			table.insert(L, { f = f, s = G:score(f.id) })
		end
	end
	table.sort(L, function(a, b)
		return if a.s[1] ~= b.s[1] then a.s[1] > b.s[1] elseif a.s[2] ~= b.s[2] then a.s[2] < b.s[2] else a.f.id < b.f.id
	end)
	return L
end
Hud.order = order
function Hud.table(self: any, G: any)
	local L = order(G)
	for i = 1, 8 do
		local r, q = self.rows[i], L[i]
		local col = if q and q.f == G.me then Ui.ACID elseif q and q.f.team >= 0 then View.TEAM[q.f.team] else Ui.BONE
		for j = 1, 4 do
			r[j].Text = if not q then "" elseif j == 1 then q.f.name elseif j == 2 then q.f.spec.name else tostring(q.s[j - 2])
			r[j].TextColor3 = col
		end
	end
end
-- x: what the fight looks like now. { G, cam (Camera), yaw, look, time, chips, jv, hideCross }
function Hud.step(self: any, dt: number, x: any)
	local G, me, cam = x.G, x.G.me, x.cam
	if not me then
		return
	end
	local eye = View.eye
	self.tick -= dt
	self.hitT -= dt
	self.msgT -= dt
	self.toastT -= dt
	if self.msgT < 0 and self.big.Text ~= "" then
		self.big.Text, self.small.Text = "", ""
	end
	if self.toastT < 0 and self.note.Text ~= "" then
		self.note.Text = ""
	end
	for i = #self.kills, 1, -1 do
		local q = self.kills[i]
		q.t -= dt
		if q.t < 0 then
			q.e:Destroy()
			table.remove(self.kills, i)
		end
	end
	for i = #self.arrows, 1, -1 do
		local q = self.arrows[i]
		q.t -= dt
		if q.t < 0 then
			q.e:Destroy()
			table.remove(self.arrows, i)
		end
	end
	-- the slow part, twelve times a second
	if self.tick < 0 then
		self.tick = 0.08
		local b = me.b
		self.hp.Text, self.name.Text = tostring(max(0, ceil(me.hp))), me.spec.name
		self.hpB.Size = U(clamp(me.hp / me.max, 0, 1), 0, 1, 0)
		self.arB.Size = U(clamp(me.ar / Rules.ARMOR, 0, 1), 0, 1, 0)
		self.armor.Text = if me.ar > 0 then "Armor " .. ceil(me.ar) else ""
		self.tbB.Size, self.spB.Size, self.htB.Size = U(clamp(me.tb, 0, 1), 0, 1, 0), U(clamp(me.sp, 0, 1), 0, 1, 0), U(clamp(me.heat, 0, 1), 0, 1, 0)
		self.htB.BackgroundColor3 = if me.jam then Ui.RED else Color3.fromRGB(255, 177, 59)
		self.hl.Text = if me.jam then "Overheated" else "Gun heat"
		self.sp.Text = if me.emp > 0 then "Special disabled" elseif me.sp >= 1 then me.spec.special .. " ready" else me.spec.special
		self.sp.TextColor3 = if me.sp >= 1 and me.emp <= 0 then Ui.ACID else Ui.DIM
		self.mph.Text = floor(abs(b:vf()) * 2.237 + 0.5) .. " mph"
		local W = Rules.WEAPONS
		local n = me.am[me.sel]
		self.wn.Text = if me.emp > 0 then "EMP, back in " .. ceil(me.emp) .. "s" else W[me.sel].name
		self.wc.Text = if me.emp > 0 then "" elseif me.sel == "fire" or me.sel == "acid" then string.format("%.1fs", n) elseif me.bash > 0 and me.sel == "bash" then ceil(me.bash) .. "s" elseif me.hot > 0 and me.sel == "ammo" then ceil(me.hot) .. "s" else tostring(floor(n))
		local t = {}
		for _, k in Rules.WK do
			if me.am[k] > 0 or k == me.sel then
				table.insert(t, if k == me.sel then '<font color="#E8FF4A">' .. W[k].short .. "</font>" else W[k].short)
			end
		end
		self.wl.Text = table.concat(t, "   ")
		local s = ceil(G.left)
		self.clock.Text = if G.tut then "" else string.format("%d:%02d", s // 60, s % 60)
		if G.tut then
			self.s0.Text, self.s1.Text = "Firing range", ""
		elseif G.mode == 1 then
			local q = G:totals()
			self.s0.Text, self.s1.Text, self.s0.TextColor3, self.s1.TextColor3 = "Red " .. q[0], "Blue " .. q[1], View.TEAM[0], View.TEAM[1]
		else
			local L, i = order(G), 1
			for j, q in L do
				if q.f == me then
					i = j
				end
			end
			local o = L[if i == 1 then 2 else 1]
			self.s0.Text, self.s1.Text, self.s0.TextColor3, self.s1.TextColor3 = "You " .. G:score(me.id)[1], if o then o.f.name .. " " .. o.s[1] else "", Ui.BONE, Ui.BONE
		end
		-- warnings
		local inc, jin = false, false
		for _, q in G.shots do
			if q.t == me and q.k ~= "emp" and not (me.team >= 0 and q.f.team == me.team) and mag(q.p - b.p) < 70 then
				inc = true
			end
		end
		for _, j in G.javs do
			if Rules.foe(me, j.f) and j.t > 1 and mag(j.p - b.p) < 60 then
				jin = true
			end
		end
		for id, j in G.rj do
			local f = G.f[id]
			if f and Rules.foe(me, f) and mag(j.p - b.p) < 60 then
				jin = true
			end
		end
		local j, C = me.jav, x.chips
		self.warn.Text = if me.dead then "" elseif j then (if j.t < 1.5 then "Going up. You cannot be hurt while it flies" elseif j.lk >= 1 then "Locked! Hold " .. C.jb elseif j.lt then "Keep looking at them" else C.steer .. " to steer, " .. C.jb .. " to boost, " .. C.fire .. " to blow it up") elseif jin then "Javelin overhead! Move!" elseif inc then "Missile! Slide to shake it" elseif me.bash > 0 then "Ram is out. Boost into someone!" else ""
		local show = self.board and G.over <= 0
		self.res.Visible = show
		if show then
			if G.over > 0 then
				local L, q = order(G), G:totals()
				self.rh.Text = if G.mode == 1 then (if q[0] == q[1] then "Dead even" else (if q[0] > q[1] then "Red" else "Blue") .. " team wins") elseif L[2] and L[1].s[1] == L[2].s[1] and L[1].s[2] == L[2].s[2] then "Dead even" elseif L[1] and L[1].f == me then "You win" elseif L[1] then L[1].f.name .. " wins" else ""
				self.rn.Text = "Next fight in " .. max(1, ceil(G.over))
			else
				self.rh.Text, self.rn.Text = "Scores", ""
			end
			self:table(G)
		end
		-- the little map. K: dots to the metre
		self.radar.Visible = not G.tut
		if not G.tut then
			local K, a = 0.93, x.yaw
			-- a stud here is ten metres. You stand a little below the middle
			local from = Vector3.new((b.p.x + sin(a) * 11.5) / 10, 178 / K / 20 / math.tan(math.rad(10)), (b.p.z + cos(a) * 11.5) / 10)
			self.eye2.CFrame = CFrame.lookAt(from, from - Vector3.new(0, 1, 0), Vector3.new(sin(a), 0, cos(a)))
			self.me.Rotation = math.deg(a - b:yaw())
			local n_ = 0
			local ca, sa = cos(a), sin(a)
			local function blip(p: vector, col: Color3, size: number, rot: number?)
				local dx, dz = -(p.x - b.p.x) * K, -(p.z - b.p.z) * K
				local X, Y = dx * ca - dz * sa, dx * sa + dz * ca
				if X * X + Y * Y > 95 * 95 then
					return
				end
				n_ += 1
				local e = self.blips[n_]
				if not e then
					e = Ui.text(self.radar, "", O(0, 0), O(16, 16), 0.5, 0.5, 14, Ui.BONE, Ui.M)
					e.ZIndex = 4
					self.blips[n_] = e
				end
				e.Visible, e.Text, e.TextColor3, e.TextSize, e.Rotation = true, if rot then "▲" else "■", col, size, rot or 0
				e.Position = U(0.5, X, 0.56, Y)
			end
			for _, p in Arena.pads do
				if p.back <= 0 then
					blip(vec(p.x, 0, p.z), COL[p.k] or AMMO, 8)
				end
			end
			for _, f in G:list() do
				if f ~= me and not f.dead and not (f.hide > 0 and f.team ~= me.team) then
					blip(f.b.p, if f.team >= 0 then View.TEAM[f.team] else Ui.RED, 15, math.deg(a - f.b:yaw()))
				end
			end
			for i = n_ + 1, #self.blips do
				self.blips[i].Visible = false
			end
		end
	end
	-- the quick part: things that stand in the world
	local vp = cam.ViewportSize
	local k = x.scale
	local function at(p: vector): (number, number, boolean)
		local q, on = cam:WorldToViewportPoint(p * S)
		return q.X / k, q.Y / k, on and q.Z > 0
	end
	local hide = me.dead or me.jav ~= nil or x.hideCross or abs(x.look) > 0.01
	if not hide then
		local seek = me.sel == "seek"
		self.aimT = (self.aimT or 0) - dt
		if self.aimT < 0 then
			self.aimT = 0.05
			self.aimed = G:aim(me, if seek then 0.5 else 0.15, if seek then 120 else 85)
		end
		local t = self.aimed
		if t and t.dead then
			t = nil
		end
		local X, Y, on = at(if t then Rules.mid(t) else Rules.mid(me) + me.b.f * 40)
		local col = if self.hitT > 0 then Ui.RED elseif t then Ui.ACID else Ui.BONE
		for _, q in self.cross do
			q[1].Visible = on
			q[1].Position = O(X + q[2][1], Y + q[2][2])
			q[1].BackgroundColor3 = col
		end
	else
		for _, q in self.cross do
			q[1].Visible = false
		end
	end
	-- the javelin's lock: a red box that wanders round the target and closes in on it
	local j = me.jav
	local t = if j and j.t > 1.5 then j.lt else nil
	self.lock.Visible = false
	if t then
		local X, Y, on = at(Rules.mid(t))
		if on then
			local u, D = 1 - j.lk, mag(Rules.mid(t) - eye)
			local z, w = clamp(2448 / D, 34, 150) * (1 + u * 2.2), u * 94
			self.lock.Visible = true
			self.lock.Size = O(z, z)
			self.lock.Position = O(X + sin(x.time * 5.1) * w, Y + cos(x.time * 6.7) * w * 0.8)
			self.lock.Rotation = math.deg(u * sin(x.time * 2.3) * 0.5)
			self.lockT.Text = if j.lk >= 1 then "LOCK" else floor(D) .. " m"
		end
	end
	-- names over the others
	local seen = {}
	for _, f in G:list() do
		if f == me or f.dead or (f.hide > 0 and f.team ~= me.team) then
			continue
		end
		local D = mag(f.b.p - eye)
		if D > 90 then
			continue
		end
		local X, Y, on = at(f.b.p + vec(0, f.spec.roof + 1.1, 0))
		if not on then
			continue
		end
		f.vt = (f.vt or 0) - dt
		if f.vt < 0 then
			f.vt = 0.2
			f.vis = Arena.ray(eye.x, eye.y, eye.z, f.b.p.x, f.b.p.y + 1, f.b.p.z) >= 1
		end
		if not f.vis then
			continue
		end
		seen[f.id] = true
		local e = self.tags[f.id]
		if not e then
			local n = Ui.text(self.root, "", O(0, 0), O(170, 20), 0.5, 1, 17, Ui.BONE, Ui.M)
			local g = Ui.box(n, U(0.5, 0, 1, 1), O(58, 6), 0.5, 0, Ui.INK, 0.2)
			e = { n = n, b = Ui.box(g, U(0, 0, 0, 0), U(1, 0, 1, 0), 0, 0, Ui.RED, 0), a = Ui.box(g, U(0, 0, 0, -3), U(1, 0, 0, 2), 0, 0, COL.armor, 0) }
			self.tags[f.id] = e
		end
		e.n.Visible = true
		e.n.Position = O(X, Y)
		if e.name ~= f.name or e.team ~= f.team then
			e.name, e.team, e.n.Text, e.n.TextColor3 = f.name, f.team, f.name, if f.team >= 0 then View.TEAM[f.team] else Ui.BONE
		end
		e.b.Size = U(clamp(f.hp / f.max, 0, 1), 0, 1, 0)
		e.a.Visible = f.ar > 0
	end
	for id, e in self.tags do
		if not seen[id] then
			e.n.Visible = false
		end
	end
end
-- on a phone the thumbs rest on the lower corners, so what is to be read goes to the upper left
function Hud.thumbs(self: any)
	local l, r = self.panelL, self.panelR
	l.AnchorPoint, l.Position = Vector2.zero, O(26, 92)
	r.AnchorPoint, r.Position = Vector2.zero, O(26, 242)
end
return Hud
