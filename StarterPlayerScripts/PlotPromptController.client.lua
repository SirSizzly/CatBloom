-- PlotPromptController.client.lua (StarterPlayerScripts)
-- Puts the right action on each plot of the local player's own garden lot:
--   empty plot        Plant  (opens the seed picker)
--   growing flower    Water
--   grown flower      Harvest, plus Cross Pollinate
--
-- The server (GardenRenderer) writes each plot's state onto the plot part as
-- attributes. This script only reads those attributes. Prompts are created
-- locally, so other players never see prompts on a garden that is not theirs.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MeshPreview = require(ReplicatedStorage:WaitForChild("MeshPreview"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local PlantSeedRemote = Remotes:WaitForChild("PlantSeed")
local WaterPlantRemote = Remotes:WaitForChild("WaterPlant")
local HarvestFlowerRemote = Remotes:WaitForChild("HarvestFlower")
local HybridizeFlowersRemote = Remotes:WaitForChild("HybridizeFlowers")
local GetPlayerDataRemote = Remotes:WaitForChild("GetPlayerData")
local InventoryUpdateRemote = Remotes:WaitForChild("InventoryUpdate")
local GetReplantOrdersRemote = Remotes:WaitForChild("GetReplantOrders", 30)
local SetReplantOrderRemote = Remotes:WaitForChild("SetReplantOrder", 30)
local ReplantOrdersUpdatedRemote = Remotes:WaitForChild("ReplantOrdersUpdated", 30)

local MAIN_PROMPT = "PlotActionPrompt"
local ORDER_PROMPT = "ReplantOrderPrompt"
local CROSS_PROMPT = "PlotCrossPrompt"

local COLORS = {
	cream = Color3.fromRGB(250, 244, 230),
	green = Color3.fromRGB(150, 205, 150),
	rose = Color3.fromRGB(240, 170, 180),
	row = Color3.fromRGB(240, 232, 214),
	text = Color3.fromRGB(80, 60, 46),
	softText = Color3.fromRGB(140, 120, 106),
	gold = Color3.fromRGB(240, 204, 110),
}

------------------------------------------------------------------------
-- Seed inventory (kept up to date by the server)
------------------------------------------------------------------------

local seedCounts = {}   -- seedId -> count
local seedOrder = {}    -- seedIds in first-seen order

local function setSeeds(items)
	seedCounts, seedOrder = {}, {}
	for _, entry in ipairs(items or {}) do
		-- Seeds are stored either as "PetaluneSeed" or as { id = "PetaluneSeed", quantity = 1 }
		local seedId = type(entry) == "table" and entry.id or entry
		local quantity = type(entry) == "table" and (entry.quantity or 1) or 1
		if type(seedId) == "string" then
			if not seedCounts[seedId] then
				seedCounts[seedId] = 0
				table.insert(seedOrder, seedId)
			end
			seedCounts[seedId] = seedCounts[seedId] + quantity
		end
	end
end

local function seedDisplayName(seedId)
	local name = string.gsub(seedId, "Seed$", "")
	name = string.gsub(name, "(%l)(%u)", "%1 %2")
	return name
end

InventoryUpdateRemote.OnClientEvent:Connect(function(update)
	if update and update.category == "seeds" then
		setSeeds(update.items)
	end
end)

task.spawn(function()
	local data = GetPlayerDataRemote:InvokeServer()
	if data and data.inventory then
		setSeeds(data.inventory.seeds)
	end
end)

------------------------------------------------------------------------
-- Replant orders, one per square
------------------------------------------------------------------------

-- What the fairy should sow in each square after the cats have picked it.
-- The server is the authority; this is the copy the prompts read.
local replantState = { orders = {}, known = {}, stock = {}, hasFairy = false }

-- Filled in once refreshPlot and the lot are in scope, further down. The order
-- picker calls it so a square's prompt shows its new order straight away.
local refreshAllPlots = function() end

local function replantSummary(slotIndex, flowerName)
	if not replantState.hasFairy then
		return flowerName
	end
	local order = slotIndex and replantState.orders[tostring(slotIndex)]
	if order == "none" then
		return flowerName .. "  (then bare)"
	end
	if type(order) == "string" and order ~= "" and order ~= "same" then
		local name = string.gsub(order, "Seed$", "")
		for _, entry in ipairs(replantState.known) do
			if entry.seedId == order then
				name = entry.name
				break
			end
		end
		local have = replantState.stock[order] or 0
		if have > 0 then
			return flowerName .. "  (then " .. name .. ")"
		end
		return flowerName .. "  (then " .. name .. ", no seed)"
	end
	return flowerName .. "  (then the same)"
end

------------------------------------------------------------------------
-- Seed picker
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "SeedPickerGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Enabled = false
gui.Parent = playerGui

local function round(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -90)
panel.Size = UDim2.new(0.9, 0, 0.45, 0)
panel.BackgroundColor3 = COLORS.cream
panel.Parent = gui
round(panel, 16)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(380, 340)
panelLimit.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 16, 0, 8)
title.Size = UDim2.new(1, -72, 0, 30)
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.TextColor3 = COLORS.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "Choose a seed"
title.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 8)
closeButton.Size = UDim2.fromOffset(40, 32)
closeButton.BackgroundColor3 = COLORS.rose
closeButton.Font = Enum.Font.FredokaOne
closeButton.TextScaled = true
closeButton.TextColor3 = COLORS.text
closeButton.Text = "X"
closeButton.Parent = panel
round(closeButton, 10)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.new(0, 12, 0, 46)
list.Size = UDim2.new(1, -24, 1, -58)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.Parent = list

