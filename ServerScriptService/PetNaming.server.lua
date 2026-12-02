-- PetNaming.server.lua (ServerScriptService)
-- Lets a player name a cat they have befriended.
--
-- The name a player types is user generated text shown to other players, so it
-- goes through Roblox's own filter. "Not offensive" is not a word list anybody
-- here could write and keep current: TextService:FilterStringAsync is the only
-- thing Roblox considers acceptable for this, and it is what the platform
-- requires for any text one player can see from another.
--
-- The filter is applied twice over, because the two results are different
-- things. GetNonChatStringForBroadcastAsync is the strict one, for text shown
-- to everybody, and that is what a name tag standing in a shared garden is. If
-- the filter cannot be reached at all the name is refused rather than let
-- through, because failing open here means an unfiltered name on somebody's
-- screen.
--
-- Stored as `customName` on the cat in the player's inventory. The species name
-- stays put underneath it, so a renamed cat is still a Sakura Bobtail in the
-- collection book and the museum, and only its tag and prompt change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")

local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))

-- A local screen in front of Roblox's filter. Roblox's is the real gate, but it
-- is a pass through in Studio, so without this there is no way to test that an
-- offensive name is refused before the game is live, and one remote gate is one
-- point of failure. Polish, so a missing module must not take naming down.
local screenModule = ServerStorage:WaitForChild("NameScreen", 10)
local NameScreen = screenModule and require(screenModule) or nil
if not NameScreen then
	warn("[PetNaming] ServerStorage.NameScreen is missing, so only Roblox's filter is screening names")
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name, class)
	local found = Remotes:FindFirstChild(name) or Instance.new(class)
	found.Name = name
	found.Parent = Remotes
	return found
end
local NameCat = remote("NameCat", "RemoteFunction")
local CatNamed = remote("CatNamed", "RemoteEvent")

local MIN_LENGTH = 2
local MAX_LENGTH = 18

------------------------------------------------------------------------
-- What a name is allowed to look like, before the filter ever sees it
------------------------------------------------------------------------

-- Letters, spaces, apostrophes and hyphens. No digits, because a name full of
-- numbers is how people smuggle things past a filter, and no punctuation that
-- could be used to draw something.
local ALLOWED = "^[%a][%a '%-]*$"

local function tidy(text)
	if type(text) ~= "string" then
		return nil, "That is not a name."
	end
	-- collapse runs of whitespace, and trim
	text = string.gsub(text, "%s+", " ")
	text = string.match(text, "^%s*(.-)%s*$") or ""

	if #text < MIN_LENGTH then
		return nil, "A bit longer than that."
	end
	if #text > MAX_LENGTH then
		return nil, "That is a bit long. " .. MAX_LENGTH .. " letters at most."
	end
	if not string.match(text, ALLOWED) then
		return nil, "Letters only, please. Spaces, apostrophes and hyphens are fine."
	end
	-- no more than two of the same letter in a row, which stops "aaaaaaagh"
	if string.match(text, "(%a)%1%1") then
		return nil, "That has too many letters in a row."
	end
	return text
end

------------------------------------------------------------------------
-- Roblox's filter
------------------------------------------------------------------------

-- Returns the filtered name, or nil and a reason. Fails closed on purpose: if
-- the filter cannot be reached, nothing is stored.
local function filterFor(player, text)
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId,
			Enum.TextFilterContext.PublicChat)
	end)
	if not ok or not result then
		warn("[PetNaming] text filter unavailable: " .. tostring(result))
		return nil, "Could not check that name just now. Try again in a moment."
	end

	-- The broadcast form is the strict one, and a name tag in a shared garden is
	-- exactly a broadcast: anybody who visits reads it.
	local shown
	local okShown, shownResult = pcall(function()
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not okShown or type(shownResult) ~= "string" then
		warn("[PetNaming] broadcast filter unavailable: " .. tostring(shownResult))
		return nil, "Could not check that name just now. Try again in a moment."
	end
	shown = shownResult

	-- Roblox hashes out what it does not like rather than refusing, so a name
	-- that comes back with hashes in it was rejected in substance.
	if string.find(shown, "#") then
		return nil, "That name will not do. Try another."
	end
	-- And if it came back empty or shorter than it went in, something was taken
	-- out of it.
	if #shown < MIN_LENGTH then
		return nil, "That name will not do. Try another."
	end
	return shown
end

------------------------------------------------------------------------
-- Finding the cat
------------------------------------------------------------------------

local function catIn(data, species)
	for _, cat in ipairs(data.inventory and data.inventory.cats or {}) do
		if (cat.species or cat.id) == species then
			return cat
		end
	end
	return nil
end

------------------------------------------------------------------------
-- The remote
------------------------------------------------------------------------

NameCat.OnServerInvoke = function(player, species, wanted)
	if _G.RateCheck and not _G.RateCheck(player, "NameCat") then
		return { ok = false, reason = "One at a time." }
	end

	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return { ok = false, reason = "Your garden is still loading." }
	end
	if type(species) ~= "string" then
		return { ok = false, reason = "That cat is not yours." }
	end

	local cat = catIn(data, species)
	if not cat then
		return { ok = false, reason = "That cat is not yours yet." }
	end

	-- Clearing a name is always allowed and needs no filtering
	if wanted == nil or wanted == "" then
		cat.customName = nil
		if _G.PlayerData.SaveData then
			_G.PlayerData.SaveData(player)
		end
		local entry = CatDatabase.GetById(species)
		CatNamed:FireClient(player, species, nil, entry and entry.name or species)
		if _G.SyncCatTeam then
			_G.SyncCatTeam(player)
		end
		return { ok = true, name = nil }
	end

	local tidied, why = tidy(wanted)
	if not tidied then
		return { ok = false, reason = why }
	end

	-- The local screen first, because it is free and instant. Then Roblox's,
	-- which is the one that has to be satisfied.
	if NameScreen then
		local refused = NameScreen.Check(tidied)
		if refused then
			return { ok = false, reason = refused }
		end
	end

	local filtered, filterWhy = filterFor(player, tidied)
	if not filtered then
		return { ok = false, reason = filterWhy }
	end

	cat.customName = filtered
	if _G.PlayerData.SaveData then
		_G.PlayerData.SaveData(player)
	end

	if _G.LogAnalytics then
		_G.LogAnalytics("CatNamed", player, { species = species })
	end

	-- Redraw the cat in the garden and the companion, so the new name is on the
	-- tag straight away rather than at the next spawn
	CatNamed:FireClient(player, species, filtered, filtered)
	if _G.SyncCatTeam then
		_G.SyncCatTeam(player)
	end
	return { ok = true, name = filtered }
end

print("[PetNaming] Ready")
