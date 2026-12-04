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
	{ id = 2, dialogueText = "First, let us walk to your garden. Follow the main street to the lot with your name on the sign and step through the gate.", waitingText = "Walk to your garden", completionEvent = "reached_garden", highlightTarget = "garden_plot", reward = nil },
	{ id = 3, dialogueText = "See the mushroom house by your gate? A fairy lives there. Knock on it and choose a friend. Your fairy will follow you wherever you go.", waitingText = "Knock on the mushroom house", completionEvent = "chose_fairy", highlightTarget = "fairy_house", reward = nil },
	{ id = 4, dialogueText = "Here is a Petalune seed to get you started. Tap on an empty plot to plant it. Every great garden begins with a single seed.", waitingText = "Plant the Petalune seed", completionEvent = "planted_seed", highlightTarget = "empty_plot", reward = { seeds = { { id = "PetaluneSeed", quantity = 1 } } } },
	{ id = 5, dialogueText = "Wonderful! Now give it a little water. Tap on the sprout to water it. Watering helps your flowers grow a bit faster. Your can holds six pours, and you refill it at the well in your garden.", waitingText = "Water the sprout", completionEvent = "watered_plant", highlightTarget = "planted_flower", reward = nil },
	{ id = 6, dialogueText = "Flowers grow over time, even when you are away. Let me show you how that works. Watch closely as your Petalune blooms.", waitingText = "Watch it grow", completionEvent = "time_skip_complete", highlightTarget = "planted_flower", reward = nil },
	{ id = 7, dialogueText = "Look at that, your first flower is ready to harvest! Tap on it to pick it.", waitingText = "Harvest the flower", completionEvent = "harvested_flower", highlightTarget = "bloomed_flower", reward = nil },
	{ id = 8, dialogueText = "Nice work! Harvesting earned you Petals, and the flower went into your inventory. Now let us visit the Seed Shop in the middle of the main street.", completionEvent = "dialogue_next", highlightTarget = "shop", reward = nil },
	{ id = 9, dialogueText = "With your Petals, you can buy new seeds. Walk up to the shop counter and take a look at what is available.", waitingText = "Buy a seed at the shop", completionEvent = "bought_seed", highlightTarget = "seed_shop", reward = nil },
	{ id = 10, dialogueText = "Now for my favorite part: your museum! Step into your cottage and take the museum door, or walk to the grand museum at the end of the street. The Petalune you picked is already on display there, and you kept yours. Every species you discover appears by itself. Go and take a look.", waitingText = "Visit your museum", completionEvent = "visited_museum", highlightTarget = "museum_entrance", reward = nil },
	{ id = 11, dialogueText = "You have already earned your first trophy! Every achievement becomes one. Go into your cottage, walk up to the mantel over the fireplace and place it there. Your home grows as you do.", waitingText = "Place the trophy on your mantel", completionEvent = "placed_trophy", highlightTarget = "none", reward = nil },
	{ id = 12, dialogueText = "Every flower, cat, and butterfly you discover gets recorded in your Collection Book. Open it up and take a look.", waitingText = "Open your Collection Book", completionEvent = "opened_collection_book", highlightTarget = "collection_book_button", reward = nil },
	{ id = 13, dialogueText = "One more thing. Every day you will receive new quests with rewards. Check your daily quests to see what is waiting.", waitingText = "Open your daily quests", completionEvent = "opened_daily_quests", highlightTarget = "quest_button", reward = nil },
	{ id = 14, dialogueText = "You are all set! Your garden, your home, your museum, your adventure. Rare flowers will attract cute cats, and certain blooms bring butterflies too. Enjoy your time in CatBloom.", completionEvent = "dialogue_next", highlightTarget = "none", reward = { petals = 500, seeds = { { id = "SunbrightSeed", quantity = 1 }, { id = "DewdropSeed", quantity = 1 }, { id = "CloverbloomSeed", quantity = 1 }, { id = "PuffroseSeed", quantity = 1 }, { id = "PetaluneSeed", quantity = 1 } }, guaranteedCat = "MeadowTabby" } },
}

local TOTAL_STEPS = #TUTORIAL_STEPS
local SKIP_AFTER_STEP = 0   -- The tutorial can be skipped at any time

