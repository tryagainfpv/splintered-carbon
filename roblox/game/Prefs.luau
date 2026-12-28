-- Remembers how each player likes things: sound, picture, buttons and the last car. If Roblox will not store it, nothing is lost but that
local Prefs: any = {}
local store: any
pcall(function()
	store = game:GetService("DataStoreService"):GetDataStore("SplinteredCarbon1")
end)
local now: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local busy = 0
-- only what is expected, and only so much of it
local function clean(x: any): any
	if type(x) ~= "table" then
		return nil
	end
	local o: any = {}
	for _, k in { "vol", "eng", "fxv" } do
		if type(x[k]) == "number" and x[k] == x[k] then
			o[k] = math.clamp(x[k], 0, 1)
		end
	end
	for _, k in { "q", "car" } do
		if type(x[k]) == "string" and #x[k] < 20 then
			o[k] = x[k]
		end
	end
	for _, k in { "key", "pad" } do
		if type(x[k]) == "table" then
			local t, n = {}, 0
			for a, b in x[k] do
				n += 1
				if n < 40 and type(a) == "string" and #a < 20 and type(b) == "string" and #b < 30 then
					t[a] = b
				end
			end
			o[k] = t
		end
	end
	return o
end
function Prefs.load(p: Player): any
	local ok, v = pcall(function()
		return store:GetAsync("p" .. p.UserId)
	end)
	return if ok then clean(v) else nil
end
function Prefs.keep(p: Player, x: any)
	local o = clean(x)
	if o then
		now[p], dirty[p] = o, true
	end
end
function Prefs.save(p: Player)
	local o = now[p]
	if o and dirty[p] and store then
		busy += 1
		task.spawn(function()
			for _ = 1, 3 do
				if pcall(function()
					store:SetAsync("p" .. p.UserId, o)
				end) then
					break
				end
				task.wait(1)
			end
			busy -= 1
		end)
	end
	now[p], dirty[p] = nil, nil
end
-- the server is about to go: save everybody, and wait until it is done
function Prefs.close()
	for p in now do
		Prefs.save(p)
	end
	local t = os.clock()
	while busy > 0 and os.clock() - t < 20 do
		task.wait(0.1)
	end
end
return Prefs
