-- PlayerTitles.server.lua (ServerScriptService)
-- Titles are the words under your name that other players see: "Budding
-- Botanist", "Cat Whisperer". Achievements and museum wing milestones
-- have always named a title in their reward tables; this is what finally
-- hands them out and shows them. Saved as data.titles = { earned = {
-- [title] = source }, equipped = title or nil }. Already-earned titles
-- are collected on join so nobody has to re-earn one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AchievementDatabase = require(ServerStorage:WaitForChild("AchievementDatabase"))
local MuseumConfig = require(ServerStorage:WaitForChild("MuseumConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remoteFunction(name)
	local found = Remotes:FindFirstChild(name) or Instance.new("RemoteFunction")
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetTitles = remoteFunction("GetTitles")
local SetTitle = remoteFunction("SetTitle")

local GOLD = Color3.fromRGB(246, 206, 110)

local function titlesFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	if type(data.titles) ~= "table" then
		data.titles = {}
	end
	if type(data.titles.earned) ~= "table" then
		data.titles.earned = {}
	end
	if data.titles.equipped ~= nil and not data.titles.earned[data.titles.equipped] then
		data.titles.equipped = nil
	end
	return data.titles, data
end

------------------------------------------------------------------------
-- Showing it
------------------------------------------------------------------------

local function showOn(character, title)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("TitleTag")
	if not title or title == "" then
		if tag then
			tag:Destroy()
		end
		return
	end
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "TitleTag"
		tag.Size = UDim2.fromOffset(220, 20)
		-- Roblox draws the name about 1.8 studs over the head; this rides above it
		tag.StudsOffset = Vector3.new(0, 2.75, 0)
		tag.MaxDistance = 32
		tag.AlwaysOnTop = false
		tag.Adornee = head
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = GOLD
		label.TextStrokeColor3 = Color3.fromRGB(70, 50, 30)
		label.TextStrokeTransparency = 0.3
		label.Parent = tag
		tag.Parent = head
	end
	tag.Label.Text = "✦ " .. title .. " ✦"
end

local function refreshTag(player)
	local titles = titlesFor(player)
	showOn(player.Character, titles and titles.equipped)
end

------------------------------------------------------------------------
-- Earning
------------------------------------------------------------------------

_G.GrantTitle = function(player, title, source)
	if type(title) ~= "string" or title == "" then
		return false
	end
	local titles = titlesFor(player)
	if not titles or titles.earned[title] then
		return false
	end
	titles.earned[title] = source or "earned"
	-- The first title goes on by itself; after that the player chooses
	local firstEver = titles.equipped == nil
	if firstEver then
		titles.equipped = title
		refreshTag(player)
	end
	if _G.Notify then
		_G.Notify(player, {
			type = "success", title = "New title: " .. title,
			message = firstEver and "It is over your head now. Pick titles any time under More, Titles."
				or "Wear it from More, Titles.",
			priority = "Normal",
		})
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("TitleEarned", player, { title = title, source = source })
	end
	return true
end

-- Collects titles for anything already done before titles existed
local function backfill(player)
	local titles, data = titlesFor(player)
	if not titles then
		return
	end
	local unlocked = data.achievements and data.achievements.unlocked or {}
	for _, achievement in ipairs(AchievementDatabase.Achievements) do
		local title = achievement.reward and achievement.reward.title
		if title and unlocked[achievement.id] and not titles.earned[title] then
			titles.earned[title] = "achievement:" .. achievement.id
		end
	end
	local claimed = data.museum and data.museum.milestonesClaimed or {}
	for _, wing in ipairs(MuseumConfig.Wings) do
		for _, milestone in ipairs(wing.milestones or {}) do
			local title = milestone.reward and milestone.reward.title
			local key = wing.id .. "_" .. tostring(milestone.percent)
			if title and claimed[key] and not titles.earned[title] then
				titles.earned[title] = "museum:" .. wing.id
			end
		end
	end
	if titles.equipped == nil then
		-- Wear the most recent sounding one: the last earned in database order
		for _, achievement in ipairs(AchievementDatabase.Achievements) do
			local title = achievement.reward and achievement.reward.title
			if title and titles.earned[title] then
				titles.equipped = title
			end
		end
	end
end

------------------------------------------------------------------------
-- Remotes
------------------------------------------------------------------------

local function stateFor(player)
	local titles = titlesFor(player)
	if not titles then
		return nil
	end
	local list = {}
	-- Database order keeps the list stable between opens
	local seen = {}
	for _, achievement in ipairs(AchievementDatabase.Achievements) do
		local title = achievement.reward and achievement.reward.title
		if title and not seen[title] then
			seen[title] = true
			table.insert(list, { title = title, earned = titles.earned[title] ~= nil, from = achievement.title })
		end
	end
	for _, wing in ipairs(MuseumConfig.Wings) do
		for _, milestone in ipairs(wing.milestones or {}) do
			local title = milestone.reward and milestone.reward.title
			if title and not seen[title] then
				seen[title] = true
				table.insert(list, { title = title, earned = titles.earned[title] ~= nil, from = wing.name .. " " .. milestone.percent .. "%" })
			end
		end
	end
	return { titles = list, equipped = titles.equipped }
end

GetTitles.OnServerInvoke = function(player)
	return stateFor(player)
end

SetTitle.OnServerInvoke = function(player, title)
	if _G.RateCheck and not _G.RateCheck(player, "SetTitle") then
		return { success = false, message = "One moment." }
	end
	local titles = titlesFor(player)
	if not titles then
		return { success = false, message = "Still loading." }
	end
	if title ~= nil and (type(title) ~= "string" or not titles.earned[title]) then
		return { success = false, message = "You have not earned that one yet." }
	end
	titles.equipped = title
	refreshTag(player)
	return { success = true, state = stateFor(player) }
end

------------------------------------------------------------------------
-- Players
------------------------------------------------------------------------

local function watch(player)
	for _ = 1, 60 do
		if (_G.PlayerData and _G.PlayerData.GetData(player)) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	backfill(player)
	refreshTag(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		refreshTag(player)
	end)
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watch, player)
end

print("[PlayerTitles] Ready")
