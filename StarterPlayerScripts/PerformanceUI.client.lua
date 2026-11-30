-- PerformanceUI.client.lua (StarterPlayerScripts)
-- Client-side performance optimization for Wildbloom
-- LOD, render scaling, particle budget, auto-quality detection

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

------------------------------------------------------------
-- Platform detection
------------------------------------------------------------

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local isConsole = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
local isDesktop = not isMobile and not isConsole

local platformName = isMobile and "Mobile" or (isConsole and "Console" or "Desktop")

------------------------------------------------------------
-- Quality settings
------------------------------------------------------------

local QualityLevel = {
	LOW = 1,
	MEDIUM = 2,
	HIGH = 3,
}

local currentQuality = isMobile and QualityLevel.MEDIUM or QualityLevel.HIGH

local QUALITY_CONFIG = {
	[QualityLevel.LOW] = {
		particleBudget = 10,
		renderDistance = 200,
		shadowsEnabled = false,
		decorationLODDistance = 50,
		gardenLODDistance = 80,
		weatherParticles = 0.3,
	},
	[QualityLevel.MEDIUM] = {
		particleBudget = isMobile and 20 or 35,
		renderDistance = isMobile and 300 or 400,
		shadowsEnabled = not isMobile,
		decorationLODDistance = 80,
		gardenLODDistance = 120,
		weatherParticles = isMobile and 0.5 or 0.8,
	},
	[QualityLevel.HIGH] = {
		particleBudget = 50,
		renderDistance = 500,
		shadowsEnabled = true,
		decorationLODDistance = 150,
		gardenLODDistance = 200,
		weatherParticles = 1.0,
	},
}

------------------------------------------------------------
-- FPS Tracking
------------------------------------------------------------

local fpsHistory = {}
local FPS_SAMPLE_COUNT = 60
local currentFPS = 60

