-- ServerBoostUI.client.lua (StarterPlayerScripts)
-- Shows the server boosts everyone is sharing. A banner slides in when a
-- boost starts ("Sam lit Golden Hour for the server!") and a row of small
-- gold badges sits in the free gap at the top of the screen with a
-- countdown for each boost that is running. The server owns the clock;
-- this only counts down from what it was told.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BoostsRemote = Remotes:WaitForChild("ServerBoosts", 30)
local GetBoostsRemote = Remotes:WaitForChild("GetServerBoosts", 30)
if not BoostsRemote or not GetBoostsRemote then
	return
end

local CREAM = Color3.fromRGB(255, 248, 235)
local TEXT = Color3.fromRGB(92, 72, 60)
local GOLD = Color3.fromRGB(246, 206, 110)
local DEEP_GOLD = Color3.fromRGB(214, 160, 60)

local ICONS = {
	petals = "✿", growth = "☀", cats = "🐾", butterflies = "🦋", hybridLuck = "🌈",
}

local gui = Instance.new("ScreenGui")
gui.Name = "ServerBoostGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = playerGui

-- Badge row: the free gap in the top row, between the currency pills and
-- the right-hand buttons. Badges stack left to right as boosts light.
local row = Instance.new("Frame")
row.Name = "BoostRow"
row.Position = UDim2.fromOffset(365, 8)
row.Size = UDim2.fromOffset(84, 30)
row.BackgroundTransparency = 1
row.Parent = gui
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.Padding = UDim.new(0, 4)
rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rowLayout.Parent = row

-- Banner: slides down under the top row when a boost starts
local banner = Instance.new("Frame")
banner.Name = "BoostBanner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, -60)
banner.Size = UDim2.fromOffset(300, 48)
banner.BackgroundColor3 = CREAM
banner.Visible = false
banner.Parent = gui
local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 14)
bannerCorner.Parent = banner
local bannerStroke = Instance.new("UIStroke")
bannerStroke.Color = GOLD
bannerStroke.Thickness = 2.5
bannerStroke.Parent = banner
local bannerTitle = Instance.new("TextLabel")
bannerTitle.Position = UDim2.fromOffset(12, 5)
bannerTitle.Size = UDim2.new(1, -24, 0, 20)
bannerTitle.BackgroundTransparency = 1
bannerTitle.Font = Enum.Font.FredokaOne
bannerTitle.TextSize = 17
bannerTitle.TextColor3 = DEEP_GOLD
bannerTitle.TextXAlignment = Enum.TextXAlignment.Left
bannerTitle.Text = ""
bannerTitle.Parent = banner
local bannerLine = Instance.new("TextLabel")
bannerLine.Position = UDim2.fromOffset(12, 25)
bannerLine.Size = UDim2.new(1, -24, 0, 18)
bannerLine.BackgroundTransparency = 1
bannerLine.Font = Enum.Font.GothamMedium
bannerLine.TextSize = 13
bannerLine.TextColor3 = TEXT
bannerLine.TextXAlignment = Enum.TextXAlignment.Left
bannerLine.TextTruncate = Enum.TextTruncate.AtEnd
bannerLine.Text = ""
bannerLine.Parent = banner

local bannerToken = 0
local function showBanner(title, line)
	bannerToken += 1
	local myToken = bannerToken
	bannerTitle.Text = title
	bannerLine.Text = line
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, -60)
	TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 46),
	}):Play()
	task.delay(4.5, function()
		if bannerToken ~= myToken then
			return
		end
		local out = TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -60),
		})
		out.Completed:Connect(function()
			if bannerToken == myToken then
				banner.Visible = false
			end
		end)
		out:Play()
	end)
end

-- Running boosts, keyed by boost key, with the local clock offset applied
local running = {}   -- key -> { endsAt (local os.time), name, effect, multiplier, by }
local badges = {}    -- key -> TextLabel
local clockOffset = 0

local function badgeFor(key, info)
	local badge = badges[key]
	if badge then
		return badge
	end
	badge = Instance.new("TextLabel")
	badge.Name = "Boost_" .. key
	badge.Size = UDim2.fromOffset(40, 26)
	badge.BackgroundColor3 = CREAM
	badge.Font = Enum.Font.FredokaOne
	badge.TextSize = 11
	badge.TextColor3 = TEXT
	badge.Text = ""
	badge.LayoutOrder = #badges
	badge.Parent = row
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = badge
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = badge
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = badge
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	badges[key] = badge
	return badge
end

local function dropBadge(key)
	local badge = badges[key]
	if not badge then
		return
	end
	badges[key] = nil
	local scale = badge:FindFirstChildOfClass("UIScale")
	if scale then
		local out = TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
		out.Completed:Connect(function()
			badge:Destroy()
		end)
		out:Play()
	else
		badge:Destroy()
	end
end

local function applySnapshot(payload)
	if type(payload) ~= "table" or type(payload.boosts) ~= "table" then
		return
	end
	if type(payload.serverNow) == "number" then
		clockOffset = payload.serverNow - os.time()
	end
	local seen = {}
	for _, boost in ipairs(payload.boosts) do
		if type(boost.key) == "string" then
			seen[boost.key] = true
			running[boost.key] = {
				endsAt = boost.endsAt - clockOffset,
				name = boost.name, effect = boost.effect, multiplier = boost.multiplier, by = boost.by,
			}
			badgeFor(boost.key, boost)
		end
	end
	for key in pairs(running) do
		if not seen[key] then
			running[key] = nil
			dropBadge(key)
		end
	end
end

local function fmt(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Countdown once a second
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	local now = os.time()
	for key, info in pairs(running) do
		local left = info.endsAt - now
		if left <= 0 then
			running[key] = nil
			dropBadge(key)
		else
			local badge = badges[key]
			if badge then
				badge.Text = (ICONS[info.effect] or "★") .. " " .. fmt(left)
			end
		end
	end
end)

BoostsRemote.OnClientEvent:Connect(function(payload)
	applySnapshot(payload)
	if type(payload) == "table" and type(payload.started) == "string" then
		local info = running[payload.started]
		if info then
			local who = type(payload.by) == "string" and payload.by or "Someone"
			local verb = payload.extended and "extended" or "lit"
			showBanner(
				(ICONS[info.effect] or "★") .. " " .. info.name .. " is on!",
				who .. " " .. verb .. " it for everyone here. x" .. tostring(info.multiplier) .. " " .. tostring(info.effect)
			)
		end
	end
end)

task.spawn(function()
	local ok, payload = pcall(function()
		return GetBoostsRemote:InvokeServer()
	end)
	if ok then
		applySnapshot(payload)
	end
end)
