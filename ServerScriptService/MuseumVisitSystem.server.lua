-- MuseumVisitSystem.server.lua (ServerScriptService)
-- Museum doors always lead to your own museum. To see someone else's you ask,
-- and they accept or decline.
--
--   * Ask anyone in this server: from the Museums panel, or by walking into the
--     museum door on their garden lot.
--   * Friends playing CatBloom on another server: the panel offers "Join", which
--     moves you to their server. Ask them once you arrive.
--
-- On accept, PortalSystem sends the visitor into the interior with their
-- ViewingMuseumOf attribute set to the owner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local REQUEST_LIFETIME = 30   -- Seconds the owner has to answer
local PAIR_COOLDOWN = 20      -- Seconds before the same visitor can ask the same owner again

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local function getRemote(name)
	local remote = Remotes:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = Remotes
	end
	return remote
end

local RequestRemote = getRemote("RequestMuseumVisit")     -- client to server: ownerUserId
local PromptRemote = getRemote("MuseumVisitPrompt")       -- server to owner: { requestId, visitorUserId, visitorName }
local ResponseRemote = getRemote("MuseumVisitResponse")   -- owner to server: requestId, accepted
local ResultRemote = getRemote("MuseumVisitResult")       -- server to visitor: { status, ownerName }
local JoinFriendRemote = getRemote("JoinFriendServer")    -- client to server: jobId

local pending = {}       -- requestId -> { visitor, owner, expiresAt }
local lastAsked = {}     -- "visitorId:ownerId" -> os.clock()
local nextRequestId = 0

local function tell(visitor, status, owner)
	if visitor and visitor.Parent then
		ResultRemote:FireClient(visitor, { status = status, ownerName = owner and owner.DisplayName or "" })
	end
end

------------------------------------------------------------------------
-- Asking
------------------------------------------------------------------------

local function requestVisit(visitor, ownerUserId)
	if type(ownerUserId) ~= "number" or ownerUserId == visitor.UserId then
		return
	end
	local owner = Players:GetPlayerByUserId(ownerUserId)
	if not owner then
		tell(visitor, "offline", nil)
		return
	end

	-- The owner's "Garden Visitors" setting: Everyone, Friends Only or Nobody
	local ownerData = _G.PlayerData and _G.PlayerData.GetData(owner)
	local visitorRule = ownerData and ownerData.settings and ownerData.settings.gardenVisitors or "Everyone"
	if visitorRule == "Nobody" then
		tell(visitor, "declined", owner)
		return
	elseif visitorRule == "Friends Only" then
		local ok, isFriend = pcall(function()
			return visitor:IsFriendsWith(ownerUserId)
		end)
		if not ok or not isFriend then
			tell(visitor, "declined", owner)
			return
		end
	end

	local pairKey = visitor.UserId .. ":" .. ownerUserId
	local now = os.clock()
	if lastAsked[pairKey] and (now - lastAsked[pairKey]) < PAIR_COOLDOWN then
		tell(visitor, "wait", owner)
		return
	end
	lastAsked[pairKey] = now

	nextRequestId = nextRequestId + 1
	local requestId = nextRequestId
	pending[requestId] = { visitor = visitor, owner = owner, expiresAt = now + REQUEST_LIFETIME }

	PromptRemote:FireClient(owner, {
		requestId = requestId,
		visitorUserId = visitor.UserId,
		visitorName = visitor.DisplayName,
		lifetime = REQUEST_LIFETIME,
	})
	tell(visitor, "sent", owner)

	task.delay(REQUEST_LIFETIME, function()
		local request = pending[requestId]
		if request then
			pending[requestId] = nil
			tell(request.visitor, "noAnswer", request.owner)
		end
	end)
end

_G.RequestMuseumVisit = requestVisit

RequestRemote.OnServerEvent:Connect(function(visitor, ownerUserId)
	requestVisit(visitor, ownerUserId)
end)

------------------------------------------------------------------------
-- Answering
------------------------------------------------------------------------

ResponseRemote.OnServerEvent:Connect(function(owner, requestId, accepted)
	local request = pending[requestId]
	if not request or request.owner ~= owner then
		return
	end
	pending[requestId] = nil

	local visitor = request.visitor
	if not visitor.Parent then
		return
	end
	if accepted ~= true then
		tell(visitor, "declined", owner)
		return
	end
	if not _G.EnterMuseum or not _G.EnterMuseum(visitor, owner.UserId) then
		tell(visitor, "failed", owner)
		return
	end
	tell(visitor, "accepted", owner)
end)

------------------------------------------------------------------------
-- Joining a friend on another server
------------------------------------------------------------------------

local lastJoinAttempt = {}

JoinFriendRemote.OnServerEvent:Connect(function(player, jobId)
	if type(jobId) ~= "string" or #jobId == 0 or #jobId > 64 or jobId == game.JobId then
		return
	end
	local now = os.clock()
	if lastJoinAttempt[player.UserId] and (now - lastJoinAttempt[player.UserId]) < 5 then
		return
	end
	lastJoinAttempt[player.UserId] = now
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = jobId
	local success, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not success then
		warn("[MuseumVisit] Could not join friend server for " .. player.Name .. ": " .. tostring(err))
		tell(player, "joinFailed", nil)
	end
end)

------------------------------------------------------------------------
-- Cleanup
------------------------------------------------------------------------

Players.PlayerRemoving:Connect(function(player)
	for requestId, request in pairs(pending) do
		if request.visitor == player then
			pending[requestId] = nil
		elseif request.owner == player then
			pending[requestId] = nil
			tell(request.visitor, "offline", nil)
		end
	end
	lastJoinAttempt[player.UserId] = nil
	local prefix = player.UserId .. ":"
	for pairKey in pairs(lastAsked) do
		if string.sub(pairKey, 1, #prefix) == prefix then
			lastAsked[pairKey] = nil
		end
	end
end)

print("[MuseumVisitSystem] Ready")
