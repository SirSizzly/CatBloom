-- DecorationUI.client.lua (StarterPlayerScripts)
-- Decorating the front yard.
--
-- Open it from More > Decorate. The panel lists the decorations in your bag
-- and the ones already in your yard. Pressing Place lifts the camera above
-- your front yard and shows the grid: tap a tile, turn the piece if you like,
-- then press Place. The server checks every placement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PlaceDecorationRemote = Remotes:WaitForChild("PlaceDecoration")
local RotateDecorationRemote = Remotes:WaitForChild("RotateDecoration")
local RemoveDecorationRemote = Remotes:WaitForChild("RemoveDecoration")
local GetDecorationLayoutRemote = Remotes:WaitForChild("GetDecorationLayout")
local DecorationUpdatedRemote = Remotes:WaitForChild("DecorationUpdated")

local DECOR = WorldConfig.Decor
local GRID = DECOR.GridSize
local TILE = DECOR.Tile

local COLORS = {
	panel = Color3.fromRGB(255, 249, 240),
	card = Color3.fromRGB(246, 238, 226),
	text = Color3.fromRGB(92, 74, 60),
	soft = Color3.fromRGB(150, 130, 112),
	green = Color3.fromRGB(150, 205, 140),
	greenDark = Color3.fromRGB(70, 120, 70),
	lavender = Color3.fromRGB(205, 190, 235),
	red = Color3.fromRGB(225, 120, 120),
	stroke = Color3.fromRGB(226, 212, 190),
	tileFree = Color3.fromRGB(170, 225, 160),
	tileTaken = Color3.fromRGB(235, 150, 150),
	ghost = Color3.fromRGB(255, 226, 150),
}

------------------------------------------------------------------------
-- Small builders
------------------------------------------------------------------------

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color or COLORS.text
	l.Font = font or Enum.Font.GothamMedium
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function button(parent, text, color, textColor)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = color
	b.Text = text
	b.TextSize = 13
	b.TextColor3 = textColor or COLORS.text
	b.Font = Enum.Font.FredokaOne
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 10)
	return b
end

------------------------------------------------------------------------
-- Panel
------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DecorationGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 20
screenGui.Parent = playerGui

local decoPanel = Instance.new("Frame")
decoPanel.Name = "DecoPanel"
decoPanel.Size = UDim2.new(0, 440, 0, 420)
decoPanel.Position = UDim2.new(0.5, 0, 0.5, -26)
decoPanel.AnchorPoint = Vector2.new(0.5, 0.5)
decoPanel.BackgroundColor3 = COLORS.panel
decoPanel.Visible = false
decoPanel.Parent = screenGui
corner(decoPanel, 18)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = COLORS.stroke
panelStroke.Thickness = 2
panelStroke.Parent = decoPanel
local panelFit = Instance.new("UISizeConstraint")
panelFit.MaxSize = Vector2.new(440, 420)
panelFit.Parent = decoPanel

local title = label(decoPanel, "Decorate your front yard", 20, COLORS.text, Enum.Font.FredokaOne)
title.Size = UDim2.new(1, -70, 0, 30)
title.Position = UDim2.new(0, 18, 0, 12)

local countLabel = label(decoPanel, "", 12, COLORS.soft)
countLabel.Size = UDim2.new(1, -70, 0, 16)
countLabel.Position = UDim2.new(0, 18, 0, 42)

