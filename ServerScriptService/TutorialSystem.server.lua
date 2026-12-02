-- TutorialSystem.server.lua (ServerScriptService)
-- New player onboarding for CatBloom. Integrated with PlayerDataManager.
-- Exposes _G.TutorialAction(player, actionType) for other systems.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local TutorialStepRemote = Remotes:WaitForChild("TutorialStep")
local TutorialActionRemote = Remotes:WaitForChild("TutorialAction")
local TutorialSkipRemote = Remotes:WaitForChild("TutorialSkip")
local GetTutorialStateRemote = Remotes:WaitForChild("GetTutorialState")

local TUTORIAL_STEPS = {
	{ id = 1, dialogueText = "Welcome to CatBloom! I am the Curator, and one of the gardens on this street is yours. Together we will fill it with beautiful flowers, friendly cats, and so much more. Let me show you the basics.", completionEvent = "dialogue_next", highlightTarget = "none", reward = nil },
	{ id = 2, dialogueText = "First, let us walk to your garden. Follow the main street to the lot with your name on the sign and step through the gate.", completionEvent = "reached_garden", highlightTarget = "garden_plot", reward = nil },
	{ id = 3, dialogueText = "See the mushroom house by your gate? A fairy lives there. Knock on it and choose a friend. Your fairy will follow you wherever you go.", completionEvent = "chose_fairy", highlightTarget = "fairy_house", reward = nil },
	{ id = 4, dialogueText = "Here is a Petalune seed to get you started. Tap on an empty plot to plant it. Every great garden begins with a single seed.", completionEvent = "planted_seed", highlightTarget = "empty_plot", reward = { seeds = { { id = "PetaluneSeed", quantity = 1 } } } },
	{ id = 5, dialogueText = "Wonderful! Now give it a little water. Tap on the sprout to water it. Watering helps your flowers grow a bit faster. Your can holds six pours, and you refill it at the well in your garden.", completionEvent = "watered_plant", highlightTarget = "planted_flower", reward = nil },
	{ id = 6, dialogueText = "Flowers grow over time, even when you are away. Let me show you how that works. Watch closely as your Petalune blooms.", completionEvent = "time_skip_complete", highlightTarget = "planted_flower", reward = nil },
	{ id = 7, dialogueText = "Look at that, your first flower is ready to harvest! Tap on it to pick it.", completionEvent = "harvested_flower", highlightTarget = "bloomed_flower", reward = nil },
	{ id = 8, dialogueText = "Nice work! Harvesting earned you Petals, and the flower went into your inventory. Now let us visit the Seed Shop in the middle of the main street.", completionEvent = "dialogue_next", highlightTarget = "shop", reward = nil },
	{ id = 9, dialogueText = "With your Petals, you can buy new seeds. Walk up to the shop counter and take a look at what is available.", completionEvent = "bought_seed", highlightTarget = "seed_shop", reward = nil },
	{ id = 10, dialogueText = "Now for my favorite part: your museum! Step into your cottage and take the museum door, or walk to the grand museum at the end of the street. The Petalune you picked is already on display there, and you kept yours. Every species you discover appears by itself. Go and take a look.", completionEvent = "visited_museum", highlightTarget = "museum_entrance", reward = nil },
	{ id = 11, dialogueText = "You have already earned your first trophy! Every achievement becomes one. Go into your cottage, walk up to the mantel over the fireplace and place it there. Your home grows as you do.", completionEvent = "placed_trophy", highlightTarget = "none", reward = nil },
	{ id = 12, dialogueText = "Every flower, cat, and butterfly you discover gets recorded in your Collection Book. Open it up and take a look.", completionEvent = "opened_collection_book", highlightTarget = "collection_book_button", reward = nil },
	{ id = 13, dialogueText = "One more thing. Every day you will receive new quests with rewards. Check your daily quests to see what is waiting.", completionEvent = "opened_daily_quests", highlightTarget = "quest_button", reward = nil },
	{ id = 14, dialogueText = "You are all set! Your garden, your home, your museum, your adventure. Rare flowers will attract cute cats, and certain blooms bring butterflies too. Enjoy your time in CatBloom.", completionEvent = "dialogue_next", highlightTarget = "none", reward = { petals = 500, seeds = { { id = "SunbrightSeed", quantity = 1 }, { id = "DewdropSeed", quantity = 1 }, { id = "CloverbloomSeed", quantity = 1 }, { id = "PuffroseSeed", quantity = 1 }, { id = "PetaluneSeed", quantity = 1 } }, guaranteedCat = "MeadowTabby" } },
}

local TOTAL_STEPS = #TUTORIAL_STEPS
local SKIP_AFTER_STEP = 0   -- The tutorial can be skipped at any time

