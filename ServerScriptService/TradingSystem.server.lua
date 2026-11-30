-- TradingSystem.server.lua (ServerScriptService)
-- Player-to-player trading for flowers, cats, butterflies, seeds, and cosmetics.
-- Full server-side validation. Integrates with Quests and Achievements.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TradeRequestRemote = Remotes:WaitForChild("TradeRequest")
local TradeResponseRemote = Remotes:WaitForChild("TradeResponse")
local TradeAddItemRemote = Remotes:WaitForChild("TradeAddItem")
local TradeRemoveItemRemote = Remotes:WaitForChild("TradeRemoveItem")
local TradeConfirmRemote = Remotes:WaitForChild("TradeConfirm")
local TradeCancelledRemote = Remotes:WaitForChild("TradeCancelled")
local TradeCompletedRemote = Remotes:WaitForChild("TradeCompleted")
local GetTradeStateRemote = Remotes:WaitForChild("GetTradeState")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local TRADE_TIMEOUT = 120   -- Trade expires after 2 minutes of inactivity
local MAX_ITEMS_PER_SIDE = 8

------------------------------------------------------------------------
-- Active trade sessions
-- trades[tradeId] = { playerA, playerB, itemsA, itemsB, confirmA, confirmB, createdAt }
------------------------------------------------------------------------

local activeTrades = {}
local playerTradeMap = {}   -- userId -> tradeId (a player can only be in one trade)

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function generateTradeId()
	return "trade_" .. tostring(os.time()) .. "_" .. tostring(math.random(10000, 99999))
end

local function getTradeForPlayer(player)
	local tradeId = playerTradeMap[player.UserId]
	if not tradeId then
		return nil, nil
	end
	return activeTrades[tradeId], tradeId
end

local function cancelTrade(tradeId, reason)
	local trade = activeTrades[tradeId]
	if not trade then
		return
	end

	-- Notify both players
	if trade.playerA and trade.playerA.Parent then
		TradeCancelledRemote:FireClient(trade.playerA, { reason = reason })
	end
	if trade.playerB and trade.playerB.Parent then
		TradeCancelledRemote:FireClient(trade.playerB, { reason = reason })
	end

	-- Clean up
	if trade.playerA then
		playerTradeMap[trade.playerA.UserId] = nil
	end
	if trade.playerB then
		playerTradeMap[trade.playerB.UserId] = nil
	end
	activeTrades[tradeId] = nil
end

local function validateItemOwnership(player, item)
	if not _G.PlayerData then
		return false
	end
	return _G.PlayerData.HasItem(player, item.category, item.itemId)
end

------------------------------------------------------------------------
-- SEND trade request
------------------------------------------------------------------------

TradeRequestRemote.OnServerEvent:Connect(function(sender, targetUserId)
	if type(targetUserId) ~= "number" then
		return
	end

	-- Cannot trade with yourself
	if targetUserId == sender.UserId then
		return
	end

	-- Check if sender is already in a trade
	if playerTradeMap[sender.UserId] then
		TradeCancelledRemote:FireClient(sender, { reason = "You are already in a trade." })
		return
	end

	-- Find target player
	local targetPlayer = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == targetUserId then
			targetPlayer = p
			break
		end
	end

	if not targetPlayer then
		TradeCancelledRemote:FireClient(sender, { reason = "Player not found." })
		return
	end

	-- Check if target is already in a trade
	if playerTradeMap[targetUserId] then
		TradeCancelledRemote:FireClient(sender, { reason = targetPlayer.Name .. " is already in a trade." })
		return
	end

	-- Send request to target
	TradeRequestRemote:FireClient(targetPlayer, {
		fromUserId = sender.UserId,
		fromName = sender.Name,
	})

	-- Temporarily mark both as pending (use a pending state)
	-- The actual trade is created when the target accepts
end)

------------------------------------------------------------------------
-- RESPOND to trade request (accept/decline)
------------------------------------------------------------------------