local pickerSlot = nil

local function closePicker()
	gui.Enabled = false
	pickerSlot = nil
end

-- Builds one row of the order picker
local function orderRow(labelText, subText, chosen, onPick, flowerId)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -8, 0, 46)
	button.BackgroundColor3 = chosen and COLORS.gold or COLORS.row
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = false
	button.TextSize = 16
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.TextColor3 = COLORS.text
	button.Text = (chosen and "\u{2713}  " or "") .. labelText
	button.Parent = list
	round(button, 10)
	-- UIPadding shifts every child, the preview included, so the text has to
	-- clear the mesh rather than start where the padding starts
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, flowerId and 92 or 14)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = button
	if flowerId then
		local preview = MeshPreview.New("flowers", flowerId)
		preview.Position = UDim2.new(0, -44, 0.5, -19)
		preview.Size = UDim2.new(0, 38, 0, 38)
		preview.ZIndex = 3
		preview.Parent = button
	end
	if subText and subText ~= "" then
		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.AnchorPoint = Vector2.new(1, 0.5)
		sub.Position = UDim2.new(1, -10, 0.5, 0)
		sub.Size = UDim2.new(0, 90, 1, 0)
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 12
		sub.TextXAlignment = Enum.TextXAlignment.Right
		sub.TextColor3 = COLORS.softText or COLORS.text
		sub.Text = subText
		sub.ZIndex = 3
		sub.Parent = button
	end
	button.MouseButton1Click:Connect(onPick)
	return button
end

-- The order picker for one square. Reached from the Replant order prompt on a
-- square that is growing something, and from the footer of the seed picker on
-- an empty one.
local function openOrderPicker(slotIndex)
	pickerSlot = slotIndex
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	title.Text = "After the cats pick square " .. tostring(slotIndex)

	local current = replantState.orders[tostring(slotIndex)]
	local function send(choice)
		local ok, result = pcall(function()
			return SetReplantOrderRemote:InvokeServer(slotIndex, choice)
		end)
		if ok and type(result) == "table" and result.ok then
			replantState.orders[tostring(slotIndex)] = (choice == "same") and nil or choice
			if _G.CatBloomSound then
				_G.CatBloomSound.Play("plant")
			end
		elseif ok and type(result) == "table" and result.reason then
			-- Say so in the panel the player is looking at, and leave it open
			title.Text = result.reason
			return
		end
		closePicker()
		refreshAllPlots()
	end

	if not replantState.hasFairy then
		local none = Instance.new("TextLabel")
		none.BackgroundTransparency = 1
		none.Size = UDim2.new(1, -8, 0, 70)
		none.Font = Enum.Font.Gotham
		none.TextSize = 14
		none.TextWrapped = true
		none.TextColor3 = COLORS.text
		none.Text = "A fairy does the replanting. Choose one at the mushroom house first."
		none.Parent = list
		gui.Enabled = true
		return
	end

	orderRow("Sow the same again", "", current == nil or current == "same", function()
		send("same")
	end)
	orderRow("Leave it bare", "", current == "none", function()
		send("none")
	end)

	for _, entry in ipairs(replantState.known) do
		if not entry.plantConditions then
			local have = replantState.stock[entry.seedId] or 0
			orderRow(entry.name, have > 0 and ("x" .. have) or "no seed",
				current == entry.seedId, function()
					send(entry.seedId)
				end, entry.id)
		end
	end

	gui.Enabled = true
end

