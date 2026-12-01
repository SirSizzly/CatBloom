-- MuseumVisitUI.client.lua (StarterPlayerScripts)
-- Small panel for visiting other museums, plus the popup an owner sees when
-- someone asks to visit.
--   * "Museums" button opens a list of players in this server (Ask to visit)
--     and friends playing CatBloom on other servers (Join).
--   * The owner gets an Accept or Decline popup that closes itself when the
--     request expires.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local RequestRemote = Remotes:WaitForChild("RequestMuseumVisit")
local PromptRemote = Remotes:WaitForChild("MuseumVisitPrompt")
local ResponseRemote = Remotes:WaitForChild("MuseumVisitResponse")
local ResultRemote = Remotes:WaitForChild("MuseumVisitResult")
local JoinFriendRemote = Remotes:WaitForChild("JoinFriendServer")

local COLORS = {
	cream = Color3.fromRGB(250, 244, 230),
	green = Color3.fromRGB(150, 205, 150),
	lavender = Color3.fromRGB(200, 180, 235),
	rose = Color3.fromRGB(240, 170, 180),
	text = Color3.fromRGB(80, 60, 46),
	row = Color3.fromRGB(240, 232, 214),
}

local RESULT_TEXT = {
	sent = "Asked %s. Waiting for an answer...",
	accepted = "Welcome to %s's museum!",
	declined = "%s is not taking visitors right now.",
	noAnswer = "%s did not answer.",
	offline = "That player has left this server.",
	wait = "You asked %s a moment ago. Give them a little time.",
	failed = "Could not open the museum. Try again.",
	joinFailed = "Could not join that server. It may be full.",
}

------------------------------------------------------------------------
-- UI construction
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "MuseumVisitGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui

local function round(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local function makeButton(parent, text, color)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = COLORS.text
	button.BackgroundColor3 = color
	button.AutoButtonColor = true
	button.Parent = parent
	round(button, 10)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.Parent = button
	return button
end

local function makeLabel(parent, text)
	local label = Instance.new("TextLabel")
	label.Text = text
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = COLORS.text
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

-- Open button, left edge of the screen. Sized for thumbs on mobile.
local openButton = makeButton(gui, "Museums", COLORS.lavender)
openButton.Name = "OpenButton"
openButton.AnchorPoint = Vector2.new(0, 0.5)
openButton.Position = UDim2.new(0, 10, 0.42, 0)
openButton.Size = UDim2.fromOffset(110, 44)

-- Panel
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.9, 0, 0.7, 0)
panel.BackgroundColor3 = COLORS.cream
panel.Visible = false
panel.Parent = gui
round(panel, 16)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(420, 460)
panelLimit.Parent = panel

local title = makeLabel(panel, "Visit a Museum")
title.Position = UDim2.new(0, 16, 0, 10)
title.Size = UDim2.new(1, -80, 0, 34)

local closeButton = makeButton(panel, "X", COLORS.rose)
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 10)
closeButton.Size = UDim2.fromOffset(40, 34)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.new(0, 12, 0, 54)
list.Size = UDim2.new(1, -24, 1, -66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

-- Toast
local toast = makeLabel(gui, "")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0.12, 0)
toast.Size = UDim2.new(0.8, 0, 0, 40)
toast.BackgroundTransparency = 0
toast.BackgroundColor3 = COLORS.cream
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.Visible = false
round(toast, 12)
local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(460, 40)
toastLimit.Parent = toast

local toastVersion = 0
local function showToast(text)
	toastVersion = toastVersion + 1
	local version = toastVersion
	toast.Text = text
	toast.Visible = true
	task.delay(4, function()
		if toastVersion == version then
			toast.Visible = false
		end
	end)
end

-- Owner prompt
local prompt = Instance.new("Frame")
prompt.Name = "VisitPrompt"
prompt.AnchorPoint = Vector2.new(0.5, 0)
prompt.Position = UDim2.new(0.5, 0, 0.2, 0)
prompt.Size = UDim2.new(0.85, 0, 0, 120)
prompt.BackgroundColor3 = COLORS.cream
prompt.Visible = false
prompt.Parent = gui
round(prompt, 16)
local promptLimit = Instance.new("UISizeConstraint")
promptLimit.MaxSize = Vector2.new(380, 120)
promptLimit.Parent = prompt

