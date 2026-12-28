--!optimize 2
-- Small helpers to put things on the glass. Everything is laid out for a screen 720 high and scaled to fit
local Ui: any = {}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Ui.BONE, Ui.INK, Ui.RED, Ui.CYAN, Ui.ACID, Ui.DIM, Ui.PLUM = rgb(241, 232, 218), rgb(13, 9, 15), rgb(255, 75, 43), rgb(65, 217, 255), rgb(232, 255, 74), rgb(183, 167, 172), rgb(42, 26, 44)
Ui.FACE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
Ui.BODY = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
Ui.L, Ui.R, Ui.M = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local L: any = Ui.L

function Ui.screen(name: string, order: number, parent: any): (any, any)
	local g = Instance.new("ScreenGui")
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- what is inside a panel is drawn over it
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.Parent = name, true, false, order, parent
	local s = Instance.new("UIScale")
	s.Parent = g
	return g, s
end
-- x, y, w, h: { scale, pixels, scale, pixels } for the place and the size; ax, ay: which point of it stands there
function Ui.box(parent: any, x: UDim2, size: UDim2, ax: number, ay: number, col: Color3, tr: number): any
	local f = Instance.new("Frame")
	f.Position, f.Size, f.AnchorPoint, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel, f.Parent = x, size, Vector2.new(ax, ay), col, tr, 0, parent
	return f
end
function Ui.text(parent: any, s: string, x: UDim2, size: UDim2, ax: number, ay: number, px: number, col: Color3?, align: any?): any
	local t = Instance.new("TextLabel")
	t.Position, t.Size, t.AnchorPoint, t.BackgroundTransparency = x, size, Vector2.new(ax, ay), 1
	t.FontFace, t.TextSize, t.TextColor3, t.TextXAlignment, t.Text = Ui.FACE, px, col or Ui.BONE, align or L, s
	t.TextStrokeColor3, t.TextStrokeTransparency, t.Parent = Ui.INK, 0.5, parent
	return t
end
-- the title, as drawn: 1024 by 476. w: how wide it stands
function Ui.logo(parent: any, content: any, x: UDim2, w: number, ax: number, ay: number): any
	local im: any = Instance.new("ImageLabel")
	im.Position, im.Size, im.AnchorPoint, im.BackgroundTransparency, im.BorderSizePixel = x, UDim2.fromOffset(w, math.round(w * 476 / 1024)), Vector2.new(ax, ay), 1, 0
	im.ImageContent, im.Parent = content, parent
	return im
end
function Ui.para(parent: any, s: string, x: UDim2, size: UDim2, px: number, col: Color3?): any
	local t = Ui.text(parent, s, x, size, 0, 0, px, col or Ui.DIM, L)
	t.FontFace, t.TextWrapped, t.TextYAlignment = Ui.BODY, true, Enum.TextYAlignment.Top
	return t
end
-- a button. on(): whether it is lit
function Ui.button(parent: any, s: string, x: UDim2, size: UDim2, px: number, press: () -> (), big: boolean?): any
	local b = Instance.new("TextButton")
	b.Position, b.Size, b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel, b.AutoButtonColor = x, size, if big then Ui.RED else Ui.PLUM, if big then 0 else 0.1, 0, true
	b.FontFace, b.TextSize, b.TextColor3, b.Text, b.Selectable, b.Parent = Ui.FACE, px, Ui.BONE, s, true, parent
	b.Activated:Connect(press)
	return b
end
function Ui.lit(b: any, on: boolean, big: boolean?)
	b.BackgroundColor3 = if on then Ui.BONE elseif big then Ui.RED else Ui.PLUM
	b.TextColor3 = if on then Ui.INK else Ui.BONE
end
function Ui.bar(parent: any, x: UDim2, size: UDim2, col: Color3): any
	local t = Ui.box(parent, x, size, 0, 0, Ui.PLUM, 0)
	return Ui.box(t, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 0, 0, col, 0)
end
return Ui