local function openPicker(slotIndex)
	pickerSlot = slotIndex
	for _, child in ipairs(list:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	title.Text = "Plant a seed"

	-- Planting is the natural moment to say what should go back here later
	if replantState.hasFairy then
		orderRow(replantSummary(slotIndex, "After picking"), "change", false, function()
			openOrderPicker(slotIndex)
		end)
	end

	if #seedOrder == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, -8, 0, 60)
		empty.Font = Enum.Font.FredokaOne
		empty.TextScaled = true
		empty.TextWrapped = true
		empty.TextColor3 = COLORS.text
		empty.Text = "No seeds yet. Visit the Seed Shop on the main street."
		empty.Parent = list
	end

	for _, seedId in ipairs(seedOrder) do
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, -8, 0, 46)
		button.BackgroundColor3 = COLORS.row
		button.Font = Enum.Font.FredokaOne
		button.TextScaled = true
		button.TextColor3 = COLORS.text
		button.Text = seedDisplayName(seedId) .. "   x" .. seedCounts[seedId]
		button.Parent = list
		round(button, 10)
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 8)
		padding.PaddingBottom = UDim.new(0, 8)
		padding.PaddingRight = UDim.new(0, 46)
		padding.PaddingLeft = UDim.new(0, 44)
		padding.Parent = button

		-- A question mark opens the flower's card, so nobody has to plant a
		-- seed to find out what it grows into
		local flowerId = string.gsub(seedId, "Seed$", "")

		-- The flower this seed grows into, turning beside its name
		local preview = MeshPreview.New("flowers", flowerId)
		preview.Position = UDim2.new(0, 2, 0.5, -19)
		preview.Size = UDim2.new(0, 38, 0, 38)
		preview.ZIndex = 3
		preview.Parent = button
		local info = Instance.new("TextButton")
		info.Name = "Info"
		info.AnchorPoint = Vector2.new(1, 0.5)
		info.Position = UDim2.new(1, -8, 0.5, 0)
		info.Size = UDim2.new(0, 30, 0, 30)
		info.BackgroundColor3 = COLORS.cream
		info.Font = Enum.Font.GothamBold
		info.TextSize = 15
		info.TextColor3 = COLORS.text
		info.Text = "?"
		info.ZIndex = 3
		info.Parent = button
		round(info, 15)
		info.MouseButton1Click:Connect(function()
			if _G.CatBloomSpeciesCard then
				_G.CatBloomSpeciesCard.Show("flowers", flowerId)
			end
		end)
		button.MouseButton1Click:Connect(function()
			if pickerSlot then
				PlantSeedRemote:FireServer(pickerSlot, seedId)
				if _G.CatBloomSound then
					_G.CatBloomSound.Play("plant")
				end
			end
			closePicker()
		end)
	end

	gui.Enabled = true
end

closeButton.MouseButton1Click:Connect(closePicker)

------------------------------------------------------------------------
-- Prompts on my lot
------------------------------------------------------------------------

local myLot = nil
local plotConnections = {}

local function makePrompt(plotPart, name, keyCode, offset)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = keyCode
	prompt.UIOffset = offset or Vector2.new(0, 0)
	prompt.Enabled = false
	prompt.Parent = plotPart
	return prompt
end

local function refreshPlot(plotPart)
	local main = plotPart:FindFirstChild(MAIN_PROMPT) or makePrompt(plotPart, MAIN_PROMPT, Enum.KeyCode.E)
	local cross = plotPart:FindFirstChild(CROSS_PROMPT) or makePrompt(plotPart, CROSS_PROMPT, Enum.KeyCode.F, Vector2.new(0, 70))
	local order = plotPart:FindFirstChild(ORDER_PROMPT) or makePrompt(plotPart, ORDER_PROMPT, Enum.KeyCode.R, Vector2.new(0, 140))

	if plotPart:GetAttribute("Locked") then
		main.Enabled = false
		cross.Enabled = false
		order.Enabled = false
		return
	end

	local flowerId = plotPart:GetAttribute("FlowerId")
	local flowerName = plotPart:GetAttribute("FlowerName") or "Flower"
	cross.Enabled = false

	-- The standing order belongs to the square, not to what is in it, so the
	-- prompt is offered whenever there is something growing there. On an empty
	-- square the Plant picker carries the same choice in its footer.
	order.ActionText = "Replant order"
	order.ObjectText = replantSummary(plotPart:GetAttribute("SlotIndex"), flowerName)
	order.Enabled = flowerId ~= nil

	if not flowerId then
		main.ActionText = "Plant"
		main.ObjectText = "Empty Plot"
		main:SetAttribute("Action", "Plant")
		main.Enabled = true
	elseif plotPart:GetAttribute("CanHarvest") then
		main.ActionText = "Harvest"
		main.ObjectText = flowerName
		main:SetAttribute("Action", "Harvest")
		main.Enabled = true
		cross.ActionText = "Cross Pollinate"
		cross.ObjectText = flowerName
		cross.Enabled = true
	elseif plotPart:GetAttribute("CanWater") then
		main.ActionText = "Water"
		main.ObjectText = flowerName
		main:SetAttribute("Action", "Water")
		main.Enabled = true
	else
		main.Enabled = false
	end
end

