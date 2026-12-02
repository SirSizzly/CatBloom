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

local BRASS = Color3.fromRGB(196, 160, 98)
local ENGRAVED = Color3.fromRGB(62, 42, 26)
local PLINTH_TOP = 0.3     -- Height of the stone slab the conservatory builder adds to each plinth

------------------------------------------------------------------------
-- Exhibit card: everything the museum knows about one piece
------------------------------------------------------------------------

local exhibitGui = Instance.new("ScreenGui")
exhibitGui.Name = "ExhibitGui"
exhibitGui.ResetOnSpawn = false
exhibitGui.DisplayOrder = 18
exhibitGui.Parent = playerGui

local exhibitCard = Instance.new("Frame")
exhibitCard.Name = "ExhibitCard"
exhibitCard.Size = UDim2.new(0, 430, 0, 280)
exhibitCard.Position = UDim2.new(0.5, 0, 0.5, -24)
exhibitCard.AnchorPoint = Vector2.new(0.5, 0.5)
exhibitCard.BackgroundColor3 = CREAM
exhibitCard.Visible = false
exhibitCard.Parent = exhibitGui
local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 16)
cardCorner.Parent = exhibitCard
local cardStroke = Instance.new("UIStroke")
cardStroke.Color = BRASS
cardStroke.Thickness = 3
cardStroke.Parent = exhibitCard

local function cardLabel(name, size, position, textSize, font, color)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = position
	l.BackgroundTransparency = 1
	l.TextSize = textSize
	l.Font = font
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextWrapped = true
	l.Text = ""
	l.Parent = exhibitCard
	return l
end

local cardTitle = cardLabel("Title", UDim2.new(1, -70, 0, 28), UDim2.new(0, 20, 0, 14), 24, Enum.Font.FredokaOne, TEXT)
local cardRarity = cardLabel("Rarity", UDim2.new(1, -40, 0, 18), UDim2.new(0, 20, 0, 44), 14, Enum.Font.FredokaOne, TEXT)
local cardStory = cardLabel("Story", UDim2.new(1, -40, 0, 54), UDim2.new(0, 20, 0, 70), 14, Enum.Font.Gotham, TEXT)
local cardFacts = cardLabel("Facts", UDim2.new(1, -40, 0, 104), UDim2.new(0, 20, 0, 130), 13, Enum.Font.Gotham, TEXT)
cardFacts.RichText = true
local cardFooter = cardLabel("Footer", UDim2.new(1, -40, 0, 18), UDim2.new(0, 20, 1, -30), 12, Enum.Font.Gotham, Color3.fromRGB(140, 118, 96))

local cardClose = Instance.new("TextButton")
cardClose.Name = "CloseButton"
cardClose.Size = UDim2.new(0, 30, 0, 30)
cardClose.Position = UDim2.new(1, -12, 0, 12)
cardClose.AnchorPoint = Vector2.new(1, 0)
cardClose.BackgroundColor3 = Color3.fromRGB(225, 120, 120)
cardClose.Text = "X"
cardClose.TextColor3 = Color3.new(1, 1, 1)
cardClose.TextSize = 14
cardClose.Font = Enum.Font.FredokaOne
cardClose.Parent = exhibitCard
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(1, 0)
closeCorner.Parent = cardClose

local readingAt = nil   -- World position of the plaque being read

local function closeExhibit()
	exhibitCard.Visible = false
	readingAt = nil
end
cardClose.MouseButton1Click:Connect(closeExhibit)

