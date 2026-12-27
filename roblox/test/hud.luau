GAME()
for i = 1, 200 do keys.W = true keys.J = i > 60 if i == 150 then _LIST[1].hp = 211 end STEP(1 / 60) end
local n, id = 0, {}
local function c3(c) return string.format("rgb(%d,%d,%d)", c.R * 255, c.G * 255, c.B * 255) end
local function esc(s) return (string.gsub(s, "\n", "<br>")) end
local out = {}
local function walk(o)
	local d = INST[o] if d.Visible == false then return end
	if o.ClassName == "Frame" or o.ClassName == "TextLabel" then
		local p, s, a = d.Position, d.Size, d.AnchorPoint
		local t = o.ClassName == "TextLabel"
		local al = t and d.TextXAlignment.Name or "Left"
		table.insert(out, string.format('<div style="position:absolute;left:calc(%f%% + %fpx);top:calc(%f%% + %fpx);width:calc(%f%% + %fpx);height:calc(%f%% + %fpx);transform:translate(%f%%,%f%%);background:%s;%s">%s', p[1] * 100, p[2], p[3] * 100, p[4], s[1] * 100, s[2], s[3] * 100, s[4], -a.X * 100, -a.Y * 100, if d.BackgroundTransparency >= 1 then "none" else string.gsub(string.gsub(c3(d.BackgroundColor3), "rgb", "rgba"), "%)", "," .. (1 - d.BackgroundTransparency) .. ")"), if t then string.format("color:%s;font:italic 700 %dpx Oswald,sans-serif;font-stretch:condensed;display:flex;align-items:center;white-space:nowrap;text-shadow:0 0 2px #000;justify-content:%s", c3(d.TextColor3), d.TextSize * 0.8, ({ Left = "flex-start", Right = "flex-end", Center = "center" })[al]) else "", if t then esc(d.Text) else ""))
		for _, k in d.kids do walk(k) end table.insert(out, "</div>")
	else for _, k in d.kids do walk(k) end end
end
walk(pg) print("H " .. table.concat(out))