local closeBtn = button(decoPanel, "X", COLORS.red, Color3.new(1, 1, 1))
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -12, 0, 12)
closeBtn.AnchorPoint = Vector2.new(1, 0)
corner(closeBtn, 15)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Size = UDim2.new(1, -28, 1, -78)
list.Position = UDim2.new(0, 14, 0, 66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = COLORS.stroke
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = decoPanel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

------------------------------------------------------------------------
-- Placement toolbar
------------------------------------------------------------------------

local toolbar = Instance.new("Frame")
toolbar.Name = "PlacementToolbar"
toolbar.Size = UDim2.new(0, 380, 0, 92)
toolbar.Position = UDim2.new(0.5, 0, 1, -84)
toolbar.AnchorPoint = Vector2.new(0.5, 1)
toolbar.BackgroundColor3 = COLORS.panel
toolbar.Visible = false
toolbar.Parent = screenGui
corner(toolbar, 16)
local toolbarStroke = Instance.new("UIStroke")
toolbarStroke.Color = COLORS.stroke
toolbarStroke.Thickness = 2
toolbarStroke.Parent = toolbar

local hint = label(toolbar, "", 13, COLORS.text)
hint.Size = UDim2.new(1, -24, 0, 34)
hint.Position = UDim2.new(0, 12, 0, 6)
hint.TextXAlignment = Enum.TextXAlignment.Center
hint.TextWrapped = true
hint.TextTruncate = Enum.TextTruncate.None

local turnBtn = button(toolbar, "Turn", COLORS.lavender)
turnBtn.Name = "TurnButton"
turnBtn.Size = UDim2.new(0, 104, 0, 36)
turnBtn.Position = UDim2.new(0, 14, 1, -46)
local placeBtn = button(toolbar, "Place", COLORS.green, COLORS.greenDark)
placeBtn.Name = "PlaceButton"
placeBtn.Size = UDim2.new(0, 124, 0, 36)
placeBtn.Position = UDim2.new(0.5, 0, 1, -46)
placeBtn.AnchorPoint = Vector2.new(0.5, 0)
local cancelBtn = button(toolbar, "Cancel", COLORS.card)
cancelBtn.Name = "CancelButton"
cancelBtn.Size = UDim2.new(0, 104, 0, 36)
cancelBtn.Position = UDim2.new(1, -14, 1, -46)
cancelBtn.AnchorPoint = Vector2.new(1, 0)

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

local layout = { layout = {}, owned = {}, count = 0, limit = 15 }
local placing = nil          -- { decoId, name, w, d } while choosing a spot
local ghostX, ghostZ = 0, 0
local ghostRotation = 0
local overlay = nil          -- Folder of tile parts and the ghost
local savedCamera = nil

local function footprint(gridSize, rotation)
	local size = gridSize or {}
	local w, d = size.width or size[1] or 1, size.depth or size[2] or 1
	if rotation == 90 or rotation == 270 then
		w, d = d, w
	end
	return w, d
end

local function findMyLot()
	local world = Workspace:FindFirstChild(WorldConfig.WorldFolderName)
	local lots = world and world:FindFirstChild("GardenLots")
	for _, lot in ipairs(lots and lots:GetChildren() or {}) do
		if lot:GetAttribute("OwnerUserId") == player.UserId then
			return lot
		end
	end
	return nil
end

local function lotBase()
	local lot = findMyLot()
	if not lot then
		return nil
	end
	return WorldConfig.GetLotCFrame(lot:GetAttribute("LotIndex"))
end

-- Tiles in use, keyed "x,z". ignoreId leaves one placement out.
local function takenTiles(ignoreId)
	local taken = {}
	for key in pairs(DECOR.Blocked) do
		taken[key] = true
	end
	for _, entry in ipairs(layout.layout or {}) do
		if entry.id ~= ignoreId then
			local w, d = footprint(entry.gridSize, entry.rotation)
			for dx = 0, w - 1 do
				for dz = 0, d - 1 do
					taken[(entry.gridX + dx) .. "," .. (entry.gridZ + dz)] = true
				end
			end
		end
	end
	return taken
end

local function fetchLayout()
	local ok, result = pcall(function()
		return GetDecorationLayoutRemote:InvokeServer()
	end)
	if ok and type(result) == "table" and result.success then
		layout = result
		layout.layout = layout.layout or {}
		layout.owned = layout.owned or {}
	end
end

------------------------------------------------------------------------
-- Placement mode
------------------------------------------------------------------------

local function clearOverlay()
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
end

local function ghostFits()
	if not placing then
		return false
	end
	local w, d = footprint({ placing.w, placing.d }, ghostRotation)
	if ghostX < 0 or ghostZ < 0 or ghostX + w > GRID or ghostZ + d > GRID then
		return false
	end
	local taken = takenTiles(nil)
	for dx = 0, w - 1 do
		for dz = 0, d - 1 do
			if taken[(ghostX + dx) .. "," .. (ghostZ + dz)] then
				return false
			end
		end
	end
	return true
end

local function setHint(text)
	hint.Text = text
end

local function drawOverlay()
	clearOverlay()
	local base = lotBase()
	if not base or not placing then
		return
	end
	overlay = Instance.new("Folder")
	overlay.Name = "DecorPlacementOverlay"
	local taken = takenTiles(nil)
	for x = 0, GRID - 1 do
		for z = 0, GRID - 1 do
			local tile = Instance.new("Part")
			tile.Size = Vector3.new(TILE - 0.15, 0.1, TILE - 0.15)
			tile.CFrame = base * CFrame.new(WorldConfig.GetDecorLocalPosition(x, z, 1, 1)) * CFrame.new(0, 0.5, 0)
			tile.Color = taken[x .. "," .. z] and COLORS.tileTaken or COLORS.tileFree
			tile.Material = Enum.Material.SmoothPlastic
			-- Bright enough to read from the placement camera on a phone
			tile.Transparency = 0.25
			tile.Anchored = true
			tile.CanCollide = false
			tile.CanQuery = false
			tile.CanTouch = false
			tile.CastShadow = false
			tile.Parent = overlay
		end
	end
	local w, d = footprint({ placing.w, placing.d }, ghostRotation)
	local fits = ghostFits()
	local footCF = base * CFrame.new(WorldConfig.GetDecorLocalPosition(ghostX, ghostZ, w, d))
	-- A pad under the piece, green when it fits and rose when it does not
	local pad = Instance.new("Part")
	pad.Name = "GhostPad"
	pad.Size = Vector3.new(w * TILE - 0.1, 0.14, d * TILE - 0.1)
	pad.CFrame = footCF * CFrame.new(0, 0.6, 0)
	pad.Color = fits and COLORS.ghost or COLORS.tileTaken
	pad.Material = Enum.Material.Neon
	pad.Transparency = 0.2
	pad.Anchored = true
	pad.CanCollide = false
	pad.CanQuery = false
	pad.CanTouch = false
	pad.CastShadow = false
	pad.Parent = overlay
	-- The piece itself, see-through, so the player sees what they are placing
	-- and which way it faces. Scaled the way the renderer scales it.
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local template = assets and assets:FindFirstChild("Decor_" .. placing.decoId)
	if template and template:IsA("Model") then
		local ghost = template:Clone()
		ghost.Name = "Ghost"
		for _, part in ipairs(ghost:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				part.Transparency = 0.45
				if not fits then
					part.Color = COLORS.tileTaken
				end
			elseif part:IsA("Script") or part:IsA("LocalScript") then
				part:Destroy()
			end
		end
		local fw, fd = w * TILE, d * TILE
		local size = ghost:GetExtentsSize()
		local turn = 0
		if math.abs(fw - fd) > 0.1 and math.abs(size.X - size.Z) > 0.3 and ((size.X > size.Z) ~= (fw > fd)) then
			turn = 90
		end
		local sizeX, sizeZ = math.max(size.X, 0.01), math.max(size.Z, 0.01)
		if turn == 90 then
			sizeX, sizeZ = sizeZ, sizeX
		end
		local scale = math.min(fw * 0.88 / sizeX, fd * 0.88 / sizeZ)
		local maxHeight = 2.4 + 1.2 * math.max(fw, fd) / TILE
		scale = math.clamp(math.min(scale, maxHeight / math.max(size.Y, 0.01)), 0.2, 12)
		ghost:ScaleTo(ghost:GetScale() * scale)
		ghost:PivotTo(footCF * CFrame.Angles(0, math.rad(turn + ghostRotation), 0))
		local boxCFrame, boxSize = ghost:GetBoundingBox()
		local wanted = Vector3.new(footCF.Position.X, footCF.Position.Y + boxSize.Y / 2 + 0.5, footCF.Position.Z)
		ghost:PivotTo(ghost:GetPivot() + (wanted - boxCFrame.Position))
		ghost.Parent = overlay
	else
		local ghost = Instance.new("Part")
		ghost.Name = "Ghost"
		ghost.Size = Vector3.new(w * TILE - 0.1, 2.2, d * TILE - 0.1)
		ghost.CFrame = footCF * CFrame.new(0, 1.6, 0)
		ghost.Color = fits and COLORS.ghost or COLORS.tileTaken
		ghost.Material = Enum.Material.Neon
		ghost.Transparency = 0.45
		ghost.Anchored = true
		ghost.CanCollide = false
		ghost.CanQuery = false
		ghost.CanTouch = false
		ghost.CastShadow = false
		ghost.Parent = overlay
	end
	overlay.Parent = Workspace
	placeBtn.BackgroundColor3 = fits and COLORS.green or COLORS.card
	-- The hint follows the state, so the next step is never a guess
	if fits then
		setHint(placing.name .. " here? Press Place, or tap another spot. Turn spins it.")
	else
		setHint("That spot is taken. Tap a green tile for the " .. placing.name .. ".")
	end
end


-- The yard tree's leaves hide tiles from above, so thin them out while placing
local function setYardTreeFaded(faded)
	local lot = findMyLot()
	local tree = lot and lot:FindFirstChild("Tree")
	for _, part in ipairs(tree and tree:GetDescendants() or {}) do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = faded and 0.8 or 0
		end
	end
end

local function liftCamera()
	local base = lotBase()
	local camera = Workspace.CurrentCamera
	if not base or not camera then
		return
	end
	savedCamera = { type = camera.CameraType, subject = camera.CameraSubject, cframe = camera.CFrame }
	local centre = WorldConfig.GetDecorLocalPosition(0, 0, GRID, GRID)
	local eye = (base * CFrame.new(centre.X, 27, centre.Z - 9)).Position
	local target = (base * CFrame.new(centre.X, 0, centre.Z - 2)).Position
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.new(eye, target)
	setYardTreeFaded(true)
end

local function restoreCamera()
	local camera = Workspace.CurrentCamera
	if camera and savedCamera then
		camera.CameraType = savedCamera.type or Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		camera.CameraSubject = humanoid or savedCamera.subject
		if savedCamera.cframe then
			camera.CFrame = savedCamera.cframe
		end
	end
	savedCamera = nil
	setYardTreeFaded(false)
end

local refreshPanel

local function exitPlacement(reopen)
	placing = nil
	toolbar.Visible = false
	clearOverlay()
	restoreCamera()
	if reopen then
		fetchLayout()
		refreshPanel()
		decoPanel.Visible = true
	end
end

local function enterPlacement(entry)
	if not findMyLot() then
		return
	end
	local w, d = footprint(entry.gridSize, 0)
	placing = { decoId = entry.decoId, name = entry.name, w = w, d = d }
	ghostRotation = 0
	ghostX = math.floor((GRID - w) / 2)
	ghostZ = math.floor((GRID - d) / 2)
	decoPanel.Visible = false
	toolbar.Visible = true
	setHint("Tap a spot in your front yard for the " .. entry.name .. ".")
	liftCamera()
	drawOverlay()
end

-- Screen point to grid tile, or nil when it misses the yard
local function tileAt(screenX, screenY)
	local base = lotBase()
	local camera = Workspace.CurrentCamera
	if not base or not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenX, screenY)
	if math.abs(ray.Direction.Y) < 0.001 then
		return nil
	end
	local groundY = base.Position.Y + 0.4
	local t = (groundY - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 then
		return nil
	end
	local hit = ray.Origin + ray.Direction * t
	local localPoint = base:PointToObjectSpace(hit)
	local x = math.floor((localPoint.X - DECOR.OriginX) / TILE)
	local z = math.floor((localPoint.Z - DECOR.OriginZ) / TILE)
	if x < 0 or z < 0 or x >= GRID or z >= GRID then
		return nil
	end
	return x, z
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not placing or gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local x, z = tileAt(input.Position.X, input.Position.Y)
		if x then
			local w, d = footprint({ placing.w, placing.d }, ghostRotation)
			ghostX = math.clamp(x, 0, GRID - w)
			ghostZ = math.clamp(z, 0, GRID - d)
			drawOverlay()
		end
	elseif input.KeyCode == Enum.KeyCode.R then
		ghostRotation = (ghostRotation + 90) % 360
		drawOverlay()
	end
end)

turnBtn.MouseButton1Click:Connect(function()
	if not placing then
		return
	end
	ghostRotation = (ghostRotation + 90) % 360
	local w, d = footprint({ placing.w, placing.d }, ghostRotation)
	ghostX = math.clamp(ghostX, 0, GRID - w)
	ghostZ = math.clamp(ghostZ, 0, GRID - d)
	drawOverlay()
end)

cancelBtn.MouseButton1Click:Connect(function()
	exitPlacement(true)
end)

local placeBusy = false
placeBtn.MouseButton1Click:Connect(function()
	if not placing or placeBusy then
		return
	end
	if not ghostFits() then
		setHint("That spot is taken. Pick a green tile.")
		return
	end
	placeBusy = true
	local ok, result = pcall(function()
		return PlaceDecorationRemote:InvokeServer(placing.decoId, ghostX, ghostZ, ghostRotation)
	end)
	placeBusy = false
	if ok and type(result) == "table" and result.success then
		exitPlacement(true)
	else
		setHint((ok and type(result) == "table" and result.message) or "Could not place that here.")
	end
end)

------------------------------------------------------------------------
-- Panel contents
------------------------------------------------------------------------

local function sectionHeader(text, order)
	local header = label(list, text, 13, COLORS.soft, Enum.Font.FredokaOne)
	header.Size = UDim2.new(1, -8, 0, 20)
	header.LayoutOrder = order
	return header
end

local function row(order)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -8, 0, 46)
	frame.BackgroundColor3 = COLORS.card
	frame.LayoutOrder = order
	frame.Parent = list
	corner(frame, 10)
	return frame