local function escape(text)
	return (string.gsub(string.gsub(string.gsub(tostring(text), "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

local function openExhibit(slot, position)
	local item = slot.donatedItem
	if not item then
		cardTitle.Text = "Not yet discovered"
		cardRarity.Text = slot.section or ""
		cardRarity.TextColor3 = Color3.fromRGB(140, 118, 96)
		cardStory.Text = "This case is waiting for its piece. Find the species and donate it at the Curator's desk."
		cardFacts.Text = ""
		cardFooter.Text = ""
	else
		cardTitle.Text = item.name or tostring(item.id)
		cardRarity.Text = (item.rarity or "Common") .. (slot.section and ("  ·  " .. slot.section) or "")
		cardRarity.TextColor3 = RARITY_COLORS[item.rarity] or RARITY_COLORS.Common
		cardStory.Text = item.description or "A fine addition to the collection."
		local lines = {}
		for _, fact in ipairs(type(item.facts) == "table" and item.facts or {}) do
			table.insert(lines, "<b>" .. escape(fact.label) .. ":</b>  " .. escape(fact.value))
		end
		cardFacts.Text = table.concat(lines, "\n")
		cardFooter.Text = type(item.donatedAt) == "number" and ("On display since " .. os.date("%B %d, %Y", item.donatedAt)) or ""
	end
	readingAt = position
	exhibitCard.Visible = true
end

-- Walking away from a plaque closes its card
task.spawn(function()
	while true do
		task.wait(0.5)
		if readingAt then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root or (root.Position - readingAt).Magnitude > 34 or (player:GetAttribute("ViewingMuseumOf") or 0) == 0 then
				closeExhibit()
			end
		end
	end
end)

------------------------------------------------------------------------
-- Plaques
------------------------------------------------------------------------

-- An engraved brass plaque on the front of the plinth, with a prompt to read more
local function plaque(holder, pedestal, slot)
	local item = slot.donatedItem
	local plate = simplePart(holder, Vector3.new(2.5, 1.25, 0.1),
		pedestal.CFrame * CFrame.new(0, 0.3, pedestal.Size.Z / 2 + 0.06), BRASS)
	plate.Name = "Plaque"
	plate.Material = Enum.Material.Metal
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.LightInfluence = 0.2
	gui.Parent = plate
	local function line(text, y, height, size, font, color)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -12, 0, height)
		l.Position = UDim2.new(0, 6, 0, y)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextSize = size
		l.Font = font
		l.TextColor3 = color
		l.TextWrapped = true
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.Parent = gui
		return l
	end
	if item then
		line(item.name or tostring(item.id), 5, 26, 22, Enum.Font.FredokaOne, ENGRAVED)
		line(item.rarity or "", 31, 16, 13, Enum.Font.GothamBold, ENGRAVED)
		line(item.description or "", 50, 46, 11, Enum.Font.Gotham, ENGRAVED)
	else
		line("? ? ?", 10, 30, 26, Enum.Font.FredokaOne, ENGRAVED)
		line("Not yet discovered", 46, 20, 13, Enum.Font.GothamBold, ENGRAVED)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ReadPlaque"
	prompt.ActionText = "Read plaque"
	prompt.ObjectText = item and (item.name or "") or "Empty case"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt.Parent = plate
	prompt.Triggered:Connect(function()
		openExhibit(slot, plate.Position)
	end)
	return plate
end

-- The whole case can be clicked or tapped to read about the piece inside
local function clickToRead(holder, pedestal, slot)
	local specimen = pedestal:GetAttribute("CaseStyle") == "specimen"
	local size = specimen and Vector3.new(3.1, 3.1, 1.3) or Vector3.new(3, 3.8, 3)
	local centre = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2 + PLINTH_TOP + size.Y / 2, 0)
	local box = simplePart(holder, size, centre, CREAM)
	box.Name = "ClickBox"
	box.Transparency = 1
	box.CanQuery = true
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 28
	click.Parent = box
	click.MouseClick:Connect(function()
		openExhibit(slot, box.Position)
	end)
	-- A soft outline shows which piece the pointer is on
	local outline = Instance.new("SelectionBox")
	outline.Adornee = box
	outline.LineThickness = 0.03
	outline.Color3 = BRASS
	outline.SurfaceTransparency = 1
	outline.Visible = false
	outline.Parent = box
	click.MouseHoverEnter:Connect(function()
		outline.Visible = true
	end)
	click.MouseHoverLeave:Connect(function()
		outline.Visible = false
	end)
end

------------------------------------------------------------------------
-- Pieces
------------------------------------------------------------------------

local function prepare(clone)
	for _, piece in ipairs(clone:GetDescendants()) do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
		elseif piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		end
	end
end

-- Stands a piece on the plinth, sized to sit inside its glass case
local function standInCase(clone, top)
	local size = clone:GetExtentsSize()
	local scale = math.clamp(math.min(2.3 / math.max(size.X, size.Z, 0.01), 3.2 / math.max(size.Y, 0.01)), 0.15, 10)
	clone:ScaleTo(clone:GetScale() * scale)
	-- A case's front is its +Z side, so turn the piece to look out that way
	clone:PivotTo(top * CFrame.Angles(0, math.pi, 0))
	local boxCFrame, boxSize = clone:GetBoundingBox()
	local wanted = top.Position + Vector3.new(0, PLINTH_TOP + boxSize.Y / 2, 0)
	clone:PivotTo(clone:GetPivot() + (wanted - boxCFrame.Position))
end

-- Mounts a butterfly upright against the backing board of its specimen case
local function mountOnBoard(clone, top)
	local size = clone:GetExtentsSize()
	local turn = CFrame.new()
	if size.Y <= size.X and size.Y <= size.Z then
		-- Wings lie flat, so tip them up to face the visitor
		turn = CFrame.Angles(math.rad(90), 0, 0)
		size = Vector3.new(size.X, size.Z, size.Y)
	end
	local scale = math.clamp(2.1 / math.max(size.X, size.Y, 0.01), 0.15, 12)
	clone:ScaleTo(clone:GetScale() * scale)
	clone:PivotTo(top * turn)
	local boxCFrame = clone:GetBoundingBox()
	-- Held a little proud of the felt so it casts depth, like a pinned specimen
	local wanted = (top * CFrame.new(0, PLINTH_TOP + 1.5, -0.05)).Position
	clone:PivotTo(clone:GetPivot() + (wanted - boxCFrame.Position))
end

local function showItem(pedestal, slot)
	local item = slot.donatedItem
	local holder = Instance.new("Model")
	holder.Name = "Display_" .. tostring(slot.slotId)
	holder.Parent = displayFolder
	local top = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0)
	local rarityColor = RARITY_COLORS[item.rarity] or RARITY_COLORS.Common
	local color = typeof(item.color) == "Color3" and item.color or rarityColor
	local specimen = pedestal:GetAttribute("CaseStyle") == "specimen"

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild((MESH_PREFIX[slot.acceptsType] or "") .. tostring(item.id))
	if template and template:IsA("Model") then
		local clone = template:Clone()
		prepare(clone)
		clone.Parent = holder
		if specimen then
			mountOnBoard(clone, top)
		else
			standInCase(clone, top)
		end
	else
		placeholder(holder, slot.acceptsType, top * CFrame.new(0, PLINTH_TOP, 0), color)
	end

	-- The rarer pieces cast a soft glow in their rarity color
	if item.rarity ~= "Common" and item.rarity ~= "Uncommon" then
		local anchor = simplePart(holder, Vector3.new(0.2, 0.2, 0.2), top * CFrame.new(0, 1.6, 0), color)
		anchor.Transparency = 1
		local glow = Instance.new("PointLight")
		glow.Color = rarityColor
		glow.Range = 7
		glow.Brightness = 0.45
		glow.Parent = anchor
	end
	plaque(holder, pedestal, slot)
	clickToRead(holder, pedestal, slot)
end

local function showEmpty(pedestal, slot)
	local holder = Instance.new("Model")
	holder.Name = "Empty_" .. tostring(slot.slotId)
	holder.Parent = displayFolder
	local top = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0)
	-- A dark silhouette waits in the case until the species is found
	if pedestal:GetAttribute("CaseStyle") == "specimen" then
		for _, side in ipairs({ -1, 1 }) do
			local wing = simplePart(holder, Vector3.new(0.8, 1.1, 0.06), top * CFrame.new(side * 0.5, PLINTH_TOP + 1.5, -0.3) * CFrame.Angles(0, 0, math.rad(side * -12)),
				Color3.fromRGB(150, 160, 152))
			wing.Transparency = 0.6
		end
	else
		local shadow = simplePart(holder, Vector3.new(1.3, 1.3, 1.3), top * CFrame.new(0, PLINTH_TOP + 1.1, 0), Color3.fromRGB(60, 56, 62), Enum.PartType.Ball)
		shadow.Transparency = 0.55
	end
	plaque(holder, pedestal, slot)
	clickToRead(holder, pedestal, slot)
end

------------------------------------------------------------------------
-- Museum mood
-- The street is lit bright and pastel. Inside the museum a local color grade
-- deepens the reds and the mahogany so the room stays calm. It eases off at
-- night, when the room is already dim. Only this player sees it.
------------------------------------------------------------------------

local Lighting = game:GetService("Lighting")
local mood = Instance.new("ColorCorrectionEffect")
mood.Name = "MuseumMood"
mood.Enabled = false
mood.TintColor = Color3.fromRGB(255, 228, 210)
mood.Parent = Lighting

local function updateMood()
	local inside = (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0
	mood.Enabled = inside
	if not inside then
		return
	end
	-- 1 at midday, 0 in the middle of the night
	local hour = Lighting.ClockTime
	local daylight = math.clamp(1 - math.abs(hour - 12.5) / 7.5, 0, 1)
	mood.Brightness = -0.04 - 0.09 * daylight
	mood.Contrast = 0.06 + 0.06 * daylight
	mood.Saturation = -0.06
end

task.spawn(function()
	while true do
		updateMood()
		task.wait(1)
	end
end)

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
