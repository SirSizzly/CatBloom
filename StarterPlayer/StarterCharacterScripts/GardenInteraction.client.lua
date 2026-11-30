-- GardenInteraction.client.lua (StarterCharacterScripts)
-- Proximity prompts for garden actions: plant, water, harvest, shop, museum, trade
-- Mobile optimized with large activation distances and visual feedback

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local character = script.Parent

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlantSeedRemote = Remotes:WaitForChild("PlantSeed")
local WaterPlantRemote = Remotes:WaitForChild("WaterPlant")
local HarvestFlowerRemote = Remotes:WaitForChild("HarvestFlower")
local HybridizeFlowersRemote = Remotes:WaitForChild("HybridizeFlowers")
local RequestTradeRemote = Remotes:WaitForChild("RequestTrade")
local VisitMuseumRemote = Remotes:WaitForChild("VisitMuseum")
local TutorialActionRemote = Remotes:WaitForChild("TutorialAction")

local COLORS = SharedTypes.UIColors

-- Configuration for proximity prompts
local PROMPT_CONFIG = {
	Plant = {
		actionText = "Plant",
		objectText = "Garden Plot",
		holdDuration = 0.3,
		maxDistance = 10,
		keyboardKey = Enum.KeyCode.E,
		color = COLORS.accent,
	},
	Water = {
		actionText = "Water",
		objectText = "Growing Flower",
		holdDuration = 0.3,
		maxDistance = 10,
		keyboardKey = Enum.KeyCode.E,
		color = Color3.fromRGB(100, 180, 220),
	},
	Harvest = {
		actionText = "Harvest",
		objectText = "Ready to Pick!",
		holdDuration = 0.3,
		maxDistance = 10,
		keyboardKey = Enum.KeyCode.E,
		color = COLORS.streakGold,
	},
	Hybridize = {
		actionText = "Cross Pollinate",
		objectText = "Two compatible flowers",
		holdDuration = 0.5,
		maxDistance = 10,
		keyboardKey = Enum.KeyCode.F,
		color = COLORS.weeklyAccent,
	},
	Shop = {
		actionText = "Browse",
		objectText = "Seed Shop",
		holdDuration = 0,
		maxDistance = 12,
		keyboardKey = Enum.KeyCode.E,
		color = COLORS.streakGold,
	},
	Museum = {
		actionText = "Enter",
		objectText = "Museum",
		holdDuration = 0,
		maxDistance = 12,
		keyboardKey = Enum.KeyCode.E,
		color = COLORS.accent,
	},
	Trade = {
		actionText = "Trade",
		objectText = "",
		holdDuration = 0.3,
		maxDistance = 15,
		keyboardKey = Enum.KeyCode.T,
		color = COLORS.weeklyAccent,
	},
	VisitMuseum = {
		actionText = "Visit Museum",
		objectText = "",
		holdDuration = 0.3,
		maxDistance = 15,
		keyboardKey = Enum.KeyCode.V,
		color = COLORS.accent,
	},
}

-- Visual feedback functions
local function createParticleEffect(position, color, count)
	-- Create temporary particle emitter at position
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.5, 0.5, 0.5)
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 1
	part.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(360, 360)
	emitter.Parent = part

	emitter:Emit(count or 10)

	task.delay(1.5, function()
		if part.Parent then
			part:Destroy()
		end
	end)
end

local function flashObject(object, color)
	-- Brief glow effect on the object
	if not object or not object:IsA("BasePart") then
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.FillColor = color
	highlight.FillTransparency = 0.5
	highlight.OutlineColor = color
	highlight.OutlineTransparency = 0
	highlight.Parent = object

	TweenService:Create(highlight, TweenInfo.new(0.5), {
		FillTransparency = 1,
		OutlineTransparency = 1,
	}):Play()

	task.delay(0.6, function()
		if highlight.Parent then
			highlight:Destroy()
		end
	end)
end