local function grantRewards(player, rewards)
	if not rewards or not _G.PlayerData then return end
	local data = _G.PlayerData.GetData(player)
	if not data then return end

	if rewards.petals then _G.PlayerData.AddCurrency(player, "petals", rewards.petals) end
	if rewards.seeds then
		for _, s in ipairs(rewards.seeds) do
			for _ = 1, (s.quantity or 1) do _G.PlayerData.AddItem(player, "seeds", s.id) end
		end
	end
	if rewards.guaranteedCat then
		_G.PlayerData.AddItem(player, "cats", { species = rewards.guaranteedCat, rarity = "Common", friendship = 0, acquiredAt = os.time() })
		_G.PlayerData.AddDiscovery(player, "Cats", rewards.guaranteedCat)
	end
end

local function advanceStep(player, data)
	local tut = data.tutorial
	if not tut or tut.completed then return end

	local step = TUTORIAL_STEPS[tut.currentStep]
	if step and step.reward then grantRewards(player, step.reward) end

	tut.currentStep = tut.currentStep + 1
	if tut.currentStep > TOTAL_STEPS then
		tut.completed = true
		TutorialStepRemote:FireClient(player, { action = "complete", totalSteps = TOTAL_STEPS })
		return
	end

	local nextStep = TUTORIAL_STEPS[tut.currentStep]
	TutorialStepRemote:FireClient(player, {
		action = "show_step", stepIndex = tut.currentStep, totalSteps = TOTAL_STEPS,
		dialogueText = nextStep.dialogueText, highlightTarget = nextStep.highlightTarget,
		completionEvent = nextStep.completionEvent,
		canSkip = tut.currentStep > SKIP_AFTER_STEP,
	})

	-- The "watch it bloom" step: after a short pause, finish growing everything
	-- in the new player's garden so they can harvest right away.
	if nextStep.completionEvent == "time_skip_complete" then
		local stepNumber = tut.currentStep
		task.delay(4, function()
			if not player.Parent or tut.completed or tut.currentStep ~= stepNumber then
				return
			end
			for _, plot in pairs(data.garden and data.garden.plots or {}) do
				if plot.flowerId then
					plot.plantedAt = 0
				end
			end
			if _G.RefreshGarden then
				_G.RefreshGarden(player)
			end
			_G.TutorialAction(player, "time_skip_complete")
		end)
	end
end

-- Global hook for other systems
_G.TutorialAction = function(player, actionType)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.tutorial or data.tutorial.completed then return end
	local step = TUTORIAL_STEPS[data.tutorial.currentStep]
	-- The Next button moves on from any step, so nobody gets stuck
	if step and (actionType == step.completionEvent or actionType == "next_pressed") then
		advanceStep(player, data)
	end
end

TutorialActionRemote.OnServerEvent:Connect(function(player, actionType)
	_G.TutorialAction(player, actionType)
end)

TutorialSkipRemote.OnServerEvent:Connect(function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.tutorial or data.tutorial.completed then return end
	if data.tutorial.currentStep <= SKIP_AFTER_STEP then return end
	local finalStep = TUTORIAL_STEPS[TOTAL_STEPS]
	if finalStep and finalStep.reward then grantRewards(player, finalStep.reward) end
	data.tutorial.completed = true
	data.tutorial.skipped = true
	TutorialStepRemote:FireClient(player, { action = "complete", skipped = true, totalSteps = TOTAL_STEPS })
end)

GetTutorialStateRemote.OnServerInvoke = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	-- Data may still be loading just after joining. Say so, and the client asks again.
	if not data then return { loading = true } end
	if not data.tutorial or data.tutorial.completed then return { completed = true } end
	local step = TUTORIAL_STEPS[data.tutorial.currentStep]
	if not step then return { completed = true } end
	return {
		completed = false, stepIndex = data.tutorial.currentStep, totalSteps = TOTAL_STEPS,
		dialogueText = step.dialogueText, highlightTarget = step.highlightTarget,
		completionEvent = step.completionEvent,
		canSkip = data.tutorial.currentStep > SKIP_AFTER_STEP,
	}
end

Players.PlayerAdded:Connect(function(player)
	-- Wait for the player's data rather than guessing how long it takes to load
	local data = nil
	for _ = 1, 30 do
		data = _G.PlayerData and _G.PlayerData.GetData(player)
		if data or not player.Parent then break end
		task.wait(1)
	end
	if not data or not data.tutorial then return end
	if data.tutorial.completed then return end

	task.wait(2)
	local step = TUTORIAL_STEPS[data.tutorial.currentStep]
	if step then
		TutorialStepRemote:FireClient(player, {
			action = "show_step", stepIndex = data.tutorial.currentStep, totalSteps = TOTAL_STEPS,
			dialogueText = step.dialogueText, highlightTarget = step.highlightTarget,
			completionEvent = step.completionEvent,
			canSkip = data.tutorial.currentStep > SKIP_AFTER_STEP,
		})
	end
end)

print("[TutorialSystem] Tutorial system initialized")
