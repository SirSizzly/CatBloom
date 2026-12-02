-- SpeciesCardUI.client.lua (StarterPlayerScripts)
-- One card that describes any flower, cat or butterfly. The Collection Book,
-- the cat team panel and the seed picker all open the same card, so a species
-- reads the same way everywhere.
--
-- Any client script shows it with:
--   _G.CatBloomSpeciesCard.Show("cats", "MeadowTabby")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetSpeciesInfo = Remotes:WaitForChild("GetSpeciesInfo", 30)
if not GetSpeciesInfo then
	warn("[SpeciesCardUI] GetSpeciesInfo is missing")
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local ROW = Color3.fromRGB(246, 236, 220)
local ROSE = Color3.fromRGB(240, 170, 170)
local RARITY_COLORS = {
	Common = Color3.fromRGB(168, 198, 168), Uncommon = Color3.fromRGB(150, 196, 230),
	Rare = Color3.fromRGB(190, 170, 235), Epic = Color3.fromRGB(240, 170, 200),
	Legendary = Color3.fromRGB(240, 204, 110), Mythic = Color3.fromRGB(240, 140, 130),
}
local KIND_WORD = { flowers = "Flower", cats = "Cat", butterflies = "Butterfly" }

-- Its own ScreenGui at a high layer, so it sits over whichever panel opened it
local gui = Instance.new("ScreenGui")
gui.Name = "SpeciesCardGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.Parent = playerGui

local function corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = object
end

-- A TextLabel, not a Frame, so the shared theme does not treat it as a menu
local shade = Instance.new("TextLabel")
shade.Name = "Shade"
shade.Text = ""
shade.Size = UDim2.new(1, 0, 1, 100)
shade.Position = UDim2.new(0, 0, 0, -50)
shade.BackgroundColor3 = Color3.fromRGB(60, 48, 44)
shade.BackgroundTransparency = 1
shade.BorderSizePixel = 0
shade.Visible = false
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "SpeciesCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 0)
card.Size = UDim2.new(0.86, 0, 0.68, 0)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Visible = false
card.Parent = gui
corner(card, 18)

-- The species itself, turning slowly, swapped in whenever the card opens
local portrait = Instance.new("Frame")
portrait.Name = "Portrait"
portrait.Position = UDim2.new(0, 12, 0, 8)
portrait.Size = UDim2.new(0, 56, 0, 56)
portrait.BackgroundTransparency = 1
portrait.Parent = card

local nameLabel = Instance.new("TextLabel")
nameLabel.Name = "Name"
nameLabel.BackgroundTransparency = 1
nameLabel.Position = UDim2.new(0, 70, 0, 12)
nameLabel.Size = UDim2.new(1, -124, 0, 28)
nameLabel.Font = Enum.Font.FredokaOne
nameLabel.TextSize = 22
nameLabel.TextColor3 = TEXT
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
nameLabel.Text = ""
nameLabel.Parent = card

local subLabel = nameLabel:Clone()
subLabel.Name = "Sub"
subLabel.Position = UDim2.new(0, 70, 0, 38)
subLabel.Size = UDim2.new(1, -124, 0, 18)
subLabel.Font = Enum.Font.GothamBold
subLabel.TextSize = 13
subLabel.TextColor3 = SOFT_TEXT
subLabel.Parent = card

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 12)
closeButton.Size = UDim2.new(0, 40, 0, 34)
closeButton.BackgroundColor3 = ROSE
closeButton.Text = "X"
closeButton.TextSize = 16
closeButton.TextColor3 = TEXT
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = card
corner(closeButton, 10)

local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.Position = UDim2.new(0, 16, 0, 66)
body.Size = UDim2.new(1, -32, 1, -82)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 6
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = body
local bodyPad = Instance.new("UIPadding")
bodyPad.PaddingRight = UDim.new(0, 10)
bodyPad.Parent = body

local function hide()
	card.Visible = false
	shade.Visible = false
end
closeButton.Activated:Connect(hide)
shade.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		hide()
	end
end)

local order = 0
local function add(object)
	order = order + 1
	object.LayoutOrder = order
	object.Parent = body
	return object
end

local function paragraph(text, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color or TEXT
	label.Font = font or Enum.Font.Gotham
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	return add(label)
end

local function factRow(label, value)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundColor3 = ROW
	row.BorderSizePixel = 0
	corner(row, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = row
	local key = Instance.new("TextLabel")
	key.BackgroundTransparency = 1
	key.Size = UDim2.new(0, 104, 0, 18)
	key.Font = Enum.Font.GothamBold
	key.TextSize = 12
	key.TextColor3 = SOFT_TEXT
	key.TextXAlignment = Enum.TextXAlignment.Left
	key.Text = label
	key.Parent = row
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Position = UDim2.new(0, 108, 0, 0)
	text.Size = UDim2.new(1, -108, 0, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Font = Enum.Font.Gotham
	text.TextSize = 13
	text.TextColor3 = TEXT
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextWrapped = true
	text.Text = value
	text.Parent = row
	return add(row)
end

local function show(category, speciesId)
	local ok, info = pcall(function()
		return GetSpeciesInfo:InvokeServer(category, speciesId)
	end)
	if not ok or type(info) ~= "table" then
		return
	end
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	order = 0
	local rarityColor = RARITY_COLORS[info.rarity] or RARITY_COLORS.Common
	portrait:ClearAllChildren()
	local preview = info.discovered
		and MeshPreview.New(category, speciesId, { color = info.color or rarityColor })
		or MeshPreview.Silhouette(category, speciesId)
	preview.Size = UDim2.new(1, 0, 1, 0)
	preview.Parent = portrait
	nameLabel.Text = info.name or speciesId
	subLabel.Text = (info.rarity or "") .. "  " .. (KIND_WORD[category] or "")

	paragraph(info.description or "", 15, TEXT)
	if info.discovered then
		if (info.owned or 0) > 0 then
			paragraph("In your bag: " .. info.owned, 13, SOFT_TEXT, Enum.Font.GothamBold)
		end
		if info.inMuseum then
			paragraph("On display in your museum", 13, SOFT_TEXT, Enum.Font.GothamBold)
		end
	end
	for _, item in ipairs(info.facts or {}) do
		factRow(item.label, item.value)
	end

	shade.Visible = true
	shade.BackgroundTransparency = 1
	TweenService:Create(shade, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 }):Play()
	card.Visible = true
end

_G.CatBloomSpeciesCard = { Show = show, Hide = hide }
