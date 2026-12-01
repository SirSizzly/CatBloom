-- PerformanceManager.server.lua (ServerScriptService)
-- Server-side performance optimization for Wildbloom
-- Object pooling, DataStore budgeting, heartbeat monitoring, player count scaling

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

------------------------------------------------------------
-- Object Pool
------------------------------------------------------------

local ObjectPool = {}
local pools = {} -- templateName -> { available = {}, active = {}, maxSize = number }

-- Configuration: pool sizes per template type
local POOL_CONFIG = {
	FlowerModel = { maxSize = 50 },
	CatModel = { maxSize = 20 },
	ButterflyModel = { maxSize = 15 },
	ParticleEmitter = { maxSize = 30 },
	NotificationLabel = { maxSize = 10 },
	DecorationModel = { maxSize = 40 },
}

-- Initialize a pool for a given template name
function ObjectPool.Init(templateName, templateInstance)
	if pools[templateName] then return end

	local config = POOL_CONFIG[templateName] or { maxSize = 20 }
	local pool = {
		template = templateInstance,
		available = {},
		activeCount = 0,
		maxSize = config.maxSize,
	}

	-- Pre-populate pool
	if templateInstance then
		for i = 1, math.min(5, config.maxSize) do
			local clone = templateInstance:Clone()
			clone.Name = templateName .. "_pooled_" .. i
			clone.Parent = nil
			table.insert(pool.available, clone)
		end
	end

	pools[templateName] = pool
	print("[ObjectPool] Initialized pool: " .. templateName .. " (max " .. config.maxSize .. ")")
end

-- Get an instance from the pool (or create one if pool is empty but under max)
function ObjectPool.Get(templateName)
	local pool = pools[templateName]
	if not pool then
		warn("[ObjectPool] No pool for template: " .. templateName)
		return nil
	end

	local instance = nil

	if #pool.available > 0 then
		instance = table.remove(pool.available)
	elseif pool.activeCount < pool.maxSize and pool.template then
		instance = pool.template:Clone()
		instance.Name = templateName .. "_pooled_" .. (pool.activeCount + 1)
	else
		warn("[ObjectPool] Pool exhausted for: " .. templateName)
		return nil
	end

	pool.activeCount = pool.activeCount + 1

	-- Reset common properties
	if instance:IsA("BasePart") then
		instance.Anchored = true
		instance.CanCollide = false
	end

	return instance
end

-- Return an instance to the pool for reuse
function ObjectPool.Return(templateName, instance)
	local pool = pools[templateName]
	if not pool then
		instance:Destroy()
		return
	end

	-- Reset and hide
	instance.Parent = nil
	if instance:IsA("Model") and instance.PrimaryPart then
		instance:PivotTo(CFrame.new(0, -1000, 0))
	elseif instance:IsA("BasePart") then
		instance.Position = Vector3.new(0, -1000, 0)
	end

	-- Disable any active particle emitters
	for _, desc in ipairs(instance:GetDescendants()) do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
		end
	end

	pool.activeCount = math.max(0, pool.activeCount - 1)
	table.insert(pool.available, instance)
end

-- Get pool stats
function ObjectPool.GetStats()
	local stats = {}
	for name, pool in pairs(pools) do
		stats[name] = {
			available = #pool.available,
			active = pool.activeCount,
			maxSize = pool.maxSize,
		}
	end
	return stats
end

------------------------------------------------------------
-- DataStore Request Budget
------------------------------------------------------------

local DataStoreBudget = {}
local requestLog = {} -- { timestamp = os.clock() }
local REQUEST_WINDOW = 60 -- Track over 60 seconds
local MAX_REQUESTS_PER_MINUTE = 60 -- Conservative limit (Roblox allows more but varies)
local queuedRequests = {} -- { {callback, priority} }
local isProcessingQueue = false

-- Check if we have budget for a DataStore request
function DataStoreBudget.CanRequest()
	local now = os.clock()
	-- Clean old entries
	local cutoff = now - REQUEST_WINDOW
	local cleaned = {}
	for _, timestamp in ipairs(requestLog) do
		if timestamp > cutoff then
			table.insert(cleaned, timestamp)
		end
	end
	requestLog = cleaned

	return #requestLog < MAX_REQUESTS_PER_MINUTE
end

-- Record a DataStore request
function DataStoreBudget.RecordRequest()
	table.insert(requestLog, os.clock())
end

-- Get remaining budget
function DataStoreBudget.GetRemaining()
	local now = os.clock()
	local cutoff = now - REQUEST_WINDOW
	local count = 0
	for _, timestamp in ipairs(requestLog) do
		if timestamp > cutoff then
			count = count + 1
		end
	end
	return math.max(0, MAX_REQUESTS_PER_MINUTE - count)
end

