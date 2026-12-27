local sn, sr, sg = side(true) local cn, cr, cg = side(false, PL) local dn, dr, dg = side(false, PL2)
local function on(n, r, g, f, ...) local a, b, c, w = script, require, game, WHO script, require, game = n("Game"), r, g WHO = if n == cn then PL elseif n == dn then PL2 else nil local out = { xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end, ...) } script, require, game, WHO = a, b, c, w if not out[1] then error(out[2], 0) end return out[2] end
local function serve(dt) on(sn, sr, sg, function() SAY.up_() MOVE.up_() for i = #later, 1, -1 do later[i][1] -= dt if later[i][1] <= 0 then local q = table.remove(later, i) q[2]() end end for _, f in BEAT do f(dt) end end) end
local COST, FRAMES = 0, 0
local function tick(n, each)
	for i = 1, n do
		NOW += 1 / 60
		if each then each(i) end
		serve(1 / 60)
		on(cn, cr, cg, function() SAY.down_(PL) MOVE.down_(PL) local t = realos.clock() if STEPS[PL] then INFRAME = true STEPS[PL](1 / 60) INFRAME = false end COST += realos.clock() - t FRAMES += 1 end)
		if STEPS[PL2] then local k = keys keys = {} on(dn, dr, dg, function() SAY.down_(PL2) MOVE.down_(PL2) INFRAME = true STEPS[PL2](1 / 60) INFRAME = false end) keys = k end
	end
end
on(sn, sr, sg, SERVER)
for _ = 1, 5 do serve(1 / 60) end
SAY_PUMP = function() NOW += 0.01 local w = WHO serve(1 / 60) SAY.down_(w) MOVE.down_(w) end
on(cn, cr, cg, CLIENT)
local C = _CL() local SG = _SG()
local C2, CL2
local function sam() table.insert(HERE, PL2) on(sn, sr, sg, function() for _, f in JOIN do f(PL2) end end) local a = _CL on(dn, dr, dg, CLIENT) CL2 = _CL C2 = _CL() _CL = a end
local function samgone() table.remove(HERE, 2) STEPS[PL2] = nil on(sn, sr, sg, function() for _, f in QUIT do f(PL2) end end) end
