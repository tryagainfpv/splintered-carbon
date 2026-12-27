--!optimize 2
-- The screens: pick a car and drive, the vote between matches, and the options. There is nothing else to choose
local Ui = require(script.Parent.Ui) :: any
local Specs = require(script.Parent.CarSpecs) :: any
local Binds = require(script.Parent.Binds) :: any
local GuiService = game:GetService("GuiService")
local U, O = UDim2.new, UDim2.fromOffset
local clamp, floor, ceil, max = math.clamp, math.floor, math.ceil, math.max
local Menu: any = {}
Menu.__index = Menu
local ABOUT: any = {
	kiln = "A blast furnace pit with slag at the bottom",
	breaker = "Broken ships on a beach",
	deadstick = "An abandoned airfield in the grass",
	whiteout = "Snow, and a giant radio dish",
	tangle = "A knot of overpasses at dusk",
	foundry = "Tight streets between factories",
}
-- x: { gui, save, order, maps, picture(key), car(k), play(), vote(i), changed(), resume(), pad() }
function Menu.new(x: any): any
	local self: any = setmetatable({ x = x, screen = "", cars = {}, garage = {}, tab = "Audio", catch = nil, rows = {} }, Menu)
	local gui = x.gui
	-- ---- the first screen
	local p = Ui.box(gui, U(0, 48, 0.5, 34), O(620, 470), 0, 0.5, Ui.INK, 0.12)
	p.Visible, p.ZIndex = false, 10
	self.front = p
	local t = Ui.text(p, 'SPLINTERED <font color="#FF4B2B">CARBON</font>', O(22, 8), O(576, 60), 0, 0, 52)
	t.RichText = true
	self:grid(p, 22, 78, 5, 111, 44, 117, 49)
	self.cn, self.ck = Ui.text(p, "", O(22, 178), O(400, 44), 0, 0, 36), Ui.text(p, "", O(22, 218), O(576, 22), 0, 0, 18, Ui.DIM)
	self.cl, self.cs = Ui.para(p, "", O(22, 242), O(576, 26), 19, Ui.BONE), Ui.para(p, "", O(22, 268), O(576, 48), 18, Ui.ACID)
	self.bars = {}
	for i, n in { "Speed", "Health", "Weight" } do
		Ui.text(p, n, O(22 + (i - 1) * 196, 322), O(60, 20), 0, 0, 17, Ui.DIM)
		self.bars[i] = Ui.bar(p, O(82 + (i - 1) * 196, 329), O(118, 8), Ui.CYAN)
	end
	self.go_ = Ui.button(p, "Play", O(22, 360), O(400, 70), 38, function()
		x.play()
	end, true)
	self.go_.Name = "First"
	Ui.button(p, "Options", O(434, 360), O(164, 70), 24, function()
		self:show("options")
	end)
	self.tip = Ui.text(p, "", O(22, 436), O(576, 24), 0, 0, 17, Ui.DIM)

	-- ---- between two matches
	local b = Ui.box(gui, U(0.5, 0, 0.5, 20), O(1120, 560), 0.5, 0.5, Ui.INK, 0.06)
	b.Visible, b.ZIndex = false, 10
	self.rest = b
	self.bh, self.bt = Ui.text(b, "", O(24, 12), O(700, 50), 0, 0, 42), Ui.text(b, "", U(1, -24, 0, 12), O(420, 50), 1, 0, 28, Ui.ACID, Ui.R)
	for i = 0, 8 do
		local L = {}
		for j, q in { { 24, 210, Ui.L }, { 234, 170, Ui.L }, { 400, 70, Ui.R }, { 476, 70, Ui.R } } do
			L[j] = Ui.text(b, if i == 0 then ({ "Driver", "Car", "Wrecks", "Losses" })[j] else "", O(q[1], 72 + i * 36), O(q[2], 32), 0, 0, if i == 0 then 18 else 22, if i == 0 then Ui.DIM else Ui.BONE, q[3])
		end
		self.rows[i] = L
	end
	self.vh = Ui.text(b, "Vote for the next arena", O(580, 72), O(516, 32), 0, 0, 22, Ui.DIM)
	self.votes = {}
	for i = 1, 3 do
		local v = Ui.button(b, "", O(580, 108 + (i - 1) * 100), O(516, 92), 20, function()
			x.vote(i)
			self.mine = i
		end)
		local im: any = Instance.new("ImageLabel")
		im.BackgroundColor3, im.BorderSizePixel, im.Size, im.Position, im.Parent = Ui.INK, 0, O(156, 84), O(4, 4), v
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness, st.Enabled, st.ApplyStrokeMode, st.Parent = Ui.ACID, 3, false, Enum.ApplyStrokeMode.Border, v
		self.votes[i] = { b = v, im = im, st = st, n = Ui.text(v, "", O(174, 12), O(280, 36), 0, 0, 28), s = Ui.text(v, "", O(174, 48), O(330, 26), 0, 0, 17, Ui.DIM), c = Ui.text(v, "", U(1, -16, 0, 12), O(80, 36), 1, 0, 30, Ui.ACID, Ui.R) }
	end
	self.votes[1].b.Name = "First"
	Ui.text(b, "Your car for the next match", O(24, 414), O(600, 26), 0, 0, 18, Ui.DIM)
	self:grid(b, 24, 444, 10, 103, 50, 107.5, 0)
	self.bi = Ui.text(b, "", O(24, 504), O(1070, 40), 0, 0, 19, Ui.ACID)

	-- ---- options
	local o = Ui.box(gui, U(0, 48, 0.5, 34), O(620, 560), 0, 0.5, Ui.INK, 0.08)
	o.Visible, o.ZIndex = false, 12
	self.options = o
	Ui.text(o, "Options", O(22, 8), O(300, 46), 0, 0, 38)
	self.back = Ui.button(o, "Back", O(440, 14), O(158, 40), 22, function()
		x.resume()
	end, true)
	self.back.Name = "First"
	self.tabs, self.pages = {}, {}
	for i, n in { "Audio", "Video", "Controls" } do
		self.tabs[n] = Ui.button(o, n, O(22 + (i - 1) * 194, 66), O(188, 38), 21, function()
			self.tab, self.catch = n, nil
			self:refresh()
		end)
		self.pages[n] = Ui.box(o, O(22, 114), O(576, 436), 0, 0, Ui.INK, 1)
	end
	local S = x.save
	local function dial(page: any, y: number, name: string, k: string): any
		Ui.text(page, name, O(0, y), O(200, 40), 0, 0, 22)
		local bar = Ui.bar(page, O(230, y + 15), O(200, 10), Ui.CYAN)
		local v = Ui.text(page, "", O(438, y), O(50, 40), 0, 0, 20, Ui.DIM, Ui.R)
		for i, w in { { "−", -0.1, 176 }, { "+", 0.1, 500 } } do
			Ui.button(page, w[1], O(w[3], y), O(44, 40), 28, function()
				S[k] = clamp(floor((S[k] + w[2]) * 10 + 0.5) / 10, 0, 1)
				x.changed()
				self:refresh()
			end)
		end
		return function()
			bar.Size, v.Text = U(S[k], 0, 1, 0), floor(S[k] * 100 + 0.5) .. "%"
		end
	end
	self.dials = { dial(self.pages.Audio, 10, "Everything", "vol"), dial(self.pages.Audio, 64, "Engines", "eng"), dial(self.pages.Audio, 118, "Weapons and effects", "fxv") }
	self.quality = {}
	Ui.text(self.pages.Video, "Quality", O(0, 4), O(300, 30), 0, 0, 22)
	for i, q in { { "Auto", "auto" }, { "Low", "low" }, { "Medium", "med" }, { "High", "high" } } do
		self.quality[q[2]] = Ui.button(self.pages.Video, q[1], O((i - 1) * 146, 42), O(138, 46), 21, function()
			S.q = q[2]
			x.changed()
			self:refresh()
		end)
	end
	self.qt = Ui.para(self.pages.Video, "", O(0, 100), O(560, 60), 19)
	self.meter = Ui.button(self.pages.Video, "", O(0, 170), O(284, 42), 20, function()
		S.meter = not S.meter
		x.changed()
		self:refresh()
	end)
	local C = self.pages.Controls
	Ui.text(C, "Keyboard", O(236, 0), O(160, 22), 0, 0, 17, Ui.RED)
	Ui.text(C, "Controller", O(410, 0), O(160, 22), 0, 0, 17, Ui.RED)
	self.binds = {}
	for i, q in Binds.LIST do
		local y = 24 + (i - 1) * 25
		Ui.text(C, q[2], O(0, y), O(220, 23), 0, 0, 18)
		local L = {}
		for j = 1, 2 do
			L[j] = Ui.button(C, "", O(({ 232, 406 })[j], y), O(168, 23), 16, function()
				self.catch = { id = q[1], pad = j == 2 }
				self:refresh()
			end)
		end
		self.binds[q[1]] = L
	end
	self.reset = Ui.button(C, "Put them all back", O(0, 402), O(220, 30), 18, function()
		Binds.reset()
		self.catch = nil
		x.changed()
		self:refresh()
	end)
	self.ct = Ui.text(C, "", O(232, 402), O(344, 30), 0, 0, 17, Ui.ACID)
	return self
