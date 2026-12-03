-- NPCTalk.client.lua (StarterPlayerScripts)
-- Lets players chat with the townsfolk. Walking up to Curator Bloom or Poppy
-- shows a Talk prompt. They answer with a tip in a small speech card, with
-- their portrait beside it. Some of the Curator's lines use the player's own
-- progress, so the advice stays useful.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local TALKERS = {
	Curator = { portrait = "Curator", name = "Curator Bloom", voice = "curator" },
	CuratorAtMuseum = { portrait = "Curator", name = "Curator Bloom", voice = "curator" },
	Shopkeeper = { portrait = "Shopkeeper", name = "Poppy the Shopkeeper", voice = "poppy" },
}

-- What each voice sounds like. No words, just a base pitch for the blips that
-- run while a line types, so the Curator reads as low and unhurried and Poppy
-- as bright and quick. Every villager gets an entry here as they get lines.
local VOICES = {
	curator =    { pitch = 0.74, every = 3 },
	poppy =      { pitch = 1.18, every = 3 },
	rowan =      { pitch = 0.66, every = 4 },
	marigold =   { pitch = 1.32, every = 3 },
	thistle =    { pitch = 0.92, every = 3 },
	clementine = { pitch = 1.24, every = 2 },
}
local DEFAULT_VOICE = { pitch = 1, every = 3 }

local LINES = {
	curator = {
		"Cats visit gardens that grow the flowers they love. Pet a visitor a few times and it may decide to move in.",
		"Plant two grown flowers side by side, then tap one of them. With luck you will get a hybrid seed.",
		"Your cottage is your home. Every achievement you earn becomes a trophy to display inside, and the museum door is in the living room.",
		"Butterflies come when the right flowers are in bloom. Stay close and swing your net when one appears.",
		"Need more room? The sign at the back of your garden clears another row of land.",
		"Every cat that moves in brings a gift: faster growth, better luck, or a second bloom now and then.",
		"The mushroom house in your garden is home to a fairy. Knock and choose who lives there.",
	},
	poppy = {
		"Welcome in! Rarer seeds take longer to grow, but their flowers sell for much more.",
		"Decorations go in your front yard, where the whole street can admire them. Open More, then Decorate.",
		"Psst. A Cloverbloom or a Honeyveil growing in your garden helps hybrids take more often.",
		"Dewdrops only buy pretty things. Nothing in my shop is pay to win.",
		"Flowers keep growing while you are away. Plant the slow ones before you log off.",
		"Step up to the counter whenever you are ready to shop.",
	},
}

------------------------------------------------------------------------
-- Speech card
------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NPCTalkGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 15
screenGui.Parent = playerGui

local card = Instance.new("Frame")
card.Name = "SpeechCard"
card.Size = UDim2.new(0, 460, 0, 118)
card.Position = UDim2.new(0.5, 0, 1, -84)
card.AnchorPoint = Vector2.new(0.5, 1)
card.BackgroundColor3 = Color3.fromRGB(255, 249, 240)
card.Visible = false
card.Parent = screenGui
local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 16)
cardCorner.Parent = card
local cardStroke = Instance.new("UIStroke")
cardStroke.Color = Color3.fromRGB(226, 212, 190)
cardStroke.Thickness = 2
cardStroke.Parent = card
local cardFit = Instance.new("UISizeConstraint")
cardFit.MaxSize = Vector2.new(460, 118)
cardFit.Parent = card

local portraitView = Instance.new("ViewportFrame")
portraitView.Name = "Portrait"
portraitView.Size = UDim2.new(0, 72, 0, 72)
portraitView.Position = UDim2.new(0, 12, 0.5, 0)
portraitView.AnchorPoint = Vector2.new(0, 0.5)
portraitView.BackgroundColor3 = Color3.fromRGB(232, 240, 222)
portraitView.Ambient = Color3.fromRGB(210, 210, 210)
portraitView.LightColor = Color3.fromRGB(255, 255, 255)
portraitView.Parent = card
local portraitCorner = Instance.new("UICorner")
portraitCorner.CornerRadius = UDim.new(0, 14)
portraitCorner.Parent = portraitView

local nameLabel = Instance.new("TextLabel")
nameLabel.Name = "Speaker"
nameLabel.Size = UDim2.new(1, -150, 0, 20)
nameLabel.Position = UDim2.new(0, 96, 0, 10)
nameLabel.BackgroundTransparency = 1
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.TextColor3 = Color3.fromRGB(110, 150, 100)
nameLabel.TextSize = 15
nameLabel.Font = Enum.Font.FredokaOne
nameLabel.Parent = card

