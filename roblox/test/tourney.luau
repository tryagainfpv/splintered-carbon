local Arena, Rules = req("Arena"), req("Rules")
local TUNE = nil
local dealt, taken, kills, deaths, time_, wd, wu = {}, {}, {}, {}, {}, {}, {}
local function add(t, k, v) t[k] = (t[k] or 0) + v end
math.randomseed(SEED)
for _, key in MAPLIST do
	Arena.setMap("range") Arena.setMap(key)
	for round = 1, MINS do
		local G = Rules.new({ host = true, online = true, send = function() end }) G.lv, G.bots = LV, true G.next = key G:begin()
		for _, f in G:list() do f.skill = Rules.LEVELS[2] end
		local h0 = Rules.hurt
		G.hurt = function(g, t, d, att, k, ...) if not t.dead and not (t.safe > 0 and k ~= "slag") then local a = math.min(d, t.hp + t.ar) if att and att ~= t then add(dealt, att.car, a) add(taken, t.car, a) add(wd, k, a) add(wd, att.car .. "_" .. k, a) end end return h0(g, t, d, att, k, ...) end
		local ta = Rules.tally G.tally = function(g, v, k) add(deaths, g.f[v].car, 1) if k and g.f[k] then add(kills, g.f[k].car, 1) end return ta(g, v, k) end
		local use = Rules.use G.use = function(g, f) local a = f.am[f.sel] local r = use(g, f) if f.am[f.sel] < a then add(wu, f.sel, 1) end return r end
		local sp0 = Rules.special G.special = function(g, f) if f.sp >= 1 then add(wu, f.spec.act, 1) end return sp0(g, f) end
		for i = 1, 60 * 240 do NOW += 1 / 60 G:step(1 / 60) G.over, G.left = 0, 300 end
		for _, f in G:list() do add(time_, f.car, 4) end
	end
end
for _, c in Rules.ORDER do if time_[c] then print(string.format("CAR %s %.1f %.0f %.0f %.3f %.3f", c, time_[c], dealt[c] or 0, taken[c] or 0, kills[c] or 0, deaths[c] or 0)) end end
for k, v in wd do print(string.format("DMG %s %.0f %d", k, v, wu[k] or 0)) end
