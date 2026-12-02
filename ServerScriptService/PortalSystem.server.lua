-- PortalSystem.server.lua (ServerScriptService)
-- Handles every part tagged "Portal". A portal teleports the player who
-- touches it. What it does is set by the part's PortalType attribute:
--
--   MuseumEntrance  Enter your own museum (the grand museum doors)
--   LotMuseum       The museum door on a garden lot. On your own lot it enters your
--                   museum. On someone else's lot it asks the owner for a visit
--                   (see MuseumVisitSystem). Nobody enters another museum uninvited.
--   MuseumExit      Leave the museum and return to where you came in
--   LotHome         The cottage door on a garden lot. It leads into the home of
--                   whoever owns the lot. Anyone may step inside to see the trophies.
--   HomeExit        Leave the home and return to where you came in
--   HomeToMuseum    The door inside your home that leads to your own museum
--   Destination     Go to the part named by the Destination attribute, found in
--                   the world folder's PortalDestinations folder
--
-- While a player is inside a museum their ViewingMuseumOf attribute holds the
-- owner's UserId, so the museum UI and interior know whose collection to show.
-- It is 0 everywhere else. ViewingHomeOf does the same job for homes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))

local PORTAL_TAG = WorldConfig.Tags.Portal
local COOLDOWN = WorldConfig.Portals.Cooldown
local RETURN_STEP_BACK = 6   -- Studs to step away from the door when coming back out

local lastUse = {}       -- userId -> os.clock() of last teleport
local returnPoints = {}  -- userId -> CFrame to return to on MuseumExit

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function getWorldFolder()
	return Workspace:FindFirstChild(WorldConfig.WorldFolderName)
end

local function findDestination(name)
	local world = getWorldFolder()
	local folder = world and world:FindFirstChild("PortalDestinations")
	return folder and folder:FindFirstChild(name) or nil
end

local function teleport(player, targetCFrame)
	local character = player.Character
	if not character then
		return false
	end
	-- With streaming on, make sure the destination is loaded for this player first
	pcall(function()
		player:RequestStreamAroundAsync(targetCFrame.Position)
	end)
	if player.Character ~= character then
		return false
	end
	character:PivotTo(targetCFrame + Vector3.new(0, 3, 0))
	return true
end

-- A spot a few studs back from the portal, on the side the player came from
local function getReturnPoint(character, portal)
	local position = character:GetPivot().Position
	local away = Vector3.new(position.X - portal.Position.X, 0, position.Z - portal.Position.Z)
	if away.Magnitude < 0.1 then
		away = Vector3.new(0, 0, 1)
	end
	return CFrame.new(position + away.Unit * RETURN_STEP_BACK)
end