TradeResponseRemote.OnServerEvent:Connect(function(responder, fromUserId, accepted)
	if type(fromUserId) ~= "number" or type(accepted) ~= "boolean" then
		return
	end

	local requester = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == fromUserId then
			requester = p
			break
		end
	end

	if not requester then
		return
	end

	if not accepted then
		TradeCancelledRemote:FireClient(requester, { reason = responder.Name .. " declined your trade request." })
		return
	end

	-- Check neither player started another trade in the meantime
	if playerTradeMap[responder.UserId] or playerTradeMap[fromUserId] then
		TradeCancelledRemote:FireClient(responder, { reason = "One of you is already in a trade." })
		TradeCancelledRemote:FireClient(requester, { reason = "One of you is already in a trade." })
		return
	end

	-- Create the trade session
	local tradeId = generateTradeId()
	local trade = {
		playerA = requester,
		playerB = responder,
		itemsA = {},
		itemsB = {},
		confirmA = false,
		confirmB = false,
		createdAt = os.time(),
	}

	activeTrades[tradeId] = trade
	playerTradeMap[requester.UserId] = tradeId
	playerTradeMap[responder.UserId] = tradeId

	-- Notify both
	TradeResponseRemote:FireClient(requester, { accepted = true, partnerName = responder.Name, tradeId = tradeId })
	TradeResponseRemote:FireClient(responder, { accepted = true, partnerName = requester.Name, tradeId = tradeId })
end)

------------------------------------------------------------------------
-- ADD item to trade
------------------------------------------------------------------------

