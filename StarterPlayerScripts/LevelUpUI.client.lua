-- LevelUpUI.client.lua (StarterPlayerScripts)
-- The level up moment. The screen dims, the new level lands, and one thing
-- the player has not found yet turns slowly beside it, with a hint about
-- where to look. Tapping it opens that species' card.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GardenLevelUp = Remotes:WaitForChild("GardenLevelUp", 30)
if not GardenLevelUp then
	warn("[LevelUpUI] GardenLevelUp is missing")
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local GOLD = Color3.fromRGB(240, 204, 110)
local ROW = Color3.fromRGB(246, 236, 220)

local gui = Instance.new("ScreenGui")
gui.Name = "LevelUpGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 45
gui.Enabled = false
gui.Parent = playerGui

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

-- A label rather than a frame, so the shared theme leaves it alone
local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Text = ""
shade.Size = UDim2.new(1, 0, 1, 100)
shade.Position = UDim2.new(0, 0, 0, -50)
shade.BackgroundColor3 = Color3.fromRGB(50, 40, 38)
shade.BackgroundTransparency = 0.5
shade.BorderSizePixel = 0
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "LevelCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.new(0.8, 0, 0.6, 0)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
corner(card, 20)

local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.BackgroundTransparency = 1
banner.Position = UDim2.new(0, 0, 0, 14)
banner.Size = UDim2.new(1, 0, 0, 26)
banner.Font = Enum.Font.GothamBold
banner.TextSize = 15
banner.TextColor3 = SOFT_TEXT
banner.Text = "Your garden grew"
banner.Parent = card

local levelLabel = Instance.new("TextLabel")
levelLabel.Name = "Level"
levelLabel.BackgroundTransparency = 1
levelLabel.Position = UDim2.new(0, 0, 0, 36)
levelLabel.Size = UDim2.new(1, 0, 0, 52)
levelLabel.Font = Enum.Font.FredokaOne
levelLabel.TextSize = 42
levelLabel.TextColor3 = GOLD
levelLabel.Text = "Level 2"
levelLabel.Parent = card

local rewardLabel = Instance.new("TextLabel")
rewardLabel.Name = "Reward"
rewardLabel.BackgroundTransparency = 1
rewardLabel.Position = UDim2.new(0, 20, 0, 84)
rewardLabel.Size = UDim2.new(1, -40, 0, 22)
rewardLabel.Font = Enum.Font.GothamBold
rewardLabel.TextSize = 15
rewardLabel.TextColor3 = Color3.fromRGB(196, 140, 60)
rewardLabel.TextWrapped = true
rewardLabel.Text = ""
rewardLabel.Parent = card

local unlockLabel = Instance.new("TextLabel")
unlockLabel.Name = "Unlock"
unlockLabel.BackgroundTransparency = 1
unlockLabel.Position = UDim2.new(0, 20, 0, 106)
unlockLabel.Size = UDim2.new(1, -40, 0, 34)
unlockLabel.Font = Enum.Font.Gotham
unlockLabel.TextSize = 14
unlockLabel.TextColor3 = TEXT
unlockLabel.TextWrapped = true
unlockLabel.Text = ""
unlockLabel.Parent = card

-- The teaser: something still out there
local teaserBox = Instance.new("TextButton")
teaserBox.Name = "Teaser"
teaserBox.AnchorPoint = Vector2.new(0.5, 1)
teaserBox.Position = UDim2.new(0.5, 0, 1, -58)
teaserBox.Size = UDim2.new(1, -40, 0, 104)
teaserBox.BackgroundColor3 = ROW
teaserBox.AutoButtonColor = true
teaserBox.Text = ""
teaserBox.Parent = card
corner(teaserBox, 12)

local portrait = Instance.new("Frame")
portrait.Name = "Portrait"
portrait.Position = UDim2.new(0, 8, 0.5, -44)
portrait.Size = UDim2.new(0, 88, 0, 88)
portrait.BackgroundTransparency = 1
portrait.Parent = teaserBox

