-- WeatherVisuals.client.lua (StarterPlayerScripts)
-- The weather you can see. WeatherSystem on the server picks Sunny, Rain,
-- Overcast, Wind, Snow, Fog or Storm and tells every client; until now the
-- only thing that changed was the word in the pill. This script turns each
-- one into sky, light and particles:
--
--   Sunny     the world as built (its values are read off Lighting on start)
--   Overcast  grey cloud cover, flatter light, a little less colour
--   Rain      overcast plus rain streaks falling around the camera
--   Storm     dark rolling cloud, heavy rain, and a flash of lightning
--             every so often (never under Reduced Motion)
--   Wind      bright sky, fast cloud, petals and leaves streaming sideways
--   Snow      soft white sky, slow flakes drifting down, cooler light
--   Fog       thick pale haze, close horizon, quiet
--
-- Everything is tweened over a few seconds so a change is a weather front
-- passing, not a switch. Particles follow the camera and stop indoors (the
-- home and the museum are elsewhere in the world and have roofs) and under
-- Reduced Motion they thin to a quarter. Nothing here touches gameplay:
-- the growth and spawn rules read the weather on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WeatherUpdate = Remotes:WaitForChild("WeatherUpdate")
local GetWeather = Remotes:WaitForChild("GetWeather")

local FRONT_SECONDS = 6
local terrain = Workspace:WaitForChild("Terrain")

------------------------------------------------------------------------
-- The objects the weather drives, found or made
------------------------------------------------------------------------

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if not atmosphere then
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(214, 230, 246)
	atmosphere.Decay = Color3.fromRGB(246, 214, 226)
	atmosphere.Glare = 0.15
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
end

local clouds = terrain:FindFirstChildOfClass("Clouds")
if not clouds then
	clouds = Instance.new("Clouds")
	clouds.Cover = 0.58
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 244, 248)
	clouds.Parent = terrain
end

-- The world's own grade is the one with the default name. HomeController and
-- MuseumDisplayController add their own ColorCorrectionEffects (HomeMood,
-- MuseumMood) for indoors, and those must be left alone.
local grade
for _, child in ipairs(Lighting:GetChildren()) do
	if child:IsA("ColorCorrectionEffect") and (child.Name == "ColorCorrection" or child.Name == "WeatherGrade") then
		grade = child
		break
	end
end
if not grade then
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "WeatherGrade"
	grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.12
	grade.Contrast = 0.04
	grade.TintColor = Color3.fromRGB(255, 250, 244)
	grade.Parent = Lighting
end

-- Sunny is whatever the world was built with
local SUNNY = {
	atmosphere = { Density = atmosphere.Density, Haze = atmosphere.Haze, Glare = atmosphere.Glare, Color = atmosphere.Color, Decay = atmosphere.Decay },
	clouds = { Cover = clouds.Cover, Density = clouds.Density, Color = clouds.Color },
	lighting = { Brightness = Lighting.Brightness },
	grade = { Saturation = grade.Saturation, Contrast = grade.Contrast, Brightness = grade.Brightness, TintColor = grade.TintColor },
	particles = {},
	lightning = false,
}

local function look(overrides)
	local out = {}
	for group, values in pairs(SUNNY) do
		if type(values) == "table" then
			out[group] = {}
			for k, v in pairs(values) do
				out[group][k] = v
			end
		else
			out[group] = values
		end
	end
	for group, values in pairs(overrides) do
		if type(values) == "table" and type(out[group]) == "table" then
			for k, v in pairs(values) do
				out[group][k] = v
			end
		else
			out[group] = values
		end
	end
	return out
end

