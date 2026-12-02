-- MuseumInteraction.client.lua (StarterCharacterScripts)
-- Museum world interaction: display cases, curator NPC, invitations, navigation

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local character = script.Parent

local SharedTypes = require(ReplicatedStorage:WaitForChild("SharedTypes"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local LeaveMuseumRemote = Remotes:WaitForChild("LeaveMuseum")

-- This script restarts on every respawn. Remove the screens the previous run made.
for _, guiName in ipairs({ "MuseumDetailGui", "MuseumInviteGui" }) do
	local old = playerGui:FindFirstChild(guiName)
	if old then
		old:Destroy()
	end
end

local COLORS = SharedTypes.UIColors
local RARITY_COLORS = SharedTypes.RarityColors

-- State
local inMuseum = false
local isVisiting = false

-- ===== ITEM DETAIL POPUP =====
-- Shown when tapping a display case in the museum

local detailGui = Instance.new("ScreenGui")
detailGui.Name = "MuseumDetailGui"
detailGui.ResetOnSpawn = false
detailGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
detailGui.Parent = playerGui

local detailPopup = Instance.new("Frame")
detailPopup.Name = "DetailPopup"
detailPopup.Size = UDim2.new(0, 240, 0, 160)
detailPopup.Position = UDim2.new(0.5, 0, 0.4, 0)
detailPopup.AnchorPoint = Vector2.new(0.5, 0.5)
detailPopup.BackgroundColor3 = COLORS.panel
detailPopup.Visible = false
detailPopup.ZIndex = 80
detailPopup.Parent = detailGui

local dpCorner = Instance.new("UICorner")
dpCorner.CornerRadius = UDim.new(0, 12)
dpCorner.Parent = detailPopup

local dpStroke = Instance.new("UIStroke")
dpStroke.Color = Color3.fromRGB(210, 200, 190)
dpStroke.Thickness = 1.5
dpStroke.Parent = detailPopup

-- Item icon
local dpIcon = Instance.new("Frame")
dpIcon.Name = "Icon"
dpIcon.Size = UDim2.new(0, 50, 0, 50)
dpIcon.Position = UDim2.new(0.5, 0, 0, 12)
dpIcon.AnchorPoint = Vector2.new(0.5, 0)
dpIcon.BackgroundColor3 = COLORS.accent
dpIcon.ZIndex = 81
dpIcon.Parent = detailPopup

local dpIconCorner = Instance.new("UICorner")
dpIconCorner.CornerRadius = UDim.new(0, 10)
dpIconCorner.Parent = dpIcon

-- Item name
local dpName = Instance.new("TextLabel")
dpName.Name = "ItemName"
dpName.Size = UDim2.new(1, -20, 0, 22)
dpName.Position = UDim2.new(0, 10, 0, 68)
dpName.BackgroundTransparency = 1
dpName.Text = ""
dpName.TextColor3 = COLORS.textPrimary
dpName.TextSize = 15
dpName.Font = Enum.Font.GothamBold
dpName.ZIndex = 81
dpName.Parent = detailPopup

-- Item rarity
local dpRarity = Instance.new("TextLabel")
dpRarity.Name = "Rarity"
dpRarity.Size = UDim2.new(1, -20, 0, 16)
dpRarity.Position = UDim2.new(0, 10, 0, 92)
dpRarity.BackgroundTransparency = 1
dpRarity.Text = ""
dpRarity.TextSize = 12
dpRarity.Font = Enum.Font.GothamBold
dpRarity.ZIndex = 81
dpRarity.Parent = detailPopup

-- Item description
local dpDesc = Instance.new("TextLabel")
dpDesc.Name = "Description"
dpDesc.Size = UDim2.new(1, -20, 0, 36)
dpDesc.Position = UDim2.new(0, 10, 0, 112)
dpDesc.BackgroundTransparency = 1
dpDesc.Text = ""
dpDesc.TextColor3 = COLORS.textSecondary
dpDesc.TextSize = 10
dpDesc.Font = Enum.Font.Gotham
dpDesc.TextWrapped = true
dpDesc.TextYAlignment = Enum.TextYAlignment.Top
dpDesc.ZIndex = 81
dpDesc.Parent = detailPopup

-- Close detail popup on tap
local dpCloseBtn = Instance.new("TextButton")
dpCloseBtn.Size = UDim2.new(0, 28, 0, 28)
dpCloseBtn.Position = UDim2.new(1, -32, 0, 4)
dpCloseBtn.BackgroundColor3 = COLORS.danger
dpCloseBtn.Text = "X"
dpCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
dpCloseBtn.TextSize = 12
dpCloseBtn.Font = Enum.Font.GothamBold
dpCloseBtn.ZIndex = 82
dpCloseBtn.Parent = detailPopup

local dpCloseCorner = Instance.new("UICorner")
dpCloseCorner.CornerRadius = UDim.new(0, 14)
dpCloseCorner.Parent = dpCloseBtn

dpCloseBtn.MouseButton1Click:Connect(function()
	detailPopup.Visible = false
end)

-- ===== CURATOR GREETING =====
-- Shown when tapping the Curator NPC in the museum

local curatorGreetings = {
	"Welcome to the museum! Every specimen tells a story.",
	"Oh, hello there! Have you found anything new for the collection?",
	"The butterflies seem especially lively today, don't you think?",
	"I do love a good flower. Each one is a small miracle.",
	"The cats in the lounge seem to enjoy the visitors as much as we do.",
	"Did you know some flowers only bloom under moonlight? Remarkable.",
	"Every discovery brings this museum one step closer to completion.",
	"I spend hours just watching the butterflies. They never get old.",
	"Your garden must be wonderful. The specimens you bring are beautiful.",
	"Take your time looking around. There is no rush in a museum.",
}

local function showCuratorGreeting()
	local greeting = curatorGreetings[math.random(#curatorGreetings)]

	-- Reuse the detail popup style for curator dialogue
	dpIcon.BackgroundColor3 = COLORS.accent
	dpName.Text = "Curator"
	dpName.TextColor3 = COLORS.accentDark
	dpRarity.Text = ""
	dpDesc.Text = greeting
	dpDesc.TextColor3 = COLORS.textPrimary
	dpDesc.TextSize = 12
	dpStroke.Color = COLORS.accent
	detailPopup.Visible = true

	task.delay(4, function()
		if detailPopup.Visible and dpName.Text == "Curator" then
			detailPopup.Visible = false
		end
	end)
end

-- ===== DISPLAY CASE INTERACTION =====
-- When player taps a display case in the museum world

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer ~= player then
		return
	end

	local promptName = prompt.Name

	if promptName == "DisplayCasePrompt" then
		local parentPart = prompt.Parent
		local itemName = parentPart:GetAttribute("ItemName") or "Empty Display"
		local itemRarity = parentPart:GetAttribute("ItemRarity") or ""
		local itemDescription = parentPart:GetAttribute("ItemDescription") or ""
		local itemColor = parentPart:GetAttribute("ItemColor")

		if itemName == "Empty Display" then
			dpIcon.BackgroundColor3 = Color3.fromRGB(220, 215, 210)
			dpName.Text = "Empty Display"
			dpName.TextColor3 = COLORS.textSecondary
			dpRarity.Text = ""
			dpDesc.Text = "This display is waiting for a specimen."
			dpStroke.Color = Color3.fromRGB(210, 200, 190)
		else
			local rarityColor = RARITY_COLORS[itemRarity] or RARITY_COLORS.Common
			dpIcon.BackgroundColor3 = itemColor or rarityColor
			dpName.Text = itemName
			dpName.TextColor3 = COLORS.textPrimary
			dpRarity.Text = itemRarity
			dpRarity.TextColor3 = rarityColor
			dpDesc.Text = itemDescription
			dpDesc.TextColor3 = COLORS.textSecondary
			dpStroke.Color = rarityColor
		end

		detailPopup.Visible = true

	elseif promptName == "CuratorNPCPrompt" then
		showCuratorGreeting()

	elseif promptName == "LeaveMuseumPrompt" then
		LeaveMuseumRemote:FireServer()
		inMuseum = false
		isVisiting = false
	end
end)

-- ===== INVITE BUTTON =====
-- Small button visible while in own museum to invite friends

local inviteGui = Instance.new("ScreenGui")
inviteGui.Name = "MuseumInviteGui"
inviteGui.ResetOnSpawn = false
inviteGui.Enabled = false
inviteGui.Parent = playerGui

local inviteBtn = Instance.new("TextButton")
inviteBtn.Name = "InviteBtn"
inviteBtn.Size = UDim2.new(0, 120, 0, 36)
inviteBtn.Position = UDim2.new(1, -130, 0, 60)
inviteBtn.BackgroundColor3 = COLORS.accent
inviteBtn.Text = "Invite Friends"
inviteBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
inviteBtn.TextSize = 12
inviteBtn.Font = Enum.Font.GothamBold
inviteBtn.Parent = inviteGui

local invCorner = Instance.new("UICorner")
invCorner.CornerRadius = UDim.new(0, 8)
invCorner.Parent = inviteBtn

local leaveBtn = Instance.new("TextButton")
leaveBtn.Name = "LeaveBtn"
leaveBtn.Size = UDim2.new(0, 100, 0, 36)
leaveBtn.Position = UDim2.new(1, -130, 0, 102)
leaveBtn.BackgroundColor3 = COLORS.danger
leaveBtn.Text = "Leave Museum"
leaveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
leaveBtn.TextSize = 12
leaveBtn.Font = Enum.Font.GothamBold
leaveBtn.Parent = inviteGui

local leaveCorner = Instance.new("UICorner")
leaveCorner.CornerRadius = UDim.new(0, 8)
leaveCorner.Parent = leaveBtn

leaveBtn.MouseButton1Click:Connect(function()
	LeaveMuseumRemote:FireServer()
	inMuseum = false
	isVisiting = false
	inviteGui.Enabled = false
end)

inviteBtn.MouseButton1Click:Connect(function()
	-- Simple invite: list nearby players
	inviteBtn.Text = "Invited!"
	inviteBtn.BackgroundColor3 = COLORS.completed
	task.delay(2, function()
		inviteBtn.Text = "Invite Friends"
		inviteBtn.BackgroundColor3 = COLORS.accent
	end)

end)
-- Inviting is not built yet. Visitors ask through the Museums panel instead.
inviteBtn.Visible = false

-- PortalSystem sets the player's ViewingMuseumOf attribute to the museum
-- owner's UserId while they are inside, and to 0 when they are outside.
local function onMuseumPresenceChanged()
	local viewing = player:GetAttribute("ViewingMuseumOf") or 0
	if viewing ~= 0 then
		inMuseum = true
		isVisiting = viewing ~= player.UserId
		inviteGui.Enabled = true
	else
		inMuseum = false
		isVisiting = false
		inviteGui.Enabled = false
		detailPopup.Visible = false
	end
end

player:GetAttributeChangedSignal("ViewingMuseumOf"):Connect(onMuseumPresenceChanged)
onMuseumPresenceChanged()
