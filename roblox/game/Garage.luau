-- Who may drive what. This runs on the server only, so nobody can give themselves a car.
--
-- To start selling cars:
--   1. make a game pass for each car on the Creator Dashboard, and put its number in PASS
--   2. leave the cars everybody gets in FREE
--   3. set EVERYTHING_UNLOCKED to false
local Market = game:GetService("MarketplaceService")
local Garage: any = {}

Garage.EVERYTHING_UNLOCKED = true
Garage.FREE = { ironwake = true, lastfare = true, warhorse = true }
Garage.PASS = {
	tensile = 0,
	sharkbite = 0,
	scorpion = 0,
	frostbite = 0,
	crusher = 0,
	deadweight = 0,
	marrow = 0,
}

local known: { [Player]: { [string]: boolean } } = {}
function Garage.owns(player: Player, car: string): boolean
	if Garage.EVERYTHING_UNLOCKED or Garage.FREE[car] then
		return true
	end
	local id = Garage.PASS[car]
	if not id or id == 0 then
		return false
	end
	local K = known[player] or {}
	known[player] = K
	if K[car] == nil then
		local ok, has = pcall(function()
			return Market:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if not ok then
			return false -- ask again next time
		end
		K[car] = has
	end
	return K[car]
end
-- what the garage screen needs to know: which cars are open to this player, and the pass that opens each of the others
function Garage.list(player: Player, cars: { string }): any
	local out = {}
	for _, c in cars do
		out[c] = if Garage.owns(player, c) then true else Garage.PASS[c] or 0
	end
	return out
end
function Garage.start(changed: (Player) -> ())
	Market.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		if bought then
			for car, pass in Garage.PASS do
				if pass == id then
					known[player] = known[player] or {}
					known[player][car] = true
					changed(player)
				end
			end
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
		known[player] = nil
	end)
end
return Garage
