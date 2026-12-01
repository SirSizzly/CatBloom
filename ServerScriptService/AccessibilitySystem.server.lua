-- AccessibilitySystem.server.lua (ServerScriptService)
-- Manages player accessibility settings for Wildbloom
-- Colorblind modes, reduced motion, large text, high contrast

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function ensureRemote(name, className)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local GetAccessibilityRemote = ensureRemote("GetAccessibility", "RemoteFunction")
local SetAccessibilityRemote = ensureRemote("SetAccessibility", "RemoteEvent")
local AccessibilitySyncRemote = ensureRemote("AccessibilitySync", "RemoteEvent")

------------------------------------------------------------
-- Default settings
------------------------------------------------------------

local DEFAULT_SETTINGS = {
	colorblindMode = "off", -- "off", "deuteranopia", "protanopia", "tritanopia"
	reducedMotion = false,
	largeText = false,
	highContrast = false,
}

------------------------------------------------------------
-- Colorblind-safe rarity color palettes
------------------------------------------------------------

local RARITY_COLORS = {
	off = {
		Common = Color3.fromRGB(255, 255, 255),
		Uncommon = Color3.fromRGB(127, 217, 127),
		Rare = Color3.fromRGB(127, 179, 217),
		Epic = Color3.fromRGB(199, 127, 217),
		Legendary = Color3.fromRGB(245, 166, 35),
		Mythic = Color3.fromRGB(255, 127, 179),
	},
	deuteranopia = {
		Common = Color3.fromRGB(230, 230, 230),
		Uncommon = Color3.fromRGB(230, 190, 60),
		Rare = Color3.fromRGB(100, 160, 230),
		Epic = Color3.fromRGB(180, 100, 200),
		Legendary = Color3.fromRGB(255, 130, 0),
		Mythic = Color3.fromRGB(255, 80, 150),
	},
	protanopia = {
		Common = Color3.fromRGB(230, 230, 230),
		Uncommon = Color3.fromRGB(220, 180, 50),
		Rare = Color3.fromRGB(90, 150, 220),
		Epic = Color3.fromRGB(170, 90, 190),
		Legendary = Color3.fromRGB(240, 120, 0),
		Mythic = Color3.fromRGB(240, 70, 140),
	},
	tritanopia = {
		Common = Color3.fromRGB(230, 230, 230),
		Uncommon = Color3.fromRGB(100, 200, 150),
		Rare = Color3.fromRGB(200, 100, 120),
		Epic = Color3.fromRGB(160, 80, 180),
		Legendary = Color3.fromRGB(240, 160, 30),
		Mythic = Color3.fromRGB(240, 60, 130),
	},
}

------------------------------------------------------------
-- Rarity shape indicators (always visible, supplement color)
------------------------------------------------------------

local RARITY_SHAPES = {
	Common = "Circle",
	Uncommon = "Triangle",
	Rare = "Diamond",
	Epic = "Pentagon",
	Legendary = "Star",
	Mythic = "Hexagon",
}

------------------------------------------------------------
-- Per-player settings cache
------------------------------------------------------------

local playerSettings = {} -- userId -> settings table

------------------------------------------------------------
-- Core functions
------------------------------------------------------------

local function getSettings(player)
	local userId = player.UserId
	if playerSettings[userId] then
		return playerSettings[userId]
	end

	-- Load from player data if available
	local playerData = _G.PlayerData and _G.PlayerData.GetData(player)
	if playerData and playerData.accessibility then
		playerSettings[userId] = playerData.accessibility
	else
		playerSettings[userId] = table.clone(DEFAULT_SETTINGS)
	end

	return playerSettings[userId]
end

local function saveSettings(player)
	local userId = player.UserId
	local settings = playerSettings[userId]
	if not settings then return end

	local playerData = _G.PlayerData and _G.PlayerData.GetData(player)
	if playerData then
		playerData.accessibility = settings
	end
end

local function validateSetting(key, value)
	if key == "colorblindMode" then
		return value == "off" or value == "deuteranopia" or value == "protanopia" or value == "tritanopia"
	elseif key == "reducedMotion" or key == "largeText" or key == "highContrast" then
		return type(value) == "boolean"
	end
	return false
end

------------------------------------------------------------
-- Global API
------------------------------------------------------------

_G.GetAccessibility = function(player)
	return getSettings(player)
end

_G.GetRarityColor = function(player, rarityName)
	local settings = getSettings(player)
	local mode = settings.colorblindMode or "off"
	local palette = RARITY_COLORS[mode] or RARITY_COLORS.off
	return palette[rarityName] or palette.Common
end

_G.GetRarityShape = function(rarityName)
	return RARITY_SHAPES[rarityName] or "Circle"
end

_G.GetRarityDisplay = function(player, rarityName)
	return {
		color = _G.GetRarityColor(player, rarityName),
		shape = _G.GetRarityShape(rarityName),
		name = rarityName,
	}
end

_G.ShouldReduceMotion = function(player)
	local settings = getSettings(player)
	return settings.reducedMotion == true
end

_G.GetTextScale = function(player)
	local settings = getSettings(player)
	return settings.largeText and 1.25 or 1.0
end

_G.IsHighContrast = function(player)
	local settings = getSettings(player)
	return settings.highContrast == true
end

------------------------------------------------------------
-- Remote handlers
------------------------------------------------------------

GetAccessibilityRemote.OnServerInvoke = function(player)
	local settings = getSettings(player)

	-- Include color palettes and shapes so client can render previews
	local mode = settings.colorblindMode or "off"
	local palette = RARITY_COLORS[mode] or RARITY_COLORS.off

	local colorData = {}
	for rarity, color in pairs(palette) do
		colorData[rarity] = { R = color.R, G = color.G, B = color.B }
	end

	return {
		settings = settings,
		rarityColors = colorData,
		rarityShapes = RARITY_SHAPES,
	}
end

SetAccessibilityRemote.OnServerEvent:Connect(function(player, key, value)
	if not validateSetting(key, value) then
		warn("[Accessibility] Invalid setting from " .. player.Name .. ": " .. tostring(key) .. " = " .. tostring(value))
		return
	end

	local settings = getSettings(player)
	settings[key] = value
	saveSettings(player)

	-- Build updated color data to send back
	local mode = settings.colorblindMode or "off"
	local palette = RARITY_COLORS[mode] or RARITY_COLORS.off

	local colorData = {}
	for rarity, color in pairs(palette) do
		colorData[rarity] = { R = color.R, G = color.G, B = color.B }
	end

	-- Sync updated settings back to client
	AccessibilitySyncRemote:FireClient(player, {
		settings = settings,
		rarityColors = colorData,
		rarityShapes = RARITY_SHAPES,
	})
end)

------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------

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
	local settings = getSettings(player)

	-- Sync settings to client on join
	local mode = settings.colorblindMode or "off"
	local palette = RARITY_COLORS[mode] or RARITY_COLORS.off

	local colorData = {}
	for rarity, color in pairs(palette) do
		colorData[rarity] = { R = color.R, G = color.G, B = color.B }
	end

	AccessibilitySyncRemote:FireClient(player, {
		settings = settings,
		rarityColors = colorData,
		rarityShapes = RARITY_SHAPES,
	})
end)

Players.PlayerRemoving:Connect(function(player)
	playerSettings[player.UserId] = nil
end)

print("[AccessibilitySystem] Initialized. Colorblind modes, reduced motion, large text, high contrast available.")
