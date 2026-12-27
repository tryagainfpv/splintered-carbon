--!native
--!optimize 2
-- Splintered Carbon, a player's own machine: it drives your car, draws the fight, and shows the menus.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local SC = game:GetService("ReplicatedStorage"):WaitForChild("SplinteredCarbon")
local player = Players.LocalPlayer
local Ui = require(SC:WaitForChild("Ui") :: any) :: any
local vec, mag, dot = vector.create, vector.magnitude, vector.dot
local clamp, max, min, abs, exp, random, floor, pi, atan2, sin, cos = math.clamp, math.max, math.min, math.abs, math.exp, math.random, math.floor, math.pi, math.atan2, math.sin, math.cos
local U, O = UDim2.new, UDim2.fromOffset
local function rand(a: number, b: number): number
	return a + random() * (b - a)
end
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
local function damp(a: number, b: number, k: number, dt: number): number
	return a + (b - a) * (1 - exp(-k * dt))
end

-- ------------------------------------------------------------------ the cover, while things are being built
local gui, scale = Ui.screen("SplinteredCarbon", 10, player:WaitForChild("PlayerGui"))
local cover = Ui.box(gui, U(0, 0, 0, 0), U(1, 0, 1, 0), 0, 0, Ui.INK, 0)
cover.ZIndex = 50
local function over(t: any): any
	t.ZIndex = 51
	return t
end
over(Ui.text(cover, "SPLINTERED CARBON", U(0.5, 0, 0.42, 0), U(0.9, 0, 0, 80), 0.5, 0.5, 72, Ui.BONE, Ui.M))
local note = over(Ui.text(cover, "Starting", U(0.5, 0, 0.54, 0), U(0.86, 0, 0, 40), 0.5, 0.5, 24, Ui.DIM, Ui.M))
note.TextWrapped = true
local track = over(Ui.box(cover, U(0.5, 0, 0.6, 0), U(0.36, 0, 0, 8), 0.5, 0.5, Ui.PLUM, 0))
local fill = over(Ui.box(track, U(0, 0, 0, 0), U(0, 0, 1, 0), 0, 0, Ui.RED, 0))
local function progress(k: number, s: string)
	fill.Size = U(clamp(k, 0, 1), 0, 1, 0)
	note.Text = s
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
local cam: any = workspace.CurrentCamera
local function fit()
	-- in a small window things shrink less than the window does, so that they can still be read
	local h = cam.ViewportSize.Y
	scale.Scale = max(0.4, h / 720, min(0.78, h / 640))