local LOOKS = {
	Sunny = SUNNY,
	Overcast = look({
		atmosphere = { Density = 0.36, Haze = 1.8, Glare = 0, Color = Color3.fromRGB(196, 204, 214), Decay = Color3.fromRGB(190, 196, 206) },
		clouds = { Cover = 0.92, Density = 0.72, Color = Color3.fromRGB(214, 216, 224) },
		lighting = { Brightness = math.max(SUNNY.lighting.Brightness * 0.75, 0.8) },
		grade = { Saturation = SUNNY.grade.Saturation - 0.14, Brightness = SUNNY.grade.Brightness - 0.05, TintColor = Color3.fromRGB(238, 242, 248) },
	}),
	Rain = look({
		atmosphere = { Density = 0.4, Haze = 2.2, Glare = 0, Color = Color3.fromRGB(186, 196, 210), Decay = Color3.fromRGB(176, 184, 198) },
		clouds = { Cover = 0.96, Density = 0.8, Color = Color3.fromRGB(196, 200, 212) },
		lighting = { Brightness = math.max(SUNNY.lighting.Brightness * 0.65, 0.7) },
		grade = { Saturation = SUNNY.grade.Saturation - 0.18, Brightness = SUNNY.grade.Brightness - 0.08, TintColor = Color3.fromRGB(230, 238, 248) },
		particles = { rain = 1 },
	}),
	Storm = look({
		atmosphere = { Density = 0.46, Haze = 2.8, Glare = 0, Color = Color3.fromRGB(150, 158, 176), Decay = Color3.fromRGB(130, 136, 156) },
		clouds = { Cover = 1, Density = 0.95, Color = Color3.fromRGB(132, 136, 152) },
		lighting = { Brightness = math.max(SUNNY.lighting.Brightness * 0.5, 0.6) },
		grade = { Saturation = SUNNY.grade.Saturation - 0.24, Contrast = SUNNY.grade.Contrast + 0.06, Brightness = SUNNY.grade.Brightness - 0.14, TintColor = Color3.fromRGB(214, 224, 240) },
		particles = { rain = 2.2 },
		lightning = true,
	}),
	Wind = look({
		atmosphere = { Density = 0.26, Haze = 1.0, Glare = 0.2 },
		clouds = { Cover = 0.5, Density = 0.4, Color = Color3.fromRGB(255, 250, 252) },
		particles = { wind = 1 },
	}),
	Snow = look({
		atmosphere = { Density = 0.42, Haze = 2.4, Glare = 0.05, Color = Color3.fromRGB(226, 232, 242), Decay = Color3.fromRGB(214, 222, 236) },
		clouds = { Cover = 0.9, Density = 0.6, Color = Color3.fromRGB(240, 242, 250) },
		lighting = { Brightness = math.max(SUNNY.lighting.Brightness * 0.85, 0.9) },
		grade = { Saturation = SUNNY.grade.Saturation - 0.1, Brightness = SUNNY.grade.Brightness - 0.02, TintColor = Color3.fromRGB(236, 242, 255) },
		particles = { snow = 1 },
	}),
	Fog = look({
		atmosphere = { Density = 0.92, Haze = 6.2, Glare = 0, Color = Color3.fromRGB(226, 231, 239), Decay = Color3.fromRGB(206, 213, 226) },
		clouds = { Cover = 0.85, Density = 0.5, Color = Color3.fromRGB(236, 238, 244) },
		lighting = { Brightness = math.max(SUNNY.lighting.Brightness * 0.8, 0.85) },
		grade = { Saturation = SUNNY.grade.Saturation - 0.16, Brightness = SUNNY.grade.Brightness - 0.03, TintColor = Color3.fromRGB(244, 246, 250) },
	}),
}

------------------------------------------------------------------------
-- Particles, carried above the camera
------------------------------------------------------------------------

local carrier = Instance.new("Part")
carrier.Name = "WeatherCarrier"
carrier.Size = Vector3.new(56, 1, 56)
carrier.Anchored = true
carrier.CanCollide = false
carrier.CanQuery = false
carrier.CanTouch = false
carrier.Transparency = 1
carrier.Parent = Workspace

local function emitter(name)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Rate = 0
	e.Enabled = true
	e.LightInfluence = 1
	e.Parent = carrier
	return e
end

local rain = emitter("Rain")
rain.Color = ColorSequence.new(Color3.fromRGB(208, 226, 246))
rain.Size = NumberSequence.new(1.5)
rain.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.55) })
rain.LightEmission = 0.4
-- Rain reads as rain when the drops are short and there are a lot of them.
--
-- An earlier pass here doubled the speed and halved the lifetime to cut the
-- lean you get from moving through world space drops. It did cut the lean,
-- and it also turned every drop into a long thin dash: squash 7 on a one
-- stud sprite leaves a streak about a sixth of a stud wide, which is under a
-- pixel at any distance, and the few that were visible read as horizontal
-- scratches rather than falling water.
--
-- Back to short drops at a believable speed, with gravity doing most of the
-- work so the velocity is almost straight down whatever the camera is doing.
rain.Lifetime = NumberRange.new(0.55, 0.7)
rain.Speed = NumberRange.new(42, 52)
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Acceleration = Vector3.new(0, -95, 0)
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Squash = NumberSequence.new(2.4)
rain.SpreadAngle = Vector2.new(2, 2)
rain.Drag = 0

local snow = emitter("Snow")
snow.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
snow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.4) })
snow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
-- Snow had the same treatment and the same result: cut from a ten second
-- float to three, it stopped drifting and started streaking past. Flakes are
-- supposed to hang. Longer lived and slower, with the sideways push taken
-- almost out so they fall rather than blow.
snow.Lifetime = NumberRange.new(6, 8)
snow.Speed = NumberRange.new(1.6, 2.6)
snow.EmissionDirection = Enum.NormalId.Bottom
snow.Acceleration = Vector3.new(0.15, -1.6, 0.1)
snow.Drag = 0.6
snow.SpreadAngle = Vector2.new(25, 25)
snow.RotSpeed = NumberRange.new(-40, 40)
snow.Rotation = NumberRange.new(0, 360)
snow.LightEmission = 0.3