-- A step that asks for an action no longer hands you a Next button to walk
-- past it with. The way out of the tutorial is Skip, which is always there.
-- The one exception is a step that has sat unfinished for this long: if
-- something in the game is broken, nobody should be trapped behind it, so
-- Next comes back as an escape hatch.
local ACTION_UNLOCK_SECONDS = 180

local function needsAction(step)
	return step ~= nil and step.completionEvent ~= "dialogue_next"
end

-- How long is left before the escape hatch appears, 0 meaning it is already
-- there and nil meaning this step never needed one.
local function unlockIn(step, tut)
	if not needsAction(step) then return nil end
	local startedAt = tut.stepStartedAt or 0
	if startedAt <= 0 then return ACTION_UNLOCK_SECONDS end
	return math.max(0, ACTION_UNLOCK_SECONDS - (os.time() - startedAt))
end

local function stepPayload(step, tut, action)
	return {
		action = action, stepIndex = tut.currentStep, totalSteps = TOTAL_STEPS,
		dialogueText = step.dialogueText, highlightTarget = step.highlightTarget,
		completionEvent = step.completionEvent,
		needsAction = needsAction(step),
		waitingText = step.waitingText,
		unlockIn = unlockIn(step, tut),
		canSkip = tut.currentStep > SKIP_AFTER_STEP,
	}
end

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
	tut.stepStartedAt = os.time()
	TutorialStepRemote:FireClient(player, stepPayload(nextStep, tut, "show_step"))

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
	if not step then return end

	if actionType == step.completionEvent then
		advanceStep(player, data)
		return
	end

	-- Next only moves a talk step along. On a step that asks for an action it
	-- is refused until the step has gone unfinished long enough to look broken,
	-- and the client is told so rather than left wondering.
	if actionType == "next_pressed" then
		local left = unlockIn(step, data.tutorial)
		if left == nil or left <= 0 then
			advanceStep(player, data)
		else
			TutorialStepRemote:FireClient(player, {
				action = "still_waiting",
				stepIndex = data.tutorial.currentStep,
				waitingText = step.waitingText,
				unlockIn = left,
			})
		end
	end
end

-- Push the current step to a player's screen. Used when the tutorial is
-- restarted from the admin panel, which changes the data without the client
-- being told anything.
_G.ShowTutorialStep = function(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data or not data.tutorial or data.tutorial.completed then return false end
	local step = TUTORIAL_STEPS[data.tutorial.currentStep]
	if not step then return false end
	data.tutorial.stepStartedAt = os.time()
	TutorialStepRemote:FireClient(player, stepPayload(step, data.tutorial, "show_step"))
	return true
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
	local payload = stepPayload(step, data.tutorial, "show_step")
	payload.completed = false
	return payload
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

	-- A first arrival starts under the welcome arch rather than out on the
	-- spawn plaza behind it, so the first thing a new player sees is the
	-- gateway with the street running away through it. Everybody who has
	-- finished the tutorial keeps arriving on the plaza as before.
	task.spawn(function()
		local world = workspace:FindFirstChild("CatBloomWorld")
		local gateway = world and world:FindFirstChild("StreetLife")
		gateway = gateway and gateway:FindFirstChild("Gateway")
		local arch = gateway and gateway:FindFirstChild("Scene_bloom_arch")
		if not arch then return end
		local at = arch:GetPivot().Position
		local function placeAtArch(character)
			local root = character:WaitForChild("HumanoidRootPart", 6)
			if not root then return end
			-- A few studs inside the arch, facing down the street
			local spot = Vector3.new(at.X + 7, at.Y - 8, at.Z)
			character:PivotTo(CFrame.lookAt(spot + Vector3.new(0, 3, 0), spot + Vector3.new(30, 3, 0)))
		end
		if player.Character then placeAtArch(player.Character) end
		player.CharacterAdded:Connect(function(character)
			if data.tutorial and data.tutorial.completed then return end
			task.wait(0.4)
			placeAtArch(character)
		end)
	end)

	task.wait(2)
	local step = TUTORIAL_STEPS[data.tutorial.currentStep]
	if step then
		-- The clock starts again on arrival. Time spent logged out is not time
		-- spent stuck on the step.
		data.tutorial.stepStartedAt = os.time()
		TutorialStepRemote:FireClient(player, stepPayload(step, data.tutorial, "show_step"))
	end
end)

print("[TutorialSystem] Tutorial system initialized")