-- Handle proximity prompt triggers
-- The game world should have ProximityPrompts attached to garden plots, NPCs, etc.
-- This script listens for them and sends the appropriate remote events.

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer ~= player then
		return
	end

	local promptName = prompt.Name
	local parentPart = prompt.Parent

	if promptName == "PlantPrompt" then
		-- Plant a seed in this plot
		local plotId = parentPart:GetAttribute("PlotId")
		if plotId then
			PlantSeedRemote:FireServer({ plotId = plotId })
			createParticleEffect(parentPart.Position, COLORS.accent, 8)
			flashObject(parentPart, COLORS.accent)

			-- Tutorial hook
			TutorialActionRemote:FireServer("PlantSeed")
		end

	elseif promptName == "WaterPrompt" then
		-- Water a growing flower
		local plotId = parentPart:GetAttribute("PlotId")
		if plotId then
			WaterPlantRemote:FireServer({ plotId = plotId })
			createParticleEffect(parentPart.Position + Vector3.new(0, 2, 0), Color3.fromRGB(100, 180, 220), 15)
			flashObject(parentPart, Color3.fromRGB(100, 180, 220))

			TutorialActionRemote:FireServer("WaterPlant")
		end

	elseif promptName == "HarvestPrompt" then
		-- Harvest a ready flower
		local plotId = parentPart:GetAttribute("PlotId")
		if plotId then
			HarvestFlowerRemote:FireServer({ plotId = plotId })
			createParticleEffect(parentPart.Position + Vector3.new(0, 1, 0), COLORS.streakGold, 20)
			flashObject(parentPart, COLORS.streakGold)

			TutorialActionRemote:FireServer("HarvestFlower")
		end

	elseif promptName == "HybridizePrompt" then
		-- Cross-pollinate two adjacent flowers
		local plotId1 = parentPart:GetAttribute("PlotId1")
		local plotId2 = parentPart:GetAttribute("PlotId2")
		if plotId1 and plotId2 then
			HybridizeFlowersRemote:FireServer({ plotId1 = plotId1, plotId2 = plotId2 })
			createParticleEffect(parentPart.Position + Vector3.new(0, 1.5, 0), COLORS.weeklyAccent, 25)
		end

	elseif promptName == "ShopPrompt" then
		-- Open the shop UI
		if _G.OpenShop then
			_G.OpenShop()
		end

	elseif promptName == "MuseumPrompt" then
		-- Open the museum UI (own museum)
		if _G.OpenMuseum then
			_G.OpenMuseum(nil)
		end

		TutorialActionRemote:FireServer("EnterMuseum")

	elseif promptName == "TradePrompt" then
		-- Request a trade with this player
		local targetPlayer = parentPart:GetAttribute("PlayerId")
		if targetPlayer then
			RequestTradeRemote:FireServer(targetPlayer)
		end

	elseif promptName == "VisitMuseumPrompt" then
		-- Visit another player's museum
		local targetPlayerName = parentPart:GetAttribute("PlayerName")
		if targetPlayerName and _G.OpenMuseum then
			_G.OpenMuseum(targetPlayerName)
			VisitMuseumRemote:FireServer(targetPlayerName)
		end

	elseif promptName == "CatPrompt" then
		-- Interact with a cat
		local catId = parentPart:GetAttribute("CatId")
		if catId then
			local InteractCatRemote = Remotes:FindFirstChild("InteractCat")
			if InteractCatRemote then
				InteractCatRemote:FireServer(catId)
			end
			createParticleEffect(parentPart.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 200), 8)
		end
	end
end)

-- Setup proximity prompts on other players for trade/visit
local function setupPlayerPrompts(otherPlayer)
	if otherPlayer == player then
		return
	end

	local function onCharacterAdded(otherCharacter)
		local rootPart = otherCharacter:WaitForChild("HumanoidRootPart", 10)
		if not rootPart then
			return
		end

		-- Trade prompt
		local tradePrompt = Instance.new("ProximityPrompt")
		tradePrompt.Name = "TradePrompt"
		tradePrompt.ActionText = "Trade"
		tradePrompt.ObjectText = otherPlayer.DisplayName
		tradePrompt.HoldDuration = 0.3
		tradePrompt.MaxActivationDistance = 15
		tradePrompt.KeyboardKeyCode = Enum.KeyCode.T
		tradePrompt.RequiresLineOfSight = false
		tradePrompt.Parent = rootPart

		rootPart:SetAttribute("PlayerId", otherPlayer.UserId)
		rootPart:SetAttribute("PlayerName", otherPlayer.Name)

		-- Visit museum prompt
		local visitPrompt = Instance.new("ProximityPrompt")
		visitPrompt.Name = "VisitMuseumPrompt"
		visitPrompt.ActionText = "Visit Museum"
		visitPrompt.ObjectText = otherPlayer.DisplayName
		visitPrompt.HoldDuration = 0.3
		visitPrompt.MaxActivationDistance = 15
		visitPrompt.KeyboardKeyCode = Enum.KeyCode.V
		visitPrompt.RequiresLineOfSight = false
		visitPrompt.UIOffset = Vector2.new(0, 40)
		visitPrompt.Parent = rootPart
	end

	if otherPlayer.Character then
		onCharacterAdded(otherPlayer.Character)
	end
	otherPlayer.CharacterAdded:Connect(onCharacterAdded)
end

-- Setup prompts for existing and new players
for _, otherPlayer in ipairs(Players:GetPlayers()) do
	setupPlayerPrompts(otherPlayer)
end
Players.PlayerAdded:Connect(setupPlayerPrompts)