local function clearLotPrompts()
	for _, connection in ipairs(plotConnections) do
		connection:Disconnect()
	end
	plotConnections = {}
	if myLot then
		local plots = myLot:FindFirstChild("Plots")
		for _, plotPart in ipairs(plots and plots:GetChildren() or {}) do
			for _, name in ipairs({ MAIN_PROMPT, CROSS_PROMPT, ORDER_PROMPT }) do
				local prompt = plotPart:FindFirstChild(name)
				if prompt then
					prompt:Destroy()
				end
			end
		end
	end
	myLot = nil
end

-- Promised further up, so the order picker can make a square's prompt show
-- its new standing order without waiting for an attribute to change
refreshAllPlots = function()
	if not myLot then
		return
	end
	local plots = myLot:FindFirstChild("Plots")
	for _, plotPart in ipairs(plots and plots:GetChildren() or {}) do
		if plotPart:IsA("BasePart") then
			refreshPlot(plotPart)
		end
	end
end

local function adoptLot(lot)
	clearLotPrompts()
	myLot = lot
	local plots = lot:WaitForChild("Plots", 10)
	if not plots then
		return
	end
	local function hook(plotPart)
		if not plotPart:IsA("BasePart") then
			return
		end
		refreshPlot(plotPart)
		table.insert(plotConnections, plotPart.AttributeChanged:Connect(function()
			refreshPlot(plotPart)
		end))
	end
	for _, plotPart in ipairs(plots:GetChildren()) do
		hook(plotPart)
	end
	-- With streaming on, plots can arrive after the lot does
	table.insert(plotConnections, plots.ChildAdded:Connect(hook))
end

local function checkLot(lot)
	if not lot:IsA("Model") then
		return
	end
	if lot:GetAttribute("OwnerUserId") == player.UserId then
		if myLot ~= lot then
			adoptLot(lot)
		end
	elseif myLot == lot then
		clearLotPrompts()
	end
end

task.spawn(function()
	local world = Workspace:WaitForChild(WorldConfig.WorldFolderName)
	local lots = world:WaitForChild("GardenLots")
	local function watch(lot)
		if not lot:IsA("Model") then
			return
		end
		checkLot(lot)
		lot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			checkLot(lot)
		end)
	end
	for _, lot in ipairs(lots:GetChildren()) do
		watch(lot)
	end
	lots.ChildAdded:Connect(watch)
end)

------------------------------------------------------------------------
-- Prompt actions
------------------------------------------------------------------------

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer ~= player then
		return
	end
	local plotPart = prompt.Parent
	if not plotPart or not myLot or not plotPart:IsDescendantOf(myLot) then
		return
	end
	local slotIndex = plotPart:GetAttribute("SlotIndex")
	if not slotIndex then
		return
	end

	if prompt.Name == ORDER_PROMPT then
		openOrderPicker(slotIndex)
	elseif prompt.Name == CROSS_PROMPT then
		HybridizeFlowersRemote:FireServer(slotIndex)
	elseif prompt.Name == MAIN_PROMPT then
		local action = prompt:GetAttribute("Action")
		if action == "Plant" then
			openPicker(slotIndex)
		elseif action == "Water" then
			WaterPlantRemote:FireServer(slotIndex)
			if _G.CatBloomSound then
				_G.CatBloomSound.Play("water")
			end
		elseif action == "Harvest" then
			HarvestFlowerRemote:FireServer(slotIndex)
			if _G.CatBloomSound then
				_G.CatBloomSound.Play("harvest")
			end
		end
	end
end)

------------------------------------------------------------------------
-- Keeping the replant orders in step with the server
------------------------------------------------------------------------

local function applyReplantState(state)
	if type(state) ~= "table" then
		return
	end
    -- An empty answer means not loaded yet, not "no orders", so keep what we have
	replantState.orders = state.orders or replantState.orders
	replantState.known = state.known or replantState.known
	replantState.stock = state.stock or replantState.stock
	if state.hasFairy ~= nil then
		replantState.hasFairy = state.hasFairy
	end
	refreshAllPlots()
end

if ReplantOrdersUpdatedRemote then
	ReplantOrdersUpdatedRemote.OnClientEvent:Connect(applyReplantState)
end

if GetReplantOrdersRemote then
	task.spawn(function()
		task.wait(3)
		local ok, state = pcall(function()
			return GetReplantOrdersRemote:InvokeServer()
		end)
		if ok then
			applyReplantState(state)
		end
	end)
end

-- The bag changes as seeds are spent and found, and the picker shows counts
if InventoryUpdateRemote then
	InventoryUpdateRemote.OnClientEvent:Connect(function(category)
		if category == nil or category == "seeds" then
			task.spawn(function()
				local ok, state = pcall(function()
					return GetReplantOrdersRemote and GetReplantOrdersRemote:InvokeServer()
				end)
				if ok then
					applyReplantState(state)
				end
			end)
		end
	end)
end
