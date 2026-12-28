-- Who may drive what. This runs on the server only, so nobody can give themselves a car.
--
-- To sell the premium cars: make a game pass for each one on the Creator Dashboard, and put its number in PASS.
-- Until a car has a number, players see it as coming soon. In Studio, and for whoever owns the game, every car is open
local Market = game:GetService("MarketplaceService")
local OPEN = game:GetService("RunService"):IsStudio()
local Garage: any = {}

Garage.FREE = { ironwake = true, tensile = true, warhorse = true }
Garage.PASS = {
	sharkbite = 2134000141,
	lastfare = 2133801852,
	scorpion = 2134157548,
	frostbite = 2133743940,
	crusher = 2133839944,
	deadweight = 2134344408,
	marrow = 2133690163,
}

local known: { [Player]: { [string]: boolean } } = {}
function Garage.owns(player: Player, car: string): boolean
	if OPEN or Garage.FREE[car] or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) then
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
