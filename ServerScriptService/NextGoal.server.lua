-- NextGoal.server.lua (ServerScriptService)
-- Answers "what should I do next?" with the nearest few things worth doing:
-- a hybrid the player can already try, the next museum wing milestone, the
-- trophy closest to unlocking, the next garden level. The client shows the
-- top one in a pill and cycles through the rest on tap. Nothing here grants
-- anything; it only reads progress and points.
--
-- Also the hybrid hint: when a discovery completes the parents of a hybrid
-- the player has not grown, they are told once, by name.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlowerDatabase = require(ServerStorage:WaitForChild("FlowerDatabase"))
local AchievementDatabase = require(ServerStorage:WaitForChild("AchievementDatabase"))
local MuseumConfig = require(ServerStorage:WaitForChild("MuseumConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GetGoals = Remotes:FindFirstChild("GetNextGoals") or Instance.new("RemoteFunction")
GetGoals.Name = "GetNextGoals"
GetGoals.Parent = Remotes

local MILESTONES = { 25, 50, 75, 100 }
local RARITY_ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6 }

local function flowerName(id)
	local flower = FlowerDatabase.GetById(id)
	return flower and flower.name or id
end

local function discoveredSet(data)
	local set = {}
	for _, id in ipairs(data.collection and data.collection.discoveredFlowers or {}) do
		set[id] = true
	end
	return set
end

-- Hybrids whose parents are both known and whose result is not
local function openRecipes(data)
	local known = discoveredSet(data)
	local list = {}
	for _, recipe in ipairs(FlowerDatabase.HybridRecipes or {}) do
		local a, b = recipe.parents[1], recipe.parents[2]
		if known[a] and known[b] and not known[recipe.result] then
			table.insert(list, recipe)
		end
	end
	table.sort(list, function(x, y)
		return (RARITY_ORDER[x.resultRarity] or 9) < (RARITY_ORDER[y.resultRarity] or 9)
	end)
	return list
end

local function conditionNote(recipe)
	local c = recipe.conditions
	if not c then
		return ""
	end
	if c.timeOfDay then
		return " at " .. string.lower(c.timeOfDay)
	elseif c.weather then
		return " in " .. string.lower(c.weather) .. " weather"
	elseif c.isolated then
		return " with space around them"
	elseif c.decoratedGarden then
		return " in a decorated garden"
	end
	return ""
end

local function goalsFor(player)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return {}
	end
	if data.tutorial and data.tutorial.completed == false then
		-- The Curator is already pointing; no second voice
		return {}
	end
	local goals = {}

	-- A hybrid to try
	local recipes = openRecipes(data)
	if recipes[1] then
		local r = recipes[1]
		table.insert(goals, {
			kind = "hybrid", icon = "🌱",
			text = "Plant " .. flowerName(r.parents[1]) .. " beside " .. flowerName(r.parents[2]) .. conditionNote(r),
			detail = "Something new might come up between them.",
			progress = 0.85,
		})
	end

	-- The nearest museum wing milestone
	local bestWing
	for _, wing in ipairs(MuseumConfig.Wings) do
		local total = MuseumConfig.GetSlotCount(wing.id)
		local frac = data.museum and data.museum.wingProgress and data.museum.wingProgress[wing.id] or 0
		if total > 0 and frac < 1 then
			local filled = math.floor(frac * total + 0.5)
			for _, pct in ipairs(MILESTONES) do
				local need = math.ceil(total * pct / 100)
				if filled < need then
					local closeness = filled / need
					if not bestWing or closeness > bestWing.closeness then
						bestWing = { wing = wing, pct = pct, remaining = need - filled, closeness = closeness }
					end
					break
				end
			end
		end
	end
	if bestWing then
		table.insert(goals, {
			kind = "museum", icon = "🏛",
			text = bestWing.remaining .. " more for " .. bestWing.wing.name .. " " .. bestWing.pct .. "%",
			detail = "New finds go on display by themselves.",
			progress = bestWing.closeness,
		})
	end

	-- The trophy closest to unlocking
	local unlocked = data.achievements and data.achievements.unlocked or {}
	local stats = data.achievements and data.achievements.stats or {}
	local bestAch
	for _, a in ipairs(AchievementDatabase.Achievements) do
		if not unlocked[a.id] and not a.hidden and a.trackStat and a.target and a.target > 1 then
			local value = stats[a.trackStat] or 0
			if value > 0 and value < a.target then
				local frac = value / a.target
				if not bestAch or frac > bestAch.frac then
					bestAch = { a = a, value = value, frac = frac }
				end
			end
		end
	end
	if bestAch then
		table.insert(goals, {
			kind = "trophy", icon = "🏆",
			text = bestAch.a.title .. ": " .. bestAch.value .. " of " .. bestAch.a.target,
			detail = bestAch.a.description,
			progress = bestAch.frac,
		})
	end

	-- Next garden level
	if data.garden and data.garden.level then
		local need = data.garden.level * 100
		local exp = data.garden.exp or 0
		table.insert(goals, {
			kind = "level", icon = "⬆",
			text = "Level " .. (data.garden.level + 1) .. ": " .. exp .. " of " .. need .. " exp",
			detail = "Harvests and donations all count.",
			progress = need > 0 and exp / need or 0,
		})
	end

	-- The next square of land.
	--
	-- This was the obvious missing one: buying land is the main Petal sink in
	-- the game and the pill never mentioned it. Shown as how close the purse
	-- is to the price, so it climbs while you harvest rather than sitting
	-- still until you can afford it.
	local okConfig, WorldConfig = pcall(require, game.ReplicatedStorage:WaitForChild("WorldConfig", 5))
	if okConfig and WorldConfig and data.garden then
		local bought = WorldConfig.PlotsBought(data.garden)
		local hasPass = _G.HasGamePass and _G.HasGamePass(player, "ExpandedGarden") or false
		local cap = WorldConfig.GetPlotCap(hasPass)
		if bought < cap then
			local price = WorldConfig.PlotPrice(bought + 1)
			local petals = (data.currency and data.currency.petals) or 0
			table.insert(goals, {
				kind = "land", icon = "🟩",
				text = "Square " .. (bought + 1) .. " costs " .. price .. " Petals",
				detail = "Clear it at the sign by the wild land.",
				progress = price > 0 and math.min(petals / price, 0.99) or 0,
			})
		end
	end

	-- A tool tier not taken yet
	local okTools, ToolUpgradeConfig = pcall(require, game.ServerStorage:WaitForChild("ToolUpgradeConfig", 5))
	if okTools and ToolUpgradeConfig and ToolUpgradeConfig.State then
		local okState, state = pcall(ToolUpgradeConfig.State, data)
		if okState and type(state) == "table" then
			local dew = state.dewdrops or 0
			for _, track in ipairs(state.tracks or {}) do
				-- cost is nil once a track is maxed, which is the signal to
				-- skip it rather than offer a tier that does not exist
				if type(track) == "table" and track.cost and track.name then
					table.insert(goals, {
						kind = "tool", icon = "🔧",
						text = track.name .. ": next tier for " .. track.cost .. " Dewdrops",
						detail = "More tool, less walking.",
						progress = track.cost > 0 and math.min(dew / track.cost, 0.99) or 0,
					})
					break
				end
			end
		end
	end

	-- A daily quest one step from done, which is the cheapest win on the list
	if _G.QuestsNearlyDone then
		local okQ, near = pcall(_G.QuestsNearlyDone, player)
		if okQ and type(near) == "table" and near.title then
			table.insert(goals, {
				kind = "quest", icon = "📜",
				text = near.title .. ": " .. near.have .. " of " .. near.need,
				detail = "One more and it pays out.",
				progress = near.need > 0 and near.have / near.need or 0,
			})
		end
	end

	-- A journal page still out there
	local pages = data.journal and data.journal.pages
	if type(pages) == "table" then
		local found = 0
		for _ in pairs(pages) do
			found += 1
		end
		if found > 0 and found < 12 then
			table.insert(goals, {
				kind = "journal", icon = "📖",
				text = "Journal: " .. found .. " of 12 pages",
				detail = "They turn up in the dirt when you harvest.",
				progress = found / 12,
			})
		end
	end

	table.sort(goals, function(x, y)
		return x.progress > y.progress
	end)
	return goals
end

GetGoals.OnServerInvoke = function(player)
	if _G.RateCheck and not _G.RateCheck(player, "GetNextGoals") then
		return nil
	end
	return goalsFor(player)
end

-- Called by FlowerGrowthEngine on a new flower discovery
_G.HybridHintOnDiscovery = function(player, flowerId)
	local data = _G.PlayerData and _G.PlayerData.GetData(player)
	if not data then
		return
	end
	data.hybridHints = type(data.hybridHints) == "table" and data.hybridHints or {}
	local known = discoveredSet(data)
	for _, recipe in ipairs(FlowerDatabase.HybridRecipes or {}) do
		local a, b = recipe.parents[1], recipe.parents[2]
		if (a == flowerId or b == flowerId) and known[a] and known[b]
			and not known[recipe.result] and not data.hybridHints[recipe.result] then
			data.hybridHints[recipe.result] = true
			local other = a == flowerId and b or a
			if _G.Notify then
				_G.Notify(player, {
					type = "Info", title = "A hunch",
					message = flowerName(flowerId) .. " and " .. flowerName(other) .. " planted side by side" .. conditionNote(recipe) .. " might make something new.",
					priority = "Normal",
				})
			end
			-- One hunch at a time is a hunch; three is a spreadsheet
			break
		end
	end
end

print("[NextGoal] Ready")
