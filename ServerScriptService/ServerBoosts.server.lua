-- ServerBoosts.server.lua (ServerScriptService)
-- Boosts shared by everyone in the server. One player buys a developer
-- product, the boost lights for the whole server for fifteen minutes, and
-- a banner names them. Buying again while one runs extends it.
--
-- Other systems read the live multiplier through _G.ServerBoost(effect):
--   petals        FlowerGrowthEngine, on the sell price of a harvest
--   growth        banked here: while Sunshower runs, every planted square
--                 in the server is credited extra growing time every tick,
--                 so the boost leaves real progress behind rather than a
--                 number that snaps back when it ends
--   cats          CatSpawner, on the spawn roll
--   butterflies   ButterflySpawner, on the spawn roll
--   hybridLuck    FlowerGrowthEngine, on a cross pollination
--
-- MonetizationManager calls _G.ActivateServerBoost(key, player) from a
-- receipt. Products are refused until James creates the real IDs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ServerStorage:WaitForChild("ServerBoostConfig"))
local cuesModule = ServerStorage:WaitForChild("WorldCues", 10)
local WorldCues = cuesModule and require(cuesModule) or { Play = function() end }

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BoostsRemote = Remotes:WaitForChild("ServerBoosts", 30)
local GetBoostsRemote = Remotes:WaitForChild("GetServerBoosts", 30)

local state = {}   -- key -> { endsAt, by }

local function snapshot()
	local now = os.time()
	local list = {}
	for _, boost in ipairs(Config.BOOSTS) do
		local running = state[boost.key]
		if running and running.endsAt > now then
			table.insert(list, {
				key = boost.key, name = boost.name, effect = boost.effect, multiplier = boost.multiplier,
				endsAt = running.endsAt, secondsLeft = running.endsAt - now, by = running.by,
			})
		end
	end
	return { boosts = list, serverNow = now }
end

local function broadcast(started, by, extended)
	if not BoostsRemote then
		return
	end
	local payload = snapshot()
	payload.started = started
	payload.by = by
	payload.extended = extended
	BoostsRemote:FireAllClients(payload)
end

_G.ServerBoost = function(effect)
	return Config.Multiplier(state, effect, os.time())
end

_G.GetServerBoosts = snapshot

-- Just the names of what is running, for the welcome back card
_G.ServerBoostActive = function()
	local out = {}
	local ok, snap = pcall(snapshot)
	if ok and type(snap) == "table" then
		for _, entry in pairs(snap) do
			if type(entry) == "table" and entry.name then
				table.insert(out, entry.name)
			end
		end
	end
	return out
end

-- Lights a boost for the whole server. `player` is the buyer, or nil for a
-- boost started by the game itself (an event, say).
_G.ActivateServerBoost = function(key, player)
	local boost = Config.Get(key)
	if not boost then
		return false
	end
	local by = player and player.DisplayName or "The garden"
	local running = Config.Extend(state, key, os.time(), by)
	broadcast(key, by, running.extended)
	-- Everyone hears it, and the burst is wherever the buyer is standing
	local at = player and player.Character and player.Character:GetPivot().Position or nil
	pcall(WorldCues.Play, "boostStarted", { parent = Workspace, at = at })
	if _G.Notify then
		for _, other in ipairs(Players:GetPlayers()) do
			_G.Notify(other, {
				type = "success",
				title = boost.name .. (running.extended and " extended" or " started"),
				message = by .. " lit " .. boost.name .. " for everyone here. " .. boost.line,
				priority = "High",
			})
		end
	end
	if _G.LogAnalytics then
		_G.LogAnalytics("ServerBoost", player, { key = key, extended = running.extended })
	end
	return true
end

-- Sunshower: credit growing time to every planted square in the server
local function bankGrowth(seconds)
	if not (_G.PlayerData and _G.PlayerData.GetData) then
		return
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local data = _G.PlayerData.GetData(player)
		local plots = data and data.garden and data.garden.plots
		if plots then
			local touched = false
			for _, plot in pairs(plots) do
				if type(plot) == "table" and plot.flowerId and type(plot.plantedAt) == "number" and plot.plantedAt > 0 then
					plot.plantedAt = plot.plantedAt - seconds
					touched = true
				end
			end
			if touched and _G.RefreshGarden then
				_G.RefreshGarden(player)
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(Config.GROWTH_TICK)
		local now = os.time()
		local growth = Config.Multiplier(state, "growth", now)
		if growth > 1 then
			bankGrowth(Config.GROWTH_TICK * (growth - 1))
		end
		local ended = Config.Sweep(state, now)
		if #ended > 0 then
			broadcast(nil, nil, nil)
			for _, key in ipairs(ended) do
				local boost = Config.Get(key)
				if boost and _G.Notify then
					for _, player in ipairs(Players:GetPlayers()) do
						_G.Notify(player, { type = "info", title = boost.name .. " has passed", message = "Thanks for sharing it.", priority = "Low" })
					end
				end
			end
		end
	end
end)

if GetBoostsRemote then
	GetBoostsRemote.OnServerInvoke = function()
		return snapshot()
	end
end

-- The shop lists these, with product IDs only once they are real
_G.ServerBoostCatalog = function()
	local items = {}
	for _, boost in ipairs(Config.BOOSTS) do
		table.insert(items, { key = boost.key, name = boost.name, line = boost.line, robux = boost.robux, multiplier = boost.multiplier })
	end
	return items
end

print("[ServerBoosts] Ready")
