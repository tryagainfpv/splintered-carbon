--!optimize 2
-- Which button does what, on the keyboard and on the controller, and what is being held down
local Input = game:GetService("UserInputService")
local Binds: any = {}
-- id, what it is called, the key, the controller button
Binds.LIST = {
	{ "gas", "Accelerate", "W", "ButtonR2" },
	{ "brake", "Brake and reverse", "S", "ButtonL2" },
	{ "left", "Steer left", "A", "" },
	{ "right", "Steer right", "D", "" },
	{ "hand", "Handbrake", "Space", "ButtonR1" },
	{ "gun", "Machine guns", "MouseButton1", "ButtonA" },
	{ "fire", "Fire weapon", "MouseButton2", "ButtonB" },
	{ "next", "Next weapon", "E", "ButtonY" },
	{ "prev", "Last weapon", "Q", "DPadLeft" },
	{ "sp", "Special attack", "F", "ButtonL1" },
	{ "turbo", "Turbo", "LeftShift", "ButtonX" },
	{ "back", "Look behind", "V", "ButtonR3" },
	{ "cam", "Change camera", "C", "ButtonSelect" },
	{ "board", "Scores", "Tab", "DPadUp" },
	{ "right_up", "Set the car straight", "R", "DPadDown" },
}
Binds.key, Binds.pad = {}, {}
-- these always work as well
local ALSO: any = { gas = { "Up" }, brake = { "Down" }, left = { "Left" }, right = { "Right" }, gun = { "J" }, fire = { "K" }, turbo = { "RightShift" }, next = { "DPadRight" } }
function Binds.reset()
	for _, q in Binds.LIST do
		Binds.key[q[1]], Binds.pad[q[1]] = q[3], q[4]
	end
end
Binds.reset()
-- what the player had last time. Anything that is not a button is left out
function Binds.load(k: any, p: any)
	for _, q in Binds.LIST do
		for _, w in { { Binds.key, k }, { Binds.pad, p } } do
			local v = type(w[2]) == "table" and w[2][q[1]]
			if type(v) == "string" and (v == "" or v == "MouseButton1" or v == "MouseButton2" or v == "MouseButton3" or pcall(function()
				return (Enum.KeyCode :: any)[v]
			end)) then
				w[1][q[1]] = v
			end
		end
	end
end
-- the name of the button behind an input
function Binds.name(i: InputObject): string
	local t = i.UserInputType.Name
	return if string.sub(t, 1, 5) == "Mouse" then t else i.KeyCode.Name
end
function Binds.of(i: InputObject): string?
	local n = Binds.name(i)
	for id, k in Binds.key do
		if k == n then
			return id
		end
	end
	for id, k in Binds.pad do
		if k == n then
			return id
		end
	end
	for id, L in ALSO do
		if table.find(L, n) then
			return id
		end
	end
	return nil
end
-- gives an action a new button, and takes that button away from whatever had it
function Binds.set(id: string, name: string, pad: boolean)
	local T = if pad then Binds.pad else Binds.key
	for q, k in T do
		if k == name then
			T[q] = T[id]
		end
	end
	T[id] = name
end
local function down(n: string): boolean
	if n == "" then
		return false
	elseif string.sub(n, 1, 5) == "Mouse" then
		return Input:IsMouseButtonPressed((Enum.UserInputType :: any)[n])
	end
	return Input:IsKeyDown((Enum.KeyCode :: any)[n])
end
local held: { [string]: number } = {}
local on = false
-- once a frame: the controller, triggers and all. Gives the two sticks
function Binds.read(): (number, number, number, number, boolean)
	table.clear(held)
	local lx, ly, rx, ry = 0, 0, 0, 0
	local pads = Input:GetConnectedGamepads()
	on = #pads > 0
	for _, id in pads do
		for _, i in Input:GetGamepadState(id) do
			local n = i.KeyCode.Name
			if n == "Thumbstick1" then
				lx, ly = i.Position.X, i.Position.Y
			elseif n == "Thumbstick2" then
				rx, ry = i.Position.X, i.Position.Y
			elseif n == "ButtonR2" or n == "ButtonL2" then
				held[n] = math.max(held[n] or 0, i.Position.Z)
			elseif i.UserInputState == Enum.UserInputState.Begin then
				held[n] = 1
			end
		end
	end
	return lx, ly, rx, ry, on
end
-- how far down it is, 0 to 1
function Binds.value(id: string): number
	if down(Binds.key[id]) then
		return 1
	end
	for _, n in ALSO[id] or {} do
		if (held[n] or 0) > 0.3 or string.sub(n, 1, 4) ~= "DPad" and down(n) then
			return 1
		end
	end
	return held[Binds.pad[id]] or 0
end
function Binds.held(id: string): boolean
	return Binds.value(id) > 0.3
end
local NICE: any = { MouseButton1 = "Left mouse", MouseButton2 = "Right mouse", MouseButton3 = "Middle mouse", ButtonR2 = "RT", ButtonL2 = "LT", ButtonR1 = "RB", ButtonL1 = "LB", ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y", ButtonR3 = "Right stick in", ButtonL3 = "Left stick in", ButtonSelect = "View", ButtonStart = "Menu", DPadUp = "D-pad up", DPadDown = "D-pad down", DPadLeft = "D-pad left", DPadRight = "D-pad right", LeftShift = "Left Shift", RightShift = "Right Shift", LeftControl = "Left Ctrl", [""] = "Stick" }
function Binds.label(id: string, pad: boolean): string
	local n = (if pad then Binds.pad else Binds.key)[id]
	return NICE[n] or n
end
return Binds