TradeAddItemRemote.OnServerEvent:Connect(function(player, itemData)
	if type(itemData) ~= "table" then
		return
	end

	local trade, tradeId = getTradeForPlayer(player)
	if not trade then
		return
	end

	-- Reset confirmations when items change
	trade.confirmA = false
	trade.confirmB = false

	-- Determine which side
	local items = nil
	if trade.playerA == player then
		items = trade.itemsA
	elseif trade.playerB == player then
		items = trade.itemsB
	else
		return
	end

	-- Check item limit
	if #items >= MAX_ITEMS_PER_SIDE then
		return
	end

	-- Validate the player owns this item
	if not validateItemOwnership(player, itemData) then
		return
	end

	-- Check item is not already in the trade
	for _, existing in ipairs(items) do
		if existing.category == itemData.category and existing.itemId == itemData.itemId then
			return  -- Duplicate
		end
	end

	table.insert(items, {
		category = itemData.category,
		itemId = itemData.itemId,
		displayName = itemData.displayName or itemData.itemId,
		rarity = itemData.rarity or "Common",
	})

	-- Notify partner
	local partner = (trade.playerA == player) and trade.playerB or trade.playerA
	TradeAddItemRemote:FireClient(partner, {
		side = "partner",
		item = items[#items],
	})
end)

------------------------------------------------------------------------
-- REMOVE item from trade
------------------------------------------------------------------------

TradeRemoveItemRemote.OnServerEvent:Connect(function(player, index)
	if type(index) ~= "number" then
		return
	end

	local trade, tradeId = getTradeForPlayer(player)
	if not trade then
		return
	end

	-- Reset confirmations
	trade.confirmA = false
	trade.confirmB = false

	local items = nil
	if trade.playerA == player then
		items = trade.itemsA
	elseif trade.playerB == player then
		items = trade.itemsB
	else
		return
	end

	if index < 1 or index > #items then
		return
	end

	table.remove(items, index)

	-- Notify partner
	local partner = (trade.playerA == player) and trade.playerB or trade.playerA
	TradeRemoveItemRemote:FireClient(partner, {
		side = "partner",
		removedIndex = index,
	})
end)

------------------------------------------------------------------------
-- CONFIRM trade
------------------------------------------------------------------------

TradeConfirmRemote.OnServerEvent:Connect(function(player)
	local trade, tradeId = getTradeForPlayer(player)
	if not trade then
		return
	end

	if trade.playerA == player then
		trade.confirmA = true
	elseif trade.playerB == player then
		trade.confirmB = true
	end

	-- Notify partner that this side confirmed
	local partner = (trade.playerA == player) and trade.playerB or trade.playerA
	TradeConfirmRemote:FireClient(partner, {
		partnerConfirmed = true,
	})

	-- If both confirmed, execute the trade
	if trade.confirmA and trade.confirmB then
		-- Final validation: verify both still own their items
		local allValidA = true
		for _, item in ipairs(trade.itemsA) do
			if not validateItemOwnership(trade.playerA, item) then
				allValidA = false
				break
			end
		end

		local allValidB = true
		for _, item in ipairs(trade.itemsB) do
			if not validateItemOwnership(trade.playerB, item) then
				allValidB = false
				break
			end
		end

		if not allValidA or not allValidB then
			cancelTrade(tradeId, "Some items are no longer available. Trade cancelled.")
			return
		end

		-- Execute: remove items from each, add to the other
		for _, item in ipairs(trade.itemsA) do
			_G.PlayerData.RemoveItem(trade.playerA, item.category, item.itemId)
			_G.PlayerData.AddItem(trade.playerB, item.category, {
				id = item.itemId,
				name = item.displayName,
				rarity = item.rarity,
				tradedFrom = trade.playerA.Name,
				tradedAt = os.time(),
			})
		end

		for _, item in ipairs(trade.itemsB) do
			_G.PlayerData.RemoveItem(trade.playerB, item.category, item.itemId)
			_G.PlayerData.AddItem(trade.playerA, item.category, {
				id = item.itemId,
				name = item.displayName,
				rarity = item.rarity,
				tradedFrom = trade.playerB.Name,
				tradedAt = os.time(),
			})
		end

		-- Notify both systems for each player
		for _, p in ipairs({ trade.playerA, trade.playerB }) do
			if _G.QuestProgress then
				_G.QuestProgress(p, "TradeWithPlayer", 1, {})
			end
			if _G.AchievementCheck then
				_G.AchievementCheck.Increment(p, "tradesCompleted", 1)
			end
		end

		-- Notify clients
		TradeCompletedRemote:FireClient(trade.playerA, {
			received = trade.itemsB,
			gave = trade.itemsA,
			partnerName = trade.playerB.Name,
		})
		TradeCompletedRemote:FireClient(trade.playerB, {
			received = trade.itemsA,
			gave = trade.itemsB,
			partnerName = trade.playerA.Name,
		})

		-- Clean up
		playerTradeMap[trade.playerA.UserId] = nil
		playerTradeMap[trade.playerB.UserId] = nil
		activeTrades[tradeId] = nil
	end
end)

------------------------------------------------------------------------
-- CANCEL trade
------------------------------------------------------------------------

TradeCancelledRemote.OnServerEvent:Connect(function(player)
	local trade, tradeId = getTradeForPlayer(player)
	if trade then
		cancelTrade(tradeId, player.Name .. " cancelled the trade.")
	end
end)

------------------------------------------------------------------------
-- GET trade state (for reconnecting UI)
------------------------------------------------------------------------

GetTradeStateRemote.OnServerInvoke = function(player)
	local trade, tradeId = getTradeForPlayer(player)
	if not trade then
		return { inTrade = false }
	end

	local isPlayerA = trade.playerA == player
	return {
		inTrade = true,
		partnerName = isPlayerA and trade.playerB.Name or trade.playerA.Name,
		myItems = isPlayerA and trade.itemsA or trade.itemsB,
		partnerItems = isPlayerA and trade.itemsB or trade.itemsA,
		myConfirmed = isPlayerA and trade.confirmA or trade.confirmB,
		partnerConfirmed = isPlayerA and trade.confirmB or trade.confirmA,
	}
end

------------------------------------------------------------------------
-- Timeout check loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(30)
		local now = os.time()
		for tradeId, trade in pairs(activeTrades) do
			if now - trade.createdAt > TRADE_TIMEOUT then
				cancelTrade(tradeId, "Trade timed out.")
			end
		end
	end
end)

------------------------------------------------------------------------
-- Player leaving cancels their trade
------------------------------------------------------------------------

Players.PlayerRemoving:Connect(function(player)
	local trade, tradeId = getTradeForPlayer(player)
	if trade then
		cancelTrade(tradeId, player.Name .. " left the game.")
	end
end)

print("[TradingSystem] Trading system initialized")