-- returnPoint is where the player comes back out. nil keeps one already
-- stored (moving between museums) or falls back to the grand museum steps.
local function enterMuseum(player, ownerUserId, returnPoint)
	local entrance = findDestination("MuseumInteriorEntrance")
	if not entrance then
		warn("[PortalSystem] MuseumInteriorEntrance is missing from PortalDestinations")
		return false
	end

	local alreadyInside = (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0
	if returnPoint and not alreadyInside then
		returnPoints[player.UserId] = returnPoint
	end
	if not teleport(player, entrance.CFrame) then
		return false
	end
	player:SetAttribute("ViewingMuseumOf", ownerUserId)

	-- A stroll through your own museum counts toward museum quests and the tutorial
	if ownerUserId == player.UserId and not alreadyInside then
		if _G.QuestProgress then
			_G.QuestProgress(player, "DonateToMuseum", 1, {})
		end
		if _G.TutorialAction then
			_G.TutorialAction(player, "visited_museum")
		end
	end

	-- Visiting someone else counts toward visit quests and achievements
	if ownerUserId ~= player.UserId then
		if _G.QuestProgress then
			_G.QuestProgress(player, "VisitMuseum", 1, {})
		end
		if _G.AchievementCheck then
			_G.AchievementCheck.Increment(player, "museumsVisited", 1)
			local owner = Players:GetPlayerByUserId(ownerUserId)
			if owner then
				_G.AchievementCheck.Increment(owner, "museumVisitorsReceived", 1)
			end
		end
	end
	return true
end

local function exitMuseum(player)
	local returnPoint = returnPoints[player.UserId]
	if not returnPoint then
		local fallback = findDestination("MuseumExitFallback")
		returnPoint = fallback and fallback.CFrame
	end
	if not returnPoint then
		return
	end
	if teleport(player, returnPoint) then
		returnPoints[player.UserId] = nil
		player:SetAttribute("ViewingMuseumOf", 0)
	end
end

------------------------------------------------------------------------
-- Homes
------------------------------------------------------------------------

local function enterHome(player, ownerUserId, returnPoint)
	local entrance = findDestination("HomeInteriorEntrance")
	if not entrance then
		warn("[PortalSystem] HomeInteriorEntrance is missing from PortalDestinations")
		return false
	end
	local alreadyInside = (player:GetAttribute("ViewingHomeOf") or 0) ~= 0
	if returnPoint and not alreadyInside then
		returnPoints[player.UserId] = returnPoint
	end
	if not teleport(player, entrance.CFrame) then
		return false
	end
	player:SetAttribute("ViewingHomeOf", ownerUserId)
	return true
end

local function exitHome(player)
	local returnPoint = returnPoints[player.UserId]
	if not returnPoint then
		local lot = _G.GetPlayerLot and _G.GetPlayerLot(player)
		local door = lot and lot:FindFirstChild("MuseumDoor")
		local portal = door and door:FindFirstChild("Portal")
		if portal then
			returnPoint = portal.CFrame * CFrame.new(0, 0, -RETURN_STEP_BACK)
		else
			local fallback = findDestination("MuseumExitFallback")
			returnPoint = fallback and fallback.CFrame
		end
	end
	if not returnPoint then
		return
	end
	if teleport(player, returnPoint) then
		returnPoints[player.UserId] = nil
		player:SetAttribute("ViewingHomeOf", 0)
	end
end

------------------------------------------------------------------------
-- Touch handling
------------------------------------------------------------------------

local function onPortalTouched(portal, hit)
	local character = hit.Parent
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	if lastUse[player.UserId] and (now - lastUse[player.UserId]) < COOLDOWN then
		return
	end
	lastUse[player.UserId] = now

	local portalType = portal:GetAttribute("PortalType")

	if portalType == "MuseumEntrance" then
		enterMuseum(player, player.UserId, getReturnPoint(character, portal))

	elseif portalType == "LotMuseum" then
		local lot = portal:FindFirstAncestor("MuseumDoor")
		lot = lot and lot.Parent
		local ownerUserId = lot and lot:GetAttribute("OwnerUserId")
		if not ownerUserId or ownerUserId == 0 then
			return
		end
		if ownerUserId == player.UserId then
			enterMuseum(player, player.UserId, getReturnPoint(character, portal))
		elseif _G.RequestMuseumVisit then
			_G.RequestMuseumVisit(player, ownerUserId)
		end

	elseif portalType == "MuseumExit" then
		exitMuseum(player)

	elseif portalType == "LotHome" then
		local lot = portal:FindFirstAncestor("MuseumDoor")
		lot = lot and lot.Parent
		local ownerUserId = lot and lot:GetAttribute("OwnerUserId")
		if ownerUserId and ownerUserId ~= 0 and Players:GetPlayerByUserId(ownerUserId) then
			enterHome(player, ownerUserId, getReturnPoint(character, portal))
		end

	elseif portalType == "HomeExit" then
		exitHome(player)

	elseif portalType == "HomeToMuseum" then
		-- Only from your own home. The way back out stays the cottage door.
		if player:GetAttribute("ViewingHomeOf") == player.UserId then
			player:SetAttribute("ViewingHomeOf", 0)
			if not enterMuseum(player, player.UserId, nil) then
				player:SetAttribute("ViewingHomeOf", player.UserId)
			end
		elseif _G.Notify then
			_G.Notify(player, { type = "Info", title = "Museum", message = "This door leads to the owner's museum. Ask them for a visit.", priority = "Normal" })
		end

	elseif portalType == "Destination" then
		local destination = findDestination(portal:GetAttribute("Destination") or "")
		if destination then
			teleport(player, destination.CFrame)
		end
	end
end

local connections = {}

local function hookPortal(portal)
	if not portal:IsA("BasePart") or connections[portal] then
		return
	end
	-- A door with a prompt opens when the player chooses to, not when they brush past it
	local prompt = portal:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		connections[portal] = prompt.Triggered:Connect(function(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				onPortalTouched(portal, root)
			end
		end)
		return
	end
	connections[portal] = portal.Touched:Connect(function(hit)
		onPortalTouched(portal, hit)
	end)
end

local function unhookPortal(portal)
	if connections[portal] then
		connections[portal]:Disconnect()
		connections[portal] = nil
	end
end

for _, portal in ipairs(CollectionService:GetTagged(PORTAL_TAG)) do
	hookPortal(portal)
end
CollectionService:GetInstanceAddedSignal(PORTAL_TAG):Connect(hookPortal)
CollectionService:GetInstanceRemovedSignal(PORTAL_TAG):Connect(unhookPortal)

------------------------------------------------------------------------
-- Global API (used by MuseumVisitSystem)
------------------------------------------------------------------------

-- Send a player into a museum from wherever they are standing
_G.EnterMuseum = function(player, ownerUserId)
	local character = player.Character
	if not character then
		return false
	end
	return enterMuseum(player, ownerUserId, character:GetPivot())
end

_G.ExitMuseum = function(player)
	exitMuseum(player)
end

_G.EnterHome = function(player, ownerUserId)
	local character = player.Character
	if not character then
		return false
	end
	return enterHome(player, ownerUserId, character:GetPivot())
end

_G.ExitHome = function(player)
	exitHome(player)
end

local LeaveHomeRemote = ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("LeaveHome")
if not LeaveHomeRemote then
	LeaveHomeRemote = Instance.new("RemoteEvent")
	LeaveHomeRemote.Name = "LeaveHome"
	LeaveHomeRemote.Parent = ReplicatedStorage.Remotes
end
LeaveHomeRemote.OnServerEvent:Connect(function(player)
	if (player:GetAttribute("ViewingHomeOf") or 0) ~= 0 then
		exitHome(player)
	end
end)

-- The "Leave Museum" button on the client
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local LeaveMuseumRemote = Remotes:FindFirstChild("LeaveMuseum")
if not LeaveMuseumRemote then
	LeaveMuseumRemote = Instance.new("RemoteEvent")
	LeaveMuseumRemote.Name = "LeaveMuseum"
	LeaveMuseumRemote.Parent = Remotes
end
LeaveMuseumRemote.OnServerEvent:Connect(function(player)
	if (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 then
		exitMuseum(player)
	end
end)

------------------------------------------------------------------------
-- Player lifecycle
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("ViewingMuseumOf", 0)
	player:SetAttribute("ViewingHomeOf", 0)
	-- Respawning always puts the player back outside
	player.CharacterAdded:Connect(function()
		returnPoints[player.UserId] = nil
		player:SetAttribute("ViewingMuseumOf", 0)
		player:SetAttribute("ViewingHomeOf", 0)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastUse[player.UserId] = nil
	returnPoints[player.UserId] = nil
	-- Anyone visiting this player's museum is shown out
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other:GetAttribute("ViewingMuseumOf") == player.UserId then
			exitMuseum(other)
		end
		if other ~= player and other:GetAttribute("ViewingHomeOf") == player.UserId then
			exitHome(other)
		end
	end
end)

print("[PortalSystem] Ready with " .. #CollectionService:GetTagged(PORTAL_TAG) .. " portals")
