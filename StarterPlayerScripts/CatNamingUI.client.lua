-- CatNamingUI.client.lua (StarterPlayerScripts)
--
-- Naming a cat happens in its bed and nowhere else.
--
-- It used to live as a small button on every row of the My cats panel, which
-- had two problems. The button drew the pencil character, which Gotham does
-- not carry, so it rendered as a blank circle and nobody ever found it. And
-- naming a pet off a list is an admin screen, not a moment. So the button is
-- gone and this card opens instead when you walk up to a cat curled up asleep
-- in a cat bed you placed, which is somewhere you go on purpose.
--
-- The server side is unchanged: the NameCat RemoteFunction still filters every
-- name through Roblox and still fails closed, so nothing here is trusted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NameCatRemote = Remotes:WaitForChild("NameCat", 30)

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local GREEN = Color3.fromRGB(168, 206, 160)
local BLUSH = Color3.fromRGB(240, 170, 170)

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
	return c
end

------------------------------------------------------------------------
-- The card
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "CatNamingGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 18
gui.Enabled = false
gui.Parent = playerGui

local shade = Instance.new("TextButton")
shade.Name = "Shade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
shade.BackgroundTransparency = 0.55
shade.Text = ""
shade.AutoButtonColor = false
shade.Parent = gui

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(420, 250)
card.BackgroundColor3 = CREAM
card.BorderSizePixel = 0
card.Parent = gui
corner(card, 18)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromOffset(24, 20)
title.Size = UDim2.new(1, -48, 0, 30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 22
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Name this cat"
title.Parent = card

local species = Instance.new("TextLabel")
species.Name = "Species"
species.Position = UDim2.fromOffset(24, 50)
species.Size = UDim2.new(1, -48, 0, 22)
species.BackgroundTransparency = 1
species.Font = Enum.Font.Gotham
species.TextSize = 15
species.TextColor3 = SOFT_TEXT
species.TextXAlignment = Enum.TextXAlignment.Left
species.Text = ""
species.Parent = card

local box = Instance.new("TextBox")
box.Name = "NameBox"
box.Position = UDim2.fromOffset(24, 86)
box.Size = UDim2.new(1, -48, 0, 48)
box.BackgroundColor3 = Color3.fromRGB(246, 238, 226)
box.BorderSizePixel = 0
box.Font = Enum.Font.GothamBold
box.TextSize = 18
box.TextColor3 = TEXT
box.TextXAlignment = Enum.TextXAlignment.Left
box.PlaceholderText = "Whiskers"
box.Text = ""
box.ClearTextOnFocus = false
box.Parent = card
corner(box, 12)
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 12)
pad.PaddingRight = UDim.new(0, 12)
pad.Parent = box

local detail = Instance.new("TextLabel")
detail.Name = "Detail"
detail.Position = UDim2.fromOffset(24, 138)
detail.Size = UDim2.new(1, -48, 0, 34)
detail.BackgroundTransparency = 1
detail.Font = Enum.Font.Gotham
detail.TextSize = 13
detail.TextColor3 = SOFT_TEXT
detail.TextXAlignment = Enum.TextXAlignment.Left
detail.TextWrapped = true
detail.Text = "Letters only. Roblox checks every name."
detail.Parent = card

-- Both buttons are 44 tall, which is the size a thumb actually hits
local save = Instance.new("TextButton")
save.Name = "Save"
save.AnchorPoint = Vector2.new(1, 1)
save.Position = UDim2.new(1, -24, 1, -22)
save.Size = UDim2.fromOffset(140, 44)
save.BackgroundColor3 = GREEN
save.BorderSizePixel = 0
save.Font = Enum.Font.GothamBold
save.TextSize = 16
save.TextColor3 = TEXT
save.Text = "Save"
save.Parent = card
corner(save, 12)

local cancel = Instance.new("TextButton")
cancel.Name = "Cancel"
cancel.AnchorPoint = Vector2.new(1, 1)
cancel.Position = UDim2.new(1, -176, 1, -22)
cancel.Size = UDim2.fromOffset(120, 44)
cancel.BackgroundColor3 = Color3.fromRGB(238, 230, 218)
cancel.BorderSizePixel = 0
cancel.Font = Enum.Font.GothamBold
cancel.TextSize = 16
cancel.TextColor3 = SOFT_TEXT
cancel.Text = "Cancel"
cancel.Parent = card
corner(cancel, 12)

------------------------------------------------------------------------
-- Opening and closing
------------------------------------------------------------------------

local currentSpecies = nil
local busy = false

local function close()
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	currentSpecies = nil
	busy = false
	box.Text = ""
	detail.Text = "Letters only. Roblox checks every name."
	detail.TextColor3 = SOFT_TEXT
end

local function open(speciesId)
	if gui.Enabled then
		return
	end
	currentSpecies = speciesId
	species.Text = tostring(speciesId)
	box.Text = ""
	detail.Text = "Letters only. Roblox checks every name."
	detail.TextColor3 = SOFT_TEXT
	gui.Enabled = true
	card.Size = UDim2.fromOffset(420, 236)
	TweenService:Create(card, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(420, 250) }):Play()
	task.wait(0.05)
	box:CaptureFocus()
end

local function submit()
	if busy or not currentSpecies then
		return
	end
	local wanted = box.Text
	if wanted == nil or wanted:gsub("%s", "") == "" then
		detail.Text = "Type a name first."
		detail.TextColor3 = BLUSH
		return
	end
	busy = true
	detail.Text = "Checking that name..."
	detail.TextColor3 = SOFT_TEXT
	task.spawn(function()
		local ok, result = pcall(function()
			return NameCatRemote:InvokeServer(currentSpecies, wanted)
		end)
		if ok and type(result) == "table" and result.ok then
			if _G.CatBloomSound then
				_G.CatBloomSound.Play("plant")
			end
			close()
			return
		end
		-- Anything else keeps the card open with the reason on it, since the
		-- server refuses a name far more often than it accepts a bad one and
		-- closing on a refusal would look like it worked.
		busy = false
		if ok and type(result) == "table" and result.reason then
			detail.Text = result.reason
		else
			detail.Text = "That name could not be checked. Try another."
		end
		detail.TextColor3 = BLUSH
	end)
end

save.MouseButton1Click:Connect(submit)
cancel.MouseButton1Click:Connect(close)
shade.MouseButton1Click:Connect(close)
box.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submit()
	end
end)

-- GardenInteraction calls this when the bed prompt is pulled
_G.OpenCatNaming = function(speciesId)
	if speciesId then
		task.spawn(open, speciesId)
	end
end

print("[CatNamingUI] Ready")