local teaserTitle = Instance.new("TextLabel")
teaserTitle.BackgroundTransparency = 1
teaserTitle.Position = UDim2.new(0, 104, 0, 12)
teaserTitle.Size = UDim2.new(1, -116, 0, 20)
teaserTitle.Font = Enum.Font.GothamBold
teaserTitle.TextSize = 13
teaserTitle.TextColor3 = SOFT_TEXT
teaserTitle.TextXAlignment = Enum.TextXAlignment.Left
teaserTitle.Text = "Still out there"
teaserTitle.Parent = teaserBox

local teaserName = teaserTitle:Clone()
teaserName.Position = UDim2.new(0, 104, 0, 32)
teaserName.Size = UDim2.new(1, -116, 0, 24)
teaserName.Font = Enum.Font.FredokaOne
teaserName.TextSize = 19
teaserName.TextColor3 = TEXT
teaserName.Parent = teaserBox

local teaserHint = teaserTitle:Clone()
teaserHint.Position = UDim2.new(0, 104, 0, 56)
teaserHint.Size = UDim2.new(1, -116, 0, 38)
teaserHint.Font = Enum.Font.Gotham
teaserHint.TextSize = 12
teaserHint.TextWrapped = true
teaserHint.TextYAlignment = Enum.TextYAlignment.Top
teaserHint.Parent = teaserBox

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(0.5, 1)
closeButton.Position = UDim2.new(0.5, 0, 1, -12)
closeButton.Size = UDim2.new(0, 170, 0, 38)
closeButton.BackgroundColor3 = GOLD
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.TextColor3 = TEXT
closeButton.Text = "Back to the garden"
closeButton.Parent = card
corner(closeButton, 12)

local function hide()
	gui.Enabled = false
end
closeButton.Activated:Connect(hide)

local queue = {}
local showing = false
local current = nil

teaserBox.Activated:Connect(function()
	if current and _G.CatBloomSpeciesCard then
		_G.CatBloomSpeciesCard.Show(current.category, current.id)
	end
end)

local function present(info)
	current = info.teaser
	levelLabel.Text = "Level " .. tostring(info.level)
	-- What the level paid, read out in the order it is worth noticing
	local paid = {}
	local reward = info.reward
	if type(reward) == "table" then
		if (reward.petals or 0) > 0 then
			table.insert(paid, reward.petals .. " Petals")
		end
		if reward.seed then
			table.insert(paid, "a " .. (reward.seed.name or "flower") .. " seed")
		end
		if (reward.dewdrops or 0) > 0 then
			table.insert(paid, reward.dewdrops .. " Dewdrops")
		end
	end
	rewardLabel.Text = #paid > 0 and ("You earned " .. table.concat(paid, ", ")) or ""

	local line = info.unlock or ""
	if info.totalSpecies and info.totalSpecies > 0 then
		local found = info.discovered or 0
		line = line ~= "" and (line .. "\n") or ""
		line = line .. found .. " of " .. info.totalSpecies .. " species found"
	end
	unlockLabel.Text = line

	portrait:ClearAllChildren()
	if current then
		teaserBox.Visible = true
		teaserName.Text = current.name or "Something new"
		teaserHint.Text = current.hint or ""
		teaserTitle.Text = "Still out there: a " .. (current.word or "species") .. " you have not met"
		local preview = MeshPreview.Silhouette(current.category, current.id)
		preview.Size = UDim2.new(1, 0, 1, 0)
		preview.Parent = portrait
	else
		-- Nothing left to find, which deserves saying out loud
		teaserBox.Visible = true
		teaserName.Text = "Every species found"
		teaserHint.Text = "There is nothing left out there to meet. The whole collection is yours."
		teaserTitle.Text = "Complete"
	end

	gui.Enabled = true
	card.Size = UDim2.new(0.7, 0, 0.52, 0)
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0.8, 0, 0.6, 0) }):Play()
	if _G.CatBloomSound then
		pcall(_G.CatBloomSound.Play, "reward")
	end
end

-- Levels can arrive back to back after a big harvest, so they are shown in turn
local function drain()
	if showing then
		return
	end
	showing = true
	while #queue > 0 do
		local info = table.remove(queue, 1)
		present(info)
		local waited = 0
		while gui.Enabled and waited < 12 do
			task.wait(0.25)
			waited = waited + 0.25
		end
		gui.Enabled = false
		task.wait(0.3)
	end
	showing = false
end

GardenLevelUp.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	table.insert(queue, info)
	task.spawn(drain)
end)
