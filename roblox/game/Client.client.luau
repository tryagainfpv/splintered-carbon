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
local title = over(Ui.text(cover, "SPLINTERED CARBON", U(0.5, 0, 0.42, 0), U(0.9, 0, 0, 80), 0.5, 0.5, 72, Ui.BONE, Ui.M))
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
	-- ---------------------------------------------------------------- light: the arenas have theirs painted in, and the sun is for the cars (see Look)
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
	local Arena, Rules, Specs, Look, Loader, View, Stage, Fx, Hud, Snd, Wire = need("Arena"), need("Rules"), need("CarSpecs"), need("Look"), need("Loader"), need("View"), need("Stage"), need("Fx"), need("Hud"), need("Snd"), need("Wire")
	local Binds, Menu = need("Binds"), need("Menu")
	local Say, Move = SC:WaitForChild("Say"), SC:WaitForChild("Move")
	local S = Loader.S
	local ground, ray = Arena.ground, Arena.ray
	local F, has = Rules.F, Rules.has
	local world = Instance.new("Folder")
	world.Name, world.Parent = "SplinteredCarbon", workspace

	progress(0.02, "Unpacking the cars")
	local pack = Loader.open(SC:WaitForChild("Cars"))
	-- the title as soon as there is one. Plain letters stand in until then
	local logo = pack.picture("logo")
	over(Ui.logo(cover, logo, U(0.5, 0, 0.5, -28), 620, 0.5, 1))
	title.Visible = false
	pack.fill(function(k)
		progress(0.04 + 0.9 * k, "Building the cars and weapons")
	end)
	for _, k in Arena.KEYS do
		pack.picture("pic_" .. k)
	end
	progress(0.96, "Mixing the explosives")
	View.setup(pack, world)
	local fx = Fx.new(world, pack)
	local snd = Snd.new(world)
	Stage.setup(SC:WaitForChild("Arenas"), world)

	-- ---------------------------------------------------------------- the state of things
	local save: any = { car = "ironwake", vol = 0.8, eng = 1, fxv = 1, q = "auto", meter = false }
	local mode = "title" -- title: the first screen. play: in a match. stop: the options are open during one
	local G: any
	local view, look, dev = 0, 0, "key"
	local camS = { yaw = 0, h = 0, fov = 64, snap = true, look = vec(0, 0, 0) }
	local deathAt: vector?, javEye: any = nil, nil
	local spin, time, dark, zap = 0, 0, 0, 0
	local building = false
	local showcase: any = nil
	local hud = Hud.new(gui)
	local events: { any } = {}
	local mySlot: number? = nil
	local FREE: any = { ironwake = true, tensile = true, warhorse = true }
	local menu: any

	-- ---------------------------------------------------------------- what the fight tells the glass
	local function arenaChanged(key: string)
		if Stage.now and Stage.now.key == key then
			return
		end
		if not Stage.ready[key] then
			building = true
			cover.Visible = true
			progress(0.02, "Building " .. Arena.Maps[key].name)
			Stage.build(key, progress)
		end
		Stage.show(key, fx)
		hud:map(Stage.now.chart)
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
		if mode ~= "title" then
			hud:say(Arena.Maps[Arena.map].name, "First to " .. Rules.GOAL[0] .. " wrecks", 2.6)
			if menu.screen == "rest" then
				menu:show("")
				hud.root.Visible = true
			end
		end
	end
	function ui.results()
		if mode ~= "title" then
			menu:results(G, Hud.order(G))
			mode = "play"
			hud.root.Visible = false
			menu:show("rest")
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
		if t ~= G.me then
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

	G = Rules.new({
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

	-- ---------------------------------------------------------------- the server speaks
	local queue: { any } = {}
	Say.OnClientEvent:Connect(function(k: string, x: any, y: any)
		table.insert(queue, { k, x, y })
	end)
	local apply: () -> ()
	local pickCar: (string) -> ()
	local changed: () -> ()
	local function news()
		local q = queue
		queue = {}
		for _, e in q do
			local k, x = e[1], e[2]
			if k == "garage" then
				menu.garage = x
				menu:refresh()
			elseif k == "prefs" then
				-- how this player left things last time
				for _, n in { "vol", "eng", "fxv" } do
					if type(x[n]) == "number" then
						save[n] = clamp(x[n], 0, 1)
					end
				end
				if x.q == "auto" or x.q == "low" or x.q == "med" or x.q == "high" then
					save.q = x.q
				end
				if table.find(Rules.ORDER, x.car) then
					pickCar(x.car)
				end
				Binds.load(x.key, x.pad)
				changed()
			elseif k == "you" then
				mySlot = x
				local f = G.f[x]
				if f then
					G:kick(f)
				end
				G:enter(x, player.DisplayName, e[3])
				camS.snap = true
			elseif k == "m" then
				G:hearMatch(x, mySlot)
				-- the next arena is made ready while the scores are up
				if x.nx and not Stage.ready[x.nx] and not Stage.busy and x.nx ~= Arena.map then
					task.spawn(function()
						local ok, err = pcall(Stage.build, x.nx)
						if not ok then
							warn("Splintered Carbon: " .. tostring(err))
						end
					end)
				end
			elseif k == "E" then
				for _, n in x do
					G:hear(function(f: any): boolean
						return f ~= G.me
					end, table.unpack(n))
				end
			end
		end
	end
	Move.OnClientEvent:Connect(function(b: any, jav: any)
		Wire.read(b, function(id: number, s: any, t: number)
			local f = G.f[id]
			if f and f ~= G.me then
				G:state(f, s, t)
			end
		end)
		G:javSee(jav, 0)
	end)

	-- ---------------------------------------------------------------- the screens
	local GO = Enum.KeyCode
	local later = 0
	function changed()
		Snd.vol, Snd.eng, Snd.fx = save.vol, save.eng, save.fxv
		apply()
		hud.meter.Visible = save.meter
		-- told to the server a moment after the last change
		later += 1
		local n = later
		task.delay(1.5, function()
			if n == later then
				Say:FireServer("prefs", { vol = save.vol, eng = save.eng, fxv = save.fxv, q = save.q, car = save.car, key = Binds.key, pad = Binds.pad })
			end
		end)
	end
	function pickCar(k: string)
		save.car = k
		if showcase then
			showcase.m.dispose()
			showcase = nil
		end
		menu:refresh()
	end
	local function play()
		if not menu:owns(save.car) then
			local id = menu.garage[save.car]
			if type(id) == "number" and id > 0 then
				pcall(function()
					(game:GetService("MarketplaceService") :: any):PromptGamePassPurchase(player, id)
				end)
			end
			return
		end
		-- (the car on show goes away in camera(), once the server has given you a real one)
		Say:FireServer("car", save.car)
		mode = "play"
		menu:show("")
		hud.root.Visible = true
		if G.over > 0 then
			ui.results()
		else
			ui.round()
		end
		changed()
	end
	-- out of the options, to wherever they were opened from
	local function resume()
		if mode == "title" then
			menu:show("front")
		elseif G.over > 0 then
			mode = "play"
			menu:show("rest")
		else
			mode = "play"
			menu:show("")
			hud.root.Visible = true
		end
	end
	local function pause()
		if menu.screen == "options" then
			resume()
		else
			if mode ~= "title" then
				mode = "stop"
			end
			hud.root.Visible = false
			menu:show("options")
		end
	end
	menu = Menu.new({
		gui = gui, save = save, order = Rules.ORDER, maps = Arena.Maps, free = FREE, changed = changed, play = play, resume = resume,
		picture = function(k: string): any
			return pack.picture(if k == "logo" then k else "pic_" .. k)
		end,
		car = function(k: string)
			pickCar(k)
			if mode ~= "title" and menu:owns(k) then
				Say:FireServer("car", k)
				changed()
			end
		end,
		vote = function(i: number)
			Say:FireServer("vote", i)
		end,
		pad = function(): boolean
			return dev == "pad"
		end,
	})
	local function chips(): any
		local pad = dev == "pad"
		return if dev == "touch" then { steer = "Stick", jb = "Turbo", fire = "Fire" } else { steer = if pad then "Left stick" else Binds.label("left", false) .. " " .. Binds.label("right", false), jb = Binds.label(if pad then "gas" else "turbo", pad), fire = Binds.label("fire", pad) }
	end
	Say:FireServer("hello")

	-- ---------------------------------------------------------------- hands
	local touch = { x = 0, y = 0 } :: any
	local tap: any = {}
	local tapped: any = {}
	if Input.TouchEnabled and not Input.KeyboardEnabled then
		dev = "touch"
		hud:thumbs()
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
	-- things that happen once, at a press
	Input.InputBegan:Connect(function(i: InputObject, used: boolean)
		local k = i.KeyCode
		local mouse = string.sub(i.UserInputType.Name, 1, 5) == "Mouse"
		if i.UserInputType == Enum.UserInputType.Keyboard then
			dev = "key"
		elseif string.sub(i.UserInputType.Name, 1, 7) == "Gamepad" then
			dev = "pad"
			menu:choose()
		end
		if menu.catch and not (mouse and used) then
			menu:key(i)
			return
		end
		if k == GO.ButtonStart or k == GO.M or (k == GO.ButtonB and menu.screen == "options") then
			pause()
			return
		end
		if menu.screen ~= "" or not G.me or used and not mouse then
			return
		end
		local id = Binds.of(i)
		-- a quick tap can begin and end between two frames. It counts all the same
		if id == "gun" or id == "fire" then
			tapped[id] = true
		elseif id == "prev" then
			G:cycle(G.me, -1)
		elseif id == "next" then
			G:cycle(G.me, 1)
		elseif id == "cam" then
			view = (view + 1) % 3
		elseif id == "sp" then
			G.me.want.sp = true
		elseif id == "right_up" and not G.me.dead and not G.me.jav then
			G.me.b:place(G.me.b.p.x, G.me.b.p.z, G.me.b:yaw(), G.me.b.p.y + 0.5)
		end
	end)
	Input.InputChanged:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseWheel and menu.screen == "" and G.me then
			G:cycle(G.me, if i.Position.Z > 0 then -1 else 1)
		end
	end)
	local function dz(v: number): number
		return if abs(v) > 0.12 then math.sign(v) * ((abs(v) - 0.12) / 0.88) ^ 1.3 else 0
	end
	local value, held = Binds.value, Binds.held
	local function hands(dt: number)
		local me = G.me
		if not me then
			return
		end
		local c, w = me.b.ctl, me.want
		local lx, ly, rx, ry, pad = Binds.read()
		local L, R = held("left"), held("right")
		local s = (if L then 1 else 0) - (if R then 1 else 0)
		local g, b, h = value("gas"), value("brake"), if held("hand") or tap.hand then 1 else 0
		local gun, fire, tu = held("gun") or tap.gun or tapped.gun or false, held("fire") or tap.fire or tapped.fire or false, held("turbo") or tap.turbo or false
		tapped.gun, tapped.fire = nil, nil
		hud.board = held("board")
		local analog = false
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
		if abs(lx) > 0.09 then
			s, analog = -math.sign(lx) * ((abs(lx) - 0.09) / 0.91) ^ 1.4, true
		end
		look = if held("back") then pi elseif abs(rx) > 0.25 then -rx * 2.2 else 0
		local j = me.jav
		if j then
			j.b = tu or h > 0 or dev == "pad" and g > 0.3
			j.x = clamp((if R then 1 else 0) - (if L then 1 else 0) + touch.x + dz(lx) + dz(rx), -1, 1)
			j.y = clamp((if dev == "pad" then 0 else g - b) + touch.y + dz(ly) + dz(ry), -1, 1)
			hud.board, look = false, 0
		end
		if tu then
			g = max(g, if b > 0 then 0 else 1)
		end
		if menu.screen ~= "" then
			s, g, b, h, gun, fire, tu = 0, 0, 0, 0, false, false, false
			w.sp = false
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
			if showcase then
				showcase.m.dispose()
				showcase = nil
			end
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
	-- the longest each part of a frame has taken lately
	local clock, slow, bad = 0, {} :: { [string]: number }, {} :: { [string]: number }
	local function mark(name: string)
		local t = os.clock()
		slow[name] = max(slow[name] or 0, t - clock)
		clock = t
	end
	-- quality: 1 low, 2 medium, 3 high. Auto starts high and finds its own level
	local level, steady = 3, 0
	function apply()
		level = ({ low = 1, med = 2, high = 3 } :: any)[save.q] or level
		fx.k, View.FAR = ({ 0.4, 0.7, 1 })[level], ({ 22, 34, 46 })[level]
		bloom.Enabled = level > 1
	end
	local function measure(dt: number, mine: number)
		mt, mn, worst, work = mt + dt, mn + 1, max(worst, dt), work + mine
		if mt < 0.5 then
			return
		end
		if save.q == "auto" and not building then
			local fps = mn / mt
			steady = if fps < 48 then min(steady, 0) - 1 elseif fps > 57 then max(steady, 0) + 1 else 0
			if steady <= -5 and level > 1 or steady >= 60 and level < 3 then
				level += if steady < 0 then -1 else 1
				steady = if steady < 0 then 0 else -40
				apply()
			end
		end
		if hud.meter.Visible then
			local function n(k: string, m: number, f: string): string
				local ok, v = pcall(function()
					return stats[k]
				end)
				return if ok and type(v) == "number" then string.format(f, v * m) else "?"
			end
			local L = {}
			for k, v in slow do
				bad[k] = max((bad[k] or 0) * 0.85, v)
				table.insert(L, string.format("%s %.1f", k, bad[k] * 1000))
			end
			table.sort(L)
			hud.meter.Text = string.format("%.0f fps, slowest frame %.0f ms, quality %d\ngame code %.1f ms. Longest: %s\ndrawing: processor %s ms, graphics card %s ms\n%s draw calls, %s triangles", mn / mt, worst * 1000, level, work / mn * 1000, table.concat(L, ", "), n("RenderCPUFrameTime", 1000, "%.1f"), n("RenderGPUFrameTime", 1000, "%.1f"), n("SceneDrawcallCount", 1, "%.0f"), n("SceneTriangleCount", 1, "%.0f"))
		end
		table.clear(slow)
		mt, mn, worst, work = 0, 0, 0, 0
	end

	-- ---------------------------------------------------------------- go
	local moved = 0
	local lastError: any = nil
	local function frame(real: number)
		local began = os.clock()
		clock = began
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
			if G.me then
				G.me.hold = true
			end
			return
		end
		if G.me and G.me.hold then
			G.me.hold = nil
		end
		local dt = min(real, 0.05)
		time += dt
		Input.MouseIconEnabled = menu.screen ~= ""
		hands(dt)
		mark("rest")
		G:step(dt)
		mark("rules")
		fx:step(dt)
		mark("effects")
		local cf = camera(dt)
		mark("camera")
		if showcase then
			showcase.m.pose(showcase.f, dt, false, false)
		end
		Stage.pickups(Arena.pads, fx, time, View.eye)
		Stage.step(cf, time)
		if fx.k > 0.5 then
			Stage.life(fx, dt, time, View.eye)
		end
		mark("arena")
		View.flush()
		mark("move")
		if menu.screen == "rest" then
			menu:step(G, Rules.LOCK)
		end
		if mode ~= "title" and G.me then
			hud:step(dt, { G = G, cam = cam, yaw = camS.yaw, look = look, time = time, chips = chips(), scale = scale.Scale, hideCross = javEye ~= nil or view == 2 and look ~= 0 })
		end
		mark("glass")
		-- the engines: yours and the two nearest
		local near = {}
		for _, f in G:list() do
			if not f.dead and f ~= G.me then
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
		snd:step(dt, near, if mode ~= "title" and G.me and not G.me.dead then G.me else nil, G:list(), F, if Stage.now.key == "deadstick" then Stage.rotor else nil, ({ whiteout = 0.6, deadstick = 0.3, breaker = 0.25 } :: any)[Stage.now.key] or 0)
		dark *= exp(-2.6 * dt)
		zap *= exp(-3 * dt)
		local me = G.me
		local low = if me and not me.dead and mode ~= "title" and me.hp / me.max < 0.3 then 0.15 + 0.07 * sin(time * 6) else 0
		wash.Brightness = if mode == "title" then 0 else clamp(fx.flash, 0, 0.35)
		wash.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(1, 0.42, 0.36), clamp(if mode == "title" then 0 else dark + low, 0, 0.7))
		wash.Saturation = if me and me.emp > 0 and mode ~= "title" then -0.6 else -zap
		-- what the others need to know
		if #events > 0 then
			Say:FireServer("E", events)
			events = {}
		end
		moved += dt
		if G.me and moved >= 0.032 then
			moved = min(moved - 0.032, 0.03)
			local j = G.me.jav
			Move:FireServer(Wire.pack({ G.me }, G.t), if j then { j.p, j.d } else nil)
		end
		mark("rest")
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
	menu:show("front")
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
	-- In Studio only, for trying things out: 1 to 9 hand you a weapon, 0 fills your special, equals brings you down to 60 health, a square bracket puts you behind the nearest car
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
			elseif k == GO.Minus then
				snd:report()
				-- fifteen seconds of frames: how many, and the slow ones
				local list, last = {}, os.clock()
				local c: RBXScriptConnection
				c = Run.Heartbeat:Connect(function()
					local n = os.clock()
					table.insert(list, (n - last) * 1000)
					last = n
				end)
				task.delay(15, function()
					c:Disconnect()
					local sum = 0
					for _, v in list do
						sum += v
					end
					table.sort(list)
					local stats: any = game:GetService("Stats")
					print(string.format("frames a second %.0f, 1 in 100 slower than %.1f ms, worst %.1f ms, drawn in %d calls, %d triangles", #list / sum * 1000, list[math.ceil(#list * 0.99)], list[#list], stats.SceneDrawcallCount, stats.SceneTriangleCount))
				end)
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
