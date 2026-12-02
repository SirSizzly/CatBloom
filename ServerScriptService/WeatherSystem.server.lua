-- WeatherSystem.server.lua (ServerScriptService)
-- Day/night cycle, weather, and seasons for Wildbloom.
-- Other scripts query _G.GetWeather(), _G.GetTimeOfDay(), _G.GetSeason().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WeatherUpdateRemote = Remotes:WaitForChild("WeatherUpdate")
local GetWeatherRemote = Remotes:WaitForChild("GetWeather")

------------------------------------------------------------------------
-- Configuration
------------------------------------------------------------------------

local WEATHER_TYPES = { "Sunny", "Rain", "Overcast", "Wind", "Snow", "Fog", "Storm" }
local WEATHER_WEIGHTS = { Sunny = 30, Rain = 20, Overcast = 15, Wind = 15, Snow = 10, Fog = 10, Storm = 6 }
local WEATHER_CHANGE_MIN = 600   -- 10 minutes
local WEATHER_CHANGE_MAX = 900   -- 15 minutes
local DAY_CYCLE_LENGTH = 1200    -- 20 minutes for a full day

-- Moon phases advance one step per in-game day. A full cycle is 8 days.
-- The phase is derived from real time so every server agrees on it.
local MOON_PHASES = { "New", "WaxingCrescent", "FirstQuarter", "WaxingGibbous", "Full", "WaningGibbous", "LastQuarter", "WaningCrescent" }

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

local currentWeather = "Sunny"
local currentTimeOfDay = "Day"   -- "Day", "Night", "Dawn", "Dusk"
local dayStartTime = os.clock()  -- When the current day cycle began

------------------------------------------------------------------------
-- Season calculation based on real-world month
------------------------------------------------------------------------

local function getCurrentSeason()
	local month = tonumber(os.date("%m"))
	if month >= 3 and month <= 5 then
		return "Spring"
	elseif month >= 6 and month <= 8 then
		return "Summer"
	elseif month >= 9 and month <= 11 then
		return "Autumn"
	else
		return "Winter"
	end
end

------------------------------------------------------------------------
-- Time of day calculation
------------------------------------------------------------------------

local function updateTimeOfDay()
	local elapsed = (os.clock() - dayStartTime) % DAY_CYCLE_LENGTH
	local fraction = elapsed / DAY_CYCLE_LENGTH

	-- 0.0-0.05 Dawn, 0.05-0.45 Day, 0.45-0.5 Dusk, 0.5-1.0 Night
	if fraction < 0.05 then
		currentTimeOfDay = "Dawn"
	elseif fraction < 0.45 then
		currentTimeOfDay = "Day"
	elseif fraction < 0.5 then
		currentTimeOfDay = "Dusk"
	else
		currentTimeOfDay = "Night"
	end

	-- Map the cycle onto the clock: sunrise at the start, a long day, a short
	-- dusk, then night. (The old mapping started the cycle at midnight.)
	local clockHour
	if fraction < 0.05 then
		clockHour = 6 + fraction / 0.05
	elseif fraction < 0.45 then
		clockHour = 7 + (fraction - 0.05) / 0.4 * 10.5
	elseif fraction < 0.5 then
		clockHour = 17.5 + (fraction - 0.45) / 0.05 * 1.5
	else
		clockHour = (19 + (fraction - 0.5) / 0.5 * 11) % 24
	end
	Lighting.ClockTime = clockHour

	-- Nights are a soft moonlit blue, never black. This is a cozy game.
	local night
	if clockHour >= 17.5 and clockHour < 19.5 then
		night = (clockHour - 17.5) / 2
	elseif clockHour >= 19.5 or clockHour < 5 then
		night = 1
	elseif clockHour < 6.5 then
		night = 1 - (clockHour - 5) / 1.5
	else
		night = 0
	end
	Lighting.Ambient = Color3.fromRGB(150, 150, 155):Lerp(Color3.fromRGB(124, 128, 172), night)
	Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 165):Lerp(Color3.fromRGB(132, 138, 186), night)
	Lighting.ExposureCompensation = 0.45 * night
end

------------------------------------------------------------------------
-- Weather selection
------------------------------------------------------------------------

