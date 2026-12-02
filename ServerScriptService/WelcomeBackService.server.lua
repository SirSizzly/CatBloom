-- WelcomeBackService.server.lua (ServerScriptService)
-- Flowers have always grown while the player was away, and nothing ever said
-- so. You rejoined to a garden that looked the same as when you left, except
-- some plots happened to be ready. The time away was invisible.
--
-- Joining now shows a short card of what happened overnight. PlayerDataManager
-- does the earning in calculateOfflineProgress and leaves the numbers in
-- data._offlineReport. This reads them, asks WelcomeBackReport what to say,
-- and pushes the card to the client.
--
-- The report is cleared once delivered, so it shows once per visit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WelcomeBackReport = require(ServerStorage:WaitForChild("WelcomeBackReport"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local ShowWelcomeBack = remote("ShowWelcomeBack", "RemoteEvent")
local GetWelcomeBack = remote("GetWelcomeBack", "RemoteFunction")

-- Held in case the client's UI script starts after the push, which happens on
-- a slow phone. The client asks once on startup and takes whichever arrives.
local pending = {}

GetWelcomeBack.OnServerInvoke = function(player)
	local report = pending[player.UserId]
	pending[player.UserId] = nil
	return report
end

local function onPlayerAdded(player)
	-- Give PlayerDataManager time to load the save and run its offline maths
	local waited = 0
	while waited < 20 do
		if _G.PlayerData and _G.PlayerData.GetData(player) then
			break
		end
		task.wait(0.25)
		waited = waited + 0.25
	end
	if not player.Parent then
		return
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end

	local offline = data._offlineReport
	data._offlineReport = nil

	local report = WelcomeBackReport.Build(data, offline)
	if not report then
		return
	end

	pending[player.UserId] = report

	-- Let the garden draw itself in before the card lands on top of it
	task.wait(2.5)
	if player.Parent and pending[player.UserId] then
		pending[player.UserId] = nil
		ShowWelcomeBack:FireClient(player, report)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(onPlayerAdded, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	pending[player.UserId] = nil
end)

print("[WelcomeBack] Ready")