local speech = Instance.new("TextLabel")
speech.Name = "Speech"
speech.Size = UDim2.new(1, -112, 0, 56)
speech.Position = UDim2.new(0, 96, 0, 30)
speech.BackgroundTransparency = 1
speech.TextXAlignment = Enum.TextXAlignment.Left
speech.TextYAlignment = Enum.TextYAlignment.Top
speech.TextWrapped = true
speech.TextColor3 = Color3.fromRGB(92, 74, 60)
speech.TextSize = 13
speech.Font = Enum.Font.Gotham
speech.Parent = card

local moreBtn = Instance.new("TextButton")
moreBtn.Name = "MoreButton"
moreBtn.Size = UDim2.new(0, 84, 0, 26)
moreBtn.Position = UDim2.new(1, -106, 1, -10)
moreBtn.AnchorPoint = Vector2.new(1, 1)
moreBtn.BackgroundColor3 = Color3.fromRGB(150, 205, 140)
moreBtn.Text = "Tell me more"
moreBtn.TextColor3 = Color3.fromRGB(70, 120, 70)
moreBtn.TextSize = 12
moreBtn.Font = Enum.Font.FredokaOne
moreBtn.Parent = card
local moreCorner = Instance.new("UICorner")
moreCorner.CornerRadius = UDim.new(0, 10)
moreCorner.Parent = moreBtn

local byeBtn = Instance.new("TextButton")
byeBtn.Name = "ByeButton"
byeBtn.Size = UDim2.new(0, 84, 0, 26)
byeBtn.Position = UDim2.new(1, -14, 1, -10)
byeBtn.AnchorPoint = Vector2.new(1, 1)
byeBtn.BackgroundColor3 = Color3.fromRGB(240, 232, 220)
byeBtn.Text = "Goodbye"
byeBtn.TextColor3 = Color3.fromRGB(92, 74, 60)
byeBtn.TextSize = 12
byeBtn.Font = Enum.Font.FredokaOne
byeBtn.Parent = card
local byeCorner = Instance.new("UICorner")
byeCorner.CornerRadius = UDim.new(0, 10)
byeCorner.Parent = byeBtn

------------------------------------------------------------------------
-- Talking
------------------------------------------------------------------------

local currentTalker = nil
local currentModel = nil
local lineIndex = {}
local talkToken = 0

local function showPortrait(portraitName)
	portraitView:ClearAllChildren()
	local portraitCornerCopy = Instance.new("UICorner")
	portraitCornerCopy.CornerRadius = UDim.new(0, 14)
	portraitCornerCopy.Parent = portraitView
	local portraits = ReplicatedStorage:FindFirstChild("NPCPortraits")
	local source = portraits and portraits:FindFirstChild(portraitName)
	if not source then
		return
	end
	local figure = source:Clone()
	for _, item in ipairs(figure:GetDescendants()) do
		if item:IsA("BillboardGui") or item:IsA("ProximityPrompt") then
			item:Destroy()
		end
	end
	figure.Parent = portraitView
	local head = figure:FindFirstChild("Head")
	local focus = head and head.Position or figure:GetPivot().Position
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- Figures face -Z, so the camera stands in front of them on that side
	camera.CFrame = CFrame.new(focus + Vector3.new(0, 0.4, -8.5), focus + Vector3.new(0, 0.1, 0))
	camera.Parent = portraitView
	portraitView.CurrentCamera = camera
end

-- A line about the player's own progress, or nil when there is nothing to say
local function progressLine()
	local remote = Remotes:FindFirstChild("GetCollectionBook")
	if not remote then
		return nil
	end
	local ok, book = pcall(function()
		return remote:InvokeServer()
	end)
	if not ok or type(book) ~= "table" or type(book.discovered) ~= "number" or type(book.total) ~= "number" then
		return nil
	end
	if book.discovered == 0 then
		return "Your Collection Book is still empty. Harvest your first flower and it will earn a page."
	elseif book.discovered >= book.total then
		return "You have discovered every species in CatBloom. I have never seen a finer collection."
	end
	return "You have discovered " .. book.discovered .. " of " .. book.total
		.. " species so far. Every new one earns a page in your Collection Book."
end

