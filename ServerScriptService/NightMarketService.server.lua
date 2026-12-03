-- NightMarketService.server.lua (ServerScriptService)
-- The night market, and the rat who runs it.
--
-- Juniper keeps daylight hours and stops at Rare. This is who turns up when he
-- has gone: a rat with a crate at the spawn end of the street, out for the
-- whole of every night, with one Rare seed and one Epic seed on him. One of
-- each per player per day. When they are gone they are gone until tomorrow.
--
-- He is built when night falls and taken down at dawn, so the street genuinely
-- looks different after dark and finding him is a thing that happens to you on
-- the way out of the plaza rather than a menu you open.
--
-- Every purchase is decided on the server from the server's own clock and its
-- own copy of the save. The client sends a slot number and nothing else.
--
-- All of the maths is in ServerStorage.NightMarketConfig so it can be run
-- against a hand-built save without a server.
--
--   _G.GetNightMarketState(player)   what the card draws
--   _G.PushNightMarket(player)       resend it after something changed

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local NightMarketConfig = require(ServerStorage:WaitForChild("NightMarketConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local PITCH_NAME = "NightMarketPitch"
local CHECK_SECONDS = 10      -- The night is ten minutes long, so look often

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local GetNightMarket = remote("GetNightMarket", "RemoteFunction")
local BuyFromNightMarket = remote("BuyFromNightMarket", "RemoteFunction")
local NightMarketUpdate = remote("NightMarketUpdate", "RemoteEvent")
local OpenNightMarket = remote("OpenNightMarket", "RemoteEvent")

local function timeOfDay()
	return _G.GetTimeOfDay and _G.GetTimeOfDay() or "Day"
end

------------------------------------------------------------------------
-- Reading
------------------------------------------------------------------------

local function stateFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return nil
	end
	return NightMarketConfig.State(data, timeOfDay())
end

_G.GetNightMarketState = stateFor

GetNightMarket.OnServerInvoke = function(player)
	return stateFor(player)
end

local function push(player)
	local state = stateFor(player)
	if state then
		NightMarketUpdate:FireClient(player, state)
	end
end

_G.PushNightMarket = push

local function pushAll()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(push, player)
	end
end

------------------------------------------------------------------------
-- Buying
------------------------------------------------------------------------

BuyFromNightMarket.OnServerInvoke = function(player, slot)
	if _G.RateCheck and _G.RateCheck(player, "BuyFromNightMarket") == false then
		return { success = false, message = "One moment." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { success = false, message = "Your garden is still loading." }
	end

	local now = timeOfDay()
	local offer, reason = NightMarketConfig.Offer(data, slot, now)
	if not offer then
		return {
			success = false,
			message = reason or "He will not sell you that.",
			state = NightMarketConfig.State(data, now),
		}
	end

	-- Charge first. RemoveCurrency checks the balance again itself and refuses
	-- rather than going negative, so a save that changed between the check and
	-- here cannot be overdrawn.
	if not _G.PlayerData.RemoveCurrency(player, "petals", offer.price) then
		return {
			success = false,
			message = "Not enough Petals.",
			state = NightMarketConfig.State(data, now),
		}
	end

	-- Write the slot off the crate before handing anything over, so a failure
	-- part way through can never sell the same slot twice
	NightMarketConfig.MarkBought(data, offer.slot)

	if not _G.PlayerData.AddItem(player, offer.category, offer.itemId) then
		_G.PlayerData.AddCurrency(player, "petals", offer.price)
		warn("[NightMarket] could not add " .. tostring(offer.itemId) .. " for " .. player.Name)
		return {
			success = false,
			message = "That would not fit in your bag.",
			state = NightMarketConfig.State(data, now),
		}
	end

	if _G.LogAnalytics then
		pcall(_G.LogAnalytics, "NightMarketPurchase", player, {
			slot = offer.slot,
			itemId = offer.itemId,
			rarity = offer.rarity,
			price = offer.price,
		})
	end
	if _G.Notify then
		pcall(_G.Notify, player, {
			type = "success",
			title = "Off the crate",
			message = offer.name .. " is yours.",
			priority = 2,
		})
	end

	return {
		success = true,
		granted = { name = offer.name, kind = offer.kind, itemId = offer.itemId, price = offer.price },
		state = NightMarketConfig.State(data, now),
	}
end

------------------------------------------------------------------------
-- The crate in the world
------------------------------------------------------------------------

local World = Workspace:WaitForChild(WorldConfig.WorldFolderName, 60)
if not World then
	warn("[NightMarket] no world folder, nothing to set up on")
	return
end

local FUR = Color3.fromRGB(112, 106, 118)
local FUR_DARK = Color3.fromRGB(80, 74, 86)
local NOSE = Color3.fromRGB(226, 164, 176)
local DARK = Color3.fromRGB(42, 38, 46)
local WOOD = Color3.fromRGB(132, 100, 72)
local WOOD_DARK = Color3.fromRGB(96, 72, 52)
local CLOTH = Color3.fromRGB(74, 82, 124)
local CLOTH_DARK = Color3.fromRGB(56, 62, 96)
local LANTERN = Color3.fromRGB(246, 226, 150)

local pitch
local standing = false

local function part(parent, name, size, cframe, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Locked = true
	for key, value in pairs(extra or {}) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function egg(parent, name, size, cframe, color, material)
	local p = part(parent, name, size, cframe, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Two stacked crates with a cloth over them and a lantern hooked on a pole.
-- Built facing +Z, which is out across the street.
local function buildStall(parent, base)
	local stall = Instance.new("Model")
	stall.Name = "Crate"

	part(stall, "CrateLow", Vector3.new(4.4, 2.2, 2.6), base * CFrame.new(0, 1.1, 0), WOOD, Enum.Material.Wood)
	part(stall, "CrateHigh", Vector3.new(2.6, 1.8, 2.2), base * CFrame.new(-1.4, 3.1, -0.2), WOOD_DARK, Enum.Material.Wood)
	for _, slat in ipairs({ -1.5, -0.5, 0.5, 1.5 }) do
		part(stall, "Slat", Vector3.new(0.16, 2.2, 0.1), base * CFrame.new(slat, 1.1, 1.32), WOOD_DARK, Enum.Material.Wood)
	end
	-- A cloth thrown over the low crate, so the goods sit on something
	part(stall, "Cloth", Vector3.new(4.5, 0.12, 2.7), base * CFrame.new(0, 2.23, 0), CLOTH)
	part(stall, "ClothFall", Vector3.new(4.5, 0.6, 0.1), base * CFrame.new(0, 1.95, 1.36), CLOTH_DARK)

	-- The lantern. It is the only light out here at night and it is what makes
	-- him findable from down the street.
	part(stall, "Pole", Vector3.new(0.18, 4.6, 0.18), base * CFrame.new(-2.1, 2.3, -0.6), WOOD_DARK, Enum.Material.Wood)
	part(stall, "Arm", Vector3.new(1, 0.16, 0.16), base * CFrame.new(-2.55, 4.5, -0.6), WOOD_DARK, Enum.Material.Wood)
	local glass = egg(stall, "Lantern", Vector3.new(0.9, 1.1, 0.9), base * CFrame.new(-3, 4, -0.6), LANTERN)
	glass.Material = Enum.Material.Neon
	local light = Instance.new("PointLight")
	light.Brightness = 2.2
	light.Range = 26
	light.Color = LANTERN
	light.Shadows = false
	light.Parent = glass

	stall.Parent = parent
	return stall
end

-- A grey rat in a patched coat. Built facing +Z.
local function buildRat(parent, base)
	local m = Instance.new("Model")
	m.Name = "Scrounge"

	local collider = part(m, "Collider", Vector3.new(2.2, 4.4, 2.2), base * CFrame.new(0, 2.2, 0),
		FUR, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = true, CanQuery = true })
	m.PrimaryPart = collider

	egg(m, "Body", Vector3.new(2.4, 2.8, 2.2), base * CFrame.new(0, 1.7, 0), FUR)
	egg(m, "Belly", Vector3.new(1.4, 1.6, 0.7), base * CFrame.new(0, 1.7, 0.95), Color3.fromRGB(216, 208, 214))
	-- A coat with a patch on it, which is most of the character
	part(m, "Coat", Vector3.new(2.5, 2.2, 0.28), base * CFrame.new(0, 1.6, -1.05), CLOTH)
	part(m, "CoatFront", Vector3.new(0.65, 1.8, 0.2), base * CFrame.new(-0.95, 1.55, 0.95), CLOTH)
	part(m, "CoatFront", Vector3.new(0.65, 1.8, 0.2), base * CFrame.new(0.95, 1.55, 0.95), CLOTH)
	part(m, "Patch", Vector3.new(0.45, 0.45, 0.08), base * CFrame.new(-0.95, 1.15, 1.07), Color3.fromRGB(150, 128, 92))

	-- Head, snout first. A rat is mostly snout.
	egg(m, "Head", Vector3.new(1.7, 1.6, 1.7), base * CFrame.new(0, 3.5, 0.1), FUR)
	egg(m, "Snout", Vector3.new(0.85, 0.62, 1.7), base * CFrame.new(0, 3.22, 1.15), FUR)
	egg(m, "Nose", Vector3.new(0.26, 0.24, 0.24), base * CFrame.new(0, 3.16, 1.95), NOSE)
	for _, side in ipairs({ -1, 1 }) do
		egg(m, "Ear", Vector3.new(0.78, 0.78, 0.22), base * CFrame.new(side * 0.8, 4.2, -0.1), FUR_DARK)
		egg(m, "EarInner", Vector3.new(0.48, 0.48, 0.16), base * CFrame.new(side * 0.8, 4.2, 0), NOSE)
		egg(m, "Eye", Vector3.new(0.32, 0.32, 0.26), base * CFrame.new(side * 0.44, 3.68, 0.86), DARK)
		egg(m, "Shine", Vector3.new(0.12, 0.12, 0.1), base * CFrame.new(side * 0.44 - 0.07, 3.76, 0.98), Color3.new(1, 1, 1))
		for whisker = -1, 1 do
			part(m, "Whisker", Vector3.new(0.05, 0.05, 0.9),
				base * CFrame.new(side * 0.32, 3.22 + whisker * 0.12, 1.85)
					* CFrame.Angles(0, math.rad(side * -55), 0), Color3.fromRGB(226, 220, 226))
		end
		egg(m, "Paw", Vector3.new(0.6, 1.1, 0.6),
			base * CFrame.new(side * 1.15, 1.9, 0.5) * CFrame.Angles(math.rad(-30), 0, 0), FUR)
		egg(m, "Foot", Vector3.new(0.8, 0.4, 1.1), base * CFrame.new(side * 0.55, 0.2, 0.45), FUR_DARK)
	end

	-- The tail, curled round behind him
	for link = 1, 6 do
		local along = link / 6
		egg(m, "Tail", Vector3.new(0.32 - along * 0.14, 0.32 - along * 0.14, 0.8),
			base * CFrame.new(1.1 + along * 1.5, 0.35 + math.sin(along * 3) * 0.35, -0.6 - along * 0.5)
				* CFrame.Angles(0, math.rad(-55 + along * 40), 0), NOSE)
	end

	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.new(0, 190, 0, 26)
	tag.StudsOffset = Vector3.new(0, 3.2, 0)
	tag.AlwaysOnTop = false
	tag.MaxDistance = 70
	tag.Parent = m:FindFirstChild("Head")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = NightMarketConfig.Name
	label.TextColor3 = Color3.fromRGB(246, 240, 230)
	label.TextStrokeTransparency = 0.4
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.Parent = tag

	m.Parent = parent
	return m
end

local function pitchFolder()
	if pitch and pitch.Parent then
		return pitch
	end
	local street = World:FindFirstChild("StreetLife") or World
	local existing = street:FindFirstChild(PITCH_NAME)
	if existing then
		existing:Destroy()
	end
	pitch = Instance.new("Folder")
	pitch.Name = PITCH_NAME
	pitch.Parent = street
	return pitch
end

local function clearPitch()
	local folder = pitchFolder()
	for _, child in ipairs(folder:GetChildren()) do
		child:Destroy()
	end
end

-- The crate stands behind him from the street's side, so a player walking up
-- meets the rat first and the crate is what he is standing at.
local function arrive()
	clearPitch()
	local folder = pitchFolder()
	local base = CFrame.new(NightMarketConfig.Pitch) * CFrame.Angles(0, math.rad(NightMarketConfig.Facing), 0)

	-- Side by side, not front to back. The pavement here is three studs deep
	-- and anything set behind him lands in the planting bed.
	buildStall(folder, base * CFrame.new(-3.8, 0, 0))
	local rat = buildRat(folder, base)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NightMarketPrompt"
	prompt.ActionText = "See the crate"
	prompt.ObjectText = NightMarketConfig.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = rat.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local state = stateFor(player)
		if state then
			OpenNightMarket:FireClient(player, state)
		end
	end)

	standing = true
end

-- Nothing is left behind at dawn. An empty patch of pavement under a tree is
-- exactly what a night market looks like in daylight, and a signpost saying
-- "back tonight" would turn a thing you stumble on into a thing you wait for.
local function leave()
	clearPitch()
	standing = false
end

local function tick()
	local open = NightMarketConfig.IsOpen(timeOfDay())
	if open and not standing then
		arrive()
		pushAll()
	elseif not open and standing then
		leave()
		pushAll()
	end
end

task.spawn(function()
	-- WeatherSystem needs a moment to work out what time it is. Asking too
	-- early reads the "Day" it starts on and builds him in daylight.
	task.wait(5)
	while true do
		local ok, err = pcall(tick)
		if not ok then
			warn("[NightMarket] " .. tostring(err))
		end
		task.wait(CHECK_SECONDS)
	end
end)

Players.PlayerAdded:Connect(function(player)
	task.delay(6, function()
		if player.Parent then
			push(player)
		end
	end)
end)

print("[NightMarket] Ready")
