local Arena, Rules = req("Arena"), req("Rules")
local mag = vector.magnitude
for _, key in MAPLIST do
	math.randomseed(5)
	Arena.setMap("range") Arena.setMap(key)
	local st = { n = 0, bunch = 0, sp = 0, near = 0, still = 0, take = 0, kills = 0, dead = 0, dist = 0, far = 0, shots = 0, respawn = 0, armed = 0, used = {} }
	local W, WV = {}, {}
	local G = Rules.new({ host = true, online = true, send = function(k, ...) if k == "g" then st.take += 1 end end })
	G.lv, G.bots, G.mp = LV, true, table.find(Arena.KEYS, key)
	G:begin()
	local tally = Rules.tally G.tally = function(g, v, k) if k then st.kills += 1 else st.dead += 1 end return tally(g, v, k) end
	local use = Rules.use G.use = function(g, f) local a = f.am[f.sel] local r = use(g, f) if f.am[f.sel] < a then st.used[f.sel] = (st.used[f.sel] or 0) + 1 end return r end
	local sp0 = Rules.special G.special = function(g, f) st.used.special = (st.used.special or 0) + 1 return sp0(g, f) end
	local poof = 0
	local spawn = Rules.spawn G.spawn = function(g, f) if not f.dead then st.respawn += 1 end return spawn(g, f) end
	local still, c0 = {}, realclock()
	for i = 1, 60 * 60 * MINS do
		NOW += 1 / 60
		G:step(1 / 60) G.over, G.left = 0, 300
		if i % 15 == 0 then
			local L = G:list()
			for _, f in L do if not f.dead then
				st.n += 1 local v = mag(f.b.v) st.sp += v
				if v < 1.5 then st.still += 1 end
				local m, c = 1e9, 0
				for _, g in L do if g ~= f and not g.dead then local D = mag(g.b.p - f.b.p) m = math.min(m, D) if D < 13 then c += 1 end end end
				st.near += m if c >= 2 then st.bunch += 1 end
				if f.ai then local A = f.ai local q = if A.rev > 0 then 'rev' elseif A.off > 0 then 'off' elseif A.m == 'hunt' and A.see and A.go then 'attack' else A.m W[q] = (W[q] or 0) + 1 WV[q] = (WV[q] or 0) + v if f.want.gun then W.gun = (W.gun or 0) + 1 end if f.b.ctl.brake > 0.1 then W.brake = (W.brake or 0) + 1 end if A.feelS ~= 0 then W.wall = (W.wall or 0) + 1 end if A.mark then W.mark = (W.mark or 0) + 1 end if v < 1.5 then local z = 'still_' .. q W[z] = (W[z] or 0) + 1 end end
				local a = 0 for _, w in Rules.WK do if f.am[w] > 0 then a += 1 end end if a > 0 then st.armed += 1 end
			end end
		end
	end
	local n, mm = st.n, MINS
	local u = {} for k, v in st.used do table.insert(u, k .. " " .. math.floor(v / mm * 10) / 10) end table.sort(u) local z = {} for k, v in W do table.insert(z, string.format("%s %.0f%%%s", k, v / n * 100, if WV[k] then string.format("@%.0f", WV[k] / v) else "")) end table.sort(z) print("   " .. table.concat(z, ", "))
	print(string.format("%-9s bunched %4.1f%%  nearest %4.1f m  speed %4.1f m/s  still %4.1f%%  armed %3.0f%%  pickups/min %4.1f  wrecks/min %4.2f  own goals %4.2f  reset/min %.2f  cost %.2f ms", key, st.bunch / n * 100, st.near / n, st.sp / n, st.still / n * 100, st.armed / n * 100, st.take / mm, st.kills / mm, st.dead / mm, st.respawn / mm, (realclock() - c0) / (3600 * MINS) * 1000)) print("   used/min: " .. table.concat(u, ", "))
end
