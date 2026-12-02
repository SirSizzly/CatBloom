-- SpeciesInfoService.server.lua (ServerScriptService)
-- One place the client can ask about any flower, cat or butterfly. The
-- databases live in ServerStorage, so every screen that wants to describe a
-- species asks here instead of keeping its own copy.
--
--   GetSpeciesInfo:InvokeServer("flowers", "Petalune")
--     -> { id, name, rarity, description, color, facts = { { label, value } }, discovered, owned }
--
-- An undiscovered species comes back with its name hidden, so the Collection
-- Book can show a card without giving the surprise away.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local CatDatabase = require(ServerStorage:WaitForChild("CatDatabase"))
local ButterflyDatabase = require(ServerStorage:WaitForChild("ButterflyDatabase"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetSpeciesInfo = Remotes:FindFirstChild("GetSpeciesInfo") or Instance.new("RemoteFunction")
GetSpeciesInfo.Name = "GetSpeciesInfo"
GetSpeciesInfo.Parent = Remotes

local CATEGORIES = {
	flowers = { database = FlowerDatabase, discovery = "Flowers", inventory = "flowers" },
	cats = { database = CatDatabase, discovery = "Cats", inventory = "cats" },
	butterflies = { database = ButterflyDatabase, discovery = "Butterflies", inventory = "butterflies" },
}

local BONUS_WORDS = {
	growthSpeed = "faster growth", luck = "better hybrid luck", sellBonus = "more Petals per harvest",
	seedBonus = "chance to get the seed back", harvestBonus = "chance of a second bloom",
	allStats = "to every bonus", friendshipSpeed = "chance a pet counts twice", rebirthXp = "more garden experience",
}

local function minutes(seconds)
	if type(seconds) ~= "number" or seconds <= 0 then
		return nil
	end
	if seconds < 90 then
		return seconds .. " seconds"
	end
	if seconds < 5400 then
		return math.floor(seconds / 60 + 0.5) .. " minutes"
	end
	local hours = seconds / 3600
	return (hours % 1 == 0 and math.floor(hours) or string.format("%.1f", hours)) .. " hours"
end

local function namesOf(ids, database)
	local names = {}
	for _, id in ipairs(ids or {}) do
		local entry = database.GetById(id)
		table.insert(names, entry and entry.name or id)
	end
	return #names > 0 and table.concat(names, ", ") or nil
end

local function fact(facts, label, value)
	if value and value ~= "" then
		table.insert(facts, { label = label, value = tostring(value) })
	end
end

local function describeBonus(bonus)
	if type(bonus) ~= "table" or not bonus.value then
		return nil
	end
	local amount = bonus.value < 1 and ("+" .. math.floor(bonus.value * 100 + 0.5) .. "%") or ("+" .. tostring(bonus.value))
	return amount .. " " .. (BONUS_WORDS[bonus.type] or tostring(bonus.type))
end

-- Everything worth knowing about one species, as label and value pairs
local function buildFacts(category, entry)
	local facts = {}
	if category == "flowers" then
		fact(facts, "Grows in", minutes(entry.growthTime))
		fact(facts, "Sells for", entry.sellPrice and (entry.sellPrice .. " Petals"))
		fact(facts, "Seed costs", entry.obtainedBy == "Shop" and entry.seedPrice and (entry.seedPrice .. " Petals") or nil)
		fact(facts, "Found by", entry.obtainedBy == "Hybridization" and "Crossing two flowers" or entry.obtainedBy)
		fact(facts, "Looks like", entry.shape)
		fact(facts, "Draws cats", namesOf(entry.catAttraction, CatDatabase))
		fact(facts, "Draws butterflies", namesOf(entry.butterflyAttraction, ButterflyDatabase))
		fact(facts, "Needs", entry.plantConditions and entry.plantConditions.note)
	elseif category == "cats" then
		fact(facts, "Personality", entry.personalityTrait)
		fact(facts, "Gift", describeBonus(entry.passiveBonus))
		fact(facts, "Drawn to", namesOf(entry.attractedByFlowers, FlowerDatabase))
		fact(facts, "Coats", entry.variants and #entry.variants > 0 and table.concat(entry.variants, ", ") or nil)
	else
		fact(facts, "Wings", entry.wingPattern)
		fact(facts, "Drawn to", namesOf(entry.attractedByFlowers, FlowerDatabase))
		fact(facts, "Weather", entry.weatherCondition)
		fact(facts, "Season", entry.seasonCondition)
		fact(facts, "Time of day", entry.timeCondition)
		fact(facts, "Catch window", entry.catchDifficulty and string.format("%.1f seconds", entry.catchDifficulty))
	end
	return facts
end

local function discovered(data, category, speciesId)
	local key = "discovered" .. CATEGORIES[category].discovery
	for _, id in pairs(data and data.collection and data.collection[key] or {}) do
		if id == speciesId then
			return true
		end
	end
	return false
end

local function countOwned(data, category, speciesId)
	local held = 0
	for _, item in ipairs(data and data.inventory and data.inventory[CATEGORIES[category].inventory] or {}) do
		local id = type(item) == "table" and (item.id or item.species) or item
		if id == speciesId then
			held = held + 1
		end
	end
	return held
end

GetSpeciesInfo.OnServerInvoke = function(player, category, speciesId)
	local info = CATEGORIES[category]
	if not info or type(speciesId) ~= "string" then
		return nil
	end
	local entry = info.database.GetById(speciesId)
	if not entry then
		return nil
	end
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	local known = discovered(data, category, speciesId)
	local result = {
		id = entry.id,
		category = category,
		rarity = entry.rarity,
		discovered = known,
		owned = countOwned(data, category, speciesId),
		inMuseum = data and data.museum and data.museum.donations ~= nil
			and data.museum.donations[({ flowers = "BotanicalHall", cats = "CatLounge", butterflies = "ButterflyConservatory" })[category] .. ":" .. speciesId] ~= nil,
	}
	if known then
		result.name = entry.name
		result.description = entry.description
		result.color = entry.color or entry.wingColor
		result.facts = buildFacts(category, entry)
	else
		result.name = "? ? ?"
		result.description = "You have not found this one yet. Keep growing and it may turn up."
		result.facts = { { label = "Rarity", value = entry.rarity } }
	end
	return result
end

print("[SpeciesInfoService] Ready")