-- What the player's cats are adding up to, or nil when they have none
local function catLine()
	local remote = Remotes:FindFirstChild("GetCatBonusSummary")
	if not remote then
		return nil
	end
	local ok, summary = pcall(function()
		return remote:InvokeServer()
	end)
	if not ok or type(summary) ~= "table" or type(summary.bonuses) ~= "table" or (summary.cats or 0) == 0 then
		return nil
	end
	local words = {
		{ "growthSpeed", "faster growth" }, { "sellBonus", "more Petals" }, { "luck", "hybrid luck" },
		{ "harvestBonus", "second bloom chance" }, { "seedBonus", "seed back chance" },
	}
	local parts = {}
	for _, entry in ipairs(words) do
		local value = summary.bonuses[entry[1]] or 0
		if value > 0 then
			table.insert(parts, "+" .. math.floor(value * 100 + 0.5) .. "% " .. entry[2])
		end
	end
	if #parts == 0 then
		return nil
	end
	local who = summary.cats == 1 and "Your cat is" or ("Your " .. summary.cats .. " cats are")
	return who .. " giving you " .. table.concat(parts, ", ") .. "."
end

-- Letters that are worth a blip. Spaces and punctuation stay silent, which is
-- what gives the run its word rhythm instead of a flat rattle.
local function speaks(byte)
	return (byte >= 65 and byte <= 90) or (byte >= 97 and byte <= 122)
end

local function typeOut(text, voiceName)
	talkToken = talkToken + 1
	local token = talkToken
	speech.Text = text
	speech.MaxVisibleGraphemes = 0
	local voice = VOICES[voiceName] or DEFAULT_VOICE
	task.spawn(function()
		local length = utf8.len(text) or #text
		local since = 0
		for shown = 1, length do
			if talkToken ~= token then
				return
			end
			speech.MaxVisibleGraphemes = shown
			-- The letter itself nudges the pitch, so the same line never
			-- plays as the same tune twice and it reads as speech rather
			-- than a metronome.
			local byte = text:byte(shown) or 32
			if speaks(byte) then
				since = since + 1
				if since >= voice.every then
					since = 0
					local wobble = 0.88 + ((byte * 7) % 25) / 100
					if _G.CatBloomSound and _G.CatBloomSound.Blip then
						_G.CatBloomSound.Blip(voice.pitch * wobble)
					end
				end
			end
			task.wait(0.012)
		end
		speech.MaxVisibleGraphemes = -1
	end)
end

local function nextLine(talker, first)
	local lines = LINES[talker.voice]
	if first and talker.voice == "curator" then
		local personal = progressLine()
		if personal then
			return personal
		end
	end
	-- The second thing the Curator says is what the player's cats are doing for them
	if not first and talker.voice == "curator" and not talker.toldCats then
		talker.toldCats = true
		local cats = catLine()
		if cats then
			return cats
		end
	end
	lineIndex[talker.voice] = ((lineIndex[talker.voice] or math.random(0, #lines - 1)) % #lines) + 1
	return lines[lineIndex[talker.voice]]
end

local function closeCard()
	talkToken = talkToken + 1
	card.Visible = false
	currentTalker = nil
	currentModel = nil
end

local function talkTo(model, talker)
	-- The tutorial uses the same spot on screen, so let it finish first
	local tutorial = playerGui:FindFirstChild("TutorialGui")
	local tutorialBox = tutorial and tutorial:FindFirstChild("DialogueBox")
	if tutorial and tutorial.Enabled and tutorialBox and tutorialBox.Visible then
		return
	end
	talker.toldCats = false
	currentTalker = talker
	currentModel = model
	nameLabel.Text = talker.name
	showPortrait(talker.portrait)
	card.Visible = true
	typeOut(nextLine(talker, true), talker.voice)
end

moreBtn.MouseButton1Click:Connect(function()
	if currentTalker then
		typeOut(nextLine(currentTalker, false), currentTalker.voice)
	end
end)
byeBtn.MouseButton1Click:Connect(closeCard)

-- Walking away ends the chat
task.spawn(function()
	while true do
		task.wait(0.5)
		if currentModel then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root or not currentModel.Parent
				or (root.Position - currentModel:GetPivot().Position).Magnitude > 18 then
				closeCard()
			end
		end
	end
end)

------------------------------------------------------------------------
-- Prompts on the townsfolk
------------------------------------------------------------------------

local function addPrompt(model, talker)
	if model:FindFirstChild("TalkPrompt", true) then
		return
	end
	local anchor = model:FindFirstChild("Head") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not anchor then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = talker.name
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		talkTo(model, talker)
	end)
end

local world = Workspace:WaitForChild(WorldConfig.WorldFolderName, 30)
local npcs = world and world:WaitForChild("NPCs", 30)
if npcs then
	for _, model in ipairs(npcs:GetChildren()) do
		local talker = TALKERS[model.Name]
		if talker then
			addPrompt(model, talker)
		end
	end
	npcs.ChildAdded:Connect(function(model)
		local talker = TALKERS[model.Name]
		if talker then
			task.wait(0.5)
			addPrompt(model, talker)
		end
	end)
end
