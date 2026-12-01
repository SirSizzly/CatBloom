-- MuseumDisplayController.client.lua (StarterPlayerScripts)
-- Fills the museum pedestals with what the museum's owner has donated.
--
-- Every player walks the same museum room, but each sees the collection of
-- the museum they entered. So the displays are built here on the client, from
-- the state the server sends, and a soft fade covers the trip in and out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetMuseumState = Remotes:WaitForChild("GetMuseumState")
local MuseumUpdated = Remotes:WaitForChild("MuseumUpdated")

local RARITY_COLORS = {
	Common = Color3.fromRGB(190, 190, 190),
	Uncommon = Color3.fromRGB(120, 200, 120),
	Rare = Color3.fromRGB(110, 160, 240),
	Epic = Color3.fromRGB(180, 120, 230),
	Legendary = Color3.fromRGB(250, 190, 80),
	Mythic = Color3.fromRGB(240, 110, 150),
}
local MESH_PREFIX = { flower = "Flower_", seasonal = "Flower_", cat = "Cat_", butterfly = "Butterfly_" }
local CREAM = Color3.fromRGB(255, 248, 236)
local TEXT = Color3.fromRGB(80, 60, 46)

------------------------------------------------------------------------
-- Fade between the street and the museum
------------------------------------------------------------------------

local fadeGui = Instance.new("ScreenGui")
fadeGui.Name = "MuseumFade"
fadeGui.IgnoreGuiInset = true
fadeGui.ResetOnSpawn = false
fadeGui.DisplayOrder = 200
fadeGui.Parent = playerGui

local fadeFrame = Instance.new("Frame")
fadeFrame.Size = UDim2.fromScale(1, 1)
fadeFrame.BackgroundColor3 = CREAM
fadeFrame.BackgroundTransparency = 1
fadeFrame.BorderSizePixel = 0
fadeFrame.Parent = fadeGui

local fadeTitle = Instance.new("TextLabel")
fadeTitle.Size = UDim2.new(1, 0, 0, 50)
fadeTitle.Position = UDim2.fromScale(0, 0.45)
fadeTitle.BackgroundTransparency = 1
fadeTitle.TextColor3 = TEXT
fadeTitle.TextTransparency = 1
fadeTitle.TextSize = 30
fadeTitle.Font = Enum.Font.FredokaOne
fadeTitle.Text = ""
fadeTitle.Parent = fadeFrame

local function playFade(title)
	fadeTitle.Text = title
	fadeFrame.BackgroundTransparency = 0
	fadeTitle.TextTransparency = 0
	task.delay(0.7, function()
		local info = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(fadeFrame, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(fadeTitle, info, { TextTransparency = 1 }):Play()
	end)
end

------------------------------------------------------------------------
-- Displays
------------------------------------------------------------------------

local displayFolder = Instance.new("Folder")
displayFolder.Name = "MuseumDisplays_Local"
displayFolder.Parent = Workspace

local function simplePart(parent, size, cframe, color, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function placard(parent, anchor, topText, bottomText, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 40)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 34
	gui.Adornee = anchor
	gui.Parent = parent
	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0.6, 0)
	name.BackgroundTransparency = 1
	name.Text = topText
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.4
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.Parent = gui
	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, 0, 0.4, 0)
	sub.Position = UDim2.fromScale(0, 0.6)
	sub.BackgroundTransparency = 1
	sub.Text = bottomText
	sub.TextColor3 = color
	sub.TextStrokeTransparency = 0.5
	sub.TextScaled = true
	sub.Font = Enum.Font.GothamBold
	sub.Parent = gui
end

-- Stand-ins used until the generated mesh for a species exists
local function placeholder(parent, itemType, top, color)
	local ball = Enum.PartType.Ball
	if itemType == "cat" then
		simplePart(parent, Vector3.new(1.6, 1.6, 1.6), top * CFrame.new(0, 0.8, 0), color, ball)
		simplePart(parent, Vector3.new(1.2, 1.2, 1.2), top * CFrame.new(0, 1.9, -0.2), color, ball)
		for _, side in ipairs({ -1, 1 }) do
			simplePart(parent, Vector3.new(0.3, 0.5, 0.3), top * CFrame.new(side * 0.35, 2.6, -0.2), color)
		end
	elseif itemType == "butterfly" then
		simplePart(parent, Vector3.new(0.12, 1.4, 0.12), top * CFrame.new(0, 0.7, 0), Color3.fromRGB(120, 100, 90))
		for _, side in ipairs({ -1, 1 }) do
			simplePart(parent, Vector3.new(1.1, 0.08, 1.3), top * CFrame.new(side * 0.55, 1.5, 0) * CFrame.Angles(0, 0, math.rad(side * 28)), color)
		end
	else
		simplePart(parent, Vector3.new(0.2, 1.5, 0.2), top * CFrame.new(0, 0.75, 0), Color3.fromRGB(96, 160, 92))
		for i = 1, 5 do
			local angle = CFrame.Angles(0, math.rad(i * 72), 0)
			simplePart(parent, Vector3.new(0.7, 0.7, 0.7), top * CFrame.new(0, 1.6, 0) * angle * CFrame.new(0, 0, 0.5), color, ball)
		end
		simplePart(parent, Vector3.new(0.6, 0.6, 0.6), top * CFrame.new(0, 1.65, 0), Color3.fromRGB(250, 226, 150), ball)
	end