RunService.RenderStepped:Connect(function(dt)
	local fps = math.floor(1 / dt)
	table.insert(fpsHistory, fps)
	if #fpsHistory > FPS_SAMPLE_COUNT then
		table.remove(fpsHistory, 1)
	end

	-- Calculate average
	local total = 0
	for _, f in ipairs(fpsHistory) do
		total = total + f
	end
	currentFPS = math.floor(total / #fpsHistory)
end)

------------------------------------------------------------
-- Auto-quality detection
------------------------------------------------------------

local autoQualityEnabled = true
local lastAutoAdjust = 0
local AUTO_ADJUST_COOLDOWN = 30 -- Don't adjust more than once every 30 seconds

local function autoAdjustQuality()
	if not autoQualityEnabled then return end

	local now = os.clock()
	if now - lastAutoAdjust < AUTO_ADJUST_COOLDOWN then return end

	if currentFPS < 25 and currentQuality > QualityLevel.LOW then
		-- Drop quality
		currentQuality = currentQuality - 1
		lastAutoAdjust = now
		applyQualitySettings()

		-- Notify player
		if _G.Notify then
			-- Using a simple approach since we might not have the notification system on client
			print("[Performance] Quality reduced to improve frame rate.")
		end
	elseif currentFPS > 55 and currentQuality < QualityLevel.HIGH then
		-- Raise quality if stable high FPS for a while
		if #fpsHistory >= FPS_SAMPLE_COUNT then
			local allAbove50 = true
			for _, f in ipairs(fpsHistory) do
				if f < 50 then
					allAbove50 = false
					break
				end
			end
			if allAbove50 then
				currentQuality = currentQuality + 1
				lastAutoAdjust = now
				applyQualitySettings()
			end
		end
	end
end

------------------------------------------------------------
-- Apply quality settings
------------------------------------------------------------

function applyQualitySettings()
	local config = QUALITY_CONFIG[currentQuality]
	if not config then return end

	-- Shadows
	if Lighting:FindFirstChildOfClass("ShadowMap") then
		-- Modern lighting
	end
	Lighting.GlobalShadows = config.shadowsEnabled

	-- Render distance (StreamingEnabled handles most of this)
	-- We adjust camera far plane if needed
	if camera then
		-- Roblox handles this via StreamingEnabled, but we can hint
	end

	-- Particle budget enforcement
	enforceParticleBudget(config.particleBudget)

	print(string.format("[Performance] Quality set to %s (FPS: %d, Platform: %s)",
		currentQuality == QualityLevel.LOW and "Low" or (currentQuality == QualityLevel.MEDIUM and "Medium" or "High"),
		currentFPS,
		platformName
	))
end

------------------------------------------------------------
-- Particle budget enforcement
------------------------------------------------------------

local function getAllParticleEmitters()
	local emitters = {}
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if desc:IsA("ParticleEmitter") and desc.Enabled then
			table.insert(emitters, desc)
		end
	end
	return emitters
end

function enforceParticleBudget(budget)
	local emitters = getAllParticleEmitters()

	-- Sort by priority (closer to player = higher priority)
	local character = player.Character
	local playerPos = character and character:GetPivot().Position or Vector3.new(0, 0, 0)

	table.sort(emitters, function(a, b)
		local distA = (a.Parent and a.Parent:IsA("BasePart")) and (a.Parent.Position - playerPos).Magnitude or 9999
		local distB = (b.Parent and b.Parent:IsA("BasePart")) and (b.Parent.Position - playerPos).Magnitude or 9999
		return distA < distB
	end)

	-- Enable up to budget, disable the rest
	for i, emitter in ipairs(emitters) do
		if i <= budget then
			emitter.Rate = emitter:GetAttribute("OriginalRate") or emitter.Rate
		else
			if not emitter:GetAttribute("OriginalRate") then
				emitter:SetAttribute("OriginalRate", emitter.Rate)
			end
			emitter.Rate = 0
		end
	end
end

------------------------------------------------------------
-- LOD System (Level of Detail)
------------------------------------------------------------

local LOD_CHECK_INTERVAL = 2 -- Check every 2 seconds
local LOD_CONFIGS = {
	near = { transparency = 0, detailLevel = Enum.ModelLevelOfDetail.Automatic },
	mid = { transparency = 0, detailLevel = Enum.ModelLevelOfDetail.StreamingMesh },
	far = { transparency = 0.3, detailLevel = Enum.ModelLevelOfDetail.StreamingMesh },
	hidden = { transparency = 1, detailLevel = Enum.ModelLevelOfDetail.StreamingMesh },
}

local function updateLOD()
	local config = QUALITY_CONFIG[currentQuality]
	if not config then return end

	local character = player.Character
	if not character then return end
	local playerPos = character:GetPivot().Position

	-- Find all garden plots and decorations
	local gardenFolder = Workspace:FindFirstChild("Gardens")
	if not gardenFolder then return end

	for _, gardenPlot in ipairs(gardenFolder:GetChildren()) do
		if gardenPlot:IsA("Model") or gardenPlot:IsA("Folder") then
			local plotPos = Vector3.new(0, 0, 0)
			if gardenPlot:IsA("Model") and gardenPlot.PrimaryPart then
				plotPos = gardenPlot.PrimaryPart.Position
			end

			local distance = (plotPos - playerPos).Magnitude

			-- Apply LOD based on distance
			for _, part in ipairs(gardenPlot:GetDescendants()) do
				if part:IsA("BasePart") then
					if distance > config.renderDistance then
						part.Transparency = 1
					elseif distance > config.gardenLODDistance then
						part.Transparency = part:GetAttribute("OriginalTransparency") or 0
						-- Could reduce mesh detail here if using MeshParts
					else
						part.Transparency = part:GetAttribute("OriginalTransparency") or 0
					end
				end
			end
		end
	end
end

------------------------------------------------------------
-- Periodic checks
------------------------------------------------------------

-- Auto-quality check every 10 seconds
task.spawn(function()
	task.wait(15) -- Let game stabilize first
	while true do
		autoAdjustQuality()
		task.wait(10)
	end
end)

-- LOD update
task.spawn(function()
	while true do
		task.wait(LOD_CHECK_INTERVAL)
		updateLOD()
	end
end)

-- Particle budget enforcement every 5 seconds
task.spawn(function()
	while true do
		task.wait(5)
		local config = QUALITY_CONFIG[currentQuality]
		if config then
			enforceParticleBudget(config.particleBudget)
		end
	end
end)

------------------------------------------------------------
-- Global client API
------------------------------------------------------------

_G.ClientPerformance = {
	GetFPS = function()
		return currentFPS
	end,

	GetQuality = function()
		if currentQuality == QualityLevel.LOW then return "Low"
		elseif currentQuality == QualityLevel.MEDIUM then return "Medium"
		else return "High"
		end
	end,

	GetQualityLevel = function()
		return currentQuality
	end,

	SetQuality = function(level)
		if level >= QualityLevel.LOW and level <= QualityLevel.HIGH then
			currentQuality = level
			autoQualityEnabled = false -- Disable auto when manually set
			applyQualitySettings()
		end
	end,

	SetAutoQuality = function(enabled)
		autoQualityEnabled = enabled
	end,

	GetPlatform = function()
		return platformName
	end,

	IsMobile = function()
		return isMobile
	end,

	GetConfig = function()
		return QUALITY_CONFIG[currentQuality]
	end,

	GetWeatherParticleMultiplier = function()
		local config = QUALITY_CONFIG[currentQuality]
		return config and config.weatherParticles or 1.0
	end,
}

-- Initial setup
applyQualitySettings()
print(string.format("[Performance] Client initialized. Platform: %s, Quality: %s",
	platformName,
	_G.ClientPerformance.GetQuality()
))
