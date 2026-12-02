-- ReplantOrders.server.lua (ServerScriptService)
-- The standing order for each square of the garden: what the fairy should sow
-- there after the cats have picked it.
--
-- Kept in data.garden.replant, keyed by the same slot key the plots use. The
-- rule itself lives in ServerStorage.CatHarvestConfig.OrderFor, so the client,
-- this script and the offline pass all read it from one place.
--
-- Three answers per square:
--   "same"      sow whatever was lifted, which is the default and is stored as nil
--   "none"      leave it bare
--   "<id>Seed"  always sow this species here
--
-- The order is only an intention. It costs nothing to set, it is checked again
-- when the fairy actually comes round, and it can name a species the player has
-- no seed for: that reads as "I want this here, remind me to buy one" and the
-- welcome card reports what it ran short of.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetReplantOrders = remote("GetReplantOrders", "RemoteFunction")
local SetReplantOrder = remote("SetReplantOrder", "RemoteFunction")
local ReplantOrdersUpdated = remote("ReplantOrdersUpdated", "RemoteEvent")

local saveTickets = {}
local SAVE_AFTER = 8

local function maxPlots(data)
	local hasPass = data.gamePasses and data.gamePasses.ExpandedGarden
	return WorldConfig.GetMaxPlots(data.garden and data.garden.landRows, hasPass)
end

local function orders(data)
	data.garden = data.garden or {}
	data.garden.replant = data.garden.replant or {}
	return data.garden.replant
end

-- Debounced, because a player setting eight squares in a row should be one save
local function saveSoon(player)
	local ticket = (saveTickets[player.UserId] or 0) + 1
	saveTickets[player.UserId] = ticket
	task.delay(SAVE_AFTER, function()
		if saveTickets[player.UserId] == ticket and player.Parent and _G.PlayerData then
			_G.PlayerData.SaveData(player)
		end
	end)
end

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	-- Only the species the player has actually discovered can be chosen, so the
	-- picker never gives away a hybrid they have not found yet.
	local known = {}
	for _, id in ipairs(data.collection and data.collection.discoveredFlowers or {}) do
		local flower = FlowerDatabase.GetById(id)
		if flower and not flower.isVariant then
			table.insert(known, { id = flower.id, name = flower.name,
				rarity = flower.rarity, seedId = FlowerDatabase.GetSeedId(flower.id),
				plantConditions = flower.plantConditions ~= nil })
		end
	end
	table.sort(known, function(a, b)
		return a.name < b.name
	end)

	-- How many of each seed is in the bag, so a square can show whether its
	-- standing order can actually be met
	local stock = {}
	for _, seedId in ipairs(data.inventory and data.inventory.seeds or {}) do
		stock[seedId] = (stock[seedId] or 0) + 1
	end

	return {
		orders = orders(data),
		known = known,
		stock = stock,
		hasFairy = (data.fairy and data.fairy.type) and true or false,
		maxPlots = maxPlots(data),
	}
end

GetReplantOrders.OnServerInvoke = function(player)
	return stateFor(player)
end

SetReplantOrder.OnServerInvoke = function(player, slotIndex, choice)
	if _G.RateCheck and not _G.RateCheck(player, "SetReplantOrder") then
		return { ok = false, reason = "Slow down a moment." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { ok = false, reason = "Your garden is still loading." }
	end

	-- The slot has to be a real square of this player's own garden
	local slot = tonumber(slotIndex)
	if not slot or slot ~= math.floor(slot) or slot < 1 or slot > maxPlots(data) then
		return { ok = false, reason = "That is not one of your squares." }
	end
	local key = tostring(slot)

	if choice == nil or choice == "same" then
		orders(data)[key] = nil
	elseif choice == "none" then
		orders(data)[key] = "none"
	elseif type(choice) == "string" then
		-- A named species must exist, must be discovered, and must not be one
		-- of the Mythic chains that need an isolated plot or an event
		local flowerId = FlowerDatabase.GetFlowerIdFromSeed(choice)
		local flower = FlowerDatabase.GetById(flowerId)
		if not flower or flower.isVariant then
			return { ok = false, reason = "No such seed." }
		end
		if flower.plantConditions then
			return { ok = false, reason = flower.name
				.. " will not take root unattended. Plant that one yourself." }
		end
		local discovered = false
		for _, id in ipairs(data.collection and data.collection.discoveredFlowers or {}) do
			if id == flowerId then
				discovered = true
				break
			end
		end
		if not discovered then
			return { ok = false, reason = "You have not grown that one yet." }
		end
		orders(data)[key] = FlowerDatabase.GetSeedId(flowerId)
	else
		return { ok = false, reason = "No such seed." }
	end

	saveSoon(player)
	local state = stateFor(player)
	ReplantOrdersUpdated:FireClient(player, state)
	return { ok = true, orders = state and state.orders or nil }
end

Players.PlayerRemoving:Connect(function(player)
	saveTickets[player.UserId] = nil
end)

-- Let other systems push the panel, the way the daily garden does
_G.PushReplantOrders = function(player)
	local state = stateFor(player)
	if state then
		ReplantOrdersUpdated:FireClient(player, state)
	end
end

print("[ReplantOrders] Ready")