local function pickNewWeather()
	local season = getCurrentSeason()

	-- Adjust weights by season
	local weights = {}
	for weatherType, baseWeight in pairs(WEATHER_WEIGHTS) do
		weights[weatherType] = baseWeight
	end

	-- Seasonal adjustments
	if season == "Winter" then
		weights.Snow = weights.Snow * 3
		weights.Sunny = math.floor(weights.Sunny * 0.5)
	elseif season == "Spring" then
		weights.Rain = weights.Rain * 2
		weights.Snow = math.floor(weights.Snow * 0.3)
	elseif season == "Summer" then
		weights.Sunny = weights.Sunny * 2
		weights.Snow = 0
	elseif season == "Autumn" then
		weights.Wind = weights.Wind * 2
		weights.Fog = weights.Fog * 2
		weights.Snow = math.floor(weights.Snow * 0.5)
	end

	-- Weighted random pick
	local totalWeight = 0
	for _, w in pairs(weights) do
		totalWeight = totalWeight + w
	end

	local roll = math.random() * totalWeight
	local cumulative = 0
	for _, weatherType in ipairs(WEATHER_TYPES) do
		cumulative = cumulative + (weights[weatherType] or 0)
		if roll <= cumulative then
			return weatherType
		end
	end

	return "Sunny"
end

------------------------------------------------------------------------
-- Broadcast to all clients
------------------------------------------------------------------------

local function broadcastWeather()
	local weatherData = {
		weather = currentWeather,
		timeOfDay = currentTimeOfDay,
		season = getCurrentSeason(),
	}
	for _, player in ipairs(Players:GetPlayers()) do
		WeatherUpdateRemote:FireClient(player, weatherData)
	end
end

------------------------------------------------------------------------
-- Global API for other server scripts
------------------------------------------------------------------------

_G.GetWeather = function()
	return currentWeather
end

_G.GetTimeOfDay = function()
	return currentTimeOfDay
end

_G.GetSeason = function()
	return getCurrentSeason()
end

_G.GetMoonPhase = function()
	local dayNumber = math.floor(os.time() / DAY_CYCLE_LENGTH)
	return MOON_PHASES[(dayNumber % #MOON_PHASES) + 1]
end

_G.GetFullWeatherState = function()
	return {
		weather = currentWeather,
		timeOfDay = currentTimeOfDay,
		season = getCurrentSeason(),
	}
end

------------------------------------------------------------------------
-- Client requests
------------------------------------------------------------------------

GetWeatherRemote.OnServerInvoke = function(player)
	return {
		weather = currentWeather,
		timeOfDay = currentTimeOfDay,
		season = getCurrentSeason(),
	}
end

------------------------------------------------------------------------
-- Send weather to new players
------------------------------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	task.wait(1)
	WeatherUpdateRemote:FireClient(player, {
		weather = currentWeather,
		timeOfDay = currentTimeOfDay,
		season = getCurrentSeason(),
	})
end)

------------------------------------------------------------------------
-- Weather change loop
------------------------------------------------------------------------

task.spawn(function()
	while true do
		local interval = math.random(WEATHER_CHANGE_MIN, WEATHER_CHANGE_MAX)
		task.wait(interval)
		local previousWeather = currentWeather
		currentWeather = pickNewWeather()
		-- Avoid picking the same weather twice in a row
		if currentWeather == previousWeather then
			currentWeather = pickNewWeather()
		end
		broadcastWeather()
	end
end)

------------------------------------------------------------------------
-- Time of day update loop (every 10 seconds)
------------------------------------------------------------------------

task.spawn(function()
	while true do
		updateTimeOfDay()
		task.wait(10)
	end
end)

-- Broadcast the full state periodically (every 60 seconds) for sync
task.spawn(function()
	while true do
		task.wait(60)
		broadcastWeather()
	end
end)

print("[WeatherSystem] Weather system initialized. Current: " .. currentWeather .. ", Season: " .. getCurrentSeason())

------------------------------------------------------------------------
-- Hooks for AdminSystem (server only)
------------------------------------------------------------------------

_G.AdminSetWeather = function(name)
	if table.find(WEATHER_TYPES, name) then
		currentWeather = name
		broadcastWeather()
		return true
	end
	return false
end

_G.AdminSetDayFraction = function(fraction)
	dayStartTime = os.clock() - math.clamp(fraction, 0, 0.999) * DAY_CYCLE_LENGTH
	updateTimeOfDay()
end
