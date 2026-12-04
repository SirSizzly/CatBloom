-- GuestBookUI.client.lua (StarterPlayerScripts)
-- The guest book card. The owner reads who called; a visitor signs with one
-- button and then reads it too. Opened from the lectern prompt that
-- HomeController makes on each device. Lines are "Name, 2 hours ago".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetBook = Remotes:WaitForChild("GetGuestBook", 30)
local SignBook = Remotes:WaitForChild("SignGuestBook", 30)
if not GetBook or not SignBook then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local PARCHMENT = Color3.fromRGB(250, 240, 220)
local TEXT = Color3.fromRGB(92, 72, 60)
local SOFT_TEXT = Color3.fromRGB(140, 120, 106)
local GREEN = Color3.fromRGB(168, 214, 170)
local GOLD = Color3.fromRGB(240, 204, 110)
local ROSE = Color3.fromRGB(240, 170, 170)

local gui = Instance.new("ScreenGui")
gui.Name = "GuestBookGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.Name = "GuestBookCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 8)
card.Size = UDim2.fromOffset(360, 300)
card.BackgroundColor3 = PARCHMENT
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 16)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.Color = GOLD
stroke.Thickness = 2.5
stroke.Parent = card

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -70, 0, 26)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextSize = 20
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = "Guest book"
title.Parent = card

local sub = Instance.new("TextLabel")
sub.Position = UDim2.fromOffset(16, 36)
sub.Size = UDim2.new(1, -32, 0, 16)
sub.BackgroundTransparency = 1
sub.Font = Enum.Font.Gotham
sub.TextSize = 12
sub.TextColor3 = SOFT_TEXT
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.TextTruncate = Enum.TextTruncate.AtEnd
sub.Text = ""
sub.Parent = card

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 7)
close.Size = UDim2.fromOffset(36, 32)
close.BackgroundColor3 = ROSE
close.Font = Enum.Font.FredokaOne
close.TextSize = 18
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = card
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = close

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(14, 58)
list.Size = UDim2.new(1, -28, 1, -108)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 2)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local signBtn = Instance.new("TextButton")
signBtn.Name = "Sign"
signBtn.AnchorPoint = Vector2.new(0.5, 1)
signBtn.Position = UDim2.new(0.5, 0, 1, -10)
signBtn.Size = UDim2.fromOffset(200, 44)
signBtn.BackgroundColor3 = GREEN
signBtn.Font = Enum.Font.FredokaOne
signBtn.TextSize = 15
signBtn.TextColor3 = TEXT
signBtn.Text = "Sign the book"
signBtn.Parent = card
local sCorner = Instance.new("UICorner")
sCorner.CornerRadius = UDim.new(1, 0)
sCorner.Parent = signBtn

local function ago(seconds)
	if seconds < 90 then
		return "just now"
	elseif seconds < 3600 then
		return math.floor(seconds / 60) .. " min ago"
	elseif seconds < 86400 then
		local h = math.floor(seconds / 3600)
		return h .. (h == 1 and " hour ago" or " hours ago")
	else
		local d = math.floor(seconds / 86400)
		return d .. (d == 1 and " day ago" or " days ago")
	end
end

local state = nil

local function render()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if not state or not state.success then
		sub.Text = state and state.message or ""
		signBtn.Visible = false
		return
	end
	title.Text = state.isOwner and "Your guest book" or (state.ownerName .. "'s guest book")
	sub.Text = state.total == 0 and (state.isOwner and "Nobody has called yet. Invite a friend round." or "Be the first to sign.")
		or (state.total .. (state.total == 1 and " signature" or " signatures"))
	for order, entry in ipairs(state.entries) do
		local row = Instance.new("TextLabel")
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -6, 0, 24)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.Gotham
		row.TextSize = 13
		row.TextColor3 = TEXT
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.RichText = true
		row.Text = "🐾 <b>" .. entry.name .. "</b>  <font color=\"#8C7868\">" .. ago(entry.ago or 0) .. "</font>"
		row.Parent = list
	end
	signBtn.Visible = not state.isOwner
	if state.signedToday then
		signBtn.Text = "Signed today"
		signBtn.BackgroundColor3 = Color3.fromRGB(226, 218, 206)
		signBtn.Active = false
	else
		signBtn.Text = "Sign the book"
		signBtn.BackgroundColor3 = GREEN
		signBtn.Active = true
	end
end

local function open()
	gui.Enabled = true
	card.Position = UDim2.new(0.5, 0, 0.5, 28)
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.5, 8),
	}):Play()
	local ok, result = pcall(function()
		return GetBook:InvokeServer()
	end)
	state = ok and result or nil
	render()
end

signBtn.MouseButton1Click:Connect(function()
	if not signBtn.Active then
		return
	end
	signBtn.Active = false
	signBtn.Text = "..."
	local ok, result = pcall(function()
		return SignBook:InvokeServer()
	end)
	if ok and type(result) == "table" and result.success then
		state = result
		render()
		sub.Text = result.message or sub.Text
	else
		sub.Text = (type(result) == "table" and result.message) or "Could not sign."
		signBtn.Active = true
		signBtn.Text = "Sign the book"
	end
end)

close.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)

_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.GuestBook = open