end
function Menu.grid(self: any, p: any, X: number, Y: number, n: number, w: number, h: number, dx: number, dy: number)
	for i, k in self.x.order do
		local b = Ui.button(p, Specs[k].name, O(X + ((i - 1) % n) * dx, Y + ((i - 1) // n) * dy), O(w, h), 17, function()
			self.x.car(k)
		end)
		b.TextWrapped, b.RichText = true, true
		self.cars[k] = self.cars[k] or {}
		table.insert(self.cars[k], b)
	end
end
function Menu.owns(self: any, k: string): boolean
	local g = self.garage[k]
	return g == nil or g == true
end
function Menu.show(self: any, s: string)
	self.screen, self.catch = s, nil
	self.front.Visible, self.rest.Visible, self.options.Visible = s == "front", s == "rest", s == "options"
	GuiService.SelectedObject = nil
	self:refresh()
	self:choose()
end
-- a controller needs something to be on
function Menu.choose(self: any)
	local p = ({ front = self.front, rest = self.rest, options = self.options } :: any)[self.screen]
	if p and self.x.pad() and not GuiService.SelectedObject then
		GuiService.SelectedObject = p:FindFirstChild("First")
	end
end
-- a button for the control that is waiting for one. True if it was taken
function Menu.key(self: any, i: InputObject): boolean
	local c = self.catch
	if not c then
		return false
	end
	local n, pad = Binds.name(i), string.sub(i.UserInputType.Name, 1, 7) == "Gamepad"
	if n == "Escape" or n == "ButtonStart" then
		self.catch = nil
	elseif pad == c.pad and n ~= "Unknown" and n ~= "M" and not string.find(n, "Thumbstick") then
		Binds.set(c.id, n, pad)
		self.catch = nil
		self.x.changed()
	end
	self:refresh()
	return true
end
function Menu.refresh(self: any)
	local S = self.x.save
	local c = Specs[S.car]
	local mine = self:owns(S.car)
	for k, L in self.cars do
		for _, b in L do
			Ui.lit(b, k == S.car)
			local free = self.x.free[k]
			b.Text = Specs[k].name .. (if free then "" else '\n<font size="13" color="' .. (if self:owns(k) then (if k == S.car then "#7A4A00" else "#E8B04A") else "#FF7A5A") .. '">' .. (if self:owns(k) then "Premium" else "Locked") .. "</font>")
		end
	end
	self.cn.Text, self.ck.Text, self.cl.Text, self.cs.Text = c.name, c.kind .. ". Driven by " .. c.driver, "“" .. c.line .. "”", c.special .. ". " .. c.tell
	self.bars[1].Size, self.bars[2].Size, self.bars[3].Size = U(clamp((c.vmax - 27) / 22, 0, 1), 0, 1, 0), U(clamp(c.hp / 500, 0, 1), 0, 1, 0), U(clamp(c.mass / 4800, 0, 1), 0, 1, 0)
	self.go_.Text = if mine then "Play" elseif (self.garage[S.car] or 0) == 0 then "Coming soon" else "Unlock this car"
	self.tip.Text = if mine then "You take over from a bot, right in the middle of it" else "A premium car. Pick a free one to drive now"
	self.bi.Text = if mine then c.name .. ": " .. c.special .. ". " .. c.tell else c.name .. " is a premium car. You keep the car you had"
	for n, b in self.tabs do
		Ui.lit(b, n == self.tab)
		self.pages[n].Visible = n == self.tab
	end
	for _, f in self.dials do
		f()
	end
	for q, b in self.quality do
		Ui.lit(b, q == S.q)
	end
	self.qt.Text = ({ auto = "Turns effects down by itself when the game cannot keep up, and back up when it can.", low = "Fewer sparks and less smoke, simpler cars in the distance, no glow. For phones and older computers.", med = "Fewer sparks and less smoke.", high = "Everything, always." } :: any)[S.q]
	self.meter.Text = if S.meter then "Speed readout: on" else "Speed readout: off"
	for id, L in self.binds do
		for j = 1, 2 do
			local wait = self.catch and self.catch.id == id and self.catch.pad == (j == 2)
			L[j].Text = if wait then "Press a button" else Binds.label(id, j == 2)
			Ui.lit(L[j], wait or false)
		end
	end
	self.ct.Text = if self.catch then "Press the new button. Esc leaves it as it was" else "Click a button to change it"
end
-- the screen between matches. L: the scores in order, me: my fighter
function Menu.results(self: any, G: any, L: { any }, team: any)
	local w = L[1]
	self.bh.Text = if not w then "" elseif L[2] and w.s[1] == L[2].s[1] and w.s[2] == L[2].s[2] then "Dead even" elseif w.f == G.me then "You win!" else w.f.name .. " wins"
	for i = 1, 8 do
		local q = L[i]
		for j = 1, 4 do
			local r = self.rows[i][j]
			r.Text = if not q then "" elseif j == 1 then q.f.name elseif j == 2 then q.f.spec.name else tostring(q.s[j - 2])
			r.TextColor3 = if q and q.f == G.me then Ui.ACID else Ui.BONE
		end
	end
	self.mine = nil
end
function Menu.step(self: any, G: any, lock: number)
	local n = max(0, ceil(G.over))
	local open = G.next == nil
	self.bt.Text = if open then "Voting closes in " .. max(0, ceil(G.over - lock)) else "Starts in " .. n
	self.vh.Text = if open then "Vote for the next arena" else "Next: " .. self.x.maps[G.next].name
	for i, v in self.votes do
		local k = G.vote and G.vote[i]
		v.b.Visible = k ~= nil
		if k then
			if v.k ~= k then
				v.k = k
				v.n.Text, v.s.Text = self.x.maps[k].name, ABOUT[k] or ""
				v.im.ImageContent = self.x.picture(k)
			end
			local c = (G.votesNow or {})[i] or 0
			v.c.Text = if c > 0 then tostring(c) else ""
			v.st.Enabled = if open then self.mine == i else G.next == k
			v.b.BackgroundTransparency = if not open and G.next ~= k then 0.75 else 0.1
			v.n.TextTransparency = if not open and G.next ~= k then 0.6 else 0
			v.b.Active = open
		end
	end
end
return Menu
