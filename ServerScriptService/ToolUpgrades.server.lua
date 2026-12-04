-- ToolUpgrades.server.lua (ServerScriptService)
-- Buying tool upgrades, and handing the current values to everything that
-- uses a tool.
--
-- Three tools, four tiers each, bought with Dewdrops at James's direction on
-- December 3. The reasoning for why a permanent advantage can be sold at all,
-- and why these three stay inside his rule that nothing bought beats a patient
-- player, is in ServerStorage.ToolUpgradeConfig.
--
-- Everything that reads a tool reads it through _G.GetToolValue, which falls
-- back to the tool's own base number if this script has not started yet, so a
-- missing global is never a zero.
--
--   _G.GetToolValue(player, "can" | "net" | "streak")
--   _G.GetToolUpgradeState(player)
--   _G.PushToolUpgrades(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local ToolUpgradeConfig = require(ServerStorage:WaitForChild("ToolUpgradeConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetToolUpgrades = remote("GetToolUpgrades", "RemoteFunction")
local BuyToolUpgrade = remote("BuyToolUpgrade", "RemoteFunction")
local ToolUpgradesUpdated = remote("ToolUpgradesUpdated", "RemoteEvent")

local ok, problems = ToolUpgradeConfig.Check()
if not ok then
	warn("[ToolUpgrades] config problems: " .. table.concat(problems, "; "))
end

------------------------------------------------------------------------
-- Reading
------------------------------------------------------------------------

local function dataFor(player)
	return _G.PlayerData and _G.PlayerData.GetData(player)
end

-- The one door. Everything that uses a tool asks here.
_G.GetToolValue = function(player, trackId)
	local track = ToolUpgradeConfig.Track(trackId)
	if not track then
		return nil
	end
	local data = player and dataFor(player)
	if not data then
		-- Data still loading, or called for somebody who has left. The base
		-- value is the honest answer, never nil and never zero.
		return track.values[1]
	end
	return ToolUpgradeConfig.Value(data, trackId)
end

local function stateFor(player)
	local data = dataFor(player)
	if not data then
		return nil
	end
	return ToolUpgradeConfig.State(data)
end

_G.GetToolUpgradeState = stateFor

GetToolUpgrades.OnServerInvoke = function(player)
	return stateFor(player)
end

local function push(player)
	local state = stateFor(player)
	if state then
		ToolUpgradesUpdated:FireClient(player, state)
	end
end

_G.PushToolUpgrades = push

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

BuyToolUpgrade.OnServerInvoke = function(player, trackId)
	if _G.RateCheck and _G.RateCheck(player, "BuyToolUpgrade") == false then
		return { success = false, message = "One moment." }
	end

	local data = dataFor(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end

	local buy, reason = ToolUpgradeConfig.CanBuy(data, trackId)
	if not buy then
		return { success = false, message = reason or "Not that one.", state = ToolUpgradeConfig.State(data) }
	end

	-- Charge first. RemoveCurrency checks the balance again itself and refuses
	-- rather than going negative.
	if not _G.PlayerData.RemoveCurrency(player, "dewdrops", buy.cost) then
		return {
			success = false,
			message = "Not enough Dewdrops.",
			state = ToolUpgradeConfig.State(data),
		}
	end

	ToolUpgradeConfig.MarkBought(data, trackId)

	-- A bigger can is worth nothing until it is filled, and a player who just
	-- bought one should not have to walk to the well to see it
	if trackId == "can" and _G.RefillWateringCan then
		pcall(_G.RefillWateringCan, player)
	end

	if _G.LogAnalytics then
		pcall(_G.LogAnalytics, "ToolUpgrade", player, {
			track = buy.track.id,
			tier = buy.tier + 1,
			cost = buy.cost,
		})
	end
	-- Counted, so the shelf has something to say about it
	if _G.AchievementCheck and _G.AchievementCheck.Increment then
		pcall(_G.AchievementCheck.Increment, player, "toolTiersBought", 1)
	end
	if _G.Notify then
		pcall(_G.Notify, player, {
			type = "success",
			title = buy.track.name,
			message = "Now " .. tostring(buy.nextValue) .. " " .. buy.track.unit .. ".",
			priority = 2,
		})
	end

	return {
		success = true,
		granted = { track = buy.track.id, name = buy.track.name, tier = buy.tier + 1, cost = buy.cost },
		state = ToolUpgradeConfig.State(data),
	}
end

------------------------------------------------------------------------
-- Keeping the can honest
------------------------------------------------------------------------

-- A player already in when this script starts never gets a PlayerAdded, which
-- is how the companion went missing for a week.
local function watch(player)
	task.delay(4, function()
		if not player.Parent then
			return
		end
		-- WateringWell fills the can on PlayerAdded, which can land before this
		-- script has set _G.GetToolValue and before the save has loaded. It
		-- falls back to the base six, so an upgraded can came out the wrong
		-- size until the next trip to the well. Size it again now that both
		-- are ready. The can is full on join either way, so this gives nothing
		-- away.
		if _G.RefillWateringCan then
			pcall(_G.RefillWateringCan, player)
		end
		push(player)
	end)
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watch, player)
end

print("[ToolUpgrades] Ready")