end

local function showItem(pedestal, slot)
	local item = slot.donatedItem
	local holder = Instance.new("Model")
	holder.Name = "Display_" .. tostring(slot.slotId)
	holder.Parent = displayFolder
	local top = CFrame.new(pedestal.Position + Vector3.new(0, pedestal.Size.Y / 2, 0))
	local rarityColor = RARITY_COLORS[item.rarity] or RARITY_COLORS.Common
	local color = typeof(item.color) == "Color3" and item.color or rarityColor

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild((MESH_PREFIX[slot.acceptsType] or "") .. tostring(item.id))
	if template then
		local clone = template:Clone()
		for _, piece in ipairs(clone:IsA("BasePart") and { clone, table.unpack(clone:GetDescendants()) } or clone:GetDescendants()) do
			if piece:IsA("BasePart") then
				piece.Anchored = true
				piece.CanCollide = false
			end
		end
		clone.Parent = holder
		local size = clone:IsA("Model") and clone:GetExtentsSize() or clone.Size
		clone:PivotTo(top * CFrame.new(0, size.Y / 2, 0))
	else
		placeholder(holder, slot.acceptsType, top, color)
	end

	-- A soft glow in the rarity color so the room lights up as it fills
	local glow = Instance.new("PointLight")
	glow.Color = rarityColor
	glow.Range = 8
	glow.Brightness = 0.5
	local anchor = simplePart(holder, Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 1, 0), color)
	anchor.Transparency = 1
	glow.Parent = anchor
	placard(holder, anchor, item.name or tostring(item.id), item.rarity or "", rarityColor)
end

local function showEmpty(pedestal, slot)
	local holder = Instance.new("Model")
	holder.Name = "Empty_" .. tostring(slot.slotId)
	holder.Parent = displayFolder
	local top = CFrame.new(pedestal.Position + Vector3.new(0, pedestal.Size.Y / 2, 0))
	local shadow = simplePart(holder, Vector3.new(1.3, 1.3, 1.3), top * CFrame.new(0, 1, 0), Color3.fromRGB(60, 56, 62), Enum.PartType.Ball)
	shadow.Transparency = 0.55
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(60, 26)
	gui.StudsOffset = Vector3.new(0, 1.5, 0)
	gui.MaxDistance = 22
	gui.Adornee = shadow
	gui.Parent = holder
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "???"
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.5
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.Parent = gui
end

local refreshToken = 0

local function refreshDisplays()
	refreshToken = refreshToken + 1
	local token = refreshToken
	displayFolder:ClearAllChildren()
	if (player:GetAttribute("ViewingMuseumOf") or 0) == 0 then
		return
	end
	local world = Workspace:FindFirstChild("CatBloomWorld")
	local interior = world and world:FindFirstChild("MuseumInterior")
	if not interior then
		return
	end
	local ok, state = pcall(function()
		return GetMuseumState:InvokeServer()
	end)
	if token ~= refreshToken or not ok or type(state) ~= "table" or type(state.wings) ~= "table" then
		return
	end
	for _, slots in pairs(state.wings) do
		for _, slot in ipairs(slots) do
			local pedestal = interior:FindFirstChild("Pedestal_" .. tostring(slot.slotId), true)
			if pedestal and pedestal:IsA("BasePart") then
				if slot.donatedItem then
					showItem(pedestal, slot)
				else
					showEmpty(pedestal, slot)
				end
			end
		end
	end
end

player:GetAttributeChangedSignal("ViewingMuseumOf"):Connect(function()
	local ownerId = player:GetAttribute("ViewingMuseumOf") or 0
	if ownerId == 0 then
		playFade("Garden Street")
	elseif ownerId == player.UserId then
		playFade("Your Museum")
	else
		local owner = Players:GetPlayerByUserId(ownerId)
		playFade((owner and owner.DisplayName or "A friend") .. "'s Museum")
	end
	refreshDisplays()
end)

MuseumUpdated.OnClientEvent:Connect(function()
	refreshDisplays()
end)

refreshDisplays()