local wind = emitter("Wind")
wind.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 214)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(176, 214, 150)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 224, 170)),
})
wind.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0.2) })
wind.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) })
wind.Lifetime = NumberRange.new(2.4, 3.6)
wind.Speed = NumberRange.new(14, 22)
wind.EmissionDirection = Enum.NormalId.Right
wind.Acceleration = Vector3.new(6, -2.4, 1)
wind.Drag = 0.2
wind.SpreadAngle = Vector2.new(18, 18)
wind.RotSpeed = NumberRange.new(-240, 240)
wind.Rotation = NumberRange.new(0, 360)

local BASE_RATE = { rain = 600, snow = 130, wind = 36 }
local EMITTERS = { rain = rain, snow = snow, wind = wind }

------------------------------------------------------------------------
-- State
------------------------------------------------------------------------

local current = "Sunny"
-- `wanted` is where the particles are right now, `heading` is where they are
-- going. The sky already crossfades over FRONT_SECONDS; before this the rain
-- did not, it was set straight to full and the emitter loop picked it up on
-- its next tick, so a clear day turned into a downpour inside half a second
-- while the clouds were still six seconds out. That mismatch was the clunk.
local wanted = { rain = 0, snow = 0, wind = 0 }
local heading = { rain = 0, snow = 0, wind = 0 }
local lightningOn = false
local tweens = {}

local function isIndoors()
	return (player:GetAttribute("ViewingMuseumOf") or 0) ~= 0 or (player:GetAttribute("ViewingHomeOf") or 0) ~= 0
end

local function wantsStillness()
	local settings = _G.CatBloomAccessibility
	return (type(settings) == "table" and settings.reducedMotion == true) or player:GetAttribute("ReducedMotion") == true
end

local function tweenTo(object, props)
	if tweens[object] then
		tweens[object]:Cancel()
	end
	local tween = TweenService:Create(object, TweenInfo.new(FRONT_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), props)
	tweens[object] = tween
	tween:Play()
end

local function apply(weather)
	local target = LOOKS[weather] or LOOKS.Sunny
	current = LOOKS[weather] and weather or "Sunny"
	tweenTo(atmosphere, target.atmosphere)
	tweenTo(clouds, target.clouds)
	tweenTo(grade, target.grade)
	tweenTo(Lighting, target.lighting)
	for key in pairs(heading) do
		heading[key] = target.particles[key] or 0
	end
	lightningOn = target.lightning == true
end

------------------------------------------------------------------------
-- Lightning: a flash and a dimmer echo, a few seconds apart, in storms
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(math.random(7, 18))
		if lightningOn and not isIndoors() and not wantsStillness() then
			local before = Lighting.Brightness
			local glare = atmosphere.Glare
			Lighting.Brightness = before + 2.2
			atmosphere.Glare = 0.6
			task.wait(0.08)
			Lighting.Brightness = before + 0.6
			task.wait(0.06)
			Lighting.Brightness = before + 1.6
			task.wait(0.07)
			Lighting.Brightness = before
			atmosphere.Glare = glare
		end
	end
end)

------------------------------------------------------------------------
-- Follow the camera; run the emitters
------------------------------------------------------------------------

-- The carrier holds the weather above the camera, and it moves every frame
-- rather than twice a second. At a walk that was survivable. Now that players
-- run everywhere at 24 studs a second it was dropping twelve studs behind,
-- which put the rain visibly off to one side of wherever you were looking.
RunService.Heartbeat:Connect(function()
	local camera = Workspace.CurrentCamera
	if camera then
		local at = camera.CFrame.Position
		carrier.CFrame = CFrame.new(at.X, at.Y + 20, at.Z)
	end
end)

task.spawn(function()
	local STEP = 0.1
	while true do
		local quiet = isIndoors()
		local thin = wantsStillness() and 0.25 or 1
		for key, e in pairs(EMITTERS) do
			-- Ease toward the target over the same window the sky uses, so
			-- rain arrives with its clouds instead of ahead of them
			local gap = heading[key] - wanted[key]
			if math.abs(gap) < 0.002 then
				wanted[key] = heading[key]
			else
				wanted[key] += gap * math.min(STEP / FRONT_SECONDS * 3, 1)
			end
			local rate = quiet and 0 or (BASE_RATE[key] * wanted[key] * thin)
			if math.abs(e.Rate - rate) > 0.01 then
				e.Rate = rate
			end
		end
		task.wait(STEP)
	end
end)

------------------------------------------------------------------------
-- Listen
------------------------------------------------------------------------

WeatherUpdate.OnClientEvent:Connect(function(data)
	if type(data) == "table" and type(data.weather) == "string" and data.weather ~= current then
		apply(data.weather)
	end
end)

task.spawn(function()
	local ok, data = pcall(function()
		return GetWeather:InvokeServer()
	end)
	if ok and type(data) == "table" and type(data.weather) == "string" then
		apply(data.weather)
	end
end)

-- For the admin panel and tests
_G.CatBloomWeatherLook = function()
	return current
end