-- Queue a DataStore request with priority (higher number = higher priority)
-- Priority levels: 1 = analytics/non-critical, 5 = player save (critical)
function DataStoreBudget.QueueRequest(callback, priority)
	table.insert(queuedRequests, { callback = callback, priority = priority or 3 })

	-- Sort by priority (highest first)
	table.sort(queuedRequests, function(a, b)
		return a.priority > b.priority
	end)

	-- Start processing if not already running
	if not isProcessingQueue then
		isProcessingQueue = true
		task.spawn(function()
			while #queuedRequests > 0 do
				if DataStoreBudget.CanRequest() then
					local request = table.remove(queuedRequests, 1)
					DataStoreBudget.RecordRequest()
					local ok, err = pcall(request.callback)
					if not ok then
						warn("[DataStoreBudget] Queued request failed: " .. tostring(err))
					end
				else
					task.wait(1) -- Wait for budget to replenish
				end
			end
			isProcessingQueue = false
		end)
	end
end

------------------------------------------------------------
-- Heartbeat Performance Monitor
------------------------------------------------------------

local PerformanceMonitor = {}
local frameTimes = {}
local FRAME_SAMPLE_COUNT = 60
local WARNING_THRESHOLD_MS = 30
local lastWarningTime = 0
local WARNING_COOLDOWN = 30 -- Don't spam warnings

RunService.Heartbeat:Connect(function(dt)
	table.insert(frameTimes, dt * 1000) -- Convert to ms
	if #frameTimes > FRAME_SAMPLE_COUNT then
		table.remove(frameTimes, 1)
	end
end)

function PerformanceMonitor.GetAverageFrameTime()
	if #frameTimes == 0 then return 0 end
	local total = 0
	for _, ft in ipairs(frameTimes) do
		total = total + ft
	end
	return total / #frameTimes
end

function PerformanceMonitor.GetServerFPS()
	local avgMs = PerformanceMonitor.GetAverageFrameTime()
	if avgMs <= 0 then return 60 end
	return math.floor(1000 / avgMs)
end

-- Periodic warning check
task.spawn(function()
	while true do
		task.wait(10)
		local avgFrameTime = PerformanceMonitor.GetAverageFrameTime()
		if avgFrameTime > WARNING_THRESHOLD_MS then
			local now = os.clock()
			if now - lastWarningTime > WARNING_COOLDOWN then
				lastWarningTime = now
				warn(string.format(
					"[Performance] High frame time: %.1fms (target: <%.0fms) | Players: %d | FPS: %d",
					avgFrameTime,
					WARNING_THRESHOLD_MS,
					#Players:GetPlayers(),
					PerformanceMonitor.GetServerFPS()
				))
			end
		end
	end
end)

------------------------------------------------------------
-- Player Count Scaling
------------------------------------------------------------

local ScalingConfig = {}
local HIGH_PLAYER_THRESHOLD = 20

function ScalingConfig.GetParticleMultiplier()
	local playerCount = #Players:GetPlayers()
	if playerCount > HIGH_PLAYER_THRESHOLD then
		return 0.5 -- Reduce particles to 50%
	end
	return 1.0
end

function ScalingConfig.GetCatAnimationRate()
	local playerCount = #Players:GetPlayers()
	if playerCount > HIGH_PLAYER_THRESHOLD then
		return 2.0 -- Double the interval between cat animations (slower)
	end
	return 1.0
end

function ScalingConfig.GetWeatherParticleCount()
	local playerCount = #Players:GetPlayers()
	if playerCount > 30 then
		return 0.3 -- 30% of normal weather particles
	elseif playerCount > HIGH_PLAYER_THRESHOLD then
		return 0.6
	end
	return 1.0
end

function ScalingConfig.ShouldReduceEffects()
	return #Players:GetPlayers() > HIGH_PLAYER_THRESHOLD
end

------------------------------------------------------------
-- Garbage Collection Hints
------------------------------------------------------------

-- Run GC steps during low-activity moments
task.spawn(function()
	while true do
		-- Wait for a quiet moment (between heartbeats)
		task.wait(30)
		local avgFrameTime = PerformanceMonitor.GetAverageFrameTime()
		-- Roblox does not allow manual garbage collection steps, so this only tracks memory
		if avgFrameTime < 20 then
			PerformanceMonitor.lastMemoryKb = gcinfo()
		end
	end
end)

------------------------------------------------------------
-- Global API
------------------------------------------------------------

_G.ObjectPool = ObjectPool
_G.DataStoreBudget = DataStoreBudget
_G.ScalingConfig = ScalingConfig

_G.PerformanceStats = function()
	return {
		serverFPS = PerformanceMonitor.GetServerFPS(),
		avgFrameTimeMs = string.format("%.1f", PerformanceMonitor.GetAverageFrameTime()),
		playerCount = #Players:GetPlayers(),
		dataStoreBudget = DataStoreBudget.GetRemaining(),
		queuedDataStoreRequests = #queuedRequests,
		poolStats = ObjectPool.GetStats(),
		particleMultiplier = ScalingConfig.GetParticleMultiplier(),
		reducedEffects = ScalingConfig.ShouldReduceEffects(),
	}
end

print("[PerformanceManager] Initialized. Pool configs loaded. Monitoring active.")