end
fit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function main()
	-- ---------------------------------------------------------------- light: none of Roblox's, all of it is painted in
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.new(1, 1, 1), Color3.new(1, 1, 1)
	Lighting.Brightness, Lighting.GlobalShadows, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale, Lighting.ExposureCompensation, Lighting.FogEnd = 0, false, 0, 0, 0, 1e6
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") or c:IsA("Clouds") then
			c:Destroy()
		end
	end
	pcall(function()
		local g: any = Instance.new("ColorGradingEffect")
		g.TonemapperPreset = (Enum :: any).TonemapperPreset.Retro
		g.Parent = Lighting
	end)
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent = 0.45, 26, 1.15, Lighting
	local wash = Instance.new("ColorCorrectionEffect")
	wash.Parent = Lighting

	local function need(n: string): any
		return require(SC:WaitForChild(n) :: any) :: any
	end
	local Arena, Rules, Specs, Look, Loader, View, Stage, Fx, Hud, Snd, Wire, Tutorial = need("Arena"), need("Rules"), need("CarSpecs"), need("Look"), need("Loader"), need("View"), need("Stage"), need("Fx"), need("Hud"), need("Snd"), need("Wire"), need("Tutorial")
	local Say, Move = SC:WaitForChild("Say"), SC:WaitForChild("Move")
	local S = Loader.S
	local ground, ray = Arena.ground, Arena.ray
	local F, has = Rules.F, Rules.has
	local world = Instance.new("Folder")
	world.Name, world.Parent = "SplinteredCarbon", workspace

	progress(0.02, "Unpacking the cars")
	local pack = Loader.open(SC:WaitForChild("Cars"))
	Look.setDirs(pack.meta.dirs)
	pack.fill(function(k)
		progress(0.04 + 0.9 * k, "Building the cars and weapons")
	end)
	progress(0.96, "Mixing the explosives")
	View.setup(pack, world)
	local fx = Fx.new(world, pack)
	local snd = Snd.new(world)
	Stage.setup(SC:WaitForChild("Arenas"), world)

	-- ---------------------------------------------------------------- the state of things
	local save = { car = "ironwake", at = 1, md = 0, lv = 1, vol = 0.8 }
	local mode = "title" -- title, play, pause
	local screen = "front"
	local online: any, tutG: any = nil, nil
	local G: any -- the fight being played: the server's, or the firing range
	local view, look, dev = 0, 0, "key"
	local camS = { yaw = 0, h = 0, fov = 64, snap = true, look = vec(0, 0, 0) }
	local deathAt: vector?, javEye: any = nil, nil
	local spin, time, dark, zap = 0, 0, 0, 0
	local captain, garage, building = 0, {} :: any, false
	local showcase: any, menus = nil, {} :: any
	local hud = Hud.new(gui)
	local events: { any } = {}
	local mySlot: number? = nil

	-- ---------------------------------------------------------------- what the fight tells the glass
	local function arenaChanged(key: string)
		if Stage.now and Stage.now.key == key then
			return
		end
		if not Stage.ready[key] then
			building = true
			cover.Visible = true
			progress(0.02, "Building " .. (Arena.Maps[key].name or "the firing range"))
			Stage.build(key, progress)
		end
		Stage.show(key, fx)
		if key ~= "range" then
			local T = Stage.now
			hud:map(T.chart)
		end
		building = false
		cover.Visible = false
		camS.snap = true
	end
	local want: string? = nil
	local ui: any = setmetatable({}, {
		__index = function()
			return function() end
		end,
	})
	function ui.arena()
		want = Arena.map
	end
	function ui.toast(_: any, s: string)
		hud:toast(s)
	end
	function ui.round()
		if mode ~= "title" and G and not G.tut then
			hud:say(Arena.Maps[Arena.map].name, (if G.mode == 1 then "Teams" else "Free for all") .. ". First to " .. Rules.GOAL[G.mode] .. " wrecks", 2.6)
		end
	end
	function ui.spawned()
		camS.snap, deathAt = true, nil
		hud.msgT = min(hud.msgT, 1)
	end
	function ui.hit()
		hud.hitT = 0.12
	end
	function ui.hurt(_: any, d: number, att: any?)
		dark = min(1, dark + d * 0.03)
		if d > 8 then
			fx.shake = min(1.2, fx.shake + d * 0.012)
		end
		if att and att ~= G.me then
			local v = att.b.p - G.me.b.p
			hud:arrow(wrap(camS.yaw - atan2(v.x, v.z)))
		end
	end
	function ui.feed(_: any, a: any, t: any, k: string, fin: any)
		if mode == "title" then
			return
		end
		hud:feed(a, t, k, fin)
		if t ~= G.me and not G.tut then
			if a == G.me then
				hud:say("You knocked out " .. t.name, if fin then fin.name .. " finished the job" else "", if fin then 2.4 else 1.5, true)
			elseif fin == G.me and a then
				hud:say(a.name .. " knocked out " .. t.name, "You finished the job", 2.2, true)
			end
		end
	end
	function ui.died(_: any, a: any, k: string, fin: any)
		deathAt = G.me.b.p
		hud:say(if a and a ~= G.me then a.name .. (if fin then " knocked you out" else " got you") else "You wrecked yourself", if fin and a and a ~= G.me then fin.name .. " finished the job" else "Back in 4 seconds", 3.6, fin ~= nil)
	end
	function ui.emp()
		hud:say("EMP", "Weapons down, armor halved", 1.8)
		zap = 1
	end
	function ui.javDone(_: any, P: vector)
		javEye = { t = 1.1, p = View.eye, at = P }
		camS.snap = true
	end
	function ui.got(_: any, k: string)
		hud:toast(({ heal = "Repaired", armor = "Armor on", turbo = "Turbo full" } :: any)[k] or Rules.WEAPONS[k].name, 1.1)
	end

	online = Rules.new({
		host = false,
		online = true,
		fx = fx,
		snd = snd,
		ui = ui,
		look = View.new,
		send = function(...: any)
			table.insert(events, { ... })
		end,
	})
	G = online

	-- ---------------------------------------------------------------- the server speaks
	local refresh: () -> () = function() end
	local queue: { any } = {}
	Say.OnClientEvent:Connect(function(k: string, x: any)
		table.insert(queue, { k, x })
	end)
	local function news()
		local q = queue
		queue = {}
		for _, e in q do
			local k, x = e[1], e[2]
			if k == "garage" then
				garage = x
				refresh()
			elseif k == "you" then
				mySlot = x
				local f = online.f[x]
				if f then
					online:kick(f)
				end
				online:enter(x, player.DisplayName, save.car)
				camS.snap = true
			elseif k == "m" then
				if captain ~= x.cap then
					captain = x.cap
				end
				if tutG then
					-- on the range: remember it for later
					online.last = x
				else
					online:hearMatch(x, mySlot)
					if x.nx and not Stage.ready[x.nx] and not Stage.busy and x.nx ~= Arena.map then
						task.spawn(function()
							pcall(Stage.build, x.nx)
						end)
					end
				end
				refresh()
			elseif k == "E" and not tutG then
				for _, n in x do
					local own = function(f: any): boolean
						return f ~= online.me
					end
					online:hear(own, table.unpack(n))
				end
			end
		end
	end
	Move.OnClientEvent:Connect(function(b: any, jav: any)
		if tutG then
			return
		end
		Wire.read(b, function(id: number, s: any, t: number)
			local f = online.f[id]
			if f and f ~= online.me then
				online:state(f, s, t)
			end
		end)
		online:javSee(jav, 0)
	end)
	Say:FireServer("hello")

	-- ---------------------------------------------------------------- menus
	local GO = Enum.KeyCode
	local function panel(w: number, h: number): any
		local p = Ui.box(gui, U(0, 48, 0.5, 34), O(w, h), 0, 0.5, Ui.INK, 0.12)
		p.Visible, p.ZIndex = false, 10
		return p
	end
	local function choose(b: any)
		if Input.GamepadEnabled and dev == "pad" then
			GuiService.SelectedObject = b
		end
	end
	local function go(s: string)
		screen = s
		for n, p in menus do
			p.Visible = n == s and (mode ~= "play")
		end
		GuiService.SelectedObject = nil
		if mode ~= "play" and menus[s] and menus[s]:GetAttribute("First") then
			local b = menus[s]:FindFirstChild(menus[s]:GetAttribute("First"))
			if b then
				choose(b)
			end
		end
	end
	local function first(p: any, b: any)
		b.Name = "First"
		p:SetAttribute("First", "First")
	end
	local enter: () -> (), lessons: () -> (), quit: () -> (), resume: () -> ()

	-- the front
	menus.front = panel(430, 330)
	Ui.text(menus.front, "SPLINTERED", O(26, 14), O(380, 66), 0, 0, 66)
	Ui.text(menus.front, "CARBON", O(26, 70), O(380, 66), 0, 0, 66, Ui.RED)
	first(menus.front, Ui.button(menus.front, "Play", O(26, 156), O(378, 50), 28, function()
		go("setup")
	end, true))
	Ui.button(menus.front, "Tutorial", O(26, 214), O(378, 42), 22, function()
		lessons()
	end)
	Ui.button(menus.front, "Controls and options", O(26, 264), O(378, 42), 22, function()
		go("options")
	end)

	-- setting up: the car, and, for whoever starts the fight, the arena
	local setup = panel(620, 548)
	menus.setup = setup
	local cars: any, arenas: any, modes: any, levels: any = {}, {}, {}, {}
	Ui.text(setup, "Pick your car", O(22, 10), O(300, 30), 0, 0, 22, Ui.DIM)
	local cn = Ui.text(setup, "", O(22, 142), O(400, 40), 0, 0, 34)
	local cd = Ui.text(setup, "", O(22, 180), O(576, 22), 0, 0, 17, Ui.DIM)
	local cl = Ui.para(setup, "", O(22, 202), O(576, 24), 18, Ui.BONE)
	local cs = Ui.para(setup, "", O(22, 226), O(576, 40), 17, Ui.ACID)
	local bars = {}
	for i, n in { "Speed", "Health", "Weight" } do
		Ui.text(setup, n, O(22 + (i - 1) * 196, 266), O(60, 20), 0, 0, 16, Ui.DIM)
		bars[i] = Ui.bar(setup, O(82 + (i - 1) * 196, 273), O(118, 8), Ui.CYAN)
	end
	local rule = Ui.text(setup, "", O(22, 288), O(576, 24), 0, 0, 17, Ui.DIM)
	local startB: any
	local function isCaptain(): boolean
		return captain == 0 or captain == player.UserId
	end
	local function send()
		if mode ~= "title" and captain == player.UserId and not tutG then
			Say:FireServer("set", { at = save.at, md = save.md, lv = save.lv, bots = save.bots ~= false })
		end
	end
	local function pickCar(k: string)
		save.car = k
		local c = Specs[k]
		cn.Text, cd.Text, cl.Text, cs.Text = c.name, c.kind .. ". Driven by " .. c.driver, "“" .. c.line .. "”", c.special .. ". " .. c.tell
		bars[1].Size, bars[2].Size, bars[3].Size = U(clamp((c.vmax - 27) / 22, 0, 1), 0, 1, 0), U(clamp(c.hp / 500, 0, 1), 0, 1, 0), U(clamp(c.mass / 4800, 0, 1), 0, 1, 0)
		if showcase then
			showcase.m.dispose()
		end
		showcase = nil
		refresh()
	end
	for i, k in Rules.ORDER do
		local col, row = (i - 1) % 5, (i - 1) // 5
		cars[k] = Ui.button(setup, Specs[k].name, O(22 + col * 117, 44 + row * 49), O(111, 44), 17, function()
			pickCar(k)
		end)
		cars[k].TextWrapped = true
	end
	local function choices(p: any, y: number, x: number): ()
		for i = 0, #Arena.KEYS do
			local col, row = i % 4, i // 4
			local b = Ui.button(p, if i == 0 then "Take turns" else Arena.Maps[Arena.KEYS[i]].name, O(x + col * 146, y + row * 35), O(140, 31), 16, function()
				save.at = i
				send()
				refresh()
			end)
			table.insert(arenas, { b = b, v = i })
		end
		for i, n in { "Free for all", "Teams" } do
			local b = Ui.button(p, n, O(x + (i - 1) * 146, y + 75), O(140, 31), 16, function()
				save.md = i - 1
				send()
				refresh()
			end)
			table.insert(modes, { b = b, v = i - 1 })
		end
		for i, l in Rules.LEVELS do
			local b = Ui.button(p, l.name, O(x + (i - 1) * 146, y + 113), O(140, 31), 16, function()
				save.lv = i
				send()
				refresh()
			end)
			table.insert(levels, { b = b, v = i })
		end
	end
	choices(setup, 316, 22)
	startB = Ui.button(setup, "Start", O(22, 476), O(430, 56), 32, function()
		enter()
	end, true)
	first(setup, startB)
	Ui.button(setup, "Back", O(462, 476), O(136, 56), 22, function()
		go(if mode == "pause" then "options" else "front")
	end)

	-- controls and options, and the pause menu
	local opt = panel(620, 546)
	menus.options = opt
	local oh = Ui.text(opt, "Controls and options", O(22, 10), O(500, 40), 0, 0, 32)
	local resumeB = Ui.button(opt, "Back", O(22, 58), O(186, 44), 22, function()
		if mode == "pause" then
			resume()
		else
			go("front")
		end
	end, true)
	first(opt, resumeB)
	local swapB = Ui.button(opt, "Change car", O(217, 58), O(186, 44), 20, function()
		if tutG then
			tutG.tut:go(tutG.tut.i + 1)
			resume()
		else
			go("setup")
		end
	end)
	local leaveB = Ui.button(opt, "Leave the fight", O(412, 58), O(186, 44), 20, function()
		quit()
	end)
	local botsB = Ui.button(opt, "Bots: on", O(22, 110), O(186, 36), 18, function()
		save.bots = save.bots == false
		send()
		refresh()
	end)
	local volB: any
	volB = Ui.button(opt, "Volume: 80%", O(217, 110), O(186, 36), 18, function()
		save.vol = if save.vol >= 1 then 0 else floor(save.vol * 5 + 1.5) / 5
		Snd.vol = save.vol
		refresh()
	end)
	Ui.button(opt, "Speed readout", O(412, 110), O(186, 36), 18, function()
		hud.meter.Visible = not hud.meter.Visible
	end)
	local KEYS = { { "Drive", "W A S D", "RT, LT, left stick" }, { "Machine guns", "Left mouse or J", "A" }, { "Fire weapon", "Right mouse or K", "B" }, { "Change weapon", "Q and E, or the wheel", "Y, D-pad" }, { "Special attack", "F", "LB" }, { "Turbo", "Shift", "X" }, { "Handbrake", "Space", "RB" }, { "Look behind", "V", "R3, right stick" }, { "Camera", "C", "View" }, { "Scores", "Tab", "D-pad up" }, { "Set the car straight", "R", "" }, { "Pause", "M", "Menu" } }
	for i, r in KEYS do
		for j, s in r do
			Ui.text(opt, s, O(({ 22, 220, 420 })[j], 154 + i * 30), O(200, 28), 0, 0, 18, if j == 1 then Ui.BONE else Ui.DIM)
		end
	end
	Ui.text(opt, "Keyboard", O(220, 156), O(200, 28), 0, 0, 16, Ui.RED)
	Ui.text(opt, "Controller", O(420, 156), O(200, 28), 0, 0, 16, Ui.RED)

	-- after the last lesson
	local done = panel(430, 300)
	menus.done = done
	Ui.text(done, "You are ready", O(26, 16), O(380, 50), 0, 0, 42)
	Ui.para(done, "That is everything. Join a fight, or stay and try every weapon on the range.", O(26, 72), O(378, 60), 19)
	first(done, Ui.button(done, "Join a fight", O(26, 144), O(378, 50), 26, function()
		quit()
		go("setup")
	end, true))
	Ui.button(done, "Keep practising", O(26, 204), O(378, 42), 20, function()
		resume()
	end)

	refresh = function()
		local mine = mode == "title" or captain == player.UserId
		for k, b in cars do
			local g = garage[k]
			local open = g == nil or g == true
			Ui.lit(b, save.car == k)
			b.Text = Specs[k].name .. (if open then "" else "\n(for sale)")
		end
		local at = if mode ~= "title" and online.synced then online.mp else save.at
		local md = if mode ~= "title" and online.synced then online.mode else save.md
		local lv = if mode ~= "title" and online.synced then online.lv else save.lv
		if not isCaptain() then
			at, md, lv, mine = online.mp, online.mode, online.lv, false
		end
		for L, v in { [arenas] = at, [modes] = md, [levels] = lv } :: any do
			for _, q in L do
				Ui.lit(q.b, q.v == v)
				q.b.Active, q.b.Selectable, q.b.AutoButtonColor = mine, mine, mine
				q.b.TextTransparency = if mine or q.v == v then 0 else 0.55
			end
		end
		rule.Text = if mine then "The arena, the rules and the bots" else "A fight is already going. Whoever started it picks the arena"
		local open = garage[save.car] == nil or garage[save.car] == true
		startB.Text = if not open then "Buy this car" elseif mode == "pause" then "Drive this car" elseif captain == 0 then "Start the fight" else "Join the fight"
		oh.Text = if mode == "pause" then "Paused" else "Controls and options"
		resumeB.Text = if mode == "pause" then "Back to it" else "Back"
		swapB.Visible = mode == "pause"
		swapB.Text = if tutG then "Skip this lesson" else "Change car"
		leaveB.Visible = mode == "pause"
		leaveB.Text = if tutG then "Leave the range" else "Leave the fight"
		botsB.Visible = mode == "pause" and captain == player.UserId and not tutG
		botsB.Text = if save.bots == false then "Bots: off" else "Bots: on"
		volB.Text = "Volume: " .. floor(save.vol * 100 + 0.5) .. "%"
	end
	enter = function()
		local g = garage[save.car]
		if g ~= nil and g ~= true then
			if g ~= 0 then
				pcall(function()
					(game:GetService("MarketplaceService") :: any):PromptGamePassPurchase(player, g)
				end)
			else
				hud:toast("This car is not for sale yet")
			end
			return
		end
		mode = "play"
		if showcase then
			showcase.m.dispose()
			showcase = nil
		end
		Say:FireServer("enter", save.car, { at = save.at, md = save.md, lv = save.lv, bots = save.bots ~= false })
		go("")
		hud.root.Visible = true
		ui.round()
		refresh()
	end
	resume = function()
		mode = "play"
		go("")
		hud.root.Visible = true
	end
	local function pause()
		if mode == "play" then
			mode = "pause"
			hud.root.Visible = false
			refresh()
			go("options")
		elseif mode == "pause" then
			resume()
		elseif screen == "setup" or screen == "options" then
			go("front")
		end
	end

	-- ---------------------------------------------------------------- the firing range
	local CHIP: any = { pad = { gas = "RT", brake = "LT", steer = "Left stick", hand = "RB", gun = "A", fire = "B", next = "Y", turbo = "X", sp = "LB", jb = "RT" }, key = { gas = "W", brake = "S", steer = "A D", hand = "Space", gun = "Left mouse", fire = "Right mouse", next = "E", turbo = "Shift", sp = "F", jb = "Shift" }, touch = { gas = "Stick up", brake = "Stick down", steer = "Stick", hand = "Slide", gun = "Guns", fire = "Fire", next = "Weapon", turbo = "Turbo", sp = "Special", jb = "Turbo" } }
	local les = Ui.box(hud.root, U(0.5, 0, 0, 74), O(560, 128), 0.5, 0, Ui.INK, 0.12)
	les.Visible = false
	local ln, lh = Ui.text(les, "", O(18, 6), O(300, 20), 0, 0, 16, Ui.DIM), Ui.text(les, "", O(18, 22), O(520, 36), 0, 0, 29)
	local lp, lk = Ui.para(les, "", O(18, 58), O(524, 46), 17, Ui.BONE), Ui.text(les, "", U(1, -18, 0, 6), O(300, 22), 1, 0, 17, Ui.ACID, Ui.R)
	local lbar = Ui.bar(les, O(18, 112), O(524, 7), Ui.CYAN)
	local mark: any = Instance.new("Part")
	Loader.flat(mark)
	mark.Shape, mark.Material, mark.Color, mark.Size, mark.CFrame, mark.Parent = Enum.PartType.Ball, Enum.Material.Neon, Ui.ACID, Vector3.new(0.9 * S, 1.6 * S, 0.9 * S), CFrame.new(0, -4000, 0), world
	local shown = ""
	local hooks: any = {}
	function hooks.show(t: any)
		local L = t:lesson()
		les.Visible, shown = true, dev
		lh.TextColor3 = Ui.BONE
		lbar.Parent.Visible = L ~= nil and L.bar == true
		lbar.Size = U(0, 0, 1, 0)
		if not L then
			ln.Text, lh.Text, lp.Text, lk.Text = "Free practice", "The range is yours", "Every weapon is out, and targets come back. Pause to leave.", ""
			return
		end
		ln.Text = "Lesson " .. t.i .. " of " .. #Tutorial.LESSONS
		lh.Text = L.t .. (if L.n then "  " .. t.n .. "/" .. L.n else "")
		lp.Text = L.s
		local c = {}
		for _, q in L.c do
			table.insert(c, CHIP[dev][q[1]] .. ": " .. q[2])
		end
		lk.Text = table.concat(c, "    ")
	end
	function hooks.tick(t: any)
		snd:play("get", nil, 0.6, 1)
		local L = t:lesson()
		if L and L.n then
			lh.Text = L.t .. "  " .. t.n .. "/" .. L.n
		end
	end
	function hooks.bar(v: number)
		lbar.Size = U(clamp(v, 0, 1), 0, 1, 0)
	end
	function hooks.pass()
		snd:play("heal", nil, 0.9, 1)
		lh.Text, lh.TextColor3 = "Nice!", Ui.ACID
	end
	function hooks.done()
		mode = "pause"
		hud.root.Visible = false
		go("done")
	end
	lessons = function()
		if showcase then
			showcase.m.dispose()
			showcase = nil
		end
		online:clear()
		online.synced = nil
		Arena.setMap("range")
		arenaChanged("range")
		mode, view = "play", 0
		tutG = Rules.new({ host = true, online = false, fx = fx, snd = snd, ui = ui, look = View.new })
		tutG.bots = false
		G = tutG
		tutG.tut = Tutorial.new(tutG, hooks)
		tutG:enter(1, player.DisplayName, save.car)
		tutG.tut:start()
		go("")
		hud.root.Visible = true
		camS.snap = true
	end
	quit = function()
		if tutG then
			tutG:clear()
			tutG = nil
			G = online
			les.Visible = false
			mark.CFrame = CFrame.new(0, -4000, 0)
			mode = "title"
			hud.root.Visible = false
			if online.last then
				table.insert(queue, 1, { "m", online.last })
			end
			Say:FireServer("hello")
			go("front")
		else
			Say:FireServer("leave")
			if online.me then
				online:kick(online.me)
				online.me = nil
			end
			mySlot = nil
			mode = "title"
			hud.root.Visible = false
			go("setup")
		end
		deathAt, javEye = nil, nil
		refresh()
	end

	-- ---------------------------------------------------------------- hands
	local touch = { x = 0, y = 0 } :: any
	local tap: any = {}
	local tapped: any = {}
	if Input.TouchEnabled and not Input.KeyboardEnabled then
		dev = "touch"
		local id: any, ox, oy = nil, 0, 0
		local pad = Ui.box(hud.root, U(0, 0, 0.35, 0), U(0.36, 0, 0.65, 0), 0, 0, Ui.INK, 1)
		pad.Active = true
		local knob = Ui.box(hud.root, O(0, 0), O(64, 64), 0.5, 0.5, Ui.BONE, 0.6)
		knob.Visible = false
		pad.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch and not id then
				id, ox, oy = i, i.Position.X, i.Position.Y
				knob.Visible = true
				knob.Position = O(ox / scale.Scale, oy / scale.Scale)
			end
		end)
		Input.InputChanged:Connect(function(i: InputObject)
			if i == id then
				local k = scale.Scale
				touch.x, touch.y = clamp((i.Position.X - ox) / (56 * k), -1, 1), clamp((oy - i.Position.Y) / (50 * k), -1, 1)
				knob.Position = O(ox / k + touch.x * 40, oy / k - touch.y * 40)
			end
		end)
		Input.InputEnded:Connect(function(i: InputObject)
			if i == id then
				id, touch.x, touch.y = nil, 0, 0
				knob.Visible = false
			end
		end)
		for i, q in { { "gun", "Guns", 84, 214, 92 }, { "fire", "Fire", 186, 206, 78 }, { "turbo", "Turbo", 78, 312, 78 }, { "hand", "Slide", 170, 292, 70 }, { "next", "Weapon", 252, 278, 64 }, { "sp", "Special", 256, 360, 64 }, { "pause", "||", 230, 640, 44 } } do
			local b = Ui.button(hud.root, q[2], U(1, -q[3] - q[5] / 2, 1, -q[4] - q[5] / 2 + 60), O(q[5], q[5]), 17, function() end)
			local r = Instance.new("UICorner")
			r.CornerRadius, r.Parent = UDim.new(0.5, 0), b
			b.BackgroundTransparency = 0.35
			b.InputBegan:Connect(function(e: InputObject)
				if e.UserInputType == Enum.UserInputType.Touch then
					tap[q[1]] = true
					if q[1] == "next" and G.me then
						G:cycle(G.me, 1)
					elseif q[1] == "sp" and G.me then
						G.me.want.sp = true
					elseif q[1] == "pause" then
						pause()
					end
				end
			end)
			b.InputEnded:Connect(function()
				tap[q[1]] = false
			end)
		end
	end
	Input.InputBegan:Connect(function(i: InputObject, used: boolean)
		local k = i.KeyCode
		if i.UserInputType == Enum.UserInputType.Keyboard then
			dev = "key"
		elseif string.sub(i.UserInputType.Name, 1, 7) == "Gamepad" then
			dev = "pad"
			if mode ~= "play" and not GuiService.SelectedObject then
				go(screen)
			end
		end
		if k == GO.ButtonStart or k == GO.M or (k == GO.ButtonB and mode ~= "play") then
			pause()
			return
		end
		if mode ~= "play" or not G.me or used and i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.MouseButton2 then
			return
		end
		-- a quick tap can begin and end between two frames. It counts all the same
		if k == GO.K or k == GO.ButtonB or i.UserInputType == Enum.UserInputType.MouseButton2 then
			tapped.fire = true
		elseif k == GO.J or k == GO.ButtonA or i.UserInputType == Enum.UserInputType.MouseButton1 then
			tapped.gun = true
		end
		if k == GO.Q or k == GO.DPadLeft then
			G:cycle(G.me, -1)
		elseif k == GO.E or k == GO.ButtonY or k == GO.DPadRight then
			G:cycle(G.me, 1)
		elseif k == GO.C or k == GO.ButtonSelect then
			view = (view + 1) % 3
		elseif k == GO.F or k == GO.ButtonL1 then
			G.me.want.sp = true
		elseif k == GO.P then
			hud.meter.Visible = not hud.meter.Visible
		elseif k == GO.R and not G.me.dead then
			G.me.b:place(G.me.b.p.x, G.me.b.p.z, G.me.b:yaw(), G.me.b.p.y + 0.5)
		end
	end)
	Input.InputChanged:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseWheel and mode == "play" and G.me then
			G:cycle(G.me, if i.Position.Z > 0 then -1 else 1)
		end
	end)
	local function dz(v: number): number
		return if abs(v) > 0.12 then math.sign(v) * ((abs(v) - 0.12) / 0.88) ^ 1.3 else 0
	end
	local function hands(dt: number)
		local me = G.me
		if not me then
			return
		end
		local c, w = me.b.ctl, me.want
		local function key(...: Enum.KeyCode): boolean
			for _, k in { ... } do
				if Input:IsKeyDown(k) then
					return true
				end
			end
			return false
		end
		local L, R, Up, Dn = key(GO.A, GO.Left), key(GO.D, GO.Right), key(GO.W, GO.Up), key(GO.S, GO.Down)
		local s = (if L then 1 else 0) - (if R then 1 else 0)
		local g, b, h = if Up then 1 else 0, if Dn then 1 else 0, if key(GO.Space) or tap.hand then 1 else 0
		local gun = key(GO.J) or tap.gun or Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		local fire = key(GO.K) or tap.fire or Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		local tu, analog, back = key(GO.LeftShift, GO.RightShift) or tap.turbo or false, false, key(GO.V)
		hud.board = key(GO.Tab)
		local lx, ly, rx, ry, rt, px, py = 0, 0, 0, 0, 0, 0, 0
		if abs(touch.x) > 0.12 then
			s, analog = -touch.x * abs(touch.x), true
		end
		if touch.x ~= 0 or touch.y ~= 0 then
			if touch.y > -0.35 then
				g = 1
			else
				b = 1
			end
		end
		local pads = Input:GetConnectedGamepads()
		local pad = #pads > 0
		for _, id in pads do
			for _, i in Input:GetGamepadState(id) do
				local q = i.KeyCode
				local down = i.UserInputState == Enum.UserInputState.Begin
				if q == GO.Thumbstick1 then
					lx, ly = i.Position.X, i.Position.Y
				elseif q == GO.Thumbstick2 then
					rx, ry = i.Position.X, i.Position.Y
				elseif q == GO.ButtonR2 then
					rt = max(rt, i.Position.Z)
				elseif q == GO.ButtonL2 then
					b = max(b, i.Position.Z)
				elseif down then
					if q == GO.ButtonR1 then
						h = 1
					elseif q == GO.ButtonA then
						gun = true
					elseif q == GO.ButtonB then
						fire = true
					elseif q == GO.ButtonX then
						tu = true
					elseif q == GO.ButtonR3 then
						back = true
					elseif q == GO.DPadUp then
						hud.board, py = true, 1
					elseif q == GO.DPadDown then
						py = -1
					elseif q == GO.DPadLeft then
						px = -1
					elseif q == GO.DPadRight then
						px = 1
					end
				end
			end
		end
		gun, fire = gun or tapped.gun or false, fire or tapped.fire or false
		tapped.gun, tapped.fire = nil, nil
		g = max(g, rt)
		if abs(lx) > 0.09 then
			s, analog = -math.sign(lx) * ((abs(lx) - 0.09) / 0.91) ^ 1.4, true
		end
		look = if back then pi elseif abs(rx) > 0.25 then -rx * 2.2 else 0
		if tu then
			g = max(g, if b > 0 then 0 else 1)
		end
		if mode ~= "play" then
			s, g, b, h, gun, fire, tu = 0, 0, 0, if tutG then 1 else 0, false, false, false
			w.sp = false
		end
		local j = me.jav
		if j then
			j.b = rt > 0.3 or tu or h > 0
			j.x = clamp((if R then 1 else 0) - (if L then 1 else 0) + touch.x + dz(lx) + dz(rx) + px, -1, 1)
			j.y = clamp((if Up then 1 else 0) - (if Dn then 1 else 0) + touch.y + dz(ly) + dz(ry) + py, -1, 1)
			hud.board, look = false, 0
		end
		if analog then
			c.steer = s
		else
			local r = (if s == 0 then 5.5 elseif math.sign(s) ~= math.sign(c.steer) and c.steer ~= 0 then 9 else 4.2) * dt
			c.steer += clamp(s - c.steer, -r, r)
		end
		c.throttle += clamp(g - c.throttle, -9 * dt, (if pad then 20 else 7) * dt)
		c.brake += clamp(b - c.brake, -14 * dt, (if pad then 24 else 13) * dt)
		c.hand, w.gun, w.fire, w.turbo = h, gun, fire, tu
	end

	-- ---------------------------------------------------------------- the camera
	local shakeT = 0
	local function camera(dt: number)
		cam.CameraType = Enum.CameraType.Scriptable
		local at, to = View.eye, View.eye + vec(0, 0, 1)
		local roll = 0
		local me = G.me
		if mode == "title" or not me then
			-- the car you have picked, turning slowly somewhere in the arena, with a fight going on behind it
			spin += dt
			if not showcase and Stage.now and Stage.now.key ~= "range" and Arena.map == Stage.now.key and #Arena.spawns > 0 then
				local s = Arena.spawns[3]
				local m = View.new(save.car, -1)
				local spec = Specs[save.car]
				local Vehicle = need("Vehicle")
				local b = Vehicle.new(spec, true)
				b:place(s.x, s.z, 0)
				showcase = { m = m, map = Arena.map, f = { spec = spec, b = b, tyaw = 0, lean = 0, car = save.car }, at = b.p, yaw = s.yaw }
				m.show(true)
			elseif showcase and showcase.map ~= Arena.map then
				showcase.m.dispose()
				showcase = nil
			end
			if showcase then
				local c, b = showcase.f.spec, showcase.f.b
				local y = showcase.yaw + 0.5 + spin * 0.3
				b.l, b.u, b.f = vec(cos(y), 0, -sin(y)), vec(0, 1, 0), vec(sin(y), 0, cos(y))
				b.p = showcase.at
				b.st = sin(spin * 0.6) * 0.35
				local D = max(4.8, (c.zF - c.zR) * 1.3 + c.roof * 0.6)
				local a = showcase.yaw + 0.3 + sin(spin * 0.11) * 0.25
				at = b.p + vec(sin(a) * D, 1.35 + c.roof * 0.25, cos(a) * D)
				at = vec(at.x, max(at.y, ground(at.x, at.z, at.y + 0.5) + 0.5), at.z)
				-- stand it to the right of the menu
				local side = vec(cos(a), 0, -sin(a))
				to = b.p + vec(0, c.roof * 0.45, 0) - side * (D * 0.34)
				camS.fov = 50
			end
			camS.snap = true
		else
			local b, s = me.b, me.spec
			local J = me.jav
			if J and not me.dead then
				local up = J.t < 1.3
				local q = J.p - J.d * 6 + vec(0, if up then 1.2 else 3.1, 0)
				if up then
					q -= vec(sin(J.yaw) * 7, 0, cos(J.yaw) * 7)
				end
				at = View.eye + (q - View.eye) * (1 - exp(-(if up then 5 else 16) * dt))
				local l = J.p + J.d * (if up then 2 else 22)
				camS.look = if J.seen then camS.look + (l - camS.look) * (1 - exp(-11 * dt)) else l
				J.seen = true
				to = camS.look
				camS.fov = damp(camS.fov, if up then 70 else 62, 4, dt)
				camS.snap = true
			elseif javEye and not me.dead then
				javEye.t -= dt
				at, to = javEye.p, javEye.at
				if javEye.t <= 0 then
					javEye = nil
				end
			elseif deathAt and me.dead then
				spin += dt * 0.4
				javEye = nil
				at = deathAt + vec(sin(spin) * 11, 5.5, cos(spin) * 11)
				local d = deathAt + vec(0, 2, 0)
				local u = ray(d.x, d.y, d.z, at.x, at.y, at.z)
				if u < 1 then
					at = d + (at - d) * (u * 0.9)
				end
				at = View.eye + (at - View.eye) * (1 - exp(-3 * dt))
				to = deathAt + vec(0, 1, 0)
			else
				local v, yaw = mag(b.v), b:yaw()
				local mv = if v > 5 and b:vf() > 2 then atan2(b.v.x, b.v.z) else yaw
				local wy = yaw + clamp(wrap(mv - yaw), -0.5, 0.5) * 0.45
				local on = b:grounded()
				if camS.snap then
					camS.yaw, camS.h = wy, b.p.y
				end
				camS.yaw = wrap(camS.yaw + wrap(wy - camS.yaw) * (1 - exp(-(if on then 7.5 else 3) * dt)))
				camS.h = damp(camS.h, b.p.y, if on then 14 else 9, dt)
				local L, H = s.zF - s.zR, s.roof
				local y = camS.yaw + look
				if view == 2 then
					at = b.p + b:out(vec(0, H + 0.28, 0.2))
					local f = if look ~= 0 then vec(sin(y), 0, cos(y)) else b.f
					to = at + f * 10 - vec(0, 0.35, 0)
				else
					local far, up = if view == 0 then L * 1.32 + 1.9 else L * 1.9 + 3, if view == 0 then H + 0.95 else H + 2.1
					local ty, k = camS.h + H * 0.62 + 0.5, 1 + v * 0.004
					at = vec(b.p.x - sin(y) * far * k, camS.h + up, b.p.z - cos(y) * far * k)
					local u = ray(b.p.x, ty, b.p.z, at.x, at.y, at.z)
					if u < 1 then
						local o = vec(b.p.x, ty, b.p.z)
						at = o + (at - o) * max(0.12, u - 0.08)
					end
					at = vec(at.x, max(at.y, ground(at.x, at.z, at.y + 0.5) + 0.5), at.z)
					to = vec(b.p.x + sin(y) * 7, ty + 0.15, b.p.z + cos(y) * 7)
				end
				local q = clamp((v - 12) / 36, 0, 1)
				camS.fov = damp(camS.fov, 66 + q * q * (3 - 2 * q) * 12 + (if b.turbo then 9 else 0), 5, dt)
				camS.snap = false
			end
		end
		View.eye, View.fov, Snd.ear, fx.eye = at, camS.fov, at, at
		local cf = CFrame.lookAt(at * S :: any, to * S :: any)
		shakeT += dt
		local k = if mode == "title" then 0 else fx.shake * fx.shake
		if k > 0.0004 then
			cf = cf * CFrame.new(sin(shakeT * 61) * k * 0.35 * S, sin(shakeT * 73 + 1) * k * 0.35 * S, 0) * CFrame.Angles(sin(shakeT * 67) * k * 0.022, 0, sin(shakeT * 53 + 2) * k * 0.05 + roll)
		end
		cam.CFrame, cam.FieldOfView = cf, camS.fov
		fx.cam = cf
		return cf
	end

	-- ---------------------------------------------------------------- how it runs, by Roblox's own count
	local stats: any = game:GetService("Stats")
	local mt, mn, worst, work = 0, 0, 0, 0
	local function measure(dt: number, mine: number)
		mt, mn, worst, work = mt + dt, mn + 1, max(worst, dt), work + mine
		if mt < 0.5 then
			return
		end
		if hud.meter.Visible then
			local function n(k: string, m: number, f: string): string
				local ok, v = pcall(function()
					return stats[k]
				end)
				return if ok and type(v) == "number" then string.format(f, v * m) else "?"
			end
			hud.meter.Text = string.format("%.0f fps, slowest frame %.0f ms\ngame code %.1f ms\ndrawing: processor %s ms, graphics card %s ms\n%s draw calls, %s triangles", mn / mt, worst * 1000, work / mn * 1000, n("RenderCPUFrameTime", 1000, "%.1f"), n("RenderGPUFrameTime", 1000, "%.1f"), n("SceneDrawcallCount", 1, "%.0f"), n("SceneTriangleCount", 1, "%.0f"))
		end
		mt, mn, worst, work = 0, 0, 0, 0
	end

	-- ---------------------------------------------------------------- go
	local moved = 0
	local lastError: any = nil
	local function frame(real: number)
		local began = os.clock()
		if not building then
			news()
			if want and not building then
				local k = want :: string
				want = nil
				if not Stage.now or Stage.now.key ~= k then
					if Stage.ready[k] then
						arenaChanged(k)
					else
						building = true
						cover.Visible = true
						task.spawn(function()
							local ok, e = pcall(arenaChanged, k)
							if not ok then
								building = false
								note.Text = "That arena would not build:\n" .. string.sub(tostring(e), 1, 300)
								warn("Splintered Carbon: " .. tostring(e))
							end
						end)
					end
				end
			end
		end
		if building or not Stage.now then
			if online.me then
				online.me.hold = true
			end
			return
		end
		if online.me and online.me.hold then
			online.me.hold = nil
		end
		local dt = min(real, 0.05)
		time += dt
		Input.MouseIconEnabled = mode ~= "play"
		hands(dt)
		if not (mode == "pause" and tutG) then
			G:step(dt)
			if tutG and mode == "play" then
				tutG.tut:step(dt)
				if dev ~= shown and tutG.tut.wait <= 0 then
					hooks.show(tutG.tut)
				end
			end
		end
		fx:step(dt)
		local cf = camera(dt)
		if showcase then
			showcase.m.pose(showcase.f, dt, false, false)
		end
		Stage.pickups(if tutG then tutG.tut.pads else Arena.pads, fx, time, View.eye)
		Stage.step(cf, time)
		Stage.life(fx, dt, time, View.eye)
		if tutG then
			local m = tutG.tut.mark
			View.put(mark, if m then CFrame.new((m + vec(0, sin(time * 4) * 0.35, 0)) * S :: any) else CFrame.new(0, -4000, 0))
		end
		View.flush()
		if mode ~= "title" and G.me then
			hud:step(dt, { G = G, cam = cam, yaw = camS.yaw, look = look, time = time, chips = CHIP[dev], scale = scale.Scale, hideCross = javEye ~= nil or view == 2 and look ~= 0 })
		end
		-- the engines: yours and the two nearest
		local near = {}
		for _, f in G:list() do
			if not f.dead and not f.dummy and f ~= G.me then
				table.insert(near, f)
			end
		end
		table.sort(near, function(a, b)
			return mag(a.b.p - View.eye) < mag(b.b.p - View.eye)
		end)
		if mode == "title" then
			table.clear(near)
		elseif G.me and not G.me.dead then
			table.insert(near, 1, G.me)
		end
		snd:engines(near)
		dark *= exp(-2.6 * dt)
		zap *= exp(-3 * dt)
		local me = G.me
		local low = if me and not me.dead and mode ~= "title" and me.hp / me.max < 0.3 then 0.15 + 0.07 * sin(time * 6) else 0
		wash.Brightness = if mode == "title" then 0 else clamp(fx.flash, 0, 0.35)
		wash.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(1, 0.42, 0.36), clamp(if mode == "title" then 0 else dark + low, 0, 0.7))
		wash.Saturation = if me and me.emp > 0 and mode ~= "title" then -0.6 else -zap
		-- what the others need to know
		if not tutG then
			if #events > 0 then
				Say:FireServer("E", events)
				events = {}
			end
			moved += dt
			if online.me and moved > 0.05 then
				moved = 0
				local j = online.me.jav
				Move:FireServer(Wire.pack({ online.me }), if j then { j.p, j.d } else nil)
			end
		else
			table.clear(events)
		end
		measure(real, os.clock() - began)
	end
	-- wait for the server's first word, then build whatever arena is up
	progress(0.08, "Finding the fight")
	local t0 = os.clock()
	while #queue == 0 and os.clock() - t0 < 20 do
		task.wait(0.05)
	end
	news()
	arenaChanged(Arena.map)
	want = nil
	pickCar(save.car)
	go("front")
	-- Roblox starts a frame even while the last one is still waiting for something. Never two at once
	local inside = false
	Run:BindToRenderStep("SplinteredCarbon", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		if inside then
			return
		end
		inside = true
		local ok, e = pcall(frame, dt)
		inside = false
		if not ok and e ~= lastError then
			lastError = e
			warn("Splintered Carbon: " .. tostring(e))
		end
	end)
	-- In Studio only, for trying things out: 1 to 9 hand you a weapon, 0 fills your special, minus skips a lesson, equals brings you down to 60 health, a square bracket puts you behind the nearest car
	if Run:IsStudio() then
		local K: any = { [GO.One] = 1, [GO.Two] = 2, [GO.Three] = 3, [GO.Four] = 4, [GO.Five] = 5, [GO.Six] = 6, [GO.Seven] = 7, [GO.Eight] = 8, [GO.Nine] = 9 }
		Input.InputBegan:Connect(function(i: InputObject, used: boolean)
			local me, k = G.me, i.KeyCode
			if used or not me or mode ~= "play" then
				return
			end
			if K[k] then
				local w = Rules.WK[K[k]]
				me.am[w], me.sel = 9, w
			elseif k == GO.Zero then
				me.sp = 1
			elseif k == GO.RightBracket then
				local b, d = nil :: any, 1e9
				for _, f in G:list() do
					local D = mag(f.b.p - me.b.p)
					if f ~= me and not f.dead and D < d then
						b, d = f.b, D
					end
				end
				if b then
					me.b:place(b.p.x - b.f.x * 13, b.p.z - b.f.z * 13, b:yaw(), b.p.y + 0.5)
					camS.snap = true
				end
			elseif k == GO.Equals then
				me.hp = 60
			elseif k == GO.Minus and tutG then
				tutG.tut:go(tutG.tut.i + 1)
			end
		end)
	end
end

local okay, failure = xpcall(main, function(e)
	return tostring(e) .. "\n" .. debug.traceback()
end)
if not okay then
	local s = tostring(failure)
	warn("Splintered Carbon: " .. s)
	cover.Visible, track.Visible = true, false
	note.Size, note.Position = U(0.86, 0, 0.4, 0), U(0.5, 0, 0.7, 0)
	local low = string.lower(string.split(s, "\n")[1])
	if string.find(low, "permission") or string.find(low, "enable") or string.find(low, "not allowed") then
		note.Text = "Roblox stopped this place from building its meshes.\nIn Studio, open File, Experience Settings, Security, and turn on Allow Mesh / Image APIs. Then press Play again. If it is on already, please send me this:\n\n" .. string.sub(s, 1, 400)
	else
		note.Text = "Something went wrong. Please send me this:\n\n" .. string.sub(s, 1, 500)
	end
end