local promptText = makeLabel(prompt, "")
promptText.Position = UDim2.new(0, 14, 0, 10)
promptText.Size = UDim2.new(1, -28, 0, 50)
promptText.TextXAlignment = Enum.TextXAlignment.Center
promptText.TextWrapped = true

local acceptButton = makeButton(prompt, "Accept", COLORS.green)
acceptButton.Position = UDim2.new(0.06, 0, 1, -52)
acceptButton.Size = UDim2.new(0.41, 0, 0, 42)

local declineButton = makeButton(prompt, "Decline", COLORS.rose)
declineButton.Position = UDim2.new(0.53, 0, 1, -52)
declineButton.Size = UDim2.new(0.41, 0, 0, 42)

------------------------------------------------------------------------
-- List contents
------------------------------------------------------------------------

local function addHeader(text, order)
	local header = makeLabel(list, text)
	header.Size = UDim2.new(1, -8, 0, 24)
	header.LayoutOrder = order
	header.TextTransparency = 0.25
end

local function addRow(name, buttonText, order, onClick)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 48)
	row.BackgroundColor3 = COLORS.row
	row.LayoutOrder = order
	row.Parent = list
	round(row, 10)

	local nameLabel = makeLabel(row, name)
	nameLabel.Position = UDim2.new(0, 12, 0, 10)
	nameLabel.Size = UDim2.new(1, -150, 1, -20)

	local button = makeButton(row, buttonText, COLORS.green)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.Size = UDim2.fromOffset(120, 36)
	button.MouseButton1Click:Connect(function()
		onClick(button)
	end)
end

local refreshVersion = 0

local function refreshList()
	refreshVersion = refreshVersion + 1
	local version = refreshVersion

	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	addHeader("In this server", 1)
	local order = 2
	local others = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			others = others + 1
			addRow(other.DisplayName, "Ask to visit", order, function(button)
				button.Text = "Asked"
				button.Active = false
				RequestRemote:FireServer(other.UserId)
			end)
			order = order + 1
		end
	end
	if others == 0 then
		addHeader("  Nobody else is here yet.", order)
		order = order + 1
	end

	-- Friends playing CatBloom on a different server. This call yields.
	task.spawn(function()
		local success, friends = pcall(function()
			return player:GetFriendsOnline(200)
		end)
		if not success or refreshVersion ~= version or not panel.Visible then
			return
		end
		local rows = {}
		for _, friend in ipairs(friends) do
			local jobId = friend.GameId
			if friend.PlaceId == game.PlaceId and type(jobId) == "string" and jobId ~= "" and jobId ~= game.JobId then
				table.insert(rows, friend)
			end
		end
		if #rows == 0 then
			return
		end
		addHeader("Friends on other servers", 1000)
		for index, friend in ipairs(rows) do
			addRow(friend.DisplayName or friend.UserName, "Join", 1000 + index, function(button)
				button.Text = "Joining..."
				button.Active = false
				JoinFriendRemote:FireServer(friend.GameId)
			end)
		end
	end)
end

------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------

-- Opened from the menu dock in GardenUI, so this script's own button stays hidden
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.VisitMuseums = function()
	dockEvent:Fire()
end
openButton.Visible = false
dockEvent.Event:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		refreshList()
	end
end)

closeButton.MouseButton1Click:Connect(function()
	panel.Visible = false
end)

ResultRemote.OnClientEvent:Connect(function(result)
	local template = RESULT_TEXT[result.status]
	if not template then
		return
	end
	showToast(string.find(template, "%%s") and string.format(template, result.ownerName or "") or template)
	if result.status == "accepted" then
		panel.Visible = false
	end
end)

local activeRequestId = nil

local function answer(accepted)
	if activeRequestId then
		ResponseRemote:FireServer(activeRequestId, accepted)
		activeRequestId = nil
	end
	prompt.Visible = false
end

acceptButton.MouseButton1Click:Connect(function()
	answer(true)
end)
declineButton.MouseButton1Click:Connect(function()
	answer(false)
end)

PromptRemote.OnClientEvent:Connect(function(request)
	-- One prompt at a time. A second request while one is showing is declined.
	if activeRequestId then
		ResponseRemote:FireServer(request.requestId, false)
		return
	end
	activeRequestId = request.requestId
	promptText.Text = request.visitorName .. " would like to visit your museum."
	prompt.Visible = true
	task.delay(request.lifetime or 30, function()
		if activeRequestId == request.requestId then
			activeRequestId = nil
			prompt.Visible = false
		end
	end)
end)
