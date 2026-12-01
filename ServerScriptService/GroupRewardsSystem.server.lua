-- GroupRewardsSystem.server.lua (ServerScriptService)
-- Roblox Group membership benefits for Wildbloom

local Players = game:GetService("Players")
local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Create remote if it does not exist
local function getOrCreateRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local GetGroupStatusRemote = getOrCreateRemote("GetGroupStatus", "RemoteFunction")
local GroupRewardRemote = getOrCreateRemote("GroupReward", "RemoteEvent")

-- Configuration
-- Replace this with your actual Roblox Group ID after creating the group
local GROUP_ID = 0 -- PLACEHOLDER: set your group ID here

-- Group rank perks (rank number mapped to perks)
-- Roblox group ranks: 0 = not in group, 1 = member, 255 = owner
-- You can customize these based on your group's rank structure
local RANK_PERKS = {
	[1] = {   -- Basic member
		luckBoost = 0.05,
		title = "Group Member",
		cosmetic = nil,
		firstJoinBonus = 100, -- Petals
	},
	[50] = {  -- Contributor / mid rank
		luckBoost = 0.07,
		title = "Garden Contributor",
		cosmetic = "ContributorBadge",
		firstJoinBonus = 250,
	},
	[100] = { -- Moderator / high rank
		luckBoost = 0.10,
		title = "Garden Moderator",
		cosmetic = "ModeratorStar",
		firstJoinBonus = 500,
	},
	[200] = { -- Admin
		luckBoost = 0.12,
		title = "Garden Admin",
		cosmetic = "AdminCrown",
		firstJoinBonus = 750,
	},
	[255] = { -- Owner
		luckBoost = 0.15,
		title = "Garden Owner",
		cosmetic = "OwnerAura",
		firstJoinBonus = 1000,
	},
}

-- Cache for player group status
local groupStatusCache = {}

-- Get the best perk tier for a given rank
local function getPerksForRank(rank)
	if rank <= 0 then
		return nil
	end

	local bestPerks = nil
	local bestRankThreshold = 0

	for threshold, perks in pairs(RANK_PERKS) do
		if rank >= threshold and threshold >= bestRankThreshold then
			bestPerks = perks
			bestRankThreshold = threshold
		end
	end

	return bestPerks
end

-- Check a player's group membership and rank
local function checkGroupStatus(player)
	if GROUP_ID == 0 then
		-- Group ID not configured yet
		return { isMember = false, rank = 0, perks = nil }
	end

	-- Check cache
	local cached = groupStatusCache[player.UserId]
	if cached then
		return cached
	end

	local isMember = false
	local rank = 0

	local success, err = pcall(function()
		isMember = player:IsInGroup(GROUP_ID)
		if isMember then
			rank = player:GetRankInGroup(GROUP_ID)
		end
	end)

	if not success then
		warn("[GroupRewards] Failed to check group status for " .. player.Name .. ": " .. tostring(err))
		return { isMember = false, rank = 0, perks = nil }
	end

	local perks = getPerksForRank(rank)

	local status = {
		isMember = isMember,
		rank = rank,
		perks = perks,
	}

	groupStatusCache[player.UserId] = status
	return status
end

-- Get the luck boost for a player from group membership
local function getGroupLuckBonus(player)
	local status = checkGroupStatus(player)
	if status.perks then
		return status.perks.luckBoost or 0
	end
	return 0
end

-- Check if a player is a group member
local function isGroupMember(player)
	local status = checkGroupStatus(player)
	return status.isMember
end

-- Get a player's group rank
local function getGroupRank(player)
	local status = checkGroupStatus(player)
	return status.rank
end

-- Grant first-join bonus for new group members
local function grantFirstJoinBonus(player, perks)
	if not _G.PlayerData or not _G.PlayerData.GetData then
		return
	end

	local data = _G.PlayerData.GetData(player)
	if not data then
		return
	end

	-- Check if they already received the group bonus
	if data.groupBonusReceived then
		return
	end

	-- Mark as received
	data.groupBonusReceived = true

	-- Grant Petals bonus
	if perks.firstJoinBonus and perks.firstJoinBonus > 0 then
		if _G.PlayerData.AddCurrency then
			_G.PlayerData.AddCurrency(player, "petals", perks.firstJoinBonus)
		end
	end

	-- Grant cosmetic if available
	if perks.cosmetic then
		if _G.PlayerData.AddItem then
			_G.PlayerData.AddItem(player, "cosmetics", {
				id = perks.cosmetic,
				source = "group_reward",
			})
		end
	end

	-- Notify player
	GroupRewardRemote:FireClient(player, {
		type = "firstJoin",
		petalsBonus = perks.firstJoinBonus,
		cosmetic = perks.cosmetic,
		title = perks.title,
	})

	if _G.LogAnalytics then
		_G.LogAnalytics("GroupFirstJoinBonus", player, {
			rank = getGroupRank(player),
			bonus = perks.firstJoinBonus,
		})
	end
end

-- Handle group status requests from client
GetGroupStatusRemote.OnServerInvoke = function(player)
	local status = checkGroupStatus(player)
	return {
		isMember = status.isMember,
		rank = status.rank,
		title = status.perks and status.perks.title or nil,
		luckBoost = status.perks and status.perks.luckBoost or 0,
		groupId = GROUP_ID,
	}
end

-- Player join: check group and grant rewards
Players.PlayerAdded:Connect(function(player)
	-- Wait for the player's data to load rather than guessing how long it takes
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end

	local status = checkGroupStatus(player)
	if status.isMember and status.perks then
		grantFirstJoinBonus(player, status.perks)

		-- Notify player of active group perks
		GroupRewardRemote:FireClient(player, {
			type = "activePerk",
			title = status.perks.title,
			luckBoost = status.perks.luckBoost,
		})
	end
end)

-- Cleanup on leave
Players.PlayerRemoving:Connect(function(player)
	groupStatusCache[player.UserId] = nil
end)

-- Expose globals
_G.IsGroupMember = isGroupMember
_G.GetGroupRank = getGroupRank
_G.GetGroupLuckBonus = getGroupLuckBonus

print("[GroupRewardsSystem] Initialized. Group ID: " .. tostring(GROUP_ID))
if GROUP_ID == 0 then
	warn("[GroupRewardsSystem] Group ID is 0 (placeholder). Set your actual group ID to enable group perks.")
end