end

local function sizeText(gridSize)
	local w, d = footprint(gridSize, 0)
	return w .. " x " .. d
end

refreshPanel = function()
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	countLabel.Text = "In your yard: " .. (layout.count or 0) .. " of " .. (layout.limit or 15)
	local order = 1

	sectionHeader("In your bag", order)
	order = order + 1
	if #layout.owned == 0 then
		local empty = label(list, "Nothing to place yet. Buy decorations in the Shop.", 12, COLORS.soft)
		empty.Size = UDim2.new(1, -8, 0, 30)
		empty.LayoutOrder = order
		order = order + 1
	end
	for _, entry in ipairs(layout.owned) do
		local frame = row(order)
		order = order + 1
		local name = label(frame, entry.name .. (entry.count > 1 and ("  x" .. entry.count) or ""), 14)
		name.Size = UDim2.new(1, -120, 0, 20)
		name.Position = UDim2.new(0, 12, 0, 5)
		local detail = label(frame, entry.rarity .. "  ·  " .. sizeText(entry.gridSize) .. " tiles", 11, COLORS.soft)
		detail.Size = UDim2.new(1, -120, 0, 16)
		detail.Position = UDim2.new(0, 12, 0, 25)
		local place = button(frame, "Place", COLORS.green, COLORS.greenDark)
		place.Size = UDim2.new(0, 84, 0, 30)
		place.Position = UDim2.new(1, -10, 0.5, 0)
		place.AnchorPoint = Vector2.new(1, 0.5)
		place.MouseButton1Click:Connect(function()
			if (layout.count or 0) >= (layout.limit or 15) then
				countLabel.Text = "Your yard is full. Pick something up first."
				return
			end
			enterPlacement(entry)
		end)
	end

	sectionHeader("In your yard", order)
	order = order + 1
	if #layout.layout == 0 then
		local empty = label(list, "Your yard is empty.", 12, COLORS.soft)
		empty.Size = UDim2.new(1, -8, 0, 30)
		empty.LayoutOrder = order
		order = order + 1
	end
	for _, entry in ipairs(layout.layout) do
		local frame = row(order)
		order = order + 1
		local name = label(frame, entry.name, 14)
		name.Size = UDim2.new(1, -190, 0, 20)
		name.Position = UDim2.new(0, 12, 0, 13)
		local pickUp = button(frame, "Pick up", COLORS.card)
		pickUp.Size = UDim2.new(0, 78, 0, 30)
		pickUp.Position = UDim2.new(1, -10, 0.5, 0)
		pickUp.AnchorPoint = Vector2.new(1, 0.5)
		local stroke = Instance.new("UIStroke")
		stroke.Color = COLORS.stroke
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = pickUp
		local turn = button(frame, "Turn", COLORS.lavender)
		turn.Size = UDim2.new(0, 68, 0, 30)
		turn.Position = UDim2.new(1, -96, 0.5, 0)
		turn.AnchorPoint = Vector2.new(1, 0.5)
		pickUp.MouseButton1Click:Connect(function()
			pcall(function()
				RemoveDecorationRemote:InvokeServer(entry.id)
			end)
			fetchLayout()
			refreshPanel()
		end)
		turn.MouseButton1Click:Connect(function()
			local ok, result = pcall(function()
				return RotateDecorationRemote:InvokeServer(entry.id)
			end)
			if ok and type(result) == "table" and not result.success then
				countLabel.Text = result.message or "It cannot turn there."
			end
			fetchLayout()
		end)
	end
end

------------------------------------------------------------------------
-- Opening and closing
------------------------------------------------------------------------

-- Opened from the menu dock in GardenUI
local dockEvent = Instance.new("BindableEvent")
_G.CatBloomDock = _G.CatBloomDock or {}
_G.CatBloomDock.Decorate = function()
	dockEvent:Fire()
end
dockEvent.Event:Connect(function()
	if placing then
		return
	end
	if decoPanel.Visible then
		decoPanel.Visible = false
		return
	end
	fetchLayout()
	refreshPanel()
	decoPanel.Visible = true
end)

closeBtn.MouseButton1Click:Connect(function()
	decoPanel.Visible = false
end)

DecorationUpdatedRemote.OnClientEvent:Connect(function()
	if decoPanel.Visible then
		fetchLayout()
		refreshPanel()
	end
end)

player.CharacterAdded:Connect(function()
	if placing then
		exitPlacement(false)
	end
end)
